"""Native-scale crops for a human inspection of fixed edges and moving blades."""
import sys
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

if __name__=='__main__':
    main(Path(sys.argv[1]))
