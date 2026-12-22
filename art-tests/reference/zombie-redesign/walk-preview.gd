extends Node2D

const DIRECTIONS = ["front", "left", "right", "back"]
var elapsed := 0.0
var actors: Array[Sprite2D] = []
var groups: Array = []

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for i in range(4):
		var frames: Array[Texture2D] = []
		for n in range(1, 10):
			frames.append(load("res://pixelsprite/zombie-walk/%s/frame_%02d.png" % [DIRECTIONS[i], n]))
		groups.append(frames)
		for row in range(2):
			var actor := Sprite2D.new()
			actor.texture = frames[0]
			var height := 48.0 if row == 0 else 96.0
			var factor := height / (frames[0].get_height() - 8.0)
			actor.scale = Vector2.ONE * factor
			actor.position = Vector2(66 + i * 116, (135 if row == 0 else 247) - (frames[0].get_height() / 2.0 - 4.0) * factor)
			add_child(actor)
			actors.append(actor)

func _process(delta: float) -> void:
	elapsed += delta
	for i in range(4):
		for row in range(2):
			actors[i * 2 + row].texture = groups[i][int(elapsed * 8.0) % 9]

func _draw() -> void:
	draw_rect(Rect2(0, 0, 480, 270), Color("202b32"))
	var font = ThemeDB.fallback_font
	draw_string(font, Vector2(12, 23), "ZOMBIE WALK  |  4 directions / 9 frames / 8 fps", HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
	draw_string(font, Vector2(12, 43), "48 px gameplay size / 96 px detail preview", HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
	for i in range(4):
		var x = 66 + i * 116
		draw_rect(Rect2(x - 51, 56, 102, 197), Color("354544"))
		draw_string(font, Vector2(x - 24, 75), DIRECTIONS[i].to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
		for y in [135, 247]:
			draw_line(Vector2(x - 45, y), Vector2(x + 45, y), Color("b5b891"))
