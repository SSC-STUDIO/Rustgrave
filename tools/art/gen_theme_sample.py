#!/usr/bin/env python3
"""Authored pixel modules: the iron burial yard and the slotting workshop.

All outlines and machinery are drawn here, without source artwork. Wear follows
plate joints, feet and outlets; no image-wide noise or upscaling model is used.
Run with the bundled Python (Pillow). Coordinates are native world pixels.
"""
from __future__ import annotations

import hashlib
import json
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/env/authored"
PREVIEW = ROOT / "screenshots/theme-sample"
PAL = ["#1A1412", "#3A3A3A", "#5E5A56", "#8A8680", "#C8C2B8",
       "#4A2A18", "#8B4513", "#A0522D", "#CD5C5C", "#E8B090",
       "#7A3A00", "#FF8C00", "#FFC14A", "#2A4040", "#4A6B6B", "#7FA8A0"]
V, S, I, C, P, RS, RD, RM, RL, A, TD, T, E, Q, W, F = PAL
ASSETS: dict[str, Image.Image] = {}


def canvas(w, h):
    im = Image.new("RGBA", (w, h)); return im, ImageDraw.Draw(im)


def plate(d, box, body=I, seed=0):
    x, y, r, b = box
    d.rectangle(box, fill=V)
    d.rectangle((x+1,y+1,r-1,b-1), fill=body)
    d.line((x+2,y+1,r-2,y+1), fill=C)
    d.line((x+1,y+2,x+1,b-2), fill=S)
    d.line((x+2,b-2,r-2,b-2), fill=RS)
    for px, py in [(x+3,y+3),(r-4,y+3),(x+3,b-4),(r-4,b-4)]:
        d.rectangle((px,py,px+1,py+1),fill=S);d.point((px,py),fill=C)
    # Oxide runs from fixings and collects at the lower seam.
    for j in range(max(1,(r-x)//18)):
        px=x+5+(j*19+seed*7)%max(1,r-x-9)
        d.line((px,y+4,px,y+7+(j+seed)%6), fill=RD)
        d.line((px,b-3,min(r-2,px+4),b-3), fill=RM)


def pipe(d, pts, width=7):
    d.line(pts,fill=V,width=width+2)
    d.line(pts,fill=S,width=width)
    d.line([(x-1,y-1) for x,y in pts],fill=I,width=max(1,width-3))
    for x,y in (pts[0],pts[-1]):
        d.rectangle((x-width//2-2,y-2,x+width//2+2,y+2),fill=RS)
        d.line((x-width//2-1,y-2,x+width//2+1,y-2),fill=RM)


def wheel(d, x,y,r):
    d.ellipse((x-r,y-r,x+r,y+r),fill=V)
    d.ellipse((x-r+1,y-r+1,x+r-1,y+r-1),fill=I)
    d.ellipse((x-r+3,y-r+3,x+r-3,y+r-3),fill=V)
    for a in range(0,360,60):
        u=math.radians(a);d.line((x,y,round(x+math.cos(u)*(r-2)),round(y+math.sin(u)*(r-2))),fill=RD,width=2)
    d.rectangle((x-2,y-2,x+2,y+2),fill=C);d.point((x,y),fill=V)


def grave_marker():
    im,d=canvas(32,48)
    d.polygon([(7,4),(15,0),(24,5),(26,39),(30,43),(30,47),(1,47),(1,43),(5,39)],fill=V)
    d.polygon([(8,6),(15,3),(22,7),(23,40),(8,40)],fill=I)
    d.line((9,7,15,5,21,8),fill=C)
    plate(d,(9,14,22,29),Q)
    for y,n in [(17,9),(20,7),(23,8)]:d.line((11,y,11+n,y),fill=W)
    d.line((15,7,15,12),fill=RM);d.line((12,10,18,10),fill=RM)
    plate(d,(3,41,28,47),S)
    d.line((7,35,11,36,12,39),fill=RS)
    d.rectangle((23,35,25,41),fill=RD)
    return im


def coffin_rack():
    im,d=canvas(88,64)
    for x in (6,75):
        plate(d,(x,1,x+7,63),S)
        d.line((x+3,8,x+3,54),fill=I)
    for y in (24,53):
        plate(d,(2,y,85,y+5),RS)
        for x in range(10,80,12):d.line((x,y+6,x+4,y+9),fill=S,width=2)
    for y in (4,32):
        d.polygon([(12,y+4),(19,y),(65,y),(73,y+5),(69,y+20),(17,y+20)],fill=V)
        d.polygon([(15,y+5),(20,y+2),(64,y+2),(70,y+6),(67,y+18),(19,y+18)],fill=S)
        d.line((20,y+3,63,y+3,68,y+6),fill=I)
        d.rectangle((32,y+5,49,y+12),fill=RS)
        d.line((35,y+7,45,y+7),fill=RM)
        for x in (23,59):d.rectangle((x,y+5,x+3,y+16),fill=I)
        d.line((20,y+19,66,y+19),fill=RD)
    d.line((0,63,87,63),fill=V)
    return im


def keeper():
    im,d=canvas(64,96)
    plate(d,(4,82,59,95),S)
    plate(d,(10,77,53,85),I)
    d.polygon([(19,77),(14,60),(20,34),(23,30),(22,13),(31,5),(41,12),(42,29),(47,36),(50,61),(43,77)],fill=V)
    d.polygon([(21,34),(28,29),(37,29),(44,36),(47,63),(41,77),(22,77),(17,61)],fill=S)
    d.polygon([(26,31),(31,42),(27,72),(21,75),(24,43)],fill=I)
    d.polygon([(35,33),(40,42),(42,72),(35,75)],fill=RS)
    d.polygon([(25,15),(31,9),(38,15),(37,29),(26,29)],fill=I)
    d.rectangle((27,20,37,23),fill=V);d.line((28,20,35,20),fill=RM)
    plate(d,(24,46,41,63),Q)
    d.line((28,50,37,50),fill=W);d.line((28,54,34,54),fill=W)
    d.line((16,39,15,57,24,62),fill=I,width=4)
    d.line((46,38,49,56,41,61),fill=I,width=4)
    d.line((53,32,53,80),fill=V,width=4);d.line((52,33,52,78),fill=RM)
    wheel(d,53,31,5)
    return im


def pump():
    im,d=canvas(64,56)
    pipe(d,[(5,55),(5,26),(14,26)],7)
    plate(d,(14,19,48,48),Q)
    wheel(d,30,34,12)
    pipe(d,[(47,32),(56,32),(56,6)],7)
    d.ellipse((46,0,62,16),fill=V);d.ellipse((48,2,60,14),fill=C)
    d.line((54,8,57,4),fill=RS,width=2)
    plate(d,(12,48,53,55),S)
    for x in (18,43):d.rectangle((x,43,x+4,53),fill=RS)
    d.line((12,53,52,53),fill=RD)
    return im


def press():
    im,d=canvas(128,160)
    for x in (12,101):
        plate(d,(x,22,x+13,149),Q,seed=x)
        d.rectangle((x+4,34,x+9,125),fill=V)
        d.line((x+5,36,x+5,122),fill=I)
    plate(d,(4,4,123,30),S)
    plate(d,(38,29,88,57),RS)
    d.rectangle((53,56,73,80),fill=V)
    d.rectangle((56,56,69,79),fill=I);d.line((57,57,57,78),fill=P)
    plate(d,(32,78,95,94),I)
    d.line((34,93,93,93),fill=RM)
    plate(d,(28,125,100,143),S)
    d.polygon([(43,124),(49,116),(79,116),(85,124)],fill=I)
    d.line((50,116,77,116),fill=C)
    plate(d,(1,147,126,159),S)
    for x in range(6,121,15):
        d.polygon([(x,149),(x+7,149),(x+3,154),(x-3,154)],fill=RD)
    pipe(d,[(8,45),(1,45),(1,111),(23,111)],5)
    plate(d,(91,48,124,75),RS)
    for x,col in [(97,E),(106,RD),(115,Q)]:d.rectangle((x,55,x+3,58),fill=col)
    d.rectangle((98,64,117,68),fill=V)
    d.line((100,65,113,65),fill=W)
    return im


def smelter():
    im,d=canvas(128,128)
    pipe(d,[(91,5),(91,0)],13)
    d.polygon([(15,116),(15,42),(32,16),(92,16),(112,43),(112,116)],fill=V)
    d.polygon([(18,115),(18,44),(34,20),(90,20),(109,45),(109,115)],fill=S)
    for y in (36,52,68,84,100):
        d.line((20,y,108,y),fill=V)
        for x in range(27+(y//16%2)*9,109,19):d.line((x,y-14,x,y),fill=RS)
    d.ellipse((31,47,99,111),fill=V)
    d.rectangle((31,76,99,111),fill=V)
    d.ellipse((37,54,93,106),fill=RS)
    d.rectangle((37,80,93,111),fill=RD)
    d.rectangle((43,86,87,110),fill=T)
    for x,h in [(44,9),(53,18),(65,26),(76,15),(84,11)]:
        d.polygon([(x-2,107),(x,107-h),(x+4,101),(x+5,110)],fill=E)
    for x in range(43,92,9):d.rectangle((x,76,x+3,111),fill=V)
    plate(d,(9,114,118,127),S)
    d.rectangle((54,115,74,127),fill=RS);d.line((58,117,69,117),fill=RM)
    plate(d,(36,23,90,34),I)
    for x in (44,53,62,71,80):d.line((x,26,x,31),fill=V)
    return im


def cart():
    im,d=canvas(64,48)
    for x in (14,50):wheel(d,x,40,7)
    d.polygon([(3,9),(60,9),(53,33),(12,33)],fill=V)
    d.polygon([(6,12),(57,12),(50,30),(14,30)],fill=I)
    d.line((10,15,16,27,49,27,54,15),fill=RS,width=2)
    for x,y in [(15,9),(27,6),(39,8),(48,10)]:
        d.polygon([(x-7,y+1),(x-4,y-5),(x+3,y-7),(x+7,y),(x+4,y+6)],fill=S)
        d.line((x-4,y-4,x+2,y-6,x+5,y-1),fill=RM)
    d.line((0,47,63,47),fill=V)
    return im


def tree(flip=False):
    im,d=canvas(96,128)
    d.polygon([(29,127),(41,111),(44,86),(37,66),(39,44),(33,24),(36,6),(40,0),(40,23),(47,44),(48,68),(55,87),(54,112),(65,127)],fill=V)
    d.line([(43,119),(48,99),(44,79),(44,54),(37,27)],fill=S,width=4)
    branches=[[(44,70),(25,56),(13,33),(4,27)],[(42,56),(60,40),(64,17),(72,7)],[(49,87),(72,70),(84,43),(93,38)],[(24,54),(27,33),(21,17)],[(59,42),(78,32),(88,16)]]
    for points in branches:
        d.line(points,fill=V,width=5);d.line([(x,y-1) for x,y in points],fill=S,width=2)
    d.line((43,96,45,115,36,126),fill=RD)
    d.line((49,79,51,91,48,107),fill=RS)
    for x,y in [(14,34),(65,18),(85,44),(37,10)]:d.line((x,y,x+2,y+4),fill=I)
    d.polygon([(17,127),(28,123),(34,125),(41,120),(49,126),(66,122),(78,127)],fill=V)
    return im.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if flip else im


def arch():
    im,d=canvas(80,96)
    d.polygon([(0,95),(0,21),(19,0),(60,0),(79,21),(79,95),(62,95),(62,28),(53,17),(26,17),(17,28),(17,95)],fill=V)
    for x in (2,64):plate(d,(x,23,x+13,95),S)
    plate(d,(18,1,60,15),I)
    d.polygon([(2,21),(20,2),(25,15),(16,28)],fill=RS)
    d.polygon([(60,2),(77,21),(63,29),(54,15)],fill=RS)
    for y in range(36,90,16):
        d.line((4,y,13,y),fill=RM);d.line((66,y,75,y),fill=RD)
    pipe(d,[(9,88),(9,35),(24,11)],3)
    d.rectangle((34,5,44,11),fill=V);d.line((36,7,42,7),fill=W)
    return im


def small(name):
    im,d=canvas(64,48)
    if name=="bone_slag":
        for x,y in [(7,39),(25,42),(43,39),(55,42)]:
            d.line((x-5,y+3,x+4,y-2),fill=V,width=5);d.line((x-5,y+2,x+4,y-3),fill=C,width=2)
        d.ellipse((23,28,39,43),fill=V);d.ellipse((25,29,37,41),fill=I)
        d.rectangle((27,33,29,36),fill=V);d.rectangle((33,33,35,36),fill=V)
    elif name=="rubble":
        for x,y,w in [(2,42,20),(19,34,25),(40,39,21)]:
            d.polygon([(x,y+4),(x+2,y-4),(x+w//2,y-9),(x+w-1,y-1),(x+w,y+5)],fill=V)
            d.polygon([(x+2,y+2),(x+4,y-3),(x+w//2,y-7),(x+w-3,y-1)],fill=S)
            d.line((x+4,y-3,x+w//2,y-7,x+w-4,y-2),fill=I)
    elif name=="fence":
        for x in range(4,64,12):
            d.rectangle((x,5,x+3,47),fill=V);d.line((x+1,7,x+1,46),fill=I)
            d.polygon([(x-1,7),(x+2,0),(x+5,7)],fill=RS)
        for y in (16,34):d.line((0,y,63,y),fill=S,width=4);d.line((0,y-1,63,y-1),fill=RD)
    elif name=="pipe_run":
        pipe(d,[(0,39),(56,39),(56,6)],7)
        wheel(d,43,26,8);d.line((43,26,43,39),fill=I,width=3)
    elif name=="warning_plate":
        plate(d,(7,4,57,32),S)
        d.polygon([(20,26),(31,9),(43,26)],fill=RD)
        d.line((31,15,31,21),fill=E,width=2);d.point((31,24),fill=E)
        d.rectangle((29,33,34,47),fill=V);d.line((30,33,30,46),fill=I)
    elif name=="control_stand":
        plate(d,(7,3,57,31),Q);plate(d,(24,31,39,47),S)
        plate(d,(12,7,32,22),V)
        for x,y in [(15,16),(18,13),(21,15),(25,11),(28,15)]:d.point((x,y),fill=W)
        for y in (10,18):
            for x in (40,48):d.rectangle((x,y,x+2,y+2),fill=RM if y==18 else E)
    elif name=="beam":
        plate(d,(0,4,63,18),S);d.rectangle((3,8,60,13),fill=V)
        for x in range(4,59,16):d.line((x,14,x+12,8),fill=RD,width=2)
        d.rectangle((0,44,63,47),fill=V)
    elif name=="metal_panel":
        plate(d,(0,0,63,47),Q)
        for x in range(9,60,10):d.line((x,4,x,43),fill=S)
    elif name=="chain":
        for y in range(0,47,7):d.ellipse((29,y,35,y+9),outline=I,width=2)
    elif name=="bush_ash":
        for x in range(3,62,7):
            d.line((x,47,x-2,36-(x*3)%13,x+3,30-(x*7)%11),fill=V,width=2)
            d.line((x-1,42,x+4,38),fill=RS)
    return im


def iron_tile(name):
    if 'slab' in name:
        im,d=canvas(48,48)
        d.rectangle((0,0,47,47),fill=V)
        for x in range(0,48,16):
            plate(d,(x,0,x+15,15),I,seed=x+ord(name[-1]))
            d.line((x+3,4,x+11,4),fill=P)
            d.line((x+4,9,x+10,9),fill=S)
        for x in (0,24):plate(d,(x,16,x+23,31),S,seed=x)
        d.line((0,33,47,33),fill=RS)
        for x in range(2,48,16):d.line((x,35,x+9,43),fill=S,width=2)
    elif 'float' in name:
        im,d=canvas(16,14)
        plate(d,(0,0,15,12),I)
        d.rectangle((3,5,12,9),fill=V)
        d.line((3,9,11,5),fill=RD)
        d.line((0,13,15,13),fill=V)
    else:
        im,d=canvas(16,16)
        plate(d,(0,0,15,15),S if name.endswith('_b') else Q)
        d.line((4,6,11,6),fill=V)
        d.line((4,8,11,8),fill=V)
        d.line((4,10,11,10),fill=V)
    return im


def backdrop(kind, layer):
    im,d=canvas(640,360)
    if layer=="sky":
        d.rectangle((0,0,639,359),fill=V)
        for y in range(120,360):
            if (y%4==0 and y>160) or y>290:d.line((0,y,639,y),fill=Q)
        if kind=="graveyard":
            # A cold, partly occluded moon, not a second warm gameplay light.
            d.ellipse((421,34,459,72),fill=W);d.ellipse((413,29,449,64),fill=Q)
            for x,y in [(39,43),(120,81),(281,34),(376,98),(560,72)]:d.point((x,y),fill=I)
            for x,y in [(60,87),(250,116),(470,96)]:
                d.polygon([(x-50,y),(x-19,y-5),(x+18,y-2),(x+72,y+4),(x-32,y+6)],fill=Q)
        else:
            # Fully enclosed sawtooth-roof works. Windows sit in masonry;
            # there is no exterior sky, moon, horizon or open factory facade.
            d.rectangle((0,0,639,359),fill=V)
            for y in range(36,360,24):
                d.line((0,y,639,y),fill=RS)
                for x in range((-12 if y%48 else 12),640,48):d.line((x,y,x,y+23),fill=S)
            for x in range(24,640,128):
                d.rectangle((x-3,34,x+79,99),fill=S)
                d.rectangle((x,37,x+76,95),fill=Q)
                for dx in (0,25,50,75):d.line((x+dx,37,x+dx,95),fill=I,width=2)
                d.line((x,65,x+76,65),fill=I,width=2)
                for dx in (4,29,54):d.line((x+dx,39,x+dx+15,39),fill=W)
                d.rectangle((x-6,96,x+82,100),fill=V)
        return im
    if layer=="far" and kind=="factory":
        # Interior machine galleries: pressure tanks, a maintenance catwalk,
        # boiler flues, drive wheels and ducts run into the building fabric.
        for k,x in enumerate(range(-40,680,136)):
            d.rectangle((x+5,144,x+83,293),fill=V)
            d.ellipse((x+5,126,x+83,160),fill=Q)
            d.rectangle((x+5,143,x+83,285),fill=Q)
            d.ellipse((x+5,268,x+83,300),fill=Q)
            for y in (157,209,267):
                d.rectangle((x+3,y,x+85,y+4),fill=S)
                d.line((x+5,y,x+83,y),fill=I)
            pipe(d,[(x+43,128),(x+43,112),(x+110,112),(x+110,255)],5)
            for y in range(166,261,15):
                d.line((x+98,y,x+111,y),fill=S)
            d.line((x+98,153,x+98,272),fill=S,width=2)
            d.line((x+111,153,x+111,272),fill=S,width=2)
        d.rectangle((0,184,639,190),fill=V)
        d.line((0,184,639,184),fill=I)
        for x in range(0,640,16):d.line((x,187,x+8,187),fill=S)
        return im
    if layer=="far":
        for k,x in enumerate(range(-36,670,88)):
            h=72+(k*37)%110;y=294-h
            d.rectangle((x,y,x+62,320),fill=Q)
            d.polygon([(x-6,y),(x+22,y-20),(x+69,y),(x+69,y+5),(x-6,y+5)],fill=Q)
            for sx in (x+12,x+41):
                d.rectangle((sx,y-38,sx+9,y),fill=Q)
                d.line((sx-2,y-38,sx+11,y-38),fill=S)
            for wx in range(x+9,x+59,14):
                for wy in range(y+17,289,19):
                    d.rectangle((wx,wy,wx+4,wy+7),fill=V)
                    if (wx+wy+k)%9==0:d.point((wx+1,wy+5),fill=RD)
        return im
    # Midground serves the actual site: tomb bays on drain foundations or
    # factory trusses, suspended transport and a continuous pressure main.
    if kind=="graveyard":
        for j,x in enumerate(range(-30,660,108)):
            d.rectangle((x,236,x+86,321),fill=V)
            d.line((x,237,x+86,237),fill=S)
            for yy in (248,278):
                for xx in (x+7,x+47):
                    d.rectangle((xx,yy,xx+32,yy+22),fill=Q)
                    d.line((xx+3,yy+5,xx+27,yy+5),fill=S)
                    d.rectangle((xx+11,yy+10,xx+21,yy+13),fill=I)
            d.line((x+4,320,x+82,320),fill=RS)
        pipe(d,[(0,333),(639,333)],7)
    else:
        for x in range(-30,690,160):
            d.rectangle((x,25,x+9,325),fill=V)
            d.line((x+1,27,x+1,323),fill=I)
            d.line((x+10,45,x+155,103),fill=V,width=6)
            d.line((x+12,44,x+156,101),fill=S,width=2)
            d.line((x+10,153,x+155,45),fill=V,width=6)
        plate(d,(0,73,639,90),S)
        for x in range(32,640,128):
            d.line((x,90,x,157),fill=V,width=3)
            wheel(d,x,159,7)
            d.polygon([(x-12,168),(x-8,188),(x+12,188),(x+16,168)],fill=S)
        pipe(d,[(0,211),(639,211)],9)
        for x in (80,360,560):
            pipe(d,[(x,211),(x,279)],7)
            wheel(d,x,234,9)
            d.rectangle((x-29,278,x+31,321),fill=V)
            d.line((x-26,280,x+28,280),fill=S)
    return im


def export(name,im):
    ASSETS[name]=im
    for scale,folder in [(1,OUT),(4,ROOT/'assets/qhd/env/authored'),(6,ROOT/'assets/uhd/env/authored')]:
        folder.mkdir(parents=True,exist_ok=True)
        target=im if scale==1 else im.resize((im.width*scale,im.height*scale),Image.Resampling.NEAREST)
        target.save(folder/f'{name}.png',optimize=True)


def main():
    PREVIEW.mkdir(parents=True,exist_ok=True)
    for name,fn in {'grave_marker':grave_marker,'coffin_rack':coffin_rack,'keeper_reliquary':keeper,
                    'drain_pump':pump,'press_machine':press,'smelter':smelter,'ore_cart':cart,
                    'tree_dead_a':tree,'tree_dead_b':lambda:tree(True),'iron_arch':arch}.items():export(name,fn())
    for name in ['bone_slag','rubble','fence','pipe_run','warning_plate','control_stand','beam','metal_panel','chain','bush_ash']:export(name,small(name))
    for name in ['iron_slab_a','iron_slab_b','iron_slab_c','iron_fill','iron_fill_b',
                 'iron_float_left','iron_float_right','iron_float_mid_a','iron_float_mid_b','iron_float_mid_c','iron_float_mid_d']:
        export(name,iron_tile(name))
    for kind in ['graveyard','factory']:
        for layer in ['sky','far','mid']:export(f'{kind}_{layer}',backdrop(kind,layer))
    # Native scene compositions demonstrate intended functions and hierarchy.
    for kind in ['graveyard','factory']:
        view=ASSETS[f'{kind}_sky'].copy()
        for layer in ['far','mid']:view.alpha_composite(ASSETS[f'{kind}_{layer}'])
        d=ImageDraw.Draw(view)
        d.rectangle((0,320,639,359),fill=V);d.line((0,320,639,320),fill=I,width=2)
        for x in range(0,640,16):d.line((x,323,x+12,323),fill=S)
        row=[('grave_marker',112),('coffin_rack',192),('keeper_reliquary',360),('drain_pump',470),('tree_dead_a',570)] if kind=='graveyard' else [('ore_cart',80),('press_machine',232),('control_stand',346),('smelter',492),('drain_pump',599)]
        for name,x in row:
            a=ASSETS[name];view.alpha_composite(a,(x-a.width//2,320-a.height))
        view.resize((1280,720),Image.Resampling.NEAREST).save(PREVIEW/f'{kind}_composition.png')
    sheet=Image.new('RGB',(960,680),'#18191c');d=ImageDraw.Draw(sheet)
    names=[n for n in ASSETS if not n.endswith(('_sky','_far','_mid'))]
    for i,name in enumerate(names):
        x=(i%5)*192;y=(i//5)*170;im=ASSETS[name]
        s=min(2,160//im.width,140//im.height) or 1
        a=im.resize((im.width*s,im.height*s),Image.Resampling.NEAREST)
        sheet.paste(a,(x+(184-a.width)//2,y+145-a.height),a)
        d.text((x+6,y+149),name,fill='#bcbcb5')
    sheet.save(PREVIEW/'authored_modules.png')
    manifest={name:{'source':f'assets/env/authored/{name}.png','size':list(im.size),
              'sha256':hashlib.sha256(im.tobytes()).hexdigest(),'author':'Rustgrave local pixel authoring',
              'generator':'tools/art/gen_theme_sample.py','companions':[4,6]}
              for name,im in ASSETS.items()}
    (OUT/'manifest.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2)+'\n')
    print(f'Authored {len(ASSETS)} modules/layers, 1x/4x/6x; previews: {PREVIEW}')


if __name__=='__main__':main()
