"""Run the real PaddleOCR provider through the FastAPI route for Phase 09."""

from __future__ import annotations

import argparse
import csv
import json
import sys
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
if str(REPO_ROOT) not in sys.path:
    sys.path.insert(0, str(REPO_ROOT))

from fastapi.testclient import TestClient

from ai.evaluation.evaluate_cer import edit_counts, normalize_text
from backend.app.core.auth import AuthenticatedUser, require_user
from backend.app.core.config import Settings
from backend.app.main import create_app


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--dataset", type=Path, default=Path("ai/datasets/synthetic-v1")
    )
    parser.add_argument("--cache-dir", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()

    with (args.dataset / "manifest.csv").open(encoding="utf-8", newline="") as handle:
        manifest = list(csv.DictReader(handle))
    with (args.dataset / "ground_truth.csv").open(
        encoding="utf-8", newline=""
    ) as handle:
        truth = {
            row["image_id"]: row["ground_truth_raw"] for row in csv.DictReader(handle)
        }
    selected: dict[str, dict[str, str]] = {}
    for row in manifest:
        if row["split"] == "dev" and row["condition"] not in selected:
            selected[row["condition"]] = row

    app = create_app(
        Settings(
            _env_file=None,
            firebase_project_id="demo-hanlearn",
            ocr_provider="paddleocr",
            ocr_model_cache_dir=args.cache_dir.resolve(),
            ocr_cpu_threads=6,
            ocr_timeout_seconds=120,
        )
    )
    app.dependency_overrides[require_user] = lambda: AuthenticatedUser(
        uid="phase09-gate"
    )
    results: list[dict[str, object]] = []
    with TestClient(app) as client:
        for condition, row in selected.items():
            image_path = args.dataset / row["path_or_private_ref"]
            response = client.post(
                "/api/v1/ocr/recognize",
                files={
                    "image": (image_path.name, image_path.read_bytes(), "image/png")
                },
            )
            payload = response.json()
            expected = normalize_text(truth[row["image_id"]])
            predicted = normalize_text(payload.get("text", ""))
            errors = (
                sum(edit_counts(expected, predicted))
                if response.status_code == 200
                else None
            )
            results.append(
                {
                    "condition": condition,
                    "image_id": row["image_id"],
                    "status_code": response.status_code,
                    "edit_errors": errors,
                    "detection_count": len(payload.get("detections", [])),
                    "processing_time_ms": payload.get("processing_time_ms"),
                    "provider_version": payload.get("provider_version"),
                }
            )

        corrupt = client.post(
            "/api/v1/ocr/recognize",
            files={"image": ("broken.png", b"not-an-image", "image/png")},
        )
        unsupported = client.post(
            "/api/v1/ocr/recognize",
            files={"image": ("image.webp", b"not-webp", "image/webp")},
        )

    artifact = {
        "scope": "real PaddleOCR provider through FastAPI TestClient",
        "selected_split": "dev",
        "representative_count": len(results),
        "results": results,
        "corrupt_image": {
            "status_code": corrupt.status_code,
            "error_code": corrupt.json()["detail"]["code"],
        },
        "unsupported_media": {
            "status_code": unsupported.status_code,
            "error_code": unsupported.json()["detail"]["code"],
        },
    }
    if any(item["status_code"] != 200 or item["edit_errors"] != 0 for item in results):
        raise RuntimeError("Real OCR API gate failed")
    if corrupt.status_code != 422 or unsupported.status_code != 415:
        raise RuntimeError("OCR validation gate failed")
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(
        json.dumps(artifact, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    print(json.dumps(artifact, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
