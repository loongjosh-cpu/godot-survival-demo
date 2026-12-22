extends RefCounted
var heat := 0.0
var charge := 0.0
var capacity := 0.0
var generators: Array = []
var devices: Array = []
var solar_watts := 0.0
var sunny := true
var consumed_wh := 0.0
var produced_wh := 0.0

func add_charcoal(count: int) -> void:
	if count > 0: heat += count*10.0

func advance(seconds: float, world_time: float) -> void:
	var left := maxf(0,seconds)
	while left > 0.000001:
		var hour := fmod(world_time,86400)/3600.0
		var daylight := hour >= 6 and hour < 18
		var next_boundary := (18*3600 if daylight else (6*3600 if hour < 6 else 30*3600))-fmod(world_time,86400)
		var step := minf(left,next_boundary)
		var supply := solar_watts if daylight and sunny else 0.0
		var burn_rate := 0.0
		for generator in generators:
			if generator.get("enabled",false): supply += float(generator.watts); burn_rate += float(generator.watts)/200.0
		if burn_rate > 0 and heat > 0: step = minf(step,heat/burn_rate*3600.0)
		elif burn_rate > 0:
			for generator in generators:
				if generator.get("enabled",false): supply -= float(generator.watts)
			burn_rate = 0
		var demand := 0.0
		for device in devices:
			if device.get("enabled",false): demand += float(device.watts)
		# Split at battery exhaustion. After that, priority order decides supply.
		if demand > supply and charge > 0: step = minf(step,charge/(demand-supply)*3600.0)
		var served := 0.0
		for device in devices:
			device.powered = false
			if not device.get("enabled",false): continue
			if charge > 0 or served+float(device.watts) <= supply+0.00001:
				device.powered = true; served += float(device.watts)
		var produced := supply*step/3600.0
		var consumed := served*step/3600.0
		charge = clampf(charge+produced-consumed,0,capacity)
		heat = maxf(0,heat-burn_rate*step/3600.0)
		produced_wh += produced; consumed_wh += consumed
		world_time += step; left -= step
