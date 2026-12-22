extends "res://expedition/home_merchant.gd"
const MARKET=preload("res://expedition/data/black_market.json")
var logistics
var station_id:=""
var platform_id:=""
var refreshed_at:=-1.0
var market_revision:=0
var draft_market_revision:=-1
var source_snapshot: Array=[]
func _ready():pass # Reuse draft gestures, not the travelling merchant's world entity.
func values() -> Dictionary:return MARKET.data.values
func sync(now: float, _announce:=false) -> bool:
	if refreshed_at<0:
		for station in arena.home_site.stations.values():
			if station.get("kind","")=="network_station" and logistics.live(station.id) and arena.power.powered(station.id):
				refreshed_at=now;stock=MARKET.data.stock.duplicate(true);market_revision+=1;break
		if refreshed_at<0:return false
	if now>=refreshed_at+float(MARKET.data.refresh_days)*86400:
		refreshed_at+=floorf((now-refreshed_at)/(float(MARKET.data.refresh_days)*86400))*float(MARKET.data.refresh_days)*86400
		stock=MARKET.data.stock.duplicate(true);market_revision+=1
	return false
func open_at(id: String) -> bool:
	if not logistics.accessible(id):return false
	arena.power.dispatch(arena.world_time)
	if not arena.power.powered(id):arena.message("基站缺电或已关闭");return false
	station_id=id
	if refreshed_at<0:refreshed_at=arena.world_time;stock=MARKET.data.stock.duplicate(true);market_revision+=1
	sync(arena.world_time);clear();draft_market_revision=market_revision;source_snapshot=arena.bag.entries.duplicate(true)
	rules={"buy_factor":float(MARKET.data.buy_factor),"sell_factor":float(MARKET.data.sell_factor),"accepted":arena.Items.DATA.data.keys(),"sellable":MARKET.data.stock.keys()}
	available=true;platform_id=""
	for pid in logistics.platforms:
		if logistics.ready_issue(pid)=="":platform_id=pid;break
	arena.stop_sleep();arena.stop_leisure();arena.cancel_command();arena.ui.page="blackmarket";arena.ui.menu_open=true;notice="选择配送无人机；货物返航后在平台领取。";arena.ui.rebuild();return true
func quote() -> Dictionary:
	if not logistics.accessible(station_id) or not arena.power.powered(station_id):return {"ok":false,"reason":"基站不可用或缺电"}
	if draft_market_revision!=market_revision:return {"ok":false,"reason":"商货已刷新，请重新打开交易"}
	if source_snapshot!=arena.bag.entries:return {"ok":false,"reason":"背包已变化，请重新打开交易"}
	var reason: String=logistics.ready_issue(platform_id)
	if reason!="":return {"ok":false,"reason":reason}
	if not sync_offer_grid():return {"ok":false,"reason":"待交换区放不下"}
	var cargo=logistics.platforms[platform_id].cargo;var outgoing=arena.Bag.new(cargo.columns,cargo.rows)
	var payment=arena.Bag.new(arena.bag.columns,arena.bag.rows);payment.entries=arena.bag.entries.duplicate(true)
	var slots: Dictionary=active_slots()
	var remaining: Dictionary=offered.duplicate(true)
	for i in range(payment.entries.size()-1,-1,-1):
		var e: Dictionary=payment.entries[i];var take: int=mini(int(remaining.get(e.id,0)),int(slots.get(i,0)) if not slots.is_empty() else int(e.quantity))
		if take<=0:continue
		if outgoing.add(e.id,take,float(e.get("expires_at",-1)),e)>0:return {"ok":false,"reason":"支付物装不下去程货舱"}
		payment.remove(i,take);remaining[e.id]-=take
	for id in remaining:
		if int(remaining[id])!=0:return {"ok":false,"reason":"支付物已变化"}
	# Reuse the established quote/state validation on the actual outgoing cargo, not the full player bag.
	var result: Dictionary=Trade.simulate(outgoing,offered,wanted,stock,{},values(),rules,{},stock_states)
	if not result.ok:
		if result.reason=="交换后背包装不下":result.reason="商品装不下返程货舱"
		return result
	result.payment=payment.entries.duplicate(true);return result
func commit() -> bool:
	sync(arena.world_time);arena.power.dispatch(arena.world_time)
	var result:=quote()
	if not result.ok:notice=result.reason;arena.ui.rebuild();return false
	var p: Dictionary=logistics.platforms[platform_id]
	# All simulations succeeded. No signal, yield or calendar advancement inside this commit.
	arena.bag.entries=result.payment.duplicate(true)
	for id in wanted:stock[id]-=int(wanted[id])
	p.machine.drone.charge_seconds=0.0;p.charging=false
	p.order={"arrival":arena.world_time+float(MARKET.data.flight_seconds),"cargo":result.layout.duplicate(true)}
	clear();source_snapshot=arena.bag.entries.duplicate(true);notice="无人机已起飞，返航后到平台取货。";arena.ui.rebuild();return true
