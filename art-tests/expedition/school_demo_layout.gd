extends RefCounted
const DATA = preload("res://expedition/data/school_demo.json")
const Legacy = preload("res://expedition/school_layout.gd")
const ContainerTypes = preload("res://expedition/school_container_types.gd")
const LootRules = preload("res://expedition/data/school_loot_rules.json")
static func level(index: int) -> Dictionary: return DATA.data.levels[index]
static func rect(value: Array) -> Rect2: return Rect2(value[0],value[1],value[2],value[3])
static func rooms(index: int) -> Array:
	var result: Array=[]
	for source in level(index).rooms:
		var entry: Dictionary=source.duplicate(true);entry.rect=rect(source.rect);entry.color=Color(source.color);result.append(entry)
	return result
static func furniture(index: int) -> Array:
	var result: Array=[]
	for source in level(index).furniture: result.append({"rect":rect(source.rect),"kind":source.kind})
	return result
static func architectural_walls(index: int) -> Array:
	var result: Array=[]
	for source in level(index).walls:result.append(rect(source))
	return result
static func walls(index: int) -> Array:
	var result: Array=architectural_walls(index)
	for entry in furniture(index):result.append(entry.rect)
	for marker in level(index).containers:
		var position:=Vector2(marker.position[0],marker.position[1])
		result.append(Rect2(position+Vector2(-12,-10),Vector2(24,10)))
	return result
static func door_specs(index: int) -> Array:
	var result: Array=[];var entries: Array=rooms(index)
	if entries.is_empty():return result
	var bounds: Rect2=entries[0].rect
	for room in entries:bounds=bounds.merge(room.rect)
	for entry in level(index).doors:
		var shape: Rect2=rect(entry.rect);var center: Vector2=shape.get_center()
		if is_equal_approx(center.x,bounds.position.x) or is_equal_approx(center.x,bounds.end.x) or is_equal_approx(center.y,bounds.position.y) or is_equal_approx(center.y,bounds.end.y):continue
		result.append({"room":entries[int(entry.room)],"side":entry.side,"rect":shape})
	return result
static func enemies() -> Array:
	var result: Array=[]
	for index in range(DATA.data.levels.size()):
		for entry in level(index).patrols:
			var point: Array=entry.points[0];result.append([index,Vector2(point[0],point[1]),true,entry.kind])
	return result
static func containers() -> Array:
	var result: Array=[]
	for index in range(DATA.data.levels.size()):
		for marker in level(index).containers:
			var spec: Dictionary=LootRules.data.points[str(marker.design_id)]
			var entity: Dictionary=LootRules.data.entities[spec.entity]
			var entry: Dictionary={"type":spec.type,"name":spec.name,"duration":float(entity.seconds),"progress":0.0,"loot":{},"capacity":entity.capacity.duplicate(),"entity":spec.entity,"loot_pool":spec.pool,"loot_grade":spec.grade,"generation":0,"generated":false,"empty_state":true,"refresh_at":-1.0}
			if spec.has("required_tool"):entry.required_tool=spec.required_tool;entry.unlocked=false;entry.tool_progress=0.0
			entry.floor=index;entry.position=marker.position.duplicate();entry.design_id=marker.design_id;result.append(entry)
	return result
