import asyncio
import time
from types import SimpleNamespace

import pytest
from backend.app.core.config import Settings
from backend.app.services.ocr import OcrImage, OcrServiceTimeout
from backend.app.services.paddleocr import PaddleOcrProvider, _quadrilateral


class FakePipeline:
    def __init__(self, payload: dict[str, object], delay: float = 0) -> None:
        self.payload = payload
        self.delay = delay
        self.calls = 0
        self.call_times: list[float] = []
        self.options: dict[str, object] | None = None

    def predict(self, image: object, **options: object):
        del image
        self.calls += 1
        self.call_times.append(time.monotonic())
        self.options = options
        if self.delay:
            time.sleep(self.delay)
        return [SimpleNamespace(json={"res": self.payload})]


def settings(**overrides: object) -> Settings:
    return Settings(
        _env_file=None,
        firebase_project_id="demo-hanlearn",
        ocr_provider="paddleocr",
        **overrides,
    )


def image() -> OcrImage:
    return OcrImage(
        content=(
            b"\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR\x00\x00\x00\x01"
            b"\x00\x00\x00\x01\x08\x02\x00\x00\x00\x90wS\xde"
        ),
        media_type="image/png",
        width=1,
        height=1,
    )


def test_loads_pipeline_once_with_pinned_options() -> None:
    calls: list[dict[str, object]] = []

    def factory(**options: object) -> FakePipeline:
        calls.append(options)
        return FakePipeline({"rec_texts": [], "rec_scores": [], "rec_polys": []})

    provider = PaddleOcrProvider.load(settings(), pipeline_factory=factory)

    assert isinstance(provider, PaddleOcrProvider)
    assert len(calls) == 1
    assert calls[0]["text_detection_model_name"] == "PP-OCRv6_medium_det"
    assert calls[0]["text_recognition_model_name"] == "PP-OCRv6_medium_rec"
    assert calls[0]["device"] == "cpu"


def test_converts_real_shape_and_skips_empty_text() -> None:
    pipeline = FakePipeline(
        {
            "rec_texts": [" 学习 ", ""],
            "rec_scores": [1.2, 0.2],
            "rec_polys": [
                [[-1, 0], [10.4, 0], [10, 5.6], [0, 5]],
                [[0, 0], [1, 0], [1, 1], [0, 1]],
            ],
        }
    )
    provider = PaddleOcrProvider(pipeline, settings())

    result = provider._convert_predictions(pipeline.predict(None))

    assert result.text == "学习"
    assert result.detections[0].confidence == 1.0
    assert result.detections[0].box == ((0, 0), (10, 0), (10, 6), (0, 5))
    assert "PP-OCRv6_medium_det" in (result.provider_version or "")


def test_timeout_keeps_single_native_inference() -> None:
    pipeline = FakePipeline(
        {"rec_texts": [], "rec_scores": [], "rec_polys": []}, delay=1.1
    )
    provider = PaddleOcrProvider(pipeline, settings(ocr_timeout_seconds=1))
    provider._recognize_sync = lambda _image: pipeline.predict(None)  # type: ignore[method-assign]

    async def exercise() -> None:
        with pytest.raises(OcrServiceTimeout):
            await provider.recognize(image())
        with pytest.raises(OcrServiceTimeout):
            await provider.recognize(image())

    asyncio.run(exercise())
    assert pipeline.calls == 2
    assert pipeline.call_times[1] - pipeline.call_times[0] >= 1


def test_non_quadrilateral_becomes_bounding_box() -> None:
    assert _quadrilateral([[3, 4], [9, 2], [7, 12]]) == (
        (3, 2),
        (9, 2),
        (9, 12),
        (3, 12),
    )
