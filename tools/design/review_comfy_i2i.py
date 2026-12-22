"""Export non-production comparison images from completed local generations."""
from pathlib import Path
import json
from collections import deque
import hashlib
from PIL import Image, ImageDraw, ImageFont

base=Path('D:/AI-Art/ComfyUI')
out=base/'output/review-i2i'
out.mkdir(exist_ok=True)
font=ImageFont.truetype('C:/Windows/Fonts/arial.ttf',16)
small=ImageFont.truetype('C:/Windows/Fonts/arial.ttf',13)

def generated(name):
    report=json.loads((base/'logs'/f'{name}-validation.json').read_text())
    assert report['status']['status_str']=='success'
    entry=report['outputs']['8']['images'][0]
    return Image.open(base/'output'/entry['subfolder']/entry['filename']).convert('RGB')

def extract(image):
    # Background is removed only when connected to a canvas edge. This is a
    # review export, not a claim of production-quality alpha/matting.
    rgba=image.convert('RGBA'); pixels=rgba.load(); w,h=rgba.size
    background=image.getpixel((0,0))
    visited=set(); pending=deque([(0,0),(w-1,0),(0,h-1),(w-1,h-1)])
    while pending:
        x,y=pending.popleft()
        if (x,y) in visited or not(0<=x<w and 0<=y<h): continue
        visited.add((x,y))
        color=pixels[x,y]
        if max(abs(color[i]-background[i]) for i in range(3))>35: continue
        pixels[x,y]=(0,0,0,0)
        pending.extend(((x-1,y),(x+1,y),(x,y-1),(x,y+1)))
    bounds=rgba.getbbox(); assert bounds
    body=rgba.crop(bounds)
    body.thumbnail((92,62),Image.Resampling.NEAREST)
    canvas=Image.new('RGBA',(96,66))
    canvas.paste(body,((96-body.width)//2,66-body.height))
    return canvas

desks=[('Reference','input/school-desk-reference-v2.png')]
for name in ('school_desk_i2i_v2','school_desk_i2i_v3','school_desk_i2i_v4'):
    image=generated(name)
    export=extract(image)
    export.save(out/f'{name}-96x66.png')
    desks.append((name.replace('school_desk_i2i_',''),image))
sheet=Image.new('RGB',(1080,390),'#e6e6df'); draw=ImageDraw.Draw(sheet)
draw.text((18,12),'LOCAL SDXL + PIXEL ART XL / IMAGE-TO-IMAGE / NOT ACCEPTED AS GAME ART',font=font,fill='#222222')
for index,(label,source) in enumerate(desks):
    image=Image.open(base/source).convert('RGB') if isinstance(source,str) else source
    x=10+index*270
    draw.text((x+8,45),label,font=font,fill='#222222')
    large=image.copy();large.thumbnail((250,180))
    sheet.paste(large,(x+(260-large.width)//2,76))
    sprite=extract(image)
    sheet.paste(sprite.resize((192,132),Image.Resampling.NEAREST),(x+34,248),sprite.resize((192,132),Image.Resampling.NEAREST))
sheet.save(out/'desk-comparison.png')

sheet=Image.new('RGB',(960,390),'#e6e6df');draw=ImageDraw.Draw(sheet)
draw.text((14,10),'FLOOR / 3 x 3 REPEAT AT 2x / NO SEAM REPAIR / NOT ACCEPTED',font=font,fill='#222222')
original=Image.open(Path(__file__).resolve().parents[2]/'art-tests/expedition/art/school/floor-v1.png').convert('RGB')
for index,(label,image) in enumerate([('Current floor',original),('Denoise 0.25',generated('school_floor_i2i_v2')),('Denoise 0.55',generated('school_floor_i2i_v3'))]):
    tile=image.resize((48,48),Image.Resampling.NEAREST)
    if index==1: tile.save(out/'floor-i2i-v2-48x48.png')
    repeat=Image.new('RGB',(144,144))
    for y in range(3):
        for x in range(3):repeat.paste(tile,(48*x,48*y))
    draw.text((index*320+16,46),label,font=font,fill='#222222')
    sheet.paste(repeat.resize((288,288),Image.Resampling.NEAREST),(index*320+16,78))
sheet.save(out/'floor-repeat-comparison.png')
if (base/'logs/school_desk_i2i_v6-validation.json').exists():
    sheet=Image.new('RGB',(960,440),'#e6e6df');draw=ImageDraw.Draw(sheet)
    draw.text((14,10),'DETAILED REFERENCE / LOCAL IMAGE-TO-IMAGE / SINGLE DESK STUDY',font=font,fill='#222222')
    images=[('Existing game asset as reference',Image.open(base/'input/school-desk-detailed-reference-v6.png').convert('RGB')),
            ('Local result / denoise 0.50 / LoRA 0.35',generated('school_desk_i2i_v6'))]
    for index,(label,image) in enumerate(images):
        draw.text((index*480+10,44),label,font=font,fill='#222222')
        sheet.paste(image.resize((460,368)),(index*480+10,70))
    sheet.save(out/'detailed-reference-comparison.png')
records=[]
for path in sorted((base/'logs').glob('school_*_i2i_*-validation.json')):
    report=json.loads(path.read_text())
    graph=json.loads((base/'workflows'/f"{report['workflow']}_api.json").read_text())
    reference=base/'input'/graph['5']['inputs']['image']
    samples=[list(map(float,item['gpu'].split(','))) for item in report['gpu_samples']]
    records.append({'workflow':report['workflow'],'success':report['status']['status_str']=='success',
                    'seconds':report['wall_seconds'],'max_sampled_celsius':max(v[0] for v in samples),
                    'max_sampled_whole_gpu_mib':max(v[1] for v in samples),
                    'reference':str(reference),'reference_sha256':hashlib.sha256(reference.read_bytes()).hexdigest(),
                    'prompt':graph['3']['inputs']['text'],'sampler':graph['6']['inputs'],
                    'lora':graph['2']['inputs'],'outputs':report['outputs']})
(base/'logs/i2i-study-summary.json').write_text(json.dumps({'records':records,'production_assets_changed':False,
    'note':'v2-v4 desk use primitive reference; v5 has undersized detailed reference; v6 fixes framing; v7 is a masked drawer study with separately validated protected-pixel composition. Different groups are not a controlled single-variable comparison.'},indent=2),encoding='utf-8')
print(out)
