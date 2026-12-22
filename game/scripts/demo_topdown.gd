extends Node2D
## 演示 A：纯正俯视（Kenney Topdown Shooter 素材，CC0）
##
## 操作：WASD 或方向键移动。
## 特点：角色只有俯视姿态，不分朝向；玩家能看清四周，视野是对称的。

const PLAYER_SPEED := 170.0
const ZOMBIE_SPEED := 65.0
const ZOMBIE_STOP_DIST := 20.0

@onready var player: Sprite2D = $Player


func _process(delta: float) -> void:
	var d := _input_dir()
	if d != Vector2.ZERO:
		player.position += d.normalized() * PLAYER_SPEED * delta
		# Kenney 这套素材只画了单侧朝向，靠旋转来补足方向
		player.rotation = d.angle()

	for z in get_tree().get_nodes_in_group("zombies"):
		var to_player: Vector2 = player.position - z.position
		if to_player.length() > ZOMBIE_STOP_DIST:
			z.position += to_player.normalized() * ZOMBIE_SPEED * delta
			z.rotation = to_player.angle()


func _input_dir() -> Vector2:
	var d := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		d.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		d.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		d.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		d.y += 1.0
	return d
