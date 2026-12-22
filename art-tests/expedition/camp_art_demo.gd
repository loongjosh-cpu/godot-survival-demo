extends Node2D
## Standalone Survivor Camp art & spatial prototype.
## Does not modify or write saves, items, trade rules (Q19), or school/hospital data.

const HospitalRoads = preload("res://expedition/hospital_roads.gd")
const UiIcon = preload("res://expedition/ui_icon.gd")

const WORLD_SIZE := Vector2i(1440, 1008)
const CELL := 24
const MODES := {
	"walk": {"speed": 90.0, "label": "常速"},
	"sneak": {"speed": 50.0, "label": "潜行"},
	"run": {"speed": 135.0, "label": "奔跑"},
}

var player := CharacterBody2D.new()
var player_sprite := Sprite2D.new()
var camera := Camera2D.new()
var idle_frames: Dictionary = {}
var walk_frames: Dictionary = {}
var npc_frames: Array[Texture2D] = []
var fire_frames: Array[Texture2D] = []

var npc_sprite := Sprite2D.new()
var fire_sprite := Sprite2D.new()
var glow_layer := Node2D.new()
var prompt_label := Label.new()

var navigation := AStarGrid2D.new()
var collision_rects: Array[Rect2] = []
var minimap_fence_rects: Array[Rect2] = []
var minimap_road_rects: Array[Rect2] = []
var fade_props: Array[Dictionary] = []

var hud_layer := CanvasLayer.new()
var hud_root := Control.new()
var minimap_disc := Control.new()
var minimap_canvas := Control.new()
var location_label := Label.new()
var dialog_panel := Panel.new()

var facing := Vector2.DOWN
var mode := "walk"
var anim_time := 0.0
var is_moving := false
var dialog_open := false
var overview_mode := false

const NPC_POS := Vector2(372, 476)
const COUNTER_POS := Vector2(372, 496)
const FIRE_POS := Vector2(720, 576)
const EXTRACT_POS := Vector2(720, 936)


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if get_window() != null:
		get_window().title = "幸存者营地 · 美术与空间搭建样板（独立预览，不写存档）"

	_build_background_and_terrain()
	_build_perimeter_and_forest()
	_build_camp_zones()
	_build_glow_overlays()
	_build_player()
	_build_navigation()
	_build_hud()
	_update_player_sprite()


func _build_background_and_terrain() -> void:
	var void_bg := Polygon2D.new()
	void_bg.polygon = PackedVector2Array([
		Vector2(-240, -240),
		Vector2(WORLD_SIZE.x + 240, -240),
		Vector2(WORLD_SIZE.x + 240, WORLD_SIZE.y + 240),
		Vector2(-240, WORLD_SIZE.y + 240),
	])
	void_bg.color = Color("141f19")
	void_bg.z_index = -50
	add_child(void_bg)

	var tiles := TileSet.new()
	tiles.tile_size = Vector2i(48, 48)
	var atlas := TileSetAtlasSource.new()
	atlas.texture = load("res://expedition/art/hospital/v1/terrain-atlas.png")
	atlas.texture_region_size = Vector2i(48, 48)
	for y in range(8):
		for x in range(16):
			atlas.create_tile(Vector2i(x, y))
	tiles.add_source(atlas, 0)

	var ground := TileMapLayer.new()
	ground.name = "CampGround"
	ground.tile_set = tiles
	ground.scale = Vector2.ONE * 0.5
	ground.z_index = -30
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ground.collision_enabled = false
	ground.navigation_enabled = false
	add_child(ground)

	var cells: Dictionary = {}
	var cols := WORLD_SIZE.x / CELL
	var rows := WORLD_SIZE.y / CELL
	for y in range(rows):
		for x in range(cols):
			var c := Vector2i(x, y)
			ground.set_cell(c, 0, Vector2i(posmod(x, 4) + posmod(y, 4) * 4, 0))
			cells[c] = 0

	# 1 = Asphalt approach & connecting lanes; 2 = Staggered concrete pads (seamless Dual-Grid union)
	var road_boxes := [
		Rect2i(27, 29, 6, 13), # South approach road & extraction lane (x: 648..792, y: 696..1008)
		Rect2i(20, 20, 4, 3),  # West lane to medical stall (x: 480..576, y: 480..552)
		Rect2i(36, 20, 4, 3),  # East lane to salvage canopy (x: 864..960, y: 480..552)
		Rect2i(28, 16, 4, 3),  # North lane to utility pad (x: 672..768, y: 384..456)
	]
	var paving_boxes := [
		Rect2i(24, 19, 12, 10), # Central campfire plaza (x: 576..864, y: 456..696)
		Rect2i(10, 18, 10, 6),  # West medical stall pad (x: 240..480, y: 432..576)
		Rect2i(40, 18, 10, 6),  # East salvage canopy pad (x: 960..1200, y: 432..576)
		Rect2i(23, 11, 14, 5),  # North water & cookery pad (x: 552..888, y: 264..384)
	]

	for b in road_boxes:
		minimap_road_rects.append(Rect2(b.position * CELL, b.size * CELL))
		for y in range(b.position.y, b.end.y):
			for x in range(b.position.x, b.end.x):
				cells[Vector2i(x, y)] = 1

	for b in paving_boxes:
		minimap_road_rects.append(Rect2(b.position * CELL, b.size * CELL))
		for y in range(b.position.y, b.end.y):
			for x in range(b.position.x, b.end.x):
				cells[Vector2i(x, y)] = 2

	var road_display = HospitalRoads.new()
	road_display.name = "CampRoadDisplay"
	road_display.cells = cells
	ground.add_child(road_display)


func _add_collider(rect: Rect2, on_minimap := false) -> void:
	collision_rects.append(rect)
	if on_minimap:
		minimap_fence_rects.append(rect)
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = rect.get_center()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	body.add_child(shape)
	add_child(body)


func _opaque_rect(img: Image) -> Rect2i:
	var w := img.get_width()
	var h := img.get_height()
	var min_x := w
	var min_y := h
	var max_x := -1
	var max_y := -1
	for y in range(h):
		for x in range(w):
			if img.get_pixel(x, y).a >= 0.45:
				if x < min_x: min_x = x
				if y < min_y: min_y = y
				if x > max_x: max_x = x
				if y > max_y: max_y = y
	if max_x < min_x:
		return img.get_used_rect()
	return Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)


func _place_prop(tex_path: String, foot_center: Vector2, max_size: Vector2, collide_rect := Rect2(), can_fade := false, shadow_w := 0.0) -> Sprite2D:
	var tex: Texture2D = load(tex_path)
	var used := Rect2(_opaque_rect(tex.get_image()))
	var scale_val := minf(max_size.x / used.size.x, max_size.y / used.size.y)
	var sp := Sprite2D.new()
	sp.texture = tex
	sp.region_enabled = true
	sp.region_rect = used
	sp.centered = false
	sp.scale = Vector2.ONE * scale_val
	sp.offset = Vector2(-used.size.x * 0.5, -used.size.y)
	sp.position = foot_center
	sp.z_index = int(foot_center.y)
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var disp_size := used.size * scale_val
	var sw := shadow_w if shadow_w > 0.0 else disp_size.x * 0.84
	sp.draw.connect(func():
		var half := floorf(sw * 0.5 / scale_val)
		var h_px := maxf(2.0 / scale_val, 2.0)
		sp.draw_colored_polygon(
			PackedVector2Array([
				Vector2(-half, -1.0 / scale_val),
				Vector2(half - 1.0 / scale_val, -1.0 / scale_val),
				Vector2(half + 2.0 / scale_val, h_px * 0.6),
				Vector2(half - 1.0 / scale_val, h_px),
				Vector2(-half + 2.0 / scale_val, h_px * 0.85),
			]),
			Color(0.06, 0.08, 0.06, 0.22)
		)
	)
	add_child(sp)
	if collide_rect.size.x > 0 and collide_rect.size.y > 0:
		_add_collider(collide_rect)
	if can_fade:
		var bounds := Rect2(foot_center.x - disp_size.x * 0.5, foot_center.y - disp_size.y, disp_size.x, disp_size.y)
		fade_props.append({"node": sp, "bounds": bounds, "z": sp.z_index})
	return sp


func _build_perimeter_and_forest() -> void:
	# Outer world bounds
	_add_collider(Rect2(-24, -24, WORLD_SIZE.x + 48, 24))
	_add_collider(Rect2(-24, WORLD_SIZE.y, WORLD_SIZE.x + 48, 24))
	_add_collider(Rect2(-24, 0, 24, WORLD_SIZE.y))
	_add_collider(Rect2(WORLD_SIZE.x, 0, 24, WORLD_SIZE.y))

	# Continuous compound perimeter (Left=192, Right=1248, Top=216, Bottom=816; South Gate=636..804)
	_add_collider(Rect2(192, 204, 1056, 16), true)  # North fence wall
	_add_collider(Rect2(192, 808, 444, 16), true)   # South-West fence wall
	_add_collider(Rect2(804, 808, 444, 16), true)   # South-East fence wall
	_add_collider(Rect2(180, 204, 16, 620), true)   # West perimeter line
	_add_collider(Rect2(1244, 204, 16, 620), true)  # East perimeter line

	# North wooden fence sections (x: 224..1220)
	for fx in range(226, 1222, 66):
		_place_prop("res://expedition/art/home/wood-fence-v1.png", Vector2(fx, 218), Vector2(70, 34))

	# South wooden fence sections flanking the 168px-wide gate (636..804)
	for fx in range(226, 600, 66):
		_place_prop("res://expedition/art/home/wood-fence-v1.png", Vector2(fx, 818), Vector2(70, 34))
	for fx in range(844, 1222, 66):
		_place_prop("res://expedition/art/home/wood-fence-v1.png", Vector2(fx, 818), Vector2(70, 34))

	# Continuous overlapping sandbag defensive berms along West (x=188) and East (x=1252) perimeters
	for fy in range(224, 822, 18):
		_place_prop("res://expedition/art/home/sandbag-runtime-v1.png", Vector2(188, fy), Vector2(28, 26))
		_place_prop("res://expedition/art/home/sandbag-runtime-v1.png", Vector2(1252, fy), Vector2(28, 26))

	# South Gate fortified sandbag flanks & gatepost barricades
	for pos in [Vector2(616, 822), Vector2(592, 822), Vector2(824, 822), Vector2(848, 822)]:
		_place_prop("res://expedition/art/home/sandbag-runtime-v1.png", pos, Vector2(28, 26), Rect2(pos.x - 13, pos.y - 16, 26, 16))
	_place_prop("res://expedition/art/home/barbed-wire-runtime-v1.png", Vector2(564, 824), Vector2(28, 20))
	_place_prop("res://expedition/art/home/barbed-wire-runtime-v1.png", Vector2(876, 824), Vector2(28, 20))

	# Parked survivor sedan & supply crates along South Highway shoulder
	_place_prop(
		"res://expedition/art/home/gas_car-garage-v1.png",
		Vector2(548, 898),
		Vector2(92, 54),
		Rect2(504, 868, 88, 30)
	)
	_place_prop(
		"res://expedition/art/school/supply-crates-v1.png",
		Vector2(858, 876),
		Vector2(42, 32),
		Rect2(838, 858, 40, 18)
	)

	# Outer woodland trees (repaired camp-tree.png)
	var tree_spots := [
		Vector2(84, 168), Vector2(186, 156), Vector2(324, 162), Vector2(486, 152),
		Vector2(648, 160), Vector2(816, 154), Vector2(972, 164), Vector2(1128, 156),
		Vector2(1278, 166), Vector2(1368, 210),
		Vector2(88, 324), Vector2(112, 486), Vector2(82, 648), Vector2(108, 816), Vector2(144, 948),
		Vector2(1344, 360), Vector2(1326, 528), Vector2(1356, 702), Vector2(1320, 864), Vector2(1236, 954),
		Vector2(336, 948), Vector2(1044, 942),
	]
	for tp in tree_spots:
		var tree_tex: Texture2D = load("res://expedition/art/camp/camp-tree.png")
		_place_prop(
			"res://expedition/art/camp/camp-tree.png",
			tp,
			tree_tex.get_size() * 0.5,
			Rect2(tp.x - 14, tp.y - 16, 28, 16),
			true,
			40.0
		)


func _build_camp_zones() -> void:
	# === 1. Central Campfire Plaza (100% unified dark-outlined wasteland pixel props) ===
	for i in range(3):
		fire_frames.append(load("res://expedition/art/camp/campfire-%d.png" % i))
	var fire_used := Rect2(_opaque_rect(fire_frames[0].get_image()))
	fire_sprite.texture = fire_frames[0]
	fire_sprite.centered = false
	fire_sprite.offset = Vector2(-fire_frames[0].get_width() * 0.5, -fire_used.end.y)
	fire_sprite.position = FIRE_POS
	fire_sprite.z_index = int(FIRE_POS.y)
	add_child(fire_sprite)
	_add_collider(Rect2(FIRE_POS.x - 28, FIRE_POS.y - 24, 56, 24))

	# Weathered camp sofa north of fire & supply crates around plaza (replacing un-outlined clinical hospital chairs!)
	_place_prop(
		"res://expedition/art/home/sofa-runtime-v1.png",
		Vector2(720, 492),
		Vector2(66, 42),
		Rect2(688, 470, 64, 22)
	)
	_place_prop(
		"res://expedition/art/school/supply-crates-v1.png",
		Vector2(604, 594),
		Vector2(42, 32),
		Rect2(584, 576, 40, 18)
	)
	_place_prop(
		"res://expedition/art/school/supply-crates-v1.png",
		Vector2(834, 626),
		Vector2(42, 32),
		Rect2(814, 608, 40, 18)
	)

	# === 2. West Zone: First NPC (Old Chen · Medical Trader) Tent + Half-Body Stall ===
	var tent_tex: Texture2D = load("res://expedition/art/camp/medical-tent.png")
	_place_prop(
		"res://expedition/art/camp/medical-tent.png",
		Vector2(372, 434),
		tent_tex.get_size(),
		Rect2(296, 376, 152, 56),
		true,
		152.0
	)

	# NPC Old Chen behind the counter (y=476, counter y=496 -> natural lower-body occlusion!)
	for i in range(4):
		npc_frames.append(load("res://expedition/art/camp/npc-medic-idle-%d.png" % i))
	npc_sprite.texture = npc_frames[0]
	npc_sprite.centered = false
	npc_sprite.offset = Vector2(-48, -80)
	npc_sprite.position = NPC_POS
	npc_sprite.z_index = int(NPC_POS.y)
	npc_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(npc_sprite)

	# Counter table directly in front of Old Chen
	var counter_tex: Texture2D = load("res://expedition/art/camp/medical-counter.png")
	_place_prop(
		"res://expedition/art/camp/medical-counter.png",
		COUNTER_POS,
		counter_tex.get_size(),
		Rect2(COUNTER_POS.x - 48, COUNTER_POS.y - 24, 96, 24),
		false,
		92.0
	)

	# Cohesive dark-outlined medical table, medicinal herb planter & alcohol distiller around Old Chen's tent
	_place_prop(
		"res://expedition/art/home/medical_table-runtime-v1.png",
		Vector2(272, 514),
		Vector2(48, 50),
		Rect2(248, 490, 48, 24)
	)
	_place_prop(
		"res://expedition/art/home/distiller-runtime-v1.png",
		Vector2(268, 452),
		Vector2(46, 52),
		Rect2(245, 428, 46, 24)
	)
	_place_prop(
		"res://expedition/art/home/planter-runtime-v1.png",
		Vector2(476, 446),
		Vector2(44, 34),
		Rect2(454, 428, 44, 18)
	)

	# === 3. East Zone: Corrugated Metal Salvage Canopy & Caravan Wagon ===
	var canopy_tex: Texture2D = load("res://expedition/art/camp/salvage-canopy.png")
	_place_prop(
		"res://expedition/art/camp/salvage-canopy.png",
		Vector2(1068, 504),
		canopy_tex.get_size(),
		Rect2(),
		true,
		146.0
	)
	_add_collider(Rect2(992, 486, 16, 18))
	_add_collider(Rect2(1128, 486, 16, 18))

	_place_prop(
		"res://expedition/art/home/merchant-stall-runtime-v1.png",
		Vector2(1064, 482),
		Vector2(68, 52),
		Rect2(1030, 458, 68, 24)
	)
	_place_prop(
		"res://expedition/art/home/generator-runtime-v1.png",
		Vector2(1178, 464),
		Vector2(48, 44),
		Rect2(1154, 442, 48, 22)
	)
	_place_prop(
		"res://expedition/art/home/battery-runtime-v1.png",
		Vector2(1178, 520),
		Vector2(44, 34),
		Rect2(1156, 502, 44, 18)
	)
	_place_prop(
		"res://expedition/art/hospital/v1/supply.png",
		Vector2(972, 416),
		Vector2(48, 38),
		Rect2(948, 394, 48, 22)
	)
	_place_prop(
		"res://expedition/art/home/advanced_cabinet-runtime-v1.png",
		Vector2(1024, 416),
		Vector2(44, 48),
		Rect2(1002, 392, 44, 24)
	)

	# === 4. North Zone: Water, Cookstove, Drying Rack & Solar ===
	_place_prop(
		"res://expedition/art/home/water_tank-runtime-v1.png",
		Vector2(578, 322),
		Vector2(46, 52),
		Rect2(555, 296, 46, 26)
	)
	_place_prop(
		"res://expedition/art/home/well-runtime-v1.png",
		Vector2(638, 328),
		Vector2(48, 54),
		Rect2(614, 302, 48, 26)
	)
	_place_prop(
		"res://expedition/art/home/drying_rack-runtime-v1.png",
		Vector2(724, 320),
		Vector2(52, 46),
		Rect2(698, 298, 52, 22)
	)
	_place_prop(
		"res://expedition/art/home/kitchen-runtime-v1.png",
		Vector2(806, 324),
		Vector2(64, 46),
		Rect2(774, 302, 64, 22)
	)
	_place_prop(
		"res://expedition/art/home/solar-runtime-v2.png",
		Vector2(872, 324),
		Vector2(52, 34),
		Rect2(846, 306, 52, 18)
	)

	# World floating interaction prompt above Old Chen's stall
	prompt_label.text = "[E] 交谈 · 营地药商 老陈"
	prompt_label.position = Vector2(COUNTER_POS.x - 54, COUNTER_POS.y - 74)
	prompt_label.z_index = 2000
	prompt_label.add_theme_font_size_override("font_size", 9)
	prompt_label.add_theme_color_override("font_color", Color("f4e8be"))
	prompt_label.add_theme_color_override("font_outline_color", Color("141d18"))
	prompt_label.add_theme_constant_override("outline_size", 3)
	prompt_label.visible = false
	add_child(prompt_label)


func _build_glow_overlays() -> void:
	glow_layer.z_index = 3
	glow_layer.draw.connect(func():
		var pulse := 1.0 + 0.06 * sin(anim_time * 5.0)
		for r_alpha in [[76.0 * pulse, 0.045], [46.0 * pulse, 0.075], [24.0 * pulse, 0.11]]:
			glow_layer.draw_circle(FIRE_POS + Vector2(0, -8), r_alpha[0], Color(0.95, 0.56, 0.20, r_alpha[1]))
		var l1 := COUNTER_POS + Vector2(34, -22)
		glow_layer.draw_circle(l1, 32.0, Color(0.95, 0.68, 0.28, 0.06))
		glow_layer.draw_circle(l1, 16.0, Color(0.98, 0.76, 0.36, 0.10))
		var l2 := Vector2(1136, 468)
		glow_layer.draw_circle(l2, 34.0, Color(0.95, 0.68, 0.28, 0.06))
		glow_layer.draw_circle(l2, 16.0, Color(0.98, 0.76, 0.36, 0.09))
		glow_layer.draw_arc(EXTRACT_POS, 24.0, 0.0, TAU, 36, Color(0.76, 0.85, 0.64, 0.38), 1.0)
		glow_layer.draw_circle(EXTRACT_POS, 22.0, Color(0.52, 0.68, 0.48, 0.10))
	)
	add_child(glow_layer)


func _build_player() -> void:
	for dir in ["front", "back", "left", "right"]:
		var idles: Array[Texture2D] = []
		for i in range(1, 5):
			idles.append(load("res://pixelsprite/survivor-idle/%s/frame_%02d.png" % [dir, i]))
		idle_frames[dir] = idles

		var walks: Array[Texture2D] = []
		for i in range(1, 10):
			walks.append(load("res://pixelsprite/walk-%s-raw/frame_%02d.png" % [dir, i]))
		walk_frames[dir] = walks

	player.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	player.collision_layer = 2
	player.collision_mask = 1
	var cshape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 7.0
	cshape.shape = circle
	player.add_child(cshape)

	player_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	player.add_child(player_sprite)
	player.position = Vector2(720, 720)
	add_child(player)

	camera.position_smoothing_enabled = false
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = WORLD_SIZE.x
	camera.limit_bottom = WORLD_SIZE.y
	player.add_child(camera)


func _build_navigation() -> void:
	navigation = AStarGrid2D.new()
	navigation.region = Rect2i(Vector2i.ZERO, WORLD_SIZE / CELL)
	navigation.cell_size = Vector2(CELL, CELL)
	navigation.offset = Vector2(12, 12)
	navigation.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	navigation.update()
	for x in range(navigation.region.size.x):
		for y in range(navigation.region.size.y):
			var pt := Vector2(x * CELL + 12, y * CELL + 12)
			for r in collision_rects:
				if r.grow(7.0).has_point(pt):
					navigation.set_point_solid(Vector2i(x, y))
					break


func _build_hud() -> void:
	add_child(hud_layer)
	hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(hud_root)

	# Crisp 7px status bars matching real game status_hud.gd (no ProgressBar theme height inflation)
	var specs := [
		["heart", "生命", "bd6555", "100/100", 1.0],
		["energy", "精力", "89b57a", "88/100", 0.88],
		["food", "饱腹", "c69562", "92/100", 0.92],
		["water", "饮水", "739eaf", "86/100", 0.86],
		["mind", "精神", "b19ac5", "100/100", 1.0],
	]
	for i in range(specs.size()):
		var spec: Array = specs[i]
		var pt := Vector2(8 if i < 3 else 108, 6 + (i % 3) * 14)
		var icon := UiIcon.new()
		icon.kind = spec[0]
		icon.position = pt
		hud_root.add_child(icon)

		var cap := Label.new()
		cap.text = spec[1]
		cap.position = pt + Vector2(14, -2)
		cap.add_theme_font_size_override("font_size", 9)
		cap.add_theme_color_override("font_color", Color("eee7d2"))
		cap.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.65))
		cap.add_theme_constant_override("shadow_offset_x", 1)
		cap.add_theme_constant_override("shadow_offset_y", 1)
		hud_root.add_child(cap)

		var fill := ColorRect.new()
		fill.color = Color(spec[2])
		fill.position = pt + Vector2(36, 2)
		fill.size = Vector2(roundf(52.0 * float(spec[4])), 7)
		hud_root.add_child(fill)

		var num := Label.new()
		num.text = spec[3]
		num.position = pt + Vector2(36, -2)
		num.size = Vector2(52, 12)
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		num.add_theme_font_size_override("font_size", 8)
		num.add_theme_color_override("font_color", Color.WHITE)
		num.add_theme_color_override("font_outline_color", Color("172520"))
		num.add_theme_constant_override("outline_size", 2)
		hud_root.add_child(num)

	# Bottom-left weapon icons
	for slot in range(2):
		var slot_box := Panel.new()
		slot_box.position = Vector2(8 + slot * 36, 234)
		slot_box.size = Vector2(32, 28)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.09, 0.13, 0.11, 0.72)
		sb.border_color = Color("6e7462") if slot == 0 else Color("3b443d")
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(3)
		slot_box.add_theme_stylebox_override("panel", sb)
		hud_root.add_child(slot_box)

		var w_icon := TextureRect.new()
		w_icon.texture = load("res://expedition/art/icons/knife.png" if slot == 0 else "res://expedition/art/icons/club.png")
		w_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		w_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		w_icon.position = Vector2(6, 4)
		w_icon.size = Vector2(20, 20)
		slot_box.add_child(w_icon)

	# Top-right clock, circular local minimap (radius 22, world 240, no guidance arrows), and zone label
	var clock := Label.new()
	clock.text = "第7天 17:20\n据点安全区 · 可休整"
	clock.position = Vector2(316, 3)
	clock.size = Vector2(156, 26)
	clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	clock.add_theme_font_size_override("font_size", 9)
	clock.add_theme_color_override("font_color", Color("eee7d2"))
	clock.add_theme_color_override("font_outline_color", Color("141d18"))
	clock.add_theme_constant_override("outline_size", 2)
	hud_root.add_child(clock)

	minimap_disc.position = Vector2(428, 32)
	minimap_disc.size = Vector2(44, 44)
	minimap_disc.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	minimap_disc.draw.connect(func(): minimap_disc.draw_circle(Vector2(22, 22), 22.0, Color.WHITE))
	hud_root.add_child(minimap_disc)

	minimap_canvas.size = Vector2(44, 44)
	minimap_canvas.draw.connect(_draw_minimap)
	minimap_disc.add_child(minimap_canvas)

	location_label.position = Vector2(284, 80)
	location_label.size = Vector2(188, 52)
	location_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	location_label.add_theme_font_size_override("font_size", 9)
	location_label.add_theme_color_override("font_color", Color("eee7d2"))
	location_label.add_theme_color_override("font_outline_color", Color("141d18"))
	location_label.add_theme_constant_override("outline_size", 2)
	hud_root.add_child(location_label)

	# Fixed-width centered Dialogue & Portrait Preview Panel (fits cleanly inside 480x270 without clipping weapon row)
	dialog_panel.position = Vector2(84, 160)
	dialog_panel.size = Vector2(380, 98)
	var d_style := StyleBoxFlat.new()
	d_style.bg_color = Color(0.09, 0.14, 0.12, 0.95)
	d_style.border_color = Color("a49978")
	d_style.set_border_width_all(1)
	d_style.set_corner_radius_all(3)
	dialog_panel.add_theme_stylebox_override("panel", d_style)
	dialog_panel.visible = false
	hud_root.add_child(dialog_panel)

	var portrait_rect := TextureRect.new()
	portrait_rect.texture = load("res://expedition/art/camp/npc-medic-portrait.png")
	portrait_rect.position = Vector2(12, 13)
	portrait_rect.size = Vector2(72, 72)
	portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	dialog_panel.add_child(portrait_rect)

	var npc_title := Label.new()
	npc_title.text = "老陈 · 营地驻点药商"
	npc_title.position = Vector2(96, 11)
	npc_title.size = Vector2(272, 16)
	npc_title.add_theme_font_size_override("font_size", 11)
	npc_title.add_theme_color_override("font_color", Color("f2e4b8"))
	dialog_panel.add_child(npc_title)

	var npc_line := Label.new()
	npc_line.text = "“医院东路刚有人撤下来……你手上要是有多余的干净绷带、\n烈酒或者搜到的旧表，我这儿还能匀出几盒抗生素和夹板。”"
	npc_line.position = Vector2(96, 29)
	npc_line.size = Vector2(270, 42)
	npc_line.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	npc_line.add_theme_font_size_override("font_size", 9)
	npc_line.add_theme_color_override("font_color", Color("dfe4d8"))
	dialog_panel.add_child(npc_line)

	var npc_hint := Label.new()
	npc_hint.text = "【美术样板】半身摊位 + 72×72 像素头像（交易/剧情待 Q19 确认） · [E] 关闭"
	npc_hint.position = Vector2(96, 73)
	npc_hint.size = Vector2(272, 14)
	npc_hint.add_theme_font_size_override("font_size", 8)
	npc_hint.add_theme_color_override("font_color", Color("9aa899"))
	dialog_panel.add_child(npc_hint)


func _draw_minimap() -> void:
	var r := 22.0
	var wr := 240.0
	var center := Vector2(r, r)
	minimap_canvas.draw_circle(center, r, Color("172520"))
	var origin := player.position
	for road in minimap_road_rects:
		if origin.distance_to(origin.clamp(road.position, road.end)) <= wr:
			var p := center + (road.position - origin) * (r / wr)
			var sz := (road.size * (r / wr)).max(Vector2.ONE)
			minimap_canvas.draw_rect(Rect2(p, sz), Color("566555"))
	for wall in minimap_fence_rects:
		if origin.distance_to(origin.clamp(wall.position, wall.end)) <= wr:
			var p := center + (wall.position - origin) * (r / wr)
			var sz := (wall.size * (r / wr)).max(Vector2.ONE)
			minimap_canvas.draw_rect(Rect2(p, sz), Color("c1baa2"))
	minimap_canvas.draw_circle(center, 2.3, Color("101b17"))
	minimap_canvas.draw_circle(center, 1.35, Color("f3e5ae"))


func current_zone_name() -> String:
	var p := player.position
	if p.y >= 816:
		return "南口撤离公路"
	if Rect2(228, 340, 276, 252).has_point(p):
		return "老陈医药摊"
	if Rect2(936, 360, 276, 252).has_point(p):
		return "铁皮驻车棚"
	if Rect2(540, 240, 348, 168).has_point(p):
		return "北侧净水生活带"
	return "篝火集会坪"


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_E:
			if dialog_open:
				dialog_open = false
				dialog_panel.visible = false
			elif player.position.distance_to(COUNTER_POS + Vector2(0, 10)) <= 76.0:
				dialog_open = true
				dialog_panel.visible = true
		elif event.physical_keycode == KEY_ESCAPE and dialog_open:
			dialog_open = false
			dialog_panel.visible = false
		elif event.physical_keycode == KEY_H:
			hud_root.visible = !hud_root.visible
		elif event.physical_keycode == KEY_TAB:
			overview_mode = !overview_mode
			camera.zoom = Vector2.ONE * (0.33 if overview_mode else 1.0)


func _physics_process(delta: float) -> void:
	anim_time += delta
	npc_sprite.texture = npc_frames[int(anim_time * 3.0) % npc_frames.size()]
	fire_sprite.texture = fire_frames[int(anim_time * 5.5) % fire_frames.size()]
	glow_layer.queue_redraw()

	if Input.is_physical_key_pressed(KEY_SHIFT):
		mode = "sneak"
	elif Input.is_physical_key_pressed(KEY_CTRL):
		mode = "run"
	else:
		mode = "walk"

	var dir := Vector2.ZERO
	if not dialog_open:
		dir = Vector2(
			float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))
			- float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
			float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))
			- float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))
		)
	is_moving = dir.length_squared() > 0.01
	if is_moving:
		dir = dir.normalized()
		if absf(dir.x) > absf(dir.y):
			facing = Vector2.RIGHT if dir.x > 0 else Vector2.LEFT
		else:
			facing = Vector2.DOWN if dir.y > 0 else Vector2.UP
		player.velocity = dir * float(MODES[mode].speed)
		player.move_and_slide()
	else:
		player.velocity = Vector2.ZERO

	_update_player_sprite()
	_update_fades(delta)

	var near_medic := player.position.distance_to(COUNTER_POS + Vector2(0, 10)) <= 76.0
	prompt_label.visible = near_medic and not dialog_open
	location_label.text = "幸存者营地 · %s\n光照：篝火暖光\n温度：16.4°C · 傍晚微风" % current_zone_name()
	minimap_canvas.queue_redraw()


func _update_fades(delta: float) -> void:
	var p_rect := Rect2(player.position + Vector2(-10, -44), Vector2(20, 46))
	for item in fade_props:
		var node: Sprite2D = item.node
		var b: Rect2 = item.bounds
		var fades := int(item.z) > int(player.position.y) and b.intersects(p_rect)
		node.modulate.a = move_toward(node.modulate.a, 0.28 if fades else 1.0, delta * 6.0)


func _update_player_sprite() -> void:
	camera.position = player.global_position.round() - player.global_position
	var d_key := "front"
	if facing == Vector2.UP:
		d_key = "back"
	elif facing == Vector2.LEFT:
		d_key = "left"
	elif facing == Vector2.RIGHT:
		d_key = "right"

	if is_moving:
		var frames: Array = walk_frames[d_key]
		player_sprite.texture = frames[int(anim_time * 8.0) % frames.size()]
		player_sprite.centered = true
		player_sprite.offset = Vector2.ZERO
		player_sprite.position = Vector2(0, -23)
		player_sprite.scale = Vector2.ONE * (48.0 / player_sprite.texture.get_height())
	else:
		var idles: Array = idle_frames[d_key]
		player_sprite.texture = idles[int(anim_time * 3.2) % idles.size()]
		player_sprite.centered = false
		player_sprite.offset = Vector2(-48, -80)
		player_sprite.position = Vector2.ZERO
		player_sprite.scale = Vector2.ONE
	player.z_index = int(player.position.y)
