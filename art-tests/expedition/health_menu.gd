extends RefCounted
static func duration(seconds: float) -> String:
	var minutes:=maxi(0,ceili(seconds/60))
	return "%d小时%d分" % [minutes/60,minutes%60] if minutes>=60 else "%d分" % minutes
static func render(ui):
	ui.panel.position=Vector2(16,12);ui.panel.size=Vector2(448,246)
	ui.label("健康状态",Vector2(14,8)).add_theme_font_size_override("font_size",12)
	ui.button("返回人物[Esc]",Rect2(330,6,104,24),ui.back)
	ui.arena.medical.sync_modifiers(ui.arena.survival,ui.arena.world_time)
	var summary: String="移动 %.0f%% · 体力恢复 %.0f%%\n饱腹消耗 ×%.2f · 饮水消耗 ×%.2f" % [ui.arena.movement_scale()*100,ui.arena.stamina_recovery_scale()*100,ui.arena.survival.product("hunger_cost"),ui.arena.survival.product("water_cost")]
	var totals=ui.label(summary,Vector2(14,35));totals.name="HealthTotals";totals.tooltip_text="综合效果包含精力、精神、饮水和疾病状态；不同来源连乘。";totals.add_theme_font_size_override("font_size",9)
	var scroll:=ScrollContainer.new();scroll.name="HealthStatusList";scroll.position=Vector2(14,78);scroll.size=Vector2(420,150);scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;ui.panel.add_child(scroll)
	var column:=VBoxContainer.new();column.size_flags_horizontal=Control.SIZE_EXPAND_FILL;column.add_theme_constant_override("separation",9);scroll.add_child(column)
	var states: Array=ui.arena.all_statuses()
	if states.is_empty():
		var empty:=Label.new();empty.text="当前没有伤口、疾病或药效";empty.add_theme_font_size_override("font_size",10);column.add_child(empty)
	for state in states:
		var row:=HBoxContainer.new();row.name="Health_"+str(state.id);row.add_theme_constant_override("separation",10);column.add_child(row)
		var icon:=TextureRect.new();icon.texture=ui.icon(str(state.icon_id) if state.has("icon_id") else "status_"+str(state.id));icon.custom_minimum_size=Vector2(28,32);icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;row.add_child(icon)
		var text:=VBoxContainer.new();text.custom_minimum_size.x=360;text.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(text)
		var title:=Label.new();title.text=state.name+(" · 剩余"+duration(float(state.until)-ui.arena.world_time) if is_finite(float(state.until)) else " · 条件状态");title.add_theme_font_size_override("font_size",10);text.add_child(title)
		var detail:=Label.new();detail.text=state.text;detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;detail.custom_minimum_size.x=350;detail.add_theme_font_size_override("font_size",8);text.add_child(detail)
