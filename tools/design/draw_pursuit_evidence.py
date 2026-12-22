"""Review diagram from actual Godot pursuit test snapshots, not a proposed route."""
from pathlib import Path
import json
from PIL import Image,ImageDraw,ImageFont
ROOT=Path(__file__).resolve().parents[2]
runtime=json.loads((ROOT/'art-tests/expedition/data/school_demo.json').read_text(encoding='utf-8'))
case=json.loads((ROOT/'art-tests/evidence/pursuit-knowledge.json').read_text(encoding='utf-8'))[-1]
im=Image.new('RGB',(1800,980),'#16252d');d=ImageDraw.Draw(im)
def font(size):return ImageFont.truetype('C:/Windows/Fonts/msyh.ttc',size)
d.text((40,22),'疾行者有限线索追踪 / 实际测试状态',font=font(32),fill='#f0e8d1')
d.text((40,80),'玩家被看见上到二层；随后未被看见地上到三层。疾行者仍在二层搜索，不获得玩家三层坐标。',font=font(21),fill='#c1d1d6')
for panel,zone in enumerate([case['enemy_zone'],case['player_zone']]):
    ox=40+panel*880;oy=175;s=.52
    level=runtime['levels'][zone]
    d.text((ox,130),level['name']+('：疾行者继续搜索' if panel==0 else '：玩家实际位置'),font=font(25),fill='#f2d69a')
    def box(rect,c):d.rectangle((ox+rect[0]*s,oy+rect[1]*s,ox+(rect[0]+rect[2])*s,oy+(rect[1]+rect[3])*s),fill=c)
    box([0,0,*level['size']],'#40535e')
    for room in level['rooms']:box(room['rect'],'#63756c')
    for item in level['furniture']:box(item['rect'],'#999680')
    for wall in level['walls']:box(wall,'#c9cbbb')
    for door in level['doors']:box(door['rect'],'#6aaea7')
    def dot(p,r,c):
        x,y=ox+p[0]*s,oy+p[1]*s;d.ellipse((x-r,y-r,x+r,y+r),fill=c,outline='#14232b',width=2)
    if panel==0:
        for p in case['search_points']:dot(p,5,'#d4ab75')
        dot(case['last_known'],11,'#dc9bce');dot(case['enemy'],9,'#efa557')
        d.text((ox,750),'紫：最后确认的二层楼梯落点',font=font(22),fill='#dc9bce')
        d.text((ox,790),'橙：疾行者当前实际位置；小点：区域巡查点',font=font(20),fill='#efa557')
    else:
        dot(case['player'],11,'#74cfe2')
        d.text((ox,750),'蓝：玩家已到三层，疾行者没有目击这次换层',font=font(21),fill='#74cfe2')
        d.text((ox,790),'二层敌人不会向此坐标跨层攻击或瞬移',font=font(21),fill='#c7d6da')
d.text((40,873),'只有再次真实发现，或亲眼看见门/楼梯去向，才会更新线索。诱饵只暂时改变目标，不清除仇恨。',font=font(23),fill='#f1d79d')
d.text((40,927),'数据来自Godot专项测试；本图仅供开发核对，不增加游戏内地图标记或敌人透视。',font=font(20),fill='#b5c9d0')
im.save(ROOT/'art-tests/evidence/pursuit-knowledge.png')
print('Rendered actual two-floor knowledge snapshot.')
