extends SceneTree
var checks := 0
func _initialize(): call_deferred("verify")
func check(value: bool,title: String):
	if not value: printerr("FAIL: "+title); quit(1); assert(value,title)
	checks += 1; print("PASS: "+title)
func verify():
	var arena = load("res://expedition/run.tscn").instantiate(); root.add_child(arena); arena.deploy(); arena.set_physics_process(false)
	for z in arena.zombies: z.set_physics_process(false)
	var enemy = arena.zombies[0]; enemy.position = Vector2(168,400); enemy.home = Vector2(100,400)
	arena.player.position = Vector2(198,400); enemy._physics_process(0.1)
	check(enemy.state == "chase" and enemy.search_time == 8,"detection starts eight-second target memory")
	arena.player.position = Vector2(400,400); enemy._physics_process(0.1)
	check(enemy.state == "chase" and enemy.last_seen == arena.player.position,"range exit continues chasing visible target")
	enemy._physics_process(7.8)
	check(enemy.state == "chase" and enemy.search_time > 0,"target retained until eight seconds expire")
	enemy._physics_process(0.11)
	check(enemy.state in ["return","idle"],"continuous eight-second range exit loses target")
	arena.player.position = enemy.position+Vector2(30,0); enemy._physics_process(0.1)
	check(enemy.state == "chase" and enemy.search_time == 8,"reentry reacquires and resets full memory")
	arena.player.position = Vector2(400,400); enemy._physics_process(5)
	arena.player.position = enemy.position+Vector2(30,0); enemy._physics_process(0.1)
	arena.player.position = Vector2(400,400); enemy._physics_process(4)
	check(enemy.state == "chase" and is_equal_approx(enemy.search_time,4),"separate escapes do not accumulate after reentry")
	enemy.position = Vector2(260,240); arena.player.position = Vector2(320,240); enemy.last_seen = Vector2(260,240); enemy.search_time = 8
	enemy._physics_process(0.1)
	check(enemy.state == "search" and enemy.last_seen == Vector2(260,240),"wall occlusion searches last known position without tracking through walls")
	enemy.last_seen = Vector2(300,240); enemy._physics_process(8)
	check(enemy.state in ["return","idle"],"unreachable last position cannot retain aggro forever")
	enemy.position = Vector2(168,400); arena.player.position = Vector2(198,400); enemy._physics_process(0.1)
	arena.player.position = Vector2(400,400); enemy.set_physics_process(true); arena.ui.toggle_character()
	var left: float = enemy.search_time
	for i in range(15): await physics_frame
	check(enemy.search_time == left,"inventory pause also freezes target memory countdown")
	check(not arena.persistence_enabled,"memory change keeps test saves disabled")
	print("TARGET MEMORY CHECKS PASSED: ",checks); quit()
