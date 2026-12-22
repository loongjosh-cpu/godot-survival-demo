extends "res://expedition/verify_canteen.gd"
func verify():
	await setup();arena.raids.enabled=false
	var values: Dictionary=arena.merchant.CONFIG.data.values;var rules={"buy_factor":.7,"sell_factor":1.2}
	check(values.canteen==12 and values.water==3,"delegated empty canteen and existing clean-water base values")
	for amount in range(6):
		var pack=arena.Bag.new(4,5);pack.add("canteen",1,-1,{"water_servings":amount})
		var buy: float=Trade.offered_value(pack,{"canteen":1},values,{},rules,{0:1})
		var sell: float=Trade.wanted_value({"canteen":1},values,rules,{"canteen":[amount]})
		check(is_equal_approx(buy,(12+3*amount)*.7) and is_equal_approx(sell,(12+3*amount)*1.2),"per-state quotation at "+str(amount)+" servings")
		check(is_equal_approx(buy,Trade.buy_value("canteen",1,values,{},rules)+Trade.buy_value("water",amount,values,{},rules)),"decanting does not create extra buy value "+str(amount))
		check(sell>buy,"round trip has no resale profit at "+str(amount))
	var pack=arena.Bag.new(4,5);pack.add("canteen",1,-1,{"water_servings":0});pack.add("canteen",1,-1,{"water_servings":5})
	check(is_equal_approx(Trade.offered_value(pack,{"canteen":1},values,{},rules,{0:1}),8.4) and is_equal_approx(Trade.offered_value(pack,{"canteen":1},values,{},rules,{1:1}),18.9),"physical selection prices empty and full canteens separately")
	check(is_equal_approx(Trade.offered_value(pack,{"canteen":1},values,{},rules),18.9),"aggregate fallback prices same reverse-removal physical canteen")
	var stock={"water":5};var needs: Dictionary={};var states: Dictionary={};var budget={"buy_factor":.7,"sell_factor":1.2,"budget":17.0}
	var before: String=JSON.stringify([pack.entries,stock,states,budget])
	var result: Dictionary=Trade.exchange(pack,{"canteen":1},{"water":1},stock,needs,values,budget,{1:1},states)
	check(not result.ok and JSON.stringify([pack.entries,stock,states,budget])==before,"budget sees water-inclusive quote and rejection preserves everything")
	result=Trade.exchange(pack,{"canteen":1},{"water":1},stock,needs,values,budget,{0:1},states)
	check(result.ok and is_equal_approx(budget.budget,8.6) and states.canteen==[0],"budget and merchant state commit exact selected empty canteen")
	# Exercise the actual merchant without changing production stock quantities.
	var m=arena.merchant;arena.player.position=Vector2(768,1216);arena.bag.entries.clear();arena.bag.add("canteen",1,-1,{"water_servings":0});arena.bag.add("canteen",1,-1,{"water_servings":5});arena.bag.add("wristwatch",1);arena.bag.add("commemorative_coin",1)
	check(m.open() and m.rules.accepted.has("canteen") and m.rules.sellable.has("canteen") and int(m.stock.get("canteen",0))==0,"real merchant accepts canteens with no invented fresh stock")
	check(m.move_draft("bag",0,1),"empty canteen enters actual draft")
	m.change("want","water",1);await process_frame
	check(is_equal_approx(m.quote().offered_value,8.4) and is_equal_approx(arena.ui.panel.get_node("OfferBar").value,8.4),"live quote and comparison bar agree on empty canteen")
	check(m.commit() and m.stock.canteen==1 and m.stock_states.canteen==[0],"actual empty sale becomes one unchanged merchant item")
	check(m.move_draft("bag",index(),1),"filled canteen enters actual draft")
	m.change("want","water",1);await process_frame
	check(is_equal_approx(m.quote().offered_value,18.9) and is_equal_approx(arena.ui.panel.get_node("OfferBar").value,18.9),"live quote and comparison bar agree on full canteen")
	check(m.commit() and m.stock.canteen==2 and m.stock_states.canteen==[0,5],"actual full sale preserves FIFO merchant water states")
	var row=arena.ui.panel.get_node("Trade_want").get_child(0).get_node("TradeRow_canteen").get_child(0)
	check(row.get_node("NextCanteenWater").text.contains("0/5"),"merchant row discloses next canteen water amount")
	for wanted in ["wristwatch","commemorative_coin"]:
		var draft=m.draft_inventory("bag")
		for i in range(draft.entries.size()):
			if draft.entries[i].id==wanted:m.move_draft("bag",i,1);break
	m.change("want","canteen",1);await process_frame
	row=arena.ui.panel.get_node("Trade_want").get_child(0).get_node("TradeRow_canteen").get_child(0)
	check(row.get_node("NextCanteenWater").text.contains("5/5") and is_equal_approx(m.quote().wanted_value,14.4),"FIFO first empty quote and next full stock disclosure stay aligned")
	m.change("want","canteen",1);await process_frame
	check(is_equal_approx(m.quote().wanted_value,46.8) and is_equal_approx(arena.ui.panel.get_node("WantBar").value,46.8),"mixed-state buyback comparison bar totals both physical items")
	check(m.commit() and arena.bag.count("canteen")==2 and m.stock_states.canteen.is_empty(),"actual mixed-state buyback commits two original canteens")
	var water: Array=[]
	for e in arena.bag.entries:
		if e.id=="canteen":water.append(Canteen.State.servings(e))
	water.sort();check(water==[0,5],"buyback never refills empty canteen or loses full contents")
	check(not arena.persistence_enabled,"quote update preserves test save policy")
	arena.free();paused=false;await process_frame;print("CANTEEN QUOTE: ",checks," checks; failed=",failed);quit(1 if failed else 0)
