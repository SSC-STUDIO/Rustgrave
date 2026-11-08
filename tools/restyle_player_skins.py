#!/usr/bin/env python3
"""Replace the three inconsistent player-sprite sets with ONE canonical animation
source and three clean palettes.

  source : assets/characters/player_ember_knight/**   (complete set: idle/run/attack/…)
  out    : player_ember_knight   (restyled ember: readable on the dark title)
           player_cemetery_hero  (bone / moss)
           player_gothic_hero    (cold iron / crimson)
  QHD    : assets/qhd/characters/<folder>/** rewritten for the folders that had companions.

Every frame keeps its canvas, silhouette and timing; only colour + a unified 1px
outline + a top-left rim light change. Run:
    python3 tools/restyle_player_skins.py
"""
from __future__ import annotations

import os
import shutil

import numpy as np
from PIL import Image

BASE = "assets/characters"
QHD = "assets/qhd/characters"
ACTIONS = ["attack1", "attack2", "attack_combo", "dash", "death", "fall", "hurt",
           "idle", "jump", "jump_fall", "roll", "run", "turn"]

# armour ramp (dark→light), cape ramp (dark→light), rim light
PALETTES = {
    "player_ember_knight": {
        "armour": [(30, 25, 23), (52, 44, 40), (78, 66, 59), (112, 94, 82), (150, 128, 108)],
        "cape": [(96, 30, 14), (140, 48, 20), (188, 74, 28), (226, 112, 44)],
        "rim": (168, 132, 92),
    },
    "player_cemetery_hero": {
        "armour": [(34, 34, 30), (58, 57, 50), (88, 85, 72), (124, 119, 100), (162, 155, 130)],
        "cape": [(38, 52, 30), (58, 76, 40), (84, 104, 52), (112, 134, 66)],
        "rim": (150, 168, 124),
    },
    "player_gothic_hero": {
        "armour": [(20, 20, 24), (38, 38, 46), (62, 62, 74), (94, 94, 108), (132, 132, 148)],
        "cape": [(74, 16, 24), (118, 22, 34), (164, 30, 44), (204, 42, 56)],
        "rim": (150, 140, 160),
    },
}
INK = (10, 8, 10)
CAPE_HUE = lambda r, g, b: (r > g + 16) and (r > b + 10)  # noqa: E731


def ramp_color(ramp, lum: float, alpha: float) -> tuple[int, int, int]:
    # keep shadows dark and highlights readable
    k = np.clip((lum - 0.10) / 0.72, 0.0, 1.0)
    idx = int(round(k * (len(ramp) - 1)))
    return ramp[idx]


def restyle_frame(path: str, palette: dict) -> np.ndarray:
    im = Image.open(path).convert("RGBA")
    a = np.array(im).astype(np.float32)
    rgb, alpha = a[..., :3], a[..., 3]
    out = np.zeros_like(rgb)
    lum = (0.30 * rgb[..., 0] + 0.59 * rgb[..., 1] + 0.11 * rgb[..., 2]) / 255.0
    solid = alpha > 20
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    cape = solid & (r > g + 16) & (r > b + 10)
    for y in range(rgb.shape[0]):
        for x in range(rgb.shape[1]):
            if not solid[y, x]:
                continue
            out[y, x] = ramp_color(palette["cape"] if cape[y, x] else palette["armour"],
                                   float(lum[y, x]), float(alpha[y, x]))
    # unified 1px outline
    pad_a = np.pad(alpha, 1)
    ring = (alpha <= 20) & ((pad_a[:-2, 1:-1] > 20) | (pad_a[2:, 1:-1] > 20)
                            | (pad_a[1:-1, :-2] > 20) | (pad_a[1:-1, 2:] > 20))
    out[ring] = INK
    alpha = np.maximum(alpha, np.where(ring, 255.0, 0.0))
    # top-left rim light on the silhouette's upper-left edge
    rim = np.zeros_like(alpha, dtype=bool)
    for y in range(1, alpha.shape[0] - 1):
        for x in range(1, alpha.shape[1] - 1):
            if solid[y, x] and (alpha[y - 1, x - 1] <= 20 or alpha[y - 1, x] <= 20):
                rim[y, x] = True
    out[rim] = palette["rim"]
    return np.dstack([np.clip(out, 0, 255), np.clip(alpha, 0, 255)]).astype(np.uint8)


def main() -> None:
    src = os.path.join(BASE, "player_ember_knight")
    # 1) snapshot the canonical frames before rewriting the ember folder in place
    snapshot: dict[tuple[str, str], np.ndarray] = {}
    for action in ACTIONS:
        d = os.path.join(src, action)
        if not os.path.isdir(d):
            continue
        for f in sorted(os.listdir(d)):
            if f.endswith(".png"):
                snapshot[(action, f)] = np.array(Image.open(os.path.join(d, f)).convert("RGBA"))
    print("snapshot frames:", len(snapshot))
    for folder, palette in PALETTES.items():
        tgt = os.path.join(BASE, folder)
        if os.path.isdir(tgt):
            shutil.rmtree(tgt)
        os.makedirs(tgt, exist_ok=True)
        qhd_enabled = os.path.isdir(os.path.join(QHD, folder))
        if qhd_enabled:
            shutil.rmtree(os.path.join(QHD, folder))
        for (action, fname), arr in snapshot.items():
            tmp = os.path.join("/tmp", f"restyle_{folder}_{action}_{fname}")
            Image.fromarray(arr).save(tmp)
            out = restyle_frame(tmp, palette)
            os.makedirs(os.path.join(tgt, action), exist_ok=True)
            Image.fromarray(out, "RGBA").save(os.path.join(tgt, action, fname))
            if qhd_enabled:
                qdir = os.path.join(QHD, folder, action)
                os.makedirs(qdir, exist_ok=True)
                q = Image.fromarray(out, "RGBA").resize((out.shape[1] * 4, out.shape[0] * 4), Image.NEAREST)
                q.save(os.path.join(qdir, fname))
            os.remove(tmp)
        print("restyled", folder, "qhd", qhd_enabled)
    # fantasy folder is an unused legacy duplicate: keep it untouched.
    print("done")


if __name__ == "__main__":
    main()
