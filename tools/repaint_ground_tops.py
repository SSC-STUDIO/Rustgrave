#!/usr/bin/env python3
"""Replace the skull-wall surface of the graveyard ground with weathered soil:
grass + pebbles + occasional bone fragments instead of one skull per tile.

Repaints (and their QHD companions, 4x nearest):
  assets/env/tile_top_a.png, tile_top_b.png
  assets/env/tile_fill_fade_a.png, tile_fill_fade_b.png

Deterministic, in place:  python3 tools/repaint_ground_tops.py
"""
from __future__ import annotations

import random
from PIL import Image

TILES = [
    ("assets/env/tile_top_a.png", 0xA11CE),
    ("assets/env/tile_top_b.png", 0xB0B),
    ("assets/env/tile_fill_fade_a.png", 0xFA0E),
    ("assets/env/tile_fill_fade_b.png", 0xFB0F),
]

GRASS_D = (34, 52, 20)
GRASS = (56, 82, 30)
GRASS_L = (78, 108, 44)
SOIL = (34, 26, 32)
SOIL_D = (22, 17, 24)
SOIL_L = (50, 40, 46)
PEBBLE = (62, 54, 58)
BONE = (120, 104, 84)
BONE_D = (74, 62, 52)
SHADOW = (18, 14, 20)


def make_tile(path: str, seed: int, top: bool) -> None:
    rng = random.Random(seed)
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    px = im.load()
    surface = 4 if top else 1
    for y in range(16):
        for x in range(16):
            if top and y < 2:
                px[x, y] = GRASS_D
            elif top and y < surface:
                r = rng.random()
                px[x, y] = GRASS_L if r < 0.25 else GRASS if r < 0.75 else GRASS_D
            elif top and y == surface:
                px[x, y] = SHADOW
            else:
                base = SOIL
                r = rng.random()
                if r < 0.16:
                    base = SOIL_D
                elif r < 0.30:
                    base = SOIL_L
                # base gets darker with depth for the fade rows
                if not top:
                    k = 1.0 - (y / 15.0) * 0.35
                    base = tuple(int(c * k) for c in base)
                px[x, y] = base
    if top:
        # grass blades poking up
        for x in range(16):
            h = rng.choice([0, 1, 1, 2])
            for k in range(h):
                px[x, k] = GRASS_L if rng.random() < 0.45 else GRASS
    # pebbles
    for _ in range(7):
        x, y = rng.randrange(16), rng.randrange(surface + 2, 16)
        px[x, y] = PEBBLE
        if rng.random() < 0.5 and x + 1 < 16:
            px[x + 1, y] = SOIL_D
    # bone fragments (small, low contrast) + one rib arc
    for _ in range(3):
        x, y = rng.randrange(16), rng.randrange(surface + 3, 16)
        px[x, y] = BONE if rng.random() < 0.55 else BONE_D
    ax, ay = rng.randrange(3, 13), rng.randrange(surface + 5, 14)
    for k, (dx, dy) in enumerate([(0, 0), (1, -1), (2, -1), (3, 0), (3, 1), (2, 2), (1, 2)]):
        gx, gy = ax + dx, ay + dy
        if 0 <= gx < 16 and 0 <= gy < 16:
            px[gx, gy] = BONE_D if k % 2 else BONE
    im.save(path)
    qhd = path.replace("assets/env/", "assets/qhd/env/")
    im.resize((64, 64), Image.NEAREST).save(qhd)
    print("repainted", path, "+", qhd)


if __name__ == "__main__":
    for i, (path, seed) in enumerate(TILES):
        make_tile(path, seed, top=i < 2)
