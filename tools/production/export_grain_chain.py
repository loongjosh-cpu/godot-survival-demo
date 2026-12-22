"""Grain / sugar chain: costs from sole recipe table; crop and food effects retain draft status."""
import json,re
from pathlib import Path
from export_sewing import counts,NAMES
ROOT=Path(__file__).resolve().parents[2]; DATA=ROOT/'art-tests/expedition/data'
def read(n): return json.loads((DATA/n).read_text(encoding='utf-8'))
def save(n,v): (DATA/n).write_text(json.dumps(v,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
def export():
 NAMES.update({'小麦':'wheat','甘蔗':'sugarcane','面粉':'flour','糖':'sugar','面包':'bread','饼干':'biscuits','糖拌番茄':'sweet_tomato','番茄':'tomato','果酱':'jam','草莓':'strawberry','生水':'raw_water','木材':'wood','铁料':'iron'})
 items=read('items.json'); quality=read('item_quality.json'); crops=read('crop_catalog.json'); kitchen=read('kitchen_recipes.json'); builds=read('homestead_builds.json'); mill=[]
 for line in (ROOT/'docs/种植与烹饪设计.md').read_text(encoding='utf-8').splitlines():
  c=[v.strip() for v in line.strip('|').split('|')]
  if not line.startswith('|') or len(c)!=7 or c[0] not in ['小麦','甘蔗'] or not c[1].isdigit(): continue
  name=c[0]; key='wheat' if name=='小麦' else 'sugarcane'; seed=key+'_seeds'; days=lambda x:int(re.search(r'\d+',x).group())
  crop={'id':key,'name':name,'seed':seed,'temperature':int(c[1]),'light':int(c[2]),'days':days(c[3]),'yield_count':days(c[4]),'shelf_days':0 if '不腐' in c[5] else days(c[5]),'raw_hunger':5 if key=='wheat' else 10,'cooked_ingredient':False}
  crops=[v for v in crops if v['id']!=key]+[crop]
  items[key]={'name':name,'size':[1,1],'stack':10,'tier':0,'icon':0,'raw_hunger':crop['raw_hunger'],'raw_sanity':-2,'food_water':10 if key=='sugarcane' else 0,'description':'可生食，但更适合用石磨加工；生食无饱餐，精神-2。'}
  if crop['shelf_days']>0: items[key]['shelf_days']=crop['shelf_days']
  items[seed]={'name':name+'种子','size':[1,1],'stack':20,'tier':0,'icon':0,'seed_for':key,'description':f'需温度等级{crop["temperature"]}，成熟后返还同种种子1。'}
  quality['items'][key]=2;quality['items'][seed]=2
 foods={'FOOD-006':('sweet_tomato',30,4,3,False),'FOOD-016':('bread',50,0,5,True),'FOOD-017':('biscuits',30,2,0,True),'FOOD-023':('vegetable_stew',45,3,3,True),'FOOD-027':('jam',15,4,0,True)}
 for line in (ROOT/'docs/生产配方总表.md').read_text(encoding='utf-8').splitlines():
  if not line.startswith('|'):continue
  c=[v.strip() for v in line.strip('|').split('|')]
  rid=c[0].split(' ')[0]
  if rid not in set(foods)|{'BUILD-007','FOOD-039','FOOD-041'}:continue
  name=c[0].split(' ',1)[1]
  inputs={'potato':1,'cabbage':1,'carrot':1,'raw_water':1} if rid=='FOOD-023' else counts(c[1])
  base={'id':rid,'name':name,'inputs':inputs,'minutes':int(c[4]),'energy':int(c[5]),'approval':c[7]}
  if rid=='BUILD-007':
   entry=base|{'recipe':rid,'id':'stone_mill','kind':'mill','footprint':[1,2],'capacity':[0,0],'slots':0,'shared':False,'enabled':True,'reason':'','art':'res://expedition/art/home/stone-mill-runtime-v1.png','source':'docs/生产配方总表.md'};builds=[v for v in builds if v['id']!='stone_mill']+[entry];continue
  if rid in ['FOOD-039','FOOD-041']:
   key='flour' if rid=='FOOD-039' else 'sugar';mill.append(base|{'outputs':{key:1}})
   items[key]={'name':name,'size':[1,1],'stack':10,'tier':1,'icon':0,'description':'石磨加工中间品，不腐坏，用于食品配方；不能直接使用。'};quality['items'][key]=2;continue
  key,hunger,sanity,shelf,hot=foods[rid]
  base.update(outputs={key:2 if rid=='FOOD-023' else 1},cold=not hot,electric_wh=100 if hot else 0,heat=3 if hot else 0,electric_only=rid in ['FOOD-016','FOOD-017'])
  if rid=='FOOD-023':base['distinct_vegetables']=3
  kitchen=[v for v in kitchen if v['id']!=rid]+[base]
  items[key]={'name':name,'size':[1,1],'stack':10,'tier':0,'icon':0,'cooked_hunger':hunger,'food_sanity':sanity,'food_water':0,'fullness':hot,'description':f'饱腹+{hunger}、精神+{sanity}；'+('饱餐108游戏分钟，精力消耗-30%；' if hot else '冷拌无饱餐；')+('不腐坏。' if not shelf else f'保存{shelf}游戏日。')+'同菜当日精神收益递减。'}
  if shelf:items[key]['shelf_days']=shelf
  quality['items'][key]=2
 points=read('school_ground_loot.json')
 for i,key in enumerate(['wheat','sugarcane']):
  pid='school-seed-'+key;points=[v for v in points if v['key']!=pid]+[{'key':pid,'floor':2,'position':[696+i*24,864],'id':key+'_seeds','quantity':1}]
 stock=read('test_starting_supplies.json');stock.update(wheat=10,sugarcane=10,flour=10,sugar=10,wheat_seeds=5,sugarcane_seeds=5)
 for n,v in [('items.json',items),('item_quality.json',quality),('crop_catalog.json',crops),('kitchen_recipes.json',kitchen),('mill_recipes.json',mill),('homestead_builds.json',builds),('school_ground_loot.json',points),('test_starting_supplies.json',stock)]:save(n,v)
 print('Exported two crops/seeds, stone mill/two recipes, five foods; effects remain inherited draft values')
if __name__=='__main__':export()
