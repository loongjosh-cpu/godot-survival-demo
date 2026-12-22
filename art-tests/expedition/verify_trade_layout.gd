extends "res://expedition/verify_trade_slice.gd"
func item_point(source: String,id: String) -> Vector2:
	var grid=arena.ui.panel.get_node("TradeBagGrid" if source=="bag" else "TradeOfferGrid")
	for entry in grid.inventory.entries:
		if entry.id==id:return grid.global_position+(Vector2(entry.x,entry.y)+Vector2.ONE*0.5)*grid.pitch
	assert(false,"missing grid item "+id);return Vector2.ZERO
func mouse(point: Vector2,button: int,pressed: bool,ctrl:=false,shift:=false):
	var event:=InputEventMouseButton.new();event.position=root.get_final_transform()*point;event.global_position=event.position;event.button_index=button;event.pressed=pressed;event.button_mask=(MOUSE_BUTTON_MASK_LEFT if button==MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT) if pressed else 0;event.ctrl_pressed=ctrl;event.shift_pressed=shift;Input.parse_input_event(event);Input.flush_buffered_events();await process_frame
func right(source: String,id: String,ctrl:=false,shift:=false):
	await mouse(item_point(source,id),MOUSE_BUTTON_RIGHT,true,ctrl,shift);await process_frame
func drag(from: Vector2,to: Vector2):
	await mouse(from,MOUSE_BUTTON_LEFT,true)
	for i in range(1,9):
		var motion:=InputEventMouseMotion.new();motion.position=root.get_final_transform()*from.lerp(to,i/8.0);motion.global_position=motion.position;motion.relative=root.get_final_transform().basis_xform((to-from)/8.0);motion.button_mask=MOUSE_BUTTON_MASK_LEFT;Input.parse_input_event(motion);Input.flush_buffered_events();await process_frame
	await mouse(to,MOUSE_BUTTON_LEFT,false);await process_frame;await process_frame
func verify():
	arena=load("res://expedition/school.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);await process_frame;ready_market()
	arena.bag.entries.clear();arena.bag.add("wood",3);arena.bag.add("medicine",1);arena.bag.add("camera",1);arena.bag.add("commemorative_coin",3);arena.bag.add("gold",7);arena.bag.add("potato",1,arena.world_time+50000)
	var original: Array=arena.bag.entries.duplicate(true);var m=arena.merchant;m.open();await process_frame;await process_frame
	check(arena.ui.panel.has_node("TradeBagGrid") and arena.ui.panel.has_node("TradeOfferGrid") and arena.ui.panel.has_node("Trade_want"),"three-column page exposes full backpack, physical preview grid and merchant stock")
	var bag_grid=arena.ui.panel.get_node("TradeBagGrid");var tray=arena.ui.panel.get_node("TradeOfferGrid")
	check(bag_grid.inventory.totals()==arena.bag.totals() and bag_grid.inventory.count("wood")==3 and bag_grid.inventory.count("medicine")==1,"backpack shows all items rather than only accepted valuables")
	check(tray.inventory.columns==6 and tray.inventory.rows==6 and tray.inventory.entries.is_empty(),"empty pending exchange is a finite six-by-six grid")
	check(Rect2(Vector2.ZERO,arena.ui.panel.size).encloses(Rect2(bag_grid.position,bag_grid.size)) and bag_grid.size.y<=114,"base twenty-slot bag fits completely without a scrollbar")
	await click(item_point("bag","camera"));await process_frame
	check(m.inspected=="camera" and arena.ui.panel.get_node("TradeInspectedName").get_theme_color("font_color")==arena.Items.name_color("camera") and arena.bag.entries==original,"left click shows compact inline colored item details without a popup or transfer")
	await right("bag","wood");check(m.offered.is_empty() and arena.bag.entries==original and arena.ui.panel.get_node("TradeNotice").text.contains("不收"),"unsupported material stays visible but cannot enter offer and explains why")
	await right("bag","commemorative_coin",true);check(m.offered.get("commemorative_coin",0)==1 and m.preview_bag().count("commemorative_coin")==2,"Ctrl right reserves exactly one without touching real inventory")
	await right("bag","commemorative_coin",false,true);check(m.offered.get("commemorative_coin",0)==2 and m.preview_bag().count("commemorative_coin")==1,"Shift right reserves half of remaining visible stack")
	await right("bag","commemorative_coin");check(m.offered.commemorative_coin==3 and m.preview_bag().count("commemorative_coin")==0,"normal right reserves remaining full stack and removes it from backpack preview")
	await right("offer","commemorative_coin",true);check(m.offered.commemorative_coin==2 and m.preview_bag().count("commemorative_coin")==1,"Ctrl right from tray returns one reservation")
	await right("offer","commemorative_coin",false,true);check(m.offered.commemorative_coin==1 and m.preview_bag().count("commemorative_coin")==2,"Shift right from tray returns half")
	await right("offer","commemorative_coin");check(m.offered.is_empty() and m.preview_bag().count("commemorative_coin")==3,"right returns remaining offer to exact original bag preview")
	tray=arena.ui.panel.get_node("TradeOfferGrid");var target: Vector2=tray.global_position+Vector2(2.5,2.5)*tray.pitch
	await drag(item_point("bag","camera"),target)
	check(m.offered.get("camera",0)==1 and m.offer_grid.entries[0].x==2 and m.offer_grid.entries[0].y==2,"native drag places two-by-two camera at chosen pending cells")
	check(m.inspected=="","holding and dragging never triggers item inspection")
	check(arena.bag.entries==original and m.preview_bag().count("camera")==0,"dragging only reserves item and retains authoritative bag coordinates")
	tray=arena.ui.panel.get_node("TradeOfferGrid");target=tray.global_position+Vector2(4.5,4.5)*tray.pitch
	await drag(item_point("offer","camera"),target)
	check(m.offer_grid.entries[0].x==4 and m.offer_grid.entries[0].y==4 and m.offered.camera==1,"native drag rearranges tray without changing offered quantity")
	var layout: Array=m.offer_grid.entries.duplicate(true)
	await bar_click("want","medicine","Plus")
	check(m.offer_grid.entries==layout,"merchant quantity changes preserve pending item positions")
	tray=arena.ui.panel.get_node("TradeOfferGrid");var data: Dictionary=tray.drag_data(Vector2(4.5,4.5)*tray.pitch)
	check(not tray._can_drop_data(Vector2(5.5,5.5)*tray.pitch,data),"two-by-two camera cannot be dropped across tray edge")
	bag_grid=arena.ui.panel.get_node("TradeBagGrid")
	await drag(item_point("offer","camera"),bag_grid.global_position+Vector2(0.5,4.5)*bag_grid.pitch)
	check(m.offered.is_empty() and m.preview_bag().entries==arena.bag.entries,"dragging back to bag cancels reservation and restores exact original layout")
	var point:=item_point("bag","commemorative_coin")
	await mouse(point,MOUSE_BUTTON_LEFT,true,true);await mouse(point,MOUSE_BUTTON_LEFT,false,true);await process_frame
	check(root.gui_is_dragging() and root.gui_get_drag_data().quantity==1,"Ctrl left click takes one into native mouse carry")
	tray=arena.ui.panel.get_node("TradeOfferGrid");point=tray.global_position+Vector2.ONE*tray.pitch*0.5
	await mouse(point,MOUSE_BUTTON_LEFT,true);await mouse(point,MOUSE_BUTTON_LEFT,false);await process_frame
	check(m.offered.get("commemorative_coin",0)==1 and not root.gui_is_dragging(),"single-item mouse carry drops into pending grid")
	point=item_point("bag","commemorative_coin");await mouse(point,MOUSE_BUTTON_LEFT,true,false,true);await mouse(point,MOUSE_BUTTON_LEFT,false,false,true);await process_frame
	check(root.gui_is_dragging() and root.gui_get_drag_data().quantity==1,"Shift left carry takes half of two remaining items")
	arena.ui.back();await process_frame;check(not root.gui_is_dragging() and arena.ui.page=="trade" and m.offered.commemorative_coin==1,"Esc cancels mouse carry first and preserves pending exchange")
	bag_grid=arena.ui.panel.get_node("TradeBagGrid");data=bag_grid.drag_data(Vector2(1,1))
	var revision: int=m.draft_revision;m.change("want","water",1)
	check(not m.move_draft("bag",0,1,Vector2i(-1,-1),revision),"deferred repeated transfer with stale revision cannot take a different item")
	check(arena.bag.entries==original,"all right-click, drag, split and failed operations preserve real inventory including freshness")
	arena.ui.back();check(m.offered.is_empty() and m.offer_grid.entries.is_empty() and arena.bag.entries==original,"closing pending trade restores everything without refund placement problems")
	m.open();await process_frame;await process_frame
	var untouched: Dictionary={}
	for entry in arena.bag.entries:
		if entry.id=="gold" and entry.quantity==2:untouched=entry.duplicate(true)
	await right("bag","gold")
	var gold_preview: Dictionary={}
	for entry in m.preview_bag().entries:
		if entry.id=="gold":gold_preview=entry
	check(m.offered.gold==5 and gold_preview==untouched,"reserving a selected stack does not move or subtract a different same-item stack")
	m.change("want","water",1);await process_frame;await process_frame
	await click(arena.ui.panel.get_node("ConfirmTrade").get_global_rect().get_center())
	var gold_after: Dictionary={}
	for entry in arena.bag.entries:
		if entry.id=="gold":gold_after=entry
	check(gold_after==untouched and arena.bag.count("water")==1,"native confirmation removes the specifically reserved stack and preserves unoffered stack coordinates")
	check(not Trade.simulate(arena.bag,{"gold":1},{"water":1},m.stock,m.needs,m.CONFIG.data.values,m.rules,{999:1}).ok,"commit rejects stale or invalid physical reservation indices")
	arena.ui.back()
	arena.bag=Bag.new(8,5);arena.bag.add("wristwatch",36);arena.bag.add("camera",1);original=arena.bag.entries.duplicate(true);m.open();m.offered={"wristwatch":36};m.sync_offer_grid();arena.ui.rebuild();await process_frame;await process_frame
	bag_grid=arena.ui.panel.get_node("TradeBagGrid");tray=arena.ui.panel.get_node("TradeOfferGrid")
	check(bag_grid.inventory.columns==8 and bag_grid.inventory.rows==5 and bag_grid.size.x<=136 and bag_grid.size.y<=114,"forty-slot bag remains fully displayed without scrolling")
	check(m.offer_grid.entries.size()==36 and m.offer_grid.count("wristwatch")==36,"pending area respects finite thirty-six-cell capacity")
	var camera_index: int=-1
	for i in range(bag_grid.inventory.entries.size()):
		if bag_grid.inventory.entries[i].id=="camera":camera_index=i
	check(not m.move_draft("bag",camera_index,1) and m.offered.size()==1 and m.offer_grid.entries.size()==36 and arena.bag.entries==original,"full tray atomically refuses multi-cell extra item")
	m.clear();arena.ui.rebuild();await process_frame;await process_frame
	bag_grid=arena.ui.panel.get_node("TradeBagGrid");check(bag_grid.inventory.entries==original,"clear restores all forty-slot bag entries at their original coordinates")
	check(arena.ui.panel.get_node("OfferBar").max_value==arena.ui.panel.get_node("WantBar").max_value and not arena.ui.panel.get_node("OfferBar").show_percentage,"redesigned footer retains common-scale hidden-price comparison")
	check(not arena.persistence_enabled,"layout update keeps saves disabled")
	print("TRADE LAYOUT: ",checks," checks; failed=",failed);arena.free();paused=false;quit(1 if failed else 0)
