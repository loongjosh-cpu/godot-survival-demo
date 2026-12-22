extends Node2D

var footprint_size := Vector2(24, 24)
const WALL_HEIGHT := 16.0

func _draw() -> void:
	# Sort each wall section by its ground footprint, like the character feet.
	draw_rect(Rect2(Vector2(0, -WALL_HEIGHT), footprint_size + Vector2(0, WALL_HEIGHT)), Color("776e60"))
	draw_rect(Rect2(Vector2(0, -WALL_HEIGHT), footprint_size), Color("b4a98e"))
	draw_rect(Rect2(Vector2(0, -WALL_HEIGHT), footprint_size + Vector2(0, WALL_HEIGHT)), Color("5c574e"), false, 1)
