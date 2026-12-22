extends Node
const RULES=preload("res://expedition/data/container_gate_rules.json")
var arena
var active:=-1
func _ready():
	for entry in arena.containers:
		if entry.has("required_tool"):
			entry.unlocked=false;entry.tool_progress=0.0
		elif not entry.has("design_id") and RULES.data.targets.has(entry.name):
			entry.required_tool=RULES.data.targets[entry.name];entry.unlocked=false;entry.tool_progress=0.0
func locked(index: int) -> bool:
	return index>=0 and index<arena.containers.size() and arena.containers[index].has("required_tool") and not arena.containers[index].get("unlocked",false)
func accessible(index: int) -> bool:
	if arena.phase!="field" or index<0 or index>=arena.containers.size() or not arena.container_sprites[index].visible:return false
	var point: Vector2=arena.container_position(index)
	return arena.can_observe(point) and arena.player.position.distance_to(point)<=26 and arena.container_access_line(index)
func cancel():active=-1
func begin(index: int) -> bool:
	if not locked(index) or not accessible(index):return false
	if arena.map_elapsed>=arena.SEARCH_LIMIT:arena.message("搜索期已结束，不能再开启锁柜，请撤离");return false
	var entry: Dictionary=arena.containers[index];var tool: String=entry.required_tool
	if arena.bag.count(tool)<=0:arena.message("锁住了 · 背包需要"+arena.Items.info(tool).name);return false
	if arena.survival.energy<=0:arena.message("精力耗尽，不能使用工具；普通容器仍可搜索");return false
	if arena.attack_time>=0 or arena.hit_stun>0:return false
	arena.searching=-1;active=index
	arena.message("正在使用"+arena.Items.info(tool).name+" · 移动或受击中断，进度保留")
	return true
func tick(delta: float):
	if active<0 or arena.get_tree().paused:return
	var index:=active
	if not locked(index) or not accessible(index) or arena.map_elapsed>=arena.SEARCH_LIMIT or arena.attack_time>=0 or arena.hit_stun>0 or arena.player.velocity.length()>0.1:cancel();return
	var entry: Dictionary=arena.containers[index]
	if arena.bag.count(entry.required_tool)<=0:cancel();arena.message("工具已不在背包，开启暂停");return
	var duration: float=RULES.data.seconds;var energy: float=RULES.data.energy
	var energy_rate: float=energy/duration*arena.survival.energy_cost_scale()
	var actual:=minf(maxf(0,delta),duration-float(entry.tool_progress))
	if energy_rate>0:actual=minf(actual,maxf(0,arena.survival.energy)/energy_rate)
	if actual<=0.000001:cancel();arena.message("精力耗尽，工具开启暂停，进度保留");return
	arena.survival.energy=maxf(0,arena.survival.energy-actual*energy_rate)
	entry.tool_progress=minf(duration,float(entry.tool_progress)+actual)
	if entry.tool_progress>=duration-0.000001:
		entry.unlocked=true;entry.tool_progress=duration;entry.progress=entry.duration;cancel()
		arena.ui.page="storage";arena.ui.loot_container=index;arena.ui.menu_open=true;arena.ui.rebuild();arena.message("已开启，可取放物品；工具未消耗")
	elif arena.survival.energy<=0.000001:cancel();arena.message("精力耗尽，工具开启暂停，进度保留")
func describe(index: int) -> String:
	if not locked(index):return ""
	return ("剪锁链 · " if arena.containers[index].required_tool=="bolt_cutters" else "撬开 · ")+arena.containers[index].name

