"""Export the first three valuables from the sole trading catalogue."""
import json, re
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
DATA=ROOT/'art-tests/expedition/data'
def export():
    read=lambda name:json.loads((DATA/name).read_text(encoding='utf-8'))
    items=read('items.json');quality=read('item_quality.json');stock=read('test_starting_supplies.json');market=read('home_merchant.json')
    names={'腕表':'wristwatch','纪念币':'commemorative_coin','相机':'camera'}
    found=set()
    for line in (ROOT/'docs/交易与贵重品设计.md').read_text(encoding='utf-8').splitlines():
        cells=[v.strip() for v in line.strip('|').split('|')]
        if not line.startswith('|') or len(cells)!=6 or cells[0] not in names:continue
        key=names[cells[0]];found.add(key)
        size=[int(n) for n in re.findall(r'\d+',cells[1])]
        items[key]={'name':cells[0],'size':size,'stack':int(cells[2]),'tier':0,'icon':0,'valuable':True,
                    'description':'可交给行商交换补给；没有直接使用效果，也不是货币。'}
        quality['items'][key]=4 if key in ['wristwatch','camera'] else 3
        market['values'][key]=int(cells[4]);stock[key]=2 if key=='commemorative_coin' else 1
    assert found==set(names.values())
    for name,value in [('items.json',items),('item_quality.json',quality),('test_starting_supplies.json',stock),('home_merchant.json',market)]:
        (DATA/name).write_text(json.dumps(value,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    print('Three valuables exported; estimates retain suggestion status')
if __name__=='__main__':export()
