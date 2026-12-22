extends SceneTree
const Grounding=preload("res://expedition/prop_grounding.gd")
const OUTPUT="D:/AI-Art/ComfyUI/output/desk-pair-v1/"
const BODY_PATH="res://expedition/art/school/container-desk-closed-v1.png"
var arena
var checks:=0
var failures:=0
func _initialize():call_deferred("verify")
func check(value: bool,label: String):
	if not value:
		failures+=1;printerr("FAIL: "+label)
	else:print("PASS: "+label)
	checks+=1
func image_texture(state: String) -> Texture2D:
	var image:=Image.load_from_file(OUTPUT+"container-desk-"+state+"-v1.png")
	assert(image!=null);return ImageTexture.create_from_image(image)
func shot(label: String):
	arena.ui.hide();arena._update_sprite();arena.room_visibility.tick()
	for enemy in arena.zombies:enemy.hide()
	arena.camera.reset_smoothing();arena.camera.force_update_scroll();arena.queue_redraw()
	await process_frame;await process_frame;await process_frame
	check(root.get_texture().get_image().save_png(OUTPUT+label+".png")==OK,"saved "+label)
func verify():
	arena=load("res://expedition/school_demo.tscn").instantiate();root.add_child(arena)
	arena.set_physics_process(false);arena.raids.enabled=false;arena.deploy()
	arena.field_pursuit.set_physics_process(false)
	for enemy in arena.zombies:enemy.set_physics_process(false);enemy.hide()
	var target: int=-1
	for index in range(arena.containers.size()):
		if str(arena.containers[index].type)=="desk_drawer":target=index;break
	check(target>=0,"existing school desk container found")
	var entry: Dictionary=arena.containers[target]
	var baseline: Array=[entry.position.duplicate(),entry.capacity.duplicate(),entry.loot.duplicate(true)]
	var container_count: int=arena.containers.size()
	arena.current_floor=int(entry.floor);arena.apply_floor()
	var point: Vector2=arena.container_position(target)
	arena.player.position=point+Vector2(-24,8)
	arena.ui.menu_open=false;arena.ui.sync_pause();arena.update_props()
	await shot("world-original-closed")
	var appearance=arena.container_appearance
	var closed:=image_texture("closed");var opened:=image_texture("open")
	check(closed.get_size()==opened.get_size(),"open and closed share one canvas")
	var closed_bounds:=Rect2(closed.get_image().get_used_rect())
	var open_bounds:=Rect2(opened.get_image().get_used_rect())
	check(closed_bounds==open_bounds,"opaque body bounds unchanged")
	# Override caches only in this separate process. Production code and assets stay unchanged.
	Grounding.regions[BODY_PATH]=closed_bounds.merge(open_bounds)
	Grounding.bases[BODY_PATH]=closed_bounds
	appearance.textures["container-desk-closed"]=closed
	appearance.textures["container-desk-open"]=opened
	arena.update_props()
	var sprite: Sprite2D=arena.container_sprites[target]
	check(sprite.texture==closed,"existing appearance code chooses candidate closed texture")
	var position_before:=sprite.position
	var scale_before:=sprite.scale
	var offset_before:=sprite.offset
	var region_before:=sprite.region_rect
	check((sprite.region_rect.size*sprite.scale).x<=40.01 and (sprite.region_rect.size*sprite.scale).y<=32.01,"candidate respects existing 40x32 body limit")
	var foot: Vector2=(Vector2(closed_bounds.get_center().x,closed_bounds.end.y)-sprite.region_rect.position+sprite.offset)*sprite.scale
	check(foot.is_zero_approx(),"opaque feet align to existing entity origin")
	await shot("world-candidate-closed")
	entry.unlocked=true;entry.progress=entry.duration
	arena.player.position=point+Vector2(-24,8)
	arena.begin_search(target);arena.update_props()
	check(paused and arena.accessible_store(),"real container session pauses and remains physically accessible")
	check(sprite.texture==opened,"real session selects candidate open texture")
	check(sprite.position==position_before and sprite.scale==scale_before and sprite.offset==offset_before and sprite.region_rect==region_before,"opening preserves transform and opaque foot anchor")
	await shot("world-candidate-open")
	var alpha_before: float=sprite.modulate.a
	arena.player.position=point+Vector2(0,-8)
	appearance._physics_process(0.15)
	check(is_equal_approx(sprite.modulate.a,alpha_before),"inventory pause freezes foreground fade")
	arena.ui.back();arena.update_props()
	check(not paused and sprite.texture==closed,"closing session resumes and restores candidate closed texture")
	for side in [Vector2(-32,8),Vector2(32,8),Vector2(0,28),Vector2(0,-8)]:
		arena.player.position=point+side
		appearance._physics_process(0.15)
		check(sprite.visible and arena.can_observe(point),"candidate remains observable at side "+str(side))
		await shot("world-side-"+str(int(side.x))+"-"+str(int(side.y)))
	check(sprite.modulate.a<=0.251,"desk fades while overlapping player behind it")
	var hidden_found:=false
	for room in arena.Layout.rooms(arena.current_floor):
		arena.player.position=room.rect.get_center();arena.room_visibility.tick()
		if not arena.can_observe(point):
			hidden_found=true
			check(not sprite.visible or is_zero_approx(sprite.self_modulate.a),"existing room vision hides candidate from unobservable room")
			await shot("world-hidden-room");break
	check(hidden_found,"visibility study found a real unobservable room")
	check([entry.position,entry.capacity,entry.loot]==baseline,"art study preserves position capacity and contents")
	check(arena.containers.size()==container_count and not arena.persistence_enabled,"study preserves container count and disabled saves")
	var summary:={"checks":checks,"failed":failures,"container_index":target,"floor":arena.current_floor,"point":[point.x,point.y],"production_assets_changed":false}
	var file:=FileAccess.open(OUTPUT+"engine-validation.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(summary,"  "));file.close()
	arena.free();await process_frame
	print("LOCAL COMFY DESK PAIR CHECKS: ",checks," failed=",failures);quit(1 if failures else 0)
