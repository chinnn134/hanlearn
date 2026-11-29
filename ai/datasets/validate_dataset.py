"""Validate OCR dataset files, hashes, split balance, and ground-truth links."""

from __future__ import annotations

import csv
import hashlib
from collections import Counter
from pathlib import Path


def main() -> None:
    root = Path(__file__).parent / "synthetic-v1"
    with (root / "manifest.csv").open(encoding="utf-8", newline="") as handle:
        manifest = list(csv.DictReader(handle))
    with (root / "ground_truth.csv").open(encoding="utf-8", newline="") as handle:
        truth = list(csv.DictReader(handle))

    assert len(manifest) == len(truth) == 200
    assert len({row["image_id"] for row in manifest}) == 200
    truth_by_id = {row["image_id"]: row for row in truth}
    assert set(truth_by_id) == {row["image_id"] for row in manifest}
    assert Counter(row["split"] for row in manifest) == {"dev": 160, "test": 40}
    assert Counter(row["condition"] for row in manifest) == {
        "clear": 40,
        "multiline": 40,
        "low_contrast": 40,
        "blur": 40,
        "skew": 40,
    }

    seen_hashes: set[str] = set()
    for row in manifest:
        image_path = root / row["path_or_private_ref"]
        image_hash = hashlib.sha256(image_path.read_bytes()).hexdigest()
        assert image_hash == row["sha256"]
        assert image_hash not in seen_hashes
        seen_hashes.add(image_hash)
        assert row["split"] == truth_by_id[row["image_id"]]["split"]
        assert truth_by_id[row["image_id"]]["ground_truth_raw"].strip()

    print("PASS: 200 images; dev=160, test=40; 5 conditions balanced; hashes valid")


if __name__ == "__main__":
    main()
