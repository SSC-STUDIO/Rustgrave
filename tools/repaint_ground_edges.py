#!/usr/bin/env python3
"""Repaint the purple ground end-caps of the graveyard platforms:

  assets/env/tile_fill_edge_l.png / tile_fill_edge_r.png
  assets/env/tile_top_left.png    / tile_top_right.png
  (+ 4x QHD companions)

Alpha silhouettes are preserved; only RGB is remapped to the soil/grass/rust
palette used by the rest of the ground.

    python3 tools/repaint_ground_edges.py
"""
from __future__ import annotations

import numpy as np
from PIL import Image

EDGE = [
    ("assets/env/tile_fill_edge_l.png", True, False),
    ("assets/env/tile_fill_edge_r.png", False, True),
    ("assets/env/tile_top_left.png", True, True),
    ("assets/env/tile_top_right.png", False, True),
]
SOIL = (34, 26, 34)
SOIL_D = (20, 15, 22)
SOIL_L = (52, 42, 50)
GRASS_D = (34, 52, 20)
GRASS = (56, 82, 30)
GRASS_L = (78, 108, 44)
EDGE_D = (24, 16, 14)
RUST = (106, 58, 30)


def repaint(path: str, left: bool, top: bool) -> None:
    im = Image.open(path).convert("RGBA")
    a = np.array(im).astype(np.float32)
    alpha = a[..., 3]
    h, w = alpha.shape
    rgb = np.zeros((h, w, 3), np.float32)
    for y in range(h):
        for x in range(w):
            # the outer 2 logical px are the cut face
            edge_col = (x < 2) if left else (x >= w - 2)
            if top and y < 4:
                c = GRASS_D if y < 1 else (GRASS if y < 3 else GRASS_L)
            elif edge_col:
                c = EDGE_D if (x + y) % 3 else RUST
            else:
                r = (x * 73856093 ^ y * 19349663) & 0x7FFFFFFF
                c = SOIL if r % 5 else (SOIL_D if r % 2 else SOIL_L)
            rgb[y, x] = c
    out = np.dstack([np.clip(rgb, 0, 255), alpha]).astype(np.uint8)
    Image.fromarray(out, "RGBA").save(path)
    qhd = path.replace("assets/env/", "assets/qhd/env/")
    Image.fromarray(out, "RGBA").resize((w * 4, h * 4), Image.NEAREST).save(qhd)
    print("repainted", path, "+", qhd)


if __name__ == "__main__":
    for p, left, top in EDGE:
        repaint(p, left, top)
