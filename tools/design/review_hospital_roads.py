"""Compose road review sheets from real Godot viewport images."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

OUT = Path(__file__).resolve().parents[2] / 'art-tests/evidence'
FONT = ImageFont.truetype('C:/Windows/Fonts/msyh.ttc', 18)

def panel(sheet, key, version, x, y, title):
    ImageDraw.Draw(sheet).text((x + 12, y + 5), title, font=FONT, fill='#d9dfcc')
    image = Image.open(OUT / f'hospital-road-{version}-{key}.png').convert('RGB')
    sheet.paste(image.resize((480, 270), Image.Resampling.NEAREST), (x, y + 32))

sheet = Image.new('RGB', (960, 906), '#1e2b25')
for row, (key, name) in enumerate([('entrance', '入口铺装与接路'), ('south', '南侧宽路'), ('service', '后勤窄路')]):
    for col, (version, label) in enumerate([('v1', '原版'), ('v2', '路面试行')]):
        panel(sheet, key, version, col * 480, row * 302, f'{name} · {label}')
sheet.save(OUT / 'hospital-road-comparison.png')

sheet = Image.new('RGB', (1920, 604), '#1e2b25')
views = [('entrance', '入口'), ('ambulance', '救护车场'), ('south', '南路'), ('southwest', '西南路'), ('service', '后勤窄路'), ('north', '北侧尽端'), ('east', '东侧道路'), ('overview', '全院审查俯视（关闭遮罩）')]
for i, (key, title) in enumerate(views):
    panel(sheet, key, 'v2', i % 4 * 480, i // 4 * 302, title)
sheet.save(OUT / 'hospital-road-contact.png')
print('Saved real-camera road comparison and eight-view contact sheet.')
