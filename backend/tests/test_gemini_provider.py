import asyncio
import json
import logging

import pytest
import requests
from backend.app.core.config import Settings
from backend.app.services.ai import (
    AiExplainInput,
    AiServiceTimeout,
    AiServiceUnavailable,
    UnconfiguredAiProvider,
)
from backend.app.services.gemini import GeminiAiProvider, create_ai_provider


class FakeResponse:
    def __init__(self, payload: object, status_code: int = 200) -> None:
        self._payload = payload
        self.status_code = status_code

    def json(self) -> object:
        return self._payload


def settings(**overrides: object) -> Settings:
    values: dict[str, object] = {
        "ai_provider": "gemini-openai",
        "ai_api_base_url": "https://generativelanguage.googleapis.com/v1beta/openai",
        "ai_api_key": "private-test-key",
        "ai_model": "gemini-3.5-flash-lite",
        "ai_timeout_seconds": 5,
    }
    values.update(overrides)
    return Settings(_env_file=None, **values)


def input_item() -> AiExplainInput:
    return AiExplainInput(
        uid="private-user",
        vocab_id="vocab-1",
        hanzi="学习",
        pinyin="xué xí",
        meaning_vi="học; học tập",
        context_zh="我学习中文。",
    )


def test_gemini_provider_sends_verified_data_and_parses_schema() -> None:
    captured: dict[str, object] = {}

    def post(url: str, **kwargs: object) -> FakeResponse:
        captured.update({"url": url, **kwargs})
        content = json.dumps(
            {
                "explanationVi": "Giải thích ngắn bằng tiếng Việt.",
                "examples": [
                    {
                        "zh": "我每天学习中文。",
                        "pinyin": "Wǒ měitiān xuéxí Zhōngwén.",
                        "vi": "Tôi học tiếng Trung mỗi ngày.",
                    }
                ],
                "radicalNoteVi": None,
            },
            ensure_ascii=False,
        )
        return FakeResponse({"choices": [{"message": {"content": content}}]})

    result = asyncio.run(GeminiAiProvider(settings(), post=post).explain(input_item()))

    assert result.explanation_vi.startswith("Giải thích")
    assert result.examples[0].zh == "我每天学习中文。"
    assert result.provider_version == "gemini-openai|gemini-3.5-flash-lite"
    assert captured["url"] == (
        "https://generativelanguage.googleapis.com/v1beta/openai/chat/completions"
    )
    headers = captured["headers"]
    assert isinstance(headers, dict)
    assert headers["Authorization"] == "Bearer private-test-key"
    body = captured["json"]
    assert isinstance(body, dict)
    assert body["model"] == "gemini-3.5-flash-lite"
    assert body["reasoning_effort"] == "low"
    assert body["max_tokens"] == 600
    assert "private-user" not in json.dumps(body, ensure_ascii=False)
    assert "学习" in json.dumps(body, ensure_ascii=False)


def test_gemini_provider_maps_timeout_and_invalid_output() -> None:
    def timeout(*_args: object, **_kwargs: object) -> FakeResponse:
        raise requests.Timeout("private request detail")

    with pytest.raises(AiServiceTimeout):
        asyncio.run(GeminiAiProvider(settings(), post=timeout).explain(input_item()))

    def invalid(*_args: object, **_kwargs: object) -> FakeResponse:
        return FakeResponse({"choices": [{"message": {"content": "{}"}}]})

    with pytest.raises(AiServiceUnavailable):
        asyncio.run(GeminiAiProvider(settings(), post=invalid).explain(input_item()))


def test_gemini_provider_retries_one_transient_failure_without_logging_secrets(
    caplog: pytest.LogCaptureFixture,
) -> None:
    responses = [FakeResponse({}, status_code=503)]
    content = json.dumps(
        {
            "explanationVi": "Nội dung hợp lệ.",
            "examples": [{"zh": "学习", "pinyin": "xuéxí", "vi": "học"}],
            "radicalNoteVi": None,
        },
        ensure_ascii=False,
    )
    responses.append(FakeResponse({"choices": [{"message": {"content": content}}]}))
    sleeps: list[float] = []

    def post(*_args: object, **_kwargs: object) -> FakeResponse:
        return responses.pop(0)

    with caplog.at_level(logging.INFO, logger="backend.app.services.gemini"):
        result = asyncio.run(
            GeminiAiProvider(settings(), post=post, sleep=sleeps.append).explain(
                input_item()
            )
        )

    assert result.explanation_vi == "Nội dung hợp lệ."
    assert sleeps == [0.2]
    assert "status=503 attempt=1" in caplog.text
    assert "attempts=2" in caplog.text
    assert "private-test-key" not in caplog.text
    assert "private-user" not in caplog.text
    assert "我学习中文" not in caplog.text


def test_gemini_provider_does_not_retry_timeout_or_client_error() -> None:
    timeout_calls = 0

    def timeout(*_args: object, **_kwargs: object) -> FakeResponse:
        nonlocal timeout_calls
        timeout_calls += 1
        raise requests.Timeout("timeout")

    with pytest.raises(AiServiceTimeout):
        asyncio.run(GeminiAiProvider(settings(), post=timeout).explain(input_item()))
    assert timeout_calls == 1

    client_calls = 0

    def client_error(*_args: object, **_kwargs: object) -> FakeResponse:
        nonlocal client_calls
        client_calls += 1
        return FakeResponse({}, status_code=429)

    with pytest.raises(AiServiceUnavailable, match="HTTP 429"):
        asyncio.run(
            GeminiAiProvider(settings(), post=client_error).explain(input_item())
        )
    assert client_calls == 1


def test_ai_provider_factory_is_explicit() -> None:
    assert isinstance(
        create_ai_provider(Settings(_env_file=None)), UnconfiguredAiProvider
    )
    assert isinstance(create_ai_provider(settings()), GeminiAiProvider)
