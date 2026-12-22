extends RefCounted
const Style=preload("res://expedition/construction_menu.gd")
static func render(ui):
	var work=ui.arena.garage;var station: Dictionary=work.station();var spec: Dictionary=work.spec_for(work.selection)
	ui.panel.position=Vector2(12,10);ui.panel.size=Vector2(456,250);ui.panel.add_theme_stylebox_override("panel",Style.style("18271f",5))
	Style.words(ui,"车库",Vector2(12,9),0,12);Style.words(ui,"耐久 %d/300 · %s" % [station.health,"可使用" if work.operational() else "待重建" if station.get("destroyed",false) else "待修复"],Vector2(64,12),0,9)
	ui.button("车辆/后备箱",Rect2(250,6,108,24),work.open_vehicles)
	ui.button("关闭[Esc]",Rect2(364,6,80,24),ui.back)
	if work.operational():
		var worker: Dictionary=ui.arena.power.workers.get("garage",{})
		ui.button("停用供电" if worker.get("enabled",false) else "启用供电",Rect2(12,40,112,24),ui.arena.power.toggle.bind("garage"))
		Style.words(ui,"20W待机 · 电动作业另收100Wh/批",Vector2(136,45),0,9,Style.MUTED)
	else:Style.words(ui,"首次修复后解锁；维修包仅补耐久",Vector2(12,44),0,9,Style.MUTED)
	if not work.job.is_empty():
		Style.words(ui,work.job.spec.name+" · %d%%" % roundi(work.job.progress*100),Vector2(18,87),0,12)
		Style.words(ui,"近旁静止长按E · 松手暂停\n断电保留进度，已用能源不返还",Vector2(18,122),0,10,Style.MUTED)
		ui.button("关闭后继续作业",Rect2(18,184,176,28),ui.back)
		ui.button("取消并退回原料",Rect2(248,184,188,28),work.cancel)
	else:
		var scroll:=ScrollContainer.new();scroll.name="GarageRecipes";scroll.position=Vector2(12,78);scroll.size=Vector2(150,158);scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;ui.panel.add_child(scroll)
		var list:=VBoxContainer.new();list.add_theme_constant_override("separation",5);scroll.add_child(list)
		for row in work.GARAGE.data:
			var button:=Button.new();button.custom_minimum_size=Vector2(136,29);button.text=row.name;button.add_theme_font_size_override("font_size",9);button.pressed.connect(func():work.selection=row.id;ui.rebuild());list.add_child(button)
		var art: String=spec.get("art","res://expedition/art/home/garage-repaired-v1.png")
		Style.picture(ui,load(art),Rect2(176,76,70,48));Style.words(ui,spec.name,Vector2(254,78),0,11)
		Style.words(ui,"%d游戏分钟 · 精力%d\n作业电费%dWh" % [spec.minutes,spec.energy,spec.work_wh],Vector2(254,98),0,8,Style.MUTED)
		var y:=132
		for item in spec.inputs:
			Style.picture(ui,ui.icon(item),Rect2(176,y,13,13),item);Style.words(ui,ui.Items.info(item).name+" ×"+str(int(spec.inputs[item])),Vector2(194,y),0,8);y+=14
		if not spec.has("factor") and spec.id!="repair":
			var picker:=OptionButton.new();picker.position=Vector2(302,143);picker.size=Vector2(136,25);picker.add_theme_font_size_override("font_size",9);picker.add_item("油车");picker.add_item("电车");picker.select(0 if work.target_car=="gas_car" else 1);picker.item_selected.connect(func(index):work.target_car="gas_car" if index==0 else "electric_car";ui.rebuild());ui.panel.add_child(picker)
		var reason: String=work.issue_for(spec.id,work.target_car);var start=ui.button("开始作业",Rect2(300,204,138,27),work.begin_recipe.bind(spec.id,work.target_car));start.disabled=reason!="";start.tooltip_text=reason
	for child in ui.panel.get_children():
		if child is Button:child.add_theme_font_size_override("font_size",9)
