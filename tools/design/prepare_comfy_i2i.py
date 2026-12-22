"""Prepare reference-guided local art studies; never changes runtime game assets."""
from pathlib import Path
import json, xml.etree.ElementTree as ET
from PIL import Image, ImageDraw
import setup_local_comfy as setup

workspace=Path(__file__).resolve().parents[2]
base=setup.base
source=workspace/'art-tests/expedition/art/school/material-study/desk.svg'
tree=ET.parse(source).getroot()
desk=Image.new('RGBA',(96,66))
draw=ImageDraw.Draw(desk)
for node in tree:
    assert node.tag.endswith('rect'), 'Renderer only supports this reference SVG rect geometry'
    x,y,w,h=[int(node.get(key,'0')) for key in ('x','y','width','height')]
    draw.rectangle((x,y,x+w-1,y+h-1),fill=node.get('fill'))
reference=Image.new('RGB',(768,512),'#f5f3e9')
enlarged=desk.resize((576,396),Image.Resampling.NEAREST)
reference.paste(enlarged,(96,58),enlarged)
reference.save(base/'input/school-desk-reference-v2.png')
single=Image.open(workspace/'art-tests/expedition/art/school/container-desk-closed-v1.png').convert('RGBA')
single=single.crop(single.getbbox())
single.thumbnail((448,368),Image.Resampling.NEAREST)
single_reference=Image.new('RGB',(640,512),'#f5f3e9')
single_reference.paste(single,((640-single.width)//2,(512-single.height)//2),single)
single_reference.save(base/'input/school-desk-detailed-reference-v5.png')
factor=min(448/single.width,368/single.height)
single_large=single.resize((round(single.width*factor),round(single.height*factor)),Image.Resampling.NEAREST)
single_reference_large=Image.new('RGB',(640,512),'#f5f3e9')
single_reference_large.paste(single_large,((640-single_large.width)//2,(512-single_large.height)//2),single_large)
single_reference_large.save(base/'input/school-desk-detailed-reference-v6.png')
floor=Image.open(workspace/'art-tests/expedition/art/school/floor-v1.png').convert('RGB')
floor.resize((512,512),Image.Resampling.NEAREST).save(base/'input/school-floor-reference-v2.png')
specs=[
 ('school_desk_i2i_v2','school-desk-reference-v2.png',.24,'pixel art, front facing two pupil wooden school desk, exactly two chairs behind the desk, two open books on the tabletop, horizontal straight front edge, top and front visible, orthographic RPG game furniture sprite, muted brown wood and gray green steel, subtle wood grain, readable simple silhouette, isolated on plain ivory background'),
 ('school_desk_i2i_v3','school-desk-reference-v2.png',.38,'pixel art, front facing two pupil wooden school desk, exactly two chairs behind the desk, two open books on the tabletop, horizontal straight front edge, top and front visible, orthographic RPG game furniture sprite, muted brown wood and gray green steel, subtle wood grain, readable simple silhouette, isolated on plain ivory background'),
 ('school_floor_i2i_v2','school-floor-reference-v2.png',.25,'pixel art texture, perfectly flat top down gray green old school floor, four square tiles, thin straight grout lines, restrained fine stone grain, subtle wear, low contrast, uniform lighting, orthographic flat surface'),
]
specs += [
    ('school_desk_i2i_v4',specs[1][1],.68,specs[1][3]),
    ('school_floor_i2i_v3',specs[2][1],.55,specs[2][3]),
    ('school_desk_i2i_v5','school-desk-detailed-reference-v5.png',.50,'pixel art, single old school student desk, horizontal wooden tabletop, gray green metal legs, closed front drawer, slightly top down front orthographic RPG game furniture sprite, subtle warm brown wood grain, gentle wear, restrained contrast, isolated on plain ivory background, whole object'),
]
specs.append(('school_desk_i2i_v6','school-desk-detailed-reference-v6.png',.50,specs[-1][3]))
for name,image,denoise,prompt in specs:
    graph=setup.workflow(prompt,'local-test/i2i/'+name)
    graph['2']['inputs'].update(strength_model=.65,strength_clip=.65)
    if name.endswith(('_v5','_v6')): graph['2']['inputs'].update(strength_model=.35,strength_clip=.35)
    graph['4']['inputs']['text']+=', isometric, diagonal edges, dramatic lighting, raised tiles, pedestal, chunky blocks, excessive scratches, room, wall, extra furniture'
    graph['5']={'class_type':'LoadImage','inputs':{'image':image}}
    graph['9']={'class_type':'VAEEncode','inputs':{'pixels':['5',0],'vae':['1',2]}}
    graph['6']['inputs'].update(latent_image=['9',0],denoise=denoise,steps=18,cfg=5.0)
    (base/'workflows'/f'{name}_api.json').write_text(json.dumps(graph,indent=2),encoding='utf-8')
    ui=json.dumps(setup.ui_graph(graph),indent=2)
    (base/'workflows'/f'{name}.json').write_text(ui,encoding='utf-8')
    (base/'user/default/workflows'/f'{name}.json').write_text(ui,encoding='utf-8')
print(f'Prepared {len(specs)} native image-to-image studies; reference geometry unchanged, no new models.')
