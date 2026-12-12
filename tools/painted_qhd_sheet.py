"""Native-scale crops for a human inspection of fixed edges and moving blades."""
import argparse
from io import BytesIO
import subprocess
from pathlib import Path
from PIL import Image, ImageFont, ImageDraw


def main(folder):
    sheet = Image.new('RGB',(2424,1038),'#10161d')
    draw = ImageDraw.Draw(sheet)
    font = 'assets/fonts/LXGWWenKai-Medium.ttf'
    def title(x,y,text,n=30,fill='#eddbba'):
        draw.text((x,y),text,font=ImageFont.truetype(font,n),fill=fill,anchor='lm')
    title(47,61,'锈墓   /   远景细节',46)
    title(1798,64,'2560 × 1440    ·    原尺寸裁切',29,'#94b2be')
    draw.line((47,117,2378,117), '#52473f',2)
    for i,(key,label,x,y) in enumerate([
            ('A9','圆闸  /  辐板与铆钉',565,245-110),
            ('A14','玫瑰窗  /  铅条与彩玻璃',544,138-5),
            ('B2','风箱间  /  叶片与固定外圈',504.35,122.45-32)]):
        src=Image.open(folder/'qhd'/f'{key}-sky-003.png')
        assert src.size == (2560,1440)
        left = min(1812,max(0,round(x*4-235)-374))
        top = max(0,round(y*4)-374)
        tile = src.crop((left,top,left+748,top+748))
        sheet.paste(tile,(47+i*790,160))
        title(47+i*790,974,key+'    '+label,32)
    sheet.save(folder/'Horizon-Detail.png')


def compare_projection(folder, ref):
    """Reconstruct the former plate draw rect without simulating lighting or camera."""
    path = "assets/painted/rooms/a14_depth.webp"
    old_bytes = subprocess.check_output(["git", "show", f"{ref}:{path}"])
    with Image.open(BytesIO(old_bytes)) as old, Image.open(path) as new:
        if old.size != (1536, 1024) or new.size != (3072, 2048):
            raise ValueError("Expected the original sample art and its 2x restoration")
        # Both use 768 units across at 4 physical pixels per unit. The old
        # display rect forced 439 units of height on the 3:2 source texture.
        before = old.convert("RGB").resize((3072, 439*4), Image.Resampling.BILINEAR)
        after = new.convert("RGB")
    sheet = Image.new("RGB", (2048, 1256), "#10161d")
    draw = ImageDraw.Draw(sheet)
    def label(x, y, text, size, color="#eddbba"):
        font = ImageFont.truetype("assets/fonts/LXGWWenKai-Medium.ttf", size)
        draw.text((x, y), text, font=font, fill=color, anchor="lm")
    label(52, 56, "锈墓   /   圣水池的玫瑰窗", 44)
    label(1547, 56, "QHD    ·    1 画面像素 / 1 屏幕像素", 27, "#94b2be")
    draw.line((52, 108, 1996, 108), "#52473f", 2)
    for x, src, caption in ((52, before, "旧版   /   纵向压缩 14.3%     ·     1536 × 1024"),
                            (1052, after, "本版   /   等比取景     ·     3072 × 2048")):
        label(x, 162, caption, 34)
        cx, cy = 544*4, round(138*src.height/512)
        sheet.paste(src.crop((cx-472, cy-472, cx+472, cy+472)), (x, 211))
    label(52, 1206, "按两版贴图与绘制尺寸重建，围绕窗心截取相同范围。未叠加灯光、粒子和前景。", 29, "#94b2be")
    sheet.save(folder/"Rose-Projection.png")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    parser.add_argument("--compare-ref", help="Three-room sample Git revision, e.g. 4af1633b")
    args = parser.parse_args()
    main(args.folder)
    if args.compare_ref:
        compare_projection(args.folder, args.compare_ref)
