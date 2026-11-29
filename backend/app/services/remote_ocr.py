from __future__ import annotations

import httpx
from pydantic import BaseModel, ConfigDict, Field, ValidationError, field_validator

from backend.app.core.config import Settings
from backend.app.services.ocr import (
    OcrDetection,
    OcrImage,
    OcrResult,
    OcrServiceTimeout,
    OcrServiceUnavailable,
)


class _Detection(BaseModel):
    model_config = ConfigDict(extra="forbid")

    text: str
    confidence: float | None = Field(ge=0, le=1)
    box: list[tuple[int, int]]

    @field_validator("box")
    @classmethod
    def validate_box(cls, box: list[tuple[int, int]]) -> list[tuple[int, int]]:
        if len(box) != 4 or any(x < 0 or y < 0 for x, y in box):
            raise ValueError("box must contain four non-negative points")
        return box


class _WorkerResponse(BaseModel):
    text: str
    detections: list[_Detection]
    provider_version: str | None


class RemoteOcrProvider:
    def __init__(
        self,
        settings: Settings,
        transport: httpx.AsyncBaseTransport | None = None,
    ) -> None:
        if settings.ocr_service_url is None or settings.ocr_service_api_key is None:
            raise ValueError("Remote OCR service is not configured")
        self._url = settings.ocr_service_url.rstrip("/") + "/internal/ocr/recognize"
        self._api_key = settings.ocr_service_api_key.get_secret_value()
        self._timeout = settings.ocr_timeout_seconds
        self._transport = transport

    async def recognize(self, image: OcrImage) -> OcrResult:
        try:
            async with httpx.AsyncClient(
                timeout=httpx.Timeout(self._timeout, connect=5.0),
                follow_redirects=False,
                transport=self._transport,
            ) as client:
                response = await client.post(
                    self._url,
                    headers={"X-OCR-Service-Key": self._api_key},
                    files={"image": ("image", image.content, image.media_type)},
                )
        except httpx.TimeoutException as error:
            raise OcrServiceTimeout("Local OCR timed out") from error
        except httpx.HTTPError as error:
            raise OcrServiceUnavailable("Local OCR connection failed") from error

        if response.status_code == 504:
            raise OcrServiceTimeout("Local OCR timed out")
        if response.status_code != 200:
            raise OcrServiceUnavailable("Local OCR returned an error")
        try:
            payload = _WorkerResponse.model_validate(response.json())
        except (ValueError, ValidationError) as error:
            raise OcrServiceUnavailable("Local OCR returned invalid data") from error
        return OcrResult(
            text=payload.text,
            detections=tuple(
                OcrDetection(
                    text=item.text,
                    confidence=item.confidence,
                    box=(item.box[0], item.box[1], item.box[2], item.box[3]),
                )
                for item in payload.detections
            ),
            provider_version=payload.provider_version,
        )
