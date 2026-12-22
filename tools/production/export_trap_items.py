"""Export approved GEAR-021/022 and their 2026-10-27 handheld rules."""
import json,re
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2];D=ROOT/'art-tests/expedition/data'
def read(n):return json.loads((D/n).read_text(encoding='utf-8'))
def write(n,v):(D/n).write_text(json.dumps(v,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
def main():
 source=(ROOT/'docs/道具与装备表.md').read_text(encoding='utf-8').split('### 诱饵装置与地雷（',1)[1].split('### 燃烧瓶与灭火器（',1)[0]
 assert '用户整组批准' in source and '伤害80' in source and '10格' in source
 items=read('items.json')
 for k,name,size,description in [('lure','诱饵装置',[1,2],'投掷后将附近尚未直接发现你的丧尸引向装置。墙和关闭的门会阻挡作用，生效后不能回收。'),('mine','地雷',[2,2],'放置布防后由丧尸触发爆炸，也会伤及自己。未引爆可在近处回收。')]:
  items[k]={'name':name,'size':size,'stack':3,'tier':0,'icon':0,'description':description}
 write('items.json',items)
 quality=read('item_quality.json');quality['items'].update({'lure':1,'mine':1});write('item_quality.json',quality)
 recipes=[r for r in read('workbench_recipes.json') if r['id'] not in ['GEAR-021','GEAR-022']]
 names={v['name']:k for k,v in items.items()}
 for l in (ROOT/'docs/生产配方总表.md').read_text(encoding='utf-8').splitlines():
  if not l.startswith(('|GEAR-021 ','|GEAR-022 ')):continue
  c=[x.strip() for x in l.strip('|').split('|')];rid,name=c[0].split(' ',1)
  inputs={names[n.strip()]:int(q) for n,q in re.findall(r'([^、＋+0-9×]+)\s*×?\s*(\d+)',c[1])}
  recipes.append({'id':rid,'name':name,'inputs':inputs,'outputs':{names[name]:1},'minutes':int(c[4]),'energy':int(c[5]),'facility':'制造台','approval':c[7]})
 write('workbench_recipes.json',recipes)
 write('trap_items.json',{'lure':{'range_cells':6,'windup':.4,'flight':.3,'duration':12,'radius_cells':10},'mine':{'range_cells':1.5,'windup':.8,'arming':1,'trigger_cells':.75,'blast_cells':2,'damage':80,'recover':1}})
 art=ROOT/'art-tests/expedition/art/icons'
 (art/'lure.svg').write_text('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="32"><path d="M5 8L3 2M19 8L21 2" stroke="#b7b99b" stroke-width="2"/><rect x="4" y="8" width="16" height="22" rx="3" fill="#697d68" stroke="#c5c6a4" stroke-width="2"/><circle cx="12" cy="19" r="5" fill="#2f463f"/><path d="M8 17H16M8 20H16M9 23H15" stroke="#b0bf94"/></svg>',encoding='utf-8')
 (art/'mine.svg').write_text('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24"><ellipse cx="12" cy="16" rx="11" ry="7" fill="#34493e"/><path d="M2 14L5 7H19L22 14V18H2Z" fill="#89916d" stroke="#c4bc8b"/><rect x="9" y="4" width="6" height="5" rx="1" fill="#b1a779"/><circle cx="12" cy="13" r="3" fill="#394c3c"/><path d="M4 18H20" stroke="#354636" stroke-width="2"/></svg>',encoding='utf-8')
 print('Exported two approved trap items and original recipes')
if __name__=='__main__':main()
