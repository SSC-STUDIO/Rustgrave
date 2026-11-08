#!/usr/bin/env python3
"""Repaint two Level01 env placeholders:

  assets/env/tile_fill_skull.png  — the ground fill was a wall of identical skulls;
                                    a low-contrast soil/bone tile reads as ground.
  assets/env/door_arch.png        — the flat blue arch becomes a rusted iron gate.

Deterministic, in place.  python3 tools/repaint_env_tiles.py
"""
from __future__ import annotations

import random
import numpy as np
from PIL import Image

SKULL = "assets/env/tile_fill_skull.png"
DOOR = "assets/env/door_arch.png"


def mix(a, b, t: float):
    return tuple(int(round(a[i] * (1 - t) + b[i] * t)) for i in range(3)) + (255,)


def skull_tile() -> None:
    rng = random.Random(0x5C0117)
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    px = im.load()
    soil = (30, 22, 34)
    soil_d = (20, 14, 24)
    soil_l = (44, 34, 50)
    grass_d = (36, 54, 20)
    grass = (58, 84, 32)
    grass_l = (78, 108, 44)
    bone = (104, 88, 70)
    bone_d = (62, 52, 44)
    for y in range(16):
        for x in range(16):
            if y < 3:
                px[x, y] = grass_d if rng.random() < 0.55 else grass
            else:
                base = soil if y > 4 else mix(soil, grass_d, 0.25)
                r = rng.random()
                if r < 0.18:
                    base = soil_d
                elif r < 0.30:
                    base = soil_l
                px[x, y] = base
    # grass blades poking above the surface line
    for x in range(16):
        h = rng.choice([0, 1, 1, 2])
        for k in range(h):
            px[x, k] = grass_l if rng.random() < 0.4 else grass
    # a partial cranium at the left edge: low contrast, broken by the tile seam
    for (cx, cy, rr) in [(2, 9, 3), (13, 12, 2)]:
        for y in range(16):
            for x in range(16):
                d = ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5
                if d <= rr:
                    px[x, y] = bone_d if d > rr - 1.2 else bone
    # eye sockets / cracks, faint
    for (x, y) in [(2, 9), (3, 12), (14, 11)]:
        px[x, y] = (18, 14, 20, 255)
    # bone shards
    for _ in range(5):
        x, y = rng.randrange(16), rng.randrange(5, 16)
        px[x, y] = bone if rng.random() < 0.6 else bone_d
    # pebbles + a wet sheen line under the grass
    for x in range(16):
        if rng.random() < 0.35:
            px[x, 4] = soil_d
    im.save(SKULL)
    print("repainted", SKULL)


def door_arch() -> None:
    rng = random.Random(0xD00D)
    W, H = 32, 64
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()
    iron_d = (24, 20, 26)
    iron = (64, 52, 44)
    iron_l = (116, 88, 62)
    rust = (138, 74, 34)
    rust_l = (190, 108, 52)
    deep = (16, 12, 18)

    def half_w(y: int) -> int:
        # rounded arch: 13 at the spring line, narrowing to 8 at the crown
        if y < 10:
            t = (10 - y) / 10.0
            return int(round(13 - 5 * (t ** 1.6)))
        return 13

    # frame + dark interior
    for y in range(H):
        hw = half_w(y)
        left = 16 - hw
        right = 16 + hw
        for x in range(W):
            if x < left or x >= right:
                px[x, y] = (0, 0, 0, 0)
                continue
            d = min(x - left, right - 1 - x)
            if d < 1:
                px[x, y] = iron_d
            elif d < 1 + 3:
                # frame plates: alternate iron / rusted iron
                band = 0.5 + 0.5 * np.sin(y * 0.7 + x * 1.3)
                base = mix(iron, rust, 0.28 + 0.26 * band)
                px[x, y] = base if (d > 1 or (x + y) % 5) else iron_l
            elif y < 4:
                px[x, y] = iron_d
            else:
                px[x, y] = deep
    # vertical bars
    for x in range(10, 23, 5):
        for y in range(10, 62):
            if px[x, y][3] == 0:
                continue
            px[x, y] = iron_l
            if x + 1 < W:
                px[x + 1, y] = iron
            if x + 2 < W:
                px[x + 2, y] = deep
    # crossbar + rivets
    for x in range(10, 23):
        px[x, 34] = rust
        px[x, 35] = iron_d
    for (x, y) in [(5, 22), (5, 44), (26, 22), (26, 44), (16, 7)]:
        px[x, y] = rust_l
        px[x + 1, y] = rust
    # padlock + chain
    for x in range(14, 19):
        px[x, 30] = rust_l
    for x in range(14, 19):
        px[x, 31] = rust
    for y in range(30, 34):
        px[15, y] = iron_l
        px[17, y] = iron_l
    # rust drips from the frame
    for _ in range(7):
        x = rng.randrange(5, 27)
        y0 = rng.randrange(12, 40)
        ln = rng.randrange(3, 9)
        for k in range(ln):
            if y0 + k < H:
                px[x, y0 + k] = rust if k < 2 else iron
    # threshold shadow
    for x in range(4, 28):
        px[x, 63] = (0, 0, 0, 255) if x % 3 else iron_d
    im.save(DOOR)
    print("repainted", DOOR)


if __name__ == "__main__":
    skull_tile()
    door_arch()
