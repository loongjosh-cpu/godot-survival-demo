extends "res://expedition/school_run.gd"
# Optional playable art fixture. Normal school.tscn starting supplies are untouched.
func _ready() -> void:
	super._ready()
	var original: Array=bag.entries.duplicate(true)
	for sample in [["wood_box",Vector2(864,552)],["iron_cabinet",Vector2(936,552)]]:
		var data: Dictionary=construction.spec(sample[0]); bag.entries.clear()
		for id in data.inputs: bag.add(id,data.inputs[id])
		if not construction.begin(sample[0],sample[1]): continue
		var id: String=construction.projects.keys()[0]
		player.position=home_site.stations[id].position+Vector2(0,30)
		construction.advance_project(id,15)
	bag.entries=original
	player.position=Vector2(1008,600); camera.reset_smoothing(); _update_sprite(); publish_presentation()
	message("美术校准样板：可移动/交互；固定柜、建造柜、木箱与制造台同尺度")
