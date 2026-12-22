extends "res://expedition/workbench_panel.gd"
const WellOrder = preload("res://systems/well_order.gd")
func _init():
	station_title="水井"; CATEGORIES=["取水"]
	RECIPES=[{"id":"WELL-001","name":"打生水","inputs":{},"outputs":{"raw_water":5},"minutes":60,"energy":8}]
func accepts(_id: String) -> bool: return false
func create_order():
	var result=WellOrder.new(); result.well=self; return result
func rebuild() -> void:
	if not active: return
	for child in frame.get_children(): frame.remove_child(child); child.queue_free()
	surfaces.clear(); frame.position=Vector2(80,14); frame.size=Vector2(320,242); frame.show(); meter.hide()
	text("水井",Vector2(16,12)).add_theme_font_size_override("font_size",12)
	var exit_button=button("×",Vector2(278,8),26,close); exit_button.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	text("每次生水5份 · 1游戏小时 · 精力8",Vector2(16,40))
	text("背包",Vector2(16,67)); build_grid("bag",Vector2(16,84))

	picture("raw_water",Vector2(153,81),Vector2(40,40))
	var note=text("优先放入背包\n放不下的掉在井边",Vector2(112,130)); note.add_theme_font_size_override("font_size",8)
	var start=button("开始打水",Vector2(110,190),130,approve); start.disabled=order.state in ["ready","working"]
	start.add_theme_stylebox_override("normal",box_style("a59664","",3)); start.add_theme_color_override("font_color",Color("15231e")); start.tooltip_text="确认后近旁静止长按E，松手暂停"
	if order.state in ["ready","working"]: button("取消取水",Vector2(110,216),130,cancel)
	status.position=frame.position+Vector2(110,161); status.size=Vector2(140,26); status.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT; status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; status.clip_text=true; status.add_theme_font_size_override("font_size",8); status.text=order.issue; status.show()

func approve() -> bool:
	var success:=super.approve()
	if success: arena.message("靠近水井，长按E打水；松手暂停")
	return success
func advance_work(delta: float) -> float:
	var previous: String=order.state
	var actual: float=super.advance_work(delta)
	if previous!="done" and order.state=="done": arena.message("取水完成：优先放入背包，余量掉在井边")
	return actual
func cancel() -> void:
	order.cancel(); arena.message("取水已取消，已耗时间和精力不退"); rebuild()
