extends Node2D
## Original campus road and furniture presentation, no navigation or resource state.
const ROADS=[Rect2(1440,0,288,2808),Rect2(3264.48,0,119.52,2736),Rect2(0,1296,4608,288),Rect2(0,2736,4608,288),Rect2(2088,1200.24,720,1800),Rect2(72,1656,216,1080)]
const ROAD_NAMES=["西后勤路","东体育路","北侧横路","南侧横路","前庭主路","西侧便道"]
const ROAD_COLORS=[Color("777e71"),Color("7e8b80"),Color("848775"),Color("848775"),Color("98947e"),Color("7d826f")]
const Sight=preload("res://expedition/school_visibility.gd")
var arena
var props: Array=[]
var connectors: Array[Rect2]=[]
var visibility_material:=ShaderMaterial.new()
func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	visibility_material.shader=preload("res://expedition/prop_visibility.gdshader")
	for i in range(arena.Layout.furniture(0).size()):
		var foot: Rect2=arena.Layout.furniture(0)[i].rect
		var prop:=Node2D.new();prop.position=foot.position;prop.z_index=int(foot.end.y)
		prop.material=visibility_material
		prop.set_meta("footprint",foot);prop.set_meta("kind","planter" if i<4 else "shelter")
		prop.draw.connect(func():paint_prop(prop,foot.size,i<4));add_child(prop);props.append(prop)
	for entry in arena.portals:
		if entry.floor!=0:continue
		var p: Vector2=entry.position;var best:=Vector2.ZERO;var distance:=INF
		if entry.to==8:
			connectors.append(Rect2(684,2448,468,72));connectors.append(Rect2(1080,2484,72,324));continue
		for road in ROADS:
			var candidate:=Vector2(clampf(p.x,road.position.x,road.end.x),clampf(p.y,road.position.y,road.end.y))
			if p.distance_squared_to(candidate)<distance:distance=p.distance_squared_to(candidate);best=candidate
		connectors.append(Rect2(p-Vector2(36,36),Vector2(72,72)).merge(Rect2(best-Vector2(36,36),Vector2(72,72))))
	refresh()
func refresh() -> void:
	visible=arena.phase=="field" and arena.current_floor==0
	update_visibility();queue_redraw()
func _physics_process(_delta: float) -> void:
	if visible and not get_tree().paused:update_visibility()
func update_visibility() -> void:
	# Cull only when the entire painted bounds is outside the sight circle.
	# The material clips the remaining pixels against the same walls and radius.
	var radius: float=Sight.SIGHT_RADIUS
	var packed:=PackedVector4Array()
	var walls: Array=arena.Layout.architectural_walls(arena.current_floor)
	if arena.doors!=null:walls.append_array(arena.doors.closed_rects())
	assert(walls.size()<=128,"Prop visibility blocker uniform capacity exceeded")
	for wall in walls:packed.append(Vector4(wall.position.x,wall.position.y,wall.end.x,wall.end.y))
	while packed.size()<128:packed.append(Vector4.ZERO)
	visibility_material.set_shader_parameter("observer",arena.player.position)
	visibility_material.set_shader_parameter("sight_radius",radius)
	visibility_material.set_shader_parameter("blockers",packed)
	visibility_material.set_shader_parameter("blocker_count",walls.size())
	for prop in props:
		var bounds: Rect2=prop.get_meta("footprint")
		var height: float=20.0 if prop.get_meta("kind")=="planter" else 32.0
		bounds.position.y-=height;bounds.size.y+=height
		var nearest:=Vector2(clampf(arena.player.position.x,bounds.position.x,bounds.end.x),clampf(arena.player.position.y,bounds.position.y,bounds.end.y))
		prop.self_modulate.a=1.0 if nearest.distance_to(arena.player.position)<=radius else 0.0
func paint_prop(prop: Node2D,size: Vector2,planter: bool) -> void:
	var height: int=20 if planter else 32
	prop.draw_rect(Rect2(0,-height,size.x,size.y+height),Color("596a50"))
	prop.draw_rect(Rect2(4,-height+4,size.x-8,size.y+height-8),Color("9b9c78") if planter else Color("687f70"))
	if planter:
		prop.draw_rect(Rect2(10,-height+10,size.x-20,size.y-3),Color("655f43"))
		for y in range(0,int(size.y)-20,32):
			for x in range(24,int(size.x)-14,40):
				prop.draw_circle(Vector2(x+((y/32 as int)%2)*8,y),15,Color("75895a"))
				prop.draw_circle(Vector2(x-4,y-4),9,Color("8b9c69"))
		prop.draw_rect(Rect2(0,size.y-12,size.x,12),Color("737b58"))
	else:
		for y in range(8,int(size.y)-8,48):
			prop.draw_line(Vector2(8,y),Vector2(size.x-8,y),Color("a3ad91"),3)
		for x in [8,size.x-12]:prop.draw_rect(Rect2(x,-24,4,size.y+24),Color("c1bd96"))
		prop.draw_rect(Rect2(0,size.y-12,size.x,12),Color("435d4f"))
func paved(point: Vector2) -> bool:
	for road in ROADS:
		if road.has_point(point):return true
	for path in connectors:
		if path.has_point(point):return true
	return false
func location_label(point: Vector2) -> String:
	if Rect2(3504,1848,912,696).has_point(point):return "室外球场"
	var names: Array[String]=[]
	# The existing broad central apron is the primary outdoor reference.
	for index in [4,0,1,2,3,5]:
		if ROADS[index].has_point(point):names.append(ROAD_NAMES[index])
	if not names.is_empty():return " / ".join(names)
	for path in connectors:
		if path.has_point(point):return "建筑入口步道"
	for index in [4,0,1,2,3,5]:
		if ROADS[index].grow(8).has_point(point):return ROAD_NAMES[index]+"边"
	return "草地"
func paving(rect: Rect2,color:=Color("92917c")) -> void:
	draw_rect(rect,color)
	for y in range(ceili(rect.position.y/48.0)*48,int(rect.end.y),48):
		draw_line(Vector2(rect.position.x,y),Vector2(rect.end.x,y),color.darkened(.12),1)
	for x in range(ceili(rect.position.x/48.0)*48,int(rect.end.x),48):
		draw_line(Vector2(x,rect.position.y),Vector2(x,rect.end.y),color.darkened(.12),1)
	# Small deterministic wear stays quieter than characters and furniture.
	for y in range(ceili(rect.position.y/96.0)*96,int(rect.end.y)-8,96):
		for x in range(ceili(rect.position.x/96.0)*96,int(rect.end.x)-12,96):
			var offset:=Vector2((x*7+y*3)%23+4,(x+y*11)%19+4)
			if rect.has_point(Vector2(x,y)+offset+Vector2(8,2)):
				draw_rect(Rect2(Vector2(x,y)+offset,Vector2(8,2)),color.darkened(.06))
func paving_border(rect: Rect2) -> void:
	# Outline only exposed union edges, never across another road or entrance.
	for horizontal in [true,false]:
		var start: float=rect.position.x if horizontal else rect.position.y
		var finish: float=rect.end.x if horizontal else rect.end.y
		for value in range(int(start),ceili(finish),24):
			var end: float=minf(value+24,finish)
			for far in [false,true]:
				var edge: float=(rect.end.y if far else rect.position.y) if horizontal else (rect.end.x if far else rect.position.x)
				var center:=Vector2((value+end)*.5,edge) if horizontal else Vector2(edge,(value+end)*.5)
				var outward: Vector2=(Vector2.DOWN if far else Vector2.UP) if horizontal else (Vector2.RIGHT if far else Vector2.LEFT)
				if paved(center+outward*2):continue
				var a:=Vector2(value,edge) if horizontal else Vector2(edge,value)
				var b:=Vector2(end,edge) if horizontal else Vector2(edge,end)
				draw_line(a-outward*2,b-outward*2,Color("c1baa0") if value%48<24 else Color("aaa88d"),4)
				draw_line(a-outward*5,b-outward*5,Color("626e5a"),1)
func central_paving() -> void:
	# Non-directional inset masonry remains visible when neither plaza edge fits
	# in the normal camera. It is not a route or objective arrow.
	for x in [2352,2520]:
		draw_rect(Rect2(x,1208,12,1784),Color("c0b798"))
		draw_line(Vector2(x+3,1208),Vector2(x+3,2992),Color("8a866e"),2)
	for y in range(1248,2976,192):
		draw_rect(Rect2(2412,y,72,48),Color("aaa48a"))
		draw_rect(Rect2(2424,y+12,48,24),Color("888975"))
func _draw() -> void:
	if not visible:return
	var bounds:=Rect2(Vector2.ZERO,Vector2(arena.floor_sizes[0]))
	draw_rect(bounds,Color("4e674b"))
	for y in range(24,int(bounds.end.y),96):
		for x in range(24,int(bounds.end.x),96):
			var offset:=Vector2((x*13+y*7)%43,(x+y*3)%31)
			draw_line(Vector2(x,y)+offset,Vector2(x+3,y-5)+offset,Color("69805a"),1)
	for index in range(ROADS.size()):paving(ROADS[index],ROAD_COLORS[index])
	for connection in connectors:paving(connection.intersection(bounds))
	central_paving()
	for road in ROADS:paving_border(road)
	for connection in connectors:paving_border(connection.intersection(bounds))
	var court:=Rect2(3504,1848,912,696)
	draw_rect(court,Color("73836c"));draw_rect(court.grow(-24),Color("c4c3a0"),false,3)
	draw_line(Vector2(3528,2196),Vector2(4392,2196),Color("c4c3a0"),3)
	draw_arc(Vector2(3960,2196),72,0,TAU,48,Color("c4c3a0"),3)
	for y in [1872,2424]:draw_rect(Rect2(3840,y,240,96),Color("c4c3a0"),false,3)
	# Terrain is above the old debug footprint fill, so restore the original physical fence.
	var walls: Array=arena.Layout.architectural_walls(0)
	for i in range(5,walls.size()):
		var wall: Rect2=walls[i];draw_rect(wall,Color("b1b59a"))
		if wall.size.y>wall.size.x:
			for y in range(int(wall.position.y),int(wall.end.y),48):draw_rect(Rect2(wall.position.x-2,y,16,8),Color("6c7f69"))
		else:
			for x in range(int(wall.position.x),int(wall.end.x),48):draw_rect(Rect2(x,wall.position.y-2,8,16),Color("6c7f69"))
