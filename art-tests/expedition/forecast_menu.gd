extends RefCounted
static func render(ui):
	var sys=ui.arena.utilities;var station: Dictionary=ui.arena.home_site.stations[sys.selected]
	ui.arena.power.dispatch(ui.arena.world_time);sys.refresh_forecast(sys.selected,ui.arena.world_time)
	ui.panel.position=Vector2(16,12);ui.panel.size=Vector2(448,246);ui.label("气象预报",Vector2(12,8)).add_theme_font_size_override("font_size",12);ui.button("关闭[Esc]",Rect2(356,5,80,22),ui.back)
	var stamp: float=station.get("observed_at",-1)
	ui.label(("观测：第%d天 %02d:%02d" % [floori(stamp/86400)+1,floori(fmod(stamp/3600,24)),floori(fmod(stamp/60,60))]) if stamp>=0 else "暂无观测记录",Vector2(12,34)).add_theme_font_size_override("font_size",9)
	ui.label("持续耗电50W" if ui.arena.power.powered(sys.selected) else "缺电/关闭 · 保留旧预报",Vector2(240,34)).add_theme_font_size_override("font_size",9)
	var scroll:=ScrollContainer.new();scroll.position=Vector2(12,56);scroll.size=Vector2(424,178);scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;ui.panel.add_child(scroll)
	var list:=VBoxContainer.new();list.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(list)
	for entry in station.get("forecast",[]):
		var row:=HBoxContainer.new();row.add_theme_constant_override("separation",12);row.custom_minimum_size.y=24;list.add_child(row)
		var text:=Label.new();text.add_theme_font_size_override("font_size",9);text.custom_minimum_size.x=104;text.text="第%d天 %02d–%02d时" % [int(entry.index)/4+1,int(entry.index)%4*6,(int(entry.index)%4+1)*6];row.add_child(text)
		var pic:=TextureRect.new();pic.texture=ui.icon("weather_"+str(entry.kind));pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;pic.custom_minimum_size=Vector2(20,20);row.add_child(pic)
		var detail:=Label.new();detail.add_theme_font_size_override("font_size",9);detail.text="%s · %s · %.1f℃" % [ui.arena.weather.LABELS[entry.kind],"有风" if entry.wind else "无风",float(entry.minimum)];row.add_child(detail)
