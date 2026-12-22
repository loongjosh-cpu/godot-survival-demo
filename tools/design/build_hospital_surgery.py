"""Surgical furniture with one explicit 30-degree orthographic camera."""
from pathlib import Path
import sys,json,time,math,hashlib,subprocess
import numpy as np
from PIL import Image,ImageDraw,ImageEnhance
sys.path.insert(0,str(Path(__file__).resolve().parent))
import build_hospital_art as pipeline
ROOT=pipeline.ROOT;LOCAL=ROOT/'tools/runtime/hospital-sample'
ART=ROOT/'art-tests/expedition/art/hospital/surgery-v5';SOURCE=ART/'source'
for p in [ART,SOURCE]:p.mkdir(parents=True,exist_ok=True)
(SOURCE/'.gdignore').touch();pipeline.SOURCE=SOURCE
SPECS={'operating-table':(72,36,30,(144,96)), 'instrument-wide':(72,36,32,(144,104)), 'instrument-deep':(48,60,32,(96,136))}
GENERATION_SETTINGS={}

def reference(name):
    width,depth,height,_=SPECS[name]
    im=Image.new('RGB',(768,512),'#e7e4db');d=ImageDraw.Draw(im)
    metal=Image.open(ROOT/'art-tests/expedition/art/medical-chain/medical_table-source-v1.png').convert('RGB').crop((280,650,520,750)).resize(im.size,Image.Resampling.NEAREST)
    grain=np.asarray(metal).mean(axis=2);grain=np.clip((grain-grain.mean())*.18,-11,11)
    origin_y=355 if name=='instrument-deep' else 290
    def p(x,y,z):return (round(384+x*7),round(origin_y+(y*.5-z*math.sqrt(3)/2)*7))
    def surface(points,color):
        mask=Image.new('L',im.size);ImageDraw.Draw(mask).polygon(points,fill=255)
        base=np.array(tuple(bytes.fromhex(color[1:])))
        texture=Image.fromarray(np.clip(base[None,None,:]+grain[:,:,None],0,255).astype('uint8'))
        im.paste(texture,(0,0),mask)
    def box(x0,y0,x1,y1,z0,z1,top,front):
        surface([p(x0,y0,z1),p(x1,y0,z1),p(x1,y1,z1),p(x0,y1,z1)],top)
        surface([p(x0,y1,z1),p(x1,y1,z1),p(x1,y1,z0),p(x0,y1,z0)],front)
    if name=='operating-table':
        box(-24,-6,24,6,0,3,'#9aa99c','#506a5b')
        box(-9,-8,9,8,3,24,'#b6bfae','#768d7c')
        box(-36,-18,36,18,23,26,'#c3c8b7','#819988')
        for x0,x1 in [(-35,-21),(-19,16),(18,35)]:box(x0,-16,x1,16,26,30,'#698f82','#46695d')
        for x in [-31,30]:box(x,-21,x+2,21,23,25,'#b9c6b1','#6d8877')
        for x in [-22,20]:box(x,3,x+3,7,0,2,'#687d6b','#394f41')
        prompt='single HORIZONTAL surgical operating table, head section LEFT, THREE dark muted sage padded sections on stainless steel platform, central hydraulic pedestal and broad low steel base, medical side rails, orthographic camera thirty degrees above ground, clear shortened top plane and visible front thickness, no pillow, no mattress blanket, no overhead lamp'
    else:
        box(-width/2,-depth/2,width/2,depth/2,2,height,'#b6bfae','#839c8a')
        box(-width/2-1,-depth/2-1,width/2+1,depth/2+1,height,height+1,'#d1d1ba','#8b9d88')
        box(-width/2+2,-depth/2,width/2-2,depth/2,0,2,'#6c8471','#425b4a')
        for x0,x1 in [(-width/2+2,-1),(1,width/2-2)]:
            d.polygon([p(x0,depth/2+.1,4),p(x1,depth/2+.1,4),p(x1,depth/2+.1,29),p(x0,depth/2+.1,29)],fill='#9baea0',outline='#5e7b68',width=3)
            handle=x1-4 if x0<0 else x0+3
            d.line([p(handle,depth/2+.2,13),p(handle,depth/2+.2,20)],fill='#d1d3bb',width=5)
        d.polygon([p(-8,depth/2+.3,23),p(8,depth/2+.3,23),p(8,depth/2+.3,27),p(-8,depth/2+.3,27)],fill='#d3d2ba')
        prompt='single hospital surgical instrument storage cupboard, horizontal front edge, two closed pale sage steel doors with metal handles and small paper label, brushed matte stainless steel worktop, sturdy plinth, '+('deep top extending backwards' if name.endswith('deep') else 'wide low cabinet')+', orthographic camera thirty degrees above ground, shortened top plane and clear vertical front face, medical furniture not a wooden supply crate'
    im.save(LOCAL/'input'/f'{name}-reference.png')
    return prompt

def generate():
    deadline=time.monotonic()+180
    while True:
        try:pipeline.api('/system_stats');break
        except OSError:
            if time.monotonic()>deadline:raise
            time.sleep(2)
    results=json.loads((SOURCE/'generation.json').read_text()) if (SOURCE/'generation.json').exists() else {}
    for index,name in enumerate(SPECS):
        if (SOURCE/f'{name}.png').exists():continue
        subject=reference(name)
        graph=json.loads((LOCAL/'workflows/bed-projection.json').read_text())
        graph['5']['inputs']['image']=name+'-reference.png'
        graph['3']['inputs']['text']='detailed pixel art survival RPG furniture sprite, '+subject+', coherent fine metal and upholstery pixel clusters, subtle wear, soft upper left light, whole isolated object on uniform warm ivory background, follow reference proportions exactly'
        graph['4']['inputs']['text']='top down plan view, diagonal isometric diamond, perspective vanishing point, room, floor, extra objects, person, text, watermark, wooden crate, blood, exaggerated scratches, glossy 3D render, blurry, flat vector icon'
        graph['2']['inputs'].update(strength_model=.38,strength_clip=.38)
        graph['3']['inputs']['text']+=', intricately shaded hand-painted pixel art, rich small coherent pixel clusters, brushed metal grain, small frame screws and inset panel seams, natural local edge wear, detailed material surfaces'
        graph['6']['inputs'].update(seed=20114601+index*101,denoise=.64,steps=28,cfg=6.5)
        if name=='operating-table':
            graph['3']['inputs']['text']+=', authentic surgical operating table supported by a SINGLE NARROW hydraulic central pedestal, visible empty air gaps on both sides beneath the padded platform, exposed detailed metal mechanism, fine stitched vinyl seams and steel construction joints'
            graph['4']['inputs']['text']+=', sofa, couch, divan, cupboard, solid box base, storage chest, flat block'
            graph['6']['inputs'].update(seed=20114404,denoise=.62,cfg=6.5)
        if name=='instrument-deep':
            graph['3']['inputs']['text']+=', complete rear edge of deep worktop with generous background margin above, plain steel door pulls, paper labels only, no electronics'
            graph['4']['inputs']['text']+=', glowing indicators, buttons, screen, display, cropped top'
            graph['6']['inputs'].update(seed=20114804,denoise=.58)
        graph['6']['inputs'].update(GENERATION_SETTINGS.get(name,{}))
        graph['8']['inputs']['filename_prefix']='surgery/'+name
        (LOCAL/'workflows'/f'{name}.json').write_text(json.dumps(graph,indent=2))
        start=time.monotonic();job=pipeline.api('/prompt',{'prompt':graph,'client_id':'surgery-sample'})
        if job.get('node_errors'):raise RuntimeError(job)
        job_id=job['prompt_id'];samples=[];print('Queued',name,job_id,flush=True)
        while time.monotonic()-start<600:
            result=pipeline.api('/history/'+job_id).get(job_id)
            try:samples.append(subprocess.check_output(['nvidia-smi','--query-gpu=temperature.gpu,memory.used','--format=csv,noheader,nounits'],text=True,timeout=5).strip())
            except Exception:pass
            if result:
                if result.get('status',{}).get('status_str')!='success':raise RuntimeError(result)
                info=result['outputs']['8']['images'][0]
                Image.open(LOCAL/'output'/info['subfolder']/info['filename']).save(SOURCE/f'{name}.png')
                results[name]={'seconds':round(time.monotonic()-start,2),'prompt_id':job_id,'workflow':graph,'gpu_samples':samples}
                (SOURCE/'generation.json').write_text(json.dumps(results,indent=2));print('Saved',name,results[name]['seconds'],flush=True);break
            time.sleep(2)
        else:raise TimeoutError('Do not resubmit '+job_id)

def export():
    report={'projection':{'elevation_degrees':30,'ground_depth_factor':.5,'height_factor':math.sqrt(3)/2},'sources':{},'outputs':{}}
    for name,(_,_,_,size) in SPECS.items():
        if name=='instrument-deep':
            # Near-ivory worktop is part of the cabinet, not removable background.
            im=Image.open(SOURCE/f'{name}.png').convert('RGBA')
            mask=Image.new('L',im.size)
            ImageDraw.Draw(mask).polygon([(208,46),(560,46),(560,275),(552,275),(552,462),(215,462),(215,275),(208,275)],fill=255)
            im.putalpha(mask);im=im.crop(im.getbbox())
        elif name=='operating-table':
            clean=Image.open(SOURCE/f'{name}.png').convert('RGB');d=ImageDraw.Draw(clean)
            # Preserve the three padded sections rather than the model's merged slab.
            for x in [244,510]:
                d.line((x,54,x,189),fill='#526e63',width=4)
                d.line((x+4,55,x+4,165),fill='#88a495',width=2)
            clean.save(SOURCE/'operating-table-clean.png')
            im=pipeline.cutout('operating-table-clean')
        else:im=pipeline.cutout(name)
        im.thumbnail(size,Image.Resampling.LANCZOS)
        rgb=ImageEnhance.Color(im.convert('RGB')).enhance(.7).quantize(colors=64).convert('RGB');rgb.putalpha(im.getchannel('A'))
        out=Image.new('RGBA',size);out.alpha_composite(rgb,((size[0]-rgb.width)//2,size[1]-rgb.height));out.save(ART/f'{name}.png')
        report['sources'][name]=hashlib.sha256((SOURCE/f'{name}.png').read_bytes()).hexdigest()
        report['outputs'][name]={'canvas_size':size,'body_size':rgb.size,'fit':'uniform scale, bottom-centred, never stretch x/y independently','sha256':hashlib.sha256((ART/f'{name}.png').read_bytes()).hexdigest()}
    report['layout_sha256']=hashlib.sha256((ROOT/'art-tests/expedition/data/hospital_demo.json').read_bytes()).hexdigest()
    (ART/'manifest.json').write_text(json.dumps(report,indent=2));print(json.dumps(report),flush=True)

if __name__=='__main__':globals()[sys.argv[1]]()
