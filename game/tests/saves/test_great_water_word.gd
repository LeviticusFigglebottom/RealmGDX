extends SceneTree
## A journey's word on the sea (ValleySession.great_water, GreatWater.WORDS): the player asks for it or against it at New Journey, else
## the country's own shape decides. The word is saved, loaded and taken along, the country is planned by it, and a journey from
## before the word keeps the country it had.
##   godot --headless --path game --script res://tests/saves/test_great_water_word.gd [-- plant=forget | plant=old]
## Plants: forget = the word is struck from the session before it saves; old = the old journey is told "always".

const Lib := preload("res://tests/saves/home_land_lib.gd")
const FIX := "res://tests/saves/fixtures/released/home_land_seed7"

var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


## Is there a sea in the country this session's journey is given?
func _sea(lv: LivingValley) -> bool:
	var p := RegionDesign.plan_for(lv.session, 0, lv.session.world_seed, {})
	return not (p.get("great_water", {}) as Dictionary).is_empty()


func _run() -> void:
	OS.set_environment("REALM_REGION", "0")
	var plant := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("plant="):
			plant = a.trim_prefix("plant=")
	_ok(GreatWater.known("always") == "always" and GreatWater.known("puddle") == "", "a word nobody knows is none")
	var tmp := OS.get_user_data_dir().path_join("great_water_word_test")
	DirAccess.make_dir_recursive_absolute(tmp)
	var path := ""
	for word: String in ["never", "always"]:
		var lv: LivingValley = await Lib.open(self, tmp, {"seed": 7, "great_water": word, RegionSwitch.KEY: RegionSwitch.QUARTERED})
		_ok(lv.session.great_water == word and _sea(lv) == (word == "always"), "asked %s: %s" % [word, "a sea" if _sea(lv) else "no sea"])
		_ok(not lv.session.game_session.config_overrides.has("world.great_water"), "the journey's rules are not written into")
		_ok(String(lv.journey_state().get("great_water", "?")) == word, "it is taken along to other scenes")
		if plant == "forget":
			lv.session.great_water = ""
		_ok(bool(lv.action_quick_save().get("ok", false)), "it is saved")
		path = lv.quick_save_path()
		await Lib.close(self, lv)
	var back: LivingValley = await Lib.open(self, tmp, {"seed": 7, "save_path": path})
	_ok(back.session.great_water == "always" and _sea(back), "loaded: the sea is there again (%s)" % back.session.great_water)
	await Lib.close(self, back)
	var own: LivingValley = await Lib.open(self, tmp, {"seed": 7, RegionSwitch.KEY: RegionSwitch.QUARTERED})
	_ok(own.session.great_water == "auto", "nothing asked: the country's own shape decides")
	await Lib.close(self, own)
	var near: LivingValley = await Lib.open(self, tmp, {"seed": 7, "great_water": "always", RegionSwitch.KEY: RegionSwitch.GROUNDED})
	_ok(not _sea(near), "a country of an earlier number has none, whatever is asked")
	await Lib.close(self, near)
	var p := tmp.path_join("old.rlmsav")
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(FIX + "_f3.rlmsav.gz").decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP))
	f.close()
	var old: LivingValley = await Lib.open(self, tmp, {"seed": 7, "save_path": p, "great_water": "always"})
	if plant == "old":
		old.session.great_water = "always"
	_ok(old.session.great_water == "" and not _sea(old), "a journey from before the word keeps its country, whatever the menu says")
	await Lib.close(self, old)
	print("SUMMARY " + ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(1 if fails > 0 else 0)
