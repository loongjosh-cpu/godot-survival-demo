extends "res://expedition/school_demo_campus_art.gd"
## Reviewed facade materials, packaged as project resources. Geometry stays in the base renderer.
const MATERIAL_ROOT="res://expedition/art/school/materials-v1/"
var plaster: Texture2D
var concrete: Texture2D
var asphalt: Texture2D
var window_texture: Texture2D
var stone: Texture2D
var contact: Texture2D
var roof_flat: Texture2D
var roof_metal: Texture2D
var roof_cross: Texture2D
var annex_textures: Dictionary={}
func _ready() -> void:
	plaster=load(MATERIAL_ROOT+"facade/plaster.png")
	concrete=load(MATERIAL_ROOT+"ground/concrete-atlas.png")
	asphalt=load(MATERIAL_ROOT+"ground/asphalt-atlas.png")
	window_texture=load(MATERIAL_ROOT+"facade/window.png")
	stone=load(MATERIAL_ROOT+"facade/stone.png")
	contact=load(MATERIAL_ROOT+"facade/window-contact.png")
	roof_flat=load(MATERIAL_ROOT+"landscape/roof-flat.png")
	roof_metal=load(MATERIAL_ROOT+"landscape/roof-metal.png")
	roof_cross=load(MATERIAL_ROOT+"landscape/roof-metal-cross.png")
	for key in ["canteen","loading","gym","vents","metal-double","metal-single","high-window"]:
		annex_textures[key]=load(MATERIAL_ROOT+"annex/"+key+".png")
	annex_textures["workshop"]=load(MATERIAL_ROOT+"service/workshop.png")
	super._ready()
	for prop in props:
		if prop.get_meta("kind")=="campus-clock":
			prop.texture=load(MATERIAL_ROOT+"facade/entrance.png")
			prop.scale=Vector2.ONE/3.0;prop.offset=Vector2(-360,-288)
		elif str(prop.get_meta("kind")) in ["campus-canteen","campus-loading","campus-gym","campus-vents"]:
			var key: String=str(prop.get_meta("kind")).trim_prefix("campus-")
			prop.texture=annex_textures[key];prop.scale=Vector2.ONE/3.0
			var old_height: float={"canteen":64,"loading":96,"gym":144,"vents":128}[key]
			prop.offset=Vector2(-prop.texture.get_width()/2.0,-old_height*3)
		elif prop.get_meta("kind")=="campus-workshop":
			prop.texture=annex_textures["workshop"];prop.scale=Vector2.ONE/3.0
			prop.offset=Vector2(-231,-288)
	queue_redraw()
func surface(rect: Rect2,tex: Texture2D,period: float,tint: Color=Color.WHITE) -> void:
	for y in range(int(floor(rect.position.y/period)),int(ceil(rect.end.y/period))):
		for x in range(int(floor(rect.position.x/period)),int(ceil(rect.end.x/period))):
			var tile:=Rect2(Vector2(x,y)*period,Vector2.ONE*period)
			var clip:=tile.intersection(rect)
			var source:=Rect2((clip.position-tile.position)*tex.get_width()/period,clip.size*tex.get_width()/period)
			draw_texture_rect_region(tex,clip,source,tint)
func _draw() -> void:
	super._draw()
	if not visible or window_texture==null:return
	draw_material_roofs()
	var b: Rect2=buildings[0]
	surface(Rect2(b.position.x+8,b.end.y-184,b.size.x-16,176),plaster,96)
	surface(Rect2(b.position.x,b.end.y-8,b.size.x,8),stone,96)
	for y in [b.end.y-76,b.end.y-184]:
		surface(Rect2(b.position.x+8,y,b.size.x-16,3),stone,96,Color(1.08,1.08,1.06))
	for y in [b.end.y-160,b.end.y-116,b.end.y-56]:
		for x in range(int(b.position.x+48),int(b.end.x-64),120):
			var height: float=28 if y<b.end.y-56 else 30
			var target:=Rect2(x,y+(height-28)/2,64,28)
			draw_texture_rect(contact,Rect2(x,target.end.y,64,8),false)
			draw_texture_rect(window_texture,target,false)
	surface(Rect2(2466,1200,60,54),concrete,384)
	for offset in range(3):
		var shade:=Color(0.08,0.08,0.06,.10*(1.0-offset/3.0))
		draw_line(Vector2(b.position.x,b.end.y+offset),Vector2(2466,b.end.y+offset),shade,1)
		draw_line(Vector2(2526,b.end.y+offset),Vector2(b.end.x,b.end.y+offset),shade,1)
	draw_annex_facades()

func draw_material_roofs() -> void:
	for index in range(buildings.size()):
		var b: Rect2=buildings[index]
		var bottom: float=b.end.y-(184 if index==0 else 72)
		var roof:=Rect2(b.position+Vector2(8,8),Vector2(b.size.x-16,bottom-b.position.y-8))
		var texture: Texture2D=roof_flat if index in [0,4] else (roof_cross if index==2 else roof_metal)
		var tint: Color=[Color(1.02,1.02,.99),Color(1.00,.98,.93),Color(.87,.98,1.02),Color(.95,.88,.75),Color(.88,.93,.88)][index]
		surface(roof,texture,384 if index in [0,4] else 192,tint)
		# Parapets stay inside the original solid building footprint.
		surface(Rect2(b.position.x,b.position.y,b.size.x,8),stone,96,Color(1.12,1.12,1.08))
		surface(Rect2(b.position.x,b.position.y,8,b.size.y),stone,96)
		surface(Rect2(b.end.x-8,b.position.y,8,b.size.y),stone,96,Color(.83,.85,.81))
		if index==2:
			# Retain the already-established long-span roof truss motif, with quieter contrast.
			for y in range(int(b.position.y+96),int(b.end.y-144),192):
				draw_line(Vector2(b.position.x+88,y),Vector2(b.get_center().x,y-42),Color(.68,.73,.68,.35),2)
				draw_line(Vector2(b.get_center().x,y-42),Vector2(b.end.x-88,y),Color(.68,.73,.68,.35),2)

func draw_annex_facades() -> void:
	for index in [1,2,3,4]:
		var b: Rect2=buildings[index]
		var tint: Color={1:Color(1.04,1.02,.94),2:Color(.91,1.00,.99),3:Color(1.02,.99,.90),4:Color(.95,1.00,.96)}[index]
		surface(Rect2(b.position.x+8,b.end.y-72,b.size.x-16,64),plaster,96,tint)
		surface(Rect2(b.position.x,b.end.y-8,b.size.x,8),stone,96)
		for x in range(int(b.position.x+48),int(b.end.x-64),120):
			draw_texture_rect(window_texture,Rect2(x,b.end.y-55,64,28),false)
		if index==1:
			# Existing east-side service facade, with the loading door supplied by its landmark.
			surface(Rect2(b.end.x-56,b.position.y+8,48,b.size.y-16),plaster,96,tint)
			surface(Rect2(b.end.x-8,b.position.y,8,b.size.y),stone,96)
		elif index==2:
			# Keep both original high-window columns; replace only their surface representation.
			for x in [b.position.x+8,b.end.x-64]:
				surface(Rect2(x,b.position.y+24,56,b.size.y-96),plaster,96,tint)
			for y in range(int(b.position.y+72),int(b.end.y-72),144):
				for x in [b.position.x+16,b.end.x-52]:
					draw_texture_rect(annex_textures["high-window"],Rect2(x,y,36,72),false)
			surface(Rect2(b.position.x,b.position.y,8,b.size.y),stone,96)
			# Existing southern gym door: same rectangle as the legacy facade, no new portal.
			draw_texture_rect(annex_textures["metal-double"],Rect2(3924,1308,72,54),false)
		elif index==4:
			# The guardhouse's only entrance is on the east, not on its northern roof edge.
			surface(Rect2(b.end.x-56,b.position.y+8,48,b.size.y-16),plaster,96,tint)
			surface(Rect2(b.end.x-8,b.position.y,8,b.size.y),stone,96)
			draw_texture_rect(annex_textures["metal-single"],Rect2(894,2628,36,72),false)
		# The old apron was a green rectangle; reuse the terrain's exact global UV phase.
		for entry in arena.portals:
			if entry.floor!=0:continue
			if portal_building_index(entry)!=index:continue
			var p: Vector2=entry.position
			var near:=Vector2(clampf(p.x,b.position.x,b.end.x),clampf(p.y,b.position.y,b.end.y))
			if p.distance_to(near)>42:continue
			var inside:=Vector2(clampf(p.x,b.position.x+6,b.end.x-6),clampf(p.y,b.position.y+6,b.end.y-6))
			var apron:=Rect2(p-Vector2(30,18),Vector2(60,36)).merge(Rect2(inside-Vector2(30,18),Vector2(60,36)))
			var outside:=Rect2()
			if p.x<b.position.x:outside=Rect2(apron.position,Vector2(b.position.x-apron.position.x,apron.size.y))
			elif p.x>b.end.x:outside=Rect2(b.end.x,apron.position.y,apron.end.x-b.end.x,apron.size.y)
			elif p.y>b.end.y:outside=Rect2(apron.position.x,b.end.y,apron.size.x,apron.end.y-b.end.y)
			else:outside=Rect2(apron.position,Vector2(apron.size.x,b.position.y-apron.position.y))
			var apron_texture: Texture2D=concrete
			for road_index in [0,2,3]:
				if arena.ground_art.ROADS[road_index].has_point(p):apron_texture=asphalt;break
			if outside.has_area():surface(outside,apron_texture,384)
