extends Control
var arena

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(0,0,480,45),Color(0.07,0.1,0.1,0.9))
	draw_string(font,Vector2(10,15),"HP %d    ST %d    %s    %s" % [arena.health,arena.stamina,arena.mode.to_upper(),arena.WEAPONS[arena.weapon_index].name],HORIZONTAL_ALIGNMENT_LEFT,-1,12)
	draw_string(font,Vector2(10,32),"WASD | Shift Run | Caps Sneak | J / LMB Attack",HORIZONTAL_ALIGNMENT_LEFT,-1,10)
	var map := Rect2(384,6,88,54)
	draw_rect(map,Color("152320"))
	var scale := Vector2(88.0/864,54.0/528)
	for wall in arena.walls: draw_rect(Rect2(map.position+wall.position*scale,wall.size*scale),Color("938672"))
	draw_circle(map.position+arena.player.position*scale,2,Color("f4d68b"))
	draw_rect(map,Color("7e9388"),false)
	if arena.feedback_time>0 or arena.health<=0:
		draw_rect(Rect2(0,250,480,20),Color(0.07,0.1,0.1,0.9))
		draw_string(font,Vector2(10,264),arena.feedback,HORIZONTAL_ALIGNMENT_LEFT,-1,11)
