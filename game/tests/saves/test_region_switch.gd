extends SceneTree
## The switch of the open country (RegionSwitch) as a player meets it, with REALM_REGION unset: a journey begun today has the country, saves
## and opens with it; a journey of any released build stays in its old valley, where its hero stood, opened from the title, saved by today's
## game and opened again, and opened inside a running journey of the country; and the country comes back with the country's save.
## Two suites, for the clock: this one the new journey and the old one opened inside it, test_region_switch_released.gd the rest.
##   godot --headless --path game --script res://tests/saves/test_region_switch.gd [-- plant=all]
## Plant: every save is taken for one of the country (what a switch without a memory would do); the old journeys must be found in it.

const Lib := preload("res://tests/saves/home_land_lib.gd")
const FIX := "res://tests/saves/fixtures/released/"
const OLD: Array[String] = ["playtest-2026-12-18_valley_f3", "playtest-2026-12-21_valley_f3", "playtest-2026-12-23_slopes_f3", "home_land_seed7_f3"]

var part_released := false             # test_region_switch_released.gd
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


func _run() -> void:
	OS.set_environment("REALM_REGION", "")
	OS.unset_environment("REALM_REGION")
	_numbers()
	var tmp := OS.get_user_data_dir().path_join("region_switch_test")
	DirAccess.make_dir_recursive_absolute(tmp)
	var plant := OS.get_cmdline_user_args().has("plant=all")

	if part_released:
		for name: String in OLD:
			await _released(tmp, name, plant)
	else:
		await _round_trip(tmp, plant)
	print("REGION SWITCH: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)


func _round_trip(tmp: String, plant: bool) -> void:
	# A journey begun today.
	var lv: LivingValley = await Lib.open(self, tmp, {"seed": 7})
	_ok(lv.world.region != null and lv.session.country_rev == RegionSwitch.for_new(), "a new journey stands in the country (number %d)" % lv.session.country_rev)
	_ok(int(lv.journey_state().get(RegionSwitch.KEY, -9)) == RegionSwitch.for_new(), "and takes the number along to other scenes")
	_ok(DataRoot.country_on(), "the lists know the country's lands")
	var stood := lv.player_actor.global_position
	var bounds := lv.world.world_bounds
	_ok(bool(lv.action_quick_save().get("ok", false)), "it is saved")
	var new_save := tmp.path_join("country.rlmsav")
	DirAccess.copy_absolute(lv.quick_save_path(), new_save)
	await Lib.close(self, lv)
	lv = await Lib.open(self, tmp, {"seed": 7, "save_path": new_save})
	_ok(lv.world.region != null and lv.world.world_bounds == bounds, "opened again it has the country, as wide as before")
	_ok(lv.player_actor.global_position.distance_to(stood) < 0.6, "and the hero stands where he stood (%.2f m)" % lv.player_actor.global_position.distance_to(stood))

	# A released journey opened inside it, and back into the country.
	var name: String = OLD.back()
	DirAccess.copy_absolute(_unpack(tmp, name), lv.quick_save_path())
	if plant:
		OS.set_environment("REALM_REGION", "1")
	_ok(bool(lv.action_quick_load().get("ok", false)), "it opens the old journey")
	for _i in 30:
		await physics_frame
	_old(lv, name + " inside it")
	var want: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIX + "home_land_seed7_expect.json"))
	_ok(Lib.facts(lv)["houses"] == want["houses"], "%s inside it: its own %d houses" % [name, (want["houses"] as Array).size()])
	DirAccess.copy_absolute(new_save, lv.quick_save_path())
	_ok(bool(lv.action_quick_load().get("ok", false)), "and the country's journey again")
	for _i in 30:
		await physics_frame
	_ok(lv.world.region != null and DataRoot.country_on() and lv.world.world_bounds == bounds and lv.player_actor.global_position.distance_to(stood) < 0.6, "which has its country, and the hero where he stood")
	await Lib.close(self, lv)


## A journey of a released build, from the title; saved by today's game and opened again.
func _released(tmp: String, name: String, plant: bool) -> void:
	var p := _unpack(tmp, name)
	if plant:
		OS.set_environment("REALM_REGION", "1")
	var at := Vector3.ZERO
	var ground := ""
	for turn: String in [name, name + " saved again"]:
		var lv: LivingValley = await Lib.open(self, tmp, {"save_path": p, "mode": "load_game"})
		_ok(lv.load_failed == "", "%s: opens (%s)" % [turn, lv.load_failed])
		if lv.load_failed != "":
			await Lib.close(self, lv)
			return
		_old(lv, turn)
		if ground == "":
			at = lv.player_actor.global_position
			ground = String(Lib.facts(lv)["ground"])
			_ok(bool(lv.action_quick_save().get("ok", false)), "%s: today's game saves it" % turn)
			DirAccess.copy_absolute(lv.quick_save_path(), p)
		else:
			_ok(lv.player_actor.global_position.distance_to(at) < 0.6 and String(Lib.facts(lv)["ground"]) == ground, "%s: the hero and the ground as before" % turn)
		await Lib.close(self, lv)


func _unpack(tmp: String, name: String) -> String:
	var p := tmp.path_join("old.rlmsav")
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(FIX + name + ".rlmsav.gz").decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP))
	f.close()
	return p


func _old(lv: LivingValley, name: String) -> void:
	_ok(lv.world.region == null and lv.session.country_rev == RegionSwitch.NONE and not DataRoot.country_on(), "%s: the old valley, no country round it" % name)
	var a := lv.player_actor.global_position
	var b := lv.world.world_bounds
	var over := a.y - lv.world.ground_y_at(a.x, a.z)
	_ok(b.has_point(Vector2(a.x, a.z)) and over > -0.3 and over < 3.5, "%s: the hero stands in it, %.2f m over the ground" % [name, over])
	var names := (lv.session.valley_map.hamlets as Array).map(func(h: Dictionary) -> String: return String(h["name"]))
	_ok(not (lv.session.valley_map.hamlets as Array).any(func(h: Dictionary) -> bool: return h.has("plan_id")), "%s: its other hamlets are the old ones: %s" % [name, ", ".join(names)])


func _numbers() -> void:
	_ok(RegionSwitch.for_new() == (RegionSwitch.WIDE if OS.get_environment("REALM_COUNTRY") == "wide" else RegionSwitch.NEW_JOURNEYS), "a new journey gets number %d" % RegionSwitch.for_new())
	_ok(RegionSwitch.of_save(RegionSwitch.UNSAID, false) == RegionSwitch.NONE, "a save without the number stays in the old valley")
	_ok(RegionSwitch.of_save(RegionSwitch.UNSAID, true) == RegionSwitch.NEAR, "unless its journey had laid the country already")
	_ok(RegionSwitch.of_save(RegionSwitch.NONE, true) == RegionSwitch.NONE and RegionSwitch.of_save(3, false) == 3, "a number that is said holds")
	for v: String in ["1", "0"]:
		OS.set_environment("REALM_REGION", v)
		_ok(RegionSwitch.of(RegionSwitch.NONE) == (v == "1") and RegionSwitch.of(RegionSwitch.NEAR) == (v == "1"), "REALM_REGION=%s wins over every number" % v)
	OS.unset_environment("REALM_REGION")
	RegionSwitch.play(RegionSwitch.NONE)
	_ok(not DataRoot.country_on(), "an old journey is played: no country in the lists")
	RegionSwitch.leave()
	_ok(DataRoot.country_on(), "at the title the next journey's country is")
