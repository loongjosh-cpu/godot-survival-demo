extends Node2D
const SIGHT_RADIUS := 240.0
var arena
var blockers: Array = []
var fog_material := ShaderMaterial.new()
var room_polygons: Dictionary = {}

func _ready() -> void:
	fog_material.shader = load("res://expedition/room_visibility.gdshader")
	for floor_index in range(1,arena.floor_sizes.size()):
		room_polygons[floor_index]=[]
		for room in arena.Layout.rooms(floor_index):
			var r: Rect2 = room.rect.grow(-12)
			var cover := Polygon2D.new(); cover.polygon = PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)])
			cover.material = fog_material; cover.z_index = 4080
			add_child(cover); room_polygons[floor_index].append(cover)
	refresh()

func refresh() -> void:
	visible = arena.phase == "field" and arena.current_floor > 0
	blockers = arena.Layout.architectural_walls(arena.current_floor)
	if arena.doors != null: blockers.append_array(arena.doors.closed_rects())
	assert(blockers.size() <= 128,"Visibility blocker uniform capacity exceeded")
	var packed := PackedVector4Array()
	for rect in blockers: packed.append(Vector4(rect.position.x,rect.position.y,rect.end.x,rect.end.y))
	while packed.size() < 128: packed.append(Vector4.ZERO)
	fog_material.set_shader_parameter("blockers",packed)
	fog_material.set_shader_parameter("blocker_count",blockers.size())
	fog_material.set_shader_parameter("sight_radius",SIGHT_RADIUS)
	for floor_index in room_polygons:
		for cover in room_polygons[floor_index]: cover.visible = visible and floor_index == arena.current_floor
	tick()

func observable(point: Vector2) -> bool:
	if not visible: return true
	if arena.player.position.distance_to(point) > SIGHT_RADIUS: return false
	for rect in blockers:
		if intersects(rect,arena.player.position,point): return false
	return true

static func intersects(rect: Rect2, a: Vector2, b: Vector2) -> bool:
	if rect.has_point(a) or rect.has_point(b): return true
	var p := rect.position; var q := rect.end
	for edge in [[p,Vector2(q.x,p.y)],[Vector2(q.x,p.y),q],[q,Vector2(p.x,q.y)],[Vector2(p.x,q.y),p]]:
		if Geometry2D.segment_intersects_segment(a,b,edge[0],edge[1]) != null: return true
	return false

func tick() -> void:
	fog_material.set_shader_parameter("observer",arena.player.position)
	# Hide rendering only. The entity remains on its floor and simulates normally.
	for enemy in arena.zombies:
		enemy.visual.self_modulate.a = 1.0 if observable(enemy.position) else 0.0
	for i in range(arena.container_sprites.size()):
		arena.container_sprites[i].self_modulate.a = 1.0 if observable(arena.container_position(i)) else 0.0
