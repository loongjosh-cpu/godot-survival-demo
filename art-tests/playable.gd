extends Node2D

const SPEED := 90.0
const FPS := 8.0
var character_position := Vector2(240, 160)
var facing := "front"
var animation_time := 0.0
var moving := false
var animations: Dictionary = {}
var character := Sprite2D.new()
var status := Label.new()

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for direction in ["front", "left", "right", "back"]:
		var frames: Array[Texture2D] = []
		for index in range(1, 10):
			var path := "res://pixelsprite/walk-%s-raw/frame_%02d.png" % [direction, index]
			if ResourceLoader.exists(path):
				frames.append(load(path) as Texture2D)
		animations[direction] = frames
	add_child(character)
	status.position = Vector2(16, 12)
	status.add_theme_font_size_override("font_size", 13)
	add_child(status)
	_update_sprite()

func _physics_process(delta: float) -> void:
	var input := Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	moving = input != Vector2.ZERO
	if moving:
		var next_facing := "front"
		if absf(input.x) > absf(input.y):
			next_facing = "right" if input.x > 0 else "left"
		else:
			next_facing = "front" if input.y > 0 else "back"
		if next_facing != facing:
			animation_time = 0.0
		facing = next_facing
		character_position += input.normalized() * SPEED * delta
		character_position = character_position.clamp(Vector2(24, 100), Vector2(456, 250))
		animation_time += delta
	else:
		animation_time = 0.0
	_update_sprite()
	queue_redraw()

func _update_sprite() -> void:
	var frames: Array = animations.get(facing, [])
	if frames.is_empty():
		frames = animations.get("front", [])
	if frames.is_empty():
		return
	character.texture = frames[int(animation_time * FPS) % frames.size()]
	# Keep a fixed scale within each direction; anchor the transparent canvas at the feet.
	character.scale = Vector2.ONE * (48.0 / character.texture.get_height())
	character.position = character_position - Vector2(0, 23)
	status.text = "WASD  Move    |    %s    |    %s\n4 directions / 9 frames / 8 fps" % [facing.to_upper(), "WALK" if moving else "IDLE"]

func _draw() -> void:
	draw_rect(Rect2(0, 0, 480, 270), Color("202b32"))
	draw_rect(Rect2(12, 66, 456, 192), Color("354544"))
	for x in range(12, 468, 24):
		draw_line(Vector2(x, 66), Vector2(x, 258), Color("3e504e"))
	for y in range(66, 259, 24):
		draw_line(Vector2(12, y), Vector2(468, y), Color("3e504e"))
	draw_rect(Rect2(12, 66, 456, 192), Color("778678"), false, 2)
	draw_ellipse_shadow()

func draw_ellipse_shadow() -> void:
	var points := PackedVector2Array()
	for i in range(24):
		var angle := TAU * i / 24.0
		points.append(character_position + Vector2(cos(angle) * 10, sin(angle) * 3))
	draw_colored_polygon(points, Color(0, 0, 0, 0.25))
