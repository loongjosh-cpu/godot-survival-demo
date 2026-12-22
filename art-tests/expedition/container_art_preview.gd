extends Node2D
func _ready():
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for column in range(4):
		var kind = ["desk","material","lab","safe"][column]
		for row in range(2):
			var prop := Sprite2D.new()
			prop.texture = load("res://expedition/art/school/container-%s-%s-v1.png" % [kind,"closed" if row == 0 else "open"])
			prop.scale = Vector2(0.5,0.5)
			prop.position = Vector2(60+column*120,85+row*110)
			add_child(prop)
		var label := Label.new()
		label.text = ["课桌抽屉","材料柜","实验器材柜","保险柜"][column]
		label.position = Vector2(12+column*120,215)
		label.add_theme_font_size_override("font_size",12)
		add_child(label)
	queue_redraw()
func _draw():
	draw_rect(Rect2(0,0,480,270),Color("29342f"))
