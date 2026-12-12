"""Scenic machines and arrangements. Coordinates share the main deck origin."""
from math import cos, pi, sin, tau
from random import Random
from build_halls import (V, X, Y, Z, O, ellipse, drive, wheel, pier, lamp, chain,
                         boiler, conduit, catwalk, casket, rivets, arch)


class Hall:
    def __init__(self, scene, seed):
        self.scene = scene
        self.body = scene.part("Structure")
        self.rng = Random(seed)
        self.lights = 0

    def beacon(self, x, y, z, cool=False):
        # Empty light anchors are exported as a small visible coal or lens.
        self.lights += 1
        point = self.scene.part(("Ice" if cool else "Fire") + str(self.lights), (x, y, z))
        point.drum(O, 3.5, 3, "glass" if cool else "coal")

    def crane(self, x, y, z, side, reach=270, cargo=70):
        m = self.body
        pier(m, x, z, 50, y, "iron")
        end = x + reach*side
        for h in [y, y-31]:
            m.box(((x+end)/2, h, z), (reach+74, 12, 47), "iron", 2)
        for i in range(8):
            m.beam((x+side*i*reach/8, y-(i%2)*31, z+12),
                   (x+side*(i+1)*reach/8, y-31+(i%2)*31, z+12), 6, 8, "steel")
        m.beam((x,y-155,z), (x+side*142,y-34,z), 17, 27, "steel", 2)
        m.drum((end,y-17,z+25), 31, 19, "dark", bevel=2)
        m.ring((end,y-17,z+36), 28, 6, 6)
        for s in [-1,1]:
            chain(m, end+s*24, y-19, cargo+45, z+30, 4)
            m.beam((end+s*24,cargo+45,z+30), (end+s*62,cargo+12,z+30), 5, 6)
        self.ladle(end, cargo, z+30, 56)

    def ladle(self, x, y, z, r):
        m = self.body
        p = V((x,y,z))
        m.lathe(p, [(-r,r*.56),(-r*.92,r*.73),(0,r),(7,r),(9,r*.91),(8,r*.84),
                    (-r*.66,r*.56)], "iron", n=24)
        m.drum(p+Y*6, r*.85, 2, "kiln", Y)
        for dy, radius in [(0,r),(-r*.7,r*.82)]:
            m.ring(p+Y*dy, radius+3, 6, 7, "brass", Y)
        m.drum(p-Y*14, 7, r*2.36, "steel", X)
        self.beacon(x,y+9,z)

    def press(self, x, y, z, width=170, name="Piston"):
        m = self.body
        for s in [-1,1]:
            k = x+s*width*.5
            m.drum((k, 160, z), 13, 590, "steel", Y)
            for h in [24, 78, y+100, y+170]:
                m.drum((k,h,z), 21, 12, "brass", Y, 12, 2)
        for h in [32, y+128]:
            m.box((x,h,z), (width+75,65,110), "iron", 7)
            for j in range(-3,4):
                m.drum((x+j*width/7,h,z+57), 5, 5, "brass", n=6)
        arm = self.scene.part(name,(x,y,z))
        arm.drum(Y*124, width*.19, 250, "steel", Y)
        arm.box(O,(width*.83,71,106),"iron",6)
        for h in [-30,25]:
            arm.box(Y*h,(width*.88,9,109),"brass",1)
        arm.box(-Y*37,(width*.72,7,88),"kiln")
        self.beacon(x,70,z+54)

    def spillway(self, x, y, z, r):
        m = self.body
        p = V((x,y,z))
        m.drum(p-Z*126,r,242,"stone",bevel=8)
        m.drum(p-Z*2,r*.91,6,"dark")
        m.ring(p,r*1.1,r*.20,24,"iron")
        m.torus(p+Z*12,r*.92,3,"steel")
        rivets(m,p+Z*14,r,20,r*.032)
        for i in range(-4,5):
            m.box(p+X*(i*r*.189)+Z*3,(r*.045,r*1.91*(1-(i*.19)**2)**.5,11),"steel",1)
        # A continuous weir lip, accelerating into a rippled free sheet.
        for j in range(19):
            v = j / 18
            row = []
            for i in range(25):
                u = i/12 - 1
                xx = x+u*r*(.40+.055*v)
                yy = y-r*.55-(y-r*.55+169)*v*v
                zz = z+6+102*v+3.3*sin(u*13+2*v)+2.5*cos(u*29-v)
                row.append((xx,yy,zz))
            ribbon = m.points(row)
            if j:
                m.bridge(ribbon, previous, "water", True, False)
            previous = ribbon
        self.beacon(x,y-r*.6,z+60,True)

    def sluice(self, x, z, w=240):
        m = self.body
        for s in [-1,1]:
            pier(m,x+s*(w/2+26),z,52,560)
            chain(m,x+s*w*.395,465,205,z+20,6)
        gate = self.scene.part("Sluice", (x,30,z))
        for i in range(-5,6):
            gate.box((i*w/11,74,0),(w*.086,193,23),"iron",2)
        for y in [0,140]:
            gate.box(Y*y,(w+12,22,36),"steel",3)
            for i in range(-4,5):
                gate.drum(Y*y+Z*18+X*(i*w*.11),3,4,"brass",n=6)
        gate.ring(Y*76+Z*21,51,8,7)
        gate.box(Y*76+Z*21,(8,100,6),"brass")
        gate.box(Y*76+Z*21,(100,8,6),"brass")

    def lancet(self):
        m = self.body
        for s in [-1,1]:
            x = s*121
            pier(m,x,-499,24,383,"stone")
            m.drum((s*109,187,-486),5,346,"brass",Y,12)
            m.prism([(s*109,377),(s*109,280),(0,372)][::-s],-487,13,"stone")
            m.beam((s*111,286,-475),(0,371,-475),13,12,"brass",2)
        for y in [21,379]:
            m.box((0,y,-499),(297,24,61),"stone",3)
        m.box((0,382,-499),(23,70,66),"brass",2)
        m.box((0,0,-513),(267,35,92),"stone",3)

    def organ(self, x, z, n, h, slope):
        m = self.body
        for i in range(n):
            p = V((x+i*31,0,z+10*cos(i*.9)))
            top = h+slope*i
            m.lathe(p,[(-90,16),(48,16),(65,10),(99,10),(118,14),(top,14)],"steel",n=14)
            m.box(p+Y*134+Z*13,(14,28,3),"dark")
            for high in [46,117,151,top-5]:
                m.drum(p+Y*high,15,6,"brass",Y,14,1)
        catwalk(m,x+(n-1)*15.5,57,z+40,n*31+18,54,False)

    def candles(self, x, y, z, count):
        m = self.body
        m.box((x,y-8,z),(count*14+24,15,44),"stone",2)
        m.box((x,y-95,z),(count*14+6,166,34),"dark",3)
        for i in range(count):
            p = V((x+14*(i-count*.5+.5),y,z+self.rng.randint(-13,13)))
            h = self.rng.randint(11,41)
            m.drum(p+Y*h*.5,4,h,"wax",Y,7)
            m.lathe(p+Y*h,[(0,1.3),(4,2.7),(11,.25)],"gold",n=6)
        self.beacon(x,y+31,z+12)

    def bell(self, x, y, z, r, name="Bell"):
        m = self.body
        chain(m,x,565,y,z,6)
        b = self.scene.part(name,(x,y,z))
        b.torus(O,r*.21,r*.08,"steel")
        b.lathe(O,[(d*r,w*r) for d,w in [(-1.64,1),(-1.56,1),(-1.41,.83),(-1.23,.73),
                (-.93,.62),(-.49,.56),(-.3,.5),(-.21,.33),(-.19,.13)]],"brass",n=32)
        for dy,rr in [(-1.55,1),(-1.32,.79),(-.55,.59),(-.32,.53)]:
            b.torus(Y*(r*dy),r*rr,r*.035,"steel",Y)
        b.drum(-Y*r*1.72,r*.08,r*.44,"iron",Y)
        b.drum(-Y*r*1.91,r*.16,r*.26,"brass",Y,12,3)
        b.torus(-Y*r+Z*.66*r,r*.19,r*.027)
        b.box(-Y*r+Z*.66*r,(r*.07,r*.54,5),"steel")

    def dial(self, x, y, z, r, core=False):
        m = self.body
        p = V((x,y,z))
        m.ring(p,r*1.12,r*.15,43,"iron",n=72)
        for k in [.84,.96,1.11]:
            m.torus(p+Z*23,r*k,4,"brass",n=64)
        for i in range(60):
            a = i*tau/60
            m.box(p+ellipse(r*1.03,a)+Z*24,(22 if i%5==0 else 9,5 if i%5==0 else 2,4),
                  "coal" if i%5==0 else "steel",1,a)
        rivets(m,p+Z*24,r*.92,32,3)
        if core:
            m.drum(p-Z*10,r*.75,24,"kiln",n=64)
            self.beacon(x,y,z+11)
            for i in range(8):
                a = i*tau/8
                m.box(p+ellipse(r*1.24,a),(r*.44,29,50),"steel",3,a)
            wheel(self.scene.part("Rotor",p+Z*28),r*.79,12,44,"iron")
            wheel(self.scene.part("Counter",p+Z*54),r*.49,6,28,"brass")
        else:
            wheel(self.scene.part("Rotor",p),r*.82,12,48)
            hand = self.scene.part("Hand",p+Z*54)
            for a,k in [(1.1,.96),(2.91,.68)]:
                hand.box(ellipse(r*k*.365,a),(r*k*1.23,9,9),"brass",1,a)
                hand.box(ellipse(r*k*.81,a),(19,19,10),"steel",1,a+.785)
            hand.drum(O,18,28,"brass",bevel=3)

    def bridge(self, x, y, z, side, length, rise):
        m = self.body
        for i in [0,32]:
            m.beam((x,y+i,z),(x+length*side,y+i+rise,z),12,49,"iron",1)
        for j in range(13):
            m.box((x+side*j*length/12,y+16+j*rise/12,z),(6,33,9),"steel")
        chain(m,x+side*length,505,y+rise+34,z,4)

    def hoard(self, x, z, rows, span):
        m = self.body
        for j in range(rows):
            for i in range(span-j):
                p = V((x+i*67+j*29, j*63+28, z+6*self.rng.randint(-2,2)))
                m.box(p,(64,62,62),"dark",3)
                for side in [-1,1]:
                    m.box(p+X*side*24,(6,64,66),"steel",1)
                    m.box(p+Y*side*22,(67,6,67),"iron",1)
                m.box(p+Z*33,(17,9,3),"brass",1)

    def build(self, n):
        m = self.body
        if n == 2:
            self.crane(-390,329,-332,1,308,156)
            self.hoard(151,-226,3,5)
            catwalk(m,240,235,-522,682)
        elif n == 3:
            for i,x in enumerate([-507,-213,81]):
                self.press(x,185+i*31,-398,182,"Piston%d"%i)
            for i in range(4):
                casket(m,286+i*68,38,-321)
            catwalk(m,366,37,-314,456,75,False)
        elif n == 4:
            self.ladle(-313,171,-330,114)
            self.ladle(315,210,-390,153)
            for s in [-1,1]:
                for off in [-1,1]:
                    chain(m,s*(315+off*92),475,148,-300,6)
            catwalk(m,0,23,-594,1320)
        elif n == 5:
            arch(m,95,88,-530,277)
            for i in range(7):
                casket(m,-514+i*65,18,-289,i==4)
            catwalk(m,-326,15,-297,503,61,False)
            self.press(393,221,-324)
        elif n == 6:
            self.press(0,256,-478,316)
            for s in [-1,1]:
                boiler(m,498*s,-475,103,408)
                for i in range(3):
                    chain(m,s*(265+i*45),490,90+i*74,-353,5)
        elif n == 7:
            self.spillway(-261,156,-373,141)
            self.spillway(346,107,-511,90)
            catwalk(m,270,239,-510,650)
            for x in [16, 469]:
                pier(m,x,-546,49,239)
        elif n == 8:
            for i,x in enumerate([-450,-289,335]):
                pier(m,x,-318,79,507)
                for j in range(5):
                    conduit(m,x-44+j*16,60+23*j,-279,-1,139,6,"stone",335)
            arch(m,24,84,-580,210,"stone")
        elif n == 9:
            self.sluice(56,-471)
            self.bridge(-581,66,-322,1,373,118)
            self.bridge(591,56,-322,-1,291,182)
        elif n == 10:
            drive(self.scene,m,-249,184,-380,151)
            drive(self.scene,m,-60,112,-380,50,"Counter",12)
            for i in range(4):
                conduit(m,179+59*i,215-44*i,-282,1,552,21)
            catwalk(m,218,24,-305,653)
        elif n == 11:
            drive(self.scene,m,0,211,-453,188,"Rotor",48)
            for s in [-1,1]:
                chain(m,s*182,533,-123,-443,10)
                pier(m,s*403,-318,80,520)
                self.bridge(560*s,55,-310,-s,239,0)
            self.sluice(0,-658,440)
        elif n == 12:
            for i in range(3):
                arch(m,-90,130,-335-i*183,278-27*i,"stone")
            self.candles(316,49,-241,14)
        elif n == 13:
            for i,x in enumerate([-490,-312,-149,168,319,466]):
                self.candles(x,39+(i%3)*47,-288-54*(i%2),10)
            for x in [-386,290]:
                pier(m,x,-509,81,470)
        elif n == 14:
            self.lancet()
            for x,r in [(-301,95),(302,129)]:
                chain(m,x,476,243,-337,5)
                drive(self.scene,m,x,193,-459,r,"Counter" if x<0 else "Rotor")
                self.candles(x,98,-344,9)
        elif n == 15:
            for j in range(5):
                m.box((0,12+j*24,-340),(541-j*53,24,193-j*17),"stone",4)
            for j in range(3):
                casket(m,j*69-69,121,-339,j==1)
            for s in [-1,1]:
                self.candles(s*311,83,-279,13)
                pier(m,s*414,-349,66)
        elif n == 16:
            self.lancet()
            self.organ(-472,-371,12,453,-24)
            self.organ(131,-371,12,189,24)
            for s in [-1,1]:
                self.candles(s*146,42,-215,9)
        elif n == 17:
            self.bridge(-600,14,-509,1,1170,208)
            for i in range(5):
                self.bell(i*173-359,177+i*34,-422,42,"Bell%d"%i)
        elif n == 18:
            self.hoard(-492,-335,4,6)
            self.hoard(224,-287,3,4)
            self.crane(429,356,-414,-1,368,171)
        elif n == 19:
            for i,x in enumerate([-452,-237,-35,219,433]):
                self.bell(x,[242,337,402,259,361][i],-353-91*(i%3),[64,95,68,119,71][i],"Bell%d"%i)
        elif n == 20:
            self.dial(-136,209,-432,190)
            self.crane(491,387,-334,-1,277,167)
        elif n == 21:
            self.bell(0,385,-431,181)
            for s in [-1,1]:
                self.ladle(377*s,127,-331,92)
                for x in [-79,79]:
                    chain(m,377*s+x,500,114,-331,5)
                pier(m,s*464,-382,50,501,"iron")
        elif n == 22:
            self.dial(313,145,-596,255,True)
            for i in range(4):
                conduit(m,-150-i*57,35+i*66,-336,-1,555,24)
        elif n == 23:
            for s in [-1,1]:
                boiler(m,399*s,-405,121,351)
                catwalk(m,s*317,235,-253,346)
                self.beacon(s*399,150,-248)
            self.bridge(-551,3,-574,1,1095,157)
        elif n == 24:
            for i in range(2):
                self.bridge(590*(-1)**i,187-i*45,-575,(-1)**(i+1),383,(-1)**i*90)
            for s in [-1,1]:
                pier(m,455*s,-269,73,446,"stone")
                lamp(m,358*s,212,-316,231)
        elif n == 25:
            self.dial(0,207,-446,192,True)
            for s in [-1,1]:
                for i in range(3):
                    conduit(m,s*(278+65*i),217-73*i,-364,s,442,25)
                self.ladle(s*317,28,-233,58)
        else:
            raise ValueError(n)
