extends Control

const Items = preload("res://expedition/items.gd")
const ItemWidget = preload("res://expedition/item_widget.gd")
const Surface = preload("res://expedition/inventory_surface.gd")
const StatusHud = preload("res://expedition/status_hud.gd")
const EquipmentSlot = preload("res://expedition/equipment_slot.gd")
var workbench
var status_hud
var arena
var menu_open := true
var loot_container := -1
var selected := -1
var selected_id := ""
var selected_source := ""
var details: Control
var panel := Panel.new()
var board: Control
var store_board: Control
var font := SystemFont.new()
var confirm := ConfirmationDialog.new()
var textures: Dictionary = {}
var settings
var category_filter := "全部"
var home_hub := VBoxContainer.new()
var page := "storage"
var portrait: TextureRect
var equipment_buttons: Array = []
var character_bars: Array = []
var character_clock: Label
var home_workplace := Control.new()
var home_survivor := TextureRect.new()
var home_idle := AtlasTexture.new()

func is_character_page() -> bool:
	return arena.phase != "ended" and (page == "character" if arena.phase == "home" else loot_container < 0)

func toggle_character() -> void:
	if workbench != null and workbench.active: workbench.close()
	if menu_open and is_character_page(): menu_open = false
	else: menu_open = true; page = "character"
	loot_container = -1
	clear_selection(); rebuild()

func back() -> bool:
	if get_viewport().gui_is_dragging():
		get_viewport().gui_cancel_drag()
		return true
	if confirm.visible:
		confirm.hide()
		return true
	if workbench != null and workbench.active:
		workbench.close(); return true
	if menu_open and arena.phase != "ended":
		menu_open = false
		loot_container = -1
		clear_selection()
		rebuild()
		return true
	return false

func matches_category(id: String) -> bool:
	return category_filter == "全部" or Items.category(id) == category_filter

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	font.font_names = PackedStringArray(["Microsoft YaHei", "Noto Sans CJK SC"])
	var theme := Theme.new()
	theme.default_font = font
	theme.default_font_size = 11
	panel.theme = theme
	var background := StyleBoxFlat.new()
	background.bg_color = Color("182822")
	background.border_color = Color("68785f")
	background.set_border_width_all(1)
	panel.add_theme_stylebox_override("panel", background)
	panel.position = Vector2(8, 53)
	panel.size = Vector2(464, 210)
	panel.mouse_filter = MOUSE_FILTER_STOP
	add_child(panel)
	confirm.title = "开始新生存"
	confirm.dialog_text = "这会清空当前生存的物品与进度。确定重新开始？"
	confirm.ok_button_text = "重新开始"
	confirm.cancel_button_text = "保留当前进度"
	confirm.confirmed.connect(arena.new_run)
	confirm.theme = theme
	add_child(confirm)
	status_hud = StatusHud.new(); status_hud.arena = arena
	add_child(status_hud)
	settings = load("res://expedition/settings.gd").new(); settings.ui = self; add_child(settings)
	home_hub.theme = theme; home_hub.position = Vector2(154,89); home_hub.custom_minimum_size.x = 172
	home_hub.add_theme_constant_override("separation",5); add_child(home_hub)
	var home_title := Label.new(); home_title.text = "家园 · 测试模式（不存档）"; home_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; home_hub.add_child(home_title)
	var warehouse := Button.new(); warehouse.text = "打开背包 / 仓库 [B]"
	warehouse.pressed.connect(func(): page = "storage"; menu_open = true; rebuild()); home_hub.add_child(warehouse)
	var depart := Button.new(); depart.text = "出发 [路程3小时]"; depart.pressed.connect(arena.deploy); home_hub.add_child(depart)
	workbench = load("res://expedition/workbench_panel.gd").new(); workbench.arena = arena; add_child(workbench)
	var craft := Button.new(); craft.text = "制造台 [加工材料]"; craft.pressed.connect(workbench.open); home_hub.add_child(craft)
	var rest := Button.new(); rest.text = "休息验证 [木床20精力/小时]"
	rest.pressed.connect(func():
		if arena.sleeping: arena.stop_sleep()
		else: arena.begin_sleep())
	home_hub.add_child(rest)
	home_workplace.mouse_filter=MOUSE_FILTER_IGNORE; add_child(home_workplace)
	var bench := TextureRect.new(); bench.position=Vector2(34,92); bench.size=Vector2(96,64)
	bench.texture=load("res://expedition/art/workbench-v1.png"); bench.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; bench.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; bench.mouse_filter=MOUSE_FILTER_IGNORE; home_workplace.add_child(bench)
	home_survivor.position=Vector2(66,153); home_survivor.size=Vector2(36,44); home_survivor.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; home_survivor.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; home_survivor.mouse_filter=MOUSE_FILTER_IGNORE; home_workplace.add_child(home_survivor)
	home_idle.region=Rect2(30,30,36,52); home_survivor.texture=home_idle
	label("制造区 · 长按E工作",Vector2(24,201),home_workplace).add_theme_font_size_override("font_size",9)
	move_child(workbench,get_child_count()-1)
	move_child(settings, get_child_count()-1)
	rebuild()

func button(text: String, rect: Rect2, callback: Callable, parent: Control = panel) -> Button:
	var value := Button.new()
	value.text = text
	value.position = rect.position
	value.size = rect.size
	value.pressed.connect(callback)
	parent.add_child(value)
	return value

func label(text: String, position: Vector2, parent: Control = panel) -> Label:
	var value := Label.new()
	value.text = text
	value.position = position
	parent.add_child(value)
	return value

func icon(id: String) -> Texture2D:
	if textures.has(id): return textures[id]
	var path := "res://expedition/art/icons/%s.png" % id
	if ResourceLoader.exists(path):
		textures[id] = load(path)
		return textures[id]
	return null

func build_bag(parent: Control, position: Vector2) -> void:
	board = Surface.new(); board.inventory_ui = self
	board.position = position; board.size = Vector2(arena.bag.columns*19,arena.bag.rows*19); board.custom_minimum_size = board.size
	board.mouse_filter = MOUSE_FILTER_STOP; board.draw.connect(draw_grid); parent.add_child(board)
	for i in range(arena.bag.entries.size()):
		var entry: Dictionary = arena.bag.entries[i]
		var size: Vector2i = Items.info(entry.id).size
		var rect := Rect2(Vector2(int(entry.x)*19,int(entry.y)*19),Vector2(size.x*19-1,size.y*19-1))
		var value = ItemWidget.new()
		value.inventory_ui = self; value.source = "bag"; value.item_id = entry.id; value.index = i
		value.position = rect.position; value.size = rect.size; value.icon = icon(entry.id); value.expand_icon = true
		value.tooltip_text = Items.info(entry.id).name; value.add_theme_constant_override("icon_max_width",16)
		var style := StyleBoxFlat.new(); style.bg_color = Color("354b40"); style.set_content_margin_all(1)
		value.add_theme_stylebox_override("normal",style); board.add_child(value)
		var quantity := label(str(entry.quantity),rect.position+Vector2(rect.size.x-10,rect.size.y-12),board)
		quantity.set_meta("bag_index",i); quantity.mouse_filter = MOUSE_FILTER_IGNORE
		quantity.add_theme_font_size_override("font_size",9)

func sync_pause() -> void:
	get_tree().paused = menu_open or (settings != null and settings.opened) or (workbench != null and workbench.active)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and menu_open and is_character_page() and not settings.opened and not confirm.visible:
		if not panel.get_global_rect().has_point(event.position):
			if get_viewport().gui_is_dragging(): get_viewport().gui_cancel_drag()
			back(); get_viewport().set_input_as_handled(); return
	# World input is paused, but B and inventory drag/drop must remain responsive.
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_B and (settings == null or not settings.opened):
		toggle_character(); get_viewport().set_input_as_handled()

func rebuild() -> void:
	sync_pause()
	arena.update_props()
	if not is_instance_valid(panel) or not panel.is_inside_tree(): return
	for child in panel.get_children(): panel.remove_child(child); child.queue_free()
	equipment_buttons.clear(); character_bars.clear(); portrait = null; category_filter = "全部"
	panel.visible = menu_open; home_hub.visible = arena.phase == "home" and not menu_open and not (workbench != null and workbench.active)
	home_workplace.visible=home_hub.visible
	status_hud.visible = not (menu_open and is_character_page())
	mouse_filter = MOUSE_FILTER_STOP if menu_open and is_character_page() else MOUSE_FILTER_IGNORE
	if not menu_open: return
	if is_character_page(): build_character(); return
	panel.position = Vector2(8,53); panel.size = Vector2(464,210)
	label("背包 %d×%d" % [arena.bag.columns,arena.bag.rows],Vector2(10,4))
	label("随身物资",Vector2(10,29)).add_theme_font_size_override("font_size",9)
	button("关闭[Esc]",Rect2(380,3,74,21),back)
	build_bag(panel,Vector2(10,54))
	details = Control.new(); details.position = Vector2(110,52); details.size = Vector2(82,156)
	details.mouse_filter = MOUSE_FILTER_IGNORE; panel.add_child(details); refresh_details()
	if arena.phase == "home":
		label("共享材料柜 4×6",Vector2(200,4)); build_store_grid(arena.stash)
		button("全部存入仓库",Rect2(200,171,114,26),arena.deposit)
		button("出发 [路程3小时]",Rect2(319,171,134,26),arena.deploy)
	elif arena.phase == "ended":
		label("本次生存结束",Vector2(202,12))
		label("死亡或错过期限不会自动返家。",Vector2(202,44))
		button("开始新生存",Rect2(211,91,180,32),func(): confirm.popup_centered())
	elif loot_container >= 0 and loot_container < arena.containers.size():
		label("%s %d×%d" % [arena.containers[loot_container].name,arena.container_size(loot_container).x,arena.container_size(loot_container).y],Vector2(200,4))
		if arena.accessible_store(): build_store_grid(arena.containers[loot_container].loot)
		else: label("离容器太远，请重新接近。",Vector2(202,51))
		label("Ctrl 左键:1件 · Shift 左键:半堆\n右键转移 · Esc 返回",Vector2(200,167)).add_theme_font_size_override("font_size",9)

func build_character() -> void:
	panel.position = Vector2(24,8); panel.size = Vector2(432,254)
	label("人物 · 随身装备",Vector2(12,7)).add_theme_font_size_override("font_size",12)
	button("关闭[B]",Rect2(365,5,57,22),back)
	portrait = TextureRect.new(); portrait.name = "SurvivorPortrait"
	portrait.position = Vector2(72,32); portrait.size = Vector2(80,156)
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if not textures.has("portrait"):
		var picture: Image = load("res://expedition/art/character/survivor-paperdoll-v1.png").get_image()
		var atlas := AtlasTexture.new(); atlas.atlas = ImageTexture.create_from_image(picture)
		# Trim transparent padding in the UI only; preserve the AI source PNG.
		atlas.region = Rect2(370,58,496,1158); textures["portrait"] = atlas
	portrait.texture = textures["portrait"]
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = MOUSE_FILTER_IGNORE; panel.add_child(portrait)
	for slot in range(2):
		label("武器%d" % (slot+1),Vector2(8,86+slot*42)).add_theme_font_size_override("font_size",9)
		var value = EquipmentSlot.new(); value.inventory_ui = self; value.slot = slot
		value.position = Vector2(38,77+slot*42); value.size = Vector2(28,28)
		value.icon = icon(arena.equipment[slot]); value.expand_icon = true; value.add_theme_constant_override("icon_max_width",20)
		value.modulate = Color("e8d397") if arena.active_slot == slot else Color.WHITE
		value.tooltip_text = (Items.info(arena.equipment[slot]).name if arena.equipment[slot] != "" else "空武器槽")+" · 拖拽装备/放回背包 · F切换"
		value.pressed.connect(func(): arena.select_weapon(slot)); panel.add_child(value); equipment_buttons.append(value)
	for i in range(4):
		label("道具栏",Vector2(184,43+i*37)).add_theme_font_size_override("font_size",9)
		var value := Button.new(); value.position = Vector2(153,34+i*37); value.size = Vector2(28,28)
		value.text = "—"; value.disabled = true; value.tooltip_text = "预留道具栏 · 尚未开放"; panel.add_child(value)
	label("背包 %d×%d" % [arena.bag.columns,arena.bag.rows],Vector2(232,30)).add_theme_font_size_override("font_size",10)
	character_clock = label("",Vector2(12,190)); character_clock.add_theme_font_size_override("font_size",9)
	build_bag(panel,Vector2(232,52))
	button("整理背包",Rect2(232,212,95,22),func(): arena.organize_inventory("bag"))
	var names := ["生命","体力","精力","饱腹","饮水","精神"]
	var values := [arena.health,arena.stamina,arena.survival.energy,arena.survival.hunger,arena.survival.water,arena.survival.sanity]
	var colors := ["bd6555","cfab57","89b57a","c69562","739eaf","b19ac5"]
	for i in range(6):
		var point := Vector2(12+(i/3)*92,209+(i%3)*14)
		label(names[i],point).add_theme_font_size_override("font_size",8)
		var bar = status_hud.make_bar(Color(colors[i]),48,6)
		bar.position = point+Vector2(26,3); bar.size = Vector2(48,6)
		bar.max_value = arena.survival.energy_max() if i == 2 else (arena.stamina_limit() if i == 1 else 100)
		bar.value = values[i]; panel.add_child(bar); character_bars.append(bar)
	details = Control.new(); details.position = Vector2(340,52); details.size = Vector2(76,152)
	details.mouse_filter = MOUSE_FILTER_IGNORE; panel.add_child(details); refresh_details()
	label("Ctrl:1件 · Shift:半堆 · F:切换武器",Vector2(180,243)).add_theme_font_size_override("font_size",8)
func build_store_grid(_data: Dictionary) -> void:
	var grid = arena.current_grid()
	if grid == null: return
	label((arena.container_type_name(loot_container)+" · 已搜索" if arena.has_method("container_type_name") else "已搜索物资") if arena.phase == "field" else "家园储物",Vector2(200,29)).add_theme_font_size_override("font_size",9)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(200,54); scroll.size = Vector2(254,113)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	store_board = Surface.new(); store_board.inventory_ui = self; store_board.target = "store"
	store_board.custom_minimum_size = Vector2(grid.columns*19,grid.rows*19)
	store_board.mouse_filter = MOUSE_FILTER_STOP; scroll.add_child(store_board)
	var surface = store_board
	surface.draw.connect(func():
		for y in range(grid.rows):
			for x in range(grid.columns):
				surface.draw_rect(Rect2(x*19,y*19,18,18),Color("263b36"))
				surface.draw_rect(Rect2(x*19,y*19,18,18),Color("607369"),false))
	for i in range(grid.entries.size()):
		var entry: Dictionary = grid.entries[i]
		var size: Vector2i = Items.info(entry.id).size
		var rect := Rect2(Vector2(int(entry.x)*19,int(entry.y)*19),Vector2(size.x*19-1,size.y*19-1))
		var value = ItemWidget.new()
		value.inventory_ui = self; value.source = "store"; value.item_id = entry.id; value.index = i
		value.position = rect.position; value.size = rect.size; value.visible = matches_category(entry.id)
		value.icon = icon(entry.id); value.expand_icon = true; value.tooltip_text = Items.info(entry.id).name
		value.add_theme_constant_override("icon_max_width",16)
		var style := StyleBoxFlat.new(); style.bg_color = Color("354b40"); style.set_content_margin_all(1)
		value.add_theme_stylebox_override("normal",style); surface.add_child(value)
		var quantity := label(str(entry.quantity),rect.position+Vector2(rect.size.x-10,rect.size.y-12),surface)
		quantity.set_meta("bag_index",i); quantity.visible = value.visible; quantity.mouse_filter = MOUSE_FILTER_IGNORE
		quantity.add_theme_font_size_override("font_size",9)
func clear_selection() -> void:
	selected = -1; selected_id = ""; selected_source = ""

func show_item(source: String, id: String, index: int = -1) -> void:
	selected_source = source; selected_id = id; selected = index
	refresh_details()
	if is_instance_valid(board):
		for child in board.get_children():
			if child is ItemWidget: child.modulate = Color("e8d397") if source == "bag" and child.index == index else Color.WHITE

func refresh_details() -> void:
	if not is_instance_valid(details): return
	for child in details.get_children(): details.remove_child(child); child.queue_free()
	if selected_source == "bag" and (selected < 0 or selected >= arena.bag.entries.size() or arena.bag.entries[selected].id != selected_id): clear_selection()
	if selected_source == "store" and (not arena.accessible_store() or int(arena.current_store().get(selected_id, 0)) <= 0): clear_selection()
	if selected_id == "" and not is_character_page(): return
	var hint := Label.new(); hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.size = Vector2(82,48); hint.add_theme_font_size_override("font_size",10)
	hint.text = "选择物品\n使用 / 装备" if selected_id == "" else "物品操作\n" + Items.info(selected_id).name
	details.add_child(hint)
	var first_y := 48 if is_character_page() else 60
	var second_y := 74 if is_character_page() else 88
	if selected_source == "bag" and arena.phase != "ended":
		if Items.weapon(selected_id) >= 0:
			button("装到槽1", Rect2(0, first_y, 76, 22), func(): arena.equip_item(selected, 0); clear_selection(); rebuild(), details)
			button("装到槽2", Rect2(0, second_y, 76, 22), func(): arena.equip_item(selected, 1); clear_selection(); rebuild(), details)
		elif selected_id in ["can", "ration", "water", "bandage", "medicine"]:
			button("使用", Rect2(0, first_y, 76, 22), func(): arena.use_item(selected); clear_selection(); rebuild(), details)

func transfer_item(source: String, id: String, index: int, single := false, half := false) -> void:
	var grid = arena.bag if source == "bag" else arena.current_grid()
	if grid == null: return
	if index < 0:
		for i in range(grid.entries.size()):
			if grid.entries[i].id == id: index = i; break
	if index < 0 or index >= grid.entries.size(): return
	var quantity := int(grid.entries[index].quantity)
	var amount := 1 if single else maxi(1,int(ceil(quantity/2.0))) if half else -1
	if source == "bag": arena.transfer_from_bag(index,amount)
	else: arena.transfer_from_store(id,Vector2i(-1,-1),amount,index)

func drag_data(source: String, id: String, index: int, split := false, half := false) -> Dictionary:
	if arena.phase == "ended": return {}
	var grid = arena.bag if source == "bag" else arena.current_grid()
	if grid == null: return {}
	if index < 0:
		for i in range(grid.entries.size()):
			if grid.entries[i].id == id: index = i; break
	if index < 0 or index >= grid.entries.size() or grid.entries[index].id != id: return {}
	var quantity := int(grid.entries[index].quantity)
	return {"source":source,"id":id,"index":index,"entry":grid.entries[index].duplicate(true),"phase":arena.phase,"container":loot_container,"quantity":maxi(1,int(ceil(quantity/2.0))) if half else 1 if split else quantity}

func valid_drag(data) -> bool:
	if not data is Dictionary or not data.has_all(["source","id","phase"]): return false
	if data.source == "equipment":
		var slot := int(data.get("slot",-1))
		return data.phase == arena.phase and arena.phase != "ended" and arena.attack_time < 0 and slot >= 0 and slot < 2 and data.id != "" and arena.equipment[slot] == data.id and data.get("equipment",[]) == arena.equipment
	if not data.has_all(["index","entry"]): return false
	if data.phase != arena.phase or arena.phase == "ended": return false
	if data.source == "store" and (not arena.accessible_store() or int(data.get("container",-2)) != loot_container): return false
	var grid = arena.bag if data.source == "bag" else arena.current_grid()
	if grid == null: return false
	var index := int(data.index)
	return index >= 0 and index < grid.entries.size() and grid.entries[index] == data.entry

func drop_cell(at_position: Vector2, data: Dictionary) -> Vector2i:
	return Vector2i(floori(at_position.x/19),floori(at_position.y/19))-data.get("grab_cell",Vector2i.ZERO)

func can_drop(target: String, at_position: Vector2, data) -> bool:
	if not valid_drag(data): return false
	if data.source == "equipment" and target != "bag": return false
	var grid = arena.bag if target == "bag" else arena.current_grid()
	if grid == null: return false
	var probe = arena.Bag.new(grid.columns,grid.rows); probe.restore(grid.entries)
	var cell := drop_cell(at_position,data)
	if data.source == target: return probe.drag_entry(int(data.index),cell.x,cell.y,int(data.quantity))
	return probe.add_at(data.id,int(data.quantity),cell.x,cell.y) < int(data.quantity)

func drop(target: String, at_position: Vector2, data) -> void:
	if not can_drop(target,at_position,data): return
	var cell := drop_cell(at_position,data)
	if data.source == "equipment":
		arena.unequip_to_bag(int(data.slot),cell); return
	if data.source != target:
		if target == "store": arena.transfer_from_bag(int(data.index),int(data.quantity),cell)
		else: arena.transfer_from_store(data.id,cell,int(data.quantity),int(data.index))
		return
	var grid = arena.bag if target == "bag" else arena.current_grid()
	if grid.drag_entry(int(data.index),cell.x,cell.y,int(data.quantity)):
		if target == "store": arena.sync_store(-1 if arena.phase == "home" else loot_container)
		clear_selection(); rebuild(); arena.save_run()

func can_drop_on_item(source: String, index: int, at_position: Vector2, data) -> bool:
	var grid = arena.bag if source == "bag" else arena.current_grid()
	if grid == null or index < 0 or index >= grid.entries.size(): return false
	var entry: Dictionary = grid.entries[index]
	return can_drop(source,Vector2(int(entry.x),int(entry.y))*19+at_position,data)

func drop_on_item(source: String, index: int, at_position: Vector2, data) -> void:
	var grid = arena.bag if source == "bag" else arena.current_grid()
	if grid == null or index < 0 or index >= grid.entries.size(): return
	var entry: Dictionary = grid.entries[index]
	drop(source,Vector2(int(entry.x),int(entry.y))*19+at_position,data)
func draw_grid() -> void:
	for y in range(arena.bag.rows):
		for x in range(arena.bag.columns):
			board.draw_rect(Rect2(x * 19, y * 19, 18, 18), Color("263b36"))
			board.draw_rect(Rect2(x * 19, y * 19, 18, 18), Color("607369"), false)

func _process(_delta: float) -> void:
	if home_workplace.visible and not arena.idle_animations.is_empty():
		home_idle.atlas=arena.idle_animations.front[int(arena.idle_time*4)%4]
	if character_bars.size() == 6:
		var values := [arena.health,arena.stamina,arena.survival.energy,arena.survival.hunger,arena.survival.water,arena.survival.sanity]
		for i in range(6): character_bars[i].value = values[i]
		var left := maxi(0,600-int(arena.map_elapsed))
		character_clock.text = "撤离 %02d:%02d" % [left/60,left%60] if arena.phase == "field" else "家园"
	if menu_open:
		var carried = get_viewport().gui_get_drag_data() if get_viewport().gui_is_dragging() else null
		for source in ["bag","store"]:
			var surface = board if source == "bag" else store_board
			if not is_instance_valid(surface) or not surface.is_inside_tree(): continue
			var grid = arena.bag if source == "bag" else arena.current_grid()
			if grid == null: continue
			for child in surface.get_children():
				if child is Label and child.has_meta("bag_index"):
					var index := int(child.get_meta("bag_index"))
					if index >= grid.entries.size(): continue
					var entry: Dictionary = grid.entries[index]
					var reserved := int(carried.quantity) if carried is Dictionary and carried.get("click_carry",false) and carried.source == source and int(carried.index) == index and valid_drag(carried) else 0
					child.text = str(int(entry.quantity)-reserved)
					child.visible = matches_category(entry.id) and int(entry.quantity) > reserved
	queue_redraw()
func _draw() -> void:
	if menu_open and is_character_page():
		draw_rect(get_viewport_rect(),Color(0.025,0.045,0.037,0.95))
		return
	if arena.phase != "field": draw_rect(Rect2(0, 0, 480, 270), Color("101c18"))
	draw_rect(Rect2(0, 0, 152, 48), Color(0.07, 0.1, 0.1, 0.9))
	draw_rect(Rect2(158, 0, 142, 48), Color(0.07, 0.1, 0.1, 0.85))
	if arena.phase=="field":
		var map := Rect2(391, 4, 82, 44)
		draw_rect(map, Color("152320"))
		var scale := Vector2(82.0 / arena.world_size.x, 44.0 / arena.world_size.y)
		var map_walls: Array = arena.minimap_walls() if arena.has_method("minimap_walls") else arena.walls
		for wall in map_walls: draw_rect(Rect2(map.position + wall.position * scale, wall.size * scale), Color("938672"))
	if not menu_open and not settings.opened and arena.feedback_time > 0:
		draw_rect(Rect2(0, 251, 480, 19), Color("13211d"))


