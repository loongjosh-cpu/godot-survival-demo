extends Control
const Order = preload("res://systems/work_order.gd")
const InputGrid = preload("res://expedition/work_input.gd")
const Bag = preload("res://expedition/bag.gd")
const Items = preload("res://expedition/items.gd")
const Catalog = preload("res://expedition/recipe_catalog.gd")
const ItemWidget = preload("res://expedition/item_widget.gd")
const Surface = preload("res://expedition/inventory_surface.gd")
var RECIPES: Array = Catalog.all()
var arena
var order = Order.new()
var left = InputGrid.new(6,6)
var right = Bag.new(6,6)
var frame := Panel.new()
var status := Label.new()
var meter := ProgressBar.new()
var active := false
var menu_open: bool:
	get: return active
var panel:
	get: return frame
var choice := 0
var batch_count := 1
var surfaces: Dictionary = {}
var work_clock_spent := 0.0
var recipe_scroll: ScrollContainer
var recipe_buttons: Array = []
var recipe_scroll_position := 0
var recipe_category := "全部"
const CATEGORIES = ["全部","基础材料","结构组件","电子组件","净水组件"]

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	mouse_filter=MOUSE_FILTER_IGNORE
	frame.position=Vector2(8,8); frame.size=Vector2(464,254)
	frame.theme=arena.ui.panel.theme.duplicate(); frame.add_theme_stylebox_override("panel",box_style("15231e","63765d",5)); add_child(frame)
	frame.theme.set_stylebox("normal","Button",box_style("293d31","51654e",3)); frame.theme.set_stylebox("hover","Button",box_style("3a5240","9aab79",3)); frame.theme.set_stylebox("pressed","Button",box_style("465d43","c7bb83",3))
	frame.theme.set_font_size("font_size","Button",9); frame.theme.set_font_size("font_size","SpinBox",9)
	frame.theme.default_font_size=9
	meter.position=Vector2(18,219); meter.size=Vector2(126,8); meter.show_percentage=false; add_child(meter)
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
	if arena.home_site!=null and not arena.home_site.accessible("workbench"): arena.message("请走到制作台旁"); return
	arena.stop_sleep(); arena.ui.menu_open=false; active=true; visible=true
	arena.ui.rebuild(); rebuild()
func close() -> void:
	if get_viewport().gui_is_dragging(): get_viewport().gui_cancel_drag()
	active=false; frame.hide(); arena.ui.rebuild()
func select_recipe(spec: Dictionary) -> void:
	if order.state in ["ready","working"]: return
	for i in range(RECIPES.size()):
		if RECIPES[i].id==spec.id: choice=i; break
	prepare_materials(true)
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
				board.draw_rect(Rect2(x*19,y*19,18,18),Color("263b36")); board.draw_rect(Rect2(x*19,y*19,18,18),Color("607369"),false))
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
	var style:=StyleBoxFlat.new(); style.bg_color=Color(background); style.border_color=Color(border); style.set_border_width_all(1); style.set_corner_radius_all(radius); style.set_content_margin_all(4); return style
func section(rect: Rect2) -> void:
	var pane:=Panel.new(); pane.position=rect.position; pane.size=rect.size; pane.mouse_filter=MOUSE_FILTER_IGNORE; pane.add_theme_stylebox_override("panel",box_style("1d2e25","344b3a",4)); frame.add_child(pane)
func tile_style(selected := false) -> StyleBoxFlat:
	return box_style("3c5140" if selected else "24372c","c7b77b" if selected else "425847",3)
func picture(id: String, point: Vector2, size: Vector2) -> TextureRect:
	var image:=TextureRect.new(); image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.texture=icon(id); image.position=point; image.size=size
	image.tooltip_text=Items.info(id).name+"\n"+Items.info(id).description; image.mouse_filter=MOUSE_FILTER_STOP; frame.add_child(image); return image
func category(recipe: Dictionary) -> String:
	var id: String=recipe.outputs.keys()[0]
	if id in ["plank","sheet","fasteners","wire","adhesive"]: return "基础材料"
	if id in ["mechanical_module","reinforced_plate"]: return "结构组件"
	if id=="filter_module": return "净水组件"
	return "电子组件"
func change_category(index: int) -> void:
	recipe_category=CATEGORIES[index]; recipe_scroll_position=0
	if is_instance_valid(recipe_scroll): recipe_scroll.scroll_vertical=0
	rebuild()
func change_batch(amount: int) -> void:
	if order.state in ["ready","working"]: return
	batch_count=clampi(batch_count+amount,1,20)
	frame.get_node("BatchCount/Value").text=str(batch_count)
func build_recipe_list() -> void:
	recipe_buttons.clear()
	recipe_scroll=ScrollContainer.new(); recipe_scroll.name="RecipeScroll"; recipe_scroll.position=Vector2(380,62); recipe_scroll.size=Vector2(72,180)
	recipe_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED; recipe_scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO; frame.add_child(recipe_scroll)
	var column:=VBoxContainer.new(); column.name="RecipeCards"; column.custom_minimum_size.x=56; column.add_theme_constant_override("separation",6); recipe_scroll.add_child(column)
	for i in range(RECIPES.size()):
		var recipe: Dictionary=RECIPES[i]
		if recipe_category!="全部" and category(recipe)!=recipe_category: continue
		var id: String=recipe.outputs.keys()[0]
		var card:=Button.new(); card.name="Recipe_"+str(recipe.id); card.custom_minimum_size=Vector2(56,36); card.icon=icon(id); card.expand_icon=true
		card.add_theme_constant_override("icon_max_width",28); card.add_theme_stylebox_override("normal",tile_style(i==choice)); card.add_theme_stylebox_override("hover",tile_style(true))
		card.disabled=order.state in ["ready","working"]
		card.tooltip_text="%s ×%d\n%d游戏分钟 · 精力%d/批" % [recipe.name,int(recipe.outputs[id]),int(recipe.minutes),int(recipe.energy)]
		card.pressed.connect(select_recipe.bind(recipe)); column.add_child(card); recipe_buttons.append(card)
	var bar:=recipe_scroll.get_v_scroll_bar(); bar.custom_minimum_size.x=6
	bar.add_theme_stylebox_override("grabber",tile_style(true)); bar.add_theme_stylebox_override("grabber_highlight",tile_style(true))
	recipe_scroll.set_deferred("scroll_vertical",recipe_scroll_position)
func rebuild() -> void:
	if not active: return
	if is_instance_valid(recipe_scroll) and recipe_scroll.is_inside_tree(): recipe_scroll_position=recipe_scroll.scroll_vertical
	for child in frame.get_children(): frame.remove_child(child); child.queue_free()
	surfaces.clear(); frame.show(); status.show(); meter.hide()
	text("制造台",Vector2(12,7)).add_theme_font_size_override("font_size",11)
	var exit_button:=button("×",Vector2(426,4),26,close); exit_button.tooltip_text="关闭 · Esc"
	for rect in [Rect2(8,28,104,220),Rect2(116,28,148,220),Rect2(268,28,104,220),Rect2(376,28,80,220)]: section(rect)
	text("原料",Vector2(12,32)); text("合成",Vector2(120,32)); text("成品",Vector2(272,32))
	var filter:=OptionButton.new(); filter.name="RecipeCategory"; filter.position=Vector2(380,32); filter.size=Vector2(72,22); filter.add_theme_font_size_override("font_size",9)
	filter.add_theme_stylebox_override("normal",box_style("293d31","51654e",3)); filter.add_theme_stylebox_override("hover",box_style("3a5240","9aab79",3)); filter.add_theme_constant_override("arrow_margin",4)
	for item in CATEGORIES: filter.add_item(item)
	filter.select(CATEGORIES.find(recipe_category)); filter.item_selected.connect(change_category); frame.add_child(filter)
	build_grid("left",Vector2(12,46)); build_grid("right",Vector2(272,46))
	var result_id: String=spec().outputs.keys()[0]
	picture(result_id,Vector2(158,50),Vector2(64,44)); text("×%d" % int(spec().outputs[result_id]),Vector2(230,78))
	var index:=0
	for id in spec().inputs:
		var point:=Vector2(130+(index%3)*38,103+(index/3)*32)
		picture(id,point,Vector2(28,28)); text("×%d" % int(spec().inputs[id]),point+Vector2(14,20)).add_theme_font_size_override("font_size",8); index+=1
	text("%d分 · 精力%d/批" % [int(spec().minutes),int(spec().energy)],Vector2(120,140)).add_theme_font_size_override("font_size",8)
	text("背包",Vector2(12,152)); build_grid("bag",Vector2(28,167))
	if order.state in ["ready","working"]: button("取消制作",Vector2(272,185),96,cancel)
	if not right.entries.is_empty(): button("领取成品",Vector2(272,155),96,collect)
	text("批数",Vector2(120,189))
	var count:=HBoxContainer.new(); count.name="BatchCount"; count.position=Vector2(154,183); count.size=Vector2(106,22); count.add_theme_constant_override("separation",4); frame.add_child(count)
	var minus:=Button.new(); minus.text="−"; minus.custom_minimum_size=Vector2(24,22); minus.pressed.connect(change_batch.bind(-1)); minus.disabled=order.state in ["ready","working"]; count.add_child(minus)
	var number:=Label.new(); number.name="Value"; number.text=str(batch_count); number.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; number.size_flags_horizontal=Control.SIZE_EXPAND_FILL; count.add_child(number)
	var plus:=Button.new(); plus.text="+"; plus.custom_minimum_size=Vector2(24,22); plus.pressed.connect(change_batch.bind(1)); plus.disabled=minus.disabled; count.add_child(plus)
	var craft:=button("制作",Vector2(120,218),140,approve); craft.name="CraftButton"; craft.size.y=24
	craft.add_theme_stylebox_override("normal",box_style("a59664","c7bb83",3)); craft.add_theme_color_override("font_color",Color("15231e")); craft.tooltip_text="排队后关闭界面，在制造台旁长按E加工"
	build_recipe_list()
	status.position=frame.position+Vector2(120,155); status.size=Vector2(140,28)
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; status.add_theme_font_size_override("font_size",8); status.add_theme_color_override("font_color",Color("d7a680"))
	status.visible=true; status.text=order.issue if order.issue!="" else ""; status.tooltip_text=order.issue
	if order.state in ["ready","working"]:
		meter.position=frame.position+Vector2(272,220); meter.size=Vector2(96,5); meter.show(); meter.value=order.progress*100
		text("%d / %d" % [order.completed,order.quantity],Vector2(272,231)).add_theme_font_size_override("font_size",8)

func prepare_plan() -> Dictionary:
	var sources := [{"grid":arena.grid_for_store(),"label":"共享材料柜"},{"grid":arena.bag,"label":"背包"}]
	var entries: Array=[]; var missing := {}; var bag_used:=false
	for id in spec().inputs:
		var rest := maxi(0,int(spec().inputs[id])*batch_count-left.count(id))
		for source in sources:
			var take := mini(rest,source.grid.count(id))
			if take>0: entries.append({"grid":source.grid,"id":id,"quantity":take,"label":source.label}); bag_used=bag_used or source.label=="背包"
			rest-=take
		if rest>0: missing[id]=rest
	return {"entries":entries,"missing":missing,"bag":bag_used}
func prepare_materials(_allow_backpack := true) -> bool:
	if order.state in ["ready","working"]: arena.message("先完成或取消当前队列"); return false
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
		if probe.add(entry.id,int(entry.quantity))>0:
			order.issue="原料格空间不足"; arena.message(order.issue)
			if active: rebuild()
			return false
	for entry in plan.entries:
		consume(entry.grid,entry.id,int(entry.quantity))
	left.entries=probe.entries; arena.sync_store(-1); rebuild(); return true
func consume(inventory, id: String, amount: int) -> void:
	for i in range(inventory.entries.size()-1,-1,-1):
		if inventory.entries[i].id!=id: continue
		var take := mini(amount,int(inventory.entries[i].quantity)); inventory.remove(i,take); amount-=take
		if amount==0: return
func approve() -> bool:
	if order.state in ["working","ready"]: arena.message("已有制作队列；完成后再准备新组"); return false
	if arena.survival.energy<=0: arena.message("精力为0，休息后才能工作"); return false
	if arena.health<=20 or not arena.survival.can_accelerate(): arena.message("生命过低或饥渴归零，补给治疗后才能工作"); return false
	if not prepare_materials(true): return false
	order=Order.new(); order.configure(spec(),batch_count,left,right)
	if not order.begin_unit(): arena.message(order.issue); order.state="idle"; rebuild(); return false
	work_clock_spent=0; arena.message("已锁定本批材料：关闭面板后长按E，松手暂停"); rebuild(); return true
func cancel() -> void:
	order.cancel(); arena.message("未完成批已解锁；成品保留，已耗时间/精力不退"); rebuild()
func collect() -> void: take_all("right")
func take_all(source: String) -> void:
	var inventory=grid(source)
	for i in range(inventory.entries.size()-1,-1,-1): transfer_item(source,inventory.entries[i].id,i)
	if active: rebuild()

func show_item(_source: String, id: String, _index: int=-1) -> void:
	status.text=Items.info(id).name; status.tooltip_text=Items.info(id).description
func transfer_item(source: String, _id: String, index: int, single:=false, half:=false) -> void:
	var inventory=grid(source)
	if index<0 or index>=inventory.entries.size(): return
	var entry: Dictionary=inventory.entries[index]; var amount := available(source,entry)
	amount=1 if single and amount>0 else maxi(1,ceili(amount/2.0)) if half and amount>0 else amount
	if amount<=0: return
	var target = left if source=="bag" else arena.bag
	if source=="bag" and not accepts(entry.id): arena.message("这个物品不是制造台原料"); return
	var rest: int=target.add(entry.id,amount); inventory.remove(index,amount-rest)
	if active: rebuild()
func drag_data(source: String, id: String, index: int, split:=false, half:=false) -> Dictionary:
	var inventory=grid(source)
	if index<0 or index>=inventory.entries.size(): return {}
	var entry: Dictionary=inventory.entries[index]; var amount:=available(source,entry)
	if amount<=0: return {}
	return {"source":source,"id":id,"index":index,"entry":entry.duplicate(true),"quantity":maxi(1,ceili(amount/2.0)) if half else 1 if split else amount}
func valid_drag(data) -> bool:
	if not active or not data is Dictionary or not data.has_all(["source","id","index","entry","quantity"]): return false
	if str(data.source) not in ["bag","left","right"]: return false
	var inventory=grid(data.source); var index:=int(data.index)
	return arena.phase=="home" and index>=0 and index<inventory.entries.size() and inventory.entries[index]==data.entry and inventory.entries[index].id==data.id and int(data.quantity)>0 and int(data.quantity)<=available(data.source,inventory.entries[index])
func cell(at: Vector2, data: Dictionary) -> Vector2i:
	return Vector2i(floori(at.x/19),floori(at.y/19))-data.get("grab_cell",Vector2i.ZERO)
func can_drop(target: String, at: Vector2, data) -> bool:
	if not valid_drag(data): return false
	if target=="right" and (data.source!="right" or order.state=="working"): return false
	if target=="left" and not accepts(data.id): return false
	var inventory=grid(target); var probe = InputGrid.new(inventory.columns,inventory.rows) if target=="left" else Bag.new(inventory.columns,inventory.rows)
	probe.entries=inventory.entries.duplicate(true); var point:=cell(at,data)
	if target==data.source: return probe.drag_entry(data.index,point.x,point.y,data.quantity)
	return probe.add_at(data.id,data.quantity,point.x,point.y)<int(data.quantity)
func drop(target: String, at: Vector2, data) -> void:
	if not can_drop(target,at,data): return
	var point:=cell(at,data); var inventory=grid(target)
	if target==data.source: inventory.drag_entry(data.index,point.x,point.y,data.quantity)
	else:
		var rest: int=inventory.add_at(data.id,data.quantity,point.x,point.y); grid(data.source).remove(data.index,int(data.quantity)-rest)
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
	if arena.phase!="home":
		meter.hide(); status.hide(); return
	if active: return
	var working: bool=order.state in ["ready","working"]
	meter.visible=working; status.visible=working
	if working:
		status.position=Vector2(18,234); status.size=Vector2(440,16)
		meter.value=order.progress*100
		status.text="长按E加工 · %d/%d · %d%% · 松手暂停 / 打开制造台取消" % [order.completed,order.quantity,roundi(order.progress*100)]
		if arena.home_site!=null and not arena.home_site.accessible("workbench"): status.text="制作已暂停：回到制作台旁，静止长按E续作"
		if arena.survival.energy<=0: status.text="精力耗尽，工作暂停；休息后再长按E"
		if order.issue!="": status.text=order.issue+"；打开制造台处理后续作"

func advance_work(delta: float) -> float:
	if active or arena.phase!="home" or get_tree().paused or arena.sleeping or arena.health<=20 or not Input.is_physical_key_pressed(KEY_E): return 0
	if arena.home_site!=null and (not arena.home_site.accessible("workbench") or arena.player.velocity.length()>0.1): return 0
	var actual: float=order.advance(delta,arena.survival,arena.advance_calendar)
	work_clock_spent+=actual
	if actual>0 and order.state=="done": arena.message("制作完成：成品在右侧，打开制造台领取")
	return actual
