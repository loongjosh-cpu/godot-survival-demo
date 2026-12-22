extends Node2D
const Grounding = preload("res://expedition/prop_grounding.gd")
const GATE_ART=[preload("res://expedition/art/home/gate-reinforced-v1.png"),preload("res://expedition/art/home/gate-armored-v1.png")]
const SIZE := Vector2i(1728,1920)
# Three stacked zones: existing house, courtyard below it, exterior defenses.
const COMPOUND := Rect2(432,960,816,480)
const DEFENSE_AREA := Rect2(432,1440,816,240)
const GATE_RECT := Rect2(816,1432,120,8)
const GATE_POINT := Vector2(876,1440)
const RAID_ORIGIN := Vector2(840,1752)
const HOUSE := Rect2(432,336,816,624)
const SHOP := Rect2(840,336,408,324) # Geometry name only; no prescribed room-purpose caption.
const BALCONY := Rect2(432,336,816,324)
const ARRIVAL := GATE_POINT-Vector2(0,44)
const RANGE := 48.0
var arena
var level := 0 # 0 ground, 1 upper floor/balcony, -1 basement
var ground: Texture2D
var floor_tile: Texture2D
var wall_texture: Texture2D
var fence_texture: Texture2D
var city_backdrop: Texture2D
const BACKDROP_RECT := Rect2(-192,-192,2112,2304)
var store_closed: Texture2D
var store_open: Texture2D
var bodies: Array = []
var wall_pieces: Array = []
var stations: Dictionary = {}
var pending := ""
var ground_canvas := Node2D.new()
var levels: Dictionary = {}
var current_root: Node2D
var gate_visual: Node2D
var work_preview := Sprite2D.new()

static func building_walls(floor_index := 0) -> Array:
	if floor_index == 1:
		return [Rect2(432,648,384,12),Rect2(936,648,312,12),Rect2(432,660,12,300),Rect2(1236,660,12,300),Rect2(432,948,816,12)]
	var south: Array = [Rect2(432,948,384,12),Rect2(936,948,312,12)] if floor_index==0 else [Rect2(432,948,816,12)]
	return [Rect2(432,336,816,12),Rect2(432,348,12,600),Rect2(1236,348,12,600)] + south
static func fences(floor_index := 0) -> Array:
	if floor_index == 1: return [Rect2(432,336,816,12),Rect2(432,348,12,300),Rect2(1236,348,12,300)]
	if floor_index == -1: return []
	return [Rect2(432,960,12,468),Rect2(1236,960,12,468),Rect2(432,1428,384,12),Rect2(936,1428,312,12)]
static func inside_home(point: Vector2) -> bool:return HOUSE.has_point(point) or COMPOUND.has_point(point)
static func ground_bounds() -> Rect2:return HOUSE.merge(COMPOUND).merge(DEFENSE_AREA).grow(24)
static func structure(floor_index := 0) -> Array: return building_walls(floor_index)+fences(floor_index)
func geometry() -> Array:return geometry_for(level)
func geometry_for(floor_index: int,ignore_id: String="") -> Array:
	var result:=structure(floor_index)
	for id in stations:
		var station: Dictionary=stations[id]
		if id!=ignore_id and station.floor==floor_index and station.get("enabled",true) and not station.get("no_collision",false):result.append(station.foot)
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
			add_station("garage","破损车库",Vector2(1128,444),Rect2(1080,348,96,96),"res://expedition/art/home/garage-damaged-v1.png",Vector2(96,108),floor_index)
			stations.gate={"id":"gate","name":"院门 · 出发","position":GATE_POINT,"foot":GATE_RECT,"floor":0}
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
	work_preview.z_index=2000; work_preview.name="WorkProduct"; work_preview.hide(); add_child(work_preview)
	refresh()
func add_body(rect: Rect2,floor_index: int) -> void:
	var body:=StaticBody2D.new(); body.collision_layer=0; body.collision_mask=0; body.position=rect.get_center(); body.set_meta("floor",floor_index)
	var shape:=RectangleShape2D.new(); shape.size=rect.size; var collider:=CollisionShape2D.new(); collider.shape=shape; body.add_child(collider); current_root.add_child(body); bodies.append(body)
func add_station(id: String,title: String,point: Vector2,foot: Rect2,path: String,size: Vector2,floor_index := 0) -> void:
	var prop:=Sprite2D.new(); prop.texture=load(path); prop.position=point; prop.centered=false; prop.scale=size/prop.texture.get_size(); prop.offset=Vector2(-prop.texture.get_width()/2.0,-prop.texture.get_height()); prop.z_index=int(point.y)
	if not ("stairs" in path or "hatch" in path or "bed" in path):
		size=Grounding.configure(prop,path,Grounding.limit(path,size))
		Grounding.contact(prop,minf(foot.size.x,size.x*0.88))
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
	for body in bodies:
		var enabled: bool=not body.get_meta("passable",false) and not body.get_meta("destroyed",false) and (not body.has_meta("merchant") or stations.merchant.get("enabled",false))
		body.collision_layer=1 if visible and int(body.get_meta("floor"))==level and enabled else 0
	for body in arena.legacy_world_bodies: body.collision_layer=0 if visible else 1
	for piece in arena.legacy_world_visuals: piece.visible=not visible
	ground_canvas.queue_redraw()
	update_work_preview()
	if visible: apply_geometry()
	if arena.raids!=null:arena.raids.nav_cache.clear();arena.raids.refresh()
func apply_geometry() -> void:
	arena.world_size=SIZE; arena.walls.assign(geometry())
	if level==0:
		arena.camera.limit_left=0; arena.camera.limit_top=0; arena.camera.limit_right=SIZE.x; arena.camera.limit_bottom=SIZE.y
	else:
		arena.camera.limit_left=int(HOUSE.position.x)-48; arena.camera.limit_top=int(HOUSE.position.y)-48; arena.camera.limit_right=int(HOUSE.end.x)+48; arena.camera.limit_bottom=int(HOUSE.end.y)+48
	arena._build_navigation()
func change_level(target: int,arrival: Vector2) -> bool:
	if arena.phase!="home" or target not in [-1,0,1] or arena.ui.menu_open or arena.ui.has_open_workbench(): return false
	arena.stop_leisure();arena.stop_sleep(); arena.cancel_command(); level=target; refresh()
	arena.player.position=arrival; arena.player.velocity=Vector2.ZERO; arena.camera.reset_physics_interpolation(); arena.camera.reset_smoothing(); arena._update_sprite(); arena.publish_presentation(); arena.ui.queue_redraw()
	return true
func approach(id: String,from: Vector2) -> Vector2:
	var rect: Rect2=stations[id].foot
	var point:=from.clamp(rect.position,rect.end); var away:=point.direction_to(from)
	if away==Vector2.ZERO: away=Vector2.DOWN
	return (point+away*24).clamp(Vector2(42,42),Vector2(SIZE)-Vector2(42,42))
func accessible(id: String) -> bool:
	if arena.phase!="home" or not stations.has(id) or stations[id].floor!=level or not stations[id].get("enabled",true): return false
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
		if entry.floor!=level or not entry.get("enabled",true): continue
		var size: Vector2=entry.get("size",Vector2(120,32))
		var bounds:=Rect2(entry.position-Vector2(size.x/2,size.y),size)
		if entry.has("sprite"):
			var local: Rect2=entry.sprite.get_rect(); bounds=Rect2(entry.position+local.position*entry.sprite.scale,local.size*entry.sprite.scale)
		if bounds.has_point(point): return id
	return ""
func command(id: String) -> void:
	if not stations.has(id) or stations[id].floor!=level or not stations[id].get("enabled",true): return
	arena.cancel_command(); pending=id
func interact(id: String) -> bool:
	if not accessible(id): return false
	if arena.training!=null and arena.training.station_id!=id:arena.training.station_id=""
	if stations[id].get("maintenance",false):arena.maintenance.open(id);return true
	if arena.armor_work!=null and arena.armor_work.jobs.has(id):arena.armor_work.open(id);return true
	if arena.leisure_kind!="" and (arena.leisure_kind!="sofa" or arena.leisure_station!=id):arena.stop_leisure()
	if not arena.defending() and arena.repairs!=null and arena.repairs.jobs.has(id):arena.repairs.open();return true
	if id=="gate" and not arena.defending() and arena.gate_work!=null and not arena.gate_work.job.is_empty():arena.gate_work.open();return true
	pending=""; arena.intent=""; arena.player.velocity=Vector2.ZERO
	if id=="garage":arena.garage.open();return true
	if id=="merchant":return arena.merchant.open()
	if stations[id].get("build_site",false):
		arena.ui.page="construction_project"; arena.ui.menu_open=true; arena.ui.construction_project=id; arena.ui.rebuild(); return true
	if stations[id].get("kind","")=="hunting_trap":arena.hunting.interact(id);return true
	if stations[id].get("kind","")=="treadmill":arena.training.open(id);return true
	if stations[id].get("kind","")=="flamer":arena.fire_defense.open(id);return true
	if stations[id].get("kind","")=="soundwall":arena.maintenance.open(id);return true
	if stations[id].get("kind","")=="drone_platform":arena.logistics.open(id);return true
	if stations[id].get("kind","")=="network_station":arena.logistics.market.open_at(id);return true
	if stations[id].get("kind","") in ["rain_collector","water_tank","weather_station"]:arena.utilities.open(id);return true
	if stations[id].get("kind","")=="sofa":
		if arena.leisure_kind!="sofa" or arena.leisure_station!=id:arena.begin_leisure("sofa",id)
		return true
	if id=="bed" or stations[id].get("kind","")=="bed":
		if arena.sleeping:arena.stop_sleep()
		else:arena.open_sleep(id)
		return true
	if stations[id].get("kind","")=="power": arena.power.open(id); return true
	if stations[id].get("kind","")=="sandbag":
		arena.message("沙包耐久 %d/%d · 使用维修包维修" % [stations[id].get("health",400),stations[id].get("max_health",400)]);return true
	if stations[id].get("kind","")=="barbed_wire":
		arena.message("铁丝网 · 丧尸减速50%，不影响玩家 · 耐久 %d/%d" % [stations[id].get("health",80),stations[id].get("max_health",80)]);return true
	if stations[id].get("kind","") in ["turret","railgun"]:arena.power.open(id);return true
	if stations[id].get("kind","") in ["workbench","planter","kitchen","electric_kitchen","well","furnace","sewing","mill","medical","distiller","brewer","composter","drying","pickling","butcher"]:
		arena.homestead.open(id); return true
	if stations[id].has("grid"):
		arena.construction.selected_storage=id; arena.ui.page="storage"; arena.ui.menu_open=true; arena.ui.rebuild(); return true
	if stations[id].has("to"): return change_level(stations[id].to,stations[id].arrival)
	match id:
		"workbench": arena.ui.workbench.open()
		"storage": arena.construction.selected_storage="storage"; arena.stop_sleep(); arena.ui.page="storage"; arena.ui.menu_open=true; arena.ui.rebuild()
		"bed":
			if arena.sleeping: arena.stop_sleep()
			else: arena.begin_sleep()
		"gate":
			if arena.defending() and arena.raids!=null:arena.raids.begin_gate()
			else:arena.stop_sleep(); arena.ui.page="departure"; arena.ui.menu_open=true; arena.ui.rebuild()
	return true
func movement() -> Vector2:
	var manual:=Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
	if manual!=Vector2.ZERO:
		arena.cancel_command()
		if arena.sleeping: arena.stop_sleep()
		arena.stop_leisure()
		return manual
	if arena.sleeping: return Vector2.ZERO
	if arena.intent=="pickup" and arena.drops!=null: return arena.drops.movement()
	if arena.intent=="enemy" and arena.defending():
		var enemy=arena.target_enemy
		if not is_instance_valid(enemy) or enemy.health<=0 or not enemy.visible:arena.cancel_command();return Vector2.ZERO
		if arena.player.position.distance_to(enemy.position)<=float(arena.WEAPONS[arena.weapon_index].reach)+6 and arena.clear_line(arena.player.position,enemy.position):
			arena.facing=arena.cardinal(enemy.position-arena.player.position);arena.cancel_command();arena.request_attack();return Vector2.ZERO
		return arena.path_direction(arena.player.position,enemy.position)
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
		var backdrop_scale: float=maxf(BACKDROP_RECT.size.x/city_backdrop.get_width(),BACKDROP_RECT.size.y/city_backdrop.get_height())
		var backdrop_size: Vector2=city_backdrop.get_size()*backdrop_scale
		ground_canvas.draw_texture_rect(city_backdrop,Rect2(BACKDROP_RECT.get_center()-backdrop_size/2,backdrop_size),false)
		# Narrow softened terrain band retains the clear approach space at the fence.
		for padding in [72,48,24]: tile(COMPOUND.grow(padding),ground,Color(1,1,1,0.3))
		for padding in [48,24]:tile(DEFENSE_AREA.grow(padding),ground,Color(1,1,1,0.3))
		tile(COMPOUND,ground)
		tile(DEFENSE_AREA,ground)
		tile(HOUSE.grow(12),ground)
		tile(HOUSE.grow(-12),floor_tile,Color("b5b7aa"))
		# No preset roads, planting beds, energy pads or room-purpose captions.
	elif level==1:
		tile(HOUSE.grow(-12),floor_tile,Color("a1aaa3")); tile(BALCONY.grow(-12),floor_tile,Color("c2c5b1"))
	else: tile(HOUSE.grow(-12),floor_tile,Color("7b8a83"))
var light_weather:="clear" # Explicit override helper retained for deterministic fixtures.
func set_light_weather(value: String) -> bool:
	if value not in ["clear","cloudy","rain"]:return false
	light_weather=value
	if arena.weather!=null:arena.weather.force(value,false)
	if arena.power!=null:arena.power.dispatch(arena.world_time)
	return true
func environment() -> Dictionary: return environment_at(arena.player.position,level,arena.world_time)
func environment_at(point: Vector2,floor_index: int,time: float) -> Dictionary:
	var level: int=floor_index
	var hour: float=fmod(time/3600.0,24.0)
	var daylight: float=clampf(sin((hour-6.0)*PI/12.0),0,1)
	var indoor: bool=level==-1 or (level==0 and HOUSE.has_point(point)) or (level==1 and not BALCONY.has_point(point))
	var location_bonus: int=-1 if level==-1 else 0 if indoor else 1
	var weather_kind: String=str(arena.weather.at(time).kind)
	var weather_bonus: int=int({"clear":0,"cloudy":-1,"rain":-2}.get(weather_kind,0))
	var light_level: int=0 if hour<6 or hour>=18 else clampi(1+location_bonus+weather_bonus,0,2)
	var light: float=0 if light_level==0 else (25 if light_level==1 else 100)
	var temperature: float=arena.weather.scene_temperature(time,level,indoor)
	var place:="院子"
	if level==-1: place="地下室"
	elif level==1: place="二楼" if indoor else "阳台"
	elif indoor: place="一楼"
	elif not COMPOUND.has_point(point): place="院外"
	return {"location":"家园 · "+place,"light":roundi(light),"light_level":light_level,"temperature":snappedf(temperature,0.1),"indoor":indoor,"weather":weather_kind,"prototype":false}
func _physics_process(delta: float) -> void:
	if not visible: return
	update_appearance()
	update_work_preview()
	var player_bounds:=Rect2(arena.player.position+Vector2(-10,-44),Vector2(20,46))
	for entry in stations.values():
		if not entry.has("sprite") or entry.floor!=level: continue
		var local: Rect2=entry.sprite.get_rect(); var bounds:=Rect2(entry.position+local.position*entry.sprite.scale,local.size*entry.sprite.scale)
		var blocks: bool=entry.position.y>arena.player.position.y and bounds.intersects(player_bounds)
		entry.sprite.modulate.a=move_toward(entry.sprite.modulate.a,0.25 if blocks else (0.55 if entry.get("build_site",false) else 1.0),delta*5); entry.label.visible=accessible(entry.id) and not ((arena.sleeping and arena.sleep_station==entry.id) or (arena.leisure_kind!="" and arena.leisure_station==entry.id) or (arena.training!=null and arena.training.station_id==entry.id))
	for piece in wall_pieces:
		if int(piece.get_meta("floor"))!=level: continue
		var r: Rect2=piece.get_meta("rect")
		var front: bool=r.size.x>r.size.y and r.position.y>arena.player.position.y and r.position.y-arena.player.position.y<52 and arena.player.position.x>r.position.x-12 and arena.player.position.x<r.end.x+12 and HOUSE.has_point(arena.player.position)
		piece.modulate.a=move_toward(piece.modulate.a,0.25 if front else 1.0,delta*5)
func update_work_preview() -> void:
	var order=arena.ui.workbench.order
	work_preview.visible=not stations.workbench.get("destroyed",false) and arena.phase=="home" and level==0 and order.state in ["ready","working"] and not order.recipe.is_empty()
	if not work_preview.visible: return
	var id: String=order.recipe.outputs.keys()[0]; var texture: Texture2D=arena.ui.icon(id)
	work_preview.texture=texture; work_preview.scale=Vector2(18,18)/texture.get_size()
	work_preview.position=stations.workbench.position+Vector2(0,-74)
func update_appearance() -> void:
	if not stations.has("storage"): return
	var opened: bool=arena.phase=="home" and arena.ui.menu_open and arena.ui.page=="storage" and accessible("storage") and (arena.construction==null or arena.construction.selected_storage=="storage")
	stations.storage.sprite.texture=store_open if opened else store_closed
	for entry in stations.values():
		if entry.get("kind","")!="cold_storage": continue
		var showing: bool=arena.phase=="home" and arena.ui.menu_open and arena.ui.page=="storage" and arena.construction.selected_storage==entry.id and accessible(entry.id)
		var path: String=entry.build_spec.art
		entry.sprite.texture=load(path.replace("-closed-","-open-") if showing else path)
		Grounding.configure(entry.sprite,path,Grounding.limit(path,entry.size))
func make_fence(rect: Rect2) -> void:
	var piece:=Node2D.new(); piece.position=rect.position; piece.z_index=int(rect.end.y)
	piece.draw.connect(func():
		if stations.has("gate") and rect==stations.gate.foot and int(stations.gate.get("tier",0))>0:
			piece.draw_texture_rect(GATE_ART[int(stations.gate.tier)-1],Rect2(0,-36,rect.size.x,48),false);return
		if rect.size.x>rect.size.y:
			var x:=0.0
			while x<rect.size.x:
				var width:=minf(96,rect.size.x-x); piece.draw_texture_rect_region(fence_texture,Rect2(x,-36,width,48),Rect2(0,0,width,48)); x+=width
		else:
			piece.draw_line(Vector2(3,0),Vector2(3,rect.size.y),Color("795232"),3)
			piece.draw_line(Vector2(8,0),Vector2(8,rect.size.y),Color("a47b4c"),2)
			for y in range(0,int(rect.size.y)+1,48): piece.draw_texture_rect_region(fence_texture,Rect2(-1,y-36,14,48),Rect2(0,0,10,48)))
	current_root.add_child(piece)
	if stations.has("gate") and rect==stations.gate.foot:gate_visual=piece

