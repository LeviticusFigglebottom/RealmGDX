extends SceneTree
## A journey of the published build of 2026-12-23, made and saved by that build (tools/save_audit/released/gen_kept_ground_fixture.gd), opens on the
## very ground it was played on (ValleySession.home_land_rev): every cell, every house and thing of the valley, the hero on his slope, his horse,
## what he laid down. In one user folder with new journeys of the same seed, so that no cache hands one the other's ground.
##   godot --headless --path game --script res://tests/saves/test_kept_ground.gd [-- plant=today]
## Plant: today = the old journey is given the ground of today.

const Lib := preload("res://tests/saves/home_land_lib.gd")
const Kept := preload("res://tests/saves/kept_ground_lib.gd")
const FIX := "res://tests/saves/fixtures/released/playtest-2026-12-23_slopes"
const NEAR_M := 0.05

var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


static func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


func _same(lv: LivingValley, want: Dictionary, when: String) -> void:
	var g := Kept.ground(lv)
	_ok(g == want["ground"], "%s: its own ground, cells, road flags and what one walks on (%s)" % [when, str(g)])
	var now := Kept.places(lv)
	var was: Dictionary = want["places"]
	var off: Array[String] = []
	for k: String in was:
		if not now.has(k):
			off.append("%s is gone" % k)
		elif _v(now[k]).distance_to(_v(was[k])) > 0.002:
			off.append("%s %s, was %s" % [k, str(now[k]), str(was[k])])
	_ok(off.is_empty() and was.size() > 60, "%s: %d houses, landmarks and things of the valley where they were %s" % [when, was.size(), str(off)])
	var m := Kept.movables(lv)
	var wm: Dictionary = want["movables"]
	_ok(_v(m["hero"]).distance_to(_v(wm["hero"])) < NEAR_M and bool(m["on_floor"]), "%s: the hero where he stood, on the ground (%s, was %s)" % [when, str(m["hero"]), str(wm["hero"])])
	_ok(_v(m["horse"]).distance_to(_v(wm["horse"])) < NEAR_M, "%s: his horse (%s, was %s)" % [when, str(m["horse"]), str(wm["horse"])])
	var lost: Array[String] = []
	for k: String in wm["things"]:
		var at: Vector3 = _v((m["things"] as Dictionary)[k]) if (m["things"] as Dictionary).has(k) else Vector3.INF
		if at.distance_to(_v(wm["things"][k])) > NEAR_M or absf(at.y - lv.world.terrain_y_at(at.x, at.z)) > NEAR_M:
			lost.append("%s %s" % [k, str(at)])
	_ok(lost.is_empty() and (m["things"] as Dictionary).size() == 3, "%s: the three things he laid down, on the ground %s" % [when, str(lost)])


func _run() -> void:
	OS.set_environment("REALM_REGION", "0")
	var tmp := OS.get_user_data_dir().path_join("kept_ground")
	DirAccess.make_dir_recursive_absolute(tmp)
	var want: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIX + "_expect.json"))
	var p := tmp.path_join("published.rlmsav")
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(FIX + "_f3.rlmsav.gz").decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP))
	f.close()
	var seed_n := int(want["seed"])
	var home := int(want["home_land_seed"])

	var fresh: LivingValley = await Lib.open(self, tmp, {"seed": seed_n})
	var today := Kept.ground(fresh)
	_ok(fresh.session.home_land_rev == ValleySession.GROUND_REV and fresh.session.home_land_seed == home, "a new journey of the same seed stands on the ground of today")
	_ok(today["cells"] != (want["ground"] as Dictionary)["cells"] and today["walked"] != (want["ground"] as Dictionary)["walked"], "which is another one (so this can fail)")
	await Lib.close(self, fresh)

	var old: LivingValley = await Lib.open(self, tmp, {"seed": seed_n, "save_path": p})
	if OS.get_cmdline_user_args().has("plant=today"):
		old.world.landscape.prepare(home, &"temperate_meadow", false, ValleySession.GROUND_REV)
	_ok(old.session.home_land_rev == int(want["ground_rev"]) and old.session.home_land_rev < ValleySession.GROUND_REV, "the published save says its ground: %d" % old.session.home_land_rev)
	_same(old, want, "opened after a new one")
	_ok(int(old.journey_state().get("home_land_rev", -1)) == old.session.home_land_rev, "and takes the number along to other scenes")
	_ok(bool(old.action_quick_save().get("ok", false)), "it saves")
	var again := old.quick_save_path()
	await Lib.close(self, old)

	var second: LivingValley = await Lib.open(self, tmp, {"seed": seed_n})
	_ok(Kept.ground(second) == today, "a new journey after it: the ground of today again")
	var held := tmp.path_join("held.rlmsav")
	DirAccess.copy_absolute(again, held)
	second.quick_save_base = tmp.path_join("second.rlmsav")
	_ok(bool(second.action_quick_save().get("ok", false)), "it has a save of its own")
	var newer := second.quick_save_path()
	DirAccess.copy_absolute(held, newer)
	_ok(bool(second.action_quick_load().get("ok", false)), "the old journey is opened inside the running new one")
	for _i in 60:
		await physics_frame
	_same(second, want, "saved by the build of today, opened inside a new journey")
	_ok(second.session.home_land_rev == int(want["ground_rev"]), "its number stays what it was")
	await Lib.close(self, second)
	print("SUMMARY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)
