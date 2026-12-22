extends "res://prepare_advanced.gd"
func _initialize():
	var sources: Dictionary={}
	for id in ["wristwatch","commemorative_coin","camera","merchant_stall"]:
		var source: String="res://expedition/art/home/"+id+"-source-v1.png";sources[source]=FileAccess.get_sha256(source)
		var target:=Vector2i(64,50) if id=="merchant_stall" else Vector2i(28,28)
		var path: String="res://expedition/art/home/merchant-stall-runtime-v1.png" if id=="merchant_stall" else "res://expedition/art/icons/"+id+".png"
		fit(clean(Image.load_from_file(source)),target,path)
	var file:=FileAccess.open("res://expedition/art/home/trade-manifest-v1.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"sources":sources,"assets":records,"processing":"alpha .38; tight crop proportional nearest; 28px item body32canvas; stall64x50 body68x54canvas","generations":4,"PixelSpriteCalls":0},"\t"));file.close();quit()
