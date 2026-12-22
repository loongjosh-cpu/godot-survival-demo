extends Control

const Items = preload("res://expedition/items.gd")
const ItemWidget = preload("res://expedition/item_widget.gd")
const Surface = preload("res://expedition/inventory_surface.gd")
const StatusHud = preload("res://expedition/status_hud.gd")
const EquipmentSlot = preload("res://expedition/equipment_slot.gd")
const BackpackSlot = preload("res://expedition/backpack_slot.gd")
var workbench
var power_shortcut: Button
var report_shortcut: Button
var trunk_shortcut: Button
var status_hud
var local_map
var arena
var menu_open := true
var loot_container := -1
var selected := -1
var selected_id := ""
var selected_source := ""
var selected_plant_slot:=0
var details: Control
var panel := Panel.new()
var board: Control
var store_board: Control
var font := SystemFont.new()
var confirm := ConfirmationDialog.new()
var active_dialog: Window
var textures: Dictionary = {}
var settings
var category_filter := "全部"
var home_hub := VBoxContainer.new()
var page := "storage"
var construction_project := ""
var construction_category := "仓储"
var construction_selection := ""
var portrait: TextureRect
var equipment_buttons: Array = []
var character_bars: Array = []
var character_clock: Label
var home_hint := Label.new()

func trade_source():return arena.logistics.market if page=="blackmarket" else arena.merchant

func is_character_page() -> bool:
	if page in ["trunk","vehicles","garage","health","trade","blackmarket","drone","mine","raid_report","repairs","gate_work","sleep"]:return false
	return arena.phase != "ended" and (page == "character" if arena.phase == "home" else loot_container < 0)

func toggle_character() -> void:
	if menu_open and page in ["trade","blackmarket"]:trade_source().clear()
	if get_viewport().gui_is_dragging():get_viewport().gui_cancel_drag()
	if current_workbench()!=null: current_workbench().close()
	if menu_open and is_character_page(): menu_open = false
	else: menu_open = true; page = "character"
	loot_container = -1
	clear_selection(); rebuild()

func open_health() -> void:
	if arena.phase not in ["home","field"]:return
	if current_workbench()!=null:current_workbench().close()
	arena.stop_sleep();page="health";menu_open=true;loot_container=-1;rebuild()

func open_raid_report() -> void:
	if arena.home_durability==null or arena.home_durability.last_report.is_empty():return
	if current_workbench()!=null:current_workbench().close()
	arena.stop_sleep();arena.cancel_command();page="raid_report";menu_open=true;loot_container=-1;rebuild()

func back() -> bool:
	if is_instance_valid(active_dialog):close_notice(active_dialog);return true
	if menu_open and page=="raid_report" and arena.phase=="ended":page="storage";rebuild();return true
	if menu_open and page=="health":page="character";rebuild();return true
	if arena.construction!=null and arena.construction.placing!="":
		arena.construction.placing=""; return true
	if get_viewport().gui_is_dragging():
		get_viewport().gui_cancel_drag()
		return true
	if menu_open and page in ["trade","blackmarket"]:trade_source().clear()
	if confirm.visible:
		confirm.hide()
		return true
	if current_workbench()!=null:
		current_workbench().close(); return true
	if menu_open and arena.phase != "ended":
		menu_open = false
		if page=="trunk":page="storage"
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
	theme.set_stylebox("panel","Panel",background)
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
	var injury_hud=load("res://expedition/injury_hud.gd").new();injury_hud.arena=arena;add_child(injury_hud)
	local_map=load("res://expedition/local_minimap.gd").new(); local_map.ui=self; add_child(local_map)
	settings = load("res://expedition/settings.gd").new(); settings.ui = self; add_child(settings)
	power_shortcut=Button.new(); power_shortcut.name="PowerShortcut"
	power_shortcut.position=Vector2(8,232); power_shortcut.size=Vector2(28,28)
	power_shortcut.icon=load("res://expedition/art/icons/power_module.png"); power_shortcut.expand_icon=true
	power_shortcut.tooltip_text="家园电力管理"; power_shortcut.add_theme_constant_override("icon_max_width",22)
	power_shortcut.pressed.connect(func():
		if arena.power!=null and arena.phase=="home": arena.power.open(""))
	add_child(power_shortcut)
	report_shortcut=button("战报",Rect2(44,232,38,28),open_raid_report,self);report_shortcut.name="RaidReportShortcut"
	report_shortcut.add_theme_font_size_override("font_size",9);report_shortcut.tooltip_text="查看最近一次家园防御的实际损失"
	trunk_shortcut=button("后备箱",Rect2(8,200,66,25),func():arena.garage.open_cargo(arena.garage.trip_vehicle),self);trunk_shortcut.name="TrunkShortcut";trunk_shortcut.add_theme_font_size_override("font_size",9)
	# Actual facilities live in home_site; UI no longer provides remote shortcuts.
	home_hub.hide(); add_child(home_hub)
	workbench=load("res://expedition/workbench_panel.gd").new(); workbench.arena=arena; add_child(workbench)
	home_hint.theme=theme; home_hint.position=Vector2(8,231); home_hint.size=Vector2(464,15); home_hint.add_theme_font_size_override("font_size",9); home_hint.mouse_filter=MOUSE_FILTER_IGNORE; add_child(home_hint); home_hint.hide()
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
	if id=="status_exhaustion":return load("res://expedition/art/home/treadmill-runtime-v1.png")
	if id=="status_insomnia":return icon("sleeping_pill")
	if id=="status_cold":return icon("herbal_decoction")
	if Items.info(id).get("carcass",false):return icon("carcass_"+str(Items.info(id).body_class))
	if Items.info(id).has("seed_for"):
		var seed_path: String="res://expedition/art/icons/%s.png" % id
		if ResourceLoader.exists(seed_path):return load(seed_path)
		return icon("farm_seed_v1")
	if id in ["seeds","cabbage_seeds","carrot_seeds"]: return icon("farm_seed_v1")
	if id in ["lure","mine","drone","cargo_module","communication_module","molotov","extinguisher"]:return load("res://expedition/art/icons/"+id+".svg")
	if id=="canteen":return load("res://expedition/art/icons/canteen.svg")
	if id=="raw_water": return icon("water")
	if id=="well_kit": return load("res://expedition/art/home/well-runtime-v1.png")
	if id in ["fertilizer","spoiled_food"]: return icon("plant_foliage")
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
	get_tree().paused = is_instance_valid(active_dialog) or menu_open or (settings != null and settings.opened) or has_open_workbench()

func _input(event: InputEvent) -> void:
	if arena.traps!=null and arena.traps.handle_input(event):get_viewport().set_input_as_handled();return
	if arena.fire_items!=null and arena.fire_items.handle_input(event):get_viewport().set_input_as_handled();return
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
	panel.visible = menu_open; home_hub.hide()
	panel.remove_theme_stylebox_override("panel")
	status_hud.visible = not menu_open and not has_open_workbench()
	mouse_filter = MOUSE_FILTER_STOP if menu_open and is_character_page() else MOUSE_FILTER_IGNORE
	if not menu_open: return
	if page=="hunting":load("res://expedition/hunting_menu.gd").render(self);return
	if page=="water":load("res://expedition/water_menu.gd").render(self);return
	if page=="plant_climate":load("res://expedition/plant_climate_menu.gd").render(self);return
	if page=="forecast":load("res://expedition/forecast_menu.gd").render(self);return
	if page=="flamer":load("res://expedition/flamer_menu.gd").render(self);return
	if page=="vehicles":load("res://expedition/vehicle_menu.gd").render(self);return
	if page=="garage":load("res://expedition/garage_menu.gd").render(self);return
	if page=="armor_work":load("res://expedition/armor_work_menu.gd").render(self);return
	if page=="raid_report":load("res://expedition/raid_report_menu.gd").render(self);return
	if page=="facility_management":load("res://expedition/facility_menu.gd").render(self);return
	if page=="sleep":load("res://expedition/sleep_menu.gd").render(self);return
	if page=="repairs":load("res://expedition/repair_menu.gd").render(self);return
	if page=="gate_work":load("res://expedition/gate_work_menu.gd").render(self);return
	if arena.phase=="home" and page=="departure": build_departure(); return
	if arena.phase=="home" and page in ["construction","construction_project"]: build_construction(); return
	if arena.phase=="home" and page=="planter": build_planter(); return
	if arena.phase=="home" and page=="power": load("res://expedition/power_menu.gd").render(self); return
	if page=="health":load("res://expedition/health_menu.gd").render(self);return
	if page=="mine":load("res://expedition/trap_menu.gd").render(self);return
	if page=="drone":load("res://expedition/drone_menu.gd").render(self);return
	if page in ["trade","blackmarket"]:load("res://expedition/trade_menu.gd").render(self);return
	if is_character_page(): build_character(); return
	panel.position = Vector2(8,53); panel.size = Vector2(464,210)
	label("背包 %d×%d" % [arena.bag.columns,arena.bag.rows],Vector2(10,4))
	label("随身物资",Vector2(10,29)).add_theme_font_size_override("font_size",9)
	button("关闭[Esc]",Rect2(380,3,74,21),back)
	build_bag(panel,Vector2(10,54))
	board.scale=Vector2.ONE*minf(1,95.0/board.size.x)
	details = Control.new(); details.position = Vector2(110,52); details.size = Vector2(82,156)
	details.mouse_filter = MOUSE_FILTER_IGNORE; panel.add_child(details); refresh_details()
	if page=="trunk":
		var grid=arena.current_grid()
		label(arena.garage.spec_for(arena.garage.cargo_car).name+" · 后备箱",Vector2(200,4)).add_theme_font_size_override("font_size",10)
		if grid!=null:
			label("%d×%d · 独立存储" % [grid.columns,grid.rows],Vector2(200,29)).add_theme_font_size_override("font_size",9);build_store_grid(grid.totals())
		else:label("请重新靠近车库或撤离点",Vector2(200,54))
		label("右键转移 · Ctrl单件 · Shift半堆",Vector2(200,178)).add_theme_font_size_override("font_size",8)
	elif arena.phase == "home":
		var selected_name: String=arena.home_site.stations.get(arena.construction.selected_storage,{}).get("name","共享材料柜") if arena.construction!=null else "共享材料柜"
		var inventory=arena.current_grid()
		label("%s %d×%d" % [selected_name,inventory.columns if inventory!=null else 4,inventory.rows if inventory!=null else 6],Vector2(200,4)).add_theme_font_size_override("font_size",9); build_store_grid(arena.current_store())
		button("全部存入容器",Rect2(200,171,114,26),arena.deposit)
		label("出发请到院门旁。",Vector2(319,177)).add_theme_font_size_override("font_size",9)
	elif arena.phase == "ended":
		label("本次生存结束",Vector2(202,12))
		label("死亡或错过期限不会自动返家。",Vector2(202,44))
		button("开始新生存",Rect2(211,91,180,32),func(): confirm.popup_centered())
		if not arena.home_durability.last_report.is_empty():button("查看家园战报",Rect2(211,131,180,26),open_raid_report)
	elif loot_container >= 0 and loot_container < arena.containers.size():
		label("%s %d×%d" % [arena.containers[loot_container].name,arena.container_size(loot_container).x,arena.container_size(loot_container).y],Vector2(200,4))
		if arena.accessible_store(): build_store_grid(arena.containers[loot_container].loot)
		else: label("离容器太远，请重新接近。",Vector2(202,51))
		label("Ctrl 左键:1件 · Shift 左键:半堆\n右键转移 · Esc 返回",Vector2(200,167)).add_theme_font_size_override("font_size",9)

func build_character() -> void:
	panel.position = Vector2(24,8); panel.size = Vector2(432,254)
	label("人物 · 随身装备",Vector2(12,7)).add_theme_font_size_override("font_size",12)
	button("关闭[B]",Rect2(365,5,57,22),back)
	var health_button:=button("健康状态",Rect2(265,5,84,22),open_health);health_button.name="HealthPageButton"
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
		var value = EquipmentSlot.new(); value.inventory_ui = self; value.slot = slot; value.item_id=arena.equipment[slot]; value.tooltip_extra="拖拽装备/放回背包 · F切换"
		value.position = Vector2(38,77+slot*42); value.size = Vector2(28,28)
		value.icon = icon(arena.equipment[slot]); value.expand_icon = true; value.add_theme_constant_override("icon_max_width",20)
		value.modulate = Color("e8d397") if arena.active_slot == slot else Color.WHITE
		value.tooltip_text = (Items.info(arena.equipment[slot]).name if arena.equipment[slot] != "" else "空武器槽")+" · 拖拽装备/放回背包 · F切换"
		value.pressed.connect(func(): arena.select_weapon(slot)); panel.add_child(value); equipment_buttons.append(value)
	for i in range(4):
		label("道具栏",Vector2(184,43+i*37)).add_theme_font_size_override("font_size",9)
		var value:=BackpackSlot.new(); value.name="ToolSlot%d" % i; value.inventory_ui=self; value.slot=i; value.item_id=arena.backpacks.slots[i]
		value.position=Vector2(153,34+i*37); value.size=Vector2(28,28); value.icon=icon(value.item_id); value.expand_icon=true; value.add_theme_constant_override("icon_max_width",20)
		value.text="—" if value.item_id=="" else ""; value.tooltip_text="道具槽 · 可装备背包、护甲、鞋或隐蔽衣"; value.tooltip_extra="背包、护甲、鞋类、隐蔽衣各最多一个；可拖到空道具槽换位，或拖回物品栏卸下"
		value.pressed.connect(func():
			if arena.backpacks.slots[i]!="": show_item("tool",arena.backpacks.slots[i],i))
		panel.add_child(value)
	var capacity:=label("物品栏 %d格" % (arena.bag.columns*arena.bag.rows),Vector2(232,30)); capacity.add_theme_font_size_override("font_size",10)
	capacity.tooltip_text="基础20格 + 背包扩容%d格；最多装备一个背包" % (arena.bag.columns*arena.bag.rows-20)
	character_clock = label("",Vector2(12,190)); character_clock.add_theme_font_size_override("font_size",9)
	build_bag(panel,Vector2(232,52))
	board.scale=Vector2.ONE*minf(1,114.0/board.size.x)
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
	details = Control.new(); details.position = Vector2(350,52); details.size = Vector2(76,152)
	details.mouse_filter = MOUSE_FILTER_IGNORE; panel.add_child(details); refresh_details()
	label("Ctrl:1件 · Shift:半堆 · F:切换武器",Vector2(180,243)).add_theme_font_size_override("font_size",8)
func build_store_grid(_data: Dictionary) -> void:
	var grid = arena.current_grid()
	if grid == null: return
	var cold_id: String=arena.construction.selected_storage if page!="trunk" and arena.phase=="home" and arena.construction!=null else ""
	var cold: Dictionary=arena.home_site.stations.get(cold_id,{}) if arena.home_site!=null and cold_id!="" else {}
	if page=="trunk":pass
	elif cold.get("kind","")=="cold_storage":
		arena.power.dispatch(arena.world_time)
		label("通电保鲜×0.2" if arena.power.powered(cold_id) else "断电：常速腐败",Vector2(200,29)).add_theme_font_size_override("font_size",9)
		button("电力管理",Rect2(352,27,82,19),func(): back(); arena.power.open(cold_id))
	else: label((arena.container_type_name(loot_container)+" · 已搜索" if arena.has_method("container_type_name") else "已搜索物资") if arena.phase == "field" else "家园储物",Vector2(200,29)).add_theme_font_size_override("font_size",9)
	store_board = Surface.new(); store_board.inventory_ui = self; store_board.target = "store"
	store_board.custom_minimum_size = Vector2(grid.columns*19,grid.rows*19)
	store_board.mouse_filter = MOUSE_FILTER_STOP
	if arena.phase=="home" or page=="trunk":
		store_board.position=Vector2(200,48)
		store_board.size=store_board.custom_minimum_size
		store_board.scale=Vector2.ONE*minf(1,minf(120.0/store_board.size.y,254.0/store_board.size.x))
		panel.add_child(store_board)
	else:
		var scroll := ScrollContainer.new()
		scroll.position = Vector2(200,54); scroll.size = Vector2(254,116)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		panel.add_child(scroll); scroll.add_child(store_board)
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

func detail_note(value: String,point: Vector2) -> Label:
	var note:=Label.new(); note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; note.clip_text=true; note.add_theme_font_size_override("font_size",8)
	note.text=value; note.position=point; details.add_child(note); note.size=Vector2(76,64); return note
func refresh_details() -> void:
	if not is_instance_valid(details): return
	for child in details.get_children(): details.remove_child(child); child.queue_free()
	if selected_source == "bag" and (selected < 0 or selected >= arena.bag.entries.size() or arena.bag.entries[selected].id != selected_id): clear_selection()
	if selected_source == "store" and (not arena.accessible_store() or int(arena.current_store().get(selected_id, 0)) <= 0): clear_selection()
	if selected_source=="tool" and (selected<0 or selected>=4 or arena.backpacks.slots[selected]!=selected_id): clear_selection()
	if selected_id == "" and not is_character_page(): return
	var hint := Label.new(); hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.size = Vector2(76,48); hint.add_theme_font_size_override("font_size",10)
	hint.text = "选择物品\n使用 / 装备" if selected_id == "" else "物品操作"
	details.add_child(hint)
	if selected_id!="":
		var title:=Label.new(); title.name="SelectedItemName"; title.text=Items.info(selected_id).name; title.position=Vector2(0,18); title.size=Vector2(76,26); title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; title.add_theme_font_size_override("font_size",10); Items.paint_name(title,selected_id); details.add_child(title)
	if selected_id in ["molotov","extinguisher"]:load("res://expedition/fire_item_menu.gd").details(self);return
	if selected_id in ["lure","mine"]:load("res://expedition/trap_menu.gd").details(self);return
	if selected_id=="canteen":load("res://expedition/canteen_menu.gd").details(self);return
	var first_y := 48 if is_character_page() else 60
	var second_y := 74 if is_character_page() else 88
	if selected_source=="tool":
		button("卸下护甲" if Items.info(selected_id).has("armor_reduction") else "卸下装备" if Items.info(selected_id).has("gear_group") else "卸下背包",Rect2(0,first_y,76,22),func():
			if not arena.backpacks.unequip(Vector2i(-1,-1),selected): refresh_details(),details)
		var info: String=arena.backpacks.unequip_plan(Vector2i(-1,-1),selected).issue
		if Items.info(selected_id).has("gear_group"):info+="\n"+Items.info(selected_id).description
		if Items.info(selected_id).has("armor_reduction"):info+="\n"+Items.info(selected_id).description
		detail_note(info,Vector2(0,second_y)).size.y=98
	if selected_source == "bag" and arena.phase != "ended":
		if Items.info(selected_id).has("armor_reduction"):
			button("装备护甲",Rect2(0,first_y,76,22),func():arena.backpacks.equip(selected),details)
			var condition: Dictionary=load("res://expedition/armor_state.gd").ensure(arena.bag.entries[selected])
			detail_note("已损坏，无法防护" if condition.current<=0 else "护甲仍可使用",Vector2(0,second_y)).size.y=42
		elif Items.info(selected_id).has("gear_group"):
			button("装备",Rect2(0,first_y,76,22),func():arena.backpacks.equip(selected),details)
			detail_note(Items.info(selected_id).description,Vector2(0,second_y)).size.y=56
		elif Items.info(selected_id).has("pack_bonus"):
			button("装备背包",Rect2(0,first_y,76,22),func():
				if not arena.backpacks.equip(selected): refresh_details(),details)
			var reason: String=arena.backpacks.plan(selected).issue
			detail_note(reason if reason!="" else "扩充背包空间\n可拖入任意道具槽",Vector2(0,104))
		elif Items.weapon(selected_id) >= 0:
			button("装到槽1", Rect2(0, first_y, 76, 22), func(): arena.equip_item(selected, 0); clear_selection(); rebuild(), details)
			button("装到槽2", Rect2(0, second_y, 76, 22), func(): arena.equip_item(selected, 1); clear_selection(); rebuild(), details)
		elif selected_id in ["molotov","extinguisher","guitar","fermented_liquid","whiskey","sleeping_pill","repair_kit","can", "ration", "water", "raw_water", "bandage", "medicine","antibiotics","serum","splint","painkiller","strong_painkiller","stimulant"] or Items.info(selected_id).get("mental_consumable",false) or Items.info(selected_id).has("raw_hunger") or Items.info(selected_id).has("cooked_hunger"):
			var use_button:=button("使用", Rect2(0, first_y, 76, 22), func(): arena.use_item(selected); clear_selection(); rebuild(), details)
			if selected_id=="guitar":
				use_button.text="弹奏";use_button.tooltip_text="演奏可以舒缓心情；关闭背包后长按E，移动取消。"
			if selected_id in arena.medical.MEDICAL_ITEMS:
				var preview: Dictionary=arena.medical.preview(selected_id,arena.health,arena.world_time)
				use_button.tooltip_text=Items.info(selected_id).description;use_button.disabled=not preview.effective
				detail_note(Items.info(selected_id).description,Vector2(0,104)).size.y=90

			if selected_id not in arena.medical.MEDICAL_ITEMS and Items.info(selected_id).get("raw_cure","")!="parasites":
				detail_note(Items.info(selected_id).description,Vector2(0,104)).size.y=94

			if selected_id=="raw_water":
				use_button.text="饮用生水";use_button.tooltip_text="可能患肠胃病；建议先在厨房烧开。"
			if Items.info(selected_id).get("raw_cure","")=="parasites":
				use_button.text="生食大蒜"
				use_button.tooltip_text=Items.info(selected_id).description
				detail_note("生食立愈寄生虫\n烹饪不保留此作用",Vector2(0,104))
	if selected_source=="bag" and selected_id!="":
		var drop_y:=second_y+60 if Items.info(selected_id).has("gear_group") else second_y+44 if Items.info(selected_id).has("armor_reduction") else 100 if Items.weapon(selected_id)>=0 else second_y
		var drop=button("丢弃",Rect2(0,drop_y,76,22),func():
			if selected<0 or selected>=arena.bag.entries.size(): return
			var quantity: int=arena.bag.entries[selected].quantity
			var amount:=1 if Input.is_physical_key_pressed(KEY_CTRL) else ceili(quantity/2.0) if Input.is_physical_key_pressed(KEY_SHIFT) else quantity
			arena.drops.discard(selected,amount),details)
		drop.tooltip_text="丢到脚边：默认整堆，Ctrl单件，Shift一半"
		var definition: Dictionary=Items.info(selected_id)
		var consumable: bool=definition.get("mental_consumable",false) or definition.has("raw_hunger") or definition.has("cooked_hunger") or selected_id in arena.medical.MEDICAL_ITEMS or selected_id in ["molotov","extinguisher","guitar","fermented_liquid","whiskey","sleeping_pill","repair_kit","can","ration","water","raw_water","bandage","medicine"]
		if not consumable and not definition.has("gear_group") and not definition.has("pack_bonus"):
			var note_y: float=drop_y+26
			var text: String=definition.description
			if selected_id=="filter_module":text+="\n剩余过滤%d次" % load("res://expedition/filter_state.gd").uses(arena.bag.entries[selected])
			detail_note(text,Vector2(0,note_y)).size.y=maxf(40,198-note_y)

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
	return {"source":source,"id":id,"index":index,"entry":grid.entries[index].duplicate(true),"phase":arena.phase,"container":loot_container,"store_token":store_token(),"quantity":maxi(1,int(ceil(quantity/2.0))) if half else 1 if split else quantity}

func valid_drag(data) -> bool:
	if not data is Dictionary or not data.has_all(["source","id","phase"]): return false
	if data.source=="tool":
		var slot:=int(data.get("slot",-1))
		return data.phase==arena.phase and arena.backpacks.permitted() and slot>=0 and slot<4 and data.id!="" and arena.backpacks.slots[slot]==data.id and data.get("slots",[])==arena.backpacks.slots and data.get("armor",arena.backpacks.armor_entry)==arena.backpacks.armor_entry
	if data.source == "equipment":
		var slot := int(data.get("slot",-1))
		return data.phase == arena.phase and arena.phase != "ended" and arena.attack_time < 0 and slot >= 0 and slot < 2 and data.id != "" and arena.equipment[slot] == data.id and data.get("equipment",[]) == arena.equipment
	if not data.has_all(["index","entry"]): return false
	if data.phase != arena.phase or arena.phase == "ended": return false
	if data.source=="store" and data.get("store_token",store_token())!=store_token():return false
	if data.source == "store" and (not arena.accessible_store() or int(data.get("container",-2)) != loot_container): return false
	var grid = arena.bag if data.source == "bag" else arena.current_grid()
	if grid == null: return false
	var index := int(data.index)
	return index >= 0 and index < grid.entries.size() and grid.entries[index] == data.entry

func drop_cell(at_position: Vector2, data: Dictionary) -> Vector2i:
	return Vector2i(floori(at_position.x/19),floori(at_position.y/19))-data.get("grab_cell",Vector2i.ZERO)

func can_drop(target: String, at_position: Vector2, data) -> bool:
	if page!="trunk" and target=="store" and arena.phase=="home" and arena.construction!=null and arena.construction.readonly() and data is Dictionary and data.get("source","")!="store": return false
	if not valid_drag(data): return false
	if data.source=="tool": return target=="bag" and arena.backpacks.unequip_plan(drop_cell(at_position,data),int(data.slot)).issue==""
	if data.source == "equipment" and target != "bag": return false
	var grid = arena.bag if target == "bag" else arena.current_grid()
	if grid == null: return false
	if not grid.accepts(str(data.id)):return false
	var probe = arena.Bag.new(grid.columns,grid.rows); probe.restore(grid.entries)
	var cell := drop_cell(at_position,data)
	if data.source == target: return probe.drag_entry(int(data.index),cell.x,cell.y,int(data.quantity))
	return probe.add_at(data.id,int(data.quantity),cell.x,cell.y,-1,data.entry) < int(data.quantity)

func drop(target: String, at_position: Vector2, data) -> void:
	if not can_drop(target,at_position,data): return
	var cell := drop_cell(at_position,data)
	if data.source=="tool": arena.backpacks.unequip(cell,int(data.slot)); return
	if data.source == "equipment":
		arena.unequip_to_bag(int(data.slot),cell); return
	if data.source != target:
		if target == "store": arena.transfer_from_bag(int(data.index),int(data.quantity),cell)
		else: arena.transfer_from_store(data.id,cell,int(data.quantity),int(data.index))
		return
	var grid = arena.bag if target == "bag" else arena.current_grid()
	if grid.drag_entry(int(data.index),cell.x,cell.y,int(data.quantity)):
		if target == "store": arena.sync_current_store()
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
	home_hint.hide()
	trunk_shortcut.visible=arena.phase=="field" and not menu_open and not has_open_workbench() and not settings.opened and arena.garage!=null and arena.garage.cargo_accessible(arena.garage.trip_vehicle)
	power_shortcut.position=Vector2(84,232) if arena.defending() else Vector2(8,232)
	power_shortcut.visible=arena.phase=="home" and not menu_open and not has_open_workbench() and not settings.opened
	report_shortcut.visible=arena.phase=="home" and not arena.defending() and not menu_open and not has_open_workbench() and not settings.opened and arena.home_durability!=null and not arena.home_durability.last_report.is_empty()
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
func show_minimap() -> bool:
	return arena.phase in ["home","field"] and not menu_open and not settings.opened and not has_open_workbench()
func _draw() -> void:
	if menu_open and is_character_page():
		draw_rect(get_viewport_rect(),Color(0.025,0.045,0.037,0.95))
		return
	if arena.phase == "ended": draw_rect(Rect2(0, 0, 480, 270), Color("101c18"))
	if show_minimap():
		draw_circle(local_map.POSITION+Vector2.ONE*local_map.RADIUS,local_map.RADIUS,Color(0.75,0.72,0.62,0.3),false,0.6,true)



func build_departure() -> void:
	panel.position=Vector2(96,27); panel.size=Vector2(288,232)
	label("院门 · 外出准备",Vector2(12,8))
	var place: String=arena.departure_map_name() if arena.has_method("departure_map_name") else "学校"
	if arena.has_method("select_field_map"):
		var map_picker:=OptionButton.new();map_picker.name="DepartureMap";map_picker.position=Vector2(170,7);map_picker.size=Vector2(106,22);map_picker.add_theme_font_size_override("font_size",9)
		map_picker.add_item("学校");map_picker.add_item("医院");map_picker.select(1 if arena.selected_field_map=="hospital" else 0)
		map_picker.item_selected.connect(func(index):arena.select_field_map("school" if index==0 else "hospital"));panel.add_child(map_picker)
	label("%s · %s · %s" % [place,arena.weather.LABELS[arena.weather.at(arena.world_time).kind],"汽车遮雨" if arena.garage!=null and arena.garage.selected in ["gas_car","electric_car"] else "露天旅行"],Vector2(12,36)).add_theme_font_size_override("font_size",9)
	var travel: float=3.0*(arena.garage.factor() if arena.garage!=null else 1.0)
	label("去程%.2f游戏小时 · 精力 %.1f\n返程%.2f游戏小时 · 不耗精力/能源" % [travel,arena.departure_energy(),travel],Vector2(12,61)).add_theme_font_size_override("font_size",9)
	if arena.garage!=null:
		var options: Array=["walk"];options.append_array(arena.garage.vehicles.keys());var picker:=OptionButton.new();picker.name="DepartureVehicle";picker.position=Vector2(12,88);picker.size=Vector2(156,23);picker.add_theme_font_size_override("font_size",9)
		for id in options:picker.add_item("步行" if id=="walk" else str(arena.garage.spec_for(id).name))
		picker.select(options.find(arena.garage.selected));picker.item_selected.connect(func(index):arena.garage.choose(options[index]));panel.add_child(picker)
		button("车库管理",Rect2(179,88,97,23),arena.garage.open).add_theme_font_size_override("font_size",9)
	if arena.garage!=null:
		label("去程能源 %.1f %s" % [arena.garage.energy_fee(),"Wh" if arena.garage.selected=="electric_car" else "热值"],Vector2(12,144)).add_theme_font_size_override("font_size",8)
	var depart:=button("出发前往"+place,Rect2(12,116,157,26),arena.deploy)
	depart.disabled=arena.survival.energy+0.00001<arena.departure_energy() or not arena.survival.can_accelerate() or (arena.garage!=null and arena.garage.departure_issue()!="")
	depart.tooltip_text=arena.garage.departure_issue() if arena.garage!=null else ""
	button("返回[Esc]",Rect2(179,116,97,26),back)
	button("关上院门" if arena.raids.gate_open else "打开院门 · 门外施工",Rect2(12,154,264,26),func():back();arena.raids.begin_gate())
	button("院门重建 / 升级",Rect2(12,190,264,26),arena.gate_work.open).add_theme_font_size_override("font_size",10)

func build_construction() -> void:
	panel.position=Vector2(16,12); panel.size=Vector2(448,246)
	button("关闭[Esc]",Rect2(356,8,80,22),back)
	if page=="construction_project":
		var project: Dictionary=arena.construction.projects.get(construction_project,{})
		if project.is_empty(): back(); return
		label(project.spec.name+" · 施工管理",Vector2(14,12))
		label("施工 %d%% · 材料已锁定在工地\n靠近静止长按E，松手或离开暂停\n取消退材料，已用时间与精力不退" % roundi(project.progress*100),Vector2(14,54))
		button("取消施工并退款",Rect2(14,174,164,26),func():
			arena.construction.cancel(construction_project); back())
		return
	# Catalogue owns its local theme; ordinary inventory panels keep their style.
	for child in panel.get_children(): panel.remove_child(child); child.queue_free()
	load("res://expedition/construction_menu.gd").render(self)

func current_workbench():
	if workbench!=null and workbench.active: return workbench
	if arena.homestead!=null:
		for kitchen in arena.homestead.work_panels():
			if kitchen.active: return kitchen
	return null
func has_open_workbench() -> bool: return current_workbench()!=null
var selected_lamp_kind:="strong"
func build_planter() -> void:
	var system=arena.homestead
	var id: String=system.selected_station
	var station: Dictionary=arena.home_site.stations[id]
	panel.position=Vector2(16,12); panel.size=Vector2(448,246)
	label(station.name,Vector2(14,10)); button("关闭[Esc]",Rect2(356,7,80,23),back)
	if station.get("build_spec",{}).has("continuous_watts"):button("供能",Rect2(108,7,48,23),arena.power.open.bind(id))
	var mushroom: bool=station.get("build_spec",{}).get("mushroom_only",false)
	var choice:=OptionButton.new();choice.name="GrowLampKind";choice.position=Vector2(162,7);choice.size=Vector2(82,23);choice.add_item("小型灯");choice.add_item("强光灯");choice.select(0 if selected_lamp_kind=="small" else 1);choice.visible=not mushroom;panel.add_child(choice)
	choice.item_selected.connect(func(index):selected_lamp_kind="small" if index==0 else "strong";rebuild())
	var installed: bool=arena.power.lamps.has(id)
	var same: bool=installed and arena.power.lamps[id].get("kind","strong")==selected_lamp_kind
	var lamp_button:=button("管理灯具" if same else "更换灯具" if installed else "安装灯具",Rect2(250,7,98,23),arena.power.open.bind(id) if same else arena.power.start_lamp.bind(id,selected_lamp_kind))
	lamp_button.name="GrowLampAction";lamp_button.visible=not mushroom
	var lamp_spec: Dictionary=arena.power.lamp_spec(selected_lamp_kind)
	lamp_button.icon=load(lamp_spec.art);lamp_button.expand_icon=true;lamp_button.add_theme_constant_override("icon_max_width",16)
	var change: Dictionary=arena.power.lamp_change(id,selected_lamp_kind);var materials: Array[String]=[]
	for item in change.inputs:materials.append(Items.info(item).name+"×"+str(change.inputs[item]))
	var refunds: Array[String]=[]
	for item in change.returns:refunds.append(Items.info(item).name+"×"+str(change.returns[item]))
	lamp_button.tooltip_text="%s · 补光+%d · %dW\n覆盖本设施全部槽位，手动开关，安装后默认关闭" % [lamp_spec.name,lamp_spec.light_bonus,lamp_spec.watts]
	if not same:
		lamp_button.tooltip_text+="\n安装："+("无新增材料" if materials.is_empty() else "、".join(materials))+" · %d游戏分钟/精力%d" % [lamp_spec.minutes,lamp_spec.energy]
		if not refunds.is_empty():lamp_button.tooltip_text+="\n完成退回："+"、".join(refunds)
		var missing: Array=arena.construction.plan(change).missing
		lamp_button.disabled=not missing.is_empty()
		if not missing.is_empty():lamp_button.tooltip_text+="\n缺少："+"、".join(missing)
		if arena.health<=20 or arena.survival.energy<=0 or not arena.survival.can_accelerate():lamp_button.disabled=true
		for activity in system.jobs.values():
			if activity.station==id:lamp_button.disabled=true;break
	if system.jobs.has(system.job_key(id,-1)):
		var install: Dictionary=system.jobs[system.job_key(id,-1)]
		lamp_button.disabled=true; label("生长灯安装 %d%% · 关闭页面后近旁长按E继续" % roundi(install.progress*100),Vector2(14,78)).add_theme_font_size_override("font_size",10)
		button("取消安装并退料",Rect2(14,150,192,24),system.cancel_action.bind(system.job_key(id,-1))); return
	var climate: Dictionary=system.climate(station,arena.world_time)
	label("场景%.1f℃ · 盆内%.1f℃ · 光照%s" % [float(climate.get("scene_temperature",climate.temperature)),float(climate.temperature),["无光","弱光","充分"][int(climate.light_level)]],Vector2(14,36)).add_theme_font_size_override("font_size",9)
	button("温控与附属",Rect2(310,33,126,23),arena.thermal.open.bind(id)).add_theme_font_size_override("font_size",9)
	label("播种/收获：10分、精力3 · 浇水/施肥：10分、精力1 · 长按E推进",Vector2(14,229)).add_theme_font_size_override("font_size",8)
	selected_plant_slot=clampi(selected_plant_slot,0,station.plants.size()-1)
	if station.plants.size()>2:
		for i in range(station.plants.size()):
			var crop_name: String="空槽" if station.plants[i].crop.is_empty() else station.plants[i].crop.name
			var pick:=button("%d · %s" % [i+1,crop_name],Rect2(14+(i%2)*100,70+int(i/2)*50,92,42),func(): selected_plant_slot=i; rebuild())
			pick.name="PlantSlot%d" % i; pick.tooltip_text="选择槽位%d，右侧管理播种、浇水、施肥、收获" % (i+1)
			if selected_plant_slot==i: pick.modulate=Color("c4d99e")
	for index in range(station.plants.size()):
		if station.plants.size()>2 and index!=selected_plant_slot: continue
		var slot: int=index; var plant=station.plants[slot]; var x:=228 if station.plants.size()>2 else 14+index*214
		var key: String=system.job_key(id,slot)
		if system.jobs.has(key):
			var job: Dictionary=system.jobs[key]
			label(system.action_name(job.kind)+" %d%%" % roundi(job.progress*100),Vector2(x,66))
			label("关闭后近旁长按E继续 · 松手暂停\n"+str(job.get("issue","时间/精力已用不退")),Vector2(x,100)).add_theme_font_size_override("font_size",9)
			button("取消活动并退料",Rect2(x,170,192,24),system.cancel_action.bind(key)); continue
		if plant.crop.is_empty():
			label("空种植槽",Vector2(x,64))
			build_crop_choices(system,id,slot,Vector2(x,90),climate)
			continue
		var picture=load("res://expedition/item_name_picture.gd").new(); picture.inventory_ui=self; picture.item_id=plant.crop.id; picture.tooltip_text=plant.crop.name; picture.texture=icon(plant.crop.id); picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; picture.position=Vector2(x,64); picture.size=Vector2(40,40); panel.add_child(picture)
		Items.paint_name(label(plant.crop.name,Vector2(x+46,64)),plant.crop.id)
		if plant.mature(): label("可收获",Vector2(x+46,82)).add_theme_font_size_override("font_size",9)
		var meter:=ProgressBar.new(); meter.position=Vector2(x,111); meter.size=Vector2(192,7); meter.custom_minimum_size.y=7; meter.show_percentage=false; meter.value=plant.growth/plant.target()*100
		var track:=StyleBoxFlat.new(); track.bg_color=Color("273e31"); track.set_content_margin_all(0)
		var fill:=StyleBoxFlat.new(); fill.bg_color=Color("91ab6b"); fill.set_content_margin_all(0)
		meter.add_theme_stylebox_override("background",track); meter.add_theme_stylebox_override("fill",fill)
		panel.add_child(meter); meter.size=Vector2(192,4)
		var reason: String="成熟待收" if plant.mature() else "缺水暂停" if plant.water_until<=arena.world_time else "温度不适暂停" if not system.Plant.temperature_allowed(plant.crop,float(climate.temperature)) else "光照不适暂停" if plant.crop.get("dark_only",false) and climate.light_level!=0 else "光照不足暂停" if climate.light_level<plant.crop.light else "正在生长"
		label("%s · %.1f/%.0f有效小时\n%.0f–%.0f℃ · 水%.1fh%s" % [reason,plant.growth,plant.target(),plant.crop.temperature_min,plant.crop.temperature_max,maxf(0,plant.water_until-arena.world_time)/3600," · 已肥" if plant.fertilized else ""],Vector2(x,124)).add_theme_font_size_override("font_size",9)
		button("浇水 · 生水%d" % int(plant.crop.get("water_cost",1)),Rect2(x,165,92,25),system.start_action.bind(id,slot,"water"))
		button("施肥",Rect2(x+100,165,92,25),system.start_action.bind(id,slot,"fertilize"))
		var harvest=button("收获",Rect2(x,198,192,25),system.start_action.bind(id,slot,"harvest")); harvest.disabled=not plant.mature()
		harvest.tooltip_text="收获后保留植株继续生长，不返种" if plant.crop.has("regrow_hours") else "收获作物并保底返还同种种子"
func build_crop_choices(system,id: String,slot: int,at: Vector2,climate: Dictionary) -> void:
	var scroll:=ScrollContainer.new(); scroll.name="CropChoices%d" % slot; scroll.position=at; scroll.size=Vector2(192,132); scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED; panel.add_child(scroll)
	var list:=VBoxContainer.new(); list.size_flags_horizontal=Control.SIZE_EXPAND_FILL; list.add_theme_constant_override("separation",6); scroll.add_child(list)
	for definition in system.CROPS.data:
		if not system.crop_allowed(id,str(definition.id)):continue
		var pick:=Button.new(); pick.name="CropChoice_"+str(definition.id); pick.custom_minimum_size=Vector2(172,28); pick.pressed.connect(system.start_action.bind(id,slot,"sow",definition.id)); list.add_child(pick)
		pick.icon_alignment=HORIZONTAL_ALIGNMENT_LEFT; pick.icon=icon(definition.id); pick.expand_icon=true; pick.add_theme_constant_override("icon_max_width",20)
		var action=label("播种",Vector2(30,5),pick); action.mouse_filter=MOUSE_FILTER_IGNORE; action.add_theme_font_size_override("font_size",9)
		var title=label(definition.name,Vector2(66,5),pick); title.mouse_filter=MOUSE_FILTER_IGNORE; title.add_theme_font_size_override("font_size",9); Items.paint_name(title,definition.id)
		pick.disabled=not system.Plant.temperature_allowed(definition,float(climate.temperature))
		pick.tooltip_text="种子1 · 可生长%.0f–%.0f℃ · 10游戏分钟/精力3 · %d标准日成熟" % [definition.temperature_min,definition.temperature_max,definition.days]
		if definition.get("dark_only",false):pick.tooltip_text+="\n菌床永久遮光；需48有效暗小时，不能装灯"
		if definition.has("regrow_hours"):pick.tooltip_text+="\n收获后留株续长，不返种；仍需浇水和适宜温光"
		if int(definition.get("water_cost",1))>1: pick.tooltip_text+="\n每次浇水需生水2（双倍用水），不延长24小时有效期"
		if pick.disabled:pick.tooltip_text+="\n当前温度不适，请调整位置或温控"

func close_notice(dialog: Window) -> void:
	if not is_instance_valid(dialog):return
	if active_dialog==dialog:active_dialog=null
	dialog.hide();dialog.queue_free();sync_pause()
func notice(text: String) -> void:
	if is_instance_valid(active_dialog):close_notice(active_dialog)
	var dialog:=AcceptDialog.new();dialog.ok_button_text="知道了";dialog.title="提示";dialog.dialog_text=text;dialog.theme=panel.theme;add_child(dialog)
	active_dialog=dialog;dialog.process_mode=Node.PROCESS_MODE_ALWAYS
	dialog.close_requested.connect(func():close_notice(dialog));dialog.confirmed.connect(func():close_notice(dialog))
	dialog.popup_centered();sync_pause()
func ask(text: String,action: Callable,accept_text: String="确认") -> void:
	if is_instance_valid(active_dialog):close_notice(active_dialog)
	var dialog:=ConfirmationDialog.new();dialog.ok_button_text=accept_text;dialog.cancel_button_text="取消";dialog.title="确认";dialog.dialog_text=text;dialog.theme=panel.theme;add_child(dialog)
	active_dialog=dialog;dialog.process_mode=Node.PROCESS_MODE_ALWAYS
	dialog.confirmed.connect(func():close_notice(dialog);action.call())
	dialog.canceled.connect(func():close_notice(dialog));dialog.popup_centered();sync_pause()

func store_token() -> String:
	return "trunk:"+arena.garage.cargo_car if page=="trunk" else page+":"+str(loot_container)+":"+arena.construction.selected_storage
