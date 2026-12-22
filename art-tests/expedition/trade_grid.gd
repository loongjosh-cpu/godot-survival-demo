extends Control
const Items=preload("res://expedition/items.gd")
var ui
var source:="bag"
var inventory
var pitch:=19.0
var press_point:=Vector2.ZERO
var pending:=false
var dragging:=false
var single:=false
var half:=false
var hover:=-1
var drag_stamp:=""
func _ready():mouse_filter=MOUSE_FILTER_STOP;mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
func _process(_delta: float):
	var next:=str(get_viewport().gui_get_drag_data()) if get_viewport().gui_is_dragging() else ""
	if next!=drag_stamp:drag_stamp=next;queue_redraw()
func visible_quantity(index: int) -> int:
	var quantity: int=int(inventory.entries[index].quantity)
	if not get_viewport().gui_is_dragging():return quantity
	var data=get_viewport().gui_get_drag_data()
	if data is Dictionary and data.get("trade",false) and data.get("source","")==source and data.get("index",-1)==index and data.get("revision",-1)==ui.trade_source().draft_revision:quantity-=int(data.quantity)
	return maxi(0,quantity)
func index_at(point: Vector2) -> int:
	var cell:=Vector2i(floori(point.x/pitch),floori(point.y/pitch))
	for i in range(inventory.entries.size()):
		var entry: Dictionary=inventory.entries[i]
		if Rect2i(Vector2i(entry.x,entry.y),Items.info(entry.id).size).has_point(cell):return i
	return -1
func _draw():
	for y in range(inventory.rows):
		for x in range(inventory.columns):
			var rect:=Rect2(Vector2(x,y)*pitch,Vector2.ONE*(pitch-1))
			draw_style_box(ui.get_meta("trade_slot_style"),rect)
	for i in range(inventory.entries.size()):
		var quantity:=visible_quantity(i)
		if quantity<=0:continue
		var entry: Dictionary=inventory.entries[i];var footprint: Vector2i=Items.info(entry.id).size
		var rect:=Rect2(Vector2(entry.x,entry.y)*pitch,Vector2(footprint)*pitch-Vector2.ONE)
		var accepted: bool=source=="offer" or entry.id in ui.trade_source().rules.get("accepted",[])
		draw_style_box(ui.get_meta("trade_item_style" if source=="offer" else "trade_bag_style"),rect)
		if i==hover:draw_rect(rect.grow(-0.5),Color("95ac8a"),false,0.6)
		var texture: Texture2D=ui.icon(entry.id)
		if texture!=null:
			var available:=rect.size-Vector2.ONE*5;var ratio:=minf(available.x/texture.get_width(),available.y/texture.get_height());var image_size:=Vector2(texture.get_size())*ratio
			draw_texture_rect(texture,Rect2(rect.get_center()-image_size/2,image_size),false,Color(1,1,1,1 if accepted else 0.72))
		var font: Font=ui.panel.theme.default_font;var text:=str(quantity)
		var point:=rect.end-Vector2(font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,8).x+2,2)
		draw_string_outline(font,point,text,HORIZONTAL_ALIGNMENT_LEFT,-1,8,2,Color("15221c"));draw_string(font,point,text,HORIZONTAL_ALIGNMENT_LEFT,-1,8,Color("eee7d8"))
func _get_tooltip(at_position: Vector2) -> String:
	var index:=index_at(at_position)
	return Items.info(inventory.entries[index].id).name if index>=0 else ""
func _make_custom_tooltip(text: String) -> Object:
	for entry in inventory.entries:
		if Items.info(entry.id).name==text:
			return load("res://expedition/item_tooltip.gd").build(ui,entry.id,"右键取回" if source=="offer" else "右键加入待交换；Ctrl一件 / Shift半堆" if entry.id in ui.trade_source().rules.get("accepted",[]) else "行商不收此物品",entry)
	return null
func amount(entry: Dictionary) -> int:return 1 if single else ceili(float(entry.quantity)/2) if half else int(entry.quantity)
func _gui_input(event: InputEvent):
	if event is InputEventMouseMotion:
		hover=index_at(event.position);queue_redraw()
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
			var index:=index_at(event.position)
			if index>=0:
				single=event.ctrl_pressed;half=event.shift_pressed and not single
				ui.trade_source().call_deferred("move_draft",source,index,amount(inventory.entries[index]),Vector2i(-1,-1),ui.trade_source().draft_revision)
			accept_event()
		elif event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:
				press_point=event.position;pending=true;dragging=false;single=event.ctrl_pressed;half=event.shift_pressed and not single
			elif pending and not dragging:
				pending=false
				if single or half:call_deferred("carry")
				else:
					var index:=index_at(event.position)
					if index>=0:ui.trade_source().call_deferred("inspect_item",inventory.entries[index].id)
			accept_event()
func drag_data(point: Vector2) -> Dictionary:
	var index:=index_at(point)
	if index<0:return {}
	var entry: Dictionary=inventory.entries[index]
	if source=="bag" and entry.id not in ui.trade_source().rules.get("accepted",[]):return {}
	var grab:=Vector2i(floori(point.x/pitch),floori(point.y/pitch))-Vector2i(entry.x,entry.y)
	return {"trade":true,"source":source,"index":index,"id":entry.id,"quantity":amount(entry),"revision":ui.trade_source().draft_revision,"grab_cell":grab}
func preview(data: Dictionary) -> Control:
	var box:=VBoxContainer.new();box.theme=ui.panel.theme
	var icon:=TextureRect.new();icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon.texture=ui.icon(data.id);icon.custom_minimum_size=Vector2(28,28);icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;box.add_child(icon)
	var label:=Label.new();label.text="×%d" % int(data.quantity);label.add_theme_font_size_override("font_size",9);box.add_child(label);return box
func _get_drag_data(at_position: Vector2):
	dragging=true;pending=false
	var data:=drag_data(press_point)
	if data.is_empty():return null
	set_drag_preview(preview(data));return data
func carry():
	if not is_inside_tree() or get_viewport().gui_is_dragging():return
	var data:=drag_data(press_point)
	if not data.is_empty():force_drag(data,preview(data))
func valid(data) -> bool:
	if not data is Dictionary or not data.get("trade",false) or data.get("source","") not in ["bag","offer"] or data.get("revision",-1)!=ui.trade_source().draft_revision:return false
	var origin=ui.trade_source().draft_inventory(data.get("source",""))
	var index: int=int(data.get("index",-1))
	return index>=0 and index<origin.entries.size() and origin.entries[index].id==data.get("id","") and int(data.get("quantity",0))>0 and int(data.quantity)<=int(origin.entries[index].quantity)
func cell(point: Vector2,data: Dictionary) -> Vector2i:return Vector2i(floori(point.x/pitch),floori(point.y/pitch))-Vector2i(data.get("grab_cell",Vector2i.ZERO))
func _can_drop_data(point: Vector2,data) -> bool:
	if not valid(data):return false
	if source=="bag":return data.source=="offer"
	if data.source=="bag":return ui.trade_source().draft_plan("bag",data.index,data.quantity,cell(point,data)).ok
	var probe=ui.arena.Bag.new(6,6);probe.restore(inventory.entries.duplicate(true));var target:=cell(point,data)
	return probe.drag_entry(data.index,target.x,target.y,data.quantity)
func _drop_data(point: Vector2,data):
	if not _can_drop_data(point,data):return
	if source=="bag":ui.trade_source().call_deferred("move_draft","offer",data.index,data.quantity,Vector2i(-1,-1),data.revision)
	elif data.source=="bag":ui.trade_source().call_deferred("move_draft","bag",data.index,data.quantity,cell(point,data),data.revision)
	else:
		var target:=cell(point,data);ui.trade_source().offer_grid.drag_entry(data.index,target.x,target.y,data.quantity)
		ui.trade_source().offered=ui.trade_source().offer_grid.totals();ui.trade_source().draft_revision+=1;ui.call_deferred("rebuild")
