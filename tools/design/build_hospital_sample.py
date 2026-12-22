"""Local ComfyUI hospital entrance/triage specimen. No layout or loot edits."""
from pathlib import Path
import sys, json, time, hashlib, argparse, subprocess
import numpy as np
from PIL import Image, ImageEnhance, ImageDraw
sys.path.insert(0,str(Path(__file__).resolve().parent))
import build_hospital_art as pipeline
ROOT=pipeline.ROOT
ART=ROOT/'art-tests/expedition/art/hospital/sample-v2'
LOCAL=ROOT/'tools/runtime/hospital-sample'
SOURCE=ART/'source'
for p in [ART,SOURCE,LOCAL/'workflows']:p.mkdir(parents=True,exist_ok=True)
(SOURCE/'.gdignore').touch()
pipeline.LOCAL=LOCAL
pipeline.SOURCE=SOURCE
SUBJECTS={
 'side-seats': 'one single connected column of THREE hospital waiting chairs, column aligned strictly vertically from top to bottom of image, chairs facing EAST to the right, LEFT narrow backrests and broad seats to their RIGHT, seen from high slightly overhead side view, muted teal vinyl cushions, gray steel frames, all three chairs connected by one long metal rail, coherent small pixel clusters, complete isolated object on warm ivory background',
 'seats': 'one row of exactly THREE connected hospital waiting chairs, muted desaturated teal upholstered individual seats and backrests, brushed dark gray steel shared support rail and two legs, small arm rests, fine worn vinyl material, straight horizontal row, front and top visible, orthographic RPG slight overhead frontal view, symmetrical near front view, isolated object, entire object with generous blank margin',
 'counter': 'one long rectangular hospital reception counter, solid old ivory laminate worktop with rounded front corners, muted sage gray panelled front with drawers and brushed metal plinth, small dusty CRT computer monitor on top at the LEFT and a neatly stacked paper file at the RIGHT, aged fine laminate and steel texture, straight horizontal front edge, front and top visible, orthographic RPG slight overhead frontal view, symmetrical near front view, isolated whole object with generous blank margin',
}

def generate():
    deadline=time.monotonic()+180
    while True:
        try:pipeline.api('/system_stats');break
        except OSError:
            if time.monotonic()>deadline:raise
            time.sleep(2)
    results=json.loads((SOURCE/'generation.json').read_text()) if (SOURCE/'generation.json').exists() else {}
    for index,(name,prompt) in enumerate(SUBJECTS.items()):
        if (SOURCE/f'{name}.png').exists():continue
        graph=json.loads((ROOT/'tools/runtime/hospital-art/workflows/cabinet.json').read_text())
        graph['3']['inputs']['text']='detailed pixel art 2D survival RPG furniture sprite, '+prompt+', coherent small pixel clusters, convincing construction, soft upper left light, subdued colors, plain uniform warm ivory background, no floor or scene'
        graph['4']['inputs']['text']='people, room, floor, extra furniture, isometric diamond, diagonal front edge, perspective vanishing point, photorealistic, blurry, cartoon flat icon, vector illustration, heavy black outline, text, watermark, cropped object, complex background, glossy plastic'
        graph['5']={'class_type':'EmptyLatentImage','inputs':{'width':768,'height':512,'batch_size':1}}
        graph.pop('9',None)
        graph['6']['inputs'].update(latent_image=['5',0],seed={'seats':20112026,'counter':20112124,'side-seats':20112319}[name],steps=28,cfg=6.0,denoise=1.0)
        graph['2']['inputs'].update(strength_model=.45,strength_clip=.45)
        if name=='side-seats':
            ref=Image.new('RGB',(512,768),'#e7e4db');d=ImageDraw.Draw(ref)
            d.rectangle((184,104,202,648),fill='#53675f')
            for y in [90,270,450]:
                d.rectangle((191,y+124,207,y+171),fill='#52685e')
                d.rectangle((323,y+124,337,y+171),fill='#52685e')
                d.rounded_rectangle((194,y+57,345,y+141),10,fill='#8a9f92',outline='#4d675c',width=5)
                d.rounded_rectangle((178,y,211,y+131),8,fill='#688476',outline='#465d53',width=5)
                d.line((183,y+6,204,y+6),fill='#b9c1aa',width=5)
                d.line((214,y+130,334,y+130),fill='#5a7567',width=4)
                for offset in [45,137]:d.rectangle((189,y+offset,349,y+offset+8),fill='#546d60')
            ref.save(LOCAL/'input/side-seats-structure.png')
            graph['5']={'class_type':'LoadImage','inputs':{'image':'side-seats-structure.png'}}
            graph['9']={'class_type':'VAEEncode','inputs':{'pixels':['5',0],'vae':['1',2]}}
            graph['6']['inputs'].update(latent_image=['9',0],denoise=.52,seed=20112319)
            graph['2']['inputs'].update(strength_model=.28,strength_clip=.28)
        if name=='counter':
            ref=Image.new('RGB',(768,512),'#e7e4db');d=ImageDraw.Draw(ref)
            d.rounded_rectangle((68,222,700,449),12,fill='#596c62')
            d.rectangle((84,301,683,426),fill='#87978a')
            for x in [86,236,386,536]:
                d.rectangle((x,307,x+140,418),fill='#9ca79a',outline='#61786e',width=3)
                d.rectangle((x+49,325,x+92,332),fill='#4a6056')
                d.line((x+50,325,x+91,325),fill='#c1c5b4',width=2)
            d.rounded_rectangle((60,204,708,298),14,fill='#c6c7b3',outline='#a2ac99',width=4)
            d.rectangle((78,432,690,450),fill='#495e55')
            d.rectangle((198,148,242,215),fill='#5e7369')
            d.rectangle((145,68,288,166),fill='#52675f',outline='#93a493',width=7)
            d.rectangle((159,81,274,148),fill='#334e46')
            d.polygon([(160,82),(210,82),(161,143)],fill='#66877a')
            d.polygon([(159,221),(300,221),(319,245),(145,245)],fill='#778b7b')
            for y in [228,234,240]:d.line((162,y,295,y),fill='#aeb6a0',width=2)
            for i in range(4):d.rectangle((553+i*3,231-i*3,623+i*3,239-i*3),fill='#d9d6be',outline='#a4ac98')
            ref.save(LOCAL/'input/counter-structure.png')
            graph['5']={'class_type':'LoadImage','inputs':{'image':'counter-structure.png'}}
            graph['9']={'class_type':'VAEEncode','inputs':{'pixels':['5',0],'vae':['1',2]}}
            graph['6']['inputs'].update(latent_image=['9',0],denoise=.55,seed=20112124)
            graph['2']['inputs'].update(strength_model=.28,strength_clip=.28)
        graph['8']['inputs']['filename_prefix']='sample/'+name
        (LOCAL/'workflows'/f'{name}.json').write_text(json.dumps(graph,indent=2))
        start=time.monotonic();job=pipeline.api('/prompt',{'prompt':graph,'client_id':'hospital-sample-v2'})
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
                (SOURCE/'generation.json').write_text(json.dumps(results,indent=2))
                print('Saved',name,results[name]['seconds'],flush=True);break
            time.sleep(2)
        else:raise TimeoutError('Do not resubmit pending job '+job_id)

def export():
    report={}
    for name,width,height in [('seats',144,96),('counter',288,200)]:
        im=pipeline.cutout(name)
        if name=='counter':
            # Reviewed source silhouette: reject a connected background sliver above the worktop.
            raw=Image.open(SOURCE/'counter.png').convert('RGBA')
            mask=Image.new('L',raw.size);d=ImageDraw.Draw(mask)
            d.polygon([(142,69),(286,69),(286,168),(245,168),(245,205),(710,205),(710,452),(59,452),(59,205),(191,205),(191,168),(142,168)],fill=255)
            raw.putalpha(mask);im=raw.crop(raw.getbbox())
        # Preserve source silhouette, limited detail at two source texels/world pixel.
        im.thumbnail((width,height),Image.Resampling.LANCZOS)
        rgb=ImageEnhance.Color(im.convert('RGB')).enhance(.70)
        rgb=rgb.quantize(colors=48,method=Image.Quantize.MEDIANCUT).convert('RGB')
        rgb.putalpha(im.getchannel('A'))
        rgb.save(ART/f'{name}.png')
        if name=='seats':
            # Repeat only the centre seat, retain both end supports; no whole-row stretch.
            row=rgb.resize((144,rgb.height),Image.Resampling.NEAREST)
            five=Image.new('RGBA',(240,row.height))
            five.alpha_composite(row.crop((0,0,48,row.height)),(0,0))
            for x in [48,96,144]:five.alpha_composite(row.crop((48,0,96,row.height)),(x,0))
            five.alpha_composite(row.crop((96,0,144,row.height)),(192,0))
            five.save(ART/'seats-five.png')
        report[name]={'size':rgb.size,'source_sha256':hashlib.sha256((SOURCE/f'{name}.png').read_bytes()).hexdigest()}
    src=Image.open(ROOT/'art-tests/expedition/art/hospital/v1/source/terrazzo.png').convert('RGB').resize((384,384),Image.Resampling.LANCZOS)
    gray=np.asarray(src).mean(axis=2)
    continuous=pipeline.periodic_component(gray[:,:,None])[:,:,0]
    delta=np.clip((continuous-continuous.mean())*.70,-13,13)
    atlas=Image.new('RGB',(768,384))
    for family,base in enumerate([(164,166,152),(153,166,158)]):
        texture=Image.fromarray(np.clip(np.array(base)[None,None,:]+delta[:,:,None],0,255).astype('uint8'))
        d=ImageDraw.Draw(texture)
        for k in range(0,384,192):
            d.line((k,0,k,383),fill=tuple(c-12 for c in base))
            d.line((0,k,383,k),fill=tuple(c-12 for c in base))
        atlas.paste(texture,(family*384,0))
    atlas.save(ART/'floor-atlas.png')
    report['floor']='Two 8x8 continuous-phase sets from accepted terrazzo; lobby and ER only, 96-world-pixel joints.'
    report['layout_sha256']=hashlib.sha256((ROOT/'art-tests/expedition/data/hospital_demo.json').read_bytes()).hexdigest()
    (ART/'manifest.json').write_text(json.dumps(report,indent=2))
    print(json.dumps(report),flush=True)

def export_finish():
    raw=Image.open(SOURCE/'side-seats.png').convert('RGB')
    pixels=np.asarray(raw).astype(float);background=np.median(pixels[0],axis=0)
    alpha=np.where(np.linalg.norm(pixels-background,axis=2)>38,255,0).astype('uint8')
    im=raw.convert('RGBA');im.putalpha(Image.fromarray(alpha))
    # Isolate the reviewed middle seat. Stack full modules at original 24-world spacing.
    im=im.crop((174,273,353,453)).resize((48,72),Image.Resampling.LANCZOS)
    color=ImageEnhance.Color(im.convert('RGB')).enhance(.70).quantize(colors=48).convert('RGB');color.putalpha(im.getchannel('A'))
    for count,name in [(3,'three'),(4,'four')]:
        row=Image.new('RGBA',(48,count*48+24))
        for i in range(count):row.alpha_composite(color,(0,i*48))
        row.save(ART/f'side-seats-{name}.png')
    plaster=Image.open(ROOT/'art-tests/expedition/art/hospital/v1/source/plaster.png').convert('RGB').resize((192,96),Image.Resampling.LANCZOS)
    detail=np.clip((np.asarray(plaster).mean(axis=2)-np.asarray(plaster).mean())*.30,-5,5)
    bands=[(0,9,(149,160,144)),(9,13,(213,214,194)),(13,53,(197,201,183)),(53,56,(110,133,118)),(56,61,(163,180,157)),(61,83,(131,155,141)),(83,87,(104,132,116)),(87,91,(71,96,82)),(91,96,(48,69,57))]
    arr=np.zeros((96,192,3),dtype=np.uint8)
    for a,b,base in bands:arr[a:b]=np.clip(np.array(base)+detail[a:b,:,None],0,255)
    arr[:,-1]=arr[:,0]
    Image.fromarray(arr).save(ART/'wall-strip.png')
    report={'side_seats_source_sha256':hashlib.sha256((SOURCE/'side-seats.png').read_bytes()).hexdigest(),'sizes':{'three':[48,168],'four':[48,216]},'scope':'three first-floor lobby/old-corridor vertical chairs and lobby/ER wall trim only; entrance door drawing only','layout_sha256':hashlib.sha256((ROOT/'art-tests/expedition/data/hospital_demo.json').read_bytes()).hexdigest()}
    (ART/'finish-manifest.json').write_text(json.dumps(report,indent=2))
    print(json.dumps(report),flush=True)

if __name__=='__main__':
    parser=argparse.ArgumentParser();parser.add_argument('action',choices=['generate','export','export_finish']);args=parser.parse_args()
    globals()[args.action]()
