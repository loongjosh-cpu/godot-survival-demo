"""Hospital-only art pipeline: local ComfyUI, restrained materials, modular exports.

No gameplay coordinates are authored here. Input remains hospital_demo.json.
All new outputs/caches stay inside the D-drive workspace.
"""
from pathlib import Path
import argparse, collections, hashlib, json, sys, time, urllib.request
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageOps, ImageEnhance
sys.path.insert(0, str(Path(__file__).resolve().parent))
from material_processing import periodic_component

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / 'art-tests/expedition/art/hospital/v1'
LOCAL = ROOT / 'tools/runtime/hospital-art'
SOURCE = ART / 'source'
for p in [ART, SOURCE, LOCAL/'input', LOCAL/'output', LOCAL/'workflows']:
    p.mkdir(parents=True, exist_ok=True)
sys.stdout.reconfigure(encoding='utf-8')

def api(path, data=None):
    request = urllib.request.Request('http://127.0.0.1:8188'+path,
        data=json.dumps(data).encode() if data is not None else None,
        headers={'Content-Type':'application/json'})
    with urllib.request.urlopen(request, timeout=25) as r:
        return json.load(r)

def reference(name):
    """Geometry references are deliberately flat; local img2img supplies material."""
    im=Image.new('RGB',(768,512),'#e9e7df'); d=ImageDraw.Draw(im)
    if name=='bed':
        d.rounded_rectangle((120,204,656,386),18,fill='#667b77')
        for x in [136,610]:
            d.rectangle((x,315,x+18,409),fill='#61746e')
            d.ellipse((x-4,399,x+24,422),fill='#454f4b')
        d.rounded_rectangle((121,150,651,345),20,fill='#d4d8cd',outline='#71837a',width=6)
        d.rounded_rectangle((145,168,267,310),18,fill='#edece0',outline='#b4bcb1',width=3)
        d.rounded_rectangle((288,167,628,326),12,fill='#8dada7',outline='#6f8d86',width=4)
        d.rectangle((120,150,138,347),fill='#71837a')
        d.rectangle((641,151,657,348),fill='#71837a')
        # Preserve the established game's material/detail language, not a flat mockup.
        detailed=Image.open(ROOT/'art-tests/expedition/art/school/clinic-bed-v1.png').convert('RGBA')
        detailed=detailed.crop(detailed.getbbox());detailed.thumbnail((590,370),Image.Resampling.NEAREST)
        detailed=detailed.resize((590,round(detailed.height*590/detailed.width)),Image.Resampling.NEAREST)
        im=Image.new('RGB',(768,512),'#e9e7df');im.paste(detailed,((768-detailed.width)//2,(512-detailed.height)//2),detailed)
    elif name=='cabinet':
        d.rectangle((211,91,551,411),fill='#647b75')
        d.polygon([(211,91),(256,62),(584,62),(551,91)],fill='#b0bcb0')
        d.polygon([(551,91),(584,62),(584,382),(551,411)],fill='#7d9389')
        d.rectangle((227,109,375,283),fill='#9cbbb4',outline='#c1c9bd',width=7)
        d.rectangle((387,109,534,283),fill='#9cbbb4',outline='#c1c9bd',width=7)
        for y in [171,230]:d.line((234,y,527,y),fill='#c2cec0',width=5)
        for x in [248,290,336,410,465,505]:
            d.rectangle((x,202,x+19,226),fill='#d8d9c2')
        d.rectangle((227,295,534,390),fill='#9ba99b',outline='#4e6660',width=4)
        for x in [357,397]:d.rectangle((x,319,x+6,357),fill='#d1d5bf')
    elif name=='ambulance':
        d.rounded_rectangle((112,172,657,374),28,fill='#c9cfc1',outline='#52665f',width=8)
        d.rectangle((142,188,460,297),fill='#dee0d0')
        d.polygon([(480,188),(589,188),(628,218),(628,289),(480,289)],fill='#6b8d8a')
        d.rectangle((122,309,642,337),fill='#a65e50')
        d.rectangle((289,208,316,280),fill='#a65e50'); d.rectangle((269,231,336,254),fill='#a65e50')
        for x in [181,543]:d.rounded_rectangle((x,350,x+62,390),10,fill='#34443f')
        d.rectangle((501,171,570,181),fill='#ad6655')
    elif name=='bag':
        d.rounded_rectangle((216,164,550,385),32,fill='#877b59',outline='#464e41',width=9)
        d.rounded_rectangle((293,102,478,198),28,outline='#505f4b',width=18)
        d.rounded_rectangle((257,240,511,350),18,fill='#9c8e65',outline='#5e634b',width=5)
        for x in [277,477]:d.rectangle((x,169,x+17,379),fill='#515f4b')
        d.line((238,206,535,206),fill='#c0ab78',width=6)
    elif name=='tree':
        d.rectangle((365,312,405,444),fill='#786c4c')
        for x,y,r,col in [(313,212,88,'#62795b'),(426,198,94,'#738b63'),(366,148,100,'#a3a971'),(289,155,66,'#9aa466'),(464,150,65,'#939b61')]:
            d.ellipse((x-r,y-r,x+r,y+r),fill=col)
    im.save(LOCAL/'input'/f'{name}-reference.png')

SUBJECTS={
 'terrazzo':('flat overhead seamless light warm gray terrazzo floor texture, tiny sparse sand and stone chips, subtle age, uniform diffuse lighting, quiet low contrast, no grout, no shadows',None),
 'linoleum':('flat overhead seamless light muted sage gray hospital linoleum flooring material, fine understated mottling, smooth matte surface, quiet low contrast, uniform diffuse lighting, no grout, no shadows',None),
 'plaster':('flat seamless warm ivory painted plaster wall material texture, fine aged hospital paint, extremely subtle wear, smooth matte surface, quiet low contrast, uniformly lit, no fixtures, no peeling chunks',None),
 'bed':('pixel art game sprite, a single hospital bed on wheels, horizontal bed with head and white pillow on the left, muted teal green blanket on right, white painted steel frame, front and top visible, slightly overhead orthographic front view, straight horizontal edges, restrained small pixel clusters, soft upper left light, isolated on plain warm ivory background, whole object','bed'),
 'cabinet':('pixel art game sprite, single old hospital medicine cabinet, two frosted glass upper doors with medicine bottles, closed lower cupboard, muted sage gray painted metal, top and front visible, nearly front facing orthographic RPG view, straight horizontal front edge, restrained fine pixel clusters, isolated on plain warm ivory background, whole object','cabinet'),
 'ambulance':('pixel art game sprite, small old hospital ambulance van parked facing right, white cream body with muted red medical cross and stripe, dark gray tires, top and front side visible, slightly overhead orthographic side view, horizontal long body, readable details, isolated on plain warm ivory background, whole object','ambulance'),
 'bag':('pixel art game sprite, a single worn olive canvas medical travel duffel bag, two handles, front pocket, canvas straps, top and front visible, slightly overhead front orthographic view, fine cloth texture, restrained muted colors, isolated on plain warm ivory background, whole object','bag'),
 'tree':('pixel art game sprite, single mature ginkgo tree, fan shaped small leaves, irregular natural broad canopy with ochre yellow and muted olive leaves, visible brown trunk at bottom, slightly overhead front orthographic RPG view, fine coherent leaf clusters, isolated on plain warm ivory background, whole object','tree'),
}

def prepare():
    for index,(name,(prompt,ref)) in enumerate(SUBJECTS.items()):
        if ref:reference(ref)
        graph={
          '1':{'class_type':'CheckpointLoaderSimple','inputs':{'ckpt_name':'sd_xl_base_1.0_0.9vae.safetensors'}},
          '2':{'class_type':'LoraLoader','inputs':{'model':['1',0],'clip':['1',1],'lora_name':'pixel-art-xl.safetensors','strength_model':.35 if ref else .05,'strength_clip':.35 if ref else .05}},
          '3':{'class_type':'CLIPTextEncode','inputs':{'clip':['2',1],'text':prompt+(', detailed hand painted pixel art, convincing three dimensional form, subtle material shading, rich carefully placed small pixel clusters, realistic construction details, high quality 2D survival RPG asset' if ref else '')}},
          '4':{'class_type':'CLIPTextEncode','inputs':{'clip':['2',1],'text':'photograph, glossy 3d render, perspective vanishing point, isometric diamond, dramatic shadow, thick black outline, extra objects, room, floor platform, vignette, text, watermark, people, blurry, excessive scratches, cropped object'}},
          '5':{'class_type':'EmptyLatentImage','inputs':{'width':768 if ref else 512,'height':512,'batch_size':1}},
          '6':{'class_type':'KSampler','inputs':{'model':['2',0],'positive':['3',0],'negative':['4',0],'latent_image':['9',0] if ref else ['5',0],'seed':17112026+index*101,'steps':28 if ref else 22,'cfg':6.0 if ref else 5.0,'sampler_name':'euler','scheduler':'normal','denoise':(.55 if name=='bed' else .78) if ref else 1.0}},
          '7':{'class_type':'VAEDecode','inputs':{'samples':['6',0],'vae':['1',2]}},
          '8':{'class_type':'SaveImage','inputs':{'images':['7',0],'filename_prefix':'hospital/'+name}},
        }
        if ref:
            del graph['5']
            graph['5']={'class_type':'LoadImage','inputs':{'image':ref+'-reference.png'}}
            graph['9']={'class_type':'VAEEncode','inputs':{'pixels':['5',0],'vae':['1',2]}}
        (LOCAL/'workflows'/f'{name}.json').write_text(json.dumps(graph,indent=2),encoding='utf-8')
    print('Prepared eight fixed local workflows; no download or paid API.',flush=True)

def generate():
    results=json.loads((SOURCE/'generation.json').read_text()) if (SOURCE/'generation.json').exists() else {}
    for name in SUBJECTS:
        if (SOURCE/f'{name}.png').exists():
            print('Reuse existing source',name,flush=True);continue
        graph=json.loads((LOCAL/'workflows'/f'{name}.json').read_text())
        started=time.monotonic();job=api('/prompt',{'prompt':graph,'client_id':'hospital-art-v1'})
        if job.get('node_errors'):raise RuntimeError(job)
        job_id=job['prompt_id'];print('Queued',name,job_id,flush=True)
        while time.monotonic()-started<600:
            result=api('/history/'+job_id).get(job_id)
            if result:
                if result.get('status',{}).get('status_str')!='success':raise RuntimeError(result)
                info=result['outputs']['8']['images'][0]
                source=LOCAL/'output'/info['subfolder']/info['filename']
                Image.open(source).save(SOURCE/f'{name}.png')
                results[name]={'prompt_id':job_id,'seconds':round(time.monotonic()-started,2),'workflow':graph,'output':info}
                (SOURCE/'generation.json').write_text(json.dumps(results,indent=2),encoding='utf-8')
                print('Saved',name,results[name]['seconds'],'seconds',flush=True);break
            time.sleep(2)
        else:raise TimeoutError('Pending '+job_id+'; do not resubmit automatically')

def fit_rgba(im,size):
    out=Image.new('RGBA',size);im=im.copy();im.thumbnail(size,Image.Resampling.LANCZOS)
    out.alpha_composite(im,((size[0]-im.width)//2,size[1]-im.height));return out

def cutout(name):
    im=Image.open(SOURCE/f'{name}.png').convert('RGB');arr=np.asarray(im).astype(float)
    # Only flood connected background, keeping pale pillows/glass inside objects.
    border=np.concatenate([arr[0],arr[-1],arr[:,0],arr[:,-1]])
    bg=np.median(border,axis=0);distance=np.linalg.norm(arr-bg,axis=2)
    candidate=(distance<48)&(arr.max(axis=2)-arr.min(axis=2)<65)
    h,w=candidate.shape;seen=np.zeros((h,w),bool);queue=collections.deque()
    for x in range(w):
        for y in [0,h-1]:
            if candidate[y,x]:seen[y,x]=True;queue.append((x,y))
    for y in range(h):
        for x in [0,w-1]:
            if candidate[y,x] and not seen[y,x]:seen[y,x]=True;queue.append((x,y))
    while queue:
        x,y=queue.popleft()
        for xx,yy in [(x-1,y),(x+1,y),(x,y-1),(x,y+1)]:
            if 0<=xx<w and 0<=yy<h and candidate[yy,xx] and not seen[yy,xx]:
                seen[yy,xx]=True;queue.append((xx,yy))
    foreground=~seen;visited=np.zeros((h,w),bool);largest=[]
    # Discard disconnected hallucinated items, e.g. a bottle beside the cabinet.
    for y,x in zip(*np.where(foreground)):
        if visited[y,x]:continue
        component=[];queue=collections.deque([(x,y)]);visited[y,x]=True
        while queue:
            xx,yy=queue.popleft();component.append((xx,yy))
            for xxx,yyy in [(xx-1,yy),(xx+1,yy),(xx,yy-1),(xx,yy+1)]:
                if 0<=xxx<w and 0<=yyy<h and foreground[yyy,xxx] and not visited[yyy,xxx]:
                    visited[yyy,xxx]=True;queue.append((xxx,yyy))
        if len(component)>len(largest):largest=component
    alpha=np.zeros((h,w),np.uint8)
    for x,y in largest:alpha[y,x]=255
    result=im.convert('RGBA');result.putalpha(Image.fromarray(alpha))
    return result.crop(result.getbbox())

def quiet_texture(name,color,size=192):
    # Both generated vinyl trials invented raised panels. Reuse only the accepted
    # continuous mineral grain, with a separate quiet frequency/colour treatment.
    src=Image.open(SOURCE/f'{"terrazzo" if name=="linoleum" else name}.png').convert('RGB').resize((size,size),Image.Resampling.LANCZOS)
    arr=periodic_component(np.asarray(src).astype(float))
    gray=arr.mean(axis=2)
    broad=np.asarray(Image.fromarray(np.clip(gray,0,255).astype('uint8')).filter(ImageFilter.GaussianBlur(6))).astype(float)
    gray=np.clip((gray-broad)*.30,-5,5)
    base=np.array(tuple(bytes.fromhex(color)))
    out=np.clip(base[None,None,:]+gray[:,:,None],0,255).astype('uint8')
    # Explicit seam match; texture/edge tests still required in-engine.
    out[-1]=out[0];out[:,-1]=out[:,0]
    return Image.fromarray(out)

def select():
    """Reproduce the selected detailed bed treatment without another model run."""
    raw=Image.open(SOURCE/'bed-wooden-v3-rejected.png').convert('RGB')
    a=np.array(raw).astype(float);r,g,b=a[:,:,0],a[:,:,1],a[:,:,2]
    mask=(r>g*1.08)&(r>b*1.35)&(b<115)&(r-g>7)
    lum=a.mean(axis=2)
    a[mask]=np.stack([lum*.85+36,lum*.92+49,lum*.90+43],axis=2)[mask]
    Image.fromarray(np.clip(a,0,255).astype('uint8')).save(SOURCE/'bed.png')
    print('Selected detailed bed with gray steel frame; generation history retained.')

def export():
    tile=48;cols=16;variants=16
    materials=[('grass','linoleum','69745b'),('asphalt','terrazzo','656a63'),('paving','terrazzo','a9ada0'),('old','terrazzo','aaa99b'),('medical','linoleum','a5b4ad'),('ward','linoleum','aeb9ac'),('sterile','linoleum','9cafa9'),('utility','terrazzo','929b8d')]
    atlas=Image.new('RGB',(cols*tile,len(materials)*tile))
    for row,(key,source,color) in enumerate(materials):
        tex=quiet_texture(source,color)
        if key=='grass':
            src=ROOT/'art-tests/expedition/art/school/materials-v1/landscape/grass-atlas-v2.png'
            if src.exists():
                g=Image.open(src).convert('RGB').crop((0,0,512,512)).resize((192,192),Image.Resampling.LANCZOS)
                lum=np.asarray(g).mean(axis=2);delta=np.clip((lum-lum.mean())*.65,-23,23)
                tex=Image.fromarray(np.clip(np.array(tuple(bytes.fromhex(color)))[None,None,:]+delta[:,:,None],0,255).astype('uint8'))
        for v in range(variants):
            patch=tex.crop(((v%4)*48,(v//4)*48,(v%4+1)*48,(v//4+1)*48))
            d=ImageDraw.Draw(patch)
            if key in ['old','medical','ward','sterile','utility','paving']:
                seam=tuple(max(0,c-10) for c in bytes.fromhex(color))
                if key not in ['medical','ward']:
                    if v//4==0:d.line((0,0,47,0),fill=seam)
                    if v%4==0:d.line((0,0,0,47),fill=seam)
            atlas.paste(patch,(v*tile,row*tile))
    atlas.save(ART/'terrain-atlas.png')
    # Dual-grid display: four neighbouring road-cell centres select one of 16
    # corner masks. Bilinear contours round stair-step bends without moving data.
    road_atlas=Image.new('RGBA',(16*48,48))
    road=np.asarray(quiet_texture('terrazzo','656a63',48)).copy()
    yy,xx=np.mgrid[0:48,0:48];u=xx/47;v=yy/47
    for bits in range(16):
        corners=[float(bool(bits&(1<<i))) for i in range(4)]
        field=corners[0]*(1-u)*(1-v)+corners[1]*u*(1-v)+corners[2]*(1-u)*v+corners[3]*u*v
        mask=field>=.5
        edge=mask&(field<.57) if bits not in [0,15] else np.zeros_like(mask)
        rgba=np.zeros((48,48,4),np.uint8);rgba[:,:,:3]=road;rgba[:,:,3]=mask.astype('uint8')*255
        rgba[edge,:3]=[151,159,138]
        road_atlas.alpha_composite(Image.fromarray(rgba),(bits*48,0))
    road_atlas.save(ART/'road-dual-atlas.png')
    wall=quiet_texture('plaster','c7c9b8',192).resize((192,96))
    d=ImageDraw.Draw(wall);d.rectangle((0,54,191,88),fill='#8eaaa0')
    d.rectangle((0,51,191,55),fill='#a9b9a9');d.rectangle((0,87,191,95),fill='#617c71')
    d.line((0,57,191,57),fill='#99afa3',width=2);d.line((0,0,191,0),fill='#d7d8c6',width=3)
    wall.save(ART/'wall-strip.png')
    # Reuse a reviewed local foliage material at a common density; no geometric dots.
    planter_source=ROOT/'art-tests/expedition/art/school/materials-v1/garden/planter-0.png'
    planter_tex=Image.open(planter_source).convert('RGB')
    leaf_patches=[]
    for rect in [(42,32,129,104),(228,52,315,124),(360,92,447,164),(165,133,252,205)]:
        patch=planter_tex.crop(rect).resize((40,34),Image.Resampling.LANCZOS).convert('RGBA')
        pixels=np.asarray(patch).copy();rgb=pixels[:,:,:3].astype(float)
        mask=Image.fromarray(np.where((rgb[:,:,1]>rgb[:,:,0]-4)&(rgb[:,:,1]>rgb[:,:,2]+3),255,0).astype('uint8')).filter(ImageFilter.MaxFilter(3))
        pixels[:,:,3]=np.asarray(mask)
        leaf_patches.append(Image.fromarray(pixels))
    for w,h in [(48,72),(72,96),(96,96)]:
        im=Image.new('RGBA',(w*2,h*2+8));p=ImageDraw.Draw(im)
        p.rounded_rectangle((0,0,w*2-1,h*2+7),7,fill='#87907b')
        p.rounded_rectangle((6,5,w*2-7,h*2-5),4,fill='#5b5840')
        rng=np.random.default_rng(w*101+h)
        for y in range(12,h*2-23,27):
            for x in range(8,w*2-24,31):
                leaf=leaf_patches[int(rng.integers(0,len(leaf_patches)))]
                im.alpha_composite(leaf,(max(5,x+int(rng.integers(-4,5))),y+int(rng.integers(-3,4))))
        im.save(ART/f'planter-{w}-{h}.png')
    reused={}
    for family,filename,widths in [('desk','office-desk-v1.png',[48,72,96]),('workbench','maintenance-bench-v1.png',[72])]:
        path=ROOT/'art-tests/expedition/art/school'/filename
        im=Image.open(path).convert('RGBA');im=im.crop(im.getbbox())
        for width in widths:
            out=im.resize((width*2,round(im.height*width*2/im.width)),Image.Resampling.NEAREST)
            out.save(ART/f'{family}-{width}.png')
        reused[family]={'source':str(path.relative_to(ROOT)),'sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'world_widths':widths}
    for family,filename in [('filing','container-file-closed-v1.png'),('supply','container-material-closed-v1.png')]:
        path=ROOT/'art-tests/expedition/art/school'/filename
        im=Image.open(path).convert('RGBA');im=im.crop(im.getbbox())
        im=im.resize((96,round(im.height*96/im.width)),Image.Resampling.NEAREST)
        im.save(ART/f'{family}.png')
        reused[family]={'source':str(path.relative_to(ROOT)),'sha256':hashlib.sha256(path.read_bytes()).hexdigest()}
    exports={}
    for name,size in [('bed',(144,132)),('cabinet',(96,144)),('ambulance',(240,144)),('bag',(64,48)),('tree',(192,264))]:
        im=cutout(name)
        # Normalize source density at a consistent 2x output; mild posterisation only.
        rgb=ImageOps.posterize(ImageEnhance.Color(im.convert('RGB')).enhance(.55 if name=='tree' else .75),5).convert('RGBA');rgb.putalpha(im.getchannel('A'))
        out=fit_rgba(rgb,size);out.save(ART/f'{name}.png');exports[name]={'canvas':size,'world':[n/2 for n in size],'anchor':'bottom-center'}
    manifest={'scope':'hospital only; gameplay geometry unchanged','density':2,'logical_grid':24,'atlas_tile_pixels':48,'materials':[a[0] for a in materials],'variants':8,'props':exports,'sources':{},'references':['https://www.slynyrd.com/blog/2023/3/26/pixelblog-43-top-down-tiles-part-2','https://saint11.art/blog/consistency/','https://andrewmaul.com/posts/2025-02-17_dev-log_retro-asset-pipeline/']}
    manifest['variants']=variants
    manifest['selection']={'bed':'Detailed reference-guided v3, brown frame recoloured to hospital gray steel; flat v1/v2 and cropped text-only v4 rejected.','cabinet':'Largest connected component retained; disconnected hallucinated bottle removed.','planters':'Modular foliage clipped from reviewed school planter-0, regenerated frames at hospital density; school file unchanged.'}
    manifest['selection']['linoleum']='Both generated raised-grid/panel sources excluded; derive a smooth quiet material from the accepted continuous terrazzo grain with the medical colour ramp.'
    manifest['road_display']='16 four-corner dual-grid masks; world road cells remain unchanged; no new physics/navigation.'
    manifest['reused_furniture']=reused
    for p in sorted(SOURCE.glob('*.png')):manifest['sources'][p.name]=hashlib.sha256(p.read_bytes()).hexdigest()
    (ART/'manifest.json').write_text(json.dumps(manifest,indent=2),encoding='utf-8')
    print('Exported hospital atlas, wall and five sprite families.',flush=True)

if __name__=='__main__':
    parser=argparse.ArgumentParser();parser.add_argument('action',choices=['prepare','generate','select','export']);args=parser.parse_args()
    globals()[args.action]()
