import asyncio
import json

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


def test_ai_provider_factory_is_explicit() -> None:
    assert isinstance(
        create_ai_provider(Settings(_env_file=None)), UnconfiguredAiProvider
    )
    assert isinstance(create_ai_provider(settings()), GeminiAiProvider)
