extends Node
const CONFIG=preload("res://expedition/data/home_merchant.json")
const Trade=preload("res://systems/trade_transaction.gd")
const Raids=preload("res://systems/raid_schedule.gd")
var arena
var visit:=-1
var stock: Dictionary={}
var stock_states: Dictionary={}
var needs: Dictionary={}
var rules: Dictionary={}
var offered: Dictionary={}
var wanted: Dictionary={}
var available:=false
var scrolls: Dictionary={"offer":0,"want":0}
var notice:="选择物品凑单；多给的部分不会找零。"
var offer_grid=preload("res://expedition/bag.gd").new(6,6)
var draft_revision:=0
var reserved_slots: Dictionary={}
var inspected:=""
func values() -> Dictionary:return CONFIG.data.values
func inspect_item(id: String):inspected=id;arena.ui.rebuild()
func slot_totals(slots: Dictionary) -> Dictionary:
	var totals: Dictionary={}
	for index in slots:
		if index<0 or index>=arena.bag.entries.size():return {}
		var id: String=arena.bag.entries[index].id;totals[id]=int(totals.get(id,0))+int(slots[index])
	return totals
func active_slots() -> Dictionary:return reserved_slots if slot_totals(reserved_slots)==offered else {}
func preview_bag():
	var result=arena.Bag.new(arena.bag.columns,arena.bag.rows)
	var remaining: Dictionary=offered.duplicate()
	var slots:=active_slots()
	# Grid gestures reserve the selected physical stack. Legacy aggregate callers
	# retain reverse removal order, matching the transaction model's fallback.
	for i in range(arena.bag.entries.size()-1,-1,-1):
		var entry: Dictionary=arena.bag.entries[i].duplicate(true)
		var reserved:=int(slots.get(i,0)) if not slots.is_empty() else mini(int(entry.quantity),int(remaining.get(entry.id,0)))
		remaining[entry.id]=int(remaining.get(entry.id,0))-reserved;entry.quantity-=reserved
		if entry.quantity>0:result.entries.push_front(entry)
	return result
func sync_offer_grid() -> bool:
	if offer_grid.totals()==offered:return true
	var probe=arena.Bag.new(6,6)
	var remaining: Dictionary=offered.duplicate();var slots:=active_slots()
	for i in range(arena.bag.entries.size()-1,-1,-1):
		var entry: Dictionary=arena.bag.entries[i];var amount: int=mini(int(remaining.get(entry.id,0)),int(slots.get(i,0)) if not slots.is_empty() else int(entry.quantity))
		if amount>0:
			if probe.add(entry.id,amount,-1,entry)>0:return false
			remaining[entry.id]-=amount
	offer_grid.restore(probe.entries);return true
func draft_inventory(source: String):
	sync_offer_grid()
	return preview_bag() if source=="bag" else offer_grid
func draft_plan(source: String,index: int,quantity: int,cell:=Vector2i(-1,-1)) -> Dictionary:
	if source not in ["bag","offer"] or quantity<=0:return {"ok":false}
	var origin=draft_inventory(source)
	if index<0 or index>=origin.entries.size():return {"ok":false}
	var entry: Dictionary=origin.entries[index]
	if quantity>int(entry.quantity):return {"ok":false}
	if source=="bag" and entry.id not in rules.get("accepted",[]):return {"ok":false,"reason":"行商不收这种物品"}
	var probe=arena.Bag.new(6,6);probe.restore(offer_grid.entries.duplicate(true))
	var slots: Dictionary=active_slots().duplicate()
	if source=="offer":
		probe.remove(index,quantity)
		var left:=quantity;var indices: Array=slots.keys();indices.sort();indices.reverse()
		for key in indices:
			if arena.bag.entries[key].id!=entry.id or not arena.Bag.Filter.same(arena.bag.entries[key],entry):continue
			var take:=mini(left,int(slots[key]));slots[key]-=take;left-=take
			if slots[key]==0:slots.erase(key)
	else:
		var left: int=probe.add(entry.id,quantity,-1,entry) if cell==Vector2i(-1,-1) else probe.add_at(entry.id,quantity,cell.x,cell.y,-1,entry)
		if left>0:return {"ok":false,"reason":"待交换区放不下，请调整位置或数量"}
		var key: int=-1
		for i in range(arena.bag.entries.size()):
			var original: Dictionary=arena.bag.entries[i]
			if original.id==entry.id and original.x==entry.x and original.y==entry.y:key=i;break
		if key<0:return {"ok":false}
		slots[key]=int(slots.get(key,0))+quantity
	return {"ok":true,"entries":probe.entries.duplicate(true),"slots":slots}
func move_draft(source: String,index: int,quantity: int,cell:=Vector2i(-1,-1),expected_revision: int=-1) -> bool:
	if expected_revision>=0 and expected_revision!=draft_revision:return false
	inspected=""
	var plan:=draft_plan(source,index,quantity,cell)
	if not plan.ok:
		notice=plan.get("reason","物品已变化，请重新选择");arena.ui.rebuild();return false
	offer_grid.restore(plan.entries);offered=offer_grid.totals();reserved_slots=plan.slots;draft_revision+=1
	inspected=""
	notice="确认前仅为预选；取消会全部返回。";arena.ui.rebuild();return true
func _ready():
	var home=arena.home_site;var previous=home.current_root;home.current_root=home.levels[0]
	home.add_station("merchant","行商货摊",Vector2(768,1188),Rect2(736,1164,64,24),"res://expedition/art/home/merchant-stall-runtime-v1.png",Vector2(64,50),0)
	home.stations.merchant.enabled=false;home.add_body(home.stations.merchant.foot,0);home.bodies.back().set_meta("merchant",true);home.bodies.back().collision_layer=0
	home.current_root=previous;sync(arena.world_time)
func eligible_day(day: int) -> bool:
	if day<int(CONFIG.data.first_day) or (day-int(CONFIG.data.first_day))%int(CONFIG.data.interval_days)!=0:return false
	var first: int=int(Raids.FIRST/86400)+1
	if day>=first-2:
		var raid_day: int=first+maxi(0,ceili((day-first)/float(Raids.INTERVAL/86400)))*int(Raids.INTERVAL/86400)
		if day>=raid_day-2 and day<=raid_day:return false
	return true
func arrival_hour(day: int) -> float:
	return float(CONFIG.data.get("first_day_arrival_hour",CONFIG.data.arrival_hour)) if day==int(CONFIG.data.first_day) else float(CONFIG.data.arrival_hour)
func window_at(now: float) -> int:
	var day:=floori(now/86400)+1;var hour:=fmod(now,86400)/3600
	return day if eligible_day(day) and hour>=arrival_hour(day) and hour<CONFIG.data.departure_hour else -1
func next_boundary(now: float,limit: float) -> float:
	var day:=floori(now/86400)+1;var result:=limit
	# Only scan calendar days actually crossed, with a modest bound for future callers.
	for candidate in range(day,mini(day+32,floori(limit/86400)+2)):
		if not eligible_day(candidate):continue
		for hour in [arrival_hour(candidate),CONFIG.data.departure_hour]:
			var event: float=(candidate-1)*86400+float(hour)*3600
			if event>now+0.000001:result=minf(result,event)
	return result
func sync(now: float,announce:=false) -> bool:
	var day:=window_at(now);var was:=available;available=day>=0
	if available and visit!=day:
		visit=day;stock=CONFIG.data.stock.duplicate(true);stock_states.clear();needs.clear()
		rules={"buy_factor":CONFIG.data.buy_factor,"sell_factor":CONFIG.data.sell_factor,"budget":CONFIG.data.budget,"accepted":CONFIG.data.accepted.duplicate(),"sellable":CONFIG.data.stock.keys()}
		clear()
	if not available:clear()
	if arena!=null and arena.home_site!=null and arena.home_site.stations.has("merchant"):
		var station: Dictionary=arena.home_site.stations.merchant
		station.sprite.visible=available;station.label.visible=available;station.enabled=available
		for body in arena.home_site.bodies:
			if body.has_meta("merchant"):body.collision_layer=1 if available and arena.phase=="home" and arena.home_site.level==0 else 0
		if was!=available:arena.home_site.refresh()
	if announce and was!=available and arena!=null and arena.phase=="home":arena.message("行商已在院门内摆摊，停留到20:00" if available else "行商已离开，下次来访再交易")
	return was!=available
func open() -> bool:
	sync(arena.world_time)
	if not available or not arena.home_site.accessible("merchant"):return false
	arena.stop_sleep();arena.cancel_command();clear();scrolls={"offer":0,"want":0};notice="右键或拖拽放入待交换区；右侧选择带回物品。"
	arena.ui.page="trade";arena.ui.menu_open=true;arena.ui.rebuild();return true
func clear():offered.clear();wanted.clear();offer_grid.entries.clear();reserved_slots.clear();inspected="";draft_revision+=1
func change(side: String,id: String,delta: int):
	var list: Dictionary=offered if side=="offer" else wanted
	var maximum: int=arena.bag.count(id) if side=="offer" else int(stock.get(id,0))
	var amount:=clampi(int(list.get(id,0))+delta,0,maximum)
	if amount==0:list.erase(id)
	else:list[id]=amount
	draft_revision+=1;sync_offer_grid()
	inspected=""
	notice="选择物品凑单；多给的部分不会找零。";arena.ui.rebuild()
func quote() -> Dictionary:
	if not sync_offer_grid():return {"ok":false,"reason":"待交换区放不下"}
	return Trade.simulate(arena.bag,offered,wanted,stock,needs,CONFIG.data.values,rules,active_slots(),stock_states)
func commit() -> bool:
	# Location, window and all inventory are checked again at confirmation.
	sync(arena.world_time)
	if not available or arena.phase!="home" or not arena.home_site.accessible("merchant"):return false
	if not sync_offer_grid():notice="待交换区放不下";arena.ui.rebuild();return false
	var result:=Trade.exchange(arena.bag,offered,wanted,stock,needs,CONFIG.data.values,rules,active_slots(),stock_states)
	if not result.ok:notice=result.reason;arena.ui.rebuild();return false
	clear();notice="交换完成，物品已放入背包。";arena.ui.rebuild();return true
