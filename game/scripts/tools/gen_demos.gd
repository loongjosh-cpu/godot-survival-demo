extends SceneTree
## 一次性脚本：生成两个 demo 场景，生成后即可删除。
##
## 场景 A  纯正俯视  —— Kenney Topdown Shooter（CC0）
## 场景 B  3/4 斜俯视 —— curt 的角色素材（CC0）

const TD := "res://assets/demo_topdown/"
const Q3 := "res://assets/demo_3q/"

## 丧尸初始位置（两个 demo 通用，方便对比）—— 收在初始视野内
const ZOMBIE_POSITIONS: Array[Vector2] = [
	Vector2(140.0, -90.0),
	Vector2(-150.0, 85.0),
	Vector2(170.0, 95.0),
	Vector2(-120.0, -105.0),
	Vector2(70.0, 115.0),
	Vector2(-185.0, -50.0),
]

## 3/4 demo 的墙段位置（用来演示 y 排序遮挡）
const WALL_POSITIONS: Array[Vector2] = [
	Vector2(-80.0, -100.0), Vector2(-40.0, -100.0), Vector2(0.0, -100.0),
	Vector2(40.0, -100.0), Vector2(80.0, -100.0),
	Vector2(175.0, -30.0), Vector2(175.0, 10.0), Vector2(175.0, 50.0), Vector2(175.0, 90.0),
]


func _initialize() -> void:
	_gen_topdown()
	_gen_3q()
	quit(0)


func _hint(text: String) -> Label:
	var l := Label.new()
	l.name = "Hint"
	l.text = text
	l.position = Vector2(10.0, 6.0)
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	l.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.95))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.add_theme_constant_override("shadow_outline_size", 1)
	return l


func _add_zombies(root: Node2D, tex: Texture2D, use_region: bool) -> void:
	var i := 0
	for pos in ZOMBIE_POSITIONS:
		i += 1
		var z := Sprite2D.new()
		z.name = "Zombie%d" % i
		z.texture = tex
		z.position = pos
		if use_region:
			z.region_enabled = true
			z.region_rect = Rect2(0.0, 0.0, 40.0, 40.0)
		root.add_child(z)
		z.owner = root
		z.add_to_group("zombies", true)


func _gen_topdown() -> void:
	var root := Node2D.new()
	root.name = "DemoTopdown"

	var floor := Sprite2D.new()
	floor.name = "Floor"
	floor.texture = load(TD + "floor_big.png")
	floor.z_index = -100
	root.add_child(floor)
	floor.owner = root

	var player := Sprite2D.new()
	player.name = "Player"
	player.texture = load(TD + "player_gun.png")
	root.add_child(player)
	player.owner = root

	var cam := Camera2D.new()
	cam.name = "Camera2D"
	cam.zoom = Vector2(1.0, 1.0)
	player.add_child(cam)
	cam.owner = root

	_add_zombies(root, load(TD + "zombie_stand.png"), false)

	var ui := CanvasLayer.new()
	ui.name = "UI"
	root.add_child(ui)
	ui.owner = root
	var hint := _hint("演示 A｜纯正俯视（Kenney 素材）　WASD / 方向键移动")
	ui.add_child(hint)
	hint.owner = root

	root.set_script(load("res://scripts/demo_topdown.gd"))
	_save(root, "res://scenes/demo_topdown.tscn")


func _gen_3q() -> void:
	var root := Node2D.new()
	root.name = "Demo3Q"
	root.y_sort_enabled = true

	var floor := Sprite2D.new()
	floor.name = "Floor"
	floor.texture = load(Q3 + "floor_big.png")
	floor.z_index = -100
	root.add_child(floor)
	floor.owner = root

	var wi := 0
	for pos in WALL_POSITIONS:
		wi += 1
		var w := Sprite2D.new()
		w.name = "Wall%d" % wi
		w.texture = load(Q3 + "tiles/wall.png")
		w.position = pos
		root.add_child(w)
		w.owner = root

	var player := Sprite2D.new()
	player.name = "Player"
	player.texture = load(Q3 + "boy1.png")
	player.region_enabled = true
	player.region_rect = Rect2(0.0, 0.0, 40.0, 40.0)
	root.add_child(player)
	player.owner = root

	var cam := Camera2D.new()
	cam.name = "Camera2D"
	cam.zoom = Vector2(1.15, 1.15)
	player.add_child(cam)
	cam.owner = root

	_add_zombies(root, load(Q3 + "boy1_zombie.png"), true)

	var ui := CanvasLayer.new()
	ui.name = "UI"
	root.add_child(ui)
	ui.owner = root
	var hint := _hint("演示 B｜3/4 斜俯视（curt 素材）　WASD / 方向键移动　试试绕到墙后面")
	ui.add_child(hint)
	hint.owner = root

	root.set_script(load("res://scripts/demo_3q.gd"))
	_save(root, "res://scenes/demo_3q.tscn")


func _save(root: Node2D, path: String) -> void:
	var packed := PackedScene.new()
	if packed.pack(root) != OK:
		printerr("打包失败: ", path)
		return
	if ResourceSaver.save(packed, path) != OK:
		printerr("保存失败: ", path)
		return
	print("✓ ", path)
