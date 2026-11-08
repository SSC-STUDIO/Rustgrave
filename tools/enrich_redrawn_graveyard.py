#!/usr/bin/env python3
"""Moon-rim + haze pass on the Level01 graveyard plate.

assets/redrawn/env/parallax_graveyard.png is a flat purple cut-out; the midground
reads as one soft mass. This lifts the top edges (hill crests, grave crosses,
tree branches) with a cold rim and sinks the lower fill into the dark.

Deterministic, in place:  python3 tools/enrich_redrawn_graveyard.py
"""
from __future__ import annotations

import numpy as np
from PIL import Image

PATH = "assets/redrawn/env/parallax_graveyard.png"
RIM = np.array([132.0, 128.0, 156.0])
DEEP = np.array([26.0, 18.0, 38.0])
HAZE = np.array([84.0, 66.0, 104.0])


def main() -> None:
    im = Image.open(PATH).convert("RGBA")
    a = np.array(im).astype(np.float32)
    rgb, alpha = a[..., :3], a[..., 3]
    h, w = rgb.shape[:2]
    mask = alpha > 8

    ys, xs = np.mgrid[0:h, 0:w]
    top = np.argmax(mask, axis=0).astype(np.int32)
    top[~mask.any(axis=0)] = h
    ridge = top[xs]
    below = np.maximum(ys - ridge, 0)
    span = np.maximum(h - ridge, 1)

    # depth: the far bank sinks under the foreground
    depth = np.clip(below.astype(np.float32) / span.astype(np.float32), 0.0, 1.0)
    t1 = (0.20 * depth)[..., None]
    rgb = np.where(mask[..., None], rgb * (1.0 - t1) + DEEP * t1, rgb)

    # cold rim on the first pixels under the silhouette top, stronger high up
    rim_t = np.clip(np.exp(-below.astype(np.float32) / 6.0) * np.clip(
            1.0 - ridge.astype(np.float32) / (h * 0.7), 0.2, 1.0), 0.0, 1.0) * 0.5
    rim_t = np.where(mask, rim_t, 0.0)[..., None]
    rgb = rgb * (1.0 - rim_t) + RIM * rim_t

    # haze at the foot of the bank (behind the play layer)
    band = np.exp(-((ys.astype(np.float32) - h * 0.72) ** 2) / (2.0 * (h * 0.09) ** 2))
    band_t = np.where(mask, np.clip(band * 0.26, 0.0, 1.0), 0.0)[..., None]
    rgb = rgb * (1.0 - band_t) + HAZE * band_t

    out = np.dstack([np.clip(rgb, 0, 255), alpha]).astype(np.uint8)
    Image.fromarray(out, "RGBA").save(PATH)
    print("enriched", PATH)


if __name__ == "__main__":
    main()
