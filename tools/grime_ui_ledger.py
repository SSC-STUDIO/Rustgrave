#!/usr/bin/env python3
"""Give the settings ledger / controls paper the Rustgrave weather: soot stains,
rust water marks, burnt edges, rusted stitches and drips. Deterministic, in-place.

    python3 tools/grime_ui_ledger.py
"""
from __future__ import annotations

import numpy as np
from PIL import Image

ROOT = "assets/ui/objects"
RNG = np.random.default_rng(0x52555354)  # "RUST"

DARK = np.array([54, 38, 24], np.float32)     # soot
RUST = np.array([122, 60, 26], np.float32)    # iron water
GOLD = np.array([196, 162, 92], np.float32)   # stitch gold
RUST_STITCH = np.array([128, 70, 34], np.float32)


def parchment_mask(rgb: np.ndarray, alpha: np.ndarray) -> np.ndarray:
    lum = rgb.mean(axis=2)
    warm = rgb[..., 0] > rgb[..., 2] + 6
    return (alpha > 128) & (lum > 140) & warm


def blend_spot(rgb: np.ndarray, mask: np.ndarray, cx: int, cy: int,
               radius: float, color: np.ndarray, strength: float,
               ring: bool = False) -> None:
    h, w = mask.shape
    r = int(radius)
    x0, x1 = max(0, cx - r), min(w, cx + r + 1)
    y0, y1 = max(0, cy - r), min(h, cy + r + 1)
    if x0 >= x1 or y0 >= y1:
        return
    ys, xs = np.mgrid[y0:y1, x0:x1]
    d = np.sqrt((xs - cx) ** 2 + (ys - cy) ** 2) / max(radius, 1e-3)
    t = np.clip(1.0 - d, 0.0, 1.0) ** 1.6
    if ring:
        t = np.clip(1.0 - np.abs(d - 0.78) / 0.22, 0.0, 1.0) ** 1.2
    t *= mask[y0:y1, x0:x1] * strength
    sub = rgb[y0:y1, x0:x1]
    rgb[y0:y1, x0:x1] = sub * (1.0 - t[..., None]) + color * t[..., None]


def grime(path: str, page_rects: list[tuple[int, int, int, int]], streaks: int,
          stitch: bool) -> None:
    im = Image.open(path).convert("RGBA")
    a = np.array(im).astype(np.float32)
    rgb, alpha = a[..., :3], a[..., 3]
    mask = parchment_mask(rgb, alpha)
    ys, xs = np.nonzero(mask)
    if len(xs) == 0:
        raise SystemExit(f"no parchment pixels in {path}")

    # 0. the paper itself has aged: warm grey-brown, not clean cream
    rgb[mask] = rgb[mask] * np.array([0.965, 0.93, 0.865], np.float32) + np.array([2.0, 1.0, 0.0], np.float32)

    # 1. soot blots and rust water rings
    for i in range(20):
        idx = int(RNG.integers(len(xs)))
        cx, cy = int(xs[idx]), int(ys[idx])
        ring = i % 7 == 0
        radius = float(RNG.uniform(6.0, 24.0))
        rust = i % 3 == 0
        blend_spot(rgb, mask, cx, cy, radius, RUST if rust else DARK,
                   float(RNG.uniform(0.10, 0.24)), ring=ring)

    # 2. burnt / sooty edges: dark gradient around every page border
    for (px, py, pw, ph) in page_rects:
        for y in range(py, py + ph):
            for x in range(px, px + pw):
                if not mask[y, x]:
                    continue
                d = min(x - px, px + pw - 1 - x, y - py, py + ph - 1 - y)
                if d < 18:
                    t = (1.0 - d / 18.0) ** 2 * 0.26
                    rgb[y, x] = rgb[y, x] * (1 - t) + DARK * t

    # 3. rust drips running down from the top edge
    for _ in range(streaks):
        idx = int(RNG.integers(len(xs)))
        sx = int(xs[idx])
        col_ys = ys[xs == sx]
        if len(col_ys) == 0:
            continue
        top = int(col_ys.min())
        run = int(RNG.integers(14, 52))
        width = int(RNG.integers(1, 4))
        for dy in range(run):
            y = top + dy
            if y >= rgb.shape[0]:
                break
            fade = (1.0 - dy / run) ** 1.2
            for dx in range(width):
                x = sx + dx
                if x >= rgb.shape[1] or not mask[y, x]:
                    continue
                rgb[y, x] = rgb[y, x] * (1 - 0.32 * fade) + RUST * (0.32 * fade)

    # 3b. rust scuffs on the leather cover (not the paper)
    leather = (alpha > 128) & ~mask
    lys, lxs = np.nonzero(leather)
    for i in range(16):
        idx = int(RNG.integers(len(lxs)))
        cx, cy = int(lxs[idx]), int(lys[idx])
        radius = float(RNG.uniform(4.0, 14.0))
        blend_spot(rgb, leather, cx, cy, radius, RUST, float(RNG.uniform(0.12, 0.28)))

    # 4. rusted stitches / brass fittings
    if stitch:
        gold = (np.abs(rgb - GOLD).max(axis=2) < 34) & (alpha > 128)
        gys, gxs = np.nonzero(gold)
        take = RNG.random(len(gxs)) < 0.36
        for x, y in zip(gxs[take], gys[take]):
            k = float(RNG.uniform(0.30, 0.7))
            rgb[y, x] = rgb[y, x] * (1 - k) + RUST_STITCH * k

    out = np.dstack([np.clip(rgb, 0, 255), alpha]).astype(np.uint8)
    Image.fromarray(out, "RGBA").save(path)
    print("grimed", path)


if __name__ == "__main__":
    # ledger.png: two pages inside the leather cover (960x560, 9-slice)
    grime(f"{ROOT}/ledger.png",
          page_rects=[(24, 24, 444, 512), (492, 24, 444, 512)],
          streaks=18, stitch=True)
    # paper.png: the controls sheets (460x480)
    grime(f"{ROOT}/paper.png", page_rects=[(10, 10, 440, 460)], streaks=8, stitch=False)
