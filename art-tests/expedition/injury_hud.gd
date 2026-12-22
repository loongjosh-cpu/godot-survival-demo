extends Control
var arena
var signature:=""
func _ready():
	mouse_filter=MOUSE_FILTER_IGNORE
func _process(_delta: float):
	visible=arena.phase in ["home","field"] and not arena.ui.menu_open and not arena.ui.settings.opened and not arena.ui.has_open_workbench()
	if not visible:return
	var states: Array=arena.all_statuses()
	var next:=JSON.stringify(states)+str(int(arena.world_time/60))
	if next==signature:return
	signature=next
	for child in get_children():remove_child(child);child.queue_free()
	for i in range(states.size()):
		var state: Dictionary=states[i]
		var b=load("res://expedition/injury_status_button.gd").new();b.tooltip_theme=arena.ui.panel.theme;b.name="Injury_"+str(state.id);b.position=Vector2(8+(i%3)*42,65+int(i/3)*34);b.size=Vector2(36,20);b.icon=arena.ui.icon(str(state.icon_id) if state.has("icon_id") else "status_"+str(state.id));b.expand_icon=true;b.add_theme_constant_override("icon_max_width",20)
		b.add_theme_stylebox_override("normal",StyleBoxEmpty.new());b.add_theme_stylebox_override("hover",StyleBoxEmpty.new());b.add_theme_stylebox_override("pressed",StyleBoxEmpty.new());b.add_theme_stylebox_override("focus",StyleBoxEmpty.new());b.tooltip_text=state.text+"\n倒计时按游戏时间；背包/容器暂停"
		b.pressed.connect(arena.ui.open_health);add_child(b)
		var left:=maxi(0,ceili((float(state.until)-arena.world_time)/60)) if is_finite(float(state.until)) else -1
		var countdown:=Label.new();countdown.position=b.position+Vector2(0,20);countdown.size=Vector2(36,12);countdown.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;countdown.add_theme_font_size_override("font_size",8);countdown.text="条件" if left<0 else (("%d时" % ceili(left/60.0)) if left>=60 else "%d分" % left);countdown.mouse_filter=MOUSE_FILTER_IGNORE;add_child(countdown)
