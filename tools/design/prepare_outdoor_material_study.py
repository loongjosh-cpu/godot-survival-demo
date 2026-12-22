"""Native local texture studies; source pixels remain separate from world units."""
import json
from pathlib import Path
import setup_local_comfy as setup

base=setup.base
shared='top down orthographic ground material texture, fine detailed pixel game environment art, natural believable material, small irregular details, restrained contrast, neutral overcast daylight, evenly lit flat surface filling the entire image, '
subjects={
 'concrete':'weathered light warm gray poured concrete school walkway, fine sand aggregate, subtle hairline cracks and faint worn patches, broad continuous concrete surface, no tiles, no paving blocks, no regular joints',
 'asphalt':'aged charcoal gray asphalt school service road, tiny stone aggregate, restrained worn patches, occasional subtle fine cracks, broad continuous flat tarmac, no lane paint',
 'grass':'ordinary slightly neglected school lawn, mixed medium olive and fresh green grass with small dry straw patches and occasional earth showing, fine uneven short grass tufts, small blades, subtle mottled variation, continuous flat ground',
}
for index,(kind,subject) in enumerate(subjects.items()):
    name=f'school_outdoor_{kind}_v1'
    graph=setup.workflow(shared+subject,'local-test/outdoor-materials/'+name)
    graph['2']['inputs'].update(strength_model=.18,strength_clip=.18)
    graph['4']['inputs']['text']='perspective, isometric, horizon, building, wall, furniture, object, vehicle, people, tree, flowers, street signs, text, watermark, arrow, painted markings, square tiles, grid, mosaic, raised blocks, hard shadows, directional lighting, glare, lens blur, shallow depth of field, highly saturated colors, large isolated patches'
    graph['5']['inputs'].update(width=768,height=768)
    graph['6']['inputs'].update(seed=105112026+index,steps=24,cfg=5.5,sampler_name='dpmpp_2m',scheduler='karras')
    (base/'workflows'/f'{name}_api.json').write_text(json.dumps(graph,indent=2),encoding='utf-8')
    ui=json.dumps(setup.ui_graph(graph),indent=2)
    for folder in ['workflows','user/default/workflows']:
        (base/folder/f'{name}.json').write_text(ui,encoding='utf-8')
(base/'logs/outdoor-material-spec-v1.json').write_text(json.dumps({
 'purpose':'Outdoor material study, not bulk replacement or approved final art',
 'view':'top-down ground, slight top-down furniture/character unchanged',
 'source_size':[768,768],'planned_export':[256,256],'world_repeat':[96,96],
 'style':'Fine textured pixel clusters consistent with existing character; neutral concrete, charcoal asphalt, natural green lawn; no coarse square grid or arrows',
 'acceptance':['material identity at normal camera','3x3 repeat and seams','quiet ground compared with actor','shared palette and restrained contrast','curb and soft lawn transitions','existing geometry, collision, patrol and UI remain unchanged'],
 'model':'existing local SDXL base + Pixel Art XL 0.18','new_downloads':False,
},indent=2),encoding='utf-8')
print('Prepared three 768px native local material studies, Pixel Art XL strength 0.18.')

# Baseline without style LoRA: v1 hallucinated courses of bricks / lawn stripes.
simple={
 'concrete':'Seamless texture of an unbroken gray concrete surface, directly overhead material scan, fine cement and sand grain, tiny pores, subtle weathering, evenly lit flat continuous surface.',
 'asphalt':'Seamless texture of dark gray asphalt, rough fine tarmac stone aggregate, continuous unbroken surface, directly overhead material scan, diffuse even lighting.',
 'grass':'Seamless texture of natural short grass seen from directly overhead, fine small blades in varied directions, some dry grass and traces of brown earth, naturally uneven ordinary lawn, diffuse daylight.',
}
for index,(kind,prompt) in enumerate(simple.items()):
    name=f'school_outdoor_{kind}_v2'
    graph=setup.workflow(prompt,'local-test/outdoor-materials/'+name)
    graph['2']['inputs'].update(strength_model=0.0,strength_clip=0.0)
    graph['4']['inputs']['text']='brick, brickwork, blocks, tile, paving stone, wall, stripes, rows, grid, seams, border, edge, carpet, fabric, horizon, perspective, isometric, object, building, people, vehicle, road markings, arrows, text, watermark, cast shadow, vignette'
    graph['5']['inputs'].update(width=1024,height=1024)
    graph['6']['inputs'].update(seed=105112026+index,steps=24,cfg=6.0,sampler_name='euler',scheduler='normal')
    (base/'workflows'/f'{name}_api.json').write_text(json.dumps(graph,indent=2),encoding='utf-8')
    ui=json.dumps(setup.ui_graph(graph),indent=2)
    for folder in ['workflows','user/default/workflows']:
        (base/folder/f'{name}.json').write_text(ui,encoding='utf-8')
print('Prepared three neutral 1024px base-model controls, no LoRA style weight.')
(base/'logs/outdoor-material-spec-v1.json').write_text(json.dumps({
 'purpose':'Outdoor material sample, not a production replacement',
 'v1':{'size':[768,768],'lora_strength':.18,'assessment':'rejected: brick courses and striped grass'},
 'v2':{'size':[1024,1024],'lora_strength':0,'sampler':'euler','steps':24,'cfg':6.0,'selected_for_engine_study':True},
 'export_pixels':[256,256],'world_repeat':[96,96],'runtime_atlas':[1024,1024],'atlas_world_repeat':[384,384],
 'view':'top-down material surface; existing character and building projection unchanged',
 'acceptance':['normal-camera material identity','3x3 repeat and boundary check','quiet ground beside character','coherent palette','curb and grass transition','geometry and gameplay unchanged'],
 'new_downloads':False,'paid_api':False,
},indent=2),encoding='utf-8')
