extends RefCounted
const State=preload("res://expedition/fire_item_state.gd")
static func details(ui) -> void:
	var grid=ui.arena.bag if ui.selected_source=="bag" else ui.arena.current_grid()
	if grid==null or ui.selected<0 or ui.selected>=grid.entries.size():return
	var entry: Dictionary=grid.entries[ui.selected]
	if ui.selected_source=="bag":
		var index: int=ui.selected
		var action=ui.button("投掷" if entry.id=="molotov" else "灭火",Rect2(0,48,76,22),func():ui.arena.fire_items.begin(index),ui.details)
		action.disabled=ui.arena.fire_items.stage=="recovery" or ui.arena.attack_time>=0 or ui.arena.hit_stun>0
		if action.disabled:action.tooltip_text="关闭背包后等待当前动作结束"
		ui.button("丢到脚边",Rect2(0,76,76,22),func():ui.arena.drops.discard(index,1),ui.details)
	else:ui.detail_note("取至背包后使用",Vector2(0,48)).size.y=40
	ui.detail_note(ui.Items.info(entry.id).description,Vector2(0,108)).size.y=55
	if entry.id=="extinguisher":ui.detail_note("剩余喷射%d次" % State.uses(entry),Vector2(0,174)).size.y=16
	for child in ui.details.get_children():
		if child is Button:
			child.add_theme_font_size_override("font_size",9);var style:=StyleBoxFlat.new();style.bg_color=Color("293f33");style.set_corner_radius_all(3);style.content_margin_left=3;style.content_margin_right=3;style.content_margin_top=1;style.content_margin_bottom=1
			child.add_theme_stylebox_override("normal",style);var hover:=style.duplicate();hover.bg_color=Color("3c5543");child.add_theme_stylebox_override("hover",hover);child.add_theme_stylebox_override("pressed",hover);child.size=Vector2(76,22)
