#!/usr/bin/env python3
"""Recolour the keeper statue/stele art from purple-brown to weathered grey stone
with rust streaks, so the play layer's purple grade doesn't turn it into a
lavender block.

  assets/env/statue_keeper.png + assets/qhd/env/statue_keeper.png (alpha kept)

Deterministic, in place:  python3 tools/repaint_statue_keeper.py
"""
from __future__ import annotations

import numpy as np
from PIL import Image

PATHS = ["assets/env/statue_keeper.png", "assets/qhd/env/statue_keeper.png"]

STONE_D = (44, 44, 50)
STONE = (86, 86, 92)
STONE_L = (132, 132, 138)
STONE_HI = (172, 172, 176)
RUST = (122, 62, 28)


def repaint(path: str) -> None:
    im = Image.open(path).convert("RGBA")
    a = np.array(im).astype(np.float32)
    rgb, alpha = a[..., :3], a[..., 3]
    lum = rgb.mean(axis=2)
    h, w = lum.shape
    lo, hi = float(lum.min()), float(lum.max())
    t = (lum - lo) / max(hi - lo, 1.0)
    out = np.zeros_like(rgb)
    for y in range(h):
        for x in range(w):
            k = t[y, x]
            if k < 0.25:
                c = STONE_D
            elif k < 0.55:
                c = STONE
            elif k < 0.8:
                c = STONE_L
            else:
                c = STONE_HI
            out[y, x] = c
    # rust streaks following the vertical folds: low-frequency hash per column
    for y in range(h):
        for x in range(w):
            n = (x * 92837111 + y * 689287499) & 0x7FFFFFFF
            if t[y, x] < 0.4 and n % 100 < 11:
                out[y, x] = RUST
    res = np.dstack([np.clip(out, 0, 255), alpha]).astype(np.uint8)
    Image.fromarray(res, "RGBA").save(path)
    print("repainted", path)


if __name__ == "__main__":
    for p in PATHS:
        repaint(p)
