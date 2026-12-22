extends Control
const POSITION := Vector2(428,30)
const RADIUS := 22.0
const WORLD_RADIUS := 240.0
var ui
var content := Control.new()
func _ready() -> void:
	position=POSITION; size=Vector2.ONE*RADIUS*2
	mouse_filter=MOUSE_FILTER_IGNORE; clip_children=CanvasItem.CLIP_CHILDREN_ONLY
	content.size=size; content.mouse_filter=MOUSE_FILTER_IGNORE; content.draw.connect(draw_map); add_child(content)
func _draw() -> void:
	# Opaque mask clips the child, but CLIP_CHILDREN_ONLY keeps the disc itself invisible.
	draw_circle(Vector2.ONE*RADIUS,RADIUS,Color.WHITE)
func project(point: Vector2) -> Vector2:
	return Vector2.ONE*RADIUS+(point-ui.arena.player.position)*(RADIUS/WORLD_RADIUS)
func visible_walls() -> Array:
	var result: Array=[]; var origin: Vector2=ui.arena.player.position
	var walls: Array=ui.arena.minimap_walls() if ui.arena.has_method("minimap_walls") else ui.arena.walls
	for wall in walls:
		if origin.distance_to(origin.clamp(wall.position,wall.end))<=WORLD_RADIUS: result.append(wall)
	return result
func visible_roads() -> Array:
	var result: Array=[]
	if not ui.arena.has_method("minimap_roads"):return result
	var origin: Vector2=ui.arena.player.position
	for road in ui.arena.minimap_roads():
		if origin.distance_to(origin.clamp(road.position,road.end))<=WORLD_RADIUS:result.append(road)
	return result
func draw_map() -> void:
	content.draw_circle(Vector2.ONE*RADIUS,RADIUS,Color("172520"))
	for road in visible_roads():
		content.draw_rect(Rect2(project(road.position),(road.size*(RADIUS/WORLD_RADIUS)).max(Vector2.ONE)),Color("566555"))
	for wall in visible_walls():
		content.draw_rect(Rect2(project(wall.position),(wall.size*(RADIUS/WORLD_RADIUS)).max(Vector2.ONE)),Color("c1baa2"))
	# Own position only: no heading, guidance arrows, destinations or entity data.
	var own:=project(ui.arena.player.position)
	content.draw_circle(own,2.3,Color("101b17"))
	content.draw_circle(own,1.35,Color("f3e5ae"))
func _process(_delta: float) -> void:
	visible=ui.show_minimap()
	if visible: content.queue_redraw()
