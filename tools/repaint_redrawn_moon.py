#!/usr/bin/env python3
"""Repaint the moon inside assets/redrawn/env/parallax_sky.png (2816x1792).

The authored/AI plate's moon was a flat dotted magenta disc; in-engine the rust
grade turns it into a white pixel grid. This paints a proper bone/rust moon with
craters, limb darkening and a soft halo, leaving the plate's clouds untouched.
Deterministic, in place:

    python3 tools/repaint_redrawn_moon.py
"""
from __future__ import annotations

import math
import numpy as np
from PIL import Image

PATH = "assets/redrawn/env/parallax_sky.png"
CX, CY, R = 1525, 500, 240            # moon in the full 2816x1792 plate
HALO = 320

rng = np.random.default_rng(0x4D4F4F4E)


def main() -> None:
    im = Image.open(PATH).convert("RGBA")
    a = np.array(im).astype(np.float32)
    rgb = a[..., :3]
    h, w = rgb.shape[:2]

    # 1. sample the cloud bed around the moon so the erased disc keeps the sky
    ring = []
    for ang in np.linspace(0, math.tau, 96, endpoint=False):
        for rr in (R + 60, R + 80, R + 100):
            x = int(CX + math.cos(ang) * rr)
            y = int(CY + math.sin(ang) * rr)
            if 0 <= x < w and 0 <= y < h:
                ring.append(rgb[y, x])
    bed = np.median(np.array(ring), axis=0)

    # 2. craters: deterministic (angle, distance, radius)
    craters = []
    for _ in range(22):
        ang = rng.uniform(0, math.tau)
        dist = rng.uniform(0.0, R * 0.78)
        craters.append((ang, dist, rng.uniform(10.0, 40.0)))

    # 3. paint halo first (blend toward the bed), then the disc
    y0, y1 = max(0, CY - HALO - 2), min(h, CY + HALO + 3)
    x0, x1 = max(0, CX - HALO - 2), min(w, CX + HALO + 3)
    ys, xs = np.mgrid[y0:y1, x0:x1]
    dx, dy = xs - CX, ys - CY
    d = np.hypot(dx, dy)
    halo = np.clip(1.0 - (d - R) / (HALO - R), 0.0, 1.0) ** 2.4 * 0.5
    sub = rgb[y0:y1, x0:x1]
    rgb[y0:y1, x0:x1] = sub * (1.0 - halo[..., None]) + np.array([214.0, 186.0, 150.0]) * halo[..., None]

    disc = d <= R
    # light from the upper left; the lower right falls into rust
    lit = np.clip(0.52 - (dx * 0.35 + dy * 0.55) / (R * 1.4), 0.0, 1.0)
    base = np.array([96.0, 70.0, 54.0]) * (1.0 - lit[..., None]) + np.array([236.0, 218.0, 186.0]) * lit[..., None]
    limb = 1.0 - np.clip(d / R, 0.0, 1.0) ** 3.2 * 0.55
    col = base * limb[..., None]
    # craters on the full 2D grid, only disc pixels get written later
    for ang, dist, rad in craters:
        ccx = CX + math.cos(ang) * dist
        ccy = CY + math.sin(ang) * dist
        cd = np.hypot(xs - ccx, ys - ccy)
        depth = np.clip(1.0 - cd / rad, 0.0, 1.0) ** 0.7
        col *= 1.0 - 0.30 * depth[..., None]
        rim = (cd <= rad) & (ys - ccy < -rad * 0.35)
        col[rim] += np.array([26.0, 22.0, 14.0]) * depth[rim, None]
    # speckle
    n = ((xs * 374761393 + ys * 668265263) & 0x7FFFFFFF)
    speck = (n % 131 < 4) & disc
    col[speck] += np.array([18.0, 15.0, 9.0])
    target = rgb[y0:y1, x0:x1]
    target[disc] = np.clip(col[disc], 0, 255)

    # 4. a thin cloud wisp crossing the lower left, so the moon sits inside the sky
    for i in range(90):
        t = i / 89.0
        x = CX - R - 20 + t * (R * 1.7)
        y = CY + R * 0.55 - t * 26.0 + math.sin(t * math.pi) * 18.0
        for ox in range(-8, 9):
            for oy in range(-4, 5):
                px, py = int(x + ox), int(y + oy)
                if 0 <= px < w and 0 <= py < h:
                    k = (1.0 - abs(ox) / 9.0) * (1.0 - abs(oy) / 5.0) * (1.0 - t) * 0.30
                    rgb[py, px] = np.clip(rgb[py, px] * (1.0 - k) + bed * k, 0, 255)

    Image.fromarray(np.dstack([np.clip(rgb, 0, 255), a[..., 3]]).astype(np.uint8), "RGBA").save(PATH)
    print("repainted", PATH)


if __name__ == "__main__":
    main()
