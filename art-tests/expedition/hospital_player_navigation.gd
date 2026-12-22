extends RefCounted
## Hospital player routes use clear links as well as clear cell centres.
const STEP := 24
const CLEARANCE := 6.9
const START_ID := 0
const GOAL_ID := 1
const NEIGHBOURS := [Vector2i.RIGHT, Vector2i.DOWN]
const Visibility = preload("res://expedition/school_visibility.gd")

var graph := AStar2D.new()
var bounds: Vector2i
var closed_doors: Array = []
var removed_links: Array[Vector2i] = []

func _init(floor_size: Vector2i, permanent_walls: Array) -> void:
	bounds = floor_size / STEP
	graph.reserve_space(bounds.x * bounds.y + 2)
	for y in range(bounds.y):
		for x in range(bounds.x):
			var cell := Vector2i(x, y)
			graph.add_point(cell_id(cell), centre(cell))
	for y in range(bounds.y):
		for x in range(bounds.x):
			var cell := Vector2i(x, y)
			for offset in NEIGHBOURS:
				var neighbour: Vector2i = cell + offset
				if in_bounds(neighbour):
					graph.connect_points(cell_id(cell), cell_id(neighbour))
	for wall in permanent_walls:
		block_links(wall, false)

func in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < bounds.x and cell.y < bounds.y

func cell_id(cell: Vector2i) -> int:
	return 2 + cell.x + cell.y * bounds.x

func centre(cell: Vector2i) -> Vector2:
	return Vector2(cell * STEP) + Vector2.ONE * (STEP * .5)

func block_links(shape: Rect2, remember: bool) -> void:
	var wall := shape.grow(CLEARANCE)
	var first := Vector2i((wall.position - Vector2.ONE * STEP) / STEP).max(Vector2i.ZERO)
	var last := Vector2i((wall.end + Vector2.ONE * STEP) / STEP).min(bounds - Vector2i.ONE)
	for y in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			var cell := Vector2i(x, y)
			var id := cell_id(cell)
			var point := centre(cell)
			for offset in NEIGHBOURS:
				var neighbour: Vector2i = cell + offset
				if not in_bounds(neighbour):
					continue
				var other := cell_id(neighbour)
				if graph.are_points_connected(id, other) and Visibility.intersects(wall, point, centre(neighbour)):
					graph.disconnect_points(id, other)
					if remember:
						removed_links.append(Vector2i(id, other))

func sync_doors(next_closed: Array) -> void:
	if closed_doors == next_closed:
		return
	for link in removed_links:
		graph.connect_points(link.x, link.y)
	removed_links.clear()
	for door in next_closed:
		block_links(door, true)
	closed_doors = next_closed.duplicate()

func attach_endpoint(id: int, point: Vector2, segment_clear: Callable) -> void:
	graph.add_point(id, point)
	var cell := Vector2i(point / STEP)
	for y in range(maxi(0, cell.y - 2), mini(bounds.y, cell.y + 3)):
		for x in range(maxi(0, cell.x - 2), mini(bounds.x, cell.x + 3)):
			var candidate := Vector2i(x, y)
			if segment_clear.call(point, centre(candidate)):
				graph.connect_points(id, cell_id(candidate))

func route(from: Vector2, to: Vector2, segment_clear: Callable, arrival_clear: Callable = Callable()) -> PackedVector2Array:
	# A position near a corner can see several cells on different sides.
	# Let A* pick reachable attachments for both ends.
	attach_endpoint(START_ID, from, segment_clear)
	attach_endpoint(GOAL_ID, to, arrival_clear if arrival_clear.is_valid() else segment_clear)
	var path := graph.get_point_path(START_ID, GOAL_ID)
	graph.remove_point(START_ID)
	graph.remove_point(GOAL_ID)
	if arrival_clear.is_valid() and not path.is_empty():
		# The goal node represents the interaction target. Stop on the last walkable cell.
		path.resize(path.size() - 1)
	return path
