"""Measure independent motion on a stationary, isolated 2D depth layer."""
import json
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageChops

out = Path(sys.argv[1])
results = {}
for first in sorted(out.glob('*-sky-003.png')):
    room = first.name.split('-')[0]
    a = Image.open(first).convert('RGB')
    if a.size != (2560, 1440):
        raise ValueError((room, a.size))
    areas = []
    for frame in (63, 123):
        b = Image.open(out / f'{room}-sky-{frame:03}.png').convert('RGB')
        assert b.size == a.size
        d = np.asarray(ImageChops.difference(b, a)).max(axis=2)
        areas.append(round(float(100*np.mean(d >= 5)), 4))
    results[room] = areas
    print(room, areas)
assert results and all(min(row) > .08 for row in results.values()), 'motion too subtle or absent'
(out/'horizon.json').write_text(json.dumps(results, indent=2)+'\n')
