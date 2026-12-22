extends RefCounted
const Armor=preload("res://expedition/armor_state.gd")
const Bag=preload("res://expedition/bag.gd")
const Items=preload("res://expedition/items.gd")
var arena
var armor_entry: Dictionary={}
var slots: Array=["","","",""]
var equipped: String:
	get: return str(slots[pack_slot()]) if pack_slot()>=0 else ""
var issue:=""
func pack_slot() -> int:
	for i in range(slots.size()):
		if Items.info(slots[i]).has("pack_bonus"): return i
	return -1
func armor_slot() -> int:
	for i in range(slots.size()):
		if Armor.is_armor(slots[i]):return i
	return -1
func armor_plan(index: int,slot: int=-1) -> Dictionary:
	var selected: Dictionary=arena.bag.entries[index]
	Armor.ensure(selected)
	if selected.armor.current<=0:return {"issue":"护甲耐久为0，请先修补或拆解"}
	var old:=armor_slot()
	if slot<0:slot=old if old>=0 else slots.find("")
	if slot<0 or slot>=slots.size():return {"issue":"没有空闲道具槽"}
	if slots[slot]!="" and slot!=old:return {"issue":"此道具槽已被占用"}
	var probe=Bag.new(arena.bag.columns,arena.bag.rows);probe.entries=arena.bag.entries.duplicate(true);probe.remove(index)
	if old>=0 and probe.add(armor_entry.id,1,-1,armor_entry)>0:return {"issue":"放不下换下的护甲，请腾出2×2空间"}
	return {"issue":"","grid":probe,"slot":slot,"id":selected.id,"armor":selected.duplicate(true)}
func gear_slot(group: String) -> int:
	for i in range(slots.size()):
		if Items.info(slots[i]).get("gear_group","")==group:return i
	return -1
func accepts(id: String) -> bool:
	var info:=Items.info(id)
	return info.has("pack_bonus") or info.has("armor_reduction") or info.has("gear_group")
func gear_plan(index: int,slot: int=-1) -> Dictionary:
	var selected: Dictionary=arena.bag.entries[index]
	var group: String=Items.info(selected.id).gear_group
	var old:=gear_slot(group)
	if slot<0:slot=old if old>=0 else slots.find("")
	if slot<0 or slot>=slots.size():return {"issue":"没有空闲道具槽"}
	if slots[slot]!="" and slot!=old:return {"issue":"此道具槽已被占用"}
	var probe=Bag.new(arena.bag.columns,arena.bag.rows);probe.entries=arena.bag.entries.duplicate(true);probe.remove(index)
	if old>=0 and probe.add(slots[old],1)>0:return {"issue":"放不下换下的装备，请先腾出空间"}
	return {"issue":"","grid":probe,"slot":slot,"id":selected.id,"gear_group":group}
func effect_active(id: String) -> bool:
	var condition: String=Items.info(id).get("aggro_condition","")
	if condition=="moving":return arena.locomotion_moving
	if condition=="night":
		var hour: float=fmod(arena.world_time,86400)/3600
		return hour>=18 or hour<6
	return condition=="always"
func aggro_scale() -> float:
	var result:=1.0
	for id in slots:
		if Items.info(id).has("aggro_reduction") and effect_active(id):result*=1-float(Items.info(id).aggro_reduction)
	return result
func gear_detail(id: String,equipped_now: bool=false) -> String:
	var info:=Items.info(id)
	if not info.has("gear_group"):return ""
	var condition: String={"moving":"实际移动时","night":"夜间18:00–06:00","always":"所有状态"}[info.aggro_condition]
	return "范围−%.0f%%\n%s\n%s" % [float(info.aggro_reduction)*100,condition,"当前生效" if equipped_now and effect_active(id) else "当前条件未满足" if equipped_now else "装备后生效"]
func armor_hit(amount: float) -> float:
	return Armor.hit(armor_entry,amount) if armor_slot()>=0 else amount
func permitted() -> bool: return arena.phase in ["home","field"] and arena.attack_time<0
func resize_plan(id: String,remove_index: int=-1,cell:=Vector2i(-1,-1)) -> Dictionary:
	var bonus:=int(Items.info(id).get("pack_bonus",0))
	var target=Bag.new(4+int(bonus/5),5)
	# Keep every current coordinate. A smaller bag never rearranges or silently drops cargo.
	for i in range(arena.bag.entries.size()):
		var entry: Dictionary=arena.bag.entries[i]
		var quantity:=int(entry.quantity)-(1 if i==remove_index else 0)
		if quantity<=0: continue
		if target.add_at(entry.id,quantity,int(entry.x),int(entry.y),float(entry.get("expires_at",-1)),entry)>0:
			return {"issue":"缩容后物品超界，请先移出超界物品或整理"}
	if equipped!="":
		var rest: int=target.add(equipped,1) if cell==Vector2i(-1,-1) else target.add_at(equipped,1,cell.x,cell.y)
		if rest>0: return {"issue":"放不下换下的背包，请腾出连续2×2空间"}
	return {"grid":target,"id":id,"issue":""}
func plan(index: int,slot: int=-1) -> Dictionary:
	if not permitted(): return {"issue":"当前状态不能更换装备"}
	if index<0 or index>=arena.bag.entries.size(): return {"issue":"物品已变更，请重新选择"}
	var selected: Dictionary=arena.bag.entries[index]
	if Items.info(selected.id).has("gear_group"):return gear_plan(index,slot)
	if Armor.is_armor(selected.id):return armor_plan(index,slot)
	if not Items.info(selected.id).has("pack_bonus"): return {"issue":"这不是可装备的背包"}
	if slot<0:
		slot=pack_slot()
		if slot<0: slot=slots.find("")
	if slot<0 or slot>=slots.size(): return {"issue":"没有空闲道具槽"}
	if slots[slot]!="" and slot!=pack_slot(): return {"issue":"此道具槽已被占用"}
	var result:=resize_plan(selected.id,index); result.slot=slot; return result
func commit(result: Dictionary) -> void:
	arena.bag.columns=result.grid.columns; arena.bag.rows=result.grid.rows; arena.bag.entries=result.grid.entries
	arena.ui.clear_selection(); arena.ui.rebuild()
func equip(index: int,slot: int=-1) -> bool:
	var result:=plan(index,slot); issue=result.issue
	if issue!="": arena.message(issue); return false
	if result.has("gear_group"):
		var previous:=gear_slot(result.gear_group)
		if previous>=0:slots[previous]=""
		slots[result.slot]=result.id;commit(result);return true
	if result.has("armor"):
		var previous:=armor_slot()
		if previous>=0:slots[previous]=""
		slots[result.slot]=result.id;armor_entry=result.armor;commit(result);return true
	var old:=pack_slot()
	if old>=0: slots[old]=""
	slots[result.slot]=result.id; commit(result)
	arena.message("已装备"+Items.info(equipped).name+" · 基础20格 + 扩容%d格" % int(Items.info(equipped).pack_bonus))
	return true
func unequip_plan(cell:=Vector2i(-1,-1),slot: int=-1) -> Dictionary:
	if slot>=0 and slot<slots.size() and Items.info(slots[slot]).has("gear_group"):
		if not permitted():return {"issue":"当前状态不能更换装备"}
		var probe=Bag.new(arena.bag.columns,arena.bag.rows);probe.entries=arena.bag.entries.duplicate(true)
		var rest: int=probe.add(slots[slot],1) if cell==Vector2i(-1,-1) else probe.add_at(slots[slot],1,cell.x,cell.y)
		return {"issue":"背包装不下装备"} if rest>0 else {"issue":"","grid":probe,"gear_slot":slot}
	if slot>=0 and slot==armor_slot():
		if not permitted():return {"issue":"当前状态不能更换护甲"}
		var probe=Bag.new(arena.bag.columns,arena.bag.rows);probe.entries=arena.bag.entries.duplicate(true)
		var rest: int=probe.add(armor_entry.id,1,-1,armor_entry) if cell==Vector2i(-1,-1) else probe.add_at(armor_entry.id,1,cell.x,cell.y,-1,armor_entry)
		return {"issue":"背包装不下护甲"} if rest>0 else {"issue":"","grid":probe,"armor_slot":slot}
	if not permitted() or equipped=="": return {"issue":"当前没有可卸下的背包"}
	return resize_plan("",-1,cell)
func unequip(cell:=Vector2i(-1,-1),slot: int=-1) -> bool:
	var result:=unequip_plan(cell,slot); issue=result.issue
	if issue!="": arena.message(issue); return false
	if result.has("gear_slot"):
		slots[result.gear_slot]="";commit(result);return true
	if result.has("armor_slot"):
		slots[result.armor_slot]="";armor_entry={};commit(result);return true
	slots[pack_slot()]=""; commit(result); arena.message("背包已收入物品栏 · 恢复基础20格"); return true
func move(source: int,target: int) -> bool:
	if not permitted() or (source<0 or source>=slots.size() or slots[source]=="") or target<0 or target>=slots.size() or source==target or slots[target]!="": return false
	slots[target]=slots[source]; slots[source]=""; arena.ui.clear_selection(); arena.ui.rebuild(); return true
