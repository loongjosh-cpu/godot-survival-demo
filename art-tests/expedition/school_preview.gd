extends "res://expedition/school_run.gd"
func _ready() -> void:
	super._ready(); deploy()
	var flags := OS.get_cmdline_user_args()
	if flags.has("door-preview") or flags.has("indoor-preview") or flags.has("library-preview") or flags.has("classroom-preview") or flags.has("south-classroom-preview") or flags.has("study-preview") or flags.has("stairs-up-preview") or flags.has("stairs-down-preview") or flags.has("office-preview") or flags.has("clinic-preview") or flags.has("workshop-preview") or flags.has("atrium-preview") or flags.has("lobby-preview") or flags.has("store-preview"):
		player.position = Vector2(432,340); transition_portal(0)
		if flags.has("door-preview"):
			player.position = Vector2(276,360)
			if flags.has("door-open") or flags.has("door-inside"):
				doors.entries[0].open = true; apply_geometry(); refresh_information()
			if flags.has("door-inside"): player.position = Vector2(276,292)
		elif flags.has("library-preview"):
			player.position = Vector2(144,384); transition_portal(2); player.position = Vector2(768,576)
		elif flags.has("workshop-preview"): player.position = Vector2(264,576)
		elif flags.has("atrium-preview"): player.position = Vector2(864,600)
		elif flags.has("lobby-preview"): player.position = Vector2(768,912)
		elif flags.has("store-preview"): player.position = Vector2(1272,924)
		elif flags.has("office-preview"): player.position = Vector2(744,240)
		elif flags.has("clinic-preview"): player.position = Vector2(1272,576)
		elif flags.has("classroom-preview"): player.position = Vector2(276,276)
		elif flags.has("south-classroom-preview"): player.position = Vector2(408,912)
		elif flags.has("stairs-up-preview"): player.position = Vector2(216,384)
		elif flags.has("stairs-down-preview"):
			player.position = Vector2(144,384); transition_portal(2); player.position = Vector2(216,384)
		elif flags.has("study-preview"):
			player.position = Vector2(144,384); transition_portal(2); player.position = Vector2(276,276)
		else: player.position = Vector2(768,768)
	else: player.position = Vector2(432,400)
	if flags.has("cabinet-occlusion-preview"): player.position = Vector2(816,276)
	if flags.has("door-operation-preview"):
		player.position = Vector2(250,306); doors.entries[0].open = false; apply_geometry(); refresh_information()
		doors.set_physics_process(false); doors.begin(0,player); doors._physics_process(0.75)
	if flags.has("open-containers"):
		for index in [1,4,7]: containers[index].progress = containers[index].duration
	if flags.has("empty-file"):
		for id in containers[1].loot: containers[1].loot[id] = 0
	if flags.has("container-ui-preview"):
		player.position = container_position(1)+Vector2(0,20); containers[1].progress = containers[1].duration; begin_search(1)
	set_physics_process(false)
	for enemy in zombies: enemy.set_physics_process(false)
	if flags.has("art-review"):
		camera.zoom = Vector2(0.8,0.8); camera.offset = Vector2(0,-95); ui.hide()
	refresh_information(); wall_art._physics_process(0.3)
	update_props(); camera.reset_smoothing(); _update_sprite(); publish_presentation(); ui.rebuild()
