"""Export four existing food-preservation and powered planting facilities."""
import json
from pathlib import Path
from export_sewing import counts,NAMES
ROOT=Path(__file__).resolve().parents[2]
DATA=ROOT/'art-tests/expedition/data/homestead_builds.json'
NAMES.update({'铁皮':'sheet','铜导线':'wire','电子元件':'electronics','玻璃':'glass','塑料':'plastic'})
SPECS={
 'BUILD-015':('fridge',[2,2],'cold_storage',[6,8],0,70,0,'fridge-closed-runtime-v1'),
 'BUILD-016':('freezer',[3,3],'cold_storage',[10,12],0,150,0,'freezer-closed-runtime-v1'),
 'BUILD-019':('greenhouse',[4,3],'planter',[0,0],6,200,2,'greenhouse-runtime-v1'),
 'BUILD-021':('nursery',[1,2],'planter',[0,0],1,50,1,'nursery-runtime-v1'),
}
def export():
    builds=json.loads(DATA.read_text(encoding='utf-8')); found=set()
    for line in (ROOT/'docs/生产配方总表.md').read_text(encoding='utf-8').splitlines():
        if not line.startswith('|BUILD-'): continue
        cells=[c.strip() for c in line.strip('|').split('|')]; rid,name=cells[0].split(' ',1)
        if rid not in SPECS: continue
        key,size,kind,capacity,slots,watts,heat,art=SPECS[rid]; found.add(rid)
        item={'id':key,'recipe':rid,'name':name,'footprint':size,'kind':kind,'capacity':capacity,'slots':slots,'continuous_watts':watts,'temperature_bonus':heat,'growth_multiplier':1.2 if slots else 1.0,'shared':False,'inputs':counts(cells[1]),'minutes':int(cells[4]),'energy':int(cells[5]),'enabled':True,'reason':'','art':f'res://expedition/art/home/{art}.png','source':'docs/生产配方总表.md','approval':cells[7]}
        builds=[v for v in builds if v['id']!=key]+[item]
    assert len(found)==4
    DATA.write_text(json.dumps(builds,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    print('Exported four cold-storage and powered planting facilities')
if __name__=='__main__': export()
