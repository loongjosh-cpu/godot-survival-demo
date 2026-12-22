"""Export only the approved Celsius crop bounds and mounted climate recipes."""
from pathlib import Path
import json, re
ROOT=Path(__file__).resolve().parents[2]
DATA=ROOT/'art-tests/expedition/data'
def main():
    source=(ROOT/'docs/种植与烹饪设计.md').read_text(encoding='utf-8')
    section=source.split('### 5.1.1',1)[1].split('### 5.1.2',1)[0]
    bounds={n:(int(lo),int(hi)) for n,_,_,lo,hi in re.findall(r'^\|([^|]+)\|(\d+)–(\d+)\|(\d+)–(\d+)\|$',section,re.M)}
    crops=json.loads((DATA/'crop_catalog.json').read_text(encoding='utf-8-sig'))
    assert len(bounds)==len(crops)==25
    for crop in crops:
        crop['temperature_min'],crop['temperature_max']=bounds[crop['name']]
        crop.pop('temperature',None)
    (DATA/'crop_catalog.json').write_text(json.dumps(crops,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    buildings=json.loads((DATA/'homestead_builds.json').read_text(encoding='utf-8-sig'))
    for building in buildings:
        if building.get('kind')=='planter':building.pop('temperature_bonus',None)
    (DATA/'homestead_builds.json').write_text(json.dumps(buildings,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    items=json.loads((DATA/'items.json').read_text(encoding='utf-8-sig'))
    for item in items.values():
        if 'seed_for' in item and re.search(r'温度等级|需温度等级',item.get('description','')):
            item['description']='适宜温光条件下可播种；收获后保留同种种子，扩产仍需探索。'
    (DATA/'items.json').write_text(json.dumps(items,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    names={v['name']:k for k,v in items.items()};names['铜导线']='wire'
    rows=(ROOT/'docs/生产配方总表.md').read_text(encoding='utf-8').splitlines()
    specs={}
    for key,rid,name in [('cover','BUILD-070','种植保温罩'),('pad','BUILD-071','恒温电热垫'),('shade','BUILD-072','种植遮阳帘')]:
        row=next(l.strip('|').split('|') for l in rows if l.startswith('|'+rid+' '))
        assert '用户同意' in row[7]
        specs[key]={'id':key,'recipe':rid,'name':name,'inputs':{names[n.strip()]:int(q) for n,q in re.findall(r'([^、＋+0-9×]+)\s*×?\s*(\d+)',row[1])},'minutes':int(row[4]),'energy':int(row[5])}
    (DATA/'plant_climate.json').write_text(json.dumps(specs,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    print('CELSIUS: exported 25 approved crop bounds and three mounted recipes')
if __name__=='__main__':main()
