extends "res://expedition/verify_home_raid.gd"
func close_ui():arena.ui.menu_open=false;arena.ui.sync_pause()
func shot(_label: String):await process_frame
func verify():
	await setup();arena.raids.enabled=false;close_ui()
	var sys=arena.logistics;var market=sys.market
	var delivered_item: String="cocoa_beans_seeds" if "--seed-delivery" in OS.get_cmdline_user_args() else "electronics"
	check(market.refreshed_at<0,"market is not free initial unlocked inventory")
	for category in ["加工","能源"]:
		arena.construction.open_catalog();arena.ui.construction_category=category;arena.ui.rebuild()
		await process_frame;await process_frame
		var target: String="drone_platform" if category=="加工" else "network_station"
		var card=arena.ui.panel.find_child("BuildCard_"+target,true,false)
		if card!=null:
			card.get_parent().get_parent().scroll_vertical=roundi(card.position.y);await process_frame;await process_frame
			await click(card.get_global_rect().get_center())
		check(arena.ui.panel.find_child("BuildCard_"+target,true,false)!=null and arena.ui.construction_selection==target,"normal construction catalogue exposes selectable "+target)
		await shot("catalogue-"+target);arena.ui.back();close_ui()
	var battery:=make("large_battery",Vector2(600,1104));arena.power.charge=8000
	var platform:=make("drone_platform",Vector2(744,1200));var network:=make("network_station",Vector2(1056,1200));arena.power.charge=8000;arena.power.dispatch(arena.world_time)
	if platform=="" or network=="":arena.free();quit(1);return
	check(arena.power.loads["load_"+platform].watts==50 and arena.power.loads["load_"+network].watts==30,"real built facilities register approved loads")
	check(sys.platforms.has(platform) and arena.homestead.facilities.has(platform),"platform registers manufacturing and logistics")
	await shot("world-facilities")
	arena.bag.entries.clear();arena.bag.add("drone",1);near(platform)
	check(sys.dock(platform,0),"physical empty drone docks from backpack")
	check(not sys.dock(platform,0),"cannot duplicate dock")
	arena.bag.add("communication_module",1);check(sys.install(platform,0),"installs physical communication module")
	arena.bag.add("communication_module",1);check(not sys.install(platform,0),"duplicate communication module rejected")
	arena.bag.entries.clear();arena.bag.add("cargo_module",2);check(sys.install(platform,0) and sys.install(platform,0),"two repeatable cargo modules fill remaining sockets")
	check(sys.platforms[platform].cargo.rows==4,"real cargo grows to two by four with communications")
	check(sys.charge(platform),"charge starts on supplied platform")
	sys.open(platform);await shot("platform-charging")
	var paused_clock: float=arena.world_time;arena._physics_process(30)
	check(arena.world_time==paused_clock and sys.entry(platform).drone.charge_seconds==0,"platform management pauses actual world charging")
	close_ui()
	var before: float=arena.power.charge;arena.advance_calendar(1800)
	check(is_equal_approx(sys.entry(platform).drone.charge_seconds,1800),"charging counts actual supplied game interval")
	check(is_equal_approx(before-arena.power.charge,40),"50W platform plus 30W station only, no extra charge fee")
	arena.power.toggle("load_"+platform);arena.advance_calendar(1800)
	check(is_equal_approx(sys.entry(platform).drone.charge_seconds,1800),"disabled charging retains progress")
	arena.power.toggle("load_"+platform);arena.advance_calendar(1800)
	check(sys.ready_issue(platform)=="","charge resumes to one complete flight")
	near(network);check(market.open_at(network) and paused,"powered network opens paused blackmarket")
	check(market.rules.accepted.size()==arena.Items.DATA.data.size() and market.stock.size()>=40,"market buys every item and offers broad development stock")
	await shot("black-market")
	arena.bag.entries.clear();arena.bag.add("wristwatch",1);market.open_at(network);await process_frame
	# Every approved crop must be orderable through the real cargo/quote path.
	for crop in arena.homestead.CROPS.data:
		var seed_id: String=crop.seed
		market.offered={"wristwatch":1};market.wanted={seed_id:3}
		var seed_quote: Dictionary=market.quote()
		check(market.stock.get(seed_id,0)==3 and seed_quote.ok and is_equal_approx(seed_quote.get("wanted_value",0),15.525),"approved seed stock has priced physical delivery "+seed_id)
	market.clear();arena.ui.rebuild();await process_frame
	var trade_grid=arena.ui.panel.get_node("TradeBagGrid");var pointer: Vector2=trade_grid.global_position+Vector2.ONE*trade_grid.pitch*.5
	for down in [true,false]:
		var event:=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_RIGHT;event.pressed=down;event.ctrl_pressed=true;event.position=root.get_final_transform()*pointer;event.global_position=event.position;Input.parse_input_event(event);Input.flush_buffered_events();await process_frame
	check(market.offered=={"wristwatch":1},"native right click reserves actual stack in blackmarket draft")
	var goods=arena.ui.panel.get_node("Trade_want");var goods_row=goods.get_child(0).get_node("TradeRow_"+delivered_item);goods.scroll_vertical=roundi(goods_row.position.y);await process_frame;await process_frame
	await click(goods_row.get_child(0).get_node("Plus").get_global_rect().get_center());check(market.wanted=={delivered_item:1},"native scrolling goods button selects market purchase")
	await shot("black-market-selected")
	var first_quote: Dictionary=market.quote();check(first_quote.ok,"physical outbound and incoming cargo quote succeeds: "+str(first_quote))
	if not first_quote.ok:arena.free();paused=false;quit(1);return
	var stock_before: int=market.stock[delivered_item]
	await click(arena.ui.panel.get_node("ConfirmTrade").get_global_rect().get_center());check(sys.busy(platform),"native confirmation takes payment and launches exactly one delivery")
	check(arena.bag.count("wristwatch")==0 and arena.bag.count(delivered_item)==0 and market.stock[delivered_item]==stock_before-1,"purchase is not teleported into backpack")
	check(not market.commit() and sys.busy(platform),"repeated confirmation cannot duplicate order")
	check(sys.entry(platform).drone.charge_seconds==0,"flight consumes one stored charge")
	var arrival: float=sys.platforms[platform].order.arrival;arena._physics_process(60)
	check(sys.platforms[platform].order.arrival==arrival and arena.world_time<arrival,"paused blackmarket freezes world flight")
	close_ui();near(platform)
	check(not arena.maintenance.begin(platform,"move",Vector2(744,1296),0),"inflight platform cannot move")
	if is_instance_valid(arena.ui.active_dialog):arena.ui.close_notice(arena.ui.active_dialog)
	close_ui();arena.power.toggle("load_"+platform);arena.set_phase("field");arena.advance_calendar(7199)
	check(sys.busy(platform),"flight not delivered early during grid outage")
	arena.advance_calendar(1)
	check(not sys.busy(platform) and sys.platforms[platform].cargo.count(delivered_item)==1,"flight returns once while away from home despite power outage")
	arena.set_phase("home");near(platform)
	sys.open(platform);await shot("return-cargo");close_ui()
	arena.bag.entries.clear();arena.bag.add("paper",60)
	check(not sys.collect(platform,0) and sys.platforms[platform].cargo.count(delivered_item)==1,"full bag keeps actual cargo for later")
	arena.bag.entries.clear();check(sys.collect(platform,0) and arena.bag.count(delivered_item)==1,"manual pickup transfers physical return cargo")
	check(sys.undock(platform),"empty returned machine can be packed")
	var machine: Dictionary=arena.bag.entries.back().duplicate(true);check(machine.drone.modules.size()==3,"packing preserves installed modules")
	check(arena.bag.organize(),"drone can organize in inventory")
	for e in arena.bag.entries:
		if e.id=="drone":check(e.drone.modules.size()==3,"organizing retains physical drone state")
	check(not arena.Bag.Drone.valid({"id":"drone","drone":"invalid"}) and not arena.Bag.Drone.valid({"id":"drone","drone":{"charge_seconds":-1,"modules":[]}}),"invalid drone states reject without resetting or crashing")
	var panel=arena.homestead.facilities[platform];arena.power.toggle("load_"+platform);near(platform);restore_body();arena.bag.entries.clear()
	for input in panel.RECIPES[0].inputs:arena.bag.add(input,int(panel.RECIPES[0].inputs[input])*3)
	panel.choice=0;panel.batch_count=1;panel.open();await shot("manufacturing")
	var craft=panel.frame.get_node("CraftButton");await click(craft.get_global_rect().get_center())
	check(not paused and panel.order.state=="working","native manufacturing button locks original recipe and resumes world")
	var energy_before: float=arena.survival.energy;var time_before: float=arena.world_time;var energy_scale: float=arena.survival.energy_cost_scale()
	panel.order.advance(2,arena.survival,arena.advance_calendar)
	var progress_before: float=panel.order.progress;var frozen_seconds: float=panel.order.unit_seconds
	panel.batch_count=2;panel.open();await shot("serial-append")
	await click(panel.frame.get_node("AppendSameRecipe").get_global_rect().get_center());check(panel.order.quantity==3,"native same recipe button appends separate serial group")
	check(panel.order.progress==progress_before and panel.order.unit_seconds==frozen_seconds and panel.order.quantity==3,"append cannot recalculate active group timing or reset progress")
	check(not panel.order.append_group(panel.RECIPES.back(),1),"different recipe cannot join active queue")
	panel.order.advance(13,arena.survival,arena.advance_calendar)
	check(panel.order.completed==1 and panel.order.unit_seconds==7.5,"second group's independent fifteen-second mapping starts after first")
	panel.order.advance(15,arena.survival,arena.advance_calendar)
	var output: String=panel.RECIPES[0].outputs.keys()[0]
	check(panel.order.state=="done" and arena.bag.count(output)==3,"all same-kind groups finish serially without parallel output")
	check(is_equal_approx(arena.world_time-time_before,float(panel.RECIPES[0].minutes)*180) and is_equal_approx(energy_before-arena.survival.energy,float(panel.RECIPES[0].energy)*3*energy_scale),"serial group game time and modified energy charge each original recipe exactly once: %s/%s" % [arena.world_time-time_before,energy_before-arena.survival.energy])
	for recipe_index in [1,2]:
		restore_body();near(platform);panel.choice=recipe_index;panel.batch_count=1;arena.bag.entries.clear()
		for input in panel.spec().inputs:arena.bag.add(input,int(panel.spec().inputs[input]))
		check(panel.approve(),"original recipe can manufacture "+panel.spec().name)
		panel.order.advance(15,arena.survival,arena.advance_calendar)
		check(panel.order.state=="done" and arena.bag.count(panel.spec().outputs.keys()[0])==1,"actual recipe outputs physical "+panel.spec().name)
	# A fractional power interval must stop both crafting and charging at real exhaustion.
	arena.bag.entries.clear();arena.bag.add("drone",1);near(platform);sys.dock(platform,0);sys.charge(platform);arena.power.charge=40
	var initial: float=sys.entry(platform).drone.charge_seconds;restore_body();arena.advance_calendar(3600)
	check(is_equal_approx(sys.entry(platform).drone.charge_seconds-initial,1800),"50+30 watts exhaust forty Wh after exactly half an hour")
	arena.power.charge=8000;arena.power.dispatch(arena.world_time);near(platform);arena.bag.add("communication_module",1);sys.install(platform,0);sys.charge(platform);restore_body();arena.advance_calendar(3600)
	near(network);arena.bag.entries.clear();arena.bag.add("paper",1);market.open_at(network);market.offered={"paper":1};market.wanted={"military_armor":1,"military_boots":1}
	var rejected: Dictionary=market.quote();check(not rejected.ok and rejected.reason.contains("货舱"),"return cargo rejects incompatible layout before any transaction mutation")
	market.wanted={"military_armor":1}
	check(not market.quote().ok,"unaffordable selection refuses without charging drone or reserving stock")
	market.wanted={"paper":1};arena.power.toggle("load_"+network)
	check(not market.commit() and sys.entry(platform).drone.charge_seconds==3600,"power loss at commit rejects without consuming ready charge")
	arena.power.toggle("load_"+network)
	# All-item acceptance is operational, including low-value common materials.
	arena.bag.entries.clear();arena.bag.add("wood",3);market.open_at(network);market.offered={"wood":3};market.wanted={"paper":1}
	check(market.quote().ok,"blackmarket actually accepts common materials, not just old whitelist")
	var revision: int=market.market_revision;market.stock.paper=0;market.refreshed_at=arena.world_time-float(market.MARKET.data.refresh_days)*86400;market.sync(arena.world_time)
	check(market.stock.paper>0 and market.market_revision==revision+1 and not market.commit(),"global refresh replenishes stock but rejects stale draft")
	market.open_at(network);market.offered={"wood":3};market.wanted={"paper":1};check(market.commit(),"common-material transaction launches new order")
	close_ui();var retained_order: Dictionary=sys.platforms[platform].order.duplicate(true)
	arena.home_durability.ledger.live=true;arena.home_durability.hit(platform,10000);arena.home_durability.ledger.live=false
	check(sys.busy(platform) and arena.home_site.stations[platform].destroyed,"enemy destruction keeps airborne order unique")
	var before_drop: int=arena.drops.entries.size()
	arena.home_site.stations["test_no_landing"]={"floor":0,"foot":Rect2(400,300,1000,1400),"enabled":true}
	restore_body();arena.advance_calendar(7200)
	check(not sys.busy(platform) and not sys.entry(platform).is_empty() and arena.drops.entries.size()==before_drop,"no safe landing keeps unique drone and goods for retry")
	arena.home_site.stations.erase("test_no_landing");arena.advance_calendar(1)
	check(not sys.busy(platform) and sys.entry(platform).is_empty() and arena.drops.entries.size()==before_drop+2,"destroyed-platform return scatters one drone and one cargo record")
	before_drop=arena.drops.entries.size();arena.advance_calendar(1)
	check(arena.drops.entries.size()==before_drop,"subsequent calendar never redelivers completed wreck return")
	check(not arena.persistence_enabled,"logistics keeps prototype gameplay saves disabled")
	arena.free();paused=false;await process_frame;print("DRONE MARKET: ",checks," checks; failed=",failed);quit(1 if failed else 0)

