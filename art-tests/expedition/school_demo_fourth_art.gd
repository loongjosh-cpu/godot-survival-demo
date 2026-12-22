extends "res://expedition/school_demo_second_art.gd"
## Static fourth-floor landmarks, source map geometry stays authoritative.
func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	for furniture in arena.Layout.furniture(4):
		var foot: Rect2=furniture.rect
		if foot.position==Vector2(1056,120):
			add_prop("archive-cart",Vector2(foot.get_center().x,foot.end.y),foot);decorated.append(foot)
		elif foot.position==Vector2(1296,120):
			add_prop("archive-boxes",Vector2(foot.get_center().x,foot.end.y),foot);decorated.append(foot)
	for i in range(4):
		add_prop("portrait-"+str(i),Vector2([600,672,864,936][i],828))
	add_prop("school-history",Vector2(768,1044))
	add_prop("archive-sign",Vector2(1188,300))
	refresh()
func refresh() -> void:
	visible=arena.phase=="field" and arena.current_floor==4
	update_visibility();queue_redraw()
func _draw() -> void:
	if not visible:return
	tile(Rect2(Vector2.ZERO,Vector2(arena.floor_sizes[4])),CORRIDOR,Color.WHITE)
	for room in arena.Layout.rooms(4):
		tile(room.rect.grow(-6),FLOOR,Color(.99,.94,.82) if room.rect.has_point(Vector2(768,936)) else Color(.95,.97,.90))
	for furniture in arena.Layout.furniture(4):
		var foot: Rect2=furniture.rect
		if decorated.has(foot):continue
		draw_rect(foot,Color("8e8b75"));draw_rect(foot,Color("bac0a8"),false,1)
