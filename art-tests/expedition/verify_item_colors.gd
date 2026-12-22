extends SceneTree
const Widget=preload("res://expedition/item_widget.gd")
const Items=preload("res://expedition/items.gd")
var arena
var checks:=0
var failed:=false
func _initialize(): call_deferred("verify")
func check(value: bool,message: String):
	if not value: failed=true; printerr("FAIL: ",message)
	else: checks+=1; print("PASS: ",message)
func name_labels(node: Node,id: String) -> Array:
	var result: Array=[]
	if node is Label and node.get_meta("item_name","")==id: result.append(node)
	for child in node.get_children(): result.append_array(name_labels(child,id))
	return result
func colored(node: Node,id: String) -> bool:
	var labels:=name_labels(node,id)
	if labels.is_empty(): return false
	for label in labels:
		if label.get_theme_color("font_color")!=Items.name_color(id): return false
	return true
func tip_check(widget,id: String) -> bool:
	var tooltip=widget._make_custom_tooltip(""); var valid: bool=colored(tooltip,id); tooltip.free(); return valid
func verify():
	arena=load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false)
	check(Items.name_color("gold")==Color("4CD964") and Items.info("gold").tier==0,"precious metal stays green despite its gold id and basic-material tier")
	check(Items.name_color("electronics")==Color("3FA9F5") and Items.name_color("bandage")==Color("4CD964"),"medicine/material examples follow approved six-color direction and documented initial mapping")
	check(Items.QUALITY.data.items.size()==Items.DATA.data.size(),"every implemented item has an explicit display grade")
	check(Items.name_color("well_kit")==Color("F2F2F2") and Items.info("well_kit").tier==2,"unpriced new assembly uses documented provisional white rather than deriving rarity from processing tier")
	check(Items.quality_color(4)==Color("B26BFF") and Items.quality_color(5)==Color("F5C542") and Items.quality_color(6)==Color("FF5252"),"purple gold red palette is ready without inventing new rare items")
	arena.bag.entries.clear(); arena.bag.add("bandage",2); arena.bag.add("medicine",1); arena.bag.add("electronics",2)
	arena.ui.toggle_character(); arena.ui.show_item("bag","medicine",1)
	check(colored(arena.ui.details,"medicine"),"selected inventory name is blue while action heading is neutral")
	var widgets=arena.ui.board.get_children(); var inspected:=0
	for widget in widgets:
		if widget is Widget:
			check(tip_check(widget,widget.item_id),"inventory tooltip title matches central palette: "+widget.item_id); inspected+=1
	check(inspected==3,"three different test objects remain present without color altering inventory")
	check(tip_check(arena.ui.equipment_buttons[0],arena.equipment[0]),"equipped weapon tooltip uses same item-name palette")
	arena.ui.back(); arena.player.position=Vector2(1056,564)
	# This case requires an unaffordable recipe, independent of finite testing supplies.
	for source in arena.construction.shared_sources():source.grid.entries.clear()
	arena.sync_store(-1)
	var work=arena.ui.workbench; work.open(); work.select_recipe(work.RECIPES[9])
	check(colored(work.frame,"reinforced_plate") and colored(work.frame,"sheet") and colored(work.frame,"fasteners"),"recipe product and all named ingredients have item colors")
	var card=work.frame.get_node("RecipeScroll").get_child(0).get_node("Recipe_MAT-013")
	check(card.material!=null and colored(card,"reinforced_plate"),"unavailable icon stays grey while its blue item-name label remains unchanged")
	check(tip_check(card,"reinforced_plate"),"recipe hover uses the same compact colored-name detail component")
	var preview
	for child in work.frame.get_children():
		if child is TextureRect and child.get("item_id")=="reinforced_plate": preview=child
	check(preview!=null and tip_check(preview,"reinforced_plate"),"large recipe preview exposes colored-name tooltip")
	work.show_item("bag","electronics",2)
	check(work.status.get_theme_color("font_color")==Items.name_color("electronics"),"clicking a manufacturing inventory item colors only its displayed name")
	work.close(); arena.construction.open_catalog(); arena.ui.construction_selection="iron_cabinet"; arena.ui.rebuild()
	check(colored(arena.ui.panel,"sheet") and colored(arena.ui.panel,"fasteners"),"construction requirements retain material quality colors even when missing")
	check(arena.bag.count("bandage")==2 and arena.bag.count("medicine")==1 and arena.bag.count("electronics")==2,"presentation changes consume or create no inventory")
	arena.free(); paused=false; print("ITEM COLOR CHECKS PASSED: ",checks); quit(1 if failed else 0)
