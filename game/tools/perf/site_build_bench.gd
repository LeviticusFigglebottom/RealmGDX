extends SceneTree
## Time to build one level of each site dungeon kind, alone on one thread, and where it goes (the builder's own phases).
## godot --headless --path game --script res://tools/perf/site_build_bench.gd -- [kinds=a,b] [seed=321] [tier=3]

func _initialize() -> void:
	var a := {"seed": "321", "tier": "3", "kinds": ""}
	for s: String in OS.get_cmdline_user_args():
		if s.contains("="):
			a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	var kinds: Array = Array(String(a.kinds).split(",", false))
	if kinds.is_empty():
		kinds = (SiteDungeonPlanner.theme_kinds().kinds as Dictionary).keys()
	SiteDungeonBuilder.species_family("")
	for kind: String in kinds:
		var p := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "b", seed = int(a.seed), kind = kind, tier = int(a.tier), biome = "mixed_forest"}),
			DungeonRoster.resolve_knobs({"dungeon.depth": [1, 6]}), SiteDungeonPlanner.rules(), SiteDungeonPlanner.theme_kinds())
		var t0 := Time.get_ticks_usec()
		var b := SiteDungeonBuilder.build_level(p, 0)
		var t1 := Time.get_ticks_usec()
		var w := SiteDungeonWalk.lint(b, p, 0, {keep_reach = true})
		var t2 := Time.get_ticks_usec()
		var prof: Dictionary = b.get("ms", {})
		var ks := prof.keys()
		ks.sort_custom(func(x: String, y: String) -> bool: return float(prof[x]) > float(prof[y]))
		print("BENCH %-14s %s rooms %d  build %d ms  walk %d ms  | %s" % [kind, (b.volume as VoxelVolume).get_size(), (p.levels[0].rooms as Dictionary).size(), (t1 - t0) / 1000, (t2 - t1) / 1000,
			", ".join(ks.slice(0, 7).map(func(x: String) -> String: return "%s %d" % [x, int(prof[x])]))])
	print("SUMMARY bench done")
	quit()
