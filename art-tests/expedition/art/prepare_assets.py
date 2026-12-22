from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent
IDS = ['wood', 'iron', 'gold', 'paper', 'thread', 'cloth', 'parts', 'electronics', 'can', 'ration', 'bandage', 'medicine', 'seeds', 'knife', 'club', 'axe']

def clean(image):
    image = image.convert('RGBA')
    image.putalpha(image.getchannel('A').point(lambda a: 0 if a < 96 else a))
    return image

def remove_fragments(image):
    # Remove tiny disconnected fragments from neighboring AI sheet cells.
    alpha = image.getchannel('A')
    pixels = alpha.load()
    seen = set()
    components = []
    for y in range(image.height):
        for x in range(image.width):
            if not pixels[x, y] or (x, y) in seen:
                continue
            todo = [(x, y)]
            seen.add((x, y))
            component = []
            while todo:
                px, py = todo.pop()
                component.append((px, py))
                for nx, ny in [(px-1,py), (px+1,py), (px,py-1), (px,py+1)]:
                    if 0 <= nx < image.width and 0 <= ny < image.height and pixels[nx,ny] and (nx,ny) not in seen:
                        seen.add((nx,ny))
                        todo.append((nx,ny))
            components.append(component)
    maximum = max(map(len, components), default=0)
    for component in components:
        if len(component) < maximum * .03:
            for x, y in component:
                pixels[x, y] = 0
    image.putalpha(alpha)
    return image

(ROOT / 'icons').mkdir(exist_ok=True)
sheet = clean(Image.open(ROOT / 'items-sheet.png'))
for i, name in enumerate(IDS):
    x, y = i % 4, i // 4
    tile = sheet.crop((round(x*sheet.width/4), round(y*sheet.height/4), round((x+1)*sheet.width/4), round((y+1)*sheet.height/4)))
    tile = remove_fragments(tile)
    tile = tile.crop(tile.getbbox())
    tile.thumbnail((56, 56), Image.Resampling.NEAREST)
    canvas = Image.new('RGBA', (64, 64))
    canvas.alpha_composite(tile, ((64-tile.width)//2, (64-tile.height)//2))
    canvas.save(ROOT / 'icons' / (name+'.png'))
sheet = clean(Image.open(ROOT / 'container-sheet.png'))
tiles = []
for i in range(2):
    tile = sheet.crop((i*sheet.width//2, 0, (i+1)*sheet.width//2, sheet.height))
    tiles.append(tile.crop(tile.getbbox()))
height = max(t.height for t in tiles)
width = max(t.width for t in tiles)
for name, tile in zip(['closed', 'open'], tiles):
    canvas = Image.new('RGBA', (width, height))
    canvas.alpha_composite(tile, ((width-tile.width)//2, height-tile.height))
    canvas.save(ROOT / ('container-'+name+'.png'))
print('Prepared 16 icons and two aligned cupboard states.')
