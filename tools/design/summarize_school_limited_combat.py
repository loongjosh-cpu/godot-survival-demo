"""Validate actual combat event provenance and plot successful sampled journeys."""
from pathlib import Path
import hashlib
import json
import re
from PIL import Image, ImageDraw, ImageFont

ROOT=Path(__file__).resolve().parents[2]
evidence=ROOT/'art-tests/evidence'
data=json.loads((evidence/'school-limited-combat.json').read_text(encoding='utf-8'))
assert len(data['cases'])==6 and data['invariant_failures']==0
log=(evidence/'limited-combat-measure.log').read_text(errors='replace')
assert '30 invariants; failed=0' in log
assert not re.search(r'ERROR:|SCRIPT ERROR|Parse Error|FAIL:',log)
layout_path=ROOT/'art-tests/expedition/data/school_demo.json'
layout=json.loads(layout_path.read_text(encoding='utf-8'))
layout_hash=hashlib.sha256(layout_path.read_bytes()).hexdigest()
previous=json.loads((evidence/'school-patrol-windows-summary.json').read_text(encoding='utf-8'))
assert layout_hash==previous['layout_sha256']
types=[p['kind'] for level in layout['levels'] for p in level['patrols']]
rows=[]
for case in data['cases']:
    hits=[e for e in case['events'] if e['kind']=='enemy_health_loss']
    killed={e['enemy'] for e in hits if e['health']<=0}
    assert len(killed)==case['killed']
    assert len(case['engaged'])<=3 and case['combat_seconds']<=30.02
    if case['policy']=='none':assert not hits and case['attacks']==0 and not killed
    else:
        damage=20 if case['policy']=='knife' else 30
        assert all(0<e['amount']<=damage and e['exposure']>0 and e['stamina']>=0 for e in hits)
        assert case['objective_opened'] and case['escaped'] and case['pickup']['quantity']==1
    rows.append({'route':case['route'],'weapon':case['policy'],'objective_opened':case['objective_opened'],
        'extracted':case['escaped'],'health':round(case['final_health'],2),'elapsed':round(case['elapsed'],2),
        'kills':case['killed'],'killed_types':[types[i] for i in sorted(killed)],'attacks':case['attacks'],
        'combat_seconds':round(case['combat_seconds'],2),'actual_enemy_damage_events':len(hits),
        'pickup':case['pickup'],'enemy_cross_zone_events':[e for e in case['events'] if e['kind']=='enemy_crossed_zone']})
summary={'samples':6,'invariant_checks':data['invariant_checks'],'invariant_failures':0,'rows':rows,
    'layout_sha256':layout_hash,'production_rules_modified':False,
    'controls':{'enemies':71,'containers':22,'seed':11092026,'physics_hz':60,
                'default_loadout':['knife','club'],'no_healing_or_gear_grants':True},
    'limits':['Input driver reissues normal move/attack commands after recovery with precise timing; not a human win-rate estimate.',
              'At most three deliberately selected enemies and 30 combat seconds are driver limits, not game rules.',
              'Real damage, stamina, hit exposure, interruption, patrol/doors, search and extraction remain active.',
              'Successful cases prove these scripted routes can close under the current configuration, not final difficulty or weapon balance.']}
(evidence/'school-limited-combat-summary.json').write_text(json.dumps(summary,ensure_ascii=False,indent=2),encoding='utf-8')

font_path='C:/Windows/Fonts/msyh.ttc'
font=ImageFont.truetype(font_path,22);small=ImageFont.truetype(font_path,17)
canvas=Image.new('RGB',(1480,626),'#e8e5d8');draw=ImageDraw.Draw(canvas)
draw.text((18,9),'有限战斗后搜取与撤离 · 真实角色轨迹（现有棍棒，未改巡逻或伤害）',font=font,fill='#263329')
for panel,(route,zone) in enumerate([('medical',1),('electronics',2)]):
    case=next(c for c in data['cases'] if c['route']==route and c['policy']=='club')
    ox=panel*740+3;oy=94;scale=734/1536
    level=layout['levels'][zone]
    def box(rect):
        x,y,w,h=rect;return (ox+x*scale,oy+y*scale,ox+(x+w)*scale,oy+(y+h)*scale)
    label='医疗路线 C06' if route=='medical' else '电子路线 C10'
    draw.text((ox+10,45),f'{label} · 击杀{case["killed"]}名，挥击{case["attacks"]}次',font=small,fill='#263329')
    draw.text((ox+10,70),f'已取原物资1件并撤离；返家生命 {case["final_health"]:.0f}',font=small,fill='#263329')
    draw.rectangle((ox,oy,ox+734,oy+1056*scale),fill='#697568')
    for room in level['rooms']:draw.rectangle(box(room['rect']),fill='#a3aa95')
    for wall in level['walls']:draw.rectangle(box(wall),fill='#303d35')
    for item in level['furniture']:draw.rectangle(box(item['rect']),fill='#68745e')
    for door in level['doors']:draw.rectangle(box(door['rect']),fill='#ab8853')
    chunks=[];points=[]
    for floor,x,y in case['trace']:
        if floor!=zone:
            if len(points)>1:chunks.append(points)
            points=[]
        else:points.append((ox+x*scale,oy+y*scale))
    if len(points)>1:chunks.append(points)
    for points in chunks:
        draw.line(points,fill='#25342c',width=6);draw.line(points,fill='#53d2e8',width=3)
    for event in case['events']:
        if event['kind']!='enemy_health_loss' or event['health']>0 or event['zone']!=zone:continue
        x,y=event['position'];cx=ox+x*scale;cy=oy+y*scale
        draw.line((cx-5,cy-5,cx+5,cy+5),fill='#b84230',width=3)
        draw.line((cx-5,cy+5,cx+5,cy-5),fill='#b84230',width=3)
    for container in level['containers']:
        if container['design_id']!=('C06' if zone==1 else 'C10'):continue
        x,y=container['position'];cx=ox+x*scale;cy=oy+y*scale
        draw.ellipse((cx-5,cy-5,cx+5,cy+5),fill='#f2cf6b')
        draw.text((cx-44,cy+8),container['design_id'],font=small,fill='#263329')
draw.text((18,605),'蓝线：实际移动；红叉：击杀事件发生时玩家位置；黄点：目标。这里只绘目标楼层，完整往返记录见JSON。',font=small,fill='#263329')
canvas.save(evidence/'school-limited-combat-routes.png')
for row in rows:print(json.dumps(row,ensure_ascii=False))
