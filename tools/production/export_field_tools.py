"""Tool item prototype properties; recipes remain exported from the sole table."""
import json
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2];DATA=ROOT/'art-tests/expedition/data'
def export():
    read=lambda name:json.loads((DATA/name).read_text(encoding='utf-8'))
    items=read('items.json');quality=read('item_quality.json');stock=read('test_starting_supplies.json')
    for key,name,effect in [('crowbar','撬棍','撬开教师文件柜、档案保险柜和实验器材柜'),('bolt_cutters','断线钳','剪开后勤补给箱的锁链')]:
        items[key]={'name':name,'size':[1,3],'stack':1,'tier':0,'icon':0,'condition_tool':True,'description':effect+'；放在背包即可，不占道具槽，不消耗工具。精力耗尽不可开启，移动/受击可中断并保留进度；普通搜索不额外收费。'}
        quality['items'][key]=3;stock[key]=1
    for name,value in [('items.json',items),('item_quality.json',quality),('test_starting_supplies.json',stock)]:
        (DATA/name).write_text(json.dumps(value,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    print('Two nonconsumable backpack tools exported; dimensions/grade remain test properties')
if __name__=='__main__':export()
