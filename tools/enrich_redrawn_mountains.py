#!/usr/bin/env python3
"""Give the Level01 far range its moonlit read: a cold rim along the ridge,
a vertical depth gradient inside the silhouette and a haze band at the base.

assets/redrawn/env/parallax_mountains.png is a flat purple cut-out; in-engine it
sits behind the graveyard and reads as one dark mass. Deterministic, in place.

    python3 tools/enrich_redrawn_mountains.py
"""
from __future__ import annotations

import numpy as np
from PIL import Image

PATH = "assets/redrawn/env/parallax_mountains.png"
RIM_LIGHT = np.array([148.0, 138.0, 172.0])   # cold moon rim
DEEP = np.array([38.0, 24.0, 58.0])           # base of the range
HAZE = np.array([96.0, 74.0, 116.0])          # atmospheric band


def main() -> None:
    im = Image.open(PATH).convert("RGBA")
    a = np.array(im).astype(np.float32)
    rgb, alpha = a[..., :3], a[..., 3]
    h, w = rgb.shape[:2]
    mask = alpha > 8

    # top-most opaque pixel per column (vectorized; columns with no mask -> h)
    ys, xs = np.mgrid[0:h, 0:w]
    top = np.argmax(mask, axis=0).astype(np.int32)
    top[~mask.any(axis=0)] = h
    ridge = top[xs]
    below = np.maximum(ys - ridge, 0)
    span = np.maximum(h - ridge, 1)

    # 1. depth gradient: ridge slightly lifted, base sinks into the dark
    depth = np.clip(below.astype(np.float32) / span.astype(np.float32), 0.0, 1.0)
    t1 = (0.16 * depth)[..., None]
    rgb = np.where(mask[..., None], rgb * (1.0 - t1) + DEEP * t1, rgb)

    # 2. cold rim on the first few pixels under the ridge, stronger where the
    #    ridge is high (the peaks catch the moon first)
    rim_t = np.clip(np.exp(-below.astype(np.float32) / 7.0) * np.clip(
            1.0 - ridge.astype(np.float32) / (h * 0.55), 0.25, 1.0), 0.0, 1.0) * 0.45
    rim_t = np.where(mask, rim_t, 0.0)[..., None]
    rgb = rgb * (1.0 - rim_t) + RIM_LIGHT * rim_t

    # 3. haze band at the foot of the range (behind the graveyard slope)
    band = np.exp(-((ys.astype(np.float32) - h * 0.62) ** 2) / (2.0 * (h * 0.10) ** 2))
    band_t = np.where(mask, np.clip(band * 0.22, 0.0, 1.0), 0.0)[..., None]
    rgb = rgb * (1.0 - band_t) + HAZE * band_t

    out = np.dstack([np.clip(rgb, 0, 255), alpha]).astype(np.uint8)
    Image.fromarray(out, "RGBA").save(PATH)
    print("enriched", PATH)


if __name__ == "__main__":
    main()
