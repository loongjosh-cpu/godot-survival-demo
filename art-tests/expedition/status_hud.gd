extends Control
const Icon = preload("res://expedition/ui_icon.gd")
const Items = preload("res://expedition/items.gd")
var arena
var health_bar: ProgressBar
var survival_bars: Dictionary = {}
var state_values: Array[Label] = []
var near_stamina: ProgressBar
var action_bar: ProgressBar
var clock := Label.new()
var action_label := Label.new()
var weapon_row := HBoxContainer.new()
var buttons: Array[Button] = []
var snapshot: Dictionary = {}
var feedback_label := Label.new()
var environment_label := Label.new()

func style(color: Color) -> StyleBoxFlat:
	var result := StyleBoxFlat.new()
	result.bg_color = color
	result.border_color = Color("a49978")
	result.set_border_width_all(1)
	return result

func make_bar(color: Color, width: float, height: float) -> ProgressBar:
	var value := ProgressBar.new()
	value.custom_minimum_size = Vector2(width, height)
	value.show_percentage = false
	value.mouse_filter = MOUSE_FILTER_IGNORE
	value.add_theme_stylebox_override("background", style(Color("172520")))
	value.add_theme_stylebox_override("fill", style(color))
	return value

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = arena.ui.panel.theme
	var specs := [["heart","生命","bd6555"],["energy","精力","89b57a"],["food","饱腹","c69562"],["water","饮水","739eaf"],["mind","精神","b19ac5"]]
	for i in range(specs.size()):
		var spec: Array = specs[i]
		var point := Vector2(8 if i < 3 else 108,6+(i%3)*14)
		var icon := Icon.new(); icon.kind = spec[0]; icon.position = point; add_child(icon)
		var caption := Label.new()
		caption.text = spec[1]; caption.position = point+Vector2(14,-2)
		caption.add_theme_font_size_override("font_size",9)
		caption.add_theme_color_override("font_color",Color("eee7d2"))
		caption.add_theme_color_override("font_shadow_color",Color(0,0,0,0.65))
		caption.add_theme_constant_override("shadow_offset_x",1)
		caption.add_theme_constant_override("shadow_offset_y",1)
		caption.mouse_filter = MOUSE_FILTER_IGNORE; add_child(caption)
		var bar := make_bar(Color(spec[2]),52,7); bar.position = point+Vector2(36,2); bar.size = Vector2(52,7)
		var empty:=StyleBoxEmpty.new(); bar.add_theme_stylebox_override("background",empty)
		var fill:=StyleBoxFlat.new(); fill.bg_color=Color(spec[2]); bar.add_theme_stylebox_override("fill",fill)
		bar.mouse_filter = MOUSE_FILTER_PASS; bar.tooltip_text = spec[1]; add_child(bar)
		var number := Label.new(); number.position=point+Vector2(36,-2); number.size=Vector2(52,12)
		number.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; number.mouse_filter=MOUSE_FILTER_IGNORE
		number.add_theme_font_size_override("font_size",8)
		number.add_theme_color_override("font_color",Color.WHITE)
		number.add_theme_color_override("font_outline_color",Color("172520"))
		number.add_theme_constant_override("outline_size",2)
		add_child(number); state_values.append(number)
		if i == 0: health_bar = bar
		else: survival_bars[["energy","hunger","water","sanity"][i-1]] = bar
	clock.position = Vector2(334, 3); clock.size=Vector2(140,24); clock.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT; clock.mouse_filter = MOUSE_FILTER_IGNORE
	clock.add_theme_font_size_override("font_size", 9)
	add_child(clock)
	environment_label.position=Vector2(318,94); environment_label.size=Vector2(156,26); environment_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT; environment_label.mouse_filter=MOUSE_FILTER_IGNORE
	environment_label.add_theme_font_size_override("font_size",9); add_child(environment_label)
	near_stamina = make_bar(Color("cfab57"), 30, 4)
	near_stamina.size = Vector2(30, 4); near_stamina.hide(); add_child(near_stamina)
	action_bar = make_bar(Color("78ad99"), 94, 7)
	action_bar.size = Vector2(94, 7); add_child(action_bar)
	action_label.add_theme_font_size_override("font_size", 10)
	action_label.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(action_label)
	add_child(weapon_row)
	weapon_row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	weapon_row.position = Vector2(8, 216)
	for slot in range(2):
		var button=load("res://expedition/item_name_button.gd").new(); button.inventory_ui=arena.ui; button.tooltip_extra="F切换武器"
		button.custom_minimum_size = Vector2(32, 28)
		button.expand_icon = true; button.add_theme_constant_override("icon_max_width", 20)
		button.pressed.connect(func(): arena.select_weapon(slot))
		weapon_row.add_child(button); buttons.append(button)
	arena.presentation_changed.connect(update_state)
	update_state(arena.presentation_state())
	feedback_label.position = Vector2(150,62); feedback_label.size = Vector2(180,30)
	feedback_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; feedback_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; feedback_label.max_lines_visible=2; feedback_label.clip_text=true
	feedback_label.mouse_filter = MOUSE_FILTER_IGNORE
	feedback_label.add_theme_font_size_override("font_size",8)
	feedback_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(feedback_label)

func update_state(value: Dictionary) -> void:
	snapshot = value
	health_bar.value = value.health
	state_values[0].text="%d/%d" % [roundi(health_bar.value),roundi(health_bar.max_value)]
	if value.has("survival"):
		var state: Dictionary = value.survival
		for key in survival_bars:
			var bar: ProgressBar = survival_bars[key]
			bar.max_value = state.energy_max if key == "energy" else 100
			bar.value = state[key]
			state_values[["energy","hunger","water","sanity"].find(key)+1].text="%d/%d" % [roundi(bar.value),roundi(bar.max_value)]
			bar.tooltip_text = {"energy":"精力：睡眠恢复，归零降低移动与体力恢复","hunger":"饱腹：归零持续失去生命","water":"饮水：归零持续失去生命","sanity":"精神：高于80降低精力消耗，低于20降低上限"}[key]+" · %.1f / %.0f" % [bar.value,bar.max_value]
			bar.modulate = Color("ff7465") if key in ["hunger","water"] and bar.value <= 10 else (Color("f6cf78") if key in ["hunger","water"] and bar.value <= 20 else Color.WHITE)
	near_stamina.max_value = value.get("stamina_max",100)
	near_stamina.value = value.stamina
	var day := int(value.world_minute / 1440) + 1
	var hour := int(value.world_minute / 60) % 24
	var minute := int(value.world_minute) % 60
	clock.text = "第%d天 %02d:%02d" % [day, hour, minute]
	if value.phase == "field":
		var left := maxi(0, 600 - int(value.elapsed))
		clock.text += "\n%02d:%02d · %s" % [left/60, left%60, "可搜索" if int(value.elapsed) < 500 else "撤离期"]
	elif value.get("defending",false):clock.text+="\n家园防御 · 工作暂停"
	elif value.phase=="home" and value.get("raid_stage","")=="warning":clock.text+="\n第%d日18:00来袭" % int(value.raid_day)
	elif value.phase=="home" and value.get("raid_stage","")=="lockdown":clock.text+="\n封锁中 · 18:00来袭"
	elif value.phase=="ended": clock.text += "\n生存结束"
	for slot in range(2):
		buttons[slot].icon = arena.ui.icon(value.equipment[slot])
		buttons[slot].item_id=value.equipment[slot]
		buttons[slot].modulate = Color("f0cd82") if int(value.active_slot) == slot else Color("a3aaa1")
		buttons[slot].tooltip_text = Items.info(value.equipment[slot]).name if value.equipment[slot] != "" else "空武器槽"

var location_label: Label
func _process(_delta: float) -> void:
	if snapshot.is_empty(): return
	var playing: bool=snapshot.phase in ["home","field"] and not arena.ui.menu_open and not arena.ui.settings.opened and not arena.ui.has_open_workbench()
	var field: bool=playing and snapshot.phase=="field"
	if location_label == null:
		location_label = Label.new(); location_label.position = Vector2(338,78); location_label.mouse_filter = MOUSE_FILTER_PASS
		location_label.size=Vector2(136,12); location_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT; location_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		location_label.add_theme_font_size_override("font_size",8); add_child(location_label)
	location_label.visible = playing and snapshot.has("location")
	location_label.text = str(snapshot.get("location","")).trim_prefix("家园 · ")
	location_label.tooltip_text=str(snapshot.get("location","")); clock.visible=playing
	environment_label.visible=playing; environment_label.text=""
	if snapshot.has("environment"):
		var climate: Dictionary=snapshot.environment
		environment_label.text="光照：%s\n温度：%.1f℃\n%s · %s" % [["无光","弱光","充分"][int(climate.light_level)],float(climate.temperature),arena.weather.LABELS[arena.weather.at(arena.world_time).kind],"有风" if arena.weather.at(arena.world_time).wind else "无风"]
		environment_label.size.y=42
		location_label.tooltip_text+="\n光照 %s · 温度 %.1f℃" % [["无光","弱光","充分"][int(climate.light_level)],float(climate.temperature)]
	feedback_label.text = arena.feedback
	if arena.survival.hunger <= 0 or arena.survival.water <= 0:
		feedback_label.text = "正在因饥饿/缺水失去生命，请按B补给"
	feedback_label.visible = false
	weapon_row.visible = field or (playing and snapshot.get("defending",false))
	weapon_row.position=Vector2(8,232) if snapshot.phase=="home" and snapshot.get("defending",false) else Vector2(8,216)
	var point: Vector2 = arena.player.get_global_transform_with_canvas().origin
	near_stamina.visible = playing and float(snapshot.stamina) < near_stamina.max_value - 0.1
	near_stamina.position = point + Vector2(-15, 10)
	point = point.clamp(Vector2(55, 70), Vector2(425, 205))
	action_bar.visible = false; action_label.visible = false
	if playing and snapshot.phase=="home" and arena.sleeping:
		action_bar.visible=true; action_label.visible=true
		point=arena.get_global_transform_with_canvas()*arena.home_site.stations[arena.sleep_station].position
		action_bar.value=arena.sleep_progress/36.0; action_label.text=("休息 · 余%d小时 · E起身" % arena.sleep_hours_left) if arena.sleep_hours_left>0 else "休息 · E起身"
		action_bar.position=point+Vector2(-47,12); action_label.position=point+Vector2(-47,21)
	if playing and arena.leisure_kind!="":
		if arena.home_site.stations.has(arena.leisure_station):point=arena.get_global_transform_with_canvas()*arena.home_site.stations[arena.leisure_station].position
		action_bar.visible=true;action_label.visible=true;action_bar.value=arena.leisure_elapsed/18
		action_label.text=("坐靠休息" if arena.leisure_kind=="sofa" else "弹奏吉他")+" · 长按E"
		action_bar.position=point+Vector2(-47,12);action_label.position=point+Vector2(-47,21)
	if playing and snapshot.has("home_gate_action"):
		action_bar.visible=true;action_label.visible=true;action_bar.value=100*float(snapshot.home_gate_progress);action_label.text=str(snapshot.home_gate_action)+" · 1.5秒"
		action_bar.position=point+Vector2(-47,12);action_label.position=point+Vector2(-47,21)
	if not field: return
	if snapshot.has("door_action"):
		action_bar.value = 100 * float(snapshot.door_progress)
		action_label.text = str(snapshot.door_action)+" · 1.5秒"
	elif snapshot.has("tool_action"):
		action_bar.value=100*float(snapshot.tool_progress);action_label.text=str(snapshot.tool_action)
	elif snapshot.search_name != "":
		action_bar.value = 100 * float(snapshot.search_progress)
		action_label.text = "搜索 · " + snapshot.search_name
	elif float(snapshot.extraction) > 0:
		action_bar.value = 100 * float(snapshot.extraction) / 5.0
		action_label.text = "撤离 %.1f / 5秒" % snapshot.extraction
	else: return
	action_bar.visible = true; action_label.visible = true
	action_bar.position = point + Vector2(-47, 22)
	action_label.position = point + Vector2(-47, 30)
