extends "res://systems/work_order.gd"
var kitchen
func advance_unit(delta: float,survival,clock: Callable) -> float:
	if state=="working" and progress>=0.999999: finish_unit(); return 0
	var fee:=float(recipe.get("electric_wh",100))
	if fee<=0: return super.advance_unit(delta,survival,clock)
	var watts:=fee/(float(recipe.minutes)/60.0)
	if not kitchen.arena.power.can_work(kitchen.station_id,watts): issue="缺电或设备已关闭，进度与原料保留"; return 0
	issue=""
	var metered:=func(seconds,sleeping,rate,working): return kitchen.arena.power.work_clock(seconds,sleeping,rate,working,kitchen.station_id,watts,clock)
	return super.advance_unit(delta,survival,metered)
