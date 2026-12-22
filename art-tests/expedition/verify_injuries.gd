extends "res://expedition/verify_advanced_batch.gd"
const Injury=preload("res://systems/injury_state.gd")
func clean_state():
	arena.medical=Injury.new();arena.survival=arena.Survival.new();arena.health=100;arena.medical_pause=false
func use(id: String):
	for i in range(arena.bag.entries.size()):
		if arena.bag.entries[i].id==id:arena.use_item(i);return
	assert(false,"missing medical supply "+id)
func verify():
	for sample in [["normal",0.83,""],["normal",0.84,"scratch"],["normal",0.93,"tear"],["normal",0.97,"bite"],["swift",0.85,""],["swift",0.86,"scratch"],["swift",0.95,"tear"],["swift",0.98,"bite"],["brute",0.71,""],["brute",0.72,"scratch"],["brute",0.82,"tear"],["brute",0.90,"bite"],["brute",0.92,"fracture"]]:
		var state=Injury.new();state.roll=func():return float(sample[1])
		check(state.hit(sample[0],0)==sample[2],"approved zombie hit bucket: "+str(sample))
	var state=Injury.new();state.add_wound("tear",0);state.add_wound("tear",60);state.add_wound("bite",120)
	check(state.bleeding(120)==8 and state.risks.size()==3,"highest bleed rate only, but each wound retains independent risk")
	check(state.bleeds.tear==14460,"new same-type wound refreshes natural stop deadline")
	state.treat("bandage",100,120);check(state.bleeding(120)==0 and state.risks.size()==3,"full-health bandage stops all bleeds without clearing risks")
	check(not state.preview("bandage",100,120).effective,"bandage with no healing or bleeding has no effect")
	state.treat("medicine",100,120);check(state.risks.is_empty() and state.bite_count==0,"full-health medicine clears all pending risks and count")
	state=Injury.new();state.roll=func():return 0.0
	for i in range(7):state.add_wound("bite",i)
	check(state.risks[-1].chance==1 and state.bite_count==7,"seventh consecutive bite stores guaranteed infection risk")
	state.resolve(21606);check(state.diseases.zombie_infection==194400,"multiple infections preserve earliest death deadline")
	state.add_wound("bite",21607);state.resolve(43207);check(state.diseases.zombie_infection==194400,"new infection cannot postpone death")
	state.treat("serum",100,43207);check(not state.diseases.has("zombie_infection") and state.bite_count==0,"serum cures fatal infection and resets bite count")
	state=Injury.new();state.add_wound("bite",0);state.resolve(86400);check(state.bite_count==0,"one day without a bite resets count")
	state=Injury.new();state.roll=func():return 0.0
	state.add_wound("scratch",0);state.resolve(21600)
	check(state.diseases.wound_infection==280800 and state.damage_rate(21600)==1 and state.regen_scale(21600)==0.7,"six-hour wound infection causes approved damage and recovery penalty")
	state.add_wound("scratch",21600);state.resolve(43200);check(state.diseases.size()==1 and state.diseases.wound_infection==302400,"repeated wound infection refreshes duration without stacking")
	state.treat("medicine",20,43200);check(state.diseases.has("wound_infection"),"medicine does not cure established wound infection")
	state.treat("antibiotics",100,43200);check(state.diseases.is_empty(),"antibiotics cure only established wound infection")
	state.add_wound("fracture",0);check(state.movement_scale(0)==0.6 and state.movement_scale(172800)==1,"fracture slows forty percent for forty-eight game hours")
	state.treat("splint",100,0);check(state.fracture_until==0,"splint fixes fracture immediately")
	state=Injury.new();state.roll=func():return 1.0
	check(state.hit("normal",0)=="bite","random upper endpoint cannot give ordinary zombies a fracture")
	state.risks.clear();state.bite_count=6;state.add_wound("bite",0);state.resolve(21600)
	check(state.diseases.has("zombie_infection"),"guaranteed seventh bite remains guaranteed at random endpoint one")
	arena=load("res://expedition/school.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);await process_frame
	clean_state();arena.bag.entries.clear();arena.bag.add("bandage",2);arena.medical.add_wound("tear",arena.world_time)
	use("bandage");check(arena.bag.count("bandage")==1 and arena.health==100 and arena.medical.risks.size()==1,"real full-health use consumes one bandage and retains risk")
	use("bandage");check(arena.bag.count("bandage")==1,"no-effect real use does not consume medicine")
	arena.bag.add("medicine",1);use("medicine");check(arena.bag.count("medicine")==0 and arena.medical.risks.is_empty(),"real full-health medicine cleans risk once")
	clean_state();arena.bag.add("antibiotics",1);arena.medical.diseases.wound_infection=arena.world_time+259200;use("antibiotics")
	check(arena.health==100 and not arena.medical.diseases.has("wound_infection") and arena.bag.count("antibiotics")==0,"full-health antibiotic use cures disease once without healing")
	arena.medical.add_wound("fracture",arena.world_time);arena.bag.add("splint",1);use("splint")
	check(arena.medical.fracture_until==0 and arena.bag.count("splint")==0,"real splint use fixes fracture and consumes one")
	arena.medical.add_wound("bite",arena.world_time);arena.medical.add_wound("scratch",arena.world_time);arena.medical.diseases.zombie_infection=arena.world_time+172800;arena.bag.add("serum",1);use("serum")
	check(not arena.medical.diseases.has("zombie_infection") and arena.medical.bite_count==0 and arena.medical.risks.size()==1 and arena.medical.risks[0].kind=="scratch","real serum clears bite risks but preserves unrelated scratch risk")
	check(arena.medical.bleeding(arena.world_time)==8 and arena.bag.count("serum")==0,"serum does not silently provide bandage effects")
	var supplies:=0
	for container in arena.containers:
		if container.name=="医务药柜" and container.loot.get("antibiotics",0)==1:supplies+=1
		if container.name=="实验材料柜" and container.loot.get("serum",0)==1:supplies+=1
	check(supplies==2,"existing clinic and laboratory containers provide test treatments")
	clean_state();arena.health=28;arena.medical.add_wound("bite",arena.world_time);var now: float=arena.world_time
	var elapsed: float=arena.advance_calendar(3*3600,false,0,true)
	check(is_equal_approx(elapsed,3600) and arena.health==20 and arena.medical_pause,"accelerated work stops exactly at health twenty")
	check(arena.advance_calendar(60,false,0,true)==0,"repeated held work cannot bypass medical interruption")
	arena.bag.add("bandage",1);use("bandage");check(arena.health==45 and not arena.medical_pause,"healing and bandage jointly allow resuming")
	clean_state();arena.medical.roll=func():return 1.0
	arena.medical.add_wound("scratch",arena.world_time);now=arena.world_time
	elapsed=arena.advance_calendar(8*3600,false,0,true)
	check(is_equal_approx(elapsed,21600) and arena.medical_pause and arena.medical.risks.is_empty(),"fast-forward stops at six-hour risk check even when no infection occurs")
	clean_state();arena.medical.add_wound("bite",arena.world_time);arena.medical.roll=func():return 1.0
	now=arena.world_time
	arena.advance_calendar(6*3600)
	check(arena.health==52 and arena.medical.bleeding(arena.world_time)==0,"six game hours bite bleeding loses forty-eight health and stops naturally")
	clean_state();arena.medical.add_wound("fracture",arena.world_time);arena.survival.energy=0
	check(is_equal_approx(arena.movement_scale(),arena.survival.speed_scale()*0.6),"fracture multiplies existing fatigue rather than replacing it")
	arena.medical.diseases.wound_infection=arena.world_time+7200
	check(is_equal_approx(arena.stamina_recovery_scale(),arena.survival.stamina_regen_scale()*0.7),"infection multiplies other stamina recovery penalties")
	clean_state();arena.set_phase("field");arena.medical.roll=func():return 0.99
	arena.extraction_elapsed=3;arena.searching=0
	arena.receive_zombie_hit(22,"brute")
	check(arena.health==78 and arena.medical.fracture_until>arena.world_time and arena.hit_stun>0,"real zombie hook damages, stuns and rolls its own type")
	check(arena.extraction_elapsed==0 and arena.searching==-1,"zombie injury preserves search and extraction interruption")
	arena.set_phase("home");clean_state();arena.bag.entries.clear();var panel=arena.ui.workbench
	var bandage_recipe: Dictionary={};var splint_recipe: Dictionary={}
	for r in panel.RECIPES:
		if r.id=="MED-001":bandage_recipe=r
		if r.id=="MED-004":splint_recipe=r
	check(not bandage_recipe.is_empty() and not splint_recipe.is_empty(),"manufacturing exposes bandage and splint recipes")
	near("workbench");arena.bag.add("clean_cloth",2);panel.select_recipe(bandage_recipe);check(panel.approve(),"bandage starts with real clean cloth");panel.order.advance(5,arena.survival,arena.advance_calendar)
	check(arena.bag.count("bandage")==1 and panel.order.state=="done","bandage is actually manufactured")
	panel.left.entries.clear();panel.order=panel.create_order();arena.bag.entries.clear();arena.bag.add("bandage",2);arena.bag.add("plank",1);panel.select_recipe(splint_recipe);check(panel.approve(),"candidate splint recipe starts");panel.order.advance(5,arena.survival,arena.advance_calendar)
	check(arena.bag.count("splint")==1,"splint crafted with existing inputs")
	clean_state();arena.medical.add_wound("tear",arena.world_time);arena.ui.toggle_character();now=arena.world_time;var bleed_until: float=arena.medical.bleeds.tear;await process_frame;await process_frame
	check(paused and arena.world_time==now and arena.medical.bleeds.tear==bleed_until,"inventory pause freezes injury calendar and timers");arena.ui.back()
	clean_state();arena.medical.roll=func():return 1.0
	arena.medical.add_wound("scratch",arena.world_time-21600+600);arena.bag.entries.clear();arena.bag.add("wood",3);panel.left.entries.clear();panel.order=panel.create_order();near("workbench");panel.select_recipe(panel.RECIPES[0]);check(panel.approve(),"real production order starts before risk deadline")
	panel.order.advance(15,arena.survival,arena.advance_calendar)
	check(is_equal_approx(panel.order.progress,0.5) and panel.order.state=="working" and arena.bag.count("plank")==0,"risk deadline pauses actual twenty-minute order halfway without duplicate output")
	await key(true);await key(false)
	panel.order.advance(15,arena.survival,arena.advance_calendar)
	check(panel.order.state=="done" and arena.bag.count("plank")==1,"fresh E input resumes same retained production order")
	clean_state();arena.medical.diseases.zombie_infection=arena.world_time+3600;now=arena.world_time;arena.advance_calendar(7200)
	check(arena.phase=="ended" and arena.health==0 and arena.world_time==now+3600,"fatal infection ends run exactly at its deadline")
	check(not arena.persistence_enabled,"injury batch keeps gameplay saves off")
	print("INJURIES: ",checks," checks; failed=",failed);arena.free();paused=false;quit(1 if failed else 0)
