"""Summarize measured live-patrol outcomes without treating scripted samples as win rates."""
from pathlib import Path
import hashlib
import json
import re
from PIL import Image, ImageDraw, ImageFont

ROOT=Path(__file__).resolve().parents[2]
evidence=ROOT/'art-tests/evidence'
direct=json.loads((evidence/'school-pressure-direct.json').read_text(encoding='utf-8'))
alternate=json.loads((evidence/'school-pressure-alternate-initial.json').read_text(encoding='utf-8'))
replacement=json.loads((evidence/'school-pressure-alternate-electronics-walk.json').read_text(encoding='utf-8'))
assert len(replacement['cases'])==1 and replacement['invariant_failures']==0
assert replacement['cases'][0]['route']=='electronics' and replacement['cases'][0]['mode']=='walk'
alternate['cases']=[replacement['cases'][0] if c['route']=='electronics' and c['mode']=='walk' else c for c in alternate['cases']]
alternate['case_replacement']={'case':'electronics/walk','source':'school-pressure-alternate-electronics-walk.json',
    'reason':'Measurement driver mistook terminal menu for loot menu; fixed phase/session guard, reran only affected sample.',
    'original_error_log':'pressure-measure-alternate-initial.log'}
(evidence/'school-pressure-alternate.json').write_text(json.dumps(alternate,ensure_ascii=False,indent=2),encoding='utf-8')
assert len(direct['cases'])==len(alternate['cases'])==6
assert direct['invariant_failures']==alternate['invariant_failures']==0
rows=[]
for policy,source in [('direct',direct),('alternate',alternate)]:
    for case in source['cases']:
        unexpected=[s for s in case['steps'] if not s['ok'] and not s['label'].startswith('walk to')]
        assert not unexpected,unexpected
        seen=[e for e in case['events'] if e['kind']=='detected']
        drops=[e for e in case['events'] if e['kind']=='health_loss' and e['amount']>=1]
        migrations=[e for e in case['events'] if e['kind']=='enemy_crossed_zone']
        rows.append({'policy':policy,'route':case['route'],'mode':case['mode'],
            'objective_opened':case['objective_opened'],'extracted':case['escaped'],
            'final_phase':case['final_phase'],'health':round(case['final_health'],2),
            'elapsed':round(case['elapsed'],2),'first_detected':seen[0] if seen else None,
            'distinct_detectors':len(seen),'significant_health_drop_frames':len(drops),
            'max_alerted':case['max_alerted'],'max_swift_memories':case['max_swift_memories'],
            'door_competition_seconds':round(case['door_competition_seconds'],2),
            'enemy_cross_zone_events':migrations})

original_log=(evidence/'pressure-measure-alternate-initial.log').read_text(errors='replace')
start=original_log.index('STEP OK: real departure electronics/walk')
end=original_log.index('STEP OK: real departure electronics/sneak',start)
valid_log=original_log[:start]+original_log[end:]+'\nCORRECTED ELECTRONICS/WALK RERUN:\n'+(evidence/'pressure-measure-alternate-electronics-walk.log').read_text(errors='replace')
(evidence/'pressure-measure-alternate-final.log').write_text('Combined evidence: five original samples and one corrected rerun. Original error retained separately.\n'+valid_log,encoding='utf-8')
for name in ['pressure-measure-direct.log','pressure-measure-alternate-final.log']:
    content=(evidence/name).read_text(errors='replace')
    assert not re.search(r'ERROR:|SCRIPT ERROR|Parse Error|FAIL:',content),name

font_path='C:/Windows/Fonts/msyh.ttc'
font=ImageFont.truetype(font_path,22)
small=ImageFont.truetype(font_path,18)
canvas=Image.new('RGB',(1480,625),'#e8e5d8')
draw=ImageDraw.Draw(canvas)
draw.text((16,8),'维修目标返程对照 · 实际角色轨迹（相同初始巡逻，不是胜率测试）',font=font,fill='#263329')
terrain=Image.open(evidence/'school-boundary-materials/after-overview.png').convert('RGB').resize((734,504),Image.Resampling.LANCZOS)
cases=[next(c for c in source['cases'] if c['route']=='repair' and c['mode']=='walk') for source in [direct,alternate]]
for i,(case,title,color) in enumerate(zip(cases,['主门→南撤离：取到物资，未撤出','侧门→西北撤离：取到物资，100生命撤出'],['#e8aa48','#46cbd8'])):
    x=i*740+3;origin=(x,82)
    draw.text((x+8,45),title,font=small,fill='#263329')
    canvas.paste(terrain,origin)
    chunks=[];points=[]
    for zone,px,py in case['trace']:
        if zone!=0:
            if len(points)>1:chunks.append(points)
            points=[]
        else:points.append((x+px*734/4608,82+py*504/3168))
    if len(points)>1:chunks.append(points)
    for points in chunks:
        draw.line(points,fill='#203129',width=6);draw.line(points,fill=color,width=3)
    for event in case['events']:
        if event['kind']!='detected' or event['zone']!=0:continue
        px,py=event['position'];cx=x+px*734/4608;cy=82+py*504/3168
        draw.ellipse((cx-5,cy-5,cx+5,cy+5),fill='#cf5147',outline='#fff1d4',width=1)
draw.text((16,596),'红点：检测采样时的玩家位置。线路来自真实移动；途中室内段省略。敌人、伤害、受击停顿与体力均正常运行。',font=small,fill='#263329')
canvas.save(evidence/'school-pressure-repair-comparison.png')

layout=ROOT/'art-tests/expedition/data/school_demo.json'
summary={'samples':12,'scope_invariant_checks':direct['invariant_checks']+alternate['invariant_checks'],
    'invariant_failures':0,'rows':rows,'layout_sha256':hashlib.sha256(layout.read_bytes()).hexdigest(),
    'controls':{'seed':11092026,'simulation_hz':60,'observation_hz':10,'enemies':71,
                'containers':22,'empty_new_containers':6,'production_rules_modified':False},
    'case_replacement':alternate['case_replacement'],
    'limits':['Predetermined routes, no combat or observation-based waiting; not a human test.',
              'Alternate policy changes entrance, stairs, extraction and outdoor retry policy together; cannot isolate a single causal factor.',
              '10Hz detector samples may miss brief sightings; health drop frames are not exact attack hit counts.',
              'Samples are deterministic cases, not win-rate or difficulty estimates.',
              'Continuous wound damage is preserved; small health-loss frames are omitted from significant-drop counts.']}
(evidence/'school-pressure-summary.json').write_text(json.dumps(summary,ensure_ascii=False,indent=2),encoding='utf-8')
for r in rows:
    print(r['policy'],r['route'],r['mode'],'opened',r['objective_opened'],'extracted',r['extracted'],'health',r['health'],'door',r['door_competition_seconds'],'cross',len(r['enemy_cross_zone_events']))
