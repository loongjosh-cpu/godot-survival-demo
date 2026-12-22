extends Control
const Order = preload("res://systems/work_order.gd")
const InputGrid = preload("res://expedition/work_input.gd")
const Bag = preload("res://expedition/bag.gd")
const Items = preload("res://expedition/items.gd")
const Catalog = preload("res://expedition/recipe_catalog.gd")
const ItemWidget = preload("res://expedition/item_widget.gd")
const Surface = preload("res://expedition/inventory_surface.gd")
var RECIPES: Array = Catalog.all()
var station_id := "workbench"
var station_title := "制造台"
var arena
var order = Order.new()
var left = InputGrid.new(6,6)
# Compatibility accessor: output is the live backpack, never a hidden station inventory.
var right:
	get: return arena.bag if arena!=null else null
var frame := Panel.new()
var status := Label.new()
var meter := ProgressBar.new()
var active := false
var menu_open: bool:
	get: return active
var panel:
	get: return frame
var material_origins: Dictionary = {}
var choice := 0
var batch_count := 1
var surfaces: Dictionary = {}
var work_clock_spent := 0.0
var recipe_scroll: ScrollContainer
var recipe_buttons: Array = []
var recipe_scroll_position := 0
var recipe_category := "全部"
var CATEGORIES = ["全部","基础材料","结构组件","电子组件","净水组件","医疗","工具"]

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	mouse_filter=MOUSE_FILTER_IGNORE
	frame.position=Vector2(8,8); frame.size=Vector2(464,254)
	frame.theme=arena.ui.panel.theme.duplicate(); frame.add_theme_stylebox_override("panel",box_style("15231e","63765d",5)); add_child(frame)
	frame.theme.set_stylebox("normal","Button",box_style("293d31","51654e",3)); frame.theme.set_stylebox("hover","Button",box_style("3a5240","9aab79",3)); frame.theme.set_stylebox("pressed","Button",box_style("465d43","c7bb83",3))
	frame.theme.set_font_size("font_size","Button",9); frame.theme.set_font_size("font_size","SpinBox",9)
	frame.theme.default_font_size=9
	frame.theme.set_stylebox("focus","Button",StyleBoxEmpty.new()); frame.theme.set_stylebox("focus","OptionButton",StyleBoxEmpty.new())
	meter.position=Vector2(18,219); meter.size=Vector2(126,8); meter.show_percentage=false; add_child(meter)
	var track:=box_style("24362b","",1); track.set_content_margin_all(0)
	var fill:=box_style("a59664","",1); fill.set_content_margin_all(0)
	meter.add_theme_stylebox_override("background",track); meter.add_theme_stylebox_override("fill",fill)
	meter.custom_minimum_size=Vector2(126,4)
	status.position=Vector2(18,232); status.size=Vector2(440,24); status.add_theme_font_size_override("font_size",9); status.theme=frame.theme; add_child(status)
	frame.hide(); meter.hide(); status.hide()

func text(value: String, point: Vector2, width := 0) -> Label:
	var label := Label.new(); label.text=value; label.position=point; label.add_theme_font_size_override("font_size",9)
	if width>0: label.custom_minimum_size.x=width; label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	frame.add_child(label); return label
func button(value: String, point: Vector2, width: int, action: Callable) -> Button:
	var b := Button.new(); b.text=value; b.position=point; b.size=Vector2(width,22); b.add_theme_font_size_override("font_size",9); b.pressed.connect(action); frame.add_child(b); return b
func open() -> void:
	if arena.phase!="home": return
	if arena.home_site!=null and not arena.home_site.accessible(station_id): arena.message("请走到"+station_title+"旁"); return
	arena.stop_sleep(); arena.ui.menu_open=false; active=true; visible=true
	arena.ui.rebuild(); rebuild()
func close() -> void:
	if get_viewport().gui_is_dragging(): get_viewport().gui_cancel_drag()
	active=false; frame.hide(); arena.ui.rebuild()
func select_recipe(spec: Dictionary) -> void:
	if order.state in ["ready","working"]: return
	if spec.id!=RECIPES[choice].id and not return_recipe_materials(): return
	for i in range(RECIPES.size()):
		if RECIPES[i].id==spec.id: choice=i; break
	prepare_materials(true)
func return_recipe_materials() -> bool:
	# Plan every refund before changing any live inventory. Full stores cannot lose items.
	var destinations: Array=[arena.bag]
	for source in arena.construction.shared_sources():
		if not destinations.has(source.grid): destinations.append(source.grid)
	for origins in material_origins.values():
		for origin in origins:
			if not destinations.has(origin.grid): destinations.append(origin.grid)
	var probes: Array=[]
	for inventory in destinations:
		var probe=Bag.new(inventory.columns,inventory.rows); probe.entries=inventory.entries.duplicate(true); probes.append(probe)
	var origins: Dictionary={}
	for id in material_origins: origins[id]=material_origins[id].duplicate(true)
	for entry in left.entries:
		var rest: int=entry.quantity
		for origin in origins.get(entry.id,[]):
			var take: int=mini(rest,int(origin.quantity))
			var index: int=destinations.find(origin.grid)
			var remaining: int=probes[index].add(entry.id,take,float(entry.get("expires_at",-1)),entry)
			rest-=take-remaining; origin.quantity-=take-remaining
			if rest==0: break
		for probe in probes:
			if rest==0: break
			rest=probe.add(entry.id,rest,float(entry.get("expires_at",-1)),entry)
		if rest>0:
			arena.message("原料无法退回：背包及共享仓储已满，请先腾出空间")
			return false
	for i in range(destinations.size()): destinations[i].entries=probes[i].entries
	left.entries.clear(); material_origins.clear(); arena.sync_store(-1)
	return true

func spec() -> Dictionary: return RECIPES[choice]
func grid(source: String):
	if source=="left": return left
	if source=="right": return right
	return arena.bag
func icon(id: String) -> Texture2D: return arena.ui.icon(id)
func available(source: String, entry: Dictionary) -> int:
	return left.available(entry) if source=="left" else int(entry.quantity)
func accepts(id: String) -> bool:
	for recipe in RECIPES:
		if recipe.inputs.has(id): return true
	return false

func build_grid(source: String, point: Vector2) -> void:
	var inventory = grid(source)
	var board = Surface.new(); board.inventory_ui=self; board.target=source; board.position=point; board.scale=Vector2.ONE*(16.0/19.0); board.size=Vector2(inventory.columns*19,inventory.rows*19); frame.add_child(board); surfaces[source]=board
	board.draw.connect(func():
		for y in range(inventory.rows):
			for x in range(inventory.columns):
				board.draw_rect(Rect2(x*19,y*19,18,18),Color("263b36")))
	for i in range(inventory.entries.size()):
		var entry: Dictionary=inventory.entries[i]; var size: Vector2i=Items.info(entry.id).size
		var widget = ItemWidget.new(); widget.inventory_ui=self; widget.source=source; widget.item_id=entry.id; widget.index=i
		widget.position=Vector2(entry.x,entry.y)*19; widget.size=Vector2(size)*19-Vector2.ONE; widget.icon=icon(entry.id); widget.expand_icon=true; widget.add_theme_constant_override("icon_max_width",16); widget.tooltip_text=Items.info(entry.id).name
		widget.add_theme_stylebox_override("normal",StyleBoxEmpty.new()); widget.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
		var highlight:=box_style("3c5140","617852",1); highlight.set_content_margin_all(0)
		widget.add_theme_stylebox_override("hover",highlight); widget.add_theme_stylebox_override("pressed",highlight)
		if int(entry.get("locked",0))>0: widget.modulate=Color("919b84"); widget.tooltip_text+=" · 部分数量已锁定"
		board.add_child(widget)
		var qty := Label.new(); qty.text=str(available(source,entry)); qty.position=widget.position+Vector2(widget.size.x-12,widget.size.y-12); qty.mouse_filter=MOUSE_FILTER_IGNORE; qty.add_theme_font_size_override("font_size",8); board.add_child(qty)
		if int(entry.get("locked",0))>0:
			var lock := Label.new(); lock.text="锁%d" % int(entry.locked); lock.position=widget.position; lock.mouse_filter=MOUSE_FILTER_IGNORE; lock.add_theme_font_size_override("font_size",8); board.add_child(lock)

func box_style(background: String,border: String,radius := 3) -> StyleBoxFlat:
	var style:=StyleBoxFlat.new(); style.bg_color=Color(background); style.set_border_width_all(0); style.set_corner_radius_all(radius); style.set_content_margin_all(4); return style
func tile_style(selected := false) -> StyleBoxFlat:
	var style:=box_style("3c5140","425847",3)
	if not selected: style.bg_color=Color.TRANSPARENT
	return style
func picture(id: String, point: Vector2, size: Vector2) -> TextureRect:
	var image=load("res://expedition/item_name_picture.gd").new(); image.inventory_ui=self; image.item_id=id; image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.texture=icon(id); image.position=point; image.size=size
	image.tooltip_text=Items.info(id).name+"\n"+Items.info(id).description; image.mouse_filter=MOUSE_FILTER_STOP; frame.add_child(image); image.size=size; return image
func category(recipe: Dictionary) -> String:
	if recipe.id=="FOOD-047":return "工具"
	if recipe.id in ["GEAR-017","GEAR-018","GEAR-019","GEAR-020","GEAR-023","GEAR-025"]:return "工具"
	if Items.info(str(recipe.outputs.keys()[0])).get("medical",false) or recipe.outputs.has("bandage"):return "医疗"
	var id: String=recipe.outputs.keys()[0]
	if id in ["plank","sheet","fasteners","wire","adhesive"]: return "基础材料"
	if id in ["mechanical_module","reinforced_plate","well_kit","polymer","carbon_plate","advanced_container","glass_jar"]: return "结构组件"
	if id=="filter_module": return "净水组件"
	return "电子组件"
func change_category(index: int) -> void:
	recipe_category=CATEGORIES[index]; recipe_scroll_position=0
	if is_instance_valid(recipe_scroll): recipe_scroll.scroll_vertical=0
	rebuild()
func material_count(id: String) -> int:
	var owned: int=left.count(id)+arena.bag.count(id)
	for source in arena.construction.shared_sources(): owned+=source.grid.count(id)
	return owned
func preview_recipe(recipe: Dictionary) -> Dictionary: return recipe
func recipe_ready(recipe: Dictionary) -> bool:
	for id in recipe.inputs:
		if material_count(id)<int(recipe.inputs[id])*batch_count: return false
	return true
func change_batch(amount: int) -> void:
	batch_count=clampi(batch_count+amount,1,20)
	rebuild()
func build_recipe_list() -> void:
	recipe_buttons.clear()
	recipe_scroll=ScrollContainer.new(); recipe_scroll.name="RecipeScroll"; recipe_scroll.position=Vector2(296,62); recipe_scroll.size=Vector2(156,180)
	recipe_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED; recipe_scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO; frame.add_child(recipe_scroll)
	var column:=GridContainer.new(); column.columns=2; column.name="RecipeCards"; column.add_theme_constant_override("h_separation",8); column.add_theme_constant_override("v_separation",6); recipe_scroll.add_child(column)
	for i in range(RECIPES.size()):
		var recipe: Dictionary=preview_recipe(RECIPES[i])
		if recipe_category!="全部" and category(recipe)!=recipe_category: continue
		var id: String=recipe.outputs.keys()[0]
		var card=load("res://expedition/item_name_button.gd").new(); card.inventory_ui=self; card.item_id=id; card.name="Recipe_"+str(recipe.id); card.custom_minimum_size=Vector2(60,46); card.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN; card.icon=icon(id); card.expand_icon=true
		card.add_theme_constant_override("icon_max_width",26); card.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER; card.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP; card.add_theme_stylebox_override("normal",tile_style(i==choice)); card.add_theme_stylebox_override("hover",tile_style(true))
		var caption:=Label.new(); caption.text=recipe.name; caption.position=Vector2(1,31); caption.size=Vector2(58,12); caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; caption.add_theme_font_size_override("font_size",8); caption.mouse_filter=MOUSE_FILTER_IGNORE; Items.paint_name(caption,id); card.add_child(caption)
		if not recipe_ready(recipe):
			var grey:=ShaderMaterial.new(); grey.shader=load("res://expedition/unavailable.gdshader"); card.material=grey
		card.disabled=order.state in ["ready","working"]
		card.tooltip_text=recipe.name; card.tooltip_extra="产出%d · %d游戏分钟 · 精力%d/批" % [int(recipe.outputs[id]),int(recipe.minutes),int(recipe.energy)]
		card.pressed.connect(select_recipe.bind(recipe)); column.add_child(card); recipe_buttons.append(card)
	var bar:=recipe_scroll.get_v_scroll_bar(); bar.custom_minimum_size.x=6
	bar.add_theme_stylebox_override("grabber",tile_style(true)); bar.add_theme_stylebox_override("grabber_highlight",tile_style(true))
	recipe_scroll.set_deferred("scroll_vertical",recipe_scroll_position)
func rebuild() -> void:
	if not active: return
	if is_instance_valid(recipe_scroll) and recipe_scroll.is_inside_tree(): recipe_scroll_position=recipe_scroll.scroll_vertical
	for child in frame.get_children(): frame.remove_child(child); child.queue_free()
	surfaces.clear(); frame.show(); status.show(); meter.hide()
	text(station_title,Vector2(12,7)).add_theme_font_size_override("font_size",11)
	var exit_button:=button("×",Vector2(426,4),26,close); exit_button.tooltip_text="关闭 · Esc"
	exit_button.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	for entry in [["原料",Vector2(12,32)],["配方",Vector2(120,32)]]:
		text(entry[0],entry[1]).add_theme_color_override("font_color",Color("adb9a4"))
	var filter:=OptionButton.new(); filter.name="RecipeCategory"; filter.position=Vector2(296,32); filter.size=Vector2(156,22); filter.add_theme_font_size_override("font_size",9)
	filter.add_theme_stylebox_override("normal",box_style("293d31","51654e",3)); filter.add_theme_stylebox_override("hover",box_style("3a5240","9aab79",3)); filter.add_theme_constant_override("arrow_margin",4)
	for item in CATEGORIES: filter.add_item(item)
	filter.select(CATEGORIES.find(recipe_category)); filter.item_selected.connect(change_category); frame.add_child(filter)
	build_grid("left",Vector2(12,46))
	var result_id: String=spec().outputs.keys()[0]
	var name_label:=text(spec().name,Vector2(120,49)); name_label.size=Vector2(140,16); name_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; name_label.add_theme_font_size_override("font_size",11); Items.paint_name(name_label,result_id)
	picture(result_id,Vector2(163,68),Vector2(36,26)); text("×%d" % (int(spec().outputs[result_id])*batch_count),Vector2(206,77))
	text("%d分 · 精力%d / 批" % [int(spec().minutes),int(spec().energy)],Vector2(126,96)).add_theme_font_size_override("font_size",8)
	var index:=0
	for id in spec().inputs:
		var point:=Vector2(120,113+index*(15 if spec().inputs.size()>3 else 19))
		picture(id,point,Vector2(16,16))
		var ingredient:=text(Items.info(id).name,point+Vector2(20,1)); ingredient.add_theme_font_size_override("font_size",8); Items.paint_name(ingredient,id)
		var owned: int=material_count(id); var need: int=int(spec().inputs[id])*batch_count
		var number_label:=text("%d / %d" % [owned,need],point+Vector2(87,1)); number_label.add_theme_font_size_override("font_size",8); number_label.add_theme_color_override("font_color",Color("b4c98e" if owned>=need else "d99a80"))
		number_label.tooltip_text="拥有 / 需求（原料格、背包、共享仓储）"; index+=1

	text("背包",Vector2(12,152)); build_grid("bag",Vector2(12 if arena.bag.columns>5 else 28,167))
	if arena.bag.columns>6: surfaces.bag.scale=Vector2.ONE*(96.0/(arena.bag.columns*19.0))
	text("批数",Vector2(120,201))
	var count:=HBoxContainer.new(); count.name="BatchCount"; count.position=Vector2(154,196); count.size=Vector2(106,22); count.add_theme_constant_override("separation",4); frame.add_child(count)
	var minus:=Button.new(); minus.text="−"; minus.custom_minimum_size=Vector2(24,22); minus.pressed.connect(change_batch.bind(-1)); minus.disabled=order.state in ["ready","working"] and has_method("advance_background"); count.add_child(minus)
	var number:=Label.new(); number.name="Value"; number.text=str(batch_count); number.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; number.size_flags_horizontal=Control.SIZE_EXPAND_FILL; count.add_child(number)
	var plus:=Button.new(); plus.text="+"; plus.custom_minimum_size=Vector2(24,22); plus.pressed.connect(change_batch.bind(1)); plus.disabled=minus.disabled; count.add_child(plus)
	var craft:=button("制作",Vector2(120,225),140,approve); craft.name="CraftButton"; craft.size.y=20
	craft.disabled=not recipe_ready(spec())
	if order.state in ["ready","working"]:
		craft.pressed.disconnect(approve); craft.pressed.connect(cancel); craft.text="取消制作"; craft.disabled=false
		if not has_method("advance_background"):
			craft.size.x=68;craft.text="取消"
			var add=button("追加同种",Vector2(192,225),68,append_same);add.name="AppendSameRecipe";add.size.y=20
	if not recipe_ready(spec()) and order.state not in ["ready","working"]: craft.text="材料不足"
	craft.add_theme_stylebox_override("disabled",box_style("29382f","",3))
	craft.add_theme_stylebox_override("normal",box_style("a59664","c7bb83",3)); craft.add_theme_color_override("font_color",Color("15231e")); craft.tooltip_text="排队后关闭界面，在制造台旁长按E加工"
	build_recipe_list()
	status.position=frame.position+Vector2(120,172); status.size=Vector2(140,20)
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; status.add_theme_font_size_override("font_size",8); status.add_theme_color_override("font_color",Color("d7a680"))
	status.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	status.visible=true; status.text="材料齐全 · 制作后长按E" if recipe_ready(spec()) and order.issue=="" else "缺少材料 · 查看上方需求" if not prepare_plan().missing.is_empty() else order.issue; status.tooltip_text=order.issue; status.clip_text=true; status.size=Vector2(140,20)
	status.add_theme_color_override("font_color",Color("adb9a4" if recipe_ready(spec()) else "d7a680"))
	if order.state in ["ready","working"]:
		meter.position=frame.position+Vector2(120,166); meter.size=Vector2(140,4); meter.show(); meter.value=order.progress*100
		status.text="已完成 %d / %d · 松手暂停" % [order.completed,order.quantity] if order.issue=="" else order.issue

func prepare_plan() -> Dictionary:
	var sources: Array=arena.construction.shared_sources() if arena.construction!=null else [{"grid":arena.grid_for_store(),"label":"共享材料柜"}]
	sources.append({"grid":arena.bag,"label":"背包"})
	var entries: Array=[]; var missing := {}; var bag_used:=false
	for id in spec().inputs:
		var rest := maxi(0,int(spec().inputs[id])*batch_count-left.count(id))
		for source in sources:
			var take := mini(rest,source.grid.count(id))
			if take>0: entries.append({"grid":source.grid,"id":id,"quantity":take,"label":source.label}); bag_used=bag_used or source.label=="背包"
			rest-=take
		if rest>0: missing[id]=rest
	return {"entries":entries,"missing":missing,"bag":bag_used}
func prepare_materials(_allow_backpack := true,allow_active:=false) -> bool:
	if order.state in ["ready","working"] and not allow_active: arena.message("先完成或取消当前队列"); return false
	var plan := prepare_plan()
	if not plan.missing.is_empty():
		var missing: Array[String]=[]
		for id in plan.missing: missing.append("%s ×%d" % [Items.info(id).name,int(plan.missing[id])])
		order.issue="缺少："+"、".join(missing); arena.message(order.issue)
		if active: rebuild()
		return false
	order.issue=""
	var probe = InputGrid.new(6,6); probe.entries=left.entries.duplicate(true)
	for entry in plan.entries:
		var remaining: int=int(entry.quantity)
		# Match consume()'s reverse-stack selection without coalescing instance timestamps.
		for i in range(entry.grid.entries.size()-1,-1,-1):
			var record: Dictionary=entry.grid.entries[i]
			if record.id!=entry.id:continue
			var take:=mini(remaining,int(record.quantity))
			if probe.add(record.id,take,float(record.get("expires_at",-1)),record)>0:
				order.issue="原料格空间不足";arena.message(order.issue)
				if active:rebuild()
				return false
			remaining-=take
			if remaining==0:break
	for entry in plan.entries:
		if not material_origins.has(entry.id): material_origins[entry.id]=[]
		material_origins[entry.id].append({"grid":entry.grid,"quantity":int(entry.quantity)})
		consume(entry.grid,entry.id,int(entry.quantity))
	left.entries=probe.entries; arena.sync_store(-1); rebuild(); return true
func consume(inventory, id: String, amount: int) -> void:
	for i in range(inventory.entries.size()-1,-1,-1):
		if inventory.entries[i].id!=id: continue
		var take := mini(amount,int(inventory.entries[i].quantity)); inventory.remove(i,take); amount-=take
		if amount==0: return
func reject_start(reason: String) -> bool:
	order.issue=reason; arena.message(reason)
	if active: rebuild()
	return false
func approve() -> bool:
	if not arena.labor_allowed(true):return false
	if order.state in ["working","ready"]: return reject_start("已有制作队列；完成后再准备新组")
	if arena.survival.energy<=0: return reject_start("精力为0，休息后才能工作")
	if arena.health<=20 or not arena.survival.can_accelerate(): return reject_start("生命过低或饥渴归零，补给治疗后才能工作")
	if not prepare_materials(true): return false
	order=create_order(); order.configure(spec(),batch_count,left,arena.bag); order.deliver=deliver_outputs
	if not order.begin_unit(): arena.message(order.issue); order.state="idle"; rebuild(); return false
	work_clock_spent=0; arena.message("已准备制作：在"+station_title+"旁长按E，松手暂停"); close()
	if arena.home_site!=null: arena.home_site.update_work_preview()
	return true
func cancel() -> void:
	order.cancel(); arena.message("未完成批已解锁；成品保留，已耗时间/精力不退"); rebuild()
func append_same() -> bool:
	if has_method("advance_background") or order.state not in ["ready","working"] or spec()!=order.recipe:return false
	if not arena.labor_allowed(true) or arena.health<=20 or arena.survival.energy<=0 or not arena.survival.can_accelerate():return false
	var added:=batch_count
	# Existing unlocked inputs belong to already queued batches; include those in the fill target.
	batch_count=order.quantity-order.completed-(1 if order.state=="working" else 0)+added
	var prepared:=prepare_materials(true,true);batch_count=added
	if not prepared:rebuild();return false
	if not order.append_group(spec(),added):return false
	close();arena.message("已追加同种制作，当前组工时与进度保持不变");return true
func collect() -> void: arena.message("成品已自动放入背包；溢出物品在设施旁")
func take_all(source: String) -> void:
	if source not in ["left","bag"]: return
	var inventory=grid(source)
	for i in range(inventory.entries.size()-1,-1,-1): transfer_item(source,inventory.entries[i].id,i)
	if active: rebuild()

func show_item(_source: String, id: String, _index: int=-1) -> void:
	status.text=Items.info(id).name; status.tooltip_text=Items.info(id).description; Items.paint_name(status,id)
func transfer_item(source: String, _id: String, index: int, single:=false, half:=false) -> void:
	if source not in ["left","bag"]: return
	var inventory=grid(source)
	if index<0 or index>=inventory.entries.size(): return
	var entry: Dictionary=inventory.entries[index]; var amount := available(source,entry)
	amount=1 if single and amount>0 else maxi(1,ceili(amount/2.0)) if half and amount>0 else amount
	if amount<=0: return
	var target = left if source=="bag" else arena.bag
	if source=="bag" and not accepts(entry.id): arena.message("这个物品不是"+station_title+"原料"); return
	var rest: int=target.add(entry.id,amount,float(entry.get("expires_at",-1)),entry); inventory.remove(index,amount-rest)
	if active: rebuild()
func drag_data(source: String, id: String, index: int, split:=false, half:=false) -> Dictionary:
	var inventory=grid(source)
	if index<0 or index>=inventory.entries.size(): return {}
	var entry: Dictionary=inventory.entries[index]; var amount:=available(source,entry)
	if amount<=0: return {}
	return {"source":source,"id":id,"index":index,"entry":entry.duplicate(true),"quantity":maxi(1,ceili(amount/2.0)) if half else 1 if split else amount}
func valid_drag(data) -> bool:
	if not active or not data is Dictionary or not data.has_all(["source","id","index","entry","quantity"]): return false
	if str(data.source) not in ["bag","left"]: return false
	var inventory=grid(data.source); var index:=int(data.index)
	return arena.phase=="home" and index>=0 and index<inventory.entries.size() and inventory.entries[index]==data.entry and inventory.entries[index].id==data.id and int(data.quantity)>0 and int(data.quantity)<=available(data.source,inventory.entries[index])
func cell(at: Vector2, data: Dictionary) -> Vector2i:
	return Vector2i(floori(at.x/19),floori(at.y/19))-data.get("grab_cell",Vector2i.ZERO)
func can_drop(target: String, at: Vector2, data) -> bool:
	if not valid_drag(data): return false
	if target not in ["left","bag"]: return false
	if target=="left" and not accepts(data.id): return false
	var inventory=grid(target); var probe = InputGrid.new(inventory.columns,inventory.rows) if target=="left" else Bag.new(inventory.columns,inventory.rows)
	probe.entries=inventory.entries.duplicate(true); var point:=cell(at,data)
	if target==data.source: return probe.drag_entry(data.index,point.x,point.y,data.quantity)
	return probe.add_at(data.id,data.quantity,point.x,point.y,-1,data.entry)<int(data.quantity)
func drop(target: String, at: Vector2, data) -> void:
	if not can_drop(target,at,data): return
	var point:=cell(at,data); var inventory=grid(target)
	if target==data.source: inventory.drag_entry(data.index,point.x,point.y,data.quantity)
	else:
		var rest: int=inventory.add_at(data.id,data.quantity,point.x,point.y,float(data.entry.get("expires_at",-1)),data.entry); grid(data.source).remove(data.index,int(data.quantity)-rest)
	rebuild()
func can_drop_on_item(source: String, index: int, at: Vector2, data) -> bool:
	var inventory=grid(source)
	if index<0 or index>=inventory.entries.size(): return false
	return can_drop(source,Vector2(inventory.entries[index].x,inventory.entries[index].y)*19+at,data)
func drop_on_item(source: String, index: int, at: Vector2, data) -> void:
	var inventory=grid(source)
	if index<0 or index>=inventory.entries.size(): return
	drop(source,Vector2(inventory.entries[index].x,inventory.entries[index].y)*19+at,data)
func _process(_delta: float) -> void:
	if arena.home_site==null or not arena.home_site.stations.has(station_id) or arena.home_site.stations[station_id].get("maintenance",false):
		meter.hide();status.hide();return
	if arena.phase!="home":
		meter.hide(); status.hide(); return
	if active: return
	var working: bool=order.state in ["ready","working"] and arena.home_site!=null and arena.home_site.level==arena.home_site.stations[station_id].floor
	meter.visible=working; status.visible=working
	if working:
		var station_screen: Vector2=arena.home_site.get_global_transform_with_canvas()*arena.home_site.stations[station_id].position
		meter.custom_minimum_size=Vector2(80,4); meter.position=station_screen+Vector2(-40,40); meter.size=Vector2(80,4)
		status.position=station_screen+Vector2(-60,46); status.size=Vector2(120,16)
		status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		meter.value=order.progress*100
		status.text="长按E · %d/%d · %d%%" % [order.completed,order.quantity,roundi(order.progress*100)]
		if arena.home_site!=null and not arena.home_site.accessible(station_id): status.text="已暂停 · 靠近长按E"
		if arena.survival.energy<=0: status.text="精力耗尽 · 已暂停"
		if order.issue!="": status.text=order.issue+"；打开"+station_title+"处理后续作"

func advance_work(delta: float) -> float:
	if arena.home_site.stations.get(station_id,{}).get("maintenance",false):return 0
	if not arena.labor_allowed():return 0
	if active or arena.phase!="home" or get_tree().paused or arena.sleeping or arena.health<=20 or not Input.is_physical_key_pressed(KEY_E): return 0
	if arena.home_site!=null and (not arena.home_site.accessible(station_id) or arena.player.velocity.length()>0.1): return 0
	var actual: float=order.advance(delta,arena.survival,arena.advance_calendar)
	work_clock_spent+=actual
	if actual>0 and order.state=="done": arena.message("制作完成：成品自动入包，溢出留在设施旁")
	return actual

func create_order(): return Order.new()
func deliver_outputs(outputs: Dictionary) -> bool:
	if arena.home_site==null or not arena.home_site.stations.has(station_id): return false
	var station: Dictionary=arena.home_site.stations[station_id]
	return arena.drops.deliver(outputs,station.position+Vector2(0,20),"home",station.floor)
