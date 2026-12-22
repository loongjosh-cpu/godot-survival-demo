"""Isolated design diagrams and stealth timing approximation, no game imports."""
import json, math
from pathlib import Path
import draw_school_demo_d as d
a=d.a
OUT=a.OUT

def annex(kind):
    gym=kind=='gym'
    a.start('学校 / '+('体育馆内部提案' if gym else '食堂内部提案'),
            '双入口、功能分区与移动巡逻 · 家具/资源/敌人数均为新细化提案 · 正式代码未改')
    d.rooms=[];d.doors=[];d.obstacles=[];d.actors=[]
    if not gym:
        for r in [(8,2,45,13,'后厨','灶台 / 排烟 / 备餐'),(8,19,30,22,'就餐大厅','成排餐桌 / 主入口'),(42,19,11,10,'干货库','S02 耐储干货'),(42,29,11,12,'洗消间','水池 / 周转箱')]:d.room(*r)
        for q in [(24,15,0),(24,19,0),(38,25,1),(42,24,1),(47,29,0),(42,35,1),(35,41,0),(53,20,1)]:d.door(*q)
        for q in [(12,5,13,2),(32,5,14,2),(12,10,8,2),(14,24,6,2),(26,24,6,2),(14,31,6,2),(26,31,6,2),(44,20,6,1),(44,26,6,1),(45,33,5,2)]:d.furniture(*q)
        a.item(12,36,'S01');a.item(49,24,'S02')
        routes=[[(10,27),(10,37),(24,37),(24,21),(24,16),(40,16)],[(34,27),(34,21),(24,21),(24,14),(28,14),(28,8),(39,8)],[(47,23),(43,24),(40,24),(40,35),(36,35)]]
        obs=[(30,39),(40,18)]
        notes=['主门进入就餐厅，侧门接干货库。','餐桌打断视线，留外圈通路。','2普通＋1疾行只作候选。','可等巡逻离开后接近食品点。']
        kinds=['普','普','疾']
    else:
        # 0.8 drawing cells / world cell: outer size remains 42 x 48 world cells.
        for r in [(15,2,33.6,25.6,'运动大厅','篮板 / 场线 / 看台'),(15,31.6,16,8.8,'器材室','S03 布料 / 运动用品'),(31,31.6,17.6,8.8,'设施维护间','S04 维护零件')]:d.room(*r)
        for q in [(15,23.6,1),(25,27.6,0),(23,31.6,0),(40,31.6,0),(31,36,1),(31.8,40.4,0)]:d.door(*q)
        for q in [(18,5,4,16),(43,5,3,16),(20,34,6,2),(35,34,8,2),(18,24,3,1)]:d.furniture(*q)
        a.line([(25,7),(40,7),(40,23),(25,23),(25,7)],'#98b6b3',2)
        d.symbol(32,5,'hoop');a.item(19,38,'S03');a.item(44,38,'S04')
        routes=[[(25,12),(25,24),(25,29.5),(23,29.5),(23,38)],[(40,20),(40,25),(25,25),(25,12)],[(43,37),(33,38),(33,36),(29,36),(29,38)],[(29,10),(39,10),(39,24),(25,24),(25,29.5),(40,29.5)]]
        obs=[(17,22),(27,30)]
        notes=['西门进运动厅，南门接后部通道。','看台遮挡＋球场开阔空间形成反差。','2普通＋1疾行＋1壮硕为候选。','两间器材区相连，可换入口。']
        kinds=['普','普','壮','疾']
    # Repair each hand-authored leg using collected geometry, do not draw through walls.
    bounds=(15,2,48.6,40.4) if gym else (8,2,53,41)
    marker_points=[(19,38),(44,38)] if gym else [(12,36),(49,24)]
    scale=30 if gym else 24
    def clears_container(x,y):
        return not any(abs(x-cx)<12/scale+.38 and cy-10/scale-.38<y<cy+.38 for cx,cy in marker_points)
    grid={(x,y) for x in range(1,128) for y in range(1,88) if bounds[0]+.38<x/2<bounds[2]-.38 and bounds[1]+.38<y/2<bounds[3]-.38 and d.free(x/2,y/2,False) and clears_container(x/2,y/2)}
    results=[]
    for i,(route,k) in enumerate(zip(routes,kinds)):
        full=[]
        for u,v in zip(route,route[1:]):
            ss=min(grid,key=lambda q:(q[0]/2-u[0])**2+(q[1]/2-u[1])**2)
            tt=min(grid,key=lambda q:(q[0]/2-v[0])**2+(q[1]/2-v[1])**2)
            leg=d.bfs_path(ss,tt,grid);assert leg,(kind,i,u,v)
            full+=leg if not full else leg[1:]
        assert all(d.free(*q,False) for q in full)
        path=d.slim(full);color={'普':'#e29185','疾':'#efc669','壮':'#c7a3eb'}[k]
        a.line(path,color,3);d.BASE['enemy'](*path[0],k)
        a.text(*a.p(path[0][0]+.8,path[0][1]),f'P{i+1:02}',13,color)
        X,Y=a.p(*path[-1]);a.d.ellipse((X-5,Y-5,X+5,Y+5),fill=color)
        results.append({'id':f'P{i+1:02}','type':k,'path_drawing_cells':path})
    for i,q in enumerate(obs,1):d.observation(*q,i)
    a.d.rectangle([a.p(bounds[0],bounds[1]),a.p(bounds[2],bounds[3])],outline=a.WALL,width=4)
    if gym:d.door(15,23.6,True);d.door(31.8,40.4)
    else:d.door(35,41);d.door(53,20,True)
    a.d.rectangle((1220,150,1645,960),fill=a.BG)
    a.note(175,'功能与路线',notes)
    a.note(410,'资源与范围',['每栋仍只2处资源，不追加宝箱。','巡逻离开资源点，再沿线返回。','时序与整校园覆盖待继续验证。'])
    a.note(650,'尺度与入口',['外包络对应校园B/D的建筑占地。','食堂：45×39世界格。','体育馆：42×48世界格，','本图绘图格＝1.25世界格。' if gym else '本图绘图格＝1世界格。'])
    a.d.rectangle((40,975,1620,1110),fill=a.BG)
    a.text(48,985,'红＝普通巡逻；橙＝疾行巡逻；紫＝壮硕；黄块＝资源；O＝观察候选点，不是安全区。',18)
    a.text(48,1030,'隔离设计：门洞/家具避让检查通过；不代表实际视野、开门时序或战斗平衡已验收。',18,'#f3ca68')
    d.BASE['save']('school-demo-'+kind+'-E.png')
    return {'rooms':d.rooms,'doors':d.doors,'furniture':d.obstacles,'routes':results,'world_scale':1.25 if gym else 1}

if __name__=='__main__':
    result={k:annex(k) for k in ['canteen','gym']}
    (OUT/'school-demo-annex-E.json').write_text(json.dumps(result,ensure_ascii=False,indent=2),encoding='utf-8')
    print('2 annex diagrams / 7 patrol geometries verified; runtime untouched.')
