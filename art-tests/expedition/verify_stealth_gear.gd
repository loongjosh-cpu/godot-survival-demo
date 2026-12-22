extends "res://expedition/inventory_test_base.gd"
func index_of(id: String) -> int:
	for i in range(arena.bag.entries.size()):
		if arena.bag.entries[i].id==id:return i
	return -1
func equip(id: String,slot: int=-1) -> bool:
	arena.bag.add(id,1);return arena.backpacks.equip(index_of(id),slot)
func verify():
	await setup();arena.raids.enabled=false;arena.bag.entries.clear();var gear=arena.backpacks
	for id in ["soft_shoes","tactical_boots","military_boots","camouflage_cloak","night_suit"]:
		var info: Dictionary=arena.Items.info(id)
		check(info.stack==1 and info.size==(Vector2i(2,1) if info.gear_group=="footwear" else Vector2i(2,2)) and arena.Items.category(id)=="装备" and not info.has("armor_durability"),"confirmed size stack category and no invented durability "+id)
		check(arena.ui.icon(id)!=null,"distinct static icon is imported "+id)
	check(equip("cloth_bag",0) and equip("iron_armor",1) and equip("tactical_boots",2) and equip("camouflage_cloak",3),"backpack armor footwear and concealment coexist in four existing slots")
	arena.mode="walk";arena.exposure=0;arena.world_time=12*3600;arena.locomotion_moving=true
	check(is_equal_approx(arena.aggro_radius(),80*.8*.85),"cross-class effects multiply to sixty-eight percent of walk radius")
	arena.locomotion_moving=false
	check(is_equal_approx(arena.aggro_radius(),80*.85),"stationary footwear is inactive while cloak remains active")
	arena.player.velocity=Vector2(100,0)
	check(is_equal_approx(arena.aggro_radius(),80*.85),"requested velocity alone does not activate footwear without actual displacement")
	arena.player.velocity=Vector2.ZERO;arena.locomotion_moving=true
	for mode in ["walk","sneak","run"]:
		arena.mode=mode;check(is_equal_approx(arena.aggro_radius(),float(arena.MODES[mode].radius)*.8*.85),"footwear applies during actual movement mode "+mode)
	arena.mode="walk";arena.exposure=20
	check(is_equal_approx(arena.aggro_radius(),(80+20)*.8*.85),"equipment scales full player radius including temporary hit exposure")
	arena.exposure=0;check(equip("night_suit"),"night suit replaces cloak without touching armor or backpack")
	check(gear.slots.count("camouflage_cloak")==0 and gear.slots.count("night_suit")==1 and arena.bag.count("camouflage_cloak")==1 and gear.armor_slot()==1,"concealment group keeps one and returns old cloak")
	arena.locomotion_moving=false
	for pair in [[64799.0,80.0],[64800.0,56.0],[86399.0,56.0],[86400.0,56.0],[108000.0-1,56.0],[108000.0,80.0]]:
		arena.world_time=pair[0];check(is_equal_approx(arena.aggro_radius(),pair[1]),"night boundary applies exact inclusive/exclusive rule at "+str(pair[0]))
	check(gear.slots[3]=="night_suit","daytime inactive night suit still occupies existing slot")
	check(equip("military_boots"),"better footwear replaces same group automatically")
	arena.world_time=64800;arena.locomotion_moving=true
	check(is_equal_approx(arena.aggro_radius(),80*.75*.7) and gear.slots.count("military_boots")==1 and arena.bag.count("tactical_boots")==1,"military boots and night suit multiply without stacking old boots")
	var before: Array=arena.bag.entries.duplicate(true);arena.bag.add("soft_shoes",1);before=arena.bag.entries.duplicate(true)
	check(not gear.equip(index_of("soft_shoes"),1) and arena.bag.entries==before and gear.armor_slot()==1,"wrong occupied group refuses without consuming footwear")
	arena.ui.close_notice(arena.ui.active_dialog)
	arena.bag.entries.clear()
	while arena.bag.add("wood",1)==0:pass
	before=arena.bag.entries.duplicate(true)
	check(not gear.unequip(Vector2i(-1,-1),2) and arena.bag.entries==before and gear.slots[2]=="military_boots","full backpack unequip retains item and active effect")
	arena.ui.close_notice(arena.ui.active_dialog);arena.bag.entries.clear();gear.unequip(Vector2i(-1,-1),3)
	check(gear.move(2,3) and gear.gear_slot("footwear")==3 and gear.pack_slot()==0 and gear.armor_slot()==1,"gear moves only to empty existing slot")
	# Real enemy detection uses player range and retains the already-approved memory.
	arena.ui.back();paused=false;arena.set_phase("field");arena.current_floor=0;arena.apply_floor();arena.player.position=Vector2(168,240);arena.player.velocity=Vector2.ZERO;arena.mode="walk";arena.exposure=0;arena.locomotion_moving=false;arena.refresh_information()
	var enemy=arena.zombies[0];enemy.health=100;enemy.position=arena.player.position+Vector2(0,74);enemy.home=enemy.position;enemy.state="idle";enemy.search_time=0;enemy.set_physics_process(false)
	check(enemy.sees_player(),"base eighty-radius detects actual visible enemy at seventy-four")
	enemy._physics_process(0)
	enemy.position=arena.player.position+Vector2(0,74)
	check(equip("camouflage_cloak",2) and not enemy.sees_player(),"equipped cloak changes actual enemy detection at same distance")
	enemy._physics_process(.1);check(enemy.search_time>7.8 and enemy.state in ["chase","search"],"shrinking radius does not instantly erase existing eight-second target memory")
	enemy.position=arena.player.position+Vector2(0,74);enemy._physics_process(8)
	check(enemy.search_time==0 and enemy.state in ["return","idle"],"same memory expires only after existing timeout")
	# Manufacture only the three approved recipes; loot-only items remain unavailable to crafting.
	arena.set_phase("home");var id: String=make("sewing_table",Vector2(600,1104));near(id);var panel=arena.homestead.facilities[id]
	check(panel.RECIPES.filter(func(r):return r.outputs.has("military_boots") or r.outputs.has("night_suit")).is_empty(),"loot-only footwear and clothing have no invented recipes")
	for rid in ["GEAR-009","GEAR-010","GEAR-011"]:
		var recipe: Dictionary=panel.RECIPES.filter(func(r):return r.id==rid)[0]
		arena.bag.entries.clear();panel.left.entries.clear();panel.order=panel.create_order();panel.choice=panel.RECIPES.find(recipe)
		for item in recipe.inputs:panel.left.add(item,int(recipe.inputs[item]))
		restore_body();check(panel.approve(),"approved original recipe starts "+rid);panel.order.advance(15,arena.survival,arena.advance_calendar)
		check(arena.bag.count(recipe.outputs.keys()[0])==1,"original recipe delivers exactly one "+rid)
	# Native drag through the same controls as armor and backpacks.
	gear.unequip(Vector2i(-1,-1),gear.gear_slot("concealment"));arena.bag.entries.clear();arena.ui.toggle_character();await process_frame
	var current: int=gear.gear_slot("footwear")
	await native_drag(arena.ui.panel.get_node("ToolSlot%d" % current).get_global_rect().get_center(),cell_point(0,0))
	check(gear.gear_slot("footwear")==-1 and arena.bag.count("military_boots")==1,"native tool-to-bag drag unequips footwear")
	await native_drag(bag_point("military_boots"),arena.ui.panel.get_node("ToolSlot2").get_global_rect().get_center())
	check(gear.gear_slot("footwear")==2 and arena.bag.count("military_boots")==0,"native bag-to-tool drag re-equips footwear without duplication")
	await finish_test("STEALTH GEAR")
