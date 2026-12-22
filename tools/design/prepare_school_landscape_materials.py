"""Two native local SDXL textures; no new model or custom node."""
from pathlib import Path
import json
base=Path('D:/AI-Art/ComfyUI')
descriptions={
 'school_outdoor_roof_v1':('Seamless top down material texture of aged grey galvanized standing seam metal roofing, long narrow straight parallel folded seams, fine dull zinc grain, slight subtle weathering, restrained grey green patina, flat even diffuse lighting, roofing fills the entire image, no perspective','building, walls, windows, doors, house, full roof silhouette, roof edge, gutter, sky, trees, people, objects, tiles, bricks, square grid, lettering, logos, hard shadow, shiny chrome',11092027),
 'school_outdoor_grass_v3':('Seamless top down ground material texture of short slightly dry school campus lawn, small fine grass blades with varied direction, natural irregular sparse earth flecks, muted olive green and straw green, subtle uneven density, flat diffuse daylight, grass fills the entire image, fine believable texture','landscape scene, horizon, perspective, tall grass, long repeated tufts, parallel stripes, regular rows, flower, bush, tree, object, brick, tiles, grid, very bright green, big bare patches, letters, watermark, hard shadows',11092028)}
for name,(prompt,negative,seed) in descriptions.items():
    graph=json.loads((base/'workflows/school_outdoor_door_v1_api.json').read_text())
    graph['3']['inputs']['text']=prompt;graph['4']['inputs']['text']=negative
    graph['5']['inputs'].update(width=1024,height=1024)
    graph['6']['inputs'].update(seed=seed,steps=26,cfg=6.0)
    graph['8']['inputs']['filename_prefix']='local-test/landscape/'+name
    (base/'workflows'/f'{name}_api.json').write_text(json.dumps(graph,indent=2),encoding='utf-8')
    ui=json.loads((base/'workflows/school_outdoor_door_v1.json').read_text())
    for node in ui['nodes']:
        key=str(node['id'])
        if key in ('3','4'):node['widgets_values']=[graph[key]['inputs']['text']]
        elif key=='5':node['widgets_values']=[1024,1024,1]
        elif key=='6':node['widgets_values']=[seed,'fixed',26,6.0,'euler','normal',1.0]
        elif key=='8':node['widgets_values']=['local-test/landscape/'+name]
    for folder in ['workflows','user/default/workflows']:
        (base/folder/f'{name}.json').write_text(json.dumps(ui,indent=2),encoding='utf-8')
(base/'logs/landscape-material-spec.json').write_text(json.dumps({'source_pixels':[1024,1024],'grass_export_pixels':[2048,2048],'grass_world_repeat':768,'roof_export_pixels':[1024,1024],'roof_world_repeat':384,'density':2048/768,'acceptance':['five original building footprints unchanged','existing facade and landmarks retained','normal camera and explicit review overview','lower small-scale grass repetition without upscaling source detail','no new props or collision or path markers'],'prompts':descriptions,'new_models':False},indent=2),encoding='utf-8')
print('Prepared one roof surface and one grass variation, explicit source/display density.')
