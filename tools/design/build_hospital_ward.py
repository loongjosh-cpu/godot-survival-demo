"""Ward specimen: native-view bed and storage sources, retained approved geometry."""
from pathlib import Path
import sys,json,time,hashlib,subprocess
import numpy as np
from PIL import Image,ImageDraw,ImageEnhance,ImageFilter
sys.path.insert(0,str(Path(__file__).resolve().parent))
import build_hospital_art as pipeline
ROOT=pipeline.ROOT;LOCAL=ROOT/'tools/runtime/hospital-sample'
ART=ROOT/'art-tests/expedition/art/hospital/ward-v3';SOURCE=ART/'source'
for p in [ART,SOURCE]:p.mkdir(parents=True,exist_ok=True)
(SOURCE/'.gdignore').touch();pipeline.SOURCE=SOURCE;pipeline.LOCAL=LOCAL

def reference(name):
    im=Image.new('RGB',(512,768),'#e7e4db');d=ImageDraw.Draw(im)
    if name=='bed-vertical':
        d.rounded_rectangle((115,120,397,653),15,fill='#607c70')
        for x in [125,366]:
            for y in [162,625]:d.rounded_rectangle((x,y,x+21,y+50),6,fill='#465d52')
        d.rounded_rectangle((128,107,386,619),17,fill='#d4d7c5',outline='#859c8c',width=7)
        d.rounded_rectangle((149,132,365,247),17,fill='#e5e2ce',outline='#b3bfaa',width=4)
        d.rounded_rectangle((145,273,371,582),10,fill='#789e93',outline='#a5b8a6',width=5)
        d.rectangle((147,282,369,311),fill='#9fb7a6')
        for x in [112,386]:d.rounded_rectangle((x,270,x+11,545),4,fill='#a9bca7')
        d.rectangle((112,97,397,112),fill='#6e8b7b')
        d.rectangle((116,607,394,626),fill='#8ba18c')
        # Carry the accepted linen detail into the new pose; only cloth UVs rotate.
        linen=Image.open(ROOT/'art-tests/expedition/art/hospital/v1/source/bed.png').convert('RGB')
        im.paste(linen.crop((151,134,230,235)).resize((208,106),Image.Resampling.NEAREST),(153,137))
        im.paste(linen.crop((360,155,592,241)).transpose(Image.Transpose.ROTATE_270).resize((214,285),Image.Resampling.NEAREST),(151,303))
        prompt='single hospital bed aligned VERTICALLY with pillow at the TOP and footboard at the BOTTOM, worn warm ivory woven linen with subtle sage stripes and shaded fabric folds, warm white pillow with creases, detailed old gray green steel frame and safety side rails, four small dark caster wheels, high slightly overhead orthographic RPG view, preserve vertical alignment and complete frame, rich coherent cloth and metal pixel details'
    else:
        d.rectangle((148,91,352,667),fill='#546e60')
        d.rectangle((156,80,312,646),fill='#acb7a1')
        d.rectangle((312,91,352,656),fill='#7f9b8a')
        for y in [102,282,462]:
            d.rectangle((318,y,345,y+157),fill='#456b60',outline='#bdc6ad',width=4)
            d.line((321,y+78,342,y+78),fill='#9bb4a1',width=4)
            for yy in [y+18,y+43,y+102,y+127]:d.rectangle((322,yy,335,yy+12),fill='#c6cfb8')
            d.rectangle((305,y,309,y+157),fill='#5c7e6e')
            d.line((157,y+164,310,y+164),fill='#778f7a',width=4)
            d.rectangle((337,y+63,341,y+88),fill='#d0d0b5')
        d.rectangle((149,657,352,671),fill='#3f594b')
        prompt='one long connected bank of THREE hospital medicine storage units arranged along NORTH SOUTH vertical axis, viewed from high slightly overhead orthographic RIGHT SIDE, long pale gray sage steel top surfaces on LEFT and narrow glazed medicine doors on RIGHT, small bottles behind glass, continuous steel plinth, coherent long storage bank, preserve the vertical layout and three sections'
    im.save(LOCAL/'input'/f'{name}-structure.png');return prompt

def generate():
    deadline=time.monotonic()+180
    while True:
        try:pipeline.api('/system_stats');break
        except OSError:
            if time.monotonic()>deadline:raise
            time.sleep(2)
    results=json.loads((SOURCE/'generation.json').read_text()) if (SOURCE/'generation.json').exists() else {}
    for index,name in enumerate(['bed-vertical','medicine-bank']):
        if (SOURCE/f'{name}.png').exists():continue
        prompt=reference(name)
        graph=json.loads((LOCAL/'workflows/side-seats.json').read_text())
        graph['3']['inputs']['text']='detailed pixel art survival RPG furniture asset, '+prompt+', convincing steel and cloth material, warm gray and muted sage palette, fine coherent pixel clusters, soft upper left light, isolated entire object on plain warm ivory background, no people'
        graph['4']['inputs']['text']='room, floor, person, diagonal layout, isometric diamond, cropped object, flat vector icon, thick black outlines, text, watermark, extra furniture, glossy plastic, harsh shadows'
        graph['5']['inputs']['image']=name+'-structure.png'
        graph['6']['inputs'].update(seed=20112831 if index==0 else 20112931,denoise=.50 if index==0 else .52,steps=28)
        graph['8']['inputs']['filename_prefix']='ward/'+name
        (LOCAL/'workflows'/f'{name}.json').write_text(json.dumps(graph,indent=2))
        start=time.monotonic();job=pipeline.api('/prompt',{'prompt':graph,'client_id':'hospital-ward'})
        if job.get('node_errors'):raise RuntimeError(job)
        job_id=job['prompt_id'];print('Queued',name,job_id,flush=True);samples=[]
        while time.monotonic()-start<600:
            result=pipeline.api('/history/'+job_id).get(job_id)
            try:samples.append(subprocess.check_output(['nvidia-smi','--query-gpu=temperature.gpu,memory.used','--format=csv,noheader,nounits'],text=True,timeout=5).strip())
            except Exception:pass
            if result:
                if result.get('status',{}).get('status_str')!='success':raise RuntimeError(result)
                info=result['outputs']['8']['images'][0]
                Image.open(LOCAL/'output'/info['subfolder']/info['filename']).save(SOURCE/f'{name}.png')
                results[name]={'prompt_id':job_id,'seconds':round(time.monotonic()-start,2),'workflow':graph,'gpu_samples':samples}
                (SOURCE/'generation.json').write_text(json.dumps(results,indent=2));print('Saved',name,results[name]['seconds'],flush=True);break
            time.sleep(2)
        else:raise TimeoutError('Do not resubmit job '+job_id)

def export():
    report={}
    for name,size in [('bed-vertical',(96,180)),('medicine-bank',(96,272))]:
        if name=='medicine-bank':
            raw=Image.open(SOURCE/f'{name}.png').convert('RGB')
            arr=np.asarray(raw).astype(float);bg=np.median(arr[0],axis=0)
            im=raw.convert('RGBA');im.putalpha(Image.fromarray(np.where(np.linalg.norm(arr-bg,axis=2)>38,255,0).astype('uint8')))
            im=im.crop((145,77,355,675))
        else:
            # The model invented a square fixture on the blanket. Replace it with
            # reviewed cloth pixels from the same source, never a new medical item.
            raw=Image.open(SOURCE/f'{name}.png').convert('RGB')
            clean=raw.copy();cloth=raw.crop((156,450,357,566)).resize((154,116),Image.Resampling.NEAREST)
            mask=Image.new('L',(154,116),255);ImageDraw.Draw(mask).rectangle((0,0,153,115),outline=0,width=6)
            mask=mask.filter(ImageFilter.GaussianBlur(3))
            clean.paste(cloth,(175,313),mask)
            clean.save(SOURCE/'bed-vertical-clean.png')
            # Pale mattress/pillow must stay opaque even where background flood
            # could enter through an open steel rail.
            alpha=Image.new('L',clean.size);d=ImageDraw.Draw(alpha)
            d.rounded_rectangle((113,96,398,655),3,fill=255)
            for x in [125,365]:d.rectangle((x,632,x+22,677),fill=255)
            im=clean.convert('RGBA');im.putalpha(alpha);im=im.crop(im.getbbox())
        im=im.resize(size,Image.Resampling.LANCZOS)
        rgb=ImageEnhance.Color(im.convert('RGB')).enhance(.70).quantize(colors=64).convert('RGB');rgb.putalpha(im.getchannel('A'))
        rgb.save(ART/f'{name}.png');report[name]={'size':size,'source_sha256':hashlib.sha256((SOURCE/f'{name}.png').read_bytes()).hexdigest()}
    source=ROOT/'art-tests/expedition/art/hospital/v1/bed.png'
    im=Image.open(source).convert('RGBA');a=np.array(im).astype(float);r,g,b=[a[:,:,i] for i in range(3)]
    # Existing green striped linen shares the new pillow/blanket ramp, frame remains intact.
    mask=(g>r*1.02)&(g>b*1.01)&(g>125)&(r<205)&(a[:,:,3]>0)
    lum=a[:,:,:3].mean(axis=2)
    for i,offset in enumerate([-14,7,0]):a[:,:,i][mask]=np.clip(lum[mask]+offset,0,255)
    Image.fromarray(a.astype('uint8')).save(ART/'bed-horizontal.png')
    report['horizontal_source_sha256']=hashlib.sha256(source.read_bytes()).hexdigest()
    report['selection']='Flat first vertical bed rejected. Accepted detailed linen-guided pose; invented blanket fixture replaced with same-source cloth, pale pillow/mattress kept opaque. Medicine bank background shadow trimmed to its reviewed silhouette.'
    report['outputs']={p.name:hashlib.sha256(p.read_bytes()).hexdigest() for p in sorted(ART.glob('*.png'))}
    report['layout_sha256']=hashlib.sha256((ROOT/'art-tests/expedition/data/hospital_demo.json').read_bytes()).hexdigest()
    (ART/'manifest.json').write_text(json.dumps(report,indent=2));print(json.dumps(report),flush=True)

if __name__=='__main__':globals()[sys.argv[1]]()
