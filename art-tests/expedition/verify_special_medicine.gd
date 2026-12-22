extends "res://expedition/verify_home_raid.gd"
const Injury=preload("res://systems/injury_state.gd")
func verify():
	var state=Injury.new()
	check(not state.preview("painkiller",100,0).effective,"no fracture refuses painkiller")
	state.add_wound("fracture",0);state.add_wound("bite",0)
	check(state.treat("painkiller",100,0).effective and state.movement_scale(3599)==1 and state.movement_scale(3600)==0.6,"pain relief expires exactly at sixty game minutes")
	check(state.bleeding(60)==8 and state.risks.size()==1,"pain relief preserves bleeding and pending infection")
	check(not state.preview("painkiller",100,60).effective,"same painkiller cannot refill duration")
	state.treat("strong_painkiller",100,60)
	check(state.pain_until==7260 and state.pain_strength==2,"strong relief replaces ordinary and restarts its own clock")
	check(not state.preview("painkiller",100,70).effective and not state.preview("strong_painkiller",100,70).effective,"equal or weaker relief rejected")
	check("止痛生效" in state.statuses(70)[1].text if state.statuses(70)[0].id=="bite" else "止痛生效" in state.statuses(70)[0].text,"fracture guidance explains suppressed penalty")
	state.treat("splint",100,80);state.resolve(7260)
	check(state.movement_scale(7260)==1 and state.fracture_until==0,"fixed fracture never rebounds after relief expires")
	state=Injury.new();state.treat("stimulant",100,100)
	check(state.stamina_scale(6579)==1.5 and state.stamina_scale(6580)==1,"stimulant cap ends after108 game minutes")
	check(state.regen_scale(6579)==1 and state.regen_scale(6580)==0.8 and state.regen_scale(17380)==1,"fatigue begins exactly at expiry and lasts3 game hours")
	check(not state.preview("stimulant",100,1000).effective and not state.preview("stimulant",100,10000).effective and state.preview("stimulant",100,17380).effective,"stimulant and its fatigue prevent reuse until exact end")
	state.diseases.wound_infection=20000
	check(is_equal_approx(state.regen_scale(10000),0.56),"drug fatigue multiplies with infection recovery penalty")
	check(state.next_boundary(200,20000)==6580 and state.next_boundary(6580,20000)==17380,"shared clock segments both drug deadlines")
	await setup();arena.medical=Injury.new();arena.survival.sanity=50;arena.stamina=40;arena.bag.entries.clear()
	for id in arena.medical.SPECIAL_ITEMS:
		check(arena.Items.info(id).stack==1 and arena.Items.info(id).size==Vector2i.ONE,"approved single item stack and cell: "+id)
		check(ResourceLoader.exists("res://expedition/art/icons/"+id+".png"),"dedicated runtime art: "+id)
		arena.bag.add(id,2)
	var before: int=arena.bag.count("painkiller");use("painkiller")
	check(arena.bag.count("painkiller")==before,"real ineffective use preserves inventory")
	arena.medical.add_wound("fracture",arena.world_time);arena.survival.energy=0;use("painkiller")
	check(is_equal_approx(arena.movement_scale(),0.7) and arena.bag.count("painkiller")==before-1,"real pain use consumes one and preserves energy-exhaustion slow")
	arena.survival.energy=100;use("stimulant")
	check(arena.stamina_limit()==150 and arena.stamina==40,"real stimulant raises cap without restoring current stamina")
	use("stimulant");check(arena.bag.count("stimulant")==1,"real repeated stimulant use cannot consume or extend")
	arena.stamina=145;var now: float=arena.world_time;arena.advance_calendar(6480)
	check(arena.world_time==now+6480 and arena.stamina_limit()==100 and arena.stamina<=100,"calendar leap clamps stamina at exact stimulant expiry")
	check(is_equal_approx(arena.medical.regen_scale(arena.world_time),0.8),"real calendar starts fatigue")
	arena.ui.toggle_character();now=arena.world_time;var deadline: float=arena.medical.fatigue_until;await process_frame;await process_frame
	check(paused and arena.world_time==now and arena.medical.fatigue_until==deadline,"inventory freezes both drug calendar and fatigue deadline");arena.ui.back()
	arena.ui.open_health();await process_frame
	check(arena.ui.panel.find_child("Health_stimulant_fatigue",true,false)!=null,"health menu displays drug fatigue with remaining game time");arena.ui.back()
	var same: float=arena.medical.fatigue_until;arena.set_phase("field");arena.set_phase("home")
	check(arena.medical.fatigue_until==same,"home-field scene transition retains medication state")
	check(not arena.persistence_enabled,"special medication does not enable saves")
	arena.free();paused=false;print("SPECIAL MEDICINE: ",checks," checks; failed=",failed);quit(1 if failed else 0)
func use(id: String):
	for i in range(arena.bag.entries.size()):
		if arena.bag.entries[i].id==id:arena.use_item(i);return
	check(false,"missing test medication "+id)
