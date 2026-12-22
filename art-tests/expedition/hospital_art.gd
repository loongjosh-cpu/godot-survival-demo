extends Node2D
## Hospital presentation only. Geometry, interaction points and inventories stay in Layout.
const ROOT="res://expedition/art/hospital/v1/"
const CELL:=24
var arena
var grounds: Dictionary={}
var grids: Dictionary={}
var props: Array=[]
var container_props: Dictionary={}
var textures: Dictionary={}
var visibility_material:=ShaderMaterial.new()
var review:=false
var ward_polish_enabled:=true

func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	var void_layer:=Polygon2D.new();var size:=Vector2(arena.floor_sizes[9])
	void_layer.polygon=PackedVector2Array([Vector2.ZERO,Vector2(size.x,0),size,Vector2(0,size.y)])
	void_layer.color=Color("111c17");void_layer.z_index=-40;add_child(void_layer)
	for key in ["bed","cabinet","ambulance","bag","tree","filing","supply"]:textures[key]=load(ROOT+key+".png")
	for key in ["planter-48-72","planter-72-96","planter-96-96"]:textures[key]=load(ROOT+key+".png")
	for key in ["desk-48","desk-72","desk-96","workbench-72"]:textures[key]=load(ROOT+key+".png")
	for key in ["seats","seats-five","counter"]:textures["sample-"+key]=load("res://expedition/art/hospital/sample-v2/"+key+".png")
	for key in ["side-seats-three","side-seats-four"]:textures["sample-"+key]=load("res://expedition/art/hospital/sample-v2/"+key+".png")
	for key in ["bed-horizontal","medicine-bank"]:textures["ward-"+key]=load("res://expedition/art/hospital/ward-v3/"+key+".png")
	textures["ward-bed-vertical"]=load("res://expedition/art/hospital/ward-v4/bed-vertical.png")
	for key in ["bed-horizontal","bed-vertical","bag"]:textures["polish-"+key]=load("res://expedition/art/hospital/ward-polish-v8/"+key+".png")
	for key in ["operating-table","instrument-wide","instrument-deep"]:textures["surgery-"+key]=load("res://expedition/art/hospital/surgery-v5/"+key+".png")
	for key in ["imaging-bed","lab-bench","lab-table","console"]:textures["imaging-"+key]=load("res://expedition/art/hospital/imaging-v6/"+key+".png")
	for key in ["hardcase","hvac-unit","carton","carton-small"]:textures["storage-"+key]=load("res://expedition/art/hospital/storage-v7/"+key+".png")
	for family in ["medical","filing","linen","utility"]:
		for length in [96,120,168,216]:
			var key: String="bank-"+str(family)+"-"+str(length);textures[key]=load("res://expedition/art/hospital/storage-v7/"+key+".png")
	visibility_material.shader=preload("res://expedition/prop_visibility.gdshader")
	var tiles:=TileSet.new();tiles.tile_size=Vector2i(48,48)
	var atlas:=TileSetAtlasSource.new();atlas.texture=load(ROOT+"terrain-atlas.png");atlas.texture_region_size=Vector2i(48,48)
	for y in range(8):
		for x in range(16):atlas.create_tile(Vector2i(x,y))
	tiles.add_source(atlas,0)
	var sample_atlas:=TileSetAtlasSource.new()
	sample_atlas.texture=load("res://expedition/art/hospital/sample-v2/floor-atlas.png");sample_atlas.texture_region_size=Vector2i(48,48)
	for y in range(8):
		for x in range(16):sample_atlas.create_tile(Vector2i(x,y))
	tiles.add_source(sample_atlas,1)
	for zone in range(9,12):
		var layer:=TileMapLayer.new();layer.name="HospitalGround%d"%zone
		layer.tile_set=tiles;layer.scale=Vector2.ONE*.5;layer.z_index=-30
		layer.collision_enabled=false;layer.navigation_enabled=false
		add_child(layer);grounds[zone]=layer;grids[zone]={}
		if zone==9:fill(layer,zone,Rect2(Vector2.ZERO,Vector2(arena.floor_sizes[zone])),0)
		for surface in arena.Layout.level(zone).surfaces:
			fill(layer,zone,arena.Layout.rect(surface.rect),surface_material(surface.kind,zone))
			if (zone==9 and surface.kind in ["lobby","er","nursing","prep","lab","imaging"]) or (zone in [10,11] and surface.kind in ["roomA","roomB","single"]) or (zone==11 and surface.kind=="lower"):
				var r: Rect2=arena.Layout.rect(surface.rect)
				for y in range(roundi(r.position.y/CELL),roundi(r.end.y/CELL)):
					for x in range(roundi(r.position.x/CELL),roundi(r.end.x/CELL)):
						layer.set_cell(Vector2i(x,y),1,Vector2i(posmod(x,8)+(0 if surface.kind=="lobby" else 8),posmod(y,8)))
		if zone==9:make_road_display()
		for furniture in arena.Layout.furniture(zone):make_prop(zone,furniture.rect,furniture.kind)
	make_prop(9,Rect2(1008,1968,384,64),"入口红雨棚")
	refresh()

func surface_material(kind: String,zone: int) -> int:
	if kind in ["outside","garden"]:return 0
	if kind=="road":return 1
	if kind=="porch":return 2
	if kind in ["maintenance","linen","equipment","servicehall","store"]:return 7
	if kind in ["clinic","corridor","pharmacy","lobby","office","procedure","stairA","office2","archive2","rest2","meeting2","oldhall"]:return 3
	if zone==11:return 6 if kind not in ["loop","stairB","stairC"] else 5
	if kind in ["er","treatment","lab","imaging","prep","nursing","street","northlink","bridge2"]:return 4
	return 5

func fill(layer: TileMapLayer,zone: int,rect: Rect2,row: int) -> void:
	for y in range(roundi(rect.position.y/CELL),roundi(rect.end.y/CELL)):
		for x in range(roundi(rect.position.x/CELL),roundi(rect.end.x/CELL)):
			var cell:=Vector2i(x,y);var variant:=posmod(x,4)+posmod(y,4)*4
			layer.set_cell(cell,0,Vector2i(variant,0 if zone==9 and row==1 else row));grids[zone][cell]=row

func make_road_display() -> void:
	var layer=load("res://expedition/hospital_roads.gd").new()
	layer.name="HospitalRoadDisplay";layer.cells=grids[9];grounds[9].add_child(layer)

func make_prop(zone: int,foot: Rect2,kind: String) -> void:
	var prop:=Node2D.new();prop.position=foot.position;prop.z_index=int(foot.end.y)
	prop.set_meta("floor",zone);prop.set_meta("footprint",foot);prop.set_meta("kind",kind)
	prop.set_meta("container",-1);prop.set_meta("paint_height",48.0)
	for i in range(arena.containers.size()):
		var entry: Dictionary=arena.containers[i]
		if entry.floor!=zone:continue
		if arena.Layout.rect(entry.source_rect)==foot:
			prop.set_meta("container",i);container_props[i]=prop;break
	prop.material=visibility_material
	prop.draw.connect(func():paint_prop(prop,foot.size,kind))
	add_child(prop);props.append(prop)

func refresh() -> void:
	visible=arena.phase=="field" and arena.current_floor>=9
	for zone in grounds:grounds[zone].visible=visible and zone==arena.current_floor
	for prop in props:
		prop.visible=visible and prop.get_meta("floor")==arena.current_floor;prop.queue_redraw()
	if visible:update_visibility()
	queue_redraw()

func set_review(value: bool) -> void:
	review=value
	for prop in props:prop.material=null if review else visibility_material;prop.modulate.a=1.0
	update_visibility()

func _physics_process(delta: float) -> void:
	if not visible or get_tree().paused:return
	update_visibility()
	var player_rect:=Rect2(arena.player.position+Vector2(-10,-48),Vector2(20,50))
	for prop in props:
		if not prop.visible:continue
		var bounds: Rect2=prop.get_meta("footprint");bounds.position.y-=48;bounds.size.y+=48
		var fades: bool=prop.z_index>=int(arena.player.position.y) and bounds.intersects(player_rect)
		prop.modulate.a=move_toward(prop.modulate.a,.25 if fades else 1.0,delta*5.0)

func update_visibility() -> void:
	if not visible:return
	var blockers: Array=arena.Layout.architectural_walls(arena.current_floor)
	blockers.append_array(arena.doors.closed_rects())
	assert(blockers.size()<=128)
	var packed:=PackedVector4Array()
	for r in blockers:packed.append(Vector4(r.position.x,r.position.y,r.end.x,r.end.y))
	while packed.size()<128:packed.append(Vector4.ZERO)
	visibility_material.set_shader_parameter("observer",arena.player.position)
	visibility_material.set_shader_parameter("sight_radius",240.0)
	visibility_material.set_shader_parameter("blocker_count",blockers.size())
	visibility_material.set_shader_parameter("blockers",packed)

func stamp(node: Node2D,key: String,foot: Rect2) -> void:
	var tex: Texture2D=textures[key]
	var scale_value: float=minf(foot.size.x/(tex.get_width()*.5),1.0)
	var size:=tex.get_size()*.5*scale_value
	node.draw_texture_rect(tex,Rect2(Vector2(foot.get_center().x-size.x*.5,foot.end.y-size.y),size),false)

func shadow(node: Node2D,size: Vector2) -> void:
	node.draw_style_box(box(Color(0.08,0.13,0.10,.20),3),Rect2(2,size.y-7,size.x-2,8))

func is_ward_polish(node: Node2D) -> bool:
	if not ward_polish_enabled:return false
	if node.get_meta("floor")!=10:return false
	return node.get_meta("kind") in ["病床202A","病床202B"] or node.get_meta("footprint")==Rect2(2232,408,48,24)

func ward_contact_shadow(node: Node2D,size: Vector2,bed: bool) -> void:
	# Same draw node/material as the prop: fog and foreground fading include its shadow.
	var inset:=3.0 if bed else 10.0
	node.draw_style_box(box(Color(.08,.13,.10,.07),4),Rect2(inset-1,size.y-8,size.x-inset*2+2,10))
	node.draw_style_box(box(Color(.08,.13,.10,.13),3),Rect2(inset,size.y-5,size.x-inset*2,6))
	if bed:
		var feet: Array=[Vector2(0,size.y-2),Vector2(size.x-4,size.y-2)] if size.x>size.y else [Vector2(4,size.y-2),Vector2(size.x-9,size.y-2)]
		for p in feet:node.draw_style_box(box(Color(.06,.10,.08,.28),2),Rect2(p,Vector2(5,3)))

func box(color: Color,radius: int) -> StyleBoxFlat:
	var style:=StyleBoxFlat.new();style.bg_color=color
	style.corner_radius_top_left=radius;style.corner_radius_top_right=radius
	style.corner_radius_bottom_left=radius;style.corner_radius_bottom_right=radius
	return style

func finish_surface(node: Node2D,rect: Rect2,base: Color,metal: bool=false) -> void:
	# Quiet, deterministic material flecks. Never consume the loot/AI random stream.
	for y in range(ceili(rect.position.y)+2,floori(rect.end.y)-1,3):
		for x in range(ceili(rect.position.x)+2,floori(rect.end.x)-1,3):
			var value:=posmod(x*73+y*151+x*y*7,29)
			if value<5:
				var tone:=base.lightened(.055) if value<2 else base.darkened(.045)
				node.draw_rect(Rect2(x,y,2 if metal else 1,1),tone)

func table(node: Node2D,size: Vector2,medical: bool,opened: bool=false) -> void:
	var top:=Color("b5c5b7") if medical else Color("a69778")
	for x in [4.0,size.x-7]:node.draw_rect(Rect2(x,size.y-17,3,17),Color("52675e"))
	node.draw_style_box(box(Color("687f71") if medical else Color("6e7059"),2),Rect2(0,-14,size.x,size.y+3))
	node.draw_style_box(box(top,3),Rect2(0,-22,size.x,size.y-4))
	finish_surface(node,Rect2(2,-20,size.x-4,size.y-8),top,medical)
	node.draw_line(Vector2(3,-20),Vector2(size.x-4,-20),Color("d0d1bb"),1)
	var front:=size.y-25.0
	node.draw_rect(Rect2(2,front,size.x-4,15),Color("82988b") if medical else Color("837657"))
	node.draw_line(Vector2(2,front),Vector2(size.x-2,front),Color("d0d1bb"),1)
	for x in range(3,int(size.x)-8,36):
		var width:=minf(34,size.x-x-3)
		node.draw_line(Vector2(x+width,front+2),Vector2(x+width,front+13),Color("60786c"),1)
		node.draw_line(Vector2(x+width*.5-4,front+5),Vector2(x+width*.5+5,front+5),Color("465f56"),2)
		node.draw_line(Vector2(x+width*.5-3,front+4),Vector2(x+width*.5+4,front+4),Color("b9c2b0"),1)
	node.draw_line(Vector2(3,size.y-9),Vector2(size.x-3,size.y-9),Color("4a6258"),2)
	if medical:
		node.draw_rect(Rect2(8,-16,16,10),Color("d7d6bd"));node.draw_rect(Rect2(10,-14,12,5),Color("92b1aa"))
		node.draw_rect(Rect2(size.x-19,-17,7,10),Color("e0dbc5"));node.draw_rect(Rect2(size.x-19,-19,7,3),Color("728f80"))
	if opened:node.draw_rect(Rect2(8,size.y-12,minf(size.x-16,24),7),Color("465b50"))

func bench(node: Node2D,size: Vector2) -> void:
	var horizontal:=size.x>=size.y
	if horizontal:
		node.draw_rect(Rect2(3,13,size.x-6,4),Color("435c53"))
		for x in range(5,int(size.x)-3,24):
			node.draw_rect(Rect2(x,size.y-11,3,11),Color("53665b"))
			node.draw_style_box(box(Color("80988b"),2),Rect2(x-3,-9,21,14))
			node.draw_style_box(box(Color("a0b09d"),2),Rect2(x-3,5,21,11))
			finish_surface(node,Rect2(x-1,-7,17,10),Color("80988b"))
			node.draw_line(Vector2(x-1,-7),Vector2(x+15,-7),Color("a9b9a7"),1)
			node.draw_line(Vector2(x-2,3),Vector2(x+16,3),Color("4f6c61"),2)
			node.draw_line(Vector2(x-1,13),Vector2(x+16,13),Color("718c7d"),2)
			for side in [x-4,x+17]:
				node.draw_rect(Rect2(side,1,2,12),Color("506d61"))
				node.draw_rect(Rect2(side-1,0,4,2),Color("b3bdac"))
			node.draw_line(Vector2(x,7),Vector2(x+15,7),Color("b5c0aa"),1)
	else:
		for y in range(4,int(size.y)-4,24):
			node.draw_rect(Rect2(5,y+11,14,3),Color("4b6257"))
			node.draw_style_box(box(Color("91a694"),2),Rect2(3,y-8,size.x-6,19))
			node.draw_rect(Rect2(2,y-8,4,19),Color("647e70"))
			finish_surface(node,Rect2(7,y-6,size.x-12,14),Color("91a694"))
			node.draw_line(Vector2(7,y-6),Vector2(size.x-5,y-6),Color("bdc7b3"),1)
			node.draw_line(Vector2(7,y+9),Vector2(size.x-5,y+9),Color("5c786a"),2)
			for edge in [y-9,y+11]:node.draw_rect(Rect2(3,edge,size.x-5,2),Color("536e62"))

func cupboard(node: Node2D,size: Vector2,opened: bool,family: String="cabinet") -> void:
	var bank_family: String={"cabinet":"medical","filing":"filing","linen":"linen","supply":"utility"}.get(family,"utility")
	var key:="bank-"+bank_family+"-"+str(roundi(size.y))
	if size.x==48 and textures.has(key):
		stamp(node,key,Rect2(Vector2.ZERO,size))
		if opened:node.draw_rect(Rect2(size.x-10,size.y-33,6,16),Color("354e40"))
		return
	if family=="linen":family="supply"
	if size.y>72:
		# End pieces and repeated middle sections preserve the original long rack footprint.
		for y in range(0,int(size.y),48):
			var depth: float=minf(48,size.y-y)
			stamp(node,family,Rect2(0,y,size.x,depth))
	else:
		for x in range(0,int(size.x),48):stamp(node,family,Rect2(x,0,minf(48,size.x-x),size.y))
	if opened:
		node.draw_rect(Rect2(6,size.y-33,minf(size.x-12,26),19),Color("354c45"))
		node.draw_rect(Rect2(4,size.y-35,6,24),Color("a7b9a7"))
		for x in [13,23]:node.draw_rect(Rect2(x,size.y-25,5,9),Color("d7d7bd"))

func paint_prop(node: Node2D,size: Vector2,kind: String) -> void:
	var index: int=node.get_meta("container");var type:="";var opened:=false
	if index>=0:
		type=arena.containers[index].type
		opened=arena.ui.menu_open and arena.ui.loot_container==index and arena.accessible_store()
	var polished:=is_ward_polish(node)
	if polished:ward_contact_shadow(node,size,kind.begins_with("病床"))
	else:shadow(node,size)
	var sample: bool=node.get_meta("floor")==9
	if size.y>=96 and ("柜" in kind or "架" in kind):
		var family:="cabinet"
		if "档案" in kind or "办公" in kind:family="filing"
		elif "布草" in kind:family="linen"
		elif "维修" in kind:family="supply"
		cupboard(node,size,opened,family)
	elif sample and kind in ["影像检查床","影像操作台","检验台","检验桌"]:
		var family: String={"影像检查床":"imaging-bed","影像操作台":"console","检验台":"lab-bench","检验桌":"lab-table"}[kind]
		stamp(node,"imaging-"+family,Rect2(Vector2.ZERO,size))
		if opened:node.draw_rect(Rect2(size.x*.55,size.y-22,12,13),Color("405c4c"))
	elif (sample and kind in ["分诊岛","挂号台","护理岛台"]):
		stamp(node,"sample-counter",Rect2(Vector2.ZERO,size))
		if opened:node.draw_rect(Rect2(size.x*.7,size.y-19,17,7),Color("42594e"))
	elif sample and kind in ["分诊等候椅","候诊椅"]:
		stamp(node,"sample-seats" if size.x==72 else "sample-seats-five",Rect2(Vector2.ZERO,size))
	elif sample and kind in ["前厅候诊椅","旧廊候诊椅","旧廊座椅"]:
		stamp(node,"sample-side-seats-four" if size.y==96 else "sample-side-seats-three",Rect2(Vector2.ZERO,size))
	elif (sample and kind=="护理药柜") or (node.get_meta("floor")==10 and kind=="单间柜"):
		stamp(node,"ward-medicine-bank",Rect2(Vector2.ZERO,size))
		if opened:node.draw_rect(Rect2(size.x-12,size.y-32,7,18),Color("3e584b"))
	elif node.get_meta("floor")==10 and (kind.begins_with("病床") or kind=="单人病床"):
		var family: String="bed-horizontal" if size.x>=size.y else "bed-vertical"
		stamp(node,("polish-" if polished else "ward-")+family,Rect2(Vector2.ZERO,size))
	elif node.get_meta("floor")==11 and kind=="手术床":
		stamp(node,"surgery-operating-table",Rect2(Vector2.ZERO,size))
		node.draw_line(Vector2(8,1),Vector2(8,-39),Color("8fa79b"),2)
		node.draw_style_box(box(Color("527364"),6),Rect2(-5,-45,26,13))
		node.draw_style_box(box(Color("c5ceb4"),4),Rect2(-3,-43,22,9))
		for p in [Vector2(1,-41),Vector2(10,-41),Vector2(6,-37),Vector2(15,-37)]:node.draw_style_box(box(Color("e6dfbc"),1),Rect2(p,Vector2(4,2)))
	elif node.get_meta("floor")==11 and kind in ["手术器械柜","医疗储备架","消毒备品台","准备柜"]:
		stamp(node,"surgery-instrument-deep" if size.x<size.y else "surgery-instrument-wide",Rect2(Vector2.ZERO,size))
		if type=="medical_case":portable_case(node,Rect2(size.x-35,-8,30,18),true,opened)
		if opened:node.draw_rect(Rect2(size.x*.55,size.y-24,14,15),Color("425b4c"))
	elif node.get_meta("floor")==11 and kind=="准备床":
		stamp(node,"ward-bed-horizontal",Rect2(Vector2.ZERO,size))
	elif type=="travel_bag":
		stamp(node,"polish-bag" if polished else "bag",Rect2(Vector2.ZERO,size))
		if opened:node.draw_rect(Rect2(size.x/2-9,size.y-13,18,5),Color("3e4938"))
	elif type=="computer_case":
		node.draw_rect(Rect2(3,-17,18,size.y+14),Color("4b615b"));node.draw_rect(Rect2(5,-15,14,12),Color("71887c"))
		for y in range(3,int(size.y)-5,3):node.draw_line(Vector2(7,y),Vector2(17,y),Color("293f38"),1)
		node.draw_circle(Vector2(15,-10),1,Color("a5c4a5"))
	elif type in ["medical_case","tool_chest"]:
		var r:=Rect2(Vector2.ZERO,size)
		if "台" in kind or "柜" in kind:
			stamp(node,"surgery-instrument-wide",r);r=Rect2(size.x-35,-8,30,18)
		portable_case(node,r,type=="medical_case",opened,kind=="救护车侧医药箱")
	elif type=="supply_crate" or "包装箱" in kind or "周转箱" in kind:
		stamp(node,"storage-carton-small" if size.x==48 else "storage-carton",Rect2(Vector2.ZERO,size))
		if opened:node.draw_rect(Rect2(8,-8,size.x-16,9),Color("504f3c"))
	elif "踏步" in kind:
		for y in range(0,int(size.y),9):
			node.draw_rect(Rect2(3,y,size.x-6,8),Color("a3afa2"));node.draw_line(Vector2(4,y),Vector2(size.x-4,y),Color("d0d1ba"),1)
		for x in [1,size.x-3]:node.draw_rect(Rect2(x,-8,2,size.y+8),Color("607e71"))
	elif kind=="入口红雨棚":
		# Keep the canopy on the exterior side of the real south wall, so its
		# identifying cross is not incorrectly hidden as an indoor decoration.
		node.draw_rect(Rect2(3,4,size.x-6,39),Color("8e5146"))
		node.draw_rect(Rect2(3,4,size.x-6,3),Color("be8871"))
		node.draw_rect(Rect2(3,40,size.x-6,11),Color("703e35"))
		for x in range(15,int(size.x)-12,28):node.draw_line(Vector2(x,7),Vector2(x-7,39),Color("a36858"),1)
		for x in [8,size.x-11]:node.draw_rect(Rect2(x,49,3,size.y-49),Color("718478"))
		node.draw_rect(Rect2(size.x/2-3,11,6,22),Color("e1d5b8"));node.draw_rect(Rect2(size.x/2-10,18,20,6),Color("e1d5b8"))
	elif "树池" in kind or "花池" in kind:
		node.draw_style_box(box(Color("879482"),4),Rect2(0,0,size.x,size.y))
		node.draw_style_box(box(Color("565d46"),3),Rect2(5,4,size.x-10,size.y-11))
		if "银杏" in kind:stamp(node,"tree",Rect2(0,0,size.x,size.y-4))
		else:
			var key:="planter-%d-%d"%[roundi(size.x),roundi(size.y)]
			if textures.has(key):node.draw_texture_rect(textures[key],Rect2(0,-4,size.x,size.y+4),false)
	elif "救护车"==kind or "停放车辆"==kind:
		stamp(node,"ambulance",Rect2(Vector2.ZERO,size))
	elif "床" in kind:
		if size.x>=size.y:stamp(node,"bed",Rect2(Vector2.ZERO,size))
		else:
			node.draw_style_box(box(Color("738e82"),3),Rect2(2,-14,size.x-4,size.y+9))
			node.draw_style_box(box(Color("d4d8c6"),3),Rect2(6,-20,size.x-12,size.y+6))
			node.draw_style_box(box(Color("e0dfcf"),3),Rect2(9,-16,size.x-18,17))
			node.draw_style_box(box(Color("8eafa5"),3),Rect2(8,5,size.x-16,size.y-17))
			for x in [2,size.x-4]:node.draw_rect(Rect2(x,-9,2,size.y+9),Color("b5c3b0"))
		if kind=="手术床":
			node.draw_line(Vector2(8,1),Vector2(8,-36),Color("8fa79b"),2)
			node.draw_circle(Vector2(13,-39),11,Color("66887a"));node.draw_circle(Vector2(13,-39),8,Color("c1c9b1"))
			for p in [Vector2(10,-42),Vector2(17,-40),Vector2(12,-35)]:node.draw_circle(p,2,Color("e3dfbc"))
		elif kind=="影像检查床":
			node.draw_arc(Vector2(12,-16),20,PI,TAU,20,Color("abc0af"),6)
	elif "椅" in kind:bench(node,size)
	elif ("柜" in kind or "架" in kind or type in ["medical_cabinet","material_cabinet","student_cabinet","filing_cabinet","lab_cabinet","kitchen_cupboard"]) and not ("岛" in kind or "台" in kind or "桌" in kind):
		var family:="cabinet"
		if "档案" in kind or "办公柜" in kind or type=="filing_cabinet":family="filing"
		elif "布草" in kind or "器械" in kind or "维修" in kind or type=="kitchen_cupboard":family="supply"
		cupboard(node,size,opened,family)
	elif "机组" in kind:
		for x in range(0,int(size.x),48):
			stamp(node,"storage-hvac-unit",Rect2(x,0,48,size.y))
	elif "岛" in kind:
		table(node,size,true,opened)
		node.draw_rect(Rect2(12,-34,23,15),Color("536f66"));node.draw_rect(Rect2(14,-32,19,10),Color("90b4a6"))
	elif kind=="维修台":stamp(node,"workbench-72",Rect2(Vector2.ZERO,size))
	elif kind in ["诊疗桌","档案桌","办公桌","值班桌","影像操作台","转折导诊台"]:
		stamp(node,"desk-"+str(roundi(size.x)),Rect2(Vector2.ZERO,size))
		if opened:node.draw_rect(Rect2(size.x-20,size.y-14,14,7),Color("4d5845"))
	else:table(node,size,"诊" in kind or "检验" in kind or "备品" in kind or "器械" in kind,opened)
	if index>=0 and arena.container_gates.locked(index):
		var p:=Vector2(size.x/2,size.y-22)
		node.draw_arc(p-Vector2(0,3),3,PI,TAU,6,Color("cab17d"),1)
		node.draw_rect(Rect2(p-Vector2(4,1),Vector2(8,7)),Color("b89c64"))
	elif index>=0 and float(arena.containers[index].progress)>=float(arena.containers[index].duration) and arena.containers[index].loot.is_empty():
		var p:=Vector2(size.x-7,size.y-10)
		node.draw_circle(p,3,Color("334d40"));node.draw_line(p+Vector2(-1,0),p+Vector2(0,1),Color("bdc9aa"),1);node.draw_line(p+Vector2(0,1),p+Vector2(2,-1),Color("bdc9aa"),1)

func _draw() -> void:
	pass # Terrain and its connecting road corners are batched by TileMapLayer.

func portable_case(node: Node2D,r: Rect2,medical: bool,opened: bool,mark_on_lid: bool = false) -> void:
	stamp(node,"storage-hardcase",r)
	var scale_value: float=minf(r.size.x/48.0,1.0)
	var centre:=Vector2(r.get_center().x,r.end.y-8*scale_value)
	if medical:
		var mark_centre := centre
		var mark_height := 10.0
		var mark_color := Color("d9d9bd")
		if mark_on_lid:
			# The hard case has a shallow top plane above its latches.
			mark_centre.y = r.end.y - 23.0 * scale_value
			mark_height = 8.0
			mark_color = Color("526354")
		node.draw_rect(Rect2(mark_centre-Vector2(2,mark_height/2.0)*scale_value,Vector2(4,mark_height)*scale_value),mark_color)
		node.draw_rect(Rect2(mark_centre-Vector2(5,2)*scale_value,Vector2(10,4)*scale_value),mark_color)
	else:node.draw_rect(Rect2(centre-Vector2(7,3)*scale_value,Vector2(14,6)*scale_value),Color("b4a16b"))
	if opened:node.draw_line(centre+Vector2(-9,-8)*scale_value,centre+Vector2(9,-8)*scale_value,Color("3e5748"),2*scale_value)
