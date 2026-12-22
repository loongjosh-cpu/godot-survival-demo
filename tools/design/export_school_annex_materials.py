"""Composite inspected local material fragments while retaining existing landmark geometry."""
from pathlib import Path
import hashlib,json
import numpy as np
from PIL import Image,ImageDraw

ROOT=Path(__file__).resolve().parents[2]
base=Path('D:/AI-Art/ComfyUI');source_dir=ROOT/'art-tests/evidence/school-annex-materials'
out=ROOT/'art-tests/expedition/art/school/materials-v1/annex';out.mkdir(exist_ok=True)
scale=3
metal_path=base/'output/local-test/annex/school_outdoor_metaldoor_v1_00001_.png'
metal=Image.open(metal_path).convert('RGB')
plaster=Image.open(out.parent/'facade/plaster.png').convert('RGB')
paint=metal.crop((300,180,460,400))
wood_path=base/'output/local-test/entrance/school_outdoor_door_v1_00001_.png'
wood=Image.open(wood_path).convert('RGB').crop((340,480,470,660))
raw_window_path=base/'output/local-test/entrance/school_outdoor_window_v1_00001_.png'
raw_window=Image.open(raw_window_path).convert('RGB')

def recolor(texture,color):
    p=np.asarray(texture,dtype=float);delta=p-p.mean(axis=(0,1))
    return Image.fromarray(np.clip(delta+color,0,255).astype('uint8'))
def fill(canvas,box,texture,color):
    box=tuple(round(v*scale) for v in box)
    tile=recolor(texture,np.array(color));region=Image.new('RGBA',(box[2]-box[0],box[3]-box[1]))
    for y in range(0,region.height,tile.height):
        for x in range(0,region.width,tile.width):region.paste(tile,(x,y))
    canvas.paste(region,box[:2])
def line(canvas,points,color,width=1):
    ImageDraw.Draw(canvas).line([(round(x*scale),round(y*scale)) for x,y in points],fill=color,width=max(1,round(width*scale)))
def fitted(source,size):
    result=Image.new('RGBA',tuple(round(v*scale) for v in size));image=source.convert('RGBA')
    image.thumbnail(result.size,Image.Resampling.LANCZOS)
    result.paste(image,((result.width-image.width)//2,(result.height-image.height)//2),image)
    return result
double=fitted(metal.crop((226,60,788,714)),(72,54));double.save(out/'metal-double.png')
single=fitted(metal.crop((246,63,512,710)),(36,72));single.save(out/'metal-single.png')
high_window=fitted(raw_window.crop((224,64,514,471)),(36,72));high_window.save(out/'high-window.png')
def door(canvas,box,source):
    x,y,w,h=box
    fill(canvas,(x,y,x+w,y+h),plaster,(123,126,117))
    image=fitted(source,(w-2,h-2))
    canvas.alpha_composite(image,(round((x+1)*scale),round((y+1)*scale)))
    line(canvas,[(x,y+h),(x+w,y+h)],(82,86,80,255),.6)
def crate(canvas,box):
    x,y,w,h=box
    fill(canvas,(x,y,x+w,y+h),wood,(119,105,80))
    for a in [.16,.78]:
        fill(canvas,(x,y+h*a,x+w,y+h*a+2),wood,(151,133,99))
    line(canvas,[(x,y),(x,y+h),(x+w,y+h),(x+w,y)],(78,72,57,255),.7)
def canopy(canvas,box,color=(160,161,147)):
    fill(canvas,box,paint,color)
    x,y,endx,endy=box
    line(canvas,[(x,y),(endx,y)],(195,194,178,255),1)
    line(canvas,[(x,endy),(endx,endy)],(105,111,102,255),1)

c=Image.new('RGBA',(720,192))
fill(c,(0,16,240,64),plaster,(172,169,149))
fill(c,(24,22,216,64),plaster,(157,157,139))
for x in [23,211]:fill(c,(x,16,x+6,64),plaster,(191,185,164))
door(c,(90,23,60,41),metal.crop((226,60,788,714)))
crate(c,(171,39,33,25))
canopy(c,(0,0,240,16),(165,161,141))
for x in range(5,240,24):
    fill(c,(x,1,x+12,14),paint,(184,179,154))
c.save(out/'canteen.png')

c=Image.new('RGBA',(360,396))
fill(c,(3,27,117,132),plaster,(164,163,146))
for x in [3,111]:fill(c,(x,27,x+6,132),paint,(145,150,140))
door(c,(78,60,36,72),metal.crop((246,63,512,710)))
for x in [8,32,56]:crate(c,(x,70,20,27))
canopy(c,(0,17,120,36),(163,164,149))
c.save(out/'loading.png')

c=Image.new('RGBA',(480,432))
fill(c,(0,52,153,144),plaster,(146,159,154))
fill(c,(0,136,153,144),plaster,(112,122,115))
door(c,(6,60,36,72),metal.crop((246,63,512,710)))
canopy(c,(0,62,160,80),(160,171,159))
# Preserve the original board/hoop/net silhouettes, extracting only their colors.
original=Image.open(source_dir/'original-gym.png').convert('RGBA').resize(c.size,Image.Resampling.NEAREST)
data=np.asarray(original).copy();colors={(219,214,178),(82,110,98),(154,123,84),(177,132,85),(206,196,160)}
mask=np.zeros(data.shape[:2],dtype=bool)
for color in colors:mask|=np.all(data[:,:,:3]==color,axis=2)
data[:,:,3]=np.where(mask,data[:,:,3],0)
board=Image.fromarray(data)
board_pixels=np.asarray(board).copy();face=np.all(board_pixels[:,:,:3]==(219,214,178),axis=2)
back=Image.new('RGB',board.size)
tile=recolor(plaster,np.array([191,190,170]))
for y in range(0,back.height,tile.height):
    for x in range(0,back.width,tile.width):back.paste(tile,(x,y))
board_pixels[face,:3]=np.asarray(back)[face]
c.alpha_composite(Image.fromarray(board_pixels));c.save(out/'gym.png')

original=Image.open(source_dir/'original-vents.png').convert('RGBA').resize((192,384),Image.Resampling.NEAREST)
data=np.asarray(original).copy()
palette={(151,171,160):(145,153,146),(77,106,91):(93,105,96),(200,203,176):(177,182,167),(74,104,88):(100,111,101),(109,139,122):(118,129,119)}
# Source steel detail plus cylindrical light falloff, without altering the silhouette.
for old,new in palette.items():
    mask=np.all(data[:,:,:3]==old,axis=2)
    yy,xx=np.where(mask)
    delta=np.asarray(paint,dtype=float)-np.asarray(paint,dtype=float).mean(axis=(0,1))
    values=np.array(new)+delta[yy%delta.shape[0],xx%delta.shape[1]]
    if old==(151,171,160):
        fraction=(xx/scale-16)/30
        values*=np.clip(.76+.31*np.sin(np.pi*fraction),.72,1.08)[:,None]
    data[yy,xx,:3]=np.clip(values,0,255).astype('uint8')
Image.fromarray(data).save(out/'vents.png')

manifest_path=out.parent/'manifest.json';manifest=json.loads(manifest_path.read_text())
originals=[source_dir/f'original-{n}.png' for n in ['canteen','loading','gym','vents']]
sources=[metal_path,wood_path,raw_window_path,out.parent/'facade/plaster.png']+originals
hashes={str(p):hashlib.sha256(p.read_bytes()).hexdigest() for p in sources}
specs={'canteen':([240,64],[120,64]),'loading':([120,132],[60,96]),'gym':([160,144],[80,144]),'vents':([64,128],[32,128]),'metal-double':([72,54],[36,54]),'metal-single':([36,72],[18,72]),'high-window':([36,72],[18,72])}
for name,(size,anchor) in specs.items():
    path=out/f'{name}.png';resource='res://expedition/art/school/materials-v1/annex/'+path.name
    entry={'resource':resource,'sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'bytes':path.stat().st_size,'world_canvas':size,'anchor_world':anchor,'sources':hashes}
    manifest['assets']=[a for a in manifest['assets'] if a['resource']!=resource]+[entry]
manifest['annex_source']='Local SDXL grey steel door, existing generated plaster/wood/window; original hoop and canopy geometry retained.'
manifest_path.write_text(json.dumps(manifest,indent=2),encoding='utf-8')
(source_dir/'export-validation.json').write_text(json.dumps({'source_hashes':hashes,'specifications':specs,'door_rect_world':{'gym_west':[3462,828,36,72],'loading':[1254,612,36,72]},'original_anchor_retained':True,'loading_extra_bottom_world':36,'new_gameplay':False},indent=2),encoding='utf-8')
print('Exported 7 project-local annex assets and provenance; gym/loading doors align existing facade rectangles.')
