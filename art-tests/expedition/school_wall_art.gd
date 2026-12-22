extends Node2D
# Decorative geometry shares the exact collision door intervals.
var arena
var pieces: Dictionary = {1:[],2:[]}
var wall_texture: Texture2D

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	wall_texture = arena.classroom_art.textures.wall
	for floor_index in [1,2]:
		for room in arena.Layout.rooms(floor_index):
			for side in ["N","S","W","E"]:
				var gaps: Array = []
				for gap in room.doors:
					if gap[0] == side: gaps.append(gap)
				for rect in arena.Layout.wall_segments(room.rect,side,gaps):
					make_piece(floor_index,rect,side,room)
		# The building perimeter uses the same low cutaway wall as room edges.
		for rect in [Rect2(48,48,1440,12),Rect2(48,996,1440,12),Rect2(48,48,12,960),Rect2(1476,48,12,960)]:
			make_piece(floor_index,rect,"S" if rect.size.x > rect.size.y else "W")

func make_piece(floor_index: int, rect: Rect2, side: String, room: Dictionary = {}) -> void:
	var piece := Node2D.new()
	piece.position = rect.position
	piece.z_index = int(rect.position.y+12) if side in ["N","S"] else 1
	piece.set_meta("footprint",rect); piece.set_meta("side",side); piece.set_meta("room",room)
	piece.draw.connect(func(): draw_piece(piece,rect.size,side))
	add_child(piece); pieces[floor_index].append(piece)
	if side == "S":
		var foot := Node2D.new(); foot.position = rect.position; foot.z_index = int(rect.end.y)+1
		foot.set_meta("footprint",rect); foot.set_meta("side","foot"); foot.set_meta("room",room)
		var width: float = rect.size.x
		foot.draw.connect(func(): foot.draw_line(Vector2(0,11),Vector2(width,11),Color("5b624f"),1))
		add_child(foot); pieces[floor_index].append(foot)

func draw_piece(piece: Node2D, size: Vector2, side: String) -> void:
	if side in ["N","S"]:
		# Full wall face rises outwards; the doorway remains its full original width.
		var x := 0.0
		while x < size.x:
			var width := minf(152,size.x-x)
			piece.draw_texture_rect_region(wall_texture,Rect2(x,-36,width,48),Rect2(8,0,width,48))
			x += width
		piece.draw_rect(Rect2(0,-36,size.x,3),Color("d4c9ad"))
		piece.draw_rect(Rect2(0,10,size.x,2),Color("444b41"))
		# Narrow end caps finish the wall at corners and door jambs.
		piece.draw_rect(Rect2(0,-33,2,43),Color("8b8c73"))
		piece.draw_rect(Rect2(size.x-2,-33,2,43),Color("8b8c73"))
	else:
		# Side/foreground walls are cut down, so characters stay readable.
		piece.draw_rect(Rect2(Vector2.ZERO,size),Color("92957e"))
		piece.draw_rect(Rect2(Vector2.ONE,size-Vector2(2,2)),Color("b6b397"))
		if side == "S":
			piece.draw_rect(Rect2(1,size.y-4,size.x-2,3),Color("66705c"))
			for x in range(24,int(size.x)-1,48): piece.draw_line(Vector2(x,2),Vector2(x,7),Color("999c83"))
		else:
			piece.draw_rect(Rect2(size.x-4,1,3,size.y-2),Color("66705c"))
			for y in range(24,int(size.y)-1,48): piece.draw_line(Vector2(2,y),Vector2(7,y),Color("999c83"))

func refresh() -> void:
	visible = arena.phase == "field" and arena.current_floor in [1,2]
	for floor_index in pieces:
		for piece in pieces[floor_index]: piece.visible = visible and floor_index == arena.current_floor

var inside_room: Dictionary = {}
func _physics_process(delta: float) -> void:
	if not visible: return
	if inside_room.is_empty() or not inside_room.rect.grow(-8).has_point(arena.player.position):
		inside_room = {}
		for room in arena.Layout.rooms(arena.current_floor):
			if room.rect.grow(-12).has_point(arena.player.position): inside_room = room; break
	for piece in pieces[arena.current_floor]:
		var room: Dictionary = piece.get_meta("room")
		var same: bool = not room.is_empty() and not inside_room.is_empty() and room.name == inside_room.name
		var side: String = piece.get_meta("side")
		var faded: bool = same and (side == "S" or (side in ["W","E"] and absf(arena.player.position.x-piece.position.x)<24))
		piece.modulate.a = move_toward(piece.modulate.a,0.25 if faded else 1.0,delta/0.18)
