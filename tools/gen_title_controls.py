#!/usr/bin/env python3
"""Pixel parts for the title screen's machine bank (scripts/ui/title_machine_part.gd).

The three system rows on the title screen ("设置 / 操作说明 / 离开锈墓") are no longer
lines of text: they are three controls bolted to the left machine wall. This tool bakes
the two parts that must rotate (a hand-wheel and a small control gear) on the same
1x rust palette and with the same frame-swap trick as the hall gears
(gen_title_assets.py::gear_sheet): one spoke period of frames, so the loop is seamless
and no sprite is ever rotated at runtime.

  control_gear.png    8-tooth / 4-spoke pinion, 16 frames over 90 deg  (设置)
  control_valve.png   5-spoke hand-wheel,     16 frames over 72 deg  (离开锈墓)

The hanging service manual is not baked here: it is a handful of axis-aligned rects
and is drawn directly by title_machine_part.gd.

Run:  python tools/gen_title_controls.py
"""

from __future__ import annotations

import math

import numpy as np
from PIL import Image

from gen_title_assets import gear_sheet
from title_px import IRON, RUST, INK, blur3, inside_distance, ramp_pick, save_image


def valve_sheet(name: str, radius: float, spokes: int, frames: int, ramp, *,
                rim: float = 0.26, hub: float = 0.30, spoke: float = 0.16,
                direction: int = -1, seed: int = 21, light=(-0.55, -0.83),
                cols: int = 8, density: int = 1) -> None:
    """A hand-wheel: a bevelled rim, five tapered spokes and a square hub, rendered as
    one spoke period of rotation frames (same shading pipeline as the gears)."""
    ss = max(1, 4 // density)
    size = int(2 * radius + 8)
    size += size % 2
    size *= density
    radius *= density
    hs = size * ss
    c = hs / 2.0
    ys, xs = np.mgrid[0:hs, 0:hs].astype(np.float32)
    dx, dy = xs + 0.5 - c, ys + 0.5 - c
    rr = np.hypot(dx, dy) / ss
    phi = np.arctan2(dy, dx)
    r_out = radius
    r_in = radius * (1.0 - rim)
    r_hub = radius * hub
    spoke_half = max(1.6 * density, radius * spoke * 0.5)
    sp = 2 * math.pi / spokes
    rng = np.random.default_rng(seed)
    n_ang, n_r = 96, int(radius * 1.3) + 2
    speck = rng.random((n_ang, n_r)).astype(np.float32)

    rows = (frames + cols - 1) // cols
    sheet = Image.new("RGBA", (size * cols, size * rows), (0, 0, 0, 0))
    base_idx = (len(ramp) - 1) * 0.5
    cs = size / 2.0
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    rpx = np.hypot(xx + 0.5 - cs, yy + 0.5 - cs)
    for f in range(frames):
        theta = direction * f * sp / frames
        a = phi - theta
        ring = (rr <= r_out) & (rr >= r_in)
        sector = np.mod(a + sp / 2, sp) - sp / 2
        across = rr * np.sin(sector)
        along = rr * np.cos(sector)
        taper = 1.0 + 0.55 * np.clip(1.0 - (rr - r_hub) / max(r_in - r_hub, 1.0), 0, 1)
        spoke_mask = (np.abs(across) <= spoke_half * taper) & (along > 0) & (rr <= r_in)
        hub_mask = rr <= r_hub
        solid = ring | spoke_mask | hub_mask

        bevel_w = 3.0 * ss * density
        d = inside_distance(solid, int(bevel_w) + 1)
        height = np.clip((d - 1) / bevel_w, 0.0, 1.0).astype(np.float32)
        height = blur3(blur3(height))
        gy, gx = np.gradient(height)
        facing = -(gx * light[0] + gy * light[1])
        peak = float(np.abs(facing[solid]).max())
        facing = facing / max(peak, 1e-6)
        # the mottling is glued to the wheel, not the screen
        ai = (np.mod(a, sp) / sp * n_ang).astype(np.int32) % n_ang
        ri = np.clip(rr.astype(np.int32), 0, n_r - 1)
        s = speck[ai, ri]
        mot = np.where(s < 0.08, -1.0, np.where(s > 0.94, 0.7, 0.0))
        tone = base_idx + facing * 1.5 * (1.0 - height * 0.3) + mot
        tone += np.where(ring, 0.5, 0.0)                       # raised rim
        tone += np.where(hub_mask, 0.35, 0.0)
        # nicks on the outer rim so the wheel reads as knurled, and a dark groove
        nick = (rr > r_out - 1.4 * density) & (np.mod(a, sp / 6.0) < sp / 12.0)
        tone -= np.where(nick, 1.0, 0.0)
        groove = np.abs(rr - (r_in + 1.3 * density)) < 0.8 * density
        tone -= np.where(groove, 1.0, 0.0)

        blocks = solid.reshape(size, ss, size, ss)
        cover = blocks.mean(axis=(1, 3))
        tsum = (tone * solid).reshape(size, ss, size, ss).sum(axis=(1, 3))
        csum = np.maximum(blocks.sum(axis=(1, 3)), 1)
        tone_f = tsum / csum
        final_solid = cover >= 0.5
        idx = np.clip(np.rint(tone_f), 0, len(ramp) - 1).astype(np.int32)
        rgb = ramp_pick(ramp, idx)
        img = np.zeros((size, size, 4), np.uint8)
        img[final_solid, :3] = rgb[final_solid]
        img[final_solid, 3] = 255
        pad = np.pad(final_solid, 1)
        rim_px = final_solid & ~(pad[:-2, 1:-1] & pad[2:, 1:-1] & pad[1:-1, :-2] & pad[1:-1, 2:])
        img[rim_px, :3] = INK
        # a square axle nut, rotated with the wheel (final-resolution coordinates)
        fdx, fdy = xx + 0.5 - cs, yy + 0.5 - cs
        nx, ny = np.cos(theta), np.sin(theta)
        u = fdx * nx + fdy * ny
        v = -fdx * ny + fdy * nx
        nut_mask = (np.abs(u) <= 2.6 * density) & (np.abs(v) <= 2.6 * density) & final_solid
        img[nut_mask, :3] = ramp[-1]
        inner = (np.abs(u) <= 1.4 * density) & (np.abs(v) <= 1.4 * density)
        img[inner, :3] = INK
        sheet.paste(Image.fromarray(img, "RGBA"), ((f % cols) * size, (f // cols) * size))
    save_image(sheet, name)
    print(f"      frames={frames} grid={cols}x{rows} frame={size}px period={360 / spokes:.1f} deg")


def main() -> None:
    print("controls")
    # 30px frames: the title UI draws them at 2x (60 design px) with NEAREST, the same
    # pixel size as the hall's own parts.
    gear_sheet("control_gear.png", 15, 10, 5, 16, RUST, hub=0.32, rim=0.20, tooth=0.15,
               spoke=0.22, direction=-1, seed=31, cols=8)
    valve_sheet("control_valve.png", 13, 5, 16, RUST, rim=0.24, hub=0.28, spoke=0.18,
                direction=-1, seed=32, cols=8)


if __name__ == "__main__":
    main()
