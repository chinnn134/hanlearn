from __future__ import annotations

import asyncio
import io
import os
from collections.abc import Callable, Mapping, Sequence
from typing import Any

from PIL import Image

from backend.app.core.config import Settings
from backend.app.services.ocr import (
    OcrDetection,
    OcrImage,
    OcrProvider,
    OcrResult,
    OcrServiceTimeout,
    OcrServiceUnavailable,
    UnconfiguredOcrProvider,
)

PipelineFactory = Callable[..., Any]


class PaddleOcrProvider:
    def __init__(self, pipeline: Any, settings: Settings) -> None:
        self._pipeline = pipeline
        self._timeout_seconds = settings.ocr_timeout_seconds
        self._limit_side_len = settings.ocr_detection_limit_side_len
        self._inference_lock = asyncio.Lock()
        mkldnn = "on" if settings.ocr_enable_mkldnn else "off"
        self._provider_version = (
            "paddleocr-3.7.0|paddlepaddle-3.3.1|"
            f"{settings.ocr_detection_model}|{settings.ocr_recognition_model}|"
            f"{settings.ocr_device}|det-max-{self._limit_side_len}|mkldnn-{mkldnn}"
        )

    @classmethod
    def load(
        cls,
        settings: Settings,
        pipeline_factory: PipelineFactory | None = None,
    ) -> PaddleOcrProvider:
        os.environ["PADDLE_PDX_CACHE_HOME"] = str(settings.ocr_model_cache_dir)
        os.environ.setdefault("PADDLE_PDX_MODEL_SOURCE", "huggingface")
        os.environ.setdefault("PADDLE_PDX_DISABLE_MODEL_SOURCE_CHECK", "True")
        os.environ["PADDLE_PDX_CPU_NUM_THREADS"] = str(settings.ocr_cpu_threads)
        os.environ["PADDLE_PDX_ENABLE_MKLDNN_BYDEFAULT"] = (
            "True" if settings.ocr_enable_mkldnn else "False"
        )
        if pipeline_factory is None:
            try:
                from paddleocr import PaddleOCR
            except ImportError as error:
                raise RuntimeError(
                    "PaddleOCR dependencies are missing; install requirements-ocr.lock"
                ) from error
            pipeline_factory = PaddleOCR
        try:
            pipeline = pipeline_factory(
                text_detection_model_name=settings.ocr_detection_model,
                text_recognition_model_name=settings.ocr_recognition_model,
                use_doc_orientation_classify=False,
                use_doc_unwarping=False,
                use_textline_orientation=False,
                device=settings.ocr_device,
                engine="paddle",
            )
        except Exception as error:
            raise RuntimeError("PaddleOCR pipeline failed to initialize") from error
        return cls(pipeline, settings)

    async def recognize(self, image: OcrImage) -> OcrResult:
        loop = asyncio.get_running_loop()
        started = loop.time()
        try:
            await asyncio.wait_for(
                self._inference_lock.acquire(), timeout=self._timeout_seconds
            )
        except TimeoutError as error:
            raise OcrServiceTimeout("OCR queue timed out") from error

        elapsed = loop.time() - started
        remaining = max(0.001, self._timeout_seconds - elapsed)
        future = loop.run_in_executor(None, self._recognize_sync, image)
        timed_out = False
        try:
            return await asyncio.wait_for(asyncio.shield(future), timeout=remaining)
        except TimeoutError as error:
            timed_out = True
            future.add_done_callback(lambda _future: self._inference_lock.release())
            raise OcrServiceTimeout("PaddleOCR inference timed out") from error
        except Exception as error:
            raise OcrServiceUnavailable("PaddleOCR inference failed") from error
        finally:
            if not timed_out:
                self._inference_lock.release()

    def _recognize_sync(self, image: OcrImage) -> OcrResult:
        try:
            import numpy as np

            with Image.open(io.BytesIO(image.content)) as source:
                rgb = np.asarray(source.convert("RGB"))
            bgr = rgb[:, :, ::-1].copy()
            predictions = list(
                self._pipeline.predict(
                    bgr,
                    text_det_limit_type="max",
                    text_det_limit_side_len=self._limit_side_len,
                )
            )
            return self._convert_predictions(predictions)
        except OcrServiceUnavailable:
            raise
        except Exception as error:
            raise OcrServiceUnavailable("PaddleOCR inference failed") from error

    def _convert_predictions(self, predictions: Sequence[Any]) -> OcrResult:
        detections: list[OcrDetection] = []
        for prediction in predictions:
            payload = prediction.json if hasattr(prediction, "json") else prediction
            result = payload.get("res", payload) if isinstance(payload, Mapping) else {}
            texts = result.get("rec_texts", [])
            scores = result.get("rec_scores", [])
            polygons = result.get("rec_polys", result.get("dt_polys", []))
            for index, raw_text in enumerate(texts):
                text = str(raw_text).strip()
                if not text or index >= len(polygons):
                    continue
                confidence = None
                if index < len(scores):
                    confidence = min(1.0, max(0.0, float(scores[index])))
                detections.append(
                    OcrDetection(
                        text=text,
                        confidence=confidence,
                        box=_quadrilateral(polygons[index]),
                    )
                )
        return OcrResult(
            text="\n".join(item.text for item in detections),
            detections=tuple(detections),
            provider_version=self._provider_version,
        )


def _quadrilateral(
    raw_polygon: Sequence[Sequence[Any]],
) -> tuple[tuple[int, int], tuple[int, int], tuple[int, int], tuple[int, int]]:
    points = [
        (max(0, round(float(point[0]))), max(0, round(float(point[1]))))
        for point in raw_polygon
        if len(point) >= 2
    ]
    if not points:
        return ((0, 0), (0, 0), (0, 0), (0, 0))
    if len(points) == 4:
        return (points[0], points[1], points[2], points[3])
    xs = [point[0] for point in points]
    ys = [point[1] for point in points]
    return (
        (min(xs), min(ys)),
        (max(xs), min(ys)),
        (max(xs), max(ys)),
        (min(xs), max(ys)),
    )


def create_ocr_provider(settings: Settings) -> OcrProvider:
    if settings.ocr_provider == "paddleocr":
        return PaddleOcrProvider.load(settings)
    if settings.ocr_provider == "remote":
        from backend.app.services.remote_ocr import RemoteOcrProvider

        return RemoteOcrProvider(settings)
    return UnconfiguredOcrProvider()
