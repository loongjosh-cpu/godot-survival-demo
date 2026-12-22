"""Periodic roof materials and a larger two-source grass atlas, preserving texel density."""
from pathlib import Path
import hashlib,json
import numpy as np
from PIL import Image
from material_processing import periodic_component

ROOT=Path(__file__).resolve().parents[2]
base=Path('D:/AI-Art/ComfyUI');materials=ROOT/'art-tests/expedition/art/school/materials-v1'
out=materials/'landscape';out.mkdir(exist_ok=True)
evidence=ROOT/'art-tests/evidence/school-landscape-materials'
def generated(name):
    log=json.loads((base/'logs'/f'{name}-validation.json').read_text())
    assert log['status']['status_str']=='success'
    entry=log['outputs']['8']['images'][0];path=base/'output'/entry['subfolder']/entry['filename']
    return np.asarray(Image.open(path).convert('RGB'),dtype=np.float32),path
def normalize(data,color,cap):
    delta=data-data.mean(axis=(0,1))
    luma=delta@np.array([.2126,.7152,.0722],dtype=np.float32)
    delta*=min(1,cap/max(float(luma.std()),.01))
    return (delta+np.array(color,dtype=np.float32)).astype(np.float32)
def seam_match(data,band=8):
    p=data.copy()
    for i in range(band):
        weight=(1-i/band)**2;mean=(p[:,i]+p[:,-1-i])*.5
        p[:,i]=p[:,i]*(1-weight)+mean*weight;p[:,-1-i]=p[:,-1-i]*(1-weight)+mean*weight
    for i in range(band):
        weight=(1-i/band)**2;mean=(p[i]+p[-1-i])*.5
        p[i]=p[i]*(1-weight)+mean*weight;p[-1-i]=p[-1-i]*(1-weight)+mean*weight
    return np.rint(p).clip(0,255).astype('uint8')
roof,roof_path=generated('school_outdoor_roof_v1')
roof=normalize(periodic_component(roof),(139,148,141),13)
roof_image=Image.fromarray(seam_match(roof)).resize((512,512),Image.Resampling.LANCZOS)
roof_image=Image.fromarray(seam_match(np.asarray(roof_image,dtype=np.float32),4));roof_image.save(out/'roof-metal.png')
roof_image.transpose(Image.Transpose.ROTATE_90).save(out/'roof-metal-cross.png')
flat_source=materials/'ground/concrete-atlas.png'
flat=normalize(np.asarray(Image.open(flat_source).convert('RGB'),dtype=np.float32),(143,143,132),5)
Image.fromarray(seam_match(flat)).save(out/'roof-flat.png')

grass_a,path_a=generated('school_outdoor_grass_v2')
grass_b,path_b=generated('school_outdoor_grass_v3')
sources=[]
for pixels,tile_size in [(grass_a,256),(grass_b,512)]:
    pixels=normalize(periodic_component(pixels),(90,105,65),12)
    tile=Image.fromarray(np.rint(pixels).clip(0,255).astype('uint8')).resize((tile_size,tile_size),Image.Resampling.LANCZOS)
    tile=seam_match(np.asarray(tile,dtype=np.float32),4)
    sources.append(np.tile(tile,(1024//tile_size,1024//tile_size,1)).astype(np.float32))
size=2048;rng=np.random.default_rng(11092029)
weights=[]
for _ in range(4):
    coarse=rng.random((8,8),dtype=np.float32)
    tiled=np.tile(coarse,(3,3))
    smooth=Image.fromarray(tiled).resize((size*3,size*3),Image.Resampling.BICUBIC).crop((size,size,size*2,size*2))
    weights.append(np.exp((np.asarray(smooth,dtype=np.float32)-.5)*7))
denominator=sum(weights)
atlas=np.zeros((size,size,3),dtype=np.float32)
for i,(dy,dx) in enumerate([(0,0),(317,173),(157,563),(659,283)]):
    source=np.rot90(sources[i%2],i)
    source=np.tile(source,(2,2,1));source=np.roll(source,(dy,dx),axis=(0,1))
    atlas+=source*(weights[i]/denominator)[:,:,None]
atlas=normalize(atlas,(90,105,65),12)
grass=seam_match(atlas);Image.fromarray(grass).save(out/'grass-atlas-v2.png')
assert np.array_equal(grass[:,0],grass[:,-1]) and np.array_equal(grass[0],grass[-1])
preview=Image.new('RGB',(1024,512));preview.paste(roof_image.resize((512,512)),(0,0));preview.paste(Image.fromarray(grass).resize((512,512)),(512,0));preview.save(evidence/'material-preview.png')
paths=[roof_path,path_a,path_b,flat_source]
hashes={str(p):hashlib.sha256(p.read_bytes()).hexdigest() for p in paths}
manifest_path=materials/'manifest.json';manifest=json.loads(manifest_path.read_text())
for name,world_repeat in [('roof-flat',384),('roof-metal',192),('roof-metal-cross',192),('grass-atlas-v2',768)]:
    path=out/f'{name}.png';resource='res://expedition/art/school/materials-v1/landscape/'+path.name
    manifest['assets']=[a for a in manifest['assets'] if a['resource']!=resource]+[{'resource':resource,'sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'bytes':path.stat().st_size,'pixels':list(Image.open(path).size),'world_repeat':world_repeat,'sources':hashes}]
manifest_path.write_text(json.dumps(manifest,indent=2),encoding='utf-8')
(evidence/'export-validation.json').write_text(json.dumps({'new_assets':4,'new_generations':2,'grass_pixels':[2048,2048],'grass_world_repeat':768,'grass_source_tiles':[256,512],'metal_roof_pixels':[512,512],'metal_roof_world_repeat':192,'texels_per_world_unit':2048/768,'grass_opposite_edge_error':0,'method':'Two actual 1024 sources downsampled to control blade scale, then rotated/shifted with smooth periodic mixing weights in a larger atlas. Not AI upscaling or unique detail across every pixel.','source_hashes':hashes},indent=2),encoding='utf-8')
print('Exported three roof variants and one 2048 grass atlas; matched opposite edges, retained 2.667 texels/world unit.')
