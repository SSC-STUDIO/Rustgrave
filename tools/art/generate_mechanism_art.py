"""Original 4x relief paintings for the three proof rooms. All dimensions in logical units."""
from PIL import Image,ImageDraw,ImageFilter,ImageChops
import numpy as np
import random, math, argparse
from math import sin,cos,pi
from scipy import ndimage as ndi
from pathlib import Path
rng=np.random.default_rng(151)
r=random.Random(18)
uniform=r.uniform
S=6
D=Path(__file__).resolve().parents[2]/'scripts/painted/mechanism_art'
iron=(52,52,58)
black=(28,27,32)
bronze=(102,72,51)
gold=(158,106,49)
brass=(139,98,62)
rim=(82,77,77)
dark=(35,32,34)
wood=(75,47,35)
oak=(94,61,40)
slate=(64,66,78)
stone=(95,88,84)
verdigris=(43,66,66)
rust=(82,47,35)
def q(x):return int(round(x*S))
def xy(xs):return tuple(q(x) for x in xs)
def vec(pts):return [xy(p) for p in pts]
def create(w,h):
 global im,dr,metal,noise,heights,baseh
 im=Image.new('RGBA',(q(w),q(h)))
 dr=ImageDraw.Draw(im)
 def tex(sym,sy=None):
  sy=sy or sym
  wh=(max(1,int(w*sym)),max(1,int(h*sy)))
  return np.asarray(Image.fromarray(rng.normal(size=(wh[1],wh[0])).astype('f')).resize(im.size,Image.Resampling.BICUBIC))
 a,b,c,d,e=tex(.12),tex(.54),tex(1.35),tex(4.2),tex(.85,2.9)
 metal= .105*a+.085*b+.072*c+.047*d
 noise=(np.clip(.61*a+.73*b+.82*c+.56*e-1.1,0,1))
 heights=e
 baseh=b
def save(n):
 global im
 a=np.array(im,dtype='f')/255
 c=a[:,:,:3]
 nominal=np.sqrt(np.mean(c*c,axis=-1))
 weight=np.clip(1.3-nominal*1.55,.35,1)
 patina=(noise*(.45+.15*baseh)).clip(0,1)
 c[:]=(c*(1+metal[:,:,None])*(1-.28*patina[:,:,None])+np.array([.075,.025,-.004])*patina[:,:,None]+np.array([.006,.012,.026])*weight[:,:,None])
 im=Image.fromarray(np.clip(a*255,0,255).astype('uint8'))
 im=im.resize((int(round(im.width/S*4)),int(round(im.height/S*4))),Image.Resampling.LANCZOS)
 im.save(D/f'{n}.png')
def shape(points,clr,bev=.65,shine=.9,circ=False,radius=0,grain=0):
 xs,ys=zip(*points)
 l,t=max(0,q(min(xs))-4),max(0,q(min(ys))-4)
 w,h=min(im.width,q(max(xs))+5)-l,min(im.height,q(max(ys))+5)-t
 if w<2 or h<2:return
 m=Image.new('L',(w,h),0)
 md=ImageDraw.Draw(m)
 p=[(q(x)-l,q(y)-t) for x,y in points]
 if circ:md.ellipse(p,255)
 elif len(p)==2:md.rounded_rectangle(p,radius=q(radius),fill=255)
 else:md.polygon(p,255)
 # Soft chamfers, dents, cold skylight, warm reflected furnace light
 dx=ndi.distance_transform_edt(np.asarray(m)>0)
 z=ndi.gaussian_filter(np.clip(dx/max(1.6,bev*S),0,1),sigma=.64)*max(1.6,bev*S)
 dy,dx=np.gradient(z)
 light=dx*.38+dy*.87
 mat=np.asarray(clr)[None,None,:]
 a=(1+light*.98)*np.linspace(1,.77,h)[:,None]
 if grain: a+=heights[t:t+h,l:l+w]*.16*grain
 cool=np.clip(light-.35,0,.56)**2*shine
 warm=(np.clip(-light-.52,0,.45)**3)*shine*1.4
 color=mat*a[:,:,None]+np.array([193,215,245])*cool[:,:,None]+np.array([182,95,60])*warm[:,:,None]+5
 p=Image.fromarray(np.clip(color,0,255).astype('uint8')).convert('RGBA')
 im.paste(p,(l,t),m)
def rect(x,y,X,Y,c=iron,b=.65,s=.8,rad=.2,grain=0):
 shape([(x,y),(X,Y)],c,b,s,False,rad,grain)
def orb(x,y,rx,ry,c=iron,b=.7,s=.88):
 shape([(x-rx,y-ry),(x+rx,y+ry)],c,b,s,True)
def line(pts,col,width=.4):
 dr.line(vec(pts),col,width=max(1,q(width)),joint='curve')
def dot(x,y,rad=.7,c=rim):
 X,Y=q(x),q(y);R=max(2,q(rad))
 dr.ellipse((X-R-1,Y-R,X+R+1,Y+R+2),fill=(12,9,12,255))
 dr.ellipse((X-R,Y-R,X+R,Y+R),fill=c)
 dr.ellipse((X-R+1,Y-R+1,X,Y),fill=(174,148,114) if c==gold or c==brass else (151,150,157))
def bore(x,y,R=.8):
 dr.ellipse(xy((x-R,y-R,x+R,y+R)),(106,90,76))
 dr.ellipse(xy((x-R,y-R*1.3,x+R,y+R*.68)),(15,13,18))
def beam(a,b,w,c=iron,v=.5):
 a=np.array(a,dtype=float); b=np.array(b,dtype=float)
 n=b-a;n=np.array([-n[1],n[0]])*(w*.5/np.linalg.norm(n))
 shape([a-n,a+n,b+n,b-n],c,v)
def cylinder(x,y,X,Y,c=iron):
 rect(x,y,X,Y,black,.6,.8)
 for i in range(q(X)-q(x)-2):
  z=i/max(1,q(X)-q(x)-2)
  v=np.clip(.55+.52*sin((z+.16)*pi)+.68*math.exp(-((z-.26)**2)*75),.3,2.0)*(.92+.1*r.random())
  dr.line((q(x)+i+1,q(y)+1,q(x)+i+1,q(Y)-1),tuple(int(vv*v) for vv in c))
def bolts(x,y,X,Y,n=3,s=.55,c=rim):
 for i in range(n):
  t=(i+.5)/n;dot(x+(X-x)*t,y+(Y-y)*t,s,c)
def gear(x,y,R,body=bronze,core=iron,teeth=18,spokes=6):
 def polar(a,r):return x+cos(a)*r,y+sin(a)*r
 for i in range(teeth):
  A=i*2*pi/teeth
  beam(polar(A,R*.8),polar(A,R),4*R/teeth,body)
 for i in range(spokes):
  A=(i+.3)*2*pi/spokes
  beam(polar(A,R*.15),polar(A,R*.77),R*.13,body)
 for col,rc,th in [(black,.88,.19),(body,.875,.15),(rim,.87,.025)]:
  line([polar(i*2*pi/100,R*rc) for i in range(101)],col,R*th)
 for i in range(spokes):
  dot(*polar((i+.3)*2*pi/spokes,R*.87),R*.05,brass)
 orb(x,y,R*.35,R*.35,core)
 orb(x,y,R*.25,R*.25,body)
 dot(x,y,R*.12)
def band(x,y,X,Y,c=iron):
 rect(x,y,X,Y,c)
 bolts(x,y+.7,X,y+.7,4,.42)
 bolts(x,Y-.7,X,Y-.7,4,.42)
def curl(x,y,width,side=1,c=brass,th=.65):
 pts=[]
 for i in range(50):
  t=i/49; ang=pi*(.5+t*2.3)
  pts.append((x+side*cos(ang)*(1-.8*t)*width,y+sin(ang)*(1-.8*t)*width))
 line(pts,black,th+.5);line(pts,c,th);line([(xx,yy-.14) for xx,yy in pts],(159,129,76),.17)
def stroke(points,name=bronze,ring=1):
 line(points,(19,14,18),ring+.55)
 line(points,name,ring)
 line([(x-.15,y-.21) for x,y in points],(191,153,97),ring*.23)
def bracket(x,y,side,length,height):
 pts=[(x+side*length,y),(x+side*length,y+2.5)]
 for i in range(31):
  t=pi*.5*i/30
  pts.append((x+side*length*(1-sin(t)),y+2.5+(height-2.5)*(1-cos(t))))
 pts.append((x-side*3,y+height))
 pts+=[(x-side*3,y)]
 shape(pts,iron,.7)
 line([(x+side*length*(1-sin(pi*.5*i/30)),y+(height-2.5)*(1-cos(pi*.5*i/30))) for i in range(31)],rim,.5)
 for k in (.19,.36,.52):
  bore(x+side*k*length,y+4,uniform(.8,1.4))
def casket():
 create(100,42)
 # Flat coffin lifted in double sling, iron handle, mourning pall, worn inlay
 shape([(6,19),(12,11),(77,9),(94,16),(94,31),(7,31)],dark,1.6)
 for i in range(3):
  rect(6.7,17+i*4.6,93,21.45+i*4.6,(79+i*4,53-i*2,36-i*2),.34,.48,.2,1)
  for j in range(36):
   x=uniform(8,91);y=18+i*4.6+uniform(-.6,2.5)
   line([(x,y),(min(92,x+uniform(.7,8)),y+uniform(-.25,.25))],r.choice([(50,32,21),(93,67,51)]),.10)
 shape([(4,18),(13,9),(77,9),(96,15.6),(96,17),(74,12.4),(13,12.6),(5,19)],oak,.8)
 shape([(14,8.5),(77,8.5),(79,10.7),(11,10.7)],bronze,.56)
 rect(5,16.5,95,19.1,bronze)
 rect(6,29.7,94,32,black)
 for x in (8,27,74,92):
  rect(x-2,17.3,x+2,31.1,iron,.4)
  bolts(x,17.5,x,31,4,.55,bronze)
 for side in (-1,1):
  x=49+10*side
  rect(x-4,21,x+4,25,bronze)
  line([(x-3,23),(x-2.5,27),(x+2.5,27),(x+3,23)],black,1.2)
  line([(x-3,23),(x-2.5,27),(x+2.5,27),(x+3,23)],brass,.6)
  dot(x-3,23,.7);dot(x+3,23,.7)
 # central crimson funeral pall
 shape([(39,9),(58,9),(62,16),(59,31),(55,30),(53,35),(48,34),(45,36),(42,32),(41,27),(38,18)],(81,25,28),.65,.34,.0,0,1)
 for x in (41,57):
  line([(x,9),(x+1,17),(x+2,30)],gold,.7)
  line([(x+.9,9),(x+1.9,17),(x+2.9,31)],bronze,.22)
 rect(48.2,13,50.6,31,gold,.38)
 rect(44,18.5,55,20.1,gold,.38)
 shape([(49.3,19.5),(52,22),(49.3,24.5),(46.7,22)],gold,.42)
 for x in (19,81):
  for i in (-1,1):
   beam((x,4),(x+i*3,32),2.1,black)
  rect(x-1.7,5,x+1.7,33,iron)
  rect(x-4,31,x+4,34.5,iron)
  rect(x-3.5,16,x+3.5,20,iron)
  dot(x,18,1,brass)
  orb(x,4.2,3.1,3.1,iron,.5)
  bore(x,4,1.47)
 save('coffin')
def gantry():
 create(394,226)
 for x in [25,369]:
  side=1 if x<100 else -1
  bracket(x+side*8,27,side,45,54)
  beam((x+side*9,84),(x+side*59,28),4)
  for i in (-1,1):
   X=x+i*6
   cylinder(X-2.8,23,X+2.8,196,dark)
  for i in range(5):
   Y=31+i*32
   beam((x-5,Y),(x+5,Y+31),2.5,bronze)
   beam((x+5,Y),(x-5,Y+31),2.5,iron)
   rect(x-10,Y-1,x+10,Y+3)
   bolts(x-10,Y+1,x+10,Y+1,4)
  band(x-12,27,x+12,38)
  shape([(x-16,225),(x-15,212),(x-10,199),(x-8,187),(x+8,187),(x+10,199),(x+15,212),(x+16,225)],iron,.76)
  rect(x-10,191,x+10,220,dark,1)
  band(x-12,187,x+12,193,bronze)
  band(x-20,218,x+20,225)
  for i in (-1,1):beam((x+9*i,201),(x+i*14,220),1.7)
 for i in range(14):
  x=8+i*27
  beam((x,8),(x+27,25),3.3)
  beam((x,25),(x+27,8),3.0,bronze)
  rect(x,9,x+3.3,26)
  dot(x+1.6,10)
  dot(x+1.6,22)
 for y in (4,24):
  rect(0,y,394,y+4.5,iron)
  rect(0,y,394,y+1,rim,.2)
  bolts(0,y+2,394,y+2,50,.48)
  for i in range(8):
   x=25+i*49
   rect(x-2.5,y-.8,x+2.5,y+4.6,dark)
   bolts(x-2.3,y+2,x+2.3,y+2,2)
 for x in (25,369):
  rect(x-9,3,x+9,29,iron)
  gear(x,16,10.9)
  for i in (-1,1):
   dot(x+i*7,5)
   dot(x+i*7,27)
 save('gantry')
def trolley():
 create(94,43)
 for x in (16,78):
  rect(x-7,4,x+7,36,dark)
  rect(x-3,2,x+3,34,iron)
  orb(x,10,9,9,black)
  orb(x,10,7,7,rim)
  orb(x,10,5,5,dark)
  dot(x,10,1.8,brass)
  orb(x,30,9,9,iron)
  orb(x,30,7,7,black)
  orb(x,30,4,4,brass)
 for y in (17,21):
  rect(4,y,90,y+4,iron)
  bolts(4,y+1.6,90,y+1.6,14)
 rect(22,13,72,31,bronze)
 rect(25,15,69,29,dark)
 cylinder(30,18,64,26)
 for i in range(9):
  x=30+i*4
  rect(x,18,x+1,26,bronze,.2)
 gear(47,21,15,bronze)
 save('trolley')
def bridge():
 create(172,37)
 for i in range(7):
  x=2+i*24
  beam((x,9),(x+23,25),2.5,bronze)
  beam((x,25),(x+23,9),2.4,iron)
  rect(x-.8,9,x+2.6,26)
  dot(x+1,17.5,.68)
 rect(.1,25,171.7,28,iron)
 bolts(0,26.3,172,26.3,26)
 rect(0,7,171.8,13,dark)
 for i in range(14):
  x=i*12.25
  rect(x+.15,6.5,x+12.1,9,oak,.41,.65,.2,.8)
  rect(x+1,9,x+2.7,13,iron,.32)
  dot(x+1.9,11,.63)
 line([(0,6.1),(171,6.1)],(171,150,121),.48)
 for i in range(8):
  x=3+i*23.65
  for y in (12,24):
   rect(x-2.2,y-2,x+2.2,y+2)
   dot(x,y,.78,brass)
 for x in (5,164):
  rect(x-4,7,x+3.8,26,iron)
  bolts(x,7,x,26,4,.8)
  orb(x,9,4.1,4.1,bronze)
  dot(x,9,1.95)
 save('bridge')
def tower():
 create(88,246)
 x=53
 for i in range(7):
  y=45+i*25
  beam((x-8,y),(x+8,y+22),3)
  beam((x+8,y),(x-8,y+22),3)
  rect(x-11,y,x+11,y+4,dark)
  dot(x,y+12,.64)
 for X in (x-11,x+11):
  cylinder(X-3,28,X+3,227)
  for i in range(6):
   y=43+i*28
   band(X-4,y,X+4,y+5,bronze)
 for i in (-1,1):
  beam((x,168),(x+i*28,237),4.6)
  rect(x+i*25-4,224,x+i*25+4,243)
  rect(x+i*25-7,234,x+i*25+7,245)
  dot(x+i*25,239,1.3)
 band(36,209,70,232)
 band(31,230,75,245)
 gear(52,216,14)
 rect(6,28,11,213,dark)
 rect(26,28,31,213,dark)
 beam((9,40),(42,80),4)
 band(1,207,44,212)
 band(3,30,75,37)
 bracket(39,37,-1,31,32)
 shape([(2,31),(8,15),(48,5),(58,4),(77,22),(80,33)],iron,1.1)
 shape([(6,27),(12,18),(48,9),(58,8),(71,22),(73,28)],black,1)
 for i in range(6): rect(12+i*4,21,14+i*4,28,bronze,.35)
 for x in (6,36,66): dot(x,31,1.2)
 save('tower')
def weight():
 create(20,32)
 orb(10,6,4,4)
 bore(10,5,2)
 for i in range(5):
  rect(1,8+i*4.5,19,12+i*4.5,iron,.65)
 for x in [5,15]:
  rect(x-1.3,8,x+1.3,31,bronze,.54)
  bolts(x,8,x,31,5,.44)
 save('weight')
def lever():
 create(36,43)
 shape([(3,42),(6,36),(10,34),(11,13),(13,10),(23,10),(25,13),(26,34),(30,36),(33,42)],iron,.8)
 rect(12,19,24,35,dark)
 for i in range(3):
  rect(13+i*4,21,15+i*4,34,bronze,.4)
 band(6,36,30,40)
 band(3,39,33,43)
 orb(18,15,12,12,iron)
 orb(18,15,10,10,bronze)
 orb(18,15,8,8,black)
 for i in range(14):
  a=2*pi*i/14
  dot(18+cos(a)*10,15+sin(a)*10,.44,brass)
 save('console')
def wheel():
 create(32,32)
 gear(16,16,13,brass,iron,22,7)
 beam((16,16),(27,10),2.35,brass)
 dot(27,10,2.2,brass)
 save('flywheel')
def slab(n):
 create(46,46)
 left=0 if n!=1 else 1
 right=45
 shape([(left+.8,4.6),(right-.8,4.6),(right-.4,15),(39,16),(29,17),(19,16),(6,18),(left,15)],slate,.6,.4)
 if n==1:
  shape([(0,7),(45,7),(38,24),(29,31),(22,35),(15,31),(7,24)],stone,1,.6)
  orb(22,20,10,10,slate)
  orb(22,20,8,8,black)
  for j in range(8):
   t=j*pi/4
   shape([(22,20),(22+2*cos(t-1),20+2*sin(t-1)),(22+7*cos(t),20+7*sin(t)),(22+2*cos(t+1),20+2*sin(t+1))],brass,.25)
  dot(22,20,1.6)
 else:
  x=0 if n==0 else 46
  s=1 if n==0 else -1
  for k in range(3):
   tx=x+12*k*s
   y=35-6*k
   shape([(tx,12),(tx+11.6*s,12),(tx+12*s,y-6),(tx+3*s,y-1),(tx,y)],slate,.6,.4)
  line([(x,35),(x+12*s,29),(x+24*s,23),(x+36*s,17)],(175,161,137),.7)
 for k in range(2):
  x=k*22
  shape([(x+.2,2),(x+21,2),(x+22,6),(x+20,11),(x+14,12.5),(x+11,11),(x+.2,11)],stone,.57,.6,0,0,.7)
  for j in range(13):
   a=x+uniform(1,20);b=uniform(2,10);bore(a,b,uniform(.12,.48))
 line([(0,2),(45,2)],(188,181,164),.7)
 for k in range(3):
  x=uniform(2,40)
  line([(x,2),(x+uniform(-3,3),6),(x+uniform(-3,3),9),(x,14)],(23,19,22),.34)
 save('arch_'+str(n))
def chand():
 create(96,80)
 # tiered pear-shaped cathedral corona, anchored upper bridle
 for s in (-1,1):
  for offset in (26,40):
   stroke([(48,4),(48+s*offset,51)],bronze,.65)
   for j in range(12):
    t=j/12
    dot(48+s*t*offset,4+47*t,.49,brass)
  for n in range(3):
   x=48+s*(12+n*13)
   y=29+8*n
   curl(x-s*3,49+n*3,5,s,brass,.92)
   curl(x-s*5,42+n*3,3.1,-s,brass,.91)
   stroke([(48,59),(x-s*3,54),(x,y+14),(x,y)],brass,1.2)
   # ornate votive bowls and tapered candles
   orb(x,y,5.8,2.1,bronze)
   orb(x,y-.8,5.9,1,brass,.34)
   rect(x-1.3,y-8,x+1.3,y-.9,(197,152,95),.46,.55)
   rect(x-.85,y-6,x-.15,y-2,(246,192,113),.25,.33)
   for j in range(4):dot(x+s*.95,y-6+j*.75,.35,(206,175,119))
   line([(x,y-8),(x,y-9.4)],black,.43)
   for j in range(5):
    dot(x,y+1.4+j*1.25,.64,brass if j%2 else bronze)
   orb(x,y+7.7,2.3,1.6,brass,.52)
   stem=60-3*n
   stroke([(x,stem-4),(x,stem+7)],bronze,.68)
   shape([(x,stem+3),(x+1.7,stem+7),(x,stem+12),(x-1.7,stem+7)],brass,.5)
   orb(x,stem+6,1,1.7,(150,95,46),.4)
  for j in range(3):
   x=48+s*(11+j*12)
   pts=[(x+i*s*.6,57-1.5*j+sin(i*pi/20)*5.8-1.5*i/20) for i in range(21)]
   stroke(pts,bronze,.38)
 for i in range(2):
  pts=[(48+41*cos(pi*i/80),54+sin(pi*i/80)*7) for i in range(81)]
  stroke([(x,y+i*3)for x,y in pts],bronze,2.4 if i==0 else 1.2)
  if i==0:
   for x,y in pts[::4]:dot(x,y,.75,brass)
 cylinder(45,6,51,68,bronze)
 orb(48,5,4.3,4.3,brass)
 bore(48,5,2.45)
 for y,w,h in ((12,5,2),(20,6,4),(24,4,2),(35,4,2),(44,5,4),(49,6,3),(59,8,4),(65,7,3),(70,4,2)):
  orb(48,y,w,h,brass,.8)
 shape([(48,67),(52,71),(48,79),(44,71)],gold,.82)
 orb(48,72,2.4,3.6,(124,31,14))
 for s in (-1,1):curl(48+10*s,52,6,s,brass,1.1)
 save('chandelier')
def high():
 create(46,74)
 cylinder(18,0,28,53,dark)
 for y in range(6,45,12):
  band(16,y,30,y+4,bronze)
 shape([(4,38),(42,38),(40,55),(35,61),(30,70),(16,70),(11,61),(6,55)],bronze)
 band(2,35,44,41)
 orb(23,54,16,16,iron)
 orb(23,54,14,14,dark)
 save('pulley')
def spark():
 create(90,90)
 y,x=np.mgrid[-1:1:complex(0,im.height),-1:1:complex(0,im.width)]
 a=(np.maximum(0.0,1-np.sqrt(x*x+y*y))**3.8 * 254).astype('uint8')
 glow=Image.new('RGBA',im.size,(255,161,56))
 glow.putalpha(Image.fromarray(a));glow.resize((180,180),Image.Resampling.LANCZOS).save(D/'glow.png')
def link():
 create(5,9)
 orb(2.5,2.6,2,2.3,iron,.4)
 dr.ellipse(xy((1.25,1.2,3.75,4.25)),(0,0,0,0))
 rect(1.8,3.6,3.2,8.8,rim,.35)
 save('link')
 im.rotate(90,expand=True).save(D/'link.png')
if __name__=='__main__':
 parser = argparse.ArgumentParser(description=__doc__)
 parser.add_argument('--out', type=Path, default=D)
 D=parser.parse_args().out
 D.mkdir(exist_ok=True,parents=True)
 for f in [gantry,casket,trolley,bridge,tower,weight,lever,wheel,chand,high,spark,link]:f()
 for i in range(3):slab(i)

 create(29,36)
 shape([(2,1),(28,1),(26,34),(17,33),(13,28),(5,22)], iron,.8)
 shape([(6,5),(24,5),(22,30),(8,20)], dark,.7)
 beam((7,7),(23,27),2.6,bronze)
 rect(1,0,27,3.4,iron,.45)
 bolts(1,1.4,26,1.4,4,.46)
 bolts(4,4,6,22,3,.8,brass)
 bolts(25,4,23,30,3,.8,brass)
 orb(16,15,6,6,bronze,.9)
 orb(16,15,4,4,iron,.7)
 dot(16,15,2.1,brass)
 save('shoe')
