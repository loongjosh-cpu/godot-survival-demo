extends "res://expedition/school_demo_campus_art.gd"
## Isolated visual candidate. Existing footprint, landmark anchor and portals stay intact.
var plaster: Texture2D
var concrete: Texture2D
func _ready() -> void:
	plaster=ImageTexture.create_from_image(Image.load_from_file("D:/AI-Art/ComfyUI/output/school-entrance-study-v1/plaster.png"))
	concrete=ImageTexture.create_from_image(Image.load_from_file("D:/AI-Art/ComfyUI/output/outdoor-material-study-v1/concrete-atlas.png"))
	super._ready()
	for prop in props:
		if prop.get_meta("kind")=="campus-clock":
			prop.texture=ImageTexture.create_from_image(Image.load_from_file("D:/AI-Art/ComfyUI/output/school-entrance-study-v1/entrance-composite.png"))
			prop.scale=Vector2.ONE/3.0;prop.offset=Vector2(-360,-288)
func surface(rect: Rect2,tex: Texture2D,period: float,tint: Color=Color.WHITE) -> void:
	for y in range(int(floor(rect.position.y/period)),int(ceil(rect.end.y/period))):
		for x in range(int(floor(rect.position.x/period)),int(ceil(rect.end.x/period))):
			var tile:=Rect2(Vector2(x,y)*period,Vector2.ONE*period)
			var clip:=tile.intersection(rect)
			var source:=Rect2((clip.position-tile.position)*tex.get_width()/period,clip.size*tex.get_width()/period)
			draw_texture_rect_region(tex,clip,source,tint)
func _draw() -> void:
	super._draw()
	if not visible or buildings.is_empty() or plaster==null:return
	var b: Rect2=buildings[0]
	# Preserve window bands and building boundaries; replace the teaching facade surface only.
	surface(Rect2(b.position.x+8,b.end.y-184,b.size.x-16,176),plaster,96)
	surface(Rect2(b.position.x+8,b.end.y-72,b.size.x-16,64),plaster,96,Color(.89,.89,.87))
	surface(Rect2(b.position.x,b.end.y-8,b.size.x,8),plaster,96,Color(.71,.72,.70))
	draw_line(Vector2(b.position.x+8,b.end.y-72),Vector2(b.end.x-8,b.end.y-72),Color("bdb9a9"),3)
	for y in [b.end.y-160,b.end.y-116,b.end.y-56]:
		for x in range(int(b.position.x+48),int(b.end.x-64),120):
			var rect:=Rect2(x,y,64,28 if y<b.end.y-56 else 30)
			draw_rect(rect.grow(2),Color("777970"));draw_rect(rect,Color("657575"))
			draw_rect(rect.grow(-3),Color("81908b"))
			draw_line(Vector2(x+32,y),Vector2(x+32,rect.end.y),Color("b8b6a6"),2)
	# Remove the old green main-door apron with exactly the ground's global UV phase.
	surface(Rect2(2466,1200,60,54),concrete,384)
