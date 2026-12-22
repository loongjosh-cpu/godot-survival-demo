"""Staple foods export from current sole rule documents, preserving approval labels."""
import json,re
from pathlib import Path
from export_sewing import counts,NAMES
ROOT=Path(__file__).resolve().parents[2];DATA=ROOT/'art-tests/expedition/data'
def read(n):return json.loads((DATA/n).read_text(encoding='utf-8'))
def save(n,v):(DATA/n).write_text(json.dumps(v,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
def export():
 NAMES.update({'玉米':'corn','南瓜':'pumpkin','稻谷':'paddy','米':'rice','玉米饼':'corn_cake','南瓜汤':'pumpkin_soup','南瓜饼':'pumpkin_cake','米饭':'cooked_rice','炒饭':'fried_rice','稀粥':'rice_porridge','南瓜粥':'pumpkin_porridge','面粉':'flour','生水':'raw_water'})
 items=read('items.json');quality=read('item_quality.json');crops=read('crop_catalog.json');recipes=read('kitchen_recipes.json');mills=read('mill_recipes.json')
 for line in (ROOT/'docs/种植与烹饪设计.md').read_text(encoding='utf-8').splitlines():
  c=[v.strip() for v in line.strip('|').split('|')]
  if not line.startswith('|') or len(c)!=7 or c[0] not in ['玉米','南瓜','水稻'] or not c[1].isdigit():continue
  key={'玉米':'corn','南瓜':'pumpkin','水稻':'paddy'}[c[0]];seed=key+'_seeds';num=lambda t:int(re.search(r'\d+',t).group())
  crop={'id':key,'name':c[0],'seed':seed,'temperature':int(c[1]),'light':int(c[2]),'days':num(c[3]),'yield_count':num(c[4]),'shelf_days':0 if '不腐' in c[5] else num(c[5]),'cooked_ingredient':key!='paddy','water_cost':2 if key=='paddy' else 1}
  crops=[v for v in crops if v['id']!=key]+[crop]
  items[key]={'name':'稻谷' if key=='paddy' else c[0],'size':[1,1],'stack':10,'tier':0,'icon':0,'description':'收获的水稻，不能生食；用石磨碾成米，不腐坏。' if key=='paddy' else '可生食或作为厨房原料，生食无饱餐、精神-2。'}
  if key!='paddy':items[key].update(raw_hunger=10 if key=='corn' else 18,raw_sanity=-2,shelf_days=crop['shelf_days'])
  items[seed]={'name':c[0]+'种子','size':[1,1],'stack':20,'tier':0,'icon':0,'seed_for':key,'description':f'需温度等级1；成熟返还同种种子1。'+('浇水每次需生水2。' if key=='paddy' else '')};quality['items'][key]=2;quality['items'][seed]=2
 foods={'FOOD-002':('corn_cake',45,0,0,1),'FOOD-008':('pumpkin_soup',45,3,0,1),'FOOD-015':('pumpkin_cake',55,3,0,1),'FOOD-019':('cooked_rice',50,0,0,2),'FOOD-020':('fried_rice',55,0,0,1),'FOOD-021':('rice_porridge',35,0,15,3),'FOOD-022':('pumpkin_porridge',50,3,0,1)}
 for line in (ROOT/'docs/生产配方总表.md').read_text(encoding='utf-8').splitlines():
  if not line.startswith('|'):continue
  c=[v.strip() for v in line.strip('|').split('|')];rid=c[0].split(' ')[0]
  if rid not in set(foods)|{'FOOD-040'}:continue
  name=c[0].split(' ',1)[1];inputs={'rice':1,'potato':1} if rid=='FOOD-020' else counts(c[1])
  if rid=='FOOD-040':
   entry={'id':rid,'name':name,'inputs':inputs,'outputs':{'rice':1},'minutes':int(c[4]),'energy':int(c[5]),'approval':c[7]};mills=[v for v in mills if v['id']!=rid]+[entry]
   items['rice']={'name':'米','size':[1,1],'stack':10,'tier':1,'icon':0,'description':'石磨将稻谷碾成米；不腐坏，不能直接食用，可烹饪米饭与粥。'};quality['items']['rice']=2;continue
  key,hunger,sanity,water,out=foods[rid]
  entry={'id':rid,'name':name,'inputs':inputs,'outputs':{key:out},'minutes':int(c[4]),'energy':int(c[5]),'cold':False,'heat':3,'electric_wh':100,'approval':c[7]}
  if rid=='FOOD-020':entry['vegetables']=1
  recipes=[v for v in recipes if v['id']!=rid]+[entry]
  items[key]={'name':name,'size':[1,1],'stack':10,'tier':0,'icon':0,'shelf_days':3,'cooked_hunger':hunger,'food_sanity':sanity,'food_water':water,'fullness':True,'description':f'每份饱腹+{hunger}、精神+{sanity}、饮水+{water}；饱餐108游戏分钟、精力消耗-30%；保存3游戏日，同菜当日精神收益递减。'};quality['items'][key]=2
 stock=read('test_starting_supplies.json');stock.update(corn=10,pumpkin=10,paddy=10,rice=10,corn_seeds=5,pumpkin_seeds=5,paddy_seeds=5)
 points=read('school_ground_loot.json')
 for i,key in enumerate(['corn','pumpkin','paddy']):
  pid='school-seed-'+key;points=[v for v in points if v['key']!=pid]+[{'key':pid,'floor':2,'position':[744+i*24,864],'id':key+'_seeds','quantity':1}]
 for n,v in [('items.json',items),('item_quality.json',quality),('crop_catalog.json',crops),('kitchen_recipes.json',recipes),('mill_recipes.json',mills),('test_starting_supplies.json',stock),('school_ground_loot.json',points)]:save(n,v)
 print('Exported three crop/seed pairs, rice processing, seven foods and test supply')
if __name__=='__main__':export()
