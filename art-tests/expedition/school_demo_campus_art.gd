extends Node2D
## Exterior architecture reads the existing five solid building footprints.
## Fixed facade information follows walls; no hidden actors or resources are rendered.
var arena
var props: Array=[]
var buildings: Array[Rect2]=[]
const LANDMARKS=[
	["campus-clock",0,Vector2(2496,1194)],
	["campus-canteen",1,Vector2(864,1152)],
	["campus-loading",1,Vector2(1236,648)],
	["campus-vents",1,Vector2(540,344)],
	["campus-vents",1,Vector2(612,344)],
	["campus-gym",2,Vector2(3536,912)],
	["campus-workshop",3,Vector2(720,2442)]]
func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	var source: Array=arena.Layout.architectural_walls(0)
	for i in range(5):buildings.append(source[i])
	for spec in LANDMARKS:
		var prop:=Sprite2D.new();prop.texture=load("res://expedition/art/school/demo-"+str(spec[0])+".svg")
		prop.centered=false;prop.offset=Vector2(-prop.texture.get_width()/2.0,-prop.texture.get_height())
		prop.position=spec[2];prop.z_index=int(prop.position.y)
		prop.set_meta("kind",spec[0]);prop.set_meta("building",spec[1]);props.append(prop);add_child(prop)
	refresh()
func refresh() -> void:
	visible=arena.phase=="field" and arena.current_floor==0
	queue_redraw()
func pane(rect: Rect2) -> void:
	draw_rect(rect,Color("526e68"));draw_rect(rect.grow(-3),Color("849c8e"))
	draw_line(Vector2(rect.get_center().x,rect.position.y),Vector2(rect.get_center().x,rect.end.y),Color("b5baa0"),2)
func portal_building_index(entry: Dictionary) -> int:
	# Adjacent buildings can be equally near a portal. Ownership comes from its actual destination.
	return int({1:0,5:1,6:2,7:4,8:3}.get(int(entry.to),-1))
func _draw() -> void:
	if not visible:return
	# Ground aprons bridge the same exterior portal to the existing wall, below actors.
	for entry in arena.portals:
		if entry.floor!=0:continue
		var p: Vector2=entry.position
		for index in range(buildings.size()):
			if portal_building_index(entry)!=index:continue
			var b: Rect2=buildings[index]
			if p.distance_to(Vector2(clampf(p.x,b.position.x,b.end.x),clampf(p.y,b.position.y,b.end.y)))>42:continue
			var inside:=Vector2(clampf(p.x,b.position.x+6,b.end.x-6),clampf(p.y,b.position.y+6,b.end.y-6))
			var apron:=Rect2(p-Vector2(30,18),Vector2(60,36)).merge(Rect2(inside-Vector2(30,18),Vector2(60,36)))
			draw_rect(apron,Color("8b987e"));draw_rect(apron.grow(-4),Color("adb095"),false,2)
	var colors: Array[Color]=[Color("829080"),Color("738b70"),Color("658b87"),Color("8e866b"),Color("839078")]
	for i in range(buildings.size()):
		var b: Rect2=buildings[i];var roof:=b.grow(-8)
		draw_rect(b,Color("455e50"));draw_rect(roof,colors[i]);draw_rect(roof.grow(-7),Color("b0b69a"),false,3)
		var face:=Rect2(b.position.x+8,b.end.y-72,b.size.x-16,64)
		draw_rect(face,colors[i].darkened(.18));draw_line(face.position,Vector2(face.end.x,face.position.y),Color("c2c1a1"),4)
		for x in range(int(b.position.x+48),int(b.end.x-40),96):
			draw_line(Vector2(x,b.position.y+24),Vector2(x,b.end.y-90),colors[i].darkened(.15),2)
		for y in range(int(b.position.y+72),int(b.end.y-96),144):
			draw_line(Vector2(b.position.x+24,y),Vector2(b.end.x-24,y),colors[i].lightened(.1),2)
		for x in range(int(b.position.x+48),int(b.end.x-64),120):
			pane(Rect2(x,b.end.y-56,64,30))
		if i==0:
			for y in [b.end.y-160,b.end.y-116]:
				for x in range(int(b.position.x+48),int(b.end.x-64),120):pane(Rect2(x,y,64,28))
		elif i==2:
			for y in range(int(b.position.y+72),int(b.end.y-72),144):
				pane(Rect2(b.position.x+16,y,36,72));pane(Rect2(b.end.x-52,y,36,72))
			# Large-span roof trusses distinguish the gym without colour alone.
			for y in range(int(b.position.y+96),int(b.end.y-144),192):
				draw_line(Vector2(b.position.x+88,y),Vector2(b.get_center().x,y-42),Color("acb8a2"),4)
				draw_line(Vector2(b.get_center().x,y-42),Vector2(b.end.x-88,y),Color("acb8a2"),4)

	# Match every already-existing exterior transition with a facade door.
	for entry in arena.portals:
		if entry.floor!=0:continue
		var p: Vector2=entry.position
		for index in range(buildings.size()):
			if portal_building_index(entry)!=index:continue
			var b: Rect2=buildings[index]
			var near:=Vector2(clampf(p.x,b.position.x,b.end.x),clampf(p.y,b.position.y,b.end.y))
			if p.distance_to(near)>42:continue
			var door:=Rect2()
			if p.x<b.position.x:door=Rect2(b.position.x+6,p.y-36,36,72)
			elif p.x>b.end.x:door=Rect2(b.end.x-42,p.y-36,36,72)
			elif p.y>b.end.y:door=Rect2(p.x-36,b.end.y-60,72,54)
			else:door=Rect2(p.x-36,b.position.y+6,72,54)
			draw_rect(door,Color("3c584b"));draw_rect(door.grow(-4),Color("a1946e"))
			draw_rect(Rect2(door.end-Vector2(10,door.size.y/2),Vector2(3,3)),Color("d1c69a"))
