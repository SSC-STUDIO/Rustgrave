#!/usr/bin/env python3
"""Title-screen ironwork pass (2026-11-08 feedback):
  · assets/title/roof.png        ceiling truss → rusty patina + rivets + ember lattice
  · assets/title/pit_river.png   molten river → crust + hot veins instead of a flat glow
  · QHD companions updated (4x NEAREST, same alpha)

    python3 tools/paint_title_ironwork.py
"""
from __future__ import annotations

import numpy as np
from PIL import Image

TITLE = "assets/title/"
QHD = "assets/qhd/title/"


def save(path: str, rgb: np.ndarray, alpha: np.ndarray, qhd: bool) -> None:
    out = np.dstack([np.clip(rgb, 0, 255), np.clip(alpha, 0, 255)]).astype(np.uint8)
    Image.fromarray(out, "RGBA").save(path)
    if qhd:
        q = path.replace(TITLE, QHD)
        Image.fromarray(out, "RGBA").resize((out.shape[1] * 4, out.shape[0] * 4), Image.NEAREST).save(q)
    print("painted", path)


# ---------------------------------------------------------------- roof truss --
def paint_roof() -> None:
    im = Image.open(TITLE + "roof.png").convert("RGBA")
    a = np.array(im).astype(np.float32)
    rgb, alpha = a[..., :3].copy(), a[..., 3].copy()
    h, w = alpha.shape
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    lum = (0.3 * r + 0.59 * g + 0.11 * b) / 255.0
    opaque = alpha > 8
    # ceiling band (top) and warm lamp glows stay untouched
    yy = np.arange(h)[:, None]
    lamp = (r > 150) & (r > b + 60)
    truss = opaque & ~lamp & (yy >= 24)
    # rust patina: dark blue-grey steel -> warm rust iron, stronger toward the chords
    rust = np.stack([lum * 190 + 46, lum * 120 + 26, lum * 70 + 18], axis=-1)
    rust[..., 0] += (np.arange(w)[None, :] % 37 == 0) * 18
    rust[..., 1] -= 4
    rgb[truss] = rgb[truss] * 0.30 + rust[truss] * 0.70
    # ember lattice dashes: existing orange marks burn a little brighter
    dash = opaque & (r > g + 24) & (r > b + 40)
    rgb[dash] = np.clip(rgb[dash] * np.array([1.12, 0.98, 0.82]), 0, 255)
    # rivets along the two chords + hanger tops
    for y0 in (30, 62):
        for x in range(4, w - 4, 9):
            if opaque[y0:y0 + 2, x:x + 2].all():
                rgb[y0:y0 + 2, x:x + 2] = (178, 142, 104)
    for x in range(6, w - 6, 24):
        for y in range(70, h - 3, 6):
            if opaque[y, x] and opaque[y, x + 2]:
                rgb[y:y + 2, x:x + 2] = (120, 92, 66)
    # warm underlight on the lower flange (furnaces below)
    for y in range(h):
        if 60 <= y <= 66:
            rgb[y, :, 0] = np.clip(rgb[y, :, 0] * 1.10 + 6.0, 0, 255)
    save(TITLE + "roof.png", rgb, alpha, True)


# --------------------------------------------------------------- molten river --
def paint_river() -> None:
    im = Image.open(TITLE + "pit_river.png").convert("RGBA")
    a = np.array(im).astype(np.float32)
    alpha = a[..., 3].copy()
    h, w = alpha.shape
    rgb = np.zeros((h, w, 3), np.float32)
    rng = np.random.default_rng(0x52554D42)
    noise = rng.random((h, w))
    for y in range(h):
        t = y / float(h - 1)  # 0 = top crust edge, 1 = bottom of the river
        for x in range(w):
            if alpha[y, x] <= 8:
                continue
            v = noise[y, x]
            if t < 0.18:
                # ragged cooled crust
                c = (26, 16, 12) if v < 0.6 else (52, 28, 16)
            elif t < 0.32:
                c = (96, 40, 12) if v < 0.5 else (150, 62, 16)
            else:
                core = (t - 0.32) / 0.68
                # hot veins: slow diagonal bands + noise
                vein = 0.5 + 0.5 * np.sin((x * 0.11 + y * 0.35 + v * 2.2) * np.pi)
                k = np.clip(core * 0.85 + vein * 0.35, 0, 1)
                c = (int(120 + 135 * k), int(46 + 150 * k), int(10 + 90 * k * k))
            rgb[y, x] = c
    # dark crust islands drifting in the flow
    for _ in range(90):
        cx = int(rng.random() * (w - 6)) + 3
        cy = int(8 + rng.random() * (h - 14))
        if cy >= h - 3 or alpha[cy, cx] <= 8:
            continue
        rad = int(1 + rng.random() * 3)
        col = (30, 18, 14) if rng.random() < 0.7 else (70, 38, 22)
        for dy in range(-rad, rad + 1):
            for dx in range(-rad, rad + 1):
                yy, xx = cy + dy, cx + dx
                if 0 <= yy < h and 0 <= xx < w and dx * dx + dy * dy <= rad * rad:
                    rgb[yy, xx] = col
    save(TITLE + "pit_river.png", rgb, alpha, True)


if __name__ == "__main__":
    paint_roof()
    paint_river()
