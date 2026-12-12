"""Read-only art review. Build an offline contact sheet and a searchable JSON inventory."""
import argparse
import base64
import hashlib
import html
import io
import json
import re
from collections import Counter, defaultdict
from pathlib import Path
from statistics import median

from PIL import Image, ImageStat

ROOT = Path(__file__).resolve().parents[2]
EXTENSIONS = {".png", ".jpg", ".jpeg", ".webp"}
CATEGORIES = {"actor": "角色", "scene": "环境与材质", "title": "标题", "fx": "特效",
              "ui": "界面", "source": "外部素材", "data": "数据贴图"}


def category(path):
    parts = set(path.parts)
    if parts & {"luts", "fonts"} or path.stem.endswith(("_nrm", "_rgh", "_normal", "_mask")):
        return "data"
    if parts & {"fx", "vfx", "fx_enemy_death"} or path.stem in {"glow_soft", "soft_glow"}:
        return "fx"
    if parts & {"external", "kenney_clean"}:
        return "source"
    if parts & {"characters", "player", "enemies"}:
        return "actor"
    if parts & {"ui", "icons", "credits"}:
        return "ui"
    return "title" if "title" in parts else "scene"


def inspect(file, path, manifest):
    digest = hashlib.sha256(file.read_bytes()).hexdigest()
    expected = manifest.get(path.as_posix(), {}).get("processed_sha256")
    row = dict(path=path.as_posix(), group=category(path), sha256=digest, issues=[],
               baseline="unlisted" if not expected else "same" if expected == digest else "changed")
    if row["baseline"] == "changed":
        row["issues"].append("hash_changed")
    try:
        with Image.open(file) as src:
            row["size"] = list(src.size)
            src.thumbnail((192, 140), Image.Resampling.LANCZOS)
            thumb = src.convert("RGBA")
    except (OSError, Image.DecompressionBombError):
        row["issues"].append("unreadable")
        return row, ""
    alpha = thumb.getchannel("A")
    if not alpha.getbbox():
        row["issues"].append("empty")
    elif row["group"] in {"actor", "scene", "title"}:
        # Avoid transparent padding, edge mattes and faint glows in the measurements.
        mask = alpha.point(lambda x: 255 if x >= 96 else 0)
        if mask.getbbox():
            row["luma"] = round(ImageStat.Stat(thumb.convert("L"), mask).mean[0], 1)
            row["saturation"] = round(ImageStat.Stat(thumb.convert("HSV"), mask).mean[1], 1)
    backdrop = Image.new("RGB", thumb.size, "#202632")
    backdrop.paste(thumb, mask=alpha)
    buf = io.BytesIO()
    backdrop.save(buf, "JPEG", quality=85)
    return row, base64.b64encode(buf.getvalue()).decode("ascii")


def check_sequences(rows):
    """Only compare consecutive art variants in the same action and density."""
    actions = defaultdict(list)
    for row in rows:
        path = Path(row["path"])
        if row["group"] == "actor" and "luma" in row and re.search(r"\d+$", path.stem):
            actions[path.parent, re.sub(r"\d+$", "", path.stem)].append(row)
    for frames in actions.values():
        if len(frames) < 4:
            continue
        for field, floor in (("luma", 24), ("saturation", 36)):
            center = median(r[field] for r in frames)
            mad = median(abs(r[field] - center) for r in frames)
            for row in frames:
                if abs(row[field] - center) > max(floor, 4 * mad):
                    row["issues"].append(field)


def report(root, output):
    baseline = root / "tools/unify_manifest.json"
    manifest = json.loads(baseline.read_text(encoding="utf-8")) if baseline.is_file() else {}
    rows, pictures = [], {}
    for file in sorted((root / "assets").rglob("*")):
        if file.is_file() and file.suffix.lower() in EXTENSIONS:
            row, thumb = inspect(file, file.relative_to(root), manifest)
            rows.append(row)
            pictures[row["path"]] = thumb
    if not rows:
        raise ValueError("No raster textures found in assets/")
    check_sequences(rows)
    output.mkdir(parents=True, exist_ok=True)
    counts = Counter(r["group"] for r in rows)
    review = sum(bool(r["issues"]) for r in rows)
    data = {"count": len(rows), "review": review, "groups": counts, "manifest": bool(manifest), "items": rows}
    (output / "inventory.json").write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    with (output / "index.html").open("w", encoding="utf-8") as out:
        out.write("""<!doctype html><html lang="zh-CN"><meta charset="utf-8">
<title>锈墓 · 贴图审查</title><style>
body{margin:3%;background:#10151c;color:#ccd3dd;font:15px/1.5 system-ui}
h1,h2,b,a{color:#e1b47c}section{display:grid;grid-template-columns:repeat(auto-fill,minmax(204px,1fr));gap:8px}
article{background:#202632;padding:9px;overflow-wrap:anywhere;font-size:12px}
img{display:block;margin:auto;width:100%;height:140px;object-fit:contain}
small{color:#aeb9cd}a{margin-right:18px}article:has(b){outline:1px solid #ca8851}
</style><h1>锈墓 · 贴图审查</h1>""")
        out.write(f"<p>{len(rows)} 张 · {review} 张待复核。包含备用原图。颜色仅比较同一动作序列，数字范围为 0–255。"
                  "哈希变化表示文件有更新。原图未叠加游戏内材质和光照。</p>")
        for group, title in CATEGORIES.items():
            out.write(f'<a href="#{group}">{title} {counts[group]}</a>')
        for group, title in CATEGORIES.items():
            out.write(f'<h2 id="{group}">{title}</h2><section>')
            for row in sorted(rows, key=lambda r: not r["issues"]):
                if row["group"] != group:
                    continue
                name = row["path"]
                size = " × ".join(map(str, row.get("size", [])))
                out.write(f'<article><img loading="lazy" alt="" src="data:image/jpeg;base64,{pictures[name]}">'
                          f'{html.escape(name)}<br><small>{size} · {row["baseline"]}</small>')
                if "luma" in row:
                    out.write(f'<br>亮度 {row["luma"]} · 饱和度 {row["saturation"]}')
                if row["issues"]:
                    out.write(f'<br><b>{", ".join(row["issues"])}</b>')
                out.write("</article>")
            out.write("</section>")
        out.write("</html>")
    print(f"{len(rows)} textures, {review} to inspect, {output / 'index.html'}")
    return rows


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=ROOT / "build/art-review")
    results = report(ROOT, parser.parse_args().out)
    raise SystemExit(int(any("unreadable" in r["issues"] for r in results)))
