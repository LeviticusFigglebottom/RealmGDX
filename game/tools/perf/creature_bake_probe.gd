extends SceneTree
## P1 perf (round nine): is every baked creature in game/creatures/baked still current? CreatureLibrary uses a baked
## model only when its source hash matches the creature's data; a stale bake is rebuilt (meshed and painted) on the
## main thread at every launch. Prints each bake's state and how long loading it (or rebuilding it) takes.
##   godot --headless --path game --script res://tools/perf/creature_bake_probe.gd


func _initialize() -> void:
	var stale := 0
	for f: String in DirAccess.get_files_at(CreatureLibrary.BAKED):
		if not f.ends_with(".res"):
			continue
		var t0 := Time.get_ticks_usec()
		var b := ResourceLoader.load(CreatureLibrary.BAKED.path_join(f), "", ResourceLoader.CACHE_MODE_IGNORE) as CreatureModel
		var t1 := Time.get_ticks_usec()
		if b == null:
			print("BAKE_PROBE %s: not a CreatureModel" % f)
			continue
		var parts := b.key.split("+")
		var outfits: Array = []
		for i in range(1, parts.size()):
			outfits.append(parts[i])
		var spec := CreatureLibrary.spec_of(parts[0], outfits)
		var src := CreatureLibrary.source_hash(spec)
		var ok := src == b.source
		var rebuild_ms := 0.0
		if not ok:
			stale += 1
			var t2 := Time.get_ticks_usec()
			CreatureLibrary.build(b.key, spec)
			rebuild_ms = (Time.get_ticks_usec() - t2) / 1000.0
		print("BAKE_PROBE %-24s %s load %.1f ms%s" % [b.key, "current" if ok else "STALE", (t1 - t0) / 1000.0,
			"" if ok else ", rebuilt at launch in %.0f ms" % rebuild_ms])
	print("BAKE_PROBE stale %d" % stale)
	quit(0)
