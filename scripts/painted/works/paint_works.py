"""Repaint the foundry reliefs at four physical pixels per world unit."""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[2] / "tools/art"))
import generate_mechanism_art as m
from generate_mechanism_art import (
    band, beam, black, bolts, brass, bronze, create, cylinder, dark, dot, gear,
    gold, iron, line, oak, orb, rect, rim, rust, save, shape, slate, stroke,
    uniform, verdigris, wood,
)


def cradle():
    create(90, 47)
    for x in (3, 14, 29, 44, 59, 74, 86):
        rect(x - 1, 5, x + 1, 31, iron)
        dot(x, 6, .9, gold)
    for y in (5, 16):
        beam((2, y), (88, y), 2.6, bronze)
    for x in (14, 76):
        rect(x - 2, 1, x + 2, 34, iron)
        orb(x, 4, 3, 3, brass)
        dot(x, 4, 1.4)
    for i in range(6):
        x = i * 15
        beam((x, 30), (x+15, 41), 2.9, bronze)
        beam((x, 41), (x+15, 30), 2.5, rim)
    band(1, 40, 89, 44, iron)
    rect(0, 26, 89.8, 31, rim)
    bolts(0, 28, 90, 28, 19, .7, brass)
    rect(32, 29, 58, 43, black)
    for x in (36, 43, 50):
        beam((x, 40), (x+4, 31), 2.6, gold)
    save("cradle")


def register():
    create(42, 53)
    cylinder(15, 18, 27, 50, bronze)
    for y in (23, 39, 46):
        band(12, y, 30, y+4)
    band(5, 48, 37, 52)
    band(1, 18, 41, 23, bronze)
    for side in (-1, 1):
        x = 21 + 18 * side
        shape([(21, 5), (x, 2), (x, 19), (21, 21)], rust)
        shape([(21, 5), (x-side, 3), (x-side, 17), (21, 19)], (210, 169, 107))
        for j in range(6):
            line([(21+3*side, 8+j*1.6), (x-3*side, 6+j*1.6)], bronze, .5)
    stroke([(21, 6), (21, 21), (23, 29)], (137, 28, 15), 1.5)
    orb(23, 27, 3, 3, (149, 34, 15))
    dot(23, 27, 1, gold)
    save("register")


def wagon():
    create(100, 60)
    for j in range(83):
        x = uniform(9, 90)
        y = uniform(6+abs(x-50)*.22, 24)
        shape([(x-6, y+2), (x-4, y-3), (x+1, y-5), (x+6, y+1), (x+3, y+6)],
              (31, 32, 39) if j % 3 else (43, 47, 55), .86, .57)
    shape([(3, 17), (97, 17), (87, 47), (13, 47)], dark)
    for j in range(4):
        y = 19 + 6*j
        rect(7+j*2, y, 93-j*2, y+5.7, oak, grain=1)
    for x in (8, 27, 73, 92):
        k = (50-x)*.18
        beam((x, 17), (x+k, 45), 5, iron)
        bolts(x, 17, x+k, 45, 5, .75)
    for y in (16, 42):
        band(1, y, 99, y+5)
    shape([(50, 19), (62, 31), (50, 44), (38, 31)], bronze)
    gear(50, 31, 9, brass, black)
    for x in (19, 81):
        rect(x-5, 44, x+5, 54, dark)
    save("wagon")


def pressure():
    create(100, 58)
    shape([(1, 17), (22, 6), (96, 2), (96, 56), (22, 52), (1, 41)], dark)
    for i in range(8):
        x = 18 + i*9
        y = 11 - .84*i
        shape([(x-6, y), (x, y-4), (x+6, y), (x+6, 58-y),
               (x, 62-y), (x-6, 58-y)], rust, 2.6, .47, grain=.8)
        stroke([(x, y-3), (x, 61-y)], bronze, 1)
        dot(x, y, .7)
        dot(x, 58-y, .7)
    for x in (11, 92):
        rect(x-3, 2, x+3, 56, oak, grain=1)
        bolts(x, 3, x, 55, 7, .72, brass)
    rect(1, 15, 9, 43, verdigris)
    for y in range(17, 43, 4):
        rect(0, y, 10, y+2, iron)
    save("bellows")


def pier():
    create(88, 137)
    for x in (14, 74):
        cylinder(x-5, 4, x+5, 132, bronze)
        for y in (4, 72, 115):
            band(x-7, y, x+7, y+6)
    for i in range(2):
        y = 75+i*26
        beam((14, y), (74, y+26), 5, iron)
        beam((74, y), (14, y+26), 5, bronze)
        dot(44, y+13, 2.6, brass)
    band(8, 1, 80, 8)
    band(5, 67, 83, 75)
    band(1, 126, 87, 136)
    gear(44, 100, 16, iron, bronze, 22)
    save("brace")


def mould():
    create(132, 37)
    shape([(0, 1), (131.9, 1), (123, 23), (107, 32), (25, 32), (9, 23)], dark)
    for j in range(11):
        x = 12*j
        rect(x, 0, x+11.9, 9, slate, 1.1)
        dot(x+6, 5, 1, iron)
    for x in range(12, 125, 12):
        beam((x, 9), (x*.75+16, 29), 4, bronze)
    for y in (9, 25):
        k = y-5
        band(k, y, 132-k, y+6, iron)
    band(44, 13, 88, 28, bronze)
    for x in range(50, 86, 7):
        rect(x, 15, x+3, 26, black)
    save("mould")


def trestle():
    # One continuous grade. The cart wheels touch the top of the rail.
    create(600, 174)
    for x in range(20, 590, 80):
        top = .15*x
        # On the west approach the walk rises 32 units between x165 and
        # x372. The first two plinths stand on stepped bronze wedges.
        slope = 32/207 if x+220 < 372 else 0
        base = 150 + (372 - 220 - x)*slope
        height = base-top
        if x < 570:
            beam((x, top+height*.58), (x+31, top+16), 5, oak)
        if x >= 31:
            beam((x, top+height*.58), (x-31, top+7), 5, oak)
        if x < 565:
            beam((x, top+20), (x+80, 145), 4, iron)
            beam((x, 145), (x+80, top+32), 3, bronze)
        rect(x-6, top+7, x+6, base-1, oak, grain=1)
        rect(x-3, top+9, x+3, base-6, wood, grain=1)
        for y in (top+9, base-6):
            band(x-10, y, x+10, y+6)
        if slope:
            shape([(x-12, base-5), (x+12, base-5), (x+12, base-12*slope),
                   (x-12, base+12*slope)], bronze)
            bolts(x-10, base-2, x+10, base-3, 4)
        band(x-7, top+height*.56, x+7, top+height*.56+6, bronze)
    for i in range(15):
        x = 40*i
        for h, w, mat in [(9, 10, dark), (6, 6, rust), (2, 3.5, rim)]:
            beam((x, .15*x+h), (x+40, .15*x+h+6), w, mat)
        bolts(x, .15*x+7, x+40, .15*x+13, 5, .75)
    for x in (220, 380):
        y = x*.15
        band(x-8, y+3, x+8, y+29, brass)
        stroke([(x-6, y+6), (x, y+2), (x+6, y+6)], gold, 1.7)
    save("trestle")


def piston():
    create(32, 118)
    cylinder(8, 4, 24, 116, rim)
    for y in (1, 9, 73, 81, 89):
        band(4, y, 28, y+5, bronze)
    cylinder(5, 93, 27, 117, iron)
    band(1, 96, 31, 102, bronze)
    save("piston")


def wind_pipe():
    create(75, 106)
    cylinder(22, 9, 42, 88, bronze)
    for y in (21, 64):
        band(19, y, 45, y+6, brass)
    rect(32, 1, 74, 20, bronze, 3)
    rect(1, 79, 32, 99, bronze, 3)
    for y, x in ((10, 32), (89, 32)):
        orb(x, y, 10, 10, iron, 2)
        orb(x, y, 7, 7, bronze, 2)
        dot(x, y, 2.6)
    for x, y in [(8, 89), (65, 10)]:
        rect(x-4, y-13, x+4, y+13, iron)
        bolts(x, y-13, x, y+13, 5, .92)
    save("wind_pipe")


def quench_arch():
    create(312, 183)
    for x in (27, 285):
        d = 1 if x < 100 else -1
        m.bracket(x, 34, d, 64, 66)
        beam((x, 108), (x+d*70, 34), 5, bronze)
        cylinder(x-7, 22, x+7, 175, verdigris)
        for y in (25, 37, 67, 99, 146, 163):
            band(x-9, y, x+9, y+6, bronze)
        band(x-15, 172, x+15, 182)
        gear(x, 104, 12, bronze, iron)
        dot(x, 104, 3, brass)
        m.curl(x+18*d, 56, 11, d)
    rect(21, 18, 291, 35, verdigris, 2)
    for x in range(27, 286, 43):
        rect(x-4, 15, x+4, 38, iron)
        bolts(x, 14, x, 38, 4, .8)
    for x in (120, 192):
        cylinder(x-5, 30, x+5, 54, bronze)
        orb(x, 27, 11, 11, iron)
        gear(x, 27, 9, brass)
        shape([(x-6, 49), (x+6, 49), (x+13, 60), (x-13, 60)], bronze, 1)
        band(x-13, 58, x+13, 62, brass)
    gear(156, 26, 21, iron, bronze, 26)
    gear(156, 26, 12, bronze)
    save("quench")


if __name__ == "__main__":
    m.D = HERE
    for paint in (cradle, register, wagon, pressure, pier, mould, trestle, piston, wind_pipe, quench_arch):
        paint()
