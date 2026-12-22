from pathlib import Path
import json
from PIL import Image
import setup_local_comfy as setup

base=setup.base
original=Image.open(base/'input/school-entrance-original.png').convert('RGBA')
assert original.size==(240,96)
# Recolor only existing guide regions toward the outdoor material palette.
palette={(155,157,128):(163,156,141),(194,192,160):(183,177,161),(209,201,167):(194,186,168),
         (56,77,69):(48,56,52),(146,123,83):(112,91,65),(87,107,91):(65,76,69),
         (212,208,170):(205,198,174)}
guide=original.copy();data=[]
for r,g,b,a in guide.getdata():
    color=palette.get((r,g,b),(r,g,b));data.append((*color,a))
guide.putdata(data)
large=guide.resize((1280,512),Image.Resampling.NEAREST)
reference=Image.new('RGB',large.size,'#ece8dc');reference.paste(large,(0,0),large)
reference.save(base/'input/school-entrance-guide-v1.png')
prompt='front elevation of a modest old school entrance facade, centered round school clock above a pair of brown wooden glazed entrance doors, exactly two tall doors, pale warm gray weathered plaster wall, simple stone door surround, subtle believable plaster and wood grain, restrained aged details, straight horizontal lintel, symmetrical front facing orthographic architectural game asset, flat threshold, isolated on plain pale ivory background, realistic materials, small fine details, no text'
negative='perspective, isometric, angled facade, building side, deep roof, whole building, room interior, people, stairs, steps, ramp, signs, lettering, banners, flowers, trees, street, pavement, rubble, strong shadow, dramatic light, photography lens, fisheye, highly saturated colors, green wall, cartoon blocks, oversized clock, multiple clocks, watermark'
for version,denoise in [(1,.56),(2,.72)]:
    name=f'school_outdoor_entrance_v{version}'
    graph=setup.workflow(prompt,'local-test/entrance/'+name)
    graph['2']['inputs'].update(strength_model=0.0,strength_clip=0.0)
    graph['4']['inputs']['text']=negative
    graph['5']={'class_type':'LoadImage','inputs':{'image':'school-entrance-guide-v1.png'}}
    graph['9']={'class_type':'VAEEncode','inputs':{'pixels':['5',0],'vae':['1',2]}}
    graph['6']['inputs'].update(latent_image=['9',0],denoise=denoise,seed=11052026,steps=24,cfg=5.5,sampler_name='euler',scheduler='normal')
    (base/'workflows'/f'{name}_api.json').write_text(json.dumps(graph,indent=2),encoding='utf-8')
    ui=json.dumps(setup.ui_graph(graph),indent=2)
    for folder in ['workflows','user/default/workflows']:(base/folder/f'{name}.json').write_text(ui,encoding='utf-8')
name='school_outdoor_plaster_v1'
graph=setup.workflow('Seamless material texture of pale warm gray old school exterior plaster, fine mineral surface, faint restrained weathering, tiny imperfections, flat even diffuse lighting, unbroken plaster filling the image.','local-test/entrance/'+name)
graph['2']['inputs'].update(strength_model=0.0,strength_clip=0.0)
graph['4']['inputs']['text']='brick, blocks, tiles, grid, panel seams, decorative pattern, letters, text, pipes, window, door, roof, whole building, object, people, large cracks, rubble, strong shadows, perspective, watermark'
graph['5']['inputs'].update(width=1024,height=1024)
graph['6']['inputs'].update(seed=11052027,steps=24,cfg=6.0,sampler_name='euler',scheduler='normal')
(base/'workflows'/f'{name}_api.json').write_text(json.dumps(graph,indent=2),encoding='utf-8')
ui=json.dumps(setup.ui_graph(graph),indent=2)
for folder in ['workflows','user/default/workflows']:(base/folder/f'{name}.json').write_text(ui,encoding='utf-8')
(base/'logs/entrance-study-spec.json').write_text(json.dumps({'source':'original demo-campus-clock.svg geometry, recolored guide',
 'guide_pixels':[1280,512],'original_world_canvas':[240,96],'planned_texture_pixels':[720,288],
 'scope':'One school south facade / entrance study, original clock location, doors and portals retained',
 'acceptance':['horizontal front view matching original actor','clock remains recognizable','door threshold meets existing concrete without green rectangle','subtle materials coherent with outdoor surfaces','no new geometry collision resources or navigation','normal camera and side approach'],
 'new_models':False,'new_paid_api':False},indent=2),encoding='utf-8')
print('Prepared two reference-guided entrances and one exterior plaster texture.')
name='school_outdoor_door_v1'
graph=setup.workflow('Architectural front elevation texture of a closed double wooden entrance door, exactly two door leaves, old brown timber with visible wood grain and believable restrained wear, upper rectangular glass panes, paired dark metal handles near the centre, simple narrow stone frame, full door from top lintel to bottom threshold, orthographic front facing, flat diffuse daylight, isolated on plain pale ivory background, realistic material detail, no surroundings.','local-test/entrance/'+name)
graph['2']['inputs'].update(strength_model=0.0,strength_clip=0.0)
graph['4']['inputs']['text']='perspective, isometric, angled view, deep room, opening door, stairs, steps, ramp, floor, ground, building roof, many doors, multiple entrances, arch, clock, people, text, sign, watermark, cartoon, flat vector graphic, plain color panels, strong shadows'
graph['5']['inputs'].update(width=1024,height=768)
graph['6']['inputs'].update(seed=11052028,steps=28,cfg=6.5,sampler_name='euler',scheduler='normal')
(base/'workflows'/f'{name}_api.json').write_text(json.dumps(graph,indent=2),encoding='utf-8')
ui=json.dumps(setup.ui_graph(graph),indent=2)
for folder in ['workflows','user/default/workflows']:(base/folder/f'{name}.json').write_text(ui,encoding='utf-8')
print('Prepared separate detailed double-door material fragment for compositing.')
