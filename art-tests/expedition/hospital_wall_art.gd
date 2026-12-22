extends "res://expedition/school_demo_wall_art.gd"
const HOSPITAL_WALL=preload("res://expedition/art/hospital/v1/wall-strip.png")
const FINISHED_WALL=preload("res://expedition/art/hospital/sample-v2/wall-strip.png")
var ward_finish_enabled := true
var ward_floor_trim: Node2D

func _ready() -> void:
	super._ready()
	ward_floor_trim = Node2D.new()
	ward_floor_trim.z_index = -29
	ward_floor_trim.draw.connect(paint_ward_floor)
	add_child(ward_floor_trim)
	refresh()

func refresh() -> void:
	super.refresh()
	if is_instance_valid(ward_floor_trim):
		ward_floor_trim.visible = visible and arena.current_floor == 10 and ward_finish_enabled
	# Redraw after switching between the old and new art in the capture fixture.
	for piece in pieces.get(10, []):
		if piece.has_meta("ward_side"):
			piece.queue_redraw()

func paint_ward_floor() -> void:
	for piece in pieces[10]:
		if not piece.has_meta("ward_side"):
			continue
		var wall: Rect2 = piece.get_meta("footprint")
		var side: String = piece.get_meta("ward_side")
		var adjacent: Rect2
		match side:
			"N": adjacent = Rect2(wall.position.x, wall.end.y, wall.size.x, 4)
			"S": adjacent = Rect2(wall.position.x, wall.position.y - 4, wall.size.x, 4)
			"W": adjacent = Rect2(wall.end.x, wall.position.y + 3, 4, wall.size.y - 6)
			"E": adjacent = Rect2(wall.position.x - 4, wall.position.y + 3, 4, wall.size.y - 6)
		if not adjacent.has_area():
			continue
		ward_floor_trim.draw_rect(adjacent, Color("82968a"))
		var seam := adjacent
		if side in ["N", "S"]:
			seam.position.y = adjacent.end.y - 1 if side == "N" else adjacent.position.y
			seam.size.y = 1
		else:
			seam.position.x = adjacent.end.x - 1 if side == "W" else adjacent.position.x
			seam.size.x = 1
		ward_floor_trim.draw_rect(seam, Color("b5beb0"))
	if arena.doors.ward_entry.is_empty():
		return
	var threshold: Rect2 = arena.doors.ward_entry.rect
	ward_floor_trim.draw_rect(threshold, Color("819386"))
	ward_floor_trim.draw_rect(Rect2(threshold.position, Vector2(threshold.size.x, 1)), Color("b6c3af"))
	ward_floor_trim.draw_rect(Rect2(threshold.position + Vector2(0, 4), Vector2(threshold.size.x, 1)), Color("aab7a8"))

func make_piece(zone: int,shape: Rect2,rooms: Array) -> void:
	super.make_piece(zone,shape,rooms)
	if zone == 10:
		var piece: Node2D = pieces[zone][-1]
		var owners: Dictionary = piece.get_meta("owners")
		for i in owners:
			if rooms[i].id == "roomB":
				piece.set_meta("ward_side", owners[i])
				break
	pieces[zone][-1].set_meta("hospital",zone>=9)
	pieces[zone][-1].set_meta("finished",zone==9 and (Rect2(912,1632,480,336).grow(4).intersects(shape) or Rect2(1824,960,1008,672).grow(4).intersects(shape)))
	for room in rooms:
		if ((zone==9 and room.kind in ["nursing","prep","lab","imaging"]) or (zone in [10,11] and room.kind in ["roomA","roomB","single"]) or (zone==11 and room.kind=="lower")) and room.rect.grow(4).intersects(shape):
			pieces[zone][-1].set_meta("finished",true);break
func paint(piece: Node2D,size: Vector2,horizontal: bool) -> void:
	if not piece.get_meta("hospital",false):super.paint(piece,size,horizontal);return
	if horizontal:
		var strip: Texture2D=FINISHED_WALL if piece.get_meta("finished",false) else HOSPITAL_WALL
		var x:=0.0
		while x<size.x:
			var width:=minf(96,size.x-x)
			piece.draw_texture_rect_region(strip,Rect2(x,-36,width,48),Rect2(0,0,width*2,96));x+=width
		piece.draw_rect(Rect2(0,-36,size.x,2),Color("d4d7c1"))
		piece.draw_rect(Rect2(0,10,size.x,2),Color("48675a"))
		piece.draw_rect(Rect2(0,-5,size.x,3),Color("78998a"))
		piece.draw_rect(Rect2(0,-5,size.x,1),Color("a9bcaa"))
		# Align trim fasteners in world coordinates across separately merged wall pieces.
		var start:=posmod(-roundi(piece.position.x),48)
		for px in range(start,int(size.x)-1,48):piece.draw_rect(Rect2(px,-4,1,1),Color("566f62"))
	else:
		piece.draw_rect(Rect2(Vector2.ZERO,size),Color("a5b5a3"))
		piece.draw_rect(Rect2(0,0,2,size.y),Color("cad0b9"))
		piece.draw_rect(Rect2(maxf(0,size.x-2),0,2,size.y),Color("6a8777"))
		for py in range(posmod(-roundi(piece.position.y),48),int(size.y)-1,48):
			piece.draw_rect(Rect2(2,py,maxf(1,size.x-4),1),Color("9bab99"))
		if piece.get_meta("finished",false):
			piece.draw_rect(Rect2(1,0,maxf(1,size.x-3),size.y),Color("bcc3ad"))
			piece.draw_rect(Rect2(maxf(0,size.x-3),0,2,size.y),Color("748c79"))
			piece.draw_rect(Rect2(maxf(0,size.x-1),0,1,size.y),Color("456151"))
	if ward_finish_enabled and piece.has_meta("ward_side"):
		paint_ward_wall(piece, size, horizontal)

func paint_ward_wall(piece: Node2D, size: Vector2, horizontal: bool) -> void:
	if horizontal:
		piece.draw_rect(Rect2(0, -18, size.x, 26), Color("8da497"))
		piece.draw_rect(Rect2(0, -18, size.x, 2), Color("bdc7b3"))
		piece.draw_rect(Rect2(0, -16, size.x, 1), Color("738e80"))
		for x in range(posmod(-roundi(piece.position.x), 72), int(size.x) - 1, 72):
			piece.draw_rect(Rect2(x, -14, 1, 20), Color("82998c"))
		piece.draw_rect(Rect2(0, 7, size.x, 5), Color("607a6e"))
		piece.draw_rect(Rect2(0, 7, size.x, 1), Color("a6b6a4"))
	else:
		var side: String = piece.get_meta("ward_side")
		var x := size.x - 2 if side == "W" else 0.0
		piece.draw_rect(Rect2(x, 0, 2, size.y), Color("607a6e"))
		piece.draw_rect(Rect2(x + (1 if side == "W" else 0), 0, 1, size.y), Color("a6b6a4"))
