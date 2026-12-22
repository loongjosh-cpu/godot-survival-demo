extends RefCounted

const MAX_STACK := 5
const DEFAULT_STACK := 3
const CATEGORIES = ["全部", "材料", "食品", "医疗", "种植", "武器", "贵重品", "装备", "工具"]
static func category(id: String) -> String:
	if info(id).get("mental_consumable",false):return "食品"
	if info(id).get("carcass",false) or id in ["raw_meat","egg"]:return "食品"
	if info(id).has("armor_reduction") or info(id).has("gear_group"):return "装备"
	if id in ["molotov","mine"]:return "武器"
	if id=="lure":return "工具"
	if id in ["drone","cargo_module","communication_module","guitar","canteen","extinguisher"]:return "工具"
	if id in ["fermented_liquid","whiskey"]:return "食品"
	if id=="repair_kit":return "工具"
	if info(id).get("condition_tool",false):return "工具"
	if info(id).has("pack_bonus"): return "装备"
	if info(id).has("seed_for"): return "种植"
	if info(id).has("raw_hunger") or info(id).has("cooked_hunger"): return "食品"
	if id in ["can", "ration", "water","raw_water","potato","cabbage","carrot","cooked_meal","potato_cake","spoiled_food"]: return "食品"
	if info(id).get("medical",false) or id in ["bandage", "medicine"]: return "医疗"
	if id in ["seeds","cabbage_seeds","carrot_seeds","fertilizer"]: return "种植"
	if info(id).get("valuable",false) or id == "gold": return "贵重品"
	if id in ["knife", "club", "axe"]: return "武器"
	return "材料"

const IDS = ["wood", "iron", "gold", "paper", "thread", "cloth", "parts", "electronics", "can", "ration", "bandage", "medicine", "seeds", "knife", "club", "axe"]
const QUALITY = preload("res://expedition/data/item_quality.json")
const DATA = preload("res://expedition/data/items.json")
static var descriptions: Dictionary={}

static func info(id: String) -> Dictionary:
	if not DATA.data.has(id): return {}
	var definition: Dictionary=DATA.data[id].duplicate(true)
	definition.stack=clampi(int(definition.get("stack",DEFAULT_STACK)),1,MAX_STACK)
	definition.quality=quality(id)
	definition.size=Vector2i(int(definition.size[0]),int(definition.size[1]))
	if not descriptions.has(id):descriptions[id]=description(id,definition)
	definition.description=descriptions[id]
	return definition

static func description(id: String,definition: Dictionary) -> String:
	if definition.get("mental_consumable",false):return "可舒缓心情，但会损害健康。同一天反复使用收益降低。"
	if id=="coffee":return "饮用可获得提神效果，降低精力消耗。请及时饮用。"
	if id=="chocolate":return "食用可改善心情并获得甜头效果，便于长期储存。"
	if id=="hot_cocoa":return "饮用可补充饮水、改善心情并获得甜头效果。请及时饮用。"
	if id=="alfalfa":return "专门用于堆肥的作物，也能生食充饥，但会影响心情。干燥后便于长期储存。"
	var special={"raw_meat":"可暂时充饥，但生食令人不适，并有感染寄生虫的风险。建议先烹饪。","animal_fat":"可为简易厨房和蒸馏器供热，也可保留用于其它加工。","raw_water":"可直接饮用，但有患肠胃病的风险。建议先烧开。","garlic":"生食可缓解饥饿并治愈寄生虫，但影响心情。烹饪后不保留治疗作用。","fermented_liquid":"可饮用以放松心情，也可蒸馏为酒精。饮酒会在次日留下宿醉，影响精力上限。","whiskey":"可饮用以放松心情。饮酒会在次日留下较重宿醉，影响精力上限。"}
	if special.has(id):return special[id]
	var uses={"can":"可直接食用的耐储食品，用于补充饱腹。","ration":"便于携带的耐储干粮，用于补充饱腹。","water":"可安全饮用的净水。","bandage":"用于包扎并停止出血，但不能清除感染风险。","medicine":"用于恢复生命、清创并治疗部分肠胃疾病与寄生虫；不能治疗感冒和已发感染。","painkiller":"暂时缓解骨折导致的行动不便，不能治愈骨折。","strong_painkiller":"较持久地缓解骨折导致的行动不便，不能治愈骨折。","stimulant":"暂时提高体力上限，药效结束后会疲劳。药效或疲劳期间不可重复使用。","sleeping_pill":"帮助解除失眠，不直接恢复精神或精力。","guitar":"持有时可演奏以舒缓心情。需要在家园静止演奏，移动会取消。"}
	if uses.has(id):return uses[id]
	if definition.has("cooked_hunger"):
		var benefits={"warm":"食用可获得暖胃效果。","sweet":"食用可获得甜头效果。","coffee":"饮用可提神。","spicy":"食用可获得辣爽效果。"}
		return "加工后的食物，可以充饥。"+("也能改善心情。" if float(definition.get("food_sanity",0))>0 else "")+benefits.get(definition.get("food_buff",""),"")+("需要及时食用。" if definition.has("shelf_days") else "便于长期储存。")
	if definition.has("raw_hunger"):return "可生食充饥，也可用于加工。"+("生食会影响心情。" if float(definition.get("raw_sanity",-2))<0 else "")
	if definition.get("carcass",false):return "猎获的动物尸体，需要在屠宰台处理。请尽快加工，避免变质。"
	if definition.has("armor_reduction"):return "装备后抵御攻击，受击会磨损并逐渐消耗使用寿命。可在缝纫台修补或拆解。"
	if definition.has("gear_group"):return "装备后可降低引起丧尸注意的范围。"+("只在夜间生效。" if id=="night_suit" else "移动时生效。" if definition.gear_group=="footwear" else "")
	if definition.has("pack_bonus"):return "装备后扩充随身收纳空间，同时只能装备一个背包。"
	# Legacy descriptions mix narrative and exact stats; preserve only prose clauses.
	var numeric:=RegEx.new();numeric.compile("[0-9%％]")
	var lines: PackedStringArray=[]
	var text: String=str(definition.get("description",""))
	for clause in text.replace("；","。").replace("\n","。").split("。",false):
		if numeric.search(clause)==null:lines.append(clause)
	if not lines.is_empty():return "。".join(lines)+"。"
	return "可用于制作、建设或交换的物资。"

static func weapon(id: String) -> int:
	return ["knife", "club", "axe"].find(id)

static func quality(id: String) -> int: return int(QUALITY.data.items.get(id,1))
static func quality_color(grade: int) -> Color: return Color(QUALITY.data.levels[str(clampi(grade,1,6))].color)
static func name_color(id: String) -> Color: return quality_color(quality(id))
static func paint_name(label: Label,id: String) -> void:
	label.set_meta("item_name",id)
	label.add_theme_color_override("font_color",name_color(id))
