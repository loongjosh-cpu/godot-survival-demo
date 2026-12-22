from pathlib import Path
import re, json, hashlib

ROOT = Path('docs')
BACK = ROOT / 'archive/2026-10-14去重核对前'
texts = {p.name: p.read_text(encoding='utf-8-sig') for p in BACK.glob('*.md')}
recipes = []
moves = []
groups = {}

def plain(s):
    return s.replace('**', '').strip()

def tables(s):
    lines=s.splitlines(); out=[]; i=0; heading=''; count=0
    while i<len(lines):
        if lines[i].startswith('#'): heading=lines[i]
        if lines[i].startswith('|'):
            start=i
            while i<len(lines) and lines[i].startswith('|'): i+=1
            count+=1
            out.append((count,start,i,heading, [[c.strip() for c in l.strip().strip('|').split('|')] for l in lines[start:i]]))
        else: i+=1
    return out

def add(group, name, inputs, output, facility, minutes, energy='未定', power='未定', status='原记录状态继承，未冻结', source='', note=''):
    ident=f'{group}-{len(groups.setdefault(group,[]))+1:03d}'
    rec={'id':ident,'name':plain(name),'inputs':inputs,'output':output,'facility':facility,'minutes':minutes,'energy':energy,'power':power,'status':status,'source':source,'note':note}
    recipes.append(rec);groups[group].append(rec)
    return ident

def ref(ident): return f'[配方 {ident}](生产配方总表.md)'

def edit_tables(name, indices, fn):
    s=texts[name]; lines=s.splitlines(); changes=[]
    for idx,a,b,h,t in tables(s):
        if idx in indices:
            repl=fn(idx,h,t)
            moves.append({'source':name,'table':idx,'heading':h,'original':lines[a:b],'replacement':repl})
            changes.append((a,b,repl))
    for a,b,repl in reversed(changes): lines[a:b]=repl
    texts[name]='\n'.join(lines)+'\n'

def mdtable(header, rows):
    return ['|'+ '|'.join(header)+'|','|'+'|'.join('---' for _ in header)+'|']+['|'+'|'.join(row)+'|' for row in rows]

# All build recipes, including vehicles and gates, have one owner.
def building(idx,h,t):
    header=t[0]; rows=[]
    for row in t[2:]:
        mat=header.index('材料'); time=header.index('工时')
        if len(row)==len(header)+1 and '车库' in row[0]: mat+=1; time+=1
        elif len(row)!=len(header): raise ValueError((h,row))
        ident=add('BUILD',row[0],row[mat],plain(row[0])+'（建成/升级/修复，按对象规则）','见设施清单；载具在车库',row[time],source='家园建造参数.md '+h,note='来源表头及原有确认/候选状态保留；共享柜造价仍待定。')
        foot=row[1] if '占地' in header or len(row)>len(header) else '非独立设施占地，见对象规则'
        rows.append([row[0],foot,ref(ident)])
    return mdtable(['对象','占地/说明','建造/升级配方'],rows)
edit_tables('家园建造参数.md',set(range(2,13)),building)

# The old 15 examples stay in the byte-exact archive, not the active recipe table.
old=[row for _,_,_,_,t in tables(texts['材料加工配方.md']) for row in t[2:] if len(row)==5]
for row in old:
    inputs,output,fac,mins,state=row
    if '绷带' in output or '急救包' in output: continue
    name=re.sub(r'\d+$','',output)
    energy=power='未定'; status='历史测试候选，整组复核中'; note=state
    if name=='木板': inputs='木材3';output='木板1';fac='未冻结';status='用户最新记忆基准，尚未找到更早确认原文';note='不沿用历史2→2；原工时20分钟亦非最终确认。'
    if name=='清洁布': inputs='布料1＋生水1';output='清洁布2';fac='待定（非已确认厨房）';energy='2';power='热值1';status='用户确认（2026-10-14）';note='净水可等量替代；优先生水；不重复收净化费。'
    if name=='木炭': inputs='木材3';output='木炭2';fac='熔炉';power='无额外热值';status='比例/无额外热值已确认；工时仍候选';note='不恢复历史2→2及额外燃料。'
    if name=='胶料': inputs='橡胶1';output='胶料2';fac='制造台';energy='3';power='无';status='按用户降门槛指令修订，随后进入整组复核';note='不恢复化工/酒精/熔炉建议，当前比例不称最终冻结。'
    if name=='过滤组件': inputs='木炭2＋清洁布2＋塑料1';output='过滤组件1';fac='制造台';energy='3';power='无额外电/热';status='用户确认（2026-10-14）';note='使用次数由疾病与伤口设计管理，不在配方复写。'
    add('MAT',name,inputs,output,fac,mins,energy,power,status,'材料加工配方.md；旧表逐字节见归档',note)

# Equipment tables keep effects/capacity. Manufacturing cost is transferred.
toolids={}
def tooltable(idx,h,t):
    header=t[0]; mat=header.index('材料'); time=header.index('工时') if '工时' in header else None
    keep=[j for j in range(len(header)) if j not in (mat,time)]; rows=[]
    for row in t[2:]:
        name=plain(row[0]); source=row[1] if header[1]=='来源' else ''
        if '搜刮' in source or name=='初始背包': ident=None
        elif name in ('绷带','药品','止痛药','草药汤剂','烟','咖啡','发酵液（= 酒）'): ident=None
        else:
            ident=add('GEAR',name,row[mat],name+'（原表未明确批量份数）','无人机模块见平台；其余设施待明确',row[time] if time is not None else '未定',source='道具与装备表.md '+h,note='作用与来源保留在道具专项；本次不扩大确认范围。')
            toolids[name]=ident
        if ident: cell=ref(ident)
        elif '搜刮' in source: cell='非制作；来源见本行'
        elif name=='初始背包': cell='非制作'
        else: cell='[同名配方](生产配方总表.md)'
        rows.append([row[j] for j in keep]+[cell])
    return mdtable([header[j] for j in keep]+['配方引用'],rows)
edit_tables('道具与装备表.md',{2,4,6,7,8,10,11},tooltable)
add('GEAR','无人机','控制板 ×1、电源组件 ×1、机械组件 ×1、塑料件 ×4、铜导线 ×4','无人机1','无人机平台','90',status='原段标用户',source='道具与装备表.md §1.1')
texts['道具与装备表.md']=texts['道具与装备表.md'].replace('| 基础配方 | 控制板 ×1、电源组件 ×1、机械组件 ×1、塑料件 ×4、铜导线 ×4 |','| 生产配方 | [无人机配方](生产配方总表.md) |').replace('| 工时 | 90 |','')

# Food recipes use their existing distinct variants and outputs, never copied effects.
foodids={}; foodinputs={}
def foodtable(idx,h,t):
    if idx==8:
        rows=[]
        for row in t[2:]:
            name=plain(row[0]); output=name+'（原表未明确批量份数）'
            m=re.search(r'一锅\s*(\d+)\s*份',row[3])
            if m: output=name+m.group(1)+'份'
            elif name=='草药汤剂': output=name+'1（份数待后续统一）'
            ident=add('FOOD',name,row[1],output,row[2],'按本表公共工时说明；行内时长优先',status='原食品草案；狩猎后续明确确认的同名项沿确认',source='种植与烹饪设计.md §6.3',note='水质与未注明的产出数量不在整理时擅自补定。')
            foodids[name]=ident;foodinputs[name]=row[1]
            effects=re.sub(r'\*\*一锅\s*\d+\s*份[^*]*\*\*[；;]?','',row[3])
            rows.append([row[0],ref(ident),effects,row[4]])
        return mdtable(['产物','生产配方','食用效果','储存'],rows)
    if idx==9:
        rows=[]
        for row in t[2:]:
            if '不可酿酒' in row[2]: cell='不可酿酒'
            else:
                parts=row[2].split('→')
                ident=add('BREW','发酵液（'+plain(row[1])+'）',parts[0].strip(),parts[1].strip(),'酿酒装置','12游戏小时（后台）','未明确','无',status='作物分档原建议，啤酒花增益已确认',source='种植与烹饪设计.md §6.4')
                cell=ref(ident)
            rows.append([row[0],row[1],cell,row[3]])
        return mdtable(['适性','作物','发酵配方','依据'],rows)
    if idx==10:
        return mdtable(['药品','配方引用','效果','说明'],[[row[0],'[同名医疗配方](生产配方总表.md)',row[2],row[3]] for row in t[2:]])
    raise ValueError(idx)
edit_tables('种植与烹饪设计.md',{8,9,10},foodtable)
# Duplicate planting construction costs are references, not a second authoritative table.
edit_tables('种植与烹饪设计.md',{5},lambda i,h,t:['设施占地见[家园建造参数](家园建造参数.md)，制造输入/工时见[生产配方总表](生产配方总表.md)；原4行建造数据已与建造主表对应，不在此复写。'])

# Medical recipe input is selected from explicitly newer herb decision, recorded as coverage.
def medtable(idx,h,t):
    rows=[]
    for row in t[2:]:
        name=plain(row[0]); inp=row[2]
        if name=='止痛药': inp='清洁布 ×1、酒精 ×1、药草 ×1'
        if name=='草药汤剂': ident=foodids[name]
        elif '制作' in row[4]:
            ident=add('MED',name,inp,name+'（原表未明确批量份数）','制作设施未冻结',row[3],status='原医疗记录；药草修订为明确用户决定',source='疾病与伤口设计.md §6；止痛药输入覆盖依种植§6.5及道具表',note='只补已确认药草，不改变时长或水质。')
        else: ident=None
        rows.append([row[0],row[1],ref(ident) if ident else '非制作；保留本行来源',row[4]])
    return mdtable(['药品','专治','配方引用','来源'],rows)
edit_tables('疾病与伤口设计.md',{8},medtable)

# Animal conversion output appears once; animal list retains ecology and weights.
huntids={}
def huntconvert(idx,h,t):
    rows=[]
    for row in t[2:]:
        ident=add('HUNT',plain(row[0])+'屠宰',plain(row[0])+'尸体1',row[1],'屠宰台',row[2]+'游戏分钟','3','未明确',status='狩猎全文用户确认；5分钟与通用最短10分钟存在冲突待裁定',source='狩猎与诱捕设计.md §3.1')
        huntids[plain(row[0])]=ident; rows.append([row[0],ref(ident)])
    return mdtable(['输入（猎物尸体）','屠宰配方'],rows)
edit_tables('狩猎与诱捕设计.md',{4},huntconvert)
def animal(idx,h,t):
    return mdtable([t[0][0],t[0][1],t[0][2],'屠宰配方',t[0][4]],[[row[0],row[1],row[2],ref(huntids[plain(row[0])]),row[4]] for row in t[2:]])
edit_tables('狩猎与诱捕设计.md',{1,2},animal)
def huntfood(idx,h,t):
    rows=[]
    for row in t[2:]:
        name=plain(row[0]);ident=foodids.get(name)
        if not ident: raise ValueError(('unmatched food',name))
        if idx==5: rows.append([row[0],ref(ident),row[3]])
        else: rows.append([row[0],ref(ident),row[3],row[4]])
        # Save explicit later approval and original matching recipe as a source note.
        record=next(x for x in recipes if x['id']==ident)
        record['status']='狩猎专项同名配方后续用户确认'
        record['source']+='；狩猎与诱捕设计.md '+h
        if idx==5: record['minutes']=row[2]+'（后台）'
    return mdtable(['产物','配方','说明'] if idx==5 else ['产物','配方','效果','储存'],rows)
edit_tables('狩猎与诱捕设计.md',{5,8},huntfood)

# Vehicle modifications are manufacturing costs, not two tables in different domains.
def modtable(idx,h,t):
    rows=[]
    for row in t[2:]:
        cells=[]
        for j in (1,2):
            if row[j]=='—': cells.append('—');continue
            ident=add('MOD',plain(row[0])+f'改装{j}级',row[j],'见车库该级效果','车库','4游戏小时','30',status='原车库段用户标注；供电作业收费边界待定',source='家园设施清单.md 车库材料消耗')
            cells.append(ref(ident))
        rows.append([row[0]]+cells)
    return mdtable(t[0],rows)
edit_tables('家园设施清单.md',{13},modtable)
texts['家园设施清单.md']=texts['家园设施清单.md'].replace('| **修复材料** | 与建造车库相同（铁皮 ×3、加固板 ×2、紧固件 ×5） |','| **修复材料** | [车库建造/修复配方](生产配方总表.md) |').replace('| 单次改装耗时 | **4 游戏小时** |','| 单次改装耗时 | [车库改装配方](生产配方总表.md) |').replace('| 单次改装精力 | **30** |','| 单次改装精力 | 同上 |')

# Additional transformations from prose/vertical tables.
add('FUEL','酒精','发酵液2＋热值1','酒精1','蒸馏器','未明确','未明确','热值1（已含输入，不能重复收费）','用户确认','能源系统设计.md §3.3/§8')
add('COMPOST','变质食物堆肥','变质食物3','肥料1','堆肥箱','2游戏日（后台）','未明确','无','原堆肥设计；与狩猎副产物输入存在未齐字段','种植与烹饪设计.md §6.7')
add('COMPOST','苜蓿堆肥','苜蓿3','肥料1','堆肥箱','1游戏日（后台）','未明确','无','原堆肥设计','种植与烹饪设计.md §6.7')
add('WATER','烧开净水','生水数量未明确；热值1/次','净水数量未明确','简易/完善厨房原稿并列','未明确','未明确','完善厨房电费与热值适配未定','冲突未决，不自行指定1水→1水的烧开批量','疾病与伤口设计.md §7.2；能源系统设计.md §4.3')

# Recipe file: one row per distinct recipe, with source/approval state, no duplicated item effects.
intro='''# 生产配方总表（唯一数值出处）

2026-10-14去重版。制作、加工、建造、升级、载具改装的输入/输出/设施/工时/精力/能源集中在本文；其它专项只写对象效果、机制和引用。迁移不是批准；“未定”“候选”“已确认”分开。旧原文与字段迁移记录在[去重前归档](archive/2026-10-14去重核对前/manifest.json)。

木板3→1是用户最新指出的记忆核对基准，不谎称找到了更早确认原文。其它旧加工比例仍是历史测试候选。胶料进入整组复核，不自动冻结。未注明产出数量不擅自填成1；表内“原表未明确批量份数”就是待补字段。

单位：原表纯数字工时为游戏分钟；明确日/小时保留原单位。后台发酵、晾晒、堆肥不套主动工作15现实秒上限。每行配方成本按该行完整批量，输入中的热值若也列能源是标注同一成本，不能重复收费。主动工作/取料/退款/成品/满包规则唯一见[精力与工作设计](精力与工作设计.md)。材料只有配方作用，高级材料允许由低级合成，来源/比例未定时留空，不设置搜刮唯一限制。

### 公共工时与能源口径（继承状态）

食品原稿：基础菜10游戏分钟，指定甜品/烤制30游戏分钟为建议；行内石磨/晾晒时长优先。简易厨房耗热值，完善厨房原用户电费100Wh/次；部分菜行内又列热值，烧开净水也同时写两种厨房热值1，是否替换还是叠加未明确，参见冲突C04，不暗选一边。生水/净水要求只有明确标注的配方生效，其余待定。

同名各酿酒原料属于不同配方变体；啤酒花每批最多1份，使发酵液产出+1，为已确认增益输入。不能再把这一增益重复算成一个成品配方。

'''
out=[intro]
titles={'MAT':'材料加工','BUILD':'设施建造、门升级与载具制造','GEAR':'装备、道具与无人机','FOOD':'食品及作物加工','BREW':'发酵变体','MED':'医疗制造','HUNT':'猎获屠宰','MOD':'车库改装','FUEL':'燃料加工','COMPOST':'堆肥','WATER':'净水加工'}
for g,items in groups.items():
    out.append('## '+titles[g]+'\n')
    out.extend(mdtable(['编号/对象','输入','输出','设施','游戏工时','精力','能源','批准状态/边界'],[[x['id']+' '+x['name'],x['inputs'],x['output'],x['facility'],x['minutes'],x['energy'],x['power'],x['status']+'；'+x['note']] for x in items]))
    out.append('\n来源：'+ '；'.join(dict.fromkeys(x['source'] for x in items))+'\n')
ROOT.joinpath('生产配方总表.md').write_text('\n'.join(out),encoding='utf-8')
for name,s in texts.items():
    if s!=BACK.joinpath(name).read_text(encoding='utf-8-sig'):
        ROOT.joinpath(name).write_text(s,encoding='utf-8')
BACK.joinpath('配方迁移映射.json').write_text(json.dumps(moves,ensure_ascii=False,indent=2),encoding='utf-8')
BACK.joinpath('配方来源记录.json').write_text(json.dumps(recipes,ensure_ascii=False,indent=2),encoding='utf-8')
print('Recipe records',len(recipes),'Table migrations',len(moves),'Sources',len(set(x['source'].split('.md')[0] for x in recipes)))
