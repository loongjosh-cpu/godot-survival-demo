extends Node2D
# Static component textures + mechanical animation, with no gameplay delays.
const BASE=preload("res://expedition/art/home/turret-base-runtime-v1.png")
const HEAD=preload("res://expedition/art/home/turret-head-runtime-v1.png")
var base_texture: Texture2D=BASE
var head_texture: Texture2D=HEAD
var base_rect:=Rect2(-22,-24,44,24)
var head_rect:=Rect2(-14,-29,28,40)
var flash_outer:="e7a14c"
var flash_inner:="fff1b0"
var tracer_color:=Color(1,0.8,0.43)
var aim:=-PI/4
var recoil:=0.0
var flash:=0.0
var powered:=false
var endpoint:=Vector2.ZERO
var has_tracer:=false
const PIVOT=Vector2(0,-20)
func direction() -> Vector2:return Vector2.from_angle(aim)
func head_transform() -> Transform2D:
	# Rotate overhead head, then project its plane; the pedestal never rotates.
	var angle:=atan2(sin(aim)/0.65,cos(aim))+PI/2
	var result:=Transform2D(angle,PIVOT-direction()*recoil*2)
	result.x.y*=0.65;result.y.y*=0.65
	return result
func muzzle() -> Vector2:return head_transform()*Vector2(0,head_rect.position.y)
func polygon(points: Array,color: String):draw_colored_polygon(PackedVector2Array(points),Color(color))
func _draw():
	polygon([Vector2(-20,0),Vector2(20,0),Vector2(23,2),Vector2(-18,3)],"343930")
	draw_texture_rect(base_texture,base_rect,false)
	var transform_head:=head_transform()
	# Downward extrusion preserves thickness at all aim directions.
	for height in [3,2,1]:
		var side:=transform_head;side.origin.y+=height
		draw_set_transform_matrix(side)
		draw_texture_rect(head_texture,head_rect,false,Color(0.28,0.3,0.26))
	draw_set_transform_matrix(transform_head)
	draw_texture_rect(head_texture,head_rect,false)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	draw_rect(Rect2(-12,-5,3,2),Color("a9cf91") if powered else Color("534a39"))
	if flash>0:
		var tip:=muzzle();var d:=direction();var n:=d.orthogonal()
		polygon([tip+d*8,tip+d*2+n*4,tip-d*2,tip+d*2-n*4],flash_outer)
		polygon([tip+d*5,tip+n*2,tip-d,tip-n*2],flash_inner)
		if has_tracer:draw_line(tip,endpoint,Color(tracer_color,flash/0.09),1,false)
