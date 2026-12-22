extends SceneTree
## 一次性脚本：加载指定场景、渲染若干帧后截图退出，用于离线预览效果。
##
## 用法：
##   godot --path game --script res://_shot.gd -- <场景路径> <输出png>

var _scene_path := "res://scenes/demo_topdown.tscn"
var _out_path := "res://shot.png"
var _frames := 0
var _ready_done := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 1:
		_scene_path = args[0]
	if args.size() >= 2:
		_out_path = args[1]

	var ps: PackedScene = load(_scene_path)
	if ps == null:
		printerr("场景加载失败: ", _scene_path)
		quit(1)
		return
	var inst := ps.instantiate()
	root.add_child(inst)
	_ready_done = true


func _process(_delta: float) -> bool:
	if not _ready_done:
		return true
	_frames += 1
	if _frames < 120:
		return false

	var vp := root.get_viewport()
	var img := vp.get_texture().get_image()
	if img == null:
		printerr("截图失败：拿不到图像")
		quit(1)
		return true
	var err := img.save_png(_out_path)
	if err != OK:
		printerr("保存失败: ", _out_path, " 错误码 ", err)
		quit(1)
		return true
	print("✓ 截图: ", _out_path, "  ", img.get_width(), "x", img.get_height())
	quit(0)
	return true
