from pathlib import Path
import json
from PIL import Image,ImageDraw,ImageFont
base=Path('D:/AI-Art/ComfyUI')
out=base/'output/outdoor-material-study-v1'
font=ImageFont.truetype('C:/Windows/Fonts/arial.ttf',18)
crop=(176,96,856,420)
sheet=Image.new('RGB',(1392,400),'#e7e4d9');draw=ImageDraw.Draw(sheet)
draw.text((16,10),'ACTUAL GAME CAMERA / IDENTICAL GEOMETRY / CANDIDATE MATERIALS ONLY',font=font,fill='#222222')
for i,(name,title) in enumerate([('before-transition','Previous procedural ground'),('after-transition','Local SDXL material study')]):
    draw.text((i*696+8,44),title,font=font,fill='#222222')
    shot=Image.open(out/f'{name}.png').convert('RGB');assert shot.size==(960,540)
    sheet.paste(shot.crop(crop),(i*696+8,72))
sheet.save(out/'outdoor-comparison.png')
records=[]
for version in (1,2):
    for kind in ('concrete','asphalt','grass'):
        name=f'school_outdoor_{kind}_v{version}'
        report=json.loads((base/'logs'/f'{name}-validation.json').read_text())
        graph=json.loads((base/'workflows'/f'{name}_api.json').read_text())
        measurements=[list(map(float,s['gpu'].split(','))) for s in report['gpu_samples']]
        records.append({'workflow':name,'success':report['status']['status_str']=='success','seconds':report['wall_seconds'],
                        'max_sampled_celsius':max(s[0] for s in measurements),'max_whole_gpu_mib':max(s[1] for s in measurements),
                        'prompt':graph['3']['inputs']['text'],'negative':graph['4']['inputs']['text'],
                        'lora':graph['2']['inputs'],'sampler':graph['6']['inputs'],
                        'assessment':'rejected - structural material errors' if version==1 else 'candidate - engine preview, final style not approved'})
(base/'logs/outdoor-material-study-summary.json').write_text(json.dumps({'records':records,
 'note':'v2 changes prompt/resolution/sampler and LoRA simultaneously; this is a quality iteration, not proof that LoRA alone caused v1 failure.',
 'production_assets_changed':False,'comparison_crop':crop,'comparison_resampled':False},indent=2),encoding='utf-8')
print('Saved native-pixel material comparison and all six generation records.')
