"""Prepare the three Rustgrave layered sets from ten keyed or painted master plates."""
from pathlib import Path
from PIL import Image, ImageFilter
import numpy as np
import sys, json, hashlib

src = Path(sys.argv[1])
dst = Path(__file__).resolve().parents[2] / 'assets/painted/rooms'
dst.mkdir(parents=True,exist_ok=True)
manifest = {}

def open_master(name):
    path = src / f'{name}.png'
    manifest[name] = dict(sha256=hashlib.sha256(path.read_bytes()).hexdigest(),
                          prompt=(src / f'{name}.prompt').read_text())
    return Image.open(path).convert('RGB')

def key(name, rect, sheet):
    w,h = sheet.size
    im = sheet.crop(tuple(round(n * (w if i%2==0 else h)) for i,n in enumerate(rect)))
    rgb = np.array(im,dtype=float)
    r,g,b = rgb.transpose(2,0,1)
    magenta = np.minimum(r,b)-g
    # Recover the premultiplied fringe on the dark iron, not just the outer matte.
    a = 1-np.clip((magenta-17)/214,0,1)
    a[(r>175)&(b>174)&(g<70)] = 0
    a[a<.24]=0
    rgb[:,:,[0,2]] -= ((1-a)*255)[:,:,None]
    rgba = np.dstack([np.clip(rgb/np.maximum(.1,a[:,:,None]),0,255),a*255])
    out=Image.fromarray(np.uint8(rgba))
    out=out.crop(out.getbbox())
    out.save(dst/f'{name}.webp',lossless=True,method=5)
    print(name,out.size)
    return out

def strips(name, cuts, labels, vert):
    im=open_master(name)
    for a,b,label in zip(cuts,cuts[1:],labels):
        key(name+'_'+label, (a,0,b,1) if vert else (0,a,1,b),im)

for name in ['a1','a9','a14']:
    im=open_master(name)
    # Depth is rebuilt separately by resolve_depth.py at native QHD density.
    # Sample actual masonry for three different world-space relief profiles.
    region=im.crop({'a1':(990,455,1480,732),'a9':(630,314,830,815),'a14':(789,515,1310,826)}[name])
    height=np.array(region.convert('L').resize((512,256)).filter(ImageFilter.GaussianBlur(1.3)),float)
    y,x=np.gradient(height/58)
    norm=np.dstack((-x,-y,np.ones_like(x)))
    norm/=np.linalg.norm(norm,axis=2)[:,:,None]
    Image.fromarray(np.uint8((norm+1)*127.5)).save(dst/f'{name}_relief.webp',lossless=True)

strips('iron',[0,.238,.391,.61,.792,1],['pier','hook','standard','pipe','lamp'],True)
strips('water',[0,.255,.428,.588,.797,1],['pier','ivy','gauge','pipe','lamp'],True)
strips('glass',[0,.209,.385,.614,.809,1],['pier','saint','standard','angel','lamp'],True)
for name in ('ground1','ground9','ground14'):
    strips(name,[0,.33,.684,1],['deck','footing','rail'],False)
im=open_master('shrines')
for i,label in enumerate(['nest','hatch','book','coffins','rubble','altar']):
    a,b=[0,.33,.681,1][i%3:i%3+2]
    c=i//3*.5
    key(label,(a,c,b,c+.5),im)

Path('docs/painted-sample/masters.json').write_text(json.dumps(manifest,indent=2,ensure_ascii=False)+'\n')
