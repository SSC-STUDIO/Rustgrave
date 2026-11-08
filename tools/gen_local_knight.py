#!/usr/bin/env python3
"""Locally drawn Ember Knight (no third-party art, 2026-11-08 direction).

Layered pixel art from primitives: visored helm + crest, plate torso with ember
core, pauldrons, fauld skirt, tattered ember-lined cape, greaves, and the
over-sized serrated greatsword carried on the shoulder / swung in attacks.

    python3 tools/gen_local_knight.py
"""
from __future__ import annotations

import math
import os

import numpy as np
from PIL import Image, ImageDraw

W, H = 120, 80
FEET = 79
CX = 60

VOID = (10, 7, 9, 255)
I0 = (30, 27, 26, 255)
I1 = (55, 49, 45, 255)
I2 = (88, 79, 69, 255)
I3 = (133, 118, 96, 255)
PALE = (201, 195, 183, 255)
R0 = (66, 36, 20, 255)
R1 = (139, 69, 19, 255)
R2 = (172, 88, 46, 255)
R3 = (205, 104, 92, 255)
E0 = (255, 136, 0, 255)
E1 = (255, 200, 90, 255)
C0 = (26, 18, 17, 255)
C1 = (46, 31, 27, 255)
C2 = (74, 45, 36, 255)
CLOTH = (94, 62, 48, 255)
BONE = (232, 182, 150, 255)

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "characters", "player_ember_local")
QHD = os.path.join(ROOT, "assets", "qhd", "characters", "player_ember_local")
UHD = os.path.join(ROOT, "assets", "uhd", "characters", "player_ember_local")


def P(d, pts, col):
    d.polygon([(int(round(x)), int(round(y))) for x, y in pts], fill=col)


def body_pose(action: str, frame: int, n: int) -> dict:
    t = frame / max(1, n)
    ph = t * math.tau
    pose = dict(lean=0, bob=0, leg_sw=0.0, arm_l=0.0, arm_r=0.0,
                sword=-0.98, cape_ph=ph, head_x=0, dead=0.0, mirror=False)
    if action == "idle":
        pose["bob"] = -1 if math.sin(ph) > 0.6 else 0
        pose["sword"] = -0.95 + math.sin(ph) * 0.02
    elif action == "run":
        pose.update(lean=2, leg_sw=math.sin(ph), sword=-0.85, arm_l=math.sin(ph) * 3,
                    arm_r=-math.sin(ph) * 2, bob=-1 if abs(math.sin(ph)) > 0.85 else 0)
    elif action == "jump":
        pose.update(lean=1, bob=-3, sword=-0.7)
    elif action == "fall":
        pose.update(lean=-2, bob=-1, sword=-1.25)
    elif action == "dash":
        pose.update(lean=4, bob=1, sword=-0.55, leg_sw=0.8)
    elif action == "hurt":
        pose.update(lean=-2 + frame, bob=1, sword=-1.3)
    elif action == "death":
        k = t
        pose.update(lean=-3 * k, bob=int(13 * k), sword=-1.2 + 1.1 * k, dead=k)
    elif action == "turn":
        pose.update(mirror=frame >= n // 2, lean=-1 if frame < n // 2 else 0)
    elif action.startswith("attack"):
        # 0 raise, 1 wind, 2-4 slash, 5 follow, 6-7 recover
        ang = [-1.9, -1.6, -1.0, -0.2, 0.5, 0.9, 0.4, -0.6, -1.2][min(8, int(t * 9))]
        pose.update(lean=3 if 1 < int(t * 9) < 6 else 0, sword=ang,
                    bob=-1 if int(t * 9) in (2, 3) else 0)
    return pose


def draw(im: Image.Image, action: str, frame: int, n: int) -> Image.Image:
    d = ImageDraw.Draw(im)
    p = body_pose(action, frame, n)
    lean, bob = p["lean"], p["bob"]
    cx = CX + lean
    feet = FEET + bob
    # ---- cape (behind)
    sway = math.sin(p["cape_ph"] * 1.1) * 2.2
    top = (cx - 1, feet - 34)
    hem = (cx - 14 + sway, feet - 3)
    P(d, [(top[0] - 5, top[1]), (top[0] + 5, top[1] + 1), (hem[0] + 5 + sway, hem[1] - 2),
          (hem[0], hem[1]), (hem[0] - 4, hem[1] - 5)], C1)
    P(d, [(top[0] - 3, top[1] + 2), (top[0] + 2, top[1] + 1), (hem[0] + 3, hem[1] - 4),
          (hem[0] + 1, hem[1] - 1), (hem[0] - 2, hem[1] - 5)], C0)
    # ember lining
    for i in range(5):
        x = hem[0] + 1 + i * 1.4 + sway * 0.4
        y = hem[1] - 4 + (i % 2)
        d.point((int(x), int(y)), fill=R2 if i % 2 else R3)
    # ---- legs (behind body)
    sw = p["leg_sw"] * 4.0
    for side, phase in ((-1, 1.0), (1, -1.0)):
        hip = (cx + side * 3, feet - 18)
        kick = sw * phase if action == "run" else 0
        knee = (hip[0] + kick * 0.6, hip[1] + 9)
        foot = (knee[0] + kick, feet - 1)
        P(d, [(hip[0] - 2, hip[1]), (hip[0] + 2, hip[1]), (knee[0] + 2, knee[1]),
              (foot[0] + 2, foot[1]), (foot[0] - 2, foot[1]), (knee[0] - 2, knee[1])], I1 if side < 0 else I0)
        d.rectangle([int(knee[0]) - 2, int(knee[1]) - 1, int(knee[0]) + 2, int(knee[1])], fill=I2)
        d.rectangle([int(foot[0]) - 2, int(foot[1]) - 2, int(foot[0]) + 2, int(foot[1])], fill=R0)
    # ---- faulds / skirt
    P(d, [(cx - 6, feet - 22), (cx + 6, feet - 22), (cx + 7, feet - 14), (cx - 7, feet - 14)], I0)
    for i in range(-2, 3):
        x = cx + i * 3
        d.rectangle([int(x), int(feet - 21), int(x) + 1, int(feet - 15)], fill=R0 if i % 2 == 0 else I1)
    # ---- torso
    P(d, [(cx - 6, feet - 34), (cx + 6, feet - 34), (cx + 7, feet - 21), (cx - 7, feet - 21)], I1)
    P(d, [(cx - 3, feet - 32), (cx + 1, feet - 32), (cx + 2, feet - 23), (cx - 4, feet - 23)], I2)
    # chest ember core
    d.rectangle([int(cx) - 1, int(feet - 29), int(cx) + 1, int(feet - 26)], fill=E0)
    d.rectangle([int(cx) - 1, int(feet - 29), int(cx), int(feet - 28)], fill=E1)
    # belt
    d.rectangle([int(cx) - 6, int(feet - 22), int(cx) + 6, int(feet - 20)], fill=R0)
    d.rectangle([int(cx) - 1, int(feet - 22), int(cx) + 1, int(feet - 20)], fill=R2)
    # ---- pauldrons
    for side in (-1, 1):
        sx = cx + side * 7
        P(d, [(sx - 3, feet - 35), (sx + 3, feet - 35), (sx + 4, feet - 28), (sx - 3, feet - 28)], I2)
        P(d, [(sx - 2, feet - 34), (sx + 2, feet - 34), (sx + 2, feet - 31), (sx - 2, feet - 31)], I3)
        d.point((int(sx - 3), int(feet - 33)), fill=R2)
    # ---- neck + helm
    d.rectangle([int(cx) - 2, int(feet - 37), int(cx) + 2, int(feet - 33)], fill=I0)
    hx, hy = cx, feet - 44
    P(d, [(hx - 5, hy + 2), (hx - 4, hy - 3), (hx + 4, hy - 3), (hx + 5, hy + 2),
          (hx + 4, hy + 8), (hx - 4, hy + 8)], I1)
    P(d, [(hx - 4, hy + 1), (hx - 3, hy - 1), (hx + 3, hy - 1), (hx + 4, hy + 1)], I2)
    # visor
    d.rectangle([int(hx) - 4, int(hy) + 2, int(hx) + 3, int(hy) + 3], fill=VOID)
    if math.sin(frame * 1.7) > -0.6:
        d.rectangle([int(hx) - 3, int(hy) + 2, int(hx) - 2, int(hy) + 3], fill=E1)
    # jaw / breath slots
    d.rectangle([int(hx) - 2, int(hy) + 5, int(hx) + 2, int(hy) + 6], fill=I0)
    for i in (-1, 1):
        d.rectangle([int(hx) + i, int(hy) + 6, int(hx) + i, int(hy) + 7], fill=E0 if i > 0 else I2)
    # crest
    P(d, [(hx - 1, hy - 4), (hx + 1, hy - 4), (hx + 2, hy - 9), (hx - 2, hy - 9)], R1)
    P(d, [(hx - 1, hy - 5), (hx, hy - 5), (hx, hy - 8)], R2)
    # ---- arms
    for side, arm in ((-1, p["arm_l"]), (1, p["arm_r"])):
        sx = cx + side * 8
        sy = feet - 32
        k = arm or 0
        P(d, [(sx - 2, sy), (sx + 2, sy), (sx + 2 + k, sy + 9), (sx - 2 + k, sy + 9)], I1)
        d.rectangle([int(sx) - 2 + int(k), int(sy) + 9, int(sx) + 2 + int(k), int(sy) + 12], fill=I2)
        d.point((int(sx) - 1 + int(k), int(sy) + 12), fill=R2)
    # ---- greatsword
    ang = p["sword"]
    pivot = (cx + 6 + (p["arm_r"] or 0), feet - 22)
    L = 36.0
    ux, uy = math.cos(ang), math.sin(ang)
    px, py = -uy, ux
    tip = (pivot[0] + ux * L, pivot[1] + uy * L)
    # blade body
    P(d, [(pivot[0] + px * 2.6, pivot[1] + py * 2.6), (tip[0] + px * 1.1, tip[1] + py * 1.1),
          (tip[0], tip[1]), (tip[0] - px * 1.1, tip[1] - py * 1.1),
          (pivot[0] - px * 2.6, pivot[1] - py * 2.6)], I1)
    P(d, [(pivot[0] + px * 2.0, pivot[1] + py * 2.0), (tip[0] + px * 0.6, tip[1] + py * 0.6),
          (tip[0], tip[1]), (pivot[0] + px * 0.2, pivot[1] + py * 0.2)], I3)
    P(d, [(pivot[0] - px * 2.4, pivot[1] - py * 2.4), (tip[0] - px * 0.8, tip[1] - py * 0.8),
          (tip[0], tip[1]), (pivot[0] - px * 1.2, pivot[1] - py * 1.2)], R1)
    d.line([(int(pivot[0] - px * 2.0), int(pivot[1] - py * 2.0)),
            (int(tip[0] - px * 0.3), int(tip[1] - py * 0.3))], fill=E0, width=1)
    # serrations near tip
    for i in range(4):
        tt = 0.65 + i * 0.08
        sx, sy = pivot[0] + ux * L * tt, pivot[1] + uy * L * tt
        d.rectangle([int(sx + px * 3), int(sy + py * 3), int(sx + px * 3) + 1, int(sy + py * 3) + 1], fill=PALE)
    # crossguard + grip + pommel
    gx, gy = pivot
    d.line([(int(gx - px * 5), int(gy - py * 5)), (int(gx + px * 5), int(gy + py * 5))], fill=R1, width=2)
    d.line([(int(gx - ux * 5), int(gy - uy * 5)), (int(gx + ux * 1), int(gy + uy * 1))], fill=CLOTH, width=2)
    d.rectangle([int(gx - ux * 6 - 1), int(gy - uy * 6 - 1), int(gx - ux * 6), int(gy - uy * 6)], fill=I2)
    # attack spark
    if action.startswith("attack") and 2 <= int((frame / max(1, n)) * 9) <= 5:
        for i in range(4):
            a = ang - 0.5 + i * 0.28
            sx, sy = pivot[0] + math.cos(a) * (L - 4), pivot[1] + math.sin(a) * (L - 4)
            d.point((int(sx), int(sy)), fill=E1)
    if p["mirror"]:
        im = im.transpose(Image.FLIP_LEFT_RIGHT)
    im = ember_rim(im, frame)
    return outline(im)


def ember_rim(im: Image.Image, phase: float) -> Image.Image:
    a = np.array(im)
    al = a[..., 3] > 0
    # right-facing silhouette edge gets a warm rim from the furnace
    right_empty = np.zeros_like(al)
    right_empty[:, :-1] = al[:, 1:] == False
    edge = al & right_empty
    ys, xs = np.where(edge)
    for y, x in zip(ys, xs):
        if (x * 7 + y * 3) % 5 < 2:
            a[y, x, :3] = (196, 96, 28)[:3] if (x + y) % 3 else (240, 138, 50)
    return Image.fromarray(a, "RGBA")


def outline(im: Image.Image) -> Image.Image:
    a = np.array(im)
    al = a[..., 3] > 0
    pad = np.pad(al, 1)
    dil = pad[:-2, 1:-1] | pad[2:, 1:-1] | pad[1:-1, :-2] | pad[1:-1, 2:]
    a[dil & ~al] = VOID
    return Image.fromarray(a, "RGBA")


ACTIONS = {"idle": 20, "run": 20, "jump": 6, "fall": 6, "dash": 4, "hurt": 2,
           "death": 20, "turn": 6, "attack1": 8, "attack2": 12, "attack_combo": 20}


def main() -> None:
    os.makedirs(os.path.join(ROOT, "screenshots", "asset-gap"), exist_ok=True)
    rows = []
    for action, n in ACTIONS.items():
        for base in (OUT, QHD, UHD):
            os.makedirs(os.path.join(base, action), exist_ok=True)
        frames = []
        for i in range(n):
            im = draw(Image.new("RGBA", (W, H), (0, 0, 0, 0)), action, i, n)
            im.save(os.path.join(OUT, action, f"{action}_{i}.png"))
            im.resize((W * 4, H * 4), Image.NEAREST).save(os.path.join(QHD, action, f"{action}_{i}.png"))
            im.resize((W * 6, H * 6), Image.NEAREST).save(os.path.join(UHD, action, f"{action}_{i}.png"))
            frames.append(im)
        rows.append((action, frames))
    pick = [r for r in rows if r[0] in ("idle", "run", "attack1", "attack_combo")]
    sc = 3
    cw, ch = W * sc, H * sc
    maxn = max(len(f) for _, f in pick)
    sheet = Image.new("RGBA", (cw * maxn, ch * len(pick)), (24, 20, 20, 255))
    for ri, (name, frames) in enumerate(pick):
        for ci, im in enumerate(frames):
            sheet.alpha_composite(im.resize((cw, ch), Image.NEAREST), (ci * cw, ri * ch))
    sheet.convert("RGB").save(os.path.join(ROOT, "screenshots", "asset-gap", "local_knight_preview.png"))
    print("wrote", OUT)


if __name__ == "__main__":
    main()
