#!/usr/bin/env python3
"""Default review marks: every external pack image is pre-marked "discard".

The user asked that external asset packs mostly be thrown away. This writes
review/preset-marks.js (loaded by review/index.html) so those entries show up as
弃用 without clicking thousands of cards. Real marks saved in the browser
override the preset, including deliberately empty ones (取消标记).

    python3 tools/gen_review_preset.py
"""
from __future__ import annotations

import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "review", "preset-marks.js")


def main() -> None:
    with open(os.path.join(ROOT, "review", "manifest.json"), encoding="utf-8") as f:
        data = json.load(f)
    preset = {}
    for e in data["entries"]:
        if e["g"] == "external":
            preset[e["p"]] = {"cat": "discard", "stars": 0,
                              "note": "外部素材包：默认弃用（可按需改）"}
    with open(OUT, "w", encoding="utf-8") as f:
        f.write("window.REVIEW_PRESET = ")
        json.dump(preset, f, ensure_ascii=False, separators=(",", ":"))
        f.write(";\n")
    print("preset entries:", len(preset), "->", os.path.relpath(OUT, ROOT))


if __name__ == "__main__":
    main()
