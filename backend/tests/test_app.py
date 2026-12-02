import pytest
from backend.app.core.config import Settings
from backend.app.main import create_app
from fastapi.testclient import TestClient
from pydantic import ValidationError


def test_health_is_public_and_has_contract_response() -> None:
    with TestClient(create_app(Settings(_env_file=None))) as client:
        response = client.get("/health")

    assert response.status_code == 200
    assert response.json() == {"status": "ok"}


def test_cors_allows_only_configured_web_origin() -> None:
    settings = Settings(_env_file=None, allowed_origins="http://localhost:3000")
    with TestClient(create_app(settings)) as client:
        allowed = client.options(
            "/health",
            headers={
                "Origin": "http://localhost:3000",
                "Access-Control-Request-Method": "GET",
            },
        )
        denied = client.options(
            "/health",
            headers={
                "Origin": "https://untrusted.example",
                "Access-Control-Request-Method": "GET",
            },
        )

    assert allowed.status_code == 200
    assert allowed.headers["access-control-allow-origin"] == "http://localhost:3000"
    assert denied.status_code == 400
    assert "access-control-allow-origin" not in denied.headers


@pytest.mark.parametrize(
    "overrides",
    [
        {"allowed_origins": "*"},
        {"app_env": "staging"},
        {"app_env": "staging", "allowed_origins": "http://staging.example"},
        {"firebase_token_clock_skew_seconds": 601},
        {
            "app_env": "staging",
            "firebase_project_id": "staging-project",
            "allowed_origins": "https://staging.example",
            "firebase_auth_emulator_host": "127.0.0.1:9099",
        },
        {"firebase_auth_emulator_host": "remote.example:9099"},
        {"ocr_provider": "paddleocr", "ocr_device": "gpu:0"},
        {"ocr_provider": "paddleocr", "ocr_enable_mkldnn": True},
        {"ocr_provider": "paddleocr", "ocr_version": "PP-OCRv5"},
        {"ocr_provider": "paddleocr", "ocr_detection_model": "unknown"},
        {"ocr_provider": "paddleocr", "ocr_recognition_model": "unknown"},
        {"ocr_timeout_seconds": 121},
        {"ai_provider": "gemini-openai"},
        {
            "ai_provider": "gemini-openai",
            "ai_api_base_url": "http://generativelanguage.googleapis.com/v1beta/openai",
            "ai_api_key": "test-key",
            "ai_model": "gemini-3.5-flash-lite",
        },
        {
            "ai_provider": "gemini-openai",
            "ai_api_base_url": "https://untrusted.example/v1beta/openai",
            "ai_api_key": "test-key",
            "ai_model": "gemini-3.5-flash-lite",
        },
        {
            "ai_provider": "gemini-openai",
            "ai_api_base_url": "https://generativelanguage.googleapis.com/v1beta/openai",
            "ai_api_key": "test-key",
            "ai_model": "unknown",
        },
    ],
)
def test_unsafe_configuration_is_rejected(overrides: dict[str, object]) -> None:
    with pytest.raises(ValidationError):
        Settings(_env_file=None, **overrides)


def test_staging_accepts_explicit_https_origin() -> None:
    settings = Settings(
        _env_file=None,
        app_env="staging",
        firebase_project_id="staging-project",
        allowed_origins="https://staging.example",
    )
    assert settings.cors_origins == ["https://staging.example"]


def test_paddleocr_baseline_resolves_cache_and_models() -> None:
    settings = Settings(
        _env_file=None,
        ocr_provider="paddleocr",
        ocr_model_cache_dir=".cache/test-paddleocr",
    )

    assert settings.ocr_model_cache_dir.is_absolute()
    assert settings.ocr_device == "cpu"
    assert settings.ocr_detection_model == "PP-OCRv6_medium_det"
    assert settings.ocr_recognition_model == "PP-OCRv6_medium_rec"
    assert settings.ocr_timeout_seconds == 120
    assert settings.ocr_enable_mkldnn is False


def test_gemini_configuration_uses_secret_and_official_endpoint() -> None:
    settings = Settings(
        _env_file=None,
        ai_provider="gemini-openai",
        ai_api_base_url="https://generativelanguage.googleapis.com/v1beta/openai/",
        ai_api_key="private-test-key",
        ai_model="gemini-3.5-flash-lite",
    )

    assert settings.ai_api_key is not None
    assert settings.ai_api_key.get_secret_value() == "private-test-key"
    assert "private-test-key" not in repr(settings)
    assert settings.ai_timeout_seconds == 30
    assert settings.ai_retry_attempts == 2
