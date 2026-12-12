"""Foundry penitent, flue bearer and executioner. Rebuild with Pillow and NumPy.

The origin in every plate is planted at (64,100). Draw separate poses for
rest, walking, anticipation, impact and recoil. No texture inputs.
"""
from math import cos, pi, sin
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).parent
S = 4
W, H = 128, 104
IRON = ("#1a202c", "#435065", "#879493", "#e3debb")
GILT = ("#3e2021", "#904b28", "#c58f52", "#ffdf91")
CLOTH = ("#200f21", "#581d2b", "#9c3530", "#ea6d37")
BONE = ("#362132", "#775248", "#c1a470", "#ffecad")
JADE = ("#14222b", "#16414d", "#468283", "#a2e9cf")
INK = "#0e101a"


class Plate:
    def __init__(self):
        self.image = Image.new("RGBA", (W*S, H*S))
        self.paint = ImageDraw.Draw(self.image)
        self.light = Image.new("RGBA", self.image.size)

    @staticmethod
    def point(x, y):
        return round((64 + x)*S), round((100 - y)*S)

    def stroke(self, pts, color, width=1):
        self.paint.line([self.point(*v) for v in pts], color,
                        max(1, round(S*width)), joint="curve")

    def panel(self, pts, color):
        self.paint.polygon([self.point(*v) for v in pts], color)

    def disc(self, x, y, r, color, tall=1, light=False):
        draw = ImageDraw.Draw(self.light) if light else self.paint
        draw.ellipse([self.point(x-r, y+r*tall), self.point(x+r, y-r*tall)], color)

    def stud(self, x, y, r, palette=GILT):
        self.disc(x, y, r+0.4, INK)
        self.disc(x, y, r, palette[1])
        self.disc(x-0.25*r, y+0.33*r, r*0.68, palette[2], 0.8)
        self.disc(x-0.45*r, y+0.55*r, r*0.32, palette[3], 0.65)

    def fire(self, x, y, r, cold=False):
        color = "#43faff" if cold else "#ff5112"
        self.disc(x, y, r*1.45, color, 0.8, True)
        self.disc(x, y, r, color, 0.65)
        self.disc(x, y, r*0.6, "#fffae6", 0.45)

    def plate(self, x, y, w, h, palette=IRON, slope=0):
        def shape(*pts):
            return [(x + a*w, y + b*h + a*slope) for a, b in pts]
        self.panel(shape((-.53,.0),(-.36,.35),(.0,.55),(.44,.32),(.55,-.27),
                         (.12,-.6),(-.48,-.35)), INK)
        self.panel(shape((-.48,.0),(-.31,.31),(.0,.49),(.4,.29),(.49,-.23),
                         (.1,-.52),(-.44,-.33)), palette[0])
        self.panel(shape((-.47,.0),(-.29,.32),(.0,.5),(.4,.29),(.46,-.04),
                         (-.12,-.25),(-.44,-.19)), palette[1])
        self.panel(shape((-.44,.0),(-.31,.33),(.0,.48),(.35,.28),
                         (.0,.24),(-.2,.11),(-.27,-.17)), palette[2])
        self.stroke(shape((-.44,.02),(-.31,.33),(-.04,.47)), palette[3], .65)
        self.stroke(shape((-.38,-.22),(.04,-.4),(.35,-.23)), palette[2], .65)

    def limb(self, a, b, width, palette=IRON):
        for scale, tone in [(1.0, INK), (.88, palette[0]), (.62, palette[1])]:
            self.stroke([a, b], tone, width*scale)
        for i in range(4):
            f = (i+.3)/4.0
            x = a[0]*(1-f) + b[0]*f
            y = a[1]*(1-f) + b[1]*f
            self.plate(x, y, width*.89, width*.68, palette, -1)

    def worn(self):
        rgb = np.array(self.image.convert("RGB"), dtype=np.float32)
        glow = self.light.filter(ImageFilter.GaussianBlur(3.1*S))
        # Dry-brush texture: long scratches, short flakes and fine pigment.
        rng = np.random.default_rng(149)
        for dx, dy, amount in [(11,3,10), (4,7,7), (1,1,6)]:
            field = rng.normal(0, amount, (H*S//dy, W*S//dx)).astype("float32")
            brush = Image.fromarray(field).resize(self.image.size, Image.Resampling.BICUBIC)
            rgb += np.array(brush)[:, :, None]
        rgb += np.array(glow, dtype=np.float32)[:, :, :3]*1.5
        out = Image.fromarray(rgb.clip(0,255).astype("uint8"))
        out.putalpha(self.image.getchannel("A"))
        return out


def paint(kind, frame):
    p = Plate()
    boss, flue = kind == "judge", kind == "flue"
    phase = frame*pi/4
    step = 1 if 8 <= frame < 16 else 0
    tuck = min(1, max(0, (frame-15)/4)) if frame < 20 else 0
    hit = max(0, 1-(frame-20)/4) if frame >= 20 else 0
    x = 5*tuck - 8*hit
    y = 32 + 1.7*sin(phase) - 7*tuck - 5*hit + (4 if boss else 0)
    cloth, shell = (JADE, GILT) if flue else (CLOTH, IRON)
    rim = BONE if boss else GILT
    # The rear leg takes over exactly when the forward heel rises.
    for side in [-1, 1]:
        stride = step*sin(phase)*side
        fx, fy = side*11 + 10*stride, 7*max(0, side*cos(phase))*step
        kx, ky = fx*.73-4, y*.47+fy*.44
        p.limb((x+4*side,y+3),(kx,ky),11)
        p.limb((kx,ky),(fx,fy+3),8,GILT)
        p.plate(kx,ky,10,12,shell)
        p.stud(kx-1,ky,2,rim)
        p.panel([(fx-9,fy),(fx-8,fy+4),(fx-2,fy+7),(fx+4,fy+6),(fx+5,fy)], INK)
        p.stroke([(fx-8,fy+3),(fx-4,fy+5),(fx+1,fy+6)], rim[2],1.4)
    # Ribbed trailing mantle, brass clasps and hanging prisoner tags.
    p.panel([(x+1,y+34),(x+20,y+28),(32,5),(15,11),(-6,8)],cloth[0])
    for i in range(6):
        a = x-4+i*4
        b = 4+i*5+sin(phase+i*.3)*3+step*7
        tip = 5 + (i*7)%12
        p.panel([(a,y+31),(a+6,y+20),(b+5,tip+5),(b,tip),(a-2,y)],cloth[1])
        p.stroke([(a,y+25),(b-2,tip+12),(b+1,tip+2)],cloth[2], 1.3)
        if i in (1,4):
            p.stroke([(a+1,y+31),(b,tip+5)],GILT[2], .7)
            p.stud(b,tip+4,1.8)
    # Far arm and gorget.
    p.limb((x-12,y+22), (x-24+9*tuck-11*hit,y-2+22*tuck),10)
    p.plate(x-24+9*tuck-11*hit,y-2+22*tuck,11,16,shell)
    for i in range(5):
        p.plate(x-1, y+4+i*5, 24+i*2, 12,shell, 2)
    p.plate(x,y,27,8,rim,1)
    p.stud(x-7,y,3)
    for i in range(7):
        p.stud(x-14+i*4,y+21-4*sin(i*.5),1.2,rim)
    p.plate(x-3,y+24,31,11,rim,2)
    if boss:
        # The condemned carry a broken halo welded to the mantle.
        hx, hy = x, y+31
        for i in range(14):
            a = -.5+i*.22
            r = 29 if i%2 else 25
            u,v = cos(a),sin(a)
            p.stroke([(hx+u*13,hy+v*13),(hx+u*r,hy+v*r)],GILT[0],3.5)
            p.stroke([(hx+u*15,hy+v*15),(hx+u*r,hy+v*r)],GILT[2],1.3)
            p.stud(hx+u*22,hy+v*22,1.8)
    # Face beneath the hood, vented visor, horns.
    hx, hy = x-10, y+35-2*hit
    p.panel([(hx-15,hy),(hx-10,hy+11),(hx+1,hy+17),(hx+14,hy+11),
             (hx+21,hy-9),(hx+9,hy-15),(hx-9,hy-11)],cloth[0])
    p.panel([(hx-12,hy+2),(hx-9,hy+11),(hx+1,hy+16),(hx+11,hy+10),
             (hx+17,hy-10),(hx,hy+6)],cloth[2])
    p.stroke([(hx-13,hy+1),(hx-9,hy+11),(hx,hy+16),(hx+9,hy+11)],rim[3],1)
    p.plate(hx-3,hy+1,18,19,rim,-1)
    p.panel([(hx-13,hy+1),(hx+4,hy-1),(hx-1,hy-8),(hx-10,hy-10)],INK)
    p.fire(hx-9,hy-2,3.5+tuck,flue)
    p.stroke([(hx-12,hy+3),(hx-1,hy+2),(hx+6,hy+9)],rim[3],1.5)
    for i in range(4):
        p.stroke([(hx-10+i*3,hy-5),(hx-9+i*3,hy-12+i)],rim[2],1.45)
    if boss:
        # Ivory funeral mask and a broken crown.
        p.plate(hx-5,hy-7,15,14,BONE,-3)
        p.panel([(hx-12,hy-3),(hx+1,hy-4),(hx-3,hy-8),(hx-9,hy-8)], INK)
        p.fire(hx-9,hy-5,3)
        p.stroke([(hx-13,hy+1),(hx-7,hy+4),(hx+4,hy+8)],GILT[3],1.4)
        for i in range(3):
            p.stroke([(hx-9+i*3,hy-9),(hx-8+i*3,hy-14)],INK,1)
        for i in range(4):
            cx = hx-9+i*6
            p.panel([(cx-3,hy+8),(cx-1,hy+19+i%2*4),
                     (cx+4,hy+10),(cx+2,hy+7)],GILT[2])
            p.stroke([(cx-3,hy+8),(cx-1,hy+19+i%2*4)],BONE[3],1)
            p.stud(cx,hy+10,2)
        for i in range(2):
            for j in range(8):
                u = x+14+i*5+j*1.5+sin(phase)*j*.4
                v = y+23-j*6
                p.disc(u,v,2.5,GILT[2],1.6)
                p.disc(u,v,1.5,INK,1.7)
            p.plate(u,v-5,7,12,BONE)
    if flue:
        for i in range(3):
            a, b = x+i*8, y+45-i*5
            p.limb((a-4,b-22),(a+6,b),9,GILT)
            p.plate(a+6,b,13,7,IRON)
            p.fire(a+6,b+1,3,True)
        p.stud(x+8,y+18,17)
        for i in range(8):
            a = i*pi/4
            p.stud(x+8+12*cos(a),y+18+12*sin(a),1.6,IRON)
        p.disc(x+8,y+18,10,JADE[0])
        p.fire(x+8,y+18,7+tuck,True)
        p.limb((x+5,y+18),(x-22,y+7),9,JADE)
        p.plate(x-22,y+8,12,17,GILT)
        p.fire(x-25,y+8,4,True)
    else:
        # The oversized casting glove drives down toward its contact point.
        fist = (x+3-11*tuck-31*hit,y-5+46*tuck-9*hit)
        elbow = (x+23-17*hit,y+7+28*tuck)
        p.limb((x+12,y+24),elbow,13)
        p.limb(elbow,fist,16,shell)
        p.plate(*elbow,14,13,GILT)
        p.stud(*elbow,4,IRON)
        p.plate(*fist,20,21,GILT)
        for i in range(4):
            p.plate(fist[0]-9+i*4,fist[1]-6,6,9,IRON,i-2)
        p.stud(*fist,5)
        p.fire(*fist,2+2*tuck)
        p.plate(x+11,y+25,28,20,IRON,3)
        p.plate(x+12,y+29,25,15,rim,3)
        for i in range(3):
            p.stud(x+6+i*6,y+25+i,1.7,IRON)
    return p.worn()


if __name__ == "__main__":
    for who in ("scrap", "flue", "judge"):
        scale = 3 if who == "judge" else 2
        sheet = Image.new("RGBA", (8*W*scale, 3*H*scale))
        for i in range(24):
            frame = paint(who, i).resize((W*scale,H*scale), Image.Resampling.LANCZOS)
            assert frame.getbbox()[0] > 0 and frame.getbbox()[1] > 0
            sheet.paste(frame, (i%8*W*scale,i//8*H*scale))
        sheet.save(ROOT/(who+".webp"), quality=95, method=5)
