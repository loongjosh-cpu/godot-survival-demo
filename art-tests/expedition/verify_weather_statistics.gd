extends SceneTree
func _initialize():
	var model=load("res://systems/home_weather.gd").new(4458);var counts: Dictionary={"clear":0,"cloudy":0,"rain":0,"wind":0};var joint: Dictionary={"clear":0,"cloudy":0,"rain":0}
	for i in range(10000):
		var sample: Dictionary=model.at(i*21600);counts[sample.kind]+=1
		if sample.wind:counts.wind+=1;joint[sample.kind]+=1
	print("WEATHER DISTRIBUTION: ",counts," joint=",joint)
	var good: bool=abs(counts.clear/10000.0-.5)<.025 and abs(counts.cloudy/10000.0-.3)<.025 and abs(counts.rain/10000.0-.2)<.025 and abs(counts.wind/10000.0-.5)<.025
	for kind in joint:good=good and abs(joint[kind]/float(counts[kind])-.5)<.04
	print("WEATHER DISTRIBUTION PASS: ",good);quit(0 if good else 1)
