"""Check the shipped images, including the shared borders and packed channels."""
import unittest

import numpy as np
from PIL import Image

from bake_foundry import FINISHES, N, OUT


class SurfaceTest(unittest.TestCase):
    def test_channels_and_borders(self):
        for name, (_, _, rough, metal, _) in FINISHES.items():
            for channel in ("color", "normal", "ormh"):
                with self.subTest(name=name, channel=channel):
                    image = OUT / f"{name}_{channel}.webp"
                    with Image.open(image) as src:
                        tile = np.asarray(src, dtype=float) / 255
                    self.assertEqual(tile.shape, (N, N, 4 if channel == "ormh" else 3))
                    if channel == "normal":
                        self.assertLess(abs(np.linalg.norm(tile * 2 - 1, axis=-1) - 1).max(), .008)
                    if channel == "ormh":
                        self.assertAlmostEqual(tile[..., 1].mean(), rough, delta=.04)
                        self.assertAlmostEqual(tile[..., 2].mean(), metal, delta=.05)
                        self.assertGreater(np.ptp(tile[..., 3]), .05)
                    for axis in [tile, tile.transpose(1, 0, 2)]:
                        seam = abs(axis[0] - axis[-1]).mean()
                        self.assertLess(seam, np.percentile(abs(np.diff(axis, axis=0)).mean(axis=(1, 2)), 99) * 1.5 + .003)


if __name__ == "__main__":
    unittest.main()
