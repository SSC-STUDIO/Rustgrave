"""Bake the campaign's tileable surfaces from the title furnace and four paint samples.

Requires numpy, scipy and Pillow. Color is sRGB, normal is OpenGL tangent space.
ORMH stores linear ambient occlusion, roughness, metalness and height, respectively.
The paint in character_surfaces.webp is the in-repository copy of the image master.
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "assets/textures/character_surfaces.webp"
OUT = SOURCE.parent / "foundry"
# Sample, median color, roughness, metallic response, relief in texels.
FINISHES = {
    "iron": (0, "727b86", .52, .55, 1.45),
    "brass": (1, "9e7957", .44, .62, .98),
    "bone": (2, "dacca9", .68, .03, .87),
    "velvet": (3, "384167", .85, .01, .42),
    "stone": (2, "87848a", .78, .02, 2.8),
    "moss": (2, "6c817a", .52, .01, 2.6),
    "basalt": (0, "584f55", .72, .10, 2.9),
    "iron_deck": (0, "70757c", .48, .42, 1.15),
    "stone_deck": (2, "81848a", .63, .03, 1.65),
}
N = 512


def blur(a, sigma):
    return gaussian_filter(a, sigma, mode="wrap")


def feather(a, width=64):
    # The two limits of the periodic interval continue through the same sample.
    x = np.arange(width, dtype=float)[:, None] / width
    w = x ** 2 * (3 - 2 * x)
    common = a[:width] * w + a[-width:] * (1 - w)
    return np.concatenate([common, a[width:-width]])


def tile(image, index):
    u, v = (index % 2) * N, (index // 2) * N
    a = np.asarray(image.crop((u + 4, v + 4, u + N - 4, v + N - 4)), dtype=float) / 255
    # Remove the large baked key light so objects turn under in-game lights.
    a = np.log(.04 + a)
    a -= gaussian_filter(a, 32, mode="reflect")
    a = feather(feather(a).T).T
    return np.asarray(Image.fromarray(a.astype("f")).resize((N, N), Image.Resampling.BICUBIC))


def furnace_plate():
    # Three unobstructed sheets of the title housing, above the arch.
    with Image.open(ROOT / "assets/hd/title/mass_right.png") as title:
        plate = title.convert("L").crop((161, 232, 429, 618))
    sample = np.asarray(plate.resize((576, 576), Image.Resampling.LANCZOS), dtype=float)
    value = np.log(8 + sample)
    # Keep the rivets and soot trails. Remove the directional key light.
    value -= gaussian_filter(value, 46, mode="reflect")
    return feather(feather(value).T).T


def repeat_distance(x, spacing):
    return abs((x + spacing / 2) % spacing - spacing / 2)


def tooling(key, grain):
    """Height of cut joints, worn edges and pressed fasteners on the decks."""
    y, x = np.mgrid[:N, :N] + .5
    if key in ("stone", "moss", "stone_deck"):
        size = 128 if key == "stone_deck" else 256
        wear = np.clip(blur(grain, 2) * 12, -4, 4)
        x = x + (y // (size / 2) % 2) * size * .5
        edge = np.minimum(repeat_distance(x, size), repeat_distance(y, size / 2))
        return np.tanh(np.maximum(0, edge + wear - 2) / 3.4) - 1
    if key == "iron_deck":
        edge = np.minimum(repeat_distance(x, 128), repeat_distance(y, 256))
        studs = np.hypot(repeat_distance(repeat_distance(x, 128) - 10, 128),
                         repeat_distance(repeat_distance(y, 256) - 10, 256))
        seam = np.tanh(np.maximum(0, edge - 1.2) / 1.8) - 1
        chevron = repeat_distance(y + .48 * repeat_distance(x, 128), 32)
        ribs = np.clip(1 - chevron / 3, 0, 1) * np.clip((edge - 14) / 3, 0, 1)
        return seam + .58 * np.clip((5 - studs) / 2, 0, 1) + .23 * ribs
    if key == "velvet":
        return .13 * np.sin(np.pi * x * .5) * np.cos(np.pi * y * .5)
    return np.zeros_like(grain)


def bake(key, samples):
    index, tint, rough, metal, relief = FINISHES[key]
    grain = samples[index]
    if key in ("moss", "basalt"):
        grain = .64 * grain + .36 * np.rot90(samples[0 if key == "moss" else 2])
    if key in ("iron", "iron_deck", "brass"):
        plate = furnace_plate()
        if key == "iron":
            grain = .82 * plate + .28 * grain
        else:
            grain = .54 * grain + .46 * (plate - blur(plate, 7))
    detail = np.clip(grain, -.58, .58)
    ridges = tooling(key, detail)
    height = .56 + .33 * detail + .22 * blur(detail, 1.2) + .34 * ridges
    cavity = np.maximum(blur(height, 5) - height, 0)
    wear = np.clip((height - blur(height, 2)) * 5, -.6, .55)
    slope = blur(height, .72) * relief
    dx = np.roll(slope, 1, 1) - np.roll(slope, -1, 1)
    dy = np.roll(slope, -1, 0) - np.roll(slope, 1, 0)
    normal = np.stack([dx, dy, np.ones_like(dx)], axis=2)
    normal /= np.linalg.norm(normal, axis=2, keepdims=True)
    occlusion = np.clip(1 - cavity * 1.4 - np.maximum(-ridges, 0) * .22, .27, 1)
    orm = np.stack([occlusion, rough + .13 * cavity - .22 * wear,
                    metal * (1 + .4 * wear) * occlusion, height], axis=2)
    base = np.frombuffer(bytes.fromhex(tint), dtype=np.uint8) / 255
    color = base * (1 + detail[..., None] * .84 + ridges[..., None] * .48)
    patina = np.clip(-blur(samples[1], 5) * 4.4, 0, 1)[..., None]
    if key == "moss":
        color += patina * np.array([-.12, -.03, -.14])
    elif metal > .3:
        color += patina * np.array([.025, -.014, -.042])
    return {"color": color, "normal": .5 + normal * .5, "ormh": orm}


def main():
    OUT.mkdir(exist_ok=True)
    with Image.open(SOURCE) as image:
        samples = [tile(image.convert("L"), i) for i in range(4)]
    for key in FINISHES:
        for channel, pixels in bake(key, samples).items():
            data = Image.fromarray(np.clip(np.rint(pixels * 255), 0, 255).astype("uint8"))
            data.save(OUT / f"{key}_{channel}.webp", lossless=True, method=4)
        print(key)


if __name__ == "__main__":
    main()
