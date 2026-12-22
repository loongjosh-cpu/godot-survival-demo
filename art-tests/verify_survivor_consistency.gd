extends SceneTree
func _initialize(): call_deferred("verify")
func verify():
	var scene=load("res://expedition/school.tscn").instantiate()
	root.add_child(scene); scene.set_physics_process(false)
	var count:=0
	for direction in ["front","back","left","right"]:
		for texture in scene.animations[direction]:
			assert(texture.get_size()==Vector2(96,88))
			assert(texture.get_image().get_used_rect().end.y==80)
			count+=1
	for face in [Vector2.DOWN,Vector2.UP,Vector2.LEFT,Vector2.RIGHT]:
		scene.facing=face; scene.locomotion_moving=true; scene._update_sprite()
		var anchor=scene.sprite.position
		assert(scene.sprite.scale==Vector2.ONE)
		scene.locomotion_moving=false; scene._update_sprite()
		assert(scene.sprite.position==anchor and scene.sprite.scale==Vector2.ONE)
	print("PASS: ",count," walk frames share idle grid and feet; four direction transitions retain scale and anchor")
	var page=Image.create(384,176,false,Image.FORMAT_RGBA8); page.fill(Color("202b32"))
	for i in range(4):
		var direction=["front","back","left","right"][i]
		var idle_image: Image=scene.idle_animations[direction][0].get_image(); idle_image.convert(Image.FORMAT_RGBA8)
		page.blend_rect(idle_image,Rect2i(0,0,96,88),Vector2i(i*96,0))
		page.blend_rect(scene.animations[direction][0].get_image(),Rect2i(0,0,96,88),Vector2i(i*96,88))
	page.resize(768,352,Image.INTERPOLATE_NEAREST)
	page.save_png("res://evidence/survivor-idle-walk-consistency.png")
	scene.free(); quit()
