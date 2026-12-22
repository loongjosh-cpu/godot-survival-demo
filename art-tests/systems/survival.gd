extends RefCounted
# All durations in this model are GAME seconds. Scene code supplies the rate.
var energy := 100.0
var energy_base_max := 100.0
var hunger := 100.0
var water := 100.0
var sanity := 100.0
var food_left := 0.0 # Legacy snapshot key only; fullness is hunger > 80.
var calendar := 0.0
var buffs: Dictionary = {}
var hangovers: Dictionary = {}
var low_sanity_seconds := 0.0
var insomnia_since := -1.0
var sleep_reward_day := -1
var leisure_days: Dictionary = {}
var hunger_zero := 0.0
var water_zero := 0.0
var modifiers: Dictionary = {}
var food_day: int=-1
var daily_food: Dictionary={}
func food_sanity(id: String,base: float,time: float) -> float:
	var day:=floori(time/86400)
	if food_day!=day: food_day=day; daily_food.clear()
	if base<=0: return base
	var previous:=int(daily_food.get(id,0)); daily_food[id]=previous+1
	return base if previous==0 else base*0.5 if previous==1 else 0.0

func energy_max() -> float:
	return energy_cap(sanity)
func energy_cap(mental: float) -> float:
	return maxf(1.0,(energy_base_max-float(hangovers.get(str(floori(calendar/86400)),0))) * (0.8 if mental < 20 else 1.0))

func stamina_max() -> float:
	return 80.0 if sanity < 20 else 100.0

func product(key: String) -> float:
	var result := 1.0
	for effects in modifiers.values(): result *= float(effects.get(key, 1.0))
	return result

func speed_scale() -> float:
	return (0.7 if energy <= 0 else 1.0) * product("speed")

func stamina_regen_scale() -> float:
	return (0.4 if energy <= 0 else 1.0) * (1.1 if water > 80 else 1.0) * (1.25 if buff_active("warm") else 1.0) * (1.15 if buff_active("spicy") else 1.0) * product("stamina_regen")

func energy_cost_scale() -> float:
	return (0.8 if sanity > 80 else 1.0) * (0.7 if hunger > 80 else 1.0) * (0.8 if buff_active("coffee") else 1.0) * product("energy_cost")

func can_accelerate() -> bool:
	return hunger > 0 and water > 0

func time_to_zero(field := false) -> float:
	return minf(hunger / (((5.0 if field else 3.0) / 3600.0) * product("hunger_cost")), water / ((5.0 / 3600.0) * product("water_cost")))

func starvation_damage(start: float, duration: float, mild: float, severe: float) -> float:
	var first := minf(duration, maxf(0.0, 600.0-start))
	return (first*mild + (duration-first)*severe) / 60.0

func buff_active(id: String) -> bool:
	return float(buffs.get(id,0))>calendar
func apply_buff(id: String) -> void:
	buffs[id]=calendar+21600
func sanity_recovery_scale() -> float:
	return (1.2 if hunger>80 else 1.0)*(1.2 if buff_active("sweet") else 1.0)*product("sanity_recovery")
func recover_sanity(base: float) -> float:
	var actual: float=minf(100-sanity,base*sanity_recovery_scale())
	sanity=clampf(sanity+actual,0,100)
	resolve_time()
	return actual
func sanity_loss_rate() -> float:
	return 2.0 if insomnia_since>=0 else 0.0
func cure_insomnia() -> bool:
	if insomnia_since<0:return false
	insomnia_since=-1;low_sanity_seconds=0
	return true
func resolve_time() -> void:
	if insomnia_since>=0 and calendar-insomnia_since>=43200-0.000001 and sanity>=50:cure_insomnia()
	energy=minf(energy,energy_max())
func next_boundary(now: float,limit: float,field:=false) -> float:
	var end: float=minf(limit,(floori(now/86400)+1)*86400.0)
	for deadline in buffs.values():
		if float(deadline)>now+0.000001:end=minf(end,float(deadline))
	if insomnia_since>=0 and insomnia_since+43200>now+0.000001:end=minf(end,insomnia_since+43200)
	if hunger>80:
		var rate: float=(5.0 if field else 3.0)/3600*product("hunger_cost")
		end=minf(end,now+(hunger-80)/rate)
	return end
func advance(seconds: float, field := false, energy_per_hour := 0.0) -> float:
	if seconds <= 0:return 0
	resolve_time()
	var left: float=seconds
	var damage:=0.0
	while left>0.000001:
		var step: float=next_boundary(calendar,calendar+left,field)-calendar
		var mental_rate: float=sanity_loss_rate()
		if mental_rate>0:
			for threshold in [80.0,50.0,20.0,0.0]:
				if sanity>threshold:step=minf(step,(sanity-threshold)/mental_rate*3600)
		if step<=0.000001:break
		var hunger_rate: float=(5.0 if field else 3.0)/3600*product("hunger_cost")
		var water_rate: float=5.0/3600*product("water_cost")
		var cost: float=energy_cost_scale()
		if sanity<20:low_sanity_seconds+=step
		var h_dead:=maxf(0,step-hunger/hunger_rate)
		var w_dead:=maxf(0,step-water/water_rate)
		damage+=starvation_damage(hunger_zero,h_dead,1,3)+starvation_damage(water_zero,w_dead,2,5)
		hunger_zero+=h_dead;water_zero+=w_dead
		hunger=maxf(0,hunger-step*hunger_rate);water=maxf(0,water-step*water_rate)
		energy=maxf(0,energy-step/3600*energy_per_hour*cost)
		sanity=maxf(0,sanity-mental_rate*step/3600)
		var previous: float=calendar
		calendar+=step;left-=step
		if floori(previous/172800)!=floori((calendar+0.000001)/172800):
			if low_sanity_seconds>=108000-0.000001 and insomnia_since<0:insomnia_since=calendar
			low_sanity_seconds=0
		resolve_time()
	food_left=0
	return damage

func eat(amount: float) -> void:
	hunger = minf(100,hunger+amount)
	if hunger >= 20: hunger_zero = 0
	food_left = 0

func drink(amount := 40.0) -> void:
	water = minf(100,water+amount)
	if water >= 20: water_zero = 0

func rest_hour(amount := 20.0) -> void:
	energy = minf(energy_max(),energy+amount*(1.2 if sanity > 80 else 1.0)*product("energy_recovery")*(0.5 if insomnia_since>=0 else 1.0))

func snapshot() -> Dictionary:
	return {"calendar":calendar,"buffs":buffs.duplicate(true),"hangovers":hangovers.duplicate(true),"low_sanity_seconds":low_sanity_seconds,"insomnia_since":insomnia_since,"sleep_reward_day":sleep_reward_day,"leisure_days":leisure_days.duplicate(true),"energy":energy,"energy_max":energy_max(),"hunger":hunger,"water":water,"sanity":sanity,"food_left":food_left,"hunger_zero":hunger_zero,"water_zero":water_zero,"energy_base_max":energy_base_max,"modifiers":modifiers.duplicate(true),"food_day":food_day,"daily_food":daily_food.duplicate(true)}

func restore(data: Dictionary) -> void:
	calendar=float(data.get("calendar",0));buffs=data.get("buffs",{}).duplicate(true);hangovers=data.get("hangovers",{}).duplicate(true)
	low_sanity_seconds=float(data.get("low_sanity_seconds",0));insomnia_since=float(data.get("insomnia_since",-1))
	sleep_reward_day=int(data.get("sleep_reward_day",-1));leisure_days=data.get("leisure_days",{}).duplicate(true)
	energy_base_max = clampf(float(data.get("energy_base_max",100)),100,200)
	sanity = clampf(float(data.get("sanity",100)),0,100)
	energy = clampf(float(data.get("energy",100)),0,energy_max())
	hunger = clampf(float(data.get("hunger",100)),0,100); water = clampf(float(data.get("water",100)),0,100)
	food_left = maxf(0,float(data.get("food_left",0)))
	hunger_zero = maxf(0,float(data.get("hunger_zero",0))); water_zero = maxf(0,float(data.get("water_zero",0)))
	modifiers = data.get("modifiers",{}).duplicate(true)
	food_day=int(data.get("food_day",-1)); daily_food=data.get("daily_food",{}).duplicate(true) if data.get("daily_food",{}) is Dictionary else {}

func alcohol_preview(id: String,now: float) -> Dictionary:
	var day:=floori(now/86400)
	var count: int=int(daily_food.get(id,0)) if food_day==day else 0
	var base: float=(15.0 if id=="whiskey" else 8.0)*(1.0 if count==0 else 0.5 if count==1 else 0.0)
	var gain: float=minf(100-sanity,base*sanity_recovery_scale())
	return {"effective":gain>0,"gain":gain,"penalty":30 if id=="whiskey" else 20}
func drink_alcohol(id: String,now: float) -> bool:
	var preview:=alcohol_preview(id,now)
	if not preview.effective:return false
	recover_sanity(food_sanity(id,15.0 if id=="whiskey" else 8.0,now))
	var key:=str(floori(now/86400)+1)
	hangovers[key]=maxi(int(hangovers.get(key,0)),preview.penalty)
	return true
func statuses(now: float) -> Array:
	var out: Array=[]
	if hunger>80:out.append({"id":"fullness","icon_id":"can","name":"饱餐","until":INF,"text":"饱腹>80期间精力消耗×0.7、精神恢复×1.2；降到80结束"})
	for id in buffs:
		if buffs[id]<=now:continue
		var names: Dictionary={"warm":"暖胃","sweet":"甜头","coffee":"提神","spicy":"辣爽"}
		var notes: Dictionary={"warm":"体力恢复×1.25","sweet":"精神恢复×1.2","coffee":"精力消耗×0.8","spicy":"体力恢复×1.15"}
		out.append({"id":id,"icon_id":{ "warm":"mushroom_soup","sweet":"jam","coffee":"water","spicy":"tomato_stew"}[id],"name":names[id],"until":buffs[id],"text":notes[id]+"；同类刷新6游戏小时，不同来源连乘"})
	if insomnia_since>=0:out.append({"id":"insomnia","icon_id":"sleeping_pill","name":"失眠","until":INF,"text":"精神−2/游戏小时，精力恢复×0.5；满12游戏小时且精神≥50自然解除，安眠药立愈"})
	var penalty: int=int(hangovers.get(str(floori(now/86400)),0))
	if penalty>0:out.append({"id":"hangover","icon_id":"fermented_liquid","name":"宿醉","until":(floori(now/86400)+1)*86400.0,"text":"精力上限−%d；同日取最重，解除不恢复当前精力" % penalty})
	return out
