extends SceneTree
## What Belorgard's basin wears follows the world's climate and stays with the journey (ValleySession.home_land, HomeLand): the
## ground, the ways and the houses are the same in every climate, the word is saved, loaded and taken along, and a save without
## it keeps the meadow.
##   godot --headless --path game --script res://tests/saves/test_home_land_climate.gd [-- plant=forget | plant=ground]
## Plants: forget = the word is struck from the session before it saves; ground = a hot journey is begun on another ground.

const Lib := preload("res://tests/saves/home_land_lib.gd")
const HomeLand := preload("res://world/region/home_land.gd")
const FIX := "res://tests/saves/fixtures/released/home_land_seed7"
const HOT := {"world.climate": "hot"}

var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


func _run() -> void:
	OS.set_environment("REALM_REGION", "0")
	var plant := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("plant="):
			plant = a.trim_prefix("plant=")
	# the draw
	_ok(HomeLand.of({}, 5) == "" and HomeLand.of({"world.climate": "temperate"}, 5) == "", "temperate: the meadow it was made in")
	for climate: String in ["frozen", "cold", "warm", "hot"]:
		var got := {}
		for s in 200:
			var id := HomeLand.for_climate(climate, s)
			got[id] = int(got.get(id, 0)) + 1
			if id != HomeLand.for_climate(climate, s):
				_ok(false, "%s: one seed, one land" % climate)
		var row := HomeLand.lands_of(climate)
		_ok(got.size() == row.size() and not got.has("") and got.values().all(func(n: int) -> bool: return n * row.size() * 2 >= 200), "%s: each of its lands comes: %s" % [climate, got])
		for id2: String in row:
			var def: Variant = DataRoot.load_json("biomes/%s.json" % id2)
			_ok(def is Dictionary and String((def as Dictionary)["placement"]["coast"]) != "required", "%s: %s is a land without a coast" % [climate, id2])
			_ok(HomeLand.known(id2) == id2, "%s is known" % id2)
	_ok(HomeLand.known("no_such_land") == "", "a word that is no land is the meadow")

	# in the game
	var tmp := OS.get_user_data_dir().path_join("home_land_climate_test")
	DirAccess.make_dir_recursive_absolute(tmp)
	var meadow: LivingValley = await Lib.open(self, tmp, {"seed": 7})
	var home: Dictionary = Lib.facts(meadow)
	_ok(meadow.session.home_land == "" and meadow.world.home_land == "", "a temperate journey: no other land")
	await Lib.close(self, meadow)
	var cfg := {"seed": 7, "overrides": HOT}
	if plant == "ground":
		cfg["home_land_seed"] = 9
	var hot: LivingValley = await Lib.open(self, tmp, cfg)
	var want := HomeLand.of(HOT, 7)
	var there: Dictionary = Lib.facts(hot)
	_ok(want != "" and hot.session.home_land == want, "a hot journey of seed 7: %s" % hot.session.home_land)
	_ok(hot.world.home_land == want and (hot.world.overworld == null or hot.world.overworld.home_land == want), "the valley was built in it")
	_ok(there["ground"] == home["ground"] and there["houses"] == home["houses"], "the same ground and the same %d houses" % (home["houses"] as Array).size())
	_ok(String(hot.journey_state().get("home_land", "?")) == want, "it is taken along to other scenes")
	if plant == "forget":
		hot.session.home_land = ""
	_ok(bool(hot.action_quick_save().get("ok", false)), "it is saved")
	var path := hot.quick_save_path()
	await Lib.close(self, hot)
	# opened by a session that has no rules of its own at hand: the word comes from the save
	var back: LivingValley = await Lib.open(self, tmp, {"seed": 7, "save_path": path})
	_ok(back.session.home_land == want and back.world.home_land == want, "loaded: %s again" % want)
	await Lib.close(self, back)
	# a journey from before the word
	var p := tmp.path_join("old.rlmsav")
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(FIX + "_f3.rlmsav.gz").decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP))
	f.close()
	var old: LivingValley = await Lib.open(self, tmp, {"seed": 7, "save_path": p, "overrides": HOT})
	_ok(old.session.home_land == "" and old.world.home_land == "", "a journey from before the word keeps its meadow, whatever the menu's rules say")
	await Lib.close(self, old)
	print("SUMMARY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)
