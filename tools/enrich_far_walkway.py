#!/usr/bin/env python3
"""Give the title's far catwalk (assets/title/far_walkway.png + QHD companion) a
readable steel structure: a moonlit top rim, rivets, plank seams on the deck and
rust streaks running down the braces. Alpha/silhouette stays identical.

    python3 tools/enrich_far_walkway.py
"""
from __future__ import annotations

import numpy as np
from PIL import Image

PATHS = ["assets/title/far_walkway.png", "assets/qhd/title/far_walkway.png"]
BASE_ROWS = 34.0  # authored logical height

RIM = (172, 168, 172)
RAIL = (122, 100, 86)
DECK = (122, 98, 82)
DECK_D = (64, 48, 40)
SEAM = (26, 22, 22)
RIVET = (176, 146, 108)
RUST = (146, 70, 28)
RUST_D = (96, 44, 20)
BRACE = (82, 60, 48)


def repaint(path: str) -> None:
    im = Image.open(path).convert("RGBA")
    a = np.array(im).astype(np.float32)
    rgb, alpha = a[..., :3], a[..., 3]
    h, w = rgb.shape[:2]
    sy = h / BASE_ROWS
    sx = w / 384.0
    for y in range(h):
        ry = y / sy
        for x in range(w):
            if alpha[y, x] < 8:
                continue
            rx = x / sx
            if ry < 1.6:
                rgb[y, x] = RIM
            elif ry < 5.2:
                rgb[y, x] = RAIL
            elif ry < 8.6:
                # 甲板前脸：横缝 + 顶排铆钉 + 从铆钉往下爬的锈水（更明显的铁锈色）
                if int(rx) % 24 < 1:
                    c = SEAM
                elif ry < 6.4 and int(rx) % 8 < 1:
                    c = RIVET
                elif int(rx) % 8 < 1 and ry >= 6.4:
                    c = RUST if (int(rx) * 7 + int(ry * 10)) % 4 else RUST_D
                elif ry < 7.2:
                    c = DECK
                else:
                    c = DECK_D
                rgb[y, x] = c
            else:
                c = BRACE
                # 支架：更长的锈水 + 偶发锈斑
                if int(rx) % 12 < 1 and ry < 15.5:
                    c = RUST if int(rx) % 36 < 12 else RUST_D
                elif int(rx) % 31 < 3 and ry < 11.5:
                    c = RUST_D
                rgb[y, x] = c
    out = np.dstack([np.clip(rgb, 0, 255), alpha]).astype(np.uint8)
    Image.fromarray(out, "RGBA").save(path)
    print("enriched", path)


if __name__ == "__main__":
    for p in PATHS:
        repaint(p)
