extends RefCounted
# World prop presentation only: collision, search and crafting data remain separate.
static var regions: Dictionary={}
static var atlas_cache: Dictionary={}
static var bases: Dictionary={}
static func region(path: String) -> Rect2:
	if regions.has(path): return regions[path]
	var texture: Texture2D=load(path)
	var bounds:=Rect2(texture.get_image().get_used_rect())
	# Both states share one canvas transform: opening must not resize/re-anchor the cabinet.
	var other:=path.replace("-closed-","-open-") if "-closed-" in path else path.replace("-open-","-closed-")
	if other!=path and ResourceLoader.exists(other):
		var paired: Texture2D=load(other)
		bounds=bounds.merge(Rect2(paired.get_image().get_used_rect()))
	regions[path]=bounds
	return bounds
static func texture(path: String) -> Texture2D:
	if not atlas_cache.has(path):
		var image:=AtlasTexture.new(); image.atlas=load(path); image.region=region(path); atlas_cache[path]=image
	return atlas_cache[path]
static func limit(path: String, fallback: Vector2) -> Vector2:
	if "mushroom-bed-runtime" in path:return Vector2(32,52)
	if "railgun-runtime" in path:return Vector2(70,76)
	if "barbed-wire-runtime" in path:return Vector2(26,20)
	if "sandbag-runtime" in path:return Vector2(26,28)
	if "drying_rack-runtime" in path:return Vector2(52,48)
	if "pickling_vat-runtime" in path:return Vector2(30,38)
	if "composter-runtime" in path:return Vector2(30,36)
	if "brewer-runtime" in path:return Vector2(48,52)
	if "medical_table-runtime" in path:return Vector2(48,50)
	if "distiller-runtime" in path:return Vector2(48,54)
	if "stone-mill-runtime" in path: return Vector2(26,50)
	if "fridge-" in path: return Vector2(46,68)
	if "freezer-" in path: return Vector2(70,54)
	if "nursery-runtime" in path: return Vector2(26,48)
	if "greenhouse-runtime" in path: return Vector2(94,74)
	if "electric-kitchen-runtime" in path: return Vector2(72,50)
	if "large-battery-runtime" in path: return Vector2(48,48)
	if "large-generator-runtime" in path: return Vector2(70,62)
	if "generator-runtime" in path: return Vector2(48,44)
	if "small-solar-runtime-v3" in path: return Vector2(26,24)
	if "medium-solar-runtime-v3" in path: return Vector2(50,30)
	if "large-solar-runtime-v3" in path: return Vector2(50,46)
	if "medium-solar-runtime" in path: return Vector2(72,48)
	if "large-solar-runtime" in path: return Vector2(96,56)
	if "solar-runtime" in path: return Vector2(60,36) if "-v2" in path else Vector2(32,48)
	if "battery-runtime" in path: return Vector2(48,36)
	if "sewing-runtime" in path: return Vector2(64,48)
	if "container-file-" in path: return Vector2(32,36)
	if "container-supply-" in path: return Vector2(32,30)
	if "workbench-v1" in path: return Vector2(88,58)
	if "heavy-storage-rack" in path: return Vector2(48,81)
	if "well-runtime" in path or "furnace-runtime" in path: return Vector2(48,56)
	return fallback
static func base(path: String) -> Rect2:
	var closed:=path.replace("-open-","-closed-")
	if not bases.has(closed):
		var image: Texture2D=load(closed); bases[closed]=Rect2(image.get_image().get_used_rect())
	return bases[closed]
static func scale_for(path: String, maximum: Vector2) -> float:
	var body:=base(path); return minf(maximum.x/body.size.x,maximum.y/body.size.y)
static func fitted(path: String, maximum: Vector2) -> Vector2:
	return region(path).size*scale_for(path,maximum)
static func anchor_offset(path: String) -> Vector2:
	var body:=base(path); return region(path).position-Vector2(body.get_center().x,body.end.y)
static func placement_rect(path: String,point: Vector2,maximum: Vector2) -> Rect2:
	return Rect2(point+anchor_offset(path)*scale_for(path,maximum),fitted(path,maximum))
static func configure(sprite: Sprite2D,path: String,maximum: Vector2) -> Vector2:
	var bounds:=region(path); var size:=fitted(path,maximum)
	sprite.region_enabled=true; sprite.region_rect=bounds; sprite.region_filter_clip_enabled=true; sprite.centered=false
	sprite.scale=Vector2.ONE*scale_for(path,maximum); sprite.offset=anchor_offset(path)
	sprite.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	return size
static func contact(sprite: Sprite2D,width: float) -> void:
	if sprite.has_meta("contact_shadow"): return
	sprite.set_meta("contact_shadow",true)
	# Draw in the same CanvasItem so fog, floor visibility and fading also hide the shadow.
	sprite.draw.connect(func():
		# Some map skins retain an invisible interaction proxy and draw the real
		# furniture/shadow at its footprint. Do not leave the proxy's shadow floating.
		if sprite.get_meta("suppress_contact_shadow",false):return
		var half:=floorf(width*0.5)
		sprite.draw_set_transform(Vector2.ZERO,0,Vector2.ONE/sprite.scale)
		sprite.draw_colored_polygon(PackedVector2Array([Vector2(-half,0),Vector2(half-2,0),Vector2(half+3,2),Vector2(half,4),Vector2(-half+2,3)]),Color(0.07,0.09,0.07,0.16))
		sprite.draw_line(Vector2(-half+2,0),Vector2(half-1,0),Color(0.06,0.08,0.06,0.22),1,false)
		sprite.draw_set_transform(Vector2.ZERO))
	sprite.queue_redraw()
