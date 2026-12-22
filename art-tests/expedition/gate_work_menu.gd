extends RefCounted
const Style=preload("res://expedition/construction_menu.gd")
static func render(ui):
	var work=ui.arena.gate_work;var gate: Dictionary=work.gate();var spec: Dictionary=work.next_spec()
	ui.panel.position=Vector2(24,18);ui.panel.size=Vector2(432,234);ui.panel.add_theme_stylebox_override("panel",Style.style("18271f",5))
	Style.words(ui,"院门建设",Vector2(14,10),0,12)
	ui.button("返回[Esc]",Rect2(330,7,88,23),ui.back).add_theme_font_size_override("font_size",9)
	Style.words(ui,"%s · 耐久 %.0f / %.0f" % [gate.get("name","院门"),gate.health,gate.max_health],Vector2(14,40),0,10)
	ui.button("外出与开关院门",Rect2(14,191,168,26),func():ui.page="departure";ui.rebuild()).add_theme_font_size_override("font_size",9)
	if not work.job.is_empty():
		Style.words(ui,("重建" if work.job.rebuild else "升级")+" · "+work.job.spec.name,Vector2(14,74),0,11)
		Style.words(ui,"施工 %d%% · 近旁静止长按E，松手暂停\n材料已投入；袭击期间暂停施工" % roundi(work.job.progress*100),Vector2(14,105),0,9,"a3afa0")
		ui.button("关闭后继续施工",Rect2(14,153,168,26),ui.back).add_theme_font_size_override("font_size",9)
		ui.button("取消并退回原来源",Rect2(224,153,194,26),work.cancel).add_theme_font_size_override("font_size",9)
		return
	if spec.is_empty():Style.words(ui,"装甲门已达最高档",Vector2(14,82),0,11,"b4c98e");return
	Style.words(ui,("重建为" if gate.health<=0 else "升级为")+spec.name,Vector2(14,74),0,11)
	Style.words(ui,"%d游戏分钟 · 精力%d · 完成后耐久回满" % [spec.minutes,spec.energy],Vector2(14,97),0,9,"a3afa0")
	var x:=14
	for id in spec.inputs:
		Style.picture(ui,ui.icon(id),Rect2(x,124,22,22),id)
		Style.words(ui,ui.Items.info(id).name+" ×"+str(int(spec.inputs[id])),Vector2(x+28,128),0,9)
		x+=135
	var reason: String=work.issue()
	var begin: Button=ui.button("开始重建" if gate.health<=0 else "开始升级",Rect2(224,191,194,26),work.begin)
	begin.add_theme_font_size_override("font_size",9);begin.disabled=reason!="";begin.tooltip_text=reason
	var note:=Style.words(ui,reason if reason!="" else "材料取自共享仓储与背包",Vector2(14,163),0,8,"d0b18e")
	note.size=Vector2(404,18);note.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;note.tooltip_text=note.text
