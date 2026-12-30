extends SceneTree
## Journeys of other presets, home lands and settings, begun and saved by the build this runs in (`-- FOLDER NAME save`), and what their
## country is, FOLDER/NAME.json. Made with 0e1889845, read again by every later build and laid side by side (compare_countries.py).
##   godot --headless --path game --script <this file> -- FOLDER NAME [save] [few]
## few: one of each preset, two years old, for tests/saves/test_country_settings.gd: written as fixtures into FOLDER.
const N := 20
const PRESETS: Array[String] = ["old_empire", "dark_age", "free_cities", "frontier_colonies", "shattered_provinces", "daggerfall_classic"]
const LANDS: Array[String] = ["", "deepwood", "highland_moor", "steppe", "taiga", "birch_hills", "olive_terraces", "laurel_forest", "savanna", "cactus_scrub"]
const OWN := {"settlement.density": 1.4, "world.dungeon_density": 1.5, "content.dark_places": 1.6}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var lib: GDScript = load((get_script() as Script).resource_path.get_base_dir().path_join("../../../game/tests/saves/country_shown_lib.gd").simplify_path())
	var args := OS.get_cmdline_user_args()
	var dir := args[0]
	var few := args.has("few")
	DirAccess.make_dir_recursive_absolute(dir)
	var out := {}
	for i in (PRESETS.size() if few else N):
		var file := "devbuild-2026-12-24_%s_f3" % PRESETS[i] if few else "way_%d" % i
		var path := dir.path_join(file + ".rlmsav")
		if args.has("save"):
			var o := {"preset": PRESETS[i % PRESETS.size()], "seed": (300007 if few else 104729) + i * 6151, "jump_in_year": 2 if few else 2 + i % 3 * 20, "player_slots": [0], "home_land": LANDS[i % LANDS.size()]}
			if i % 4 == 3:
				o["config_overrides"] = OWN
			var s := ValleySession.new()
			var r: Dictionary = s.boot(o)
			var plan := RegionDesign.plan_for(s, s.active_settlement_id, s.world_seed, {})
			SettlementPlanner.journey_inputs(s, plan, RegionLay.key_of(s.world_seed, s.active_settlement_id))
			var w: Dictionary = s.save_valley(path)
			print("SAVED ", i, " ", r.get("ok"), " ", w.get("ok"), " ", w.get("error", ""), " ", o)
			if few:
				var z := FileAccess.open(path + ".gz", FileAccess.WRITE)
				z.store_buffer(FileAccess.get_file_as_bytes(path).compress(FileAccess.COMPRESSION_GZIP))
				z.close()
		var t0 := Time.get_ticks_msec()
		out[file if few else str(i)] = lib.call("shown", path)
		print("WAY ", i, " ", out[file if few else str(i)].get("error", out[file if few else str(i)].get("journey")), " things ", out[file if few else str(i)].size(), " ", Time.get_ticks_msec() - t0, " ms")
		var g := FileAccess.open(dir.path_join(args[1] + ".json"), FileAccess.WRITE)
		g.store_string(JSON.stringify(out, "", true))
		g.close()
		if few and args.has("save"):
			DirAccess.remove_absolute(path)
	print("WAYS: done")
	quit()
