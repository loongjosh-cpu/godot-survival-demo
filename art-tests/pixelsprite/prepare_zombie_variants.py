"""Normalize PixelSprite composite sheets; source ZIPs/PNGs remain unchanged."""
from pathlib import Path
from PIL import Image
import json
import sys
root = Path(__file__).parent
kind = sys.argv[1]
assert kind in ('swift','brute')
target_height = 48 if kind == 'swift' else 52
record = {}
for direction in ('front','back','left'):
    source = root / f'zombie-{kind}-raw' / direction
    target = root / f'zombie-{kind}' / direction
    target.mkdir(parents=True, exist_ok=True)
    first = Image.open(source/'frame_01.png').convert('RGBA')
    bounds = first.getchannel('A').point(lambda a: 255 if a >= 100 else 0).getbbox()
    body_height = bounds[3]-bounds[1]
    factor = target_height/body_height
    for i in range(1,10):
        im = Image.open(source/f'frame_{i:02}.png').convert('RGBA')
        alpha = im.getchannel('A').point(lambda a: 255 if a >= 100 else 0)
        im.putalpha(alpha)
        box = alpha.getbbox()
        feet_start = box[3]-round(body_height*0.12)
        feet = alpha.crop((0,feet_start,im.width,box[3])).getbbox()
        axis = (feet[0]+feet[2])/2
        crop = im.crop(box)
        crop = crop.resize((round(crop.width*factor),round(crop.height*factor)),Image.Resampling.NEAREST)
        x = round(48-(axis-box[0])*factor); y = 60-crop.height
        assert x >= 0 and y >= 0 and x+crop.width <= 96, f'Clipped {kind} {direction} {i}'
        canvas = Image.new('RGBA',(96,64)); canvas.alpha_composite(crop,(x,y))
        canvas.save(target/f'frame_{i:02}.png')
    record[direction] = {'body_height':body_height,'scale':factor,'idle':[1,2],'walk':[4,5,6,5],'wind':[7],'active':[8],'recover':[9],'feet':60}
(root/f'zombie-{kind}'/'selection.json').write_text(json.dumps(record,indent=2),encoding='utf-8')
