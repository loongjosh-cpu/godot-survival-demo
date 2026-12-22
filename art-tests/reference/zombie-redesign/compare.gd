extends Node2D

# Independent art review scene. Does not replace the combat prototype.
const DIRECTIONS = ["front", "left", "right", "back"]
var textures: Dictionary = {}

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0, 0, 480, 270), Color("202b32"))
	var font = ThemeDB.fallback_font
	draw_string(font, Vector2(14, 23), "FOUR-DIRECTION ART REVIEW  |  static samples", HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
	draw_string(font, Vector2(14, 43), "Survivor / Zombie    |    same 48 px visible height", HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
	for i in range(4):
		var x = 66 + i * 116
		draw_rect(Rect2(x - 51, 61, 102, 182), Color("354544"))
		for y in range(72, 243, 24):
			draw_line(Vector2(x - 51, y), Vector2(x + 51, y), Color("435553"))
		draw_string(font, Vector2(x - 26, 82), DIRECTIONS[i].to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
		_draw_character("res://pixelsprite/walk-%s-raw/frame_01.png" % DIRECTIONS[i], Vector2(x - 23, 153))
		_draw_character("res://reference/zombie-redesign/four-directions/%s.png" % DIRECTIONS[i], Vector2(x + 23, 153))
		_draw_character("res://reference/zombie-redesign/four-directions/%s.png" % DIRECTIONS[i], Vector2(x, 233), 64.0)
	draw_string(font, Vector2(14, 262), "Feet lines = anchors. Bottom row: 64 px detail check. No animation yet.", HORIZONTAL_ALIGNMENT_LEFT, -1, 10)

func _draw_character(path: String, feet: Vector2, height: float = 48.0) -> void:
	if not ResourceLoader.exists(path):
		return
	if not textures.has(path):
		textures[path] = load(path) as Texture2D
	var tex: Texture2D = textures[path]
	var bounds = tex.get_image().get_used_rect()
	var size = Vector2(bounds.size) * height / bounds.size.y
	draw_line(feet - Vector2(18, 0), feet + Vector2(18, 0), Color("b5b891"))
	draw_texture_rect_region(tex, Rect2(feet - Vector2(size.x / 2.0, size.y), size), Rect2(bounds))
