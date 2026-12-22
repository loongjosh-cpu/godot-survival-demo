"""Export approved BUILD-056/059 and fire parameters without changing their original costs."""
from pathlib import Path
import json,re
ROOT=Path(__file__).resolve().parents[2];DATA=ROOT/'art-tests/expedition/data'
def read(n):return json.loads((DATA/n).read_text(encoding='utf-8-sig'))
def save(n,v):(DATA/n).write_text(json.dumps(v,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
def main():
 names={v['name']:k for k,v in read('items.json').items()};names.update({'铜导线':'wire','木材':'wood','机械组件':'mechanical_module'})
 builds=read('homestead_builds.json')
 for rid,key,kind,foot in [('BUILD-056','flamethrower','flamer',[2,2]),('BUILD-059','acoustic_panel','soundwall',[2,1])]:
  c=next(l.strip('|').split('|') for l in (ROOT/'docs/生产配方总表.md').read_text(encoding='utf-8').splitlines() if l.startswith('|'+rid+' '));name=c[0].split(' ',1)[1].replace('（每面）','')
  inputs={names[n.strip()]:int(q) for n,q in re.findall(r'([^、＋+0-9×]+)\s*×?\s*(\d+)',c[1].replace('**',''))}
  builds=[b for b in builds if b['id']!=key]+[dict(id=key,name=name,recipe=rid,kind=kind,footprint=foot,inputs=inputs,minutes=int(c[4]),energy=int(c[5]),slots=0,capacity=[0,0],shared=False,enabled=True,reason='',art='res://expedition/art/home/'+key+'-runtime-v1.png',source='docs/生产配方总表.md；docs/家园防御设计.md',approval=c[7])]
 save('homestead_builds.json',builds)
 rules=read('home_defense_rules.json');rules['durability']['flamer']=200;save('home_defense_rules.json',rules)
 save('fire_defense.json',dict(source='docs/家园防御设计.md；docs/能源系统设计.md',approval='2026-10-26用户同意三组家园防御收尾方案',damage_per_second=10,spray_seconds=6,cooldown_seconds=10,linger_seconds=6,heat_per_second=.5,length_cells=2,width_cells=2,fuel_heat={'alcohol':30,'diesel':40,'gasoline':60}))
 print('Exported fire/sound facilities and approved fire rules')
if __name__=='__main__':main()
