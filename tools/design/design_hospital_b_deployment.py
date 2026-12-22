"""Hospital B proposed resources/patrols/extraction; never imported by game."""
from pathlib import Path
from collections import deque,Counter,defaultdict
from itertools import combinations
from functools import lru_cache
import json,math,hashlib
from PIL import Image,ImageDraw,ImageFont

ROOT=Path(__file__).resolve().parents[2];OUT=ROOT/'docs/地图/医院Demo';PROJ=ROOT/'tools/design/hospital_b_whitebox'
MASTER=json.loads((OUT/'hospital-levels-B.json').read_text(encoding='utf-8'))
FLOORS={int(k):v for k,v in MASTER['floors'].items()}
APPROVED=json.loads((ROOT/'art-tests/expedition/data/school_loot_rules.json').read_text(encoding='utf-8'))
CANDIDATE=json.loads((ROOT/'art-tests/evidence/container-loot-v4-proposal.json').read_text(encoding='utf-8'))
ITEMS=json.loads((ROOT/'art-tests/expedition/data/items.json').read_text(encoding='utf-8'))
RUNTIME=list((ROOT/'art-tests').rglob('*.gd'))+list((ROOT/'art-tests').rglob('*.json'))+list((ROOT/'art-tests').rglob('*.tscn'))+[ROOT/'art-tests/project.godot']
HASH={str(p):hashlib.sha256(p.read_bytes()).hexdigest() for p in RUNTIME}
T=24;CHECKS=[];BOXES=[]
def check(n,ok):CHECKS.append(dict(name=n,passed=bool(ok)));assert ok,n
def px(p):return [v*T for v in p]
def add(fl,name,entity,pool,grade,fixture=None,rect=None,lock=None):
    if fixture:
        f=next(f for f in FLOORS[fl]['furniture'] if f['name']==fixture);r=f['rect']
    else:
        x,y,x1,y1=rect;r=[x*T,y*T,(x1-x)*T,(y1-y)*T]
        FLOORS[fl]['furniture'].append(dict(name=name,rect=r))
        FLOORS[fl]['obstacles'].append(r)
    BOXES.append(dict(id=f'H{len(BOXES)+1:02}',floor=fl,name=name,entity=entity,pool=pool,grade=grade,rect=r,fixture=fixture,lock=lock))
for row in [
 (1,'药窗药柜','locker','first_aid','普通','药架',None,None),
 (1,'药窗备用医药箱','medkit','first_aid','高值','药窗柜',None,None),
 (1,'诊室墙柜','locker','first_aid','普通',None,[34,41,36,42],None),
 (1,'布草储物柜','locker','clothing','普通','布草架',None,None),
 (1,'挂号抽屉','drawer','office','普通','档案桌',None,None),
 (1,'挂号电脑主机','pc','computer','普通',None,[34,70,35,71],None),
 (1,'普通处置医药箱','medkit','first_aid','高值',None,[65,75,67,76],None),
 (1,'检验器材柜','locker','laboratory','高值','检验台',None,None),
 (1,'影像设备主机','pc','computer','高值','影像操作台',None,None),
 (1,'急诊分诊柜','locker','first_aid','高值','分诊岛',None,None),
 (1,'急诊床边医药箱','medkit','first_aid','普通',None,[112,54,114,55],None),
 (1,'急诊处置医疗柜','locker','medical','高值',None,[115,34,117,38],None),
 (1,'护理工作站药柜','locker','medical','普通','护理岛台',None,None),
 (1,'护理准备柜','locker','first_aid','普通','护理备品柜',None,None),
 (1,'留观室旅行袋','bag','travel','普通',None,[79,14,81,15],None),
 (1,'维修工具箱','toolbox','tools','高值','维修台',None,None),
 (1,'维修周转箱','crate','materials','普通',None,[8,37,10,39],None),
 (1,'后勤布草柜','locker','clothing','普通','布草库架',None,None),
 (1,'后勤干粮橱柜','cupboard','dry_food','普通',None,[16,26,18,28],None),
 (1,'救护车侧医药箱','medkit','first_aid','高值',None,[120,58,122,59],None),
 (1,'设备维护工具箱','toolbox','tools','普通',None,[92,34,94,35],None),
 (1,'前厅遗留旅行袋','bag','travel','普通',None,[49,77,51,78],None),
 (2,'职工办公抽屉','drawer','office','普通','办公桌',None,None),
 (2,'职工电脑主机','pc','computer','普通',None,[34,48,35,49],None),
 (2,'上锁病历柜','locker','office','高值','档案柜A',None,'crowbar'),
 (2,'休息室干粮橱柜','cupboard','dry_food','普通',None,[33,61,35,62],None),
 (2,'201病房旅行袋','bag','travel','普通',None,[78,17,80,18],None),
 (2,'202病房旅行袋','bag','travel','普通',None,[93,17,95,18],None),
 (2,'单人病房旅行袋','bag','travel','高值',None,[113,15,115,16],None),
 (2,'值班室医疗柜','locker','medical','高值','值班柜',None,None),
 (2,'会议室抽屉','drawer','office','普通',None,[53,77,55,79],None),
 (3,'手术室医药箱','medkit','medical','高值',None,[73,17,75,18],None),
 (3,'术前准备柜','locker','medical','高值','准备柜',None,None),
 (3,'上锁医疗储备柜','locker','medical','重点','医疗储备柜',None,'crowbar'),
 (3,'医疗储备包装箱','crate','medical','高值',None,[110,15,113,17],None),
 (3,'消毒备品柜','locker','medical','普通','消毒备品柜',None,None),
 (3,'消毒备品台急救箱','medkit','first_aid','高值','消毒备品台',None,None),
 (3,'手术器械柜','locker','laboratory','高值','手术器械柜',None,None)]:add(*row)

ENTITY=dict(APPROVED['entities'])
ENTITY.update(pc=dict(capacity=[4,3],seconds=4),medkit=dict(capacity=[6,4],seconds=4),bag=dict(capacity=[6,4],seconds=3),cupboard=dict(capacity=[6,4],seconds=4))
ENTITY_NAMES=dict(drawer='抽屉柜',locker='储物柜',crate='包装箱',toolbox='工具箱',pc='电脑主机',medkit='医药箱',bag='旅行袋/行李箱',cupboard='橱柜')
ALLOWED={name:set(allowed) for name,w,h,sec,allowed in CANDIDATE['entities']}
POOLS={pid:APPROVED['pools'].get(pid,CANDIDATE['pools'][pid]) for pid in {b['pool'] for b in BOXES}}

NAV={}
for fl,d in FLOORS.items():
    cells={(x,y):rid for x,y,rid in d['cells']};blocked=set()
    for x,y,w,h in d['obstacles']:
        for nx in range(math.floor((x-8)/12),math.ceil((x+w+8)/12)+1):
            for ny in range(math.floor((y-8)/12),math.ceil((y+h+8)/12)+1):
                cx=max(x,min(nx*12,x+w));cy=max(y,min(ny*12,y+h))
                if (nx*12-cx)**2+(ny*12-cy)**2<7.5**2:blocked.add((nx,ny))
    NAV[fl]=(cells,blocked)
def node(p):return tuple(round(v/12) for v in p)
def free(fl,n,allowed=None):
    rid=NAV[fl][0].get((n[0]//2,n[1]//2))
    return rid is not None and n not in NAV[fl][1] and (allowed is None or rid in allowed)
def snap(fl,p,allowed=None):
    n=node(px(p));opts=[(n[0]+x,n[1]+y) for x in range(-4,5) for y in range(-4,5) if free(fl,(n[0]+x,n[1]+y),allowed)]
    assert opts,(fl,p,allowed)
    z=min(opts,key=lambda z:(math.dist(z,n),z));check(f'snap:{fl}:{p}',math.dist(z,n)<=4)
    return [z[0]*12,z[1]*12]
@lru_cache(None)
def flood(fl,a,allowed=None):
    q=deque([a]);prev={a:None}
    while q:
        n=q.popleft()
        for dx,dy in [(1,0),(-1,0),(0,1),(0,-1)]:
            z=n[0]+dx,n[1]+dy
            if z not in prev and free(fl,z,allowed):prev[z]=n;q.append(z)
    return prev
def path(fl,a,b,allowed=None):
    prev=flood(fl,node(a),tuple(sorted(allowed)) if allowed else None);n=node(b);assert n in prev,(fl,a,b,allowed)
    pts=[]
    while n is not None:pts.append([n[0]*12,n[1]*12]);n=prev[n]
    return pts[::-1]
for fl,d in FLOORS.items():
    rr=flood(fl,node(d['points']['old']))
    check(f'F{fl}:new_containers_leave_all_floor_connected',all((x,y) in rr for cx,cy in NAV[fl][0] for x,y in [(cx*2+dx,cy*2+dy) for dx in [0,1] for dy in [0,1]] if free(fl,(x,y))))
for b in BOXES:
    fl=b['floor'];x,y,w,h=b['rect'];rr=flood(fl,node(FLOORS[fl]['points']['old']))
    candidates=[]
    for nx in range(int(x//12)-5,int((x+w)//12)+6):
        for ny in range(int(y//12)-5,int((y+h)//12)+6):
            p=(nx*12,ny*12);dist=math.hypot(p[0]-max(x,min(p[0],x+w)),p[1]-max(y,min(p[1],y+h)))
            if (nx,ny) in rr and 18<=dist<=48:candidates.append((p,dist))
    check(b['id']+':approach_exists',bool(candidates))
    # Prefer a nearby front edge; exact approach is data, not a teleport.
    b['approach']=list(min(candidates,key=lambda z:(abs(z[1]-24),math.dist(z[0],(x+w/2,y+h/2)),z[0]))[0])
    b.update(capacity=ENTITY[b['entity']]['capacity'],search_seconds=6 if b['lock'] else ENTITY[b['entity']]['seconds'],base_energy=2 if b['lock'] else 0)
    check(b['id']+':legal_entity_pool',b['pool'] in ALLOWED[ENTITY_NAMES[b['entity']]])
    check(b['id']+':footprint_on_floor',all((xx,yy) in NAV[fl][0] for xx in range(int(x//T),int((x+w)//T)) for yy in range(int(y//T),int((y+h)//T))))

OUTSIDE=('outside','road','porch','garden','equipment')
GROUPS=[]
def group(fl,name,types,waypoints,allowed=None):
    goals=[snap(fl,p,allowed) for p in waypoints];full=[];stops=[]
    for a,b in zip(goals,goals[1:]+goals[:1]):
        pp=path(fl,a,b,allowed);full+=pp if not full else pp[1:];stops.append(len(full)-1)
    length=sum(math.dist(a,b) for a,b in zip(full,full[1:]));check(name+':long_route',length>=600)
    GROUPS.append(dict(id=f'P{len(GROUPS)+1:02}',floor=fl,name=name,types=types,goals=goals,path=full,stops=stops,length_pixels=round(length),stop_seconds=1.0))
for args in [
 (1,'南街前庭', ['normal']*4,[(36,95),(58,95),(62,105),(34,105)],OUTSIDE),
 (1,'救护车回转场',['normal']*3+['swift'],[(120,84),(138,84),(138,48),(125,44),(120,64)],OUTSIDE),
 (1,'西侧后勤院',['normal']*3+['brute'],[(24,44),(24,28),(4,8),(28,8),(38,24),(32,32)],OUTSIDE),
 (1,'北侧外围',['normal']*4,[(56,6),(124,6),(128,32),(122,40),(122,20)],OUTSIDE),
 (1,'银杏庭院',['normal']*3+['swift'],[(48,48),(70,48),(72,42),(50,42),(50,58)],OUTSIDE),
 (1,'旧楼诊廊',['normal']*4,[(41,57),(39.5,64),(50,71),(41,47),(35,46)],None),
 (1,'医疗街往返',['normal']*3+['swift'],[(50,72),(58,62),(68,54),(82,55),(90,61),(82,60),(68,54),(58,62)],None),
 (1,'急诊开间',['normal']*3+['swift','brute'],[(80,46),(87,49),(100,50),(108,58),(92,60),(82,60)],('er',)),
 (1,'检查廊与新楼',['normal']*4+['brute'],[(44,37),(63,37),(72,35),(72,23),(90,23),(103,36),(110,35),(103,23)],None),
 (1,'留观与护理',['normal']*3+['swift'],[(70,15),(90,15),(104,14),(100,23),(73,23)],None),
 (2,'旧楼档案回巡',['normal']*4,[(41,44),(41,57),(39.5,64),(50,71),(41,57),(32,55)],None),
 (2,'连接廊长回巡',['normal']*3+['swift'],[(41,44),(44,37),(63,37),(72,35),(72,23),(63,37)],None),
 (2,'病区公共环廊',['normal']*4+['brute'],[(69,23),(102,23),(103,10),(69,10)],('loop',)),
 (2,'病房与值班室',['normal']*3+['swift']*2,[(75,18),(92,18),(109,15),(102,23),(110,35),(102,23)],None),
 (3,'手术公共环廊',['normal']*3+['swift'],[(69,23),(102,23),(103,10),(69,10)],('loop',)),
 (3,'手术与准备区',['normal']*3+['brute'],[(75,18),(91,18),(102,23),(102,10),(69,10),(69,23)],None),
 (3,'储备与备品区',['normal']*2+['swift','brute'],[(110,15),(102,15),(102,35),(111,35),(102,23),(69,23),(69,10),(102,10)],None)]:group(*args)

# Exact initial-generation marginal probabilities and max-quantity inventory fit.
def subsets(entries,k):
    states={0:1.0};weights=[e['weight'] for e in entries]
    for _ in range(k):
        nxt=defaultdict(float)
        for mask,prob in states.items():
            den=sum(w for i,w in enumerate(weights) if not(mask>>i&1))
            for i,w in enumerate(weights):
                if not mask>>i&1:nxt[mask|1<<i]+=prob*w/den
        states=nxt
    return states
def statistics(pid,grade):
    p=POOLS[pid];rates=defaultdict(float);rare=APPROVED['rare_rates'][grade] if p['rare'] else 0
    for k,kw in CANDIDATE['counts'][p['count']].items():
        k=int(k)
        for israre,branch in [(0,1-rare),(1,rare)]:
            for mask,prob in subsets(p['normal'],k-israre).items():
                for i,e in enumerate(p['normal']):
                    if mask>>i&1:rates[e['id']]+=kw/100*branch*prob
        for e in p['rare']:rates[e['id']]+=kw/100*rare*e['weight']/100
    entries={e['id']:e for e in p['normal']+p['rare']}
    return dict(rates=rates,expected_units=sum(v*sum(entries[k]['quantity'])/2 for k,v in rates.items()),rare_rate=rare)
@lru_cache(None)
def fits(ids,cap):
    sizes=[]
    for iid in ids:
        entry=next(e for p in POOLS.values() for e in p['normal']+p['rare'] if e['id']==iid)
        # materials is the only pool with quantities above a stack.
        q=entry['quantity'][1]
        if iid in ('wood','iron'):q=15
        sizes += [ITEMS[iid]['size']]*math.ceil(q/ITEMS[iid]['stack'])
    sizes.sort(key=lambda s:s[0]*s[1],reverse=True);w,h=cap
    def visit(i,mask):
        if i==len(sizes):return True
        a,b=sizes[i]
        for yy in range(h-b+1):
            for xx in range(w-a+1):
                bits=sum(((1<<a)-1)<<(xx+(yy+dy)*w) for dy in range(b))
                if not bits&mask and visit(i+1,mask|bits):return True
        return False
    return visit(0,0)
packing_cases=0;cache=set();expected=Counter();no_serum=1
for b in BOXES:
    p=POOLS[b['pool']];stat=statistics(b['pool'],b['grade']);b['statistics']=stat
    expected['all']+=stat['expected_units']
    for iid,prob in stat['rates'].items():
        e=next(e for e in p['normal']+p['rare'] if e['id']==iid);expected[iid]+=prob*sum(e['quantity'])/2
    no_serum*=1-stat['rates'].get('serum',0)
    key=(b['pool'],tuple(b['capacity']))
    if key in cache:continue
    cache.add(key)
    for k in CANDIDATE['counts'][p['count']]:
        k=int(k)
        groups=[tuple(e['id'] for e in cc) for cc in combinations(p['normal'],k)]
        if p['rare']:groups += [tuple(e['id'] for e in cc)+(rare['id'],) for cc in combinations(p['normal'],k-1) for rare in p['rare']]
        for ids in groups:check('max_quantity_fit:'+b['pool']+':'+','.join(ids),fits(tuple(sorted(ids)),tuple(b['capacity'])));packing_cases+=1

check('counts72',Counter(t for g in GROUPS for t in g['types'])==dict(normal=56,swift=10,brute=6))
check('runtime_unchanged',all(hashlib.sha256(Path(p).read_bytes()).hexdigest()==h for p,h in HASH.items()))
EXITS=[dict(id='E0',name='南街车辆撤离',floor=1,point=px((50,108)),role='所有出行方式的出发落点与主撤离'),dict(id='E1',name='北后勤撤离',floor=1,point=px((12,6)),role='提案：仅步行出行可撤；车辆出行回南口，不新增自动移车')]
for e in EXITS:check(e['id']+':reachable',node(e['point']) in flood(1,node(FLOORS[1]['points']['entry'])) )
DATA=dict(status='user_approved_hospital_B_2026_11_17',containers=BOXES,pools=POOLS,entities=ENTITY,groups=GROUPS,exits=EXITS,floors=FLOORS,checks=CHECKS,packing_cases=packing_cases,expected_first_generation=dict(expected),serum_any_probability=1-no_serum,source_notes={'existing':'School approved pool values remain unchanged; hospital deployment approved 2026-11-17','new':'medical/travel and pc/medkit/bag/cupboard approved for these hospital bindings 2026-11-17','refresh':'propose existing 72h containers/48h enemies, no new clocks','scope':'No game data writes; unalerted patrol geometry only, no AI/congestion proof'})
from analyze_hospital_b_patrols import evaluate
DATA['members'],DATA['window_samples']=evaluate(DATA,path)
# Rebuild independent geometry fixtures with added physical boxes. Each patrol
# route is tested with one radius7 proxy, not a crowd of actual zombie AI.
for fl,d in FLOORS.items():
    d['routes']=[dict(id=g['id'],points=g['path'],speed=105 if 'swift' in g['types'] else 75) for g in GROUPS if g['floor']==fl]
    d['routes'] += [dict(id=b['id'],points=path(fl,d['points']['old'],b['approach'])) for b in BOXES if b['floor']==fl]
    d['prefix']=f'hospital-deployment-floor{fl}'
    d['max_frames']=360000
    (PROJ/f'geometry-deployment-level{fl}.json').write_text(json.dumps(d,ensure_ascii=False),encoding='utf-8')
    for s in d['stairs']:
        check(s['id']+':new_boxes_leave_arrival_clear',free(s['to_floor'],node(s['arrival'])))
        check(s['id']+':new_boxes_leave_source_clear',free(fl,node(s['point'])))
journey=[]
for leg in MASTER['itinerary']:
    revised=dict(leg);revised['points']=path(leg['floor'],leg['points'][0],leg['points'][-1]);journey.append(revised)
(PROJ/'geometry-deployment-levels.json').write_text(json.dumps(dict(floors={str(k):v for k,v in FLOORS.items()},itinerary=journey,stairs=MASTER['stairs'],prefix='hospital-deployment-levels',output_dir=str(OUT).replace('\\','/')),ensure_ascii=False),encoding='utf-8')
(OUT/'hospital-deployment-B.json').write_text(json.dumps(DATA,ensure_ascii=False,indent=2),encoding='utf-8')
FONT='C:/Windows/Fonts/msyh.ttc'
COLORS=['#b3593d','#317a6b','#7564a2','#b48632','#517fa0']
for fl in [1,2,3]:
    dta=FLOORS[fl];S=10 if fl==1 else 12;ox=32 if fl==1 else 32-20*S;oy=115
    cv=lambda x,y:(ox+x*S,oy+y*S)
    im=Image.new('RGB',(1740,1410 if fl==1 else 1280),'#f0eee7');d=ImageDraw.Draw(im)
    font=lambda n:ImageFont.truetype(FONT,n)
    def text(p,s,n=18,c='#243e3b'):d.text(p,s,font=font(n),fill=c)
    text((28,18),f'医院B · {fl}F 资源与巡逻首轮投放',30)
    text((28,65),'H＝资源点（蓝普通 / 橙高值 / 红重点）；P＝长巡逻线。仅供设计审阅，不是游戏小地图。',18)
    text((28,91),'灰点＝普通；红点＝疾行；褐方块＝壮硕。为固定初始相位快照，不是定点守卫。',15)
    for x,y,rid in dta['cells']:d.rectangle([cv(x,y),cv(x+1,y+1)],fill=dta['colors'][rid])
    for axis,line,k in dta['walls']:d.line([cv(line,k),cv(line,k+1)] if axis=='v' else [cv(k,line),cv(k+1,line)],fill='#344842',width=2)
    for f in dta['furniture']:
        x,y,w,h=f['rect'];d.rectangle([cv(x/T,y/T),cv((x+w)/T,(y+h)/T)],fill='#8d9a8c')
    gs=[g for g in GROUPS if g['floor']==fl]
    for j,g in enumerate(gs):
        pts=[cv(p[0]/T,p[1]/T) for p in g['path']];d.line(pts,fill=COLORS[j%5],width=2)
        a=pts[len(pts)//3];text((a[0]+2,a[1]-16),g['id'],14,COLORS[j%5])
    for m in DATA['members']:
        if m['floor']!=fl:continue
        x,y=cv(m['start'][0]/T,m['start'][1]/T);c={'normal':'#4f5a50','swift':'#c04c42','brute':'#805837'}[m['type']]
        if m['type']=='brute':d.rectangle((x-3,y-3,x+3,y+3),fill=c)
        else:d.ellipse((x-3,y-3,x+3,y+3),fill=c)
    for b in [b for b in BOXES if b['floor']==fl]:
        x,y,w,h=b['rect'];p=cv((x+w/2)/T,(y+h/2)/T);c={'普通':'#2e668b','高值':'#b56f28','重点':'#b3433b'}[b['grade']]
        d.ellipse((p[0]-5,p[1]-5,p[0]+5,p[1]+5),fill=c);text((p[0]+7,p[1]-15),b['id']+('锁' if b['lock'] else ''),14,c)
    if fl==1:
        for e in EXITS:
            p=cv(e['point'][0]/T,e['point'][1]/T);d.ellipse((p[0]-8,p[1]-8,p[0]+8,p[1]+8),outline='#163d31',width=3);text((p[0]+12,p[1]-20),e['id'],18)
    for j,g in enumerate(gs):text((1490,135+j*36),g['id']+' '+g['name'],15,COLORS[j%5])
    if fl==1:
        text((1490,560),'E0 南口：所有出行',16)
        text((1490,594),'E1 北口：拟仅步行',16)
    footer=1260 if fl==1 else 1140
    text((28,footer),f"本层 {sum(len(g['types']) for g in gs)} 敌人 / {len(gs)} 条巡逻 / {sum(b['floor']==fl for b in BOXES)} 资源点。路径是导航展开线，不代表整组同时挤在同一点。",19)
    text((28,footer+40),'新增容器占地已加入几何复核；已批准首轮投放；实际接入与验收查开发状态，不代表全程潜行可过。',19)
    im.save(OUT/f'hospital-deployment-floor{fl}-B.png')
print(json.dumps(dict(design_checks=len(CHECKS),packing_cases=packing_cases,containers=len(BOXES),enemy_types=dict(Counter(t for g in GROUPS for t in g['types'])),groups=len(GROUPS),expected_units=expected['all'],serum_any_probability=1-no_serum,failed=0),ensure_ascii=False))
