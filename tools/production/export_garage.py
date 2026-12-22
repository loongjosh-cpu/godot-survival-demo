from pathlib import Path
import re,json
ROOT=Path(__file__).resolve().parents[2]
DATA=ROOT/'art-tests/expedition/data'
names={v['name']:k for k,v in json.loads((DATA/'items.json').read_text(encoding='utf-8-sig')).items()}
names.update({'铜导线':'wire','机械组件':'mechanical_module'})
rows=(ROOT/'docs/生产配方总表.md').read_text(encoding='utf-8').splitlines()
def recipe(rid,key,title,minutes=None,energy=None):
 c=next(l.strip('|').split('|') for l in rows if l.startswith('|'+rid+' '))
 return dict(id=key,name=title,recipe=rid,inputs={names[n.strip()]:int(q) for n,q in re.findall(r'([^、＋+0-9×]+)\s*×?\s*(\d+)',c[1].replace('**',''))},minutes=minutes or int(c[4]),energy=energy or int(c[5]),work_wh=0 if key in ['repair','bicycle'] else 100)
r=[recipe('BUILD-067','repair','修复车库')]
for rid,key,title,factor in [('BUILD-063','bicycle','自行车',.75),('BUILD-064','motorcycle','摩托车',.5),('BUILD-065','gas_car','油车',.4),('BUILD-066','electric_car','电车',.4)]:
 v=recipe(rid,key,title);v.update(factor=factor,art='res://expedition/art/home/'+key+'-garage-v1.png');r.append(v)
for i,(key,title) in enumerate([('trunk1','后备箱一级'),('trunk2','后备箱二级'),('economy1','能耗一级'),('economy2','能耗二级'),('trailer','拖车装置')],1):r.append(recipe('MOD-%03d'%i,key,title,240,30))
(DATA/'garage.json').write_text(json.dumps(r,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print('GARAGE: exported ten original recipes')
