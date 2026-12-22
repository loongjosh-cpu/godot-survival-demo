"""Native-pixel crops of actual engine captures, without synthetic scene rendering."""
from pathlib import Path
import json
from PIL import Image,ImageDraw,ImageFont,ImageChops

out=Path('D:/AI-Art/ComfyUI/output/desk-density-study-v1')
data=json.loads((out/'engine-validation.json').read_text())
assert data['failed']==0
assert len({tuple(item['camera']) for item in data['results']})==1
assert len({tuple(item['position']) for item in data['results']})==1
assert len({tuple(item['collider_world']) for item in data['results']})==1
assert all(item['foot_error']==[0,0] for item in data['results'])
font=ImageFont.truetype('C:/Windows/Fonts/arial.ttf',16)
small=ImageFont.truetype('C:/Windows/Fonts/arial.ttf',13)
# Identical 352x256 crops from 960x540 screenshots; no resampling.
crop=(352,136,704,392)
def panel(entries,title,filename,columns=3):
    rows=(len(entries)+columns-1)//columns
    sheet=Image.new('RGB',(columns*368,rows*300+48),'#e5e5dc')
    draw=ImageDraw.Draw(sheet);draw.text((12,12),title,font=font,fill='#222222')
    for index,(name,label) in enumerate(entries):
        x=(index%columns)*368+8;y=(index//columns)*300+48
        draw.text((x,y),label,font=font,fill='#222222')
        image=Image.open(out/f'{name}.png').convert('RGB')
        assert image.size==(960,540)
        sheet.paste(image.crop(crop),(x,y+28))
    sheet.save(out/filename)
panel([('original','Existing demo desk'),('low-1.0','Prior export: 35 x 32 source body'),('dense-1.0','Same world size: 140 x 128 source body')],
      'SAME CAMERA / SAME WORLD SIZE / NATIVE SCREENSHOT PIXELS','same-size-comparison.png')
entries=[]
for prefix,label in [('low','Low-density export'),('dense','Retained source detail')]:
    for factor,size in [('1.0','35 x 32'),('1.25','43.75 x 40'),('1.5','52.5 x 48')]:
        entries.append((f'{prefix}-{factor}',f'{label}: {factor}x / {size} world'))
panel(entries,'TEXTURE DENSITY vs OBJECT SIZE / IDENTICAL CAMERA AND COLLISION','density-size-matrix.png')
panel([(f'dense-open-{factor}',f'Retained detail, open: {factor}x') for factor in ['1.0','1.25','1.5']],
      'REAL OPEN CONTAINER SESSION / UNCHANGED FOOT ANCHOR','open-size-comparison.png')
original=Image.open(out/'original.png').convert('RGB')
diffs={}
for item in data['results']:
    image=Image.open(out/f"{item['name']}.png").convert('RGB')
    bounds=ImageChops.difference(original,image).getbbox()
    if bounds:
        assert bounds[0]>=470 and bounds[1]>=150 and bounds[2]<=590 and bounds[3]<=275, 'Unexpected background/player change: '+item['name']
    diffs[item['name']]=bounds
summary={'camera_and_position_identical':True,'collision_identical':True,'foot_errors_zero':True,'crop':crop,'crop_resampled':False,
         'differences_from_original_bounds':diffs,
         'results':[{'name':item['name'],'world_body':item['body_world'],'other_collision_overlap_count':len(item['other_collision_overlaps']),
                     'horizontal_graphic_overhang_per_side':max(0,(item['body_world'][0]-24)/2)} for item in data['results']],
         'note':'Zero other collision overlap at this desk does not certify whole-school path clearance or larger-size interaction validity. Display multipliers are experiments, not approved production sizes.'}
(out/'comparison-validation.json').write_text(json.dumps(summary,indent=2),encoding='utf-8')
print(json.dumps(summary,indent=2))
