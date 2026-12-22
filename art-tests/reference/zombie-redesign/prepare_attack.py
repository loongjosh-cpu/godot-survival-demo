"""Cut approved-identity AI attack poses; keep raw sheet and fixed foot anchors."""
from pathlib import Path
import json
from PIL import Image, ImageDraw

root = Path(__file__).parent
project = root.parents[1]
sheet = Image.open(root / 'attack-sheet-v1.png').convert('RGBA')
# Actual generated row gutters inspected visually and from alpha scan.
rows = (0, 320, 640, 960, sheet.height)
groups = {}
for row, direction in enumerate(('front', 'left', 'right', 'back')):
    frames = []
    for col in range(4):
        tile = sheet.crop((col * sheet.width // 4, rows[row],
                           (col + 1) * sheet.width // 4, rows[row + 1]))
        tile.putalpha(tile.getchannel('A').point(lambda v: 0 if v < 64 else v))
        frames.append(tile.crop(tile.getchannel('A').getbbox()))
    # One scale for the whole directional attack, from its neutral pose.
    factor = 326 / frames[0].height
    groups[direction] = [im.resize((round(im.width * factor), round(im.height * factor)),
                         Image.Resampling.NEAREST) for im in frames]

def foot_center(im):
    alpha = im.getchannel('A')
    weights = [sum(alpha.getpixel((x, y)) for y in range(im.height * 9 // 10, im.height))
               for x in range(im.width)]
    return round(sum(x * v for x, v in enumerate(weights)) / sum(weights))

extent = max(max(foot_center(im), im.width - foot_center(im)) for frames in groups.values() for im in frames)
width, height = extent * 2 + 8, 334
target = project / 'pixelsprite' / 'zombie-attack'
for direction, frames in groups.items():
    folder = target / direction
    folder.mkdir(parents=True, exist_ok=True)
    for index, im in enumerate(frames, 1):
        canvas = Image.new('RGBA', (width, height))
        canvas.paste(im, (width // 2 - foot_center(im), height - 4 - im.height))
        canvas.save(folder / f'frame_{index:02d}.png')
(target / 'manifest.json').write_text(json.dumps({'canvas': [width, height],
    'rows': list(rows), 'pose_times': [0.15, 0.25, 0.1, 0.35, 0.25]}, indent=2))
preview = []
for index in [1, 2, 3, 4, 1]:
    page = Image.new('RGBA', (480, 180), '#202b32')
    draw = ImageDraw.Draw(page)
    draw.text((12, 10), 'ZOMBIE ATTACK / WINDUP - HIT - RECOVERY', fill='white')
    for col, direction in enumerate(groups):
        tile = Image.open(target / direction / f'frame_{index:02d}.png')
        factor = 96 / 326
        tile = tile.resize((round(width * factor), round(height * factor)), Image.Resampling.NEAREST)
        x = 66 + col * 116
        draw.text((x - 20, 35), direction.upper(), fill='white')
        draw.line((x - 45, 160, x + 45, 160), fill='#b5b891')
        page.alpha_composite(tile, (x - tile.width // 2, 160 - tile.height + round(4 * factor)))
    preview.append(page.convert('RGB'))
preview[0].save(project / 'evidence' / 'zombie-attack-preview.gif', save_all=True,
    append_images=preview[1:], duration=[150, 250, 100, 350, 250], loop=0, disposal=2)
print('Prepared 16 attack poses', width, height)
