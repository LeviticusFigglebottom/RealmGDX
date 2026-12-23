extends SceneTree
## Belorgard is one hand-made place in every new journey, and a journey begun before that keeps the ground it was played on
## (ValleySession.home_land_seed). The old save is home_land_seed7_f3 (tools/save_audit/released/gen_home_land_fixture.gd).
##   godot --headless --path game --script res://tests/saves/test_home_land.gd

const Lib := preload("res://tests/saves/home_land_lib.gd")
const FIX := "res://tests/saves/fixtures/released/home_land_seed7"

var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


func _run() -> void:
	OS.set_environment("REALM_REGION", "0")
	var tmp := OS.get_user_data_dir().path_join("home_land_test")
	DirAccess.make_dir_recursive_absolute(tmp)
	var rolled := randi_range(1000, 2000000000)
	var home := {}
	var histories := {}
	for sd: int in [1, 7, rolled]:
		var t := Time.get_ticks_msec()
		var lv: LivingValley = await Lib.open(self, tmp, {"seed": sd})
		var took := Time.get_ticks_msec() - t
		var got: Dictionary = Lib.facts(lv)
		print("     seed %d: %d ms, field %s in %d ms, hero %.2f m over the ground" % [sd, took, got["field"], got["field_ms"], got["hero_over"]])
		if home.is_empty():
			home = got
			_ok(String(got["field"]).begins_with("ship:") or String(got["field"]).begins_with("user:"), "seed 1: the ground is read, not made")
		_ok(int(got["seed"]) == sd, "seed %d: the journey keeps its own seed" % sd)
		_ok(got["ground"] == home["ground"] and got["houses"] == home["houses"], "seed %d: the same ground and %d houses" % [sd, (got["houses"] as Array).size()])
		_ok(got["field"] == home["field"], "seed %d: from the same cache" % sd)
		_ok(absf(float(got["hero_over"])) < 0.6, "seed %d: the hero stands on it" % sd)
		histories[got["history"]] = true
		_ok(int(lv.journey_state().get("home_land_seed", 0)) == 1, "seed %d: and takes it along to other scenes" % sd)
		await Lib.close(self, lv)
	_ok(histories.size() == 3, "three seeds, three histories")

	# Begun with the country off, opened by a build that has it on: the ground stays, whatever the switch says.
	OS.set_environment("REALM_REGION", "0")
	var made: LivingValley = await Lib.open(self, tmp, {"seed": 7})
	_ok(made.world.region == null and bool(made.action_quick_save().get("ok", false)), "a journey of seed 7 begun with the country off is saved")
	var path_off := made.quick_save_path()
	await Lib.close(self, made)
	OS.set_environment("REALM_REGION", "1")
	var opened: LivingValley = await Lib.open(self, tmp, {"seed": 7, "save_path": path_off})
	_ok(opened.world.region != null, "it is opened with the country on")
	var there: Dictionary = Lib.facts(opened)
	_ok(there["ground"] == home["ground"] and there["houses"] == home["houses"], "on the same ground, with the same houses")
	_ok(absf(float(there["hero_over"])) < 0.6, "and the hero stands on it (%.2f m over)" % float(there["hero_over"]))
	await Lib.close(self, opened)
	var fresh := ValleySession.new()
	fresh.boot({"seed": 7, "player_slots": [0], "jump_in_year": 1})
	_ok(fresh.home_land_seed == 7, "a journey begun with the country on writes its own seed")
	fresh.release()
	OS.set_environment("REALM_REGION", "0")

	var want: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIX + "_expect.json"))
	var p := tmp.path_join("old.rlmsav")
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(FIX + "_f3.rlmsav.gz").decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP))
	f.close()
	_ok(want["ground"] != home["ground"], "the old save's ground is another one (so this can fail)")
	for turn in 2:                    # the old save, then the save the game of today writes from it
		var name: String = ["the old save", "saved again and loaded"][turn]
		var lv: LivingValley = await Lib.open(self, tmp, {"seed": 7, "save_path": p})
		var got: Dictionary = Lib.facts(lv)
		print("     %s: hero %s, %.2f m over the ground" % [name, str(got["hero"]), got["hero_over"]])
		_ok(lv.session.home_land_seed == 7 and int(got["seed"]) == 7, "%s: home land 7" % name)
		_ok(not lv.session.own_name_forms and not PeopleNames.own_forms, "%s: its people keep the names they had" % name)
		_ok(got["ground"] == want["ground"], "%s: its own ground" % name)
		_ok(got["houses"] == want["houses"], "%s: its own %d houses" % [name, (want["houses"] as Array).size()])
		_ok(int(got["sunk"]) == 0, "%s: no house in the earth" % name)
		var a: Array = got["hero"]
		var b: Array = want["hero"]
		_ok(Vector3(a[0], a[1], a[2]).distance_to(Vector3(b[0], b[1], b[2])) < 0.5, "%s: the hero where they stood" % name)
		_ok(bool(lv.action_quick_save().get("ok", false)), "%s: saves" % name)
		p = lv.quick_save_path()
		if turn == 1:                 # loaded inside a running journey of the new ground, and back
			await Lib.close(self, lv)
			lv = await Lib.open(self, tmp, {"seed": 7})
			_ok(Lib.facts(lv)["ground"] == home["ground"], "a new journey of seed 7: the ground of all")
			_ok(lv.session.own_name_forms and PeopleNames.own_forms, "a new journey: names in their own form")
			_ok(bool(lv.action_quick_load().get("ok", false)), "it loads the old journey")
			for _i in 30:
				await physics_frame
			_ok(Lib.facts(lv)["ground"] == want["ground"], "and stands on the old ground")
		await Lib.close(self, lv)
	print("SUMMARY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)
