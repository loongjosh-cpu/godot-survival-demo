"""Confirmed compost slice, canonical table only."""
from pathlib import Path
import json
ROOT=Path(__file__).resolve().parents[2];DATA=ROOT/'art-tests/expedition/data'
def export():
    rows={}
    for line in (ROOT/'docs/生产配方总表.md').read_text(encoding='utf-8').splitlines():
        if line.startswith(('|BUILD-020 ','|COMPOST-001 ')):
            c=line.strip('|').split('|');rows[c[0].split(' ')[0]]=c
    c=rows['COMPOST-001'];assert c[1:3]==['变质食物3','肥料1'] and c[4]=='2游戏日（后台）'
    recipe={'id':'COMPOST-001','name':'肥料','inputs':{'spoiled_food':3},'outputs':{'fertilizer':1},'minutes':2*24*60,'energy':int(c[5]),'source':'docs/生产配方总表.md','approval':c[7]}
    (DATA/'compost_recipes.json').write_text(json.dumps([recipe],ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    c=rows['BUILD-020'];assert c[1]=='木材 ×2'
    builds=json.loads((DATA/'homestead_builds.json').read_text(encoding='utf-8'));builds=[x for x in builds if x['id']!='composter']
    builds.append({'id':'composter','name':'堆肥箱','recipe':'BUILD-020','inputs':{'wood':2},'minutes':int(c[4]),'energy':int(c[5]),'kind':'composter','footprint':[1,1],'slots':0,'capacity':[0,0],'shared':False,'enabled':True,'reason':'','art':'res://expedition/art/home/composter-runtime-v1.png','source':'docs/生产配方总表.md；docs/家园建造参数.md','approval':c[7]})
    (DATA/'homestead_builds.json').write_text(json.dumps(builds,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
if __name__=='__main__':export()
