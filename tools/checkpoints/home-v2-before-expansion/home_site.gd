extends Node2D
const SIZE := Vector2i(720,480)
const ARRIVAL := Vector2(408,400)
const HOUSE := Rect2(24,24,312,240)
const SHOP := Rect2(324,24,372,240)
const RANGE := 48.0
var arena
var ground: Texture2D
var floor_tile: Texture2D
var wall_texture: Texture2D
var store_closed: Texture2D
var store_open: Texture2D
var bodies: Array = []
var wall_pieces: Array = []
var stations: Dictionary = {}
var pending := ""
var ground_canvas := Node2D.new()

static func structure() -> Array:
	# Rooms share the perimeter and one divider. No duplicate walls or dead alleys.
	return [Rect2(24,24,672,12),Rect2(24,24,12,432),Rect2(684,24,12,432),Rect2(24,444,336,12),Rect2(456,444,240,12),
		Rect2(324,24,12,240),Rect2(24,252,96,12),Rect2(192,252,144,12),Rect2(336,252,96,12),Rect2(528,252,168,12)]
func geometry() -> Array:
	var result := structure()
	for station in stations.values():
		result.append(station.foot)
	return result
func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	ground=load("res://expedition/art/home/yard-ground-v1.png"); floor_tile=load("res://expedition/art/school/floor-v1.png"); wall_texture=load("res://expedition/art/school/wall-v1.png")
	ground_canvas.z_index=-100; ground_canvas.draw.connect(draw_ground); add_child(ground_canvas)
	add_station("bed","木床",Vector2(120,184),Rect2(98,124,44,60),"res://expedition/art/home/wood-bed-v1.png",Vector2(48,72))
	add_station("workbench","制造台",Vector2(552,176),Rect2(508,160,88,16),"res://expedition/art/workbench-v1.png",Vector2(96,64))
	store_closed=load("res://expedition/art/school/container-file-closed-v1.png"); store_open=load("res://expedition/art/school/container-file-open-v1.png")
	add_station("storage","共享材料柜",Vector2(624,176),Rect2(609,160,30,16),"res://expedition/art/school/container-file-closed-v1.png",Vector2(40,52))
	stations.gate={"id":"gate","name":"院门 · 出发","position":Vector2(408,444),"foot":Rect2(360,440,96,8)}
	for rect in geometry():
		var body:=StaticBody2D.new(); body.collision_layer=0; body.collision_mask=0; body.position=rect.get_center()
		var shape:=RectangleShape2D.new(); shape.size=rect.size; var collider:=CollisionShape2D.new(); collider.shape=shape; body.add_child(collider); add_child(body); bodies.append(body)
	for rect in structure(): make_wall(rect)
	refresh()
func add_station(id: String,title: String,point: Vector2,foot: Rect2,path: String,size: Vector2) -> void:
	var prop:=Sprite2D.new(); prop.texture=load(path); prop.position=point; prop.centered=false; prop.offset=Vector2(-size.x/2,-size.y); prop.scale=size/prop.texture.get_size(); prop.offset=Vector2(-prop.texture.get_width()/2.0,-prop.texture.get_height()); prop.z_index=int(point.y)
	add_child(prop)
	stations[id]={"id":id,"name":title,"position":point,"foot":foot,"sprite":prop,"size":size}
	var label:=Label.new(); label.text=title; label.theme=arena.ui.panel.theme; label.position=point+Vector2(-36,4); label.add_theme_font_size_override("font_size",9); label.mouse_filter=Control.MOUSE_FILTER_IGNORE; label.z_index=2000; add_child(label); stations[id].label=label
func refresh() -> void:
	visible=arena.phase=="home"; pending=""
	for body in bodies: body.collision_layer=1 if visible else 0
	for body in arena.legacy_world_bodies: body.collision_layer=0 if visible else 1
	for piece in arena.legacy_world_visuals: piece.visible=not visible
	if visible: apply_geometry()
func apply_geometry() -> void:
	arena.world_size=SIZE; arena.walls.assign(geometry())
	arena.camera.limit_right=SIZE.x; arena.camera.limit_bottom=SIZE.y
	arena._build_navigation()
func approach(id: String,from: Vector2) -> Vector2:
	var rect: Rect2=stations[id].foot
	var point:=from.clamp(rect.position,rect.end)
	var away:=point.direction_to(from)
	if away==Vector2.ZERO: away=Vector2.DOWN
	return (point+away*24).clamp(Vector2(42,42),Vector2(678,434))
func accessible(id: String) -> bool:
	if arena.phase!="home" or not stations.has(id): return false
	var rect: Rect2=stations[id].foot
	var nearest: Vector2=arena.player.position.clamp(rect.position,rect.end)
	return arena.player.position.distance_to(nearest)<=RANGE and arena.clear_line(arena.player.position,approach(id,arena.player.position))
func nearest() -> String:
	var best:=""; var distance:=INF
	for id in stations:
		if not accessible(id): continue
		var d: float=arena.player.position.distance_to(stations[id].position)
		if d<distance: best=id; distance=d
	return best
func point_target(point: Vector2) -> String:
	for id in stations:
		var entry: Dictionary=stations[id]
		var size: Vector2=entry.get("size",Vector2(96,32))
		if Rect2(entry.position-Vector2(size.x/2,size.y),size).has_point(point): return id
	return ""
func command(id: String) -> void:
	arena.cancel_command(); pending=id
func interact(id: String) -> bool:
	if not accessible(id): return false
	pending=""; arena.intent=""; arena.player.velocity=Vector2.ZERO
	match id:
		"workbench": arena.ui.workbench.open()
		"storage": arena.stop_sleep(); arena.ui.page="storage"; arena.ui.menu_open=true; arena.ui.rebuild()
		"bed":
			if arena.sleeping: arena.stop_sleep()
			else: arena.begin_sleep()
		"gate": arena.stop_sleep(); arena.ui.page="departure"; arena.ui.menu_open=true; arena.ui.rebuild()
	return true
func movement() -> Vector2:
	var manual:=Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
	if manual!=Vector2.ZERO:
		arena.cancel_command()
		if arena.sleeping: arena.stop_sleep()
		return manual
	if arena.sleeping: return Vector2.ZERO
	if pending!="":
		if accessible(pending): interact(pending); return Vector2.ZERO
		return arena.path_direction(arena.player.position,approach(pending,arena.player.position))
	if arena.intent=="move":
		if arena.player.position.distance_to(arena.destination)<4: arena.intent=""; return Vector2.ZERO
		return arena.path_direction(arena.player.position,arena.destination)
	return Vector2.ZERO
func make_wall(rect: Rect2) -> void:
	var piece:=Node2D.new(); piece.position=rect.position; piece.z_index=int(rect.end.y)
	piece.set_meta("rect",rect)
	piece.draw.connect(func():
		if rect.size.x>rect.size.y:
			var x:=0.0
			while x<rect.size.x:
				var w:=minf(48,rect.size.x-x); piece.draw_texture_rect_region(wall_texture,Rect2(x,-24,w,36),Rect2(8,12,w,36)); x+=w
			piece.draw_rect(Rect2(0,-25,rect.size.x,3),Color("c2b69a"))
		else:
			piece.draw_rect(Rect2(Vector2.ZERO,rect.size),Color("8c907b")); piece.draw_rect(Rect2(2,0,rect.size.x-4,rect.size.y),Color("b7b398")))
	add_child(piece); wall_pieces.append(piece)
func tile(rect: Rect2,texture: Texture2D,tint: Color=Color.WHITE) -> void:
	for y in range(int(rect.position.y),int(rect.end.y),48):
		for x in range(int(rect.position.x),int(rect.end.x),48):
			var size:=Vector2(minf(48,rect.end.x-x),minf(48,rect.end.y-y))
			ground_canvas.draw_texture_rect_region(texture,Rect2(Vector2(x,y),size),Rect2(Vector2.ZERO,size),tint)
func caption(value: String,point: Vector2) -> void:
	arena.ui.font.draw_string(ground_canvas.get_canvas_item(),point,value,HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("e5dfc7"))
func draw_ground() -> void:
	tile(Rect2(Vector2.ZERO,Vector2(SIZE)),ground)
	tile(HOUSE.grow(-12),floor_tile,Color("c9c2ae")); tile(SHOP.grow(-12),floor_tile,Color("99a49b"))
	tile(Rect2(120,252,72,12),floor_tile,Color("c9c2ae")); tile(Rect2(432,252,96,12),floor_tile,Color("99a49b"))
	tile(Rect2(360,264,96,180),floor_tile,Color("b2b1a1")); tile(Rect2(132,264,48,120),floor_tile,Color("b2b1a1"))
	ground_canvas.draw_rect(Rect2(72,312,216,96),Color(0.16,0.13,0.08,0.55))
	for x in [84,148,212]: ground_canvas.draw_rect(Rect2(x,325,52,70),Color("514b32")); ground_canvas.draw_rect(Rect2(x+3,328,46,64),Color("675637"))
	tile(Rect2(552,312,120,96),floor_tile,Color("a4aaa5"))
	caption("主屋",Vector2(156,108)); caption("车间",Vector2(432,108)); caption("修车院",Vector2(312,318))
	caption("种植地 · 待建设",Vector2(88,306)); caption("能源地坪 · 待建设",Vector2(550,306))
	caption("院门 · 出发",Vector2(369,463))
	ground_canvas.draw_line(Vector2(366,439),Vector2(450,439),Color("b7b590"),2)
	ground_canvas.draw_rect(stations.gate.foot,Color("53685a"))
	for x in range(366,453,12): ground_canvas.draw_line(Vector2(x,441),Vector2(x,447),Color("b7b590"),2)
func _physics_process(delta: float) -> void:
	if not visible: return
	update_appearance()
	var player_bounds:=Rect2(arena.player.position+Vector2(-10,-44),Vector2(20,46))
	for entry in stations.values():
		if not entry.has("sprite"): continue
		var size: Vector2=entry.size; var bounds:=Rect2(entry.position-Vector2(size.x/2,size.y),size)
		var blocks: bool=entry.position.y>arena.player.position.y and bounds.intersects(player_bounds)
		entry.sprite.modulate.a=move_toward(entry.sprite.modulate.a,0.25 if blocks else 1.0,delta*5)
		entry.label.visible=accessible(entry.id)
	for piece in wall_pieces:
		var r: Rect2=piece.get_meta("rect")
		var own_room: Rect2=HOUSE if r.position.x<336 else SHOP
		var front: bool=r.position.y==252 and own_room.has_point(arena.player.position)
		piece.modulate.a=move_toward(piece.modulate.a,0.25 if front else 1.0,delta*5)

func update_appearance() -> void:
	if not stations.has("storage"): return
	var opened: bool=arena.phase=="home" and arena.ui.menu_open and arena.ui.page=="storage" and accessible("storage")
	stations.storage.sprite.texture=store_open if opened else store_closed
