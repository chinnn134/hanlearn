from __future__ import annotations

import unittest

import cv2
import numpy as np

from ai.experiments.run_baseline import preprocess_image


class PreprocessImageTests(unittest.TestCase):
    def setUp(self) -> None:
        source = np.full((48, 80, 3), 220, dtype=np.uint8)
        cv2.putText(
            source, "OCR", (4, 32), cv2.FONT_HERSHEY_SIMPLEX, 0.8, (30, 30, 30), 2
        )
        encoded, content = cv2.imencode(".png", source)
        self.assertTrue(encoded)
        self.content = content.tobytes()

    def test_none_preserves_original_bytes(self) -> None:
        self.assertIs(preprocess_image(self.content, "none"), self.content)

    def test_gray_clahe_outputs_decodable_grayscale_png(self) -> None:
        output = preprocess_image(self.content, "gray-clahe")
        decoded = cv2.imdecode(
            np.frombuffer(output, dtype=np.uint8), cv2.IMREAD_UNCHANGED
        )
        self.assertIsNotNone(decoded)
        self.assertEqual(decoded.ndim, 2)
        self.assertNotEqual(output, self.content)

    def test_unknown_strategy_is_rejected(self) -> None:
        with self.assertRaises(ValueError):
            preprocess_image(self.content, "unknown")


if __name__ == "__main__":
    unittest.main()
