#!/usr/bin/env python3
"""Warm the purple/maroon cast on the graveyard ground props toward rust stone.
Grass (green-dominant) and bone (low-saturation bright) pixels are left alone.
1x assets and their 4x QHD companions are updated together.

    python3 tools/warm_ground_props.py
"""
from __future__ import annotations

import os

import numpy as np
from PIL import Image

PATHS = [
    "assets/env/rubble_b.png",
    "assets/env/rubble_c.png",
    "assets/env/gh_rock_pile.png",
    "assets/env/gh_skull_arch.png",
    "assets/env/props/ground/bones.png",
    # 墓园包里的石堆道具（外部素材，无 QHD companion）
]


def warm(path: str) -> None:
    im = Image.open(path).convert("RGBA")
    a = np.array(im).astype(np.float32)
    rgb, alpha = a[..., :3], a[..., 3]
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    mx = rgb.max(axis=-1)
    mn = rgb.min(axis=-1)
    grass = (g > r + 6.0) & (g > b + 6.0)
    bone = (mx - mn < 26.0) & (mx > 110.0)
    opaque = alpha > 8
    warmable = opaque & ~grass & ~bone
    target = np.stack([r * 1.08 + 6.0, g * 1.00 + 2.0, b * 0.72], axis=-1)
    rgb[warmable] = rgb[warmable] * 0.35 + target[warmable] * 0.65
    out = np.dstack([np.clip(rgb, 0, 255), alpha]).astype(np.uint8)
    Image.fromarray(out, "RGBA").save(path)
    qhd = (path.replace("assets/env/", "assets/qhd/env/", 1)
            if path.startswith("assets/env/") else "")
    if qhd != "" and os.path.exists(qhd):
        Image.fromarray(out, "RGBA").resize((im.width * 4, im.height * 4), Image.NEAREST).save(qhd)
    print("warmed", path, "px", int(warmable.sum()), "qhd", os.path.exists(qhd))


if __name__ == "__main__":
    for p in PATHS:
        if os.path.exists(p):
            warm(p)
