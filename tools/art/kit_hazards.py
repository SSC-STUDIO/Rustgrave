#!/usr/bin/env python3
"""Hazard & trap sprites (钟摆 / 压机 / 传送带 / 崩落平台 / 烛台 / 蒸汽阀口)
drawn with pixkit.

Output: assets/env/kit/hazards/*.png (+ qhd/uhd companions, manifest.json).

    ~/.venvs/vllm/bin/python tools/art/kit_hazards.py
"""
from __future__ import annotations

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from pixkit import *  # noqa: F401,F403
from pixkit import Sprite, Manifest, strip, preview, ramp_step

OUT = "env/kit/hazards"


# -------------------------------------------------------- pendulum heads ---
def pendulum_clapper() -> Sprite:
    """24x24 钟摆撞槌: bell clapper with top shackle, tapered neck and
    spherical heavy striking head with impact flat."""
    s = Sprite(24, 24)
    # top hanging ring
    s.circle(11.5, 3.5, 3.0, IRON)
    s.circle(11.5, 3.5, 1.2, VOID)
    # tapered iron neck
    s.thick_line(11.5, 5, 11.5, 12, IRON, width=4)
    s.vline(10, 5, 12, CONCRETE)
    s.vline(13, 5, 12, SHADOW)
    # spherical heavy clapper head
    s.circle(11.5, 16.5, 6.5, RUST_DARK)
    s.shade_mask(s.ellipse_mask(11.5, 16.5, 6.5, 6.5), "rust", "tl")
    # center reinforcement belt with rivets
    s.hline(6, 17, 16, SHADOW)
    s.rivet(8, 16)
    s.rivet(13, 16)
    s.outline(VOID)
    return s


def pendulum_mace() -> Sprite:
    """24x24 铁球蒺藜: spiked cast-iron mace head with 8 protruding conical spikes."""
    s = Sprite(24, 24)
    # top shackle
    s.circle(11.5, 2.5, 2.5, SHADOW)
    s.circle(11.5, 2.5, 1.0, VOID)
    # ball body
    s.circle(11.5, 13.5, 6.5, SHADOW)
    s.shade_mask(s.ellipse_mask(11.5, 13.5, 6.5, 6.5), "iron", "tl")
    # spikes
    spikes = [
        (11.5, 6.0, 11.5, 3.0),    # top
        (11.5, 20.0, 11.5, 23.0),  # bottom
        (4.0, 13.5, 1.0, 13.5),    # left
        (19.0, 13.5, 22.0, 13.5),  # right
        (6.0, 8.0, 3.0, 5.0),      # top-left
        (17.0, 8.0, 20.0, 5.0),    # top-right
        (6.0, 19.0, 3.0, 22.0),    # bottom-left
        (17.0, 19.0, 20.0, 22.0),  # bottom-right
    ]
    for x0, y0, x1, y1 in spikes:
        s.line(x0, y0, x1, y1, CONCRETE)
        s.px(x1, y1, PALE)
    # center bolt
    s.circle(11.5, 13.5, 2.0, RUST_DARK)
    s.px(11, 13, RUST_LIGHT)
    s.outline(VOID)
    return s


def pendulum_blade() -> Sprite:
    """28x28 弧月闸刃: crescent executioner pendulum blade."""
    s = Sprite(28, 28)
    # mounting collar top
    s.rect(11, 0, 16, 5, SHADOW)
    s.shade_box(11, 0, 16, 5, "iron")
    s.circle(13.5, 2.5, 1.2, VOID)
    # curved blade crescent
    cres = s.ellipse_mask(13.5, 15.5, 12.0, 11.0) & ~s.ellipse_mask(13.5, 12.5, 9.5, 9.0)
    s.fill_mask(cres, IRON)
    s.shade_mask(cres, "iron", "tl")
    # razor edge on the bottom contour
    for x in range(3, 25):
        y = int(round(15.5 + math.sqrt(max(0, 1.0 - ((x - 13.5) / 12.0) ** 2)) * 11.0))
        if s.inb(x, y):
            s.px(x, y, PALE)
            s.px(x, y - 1, CONCRETE)
    # blade notch / blood groove
    s.line(9, 14, 18, 14, VOID)
    s.px(7, 24, CLEAR)  # battle notch
    s.outline(VOID)
    return s


# ------------------------------------------------------- conveyor surface ---
def conveyor_frame(frame: int) -> Sprite:
    """32x16 传送带表面: horizontally seamless animated chain slats with roller studs.
    frame = 0..3."""
    s = Sprite(32, 16)
    # top belt surface (rows 0-7)
    s.rect(0, 0, 31, 7, SHADOW)
    # moving slats: 8px period, offset by 2px per frame
    shift = (frame * 2) % 8
    for sx in range(-8 + shift, 36, 8):
        s.vline(sx, 0, 6, CONCRETE)
        s.vline(sx + 1, 0, 6, IRON)
        s.vline(sx + 7, 0, 6, VOID)
        # slat rivets
        s.px(sx + 3, 2, PALE)
        s.px(sx + 3, 5, PALE)
    # rubber track / under-chain track (rows 7-11)
    s.rect(0, 7, 31, 10, VOID)
    s.hline(0, 31, 8, RUST_DARK)
    # drive rollers (rows 10-15)
    s.rect(0, 11, 31, 15, SHADOW)
    for rx in (4, 12, 20, 28):
        s.circle(rx + 0.5, 13.5, 2.0, IRON)
        s.px(rx, 13, CONCRETE)
        s.px(rx + 1, 14, VOID)
    s.hline(0, 31, 15, VOID)
    return s


# ----------------------------------------------------------- crusher head ---
def crusher_head() -> Sprite:
    """48x32 压机重锤: heavy industrial stamping ram with dual pneumatic pistons,
    yellow/black hazard chevrons, and crushing teeth on bottom."""
    s = Sprite(48, 32)
    # twin pneumatic piston rods entering from ceiling
    for px_ in (11, 33):
        s.rect(px_, 0, px_ + 3, 8, CONCRETE)
        s.vline(px_, 0, 8, PALE)
        s.vline(px_ + 3, 0, 8, SHADOW)
    # main block
    s.rect(2, 8, 45, 27, IRON)
    s.shade_box(2, 8, 45, 27, "iron", hi=2, lo=2)
    # hazard stripe band (rows 10-14)
    for x in range(4, 44):
        if ((x + 2) // 4) % 2 == 0:
            s.vline(x, 10, 14, TOXIC)
        else:
            s.vline(x, 10, 14, SHADOW)
    s.rect(3, 9, 44, 9, VOID)
    s.rect(3, 15, 44, 15, VOID)
    # center pressure gauge / nameplate
    s.rect(19, 18, 28, 24, SHADOW)
    s.circle(23.5, 21.5, 2.5, VOID)
    s.circle(23.5, 21.5, 1.5, EMBER_ASH)
    s.line(23, 21, 24, 20, TOXIC)  # needle
    # heavy corner bolts
    for bx, by in ((5, 19), (41, 19), (5, 24), (41, 24)):
        s.rivet(bx, by)
    # crushing serrated steel teeth on bottom (rows 28-31)
    for x in range(2, 45, 4):
        s.poly([(x, 27), (x + 2, 31), (x + 4, 27)], SHADOW)
        s.line(x, 27, x + 2, 31, CONCRETE)
        s.line(x + 2, 31, x + 4, 27, VOID)
        s.px(x + 2, 31, PALE)
    s.outline(VOID, only_bottom_open=True)
    return s


# ----------------------------------------------------- candle bridge post ---
def candelabra_bridge(lit: bool = True, flame_frame: int = 0) -> Sprite:
    """16x32 烛光桥关联烛台: three-candle iron candelabra with tallow candles.
    lit: unlit vs lit with 3 animated flame phases."""
    s = Sprite(16, 32)
    # stepped iron base
    s.rect(3, 29, 12, 31, SHADOW)
    s.shade_box(3, 29, 12, 31, "iron")
    s.rivet(4, 30)
    s.rivet(10, 30)
    # central turned stem
    s.vline(7, 14, 28, CONCRETE)
    s.vline(8, 14, 28, IRON)
    s.vline(9, 14, 28, SHADOW)
    # three sconce arms
    s.hline(2, 13, 14, SHADOW)
    s.hline(3, 12, 15, IRON)
    for cx in (2, 7, 12):
        s.rect(cx, 12, cx + 2, 13, CONCRETE)  # cup
        s.rect(cx, 8, cx + 2, 11, EMBER_ASH)  # candle wax
        s.px(cx + 1, 7, VOID)                 # wick
    if lit:
        # flames on each candle
        flame_shapes = [
            [(1, 6), (1, 3), (2, 2), (3, 3), (3, 6)],
            [(1, 5), (2, 2), (3, 4), (2, 6)],
            [(2, 6), (1, 4), (2, 2), (3, 3), (2, 5)],
        ]
        offsets = [(0, 0), (5, 0), (10, 0)]
        for i, (ox, oy) in enumerate(offsets):
            fidx = (flame_frame + i) % 3
            pts = [(x + ox, y + oy) for x, y in flame_shapes[fidx]]
            s.poly(pts, TOXIC)
            s.px(ox + 2, 4, EMBER)
            s.px(ox + 2, 3, EMBER_ASH)
    s.outline(VOID, only_bottom_open=True)
    return s


# ---------------------------------------------------- collapsing platform ---
def collapse_slab(broken: bool = False) -> Sprite:
    """48x16 崩落石台: ancient cracked masonry platform.
    broken: intact vs crumbling fractured state."""
    rng = random.Random(99)
    s = Sprite(48, 16)
    s.rect(1, 0, 46, 14, IRON)
    s.shade_box(1, 0, 46, 14, "stone")
    s.dither(2, 2, 45, 13, SHADOW, "sparse", only_on=IRON)
    # stone block divider grooves
    for gx in (16, 32):
        s.vline(gx, 1, 13, VOID)
        s.vline(gx + 1, 1, 13, CONCRETE)
    if not broken:
        # hairline fracture cracks
        s.line(10, 2, 14, 8, VOID)
        s.line(14, 8, 12, 13, VOID)
        s.line(35, 1, 38, 7, VOID)
    else:
        # deep open fissure with crumbling debris dropping
        s.poly([(20, 0), (23, 6), (22, 14), (26, 14), (27, 5), (24, 0)], VOID)
        s.px(21, 7, RUST_SHADOW)
        s.px(25, 9, RUST_SHADOW)
        # falling chips below
        s.rect(21, 14, 23, 15, SHADOW)
        s.px(24, 15, CONCRETE)
        s.px(12, 14, VOID)
        s.px(38, 14, VOID)
    s.outline(VOID, only_bottom_open=True)
    return s


# ----------------------------------------------------------- steam/fire vent -
def floor_vent(kind: str = "steam") -> Sprite:
    """24x10 地面排气/喷火口: recessed steel floor vent grating.
    kind: "steam" (teal condensate) vs "flame" (glowing ember coals underneath)."""
    s = Sprite(24, 10)
    # perimeter rim
    s.rect(0, 3, 23, 9, SHADOW)
    s.shade_box(0, 3, 23, 9, "iron")
    s.rivet(1, 4)
    s.rivet(21, 4)
    # sunken grate cavity
    s.rect(3, 4, 20, 8, VOID)
    if kind == "flame":
        s.rect(4, 6, 19, 8, TOXIC_DARK)
        s.hline(5, 18, 7, TOXIC)
        s.px(11, 7, EMBER)
        s.px(12, 7, EMBER)
    else:
        s.rect(4, 6, 19, 8, TEAL_DEEP)
        s.hline(5, 18, 7, TEAL)
    # iron grating bars across
    for bx in range(5, 19, 2):
        s.vline(bx, 4, 8, IRON)
        s.px(bx, 4, CONCRETE)
    s.outline(VOID, only_bottom_open=True)
    return s


def build() -> Manifest:
    man = Manifest(OUT, "kit_hazards.py")
    man.export("pendulum_clapper", pendulum_clapper(), kind="metal", anchor="center", note="钟摆撞槌 24x24")
    man.export("pendulum_mace", pendulum_mace(), kind="metal", anchor="center", note="钟摆蒺藜铁球 24x24")
    man.export("pendulum_blade", pendulum_blade(), kind="metal", anchor="center", note="钟摆弧月闸刃 28x28")
    man.export("conveyor_frame", conveyor_frame(0), kind="metal", note="传送带 32x16")
    man.export("conveyor_strip", strip([conveyor_frame(t) for t in range(4)]), kind="metal",
               frames=4, note="传送带循环 4 帧 128x16")
    man.export("crusher_head", crusher_head(), kind="metal", note="压机重锤 48x32")
    man.export("candelabra_unlit", candelabra_bridge(False), kind="metal", note="烛台（未燃）16x32")
    man.export("candelabra_lit", strip([candelabra_bridge(True, t) for t in range(3)]), kind="metal",
               frames=3, note="烛台燃火 3 帧 48x32")
    man.export("collapse_slab", collapse_slab(False), kind="stone", note="崩落石台（完整）48x16")
    man.export("collapse_slab_broken", collapse_slab(True), kind="stone", note="崩落石台（破损裂解）48x16")
    man.export("floor_vent_steam", floor_vent("steam"), kind="metal", note="蒸汽排气口 24x10")
    man.export("floor_vent_flame", floor_vent("flame"), kind="metal", note="熔火排气口 24x10")
    return man


if __name__ == "__main__":
    m = build()
    m.write()
