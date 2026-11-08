#!/usr/bin/env python3
"""Paints a tactile, dark-fantasy gothic ledger for assets/ui/objects/ledger.png.

Logical grid: 480x280 (scaled 2x nearest to 960x560).
Design:
- Heavy dark-iron leather cover with riveted iron corner clasps
- Visible layered page block on the outer edges (showing thickness of the tome)
- Thick sewn central binding gutter with ribbon bookmark
- Warm aged parchment with soft gutter falloff
- Elegant 1px ink corner filigree and header divider framing each page

    ~/.venvs/vllm/bin/python tools/art/kit_ledger.py
"""
from __future__ import annotations

import math
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/ui/objects/ledger.png"

# Canvas logical size
W, H = 480, 280
SCALE = 2


def make_ledger() -> Image.Image:
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)

    # 1. Outer Leather Cover (heavy dark leather: #241611, #38241B, #4E3225)
    # The cover extends around the pages: x: 4..475, y: 4..275
    # Rounded corners with cut corners
    cover_poly = [
        (8, 4), (471, 4), (475, 8), (475, 271),
        (471, 275), (8, 275), (4, 271), (4, 8)
    ]
    d.polygon(cover_poly, fill=(36, 22, 17, 255), outline=(22, 14, 11, 255))
    # Bevel highlight along top and left leather edge
    d.line([(8, 5), (471, 5)], fill=(78, 50, 37, 255))
    d.line([(5, 8), (5, 271)], fill=(78, 50, 37, 255))
    d.line([(8, 274), (471, 274)], fill=(16, 10, 8, 255))
    d.line([(474, 8), (474, 271)], fill=(16, 10, 8, 255))

    # Stitched border along leather margin
    for x in range(12, 468, 6):
        d.line([(x, 7), (x + 2, 7)], fill=(160, 134, 88, 255))
        d.line([(x, 272), (x + 2, 272)], fill=(160, 134, 88, 255))
    for y in range(12, 268, 6):
        d.line([(7, y), (7, y + 2)], fill=(160, 134, 88, 255))
        d.line([(472, y), (472, y + 2)], fill=(160, 134, 88, 255))

    # 2. Stacked deckle paper edges (visible behind the top pages, showing thick book)
    # Left outer stack: x: 9..14, y: 10..269
    for i, col in enumerate([(180, 162, 130), (195, 176, 142), (210, 192, 156)]):
        d.rectangle([9 + i * 2, 10 + i, 10 + i * 2, 269 - i], fill=col + (255,))
    # Right outer stack: x: 465..470
    for i, col in enumerate([(180, 162, 130), (195, 176, 142), (210, 192, 156)]):
        d.rectangle([469 - i * 2, 10 + i, 470 - i * 2, 269 - i], fill=col + (255,))

    # 3. Two main open pages (Folios)
    # Left page: x: 15..236, y: 11..268
    # Right page: x: 244..465, y: 11..268
    # Center gutter: x: 236..244 (spine)
    mid = 240
    # Left folio polygon (slightly bowed top and bottom edges into the spine)
    left_folio = [
        (16, 13), (20, 11), (mid - 20, 11), (mid - 4, 15),
        (mid - 4, 264), (mid - 20, 268), (20, 268), (16, 266)
    ]
    # Right folio polygon
    right_folio = [
        (mid + 4, 15), (mid + 20, 11), (460, 11), (464, 13),
        (464, 266), (460, 268), (mid + 20, 268), (mid + 4, 264)
    ]

    # Render folios with smooth shading into the gutter
    arr = np.array(im)
    left_mask = np.zeros((H, W), bool)
    right_mask = np.zeros((H, W), bool)
    ImageDraw.Draw(Image.fromarray(left_mask)).polygon(left_folio, fill=1)
    # Fill masks
    lm = Image.new("1", (W, H), 0)
    ImageDraw.Draw(lm).polygon(left_folio, fill=1)
    left_mask = np.array(lm)

    rm = Image.new("1", (W, H), 0)
    ImageDraw.Draw(rm).polygon(right_folio, fill=1)
    right_mask = np.array(rm)

    # Base page tone: warm parchment (#E8DFCE -> #D8CDBC)
    for y in range(H):
        for x in range(W):
            if left_mask[y, x]:
                # distance to gutter
                dist_gutter = mid - x
                gutter_drop = max(0.0, 1.0 - dist_gutter / 30.0) * 45.0
                dist_edge = max(0.0, 1.0 - (x - 16) / 25.0) * 20.0
                dist_y = max(0.0, 1.0 - (min(y - 11, 268 - y)) / 15.0) * 15.0
                base_r = 232 - gutter_drop - dist_edge - dist_y
                base_g = 222 - gutter_drop * 1.05 - dist_edge - dist_y
                base_b = 200 - gutter_drop * 1.15 - dist_edge * 1.1 - dist_y
                arr[y, x] = [int(np.clip(base_r, 140, 245)),
                             int(np.clip(base_g, 130, 238)),
                             int(np.clip(base_b, 110, 220)), 255]
            elif right_mask[y, x]:
                dist_gutter = x - mid
                gutter_drop = max(0.0, 1.0 - dist_gutter / 30.0) * 45.0
                dist_edge = max(0.0, 1.0 - (464 - x) / 25.0) * 20.0
                dist_y = max(0.0, 1.0 - (min(y - 11, 268 - y)) / 15.0) * 15.0
                base_r = 232 - gutter_drop - dist_edge - dist_y
                base_g = 222 - gutter_drop * 1.05 - dist_edge - dist_y
                base_b = 200 - gutter_drop * 1.15 - dist_edge * 1.1 - dist_y
                arr[y, x] = [int(np.clip(base_r, 140, 245)),
                             int(np.clip(base_g, 130, 238)),
                             int(np.clip(base_b, 110, 220)), 255]

    im = Image.fromarray(arr)
    d = ImageDraw.Draw(im)

    # 4. Center Spine Gutter & Binding
    # Deep dark shadow in the fold
    d.rectangle([mid - 4, 11, mid + 4, 268], fill=(38, 28, 22, 255))
    d.line([(mid, 11), (mid, 268)], fill=(18, 12, 10, 255))
    # Stitched cord wraps across the spine
    for sy in range(24, 260, 28):
        d.rectangle([mid - 5, sy, mid + 5, sy + 2], fill=(160, 134, 88, 255), outline=(50, 36, 26, 255))
    # Ribbon bookmark hanging from the bottom of the spine
    ribbon = [(mid - 2, 250), (mid + 4, 250), (mid + 3, 278), (mid + 1, 273), (mid - 1, 278)]
    d.polygon(ribbon, fill=(160, 50, 40, 255), outline=(90, 25, 20, 255))

    # 5. Forged Iron Corner Brackets (heavy gothic protective fittings on all 4 corners)
    corners = [
        # (x, y, flip_x, flip_y)
        (4, 4, 1, 1),
        (475, 4, -1, 1),
        (4, 275, 1, -1),
        (475, 275, -1, -1),
    ]
    for cx, cy, fx, fy in corners:
        # L-shaped bracket plate
        pts = [
            (cx, cy),
            (cx + fx * 26, cy),
            (cx + fx * 26, cy + fy * 7),
            (cx + fx * 10, cy + fy * 7),
            (cx + fx * 7, cy + fy * 10),
            (cx + fx * 7, cy + fy * 26),
            (cx, cy + fy * 26),
        ]
        d.polygon(pts, fill=(58, 58, 58, 255), outline=(26, 20, 18, 255))
        # Inner bevel on iron bracket
        d.line([(cx + fx * 2, cy + fy * 2), (cx + fx * 24, cy + fy * 2)], fill=(138, 134, 128, 255))
        d.line([(cx + fx * 2, cy + fy * 2), (cx + fx * 2, cy + fy * 24)], fill=(138, 134, 128, 255))
        # Brass rivets on corner bracket
        for rx, ry in [(4, 4), (18, 4), (4, 18)]:
            bx, by = cx + fx * rx, cy + fy * ry
            d.rectangle([min(bx, bx + fx * 2), min(by, by + fy * 2),
                         max(bx, bx + fx * 2), max(by, by + fy * 2)],
                        fill=(184, 134, 48, 255), outline=(58, 40, 16, 255))

    # 6. Elegant Ink Filigree Frames on each page (frames the text, provides structure)
    # Left page frame
    d.rectangle([25, 20, mid - 14, 258], outline=(180, 164, 140, 255))
    d.rectangle([27, 22, mid - 16, 256], outline=(200, 186, 164, 255))
    # Right page frame
    d.rectangle([mid + 14, 20, 455, 258], outline=(180, 164, 140, 255))
    d.rectangle([mid + 16, 22, 453, 256], outline=(200, 186, 164, 255))

    # Header decorative rule
    d.line([(32, 42), (mid - 22, 42)], fill=(160, 144, 120, 255))
    d.line([(mid + 22, 42), (448, 42)], fill=(160, 144, 120, 255))
    # Tiny center diamond on header rule
    for hx in [int((25 + mid - 14) / 2), int((mid + 14 + 455) / 2)]:
        d.polygon([(hx, 40), (hx + 2, 42), (hx, 44), (hx - 2, 42)], fill=(139, 69, 19, 255))

    # 7. Scale 2x NEAREST to 960x560
    final = im.resize((W * SCALE, H * SCALE), Image.Resampling.NEAREST)
    return final


def main() -> None:
    OUT.parent.mkdir(parents=True, exist_ok=True)
    img = make_ledger()
    img.save(OUT)
    print(f"Baked ledger -> {OUT} ({img.size})")


if __name__ == "__main__":
    main()
