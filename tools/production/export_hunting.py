"""Export only the approved hunting recipe subset from the sole table."""
from pathlib import Path
import json,re
ROOT=Path(__file__).resolve().parents[2]
D=ROOT/'art-tests/expedition/data'
NAMES={'丝线':'thread','木材':'wood','铁料':'iron','机械零件':'parts','生肉':'raw_meat','皮革':'leather','羽毛':'feather','油脂':'animal_fat','骨头':'bone','鹿角':'antler'}
for a in json.loads((D/'hunting_animals.json').read_text(encoding='utf-8')):NAMES[a['name']+'尸体']=a['carcass']
def counts(value):
 return {NAMES[n.strip()]:int(q) for n,q in re.findall(r'([^、＋+0-9×]+)\s*×?\s*(\d+)',value.replace('**',''))}
def main():
 recipes=[];builds=[]
 for line in (ROOT/'docs/生产配方总表.md').read_text(encoding='utf-8').splitlines():
  if not (line.startswith('|HUNT-') or line.startswith('|BUILD-010 ') or line.startswith('|BUILD-012 ') or line.startswith('|BUILD-011 ')):continue
  c=[v.strip() for v in line.strip('|').split('|')];rid,name=c[0].split(' ',1)
  if rid.startswith('HUNT-'):recipes.append(dict(id=rid,name=name,inputs=counts(c[1]),outputs=counts(c[2]),minutes=int(re.search(r'\d+',c[4])[0]),energy=int(c[5]),facility=c[3],approval=c[7]))
  else:
   id={'BUILD-010':'hunting_trap','BUILD-011':'large_hunting_trap','BUILD-012':'butcher_table'}[rid];kind='butcher' if rid=='BUILD-012' else 'hunting_trap'
   builds.append(dict(id=id,name=name,recipe=rid,inputs=counts(c[1]),minutes=int(c[4]),energy=int(c[5]),kind=kind,footprint=[2,2] if rid=='BUILD-012' else [1,1],slots=0,capacity=[0,0],shared=False,enabled=True,reason='',art='res://expedition/art/home/hunting-trap-open-runtime-v1.png' if rid!='BUILD-012' else 'res://expedition/art/home/butcher-table-runtime-v1.png',source='docs/生产配方总表.md；docs/狩猎与诱捕设计.md',approval=c[7]))
 assert len(recipes)==13 and len(builds)==3
 for build in builds:
  if build['id']=='large_hunting_trap':build['large_capture']=True
 source=(ROOT/'docs/狩猎与诱捕设计.md').read_text(encoding='utf-8')
 pool=source.split('### 1.2',1)[1].split('## 2.',1)[0]
 weights={n:int(q) for n,q in re.findall(r'^\|([^|]+)\|(\d+)%\|$',pool,re.M)}
 animals=json.loads((D/'hunting_animals.json').read_text(encoding='utf-8'))
 assert len(weights)==13 and sum(weights.values())==100
 for animal in animals:animal['large_weight']=weights[animal['name']]
 (D/'hunting_animals.json').write_text(json.dumps(animals,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
 sizes={}
 section=source.split('### 3.3',1)[1].split('### 3.4',1)[0]
 for names,w,h in re.findall(r'^\| ([^|]+?) 尸体 \| (\d+)×(\d+) \|',section,re.M):
  for name in names.split(' / '):sizes[name]=[int(w),int(h)]
 assert len(sizes)==13
 path=D/'items.json';items=json.loads(path.read_text(encoding='utf-8'))
 for animal in animals:items[animal['carcass']]['size']=sizes[animal['name']]
 path.write_text(json.dumps(items,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
 (D/'butcher_recipes.json').write_text(json.dumps(recipes,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
 path=D/'homestead_builds.json';old=json.loads(path.read_text(encoding='utf-8'));old=[b for b in old if b['id'] not in ['hunting_trap','large_hunting_trap','butcher_table']];old.extend(builds);path.write_text(json.dumps(old,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
 print('Exported thirteen butcher recipes and three approved buildings and mixed pool/carcass dimensions')
if __name__=='__main__':main()
