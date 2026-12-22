extends Node2D
var arena
var textures: Dictionary = {}
var room_sets: Dictionary = {1:[],2:[]}
var sprites: Array = []
func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for id in ["office-desk","clinic-bed","library-shelf","filing-cabinet","medical-closed","medical-open"]:
		textures[id] = load("res://expedition/art/school/%s-v1.png" % id)
	for floor_index in [1,2]:
		for room in arena.Layout.rooms(floor_index):
			if room.kind not in ["office","clinic","library"]: continue
			room_sets[floor_index].append(room)
			for entry in arena.Layout.furniture(floor_index):
				var rect: Rect2 = entry.rect
				if not room.rect.encloses(rect): continue
				var id: String = {"office":"office-desk","clinic":"clinic-bed","library":"library-shelf"}[room.kind]
				var value := Sprite2D.new(); value.texture = textures[id]; value.centered = false; value.scale = Vector2(0.5,0.5)
				value.position = rect.position+Vector2(0,rect.size.y-value.texture.get_height()*0.5); value.z_index = int(rect.end.y)
				value.set_meta("floor",floor_index); value.set_meta("footprint",rect); value.set_meta("kind",room.kind)
				add_child(value); sprites.append(value)
func room_kind(floor_index: int,point: Vector2) -> String:
	for room in room_sets.get(floor_index,[]):
		if room.rect.has_point(point): return room.kind
	return ""
func refresh() -> void:
	visible = arena.phase == "field" and arena.current_floor in [1,2]
	for value in sprites: value.visible = visible and int(value.get_meta("floor")) == arena.current_floor
	queue_redraw()
func _draw() -> void:
	if not visible: return
	var tile = arena.classroom_art.textures.floor
	for room in room_sets[arena.current_floor]:
		var r: Rect2 = room.rect.grow(-12)
		var tint: Color = {"office":Color(0.9,0.95,1),"clinic":Color(0.95,1,0.95),"library":Color(1,0.95,0.85)}[room.kind]
		for y in range(int(r.position.y),int(r.end.y),48):
			for x in range(int(r.position.x),int(r.end.x),48):
				var size := Vector2(minf(48,r.end.x-x),minf(48,r.end.y-y))
				draw_texture_rect_region(tile,Rect2(Vector2(x,y),size),Rect2(Vector2.ZERO,size),tint)
		arena.ui.font.draw_string(get_canvas_item(),r.position+Vector2(12,30),room.name,HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("e1dfc9"))
