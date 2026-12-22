"""Plot recorded physical traversal, not proposed paths or in-game navigation."""
from pathlib import Path
import hashlib
import json
import re
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
evidence = ROOT/'art-tests/evidence'
data = json.loads((evidence/'school-journeys.json').read_text(encoding='utf-8'))
assert data['failed'] == 0
layout_path = ROOT/'art-tests/expedition/data/school_demo.json'
layout = json.loads(layout_path.read_text(encoding='utf-8'))
font_path = 'C:/Windows/Fonts/msyh.ttc'
font = ImageFont.truetype(font_path, 21)
small = ImageFont.truetype(font_path, 17)
canvas = Image.new('RGB', (1480, 1190), '#e8e5d8')
draw = ImageDraw.Draw(canvas)
draw.text((20, 10), '学校连续路线验收 · 实际角色轨迹（审查图，不是游戏导航）', font=font, fill='#263329')
draw.text((20, 42), '敌人冻结并移除碰撞；正常移动速度、真实墙门碰撞、1.5秒门操作、搜索/背包暂停与撤离保留。', font=small, fill='#394b40')
campus = Image.open(evidence/'school-boundary-materials/after-overview.png').convert('RGB').resize((734, 504), Image.Resampling.LANCZOS)
colors = ['#42d9ed', '#f6b349', '#ed88b7']
labels = ['材料与医疗往返', '高层探索及双楼梯往返', '四处附属建筑往返']

def trace(trip, zone, origin, scale, color):
    chunks, points = [], []
    for floor, x, y in trip['trace']:
        if floor != zone:
            if len(points)>1: chunks.append(points)
            points=[]
        else: points.append((origin[0]+x*scale[0], origin[1]+y*scale[1]))
    if len(points)>1: chunks.append(points)
    for points in chunks:
        draw.line(points, fill='#203129', width=6)
        draw.line(points, fill=color, width=3)
        for x,y in [points[0], points[-1]]:draw.ellipse((x-3,y-3,x+3,y+3), fill=color)

for i, trip in enumerate(data['trips']):
    x, y = (i%2)*740, 82+(i//2)*550
    draw.text((x+12, y), f'{labels[i]} · 到达撤离中心 {trip["seconds_before_extract"]:.1f} 现场秒', font=small, fill='#263329')
    canvas.paste(campus, (x+3, y+27))
    trace(trip, 0, (x+3, y+27), (734/4608, 504/3168), colors[i])

# Detail panel uses the actual current JSON geometry and the upper journey's sampled 2F trace.
origin = (743, 659)
scale = (734/1536, 504/1056)
draw.text((752, 632), '二层局部路线 · 真实几何与采样轨迹', font=small, fill='#263329')
draw.rectangle((743,659,1476,1162), fill='#697568')
level = layout['levels'][2]
def box(rect):
    x,y,w,h=rect
    return (origin[0]+x*scale[0],origin[1]+y*scale[1],origin[0]+(x+w)*scale[0],origin[1]+(y+h)*scale[1])
for room in level['rooms']:draw.rectangle(box(room['rect']), fill='#a3aa95')
for wall in level['walls']:draw.rectangle(box(wall), fill='#303d35')
for furniture in level['furniture']:draw.rectangle(box(furniture['rect']), fill='#68745e')
for door in level['doors']:draw.rectangle(box(door['rect']), fill='#aa8652')
trace(data['trips'][1], 2, origin, scale, colors[1])
for container in level['containers']:
    x,y=container['position'];p=(origin[0]+x*scale[0],origin[1]+y*scale[1])
    draw.ellipse((p[0]-4,p[1]-4,p[0]+4,p[1]+4), fill='#edf3d4')
    draw.text((p[0]+6,p[1]-11), container['design_id'], font=small, fill='#1f2e24')
canvas.save(evidence/'school-journey-routes.png')

logs = ['route-audit-journeys.log']+[f'route-audit-final-{name}.log' for name in ['school_pursuit','school_integrated','school_ground_art']]
for log in logs:
    content=(evidence/log).read_text(errors='replace')
    assert not re.search(r'ERROR:|SCRIPT ERROR|Parse Error|FAIL:',content),log
regressions={'school_pursuit':51,'school_integrated':132,'school_ground_art':19}
for name,count in regressions.items():
    assert f'{count} checks; failed=0' in (evidence/f'route-audit-final-{name}.log').read_text(errors='replace')
summary={
    'journey_checks':data['checks'], 'post_fix_regressions':regressions,
    'post_fix_total':data['checks']+sum(regressions.values()),'failed':0,
    'prior_baseline':{'school_demo':119,'run_boundaries':17},
    'portal_directions':len(set(data['visited_portals'])),'containers_approached':len(data['visited_containers']),
    'trips':[{k:t[k] for k in ['label','seconds_before_extract','doors','searches','locked','pickup']} for t in data['trips']],
    'layout_sha256':hashlib.sha256(layout_path.read_bytes()).hexdigest(),
    'production_fix':'School-only click navigation resolves visible free endpoint cells and respects seven-pixel actor clearance; original geometry and gameplay rules unchanged.',
    'before_fix_failure_log':'route-audit-journeys-before-fix.log',
    'limits':['Enemy pressure isolated in journey fixture','Driver plans door choices; not a human exploration trial',
              'Static route success is not a stealth or balance guarantee','No loot pools, refresh boundaries or formal save implementation'],
}
(evidence/'school-journey-summary.json').write_text(json.dumps(summary,ensure_ascii=False,indent=2),encoding='utf-8')
print(json.dumps(summary,ensure_ascii=False))
