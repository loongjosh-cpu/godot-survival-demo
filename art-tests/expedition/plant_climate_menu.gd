extends RefCounted
static func render(ui):
	var work=ui.arena.thermal;var id: String=work.selected;var station: Dictionary=ui.arena.home_site.stations[id]
	var s: Dictionary=work.state(station,ui.arena.world_time);ui.arena.power.dispatch(ui.arena.world_time)
	var climate: Dictionary=ui.arena.homestead.climate(station,ui.arena.world_time)
	ui.panel.position=Vector2(12,10);ui.panel.size=Vector2(456,250)
	ui.label(station.name+" · 温控与附属",Vector2(12,9)).add_theme_font_size_override("font_size",12)
	ui.button("返回种植",Rect2(270,6,88,24),ui.arena.homestead.open.bind(id))
	ui.button("关闭[Esc]",Rect2(364,6,80,24),ui.back)
	ui.label("场景 %.1f℃  自然盆温 %.1f℃  实际 %.1f℃" % [climate.scene_temperature,climate.natural_temperature,climate.temperature],Vector2(12,38)).add_theme_font_size_override("font_size",10)
	var job: Dictionary=work.job_for(id)
	if not job.is_empty():
		ui.label(("拆卸" if job.kind=="thermal_remove" else "安装")+work.SPECS.data[job.part].name+" · %d%%" % roundi(job.progress*100),Vector2(16,86))
		ui.label("关闭后近旁长按E继续 · 松手暂停\n已用时间/精力不返还\n"+str(job.issue),Vector2(16,118)).add_theme_font_size_override("font_size",10)
		ui.button("取消作业并退料",Rect2(16,196,194,28),ui.arena.homestead.cancel_action.bind(work.key(id)))
		ui.button("关闭后继续",Rect2(236,196,194,28),ui.back);return
	var built_in: bool=work.integrated(station)
	if built_in or s.parts.has("pad"):
		ui.label("加热目标",Vector2(12,68)).add_theme_font_size_override("font_size",10)
		var setpoint:=SpinBox.new();setpoint.name="PlantSetpoint";setpoint.position=Vector2(86,62);setpoint.size=Vector2(100,26);setpoint.min_value=16;setpoint.max_value=28;setpoint.step=1;setpoint.value=s.setpoint;setpoint.suffix="℃";setpoint.editable=work.editable(id);setpoint.value_changed.connect(func(value):work.set_temperature(id,value));ui.panel.add_child(setpoint)
		var load_id: String="load_"+id if built_in else "load_"+work.pad_id(id)
		var device: Dictionary=ui.arena.power.loads[load_id]
		var power=ui.button("关闭加热" if device.enabled else "开启加热",Rect2(198,62,108,26),ui.arena.power.toggle.bind(load_id) if built_in else work.toggle.bind(id,"pad"));power.disabled=not work.editable(id)
		ui.label("%dW · %s" % [device.watts,"供电中" if device.powered else "已关闭" if not device.enabled else "缺电"],Vector2(318,69)).add_theme_font_size_override("font_size",9)
	else:ui.label("温度仅影响种植 · 加热不能制冷",Vector2(12,68)).add_theme_font_size_override("font_size",9)
	var y:=101
	for part in ["cover","pad","shade"]:
		var spec: Dictionary=work.SPECS.data[part]
		ui.label(spec.name,Vector2(12,y+5)).add_theme_font_size_override("font_size",10)
		if built_in and part in ["cover","pad"]:
			ui.label("一体配置 · 不重复安装",Vector2(134,y+5)).add_theme_font_size_override("font_size",9)
		elif s.parts.has(part):
			var text: String="掀开" if part=="cover" and s.covered else "盖上" if part=="cover" else "收起" if part=="shade" and s.shaded else "展开" if part=="shade" else "按上方设置"
			if part!="pad":ui.button(text,Rect2(134,y,110,25),work.toggle.bind(id,part))
			else:ui.label("已安装 · 上方控制",Vector2(134,y+5)).add_theme_font_size_override("font_size",9)
			var remove=ui.button("拆卸",Rect2(332,y,98,25),work.ask_remove.bind(id,part));remove.disabled=work.issue(id,part,true)!="";remove.tooltip_text=work.issue(id,part,true)
		else:
			var reason: String=work.issue(id,part);var install=ui.button("安装",Rect2(332,y,98,25),work.start.bind(id,part));install.disabled=reason!=""
			var materials: Array[String]=[]
			for item in spec.inputs:materials.append(ui.Items.info(item).name+"×"+str(int(spec.inputs[item])))
			install.tooltip_text="、".join(materials)+"\n20游戏分钟 · 精力3\n"+reason
			ui.label("不支持" if not work.allowed(station,part) else "未安装",Vector2(134,y+5)).add_theme_font_size_override("font_size",9)
		y+=40
	ui.label("罩与垫可共存 · 帘降低自然光一级 · 灯光另计",Vector2(12,226)).add_theme_font_size_override("font_size",9)
	for child in ui.panel.get_children():
		if child is Button:child.add_theme_font_size_override("font_size",9)
