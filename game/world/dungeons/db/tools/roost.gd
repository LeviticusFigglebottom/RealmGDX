extends SceneTree
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var knobs := DungeonRoster.resolve_knobs({})
	for tier: int in [3]:
		var p := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "site_11", seed = 95128562, kind = "dragon_roost", tier = tier}), knobs)
		var b := SiteDungeonBuilder.build_level(p, 0)
		SiteLive.site(p)
		var L: Dictionary = p.levels[0]
		print("  before the riddles: ", SiteDungeonWalk.lint(b, p, 0).violations)
		var was: PackedByteArray = (b.volume as VoxelVolume).get_data()
		SitePuzzlePieces.lay(b, p, 0)
		var now: PackedByteArray = (b.volume as VoxelVolume).get_data()
		var w := SiteDungeonWalk.lint(b, p, 0, {keep_reach = true})
		print("  puzzles ", (SiteLive.site(p).get("puzzles", []) as Array).map(func(z: Dictionary) -> String: return "%s %s %s" % [z.get("id"), z.get("room"), z.get("family", z.get("kind"))]))
		print("ROOST tier %d levels %d ok %s %s" % [tier, (p.levels as Array).size(), w.ok, w.violations])
		var rm: Dictionary = (b.rooms as Dictionary).get("L0R04", {})
		print("  room ", rm)
		var mp: Dictionary = (b.mission_points as Dictionary).get("set_piece:L0R04", {})
		print("  point ", mp, " origin ", b.get("origin"))
		if mp.is_empty() or w.ok:
			continue
		var v: VoxelVolume = b.volume
		var c: Vector3i = (mp.pos as Vector3i) - (b.origin as Vector3i)
		var R: Dictionary = w.reach
		for z in range(-40, 41, 4):
			var row := ""
			for x in range(-40, 41, 2):
				var got := false
				for y in range(-3, 5):
					got = got or R.has(c + Vector3i(x, y, z))
				var top := 0
				for y in range(0, 40):
					if v.get_voxel(c.x + x, c.y + y, c.z + z) != 0:
						top = y + 1
				row += "o" if got else ("#" if top > 3 else ("_" if v.get_voxel(c.x + x, c.y - 1, c.z + z) != 0 else " "))
			print("  z%+d %s" % [z, row])
		for dy in [-14, -10, -6, -3, -2, -1, 0, 1, 2, 3, 4, 8, 16]:
			var line := ""
			for x in range(-30, 31, 2):
				line += "." if v.get_voxel(c.x + x, c.y + dy, c.z) == 0 else "#"
			print("  y%+d %s" % [dy, line])
	quit(0)
