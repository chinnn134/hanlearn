from __future__ import annotations

import csv
import json
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory

from ai.evaluation.evaluate_cer import edit_counts, evaluate, normalize_text


class EvaluateCerTests(unittest.TestCase):
    def test_edit_counts_reports_each_operation(self) -> None:
        self.assertEqual(edit_counts("学习", "学问"), (1, 0, 0))
        self.assertEqual(edit_counts("学习", "学"), (0, 1, 0))
        self.assertEqual(edit_counts("学", "学习"), (0, 0, 1))
        self.assertEqual(edit_counts("kitten", "sitting"), (2, 0, 1))

    def test_normalize_text_uses_nfc_and_collapses_whitespace(self) -> None:
        self.assertEqual(normalize_text("  学习\r\n  汉语  "), "学习 汉语")
        self.assertEqual(normalize_text("e\u0301"), "é")

    def test_evaluate_can_limit_metrics_to_dev_split(self) -> None:
        with TemporaryDirectory() as temporary:
            root = Path(temporary)
            manifest = root / "manifest.csv"
            truth = root / "truth.csv"
            predictions = root / "predictions.jsonl"
            with manifest.open("w", encoding="utf-8", newline="") as handle:
                writer = csv.DictWriter(
                    handle,
                    fieldnames=("image_id", "split", "condition", "sha256"),
                )
                writer.writeheader()
                writer.writerows(
                    (
                        {
                            "image_id": "dev-1",
                            "split": "dev",
                            "condition": "clear",
                            "sha256": "a",
                        },
                        {
                            "image_id": "test-1",
                            "split": "test",
                            "condition": "clear",
                            "sha256": "b",
                        },
                    )
                )
            with truth.open("w", encoding="utf-8", newline="") as handle:
                writer = csv.DictWriter(
                    handle, fieldnames=("image_id", "ground_truth_raw")
                )
                writer.writeheader()
                writer.writerows(
                    (
                        {"image_id": "dev-1", "ground_truth_raw": "学习"},
                        {"image_id": "test-1", "ground_truth_raw": "汉语"},
                    )
                )
            predictions.write_text(
                json.dumps(
                    {
                        "image_id": "dev-1",
                        "image_sha256": "a",
                        "text": "学习",
                        "latency_ms": 10,
                        "error_code": None,
                    },
                    ensure_ascii=False,
                )
                + "\n",
                encoding="utf-8",
            )
            summary = evaluate(manifest, truth, predictions, root / "out", split="dev")
            self.assertEqual(summary["groups"]["all"]["expected_count"], 1)
            self.assertEqual(summary["groups"]["all"]["failure_count"], 0)


if __name__ == "__main__":
    unittest.main()
