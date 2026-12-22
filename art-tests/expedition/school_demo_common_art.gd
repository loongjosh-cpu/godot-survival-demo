extends "res://expedition/school_demo_annex_art.gd"
## Remaining school furniture only. Established representative props stay authoritative.
const SPECS=[[1,[72,120,96,33.599999999999994],"common-desk-96-34"],[1,[240,120,96,33.599999999999994],"common-desk-96-34"],[1,[1032,120,96,33.599999999999994],"common-desk-96-34"],[1,[1272,120,96,33.599999999999994],"common-desk-96-34"],[1,[72,888,96,33.599999999999994],"common-desk-96-34"],[1,[312,888,96,33.599999999999994],"common-desk-96-34"],[1,[528,120,144,48],"common-office-144-48"],[1,[48,456,192,48],"common-tool-192-48"],[1,[288,552,72,48],"common-tool-72-48"],[1,[1104,912,96,48],"common-shelf-96-48"],[1,[1344,912,96,48],"common-shelf-96-48"],[2,[72,120,96,48],"common-desk-96-48"],[2,[240,120,96,48],"common-desk-96-48"],[2,[72,504,144,48],"common-art-144-48"],[2,[240,648,120,48],"common-art-120-48"],[2,[1272,528,168,48],"common-shelf-168-48"],[2,[72,960,120,24],"common-desk-120-24"],[2,[480,960,120,24],"common-desk-120-24"],[2,[912,912,120,48],"common-lab-120-48"],[2,[1224,912,144,48],"common-lab-144-48"],[3,[72,120,96,48],"common-desk-96-48"],[3,[240,120,96,48],"common-desk-96-48"],[3,[552,120,192,48],"common-office-192-48"],[3,[1056,120,120,48],"common-desk-120-48"],[3,[1296,120,120,48],"common-desk-120-48"],[3,[648,480,120,48],"common-desk-120-48"],[3,[840,600,120,48],"common-desk-120-48"],[3,[1248,552,168,48],"common-desk-168-48"],[3,[72,912,120,48],"common-desk-120-48"],[3,[336,912,120,48],"common-desk-120-48"],[3,[1080,912,120,48],"common-shelf-120-48"],[4,[72,120,96,48],"common-office-96-48"],[4,[240,120,96,48],"common-office-96-48"],[4,[552,120,192,48],"common-meeting-192-48"],[4,[72,480,192,48],"common-shelf-192-48"],[4,[72,600,192,48],"common-shelf-192-48"],[4,[648,480,120,48],"common-seat-120-48"],[4,[840,600,120,48],"common-seat-120-48"],[4,[1248,552,168,48],"common-lab-168-48"],[4,[72,912,120,48],"common-meeting-120-48"],[4,[336,912,120,48],"common-meeting-120-48"],[4,[1080,912,120,48],"common-desk-120-48"]]
const BOARDS=[[1,[108,12]],[1,[1068,12]],[1,[108,828]],[2,[108,12]],[2,[108,924]],[3,[108,12]],[3,[1068,12]],[3,[636,396]],[3,[1260,396]],[3,[108,828]],[4,[1116,828]]]
var stairs: Array=[]
func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	for spec in SPECS:
		var foot:=Rect2(spec[1][0],spec[1][1],spec[1][2],spec[1][3])
		add_prop(spec[2],Vector2(foot.get_center().x,foot.end.y),foot)
		props[-1].set_meta("zone",spec[0]);props[-1].set_meta("source_footprint",foot)
	for spec in BOARDS:
		add_prop("common-blackboard",Vector2(spec[1][0],spec[1][1]))
		props[-1].set_meta("zone",spec[0])
	for i in range(arena.portals.size()):
		var entry: Dictionary=arena.portals[i]
		if entry.floor<1 or entry.floor>4 or entry.to<1 or entry.to>4:continue
		var prop:=Sprite2D.new()
		prop.texture=load("res://expedition/art/school/stairs-"+("up" if entry.to>entry.floor else "down")+"-v2.png")
		prop.position=entry.position+Vector2(0,-12);prop.scale=Vector2(.6,.6);prop.z_index=1;prop.set_meta("portal",i);add_child(prop);stairs.append(prop)
	refresh()
func refresh() -> void:
	visible=arena.phase=="field" and arena.current_floor>=1 and arena.current_floor<=4
	update_visibility()
func update_visibility() -> void:
	for prop in props:
		prop.visible=visible and int(prop.get_meta("zone"))==arena.current_floor
		if not prop.visible:continue
		var point: Vector2=prop.get_meta("footprint").get_center() if prop.has_meta("footprint") else prop.position
		prop.self_modulate.a=1.0 if arena.can_observe(point) else 0.0
	for prop in stairs:
		var entry: Dictionary=arena.portals[int(prop.get_meta("portal"))]
		prop.visible=visible and entry.floor==arena.current_floor
		if prop.visible:prop.self_modulate.a=1.0 if arena.can_observe(entry.position) else 0.0
func _draw() -> void:
	pass # Floor textures stay in each established floor renderer.
