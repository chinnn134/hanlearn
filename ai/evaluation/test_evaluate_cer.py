from __future__ import annotations

import unittest

from ai.evaluation.evaluate_cer import edit_counts, normalize_text


class EvaluateCerTests(unittest.TestCase):
    def test_edit_counts_reports_each_operation(self) -> None:
        self.assertEqual(edit_counts("学习", "学问"), (1, 0, 0))
        self.assertEqual(edit_counts("学习", "学"), (0, 1, 0))
        self.assertEqual(edit_counts("学", "学习"), (0, 0, 1))
        self.assertEqual(edit_counts("kitten", "sitting"), (2, 0, 1))

    def test_normalize_text_uses_nfc_and_collapses_whitespace(self) -> None:
        self.assertEqual(normalize_text("  学习\r\n  汉语  "), "学习 汉语")
        self.assertEqual(normalize_text("e\u0301"), "é")


if __name__ == "__main__":
    unittest.main()
