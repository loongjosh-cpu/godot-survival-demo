extends "res://expedition/school_demo_second_art.gd"
## Annex static furniture follows original bases; long bleachers render in local segments.
const KINDS={5:["stove","sink","prep","dining","dining","dining","dining","dry","dry","wash"],6:["","","equipment","maintenance","bench"],7:["guard"],8:["workbench"]}
var bases: Array=[]
func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	for zone in range(5,9):
		var furniture: Array=arena.Layout.furniture(zone)
		for i in range(furniture.size()):
			var source: Rect2=furniture[i].rect
			bases.append({"zone":zone,"footprint":source})
			if zone==6 and source.size.y==480:
				for row in range(6):
					var foot:=Rect2(source.position+Vector2(0,row*80),Vector2(source.size.x,80))
					add_annex("bleacher-"+str(int(source.size.x)),zone,foot,source)
			else:add_annex(KINDS[zone][i],zone,source,source)
	refresh()
func add_annex(kind: String,zone: int,foot: Rect2,source: Rect2) -> void:
	add_prop("annex-"+kind,Vector2(foot.get_center().x,foot.end.y),foot)
	props[-1].set_meta("zone",zone);props[-1].set_meta("source_footprint",source)
func refresh() -> void:
	visible=arena.phase=="field" and arena.current_floor in KINDS
	update_visibility();queue_redraw()
func update_visibility() -> void:
	for prop in props:
		prop.visible=visible and int(prop.get_meta("zone"))==arena.current_floor
		if not prop.visible:continue
		prop.self_modulate.a=1.0 if arena.can_observe(prop.get_meta("footprint").get_center()) else 0.0
func _draw() -> void:
	if not visible:return
	var zone: int=arena.current_floor
	tile(Rect2(Vector2.ZERO,Vector2(arena.floor_sizes[zone])),CORRIDOR,Color.WHITE)
	for room in arena.Layout.rooms(zone):
		var tint:=Color(.95,.97,.90)
		if zone==6:tint=Color(.99,.91,.76)
		elif zone==5:tint=Color(.87,.98,.91)
		tile(room.rect.grow(-6),FLOOR,tint)
	if zone==6:
		var court:=Rect2(720,156,504,576);var color:=Color("d1c9a0")
		draw_rect(court,color,false,3)
		draw_line(Vector2(720,444),Vector2(1224,444),color,3)
		draw_arc(Vector2(972,444),60,0,TAU,48,color,3)
		for y in [156,636]:draw_rect(Rect2(876,y,192,96),color,false,3)
