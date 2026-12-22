"""Reuse reviewed local material exports; no new model call or external runtime path."""
from pathlib import Path
import hashlib,json
import numpy as np
from PIL import Image,ImageDraw

ROOT=Path(__file__).resolve().parents[2]
materials=ROOT/'art-tests/expedition/art/school/materials-v1'
evidence=ROOT/'art-tests/evidence/school-service-materials'
out=materials/'service';out.mkdir(exist_ok=True)
original_path=evidence/'original-workshop.png'
original=Image.open(original_path).convert('RGBA')
assert original.size==(154,96)
plaster=Image.open(materials/'facade/plaster.png').convert('RGB')
entry_path=materials/'facade/entrance.png'
entrance=Image.open(entry_path).convert('RGBA')
wood_door=entrance.crop((252,138,467,288))
grain=wood_door.crop((68,90,130,146)).convert('RGB')
S=3
def fill(canvas,rect,source,color):
    rect=tuple(round(v*S) for v in rect);p=np.asarray(source.convert('RGB'),dtype=float)
    tile=Image.fromarray(np.clip(p-p.mean(axis=(0,1))+np.array(color),0,255).astype('uint8'))
    region=Image.new('RGBA',(rect[2]-rect[0],rect[3]-rect[1]))
    for y in range(0,region.height,tile.height):
        for x in range(0,region.width,tile.width):region.paste(tile,(x,y))
    canvas.paste(region,rect[:2])
door=Image.new('RGBA',(216,162));piece=wood_door.copy();piece.thumbnail(door.size,Image.Resampling.LANCZOS)
door.alpha_composite(piece,((door.width-piece.width)//2,(door.height-piece.height)//2));door.save(out/'wood-double.png')
canvas=Image.new('RGBA',(462,288))
fill(canvas,(0,42,154,96),plaster,(165,161,140))
fill(canvas,(0,92,154,96),plaster,(120,122,105))
fill(canvas,(41,42,113,96),plaster,(114,112,96))
canvas.alpha_composite(door,(123,126))
# Retain the existing gear/saw silhouette, fit it uniformly beside the actual doorway.
data=np.asarray(original).copy();mask=np.zeros(data.shape[:2],dtype=bool)
for color in [(184,185,153),(88,108,85),(105,126,103),(156,136,92)]:mask|=np.all(data[:,:,:3]==color,axis=2)
data[:,:,3]=np.where(mask,data[:,:,3],0)
symbol=Image.fromarray(data);bounds=symbol.getbbox();assert bounds
symbol=symbol.crop(bounds)
factor=min(117/symbol.width,117/symbol.height)
symbol=symbol.resize((round(symbol.width*factor),round(symbol.height*factor)),Image.Resampling.LANCZOS)
canvas.alpha_composite(symbol,((117-symbol.width)//2,46*S))
# Three existing boards remain decorative; only their placement within the old canvas changes.
for x in [120,146]:fill(canvas,(x,45,x+3,95),grain,(95,94,73))
for y in [50,64,78]:
    fill(canvas,(116,y,153,y+6),grain,(149,125,88))
    ImageDraw.Draw(canvas).line([(348,y*S),(459,y*S)],fill=(181,155,111,255),width=2)
canvas.save(out/'workshop.png')
manifest_path=materials/'manifest.json';manifest=json.loads(manifest_path.read_text())
hashes={str(p):hashlib.sha256(p.read_bytes()).hexdigest() for p in [original_path,entry_path,materials/'facade/plaster.png']}
for name,size,anchor in [('workshop',[154,96],[77,96]),('wood-double',[72,54],[36,54])]:
    path=out/f'{name}.png';resource='res://expedition/art/school/materials-v1/service/'+path.name
    manifest['assets']=[a for a in manifest['assets'] if a['resource']!=resource]+[{'resource':resource,'sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'bytes':path.stat().st_size,'world_canvas':size,'anchor_world':anchor,'sources':hashes}]
manifest_path.write_text(json.dumps(manifest,indent=2),encoding='utf-8')
(evidence/'export-validation.json').write_text(json.dumps({'new_assets':2,'new_generation':False,'workshop_source_canvas':[462,288],'workshop_world_canvas':[154,96],'workshop_anchor':[77,96],'symbol_world_area':[0,46,39,39],'door_frame_local_world':[41,42,72,54],'door_frame_global_world':[684,2388,72,54],'source_hashes':hashes},indent=2),encoding='utf-8')
print('Exported workshop and wooden door using existing generated materials, original world canvas and anchor.')
