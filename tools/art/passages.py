"""Side galleries. All use the same ironwork, pigments and scale as the main route."""
from math import sin, cos, pi, tau
from build_halls import X, Y, Z, V, arch, boiler, catwalk, chain, casket, conduit, drive, lamp, pier
from districts import Hall


class Passage(Hall):
    def spindle(self, x, z, r, h):
        m = self.body
        p = V((x, 0, z))
        m.lathe(p,[(-140,r*.8),(10,r),(30,r),(59,r*.65),(h-37,r*.65),
                   (h,r),(h+24,r),(h+28,r*.71),(h+64,r*.65)],"iron")
        for y in [5,30,h,h+24]:
            m.drum(p+Y*y,r*1.06,8,"brass",Y,24,1)
        for i in range(11):
            m.torus(p+Y*(65+i*(h-110)/10),r*.65,6,"steel",Y)
        for s in [-1,1]:
            chain(m,x+s*r*.7,570,h+30,z,6)

    def winding_stair(self, x, z, r, steps):
        m = self.body
        m.drum((x,191,z),r*.165,673,"stone",Y)
        path = []
        for i in range(steps):
            a = i*pi/10
            p = V((x,i*12,z))
            arm = V((cos(a),0,sin(a)))
            m.beam(p, p+r*arm, 11, r*.28, "stone", 1)
            top = p+r*arm+Y*34
            m.drum(top-Y*17,2,39,"iron",Y,6)
            path.append(top)
        m.tube(path,3,"brass")

    def table(self,x,z,length):
        m = self.body
        m.box((x,46,z), (length,14,62), "iron", 2)
        for s in [-1,1]:
            m.box((x+s*length*.39,12,z), (17,74,52), "steel", 2)
        for j in range(-2,3):
            p = V((x+j*length*.157,53,z+10))
            m.lathe(p,[(0,6),(7,16),(13,18),(13,15),(5,9)],"brass",n=14)
        lamp(m,x,156,z,357)

    def build(self,n):
        m = self.body
        if n == 1:
            self.bridge(-661,22,-481,1,1295,258)
            self.hoard(-518,-289,3,4)
            drive(self.scene,m,297,143,-308,101)
        elif n == 2:
            boiler(m,-315,-371,124,414)
            self.beacon(-315,175,-201)
            for i in range(5):
                conduit(m,336-i*51,41+i*51,-338,1,528,19,"steel")
            drive(self.scene,m,-12,115,-333,85)
        elif n == 3:
            self.crane(414,377,-429,-1,406,172)
            self.ladle(-307,76,-292,108)
            for i in [-1,1]:
                chain(m,-307+90*i,546,66,-296,5)
            catwalk(m,36,46,-566,1140)
        elif n == 4:
            for i,x in enumerate([-432,-69,302]):
                self.table(x,-269-i%2*112,281)
            arch(m,98,104,-533,335)
        elif n == 5:
            arch(m,40,124,-413,280)
            for i in range(6):
                casket(m,-369+i*73,10,-231,i==3)
            self.candles(201,75,-304,14)
        elif n == 6:
            self.spillway(145,241,-550,164)
            self.spillway(-307,76,-361,71)
            self.bridge(604,37,-251,-1,333,64)
        elif n == 7:
            self.sluice(-286,-469,234)
            self.winding_stair(263,-381,154,38)
            for y in range(34,369,25):
                m.box((-96,y,-348),(33 if y%2 else 18,3,8),"brass")
            m.box((-106,177,-359),(36,620,19),"iron")
        elif n == 8:
            for i in range(3):
                self.spillway(-492+i*175,144+i*55,-574,84)
            drive(self.scene,m,241,110,-409,178)
        elif n == 9:
            self.bridge(-637,241,-411,1,456,-128)
            self.sluice(243,-359)
            for i in range(4):
                conduit(m,-414+i*38,54+i*37,-316,-1,372,14,"stone")
        elif n == 10:
            self.spindle(-194,-454,132,347)
            drive(self.scene,m,212,236,-502,129)
            for x in [90,334]:
                chain(m,x,247,-77,-473,7)
        elif n == 11:
            for i in range(5):
                self.candles(-435+i*147,32+i*29,-353,9)
            self.bell(286,316,-348,84)
        elif n == 12:
            self.winding_stair(-79,-423,231,44)
            for s in [-1,1]:
                pier(m,395*s,-344,76)
                self.candles(316*s,43,-263,8)
        elif n == 13:
            self.organ(-338,-439,8,194,33)
            self.bell(237,297,-439,121)
            catwalk(m,-127,19,-277,780)
        elif n == 14:
            for i,z in enumerate([-567,-355]):
                self.hoard(-454+i*536,z,4,6)
            self.candles(-21,78,-232,14)
            self.bridge(-494,284,-470,1,890,-62)
        elif n == 15:
            arch(m,173,64,-434,219,"stone")
            for i,x in enumerate([-445,-361,-272]):
                casket(m,x,37,-272,i==2)
            catwalk(m,-350,34,-288,317,72,False)
            self.candles(116,57,-344,16)
        elif n == 16:
            for j,x in enumerate([-369,363]):
                self.spindle(x,-425,93,247-j*53)
            self.bridge(589,48,-320,-1,1199,102)
            drive(self.scene,m,0,248,-507,81)
        elif n == 17:
            self.dial(286,259,-489,141)
            for i,x in enumerate([-309,-115]):
                self.bell(x,273+i*92,-390,90,"Bell%d"%i)
        elif n == 18:
            self.press(-346,229,-362,145)
            self.bell(109,361,-398,146)
            catwalk(m,224,64,-338,632)
        elif n == 19:
            self.crane(-424,387,-329,1,266,121)
            self.spindle(356,-594,133,352)
            for x,y in [(-40,229),(44,64),(110,159)]:
                chain(m,x,542,y,-285,5)
        elif n == 20:
            for i in range(4):
                self.bell(-373+i*141,378-i*66,-366,45+i*6,"Bell%d"%i)
            self.organ(232,-409,7,211,31)
        elif n == 21:
            self.table(-168,-321,352)
            arch(m,-211,30,-442,221,"stone")
            self.hoard(162,-274,3,5)
            self.bridge(571,283,-509,-1,311,-99)
        elif n == 22:
            for i in range(3):
                x = -375+i*327
                boiler(m,x,-441,91,245+i*60)
                self.beacon(x,100+i*26,-319)
            catwalk(m,0,26,-266,1270,42)
        elif n == 23:
            self.spillway(0,184,-476,130)
            for s in [-1,1]:
                self.ladle(s*368,129,-314,99)
                for k in [-1,1]:
                    chain(m,s*368+k*91,550,125,-314,5)
        elif n == 24:
            self.press(-146,222,-469,218)
            drive(self.scene,m,249,184,-382,147)
            drive(self.scene,m,106,275,-382,44,"Counter",11)
            for j in range(3):
                conduit(m,-327-j*45,52+j*58,-285,-1,315,18)
        elif n == 25:
            self.hoard(-538,-337,4,5)
            self.hoard(270,-397,3,5)
            self.dial(-12,229,-578,158,True)
            self.candles(-40,62,-302,16)
        else:
            raise ValueError(n)
