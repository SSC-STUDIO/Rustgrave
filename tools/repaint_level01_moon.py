#!/usr/bin/env python3
"""Repaint Level01's sky moon: the authored plate's flat magenta disc becomes a
bone/rust pixel moon with real craters, limb darkening and a soft halo.
Deterministic, in place.  python3 tools/repaint_level01_moon.py
"""
from __future__ import annotations

import math
import numpy as np
from PIL import Image

PATH = "assets/env/parallax_sky.png"
CX, CY, R = 202, 64, 34          # moon centre / radius in the 352x224 plate
HALO_R = 50

rng = np.random.default_rng(0x4D4F4F4E)  # "MOON"


def lerp(a, b, t: float):
    return a * (1.0 - t) + b * t


def main() -> None:
    im = Image.open(PATH).convert("RGBA")
    a = np.array(im).astype(np.float32)
    rgb = a[..., :3]
    h, w = rgb.shape[:2]

    # 1. sample the sky just around the old moon so the erased disc keeps the cloud bed
    ring = []
    for ang in np.linspace(0, math.tau, 64, endpoint=False):
        for rr in (R + 14, R + 20, R + 26):
            x = int(round(CX + math.cos(ang) * rr))
            y = int(round(CY + math.sin(ang) * rr))
            if 0 <= x < w and 0 <= y < h:
                ring.append(rgb[y, x])
    bed = np.mean(np.array(ring), axis=0)

    # 2. craters: (angle, distance, radius) — deterministic
    craters = []
    for _ in range(9):
        ang = rng.uniform(0, math.tau)
        dist = rng.uniform(0.0, R * 0.72)
        craters.append((ang, dist, rng.uniform(3.0, 9.5)))

    # 3. paint the disc + halo
    for y in range(max(0, CY - HALO_R - 4), min(h, CY + HALO_R + 5)):
        for x in range(max(0, CX - HALO_R - 4), min(w, CX + HALO_R + 5)):
            dx, dy = x - CX, y - CY
            d = math.hypot(dx, dy)
            if d <= R:
                # light comes from the upper left: top-left bone, bottom-right rust
                lit = np.clip(0.5 - (dx * 0.35 + dy * 0.55) / (R * 1.4), 0.0, 1.0)
                base = lerp(np.array([96.0, 70.0, 54.0]), np.array([236.0, 218.0, 186.0]), lit)
                # limb darkening
                limb = 1.0 - (d / R) ** 3.2 * 0.55
                col = base * limb
                # craters: dark bowl + bright upper rim
                for ang, dist, rad in craters:
                    ccx = CX + math.cos(ang) * dist
                    ccy = CY + math.sin(ang) * dist
                    cd = math.hypot(x - ccx, y - ccy)
                    if cd <= rad:
                        depth = (1.0 - cd / rad) ** 0.7
                        col = col * (1.0 - 0.30 * depth)
                        if (y - ccy) < -rad * 0.35:
                            col = col + np.array([28.0, 24.0, 16.0]) * depth
                # a couple of bright ejecta specks
                n = int((x * 374761393 + y * 668265263) & 0x7FFFFFFF)
                if n % 97 < 3:
                    col = col + np.array([22.0, 18.0, 10.0])
                rgb[y, x] = np.clip(col, 0, 255)
            elif d <= HALO_R:
                # soft warm halo bleeding into the cloud bed
                t = 1.0 - (d - R) / (HALO_R - R)
                glow = (t ** 2.4) * 0.55
                rgb[y, x] = np.clip(lerp(rgb[y, x], np.array([214.0, 186.0, 150.0]), glow), 0, 255)

    # 4. a thin cloud wisp crossing the lower-left of the moon so it sits in the sky
    for i in range(26):
        t = i / 25.0
        x = CX - R - 6 + t * (R * 1.8)
        y = CY + R * 0.55 - t * 8.0 + math.sin(t * math.pi) * 5.0
        for dx in range(-2, 3):
            for dy in range(-1, 2):
                px, py = int(x + dx), int(y + dy)
                if 0 <= px < w and 0 <= py < h:
                    k = (1.0 - abs(dx) / 3.0) * (1.0 - abs(dy) / 2.0) * (1.0 - t) * 0.35
                    rgb[py, px] = np.clip(lerp(rgb[py, px], bed, k), 0, 255)

    Image.fromarray(np.dstack([np.clip(rgb, 0, 255), a[..., 3]]).astype(np.uint8), "RGBA").save(PATH)
    print("repainted", PATH)


if __name__ == "__main__":
    main()
