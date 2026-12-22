extends SceneTree
var arena
var checks := 0
var failures := 0
func _initialize(): call_deferred("verify")
func check(value: bool,title: String):
	if not value:
		failures += 1; printerr("FAIL: "+title); return
	checks += 1; print("PASS: "+title)
func key(code: int):
	for pressed in [true,false]:
		var event := InputEventKey.new(); event.physical_keycode = code; event.keycode = code; event.pressed = pressed
		Input.parse_input_event(event); Input.flush_buffered_events(); await process_frame
func verify():
	arena = load("res://expedition/school.tscn").instantiate(); root.add_child(arena)
	arena.set_physics_process(false)
	for enemy in arena.zombies: enemy.set_physics_process(false)
	check(not paused and not arena.persistence_enabled,"normal entry is a live home map and never saves")
	check(arena.bag.count("water")==2,"starter water test fixture present")
	var now: float = arena.world_time
	arena.deploy(); arena.set_physics_process(false)
	check(arena.phase=="field" and arena.world_time==now+10800,"departure integrates travel calendar")
	check(absf(arena.survival.energy-76)<0.001 and arena.survival.water==85,"departure consumes energy and water at correct game rate")
	var stamina: float = arena.stamina
	arena.survival.hunger=20
	for i in range(arena.bag.entries.size()):
		if arena.bag.entries[i].id=="can": arena.use_item(i); break
	check(arena.survival.hunger==50 and arena.stamina==stamina and arena.survival.food_left==6480,"food feeds and buffs without refilling stamina")
	check(arena.ui.status_hud.survival_bars.size()==4,"five corner HUD meters retain four survival states plus health")
	await key(KEY_B)
	check(paused and arena.ui.character_bars.size()==6,"B presents six status bars without extra HUD overlay")
	var snapshot: Dictionary = arena.survival.snapshot(); now = arena.world_time
	for i in range(8): await physics_frame
	check(arena.survival.snapshot()==snapshot and arena.world_time==now,"inventory freezes survival and game calendar")
	await key(KEY_B)
	check(not paused,"closing B resumes gameplay")
	arena.survival.energy=0
	check(arena.movement_scale()==0.7,"zero energy slows but permits ordinary search")
	arena.current_floor = int(arena.containers[0].floor); arena.apply_floor()
	arena.player.position=arena.container_position(0)+Vector2(0,20)
	arena.refresh_information()
	arena.begin_search(0); check(arena.searching==0,"zero energy ordinary container search remains allowed")
	arena.survival.water=50; arena.survival.hunger=100; now=arena.world_time
	arena.extract()
	check(arena.phase=="home" and arena.survival.energy==0,"return costs no energy and has no intermediate journey")
	check(arena.world_time==now+10800 and arena.completed_trips==1,"return button advances full travel calendar once")
	arena.player.position=Vector2(648,552); arena.ui.menu_open=false; arena.ui.rebuild(); arena.begin_sleep()
	arena.update_sleep(2.5)
	check(arena.survival.energy==0,"half hour sleep gives no premature recovery")
	arena.update_sleep(2.5)
	check(arena.survival.energy==24,"completed hour applies high sanity recovery")
	arena.stop_sleep()
	arena.free(); paused=false; await process_frame
	print("INTEGRATION CHECKS: ",checks," passed / ",failures," failed"); quit(1 if failures else 0)
