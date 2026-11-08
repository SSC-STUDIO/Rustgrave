#!/usr/bin/env python3
"""Build the level-start industrial gate from ansimuz's CC0 "Warped City" tileset
instead of hand-drawn shapes.

Source : assets/external/warped_city/tileset.png (CC0, see CREDITS.md)
Output : assets/env/stage01_gate.png (160x160 world px) + 4x QHD companion

The teal/green sci-fi panels are re-graded to Rustgrave's rust/ember palette:
greenish lit pixels -> ember ramp, everything else -> warm iron ramp. Painted
details (rivets, warning stripe, moss, rust drips, window glow) are added on top.

    python3 tools/build_gate_from_warped_city.py
"""
from __future__ import annotations

import os

import numpy as np
from PIL import Image

SRC = "assets/external/warped_city/tileset.png"
OUT = "assets/env/stage01_gate.png"
QHD = "assets/qhd/env/stage01_gate.png"

IRON = [(16, 13, 12), (36, 30, 27), (64, 52, 44), (96, 80, 66), (134, 114, 92), (168, 146, 118)]
EMBER = [(70, 26, 8), (128, 48, 12), (196, 84, 18), (240, 132, 34), (255, 190, 90)]


def regrade(im: Image.Image) -> Image.Image:
    a = np.array(im.convert("RGBA")).astype(np.float32)
    rgb, alpha = a[..., :3], a[..., 3]
    lum = (0.3 * rgb[..., 0] + 0.59 * rgb[..., 1] + 0.11 * rgb[..., 2]) / 255.0
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    lit = (g > r + 12) & (g > b + 6)  # the green/teal accents of the source
    out = np.zeros_like(rgb)
    for y in range(rgb.shape[0]):
        for x in range(rgb.shape[1]):
            if alpha[y, x] <= 8:
                continue
            ramp = EMBER if lit[y, x] else IRON
            k = np.clip((float(lum[y, x]) - 0.08) / 0.75, 0.0, 1.0)
            out[y, x] = ramp[int(round(k * (len(ramp) - 1)))]
    return Image.fromarray(np.dstack([out, alpha]).astype(np.uint8), "RGBA")


def crop(im: Image.Image, box: tuple[int, int, int, int]) -> Image.Image:
    return im.crop(box)


def main() -> None:
    tiles = Image.open(SRC).convert("RGBA")
    door_l = crop(tiles, (48, 16, 96, 80))    # window blast door
    door_r = crop(tiles, (96, 16, 144, 80))   # second half (often mirrored by flip)
    flank = crop(tiles, (144, 16, 176, 80))   # tall ribbed pillar panel
    plate = crop(tiles, (224, 16, 272, 80))   # shutter door used as lintel plate
    # canvas: 160 wide x 160 tall, native world pixels
    W, H = 160, 160
    canvas = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    # flanking pillars (32x64 each, stacked twice)
    for sx in (0, 128):
        for sy in (32, 96):
            canvas.alpha_composite(regrade(flank), (sx, sy))
    # two door leaves: 48x64 stacked twice -> 96x128 centred
    for i, leaf in enumerate((door_l, door_r)):
        reg = regrade(leaf)
        canvas.alpha_composite(reg, (32 + i * 48, 32))
        canvas.alpha_composite(reg, (32 + i * 48, 96))
    # lintel: shutter plate scaled? keep native 48x64 -> use top band only (48x16)
    band = regrade(plate).crop((0, 0, 48, 16))
    for i in range(3):
        canvas.alpha_composite(band, (8 + i * 48, 16))
    # ---- painted details
    draw = Image.fromarray(np.array(canvas))
    from PIL import ImageDraw
    d = ImageDraw.Draw(draw)
    # rivets along frame
    for y in range(40, 156, 12):
        for x in (4, 24, 132, 152):
            d.rectangle([x, y, x + 1, y + 1], fill=(150, 118, 84, 230))
    # centre seam + door split
    d.rectangle([79, 32, 80, 159], fill=(10, 8, 8, 255))
    d.rectangle([78, 32, 78, 159], fill=(64, 50, 40, 180))
    # warm glow in the door windows (lower half)
    for wx in (44, 60, 92, 108):
        d.rectangle([wx, 104, wx + 10, 118], fill=(255, 170, 70, 90))
        d.rectangle([wx + 2, 106, wx + 8, 112], fill=(255, 214, 130, 150))
    # hazard stripe on the lintel
    for i in range(10):
        x = 8 + i * 15
        col = (196, 84, 18, 235) if i % 2 == 0 else (20, 16, 14, 245)
        d.rectangle([x, 8, x + 7, 13], fill=col)
    # rust drips
    rng = np.random.default_rng(0x52555354)
    for _ in range(40):
        x = int(rng.integers(2, W - 2))
        y = int(rng.integers(30, 120))
        h = int(rng.integers(3, 14))
        d.rectangle([x, y, x, y + h], fill=(70, 34, 14, 160))
    # moss along the top/edges
    for _ in range(26):
        x = int(rng.integers(0, W - 2))
        y = int(rng.integers(14, 22))
        d.rectangle([x, y, x + int(rng.integers(1, 3)), y + int(rng.integers(1, 3))],
                    fill=(38, 52, 26, 220))
    draw.save(OUT)
    draw.resize((W * 4, H * 4), Image.NEAREST).save(QHD)
    print("wrote", OUT, draw.size, "+ QHD")


if __name__ == "__main__":
    main()
