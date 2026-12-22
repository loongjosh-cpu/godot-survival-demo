"""Hospital storage/case/HVAC presentation cleanup; no inventory or layout edits."""
from pathlib import Path
import sys,json,math,hashlib
import numpy as np
from PIL import Image,ImageDraw,ImageEnhance
sys.path.insert(0,str(Path(__file__).resolve().parent))
import build_hospital_surgery as runner
from build_hospital_imaging import cutout as flood_cutout
import build_hospital_imaging as extraction
ROOT=runner.ROOT;LOCAL=runner.LOCAL
ART=ROOT/'art-tests/expedition/art/hospital/storage-v7';SOURCE=ART/'source'
for p in [ART,SOURCE]:p.mkdir(parents=True,exist_ok=True)
(SOURCE/'.gdignore').touch()
SIZES={'hardcase':(96,80),'hvac-unit':(96,192),'carton':(144,96)}

def reference(name):
    im=Image.new('RGB',(512,768) if name=='hvac-unit' else (768,512),'#e7e4db');d=ImageDraw.Draw(im)
    unit=5 if name=='hvac-unit' else (10 if name=='hardcase' else 6)
    ox,oy=(256,400) if name=='hvac-unit' else (384,300)
    def p(x,y,z):return (round(ox+x*unit),round(oy+(y*.5-z*math.sqrt(3)/2)*unit))
    def box(x0,y0,x1,y1,z0,z1,top,front):
        d.polygon([p(x0,y0,z1),p(x1,y0,z1),p(x1,y1,z1),p(x0,y1,z1)],fill=top)
        d.polygon([p(x0,y1,z1),p(x1,y1,z1),p(x1,y1,z0),p(x0,y1,z0)],fill=front)
    if name=='hvac-unit':
        box(-23,-58,23,58,0,3,'#788b78','#465e4c')
        box(-24,-60,24,60,3,30,'#acb8a2','#728d79')
        box(-24,-60,24,60,30,32,'#c2c8ae','#81977f')
        for y in [-30,30]:
            c=p(0,y,32);rx=16*unit;ry=8*unit
            d.ellipse((c[0]-rx,c[1]-ry,c[0]+rx,c[1]+ry),fill='#344f41',outline='#879c83',width=5)
            for angle in range(0,360,45):
                a=math.radians(angle);d.line((c[0],c[1],c[0]+rx*.85*math.cos(a),c[1]+ry*.85*math.sin(a)),fill='#647f68',width=5)
            d.ellipse((c[0]-12,c[1]-6,c[0]+12,c[1]+6),fill='#b0bda0')
        for z in range(6,27,3):d.line([p(-20,60.1,z),p(20,60.1,z)],fill='#3f604c',width=4)
        prompt='one old hospital outdoor industrial ventilation condenser unit, north south long axis, exactly TWO circular fan grilles on its TOP, round top fans appear as shortened ellipses, pale sage gray steel body, dark ventilation louvers on near front face, convincing mechanical frame and small bolts, slightly elevated orthographic camera thirty degrees above ground, complete single unit with margin'
    elif name=='hardcase':
        box(-24,-12,24,12,0,15,'#a6b7a0','#597863')
        box(-24,-12,24,12,15,18,'#c4cbb3','#7c957b')
        for x in [-18,14]:box(x,12.1,x+4,12.5,7,16,'#bdc6ad','#687e64')
        d.line([p(-6,-3,18),p(-6,-3,24),p(6,-3,24),p(6,-3,18)],fill='#4a6854',width=9)
        prompt='single closed portable hard equipment case, horizontal long body, sage gray green metal and matte ivory lid, dark carry handle, two small steel latches on front, subtle material wear and realistic seams, no logo or cross or text, slightly elevated orthographic camera thirty degrees above ground, whole object on plain warm ivory background'
    else:
        box(-36,-24,36,24,0,20,'#b9a980','#95815f')
        d.polygon([p(-3,-24,20.1),p(3,-24,20.1),p(3,24,20.1),p(-3,24,20.1)],fill='#d0c49b')
        d.polygon([p(-3,24.1,0),p(3,24.1,0),p(3,24.1,20),p(-3,24.1,20)],fill='#bdad7f')
        d.polygon([p(10,24.2,5),p(24,24.2,5),p(24,24.2,13),p(10,24.2,13)],fill='#d7cfaf')
        prompt='one sealed corrugated cardboard medical supply carton, wide horizontal box, warm desaturated brown fiber texture, closed top flaps sealed with pale packing tape, small blank shipping label on front, gently worn corners, realistic folded cardboard construction, slightly elevated orthographic camera thirty degrees above ground, whole object with margin, no text or logo'
    im.save(LOCAL/'input'/f'{name}-reference.png');return prompt

def generate():
    runner.ART=ART;runner.SOURCE=SOURCE;runner.pipeline.SOURCE=SOURCE
    runner.SPECS={name:(0,0,0,size) for name,size in SIZES.items()}
    runner.GENERATION_SETTINGS={name:{'seed':20116601+i*101,'denoise':.55,'cfg':6.0} for i,name in enumerate(SIZES)}
    runner.reference=reference;runner.generate()

def banks():
    source=ROOT/'art-tests/expedition/art/hospital/ward-v3/medicine-bank.png'
    src=Image.open(source).convert('RGBA')
    old=Image.open(ROOT/'art-tests/expedition/art/hospital/v1/filing.png').convert('RGB').crop((15,26,32,43))
    patch=np.asarray(old).mean(axis=2);patch=np.clip((patch-np.median(patch))*.18,-5,5)
    for family in ['medical','filing','linen','utility']:
        for length in [96,120,168,216]:
            h=length*2+32;im=Image.new('RGBA',(96,h))
            im.alpha_composite(src.crop((0,0,96,8)),(0,0))
            for y in range(8,h-24,80):
                part=src.crop((0,8,96,88));im.alpha_composite(part.crop((0,0,96,min(80,h-24-y))),(0,y))
            im.alpha_composite(src.crop((0,248,96,272)),(0,h-24))
            if family!='medical':
                a=np.asarray(im).copy();rgb=a[:,:,:3].astype(float);lum=rgb.mean(axis=2)
                tint={'filing':(8,2,-9),'linen':(5,7,0),'utility':(-4,4,-2)}[family]
                for i,offset in enumerate(tint):a[:,:,i]=np.clip(lum+offset,0,255)
                im=Image.fromarray(a);d=ImageDraw.Draw(im)
                d.rectangle((77,8,91,h-24),fill='#506d59')
                for y in range(11,h-35,20):
                    if family=='linen':
                        d.rectangle((79,y,89,y+11),fill='#cbd0b8');d.line((79,y+6,89,y+6),fill='#98ad93',width=2)
                    else:
                        d.rectangle((78,y,90,y+16),fill='#98a78d' if family=='filing' else '#7a9680',outline='#5f785f')
                        d.line((82,y+7,87,y+7),fill='#d1d1b5',width=2)
            a=np.asarray(im).copy();yy,xx=np.indices(a.shape[:2]);grain=patch[yy%17,xx%17]
            active=(xx>4)&(xx<74)&(yy>8)&(yy<h-24)&(a[:,:,3]>0)
            for channel in range(3):a[:,:,channel][active]=np.clip(a[:,:,channel][active].astype(float)+grain[active],0,255)
            im=Image.fromarray(a);im.save(ART/f'bank-{family}-{length}.png')
    return hashlib.sha256(source.read_bytes()).hexdigest()

def export():
    extraction.SOURCE=SOURCE
    report={'camera_elevation':30,'fit':'uniform, bottom centre','bank_source_sha256':banks(),'assets':{}}
    for name,size in SIZES.items():
        im=flood_cutout(name);im.thumbnail(size,Image.Resampling.LANCZOS)
        rgb=ImageEnhance.Color(im.convert('RGB')).enhance(.7).quantize(colors=64).convert('RGB');rgb.putalpha(im.getchannel('A'))
        out=Image.new('RGBA',size);out.alpha_composite(rgb,((size[0]-rgb.width)//2,size[1]-rgb.height));out.save(ART/f'{name}.png')
        if name=='hvac-unit':
            # Fan grilles lie in the horizontal top plane: elliptic ratio ~sin(30°).
            d=ImageDraw.Draw(out)
            for y in [50,109]:
                d.ellipse((16,y-15,80,y+15),outline='#81917e',width=2)
                d.ellipse((21,y-12,75,y+12),outline='#677d68',width=1)
            out.save(ART/f'{name}.png')
        report['assets'][name]={'canvas':size,'body':rgb.size,'source_sha256':hashlib.sha256((SOURCE/f'{name}.png').read_bytes()).hexdigest()}
    big=Image.open(ART/'carton.png').convert('RGBA');small=Image.new('RGBA',(96,96))
    for region,x in [((0,0,32,96),0),((56,0,88,96),32),((112,0,144,96),64)]:small.alpha_composite(big.crop(region),(x,0))
    small.save(ART/'carton-small.png')
    report['layout_sha256']=hashlib.sha256((ROOT/'art-tests/expedition/data/hospital_demo.json').read_bytes()).hexdigest()
    report['bank_grain_source_sha256']=hashlib.sha256((ROOT/'art-tests/expedition/art/hospital/v1/filing.png').read_bytes()).hexdigest()
    report['assembly']='Long banks use one head, repeating middle panels and one foot; family-specific contents on the same carcass. Small carton uses three horizontal slices, never stretches a whole box. HVAC fan grilles are drawn in the shared horizontal top plane.'
    report['outputs']={p.name:hashlib.sha256(p.read_bytes()).hexdigest() for p in sorted(ART.glob('*.png'))}
    (ART/'manifest.json').write_text(json.dumps(report,indent=2));print(json.dumps(report),flush=True)

if __name__=='__main__':globals()[sys.argv[1]]()
