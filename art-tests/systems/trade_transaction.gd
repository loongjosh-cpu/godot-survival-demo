extends RefCounted
const Bag = preload("res://expedition/bag.gd")
# Values are internal designer data, never currency shown to the player.
static func buy_value(id: String, amount: int, values: Dictionary, needs: Dictionary, rules: Dictionary={}) -> float:
	if rules.has("buy_factor"):return roundi(float(values.get(id,0))*amount*float(rules.buy_factor)*1000)/1000.0
	var preferred := clampi(int(needs.get(id,0)),0,amount)
	return roundi(float(values.get(id,0))*(preferred*1.1+(amount-preferred)*0.6)*1000)/1000.0

static func sell_value(id: String, amount: int, values: Dictionary, rules: Dictionary={}) -> float:
	return roundi(float(values.get(id,0))*amount*float(rules.get("sell_factor",1.1))*1000)/1000.0

# The same physical stacks and FIFO merchant entries drive preview and commit.
static func offered_servings(bag,offered: Dictionary,slots: Dictionary={}) -> Array:
	var result: Array=[];var remaining: int=int(offered.get("canteen",0))
	for i in range(bag.entries.size()-1,-1,-1):
		var entry: Dictionary=bag.entries[i]
		if entry.id!="canteen" or remaining<=0:continue
		var take:=mini(remaining,int(slots.get(i,0)) if not slots.is_empty() else int(entry.quantity))
		for j in range(take):result.append(Bag.Canteen.servings(entry))
		remaining-=take
	return result
static func offered_value(bag,offered: Dictionary,values: Dictionary,needs: Dictionary,rules: Dictionary={},slots: Dictionary={}) -> float:
	var total:=0.0
	for id in offered:total+=buy_value(id,int(offered[id]),values,needs,rules)
	var units:=offered_servings(bag,offered,slots)
	for i in range(units.size()):
		total+=buy_value("canteen",1,{"canteen":int(units[i])*float(values.get("water",0))},{"canteen":maxi(0,int(needs.get("canteen",0))-i)},rules)
	return roundi(total*1000)/1000.0
static func wanted_value(wanted: Dictionary,values: Dictionary,rules: Dictionary={},stock_states: Dictionary={}) -> float:
	var total:=0.0
	for id in wanted:total+=sell_value(id,int(wanted[id]),values,rules)
	var states: Array=stock_states.get("canteen",[])
	for i in range(int(wanted.get("canteen",0))):
		var amount:=Bag.Canteen.servings({"water_servings":states[i] if i<states.size() else 0})
		total+=sell_value("canteen",1,{"canteen":amount*float(values.get("water",0))},rules)
	return roundi(total*1000)/1000.0

static func simulate(bag, offered: Dictionary, wanted: Dictionary, stock: Dictionary, needs: Dictionary, values: Dictionary, rules: Dictionary={}, slots: Dictionary={},stock_states: Dictionary={}) -> Dictionary:
	var outgoing_value := 0.0
	var incoming_value := 0.0
	var probe = Bag.new(bag.columns,bag.rows)
	if not probe.restore(bag.entries.duplicate(true)): return {"ok":false,"reason":"库存数据无效"}
	for id in offered:
		var amount := int(offered[id])
		if float(offered[id])!=amount or amount <= 0 or float(values.get(id,0))<=0 or probe.count(id) < amount: return {"ok":false,"reason":"交出物品不足或数量无效"}
		if rules.has("accepted") and id not in rules.accepted:return {"ok":false,"reason":"行商不收这种物品"}
	if not slots.is_empty():
		var totals: Dictionary={};var indices: Array=slots.keys();indices.sort();indices.reverse()
		for index in indices:
			if not index is int or index<0 or index>=bag.entries.size() or float(slots[index])!=int(slots[index]) or int(slots[index])<=0 or int(slots[index])>int(bag.entries[index].quantity):return {"ok":false,"reason":"预选物品已变化"}
			var id: String=bag.entries[index].id;totals[id]=int(totals.get(id,0))+int(slots[index])
		if totals!=offered:return {"ok":false,"reason":"预选数量不一致"}
		for index in indices:probe.remove(index,int(slots[index]))
	else:
		for id in offered:
			var amount:=int(offered[id])
			for i in range(probe.entries.size()-1,-1,-1):
				if probe.entries[i].id != id: continue
				var take := mini(amount,int(probe.entries[i].quantity)); probe.remove(i,take); amount -= take
	outgoing_value=offered_value(bag,offered,values,needs,rules,slots)
	for id in wanted:
		var amount := int(wanted[id])
		if float(wanted[id])!=amount or amount <= 0 or float(values.get(id,0))<=0 or int(stock.get(id,0)) < amount or Bag.Items.info(id).is_empty(): return {"ok":false,"reason":"商人库存不足或数量无效"}
		if rules.has("sellable") and id not in rules.sellable:return {"ok":false,"reason":"该物品不在售卖清单"}
		if id in ["filter_module","canteen","extinguisher"]:
			var states: Array=stock_states.get(id,[])
			for i in range(amount):
				var field: String="filter_uses" if id=="filter_module" else "extinguisher_uses" if id=="extinguisher" else "water_servings"
				var initial: int=10 if id=="filter_module" else Bag.FireItem.maximum() if id=="extinguisher" else 0
				var state: Dictionary={field:states[i] if i<states.size() else initial}
				if id=="extinguisher" and not Bag.FireItem.valid({"id":id,"extinguisher_uses":state[field]}):return {"ok":false,"reason":"商货喷射量数据无效"}
				if id=="canteen" and not Bag.Canteen.valid({"id":id,"water_servings":state[field]}):return {"ok":false,"reason":"商货水量数据无效"}
				if probe.add(id,1,-1,state)>0:return {"ok":false,"reason":"交换后背包装不下"}
		elif probe.add(id,amount) > 0: return {"ok":false,"reason":"交换后背包装不下"}
	incoming_value=wanted_value(wanted,values,rules,stock_states)
	if offered.is_empty() or wanted.is_empty(): return {"ok":false,"reason":"请选择交换物品"}
	if roundi(outgoing_value*1000)<roundi(incoming_value*1000): return {"ok":false,"reason":"交换价值不足"}
	if rules.has("budget") and roundi(outgoing_value*1000)>roundi(float(rules.budget)*1000):return {"ok":false,"reason":"行商本次收购额度不足，请减少交出物品"}
	return {"ok":true,"layout":probe.entries.duplicate(true),"offered":offered.duplicate(),"wanted":wanted.duplicate(),"offered_value":outgoing_value,"wanted_value":incoming_value}

static func exchange(bag, offered: Dictionary, wanted: Dictionary, stock: Dictionary, needs: Dictionary, values: Dictionary, rules: Dictionary={}, slots: Dictionary={},stock_states: Dictionary={}) -> Dictionary:
	# Revalidate at commit time. Preview data is never trusted as a reservation.
	var result := simulate(bag,offered,wanted,stock,needs,values,rules,slots,stock_states)
	if not result.ok: return result
	for kind in ["filter_module","canteen","extinguisher"]:
		var states: Array=stock_states.get(kind,[]).duplicate()
		while states.size()<int(stock.get(kind,0)):states.append(10 if kind=="filter_module" else Bag.FireItem.maximum() if kind=="extinguisher" else 0)
		for i in range(int(wanted.get(kind,0))):states.pop_front()
		var remaining: int=offered.get(kind,0)
		for i in range(bag.entries.size()-1,-1,-1):
			var entry: Dictionary=bag.entries[i]
			if entry.id!=kind:continue
			var amount: int=mini(remaining,int(slots.get(i,0)) if not slots.is_empty() else int(entry.quantity))
			for j in range(amount):states.append(Bag.Filter.uses(entry) if kind=="filter_module" else Bag.FireItem.uses(entry) if kind=="extinguisher" else Bag.Canteen.servings(entry))
			remaining-=amount
		stock_states[kind]=states
	bag.restore(result.layout)
	for id in wanted: stock[id] = int(stock[id])-int(wanted[id])
	for id in offered:
		stock[id] = int(stock.get(id,0))+int(offered[id])
		needs[id] = maxi(0,int(needs.get(id,0))-int(offered[id]))
	if rules.has("budget"):rules.budget=(roundi(float(rules.budget)*1000)-roundi(result.offered_value*1000))/1000.0
	return result
