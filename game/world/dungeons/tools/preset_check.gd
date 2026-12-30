extends SceneTree
## A dungeon laid out by hand, checked while it is being written (docs/cloud/db/HANDMADE.md "How one is written"): its
## plan drawn in letters level by level, the plan lint, every level built and walked, the room to fight in, the view, the
## puzzles and secrets, and one play of it from door to door behind shut doors (SitePresetProof).
##   godot --headless --path game --script res://world/dungeons/tools/preset_check.gd -- [--ids=a,b] [--draw] [--lint]
##     [--seeds=4242,7:taiga]   the dressing is drawn on the site's own seed and biome: every one must hold


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var ids: Array = SitePreset.ids()
	for x: String in a:
		if x.begins_with("--ids="):
			ids = Array(x.substr(6).split(","))
	var seeds: Array = ["4242:mixed_forest"]
	for x: String in a:
		if x.begins_with("--seeds="):
			seeds = Array(x.substr(8).split(","))
	var bad := 0
	for sb: String in seeds:
		for id: String in ids:
			bad += _one(a, id, int(sb.get_slice(":", 0)), sb.get_slice(":", 1) if sb.contains(":") else "mixed_forest")
	print("PRESET CHECK faults=%d" % bad)
	quit(1 if bad > 0 else 0)


func _one(a: PackedStringArray, id: String, seed_v: int, biome: String) -> int:
	var bad := 0
	for _once in 1:
		var p := SitePresetProof.plan_for(id, seed_v, biome)
		if p.is_empty():
			print("%s: NO PLAN" % id)
			bad += 1
			continue
		print("== %s (seed %d, %s): %s, %d rooms, %d levels, digest %s" % [id, seed_v, biome, SiteDungeonStory.title_name(p), int(p.stats.rooms), int(p.stats.levels), String(p.digest).left(12)])
		if a.has("--draw"):
			for li in (p.levels as Array).size():
				print(SitePresetProof.draw(p, li))
		var pl := SitePresetProof.plan_faults(p)
		print("  plan: %s" % ("ok" if pl.is_empty() else str(pl)))
		bad += pl.size()
		if a.has("--lint"):
			continue
		var t := Time.get_ticks_msec()
		var built := SitePresetProof.build(p)
		print("  built in %d ms, the end seen from %d places in the first room" % [Time.get_ticks_msec() - t, SitePresetProof.sight(p, built[0])])
		if ((p.levels[0] as Dictionary).rooms.get(String(p.mission.boss.room), {}) as Dictionary).has("steps"):
			var st := SitePresetProof.steps_of(p, built)
			print("  steps: %d down, %d wide, risers %d, %d high over them, disc %d, %d stands (%d off the walked floor), %d out of his reach%s" % [int(st.fall), int(st.w),
				int(st.riser), int(st.head), int(st.disc), int(st.stands), int(st.jumped), int(st.safe), "" if (st.faults as Array).is_empty() else ": %s" % str(st.faults)])
			bad += (st.faults as Array).size()
		for part: Array in [["walk", SitePresetProof.walk_faults(p, built)], ["shortcut", SitePresetProof.shortcut_faults(p, built)], ["space", SitePresetProof.space_faults(p, built)],
				["view", SitePresetProof.view_faults(p, built)], ["play", SitePresetProof.play(p, built).why]]:
			print("  %s: %s" % [part[0], "ok" if (part[1] as Array).is_empty() else str(part[1])])
			bad += (part[1] as Array).size()
	return bad
