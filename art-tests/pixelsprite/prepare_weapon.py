"""Normalize validated PixelSprite PNG sequences; preserve source PNG/ZIP files."""
from pathlib import Path
from PIL import Image
import argparse
import json

parser = argparse.ArgumentParser()
parser.add_argument('weapon', choices=['knife', 'axe'])
parser.add_argument('--body-heights', type=float, nargs=4, required=True,
                    help='Measured hair-to-sole heights: front back left right')
args = parser.parse_args()
root = Path(__file__).resolve().parent
target = root / ('survivor-' + args.weapon)
spec = {}
for direction, body_height in zip(['front', 'back', 'left', 'right'], args.body_heights):
    source = root / ('survivor-' + args.weapon + '-raw') / direction
    output = target / direction
    output.mkdir(parents=True, exist_ok=True)
    factor = 44.0 / body_height
    anchors = []
    for index in range(1, 10):
        image = Image.open(source / f'frame_{index:02}.png').convert('RGBA')
        alpha = image.getchannel('A').point(lambda a: 255 if a >= 100 else 0)
        image.putalpha(alpha)
        bounds = alpha.getbbox()
        assert bounds, f'Empty frame: {direction} {index}'
        feet_start = bounds[3] - max(3, round(body_height * .10))
        feet_bounds = alpha.crop((0, feet_start, image.width, bounds[3])).getbbox()
        axis_x = (feet_bounds[0] + feet_bounds[2]) / 2
        sole_y = bounds[3]
        crop = image.crop(bounds)
        crop = crop.resize((round(crop.width*factor), round(crop.height*factor)), Image.Resampling.NEAREST)
        x = round(64-(axis_x-bounds[0])*factor)
        y = round(80-(sole_y-bounds[1])*factor)
        assert x >= 0 and y >= 0 and x+crop.width <= 128 and y+crop.height <= 88, f'Clipped artwork: {direction} {index}'
        canvas = Image.new('RGBA', (128,88))
        canvas.alpha_composite(crop, (x,y))
        canvas.save(output / f'frame_{index:02}.png')
        anchors.append({'source_axis':axis_x, 'source_sole':sole_y, 'scale':factor, 'canvas_sole':80})
    spec[direction] = {'wind':[1,2,3], 'active':[4,5], 'recover':[6,7,8,9],
                       'ready':1, 'body_height':body_height, 'anchors':anchors}
(target/'selection.json').write_text(json.dumps(spec, ensure_ascii=False, indent=2), encoding='utf-8')
print(f'Prepared {args.weapon}: 4 directions, 36 frames; stage selection requires visual review.')
