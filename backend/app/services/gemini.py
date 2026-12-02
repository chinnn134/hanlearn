from __future__ import annotations

import asyncio
import json
import logging
import time
from collections.abc import Callable
from typing import Any

import requests
import truststore
from pydantic import BaseModel, ConfigDict, Field, ValidationError

from backend.app.core.config import Settings
from backend.app.services.ai import (
    AiExample,
    AiExplainInput,
    AiExplainProvider,
    AiExplainResult,
    AiServiceTimeout,
    AiServiceUnavailable,
    UnconfiguredAiProvider,
)

HttpPost = Callable[..., requests.Response]
Sleep = Callable[[float], None]
logger = logging.getLogger(__name__)
_RETRIABLE_STATUS_CODES = frozenset({500, 502, 503, 504})


class _GeneratedExample(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    zh: str = Field(min_length=1, max_length=300)
    pinyin: str = Field(min_length=1, max_length=500)
    vi: str = Field(min_length=1, max_length=500)


class _GeneratedExplanation(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    explanation_vi: str = Field(alias="explanationVi", min_length=1, max_length=1000)
    examples: list[_GeneratedExample] = Field(min_length=1, max_length=3)
    radical_note_vi: str | None = Field(
        default=None, alias="radicalNoteVi", max_length=500
    )


class GeminiAiProvider:
    configured = True

    def __init__(
        self,
        settings: Settings,
        post: HttpPost = requests.post,
        sleep: Sleep = time.sleep,
    ) -> None:
        if (
            settings.ai_provider != "gemini-openai"
            or settings.ai_api_key is None
            or settings.ai_api_base_url is None
            or settings.ai_model is None
        ):
            raise ValueError("GeminiAiProvider requires validated Gemini settings")
        self._url = f"{settings.ai_api_base_url.rstrip('/')}/chat/completions"
        truststore.inject_into_ssl()
        self._api_key = settings.ai_api_key.get_secret_value()
        self._model = settings.ai_model
        self._timeout_seconds = settings.ai_timeout_seconds
        self._retry_attempts = settings.ai_retry_attempts
        self._post = post
        self._sleep = sleep

    async def explain(self, item: AiExplainInput) -> AiExplainResult:
        try:
            return await asyncio.wait_for(
                asyncio.to_thread(self._explain_sync, item),
                timeout=self._timeout_seconds + 1,
            )
        except TimeoutError as error:
            raise AiServiceTimeout("Gemini request timed out") from error

    def _explain_sync(self, item: AiExplainInput) -> AiExplainResult:
        verified = {
            "hanzi": item.hanzi,
            "pinyin": item.pinyin,
            "meaningVi": item.meaning_vi,
            "contextZh": item.context_zh,
        }
        body = {
            "model": self._model,
            "reasoning_effort": "low",
            "max_tokens": 600,
            "messages": [
                {
                    "role": "system",
                    "content": (
                        "Bạn là trợ giảng tiếng Trung cho người Việt. Chỉ giải thích "
                        "dựa trên dữ liệu từ điển đã xác minh trong JSON người dùng. "
                        "Không sửa Hanzi, Pinyin hoặc nghĩa chuẩn. Tạo 1-3 ví dụ ngắn. "
                        "Chỉ viết ghi chú bộ thủ khi chắc chắn; nếu không, trả null."
                    ),
                },
                {
                    "role": "user",
                    "content": json.dumps(verified, ensure_ascii=False),
                },
            ],
            "response_format": {
                "type": "json_schema",
                "json_schema": {
                    "name": "hanlearn_explanation",
                    "strict": True,
                    "schema": _GeneratedExplanation.model_json_schema(by_alias=True),
                },
            },
        }
        started = time.perf_counter()
        response: requests.Response | None = None
        attempts = 0
        for attempt in range(1, self._retry_attempts + 1):
            attempts = attempt
            try:
                response = self._post(
                    self._url,
                    headers={
                        "Authorization": f"Bearer {self._api_key}",
                        "Content-Type": "application/json",
                    },
                    json=body,
                    timeout=self._timeout_seconds,
                )
            except requests.Timeout as error:
                logger.warning(
                    "Gemini request timed out model=%s attempt=%d", self._model, attempt
                )
                raise AiServiceTimeout("Gemini request timed out") from error
            except requests.RequestException as error:
                if attempt >= self._retry_attempts:
                    raise AiServiceUnavailable("Gemini request failed") from error
                logger.warning(
                    "Retrying Gemini network failure model=%s attempt=%d",
                    self._model,
                    attempt,
                )
                self._sleep(0.2)
                continue

            if (
                response.status_code in _RETRIABLE_STATUS_CODES
                and attempt < self._retry_attempts
            ):
                logger.warning(
                    "Retrying Gemini response model=%s status=%d attempt=%d",
                    self._model,
                    response.status_code,
                    attempt,
                )
                self._sleep(0.2)
                continue
            break

        if response is None:
            raise AiServiceUnavailable("Gemini request failed")
        if response.status_code < 200 or response.status_code >= 300:
            raise AiServiceUnavailable(f"Gemini returned HTTP {response.status_code}")
        try:
            payload: dict[str, Any] = response.json()
            content = payload["choices"][0]["message"]["content"]
            generated = _GeneratedExplanation.model_validate_json(content)
        except (KeyError, IndexError, TypeError, ValueError, ValidationError) as error:
            raise AiServiceUnavailable(
                "Gemini returned invalid structured output"
            ) from error

        logger.info(
            "Gemini request completed model=%s attempts=%d latency_ms=%d",
            self._model,
            attempts,
            round((time.perf_counter() - started) * 1000),
        )

        return AiExplainResult(
            explanation_vi=generated.explanation_vi,
            examples=tuple(
                AiExample(zh=example.zh, pinyin=example.pinyin, vi=example.vi)
                for example in generated.examples
            ),
            radical_note_vi=generated.radical_note_vi,
            provider_version=f"gemini-openai|{self._model}",
        )


def create_ai_provider(settings: Settings) -> AiExplainProvider:
    if settings.ai_provider == "gemini-openai":
        return GeminiAiProvider(settings)
    return UnconfiguredAiProvider()
