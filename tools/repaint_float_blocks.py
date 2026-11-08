#!/usr/bin/env python3
"""Turn the hovering church slabs (lavender) into rusted iron/stone footings.

Keeps every tile's alpha silhouette (the overhang shapes and the redraw alpha
tests depend on it) and recolours by vertical band: lit top edge, iron face,
rivets, dark hanging rock and rust streaks.

  assets/env/float_*.png and assets/qhd/env/float_*.png

Deterministic, in place:  python3 tools/repaint_float_blocks.py
"""
from __future__ import annotations

import glob
import os
import numpy as np
from PIL import Image

TOP_HI = (186, 150, 104)
TOP = (128, 100, 72)
FACE = (82, 66, 54)
BODY = (52, 42, 36)
HANG = (30, 23, 20)
RUST = (126, 62, 28)
RUST_HI = (168, 90, 40)
RIVET = (176, 128, 82)


def lerp(a, b, t):
    return tuple(int(round(a[i] * (1 - t) + b[i] * t)) for i in range(3))


def repaint(path: str) -> None:
    im = Image.open(path).convert("RGBA")
    arr = np.array(im).astype(np.int32)
    h, w = arr.shape[:2]
    alpha = arr[..., 3]
    ys, xs = np.mgrid[0:h, 0:w]
    t = ys.astype(np.float32) / max(h - 1, 1)
    trow = (np.arange(h, dtype=np.float32) / max(h - 1, 1))
    # base bands
    rgb = np.zeros((h, w, 3), np.float32)
    for y in range(h):
        ty = trow[y]
        if ty < 0.10:
            c = TOP_HI
        elif ty < 0.24:
            c = TOP
        elif ty < 0.52:
            c = FACE
        elif ty < 0.74:
            c = BODY
        else:
            c = HANG
        rgb[y, :, :] = c
    # deterministic rust mottling
    n = (xs * 374761393 + ys * 668265263) & 0x7FFFFFFF
    rust = (n % 100 < 9) & (t > 0.16)
    rust_hi = (n % 100 < 2) & (t > 0.30)
    rgb[rust] = RUST
    rgb[rust_hi] = RUST_HI
    # rivets on the lit surface, every 8 logical px, scaled for QHD
    k = max(1, w // 16)
    for y in range(max(1, h // 16), max(2, h // 7)):
        for x in range(w):
            if (x % (8 * k)) // k == 2 and y % max(1, (h // 14)) == 0:
                rgb[y, x] = RIVET
    # low jagged edge highlight under the top
    edge_y = max(1, int(h * 0.24))
    if edge_y < h:
        hi = (n[edge_y, :] % 3 == 0)
        rgb[edge_y, hi] = TOP_HI
    out = np.dstack([np.clip(rgb, 0, 255), alpha]).astype(np.uint8)
    Image.fromarray(out, "RGBA").save(path)
    print("repainted", path)


if __name__ == "__main__":
    for src in sorted(glob.glob("assets/env/float_*.png")):
        repaint(src)
        repaint(os.path.join("assets/qhd/env", os.path.basename(src)))
