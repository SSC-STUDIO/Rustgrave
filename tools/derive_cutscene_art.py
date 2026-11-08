#!/usr/bin/env python3
"""Derive the game's cutscene stills from the single approved base:
`create-ai-game-cinematic/public/intro/01..05*.jpg`.

World primer uses the five originals; the six prologue shots are crops + a light
tint/vignette of those same five, so no legacy cutscene image is used anywhere.

    python3 tools/derive_cutscene_art.py [--src DIR]
"""
from __future__ import annotations

import argparse
import os

import numpy as np
from PIL import Image

DEFAULT_SRC = "/home/chenrunsen/下载/create-ai-game-cinematic/public/intro"
OUT = "assets/story"
# (base file, crop fractions, RGB tint, vignette strength) -> opening_01..06
SPECS = [
    ("01_civilization.jpg", (0.10, 0.10, 0.90, 0.90), (1.04, 1.00, 0.94), 0.30),
    ("01_civilization.jpg", (0.55, 0.05, 1.00, 0.95), (1.02, 0.99, 0.97), 0.35),
    ("02_fall.jpg", (0.15, 0.00, 0.85, 1.00), (0.96, 0.99, 1.04), 0.40),
    ("04_knight_awakens.jpg", (0.08, 0.05, 0.92, 0.95), (1.06, 1.00, 0.90), 0.35),
    ("04_knight_awakens.jpg", (0.28, 0.18, 0.78, 0.88), (1.08, 1.00, 0.88), 0.45),
    ("05_descent.jpg", (0.10, 0.05, 0.90, 0.95), (0.98, 1.00, 1.02), 0.40),
]
PRIMER = ["01_civilization.jpg", "02_fall.jpg", "03_scrapyard.jpg", "04_knight_awakens.jpg", "05_descent.jpg"]


def to_16x9(im: Image.Image) -> Image.Image:
    tw, th = im.size
    want = 16 / 9
    if tw / th > want:
        nw = int(th * want)
        im = im.crop(((tw - nw) // 2, 0, (tw - nw) // 2 + nw, th))
    elif tw / th < want:
        nh = int(tw / want)
        im = im.crop((0, (th - nh) // 2, tw, (th - nh) // 2 + nh))
    return im


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", default=DEFAULT_SRC)
    args = ap.parse_args()
    os.makedirs(OUT, exist_ok=True)
    for i, name in enumerate(PRIMER, 1):
        im = to_16x9(Image.open(os.path.join(args.src, name)).convert("RGB"))
        im.resize((1920, 1080), Image.LANCZOS).save(f"{OUT}/primer_0{i}.jpg", quality=92)
        print("primer", i)
    for i, (name, crop, tint, vig) in enumerate(SPECS, 1):
        im = Image.open(os.path.join(args.src, name)).convert("RGB")
        w, h = im.size
        im = im.crop((int(crop[0] * w), int(crop[1] * h), int(crop[2] * w), int(crop[3] * h)))
        im = to_16x9(im).resize((1280, 720), Image.LANCZOS)
        a = np.array(im).astype(np.float32)
        for c in range(3):
            a[..., c] = np.clip(a[..., c] * tint[c], 0, 255)
        yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]].astype(np.float32)
        r = np.sqrt(((xx - a.shape[1] / 2) / (a.shape[1] / 2)) ** 2 + ((yy - a.shape[0] / 2) / (a.shape[0] / 2)) ** 2)
        a = a * np.clip(1.0 - vig * np.clip(r - 0.35, 0, 1.4) ** 2, 0.45, 1.0)[..., None]
        Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(f"{OUT}/opening_0{i}.jpg", quality=92)
        print("opening", i)


if __name__ == "__main__":
    main()
