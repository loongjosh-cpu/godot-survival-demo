"""Offline design: explicit scene pools, exact first-generation odds and exhaustive ID-set packing.

This is not gameplay code and never overwrites approved entity descriptions.
"""
from pathlib import Path
from itertools import combinations
from collections import defaultdict
import json,random,math

ROOT=Path(__file__).resolve().parents[2]
ITEMS=json.loads((ROOT/'art-tests/expedition/data/items.json').read_text(encoding='utf-8'))
COUNTS={'S':{1:40,2:45,3:15},'M':{2:45,3:40,4:15},'L':{3:50,4:35,5:15},'E':{1:75,2:25},'P':{1:70,2:30},'F':{1:100}}
GRADES={'普通':.10,'高值':.30,'重点':1.0}
def entries(text,q=(1,2)):
    result=[]
    for token in text.split():
        item,weight=token.split(':');assert item in ITEMS,item
        end=min(q[1],ITEMS[item]['stack'])
        result.append({'id':item,'weight':int(weight),'quantity':[min(q[0],end),end]})
    return result
POOLS={}
def add(id,name,count,normal,rare='',nq=(1,2),rq=(1,1)):
    POOLS[id]={'name':name,'count':count,'normal':entries(normal,nq),'rare':entries(rare,rq)}
add('school','教学个人用品','S','paper:45 thread:20 cloth:20 plastic:10 ration:5','commemorative_coin:60 wristwatch:40')
add('office','办公资料','S','paper:50 plastic:15 parts:15 cigarette:10 wire:10','wristwatch:50 commemorative_coin:30 camera:20')
add('art','美术耗材','S','paper:35 cloth:30 thread:20 adhesive:15')
add('clothing','更衣个人用品','M','cloth:30 thread:20 rope:15 clean_cloth:15 ration:10 bandage:10','soft_shoes:45 canvas_pack:35 cloth_bag:20')
add('equipment','营房装备','E','cloth_armor:20 leather_armor:15 soft_shoes:25 canvas_pack:25 basic_armor_patch:15','military_armor:20 plate_armor:15 tactical_pack:20 tactical_boots:20 military_boots:15 advanced_armor_patch:10',nq=(1,1))
add('dry_food','食水干货','M','can:25 ration:20 water:20 flour:15 rice:10 sugar:10','marching_ration:35 chocolate:30 coffee_beans:20 cocoa_powder:15')
add('fresh_food','生鲜食品','M','potato:20 cabbage:20 carrot:15 tomato:15 raw_meat:20 egg:10','strawberry:35 grape:35 mushroom:30',rq=(1,2))
add('first_aid','普通急救','M','bandage:30 clean_cloth:20 medicine:20 alcohol:15 splint:10 painkiller:5','antibiotics:60 strong_painkiller:40')
add('medical','专业医疗','M','medicine:25 bandage:20 alcohol:20 clean_cloth:15 splint:10 painkiller:10','antibiotics:35 serum:20 strong_painkiller:20 stimulant:15 sleeping_pill:10')
add('materials','建设材料','L','wood:20 iron:20 copper:10 rubber:10 plastic:10 glass:10 plank:10 sheet:5 fasteners:5','mechanical_module:30 reinforced_plate:30 filter_module:20 polymer:10 carbon_plate:10',nq=(1,3))
add('tools','维修工具耗材','M','parts:25 fasteners:20 wire:15 adhesive:15 rope:15 repair_kit:10','crowbar:45 bolt_cutters:35 filter_module:20')
add('computer','主机电子拆取','S','electronics:40 wire:25 plastic:20 copper:15','power_module:50 controller:35 communication_module:15')
add('laboratory','实验器材','M','glass:30 electronics:20 parts:20 copper:10 wire:10 clean_cloth:10','controller:30 power_module:25 mechanical_module:25 filter_module:20')
add('server','通信机房','S','electronics:35 wire:25 parts:20 copper:20','controller:30 power_module:25 communication_module:25 cargo_module:20')
add('gardening','园艺商品','M','fertilizer:30 seeds:15 cabbage_seeds:15 carrot_seeds:15 cucumber_seeds:10 tomato_seeds:15','herb_seeds:25 strawberry_seeds:25 watermelon_seeds:20 garlic_seeds:15 pumpkin_seeds:15',nq=(1,3),rq=(1,3))
add('outdoor','户外商品','E','soft_shoes:30 canvas_pack:25 cloth_bag:20 rope:15 basic_armor_patch:10','tactical_pack:20 tactical_boots:25 camouflage_cloak:20 night_suit:15 expedition_pack:10 military_boots:10',nq=(1,1))
add('digital','数码商品','E','camera:30 electronics:25 wire:15 power_module:15 controller:15','drone:60 cargo_module:20 communication_module:20',nq=(1,1))
add('jewelry','珠宝钟表商品','S','commemorative_coin:40 wristwatch:35 gold:25',nq=(1,1))
add('safe','贵重保管','S','commemorative_coin:40 wristwatch:30 camera:20 whiskey:10','gold:100',nq=(1,1),rq=(1,2))
add('travel','旅行随身用品','S','ration:25 water:20 bandage:15 cloth:15 cigarette:15 paper:10','wristwatch:40 camera:35 canvas_pack:25')
add('armory','现有军械','E','knife:40 mine:60',nq=(1,1))
add('gasoline','汽油','F','gasoline:100',nq=(1,3))
add('diesel','柴油','F','diesel:100',nq=(1,3))
add('waste','低价值废弃物','P','paper:25 plastic:25 glass:20 cloth:15 spoiled_food:15')
add('vending','售货机食品饮水','M','water:45 biscuits:25 chocolate:20 ration:10')
add('pocket','外套随身小物','P','cigarette:30 paper:25 thread:15 bandage:15 ration:15','wristwatch:80 commemorative_coin:20',nq=(1,1))
add('car','车辆用品','M','parts:25 rubber:20 clean_cloth:20 rope:15 repair_kit:10 water:10','crowbar:40 canvas_pack:35 bolt_cutters:25')

# Approved 13 entity shapes; last four are additions proposed this turn.
ENTITIES=[
 ('抽屉柜',4,3,3,['school','office']),
 ('储物柜',6,4,4,['school','office','art','clothing','equipment','first_aid','medical','laboratory','tools','materials']),
 ('橱柜',6,4,4,['dry_food']),
 ('冰箱/冷柜',6,4,4,['fresh_food']),
 ('货架/展示柜',8,5,4,['dry_food','first_aid','medical','materials','gardening','outdoor','digital','jewelry']),
 ('包装箱',8,5,4,['dry_food','first_aid','medical','materials','tools','gardening','equipment']),
 ('工具箱',6,4,4,['tools','computer']),
 ('医药箱',6,4,4,['first_aid','medical']),
 ('旅行袋/行李箱',6,4,3,['travel']),
 ('保险柜',6,4,5,['safe']),
 ('电脑主机',4,3,4,['computer','server']),
 ('武器箱',8,5,5,['armory']),
 ('油桶',4,3,3,['gasoline','diesel']),
 ('垃圾桶',4,3,2,['waste']),
 ('外套口袋',4,3,2,['pocket']),
 ('废弃车辆后备箱',8,5,4,['car']),
 ('已破损售货机',6,4,4,['vending']),
]
SCHOOL=[
 ('C01','school','普通'),('C04','materials','普通'),('C05','tools','高值'),('C06','first_aid','普通'),('C08','dry_food','高值'),
 ('C09','school','普通'),('C10','computer','高值'),('C11','laboratory','普通'),('C12','art','普通'),
 ('C03','clothing','普通'),('C15','clothing','普通'),('C13','office','高值'),('C07','clothing','普通'),
 ('C02','office','高值'),('C14','safe','重点'),('C16','laboratory','重点'),
 ('S01','dry_food','普通'),('S02','dry_food','普通'),('S03','clothing','普通'),('S04','tools','普通'),('S05','office','普通'),('S06','materials','普通')]

def subset_distribution(entries,k):
    states={0:1.0};weights=[e['weight'] for e in entries];total=sum(weights)
    for _ in range(k):
        next_states=defaultdict(float)
        for mask,p in states.items():
            remaining=total-sum(w for i,w in enumerate(weights) if mask>>i&1)
            for i,w in enumerate(weights):
                if not mask>>i&1:next_states[mask|(1<<i)]+=p*w/remaining
        states=dict(next_states)
    assert abs(sum(states.values())-1)<1e-10
    return states

def statistics(profile,grade):
    rates=defaultdict(float);mean_types=mean_units=0.0
    rare_rate=GRADES[grade] if profile['rare'] else 0.0
    counts=COUNTS[profile['count']]
    for k,kw in counts.items():
        pk=kw/100;mean_types+=k*pk
        for rare,p_branch in [(False,1-rare_rate),(True,rare_rate)]:
            if not p_branch:continue
            states=subset_distribution(profile['normal'],k-int(rare))
            for mask,prob in states.items():
                for i,item in enumerate(profile['normal']):
                    if mask>>i&1:rates[item['id']]+=pk*p_branch*prob
        if rare_rate:
            total=sum(e['weight'] for e in profile['rare'])
            for item in profile['rare']:rates[item['id']]+=pk*rare_rate*item['weight']/total
    lookup={e['id']:e for e in profile['normal']+profile['rare']}
    for item,p in rates.items():mean_units+=p*sum(lookup[item]['quantity'])/2
    return {'rare_pool_rate':rare_rate,'mean_types':mean_types,'mean_units':mean_units,'item_inclusion_probabilities':dict(rates)}

def fits(ids,capacity):
    sizes=sorted([ITEMS[i]['size'] for i in ids],key=lambda x:x[0]*x[1],reverse=True)
    w,h=capacity
    def visit(index,mask):
        if index==len(sizes):return True
        a,b=sizes[index]
        for y in range(h-b+1):
            for x in range(w-a+1):
                shape=sum(((1<<a)-1)<<(x+(y+dy)*w) for dy in range(b))
                if not shape&mask and visit(index+1,shape|mask):return True
        return False
    return visit(0,0)

def validate():
    stats={};packing_cache={};bindings=0
    for name,p in POOLS.items():
        ids=[e['id'] for e in p['normal']+p['rare']]
        assert len(set(ids))==len(ids),name
        assert sum(e['weight'] for e in p['normal'])==100,name
        assert not p['rare'] or sum(e['weight'] for e in p['rare'])==100,name
        assert sum(COUNTS[p['count']].values())==100
        assert max(COUNTS[p['count']])<=len(p['normal']),name
        for e in p['normal']+p['rare']:
            assert e['weight']>0 and 1<=e['quantity'][0]<=e['quantity'][1]<=ITEMS[e['id']]['stack']
        stats[name]={grade:statistics(p,grade) for grade in GRADES}
        for s in stats[name].values():
            assert abs(sum(s['item_inclusion_probabilities'].values())-s['mean_types'])<1e-9
            assert all(-1e-12<=v<=1+1e-12 for v in s['item_inclusion_probabilities'].values())
    for entity,w,h,seconds,profiles in ENTITIES:
        for name in profiles:
            bindings+=1;p=POOLS[name];normal=[e['id'] for e in p['normal']];rare=[e['id'] for e in p['rare']]
            for k in COUNTS[p['count']]:
                for group in combinations(normal,k):
                    key=(w,h,tuple(sorted(group)))
                    if key not in packing_cache:packing_cache[key]=fits(group,(w,h))
                    assert packing_cache[key],(entity,name,key)
                for r in rare:
                    for group in combinations(normal,k-1):
                        key=(w,h,tuple(sorted(group+(r,))))
                        if key not in packing_cache:packing_cache[key]=fits(group+(r,),(w,h))
                        assert packing_cache[key],(entity,name,key)
    # Proposal-only total if all 22 points use the proposed new profiles.
    school={'point_count':len(SCHOOL),'mean_types':0.0,'mean_units':0.0,'mean_rare_items':0.0}
    for _,pool,grade in SCHOOL:
        s=stats[pool][grade]
        for field in ['mean_types','mean_units']:school[field]+=s[field]
        school['mean_rare_items']+=s['rare_pool_rate']
    return {'status':'offline_proposal_not_gameplay','entities':len(ENTITIES),'scene_pools':len(POOLS),'legal_bindings':bindings,'exhaustive_legal_id_sets':len(packing_cache),'failed':0,'method':'Exact weighted sampling-without-replacement subset DP, exhaustive fixed-orientation packing for all declared pool-count/entity bindings. Quantity stays within one stack. No anti-repeat conditioning.','statistics':stats,'school_all_22_proposal_only':school}

def item_text(entry):
    a,b=entry['quantity'];quantity=str(a) if a==b else f'{a}–{b}'
    return f"{ITEMS[entry['id']]['name']}×{quantity}〔{entry['weight']}〕"
def main():
    if (ROOT/'art-tests/expedition/data/school_loot_rules.json').exists():
        raise SystemExit('Historical v4 proposal is frozen. Approved school B uses export_school_loot_rules.py; do not overwrite approved responsibility text.')
    report=validate();evidence=ROOT/'art-tests/evidence';evidence.mkdir(exist_ok=True)
    (evidence/'container-loot-v4-proposal.json').write_text(json.dumps({'status':'unapproved_numeric_proposal','counts':COUNTS,'grade_rare_rates':GRADES,'pools':POOLS,'entities':ENTITIES,'school':SCHOOL},ensure_ascii=False,indent=2),encoding='utf-8')
    (evidence/'container-loot-v4-analysis.json').write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8')
    path=ROOT/'docs/学校容器类型与外观.md';text=path.read_text(encoding='utf-8')
    marker='## 随机物资与开箱闭环v4'
    start=text.find(marker)
    if start>=0:
        end=text.index('| 类型ID |',start);text=text[:start]+text[end:]
    pos=text.index('| 类型ID |')
    body='''## 随机物资与开箱闭环v4（2026-11-06，新增实体与数值待确认）

用户已同意v3实体与场景方案，并明确本轮只增加容器种类、不增加学校搜索点。原13实体/场景方向保留，新增4类为候选；原16库存、6空点与学校22点位置不改。下列具体数量、概率、容量/秒数、刷新边界均为本轮数值提案，不继承v2未批准数值，不是代码已实现。

### 新增4种常见实体

|新增实体|四图合理位置|内容限制|
|---|---|---|
|垃圾桶|教室/办公/商场通道/营房生活区|纸、塑料、玻璃、布料、变质食物；不作为高价彩蛋箱|
|外套口袋|挂在椅背/衣架/更衣区的无人外套|烟、纸、丝线、绷带、少量干粮；少见腕表/纪念币；不是搜活人或尸体的新机制|
|废弃车辆后备箱|停车场、基地车库外围的明确废车|零件、橡胶、清洁布、绳索、维修包、饮水及少见车用工具；与玩家汽车后备箱完全分离|
|已破损售货机|学校走廊/医院候诊/商场/基地生活区|饮水、饼干、巧克力、干粮；原型只放已能搜索的损坏机，不新增付款/砸机器/修机玩法|

### 固定的随机抽取步骤

地图实例先绑定一种实体、一个场景池和一个奖励档，位置/用途固定。首次建立该地图或正式刷新时，生成一次真实库存；搜索过程中不抽奖、不逐帧改结果。先抽不同物品种类数K，再抽物品ID，最后抽数量。

|数量模板|种类数及概率|
|---|---|
|S 小型|1种40%、2种45%、3种15%|
|M 标准|2种45%、3种40%、4种15%|
|L 大宗|3种50%、4种35%、5种15%|
|E 装备商品|1种75%、2种25%|
|P 随身/废弃物|1种70%、2种30%|
|F 单一油种|1种100%；数量仍随机|

有少见池的场景：普通档整箱10%触发、高值档30%、重点档100%；每箱最多一个名额来自少见池，是替换K中的1种，不额外加种类数。没有少见池的场景触发率始终0，不能套“重点保底”伪造新奖励；其价值由本来的品类/数量决定。重点档保证少见池一次，不保证物品颜色或最低售价。v2的8%/25%没有批准，本轮明确改提案为10%/30%。

触发时先从少见池按权重选1种，再从常规池抽K-1种；否则只从常规池抽K种。常规池逐次加权不放回，已选ID从本箱后续候选移除；两池ID不重叠。〔权重〕是该池单次首选权重，不能直接称整箱出现率。数量区间含两端、每个整数等概率，每种最多一堆，沿物品已有上限。不额外设初始空箱率，不按玩家财富/连续出货修正概率。

### 全部场景池：物品、数量与权重

物品只用当前items.json已有ID。以下各池常规权重、非空少见权重均合计100；低价值商品也可能在常规池中，没有强制蓝紫金颜色抽取。身体容量和搜索秒数见后面的实体绑定表。

|场景池ID／用途|K|常规池：物品×件数〔权重〕|少见池：物品×件数〔权重〕|
|---|---|---|---|
'''
    for id,p in POOLS.items():
        body+=f"|{id}／{p['name']}|{p['count']}|{'；'.join(map(item_text,p['normal']))}|{'；'.join(map(item_text,p['rare'])) or '无，触发率0'}|\n"
    body+='\n### 每件物品的整箱出现率（首代精确值，显示四舍五入）\n\n下表可直接回答“打开这一配置的箱子，有多大概率至少获得1件某物品”。不是每件独立掷骰：一箱会有多种，故同列各项相加可超过100%。数量仍按上一表区间等概率，以下只统计有无该ID。新一代有限防重复后的条件分布不同，不能把首代数值声称为所有历史下恒定。\n\n|场景池|普通档|高值档|重点档|\n|---|---|---|---|\n'
    for id,p in POOLS.items():
        cells=[]
        for grade in GRADES:
            rates=report['statistics'][id][grade]['item_inclusion_probabilities']
            cells.append('；'.join(f"{ITEMS[e['id']]['name']} {100*rates.get(e['id'],0):.2f}%" for e in p['normal']+p['rare']))
        if not p['rare']:cells[1:]=['同普通档','同普通档']
        body+=f"|{id}／{p['name']}|{'|'.join(cells)}|\n"
    body+='''
同一物品出现在几个合法场景池不代表这些场景池相同。普通医药箱不出血清/兴奋剂，医院专业医疗才有；珠宝柜不出相机/威士忌，保险柜可保管这些；小工具箱不塞消防斧/灭火器；种子只在园艺商品场景，未纳入咖啡/可可等特殊种子。当前军械只用已有短刀/地雷，枪弹仍需专项设计，不填不存在ID。油桶只绑定固定一种油，不允许汽柴油混桶。数码店无人机属于本次低频商品提案，不代表已批准现场无人机玩法。

### 每个实体可以用哪些场景池

仅允许表内绑定，布图时固定其中一种；不是打开时随机选一个场景池。显示用途由房间/柜内陈列等环境辨认。同外形不同用途可复用美术，但不能无提示把普通柜设成全品类奖励。

|实体|建议格位|搜索未暂停现实秒|允许场景池|
|---|---|---|---|
'''
    for entity,w,h,seconds,profiles in ENTITIES:
        body+=f"|{entity}|{w}×{h}|{seconds}|{'、'.join(profiles)}|\n"
    body+='''
上述为新容量/时间提案，不改变原物理底座。实际换家具若需更大脚底必须另作空间审查；贴图源分辨率不等于库存容量。普通衣物柜不能随意套军营装备池，只有具体军营/专业装备区实例可以。实验柜沿既有实体储物柜，材料库用包装箱/货架，不能恢复农资箱等抽象实体。

### 概率如何读：医疗箱完整例子

普通医药箱绑定first_aid：K=2/3/4的概率45/40/15%，少见池触发10%。若触发，抗生素占少见池60%，所以首代整箱抗生素出现概率恰为10%×60%=6%；强效止痛剂4%。若为高值档，分别为18%与12%。血清不在本池，概率0；专业医疗池有血清，普通档为10%×20%=2%，重点档20%。这些是首轮无历史条件的概率，有限防重复会使下一代成为条件概率。

一次可产生“绷带2+酒精1”，也可产生“药品1+清洁布2+夹板1”，或“抗生素1+绷带1+药品2”；不是每箱都有全部物品，也不是K每一项都独立再抽10%。普通池里药品权重20不等于整箱20%，精确整箱率由加权不放回和K共同计算。

### 学校22点配置提案及总量

本表是批准后替换测试供给的候选，现6新增点仍空；本轮不增加任何点。

|ID|场景池|奖励档|
|---|---|---|
'''
    for id,pool,grade in SCHOOL:body+=f'|{id}|{pool}|{grade}|\n'
    sums=report['school_all_22_proposal_only']
    body+=f"\n如果22点全部使用本表，每代期望共{ sums['mean_types']:.2f}种库存条目、{sums['mean_units']:.2f}件物品、{sums['mean_rare_items']:.2f}个少见池物品。种类跨箱重复照常计数，件数不是背包格数，也不等于玩家一次能全部搬走；这不是平衡已通过。不同楼层风险/长路程/制造消耗/交易收益仍需批准后的实际路线验证，暂不靠减少/增加点数凑平衡。\n"
    body+='''
### 数据与验证边界

tools/design/propose_container_loot_v4.py只生成本节和离线证据，不被游戏加载。art-tests/evidence/container-loot-v4-proposal.json是未批准数值数据，container-loot-v4-analysis.json包含每个场景每档的精确整箱出现率与学校总量。逐项核对已有ID、堆叠、数量、权重和所有声明绑定的合法ID组合在固定朝向下可装；数量不超过一堆，因此不额外占格。精确概率针对首代，不模拟反重复条件化、物品腐败或玩法经济。没有执行新的游戏测试。

搜索/取放/三日时序的唯一详细说明见物品与交互设计的“容器刷新方向”v4提案。场景池、容器、等级和刷新代次绑定后不会因再次搜索/开菜单/切层/返家而重抽。当前原16点和6空点维持运行配置。

'''
    path.write_text(text[:pos]+body+text[pos:],encoding='utf-8')
    print(json.dumps({k:v for k,v in report.items() if k!='statistics'},ensure_ascii=False,indent=2))
if __name__=='__main__':main()
