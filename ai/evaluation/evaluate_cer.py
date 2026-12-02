"""Evaluate raw PaddleOCR predictions against the frozen HanLearn ground truth."""

from __future__ import annotations

import argparse
import csv
import hashlib
import json
import math
import statistics
import unicodedata
from collections import defaultdict
from pathlib import Path
from typing import Any

NORMALIZATION_VERSION = "nfc-whitespace-v1"


def normalize_text(value: str) -> str:
    value = unicodedata.normalize(
        "NFC", value.replace("\r\n", "\n").replace("\r", "\n")
    )
    return " ".join(value.strip().split())


def edit_counts(reference: str, prediction: str) -> tuple[int, int, int]:
    """Return Levenshtein substitutions, deletions, and insertions."""
    rows = len(reference) + 1
    columns = len(prediction) + 1
    costs: list[list[tuple[int, int, int, int]]] = [
        [(0, 0, 0, 0) for _ in range(columns)] for _ in range(rows)
    ]
    for row in range(1, rows):
        costs[row][0] = (row, 0, row, 0)
    for column in range(1, columns):
        costs[0][column] = (column, 0, 0, column)
    for row in range(1, rows):
        for column in range(1, columns):
            if reference[row - 1] == prediction[column - 1]:
                costs[row][column] = costs[row - 1][column - 1]
                continue
            replace = costs[row - 1][column - 1]
            delete = costs[row - 1][column]
            insert = costs[row][column - 1]
            candidates = (
                ((replace[0] + 1, replace[1] + 1, replace[2], replace[3]), 0),
                ((delete[0] + 1, delete[1], delete[2] + 1, delete[3]), 1),
                ((insert[0] + 1, insert[1], insert[2], insert[3] + 1), 2),
            )
            costs[row][column] = min(
                candidates, key=lambda item: (item[0][0], item[1])
            )[0]
    _, substitutions, deletions, insertions = costs[-1][-1]
    return substitutions, deletions, insertions


def _percentile(values: list[float], percentile: float) -> float | None:
    if not values:
        return None
    ordered = sorted(values)
    position = (len(ordered) - 1) * percentile
    lower = math.floor(position)
    upper = math.ceil(position)
    if lower == upper:
        return ordered[lower]
    return ordered[lower] + (ordered[upper] - ordered[lower]) * (position - lower)


def _load_csv(path: Path, key: str) -> dict[str, dict[str, str]]:
    with path.open(encoding="utf-8", newline="") as handle:
        rows = list(csv.DictReader(handle))
    result = {row[key]: row for row in rows}
    if len(result) != len(rows):
        raise ValueError(f"Duplicate {key} in {path}")
    return result


def _load_predictions(path: Path) -> dict[str, dict[str, Any]]:
    predictions: dict[str, dict[str, Any]] = {}
    with path.open(encoding="utf-8") as handle:
        for line_number, line in enumerate(handle, start=1):
            if not line.strip():
                continue
            row = json.loads(line)
            image_id = row["image_id"]
            if image_id in predictions:
                raise ValueError(
                    f"Duplicate prediction {image_id} at line {line_number}"
                )
            predictions[image_id] = row
    return predictions


def evaluate(
    manifest_path: Path,
    ground_truth_path: Path,
    predictions_path: Path,
    output_dir: Path,
    split: str = "all",
) -> dict[str, Any]:
    manifest = _load_csv(manifest_path, "image_id")
    truth = _load_csv(ground_truth_path, "image_id")
    predictions = _load_predictions(predictions_path)
    if set(manifest) != set(truth):
        raise ValueError("Manifest and ground truth image IDs differ")
    unexpected = set(predictions) - set(manifest)
    if unexpected:
        raise ValueError(f"Predictions contain unknown IDs: {sorted(unexpected)[:3]}")

    output_dir.mkdir(parents=True, exist_ok=True)
    result_rows: list[dict[str, Any]] = []
    aggregates: dict[str, list[dict[str, Any]]] = defaultdict(list)
    selected_manifest = {
        image_id: item
        for image_id, item in manifest.items()
        if split == "all" or item["split"] == split
    }
    for image_id, item in selected_manifest.items():
        expected = truth[image_id]["ground_truth_raw"]
        prediction = predictions.get(image_id)
        if prediction is not None and prediction.get("image_sha256") != item["sha256"]:
            raise ValueError(f"Prediction image hash differs for {image_id}")
        error_code = (
            "MISSING_PREDICTION" if prediction is None else prediction.get("error_code")
        )
        predicted = "" if prediction is None else str(prediction.get("text", ""))
        success = prediction is not None and not error_code
        raw_counts = edit_counts(expected, predicted) if success else (0, 0, 0)
        normalized_expected = normalize_text(expected)
        normalized_predicted = normalize_text(predicted)
        normalized_counts = (
            edit_counts(normalized_expected, normalized_predicted)
            if success
            else (0, 0, 0)
        )
        row = {
            "image_id": image_id,
            "split": item["split"],
            "condition": item["condition"],
            "success": success,
            "error_code": error_code or "",
            "latency_ms": ""
            if prediction is None
            else prediction.get("latency_ms", ""),
            "raw_reference_length": len(expected),
            "raw_substitutions": raw_counts[0],
            "raw_deletions": raw_counts[1],
            "raw_insertions": raw_counts[2],
            "raw_cer": "" if not success else sum(raw_counts) / len(expected),
            "normalized_reference_length": len(normalized_expected),
            "normalized_substitutions": normalized_counts[0],
            "normalized_deletions": normalized_counts[1],
            "normalized_insertions": normalized_counts[2],
            "normalized_cer": ""
            if not success
            else sum(normalized_counts) / len(normalized_expected),
        }
        result_rows.append(row)
        aggregates["all"].append(row)
        aggregates[f"split:{item['split']}"].append(row)
        aggregates[f"condition:{item['condition']}"].append(row)

    summary_groups: dict[str, Any] = {}
    for name, rows in sorted(aggregates.items()):
        completed = [row for row in rows if row["success"]]
        latencies = [
            float(row["latency_ms"]) for row in completed if row["latency_ms"] != ""
        ]
        raw_reference = sum(int(row["raw_reference_length"]) for row in completed)
        raw_errors = sum(
            int(row["raw_substitutions"])
            + int(row["raw_deletions"])
            + int(row["raw_insertions"])
            for row in completed
        )
        normalized_reference = sum(
            int(row["normalized_reference_length"]) for row in completed
        )
        normalized_errors = sum(
            int(row["normalized_substitutions"])
            + int(row["normalized_deletions"])
            + int(row["normalized_insertions"])
            for row in completed
        )
        latency_p95 = _percentile(latencies, 0.95)
        summary_groups[name] = {
            "expected_count": len(rows),
            "success_count": len(completed),
            "failure_count": len(rows) - len(completed),
            "failure_rate": (len(rows) - len(completed)) / len(rows),
            "raw_micro_cer": (
                round(raw_errors / raw_reference, 8) if raw_reference else None
            ),
            "normalized_micro_cer": (
                round(normalized_errors / normalized_reference, 8)
                if normalized_reference
                else None
            ),
            "latency_median_ms": (
                round(statistics.median(latencies), 3) if latencies else None
            ),
            "latency_p95_ms": round(latency_p95, 3)
            if latency_p95 is not None
            else None,
        }

    with (output_dir / "results.csv").open("w", encoding="utf-8", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=list(result_rows[0]))
        writer.writeheader()
        writer.writerows(result_rows)
    summary = {
        "normalization_version": NORMALIZATION_VERSION,
        "evaluated_split": split,
        "prediction_file": predictions_path.as_posix(),
        "prediction_sha256": hashlib.sha256(predictions_path.read_bytes()).hexdigest(),
        "provider_versions": sorted(
            {
                str(item["provider_version"])
                for item in predictions.values()
                if item.get("provider_version")
            }
        ),
        "groups": summary_groups,
    }
    (output_dir / "summary.json").write_text(
        json.dumps(summary, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    return summary


def main() -> None:
    parser = argparse.ArgumentParser()
    dataset = Path("ai/datasets/synthetic-v1")
    parser.add_argument("--manifest", type=Path, default=dataset / "manifest.csv")
    parser.add_argument(
        "--ground-truth", type=Path, default=dataset / "ground_truth.csv"
    )
    parser.add_argument("--predictions", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--split", choices=("dev", "test", "all"), default="all")
    args = parser.parse_args()
    summary = evaluate(
        args.manifest,
        args.ground_truth,
        args.predictions,
        args.output,
        split=args.split,
    )
    print(json.dumps(summary["groups"]["all"], ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
