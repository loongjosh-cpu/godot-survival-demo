"""Prepare a single local native-node window sample without changing installation settings."""
from pathlib import Path
import json

base=Path('D:/AI-Art/ComfyUI')
name='school_outdoor_window_v1'
graph=json.loads((base/'workflows/school_outdoor_door_v1_api.json').read_text())
prompt='Architectural front elevation of one wide rectangular old school classroom window, two equal side by side glazed wooden casements, each casement divided into two rectangular glass panes, thin muted grey brown painted timber frame, restrained paint wear, clear dark desaturated blue grey glass with faint uneven reflections, narrow stone sill, complete window outer frame, horizontal width twice the height, orthographic straight front view, flat diffuse daylight, believable fine wood and glass material detail, isolated on plain pale ivory background, no surrounding wall'
negative='perspective, isometric, angled view, open casement, room interior, house, whole building, doors, multiple separate windows, arch, shutters, curtains, flower box, plants, brick wall, people, lettering, sign, watermark, bright blue glass, bright reflections, strong shadows, glossy plastic, flat vector illustration'
graph['3']['inputs']['text']=prompt;graph['4']['inputs']['text']=negative
graph['5']['inputs'].update(width=1024,height=512)
graph['6']['inputs'].update(seed=11052029,steps=26,cfg=6.0)
graph['8']['inputs']['filename_prefix']='local-test/entrance/'+name
(base/'workflows'/f'{name}_api.json').write_text(json.dumps(graph,indent=2),encoding='utf-8')
ui=json.loads((base/'workflows/school_outdoor_door_v1.json').read_text())
for node in ui['nodes']:
    key=str(node['id'])
    if key in ('3','4'):node['widgets_values']=[graph[key]['inputs']['text']]
    elif key=='5':node['widgets_values']=[1024,512,1]
    elif key=='6':node['widgets_values']=[11052029,'fixed',26,6.0,'euler','normal',1.0]
    elif key=='8':node['widgets_values']=['local-test/entrance/'+name]
for folder in ['workflows','user/default/workflows']:
    (base/folder/f'{name}.json').write_text(json.dumps(ui,indent=2),encoding='utf-8')
spec={'source_pixels':[1024,512],'world_openings':[64,28],'export_canvas_pixels':[192,84],
      'camera':'front orthographic, same facade as existing door','states':'closed static only',
      'palette':'grey brown timber, muted blue grey glass, neutral plaster',
      'constraints':['uniform fit without stretching','retain all original window positions','no new opening or collision','normal gameplay camera verification'],
      'prompt':prompt,'negative':negative,'new_models':False}
(base/'logs/window-study-spec.json').write_text(json.dumps(spec,indent=2),encoding='utf-8')
print('Prepared one 1024x512 window; fit into original 64x28 world opening.')
