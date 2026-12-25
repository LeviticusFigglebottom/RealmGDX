extends SceneTree
## With `well=<json list of the kinds of place that have a body today>` before the seeds: the well travelled ones (country_known_lib.gd,
## live_well): a companion, something laid down at every place of the valley, a dungeon half done; seed 2 is saved inside it.
## Writes the saves test_country_kept.gd opens: journeys in the open country as the owner's package of 24 December 2026 had it (0e1889845):
## the hero has half emptied a wild place, dropped something by the river, left his horse there and stands where a highroad leaves the
## country. That build found its wild places anew at every opening and did not write them down. Run inside a checkout of that commit:
##   godot --headless --path game --script <this file> -- <game/tests/saves/country_known_lib.gd of a newer tree> <output dir> [seed ...]
const SEEDS := [1, 2, 3]


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	OS.set_environment("REALM_REGION", "")
	var lib: GDScript = load(OS.get_cmdline_user_args()[0])
	if lib == null or not lib.can_instantiate():
		quit(1)
		return
	var out := OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(out)
	for seed_v: int in SEEDS:
		if OS.get_cmdline_user_args().size() > 2 and not str(seed_v) in OS.get_cmdline_user_args().slice(2):
			continue
		var lv: LivingValley = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
		lv.apply_session_config({"seed": seed_v})
		lv.autosave_root = out
		lv.prefs_dir = out
		lv.enable_autosave = false
		lv.quick_save_base = out.path_join("made.rlmsav")
		root.add_child(lv)
		for _i in 60:
			await physics_frame
		var well := Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return a.begins_with("well="))
		var did: Dictionary = await lib.call(&"live", lv) if well.is_empty() else await lib.call(&"live_well", lv, JSON.parse_string(FileAccess.get_file_as_string(String(well[0]).trim_prefix("well="))), seed_v != 1, seed_v == 2)
		var r := lv.action_quick_save()
		var name := "devbuild-2026-12-24_country_%sseed%d" % ["" if well.is_empty() else "well_", seed_v]
		var f := FileAccess.open(out.path_join(name + "_f3.rlmsav.gz"), FileAccess.WRITE)
		f.store_buffer(FileAccess.get_file_as_bytes(lv.quick_save_path()).compress(FileAccess.COMPRESSION_GZIP))
		f.close()
		var known: Dictionary = lib.call(&"known", lv)
		f = FileAccess.open(out.path_join(name + "_expect.json"), FileAccess.WRITE)
		f.store_string(JSON.stringify({"seed": seed_v, "did": did, "his": lib.call(&"his", lv), "known": known} if well.is_empty() else {"seed": seed_v, "did": did, "his": lib.call(&"his", lv), "known": known, "valley": lib.call(&"valley", lv), "dungeons": lib.call(&"dungeons", lv)}, "", true) + "\n")
		f.close()
		f = FileAccess.open(out.path_join(name + "_ground.bin"), FileAccess.WRITE)      # for measuring, not kept
		f.store_var(lib.call(&"ground", lv))
		f.close()
		print("COUNTRY ", seed_v, " saved ", r.get("ok", false), " ", did, " ", lib.call(&"over", lv), " knows ", known.size())
		lv.queue_free()
		for _i in 3:
			await process_frame
	quit()
