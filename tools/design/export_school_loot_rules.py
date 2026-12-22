"""Export only the school values approved by the user on 2026-11-10."""
from pathlib import Path
import hashlib
import json
ROOT=Path(__file__).resolve().parents[2]
source=ROOT/'art-tests/evidence/container-loot-v4-proposal.json'
assert hashlib.sha256(source.read_bytes()).hexdigest()=='bdf2151583fb61934d73758221a760852d50e9253f7834415669a980618c73a9'
old=json.loads(source.read_text(encoding='utf-8'))
entities={
    'drawer':{'capacity':[4,3],'seconds':3},'locker':{'capacity':[6,4],'seconds':4},
    'crate':{'capacity':[8,5],'seconds':4},'toolbox':{'capacity':[6,4],'seconds':4},
    'safe':{'capacity':[6,4],'seconds':5},
}
mapping={
    'C01':('drawer','desk_drawer','101课桌抽屉'),'C02':('drawer','filing_cabinet','教师文件柜'),
    'C03':('locker','student_cabinet','学生储物柜'),'C04':('locker','material_cabinet','维修材料柜'),
    'C05':('toolbox','tool_chest','维修工具箱'),'C06':('locker','medical_cabinet','医务药柜'),
    'C07':('locker','student_cabinet','学生储物柜'),'C08':('crate','supply_crate','后勤补给箱'),
    'C09':('drawer','desk_drawer','201课桌抽屉'),'C10':('toolbox','tool_chest','电脑零件箱'),
    'C11':('locker','lab_cabinet','实验材料柜'),'C12':('locker','student_cabinet','美术材料柜'),
    'C13':('drawer','filing_cabinet','图书资料柜'),'C14':('safe','safe','档案保险柜'),
    'C15':('locker','student_cabinet','学生储物柜'),'C16':('locker','lab_cabinet','实验器材柜'),
    'S01':('crate','supply_crate','食堂补给箱'),'S02':('crate','supply_crate','干货周转箱'),
    'S03':('locker','student_cabinet','体育馆更衣柜'),'S04':('toolbox','tool_chest','体育馆维护箱'),
    'S05':('drawer','filing_cabinet','门卫抽屉柜'),'S06':('crate','supply_crate','维修屋周转箱'),
}
gates={'C02':'crowbar','C08':'bolt_cutters','C14':'crowbar','C16':'crowbar'}
pools={key:old['pools'][key] for key in sorted({row[1] for row in old['school']})}
assert len(pools)==11
for item in pools['materials']['normal']:
    if item['id'] in ['wood','iron']:item['quantity']=[9,15]
points={}
for id,pool,grade in old['school']:
    entity,art,name=mapping[id]
    points[id]={'entity':entity,'type':art,'name':name,'pool':pool,'grade':grade}
    if id in gates:points[id]['required_tool']=gates[id]
result={'status':'User approved school B, 2026-11-10; not future-map pools or four candidate entities.',
    'counts':{key:old['counts'][key] for key in ['S','M','L']},'rare_rates':old['grade_rare_rates'],
    'entities':entities,'pools':pools,'points':points,'cooldown_hours':72,'max_candidates':9,
    'approved_source_sha256':hashlib.sha256(source.read_bytes()).hexdigest()}
(ROOT/'art-tests/expedition/data/school_loot_rules.json').write_text(json.dumps(result,ensure_ascii=False,indent=2),encoding='utf-8')
print('Exported approved 22 points, 11 pools and five school entity categories.')
