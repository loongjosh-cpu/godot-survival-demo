extends "res://expedition/school_doors.gd"
## Hospital skin only; inherited entries, bodies, timings and transitions are unchanged.
var ward_finish_enabled := true
var ward_entry: Dictionary = {}

func player_approach(index: int, point: Vector2) -> Vector2:
	var preferred := approach(index, point)
	var entry: Dictionary = entries[index]
	if entry.floor < 9 or entry.open or arena.can_reach_hospital_point(point, preferred):
		return preferred
	var threshold: Rect2 = entry.rect
	var normal := Vector2.DOWN if threshold.size.x > threshold.size.y else Vector2.RIGHT
	var opposite := preferred - normal * 2.0 * (preferred - threshold.get_center()).dot(normal)
	return opposite if arena.can_reach_hospital_point(point, opposite) else preferred

func _ready() -> void:
	super._ready()
	for room in arena.Layout.rooms(10):
		if room.id != "roomB":
			continue
		# The opening belongs to the corridor in the layout, so match the shared boundary.
		var ward: Rect2 = room.rect
		for entry in entries:
			var opening: Rect2 = entry.rect
			if entry.floor == 10 and is_equal_approx(opening.get_center().y, ward.end.y) and opening.position.x >= ward.position.x and opening.end.x <= ward.end.x:
				ward_entry = entry
				return

func draw_door(art: Node2D,entry: Dictionary) -> void:
	if entry.floor<9:super.draw_door(art,entry);return
	var s: Vector2=entry.rect.size
	if entry.floor==9 and entry.room.kind=="lobby" and entry.side=="S":
		draw_entrance(art,s,entry.open)
	elif ward_finish_enabled and not ward_entry.is_empty() and entry.art == ward_entry.art:
		draw_ward_door(art, s.x, entry.open)
	elif s.x>s.y:
		art.draw_rect(Rect2(0,-35,s.x,47),Color("637f72"))
		if not entry.open:
			art.draw_rect(Rect2(3,-32,s.x-6,42),Color("94aa99"))
			art.draw_rect(Rect2(6,-29,s.x-12,3),Color("b6c5ae"))
			var panels:=2 if s.x>54 else 1
			for i in range(panels):
				var x: float=5+i*(s.x-10)/panels;var w: float=(s.x-14)/panels
				art.draw_rect(Rect2(x+3,-25,w-6,13),Color("5f7d75"))
				art.draw_rect(Rect2(x+5,-23,maxf(1,w-10),9),Color("8faea1"))
				art.draw_rect(Rect2(x+w-4,-7,2,8),Color("d1d2b7"))
			if panels==2:art.draw_line(Vector2(s.x/2,-30),Vector2(s.x/2,9),Color("607e6c"),1)
		else:
			art.draw_rect(Rect2(3,-32,s.x-6,42),Color("253d32"))
			art.draw_rect(Rect2(3,-32,6,42),Color("94aa99"))
	else:
		art.draw_rect(Rect2(Vector2.ZERO,s),Color("637f72"))
		if not entry.open:
			art.draw_rect(Rect2(2,3,maxf(s.x-4,2),s.y-6),Color("94aa99"))
			art.draw_rect(Rect2(2,s.y/2-6,maxf(s.x-4,2),12),Color("608176"))
		else:art.draw_rect(Rect2(1,2,s.x-2,5),Color("b8c6af"))
	if entry.actor!=null and entry.actor!=arena.player:
		art.draw_rect(Rect2(s/2+Vector2(-16,-48),Vector2(32,3)),Color("23332a"))
		art.draw_rect(Rect2(s/2+Vector2(-16,-48),Vector2(32*entry.elapsed/ACTION_TIME,3)),Color("d6bd79"))

func draw_ward_door(art: Node2D, width: float, opened: bool) -> void:
	art.draw_rect(Rect2(0, -36, width, 6), Color("728c7e"))
	art.draw_rect(Rect2(0, -36, width, 2), Color("c2cbb5"))
	art.draw_rect(Rect2(4, -31, width - 8, 1), Color("425e54"))
	for x in [0.0, width - 4]:
		art.draw_rect(Rect2(x, -30, 4, 42), Color("698578"))
		art.draw_rect(Rect2(x + 1, -29, 1, 39), Color("b7c4af"))
	if opened:
		return
	var leaf := (width - 8) / 2
	for i in range(2):
		var x := 4 + i * leaf
		art.draw_rect(Rect2(x, -30, leaf, 40), Color("8fa798"))
		art.draw_rect(Rect2(x, -29, 1, 38), Color("5a776c"))
		art.draw_rect(Rect2(x + 7, -25, leaf - 14, 16), Color("4d6e65"))
		art.draw_rect(Rect2(x + 8, -24, leaf - 16, 14), Color("75998d"))
		art.draw_rect(Rect2(x + 9, -23, leaf - 18, 1), Color("a4b9a9"))
		var handle := x + leaf - 5 if i == 0 else x + 3
		art.draw_rect(Rect2(handle, -8, 2, 7), Color("d5d5bd"))
		art.draw_rect(Rect2(x + 2, 4, leaf - 3, 5), Color("6a8578"))
		art.draw_rect(Rect2(x + 2, 4, leaf - 3, 1), Color("a8baaa"))

func draw_entrance(art: Node2D,s: Vector2,opened: bool) -> void:
	# Same doorway and draw envelope. The coloured glass is opaque to information.
	art.draw_rect(Rect2(0,-35,s.x,5),Color("a5b6a0"))
	art.draw_rect(Rect2(1,-34,s.x-2,1),Color("d1d1b8"))
	art.draw_rect(Rect2(2,-30,s.x-4,2),Color("3c574a"))
	for x in [0.0,s.x-5]:
		art.draw_rect(Rect2(x,-30,5,40),Color("758f7c"))
		art.draw_rect(Rect2(x+1,-29,1,38),Color("c0c8ad"))
	art.draw_rect(Rect2(5,9,s.x-10,3),Color("687968"))
	art.draw_line(Vector2(6,9),Vector2(s.x-6,9),Color("b7bea6"),1)
	if opened:return
	var width: float=(s.x-12)*.5
	for i in range(2):
		var x: float=6+i*width
		art.draw_rect(Rect2(x,-28,width-1,36),Color("8fa38e"))
		art.draw_rect(Rect2(x+3,-25,width-7,22),Color("38594e"))
		art.draw_rect(Rect2(x+4,-24,width-9,2),Color("9aafa0"))
		art.draw_colored_polygon(PackedVector2Array([Vector2(x+4,-21),Vector2(x+15,-21),Vector2(x+4,-8)]),Color("66897a"))
		art.draw_rect(Rect2(x+3,3,width-7,4),Color("667d69"))
		var handle: float=x+width-7 if i==0 else x+3
		art.draw_rect(Rect2(handle,-7,2,9),Color("c8ceb4"))
