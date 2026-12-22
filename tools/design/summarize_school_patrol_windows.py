"""Collect active-patrol timing probes and draw actual sampled indoor traces."""
from pathlib import Path
import hashlib
import json
import re
from PIL import Image, ImageDraw, ImageFont

ROOT=Path(__file__).resolve().parents[2]
evidence=ROOT/'art-tests/evidence'
sources=[json.loads((evidence/name).read_text(encoding='utf-8')) for name in ['school-patrol-windows.json','school-patrol-windows-inside.json']]
assert all(len(s['cases'])==8 and s['invariant_failures']==0 for s in sources)
rows=[]
for group,source in zip(['outside_wait','inside_wait_and_north_medical_route'],sources):
    for case in source['cases']:
        assert not [s for s in case['steps'] if not s['ok'] and not s['label'].startswith('walk to')],case['steps']
        observation=[e for e in case['events'] if e['kind'].startswith('observ')]
        interrupted=[e for e in observation if e['kind']=='observation_interrupted']
        confirmed_hits=all(any(e['kind']=='health_loss' and e['amount']>=1 and e.get('hit_stun',0)>0
            and abs(e['time']-stop['time'])<=.05 for e in case['events']) for stop in interrupted)
        assert confirmed_hits, 'Observation interruption needs separate wound-vs-hit interpretation'
        rows.append({'group':group,'route':case['route'],'wait_seconds':case['departure_delay'],
            'objective_opened':case['objective_opened'],'extracted':case['escaped'],
            'health':round(case['final_health'],2),'phase':case['final_phase'],'elapsed':round(case['elapsed'],2),
            'observation':observation,'observation_interrupts_confirmed_by_hit_stun':confirmed_hits if interrupted else None,
            'distinct_detectors':sum(e['kind']=='detected' for e in case['events']),
            'enemy_cross_zone_events':[e for e in case['events'] if e['kind']=='enemy_crossed_zone']})
for name in ['patrol-windows-measure.log','patrol-windows-inside.log']:
    text=(evidence/name).read_text(errors='replace')
    assert '24 invariants; failed=0' in text,name
    assert not re.search(r'ERROR:|SCRIPT ERROR|Parse Error|FAIL:',text),name
layout_path=ROOT/'art-tests/expedition/data/school_demo.json'
layout=json.loads(layout_path.read_text(encoding='utf-8'))
old=json.loads((evidence/'school-pressure-summary.json').read_text(encoding='utf-8'))
layout_hash=hashlib.sha256(layout_path.read_bytes()).hexdigest()
assert layout_hash==old['layout_sha256']
summary={'samples':16,'scope_invariant_checks':sum(s['invariant_checks'] for s in sources),'invariant_failures':0,
    'rows':rows,'layout_sha256':layout_hash,'production_rules_modified':False,
    'controls':{'enemies':71,'containers':22,'new_empty_markers':6,'seed':11092026,'simulation_hz':60},
    'waiting_rule':'Existing noncurrent-floor unalerted patrols are paused. Outside waiting changes outdoor phase, not the unentered indoor patrol phase; active-floor waiting genuinely advances its patrol.',
    'limits':['Predetermined input probes, no combat or evasive movement when a visible enemy approaches.',
              'Several medical cases are interrupted before reaching the observation door; they do not measure a complete doorway cycle.',
              'The observation rule uses only currently visible actors; an apparently clear segment is not a promise about unseen rooms.',
              'Departure timing/inside waiting and medical route differ together; not a single-variable causal study.',
              'No claim that failed samples prove no stealth route exists or that every objective should be obtainable without fighting.']}
(evidence/'school-patrol-windows-summary.json').write_text(json.dumps(summary,ensure_ascii=False,indent=2),encoding='utf-8')

font_path='C:/Windows/Fonts/msyh.ttc'
font=ImageFont.truetype(font_path,22)
small=ImageFont.truetype(font_path,17)
canvas=Image.new('RGB',(1480,626),'#e8e5d8')
draw=ImageDraw.Draw(canvas)
draw.text((18,9),'等待与绕行审查 · 真实运行几何、玩家轨迹与检测记录（不是游戏导航）',font=font,fill='#263329')
cases=sources[1]['cases']
chosen=[next(c for c in cases if c['route']=='medical' and c['departure_delay']==15)]
electronics=[c for c in cases if c['route']=='electronics']
chosen.append(max(electronics,key=lambda c:(c['objective_opened'] and c['escaped'],c['objective_opened'],len([p for p in c['trace'] if p[0]==2]))))
for panel,(case,zone) in enumerate(zip(chosen,[1,2])):
    ox=panel*740+3;oy=94;scale=734/1536
    level=layout['levels'][zone]
    def box(rect):
        x,y,w,h=rect
        return (ox+x*scale,oy+y*scale,ox+(x+w)*scale,oy+(y+h)*scale)
    label='医疗北侧绕行' if zone==1 else '电子西梯/西门观察'
    draw.text((ox+10,45),f'{label} · 楼层内等待{case["departure_delay"]}秒',font=small,fill='#263329')
    draw.text((ox+10,70),f'目标完成：{"是" if case["objective_opened"] else "否"}；撤离：{"是" if case["escaped"] else "否"}；最终生命 {case["final_health"]:.1f}',font=small,fill='#263329')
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
    seen=False
    for event in case['events']:
        if event['kind']!='detected' or event['zone']!=zone or seen:continue
        x,y=event['position'];cx=ox+x*scale;cy=oy+y*scale
        draw.ellipse((cx-6,cy-6,cx+6,cy+6),fill='#dc5e4a',outline='#f6eed1',width=2);seen=True
    for container in level['containers']:
        if container['design_id']!=('C06' if zone==1 else 'C10'):continue
        x,y=container['position'];cx=ox+x*scale;cy=oy+y*scale
        draw.ellipse((cx-5,cy-5,cx+5,cy+5),fill='#f2cf6b')
        draw.text((cx-44,cy+8),container['design_id'],font=small,fill='#263329')
draw.text((18,605),'蓝线：实际玩家移动；红圈：本层首次检测采样时玩家位置；黄点：目标容器。未加入新的地图提示或规则。',font=small,fill='#263329')
canvas.save(evidence/'school-patrol-window-routes.png')
for row in rows:
    print(row['group'],row['route'],row['wait_seconds'],'opened',row['objective_opened'],'extracted',row['extracted'],'health',row['health'],[e['kind'] for e in row['observation']])
