extends "res://expedition/school_visibility.gd"
func observable(point: Vector2) -> bool:
	if arena.phase!="field":return true
	if arena.player.position.distance_to(point)>SIGHT_RADIUS:return false
	for shape in blockers:
		if intersects(shape,arena.player.position,point):return false
	return true
