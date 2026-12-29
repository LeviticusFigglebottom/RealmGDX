extends SceneTree
## The Flagon of the town itself (FlagonDoor.own_hall; lane people, 29 December).
##   FH1  a journey begun with the switch on is marked, and keeps the mark through a save; one begun with it off is not
##   FH2  he walks through the open door and stands in the hall, in the same valley: no other scene, no card, no "Enter"
##   FH3  a bed is asked for at the bar, not at the door; on the first visit by day the bed is not offered before Marta's word
##   FH6  dice and songs are in the hall, with room to stand at them; in a journey from before they stand before the door
##   FH4  PLANTED: without the mark (a journey from before) the door leads into the old room as it did
##   FH5  the four who lived only in the old room are people of the town there, once each, and in the hall in the evening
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


## Of eight places round `at` (1.2 m, inside the 1.6 m of the key), how many hold a man on his feet.
func _room_at(v: LivingValley, at: Vector3) -> int:
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.7
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collision_mask = 1
	var n := 0
	for k in 8:
		var way := Vector3(sin(k * TAU / 8.0), 0.0, cos(k * TAU / 8.0)) * 1.2
		q.transform = Transform3D(Basis.IDENTITY, at + way + Vector3(0.0, 0.95, 0.0))
		if bool(v.world.landscape.call(&"in_tavern", at + way)) and v.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			n += 1
	return n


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
	var store: Object = v.session.deeds.ensure()
	var four: Array = ["brannoc", "pip", "mags", "tobble"]
	var there := four.filter(func(k: String) -> bool: return v.ai_director.residents.agent(k) != null and int(store.person_by_key(StringName(k))) != 0)
	var twice := ValleyPeople.add_house(store, AiData.load_doc("flagon_house"))
	ok("FH5", there.size() == 4 and twice == 0, "the four of the old room are people of the town, each once", [there, twice])
	var table: ResidentScheduleTable = v.ai_director.table
	var sit := table.people.filter(func(p: Dictionary) -> bool: return String(table.at_person(p, 20 * 60).get("zone", "")) == "inn_tables")
	print("INFO FH5 at eight in the evening %d want a seat in the hall: %s" % [sit.size(), sit.map(func(p: Dictionary) -> String: return String(p["key"]))])
	ok("FH5", four.all(func(k: String) -> bool: return sit.any(func(p: Dictionary) -> bool: return String(p["key"]) == k)), "and all four are in the hall at eight", sit.size())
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
	var fam := ValleyFamily.of(v)
	for g: Array in [["dice", fam.table_pos], ["songs", fam.stage_pos]]:
		ok("FH6", bool(v.world.landscape.call(&"in_tavern", g[1])), "in the hall: " + String(g[0]), (g[1] as Vector3) - (e["room_center"] as Vector3))
		ok("FH6", _room_at(v, g[1]) >= 2, "a man can stand at them within reach, clear of walls and benches: " + String(g[0]), _room_at(v, g[1]))
	v.session.journey.erase(FlagonDoor.HALL_KEY)
	fam.build(v.world, false)
	ok("FH6", not bool(v.world.landscape.call(&"in_tavern", fam.table_pos)) and not bool(v.world.landscape.call(&"in_tavern", fam.stage_pos)), "a journey from before has both before the door", "")
	ok("FH4", door.on_step(d) and door.rest_point(Vector3.ZERO).distance_to(d) < 0.1, "PLANTED: a journey from before has its door as it was", door.on_step(d))
	await LJ.finish(self, j)
	print("RESULT %d failed" % fails)
	quit(1 if fails > 0 else 0)
