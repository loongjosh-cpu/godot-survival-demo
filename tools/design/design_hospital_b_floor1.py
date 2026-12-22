"""Expand the accepted hospital B slice into a first-floor design fixture.

No game runtime data is imported or modified. New rooms and dimensions remain
design proposals; movement/camera constants come from the accepted slice.
"""
from pathlib import Path
from collections import deque
import json, math, hashlib
from PIL import Image, ImageDraw, ImageFont

ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'docs/地图/医院Demo'
BASE=json.loads((OUT/'hospital-slice-B.json').read_text(encoding='utf-8'))
RUNTIME=list((ROOT/'art-tests').rglob('*.gd'))+list((ROOT/'art-tests').rglob('*.json'))+list((ROOT/'art-tests').rglob('*.tscn'))+[ROOT/'art-tests/project.godot']
BEFORE={str(p):hashlib.sha256(p.read_bytes()).hexdigest() for p in RUNTIME}
T=24;W=144;H=112
COL=dict(BASE['colors'],outside='#bfc6b1',road='#beb9a9',porch='#c9b699',lobby='#d4bda1',office='#bbad98',procedure='#bdc7be',stairA='#aea68c',northlink='#d8cca5',lab='#c0cbd0',imaging='#a8bbc5',wardhall='#becbbb',observation='#b5c3b3',nursing='#adc0b7',prep='#b9c5be',treatment='#b4c4c1',stairB='#a3b6b3',stairC='#a1b2aa',servicehall='#ada99d',linen='#b9b1a1',maintenance='#a49f91')
COL['equipment']='#b6bbaa'
OUTDOOR={'garden','outside','road','porch','equipment'}
cells={(x,y):'outside' for y in range(H) for x in range(W)}
def stamp(rid,r):
    x0,y0,x1,y1=r
    for y in range(y0,y1):
        for x in range(x0,x1):cells[x,y]=rid
def road(points,width):
    for (x,y) in list(cells):
        for a,b in zip(points,points[1:]):
            dx,dy=b[0]-a[0],b[1]-a[1]
            t=max(0,min(1,((x+.5-a[0])*dx+(y+.5-a[1])*dy)/(dx*dx+dy*dy)))
            if math.dist((x+.5,y+.5),(a[0]+t*dx,a[1]+t*dy))<=width/2:
                cells[x,y]='road';break
roads=[('南街',[(6,103),(60,103),(75,95),(121,95),(138,82)],8),('门诊入口步道',[(50,103),(50,86)],6),('急诊接近道',[(138,82),(137,76)],8),('救护回转道',[(122,48),(132,48),(138,56),(138,70),(132,78),(124,76),(122,68),(122,60),(122,48)],6),('后勤北路',[(12,6),(12,11),(26,10),(40,10),(52,16),(58,16)],6),('后勤连院路',[(18,36),(40,36)],4)]
for _,pts,width in roads:road(pts,width)
rooms=[r for r in BASE['rooms'] if r[0]!='outside']
for rid,name,r in rooms:stamp(rid,r)
newrooms=[
 ('equipment','设备维护院',[80,26,98,40]),('equipment','设备院接颈',[76,38,80,40]),
 ('northlink','北检查连接廊',[40,34,76,40]),
 ('lab','检验室',[46,22,56,34]),('imaging','影像检查室',[56,22,66,34]),
 ('wardhall','新楼公共廊',[66,18,106,26]),('wardhall','新楼东廊',[98,26,106,40]),
 ('observation','短时留观室',[66,8,84,18]),('nursing','护理工作站',[84,8,102,18]),('prep','护理准备间',[102,8,118,18]),
 ('treatment','急诊处置室',[106,28,118,40]),('stairB','新楼楼梯B',[106,18,118,28]),('stairC','后勤楼梯C',[66,26,80,38]),
 ('lobby','门诊前厅',[38,68,58,82]),('office','挂号档案后室',[26,68,38,82]),('stairA','旧楼楼梯A',[58,68,68,74]),('procedure','普通处置室',[58,74,68,82]),
 ('porch','红雨棚入口',[42,82,58,90]),
 ('servicehall','后勤过厅',[12,14,20,42]),('linen','布草库房',[4,14,12,28]),('maintenance','维修工作间',[4,28,12,42])]
rooms+=newrooms
for rid,name,r in newrooms:stamp(rid,r)
doors=list(BASE['doors'])
def door(name,axis,line,lo,hi):doors.append(dict(id='N'+str(len(doors)-8),name=name,axis=axis,line=line,lo=lo,hi=hi))
for args in [
 ('门诊正门','h',82,47,51),('旧廊前厅门','h',68,38,41),('医疗街前厅门','h',68,48,52),('挂号后室门','v',38,74,77),('普通处置门','v',58,76,79),
 ('旧廊北连接门','h',40,41,44),('检验室门','h',34,49,52),('影像室门','h',34,59,62),('C梯南门','h',38,70,73),('C梯北门','h',26,71,74),
 ('留观门','h',18,72,75),('护理站门','h',18,89,92),('准备间门','h',18,103,106),('B梯门','v',106,21,24),('急诊处置门','v',106,32,35),('新楼急诊连接门','h',40,100,104),
 ('检查廊庭院门','h',40,65,68),('检查廊后勤侧门','v',40,35,38),('后勤院门','v',20,34,37),('布草库门','v',12,20,23),('维修间门','v',12,33,36),('后勤北门','h',14,15,18),('A梯门','v',58,70,73),('设备维护院门','h',40,86,90)]:door(*args)
walls=set()
for (x,y),rid in cells.items():
    for nx,ny,axis,line,k in [(x-1,y,'v',x,y),(x+1,y,'v',x+1,y),(x,y-1,'h',y,x),(x,y+1,'h',y+1,x)]:
        other=cells.get((nx,ny))
        if other==rid or (rid in OUTDOOR and other in OUTDOOR):continue
        if other is None:continue # Bounds are separate fixture colliders.
        walls.add((axis,line,k))
for d in doors:
    for k in range(d['lo'],d['hi']):
        assert (d['axis'],d['line'],k) in walls,d
        walls.remove((d['axis'],d['line'],k))
furniture=list(BASE['furniture'])
def furn(name,r):furniture.append(dict(name=name,rect=[r[0]*T,r[1]*T,(r[2]-r[0])*T,(r[3]-r[1])*T]))
for args in [('挂号台',[40,78,45,80]),('前厅候诊椅',[53,71,54,75]),('入口花池',[44,85,46,88]),('旧楼梯踏步',[63,69,67,73]),('档案柜',[27,69,29,76]),('档案桌',[31,78,35,80]),('处置床',[61,77,64,79]),('检查廊座椅',[54,35,58,36]),('检验台',[47,23,49,29]),('检验桌',[52,25,54,28]),('影像检查床',[59,25,62,27]),('影像操作台',[63,29,65,31]),('后勤梯踏步',[76,28,79,36]),('新楼梯踏步',[113,20,117,26]),('护理岛台',[89,11,95,14]),('留观床1',[68,10,71,12]),('留观床2',[75,10,78,12]),('护理药柜',[104,9,106,14]),('护理备品柜',[113,9,116,12]),('急诊处置床',[109,30,112,32]),('布草库架',[5,15,7,24]),('维修台',[5,30,8,32]),('维修柜',[5,36,7,40]),('救护车',[120,56,125,58]),('停放车辆',[127,72,131,74]),('回转岛树池',[129,60,132,64]),('入口路边树池',[64,89,68,93]),('设备机组',[84,30,90,33])]:furn(*args)
obstacles=[]
for axis,line,k in sorted(walls):obstacles.append([line*T-3,k*T,6,T] if axis=='v' else [k*T,line*T-3,T,6])
obstacles += [f['rect'] for f in furniture]
obstacles += [[-24,-24,24,(H+2)*T],[W*T,-24,24,(H+2)*T],[-24,-24,(W+2)*T,24],[-24,H*T,(W+2)*T,24]]
# Precompute radius-inflated half-tile samples; routes cannot cross a wall by
# sampling just its centre and are independent of camera zoom.
blocked=set()
for x,y,w,h in obstacles:
    for nx in range(math.floor((x-8)/12),math.ceil((x+w+8)/12)+1):
        for ny in range(math.floor((y-8)/12),math.ceil((y+h+8)/12)+1):
            cx=max(x,min(nx*12,x+w));cy=max(y,min(ny*12,y+h))
            if (nx*12-cx)**2+(ny*12-cy)**2<7.5**2:blocked.add((nx,ny))
def free(n):return n not in blocked and 0<=n[0]<W*2 and 0<=n[1]<H*2
def sample(p):return tuple(round(v/12) for v in p)
def flood(a,forbidden=()):
    q=deque([a]);prev={a:None}
    while q:
        n=q.popleft()
        for dx,dy in [(1,0),(-1,0),(0,1),(0,-1)]:
            z=n[0]+dx,n[1]+dy
            if z not in prev and free(z) and cells.get((z[0]//2,z[1]//2)) not in forbidden:
                prev[z]=n;q.append(z)
    return prev
def path(a,b,forbidden=()):
    a,b=sample(a),sample(b);prev=flood(a,forbidden);assert b in prev,(a,b,forbidden)
    pts=[];n=b
    while n is not None:pts.append([n[0]*12,n[1]*12]);n=prev[n]
    return pts[::-1]
points=dict(BASE['points'],entry=[50*T,80*T],northlink=[63*T,37*T],yard=[128*T,66*T],ward=[100*T,23*T])
edges={'west':[6*T,35*T],'north':[90*T,9*T],'south':[50*T,101*T],'east':[139*T,65*T]}
routes=list(BASE['routes'])
for name,a,b,ban in [('entry_north','entry','northlink',('outside','road','porch','garden')),('north_ward','northlink','ward',('outside','road','porch','garden')),('ward_er','ward','er',('outside','road','porch','garden')),('entry_yard','entry','yard',('clinic','pharmacy','store','corridor','street','er','northlink','lab','imaging','wardhall','observation','nursing','prep','treatment','stairA','stairB','stairC','office','procedure','servicehall','linen','maintenance'))]:
    pp=path(points[a],points[b],ban)
    routes += [dict(id=name,forbidden=ban,points=pp),dict(id=name+'_return',forbidden=ban,points=pp[::-1])]
checks=[]
def check(n,ok):checks.append(dict(name=n,passed=bool(ok)));assert ok,n
check('full_canvas_owned',len(cells)==W*H)
reachable=flood(sample(points['old']))
check('accepted_slice_cells_preserved',all(cells[x,y]==rid for x,y,rid in BASE['cells'] if rid!='outside'))
check('accepted_slice_doors_preserved',doors[:len(BASE['doors'])]==BASE['doors'])
check('accepted_slice_furniture_preserved',furniture[:len(BASE['furniture'])]==BASE['furniture'])
check('all_free_samples_connected',all((x,y) in reachable for y in range(H*2) for x in range(W*2) if free((x,y))))
for rid,name,r in rooms:
    if rid in OUTDOOR:continue
    check('room_reachable:'+name,any((x,y) in reachable for x in range(r[0]*2+1,r[2]*2) for y in range(r[1]*2+1,r[3]*2) if cells.get((x//2,y//2))==rid))
for f in furniture:
    x,y,w,h=f['rect']
    check('furniture_in_bounds:'+f['name'],0<=x<x+w<=W*T and 0<=y<y+h<=H*T)
    check('furniture_approachable:'+f['name'],any((nx,ny) in reachable for nx in range(int(x//12)-2,int((x+w)//12)+3) for ny in range(int(y//12)-2,int((y+h)//12)+3) if nx*12<x or nx*12>x+w or ny*12<y or ny*12>y+h))
for d in doors:
    check('door_clear:'+d['id'],all(free(sample((d['line']*T,(k+.5)*T) if d['axis']=='v' else ((k+.5)*T,d['line']*T))) for k in range(d['lo'],d['hi'])))
for name,p in dict(points,**edges).items():check('camera_clear:'+name,free(sample(p)))
for name,p in [('A',[60*T,71*T]),('B',[109*T,23*T]),('C',[72*T,31*T])]:check('stair_landing_reachable:'+name,sample(p) in reachable)
check('runtime_hashes_unchanged',all(hashlib.sha256(Path(p).read_bytes()).hexdigest()==h for p,h in BEFORE.items()))
data=dict(BASE,rooms=rooms,cells=[[x,y,r] for (x,y),r in cells.items()],walls=[list(w) for w in sorted(walls)],doors=doors,furniture=furniture,obstacles=obstacles,points=points,edge_points=edges,routes=routes,colors=COL,checks=checks,prefix='hospital-floor1',capture_order=['entry','northlink','yard','ward','west','north','south','east'],bounds=[W,H],roads=roads,notes=['Design-only first floor; no game code/data changed','Accepted slice preserved; expanded courtyard remains open air','Outdoor lawn and roads are traversable; no rectangular perimeter road','Stairs are landing geometry placeholders, not transitions; floors2/3 pending','No enemy, loot or exit trigger implemented'])
(OUT/'hospital-floor1-B.json').write_text(json.dumps(data,ensure_ascii=False,indent=2),encoding='utf-8')
(ROOT/'tools/design/hospital_b_whitebox/geometry-floor1.json').write_text(json.dumps(data,ensure_ascii=False),encoding='utf-8')
# Full-floor presentation. Ordinary rooms are orthogonal; the combined wings,
# entrance recess, outdoor court and traffic loop provide the overall identity.
S=10;ox=32;oy=125
cv=lambda x,y:(ox+x*S,oy+y*S)
im=Image.new('RGB',(1640,1450),'#f0eee7');d=ImageDraw.Draw(im)
font=lambda n:ImageFont.truetype('C:/Windows/Fonts/msyh.ttc',n)
def text(p,s,n=18,c='#243e3b'):d.text(p,s,font=font(n),fill=c)
text((32,20),'医院B · 一层房间与院区衔接（设计候选）',32)
text((32,70),'旧门诊 → 折线医疗街 → 急诊；北检查廊连接新楼；庭院与救护车场另有走法。',20)
for (x,y),rid in cells.items():d.rectangle([cv(x,y),cv(x+1,y+1)],fill=COL[rid])
for axis,line,k in walls:d.line([cv(line,k),cv(line,k+1)] if axis=='v' else [cv(k,line),cv(k+1,line)],fill='#344842',width=3)
for dd in doors:
    axis,line,lo,hi=dd['axis'],dd['line'],dd['lo'],dd['hi']
    d.line([cv(line,lo),cv(line,hi)] if axis=='v' else [cv(lo,line),cv(hi,line)],fill='#aa6033',width=3)
for f in furniture:
    x,y,w,h=f['rect'];box=[cv(x/T,y/T),cv((x+w)/T,(y+h)/T)]
    d.rectangle(box,fill='#718379',outline='#344842')
    if '树池' in f['name']:d.ellipse(box,fill='#b0ac62',outline='#667b54')
for p,s,n in [((28,45),'诊室',15),((28,54),'药窗间',15),((28,64),'布草',15),((39,59),'旧廊',14),((39,74),'前厅',17),((27,78),'档案',14),((59,79),'处置',14),((60,70),'A梯',15),((45,86),'红雨棚',16),((61,48),'银杏院',18),((62,55),'医疗街',16),((97,60),'急诊开间',19),((121,82),'救护车回转场',17),((47,30),'检验',15),((57,30),'影像',15),((46,37),'北检查连接廊',15),((68,14),'留观室',16),((85,15),'护理站',16),((103,15),'准备间',15),((107,36),'急诊处置',13),((108,23),'B梯',16),((69,30),'C梯',16),((98,30),'东廊',13),((83,35),'设备维护院',14),((5,25),'布草库',14),((5,38),'维修',14),((14,28),'后勤',14),((47,104),'南街 / 入口方向',17),((5,6),'北后勤方向',16)]:text(cv(*p),s,n)
text((1490,132),'北 ↑',22)
text((1490,184),'24px/格',16)
text((32,1280),'保留：代表段9门与原家具；新增：前厅、检查支线、新楼首层、三处梯厅、后勤房与室外车道。',19)
text((32,1320),'褐线为门洞；家具是尺寸占位。道路不提供导航箭头；未配置敌人、物资、撤离触发或任务。',19)
text((32,1360),'本图只展示一层；二/三层及楼梯上下入口仍待细化。可走不等于已验证潜行、战斗与最终美术。',19)
im.save(OUT/'hospital-floor1-plan-B.png')
print(json.dumps(dict(design_checks=len(checks),failed=0,doors=len(doors),furniture=len(furniture),routes=len(routes),runtime_unchanged=True)))
