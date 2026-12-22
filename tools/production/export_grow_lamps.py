"""Export two authorized attachments from sole recipe and energy owners."""
from pathlib import Path
import json,re
ROOT=Path(__file__).resolve().parents[2]
def main():
 text=(ROOT/'docs/生产配方总表.md').read_text(encoding='utf-8-sig')
 energy=(ROOT/'docs/能源系统设计.md').read_text(encoding='utf-8-sig')
 names={'玻璃':'glass','铜导线':'wire','塑料':'plastic'};result={}
 for kind,rid,label,watts,bonus in [('small','BUILD-069','小型生长灯',50,1),('strong','BUILD-023','强光生长灯',100,2)]:
  rows=[line.strip('|').split('|') for line in text.splitlines() if line.startswith('|'+rid+' ')]
  assert len(rows)==1
  c=rows[0];power_row=next(line for line in energy.splitlines() if line.startswith('| **'+label+'** |'))
  assert str(watts)+'W' in power_row and '+'+str(bonus) in power_row
  inputs={names[n]:int(q) for n,q in re.findall(r'([^、\s×]+)\s*×(\d+)',c[1])}
  assert len(inputs)>=2 and int(c[4])==20 and int(c[5])==3
  result[kind]=dict(recipe=rid,name=label,inputs=inputs,minutes=int(c[4]),energy=int(c[5]),watts=watts,light_bonus=bonus,art=f'res://expedition/art/home/grow-lamp-{kind}-runtime-v2.png',source='docs/生产配方总表.md;docs/能源系统设计.md',approval=c[7])
 out=ROOT/'art-tests/expedition/data'
 for file,value in [('grow_lamps.json',result),('grow_lamp.json',result['strong'])]:(out/file).write_text(json.dumps(value,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
 print('Exported two attached lamp recipes and energy values')
if __name__=='__main__':main()
