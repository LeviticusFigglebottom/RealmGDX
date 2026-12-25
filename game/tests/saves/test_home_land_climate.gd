extends SceneTree
## What Belorgard's basin wears follows the world's climate and stays with the journey (ValleySession.home_land, HomeLand): the
## ground, the ways and the houses are the same in every climate, the word is saved, loaded and taken along, and a save without
## it keeps the meadow.
##   godot --headless --path game --script res://tests/saves/test_home_land_climate.gd [-- plant=forget | plant=ground | plant=word | plant=ring]
## Plants: forget = the word is struck from the session before it saves; ground = a hot journey is begun on another ground;
## word = a chosen world names a land nobody knows.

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
	# a chosen world's own land
	var words := {}
	for file: String in DirAccess.get_files_at(DataRoot.path("config/presets")):
		if file.get_extension() == "json":
			words[file.get_basename()] = HomeLand.of_preset(file.get_basename()) if plant != "word" else "no_such_land"
	var wrong := words.keys().filter(func(k: String) -> bool: return words[k] != "" and HomeLand.known(words[k]) == "")
	_ok(words.size() >= 6 and wrong.is_empty(), "every world's word is a land the basin can wear: %s%s" % [words, "" if wrong.is_empty() else "; NOT KNOWN in %s" % [wrong]])
	for pre: String in words:
		if plant == "" and words[pre] != "":
			_ok(HomeLand.begin(pre, {}, {}, 5) == words[pre], "%s begins in %s" % [pre, words[pre]])
			_ok(HomeLand.begin(pre, {"world.climate": "hot"}, {"world.climate": "hot"}, 5) == HomeLand.for_climate("hot", 5), "%s: a climate the player chose goes before it" % pre)
	for id3: String in HomeLand.known_lands():
		_ok(DataRoot.load_json("biomes/%s.json" % id3) is Dictionary and String(((DataRoot.load_json("biomes/%s.json" % id3) as Dictionary)["placement"] as Dictionary)["coast"]) != "required", "%s is a land, without a coast" % id3)

	var basin: Dictionary = DataRoot.load_json(HomeLand.BASIN_REL)
	for id4: String in basin["home_wear"]:
		if id4 != "doc":
			_ok(HomeLand.known(id4) == id4 and String((basin["home_wear"][id4] as Dictionary).get("hedge", "wall")) in ["dry_wall", "wall", "hedge", "thorn_hedge", "fence"], "%s wears what there is" % id4)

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
	# deep winter: still water bears a man, the river does not
	var winter: LivingValley = await Lib.open(self, tmp, {"seed": 7, "overrides": {"world.climate": "frozen"}})
	var ow: VoxelOverworld = winter.world.overworld
	# The mountains round it are told as a land's far ground (forest, dry, rock in the colour): only that ground's material reads it.
	var rm: ShaderMaterial = null
	if ow != null:
		rm = ow.material() if plant == "ring" else ow.ring_material()
	_ok(rm != null and rm.get_shader_parameter(&"region_look") == true, "the mountains round a frozen valley are drawn as its land, not as bare numbers")
	var ice: Node = ow.find_child("Ice", true, false) if ow != null else null
	_ok(ice is StaticBody3D and int(ow.stats.get("ice_boxes", 0)) > 0, "a frozen journey: the mill's bay is ice (%s boxes)" % (str(ow.stats.get("ice_boxes", 0)) if ow != null else "no"))
	if ice is StaticBody3D:
		if plant == "thin":
			(ice as StaticBody3D).position.x += 6.0      # the sheet lies beside the water it is drawn on
		await physics_frame
		await physics_frame
		var wrong_ice := 0
		var bears := 0
		var open_water := 0
		for i in 160:
			for j in 200:
				var x := -140.0 + float(i) * 0.5 + 0.25
				var z := -20.0 + float(j) * 0.5 + 0.25
				if absf(ow._water_top(int(floor((x - ow.field.x0) * 2.0)), int(floor((z - ow.field.z0) * 2.0))) - ow.field.water_level) > 0.01:
					continue
				var q := PhysicsRayQueryParameters3D.create(Vector3(x, ow.field.water_level + 0.3, z), Vector3(x, ow.field.water_level - 0.2, z), 1)
				var hit := winter.world.get_world_3d().direct_space_state.intersect_ray(q)
				var on_ice: bool = hit.get("collider") == ice
				var should := ow._ice_at(x, z) > 0.75
				bears += 1 if on_ice else 0
				open_water += 0 if should else 1
				if on_ice != should and hit.is_empty() == should:
					wrong_ice += 1
		_ok(wrong_ice == 0 and bears > 200 and open_water > 200, "it bears where the water stands still (%d places) and nowhere on the river (%d); wrong in %d" % [bears, open_water, wrong_ice])
	await Lib.close(self, winter)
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
