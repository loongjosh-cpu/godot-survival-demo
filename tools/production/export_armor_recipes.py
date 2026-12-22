"""Export armor recipe subsets from the sole approved master table."""
import json,re
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
NAMES={'布甲':'cloth_armor','皮甲':'leather_armor','铁片甲':'iron_armor','链甲':'chain_armor','插板甲':'plate_armor','复合甲':'composite_armor','军用防弹衣':'military_armor','基础修补料':'basic_armor_patch','高级修补料':'advanced_armor_patch','皮革':'leather','布料':'cloth','丝线':'thread','铁皮':'sheet','紧固件':'fasteners','高分子材料':'polymer','碳纤维板':'carbon_plate','铁料':'iron','胶料':'adhesive'}
NAMES.update({"软底鞋":"soft_shoes","战术靴":"tactical_boots","伪装斗篷":"camouflage_cloak","橡胶":"rubber","绳索":"rope"})
IDS={"GEAR-009","GEAR-010","GEAR-011",'GEAR-006','GEAR-007','GEAR-008','GEAR-030','GEAR-031','GEAR-032','GEAR-040','GEAR-041'}
def counts(value):
 return {NAMES[n.strip()]:int(q) for n,q in re.findall(r'([^、＋+0-9×]+)\s*×?\s*(\d+)',value)}
def export():
 target=ROOT/'art-tests/expedition/data/sewing_recipes.json'
 result=[r for r in json.loads(target.read_text(encoding='utf-8')) if r['id'] not in IDS]
 salvage={}
 for line in (ROOT/'docs/生产配方总表.md').read_text(encoding='utf-8').splitlines():
  if not line.startswith('|GEAR-'):continue
  c=[v.strip() for v in line.strip('|').split('|')];rid,name=c[0].split(' ',1)
  if rid in IDS:result.append(dict(id=rid,name=name,inputs=counts(c[1]),outputs=counts(c[2]),minutes=int(c[4]),energy=int(c[5]),facility=c[3],approval=c[7]))
  if rid in {f'GEAR-{i:03}' for i in range(33,40)}:salvage[next(iter(counts(c[1])))]=dict(recipe=rid,outputs=counts(c[2]))
 assert sum(r['id'] in IDS for r in result)==11 and len(salvage)==7
 target.write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
 (target.parent/'armor_salvage.json').write_text(json.dumps(salvage,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
 print('Exported eleven armor/stealth manufacture recipes and seven salvage mappings')
if __name__=='__main__':export()
