"""One native local SDXL metal door; existing landmarks remain deterministic composites."""
from pathlib import Path
import json

base=Path('D:/AI-Art/ComfyUI');name='school_outdoor_metaldoor_v1'
graph=json.loads((base/'workflows/school_outdoor_door_v1_api.json').read_text())
prompt='Architectural material plate of a closed pair of grey painted steel institutional service doors, two plain rectangular door leaves, narrow metal frame, small upper rectangular dark frosted glass panes, modest handles, restrained scuffed paint, believable subtle metal surface detail, straight front elevation, orthographic, flat diffuse daylight, complete doors from lintel to flush bottom threshold, isolated on plain pale ivory background, no surroundings'
negative='perspective, isometric, angled view, open door, stairs, steps, ramp, floor, pavement, people, lettering, warning signs, numbers, logos, whole building, timber, ornate, arch, strong shadows, shiny chrome, bright saturated colors, vector blocks, cartoon, watermark'
graph['3']['inputs']['text']=prompt;graph['4']['inputs']['text']=negative
graph['5']['inputs'].update(width=1024,height=768)
graph['6']['inputs'].update(seed=11092026,steps=26,cfg=6.0)
graph['8']['inputs']['filename_prefix']='local-test/annex/'+name
(base/'workflows'/f'{name}_api.json').write_text(json.dumps(graph,indent=2),encoding='utf-8')
ui=json.loads((base/'workflows/school_outdoor_door_v1.json').read_text())
for node in ui['nodes']:
    key=str(node['id'])
    if key in ('3','4'):node['widgets_values']=[graph[key]['inputs']['text']]
    elif key=='5':node['widgets_values']=[1024,768,1]
    elif key=='6':node['widgets_values']=[11092026,'fixed',26,6.0,'euler','normal',1.0]
    elif key=='8':node['widgets_values']=['local-test/annex/'+name]
for folder in ['workflows','user/default/workflows']:
    (base/folder/f'{name}.json').write_text(json.dumps(ui,indent=2),encoding='utf-8')
spec={'camera':'front elevation matching original landmark sprites','density':3,
      'landmarks':{'canteen':{'world_canvas':[240,64],'source':[720,192],'anchor_world':[120,64]},
                   'loading':{'world_canvas':[120,132],'source':[360,396],'anchor_world':[60,96],'note':'top and original anchor unchanged; extend bottom 36 world units inside building to align original east-side door'},
                   'gym':{'world_canvas':[160,144],'source':[480,432],'anchor_world':[80,144],'door_local_rect':[6,60,36,72]},
                   'vents':{'world_canvas':[64,128],'source':[192,384],'anchor_world':[32,128]}},
      'acceptance':['all original landmarks retained','doors align existing portal facade rectangles','no new obstacles or searchable crates','aprons use same terrain phase','normal front/side gameplay camera','all actual annex entries and returns'],
      'new_models':False,'prompt':prompt,'negative':negative}
(base/'logs/annex-material-spec.json').write_text(json.dumps(spec,indent=2),encoding='utf-8')
print('Prepared one metal door and explicit landmark export/anchor specifications.')
