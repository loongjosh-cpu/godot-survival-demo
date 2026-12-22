extends SceneTree
var checks := 0
var failed := 0
const Route = preload("res://expedition/patrol_route.gd")
func _initialize(): call_deferred("verify")
func check(value: bool, title: String):
	checks += 1
	if not value: failed += 1; printerr("FAIL: " + title)
func verify():
	var route = Route.new()
	check(not route.configure(PackedVector2Array([Vector2.ZERO]), 1.0), "single point cannot masquerade as patrol")
	check(not route.configure(PackedVector2Array([Vector2.ZERO, Vector2.ZERO]), 1.0), "zero length patrol rejected")
	check(route.configure(PackedVector2Array([Vector2.ZERO, Vector2(24, 0), Vector2(48, 0)]), 1.0), "route accepted with caller supplied timings")
	check(route.target(Vector2.ZERO, 0.1) == Vector2(24, 0), "start advances to next waypoint")
	check(route.target(Vector2(24, 0), 0.1) == Vector2(48, 0), "intermediate waypoint advances without end wait")
	check(route.target(Vector2(48, 0), 0.1) == Vector2(48, 0) and route.direction == -1, "far endpoint reverses and waits")
	var before: float = route.wait_left
	check(route.target(Vector2(48, 0), 0.0) == Vector2(48, 0) and route.wait_left == before, "zero simulation delta does not spend wait")
	route.target(Vector2(48, 0), 0.5)
	check(is_equal_approx(route.wait_left, 0.5), "only active elapsed time spends pause")
	check(route.target(Vector2(48, 0), 0.5) == Vector2(24, 0), "wait completion resumes reverse traversal")
	check(route.target(Vector2(24, 0), 0.1) == Vector2.ZERO, "reverse route uses intermediate node")
	check(route.target(Vector2.ZERO, 0.1) == Vector2.ZERO and route.direction == 1, "near endpoint reverses without negative cursor")
	var loop := Route.new()
	var path := PackedVector2Array([Vector2.ZERO, Vector2(12, 0), Vector2(24, 0), Vector2(24, 12)])
	var clear := func(_from: Vector2, _to: Vector2) -> bool: return true
	var blocked := func(_from: Vector2, _to: Vector2) -> bool: return false
	loop.configure_loop(path, {})
	loop.cursor = 1
	loop.advance_passed_straight_point(Vector2(11, 6), clear)
	check(loop.cursor == 1, "sidestep before a straight point does not advance")
	loop.advance_passed_straight_point(Vector2(14, 6), blocked)
	check(loop.cursor == 1, "sidestep cannot advance through a closed segment")
	loop.advance_passed_straight_point(Vector2(14, 6), clear)
	check(loop.cursor == 2, "clear sidestep past straight point continues forward")
	loop.advance_passed_straight_point(Vector2(24, 6), clear)
	check(loop.cursor == 2, "corner still requires its waypoint")
	loop.configure_loop(path, {"1":1.0})
	loop.cursor = 1
	loop.advance_passed_straight_point(Vector2(14, 6), clear)
	check(loop.cursor == 1, "original patrol wait point still requires arrival")
	var arena = load("res://expedition/school.tscn").instantiate()
	root.add_child(arena); arena.set_physics_process(false); arena.deploy()
	for enemy in arena.zombies: enemy.set_physics_process(false)
	for entry in arena.doors.entries: entry.open = true
	arena.current_floor = 1; arena.apply_floor()
	for enemy in arena.zombies: enemy.set_physics_process(false)
	var actor = arena.zombies[2]
	actor.position = Vector2(600, 384); actor.home = actor.position; actor.state = "idle"
	arena.player.position = Vector2(1400, 940)
	actor.patrol_route.configure(PackedVector2Array([actor.position, Vector2(840, 384)]), 1.0)
	await physics_frame
	var origin: Vector2 = actor.position
	actor._physics_process(0.1)
	check(actor.velocity.x > 0.0 and actor.position.x > origin.x, "real zombie follows configured route through arena pathfinding")
	actor.state = "attack"; actor.timer = 0.0; actor.search_time = 8.0
	var cursor: int = actor.patrol_route.cursor
	actor._physics_process(0.1)
	check(actor.patrol_route.cursor == cursor and actor.velocity == Vector2.ZERO, "attack state takes priority over route")
	actor.state = "idle"; actor.position = Vector2(840, 384)
	actor._physics_process(0.1)
	check(actor.patrol_route.wait_left > 0.0 and actor.velocity == Vector2.ZERO, "real actor waits at patrol endpoint")
	before = actor.patrol_route.wait_left
	actor.set_physics_process(true)
	arena.ui.menu_open = true; arena.ui.sync_pause()
	await physics_frame; await physics_frame
	check(actor.patrol_route.wait_left == before, "inventory world pause freezes actual route state")
	arena.ui.menu_open = false; arena.ui.sync_pause()
	await physics_frame; await physics_frame
	check(actor.patrol_route.wait_left < before, "closing inventory resumes the same route wait")
	actor.set_physics_process(false)
	paused = false; arena.free(); await process_frame
	print("PATROL ROUTE: ", checks, " checks; failed=", failed)
	quit(1 if failed else 0)
