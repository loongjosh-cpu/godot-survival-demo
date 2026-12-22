"""Hospital B upper-floor/stair design, independent of the playable prototype."""
from pathlib import Path
from collections import deque
import json,math,hashlib
from PIL import Image,ImageDraw,ImageFont

ROOT=Path(__file__).resolve().parents[2];OUT=ROOT/'docs/地图/医院Demo'
PROJ=ROOT/'tools/design/hospital_b_whitebox';T=24
BASE=json.loads((OUT/'hospital-floor1-B.json').read_text(encoding='utf-8'))
FILES=list((ROOT/'art-tests').rglob('*.gd'))+list((ROOT/'art-tests').rglob('*.json'))+list((ROOT/'art-tests').rglob('*.tscn'))+[ROOT/'art-tests/project.godot']
HASH={str(p):hashlib.sha256(p.read_bytes()).hexdigest() for p in FILES}
CHECKS=[]
def check(n,ok):CHECKS.append(dict(name=n,passed=bool(ok)));assert ok,n
def px(p):return [p[0]*T,p[1]*T]
def furn(name,r):return dict(name=name,rect=[r[0]*T,r[1]*T,(r[2]-r[0])*T,(r[3]-r[1])*T])

CORES={'A':[58,68,68,74],'B':[106,18,118,28],'C':[66,26,80,38]}
ANCHORS={'A':{'up':[61,71],'down':[61,71]},'B':{'up':[110.5,24],'down':[115.5,24]},'C':{'up':[69.5,32],'down':[75.5,32]}}
STEPS={'A':{'up':[63,69,66,72],'down':[63,69,66,72]},'B':{'up':[109,20,112,23],'down':[114,20,117,23]},'C':{'up':[68,28,71,31],'down':[74,28,77,31]}}
STAIRS=[]
for core,levels in [('A',[1,2]),('B',[1,2,3]),('C',[1,2,3])]:
    for fl in levels:
        for direction,to in [('up',fl+1),('down',fl-1)]:
            if to not in levels:continue
            opposite='down' if direction=='up' else 'up'
            target=px(ANCHORS[core][opposite])
            STAIRS.append(dict(id=f'{core}{fl}_{direction}',core=core,from_floor=fl,to_floor=to,direction=direction,point=px(ANCHORS[core][direction]),target=target,arrival=[target[0],target[1]+24],radius=30,step_rect=STEPS[core][direction]))

def stair_furniture(fl):return [furn(f"{s['core']}梯{'上行' if s['direction']=='up' else '下行'}踏步",s['step_rect']) for s in STAIRS if s['from_floor']==fl]

def compile_floor(fl):
    if fl==1:
        d=json.loads(json.dumps(BASE));d['furniture']=[f for f in d['furniture'] if '梯踏步' not in f['name']]+stair_furniture(1)
        cells={(x,y):rid for x,y,rid in d['cells']};walls={tuple(w) for w in d['walls']}
    else:
        rooms=[('loop','公共南廊',[66,20,106,26]),('loop','公共西廊',[66,8,72,26]),('loop','后部转运廊',[72,8,100,12]),('loop','公共东廊',[100,8,106,26]),('stairB','B梯厅',CORES['B']),('stairC','C梯厅',CORES['C']),('roomA','病房201' if fl==2 else '手术室',[72,12,86 if fl==2 else 88,20]),('roomB','病房202' if fl==2 else '术前准备间',[86 if fl==2 else 88,12,100,20]),('single','单人病房' if fl==2 else '医疗储备室',[106,8,118,18]),('loop','东侧值班廊' if fl==2 else '东侧备品廊',[98,26,106,40]),('lower','医护值班室' if fl==2 else '消毒备品间',[106,28,118,40])]
        if fl==2:rooms += [('office2','职工办公室',[26,40,38,50]),('archive2','病历档案室',[26,50,38,60]),('rest2','医护休息室',[26,60,38,68]),('oldhall','旧楼诊廊',[38,40,46,60]),('oldhall','旧楼廊末段',[38,60,42,68]),('oldhall','旧楼横廊',[38,68,58,74]),('meeting2','培训会议室',[38,74,58,82]),('stairA','A梯厅',CORES['A']),('bridge2','二层检查连接廊',[40,34,76,40])]
        # The bridge must not overwrite the C core landing.
        rooms.sort(key=lambda r: r[0] in ('stairA','stairB','stairC'))
        cells={}
        for rid,name,(x0,y0,x1,y1) in rooms:
            for y in range(y0,y1):
                for x in range(x0,x1):cells[x,y]=rid
        doors=[]
        def door(name,axis,line,lo,hi):doors.append(dict(id=f'F{fl}D{len(doors)+1}',name=name,axis=axis,line=line,lo=lo,hi=hi))
        for args in [('C梯公共门','h',26,71,74),('B梯公共门','v',106,21,24),('病房/手术门','h',20,77,80),('病房/准备门','h',20,91,94),('单间/储备门','v',106,13,16),('值班/备品门','v',106,32,35)]:door(*args)
        if fl==2:
            for args in [('职工办公室门','v',38,43,46),('档案室门','v',38,53,56),('休息室门','v',38,63,66),('会议室门','h',74,46,49),('A梯门','v',58,70,73),('旧楼连接廊门','h',40,41,44),('连接廊C梯门','h',38,70,73)]:door(*args)
        walls=set()
        for (x,y),rid in cells.items():
            for nx,ny,axis,line,k in [(x-1,y,'v',x,y),(x+1,y,'v',x+1,y),(x,y-1,'h',y,x),(x,y+1,'h',y+1,x)]:
                if cells.get((nx,ny))!=rid:walls.add((axis,line,k))
        for dd in doors:
            for k in range(dd['lo'],dd['hi']):
                check(f"door_on_wall:{dd['id']}:{k}",(dd['axis'],dd['line'],k) in walls)
                walls.remove((dd['axis'],dd['line'],k))
        ff=[furn('病床201A' if fl==2 else '手术床',[75,14,78,16]),furn('病床201B' if fl==2 else '手术器械柜',[81,14,84,16]),furn('病床202A' if fl==2 else '准备床',[90,14,93,16]),furn('病床202B' if fl==2 else '准备柜',[96,14,98,17]),furn('单人病床' if fl==2 else '医疗储备架',[109,10,112,12]),furn('单间柜' if fl==2 else '医疗储备柜',[115,10,117,15]),furn('值班桌' if fl==2 else '消毒备品台',[109,30,112,32]),furn('值班柜' if fl==2 else '消毒备品柜',[115,33,117,38]),furn('南廊座椅',[82,24,86,25]),furn('后廊转运车',[90,9,92,10])]
        if fl==2:ff += [furn('办公桌',[28,43,31,45]),furn('办公柜',[34,41,36,46]),furn('档案柜A',[27,51,29,58]),furn('档案柜B',[33,51,35,58]),furn('休息床',[27,62,30,64]),furn('休息桌',[34,64,36,66]),furn('会议桌',[44,77,51,79]),furn('旧楼廊椅',[44,53,45,56]),furn('连接廊椅',[54,35,58,36])]
        ff+=stair_furniture(fl)
        col=dict(BASE['colors'],loop='#c9cebb',roomA='#becdbd' if fl==2 else '#adc6c8',roomB='#c3cbb7' if fl==2 else '#b7c7c8',single='#b9c4b5',eastpass='#c5ccbd',lower='#bdc7bc',office2='#cdbba4',archive2='#bbaa92',rest2='#c1b59e',oldhall='#dac9b2',meeting2='#c7b79e',bridge2='#d7cba3')
        points={'old':px((41,55) if fl==2 else (69,23)),'turn':px((63,37) if fl==2 else (69,10)),'court':px((69,10)),'er':px((102,23))}
        points.update(ward=px((69,23)),back=px((92,10.5)),single=px((108,15)),lower=px((109,35)))
        d=dict(BASE,rooms=rooms,doors=doors,furniture=ff,colors=col,points=points,edge_points={},bounds=[144,112],roads=[])
    obstacles=[]
    for axis,line,k in sorted(walls):obstacles.append([line*T-3,k*T,6,T] if axis=='v' else [k*T,line*T-3,T,6])
    obstacles += [f['rect'] for f in d['furniture']]
    if fl==1:obstacles += [[-24,-24,24,114*T],[144*T,-24,24,114*T],[-24,-24,146*T,24],[-24,112*T,146*T,24]]
    d.update(cells=[[x,y,rid] for (x,y),rid in cells.items()],walls=[list(w) for w in sorted(walls)],obstacles=obstacles,prefix=f'hospital-floor{fl}-stairs',floor=fl,stairs=[s for s in STAIRS if s['from_floor']==fl])
    return d

FLOORS={fl:compile_floor(fl) for fl in [1,2,3]}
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
def free(fl,n,ban=None):
    cells,blocked=NAV[fl]
    if (n[0]//2,n[1]//2) not in cells or n in blocked:return False
    if ban and ban[0]<=n[0]*12<ban[2] and ban[1]<=n[1]*12<ban[3]:return False
    return True
def flood(fl,a,ban=None):
    a=node(a);q=deque([a]);prev={a:None}
    while q:
        n=q.popleft()
        for dx,dy in [(1,0),(-1,0),(0,1),(0,-1)]:
            z=n[0]+dx,n[1]+dy
            if z not in prev and free(fl,z,ban):prev[z]=n;q.append(z)
    return prev
def path(fl,a,b,ban=None):
    prev=flood(fl,a,ban);n=node(b);assert n in prev,(fl,a,b,ban)
    pts=[]
    while n is not None:pts.append([n[0]*12,n[1]*12]);n=prev[n]
    return pts[::-1]

for fl,d in FLOORS.items():
    start=d['points']['old'];reach=flood(fl,start)
    check(f'F{fl}:start_clear',free(fl,node(start)))
    check(f'F{fl}:all_walkable_samples_connected',all((x,y) in reach for x,y in [(cx*2+dx,cy*2+dy) for cx,cy in NAV[fl][0] for dx in [0,1] for dy in [0,1]] if free(fl,(x,y))))
    if fl>1:
        below=NAV[fl-1][0]
        check(f'F{fl}:supported_by_lower_floor',all(below.get((x,y)) not in (None,'outside','road','porch','garden','equipment') for x,y,_ in d['cells']))
        for rid,name,r in d['rooms']:check(f'F{fl}:room_reachable:{name}',any((x,y) in reach for x in range(r[0]*2+1,r[2]*2) for y in range(r[1]*2+1,r[3]*2) if NAV[fl][0].get((x//2,y//2))==rid))
    for f in d['furniture']:
        x,y,w,h=f['rect']
        check(f"F{fl}:furniture_approachable:{f['name']}",any((nx,ny) in reach for nx in range(int(x//12)-2,int((x+w)//12)+3) for ny in range(int(y//12)-2,int((y+h)//12)+3) if nx*12<x or nx*12>x+w or ny*12<y or ny*12>y+h))
    for name,p in d['points'].items():check(f'F{fl}:viewpoint_clear:{name}',free(fl,node(p)))
    for s in d['stairs']:
        check(s['id']+':source_clear',free(fl,node(s['point'])))
        check(s['id']+':arrival_clear',free(s['to_floor'],node(s['arrival'])))
        check(s['id']+':supported_core',all(NAV[fl][0].get((x,y))=='stair'+s['core'] for x in range(CORES[s['core']][0],CORES[s['core']][2]) for y in range(CORES[s['core']][1],CORES[s['core']][3])))
        check(s['id']+':one_nearby_trigger',sum(math.dist(s['point'],o['point'])<=30 for o in d['stairs'])==1)
        for o in d['stairs']:
            if o['id']!=s['id']:check(s['id']+':disjoint_from:'+o['id'],math.dist(s['point'],o['point'])>60)
    if fl>1:
        b=px(ANCHORS['B']['down']);c=px(ANCHORS['C']['down'])
        for name,ban in [('south_block',[84*T,20*T,88*T,26*T]),('north_block',[84*T,8*T,88*T,12*T])]:
            check(f'F{fl}:B_C_loop_with_{name}',node(b) in flood(fl,c,ban))
        for pt in [d['points']['single'],d['points']['lower'],px((73,18)),px((89,18))]:
            rr=flood(fl,pt)
            check(f'F{fl}:two_stair_destinations:{pt}',node(b) in rr and node(c) in rr)
    d['routes']=[]
    for name,p in d['points'].items():
        if name=='old':continue
        pp=path(fl,start,p)
        if len(pp)>1:d['routes'].append(dict(id=name,points=pp))
    d['capture_order']=['old','ward','back','single'] if fl>1 else ['entry','northlink','yard','ward']
    if fl==1:d['capture_order']=[]
    if fl==2:d['capture_order']=['old','turn','ward','back']
    for s in d['stairs']:
        d['points'][s['id']]=s['point']
        d['capture_order'].append(s['id'])
    (PROJ/f'geometry-level{fl}.json').write_text(json.dumps(d,ensure_ascii=False),encoding='utf-8')

# Continuous itinerary: each directed stair connection exactly once, with real
# movement legs between stairs. This is not school pursuit or timed interaction.
order=['A1_up','B2_up','C3_down','A2_down','B1_up','C2_down','C1_up','C2_up','B3_down','B2_down']
itinerary=[];current=1;position=FLOORS[1]['points']['entry']
for sid in order:
    s=next(s for s in STAIRS if s['id']==sid);check(sid+':continuous_floor',s['from_floor']==current)
    itinerary.append(dict(floor=current,points=path(current,position,s['point']),stair=s))
    current=s['to_floor'];position=s['arrival']
itinerary.append(dict(floor=1,points=path(1,position,FLOORS[1]['points']['entry'])))
check('all_directed_stair_edges_used_once',set(order)=={s['id'] for s in STAIRS} and len(order)==len(STAIRS))
check('first_floor_cells_unchanged',FLOORS[1]['cells']==BASE['cells'])
check('first_floor_doors_unchanged',FLOORS[1]['doors']==BASE['doors'])
check('game_runtime_unchanged',all(hashlib.sha256(Path(p).read_bytes()).hexdigest()==h for p,h in HASH.items()))
MASTER=dict(floors={str(k):v for k,v in FLOORS.items()},stairs=STAIRS,itinerary=itinerary,checks=CHECKS,output_dir=str(OUT).replace('\\','/'),notes=['Design fixture only; stair interaction radius30 and landing offset24 inherited','Stair internals revised in F1; footprint, rooms, doors unchanged','Floor2/3 supported by lower floor; no roof traversal','No AI, loot, timed doors, pause or actual school transition controller'])
(OUT/'hospital-levels-B.json').write_text(json.dumps(MASTER,ensure_ascii=False,indent=2),encoding='utf-8')
(PROJ/'geometry-levels.json').write_text(json.dumps(MASTER,ensure_ascii=False),encoding='utf-8')

FONT='C:/Windows/Fonts/msyh.ttc'
def text(d,p,s,n=18,c='#243e3b'):d.text(p,s,font=ImageFont.truetype(FONT,n),fill=c)
for fl in [2,3]:
    dta=FLOORS[fl];im=Image.new('RGB',(1580,1260),'#f0eee7');d=ImageDraw.Draw(im)
    S=12;ox=32-20*S;oy=145
    cv=lambda x,y:(ox+x*S,oy+y*S)
    text(d,(28,18),f'医院B · {fl}F '+('旧门诊局部 / 病区 / 连接廊' if fl==2 else '新楼手术 / 医疗储备'),31)
    text(d,(28,66),'设计候选：淡灰为下层投影，不可行走；绿色点为上行入口、褐色点为下行入口。',19)
    for x,y,rid in FLOORS[fl-1]['cells']:
        if rid not in ('outside','road','porch','garden','equipment'):d.rectangle([cv(x,y),cv(x+1,y+1)],fill='#e2e0d7')
    for x,y,rid in dta['cells']:d.rectangle([cv(x,y),cv(x+1,y+1)],fill=dta['colors'][rid])
    for axis,line,k in dta['walls']:d.line([cv(line,k),cv(line,k+1)] if axis=='v' else [cv(k,line),cv(k+1,line)],fill='#344842',width=3)
    for dd in dta['doors']:
        ax,li,lo,hi=dd['axis'],dd['line'],dd['lo'],dd['hi'];d.line([cv(li,lo),cv(li,hi)] if ax=='v' else [cv(lo,li),cv(hi,li)],fill='#a36939',width=3)
    for f in dta['furniture']:
        x,y,w,h=f['rect'];d.rectangle([cv(x/T,y/T),cv((x+w)/T,(y+h)/T)],fill='#718379',outline='#344842')
    labs=[((73,17),'病房201' if fl==2 else '手术室'),((88,17),'病房202' if fl==2 else '术前准备'),((107,15),'单人病房' if fl==2 else '医疗储备'),((107,37),'医护值班' if fl==2 else '消毒备品'),((79,22),'公共南廊'),((75,8.2),'后部转运廊'),((99,32),'东廊')]
    if fl==2:labs += [((27,47),'职工办公室'),((27,57),'病历档案'),((27,66),'医护休息'),((41,80),'培训会议'),((46,37),'二层连接廊')]
    for p,s in labs:text(d,cv(*p),s,16)
    for s in dta['stairs']:
        x,y=s['point'][0]/T,s['point'][1]/T;cx,cy=cv(x,y);c='#2c7964' if s['direction']=='up' else '#a06432'
        d.ellipse((cx-5,cy-5,cx+5,cy+5),fill=c)
        text(d,(cx+7,cy-8),s['core']+('上' if s['direction']=='up' else '下'),13,c)
    text(d,(28,1160),'上层公共廊成环，向B/C两梯均可退回；不要求穿过病房/手术室完成绕行。',20)
    text(d,(28,1202),'尺寸与家具为占位；未投放敌人、容器或任务。原规则保留，未接正式切层/AI。',19)
    im.save(OUT/f'hospital-floor{fl}-plan-B.png')

im=Image.new('RGB',(1500,930),'#f0eee7');d=ImageDraw.Draw(im)
text(d,(28,18),'楼梯局部 · 同一包络竖向对齐，上/下入口分离',29)
text(d,(28,65),'72×72踏步符号；交互半径30px；抵达目标入口南侧24px。以下是设计示意，不是游戏小地图。',18)
for i,core in enumerate(['A','B','C']):
    x0,y0,x1,y1=CORES[core];scale=23;ox=30+i*495;oy=160
    cv=lambda x,y:(ox+(x-x0)*scale,oy+(y-y0)*scale)
    d.rectangle([cv(x0,y0),cv(x1,y1)],fill='#c6cbbb',outline='#344842',width=3)
    dirs=['up'] if core=='A' else ['up','down']
    for direction in dirs:
        r=STEPS[core][direction];d.rectangle([cv(r[0],r[1]),cv(r[2],r[3])],fill='#718379')
        x,y=ANCHORS[core][direction];a=cv(x,y);b=cv(x,y+1);c='#2c7964' if direction=='up' else '#a06432'
        d.ellipse((a[0]-7,a[1]-7,a[0]+7,a[1]+7),fill=c)
        d.ellipse((b[0]-6,b[1]-6,b[0]+6,b[1]+6),outline=c,width=2)
        text(d,(a[0]+10,a[1]-8),('上' if direction=='up' else '下')+'入口',15,c)
    text(d,(ox,480),core+'梯：'+('1F上 / 2F下；3F不存在' if core=='A' else '1F上 / 2F上下 / 3F下'),18)
    text(d,(ox,520),'包络 '+str(x1-x0)+'×'+str(y1-y0)+'格',18)
    if core!='A':text(d,(ox,555),'上下入口间距 '+str(int(math.dist(ANCHORS[core]['up'],ANCHORS[core]['down'])*T))+'px',18)
text(d,(28,650),'实心点＝操作入口；空心点＝对应抵达点。上行接目标层下行口；下行接目标层上行口。',19)
text(d,(28,700),'一层只调整梯厅内部踏步，房间包络与门洞不变；二层B/C双口均存在，三层没有虚构上楼口。',19)
text(d,(28,750),'A梯单向层使用同一槽位，方向随楼层变化；B/C同时出现的双口相距120/144px，大于60px。',19)
text(d,(28,800),'本夹具验证身体碰撞、合法连接和到达点；真实点击寻路、拥挤等待、暂停和疾行追踪需正式接入后验。',18)
im.save(OUT/'hospital-stairs-detail-B.png')
print(json.dumps(dict(design_checks=len(CHECKS),failed=0,floor_cells={k:len(v['cells']) for k,v in FLOORS.items()},directed_stair_edges=len(STAIRS),itinerary_waypoints=sum(len(s['points'])-1 for s in itinerary),runtime_unchanged=True)))
