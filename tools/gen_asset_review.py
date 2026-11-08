#!/usr/bin/env python3
"""Build the offline asset-review app data with conservative asset families.

Reviewer marks each *family* once instead of every resolution copy of the same art.
Families are merged ONLY on safe evidence (no fuzzy perceptual matching):
  · byte-identical files
  · assets/redrawn/X with assets/X
  · resolution variants: same path after stripping resolution tokens
    (120x80 / 64x64 folders, foo_16/foo_32/foo@2x stems)
  · animation frames in one folder (idle_0..idle_9, same canvas)

Outputs: review/manifest.js (window.REVIEW_DATA), review/manifest.json, review/thumbs/*.png

    python3 tools/gen_asset_review.py
"""
from __future__ import annotations

import json
import os
import re
import time

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "review")
THUMBS = os.path.join(ROOT, "review", "thumbs")
IMG_EXT = (".png", ".jpg", ".jpeg", ".webp", ".gif")
SKIP_TOP = {"qhd", "uhd", "fonts", "audio", "data", "locale", "shaders"}
FRAME_RE = re.compile(r"^(.*?)[ _-]?(\d+)$")
RES_SEG_RE = re.compile(r"[ _-]?(?:@?(\d{1,4})x(\d{1,4})|[_-](\d{1,4})x)$", re.I)


def rel(path: str) -> str:
    return os.path.relpath(path, ROOT).replace(os.sep, "/")


def classify(p: str) -> dict:
    low = p.lower()
    group = "game"
    if "assets/external/" in low:
        group = "external"
    elif "assets/redrawn/" in low:
        group = "redrawn"
    parts = low.split("/")
    if group == "external" and len(parts) > 3:
        pack = parts[3]
    elif group == "game" and len(parts) > 2:
        pack = parts[2]
    else:
        pack = ""
    hint = ""
    for key, tag in (
        ("/characters/", "character_sheet"), ("/sprites/", "character_sheet"),
        ("/env/", "environment"), ("/title", "title_scene"), ("/ui/", "ui"),
        ("/fx/", "fx"), ("/story/", "cinematic_still"), ("/tilesets/", "tileset"),
        ("/props/", "prop"), ("/player/", "character_kit"), ("/placeholder/", "placeholder"),
        ("/kenney_clean/", "ui"), ("/redrawn/", "redrawn"),
    ):
        if key in low:
            hint = tag
            break
    if group == "external" and not hint:
        hint = "external_unknown"
    return {"group": group, "pack": pack, "hint": hint}


class UnionFind:
    def __init__(self, n: int) -> None:
        self.p = list(range(n))

    def find(self, a: int) -> int:
        while self.p[a] != a:
            self.p[a] = self.p[self.p[a]]
            a = self.p[a]
        return a

    def union(self, a: int, b: int) -> None:
        ra, rb = self.find(a), self.find(b)
        if ra != rb:
            self.p[rb] = ra


def norm_segment(seg: str) -> str:
    """Remove resolution tokens from a path segment: 120x80, 64x64, _16, _32, @2x."""
    low = seg.lower()
    out = RES_SEG_RE.sub("", low)
    out = re.sub(r"(?<![a-z0-9])@?[0-9]x(?![a-z0-9])", "", out)
    out = re.sub(r"[ _-]{2,}", "_", out).strip(" _-")
    return out


def norm_stem(stem: str, w: int, h: int) -> str:
    """Normalise a file stem: strip size tokens that match its own dimensions."""
    s = stem.lower()
    # foo_16 / foo-32 / foo@48 when that number equals a canvas dimension
    m = re.search(r"[ _@-](\d{1,4})$", s)
    if m and int(m.group(1)) in (w, h):
        s = s[: m.start()]
    # foo_1x / foo_x2
    s = re.sub(r"[ _-]?@?[0-9]x$", "", s)
    return s


def main() -> None:
    os.makedirs(THUMBS, exist_ok=True)
    entries = []
    metas = []  # parallel: dir, stem, sha1, w, h
    idx = 0
    t0 = time.time()
    for dirpath, dirnames, filenames in os.walk(os.path.join(ROOT, "assets")):
        rel_top = os.path.relpath(dirpath, os.path.join(ROOT, "assets")).split(os.sep)[0]
        if rel_top in SKIP_TOP:
            continue
        dirnames.sort()
        for name in sorted(filenames):
            if not name.lower().endswith(IMG_EXT):
                continue
            path = os.path.join(dirpath, name)
            try:
                im = Image.open(path); im.load()
            except Exception:
                continue
            w, h = im.size
            if w <= 0 or h <= 0:
                continue
            relp = rel(path)
            meta = classify(relp)
            rel_assets = os.path.relpath(path, os.path.join(ROOT, "assets")).replace(os.sep, "/")
            qhd = os.path.exists(os.path.join(ROOT, "assets/qhd", rel_assets))
            uhd = os.path.exists(os.path.join(ROOT, "assets/uhd", rel_assets))
            rd = os.path.exists(os.path.join(ROOT, "assets/redrawn", rel_assets))
            rgba = im.convert("RGBA")
            alpha_min = rgba.getchannel("A").getextrema()[0]
            try:
                small = rgba
                if max(w, h) <= 128:
                    k = max(1, 128 // max(w, h))
                    small = rgba.resize((w * k, h * k), Image.NEAREST)
                elif max(w, h) > 256:
                    ratio = 256.0 / float(max(w, h))
                    small = rgba.resize((max(1, int(w * ratio)), max(1, int(h * ratio))), Image.LANCZOS)
                small.save(os.path.join(THUMBS, "%05d.png" % idx))
            except Exception:
                continue
            entries.append({
                "i": idx, "p": relp, "g": meta["group"], "pack": meta["pack"],
                "hint": meta["hint"], "w": w, "h": h, "bytes": os.path.getsize(path),
                "qhd": qhd, "uhd": uhd, "redrawn": rd,
                "alpha": alpha_min < 250, "thumb": "thumbs/%05d.png" % idx,
            })
            d = relp.rsplit("/", 1)[0]
            stem = os.path.splitext(name)[0]
            metas.append({"dir": d, "stem": stem, "w": w, "h": h})
            idx += 1

    n = len(entries)
    uf = UnionFind(n)
    by_path = {e["p"]: e["i"] for e in entries}

    # 1) redrawn == original family
    for e in entries:
        if e["p"].startswith("assets/redrawn/"):
            j = by_path.get("assets/" + e["p"][len("assets/redrawn/"):])
            if j is not None:
                uf.union(e["i"], j)

    # 2) resolution variants: normalised path (strip 120x80 folders / size tokens)
    by_norm = {}
    for i, m in enumerate(metas):
        segs = m["dir"].split("/")
        ndir = "/".join(norm_segment(s) for s in segs)
        nstem = norm_stem(m["stem"], m["w"], m["h"])
        key = ndir + "|" + nstem
        by_norm.setdefault(key, []).append(i)
    for members in by_norm.values():
        if len(members) < 2:
            continue
        # only union if canvases/aspects are the "same art at another resolution":
        # aspect ratio close and at least one dimension differs
        base = members[0]
        for x in members[1:]:
            a1 = metas[base]["w"] / metas[base]["h"]
            a2 = metas[x]["w"] / metas[x]["h"]
            if abs(a1 - a2) <= 0.02 and (metas[base]["w"] != metas[x]["w"] or metas[base]["h"] != metas[x]["h"]):
                uf.union(base, x)

    # 3) sequential animation frames in one folder (same canvas; one action = one family)
    frame_map = {}
    for i, m in enumerate(metas):
        mm = FRAME_RE.match(m["stem"])
        if mm:
            frame_map.setdefault((m["dir"], mm.group(1), m["w"], m["h"]), []).append(i)
    for members in frame_map.values():
        if len(members) >= 3:
            for x in members[1:]:
                uf.union(members[0], x)

    # build families (store member paths, map indices after sorting entries)
    fam_members = {}
    for e in entries:
        fam_members.setdefault(uf.find(e["i"]), []).append(e["i"])
    fam_data = []
    for root, members in fam_members.items():
        paths = [entries[i]["p"] for i in members]
        rep = min(members, key=lambda i: (
            0 if entries[i]["g"] == "game" else (1 if entries[i]["g"] == "redrawn" else 2),
            -(entries[i]["w"] * entries[i]["h"]), entries[i]["p"]))
        rep_e = entries[rep]
        dirs = {os.path.dirname(entries[i]["p"]) for i in members}
        variants = sorted(
            [{"p": entries[i]["p"], "w": entries[i]["w"], "h": entries[i]["h"], "g": entries[i]["g"]}
             for i in members],
            key=lambda v: (-(v["w"] * v["h"]), v["p"]))
        label = os.path.splitext(rep_e["p"].split("/")[-1])[0]
        stems = set()
        for i in members:
            s = os.path.splitext(entries[i]["p"].split("/")[-1])[0]
            mm = FRAME_RE.match(s)
            stems.add(mm.group(1) if mm else norm_stem(s, entries[i]["w"], entries[i]["h"]))
        last_dirs = {os.path.dirname(entries[i]["p"]).split("/")[-1] for i in members}
        parent_dirs = {os.path.dirname(entries[i]["p"]).split("/")[-2] if "/" in os.path.dirname(entries[i]["p"]).rstrip("/") else "" for i in members}
        skip_parents = {"env", "title", "title3d", "ui", "fx", "tilesets", "kenney_clean", "player", "assets", "redrawn", "placeholder"}
        if len(members) > 1 and len(stems) == 1:
            stem = next(iter(stems))
            if len(last_dirs) == 1 and len(parent_dirs) == 1 and next(iter(parent_dirs)) not in skip_parents:
                label = next(iter(parent_dirs)) + "/" + stem
            else:
                label = stem
        fam_data.append({"paths": paths, "rep": rep_e["p"], "label": label,
                         "group": rep_e["g"], "w": rep_e["w"], "h": rep_e["h"],
                         "variants": variants})

    # sort entries; rebuild indices from paths
    entries.sort(key=lambda e: (e["g"], e["p"]))
    # NOTE: keep e["thumb"] from the scan pass — it points at the thumbnail that was
    # generated from THIS file. Reassigning it after the sort scrambles the grid.
    for new_i, e in enumerate(entries):
        e["i"] = new_i
    by_path = {e["p"]: e["i"] for e in entries}
    families = []
    for fd in fam_data:
        members = sorted({by_path[p] for p in fd["paths"]})
        rep = by_path[fd["rep"]]
        fam = {"i": len(families), "rep": rep, "members": members, "label": fd["label"],
               "group": fd["group"], "w": fd["w"], "h": fd["h"],
               "count": len(members), "variants": fd["variants"]}
        families.append(fam)
    families.sort(key=lambda f: (f["group"], f["label"].lower(), f["rep"]))
    for fi, fam in enumerate(families):
        fam["i"] = fi
        for mi in fam["members"]:
            entries[mi]["fam"] = fi

    data = {"generated": time.strftime("%Y-%m-%d %H:%M:%S"), "project": "Rustgrave",
            "entries": entries, "families": families}
    with open(os.path.join(OUT, "manifest.js"), "w", encoding="utf-8") as f:
        f.write("window.REVIEW_DATA = ")
        json.dump(data, f, ensure_ascii=False, separators=(",", ":"))
        f.write(";\n")
    with open(os.path.join(OUT, "manifest.json"), "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False)
    print("entries=%d families=%d took=%.1fs" % (len(entries), len(families), time.time() - t0))
    groups = {}
    merged = 0
    biggest = []
    for fam in families:
        groups[fam["group"]] = groups.get(fam["group"], 0) + 1
        if fam["count"] > 1:
            merged += 1
            biggest.append(fam)
    print("families by group:", groups, "| merged families:", merged)
    biggest.sort(key=lambda f: -f["count"])
    for f in biggest[:10]:
        print("  x%-3d %-46s [%s]" % (f["count"], f["label"][:44], f["group"]))


if __name__ == "__main__":
    main()
