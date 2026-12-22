extends "res://reference/zombie-redesign/walk-preview.gd"

func _ready() -> void:
	super._ready()
	groups.clear()
	for direction in DIRECTIONS:
		var frames: Array[Texture2D] = []
		for i in range(1, 5):
			frames.append(load("res://pixelsprite/zombie-attack/%s/frame_%02d.png" % [direction, i]))
		groups.append(frames)
	for i in range(4):
		for row in range(2):
			actors[i * 2 + row].texture = groups[i][0]
	if OS.get_cmdline_user_args().has("hit-pose"):
		_process(0.43)
		set_process(false)

func _process(delta: float) -> void:
	elapsed += delta
	var phase := fmod(elapsed, 1.1)
	var index := 0 if phase < 0.15 or phase >= 0.85 else (1 if phase < 0.4 else (2 if phase < 0.5 else 3))
	for i in range(4):
		for row in range(2):
			actors[i * 2 + row].texture = groups[i][index]

func _draw() -> void:
	super._draw()
	draw_rect(Rect2(0, 0, 480, 48), Color("202b32"))
	draw_string(ThemeDB.fallback_font, Vector2(12, 23), "ZOMBIE ATTACK | windup 0.4 / hit 0.1 / recover 0.6", HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
	draw_string(ThemeDB.fallback_font, Vector2(12, 43), "48 px gameplay size / 96 px detail preview", HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
