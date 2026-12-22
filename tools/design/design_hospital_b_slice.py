"""Hospital B representative slice. Design geometry, never imported by the game."""
from pathlib import Path
from collections import deque
import hashlib,json,math
from PIL import Image,ImageDraw,ImageFont

ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'docs/地图/医院Demo'
PROJ=ROOT/'tools/design/hospital_b_whitebox'
PROJ.mkdir(exist_ok=True)
T=24
COL={'clinic':'#c9b59b','pharmacy':'#baaa94','store':'#acaa97','corridor':'#d8c8b3','street':'#dfd2a2','er':'#b9ced0','garden':'#bfcbae','outside':'#d1d0be'}
rooms=[('clinic','普通诊室',[26,40,38,50]),('pharmacy','药窗工作间',[26,50,38,60]),('store','布草间',[26,60,38,68]),('corridor','旧诊廊',[38,40,46,68]),('garden','银杏院',[46,40,76,50]),('garden','院内侧道',[46,50,54,60]),('street','医疗街西段',[42,60,62,68]),('street','医疗街折段',[54,54,62,66]),('street','医疗街东段',[54,50,78,58]),('er','急诊开间',[76,40,118,68]),('outside','救护车场截段',[118,40,124,70])]
cells={}
for rid,name,(x0,y0,x1,y1) in rooms:
    for y in range(y0,y1):
        for x in range(x0,x1):cells[x,y]=rid
# Doors are geometry proposals, not new interaction rules. Openings crossing a
# study boundary are explicitly not exits/stairs or final exterior doors.
doors=[dict(id='D1',name='诊室门',axis='v',line=38,lo=43,hi=45),dict(id='D2',name='药窗间门',axis='v',line=38,lo=53,hi=55),dict(id='D3',name='布草间门',axis='v',line=38,lo=63,hi=65),dict(id='D4',name='旧楼连接门',axis='v',line=42,lo=62,hi=65),dict(id='D5',name='旧楼庭院门',axis='v',line=46,lo=44,hi=47),dict(id='D6',name='医疗街庭院门',axis='h',line=50,lo=64,hi=67),dict(id='D7',name='急诊内门',axis='v',line=76,lo=52,hi=55),dict(id='D8',name='急诊院门',axis='v',line=76,lo=44,hi=47),dict(id='D9',name='救护侧门',axis='v',line=118,lo=60,hi=64)]
# Only architecture boundaries separating owners become walls. Outdoor/outdoor
# regions have no artificial boundary. Separate segments share one wall centre.
walls=set()
def edge(axis,line,k):return (axis,line,k)
for (x,y),rid in cells.items():
    for nx,ny,axis,line,k in [(x-1,y,'v',x,y),(x+1,y,'v',x+1,y),(x,y-1,'h',y,x),(x,y+1,'h',y+1,x)]:
        other=cells.get((nx,ny))
        if other==rid or {rid,other}<={'garden','outside'}:continue
        walls.add(edge(axis,line,k))
for door in doors:
    for k in range(door['lo'],door['hi']):
        assert edge(door['axis'],door['line'],k) in walls,door
        walls.remove(edge(door['axis'],door['line'],k))
# Continuations at the north/south slice boundaries are shown in the drawing,
# but closed for this bounded collision fixture. They are not final map walls.
furniture=[('诊疗床',[28,42,31,44]),('诊疗桌',[33,46,36,48]),('药架',[27,51,29,58]),('药窗柜',[34,56,37,58]),('布草架',[27,61,29,66]),('旧廊座椅',[39,48,40,51]),('旧廊候诊椅',[44,53,45,56]),('旧廊药车',[39,55,40,57]),('转折导诊台',[56,55,59,57]),('转角窄台',[60,60,61,62]),('分诊岛',[90,51,96,54]),('分诊等候椅',[84,56,87,57]),('急诊床A',[82,42,85,44]),('急诊床B',[101,42,104,44]),('急诊床C',[110,50,113,52]),('候诊椅',[83,63,88,64]),('银杏树池',[59,42,63,46]),('院内长椅',[66,43,69,44])]
def pixelrect(r):return [r[0]*T,r[1]*T,(r[2]-r[0])*T,(r[3]-r[1])*T]
obstacles=[]
for axis,line,k in sorted(walls):
    obstacles.append([line*T-3,k*T,6,T] if axis=='v' else [k*T,line*T-3,T,6])
for name,r in furniture:obstacles.append(pixelrect(r))
def free(p,extra=()):
    if (int(p[0]//T),int(p[1]//T)) not in cells:return False
    for x,y,w,h in obstacles+list(extra):
        cx=max(x,min(p[0],x+w));cy=max(y,min(p[1],y+h))
        if (p[0]-cx)**2+(p[1]-cy)**2<7.5**2:return False
    return True
def path(start,end,forbidden=()):
    # Half-tile sample; inflate real wall/furniture rectangles by body radius.
    a=tuple(round(v/12) for v in start);b=tuple(round(v/12) for v in end)
    q=deque([a]);prev={a:None}
    while q:
        n=q.popleft()
        if n==b:break
        for dx,dy in [(1,0),(-1,0),(0,1),(0,-1)]:
            z=n[0]+dx,n[1]+dy;p=z[0]*12,z[1]*12
            if z not in prev and free(p) and cells.get((int(p[0]//T),int(p[1]//T))) not in forbidden:
                prev[z]=n;q.append(z)
    assert b in prev,(start,end,forbidden)
    points=[];n=b
    while n is not None:points.append([n[0]*12,n[1]*12]);n=prev[n]
    return points[::-1]
points={'old':[41*T,55*T],'turn':[58*T,60*T],'court':[65*T,46*T],'er':[88*T,55*T]}
routes=[dict(id='inside',forbidden=['garden','outside'],points=path(points['old'],points['er'],('garden','outside'))),dict(id='court',forbidden=['street'],points=path(points['old'],points['er'],('street',)))]
routes += [dict(id=r['id']+'_return',forbidden=r['forbidden'],points=r['points'][::-1]) for r in list(routes)]
edge_points={'west':[30*T,46*T],'north':[65*T,41*T],'south':[50*T,67*T],'east':[122*T,62*T]}
# Check usable approaches to every furniture piece, closed-door collision and
# distinct paths. These are design checks, not combat/AI/door-behaviour tests.
checks=[]
def check(name,ok):checks.append({'name':name,'passed':bool(ok)});assert ok,name
check('declared_owners',set(cells.values())==set(COL))
for name,r in furniture:
    check('furniture_in_floor:'+name,all((x,y) in cells for x in range(r[0],r[2]) for y in range(r[1],r[3])))
    check('approachable:'+name,any(free((x*12,y*12)) for x in range(r[0]*2-2,r[2]*2+3) for y in range(r[1]*2-2,r[3]*2+3) if abs(x/2-r[0])<1 or abs(x/2-r[2])<1 or abs(y/2-r[1])<1 or abs(y/2-r[3])<1))
for door in doors:
    check('door_clear:'+door['id'],all(free((door['line']*T,(k+.5)*T) if door['axis']=='v' else ((k+.5)*T,door['line']*T)) for k in range(door['lo'],door['hi'])))
check('distinct_routes',routes[0]['points']!=routes[1]['points'])
for name,p in [('island_west',[89*T,52*T]),('island_east',[97*T,52*T]),('island_north',[93*T,50*T]),('island_south',[93*T,55*T])]:
    check(name+'_reachable',len(path(points['er'],p))>0)
for n,p in points.items():check('camera_point_clear:'+n,free(p))
for n,p in edge_points.items():check('edge_point_clear:'+n,free(p))
data=dict(tile=T,radius=7,speed=90,viewport=[480,270],view_radius=240,rooms=rooms,cells=[[x,y,r] for (x,y),r in cells.items()],walls=[list(w) for w in sorted(walls)],doors=doors,furniture=[dict(name=n,rect=pixelrect(r)) for n,r in furniture],obstacles=obstacles,points=points,edge_points=edge_points,routes=routes,colors=COL,checks=checks,output_dir=str(OUT).replace('\\','/'),notes=['Independent geometry fixture; no game data edits','Door interaction/AI/combat not implemented here','4-tile concept seam widened to full 8-tile overlap','Current slice boundaries are temporary fixture walls'])
(OUT/'hospital-slice-B.json').write_text(json.dumps(data,ensure_ascii=False,indent=2),encoding='utf-8')
(PROJ/'geometry.json').write_text(json.dumps(data,ensure_ascii=False),encoding='utf-8')
font=lambda n:ImageFont.truetype('C:/Windows/Fonts/msyh.ttc',n)
im=Image.new('RGB',(1680,920),'#f0eee7');d=ImageDraw.Draw(im)
d.text((24,15),'医院B · 代表段尺度平面（设计白盒，非美术成品）',font=font(30),fill='#243e3b')
d.text((24,62),'24逻辑像素/格；角色碰撞半径7；墙厚6；未布置敌人或物资。',font=font(19),fill='#52655d')
S=16;ox=28-26*S;oy=155-40*S
cv=lambda x,y:(ox+x*S,oy+y*S)
for (x,y),rid in cells.items():d.rectangle([cv(x,y),cv(x+1,y+1)],fill=COL[rid])
for x in range(26,125):d.line([cv(x,40),cv(x,70)],fill='#a4ada155',width=1)
for y in range(40,71):d.line([cv(26,y),cv(124,y)],fill='#a4ada1',width=1)
for axis,line,k in walls:
    d.line([cv(line,k),cv(line,k+1)] if axis=='v' else [cv(k,line),cv(k+1,line)],fill='#344842',width=4)
for door in doors:
    line,lo,hi=door['line'],door['lo'],door['hi']
    a,b=(cv(line,lo),cv(line,hi)) if door['axis']=='v' else (cv(lo,line),cv(hi,line))
    d.line([a,b],fill='#b66d35',width=3)
    d.text((a[0]+3,a[1]+2),door['id'],font=font(13),fill='#7b3e21')
for name,(x,y,x1,y1) in furniture:
    d.rectangle([cv(x,y),cv(x1,y1)],fill='#74867e',outline='#344842',width=2)
    if name=='分诊岛':d.text(cv(x,y+1),name,font=font(19),fill='white')
for rid,name,p in [('a','普通诊室',(27,47)),('b','药窗间',(29,52)),('c','布草',(30,64)),('d','旧诊廊',(39,58)),('e','银杏院',(65,41)),('f','医疗街',(63,56)),('g','急诊开间',(99,57)),('h','救护车场',(119,42))]:
    d.text(cv(*p),name,font=font(18),fill='#243e3b')
for idx,(n,p) in enumerate(points.items(),1):
    x,y=cv(p[0]/T,p[1]/T);d.ellipse((x-7,y-7,x+7,y+7),fill='#ac413b');d.text((x+10,y-12),str(idx),font=font(22),fill='#ac413b')
d.text((28,675),'空间审查：房间各有归属；旧楼与连接街共墙开门；分诊岛四周可绕；院内另有两扇侧门。',font=font(20),fill='#243e3b')
d.text((28,715),'净尺寸候选：旧诊廊最窄4格（96px，墙面间90px）；医疗街8格（192px，墙面间186px）。',font=font(20),fill='#243e3b')
d.text((28,755),'D1–D3门洞48px / 净42px；D4–D8门洞72px / 净66px；D9门洞96px / 净90px。',font=font(20),fill='#243e3b')
d.text((28,795),'红点1–4为镜头检查位置，不是游戏目标标记。边界是本段截断，不代表整院外墙或撤离口。',font=font(20),fill='#243e3b')
d.text((28,835),'下一步：普通镜头下看地标、接缝和遮挡；战斗压力、巡逻窗口与资源价值留待投放阶段。',font=font(20),fill='#243e3b')
im.save(OUT/'hospital-slice-plan-B.png')
print(json.dumps({'design_checks':len(checks),'failed':0,'cells':len(cells),'route_steps':[len(r['points']) for r in routes]},ensure_ascii=False))
