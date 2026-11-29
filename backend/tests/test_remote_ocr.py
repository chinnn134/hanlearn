import asyncio
import base64

import httpx
import pytest
from backend.app.core.auth import AuthenticatedUser, require_user
from backend.app.core.config import Settings
from backend.app.main import create_app
from backend.app.ocr_worker import create_worker
from backend.app.services.ocr import OcrDetection, OcrImage, OcrResult
from backend.app.services.remote_ocr import RemoteOcrProvider
from fastapi.testclient import TestClient

PNG = base64.b64decode(
    "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII="
)
SECRET = "local-ocr-demo-secret-that-is-long-enough"


class FakePaddleOcr:
    calls = 0

    async def recognize(self, image: OcrImage) -> OcrResult:
        self.calls += 1
        assert image.media_type == "image/png"
        return OcrResult(
            text="学习",
            detections=(
                OcrDetection(
                    text="学习",
                    confidence=0.96,
                    box=((0, 0), (1, 0), (1, 1), (0, 1)),
                ),
            ),
            provider_version="test-local-ocr",
        )


def remote_settings(**overrides: object) -> Settings:
    values = {
        "firebase_project_id": "demo-hanlearn",
        "ocr_provider": "remote",
        "ocr_service_url": "https://demo.ngrok-free.dev",
        "ocr_service_api_key": SECRET,
    }
    values.update(overrides)
    return Settings(_env_file=None, **values)


def test_worker_requires_secret_before_running_model() -> None:
    fake = FakePaddleOcr()
    worker = create_worker(
        Settings(_env_file=None, ocr_provider="paddleocr", ocr_service_api_key=SECRET),
        fake,
    )
    with TestClient(worker) as client:
        denied = client.post(
            "/internal/ocr/recognize",
            files={"image": ("hanzi.png", PNG, "image/png")},
        )
        health_denied = client.get("/internal/health")
        health = client.get("/internal/health", headers={"X-OCR-Service-Key": SECRET})
    assert denied.status_code == 403
    assert health_denied.status_code == 403
    assert health.json() == {"status": "ok"}
    assert fake.calls == 0


def test_authenticated_api_proxies_to_local_worker() -> None:
    fake = FakePaddleOcr()
    worker = create_worker(
        Settings(_env_file=None, ocr_provider="paddleocr", ocr_service_api_key=SECRET),
        fake,
    )
    settings = remote_settings()
    api = create_app(settings)
    api.state.ocr_provider = RemoteOcrProvider(
        settings, transport=httpx.ASGITransport(app=worker)
    )
    api.dependency_overrides[require_user] = lambda: AuthenticatedUser(uid="demo-user")

    with TestClient(api) as client:
        response = client.post(
            "/api/v1/ocr/recognize",
            files={"image": ("hanzi.png", PNG, "image/png")},
        )

    assert response.status_code == 200
    payload = response.json()
    assert payload["text"] == "学习"
    assert payload["detections"][0]["box"] == [[0, 0], [1, 0], [1, 1], [0, 1]]
    assert payload["provider_version"] == "test-local-ocr"
    assert payload["request_id"]
    assert fake.calls == 1


@pytest.mark.parametrize(
    ("exception", "expected"),
    [
        (httpx.ConnectError("offline"), 503),
        (httpx.ReadTimeout("slow"), 504),
    ],
)
def test_remote_connection_failures_map_to_api_errors(
    exception: Exception, expected: int
) -> None:
    def fail(request: httpx.Request) -> httpx.Response:
        raise exception

    settings = remote_settings()
    api = create_app(settings)
    api.state.ocr_provider = RemoteOcrProvider(
        settings, transport=httpx.MockTransport(fail)
    )
    api.dependency_overrides[require_user] = lambda: AuthenticatedUser(uid="demo-user")
    with TestClient(api) as client:
        response = client.post(
            "/api/v1/ocr/recognize",
            files={"image": ("hanzi.png", PNG, "image/png")},
        )
    assert response.status_code == expected


def test_remote_rejects_invalid_worker_response() -> None:
    settings = remote_settings()
    remote = RemoteOcrProvider(
        settings,
        transport=httpx.MockTransport(
            lambda request: httpx.Response(200, json={"text": "ok"})
        ),
    )

    async def run() -> None:
        from backend.app.services.ocr import OcrServiceUnavailable

        with pytest.raises(OcrServiceUnavailable):
            await remote.recognize(OcrImage(PNG, "image/png", 1, 1))

    asyncio.run(run())


def test_remote_requires_https_origin_and_secret() -> None:
    with pytest.raises(ValueError):
        remote_settings(ocr_service_url="http://127.0.0.1:8765")
    with pytest.raises(ValueError):
        remote_settings(ocr_service_api_key=" ")
