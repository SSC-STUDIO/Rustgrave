#!/usr/bin/env python3
"""Warm the graveyard plate's purple masonry (mausoleums/tomb walls) toward rust
stone, without touching the greens/ground. RGB only; alpha (silhouettes, redraw
tests) is preserved.

    python3 tools/warm_graveyard_masonry.py
"""
from __future__ import annotations

import numpy as np
from PIL import Image

PATH = "assets/redrawn/env/parallax_graveyard.png"
STRENGTH = 0.55


def main() -> None:
    im = Image.open(PATH).convert("RGBA")
    a = np.array(im).astype(np.float32)
    rgb = a[..., :3]
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    # blue/purple cast only (masonry, shadows), not grass
    cast = (b > r + 6.0) & (b >= g + 2.0) & (a[..., 3] > 8)
    target = np.stack([r * 1.06 + 6.0, g * 1.00 + 2.0, b * 0.70], axis=-1)
    rgb[cast] = rgb[cast] * (1.0 - STRENGTH) + target[cast] * STRENGTH
    out = np.dstack([np.clip(rgb, 0, 255), a[..., 3]]).astype(np.uint8)
    Image.fromarray(out, "RGBA").save(PATH)
    print("warmed", PATH, "px:", int(cast.sum()))


if __name__ == "__main__":
    main()
