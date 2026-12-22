extends "res://expedition/verify_advanced_batch.gd"
func locate(title: String) -> int:
	for i in range(arena.containers.size()):
		if arena.containers[i].name==title:return i
	return -1
func setup_gate(index: int):
	paused=false;arena.ui.menu_open=false;arena.ui.loot_container=-1
	arena.current_floor=arena.containers[index].floor;arena.set_phase("field");arena.apply_floor()
	arena.player.position=arena.container_position(index)+Vector2(0,22);arena.player.velocity=Vector2.ZERO
	arena.attack_time=-1;arena.hit_stun=0;arena.map_elapsed=0;restore_body();arena.room_visibility.refresh()
func verify():
	arena=load("res://expedition/school.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);await process_frame
	var gate=arena.container_gates;var index:=locate("教师文件柜");setup_gate(index);arena.bag.entries.clear()
	check(gate.RULES.data.targets.size()==4 and gate.locked(index),"four optional containers receive tool gates")
	check(gate.accessible(index),"inside room beside cabinet is accessible")
	check(not gate.begin(index),"missing backpack tool rejects unlocking")
	arena.bag.add("bolt_cutters",1);check(not gate.begin(index),"wrong tool rejects unlocking")
	arena.bag.add("crowbar",1);arena.survival.energy=0
	check(not gate.begin(index),"zero energy forbids special tools")
	restore_body();check(gate.begin(index) and arena.searching==-1,"tool opening replaces ordinary search")
	gate.tick(3);check(is_equal_approx(arena.containers[index].tool_progress,3) and is_equal_approx(arena.survival.energy,99),"half progress charges half of base two energy")
	arena.player.velocity=Vector2(1,0);gate.tick(1);check(gate.active==-1 and arena.containers[index].tool_progress==3,"movement interrupts and retains progress")
	arena.player.velocity=Vector2.ZERO;gate.begin(index);paused=true;gate.tick(2)
	check(arena.containers[index].tool_progress==3 and arena.survival.energy==99,"paused menus freeze tool time and energy")
	paused=false;gate.tick(3)
	check(not gate.locked(index) and arena.ui.menu_open and arena.ui.loot_container==index,"completion directly opens loot without second search")
	check(arena.bag.count("crowbar")==1 and is_equal_approx(arena.survival.energy,98),"tool survives and resumed work does not charge twice")
	arena.ui.back();setup_gate(index);arena.survival.energy=0;arena.begin_search(index)
	check(arena.ui.menu_open,"unlocked container can reopen at zero energy")
	index=locate("后勤补给箱");setup_gate(index);arena.survival.energy=0.5;gate.begin(index);gate.tick(6)
	check(gate.active==-1 and is_equal_approx(arena.containers[index].tool_progress,1.5) and arena.survival.energy==0,"exhaustion stops precisely and preserves partial work")
	arena.survival.energy=10;gate.begin(index);arena.hit_stun=0.5;gate.tick(1)
	check(gate.active==-1 and arena.containers[index].tool_progress==1.5,"being hit interrupts without resetting progress")
	arena.hit_stun=0;arena.map_elapsed=arena.SEARCH_LIMIT;check(not gate.begin(index),"extraction buffer prohibits new tool opening")
	arena.map_elapsed=0;gate.begin(index);gate.tick(4.5);check(not gate.locked(index) and arena.bag.count("bolt_cutters")==1,"chain cutter completes remaining work without consumption")
	index=0;setup_gate(index);arena.survival.energy=0;arena.begin_search(index)
	check(arena.searching==index,"ordinary search remains available at zero energy")
	arena.cancel_command();arena.set_phase("home");paused=false
	var panel=arena.ui.workbench
	for pair in [["GEAR-018","crowbar"],["GEAR-019","bolt_cutters"]]:
		prepare_fixture(panel,pair[0]);near("workbench");check(panel.approve(),pair[1]+" canonical recipe starts")
		panel.order.advance(10,arena.survival,arena.advance_calendar)
		check(panel.order.state=="done" and arena.bag.count(pair[1])==1,pair[1]+" canonical recipe produces one reusable tool")
	check(arena.Items.category("crowbar")=="工具" and arena.Items.category("bolt_cutters")=="工具","tools have distinct inventory category")
	check(load("res://expedition/art/icons/crowbar.png")!=null and load("res://expedition/art/icons/bolt_cutters.png")!=null,"both generated tool icons load")
	var source: Dictionary=arena.containers[locate("维修工具箱")].loot
	check(source.get("crowbar",0)==1 and source.get("bolt_cutters",0)==1,"repair toolbox supplies both reusable tools")
	index=locate("档案保险柜");setup_gate(index);arena.bag.entries.clear();arena.bag.add("crowbar",1)
	check(arena.container_appearance.visible_gates().has(index),"visible locked container displays required-tool marker")
	arena.player.position+=Vector2(300,0);arena.room_visibility.refresh()
	check(not gate.accessible(index) and not arena.container_appearance.visible_gates().has(index),"distant unseen container leaks neither interaction nor lock marker")
	setup_gate(index);arena.survival.sanity=100;arena.survival.food_left=180
	var scaled: float=arena.survival.energy_cost_scale();gate.begin(index);gate.tick(3)
	check(is_equal_approx(100-arena.survival.energy,scaled),"tool energy applies existing multiplicative survival buffs")
	arena.cancel_command();check(gate.active==-1,"new world command cancels active tool operation")
	check(not arena.persistence_enabled,"test saves remain disabled")
	arena.free();paused=false;print("FIELD TOOLS CHECKS PASSED: ",checks);quit(1 if failed else 0)
