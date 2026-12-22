"""Export E discussion geometry into a dedicated runtime dataset. No loot balancing."""
import json
from pathlib import Path
import draw_school_demo_e as d
a=d.a
ROOT=Path(__file__).resolve().parents[2]
patrol=json.loads((a.OUT/'school-demo-patrol-E.json').read_text(encoding='utf-8'))
annex=json.loads((a.OUT/'school-demo-annex-E.json').read_text(encoding='utf-8'))
levels=[];items=[]
original_room=d.BASE['room'];original_item=a.item

def record_room(x,y,w,h,name,sub,*args,**kw):
    labels.append((name,sub))
    d.room(x,y,w,h,name,sub,*args,**kw)
def record_item(x,y,id):items.append((id,x,y));original_item(x,y,id)

def geometry(name,rooms,doors,furniture,scale,size,labels,routes):
    # Coalesce shared collinear walls, then subtract all matching door apertures.
    axes={}
    left=min(r[0] for r in rooms);top=min(r[1] for r in rooms)
    right=max(r[0]+r[2] for r in rooms);bottom=max(r[1]+r[3] for r in rooms)
    shell=(left,top,right-left,bottom-top)
    for x,y,w,h in rooms+[shell]:
        for vertical,line,lo,hi in [(True,x,y,y+h),(True,x+w,y,y+h),(False,y,x,x+w),(False,y+h,x,x+w)]:
            axes.setdefault((vertical,round(line,4)),[]).append((lo,hi))
    walls=[];specs=[]
    for (vertical,line),spans in axes.items():
        merged=[]
        for lo,hi in sorted(spans):
            if merged and lo<=merged[-1][1]+.001:merged[-1][1]=max(hi,merged[-1][1])
            else:merged.append([lo,hi])
        gaps=[(dy-1.5,dy+1.5) if vertical else (dx-1.5,dx+1.5) for dx,dy,v in doors if v==vertical and abs((dx if vertical else dy)-line)<.01]
        for lo,hi in merged:
            pieces=[(lo,hi)]
            for gl,gh in gaps:
                out=[]
                for pl,ph in pieces:
                    if gh<=pl or gl>=ph:out.append((pl,ph));continue
                    if gl>pl:out.append((pl,gl))
                    if gh<ph:out.append((gh,ph))
                pieces=out
            for lo2,hi2 in pieces:
                walls.append([line*scale-6,lo2*scale,12,(hi2-lo2)*scale] if vertical else [lo2*scale,line*scale-6,(hi2-lo2)*scale,12])
    for dx,dy,v in doors:
        # Exterior transitions use portals; only doors on actual room boundaries are physical doors.
        owner=next((i for i,(x,y,w,h) in enumerate(rooms) if ((abs(dx-x)<.01 or abs(dx-x-w)<.01) and y-.01<=dy<=y+h+.01) if v),None) if v else next((i for i,(x,y,w,h) in enumerate(rooms) if (abs(dy-y)<.01 or abs(dy-y-h)<.01) and x-.01<=dx<=x+w+.01),None)
        if owner is None:continue
        x,y,w,h=rooms[owner]
        side=('W' if abs(dx-x)<.01 else 'E') if v else ('N' if abs(dy-y)<.01 else 'S')
        rect=[dx*scale-6,(dy-1.5)*scale,12,3*scale] if v else [(dx-1.5)*scale,dy*scale-6,3*scale,12]
        if rect not in [q['rect'] for q in specs]:specs.append({'room':owner,'side':side,'rect':rect})
    return {'name':name,'size':size,'rooms':[{'name':labels[i][0],'rect':[x*scale,y*scale,w*scale,h*scale],'kind':'demo','doors':[],'color':'4e605d'} for i,(x,y,w,h) in enumerate(rooms)],'walls':walls,'furniture':[{'rect':[x*scale,y*scale,w*scale,h*scale],'kind':'bench'} for x,y,w,h in furniture],'doors':specs,'patrols':[{'id':r['id'],'kind':{'普':'normal','疾':'swift','壮':'brute'}[r['type']],'points':[[x*scale,y*scale] for x,y in r['path_drawing_cells']]} for r in routes]}

def capture(name):
    key='campus' if 'campus' in name else name.split('-')[2]
    scale=72 if key=='campus' else 24
    level=geometry('校园室外' if key=='campus' else '教学楼'+key.upper(),d.rooms,d.doors,d.obstacles,scale,[4608,3168] if key=='campus' else [1536,1056],labels,patrol[key]['routes'])
    if key=='campus':
        level['walls']=[r['rect'] for r in level['rooms'][:5]]
        level['rooms']=[];level['doors']=[]
        # Ball court fence, with the already designed south opening.
        level['walls'] += [[3456,1800,12,792],[4452,1800,12,792],[3456,1800,1008,12],[3456,2580,432,12],[4104,2580,360,12]]
    level['key']=key
    level['containers']=[] if key=='campus' else [{'design_id':id,'position':[x*scale,y*scale]} for id,x,y in items]
    captured[key]=level

if __name__=='__main__':
    captured={};labels=[]
    a.start=d.start;a.room=record_room;a.door=d.door;a.furniture=d.furniture;a.enemy=d.enemy;a.route=lambda *args:None;a.item=record_item
    d.b.original_room=record_room;d.b.original_item=record_item;d.b.original_save=capture;a.save=capture
    for f in [1,2,3,4]:
        labels=[];items=[]
        if f<3:d.b.lower(f)
        else:d.b.upper(f)
    labels=[];items=[];d.b.campus()
    levels=[captured[k] for k in ['campus','1f','2f','3f','4f']]
    for kind,title in [('canteen','食堂'),('gym','体育馆')]:
        v=annex[kind];scale=24*v['world_scale'];rooms=v['rooms']
        names=['后厨','就餐大厅','干货库','洗消间'] if kind=='canteen' else ['运动大厅','器材室','设施维护间']
        level=geometry(title,rooms,v['doors'],v['furniture'],scale,[1536,1320],[(n,'') for n in names],v['routes'])
        level['key']=kind
        coords=[('S01',12,36),('S02',49,24)] if kind=='canteen' else [('S03',19,38),('S04',44,38)]
        level['containers']=[{'design_id':id,'position':[x*scale,y*scale]} for id,x,y in coords]
        levels.append(level)
    for key,title,w,h,cid in [('guard','门卫室',24,15,'S05'),('repair','维修小屋',30,27,'S06')]:
        level=geometry(title,[(0,0,w,h)],[(w,h/2,True)] if key=='guard' else [(w/2,h,False)],[(3,3,6,2)],24,[w*24,h*24],[(title,'')],[])
        level['key']=key;level['containers']=[{'design_id':cid,'position':[6*24,(h-4)*24]}];levels.append(level)
    data={'version':'E-runtime-1','levels':levels,'loot_policy':'original 16 entries retain old prototype contents; S01-S06 empty by user request; no refresh'}
    path=ROOT/'art-tests/expedition/data/school_demo.json';path.write_text(json.dumps(data,ensure_ascii=False,indent=2),encoding='utf-8')
    print('Exported',len(levels),'levels,',sum(len(l['patrols']) for l in levels),'patrols,',sum(len(l['containers']) for l in levels),'containers.')
