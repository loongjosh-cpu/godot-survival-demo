extends RefCounted
const Design=preload("res://expedition/construction_menu.gd")
static func text(ui,value: String,at: Vector2,size:=9,color:="e5e3cf") -> Label:
	return Design.words(ui,value,at,0,size,color)
static func row(parent,title: String,detail: String,color: String):
	var box:=VBoxContainer.new();box.add_theme_constant_override("separation",2);parent.add_child(box)
	var name_label:=Label.new();name_label.text=title;name_label.add_theme_font_size_override("font_size",10);name_label.add_theme_color_override("font_color",Color(color));box.add_child(name_label)
	var info:=Label.new();info.text=detail;info.add_theme_font_size_override("font_size",8);info.add_theme_color_override("font_color",Color("a3afa0"));box.add_child(info)
static func render(ui):
	var report: Dictionary=ui.arena.home_durability.last_report
	ui.panel.position=Vector2(12,10);ui.panel.size=Vector2(456,250);ui.panel.add_theme_stylebox_override("panel",Design.style("18271f",5))
	if report.is_empty():text(ui,"暂无家园防御记录",Vector2(14,14));ui.button("返回",Rect2(356,8,86,23),ui.back);return
	var before: Dictionary=report.before;var after: Dictionary=report.after
	var outcome: String={"cleared":"来袭全灭","held":"守住家园 · 残敌撤退","defeated":"家园防御失败"}[report.result.outcome]
	text(ui,"第%d次家园防御 · %s" % [report.get("raid_number",1),outcome],Vector2(14,10),12)
	ui.button("返回[Esc]",Rect2(354,7,88,23),ui.back).add_theme_font_size_override("font_size",9)
	text(ui,"持续 %d分%02d秒 · 撤离残敌 %d" % [int(report.elapsed)/60,int(report.elapsed)%60,report.survivors],Vector2(14,36),9,"a3afa0")
	text(ui,"实际损失",Vector2(14,61),10)
	var scroll:=ScrollContainer.new();scroll.name="RaidFacilityLosses";scroll.position=Vector2(14,82);scroll.size=Vector2(222,139);scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;ui.panel.add_child(scroll)
	var column:=VBoxContainer.new();column.size_flags_horizontal=Control.SIZE_EXPAND_FILL;column.add_theme_constant_override("separation",9);scroll.add_child(column)
	var count:=0
	for id in after.facilities:
		var item: Dictionary=after.facilities[id];var old: Dictionary=before.facilities.get(id,item)
		var lost: float=maxf(0,float(old.health)-float(item.health))
		if lost<=0:continue
		count+=1
		row(column,item.name+(" · 已摧毁" if item.health<=0 else " · 受损"),"耐久 %.0f → %.0f / %.0f（−%.0f）" % [old.health,item.health,item.maximum,lost],"d99a80" if item.health<=0 else "cdb782")
	if count==0:row(column,"本场设施无新增损伤","原有破损不计为本场损失","b4c98e")
	text(ui,"电网收支",Vector2(252,61),10)
	text(ui,"全家园耗电  %.2f Wh\n同期发电      %.2f Wh\n储电 %.1f → %.1f Wh\n发电燃料      %.2f 热值" % [maxf(0,after.consumed-before.consumed),maxf(0,after.produced-before.produced),before.charge,after.charge,maxf(0,after.fuel_heat-before.fuel_heat)],Vector2(252,83),9)
	text(ui,"角色情况",Vector2(252,157),10)
	text(ui,"生命 %.0f → %.0f\n精神 %.0f → %.0f" % [before.health,after.health,before.sanity,after.sanity],Vector2(252,178),9)
	var names: Array[String]=[]
	for state in after.medical:
		if not names.has(state.name):names.append(state.name)
	var health_note:=text(ui,"伤病："+("无" if names.is_empty() else "、".join(names)),Vector2(252,213),8,"d0b18e")
	health_note.size=Vector2(184,14);health_note.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;health_note.tooltip_text=health_note.text;health_note.mouse_filter=Control.MOUSE_FILTER_STOP
	text(ui,"战斗期间净变化 · 无击杀奖励 · 本页不重复扣除损失",Vector2(14,232),8,"a3afa0")
