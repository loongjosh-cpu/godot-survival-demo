extends "res://expedition/bag.gd"
# Quantity is stored once. `locked` is a reservation inside the same stack.
func available(entry: Dictionary) -> int:
	return int(entry.quantity)-int(entry.get("locked",0))
func count(id: String) -> int:
	var total := 0
	for entry in entries:
		if entry.id == id: total += available(entry)
	return total
func totals() -> Dictionary:
	var result := {}
	for entry in entries:
		if available(entry)>0: result[entry.id] = int(result.get(entry.id,0))+available(entry)
	return result
func remove(index: int, quantity: int = 1) -> void:
	if quantity<=0 or index<0 or index>=entries.size(): return
	super.remove(index,mini(quantity,available(entries[index])))
func move_entry(index: int, x: int, y: int) -> bool:
	if index<0 or index>=entries.size() or int(entries[index].get("locked",0))>0: return false
	return super.move_entry(index,x,y)
func drag_entry(index: int, x: int, y: int, quantity: int = -1) -> bool:
	if index<0 or index>=entries.size(): return false
	var amount := available(entries[index]) if quantity<0 else mini(quantity,available(entries[index]))
	if amount<=0: return false
	return super.drag_entry(index,x,y,amount)
func lock_materials(inputs: Dictionary) -> bool:
	for id in inputs:
		if count(id)<int(inputs[id]): return false
	for id in inputs:
		var remaining := int(inputs[id])
		for entry in entries:
			if entry.id != id: continue
			var take := mini(remaining,available(entry))
			entry.locked = int(entry.get("locked",0))+take; remaining -= take
			if remaining==0: break
	return true
func release_locked(consume := false) -> void:
	for i in range(entries.size()-1,-1,-1):
		var amount := int(entries[i].get("locked",0))
		entries[i].erase("locked")
		if consume and amount>0: super.remove(i,amount)
func organize() -> bool:
	# Locked footprints stay put; only free stacks are repacked around them.
	var before := entries.duplicate(true)
	var movable := {}
	var fixed: Array = []
	for entry in entries:
		if int(entry.get("locked",0))>0 or Armor.is_armor(entry.id) or entry.id=="filter_module": fixed.append(entry)
		else: movable[entry.id] = int(movable.get(entry.id,0))+int(entry.quantity)
	entries = fixed
	for id in movable:
		if add(id,int(movable[id]),expiry_for_entries(before,id))>0: entries=before; return false
	return true
