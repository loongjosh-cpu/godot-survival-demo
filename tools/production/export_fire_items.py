"""Export only approved portable fire items and GEAR-017/020."""
import json,re
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2];DATA=ROOT/'art-tests/expedition/data'
def main():
 read=lambda n:json.loads((DATA/n).read_text(encoding='utf-8'))
 write=lambda n,d:(DATA/n).write_text(json.dumps(d,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
 source=(ROOT/'docs/道具与装备表.md').read_text(encoding='utf-8').split('### 燃烧瓶与灭火器（',1)[1].split('### 水壶（',1)[0]
 rows={c[0]:c[1:] for l in source.splitlines() if l.startswith('|') for c in [[v.strip() for v in l.strip('|').split('|')]]}
 items=read('items.json');rules={};names={'molotov':'燃烧瓶','extinguisher':'灭火器'}
 for i,(ident,name) in enumerate(names.items()):
  dims=[int(n) for n in rows['占格'][i].split('×')]
  items[ident]={'name':name,'size':dims,'stack':int(rows['堆叠'][i]),'tier':0,'icon':0,'description':'落地形成火区，也会伤及自己。不能穿墙或关门投掷。' if i==0 else '清除地面火焰。持续喷火可能使地面重新燃烧。'}
  rules[ident]={key:float(rows[label][i]) for label,key in [('射程格','range_cells'),('前摇秒','windup'),('飞行秒','flight'),('总动作秒','action'),('留火秒','linger'),('使用次数','uses')]}
 recipes=[r for r in read('workbench_recipes.json') if r['id'] not in ['GEAR-017','GEAR-020']]
 mapping={'玻璃':'glass','酒精':'alcohol','布料':'cloth','铁皮':'sheet','橡胶':'rubber','塑料':'plastic'}
 for line in (ROOT/'docs/生产配方总表.md').read_text(encoding='utf-8').splitlines():
  if not line.startswith(('|GEAR-017 ','|GEAR-020 ')):continue
  c=[x.strip() for x in line.strip('|').split('|')];rid,name=c[0].split(' ',1)
  inputs={mapping[n.strip()]:int(q) for n,q in re.findall(r'([^、＋+0-9×]+)\s*×?\s*(\d+)',c[1])}
  recipes.append({'id':rid,'name':name,'inputs':inputs,'outputs':{'molotov' if rid=='GEAR-017' else 'extinguisher':1},'facility':c[3],'minutes':int(c[4]),'energy':int(c[5]),'approval':c[7]})
 write('items.json',items);write('workbench_recipes.json',recipes);write('fire_items.json',rules)
 print('Exported two approved portable fire items and original recipes')
if __name__=='__main__':main()
