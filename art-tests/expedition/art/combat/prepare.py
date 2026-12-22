from pathlib import Path
from PIL import Image
import json

ROOT = Path(__file__).resolve().parent

def clean(im):
    im = im.convert('RGBA')
    im.putalpha(im.getchannel('A').point(lambda a: 0 if a < 100 else a))
    return im

sheet = clean(Image.open(ROOT / 'vfx-sheet.png'))
for row, name, target in [(0, 'swish', 48), (1, 'impact', 24)]:
    tiles = []
    for i in range(4):
        tile = sheet.crop((round(i*sheet.width/4), round(row*sheet.height/2), round((i+1)*sheet.width/4), round((row+1)*sheet.height/2)))
        tiles.append(tile)
    largest = max(max(t.getbbox()[2]-t.getbbox()[0], t.getbbox()[3]-t.getbbox()[1]) for t in tiles)
    factor = (target-2) / largest
    for i, tile in enumerate(tiles):
        # Preserve relative animation size; never independently normalize each frame.
        tile = tile.crop(tile.getbbox())
        tile = tile.resize((max(1, round(tile.width*factor)), max(1, round(tile.height*factor))), Image.Resampling.NEAREST)
        canvas = Image.new('RGBA', (target, target))
        canvas.alpha_composite(tile, ((target-tile.width)//2, (target-tile.height)//2))
        canvas.save(ROOT / f'{name}-{i}.png')

sheet = clean(Image.open(ROOT / 'club-right-sheet.png'))
tiles = []
anchors = []
cuts = [0, 500, 1040, 1700, sheet.width] # Verified gutters; the long strike crosses nominal quarter-cell boundary.
for i in range(4):
    tile = sheet.crop((cuts[i], 0, cuts[i+1], sheet.height))
    box = tile.getbbox()
    # Boot center is the anchor. Use only the bottom 10% of the body, excluding club/raised arm.
    feet = tile.crop((0, box[3]-round((box[3]-box[1])*.10), tile.width, box[3])).getbbox()
    anchors.append(((feet[0]+feet[2])/2, box[3]))
    tiles.append(tile)
body_height = 0
for tile, (ax, foot) in zip(tiles, anchors):
    # Top of dark hair in the central strip, excluding the raised wooden club.
    alpha = tile.getchannel('A')
    dark = Image.new('L', tile.size)
    src, dst = tile.load(), dark.load()
    for y in range(int(foot*.45)):
        for x in range(max(0, round(ax-50)), min(tile.width, round(ax+50))):
            r,g,b,a = src[x,y]
            if a and max(r,g,b) < 105 and max(r,g,b)-min(r,g,b) < 38:
                dst[x,y] = 255
    hair = dark.getbbox()
    body_height = max(body_height, foot-hair[1])
factor = 44 / body_height # Existing 48px movement canvas has about 44px opaque body.
canvas_size = (96, 72)
for i, (tile, (ax, ay)) in enumerate(zip(tiles, anchors)):
    tile = tile.resize((round(tile.width*factor), round(tile.height*factor)), Image.Resampling.NEAREST)
    canvas = Image.new('RGBA', canvas_size)
    canvas.alpha_composite(tile, (round(48-ax*factor), round(68-ay*factor)))
    canvas.save(ROOT / f'club-right-{i}.png')
(ROOT / 'anchors.json').write_text(json.dumps({'source_anchors':anchors,'body_height':body_height,'scale':factor,'canvas':canvas_size,'feet':[48,68]}, indent=2), encoding='utf-8')
print('Prepared 4 club poses (96x72), 4 swishes (48x48), 4 impacts (24x24).')
