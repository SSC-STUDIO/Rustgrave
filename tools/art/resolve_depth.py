"""Tile the locally installed RealESRGAN x4plus at native scale, then supersample to 4px/unit."""
from pathlib import Path
import sys
from PIL import Image
import numpy as np
import torch
from spandrel import ModelLoader

@torch.inference_mode()
def render(model, path, dst):
    source = Image.open(path).convert("RGB")
    w,h = source.size
    target = (3072,2048)
    assert w*2 == h*3 and w*4 >= target[0]
    output = Image.new("RGB",(w*4,h*4))
    for y in range(0,h,256):
        for x in range(0,w,256):
            left,top = max(x-40,0),max(y-40,0)
            tile = source.crop((left,top,min(w,x+296),min(h,y+296)))
            tensor = torch.from_numpy(np.array(tile)).permute(2,0,1).unsqueeze(0).cuda().half()/255
            result = model(tensor)[0,:,4*(y-top):4*(y-top+256),4*(x-left):4*(x-left+256)]
            pixels = result.permute(1,2,0).float().clamp_(0,1).mul_(255).round_().byte().cpu().numpy()
            output.paste(Image.fromarray(pixels),(x*4,y*4))
    # Leave some original paint grain in low-contrast brush strokes.
    final = Image.blend(output.resize(target,Image.Resampling.LANCZOS),
                        source.resize(target,Image.Resampling.LANCZOS),0.18)
    final.save(dst/(path.stem+'_depth.webp'),lossless=True,method=4)
    print(path.name, target, flush=True)

if __name__ == '__main__':
    net = ModelLoader().load_from_file(sys.argv[1]).eval().cuda().half()
    assert net.scale == 4
    for image in sys.argv[3:]:
        render(net,Path(image),Path(sys.argv[2]))
