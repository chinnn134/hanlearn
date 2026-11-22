from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

from backend.app.core.auth import AuthenticatedUser, require_user
from backend.app.core.config import Settings
from backend.app.main import create_app
from fastapi.testclient import TestClient


def main() -> None:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser(
        description="Call the HanLearn OCR API with the real local PaddleOCR provider."
    )
    parser.add_argument("image", type=Path)
    parser.add_argument("--cache-dir", type=Path, default=Path(".cache/paddleocr"))
    args = parser.parse_args()

    image_path = args.image.resolve()
    if not image_path.is_file():
        raise SystemExit(f"Image does not exist: {image_path}")
    media_type = {
        ".jpg": "image/jpeg",
        ".jpeg": "image/jpeg",
        ".png": "image/png",
    }.get(image_path.suffix.lower())
    if media_type is None:
        raise SystemExit("Smoke image must be JPEG or PNG")

    settings = Settings(
        _env_file=None,
        firebase_project_id="demo-hanlearn",
        ocr_provider="paddleocr",
        ocr_model_cache_dir=args.cache_dir.resolve(),
    )
    app = create_app(settings)
    # This local smoke isolates OCR from Firebase. Production still requires
    # a valid ID token.
    app.dependency_overrides[require_user] = lambda: AuthenticatedUser(
        uid="local-ocr-smoke"
    )
    with TestClient(app) as client:
        with image_path.open("rb") as image_file:
            response = client.post(
                "/api/v1/ocr/recognize",
                files={"image": (image_path.name, image_file, media_type)},
            )
    print(f"status={response.status_code}")
    print(json.dumps(response.json(), ensure_ascii=False, indent=2))
    response.raise_for_status()


if __name__ == "__main__":
    main()
