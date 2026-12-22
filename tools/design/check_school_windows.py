"""Approximate unalerted traversal windows, not a runtime combat simulation."""
import json,math
import draw_school_demo_d as d
a=d.a
DATA=json.loads((a.OUT/'school-demo-patrol-E.json').read_text(encoding='utf-8'))
STEP=.25

def capture(name):
    global geometry
    geometry={'rooms':list(d.rooms),'doors':list(d.doors),'furniture':list(d.obstacles)}

def profile(points,speed,wait):
    """Sample motion; budget 1.5s operation per door crossing, doors remain LOS-open."""
    result=[points[0]]
    for u,v in zip(points,points[1:]):
        distance=math.dist(u,v);n=max(1,math.ceil(distance/speed/STEP))
        for j in range(1,n+1):result.append((u[0]+(v[0]-u[0])*j/n,u[1]+(v[1]-u[1])*j/n))
        crossed=set()
        for dx,dy,vertical in geometry['doors']:
            q=dx if vertical else dy;uu=u[0] if vertical else u[1];vv=v[0] if vertical else v[1]
            if uu==vv or not min(uu,vv)<=q<max(uu,vv):continue
            t=(q-uu)/(vv-uu);cross=u[1]+(v[1]-u[1])*t if vertical else u[0]+(v[0]-u[0])*t
            if abs(cross-(dy if vertical else dx))<1.5:crossed.add((dx,dy,vertical))
        result += [v]*int(1.5/STEP)*len(crossed)
    return result+[points[-1]]*int(wait/STEP)

def los(u,v):
    # Collision-clearance LOS is conservative for narrow gaps; labels are never visibility inputs.
    n=max(1,math.ceil(math.dist(u,v)*6))
    return all(d.free(u[0]+(v[0]-u[0])*j/n,u[1]+(v[1]-u[1])*j/n,False) for j in range(n+1))

def case(grid,start,goal,finish,search):
    def snap(p):return min(grid,key=lambda q:((q[0]/2-p[0])**2+(q[1]/2-p[1])**2,q))
    inward=d.bfs_path(snap(start),snap(goal),grid);outward=d.bfs_path(snap(goal),snap(finish),grid)
    assert inward and outward
    return profile(d.slim(inward),50/24,search)+profile(d.slim(outward),50/24,0)

def windows(player,cycles,seed):
    phases=[int(((i+1)*7.3+seed*(i%4+1)*2.1)/STEP)%len(c) for i,c in enumerate(cycles)]
    valid=[]
    for departure in range(0,int(180/STEP),2):
        detected=False
        for t,p in enumerate(player):
            for i,c in enumerate(cycles):
                enemy=c[(departure+t+phases[i])%len(c)]
                if math.dist(p,enemy)<=45/24 and los(p,enemy):detected=True;break
            if detected:break
        if not detected:valid.append(round(departure*STEP,2))
    return valid,phases

if __name__=='__main__':
    a.start=d.start;a.room=d.room;a.door=d.door;a.furniture=d.furniture;a.enemy=d.enemy;a.route=lambda *args:None
    d.b.original_room=d.room;d.b.original_save=capture;a.save=capture
    results={}
    for floor in [1,2]:
        d.b.lower(floor)
        grid={(x,y) for x in range(1,128) for y in range(1,88) if d.free(x/2,y/2,False)}
        routes=DATA[f'{floor}f']['routes'];cycles=[]
        for r in routes:
            p=r['path_drawing_cells'];speed={'普':75,'疾':105,'壮':55}[r['type']]/24
            cycles.append(profile(p,speed,3)+profile(p[::-1],speed,3))
        cases={'repair':case(grid,(20,15),(4,28),(20,32),3),'clinic':case(grid,(46,32),(60,27),(46,32),3)} if floor==1 else {'computer':case(grid,(20,15),(34,13),(20,15),5)}
        best=None
        maxima={k:0 for k in cases}
        for seed in range(20):
            sample={k:windows(v,cycles,seed)[0] for k,v in cases.items()}
            for k,v in sample.items():maxima[k]=max(maxima[k],len(v))
            if all(sample.values()) and (best is None or min(map(len,sample.values()))>min(map(len,best[1].values()))):best=(seed,sample)
        blockers={k:[routes[i]['id'] for i,c in enumerate(cycles) if not windows(v,[c],0)[0]] for k,v in cases.items()}
        results[f'{floor}f']={'single_enemy_blockers':blockers,'maxima':maxima,'found_common_phase':best is not None,'phase_seed':best[0] if best else None,'cases':{k:{'duration_seconds':round(len(v)*STEP,2),'successful_departure_samples':len(best[1][k]) if best else 0,'first_departure_seconds':best[1][k][0] if best else None} for k,v in cases.items()}}
    baseline=json.loads((a.OUT/'school-demo-window-check.json').read_text(encoding='utf-8'))
    result={'baseline_D':baseline.get('baseline_D',baseline.get('results',{})),'assumptions':{'step_seconds':STEP,'horizon_seconds':180,'sneak_speed':50,'aggro_radius':45,'enemy_speeds':[75,105,55],'door_seconds':1.5,'stop_seconds':3,'search_seconds':[3,5],'scope':'unalerted, all doors LOS-open; static geometry clearance rays; no simultaneous door competition, attacks, equipment, rain, or persistent search'},'results':results}
    (a.OUT/'school-demo-window-check.json').write_text(json.dumps(result,ensure_ascii=False,indent=2),encoding='utf-8')
    print(json.dumps(result['results']))
