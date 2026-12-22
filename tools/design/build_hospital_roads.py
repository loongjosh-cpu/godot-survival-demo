"""Hospital road v2: continuous material + dual-grid connections + sparse overlays.

Uses reviewed local ComfyUI materials; no new models, gameplay RNG or geometry.
Run with the project's existing Python environment containing Pillow and NumPy.
"""
from pathlib import Path
import hashlib,json,math,random,sys
import numpy as np
from PIL import Image,ImageDraw,ImageFilter,ImageFont
sys.path.insert(0,str(Path(__file__).resolve().parent))
from material_processing import periodic_component

ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'art-tests/expedition/art/hospital/roads-v2'
EVIDENCE=ROOT/'art-tests/evidence'
OUT.mkdir(parents=True,exist_ok=True)
CELL=24;TILE=48;PHASE=8;PERIOD=TILE*PHASE
SOURCE=ROOT/'art-tests/expedition/art/school/materials-v1/ground'
LAYOUT=ROOT/'art-tests/expedition/data/hospital_demo.json'

def material(name,base):
    im=Image.open(SOURCE/f'{name}-atlas.png').convert('RGB').resize((PERIOD,PERIOD),Image.Resampling.LANCZOS)
    a=periodic_component(np.asarray(im).astype(float));lum=a.mean(axis=2)
    broad=np.asarray(Image.fromarray(np.clip(lum,0,255).astype('uint8')).filter(ImageFilter.GaussianBlur(5))).astype(float)
    grain=np.clip((lum-broad)*1.8,-9,9)
    cloud=np.clip((broad-broad.mean())*.65,-5,5)
    result=np.clip(np.array(base)[None,None,:]+grain[:,:,None]+cloud[:,:,None],0,255).astype('uint8')
    # Sparse aggregate clusters, not high-contrast independent pixels everywhere.
    rng=random.Random(19112026 if name=='asphalt' else 19112027)
    im=Image.fromarray(result);d=ImageDraw.Draw(im)
    for _ in range(850 if name=='asphalt' else 300):
        x,y=rng.randrange(2,PERIOD-3),rng.randrange(2,PERIOD-3)
        v=rng.choice([-11,-8,7,10]);col=tuple(max(0,min(255,c+v)) for c in base)
        d.rectangle((x,y,x+rng.choice([0,1,2]),y+rng.choice([0,1])),fill=col)
    a=np.asarray(im).copy();a[-1]=a[0];a[:,-1]=a[:,0]
    return a

def terrain_grid():
    level=json.loads(LAYOUT.read_text(encoding='utf-8'))['levels'][0]
    cells={}
    for surface in level['surfaces']:
        x,y,w,h=surface['rect']
        for cy in range(round(y/CELL),round((y+h)/CELL)):
            for cx in range(round(x/CELL),round((x+w)/CELL)):
                cells[cx,cy]=surface['kind']
    return cells

def decal(kind,variant):
    # Transparent 96px canvases represent 48-world-pixel patches, never obstacles.
    im=Image.new('RGBA',(96,96));d=ImageDraw.Draw(im);rng=random.Random(19300+kind*101+variant)
    if kind==0: # fine, shallow surface cracks
        pts=[(7,25+variant*6)]
        for x in range(20,91,14):pts.append((x,max(9,min(86,pts[-1][1]+rng.randrange(-15,16)))))
        d.line(pts,fill=(48,54,47,185),width=2)
        for x,y in pts[1:-1:2]:
            d.line([(x,y),(x-7,y+11),(x-4,y+19)],fill=(55,61,51,145),width=1)
    elif kind==1: # flush repair, same height as surrounding tarmac
        pts=[]
        for i in range(11):
            angle=i*math.tau/11;radius=rng.uniform(25,38)
            pts.append((round(48+math.cos(angle)*radius),round(48+math.sin(angle)*radius*.85)))
        mask=Image.new('L',(96,96));md=ImageDraw.Draw(mask);md.polygon(pts,fill=115)
        mask=mask.filter(ImageFilter.GaussianBlur(.65))
        pixels=np.zeros((96,96,4),np.uint8);pixels[:,:,:3]=[64,71,63];pixels[:,:,3]=np.asarray(mask)
        noise=np.random.default_rng(1911+variant).integers(-5,6,(96,96))
        pixels[:,:,:3]=np.clip(pixels[:,:,:3].astype(int)+noise[:,:,None],0,255)
        im=Image.fromarray(pixels)
    elif kind==2: # quiet rubbed wear, no directional arrow
        for _ in range(45):
            x,y=rng.randrange(15,76),rng.randrange(24,72)
            d.line((x,y,x+rng.randrange(2,10),y+rng.randrange(-1,2)),fill=(141,139,112,rng.randrange(12,36)),width=1)
    else: # small closed iron cover, decorative and noninteractive
        d.ellipse((27,27,69,69),fill=(69,76,68,255),outline=(46,54,46,255),width=2)
        d.ellipse((31,31,65,65),outline=(115,121,104,210),width=1)
        for y in range(35,65,6):d.line((35,y,61,y),fill=(47,56,47,230),width=2)
        for x,y in [(30,47),(66,47)]:d.rectangle((x,y,x+2,y+2),fill=(134,139,117,220))
    return im

def build():
    road=material('asphalt',(77,82,77));paving=material('concrete',(163,162,147))
    road_im=Image.fromarray(road);road_im.save(OUT/'asphalt-period.png')
    pd=ImageDraw.Draw(Image.fromarray(paving))
    paving_im=Image.fromarray(paving);pd=ImageDraw.Draw(paving_im)
    for y in range(0,PERIOD,48):
        pd.line((0,y,PERIOD-1,y),fill=(139,142,129),width=1)
        pd.line((0,y+1,PERIOD-1,y+1),fill=(172,171,153),width=1)
        for x in range(-96+(48 if (y//48)%2 else 0),PERIOD,96):
            pd.line((x,y+2,x,min(y+47,PERIOD-1)),fill=(139,142,129),width=1)
    paving=np.asarray(paving_im).copy();paving_im.save(OUT/'paving-period.png')
    pave_atlas=Image.new('RGB',(PERIOD,PERIOD))
    # This atlas is spatial: neighbouring tile coordinates use neighbouring patches.
    for py in range(PHASE):
        for px in range(PHASE):
            pave_atlas.paste(paving_im.crop((px*TILE,py*TILE,(px+1)*TILE,(py+1)*TILE)),(px*TILE,py*TILE))
    pave_atlas.save(OUT/'paving-atlas.png')
    atlas=Image.new('RGBA',(16*TILE,PHASE*PHASE*TILE))
    yy,xx=np.mgrid[0:TILE,0:TILE];u=xx/(TILE-1);v=yy/(TILE-1)
    coverage=[]
    for phase in range(PHASE*PHASE):
        # Dual display starts half a world cell earlier than the logical grid.
        gx=xx+(phase%PHASE)*TILE-TILE//2;gy=yy+(phase//PHASE)*TILE-TILE//2
        sample=road[gy%PERIOD,gx%PERIOD]
        for bits in range(16):
            c=[float(bool(bits&(1<<i))) for i in range(4)]
            field=c[0]*(1-u)*(1-v)+c[1]*u*(1-v)+c[2]*(1-u)*v+c[3]*u*v
            dx=(c[1]-c[0])*(1-v)+(c[3]-c[2])*v
            dy=(c[2]-c[0])*(1-u)+(c[3]-c[1])*u
            distance=(field-.5)*47/np.maximum(np.hypot(dx,dy),.01)
            inside=field>=.5
            rgba=np.zeros((TILE,TILE,4),np.uint8);rgba[:,:,:3]=sample
            rgba[:,:,3]=inside.astype('uint8')*255
            if bits not in [0,15]:
                dust=(distance<0)&(distance>=-5)
                rgba[dust,:3]=[103,104,80]
                rgba[dust,3]=np.clip((distance[dust]+5)/5*68,0,68).astype('uint8')
                curb=inside&(distance<4)
                grain=((gx*13+gy*7)%7-3)
                rgba[curb,:3]=np.clip(np.array([143,149,132])+grain[curb,None],0,255)
                tangent=np.where(np.abs(dx)>np.abs(dy),gy,gx)
                joint=curb&(tangent%48<2)
                rgba[joint,:3]=[99,108,91]
                shadow=inside&(distance>=4)&(distance<5.2)
                rgba[shadow,:3]=[62,70,60]
            if phase==0:coverage.append(inside)
            atlas.alpha_composite(Image.fromarray(rgba),(bits*TILE,phase*TILE))
    atlas.save(OUT/'road-atlas.png')
    decal_atlas=Image.new('RGBA',(4*96,4*96))
    for kind in range(4):
        for variant in range(4):decal_atlas.alpha_composite(decal(kind,variant),(variant*96,kind*96))
    decal_atlas.save(OUT/'overlays.png')
    cells=terrain_grid();placements=[];rng=random.Random(19112026)
    candidates=[p for p in sorted(cells) if cells[p]=='road' and all(cells.get((p[0]+dx,p[1]+dy))=='road' for dx in range(-2,3) for dy in range(-2,3))]
    rng.shuffle(candidates)
    for cx,cy in candidates:
        p=[cx*CELL+12,cy*CELL+12]
        if any(math.dist(p,a['center'])<150 for a in placements):continue
        kind=[0,0,0,1,1,2,2,3][len(placements)%8]
        placements.append({'center':p,'kind':kind,'variant':rng.randrange(4),'world_size':48})
    meta={'density':2,'world_cell':CELL,'tile_pixels':TILE,'connection_masks':16,'phase_grid':PHASE,
          'phase_period_world':PERIOD/2,'road_cells':sum(k=='road' for k in cells.values()),'overlays':placements,
          'layout_sha256':hashlib.sha256(LAYOUT.read_bytes()).hexdigest(),
          'sources':{name:{'path':str((SOURCE/f'{name}-atlas.png').relative_to(ROOT)),'sha256':hashlib.sha256((SOURCE/f'{name}-atlas.png').read_bytes()).hexdigest()} for name in ['asphalt','concrete']},
          'scope':'Hospital visual road only. No geometry, item, movement, noise, weather or RNG changes.',
          'references':['https://www.slynyrd.com/blog/2023/3/26/pixelblog-43-top-down-tiles-part-2','https://github.com/jess-hammer/dual-grid-tilemap-system-godot']}
    (OUT/'manifest.json').write_text(json.dumps(meta,ensure_ascii=False,indent=2),encoding='utf-8')
    # Independent adjacency checks: all logical corner-compatible horizontal and
    # vertical mask pairs have matching opaque coverage on their shared boundary.
    checks=0
    for a in range(16):
        for b in range(16):
            if ((a>>1)&1)==(b&1) and ((a>>3)&1)==((b>>2)&1):
                assert np.array_equal(coverage[a][:,-1],coverage[b][:,0]);checks+=1
            if ((a>>2)&1)==(b&1) and ((a>>3)&1)==((b>>1)&1):
                assert np.array_equal(coverage[a][-1],coverage[b][0]);checks+=1
    # Every road-cell centre corresponds to an occupied corner in all four
    # neighbouring display tiles; cosmetic rounding cannot erase a narrow route.
    roadcells=[p for p,k in cells.items() if k=='road']
    offsets=[(-1,-1),(0,-1),(-1,0),(0,0)]
    for cx,cy in roadcells:
        for tx,ty,bit in [(cx,cy,3),(cx+1,cy,2),(cx,cy+1,1),(cx+1,cy+1,0)]:
            bits=sum(1<<i for i,(dx,dy) in enumerate(offsets) if cells.get((tx+dx,ty+dy))=='road')
            assert bits&(1<<bit);checks+=1
    for entry in placements:
        cx,cy=int(entry['center'][0]//CELL),int(entry['center'][1]//CELL)
        assert all(cells.get((cx+dx,cy+dy))=='road' for dx in range(-2,3) for dy in range(-2,3));checks+=1
    report={'checks':checks,'failures':0,'road_cells':len(roadcells),'overlays':len(placements),'atlas_tiles':1024,'geometry_hash':meta['layout_sha256'],'note':'Coverage/placement checks do not establish visual quality or AI pressure balance.'}
    (EVIDENCE/'hospital-road-build.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
    # Preview the 16 connection shapes at 4x. It is an asset sheet, not a map.
    sheet=Image.new('RGB',(4*192,4*216),(35,48,40))
    font=ImageFont.truetype('C:/Windows/Fonts/msyh.ttc',15)
    for bits in range(16):
        tile=atlas.crop((bits*48,0,(bits+1)*48,48)).resize((176,176),Image.Resampling.NEAREST)
        x,y=(bits%4)*192,(bits//4)*216
        ImageDraw.Draw(sheet).rectangle((x+8,y+25,x+183,y+200),fill=(105,116,91))
        ImageDraw.Draw(sheet).text((x+8,y+3),f'Mask {bits:04b}',font=font,fill='#d3d9c5')
        sheet.paste(tile,(x+8,y+25),tile)
    sheet.save(EVIDENCE/'hospital-road-connections.png')
    print(json.dumps(report),flush=True)

if __name__=='__main__':build()
