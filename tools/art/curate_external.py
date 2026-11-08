#!/usr/bin/env python3
"""Curate external CC0 assets into the Rustgrave 16-colour pixel standard.

Sources:
- spooky_trees.png by ettingrinder (CC0): dead trees for cemetery & night chapters
- misc_scenery.png by ettingrinder (CC0): hanging iron cage, gargoyles, candelabras, sword in stone
- GothicVania Town by ansimuz (CC0): wooden barrels, crates, ruined well, street lamp, wagon
- Warped City by ansimuz (CC0): industrial antenna, control boxes, consoles
- roughprops_all.png by reactorcore (CC0): toxic barrel, fuel canister, power cell

Output:
  assets/env/props/curated/*.png (+ qhd, uhd, manifest.json)
  assets/external/CREDITS.md updated

    ~/.venvs/vllm/bin/python tools/art/curate_external.py
"""
from __future__ import annotations

import sys
from pathlib import Path
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from pixkit import *  # noqa: F401,F403
from pixkit import Sprite, Manifest, preview

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "_downloads" / "oga_20261108"
OUT = "env/props/curated"


# Add dead_wood ramp for dark weathered cemetery trees
RAMPS["dead_wood"] = [VOID, RUST_SHADOW, SHADOW, RUST_DARK, IRON, RUST_MID, CONCRETE]


def load_crop(path: Path, box: tuple[int, int, int, int]) -> Image.Image:
    im = Image.open(path).convert("RGBA")
    return im.crop(box)


def curate_trees(man: Manifest) -> None:
    path = SRC / "spooky_trees.png"
    if not path.exists():
        print(f"Skipping trees, {path} not found")
        return
    # 4 distinct trees from ettingrinder's sheet
    boxes = [
        ("tree_dead_large", (6, 0, 72, 148), "stone", "bottom", "枯死古树（大）66x148"),
        ("tree_dead_gnarled", (75, 20, 127, 148), "stone", "bottom", "盘虬枯树 52x128"),
        ("tree_dead_slender", (133, 20, 176, 148), "stone", "bottom", "瘦枯树 43x128"),
        ("tree_dead_tall", (187, 0, 229, 148), "stone", "bottom", "孤立立高枯树 42x148"),
    ]
    for name, box, kind, anchor, note in boxes:
        crop = load_crop(path, box)
        # Snap onto dead_wood ramp for weathered dark ashen wood
        s = Sprite.from_image(crop, mode="ramp", ramp="dead_wood")
        s.outline(VOID, only_bottom_open=True)
        man.export(name, s, kind=kind, anchor=anchor, note=note,
                   source="OpenGameArt - Haunted Forest Trees (ettingrinder)",
                   license="CC0")


def curate_misc_scenery(man: Manifest) -> None:
    path = SRC / "misc_scenery.png"
    if not path.exists():
        return
    # Hanging iron cage (Item 1: 44, 8, 76, 85)
    cage_img = load_crop(path, (44, 8, 76, 85))
    s_cage = Sprite.from_image(cage_img, mode="nearest")
    s_cage.outline(VOID)
    man.export("hanging_gibbet_cage", s_cage, kind="metal", anchor="top", hanging=True,
               note="吊顶铁笼（刑具/囚笼）32x77",
               source="OpenGameArt - Misc Dark Fantasy Scenery (ettingrinder)", license="CC0")

    # Stone gargoyle (Item 5: 118, 75, 157, 113)
    garg_img = load_crop(path, (118, 75, 157, 113))
    s_garg = Sprite.from_image(garg_img, mode="ramp", ramp="stone")
    s_garg.outline(VOID, only_bottom_open=True)
    man.export("gargoyle_perch", s_garg, kind="stone", anchor="bottom",
               note="盘踞石像鬼 39x38（教堂章/钟楼章）",
               source="OpenGameArt - Misc Dark Fantasy Scenery (ettingrinder)", license="CC0")

    # Sword thrust into stone (Item 8: 84, 88, 111, 126)
    sword_img = load_crop(path, (84, 88, 111, 126))
    s_sword = Sprite.from_image(sword_img, mode="nearest")
    s_sword.outline(VOID, only_bottom_open=True)
    man.export("sword_in_boulder", s_sword, kind="metal", anchor="bottom",
               note="石中残剑 27x38",
               source="OpenGameArt - Misc Dark Fantasy Scenery (ettingrinder)", license="CC0")


def curate_town_props(man: Manifest) -> None:
    pdir = SRC / "town" / "GothicVania-town-files" / "PNG" / "environment" / "props-sliced"
    if not pdir.exists():
        return
    props = [
        ("barrel_cask", "barrel.png", "stone", "bottom", "木桶/废液桶 16x20", "rust"),
        ("crate_cargo", "crate.png", "stone", "bottom", "木箱 16x16", "rust"),
        ("crate_stack_heavy", "crate-stack.png", "stone", "bottom", "堆叠箱堆 28x28", "rust"),
        ("ruined_stone_well", "well.png", "stone", "bottom", "石井/下水道口 48x44", "stone"),
        ("street_lamp_iron", "street-lamp.png", "metal", "bottom", "铸铁街灯柱 16x48", "iron"),
        ("wagon_wreck", "wagon.png", "metal", "bottom", "倾覆货车 48x32", "warm_iron"),
    ]
    for name, fn, kind, anchor, note, ramp in props:
        fp = pdir / fn
        if not fp.exists():
            continue
        im = Image.open(fp).convert("RGBA")
        s = Sprite.from_image(im, mode="ramp", ramp=ramp)
        s.outline(VOID, only_bottom_open=True)
        man.export(name, s, kind=kind, anchor=anchor, note=note,
                   source="OpenGameArt - GothicVania Town (ansimuz)", license="CC0")


def curate_warped_props(man: Manifest) -> None:
    pdir = SRC / "warped" / "warped city files" / "ENVIRONMENT" / "props"
    if not pdir.exists():
        return
    props = [
        ("industrial_antenna", "antenna.png", "metal", "bottom", "通讯天线 24x48"),
        ("control_terminal_a", "control-box-1.png", "metal", "bottom", "工业配电/控制箱 A 16x32"),
        ("control_terminal_b", "control-box-2.png", "metal", "bottom", "工业配电/控制箱 B 24x32"),
        ("control_terminal_c", "control-box-3.png", "metal", "bottom", "工业配电/控制箱 C 16x24"),
    ]
    for name, fn, kind, anchor, note in props:
        fp = pdir / fn
        if not fp.exists():
            continue
        im = Image.open(fp).convert("RGBA")
        s = Sprite.from_image(im, mode="nearest")
        # Ensure it conforms to 16-color palette and sharp outlines
        s.outline(VOID, only_bottom_open=True)
        man.export(name, s, kind=kind, anchor=anchor, note=note,
                   source="OpenGameArt - Warped City (ansimuz)", license="CC0")


def curate_rough_props(man: Manifest) -> None:
    path = SRC / "roughprops_all.png"
    if not path.exists():
        return
    # Hazmat / toxic barrel (56, 71, 79, 105)
    t_barrel = load_crop(path, (56, 71, 79, 105))
    s_tb = Sprite.from_image(t_barrel, mode="nearest")
    s_tb.outline(VOID, only_bottom_open=True)
    man.export("toxic_hazard_drum", s_tb, kind="metal", anchor="bottom",
               note="毒液桶/辐射桶 23x34",
               source="OpenGameArt - Rough Industrial Combat Props (reactorcore)", license="CC0")

    # Heavy power cell / generator (124, 71, 146, 99)
    p_cell = load_crop(path, (124, 71, 146, 99))
    s_pc = Sprite.from_image(p_cell, mode="nearest")
    s_pc.outline(VOID, only_bottom_open=True)
    man.export("industrial_power_cell", s_pc, kind="metal", anchor="bottom",
               note="工业蓄电池/储能罐 22x28",
               source="OpenGameArt - Rough Industrial Combat Props (reactorcore)", license="CC0")


def main() -> None:
    man = Manifest(OUT, "curate_external.py")
    curate_trees(man)
    curate_misc_scenery(man)
    curate_town_props(man)
    curate_warped_props(man)
    curate_rough_props(man)
    man.write()


if __name__ == "__main__":
    main()
