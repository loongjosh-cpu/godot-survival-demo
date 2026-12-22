extends Node2D
const Zombie = preload("res://combat/zombie.gd")
var actors: Array = []
var elapsed := 0.0
func _ready():
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for row in range(2):
		for column in range(4):
			var enemy = Zombie.new(); enemy.arena = self; enemy.kind = "swift" if row == 0 else "brute"
			enemy.position = Vector2(60+column*120,100+row*110)
			add_child(enemy); enemy.set_physics_process(false)
			enemy.facing = [Vector2.DOWN,Vector2.UP,Vector2.LEFT,Vector2.RIGHT][column]
			actors.append(enemy)
		var label := Label.new(); label.text = "疾行者" if row == 0 else "壮硕者"
		label.position = Vector2(8,110+row*110); label.add_theme_font_size_override("font_size",12); add_child(label)
	queue_redraw()
func _process(delta):
	elapsed += delta; show_time(elapsed)
func show_time(value: float):
	var cycle := fmod(value,4.0)
	for enemy in actors:
		enemy.idle_clock = cycle; enemy.animation_time = cycle
		enemy.state = "attack" if cycle >= 1.5 and cycle < 1.5+float(enemy.stats.wind)+float(enemy.stats.active)+float(enemy.stats.recover) else "idle"
		enemy.timer = cycle-1.5; enemy._update_visual(cycle >= 0.5 and cycle < 1.5)
func can_observe(_point): return true
func _draw(): draw_rect(Rect2(0,0,480,270),Color("29342f"))
