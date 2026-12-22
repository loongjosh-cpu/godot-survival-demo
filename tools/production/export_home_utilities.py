"""Export approved2026-10-26 utility facilities from the sole recipe master."""
import json,re
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2];DATA=ROOT/'art-tests/expedition/data'
def read(n):return json.loads((DATA/n).read_text(encoding='utf-8-sig'))
def save(n,v):(DATA/n).write_text(json.dumps(v,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
def main():
 names={v['name']:k for k,v in read('items.json').items()};names.update({'铁料':'iron','铜导线':'wire','高级容器':'advanced_container'})
 rows={}
 for line in (ROOT/'docs/生产配方总表.md').read_text(encoding='utf-8').splitlines():
  if line.startswith('|BUILD-'):
   c=[v.strip() for v in line.strip('|').split('|')];rid,name=c[0].split(' ',1);rows[rid]=(name,c)
 def counts(s):return {names[n.strip()]:int(q) for n,q in re.findall(r'([^、＋+0-9×]+)\s*×?\s*(\d+)',s.replace('**',''))}
 specs=[('manufacturing_table','BUILD-001','workbench',[2,2]),('rain_collector','BUILD-030','rain_collector',[2,2]),('water_tank','BUILD-031','water_tank',[2,2]),('wind_generator','BUILD-039','power',[2,2]),('weather_station','BUILD-062','weather_station',[1,1])]
 builds=read('homestead_builds.json')
 for key,rid,kind,foot in specs:
  name,c=rows[rid];v=dict(id=key,name=name,recipe=rid,kind=kind,footprint=foot,inputs=counts(c[1]),minutes=int(c[4]),energy=int(c[5]),enabled=True,reason='',slots=0,capacity=[0,0],shared=False,art='res://expedition/art/home/'+key+'-runtime-v1.png',source='docs/生产配方总表.md；docs/家园建造参数.md',approval=c[7])
  if key=='manufacturing_table':v['art']='res://expedition/art/workbench-v1.png'
  if key=='wind_generator':v.update(power_type='wind',watts=500,capacity_wh=0,outdoor_only=True,preview_art='res://expedition/art/home/wind_generator-preview-v1.png')
  if key=='rain_collector':v.update(capacity=[4,4],outdoor_only=True)
  if key=='water_tank':v['capacity']=[6,6]
  if key=='weather_station':v['continuous_watts']=50
  builds=[b for b in builds if b['id']!=key]+[v]
 save('homestead_builds.json',builds)
 storage=read('storage_builds.json');name,c=rows['BUILD-044']
 for b in storage:
  if b['id']=='advanced_cabinet':b.update(inputs=counts(c[1]),enabled=True,reason='',art='res://expedition/art/home/advanced_cabinet-runtime-v1.png',approval=c[7])
 save('storage_builds.json',storage)
 items=read('items.json');quality=read('item_quality.json')
 for key,value in quality.items():
  if isinstance(value,dict) and key!='items':value.pop('advanced_container',None)
 for key,name in [('diesel','柴油'),('gasoline','汽油')]:
  items[key]=dict(name=name,size=[1,2],stack=3,tier=0,icon=0,description='可装入发电机的耐储燃料，也可保留供后续载具使用。');quality['items'][key]=1
 items['filter_module']['description']='可安装在雨水收集器上过滤生水。已使用的滤芯保留剩余次数。'
 save('items.json',items);save('item_quality.json',quality)
 print('Exported5 utility facilities, enabled advanced cabinet,2 fuel items')
if __name__=='__main__':main()
