from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel

from backend.app.api.v1.router import api_router
from backend.app.core.config import Settings
from backend.app.services.ai import InMemoryAiRateLimiter
from backend.app.services.gemini import create_ai_provider
from backend.app.services.paddleocr import create_ocr_provider


class HealthResponse(BaseModel):
    status: str


def create_app(settings: Settings | None = None) -> FastAPI:
    config = settings or Settings()
    application = FastAPI(title="HanLearn API", version="0.1.0")
    application.state.settings = config
    application.state.ocr_provider = create_ocr_provider(config)
    application.state.ai_provider = create_ai_provider(config)
    application.state.ai_rate_limiter = InMemoryAiRateLimiter(
        per_minute=config.ai_requests_per_minute,
        per_day=config.ai_requests_per_day,
    )
    application.add_middleware(
        CORSMiddleware,
        allow_origins=config.cors_origins,
        allow_credentials=False,
        allow_methods=["GET", "POST"],
        allow_headers=["Authorization", "Content-Type", "X-Request-Id"],
    )
    application.include_router(api_router)

    @application.get("/health", response_model=HealthResponse, tags=["health"])
    def health() -> HealthResponse:
        return HealthResponse(status="ok")

    return application


app = create_app()
