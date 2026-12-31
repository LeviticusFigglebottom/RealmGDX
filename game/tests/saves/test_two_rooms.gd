extends SceneTree
## Which rooms a journey has (RoomsSwitch), as a player meets it: a journey begun today has the new ones and the evening in the
## town's own hall, saves the number and opens with it; a released save, which has no number, keeps the rooms and the door it was
## played with, also when it is opened inside a new journey and the other way round.
##   godot --headless --path game --script res://tests/saves/test_two_rooms.gd [-- plant=forgets]
## A save of the first pass (1) goes on with the upper floor (2), once: its hero and what he laid down in the bare loft, in each corner
## and where walls and beds stand now, are on the landing afterwards and stay there.
## Plant: a save without the number is taken for one of today's (what a wrong fallback would do); the old journey must be found out.

const Lib := preload("res://tests/saves/home_land_lib.gd")
const Job := preload("res://world/grammar/voxel_craft_job.gd")
const OLD_SAVE := "res://tests/saves/fixtures/released/playtest-2026-12-23_slopes_f3.rlmsav.gz"

var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	print("%s %s %s  [%s]" % ["PASS" if good else "FAIL", id, what, detail])
	fails += 0 if good else 1


func _hall(lv: LivingValley) -> Dictionary:
	for st: Dictionary in lv.world.landscape.site_plan.sites:
		if String(st["type"]) == "tavern_hall":
			return st
	return {}


## Everything that must say the same number.
func _is(lv: LivingValley, id: String, rev: int, who: String) -> void:
	var st := _hall(lv)
	var key := Job.key_of(st)
	var plain := "%s|tavern_hall|%d" % [st.get("kind", ""), int(st.get("seed", 0))]
	_ok(id, lv.session.rooms_rev == rev and RoomsSwitch.now() == rev and int(lv.journey_state().get(RoomsSwitch.KEY, -9)) == rev,
		who + ": the session, the builders' answer and what is carried to other scenes say %d" % rev, [lv.session.rooms_rev, RoomsSwitch.now()])
	_ok(id, int(st.get("rooms", 0)) == rev and key == (plain if rev == 0 else plain + "|rooms%d" % rev),
		who + ": the hall was grown for it, and its key in the craft cache says so (the old rooms' key is as it always was)", key)
	var people := ["brannoc", "pip", "mags", "tobble"].filter(func(k: String) -> bool: return lv.ai_director.residents.agent(k) != null)
	_ok(id, FlagonDoor.of(lv).own_hall() == (rev >= 1) and people.size() == (4 if rev >= 1 else 0),
		who + (": the evening is in the town's hall, with the four of the old room" if rev >= 1 else ": the Flagon's door leads to the room it always led to"), people)


func _load(lv: LivingValley, from: String) -> bool:
	DirAccess.copy_absolute(from, lv.quick_save_path())
	var ok := bool(lv.action_quick_load().get("ok", false))
	for _i in 30:
		await physics_frame
	return ok


## In the hall's own metres: the loft's corners, its middle, and three places that are a wall, another wall and the great bed now.
const LOFT := [Vector3(-5.3, 3.8, -3.9), Vector3(5.3, 3.8, -3.9), Vector3(-5.3, 3.8, 4.2), Vector3(5.3, 3.8, 4.2), Vector3(0.0, 3.8, 0.2),
	Vector3(-3.12, 3.8, 3.0), Vector3(2.7, 3.8, -2.5), Vector3(-2.0, 3.8, 2.9)]


## Whether a body can stand there and has a floor under it.
func _stands(lv: LivingValley, at: Vector3) -> bool:
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.7
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collision_mask = 1
	q.exclude = [lv.player_actor.get_rid()]
	q.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.95)
	var sp := lv.get_world_3d().direct_space_state
	var down := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.5, at + Vector3.DOWN * 0.4, 1, [lv.player_actor.get_rid()])
	return sp.intersect_shape(q, 1).is_empty() and not sp.intersect_ray(down).is_empty()


func _lifted(lv: LivingValley, tmp: String, mine: String) -> LivingValley:
	_ok("TR6", await _load(lv, mine), "the new journey opens once more", "")
	var st := _hall(lv)
	var at: Vector2 = st["pos"]
	var y := float(st["y"]) if st.has("y") else lv.world.landscape.voxel_field.height_at(at.x, at.y)
	var xf := Transform3D(Basis(Vector3.UP, float(int(st["rot"])) * PI * 0.5), Vector3(at.x, y, at.y))
	var on_it := func(p: Vector3) -> bool:
		var h := xf.affine_inverse() * p
		return h.x > -5.8 and h.x < -3.3 and h.z > -4.2 and h.z < 2.0 and h.y > 3.65 and h.y < 4.0
	var walled := LOFT.filter(func(p: Vector3) -> bool: return not _stands(lv, xf * p))
	_ok("TR6", walled.size() >= 3, "PLANTED: who stayed where the loft was would stand in a wall or a bed at %d of these places" % walled.size(), walled)
	var gear := lv.valley_gear
	var things := gear.gear.ledger.list_items(lv.local_slot).slice(0, LOFT.size())
	for i in things.size():
		_ok("TR6", bool(gear.gear.drop((things[i] as ItemModel).item_id, gear._place(xf * (LOFT[i] as Vector3))).get("ok", false)), "a thing is laid down in the loft", LOFT[i])
	_ok("TR6", things.size() >= 3, "%d things in all" % things.size(), "")
	var saved: Array[String] = []
	for i in LOFT.size():
		lv.player_actor.global_position = xf * (LOFT[i] as Vector3)
		lv.session.rooms_rev = RoomsSwitch.FIRST_PASS
		_ok("TR6", bool(lv.action_quick_save().get("ok", false)), "saved as the first pass saved", LOFT[i])
		saved.append(tmp.path_join("loft_%d.rlmsav" % i))
		DirAccess.copy_absolute(lv.quick_save_path(), saved[i])
	for i in LOFT.size():
		_ok("TR7", await _load(lv, saved[i]), "it opens", LOFT[i])
		var p := lv.player_actor.global_position
		_ok("TR7", lv.session.rooms_rev == RoomsSwitch.UPPER_FLOOR and not lv.session.loft_gone, "with the upper floor, and is through with the loft", lv.session.rooms_rev)
		_ok("TR7", on_it.call(p) and _stands(lv, p), "he stands on the landing", xf.affine_inverse() * p)
	_is(lv, "TR7", RoomsSwitch.UPPER_FLOOR, "the journey of the first pass")
	var lie := lv.valley_gear.gear.heaps().map(func(h: Dictionary) -> Vector3: return ValleyGear._heap_at(h))
	_ok("TR8", lie.size() == things.size() and lie.all(func(p: Vector3) -> bool: return on_it.call(p) and _stands(lv, p)), "and all he laid down lies there, where he can walk to it", lie.map(func(p: Vector3) -> Vector3: return xf.affine_inverse() * p))
	# once: afterwards he may stand in any of the rooms and is left there
	var bed := xf * Vector3(3.4, 3.8, 2.4)
	lv.player_actor.global_position = bed
	_ok("TR8", bool(lv.action_quick_save().get("ok", false)), "saved again in a room of the upper floor", "")
	DirAccess.copy_absolute(lv.quick_save_path(), saved[0])
	_ok("TR8", await _load(lv, saved[0]) and lv.player_actor.global_position.distance_to(bed) < 0.3, "it opens there", xf.affine_inverse() * lv.player_actor.global_position)
	await Lib.close(self, lv)
	RoomsSwitch.leave()
	lv = await Lib.open(self, tmp, {"save_path": saved[1], "mode": "load_game"})      # and from the title
	_is(lv, "TR9", RoomsSwitch.UPPER_FLOOR, "the journey of the first pass, from the title")
	_ok("TR9", on_it.call(lv.player_actor.global_position), "he stands on the landing", xf.affine_inverse() * lv.player_actor.global_position)
	return lv


func _run() -> void:
	var tmp := OS.get_user_data_dir().path_join("two_rooms_test")
	DirAccess.make_dir_recursive_absolute(tmp)
	var old := tmp.path_join("released.rlmsav")
	var f := FileAccess.open(old, FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(OLD_SAVE).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP))
	f.close()

	_ok("TR1", RoomsSwitch.for_new() == RoomsSwitch.NEW_JOURNEYS and RoomsSwitch.NEW_JOURNEYS >= 1, "a journey begun today gets the newest rooms", RoomsSwitch.for_new())
	_ok("TR1", "rooms_rev" in RealmLauncher.JOURNEY_KEYS, "and the launcher carries the number between scenes", "")
	var lv: LivingValley = await Lib.open(self, tmp, {"seed": 7})
	_is(lv, "TR2", RoomsSwitch.NEW_JOURNEYS, "a new journey")
	_ok("TR2", bool(lv.action_quick_save().get("ok", false)), "it is saved", "")
	var mine := tmp.path_join("new_rooms.rlmsav")
	DirAccess.copy_absolute(lv.quick_save_path(), mine)
	await Lib.close(self, lv)

	# From the title: the title's own answer is the next journey's, the save's comes with the save.
	RoomsSwitch.leave()
	lv = await Lib.open(self, tmp, {"save_path": old, "mode": "load_game"})
	_ok("TR3", lv.load_failed == "", "the released save opens", lv.load_failed)
	if OS.get_cmdline_user_args().has("plant=forgets"):
		lv.session.rooms_rev = RoomsSwitch.NEW_JOURNEYS
	_is(lv, "TR3", 0, "the released save")
	_ok("TR3", bool(lv.action_quick_save().get("ok", false)), "today's game saves it", "")
	var again := tmp.path_join("released_again.rlmsav")
	DirAccess.copy_absolute(lv.quick_save_path(), again)

	# One after the other in one session, each its own.
	_ok("TR4", await _load(lv, mine), "the new journey opens inside it", "")
	_is(lv, "TR4", RoomsSwitch.NEW_JOURNEYS, "the new journey, opened inside the old one")
	_ok("TR5", await _load(lv, again), "and the old one again inside that", "")
	_is(lv, "TR5", 0, "the old journey, saved by today's game")
	lv = await _lifted(lv, tmp, mine)
	await Lib.close(self, lv)
	print("RESULT %d failed" % fails)
	quit(1 if fails > 0 else 0)
