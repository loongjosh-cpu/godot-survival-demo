"""Approved drying/pickling slice from canonical recipes, no invented costs."""
import json
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2];DATA=ROOT/'art-tests/expedition/data'
def save(name,data):(DATA/name).write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
def export():
    ids=['BUILD-013','BUILD-014','FOOD-031','FOOD-032','FOOD-034'];rows={}
    for line in (ROOT/'docs/生产配方总表.md').read_text(encoding='utf-8').splitlines():
        if not line.startswith('|'):continue
        c=line.strip('|').split('|');rid=c[0].split(' ')[0]
        if rid in ids:rows[rid]=c
    assert len(rows)==5
    plans=[('FOOD-031','pickled_vegetables',{'potato':2}),('FOOD-032','pickled_cucumber',{'cucumber':3}),('FOOD-034','dried_mushrooms',{'mushroom':2})]
    recipes=[]
    for rid,item,inputs in plans:
        c=rows[rid];assert c[4]=='1游戏日（后台）'
        r={'id':rid,'name':c[0].split(' ',1)[1],'inputs':inputs,'outputs':{item:1},'minutes':1440,'energy':int(c[5]),'source':'docs/生产配方总表.md','approval':c[7]}
        if rid=='FOOD-031':r['vegetables']=2
        recipes.append(r)
    save('pickling_recipes.json',recipes[:2]);save('drying_recipes.json',recipes[2:])
    builds=json.loads((DATA/'homestead_builds.json').read_text(encoding='utf-8'))
    for rid,item,name,kind,size,inputs in [('BUILD-013','drying_rack','晾晒架','drying',[2,1],{'wood':2,'thread':1}),('BUILD-014','pickling_vat','腌制缸','pickling',[1,1],{'glass':2,'plastic':1})]:
        c=rows[rid];builds=[v for v in builds if v['id']!=item]
        builds.append({'id':item,'name':name,'recipe':rid,'inputs':inputs,'minutes':int(c[4]),'energy':int(c[5]),'kind':kind,'footprint':size,'slots':0,'capacity':[0,0],'shared':False,'enabled':True,'reason':'','art':f'res://expedition/art/home/{item}-runtime-v1.png','source':'docs/生产配方总表.md；docs/家园建造参数.md','approval':c[7]})
    save('homestead_builds.json',builds)
    items=json.loads((DATA/'items.json').read_text(encoding='utf-8'));quality=json.loads((DATA/'item_quality.json').read_text(encoding='utf-8'))
    for item,name,hunger,sanity in [('dried_mushrooms','干菇',25,0),('pickled_vegetables','腌菜',20,0),('pickled_cucumber','酸黄瓜',18,2)]:
        items[item]={'name':name,'size':[1,1],'stack':3,'tier':0,'icon':0,'cooked_hunger':hunger,'food_sanity':sanity,'fullness':False,'description':f'耐储食品，不腐；饱腹+{hunger}'+(f'、精神+{sanity}' if sanity else '')+'；不产生饱餐效果。'}
        quality['items'][item]=2
    save('items.json',items);save('item_quality.json',quality)
if __name__=='__main__':export()
