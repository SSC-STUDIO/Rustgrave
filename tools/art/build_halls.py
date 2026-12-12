"""Build room-specific sets. Run Blender in background with --python and -- a01 a07 ...
Positions are relative to the middle of the collision deck. +Y is up and +Z faces the camera.
"""
import sys
from math import cos, pi, sin, tau
from pathlib import Path
from random import Random

sys.path.insert(0, str(Path(__file__).resolve().parent))
from foundry_mesh import Scene, V, O, X, Y, Z, ellipse


def rivets(m, p, r, count, gauge=2, mat="brass"):
    for i in range(count):
        m.drum(V(p) + ellipse(r, i*tau/count), gauge, gauge, mat, Z, 6)


def wheel(m, r, spokes=8, teeth=0, mat="steel", depth=12):
    m.ring(O, r, r*.14, depth, mat, n=48)
    m.ring(Z*depth*.51, r*.95, r*.022, 2, "brass", n=48)
    m.drum(O, r*.205, depth*1.45, mat, bevel=2)
    m.drum(Z*depth*.82, r*.127, depth*.3, "brass", bevel=1)
    m.drum(Z*depth, r*.068, depth*.25, "dark", Z, 8)
    for i in range(spokes):
        a = i*tau/spokes
        m.box(ellipse(.51*r, a), (r*.75, r*.085, depth*.68), mat, 1, a)
        m.box(ellipse(.78*r, a), (.18*r, .13*r, depth*.78), mat, 1, a)
    for i in range(teeth):
        a = i*tau/teeth
        m.box(ellipse(1.03*r, a), (r*.1, r*2.8/teeth, depth*.92), mat, 1.2, a)
    rivets(m, Z*(depth*.55+1), r*.92, spokes, min(2.4, r*.034))


def chain(m, x, top, bottom, z, size=5, mat="steel"):
    for i in range(int((top-bottom)/(size*1.52))+1):
        p = V((x, top-i*size*1.52, z))
        if i % 2:
            m.drum(p, size*.39, size*2.8, mat, Y, 6)
        else:
            m.torus(p, size, size*.29, mat, Z, 10, 4)


def conduit(m, x, y, z, side, length, r, mat="iron", rise=450):
    bend = 2*r
    path = [(x, rise, z), (x, y+bend, z)]
    for i in range(1, 8):
        a = pi*i/14
        path.append((x+side*bend*(1-cos(a)), y+bend*(1-sin(a)), z))
    path.extend([(x+side*(bend+1), y, z), (x+side*length, y, z)])
    m.tube(path, r, mat, 14)
    for h in [y+bend+5, (rise+y+bend)*.55]:
        m.drum((x, h, z), r*1.28, 6, "steel", Y, 16, 1)
    for u in [bend+9, length-14]:
        m.drum((x+side*u, y, z), r*1.25, 7, "brass", X, 16, 1)


def catwalk(m, x, y, z, length, depth=58, rail=True):
    m.box((x, y-8, z), (length, 16, depth), "iron", 2)
    m.box((x, y-2, z+depth/2), (length, 4, 4), "steel")
    if rail:
        for h in [15, 32]:
            m.drum((x, y+h, z+depth/2-3), 1.9, length, "steel", X, 8)
    n = max(1, round(length/68))
    for i in range(n+1):
        k = x + length*(i/n - .5)
        if rail:
            m.box((k, y+14, z+depth/2-3), (4, 39, 4), "iron")
        if not i % 2:
            m.beam((k, y-53, z-depth/2), (k, y-8, z+depth/2), 9, 9, "steel")
            m.box((k, (y-125)/2, z-depth/2), (12, y+125, 12), "dark")
        m.drum((k, y-9, z+depth/2+1), 2.5, 2, "brass", n=6)


def pier(m, x, z, width=44, top=490, mat="stone"):
    m.box((x, (top-150)/2, z), (width, top+150, width*1.25), mat, 4)
    for s in [-1, 1]:
        m.drum((x+s*width*.37, top*.5, z+width*.61), width*.125, top, "steel", Y, 8)
    for y in (0, 48, 256, 355):
        if y + 12 > top:
            continue
        m.box((x, y, z), (width*1.33, 18, width*1.62), mat, 3)
        m.box((x, y+10, z), (width*1.19, 4, width*1.52), "brass", 1)


def stacks(m, seed, z, spacing=175):
    rng = Random(seed)
    for x in range(-1540, 1540, spacing):
        h = rng.randint(150, 490)
        r = rng.randint(24, 66)
        p = V((x, 0, z+rng.randrange(-110, 50)))
        m.lathe(p, [(-350, r*1.45), (30, r*1.45), (65, r), (h-16, r*.68),
                    (h-12, r*.78), (h, r*.78)], "far", n=10, smooth=False)
        for i in range(3):
            m.drum(p+Y*(h-22-i*9), r*.72, 3, "iron", Y, 10)
        for i in range(1, 5):
            if rng.random() > .45:
                m.box(p+Z*r+Y*i*49, (r*.65, 5, 3), "coal")
        if x > -1500:
            m.drum(p-X*(spacing*.5)+Y*67, 10, spacing, "dark", X, 10)


def lamp(m, x, y, z, length, mat="gold"):
    m.drum((x, y+length/2+10, z), 1.7, length+6, "iron", Y, 6)
    m.lathe((x, y, z), [(-16, 2), (-10, 10), (9, 10), (17, 3)], mat, n=6)
    for h in [-11, 10]:
        m.drum((x, y+h, z), 11, 4, "brass", Y, 8, 1)
    for k in [-7, 7]:
        m.box((x+k, y, z+6), (1.8, 20, 2), "iron")


def boiler(m, x, z, r, h):
    p = V((x, 0, z))
    m.lathe(p, [(-85, r*1.23), (25, r*1.23), (57, r), (.70*h, r),
                (.81*h, .91*r), (.90*h, r*.66), (.94*h, r*.46), (h, r*.42),
                (h+6, r*.55), (h+14, r*.55), (h+15, r*.41), (h+300, r*.41)], "iron", n=32)
    for i in range(15):
        a = tau*i/15
        for py in [67, h*.64]:
            m.drum(p + V((sin(a)*r,py,cos(a)*r)),2.8,5,"steel",V((sin(a),0,cos(a))),8)
        m.drum(p+V((sin(a)*r, h*.33+27, cos(a)*r)),2.4,h*.66-53,"steel",Y,8)
    for y, scale in [(22, 1.25), (53, 1.08), (.66*h, 1.045), (.72*h, 1.03), (.92*h, .63)]:
        m.drum(p+Y*y, r*scale, 9, "steel", Y, 32, 2)
        m.drum(p+Y*(y+4), r*scale+1, 2, "brass", Y, 32)
    porthole = p + V((0, h*.426, r))
    m.drum(porthole, r*.59, r*.48, "dark", bevel=5)
    m.ring(porthole+Z*(r*.25), r*.55, r*.106, r*.11, "brass")
    m.torus(porthole+Z*(r*.30), r*.43, r*.028, "steel")
    m.drum(porthole+Z*(r*.25), r*.428, 1, "kiln", n=32)
    rivets(m, porthole+Z*(r*.31), r*.50, 12, r*.027, "iron")
    for s in [-1, 1]:
        m.tube([p+V((s*r*.48, h*.85, r*.63)), p+V((s*r*.76, h*.72, r*.81)),
                p+V((s*r*.76, 65, r*.81)), p+V((s*r*.95, 40, r*.66))], r*.062, "brass")
    for i in range(-2, 3):
        m.box(porthole+V((i*r*.15, 0, r*.33)), (r*.048, (.88-abs(i)*.11)*r, 6), "iron", 1)


def casket(m, x, y, z, open_lid=False):
    # Each of the iron sleepers is held by a heel brace. The lid hangs
    # clear of the empty one nearest the player.
    p = V((x, y, z))
    outline = [(-17, 0), (17, 0), (29, 75), (16, 97), (-16, 97), (-29, 75)]
    for sc, dz, depth, mat in [(1, 0, 28, "iron"), (.98, 15, 4, "brass"),
                               (.92, 17, 3, "steel"), (.85, 19, 3, "dark")]:
        m.prism([(x+u*sc, y+49+(v-49)*sc) for u, v in outline], z+dz, depth, mat)
    m.box(p + Y*2, (47, 11, 43), "steel", 1.5)
    if open_lid:
        m.prism([(x+28+u*.42+v*.31, y+v*.92) for u, v in outline], z+23, 8, "iron")
    else:
        for k in [22, 61, 78]:
            m.box(p+Y*k+Z*21, (39+k*.22, 6, 4), "steel", 1)
        m.box(p+Y*47+Z*22, (4, 80, 3), "brass", .8)
    m.box(p+V((0, 31, 25)), (17, 11, 4), "brass", 1)
    for i in [-1, 0, 1]:
        m.box(p+V((3*i, 31, 27)), (1, 6, 1), "dark")


def arch(m, x, y, z, r, mat="iron"):
    p = V((x, y, z))
    m.arc(p, r, 32, 45, 0, pi, mat, 42)
    for k in [r, r-30]:
        m.arc(p+Z*23, k, 5, 6, 0, pi, "steel", 42)
    for i in range(25):
        a = i*pi/24
        m.drum(p+Z*24+ellipse(r-16, a), 2.5, 3, "brass", Z, 6)
        if i%4==0:
            m.box(p+Z*25+ellipse(r-16, a), (43, 6, 6), mat, 1, a)
    for s in [-1, 1]:
        pier(m, x+s*(r-16), z, 44, y, mat)


def drive(scene, m, x, y, z, r, name="Rotor", teeth=32):
    m.drum((x, y, z-40), r*.146, 94, "iron")
    for s in [-1, 1]:
        m.beam((x+s*r, -80, z-68), (x, y, z-68), r*.24, 22, "dark", 2)
    wheel(scene.part(name, (x, y, z)), r, 8, teeth, "iron", 18)


def a01(scene):
    m = scene.part("SunkenCaskets")
    for i, x in enumerate([-483, -417, -324]):
        casket(m, x, 4, -144, i == 1)
    m.box((-398, 0, -146), (255, 9, 73), "iron", 2)
    arch(m, -118, 134, -454, 351)
    for s in [-1, 1]:
        pier(m, 535*s, -211, 68, 580, "iron")
        m.beam((539*s, 173, -213), (337*s, 396, -213), 34, 52, "iron", 2)
    boiler(m, 207, -347, 106, 305)
    boiler(m, 561, -556, 121, 411)
    catwalk(m, -102, 49, -610, 1390, 43)
    catwalk(m, 421, 170, -438, 345)
    m.box((-94,219,-399),(856,8,12),"iron",1)
    m.box((-83,282,-382),(963,9,17),"steel",1)
    for x in [-414, 269]:
        m.drum((x,246,-390),6,89,"iron",Y,10)
        m.drum((x,219,-399),12,21,"brass",n=10)
    chain(m, -31, 440, 283, -382, 4)
    for i in range(2):
        conduit(m, -382+36*i, 121+42*i, -291, -1, 395, 16)
        conduit(m, 339+48*i, 55+40*i, -269, 1, 402, 17)
    drive(scene, m, -448, 215, -349, 107)
    drive(scene, m, -380, 83, -349, 42, "Counter", 14)
    for x in [-484, -324]:
        chain(m, x, 405, 100, -144, 3.3, "iron")
    for i, x in enumerate([-242, -195, -11, 63, 483]):
        chain(m, x, 457, 183+i%2*27, -399, 3, "iron")
        lamp(m, x, 165+i%2*27, -399, 10, "coal")
    for i in range(3):
        p = V((-540, 103+i*6, -244))
        end = V((-220, 454+i*6, -244))
        axis = (end-p).normalized()
        if i == 0:
            m.drum((p+end)/2, 32, (p-end).length, "iron", axis, 24)
        for h in [79, 201, 367]:
            m.drum(p+axis*(h+i*5), 38 if i==1 else 35, 5, "steel", axis, 24, 1)
    m.box((0, 399, -271), (1450, 26, 53), "iron", 3)
    lamp(m, -313, 132, -189, 257)
    m.tube([(-525, 320, -265), (-418, 242, -270), (-326, 236, -265),
            (-190, 285, -268), (-160, 395, -268)], 2.6, "dark")


if __name__ == "__main__":
    for room in sys.argv[sys.argv.index("--") + 1:]:
        scene = Scene()
        if room == "a01":
            a01(scene)
        elif room.startswith("b"):
            from passages import Passage
            Passage(scene, room).build(int(room[1:]))
        else:
            from districts import Hall
            Hall(scene, room).build(int(room[1:]))
        scene.save("halls/" + room)
