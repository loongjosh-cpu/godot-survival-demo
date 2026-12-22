extends SceneTree
const Grounding=preload("res://expedition/prop_grounding.gd")
const ORIGINAL="res://expedition/art/school/container-desk-closed-v1.png"
const PAIR="D:/AI-Art/ComfyUI/output/desk-pair-v1/"
const OUT="D:/AI-Art/ComfyUI/output/desk-density-study-v1/"
var arena
var target: int=-1
var checks:=0
var failures:=0
var results: Array=[]
var baseline: Array=[]
func _initialize():call_deferred("capture")
func check(ok: bool,label: String):
	checks+=1
	if ok:print("PASS: "+label)
	else:failures+=1;printerr("FAIL: "+label)
func get_texture(path: String) -> Texture2D:
	var image:=Image.load_from_file(path);assert(image!=null)
	return ImageTexture.create_from_image(image)
func install(closed: Texture2D,opened: Texture2D):
	var body:=Rect2(closed.get_image().get_used_rect())
	Grounding.regions[ORIGINAL]=body.merge(Rect2(opened.get_image().get_used_rect()))
	Grounding.bases[ORIGINAL]=body
	arena.container_appearance.textures["container-desk-closed"]=closed
	arena.container_appearance.textures["container-desk-open"]=opened
func present(multiplier: float):
	arena.update_props()
	var sprite: Sprite2D=arena.container_sprites[target]
	sprite.scale*=multiplier
	sprite.modulate.a=1.0
	arena.ui.hide();arena._update_sprite();arena.room_visibility.tick()
	for enemy in arena.zombies:enemy.hide()
	arena.camera.reset_smoothing();arena.camera.force_update_scroll();arena.queue_redraw()
func save_shot(name: String,multiplier: float,opened: bool):
	present(multiplier)
	await process_frame;await process_frame;await process_frame
	var sprite: Sprite2D=arena.container_sprites[target]
	var file:=OUT+name+".png"
	check(root.get_texture().get_image().save_png(file)==OK,"saved "+name)
	var body: Rect2=Grounding.base(ORIGINAL)
	var foot: Vector2=(Vector2(body.get_center().x,body.end.y)-sprite.region_rect.position+sprite.offset)*sprite.scale
	check(foot.is_zero_approx(),name+" keeps opaque foot origin")
	var graphic: Rect2=Rect2(sprite.position+sprite.offset*sprite.scale,sprite.region_rect.size*sprite.scale)
	var collider:=Rect2(arena.container_position(target)+Vector2(-12,-10),Vector2(24,10))
	check(arena.walls.has(collider),name+" retains real existing 24x10 collision")
	var overlaps: Array=[]
	for wall in arena.walls:
		if wall!=collider and graphic.intersects(wall):overlaps.append([wall.position.x,wall.position.y,wall.size.x,wall.size.y])
	var entry: Dictionary=arena.containers[target]
	check([entry.position,entry.capacity,entry.loot]==baseline,name+" preserves container geometry and contents")
	results.append({"name":name,"opened":opened,"multiplier":multiplier,"texture_pixels":[sprite.texture.get_width(),sprite.texture.get_height()],
		"body_world":[body.size.x*sprite.scale.x,body.size.y*sprite.scale.y],"graphic_world":[graphic.position.x,graphic.position.y,graphic.size.x,graphic.size.y],
		"position":[sprite.position.x,sprite.position.y],"foot_error":[foot.x,foot.y],"collider_world":[collider.position.x,collider.position.y,collider.size.x,collider.size.y],
		"other_collision_overlaps":overlaps,"camera":[arena.camera.global_position.x,arena.camera.global_position.y],"viewport_pixels":[root.get_texture().get_width(),root.get_texture().get_height()]})
func capture():
	arena=load("res://expedition/school_demo.tscn").instantiate();root.add_child(arena)
	arena.set_physics_process(false);arena.raids.enabled=false;arena.deploy();arena.field_pursuit.set_physics_process(false)
	for enemy in arena.zombies:enemy.set_physics_process(false)
	for index in range(arena.containers.size()):
		if str(arena.containers[index].type)=="desk_drawer":target=index;break
	check(target>=0,"found original school desk")
	var entry: Dictionary=arena.containers[target]
	baseline=[entry.position.duplicate(),entry.capacity.duplicate(),entry.loot.duplicate(true)]
	arena.current_floor=int(entry.floor);arena.apply_floor()
	arena.player.position=arena.container_position(target)+Vector2(-24,8)
	arena.ui.menu_open=false;arena.ui.sync_pause()
	# Settle the existing foreground fade before the first reference shot, so
	# capture order cannot change the background during density comparisons.
	arena.wall_art.set_physics_process(false)
	arena.wall_art._physics_process(1.0)
	await save_shot("original",1.0,false)
	var low_closed:=get_texture(PAIR+"container-desk-closed-v1.png")
	var low_open:=get_texture(PAIR+"container-desk-open-v1.png")
	var dense_closed:=get_texture(OUT+"dense-closed.png")
	var dense_open:=get_texture(OUT+"dense-open.png")
	for density in ["low","dense"]:
		install(low_closed if density=="low" else dense_closed,low_open if density=="low" else dense_open)
		for multiplier in [1.0,1.25,1.5]:
			await save_shot(density+"-"+str(multiplier),multiplier,false)
	# Confirm closed/open stability with retained detail at each proposed size.
	entry.unlocked=true;entry.progress=entry.duration
	arena.begin_search(target)
	check(paused and arena.accessible_store(),"retained-detail pair opens through real paused container session")
	for multiplier in [1.0,1.25,1.5]:
		await save_shot("dense-open-"+str(multiplier),multiplier,true)
		check(arena.container_sprites[target].texture==dense_open,"real session keeps open texture at "+str(multiplier))
	arena.ui.back()
	check(not arena.persistence_enabled,"comparison keeps saves disabled")
	var file:=FileAccess.open(OUT+"engine-validation.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"checks":checks,"failed":failures,"results":results,"production_assets_changed":false,"collision_changed":false},"  "));file.close()
	arena.free();await process_frame
	print("DESK DENSITY STUDY: ",checks," failed=",failures);quit(1 if failures else 0)
