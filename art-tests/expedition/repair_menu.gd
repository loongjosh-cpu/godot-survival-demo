extends RefCounted
const Design=preload("res://expedition/construction_menu.gd")
static func render(ui):
	var repairs=ui.arena.repairs
	ui.panel.position=Vector2(12,10);ui.panel.size=Vector2(456,250);ui.panel.add_theme_stylebox_override("panel",Design.style("18271f",5))
	Design.words(ui,"设施维修",Vector2(14,10),0,12);ui.button("关闭[Esc]",Rect2(354,7,88,23),ui.back).add_theme_font_size_override("font_size",9)
	Design.picture(ui,ui.icon("repair_kit"),Rect2(14,40,28,28))
	Design.words(ui,"背包维修包 ×%d · 每包恢复100耐久，上限封顶" % ui.arena.bag.count("repair_kit"),Vector2(52,42),0,9)
	Design.words(ui,"每次10游戏分钟、精力1 · 近旁静止长按E · 战时暂停",Vector2(52,58),0,8,"a3afa0")
	var scroll:=ScrollContainer.new();scroll.name="RepairTargets";scroll.position=Vector2(14,84);scroll.size=Vector2(428,144);scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;ui.panel.add_child(scroll)
	var column:=VBoxContainer.new();column.size_flags_horizontal=Control.SIZE_EXPAND_FILL;column.add_theme_constant_override("separation",8);scroll.add_child(column)
	var count:=0
	for id in ui.arena.home_durability.ledger.assets:
		var asset: Dictionary=ui.arena.home_durability.ledger.assets[id]
		if asset.health<=0 or asset.health>=asset.maximum:continue
		count+=1;var station: Dictionary=ui.arena.home_site.stations[id]
		var row:=HBoxContainer.new();row.add_theme_constant_override("separation",10);column.add_child(row)
		var title:=Label.new();title.custom_minimum_size=Vector2(216,26);title.text=station.name+" · %.0f / %.0f" % [asset.health,asset.maximum];title.add_theme_font_size_override("font_size",10);row.add_child(title)
		var action:=Button.new();action.custom_minimum_size=Vector2(112,26);action.add_theme_font_size_override("font_size",9);row.add_child(action)
		if repairs.jobs.has(id):
			action.text="继续 %d%%" % roundi(repairs.jobs[id].progress*100);action.pressed.connect(func():ui.back())
			action.disabled=not ui.arena.home_site.accessible(id);action.tooltip_text="靠近该设施后继续维修"
			var cancel:=Button.new();cancel.text="取消";cancel.custom_minimum_size=Vector2(54,26);cancel.pressed.connect(repairs.cancel.bind(id));row.add_child(cancel)
		else:
			var reason: String=repairs.issue(id);action.text="使用维修包" if reason=="" else reason;action.disabled=reason!="";action.pressed.connect(repairs.begin.bind(id))
	if count==0:Design.words(ui,"没有可维修的受损设施",Vector2(14,91),0,10,"a3afa0")
	Design.words(ui,"维修包只修复现存设施；已摧毁的设施需重建。",Vector2(14,234),0,8,"a3afa0")
