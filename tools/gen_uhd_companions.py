#!/usr/bin/env python3
"""Generate 6x "UHD" companions (assets/uhd/**) from the 1x sources so a 4K
(3840x2160) window renders the 640x360 world at native 6x density with integer
pixels. Only assets that already have a 4x QHD companion are considered; huge
background plates are skipped (they keep their 4x art).

    python3 tools/gen_uhd_companions.py
"""
from __future__ import annotations

import os
import sys

from PIL import Image

QHD = "assets/qhd"
UHD = "assets/uhd"
MAX_EDGE = 4096


def main() -> None:
    made = skipped = missing = 0
    for root, _dirs, files in os.walk(QHD):
        for f in files:
            if not f.endswith(".png"):
                continue
            qpath = os.path.join(root, f)
            rel = os.path.relpath(qpath, QHD)
            src = os.path.join("assets", rel)
            if not os.path.exists(src):
                missing += 1
                continue
            try:
                im = Image.open(src).convert("RGBA")
            except Exception:
                missing += 1
                continue
            w, h = im.size
            if max(w * 6, h * 6) > MAX_EDGE:
                skipped += 1
                continue
            out = os.path.join(UHD, rel)
            os.makedirs(os.path.dirname(out), exist_ok=True)
            im.resize((w * 6, h * 6), Image.NEAREST).save(out)
            made += 1
    print("uhd made=%d skipped_large=%d missing_source=%d" % (made, skipped, missing))


if __name__ == "__main__":
    main()
