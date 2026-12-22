extends Node2D

var elapsed := 0.0
var frames: Array[Texture2D] = []
var front_frames: Array[Texture2D] = []
var current_frame := 0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for i in range(1, 10):
		var path := "res://pixelsprite/walk-front-left-raw/frame_%02d.png" % i
		var tex := load(path) as Texture2D
		assert(tex != null, "Missing animation frame: " + path)
		frames.append(tex)
		var front_path := "res://pixelsprite/walk-front-raw/frame_%02d.png" % i
		var front := load(front_path) as Texture2D
		assert(front != null, "Missing animation frame: " + front_path)
		front_frames.append(front)
	var label := Label.new()
	label.text = "PixelSprite: 9 frames / 8 fps\nFront-left | Front | 48 px canvas game scale"
	label.position = Vector2(12, 8)
	label.add_theme_font_size_override("font_size", 13)
	add_child(label)
	queue_redraw()

func _process(delta: float) -> void:
	elapsed += delta
	current_frame = int(elapsed * 8.0) % frames.size()
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0, 0, 480, 270), Color("202b32"))
	for x in range(0, 480, 16):
		draw_line(Vector2(x, 60), Vector2(x, 270), Color("2b3840"))
	for y in range(60, 270, 16):
		draw_line(Vector2(0, y), Vector2(480, y), Color("2b3840"))
	draw_line(Vector2(10, 235), Vector2(470, 235), Color("bb794c"), 1)
	if frames.is_empty():
		return
	var tex := frames[current_frame]
	draw_texture_rect(tex, Rect2(0, 65, 164, 169), false)
	draw_texture_rect(front_frames[current_frame], Rect2(160, 65, 159, 169), false)
	draw_texture_rect(tex, Rect2(352, 186, 47, 48), false)
	draw_texture_rect(front_frames[current_frame], Rect2(415, 186, 45, 48), false)
	for i in range(frames.size()):
		var c := Color("da9a68") if i == current_frame else Color("425563")
		draw_rect(Rect2(150 + i * 20, 250, 14, 8), c)
