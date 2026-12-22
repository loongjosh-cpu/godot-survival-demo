extends Node2D
var arena
var textures: Dictionary = {}
var stair_sprites: Array = []
var boards: Array = []
var stair_labels: Array = []
var zones: Array = [
	{"rect":Rect2(72,336,1392,96),"texture":"corridor-north"},
	{"rect":Rect2(72,720,1392,96),"texture":"corridor-south"},
	{"rect":Rect2(432,432,96,288),"texture":"corridor-link"},
	{"rect":Rect2(1008,432,96,288),"texture":"corridor-link"}]
func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for id in ["corridor-north","corridor-south","corridor-link","stairs-up","stairs-down","noticeboard"]:
		var version := "v2" if id in ["stairs-up","stairs-down"] else "v1"
		textures[id] = load("res://expedition/art/school/%s-%s.png" % [id,version])
	for index in range(arena.portals.size()):
		var entry: Dictionary = arena.portals[index]
		if entry.floor not in [1,2] or entry.to not in [1,2]: continue
		var sprite := Sprite2D.new(); sprite.texture = textures["stairs-up" if entry.to > entry.floor else "stairs-down"]
		sprite.position = entry.position; sprite.z_index = 1; sprite.set_meta("portal",index)
		add_child(sprite); stair_sprites.append(sprite)
		var label := Node2D.new(); label.position = entry.position+Vector2(-22,-40); label.z_index = 2000; label.set_meta("portal",index)
		var title: String = ("上楼" if entry.to > entry.floor else "下楼")+" [E]"
		label.draw.connect(func(): arena.ui.font.draw_string(label.get_canvas_item(),Vector2.ZERO,title,HORIZONTAL_ALIGNMENT_LEFT,-1,9,Color("eedbb5")))
		add_child(label); stair_labels.append(label)
	for floor_index in [1,2]:
		var board := Sprite2D.new(); board.texture = textures.noticeboard; board.centered = false
		board.position = Vector2(96,296); board.scale = Vector2(0.5,0.5); board.z_index = 336; board.set_meta("floor",floor_index)
		add_child(board); boards.append(board)
func refresh() -> void:
	visible = arena.phase == "field" and arena.current_floor in [1,2]
	for value in stair_sprites: value.visible = visible and arena.portals[int(value.get_meta("portal"))].floor == arena.current_floor
	for value in stair_labels: value.visible = visible and arena.portals[int(value.get_meta("portal"))].floor == arena.current_floor
	for value in boards: value.visible = visible and int(value.get_meta("floor")) == arena.current_floor
	queue_redraw()
func _draw() -> void:
	if not visible or textures.is_empty(): return
	for zone in zones:
		var r: Rect2 = zone.rect
		for y in range(int(r.position.y),int(r.end.y),48):
			for x in range(int(r.position.x),int(r.end.x),48):
				draw_texture(textures[zone.texture],Vector2(x,y))
	arena.ui.font.draw_string(get_canvas_item(),Vector2(624,370),"北走廊 · 西楼梯",HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("e0e7d0"))
	arena.ui.font.draw_string(get_canvas_item(),Vector2(624,794),"南走廊 · 东楼梯 / 门厅",HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("eee1c4"))
