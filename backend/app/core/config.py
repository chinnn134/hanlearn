from pathlib import Path
from typing import Literal
from urllib.parse import urlsplit

from pydantic import Field, SecretStr, field_validator, model_validator
from pydantic_settings import BaseSettings, SettingsConfigDict

REPO_ROOT = Path(__file__).resolve().parents[3]


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=REPO_ROOT / ".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    app_env: Literal["local", "staging", "production"] = "local"
    firebase_project_id: str | None = None
    firebase_auth_emulator_host: str | None = None
    firebase_token_clock_skew_seconds: int = Field(default=0, ge=0, le=600)
    dictionary_db_path: Path = (
        REPO_ROOT / "backend/data/dictionary/hanlearn_dictionary.sqlite3"
    )
    allowed_origins: str = Field(default="http://localhost:3000")
    ocr_provider: Literal["disabled", "paddleocr", "remote"] = "disabled"
    ocr_device: str = "cpu"
    ocr_version: str = "PP-OCRv6"
    ocr_detection_model: str = "PP-OCRv6_medium_det"
    ocr_recognition_model: str = "PP-OCRv6_medium_rec"
    ocr_model_cache_dir: Path = REPO_ROOT / ".cache/paddleocr"
    ocr_cpu_threads: int = Field(default=6, ge=1, le=32)
    ocr_detection_limit_side_len: int = Field(default=960, ge=320, le=4000)
    ocr_enable_mkldnn: bool = False
    ocr_service_url: str | None = None
    ocr_service_api_key: SecretStr | None = None
    ocr_timeout_seconds: int = Field(default=120, ge=1, le=120)
    max_image_bytes: int = Field(default=8 * 1024 * 1024, ge=1, le=32 * 1024 * 1024)
    max_image_pixels: int = Field(default=20_000_000, ge=1, le=100_000_000)
    ai_provider: Literal["disabled", "gemini-openai"] = "disabled"
    ai_api_base_url: str | None = None
    ai_api_key: SecretStr | None = None
    ai_model: str | None = None
    ai_timeout_seconds: int = Field(default=30, ge=1, le=120)
    ai_retry_attempts: int = Field(default=2, ge=1, le=2)
    ai_requests_per_minute: int = Field(default=2, ge=1, le=60)
    ai_requests_per_day: int = Field(default=20, ge=1, le=10_000)

    @field_validator("allowed_origins")
    @classmethod
    def validate_origins(cls, value: str) -> str:
        origins = [origin.strip() for origin in value.split(",")]
        if not origins or any(not origin for origin in origins):
            raise ValueError("ALLOWED_ORIGINS must contain explicit origins")
        for origin in origins:
            parsed = urlsplit(origin)
            if (
                parsed.scheme not in {"http", "https"}
                or not parsed.hostname
                or parsed.path
                or parsed.query
                or parsed.fragment
                or parsed.username
                or parsed.password
                or "*" in origin
            ):
                raise ValueError(f"Invalid CORS origin: {origin}")
        return ",".join(origins)

    @property
    def cors_origins(self) -> list[str]:
        return self.allowed_origins.split(",")

    @model_validator(mode="after")
    def validate_deployment(self) -> "Settings":
        self.dictionary_db_path = self.dictionary_db_path.resolve()
        self.ocr_model_cache_dir = self.ocr_model_cache_dir.resolve()
        if self.ocr_provider == "paddleocr":
            if self.ocr_device != "cpu":
                raise ValueError("Phase 09 PaddleOCR baseline supports OCR_DEVICE=cpu")
            if self.ocr_enable_mkldnn:
                raise ValueError(
                    "OCR_ENABLE_MKLDNN must stay false for PaddlePaddle 3.3.1 Windows"
                )
            if not self.ocr_version.startswith("PP-OCRv6"):
                raise ValueError("OCR_VERSION must select PP-OCRv6")
            if not self.ocr_detection_model.startswith("PP-OCRv6_"):
                raise ValueError("OCR_DETECTION_MODEL must select PP-OCRv6")
            if not self.ocr_recognition_model.startswith("PP-OCRv6_"):
                raise ValueError("OCR_RECOGNITION_MODEL must select PP-OCRv6")
        if self.ocr_provider == "remote":
            if not self.ocr_service_url or not self.ocr_service_api_key:
                raise ValueError(
                    "Remote OCR requires OCR_SERVICE_URL and OCR_SERVICE_API_KEY"
                )
            parsed_ocr_url = urlsplit(self.ocr_service_url)
            if (
                parsed_ocr_url.scheme != "https"
                or not parsed_ocr_url.hostname
                or parsed_ocr_url.path not in {"", "/"}
                or parsed_ocr_url.query
                or parsed_ocr_url.fragment
                or parsed_ocr_url.username
                or parsed_ocr_url.password
                or parsed_ocr_url.port not in {None, 443}
            ):
                raise ValueError("OCR_SERVICE_URL must be a public HTTPS origin")
            if len(self.ocr_service_api_key.get_secret_value()) < 32:
                raise ValueError(
                    "OCR_SERVICE_API_KEY must contain at least 32 characters"
                )
        if self.ai_provider == "gemini-openai":
            if not self.ai_api_base_url or not self.ai_api_key or not self.ai_model:
                raise ValueError(
                    "Gemini requires AI_API_BASE_URL, AI_API_KEY and AI_MODEL"
                )
            parsed_ai_url = urlsplit(self.ai_api_base_url)
            if (
                parsed_ai_url.scheme != "https"
                or parsed_ai_url.hostname != "generativelanguage.googleapis.com"
                or parsed_ai_url.path.rstrip("/") != "/v1beta/openai"
                or parsed_ai_url.query
                or parsed_ai_url.fragment
                or parsed_ai_url.username
                or parsed_ai_url.password
                or parsed_ai_url.port not in {None, 443}
            ):
                raise ValueError("AI_API_BASE_URL must be the official Gemini endpoint")
            if self.ai_model != "gemini-3.5-flash-lite":
                raise ValueError("Phase 10 requires AI_MODEL=gemini-3.5-flash-lite")
        if self.firebase_auth_emulator_host:
            if self.app_env != "local":
                raise ValueError(
                    "FIREBASE_AUTH_EMULATOR_HOST is allowed only in local mode"
                )
            host, separator, port = self.firebase_auth_emulator_host.partition(":")
            if (
                host not in {"127.0.0.1", "localhost"}
                or separator != ":"
                or not port.isdigit()
            ):
                raise ValueError(
                    "FIREBASE_AUTH_EMULATOR_HOST must be a loopback host and port"
                )
        if self.app_env != "local":
            if not self.firebase_project_id:
                raise ValueError("FIREBASE_PROJECT_ID is required outside local")
            if "allowed_origins" not in self.model_fields_set:
                raise ValueError("ALLOWED_ORIGINS is required outside local")
            if any(not origin.startswith("https://") for origin in self.cors_origins):
                raise ValueError("Staging and production origins must use HTTPS")
        return self
