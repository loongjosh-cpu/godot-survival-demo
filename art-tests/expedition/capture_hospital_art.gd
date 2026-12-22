extends SceneTree
## Same camera and locations before/after; only overview explicitly removes fog.
var arena
var label:="after"
var views=[
	[9,Vector2(1200,2100),"entrance"],
	[9,Vector2(1200,2064),"entrance-sign"],
	[9,Vector2(1200,1848),"registration"],
	[9,Vector2(984,1320),"clinic-hall"],
	[9,Vector2(768,1104),"clinic"],
	[9,Vector2(1464,1128),"garden"],
	[9,Vector2(1368,1080),"garden-landmark"],
	[9,Vector2(2328,1392),"emergency"],
	[9,Vector2(2160,1320),"triage"],
	[9,Vector2(3048,1488),"ambulance"],
	[9,Vector2(2160,744),"equipment"],
	[10,Vector2(1848,432),"ward"],
	[10,Vector2(768,1320),"archive"],
	[10,Vector2(1752,552),"ward-hall"],
	[11,Vector2(1872,432),"surgery"],
	[11,Vector2(2616,384),"reserve"],
]
func _initialize():
	for arg in OS.get_cmdline_user_args():
		if arg=="before":label="before"
		if arg in ["detail-before","detail-after"]:label=arg
		if arg in ["sample-before","sample-after"]:label=arg
		if arg in ["finish-before","finish-after"]:label=arg
		if arg in ["ward-before","ward-after"]:label=arg
		if arg in ["bed-before","bed-after"]:label=arg
		if arg in ["bed-polish-before","bed-polish-after"]:label=arg
		if arg in ["ward-trim-before","ward-trim-after"]:label=arg
		if arg in ["surgery-before","surgery-after"]:label=arg
		if arg in ["imaging-before","imaging-after"]:label=arg
		if arg in ["finish-storage-before","finish-storage-after"]:label=arg
		if arg=="closeout":label=arg
	if label=="closeout":
		views=[[9,Vector2(1200,2064),"entrance"],[9,Vector2(2940,1452),"H20"],[10,Vector2(2256,432),"ward"],[11,Vector2(1812,792),"stair-C"],[11,Vector2(2772,600),"stair-B"]]
	if label.begins_with("finish-storage-"):
		views=[[9,Vector2(2208,744),"equipment"],[9,Vector2(216,444),"linen"],[10,Vector2(768,1320),"archive"],[11,Vector2(2616,384),"reserve"],[9,Vector2(3048,1488),"ambulance"],[9,Vector2(768,1104),"clinic"],[9,Vector2(264,936),"maintenance"]]
	if label.begins_with("imaging-"):
		views=[[9,Vector2(1488,720),"imaging"],[9,Vector2(1488,672),"imaging-near"],[9,Vector2(1224,744),"lab"],[9,Vector2(1224,600),"lab-near"],[9,Vector2(1296,840),"hall"]]
	if label.begins_with("surgery-"):
		views=[[11,Vector2(1872,408),"operating"],[11,Vector2(1872,432),"operating-south"],[11,Vector2(2232,432),"prep"],[11,Vector2(2664,840),"sterile"],[11,Vector2(2616,384),"reserve"]]
		if label=="surgery-after":views.append([11,Vector2(1908,384),"operating-lamp"])
	if label.begins_with("bed-"):
		views=[[10,Vector2(2256,432),"pair"],[10,Vector2(2376,408),"east"],[10,Vector2(2256,312),"north"]]
		if label.begins_with("bed-polish-"):views.append([10,Vector2(2208,408),"bag"])
	if label.begins_with("ward-"):
		views=[[10,Vector2(1848,432),"ward201"],[10,Vector2(2256,432),"ward202"],[10,Vector2(2664,384),"single-ward"],[9,Vector2(2232,384),"nursing"],[9,Vector2(2544,360),"medicine"]]
		if label=="ward-after":views.append_array([[9,Vector2(2232,360),"nursing-wide"],[9,Vector2(2600,312),"medicine-full"]])
	if label.begins_with("ward-trim-"):
		views = [[10,Vector2(2208,408),"interior"], [10,Vector2(2220,540),"closed"], [10,Vector2(2220,540),"open"]]
	if label.begins_with("finish-"):
		if not label.begins_with("finish-storage-"):views=[[9,Vector2(1200,1776),"vertical-waiting"],[9,Vector2(1176,2016),"entry-near"],[9,Vector2(1200,1848),"registration"],[9,Vector2(2160,1320),"triage"],[9,Vector2(984,1320),"clinic-hall"]]
	call_deferred("capture")
func freeze():
	arena.set_physics_process(false);arena.field_pursuit.set_physics_process(false);arena.doors.set_physics_process(false)
	for enemy in arena.zombies:enemy.set_physics_process(false)
func save_view(id: String):
	arena.camera.force_update_scroll()
	for i in range(6):await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/hospital-art-"+label+"-"+id+".png")
func capture():
	arena=load("res://expedition/expedition_demo.tscn").instantiate();root.add_child(arena)
	arena.raids.enabled=false;freeze();arena.select_field_map("hospital")
	# Reproducible old presentation only; the approved source geometry is identical.
	if label=="bed-polish-before":arena.hospital_art.ward_polish_enabled=false
	if label=="ward-trim-before":
		arena.wall_art.ward_finish_enabled = false
		arena.doors.ward_finish_enabled = false
	arena.ui.menu_open=false;arena.ui.sync_pause();arena.deploy();freeze()
	if label.begins_with("detail-") or label.begins_with("sample-") or label.begins_with("finish-") or label.begins_with("ward-") or label.begins_with("bed-") or label.begins_with("surgery-") or label.begins_with("imaging-") or label=="closeout":arena.weather.force("clear",false)
	for spec in views:
		arena.current_floor=spec[0];arena.player.position=spec[1];arena.player.velocity=Vector2.ZERO
		for d in arena.doors.entries:d.open=false
		# Open only doors of the current room: a reproducible art view, not gameplay proof.
		for d in arena.doors.entries:
			if d.floor==spec[0] and d.room.rect.has_point(spec[1]):d.open=true
		if label.begins_with("ward-trim-"):
			var door: Dictionary = arena.doors.ward_entry
			assert(not door.is_empty())
			door.open = spec[2] == "open"
		arena.apply_floor();freeze();arena._update_sprite();arena.player.reset_physics_interpolation()
		arena.camera.reset_smoothing();arena.refresh_information();arena.publish_presentation()
		if arena.get("hospital_art")!=null:arena.hospital_art.update_visibility()
		await save_view(spec[2])
	if label.begins_with("ward-trim-") or label=="closeout":
		quit()
		return
	for zone in range(9,12):
		arena.current_floor=zone;arena.player.position=Vector2(1728,1344);arena.apply_floor();freeze()
		arena.camera.zoom=Vector2.ONE*.095;arena.camera.reset_smoothing();arena._update_sprite()
		arena.room_visibility.visible=false;arena.ui.visible=false
		for enemy in arena.zombies:enemy.visible=false
		for sprite in arena.container_sprites:sprite.self_modulate.a=1.0
		if arena.get("hospital_art")!=null:arena.hospital_art.set_review(true)
		await save_view("overview-"+str(zone-8))
	quit()
