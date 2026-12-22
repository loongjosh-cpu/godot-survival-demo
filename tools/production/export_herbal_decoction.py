"""Export confirmed FOOD-030 from the sole recipe table; no new costs."""
import json
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
DATA=ROOT/'art-tests/expedition/data'
def export():
    row=next(line.strip('|').split('|') for line in (ROOT/'docs/生产配方总表.md').read_text(encoding='utf-8').splitlines() if line.startswith('|FOOD-030 '))
    assert row[1]=='药草 ×2、生水 ×1' and row[2]=='草药汤剂1'
    recipes=json.loads((DATA/'kitchen_recipes.json').read_text(encoding='utf-8'))
    recipe={'id':'FOOD-030','name':'草药汤剂','inputs':{'herb':2,'raw_water':1},'outputs':{'herbal_decoction':1},'minutes':int(row[4]),'energy':int(row[5]),'approval':row[7]}
    recipes=[r for r in recipes if r['id']!='FOOD-030']+[recipe]
    (DATA/'kitchen_recipes.json').write_text(json.dumps(recipes,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    items=json.loads((DATA/'items.json').read_text(encoding='utf-8'))
    items['herbal_decoction']={'name':'草药汤剂','size':[1,1],'stack':3,'tier':0,'icon':0,'medical':True,'description':'立即治愈感冒，不恢复生命，不治疗其它疾病。没有感冒时不会消耗。'}
    (DATA/'items.json').write_text(json.dumps(items,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    quality=json.loads((DATA/'item_quality.json').read_text(encoding='utf-8'));quality['items']['herbal_decoction']=2
    (DATA/'item_quality.json').write_text(json.dumps(quality,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
if __name__=='__main__':export()
