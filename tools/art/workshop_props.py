"""Rebuild original Foundry props with the same relief brushes as the machines.

Run python tools/art/workshop_props.py [prop ...]. Units are world pixels.
"""
from math import cos, sin, pi, tau
from pathlib import Path
import random
import sys

import numpy as np
from PIL import Image, ImageFilter
import generate_mechanism_art as brush
from generate_mechanism_art import (
    beam, bolts, bore, brass, bronze, create, curl, cylinder, dark, dot, gold, iron,
    line, oak, orb, q, rect, rim, shape, slate, stroke, wood, xy,
)

DEST = Path(__file__).resolve().parents[2] / "assets" / "painted" / "rooms"
ink = (17, 13, 18)
shade = (28, 20, 20)
steel = (72, 70, 74)
edge = (154, 151, 154)
honey = (183, 123, 54)
bright = (245, 188, 112)
rust = (118, 55, 26)
paper = (177, 144, 101)
crimson = (96, 18, 16)
r = random.Random()
rnd = r.uniform


def tone(c, s):
    return tuple(max(0, min(255, int(k * s))) for k in c)


def ring(x, y, a, b, thickness, c=iron, start=0, end=tau):
    """Stroke an ellipse, with relief highlights along its upper-left edge."""
    angles = np.linspace(start, end, max(24, int(max(a, b) * 8)))
    pts = [(x + cos(t)*a, y + sin(t)*b) for t in angles]
    line(pts, ink, thickness + .45)
    line(pts, tone(c, .65), thickness)
    for i, t in enumerate(angles[:-1]):
        v = 1 - .44*sin(t) - .23*cos(t)
        line(pts[i:i+2], tone(c, v), thickness * .73)
    line([(u - .12 * thickness, v - .34 * thickness) for u, v in pts],
         tone(c, 1.67), max(.14, thickness * .13))


def plank(x, y, w, h, color=wood):
    rect(x, y, x+w, y+h, color, min(.6, h*.2), .58, .1, .8)
    for _ in range(round(w*h*.24)):
        u, v = rnd(x+.25, x+w-.25), rnd(y+.24, y+h-.33)
        tip = min(x+w, u+rnd(1, 13))
        line([(u, v), ((u+tip)/2, v+rnd(-.26, .16)), (tip, v+rnd(-.15, .15))],
             tone(color, rnd(.41, 1.46)), rnd(.06, .23))
    for _ in range(round(w / 12)):
        u = rnd(x+.15, x+w-.15)
        line([(u,y+.18),(min(u+rnd(.4,2.1),x+w),y+.18)],tone(honey,.81),.16)


def sun(x, y, size):
    for i in range(16):
        a = i*tau/16
        k = 1 if i%2 == 0 else .78
        pts = [(x+cos(a+d)*size*m, y+sin(a+d)*size*m)
               for d,m in [(-.18,.54),(0,k),(.18,.54),(0,.42)]]
        shape(pts, honey if i%2==0 else brass, .38)
        line([pts[0],pts[1]], bright,.19)
    for width, c in [(.57,shade),(.53,gold),(.46,bronze),(.389,honey)]:
        orb(x,y,width*size,width*size,c,.5)
    for a in np.arange(0, tau-.01, tau/12):
        dot(x+size*.455*cos(a), y+size*.455*sin(a), size*.029, honey)


def nail_row(x,y,w,n):
    for j in range(n):
        u = x + j*w/(n-1)
        if r.random() < .6:
            line([(u-.45,y-.3),(u,y+1),(u-.4,y+rnd(1.3,3.4))], tone(rust,.7), .53)
        dot(u,y,.63,r.choice([brass,steel,steel]))


def wheel(x, y, rad, spoked=False):
    # Far, narrower flange and dark wheel thickness sit behind the light-facing rim.
    ring(x+1.3, y-.48, rad*.86, rad*.85, rad*.22, dark)
    if spoked:
        for i in range(10):
            t = i*tau/10
            u,v=x+rad*.79*cos(t),y+rad*.79*sin(t)
            beam((x,y),(u,v),rad*.173,shade)
            beam((x,y-.1),(u-.15,v-.1),rad*.116,oak)
            dot(u,v,rad*.063,bronze)
    else:
        orb(x,y,rad*.88,rad*.88,dark)
        ring(x,y,rad*.61,rad*.61,.64,iron)
    ring(x,y,rad*.882,rad*.882,rad*.2,steel)
    ring(x,y,rad*.776,rad*.776,rad*.085,bronze)
    for i in range(12):
        t=i*tau/12
        dot(x+cos(t)*rad*.87,y+sin(t)*rad*.87,rad*.034)
    orb(x,y,rad*.345,rad*.345,ink,.48)
    orb(x,y,rad*.292,rad*.292,bronze,.54)
    orb(x,y,rad*.213,rad*.213,iron,.38)
    dot(x,y,rad*.109,brass)


def chain():
    create(6,210)
    for i in range(15):
        y=5.45+i*14.22
        pts=[(1,y+2.4),(1,y-2.32)]
        pts += [(3+2*cos(a),y-2.32+2*sin(a)) for a in np.linspace(pi,tau,17)]
        pts += [(5,y+2.4)]
        pts += [(3+2*cos(a),y+2.4+2*sin(a)) for a in np.linspace(0,pi,17)]
        line(pts,ink,1.93)
        line(pts,tone(steel,rnd(.66,1.13)),1.34)
        line([(x-.32,v-.33) for x,v in pts],(143,134,127),.26)
        line([(1.37,y-1.8),(1.37,y+2.25)],dark,.4)
        line([(4.66,y-2.1),(4.66,y+.61)],edge,.24)
        for _ in range(4):
            x = r.choice([.86,4.93])
            v = rnd(y-2.33,y+2.5)
            line([(x,v),(x+.22,v+rnd(.2,.73))],rust,.35)
        if i<14:
            cylinder(2.02,y+2,3.98,y+12.14,tone(steel,.86))
            line([(2.3,y+2.6),(2.3,y+4.3)],edge,.23)
            line([(2.2,y+5.13),(3.75,y+5.71)],tone(ink,1.54),.5)
            line([(2.37,y+8.13),(3.5,y+8.85)],rust,.42)


def cage():
    create(120,90)
    # Rear wheels and the shadow under the deck.
    for x in (29,95):
        wheel(x,71,13,True)
    rect(8,55,113,68,dark,.85)
    for x in range(15,110,8):
        cylinder(x-.65,15,x+.65,57,dark)
    for y in (17,50):
        rect(8,y,113,y+1.72,dark)
    beam((10,51),(106,16),2.3,dark)
    # A segmented sheet-metal canopy, shallow arches between cast pilasters.
    for a in range(4):
        x=5+27*a
        shape([(x,15),(x+4,9),(x+7,8),(x+20,8),(x+23,9),(x+27,15)],
              r.choice([iron,steel,slate]),.7)
        u=x+13.5
        for i in (-1,1):
            line([(u+i*12,14.8),(u+i*9,10.3),(u+i*6.7,8.5)],bronze,.76)
        for i in range(5):
            v=x+3+5.35*i
            cylinder(v-.98,17,v+.98,55,iron)
            rect(v-1.3,23,v+1.3,24.45,bronze,.39)
            if i<4:
                line([(v,25),(v+2.7,19),(v+5.3,25)],iron,.87)
                line([(v-.22,24),(v+2.48,19)],rim,.26)
        ring(u,29,12.2,11.6,1.35,bronze,pi,tau)
        curl(x+6,22.9,3.35,-1)
        curl(x+21,22.9,3.35,1)
    for y,h in [(13.5,4.5),(47,2.4),(53.2,5.2)]:
        rect(3,y,115,y+h,iron)
        rect(4,y,114,y+.9,bronze,.27)
        nail_row(6,y+h*.57,106,17)
    for x in (5.4,32,59,86,112.6):
        rect(x-1.83,9,x+1.83,59,iron,.51)
        cylinder(x-1.29,20,x+1.29,46,steel)
        for v in [9,16.5,46,53.8]:
            rect(x-2.3,v,x+2.3,v+2.3,bronze)
            dot(x,v+1.2,.63)
        shape([(x-2.6,6.2),(x,.1),(x+2.6,6.2),(x,9.61)],bronze,.74)
        orb(x,7.7,1.65,1.26,brass)
    # A remnant of royal cloth caught on the rail.
    pennant=[(65,16),(83,16),(82,30),(80,37),(78,33),(76,43),(74,40),(72,45),
             (71,38),(69,39),(68,33),(67,34)]
    shape(pennant,crimson,.5,.22)
    for x in [67,80]:
        line([(x,16),(x,24),(x-.3,33)],gold,.52)
    sun(74,25.5,5.73)
    stroke([(66,16),(82,16)],brass,.79)
    # Collars cap the pilasters; two recesses suggest the double gate.
    for x in [5.4,32,59,86,112.6]:
        for y in (28.7,42):
            rect(x-1.63,y,x+1.63,y+1.28,bronze,.24)
            line([(x-.96,y+.11),(x+.13,y+.11)],honey,.17)
    for i in range(6):
        x=68+i*2
        line([(x,17.25),(x+rnd(-.25,.3),19.52),(x+.11,21.07)],(49,13,19),.38)
    # Hinges, latch and hanging padlock.
    for v in [26,42]:
        rect(28,v,40,v+2.88,bronze)
        cylinder(31,v-.46,33,v+3.1,steel)
        dot(37.5,v+1.4,.58)
    rect(50,33.2,62,36.4,bronze)
    ring(55,37,2,3,1.15,steel)
    rect(51.8,37,58.2,43.2,brass,.6,.83,1)
    bore(55,40.2,.89)
    line([(55,40),(55,41.85)],ink,.83)
    for x in [8,29.4]:
        rect(x-1.67,32.7,x+1.67,36.88,iron)
        dot(x,34,.79,brass)
    for i in range(10):
        ring(8+2.4*i,35+6.1*sin(i*pi/9),1.7,1.24,.68,steel)
    for i in range(2):
        plank(4,58.5+i*3.24,110,3.27)
    # Layered leaf springs and the loading gate strap.
    for x in (24,94):
        for i in range(3):
            u=18-i*2
            stroke([(x-u,66.2+i*.64),(x-u*.56,69.62+i*.64),(x,70.41+i*.64),
                    (x+u*.56,69.62+i*.64),(x+u,66.2+i*.64)],steel,.71)
        for u in [x-17,x+17]:
            rect(u-1.47,64.7,u+1.47,68.43,bronze,.36)
            dot(u,67.27,.68,rim)
    rect(1,57.1,117,59.9,steel)
    rect(.2,64.3,119.5,67.4,iron)
    for x in (6,23,39,60,81,97,112):
        rect(x-2,57.4,x+2,68,iron)
        bolts(x,57.6,x,67.8,3,.73,brass)
    for x in [24,94]:
        rect(x-5,64,x+5,77,dark)
        wheel(x,75.02,15,True)
    for x in [4.2,115]:
        ring(x,69,2.95,3.27,1.14,steel)


def coal():
    create(84,47)
    rect(9,31,75,37,ink)
    for x in [20,63]:
        wheel(x,38,7.55)
    shape([(2,11),(76,11),(81,16),(72,33),(11,33)],shade)
    # Facets catch cold skylight. Build the pile back-to-front.
    for i in range(112):
        x=rnd(5,77)
        y=rnd(3.06+8.8*((x-42)/37)**2,15)
        radius=rnd(1.65,5)
        pts=[]
        for j in range(6):
            a=tau*(j+rnd(-.25,.24))/6
            pts.append((x+radius*cos(a)*rnd(.85,1.12),max(.35,y+radius*sin(a)*rnd(.6,1.1))))
        brush.dr.polygon(brush.vec(pts),fill=ink)
        mid=(x-.1*radius,y-.25*radius)
        for j in range(6):
            f = r.choice([.43,.72,.99,1.23]) * (1 if j>2 else .44)
            brush.dr.polygon(brush.vec([pts[j-1],pts[j],mid]),fill=tone((48,51,65),f))
        line([pts[3],pts[4],mid],tone((97,108,129),rnd(.6,1.14)),.2)
    shape([(2,14),(81,14),(72,33),(12,33)],iron,1.12,.63)
    for i in range(4):
        x=8+17*i
        shape([(x,17),(x+16,17),(x+14,29.6),(x+3,29.6)],dark,.61)
        shape([(x+1.6,18),(x+15,18),(x+13,28.7),(x+3.6,28.7)],iron,.49)
    for x,u in [(4,13),(25,28),(42,42),(59,56),(79,70)]:
        beam((x,14),(u,32),2.39,steel)
        dot((x+u)/2,23,.56,bronze)
    for y,x in [(13.77,.3),(30.3,7.8)]:
        rect(x,y,84-x,y+3.01,steel)
        nail_row(x+2,y+1.4,80-2*x,12)
    rect(3,33,81,36.5,bronze,.6)
    ring(3.73,36.8,2.8,2.61,1.1,steel)
    for x in [17,65]:
        wheel(x,39,7.98)
    sun(42,23,5.48)


def turned(x,y,w,h,c,detail=bronze):
    rect(x-w*.51,y,x+w*.51,y+h,c,.78)
    cylinder(x-w*.5,y+.8,x+w*.5,y+h-.8,c)
    for dy,scale in [(0,.72),(.09,.62),(.14,.73),(.8,.59),(.85,.73),(.93,.88)]:
        rect(x-w*scale,y+h*dy,x+w*scale,y+h*dy+h*.068,detail,.47)
    for k in (.23,.7):
        orb(x,y+h*k,w*.73,w*.34,c,.7)


def cask():
    create(72,66)
    def barrel(x,y,R):
        # Circular stave ends face the lane. The longer far hoop peeks above them.
        orb(x+1.2,y-4.3,R+.2,R*.98,shade)
        for i in range(19):
            t=pi*(1.02+.96*i/18)
            u=x+cos(t)*R
            v=y+sin(t)*R
            beam((u+1.1,v-3.8),(u-.15,v+1),2.95,r.choice([wood,oak,bronze]))
        ring(x+1.04,y-3.7,R*.991,R*.998,1.97,steel)
        orb(x,y,R,R,shade)
        for i in range(9):
            a=-.91+1.82*i/9
            b=a+1.82/9
            line1=[(x+R*k,y-R*(1-k*k)**.5) for k in np.linspace(a,b,9)]
            line2=[(x+R*k,y+R*(1-k*k)**.5) for k in np.linspace(b,a,9)]
            shape(line1+line2,tone(oak,rnd(.67,1.26)),.41,.52)
            for _ in range(17):
                u=rnd(a,b)
                v=rnd(-.95,.95)*(1-u*u)**.5
                line([(x+R*u,y+R*v),(x+R*u+rnd(-.4,.25),y+R*min((1-u*u)**.5,v+rnd(.07,.4)))],
                     tone(wood,rnd(.51,1.52)),rnd(.1,.28))
        ring(x,y,R*.92,R*.92,2.34,steel)
        ring(x,y,R*.79,R*.79,.77,bronze)
        for i in range(13):
            t=i*tau/13
            dot(x+R*.92*cos(t),y+R*.92*sin(t),.55,r.choice([brass,rim]))
        for dy in (-5.3,5.3):
            u=R*.81
            rect(x-u,y+dy-.94,x+u,y+dy+.94,dark,.42)
            bolts(x-u,y+dy,x+u,y+dy,5,.53)
        orb(x+R*.45,y-1.6,1.84,1.84,ink,.4)
        orb(x+R*.45,y-1.6,1.24,1.24,oak,.42)
        stroke([(x-4,y-2.4),(x,y+2),(x+3,y-2.3)],bronze,.78)
        stroke([(x-2,y-2.5),(x-2,y+1.44)],bronze,.6)
    barrel(35,20.35,15.76)
    barrel(18.8,48.99,16.77)
    barrel(52.3,49.18,16.66)
    for x,d in ((.2,1),(71.8,-1)):
        shape([(x,65.84),(x+d*12.8,65.84),(x+d*3.6,56.1),(x,56.1)],wood,.5)
        line([(x+d,57.6),(x+d*3.3,57.6),(x+d*10.4,64.8)],brass,.43)
        dot(x+d*3.2,62.9,.6)


def seal():
    create(65,96)
    # An ornate court lectern on graduated, riveted iron plinths.
    for w,y,h,c in [(32.26,89.5,6.32,dark),(30.6,85.4,4.4,iron),
                    (27,80.6,5,bronze),(24.2,76,5,iron)]:
        rect(32.5-w,y,32.5+w,y+h,c,.85,.95,.54)
        nail_row(35-w,y+h*.47,w*2-5,9)
    shape([(10,79),(14,54),(10,31),(55,31),(51,54),(55,79)],dark,1.37)
    for x in [16.2,48.8]:
        turned(x,32,6.6,46,steel)
        for y in [46,48,50,52,54,56,58,60,62]:
            line([(x-2.91,y),(x+2.86,y-1.6)],dark,.76)
            line([(x-2.91,y-.51),(x+2.86,y-2.11)],rim,.45)
    shape([(21,33),(44,33),(43,67),(39,70),(37,68),(34,73),(30,68),(25,71),(23,66)],
          crimson,.51,.36)
    for x in (24,40.8):
        line([(x,35),(x+.31,56),(x,67)],gold,.66)
    for x,d in [(21.7,-1),(43.3,1)]:
        curl(x,56,3.74,d,brass,.89)
    sun(32.5,46,11.2)
    for y,w in [(29,21),(25.5,25),(20.65,28.3)]:
        rect(32.5-w,y,32.5+w,y+4.42,iron,.66)
        nail_row(35-w,y+2.1,w*2-5,9)
    for x,d in ((8,1),(57,-1)):
        beam((x,26),(x+d*6,38),2.1,bronze)
        curl(x+d*3,30,2.34,d,brass,.51)
    shape([(3,21),(11,11.2),(54,11.2),(62,21)],oak,.83)
    rect(2.2,19.4,62.8,21.9,bronze)
    # The folded sentencing register and an iron crescent at its head.
    for x,d in [(32.5,-1),(32.5,1)]:
        shape([(x,19.8),(x+d*18,18.6),(x+d*14,10.1),(x,11.1)],shade,.28)
        shape([(x,18.7),(x+d*17.8,17.5),(x+d*14,9.43),(x,10.6)],paper,.27)
        for i in range(6):
            line([(x+d*2,11.3+i*1.02),(x+d*rnd(10,14),10.54+i*1.02)],wood,.24)
    for x in [9,56]:
        cylinder(x-1.14,5.3,x+1.14,18.4,bronze)
        shape([(x,0),(x-2.3,5.8),(x,8.1),(x+2.3,5.8)],brass,.47)
        rect(x-2,13,x+2,17,bronze)
    cylinder(31.9,5.13,33.1,11.42,bronze)
    sun(32.5,5.76,5.5)


def bowl(x,y,w,c,food=False):
    # Thin elliptical lip around the interior and rounded cheeks.
    h=w*.56
    for k in np.linspace(0,1,round(h*6)):
        a=w*(1-.58*k*k)
        v=y+h*k
        line([(x-a,v),(x+a,v)],tone(c,.94-.51*k),.31)
        line([(x-a*.75,v),(x-a*.56,v)],tone(c,1.29-.44*k),.28)
    orb(x,y,w,w*.275,shade,.21)
    ring(x,y,w,w*.272,.65,c)
    if food:
        orb(x,y+.59,w*.83,w*.169,(103,48,21),.23)
        for _ in range(14):
            orb(x+rnd(-w*.6,w*.6),y+.52+rnd(-.41,.39),rnd(.26,.79),.36,
                r.choice([honey,oak,rust]),.2)
    orb(x,y+h,w*.44,.63,tone(c,.88),.32)


def desk():
    create(130,63)
    for x in (25,106):
        turned(x,21,6.43,36.4,shade,dark)
    plank(13,48.5,104,4.38,wood)
    for x in (17,112):
        turned(x,25,8.36,37.82,oak)
        beam((x,45),(x+(16 if x<40 else -16),28),3.25,wood)
        for i in [-1,1]:
            dot(x+i*2.66,52,1,steel)
    for i in range(2):
        plank(6,23+5.12*i,118,5.1,r.choice([oak,wood]))
    shape([(.6,23.1),(8,12.8),(122,12.8),(129.5,23.1)],oak,.46,.61)
    for y in [15,17.4,19.7]:
        line([(7-(y-13)*.56,y),(123+(y-13)*.56,y)],shade,.32)
    plank(.24,22,129.45,4.63,oak)
    for x in (9,30,100,120):
        rect(x-1.84,22,x+1.84,33,iron,.56)
        bolts(x,22,x,33,3,.66,brass)
    # Cast shadows and knife scars on the tabletop.
    for x,y,w in [(17,19,6),(44,20.6,15),(67,17.4,6),(111,18.23,7),(96,15.65,4)]:
        brush.dr.ellipse(xy((x-w,y-1.64,x+w,y+.53)),tone(ink,1.24))
    for i in range(19):
        x=rnd(5,123)
        line([(x,22.7),(x+rnd(-1.68,2),rnd(23.2,25.83))],tone(wood,.65),rnd(.17,.28))
    # Coarse linen falling over the table edge.
    shape([(70,14),(94,14),(96,23),(93,41),(87,40),(83,43),(79,40),(74,42),(72,36),
           (70,22)],(139,112,83),.71,.28)
    for x in [73,77,81,85,90,94]:
        line([(x,15),(x+.43,23),(x+.7 if x<79 else x-.44,38)],(103,75,61),.88)
    for y in (35,37):
        line([(73,y),(77,y+.75),(80,y),(85,y+1.1),(91,y),(93,y+.58)],crimson,.71)
    # Blackened copper cauldron, bail, copper lip and soup.
    ring(44,11,10.3,10.4,.93,steel,pi,tau)
    for x in (31,57):
        ring(x,9.2,3.31,1.92,1.26,bronze)
    orb(44,12.4,12.76,8.62,iron,1.2)
    orb(44,11.76,12.36,7.71,dark,1)
    ring(44,12.55,12.46,3.35,.87,bronze,0,pi)
    bowl(44,7.7,12,bronze,True)
    ring(44,7.7,12,2.77,1.08,steel)
    for i in range(8):
        t=(i+1)*pi/9
        dot(44+11.97*cos(t),12.45+3.29*sin(t),.48,bronze)
    for x in (32.86,55.1):
        dot(x,9.1,1.1,brass)
    beam((49,8.3),(59.7,.34),.93,oak)
    for x,y,w,c in [(17,16,6.88,brass),(67,14,6.14,rim),(83,17.3,8.7,bronze),
                    (111,14.6,7.46,slate)]:
        bowl(x,y,w,c,x in (17,83))
    line([(93,20.4),(103,19.37)],edge,.69)
    orb(93,20.53,1.87,.87,rim,.32)
    # Tall mug.
    ring(100,11.3,2.54,3.11,.92,brass)
    cylinder(92.6,6.62,99.83,15.73,oak)
    for y in (7,13.64):
        rect(92.2,y,100.16,y+1,bronze,.34)
    orb(96,6.71,3.67,1.16,ink,.22)
    ring(96,6.71,3.67,1.16,.52,brass)


def note(x,y,w,h):
    shape([(x,y+1),(x+w,y),(x+w-.46,y+h*.78),(x+w*.71,y+h-1.34),(x+w*.6,y+h),
           (x+1.2,y+h-.59)],paper,.28,.42)
    for i in range(1,round(h/1.5)):
        line([(x+1.32,y+1+i*1.17),(x+w*rnd(.55,.85),y+.52+i*1.17)],wood,.22)
    orb(x+w*.75,y+h*.72,1.22,1.4,crimson,.34)


def cards():
    create(106,156)
    for x in (16,90):
        turned(x,137,11.36,18.79,wood)
    rect(5,14,101,144,shade,.76)
    for x in [9.4,96.6]:
        turned(x,18,6.85,122,oak,bronze)
        for i in range(3):
            u=x-2.53+i*2.5
            line([(u,49),(u,98)],shade,.73)
            line([(u+.46,49),(u+.46,98)],bronze,.4)
    for y,w,h in [(140,101,5),(135.8,98,4.6),(14,98,4),(10,105.4,4.5)]:
        plank(53-w/2,y,w,h,oak)
        rect(53-w/2,y+h-.93,53+w/2,y+h,bronze,.26)
    # Shingled crown and scrollwork supported by corner posts.
    shape([(2,10),(9,6),(36,6),(43,4),(53,.37),(63,4),(70,6),(97,6),(104,10)],wood,.62)
    for sign in (-1,1):
        stroke([(53+sign*5,2.5),(53+sign*16,6.65),(53+sign*44,7)],brass,.79)
        curl(53+sign*12,7,3.74,sign,gold,.62)
    sun(53,7,6.56)
    for x in (14.6,33.8,53,72.2,91.4):
        rect(x-.83,18,x+.83,135.8,wood,.31)
    for row in range(8):
        y=18.96+row*12.79
        plank(14,y+11.48,78,1.55,wood)
        for col in range(4):
            x=15.65+19.2*col
            color=tone(oak,rnd(.76,1.13))
            if (row,col) in [(3,1),(5,3)]:
                rect(x,y,x+17.72,y+11.01,ink,.43)
                for i in range(6):
                    u=x+1.5+2.28*i
                    rect(u,y+rnd(2,5),u+1.89,y+9.43,r.choice([oak,paper,bronze,wood]),.25)
                continue
            plank(x,y,17.57,11.42,color)
            rect(x+1.3,y+.97,x+16.06,y+10.28,wood,.34,.45)
            for u in [x+1.2,x+16.32]:
                dot(u,y+5.52,.5,bronze)
            rect(x+3.42,y+1.66,x+14.13,y+5.98,brass,.48)
            rect(x+4.23,y+2.44,x+13.32,y+5.03,tone(paper,rnd(.72,1.05)),.19)
            for i in range(2):
                line([(x+5,y+3.43+i*.59),(x+rnd(8.7,12.5),y+3.36+i*.59)],shade,.21)
            ring(x+8.7,y+7.19,3.61,2.29,.69,honey,0,pi)
            for u in [x+5.12,x+12.32]:
                dot(u,y+7.32,.73,brass)
    plank(12.7,121,80.6,15,wood)
    rect(15,123,91,134,dark,.81)
    for i in range(8):
        x=20+i*9.4
        dot(x,125,1.25,brass)
        stroke([(x,125),(x+.21,127.2),(x+1.46,127.2),(x+1.54,125.9)],bronze,.69)
        if i in [1,3,4,7]:
            ring(x+.59,128.65,1.84,2.02,.69,gold)
            stroke([(x+.48,130.57),(x-.31,137.45),(x+1.69,137.67)],brass,.83)
            stroke([(x-.15,135.6),(x+1.91,135.95)],brass,.78)
    for x,y in [(16,49),(66,83),(43,118)]:
        note(x,y,10.8,16.62)
        dot(x+4.7,y+1.5,.76,brass)
    for x in (23,83):
        for sign in (-1,1):
            curl(x+sign*2.33,7.46,2.52,sign,brass,.51)
    for x in [9.4,96.6]:
        for y in [31.8,119]:
            rect(x-3.87,y-4.62,x+3.87,y+4.62,shade,.53)
            shape([(x,y-4.35),(x+3.46,y),(x,y+4.35),(x-3.46,y)],brass,.74)
            dot(x,y,1.21,bronze)
    for x in (5.58,100.4):
        for y in (12.54,142.32):
            dot(x,y,1.18,brass)


def weather(name):
    """Layered oxide, wood stains, glints and contact shadows under raised relief."""
    rgba=np.array(brush.im,dtype=np.float32)
    c=rgba[:,:,:3]
    coverage=rgba[:,:,3]
    # Fissures and corrosion in the same wear field as the wrought-iron assemblies.
    patina=np.clip(brush.noise*(.43+.14*brush.baseh),0,.84)
    c *= (1+brush.metal*1.24-.28*patina)[:,:,None]
    c += np.array([27,7,-3])*patina[:,:,None]
    level=np.mean(c,axis=-1)
    # Dark patches directly below raised edges separate fasteners from the substrate.
    glint=Image.fromarray(np.clip((level-64)*1.45,0,235).astype(np.uint8))
    wide=np.asarray(glint.filter(ImageFilter.GaussianBlur(q(.72))),dtype=np.float32)
    c *= (1-.33*np.clip((np.roll(wide,q(.69),axis=0)-level)/85,0,1))[:,:,None]
    c += np.array([1,1,5])
    c[coverage==0]=0
    out=Image.fromarray(np.clip(rgba,0,255).astype(np.uint8))
    final=out.resize((round(out.width/brush.S*4),round(out.height/brush.S*4)),Image.Resampling.LANCZOS)
    final.save(DEST/(name+".webp"),lossless=True,method=6)
    print(name,final.size,final.getbbox(),flush=True)


if __name__=="__main__":
    DEST.mkdir(parents=True,exist_ok=True)
    props={fn.__name__:fn for fn in [cage,desk,cards,coal,seal,cask,chain]}
    for name in sys.argv[1:] or props:
        seed=int.from_bytes(name.encode(),"little")
        r.seed(seed)
        brush.r.seed(seed)
        brush.rng=np.random.default_rng(seed)
        props[name]()
        weather(name)
