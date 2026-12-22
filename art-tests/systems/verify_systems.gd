extends SceneTree
const Survival = preload("res://systems/survival.gd")
const Schedule = preload("res://systems/raid_schedule.gd")
const Work = preload("res://systems/work_order.gd")
const Bag = preload("res://expedition/bag.gd")
const Items = preload("res://expedition/items.gd")
var checks := 0
var actor

func _initialize() -> void: call_deferred("verify")
func check(value: bool, title: String) -> void:
	if not value: printerr("FAIL: "+title); quit(1); assert(value,title)
	checks += 1; print("PASS: "+title)
func near(a: float,b: float) -> bool: return absf(a-b)<0.0001
func clock(seconds: float,_field: bool,rate: float,_accelerated: bool) -> float:
	actor.advance(seconds,false,rate); return seconds

func verify() -> void:
	var a = Survival.new(); a.hunger = 0
	check(near(a.advance(600),10),"hunger first ten game minutes")
	check(near(a.advance(60),3),"hunger worsens after ten minutes")
	a.eat(5); a.food_left = 0
	check(near(a.hunger_zero,660),"small snack preserves accumulated starvation")
	a.eat(20); check(a.hunger_zero == 0,"adequate meal resets starvation")
	a = Survival.new(); a.water = 0
	check(near(a.advance(600),20) and near(a.advance(60),5),"thirst game time damage")
	a = Survival.new(); a.water = 0; a.hunger = 0
	check(near(a.advance(1125),100),"simultaneous starvation deaths at 18.75 game minutes")
	a = Survival.new(); a.water = 1
	check(near(a.time_to_zero(),720),"accelerated time exact thirst boundary")
	a.advance(720); check(not a.can_accelerate(),"zero thirst blocks accelerated tasks")
	a.drink(); check(a.can_accelerate(),"drink resumes accelerated tasks")
	a = Survival.new(); a.sanity = 50; a.eat(1)
	var b = Survival.new(); b.restore(a.snapshot())
	a.advance(10800,false,10)
	for i in range(180): b.advance(60,false,10)
	check(near(a.energy,b.energy) and near(a.energy,75.4),"food expiry split is independent of frame size")
	a.energy = 0; a.modifiers = {"fracture":{"speed":0.6},"infection":{"stamina_regen":0.7},"training":{"stamina_regen":0.8}}
	check(near(a.speed_scale(),0.42),"fatigue and fracture multiply")
	a.water = 50
	check(near(a.stamina_regen_scale(),0.224),"fatigue infection and training multiply")
	a.sanity = 10; check(a.energy_max()==80 and a.stamina_max()==80,"low sanity lowers capacity")
	check(Items.info("wood").size==Vector2i(1,1) and Items.info("electronics").tier==2,"accepted material dimensions and tier")
	var bag = Bag.new(); check(bag.add("wood",int(Items.info("wood").stack)*20+5)==5,"current material respects twenty-slot capacity")
	var model = Schedule.new()
	check(model.next_event()==3*86400+18*3600,"day four warning")
	check(model.cross_event()=="warning" and model.next_event()==5*86400+5*3600+45*60,"day six lockdown")
	check(model.cross_event()=="lockdown" and model.blocked_departure(),"lockdown blocks new departure")
	for i in range(7):
		model.index = i; model.start(); var entered := model.tick(0)
		for j in range(1,10): entered += model.tick(30)
		check(entered==Schedule.TOTALS[i] and model.entered==model.plan.size(),"all scheduled enemies arrive for raid %d" % (i+1))
	check(model.elapsed==270 and model.may_finish(0),"clear field ends battle only after all batches")
	model.start(); model.tick(0); check(not model.may_finish(0),"first batch clearance does not end raid")
	model.tick(360); check(model.may_finish(99) and model.tick(30)==0,"deadline ends without late spawn")
	model.index=0; model.finish(); check(model.next_event()==9*86400+18*3600,"second warning anchored to day ten")
	# Manufacturing transactions are verified against the canonical recipes in verify_material_loop.gd.
	print("SYSTEM CHECKS PASSED: ",checks); quit()
