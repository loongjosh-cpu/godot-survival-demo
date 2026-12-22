"""Material-composite four original planters and the original shelter at their exact canvases."""
from pathlib import Path
import hashlib,json
import numpy as np
from PIL import Image,ImageDraw,ImageFilter,ImageChops
from material_processing import periodic_component

ROOT=Path(__file__).resolve().parents[2];base=Path('D:/AI-Art/ComfyUI')
materials=ROOT/'art-tests/expedition/art/school/materials-v1'
out=materials/'garden';out.mkdir(exist_ok=True)
evidence=ROOT/'art-tests/evidence/school-garden-materials'
soil_path=base/'output/local-test/garden/school_outdoor_soil_v1_00001_.png'
foliage_path=ROOT/'art-tests/expedition/art/school/atrium-planter-v1.png'
stone_path=materials/'facade/stone.png';roof_path=materials/'landscape/roof-metal.png'
stone=Image.open(stone_path).convert('RGB');roof=Image.open(roof_path).convert('RGB')
S=3
def tinted(image,color,contrast=1):
    p=np.asarray(image.convert('RGB'),dtype=np.float32)
    return Image.fromarray(np.clip((p-p.mean(axis=(0,1)))*contrast+color,0,255).astype('uint8'))
def fill(canvas,rect,source,color,phase=(0,0)):
    box=tuple(round(v*S) for v in rect);size=(box[2]-box[0],box[3]-box[1]);tile=tinted(source,np.array(color))
    pixels=np.asarray(tile);yy=(np.arange(size[1])+phase[1])%tile.height;xx=(np.arange(size[0])+phase[0])%tile.width
    canvas.paste(Image.fromarray(pixels[yy[:,None],xx[None,:]]).convert('RGBA'),box[:2])
def line(canvas,points,color,width=1):
    ImageDraw.Draw(canvas).line([(round(x*S),round(y*S)) for x,y in points],fill=color,width=round(width*S))
soil_pixels=periodic_component(np.asarray(Image.open(soil_path).convert('RGB'),dtype=np.float32))
delta=soil_pixels-soil_pixels.mean(axis=(0,1));delta*=min(1,9/max(float((delta@np.array([.2126,.7152,.0722])).std()),.01))
soil=Image.fromarray(np.clip(delta+[76,64,45],0,255).astype('uint8'))
foliage=Image.open(foliage_path).convert('RGBA')
pixels=np.asarray(foliage).copy();r,g,b=[pixels[:,:,i].astype(float) for i in range(3)]
mask=(g>r*.98)&(b<g*.72)&(g>30)&(pixels[:,:,3]>0)
alpha=Image.fromarray(np.where(mask,255,0).astype('uint8')).filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(.35))
foliage.putalpha(ImageChops.multiply(foliage.getchannel('A'),alpha))
patches=[foliage.crop(box) for box in [(40,56,104,120),(104,54,168,118),(168,60,232,124),(52,106,116,170),(116,106,180,170),(180,102,244,166)]]
for i,patch in enumerate(patches):
    yy,xx=np.mgrid[-1:1:complex(patch.height),-1:1:complex(patch.width)]
    angle=np.arctan2(yy,xx);radius=np.sqrt(xx*xx+yy*yy)
    edge=.88+.08*np.sin(5*angle+i)+.05*np.sin(9*angle-i)
    organic=Image.fromarray(np.clip((edge-radius)*8,0,1).__mul__(255).astype('uint8'))
    patch.putalpha(ImageChops.multiply(patch.getchannel('A'),organic))

for variant in range(4):
    rng=np.random.default_rng(11092031+variant);canvas=Image.new('RGBA',(864,492))
    fill(canvas,(0,0,288,164),stone,(143,144,128))
    fill(canvas,(10,10,278,150),soil,(76,64,45),(variant*137,variant*211))
    leaves=Image.new('RGBA',canvas.size)
    positions=[]
    for attempt in range(5000):
        point=rng.uniform([22,20],[266,136])
        if all(np.linalg.norm(point-other)>=22 for other in positions):positions.append(point)
        if len(positions)==40:break
    assert len(positions)==40
    for cx,cy in positions:
        patch=patches[int(rng.integers(len(patches)))].copy()
        if rng.integers(2):patch=patch.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        patch=patch.rotate(float(rng.uniform(-25,25)),resample=Image.Resampling.BICUBIC,expand=True)
        w=float(rng.uniform(32,42));h=float(rng.uniform(24,34));factor=min(w*S/patch.width,h*S/patch.height)
        patch=patch.resize((round(patch.width*factor),round(patch.height*factor)),Image.Resampling.LANCZOS)
        leaves.alpha_composite(patch,(round(cx*S-patch.width/2),round(cy*S-patch.height/2)))
    soil_mask=Image.new('L',canvas.size);ImageDraw.Draw(soil_mask).rectangle((30,30,833,449),fill=255)
    leaves.putalpha(ImageChops.multiply(leaves.getchannel('A'),soil_mask));canvas.alpha_composite(leaves)
    fill(canvas,(0,0,288,8),stone,(170,168,148))
    fill(canvas,(0,8,10,152),stone,(150,151,135))
    fill(canvas,(278,8,288,152),stone,(125,130,116))
    fill(canvas,(0,152,288,164),stone,(112,120,105))
    line(canvas,[(0,152),(288,152)],(156,158,137,255),1)
    line(canvas,[(10,10),(278,10)],(78,83,68,255),.67)
    for x in range(48,288,48):
        line(canvas,[(x,1),(x,7)],(128,132,115,255),.67)
        line(canvas,[(x,153),(x,163)],(84,96,83,255),.67)
    canvas.save(out/f'planter-{variant}.png')

canvas=Image.new('RGBA',(648,1176))
fill(canvas,(0,0,216,392),roof,(105,122,114))
fill(canvas,(4,4,212,376),roof,(136,148,136))
for y in range(40,374,48):
    line(canvas,[(4,y),(212,y)],(83,102,92,255),1)
    line(canvas,[(4,y+1),(212,y+1)],(156,167,149,255),.67)
# Existing two structural edge strips and front beam, all inside the old silhouette.
for x in [8,204]:fill(canvas,(x,8,x+4,392),stone,(168,171,149))
fill(canvas,(0,380,216,392),roof,(73,94,83))
line(canvas,[(0,380),(216,380)],(140,153,133,255),1)
canvas.save(out/'shelter.png')

manifest_path=materials/'manifest.json';manifest=json.loads(manifest_path.read_text())
hashes={str(p):hashlib.sha256(p.read_bytes()).hexdigest() for p in [soil_path,foliage_path,stone_path,roof_path]}
for name,world_size,offset in [(f'planter-{i}',[288,164],[0,-20]) for i in range(4)]+[('shelter',[216,392],[0,-32])]:
    path=out/f'{name}.png';resource='res://expedition/art/school/materials-v1/garden/'+path.name
    manifest['assets']=[a for a in manifest['assets'] if a['resource']!=resource]+[{'resource':resource,'sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'bytes':path.stat().st_size,'world_canvas':world_size,'offset_world':offset,'density':3,'sources':hashes}]
manifest_path.write_text(json.dumps(manifest,indent=2),encoding='utf-8')
(evidence/'export-validation.json').write_text(json.dumps({'new_assets':5,'new_generations':1,'planter_canvas_pixels':[864,492],'planter_world_rect':[0,-20,288,164],'shelter_canvas_pixels':[648,1176],'shelter_world_rect':[0,-32,216,392],'variants':4,'foliage':'Cropped leaf fragments from an existing pixel-art planter; original whole perspective box was not stretched.','source_hashes':hashes},indent=2),encoding='utf-8')
preview=Image.new('RGB',(1080,492),'#e8e5d8');p=Image.open(out/'planter-0.png');preview.paste(p,(0,0),p)
small=canvas.resize((216,392),Image.Resampling.NEAREST);preview.paste(small,(864,0),small);preview.save(evidence/'material-preview.png')
print('Exported four planter variants and shelter, exact old world canvases, no new nodes or collision.')
