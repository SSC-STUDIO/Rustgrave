#!/usr/bin/env python3
"""Warm the purple cast on the grave-cross prop (and its QHD companion) toward
weathered rust-brown stone; grass stays green. RGB only, alpha preserved.

    python3 tools/warm_grave_cross.py
"""
from __future__ import annotations

import numpy as np
from PIL import Image

PATHS = ["assets/env/grave_cross.png", "assets/qhd/env/grave_cross.png"]


def main() -> None:
    for path in PATHS:
        im = Image.open(path).convert("RGBA")
        a = np.array(im).astype(np.float32)
        rgb, alpha = a[..., :3], a[..., 3]
        r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
        # purple cast: blue > red, not the green grass
        cast = (b > r + 4.0) & (g < r + 30.0) & (alpha > 8)
        target = np.stack([r * 1.18 + 8.0, g * 0.98 + 3.0, b * 0.58], axis=-1)
        rgb[cast] = rgb[cast] * 0.35 + target[cast] * 0.65
        out = np.dstack([np.clip(rgb, 0, 255), alpha]).astype(np.uint8)
        Image.fromarray(out, "RGBA").save(path)
        print("warmed", path, "px", int(cast.sum()))


if __name__ == "__main__":
    main()
