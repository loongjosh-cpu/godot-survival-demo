extends "res://expedition/container_appearance.gd"
## Hospital containers use their real furniture footprint; do not draw another tiny
## cabinet at the interaction point outside that footprint.
var proxy_texture: ImageTexture
func _ready() -> void:
	super._ready()
	var image:=Image.create(1,1,false,Image.FORMAT_RGBA8);image.fill(Color.TRANSPARENT)
	proxy_texture=ImageTexture.create_from_image(image)
func refresh() -> void:
	super.refresh()
	for i in range(arena.containers.size()):
		if arena.containers[i].floor>=9:
			# Existing input/access guards use visible as "active on this floor".
			# Preserve that state; only replace the obsolete drawing with transparent ink.
			var prop: Sprite2D=arena.container_sprites[i]
			prop.texture=proxy_texture;prop.region_enabled=false;prop.offset=Vector2.ZERO;prop.scale=Vector2.ONE
			prop.set_meta("suppress_contact_shadow",true);prop.queue_redraw()
			empty_indices.erase(i)
	if arena.get("hospital_art")!=null:arena.hospital_art.refresh()

func visible_gates() -> Array:
	var result: Array=[]
	for index in super.visible_gates():
		if arena.containers[index].floor<9:result.append(index)
	return result
