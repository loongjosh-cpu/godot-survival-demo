from pathlib import Path
import json
from PIL import Image, ImageDraw, ImageFont
ROOT=Path(__file__).resolve().parents[1]
DATA=json.loads((ROOT/'evidence/school-layout-v2.json').read_text(encoding='utf-8'))
FONT='C:/Windows/Fonts/msyh.ttc'
def font(n): return ImageFont.truetype(FONT,n)
S=.65; O=(40,102)
def pt(x,y): return (int(O[0]+x*S),int(O[1]+y*S))
def rect(box):
 x,y,w,h=box; return (*pt(x,y),*pt(x+w,y+h))
for floor in DATA:
 im=Image.new('RGB',(1080,880),'#17241f'); d=ImageDraw.Draw(im)
 d.text((40,22),f"教学楼 {floor['floor']}F · 布局试玩方案",font=font(28),fill='#eee8cc')
 d.text((40,65),'1536 × 1056 · 环形走廊 + 中部通路 + 东西双楼梯',font=font(17),fill='#aebeb0')
 d.rectangle(rect([0,0,1536,1056]),fill='#756f5d')
 for room in floor['rooms']: d.rectangle(rect(room['rect']),fill='#'+room['color'])
 for box,c in [([72,336,1392,96],'#56696a'),([72,720,1392,96],'#756e56'),([432,432,96,288],'#626c61'),([1008,432,96,288],'#626c61')]: d.rectangle(rect(box),fill=c)
 for wall in floor['walls']: d.rectangle(rect(wall),fill='#cad0b6')
 for f in floor['furniture']: d.rectangle(rect(f['rect']),fill='#9e8765' if f['kind']!='planter' else '#6b8b59',outline='#594e3e')
 for room in floor['rooms']:
  x,y,w,h=room['rect']; center=pt(x+w/2,y+30)
  d.text(center,room['name'],font=font(17),anchor='mm',fill='#fff4d3',stroke_width=1,stroke_fill='#24382e')
 for c in floor['containers']:
  x,y=pt(*c['position']); d.rectangle((x-5,y-5,x+5,y+5),fill='#dfb34c',outline='#1c2d22')
 for p in floor['enemies']:
  x,y=pt(*p); d.ellipse((x-4,y-4,x+4,y+4),fill='#cc6157',outline='#211d17')
 for p,label in [((144,384),'西楼梯'),((1392,768),'东楼梯')]:
  x,y=pt(*p); d.rounded_rectangle((x-21,y-13,x+21,y+13),radius=3,fill='#30525c',outline='#ece3bb',width=2)
  d.text((x,y+25),label,font=font(16),anchor='mm',fill='#eee8cc',stroke_width=1,stroke_fill='#24382e')
 if floor['floor']==1:
  x,y=pt(768,960); d.polygon([(x-12,y),(x+12,y),(x,y+14)],fill='#90c995'); d.text((x,y+24),'返回校园',font=font(16),anchor='mm',fill='#e6edd6')
 d.text(pt(750,382),'北走廊',font=font(17),anchor='mm',fill='#d5e8d8')
 d.text(pt(750,768),'南走廊',font=font(17),anchor='mm',fill='#e8d8ab')
 d.text((40,810),'黄色方块：搜索容器    红点：初始丧尸    蓝框：楼梯',font=font(18),fill='#e4dfbe')
 d.text((40,844),'教学楼路线与家具正在验证；贴图、资源量及敌人分布尚未冻结。',font=font(15),fill='#a9b7aa')
 im.save(ROOT/f"evidence/school-plan-{floor['floor']}f-v2.png")
