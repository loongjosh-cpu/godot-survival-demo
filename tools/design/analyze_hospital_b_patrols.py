"""Unalerted timing samples only: not the game's AI, door or crowd simulation."""
from bisect import bisect_right
from collections import defaultdict
import math

STEP=.25
SPEED={'normal':75,'swift':105,'brute':55}

def profile(points,speed,stops,doors,search=0):
    times=[0.];coords=[points[0]]
    for i,(a,b) in enumerate(zip(points,points[1:]),1):
        # Budget the existing 1.5s operation for each geometric threshold.
        # All doors remain LOS-open; actual door competition is not simulated.
        for d in doors:
            k=0 if d['axis']=='v' else 1;v=d['line']*24
            if a[k]==b[k] or not min(a[k],b[k])<v<=max(a[k],b[k]):continue
            t=(v-a[k])/(b[k]-a[k]);cross=a[1-k]+t*(b[1-k]-a[1-k])
            if d['lo']*24<=cross<=d['hi']*24:
                times.append(times[-1]+1.5);coords.append(a)
        times.append(times[-1]+math.dist(a,b)/speed);coords.append(b)
        if i in stops:times.append(times[-1]+stops[i]);coords.append(b)
    if search:times.append(times[-1]+search);coords.append(points[-1])
    result=[]
    for i in range(max(1,math.ceil(times[-1]/STEP))):
        t=min(i*STEP,times[-1]);j=min(len(times)-2,max(0,bisect_right(times,t)-1))
        fraction=(t-times[j])/max(.00001,times[j+1]-times[j])
        result.append([coords[j][0]+fraction*(coords[j+1][0]-coords[j][0]),coords[j][1]+fraction*(coords[j+1][1]-coords[j][1])])
    return result

def evaluate(data,path):
    floors=data['floors'];groups=data['groups'];members=[];occupied=[]
    for g in groups:
        for j,kind in enumerate(g['types']):
            cycle=profile(g['path'],SPEED[kind],{i:g['stop_seconds'] for i in g['stops']},floors[g['floor']]['doors'])
            phase=(.119*int(g['id'][1:])+j/len(g['types']))%1
            found=False
            for attempt in range(len(cycle)):
                offset=(int(phase*len(cycle))+attempt*7)%len(cycle);p=cycle[offset]
                if any(fl==g['floor'] and math.dist(p,q)<28 for fl,q in occupied):continue
                if g['floor']==1 and any(math.dist(p,e['point'])<(160 if e['id']=='E0' else 120) for e in data['exits']):continue
                if any(math.dist(p,s['point'])<40 for s in floors[g['floor']]['stairs']):continue
                found=True;break
            assert found,g['id']
            occupied.append((g['floor'],p))
            members.append(dict(id=f"{g['id']}-{j+1}",group=g['id'],floor=g['floor'],type=kind,phase_index=offset,start=p,cycle_seconds=len(cycle)*STEP,_cycle=cycle))

    def intersects(a,b,r):
        lo,hi=0.,1.
        for k in [0,1]:
            delta=b[k]-a[k];start=r[k];end=r[k]+r[k+2]
            if abs(delta)<1e-9:
                if not start<=a[k]<=end:return False
            else:
                u,v=(start-a[k])/delta,(end-a[k])/delta
                if u>v:u,v=v,u
                lo=max(lo,u);hi=min(hi,v)
                if lo>hi:return False
        return True
    buckets={}
    for fl,d in floors.items():
        bs=defaultdict(list)
        for idx,r in enumerate(d['obstacles']):
            for x in range(math.floor(r[0]/96),math.floor((r[0]+r[2])/96)+1):
                for y in range(math.floor(r[1]/96),math.floor((r[1]+r[3])/96)+1):bs[x,y].append(idx)
        buckets[fl]=bs
    def visible(fl,a,b):
        indices=set()
        for x in range(math.floor(min(a[0],b[0])/96),math.floor(max(a[0],b[0])/96)+1):
            for y in range(math.floor(min(a[1],b[1])/96),math.floor(max(a[1],b[1])/96)+1):indices.update(buckets[fl].get((x,y),()))
        return not any(intersects(a,b,floors[fl]['obstacles'][i]) for i in indices)
    cases=[]
    for name,fl,start,hid in [('旧楼普通医药',1,[41*24,52*24],'H01'),('维修材料',1,[17*24,37*24],'H17'),('病房个人用品',2,[69*24,23*24],'H27'),('三层重点医疗柜',3,[102*24,17*24],'H34')]:
        box=next(b for b in data['containers'] if b['id']==hid)
        inward=profile(path(fl,start,box['approach']),50,{},floors[fl]['doors'],box['search_seconds'])
        outward=profile(path(fl,box['approach'],start),50,{},floors[fl]['doors'])
        player=inward+outward;actors=[m for m in members if m['floor']==fl];good=[]
        for departure in range(241):
            detected=False
            for i,p in enumerate(player):
                for m in actors:
                    e=m['_cycle'][(departure*4+i+m['phase_index'])%len(m['_cycle'])]
                    if (p[0]-e[0])**2+(p[1]-e[1])**2<=45**2 and visible(fl,e,p):detected=True;break
                if detected:break
            if not detected:good.append(departure)
        cases.append(dict(name=name,floor=fl,container=hid,duration_seconds=len(player)*STEP,successful_departure_samples=len(good),first_departure_seconds=good[0] if good else None,departures=good))
    summary=dict(step_seconds=STEP,horizon_seconds=240,departures_sampled=241,player_speed=50,aggro_radius=45,enemy_speed=SPEED,door_operation_seconds=1.5,stop_seconds=1,cases=cases,limitations=['Only unalerted full in-search-out probes; not waiting safely beforehand','All doors LOS-open, per-crossing time budget; no real door ownership/closing','No AI alert/search, damage, crowds, visibility renderer, gear or weather','One fixed initial phase; no phase optimization to force success','These are samples, not probabilities or guaranteed stealth clears'])
    return [{k:v for k,v in m.items() if k!='_cycle'} for m in members],summary
