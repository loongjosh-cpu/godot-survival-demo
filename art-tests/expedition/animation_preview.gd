extends Node2D
## Resource/timing contact preview. It never instantiates or changes a save.
const Feedback = preload("res://expedition/combat_feedback.gd")
const Arena = preload("res://combat/arena.gd")
const DIRECTIONS := ["front","left","right","back"]
var frames := {}
var actors: Array[Sprite2D] = []
var selector = Feedback.new()
var clock := 0.0
var caption := Label.new()

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	selector.pose_spec = JSON.parse_string(FileAccess.get_file_as_string("res://pixelsprite/survivor-club-raw/selection.json"))
	caption.position = Vector2(12,12); add_child(caption)
	for col in range(4):
		var direction: String = DIRECTIONS[col]
		frames[direction] = {"idle":[],"club":[]}
		for action in ["idle","club"]:
			for i in range(1,5 if action == "idle" else 10):
				frames[direction][action].append(load("res://pixelsprite/survivor-%s/%s/frame_%02d.png" % [action,direction,i]))
		var label := Label.new(); label.text = direction.to_upper(); label.position = Vector2(45+col*112,46); add_child(label)
		var actor := Sprite2D.new(); actor.scale = Vector2.ONE*2
		actor.position = Vector2(72+col*112,200-72); add_child(actor); actors.append(actor)
	show_time(0)

func show_time(t: float) -> void:
	var phase := fmod(t,3.0)
	var attack := phase >= 1.2 and phase < 1.85
	caption.text = "CLUB: WINDUP / HIT / RECOVERY" if attack else "IDLE: FIXED FEET / BREATHING LOOP"
	for col in range(4):
		var direction: String = DIRECTIONS[col]
		var index := selector.frame_index(direction,phase-1.2,Arena.WEAPONS[1]) if attack else int(t*4)%4
		actors[col].texture = frames[direction]["club" if attack else "idle"][index]
	queue_redraw()

func _process(delta: float) -> void:
	clock += delta; show_time(clock)

func _draw() -> void:
	draw_rect(Rect2(0,0,480,270),Color("202b32"))
	for col in range(4):
		draw_line(Vector2(32+col*112,200),Vector2(112+col*112,200),Color("a4aa85"))
		draw_circle(Vector2(72+col*112,200),2,Color("d0b572"))

func _exit_tree() -> void:
	selector.swish.free(); selector.free()
