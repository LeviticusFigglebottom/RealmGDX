extends SceneTree
## Writes the saves test_owned_places.gd opens: journeys whose hero has bought a plot, sowed the strip, has hens in the pen and a horse in
## the stable, on lands where the finders of that day found no clear ground (f78f54926, 2026-12-24: a plot of land 55120011 and the stable of
## land 7 were stood down on the wanted spot, clear or not; the save does not say where). Run inside a checkout of that commit:
##   godot --headless --path game --script <this file> -- <game/tests/saves/owned_places_lib.gd of a newer tree> <output dir>
const LANDS := [[55120011, 2], [7, 0]]     # [home land, the plot he bought]


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	OS.set_environment("REALM_REGION", "0")
	var lib: GDScript = load(OS.get_cmdline_user_args()[0])
	var out := OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(out)
	for row: Array in LANDS:
		var lv: LivingValley = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
		lv.apply_session_config({"seed": row[0], "home_land_seed": row[0]})
		lv.autosave_root = out
		lv.prefs_dir = out
		lv.enable_autosave = false
		lv.quick_save_base = out.path_join("made.rlmsav")
		root.add_child(lv)
		for _i in 60:
			await physics_frame
		var got: Dictionary = await lib.call(&"take", lv, int(row[1]))
		var r := lv.action_quick_save()
		var name := "devbuild-2026-12-24_owned_land%d" % int(row[0])
		var f := FileAccess.open(out.path_join(name + "_f3.rlmsav.gz"), FileAccess.WRITE)
		f.store_buffer(FileAccess.get_file_as_bytes(lv.quick_save_path()).compress(FileAccess.COMPRESSION_GZIP))
		f.close()
		var expect := {"seed": row[0], "home_land_seed": lv.session.home_land_seed, "home_land_rev": lv.session.home_land_rev, "plot": row[1], "places": lib.call(&"places", lv)}
		f = FileAccess.open(out.path_join(name + "_expect.json"), FileAccess.WRITE)
		f.store_string(JSON.stringify(expect, "\t", true) + "\n")
		f.close()
		print("OWNED ", row, " saved ", r.get("ok", false), " ", got, " ", expect["places"])
		lv.queue_free()
		for _i in 3:
			await process_frame
	quit()
