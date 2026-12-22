extends Node2D
var system
var uid: int
func _draw() -> void:
	if not system.entries.has(uid): return
	var entry: Dictionary=system.entries[uid]
	if not system.observable(entry): return
	var texture: Texture2D=system.arena.ui.icon(entry.id)
	if texture==null: return
	draw_set_transform(Vector2(0,1),0,Vector2(1,0.3)); draw_circle(Vector2.ZERO,7,Color(0.05,0.08,0.06,0.3)); draw_set_transform(Vector2.ZERO)
	var size:=texture.get_size()*minf(18.0/texture.get_width(),18.0/texture.get_height())
	draw_texture_rect(texture,Rect2(Vector2(-size.x/2,-size.y),size),false)
	if system.pending!=uid and system.hit(get_global_mouse_position())!=uid: return
	var font: Font=system.arena.ui.font; var title: String=system.Items.info(entry.id).name; var count: String=" ×%d" % entry.quantity
	var width: float=font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,9).x
	var total: float=font.get_string_size(title+count,HORIZONTAL_ALIGNMENT_LEFT,-1,9).x
	var point:=Vector2(-total/2,-24)
	draw_string_outline(font,point,title+count,HORIZONTAL_ALIGNMENT_LEFT,-1,9,2,Color("101713"))
	draw_string(font,point,title,HORIZONTAL_ALIGNMENT_LEFT,-1,9,system.Items.name_color(entry.id))
	draw_string(font,point+Vector2(width,0),count,HORIZONTAL_ALIGNMENT_LEFT,-1,9,Color("f2f2f2"))
