extends SceneTree
## Writes data/themes/<theme>/dungeons/mouth_pieces.json: what each entrance piece takes of the land (SiteMouths.measure).
## To be run again when SiteDungeonEntrance, SiteEntranceKinds or entrances.json changes (test_db_mouths says so).
##   godot --headless --path game --script res://world/dungeons/db/tools/bake_mouths.gd [-- --only=<entrance id>]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var only := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7)
	var jobs: Array = []
	var eids: Array = (SiteDungeonEntrance.data().entrances as Dictionary).keys()
	eids.sort()
	for eid: String in eids:
		if only != "" and eid != only:
			continue
		for band: String in SiteMouths.BANDS:
			for tier in range(int(SiteMouths.BANDS[band][0]), int(SiteMouths.BANDS[band][1]) + 1):
				for k in SiteMouths.KS:
					jobs.append([eid, band, tier, k, 1])
					if ((SiteDungeonEntrance.data().entrances as Dictionary)[eid] as Dictionary).has("later"):
						jobs.append([eid, band, tier, k, 2])
	var rows: Array = []
	rows.resize(jobs.size())
	var t0 := Time.get_ticks_msec()
	var task := WorkerThreadPool.add_group_task(func(i: int) -> void:
		var j: Array = jobs[i]
		rows[i] = SiteMouths.measure(SiteMouths.grow({entrance_piece = j[0], seed = SiteMouths.seed_of(j[0], j[1], j[2], j[3]), tier = j[2],
			family = "temperate", culture = "", size = j[1], look = j[4]})), jobs.size())
	WorkerThreadPool.wait_for_group_task_completion(task)
	var path := DataRoot.dir().path_join("themes/%s" % ThemeData.active_id()).path_join(SiteMouths.TABLE)
	var pieces := {}
	if only != "":
		pieces = SiteMouths.table().duplicate(true)
	for i in jobs.size():
		var key := SiteMouths.row_key(jobs[i][0], jobs[i][1], jobs[i][2], jobs[i][3])
		if int(jobs[i][4]) == 1:
			pieces[key] = rows[i]
		elif JSON.stringify(rows[i], "", true) != JSON.stringify(pieces[key], "", true):      # its own row only where the later look takes other ground
			pieces[key + SiteMouths.LATER] = rows[i]
		else:
			pieces.erase(key + SiteMouths.LATER)
	var keys := pieces.keys()
	keys.sort()
	var L: Array[String] = []
	for k2: String in keys:
		L.append("  %s: %s" % [JSON.stringify(k2), JSON.stringify(pieces[k2], "", true)])
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("{\n \"format\": \"realm-dungeon-mouths\",\n \"schema_version\": 1,\n \"doc\": %s,\n \"pieces\": {\n%s\n }\n}\n" % [
		JSON.stringify("Written by game/world/dungeons/db/tools/bake_mouths.gd; do not edit. What each entrance piece takes of the land, in voxels (16 a metre) from its middle: half extents, the mouth before its first step, the foot of the way in, the cut under its stair and its depth. Key: entrance|band|tier|which."),
		",\n".join(L)])
	f.close()
	print("BAKED %d pieces in %.0f s -> %s" % [jobs.size(), (Time.get_ticks_msec() - t0) / 1000.0, path])
	quit()
