"""One local soil texture; foliage and shelter reuse existing reviewed project assets."""
from pathlib import Path
import json
base=Path('D:/AI-Art/ComfyUI');name='school_outdoor_soil_v1'
graph=json.loads((base/'workflows/school_outdoor_door_v1_api.json').read_text())
prompt='Seamless top down material texture of dark brown garden topsoil in a school planting bed, fine loose earth granules, tiny organic particles and occasional very small stones, subtle natural variation, flat diffuse daylight, earth surface fills entire image, fine believable ground texture'
negative='landscape, horizon, perspective, plants, leaves, grass, roots, flowers, whole planter, pot, container, big rocks, deep furrows, repeated rows, brick, tiles, grid, bright highlights, hard shadows, text, watermark'
graph['3']['inputs']['text']=prompt;graph['4']['inputs']['text']=negative
graph['5']['inputs'].update(width=1024,height=1024)
graph['6']['inputs'].update(seed=11092030,steps=26,cfg=6.0)
graph['8']['inputs']['filename_prefix']='local-test/garden/'+name
(base/'workflows'/f'{name}_api.json').write_text(json.dumps(graph,indent=2),encoding='utf-8')
ui=json.loads((base/'workflows/school_outdoor_door_v1.json').read_text())
for node in ui['nodes']:
    key=str(node['id'])
    if key in ('3','4'):node['widgets_values']=[graph[key]['inputs']['text']]
    elif key=='5':node['widgets_values']=[1024,1024,1]
    elif key=='6':node['widgets_values']=[11092030,'fixed',26,6.0,'euler','normal',1.0]
    elif key=='8':node['widgets_values']=['local-test/garden/'+name]
for folder in ['workflows','user/default/workflows']:
    (base/folder/f'{name}.json').write_text(json.dumps(ui,indent=2),encoding='utf-8')
(base/'logs/garden-material-spec.json').write_text(json.dumps({'source_pixels':[1024,1024],'planter_footprint_world':[288,144],'planter_canvas_world':[288,164],'planter_source_pixels':[864,492],'planter_offset_world':[0,-20],'planter_variants':4,'shelter_footprint_world':[216,360],'shelter_canvas_world':[216,392],'shelter_source_pixels':[648,1176],'shelter_offset_world':[0,-32],'density':3,'foliage_source':'existing atrium-planter-v1.png, cropped vegetation only','shelter_source':'existing roof-metal and facade stone materials','acceptance':['same five Node2D props and exact footprints','same original blocking and path clearance','same per-pixel wall/radius visibility mask','front/back/left/right normal camera','no new gathering or vehicle interaction'],'prompt':prompt,'negative':negative,'new_models':False},indent=2),encoding='utf-8')
print('Prepared one topsoil material and explicit garden/shelter canvas specifications.')
