"""Export approved GEAR-023 and reusable canteen properties from canonical documents."""
import json,re
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
DATA=ROOT/'art-tests/expedition/data'
def main():
 source=(ROOT/'docs/道具与装备表.md').read_text(encoding='utf-8').split('### 水壶（',1)[1].split('### E.',1)[0]
 capacity=int(re.search(r'\|容量\|(\d+)份',source)[1])
 size=[int(v) for v in re.search(r'\|占格\|(\d+)×(\d+)',source).groups()]
 stack=int(re.search(r'\|堆叠\|(\d+)',source)[1])
 row=next(l for l in (ROOT/'docs/生产配方总表.md').read_text(encoding='utf-8').splitlines() if l.startswith('|GEAR-023 '))
 c=[x.strip() for x in row.strip('|').split('|')]
 assert c[1]=='铁皮 ×1、塑料 ×1' and c[2]=='水壶1' and c[3]=='制造台'
 load=lambda n:json.loads((DATA/n).read_text(encoding='utf-8'))
 write=lambda n,d:(DATA/n).write_text(json.dumps(d,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
 items=load('items.json');items['canteen']={'name':'水壶','size':size,'stack':stack,'tier':0,'icon':0,'description':'可反复灌装净水的便携水壶。饮空后保留空壶，可在背包或打开的储水容器间转移净水。'};write('items.json',items)
 recipes=[r for r in load('workbench_recipes.json') if r['id']!='GEAR-023'];recipes.append({'id':'GEAR-023','name':'水壶','inputs':{'sheet':1,'plastic':1},'outputs':{'canteen':1},'facility':c[3],'minutes':int(c[4]),'energy':int(c[5]),'approval':c[7]});write('workbench_recipes.json',recipes)
 write('canteen_rules.json',{'capacity':capacity,'source':'docs/道具与装备表.md 水壶；GEAR-023'})
 pricing=(ROOT/'docs/交易与贵重品设计.md').read_text(encoding='utf-8').split('### 水壶估值',1)[1].split('## 5.',1)[0]
 base=int(re.search(r'\|空水壶\|(\d+)\|',pricing)[1]);unit=int(re.search(r'\|壶内每份净水\|(\d+)\|',pricing)[1])
 market=load('home_merchant.json');market['values']['canteen']=base
 assert float(market['values']['water'])==unit
 if 'canteen' not in market['accepted']:market['accepted'].append('canteen')
 market['stock']['canteen']=0;write('home_merchant.json',market)
 print('Exported approved canteen/recipe and delegated state-based quote',base,unit)
if __name__=='__main__':main()
