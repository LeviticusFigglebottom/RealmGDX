extends SceneTree
## Builds every creature of data/creatures (and each outfit its `outfits` list names) into res://creatures/baked, so
## the game loads them in milliseconds. Run after editing that data; test_creatures' BAKED gate says when it is owed.
##   godot --headless --path game --script res://tools/creatures/bake_creatures.gd [-- only=horse,mule]

func _initialize() -> void:
	quit(1)                                # what fails below ends the run, red; without this Godot would idle on for ever
	var only: Array = []
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = Array(a.substr(5).split(","))
	CreatureLibrary.use_baked = false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CreatureLibrary.BAKED))
	var want := {}
	for id in CreatureSpec.species_ids():
		for outfits: Array in [[]] + (CreatureSpec.load_species(id).get("outfits", []) as Array).map(func(o: Variant) -> Array: return [o]):
			var key := CreatureLibrary.key_of(id, outfits)
			var path := CreatureLibrary.baked_path(key)
			want[path.get_file()] = true
			if not only.is_empty() and not only.has(id):
				continue
			var t0 := Time.get_ticks_msec()
			var m := CreatureLibrary.get_model(id, outfits)
			var err := ResourceSaver.save(m, path, ResourceSaver.FLAG_COMPRESS)
			print("%s: %d triangles, %d coats, built in %d ms, %d KB%s" % [key, m.triangles(), m.coats.size(), Time.get_ticks_msec() - t0,
				FileAccess.get_file_as_bytes(path).size() / 1024, "" if err == OK else " SAVE FAILED %d" % err])
	for f in DirAccess.get_files_at(CreatureLibrary.BAKED):
		if f.ends_with(".res") and not want.has(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(CreatureLibrary.BAKED.path_join(f)))
			print("removed %s" % f)
	quit(0)
