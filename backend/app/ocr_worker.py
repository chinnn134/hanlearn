from __future__ import annotations

import secrets
import time
from typing import Annotated

from fastapi import Depends, FastAPI, File, Header, HTTPException, Request, UploadFile

from backend.app.api.v1.ocr import OcrResponse, _response, _validate_image
from backend.app.core.config import Settings
from backend.app.services.ocr import (
    OcrProvider,
    OcrServiceTimeout,
    OcrServiceUnavailable,
)
from backend.app.services.paddleocr import PaddleOcrProvider


def create_worker(
    settings: Settings | None = None, ocr_provider: OcrProvider | None = None
) -> FastAPI:
    config = settings or Settings()
    if config.ocr_provider != "paddleocr":
        raise ValueError("OCR worker requires OCR_PROVIDER=paddleocr")
    if config.ocr_service_api_key is None:
        raise ValueError("OCR worker requires OCR_SERVICE_API_KEY")
    secret = config.ocr_service_api_key.get_secret_value()
    if len(secret) < 32:
        raise ValueError("OCR_SERVICE_API_KEY must contain at least 32 characters")

    application = FastAPI(
        title="HanLearn OCR Worker",
        docs_url=None,
        redoc_url=None,
        openapi_url=None,
    )
    application.state.ocr_provider = ocr_provider or PaddleOcrProvider.load(config)

    def require_service_key(
        x_ocr_service_key: Annotated[str | None, Header()] = None,
    ) -> None:
        if x_ocr_service_key is None or not secrets.compare_digest(
            x_ocr_service_key, secret
        ):
            raise HTTPException(status_code=403, detail="Forbidden")

    @application.get("/internal/health", dependencies=[Depends(require_service_key)])
    def health() -> dict[str, str]:
        return {"status": "ok"}

    @application.post(
        "/internal/ocr/recognize",
        response_model=OcrResponse,
        dependencies=[Depends(require_service_key)],
    )
    async def recognize(
        request: Request,
        image: Annotated[UploadFile, File()],
    ) -> OcrResponse:
        content = await image.read(config.max_image_bytes + 1)
        await image.close()
        if len(content) > config.max_image_bytes:
            raise HTTPException(status_code=413, detail="Image too large")
        if not content:
            raise HTTPException(status_code=422, detail="Empty image")
        validated = _validate_image(
            content, image.content_type, config.max_image_pixels
        )
        started = time.perf_counter()
        try:
            result = await request.app.state.ocr_provider.recognize(validated)
        except OcrServiceTimeout as error:
            raise HTTPException(status_code=504, detail="OCR timed out") from error
        except OcrServiceUnavailable as error:
            raise HTTPException(status_code=503, detail="OCR unavailable") from error
        return _response(result, started)

    return application
