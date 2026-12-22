"""Design-only landmark/patrol overlay, with isolated grid clearance checks."""
import heapq,json,math
from pathlib import Path
OLD=json.loads((Path(__file__).resolve().parents[2]/"docs/地图/学校Demo/school-demo-patrol-C.json").read_text(encoding="utf-8"))
from pathlib import Path
import draw_school_demo_b as b
a=b.a
BASE={n:getattr(a,n) for n in ['start','room','door','furniture','enemy','route','save']}
PAGES={}
FOCUS=False

def start(*args,**kw):
    global rooms,doors,obstacles,actors
    rooms=[];doors=[];obstacles=[];actors=[]
    args=tuple(v.replace('校园扩展 B','校园长巡逻 E') if isinstance(v,str) else v for v in args)
    BASE['start'](*args,**kw)
def room(x,y,w,h,*args,**kw):
    rooms.append((x,y,w,h));BASE['room'](x,y,w,h,*args,**kw)
def door(x,y,vertical=False):
    doors.append((x,y,bool(vertical)));BASE['door'](x,y,vertical)
def furniture(x,y,w,h):
    obstacles.append((x,y,w,h));BASE['furniture'](x,y,w,h)
def enemy(x,y,kind='普'): actors.append((x,y,kind))

def free(x,y,outside):
    r=.38
    if not (r<x<64-r and r<y<44-r):return False
    for bx,by,w,h in obstacles:
        if bx-r<x<bx+w+r and by-r<y<by+h+r:return False
    for bx,by,w,h in rooms:
        if outside:
            if bx-r<x<bx+w+r and by-r<y<by+h+r:return False
            continue
        for line,lo,hi,v in [(bx,by,by+h,True),(bx+w,by,by+h,True),(by,bx,bx+w,False),(by+h,bx,bx+w,False)]:
            normal,tangent=(x,y) if v else (y,x)
            if abs(normal-line)>.18+r or not lo-r<tangent<hi+r:continue
            if not any(v==dv and abs((dx if v else dy)-line)<.1 and abs(tangent-(dy if v else dx))<1.5-r for dx,dy,dv in doors):return False
    return True

def bfs_path(s,t,grid):
    q=[(0,s)];cost={s:0};parent={s:None}
    while q:
        _,u=heapq.heappop(q)
        if u==t:
            path=[]
            while u is not None:path.append((u[0]/2,u[1]/2));u=parent[u]
            return path[::-1]
        for v in [(u[0]+1,u[1]),(u[0]-1,u[1]),(u[0],u[1]+1),(u[0],u[1]-1)]:
            nc=cost[u]+1
            if v in grid and nc<cost.get(v,1e9):
                cost[v]=nc;parent[v]=u;heapq.heappush(q,(nc+abs(v[0]-t[0])+abs(v[1]-t[1]),v))
    return []

def slim(path):
    return [p for i,p in enumerate(path) if i in [0,len(path)-1] or (p[0]-path[i-1][0],p[1]-path[i-1][1])!=(path[i+1][0]-p[0],path[i+1][1]-p[1])]

def symbol(x,y,kind):
    X,Y=a.p(x,y);D=a.d
    # Shapes identify landmarks even without text and without a color-only distinction.
    if kind=='cross':
        D.rectangle((X-6,Y-17,X+6,Y+17),fill='#f0e9d5');D.rectangle((X-17,Y-6,X+17,Y+6),fill='#f0e9d5')
    elif kind=='clock':
        D.ellipse((X-20,Y-20,X+20,Y+20),fill='#eee2bc',outline='#17232c',width=3);D.line((X,Y-13,X,Y,X+10,Y+7),fill='#17232c',width=3)
    elif kind=='glass':
        D.rectangle((X-30,Y-12,X+30,Y+12),outline='#c9f3ef',width=3)
        for dx in [-18,0,18]:D.polygon([(X+dx,Y-7),(X+dx-6,Y+6),(X+dx+6,Y+6)],fill='#e7c56d')
    elif kind=='plant':
        for dx,dy in [(-15,0),(15,0),(0,-13),(0,13)]:D.ellipse((X+dx-12,Y+dy-10,X+dx+12,Y+dy+10),fill='#91b77a',outline='#233c33',width=2)
    elif kind=='portraits':
        for dx in [-22,0,22]:
            D.rectangle((X+dx-9,Y-16,X+dx+9,Y+16),outline='#d6c698',width=2)
            D.ellipse((X+dx-4,Y-10,X+dx+4,Y-2),fill='#b8b1a1')
            D.rectangle((X+dx-5,Y+1,X+dx+5,Y+10),fill='#b8b1a1')
    elif kind=='books':
        for dx in [-18,-6,6,18]:D.rectangle((X+dx,Y-16,X+dx+8,Y+16),fill='#d0bd8c',outline='#473d30',width=2)
    elif kind=='exhaust':
        for dx in [-13,13]:D.rectangle((X+dx-5,Y-25,X+dx+5,Y+10),fill='#b9c4c7',outline='#26343d',width=2)
    elif kind=='hoop':
        D.rectangle((X-25,Y-17,X+25,Y-10),fill='#e6dfcd');D.ellipse((X-13,Y-10,X+13,Y+13),outline='#e8bd7b',width=3)
    elif kind=='saw':
        D.ellipse((X-16,Y-16,X+16,Y+16),outline='#ddd2a5',width=5);D.line((X-24,Y+20,X+22,Y-23),fill='#ddd2a5',width=4)

def observation(x,y,n):
    X,Y=a.p(x,y);a.d.polygon([(X,Y-11),(X-11,Y+9),(X+11,Y+9)],outline='#f5f1de',fill='#20343e')
    a.text(X+13,Y-10,'O'+str(n),13,'#f5f1de')

def save(name):
    page='campus' if 'campus' in name else name.split('-')[2]
    outside=page=='campus'
    grid={(x,y) for x in range(1,128) for y in range(1,88) if free(x/2,y/2,outside)}
    records=[];colors={'普':'#e29185','疾':'#efc669','壮':'#c7a3eb'}
    for i,(x,y,k) in enumerate(actors):
        s=min(grid,key=lambda q:(q[0]/2-x)**2+(q[1]/2-y)**2)
        old=OLD[page]['routes'][i]['path_drawing_cells']
        oldlen=sum(math.dist(u,v) for u,v in zip(old,old[1:]))
        minimum=max(oldlen*1.35,12 if outside else 14 if k=='普' else 22 if k=='疾' else 12)
        anchors=([(21,2),(22,20),(22,36),(35,22),(46,21),(46,37),(60,22),(15,41),(35,39),(3,20)] if outside else [(20,14),(46,14),(20,32),(46,32),(32,18),(32,32),(10,14),(53,32)])
        # Hand-selected area anchors; choose a distinct excursion length per actor.
        options=[]
        for j,anchor in enumerate(anchors):
            t=min(grid,key=lambda q:((q[0]/2-anchor[0])**2+(q[1]/2-anchor[1])**2,q))
            candidate=bfs_path(s,t,grid)
            if not candidate:continue
            dist=(len(candidate)-1)/2
            if dist>=minimum:
                options.append((abs(dist-minimum)+(j-i%len(anchors))%len(anchors)*.45,candidate))
        if not options:
            for j,anchor in enumerate(anchors):
                t=min(grid,key=lambda q:((q[0]/2-anchor[0])**2+(q[1]/2-anchor[1])**2,q))
                first=bfs_path(s,t,grid)
                if not first:continue
                for anchor2 in anchors:
                    u=min(grid,key=lambda q:((q[0]/2-anchor2[0])**2+(q[1]/2-anchor2[1])**2,q))
                    second=bfs_path(t,u,grid)
                    if not second:continue
                    candidate=first+second[1:];dist=(len(candidate)-1)/2
                    if dist>=minimum:options.append((abs(dist-minimum)+j*.1,candidate))
        assert options,(page,i,minimum,'no extended route')
        path=min(options,key=lambda q:q[0])[1]
        length=(len(path)-1)/2
        assert length>=minimum
        farther={'1f':{3:(35,8),4:(55,8),6:(35,8)}}
        if i in farther.get(page,{}):
            anchor=farther[page][i]
            t=min(grid,key=lambda q:((q[0]/2-anchor[0])**2+(q[1]/2-anchor[1])**2,q))
            path=bfs_path(s,t,grid);length=(len(path)-1)/2
        assert len(path)>5,(page,i,'no patrol path')
        assert all(free(px,py,outside) for px,py in path)
        path=slim(path)
        if not FOCUS or i in [3,4,10]:
            a.line(path,colors[k],2)
            a.route=BASE['route'];a.route(path[-2:],colors[k]);a.route=lambda *args:None
            X,Y=a.p(*path[-1]);a.d.ellipse((X-5,Y-5,X+5,Y+5),fill=colors[k],outline=a.BG,width=1)
            BASE['enemy'](*path[0],k)
            a.text(*a.p(path[0][0]+.6,path[0][1]-.9),f'P{i+1:02}',12,colors[k])
        records.append({'id':f'P{i+1:02}','type':k,'mode':'往返','path_drawing_cells':path,'previous_one_way_world_cells':round(oldlen*(3 if outside else 1),1),'one_way_world_cells':round(length*(3 if outside else 1),1),'stop_candidates_seconds':[2,5] if k=='普' else [1,3] if k=='疾' else [3,6]})
    a.d.rectangle((1220,150,1640,960),fill=a.BG)
    a.note(175,'巡逻图怎么读',['P编号＝一只敌人的独立路线。','走出原驻留区，再沿线返回。','橙＝疾行，红＝普通，紫＝壮硕。','三角O＝观察候选位置，非安全区。'])
    a.note(380,'绕行机会与压力',['敌人离开门口，制造进入空当。','保留原房间结构与替代通路。','错开起始相位，避免同步堵门。','交叉线较多，时序仍需验证。'])
    if outside:
        for x,y,k in [(8,4,'exhaust'),(55,4,'hoop'),(33,15,'clock'),(7,26,'saw'),(7,36,'clock')]:symbol(x,y,k)
        obs=[(30,39),(20,23),(46,20)]
        notes=['食堂双排烟管＋卸货平台。','体育馆篮板入口＋高窗。','主楼门厅大钟＋成对门柱。','维修屋圆锯牌＋木料架。']
    else:
        f=int(page[0]);symbols={1:[(33,23,'plant'),(49,18,'cross')],2:[(29,23,'glass'),(24,5,'glass')],3:[(7,21,'books'),(29,36,'clock')],4:[(29,36,'portraits'),(50,4,'clock')]}
        for x,y,k in symbols[f]:symbol(x,y,k)
        obs=[(20,15),(46,32),(30,33)]
        notes={1:['1F 花池大厅＋医务十字。','西梯裸露管线 / 东梯玻璃砖。','先观察，再判断进维修或医务。'],2:['2F 奖杯展柜＋电脑散热机箱。','实验室门旁洗眼台轮廓。','展柜装饰贴既有家具，不堵路。'],3:['3F 借阅台＋成排立书。','走廊挂钟辅助确认楼层。','同类物件不在其他层重复成主景。'],4:['4F 校史展墙＋老式挂钟。','档案门外金属推车作局部线索。','展墙沿墙布置，不切断退路。']}[f]
    for i,q in enumerate(obs,1):observation(*q,i)
    a.note(600,'本区视觉记忆点',notes)
    a.d.rectangle((40,975,1620,1115),fill=a.BG)
    a.text(48,982,'图例：P＝敌人巡逻编号；折线往返，实点停留；O＝观察候选点；黄块＝容器；青线＝门',18)
    a.text(48,1018,'不含追击路线：发现玩家后按仇恨规则行动。停留时间/速度/回归方式尚待批准。',18)
    a.text(48,1055,'草案 E · 每条巡逻比C版至少延长35% · 仅通过隔离半格寻路检查，不代表实机视野/战斗验收',17,'#f3ca68')
    if FOCUS:
        for origin in [(20,14),(20,32)]:
            ss=min(grid,key=lambda q:((q[0]/2-origin[0])**2+(q[1]/2-origin[1])**2,q))
            tt=min(grid,key=lambda q:((q[0]/2-4)**2+(q[1]/2-28)**2,q))
            playerpath=bfs_path(ss,tt,grid);assert playerpath
            a.line(slim(playerpath),'#78e1c0',5)
        a.d.rectangle((1220,150,1640,960),fill=a.BG)
        a.note(175,'维修区绕行示意',['仅显示P04 / P05 / P11巡逻。','其他敌人仍存在，完整位置见全图。','绿色：玩家可选进入路线。','两扇走廊门提供不同接近方向。'])
        a.note(420,'观察后选择时机',['等相关敌人走离目标门口，','从另一门接近材料柜。','进屋前仍需判断其返回方向。','绿色是通行路线，不保证安全。'])
        a.note(650,'尚未通过时序验收',['需结合所有敌人的相位、','实际感知 / 门耗时 / 搜索时长，','检查空当是否足够进出。'])
    target='school-demo-bypass-1f-E.png' if FOCUS else 'school-demo-'+page+'-E.png'
    a.save=BASE['save'];a.save(target);a.save=save
    PAGES[page]={'count':len(records),'grid_step':.5,'coordinate_scale_world_cells':3 if outside else 1,'routes':records,'checks':'every route has >= 3 grid steps, stays in bounds, avoids drawn walls/furniture; outside excludes building interiors'}

def identity_sheet():
    from PIL import Image,ImageDraw
    a.im=Image.new('RGB',(1650,1120),a.BG);a.d=ImageDraw.Draw(a.im)
    a.text(40,25,'学校视觉识别设计 / 轮廓、功能、稳定地标',32)
    a.text(40,76,'本页是美术设计占位，不是正式素材；每个地点至少用两种非文字特征识别，颜色仅辅助。',18)
    cards=[('食堂','exhaust',['双排烟管＋卸货雨棚','任务描述：卸货口旁的干货柜']),('体育馆','hoop',['入口篮板＋连续高窗','任务描述：篮板入口后的器材区']),('教学楼','clock',['门厅大钟＋成对门柱','任务描述：大钟下的正门']),('维修小屋','saw',['圆锯招牌＋外侧木料架','任务描述：木料架旁的维修柜']),('一层','plant',['四叶花池＋医务十字','任务描述：花池东侧的医务室']),('二层','glass',['三角奖杯＋玻璃底座','任务描述：奖杯展柜北侧电脑室']),('三层','books',['长借阅台＋竖立图书','任务描述：借阅台后面的资料柜']),('四层','portraits',['连续肖像框＋校史陈列','任务描述：校史展廊北侧的档案室'])]
    oldx,oldy=a.OX,a.OY
    for i,(name,k,lines) in enumerate(cards):
        x=40+(i%4)*400;y=140+(i//4)*390
        a.d.rounded_rectangle((x,y,x+375,y+355),radius=12,fill='#2b3d48',outline='#63808a',width=2)
        a.text(x+20,y+18,name,25)
        a.OX=x+185;a.OY=y+118;symbol(0,0,k)
        for j,t in enumerate(lines):a.text(x+18,y+190+j*45,t,17)
        a.text(x+18,y+305,'几何轮廓＋物件组合，避免只靠颜色',15,'#c7d4d9')
    a.OX,a.OY=oldx,oldy
    a.text(40,975,'验收建议：隐藏地图文字与任务箭头，从正常镜头找建筑→辨楼层→认具体房间。',20,'#f3ca68')
    a.text(40,1020,'主地标保持稳定；任务引用既有环境，不因接任务临时刷出路标。具体任务与物资ID另行设计。',18)
    BASE['save']('school-demo-landmarks-C.png')

if __name__=='__main__':
    a.start=start;a.room=room;a.door=door;a.furniture=furniture;a.enemy=enemy;a.route=lambda *args:None
    # B lower() temporarily replaces save; intercept its original_save too.
    b.original_save=save;b.original_room=room;a.save=save
    b.lower(1);b.lower(2);b.upper(3);b.upper(4);b.campus()
    identity_sheet()
    assert {k:v['count'] for k,v in PAGES.items()}=={'1f':11,'2f':15,'3f':12,'4f':10,'campus':16}
    (a.OUT/'school-demo-patrol-E.json').write_text(json.dumps(PAGES,ensure_ascii=False,indent=2),encoding='utf-8')
    FOCUS=True;b.lower(1)
    print('5 revision E PNGs / 64 extended patrols passed clearance and length checks. Runtime untouched.')
