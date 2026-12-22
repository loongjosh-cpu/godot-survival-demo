"""Extend existing crops and kitchen recipes from rule documents."""
import json,re
from pathlib import Path
from export_sewing import counts,NAMES
ROOT=Path(__file__).resolve().parents[2]; DATA=ROOT/'art-tests/expedition/data'
CROPS={'黄瓜':('cucumber',16,0),'番茄':('tomato',20,0),'草莓':('strawberry',18,0),'西瓜':('watermelon',20,15)}
FOODS={'FOOD-005':('tomato_stew',40,0,5,3,True),'FOOD-007':('salad',40,0,4,2,False),'FOOD-026':('watermelon_juice',10,30,0,2,False)}
NAMES.update({'番茄':'tomato','番茄炖菜':'tomato_stew','卷心菜':'cabbage','胡萝卜':'carrot','蔬菜沙拉':'salad','西瓜':'watermelon','西瓜汁':'watermelon_juice','生水':'raw_water'})
def read(name): return json.loads((DATA/name).read_text(encoding='utf-8'))
def save(name,data): (DATA/name).write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
def export():
    items=read('items.json'); quality=read('item_quality.json'); crops=read('crop_catalog.json'); recipes=read('kitchen_recipes.json'); found=set()
    for line in (ROOT/'docs/种植与烹饪设计.md').read_text(encoding='utf-8').splitlines():
        if not line.startswith('|'): continue
        c=[v.strip() for v in line.strip('|').split('|')]
        if len(c)!=7 or c[0] not in CROPS or c[0] in found: continue
        if not c[1].isdigit() or not c[2].isdigit(): continue
        name=c[0]; key,hunger,water=CROPS[name]; seed=key+'_seeds'; found.add(name)
        number=lambda text:int(re.search(r'\d+',text).group())
        entry={'id':key,'name':name,'seed':seed,'temperature':int(c[1]),'light':int(c[2]),'days':number(c[3]),'yield_count':number(c[4]),'shelf_days':number(c[5]),'raw_hunger':hunger,'cooked_ingredient':key in ['cucumber','tomato']}
        crops=[v for v in crops if v['id']!=key]+[entry]
        items[key]={'name':name,'size':[1,1],'stack':10,'tier':0,'icon':0,'shelf_days':entry['shelf_days'],'raw_hunger':hunger,'raw_sanity':0,'food_water':water,'description':f'生食饱腹+{hunger}，无精神惩罚'+(f'、饮水+{water}' if water else '')+f'；无饱餐效果，储存{entry["shelf_days"]}游戏日。'}
        items[seed]={'name':name+'种子','size':[1,1],'stack':20,'tier':0,'icon':0,'seed_for':key,'description':f'播种温度等级需{entry["temperature"]}；成熟返还本品种种子1，扩产仍需探索。'}
        quality['items'][key]=2; quality['items'][seed]=2
    assert len(found)==4
    for line in (ROOT/'docs/生产配方总表.md').read_text(encoding='utf-8').splitlines():
        if not line.startswith('|FOOD-'): continue
        c=[v.strip() for v in line.strip('|').split('|')]; rid,name=c[0].split(' ',1)
        if rid not in FOODS: continue
        key,hunger,water,sanity,shelf,hot=FOODS[rid]
        entry={'id':rid,'name':name,'inputs':counts(c[1]),'outputs':counts(c[2]),'minutes':int(c[4]),'energy':int(c[5]),'cold':not hot,'electric_wh':100 if hot else 0,'heat':3 if hot else 0,'approval':c[7]}
        recipes=[v for v in recipes if v['id']!=rid]+[entry]
        items[key]={'name':name,'size':[1,1],'stack':10,'tier':0,'icon':0,'shelf_days':shelf,'cooked_hunger':hunger,'food_water':water,'food_sanity':sanity,'fullness':hot,'description':f'饱腹+{hunger}、饮水+{water}、精神+{sanity}；'+('饱餐108游戏分钟，精力消耗-30%。' if hot else '冷加工不消耗燃料/电费，无饱餐效果。')+f'储存{shelf}游戏日；同菜当日精神收益递减。'}
        quality['items'][key]=2
    points=read('school_ground_loot.json')
    for i,(name,(key,_,_)) in enumerate(CROPS.items()):
        seed_key='school-seed-'+key; points=[v for v in points if v['key']!=seed_key]+[{'key':seed_key,'floor':2,'position':[528 if i==0 else 552+i*24,864],'id':key+'_seeds','quantity':1}]
    save('items.json',items); save('item_quality.json',quality); save('crop_catalog.json',crops); save('kitchen_recipes.json',recipes); save('school_ground_loot.json',points)
    print('Exported four crops/seeds, three foods and four one-run school seed points')
if __name__=='__main__': export()
