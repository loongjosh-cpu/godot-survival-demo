# 03 - 交易经济、营地 NPC 与整备货架（实现细则）

> **前置依赖**：`[ ] 01-物品数据底座`（`tags` / `tradable` / `base_value`）、`[ ] 02-工具耐久`（阿铁售卖 `3/3` 撬棍/断线钳）均已完成并全绿。  
> **设计真源**：`docs/交易与贵重品设计.md`、`docs/NPC规划与功能总表.md`、`docs/家园设施清单.md`。  
> **核心目标**：落地新版去压力交易倍率、多标签叠乘计价、营地 2 名核心 NPC（老陈/阿铁）出勤与后备箱交割、黑市 17 格 4 日轮换与到货提醒、`整备货架` 更名与家园/黑市联合扣料，以及交易+对话统一暂停。

---

## 1. 涉及文件清单（全部核对自仓库真实路径）

| 文件路径 | 改动类型 | 具体职责 |
|---|---|---|
| `art-tests/systems/trade_transaction.gd` | **修改** | 升级 `buy_value()` 支持多标签过滤、NPC 认可标签叠乘倍率、事件相对增减增量预留及跨多容器联合扣料；支持 `Items.base_value(id)` 作为唯一估值源 |
| `art-tests/expedition/data/home_merchant.json` | **修改** | 游方行商改为 `buy_factor: 0.85`、`sell_factor: 1.10`、`budget: 450`、`accepted_tags: ["all"]`；移除重复 `values`（或仅作兼容回退） |
| `art-tests/expedition/data/camp_merchants.json` | **新增** | 配置营地 2 名 V1 核心 NPC（老陈 `chen`、阿铁 `atie`）出勤星期/时段、认可标签、缺货 `1.1×` 标签、售卖清单、独立 `350V` 预算，预留 `night_schedule` 与 `plot_state` |
| `art-tests/expedition/data/black_market.json` | **修改** | 改为 `buy_factor: 0.80`、`sell_factor: 1.20`（移除 `+15%` 附加费）、`refresh_days: 4`，定义 17 格分槽刷新权重配置 |
| `art-tests/expedition/data/storage_builds.json` | **修改** | `shared_cabinet` 更名为 `"整备货架"`、`shared_shelf` 更名为 `"大整备货架"`（底层 ID 与容量 `4×6`/`6×8` 保持不变） |
| `art-tests/expedition/home_merchant.gd` | **修改** | 支付源扩展为「背包 + 全部 `整备货架 / 大整备货架`（`construction.shared_sources()`）」；支持标签过滤判定 |
| `art-tests/expedition/camp_merchant.gd` | **新增** | 复用/继承 `home_merchant.gd` 逻辑；接入老陈/阿铁星期+时段出勤；支持营地场景「背包 + 载具后备箱」联合支付与溢入后备箱收货 |
| `art-tests/expedition/black_market.gd` & `drone_logistics.gd` | **修改** | 实现 17 格 4 日轮换刷新（排除红档/不可交易/纯贵重品）；支付源扩展为「背包 + 整备货架」（收货仍落无人机货舱）；返航落地触发到货文字提醒与平台绿灯状态 |
| `art-tests/expedition/trade_grid.gd`、`trade_menu.gd`、`interface.gd` | **修改** | 左侧支持切页/合显「背包 + 整备货架（家园/黑市）」或「背包 + 后备箱（营地）」；不收物品灰显；确保 `trade` / `blackmarket` / `camp_trade` / `npc_dialog` 全部触发世界暂停 |
| `art-tests/expedition/verify_trade_slice.gd`、`verify_trade_layout.gd`、`verify_drone_market.gd` | **适配** | 适配新倍率（游商 `0.85/1.10/450`、黑市 `0.80/1.20`）与游商全品收购 |
| `art-tests/expedition/verify_camp_and_market_v2.gd` | **新增** | 验收多标签叠乘、老陈/阿铁出勤与拒收、后备箱/整备货架联合扣料、黑市 17 格轮换与到货提醒 |

---

## 2. 统一多标签计价引擎（`res://systems/trade_transaction.gd`）

### 2.1 收价资格判定 `is_accepted(id: String, rules: Dictionary) -> bool`
1. 若 `not Items.is_tradable(id)` 或 `Items.base_value(id) <= 0` → 返回 `false`；
2. 若 `rules.get("accepted_tags", [])` 包含 `"all"` → 返回 `true`（游方行商、网络黑市）；
3. 若 `Items.has_tag(id, "valuable")` → 返回 `true`（贵重品全 NPC 通收）；
4. 检查物品标签与 `rules.accepted_tags` 是否有交集；对阿铁额外检查：`food` 仅收**无 `shelf_days` 且非生食材的成品食物**，`water` 仅收 `water` / `canteen` 等可饮净水（排除生水）。

### 2.2 精确计价公式（严格落实多标签叠乘 + 事件相对增减）

```gdscript
static func unit_buy_value(id: String, values: Dictionary, rules: Dictionary) -> float:
	var base := float(Bag.Items.base_value(id))
	if base <= 0.0: base = float(values.get(id, 0.0))
	var price := base * float(rules.get("buy_factor", 0.85))
	var accepted_tags: Array = rules.get("accepted_tags", [])
	var all_ok := "all" in accepted_tags
	var tag_mults: Dictionary = rules.get("tag_multipliers", {})
	var event_deltas: Dictionary = rules.get("event_tag_deltas", {})
	for tag in Bag.Items.tags(id):
		if not all_ok and tag not in accepted_tags:
			continue
		var factor := float(tag_mults.get(tag, 1.0)) + float(event_deltas.get(tag, 0.0))
		price *= maxf(0.1, factor)
	return roundi(price * 1000.0) / 1000.0
```

- **语义核验**：
  - 同一物品同时命中多个该 NPC 认可标签时顺序叠乘；**该 NPC 不认可的标签绝不参与计算**（例如阿铁不收 `medical`，对 `[metal, medical]` 的显微镜只按 `metal` 计算，不乘 `medical` 事件倍率）；
  - 未来动态事件只需写入 `rules.event_tag_deltas`（如 `{"medical": 0.2}` 或 `{"military": 0.25}`），零侵入即可联动全商人。
- **水壶特殊规则保留**：仍沿用既有 `offered_servings()` / `wanted_value()` 按剩余净水份数附加计价。
- **工具/武器耐久折价规则**：若玩家交出非满耐久的撬棍/断线钳/武器，按 `当前耐久 / 最大耐久` 比例折算收购价（或维持仅收满耐久/按比例计价，**本批采用按剩余耐久比例折算，向下保留 3 位小数**）。

---

## 3. 三大交易渠道精确参数表

| 渠道 | 收 / 卖倍率 | 单次预算 | 收购资格 | 特殊机制与出勤 |
|---|---:|---:|---|---|
| **家园游方行商（老周）** | **`0.85×` / `1.10×`** | **`450 V`** | 全可交易物品（`["all"]`） | 保持现有来访周期（避开袭击与预警日）；`10:00–20:00`（首日测试 `08:00`）；支付源 = 背包 + `整备货架` |
| **营地 · 医护官老陈** | **`0.90×` / `1.05×`** | **`350 V`** | `[medical, hygiene, electronics, valuable]` | **每周一、二 `10:00–18:00`**（`(day-1)%7 in [0,1]`）；`electronics` / `hygiene` 享 `1.1×`；卖医疗耗材/药品/净水片/维生素；支付源 = 背包 + 后备箱；**V1 无治疗服务** |
| **营地 · 机电商阿铁** | **`0.90×` / `1.05×`** | **`350 V`** | `[metal, gear_tool, food(不腐成品), water(净水), valuable]` | **每周四、五 `11:00–19:00`**（`(day-1)%7 in [3,4]`）；`food` / `water` 享 `1.1×`；卖金属零件、修补料、**撬棍(`3/3`)、断线钳(`3/3`)**；支付源 = 背包 + 后备箱；**V1 无修理服务** |
| **网络黑市** | **`0.80×` / `1.20×`** | **无上限** | 全可交易物品（`["all"]`） | 需供电基站 + 满电带通讯模块无人机；**17 格 4 日轮换**；支付源 = 背包 + `整备货架`，返航落入无人机平台货舱 |

> **营地扩展预留**：`camp_merchants.json` 每位 NPC 记录增加 `"night_schedule": []` 与 `"plot_state": "active"`（仅 `"active"` 可出勤；支持后续夜间 NPC 与剧情离队/死亡状态）。

---

## 4. 网络黑市 17 格 4 日轮换与到货提醒（`black_market.gd` / `drone_logistics.gd`）

### 4.1 刷新黑名单（全局禁止刷出）
- 品质 `== 6`（红档剧情/纪念物）；
- `not Items.is_tradable(id)`（变质食物、生水等）；
- `Items.info(id).get("pure_trade", false)` 或 `Items.has_tag(id, "valuable")`（纯交易贵重品不能花钱从黑市倒买）。

### 4.2 17 格分槽抽签算法（每次刷新生成去重 17 种商品）

| 槽位分组 | 槽位数 | 抽取物品池规则 | 单槽刷新库存数量 |
|---|---:|---|---|
| **材料与燃料位** | **6 格** | 含 `[building/metal/electronics/fabric_plastic/fuel]` 的非黑名单材料 | 基础/二级大宗材料 `3–6`；高阶组件/燃油 `1–2` |
| **农业种子位** | **4 格** | 25 种作物种子/菌种 + `fertilizer` | `2–4` |
| **医疗与补给位** | **3 格** | `[medical/hygiene/food/water/snack]`（含成品食品、医疗耗材） | 普通耗材 `1–2`；高阶医疗/蓝紫补给 `1` |
| **工具/武器/装备位** | **2 格** | `[gear_tool]`（武器、护甲、鞋衣、背包、工具、修补料、战术道具） | 固定 `1` |
| **奇货位** | **2 格** | 全非黑名单池中品质 `2–5` 的稀缺品/非消耗功能件/工作台摆件（低权重含蓝/紫/金） | 固定 `1` |

### 4.3 到货提醒与平台指示灯
- `drone_logistics.gd` `advance()` 第 69–70 行：当 `p.order.arrival <= finish + 0.000001` 移入 `p.cargo.entries` 时：
  - 置位 `p.uncollected_alert = true`；
  - 若当前在 `home` 或返回 `home` 时触发一次 `arena.message("黑市无人机已返航到货，请前往无人机平台取货")`；
  - 无人机平台渲染层根据 `p.uncollected_alert and not p.cargo.entries.is_empty()` 点亮**静态绿灯**（不闪烁），玩家在 `collect()` 取空货舱后自动熄灭。

---

## 5. 「整备货架」更名与多源联合交割原子事务

1. **设施更名（`storage_builds.json`）**：
   - `shared_cabinet`: `"name": "整备货架"`（`4×6 = 24` 格，`shared: true`）
   - `shared_shelf`: `"name": "大整备货架"`（`6×8 = 48` 格，`shared: true`）
2. **多源支付抽象（`home_merchant.gd` / `black_market.gd` / `camp_merchant.gd`）**：
   - 将原 `reserved_slots: Dictionary`（仅索引 `arena.bag`）升级为 `reserved_refs: Array[Dictionary]`，每项记录 `{"source_id": "bag" | station_id | "trunk", "index": int, "quantity": int}`；
   - **家园游商 & 黑市**：可用支付源 = `["bag"] + arena.construction.shared_sources()`（仅 `整备货架 / 大整备货架`，普通木箱/铁柜仍不可远程取用）；
   - **营地老陈 / 阿铁**：可用支付源 = `["bag"] + (["trunk"] if active_vehicle_has_trunk else [])`；买回商品优先放入 `bag`，放不下自动溢入 `trunk`（原子模拟失败则全部回滚不扣物）；
   - **黑市返程仍落无人机货舱**：黑市虽然可从 `整备货架` 扣支付物，但去程/返程仍受 `logistics.platforms[platform_id].cargo` 货舱格子上限校验，绝不凭空绕过无人机载重！

---

## 6. 统一暂停边界（`interface.gd`）

- 核对并确保以下全部页面开启时 `get_tree().paused = true`：
  `"character"`, `"storage"`, `"trade"`, `"blackmarket"`, **`"camp_trade"`**, **`"npc_dialog"`**, `"workbench"`, `"kitchen"`, `"sewing"`, `"medical"`, `"drone"`, `"trunk"`；
- 关闭页面瞬间恢复暂停状态，不提前推进世界时钟或误触发 NPC 离开。

---

## 7. 回归测试适配与批次验收单

### 必跑存量测试（及适配点）
- `verify_trade_slice.gd`：**适配旧硬编码断言**——游商倍率 `0.7/1.2` → `0.85/1.10`、预算 `300` → `450`、游商全品收购不再拒收普通物资（白名单测试改测营地老陈/阿铁！）；
- `verify_trade_layout.gd`、`verify_drone_market.gd`、`verify_storage_grid.gd`、`verify_inventory_pause.gd`：确保 `整备货架` 更名与 `1.20` 黑市倍率后全绿。

### 新增本批验收脚本：`art-tests/expedition/verify_camp_and_market_v2.gd`
1. 多标签叠乘校验：同时含 `[electronics, hygiene]` 物品在老陈处按 `0.90 × 1.1 × 1.1` 计价；含 `[metal, medical]` 物品在阿铁处忽略 `medical` 事件倍率；`valuable` 全员通收；不可交易物全员拒收；
2. 营地出勤时间校验：老陈仅周一/二 `10:00–18:00` 可用、阿铁仅周四/五 `11:00–19:00` 可用，且阿铁售卖的撬棍/断线钳买回自带 `tool_uses == 3`；
3. 联合交割原子性：营地背包满时买货自动溢入后备箱、两者皆满原子回滚；家园游商与黑市可从 `整备货架` 扣支付物（普通木箱不可被黑市/游商直接扣）；
4. 黑市 17 格 4 日轮换校验：每次刷新恰好 17 种、0 红档、0 纯贵重品、0 不可交易物；返航落地置位提醒与绿灯、取空熄灭；
5. `camp_trade` 与 `npc_dialog` 开启期间世界时钟严格冻结。

### 完成勾选（全部 `[x]` 方可进入批次 04/05）
- [ ] `trade_transaction.gd` 多标签叠乘、事件增量预留与统一估值接入完成
- [ ] `home_merchant`、`camp_merchant`、`black_market` 新倍率/预算/出勤/17 格刷新完成
- [ ] `storage_builds.json` 更名 `整备货架`/`大整备货架` 与多源联合扣料完成
- [ ] 黑市返航提醒、平台静态绿灯与交易/对话统一暂停完成
- [ ] 存量回归（适配后）与 `verify_camp_and_market_v2.gd` 全绿
- [ ] 已更新 `docs/开发状态.md`
