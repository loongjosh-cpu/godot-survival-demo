extends RefCounted
static func render(ui):
	var sys=ui.arena.utilities;var station: Dictionary=ui.arena.home_site.stations[sys.selected];var collector: bool=station.kind=="rain_collector"
	ui.panel.position=Vector2(8,8);ui.panel.size=Vector2(464,254)
	ui.label(station.name,Vector2(12,8)).add_theme_font_size_override("font_size",12);ui.button("关闭[Esc]",Rect2(372,5,80,22),ui.back)
	ui.label("背包",Vector2(12,35));ui.build_bag(ui.panel,Vector2(12,55));ui.board.scale=Vector2.ONE*minf(1,120.0/ui.board.size.x)
	ui.label("独立储水 · 仅生水/净水" if collector else "独立储水 · 仅净水",Vector2(200,8)).add_theme_font_size_override("font_size",8)
	ui.build_store_grid({})
	ui.details=Control.new();ui.details.position=Vector2(110,44);ui.details.size=Vector2(82,202);ui.details.mouse_filter=Control.MOUSE_FILTER_IGNORE;ui.panel.add_child(ui.details);ui.refresh_details()
	if collector:
		var uses: int=load("res://expedition/filter_state.gd").uses(station.filter) if not station.filter.is_empty() else 0
		ui.label("滤芯剩余 %d / 10" % uses,Vector2(200,178)).add_theme_font_size_override("font_size",9)
		var one=ui.button("过滤1份",Rect2(200,196,72,21),func():sys.filter_water());one.disabled=uses==0 or station.grid.count("raw_water")==0 or ui.arena.defending()
		var all=ui.button("过滤全部",Rect2(280,196,80,21),func():sys.filter_water(true));all.disabled=one.disabled
		ui.button("装入/换芯",Rect2(200,223,90,21),func():sys.install_filter()).disabled=ui.arena.defending()
		ui.button("取出滤芯",Rect2(300,223,90,21),func():sys.remove_filter()).disabled=uses==0 or ui.arena.defending()
	for child in ui.panel.get_children():
		if child is Button:
			child.add_theme_font_size_override("font_size",9)
			var style:=StyleBoxFlat.new();style.bg_color=Color("293f33");style.set_corner_radius_all(3);style.content_margin_left=4;style.content_margin_right=4;style.content_margin_top=2;style.content_margin_bottom=2
			child.add_theme_stylebox_override("normal",style);var hover:=style.duplicate();hover.bg_color=Color("3c5543");child.add_theme_stylebox_override("hover",hover);child.add_theme_stylebox_override("pressed",hover);child.size.y=22
