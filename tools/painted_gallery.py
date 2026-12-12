"""Build an offline index of the GPU captures produced by painted_review.gd."""
import json
import sys
from html import escape
from pathlib import Path

# Older gallery reports contain only room ids. Keep them readable without
# depending on Pillow or NumPy when rebuilding the standalone HTML.
LEGACY = {"A1": ("铸造厂", "沉棺矿厂"), "A9": ("底层渠道", "断桥闸室"), "A14": ("圣殿中庭", "崩裂圣水池")}
VIEWS = {"000": "左端", "192": "中段", "384": "右端"}


HEADER = """<!doctype html>
<html lang="zh-CN">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>锈墓 · 场景审阅</title>
<style>
body{max-width:1300px;margin:auto;padding:4vw;background:#10151e;color:#d4dbe1;font:17px/1.75 system-ui}
h1,h2{color:#ffe1a9;font-family:serif;font-weight:normal;letter-spacing:.12em}
h2{border-top:1px solid #465261;padding-top:1.3em;margin-top:2.4em}
a,summary{color:#8ed8d1;cursor:pointer;text-underline-offset:.3em}
h3{color:#ffe1a9;font-size:1.12em}
small{color:#d8b57b;letter-spacing:.3em}
nav{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(195px,100%),1fr));gap:.45rem 1rem}
nav a{padding:.35em .6em;background:#182430;text-decoration:none}
nav b{display:inline-block;width:2.6em;color:#d8b57b}
img{width:100%;display:block;max-width:100%;height:auto}
.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(360px,100%),1fr));gap:18px}
details{padding:.6em 0;border-bottom:1px solid #283544}
figure{margin:0}
figcaption{color:#a5b7c9;font-size:.88em;padding-bottom:.5em}
summary:hover,a:hover{color:#fff}
summary{font-variant-numeric:tabular-nums}
summary+.grid{margin-top:1em}
</style>
<body id="top">
<small>RUSTGRAVE &nbsp; / &nbsp; 2D</small>
"""


def build(folder):
    data = json.loads((folder / 'layer-summary.json').read_text(encoding='utf8'))
    rooms = data["rooms"]
    w, h = data["size"]
    limits = data["threshold"]
    delta = limits["max_abs_rgb_delta_at_least"]
    percent = limits["percent_strictly_above"]
    parts = [HEADER, f'<h1>锈墓 · {len(rooms)} 处场景</h1>',
             f'<p>每处场景取左端、中段和右端三个固定机位，共 {len(rooms)*len(VIEWS)} 个机位。'
             f'点图查看 {w} × {h} 原图，展开图层可对照单独显示和移除后的画面。</p>',
             '<nav aria-label="房间目录">']
    labels = {}
    for room, row in rooms.items():
        district, title = LEGACY.get(room, ("", room))
        labels[room] = escape(row.get("district", district)), escape(row.get("title", title))
        parts.append(f'<a href="#{room}"><b>{room}</b>{labels[room][1]}</a>')
    parts += ['</nav>', '<p><a href="contact-color.jpg">彩色构图</a>　'
              '<a href="contact-gray.jpg">灰阶构图</a>　<a href="layer-summary.json">测量数据</a></p>',
              f'<p>移除一层后，任一 RGB 通道相差至少 {delta} 级的像素计入变化面积。'
              f'单个机位的变化面积超过 {percent}% 才计为可见。灯具单列，动态光照、粒子、角色和界面不计入图层。</p>',
              '<details open><summary>横向构图总览</summary>'
              '<a href="contact-color.jpg"><img src="contact-color.jpg" alt="各场景的左、中、右机位"></a></details>']

    def gallery(entries):
        parts.append('<div class="grid">')
        for key, label in entries:
            file = key + '.png'
            if not (folder / file).is_file():
                raise FileNotFoundError(file)
            parts.append(f'<figure><a href="{file}"><img loading="lazy" decoding="async" width="{w}" height="{h}" '
                         f'src="{file}" alt="{escape(label)}"></a><figcaption>{escape(label)}</figcaption></figure>')
        parts.append('</div>')

    for room, row in rooms.items():
        district, title = labels[room]
        for file in [f"{room}-layers.jpg", f"{room}-hud.png"]:
            if not (folder / file).is_file():
                raise FileNotFoundError(file)
        parts.append(f'<h2 id="{room}">{room}　{district} / {title}</h2><p>'
                     f'<a href="{room}-layers.jpg">图层分解与变化区域总览</a>'
                     f'　<a href="{room}-hud.png">入口界面</a>　<a href="#top">返回目录</a></p>')
        for pos, place in VIEWS.items():
            key = f'{room}-{pos}'
            counts = row['counts_by_view'][pos]['excluding_fixtures']
            parts.append(f'<h3>{place}　X {pos}　·　剔除灯具后有 {counts} 层</h3>')
            gallery([(key, '原景'), (key+'-lights-off', '关闭场景动态光'), (key+'-control', '同机位复拍')])
            for layer, record in row['layers'].items():
                area = record['views'][pos]['percent']
                name = escape(record['name']) + ('（另列）' if record['fixture'] else '')
                parts.append(f'<details><summary>{layer}　{name}　·　{area:.3f}%</summary>')
                gallery([(key, '原景'), (key+'-only-'+layer, '仅本层'), (key+'-without-'+layer, '移除本层')])
                parts.append('</details>')
    parts.append('<p><a href="#top">回到页首</a></p></body></html>')
    (folder / 'index.html').write_text('\n'.join(parts), encoding='utf8')


if __name__ == '__main__':
    build(Path(sys.argv[1]))
