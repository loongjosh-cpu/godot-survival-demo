extends "res://expedition/school_demo_ground_art.gd"
## Reviewed terrain materials stored in the project; legacy geometry remains in the base class.
const MATERIAL_ROOT="res://expedition/art/school/materials-v1/ground/"
const PERIOD:=384.0
const GRASS_PERIOD:=768.0
var samples: Dictionary={}
var planter_textures: Array[Texture2D]=[]
var shelter_texture: Texture2D
var boundary_textures: Dictionary={}
var curb_edges: Array=[]
func _ready() -> void:
	for key in ["curb","fence-horizontal","fence-vertical"]:
		boundary_textures[key]=load("res://expedition/art/school/materials-v1/boundary/"+key+".png")
	for i in range(4):planter_textures.append(load("res://expedition/art/school/materials-v1/garden/planter-"+str(i)+".png"))
	shelter_texture=load("res://expedition/art/school/materials-v1/garden/shelter.png")
	for key in ["concrete","asphalt","grass","grass-fringe-n","grass-fringe-s","grass-fringe-w","grass-fringe-e"]:
		var filename: String=key+"-atlas.png" if key in ["concrete","asphalt","grass"] else key+".png"
		samples[key]=load("res://expedition/art/school/materials-v1/landscape/grass-atlas-v2.png" if key=="grass" else MATERIAL_ROOT+filename)
	super._ready()
	build_curb_edges()
	for i in range(props.size()):props[i].set_meta("material_variant",i);props[i].queue_redraw()
func paint_prop(prop: Node2D,size: Vector2,planter: bool) -> void:
	var height: float=20 if planter else 32
	var texture: Texture2D=planter_textures[int(prop.get_meta("material_variant",0))%4] if planter else shelter_texture
	# Reuse the original Node2D draw callback/material, so per-pixel visibility stays identical.
	prop.draw_texture_rect(texture,Rect2(0,-height,size.x,size.y+height),false)
func surface(rect: Rect2,kind: String,tint:=Color.WHITE) -> void:
	var texture: Texture2D=samples[kind]
	var period: float=GRASS_PERIOD if kind=="grass" else PERIOD
	for y in range(floori(rect.position.y/period)*int(period),ceili(rect.end.y),int(period)):
		for x in range(floori(rect.position.x/period)*int(period),ceili(rect.end.x),int(period)):
			var tile:=Rect2(x,y,period,period).intersection(rect)
			if tile.size.x<=0 or tile.size.y<=0:continue
			var density: float=texture.get_width()/period
			var source:=Rect2((tile.position-Vector2(x,y))*density,tile.size*density)
			draw_texture_rect_region(texture,tile,source,tint)
func paving(rect: Rect2,color:=Color("92917c")) -> void:
	var service: bool=color==ROAD_COLORS[0] or color==ROAD_COLORS[2] or color==ROAD_COLORS[3]
	surface(rect,"asphalt" if service else "concrete")
func central_paving() -> void:
	pass # No repeated square medallions or painted navigation bands.
func paving_border(rect: Rect2) -> void:
	pass # The union outline is drawn once, after all road and entrance surfaces.
func build_curb_edges() -> void:
	curb_edges.clear()
	var bounds:=Rect2(Vector2.ZERO,Vector2(arena.floor_sizes[0]))
	var areas: Array[Rect2]=[]
	for road in ROADS:areas.append(road.intersection(bounds))
	for path in connectors:areas.append(path.intersection(bounds))
	var groups: Dictionary={}
	for rect in areas:
		for horizontal in [true,false]:
			for far in [false,true]:
				var edge: float=(rect.end.y if far else rect.position.y) if horizontal else (rect.end.x if far else rect.position.x)
				var start: float=rect.position.x if horizontal else rect.position.y
				var end: float=rect.end.x if horizontal else rect.end.y
				var intervals: Array[Vector2]=[Vector2(start,end)]
				var probe: float=edge+(.05 if far else -.05)
				for other in areas:
					if not (probe>=(other.position.y if horizontal else other.position.x) and probe<(other.end.y if horizontal else other.end.x)):continue
					var cut_start: float=other.position.x if horizontal else other.position.y
					var cut_end: float=other.end.x if horizontal else other.end.y
					var remaining: Array[Vector2]=[]
					for interval in intervals:
						if cut_end<=interval.x or cut_start>=interval.y:remaining.append(interval);continue
						if cut_start>interval.x:remaining.append(Vector2(interval.x,cut_start))
						if cut_end<interval.y:remaining.append(Vector2(cut_end,interval.y))
					intervals=remaining
				var key:=Vector3(1 if horizontal else 0,edge,1 if far else 0)
				if not groups.has(key):groups[key]=[]
				groups[key].append_array(intervals)
	# Coalesce shared collinear edges so overlap never doubles the curb or fringe.
	for key in groups:
		var spans: Array=groups[key];spans.sort_custom(func(a,b):return a.x<b.x)
		var merged: Array[Vector2]=[]
		for span in spans:
			if not merged.is_empty() and span.x<=merged[-1].y+.001:merged[-1].y=maxf(merged[-1].y,span.y)
			else:merged.append(span)
		var horizontal: bool=key.x==1;var far: bool=key.z==1
		var outward: Vector2=(Vector2.DOWN if far else Vector2.UP) if horizontal else (Vector2.RIGHT if far else Vector2.LEFT)
		for span in merged:
			curb_edges.append({"a":Vector2(span.x,key.y) if horizontal else Vector2(key.y,span.x),"b":Vector2(span.y,key.y) if horizontal else Vector2(key.y,span.y),"outward":outward})
func boundary_surface(rect: Rect2,key: String) -> void:
	var texture: Texture2D=boundary_textures[key]
	var period:=texture.get_size()/3.0
	for y in range(floori(rect.position.y/period.y),ceili(rect.end.y/period.y)):
		for x in range(floori(rect.position.x/period.x),ceili(rect.end.x/period.x)):
			var origin:=Vector2(x,y)*period
			var part:=Rect2(origin,period).intersection(rect)
			draw_texture_rect_region(texture,part,Rect2((part.position-origin)*3,part.size*3))
func draw_curb_edges() -> void:
	for span in curb_edges:
		var a: Vector2=span.a;var b: Vector2=span.b;var outward: Vector2=span.outward
		var horizontal: bool=is_equal_approx(a.y,b.y)
		var rect:=Rect2(a.min(a-outward*6),b.max(b-outward*6)-a.min(a-outward*6))
		if horizontal:boundary_surface(rect,"curb")
		else:
			# Rotate the same strip by drawing in a swapped coordinate frame; no stretched pixels.
			draw_set_transform(Vector2.ZERO,PI/2)
			boundary_surface(Rect2(rect.position.y,-rect.end.x,rect.size.y,rect.size.x),"curb")
			draw_set_transform(Vector2.ZERO)
		var direction: String=("s" if outward.y>0 else "n") if horizontal else ("e" if outward.x>0 else "w")
		var start: float=a.x if horizontal else a.y;var end: float=b.x if horizontal else b.y
		var value: float=start
		while value<end:
			var length: float=minf(24,end-value)
			var fringe:=Rect2(value,a.y-1 if outward.y>0 else a.y-5,length,6) if horizontal else Rect2(a.x-1 if outward.x>0 else a.x-5,value,6,length)
			draw_texture_rect(samples["grass-fringe-"+direction],fringe,false,Color(1,1,1,.65))
			value+=length
func _draw() -> void:
	if not visible or samples.is_empty():return
	var bounds:=Rect2(Vector2.ZERO,Vector2(arena.floor_sizes[0]))
	surface(bounds,"grass")
	for index in range(ROADS.size()):paving(ROADS[index],ROAD_COLORS[index])
	for connection in connectors:
		var color:=Color("92917c")
		# A connector fully inside an asphalt road is the same surface, not an isolated slab.
		for index in [0,2,3]:
			if ROADS[index].encloses(connection):color=ROAD_COLORS[index];break
		paving(connection.intersection(bounds),color)
	draw_curb_edges()
	# Soft contact darkness belongs to already-known static building footprints.
	for index in range(5):
		var building: Rect2=arena.Layout.architectural_walls(0)[index]
		draw_rect(Rect2(building.position+Vector2(8,10),building.size),Color(0.05,0.07,0.04,.12))
	var court:=Rect2(3504,1848,912,696)
	surface(court,"asphalt",Color(.96,1.06,.99))
	draw_rect(court.grow(-24),Color("c4c3a0"),false,3)
	draw_line(Vector2(3528,2196),Vector2(4392,2196),Color("c4c3a0"),3)
	draw_arc(Vector2(3960,2196),72,0,TAU,48,Color("c4c3a0"),3)
	for y in [1872,2424]:draw_rect(Rect2(3840,y,240,96),Color("c4c3a0"),false,3)
	var walls: Array=arena.Layout.architectural_walls(0)
	for index in range(5,walls.size()):
		var wall: Rect2=walls[index]
		boundary_surface(wall,"fence-vertical" if wall.size.y>wall.size.x else "fence-horizontal")
		if wall.size.y>wall.size.x:
			for y in range(int(wall.position.y),int(wall.end.y),48):surface(Rect2(wall.position.x-2,y,16,8),"concrete",Color(.90,.96,.89))
		else:
			for x in range(int(wall.position.x),int(wall.end.x),48):surface(Rect2(x,wall.position.y-2,8,16),"concrete",Color(.90,.96,.89))
