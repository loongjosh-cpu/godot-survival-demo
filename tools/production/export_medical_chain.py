"""Approved medical slice. Inputs/costs come only from the canonical recipe table."""
import json,re
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
DATA=ROOT/'art-tests/expedition/data'
NAMES={'铜料':'copper','玻璃':'glass','铁皮':'sheet','清洁布':'clean_cloth','药草':'herb','酒精':'alcohol','塑料':'plastic','发酵液':'fermented_liquid','药品':'medicine','止痛药':'painkiller','兴奋剂':'stimulant'}
def counts(value):
    out={}
    for name,qty in re.findall(r'([^、＋+0-9×]+)\s*×?\s*(\d+)',value.replace('**','')):out[NAMES[name.strip()]]=int(qty)
    assert out,value
    return out
def export():
    rows={}
    for line in (ROOT/'docs/生产配方总表.md').read_text(encoding='utf-8').splitlines():
        if not line.startswith('|'):continue
        c=line.strip('|').split('|');key=c[0].split(' ')[0]
        if key in ['BUILD-005','BUILD-028','GEAR-016','MED-002','MED-003','FUEL-001']:rows[key]=c
    assert len(rows)==6
    builds=json.loads((DATA/'homestead_builds.json').read_text(encoding='utf-8'))
    for rid,ident,name,kind,size in [('BUILD-005','distiller','蒸馏器','distiller',[2,1]),('BUILD-028','medical_table','医疗台','medical',[2,2])]:
        c=rows[rid];entry={'id':ident,'name':name,'recipe':rid,'inputs':counts(c[1]),'minutes':int(c[4]),'energy':int(c[5]),'kind':kind,'footprint':size,'capacity':[0,0],'slots':0,'shared':False,'enabled':True,'reason':'','art':f'res://expedition/art/home/{ident}-runtime-v1.png','source':'docs/生产配方总表.md；docs/家园建造参数.md','approval':c[7]}
        builds=[e for e in builds if e['id']!=ident]+[entry]
    (DATA/'homestead_builds.json').write_text(json.dumps(builds,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    for filename,ids in [('medical_recipes.json',['MED-002','MED-003','GEAR-016']),('distiller_recipes.json',['FUEL-001'])]:
        recipes=[]
        for rid in ids:
            c=rows[rid];entry={'id':rid,'name':c[0].split(' ',1)[1],'inputs':counts(c[1]),'outputs':counts(c[2]),'minutes':int(c[4]),'energy':int(c[5]),'facility':c[3],'approval':c[7]}
            entry.update({'heat':3} if rid=='FUEL-001' else {'electric_wh':100})
            recipes.append(entry)
        (DATA/filename).write_text(json.dumps(recipes,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
if __name__=='__main__':export()
