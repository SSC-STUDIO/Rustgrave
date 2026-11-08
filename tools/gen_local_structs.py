#!/usr/bin/env python3
"""Locally drawn environment structures & props (no third-party art).

First module set for the 2026-11-08 "all art authored locally" direction:
  gate_industrial.png  160x160  — the level-start blast gate (replaces the
                                   Warped-City-composed stage01_gate.png)
  props sheet + individual files — pipe valve, pump, crate, barrel, warning
                                   sign, vent duct, brazier, cable coil

    python3 tools/gen_local_structs.py
"""
from __future__ import annotations

import math
import os

import numpy as np
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ENV = os.path.join(ROOT, "assets", "env", "local")
GFX = os.path.join(ROOT, "screenshots", "asset-gap")

VOID = (11, 8, 9, 255)
K0 = (24, 21, 20, 255)
K1 = (44, 38, 34, 255)
K2 = (72, 62, 53, 255)
K3 = (104, 89, 74, 255)
K4 = (142, 123, 100, 255)
R0 = (58, 32, 18, 255)
R1 = (118, 58, 22, 255)
R2 = (160, 82, 45, 255)
R3 = (205, 104, 92, 255)
E0 = (255, 136, 0, 255)
E1 = (255, 200, 90, 255)
G0 = (34, 46, 26, 255)
G1 = (52, 66, 34, 255)
PALE = (200, 194, 184, 255)


def P(d, pts, col):
    d.polygon([(int(round(x)), int(round(y))) for x, y in pts], fill=col)


def rivet(d, x, y, col=K4):
    d.rectangle([int(x), int(y), int(x) + 1, int(y) + 1], fill=col)


def panel(d, x0, y0, x1, y1, seed=0) -> None:
    """A metal plate: base + top highlight + bottom shade + seams + rivets."""
    d.rectangle([x0, y0, x1, y1], fill=K1)
    d.rectangle([x0, y0, x1, y0 + 1], fill=K3)
    d.rectangle([x0, y1 - 1, x1, y1], fill=K0)
    # vertical seams
    for i in range(1, (x1 - x0) // 14):
        x = x0 + i * 14
        d.line([(x, y0 + 1), (x, y1 - 1)], fill=K0)
    # rivets along top/bottom
    for x in range(x0 + 6, x1 - 3, 12):
        rivet(d, x, y0 + 3)
        rivet(d, x + 4, y1 - 5, K2)
    # rust drips
    for i in range(3):
        rx = x0 + 5 + ((seed * 37 + i * 23) % max(1, (x1 - x0 - 8)))
        d.line([(rx, y0 + 4), (rx, y0 + 8 + (i * 5 + seed) % 12)], fill=R1)
        d.point((rx + 1, y0 + 6 + (i * 3) % 8), fill=R2)


def gate() -> Image.Image:
    W = H = 160
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # outer frame
    d.rectangle([2, 2, 157, 158], fill=K0)
    d.rectangle([6, 6, 153, 156], fill=K1)
    # inner recess
    d.rectangle([10, 10, 149, 154], fill=(15, 12, 12, 255))
    # ---- leaves: left 62 wide, right 26 wide; gap 74..96
    panel(d, 10, 22, 74, 152, seed=1)
    panel(d, 96, 22, 149, 152, seed=2)
    # gap: dark interior + warm light
    d.rectangle([74, 22, 96, 152], fill=(9, 6, 6, 255))
    for i in range(8):
        d.rectangle([80, 120 - i * 2, 90, 122 - i * 2], fill=(255, int(120 + i * 10), int(30 + i * 6), 30 + i * 4))
    d.rectangle([78, 100, 92, 152], fill=E0[:3] + (40,))
    d.rectangle([80, 132, 90, 152], fill=E0[:3] + (70,))
    # gap rim light
    d.line([(73, 22), (73, 152)], fill=R2, width=1)
    d.line([(97, 22), (97, 152)], fill=R2, width=1)
    # ---- top lintel with hazard stripes
    d.rectangle([6, 6, 153, 21], fill=K1)
    for i in range(11):
        x = 12 + i * 13
        d.polygon([(x, 8), (x + 7, 8), (x + 2, 19), (x - 5, 19)],
                  fill=R1 if i % 2 == 0 else K3)
    d.rectangle([6, 21, 153, 22], fill=K0)
    for x in range(12, 150, 16):
        rivet(d, x, 12)
    # ---- emblem on left leaf: gear ring + ember flame
    cx, cy, rad = 42, 62, 17
    d.ellipse([cx - rad, cy - rad, cx + rad, cy + rad], fill=(16, 13, 12, 255))
    for i in range(12):
        a = math.tau * i / 12
        x, y = cx + math.cos(a) * (rad + 2), cy + math.sin(a) * (rad + 2)
        d.rectangle([int(x) - 1, int(y) - 1, int(x) + 1, int(y) + 1], fill=K3)
    d.ellipse([cx - rad + 4, cy - rad + 4, cx + rad - 4, cy + rad - 4], fill=R0)
    d.ellipse([cx - 8, cy - 8, cx + 8, cy + 8], fill=R1)
    d.ellipse([cx - 4, cy - 4, cx + 4, cy + 4], fill=E0)
    d.rectangle([cx - 2, cy - 13, cx + 1, cy - 4], fill=E1)
    d.polygon([(cx - 4, cy - 6), (cx + 4, cy - 6), (cx + 1, cy - 1), (cx - 1, cy - 1)], fill=E1)
    # rivets around emblem
    for i in range(8):
        a = math.tau * i / 8
        rivet(d, cx + math.cos(a) * 23, cy + math.sin(a) * 23, K2)
    # ---- vents on right leaf
    for vy in (36, 58, 80):
        d.rectangle([104, vy, 140, vy + 12], fill=K0)
        for i in range(5):
            d.rectangle([106, vy + 2 + i * 2, 138, vy + 2 + i * 2], fill=K2 if i % 2 == 0 else K1)
        d.rectangle([103, vy, 104, vy + 12], fill=K3)
    # ---- warning chevrons at leaf bottom + threshold plate
    for i in range(3):
        y = 128 + i * 7
        d.polygon([(14, y), (34, y), (29, y + 5), (9, y + 5)], fill=R1 if i % 2 == 0 else K2)
        d.polygon([(100, y), (120, y), (125, y + 5), (105, y + 5)], fill=R1 if i % 2 == 0 else K2)
    d.rectangle([6, 152, 153, 157], fill=K2)
    for i in range(10):
        x = 10 + i * 15
        d.polygon([(x, 153), (x + 8, 153), (x + 4, 157), (x - 4, 157)], fill=R1 if i % 2 == 0 else K0)
    # ---- pipes on the right edge
    d.rectangle([145, 24, 149, 150], fill=K1)
    d.rectangle([146, 24, 147, 150], fill=K3)
    for vy in (34, 70, 110):
        d.rectangle([143, vy, 151, vy + 4], fill=R1)
        d.rectangle([143, vy + 4, 151, vy + 5], fill=K0)
    # ---- moss at base corners + top creep
    for i in range(9):
        x = 8 + i * 17
        d.rectangle([x, 147 - (i * 5) % 10, x + 2, 152], fill=G1 if i % 2 else G0)
    for i in range(5):
        d.rectangle([6 + i * 2, 6 + i, 10 + i * 2, 8 + i], fill=G1)
    # ---- status lamps
    for lx in (14, 143):
        d.rectangle([lx, 24, lx + 2, 26], fill=E1)
    return outline(im)


def outline(im: Image.Image) -> Image.Image:
    a = np.array(im)
    al = a[..., 3] > 0
    pad = np.pad(al, 1)
    dil = pad[:-2, 1:-1] | pad[2:, 1:-1] | pad[1:-1, :-2] | pad[1:-1, 2:]
    a[dil & ~al] = VOID
    return Image.fromarray(a, "RGBA")


def prop_pipe() -> Image.Image:
    im = Image.new("RGBA", (34, 46), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.rectangle([12, 0, 21, 46], fill=K1); d.rectangle([13, 0, 15, 46], fill=K3)
    d.rectangle([9, 12, 24, 20], fill=R0); d.rectangle([9, 12, 24, 14], fill=R2)
    d.ellipse([8, 2, 25, 16], fill=K1); d.ellipse([11, 5, 22, 13], fill=K2)
    d.rectangle([13, 6, 21, 12], fill=K0)
    for y in (26, 32, 38):
        d.rectangle([11, y, 22, y + 2], fill=K0)
    d.rectangle([19, 22, 22, 26], fill=R1)
    return outline(im)


def prop_pump() -> Image.Image:
    im = Image.new("RGBA", (40, 32), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.rectangle([2, 8, 37, 29], fill=K1); d.rectangle([2, 8, 37, 10], fill=K3)
    d.rectangle([4, 12, 16, 22], fill=K0); d.rectangle([6, 14, 14, 20], fill=R1)
    d.ellipse([18, 10, 34, 26], fill=K2); d.ellipse([21, 13, 31, 23], fill=K1)
    for i in range(4):
        a = math.tau * i / 4 + 0.4
        d.line([(26 + math.cos(a) * 9, 18 + math.sin(a) * 7), (26 + math.cos(a) * 3, 18 + math.sin(a) * 3)], fill=K3)
    d.rectangle([30, 4, 34, 9], fill=K1); d.rectangle([31, 4, 32, 9], fill=K3)
    d.rectangle([4, 25, 10, 29], fill=K0); d.rectangle([30, 25, 36, 29], fill=K0)
    return outline(im)


def prop_crate() -> Image.Image:
    im = Image.new("RGBA", (26, 24), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.rectangle([2, 3, 23, 23], fill=K1)
    d.rectangle([2, 3, 23, 5], fill=K3)
    for i in range(2):
        d.line([(4, 8 + i * 7), (21, 8 + i * 7)], fill=K0)
    d.line([(4, 4), (4, 22)], fill=K0); d.line([(21, 4), (21, 22)], fill=K0)
    d.rectangle([7, 9, 12, 11], fill=R1); d.rectangle([7, 9, 12, 9], fill=R2)
    for x, y in ((5, 20), (19, 20), (5, 6), (19, 6)):
        rivet(d, x, y, K2)
    return outline(im)


def prop_barrel() -> Image.Image:
    im = Image.new("RGBA", (18, 26), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.rectangle([3, 3, 14, 25], fill=K1)
    d.rectangle([3, 3, 14, 5], fill=K3); d.rectangle([3, 23, 14, 25], fill=K0)
    for y in (8, 15, 22):
        d.rectangle([2, y, 15, y + 2], fill=R0)
        d.rectangle([2, y, 15, y], fill=R2)
    d.rectangle([6, 10, 11, 13], fill=R1)
    d.rectangle([7, 17, 10, 19], fill=K0)
    return outline(im)


def prop_sign() -> Image.Image:
    im = Image.new("RGBA", (28, 22), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.rectangle([2, 2, 25, 16], fill=K1)
    d.rectangle([2, 2, 25, 3], fill=K3)
    for i in range(5):
        d.polygon([(4 + i * 4, 6), (6 + i * 4, 6), (5 + i * 4, 12), (3 + i * 4, 12)], fill=R1 if i % 2 else R0)
    d.line([(4, 5), (23, 5)], fill=K0)
    d.rectangle([12, 16, 15, 21], fill=K2)
    return outline(im)


def prop_vent() -> Image.Image:
    im = Image.new("RGBA", (26, 34), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.rectangle([3, 2, 22, 32], fill=K1); d.rectangle([3, 2, 22, 4], fill=K3)
    d.rectangle([5, 6, 20, 28], fill=K0)
    for i in range(6):
        d.rectangle([6, 8 + i * 3, 19, 9 + i * 3], fill=K2 if i % 2 == 0 else K1)
    for x, y in ((4, 4), (20, 4), (4, 29), (20, 29)):
        rivet(d, x, y, K2)
    d.rectangle([9, 28, 16, 31], fill=R0)
    return outline(im)


def prop_brazier() -> Image.Image:
    im = Image.new("RGBA", (18, 26), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.polygon([(2, 24), (15, 24), (13, 18), (4, 18)], fill=K1)
    d.rectangle([3, 24, 14, 25], fill=K0)
    d.polygon([(3, 18), (15, 18), (12, 12), (6, 12)], fill=R0)
    d.polygon([(5, 16), (13, 16), (11, 9), (7, 9)], fill=E0)
    d.polygon([(7, 14), (11, 14), (10, 8), (8, 8)], fill=E1)
    for i in range(3):
        d.point((7 + i * 2, 6 - i % 2), fill=E0)
    return outline(im)


def cable_coil() -> Image.Image:
    im = Image.new("RGBA", (22, 16), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    for i, (x0, y0, x1, y1) in enumerate(((2, 8, 19, 14), (3, 5, 18, 12), (4, 2, 17, 10))):
        d.ellipse([x0, y0, x1, y1], outline=K2 if i % 2 == 0 else K3)
    d.rectangle([18, 2, 21, 4], fill=R1)
    return outline(im)


def main() -> None:
    os.makedirs(ENV, exist_ok=True)
    os.makedirs(os.path.join(ROOT, "assets", "qhd", "env", "local"), exist_ok=True)
    os.makedirs(os.path.join(ROOT, "assets", "uhd", "env", "local"), exist_ok=True)
    parts = {
        "gate_industrial": gate(),
        "pipe_valve": prop_pipe(),
        "machine_pump": prop_pump(),
        "crate_iron": prop_crate(),
        "barrel_rust": prop_barrel(),
        "sign_warning": prop_sign(),
        "vent_duct": prop_vent(),
        "brazier_stub": prop_brazier(),
        "cable_coil": cable_coil(),
    }
    for name, im in parts.items():
        im.save(os.path.join(ENV, name + ".png"))
        im.resize((im.width * 4, im.height * 4), Image.NEAREST).save(
            os.path.join(ROOT, "assets", "qhd", "env", "local", name + ".png"))
        im.resize((im.width * 6, im.height * 6), Image.NEAREST).save(
            os.path.join(ROOT, "assets", "uhd", "env", "local", name + ".png"))
    # preview sheet
    pad = 8
    sheet = Image.new("RGBA", (640, 300), (22, 18, 18, 255))
    x = pad
    scale = 3
    for name in ("gate_industrial",):
        big = parts[name].resize((parts[name].width * scale, parts[name].height * scale), Image.NEAREST)
        sheet.alpha_composite(big, (x, 8)); x += big.width + pad
    x = pad + 8
    for name in ("pipe_valve", "machine_pump", "crate_iron", "barrel_rust", "sign_warning", "vent_duct", "brazier_stub", "cable_coil"):
        big = parts[name].resize((parts[name].width * 3, parts[name].height * 3), Image.NEAREST)
        sheet.alpha_composite(big, (x, 200)); x += big.width + 12
    sheet.convert("RGB").save(os.path.join(GFX, "local_structs_preview.png"))
    print("wrote", ENV, list(parts))


if __name__ == "__main__":
    main()
