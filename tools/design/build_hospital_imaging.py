"""Imaging/lab presentation; reuse monitored local runner and fixed camera."""
from pathlib import Path
import sys,json,math,hashlib,collections
import numpy as np
from PIL import Image,ImageDraw,ImageEnhance,ImageOps
sys.path.insert(0,str(Path(__file__).resolve().parent))
import build_hospital_surgery as runner
ROOT=runner.ROOT;LOCAL=runner.LOCAL
ART=ROOT/'art-tests/expedition/art/hospital/imaging-v6';SOURCE=ART/'source'
for p in [ART,SOURCE]:p.mkdir(parents=True,exist_ok=True)
(SOURCE/'.gdignore').touch()
SIZES={'imaging-bed':(144,144),'lab-bench':(96,352),'lab-table':(96,216)}

def reference(name):
    imaging=name=='imaging-bed';micro=name=='microscope'
    im=Image.new('RGB',(768,640) if imaging else ((512,512) if micro else (512,768)),'#e7e4db');d=ImageDraw.Draw(im)
    unit=6 if imaging else (10 if micro else 3.5);ox,oy=(384,360) if imaging else ((256,360) if micro else (256,440))
    def p(x,y,z):return (round(ox+x*unit),round(oy+(y*.5-z*math.sqrt(3)/2)*unit))
    def box(x0,y0,x1,y1,z0,z1,top,front):
        d.polygon([p(x0,y0,z1),p(x1,y0,z1),p(x1,y1,z1),p(x0,y1,z1)],fill=top)
        d.polygon([p(x0,y1,z1),p(x1,y1,z1),p(x1,y1,z0),p(x0,y1,z0)],fill=front)
    if micro:
        box(-9,-6,9,6,0,3,'#ccd2bc','#839d87')
        d.line([p(6,0,3),p(6,0,20),p(-5,0,26)],fill='#b8c7af',width=30,joint='curve')
        d.line([p(-5,0,26),p(-10,0,28)],fill='#3c5b4b',width=20)
        box(-8,-5,5,5,10,12,'#617f6a','#3e614d')
        box(-6,-2,-2,2,13,19,'#b5c4ad','#688972')
        knob=p(6,1,16);d.ellipse((knob[0]-18,knob[1]-18,knob[0]+18,knob[1]+18),fill='#4b6d57',outline='#91aa8d',width=5)
        prompt='ONE upright laboratory microscope, recognizable bent C support arm, dark angled eyepiece tube at top LEFT, objective above a dark horizontal specimen stage, pale sage ivory metal stand and broad weighted base, side-front orthographic RPG view thirty degrees above ground, complete isolated scientific microscope only, not a cupboard or rack'
    elif imaging:
        box(-29,-10,29,10,0,3,'#adb8a4','#5a7564')
        box(-8,-7,8,7,3,15,'#b8c2af','#7e9583')
        box(-36,-18,36,18,14,18,'#c5cbb7','#7c9582')
        box(-33,-16,33,16,18,20,'#7a9e90','#4f7564')
        box(-36,-13,-29,13,0,21,'#b4c0aa','#7b9580')
        points=[p(-20+16*math.cos(math.radians(a)),-5,27+25*math.sin(math.radians(a))) for a in range(50,311,3)]
        d.line(points,fill='#6d8a76',width=round(unit*5),joint='curve')
        d.line(points,fill='#c8cfb8',width=round(unit*3),joint='curve')
        for angle in [50,310]:
            x=-20+16*math.cos(math.radians(angle));z=27+25*math.sin(math.radians(angle))
            box(x-5,-10,x+5,0,z-3,z+3,'#cbd1bc','#8aa18d')
        prompt='one compact hospital imaging examination table with a connected C-shaped radiography arm at the LEFT, open C arc in a vertical plane opening to the right, small upper imaging head and lower detector, muted sage examination couch extending horizontally RIGHT on a steel pedestal, no pillow or blanket, clear complete connected C silhouette and entire table, slightly elevated orthographic view from SOUTH at thirty degrees'
    else:
        depth=288 if name=='lab-bench' else 144
        box(-24,-depth/2,24,depth/2,2,29,'#a9b8a4','#7b9581')
        box(-25,-depth/2-1,25,depth/2+1,29,32,'#d0d2ba','#9dac95')
        box(-22,-depth/2,22,depth/2,0,2,'#7c927e','#4b6451')
        for x0,x1 in [(-22,-1),(1,22)]:
            d.polygon([p(x0,depth/2+.1,4),p(x1,depth/2+.1,4),p(x1,depth/2+.1,26),p(x0,depth/2+.1,26)],fill='#91a891',outline='#5c7961',width=2)
            x=x1-4 if x0<0 else x0+4
            d.line([p(x,depth/2+.2,14),p(x,depth/2+.2,21)],fill='#d2d4b9',width=3)
        y=depth/2-26
        box(-3,y-6,11,y+7,32,34,'#d0d5bb','#7a9783')
        arm=[p(6,y,34),p(8,y,43),p(2,y,49),p(-4,y,48)]
        d.line(arm,fill='#6d8e7b',width=round(unit*3),joint='curve')
        d.line([p(-5,y,48),p(-9,y,51)],fill='#3c5d4d',width=round(unit*2))
        box(-5,y-4,4,y+4,38,39,'#779582','#4c6c59')
        for yy in ([-depth/2+22,-12] if name=='lab-bench' else [-depth/2+25]):
            box(-14,yy-6,13,yy+6,32,34,'#b7c4a9','#799379')
            for x in [-9,-3,3,9]:box(x,yy-3,x+2,yy+1,34,40,'#d4d7b8','#8aa88b')
        prompt='one NORTH SOUTH aligned hospital laboratory workbench, '+('long continuous bench with three separated work areas' if name=='lab-bench' else 'short deep lab bench')+', ivory countertop, sage gray metal doors at near SOUTH end, a small detailed microscope at near end, tube rack and shallow specimen trays on the worktop, equipment sits on the original tabletop, orthographic camera thirty degrees above ground from SOUTH, maintain vertical long axis and coherent shortened top planes, whole object with margin'
    # Subtle pre-existing surface grain avoids a purely flat shape guide.
    a=np.asarray(im).copy();bg=np.array([231,228,219]);mask=np.linalg.norm(a.astype(float)-bg,axis=2)>35
    yy,xx=np.indices(a.shape[:2]);grain=((xx*37+yy*53)%13-6)*.45
    a[mask]=np.clip(a.astype(float)+grain[:,:,None],0,255)[mask]
    Image.fromarray(a).save(LOCAL/'input'/f'{name}-reference.png')
    return prompt

def generate():
    runner.ART=ART;runner.SOURCE=SOURCE;runner.pipeline.SOURCE=SOURCE
    runner.SPECS={name:(0,0,0,size) for name,size in {'imaging-bed':(144,144),'microscope':(48,64)}.items()}
    runner.GENERATION_SETTINGS={name:{'seed':20115501+i*101,'denoise':.52 if name=='imaging-bed' else .58,'cfg':6.0} for i,name in enumerate(runner.SPECS)}
    runner.reference=reference;runner.generate()

def cutout(name):
    im=Image.open(SOURCE/f'{name}.png').convert('RGB');a=np.asarray(im).astype(float)
    bg=np.median(np.concatenate([a[0],a[-1],a[:,0],a[:,-1]]),axis=0)
    candidate=np.linalg.norm(a-bg,axis=2)<16;h,w=candidate.shape;seen=np.zeros((h,w),bool);q=collections.deque()
    for x in range(w):
        for y in [0,h-1]:
            if candidate[y,x]:seen[y,x]=True;q.append((x,y))
    for y in range(h):
        for x in [0,w-1]:
            if candidate[y,x] and not seen[y,x]:seen[y,x]=True;q.append((x,y))
    while q:
        x,y=q.popleft()
        for xx,yy in [(x-1,y),(x+1,y),(x,y-1),(x,y+1)]:
            if 0<=xx<w and 0<=yy<h and candidate[yy,xx] and not seen[yy,xx]:seen[yy,xx]=True;q.append((xx,yy))
    im=im.convert('RGBA');im.putalpha(Image.fromarray((~seen).astype('uint8')*255));return im.crop(im.getbbox())

def export():
    report={'camera':{'elevation':30,'ground_depth':.5,'height':math.sqrt(3)/2},'assets':{}}
    for name,size in {'imaging-bed':(144,144),'microscope':(24,32)}.items():
        im=cutout(name);im.thumbnail(size,Image.Resampling.LANCZOS)
        rgb=ImageEnhance.Color(im.convert('RGB')).enhance(.7).quantize(colors=64).convert('RGB');rgb.putalpha(im.getchannel('A'))
        out=Image.new('RGBA',size);out.alpha_composite(rgb,((size[0]-rgb.width)//2,size[1]-rgb.height));out.save(ART/f'{name}.png')
        report['assets'][name]={'canvas':size,'body':rgb.size,'source_sha256':hashlib.sha256((SOURCE/f'{name}.png').read_bytes()).hexdigest()}
    # Assemble accepted material surfaces and independent equipment modules.
    # Plane UVs may repeat; furniture geometry and the equipment sprites never stretch.
    metal=Image.open(ROOT/'art-tests/expedition/art/hospital/surgery-v5/source/instrument-wide.png').convert('RGB')
    top=metal.crop((163,65,617,134)).resize((96,48),Image.Resampling.LANCZOS)
    front=metal.crop((173,222,303,312)).resize((96,56),Image.Resampling.LANCZOS)
    microscope=Image.open(ART/'microscope.png').convert('RGBA')
    for name,size in [('lab-bench',(96,352)),('lab-table',(96,216))]:
        out=Image.new('RGBA',size);d=ImageDraw.Draw(out);face=size[1]-56;start=8 if name=='lab-bench' else 16
        for y in range(start,face,48):out.paste(top.crop((0,0,96,min(48,face-y))),(0,y))
        out.paste(front,(0,face))
        d.rectangle((0,start,3,face+53),fill='#748e7c');d.rectangle((92,start,95,face+53),fill='#587561')
        d.line((4,face,91,face),fill='#d0d3b9',width=2);d.line((4,face+3,91,face+3),fill='#657f6c',width=2)
        for x in [5,49]:
            d.rectangle((x,face+7,x+40,face+48),outline='#627d67',width=2)
            d.line((x+25,face+17,x+32,face+17),fill='#d4d6bd',width=2)
        d.rectangle((4,size[1]-5,91,size[1]-1),fill='#405d49')
        anchor=face-22;out.alpha_composite(microscope,((96-microscope.width)//2,anchor-microscope.height))
        for y in ([48,136] if name=='lab-bench' else [48]):
            d.rectangle((22,y+16,73,y+24),fill='#789481');d.line((23,y+17,72,y+17),fill='#bdc9ad',width=2)
            for x in [28,40,52,64]:
                d.rounded_rectangle((x,y,x+5,y+18),2,fill='#9bbba6')
                d.rectangle((x-1,y,x+6,y+3),fill='#d9d8bc')
        out.save(ART/f'{name}.png')
        report['assets'][name]={'canvas':size,'method':'orthographic countertop/front planes with repeated material UV, independently generated microscope and same-camera tube modules','original_footprint':[48,144 if name=='lab-bench' else 72]}
    path=ROOT/'art-tests/expedition/art/hospital/v1/desk-48.png';im=Image.open(path).convert('RGBA');a=np.asarray(im).copy();r,g,b=[a[:,:,i].astype(float) for i in range(3)]
    mask=(r>g*1.08)&(g>b*1.03);lum=(r+g+b)/3
    for i,offset in enumerate([-4,8,0]):a[:,:,i][mask]=np.clip(lum[mask]+offset,0,255)
    Image.fromarray(a).save(ART/'console.png')
    report['console_source_sha256']=hashlib.sha256(path.read_bytes()).hexdigest()
    report['bench_material_source_sha256']=hashlib.sha256((ROOT/'art-tests/expedition/art/hospital/surgery-v5/source/instrument-wide.png').read_bytes()).hexdigest()
    report['selection']='Whole-bench generated shelving variants rejected; final long/short benches use material UV planes and independent equipment modules. These images add no separate inventories or interactions.'
    report['output_sha256']={p.name:hashlib.sha256(p.read_bytes()).hexdigest() for p in sorted(ART.glob('*.png'))}
    report['layout_sha256']=hashlib.sha256((ROOT/'art-tests/expedition/data/hospital_demo.json').read_bytes()).hexdigest()
    (ART/'manifest.json').write_text(json.dumps(report,indent=2));print(json.dumps(report),flush=True)

if __name__=='__main__':globals()[sys.argv[1]]()
