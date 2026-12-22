"""Compare retained source sampling density without changing logical body size."""
from pathlib import Path
import json, hashlib
from PIL import Image

base=Path('D:/AI-Art/ComfyUI/output/desk-pair-v1')
out=Path('D:/AI-Art/ComfyUI/output/desk-density-study-v1')
out.mkdir(exist_ok=True)
closed=Image.open(base/'closed-source.png').convert('RGBA')
opened=Image.open(base/'open-source.png').convert('RGBA')
a,b=closed.getbbox(),opened.getbbox()
union=(min(a[0],b[0]),min(a[1],b[1]),max(a[2],b[2]),max(a[3],b[3]))
records=[]
for state,image in [('closed',closed),('open',opened)]:
    # Same normalized body rectangle as the existing 35x32 export, but 4 source
    # samples per logical pixel. Both states use one crop and transform.
    body=image.crop(union).resize((140,128),Image.Resampling.NEAREST)
    target=Image.new('RGBA',(172,160));target.paste(body,(16,16))
    path=out/f'dense-{state}.png';target.save(path)
    records.append({'file':str(path),'size':target.size,'bounds':target.getbbox(),'sha256':hashlib.sha256(path.read_bytes()).hexdigest()})
(out/'input-metadata.json').write_text(json.dumps({'source_union':union,'logical_body':[35,32],'density':4,'records':records,
    'note':'Only re-exported retained source pixels. No AI upscaling, no new generation. Shared normalized crop has the same integer aspect rounding as the previous 35x32 export.'},indent=2),encoding='utf-8')
print('Prepared retained-detail pair at identical normalized world dimensions:',out)
