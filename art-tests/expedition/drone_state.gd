extends RefCounted
const MODULES=["cargo_module","communication_module"]
static func state(entry: Dictionary) -> Dictionary:
	var value=entry.get("drone",{"charge_seconds":0.0,"modules":[]})
	return value.duplicate(true) if value is Dictionary else {}
static func valid(entry: Dictionary) -> bool:
	if entry.get("id","")!="drone":return true
	if entry.has("drone") and not entry.drone is Dictionary:return false
	var s=state(entry)
	if not s.get("modules") is Array or s.modules.size()>3:return false
	if not (s.get("charge_seconds") is float or s.get("charge_seconds") is int) or not is_finite(float(s.charge_seconds)) or s.charge_seconds<0 or s.charge_seconds>3600:return false
	for m in s.modules:
		if m not in MODULES:return false
	return s.modules.count("communication_module")<=1
