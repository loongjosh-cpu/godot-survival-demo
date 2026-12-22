extends Button
var tooltip_theme: Theme
func _make_custom_tooltip(value: String) -> Object:
	var box:=PanelContainer.new();box.theme=tooltip_theme
	var style:=StyleBoxFlat.new();style.bg_color=Color("17251fee");style.set_corner_radius_all(3);style.set_content_margin_all(7);box.add_theme_stylebox_override("panel",style)
	var words:=Label.new();words.text=value;words.custom_minimum_size.x=208;words.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;words.add_theme_font_size_override("font_size",9);words.add_theme_color_override("font_color",Color("e5e3cf"));box.add_child(words)
	return box
