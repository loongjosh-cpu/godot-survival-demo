"""Export hospital B and the approved third-floor patrol revision."""
from pathlib import Path
from collections import defaultdict
import json,math
ROOT=Path(__file__).resolve().parents[2];DATA=ROOT/'art-tests/expedition/data'
source=ROOT/'docs/地图/医院Demo/hospital-deployment-B.json'
d=json.loads(source.read_text(encoding='utf-8'));school=json.loads((DATA/'school_loot_rules.json').read_text(encoding='utf-8'))
def rectangles(cells):
    cells=dict(cells);result=[]
    while cells:
        x,y=min(cells,key=lambda p:(p[1],p[0]));kind=cells[x,y];w=1
        while cells.get((x+w,y))==kind:w+=1
        h=1
        while all(cells.get((xx,y+h))==kind for xx in range(x,x+w)):h+=1
        result.append((kind,[x*24,y*24,w*24,h*24]))
        for yy in range(y,y+h):
            for xx in range(x,x+w):del cells[xx,yy]
    return result
def wall_rects(walls):
    groups=defaultdict(list);result=[]
    for axis,line,k in walls:groups[axis,line].append(k)
    for (axis,line),ks in sorted(groups.items()):
        ks=sorted(ks);begin=prev=ks[0]
        for k in ks[1:]+[None]:
            if k is not None and k==prev+1:prev=k;continue
            result.append([line*24-3,begin*24,6,(prev-begin+1)*24] if axis=='v' else [begin*24,line*24-3,(prev-begin+1)*24,6])
            begin=prev=k
    return result
def contains(r,p):return r[0]<=p[0]<=r[0]+r[2] and r[1]<=p[1]<=r[1]+r[3]
levels=[];adjustments=[]
for fl in [1,2,3]:
    f=d['floors'][str(fl)];zone=8+fl;outdoors={'outside','road','porch','garden','equipment'}
    cells={(x,y):rid for x,y,rid in f['cells']};surfaces=rectangles(cells)
    def room_name(rid,rect):
        center=[(rect[0]+rect[2]/2)/24,(rect[1]+rect[3]/2)/24]
        return next((name for key,name,(x,y,x1,y1) in f['rooms'] if key==rid and x<=center[0]<x1 and y<=center[1]<y1),rid)
    rooms=[dict(id=rid,name=room_name(rid,r),rect=r,color=f['colors'][rid],kind=rid,doors=[]) for rid,r in surfaces if rid not in outdoors]
    doors=[]
    for dd in f['doors']:
        rect=[dd['line']*24-3,dd['lo']*24,6,(dd['hi']-dd['lo'])*24] if dd['axis']=='v' else [dd['lo']*24,dd['line']*24-3,(dd['hi']-dd['lo'])*24,6]
        center=[rect[0]+rect[2]/2,rect[1]+rect[3]/2];normal=[1,0] if dd['axis']=='v' else [0,1]
        chosen=None
        for sign in [1,-1]:
            p=[center[i]+sign*normal[i]*12 for i in [0,1]]
            chosen=next((i for i,r in enumerate(rooms) if contains(r['rect'],p)),None)
            if chosen is not None:break
        assert chosen is not None,dd
        r=rooms[chosen]['rect'];side=('W' if r[0]+r[2]/2>center[0] else 'E') if dd['axis']=='v' else ('N' if r[1]+r[3]/2>center[1] else 'S')
        doors.append(dict(id=dd['id'],rect=rect,room=chosen,side=side,name=dd['name']))
    patrols=[]
    for member in [m for m in d['members'] if m['floor']==fl]:
        group=next(g for g in d['groups'] if g['id']==member['group']);p=member['start'];path=group['path'][:-1]
        def segdist(i):
            a,b=path[i],path[(i+1)%len(path)];v=[b[0]-a[0],b[1]-a[1]];n=sum(k*k for k in v)
            t=max(0,min(1,sum((p[j]-a[j])*v[j] for j in [0,1])/n)) if n else 0
            return math.dist(p,[a[j]+t*v[j] for j in [0,1]])
        index=min(range(len(path)),key=segdist)
        # A sampled door-opening wait can be on the threshold in one direction.
        # Preserve the member's own route, move only to the preceding clear node.
        if any(contains([r['rect'][0]-7,r['rect'][1]-7,r['rect'][2]+14,r['rect'][3]+14],p) for r in doors):
            for back in range(len(path)):
                candidate=path[(index-back)%len(path)]
                if not any(contains([r['rect'][0]-8,r['rect'][1]-8,r['rect'][2]+16,r['rect'][3]+16],candidate) for r in doors):break
            adjustments.append(member['id']);p=candidate;index=(index-back)%len(path)
        ordered=[p]+path[index+1:]+path[:index+1]
        if math.dist(ordered[-1],p)>.01:ordered.append(p)
        ordered=[point for i,point in enumerate(ordered) if i==0 or math.dist(point,ordered[i-1])>.001]
        if math.dist(ordered[-1],ordered[0])<.001:ordered.pop()
        stops={tuple(group['path'][i]) for i in group['stops']}
        pauses={str(i):1.0 for i,point in enumerate(ordered) if tuple(point) in stops}
        patrols.append(dict(id=member['id'],kind=member['type'],points=ordered,pauses=pauses))
    if fl == 3:
        approved = json.loads((DATA/'hospital_3f_patrols.json').read_text(encoding='utf-8'))
        expected = [(route['id'], route['kind'], sorted(route['pauses'].values())) for route in patrols]
        actual = [(route['id'], route['kind'], sorted(route['pauses'].values())) for route in approved]
        if actual != expected:
            raise ValueError('The approved third-floor patrols must retain the original roster and pauses.')
        patrols = approved
    containers=[]
    for b in [b for b in d['containers'] if b['floor']==fl]:
        x,y,w,h=b['rect'];a=b['approach'];edge=[max(x,min(a[0],x+w)),max(y,min(a[1],y+h))];length=math.dist(a,edge)
        anchor=[edge[i]+(a[i]-edge[i])/length for i in [0,1]]
        containers.append(dict(design_id=b['id'],position=anchor,source_rect=b['rect']))
    walls=wall_rects(f['walls'])
    assert len(walls)+len(doors)<=128,(fl,len(walls),len(doors))
    levels.append(dict(name=f'医院{fl}F',size=[3456,2688],rooms=rooms,walls=walls,doors=doors,furniture=[dict(rect=f['rect'],kind=f['name']) for f in f['furniture']],surfaces=[dict(rect=r,color=f['colors'][rid],kind=rid) for rid,r in surfaces],containers=containers,patrols=patrols))
rules=json.loads(json.dumps(school));rules['pools'].update(d['pools']);rules['entities'].update(d['entities'])
types={'locker':'medical_cabinet','drawer':'filing_cabinet','crate':'supply_crate','toolbox':'tool_chest','pc':'computer_case','medkit':'medical_case','bag':'travel_bag','cupboard':'kitchen_cupboard'}
for b in d['containers']:
    spec=dict(entity=b['entity'],type=types[b['entity']],name=b['name'],pool=b['pool'],grade=b['grade'])
    if b['lock']:spec['required_tool']=b['lock']
    rules['points'][b['id']]=spec
rules['status']='School unchanged; hospital B approved 2026-11-17, 38 points/10 pools/8 entities.'
(DATA/'expedition_loot_rules.json').write_text(json.dumps(rules,ensure_ascii=False,indent=2),encoding='utf-8')
out=dict(status='user_approved_2026_11_17',levels=levels,stairs=[dict(s,from_zone=s['from_floor']+8,to_zone=s['to_floor']+8) for s in __import__('json').loads((ROOT/'docs/地图/医院Demo/hospital-levels-B.json').read_text(encoding='utf-8'))['stairs']],exits=d['exits'],initial_threshold_adjustments=adjustments)
(DATA/'hospital_demo.json').write_text(json.dumps(out,ensure_ascii=False,separators=(',',':')),encoding='utf-8')
print(json.dumps(dict(levels=3,doors=[len(l['doors']) for l in levels],walls=[len(l['walls']) for l in levels],rooms=[len(l['rooms']) for l in levels],threshold_adjustments=adjustments)))
