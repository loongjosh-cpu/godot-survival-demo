"""Copy the reviewed local material exports into the playable project's resource tree."""
from pathlib import Path
import hashlib,json,shutil

root=Path(__file__).resolve().parents[2]
base=Path('D:/AI-Art/ComfyUI/output')
target=root/'art-tests/expedition/art/school/materials-v1'
sources={}
for name in ['concrete-atlas','asphalt-atlas','grass-atlas','grass-fringe-n','grass-fringe-s','grass-fringe-e','grass-fringe-w']:
    sources['ground/'+name+'.png']=base/'outdoor-material-study-v1'/f'{name}.png'
for name in ['plaster','stone','window','window-contact']:
    sources['facade/'+name+'.png']=base/'school-entrance-study-v2'/f'{name}.png'
sources['facade/entrance.png']=base/'school-entrance-study-v1/entrance-composite.png'
assets=[]
for relative,source in sources.items():
    digest=hashlib.sha256(source.read_bytes()).hexdigest()
    destination=target/relative;destination.parent.mkdir(parents=True,exist_ok=True)
    if destination.exists():assert hashlib.sha256(destination.read_bytes()).hexdigest()==digest,relative
    else:shutil.copyfile(source,destination)
    assert hashlib.sha256(destination.read_bytes()).hexdigest()==digest
    assets.append({'resource':'res://expedition/art/school/materials-v1/'+relative,'source':str(source),'sha256':digest,'bytes':destination.stat().st_size})
manifest_path=target/'manifest.json'
manifest=json.loads(manifest_path.read_text(encoding='utf-8')) if manifest_path.exists() else {}
installed={entry['resource'] for entry in assets}
retained=[entry for entry in manifest.get('assets',[]) if entry['resource'] not in installed]
manifest.update({'origin':'Local ComfyUI SDXL base and reviewed material composites','ground_world_repeat':384,'ground_atlas_pixels':1024,'entrance_world_canvas':[240,96],'entrance_pixels':[720,288],'assets':assets+retained})
manifest_path.write_text(json.dumps(manifest,indent=2),encoding='utf-8')
print(f'Copied and verified {len(assets)} assets, {sum(a["bytes"] for a in assets)} bytes.')
