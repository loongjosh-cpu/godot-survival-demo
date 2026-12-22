"""Export approved bone compost from the sole recipe master."""
from pathlib import Path
import json
ROOT=Path(__file__).resolve().parents[2]
def main():
 rows=[line.strip('|').split('|') for line in (ROOT/'docs/生产配方总表.md').read_text(encoding='utf-8-sig').splitlines() if line.startswith('|COMPOST-003 ')]
 assert len(rows)==1
 c=rows[0]
 assert c[:7]==['COMPOST-003 骨头堆肥','骨头2','肥料1','堆肥箱','2游戏日（后台）','2','无']
 path=ROOT/'art-tests/expedition/data/compost_recipes.json';recipes=json.loads(path.read_text(encoding='utf-8'))
 recipes=[r for r in recipes if r['id']!='COMPOST-003']
 recipes.append(dict(id='COMPOST-003',name='骨头堆肥',inputs={'bone':2},outputs={'fertilizer':1},minutes=2880,energy=2,source='docs/生产配方总表.md',approval=c[7]))
 path.write_text(json.dumps(recipes,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
 print('Exported COMPOST-003 from approved master')
if __name__=='__main__':main()
