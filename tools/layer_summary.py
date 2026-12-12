#!/usr/bin/env python3
"""Run from the project root with Python, Pillow and NumPy after PaintedReview --all.

    python3 tools/layer_summary.py DIR [--rooms A1,A9,A14] [--jobs 3]

DIR holds the frozen PNG frames. JPEG sheets and layer-summary.json go beside
them. Auto-detect the original three-room set or require all thirteen rooms when
any Act I additions are present. --rooms accepts a specific capture subset.
Statistics use native RGB pixels before thumbnail scaling or compression.
"""
import argparse
import json
import os
from concurrent.futures import ThreadPoolExecutor
from threading import local
from itertools import combinations
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFont, ImageOps


FONT = Path("assets/fonts/LXGWWenKai-Medium.ttf")
ROOMS = {
    "A1": ("铸造厂", "沉棺矿厂", "#e7a66d", "矿井吊运线", "棺架与管道", "吊钩与旗帜", "承重铁桁架"),
    "A2": ("铸造厂", "装卸坡道", "#d2a076", "卸货铁道", "煤车与木桶", "吊钩与铁链", "铆接坡梁"),
    "A3": ("铸造厂", "陵墓外廊", "#a2b7d8", "守陵石像", "祭台与石像", "垂幡与藤蔓", "墓室拱券"),
    "A4": ("铸造厂", "熔渣双岛", "#e59861", "熔渣瀑布", "管道与标尺", "铁链与吊钩", "两岸岩基"),
    "A5": ("铸造厂", "刑场前廊", "#d99b74", "囚车登记处", "囚车与管道", "旗帜与铁链", "闸门基座"),
    "A6": ("铸造厂", "铸铁刑庭", "#e7c18e", "铸铁落锤", "石像与审判台", "刑庭旗帜", "环庭石基"),
    "B1": ("铸造厂", "运煤坡道", "#d2a076", "山腹煤栈", "运煤车与木桶", "铁链与吊钩", "斜井撑架"),
    "B2": ("铸造厂", "风箱间", "#86c5c1", "主风道", "管道与标尺", "铁链与旗帜", "风室基座"),
    "B3": ("铸造厂", "浇口井", "#ed9c67", "浇注井壁", "管道与木桶", "吊钩与铁链", "浇口墩"),
    "B4": ("铸造厂", "锻工食堂", "#e7bf94", "封死的炉灶", "餐桌与木桶", "旗帜与吊钩", "食堂砖拱"),
    "B5": ("铸造厂", "铆工名册室", "#d7ad80", "名册柜", "后排档案柜", "垂幡与铁链", "档案高台"),
    "A9": ("底层渠道", "断桥闸室", "#77c6be", "渠底闸门", "水管与标尺", "垂藤", "泄水桥墩"),
    "A14": ("圣殿中庭", "崩裂圣水池", "#9fbaf3", "玫瑰花窗", "圣像", "垂幡", "石砌扶拱"),
}
ORIGINAL = ("A1", "A9", "A14")
VIEWS = {"000": "左端", "192": "中段", "384": "右端"}
DELTA = 8
MIN_PCT = 0.08
FIXTURES = 8
INK, PAPER, MUTED, RULE = "#10151c", "#f3e7d2", "#b0bdc9", "#35414c"
COPPER = "#e4af75"
SHEET_WIDTH = 2056
LEFT = 280


# A FreeType face can only be used by one renderer at a time.
_fonts = local()


def font(size):
    if not hasattr(_fonts, "faces"):
        _fonts.faces = {}
    if size not in _fonts.faces:
        _fonts.faces[size] = ImageFont.truetype(str(FONT), size)
    return _fonts.faces[size]


def write(sheet, x, y, text, size=26, color=PAPER, anchor="lm"):
    ImageDraw.Draw(sheet).text((x, y), text, anchor=anchor, font=font(size), fill=color)


def sheet_header(height, title, caption, index, accent=COPPER):
    sheet = Image.new("RGB", (SHEET_WIDTH, height), INK)
    draw = ImageDraw.Draw(sheet)
    draw.rectangle((44, 35, 50, 118), fill=accent)
    write(sheet, 74, 55, title, 42)
    write(sheet, 74, 104, caption, 24, MUTED)
    write(sheet, SHEET_WIDTH-44, 54, "R U S T G R A V E", 27, accent, "rm")
    write(sheet, SHEET_WIDTH-44, 103, f"关卡美术审阅    /    {index:02d}", 23, MUTED, "rm")
    draw.line((44, 148, SHEET_WIDTH-44, 148), RULE, 2)
    return sheet


def paste(sheet, img, x, y, w, h):
    thumb = ImageOps.contain(img, (w, h), Image.Resampling.LANCZOS)
    sheet.paste(thumb, (x + (w-thumb.width)//2, y + (h-thumb.height)//2))
    ImageDraw.Draw(sheet).rectangle((x-1, y-1, x+w, y+h), outline=RULE)


def load(path, size=None):
    with Image.open(path) as im:
        if im.format != "PNG":
            raise ValueError(f"{path}: expected a lossless PNG capture")
        if im.width < 1280 or im.height < 720:
            raise ValueError(f"{path}: expected a frame at 1280x720 or larger")
        if size and size != im.size:
            raise ValueError(f"{path}: got {im.size}, expected {size}")
        return im.convert("RGB")


def verify_png(path, size):
    """Check dimensions and PNG integrity even for isolates omitted from sheets."""
    with Image.open(path) as frame:
        if frame.size != size or frame.format != "PNG":
            raise ValueError(f"{path}: expected a PNG at {size}")
        frame.verify()


def changed(base, removal):
    """One vote per pixel, even when all three channels have changed."""
    r, g, b = ImageChops.difference(base, removal).split()
    peak = ImageChops.lighter(r, ImageChops.lighter(g, b))
    return peak.point([0]*DELTA + [255]*(256-DELTA))


def stats(mask):
    count = mask.histogram()[255]
    pct = 100 * count / (mask.width * mask.height)
    return {"pixels": count, "percent": round(pct, 6), "above_threshold": pct > MIN_PCT}


def compare_views(gray, rooms):
    """Compare matching views by luminance correlation and mean absolute error."""
    result = {}
    for a, b in combinations(rooms, 2):
        rows = {}
        for pos in VIEWS:
            x, y = gray[a, pos], gray[b, pos]
            u, v = x - x.mean(), y - y.mean()
            norm = np.sqrt(np.sum(u*u)) * np.sqrt(np.sum(v*v))
            rows[pos] = {
                "pearson_r": round(float(np.sum(u*v) / norm), 5) if norm else None,
                "mean_abs_delta": round(float(np.mean(np.abs(x-y))), 5),
            }
        result[f"{a}-{b}"] = rows
    return result


def contact(folder, size, rooms):
    # Keep all three viewpoints legible and the long edge below 4096 pixels.
    w, h = (480, 270) if len(rooms) > 10 else (560, 315)
    stride = (SHEET_WIDTH - LEFT - 44 - w) // 2
    height = 250 + (h + 21) * len(rooms)
    count = f"{len(rooms)} 处场景"
    sheet = sheet_header(height, count + "   /   横向构图", "彩色原景    ·    同一高度取景，横移镜头观察空间层次", 1)
    gray = {}
    for i, (pos, label) in enumerate(VIEWS.items()):
        write(sheet, LEFT + stride*i, 186, f"{label}     X  {pos}", 24, MUTED)
    for j, room in enumerate(rooms):
        district, title, accent, *_ = ROOMS[room]
        top = 221 + (h + 21)*j
        write(sheet, 44, top+75, room, 47, accent)
        write(sheet, 44, top+135, title, 35)
        write(sheet, 44, top+187, district, 24, MUTED)
        for i, pos in enumerate(VIEWS):
            base = load(folder / f"{room}-{pos}.png", size)
            paste(sheet, base, LEFT+stride*i, top, w, h)
            thumb = base.convert("L").resize((160, 90), Image.Resampling.LANCZOS)
            gray[room, pos] = np.asarray(thumb, dtype=np.float64)
    sheet.save(folder / "contact-color.jpg", quality=93, subsampling=0)
    header = sheet_header(150, count + "   /   明度构图", "灰阶对照    ·    去掉色相，检查轮廓、光源和视觉重心", 2)
    sheet.paste(header)
    sheet.convert("L").save(folder / "contact-gray.jpg", quality=93)
    return compare_views(gray, rooms)


def room_summary(folder, room, index, size):
    district, title, accent, landmark, works, hanging, structure = ROOMS[room]
    names = [landmark, "远层支廊", works, hanging, structure, "可行走铺面", "临边护栏", "现场遗物", "照明器具", "前景构架"]
    if room not in ORIGINAL:
        names = [landmark, "后廊与支柱", works, hanging, structure, "行走面", "后缘护栏", "现场遗物", "灯具", "近景构架"]
    frames = {p: load(folder / f"{room}-{p}.png", size) for p in VIEWS}
    report = {"title": title, "district": district, "layers": {}, "lights_off": {}, "counts_by_view": {}}
    verify_png(folder / f"{room}-hud.png", size)
    for pos, base in frames.items():
        control = load(folder / f"{room}-{pos}-control.png", size)
        if ImageChops.difference(base, control).getbbox():
            raise ValueError(f"unstable animation control for {room}-{pos}")
        off = load(folder / f"{room}-{pos}-lights-off.png", size)
        report["lights_off"][pos] = stats(changed(base, off))
    sheet = sheet_header(3032, f"{room}    {district}   /   {title}",
                         f"每层取变化面积最大的镜位。金色标出移除后任一颜色通道变化达 {DELTA} 级的像素。", index, accent)
    columns = [360, 950, 1540]
    for x, label in zip([44, *columns], ["图层与镜位", "单独显示", "移除该层", "变化区域  /  对照原景"]):
        write(sheet, x, 189, label, 25, MUTED)
    for i, name in enumerate(names):
        layer = f"{i:02d}"
        views = {}
        best = -1
        for pos, base in frames.items():
            stem = f"{room}-{pos}"
            removed = load(folder / f"{stem}-without-{layer}.png", size)
            mask = changed(base, removed)
            views[pos] = stats(mask)
            if views[pos]["pixels"] > best:
                best = views[pos]["pixels"]
                focus, removal, region = pos, removed, mask
        for pos in VIEWS:
            if pos != focus:
                verify_png(folder / f"{room}-{pos}-only-{layer}.png", size)
        isolated = load(folder / f"{room}-{focus}-only-{layer}.png", size)
        visible = views[focus]["above_threshold"]
        report["layers"][layer] = {"name": name, "views": views, "best_view": focus,
                                    "visible": visible, "fixture": i == FIXTURES}
        y = 221 + 270*i
        write(sheet, 44, y+40, f"{layer}    {name}", 28)
        write(sheet, 44, y+95, f"{VIEWS[focus]}   /   X  {focus}", 23, MUTED)
        write(sheet, 44, y+156, f'{views[focus]["percent"]:.3f} %', 39, accent if visible else MUTED)
        write(sheet, 44, y+209, f"{best:,}  像素", 22, MUTED)
        # Keep the source frames uncropped. The right panel alone is annotated.
        overlay = frames[focus].convert("L").point(lambda n: n*0.45).convert("RGB")
        overlay.paste("#ffc15b", mask=region)
        for x, img in zip(columns, (isolated, removal, overlay)):
            paste(sheet, img, x, y, 448, 252)
    layers = list(report["layers"].values())
    for pos in VIEWS:
        hits = [item for item in layers if item["views"][pos]["above_threshold"]]
        report["counts_by_view"][pos] = {"visible": len(hits), "excluding_fixtures": sum(not t["fixture"] for t in hits)}
    report["visible"] = sum(t["visible"] for t in layers)
    report["excluding_fixtures"] = sum(t["visible"] and not t["fixture"] for t in layers)
    ImageDraw.Draw(sheet).line((44, 2934, SHEET_WIDTH-44, 2934), RULE, 2)
    write(sheet, 44, 2980, f"至少一处镜位变化面积超过 {MIN_PCT}%    /    {report['visible']} 层    ·    扣除照明器具后 {report['excluding_fixtures']} 层", 26, accent)
    write(sheet, SHEET_WIDTH-44, 2980, "水面、动态光照与粒子不计入层数", 23, MUTED, "rm")
    sheet.save(folder / f"{room}-layers.jpg", quality=93, subsampling=0)
    return report


def select_rooms(folder, requested):
    if requested:
        rooms = tuple(requested.split(","))
        if any(room not in ROOMS for room in rooms) or len(rooms) != len(set(rooms)):
            raise ValueError(f"unknown or duplicate room in {requested!r}")
        return rooms
    extra = ROOMS.keys() - set(ORIGINAL)
    if any(path.name.partition("-")[0] in extra for path in folder.glob("*.png")
           if "-sky-" not in path.name):
        return tuple(ROOMS)
    return ORIGINAL


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    parser.add_argument("--rooms", help="comma-separated PaintedReview subset, e.g. A1,A9,A14")
    parser.add_argument("--jobs", type=int, default=min(4, os.cpu_count() or 1))
    args = parser.parse_args()
    if args.jobs < 1:
        parser.error("--jobs must be positive")
    folder = args.folder
    rooms = select_rooms(folder, args.rooms)
    size = load(folder / f"{rooms[0]}-000.png").size
    data = {
        "size": size,
        "threshold": {"max_abs_rgb_delta_at_least": DELTA, "percent_strictly_above": MIN_PCT,
                      "room_rule": "Any of the three views. Count each layer once. Layer 08 is fixtures."},
        "grayscale_160x90": contact(folder, size, rooms),
        "rooms": {},
    }
    # Each worker owns its decoded RGB frames, masks and output sheet. Bound the
    # number of concurrent rooms for QHD captures as well as desktop captures.
    limit = max(1, 4 * 1280 * 720 // (size[0] * size[1]))
    with ThreadPoolExecutor(max_workers=min(limit, len(rooms), args.jobs)) as pool:
        pending = {room: pool.submit(room_summary, folder, room, index, size)
                   for index, room in enumerate(rooms, 3)}
        for room, future in pending.items():
            row = future.result()
            data["rooms"][room] = row
            print(f"{room}: {row['visible']} visible, {row['excluding_fixtures']} excluding fixtures", flush=True)
    for room, result in data["rooms"].items():
        for pos, counts in result["counts_by_view"].items():
            if counts["excluding_fixtures"] < 7:
                raise ValueError(f"{room}-{pos}: fewer than seven visible layers")
    (folder / "layer-summary.json").write_text(json.dumps(data, ensure_ascii=False, indent=2)+"\n", encoding="utf8")


if __name__ == "__main__":
    main()
