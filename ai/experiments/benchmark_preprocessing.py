"""Measure OpenCV preprocessing overhead without running OCR inference."""

from __future__ import annotations

import argparse
import csv
import json
import statistics
import sys
import time
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
if str(REPO_ROOT) not in sys.path:
    sys.path.insert(0, str(REPO_ROOT))

from ai.experiments.run_baseline import PREPROCESSING_VERSION, preprocess_image


def percentile(values: list[float], fraction: float) -> float:
    ordered = sorted(values)
    position = (len(ordered) - 1) * fraction
    lower = int(position)
    upper = min(lower + 1, len(ordered) - 1)
    return ordered[lower] + (ordered[upper] - ordered[lower]) * (position - lower)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--manifest", type=Path, default=Path("ai/datasets/synthetic-v1/manifest.csv")
    )
    parser.add_argument("--split", choices=("dev", "test"), default="dev")
    parser.add_argument("--repetitions", type=int, default=5)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    if args.repetitions < 1:
        raise ValueError("repetitions must be positive")

    dataset_root = args.manifest.resolve().parent
    with args.manifest.open(encoding="utf-8", newline="") as handle:
        rows = [row for row in csv.DictReader(handle) if row["split"] == args.split]
    first = dataset_root / rows[0]["path_or_private_ref"]
    preprocess_image(first.read_bytes(), "gray-clahe")

    samples: list[float] = []
    for _ in range(args.repetitions):
        for row in rows:
            content = (dataset_root / row["path_or_private_ref"]).read_bytes()
            started = time.perf_counter()
            preprocess_image(content, "gray-clahe")
            samples.append((time.perf_counter() - started) * 1000)

    result = {
        "preprocessing_version": PREPROCESSING_VERSION,
        "split": args.split,
        "image_count": len(rows),
        "repetitions": args.repetitions,
        "sample_count": len(samples),
        "latency_median_ms": round(statistics.median(samples), 3),
        "latency_p95_ms": round(percentile(samples, 0.95), 3),
        "latency_max_ms": round(max(samples), 3),
    }
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(
        json.dumps(result, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    print(json.dumps(result, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
