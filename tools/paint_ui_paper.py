#!/usr/bin/env python3
"""Age the shared UI paper (assets/ui/objects/paper.png): warm tan fibres, foxing,
edge wear and a soft vignette so the 操作说明 / 日志 / 弹窗不再像干净的打印纸。
Alpha (torn/deckled contour) is preserved.

    python3 tools/paint_ui_paper.py
"""
from __future__ import annotations

import numpy as np
from PIL import Image

PATH = "assets/ui/objects/paper.png"


def main() -> None:
    im = Image.open(PATH).convert("RGBA")
    a = np.array(im).astype(np.float32)
    rgb, alpha = a[..., :3].copy(), a[..., 3].copy()
    h, w = alpha.shape
    opaque = alpha > 8
    rng = np.random.default_rng(0x50415045)
    xx, yy = np.meshgrid(np.arange(w), np.arange(h))
    # warm base with fibre noise and a slight top-to-bottom tone drift
    base = np.zeros((h, w, 3), np.float32)
    t = np.clip(yy / max(1.0, h - 1.0), 0, 1)
    base[..., 0] = 214.0 - 30.0 * t
    base[..., 1] = 196.0 - 30.0 * t
    base[..., 2] = 160.0 - 28.0 * t
    base += rng.normal(0.0, 5.0, (h, w, 1))
    # long horizontal fibres
    fibre = (np.sin(yy * 2.7 + rng.normal(0, 1.4)) * 4.0)[..., None]
    base += fibre
    rgb[opaque] = rgb[opaque] * 0.30 + base[opaque] * 0.70
    # foxing
    for _ in range(90):
        cx, cy = int(rng.random() * w), int(rng.random() * h)
        if not opaque[cy, cx]:
            continue
        rad = int(1 + rng.random() * 7)
        col = rng.uniform(0.06, 0.20)
        y0, y1 = max(0, cy - rad), min(h, cy + rad + 1)
        x0, x1 = max(0, cx - rad), min(w, cx + rad + 1)
        dy = np.arange(y0, y1)[:, None] - cy
        dx = np.arange(x0, x1)[None, :] - cx
        disc = (dx * dx + dy * dy) <= rad * rad
        patch = rgb[y0:y1, x0:x1]
        patch[disc] = patch[disc] * (1 - col) + np.array([120, 88, 50]) * col
    # edge wear: darken the last few opaque pixels toward the contour
    for _ in range(2):
        alpha_shift = np.pad(alpha, 1)
        edge = opaque & (
            (alpha_shift[:-2, 1:-1] < 16) | (alpha_shift[2:, 1:-1] < 16)
            | (alpha_shift[1:-1, :-2] < 16) | (alpha_shift[1:-1, 2:] < 16)
        )
        rgb[edge] = np.clip(rgb[edge] * 0.72 + np.array([96, 68, 38]) * 0.28, 0, 255)
        opaque = opaque & ~edge
    out = np.dstack([np.clip(rgb, 0, 255), alpha]).astype(np.uint8)
    Image.fromarray(out, "RGBA").save(PATH)
    print("painted", PATH, im.size)


if __name__ == "__main__":
    main()
