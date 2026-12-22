extends "res://expedition/turret_visual.gd"
func _init():
	head_texture=load("res://expedition/art/home/railgun-head-runtime-v1.png")
	base_rect=Rect2(-30,-32,60,32)
	head_rect=Rect2(-20,-43,40,60)
	flash_outer="62b8be";flash_inner="d1f4e7";tracer_color=Color("90ded8")
