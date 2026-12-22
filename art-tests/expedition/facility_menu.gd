extends RefCounted
static func render(ui):
	var manager=ui.arena.maintenance;var home=ui.arena.home_site;var theme=load("res://expedition/construction_menu.gd")
	ui.panel.position=Vector2(12,10);ui.panel.size=Vector2(456,250);ui.panel.add_theme_stylebox_override("panel",theme.style("18271f",5))
	theme.words(ui,"设施管理",Vector2(12,10),0,12)
	ui.button("建造目录",Rect2(320,5,88,24),ui.arena.construction.open_catalog);ui.button("×",Rect2(418,5,26,24),ui.back)
	var scroll:=ScrollContainer.new();scroll.name="ManagedFacilities";scroll.position=Vector2(12,42);scroll.size=Vector2(218,194);scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;ui.panel.add_child(scroll)
	var column:=VBoxContainer.new();column.custom_minimum_size.x=200;column.add_theme_constant_override("separation",5);scroll.add_child(column)
	var ids: Array=[]
	for id in home.stations:
		if manager.eligible(id):ids.append(id)
	if manager.selected not in ids:manager.selected=str(ids[0]) if not ids.is_empty() else ""
	for id in ids:
		var station: Dictionary=home.stations[id]
		var button:=Button.new();button.custom_minimum_size=Vector2(200,32);button.text=station.name+" · "+("地下室" if station.floor==-1 else "阳台层" if station.floor==1 else "一楼")
		button.add_theme_stylebox_override("normal",theme.style("3d513b" if manager.selected==id else "223329"));button.add_theme_stylebox_override("hover",theme.style("43573e"))
		if manager.jobs.has(id):button.text+=" · "+("搬移中" if manager.jobs[id].kind=="move" else "拆除中")
		button.pressed.connect(func():manager.selected=id;ui.rebuild());column.add_child(button)
	if ids.is_empty():theme.words(ui,"暂无可管理的自建设施",Vector2(18,55),200,10,theme.MUTED);return
	var id: String=manager.selected;var station: Dictionary=home.stations[id]
	theme.words(ui,station.name,Vector2(246,43),190,11)
	theme.picture(ui,ui.arena.construction.art_texture(station.build_spec),Rect2(246,70,62,54))
	theme.words(ui,"不可摧毁 · 不挡通行\n占地2×1" if station.get("kind","")=="soundwall" else "耐久 %d/%d\n占地 %d×%d" % [station.get("health",0),station.get("max_health",0),station.build_spec.footprint[0],station.build_spec.footprint[1]],Vector2(320,78),118,9,theme.MUTED)
	if manager.jobs.has(id):
		var job: Dictionary=manager.jobs[id]
		theme.words(ui,("搬移" if job.kind=="move" else "拆除")+" · %d%%\n回到原设施旁长按E继续" % roundi(job.progress*100),Vector2(246,138),190,10)
		if str(job.get("issue",""))!="":theme.words(ui,job.issue,Vector2(246,175),190,8,"d7a78b")
		ui.button("返回现场",Rect2(246,207,89,27),ui.back)
		ui.button("取消任务",Rect2(343,207,89,27),func():manager.cancel(id))
	else:
		theme.words(ui,"10游戏分钟 · 精力0\n搬移选址时可经楼梯切换楼层",Vector2(246,138),190,9,theme.MUTED)
		var moving=ui.button("搬移选址",Rect2(246,207,89,27),func():manager.choose_move(id));moving.disabled=ui.arena.defending()
		var demolition=ui.button("拆除",Rect2(343,207,89,27),func():manager.confirm_demolish(id));demolition.disabled=ui.arena.defending() or not manager.may_demolish(id)
		demolition.tooltip_text="不能拆除最后一件内部设施" if not manager.may_demolish(id) else "返还50%建材，内部物品落地"
