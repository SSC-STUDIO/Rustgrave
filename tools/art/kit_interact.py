#!/usr/bin/env python3
"""Interactable sprites (碑文 / 锈核 / 滤芯 / 踏板 / 锚点 / 废料堆 / 净化祠 / 锈门)
drawn from scratch with pixkit.

Replaces all placeholders that interactables currently borrow:
- lore_stele -> statue_keeper
- filter_gear -> rust_core
- hook_anchor -> rubble_b
- scrap_pile -> rubble_a crop
- pressure_plate -> plate_stone
- purification_shrine -> statue_keeper (teal tint)
- rusty_gate -> door_arch

Output: assets/env/kit/interact/*.png (+ qhd/uhd companions, manifest.json).

    ~/.venvs/vllm/bin/python tools/art/kit_interact.py
"""
from __future__ import annotations

import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from pixkit import *  # noqa: F401,F403
from pixkit import Sprite, Manifest, strip, preview, ramp_step

OUT = "env/kit/interact"


# ------------------------------------------------------------- lore stele ---
def lore_stele(lit: bool = True) -> Sprite:
    """32x48 炉约碑: chipped stone slab, iron collar, engraved name rows,
    a hanging ember lamp as the single warm focus. Feet on the bottom row."""
    rng = random.Random(11)
    s = Sprite(32, 48)
    # plinth: two stepped courses
    s.rect(3, 42, 28, 47, SHADOW)
    s.rect(5, 39, 26, 42, IRON)
    s.shade_box(3, 42, 28, 47, "stone")
    s.shade_box(5, 39, 26, 42, "stone")
    # slab with a stepped gable top
    slab = s.poly_mask([(7, 10), (11, 5), (20, 5), (24, 10), (24, 39), (7, 39)])
    s.fill_mask(slab, IRON)
    s.dither(7, 5, 24, 39, SHADOW, "sparse", only_on=IRON)
    s.shade_mask(slab, "stone", "tl")
    # chipped corner + crack
    s.poly([(20, 5), (24, 10), (24, 13), (21, 9)], CLEAR)
    s.line(22, 12, 19, 18, VOID)
    s.line(19, 18, 20, 23, VOID)
    s.px(23, 13, CONCRETE)
    # carved ember sigil at the top (furnace mouth glyph)
    s.rect(13, 8, 18, 8, VOID)
    s.rect(12, 9, 12, 12, VOID)
    s.rect(19, 9, 19, 12, VOID)
    s.rect(13, 13, 18, 13, VOID)
    s.rect(14, 10, 17, 12, RUST_SHADOW)
    if lit:
        s.rect(15, 11, 16, 12, TOXIC)
        s.px(15, 10, EMBER)
    # engraved name rows: groove (VOID) with a lit lower lip (CONCRETE)
    for i, y in enumerate(range(17, 36, 3)):
        ln = [12, 9, 11, 8, 12, 6, 10][i % 7]
        x0 = 9 + (i * 3) % 3
        for x in range(x0, min(22, x0 + ln)):
            if (x * 7 + y) % 5 == 0:
                continue  # word gaps
            s.px(x, y, VOID)
            s.px(x, y + 1, CONCRETE)
    # iron collar band
    s.rect(6, 26, 25, 28, SHADOW)
    s.hline(6, 25, 26, CONCRETE)
    s.hline(6, 25, 28, VOID)
    for x in (8, 15, 22):
        s.rivet(x, 26)
    s.rust_streaks(rng, 7, 29, 24, 29, 9, max_len=7)
    # hanging lamp on a bracket (right side)
    s.hline(24, 29, 15, SHADOW)
    s.px(29, 16, SHADOW)
    s.vline(29, 16, 18, IRON)
    s.rect(27, 19, 31, 19, SHADOW)
    s.rect(27, 20, 31, 24, VOID)
    s.rect(28, 20, 30, 23, TOXIC_DARK if not lit else TOXIC)
    if lit:
        s.px(29, 21, EMBER)
        s.px(29, 22, EMBER_ASH)
    s.rect(28, 25, 30, 25, SHADOW)
    # cold moss creeping up the plinth (cold env + warm light)
    for x in range(4, 28):
        h = (x * 37 % 5) - 1
        for k in range(max(0, h)):
            s.px(x, 41 - k, TEAL_DEEP if k else TEAL)
    s.speckle(rng, 3, 40, 28, 47, [TEAL_DEEP, CONCRETE], 14)
    s.outline(VOID, only_bottom_open=True)
    return s


def lore_plaque_iron() -> Sprite:
    """32x40 iron variant for workshop / forge chapters: a riveted name plate
    on two legs, warning-stripe header, ember slot."""
    rng = random.Random(5)
    s = Sprite(32, 40)
    for x in (8, 22):
        s.rect(x, 26, x + 2, 39, SHADOW)
        s.vline(x, 26, 39, IRON)
    s.rect(5, 37, 27, 39, SHADOW)
    s.shade_box(5, 37, 27, 39, "iron")
    s.rect(3, 4, 28, 28, IRON)
    s.dither(3, 4, 28, 28, SHADOW, "sparse", only_on=IRON, phase=1)
    s.shade_box(3, 4, 28, 28, "iron", hi=1, lo=2)
    s.rect(5, 6, 26, 9, RUST_DARK)
    for x in range(5, 27):
        if (x // 2) % 2 == 0:
            s.vline(x, 6, 9, TOXIC_DARK)
    s.hline(5, 26, 10, VOID)
    for i, y in enumerate(range(13, 26, 3)):
        ln = [17, 14, 18, 11, 15][i]
        for x in range(6, 6 + ln):
            if (x * 5 + y) % 6 == 0:
                continue
            s.px(x, y, VOID)
            s.px(x, y + 1, CONCRETE)
    for x, y in ((4, 5), (26, 5), (4, 26), (26, 26)):
        s.rivet(x, y)
    s.rect(13, 1, 18, 4, VOID)
    s.rect(14, 2, 17, 3, TOXIC)
    s.px(15, 2, EMBER)
    s.rust_streaks(rng, 4, 11, 27, 22, 14, max_len=6)
    s.outline(VOID, only_bottom_open=True)
    return s


# -------------------------------------------------------------- rust core ---
def rust_core_frame(t: int) -> Sprite:
    """12x12 锈核: a cracked iron nut around a glowing core. t = 0..3 pulse."""
    s = Sprite(12, 12)
    hexagon = s.poly_mask([(3, 1), (8, 1), (11, 5), (11, 6), (8, 10), (3, 10), (0, 6), (0, 5)])
    s.fill_mask(hexagon, RUST_DARK)
    s.shade_mask(hexagon, "rust", "tl")
    s.circle(5.5, 5.5, 2.6, VOID)
    core = [TOXIC_DARK, TOXIC, EMBER, TOXIC][t]
    s.circle(5.5, 5.5, 1.6, core)
    if t in (1, 2):
        s.px(5, 5, EMBER_ASH if t == 2 else EMBER)
    s.px(8, 2, VOID)
    s.px(9, 3, VOID)
    s.px(2, 8, RUST_SHADOW)
    s.inner_outline(VOID)
    return s


def filter_frame(t: int) -> Sprite:
    """12x12 滤芯: teal filter cartridge with iron caps; mesh glints on t."""
    s = Sprite(12, 12)
    s.rect(2, 2, 9, 9, TEAL)
    s.dither(2, 2, 9, 9, TEAL_DEEP, "lines", only_on=TEAL)
    s.rect(1, 0, 10, 1, IRON)
    s.rect(1, 10, 10, 11, IRON)
    s.hline(1, 10, 0, CONCRETE)
    s.hline(1, 10, 11, SHADOW)
    s.vline(2, 2, 9, FOG)
    s.vline(9, 2, 9, TEAL_DEEP)
    gx = 3 + (t * 2) % 6
    s.vline(gx, 3, 8, FOG)
    s.px(gx, 4, PALE)
    s.inner_outline(VOID)
    return s


# --------------------------------------------------------- pressure plate ---
def pressure_plate(pressed: bool = False) -> Sprite:
    """32x10 重感踏板: heavy cast-iron bed plate with recessed center trigger bar.
    Pressed state drops the bar 3px and lights the pressure teeth."""
    s = Sprite(32, 10)
    # base bracket: anchored left/right to floor
    s.rect(0, 7, 31, 9, VOID)
    s.rect(1, 6, 30, 8, SHADOW)
    s.shade_box(1, 6, 30, 8, "iron")
    s.rivet(2, 7)
    s.rivet(28, 7)
    # trigger pad
    bar_y0 = 3 if pressed else 0
    bar_y1 = 6 if pressed else 3
    s.rect(4, bar_y0, 27, bar_y1, RUST_DARK if not pressed else RUST_MID)
    s.shade_box(4, bar_y0, 27, bar_y1, "rust" if not pressed else "warm_iron")
    # center indicator slit
    if pressed:
        s.hline(8, 23, bar_y0 + 1, TOXIC)
        s.hline(11, 20, bar_y0 + 1, EMBER)
        # side pistons compressed
        s.rect(4, 5, 6, 7, IRON)
        s.rect(25, 5, 27, 7, IRON)
    else:
        s.hline(8, 23, bar_y0 + 1, VOID)
        # exposed spring coils beneath pad
        for sx in (6, 12, 18, 24):
            s.vline(sx, 4, 5, SHADOW)
            s.px(sx + 1, 4, CONCRETE)
    s.outline(VOID, only_bottom_open=True)
    return s


# ------------------------------------------------------------ hook anchor ---
def hook_anchor(active: bool = True) -> Sprite:
    """24x24 钩爪锚点: heavy forged iron ring held by a wall plate with 4 studs.
    Ember eyelet in center pulses when reachable."""
    s = Sprite(24, 24)
    # wall plate
    s.rect(4, 4, 19, 19, SHADOW)
    s.shade_box(4, 4, 19, 19, "iron")
    for px_, py_ in ((5, 5), (17, 5), (5, 17), (17, 17)):
        s.rivet(px_, py_)
    # heavy forged ring
    s.ring(11.5, 11.5, 8.5, 4.5, IRON)
    s.shade_mask(s.ellipse_mask(11.5, 11.5, 8.5, 8.5) & ~s.ellipse_mask(11.5, 11.5, 4.5, 4.5), "iron", "tl")
    # central eye
    s.circle(11.5, 11.5, 3.0, VOID)
    if active:
        s.circle(11.5, 11.5, 1.8, TOXIC)
        s.px(11, 11, EMBER)
        s.px(12, 11, EMBER_ASH)
    else:
        s.circle(11.5, 11.5, 1.5, RUST_SHADOW)
    # shackle clamp top
    s.rect(9, 1, 14, 5, RUST_DARK)
    s.shade_box(9, 1, 14, 5, "rust")
    s.outline(VOID)
    return s


# ------------------------------------------------------------- scrap pile ---
def scrap_pile(looted: bool = False) -> Sprite:
    """32x22 废料堆: rusted cogs, discarded metal sheets, twisted rebar,
    and glowing ember embers when unlooted."""
    rng = random.Random(42)
    s = Sprite(32, 22)
    # baseline rubble mound
    mound = s.poly_mask([(2, 21), (7, 14), (13, 9), (20, 8), (27, 15), (30, 21)])
    s.fill_mask(mound, RUST_DARK)
    s.dither(2, 8, 30, 21, RUST_SHADOW, "sparse", only_on=RUST_DARK)
    s.shade_mask(mound, "rust", "tl")
    # broken gear protruding on left
    s.circle(9.5, 12.5, 5.0, IRON)
    s.circle(9.5, 12.5, 2.0, VOID)
    s.shade_box(6, 9, 13, 16, "iron")
    for a in range(8):
        ang = a * 3.14159 / 4.0
        gx, gy = 9.5 + 5.5 * math.cos(ang), 12.5 + 5.5 * math.sin(ang)
        s.px(gx, gy, SHADOW)
    # plate sticking up on right
    plate = s.poly_mask([(19, 16), (23, 4), (27, 6), (23, 18)])
    s.fill_mask(plate, SHADOW)
    s.line(23, 4, 27, 6, CONCRETE)
    s.line(27, 6, 23, 18, VOID)
    s.rivet(24, 7)
    # tangled rebar wire
    s.line(4, 18, 12, 7, RUST_MID)
    s.line(12, 7, 17, 11, RUST_SHADOW)
    s.line(17, 11, 28, 19, VOID)
    if not looted:
        # intact salvage core nestled in center
        s.rect(14, 12, 18, 16, VOID)
        s.rect(15, 13, 17, 15, TOXIC)
        s.px(16, 14, EMBER)
        s.px(15, 13, EMBER_ASH)
        # scattered warm motes
        for ex, ey in ((11, 15), (20, 14), (16, 10), (8, 18)):
            s.px(ex, ey, TOXIC_DARK)
    else:
        # looted hollow crater in center
        s.ellipse(16, 14, 3, 2, VOID)
    s.outline(VOID, only_bottom_open=True)
    return s


# ---------------------------------------------------- purification shrine ---
def purification_shrine(water_frame: int = 0) -> Sprite:
    """32x48 净化祠: carved cold-stone basin on heavy plinth, wrought-iron hooded roof,
    flowing cold purification water with teal dew."""
    s = Sprite(32, 48)
    rng = random.Random(7)
    # plinth base
    s.rect(2, 43, 29, 47, SHADOW)
    s.rect(4, 39, 27, 43, IRON)
    s.shade_box(2, 43, 29, 47, "stone")
    s.shade_box(4, 39, 27, 43, "stone")
    # central fluted stone pillar
    s.rect(10, 24, 21, 39, IRON)
    s.shade_box(10, 24, 21, 39, "stone")
    s.vline(13, 25, 38, CONCRETE)
    s.vline(16, 25, 38, SHADOW)
    s.vline(18, 25, 38, CONCRETE)
    # stone basin
    basin = s.poly_mask([(5, 19), (26, 19), (23, 26), (8, 26)])
    s.fill_mask(basin, SHADOW)
    s.shade_mask(basin, "stone", "tl")
    # water pool inside basin
    s.rect(7, 20, 24, 23, TEAL_DEEP)
    s.hline(8, 23, 20, TEAL)
    # water glint phase
    gx = 9 + (water_frame * 3) % 12
    s.px(gx, 20, FOG)
    s.px(gx + 1, 20, PALE)
    # arched iron canopy overhead
    roof = s.poly_mask([(3, 10), (16, 3), (28, 10), (25, 13), (16, 7), (6, 13)])
    s.fill_mask(roof, SHADOW)
    s.shade_mask(roof, "iron", "tl")
    # iron finial top cross
    s.vline(16, 0, 4, IRON)
    s.hline(14, 18, 1, CONCRETE)
    # twin support columns
    s.vline(6, 12, 20, SHADOW)
    s.vline(7, 12, 20, IRON)
    s.vline(24, 12, 20, IRON)
    s.vline(25, 12, 20, SHADOW)
    # carved purification water drop rune on pillar
    s.poly([(15, 29), (13, 33), (18, 33)], TEAL_DEEP)
    s.px(15, 31, TEAL)
    s.px(15, 32, FOG)
    # weeping moss on base
    for x in range(3, 29):
        h = (x * 43 % 4)
        for k in range(h):
            s.px(x, 42 - k, TEAL_DEEP)
    s.outline(VOID, only_bottom_open=True)
    return s


# ------------------------------------------------------------- rusty gate ---
def rusty_gate(state: str = "closed") -> Sprite:
    """32x64 熔热门: heavy riveted iron gate with thermal glowing runes/seams.
    state="closed": sealed tight with heavy locks.
    state="melted": bars sagging, molten slag drooping, open passage."""
    rng = random.Random(88)
    s = Sprite(32, 64)
    # heavy arch framing posts (left and right)
    s.rect(0, 0, 5, 63, SHADOW)
    s.rect(26, 0, 31, 63, SHADOW)
    s.shade_box(0, 0, 5, 63, "iron")
    s.shade_box(26, 0, 31, 63, "iron")
    for y in (6, 18, 32, 46, 58):
        s.rivet(2, y)
        s.rivet(28, y)
    # arch lintel top
    s.rect(0, 0, 31, 8, SHADOW)
    s.shade_box(0, 0, 31, 8, "iron")
    # warning hazard chevron on lintel
    for x in range(6, 26):
        if ((x + 2) // 4) % 2 == 0:
            s.vline(x, 2, 6, RUST_DARK)
        else:
            s.vline(x, 2, 6, TOXIC_DARK)
    if state == "closed":
        # vertical heavy bars
        for bx in (9, 14, 19, 24):
            s.rect(bx - 1, 9, bx + 1, 63, IRON)
            s.vline(bx - 1, 9, 63, CONCRETE)
            s.vline(bx + 1, 9, 63, SHADOW)
        # horizontal cross-braces
        for by in (16, 32, 48):
            s.rect(6, by - 1, 25, by + 1, SHADOW)
            s.hline(6, 25, by - 1, CONCRETE)
            s.hline(6, 25, by + 1, VOID)
        # massive central thermal lock
        s.rect(11, 27, 21, 37, RUST_DARK)
        s.shade_box(11, 27, 21, 37, "rust")
        s.rect(13, 29, 19, 35, VOID)
        # glowing red-hot fracture seam (hinting it can be melted by heat forge)
        s.line(14, 30, 16, 34, TOXIC)
        s.line(16, 34, 18, 31, EMBER)
        s.px(16, 33, EMBER_ASH)
        s.rust_streaks(rng, 5, 10, 26, 55, 16, max_len=8)
    else:
        # melted state: severed warped bars dripping with slag
        for bx, ly in ((9, 24), (14, 18), (19, 21), (24, 27)):
            s.rect(bx - 1, 9, bx + 1, ly, RUST_DARK)
            s.px(bx, ly + 1, TOXIC)
            s.px(bx, ly + 2, EMBER)
        for bx, by in ((9, 44), (14, 48), (19, 46), (24, 41)):
            s.rect(bx - 1, by, bx + 1, 63, RUST_DARK)
            s.px(bx, by - 1, TOXIC)
        # pool of glowing molten slag at base
        s.rect(6, 60, 25, 63, TOXIC_DARK)
        s.hline(8, 23, 61, TOXIC)
        s.px(15, 61, EMBER)
    s.outline(VOID, only_bottom_open=True)
    return s


# ----------------------------------------------------------- sword cemetery --
def sword_grave() -> Sprite:
    """24x36 锈剑冢: jagged greatsword thrust into slag rubble with tattered
    prayer ribbon, cold ash base. Used in Stage01 and Stage07 sword cemetery."""
    rng = random.Random(17)
    s = Sprite(24, 36)
    # mound
    mound = s.poly_mask([(1, 35), (5, 27), (12, 23), (19, 28), (22, 35)])
    s.fill_mask(mound, SHADOW)
    s.shade_mask(mound, "stone", "tl")
    # blade thrust angled
    s.thick_line(12, 25, 9, 8, IRON, width=3)
    s.thick_line(11, 25, 8, 8, CONCRETE, width=1)
    s.thick_line(13, 25, 10, 8, SHADOW, width=1)
    # crossguard
    s.thick_line(4, 9, 15, 6, SHADOW, width=2)
    s.line(4, 9, 15, 6, IRON)
    # grip & pommel
    s.line(9, 7, 7, 2, RUST_MID)
    s.circle(6.5, 1.5, 1.5, RUST_LIGHT)
    # tattered prayer ribbon wrapped around guard fluttering in wind
    s.line(12, 8, 17, 12, RUST_LIGHT)
    s.line(17, 12, 21, 11, RUST_LIGHT)
    s.line(21, 11, 23, 14, EMBER_ASH)
    s.px(20, 13, RUST_SHADOW)
    # small cracks in ground
    s.line(12, 26, 15, 32, VOID)
    s.line(12, 26, 8, 31, VOID)
    s.outline(VOID, only_bottom_open=True)
    return s


def build() -> Manifest:
    man = Manifest(OUT, "kit_interact.py")
    man.export("lore_stele", lore_stele(True), kind="stone", note="炉约碑（点亮）32x48，脚点=底边中点")
    man.export("lore_stele_dim", lore_stele(False), kind="stone", note="炉约碑（已读/熄灭）")
    man.export("lore_plaque_iron", lore_plaque_iron(), kind="metal", note="工坊/熔渣章用铁碑 32x40")
    man.export("rust_core", rust_core_frame(2), kind="metal", anchor="center", note="锈核拾取物 12x12")
    man.export("rust_core_pulse", strip([rust_core_frame(t) for t in range(4)]), kind="metal",
               frames=4, anchor="center", note="锈核脉动 4 帧 @8fps")
    man.export("filter_gear", filter_frame(0), kind="metal", anchor="center", note="滤芯拾取物 12x12")
    man.export("filter_gear_glint", strip([filter_frame(t) for t in range(4)]), kind="metal",
               frames=4, anchor="center", note="滤芯闪光 4 帧")
    man.export("pressure_plate_up", pressure_plate(False), kind="metal", note="重感踏板（未踩）32x10")
    man.export("pressure_plate_down", pressure_plate(True), kind="metal", note="重感踏板（踩下）32x10")
    man.export("hook_anchor", hook_anchor(True), kind="metal", anchor="center", note="钩爪锚点（激活）24x24")
    man.export("hook_anchor_dim", hook_anchor(False), kind="metal", anchor="center", note="钩爪锚点（未激活）24x24")
    man.export("scrap_pile", scrap_pile(False), kind="metal", note="废料堆（未搜刮）32x22")
    man.export("scrap_pile_looted", scrap_pile(True), kind="metal", note="废料堆（已搜刮）32x22")
    man.export("purification_shrine", purification_shrine(0), kind="stone", note="净化祠 32x48")
    man.export("purification_shrine_stream", strip([purification_shrine(t) for t in range(4)]), kind="stone",
               frames=4, note="净化祠泉水循环 4 帧")
    man.export("rusty_gate_closed", rusty_gate("closed"), kind="metal", note="熔热门（锁闭）32x64")
    man.export("rusty_gate_melted", rusty_gate("melted"), kind="metal", note="熔热门（已熔断）32x64")
    man.export("sword_grave", sword_grave(), kind="metal", note="插剑残冢 24x36")
    return man


if __name__ == "__main__":
    m = build()
    m.write()
