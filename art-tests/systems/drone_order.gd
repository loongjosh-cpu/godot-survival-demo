extends "res://systems/work_order.gd"
var kitchen
func advance_unit(delta: float,survival,clock: Callable) -> float:
	var power=kitchen.arena.power
	power.dispatch(kitchen.arena.world_time)
	if not power.powered(kitchen.station_id):issue="平台缺电或已关闭";return 0
	issue=""
	var metered=func(seconds,sleeping,rate,working):
		var summary: Dictionary=power.overview(kitchen.arena.world_time)
		var allowed: float=seconds
		if summary.net<0 and summary.estimate_seconds>=0:allowed=minf(allowed,summary.estimate_seconds)
		if summary.change_seconds>0:allowed=minf(allowed,summary.change_seconds)
		return clock.call(allowed,sleeping,rate,working)
	return super.advance_unit(delta,survival,metered)
