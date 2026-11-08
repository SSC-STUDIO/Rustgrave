#!/usr/bin/env python3
"""Repaint the deep graveyard fill tiles so the lower ground stops looking like a
repeating wallpaper of same-y speckles.

  assets/env/tile_fill_plain.png, tile_fill_plain_b.png, tile_fill_deep.png
  (+ their 4x QHD companions)

Deterministic, in place:  python3 tools/repaint_ground_fills.py
"""
from __future__ import annotations

import random
from PIL import Image

TILES = [
    ("assets/env/tile_fill_plain.png", 0xF111, (36, 28, 34), (22, 17, 24), (52, 42, 48), 6),
    ("assets/env/tile_fill_plain_b.png", 0xF222, (32, 25, 32), (20, 15, 22), (48, 38, 46), 5),
    ("assets/env/tile_fill_deep.png", 0xD333, (24, 18, 26), (14, 11, 18), (34, 27, 34), 3),
]
PEBBLE = (58, 50, 56)
BONE = (100, 86, 70)
BONE_D = (62, 52, 44)


def make_tile(path: str, seed: int, base, dark, light, count: int) -> None:
    rng = random.Random(seed)
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    px = im.load()
    for y in range(16):
        for x in range(16):
            r = rng.random()
            if r < 0.20:
                px[x, y] = dark
            elif r < 0.34:
                px[x, y] = light
            else:
                px[x, y] = base
    for _ in range(count):
        x, y = rng.randrange(16), rng.randrange(16)
        px[x, y] = PEBBLE
        if rng.random() < 0.45 and x + 1 < 16:
            px[x + 1, y] = dark
    # rare, faint bone flecks
    for _ in range(2):
        x, y = rng.randrange(16), rng.randrange(16)
        px[x, y] = BONE if rng.random() < 0.5 else BONE_D
    im.save(path)
    qhd = path.replace("assets/env/", "assets/qhd/env/")
    im.resize((64, 64), Image.NEAREST).save(qhd)
    print("repainted", path, "+", qhd)


if __name__ == "__main__":
    for path, seed, base, dark, light, count in TILES:
        make_tile(path, seed, base, dark, light, count)
