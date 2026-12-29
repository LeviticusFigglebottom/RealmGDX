extends SceneTree
## The Flagon of the town itself (FlagonDoor.own_hall; lane people, 29 December).
##   FH1  a journey begun with the switch on is marked, and keeps the mark through a save; one begun with it off is not
##   FH2  he walks through the open door and stands in the hall, in the same valley: no other scene, no card, no "Enter"
##   FH3  a bed is asked for at the bar, not at the door; on the first visit by day the bed is not offered before Marta's word
##   FH4  PLANTED: without the mark (a journey from before) the door leads into the old room as it did
##   godot --headless --path game --script res://tests/playtest3/test_flagon_own_hall.gd

const LJ := preload("res://tests/life/life_journey.gd")

var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	if not good:
		fails += 1
	print("%s %s %s  [%s]" % ["PASS" if good else "FAIL", id, what, detail])


func _run() -> void:
	FlagonDoor.new_journeys_get_the_hall = true
	var j: Dictionary = await LJ.begin(self, "own_hall")
	FlagonDoor.new_journeys_get_the_hall = false
	var plain := {}
	FlagonDoor.begin(plain)
	var v: LivingValley = j.get("v")
	if not bool(j.ok):
		ok("FH1", false, "the journey opens", j.get("error"))
		quit(1)
		return
	for _i in 20:
		await physics_frame
	var door := FlagonDoor.of(v)
	ok("FH1", door.own_hall() and plain.is_empty(), "marked with the switch on, not with it off", [v.session.journey.get(FlagonDoor.HALL_KEY), plain])
	var path := String(j["tmp"]).path_join("own_hall.rlmsav")
	var saved := v.session.save_valley(path, {}, {})
	v.session.journey.erase(FlagonDoor.HALL_KEY)
	var back := v.session.load_valley(path)
	ok("FH1", bool(saved.get("ok", false)) and bool(back.get("ok", false)) and door.own_hall(), "the mark comes back with the save", [saved.get("error", ""), back.get("error", "")])
	var e := door.entry()
	var d: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	var world_before := v.get_instance_id()
	LJ.stand(v, d + od * 2.5, d)
	await physics_frame
	ok("FH2", not door.on_step(v.player_actor.global_position) and not door.on_step(d) and FlagonDoor.prompt_for(v, d) == "", "no 'Enter' at the door", FlagonDoor.prompt_for(v, d))
	var to: Vector3 = d - od * 2.0
	for _i in 200:                       # his own feet: the way in is walked, against the hall's own walls and floor
		var p := v.player_actor.global_position
		var way := Vector3(to.x - p.x, 0.0, to.z - p.z)
		if way.length() < 0.3:
			break
		v.player_actor.velocity = way.normalized() * 2.4 + Vector3.DOWN
		v.player_actor.move_and_slide()
		await physics_frame
	for _i in 10:
		await process_frame
	var here := v.player_actor.global_position
	var launcher: RealmLauncher = j["launcher"]
	ok("FH2", bool(v.world.landscape.call(&"in_tavern", here)) and is_instance_valid(v) and launcher.active_world == v and v.get_instance_id() == world_before and door.last_enter.is_empty(),
		"he stands in the hall, in the same valley", [here - (e["room_center"] as Vector3), door.last_enter])
	var bar := door.rest_point(Vector3.ZERO)
	ok("FH3", bool(v.world.landscape.call(&"in_tavern", bar)) and bar.distance_to(d) > 3.0, "the bed is asked for inside, at the bar", bar - (e["room_center"] as Vector3))
	FlagonDoor.one_verb = true
	var line := ValleyOrientation.of(v).line()
	if door.first_visit():
		ok("FH3", String(v.legacy_use(bar).get("act", "")) != "rest", "on the first visit by day Marta has the first word", v.legacy_use(bar))
	else:
		print("OPEN FH3 not a first visit here", line.status(0) if line != null else "no line")
	FlagonDoor.one_verb = false
	ok("FH3", String(v.legacy_use(bar).get("act", "")) == "rest" and String(v.legacy_use(d + od * 1.0).get("act", "")) != "rest", "afterwards the bed is there, and not on the door's step", [v.legacy_use(bar), v.legacy_use(d + od)])
	v.session.journey.erase(FlagonDoor.HALL_KEY)
	ok("FH4", door.on_step(d) and door.rest_point(Vector3.ZERO).distance_to(d) < 0.1, "PLANTED: a journey from before has its door as it was", door.on_step(d))
	await LJ.finish(self, j)
	print("RESULT %d failed" % fails)
	quit(1 if fails > 0 else 0)
