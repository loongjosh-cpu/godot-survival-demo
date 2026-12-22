"""Bird's-eye review generated only from the exact runtime JSON."""
from pathlib import Path
import json
from PIL import Image,ImageDraw,ImageFont
ROOT=Path(__file__).resolve().parents[2]
data=json.loads((ROOT/'art-tests/expedition/data/school_demo.json').read_text(encoding='utf-8'))
im=Image.new('RGB',(1920,1440),'#17262d');d=ImageDraw.Draw(im)
def font(n):return ImageFont.truetype('C:/Windows/Fonts/msyh.ttc',n)
d.text((36,20),'学校 · 已接入运行布局 / 九区域核对图',font=font(32),fill='#f1ead7')
d.text((36,70),'直接读取运行数据：校园＋教学楼四层＋食堂/体育馆/门卫室/维修屋。当前为功能白盒，正式环境美术尚未生产。',font=font(19),fill='#bacbd0')
for i,level in enumerate(data['levels']):
    ox=24+(i%3)*632;oy=124+(i//3)*420
    d.rounded_rectangle((ox,oy,ox+610,oy+398),radius=10,fill='#283b43',outline='#56727b',width=2)
    d.text((ox+16,oy+10),level['name'],font=font(23),fill='#eee8d5')
    s=min(574/level['size'][0],310/level['size'][1]);px=ox+18;py=oy+56
    def rect(r,color):d.rectangle((px+r[0]*s,py+r[1]*s,px+(r[0]+r[2])*s,py+(r[1]+r[3])*s),fill=color)
    d.rectangle((px,py,px+level['size'][0]*s,py+level['size'][1]*s),fill='#40594f' if i==0 else '#586a6e')
    for room in level['rooms']:rect(room['rect'],'#6c7d72')
    for item in level['furniture']:rect(item['rect'],'#96927c')
    for wall in level['walls']:rect(wall,'#d6d5c4')
    for door in level['doors']:rect(door['rect'],'#6ccbc2')
    for actor in level['patrols']:
        path=[(px+x*s,py+y*s) for x,y in actor['points']]
        d.line(path,fill={'normal':'#a87c76','swift':'#dbb964','brute':'#b398c6'}[actor['kind']],width=1)
    for marker in level['containers']:
        x,y=marker['position'];X=px+x*s;Y=py+y*s
        d.rectangle((X-3,Y-3,X+3,Y+3),fill='#e9c36c')
        d.text((X+4,Y-8),marker['design_id'],font=font(11),fill='#ffe7a0')
    d.text((ox+16,oy+371),f"巡逻 {len(level['patrols'])}   容器 {len(level['containers'])}",font=font(16),fill='#ccdadb')
d.text((36,1400),'青＝门洞；黄＝容器；细线＝巡逻路径，不是实时敌人位置。新增S01–S06为空，原C01–C16只迁移。',font=font(20),fill='#f0d39a')
im.save(ROOT/'art-tests/evidence/school-runtime-plan.png')
print('Rendered overview from runtime geometry.')
