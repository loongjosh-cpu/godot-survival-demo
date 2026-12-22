"""Prepare masked drawer study using the accepted-for-study v6 body; no game overwrite."""
from pathlib import Path
import json
from PIL import Image, ImageDraw
from review_comfy_i2i import extract, generated
import setup_local_comfy as setup

base=setup.base
workspace=Path(__file__).resolve().parents[2]
closed=generated('school_desk_i2i_v6')
# Flood-fill retains internal negative space only if connected to the background.
# Recover source-resolution alpha using the same conservative cream threshold.
from collections import deque
def alpha_source(image):
    result=image.convert('RGBA'); pixels=result.load(); w,h=result.size
    background=image.getpixel((0,0)); pending=deque([(0,0)]); visited=set()
    while pending:
        x,y=pending.popleft()
        if (x,y) in visited or not (0<=x<w and 0<=y<h): continue
        visited.add((x,y)); color=pixels[x,y]
        if max(abs(color[i]-background[i]) for i in range(3))>35: continue
        pixels[x,y]=(0,0,0,0)
        pending.extend(((x-1,y),(x+1,y),(x,y-1),(x,y+1)))
    return result

alpha=alpha_source(closed)
bounds=alpha.getbbox()
original=Image.open(workspace/'art-tests/expedition/art/school/container-desk-closed-v1.png').convert('RGBA')
opened=Image.open(workspace/'art-tests/expedition/art/school/container-desk-open-v1.png').convert('RGBA')
body=original.getbbox()
scale=min((bounds[2]-bounds[0])/(body[2]-body[0]),(bounds[3]-bounds[1])/(body[3]-body[1]))
# Only the existing open drawer region is used as a geometric guide; no new action.
source_box=(32,37,113,77)
target=(round(bounds[0]+(source_box[0]-body[0])*scale),round(bounds[1]+(source_box[1]-body[1])*scale),
        round(bounds[0]+(source_box[2]-body[0])*scale),round(bounds[1]+(source_box[3]-body[1])*scale))
guide=closed.copy()
patch=opened.crop(source_box)
patch=patch.resize((target[2]-target[0],target[3]-target[1]),Image.Resampling.NEAREST)
guide.paste(patch,target[:2],patch)
mask=Image.new('L',closed.size)
ImageDraw.Draw(mask).rectangle((target[0],target[1],target[2]-1,target[3]-1),fill=255)
rgba=guide.convert('RGBA')
rgba.putalpha(mask.point(lambda value:255-value))
rgba.save(base/'input/school-desk-open-guide-v7.png')
mask.save(base/'input/school-desk-edit-mask-v7.png')
alpha.save(base/'input/school-desk-closed-alpha-v6.png')
guide.save(base/'input/school-desk-open-guide-preview-v7.png')
graph=json.loads((base/'workflows/school_desk_i2i_v6_api.json').read_text())
graph['5']['inputs']['image']='school-desk-open-guide-v7.png'
graph['10']={'class_type':'SetLatentNoiseMask','inputs':{'samples':['9',0],'mask':['5',1]}}
graph['6']['inputs'].update(latent_image=['10',0],denoise=.46,seed=3430938205)
graph['3']['inputs']['text']='pixel art, old school student desk, one front drawer pulled open toward viewer, visible dark interior, horizontal drawer front with handle, muted olive green steel, warm brown wooden tabletop, consistent front orthographic game sprite, no items inside drawer, isolated ivory background'
graph['8']['inputs']['filename_prefix']='local-test/desk-pair/school_desk_open_v7'
name='school_desk_i2i_v7'
(base/'workflows'/f'{name}_api.json').write_text(json.dumps(graph,indent=2),encoding='utf-8')
ui=json.dumps(setup.ui_graph(graph),indent=2)
for directory in ('workflows','user/default/workflows'):
    (base/directory/f'{name}.json').write_text(ui,encoding='utf-8')
(base/'logs/desk-pair-preparation.json').write_text(json.dumps({'closed_bounds':bounds,'original_bounds':body,'edit_box':target,'scale':scale,'note':'Open guide uses original opening geometry. Final composition must restore all pixels outside the edit mask from the closed body.'},indent=2),encoding='utf-8')
print('Prepared masked drawer study:',target)
