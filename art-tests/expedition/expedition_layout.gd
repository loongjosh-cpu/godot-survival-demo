extends RefCounted
const School=preload("res://expedition/school_demo_layout.gd")
const Hospital=preload("res://expedition/data/hospital_demo.json")
const Loot=preload("res://expedition/data/expedition_loot_rules.json")
const ContainerTypes=preload("res://expedition/school_container_types.gd")
static var DATA={"data":{"levels":School.DATA.data.levels+Hospital.data.levels}}
static func level(index: int) -> Dictionary:return DATA.data.levels[index]
static func rect(a: Array) -> Rect2:return Rect2(a[0],a[1],a[2],a[3])
static func rooms(index: int) -> Array:
	if index<9:return School.rooms(index)
	var result: Array=[]
	for source in level(index).rooms:
		var entry: Dictionary=source.duplicate(true);entry.rect=rect(source.rect);entry.color=Color(source.color);result.append(entry)
	return result
static func furniture(index: int) -> Array:
	if index<9:return School.furniture(index)
	var result: Array=[]
	for entry in level(index).furniture:result.append({"rect":rect(entry.rect),"kind":entry.kind})
	return result
static func architectural_walls(index: int) -> Array:
	if index<9:return School.architectural_walls(index)
	var result: Array=[]
	for a in level(index).walls:result.append(rect(a))
	return result
static func walls(index: int) -> Array:
	if index<9:return School.walls(index)
	var result:=architectural_walls(index)
	for entry in furniture(index):result.append(entry.rect)
	return result
static func door_specs(index: int) -> Array:
	if index<9:return School.door_specs(index)
	var result: Array=[];var entries:=rooms(index)
	for entry in level(index).doors:result.append({"room":entries[int(entry.room)],"side":entry.side,"rect":rect(entry.rect)})
	return result
static func enemies() -> Array:
	var result:=School.enemies()
	for zone in range(9,12):
		for spec in level(zone).patrols:result.append([zone,Vector2(spec.points[0][0],spec.points[0][1]),true,spec.kind])
	return result
static func containers() -> Array:
	var result:=School.containers()
	for zone in range(9,12):
		for marker in level(zone).containers:
			var spec: Dictionary=Loot.data.points[marker.design_id];var entity: Dictionary=Loot.data.entities[spec.entity]
			var entry: Dictionary={"design_id":marker.design_id,"floor":zone,"position":marker.position,"source_rect":marker.source_rect,"type":spec.type,"name":spec.name,"entity":spec.entity,"duration":float(entity.seconds),"progress":0.0,"loot":{},"capacity":entity.capacity.duplicate(),"loot_pool":spec.pool,"loot_grade":spec.grade,"generation":0,"generated":false,"empty_state":true,"refresh_at":-1.0}
			if spec.has("required_tool"):entry.required_tool=spec.required_tool;entry.unlocked=false;entry.tool_progress=0.0
			result.append(entry)
	return result
