extends "res://systems/work_order.gd"
var kitchen
func advance_unit(delta: float, survival, clock: Callable) -> float:
	if state=="working" and progress>=0.999999: finish_unit(); return 0
	var heat:=float(recipe.get("heat",3))
	if heat<=0: return super.advance_unit(delta,survival,clock)
	if kitchen.fuel_left<=0.000001: issue="燃料耗尽，添加燃料后继续"; return 0
	issue=""
	var allowed:=minf(delta,kitchen.fuel_left/heat*unit_seconds)
	var actual:=super.advance_unit(allowed,survival,clock)
	kitchen.fuel_left=maxf(0,kitchen.fuel_left-actual/(float(recipe.minutes)*60)*heat)
	return actual
