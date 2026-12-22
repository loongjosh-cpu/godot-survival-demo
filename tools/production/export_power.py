"""Export first power construction recipes; no independent recipe costs."""
import json, re
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
DATA=ROOT/'art-tests/expedition/data'
NAMES={'玻璃':'glass','铜料':'copper','塑料':'plastic','铜导线':'wire','电源组件':'power_module','铁皮':'sheet','机械零件':'parts','机械组件':'mechanical_module'}
def export():
    records={}
    for line in (ROOT/'docs/生产配方总表.md').read_text(encoding='utf-8').splitlines():
        if not line.startswith('|BUILD-'): continue
        cells=[v.strip() for v in line.strip('|').split('|')]; rid,name=cells[0].split(' ',1)
        if rid not in ['BUILD-023','BUILD-033','BUILD-034','BUILD-035','BUILD-036','BUILD-037','BUILD-040','BUILD-041']: continue
        inputs={NAMES[n.strip()]:int(q) for n,q in re.findall(r'([^、×0-9]+)\s*×\s*(\d+)',cells[1])}
        records[rid]={'recipe':rid,'name':name,'inputs':inputs,'minutes':int(cells[4]),'energy':int(cells[5]),'approval':cells[7]}
    assert len(records)==8
    lamp=records.pop('BUILD-023'); lamp['watts']=100
    (DATA/'grow_lamp.json').write_text(json.dumps(lamp,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    builds=json.loads((DATA/'homestead_builds.json').read_text(encoding='utf-8'))
    for rid,key,size,typ,watts,capacity,art in [
        ('BUILD-033','small_solar',[1,1],'solar',100,0,'small-solar'),
        ('BUILD-034','medium_solar',[2,1],'solar',300,0,'medium-solar'),
        ('BUILD-035','large_solar',[2,2],'solar',800,0,'large-solar'),
        ('BUILD-036','small_generator',[2,2],'generator',1000,0,'generator'),
        ('BUILD-037','large_generator',[3,3],'generator',3000,0,'large-generator'),
        ('BUILD-040','small_battery',[2,1],'battery',0,2000,'battery'),
        ('BUILD-041','large_battery',[2,2],'battery',0,8000,'large-battery')]:
        entry=records[rid]|{'id':key,'footprint':size,'kind':'power','power_type':typ,'watts':watts,'capacity_wh':capacity,'capacity':[0,0],'slots':0,'shared':False,'enabled':True,'reason':'','art':f'res://expedition/art/home/{art}-runtime-v1.png','source':'docs/生产配方总表.md'}
        builds=[v for v in builds if v['id']!=key]+[entry]
        if typ=='solar': entry['art']=f'res://expedition/art/home/{art}-runtime-v3.png'
        if typ=='generator': entry['heat_per_hour']=15 if key=='large_generator' else 5
        if key=='large_battery': entry['art']='res://expedition/art/home/large-battery-runtime-v2.png'
    (DATA/'homestead_builds.json').write_text(json.dumps(builds,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    print('Exported eight power recipes with original approval status')
if __name__=='__main__': export()
