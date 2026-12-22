"""Non-destructive preparation of PixelSprite survivor sequences on D drive.

One scale per direction, fixed feet line, nearest-neighbor sampling. Raw PNGs
and ZIPs remain untouched. Tiny isolated alpha artifacts are removed.
"""
from pathlib import Path
import json
from PIL import Image, ImageDraw
import numpy as np

ROOT = Path(__file__).resolve().parent
DIRECTIONS = ('front', 'left', 'right', 'back')

def clean(image):
    pixels = np.array(image.convert('RGBA'))
    mask = pixels[:, :, 3] >= 96
    seen = np.zeros(mask.shape, dtype=bool)
    groups = []
    for y, x in zip(*np.where(mask)):
        if seen[y, x]:
            continue
        todo = [(int(y), int(x))]; seen[y, x] = True; points = []
        while todo:
            cy, cx = todo.pop(); points.append((cy, cx))
            for ny, nx in ((cy-1,cx),(cy+1,cx),(cy,cx-1),(cy,cx+1)):
                if 0 <= ny < mask.shape[0] and 0 <= nx < mask.shape[1] and mask[ny,nx] and not seen[ny,nx]:
                    seen[ny,nx] = True; todo.append((ny,nx))
        groups.append(points)
    largest = max(map(len, groups))
    keep = np.zeros(mask.shape, dtype=bool)
    for group in groups:
        if len(group) >= max(25, largest * 0.002):
            ys, xs = zip(*group); keep[ys, xs] = True
    pixels[~keep, 3] = 0
    return Image.fromarray(pixels)

def prepare(action):
    source = ROOT / f'survivor-{action}-raw'
    target = ROOT / f'survivor-{action}'
    report = {'canvas':[96,88], 'feet':[48,80], 'directions':{}}
    for direction in DIRECTIONS:
        spec = {}
        source_folder = source / direction
        if action == 'club':
            spec = json.loads((source / 'selection.json').read_text(encoding='utf-8'))
            source_folder = ROOT / spec[direction]['source_dir']
        paths = sorted(source_folder.glob('*.png'))
        if not paths: raise RuntimeError(f'Missing {action}/{direction}')
        frames = [clean(Image.open(p)) for p in paths]
        boxes = [im.getbbox() for im in frames]
        # Idle/ready frame is the body-height reference. Attack raised clubs must
        # not be mistaken for a taller person; club reference is configured below.
        reference_height = boxes[0][3] - boxes[0][1]
        factor = 44 / reference_height
        if action == 'club':
            reference_height = spec[direction]['body_height']
            factor = 44 / reference_height
        folder = target / direction; folder.mkdir(parents=True, exist_ok=True)
        anchors = []
        for i, (im, box) in enumerate(zip(frames, boxes), 1):
            alpha = np.array(im.getchannel('A'))
            feet = alpha[max(box[1], box[3]-int(reference_height*.10)):box[3]]
            weights = feet.sum(axis=0)
            foot_x = float((np.arange(im.width)*weights).sum()/weights.sum())
            # Torso/head axis avoids lateral drift caused by stepping feet or club.
            hair = alpha[box[1]:min(box[3],box[1]+int(reference_height*.18))]
            if action == 'idle':
                weights = hair.sum(axis=0)
                anchor_x = float((np.arange(im.width)*weights).sum()/weights.sum())
            else:
                anchor_x = spec[direction].get('axis_x', foot_x)
            scaled = im.resize((round(im.width*factor), round(im.height*factor)),Image.Resampling.NEAREST)
            # Downward club tips can extend BELOW the boots. Anchor the boots,
            # excluding the central staff, rather than the whole sprite bounds.
            xx = np.arange(im.width)
            foot_mask = (alpha > 0) & (np.arange(im.height)[:,None] >= box[3]-reference_height*.20)
            foot_mask &= (np.abs(xx-anchor_x)[None,:] >= reference_height*.055)
            foot_mask &= (np.abs(xx-anchor_x)[None,:] <= reference_height*.35)
            boot_y = int(np.where(foot_mask)[0].max())+1
            scaled_boots = Image.fromarray(foot_mask.astype('uint8')*255).resize(scaled.size,Image.Resampling.NEAREST)
            sole = scaled_boots.getbbox()[3]
            canvas = Image.new('RGBA',(96,88))
            canvas.alpha_composite(scaled,(round(48-anchor_x*factor), 80-sole))
            if action == 'club' and spec[direction].get('mirror', False):
                mirrored = canvas.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
                canvas = Image.new('RGBA',(96,88)); canvas.alpha_composite(mirrored,(1,0))
            canvas.save(folder / f'frame_{i:02d}.png')
            anchors.append({'source_bounds':box,'axis_x':anchor_x,'feet_y':boot_y,'scaled_boots_bottom':sole})
        report['directions'][direction] = {'frames':len(frames),'scale':factor,'body_height':reference_height,'anchors':anchors}
        if action == 'club': report['directions'][direction]['selection'] = spec[direction]
    (target/'manifest.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
    previews = []
    for i in range(max(v['frames'] for v in report['directions'].values())):
        page = Image.new('RGBA',(640,220),'#202b32'); draw = ImageDraw.Draw(page)
        draw.text((12,12),f'SURVIVOR {action.upper()} / PIXELSPRITE / FIXED FEET',fill='white')
        for col,direction in enumerate(DIRECTIONS):
            count = report['directions'][direction]['frames']
            tile = Image.open(target/direction/f'frame_{i%count+1:02d}.png').resize((192,176),Image.Resampling.NEAREST)
            x = 80+col*160
            draw.text((x-20,36),direction.upper(),fill='white')
            draw.line((x-60,200,x+60,200),fill='#b5b891')
            page.alpha_composite(tile,(x-96,200-160))
        previews.append(page.convert('RGB'))
    previews[0].save(ROOT.parent/'evidence'/f'survivor-{action}-preview.gif',save_all=True,
        append_images=previews[1:],duration=250 if action=='idle' else 100,loop=0,disposal=2)
    previews[0].save(ROOT.parent/'evidence'/f'survivor-{action}-contact.png')
    print(action, {d:v['frames'] for d,v in report['directions'].items()})

if __name__ == '__main__':
    import sys
    for action in sys.argv[1:] or ['idle']: prepare(action)
