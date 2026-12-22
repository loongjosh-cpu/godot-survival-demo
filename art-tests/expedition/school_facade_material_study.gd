extends "res://expedition/school_entrance_material_study.gd"
## Second isolated pass, based on the same generated entrance and terrain.
var window_texture: Texture2D
var stone: Texture2D
var contact: Texture2D
func _ready() -> void:
	super._ready()
	var path:="D:/AI-Art/ComfyUI/output/school-entrance-study-v2/"
	plaster=ImageTexture.create_from_image(Image.load_from_file(path+"plaster.png"))
	window_texture=ImageTexture.create_from_image(Image.load_from_file(path+"window.png"))
	stone=ImageTexture.create_from_image(Image.load_from_file(path+"stone.png"))
	contact=ImageTexture.create_from_image(Image.load_from_file(path+"window-contact.png"))
	queue_redraw()
func _draw() -> void:
	super._draw()
	if not visible or window_texture==null:return
	var b: Rect2=buildings[0]
	# Retain the exact three existing window rows and their wall ownership.
	surface(Rect2(b.position.x+8,b.end.y-184,b.size.x-16,176),plaster,96)
	surface(Rect2(b.position.x,b.end.y-8,b.size.x,8),stone,96)
	# Shallow wall courses and window contact shading, not new physical ledges.
	for y in [b.end.y-76,b.end.y-184]:
		surface(Rect2(b.position.x+8,y,b.size.x-16,3),stone,96,Color(1.08,1.08,1.06))
	for y in [b.end.y-160,b.end.y-116,b.end.y-56]:
		for x in range(int(b.position.x+48),int(b.end.x-64),120):
			var height: float=28 if y<b.end.y-56 else 30
			var target:=Rect2(x,y+(height-28)/2,64,28)
			draw_texture_rect(contact,Rect2(x,target.end.y,64,8),false)
			draw_texture_rect(window_texture,target,false)
	surface(Rect2(2466,1200,60,54),concrete,384)
	# Small, fading contact at the existing wall foot; keep the real doorway clear.
	for offset in range(3):
		var shade:=Color(0.08,0.08,0.06,.10*(1.0-offset/3.0))
		draw_line(Vector2(b.position.x,b.end.y+offset),Vector2(2466,b.end.y+offset),shade,1)
		draw_line(Vector2(2526,b.end.y+offset),Vector2(b.end.x,b.end.y+offset),shade,1)
