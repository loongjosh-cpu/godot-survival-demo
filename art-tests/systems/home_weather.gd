extends RefCounted
const STEP:=21600.0
const LABELS={"clear":"晴","cloudy":"阴","rain":"雨"}
var seed_value: int
var segments: Dictionary={}
var daily: Dictionary={-3:19.0}
var climate: Dictionary={}
var override_kind:=""
var override_wind:=false
func _init(value: int=0):seed_value=value if value!=0 else randi()
func segment(index: int) -> Dictionary:
	if not segments.has(index):
		var rng:=RandomNumberGenerator.new();rng.seed=seed_value+index*104729
		var roll:=rng.randf();segments[index]={"kind":"clear" if roll<.5 else "cloudy" if roll<.8 else "rain","wind":rng.randf()<.5,"index":index}
	return segments[index].duplicate(true)
func at(time: float) -> Dictionary:
	var result:=segment(floori(time/STEP))
	if override_kind!="":result.kind=override_kind;result.wind=override_wind
	return result
func force(kind: String="",wind: bool=false) -> void:
	if kind==override_kind and wind==override_wind:return
	override_kind=kind;override_wind=wind;climate.clear()
func boundary(now: float,limit: float) -> float:return minf(limit,(floorf(now/STEP)+1)*STEP)
func base(day: int) -> float:
	day=maxi(day,-3)
	if not daily.has(day):
		var last: int=daily.keys().max()
		for i in range(last+1,day+1):
			var rng:=RandomNumberGenerator.new();rng.seed=seed_value+i*7919+331
			daily[i]=clampf(float(daily[i-1])+rng.randf_range(-2,2),14,24)
	return daily[day]
func sample(time: float) -> Dictionary:
	var index:=maxi(-8,floori(time/STEP))
	if climate.has(index):return climate[index]
	var start: int=-8 if climate.is_empty() else int(climate.keys().max())+1
	for i in range(start,index+1):
		var previous: Dictionary=climate.get(i-1,{"outside":18.0,"room":18.0,"upstairs":18.0,"basement":14.0,"school":18.0})
		var kind: String=at(i*STEP).kind;var slot:=posmod(i,4)
		var target: float=base(floori(float(i)/4))+[-6,0,6,0][slot]+{"clear":0,"cloudy":-2,"rain":-4}[kind]
		var outside: float=move_toward(float(previous.outside),target,6)
		var sum24:=outside;var sum48:=outside
		for j in range(1,8):
			var old: float=float(climate.get(i-j,{"outside":18.0}).outside)
			sum48+=old
			if j<4:sum24+=old
		var mean24:=sum24/4;var mean48:=sum48/8
		var room: float=previous.room+clampf((mean24+1-float(previous.room))*.35,-2,2)
		var sun: bool=slot in [1,2] and kind=="clear"
		var upstairs: float=previous.upstairs+clampf((mean24+1+(1 if sun else 0)-float(previous.upstairs))*.35,-2,2)
		var basement: float=previous.basement+clampf((14+.2*(mean48-14)-float(previous.basement))*.25,-.5,.5)
		var school: float=previous.school+clampf((mean24-float(previous.school))*.5,-3,3)
		climate[i]={"outside":outside,"room":room,"upstairs":upstairs,"basement":basement,"school":school}
	return climate[index]
func temperature(time: float) -> float:return float(sample(time).outside)
func scene_temperature(time: float,floor_index: int,indoor: bool) -> float:
	if not indoor:return temperature(time)+(2 if floor_index==1 and at(time).kind=="clear" and fmod(time,86400)>=21600 and fmod(time,86400)<64800 else 0)
	return float(sample(time)["basement" if floor_index==-1 else "upstairs" if floor_index==1 else "room"])
func forecast(now: float) -> Array:
	var result: Array=[];var first:=floori(now/STEP);var last: int=(floori(now/86400)+8)*4
	for i in range(first,last):
		var entry:=at(i*STEP);entry.minimum=temperature(i*STEP);entry.maximum=entry.minimum;result.append(entry)
	return result
func cold_boundary(_now: float,limit: float) -> float:return limit # Temperature no longer affects character illness.
