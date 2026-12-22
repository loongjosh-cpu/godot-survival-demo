extends RefCounted
# Combat ledger only. Scene owns rendering, navigation, inventory spills and power removal.
const RULES=preload("res://expedition/data/home_defense_rules.json")
var assets: Dictionary={}
var destroyed: Array[String]=[]
var sanity_due:=0.0
var settled:=false
var live:=false
func register(id: String,category: String,completed:=true,health: float=-1,fixed:=false) -> bool:
	if assets.has(id) or not RULES.data.durability.has(category):return false
	var maximum: float=RULES.data.durability[category]
	assets[id]={"category":category,"maximum":maximum,"health":maximum if health<0 else clampf(health,0,maximum),"completed":completed,"fixed":fixed}
	return true
func internal_count() -> int:
	var count:=0
	for item in assets.values():
		if item.completed and item.health>0 and item.category in RULES.data.internal_categories:count+=1
	return count
func may_demolish(id: String) -> bool:
	if live or not assets.has(id) or assets[id].fixed:return false
	var item: Dictionary=assets[id]
	return not (item.completed and item.health>0 and item.category in RULES.data.internal_categories and internal_count()<=1)
func begin() -> void:
	destroyed.clear();sanity_due=0;settled=false;live=true
func damage(id: String,amount: float) -> Dictionary:
	if not live or settled or not assets.has(id) or amount<=0:return {"applied":0.0,"destroyed":false,"defeated":false}
	var item: Dictionary=assets[id]
	if not item.completed or item.health<=0:return {"applied":0.0,"destroyed":false,"defeated":false}
	var actual:=minf(amount,item.health);item.health-=actual
	var broken: bool=item.health<=0
	if broken:
		destroyed.append(id);sanity_due+=float(RULES.data.sanity_per_destroyed_facility)
	return {"applied":actual,"destroyed":broken,"defeated":broken and internal_count()==0}
func resolve(player_alive: bool,all_batches: bool,alive: int,elapsed: float) -> Dictionary:
	if settled or not live:return {}
	var defeated: bool=not player_alive or internal_count()==0
	var cleared: bool=all_batches and alive==0
	if not defeated and not cleared and elapsed<360:return {}
	settled=true;live=false;sanity_due+=float(RULES.data.sanity_per_raid)
	var damaged: Array[String]=[]
	for id in assets:
		if assets[id].completed and assets[id].health>0 and assets[id].health<assets[id].maximum:damaged.append(id)
	return {"outcome":"defeated" if defeated else ("cleared" if cleared else "held"),"destroyed":destroyed.duplicate(),"damaged":damaged,"sanity_loss":sanity_due,"withdraw_survivors":not defeated and not cleared}
