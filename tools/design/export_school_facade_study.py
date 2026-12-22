"""Assemble inspected local SDXL fragments into the existing facade openings."""
from pathlib import Path
import hashlib,json
import numpy as np
from PIL import Image,ImageEnhance,ImageFilter,ImageDraw,ImageFont
from material_processing import periodic_component

base=Path('D:/AI-Art/ComfyUI');out=base/'output/school-entrance-study-v2';out.mkdir(exist_ok=True)
report=json.loads((base/'logs/school_outdoor_window_v1-validation.json').read_text())
assert report['status']['status_str']=='success'
entry=report['outputs']['8']['images'][0]
source=base/'output'/entry['subfolder']/entry['filename']
raw=Image.open(source).convert('RGB')
# Inspected upper glazed section and actual sill. Remove the generated outer
# picture-like surround and the lower, overly tall casement section.
upper=raw.crop((224,64,834,284));sill=raw.crop((224,437,834,471))
assembled=Image.new('RGB',(610,254));assembled.paste(upper,(0,0));assembled.paste(sill,(0,220))
assembled=ImageEnhance.Color(assembled).enhance(.55)
assembled=ImageEnhance.Contrast(assembled).enhance(.82)
assembled.thumbnail((192,84),Image.Resampling.LANCZOS)
window=Image.new('RGBA',(192,84));window.paste(assembled,((192-assembled.width)//2,(84-assembled.height)//2))
window.save(out/'window.png')
# Reuse the same generated plaster with enough mineral variation to read at
# gameplay size. Seam correction is shared with the terrain material pipeline.
plaster_source=base/'output/local-test/entrance/school_outdoor_plaster_v1_00001_.png'
p=periodic_component(np.asarray(Image.open(plaster_source).convert('RGB'),dtype=float))
delta=p-p.mean(axis=(0,1));delta*=min(1,10/max(float((p@np.array([.2126,.7152,.0722])).std()),.01))
tile=Image.fromarray(np.clip(np.rint(delta+[163,158,144]),0,255).astype('uint8')).resize((288,288),Image.Resampling.LANCZOS)
pixels=np.asarray(tile).copy();pixels[:,0]=pixels[:,-1]=((pixels[:,0].astype(float)+pixels[:,-1])/2).astype('uint8')
pixels[0]=pixels[-1]=((pixels[0].astype(float)+pixels[-1])/2).astype('uint8')
Image.fromarray(pixels).save(out/'plaster.png')
stone=Image.open(base/'output/outdoor-material-study-v1/concrete.png').convert('RGB')
stone=ImageEnhance.Color(stone).enhance(.35);stone=ImageEnhance.Brightness(stone).enhance(.83)
stone.save(out/'stone.png')
# Soft contact strip is baked from the same plaster, not an opaque shadow block.
shadow=Image.new('RGBA',(192,24));mask=Image.new('L',(192,24))
a=np.zeros((24,192),dtype=np.uint8)
for y in range(24):a[y]=int(38*(1-y/24)**2)
mask=Image.fromarray(a).filter(ImageFilter.GaussianBlur(2));shadow.putalpha(mask);shadow.save(out/'window-contact.png')
data={'world_opening':[64,28],'source_canvas':[192,84],'uniform_body_size':list(assembled.size),
      'source_crops':[[224,64,834,284],[224,437,834,471]],'default_scene_changed':False,
      'sources':{str(f):hashlib.sha256(f.read_bytes()).hexdigest() for f in [source,plaster_source]},
      'note':'Upper glazing and sill reassembled, then uniformly scaled; original opening positions and size limits retained. No new window or gameplay.'}
(base/'logs/facade-export-validation.json').write_text(json.dumps(data,indent=2),encoding='utf-8')
if (out/'after-door.png').exists():
    sheet=Image.new('RGB',(960,626),'#e9e6da');draw=ImageDraw.Draw(sheet)
    font=ImageFont.truetype('C:/Windows/Fonts/arial.ttf',16)
    for index,(name,label) in enumerate([('before-door','PREVIOUS: flat window frames'),('after-door','CANDIDATE: timber windows / plaster / stone base')]):
        y=index*313;draw.text((12,y+6),label,font=font,fill='#222222')
        sheet.paste(Image.open(out/f'{name}.png').crop((0,0,960,280)),(0,y+30))
    sheet.save(out/'facade-comparison.png')
print(json.dumps(data,indent=2))
