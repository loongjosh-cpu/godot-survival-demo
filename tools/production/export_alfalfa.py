"""Export the approved original alfalfa crop and compost recipe."""
from pathlib import Path
import json
ROOT=Path(__file__).resolve().parents[2]
DATA=ROOT/'art-tests/expedition/data'
def read(path):return json.loads(path.read_text(encoding='utf-8-sig'))
def save(path,value):path.write_text(json.dumps(value,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
def main():
 row=next(line.strip('|').split('|') for line in (ROOT/'docs/生产配方总表.md').read_text(encoding='utf-8-sig').splitlines() if line.startswith('|COMPOST-002 '))
 assert row[:7]==['COMPOST-002 苜蓿堆肥','苜蓿3','肥料1','堆肥箱','1游戏日（后台）','2','无']
 crop_row=next(line for line in (ROOT/'docs/种植与烹饪设计.md').read_text(encoding='utf-8-sig').splitlines() if line.startswith('| 苜蓿 | 0 |'))
 assert [x.strip() for x in crop_row.strip('|').split('|')][1:6]==['0','2','2 日','×6','不腐']
 crops=read(DATA/'crop_catalog.json');crops=[c for c in crops if c['id']!='alfalfa']
 crops.append(dict(id='alfalfa',name='苜蓿',seed='alfalfa_seeds',temperature=0,light=2,days=2,yield_count=6,water_cost=1,cooked_ingredient=False,mature_art='res://expedition/art/icons/alfalfa_plant.png'))
 save(DATA/'crop_catalog.json',crops)
 items=read(DATA/'items.json')
 items['alfalfa']=dict(name='苜蓿',size=[1,1],stack=3,tier=0,icon=0,raw_hunger=6,raw_sanity=-2,description='可用于堆肥，也能生食充饥，但会影响心情。干燥后便于长期储存。')
 items['alfalfa_seeds']=dict(name='苜蓿种子',size=[1,1],stack=3,tier=0,icon=0,seed_for='alfalfa',description='可在光照充足的种植设施中播种，成熟后收获苜蓿并留种。')
 save(DATA/'items.json',items)
 quality=read(DATA/'item_quality.json');quality['items'].update(alfalfa=2,alfalfa_seeds=2);save(DATA/'item_quality.json',quality)
 recipes=read(DATA/'compost_recipes.json');recipes=[r for r in recipes if r['id']!='COMPOST-002']
 recipes.append(dict(id='COMPOST-002',name='苜蓿堆肥',inputs={'alfalfa':3},outputs={'fertilizer':1},minutes=1440,energy=2,source='docs/生产配方总表.md',approval=row[7]));save(DATA/'compost_recipes.json',recipes)
 stock=read(DATA/'test_starting_supplies.json');stock['alfalfa_seeds']=3;save(DATA/'test_starting_supplies.json',stock)
 print('Exported alfalfa, seed, original one-day compost, finite test seeds3')
if __name__=='__main__':main()
