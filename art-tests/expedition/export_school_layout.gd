extends SceneTree
const Layout = preload("res://expedition/school_layout.gd")
func rect_data(rect: Rect2) -> Array: return [rect.position.x,rect.position.y,rect.size.x,rect.size.y]
func _initialize():
	var result: Array = []
	for floor_index in [1,2]:
		var rooms: Array = []; var furniture: Array = []; var walls: Array = []; var containers: Array = []; var enemies: Array = []
		for entry in Layout.rooms(floor_index): rooms.append({"name":entry.name,"rect":rect_data(entry.rect),"color":entry.color.to_html(false),"kind":entry.kind})
		for entry in Layout.furniture(floor_index): furniture.append({"rect":rect_data(entry.rect),"kind":entry.kind})
		for rect in Layout.walls(floor_index): walls.append(rect_data(rect))
		for entry in Layout.containers():
			if entry.floor == floor_index: containers.append({"position":entry.position,"name":entry.name})
		for entry in Layout.enemies():
			if entry[0] == floor_index: enemies.append([entry[1].x,entry[1].y])
		result.append({"floor":floor_index,"rooms":rooms,"furniture":furniture,"walls":walls,"containers":containers,"enemies":enemies})
	var file := FileAccess.open("res://evidence/school-layout-v2.json",FileAccess.WRITE); file.store_string(JSON.stringify(result,"  ")); file.close(); quit()
