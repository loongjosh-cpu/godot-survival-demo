"""Export this prototype's enabled recipes from the sole rule table; never edit JSON by hand."""
import json, re
from pathlib import Path
ROOT = Path(__file__).resolve().parents[2]
NAMES = {'木材':'wood','铁料':'iron','铜料':'copper','橡胶':'rubber','塑料':'plastic','贵金属':'gold','机械零件':'parts','木板':'plank','铁皮':'sheet','紧固件':'fasteners','铜导线':'wire','胶料':'adhesive','电子元件':'electronics','机械组件':'mechanical_module','控制板':'controller','电源组件':'power_module','木炭':'charcoal','清洁布':'clean_cloth','过滤组件':'filter_module','加固板':'reinforced_plate'}
NAMES.update({'高分子材料':'polymer','碳纤维板':'carbon_plate','高级容器':'advanced_container','布料':'cloth'})
NAMES.update({'水井装置':'well_kit','绷带':'bandage','夹板':'splint'})
NAMES.update({'撬棍':'crowbar','断线钳':'bolt_cutters'})
ENABLED = {1,2,3,4,8,9,10,11,12,13,14,15,16,17}
def counts(value):
    result = {}
    for name, qty in re.findall(r'([^、＋+0-9×]+)\s*×?\s*(\d+)', value):
        result[NAMES[name.strip()]] = int(qty)
    assert result, value
    return result
def export():
    result = []
    for line in (ROOT/'docs/生产配方总表.md').read_text(encoding='utf-8').splitlines():
        if not (line.startswith('|MAT-') or any(line.startswith('|'+rid+' ') for rid in ['GEAR-028','GEAR-018','GEAR-019','MED-001','MED-004'])): continue
        cells = [s.strip() for s in line.strip('|').split('|')]
        rid, name = cells[0].split(' ', 1)
        if rid not in ['GEAR-028','GEAR-018','GEAR-019','MED-001','MED-004'] and int(rid[4:]) not in ENABLED: continue
        assert cells[3] == '制造台' and cells[6] in ('无','无额外电/热'), line
        result.append(dict(id=rid,name=name,inputs=counts(cells[1]),outputs=counts(cells[2]),minutes=int(cells[4]),energy=int(cells[5]),facility=cells[3],approval=cells[7]))
    assert len(result)==len(ENABLED)+5
    target=ROOT/'art-tests/expedition/data/workbench_recipes.json'
    target.write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    print(f'Exported {len(result)} recipes from docs/生产配方总表.md')
if __name__=='__main__': export()
