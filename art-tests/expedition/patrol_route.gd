extends RefCounted
## Route cursor only: geometry, door operation and movement belong to the actor.
## No clock is read here; callers supply unpaused simulation time.
var points: PackedVector2Array = []
var cursor := 0
var direction := 1
var wait_left := 0.0
var endpoint_wait := 0.0
var arrival_distance := 3.0
var looped := false
var point_waits: Dictionary = {}

func configure(route: PackedVector2Array, pause_seconds: float, arrival: float = 3.0) -> bool:
	if route.size() < 2 or pause_seconds < 0.0 or arrival <= 0.0:
		return false
	var distance := 0.0
	for index in range(1, route.size()):
		distance += route[index - 1].distance_to(route[index])
	if distance <= arrival:
		return false
	points = route.duplicate()
	looped = false
	point_waits.clear()
	endpoint_wait = pause_seconds
	arrival_distance = arrival
	cursor = 0
	direction = 1
	wait_left = 0.0
	return true

func active() -> bool:
	return points.size() >= 2

func advance_passed_straight_point(position: Vector2, clear_segment: Callable) -> void:
	if not looped or points.size() < 3 or wait_left > 0.0 or point_waits.has(str(cursor)):
		return
	var point := points[cursor]
	var offset := position - point
	# Avoidance can carry a body around a sampled point. Keep moving forward
	# once it has already passed the point, within two body radii.
	if offset.length_squared() > 196.0:
		return
	var next := (cursor + 1) % points.size()
	var incoming := points[(cursor - 1 + points.size()) % points.size()].direction_to(point)
	var outgoing := point.direction_to(points[next])
	if incoming.dot(outgoing) < 0.999 or offset.dot(incoming) < 0.0:
		return
	if clear_segment.call(position, points[next]):
		cursor = next

func configure_loop(route: PackedVector2Array, pauses: Dictionary) -> bool:
	if not configure(route,0.0,0.5):return false
	looped=true;point_waits=pauses.duplicate()
	return true

func target(position: Vector2, delta: float) -> Vector2:
	if not active() or delta <= 0.0:
		return position
	if wait_left > 0.0:
		wait_left = maxf(0.0, wait_left - delta)
		if wait_left > 0.000001:
			return position
	if position.distance_to(points[cursor]) <= arrival_distance:
		if looped:
			wait_left=float(point_waits.get(str(cursor),0.0));cursor=(cursor+1)%points.size()
			return position if wait_left>0.0 else points[cursor]
		var endpoint := cursor == points.size() - 1 or cursor == 0 and direction < 0
		if endpoint:
			direction = -direction
			cursor += direction
			wait_left = endpoint_wait
			if wait_left > 0.0:
				return position
		else:
			cursor += direction
	return points[cursor]
