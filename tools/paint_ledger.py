#!/usr/bin/env python3
"""Repaint the settings ledger (assets/ui/objects/ledger.png) into a weathered
graveyard ledger: worn leather border + stitched binding + raised spine bands,
sepia pages with foxing, creases, page-block edges and a soft vignette.

Alpha silhouette (rounded book shape) is preserved; the ink stays readable.

    python3 tools/paint_ledger.py
"""
from __future__ import annotations

import numpy as np
from PIL import Image

PATH = "assets/ui/objects/ledger.png"


def main() -> None:
    im = Image.open(PATH).convert("RGBA")
    a = np.array(im).astype(np.float32)
    rgb = a[..., :3].copy()
    alpha = a[..., 3].copy()
    h, w = alpha.shape
    opaque = alpha > 8
    lum = (0.3 * rgb[..., 0] + 0.59 * rgb[..., 1] + 0.11 * rgb[..., 2])
    xx, yy = np.meshgrid(np.arange(w), np.arange(h))
    seam = np.abs(xx - 480.0) < 16.0
    pages = opaque & (lum > 120.0) & ~seam
    leather = opaque & ~pages

    rng = np.random.default_rng(0x4C454447)
    # ---- pages: warm sepia + foxing + creases + vignette
    base = np.zeros((h, w, 3), np.float32)
    t = np.clip((yy - 18.0) / 524.0, 0.0, 1.0)
    base[..., 0] = 212.0 - 26.0 * t
    base[..., 1] = 192.0 - 26.0 * t
    base[..., 2] = 152.0 - 26.0 * t
    grain = rng.normal(0.0, 4.0, (h, w, 1))
    base += grain
    # 中央装订处与外侧边缘压暗
    seam_dark = np.clip(1.0 - np.abs(xx - 480.0) / 120.0, 0.0, 1.0)[..., None] * 0.18
    edge_dark = np.clip((np.minimum(xx - 26.0, 934.0 - xx)) / 60.0, 0.0, 1.0)
    edge_dark = np.clip(edge_dark, 0.0, 1.0)[..., None] * 0.10
    base *= (1.0 - seam_dark) * (1.0 - edge_dark)
    rgb[pages] = rgb[pages] * 0.35 + base[pages] * 0.65
    # foxing: brown blotches
    for _ in range(110):
        cx = int(rng.random() * w)
        cy = int(rng.random() * h)
        if cy >= h or cx >= w or not pages[cy, cx]:
            continue
        rad = int(2 + rng.random() * 8)
        col = rng.uniform(0.07, 0.20)
        y0, y1 = max(0, cy - rad), min(h, cy + rad + 1)
        x0, x1 = max(0, cx - rad), min(w, cx + rad + 1)
        dy = np.arange(y0, y1)[:, None] - cy
        dx = np.arange(x0, x1)[None, :] - cx
        disc = (dx * dx + dy * dy) <= rad * rad
        patch = rgb[y0:y1, x0:x1]
        patch[disc] = patch[disc] * (1.0 - col) + np.array([96, 66, 34]) * col
    # creases: a few light/dark diagonal folds
    for k in range(7):
        x0 = int(rng.random() * w)
        y0 = int(rng.random() * h)
        length = int(80 + rng.random() * 260)
        ang = rng.uniform(-0.9, 0.9)
        light = rng.random() < 0.5
        for s in range(length):
            x = int(x0 + s * 0.35)
            y = int(y0 + s * np.sin(ang))
            if 0 <= x < w and 0 <= y < h and pages[y, x]:
                c = 9 if light else -8
                rgb[y, x] = np.clip(rgb[y, x] + c, 0, 255)
    # ---- leather: worn border + stitching + corner scuffs
    lbase = np.zeros((h, w, 3), np.float32)
    lbase[...] = (38, 24, 17)
    grain_l = rng.normal(0.0, 6.0, (h, w, 1))
    lbase += grain_l
    streak = (np.sin(yy * 0.35 + rng.normal(0, 1, (h, 1))) * 6.0)[..., None]
    lbase += streak
    rgb[leather] = lbase[leather] * 0.7 + rgb[leather] * 0.3
    # stitching just inside the outer border
    stitch = np.array([160, 118, 66], np.float32)
    for y in range(10, h - 8):
        for x in (12, w - 13):
            if (y // 5) % 2 == 0 and alpha[y, x] > 8:
                rgb[y, x] = rgb[y, x] * 0.3 + stitch * 0.7
    for x in range(14, w - 12):
        for y in (8, h - 9):
            if (x // 5) % 2 == 0 and alpha[y, x] > 8:
                rgb[y, x] = rgb[y, x] * 0.3 + stitch * 0.7
    # corner scuffs
    for cx, cy in [(18, 18), (w - 19, 18), (18, h - 19), (w - 19, h - 19)]:
        for dy in range(-14, 15):
            for dx in range(-14, 15):
                x, y = cx + dx, cy + dy
                if 0 <= x < w and 0 <= y < h and leather[y, x] and dx * dx + dy * dy > 30:
                    rgb[y, x] = np.clip(rgb[y, x] * 0.6 + np.array([92, 60, 38]) * 0.4, 0, 255)
    # ---- spine: raised bands
    for cy in (140, 280, 420):
        for dy in range(-3, 4):
            y = cy + dy
            if 0 <= y < h:
                band = rgb[y, 470:490]
                shade = 1.25 if dy == 0 else (0.8 if dy < 0 else 1.05)
                rgb[y, 470:490] = np.clip(band * shade, 0, 255)
    # ---- page-block edges: thin stacked paper layers just inside the border
    for x in range(26, 32):
        for y in range(24, h - 24):
            if opaque[y, x]:
                rgb[y, x] = np.clip(rgb[y, x] * 0.6 + np.array([176, 156, 118]) * 0.4, 0, 255)
        rgb[24, x] = np.array([120, 100, 70])
    for x in range(w - 32, w - 26):
        for y in range(24, h - 24):
            if opaque[y, x]:
                rgb[y, x] = np.clip(rgb[y, x] * 0.6 + np.array([176, 156, 118]) * 0.4, 0, 255)
    out = np.dstack([np.clip(rgb, 0, 255), alpha]).astype(np.uint8)
    Image.fromarray(out, "RGBA").save(PATH)
    print("painted", PATH, im.size)


if __name__ == "__main__":
    main()
