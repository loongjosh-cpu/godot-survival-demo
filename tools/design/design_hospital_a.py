"""Hospital A design-only geometry, overhead sheets and static spatial checks.

Not imported by Godot. All proposed content remains subject to map review.
Units in authored data: one tile = 24 logical pixels. No game files are edited.
"""
from pathlib import Path
from collections import defaultdict, deque
import json, math, hashlib
from PIL import Image, ImageDraw, ImageFont

ROOT=Path(__file__).resolve().parents[2]
RUNTIME_PATHS=list((ROOT/'art-tests/expedition/data').glob('*.json'))+[ROOT/'art-tests/expedition/school_demo_run.gd',ROOT/'art-tests/combat/zombie.gd']
RUNTIME_BEFORE={str(p.relative_to(ROOT)):hashlib.sha256(p.read_bytes()).hexdigest() for p in RUNTIME_PATHS}
OUT=ROOT/'docs/地图/医院Demo'
OUT.mkdir(parents=True,exist_ok=True)
FONT='C:/Windows/Fonts/msyh.ttc'
def font(size):return ImageFont.truetype(FONT,size)
def space(id,name,rect,kind='room'):return dict(id=id,name=name,rect=rect,kind=kind)
FLOOR_NAMES={1:'1F 门诊与急诊',2:'2F 住院与护理',3:'3F 手术与医疗储备'}
NAMES={
1:['西楼梯A','门诊药房','检验采样','影像检查','诊室','输液室','留观室','急诊分诊','抢救室','行政办公室','清洁间','门诊大厅','候诊区','东楼梯B'],
2:['西楼梯A','住院A区','护理备品','住院B区','家属休息','康复活动','治疗室','护理处置','医护值班','布草间','污物处理','圆形护士站','医生办公室','东楼梯B'],
3:['西楼梯A','医疗储备库','无菌准备','手术室','医护休息','术后恢复','术后观察','重症监护','监护值班','医疗档案','设备间','手术接待','手术办公室','东楼梯B']}
RECTS=[[2,2,12,14],[14,2,20,14],[34,2,18,14],[52,2,18,14],[70,2,12,14],
       [2,22,22,8],[2,30,22,8],[60,22,22,8],[60,30,22,8],
       [2,44,18,14],[20,44,10,14],[30,44,24,14],[54,44,16,14],[70,44,12,14]]
LEVELS=[]
for z in [1,2,3]:
    rooms=[space(f'{z}-{i}',name,r[:]) for i,(name,r) in enumerate(zip(NAMES[z],RECTS))]
    if z in [2,3]:rooms[11]['kind']='hall'
    rooms += [space('north','北横廊',[2,16,80,6],'corridor'),space('south','南横廊',[2,38,80,6],'corridor'),
              space('west','西侧环廊',[24,22,6,16],'corridor'),space('east','东侧环廊',[54,22,6,16],'corridor'),
              space('atrium','封闭采光庭院',[30,22,24,16],'void')]
    doors=[]
    for i,r in enumerate(RECTS):
        x,y,w,h=r
        if i<5:axis='h';point=[math.floor(x+w/2)+.5,16]
        elif i>=9:axis='h';point=[math.floor(x+w/2)+.5,44]
        else:axis='v';point=[24 if x==2 else 60,math.floor(y+h/2)+.5]
        doors.append(dict(axis=axis,point=point,width=3,room=f'{z}-{i}',external=False))
    # Additional room-to-room links make the two medical hotspots loopable.
    for point in [[14,9.5],[34,9.5]]:
        doors.append(dict(axis='v',point=point,width=3,room='secondary',external=False))
    for point in [[12.5,30],[70.5,30]]:
        doors.append(dict(axis='h',point=point,width=3,room='clinical secondary',external=False))
    if z==1:
        for axis,point in [('h',[42.5,58]),('v',[82,26.5]),('v',[2,41.5])]:
            doors.append(dict(axis=axis,point=point,width=3,room='building entrance',external=True))
    LEVELS.append(dict(zone=z,name=FLOOR_NAMES[z],size=[84,60],interior=[2,2,80,56],spaces=rooms,doors=doors,
                       stairs={'A':{'up':[5.5,12.5] if z<3 else None,'down':[10.5,12.5] if z>1 else None},
                               'B':{'up':[73.5,47.5] if z<3 else None,'down':[78.5,47.5] if z>1 else None}}))
service=dict(zone=4,name='后勤楼',size=[22,28],interior=[1,1,20,26],spaces=[
    space('maintenance','设备维修',[1,1,7,13]),space('linen','洗衣布草',[14,1,7,13]),
    space('lockers','职工更衣',[1,14,7,13]),space('pantry','后勤茶水',[14,14,7,13]),
    space('spine','后勤通道',[8,1,6,26],'corridor')],doors=[])
for x,y,id in [(8,7.5,'maintenance'),(14,7.5,'linen'),(8,20.5,'lockers'),(14,20.5,'pantry')]:
    service['doors'].append(dict(axis='v',point=[x,y],width=3,room=id,external=False))
for y in [1,27]:service['doors'].append(dict(axis='h',point=[11.5,y],width=3,room='entrance',external=True))
LEVELS.append(service)
LOOT=[]
def box(id,z,room,entity,pool,grade,tool=None,side=0):
    level=next(l for l in LEVELS if l['zone']==z)
    r=next(s['rect'] for s in level['spaces'] if s['id']==room)
    x,y,w,h=r;point=[x+2.5+side*(w-5),y+h-3.5]
    LOOT.append(dict(id=f'H{id:02}',zone=z,room=room,entity=entity,pool=pool,grade=grade,tool=tool,point=point))
# Nine existing/proposed scene pools; professional medical and travel await approval.
box(3,1,'1-1','储物柜','first_aid','高值')
box(4,1,'1-1','储物柜','medical','高值','crowbar',1)
box(5,1,'1-2','储物柜','laboratory','普通')
box(6,1,'1-3','工具箱','computer','普通')
box(7,1,'1-7','医药箱','first_aid','普通')
box(8,1,'1-8','医药箱','medical','普通')
box(9,1,'1-9','抽屉柜','office','高值')
box(10,1,'1-4','储物柜','clothing','普通')
box(11,1,'1-12','包装箱','dry_food','普通')
box(12,2,'2-1','储物柜','clothing','普通')
box(13,2,'2-3','旅行袋','travel','普通')
box(14,2,'2-11','储物柜','first_aid','高值')
box(15,2,'2-6','医药箱','medical','高值')
box(16,2,'2-2','储物柜','medical','普通')
box(17,2,'2-12','抽屉柜','office','高值')
box(18,2,'2-4','储物柜','clothing','普通')
box(19,3,'3-1','储物柜','medical','重点','bolt_cutters')
box(20,3,'3-1','包装箱','medical','高值',side=1)
box(21,3,'3-3','医药箱','medical','高值')
box(22,3,'3-7','医药箱','medical','高值')
box(23,3,'3-5','储物柜','first_aid','普通')
box(24,3,'3-9','抽屉柜','office','高值')
box(25,4,'maintenance','工具箱','tools','高值')
box(26,4,'lockers','储物柜','clothing','普通',side=1)
box(27,4,'lockers','旅行袋','travel','普通')
box(28,4,'pantry','橱柜','dry_food','普通')
LOOT.extend([dict(id='H01',zone=0,room='救护雨棚',entity='医药箱',pool='first_aid',grade='普通',tool=None,point=[124.5,53.5]),
             dict(id='H02',zone=0,room='后勤路配电维护点',entity='工具箱',pool='tools',grade='普通',tool=None,point=[26.5,13.5])])
# Counts are proposals, not runtime population changes; phase offsets assigned later.
POP={0:[13,2,1],1:[18,4,2],2:[14,4,2],3:[13,5,2],4:[6,1,1]}
for level in LEVELS:
    z=level['zone']
    if z<4:
        a=lambda x,y:[x+.5,y+.5]
        level['patrol_groups']=[
          dict(id=f'P{z}A',label='西环长巡',population=[5,1,0] if z==1 else [4,1,0],waypoints=[a(8,19),a(27,19),a(27,41),a(42,41),a(57,41),a(57,19),a(8,19)]),
          dict(id=f'P{z}B',label='东环长巡',population=[4,1,1] if z==1 else [3,1,1],waypoints=[a(76,19),a(57,19),a(57,41),a(76,41)]),
          dict(id=f'P{z}C',label='药房/病区/储备巡查',population=[3,1,0],waypoints=[a(24,9),a(43,9),a(43,19),a(24,19),a(24,9)]),
          dict(id=f'P{z}D',label='南区与西侧房间',population=[3,0,1],waypoints=[a(9,51),a(10,41),a(27,41),a(27,34),a(9,34),a(9,26),a(27,26),a(27,41)]),
          dict(id=f'P{z}E',label='东侧医疗/值班巡查',population=[3,1,0] if z==1 else ([1,1,0] if z==2 else [0,2,0]),waypoints=[a(72,26),a(57,26),a(57,34),a(72,34),a(57,34),a(57,41),a(62,41),a(62,51)])]
    else:
        level['patrol_groups']=[dict(id='P4A',label='后勤长巡',population=POP[4],waypoints=[[4.5,7.5],[11.5,7.5],[11.5,20.5],[17.5,20.5],[11.5,20.5],[4.5,20.5]])]
    level['containers']=[b for b in LOOT if b['zone']==z]

def walls_for(level):
    owners={}
    for s in level['spaces']:
        x,y,w,h=s['rect']
        for yy in range(y,y+h):
            for xx in range(x,x+w):
                assert (xx,yy) not in owners,'overlapping spaces'
                owners[xx,yy]=s
    x,y,w,h=level['interior'];assert len(owners)==w*h,'unassigned interior'
    walls=set()
    for (xx,yy),s in owners.items():
        for dx,dy in [(0,-1),(0,1),(-1,0),(1,0)]:
            other=owners.get((xx+dx,yy+dy))
            if other and (other['id']==s['id'] or other['kind'] in ['corridor','hall'] and s['kind'] in ['corridor','hall']):continue
            axis='h' if dy else 'v';line=yy+(dy==1) if dy else xx+(dx==1);start=xx if dy else yy
            if any(d['axis']==axis and d['point'][1 if dy else 0]==line and abs(d['point'][0 if dy else 1]-(start+.5))<d['width']/2 for d in level['doors']):continue
            walls.add((axis,line,start))
    grouped=defaultdict(list)
    for axis,line,start in walls:grouped[axis,line].append(start)
    result=[]
    for (axis,line),starts in sorted(grouped.items()):
        starts.sort();runs=[]
        for k in starts:
            if runs and k==runs[-1][1]:runs[-1][1]+=1
            else:runs.append([k,k+1])
        for lo,hi in runs:
            result.append([lo*24,line*24-6,(hi-lo)*24,12] if axis=='h' else [line*24-6,lo*24,12,(hi-lo)*24])
    return result

def blocked(point,rect,grow=0):
    x,y=point;rx,ry,w,h=rect
    return rx-grow<x<rx+w+grow and ry-grow<y<ry+h+grow
def navigation(level):
    # 12px samples, radius 7, matching the actual actor radius conservatively.
    walk=set();spaces=level['spaces']
    for y in range(level['size'][1]*2):
        for x in range(level['size'][0]*2):
            p=(x*12+6,y*12+6)
            if not any(s['kind']!='void' and blocked(p,[v*24 for v in s['rect']]) for s in spaces):continue
            if any(blocked(p,w,7) for w in level['walls']):continue
            if any(blocked(p,r,7) for r in level['furniture']):continue
            walk.add((x,y))
    return walk
def nearest(point,walk):
    q=(point[0]*2-.5,point[1]*2-.5)
    return min(walk,key=lambda c:(c[0]-q[0])**2+(c[1]-q[1])**2)
def distances(start,walk):
    q=deque([start]);dist={start:0}
    while q:
        x,y=q.popleft()
        for c in [(x-1,y),(x+1,y),(x,y-1),(x,y+1)]:
            if c in walk and c not in dist:dist[c]=dist[x,y]+12;q.append(c)
    return dist
def path_between(start,end,walk):
    queue=deque([start]);parent={start:None}
    while queue and end not in parent:
        x,y=queue.popleft()
        for c in [(x-1,y),(x+1,y),(x,y-1),(x,y+1)]:
            if c in walk and c not in parent:parent[c]=(x,y);queue.append(c)
    result=[];node=end
    while node is not None:result.append([(node[0]*12+6)/24,(node[1]*12+6)/24]);node=parent[node]
    return list(reversed(result))

CHECKS=[]
def check(ok,label):
    CHECKS.append(dict(ok=bool(ok),label=label))
    assert ok,label
for level in LEVELS:
    level['walls']=walls_for(level)
    level['furniture']=[]
    for s in level['spaces']:
        if s['kind']!='room' or '楼梯' in s['name']:continue
        x,y,w,h=s['rect']
        # Early footprint sample, not final medical equipment/artwork.
        if any(word in s['name'] for word in ['住院','留观','输液','重症','恢复']):
            for offset in [3,9,15]:
                if offset+2<w:level['furniture'].append([(x+offset)*24,(y+1.5)*24,48,72])
        elif w>=12:level['furniture'].append([(x+3)*24,(y+2)*24,96,24])
    for b in level['containers']:
        px,py=b['point'];level['furniture'].append([(px-.5)*24,(py-.5)*24,24,24])
    if level['zone']==2:level['furniture'].append([39*24,48*24,6*24,3*24])
    walk=navigation(level)
    start=nearest([42.5,51.5] if level['zone']<4 else [11.5,25.5],walk)
    dist=distances(start,walk)
    check(len(dist)==len(walk),f"{level['zone']}: all walkable space has one connected use")
    for b in level['containers']:
        approach=[b['point'][0],b['point'][1]+1.5];node=nearest(approach,walk)
        check(node in dist and math.dist((node[0]*12+6,node[1]*12+6),(approach[0]*24,approach[1]*24))<=12,f"{b['id']}: container approach is clear and connected")
    for route in level['patrol_groups']:
        nodes=[nearest(p,walk) for p in route['waypoints']]
        route['one_way_path_pixels']=sum(distances(a,walk)[b] for a,b in zip(nodes,nodes[1:]))
        route['navigation_path']=[]
        for a,b in zip(nodes,nodes[1:]):route['navigation_path'].extend(path_between(a,b,walk))
        check(all(n in dist for n in nodes),f"{route['id']}: connected long patrol proposal")
    counts=[sum(g['population'][i] for g in level['patrol_groups']) for i in range(3)]
    check(counts==POP[level['zone']],f"{level['zone']}: population groups reconcile")
    if level['zone']<4:
        for stair in level['stairs'].values():
            if stair['up'] and stair['down']:check(math.dist(stair['up'],stair['down'])*24>60,'split up/down trigger spacing exceeds two 30px radii')
        # Remove either vertical side: the other still connects both horizontal wings.
        for side in ['west','east']:
            r=next(s['rect'] for s in level['spaces'] if s['id']==side)
            reduced={c for c in walk if not blocked((c[0]*12+6,c[1]*12+6),[v*24 for v in r])}
            d=distances(nearest([42.5,41.5],reduced),reduced)
            check(nearest([42.5,19.5],reduced) in d,f"{level['zone']}: opposite side remains a route when {side} is blocked")
    level['static_walk_samples']=len(walk)

SITE=dict(name='医院室外',zone=0,size=[144,112],main_offset=[30,12],main_footprint=[32,14,80,56],service_offset=[2,20],service_footprint=[3,21,20,26],
          spawn=[72.5,104.5],extractions=[[72.5,108.5],[18.5,4.5]],
          roads=[[24,6,112,6],[24,6,6,94],[126,6,10,94],[24,92,112,8],[66,74,13,34],[112,23,14,36],[24,50,8,7],[8,17,22,4],[10,47,20,5]],
          landmarks=[dict(id='H-L01',name='红雨棚·正门',point=[72.5,72]),dict(id='H-L02',name='救护车·急诊口',point=[116,38.5]),
                     dict(id='H-L03',name='黄卷帘·后勤院',point=[13.5,48.5]),dict(id='H-L04',name='银杏·采光庭院',point=[72,42]),
                     dict(id='H-L05',name='北门·空水塔',point=[18.5,8])],
          patrol_groups=[dict(id='P0A',label='前庭与急诊长巡',population=[7,1,1],waypoints=[[42.5,94.5],[100.5,94.5],[130.5,94.5],[130.5,38.5],[116.5,38.5],[130.5,38.5]]),
                         dict(id='P0B',label='后勤外围长巡',population=[6,1,0],waypoints=[[26.5,84.5],[26.5,9.5],[90.5,9.5],[130.5,9.5],[130.5,28.5]])],
          containers=[b for b in LOOT if b['zone']==0])
SITE['environment_areas']=[dict(name='休憩花园',rect=[36,77,24,11],purpose='遮挡与外圈绕行，无恢复加成'),
                          dict(name='职工停车',rect=[87,77,30,12],purpose='车辆遮挡，停车位间留3格步行带'),
                          dict(name='暂存棚',rect=[6,61,12,10],purpose='后勤身份与外侧绕行，不新增搜尸或污染机制'),
                          dict(name='救护车临停',rect=[115,27,9,22],purpose='急诊入口身份，救护车不作为可驾驶新车型')]
SITE['obstacles']=[SITE['main_footprint'],SITE['service_footprint'],[1,20,2,28],[6,61,12,10],[36,77,4,11],[40,77,20,3],[17,7,3,3]]
SITE['obstacles'] += [[x,y,4,2] for x,y in [(91,79),(99,79),(107,79),(117,29),(117,37),(117,45)]]
SITE['obstacles'] += [[b['point'][0]-.5,b['point'][1]-.5,1,1] for b in SITE['containers']]
PORTALS=[]
def portal(a,point,b,arrival,label):PORTALS.append(dict(zone=a,point=point,to=b,arrival=arrival,label=label))
for a,b,p,q,r,s,label in [
    (0,1,[72.5,71.5],[42.5,56.5],[42.5,57],[72.5,72],'正门'),
    (0,1,[113.5,38.5],[80.5,26.5],[81,26.5],[114,38.5],'急诊门'),
    (0,1,[30.5,53.5],[3.5,41.5],[3,41.5],[30,53.5],'后勤门'),
    (0,4,[13.5,19.5],[11.5,2.5],[11.5,2],[13.5,19],'后勤楼北门'),
    (0,4,[13.5,48.5],[11.5,25.5],[11.5,26],[13.5,49],'后勤楼南门')]:
    portal(a,p,b,q,label);portal(b,r,a,s,label)
for z in [1,2]:
    for up,down,label in [([5.5,12.5],[10.5,12.5],'A梯'),([73.5,47.5],[78.5,47.5],'B梯')]:
        portal(z,up,z+1,[down[0],down[1]+1],label+'上楼')
        portal(z+1,down,z,[up[0],up[1]+1],label+'下楼')
walk_by_zone={l['zone']:navigation(l) for l in LEVELS}
site_walk=set()
for y in range(3,221):
    for x in range(3,285):
        point=(x*12+6,y*12+6)
        if not any(blocked(point,[v*24 for v in r],7) for r in SITE['obstacles']):site_walk.add((x,y))
walk_by_zone[0]=site_walk
site_dist=distances(nearest(SITE['spawn'],site_walk),site_walk)
check(len(site_dist)==len(site_walk),'site: no orphan walkable pocket behind buildings or decoration')
for target in SITE['extractions']:
    check(nearest(target,site_walk) in site_dist,'site: extraction connected to arrival')
for b in SITE['containers']:
    node=nearest([b['point'][0],b['point'][1]+1.5],site_walk)
    check(node in site_dist,'site: container approach connected '+b['id'])
for p in PORTALS:
    node=nearest(p['arrival'],walk_by_zone[p['to']])
    check(math.dist((node[0]*12+6,node[1]*12+6),(p['arrival'][0]*24,p['arrival'][1]*24))<=12,'portal arrival clear: '+p['label'])
for route in SITE['patrol_groups']:
    nodes=[nearest(p,site_walk) for p in route['waypoints']];route['navigation_path']=[]
    for a,b in zip(nodes,nodes[1:]):route['navigation_path'].extend(path_between(a,b,site_walk))
    route['one_way_path_pixels']=sum(distances(a,site_walk)[b] for a,b in zip(nodes,nodes[1:]))
    check(all(n in site_dist for n in nodes),'site: patrol connected '+route['id'])
check(len(LOOT)==28 and len({b['id'] for b in LOOT})==28,'28 unique proposed containers')
check(sum(sum(p) for p in POP.values())==88,'88 proposed actors, not runtime population')
check(len({b['pool'] for b in LOOT})==9,'nine referenced pool definitions')

BG='#edece5';INK='#253b39';COLORS={'room':'#d6dfd8','hall':'#eadfc7','corridor':'#e8d9bd','void':'#b4c8b2'}
def txt(draw,point,text,size=20,fill=INK,anchor=None):draw.text(point,text,font=font(size),fill=fill,anchor=anchor)
def render_floor(level):
    scale=17 if level['zone']<4 else 32;pad=62;header=106
    w,h=level['size'];im=Image.new('RGB',(w*scale+pad*2,h*scale+header+110),BG);d=ImageDraw.Draw(im)
    txt(d,(pad,20),level['name']+' · 医院A版 / 待审核',31)
    txt(d,(pad,64),'设计俯视图｜编号为资源点；虚线为巡逻组示意，不是玩家导航',19)
    cv=lambda p:(pad+p[0]*scale,header+p[1]*scale)
    for s in level['spaces']:
        x,y,ww,hh=s['rect'];d.rectangle([*cv((x,y)),*cv((x+ww,y+hh))],fill=COLORS[s['kind']])
    for r in level['furniture']:
        x,y,ww,hh=[v/24 for v in r];d.rectangle([*cv((x,y)),*cv((x+ww,y+hh))],fill='#8f9e98',outline='#62736f',width=1)
    if level['zone']==2:d.ellipse([*cv((39,48)),*cv((45,51))],fill='#78928b',outline=INK,width=2)
    for r in level['walls']:
        x,y,ww,hh=[v/24 for v in r];d.rectangle([*cv((x,y)),*cv((x+ww,y+hh))],fill=INK)
    for door in level['doors']:
        x,y=door['point'];r=1.5
        points=[cv((x-r,y)),cv((x+r,y))] if door['axis']=='h' else [cv((x,y-r)),cv((x,y+r))]
        d.line(points,fill='#fdfcf6',width=5)
    for n,g in enumerate(level['patrol_groups']):
        # Routing is checked using nav samples. Lines show waypoints, not exact collision paths.
        color=['#a34a3c','#4c7390','#93613d','#665a8e','#457b6a'][n%5]
        points=[cv(p) for p in g['navigation_path']]
        for a,b in zip(points,points[1:]):
            length=math.dist(a,b)
            for t in range(0,int(length),13):
                aa=t/max(1,length);bb=min(t+6,length)/max(1,length)
                d.line([(a[0]+(b[0]-a[0])*aa,a[1]+(b[1]-a[1])*aa),(a[0]+(b[0]-a[0])*bb,a[1]+(b[1]-a[1])*bb)],fill=color,width=2)
    for s in level['spaces']:
        x,y,ww,hh=s['rect']
        if s['kind']=='corridor':continue
        label=s['name'];size=19 if level['zone']<4 else 22
        txt(d,cv((x+ww/2,y+hh/2)),label,size,anchor='mm')
    for b in level['containers']:
        x,y=cv(b['point']);r=16;d.ellipse((x-r,y-r,x+r,y+r),fill='#f4c873',outline=INK,width=2);txt(d,(x,y),b['id'][1:],16,anchor='mm')
        if b['tool']:txt(d,(x+20,y-8),'锁',15)
    if level['zone']<4:
        for name,s in level['stairs'].items():
            for label,p in [('上',s['up']),('下',s['down'])]:
                if p:txt(d,cv(p),label,17,fill='#324f7a',anchor='mm')
    txt(d,(pad,im.height-82),'主环廊净宽约132px / 门洞72px / 玩家直径14px（逻辑像素）' if level['zone']<4 else '后勤楼：两端出入、6格通道；洗衣/维修/更衣/茶水各有用途',18)
    txt(d,(pad,im.height-49),'仅设计数据与静态可达检查；家具、美术、AI与真实镜头尚未进入游戏验收。',17)
    im.save(OUT/f"hospital-{level['zone']}-A.png")
    return im,scale,pad,header

def render_site():
    scale=9;pad=58;head=110;im=Image.new('RGB',(144*scale+pad*2,112*scale+head+110),BG);d=ImageDraw.Draw(im)
    cv=lambda p:(pad+p[0]*scale,head+p[1]*scale)
    txt(d,(pad,22),'第二张地图：医院 · 院区总览 A',32)
    txt(d,(pad,68),'3层主楼＋后勤楼＋室外｜红：巡逻组示意｜黄色编号：资源点',20)
    d.rectangle([*cv((1,1)),*cv((143,111))],fill='#bac8b2',outline=INK,width=3)
    for x,y,w,h in SITE['roads']:d.rectangle([*cv((x,y)),*cv((x+w,y+h))],fill='#aaa99e')
    for rect,label in [(SITE['main_footprint'],'三层医疗主楼'),(SITE['service_footprint'],'后勤楼')]:
        x,y,w,h=rect;d.rectangle([*cv((x,y)),*cv((x+w,y+h))],fill='#d4d8cf',outline=INK,width=4);txt(d,cv((x+w/2,y+h/2)),label,27,anchor='mm')
    d.rectangle([*cv((60,34)),*cv((84,50))],fill='#afc3a9',outline=INK,width=2)
    d.ellipse([*cv((69,37)),*cv((75,43))],fill='#89a17f',outline='#55705d',width=2)
    txt(d,cv((72,46)),'银杏·采光庭院',18,anchor='mm')
    for e in SITE['environment_areas']:
        x,y,w,h=e['rect'];d.rectangle([*cv((x,y)),*cv((x+w,y+h))],fill='#b4bfb4',outline='#71847b',width=1)
        txt(d,cv((x+w/2,y+h+2 if e['name']=='救护车临停' else y+h/2)),e['name'],17,anchor='mm')
    for x,y in [(91,79),(99,79),(107,79),(117,29),(117,37),(117,45)]:
        d.rounded_rectangle([*cv((x,y)),*cv((x+4,y+2))],radius=3,fill='#748888',outline=INK)
    d.rectangle([*cv((1,20)),*cv((3,48))],fill='#71847b')
    for point,axis in [((72.5,70),'h'),((112,38.5),'v'),((32,53.5),'v'),((13.5,21),'h'),((13.5,47),'h')]:
        x,y=point
        d.line([cv((x-1.5,y)),cv((x+1.5,y))] if axis=='h' else [cv((x,y-1.5)),cv((x,y+1.5))],fill='#faf5e7',width=7)
    d.rectangle([*cv((69,70.5)),*cv((76,73))],fill='#a75b4a')
    for g in SITE['patrol_groups']:
        pts=[cv(p) for p in g['navigation_path']];d.line(pts,fill='#a95043',width=3)
    for mark in SITE['landmarks']:
        if mark['id']=='H-L04':continue
        x,y=cv(mark['point']);d.ellipse((x-6,y-6,x+6,y+6),fill='#8e4738')
        if mark['id']=='H-L02':txt(d,cv((110,34)),mark['name'],17,anchor='rm')
        else:txt(d,(x+9,y+6),mark['name'],17)
    for b in SITE['containers']:
        x,y=cv(b['point']);d.ellipse((x-15,y-15,x+15,y+15),fill='#f4c873',outline=INK,width=2);txt(d,(x,y),b['id'][1:],15,anchor='mm')
    for n,p in enumerate(SITE['extractions']):
        x,y=cv(p);d.rectangle((x-16,y-12,x+16,y+12),fill='#536f61');txt(d,(x,y),'E'+str(n),16,fill='white',anchor='mm')
    txt(d,cv((78,104.5)),'初次抵达 / 南门撤离',18)
    txt(d,(pad,im.height-81),'正门：大厅进入｜东侧：急诊近路｜西侧：后勤进入｜北门：另一撤离方向',19)
    txt(d,(pad,im.height-47),'院区、敌人数、点位均为提案；道路不限制草地行走，不新增导航箭头。',18)
    im.save(OUT/'hospital-campus-A.png')

render_site()
rendered={l['zone']:render_floor(l) for l in LEVELS}
# Normal logical-camera sized crops of the plan, explicitly not engine screenshots.
sheet=Image.new('RGB',(960,620),BG);draw=ImageDraw.Draw(sheet)
txt(draw,(12,7),'1F四侧正常视窗裁剪示意（480×270逻辑像素；非游戏截图）',20)
im,scale,pad,head=rendered[1]
for n,(name,point) in enumerate([('西北 / A梯',(8,8)),('东北 / 诊室',(76,8)),('西南 / 行政',(10,52)),('东南 / B梯',(76,52))]):
    cx=pad+point[0]*scale;cy=head+point[1]*scale
    crop=im.crop((round(cx-240*scale/24),round(cy-135*scale/24),round(cx+240*scale/24),round(cy+135*scale/24))).resize((480,270))
    x=n%2*480;y=44+n//2*286;sheet.paste(crop,(x,y));txt(draw,(x+8,y+5),name,16)
sheet.save(OUT/'hospital-camera-review-A.png')
report=dict(status='design_only_unapproved',date='2026-11-16',tile_pixels=24,actor_radius=7,
            main_corridor_tiles=6,door_width_tiles=3,site=SITE,levels=LEVELS,portals=PORTALS,population=POP,
            container_count=28,checks=CHECKS,limits=['All doors treated open for connectivity. No combat simulation or measured human difficulty.',
            'Interior patrol lines follow static navigation paths with furniture; doors assumed open, no real-time door competition simulated.',
            'Campus collision/navigation verified statically with proposed footprints. Real engine movement and safe arrival patrol phases await blockout.',
            'All medical/travel pools and new map counts/points are candidates. No runtime config or assets changed.'])
assert all(hashlib.sha256((ROOT/p).read_bytes()).hexdigest()==digest for p,digest in RUNTIME_BEFORE.items())
report['runtime_hashes_unchanged']=RUNTIME_BEFORE
# Exact first-generation inclusion for the proposed medical pool, not a promised drug.
medical_points=[b for b in LOOT if b['pool']=='medical']
rates={'普通':.1,'高值':.3,'重点':1.0}
report['candidate_serum_probability_all_medical_points']=1-math.prod(1-rates[b['grade']]*.2 for b in medical_points)
(OUT/'hospital-plan-A.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print(json.dumps({'design_checks':len(CHECKS),'failed':sum(not c['ok'] for c in CHECKS),'rooms':sum(s['kind']=='room' for l in LEVELS for s in l['spaces']),'containers':len(LOOT),'population':88,'output':str(OUT)},ensure_ascii=False))
