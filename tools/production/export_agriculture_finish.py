"""Export the approved remaining agricultural batch from the sole rule owners."""
import json,re
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2];DATA=ROOT/'art-tests/expedition/data'
def read(n):return json.loads((DATA/n).read_text(encoding='utf-8-sig'))
def save(n,v):(DATA/n).write_text(json.dumps(v,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
def main():
 items=read('items.json');quality=read('item_quality.json');crops=read('crop_catalog.json');stock=read('test_starting_supplies.json')
 names={v['name']:k for k,v in items.items()};names.update({'稻谷':'paddy','水稻':'paddy','蛋':'egg'})
 raw={'洋葱':('onion',14),'甜菜':('beet',12),'啤酒花':('hops',None),'辣椒':('chili',12),'甜薯':('sweet_potato',10),'烟草':('tobacco',None),'咖啡豆':('coffee_beans',None),'葡萄':('grape',15),'可可':('cocoa_beans',None)}
 lines=(ROOT/'docs/种植与烹饪设计.md').read_text(encoding='utf-8').splitlines()
 for name,(key,hunger) in raw.items():
  c=next([x.strip().replace('**','') for x in l.strip('|').split('|')] for l in lines if l.startswith('| '+name+' |') and len(l.strip('|').split('|'))==7 and l.strip('|').split('|')[1].strip().isdigit())
  number=lambda v:int(re.search(r'\d+',v).group())
  crop=dict(id=key,name=name,seed=key+'_seeds',temperature=int(c[1]),light=int(c[2]),days=number(c[3]),yield_count=number(c[4]),water_cost=1,cooked_ingredient=key in ['onion','beet','chili','sweet_potato'],mature_art='res://expedition/art/icons/'+key+'_plant.png')
  if key in ['coffee_beans','grape']:crop.update(regrow_hours=24 if key=='coffee_beans' else 36,regrow_yield=2 if key=='coffee_beans' else 3)
  item=dict(name='可可豆' if key=='cocoa_beans' else name,size=[1,1],stack=3,tier=0,icon=0,description='种植收获的作物，可用于对应加工。')
  if '不腐' not in c[5]:crop['shelf_days']=number(c[5]);item['shelf_days']=number(c[5])
  if hunger is not None:item.update(raw_hunger=hunger,raw_sanity=-2)
  items[key]=item;items[crop['seed']]=dict(name=name+'种子',size=[1,1],stack=3,tier=0,icon=0,seed_for=key,description='可在适宜温度和光照的种植设施中播种。'+('成熟后可反复收获，不返种。' if 'regrow_hours' in crop else '成熟后保底留种。'))
  names[name]=key;names[item['name']]=key;quality['items'][key]=2;quality['items'][crop['seed']]=2;stock[crop['seed']]=3
  crops=[v for v in crops if v['id']!=key]+[crop]
 # id, hunger, sanity, water, shelf days (zero = no decay), buff
 foods={'004':('roasted_sweet_potato',50,2,0,3,'sweet'),'018':('cocoa_cookie',20,3,0,0,'sweet'),'024':('meat_stew',55,4,0,3,''),'025':('feast',80,8,0,3,'sweet'),'028':('candied_fruit',15,5,0,0,'sweet'),'029':('coffee',0,0,0,1,'coffee'),'033':('chili_sauce',10,3,0,0,'spicy'),'035':('raisins',15,2,0,0,'sweet'),'037':('jarred_vegetables',30,2,0,0,''),'038':('marching_ration',60,2,0,0,''),'042':('glass_jar',None,0,0,0,''),'043':('cocoa_powder',None,0,0,0,''),'044':('chocolate',0,8,0,0,'sweet'),'045':('hot_cocoa',0,5,20,1,'sweet'),'047':('cigarette',None,6,0,0,'')}
 rows={}
 for l in (ROOT/'docs/生产配方总表.md').read_text(encoding='utf-8').splitlines():
  if l.startswith(('|FOOD-','|BREW-')):
   c=[x.strip() for x in l.strip('|').split('|')];rid,name=c[0].split(' ',1);rows[rid]=(name,c)
 for suffix,(key,hunger,sanity,water,shelf,buff) in foods.items():
  name,c=rows['FOOD-'+suffix];names[name]=key
  item=dict(name=name,size=[1,1],stack=3 if suffix in ['042','043','047'] else 2,tier=0,icon=0,description='用于对应加工的材料。')
  if hunger is not None:item.update(cooked_hunger=hunger,food_sanity=sanity,food_water=water,description='可直接食用或饮用的加工食品。')
  if shelf:item['shelf_days']=shelf
  if buff:item['food_buff']=buff
  if suffix=='047':item.update(mental_consumable=True,food_sanity=6,health_cost=2,description='可舒缓心情，但会损害健康。同一天反复使用收益降低。')
  items[key]=item;quality['items'][key]=3 if suffix=='047' else 1 if suffix=='042' else 2
 def counts(t):
  result={}
  for name,n in re.findall(r'([^、＋+0-9×]+)\s*×?\s*(\d+)',t.replace('**','')):result[names[name.strip()]]=int(n)
  assert result,t
  return result
 files={n:read(n) for n in ['kitchen_recipes.json','mill_recipes.json','workbench_recipes.json','drying_recipes.json']}
 for suffix,(key,*_) in foods.items():
  rid='FOOD-'+suffix;name,c=rows[rid];special={}
  if suffix=='024':inputs={'raw_meat':1,'potato':1,'cabbage':1,'raw_water':1};special=dict(distinct_vegetables=2,meat_choice=True)
  elif suffix=='025':inputs={'smoked_meat':1,'potato':1,'rice':1,'sugar':1};special=dict(vegetables=1,staple_choice=True)
  elif suffix=='037':inputs={'glass_jar':1,'potato':2};special=dict(vegetables=2,bottling=True)
  else:inputs=counts(c[1])
  target='workbench_recipes.json' if suffix in ['042','047'] else 'mill_recipes.json' if suffix=='043' else 'drying_recipes.json' if suffix=='035' else 'kitchen_recipes.json'
  recipe=dict(id=rid,name=name,inputs=inputs,outputs={key:2 if suffix=='024' else 1},minutes=1440 if suffix=='035' else int(c[4]),energy=int(c[5]),source='docs/生产配方总表.md',approval=c[7],**special)
  if target=='kitchen_recipes.json':recipe.update(cold=False,heat=3,electric_wh=100,electric_only=suffix in ['018','025'])
  files[target]=[r for r in files[target] if r['id']!=rid]+[recipe]
 # FOOD-046 remains reserved but disabled after the user approved removing unused tobacco leaf.
 files['drying_recipes.json']=[r for r in files['drying_recipes.json'] if r['id']!='FOOD-046']
 recipes=[]
 for rid,(name,c) in rows.items():
  if not rid.startswith('BREW-'):continue
  inputs=counts(c[1]);crop_id=next(k for k in inputs if k!='raw_water')
  recipes.append(dict(id=rid,name=items[crop_id]['name']+'发酵',source_name=name,inputs=inputs,outputs=counts(c[2]),minutes=720,energy=int(c[5]),source='docs/生产配方总表.md',approval=c[7]))
 assert len(crops)==25 and len(recipes)==16
 for n,v in [('items.json',items),('item_quality.json',quality),('crop_catalog.json',crops),('test_starting_supplies.json',stock),('brewing_recipes.json',recipes),*files.items()]:save(n,v)
 print(f'Exported {len(items)} items,25 crops,16 fermentation recipes;15 remaining active FOOD recipes;FOOD-046 disabled')
if __name__=='__main__':main()
