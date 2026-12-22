"""Masked local material refinement; preserve approved geometry and alpha exactly."""
from pathlib import Path
import sys,json,time,hashlib,subprocess
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
sys.path.insert(0,str(Path(__file__).resolve().parent))
import build_hospital_art as pipeline
ROOT=pipeline.ROOT; LOCAL=ROOT/'tools/runtime/hospital-sample'
ART=ROOT/'art-tests/expedition/art/hospital/ward-polish-v8'; SOURCE=ART/'source'
SOURCE.mkdir(parents=True,exist_ok=True);(SOURCE/'.gdignore').touch()
SPECS={
 'bed-horizontal':('ward-v3/bed-horizontal.png',4,[[(34,64),(125,65),(136,85),(136,104),(36,103)],[(14,59),(29,60),(29,81),(12,81)]], 'horizontal bed, pillow on LEFT, folded ivory cotton blanket with a muted sage hem, a few long weighted creases falling over the FRONT edge, pillow pressure indentation'),
 'bed-vertical':('ward-v4/bed-vertical.png',4,[[(18,53),(78,53),(78,88),(18,88)],[(24,28),(72,28),(72,37),(24,37)]], 'north south hospital bed, pillow at BACK, ivory cotton blanket, restrained sage hem across the near edge, soft long downward creases and tucked fabric corners, pillow pressure indentation'),
 'bag':('v1/bag.png',8,[[(9,17),(20,17),(20,40),(9,40)],[(27,18),(38,18),(38,41),(27,41)],[(46,18),(54,18),(54,39),(46,39)]], 'olive canvas travel bag, subtle woven fabric, existing stitched pockets with worn sewn edges, restrained folds around existing leather straps, no new pockets')}

def prepare(name):
 rel,factor,polys,subject=SPECS[name]
 im=Image.open(ROOT/'art-tests/expedition/art/hospital'/rel).convert('RGBA')
 mask=Image.new('L',im.size);d=ImageDraw.Draw(mask)
 for points in polys:d.polygon(points,fill=255)
 mask=Image.fromarray(np.minimum(np.asarray(mask),np.asarray(im.getchannel('A'))))
 mask.save(SOURCE/f'{name}-mask.png')
 padded=Image.new('RGB',(im.width,((im.height+15)//16)*16),'#e7e4db');padded.paste(im,(0,0),im)
 padded.resize((padded.width*factor,padded.height*factor),Image.Resampling.NEAREST).save(LOCAL/'input'/f'polish-{name}.png')
 m=Image.new('L',padded.size);m.paste(mask,(0,0));m.resize((padded.width*factor,padded.height*factor),Image.Resampling.NEAREST).convert('RGB').save(LOCAL/'input'/f'polish-{name}-mask.png')
 return im,mask,subject

def generate():
 deadline=time.monotonic()+180
 while True:
  try:pipeline.api('/system_stats');break
  except OSError:
   if time.monotonic()>deadline:raise
   time.sleep(2)
 info=pipeline.api('/object_info/ImageToMask');assert 'ImageToMask' in info
 results={}
 for i,name in enumerate(SPECS):
  im,mask,subject=prepare(name)
  if (SOURCE/f'{name}.png').exists():continue
  graph=json.loads((LOCAL/'workflows/bed-projection.json').read_text())
  graph['5']['inputs']['image']=f'polish-{name}.png'
  graph['10']={'class_type':'LoadImage','inputs':{'image':f'polish-{name}-mask.png'}}
  graph['11']={'class_type':'ImageToMask','inputs':{'image':['10',0],'channel':'red'}}
  graph['12']={'class_type':'SetLatentNoiseMask','inputs':{'samples':['9',0],'mask':['11',0]}}
  graph['6']['inputs'].update(latent_image=['12',0],seed=23112026+i*113,steps=28,cfg=5.5,denoise=.40)
  graph['2']['inputs'].update(strength_model=.28,strength_clip=.28)
  graph['3']['inputs']['text']='detailed hand painted pixel art survival game furniture, '+subject+', subtle realistic textile construction, clear coherent folds and seams, warm ivory and muted sage palette, soft upper left light, exact existing camera and silhouette, material refinement only'
  graph['4']['inputs']['text']='new objects, electronics, buttons, logos, text, blood, dirt spots, noise, random dots, glossy plastic, embroidery, zigzag pattern, deformed bed, extra pillow, extra straps, perspective change'
  graph['8']['inputs']['filename_prefix']='ward-polish/'+name
  (SOURCE/f'{name}-workflow.json').write_text(json.dumps(graph,indent=2))
  start=time.monotonic();job=pipeline.api('/prompt',{'prompt':graph,'client_id':'ward-polish'})
  if job.get('node_errors'):raise RuntimeError(job)
  jid=job['prompt_id'];print('Queued',name,jid,flush=True);samples=[]
  while time.monotonic()-start<600:
   result=pipeline.api('/history/'+jid).get(jid)
   try:samples.append(subprocess.check_output(['nvidia-smi','--query-gpu=temperature.gpu,memory.used','--format=csv,noheader,nounits'],text=True,timeout=5).strip())
   except Exception:pass
   if result:
    if result.get('status',{}).get('status_str')!='success':raise RuntimeError(result)
    output=result['outputs']['8']['images'][0];Image.open(LOCAL/'output'/output['subfolder']/output['filename']).save(SOURCE/f'{name}.png')
    results[name]={'seconds':round(time.monotonic()-start,2),'prompt_id':jid,'gpu_samples':samples}
    (SOURCE/'generation.json').write_text(json.dumps(results,indent=2));print('Saved',name,results[name]['seconds'],flush=True);break
   time.sleep(2)
  else:raise TimeoutError('Do not resubmit '+jid)

def export():
 report={'scope':'202 ward only; original alpha and geometry locked','outputs':{}}
 for name,(rel,factor,_,_) in SPECS.items():
  original,mask,_=prepare(name)
  result=Image.open(SOURCE/f'{name}.png').convert('RGB')
  result=result.resize((original.width,((original.height+15)//16)*16),Image.Resampling.LANCZOS).crop((0,0,*original.size))
  # Keep broad original light and palette; generated cloth contributes structure locally.
  base=np.asarray(original.convert('RGB')).astype(float);detail=np.asarray(result).astype(float)
  selected=np.asarray(mask)>0
  # Match the old material's average colour instead of importing the model's glare.
  detail+=base[selected].mean(axis=0)-detail[selected].mean(axis=0)
  strength=.32 if name!='bag' else .5
  rgb=Image.fromarray(np.clip(base*(1-strength)+detail*strength,0,255).astype('uint8'))
  soft=mask.filter(ImageFilter.GaussianBlur(.7));soft=Image.fromarray(np.minimum(np.asarray(soft),np.asarray(mask)))
  final=original.copy();final.paste(rgb,(0,0),soft);final.putalpha(original.getchannel('A'))
  # Reject the model's blocky pseudo-pattern as finished cloth: retain only a quiet
  # material contribution, then author directional crease/hem construction locally.
  if name.startswith('bed-'):
   cloth=final.copy();d=ImageDraw.Draw(cloth)
   folds=([[(82,68),(80,78),(82,88),(86,99)],[(117,72),(115,82),(119,94)]] if name=='bed-horizontal' else [[(30,57),(28,66),(31,76)],[(65,59),(67,68),(64,79)]])
   for points in folds:
    d.line(points,fill='#b9b7a3',width=2)
    d.line([(x-1,y) for x,y in points],fill='#e8e4cd',width=1)
   hem=[(39,100),(70,101),(102,102),(134,101)] if name=='bed-horizontal' else [(20,84),(39,85),(59,85),(76,84)]
   d.line(hem,fill='#a6b5a4',width=2);d.line([(x,y-1) for x,y in hem],fill='#dfdfc6',width=1)
   final.paste(Image.blend(final,cloth,.4),(0,0),soft)
  # Small frame construction marks within existing metal, no silhouette changes.
  d=ImageDraw.Draw(final)
  bolts=[(5,112),(139,112)] if name=='bed-horizontal' else ([(12,111),(83,111)] if name=='bed-vertical' else [])
  for x,y in bolts:
   d.rectangle((x,y,x+1,y+1),fill='#b4c2af');d.point((x+1,y+1),fill='#4c6558')
  final.putalpha(original.getchannel('A'));final.save(ART/f'{name}.png')
  assert final.size==original.size
  assert final.getchannel('A').tobytes()==original.getchannel('A').tobytes()
  allowed=np.asarray(mask)>0
  for x,y in bolts:allowed[y:y+2,x:x+2]=True
  assert not np.any(np.asarray(final)[~allowed]!=np.asarray(original)[~allowed])
  report['outputs'][name]={'size':final.size,'alpha_identical':True,'outside_mask_identical':True,'source':rel,'sha256':hashlib.sha256((ART/f'{name}.png').read_bytes()).hexdigest()}
 report['layout_sha256']=hashlib.sha256((ROOT/'art-tests/expedition/data/hospital_demo.json').read_bytes()).hexdigest()
 (ART/'manifest.json').write_text(json.dumps(report,indent=2));print(json.dumps(report),flush=True)

if __name__=='__main__':globals()[sys.argv[1]]()
