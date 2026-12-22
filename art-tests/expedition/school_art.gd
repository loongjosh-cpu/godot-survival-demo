extends Node2D
var arena
var textures: Dictionary = {}
var furniture_sprites: Array = []
var floor_sprites: Dictionary = {1:[],2:[]}
var classroom_rooms: Dictionary = {1:[],2:[]}
var north_wall_spans: Dictionary = {1:[],2:[]}

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for id in ["floor","wall","desk","chalkboard","cabinet-closed","cabinet-open"]:
		var image: Image = load("res://expedition/art/school/%s-v1.png" % id).get_image()
		textures[id] = ImageTexture.create_from_image(image)
	for floor_index in [1,2]:
		for room in arena.Layout.rooms(floor_index):
			if room.kind != "class": continue
			classroom_rooms[floor_index].append(room)
			var r: Rect2 = room.rect
			for entry in arena.Layout.furniture(floor_index):
				var rect: Rect2 = entry.rect
				if entry.kind != "desk" or not r.encloses(rect): continue
				var sprite := Sprite2D.new(); sprite.texture = textures.desk; sprite.centered = false
				sprite.position = rect.position+Vector2(0,-16); sprite.scale = Vector2(0.5,0.5); sprite.z_index = int(rect.end.y)
				sprite.set_meta("kind","desk"); sprite.set_meta("room",room.name); sprite.set_meta("footprint",rect)
				add_child(sprite); furniture_sprites.append(sprite); floor_sprites[floor_index].append(sprite)
			var gaps: Array = []
			for gap in room.doors:
				if gap[0] == "N": gaps.append(gap)
			var largest := Rect2()
			for segment in arena.Layout.wall_segments(r,"N",gaps):
				# Keep the existing door interval open and leave room for the corner caps.
				var x := maxf(segment.position.x,r.position.x+12)
				var end := minf(segment.end.x,r.end.x-12)
				if end <= x: continue
				var span := Rect2(x,r.position.y-36,end-x,48)
				north_wall_spans[floor_index].append(span)
				if span.size.x > largest.size.x: largest = span
			if largest.size.x >= 96:
				var board := Sprite2D.new(); board.texture = textures.chalkboard; board.centered = false
				board.position = Vector2(largest.get_center().x-48,r.position.y-22); board.scale = Vector2(0.5,0.5); board.z_index = int(r.position.y+13)
				board.set_meta("kind","blackboard"); board.set_meta("room",room.name)
				add_child(board); floor_sprites[floor_index].append(board)

func classroom_at(floor_index: int, point: Vector2) -> bool:
	for room in classroom_rooms.get(floor_index,[]):
		if room.rect.has_point(point): return true
	return false

func refresh() -> void:
	visible = arena.phase == "field" and arena.current_floor in [1,2]
	for floor_index in floor_sprites:
		for value in floor_sprites[floor_index]: value.visible = visible and floor_index == arena.current_floor
	queue_redraw()

func _draw() -> void:
	if not visible or textures.is_empty(): return
	for room in classroom_rooms[arena.current_floor]:
		var r: Rect2 = room.rect.grow(-12)
		for y in range(int(r.position.y),int(r.end.y),48):
			for x in range(int(r.position.x),int(r.end.x),48):
				var size := Vector2(minf(48,r.end.x-x),minf(48,r.end.y-y))
				draw_texture_rect_region(textures.floor,Rect2(Vector2(x,y),size),Rect2(Vector2.ZERO,size))
		# Draw the label above the tiled ground; it must not disappear under the art.
		arena.ui.font.draw_string(get_canvas_item(),r.position+Vector2(12,30),room.name,HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("e1dfc9"))
