extends RefCounted
const Items=preload("res://expedition/items.gd")
static func build(ui,id: String,extra: String="",entry: Dictionary={}) -> Object:
	if id=="" or Items.info(id).is_empty(): return null
	var box:=PanelContainer.new(); box.theme=ui.panel.theme
	var style:=StyleBoxFlat.new(); style.bg_color=Color("101713"); style.border_color=Color("64725c"); style.set_border_width_all(1); style.set_content_margin_all(8); box.add_theme_stylebox_override("panel",style)
	var column:=VBoxContainer.new(); column.add_theme_constant_override("separation",5); box.add_child(column)
	var row:=HBoxContainer.new(); row.add_theme_constant_override("separation",6); column.add_child(row)
	var picture:=TextureRect.new(); picture.texture=ui.icon(id); picture.custom_minimum_size=Vector2(24,24); picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; row.add_child(picture)
	var definition:=Items.info(id)
	var title:=Label.new(); title.text=definition.name; Items.paint_name(title,id); row.add_child(title)
	var description:=Label.new(); description.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; description.custom_minimum_size.x=148; description.add_theme_font_size_override("font_size",10); description.text=definition.description; column.add_child(description)
	var info:=Label.new(); info.add_theme_font_size_override("font_size",9); info.text="已装备" if entry.get("equipped",false) else ""; column.add_child(info)
	if id=="extinguisher":info.text="剩余喷射：%d / 3次" % preload("res://expedition/fire_item_state.gd").uses(entry)
	if id=="canteen":info.text="剩余净水：%d / %d份" % [preload("res://expedition/canteen_state.gd").servings(entry),preload("res://expedition/canteen_state.gd").capacity()]
	if id=="filter_module":info.text="剩余过滤次数：%d / 10" % load("res://expedition/filter_state.gd").uses(entry)
	if entry.has("armor"):
		var durability:=Label.new();durability.text="已损坏，无法防护" if float(entry.armor.get("current",0))<=0 else "护甲仍可使用";durability.add_theme_font_size_override("font_size",9);column.add_child(durability)
	if entry.has("expires_at"):
		var freshness:=Label.new(); freshness.add_theme_font_size_override("font_size",9); freshness.text="已变质" if float(entry.expires_at)<=ui.arena.world_time else "易腐，请及时使用"; column.add_child(freshness)
	var numeric:=RegEx.new();numeric.compile("[0-9%％]")
	if extra!="" and numeric.search(extra)==null:
		var note:=Label.new(); note.add_theme_font_size_override("font_size",8); note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; note.custom_minimum_size.x=148; note.text=extra; column.add_child(note)
	return box
