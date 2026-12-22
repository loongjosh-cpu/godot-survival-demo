"""Offline design proposal and sampling checks; never imported by the game."""
from pathlib import Path
import json,random,collections

ROOT=Path(__file__).resolve().parents[2]
ITEMS=json.loads((ROOT/'art-tests/expedition/data/items.json').read_text(encoding='utf-8'))
def pool(text,quantity=(1,2)):
    result=[]
    for token in text.split():
        item,weight=token.split(':');result.append({'id':item,'weight':int(weight),'quantity':list(quantity)})
    return result
COUNTS={'small':{1:35,2:50,3:15},'standard':{2:30,3:50,4:20},'equipment':{1:75,2:25},'safe':{1:40,2:45,3:15},'fuel':{1:100}}
def kind(id,name,count,normal,rare,capacity=(6,4),seconds=4):
    return dict(id=id,name=name,count=count,normal=normal,rare=rare,capacity=list(capacity),search_seconds=seconds)
TYPES=[
 kind('drawer','抽屉柜','small',pool('paper:40 thread:20 cloth:15 plastic:10 cigarette:10 glass:5'),pool('wristwatch:60 commemorative_coin:30 camera:10',(1,1)),(4,3),3),
 kind('clothing','衣物柜','standard',pool('cloth:30 thread:20 rope:15 clean_cloth:15 ration:10 bandage:10'),pool('soft_shoes:35 canvas_pack:30 cloth_bag:20 camouflage_cloak:10 night_suit:5',(1,1))),
 kind('food','食品箱','standard',pool('can:25 ration:20 water:20 flour:15 rice:10 sugar:10'),pool('marching_ration:40 chocolate:30 coffee_beans:15 cocoa_powder:15',(1,1))),
 kind('cold_food','冷藏柜','standard',pool('potato:20 cabbage:20 carrot:15 tomato:15 raw_meat:20 egg:10'),pool('strawberry:25 mushroom:25 grape:25 animal_fat:25')), 
 kind('medical','医疗箱','standard',pool('bandage:30 clean_cloth:20 medicine:20 alcohol:15 splint:10 painkiller:5'),pool('antibiotics:45 serum:15 strong_painkiller:20 stimulant:10 sleeping_pill:10',(1,1))),
 kind('materials','材料箱','standard',pool('wood:20 iron:20 copper:10 rubber:10 plastic:10 glass:10 plank:10 sheet:5 fasteners:5',(1,3)),pool('mechanical_module:30 power_module:20 controller:15 reinforced_plate:20 filter_module:15',(1,1)),(8,5)),
 kind('tools','工具箱','standard',pool('parts:25 fasteners:20 wire:15 adhesive:15 rope:15 repair_kit:10'),pool('crowbar:30 bolt_cutters:30 axe:20 extinguisher:20',(1,1)),(8,5)),
 kind('precision','电子／精密器材箱','standard',pool('electronics:25 wire:20 glass:20 plastic:15 copper:10 parts:10'),pool('controller:35 power_module:30 mechanical_module:20 cargo_module:10 communication_module:5',(1,1))),
 kind('agriculture','农资箱','standard',pool('fertilizer:30 seeds:10 cabbage_seeds:10 carrot_seeds:10 wheat_seeds:10 corn_seeds:10 paddy_seeds:10 tomato_seeds:5 cucumber_seeds:5',(1,3)),pool('garlic_seeds:1 watermelon_seeds:1 strawberry_seeds:1 sugarcane_seeds:1 pumpkin_seeds:1 mushroom_spawn:1 herb_seeds:1 alfalfa_seeds:1 onion_seeds:1 beet_seeds:1 hops_seeds:1 chili_seeds:1 sweet_potato_seeds:1 tobacco_seeds:1 coffee_beans_seeds:1 grape_seeds:1 cocoa_beans_seeds:1',(1,3))),
 kind('fuel','燃料储备箱','fuel',pool('charcoal:50 alcohol:50',(1,3)),pool('gasoline:60 diesel:40',(1,2))),
 kind('equipment','武器装备箱','equipment',pool('knife:15 club:15 axe:10 cloth_bag:20 canvas_pack:15 cloth_armor:10 soft_shoes:10 leather_armor:5',(1,1)),pool('military_armor:10 tactical_pack:20 expedition_pack:10 tactical_boots:15 military_boots:10 camouflage_cloak:15 night_suit:10 plate_armor:10',(1,1)),(8,5),5),
 kind('safe','保险柜','safe',pool('commemorative_coin:40 wristwatch:30 camera:20 whiskey:10',(1,1)),pool('gold:100',(1,2)),(6,4),5),
 kind('mixed','综合储物箱','standard',pool('paper:20 cloth:15 thread:10 ration:15 water:15 bandage:10 parts:10 cigarette:5'),pool('camera:20 wristwatch:20 commemorative_coin:20 power_module:15 controller:15 guitar:10',(1,1)))
]
# All quantities respect the current actual per-item stack limits.
for row in TYPES:
    for entry in row['normal']+row['rare']:
        entry['quantity'][1]=min(entry['quantity'][1],ITEMS[entry['id']]['stack'])
        entry['quantity'][0]=min(entry['quantity'])

def choose(rng,entries):return rng.choices(entries,weights=[v['weight'] for v in entries],k=1)[0]
def generate(row,grade,rng):
    counts=COUNTS[row['count']];k=rng.choices(list(counts),weights=list(counts.values()),k=1)[0]+(grade!='ordinary')
    rare=rng.random()<{'ordinary':.08,'valuable':.25,'special':1.0}[grade]
    entries=[]
    if rare:entries.append(choose(rng,row['rare']))
    remaining=list(row['normal'])
    for _ in range(k-len(entries)):
        entry=choose(rng,remaining);entries.append(entry);remaining=[v for v in remaining if v['id']!=entry['id']]
    return [{'id':v['id'],'quantity':rng.randint(*v['quantity'])} for v in entries],rare
def fits(entries,capacity):
    sizes=[ITEMS[v['id']]['size'] for v in entries]
    sizes.sort(key=lambda s:s[0]*s[1],reverse=True)
    w,h=capacity
    def place(index,mask):
        if index==len(sizes):return True
        a,b=sizes[index]
        # Fixed item orientations, consistent with the current inventory.
        for y in range(h-b+1):
            for x in range(w-a+1):
                shape=sum(((1<<a)-1)<<(x+(y+dy)*w) for dy in range(b))
                if not mask&shape and place(index+1,mask|shape):return True
        return False
    return place(0,0)
def validate():
    rng=random.Random(1105202602);results=[];packing_cache={}
    for row in TYPES:
        common={v['id'] for v in row['normal']};rare={v['id'] for v in row['rare']}
        assert not common&rare
        assert len(common)==len(row['normal']) and len(rare)==len(row['rare'])
        assert max(COUNTS[row['count']])+1<=len(common)
        for entry in row['normal']+row['rare']:
            assert entry['id'] in ITEMS and entry['weight']>0
            assert 1<=entry['quantity'][0]<=entry['quantity'][1]<=ITEMS[entry['id']]['stack']
        for grade in ['ordinary','valuable','special']:
            frequency=collections.Counter();total_units=total_k=rare_hits=0
            for _ in range(5000):
                entries,rare_hit=generate(row,grade,rng)
                assert len({v['id'] for v in entries})==len(entries)
                key=(tuple(row['capacity']),tuple(sorted(v['id'] for v in entries)))
                if key not in packing_cache:packing_cache[key]=fits(entries,row['capacity'])
                assert packing_cache[key],key
                total_k+=len(entries);total_units+=sum(v['quantity'] for v in entries);rare_hits+=rare_hit
                frequency.update(v['id'] for v in entries)
            results.append({'type':row['id'],'grade':grade,'samples':5000,'average_distinct_types':round(total_k/5000,3),'average_units':round(total_units/5000,3),'observed_rare_pool_rate':round(rare_hits/5000,4),'item_inclusion_counts':dict(frequency)})
    return {'status':'offline_design_only','types':len(TYPES),'samples':len(results)*5000,'packing_combinations_checked':len(packing_cache),'failures':0,'note':'Seeded simulation of first draws, before whole-batch anti-repeat. Packing checked for every sampled combination, not an exhaustive proof; game is unchanged.','results':results}
def render_pool(entries):
    return '；'.join(f"{ITEMS[e['id']]['name']}×{e['quantity'][0]}{'–'+str(e['quantity'][1]) if e['quantity'][1]!=e['quantity'][0] else ''}〔{e['weight']}〕" for e in entries)

def main():
    if '## 实体容器与场景投放方案v3' in (ROOT/'docs/学校容器类型与外观.md').read_text(encoding='utf-8'):
        raise SystemExit('v2 is superseded by the user-requested v3 scene proposal. Do not overwrite current documentation or regenerate obsolete evidence.')
    evidence=ROOT/'art-tests/evidence';evidence.mkdir(exist_ok=True)
    report=validate()
    (evidence/'container-loot-v2-simulation.json').write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8')
    (evidence/'container-loot-v2-proposal.json').write_text(json.dumps({'status':'proposal_not_approved_or_loaded','counts':COUNTS,'types':TYPES},ensure_ascii=False,indent=2),encoding='utf-8')
    path=ROOT/'docs/学校容器类型与外观.md';text=path.read_text(encoding='utf-8')
    heading='## 统一容器与随机物资方案v2' if '## 统一容器与随机物资方案v2' in text else '## 跨地图容器与资源投放统一方案'
    start=text.index(heading)
    end=text.index('| 类型ID |',start)
    body='''## 统一容器与随机物资方案v2（2026-11-05，详细数值待确认）

用户否定上一版分类过碎、相似容器太多，要求具体物品和完整随机生成规则。上一版39类候选撤回，不作为已确认目录。本版合并为13种资源类型；课桌/文件抽屉、衣柜/学生柜、冰箱/冷柜、电脑/服务器/实验器材、旅行箱/遗留背包等只是同类型不同外观，不再逐种增加资源规则。现有9种外观和稳定点位ID保留，资源模板可合并，暂不重画素材。

原规则与改动：学校22点中原16点继承旧测试物资、6点按用户要求空置；搜空后三游戏日原则已确认。以下具体分池、数量、概率、容量、计时/存入物/锁状态处理均为本次助手提案，尚未批准，不修改游戏。高档变体只改奖励参数，不再单立相似容器类型。已实现物品实际表为art-tests/expedition/data/items.json，本表没有新增物品ID；盐当前无ID，未当作既有物品列入。

### 一次生成几种、每种几件

先抽不同物品种类数K，再抽具体ID，最后抽每种数量；种类不等于件数、堆数或占格。同箱不重复抽同一ID，一种物品数量不超过现有一堆上限。下表数量区间均为包含两端的等概率整数；种类数按指定概率抽取。

|种类数模板|普通档K及概率|
|---|---|
|小型 small|1种35%、2种50%、3种15%|
|标准 standard|2种30%、3种50%、4种20%|
|装备 equipment|1种75%、2种25%|
|保险柜 safe|1种40%、2种45%、3种15%|
|燃料 fuel|固定1种，物品与数量仍随机|

每个地图点预先指定普通/高值/特殊档，不随开箱次数、玩家财富或地图进出变化：普通档采用原K，有8%概率令其中1种来自特别池；高值档K+1，特别池触发25%；特殊档K+1，必有且只有1种来自特别池。特别池是替换一个名额，不额外增加件数。初版不另加空箱概率，首次生成/刷新一定有物资，玩家取空后的状态不受此约束。特别池代表偏门/较少见的同类产出，不自动代表最高品质或更高售价；冷藏柜、农资箱尤其如此，不能用“触发特别池”冒充经济价值已验证。

当触发特别池时，先从特别池按权重抽1个ID，再从常规池抽K-1个不同ID；未触发则从常规池抽K个。常规池采用逐次加权不放回：每抽中一项，从本箱后续候选移除并重新归一化。两池不含重复ID。〔数字〕是该池单次抽取相对权重，不是最终整箱出现率；绝大多数池权重总和100，农资特别池17种各1，即均为1/17。特别池触发率是整箱一次，绝不是每件都独立触发。下表“特别池”是提案字段名，不显示于游戏UI。

### 13类完整物品池

|类型|K模板|建议格位/搜索秒|常规池：物品×数量〔权重〕|特别池：物品×数量〔权重〕|
|---|---|---|---|---|
'''
    for row in TYPES:
        body+=f"|{row['name']}|{row['count']}|{row['capacity'][0]}×{row['capacity'][1]}／{row['search_seconds']}秒|{render_pool(row['normal'])}|{render_pool(row['rare'])}|\n"
    body+='''
表中格位与秒数为新模板提案，不改已有容器的碰撞外形，不追认工具开启6秒/精力2为正式数值。原16点现容量和3/5秒搜索仍按运行数据。所有候选物品保留固有品质；装备采用当前新生成默认状态，未列入表中的物品不从该箱随机出现。冷藏柜仅为外观/资源类型，不自动获得供电或延缓腐败；食品仍沿现有保质期规则从实际生成时点记录。

燃料桶、木料堆等外形不能出现与外形冲突的整类内容：本轮仅定义封闭“燃料储备箱”和“材料箱”；后续若保留可见桶/木堆，应作单资源点，不随意给它套全池。垃圾箱/鸟窝不作为新增万能容器；是否保留与怎么投放另行设计，本版不承诺所有可能外形必须出现。

### 第一次生成与三日刷新（完整候选流程）

1. 首次进入学校时，为该地图全部容器建立本代库存，尚未走近也不会因接近顺序重新抽取。后续地图独立建实例；已有测试库存不在未确认时被本方案覆盖。
2. 容器全部物品被取空时，记录empty_since，刷新资格时点为该时刻+72游戏小时。只搜完不取空、留下1件都不计时；部分搜索进度与剩余物品保留。时间用统一世界日历，关游戏不额外推进。
3. 冷却期存入任意物品，清除empty_since并取消本次倒计时；该物品安全保留。再次全部取空时重新开始72小时。避免消失、覆盖、利用存入物品重抽；不另加玩家私人物资专用隐藏仓库。
4. 玩家不在该地图，且资格到达、容器仍空时，生成下一代库存。玩家还在该地图时到期则延后到离开后处理，不能在眼前或打开的容器里突然刷物资。回到地图前应结算到达时刻，不在同一UI会话中刷新。
5. 每次空置只补一代，不因离开十几天累积多箱奖励。新库存搜索进度归零，空标记清除；原有上锁容器恢复原工具锁与工具进度0，未锁容器不新增锁。原工具类型不变，工具费用仍按原批准边界单列。
6. 同代结果唯一；再次打开、退出菜单、切层或再出发不重抽。随机生成不按玩家财富/装备修正。历史对比使用本箱上代自然生成的ID+数量，不含格位排列、玩家存入物或后来腐败转换。
7. 建议允许单件物品在相邻代重复，仅整批ID+数量完全相同时额外重抽，最多8次（含首次最多9个候选）；仍相同则接受最后结果，不编造池外奖励或无限循环。因此这是有限防重复，不是绝对保证不同；表中概率为第一次候选的名义概率，防重复后最终分布会受上代结果影响。若要完全无记忆纯随机，可取消这一步，需用户决定，不悄悄切换。
8. 库存放置固定方向、不允许超格：所有配置在启用前校验物品ID、数量/堆叠和合法组合可放置性；非法配置拒绝启用并保留已有库存。不能抽出后删物、截断件数或把大奖静默丢到地图上。离线模拟只验证了抽样组合，正式实现需补全部可达组合验证或等价容量保证。

### 学校22点套用建议（待确认，6新增点仍空）

|ID|区域|新资源类型/奖励档|
|---|---|---|
|C01|1F|抽屉柜／普通|
|C04|1F|材料箱／普通|
|C05|1F|工具箱／高值|
|C06|1F|医疗箱／普通|
|C08|1F|食品箱／高值|
|C09|2F|抽屉柜／普通|
|C10|2F|电子／精密器材箱／高值|
|C11|2F|电子／精密器材箱／普通|
|C12|2F|综合储物箱／普通（旧美术柜，提案改为兼容综合用品的储物柜表现）|
|C03|3F|衣物柜／普通|
|C15|3F|衣物柜／普通|
|C13|3F|抽屉柜／高值|
|C07|3F|衣物柜／普通|
|C02|4F|抽屉柜／高值|
|C14|4F|保险柜／特殊|
|C16|4F|电子／精密器材箱／特殊|
|S01|食堂|食品箱／普通|
|S02|食堂|食品箱／普通；同类外观变化，不另立干货/饮品类型|
|S03|体育馆|衣物柜／普通|
|S04|体育馆|工具箱／普通|
|S05|门卫室|综合储物箱／普通|
|S06|维修小屋|材料箱／普通|

当前主楼/附属楼的物理容器与门禁沿原点，改显示名称前将旧按名称门禁绑定迁至稳定design_id。特殊奖励由原高风险点承担，不新增钥匙门/守卫/任务；同样的特殊器材箱可被后续研究地图复用。学校不必塞齐13类，冷藏/农资/燃料/装备可优先留给后续地点。医疗/工具/农业稀有物的可获得性及整个地图收益需在批准后验证，当前表不是已完成平衡。

当前已有201物品不要求全部进入地图随机池；烹饪/制造产物、猎物尸体、设施套件等仍保留原获取路线。是否让未列物品可搜刮应补进责任物资池后再投放，不能万能箱隐式全收。

数据与离线核对：tools/design/propose_container_loot_v2.py只为本提案生成表与模拟；art-tests/evidence/container-loot-v2-proposal.json为明确未批准的候选数据，不被游戏加载。实际运行的旧9类映射如下，不能把新资源模板数量误记为美术/代码已完成数量。

'''
    path.write_text(text[:start]+body+text[end:],encoding='utf-8')
    print(json.dumps({k:v for k,v in report.items() if k!='results'},ensure_ascii=False))
if __name__=='__main__':main()
