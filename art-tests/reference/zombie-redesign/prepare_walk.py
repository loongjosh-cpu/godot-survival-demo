"""Prepare downloaded PNG sequences using one scale and a fixed feet line.

Raw ZIPs and frames remain untouched. This only removes faint alpha speckles,
crops exterior padding, and uses one fixed scale per direction on a shared canvas.
"""
import json
from pathlib import Path
from PIL import Image, ImageDraw

project = Path(__file__).resolve().parents[2]
source = project / 'pixelsprite' / 'zombie-walk-raw'
target = project / 'pixelsprite' / 'zombie-walk'
groups = {}
for direction in ('front', 'left', 'right', 'back'):
    frames = []
    for path in sorted((source / direction).rglob('*.png')):
        image = Image.open(path).convert('RGBA')
        image.putalpha(image.getchannel('A').point(lambda v: 0 if v < 64 else v))
        bounds = image.getchannel('A').getbbox()
        if bounds:
            frames.append(image.crop(bounds))
    if not frames:
        raise RuntimeError(f'Missing frames: {direction}')
    groups[direction] = frames
body_height = max(im.height for frames in groups.values() for im in frames)
direction_scales = {}
for direction, frames in groups.items():
    factor = body_height / max(im.height for im in frames)
    direction_scales[direction] = factor
    groups[direction] = [im.resize((round(im.width * factor), round(im.height * factor)),
                                  Image.Resampling.NEAREST) for im in frames]
def head_center(image):
    alpha = image.getchannel('A')
    weights = [sum(alpha.getpixel((x, y)) for y in range(max(1, image.height // 5)))
               for x in range(image.width)]
    return round(sum(x * weight for x, weight in enumerate(weights)) / sum(weights))

extent = max(max(head_center(im), im.width - head_center(im))
             for frames in groups.values() for im in frames)
width = extent * 2 + 8
height = body_height + 8
report = {'canvas': [width, height], 'visible_height': height - 8, 'directions': {}}
for direction, frames in groups.items():
    folder = target / direction
    folder.mkdir(parents=True, exist_ok=True)
    for index, image in enumerate(frames, 1):
        canvas = Image.new('RGBA', (width, height))
        # Align the head/torso axis rather than a bounding box widened by stepping feet.
        canvas.paste(image, (width // 2 - head_center(image), height - 4 - image.height))
        canvas.save(folder / f'frame_{index:02d}.png')
    report['directions'][direction] = {'frames': len(frames),
        'body_heights': [image.height for image in frames],
        'fixed_direction_scale': direction_scales[direction]}
target.mkdir(parents=True, exist_ok=True)
(target / 'manifest.json').write_text(json.dumps(report, indent=2), encoding='utf-8')
print(json.dumps(report))

# Contact animation assembled from the actual prepared frames for visual review.
preview = []
for index in range(9):
    image = Image.new('RGBA', (480, 180), '#202b32')
    draw = ImageDraw.Draw(image)
    draw.text((12, 10), 'ZOMBIE WALK / 4 DIRECTIONS / 8 FPS', fill='white')
    for column, direction in enumerate(('front', 'left', 'right', 'back')):
        tile = Image.open(target / direction / f'frame_{index + 1:02d}.png')
        factor = 96 / (height - 8)
        tile = tile.resize((round(width * factor), round(height * factor)), Image.Resampling.NEAREST)
        center = 66 + column * 116
        draw.text((center - 20, 35), direction.upper(), fill='white')
        draw.line((center - 45, 160, center + 45, 160), fill='#b5b891')
        image.alpha_composite(tile, (center - tile.width // 2, 160 - tile.height + round(4 * factor)))
    preview.append(image.convert('RGB'))
preview[0].save(project / 'evidence' / 'zombie-walk-preview.gif', save_all=True,
                append_images=preview[1:], duration=125, loop=0, disposal=2)
