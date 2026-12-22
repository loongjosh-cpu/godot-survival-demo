extends "res://prepare_advanced.gd"
func _initialize():
	var sources: Dictionary={}
	for id in ["crowbar","bolt_cutters","chain_seal"]:
		var source: String="res://expedition/art/home/"+id+"-source-v1.png";sources[source]=FileAccess.get_sha256(source)
		var target:=Vector2i(24,16) if id=="chain_seal" else Vector2i(28,84)
		var path: String="res://expedition/art/school/chain-seal-runtime-v1.png" if id=="chain_seal" else "res://expedition/art/icons/"+id+".png"
		fit(clean(Image.load_from_file(source)),target,path)
	var f:=FileAccess.open("res://expedition/art/home/field-tools-manifest-v1.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"sources":sources,"assets":records,"processing":"alpha .38; tight crop; proportional nearest; tools28x84body32x88canvas, chain24x16body28x20canvas","generations":3,"PixelSpriteCalls":0},"\t"));f.close();quit()
