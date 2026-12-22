extends Node2D
var arena
var textures: Dictionary = {}
var rooms: Array = []
var sprites: Array = []
func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for id in ["maintenance-bench","maintenance-rack","supply-crates","atrium-planter","entrance-sign","tool-chest"]:
		textures[id] = load("res://expedition/art/school/%s-v1.png" % id)
	for room in arena.Layout.rooms(1):
		if room.kind not in ["workshop","store","atrium","lobby"]: continue
		rooms.append(room)
		for entry in arena.Layout.furniture(1):
			var rect: Rect2 = entry.rect
			if not room.rect.encloses(rect): continue
			var id: String = {"bench":"maintenance-bench","shelf":"maintenance-rack","crate":"supply-crates","planter":"atrium-planter","sign":"entrance-sign"}[entry.kind]
			var value := Sprite2D.new(); value.texture = textures[id]; value.centered = false; value.scale = Vector2(0.5,0.5)
			value.position = rect.position+Vector2(0,rect.size.y-value.texture.get_height()*0.5); value.z_index = int(rect.end.y)
			value.set_meta("footprint",rect); value.set_meta("kind",entry.kind)
			add_child(value); sprites.append(value)
func room_kind(point: Vector2) -> String:
	for room in rooms:
		if room.rect.has_point(point): return room.kind
	return ""
func refresh() -> void:
	visible = arena.phase == "field" and arena.current_floor == 1; queue_redraw()
func _draw() -> void:
	if not visible: return
	for room in rooms:
		var r: Rect2 = room.rect.grow(-12)
		var tile = arena.corridor_art.textures["corridor-south" if room.kind in ["store","lobby"] else "corridor-link"]
		for y in range(int(r.position.y),int(r.end.y),48):
			for x in range(int(r.position.x),int(r.end.x),48):
				var size := Vector2(minf(48,r.end.x-x),minf(48,r.end.y-y))
				draw_texture_rect_region(tile,Rect2(Vector2(x,y),size),Rect2(Vector2.ZERO,size))
		arena.ui.font.draw_string(get_canvas_item(),r.position+Vector2(12,30),room.name,HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("e1dfc9"))
