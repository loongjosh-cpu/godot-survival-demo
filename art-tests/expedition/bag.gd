extends RefCounted

const Armor=preload("res://expedition/armor_state.gd")
const Drone=preload("res://expedition/drone_state.gd")
const FireItem=preload("res://expedition/fire_item_state.gd")
const Canteen=preload("res://expedition/canteen_state.gd")
const Filter=preload("res://expedition/filter_state.gd")
const Items = preload("res://expedition/items.gd")
const COLUMNS := 4
const ROWS := 5
static var calendar := 28800.0
var entries: Array = []
var columns := 4
var rows := 5
func _init(width := 4, height := 5):
	columns = width; rows = height
func totals() -> Dictionary:
	var result: Dictionary = {}
	for entry in entries: result[entry.id] = int(result.get(entry.id,0)) + int(entry.quantity)
	return result
func accepts(_id: String) -> bool:return true

func fits(id: String, x: int, y: int, ignore: int = -1) -> bool:
	var size: Vector2i = Items.info(id).size
	if x < 0 or y < 0 or x + size.x > columns or y + size.y > rows: return false
	var rect := Rect2i(x, y, size.x, size.y)
	for i in range(entries.size()):
		if i == ignore: continue
		var entry: Dictionary = entries[i]
		var other: Vector2i = Items.info(entry.id).size
		if rect.intersects(Rect2i(int(entry.x), int(entry.y), other.x, other.y)): return false
	return true

func move_entry(index: int, x: int, y: int) -> bool:
	if index < 0 or index >= entries.size() or not fits(entries[index].id, x, y, index): return false
	entries[index].x = x; entries[index].y = y
	return true

func drag_entry(index: int, x: int, y: int, quantity: int = -1) -> bool:
	if index < 0 or index >= entries.size(): return false
	var source: Dictionary = entries[index]
	var amount := int(source.quantity) if quantity < 0 else mini(quantity, int(source.quantity))
	if amount <= 0: return false
	for i in range(entries.size()):
		var target: Dictionary = entries[i]
		var size: Vector2i = Items.info(target.id).size
		if not Rect2i(int(target.x), int(target.y), size.x, size.y).has_point(Vector2i(x,y)): continue
		if i == index or target.id != source.id or not Filter.same(source,target): return false
		var moved := mini(amount, int(Items.info(target.id).stack) - int(target.quantity))
		if moved <= 0: return false
		target.quantity = int(target.quantity) + moved
		inherit_expiry(target,float(source.get("expires_at",0)))
		remove(index, moved)
		return true
	if amount == int(source.quantity): return move_entry(index,x,y)
	if not fits(source.id,x,y): return false
	var split: Dictionary=source.duplicate(true); split.erase("locked"); split.quantity=amount; split.x=x; split.y=y
	entries.append(split)
	remove(index,amount)
	return true

func add_at(id: String, quantity: int, x: int, y: int, expires_at := -1.0, state: Dictionary={}) -> int:
	expires_at=expiry(id,expires_at)
	if quantity <= 0 or Items.info(id).is_empty(): return quantity
	for entry in entries:
		var size: Vector2i = Items.info(entry.id).size
		if Rect2i(int(entry.x), int(entry.y), size.x, size.y).has_point(Vector2i(x, y)):
			if entry.id != id or not Filter.same(entry,state): return quantity
			var amount := mini(quantity, int(Items.info(id).stack) - int(entry.quantity))
			entry.quantity = int(entry.quantity) + amount
			if amount>0: inherit_expiry(entry,expires_at)
			return quantity - amount
	if not fits(id, x, y): return quantity
	var amount := mini(quantity, int(Items.info(id).stack))
	entries.append({"id":id, "quantity":amount, "x":x, "y":y})
	inherit_expiry(entries.back(),expires_at)
	inherit_state(entries.back(),state)
	return quantity - amount

func organize() -> bool:
	var before: Array = entries.duplicate(true)
	var totals: Dictionary = {}
	for entry in entries:
		if not Armor.is_armor(entry.id) and entry.id not in ["drone","filter_module","canteen","extinguisher"]:totals[entry.id] = int(totals.get(entry.id, 0)) + int(entry.quantity)
	var ids: Array = totals.keys()
	ids.sort_custom(func(a, b):
		var sa: Vector2i = Items.info(a).size
		var sb: Vector2i = Items.info(b).size
		if sa.x * sa.y != sb.x * sb.y: return sa.x * sa.y > sb.x * sb.y
		return Items.IDS.find(a) < Items.IDS.find(b))
	entries = []
	for entry in before:
		if (Armor.is_armor(entry.id) or entry.id in ["drone","filter_module","canteen","extinguisher"]) and add(entry.id,int(entry.quantity),-1,entry)>0:entries=before;return false
	for id in ids:
		if add(id, totals[id],expiry_for_entries(before,id)) > 0:
			entries = before
			return false
	return true

func add(id: String, quantity: int, expires_at := -1.0, state: Dictionary={}) -> int:
	expires_at=expiry(id,expires_at)
	if Items.info(id).is_empty() or quantity <= 0: return quantity
	var limit: int = Items.info(id).stack
	for entry in entries:
		if entry.id == id and int(entry.quantity) < limit and Filter.same(entry,state):
			var count := mini(quantity, limit - int(entry.quantity))
			entry.quantity = int(entry.quantity) + count
			inherit_expiry(entry,expires_at)
			quantity -= count
	while quantity > 0:
		var found := false
		for y in range(rows):
			for x in range(columns):
				if fits(id, x, y):
					var count := mini(quantity, limit)
					entries.append({"id": id, "quantity": count, "x": x, "y": y})
					inherit_expiry(entries.back(),expires_at)
					inherit_state(entries.back(),state)
					quantity -= count
					found = true
					break
			if found: break
		if not found: break
	return quantity

func remove(index: int, quantity: int = 1) -> void:
	if index < 0 or index >= entries.size(): return
	entries[index].quantity = int(entries[index].quantity) - quantity
	if entries[index].quantity <= 0: entries.remove_at(index)

func count(id: String) -> int:
	var total := 0
	for entry in entries:
		if entry.id == id: total += int(entry.quantity)
	return total

func restore(data: Array) -> bool:
	var old := entries
	entries = []
	for entry in data:
		if not entry is Dictionary or not entry.has_all(["id", "quantity", "x", "y"]):
			entries = old
			return false
		if entry.has("expires_at") and (not (entry.expires_at is float or entry.expires_at is int) or not is_finite(float(entry.expires_at)) or float(entry.expires_at)<0):
			entries=old; return false
		var definition := Items.info(str(entry.id))
		if definition.is_empty() or int(entry.quantity) < 1 or int(entry.quantity) > int(definition.stack) or not fits(str(entry.id), int(entry.x), int(entry.y)):
			entries = old
			return false
		if not Armor.valid(entry) or not Canteen.valid(entry) or not FireItem.valid(entry) or not Drone.valid(entry):entries=old;return false
		entries.append(entry.duplicate(true));Armor.ensure(entries.back());Filter.ensure(entries.back());Canteen.ensure(entries.back());FireItem.ensure(entries.back())
	return true

static func expiry(id: String, supplied := -1.0) -> float:
	if not Items.info(id).has("shelf_days"): return 0
	return supplied if supplied>=0 else calendar+float(Items.info(id).shelf_days)*86400
static func inherit_expiry(entry: Dictionary, deadline: float) -> void:
	if deadline>0: entry.expires_at=minf(float(entry.get("expires_at",deadline)),deadline)
static func expiry_for_entries(data: Array,id: String) -> float:
	var deadline:=INF
	for entry in data:
		if entry.id==id and entry.has("expires_at"): deadline=minf(deadline,float(entry.expires_at))
	return deadline if is_finite(deadline) else -1.0
func expiry_for(id: String) -> float: return expiry_for_entries(entries,id)
func expire(now: float) -> bool:
	var changed:=false
	for entry in entries:
		if entry.has("expires_at") and float(entry.expires_at)<=now:
			entry.id="spoiled_food"; entry.erase("expires_at"); changed=true
	return changed

static func inherit_state(entry: Dictionary,state: Dictionary) -> void:
	if entry.id=="drone":entry.drone=Drone.state(state)
	if state.has("armor"):entry.armor=state.armor.duplicate(true)
	if entry.id=="filter_module":entry.filter_uses=Filter.uses(state)
	if entry.id=="canteen":entry.water_servings=Canteen.servings(state)
	if entry.id=="extinguisher":entry.extinguisher_uses=FireItem.uses(state)
	Armor.ensure(entry)
