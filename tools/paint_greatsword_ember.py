#!/usr/bin/env python3
"""Give the Ember Knight's greatsword a hot ember edge (ICEY-style glowing weapon
accent): top silhouette edge burns orange-white, second row dims to rust; a few
ember chips along the blade. 1x + QHD companions are updated together.

    python3 tools/paint_greatsword_ember.py
"""
from __future__ import annotations

import os

import numpy as np
from PIL import Image

PATHS = ["assets/player/greatsword_back.png", "assets/player/greatsword_planted.png"]
QHD = {"assets/player/greatsword_back.png": "assets/qhd/player/greatsword_back.png",
       "assets/player/greatsword_planted.png": "assets/qhd/player/greatsword_planted.png"}
HOT = (255, 168, 72)
HOT2 = (240, 120, 36)
DIM = (196, 78, 22)


def paint(path: str) -> None:
    im = Image.open(path).convert("RGBA")
    a = np.array(im).astype(np.float32)
    rgb, alpha = a[..., :3].copy(), a[..., 3].copy()
    h, w = alpha.shape
    solid = alpha > 20
    pad = np.pad(solid, 1)
    top_edge = solid & ~np.pad(solid, 1)[:-2, 1:-1]
    # second row under the top edge
    second = solid & ~top_edge & np.pad(top_edge, 1)[:-2, 1:-1]
    rng = np.random.default_rng(0x454D4253)
    for y in range(h):
        for x in range(w):
            if not solid[y, x]:
                continue
            if top_edge[y, x]:
                c = HOT if (x * 7 + y * 3) % 5 else HOT2
            elif second[y, x]:
                c = DIM
            else:
                continue
            k = rng.uniform(0.9, 1.08)
            rgb[y, x] = np.clip(np.array(c, np.float32) * k, 0, 255)
    # a few ember chips on the blade body
    for _ in range(30):
        y = int(rng.random() * h)
        x = int(rng.random() * w)
        if solid[y, x] and not top_edge[y, x]:
            if rng.random() < 0.35:
                rgb[y, x] = (255, 196, 96)
    out = np.dstack([np.clip(rgb, 0, 255), alpha]).astype(np.uint8)
    Image.fromarray(out, "RGBA").save(path)
    q = QHD.get(path, "")
    if q and os.path.exists(q):
        Image.fromarray(out, "RGBA").resize((w * 4, h * 4), Image.NEAREST).save(q)
        print("painted", path, "+ QHD")
    else:
        print("painted", path)


if __name__ == "__main__":
    for p in PATHS:
        paint(p)
