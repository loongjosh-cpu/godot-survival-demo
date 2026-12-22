extends "res://expedition/verify_home_raid.gd"
const Canteen=preload("res://expedition/canteen.gd")
const Trade=preload("res://systems/trade_transaction.gd")
func clear_ui():
	if is_instance_valid(arena.ui.active_dialog):arena.ui.close_notice(arena.ui.active_dialog)
	for panel in arena.homestead.all_panels():panel.close()
	arena.ui.menu_open=false;arena.ui.sync_pause();paused=false
func index() -> int:
	for i in range(arena.bag.entries.size()):
		if arena.bag.entries[i].id=="canteen":return i
	return -1
func units() -> int:return Canteen.State.servings(arena.bag.entries[index()]) if index()>=0 else -1
func find_button(text: String) -> Button:
	for child in arena.ui.details.get_children():
		if child is Button and child.text==text:return child
	return null
func verify():
	await setup();arena.raids.enabled=false
	var tank: String=make("water_tank",Vector2(600,1104))
	for source in arena.construction.shared_sources():source.grid.entries.clear()
	arena.sync_store(-1);arena.bag.entries.clear();restore_body();arena.survival.hunger=70
	var info: Dictionary=arena.Items.info("canteen")
	check(info.size==Vector2i(1,2) and info.stack==1 and Canteen.State.capacity()==5 and not info.has("pack_bonus"),"approved canteen footprint/nonstack/capacity without equipment slot")
	var panel=arena.ui.workbench;var recipe: Dictionary=panel.RECIPES.filter(func(r):return r.id=="GEAR-023")[0]
	check(int(recipe.inputs.sheet)==1 and int(recipe.inputs.plastic)==1 and recipe.minutes==20 and recipe.energy==3 and recipe.outputs.canteen==1,"approved original canteen recipe exported")
	near("workbench");arena.bag.add("sheet",1);arena.bag.add("plastic",1);panel.select_recipe(recipe)
	check(panel.approve(),"real workbench starts approved canteen recipe")
	var energy: float=arena.survival.energy;var clock: float=arena.world_time;panel.order.advance(15,arena.survival,arena.advance_calendar)
	check(panel.order.state=="done" and arena.bag.count("canteen")==1 and units()==0,"manufacturing yields one empty reusable canteen")
	check(is_equal_approx(arena.world_time-clock,1200) and is_equal_approx(energy-arena.survival.energy,3),"manufacturing retains twenty minutes and three base energy")
	check(panel.category(recipe)=="工具","canteen appears in workbench tools filter")
	# Full-bag manufacture must drop one empty canteen rather than lose output.
	arena.bag.entries.clear();arena.bag.add("sheet",1);arena.bag.add("plastic",1);panel.order=panel.create_order();panel.select_recipe(recipe)
	check(panel.approve(),"second canteen starts with locked materials")
	while arena.bag.add("paper",1)==0:pass
	panel.order.advance(15,arena.survival,arena.advance_calendar)
	var crafted: Array=arena.drops.entries.values().filter(func(e):return e.id=="canteen")
	check(panel.order.state=="done" and crafted.size()==1 and Canteen.State.servings(crafted[0])==0,"full-bag manufacture safely drops exactly one empty canteen")
	arena.bag.entries.clear();arena.bag.add("canteen",1)
	clear_ui();arena.bag.add("water",6);clock=arena.world_time;energy=arena.survival.energy
	for n in range(1,6):check(Canteen.apply(arena,index(),"fill") and units()==n and arena.bag.count("water")==6-n,"fill conserves one real clean water unit "+str(n))
	var before: Array=arena.bag.entries.duplicate(true)
	check(not Canteen.apply(arena,index(),"fill") and arena.bag.entries==before,"full canteen refuses without consuming source")
	check(arena.world_time==clock and arena.survival.energy==energy,"water transfers are instantaneous and energy free")
	arena.survival.water=100
	check(not Canteen.apply(arena,index(),"drink") and units()==5,"full hydration does not consume canteen contents")
	arena.survival.water=30;arena.use_item(index())
	check(arena.survival.water==70 and units()==4 and arena.bag.count("canteen")==1,"ordinary use drinks forty hydration without deleting canteen")
	arena.survival.water=90;check(Canteen.apply(arena,index(),"drink") and arena.survival.water==100 and units()==3,"drinking clamps at hydration maximum")
	for n in [2,1,0]:
		arena.survival.water=0;check(Canteen.apply(arena,index(),"drink") and units()==n,"last servings preserve same canteen "+str(n))
	check(not Canteen.apply(arena,index(),"drink") and arena.bag.count("canteen")==1,"empty canteen remains reusable and cannot drink")
	# No raw-water conversion, even with an otherwise empty canteen.
	arena.bag.entries.clear();arena.bag.add("raw_water",3);arena.bag.add("canteen",1)
	check(not Canteen.apply(arena,index(),"fill") and arena.bag.count("raw_water")==3 and units()==0,"canteen cannot silently purify raw water")
	arena.bag.entries.clear();arena.bag.add("water",1);arena.bag.add("canteen",1)
	check(Canteen.apply(arena,index(),"fill") and index()==0 and units()==1 and arena.ui.selected==0,"source removal before canteen preserves correct selected instance")
	var stale: Dictionary=arena.bag.entries[0].duplicate(true);arena.bag.add("water",1);Canteen.apply(arena,0,"fill")
	check(not Canteen.apply(arena,0,"withdraw",false,stale) and units()==2,"stale UI callback cannot mutate changed contents")
	var water: int=arena.bag.count("water")
	check(Canteen.apply(arena,index(),"withdraw") and units()==1 and arena.bag.count("water")==water+1,"withdrawal creates exactly one clean water serving")
	arena.bag.entries.clear();arena.bag.add("canteen",1,-1,{"water_servings":5})
	while arena.bag.add("paper",1)==0:pass
	before=arena.bag.entries.duplicate(true)
	check(not Canteen.apply(arena,index(),"withdraw") and arena.bag.entries==before,"full withdrawal target preserves all contents atomically")
	# Real independent clean-water tank. Closed or remote containers are never sources.
	arena.bag.entries.clear();arena.bag.add("canteen",1);arena.home_site.stations[tank].grid.add("water",3)
	check(not Canteen.apply(arena,index(),"fill",true),"closed tank is not a remote water source")
	near(tank);arena.utilities.open(tank);arena.ui.show_item("bag","canteen",index());await process_frame
	check(arena.ui.details.is_inside_tree() and arena.ui.details.has_node("CanteenFillStore"),"independent tank renders canteen operations in live page")
	await click(arena.ui.details.get_node("CanteenFillStore").get_global_rect().get_center())
	check(units()==1 and arena.home_site.stations[tank].grid.count("water")==2,"opened nearby independent tank supplies real water")
	check(Canteen.apply(arena,index(),"withdraw",true) and units()==0 and arena.home_site.stations[tank].grid.count("water")==3,"withdrawal restores same water to opened tank")
	Canteen.apply(arena,index(),"fill",true)
	var contents: int=arena.home_site.stations[tank].grid.count("water");arena.player.position=Vector2(1000,1300)
	check(not Canteen.apply(arena,index(),"fill",true) and arena.home_site.stations[tank].grid.count("water")==contents,"walking away invalidates open-container water access")
	near(tank);arena.home_site.stations[tank].grid.entries.clear()
	while arena.home_site.stations[tank].grid.add("water",1)==0:pass
	check(not Canteen.apply(arena,index(),"withdraw",true) and units()==1,"full independent tank rejects withdrawal without losing serving")
	clear_ui();arena.bag.entries.clear();arena.bag.add("canteen",1,-1,{"water_servings":3});near("storage");arena.home_site.interact("storage")
	check(arena.transfer_from_bag(index()) and arena.grid_for_store().entries.any(func(e):return e.id=="canteen" and Canteen.State.servings(e)==3),"shared warehouse transfer preserves canteen state")
	check(arena.transfer_from_store("canteen") and units()==3,"returning from shared warehouse preserves servings")
	clear_ui();arena.bag.add("canteen",1,-1,{"water_servings":0});arena.bag.add("canteen",1,-1,{"water_servings":5})
	check(arena.bag.organize(),"mixed-state canteens organize using real footprints")
	var amounts: Array=[]
	for e in arena.bag.entries:
		if e.id=="canteen":amounts.append(Canteen.State.servings(e))
	amounts.sort();check(amounts==[0,3,5] and arena.bag.count("canteen")==3,"organize never collapses or resets independent water states")
	var copy=arena.Bag.new(4,5);check(copy.restore(arena.bag.entries) and copy.entries==arena.bag.entries,"canteen state survives in-memory serialization")
	for invalid in [-1,6,1.5,"3",true,INF,NAN]:
		var bad: Array=[{"id":"canteen","quantity":1,"x":0,"y":0,"water_servings":invalid}]
		check(not copy.restore(bad),"invalid water state rejected "+str(invalid))
	check(copy.restore([{"id":"canteen","quantity":1,"x":0,"y":0}]) and Canteen.State.servings(copy.entries[0])==0,"legacy missing water field initializes empty")
	# Ground and physical vehicle trunk use the same per-entry transfer contract.
	arena.bag.entries.clear();arena.bag.add("canteen",1,-1,{"water_servings":4});arena.player.position=Vector2(840,1104)
	check(arena.drops.discard(index(),1),"filled canteen can be dropped")
	var uid: int=arena.drops.entries.keys().back();var dropped: Dictionary=arena.drops.entries[uid]
	check(Canteen.State.servings(dropped)==4,"ground record preserves exact water")
	arena.player.position=dropped.position;check(arena.drops.pick(uid)==1 and units()==4,"ground pickup retains exact water")
	var snapshot: Dictionary=arena.save_data();check(arena.valid_save(snapshot),"optional save validation accepts canteen field")
	arena.restore_run(snapshot);check(units()==4,"optional in-memory run roundtrip preserves water")
	# Test fixture vehicle avoids adding a second manufacturing scenario; transfers use real cargo UI.
	clear_ui();arena.garage.vehicles.gas_car={"trunk":0,"economy":0,"trailer":0,"fuel_id":"gasoline","fuel_left":60.0};near("garage");arena.garage.open_cargo("gas_car")
	check(arena.transfer_from_bag(index()) and Canteen.State.servings(arena.garage.trunk("gas_car").entries[0])==4,"vehicle cargo preserves filled canteen")
	check(arena.transfer_from_store("canteen") and units()==4,"vehicle cargo withdrawal preserves filled canteen")
	arena.garage.trunk("gas_car").add("water",1)
	check(Canteen.apply(arena,index(),"fill",true) and units()==5 and arena.garage.trunk("gas_car").count("water")==0,"open nearby trunk can explicitly supply water")
	check(Canteen.apply(arena,index(),"withdraw",true) and units()==4 and arena.garage.trunk("gas_car").count("water")==1,"explicit trunk withdrawal conserves water")
	clear_ui();restore_body();arena.garage.choose("gas_car");arena.player.position=arena.home_site.ARRIVAL
	arena.deploy();check(arena.phase=="field" and units()==4,"real departure retains canteen contents")
	arena.extract();check(arena.phase=="home" and arena.grid_for_store().entries.any(func(e):return e.id=="canteen" and Canteen.State.servings(e)==4),"real return deposits canteen without resetting water")
	# Transaction fixture values are for conservation only; no production quote/whitelist added.
	var pack=arena.Bag.new(4,5);pack.add("canteen",1,-1,{"water_servings":2});pack.add("canteen",1,-1,{"water_servings":0})
	var stock={"paper":3};var states: Dictionary={};var needs: Dictionary={};var values={"canteen":10,"paper":1,"gold":100}
	var result: Dictionary=Trade.exchange(pack,{"canteen":1},{"paper":1},stock,needs,values,{}, {0:1},states)
	check(result.ok and states.canteen==[2] and pack.entries.any(func(e):return e.id=="canteen" and Canteen.State.servings(e)==0),"selling selected physical canteen preserves contents in merchant state")
	pack.add("gold",1);result=Trade.exchange(pack,{"gold":1},{"canteen":1},stock,needs,values,{}, {},states)
	check(result.ok and pack.entries.any(func(e):return e.id=="canteen" and Canteen.State.servings(e)==2) and states.canteen.is_empty(),"repurchasing exact canteen never refills or empties it")
	var transaction_before: String=JSON.stringify([pack.entries,stock,states]);states.canteen=[99];stock.canteen=1;pack.add("gold",1)
	var invalid_before: String=JSON.stringify([pack.entries,stock,states]);result=Trade.exchange(pack,{"gold":1},{"canteen":1},stock,needs,values,{}, {},states)
	check(not result.ok and JSON.stringify([pack.entries,stock,states])==invalid_before,"invalid merchant water state rejects entire exchange without mutation")
	# Actual detail controls keep state readable and do not open an eating confirmation.
	clear_ui();arena.bag.entries.clear();arena.bag.add("canteen",1,-1,{"water_servings":2});arena.survival.water=30;arena.ui.toggle_character();arena.ui.show_item("bag","canteen",0)
	check(find_button("饮用")!=null and not find_button("饮用").disabled and arena.ui.icon("canteen")!=null,"real canteen detail exposes drink control and dedicated icon")
	find_button("饮用").pressed.emit()
	check(units()==1 and arena.survival.water==70 and not is_instance_valid(arena.ui.active_dialog),"detail drink immediately applies without confirmation")
	check(not arena.persistence_enabled and arena.backpacks.slots==["","","",""],"canteen uses no equipment slot and leaves gameplay saves disabled")
	arena.free();paused=false;await process_frame;print("CANTEEN: ",checks," checks; failed=",failed);quit(1 if failed else 0)
