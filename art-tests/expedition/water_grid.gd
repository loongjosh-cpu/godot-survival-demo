extends "res://expedition/bag.gd"
var raw_allowed:=false
func accepts(id: String) -> bool:return id=="water" or (raw_allowed and id=="raw_water")
func add(id: String,quantity: int,expires_at: float=-1,state: Dictionary={}) -> int:
	return super.add(id,quantity,expires_at,state) if accepts(id) else quantity
func add_at(id: String,quantity: int,x: int,y: int,expires_at: float=-1,state: Dictionary={}) -> int:
	return super.add_at(id,quantity,x,y,expires_at,state) if accepts(id) else quantity
