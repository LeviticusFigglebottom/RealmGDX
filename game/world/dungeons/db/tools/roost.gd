extends SceneTree
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var knobs := DungeonRoster.resolve_knobs({})
	for tier: int in [3, 4, 5, 6]:
		var p := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "site_11", seed = 95128562, kind = "dragon_roost", tier = tier}), knobs)
		var b := SiteDungeonBuilder.build_level(p, 0)
		var w := SiteDungeonWalk.lint(b)
		print("ROOST tier %d levels %d ok %s %s" % [tier, (p.levels as Array).size(), w.ok, w.violations])
		var rm: Dictionary = (b.rooms as Dictionary).get("L0R04", {})
		print("  room ", rm)
		var mp: Dictionary = (b.mission_points as Dictionary).get("set_piece:L0R04", {})
		print("  point ", mp, " origin ", b.get("origin"))
		if mp.is_empty() or w.ok:
			continue
		var v: VoxelVolume = b.volume
		var c: Vector3i = (mp.pos as Vector3i) - (b.origin as Vector3i)
		for dy in [-14, -10, -6, -3, -2, -1, 0, 1, 2, 3, 4, 8, 16]:
			var line := ""
			for x in range(-30, 31, 2):
				line += "." if v.get_voxel(c.x + x, c.y + dy, c.z) == 0 else "#"
			print("  y%+d %s" % [dy, line])
	quit(0)
