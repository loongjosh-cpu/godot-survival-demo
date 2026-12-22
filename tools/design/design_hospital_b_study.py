"""Hospital B: parti, massing and experiential-route study, not runtime geometry.

The rejected A layout remains unchanged for comparison. Counts and room-level
doors/patrols are deliberately not inherited before the spatial concept is reviewed.
"""
from pathlib import Path
import json,hashlib
from PIL import Image,ImageDraw,ImageFont

ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'docs/地图/医院Demo';OUT.mkdir(parents=True,exist_ok=True)
INPUTS=list((ROOT/'art-tests/expedition/data').glob('*.json'))+[ROOT/'art-tests/expedition/school_demo_run.gd',ROOT/'art-tests/combat/zombie.gd']
BEFORE={str(p.relative_to(ROOT)):hashlib.sha256(p.read_bytes()).hexdigest() for p in INPUTS}
FONT='C:/Windows/Fonts/msyh.ttc'
PAPER='#f0eee7';INK='#243e3b';MUTED='#63736d'
COL={'old':'#b79279','new':'#91abb4','ward':'#a7b5a1','link':'#d6b967','service':'#b0a49a','garden':'#b6c9a8'}
def font(n):return ImageFont.truetype(FONT,n)
def label(d,p,t,n=20,fill=INK,anchor=None):d.text(p,t,font=font(n),fill=fill,anchor=anchor)
def rectpoly(x,y,w,h):return [(x,y),(x+w,y),(x+w,y+h),(x,y+h)]
def polygon_area(points):return abs(sum(a[0]*b[1]-b[0]*a[1] for a,b in zip(points,points[1:]+points[:1])))/2
def bbox(points):return [min(p[0] for p in points),min(p[1] for p in points),max(p[0] for p in points),max(p[1] for p in points)]
MASSES=[
 dict(id='old',name='旧砖门诊楼',floors=[1,2],kind='old',polygon=[(20,38),(46,38),(46,64),(68,64),(68,82),(20,82)],label=[40,74]),
 dict(id='porch',name='前厅 / 红雨棚',floors=[1],kind='old',polygon=rectpoly(42,82,16,8),label=[50,86]),
 dict(id='diagnostic',name='检验短翼',floors=[1],kind='new',polygon=rectpoly(46,22,20,12),label=[56,28]),
 dict(id='northlink',name='检查连接廊',floors=[1,2],kind='link',polygon=rectpoly(40,34,36,8),label=[56,38]),
 dict(id='ward',name='住院 / 手术新楼',floors=[1,2,3],kind='ward',polygon=[(66,8),(118,8),(118,40),(98,40),(98,26),(66,26)],label=[94,17]),
 dict(id='stairC',name='后勤梯C',floors=[1,2,3],kind='ward',polygon=rectpoly(68,24,12,14),label=[74,30]),
 dict(id='er',name='急诊低翼',floors=[1],kind='new',polygon=rectpoly(76,40,42,28),label=[98,54]),
 dict(id='erporch',name='救护雨棚',floors=[1],kind='new',polygon=rectpoly(118,44,10,16),label=[123,52]),
 dict(id='street1',name='医疗街',floors=[1],kind='link',polygon=rectpoly(42,60,18,8),label=[51,64]),
 dict(id='street2',name='医疗街',floors=[1],kind='link',polygon=rectpoly(54,54,8,12),label=[58,60]),
 dict(id='street3',name='医疗街',floors=[1],kind='link',polygon=rectpoly(58,50,20,8),label=[68,54]),
 dict(id='service',name='旧后勤房',floors=[1],kind='service',polygon=rectpoly(4,14,16,28),label=[12,28])]
NODES={
'E0':dict(p=[55,103],name='南街抵达 / 撤离',purpose='先辨认门诊入口，再决定深入方向'),
'F':dict(p=[50,85],name='凹角门诊前厅',purpose='低压观察：旧砖、红雨棚、折角挂号台'),
'W':dict(p=[33,57],name='旧诊廊与普通药窗',purpose='小尺度诊间与视线转折，普通医疗目标'),
'M':dict(p=[58,63],name='折线医疗街',purpose='连接新旧楼，经过转角重新判断巡逻'),
'G':dict(p=[61,46],name='偏置银杏院',purpose='回看旧门、观察急诊侧门，提供外部绕行'),
'R':dict(p=[95,57],name='急诊大开间',purpose='压力峰候选：岛式分诊台与侧向退路'),
'B':dict(p=[124,70],name='救护车回转场',purpose='大空间但不预设安全，能换室外撤离方向'),
'D':dict(p=[55,28],name='检验短翼',purpose='与主公共路不同的可选支线'),
'T':dict(p=[90,19],name='病区首层 / 后两层入口',purpose='普通楼梯连接住院与高阶医疗'),
'S':dict(p=[12,28],name='后勤院与旧后勤房',purpose='维护身份与可选后路'),
'E1':dict(p=[12,6],name='北后勤撤离',purpose='第二撤离方向，不要求先穿急诊')}
ROUTES=[dict(id='inside',name='内线：公共医疗街',color='#a94f3b',nodes=['E0','F','W','M','R','B']),
        dict(id='court',name='外线：银杏院换路',color='#52785c',nodes=['W','G','R']),
        dict(id='back',name='支线：检验与后勤',color='#4e6d94',nodes=['W','D','T','R']),
        dict(id='service',name='后路：后勤北门',color='#766789',nodes=['W','S','E1'])]
# Authored route centerlines are conceptual. They are not AI navigation or wall/LOS proof.
LINES={
'inside':[[55,103],[55,95],[50,90],[50,77],[33,68],[33,57],[33,64],[50,64],[58,64],[58,54],[80,54],[95,57],[117,60],[124,70]],
'court':[[44,46],[52,46],[61,46],[72,46],[80,46],[95,57]],
'back':[[33,57],[33,43],[44,38],[56,38],[56,28],[56,38],[74,38],[74,22],[90,19],[108,26],[108,44],[95,57]],
'service':[[33,57],[33,42],[20,40],[12,40],[12,28],[12,6]]}
EDGES=[('E0','F'),('F','W'),('W','M'),('M','R'),('R','B'),('B','E0'),('W','G'),('G','R'),('W','D'),('D','T'),('T','R'),('W','S'),('S','E1'),('D','S')]

def draw_mass(d,m,cv,outline=True):
    pts=[cv(p) for p in m['polygon']]
    d.polygon(pts,fill=COL[m['kind']])
    if outline:d.line(pts+[pts[0]],fill=INK,width=3)
def dashed(d,points,color,width=3):
    import math
    for a,b in zip(points,points[1:]):
        length=math.dist(a,b)
        for t in range(0,int(length),12):
            aa=t/max(1,length);bb=min(t+6,length)/max(1,length)
            d.line([(a[0]+(b[0]-a[0])*aa,a[1]+(b[1]-a[1])*aa),(a[0]+(b[0]-a[0])*bb,a[1]+(b[1]-a[1])*bb)],fill=color,width=width)

def render_massing():
    im=Image.new('RGB',(1620,665),PAPER);d=ImageDraw.Draw(im)
    label(d,(28,18),'先比较结构意图，再细分房间',31)
    label(d,(28,63),'B版体量研究：三种都能做医院，差别在于玩家怎样理解和使用它。',20)
    options=[('01 分期扩建 · 推荐','旧门诊＋新急诊＋后加病区；以连接关系形成个性'),
             ('02 梳状病房','功能清楚，但相似指状翼容易再次重复'),
             ('03 双院落拼接','环路丰富，但院区面积与记忆负担更大')]
    for n,(title,sub) in enumerate(options):
        ox=28+n*538;oy=126;cv=lambda p:(ox+p[0]*3.35,oy+p[1]*3.35)
        if n==0:
            for m in MASSES:draw_mass(d,m,cv)
        elif n==1:
            for p in [rectpoly(12,44,116,18),rectpoly(28,12,16,32),rectpoly(60,6,16,38),rectpoly(94,16,16,28),rectpoly(12,62,28,24),rectpoly(96,62,32,18)]:
                d.polygon([cv(v) for v in p],fill=COL['new']);d.line([cv(v) for v in p+[p[0]]],fill=INK,width=3)
        else:
            for p in [[(12,24),(52,24),(52,38),(28,38),(28,68),(58,68),(58,84),(12,84)],
                      [(74,8),(128,8),(128,74),(112,74),(112,24),(90,24),(90,68),(74,68)],rectpoly(52,44,24,10)]:
                d.polygon([cv(v) for v in p],fill=COL['ward']);d.line([cv(v) for v in p+[p[0]]],fill=INK,width=3)
        label(d,(ox,505),title,25)
        # Explicit line break for legible side-by-side summaries.
        split=sub.find('；')
        if split<0:split=min(len(sub),20)
        label(d,(ox,550),sub[:split],18);label(d,(ox,582),sub[split+1:] if '；' in sub else sub[split:],18)
    label(d,(28,628),'形状差异来自功能、尺度和连接；这张图不代表门洞、碰撞、容器或敌人布点已验收。',18)
    im.save(OUT/'hospital-massing-options-B.png')

def render_plan():
    scale=10;pad=70;top=114;im=Image.new('RGB',(1580,1495),PAPER);d=ImageDraw.Draw(im)
    cv=lambda p:(pad+p[0]*scale,top+p[1]*scale)
    label(d,(pad,20),'医院B：旧门诊楼逐步扩建出的院区',33)
    label(d,(pad,68),'1F体量与体验路线草案｜彩线为路线研究，不是巡逻线或游戏导航',21)
    d.polygon([cv(p) for p in [(1,1),(138,1),(140,82),(124,108),(44,110),(3,93)]],fill='#dce1d3',outline=INK,width=3)
    # Arrival street bends with the forecourt; no rectangular road around the whole site.
    d.line([cv(p) for p in [(8,103),(54,103),(80,99),(121,89),(132,73),(132,44)]],fill='#aaa99d',width=70)
    d.line([cv(p) for p in [(54,103),(50,90)]],fill='#c8bda7',width=80)
    d.polygon([cv(p) for p in [(80,74),(118,74),(129,64),(134,77),(121,94),(76,94)]],fill='#b7b5a7')
    for m in MASSES:draw_mass(d,m,cv)
    # Unify overlapping sections of one low connection instead of outlining every module.
    for id in ['street1','street2','street3']:
        draw_mass(d,next(m for m in MASSES if m['id']==id),cv,False)
    garden=[(48,42),(76,42),(76,50),(54,50),(54,60),(48,60)]
    d.polygon([cv(p) for p in garden],fill=COL['garden'])
    d.ellipse([*cv((58,43)),*cv((63,48))],fill='#75916d',outline=INK,width=2)
    # Plan cues show different scales without subdividing the full building into a grid.
    for x,y,w,h in [(23,45,7,9),(36,45,7,9),(23,55,7,8),(36,55,7,8)]:
        d.rectangle([*cv((x,y)),*cv((x+w,y+h))],outline='#765e50',width=2)
    d.rectangle([*cv((32,72)),*cv((40,75))],fill='#7b5d48')
    d.rounded_rectangle([*cv((88,49)),*cv((102,55))],radius=19,fill='#5e8089',outline=INK,width=2)
    for x,y in [(81,10),(93,10),(105,10)]:d.rectangle([*cv((x,y)),*cv((x+9,y+10))],outline='#647b61',width=2)
    for x,y in [(114,78),(120,82),(126,68)]:d.rounded_rectangle([*cv((x,y)),*cv((x+5,y+2.5))],radius=4,fill='#778a8c',outline=INK,width=2)
    for route in ROUTES:dashed(d,[cv(p) for p in LINES[route['id']]],route['color'])
    # Numbered observation/choice points have distinct local cues, not just room names.
    selected={'F':'1','W':'2','M':'3','G':'4','R':'5','B':'6'}
    for id,n in selected.items():
        x,y=cv(NODES[id]['p']);d.ellipse((x-16,y-16,x+16,y+16),fill='#fbf8ef',outline=INK,width=2);label(d,(x,y),n,18,anchor='mm')
    for p,t,n in [((39,68),'旧砖门诊 · L形',24),((94,14),'住院 / 手术新楼',24),((56,26),'检验短翼',19),
                  ((91,63),'急诊大开间',24),((61,41),'偏置银杏院',18),((53,36),'检查连接廊',17),
                  ((11,20),'旧后勤房',18),((118,93),'救护车回转场',19),((34,91),'红雨棚前厅',19),
                  ((70,58),'折线医疗街',17),((11,8),'北门撤离',18),((61,108),'南街抵达 / 撤离',18)]:label(d,cv(p),t,n)
    for p,t in [((26,40),'A梯 1–2F'),((68,31),'C梯 1–3F'),((102,31),'B梯 1–3F')]:label(d,cv(p),t,16)
    y=1270
    for route in ROUTES:
        x=pad+(0 if route['id'] in ['inside','back'] else 760)
        yy=y+(0 if route['id'] in ['inside','court'] else 37)
        d.line((x,yy+10,x+40,yy+10),fill=route['color'],width=4);label(d,(x+50,yy),route['name'],20)
    label(d,(pad,1378),'不再复制三层环廊：2F为旧楼局部＋连廊＋病区；3F只保留住院/手术新楼。',21)
    label(d,(pad,1420),'本稿暂不继承A版88敌人/28点；先验证空间身份与体验，再定门、容器和巡逻。',19)
    im.save(OUT/'hospital-firstfloor-concept-B.png')

def render_levels():
    im=Image.new('RGB',(1530,625),PAPER);d=ImageDraw.Draw(im)
    label(d,(24,18),'层间差异：保留真实竖向联系，改变各层用途与覆盖范围',29)
    notes={1:'公共医疗街＋门诊与急诊',2:'旧楼局部＋检查廊上方连接＋住院',3:'仅新楼上层：住院 / 手术 / 医疗储备'}
    for i,z in enumerate([1,2,3]):
        ox=24+i*505;cv=lambda p:(ox+p[0]*3.5,110+p[1]*3.5)
        for m in MASSES:
            if z in m['floors']:draw_mass(d,m,cv)
            elif z>1:
                # Dashed lower-floor projection is a design reference, not a walkable roof.
                pts=[cv(p) for p in m['polygon']];dashed(d,pts+[pts[0]],'#c9ccc2',1)
        label(d,(ox,455),str(z)+'F',26);label(d,(ox,500),notes[z][:23],18)
        if len(notes[z])>23:label(d,(ox,532),notes[z][23:],18)
    label(d,(24,583),'灰色虚线是下层投影；A梯只到2F，B/C两梯贯通3层，避免上层只有一条退路。',19)
    im.save(OUT/'hospital-level-massing-B.png')

checks=[]
for m in MASSES:
    checks.append(dict(ok=polygon_area(m['polygon'])>0,label=m['id']+' nonzero functional mass'))
    checks.append(dict(ok=all(0<=x<=144 and 0<=y<=112 for x,y in m['polygon']),label=m['id']+' inside study canvas'))
adj={n:set() for n in NODES}
for a,b in EDGES:adj[a].add(b);adj[b].add(a)
seen={'E0'};queue=['E0']
for n in queue:
    for b in adj[n]-seen:seen.add(b);queue.append(b)
checks.append(dict(ok=len(seen)==len(NODES),label='concept graph connected to initial arrival'))
for removed in ['M','G']:
    reached={'W'};queue=['W']
    for n in queue:
        for b in adj[n]-reached-{removed}:reached.add(b);queue.append(b)
    checks.append(dict(ok='R' in reached,label='alternate clinic-to-ER route without '+removed))
assert all(c['ok'] for c in checks)
render_massing();render_plan();render_levels()
assert all(hashlib.sha256((ROOT/name).read_bytes()).hexdigest()==digest for name,digest in BEFORE.items())
report=dict(status='B_parti_massing_study_unapproved',date='2026-11-16',canvas_tiles=[144,112],tile_pixels=24,masses=MASSES,nodes=NODES,edges=EDGES,routes=ROUTES,centerlines=LINES,
            checks=checks,runtime_hashes_unchanged=BEFORE,enemy_count=None,container_count=None,
            limits=['Concept graph and positive footprint checks only. No room ownership, net-width, collision, doors, patrol, LOS or engine validation claimed.',
                    'Concept route drawing crosses functional masses; exact room partitions must be designed around the intended circulation.',
                    'A88/A28 are rejected as defaults; old pool tables remain references, not approved hospital supply.'])
(OUT/'hospital-parti-B.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print(json.dumps({'concept_checks':len(checks),'failed':0,'runtime_unchanged':True,'output':str(OUT)},ensure_ascii=False))
