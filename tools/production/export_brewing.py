"""Export all sixteen approved fermentations for the completed crop catalog."""
from pathlib import Path
import json,re
ROOT=Path(__file__).resolve().parents[2];DATA=ROOT/'art-tests/expedition/data'
MAP={'玉米':'corn','土豆':'potato','小麦':'wheat','水稻':'paddy','番茄':'tomato','西瓜':'watermelon','南瓜':'pumpkin','胡萝卜':'carrot','草莓':'strawberry','黄瓜':'cucumber','甘蔗':'sugarcane','生水':'raw_water','发酵液':'fermented_liquid','木材':'wood','玻璃':'glass'}
MAP.update({'葡萄':'grape','甜菜':'beet','洋葱':'onion','辣椒':'chili','甜薯':'sweet_potato'})
def counts(value):
    result={}
    for name,num in re.findall(r'([^、＋+0-9×]+)\s*×?\s*(\d+)',value.replace('**','')):result[MAP[name.strip()]]=int(num)
    return result
def export():
    enabled=set(range(1,17));recipes=[]
    for line in (ROOT/'docs/生产配方总表.md').read_text(encoding='utf-8').splitlines():
        if not line.startswith(('|BREW-','|BUILD-006 ')):continue
        c=line.strip('|').split('|');rid,name=c[0].split(' ',1)
        if rid=='BUILD-006':building=c;continue
        if int(rid.split('-')[1]) not in enabled:continue
        inputs=counts(c[1]);assert len(inputs)==2 and 'raw_water' in inputs
        crop=next(k for k in inputs if k!='raw_water');species=json.loads((DATA/'crop_catalog.json').read_text(encoding='utf-8'));crop_name=next(v['name'] for v in species if v['id']==crop)
        recipes.append({'id':rid,'name':crop_name+'发酵','source_name':name,'inputs':inputs,'outputs':counts(c[2]),'minutes':12*60,'energy':int(c[5]),'source':'docs/生产配方总表.md','approval':c[7]})
    assert len(recipes)==16
    (DATA/'brewing_recipes.json').write_text(json.dumps(recipes,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    builds=json.loads((DATA/'homestead_builds.json').read_text(encoding='utf-8'));builds=[v for v in builds if v['id']!='brewer']
    builds.append({'id':'brewer','name':'酿酒装置','recipe':'BUILD-006','inputs':counts(building[1]),'minutes':int(building[4]),'energy':int(building[5]),'kind':'brewer','footprint':[2,2],'slots':0,'capacity':[0,0],'shared':False,'enabled':True,'reason':'','art':'res://expedition/art/home/brewer-runtime-v1.png','source':'docs/生产配方总表.md；docs/家园建造参数.md','approval':building[7]})
    (DATA/'homestead_builds.json').write_text(json.dumps(builds,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
if __name__=='__main__':export()
