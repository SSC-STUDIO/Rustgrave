#!/usr/bin/env python3
"""World-scale parts for the title screen's bridge-head service station.

The title's system menu lives in the live 640x360 hall, so its moving parts are
world-scale (not the old 1280x720 UI parts): a 24px governor gear and a 24px
quench valve, baked at 1x and at the project's 4x QHD density so they match the
QHD companions of the rest of the hall.

Outputs:
  assets/title/station_gear.png + station_valve.png        (30px frames, 16)
  assets/qhd/title/station_gear.png + station_valve.png    (120px frames, 16)

Run:  python tools/art/gen_title_station.py
"""
from __future__ import annotations

import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, os.path.join(ROOT, "tools", "art"))

import title_px  # noqa: E402
from gen_title_assets import gear_sheet  # noqa: E402
from gen_title_controls import valve_sheet  # noqa: E402
from title_px import RUST  # noqa: E402


def build(density: int) -> None:
    gear_sheet("station_gear.png", 11, 8, 4, 16, RUST, hub=0.34, rim=0.2, tooth=0.15,
               spoke=0.2, direction=-1, seed=41, cols=8, density=density)
    valve_sheet("station_valve.png", 11, 5, 16, RUST, rim=0.24, hub=0.28, spoke=0.18,
                direction=-1, seed=42, cols=8, density=density)


def main() -> None:
    print("station 1x")
    title_px.OUT = os.path.join(ROOT, "assets", "title")
    build(1)
    print("station 4x (qhd)")
    title_px.OUT = os.path.join(ROOT, "assets", "qhd", "title")
    os.makedirs(title_px.OUT, exist_ok=True)
    build(4)


if __name__ == "__main__":
    main()
