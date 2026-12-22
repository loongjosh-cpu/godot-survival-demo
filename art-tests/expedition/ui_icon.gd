extends Control
var kind := "heart"

func _ready() -> void:
	custom_minimum_size = Vector2(12, 12)
	mouse_filter = MOUSE_FILTER_IGNORE

func _draw() -> void:
	if kind == "heart":
		draw_colored_polygon(PackedVector2Array([Vector2(1,3),Vector2(4,1),Vector2(6,3),Vector2(8,1),Vector2(11,3),Vector2(11,6),Vector2(6,11),Vector2(1,6)]), Color("e18d7c"))
	elif kind == "bolt":
		draw_colored_polygon(PackedVector2Array([Vector2(7,0),Vector2(2,7),Vector2(5,7),Vector2(4,12),Vector2(11,4),Vector2(7,4)]), Color("e4bf6e"))

	elif kind == "water":
		draw_colored_polygon(PackedVector2Array([Vector2(6,0),Vector2(2,6),Vector2(2,9),Vector2(6,12),Vector2(10,9),Vector2(10,6)]),Color("739eaf"))
	elif kind == "energy":
		draw_rect(Rect2(1,3,10,7),Color("89b57a")); draw_rect(Rect2(4,1,4,2),Color("89b57a"))
	elif kind == "food":
		draw_circle(Vector2(6,6),5,Color("c69562")); draw_line(Vector2(3,3),Vector2(8,8),Color("654d38"),2)
	elif kind == "mind":
		draw_circle(Vector2(6,5),5,Color("b19ac5")); draw_rect(Rect2(3,8,6,3),Color("b19ac5"))
