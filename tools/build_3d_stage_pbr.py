#!/usr/bin/env python3
"""Generate seamless 3D PBR normal/roughness/deck textures for Rustgrave's 2.5D stage.

All albedo bases are derived directly from Rustgrave's unified hand-painted
surface plates under `assets/hd/env/authored/` so the 3D architecture shares
the exact palette, grain, and brushstroke character of the 2D characters and props.
"""

from __future__ import annotations

from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
SRC_DIR = ROOT / "assets" / "hd" / "env" / "authored"
TITLE_DIR = ROOT / "assets" / "hd" / "title"
OUT_DIR = ROOT / "assets" / "textures" / "pbr3d"

BASE_MATERIALS = [
    "mat_iron_riveted",
    "mat_stone_weathered",
    "mat_moss_masonry",
    "mat_basalt_forge",
]

ARCH_PLATE_NORMALS = [
    (SRC_DIR / "factory_mid.png", "factory_mid_nrm.png", 2.4),
    (SRC_DIR / "factory_near_bg.png", "factory_near_bg_nrm.png", 2.6),
    (SRC_DIR / "branch01_mid.png", "branch01_mid_nrm.png", 2.4),
    (SRC_DIR / "branch01_near_bg.png", "branch01_near_bg_nrm.png", 2.6),
    (TITLE_DIR / "hall_mid.png", "hall_mid_nrm.png", 2.4),
]


def _load_rgb_float(path: Path, size: int = 512) -> np.ndarray:
    img = Image.open(path).convert("RGB")
    if img.size != (size, size):
        img = img.resize((size, size), Image.Resampling.LANCZOS)
    return np.asarray(img, dtype=np.float32) / 255.0


def _luma(rgb: np.ndarray) -> np.ndarray:
    return 0.299 * rgb[..., 0] + 0.587 * rgb[..., 1] + 0.114 * rgb[..., 2]


def _box_blur_wrap(arr: np.ndarray, radius: int) -> np.ndarray:
    """Seamless wrap-around box blur."""
    if radius <= 0:
        return arr
    out = np.zeros_like(arr)
    for dy in range(-radius, radius + 1):
        out += np.roll(arr, dy, axis=0)
    out /= float(2 * radius + 1)
    out2 = np.zeros_like(out)
    for dx in range(-radius, radius + 1):
        out2 += np.roll(out, dx, axis=1)
    out2 /= float(2 * radius + 1)
    return out2


def _height_to_normal(height: np.ndarray, strength: float = 3.2) -> np.ndarray:
    """Multi-scale wrap-seamless Sobel normal map in tangent space (OpenGL +Y up)."""
    h_fine = height
    h_mid = _box_blur_wrap(height, 2)
    h_coarse = _box_blur_wrap(height, 5)
    h = 0.45 * h_fine + 0.35 * h_mid + 0.20 * h_coarse

    def sobel_xy(src: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
        tl = np.roll(np.roll(src, 1, axis=0), 1, axis=1)
        tc = np.roll(src, 1, axis=0)
        tr = np.roll(np.roll(src, 1, axis=0), -1, axis=1)
        ml = np.roll(src, 1, axis=1)
        mr = np.roll(src, -1, axis=1)
        bl = np.roll(np.roll(src, -1, axis=0), 1, axis=1)
        bc = np.roll(src, -1, axis=0)
        br = np.roll(np.roll(src, -1, axis=0), -1, axis=1)
        dx = (tr + 2.0 * mr + br) - (tl + 2.0 * ml + bl)
        dy = (bl + 2.0 * bc + br) - (tl + 2.0 * tc + tr)
        return dx, dy

    dx, dy = sobel_xy(h)
    nx = -dx * strength
    ny = dy * strength  # Godot OpenGL normal map convention (+Y up)
    nz = np.ones_like(nx)
    inv_len = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz + 1e-8)
    nrm = np.stack([nx * inv_len, ny * inv_len, nz * inv_len], axis=-1)
    return np.clip((nrm * 0.5 + 0.5) * 255.0, 0, 255).astype(np.uint8)


def _height_to_roughness(
    height: np.ndarray, r_min: float = 0.36, r_max: float = 0.94
) -> np.ndarray:
    """Cavities rough (r_max), raised rivets/worn edges glossier (r_min)."""
    lo, hi = np.percentile(height, [8, 94])
    norm = np.clip((height - lo) / max(hi - lo, 1e-4), 0.0, 1.0)
    rough = r_max - norm * (r_max - r_min)
    return np.clip(rough * 255.0, 0, 255).astype(np.uint8)


def _save_rgb(arr: np.ndarray, path: Path) -> None:
    Image.fromarray(arr, mode="RGB").save(path, optimize=True)


def _save_gray(arr: np.ndarray, path: Path) -> None:
    Image.fromarray(arr, mode="L").save(path, optimize=True)


def build_base_pbr() -> None:
    specs = {
        "mat_iron_riveted": (3.8, 0.30, 0.86),
        "mat_stone_weathered": (3.4, 0.46, 0.96),
        "mat_moss_masonry": (3.3, 0.34, 0.94),
        "mat_basalt_forge": (4.0, 0.38, 0.95),
    }
    for name, (strength, r_min, r_max) in specs.items():
        rgb = _load_rgb_float(SRC_DIR / f"{name}.png", 512)
        h = _luma(rgb)
        nrm = _height_to_normal(h, strength=strength)
        rgh = _height_to_roughness(h, r_min=r_min, r_max=r_max)
        _save_rgb(nrm, OUT_DIR / f"{name}_nrm.png")
        _save_gray(rgh, OUT_DIR / f"{name}_rgh.png")


def build_iron_deck_pbr() -> None:
    """Riveted foundry steel deck plates with subtle recessed tread/grate ribs."""
    base = _load_rgb_float(SRC_DIR / "mat_iron_riveted.png", 512)
    h = _luma(base)

    # Add regular heavy industrial deck plate grooves + subtle diamond-rib tread
    y = np.linspace(0.0, 1.0, 512, endpoint=False)[:, None]
    x = np.linspace(0.0, 1.0, 512, endpoint=False)[None, :]

    # 4 plates along X, 2 plates along Z
    gx = np.minimum(np.mod(x * 4.0, 1.0), 1.0 - np.mod(x * 4.0, 1.0))
    gy = np.minimum(np.mod(y * 2.0, 1.0), 1.0 - np.mod(y * 2.0, 1.0))
    seam = np.clip(1.0 - np.minimum(gx * 26.0, gy * 18.0), 0.0, 1.0)
    seam = seam * seam

    # Fine industrial grating tread inside plates
    rib_u = np.abs(np.sin((x * 24.0 + y * 12.0) * np.pi))
    rib_v = np.abs(np.sin((x * 24.0 - y * 12.0) * np.pi))
    tread = np.clip(np.maximum(rib_u, rib_v) - 0.72, 0.0, 1.0) / 0.28

    # Edge wear bevel next to seams
    bevel = np.clip(1.0 - np.abs(np.minimum(gx * 26.0, gy * 18.0) - 1.5) * 0.9, 0.0, 1.0)

    alb = base.copy()
    alb = alb * (1.0 - 0.55 * seam[..., None])
    alb = alb * (0.94 + 0.14 * tread[..., None]) + bevel[..., None] * np.array([0.08, 0.085, 0.095])
    alb = np.clip(alb, 0.0, 1.0)

    deck_h = np.clip(h * 0.65 + 0.22 * tread - 0.35 * seam + 0.10 * bevel, 0.0, 1.0)
    nrm = _height_to_normal(deck_h, strength=4.2)
    rgh = _height_to_roughness(deck_h, r_min=0.28, r_max=0.88)

    _save_rgb((alb * 255.0).astype(np.uint8), OUT_DIR / "deck_iron_grate_alb.png")
    _save_rgb(nrm, OUT_DIR / "deck_iron_grate_nrm.png")
    _save_gray(rgh, OUT_DIR / "deck_iron_grate_rgh.png")


def build_stone_deck_pbr() -> None:
    """Weathered gothic flagstone floor slabs derived from mat_stone_weathered."""
    base = _load_rgb_float(SRC_DIR / "mat_stone_weathered.png", 512)
    h = _luma(base)

    y = np.linspace(0.0, 1.0, 512, endpoint=False)[:, None]
    x = np.linspace(0.0, 1.0, 512, endpoint=False)[None, :]
    row = np.floor(y * 4.0)
    x_stagger = np.mod(x * 4.0 + (row % 2.0) * 0.5, 1.0)
    y_cell = np.mod(y * 4.0, 1.0)

    # Organic mortar jitter from stone luma
    jitter = (_box_blur_wrap(h, 4) - 0.5) * 0.035
    gx = np.minimum(np.mod(x_stagger + jitter, 1.0), 1.0 - np.mod(x_stagger + jitter, 1.0))
    gy = np.minimum(np.mod(y_cell + jitter, 1.0), 1.0 - np.mod(y_cell + jitter, 1.0))
    mortar = np.clip(1.0 - np.minimum(gx * 24.0, gy * 24.0), 0.0, 1.0) ** 2

    # Per-flagstone subtle value shift
    col_id = np.floor(np.mod(x * 4.0 + (row % 2.0) * 0.5, 4.0))
    slab_var = np.sin(col_id * 12.9898 + row * 78.233) * 43758.5453
    slab_var = (slab_var - np.floor(slab_var)) * 0.16 - 0.08

    alb = np.clip(base * (1.0 + slab_var[..., None]) * (1.0 - 0.58 * mortar[..., None]), 0.0, 1.0)
    deck_h = np.clip(h * 0.78 - 0.38 * mortar + 0.12, 0.0, 1.0)
    nrm = _height_to_normal(deck_h, strength=3.8)
    rgh = _height_to_roughness(deck_h, r_min=0.38, r_max=0.95)

    _save_rgb((alb * 255.0).astype(np.uint8), OUT_DIR / "deck_stone_paver_alb.png")
    _save_rgb(nrm, OUT_DIR / "deck_stone_paver_nrm.png")
    _save_gray(rgh, OUT_DIR / "deck_stone_paver_rgh.png")


def build_clerestory_glass() -> None:
    """Painterly leaded gothic/industrial clerestory glass texture."""
    w, h = 256, 512
    yy = np.linspace(0.0, 1.0, h)[:, None]
    xx = np.linspace(0.0, 1.0, w)[None, :]

    # Smooth multi-octave misty overcast gradient (no blocky upscaled noise)
    rng = np.random.default_rng(20261210)
    fog = np.zeros((h, w), dtype=np.float32)
    for gw, gh, amp in [(4, 8, 0.55), (10, 20, 0.30), (24, 48, 0.15)]:
        n = rng.random((gh, gw)).astype(np.float32)
        n_img = Image.fromarray((n * 255).astype(np.uint8), mode="L").resize(
            (w, h), Image.Resampling.BICUBIC
        ).filter(ImageFilter.GaussianBlur(radius=6))
        fog += (np.asarray(n_img, dtype=np.float32) / 255.0) * amp

    # Vertical luminance gradient + soft inner glow + weathered grime along lower sill
    edge_x = 1.0 - np.abs(xx * 2.0 - 1.0) ** 2.4
    grad_y = 0.28 + 0.72 * (1.0 - yy) ** 0.9
    soot_bottom = np.clip((yy - 0.65) / 0.35, 0.0, 1.0) ** 1.6
    glow = np.clip(grad_y * (0.62 + 0.38 * edge_x) * (0.76 + 0.38 * fog) * (1.0 - 0.55 * soot_bottom), 0.0, 1.0)

    # Soft cool dusty frosted glass (tinted per biome in shader)
    rgb = np.stack([glow * 0.84, glow * 0.93, glow * 1.0], axis=-1)

    img = Image.fromarray(np.clip(rgb * 255.0, 0, 255).astype(np.uint8), mode="RGB")
    draw = ImageDraw.Draw(img)
    lead_dark = (18, 22, 26)
    lead_mid = (30, 36, 42)

    # Fine industrial/cathedral leaded panes (4 cols x 10 rows)
    for col in range(1, 4):
        px = int(col * w / 4)
        draw.line([(px, 0), (px, h)], fill=lead_mid, width=4)
    for row in range(1, 10):
        py = int(row * h / 10)
        draw.line([(0, py), (w, py)], fill=lead_mid, width=4)

    # Heavy structural central mullion & double horizontal transoms
    draw.line([(w // 2, 0), (w // 2, h)], fill=lead_dark, width=9)
    for py in (int(h * 0.30), int(h * 0.64)):
        draw.line([(0, py), (w, py)], fill=lead_dark, width=8)

    # Pointed gothic arch rib tracery in the upper window crown
    draw.arc([10, 12, w - 10, 220], start=180, end=360, fill=lead_dark, width=9)
    draw.arc([16, 44, w // 2 + 4, 240], start=180, end=360, fill=lead_dark, width=6)
    draw.arc([w // 2 - 4, 44, w - 16, 240], start=180, end=360, fill=lead_dark, width=6)

    # Perimeter iron casement frame
    draw.rectangle([0, 0, w - 1, h - 1], outline=lead_dark, width=10)
    img = img.filter(ImageFilter.GaussianBlur(radius=0.5))
    img.save(OUT_DIR / "clerestory_glass.png", optimize=True)


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    build_base_pbr()
    build_iron_deck_pbr()
    build_stone_deck_pbr()
    build_clerestory_glass()
    files = sorted(p.name for p in OUT_DIR.glob("*.png"))
    print(f"Generated {len(files)} PBR textures in {OUT_DIR}:")
    for f in files:
        print(" ", f)


if __name__ == "__main__":
    main()
