extends Node2D

var arena
var swish := Sprite2D.new()
var poses: Dictionary = {}
var pose_spec: Dictionary = {}
var swishes: Array[Texture2D] = []
var impacts: Array[Texture2D] = []
var bursts: Array = []
var total_impacts := 0
var swish_frame := -1
var pose_frame := -1
var side_pose_active := false
var pose_direction := ""
var weapon_poses: Dictionary = {}
var weapon_pose_specs: Dictionary = {}
const FX_PROFILES = {
	"Knife":{"trail_scale":Vector2(0.36,0.24),"color":Color("cce7ec"),"impact_scale":0.7},
	"Club":{"trail_scale":Vector2(0.65,0.65),"color":Color.WHITE,"impact_scale":1.0},
	"Axe":{"trail_scale":Vector2(0.82,0.78),"color":Color("efd4ad"),"impact_scale":1.25}
}

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pose_spec = JSON.parse_string(FileAccess.get_file_as_string("res://pixelsprite/survivor-club-raw/selection.json"))
	for direction in ["front","back","left","right"]:
		var frames: Array[Texture2D] = []
		for i in range(1,10):
			frames.append(load("res://pixelsprite/survivor-club/%s/frame_%02d.png" % [direction,i]))
		poses[direction] = frames
	for weapon_id in ["knife","axe"]:
		var spec_path := "res://pixelsprite/survivor-%s/selection.json" % weapon_id
		if not FileAccess.file_exists(spec_path): continue
		var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(spec_path))
		var directions: Dictionary = {}
		for direction in ["front","back","left","right"]:
			var frames: Array[Texture2D] = []
			for i in range(1,10):
				var path := "res://pixelsprite/survivor-%s/%s/frame_%02d.png" % [weapon_id,direction,i]
				frames.append(load(path))
			directions[direction] = frames
		weapon_poses[weapon_id.capitalize()] = directions; weapon_pose_specs[weapon_id.capitalize()] = spec
	for i in range(4):
		swishes.append(load("res://expedition/art/combat/swish-%d.png" % i))
		impacts.append(load("res://expedition/art/combat/impact-%d.png" % i))
	add_child(swish); swish.visible = false
	arena.target_hit.connect(on_hit)

func on_hit(target, direction: Vector2, weapon: Dictionary) -> void:
	if not FX_PROFILES.has(weapon.name): return
	var profile: Dictionary = FX_PROFILES[weapon.name]
	var effect := Sprite2D.new()
	effect.texture = impacts[0]
	effect.position = target.position + Vector2(0, -19)
	effect.z_index = int(target.position.y) + 2
	effect.rotation = direction.angle()
	effect.modulate = profile.color; effect.scale = Vector2.ONE*float(profile.impact_scale)
	add_child(effect)
	bursts.append({"sprite":effect, "age":0.0})
	total_impacts += 1

func clear_visuals() -> void:
	for burst in bursts: burst.sprite.queue_free()
	bursts.clear(); swish.visible = false
	pose_frame = -1; swish_frame = -1; side_pose_active = false
	pose_direction = ""

func frame_index(direction: String, t: float, weapon: Dictionary) -> int:
	var stage := "wind"
	var fraction := t / float(weapon.wind)
	if t >= float(weapon.wind + weapon.active):
		stage = "recover"; fraction = (t - float(weapon.wind + weapon.active)) / float(weapon.recover)
	elif t >= float(weapon.wind):
		stage = "active"; fraction = (t - float(weapon.wind)) / float(weapon.active)
	var spec: Dictionary = weapon_pose_specs.get(weapon.name,pose_spec)
	var indices: Array = spec[direction][stage]
	return int(indices[clampi(int(fraction * indices.size()), 0, indices.size()-1)]) - 1

func tick(delta: float) -> void:
	for i in range(bursts.size()-1, -1, -1):
		var burst: Dictionary = bursts[i]
		burst.age = float(burst.age) + delta
		if float(burst.age) >= 0.20:
			burst.sprite.queue_free(); bursts.remove_at(i)
		else: burst.sprite.texture = impacts[mini(3, int(float(burst.age) / 0.05))]
	if (arena.phase != "field" and not (arena.phase=="home" and arena.defending())) or arena.health <= 0:
		clear_visuals(); return
	update_attack()

func update_attack() -> void:
	swish.visible = false; pose_frame = -1; swish_frame = -1; side_pose_active = false; pose_direction = ""
	if arena.attack_time < 0 or not FX_PROFILES.has(arena.attack_weapon.get("name")): return
	var weapon_name: String = arena.attack_weapon.name
	var profile: Dictionary = FX_PROFILES[weapon_name]
	var t: float = arena.attack_time
	var wind: float = arena.attack_weapon.wind
	var active: float = arena.attack_weapon.active
	pose_direction = "front"
	if arena.attack_direction == Vector2.UP: pose_direction = "back"
	elif arena.attack_direction == Vector2.LEFT: pose_direction = "left"
	elif arena.attack_direction == Vector2.RIGHT: pose_direction = "right"
	if weapon_name == "Club" or weapon_poses.has(weapon_name):
		pose_frame = frame_index(pose_direction, t, arena.attack_weapon)
		var frames: Dictionary = poses if weapon_name == "Club" else weapon_poses[weapon_name]
		arena.sprite.texture = frames[pose_direction][pose_frame]
		arena.sprite.scale = Vector2.ONE
		arena.sprite.position = Vector2(0,-36)
		arena.sprite.flip_h = false
		side_pose_active = arena.attack_direction.x != 0
	if t >= wind and t < wind + active + 0.10:
		var direction: Vector2 = arena.attack_direction
		if not arena.clear_line(arena.player.position, arena.player.position + direction * (float(arena.attack_weapon.reach) - 2)): return
		swish_frame = mini(3, int((t-wind) / ((active+0.10) / 4)))
		swish.texture = swishes[swish_frame]
		swish.scale = profile.trail_scale; swish.modulate = profile.color
		swish.rotation = direction.angle()
		swish.position = arena.player.position + Vector2(0,-18) + direction * 16
		swish.z_index = int(arena.player.position.y) + 1
		swish.visible = true
