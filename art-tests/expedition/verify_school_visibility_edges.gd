extends SceneTree
const Sight=preload("res://expedition/school_visibility.gd")
var failures:=0
var checks:=0
var arena
func _initialize():call_deferred("verify")
func check(ok: bool,title: String):
	checks+=1
	if ok:print("PASS: "+title)
	else:failures+=1;printerr("FAIL: "+title)
func verify():
	arena=load("res://expedition/school_demo.tscn").instantiate();root.add_child(arena)
	arena.set_physics_process(false);arena.raids.enabled=false;arena.deploy();arena.field_pursuit.set_physics_process(false)
	for enemy in arena.zombies:enemy.set_physics_process(false)
	var art=arena.ground_art
	var source: String=JSON.stringify(arena.Layout.DATA.data)
	var stock: Array=arena.containers.duplicate(true)
	for point in [Vector2(1260,1872),Vector2(1416,1872),Vector2(1260,2376),Vector2(1104,2124)]:
		arena.player.position=point;art.update_visibility()
		check(art.props[4].self_modulate.a==1,"shelter near edge remains drawn from "+str(point))
	arena.player.position=Vector2(1008,1872);art.update_visibility()
	check(art.props[4].self_modulate.a==1 and not arena.can_observe(Vector2(1260,2124)),"visible corner is not rejected by hidden center")
	arena.player.position=Vector2(600,1600);art.update_visibility()
	check(art.props[4].self_modulate.a==0,"fully distant shelter is culled")
	arena.player.position=Vector2(1260,1872);art.update_visibility()
	var observer: Vector2=art.visibility_material.get_shader_parameter("observer")
	arena.ui.menu_open=true;arena.ui.sync_pause();arena.player.position=Vector2(1600,1872)
	art._physics_process(1)
	check(paused and art.visibility_material.get_shader_parameter("observer")==observer,"pause freezes pixel-mask observer as well as coarse visibility")
	arena.ui.menu_open=false;arena.ui.sync_pause();art._physics_process(0)
	check(art.visibility_material.get_shader_parameter("observer")==arena.player.position,"closing menu resumes mask updates")
	# Exercise the actual GLES shader, not a CPU reimplementation of its result.
	var viewport:=SubViewport.new();viewport.size=Vector2i(512,512)
	viewport.transparent_bg=true;viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var panel:=ColorRect.new();panel.size=Vector2(512,512);panel.color=Color.CYAN
	var material:=ShaderMaterial.new();material.shader=art.visibility_material.shader;panel.material=material
	viewport.add_child(panel)
	var eye:=Vector2(128,256)
	var wall:=Rect2(256,32,12,448)
	var packed:=PackedVector4Array();packed.append(Vector4(256,32,268,480))
	while packed.size()<128:packed.append(Vector4.ZERO)
	material.set_shader_parameter("observer",eye);material.set_shader_parameter("blockers",packed)
	material.set_shader_parameter("blocker_count",1);material.set_shader_parameter("sight_radius",240.0)
	await process_frame;await RenderingServer.frame_post_draw
	var image: Image=viewport.get_texture().get_image()
	var samples:=0;var wrong:=0
	for y in range(16,512,24):
		for x in range(16,512,24):
			var point:=Vector2(x+.5,y+.5)
			if absf(point.distance_to(eye)-240)<2:continue
			var expected: bool=eye.distance_to(point)<=240 and not Sight.intersects(wall,eye,point)
			var actual: bool=image.get_pixel(x,y).a>.5
			samples+=1
			if actual!=expected:wrong+=1
	check(wrong==0,"GPU pixel/radius/wall oracle: "+str(samples)+" samples; mismatches="+str(wrong))
	check(image.get_pixel(200,256).a>.5 and image.get_pixel(300,256).a<.01,"horizontal axis ray respects wall without parallel-axis leak")
	material.set_shader_parameter("blocker_count",0)
	await process_frame;await RenderingServer.frame_post_draw
	image=viewport.get_texture().get_image()
	check(image.get_pixel(300,256).a>.5 and image.get_pixel(400,256).a<.01,"removing blocker reveals former wall shadow but retains radius")
	viewport.free()
	check(JSON.stringify(arena.Layout.DATA.data)==source and arena.containers==stock,"full source geometry/patrols and container inventories unchanged")
	check(arena.zombies.size()==71 and art.props.size()==5,"enemy population and five original outdoor bases unchanged")
	arena.free();await process_frame
	print("SCHOOL VISIBILITY EDGES: ",checks," checks; failed=",failures);quit(1 if failures else 0)
