"""Run the pinned PaddleOCR baseline over a frozen HanLearn manifest."""

from __future__ import annotations

import argparse
import asyncio
import csv
import hashlib
import json
import platform
import sys
import time
from datetime import UTC, datetime
from pathlib import Path
from typing import Any

REPO_ROOT = Path(__file__).resolve().parents[2]
if str(REPO_ROOT) not in sys.path:
    sys.path.insert(0, str(REPO_ROOT))

from backend.app.core.config import Settings
from backend.app.services.ocr import OcrImage, OcrProviderError
from backend.app.services.paddleocr import PaddleOcrProvider

PREPROCESSING_VERSION = "opencv-gray-clahe-v1"


def preprocess_image(content: bytes, strategy: str) -> bytes:
    if strategy == "none":
        return content
    if strategy != "gray-clahe":
        raise ValueError(f"Unknown preprocessing strategy: {strategy}")

    import cv2
    import numpy as np

    image = cv2.imdecode(np.frombuffer(content, dtype=np.uint8), cv2.IMREAD_COLOR)
    if image is None:
        raise ValueError("OpenCV could not decode the source image")
    gray = cv2.cvtColor(image, cv2.COLOR_BGR2GRAY)
    enhanced = cv2.createCLAHE(clipLimit=2.0, tileGridSize=(8, 8)).apply(gray)
    encoded, output = cv2.imencode(".png", enhanced)
    if not encoded:
        raise ValueError("OpenCV could not encode the preprocessed image")
    return output.tobytes()


def _load_rows(manifest_path: Path, truth_path: Path) -> list[dict[str, str]]:
    with manifest_path.open(encoding="utf-8", newline="") as handle:
        manifest = list(csv.DictReader(handle))
    with truth_path.open(encoding="utf-8", newline="") as handle:
        truth = {row["image_id"]: row for row in csv.DictReader(handle)}
    if len(truth) != len(manifest):
        raise ValueError("Manifest and ground truth counts differ")
    for row in manifest:
        if row["image_id"] not in truth:
            raise ValueError(f"Missing ground truth for {row['image_id']}")
    return manifest


def _completed_ids(output_path: Path) -> set[str]:
    if not output_path.exists():
        return set()
    completed: set[str] = set()
    with output_path.open(encoding="utf-8") as handle:
        for line in handle:
            if line.strip():
                completed.add(json.loads(line)["image_id"])
    return completed


async def run(args: argparse.Namespace) -> None:
    dataset_root = args.manifest.resolve().parent
    rows = _load_rows(args.manifest, args.ground_truth)
    selected = [
        row for row in rows if args.split == "all" or row["split"] == args.split
    ]
    if args.conditions:
        allowed = set(args.conditions.split(","))
        selected = [row for row in selected if row["condition"] in allowed]
    if args.limit is not None:
        selected = selected[: args.limit]

    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.metadata.parent.mkdir(parents=True, exist_ok=True)
    completed = _completed_ids(args.output) if args.resume else set()
    pending = [row for row in selected if row["image_id"] not in completed]
    print(f"selected={len(selected)} completed={len(completed)} pending={len(pending)}")
    if not pending:
        return

    settings = Settings(
        _env_file=None,
        firebase_project_id="demo-hanlearn",
        ocr_provider="paddleocr",
        ocr_model_cache_dir=args.cache_dir.resolve(),
        ocr_cpu_threads=args.cpu_threads,
        ocr_timeout_seconds=args.timeout,
    )
    provider = PaddleOcrProvider.load(settings)
    metadata = {
        "started_at": datetime.now(UTC).isoformat(),
        "python": sys.version,
        "platform": platform.platform(),
        "machine": platform.machine(),
        "processor": platform.processor(),
        "dataset": dataset_root.name,
        "selected_count": len(selected),
        "split": args.split,
        "conditions": args.conditions,
        "cpu_threads": args.cpu_threads,
        "timeout_seconds": args.timeout,
        "preprocessing": args.preprocess,
        "preprocessing_version": (
            PREPROCESSING_VERSION if args.preprocess == "gray-clahe" else "none"
        ),
    }
    args.metadata.write_text(
        json.dumps(metadata, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )

    with args.output.open("a", encoding="utf-8", newline="\n") as handle:
        for offset, row in enumerate(pending, start=1):
            image_path = dataset_root / row["path_or_private_ref"]
            source_content = image_path.read_bytes()
            inference_content = preprocess_image(source_content, args.preprocess)
            started_at = datetime.now(UTC).isoformat()
            started = time.perf_counter()
            record: dict[str, Any] = {
                "image_id": row["image_id"],
                "split": row["split"],
                "condition": row["condition"],
                "image_sha256": row["sha256"],
                "inference_image_sha256": hashlib.sha256(inference_content).hexdigest(),
                "preprocessing": args.preprocess,
                "started_at": started_at,
            }
            try:
                result = await provider.recognize(
                    OcrImage(
                        content=inference_content,
                        media_type="image/png",
                        width=int(row["width"]),
                        height=int(row["height"]),
                    )
                )
                record.update(
                    {
                        "latency_ms": round((time.perf_counter() - started) * 1000),
                        "provider_version": result.provider_version,
                        "text": result.text,
                        "detections": [
                            {
                                "text": item.text,
                                "confidence": item.confidence,
                                "box": item.box,
                            }
                            for item in result.detections
                        ],
                        "error_code": None,
                    }
                )
            except OcrProviderError as error:
                record.update(
                    {
                        "latency_ms": round((time.perf_counter() - started) * 1000),
                        "provider_version": None,
                        "text": "",
                        "detections": [],
                        "error_code": type(error).__name__,
                    }
                )
            handle.write(json.dumps(record, ensure_ascii=False) + "\n")
            handle.flush()
            print(
                f"[{offset}/{len(pending)}] {row['image_id']} "
                f"{record['latency_ms']}ms {record['error_code'] or 'ok'}"
            )


def main() -> None:
    dataset = Path("ai/datasets/synthetic-v1")
    parser = argparse.ArgumentParser()
    parser.add_argument("--manifest", type=Path, default=dataset / "manifest.csv")
    parser.add_argument(
        "--ground-truth", type=Path, default=dataset / "ground_truth.csv"
    )
    parser.add_argument("--cache-dir", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--metadata", type=Path, required=True)
    parser.add_argument("--split", choices=("dev", "test", "all"), default="dev")
    parser.add_argument("--conditions", default="")
    parser.add_argument("--limit", type=int)
    parser.add_argument("--cpu-threads", type=int, default=6)
    parser.add_argument("--timeout", type=int, default=120)
    parser.add_argument("--preprocess", choices=("none", "gray-clahe"), default="none")
    parser.add_argument("--resume", action="store_true")
    asyncio.run(run(parser.parse_args()))


if __name__ == "__main__":
    main()
