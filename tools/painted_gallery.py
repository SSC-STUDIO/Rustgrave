"""Build an offline index of the GPU captures produced by painted_review.gd."""
import json
import sys
from html import escape
from pathlib import Path

HEADER = """<!doctype html>
<html lang="zh-CN">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>锈墓 · 三处遗址</title>
<style>
body{max-width:1300px;margin:auto;padding:4vw;background:#10151e;color:#d4dbe1;font:17px/1.75 system-ui}
h1,h2{color:#ffe1a9;font-family:serif;font-weight:normal;letter-spacing:.12em}
h2{border-top:1px solid #465261;padding-top:1.3em;margin-top:2.4em}
a,summary{color:#8ed8d1;cursor:pointer;text-underline-offset:.3em}
h3{color:#ffe1a9;font-size:1.12em}
small{color:#d8b57b;letter-spacing:.3em}
img{width:100%;display:block;max-width:100%;height:auto}
.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(360px,100%),1fr));gap:18px}
details{padding:.6em 0;border-bottom:1px solid #283544}
figure{margin:0}
figcaption{color:#a5b7c9;font-size:.88em;padding-bottom:.5em}
summary:hover,a:hover{color:#fff}
</style>
<small>RUSTGRAVE &nbsp; / &nbsp; 2D</small>
<h1>锈墓 · 三处遗址</h1>
<p>同一房间取左端、中段和右端三个固定机位。展开图层可查看完整画面、单独图层与移除后的差异。点击图片查看原始分辨率。</p>
<nav><a href="#A1">沉棺矿厂</a>　<a href="#A9">断桥闸室</a>　<a href="#A14">崩裂圣水池</a>　<a href="contact-gray.jpg">灰阶构图</a>　<a href="layer-summary.json">测量数据</a></nav>
<p>任一颜色通道相差至少 8 级的像素计入变化面积。九个机位均按移除后变化超过画面 0.08% 计数。灯具、光效、粒子、角色和界面均不计入九层。</p>
<a href="contact-color.jpg"><img src="contact-color.jpg" alt="三处样板的九个机位"></a>
"""


def build(folder):
    data = json.loads((folder / 'layer-summary.json').read_text())
    parts = [HEADER]

    def gallery(entries):
        parts.append('<div class="grid">')
        for key, label in entries:
            file = key + '.png'
            if not (folder / file).is_file():
                raise FileNotFoundError(file)
            parts.append(f'<figure><a href="{file}"><img loading="lazy" width="1280" height="720" '
                         f'src="{file}" alt="{escape(label)}"></a><figcaption>{escape(label)}</figcaption></figure>')
        parts.append('</div>')

    for room, title in [('A1', '沉棺矿厂'), ('A9', '断桥闸室'), ('A14', '崩裂圣水池')]:
        parts.append(f'<h2 id="{room}">{room}　{title}</h2><p><a href="{room}-layers.jpg">图层分解与变化区域总览</a>'
                     f'　<a href="{room}-hud.png">入口界面</a></p>')
        for pos, place in [('000', '左端'), ('192', '中段'), ('384', '右端')]:
            key = f'{room}-{pos}'
            counts = data['rooms'][room]['counts_by_view'][pos]['excluding_fixtures']
            parts.append(f'<h3>{place}　X {pos}　·　剔除灯具后有 {counts} 层</h3>')
            gallery([(key, '原景'), (key+'-lights-off', '关闭场景动态光'), (key+'-control', '同机位复拍')])
            for layer, record in data['rooms'][room]['layers'].items():
                area = record['views'][pos]['percent']
                name = escape(record['name']) + ('（另列）' if record['fixture'] else '')
                parts.append(f'<details><summary>{int(layer)+1:02}　{name}　·　{area:.3f}%</summary>')
                gallery([(key, '原景'), (key+'-only-'+layer, '仅本层'), (key+'-without-'+layer, '移除本层')])
                parts.append('</details>')
    parts.append('<p><a href="#">回到页首</a></p></html>')
    (folder / 'index.html').write_text('\n'.join(parts), encoding='utf8')


if __name__ == '__main__':
    build(Path(sys.argv[1]))
