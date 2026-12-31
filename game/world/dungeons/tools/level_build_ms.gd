extends SceneTree
## What is dear in the build of a dungeon's level (ValleySiteDungeons.prepare's own laps), on one worker with nothing beside it.
## godot --headless --path game --script res://world/dungeons/tools/level_build_ms.gd -- [vis] [n=8]
## vis: with the meshes as in play (headless builds them too, they are only not drawn).

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var most := 8
	for s in a:
		if s.begins_with("n="):
			most = int(s.trim_prefix("n="))
	var sum := {}
	var n := 0
	var kinds: Array = (SiteDungeonPlanner.theme_kinds().kinds as Dictionary).keys()
	kinds.sort()
	for i in mini(most, kinds.size()):
		var plan := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "ms", seed = 7 + i, kind = String(kinds[i * kinds.size() / mini(most, kinds.size())]), tier = 2}), DungeonRoster.resolve_knobs({}))
		if (plan.get("levels", []) as Array).is_empty():
			continue
		var t := Time.get_ticks_msec()
		var p := ValleySiteDungeons.prepare(plan, 0, [], a.has("vis"))
		var ms: Dictionary = p.ms
		ms.erase("_at")
		n += 1
		for k: String in ms:
			sum[k] = float(sum.get(k, 0.0)) + float(ms[k])
		print("BUILD %-16s %6d ms  %s" % [String(plan.kind), Time.get_ticks_msec() - t, str(ms)])
	var all := 0.0
	for k: String in sum:
		all += float(sum[k])
	for k: String in sum:
		print("SHARE %-12s %7.0f ms a level, %4.1f %%" % [k, float(sum[k]) / maxi(n, 1), 100.0 * float(sum[k]) / all])
	quit()
