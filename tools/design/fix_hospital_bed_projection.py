"""Correct the north/south bed using a measured orthographic structure reference."""
from pathlib import Path
import sys,json,time,math,hashlib
import numpy as np
from PIL import Image,ImageDraw,ImageEnhance
sys.path.insert(0,str(Path(__file__).resolve().parent))
import build_hospital_art as pipeline
ROOT=pipeline.ROOT;LOCAL=ROOT/'tools/runtime/hospital-sample'
ART=ROOT/'art-tests/expedition/art/hospital/ward-v4';SOURCE=ART/'source'
for p in [ART,SOURCE]:p.mkdir(parents=True,exist_ok=True)
(SOURCE/'.gdignore').touch();pipeline.SOURCE=SOURCE

def reference():
    im=Image.new('RGB',(512,512),'#e7e4db');d=ImageDraw.Draw(im)
    def p(x,y,z):return (round(256+x*5),round(200+(y*.5-z*math.sqrt(3)/2)*5))
    def box(x0,y0,x1,y1,z0,z1,top,front):
        d.polygon([p(x0,y0,z1),p(x1,y0,z1),p(x1,y1,z1),p(x0,y1,z1)],fill=top)
        d.polygon([p(x0,y1,z1),p(x1,y1,z1),p(x1,y1,z0),p(x0,y1,z0)],fill=front)
    for y in [3,68]:
        for x in [-19,16]:box(x,y,x+3,y+3,0,13,'#8c9d8b','#4f6559')
    box(-20,0,20,2,0,28,'#a2b09a','#607e6e')
    box(-20,1,20,72,10,13,'#a2b39e','#5b7869')
    box(-17,3,17,69,13,18,'#d5d6c0','#9da998')
    linen=Image.open(ROOT/'art-tests/expedition/art/hospital/v1/source/bed.png').convert('RGB')
    a=p(-16,22,19);b=p(16,66,19)
    cloth=linen.crop((360,155,592,241)).transpose(Image.Transpose.ROTATE_270).resize((b[0]-a[0],b[1]-a[1]),Image.Resampling.NEAREST)
    im.paste(cloth,a)
    box(-16,22,16,25,18,20,'#bacab2','#8fa795')
    box(-14,5,14,18,18,22,'#e1deca','#acb5a3')
    a=p(-13,6,22);b=p(13,17,22)
    im.paste(linen.crop((151,134,230,235)).resize((b[0]-a[0],b[1]-a[1]),Image.Resampling.NEAREST),a)
    for x in [-20,18]:box(x,20,x+2,59,18,21,'#bac6ad','#789482')
    box(-20,70,20,73,12,22,'#a9b9a0','#6f8a76')
    d.line([p(-19,73,20),p(19,73,20)],fill='#c7cbb1',width=3)
    im.save(LOCAL/'input/bed-projection-reference.png')
    (ART/'projection.json').write_text(json.dumps({'camera_elevation_degrees':30,'projection':'screen_y=world_y*0.5-height*sqrt(3)/2','physical_mattress_length':72,'physical_width':36,'frame_height':13,'mattress_top_height':18,'headboard_height':28,'canvas_world':[48,66],'notes':'Calibrated against existing horizontal sprite top-plane/front-face ratio; collision footprints remain unchanged.'},indent=2))

def generate():
    reference();deadline=time.monotonic()+180
    while True:
        try:pipeline.api('/system_stats');break
        except OSError:
            if time.monotonic()>deadline:raise
            time.sleep(2)
    if (SOURCE/'bed-projection.png').exists():return
    graph=json.loads((LOCAL/'workflows/bed-vertical.json').read_text())
    graph['5']['inputs']['image']='bed-projection-reference.png'
    graph['3']['inputs']['text']='detailed pixel art hospital bed game sprite, north south orientation, pillow at back and footboard at front, LOW slightly elevated orthographic view from SOUTH, camera elevation THIRTY degrees, shortened foreshortened mattress top, clearly visible vertical front face of footboard and steel bed base, visible legs under bed, warm ivory linen and muted sage gray metal, follow reference geometry exactly, complete single isolated bed on uniform warm ivory background, coherent small pixel clusters, soft upper left light'
    graph['4']['inputs']['text']='overhead top down view, flat plan view, long flat mattress, isometric diamond, diagonal bed, perspective vanishing point, extra objects, people, medical device, text, watermark, room, floor, missing legs, cropped object'
    graph['6']['inputs'].update(seed=20113121,denoise=.42,steps=28)
    graph['8']['inputs']['filename_prefix']='ward/bed-projection'
    (LOCAL/'workflows/bed-projection.json').write_text(json.dumps(graph,indent=2))
    start=time.monotonic();job=pipeline.api('/prompt',{'prompt':graph,'client_id':'bed-projection-fix'})
    if job.get('node_errors'):raise RuntimeError(job)
    job_id=job['prompt_id'];print('Queued',job_id,flush=True)
    while time.monotonic()-start<600:
        result=pipeline.api('/history/'+job_id).get(job_id)
        if result:
            if result.get('status',{}).get('status_str')!='success':raise RuntimeError(result)
            info=result['outputs']['8']['images'][0]
            Image.open(LOCAL/'output'/info['subfolder']/info['filename']).save(SOURCE/'bed-projection.png')
            (SOURCE/'generation.json').write_text(json.dumps({'prompt_id':job_id,'seconds':round(time.monotonic()-start,2),'workflow':graph},indent=2));print('Saved projection source',flush=True);return
        time.sleep(2)
    raise TimeoutError('Do not duplicate job '+job_id)

def export():
    im=pipeline.cutout('bed-projection')
    im.thumbnail((80,132),Image.Resampling.LANCZOS)
    rgb=ImageEnhance.Color(im.convert('RGB')).enhance(.7).quantize(colors=64).convert('RGB');rgb.putalpha(im.getchannel('A'))
    out=Image.new('RGBA',(96,132));out.alpha_composite(rgb,((96-rgb.width)//2,132-rgb.height));out.save(ART/'bed-vertical.png')
    (ART/'manifest.json').write_text(json.dumps({'source_sha256':hashlib.sha256((SOURCE/'bed-projection.png').read_bytes()).hexdigest(),'output_sha256':hashlib.sha256((ART/'bed-vertical.png').read_bytes()).hexdigest(),'size':[96,132],'body_size':rgb.size,'fit':'uniform scale; transparent padding; bottom centre','body_world_width':rgb.width/2,'logical_footprint':[48,72],'anchor':'bottom centre, unchanged','layout_sha256':hashlib.sha256((ROOT/'art-tests/expedition/data/hospital_demo.json').read_bytes()).hexdigest()},indent=2))

if __name__=='__main__':globals()[sys.argv[1]]()
