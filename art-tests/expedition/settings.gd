extends Control
var ui
var opened := false
var box := PanelContainer.new()
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP; visible = false
	var shade := ColorRect.new(); shade.color = Color(0,0,0,0.7)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); shade.mouse_filter = MOUSE_FILTER_IGNORE; add_child(shade)
	box.theme = ui.panel.theme; box.custom_minimum_size.x = 256
	box.add_theme_stylebox_override("panel",ui.panel.get_theme_stylebox("panel")); add_child(box)
	var margin := MarginContainer.new()
	for side in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+side,12)
	box.add_child(margin)
	var column := VBoxContainer.new(); column.add_theme_constant_override("separation",6); margin.add_child(column)
	var title := Label.new(); title.text = "设置 · 单机暂停"; title.add_theme_font_size_override("font_size",14); column.add_child(title)
	var fullscreen := CheckButton.new(); fullscreen.text = "全屏显示"
	fullscreen.button_pressed = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	fullscreen.toggled.connect(func(value): DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if value else DisplayServer.WINDOW_MODE_WINDOWED)); column.add_child(fullscreen)
	var ranges := CheckButton.new(); ranges.text = "显示调试范围"; ranges.button_pressed = ui.arena.debug_ranges
	ranges.toggled.connect(func(value): ui.arena.debug_ranges = value); column.add_child(ranges)
	var hint := Label.new(); hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; hint.custom_minimum_size.x = 232
	hint.add_theme_font_size_override("font_size",10); hint.text = "B 背包 · Esc 返回/设置 · F 切换武器\n左Ctrl 潜行 · WASD 移动 · 右键/J 攻击 · E 搜索"; column.add_child(hint)
	var resume := Button.new(); resume.text = "返回游戏 [Esc]"; resume.custom_minimum_size.y = 26
	resume.pressed.connect(toggle); column.add_child(resume)
func toggle() -> void:
	opened = not opened; visible = opened; ui.sync_pause()
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE and get_viewport().gui_is_dragging():
		get_viewport().gui_cancel_drag()
		get_viewport().set_input_as_handled()
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		if opened: toggle()
		elif not ui.back(): toggle()
		get_viewport().set_input_as_handled()
func _process(_delta: float) -> void:
	if opened: box.position = (get_viewport_rect().size-box.size)/2
