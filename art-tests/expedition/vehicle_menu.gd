extends RefCounted
const Style=preload("res://expedition/construction_menu.gd")
static func render(ui):
	var work=ui.arena.garage
	ui.panel.position=Vector2(12,10);ui.panel.size=Vector2(456,250)
	Style.words(ui,"车辆与燃料",Vector2(12,10),0,12)
	ui.button("车库作业",Rect2(250,6,100,24),work.open)
	ui.button("关闭[Esc]",Rect2(358,6,86,24),ui.back)
	if work.vehicles.is_empty():Style.words(ui,"尚未制造载具",Vector2(18,65),0,11);return
	var options: Array=work.vehicles.keys()
	if not options.has(work.target_car):work.target_car=options[0]
	var car: String=work.target_car;var spec: Dictionary=work.spec_for(car)
	var picker:=OptionButton.new();picker.name="ManagedVehicle";picker.position=Vector2(12,44);picker.size=Vector2(160,26);picker.add_theme_font_size_override("font_size",10)
	for id in options:picker.add_item(work.spec_for(id).name)
	picker.select(options.find(car));picker.item_selected.connect(func(index):work.target_car=options[index];ui.rebuild());ui.panel.add_child(picker)
	Style.picture(ui,load(spec.art),Rect2(22,88,142,92))
	if car in ["motorcycle","gas_car"]:
		var fuel: String=work.vehicles[car].get("fuel_id","")
		Style.words(ui,"燃料："+("空" if fuel=="" else ui.Items.info(fuel).name)+" · %.2f热值" % float(work.vehicles[car].get("fuel_left",0)),Vector2(188,48),0,10)
		var y:=84
		for id in work.FUELS:
			var load_button=ui.button("装入"+ui.Items.info(id).name+" ×1",Rect2(188,y,132,25),work.load_fuel.bind(car,id));load_button.name="Load_"+id
			load_button.tooltip_text=work.fuel_issue(car,id);load_button.disabled=load_button.tooltip_text!="";y+=32
		ui.button("卸回完整燃料 ×1",Rect2(188,182,150,25),work.unload_fuel.bind(car))
	elif car=="electric_car":Style.words(ui,"出发从家园蓄电一次扣费\n当前蓄电 %.1fWh" % ui.arena.power.charge,Vector2(188,90),0,11)
	else:Style.words(ui,"自行车不消耗燃料",Vector2(188,90),0,11)
	if car in ["gas_car","electric_car"]:
		var cargo=ui.button("整理后备箱",Rect2(12,208,152,27),work.open_cargo.bind(car));cargo.name="OpenTrunk";cargo.disabled=not work.cargo_accessible(car)
	Style.words(ui,"装卸需靠近车库；车库损毁仍保留车辆和货物",Vector2(180,222),0,8)
	for child in ui.panel.get_children():
		if child is Button:child.add_theme_font_size_override("font_size",9)
