extends Node2D
## Second-floor presentation only. No bodies, interactions or resource changes.
const FLOOR=preload("res://expedition/art/school/floor-v1.png")
const CORRIDOR=preload("res://expedition/art/school/corridor-link-v1.png")
var arena
var props: Array=[]
var decorated: Array[Rect2]=[]
func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	for furniture in arena.Layout.furniture(2):
		var foot: Rect2=furniture.rect
		var kind:=""
		for room in arena.Layout.rooms(2):
			if not room.rect.encloses(foot):continue
			if room.name=="电脑教室":kind="computer-"+str(int(foot.size.x))
			elif room.name=="化学实验室":kind="laboratory"
			elif room.name=="图书阅览室":kind="trophy" if foot.position.x==624 else "reading"
		if kind.is_empty():continue
		add_prop(kind,Vector2(foot.get_center().x,foot.end.y),foot)
		decorated.append(foot)
	add_prop("computer-sign",Vector2(402,300))
	add_prop("laboratory-sign",Vector2(1188,300))
	refresh()
func add_prop(kind: String,point: Vector2,foot: Rect2=Rect2()) -> void:
	var prop:=Sprite2D.new()
	prop.texture=load("res://expedition/art/school/demo-"+kind+".svg")
	prop.centered=false;prop.offset=Vector2(-prop.texture.get_width()/2.0,-prop.texture.get_height())
	prop.position=point;prop.z_index=int(point.y)
	prop.set_meta("kind",kind)
	if foot.has_area():prop.set_meta("footprint",foot)
	props.append(prop);add_child(prop)
func refresh() -> void:
	visible=arena.phase=="field" and arena.current_floor==2
	update_visibility();queue_redraw()
func _physics_process(_delta: float) -> void:
	if not get_tree().paused and visible:update_visibility()
func update_visibility() -> void:
	for prop in props:
		var point: Vector2=prop.get_meta("footprint").get_center() if prop.has_meta("footprint") else prop.position
		prop.self_modulate.a=1.0 if arena.can_observe(point) else 0.0
func tile(rect: Rect2,texture: Texture2D,tint: Color) -> void:
	for y in range(int(rect.position.y),int(rect.end.y),48):
		for x in range(int(rect.position.x),int(rect.end.x),48):
			var size:=Vector2(minf(48,rect.end.x-x),minf(48,rect.end.y-y))
			draw_texture_rect_region(texture,Rect2(Vector2(x,y),size),Rect2(Vector2.ZERO,size),tint)
func _draw() -> void:
	if not visible:return
	tile(Rect2(Vector2.ZERO,Vector2(arena.floor_sizes[2])),CORRIDOR,Color.WHITE)
	for room in arena.Layout.rooms(2):
		var tint:=Color(.95,.97,.90)
		if room.name=="化学实验室":tint=Color(.86,.98,.94)
		elif room.name=="电脑教室":tint=Color(.88,.94,.99)
		elif room.name=="图书阅览室":tint=Color(.99,.94,.82)
		tile(room.rect.grow(-6),FLOOR,tint)
	for furniture in arena.Layout.furniture(2):
		var foot: Rect2=furniture.rect
		if decorated.has(foot):continue
		draw_rect(foot,Color("8e8b75"));draw_rect(foot,Color("bac0a8"),false,1)
