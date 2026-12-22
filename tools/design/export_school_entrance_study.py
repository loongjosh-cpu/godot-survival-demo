from pathlib import Path
import json,hashlib
import numpy as np
from PIL import Image,ImageDraw,ImageFont,ImageEnhance
from material_processing import periodic_component

base=Path('D:/AI-Art/ComfyUI')
out=base/'output/school-entrance-study-v1';out.mkdir(exist_ok=True)
def generated(name):
    report=json.loads((base/'logs'/f'{name}-validation.json').read_text())
    assert report['status']['status_str']=='success'
    entry=report['outputs']['8']['images'][0]
    path=base/'output'/entry['subfolder']/entry['filename']
    return Image.open(path).convert('RGB'),path
plaster,plaster_source=generated('school_outdoor_plaster_v1')
pixels=periodic_component(np.asarray(plaster,dtype=float))
delta=pixels-pixels.mean(axis=(0,1))
delta*=min(1,7/max(float((pixels@np.array([.2126,.7152,.0722])).std()),.01))
pixels=np.clip(delta+np.array([169,164,151]),0,255)
tile=Image.fromarray(np.rint(pixels).astype('uint8')).resize((256,256),Image.Resampling.LANCZOS)
p=np.asarray(tile,dtype=float).copy()
for offset in range(6):
    weight=(1-offset/6)**2
    middle=(p[:,offset]+p[:,-1-offset])/2
    p[:,offset]=(1-weight)*p[:,offset]+weight*middle;p[:,-1-offset]=(1-weight)*p[:,-1-offset]+weight*middle
for offset in range(6):
    weight=(1-offset/6)**2
    middle=(p[offset]+p[-1-offset])/2
    p[offset]=(1-weight)*p[offset]+weight*middle;p[-1-offset]=(1-weight)*p[-1-offset]+weight*middle
tile=Image.fromarray(np.rint(p).clip(0,255).astype('uint8'));tile.save(out/'plaster.png')
# Shared world geometry: exactly the existing 240x96 facade canvas and foot line.
scale=3
canvas=Image.new('RGBA',(720,288))
wall=tile.resize((288,288),Image.Resampling.LANCZOS).convert('RGBA')
def texture_rect(box,brightness=1):
    region=Image.new('RGBA',(box[2]-box[0],box[3]-box[1]))
    source=ImageEnhance.Brightness(wall).enhance(brightness)
    for y in range(0,region.height,288):
        for x in range(0,region.width,288):region.paste(source,(x,y))
    canvas.paste(region,box[:2])
texture_rect((0,126,720,288))
texture_rect((36,120,684,144),1.10)
for x in (60,585):
    texture_rect((x,132,x+75,288),1.08)
    ImageDraw.Draw(canvas).rectangle((x+69,132,x+74,287),fill=(120,117,108,255))
door,door_source=generated('school_outdoor_door_v1')
# Visually inspected crop removes generated stone steps and pavement; the game
# retains its flat existing transition, not an invented staircase.
door_crop=(104,112,920,680)
door=door.crop(door_crop).convert('RGBA')
factor=min(90*scale/door.width,50*scale/door.height)
door=door.resize((round(door.width*factor),round(door.height*factor)),Image.Resampling.LANCZOS)
door=ImageEnhance.Color(door).enhance(.78)
canvas.paste(door,((720-door.width)//2,288-door.height),door)
clock,clock_source=generated('school_outdoor_entrance_v1')
clock=clock.crop((516,0,770,252)).convert('RGBA')
clock_mask=Image.new('L',clock.size);ImageDraw.Draw(clock_mask).ellipse((0,0,clock.width-1,clock.height-1),fill=255)
clock.putalpha(clock_mask)
clock=clock.resize((108,108),Image.Resampling.LANCZOS)
canvas.paste(clock,(306,18),clock)
canvas.save(out/'entrance-composite.png')
font=ImageFont.truetype('C:/Windows/Fonts/arial.ttf',16)
sheet=Image.new('RGB',(1250,370),'#e9e6da');draw=ImageDraw.Draw(sheet)
draw.text((14,10),'SCHOOL ENTRANCE / COMPOSITE OF LOCAL GENERATED MATERIALS / SAME 240x96 WORLD CANVAS',font=font,fill='#222222')
sheet.paste(canvas,(20,58),canvas)
draw.text((790,55),'96px world height at 2x screen scale',font=font,fill='#222222')
preview=canvas.resize((480,192),Image.Resampling.NEAREST)
sheet.paste(preview,(750,125),preview)
sheet.save(out/'entrance-inspection.png')
if (out/'after-door.png').exists():
    comparison=Image.new('RGB',(960,626),'#e9e6da')
    labels=ImageDraw.Draw(comparison)
    for index,(name,label) in enumerate([('before-door','BEFORE: generated ground + old entrance'),('after-door','CANDIDATE: generated door / clock / plaster')]):
        y=index*313
        labels.text((12,y+6),label,font=font,fill='#222222')
        # Unscaled crop of the real 960x540 gameplay capture, preserving pixel density.
        comparison.paste(Image.open(out/f'{name}.png').crop((0,0,960,280)),(0,y+30))
    comparison.save(out/'entrance-comparison.png')
report={'world_canvas':[240,96],'source_canvas':list(canvas.size),'density':3,'anchor_world':[120,96],
        'door_crop':door_crop,'door_body_world':[door.width/3,door.height/3],'clock_world_diameter':36,
        'sources':{str(path):hashlib.sha256(path.read_bytes()).hexdigest() for path in [door_source,clock_source,plaster_source]},
        'note':'Composite of generated clock, detailed door and plaster. Rejected full-facade candidates had flat doors. Door crop excludes generated stairs. No original game art is overwritten.'}
(base/'logs/entrance-export-validation.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
print('Exported material-composited entrance, flat threshold, shared 240x96 world canvas.')
