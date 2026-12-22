extends Node2D
## Representative 1F presentation. Existing geometry, loot and actor frames are untouched.
const FLOOR=preload("res://expedition/art/school/floor-v1.png")
const CORRIDOR=preload("res://expedition/art/school/corridor-link-v1.png")
const BED=preload("res://expedition/art/school/clinic-bed-v1.png")
const PLANTER=preload("res://expedition/art/school/demo-planter.svg")
const SIGN=preload("res://expedition/art/school/demo-medical-sign.svg")
const Grounding=preload("res://expedition/prop_grounding.gd")
var arena
var props: Array=[]
var medical_index:=-1
var clinic:=Rect2()
var atrium:=Rect2()

func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	for room in arena.Layout.rooms(1):
		if room.name=="医务室":clinic=room.rect
		elif room.name=="中庭大厅":atrium=room.rect
	for furniture in arena.Layout.furniture(1):
		var foot: Rect2=furniture.rect
		if clinic.encloses(foot):
			# Two old-scale beds represent one existing 144px base; no new collision.
			for slot in range(2):
				var base:=Rect2(foot.position+Vector2(slot*72,0),Vector2(72,foot.size.y))
				var sprite:=Sprite2D.new();sprite.texture=BED;sprite.position=Vector2(base.get_center().x,base.end.y);sprite.z_index=int(foot.end.y)
				Grounding.configure(sprite,"res://expedition/art/school/clinic-bed-v1.png",Vector2(70,44));Grounding.contact(sprite,68)
				sprite.set_meta("footprint",base);sprite.set_meta("source_footprint",foot);sprite.set_meta("kind","bed");add_child(sprite);props.append(sprite)
		elif atrium.encloses(foot):
			var sprite:=Sprite2D.new();sprite.texture=PLANTER;sprite.centered=false;sprite.offset=Vector2(-96,-152)
			sprite.position=Vector2(foot.get_center().x,foot.end.y);sprite.z_index=int(foot.end.y)
			sprite.set_meta("footprint",foot);sprite.set_meta("kind","planter");add_child(sprite);props.append(sprite)
	var sign:=Sprite2D.new();sign.texture=SIGN;sign.centered=false;sign.offset=Vector2(-24,-56)
	sign.position=Vector2(1140,444);sign.z_index=444;sign.set_meta("kind","medical_sign");add_child(sign);props.append(sign)
	for i in range(arena.containers.size()):
		if arena.containers[i].get("design_id","")=="C06":medical_index=i;break
	refresh()

func refresh() -> void:
	visible=arena.phase=="field" and arena.current_floor==1
	apply_container();update_visibility();queue_redraw()

func _physics_process(_delta: float) -> void:
	if not get_tree().paused and visible:update_visibility()

func update_visibility() -> void:
	for prop in props:
		var point: Vector2=prop.get_meta("footprint").get_center() if prop.has_meta("footprint") else prop.position
		prop.self_modulate.a=1.0 if arena.can_observe(point) else 0.0

func apply_container() -> void:
	if arena.container_appearance!=null:arena.container_appearance.refresh()

func tile(rect: Rect2,texture: Texture2D,tint: Color) -> void:
	for y in range(int(rect.position.y),int(rect.end.y),48):
		for x in range(int(rect.position.x),int(rect.end.x),48):
			var size:=Vector2(minf(48,rect.end.x-x),minf(48,rect.end.y-y))
			draw_texture_rect_region(texture,Rect2(Vector2(x,y),size),Rect2(Vector2.ZERO,size),tint)

func _draw() -> void:
	if not visible:return
	tile(Rect2(Vector2.ZERO,Vector2(arena.floor_sizes[1])),CORRIDOR,Color.WHITE)
	for room in arena.Layout.rooms(1):
		tile(room.rect.grow(-6),FLOOR,Color(.90,.99,.92) if room.name=="医务室" else Color(.95,.97,.90))
	for furniture in arena.Layout.furniture(1):
		var foot: Rect2=furniture.rect
		if clinic.encloses(foot) or atrium.encloses(foot):continue
		draw_rect(foot,Color("8e8b75"));draw_rect(foot,Color("bac0a8"),false,1)
