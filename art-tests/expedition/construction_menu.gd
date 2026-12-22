extends RefCounted
const BG := "18271f"
const TEXT := "e5e3cf"
const MUTED := "a3afa0"
static func style(color: String, radius:=3) -> StyleBoxFlat:
	var box:=StyleBoxFlat.new(); box.bg_color=Color(color); box.set_corner_radius_all(radius); box.set_content_margin_all(0); return box
static func words(ui, value: String, point: Vector2, width:=0, size:=9, color:=TEXT) -> Label:
	var label: Label=ui.label(value,point)
	label.add_theme_font_size_override("font_size",size); label.add_theme_color_override("font_color",Color(color))
	if width>0: label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; label.size.x=width
	return label
static func picture(ui,texture: Texture2D,rect: Rect2,id: String="") -> TextureRect:
	var image=TextureRect.new() if id=="" else load("res://expedition/item_name_picture.gd").new()
	if id!="": image.inventory_ui=ui; image.item_id=id; image.tooltip_text=ui.Items.info(id).name
	image.texture=texture; image.position=rect.position; image.size=rect.size
	image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; image.mouse_filter=Control.MOUSE_FILTER_IGNORE if id=="" else Control.MOUSE_FILTER_STOP
	ui.panel.add_child(image); image.size=rect.size; return image
static func describe(entry: Dictionary) -> String:
	match entry.get("kind","storage"):
		"drone_platform":return "制造/装配/充电与配送取货\n每台1架 · 平台供电50W"
		"network_station":return "无人机配送网络交易\n所有物品可交换 · 待机30W"
		"soundwall":return "室内隔音板 · 每面减袭击总量5%\n上限4面 · 不挡路/射线 · 不计存续资产"
		"flamer":return "前方2×2格 · 火区10伤害/秒\n喷6秒/冷却10秒 · 耗热值 · 会伤玩家"
		"workbench":return "独立原料6×6与制造队列\n成品入包，满包安全落地"
		"rain_collector":return "露天集雨1份/游戏小时\n独立4×4水格 · 手动滤芯过滤"
		"water_tank":return "独立6×6 · 仅存净水\n不共享 · 不自动抽水"
		"weather_station":return "待机50W · 未来7天天气/风/温度\n缺电保留最后一次预报"
		"hunting_trap":return "每日0点尝试捕获\n南围栏外 · 大小猎物均可捕获" if entry.get("large_capture",false) else "每日0点尝试捕获\n无诱饵 · 收取基础精力1"
		"butcher":return "加工13种猎物尸体\n产肉/皮/骨等 · 无额外能源"
		"treadmill":return "训练1游戏小时 · 基础精力15\n发电1000W · 每日一次\n完成后疲劳12小时，上限累计+100"
		"sofa":return "坐靠30游戏分钟 · 精力0\n精神基础+10 · 角色每日一次"
		"bed":return "每整小时恢复精力%d\n5现实秒/小时 · 可选择时长" % entry.sleep_restore
		"railgun":return "20伤害/发 · 0.75发/秒 · 10格\n开火200W / 待机50W\n360°索敌 · 不穿墙 · 断电停火"
		"barbed_wire":return "丧尸减速50% · 玩家不受影响\n不叠加 · 不挡通行与射线"
		"sandbag":return "耐久400 · 阻挡 · 门外可建\n无耗电 · 维修包修复"
		"turret":return "10伤害/秒 · 射程8格 · 360°索敌\n开火150W / 待机10W · 可建院门外\n墙与关门阻挡射击，断电停火"
		"planter":
			if entry.get("mushroom_only",false):return "2槽 · 永久遮光 · 只能种蘑菇\n48有效暗小时成熟 · 不可装灯"
			if entry.has("continuous_watts"): return "%d槽 · 耗电%dW\n摄氏温控与保温罩，生长速度+20%%" % [entry.slots,entry.continuous_watts]
			return "%d个种植槽位\n充足光照与水分时生长" % int(entry.slots)
		"cold_storage": return "%d格 · 耗电%dW\n通电腐败×0.2，断电恢复常速" % [entry.capacity[0]*entry.capacity[1],entry.continuous_watts]
		"kitchen": return "木炭供热 · 3热值/批\n成品自动入包，余量落地"
		"electric_kitchen": return "电力加工 · 100Wh/批\n缺电暂停，补电后保进度续作"
		"well": return "每次打出生水5份\n1游戏小时 · 精力8"
		"furnace": return "木材烧炭 · 无额外燃料\n成品自动入包，余量落地"
		"drying":return "蘑菇2→干菇1 · 后台1日\n投料精力2 · 无能源 · 单批"
		"pickling":return "腌菜/酸黄瓜 · 后台1日\n投料精力2 · 无能源 · 单批"
		"composter":return "变质食物3→肥料1 · 后台2日\n投料精力2 · 无需能源\n一台一批，不自动续批"
		"brewer":return "一台一批 · 自动发酵12小时\n投料精力2 · 无需能源\n同层近旁入包，否则落设施旁"
		"medical":return "药品/止痛药/兴奋剂制造\n待机20W · 作业100Wh/批"
		"distiller":return "发酵液2 → 酒精1\n木炭供热 · 每批3热值"
		"mill": return "加工小麦/甘蔗为面粉/糖\n人力操作，无燃料电费"
		"sewing": return "加工绳索、制作背包\n人力操作，无燃料电费"
		"power":
			if entry.power_type=="wind":return "有风发电500W · 无风停转\n只能露天部署 · 昼夜/阴雨可用"
			if entry.power_type=="generator": return "发电%dW · %.0f热值/小时\n木炭1份约%d游戏分钟" % [entry.watts,entry.heat_per_hour,roundi(600.0/entry.heat_per_hour)]
			return "日照充分时发电%dW\n室内及阴雨天不发电" % int(entry.watts) if entry.power_type=="solar" else "储电上限%dWh\n建成时为空，不生成电力" % int(entry.capacity_wh)
	return ("%d格 · 共享仓储\n家园制作可自动取料" if entry.shared else "%d格 · 独立仓储\n仅手动存取，不自动取料") % (entry.capacity[0]*entry.capacity[1])
static func affordable(ui, entry: Dictionary) -> bool:
	return (entry.get("kind","")!="soundwall" or ui.arena.construction.sound_count()<4) and ui.arena.construction.plan(entry).missing.is_empty()
static func render(ui) -> void:
	ui.panel.position=Vector2(12,10); ui.panel.size=Vector2(456,250)
	ui.panel.add_theme_stylebox_override("panel",style(BG,5))
	words(ui,"家园建造",Vector2(12,10),0,12)
	words(ui,"选择设施，再查看所需材料",Vector2(100,13),0,8,MUTED)
	ui.button("设施管理",Rect2(320,5,88,24),ui.arena.maintenance.open)
	var close: Button=ui.button("×",Rect2(418,5,26,24),ui.back)
	close.add_theme_stylebox_override("normal",StyleBoxEmpty.new()); close.tooltip_text="关闭 · Esc"
	words(ui,"分类",Vector2(12,36),0,8,MUTED)
	var definitions: Array=[]
	for entry in ui.arena.construction.definitions():
		if ui.construction_category=={"network_station":"能源","drone_platform":"加工","flamer":"防御","soundwall":"防御","workbench":"加工","rain_collector":"水源","water_tank":"水源","weather_station":"能源","storage":"仓储","cold_storage":"仓储","planter":"种植","kitchen":"烹饪","electric_kitchen":"烹饪","well":"水源","furnace":"加工","sewing":"加工","mill":"加工","medical":"加工","distiller":"加工","brewer":"加工","composter":"加工","drying":"加工","pickling":"加工","power":"能源","turret":"防御","sandbag":"防御","railgun":"防御","barbed_wire":"防御","bed":"休息","sofa":"休息","treadmill":"能源","hunting_trap":"加工","butcher":"加工"}[entry.get("kind","storage")]: definitions.append(entry)
	for index in range(8):
		var title: String=["仓储","种植","烹饪","水源","加工","能源","防御","休息"][index]
		var tab: Button=ui.button(title,Rect2(12,52+index*20,64,19),func(): ui.construction_category=title; ui.rebuild())
		tab.add_theme_stylebox_override("normal",style("465b42" if title==ui.construction_category else "22352a"))
		tab.add_theme_stylebox_override("hover",style("3b4e39")); tab.add_theme_font_size_override("font_size",10); tab.size=Vector2(64,19)
	words(ui,"G 建造\nEsc 返回",Vector2(12,218),0,8,MUTED)
	var selected: Dictionary={}
	for entry in definitions:
		if entry.id==ui.construction_selection: selected=entry
	if selected.is_empty(): selected=definitions[0]; ui.construction_selection=selected.id
	words(ui,"%s · %d项" % [ui.construction_category,definitions.size()],Vector2(92,36),0,8,MUTED)
	# Six cards fit at the initial logical resolution; overflow scrolls only the catalogue.
	var scroll:=ScrollContainer.new(); scroll.name="BuildCatalogue"; scroll.position=Vector2(92,51); scroll.size=Vector2(174,187)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED; ui.panel.add_child(scroll)
	var grid:=GridContainer.new(); grid.columns=2; grid.add_theme_constant_override("h_separation",8); grid.add_theme_constant_override("v_separation",6); scroll.add_child(grid)
	for entry in definitions:
		var card:=Button.new(); card.name="BuildCard_"+str(entry.id); card.custom_minimum_size=Vector2(78,58); card.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		card.add_theme_stylebox_override("normal",style("3d513b" if entry.id==selected.id else "223329"))
		card.add_theme_stylebox_override("hover",style("43573e")); card.add_theme_stylebox_override("pressed",style("536348")); card.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
		var unavailable: bool=not entry.enabled or not affordable(ui,entry)
		card.tooltip_text=entry.name+(" · 尚未开放" if not entry.enabled else " · 已达4面上限" if entry.get("kind","")=="soundwall" and ui.arena.construction.sound_count()>=4 else " · 材料不足" if unavailable else "")
		card.pressed.connect(func(): ui.construction_selection=entry.id; ui.rebuild()); grid.add_child(card)
		var image:=TextureRect.new(); image.texture=ui.arena.construction.art_texture(entry); image.position=Vector2(20,3); image.size=Vector2(38,33)
		image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; image.mouse_filter=Control.MOUSE_FILTER_IGNORE; card.add_child(image); image.size=Vector2(38,33)
		var title:=Label.new(); title.text=entry.name; title.position=Vector2(1,40); title.size=Vector2(76,12); title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; title.add_theme_font_size_override("font_size",8); title.mouse_filter=Control.MOUSE_FILTER_IGNORE; card.add_child(title)
		if unavailable:
			var grey:=ShaderMaterial.new(); grey.shader=load("res://expedition/unavailable.gdshader"); image.material=grey
			title.modulate=Color("8c958a")
	var entry: Dictionary=selected
	words(ui,entry.name,Vector2(280,36),0,11)
	picture(ui,ui.arena.construction.art_texture(entry),Rect2(280,60,48,47))
	words(ui,"占地 %d×%d\n%d分 · 精力%d" % [entry.footprint[0],entry.footprint[1],entry.minutes,entry.energy],Vector2(338,65),98,8,MUTED)
	var detail: String=describe(entry)
	var compact: bool=entry.inputs.size()>=3
	var description:=words(ui,detail.split("\n")[0] if compact else detail,Vector2(280,116),156,9)
	description.tooltip_text=detail; description.mouse_filter=Control.MOUSE_FILTER_STOP
	var start: int=154 if compact else 167; var spacing: int=13 if compact else 21; var icon_size: int=12 if compact else 16
	words(ui,"建造材料",Vector2(280,140 if compact else 153),0,8,MUTED)
	var sources: Array=ui.arena.construction.shared_sources(); sources.append({"grid":ui.arena.bag})
	var missing:=false; var row:=0
	for id in entry.inputs:
		var owned:=0
		for source in sources: owned+=source.grid.count(id)
		var need: int=entry.inputs[id]; missing=missing or owned<need
		picture(ui,ui.icon(id),Rect2(280,start+row*spacing,icon_size,icon_size),id)
		ui.Items.paint_name(words(ui,ui.Items.info(id).name,Vector2(301,start+1+row*spacing),0,8),id)
		var amount:=words(ui,"%d / %d" % [owned,need],Vector2(378,start+1+row*spacing),0,8 if compact else 9,"d99a80" if owned<need else "b4c98e")
		amount.tooltip_text="拥有%d，需求%d（共享仓储与背包）" % [owned,need]
		row+=1
	var status: String="材料齐全 · 放置时才扣除"
	if missing: status="材料不足 · 可先预览位置"
	if not entry.enabled: status="尚未开放"; words(ui,"高级容器规则仍为草案\n此设施暂未开放",Vector2(280,166),156,8,MUTED).tooltip_text=entry.reason
	words(ui,status,Vector2(280,209),0,8,MUTED)
	var place: Button=ui.button("预览选址" if missing else "开始选址",Rect2(280,225,156,21),ui.arena.construction.choose.bind(entry.id))
	place.name="BeginPlacement"; place.disabled=not entry.enabled
	place.add_theme_font_size_override("font_size",10); place.add_theme_stylebox_override("normal",style("a99f6e")); place.add_theme_color_override("font_color",Color("1a281f"))
	place.add_theme_stylebox_override("hover",style("c0b780")); place.add_theme_stylebox_override("pressed",style("8e8c60"))

	place.size=Vector2(156,21)
