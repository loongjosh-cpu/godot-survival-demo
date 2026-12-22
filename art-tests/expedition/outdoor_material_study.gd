extends "res://expedition/school_demo_ground_art.gd"
## Candidate-only renderer. The default school does not load this script.
const MATERIAL_ROOT="D:/AI-Art/ComfyUI/output/outdoor-material-study-v1/"
const PERIOD:=384.0
var samples: Dictionary={}
func _ready() -> void:
	for key in ["concrete","asphalt","grass","grass-fringe-n","grass-fringe-s","grass-fringe-w","grass-fringe-e"]:
		var filename: String=key+"-atlas.png" if key in ["concrete","asphalt","grass"] else key+".png"
		var image:=Image.load_from_file(MATERIAL_ROOT+filename)
		assert(image!=null);samples[key]=ImageTexture.create_from_image(image)
	super._ready()
func surface(rect: Rect2,kind: String,tint:=Color.WHITE) -> void:
	var texture: Texture2D=samples[kind]
	for y in range(floori(rect.position.y/PERIOD)*int(PERIOD),ceili(rect.end.y),int(PERIOD)):
		for x in range(floori(rect.position.x/PERIOD)*int(PERIOD),ceili(rect.end.x),int(PERIOD)):
			var tile:=Rect2(x,y,PERIOD,PERIOD).intersection(rect)
			if tile.size.x<=0 or tile.size.y<=0:continue
			var density: float=texture.get_width()/PERIOD
			var source:=Rect2((tile.position-Vector2(x,y))*density,tile.size*density)
			draw_texture_rect_region(texture,tile,source,tint)
func paving(rect: Rect2,color:=Color("92917c")) -> void:
	var service: bool=color==ROAD_COLORS[0] or color==ROAD_COLORS[2] or color==ROAD_COLORS[3]
	surface(rect,"asphalt" if service else "concrete")
func central_paving() -> void:
	pass # No repeated square medallions or painted navigation bands.
func paving_border(rect: Rect2) -> void:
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
				var curb:=Rect2(value,edge-6 if far else edge,end-value,6) if horizontal else Rect2(edge-6 if far else edge,value,6,end-value)
				surface(curb,"concrete",Color(1.10,1.10,1.07))
				var a:=Vector2(value,edge) if horizontal else Vector2(edge,value)
				var b:=Vector2(end,edge) if horizontal else Vector2(edge,end)
				draw_line(a-outward*6,b-outward*6,Color(0.12,0.14,0.10,0.32),1)
				if value%48==0:draw_line(a,a-outward*5,Color(0.18,0.19,0.15,0.35),1)
				var direction: String=("s" if far else "n") if horizontal else ("e" if far else "w")
				var fringe:=Rect2(value,edge-1 if far else edge-5,end-value,6) if horizontal else Rect2(edge-1 if far else edge-5,value,6,end-value)
				draw_texture_rect(samples["grass-fringe-"+direction],fringe,false,Color(1,1,1,.75))
func _draw() -> void:
	if not visible or samples.is_empty():return
	var bounds:=Rect2(Vector2.ZERO,Vector2(arena.floor_sizes[0]))
	surface(bounds,"grass")
	for index in range(ROADS.size()):paving(ROADS[index],ROAD_COLORS[index])
	for connection in connectors:paving(connection.intersection(bounds))
	for road in ROADS:paving_border(road)
	for connection in connectors:paving_border(connection.intersection(bounds))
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
		var wall: Rect2=walls[index];draw_rect(wall,Color("b1b59a"))
		if wall.size.y>wall.size.x:
			for y in range(int(wall.position.y),int(wall.end.y),48):draw_rect(Rect2(wall.position.x-2,y,16,8),Color("6c7f69"))
		else:
			for x in range(int(wall.position.x),int(wall.end.x),48):draw_rect(Rect2(x,wall.position.y-2,8,16),Color("6c7f69"))
