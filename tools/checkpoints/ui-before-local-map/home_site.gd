extends Node2D
const SIZE := Vector2i(1728,1536)
const COMPOUND := Rect2(192,192,1344,1056)
const HOUSE := Rect2(432,336,816,624)
const SHOP := Rect2(840,336,408,324) # Geometry name only; no prescribed room-purpose caption.
const BALCONY := Rect2(432,336,816,324)
const ARRIVAL := Vector2(876,1204)
const RANGE := 48.0
var arena
var level := 0 # 0 ground, 1 upper floor/balcony, -1 basement
var ground: Texture2D
var floor_tile: Texture2D
var wall_texture: Texture2D
var fence_texture: Texture2D
var city_backdrop: Texture2D
const BACKDROP_RECT := Rect2(-192,-192,2112,1920)
var store_closed: Texture2D
var store_open: Texture2D
var bodies: Array = []
var wall_pieces: Array = []
var stations: Dictionary = {}
var pending := ""
var ground_canvas := Node2D.new()
var levels: Dictionary = {}
var current_root: Node2D

static func building_walls(floor_index := 0) -> Array:
	if floor_index == 1:
		return [Rect2(432,648,384,12),Rect2(936,648,312,12),Rect2(432,660,12,300),Rect2(1236,660,12,300),Rect2(432,948,816,12)]
	var south: Array = [Rect2(432,948,384,12),Rect2(936,948,312,12)] if floor_index==0 else [Rect2(432,948,816,12)]
	return [Rect2(432,336,816,12),Rect2(432,348,12,600),Rect2(1236,348,12,600)] + south
static func fences(floor_index := 0) -> Array:
	if floor_index == 1: return [Rect2(432,336,816,12),Rect2(432,348,12,300),Rect2(1236,348,12,300)]
	if floor_index == -1: return []
	return [Rect2(192,192,1344,12),Rect2(192,204,12,1032),Rect2(1524,204,12,1032),Rect2(192,1236,624,12),Rect2(936,1236,600,12)]
static func structure(floor_index := 0) -> Array: return building_walls(floor_index)+fences(floor_index)
func geometry() -> Array:
	var result := structure(level)
	for station in stations.values():
		if station.floor==level: result.append(station.foot)
	return result
func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	ground=load("res://expedition/art/home/yard-ground-v1.png"); floor_tile=load("res://expedition/art/school/floor-v1.png"); wall_texture=load("res://expedition/art/school/wall-v1.png")
	fence_texture=load("res://expedition/art/home/wood-fence-v1.png")
	city_backdrop=load("res://expedition/art/home/city-ruins-v1.png")
	ground_canvas.z_index=-100; ground_canvas.draw.connect(draw_ground); add_child(ground_canvas)
	store_closed=load("res://expedition/art/school/container-file-closed-v1.png"); store_open=load("res://expedition/art/school/container-file-open-v1.png")
	for floor_index in [0,1,-1]:
		current_root=Node2D.new(); current_root.name="HomeLevel"+str(floor_index); add_child(current_root); levels[floor_index]=current_root
		if floor_index==0:
			add_station("bed","木床",Vector2(600,552),Rect2(578,492,44,60),"res://expedition/art/home/wood-bed-v1.png",Vector2(48,72),floor_index)
			add_station("workbench","制造台",Vector2(1056,528),Rect2(1012,512,88,16),"res://expedition/art/workbench-v1.png",Vector2(96,64),floor_index)
			add_station("storage","共享材料柜",Vector2(1152,528),Rect2(1137,512,30,16),"res://expedition/art/school/container-file-closed-v1.png",Vector2(40,52),floor_index)
			stations.gate={"id":"gate","name":"院门 · 出发","position":Vector2(876,1248),"foot":Rect2(816,1240,120,8),"floor":0}
			add_portal("stairs_up","上楼",Vector2(1104,816),1,Vector2(1104,876),floor_index)
			add_portal("stairs_down","地下室",Vector2(600,816),-1,Vector2(600,876),floor_index)
		else:
			add_portal("return_"+str(floor_index),"返回一楼",Vector2(1104,816) if floor_index==1 else Vector2(600,816),0,Vector2(1104,876) if floor_index==1 else Vector2(600,876),floor_index)
		for rect in structure(floor_index):
			add_body(rect,floor_index)
		for station in stations.values():
			if station.floor==floor_index: add_body(station.foot,floor_index)
		for rect in building_walls(floor_index): make_wall(rect,floor_index)
		var railings := fences(floor_index)
		if floor_index==0: railings.append(stations.gate.foot)
		for rect in railings: make_fence(rect)
	refresh()
func add_body(rect: Rect2,floor_index: int) -> void:
	var body:=StaticBody2D.new(); body.collision_layer=0; body.collision_mask=0; body.position=rect.get_center(); body.set_meta("floor",floor_index)
	var shape:=RectangleShape2D.new(); shape.size=rect.size; var collider:=CollisionShape2D.new(); collider.shape=shape; body.add_child(collider); current_root.add_child(body); bodies.append(body)
func add_station(id: String,title: String,point: Vector2,foot: Rect2,path: String,size: Vector2,floor_index := 0) -> void:
	var prop:=Sprite2D.new(); prop.texture=load(path); prop.position=point; prop.centered=false; prop.scale=size/prop.texture.get_size(); prop.offset=Vector2(-prop.texture.get_width()/2.0,-prop.texture.get_height()); prop.z_index=int(point.y)
	current_root.add_child(prop)
	stations[id]={"id":id,"name":title,"position":point,"foot":foot,"sprite":prop,"size":size,"floor":floor_index}
	var label:=Label.new(); label.text=title; label.theme=arena.ui.panel.theme; label.position=point+Vector2(-36,4); label.add_theme_font_size_override("font_size",9); label.mouse_filter=Control.MOUSE_FILTER_IGNORE; label.z_index=2000; current_root.add_child(label); stations[id].label=label
func add_portal(id: String,title: String,point: Vector2,to: int,arrival: Vector2,floor_index: int) -> void:
	var direction: String="up" if to>floor_index else "down"
	var path: String="res://expedition/art/home/wood-stairs-"+direction+"-v1.png"
	var size:=Vector2(72,88) if direction=="up" else Vector2(72,72)
	if id=="stairs_down": path="res://expedition/art/home/basement-hatch-v1.png"; size=Vector2(64,48)
	add_station(id,title,point,Rect2(point-Vector2(30,16),Vector2(60,16)),path,size,floor_index)
	stations[id].to=to; stations[id].arrival=arrival
func refresh() -> void:
	visible=arena.phase=="home"; pending=""
	for key in levels: levels[key].visible=visible and key==level
	for body in bodies: body.collision_layer=1 if visible and int(body.get_meta("floor"))==level else 0
	for body in arena.legacy_world_bodies: body.collision_layer=0 if visible else 1
	for piece in arena.legacy_world_visuals: piece.visible=not visible
	ground_canvas.queue_redraw()
	if visible: apply_geometry()
func apply_geometry() -> void:
	arena.world_size=SIZE; arena.walls.assign(geometry())
	if level==0:
		arena.camera.limit_left=0; arena.camera.limit_top=0; arena.camera.limit_right=SIZE.x; arena.camera.limit_bottom=SIZE.y
	else:
		arena.camera.limit_left=int(HOUSE.position.x)-48; arena.camera.limit_top=int(HOUSE.position.y)-48; arena.camera.limit_right=int(HOUSE.end.x)+48; arena.camera.limit_bottom=int(HOUSE.end.y)+48
	arena._build_navigation()
func change_level(target: int,arrival: Vector2) -> bool:
	if arena.phase!="home" or target not in [-1,0,1] or arena.ui.menu_open or arena.ui.workbench.active: return false
	arena.stop_sleep(); arena.cancel_command(); level=target; refresh()
	arena.player.position=arrival; arena.player.velocity=Vector2.ZERO; arena.camera.reset_physics_interpolation(); arena.camera.reset_smoothing(); arena._update_sprite(); arena.publish_presentation(); arena.ui.queue_redraw()
	return true
func approach(id: String,from: Vector2) -> Vector2:
	var rect: Rect2=stations[id].foot
	var point:=from.clamp(rect.position,rect.end); var away:=point.direction_to(from)
	if away==Vector2.ZERO: away=Vector2.DOWN
	return (point+away*24).clamp(Vector2(42,42),Vector2(SIZE)-Vector2(42,42))
func accessible(id: String) -> bool:
	if arena.phase!="home" or not stations.has(id) or stations[id].floor!=level: return false
	var rect: Rect2=stations[id].foot; var nearest: Vector2=arena.player.position.clamp(rect.position,rect.end)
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
		if entry.floor!=level: continue
		var size: Vector2=entry.get("size",Vector2(120,32))
		if Rect2(entry.position-Vector2(size.x/2,size.y),size).has_point(point): return id
	return ""
func command(id: String) -> void:
	if not stations.has(id) or stations[id].floor!=level: return
	arena.cancel_command(); pending=id
func interact(id: String) -> bool:
	if not accessible(id): return false
	pending=""; arena.intent=""; arena.player.velocity=Vector2.ZERO
	if stations[id].has("to"): return change_level(stations[id].to,stations[id].arrival)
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
func make_wall(rect: Rect2,floor_index: int) -> void:
	var piece:=Node2D.new(); piece.position=rect.position; piece.z_index=int(rect.end.y); piece.set_meta("rect",rect); piece.set_meta("floor",floor_index)
	piece.draw.connect(func():
		if rect.size.x>rect.size.y:
			var x:=0.0
			while x<rect.size.x:
				var width:=minf(48,rect.size.x-x); piece.draw_texture_rect_region(wall_texture,Rect2(x,-24,width,36),Rect2(8,12,width,36)); x+=width
			piece.draw_rect(Rect2(0,-25,rect.size.x,3),Color("c2b69a"))
		else:
			piece.draw_rect(Rect2(Vector2.ZERO,rect.size),Color("8c907b")); piece.draw_rect(Rect2(2,0,rect.size.x-4,rect.size.y),Color("b7b398")))
	current_root.add_child(piece); wall_pieces.append(piece)
func tile(rect: Rect2,texture: Texture2D,tint: Color=Color.WHITE) -> void:
	for y in range(int(rect.position.y),int(rect.end.y),48):
		for x in range(int(rect.position.x),int(rect.end.x),48):
			var size:=Vector2(minf(48,rect.end.x-x),minf(48,rect.end.y-y))
			ground_canvas.draw_texture_rect_region(texture,Rect2(Vector2(x,y),size),Rect2(Vector2.ZERO,size),tint)
func draw_ground() -> void:
	ground_canvas.draw_rect(Rect2(Vector2.ZERO,Vector2(SIZE)),Color("17241e"))
	if level==0:
		ground_canvas.draw_texture_rect(city_backdrop,BACKDROP_RECT,false)
		# Narrow softened terrain band retains the clear approach space at the fence.
		for padding in [72,48,24]: tile(COMPOUND.grow(padding),ground,Color(1,1,1,0.3))
		tile(COMPOUND,ground)
		tile(HOUSE.grow(-12),floor_tile,Color("b5b7aa"))
		# No preset roads, planting beds, energy pads or room-purpose captions.
	elif level==1:
		tile(HOUSE.grow(-12),floor_tile,Color("a1aaa3")); tile(BALCONY.grow(-12),floor_tile,Color("c2c5b1"))
	else: tile(HOUSE.grow(-12),floor_tile,Color("7b8a83"))
func environment() -> Dictionary:
	var hour: float=fmod(arena.world_time/3600.0,24.0)
	var daylight: float=clampf(sin((hour-6.0)*PI/12.0),0,1)
	var indoor: bool=level==-1 or (level==0 and HOUSE.has_point(arena.player.position)) or (level==1 and not BALCONY.has_point(arena.player.position))
	var light_level: int=0 if level==-1 or hour<6 or hour>=18 else (1 if indoor else 2)
	var light: float=0 if light_level==0 else (25 if light_level==1 else 100)
	var temperature: float=16 if level==-1 else (20 if indoor else 14+8*daylight)
	var place:="院子"
	if level==-1: place="地下室"
	elif level==1: place="二楼" if indoor else "阳台"
	elif indoor: place="一楼"
	elif not COMPOUND.has_point(arena.player.position): place="院外"
	return {"location":"家园 · "+place,"light":roundi(light),"light_level":light_level,"temperature_level":0,"temperature":snappedf(temperature,0.1),"prototype":true}
func _physics_process(delta: float) -> void:
	if not visible: return
	update_appearance()
	var player_bounds:=Rect2(arena.player.position+Vector2(-10,-44),Vector2(20,46))
	for entry in stations.values():
		if not entry.has("sprite") or entry.floor!=level: continue
		var size: Vector2=entry.size; var bounds:=Rect2(entry.position-Vector2(size.x/2,size.y),size)
		var blocks: bool=entry.position.y>arena.player.position.y and bounds.intersects(player_bounds)
		entry.sprite.modulate.a=move_toward(entry.sprite.modulate.a,0.25 if blocks else 1.0,delta*5); entry.label.visible=accessible(entry.id)
	for piece in wall_pieces:
		if int(piece.get_meta("floor"))!=level: continue
		var r: Rect2=piece.get_meta("rect")
		var front: bool=r.size.x>r.size.y and r.position.y>arena.player.position.y and r.position.y-arena.player.position.y<52 and arena.player.position.x>r.position.x-12 and arena.player.position.x<r.end.x+12 and HOUSE.has_point(arena.player.position)
		piece.modulate.a=move_toward(piece.modulate.a,0.25 if front else 1.0,delta*5)
func update_appearance() -> void:
	if not stations.has("storage"): return
	var opened: bool=arena.phase=="home" and arena.ui.menu_open and arena.ui.page=="storage" and accessible("storage")
	stations.storage.sprite.texture=store_open if opened else store_closed
func make_fence(rect: Rect2) -> void:
	var piece:=Node2D.new(); piece.position=rect.position; piece.z_index=int(rect.end.y)
	piece.draw.connect(func():
		if rect.size.x>rect.size.y:
			var x:=0.0
			while x<rect.size.x:
				var width:=minf(96,rect.size.x-x); piece.draw_texture_rect_region(fence_texture,Rect2(x,-36,width,48),Rect2(0,0,width,48)); x+=width
		else:
			piece.draw_line(Vector2(3,0),Vector2(3,rect.size.y),Color("795232"),3)
			piece.draw_line(Vector2(8,0),Vector2(8,rect.size.y),Color("a47b4c"),2)
			for y in range(0,int(rect.size.y)+1,48): piece.draw_texture_rect_region(fence_texture,Rect2(-1,y-36,14,48),Rect2(0,0,10,48)))
	current_root.add_child(piece)
