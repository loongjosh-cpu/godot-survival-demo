"""Reuse approved stone/metal textures for the original court boundary and six-pixel curb."""
from pathlib import Path
import hashlib
import json
import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
materials = ROOT / 'art-tests/expedition/art/school/materials-v1'
out = materials / 'boundary'
out.mkdir(exist_ok=True)
sources = [materials/'facade/stone.png', materials/'landscape/roof-metal.png']

def sample(path, size, color, contrast):
    pixels = np.asarray(Image.open(path).convert('RGB'), dtype=float)[:size[1], :size[0]]
    return Image.fromarray(np.clip((pixels-pixels.mean(axis=(0, 1)))*contrast+color, 0, 255).astype('uint8'))

# Three source pixels per world pixel. The original strip remains six world pixels wide.
curb = sample(sources[0], (144, 18), [144, 146, 128], .75)
draw = ImageDraw.Draw(curb)
draw.line((0, 1, 143, 1), fill=(176, 177, 157), width=2)
draw.line((0, 16, 143, 16), fill=(105, 113, 99), width=2)
draw.line((1, 2, 1, 15), fill=(102, 111, 96), width=2)
curb.save(out/'curb.png')

# Solid, coated panels: no transparency that would contradict the existing sight blocker.
fence = sample(sources[1], (144, 36), [91, 111, 101], .28)
draw = ImageDraw.Draw(fence)
draw.rectangle((0, 0, 143, 4), fill=(137, 148, 130))
draw.rectangle((0, 29, 143, 35), fill=(64, 85, 76))
draw.line((2, 5, 2, 28), fill=(65, 87, 77), width=2)
draw.line((0, 6, 143, 6), fill=(113, 131, 115), width=2)
fence.save(out/'fence-horizontal.png')
fence.transpose(Image.Transpose.ROTATE_270).save(out/'fence-vertical.png')

path = materials/'manifest.json'
manifest = json.loads(path.read_text())
source_hashes = {str(p.relative_to(ROOT)).replace('\\', '/'): hashlib.sha256(p.read_bytes()).hexdigest() for p in sources}
for name, world in [('curb', [48, 6]), ('fence-horizontal', [48, 12]), ('fence-vertical', [12, 48])]:
    asset = out/f'{name}.png'
    resource = 'res://expedition/art/school/materials-v1/boundary/'+asset.name
    manifest['assets'] = [a for a in manifest['assets'] if a['resource'] != resource]
    manifest['assets'].append({'resource': resource, 'sha256': hashlib.sha256(asset.read_bytes()).hexdigest(),
        'bytes': asset.stat().st_size, 'world_tile': world, 'density': 3, 'sources': source_hashes})
path.write_text(json.dumps(manifest, indent=2), encoding='utf-8')
print('Exported three boundary textures, reusing existing project sources; no generation required.')
