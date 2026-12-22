extends Node2D
const Types = preload("res://expedition/school_container_types.gd")
const Grounding = preload("res://expedition/prop_grounding.gd")
const LIMITS = {"desk_drawer":Vector2(40,32),"student_cabinet":Vector2(32,48),"filing_cabinet":Vector2(32,36),"material_cabinet":Vector2(36,48),"tool_chest":Vector2(32,24),"medical_cabinet":Vector2(32,44),"supply_crate":Vector2(32,30),"lab_cabinet":Vector2(40,40),"safe":Vector2(32,40),"computer_case":Vector2(24,32),"medical_case":Vector2(32,24),"travel_bag":Vector2(32,24),"kitchen_cupboard":Vector2(36,48)}
var arena
var textures: Dictionary = {}
var empty_indices: Array = []
var chain_seal: Texture2D
func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; z_index = 4090
	chain_seal=load("res://expedition/art/school/chain-seal-runtime-v1.png")
	for type in Types.TYPES.values():
		for state in ["closed","open"]:
			var key: String = type.prefix+"-"+state
			if textures.has(key): continue
			textures[key] = load("res://expedition/art/school/%s-v1.png" % key)
func refresh() -> void:
	visible = arena.phase == "field"; empty_indices.clear()
	for i in range(arena.containers.size()):
		var entry: Dictionary = arena.containers[i]
		var type: Dictionary = Types.info(str(entry.get("type","student_cabinet")))
		var searched: bool = float(entry.progress) >= float(entry.duration) and not arena.container_gates.locked(i)
		var prop: Sprite2D = arena.container_sprites[i]
		var opened: bool = searched and arena.phase == "field" and arena.ui.menu_open and arena.ui.loot_container == i and arena.accessible_store()
		prop.texture = textures[type.prefix+"-"+("open" if opened else "closed")]
		prop.z_index = int(prop.position.y)
		var path: String="res://expedition/art/school/%s-v1.png" % (type.prefix+"-closed")
		Grounding.configure(prop,path,LIMITS[str(entry.type)])
		Grounding.contact(prop,minf(32,prop.region_rect.size.x*prop.scale.x*0.88))
		var alpha := prop.modulate.a
		prop.modulate = Color.WHITE
		prop.modulate.a = alpha
		var remaining := 0
		for quantity in entry.loot.values(): remaining += int(quantity)
		if prop.visible and arena.can_observe(arena.container_position(i)) and searched and remaining == 0: empty_indices.append(i)
	queue_redraw()
func _draw() -> void:
	if not visible: return
	for index in visible_gates():
		var prop: Sprite2D=arena.container_sprites[index];var point: Vector2=prop.position
		var tint:=Color(1,1,1,prop.modulate.a)
		if arena.containers[index].required_tool=="bolt_cutters":draw_texture_rect(chain_seal,Rect2(point+Vector2(-12,-19),Vector2(24,16)),false,tint)
		else:
			var lock_point:=point+Vector2(6,-20)
			draw_arc(lock_point+Vector2(2,-1),2,PI,TAU,6,Color("c1a26c")*tint,1)
			draw_rect(Rect2(lock_point,Vector2(5,5)),Color("c1a26c")*tint)
		if point.distance_to(arena.player.position)<=72:
			var label: String="需"+arena.Items.info(arena.containers[index].required_tool).name
			var at:=point+Vector2(-20,-48)
			draw_string_outline(arena.ui.panel.theme.default_font,at,label,HORIZONTAL_ALIGNMENT_LEFT,-1,8,2,Color("18251c"))
			draw_string(arena.ui.panel.theme.default_font,at,label,HORIZONTAL_ALIGNMENT_LEFT,-1,8,Color("d7c69d"))
	for index in empty_indices:
		var prop: Sprite2D=arena.container_sprites[index]
		var rect: Rect2=prop.get_rect()
		var point: Vector2=prop.position+(rect.position+Vector2(rect.size.x,3))*prop.scale+Vector2(-2,2)
		draw_circle(point,4,Color("253e34")); draw_line(point+Vector2(-2,0),point+Vector2(0,2),Color("b5c9b1"),1)
		draw_line(point+Vector2(0,2),point+Vector2(3,-2),Color("b5c9b1"),1)
func visible_gates() -> Array:
	var result: Array=[]
	if arena.phase!="field":return result
	for i in range(arena.containers.size()):
		if arena.container_gates.locked(i) and arena.container_sprites[i].visible and arena.can_observe(arena.container_position(i)):result.append(i)
	return result

func _physics_process(delta: float) -> void:
	if get_tree().paused or arena.phase != "field": return
	var player_bounds := Rect2(arena.player.position+Vector2(-10,-48),Vector2(20,50))
	for prop in arena.container_sprites:
		if not prop.visible or prop.texture == null: continue
		var rect: Rect2=prop.get_rect()
		var bounds := Rect2(prop.position+rect.position*prop.scale,rect.size*prop.scale)
		var blocks_player: bool = prop.z_index >= int(arena.player.position.y) and bounds.intersects(player_bounds)
		prop.modulate.a = move_toward(prop.modulate.a,0.25 if blocks_player else 1.0,delta*0.75/0.15)

