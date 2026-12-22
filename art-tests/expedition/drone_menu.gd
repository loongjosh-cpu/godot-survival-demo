extends RefCounted
const Menu=preload("res://expedition/trade_menu.gd")
static func render(ui):
	var system=ui.arena.logistics;var id: String=system.selected
	ui.panel.position=Vector2(8,8);ui.panel.size=Vector2(464,254)
	Menu.text(ui,"无人机平台",Vector2(14,10),14);Menu.button(ui,"×",Rect2(426,8,26,24),ui.back)
	if not system.accessible(id):Menu.text(ui,"平台当前不可用",Vector2(14,42));return
	var p: Dictionary=system.platforms[id]
	var refresh=func(action: Callable):action.call();ui.rebuild()
	Menu.button(ui,"制造机体 / 模块",Rect2(14,36,140,24),func():ui.menu_open=false;ui.arena.homestead.facilities[id].open())
	if p.machine.is_empty():
		Menu.text(ui,"未停放无人机",Vector2(14,70),11)
		var index:=-1
		for i in range(ui.arena.bag.entries.size()):
			if ui.arena.bag.entries[i].id=="drone":index=i;break
		var dock=Menu.button(ui,"放入背包中的无人机",Rect2(14,94,176,24),refresh.bind(system.dock.bind(id,index)));dock.disabled=index<0
		return
	var s: Dictionary=p.machine.drone
	var status: String="飞行中 · 剩余%.1f游戏小时" % [maxf(0,float(p.order.arrival)-ui.arena.world_time)/3600] if system.busy(id) else "电量 %d%% · %s" % [roundi(float(s.charge_seconds)/36),"充电中" if p.charging else "待命"]
	Menu.text(ui,status,Vector2(14,68),9)
	var charging=Menu.button(ui,"充电",Rect2(14,88,66,22),refresh.bind(system.charge.bind(id)));charging.disabled=system.busy(id) or not p.cargo.entries.is_empty() or system.work_busy(id) or p.charging or float(s.charge_seconds)>=3600
	var remove=Menu.button(ui,"取出机体",Rect2(86,88,104,22),refresh.bind(system.undock.bind(id)));remove.disabled=system.busy(id) or not p.cargo.entries.is_empty()
	Menu.text(ui,"模块 · %d/3" % s.modules.size(),Vector2(14,116),10)
	for i in range(s.modules.size()):
		var b=Menu.button(ui,"卸下 "+ui.Items.info(s.modules[i]).name,Rect2(14,134+i*23,176,21),refresh.bind(system.uninstall.bind(id,i)));b.disabled=system.busy(id) or not p.cargo.entries.is_empty()
	var index:=0
	for module in ["communication_module","cargo_module"]:
		var source:=-1
		for i in range(ui.arena.bag.entries.size()):
			if ui.arena.bag.entries[i].id==module:source=i;break
		var b=Menu.button(ui,"安装"+ui.Items.info(module).name,Rect2(14+index*112,211,108,22),refresh.bind(system.install.bind(id,source)));b.disabled=source<0 or s.modules.size()>=3 or system.busy(id) or not p.cargo.entries.is_empty();index+=1
	Menu.text(ui,"返航货舱 · %d×%d" % [p.cargo.columns,p.cargo.rows],Vector2(238,36),10)
	var scroll:=ScrollContainer.new();scroll.name="DroneCargo";scroll.position=Vector2(238,60);scroll.size=Vector2(210,146);ui.panel.add_child(scroll)
	var rows:=VBoxContainer.new();rows.custom_minimum_size.x=190;scroll.add_child(rows)
	for i in range(p.cargo.entries.size()):
		var e: Dictionary=p.cargo.entries[i];var b:=Button.new();b.text=ui.Items.info(e.id).name+" ×%d · 取出" % e.quantity;b.add_theme_font_size_override("font_size",9);b.pressed.connect(refresh.bind(system.collect.bind(id,i)));rows.add_child(b)
	if p.cargo.entries.is_empty():
		var label:=Label.new();label.text="尚无返航货物";label.add_theme_font_size_override("font_size",9);rows.add_child(label)
	Menu.button(ui,"整理货舱",Rect2(250,211,174,22),refresh.bind(p.cargo.organize))
