extends RefCounted
static func details(ui):
	var grid=ui.arena.bag if ui.selected_source=="bag" else ui.arena.current_grid()
	if grid==null or ui.selected<0 or ui.selected>=grid.entries.size():return
	var entry: Dictionary=grid.entries[ui.selected]
	if ui.selected_source=="bag":
		var index: int=ui.selected
		var action=ui.button("投掷" if entry.id=="lure" else "放置",Rect2(0,48,76,22),func():ui.arena.traps.begin(index),ui.details)
		action.disabled=ui.arena.fire_items.stage=="recovery" or ui.arena.attack_time>=0 or ui.arena.hit_stun>0
		ui.button("丢到脚边",Rect2(0,76,76,22),func():ui.arena.drops.discard(index,1),ui.details)
	else:ui.detail_note("取至背包后使用",Vector2(0,48)).size.y=40
	ui.detail_note(ui.Items.info(entry.id).description,Vector2(0,108)).size.y=80
static func render(ui):
	var system=ui.arena.traps;var uid: int=system.selected_mine
	ui.panel.position=Vector2(90,52);ui.panel.size=Vector2(300,166)
	ui.label("地雷",Vector2(14,12));ui.button("×",Rect2(260,8,24,24),ui.back)
	if not system.visible_mine(uid):ui.label("地雷已经失效或不在当前视野",Vector2(14,46));return
	var mine: Dictionary=system.mines[uid]
	ui.label("已布防" if float(mine.arming)<=0 else "正在布防",Vector2(14,45))
	ui.label("由丧尸触发，爆炸也会伤及自己。",Vector2(14,72))
	ui.button("回收地雷",Rect2(14,110,120,28),system.start_recovery.bind(uid))
