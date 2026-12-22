"""Extend existing production chains from the authoritative recipe table."""
import json
from pathlib import Path
from export_sewing import counts, NAMES
ROOT=Path(__file__).resolve().parents[2]
DATA=ROOT/'art-tests/expedition/data'
NAMES.update({'铁料':'iron','铁皮':'sheet','机械零件':'parts','生水':'raw_water','清洁布':'clean_cloth'})
def save(name,data): (DATA/name).write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
def export():
    items=json.loads((DATA/'items.json').read_text(encoding='utf-8'))
    for key,name,size,stack,grade,bonus in [('polymer','高分子材料',[2,1],5,3,0),('carbon_plate','碳纤维板',[2,1],3,4,0),('advanced_container','高级容器',[2,2],2,1,0),('tactical_pack','战术背包',[2,2],1,1,15),('expedition_pack','远征背包',[2,2],1,1,20)]:
        items[key]={'name':name,'size':size,'stack':stack,'tier':grade-1,'icon':0,'description':f'放入道具槽增加{bonus}格（基础20格）；最多装备一个背包，卸下需容量足够。' if bonus else '高级加工材料，仅用于配方输入，没有直接使用效果。'}
        if bonus: items[key]['pack_bonus']=bonus
    save('items.json',items)
    quality=json.loads((DATA/'item_quality.json').read_text(encoding='utf-8'))
    quality['items'].update(polymer=3,carbon_plate=4,advanced_container=1,tactical_pack=1,expedition_pack=1)
    quality['provisional'].update(advanced_container='尚无单列品质，普通测试显示',tactical_pack='尚无单独交易估值，普通测试显示；容量不决定品质',expedition_pack='尚无单独交易估值，普通测试显示；容量不决定品质')
    save('item_quality.json',quality)
    recipes=json.loads((DATA/'kitchen_recipes.json').read_text(encoding='utf-8'))
    builds=json.loads((DATA/'homestead_builds.json').read_text(encoding='utf-8'))
    found=set()
    for line in (ROOT/'docs/生产配方总表.md').read_text(encoding='utf-8').splitlines():
        if not line.startswith('|'): continue
        cells=[x.strip() for x in line.strip('|').split('|')]
        rid=cells[0].split(' ')[0]
        if rid not in ('BUILD-009','MAT-006'): continue
        found.add(rid); name=cells[0].split(' ',1)[1]
        if rid=='BUILD-009':
            entry={'id':'electric_kitchen','recipe':rid,'name':name,'footprint':[3,2],'inputs':counts(cells[1]),'minutes':int(cells[4]),'energy':int(cells[5]),'kind':'electric_kitchen','slots':0,'capacity':[0,0],'shared':False,'enabled':True,'reason':'','art':'res://expedition/art/home/electric-kitchen-runtime-v1.png','source':'docs/生产配方总表.md','approval':cells[7]}
            builds=[v for v in builds if v['id']!=entry['id']]+[entry]
        else:
            entry={'id':rid,'name':name,'inputs':counts(cells[1]),'outputs':counts(cells[2]),'minutes':int(cells[4]),'energy':int(cells[5]),'approval':cells[7]}
            recipes=[v for v in recipes if v['id']!=rid]+[entry]
    assert len(found)==2
    save('homestead_builds.json',builds); save('kitchen_recipes.json',recipes)
    print('Exported advanced materials/backpacks, electric kitchen and clean cloth')
if __name__=='__main__': export()
