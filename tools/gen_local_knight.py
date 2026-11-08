#!/usr/bin/env python3
"""Hand-authored Ember Knight pixels and key poses, all artwork local/original.

120x80 transparent canvases; ground contact is row 78 plus a one-pixel ink edge
at 79. The body axis is x=60. Twelve joint landmarks and three cape panels are
posed for each action, rather than rotating a standing sprite. Attack contact
poses occupy the 45%-of-last-frame position used by Player.attack_frame_index.
No source image, interpolation filter, random texture or network input is used.
Run with Python + Pillow; --publish also replaces the canonical gameplay frames.
"""
from __future__ import annotations

import argparse
import json
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
W, H, CX, GROUND = 120, 80, 60, 78
# Exactly the project's sixteen opaque palette colours, plus transparent canvas.
INK, SHADOW, IRON, STEEL, PALE, RUST_DARK, RUST, RUST_MID, RUST_LIGHT, ASH, SOOT, FIRE, EMBER, TEAL_DARK, TEAL, FOG = [
    tuple(bytes.fromhex(h)) + (255,) for h in (
        '1A1412', '3A3A3A', '5E5A56', '8A8680', 'C8C2B8', '4A2A18',
        '8B4513', 'A0522D', 'CD5C5C', 'E8B090', '7A3A00', 'FF8C00',
        'FFC14A', '2A4040', '4A6B6B', '7FA8A0')]
ACTIONS = {'idle': 20, 'run': 20, 'jump': 6, 'fall': 6, 'dash': 4,
           'hurt': 2, 'death': 20, 'turn': 6, 'attack1': 8, 'attack2': 12,
           'attack_combo': 20}
FPS = {'idle': 10, 'run': 20, 'jump': 10, 'fall': 10, 'dash': 14,
       'hurt': 10, 'death': 14, 'turn': 14, 'attack1': 14, 'attack2': 14,
       'attack_combo': 14}
OUT = ROOT / 'assets/characters/player_ember_local'
PREVIEW = ROOT / 'screenshots/asset-gap'


def xy(p):
    return (round(p[0]), round(p[1]))


def poly(d, points, color):
    d.polygon([xy(p) for p in points], fill=color)


def line(d, points, color, width=1):
    d.line([xy(p) for p in points], fill=color, width=width)


def mix(a, b, t):
    return a + (b - a) * t


def between(a, b, t):
    return (mix(a[0], b[0], t), mix(a[1], b[1], t))


def outline(im):
    """Cardinal one-pixel hard ink; never turn every lit edge into orange noise."""
    mask = im.getchannel('A')
    border = Image.new('L', im.size)
    from PIL import ImageChops
    for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
        shifted = Image.new('L', im.size)
        shifted.paste(mask, (dx, dy))
        border = ImageChops.lighter(border, shifted)
    result = Image.new('RGBA', im.size)
    result.paste(INK, mask=border)
    result.alpha_composite(im)
    return result


# Manually blocked locomotion: each tuple is knee/back ankle/front knee/front
# ankle relative to the pelvis. There is always a planted support foot.
RUN_KEYS = [
    ((-5, 8), (-10, 16), (6, 8), (10, 18)),
    ((-7, 6), (-7, 12), (4, 10), (5, 18)),
    ((-5, 4), (-1, 10), (1, 10), (0, 18)),
    ((0, 5), (6, 12), (-3, 9), (-5, 18)),
    ((6, 8), (10, 18), (-5, 8), (-10, 16)),
    ((4, 10), (5, 18), (-7, 6), (-7, 12)),
    ((1, 10), (0, 18), (-5, 4), (-1, 10)),
    ((-3, 9), (-5, 18), (0, 5), (6, 12)),
]


def pose(action, frame, count):
    t = frame / max(1, count - 1)
    cyc = frame / count * math.tau
    p = dict(hip=(60, 60), shoulder=(61, 45), head=(62, 37),
             rear_knee=(55, 68), rear_foot=(54, 78),
             front_knee=(64, 68), front_foot=(67, 78),
             hand=(67, 56), rear_hand=(56, 58), sword=-0.69,
             cape=math.sin(cyc), cape_flow=0.0, head_tilt=0, dead=0.0,
             active=False, face_width=1.0)
    if action == 'idle':
        breath = -1 if 4 <= frame % 10 <= 7 else 0
        for key in ('shoulder', 'head', 'hand', 'rear_hand'):
            p[key] = (p[key][0], p[key][1] + breath)
        p['sword'] += .025 if breath else 0
    elif action == 'run':
        k = frame / count * len(RUN_KEYS)
        a, b, f = int(k) % 8, (int(k) + 1) % 8, k % 1
        joints = [between(x, y, f) for x, y in zip(RUN_KEYS[a], RUN_KEYS[b])]
        # Feet are authored in ground coordinates so breathing never lifts both.
        for key, q in zip(('rear_knee', 'rear_foot', 'front_knee', 'front_foot'), joints):
            p[key] = (60 + q[0], 60 + q[1])
        bob = -1 if a in (1, 2, 5, 6) else 0
        p.update(shoulder=(64, 44 + bob), head=(66, 36 + bob),
                 hand=(68, 54 + bob), rear_hand=(58 - math.sin(cyc)*2, 56),
                 sword=-.61 + math.sin(cyc)*.035, cape_flow=7)
    elif action in ('jump', 'fall'):
        lift = math.sin(t * math.pi) * 2
        if action == 'jump':
            p.update(hip=(60, 61), shoulder=(62, 46), head=(63, 38),
                     rear_knee=(53, 68), rear_foot=(49, 71),
                     front_knee=(66, 69), front_foot=(68, 76),
                     hand=(68, 54), sword=-.98, cape_flow=5+lift)
        else:
            p.update(shoulder=(59, 44), head=(60, 36), rear_knee=(54, 68),
                     rear_foot=(56, 76), front_knee=(66, 68), front_foot=(69, 78),
                     hand=(66, 53), sword=-.91, cape_flow=2)
    elif action == 'dash':
        p.update(hip=(60, 64), shoulder=(70, 51), head=(75, 44),
                 rear_knee=(51, 70), rear_foot=(43, 77), front_knee=(69, 69),
                 front_foot=(74, 78), hand=(74, 57), rear_hand=(63, 60),
                 sword=-.24, cape_flow=13)
    elif action == 'hurt':
        p.update(shoulder=(56+frame, 46), head=(55+frame, 38),
                 hand=(63, 55), rear_hand=(50, 54), sword=-1.16,
                 rear_foot=(51, 78), front_foot=(68, 78), cape_flow=-3)
    elif action == 'turn':
        p['face_width'] = [.9, .7, .55, .55, .7, .9][frame]
        p['head'] = (60 if 1 <= frame <= 4 else 62, 37)
        p['hand'] = (65, 56)
        p['sword'] = -.88
    elif action == 'death':
        p['dead'] = t
        p['cape_flow'] = -3 + t * 5
        if t <= .35:
            k = t/.35
            p.update(hip=between((60,60),(62,68),k),
                     shoulder=between((61,45),(62,53),k),
                     head=between((62,37),(63,45),k),
                     rear_knee=between((55,68),(54,76),k),rear_foot=(50,78),
                     front_knee=between((64,68),(69,75),k),front_foot=(72,78),
                     hand=between((67,56),(70,66),k),sword=mix(-.69,-.1,k))
        else:
            k = min(1,(t-.35)/.5)
            p.update(hip=between((62,68),(60,75),k),
                     shoulder=between((62,53),(72,73),k),
                     head=between((63,45),(82,69),k),
                     rear_knee=between((54,76),(51,75),k),rear_foot=(44,78),
                     front_knee=between((69,75),(56,77),k),front_foot=(48,78),
                     hand=between((70,66),(78,76),k),rear_hand=between((55,59),(68,77),k),
                     sword=mix(-.1,-.03,k),head_tilt=round(70*k))
    elif action.startswith('attack'):
        strike = round((count-1)*.45)
        # The engine pins only frames 0/1 during wind-up and this exact contact
        # frame during active. Intermediate drawings still form smooth previews.
        if frame < strike:
            k=frame/max(1,strike-1)
            p.update(hand=(63,49-4*k),rear_hand=(59,52-3*k),
                     shoulder=(59,45),head=(59,37),sword=mix(-1.45,-1.98,k),
                     front_foot=(68,78),rear_foot=(52,78),cape_flow=-2)
        elif frame == strike:
            p.update(shoulder=(65,46),head=(66,38),hand=(72,56),rear_hand=(65,58),
                     sword=-.02 if action!='attack2' else -.11,
                     hip=(61,61),rear_knee=(55,69),rear_foot=(51,78),
                     front_knee=(69,70),front_foot=(74,78),cape_flow=10,active=True)
        else:
            k=(frame-strike)/(count-strike-1)
            p.update(shoulder=between((66,47),(61,45),k),
                     head=between((67,39),(62,37),k),
                     hand=between((74,59),(67,56),k),rear_hand=between((66,60),(56,58),k),
                     sword=mix(.29,-.69,k*k),rear_foot=(52+2*k,78),
                     front_foot=(73-6*k,78),cape_flow=10*(1-k))
        if action == 'attack2':
            # Low backhand: crouched hips, guarded brow and a rising edge at
            # contact distinguish it from the first shoulder-driven cleave.
            p['hip']=(p['hip'][0],p['hip'][1]+2)
            p['shoulder']=(p['shoulder'][0]+1,p['shoulder'][1]+3)
            p['head']=(p['head'][0]+2,p['head'][1]+3)
            p['hand']=(p['hand'][0],p['hand'][1]+4)
            if frame == strike:p['sword']=-.26
            p['cape']=-p['cape']
        if action == 'attack_combo':
            if frame < strike:
                p['hand']=(60,44)
                p['sword']=-2.1+(frame/max(1,strike-1))*.15
                p['head']=(58,38)
            elif frame == strike:
                p.update(hip=(62,64),shoulder=(70,49),head=(73,42),
                         hand=(76,58),sword=.19,front_knee=(72,72),
                         front_foot=(79,78),rear_foot=(49,78))
            elif frame < strike+4:
                # Heavy finisher sinks into the forward leg before recovery.
                k=(frame-strike)/4
                p['hip']=(62,64-2*k)
                p['shoulder']=(69,49-2*k)
                p['head']=(71,42-2*k)
                p['hand']=(76-2*k,61)
                p['sword']=.26-.1*k
            p['cape_flow']+=2
    return p


def plate_limb(d, start, joint, end, front=True, boot=False):
    """Jointed greave or vambrace with narrow black articulation gaps."""
    hi, mid = (STEEL,IRON) if front else (IRON,SHADOW)
    line(d,[start,joint,end],INK,6)
    line(d,[start,joint],mid,4)
    line(d,[(start[0]-1,start[1]),(joint[0]-1,joint[1]-1)],hi,1)
    line(d,[joint,end],mid,4)
    line(d,[(joint[0]+1,joint[1]+1),(end[0]+1,end[1]-1)],hi,1)
    jx,jy=xy(joint)
    poly(d,[(jx-3,jy-2),(jx+1,jy-3),(jx+3,jy),(jx+1,jy+2),(jx-2,jy+1)],mid)
    d.point((jx+1,jy-2),fill=PALE if front else STEEL)
    if boot:
        x,y=xy(end)
        poly(d,[(x-2,y-4),(x+1,y-4),(x+2,y-1),(x+4,y),(x-3,y)],INK)
        line(d,[(x-1,y-3),(x+1,y-2),(x+1,y-1),(x+3,y-1)],IRON if front else SHADOW)
        d.point((x-1,y-2),fill=RUST)
    else:
        x,y=xy(end)
        poly(d,[(x-2,y-2),(x+2,y-2),(x+3,y+1),(x,y+2),(x-2,y+1)],mid)
        d.point((x+1,y-1),fill=PALE if front else RUST_MID)


def cape(d,p):
    sx,sy=p['shoulder']; hx,hy=p['hip']; f=p['cape_flow']; wave=p['cape']
    # Three unequal strips with staggered folds and notched, independently
    # trailing hems: a real silhouette rather than a solid triangular block.
    top=(sx-4,sy-2)
    knee=(hx-11-f*.55,hy+3+wave)
    tip=(hx-15-f, min(76,hy+15)+wave)
    poly(d,[top,(sx+1,sy+2),(hx-5-f*.35,hy+5),
            (tip[0]+7,tip[1]-3),(tip[0]+5,tip[1]),(tip[0]+1,tip[1]-3),
            (tip[0]-2,tip[1]-1),(tip[0]-2,tip[1]-7),knee],INK)
    poly(d,[(sx-4,sy),(sx-1,sy+2),(hx-8-f*.5,hy+5),
            (tip[0]+2,tip[1]-4),(tip[0],tip[1]-3),
            (tip[0]-1,tip[1]-8),(knee[0]+1,knee[1])],RUST_DARK)
    poly(d,[(sx-2,sy+1),(sx+1,sy+2),(hx-5-f*.35,hy+5),
            (tip[0]+6,tip[1]-4),(tip[0]+5,tip[1]-1),
            (tip[0]+2,tip[1]-5),(hx-10-f*.5,hy+2)],RUST_DARK)
    line(d,[(sx-4,sy+3),(knee[0],knee[1]),(tip[0],tip[1]-5)],SHADOW)
    # Three separately articulated rusty lining strips emerge from the folds.
    for n,off in enumerate((0,3,6)):
        root=(sx-3+n,sy+5+n)
        bend=(hx-10-f*.5+off*.45,hy+2+n)
        hem=(tip[0]+off,tip[1]-3+(n%2))
        poly(d,[root,(bend[0]+1,bend[1]),(hem[0]+1,hem[1]),
                (hem[0]-1,hem[1]-2),(bend[0]-1,bend[1]-1)],RUST if n!=1 else RUST_MID)
    line(d,[(sx-2,sy+4),(hx-8-f*.45,hy+3),(tip[0]+4,tip[1]-5)],RUST)
    for dx,dy in ((0,-6),(2,-3),(5,-4)):
        d.point(xy((tip[0]+dx,tip[1]+dy)),fill=RUST_LIGHT)


def torso(d,p):
    hx,hy=p['hip']; sx,sy=p['shoulder']
    # Chest follows the body axis even while kneeling or collapsing.
    vx,vy=hx-sx,hy-sy
    length=max(1,math.hypot(vx,vy)); px,py=-vy/length,vx/length
    def q(t,w):return (sx+vx*t+px*w,sy+vy*t+py*w)
    poly(d,[q(0,-5),q(0,5),q(.7,6),q(1,4),q(1,-4),q(.7,-6)],INK)
    poly(d,[q(.08,-4),q(.08,4),q(.65,4),q(.86,3),q(.86,-4)],SHADOW)
    poly(d,[q(.1,-3),q(.1,1),q(.7,2),q(.82,-3)],IRON)
    line(d,[q(.15,-3),q(.5,-3),q(.72,-2)],STEEL)
    line(d,[q(.08,2),q(.55,3)],RUST_DARK)
    line(d,[q(.7,-4),q(.72,4)],INK)
    line(d,[q(.78,-4),q(.8,4)],IRON)
    # Small mechanical furnace aperture, not a huge flat orange stomach.
    core=q(.38,-.8); x,y=xy(core)
    d.rectangle((x-2,y-2,x+2,y+2),fill=INK)
    d.rectangle((x-1,y-1,x+1,y+1),fill=RUST)
    d.point((x,y),fill=EMBER if p['dead']<.9 else RUST_DARK)
    d.point((x,y+1),fill=FIRE if p['dead']<.75 else RUST_DARK)
    # Staggered tassets hang from an articulated waist, with visible rivets.
    for i in range(3):
        w=(i-1)*3
        poly(d,[q(.86,w-1),q(.86,w+1),q(1.18,w+2),q(1.18,w-1)],SHADOW)
        line(d,[q(.9,w-1),q(1.11,w-1)],IRON if i!=2 else RUST_DARK)
    line(d,[q(.85,-5),q(.86,5)],RUST_DARK,2)
    bx,by=xy(q(.85,-1));d.rectangle((bx,by-1,bx+2,by+1),fill=RUST_MID)
    d.point((bx+1,by),fill=PALE)


def helmet(im,p):
    # Twelve-pixel helm: pointed closed faceplate, brow ridge, breathing grille.
    head=Image.new('RGBA',(20,22));d=ImageDraw.Draw(head)
    poly(d,[(5,5),(7,3),(13,3),(15,6),(15,12),(12,16),(6,15),(4,11)],INK)
    poly(d,[(6,5),(8,4),(12,4),(14,7),(13,10),(14,12),(11,15),(7,14),(5,10)],SHADOW)
    poly(d,[(6,5),(8,4),(11,4),(12,6),(9,8),(6,9)],IRON)
    line(d,[(7,5),(10,5),(12,7)],STEEL)
    poly(d,[(10,8),(14,7),(15,10),(13,12),(13,14),(10,15)],IRON)
    line(d,[(11,8),(14,8)],INK)
    d.point((13,9),fill=EMBER if p['dead']<.9 else RUST_DARK)
    line(d,[(13,11),(13,13)],SHADOW)
    d.point((11,13),fill=PALE)
    d.point((8,12),fill=RUST)
    line(d,[(6,13),(7,14),(9,14)],STEEL)
    # Broken crest riveted to the brow, swept back instead of an upright spike.
    poly(d,[(6,4),(6,2),(3,1),(1,2),(4,3),(4,5)],RUST_DARK)
    line(d,[(2,1),(5,2),(7,3)],RUST_MID)
    d.point((6,2),fill=RUST_LIGHT)
    if p['face_width']<1:
        width=round(20*p['face_width']);head=head.resize((width,22),Image.Resampling.NEAREST)
    if p['head_tilt']:
        head=head.rotate(-p['head_tilt'],resample=Image.Resampling.NEAREST,expand=True)
    # Crop the rotated transparent padding before centring the helm; this keeps
    # the death face above ground rather than clipping its lower half.
    head=head.crop(head.getbbox())
    x,y=p['head'];im.alpha_composite(head,(round(x-head.width/2),round(y-head.height/2)))


def sword(d,p):
    gx,gy=p['hand'];a=p['sword'];ux,uy=math.cos(a),math.sin(a);nx,ny=-uy,ux
    def q(dist,side=0):return (gx+dist*ux+side*nx,gy+dist*uy+side*ny)
    # Hammered, hollow-backed industrial cleaver with an actual broad blade.
    poly(d,[q(3,-3),q(30,-3),q(36,-1),q(36,1),q(30,4),q(4,4)],INK)
    poly(d,[q(5,-2),q(29,-2),q(34,0),q(29,3),q(5,3)],SHADOW)
    poly(d,[q(6,-2),q(28,-2),q(32,-.5),q(27,0),q(6,0)],IRON)
    line(d,[q(6,-2),q(28,-2),q(32,-.5)],STEEL)
    poly(d,[q(6,1),q(29,1),q(32,0),q(28,2),q(6,2)],RUST_DARK)
    line(d,[q(8,2),q(28,2)],RUST_MID)
    for k in (12,18,24):
        poly(d,[q(k,3),q(k+2,5),q(k+4,3)],IRON)
        d.point(xy(q(k+2,4)),fill=STEEL)
    for k in (9,21,28):d.point(xy(q(k,-1)),fill=PALE)
    # Short glowing furnace seam is local to the hilt, preserving steel mass.
    line(d,[q(6,0),q(12,0)],FIRE if p['dead']<.8 else RUST_DARK)
    line(d,[q(1,-5),q(1,6)],INK,3)
    line(d,[q(1,-4),q(1,5)],RUST,1)
    line(d,[q(-6,0),q(1,0)],INK,4)
    line(d,[q(-5,0),q(0,0)],RUST_DARK,2)
    for k in (-4,-2):d.point(xy(q(k,0)),fill=RUST_MID)
    d.point(xy(q(-7,0)),fill=IRON)


def draw(action,frame,count):
    im=Image.new('RGBA',(W,H));d=ImageDraw.Draw(im);p=pose(action,frame,count)
    cape(d,p)
    hx,hy=p['hip'];sx,sy=p['shoulder']
    plate_limb(d,(hx-3,hy),(p['rear_knee']),p['rear_foot'],front=False,boot=True)
    plate_limb(d,(hx+2,hy),p['front_knee'],p['front_foot'],boot=True)
    # Far arm and sword are behind the breastplate during overhead wind-up.
    plate_limb(d,(sx-4,sy+1),(sx-7,sy+8),p['rear_hand'],front=False)
    behind=action.startswith('attack') and frame < round((count-1)*.45)
    if behind:sword(d,p)
    torso(d,p)
    # Pauldrons have curved step edges and a visible overlap with the arms.
    for side in (-1,1):
        x,y=sx+side*6,sy
        poly(d,[(x-3,y),(x-2,y-3),(x+2,y-3),(x+4,y),(x+3,y+4),(x-2,y+4)],INK)
        poly(d,[(x-2,y),(x-1,y-2),(x+2,y-2),(x+3,y),(x+2,y+2),(x-2,y+2)],IRON if side==1 else SHADOW)
        line(d,[(x-1,y-2),(x+1,y-2),(x+3,y)],STEEL if side==1 else IRON)
        d.point(xy((x-1,y+1)),fill=RUST)
    shoulder=(sx+6,sy+2)
    elbow=between(shoulder,p['hand'],.55)
    elbow=(elbow[0]+2,elbow[1]+1)
    plate_limb(d,shoulder,elbow,p['hand'])
    helmet(im,p);d=ImageDraw.Draw(im)
    if not behind:sword(d,p)
    # The visible gauntlet overlaps the hilt, so the weapon is visibly held.
    x,y=xy((p['hand'][0]-2*math.cos(p['sword']),p['hand'][1]-2*math.sin(p['sword'])))
    d.rectangle((x-1,y-1,x+1,y+1),fill=IRON)
    d.point((x,y-1),fill=PALE)
    return outline(im)


def save_set(folder,rows):
    for action,frames in rows.items():
        for root,factor in ((ROOT/'assets',1),(ROOT/'assets/qhd',4),(ROOT/'assets/uhd',6)):
            dest=root/'characters'/folder/action;dest.mkdir(parents=True,exist_ok=True)
            for old in dest.glob('*.png'):old.unlink()
            for i,im in enumerate(frames):
                image=im if factor==1 else im.resize((W*factor,H*factor),Image.Resampling.NEAREST)
                image.save(dest/f'{action}_{i}.png',optimize=False)


def previews(rows):
    PREVIEW.mkdir(parents=True,exist_ok=True)
    font=ImageFont.load_default()
    # Eight representative poses per row, at a legible 3x rather than a 20-column
    # microscopic sheet. The source canvases and contact baseline stay visible.
    sc=3;cw,ch=W*sc,H*sc+22
    sheet=Image.new('RGB',(cw*8,ch*len(rows)),(26,20,18));d=ImageDraw.Draw(sheet)
    for r,(name,frames) in enumerate(rows.items()):
        for c in range(8):
            idx=round(c*(len(frames)-1)/7);tile=frames[idx].resize((W*sc,H*sc),Image.Resampling.NEAREST)
            x,y=c*cw,r*ch
            d.line((x,y+H*sc-1,x+cw,y+H*sc-1),fill=(74,107,107))
            sheet.paste(tile,(x,y),tile)
            d.text((x+8,y+H*sc+4),f'{name} {idx+1}/{len(frames)}',font=font,fill=(200,194,184))
    sheet.save(PREVIEW/'local_knight_preview.png')
    # Tight comparison gives pixels enough room in chat image previews.
    gallery=Image.new('RGB',(8*270,410),(26,20,18));gd=ImageDraw.Draw(gallery)
    pick=[('idle',0),('run',2),('run',12),('attack1',0),('attack1',3),('attack2',5),('attack_combo',9),('death',19)]
    for c,(name,idx) in enumerate(pick):
        crop=rows[name][idx].crop((30,17,115,80)).resize((255,189),Image.Resampling.NEAREST)
        gallery.paste(crop,(c*270,95),crop);gd.text((c*270+8,300),f'{name} {idx}',font=font,fill=(200,194,184))
    gallery.save(PREVIEW/'local_knight_keyposes.png')
    for name in ('idle','run','attack1','attack2','attack_combo','death'):
        frames=[]
        for frame in rows[name]:
            back=Image.new('RGB',(W*6,H*6),(26,20,18));f=frame.resize(back.size,Image.Resampling.NEAREST)
            back.paste(f,(0,0),f);frames.append(back)
        frames[0].save(PREVIEW/f'local_knight_{name}.gif',save_all=True,append_images=frames[1:],
                       duration=round(1000/FPS[name]),loop=0,disposal=2)
        frames[0].save(PREVIEW/f'local_knight_{name}_6x.png')


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--publish',action='store_true',help='also publish canonical gameplay set')
    args=parser.parse_args()
    rows={a:[draw(a,i,n) for i in range(n)] for a,n in ACTIONS.items()}
    save_set('player_ember_local',rows)
    if args.publish:
        save_set('player_ember_knight',rows)
        # These are old, unsupported variant actions. Canonical logic uses only
        # the eleven declared actions; deleting their stale frames prevents reuse.
        import shutil
        for root in (ROOT/'assets',ROOT/'assets/qhd',ROOT/'assets/uhd'):
            for action in ('roll','jump_fall'):
                shutil.rmtree(root/'characters/player_ember_knight'/action,ignore_errors=True)
    previews(rows)
    metadata={'author':'Rustgrave local pixel drawing','canvas':[W,H],'body_axis_x':CX,
              'ground_row':79,'offset':[0,-40],'palette_colors':16,'actions':ACTIONS,
              'attack_contact_frames':{a:round((n-1)*.45) for a,n in ACTIONS.items() if a.startswith('attack')},
              'source':'tools/gen_local_knight.py','published':args.publish}
    (PREVIEW/'local_knight_spec.json').write_text(json.dumps(metadata,indent=2)+'\n')
    print(f'Hand-drawn {sum(ACTIONS.values())} frames; publish={args.publish}')


if __name__=='__main__':main()
