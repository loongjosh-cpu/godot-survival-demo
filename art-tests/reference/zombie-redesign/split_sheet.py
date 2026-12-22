"""Cut the sheet and remove faint exterior alpha haze; retain raw sheet."""
from pathlib import Path
from PIL import Image

root = Path(__file__).parent
image = Image.open(root / 'four-directions-sheet.png').convert('RGBA')
out = root / 'four-directions'
out.mkdir(exist_ok=True)
for index, direction in enumerate(('front', 'left', 'back', 'right')):
    tile = image.crop((index * image.width // 4, 0,
                       (index + 1) * image.width // 4, image.height))
    alpha = tile.getchannel('A')
    tile.putalpha(alpha.point(lambda value: 0 if value < 64 else value))
    tile = tile.crop(tile.getchannel('A').getbbox())
    tile.save(out / f'{direction}.png')
    print(direction, tile.size, tile.getchannel('A').getbbox())
