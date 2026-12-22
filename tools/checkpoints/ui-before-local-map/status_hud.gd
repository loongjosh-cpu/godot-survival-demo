extends Control
const Icon = preload("res://expedition/ui_icon.gd")
const Items = preload("res://expedition/items.gd")
var arena
var health_bar: ProgressBar
var survival_bars: Dictionary = {}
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
		var point := Vector2(8 if i < 3 else 82,6+(i%3)*14)
		var icon := Icon.new(); icon.kind = spec[0]; icon.position = point; add_child(icon)
		var bar := make_bar(Color(spec[2]),52,7); bar.position = point+Vector2(14,2); bar.size = Vector2(52,7)
		var empty:=StyleBoxEmpty.new(); bar.add_theme_stylebox_override("background",empty)
		var fill:=StyleBoxFlat.new(); fill.bg_color=Color(spec[2]); bar.add_theme_stylebox_override("fill",fill)
		bar.mouse_filter = MOUSE_FILTER_PASS; bar.tooltip_text = spec[1]; add_child(bar)
		if i == 0: health_bar = bar
		else: survival_bars[["energy","hunger","water","sanity"][i-1]] = bar
	clock.position = Vector2(318, 7); clock.mouse_filter = MOUSE_FILTER_IGNORE
	clock.add_theme_font_size_override("font_size", 10)
	add_child(clock)
	environment_label.position=Vector2(318,50); environment_label.mouse_filter=MOUSE_FILTER_IGNORE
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
		var button := Button.new()
		button.custom_minimum_size = Vector2(32, 28)
		button.expand_icon = true; button.add_theme_constant_override("icon_max_width", 20)
		button.pressed.connect(func(): arena.select_weapon(slot))
		weapon_row.add_child(button); buttons.append(button)
	var hint := Label.new(); hint.text = "F"; hint.mouse_filter = MOUSE_FILTER_IGNORE
	weapon_row.add_child(hint)
	arena.presentation_changed.connect(update_state)
	update_state(arena.presentation_state())
	feedback_label.position = Vector2(8,251); feedback_label.size = Vector2(464,18)
	feedback_label.mouse_filter = MOUSE_FILTER_IGNORE
	feedback_label.add_theme_font_size_override("font_size",10)
	feedback_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(feedback_label)

func update_state(value: Dictionary) -> void:
	snapshot = value
	health_bar.value = value.health
	if value.has("survival"):
		var state: Dictionary = value.survival
		for key in survival_bars:
			var bar: ProgressBar = survival_bars[key]
			bar.max_value = state.energy_max if key == "energy" else 100
			bar.value = state[key]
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
	elif value.phase=="ended": clock.text += "\n生存结束"
	for slot in range(2):
		buttons[slot].icon = arena.ui.icon(value.equipment[slot])
		buttons[slot].modulate = Color("f0cd82") if int(value.active_slot) == slot else Color("a3aaa1")
		buttons[slot].tooltip_text = Items.info(value.equipment[slot]).name if value.equipment[slot] != "" else "空武器槽"

var location_label: Label
func _process(_delta: float) -> void:
	if snapshot.is_empty(): return
	var playing: bool=snapshot.phase in ["home","field"] and not arena.ui.menu_open and not arena.ui.settings.opened and not arena.ui.workbench.active
	var field: bool=playing and snapshot.phase=="field"
	if location_label == null:
		location_label = Label.new(); location_label.position = Vector2(318,36); location_label.mouse_filter = MOUSE_FILTER_IGNORE
		location_label.size=Vector2(156,14); location_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		location_label.add_theme_font_size_override("font_size",10); add_child(location_label)
	location_label.visible = playing and snapshot.has("location")
	location_label.text = str(snapshot.get("location",""))
	environment_label.visible=playing and snapshot.phase=="home" and snapshot.has("environment")
	if environment_label.visible:
		var climate: Dictionary=snapshot.environment
		environment_label.text="光照 %s\n温度 常温 · %.1f℃" % [["无光","弱光","充分"][int(climate.light_level)],float(climate.temperature)]
		environment_label.tooltip_text="环境测试值：暂未接天气、季节或设施调温"
	feedback_label.text = arena.feedback
	if arena.survival.hunger <= 0 or arena.survival.water <= 0:
		feedback_label.text = "正在因饥饿/缺水失去生命，请按B补给"
	elif arena.survival.food_left > 0 and arena.feedback_time <= 0:
		feedback_label.text = "饱餐 · 精力消耗-30% · 剩余%d游戏分钟" % ceili(arena.survival.food_left/60)
	feedback_label.visible = playing and (arena.feedback_time > 0 or arena.survival.food_left > 0 or arena.survival.hunger <= 0 or arena.survival.water <= 0)
	weapon_row.visible = field
	var point: Vector2 = arena.player.get_global_transform_with_canvas().origin
	near_stamina.visible = playing and float(snapshot.stamina) < near_stamina.max_value - 0.1
	near_stamina.position = point + Vector2(-15, 10)
	point = point.clamp(Vector2(55, 70), Vector2(425, 205))
	action_bar.visible = false; action_label.visible = false
	if playing and snapshot.phase=="home" and arena.sleeping:
		action_bar.visible=true; action_label.visible=true
		action_bar.value=arena.sleep_progress/36.0; action_label.text="休息 · E起身"
		action_bar.position=point+Vector2(-47,12); action_label.position=point+Vector2(-47,21)
	if not field: return
	if snapshot.has("door_action"):
		action_bar.value = 100 * float(snapshot.door_progress)
		action_label.text = str(snapshot.door_action)+" · 1.5秒"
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
