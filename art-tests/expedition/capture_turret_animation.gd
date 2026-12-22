extends "res://expedition/capture_turret.gd"
func verify():
	await setup();make("small_battery",Vector2(600,1080));arena.power.charge=500
	var id:=make("automatic_turret",Vector2(1008,1080));var station: Dictionary=arena.home_site.stations[id]
	arena.player.position=Vector2(960,1104);arena.camera.zoom=Vector2(1.5,1.5);start_first()
	var raid=arena.raids;var actor=raid.actors[0];raid.actors[1].position=Vector2(1400,1400)
	var names: Array=["right","down","left","up"];var dirs: Array=[Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]
	for i in range(4):
		actor.health=100;actor.position=station.foot.get_center()+dirs[i]*84;actor.render_step(false)
		raid.turrets[id].target=null;raid.turrets[id].cooldown=0;raid.prepare_turrets();arena.power.dispatch(arena.world_time)
		raid.advance_turrets(0.01)
		check(raid.turrets[id].flash>0 and raid.turrets[id].recoil==1,"actual shot starts muzzle flash and recoil "+names[i])
		await shot("turret-animated-"+names[i])
		raid.advance_turrets(0.1)
		check(raid.turrets[id].flash==0 and raid.turrets[id].recoil>0 and raid.turrets[id].recoil<1,"flash ends before barrel recovery "+names[i])
		raid.advance_turrets(0.1)
		check(raid.turrets[id].recoil==0,"barrel returns without shifting base "+names[i])
	var state: Dictionary=raid.turrets[id];var visual=state.visual
	var previous_angle: float=visual.aim;var previous_health: float=actor.health
	actor.position=station.foot.get_center()+Vector2(84,0);raid.advance_turrets(0.02)
	check(visual.aim!=previous_angle and actor.health==previous_health,"tracking interpolates during cooldown without delaying or adding shots")
	check(visual.head_transform().origin.distance_to(visual.PIVOT)<0.001,"recovered head remains on fixed mount while tracking")
	var angle: float=visual.aim;var health: float=actor.health
	paused=true;raid.advance(36)
	check(visual.aim==angle and actor.health==health,"pause freezes presentation and combat together")
	paused=false;arena.power.charge=0;arena.power.dispatch(arena.world_time);actor.position+=Vector2(80,0)
	raid.advance_turrets(1);check(visual.aim==angle and not visual.powered and visual.flash==0,"unpowered turret stops tracking and flash")
	await shot("turret-animated-unpowered")
	arena.home_durability.hit(id,150);check(not station.sprite.visible,"destroyed turret hides animation with station")
	arena.free();paused=false;await process_frame;print("TURRET ANIMATION: ",checks," checks; failed=",failed);quit(1 if failed else 0)
