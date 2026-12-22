"""2026-10-27 approved logistics slice; market amounts/values are delegated tuning data."""
import json,re
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
D=ROOT/'art-tests/expedition/data'
def read(n):return json.loads((D/n).read_text(encoding='utf-8'))
def write(n,v):(D/n).write_text(json.dumps(v,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
def main():
 items=read('items.json');names={v['name']:k for k,v in items.items()}
 new={'drone':'无人机','cargo_module':'载重模块','communication_module':'通讯模块'}
 for k,n in new.items():items[k]={'name':n,'size':[3,2] if k=='drone' else [1,1],'stack':1 if k=='drone' else 3,'tier':2,'icon':0,'description':{'drone':'在平台充电、装配并运送网络交易货物。','cargo_module':'装在无人机上，扩展货舱；可以重复安装。','communication_module':'装在无人机上，通过家园基站进行网络交易。'}[k]}
 names.update({n:k for k,n in new.items()})
 recipes=[];builds=read('homestead_builds.json')
 for line in (ROOT/'docs/生产配方总表.md').read_text(encoding='utf-8').splitlines():
  if not line.startswith(('|GEAR-001 ','|GEAR-003 ','|GEAR-024 ','|BUILD-060 ','|BUILD-068 ')):continue
  c=[x.strip() for x in line.strip('|').split('|')];rid,name=c[0].split(' ',1)
  inputs={names[n.strip()]:int(q) for n,q in re.findall(r'([^、＋+0-9×]+)\s*×?\s*(\d+)',c[1])}
  if rid.startswith('GEAR'):
   recipes.append({'id':rid,'name':name,'inputs':inputs,'outputs':{names[name]:1},'minutes':int(c[4]),'energy':int(c[5]),'approval':'2026-10-27 user approved logistics implementation; original inputs retained'})
  else:
   k='network_station' if rid=='BUILD-060' else 'drone_platform'
   builds=[b for b in builds if b['id']!=k]
   builds.append({'id':k,'recipe':rid,'name':name,'footprint':[3,3],'inputs':inputs,'minutes':int(c[4]),'energy':int(c[5]),'kind':k,'capacity':[0,0],'shared':False,'enabled':True,'continuous_watts':30 if k=='network_station' else 50,'art':f'res://expedition/art/home/{k}.svg'})
 write('items.json',items);write('drone_recipes.json',recipes);write('homestead_builds.json',builds)
 old=read('home_merchant.json')['values'];values={}
 for k,v in items.items():
  values[k]=old.get(k,max(1,(v['size'][0]*v['size'][1])*[3,8,20,35][min(int(v.get('tier',0)),3)]))
 values.update({'drone':100,'cargo_module':45,'communication_module':70})
 values.update({'wood':1,'paper':1,'iron':2,'cloth':2,'copper':2,'rubber':2,'plastic':2,'glass':2,'thread':3,'parts':3,'controller':30,'power_module':25,'electronics':15,'reinforced_plate':20,'polymer':22,'mechanical_module':25,'carbon_plate':45,'military_armor':150,'military_boots':35,'medicine':30,'filter_module':18,'canteen':12,'water':3})
 keys='wood iron paper cloth thread parts electronics copper rubber plastic glass plank charcoal fasteners rope sheet wire glue controller power_module mechanical_module reinforced_plate polymer carbon_plate medicine bandage herbal_decoction painkiller stimulant military_armor military_boots filter_module canteen water ration can fermented_liquid fertilizer seeds cabbage_seeds carrot_seeds knife axe molotov extinguisher repair_kit'.split()
 stock={k:min(int(items[k].get('stack',3)),3) for k in keys if k in items}
 write('black_market.json',{'status':'User delegated development values/stock on 2026-10-27; buys every registered item. Tune after playtesting.','buy_factor':.8,'sell_factor':1.5*1.15,'refresh_days':4,'flight_seconds':7200,'charge_seconds':3600,'stock':stock,'values':values})
 # Code-native static prototypes: facility canvas 72x96, ground footprint 72x72.
 art=ROOT/'art-tests/expedition/art'
 for k in new:
  body='<path d="M4 5L20 19M20 5L4 19" stroke="#aebcab" stroke-width="3"/><rect x="8" y="8" width="8" height="8" rx="2" fill="#708b78"/>' if k=='drone' else '<rect x="4" y="5" width="16" height="15" rx="2" fill="#8c9c77" stroke="#d7dbb6"/><path d="M7 10H17M7 14H17" stroke="#344c42" stroke-width="2"/>'
  (art/'icons'/f'{k}.svg').write_text(f'<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24">{body}</svg>',encoding='utf-8')
 for k in ['drone_platform','network_station']:
  body='<rect x="6" y="36" width="60" height="48" rx="6" fill="#526b60" stroke="#a2b09a" stroke-width="3"/><circle cx="36" cy="58" r="17" fill="none" stroke="#c4bc85" stroke-width="3"/><path d="M20 46L52 70M52 46L20 70" stroke="#d2d9be" stroke-width="4"/>' if k=='drone_platform' else '<rect x="12" y="40" width="48" height="44" rx="4" fill="#53685d" stroke="#a5ad92" stroke-width="3"/><path d="M36 43V12M20 20Q36 3 52 20M25 28Q36 16 47 28" fill="none" stroke="#ccd2a8" stroke-width="3"/><rect x="20" y="50" width="32" height="14" fill="#9eb896"/>'
  (art/'home'/f'{k}.svg').write_text(f'<svg xmlns="http://www.w3.org/2000/svg" width="72" height="96" viewBox="0 0 72 96"><ellipse cx="36" cy="85" rx="33" ry="8" fill="#1c3029" opacity=".5"/>{body}</svg>',encoding='utf-8')
 print('Exported logistics recipes, 2 facilities, 3 items,',len(stock),'market goods and values for',len(items),'items')
if __name__=='__main__':main()
