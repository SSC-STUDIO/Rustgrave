"""pixkit — shared hand-drawing kit for the 2026-11 scene asset pass.

Every generator under tools/art/kit_*.py draws through this module, so all new
artwork obeys docs/art-spec.md by construction:

* the locked 16-colour rust palette (palette *indices*, never free RGB);
* binary alpha (a pixel is either a palette colour or fully transparent);
* no anti-aliasing, blur or fractional resampling;
* every asset is exported as 1x (assets/<rel>.png), 4x QHD companion
  (assets/qhd/<rel>.png, refined by tools/art/gen_qhd_materials.refine) and
  6x UHD companion (assets/uhd/<rel>.png, integer nearest from the 1x source).

Usage (inside a generator):

    from pixkit import Sprite, VOID, SHADOW, IRON, ..., export, Manifest
    s = Sprite(32, 48)
    s.rect(4, 8, 27, 47, IRON)
    s.shade_box(4, 8, 27, 47, ramp="iron")
    s.outline()
    man = Manifest("env/kit/interact")
    man.export("lore_stele", s, kind="stone", anchor="bottom", note="碑文 stele")
    man.write()

Run any generator with the project venv python, e.g.
    ~/.venvs/vllm/bin/python tools/art/kit_interact.py
"""
from __future__ import annotations

import hashlib
import json
import math
import random
import sys
from pathlib import Path
from typing import Iterable, Sequence

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
ASSETS = ROOT / "assets"
QHD_D = 4
UHD_D = 6
UHD_MAX_EDGE = 4096

# ---------------------------------------------------------------- palette ---
# Order is the art-spec table order; indices are what sprites store.
PALETTE_HEX = [
    "#1A1412",  # 0  VOID        deepest cavity, outline
    "#3A3A3A",  # 1  SHADOW      steel shadow
    "#5E5A56",  # 2  IRON        neutral metal
    "#8A8680",  # 3  CONCRETE    concrete, dust
    "#C8C2B8",  # 4  PALE        edge highlight (sparingly)
    "#4A2A18",  # 5  RUST_SHADOW darkest rust
    "#8B4513",  # 6  RUST_DARK   main rust
    "#A0522D",  # 7  RUST_MID
    "#CD5C5C",  # 8  RUST_LIGHT  fresh break, cloak lining
    "#E8B090",  # 9  EMBER_ASH   ash, warm highlight
    "#7A3A00",  # 10 TOXIC_DARK  sludge depth
    "#FF8C00",  # 11 TOXIC       toxin, emergency light
    "#FFC14A",  # 12 EMBER       furnace core, slash flash
    "#2A4040",  # 13 TEAL_DEEP   water shadow
    "#4A6B6B",  # 14 TEAL        water, filters, safe UI
    "#7FA8A0",  # 15 FOG         fog, distance, purification light
]
VOID, SHADOW, IRON, CONCRETE, PALE = 0, 1, 2, 3, 4
RUST_SHADOW, RUST_DARK, RUST_MID, RUST_LIGHT, EMBER_ASH = 5, 6, 7, 8, 9
TOXIC_DARK, TOXIC, EMBER = 10, 11, 12
TEAL_DEEP, TEAL, FOG = 13, 14, 15
CLEAR = -1


def _hex(h: str) -> tuple[int, int, int]:
    h = h.lstrip("#")
    return int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)


PALETTE = [_hex(h) for h in PALETTE_HEX]
PALETTE_SET = set(PALETTE)

# Light ramps, dark -> light. shade_up / shade_down walk along these.
RAMPS: dict[str, list[int]] = {
    "iron": [VOID, SHADOW, IRON, CONCRETE, PALE],
    "rust": [VOID, RUST_SHADOW, RUST_DARK, RUST_MID, RUST_LIGHT, EMBER_ASH],
    "warm_iron": [VOID, RUST_SHADOW, SHADOW, IRON, CONCRETE, EMBER_ASH],
    "teal": [VOID, TEAL_DEEP, TEAL, FOG, PALE],
    "ember": [RUST_SHADOW, TOXIC_DARK, TOXIC, EMBER, EMBER_ASH],
    "stone": [VOID, SHADOW, IRON, CONCRETE, PALE],
    "moss": [VOID, TEAL_DEEP, TEAL, FOG],
    "silhouette": [VOID, SHADOW, TEAL_DEEP],
}


def ramp_step(c: int, ramp: str | Sequence[int], step: int) -> int:
    """Move colour c by `step` along a ramp. Colours not on the ramp map to the
    nearest-luminance ramp entry first."""
    r = RAMPS[ramp] if isinstance(ramp, str) else list(ramp)
    if c < 0:
        return c
    if c in r:
        i = r.index(c)
    else:
        lum = _lum(PALETTE[c])
        i = min(range(len(r)), key=lambda k: abs(_lum(PALETTE[r[k]]) - lum))
    return r[max(0, min(len(r) - 1, i + step))]


def _lum(rgb: tuple[int, int, int]) -> float:
    r, g, b = rgb
    return 0.299 * r + 0.587 * g + 0.114 * b


# ----------------------------------------------------------------- sprite ---
class Sprite:
    """A palette-index canvas. a[y, x] == -1 means transparent."""

    def __init__(self, w: int, h: int, fill: int = CLEAR):
        self.w, self.h = int(w), int(h)
        self.a = np.full((self.h, self.w), fill, dtype=np.int16)

    # --- basic access -----------------------------------------------------
    def inb(self, x: int, y: int) -> bool:
        return 0 <= x < self.w and 0 <= y < self.h

    def px(self, x, y, c: int) -> None:
        x, y = int(round(x)), int(round(y))
        if self.inb(x, y):
            self.a[y, x] = c

    def get(self, x: int, y: int) -> int:
        return int(self.a[y, x]) if self.inb(x, y) else CLEAR

    def opaque(self) -> np.ndarray:
        return self.a >= 0

    def copy(self) -> "Sprite":
        s = Sprite(self.w, self.h)
        s.a = self.a.copy()
        return s

    # --- primitives (all inclusive, integer, aliased) ----------------------
    def rect(self, x0, y0, x1, y1, c: int, fill: bool = True) -> None:
        x0, x1 = sorted((int(x0), int(x1)))
        y0, y1 = sorted((int(y0), int(y1)))
        cx0, cy0 = max(0, x0), max(0, y0)
        cx1, cy1 = min(self.w - 1, x1), min(self.h - 1, y1)
        if cx0 > cx1 or cy0 > cy1:
            return
        if fill:
            self.a[cy0:cy1 + 1, cx0:cx1 + 1] = c
        else:
            self.hline(x0, x1, y0, c)
            self.hline(x0, x1, y1, c)
            self.vline(x0, y0, y1, c)
            self.vline(x1, y0, y1, c)

    def hline(self, x0, x1, y, c: int) -> None:
        x0, x1 = sorted((int(x0), int(x1)))
        y = int(y)
        if 0 <= y < self.h:
            self.a[y, max(0, x0):min(self.w - 1, x1) + 1] = c

    def vline(self, x, y0, y1, c: int) -> None:
        y0, y1 = sorted((int(y0), int(y1)))
        x = int(x)
        if 0 <= x < self.w:
            self.a[max(0, y0):min(self.h - 1, y1) + 1, x] = c

    def line(self, x0, y0, x1, y1, c: int) -> None:
        """Bresenham — one pixel wide, no anti-aliasing."""
        x0, y0, x1, y1 = int(round(x0)), int(round(y0)), int(round(x1)), int(round(y1))
        dx, dy = abs(x1 - x0), -abs(y1 - y0)
        sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
        err = dx + dy
        while True:
            self.px(x0, y0, c)
            if x0 == x1 and y0 == y1:
                break
            e2 = 2 * err
            if e2 >= dy:
                err += dy
                x0 += sx
            if e2 <= dx:
                err += dx
                y0 += sy

    def thick_line(self, x0, y0, x1, y1, c: int, width: int = 2) -> None:
        n = max(abs(x1 - x0), abs(y1 - y0), 1)
        r = (width - 1) / 2.0
        for i in range(int(n) + 1):
            t = i / n
            x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
            self.rect(math.floor(x - r), math.floor(y - r), math.floor(x + r), math.floor(y + r), c)

    def ellipse(self, cx, cy, rx, ry, c: int, fill: bool = True) -> None:
        """Integer ellipse via the implicit test at pixel centres."""
        rx, ry = max(rx, 0.5), max(ry, 0.5)
        x0, x1 = int(math.floor(cx - rx)), int(math.ceil(cx + rx))
        y0, y1 = int(math.floor(cy - ry)), int(math.ceil(cy + ry))
        inside = np.zeros((self.h, self.w), bool)
        for y in range(max(0, y0), min(self.h, y1 + 1)):
            for x in range(max(0, x0), min(self.w, x1 + 1)):
                if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1.0:
                    inside[y, x] = True
        if fill:
            self.a[inside] = c
        else:
            self.a[_edge_of(inside)] = c

    def circle(self, cx, cy, r, c: int, fill: bool = True) -> None:
        self.ellipse(cx, cy, r, r, c, fill)

    def ring(self, cx, cy, r_out, r_in, c: int) -> None:
        m = self.ellipse_mask(cx, cy, r_out, r_out) & ~self.ellipse_mask(cx, cy, r_in, r_in)
        self.a[m] = c

    def ellipse_mask(self, cx, cy, rx, ry) -> np.ndarray:
        yy, xx = np.mgrid[0:self.h, 0:self.w]
        return ((xx - cx) / max(rx, .5)) ** 2 + ((yy - cy) / max(ry, .5)) ** 2 <= 1.0

    def poly(self, pts: Sequence[tuple[float, float]], c: int) -> None:
        self.a[self.poly_mask(pts)] = c

    def poly_mask(self, pts: Sequence[tuple[float, float]]) -> np.ndarray:
        m = Image.new("1", (self.w, self.h), 0)
        ImageDraw.Draw(m).polygon([(float(x), float(y)) for x, y in pts], fill=1, outline=1)
        return np.array(m, dtype=bool)

    def fill_mask(self, mask: np.ndarray, c: int) -> None:
        self.a[mask] = c

    # --- texture helpers -------------------------------------------------
    def dither(self, x0, y0, x1, y1, c: int, pattern: str = "checker",
               only_on: int | Iterable[int] | None = None, phase: int = 0) -> None:
        """Ordered dither (no randomness). patterns: checker, sparse, lines, dense."""
        targets = None if only_on is None else ({only_on} if isinstance(only_on, int) else set(only_on))
        for y in range(max(0, int(y0)), min(self.h, int(y1) + 1)):
            for x in range(max(0, int(x0)), min(self.w, int(x1) + 1)):
                if targets is not None and int(self.a[y, x]) not in targets:
                    continue
                if pattern == "checker":
                    hit = (x + y + phase) % 2 == 0
                elif pattern == "sparse":
                    hit = (x + phase) % 4 == 0 and y % 4 == 0 or (x + phase) % 4 == 2 and y % 4 == 2
                elif pattern == "dense":
                    hit = not ((x + phase) % 4 == 0 and y % 4 == 0 or (x + phase) % 4 == 2 and y % 4 == 2)
                elif pattern == "lines":
                    hit = (y + phase) % 2 == 0
                else:
                    raise ValueError(pattern)
                if hit:
                    self.a[y, x] = c

    def speckle(self, rng: random.Random, x0, y0, x1, y1, colors: Sequence[int], n: int,
                only_on: int | Iterable[int] | None = None) -> None:
        """Seeded single-pixel wear marks, only on existing opaque pixels."""
        targets = None if only_on is None else ({only_on} if isinstance(only_on, int) else set(only_on))
        for _ in range(n):
            x, y = rng.randint(int(x0), int(x1)), rng.randint(int(y0), int(y1))
            if not self.inb(x, y) or self.a[y, x] < 0:
                continue
            if targets is not None and int(self.a[y, x]) not in targets:
                continue
            self.a[y, x] = rng.choice(colors)

    def rust_streaks(self, rng: random.Random, x0, y0, x1, y1, n: int,
                     colors: Sequence[int] = (RUST_SHADOW, RUST_DARK),
                     max_len: int = 6, only_on: Iterable[int] | None = None) -> None:
        """Vertical rust drips running down from a seed; stays on opaque pixels."""
        targets = None if only_on is None else set(only_on)
        for _ in range(n):
            x, y = rng.randint(int(x0), int(x1)), rng.randint(int(y0), int(y1))
            ln = rng.randint(2, max_len)
            c = rng.choice(colors)
            for k in range(ln):
                yy = y + k
                if not self.inb(x, yy) or self.a[yy, x] < 0:
                    break
                if targets is not None and int(self.a[yy, x]) not in targets:
                    break
                self.a[yy, x] = c if k < ln - 1 else RUST_SHADOW

    def rivet(self, x: int, y: int, ramp: str = "iron") -> None:
        """2x2 rivet: lit top-left, dark bottom-right."""
        r = RAMPS[ramp]
        self.px(x, y, r[min(len(r) - 1, 3)])
        self.px(x + 1, y, r[2])
        self.px(x, y + 1, r[2])
        self.px(x + 1, y + 1, r[0])

    def shade_box(self, x0, y0, x1, y1, ramp: str = "iron", hi: int = 1, lo: int = 1) -> None:
        """Bevel an existing filled box: top/left edge up the ramp, bottom/right down."""
        for x in range(int(x0), int(x1) + 1):
            self._step(x, y0, ramp, hi)
            self._step(x, y1, ramp, -lo)
        for y in range(int(y0) + 1, int(y1)):
            self._step(x0, y, ramp, hi)
            self._step(x1, y, ramp, -lo)

    def _step(self, x, y, ramp, k):
        x, y = int(x), int(y)
        if self.inb(x, y) and self.a[y, x] >= 0:
            self.a[y, x] = ramp_step(int(self.a[y, x]), ramp, k)

    def shade_mask(self, mask: np.ndarray, ramp: str, light: str = "tl", hi: int = 1, lo: int = 1) -> None:
        """Rim-light a region: pixels whose light-side neighbour is outside the mask
        step up the ramp; shadow-side boundary pixels step down."""
        m = mask
        pad = np.pad(m, 1)
        up = ~pad[:-2, 1:-1]
        down = ~pad[2:, 1:-1]
        left = ~pad[1:-1, :-2]
        right = ~pad[1:-1, 2:]
        if light == "tl":
            lit, dark = (up | left), (down | right)
        elif light == "tr":
            lit, dark = (up | right), (down | left)
        elif light == "t":
            lit, dark = up, down
        else:
            raise ValueError(light)
        lit &= m
        dark &= m & ~lit
        for (yy, xx) in zip(*np.nonzero(lit)):
            self.a[yy, xx] = ramp_step(int(self.a[yy, xx]), ramp, hi)
        for (yy, xx) in zip(*np.nonzero(dark)):
            self.a[yy, xx] = ramp_step(int(self.a[yy, xx]), ramp, -lo)

    def outline(self, c: int = VOID, diagonal: bool = False, only_bottom_open: bool = False) -> None:
        """1px outline *outside* the current silhouette (art-spec: dark contour)."""
        m = self.opaque()
        pad = np.pad(m, 1)
        n = pad[:-2, 1:-1] | pad[2:, 1:-1] | pad[1:-1, :-2] | pad[1:-1, 2:]
        if diagonal:
            n |= pad[:-2, :-2] | pad[:-2, 2:] | pad[2:, :-2] | pad[2:, 2:]
        ring = n & ~m
        if only_bottom_open:
            ring[-1, :] = False
        self.a[ring] = c

    def inner_outline(self, c: int = VOID) -> None:
        """Paint the outermost opaque pixels (keeps the canvas size exact)."""
        self.a[_edge_of(self.opaque())] = c

    def recolor(self, src: int, dst: int, mask: np.ndarray | None = None) -> None:
        sel = self.a == src
        if mask is not None:
            sel &= mask
        self.a[sel] = dst

    def paste(self, other: "Sprite", x: int, y: int) -> None:
        for yy in range(other.h):
            ty = y + yy
            if not 0 <= ty < self.h:
                continue
            for xx in range(other.w):
                tx = x + xx
                c = other.a[yy, xx]
                if c >= 0 and 0 <= tx < self.w:
                    self.a[ty, tx] = c

    def flip_h(self) -> "Sprite":
        s = self.copy()
        s.a = s.a[:, ::-1].copy()
        return s

    def crop_to_content(self, pad: int = 0) -> "Sprite":
        ys, xs = np.nonzero(self.opaque())
        if len(xs) == 0:
            return self.copy()
        x0, x1 = max(0, xs.min() - pad), min(self.w - 1, xs.max() + pad)
        y0, y1 = max(0, ys.min() - pad), min(self.h - 1, ys.max() + pad)
        s = Sprite(x1 - x0 + 1, y1 - y0 + 1)
        s.a = self.a[y0:y1 + 1, x0:x1 + 1].copy()
        return s

    # --- conversion -------------------------------------------------------
    def to_image(self) -> Image.Image:
        rgba = np.zeros((self.h, self.w, 4), np.uint8)
        for i, rgb in enumerate(PALETTE):
            sel = self.a == i
            rgba[sel, 0], rgba[sel, 1], rgba[sel, 2] = rgb
            rgba[sel, 3] = 255
        return Image.fromarray(rgba, "RGBA")

    @staticmethod
    def from_image(img: Image.Image, mode: str = "nearest", ramp: str | Sequence[int] | None = None,
                   alpha_cut: int = 128) -> "Sprite":
        """Snap an external image onto the palette.

        mode="nearest": perceptual nearest palette colour (keeps hue families).
        mode="ramp":    luminance gradient-map onto `ramp` (unifies material).
        """
        img = img.convert("RGBA")
        arr = np.array(img).astype(np.int32)
        s = Sprite(img.width, img.height)
        op = arr[:, :, 3] >= alpha_cut
        rgb = arr[:, :, :3]
        if mode == "nearest":
            pal = np.array(PALETTE, np.int32)
            # weighted RGB distance (redmean approximation)
            rm = (rgb[:, :, None, 0] + pal[None, None, :, 0]) / 2
            dr = rgb[:, :, None, 0] - pal[None, None, :, 0]
            dg = rgb[:, :, None, 1] - pal[None, None, :, 1]
            db = rgb[:, :, None, 2] - pal[None, None, :, 2]
            d = (2 + rm / 256) * dr * dr + 4 * dg * dg + (2 + (255 - rm) / 256) * db * db
            idx = d.argmin(axis=2)
        elif mode == "ramp":
            r = RAMPS[ramp] if isinstance(ramp, str) else list(ramp)
            lum = 0.299 * rgb[:, :, 0] + 0.587 * rgb[:, :, 1] + 0.114 * rgb[:, :, 2]
            vals = lum[op]
            lo, hi = (np.percentile(vals, 2), np.percentile(vals, 98)) if vals.size else (0, 255)
            t = np.clip((lum - lo) / max(1.0, hi - lo), 0, 0.9999)
            idx = np.array(r)[(t * len(r)).astype(int)]
        else:
            raise ValueError(mode)
        s.a[op] = idx[op]
        return s


def _edge_of(mask: np.ndarray) -> np.ndarray:
    pad = np.pad(mask, 1)
    interior = pad[:-2, 1:-1] & pad[2:, 1:-1] & pad[1:-1, :-2] & pad[1:-1, 2:]
    return mask & ~interior


def strip(frames: Sequence[Sprite]) -> Sprite:
    """Concatenate equal-size frames horizontally (hframes = len(frames))."""
    w, h = frames[0].w, frames[0].h
    assert all(f.w == w and f.h == h for f in frames), "frames must share a size"
    s = Sprite(w * len(frames), h)
    for i, f in enumerate(frames):
        s.a[:, i * w:(i + 1) * w] = f.a
    return s


# ----------------------------------------------------------------- export ---
def _refine_qhd(img: Image.Image, kind: str) -> Image.Image:
    """4x companion. Reuses the project's physical-pixel material treatment;
    kinds it declines (atmosphere/fx) fall back to integer nearest."""
    try:
        sys.path.insert(0, str(ROOT / "tools"))
        sys.path.insert(0, str(ROOT / "tools" / "art"))
        from gen_qhd_materials import refine  # type: ignore
        out = refine(img, kind)
    except Exception as exc:  # pragma: no cover - tooling fallback
        print("  [pixkit] qhd refine unavailable (%s); using nearest 4x" % exc)
        out = None
    if out is None:
        out = img.resize((img.width * QHD_D, img.height * QHD_D), Image.Resampling.NEAREST)
    return out


def validate(img: Image.Image, name: str) -> None:
    arr = np.array(img.convert("RGBA"))
    a = arr[:, :, 3]
    bad_alpha = np.count_nonzero((a != 0) & (a != 255))
    assert bad_alpha == 0, f"{name}: {bad_alpha} semi-transparent pixels"
    op = arr[a == 255][:, :3]
    cols = {tuple(int(v) for v in c) for c in np.unique(op, axis=0)} if op.size else set()
    extra = cols - PALETTE_SET
    assert not extra, f"{name}: off-palette colours {sorted(extra)[:5]}"


class Manifest:
    """Collects exports for one asset folder and writes manifest.json there."""

    def __init__(self, rel_dir: str, generator: str | None = None):
        self.rel_dir = rel_dir.strip("/")
        self.generator = generator or Path(sys.argv[0]).name
        self.items: list[dict] = []

    def export(self, name: str, art: Sprite | Image.Image, kind: str = "metal",
               frames: int = 1, anchor: str = "bottom", note: str = "",
               source: str = "original", license: str = "project-original",
               hanging: bool = False, external_ok: bool = False) -> dict:
        img = art.to_image() if isinstance(art, Sprite) else art.convert("RGBA")
        rel = f"{self.rel_dir}/{name}.png"
        validate(img, rel)
        assert img.width % frames == 0, f"{rel}: width {img.width} not divisible by {frames} frames"
        p1 = ASSETS / rel
        p1.parent.mkdir(parents=True, exist_ok=True)
        img.save(p1)
        q = _refine_qhd(img, kind)
        pq = ASSETS / "qhd" / rel
        pq.parent.mkdir(parents=True, exist_ok=True)
        q.save(pq)
        uhd = None
        if max(img.width, img.height) * UHD_D <= UHD_MAX_EDGE:
            pu = ASSETS / "uhd" / rel
            pu.parent.mkdir(parents=True, exist_ok=True)
            img.resize((img.width * UHD_D, img.height * UHD_D), Image.Resampling.NEAREST).save(pu)
            uhd = f"uhd/{rel}"
        item = {
            "name": name,
            "path": f"res://assets/{rel}",
            "size": [img.width, img.height],
            "frames": frames,
            "frame_size": [img.width // frames, img.height],
            "anchor": anchor,
            "hanging": hanging,
            "kind": kind,
            "note": note,
            "source": source,
            "license": license,
            "qhd": f"qhd/{rel}",
            "uhd": uhd,
            "sha256": hashlib.sha256(p1.read_bytes()).hexdigest()[:16],
        }
        self.items = [i for i in self.items if i["name"] != name] + [item]
        print(f"  {rel:58s} {img.width:4d}x{img.height:<4d} f={frames}")
        return item

    def write(self) -> Path:
        out = ASSETS / self.rel_dir / "manifest.json"
        out.parent.mkdir(parents=True, exist_ok=True)
        data = {
            "generator": f"tools/art/{self.generator}",
            "spec": "docs/art-spec.md 16-colour palette, binary alpha, 1x + 4x QHD + 6x UHD",
            "items": sorted(self.items, key=lambda i: i["name"]),
        }
        out.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        print(f"  manifest -> {out.relative_to(ROOT)} ({len(self.items)} items)")
        return out


# ------------------------------------------------------------ preview -------
def preview(sprites: Sequence[tuple[str, Sprite | Image.Image]], out: str | Path, scale: int = 4,
            bg: tuple[int, int, int] = (38, 34, 40), cols_px: int = 1400) -> Path:
    """Contact sheet for eyeballing (not shipped)."""
    ims = []
    for name, s in sprites:
        im = s.to_image() if isinstance(s, Sprite) else s.convert("RGBA")
        ims.append((name, im.resize((im.width * scale, im.height * scale), Image.Resampling.NEAREST)))
    x = y = 0
    row_h = 0
    pos = []
    for name, im in ims:
        if x and x + im.width > cols_px:
            x = 0
            y += row_h + 18
            row_h = 0
        pos.append((x, y))
        x += im.width + 12
        row_h = max(row_h, im.height)
    W = max(p[0] + im.width for p, (_, im) in zip(pos, ims)) + 4
    H = y + row_h + 22
    sheet = Image.new("RGBA", (W, H), bg + (255,))
    d = ImageDraw.Draw(sheet)
    for (px_, py_), (name, im) in zip(pos, ims):
        sheet.paste(im, (px_, py_), im)
        d.text((px_, py_ + im.height + 2), name, fill=(200, 194, 184, 255))
    out = Path(out)
    out.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out)
    return out
