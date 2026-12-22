extends Node2D
## 演示 B：3/4 斜俯视（curt 的卡通角色素材，CC0）
##
## 操作：WASD 或方向键移动。
## 特点：角色和丧尸会按移动方向切换朝向（4 方向）；场景里的墙有高度，
## 走到墙上方时会被墙挡住上半身 —— 这是 3/4 视角的典型特征，也是它比
## 纯正俯视麻烦的地方（需要 y 排序）。

const PLAYER_SPEED := 105.0
const ZOMBIE_SPEED := 48.0
const ZOMBIE_STOP_DIST := 18.0
const CELL := 40

## 贴图布局：4 行分别对应 下 / 右 / 上 / 左
const ROW_DOWN := 0
const ROW_RIGHT := 1
const ROW_UP := 2
const ROW_LEFT := 3

@onready var player: Sprite2D = $Player


func _process(delta: float) -> void:
	var d := _input_dir()
	if d != Vector2.ZERO:
		player.position += d.normalized() * PLAYER_SPEED * delta
		_face(player, d)

	for z in get_tree().get_nodes_in_group("zombies"):
		var to_player: Vector2 = player.position - z.position
		if to_player.length() > ZOMBIE_STOP_DIST:
			z.position += to_player.normalized() * ZOMBIE_SPEED * delta
			_face(z, to_player)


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


## 按方向切换贴图行。横向优先，保证斜向移动时朝向稳定。
func _face(sprite: Sprite2D, dir: Vector2) -> void:
	var row := ROW_DOWN
	if absf(dir.x) > absf(dir.y):
		row = ROW_RIGHT if dir.x > 0.0 else ROW_LEFT
	else:
		row = ROW_DOWN if dir.y > 0.0 else ROW_UP
	sprite.region_rect = Rect2(0, row * CELL, CELL, CELL)
