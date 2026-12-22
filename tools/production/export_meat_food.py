"""Export the six approved meat foods from the sole recipe master."""
from pathlib import Path
import json,re

ROOT=Path(__file__).resolve().parents[2]
DATA=ROOT/'art-tests/expedition/data'
FOODS={
 'FOOD-009':('meat_soup',55,3,{'raw_meat':2,'raw_water':1},'warm'),
 'FOOD-011':('bone_broth',40,2,{'bone':2,'raw_water':1},'warm'),
 'FOOD-012':('roast_meat',50,3,{'raw_meat':1},''),
 'FOOD-013':('smoked_meat_eggs',65,5,{'smoked_meat':1,'egg':1},''),
 'FOOD-014':('fried_eggs',35,2,{'egg':2},''),
 'FOOD-036':('smoked_meat',45,0,{'raw_meat':2},''),
}
def read(path):return json.loads(path.read_text(encoding='utf-8-sig'))
def save(path,value):path.write_text(json.dumps(value,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
def main():
 rows={}
 for line in (ROOT/'docs/生产配方总表.md').read_text(encoding='utf-8-sig').splitlines():
  cells=line.strip('|').split('|')
  if cells[0].split(' ')[0] in FOODS:rows[cells[0].split(' ')[0]]=cells
 assert len(rows)==6
 items=read(DATA/'items.json');quality=read(DATA/'item_quality.json');kitchen=read(DATA/'kitchen_recipes.json');dry=read(DATA/'drying_recipes.json')
 kitchen=[r for r in kitchen if r['id'] not in FOODS];dry=[r for r in dry if r['id'] not in FOODS]
 for ident,(item,hunger,sanity,inputs,buff) in FOODS.items():
  c=rows[ident];name=c[0].split(' ',1)[1];background=ident=='FOOD-036'
  ingredient_names={'生肉':'raw_meat','骨头':'bone','蛋':'egg','熏肉':'smoked_meat','生水':'raw_water'}
  parsed={ingredient_names[n]:int(q) for n,q in re.findall(r'([^、\s×]+)\s*×(\d+)',c[1])}
  assert parsed==inputs and c[2]==name+'1',f'master recipe mismatch: {ident}'
  inputs=parsed
  assert int(c[5])==2 and (background or int(c[4])==10)
  recipe=dict(id=ident,name=name,inputs=inputs,outputs={item:1},minutes=1440 if background else int(c[4]),energy=int(c[5]),source='docs/生产配方总表.md',approval=c[7])
  (dry if background else kitchen).append(recipe)
  info=dict(name=name,size=[1,1],stack=2,tier=0,icon=0,cooked_hunger=hunger,food_sanity=sanity,food_water=0,fullness=not background,
   description=f'饱腹+{hunger}、精神+{sanity}；'+('不腐坏。' if background else '保存3游戏日。')+('暖胃6游戏小时，体力恢复+25%。' if buff else '')+'饱腹高于80时获得饱餐；同菜当日精神收益递减。')
  if not background:info['shelf_days']=3
  if buff:info['food_buff']=buff
  items[item]=info;quality['items'][item]=2
 save(DATA/'items.json',items);save(DATA/'item_quality.json',quality);save(DATA/'kitchen_recipes.json',kitchen);save(DATA/'drying_recipes.json',dry)
 print('Exported six approved meat foods, stack2')
if __name__=='__main__':main()
