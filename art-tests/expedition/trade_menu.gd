extends RefCounted
const Grid=preload("res://expedition/trade_grid.gd")
static func style(color: String,radius:=3) -> StyleBoxFlat:
	var box:=StyleBoxFlat.new();box.bg_color=Color(color);box.set_corner_radius_all(radius);return box
static func text(ui,value: String,point: Vector2,size:=9,color:="d8ddd0"):
	var label=ui.label(value,point);label.add_theme_font_size_override("font_size",size);label.add_theme_color_override("font_color",Color(color));label.mouse_filter=Control.MOUSE_FILTER_IGNORE;return label
static func button(ui,value: String,rect: Rect2,callback: Callable,parent: Control=null):
	var b=ui.button(value,rect,callback,ui.panel if parent==null else parent)
	b.add_theme_font_size_override("font_size",9);b.add_theme_stylebox_override("normal",style("2b3c32"));b.add_theme_stylebox_override("hover",style("425742"));b.add_theme_stylebox_override("pressed",style("4b6148"));b.add_theme_stylebox_override("disabled",style("26312b"));b.add_theme_stylebox_override("focus",StyleBoxEmpty.new());b.focus_mode=Control.FOCUS_NONE;b.size=rect.size;return b
static func line(ui,rect: Rect2):
	var value:=ColorRect.new();value.color=Color("3b493e");value.mouse_filter=Control.MOUSE_FILTER_IGNORE;value.position=rect.position;value.size=rect.size;ui.panel.add_child(value)
static func render(ui):
	var m=ui.trade_source();var online=ui.page=="blackmarket";m.sync_offer_grid()
	ui.panel.position=Vector2(8,8);ui.panel.size=Vector2(464,254);ui.panel.add_theme_stylebox_override("panel",style("1c2923",6))
	ui.set_meta("trade_slot_style",style("24332b",2));ui.set_meta("trade_bag_style",style("304137",2));ui.set_meta("trade_item_style",style("3a4a35",2))
	text(ui,"↔",Vector2(14,9),22,"b9be8b");text(ui,"网络黑市 · 无人机配送" if online else "行商 · 以物易物",Vector2(46,10),13,"eee8d6")
	text(ui,"" if online else "贵重品换补给 · 20:00离开",Vector2(46,30),8,"9dac98")
	button(ui,"×",Rect2(426,9,26,26),ui.back)
	line(ui,Rect2(12,48,440,1));line(ui,Rect2(154,60,1,130));line(ui,Rect2(300,60,1,130))
	text(ui,"背包 · %d格" % (ui.arena.bag.columns*ui.arena.bag.rows),Vector2(12,56),10)
	text(ui,"待交换",Vector2(168,56),10,"c3c797");text(ui,"商人货物",Vector2(312,56),10)
	for source in ["bag","offer"]:
		var grid=Grid.new();grid.ui=ui;grid.source=source;grid.inventory=m.draft_inventory(source);grid.name="TradeBagGrid" if source=="bag" else "TradeOfferGrid"
		grid.pitch=minf(23,minf(136.0/grid.inventory.columns,114.0/grid.inventory.rows)) if source=="bag" else 19.0
		grid.position=Vector2(12,76) if source=="bag" else Vector2(168,76);grid.size=Vector2(grid.inventory.columns,grid.inventory.rows)*grid.pitch;ui.panel.add_child(grid)
		if source=="offer" and grid.inventory.entries.is_empty():
			var hint=text(ui,"将背包物品\n拖到这里",Vector2(184,119),9,"71816d");hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var scroll:=ScrollContainer.new();scroll.name="Trade_want";scroll.position=Vector2(312,76);scroll.size=Vector2(140,114);scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;ui.panel.add_child(scroll)
	var column:=VBoxContainer.new();column.custom_minimum_size.x=132;column.add_theme_constant_override("separation",3);scroll.add_child(column)
	var visible_rows:=0
	for id in m.rules.get("sellable",[]):
		if int(m.stock.get(id,0))<=0:continue
		visible_rows+=1
		var selected: int=int(m.wanted.get(id,0));var row_height:=48 if id=="canteen" else 36;var row:=PanelContainer.new();row.name="TradeRow_"+id;row.custom_minimum_size=Vector2(132,row_height);row.add_theme_stylebox_override("panel",style("344333" if selected>0 else "25342b"));column.add_child(row)
		var content:=Control.new();content.custom_minimum_size=Vector2(132,row_height);row.add_child(content)
		var picture:=TextureRect.new();picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;picture.texture=ui.icon(id);picture.position=Vector2(4,5);picture.size=Vector2(24,24);picture.tooltip_text=ui.Items.info(id).description;content.add_child(picture)
		var title:=Label.new();title.position=Vector2(34,3);title.size=Vector2(94,14);title.text=ui.Items.info(id).name;title.add_theme_font_size_override("font_size",9);title.mouse_filter=Control.MOUSE_FILTER_IGNORE;ui.Items.paint_name(title,id);content.add_child(title)
		var stock:=Label.new();stock.position=Vector2(4,26);stock.text="余%d" % int(m.stock[id]);stock.add_theme_font_size_override("font_size",7);stock.add_theme_color_override("font_color",Color("9cac96"));stock.mouse_filter=Control.MOUSE_FILTER_IGNORE;content.add_child(stock)
		var minus=button(ui,"−",Rect2(34,17,22,16),m.change.bind("want",id,-1),content);minus.name="Minus";minus.disabled=selected<=0
		var amount:=Label.new();amount.name="Amount";amount.position=Vector2(58,19);amount.size=Vector2(28,14);amount.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;amount.text=str(selected);amount.add_theme_font_size_override("font_size",9);amount.mouse_filter=Control.MOUSE_FILTER_IGNORE;content.add_child(amount)
		var plus=button(ui,"+",Rect2(90,17,22,16),m.change.bind("want",id,1),content);plus.name="Plus";plus.disabled=selected>=int(m.stock[id])
		if id=="canteen":
			var states: Array=m.stock_states.get(id,[]);var next:=mini(selected,int(m.stock[id])-1)
			var water_amount: int=load("res://expedition/canteen_state.gd").servings({"water_servings":states[next] if next<states.size() else 0})
			var water:=Label.new();water.name="NextCanteenWater";water.text="下一件净水%d/5份" % water_amount;water.position=Vector2(34,34);water.add_theme_font_size_override("font_size",7);content.add_child(water)
	if visible_rows==0:
		var empty:=Label.new();empty.text="本次货物已售完";empty.add_theme_font_size_override("font_size",9);column.add_child(empty)
	scroll.get_v_scroll_bar().value_changed.connect(func(value):m.scrolls.want=int(value));scroll.set_deferred("scroll_vertical",int(m.scrolls.want))
	var left: float=m.Trade.offered_value(ui.arena.bag,m.offered,m.values(),m.needs,m.rules,m.active_slots())
	var right: float=m.Trade.wanted_value(m.wanted,m.values(),m.rules,m.stock_states)
	var quote: Dictionary=m.quote();var note: String="右键转移 · Ctrl单件 / Shift半堆 · 多付不找零"
	if m.notice=="交换完成，物品已放入背包。":note=m.notice
	elif not m.offered.is_empty() and not m.wanted.is_empty():note=("可以交换，返航后到平台取货。" if online else "可以交换，确认后物品放入背包。") if quote.ok else quote.reason
	elif m.notice.contains("不收") or m.notice.contains("放不下"):note=m.notice
	if m.inspected!="":
		var selected=text(ui,ui.Items.info(m.inspected).name,Vector2(12,195),8);selected.name="TradeInspectedName";ui.Items.paint_name(selected,m.inspected)
		var description=text(ui,ui.Items.info(m.inspected).description,Vector2(86,195),8,"b8c5ac");description.size=Vector2(366,14);description.clip_text=true
	else:
		var notice=text(ui,note,Vector2(12,195),8,"b8c5ac");notice.name="TradeNotice"
	line(ui,Rect2(12,213,440,1))
	for side in [0,1]:
		text(ui,"付出" if side==0 else "要价",Vector2(12,218+side*13),8,"a4b397")
		var bar:=ProgressBar.new();bar.name="OfferBar" if side==0 else "WantBar";bar.show_percentage=false;bar.mouse_filter=Control.MOUSE_FILTER_IGNORE;bar.max_value=maxf(1,maxf(left,right));bar.value=left if side==0 else right;bar.add_theme_stylebox_override("background",style("101c17",2));bar.add_theme_stylebox_override("fill",style("93ab77" if side==0 else "bda57c",2));bar.position=Vector2(38,222+side*13);ui.panel.add_child(bar);bar.size=Vector2(240,5)
	if online:
		var pick:=OptionButton.new();pick.name="DeliveryDrone";pick.position=Vector2(46,30);pick.size=Vector2(370,18);pick.add_theme_font_size_override("font_size",8);ui.panel.add_child(pick)
		var ids: Array=m.logistics.platforms.keys()
		if ids.is_empty():pick.add_item("请先建造平台、装配并充满无人机");pick.disabled=true
		for id in ids:
			pick.add_item(ui.arena.home_site.stations.get(id,{}).get("name",id)+" · "+("可配送" if m.logistics.ready_issue(id)=="" else m.logistics.ready_issue(id)))
			if id==m.platform_id:pick.select(ids.find(id))
		pick.item_selected.connect(func(index):m.platform_id=ids[index];ui.rebuild())
	var clear=button(ui,"清空",Rect2(294,220,54,26),func():m.clear();ui.rebuild());clear.name="ClearTrade"
	var confirm=button(ui,"确认交换",Rect2(356,220,96,26),m.commit);confirm.name="ConfirmTrade";confirm.disabled=not quote.ok or not m.available
	confirm.tooltip_text="确认后才交付，多付不找零" if quote.ok else quote.reason
