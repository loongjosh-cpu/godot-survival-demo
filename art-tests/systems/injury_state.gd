extends RefCounted
# Game-calendar deadlines only; no real-time Timer or hidden wall-clock countdowns.
const BITE_CHANCES=[0.03,0.08,0.15,0.25,0.40,0.65,1.0]
const NAMES={"scratch":"擦伤","tear":"撕裂伤","bite":"咬伤","fracture":"骨折","wound_infection":"伤口感染","zombie_infection":"丧尸感染","gastro":"肠胃病","food_poisoning":"食物中毒","parasites":"寄生虫","cold":"感冒"}
const ORDINARY={"gastro":{"chance":0.20,"hours":24},"food_poisoning":{"chance":0.25,"hours":48},"parasites":{"chance":0.15,"hours":48}}
const DISEASE_TEXT={"cold":"感冒：体力上限-20%，每游戏小时精神-1；2游戏日自然痊愈\n草药汤剂立愈，普通药品无效","wound_infection":"伤口感染：每游戏小时-1生命，体力恢复-30%\n抗生素可治愈；3游戏日自然痊愈","zombie_infection":"丧尸感染：到期死亡，血清唯一治愈；重复感染不延后期限","gastro":"肠胃病：饮水消耗×1.5；前12游戏小时每小时-1生命\n药品可治愈；1游戏日自然痊愈","food_poisoning":"食物中毒：饱腹消耗×1.5；前24游戏小时每小时-1生命\n药品可治愈；2游戏日自然痊愈","parasites":"寄生虫：饱腹消耗×2，每游戏小时精神-1\n药品或生食大蒜可治愈；2游戏日自然痊愈"}
func infect(id: String,now: float,check_roll:=true) -> bool:
	if not ORDINARY.has(id):return false
	if check_roll and random_roll()>=ORDINARY[id].chance:return false
	diseases[id]=maxf(float(diseases.get(id,0)),now+float(ORDINARY[id].hours)*3600)
	return true
func sync_modifiers(survival,now: float) -> void:
	for id in ORDINARY:
		var key: String="illness_"+id
		if not diseases.has(id) or diseases[id]<=now:survival.modifiers.erase(key);continue
		survival.modifiers[key]={"water_cost":1.5} if id=="gastro" else {"hunger_cost":1.5 if id=="food_poisoning" else 2.0}
func sanity_rate(now: float) -> float:
	return (1.0 if diseases.has("parasites") and diseases.parasites>now else 0.0)+(1.0 if diseases.has("cold") and diseases.cold>now else 0.0)
func catch_cold(now: float,check_roll:=true) -> bool:
	if float(diseases.get("cold",0))>now:return false
	# Exposure scheduling calls this only at a completed dangerous two-hour interval.
	if check_roll and random_roll()>=0.15:return false
	diseases.cold=maxf(float(diseases.get("cold",0)),now+48*3600)
	return true
var cold_exposure:=0.0
var cold_safe:=0.0
var bleeds: Dictionary={}
var risks: Array=[]
const SPECIAL_ITEMS=["painkiller","strong_painkiller","stimulant"]
const MEDICAL_ITEMS=["herbal_decoction","bandage","medicine","antibiotics","serum","splint","painkiller","strong_painkiller","stimulant"]
var pain_until:=0.0
var pain_strength:=0
var stimulant_until:=0.0
var fatigue_until:=0.0
var fracture_until:=0.0
var diseases: Dictionary={}
var bite_count:=0
var last_bite:=-1.0
var rng:=RandomNumberGenerator.new()
var roll: Callable
func random_roll() -> float:return float(roll.call()) if roll.is_valid() else rng.randf()
func _init():rng.randomize()
func hit(kind: String,now: float) -> String:
	var value: float=clampf(random_roll(),0.0,0.999999)*100.0
	var thresholds: Array={"normal":[84,93,97,100],"swift":[86,95,98,100],"brute":[72,82,90,92]}.get(kind,[84,93,97,100])
	var wound: String="" if value<thresholds[0] else "scratch" if value<thresholds[1] else "tear" if value<thresholds[2] else "bite" if value<thresholds[3] else "fracture"
	if wound!="":add_wound(wound,now)
	return wound
func add_wound(kind: String,now: float):
	if last_bite>=0 and now-last_bite>=86400:bite_count=0
	if kind=="fracture":fracture_until=maxf(fracture_until,now+48*3600);return
	var chance:=0.5
	if kind=="bite":
		bite_count+=1;last_bite=now;chance=BITE_CHANCES[mini(bite_count-1,6)]
	if kind in ["tear","bite"]:bleeds[kind]=now+(4 if kind=="tear" else 6)*3600
	risks.append({"kind":kind,"at":now+6*3600,"chance":chance})
func bleeding(now: float) -> float:
	return 8.0 if float(bleeds.get("bite",0))>now else 4.0 if float(bleeds.get("tear",0))>now else 0.0
func damage_rate(now: float) -> float:
	var rate:=bleeding(now)+(1.0 if diseases.has("wound_infection") and diseases.wound_infection>now else 0.0)
	for id in ["gastro","food_poisoning"]:
		if diseases.has(id) and now<float(diseases[id])-(12 if id=="gastro" else 24)*3600:rate+=1
	return rate
func movement_scale(now: float) -> float:return 0.6 if fracture_until>now and pain_until<=now else 1.0
func stamina_scale(now: float) -> float:
	return (1.5 if stimulant_until>now else 1.0)*(0.8 if diseases.has("cold") and diseases.cold>now else 1.0)
func regen_scale(now: float) -> float:
	return (0.7 if diseases.has("wound_infection") and diseases.wound_infection>now else 1.0)*(0.8 if stimulant_until<=now and fatigue_until>now else 1.0)
func next_boundary(now: float,limit: float) -> float:
	var next:=limit
	var deadlines: Array=bleeds.values();
	for id in ["gastro","food_poisoning"]:
		if diseases.has(id):deadlines.append(float(diseases[id])-(12 if id=="gastro" else 24)*3600)
	deadlines.append_array(diseases.values());deadlines.append(fracture_until)
	deadlines.append_array([pain_until,stimulant_until,fatigue_until])
	if last_bite>=0 and bite_count>0:deadlines.append(last_bite+86400)
	for risk in risks:deadlines.append(risk.at)
	for deadline in deadlines:
		if float(deadline)>now+0.000001:next=minf(next,float(deadline))
	return next
func resolve(now: float) -> Dictionary:
	var result: Dictionary={"checked":false,"lethal":false,"new_diseases":[]}
	for i in range(risks.size()-1,-1,-1):
		var risk: Dictionary=risks[i]
		if risk.at>now+0.000001:continue
		result.checked=true
		if risk.chance>=1.0 or random_roll()<risk.chance:
			var id: String="zombie_infection" if risk.kind=="bite" else "wound_infection"
			var deadline: float=risk.at+(48 if id=="zombie_infection" else 72)*3600
			if diseases.has(id):deadline=minf(deadline,float(diseases[id])) if id=="zombie_infection" else maxf(deadline,float(diseases[id]))
			diseases[id]=deadline;result.new_diseases.append(id)
		risks.remove_at(i)
	for kind in bleeds.keys():
		if bleeds[kind]<=now+0.000001:bleeds.erase(kind)
	if fracture_until<=now+0.000001:fracture_until=0
	if pain_until<=now+0.000001:pain_until=0;pain_strength=0
	for id in diseases.keys():
		if diseases[id]>now+0.000001:continue
		if id=="zombie_infection":result.lethal=true
		else:diseases.erase(id)
	if last_bite>=0 and now-last_bite>=86400-0.000001:bite_count=0
	return result
func preview(id: String,health: float,now: float) -> Dictionary:
	if id in SPECIAL_ITEMS:
		var issue: String=""
		if id=="stimulant":
			issue="兴奋药效期间不能重复使用" if stimulant_until>now else "兴奋后的疲劳期间不能再次使用" if fatigue_until>now else ""
		else:
			var strength: int=2 if id=="strong_painkiller" else 1
			issue="没有需要止痛的骨折" if fracture_until<=now else "已有同档或更强止痛效果，不能重复续时" if pain_until>now and pain_strength>=strength else ""
		var note: String="体力上限+50%，108游戏分钟；不恢复当前体力；之后体力恢复-20%，3游戏小时" if id=="stimulant" else "解除骨折减速%d游戏分钟；不止血、不治感染；到期恢复未愈骨折的原减速" % (120 if id=="strong_painkiller" else 60)
		return {"effective":issue=="","heal":0.0,"text":note if issue=="" else issue}
	var actions: Array[String]=[];var heal: float=minf(100-health,25 if id=="bandage" else 50 if id=="medicine" else 0)
	if heal>0:actions.append("恢复%.0f生命" % heal)
	if id=="bandage" and bleeding(now)>0:actions.append("停止全部出血；感染风险仍在")
	if id=="medicine" and (not risks.is_empty() or bite_count>0):actions.append("清除全部待判定风险并重置咬伤计数；不治已发感染")
	if id=="medicine":
		var cured: Array[String]=[]
		for disease in ORDINARY:
			if diseases.has(disease):cured.append(NAMES[disease])
		if not cured.is_empty():actions.append("治愈"+"、".join(cured))
	if id=="antibiotics" and diseases.has("wound_infection"):actions.append("治愈伤口感染")
	if id=="herbal_decoction" and diseases.has("cold") and diseases.cold>now:actions.append("治愈感冒；不恢复生命，不治疗其它疾病")
	if id=="splint" and fracture_until>now:actions.append("固定骨折，解除减速")
	if id=="serum":
		var pending:=false
		for risk in risks:
			if risk.kind=="bite":pending=true
		if diseases.has("zombie_infection") or pending or bite_count>0:actions.append("治愈丧尸感染，清除咬伤待判定风险并重置计数")
	return {"effective":not actions.is_empty(),"heal":maxf(0,heal),"text":"；".join(actions) if not actions.is_empty() else "当前无需使用"}
func treat(id: String,health: float,now: float) -> Dictionary:
	var result:=preview(id,health,now)
	if not result.effective:return result
	match id:
		"painkiller","strong_painkiller":
			pain_strength=2 if id=="strong_painkiller" else 1
			pain_until=now+(7200 if pain_strength==2 else 3600)
		"stimulant":
			stimulant_until=now+6480
			fatigue_until=stimulant_until+10800
		"bandage":bleeds.clear()
		"medicine":
			risks.clear();bite_count=0;last_bite=-1
			for disease in ORDINARY:diseases.erase(disease)
		"antibiotics":diseases.erase("wound_infection")
		"herbal_decoction":
			diseases.erase("cold");cold_exposure=0;cold_safe=0
		"splint":fracture_until=0
		"serum":
			diseases.erase("zombie_infection");bite_count=0;last_bite=-1
			for i in range(risks.size()-1,-1,-1):
				if risks[i].kind=="bite":risks.remove_at(i)
	return result
func statuses(now: float) -> Array:
	var out: Array=[]
	for kind in ["scratch","tear","bite"]:
		var pending:=INF
		for risk in risks:
			if risk.kind==kind:pending=minf(pending,float(risk.at))
		var end: float=float(bleeds.get(kind,0))
		if not is_finite(pending) and end<=now:continue
		var note: String=NAMES[kind]+"\n"
		note+="汇总出血%.0f生命/游戏小时；约%d游戏分钟自然止血\n" % [bleeding(now),ceili((end-now)/60)] if end>now else "当前已止血\n"
		if is_finite(pending):note+="约%d游戏分钟后判定感染；药品可清创\n" % ceili((pending-now)/60)
		if kind=="bite":note+="咬伤风险："+("低" if bite_count<=2 else "中" if bite_count<=5 else "高")+"；止血不清风险"
		out.append({"id":kind,"name":NAMES[kind],"until":pending if is_finite(pending) else end,"text":note})
	if fracture_until>now:out.append({"id":"fracture","name":"骨折","until":fracture_until,"text":("骨折：止痛生效，当前不产生骨折移速惩罚" if pain_until>now else "骨折：移速-40%")+"\n夹板可固定；48游戏小时自然恢复"})
	if pain_until>now:out.append({"id":"pain_relief","icon_id":"strong_painkiller" if pain_strength==2 else "painkiller","name":"强效止痛" if pain_strength==2 else "止痛","until":pain_until,"text":"暂时解除骨折移速惩罚；不止血、不治感染\n到期仅恢复尚未治愈的原减速，不额外恶化"})
	if stimulant_until>now:out.append({"id":"stimulant","icon_id":"stimulant","name":"兴奋","until":stimulant_until,"text":"体力上限+50%，不直接恢复当前体力\n结束后体力恢复-20%，3游戏小时；期间不可重复使用"})
	elif fatigue_until>now:out.append({"id":"stimulant_fatigue","icon_id":"stimulant","name":"兴奋后疲劳","until":fatigue_until,"text":"体力恢复速度-20%；与其它负面来源连乘\n疲劳结束前不可再次使用兴奋剂"})
	for id in diseases:
		var text: String=DISEASE_TEXT.get(id,NAMES.get(id,id))
		if id in ["gastro","food_poisoning"]:
			var left: float=float(diseases[id])-(12 if id=="gastro" else 24)*3600-now
			text+="\n疾病扣血还剩%d游戏分钟" % ceili(left/60) if left>0 else "\n当前已停止该病扣血，消耗惩罚仍在"
		out.append({"id":id,"name":NAMES[id],"until":diseases[id],"text":text})
	return out
func snapshot() -> Dictionary:return {"bleeds":bleeds.duplicate(true),"risks":risks.duplicate(true),"fracture_until":fracture_until,"diseases":diseases.duplicate(true),"bite_count":bite_count,"last_bite":last_bite,"pain_until":pain_until,"pain_strength":pain_strength,"stimulant_until":stimulant_until,"fatigue_until":fatigue_until}

func exposure_boundary(now: float,limit: float,danger: bool,sleeping: bool) -> float:
	if float(diseases.get("cold",0))>now:
		return minf(limit,now+(float(diseases.cold)-now)/2.0) if sleeping else limit
	return minf(limit,now+maxf(0.00001,7200-cold_exposure)) if danger else (minf(limit,now+maxf(0.00001,1800-cold_safe)) if cold_exposure>0 else limit)
func advance_cold(start: float,finish: float,danger: bool,sleeping: bool) -> void:
	var duration: float=finish-start
	if float(diseases.get("cold",0))>start:
		if sleeping:diseases.cold=float(diseases.cold)-duration
		if float(diseases.cold)<=finish+0.000001:
			diseases.erase("cold");cold_exposure=0;cold_safe=0
		return
	if danger:
		cold_safe=0;cold_exposure+=duration
		while cold_exposure>=7200-0.000001:
			cold_exposure=maxf(0,cold_exposure-7200)
			if catch_cold(finish):cold_exposure=0;break
	else:
		cold_safe+=duration
		if cold_safe>=1800-0.000001:cold_exposure=0;cold_safe=0
