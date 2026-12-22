extends "res://systems/work_order.gd"
var started_at:=0.0
var deadline:=0.0
func start_at(now: float) -> void:
	started_at=now;deadline=now+float(recipe.minutes)*60
func advance(_delta: float,_survival,_clock: Callable) -> float:return 0.0
func advance_calendar(now: float) -> void:
	if state!="working":return
	progress=clampf((now-started_at)/(deadline-started_at),0,1)
	if now>=deadline-0.000001:finish_unit()
func next_boundary(now: float,limit: float) -> float:
	if state!="working":return limit
	if deadline>now+0.000001:limit=minf(limit,deadline)
	for entry in input_grid.entries:
		var expiry: float=float(entry.get("expires_at",-1))
		if int(entry.get("locked",0))>0 and expiry>now+0.000001:limit=minf(limit,expiry)
	return limit
