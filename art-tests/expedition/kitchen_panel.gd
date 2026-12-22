extends "res://expedition/workbench_panel.gd"
const KitchenOrder = preload("res://systems/kitchen_order.gd")
const FOOD = preload("res://expedition/data/kitchen_recipes.json")
var fuel_left := 0.0
var fuel_id := ""
var meat_source := "raw_meat"
var staple_source := "rice"
const FUEL_HEAT={"charcoal":10.0,"animal_fat":25.0}
func fuel_capacity() -> float:return float(FUEL_HEAT.get(fuel_id,10.0))
func _init():
	RECIPES=FOOD.data.filter(func(recipe): return not recipe.get("electric_only",false)).duplicate(true); station_title="简易厨房"; CATEGORIES=["全部","食物","净水","材料"]
func category(recipe: Dictionary) -> String: return "净水" if recipe.id=="WATER-001" else "材料" if recipe.id=="MAT-006" else "食物"
func spec() -> Dictionary:
	if order.state in ["ready","working"]: return order.recipe
	return preview_recipe(RECIPES[choice])
func preview_recipe(recipe: Dictionary) -> Dictionary:
	var entry: Dictionary=recipe.duplicate(true)
	if entry.get("meat_choice",false):
		entry.inputs.erase("raw_meat");entry.inputs.erase("smoked_meat");entry.inputs[meat_source]=1
	if entry.get("staple_choice",false):
		entry.inputs.erase("rice");entry.inputs.erase("flour");entry.inputs[staple_source]=1
	var sources=arena.construction.shared_sources(); sources.append({"grid":arena.bag}); sources.append({"grid":left})
	if entry.inputs.has("raw_water"):
		var raw:=0
		for source in sources: raw+=source.grid.count("raw_water")
		var required:=int(entry.inputs.raw_water); var used:=mini(required,int(raw/maxi(1,batch_count)))
		entry.inputs.erase("raw_water")
		if used>0: entry.inputs.raw_water=used
		if used<required: entry.inputs.water=required-used
	if not entry.has("vegetables") and not entry.has("distinct_vegetables"): return entry
	var stock: Dictionary={}
	for crop in arena.homestead.CROPS.data:
		if crop.get("cooked_ingredient",crop.id in ["potato","cabbage","carrot"]):stock[crop.id]=0
	if entry.get("bottling",false):
		for id in ["strawberry","watermelon","grape","cooked_meal"]:stock[id]=0
	for source in sources:
		for id in stock: stock[id]+=source.grid.count(id)
	var distinct: int=int(entry.get("distinct_vegetables",0))
	var best: Dictionary=({"potato":1,"cabbage":1} if distinct==2 else {"potato":1,"cabbage":1,"carrot":1}) if distinct>0 else {"potato":int(entry.get("vegetables",2))}; var missing:=2147483647
	var combinations: Array=[]; var vegetables: Array=stock.keys()
	for i in range(vegetables.size()):
		if int(entry.get("vegetables",2))==1 and not entry.has("distinct_vegetables"):
			combinations.append({vegetables[i]:1}); continue
		for j in range(i+1 if entry.has("distinct_vegetables") else i,vegetables.size()):
			if entry.has("distinct_vegetables"):
				if distinct==2:combinations.append({vegetables[i]:1,vegetables[j]:1})
				else:
					for k in range(j+1,vegetables.size()): combinations.append({vegetables[i]:1,vegetables[j]:1,vegetables[k]:1})
			else:
				var combo: Dictionary={}; combo[vegetables[i]]=1; combo[vegetables[j]]=int(combo.get(vegetables[j],0))+1; combinations.append(combo)
	for combination in combinations:
		var absent:=0
		for id in combination: absent+=maxi(0,int(combination[id])*batch_count-int(stock[id]))
		if absent<missing: best=combination; missing=absent
	for id in stock: entry.inputs.erase(id)
	entry.inputs.merge(best,true)
	return entry
func accepts(id: String) -> bool:
	if id in ["raw_meat","smoked_meat","flour","rice","grape","strawberry","cooked_meal","watermelon"]:return true
	for crop in arena.homestead.CROPS.data:
		if crop.id==id and crop.get("cooked_ingredient",crop.id in ["potato","cabbage","carrot"]):return true
	if id in ["potato","cabbage","carrot","tomato","cucumber","raw_water","water","cloth"]: return true
	for entry in RECIPES:
		if entry.inputs.has(id): return true
	return false
func approve_without_fuel() -> bool: return super.approve()
func rebuild_without_fuel():
	super.rebuild()
	build_alternative_selector()
func build_alternative_selector() -> void:
	if not active:return
	var recipe: Dictionary=RECIPES[choice]
	if not recipe.get("meat_choice",false) and not recipe.get("staple_choice",false):return
	status.hide()
	var selector:=OptionButton.new();selector.name="IngredientAlternative";selector.position=Vector2(120,174);selector.size=Vector2(140,22);selector.add_theme_font_size_override("font_size",9)
	var meat: bool=recipe.get("meat_choice",false)
	selector.add_item("肉源：生肉" if meat else "主食：米");selector.add_item("肉源：熏肉" if meat else "主食：面粉")
	selector.select(0 if (meat_source=="raw_meat" if meat else staple_source=="rice") else 1);selector.disabled=order.state in ["ready","working"]
	selector.item_selected.connect(func(index):change_alternative(meat,index));frame.add_child(selector)
func change_alternative(meat: bool,index: int) -> void:
	if order.state in ["ready","working"] or not return_recipe_materials():return
	if meat:meat_source="raw_meat" if index==0 else "smoked_meat"
	else:staple_source="rice" if index==0 else "flour"
	prepare_materials(true);rebuild()
func process_without_fuel(delta: float): super._process(delta)
func create_order():
	var result=KitchenOrder.new(); result.kitchen=self; return result
func approve() -> bool:
	if not spec().get("cold",false) and fuel_left<=0: return reject_start("请先装入木炭或油脂")
	return super.approve()
func rebuild() -> void:
	super.rebuild()
	build_alternative_selector()
	if not active: return
	text("冷加工 · 无需燃料" if spec().get("cold",false) else "燃料%.1f · 3/批" % fuel_left,Vector2(120,8)).add_theme_font_size_override("font_size",8)
	var add=button("装木炭",Vector2(244,5),58,load_fuel); add.disabled=fuel_left>0
	var fat=button("装油脂",Vector2(306,5),58,func():load_fuel("animal_fat"));fat.disabled=fuel_left>0
	var remove=button("取出",Vector2(368,5),44,unload_fuel); remove.disabled=fuel_left<=0 or not is_equal_approx(fuel_left,fuel_capacity())
	add.tooltip_text="装入木炭；部分消耗保留在设备内"
	fat.tooltip_text="装入油脂；部分消耗保留在设备内"
	remove.tooltip_text="只可取出完整未耗的一份燃料；已耗燃料不退款"
	if fuel_left<=0 and order.state in ["ready","working"] and not order.recipe.get("cold",false): status.text="缺燃料，进度保留；装木炭后继续"
func load_fuel(id: String="charcoal") -> bool:
	if fuel_left>0 or not FUEL_HEAT.has(id): return false
	var plan=arena.construction.plan({"inputs":{id:1}})
	if not plan.missing.is_empty(): arena.message("缺少"+arena.Items.info(id).name); return false
	for entry in plan.lines: consume(entry.grid,entry.id,entry.quantity)
	arena.sync_store(-1); fuel_id=id;fuel_left=fuel_capacity();order.issue=""; rebuild(); return true
func unload_fuel() -> bool:
	if fuel_left<=0 or not is_equal_approx(fuel_left,fuel_capacity()): arena.message("部分消耗燃料须留在设备内"); return false
	if arena.bag.add(fuel_id if fuel_id!="" else "charcoal",1)>0: arena.message("背包装不下，燃料留在设备内"); return false
	fuel_left=0; fuel_id=""; rebuild(); return true
func _process(delta: float) -> void:
	super._process(delta)
	if not active and order.state in ["ready","working"] and fuel_left<=0 and status.visible and not order.recipe.get("cold",false): status.text="缺燃料 · 打开厨房添加"
