extends RefCounted
static func temperature_allowed(spec: Dictionary,value: float) -> bool:
	return value>=float(spec.temperature_min)-.000001 and value<=float(spec.temperature_max)+.000001
var crop: Dictionary = {}
var growth := 0.0 # effective GAME hours, never calendar days
var water_until := 0.0
var fertilized := false
var harvest_round := 0
func sow(spec: Dictionary) -> void:
	crop=spec.duplicate(true); growth=0; fertilized=false; water_until=0;harvest_round=0
func target() -> float:
	if harvest_round>0 and crop.has("regrow_hours"):return float(crop.regrow_hours)
	return float(crop.get("days",0))*(24 if crop.get("dark_only",false) else 12)
func yield_count() -> int:return int(crop.get("regrow_yield",crop.get("yield_count",0))) if harvest_round>0 else int(crop.get("yield_count",0))
func harvested() -> void:
	if not crop.has("regrow_hours"):clear();return
	harvest_round+=1;growth=0;fertilized=false
func mature() -> bool: return not crop.is_empty() and growth>=target()-0.000001
func advance(start: float, finish: float, environment: Callable) -> void:
	if crop.is_empty() or mature(): return
	var cursor:=start
	while cursor<finish-0.000001:
		if cursor>=water_until: break
		var day:=floorf(cursor/86400)*86400
		var hour:=fmod(cursor,86400)/3600
		var boundary:=day+(6*3600 if hour<6 else 18*3600 if hour<18 else 30*3600)
		boundary=minf(boundary,(floorf(cursor/21600)+1)*21600)
		var end:=minf(finish,minf(boundary,water_until))
		var climate: Dictionary=environment.call(cursor)
		var lit: bool=climate.light_level==0 if crop.get("dark_only",false) else climate.light_level>=int(crop.light)
		if lit and temperature_allowed(crop,float(climate.temperature)):
			growth=minf(target(),growth+(end-cursor)/3600*(1.3 if fertilized else 1.0)*float(climate.get("growth_multiplier",1.0)))
		cursor=end
func clear() -> void:
	crop.clear(); growth=0; water_until=0; fertilized=false;harvest_round=0
