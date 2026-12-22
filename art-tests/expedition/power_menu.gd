extends RefCounted
static func render(ui):
	var power=ui.arena.power; var home=ui.arena.home_site
	ui.panel.position=Vector2(16,12); ui.panel.size=Vector2(448,246)
	ui.label("家园电力",Vector2(14,8)).add_theme_font_size_override("font_size",12)
	ui.button("关闭[Esc]",Rect2(356,6,80,23),ui.back)
	var summary: Dictionary=power.overview(ui.arena.world_time)
	var demand: float=summary.served
	ui.label("发电 %.0f W" % power.supply(ui.arena.world_time),Vector2(14,36))
	ui.label("用电 %.0f W" % demand,Vector2(156,36))
	ui.label("储电 %.0f / %.0f Wh" % [power.charge,power.capacity()],Vector2(280,36)).add_theme_font_size_override("font_size",9)
	var meter:=ProgressBar.new(); meter.position=Vector2(14,59); meter.size=Vector2(420,5); meter.custom_minimum_size.y=5; meter.show_percentage=false; meter.max_value=maxf(1,power.capacity()); meter.value=power.charge
	var track:=StyleBoxFlat.new(); track.bg_color=Color("263c31"); track.set_content_margin_all(0); var fill:=StyleBoxFlat.new(); fill.bg_color=Color("99ad76"); fill.set_content_margin_all(0); meter.add_theme_stylebox_override("background",track); meter.add_theme_stylebox_override("fill",fill); ui.panel.add_child(meter)
	meter.size=Vector2(420,5)
	var flow:=Label.new(); flow.name="PowerFlow"; flow.position=Vector2(14,66); flow.size=Vector2(420,16); flow.add_theme_font_size_override("font_size",8)
	var net_text: String="供电不足" if summary.unserved>0 else "收支平衡"
	if summary.net>0.000001: net_text="余电 %.0fW" % summary.net
	elif summary.net< -0.000001: net_text="电池供电 %.0fW" % -summary.net
	if summary.estimate_seconds>=0 and summary.change_seconds>=0 and summary.change_seconds<summary.estimate_seconds:
		net_text+=" · 约%s后供能变化" % duration(summary.change_seconds)
	elif summary.estimate_seconds>=0: net_text+=" · 当前速率约%s%s" % [duration(summary.estimate_seconds),"充满" if summary.net>0 else "耗尽"]
	elif summary.net>0 and power.capacity()<=power.charge: net_text+=" · 储满弃电" if power.capacity()>0 else " · 未建蓄电箱"
	flow.text="缺口 %.0fW · %d台缺电 · " % [summary.unserved,summary.waiting]+net_text
	flow.tooltip_text="请求 %.0fW / 实供 %.0fW；关闭%d台。时间为游戏时间，按当前速率估算，不保证跨日照、燃料耗尽后仍保持。仅统计当前正在工作的负载，未开工队列不算需求。" % [summary.requested,summary.served,summary.disabled]
	ui.panel.add_child(flow)
	var scroll:=ScrollContainer.new(); scroll.name="PowerDeviceList"; scroll.position=Vector2(14,86); scroll.size=Vector2(420,126); scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED; ui.panel.add_child(scroll)
	var column:=VBoxContainer.new(); column.size_flags_horizontal=Control.SIZE_EXPAND_FILL; column.add_theme_constant_override("separation",6); scroll.add_child(column)
	var entries: Array=power.devices.values(); entries.append_array(power.lamps.values())
	entries.append_array(power.workers.values())
	entries.append_array(power.loads.values())
	entries.sort_custom(func(a,b): return a.sequence<b.sequence)
	for device in entries:
		var id: String=device.id; var station: Dictionary=home.stations[device.get("station",id)]; var lamp: bool=power.lamps.has(id)
		var row:=HBoxContainer.new(); row.name="PowerRow_"+id; row.custom_minimum_size.y=34; row.add_theme_constant_override("separation",8); column.add_child(row)
		var icon:=TextureRect.new(); icon.texture=load(power.lamp_spec(str(device.get("kind","strong"))).art) if lamp else load(station.build_spec.get("preview_art",station.build_spec.art)); icon.custom_minimum_size=Vector2(26,28); icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; row.add_child(icon)
		var status: String="供电中" if device.get("powered",false) else "缺电暂停"
		if lamp:status+=" · +%d光 · %dW" % [int(device.get("light_bonus",2)),int(device.get("watts",100))]
		if lamp and power.lamp_busy(id):status="更换中"
		if not device.enabled: status="已关闭"
		if not lamp:
			status="容量 %.0f Wh" % device.capacity if device.type=="battery" else "已关闭" if not device.enabled else "发电 %.0fW" % device.watts if power.sunny and home.environment_at(station.position,station.floor,ui.arena.world_time).light_level>=2 else "等待日照 · %.0fW" % device.watts
			if device.type=="generator": status=("发电中" if device.enabled and device.fuel_left>0.000001 else "缺燃料" if device.enabled else "已关闭")+" · %.0fW · 余%s" % [device.watts,duration(device.fuel_left/device.heat_per_hour*3600)]
			if device.type=="wind":status="已关闭" if not device.enabled else "有风发电 · 500W" if ui.arena.weather.at(ui.arena.world_time).wind else "无风停转"
			if device.type=="work": status=("待机%dW · 作业100Wh/批" % device.get("standby_watts",0)) if device.enabled else "已关闭 · 制作暂停"
			if device.type=="continuous": status=("供电中" if device.powered else "缺电" if device.enabled else "已关闭")+" · %.0fW" % device.watts
		if station.get("maintenance",false):status="维护暂停"
		var title:=Label.new(); title.custom_minimum_size=Vector2(210,32); title.add_theme_font_size_override("font_size",9); title.text=(station.name+" · "+power.lamp_spec(str(device.get("kind","strong"))).name if lamp else station.name+(" · 电热垫" if device.get("thermal",false) else ""))+"\n"+["地下室","一楼","二楼"][station.floor+1]+" · "+status; row.add_child(title)
		if lamp or device.type in ["solar","wind","generator","work","continuous"]:
			var toggle:=Button.new(); toggle.name="Toggle"; toggle.text="关闭" if device.enabled else "开启"; toggle.custom_minimum_size=Vector2(48,26); toggle.disabled=station.get("maintenance",false) or (lamp and power.lamp_busy(id)) or (device.get("thermal",false) and ui.arena.thermal.removing(device.station,"pad"));toggle.pressed.connect(power.toggle.bind(id)); row.add_child(toggle)
		if lamp or device.get("type","") in ["work","continuous"]:
			var priority:=OptionButton.new(); priority.name="Priority"; priority.custom_minimum_size=Vector2(74,26)
			for title_text in ["低优先","中优先","高优先"]: priority.add_item(title_text)
			priority.disabled=station.get("maintenance",false);priority.select(int(device.priority)-1); priority.item_selected.connect(func(index): power.priority(id,index+1)); row.add_child(priority)
		if device.get("type","")=="generator":
			var fuel_row:=HBoxContainer.new(); fuel_row.add_theme_constant_override("separation",8); column.add_child(fuel_row)
			var note:=Label.new(); note.custom_minimum_size.x=160; note.add_theme_font_size_override("font_size",8); note.text="消耗%.0f热值/游戏小时" % device.heat_per_hour; fuel_row.add_child(note)
			var fuel_ids: Array=power.FUEL_HEAT.keys();var fuel: String=power.selected_fuels.get(id,"charcoal")
			var selector:=OptionButton.new();selector.custom_minimum_size=Vector2(90,22);selector.add_theme_font_size_override("font_size",9)
			for fuel_id in fuel_ids:selector.add_item(ui.arena.Items.info(fuel_id).name)
			selector.select(fuel_ids.find(fuel));selector.item_selected.connect(func(index):power.selected_fuels[id]=fuel_ids[index];ui.rebuild());fuel_row.add_child(selector)
			var add:=Button.new(); add.name="LoadFuel_"+id; add.text="装入"; add.custom_minimum_size=Vector2(50,22); add.disabled=device.fuel_left>0.000001 or not home.accessible(id) or station.get("maintenance",false); add.pressed.connect(power.load_fuel.bind(id,fuel)); fuel_row.add_child(add)
			var remove:=Button.new(); remove.name="UnloadFuel_"+id; remove.text="取出"; remove.custom_minimum_size=Vector2(48,22); remove.disabled=not is_equal_approx(device.fuel_left,float(power.FUEL_HEAT.get(device.fuel_id,-1))) or not home.accessible(id) or station.get("maintenance",false); remove.tooltip_text="仅完整未耗的一份可取出；靠近该设备操作"; remove.pressed.connect(power.unload_fuel.bind(id)); fuel_row.add_child(remove)
	var footer: Label=ui.label("全家园共享电网 · 余电储存，储满弃电\n发电机启用后持续耗燃料，闲置时可关闭",Vector2(14,218)); footer.add_theme_font_size_override("font_size",8)
	if ui.arena.maintenance!=null:
		var reserve:=0.0
		for job in ui.arena.maintenance.jobs.values():reserve+=float(job.reserve)
		if reserve>0:footer.text="维护暂存 %.0fWh · 完成/取消后归还\n全家园共享电网 · 余电储存，储满弃电" % reserve

static func duration(seconds: float) -> String:
	var minutes:=maxi(0,int(floorf(seconds/60.0+0.000001)))
	return "%d小时%02d分" % [minutes/60,minutes%60] if minutes>=60 else "%d分" % minutes
