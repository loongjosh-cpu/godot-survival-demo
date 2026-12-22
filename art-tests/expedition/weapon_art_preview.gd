extends "res://expedition/run.gd"
var display_weapon := "Knife"
var preview_time := 0.0
var figures: Array = []
var preview_root := Node2D.new()
func _ready() -> void:
	super._ready(); deploy(); set_physics_process(false)
	for enemy in zombies: enemy.hide(); enemy.set_physics_process(false)
	player.hide(); ui.hide(); combat_feedback.hide(); camera.enabled = false
	if OS.get_cmdline_user_args().has("axe-preview"): display_weapon = "Axe"
	preview_root.z_index = 4000; add_child(preview_root)
	preview_root.draw.connect(draw_preview)
	for i in range(4):
		var figure := Sprite2D.new(); figure.scale = Vector2.ONE*2; figure.position = Vector2(64+i*116,120)
		preview_root.add_child(figure); figures.append(figure)
	show_time(0)
func _process(delta: float) -> void:
	preview_time += delta; show_time(preview_time)
func show_time(t: float) -> void:
	if not combat_feedback.weapon_poses.has(display_weapon): return
	var weapon: Dictionary = WEAPONS[0 if display_weapon == "Knife" else 2]
	var local: float = weapon.wind+weapon.active*0.5 if OS.get_cmdline_user_args().has("attack-contact") else fmod(t,1.5)
	var duration: float = weapon.wind+weapon.active+weapon.recover
	for i in range(4):
		var direction: String = ["front","back","left","right"][i]
		var index: int = combat_feedback.frame_index(direction,local,weapon) if local < duration else int(combat_feedback.weapon_pose_specs[display_weapon][direction].ready)-1
		figures[i].texture = combat_feedback.weapon_poses[display_weapon][direction][index]
	preview_root.queue_redraw()
func draw_preview() -> void:
	preview_root.draw_rect(Rect2(0,0,480,270),Color("202e28"))
	preview_root.draw_string(ThemeDB.fallback_font,Vector2(15,25),display_weapon.to_upper()+" / PIXELSPRITE / FOUR DIRECTIONS",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("d5d6b8"))
	for i in range(4):
		preview_root.draw_line(Vector2(24+i*116,192),Vector2(104+i*116,192),Color("829478"),1)
		preview_root.draw_string(ThemeDB.fallback_font,Vector2(42+i*116,222),["FRONT","BACK","LEFT","RIGHT"][i],HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color("d5d6b8"))
