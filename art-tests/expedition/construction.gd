extends Node2D
const Bag = preload("res://expedition/bag.gd")
const Items = preload("res://expedition/items.gd")
const EXTRA = preload("res://expedition/data/homestead_builds.json")
const DATA = preload("res://expedition/data/storage_builds.json")
const CELL := 24
var arena
var placing := ""
var preview := Vector2.ZERO
var pointer_canvas := Vector2.ZERO
var preview_valid := false
var preview_signature := ""
var issue := ""
var serial := 0
var projects: Dictionary = {}
var selected_storage := "storage"

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_ALWAYS
func home(): return arena.home_site
func spec(id: String) -> Dictionary:
	for entry in definitions():
		if entry.id==id: return entry
	return {}
func sound_count(ignore: String="") -> int:
	var total:=0
	for id in home().stations:
		var station: Dictionary=home().stations[id]
		if id==ignore or station.get("destroyed",false) or station.get("refund",false):continue
		var kind: String=projects[id].spec.kind if projects.has(id) else station.get("kind","")
		if kind=="soundwall":total+=1
	return total
func definitions() -> Array:
	var all: Array=DATA.data.duplicate(true); all.append_array(EXTRA.data); return all
func bounds(entry: Dictionary, point: Vector2) -> Rect2:
	return Rect2(point,Vector2(entry.footprint[0],entry.footprint[1])*CELL)
var art_cache: Dictionary={}
func art_texture(entry: Dictionary) -> Texture2D:
	# Catalogue thumbnails retain their original tight crop, independent of open-door world canvas.
	if not art_cache.has(entry.art):
		var raw: Texture2D=load(entry.get("preview_art",entry.art))
		var atlas:=AtlasTexture.new(); atlas.atlas=raw; atlas.region=Rect2(raw.get_image().get_used_rect()); art_cache[entry.art]=atlas
	return art_cache[entry.art]
func visual_size(entry: Dictionary, rect: Rect2) -> Vector2:
	var maximum:=Vector2(maxf(rect.size.x,32),maxf(rect.size.y,32)+24)
	return home().Grounding.fitted(entry.art,home().Grounding.limit(entry.art,maximum))
func snap_point(point: Vector2) -> Vector2: return (point/float(CELL)).floor()*CELL
func shared_sources() -> Array:
	var sources: Array=[]
	if not home().stations.storage.get("destroyed",false): sources.append({"grid":arena.grid_for_store(),"label":"共享材料柜"})
	for entry in home().stations.values():
		if entry.get("enabled",true) and entry.get("shared",false) and not entry.get("maintenance",false) and entry.has("grid"):
			sources.append({"grid":entry.grid,"label":entry.name})
	return sources
func plan(entry: Dictionary) -> Dictionary:
	var sources=shared_sources(); sources.append({"grid":arena.bag,"label":"背包"})
	var lines: Array=[]; var missing: Array[String]=[]
	for id in entry.inputs:
		var remaining: int=entry.inputs[id]
		for source in sources:
			var owned: int=source.grid.count(id)
			if id=="filter_module" and entry.get("id","")=="rain_collector":
				owned=0
				for record in source.grid.entries:
					if record.id==id and Bag.Filter.uses(record)==10:owned+=int(record.quantity)
			var amount := mini(remaining,owned)
			if amount>0: lines.append({"grid":source.grid,"id":id,"quantity":amount,"label":source.label})
			remaining-=amount
		if remaining>0: missing.append("%s ×%d" % [Items.info(id).get("name",id),remaining])
	return {"lines":lines,"missing":missing}
func placement_issue(entry: Dictionary, point: Vector2,ignore_id: String="",floor_index: int=-99) -> String:
	if floor_index==-99:floor_index=home().level
	if arena.phase!="home": return "只能在家园建造"
	if not entry.get("enabled",true): return entry.get("reason","该设施尚未开放")
	var rect=bounds(entry,point)
	if entry.get("large_capture",false):
		if floor_index!=0 or not is_equal_approx(point.y,1464.0) or rect.position.x<456 or rect.end.x>1224 or rect.intersects(Rect2(792,1440,168,48)):
			return "大型夹仅限南围栏外第一排，避开院门通道"
	if entry.get("kind","")=="soundwall":
		if sound_count(ignore_id)>=4:return "隔音板最多4面（含在建）"
		if not home().HOUSE.grow(-12).encloses(rect) or (floor_index==1 and rect.intersects(home().BALCONY)):return "隔音板需要放在房屋室内"
	if entry.get("kind","")=="well" and (floor_index!=0 or rect.intersects(home().HOUSE)): return "水井需建在一楼院子地面"
	if entry.get("outdoor_only",false):
		var outdoors: bool=(floor_index==0 and home().COMPOUND.encloses(rect) and not rect.intersects(home().HOUSE)) or (floor_index==1 and home().BALCONY.encloses(rect))
		if not outdoors:return "需要完整放在露天院子或阳台"
	var allowed: Rect2=home().COMPOUND.grow(-12) if floor_index==0 else home().HOUSE.grow(-12)
	var indoors: bool=home().HOUSE.grow(-12).encloses(rect)
	var valid_zone: bool=allowed.encloses(rect) or indoors
	if floor_index==0 and (entry.get("large_capture",false) or entry.get("kind","") in ["flamer","turret","railgun","sandbag","barbed_wire"]):valid_zone=valid_zone or home().DEFENSE_AREA.grow(-12).encloses(rect)
	if not valid_zone: return "超出可建造区域"
	if floor_index==0 and rect.intersects(home().HOUSE) and not home().HOUSE.grow(-12).encloses(rect): return "不能跨越房屋边界"
	if floor_index==home().level and rect.grow(10).has_point(arena.player.position): return "不能占据角色位置"
	for station in home().stations.values():
		if station.id==ignore_id:continue
		if station.floor==floor_index and station.get("kind","") in ["soundwall","barbed_wire"] and station.get("enabled",true) and rect.grow(2).intersects(station.foot):return "与已有设施占地重叠"
	for obstacle in home().geometry_for(floor_index,ignore_id):
		if rect.grow(2).intersects(obstacle): return "与墙体或设施重叠"
	# Protect doorways, stairs and station access with the same 24px navigation grid.
	var navigation := AStarGrid2D.new()
	navigation.region=Rect2i(Vector2i.ZERO,home().SIZE/CELL)
	navigation.cell_size=Vector2.ONE*CELL; navigation.offset=Vector2.ONE*CELL/2
	navigation.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	navigation.update()
	var obstacles: Array=home().geometry_for(floor_index,ignore_id); obstacles.append(rect)
	for x in range(navigation.region.size.x):
		for y in range(navigation.region.size.y):
			for obstacle in obstacles:
				if obstacle.grow(7).has_point(Vector2(x*CELL+12,y*CELL+12)):
					navigation.set_point_solid(Vector2i(x,y)); break
	var origin: Vector2=arena.player.position if floor_index==home().level else home().ARRIVAL
	if floor_index!=home().level:
		for portal in home().stations.values():
			if portal.get("to",-99)==floor_index:origin=portal.arrival;break
	var start:=Vector2i(origin/float(CELL))
	if navigation.is_point_solid(start): return "角色附近空间不足"
	var targets: Array=[rect]
	for station in home().stations.values():
		if station.id==ignore_id:continue
		if station.floor==floor_index and station.get("enabled",true): targets.append(station.foot)
	# The house entrance must remain traversable even on a floor without a gate station.
	if floor_index==0: targets.append(Rect2(864,960,24,24))
	for target in targets:
		var reachable:=false
		for offset in [Vector2(0,24),Vector2(0,-24),Vector2(24,0),Vector2(-24,0)]:
			var at: Vector2=target.get_center()+offset*(Vector2(target.size)/48.0+Vector2.ONE)
			var end:=Vector2i(at/float(CELL))
			if navigation.region.has_point(end) and not navigation.is_point_solid(end) and not navigation.get_id_path(start,end).is_empty(): reachable=true; break
		if not reachable: return "会堵住设施、入口或楼梯通路"
	return ""
func open_catalog() -> void:
	if arena.phase!="home" or arena.ui.has_open_workbench() or arena.sleeping: return
	arena.stop_leisure()
	if arena.maintenance!=null:arena.maintenance.selecting=""
	placing=""; arena.cancel_command(); arena.ui.page="construction"; arena.ui.menu_open=true; arena.ui.rebuild()
func choose(id: String) -> void:
	if not arena.labor_allowed(true):return
	var entry=spec(id)
	if not entry.get("enabled",true): arena.message(entry.reason); return
	placing=id; issue=""; preview_signature=""; pointer_canvas=get_global_transform_with_canvas()*arena.get_global_mouse_position(); preview=snap_point(arena.get_global_mouse_position()); arena.ui.menu_open=false; arena.ui.rebuild()
	arena.message("左键选址 · 绿色可选址 · Esc取消选址")
func begin(id: String, point: Vector2) -> bool:
	if not arena.labor_allowed(true):return false
	var entry=spec(id); point=snap_point(point); issue=placement_issue(entry,point)
	if issue!="": arena.message(issue); return false
	if arena.survival.energy<=0 or arena.health<=20 or not arena.survival.can_accelerate(): issue="身体状态不允许施工，先休息或补给"; arena.message(issue); return false
	var materials=plan(entry)
	if not materials.missing.is_empty(): issue="缺少："+"、".join(materials.missing); arena.message(issue); return false
	for line in materials.lines:
		if line.id=="filter_module" and id=="rain_collector":
			var remaining: int=line.quantity
			for i in range(line.grid.entries.size()-1,-1,-1):
				if line.grid.entries[i].id==line.id and Bag.Filter.uses(line.grid.entries[i])==10:
					var count: int=mini(remaining,int(line.grid.entries[i].quantity));line.grid.remove(i,count);remaining-=count
					if remaining==0:break
		else:arena.ui.workbench.consume(line.grid,line.id,line.quantity)
	arena.sync_store(-1)
	serial+=1; var station_id:="build_"+str(serial); var rect=bounds(entry,point)
	home().current_root=home().levels[home().level]
	var position:=Vector2(rect.get_center().x,rect.end.y)
	var size:=visual_size(entry,rect)
	home().add_station(station_id,"施工："+str(entry.name),position,rect,entry.art,size,home().level)
	home().stations[station_id].build_site=true
	home().stations[station_id].sprite.modulate=Color(0.65,0.8,0.65,0.5)
	var before: int=home().bodies.size(); home().add_body(rect,home().level)
	home().stations[station_id].body=home().bodies[before]
	projects[station_id]={"spec":entry.duplicate(true),"sources":materials.lines,"progress":0.0,"state":"working"}
	placing=""; home().refresh(); arena.message("材料已押在工地 · 靠近静止长按E施工，松手暂停；左键工地可取消")
	return true
func nearest_project() -> String:
	var id: String=home().nearest()
	return id if projects.has(id) else ""
func advance(delta: float) -> float:
	if placing!="" or arena.phase!="home" or arena.ui.menu_open or arena.ui.has_open_workbench() or get_tree().paused or arena.sleeping or arena.health<=20 or arena.player.velocity.length()>0.1 or not Input.is_physical_key_pressed(KEY_E): return 0
	var id:=nearest_project()
	return advance_project(id,delta) if id!="" else 0.0
func advance_project(id: String, delta: float) -> float:
	if not arena.labor_allowed():return 0
	if not projects.has(id) or get_tree().paused or arena.phase!="home" or not home().accessible(id) or arena.survival.energy<=0 or arena.health<=20 or not arena.survival.can_accelerate(): return 0
	var project: Dictionary=projects[id]; var entry: Dictionary=project.spec
	var duration:=minf(float(entry.minutes)/2,15)
	var seconds:=minf(maxf(delta,0),(1-float(project.progress))*duration)/duration*float(entry.minutes)*60
	var rate:=float(entry.energy)/(float(entry.minutes)/60)
	if arena.survival.food_left>0: seconds=minf(seconds,arena.survival.food_left)
	seconds=minf(seconds,arena.survival.energy/(rate*arena.survival.energy_cost_scale())*3600)
	var actual: float=arena.advance_calendar(seconds,false,rate,true)
	project.progress+=actual/(float(entry.minutes)*60)
	if project.progress>=0.999999: finish(id)
	return actual
func finish(id: String) -> void:
	var entry: Dictionary=projects[id].spec; var station: Dictionary=home().stations[id]
	station.erase("build_site"); station.name=entry.name; station.label.text=entry.name
	station.sprite.modulate=Color.WHITE; station.build_spec=entry.duplicate(true);station.player_built=true
	if entry.get("kind","storage")=="storage":
		station.grid=Bag.new(entry.capacity[0],entry.capacity[1]); station.shared=entry.shared
	else: arena.homestead.on_built(id,entry)
	projects.erase(id)
	if arena.home_durability!=null:arena.home_durability.sync()
	arena.message(entry.name+"建成 · 丧尸减速50%，玩家不受影响" if entry.get("kind","")=="barbed_wire" else entry.name+"建成 · 自动阻挡丧尸，可用维修包维修" if entry.get("kind","")=="sandbag" else entry.name+"建成 · 靠近按E使用")
func cancel(id: String) -> bool:
	if not projects.has(id): return false
	var station: Dictionary=home().stations[id]; var leftovers: Dictionary={}
	for line in projects[id].sources:
		var remainder: int=refund_to_source(line)
		if remainder>0: leftovers[line.id]=int(leftovers.get(line.id,0))+remainder
	arena.sync_store(-1)
	projects.erase(id)
	if leftovers.is_empty(): remove_station(id)
	else:
		var slots:=0
		for item in leftovers: slots+=ceili(float(leftovers[item])/Items.info(item).stack)
		station.grid=Bag.new(mini(6,slots),ceili(float(slots)/mini(6,slots)))
		for item in leftovers:
			var remainder: int=station.grid.add(item,leftovers[item]);assert(remainder==0)
		station.erase("build_site"); station.refund=true; station.shared=false
		station.name="施工退款包"; station.label.text=station.name; station.sprite.modulate=Color.WHITE
	home().refresh(); arena.message("施工取消：原来源已退款，溢出留工地退款包；时间与精力不退")
	return true
func remove_station(id: String) -> void:
	var station: Dictionary=home().stations[id]
	station.sprite.queue_free(); station.label.queue_free()
	station.body.collision_layer=0; home().bodies.erase(station.body); station.body.queue_free()
	home().stations.erase(id)
func current_grid():
	return arena.grid_for_store() if selected_storage=="storage" else home().stations.get(selected_storage,{}).get("grid")
func readonly() -> bool: return home().stations.get(selected_storage,{}).get("refund",false)
func handle_input(event: InputEvent) -> bool:
	if arena.phase!="home" or arena.ui.menu_open or arena.ui.settings.opened: return false
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode==KEY_G: open_catalog(); return true
		if event.physical_keycode==KEY_E and nearest_project()!="": arena.message("静止长按E施工 · 左键工地管理"); return true
	if placing!="" and event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_LEFT: begin(placing,get_global_transform_with_canvas().affine_inverse()*event.position); return true
		if event.button_index==MOUSE_BUTTON_RIGHT: placing=""; return true
	return false
func _input(event: InputEvent) -> void:
	if placing!="" and not arena.ui.menu_open and not arena.ui.settings.opened and event is InputEventMouseMotion:
		pointer_canvas=event.position
func _process(_delta: float) -> void:
	if placing!="" and not arena.ui.menu_open and not arena.ui.settings.opened:
		preview=snap_point(get_global_transform_with_canvas().affine_inverse()*pointer_canvas)
		var signature: String="%s:%s:%s:%s:%s" % [placing,preview,Vector2i(arena.player.position/24),home().level,home().stations.size()]
		if signature!=preview_signature:
			preview_signature=signature; issue=placement_issue(spec(placing),preview); preview_valid=issue==""
	queue_redraw()
func _draw() -> void:
	if arena.phase!="home" or arena.ui.menu_open or arena.ui.settings.opened: return
	if placing!="" and not arena.ui.menu_open:
		var entry=spec(placing); var rect=bounds(entry,preview)
		if entry.get("large_capture",false) and home().level==0:
			for x in range(456,1224,24):
				var band:=Rect2(x,1464,24,24)
				if not band.intersects(Rect2(792,1440,168,48)):draw_rect(band,Color(0.4,0.8,0.5,0.2))
		var valid:=preview_valid
		var maximum: Vector2=home().Grounding.limit(entry.art,Vector2(maxf(rect.size.x,32),maxf(rect.size.y,32)+24))
		draw_texture_rect(home().Grounding.texture(entry.art),home().Grounding.placement_rect(entry.art,Vector2(rect.get_center().x,rect.end.y),maximum),false,Color(1,1,1,0.45))
		draw_rect(rect,Color(0.4,0.8,0.5,0.4) if valid else Color(0.9,0.25,0.2,0.5))
		draw_rect(rect,Color("9fc88b") if valid else Color("e96757"),false,1)
	for id in projects:
		var station: Dictionary=home().stations[id]
		if station.floor!=home().level: continue
		var point: Vector2=station.position+Vector2(-24,40)
		draw_rect(Rect2(point,Vector2(48,4)),Color("172520"))
		draw_rect(Rect2(point,Vector2(48*projects[id].progress,4)),Color("b8bb7a"))

func source_available(grid) -> bool:
	if grid==arena.bag:return true
	if grid==arena.grid_for_store():return not home().stations.storage.get("destroyed",false)
	for station in home().stations.values():
		if station.get("enabled",true) and station.get("grid")==grid:return true
	return false
func refund_to_source(line: Dictionary) -> int:
	return line.grid.add(line.id,line.quantity) if source_available(line.grid) else int(line.quantity)
