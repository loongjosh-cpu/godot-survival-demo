extends RefCounted
# Calendar is seconds since day 1 00:00; first raid is day 6 18:00.
const FIRST := 5.0*86400.0+18.0*3600.0
const INTERVAL := 6.0*86400.0
const WARNING_LEAD := 2.0*86400.0
const LOCKDOWN_LEAD := 12.0*3600.0+15.0*60.0
const BATCH_INTERVAL := 30.0
const BATTLE_LIMIT := 360.0
const TOTALS := [4,10,18,28,40,54,70]
const BATCHES := [2,2,3,4,5,7,9]
const COMPOSITION := [[100,0,0],[80,20,0],[80,20,0],[70,25,5],[70,25,5],[70,25,5],[60,30,10]]
var index := 0
var stage := "peace"
var elapsed := 0.0
var entered := 0
var plan: Array[int] = []
var locked_walls:=0
func base_total() -> int:
	return TOTALS[index] if index<TOTALS.size() else (index+1)*(index+4)
func batch_count() -> int:return BATCHES[index] if index<BATCHES.size() else 9
func size_label() -> String:return "小" if index<3 else "中" if index<6 else "大"

func next_event() -> float:
	var start := FIRST+index*INTERVAL
	if stage == "peace": return start-WARNING_LEAD
	if stage == "warning": return start-LOCKDOWN_LEAD
	if stage == "lockdown": return start
	return INF

# Only query calendar boundaries; callers own stopping labor and advancing the world.
func calendar_slice(now: float,requested: float) -> Dictionary:
	var boundary:=next_event()
	var actual:=minf(maxf(0,requested),maxf(0,boundary-now))
	return {"seconds":actual,"event_due":boundary<=now+actual,"event_time":boundary}

func due(now: float) -> bool:
	return next_event()<=now

func configured() -> bool:
	return index>=0

func blocked_departure() -> bool:
	return stage in ["lockdown","battle"]

func cross_event() -> String:
	stage = {"peace":"warning","warning":"lockdown","lockdown":"battle"}.get(stage,stage)
	return stage

func make_plan(walls := 0) -> Array[int]:
	if not configured(): return []
	# Integer arithmetic implements ceil without binary float errors at whole totals.
	var total: int=maxi(1,(base_total()*(100-5*clampi(walls,0,4))+99)/100)
	var count := mini(batch_count(),maxi(1,total))
	var result: Array[int] = []
	for i in range(count): result.append(total/count+(1 if i < total%count else 0))
	return result

func start(walls := 0) -> bool:
	if not configured(): return false
	locked_walls=clampi(walls,0,4);stage = "battle"; elapsed = 0; entered = 0; plan = make_plan(locked_walls)
	return true

func tick(delta: float) -> int:
	if stage != "battle": return 0
	elapsed = minf(BATTLE_LIMIT,elapsed+maxf(0,delta))
	if elapsed>=BATTLE_LIMIT-0.0000001:elapsed=BATTLE_LIMIT
	var count := 0
	while entered < plan.size() and elapsed+0.0000001 >= entered*BATCH_INTERVAL and elapsed < BATTLE_LIMIT:
		count += plan[entered]; entered += 1
	return count

func may_finish(alive: int) -> bool:
	return stage == "battle" and (elapsed >= BATTLE_LIMIT or (entered == plan.size() and alive == 0))

func finish() -> void:
	index += 1; stage = "peace"; plan.clear(); elapsed = 0; entered = 0

func enemy_types(total: int) -> Array[String]:
	var result: Array[String]=[]
	if not configured() or total<0:return result
	var names: Array[String]=["normal","swift","brute"]
	var counts: Array[int]=[];var remainders: Array=[];var assigned:=0
	for i in range(3):
		var exact: float=total*float(COMPOSITION[mini(index,COMPOSITION.size()-1)][i])/100.0
		counts.append(floori(exact));assigned+=counts[i];remainders.append({"index":i,"fraction":exact-counts[i]})
	remainders.sort_custom(func(a,b):return a.fraction>b.fraction if not is_equal_approx(a.fraction,b.fraction) else a.index<b.index)
	for i in range(total-assigned):counts[int(remainders[i].index)]+=1
	for i in range(3):
		for j in range(counts[i]):result.append(names[i])
	return result


func mixed_enemy_types(total: int) -> Array[String]:
	var source:=enemy_types(total);var result: Array[String]=[]
	if source.is_empty():return result
	var names: Array[String]=["normal","swift","brute"]
	var weights: Array[int]=[];var remaining: Array[int]=[];var scores: Array[int]=[0,0,0]
	for name in names:weights.append(source.count(name));remaining.append(source.count(name))
	for step in range(total):
		var chosen:=-1
		for i in range(3):
			scores[i]+=weights[i]
			if remaining[i]>0 and (chosen<0 or scores[i]>scores[chosen]):chosen=i
		result.append(names[chosen]);remaining[chosen]-=1;scores[chosen]-=total
	return result
