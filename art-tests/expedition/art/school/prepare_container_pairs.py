"""Normalize generated transparent pairs; retain raw source, use one scale per pair."""
from pathlib import Path
from PIL import Image
import json

ROOT = Path(__file__).parent
records = {}
for kind in ('desk', 'material', 'lab', 'safe'):
    source = Image.open(ROOT / f'container-{kind}-pair-v1.png').convert('RGBA')
    width, height = source.size
    crops = []
    boxes = []
    for left, right in ((0, width // 2), (width // 2, width)):
        cell = source.crop((left, 0, right, height))
        alpha = cell.getchannel('A').point(lambda a: 255 if a >= 96 else 0)
        cell.putalpha(alpha)
        box = alpha.getbbox()
        assert box, kind
        boxes.append(box)
        crops.append(cell.crop(box))
    factor = min(128 / max(c.width for c in crops), 100 / max(c.height for c in crops))
    for state, crop in zip(('closed', 'open'), crops):
        size = (round(crop.width * factor), round(crop.height * factor))
        scaled = crop.resize(size, Image.Resampling.NEAREST)
        canvas = Image.new('RGBA', (144, 112))
        canvas.alpha_composite(scaled, ((144-size[0])//2, 108-size[1]))
        canvas.save(ROOT / f'container-{kind}-{state}-v1.png')
    records[kind] = {'source_size': source.size, 'half_cell_crop_boxes': boxes, 'scale': factor, 'canvas': [144,112], 'bottom': 108}
(ROOT / 'container-pairs-normalization.json').write_text(json.dumps(records, indent=2), encoding='utf-8')
