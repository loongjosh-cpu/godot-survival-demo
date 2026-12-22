extends "res://expedition/school_demo_second_art.gd"
## Third-floor static sample. Reuses tile/anchor/visibility helpers, no gameplay objects.
func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	for furniture in arena.Layout.furniture(3):
		var foot: Rect2=furniture.rect
		if foot.position==Vector2(72,480):
			add_prop("lending-desk",Vector2(foot.get_center().x,foot.end.y),foot);decorated.append(foot)
		elif foot.position==Vector2(72,600):
			add_prop("upright-books",Vector2(foot.get_center().x,foot.end.y),foot);decorated.append(foot)
	add_prop("book-end",Vector2(450,456))
	add_prop("library-clock",Vector2(336,396))
	refresh()
func refresh() -> void:
	visible=arena.phase=="field" and arena.current_floor==3
	update_visibility();queue_redraw()
func _draw() -> void:
	if not visible:return
	tile(Rect2(Vector2.ZERO,Vector2(arena.floor_sizes[3])),CORRIDOR,Color.WHITE)
	for room in arena.Layout.rooms(3):
		tile(room.rect.grow(-6),FLOOR,Color(.99,.94,.82) if room.rect.has_point(Vector2(72,480)) else Color(.95,.97,.90))
	for furniture in arena.Layout.furniture(3):
		var foot: Rect2=furniture.rect
		if decorated.has(foot):continue
		draw_rect(foot,Color("8e8b75"));draw_rect(foot,Color("bac0a8"),false,1)
