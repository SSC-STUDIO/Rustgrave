#!/usr/bin/env python3
"""Give the title's trip-hammer sprites the same 1px near-black outline the rest of
the scene's metal work uses (user: '模型的黑边要统一'). Works on the 1x PNG and its
4x QHD companion (if present). Alpha silhouettes are preserved; outline pixels take
the alpha of their neighbours so anti-aliased edges stay clean.

    python3 tools/outline_title_sprites.py
"""
from __future__ import annotations

import os

import numpy as np
from PIL import Image

NAMES = ["hammer_body", "hammer_head", "hammer_arm"]
INK = (10, 7, 9)


def outline(path: str) -> None:
    im = Image.open(path).convert("RGBA")
    a = np.array(im).astype(np.float32)
    rgb, alpha = a[..., :3], a[..., 3]
    h, w = alpha.shape
    solid = alpha > 20
    # 4-neighbour dilation of the silhouette
    pad = np.pad(solid, 1)
    grown = (pad[:-2, 1:-1] | pad[2:, 1:-1] | pad[1:-1, :-2] | pad[1:-1, 2:])
    ring = grown & ~solid
    if not ring.any():
        print("no outline needed", path)
        return
    # outline alpha eased from neighbouring solid alpha
    ring_alpha = np.zeros_like(alpha)
    neigh = (np.pad(alpha, 1)[:-2, 1:-1] + np.pad(alpha, 1)[2:, 1:-1]
             + np.pad(alpha, 1)[1:-1, :-2] + np.pad(alpha, 1)[1:-1, 2:]) / 4.0
    ring_alpha[ring] = np.clip(neigh[ring] * 0.92, 0, 255)
    for c in range(3):
        rgb[..., c][ring] = INK[c]
    alpha[ring] = ring_alpha[ring]
    out = np.dstack([np.clip(rgb, 0, 255), np.clip(alpha, 0, 255)]).astype(np.uint8)
    Image.fromarray(out, "RGBA").save(path)
    print("outlined", path, "px", int(ring.sum()))


def main() -> None:
    for name in NAMES:
        p = f"assets/title/{name}.png"
        if os.path.exists(p):
            outline(p)
            q = f"assets/qhd/title/{name}.png"
            if os.path.exists(q):
                outline(q)


if __name__ == "__main__":
    main()
