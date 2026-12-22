extends RefCounted
const ContainerTypes = preload("res://expedition/school_container_types.gd")
# All map coordinates are world pixels. Geometry is a test layout, not final art.
static func room(name: String, rect: Rect2, doors: Array, color: String, kind: String = "class") -> Dictionary:
	return {"name":name,"rect":rect,"doors":doors,"color":Color(color),"kind":kind}

static func rooms(floor_index: int) -> Array:
	if floor_index == 0: return []
	var second := floor_index == 2
	return [
		room("201 自习室" if second else "101 教室",Rect2(72,72,360,264),[["S",240,72]],"5a665d"),
		room("电脑教室" if second else "教师办公室",Rect2(432,72,480,264),[["S",672,96]],"5d6772","office"),
		room("化学实验室" if second else "102 教室",Rect2(912,72,552,264),[["S",1248,96]],"706657","lab" if second else "class"),
		room("美术教室" if second else "维修间",Rect2(72,432,360,288),[["E",552,96]],"655f52","workshop"),
		room("图书阅览室" if second else "中庭大厅",Rect2(528,432,480,288),[["W",552,96],["E",552,96],["N",720,96],["S",720,96]],"595f50","library" if second else "atrium"),
		room("档案室" if second else "医务室",Rect2(1104,432,360,288),[["W",552,96]],"536b67","archive" if second else "clinic"),
		room("202 教室" if second else "103 教室",Rect2(72,816,480,168),[["N",240,96]],"5a665d"),
		room("二层门厅" if second else "入口门厅",Rect2(552,816,432,168),[["N",720,96]],"6c6352","lobby"),
		room("实验准备室" if second else "后勤储物间",Rect2(984,816,480,168),[["N",1248,96]],"655f52","store")]

static func furniture(floor_index: int) -> Array:
	if floor_index == 0: return []
	var result: Array = []
	for entry in rooms(floor_index):
		var r: Rect2 = entry.rect
		match entry.kind:
			"class":
				for y in [r.position.y+72,r.position.y+144]:
					if y+24 > r.end.y-24: continue
					for x in range(int(r.position.x)+48,int(r.end.x)-48,120): result.append({"rect":Rect2(x,y,48,24),"kind":"desk"})
			"office","lab":
				for x in range(int(r.position.x)+72,int(r.end.x)-72,144): result.append({"rect":Rect2(x,r.position.y+72,72,24),"kind":"bench"})
			"workshop": result.append({"rect":Rect2(144,480,144,24),"kind":"bench"}); result.append({"rect":Rect2(312,600,48,24),"kind":"shelf"})
			"lobby":
				if floor_index == 1: result.append({"rect":Rect2(600,900,72,12),"kind":"sign"})
			"atrium": result.append({"rect":Rect2(696,528,144,96),"kind":"planter"})
			"library":
				for y in [480,600]:
					for x in [600,792]: result.append({"rect":Rect2(x,y,144,24),"kind":"shelf"})
			"clinic":
				for y in [480,600]:
					for x in [1152,1296]: result.append({"rect":Rect2(x,y,72,24),"kind":"bed"})
			"archive":
				for y in [480,600]: result.append({"rect":Rect2(1176,y,168,24),"kind":"shelf"})
			"store":
				for x in [1056,1152]: result.append({"rect":Rect2(x,864,48,48),"kind":"crate"})
	return result

static func wall_segments(r: Rect2, side: String, gaps: Array) -> Array:
	var horizontal := side in ["N","S"]
	var first: float = r.position.x if horizontal else r.position.y
	var last: float = r.end.x if horizontal else r.end.y
	var line: float = (r.position.y if side == "N" else r.end.y-12) if horizontal else (r.position.x if side == "W" else r.end.x-12)
	var result: Array = []
	gaps.sort_custom(func(a,b): return a[1] < b[1])
	for gap in gaps:
		var next: float = gap[1]
		if next > first: result.append(Rect2(first,line,next-first,12) if horizontal else Rect2(line,first,12,next-first))
		first = float(gap[1]+gap[2])
	if first < last: result.append(Rect2(first,line,last-first,12) if horizontal else Rect2(line,first,12,last-first))
	return result

static func architectural_walls(floor_index: int) -> Array:
	if floor_index == 0: return [Rect2(264,96,360,216)]
	var result: Array = [Rect2(48,48,1440,12),Rect2(48,996,1440,12),Rect2(48,48,12,960),Rect2(1476,48,12,960)]
	for entry in rooms(floor_index):
		for side in ["N","S","W","E"]:
			var gaps: Array = []
			for gap in entry.doors:
				if gap[0] == side: gaps.append(gap)
			result.append_array(wall_segments(entry.rect,side,gaps))
	return result

static func walls(floor_index: int) -> Array:
	var result: Array = architectural_walls(floor_index)
	for entry in furniture(floor_index): result.append(entry.rect)
	return result

static func containers() -> Array:
	var specs = [
		[1,Vector2(360,288),"101 课桌抽屉",{"paper":6,"thread":2},[6,4]],
		[1,Vector2(840,288),"教师文件柜",{"paper":6,"parts":3,"wristwatch":1},[6,4]],
		[1,Vector2(1368,288),"102 学生柜",{"cloth":4,"ration":1},[6,4]],
		[1,Vector2(120,672),"维修材料柜",{"wood":12,"iron":8,"copper":4,"rubber":4,"plastic":4},[8,5]],
		[1,Vector2(360,672),"维修工具箱",{"parts":4,"axe":1,"crowbar":1,"bolt_cutters":1},[8,5]],
		[1,Vector2(1416,672),"医务药柜",{"bandage":3,"medicine":1,"antibiotics":1},[6,4]],
		[1,Vector2(480,936),"103 学生柜",{"thread":4,"cloth":4},[6,4]],
		[1,Vector2(1368,936),"后勤补给箱",{"can":3,"ration":1,"water":3,"wood":6,"raw_water":8,"potato":2,"cabbage":2},[8,5]],
		[2,Vector2(360,288),"201 课桌抽屉",{"paper":4,"thread":2},[6,4]],
		[2,Vector2(840,288),"电脑零件箱",{"electronics":4,"parts":3},[8,5]],
		[2,Vector2(1368,288),"实验材料柜",{"serum":1,"medicine":1,"iron":4,"seeds":2,"cabbage_seeds":2,"carrot_seeds":2,"fertilizer":1},[6,4]],
		[2,Vector2(120,672),"美术材料柜",{"cloth":4,"paper":4},[6,4]],
		[2,Vector2(936,672),"图书资料柜",{"paper":6,"thread":2,"commemorative_coin":2},[6,4]],
		[2,Vector2(1416,672),"档案保险柜",{"gold":2,"electronics":2,"camera":1},[6,4]],
		[2,Vector2(480,936),"202 学生柜",{"bandage":1,"ration":1},[6,4]],
		[2,Vector2(1368,936),"实验器材柜",{"parts":4,"iron":6,"charcoal":2,"clean_cloth":2},[8,5]]]
	var result: Array = []
	for spec in specs:
		var type: String = ContainerTypes.IDS[result.size()]
		result.append({"type":type,"floor":spec[0],"position":[spec[1].x,spec[1].y],"name":spec[2],"duration":3.0 if spec[0] == 1 else 5.0,"progress":0.0,"loot":spec[3].duplicate(),"capacity":spec[4]})
	return result

static func enemies() -> Array:
	return [
		[0,Vector2(216,288),false,"normal"],[0,Vector2(700,408),true,"normal"],
		[1,Vector2(336,264),false,"normal"], # 101
		[1,Vector2(648,384),true,"normal"], # corridor
		[1,Vector2(1200,192),false,"normal"], # 102
		[1,Vector2(840,216),false,"normal"], # office
		[1,Vector2(144,552),false,"normal"],[1,Vector2(240,648),false,"normal"],[1,Vector2(360,480),false,"brute"],
		[1,Vector2(1200,552),false,"normal"],[1,Vector2(1392,552),false,"swift"],
		[1,Vector2(1200,936),false,"normal"],[1,Vector2(1392,864),false,"normal"],
		[2,Vector2(240,264),false,"normal"], # 201
		[2,Vector2(528,240),false,"normal"],[2,Vector2(720,288),false,"normal"],[2,Vector2(840,216),false,"swift"],
		[2,Vector2(1008,240),false,"normal"],[2,Vector2(1152,288),false,"normal"],[2,Vector2(1392,216),false,"swift"],
		[2,Vector2(120,552),false,"normal"],[2,Vector2(960,648),false,"normal"],
		[2,Vector2(1176,552),false,"normal"],[2,Vector2(1392,552),false,"swift"],[2,Vector2(1320,648),false,"brute"],
		[2,Vector2(1200,936),false,"normal"],[2,Vector2(1392,864),false,"brute"],
		[2,Vector2(1104,768),true,"normal"]]
