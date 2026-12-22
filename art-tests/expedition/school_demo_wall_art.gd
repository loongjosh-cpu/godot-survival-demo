extends Node2D
## Decorative pieces reference the same shared wall footprints; no collision is added.
const WALL=preload("res://expedition/art/school/wall-v1.png")
const FADE_SECONDS:=0.18
const FADED_ALPHA:=0.25
var arena
var pieces: Dictionary={}
var inside:=-1
var inside_zone:=-1

func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	for zone in range(1,arena.floor_sizes.size()):
		pieces[zone]=[]
		var rooms: Array=arena.Layout.rooms(zone)
		for shape in arena.Layout.architectural_walls(zone):
			var horizontal: bool=shape.size.x>shape.size.y
			var cuts: Array=[shape.position.x,shape.end.x] if horizontal else [shape.position.y,shape.end.y]
			for room in rooms:
				var rect: Rect2=room.rect
				var line: float=shape.get_center().y if horizontal else shape.get_center().x
				if absf(line-(rect.position.y if horizontal else rect.position.x))>.1 and absf(line-(rect.end.y if horizontal else rect.end.x))>.1:continue
				for edge in [rect.position.x,rect.end.x] if horizontal else [rect.position.y,rect.end.y]:
					if edge>cuts[0] and edge<cuts[1] and not cuts.has(edge):cuts.append(edge)
			cuts.sort()
			for i in range(1,cuts.size()):
				var part:=Rect2(cuts[i-1],shape.position.y,cuts[i]-cuts[i-1],shape.size.y) if horizontal else Rect2(shape.position.x,cuts[i-1],shape.size.x,cuts[i]-cuts[i-1])
				make_piece(zone,part,rooms)
	refresh()

func make_piece(zone: int,shape: Rect2,rooms: Array) -> void:
	var piece:=Node2D.new();piece.position=shape.position
	var horizontal: bool=shape.size.x>shape.size.y
	piece.z_index=int(shape.end.y) if horizontal else 1
	var owners: Dictionary={};var center: Vector2=shape.get_center()
	for i in range(rooms.size()):
		var rect: Rect2=rooms[i].rect
		if horizontal and center.x>rect.position.x and center.x<rect.end.x:
			if absf(center.y-rect.end.y)<.1:owners[i]="S"
			elif absf(center.y-rect.position.y)<.1:owners[i]="N"
		elif not horizontal and center.y>rect.position.y and center.y<rect.end.y:
			if absf(center.x-rect.position.x)<.1:owners[i]="W"
			elif absf(center.x-rect.end.x)<.1:owners[i]="E"
	piece.set_meta("footprint",shape);piece.set_meta("owners",owners)
	piece.draw.connect(func():paint(piece,shape.size,horizontal))
	add_child(piece);pieces[zone].append(piece)

func paint(piece: Node2D,size: Vector2,horizontal: bool) -> void:
	if horizontal:
		var x:=0.0
		while x<size.x:
			var width:=minf(152,size.x-x)
			piece.draw_texture_rect_region(WALL,Rect2(x,-36,width,48),Rect2(8,0,width,48));x+=width
		piece.draw_rect(Rect2(0,-36,size.x,3),Color("d4c9ad"))
		piece.draw_rect(Rect2(0,10,size.x,2),Color("444b41"))
		piece.draw_rect(Rect2(0,-33,2,43),Color("8b8c73"));piece.draw_rect(Rect2(size.x-2,-33,2,43),Color("8b8c73"))
	else:
		piece.draw_rect(Rect2(Vector2.ZERO,size),Color("92957e"))
		piece.draw_rect(Rect2(Vector2.ONE,size-Vector2(2,2)),Color("b6b397"))
		piece.draw_rect(Rect2(size.x-4,0,3,size.y),Color("66705c"))

func refresh() -> void:
	visible=arena.phase=="field" and arena.current_floor>0
	if inside_zone!=arena.current_floor:inside=-1;inside_zone=arena.current_floor
	for zone in pieces:
		for piece in pieces[zone]:piece.visible=visible and zone==arena.current_floor

func _physics_process(delta: float) -> void:
	if get_tree().paused or not visible:return
	var rooms: Array=arena.Layout.rooms(arena.current_floor)
	if inside<0 or inside>=rooms.size() or not rooms[inside].rect.grow(-8).has_point(arena.player.position):
		inside=-1
		for i in range(rooms.size()):
			if rooms[i].rect.grow(-12).has_point(arena.player.position):inside=i;break
	for piece in pieces[arena.current_floor]:
		var owners: Dictionary=piece.get_meta("owners");var faded:=false
		if owners.has(inside):
			var side: String=owners[inside]
			faded=side=="S" or (side in ["W","E"] and absf(arena.player.position.x-piece.position.x)<24)
		piece.modulate.a=move_toward(piece.modulate.a,FADED_ALPHA if faded else 1.0,delta*(1.0-FADED_ALPHA)/FADE_SECONDS)
