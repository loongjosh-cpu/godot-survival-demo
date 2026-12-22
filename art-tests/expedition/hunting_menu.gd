extends RefCounted
static func render(ui) -> void:
	var hunting=ui.arena.hunting;var id: String=hunting.selected
	ui.panel.position=Vector2(100,35);ui.panel.size=Vector2(280,193)
	ui.label("大型捕兽夹" if hunting.is_large(id) else "诱捕陷阱",Vector2(16,12)).add_theme_font_size_override("font_size",12)
	ui.button("关闭",Rect2(210,8,56,24),ui.back)
	ui.label("每日0点尝试捕获\n无诱饵 · 有猎物时停止捕获",Vector2(16,48)).add_theme_font_size_override("font_size",10)
	var payload: Array=hunting.records(id)
	if payload.is_empty():ui.label("等待下一次0点判定",Vector2(16,102)).add_theme_font_size_override("font_size",10)
	else:
		var words: Array[String]=[]
		for item in payload:words.append(ui.Items.info(item.id).name+"×"+str(item.quantity)+(" · 已变质" if item.id=="spoiled_food" else " · 剩余%.1f日" % [maxf(0,float(item.get("expires_at",ui.arena.world_time))-ui.arena.world_time)/86400.0]))
		var contents=ui.label("、".join(words),Vector2(16,96));contents.add_theme_font_size_override("font_size",10)
		contents.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;contents.size=Vector2(248,44)
	var collect=ui.button("收取 · 基础精力1",Rect2(16,147,248,27),func():hunting.collect(id));collect.disabled=payload.is_empty()
