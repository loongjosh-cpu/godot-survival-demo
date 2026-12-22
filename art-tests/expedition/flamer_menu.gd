extends RefCounted
const Design=preload("res://expedition/construction_menu.gd")
static func render(ui):
	var fire=ui.arena.fire_defense;var id: String=fire.selected;var state: Dictionary=fire.states[id];var station: Dictionary=ui.arena.home_site.stations[id]
	ui.panel.position=Vector2(28,22);ui.panel.size=Vector2(424,224);ui.panel.add_theme_stylebox_override("panel",Design.style("18271f",5))
	Design.words(ui,"火焰喷射装置",Vector2(14,10),0,12);ui.button("关闭[Esc]",Rect2(328,7,82,24),ui.back)
	Design.picture(ui,station.sprite.texture,Rect2(20,48,76,72));Design.words(ui,"耐久 %d / 200" % station.get("health",200),Vector2(14,126),0,9)
	var mode: String="正在喷射" if state.spray_left>0 else "冷却 %.1f秒" % maxf(0,state.ready_at-fire.clock) if state.ready_at>fire.clock else "已启用 · 等待目标" if state.enabled else "已关闭"
	Design.words(ui,mode,Vector2(120,44),0,10);var toggle=ui.button("关闭装置" if state.enabled else "启用装置",Rect2(300,40,106,26),fire.toggle.bind(id));toggle.disabled=station.get("maintenance",false)
	Design.words(ui,"喷口方向",Vector2(120,82),0,9);var direction:=OptionButton.new();direction.name="FlameDirection";direction.position=Vector2(204,76);direction.size=Vector2(112,24);direction.add_theme_font_size_override("font_size",9)
	for name in ["向下","向上","向左","向右"]:direction.add_item(name)
	direction.select(state.direction);direction.disabled=ui.arena.defending() or station.get("maintenance",false);direction.item_selected.connect(func(index):fire.set_direction(id,index));ui.panel.add_child(direction)
	Design.words(ui,"余热值 %.2f · 喷射0.5/秒" % state.fuel_left,Vector2(120,110),0,9)
	var fuels: Array=fire.RULES.data.fuel_heat.keys();var picker:=OptionButton.new();picker.name="FlameFuel";picker.position=Vector2(120,138);picker.size=Vector2(100,24);picker.add_theme_font_size_override("font_size",9)
	for fuel in fuels:picker.add_item(ui.arena.Items.info(fuel).name)
	picker.select(fuels.find(state.chosen_fuel));picker.item_selected.connect(func(index):state.chosen_fuel=fuels[index];ui.rebuild());ui.panel.add_child(picker)
	ui.button("装入",Rect2(232,138,76,24),func():fire.load_fuel(id,state.chosen_fuel)).disabled=state.fuel_left>.000001 or station.get("maintenance",false)
	ui.button("取出",Rect2(320,138,76,24),fire.unload_fuel.bind(id)).disabled=not is_equal_approx(state.fuel_left,float(fire.RULES.data.fuel_heat.get(state.fuel_id,-1))) or station.get("maintenance",false)
	Design.words(ui,"前方2×2格 · 火区也会伤到自己\n喷射6秒 · 停喷后留火6秒 · 冷却10秒",Vector2(120,176),282,9,Design.MUTED)
	for child in ui.panel.get_children():
		if child is Button:child.add_theme_font_size_override("font_size",9)
