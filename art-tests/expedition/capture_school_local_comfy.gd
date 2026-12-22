extends SceneTree
var arena
const REVIEW = "D:/AI-Art/ComfyUI/output/review-i2i/"
func _initialize():call_deferred("capture")
func shot(id: String):
	arena.current_floor=1;arena.player.position=Vector2(216,216);arena.apply_floor()
	for enemy in arena.zombies:enemy.hide();enemy.set_physics_process(false)
	arena.ui.hide();arena._update_sprite();arena.room_visibility.tick()
	arena.camera.reset_smoothing();arena.camera.force_update_scroll();arena.queue_redraw()
	await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png(REVIEW+id+".png")
func capture():
	arena=load("res://expedition/school_demo.tscn").instantiate();root.add_child(arena)
	arena.set_physics_process(false);arena.raids.enabled=false;arena.deploy();arena.field_pursuit.set_physics_process(false)
	arena.ui.menu_open=false;arena.ui.sync_pause()
	await shot("classroom-current")
	var candidate:=Image.load_from_file(REVIEW+"school_desk_i2i_v4-96x66.png")
	assert(candidate!=null)
	var texture:=ImageTexture.create_from_image(candidate)
	var replaced:=0
	for prop in arena.common_art.props:
		if prop.get_meta("kind")=="common-desk-96-34":
			prop.texture=texture;replaced+=1
	assert(replaced>0)
	await shot("classroom-i2i-v4")
	arena.free();await process_frame
	print("LOCAL COMFY STUDY: matched-position screenshots; candidate only in isolated fixture, replaced=",replaced)
	quit()
