extends Node2D
var arena
var frames: Dictionary={}
var active_kind:=""
var elapsed:=0.0
func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	for kind in ["sleep","sofa","guitar"]:
		frames[kind]=[]
		for n in range(1,10):frames[kind].append(load("res://pixelsprite/survivor-activities/%s/runtime/frame_%02d.png" % [kind,n]))
func tick(delta: float) -> void:
	var kind: String="training" if arena.training!=null and arena.training.animating and arena.training.station_id!="" and arena.player.velocity.length()<0.1 and not arena.ui.menu_open else "sleep" if arena.sleeping else arena.leisure_kind
	if kind!=active_kind:elapsed=0;active_kind=kind
	elapsed+=delta
	visible=arena.phase=="home" and (frames.has(kind) or kind=="training")
	arena.sprite.visible=not visible
	if not visible:return
	var station: String=arena.training.station_id if kind=="training" else arena.sleep_station if kind=="sleep" else arena.leisure_station
	if kind=="guitar":
		global_position=arena.player.global_position;z_index=int(global_position.y)+1;queue_redraw();return
	if not arena.home_site.stations.has(station):visible=false;arena.sprite.visible=true;return
	var facility: Dictionary=arena.home_site.stations[station]
	global_position=facility.position+Vector2(0,-20 if kind=="sleep" else -4 if kind=="training" else 8)
	z_index=int(facility.position.y)+1
	queue_redraw()
func _draw():
	if active_kind=="training":
		var texture: Texture2D=arena.animations["front"][int(elapsed*10)%9]
		var size: Vector2=texture.get_size()*(48.0/texture.get_height())
		draw_texture_rect(texture,Rect2(Vector2(-size.x/2,-size.y),size),false);return
	if not frames.has(active_kind):return
	var sequence: Array=frames[active_kind]
	var texture: Texture2D=sequence[int(elapsed*4)%sequence.size()]
	if active_kind=="sleep":
		# Blanket already belongs to the bed artwork. Expose only head/shoulders above it.
		draw_texture_rect_region(texture,Rect2(-48,-44,96,16),Rect2(0,36,96,16))
	else:draw_texture(texture,Vector2(-48,-80))
