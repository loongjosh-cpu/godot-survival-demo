extends "res://expedition/verify_home_power.gd"
const Trade=preload("res://systems/trade_transaction.gd")
const Market=preload("res://expedition/home_merchant.gd")
const Bag=preload("res://expedition/bag.gd")
func bar_click(side: String,id: String,name: String):
	await process_frame;await process_frame
	if side=="offer":
		var grid=arena.ui.panel.get_node("TradeBagGrid" if name=="Plus" else "TradeOfferGrid")
		for entry in grid.inventory.entries:
			if entry.id!=id:continue
			var point: Vector2=grid.global_position+(Vector2(entry.x,entry.y)+Vector2.ONE*0.5)*grid.pitch
			for pressed in [true,false]:
				var event:=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_RIGHT;event.pressed=pressed;event.ctrl_pressed=true;event.position=root.get_final_transform()*point;event.global_position=event.position;Input.parse_input_event(event);Input.flush_buffered_events();await process_frame
			return
		assert(false,"missing trade grid item "+id)
	var scroll=arena.ui.panel.get_node("Trade_"+side)
	var row=scroll.get_child(0).get_node("TradeRow_"+id)
	scroll.scroll_vertical=roundi(row.position.y);await process_frame;await process_frame
	await click(row.get_child(0).get_node(name).get_global_rect().get_center())
func ready_market():
	arena.world_time=10*3600;Bag.calendar=arena.world_time;arena.merchant.sync(arena.world_time);arena.player.position=Vector2(768,1216);arena.player.velocity=Vector2.ZERO
func state(bag,stock,needs,rules) -> String:return JSON.stringify([bag.entries,stock,needs,rules])
func verify():
	var values: Dictionary={"commemorative_coin":25,"wristwatch":45,"camera":70,"medicine":30,"bandage":6,"gold":6,"water":3}
	var bag=Bag.new(2,2);bag.add("camera",1);var stock: Dictionary={"medicine":2};var needs: Dictionary={};var rules: Dictionary={"buy_factor":0.7,"sell_factor":1.2,"budget":300,"accepted":["camera"],"sellable":["medicine"]}
	var before:=state(bag,stock,needs,rules);var quote:=Trade.simulate(bag,{"camera":1},{"medicine":1},stock,needs,values,rules)
	check(quote.ok and state(bag,stock,needs,rules)==before,"preview simulates a full bag after releasing camera without mutations")
	check(is_equal_approx(quote.offered_value,49) and is_equal_approx(quote.wanted_value,36),"home merchant uses confirmed seventy percent purchase and one-twenty sale")
	var result:=Trade.exchange(bag,{"camera":1},{"medicine":1},stock,needs,values,rules)
	check(result.ok and bag.count("camera")==0 and bag.count("medicine")==1 and stock.medicine==1 and rules.budget==251,"full-bag trade commits goods, finite stock and whole acquisition budget")
	before=state(bag,stock,needs,rules);result=Trade.exchange(bag,{"camera":1},{"medicine":1},stock,needs,values,rules)
	check(not result.ok and state(bag,stock,needs,rules)==before,"replaying consumed offer cannot commit again")
	bag=Bag.new(2,1);bag.add("commemorative_coin",2);bag.add("gold",1);stock={"bandage":1};rules={"buy_factor":0.7,"sell_factor":1.2,"budget":300}
	before=state(bag,stock,needs,rules);result=Trade.exchange(bag,{"commemorative_coin":1},{"bandage":1},stock,needs,values,rules)
	check(not result.ok and result.reason.contains("装不下") and state(bag,stock,needs,rules)==before,"partial stack does not free its square; rejected trade is atomic")
	bag=Bag.new(3,3)
	for p in [Vector2i(0,0),Vector2i(2,0),Vector2i(1,1),Vector2i(0,2),Vector2i(2,2)]:bag.add_at("gold",1,p.x,p.y)
	stock={"camera":1};before=state(bag,stock,needs,rules);result=Trade.exchange(bag,{"gold":1},{"camera":1},stock,needs,{"gold":200,"camera":1},rules)
	check(not result.ok and result.reason.contains("装不下") and state(bag,stock,needs,rules)==before,"scattered free squares cannot fit a two-by-two incoming item")
	bag=Bag.new();bag.add("wristwatch",10);stock={"medicine":2};before=state(bag,stock,needs,rules)
	result=Trade.exchange(bag,{"wristwatch":10},{"medicine":1},stock,needs,values,rules)
	check(not result.ok and result.reason.contains("额度") and state(bag,stock,needs,rules)==before,"over-budget acquisition rejects without deducting anything")
	for offered in [{"wristwatch":0},{"wristwatch":-1},{"wristwatch":1.5},{"unknown":1}]:
		check(not Trade.simulate(bag,offered,{"medicine":1},stock,needs,values,rules).ok,"invalid offer rejected "+str(offered))
	check(not Trade.simulate(bag,{"wristwatch":1},{"medicine":3},stock,needs,values,rules).ok,"cannot request more than finite stock")
	check(not Trade.simulate(bag,{"wristwatch":1},{"medicine":0.5},stock,needs,values,rules).ok,"fractional request rejected")
	check(Trade.buy_value("gold",6,values,{"gold":4})==33.6,"camp needs split four preferred and two ordinary without applying home prices")
	bag=Bag.new();bag.add("gold",6);stock={"water":1};needs={"gold":4};rules={}
	result=Trade.exchange(bag,{"gold":6},{"water":1},stock,needs,values,rules)
	check(result.ok and needs.gold==0 and Trade.buy_value("gold",1,values,needs)==3.6,"camp model consumes demand once and then returns to ordinary rate")
	arena=load("res://expedition/school.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);await process_frame
	var m=arena.merchant
	check(m.window_at(8*3600-0.01)==-1 and m.window_at(8*3600)==1 and m.window_at(20*3600)==-1,"first trading day opens exactly at game start and closes at twenty")
	check(m.available and arena.home_site.stations.merchant.enabled and m.visit==1,"fresh game starts with accessible trading-day cart and finite stock")
	check(m.window_at(6*86400+9*3600)==-1 and m.window_at(6*86400+10*3600)==7,"later visits retain original ten oclock opening")
	check(m.eligible_day(1) and m.eligible_day(7) and not m.eligible_day(6),"test six-day visits skip raid dates")
	check(not m.eligible_day(4) and not m.eligible_day(5),"warning days are not visit dates")
	arena.world_time=7*3600;m.sync(arena.world_time)
	check(not arena.home_site.stations.merchant.enabled and not arena.home_site.geometry().has(arena.home_site.stations.merchant.foot),"absent cart has no invisible interaction or geometry")
	for body in arena.home_site.bodies:
		if body.has_meta("merchant"):check(body.collision_layer==0,"absent cart physical collision off")
	ready_market();check(arena.home_site.accessible("merchant") and m.available,"merchant can be reached beside the home gate")
	for point in [Vector2(768,1136),Vector2(768,1216),Vector2(708,1176),Vector2(828,1176)]:
		arena.player.position=point;check(arena.home_site.accessible("merchant"),"cart interaction works from approach "+str(point))
	arena.player.position=Vector2(900,1190);arena.camera.force_update_scroll()
	await click(arena.get_global_transform_with_canvas()*Vector2(768,1170))
	check(arena.home_site.pending=="merchant","native world click targets merchant cart")
	for i in range(180):
		if arena.ui.menu_open:break
		arena._physics_process(1.0/60);await physics_frame
	check(arena.ui.page=="trade" and arena.ui.menu_open,"actual approach movement reaches cart and opens trade")
	arena.ui.back();arena.player.position=Vector2(768,1216)
	check(arena.home_site.geometry().has(arena.home_site.stations.merchant.foot),"present cart participates in geometry")
	for body in arena.home_site.bodies:
		if body.has_meta("merchant"):check(body.collision_layer==1,"present cart physical collision on")
	arena.bag.entries.clear();arena.bag.add("commemorative_coin",2);arena.bag.add("wristwatch",1);arena.bag.add("camera",1)
	check(arena.home_site.interact("merchant") and paused and arena.ui.page=="trade","real nearby interaction opens paused trade page")
	var seed_stock_before: Dictionary=m.stock.duplicate(true)
	m.offered={"camera":1};m.wanted={"cabbage_seeds":1,"carrot_seeds":1,"cucumber_seeds":1,"tomato_seeds":1}
	var seed_quote: Dictionary=m.quote()
	check(m.stock.seeds==5 and m.stock.cabbage_seeds==3 and m.stock.carrot_seeds==3 and m.stock.cucumber_seeds==3 and m.stock.tomato_seeds==3,"merchant retains potato five and adds four approved seed varieties")
	check(seed_quote.ok and is_equal_approx(seed_quote.get("wanted_value",0),14.4) and m.stock==seed_stock_before,"four new seed varieties have a real non-mutating affordable quote")
	m.clear();arena.ui.rebuild()
	var clock: float=arena.world_time;arena._physics_process(60);check(arena.world_time==clock,"trade menu freezes game time and visit deadline")
	await bar_click("offer","commemorative_coin","Plus");await bar_click("offer","commemorative_coin","Plus");await bar_click("want","medicine","Plus")
	check(m.offered.get("commemorative_coin",0)==2 and m.wanted.get("medicine",0)==1,"native plus controls populate pending deal without taking stock")
	check(arena.ui.panel.get_node("ConfirmTrade").disabled,"two coins are slightly insufficient for medicine")
	var left=arena.ui.panel.get_node("OfferBar");var right=arena.ui.panel.get_node("WantBar")
	check(left.max_value==right.max_value and left.value<right.value and not left.show_percentage and not right.show_percentage,"double bars share scale and hide numeric values")
	await bar_click("offer","wristwatch","Plus");check(not arena.ui.panel.get_node("ConfirmTrade").disabled,"adding wristwatch enables a sufficient deal")
	await click(arena.ui.panel.get_node("ConfirmTrade").get_global_rect().get_center())
	check(arena.bag.count("medicine")==1 and arena.bag.count("commemorative_coin")==0 and arena.bag.count("wristwatch")==0 and m.stock.medicine==1,"native confirm exchanges actual bag and finite merchant stock")
	check(m.offered.is_empty() and m.wanted.is_empty() and m.rules.budget==233.5,"successful deal clears selection and charges budget without change")
	var carried: Array=arena.bag.entries.duplicate(true);var remaining: Dictionary=m.stock.duplicate(true);m.commit()
	check(arena.bag.entries==carried and m.stock==remaining,"double confirmation does not repeat cleared deal")
	await bar_click("offer","camera","Plus");await bar_click("want","bandage","Plus");arena.ui.back();await process_frame
	check(not paused and arena.bag.entries==carried and m.stock==remaining,"closing pending exchange takes no items")
	m.open();check(m.offered.is_empty() and m.wanted.is_empty() and m.stock==remaining and m.rules.budget==233.5,"reopening discards draft and preserves stock and budget")
	await bar_click("want","water","Plus")
	check(m.wanted.get("water",0)==1 and arena.ui.panel.get_node("Trade_want").scroll_vertical>0,"native scrollbar reaches final stock and preserves position after selection")
	check(arena.ui.panel.get_node("OfferBar").size.y==5 and arena.ui.panel.get_node("WantBar").size.y==5,"compact bars never overlap feedback or footer")
	check(not arena.ui.panel.get_node("Trade_want").get_child(0).has_node("TradeRow_wristwatch"),"purchased valuables are never offered for sale")
	m.rules.accepted=["camera"];var reject:=Trade.simulate(arena.bag,{"medicine":1},{"bandage":1},m.stock,m.needs,m.CONFIG.data.values,m.rules)
	check(not reject.ok,"unsupported offer cannot bypass merchant whitelist")
	arena.ui.back();arena.world_time=20*3600;m.sync(arena.world_time);check(not m.available and not m.open(),"closing window removes access without restocking")
	arena.world_time=6*86400+10*3600;m.sync(arena.world_time);check(m.available and m.stock.medicine==2 and m.rules.budget==300,"next actual visit resets finite stock and budget once")
	m.stock.medicine=0;m.sync(arena.world_time);check(m.stock.medicine==0,"same calendar visit never refills")
	arena.world_time=10*3600;arena.set_phase("field");m.sync(arena.world_time);check(not m.open(),"school scene never offers a merchant remotely")
	arena.current_floor=1;arena.apply_floor()
	check(arena.containers[1].loot.wristwatch==1 and arena.containers[12].loot.commemorative_coin==2 and arena.containers[13].loot.camera==1,"valuable test loot belongs to office, library and archive containers")
	check(not arena.containers[0].loot.has("wristwatch") and not arena.containers[8].loot.has("camera"),"ordinary classroom drawers do not receive precious loot")
	arena.set_phase("home");arena.world_time=7.5*3600;m.available=false;m.sync(arena.world_time);restore_body()
	var elapsed: float=arena.advance_calendar(3600,false,0,true)
	check(is_equal_approx(elapsed,3600) and arena.world_time==8.5*3600 and m.available,"accelerated home calendar processes first-day arrival without interrupting unrelated labor")
	arena.world_time=19.5*3600;restore_body();elapsed=arena.advance_calendar(3600,false,0,true)
	check(is_equal_approx(elapsed,3600) and arena.world_time==20.5*3600 and not m.available,"accelerated home calendar processes departure and removes merchant without stealing work time")
	arena.world_time=9*3600;arena.set_phase("field");m.sync(arena.world_time);restore_body();elapsed=arena.advance_calendar(3*3600)
	check(elapsed==3*3600 and m.available,"button-style elapsed calendar continues while player is away; no forced return or extra trip")
	for id in ["wristwatch","commemorative_coin","camera"]:check(arena.Items.category(id)=="贵重品" and arena.ui.icon(id)!=null,"dedicated valuable category and icon "+id)
	check(not arena.persistence_enabled,"trade work leaves saves off")
	print("TRADE SLICE: ",checks," checks; failed=",failed);arena.free();paused=false;quit(1 if failed else 0)
