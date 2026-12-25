extends SceneTree
## The proof bots, full mode (docs/cloud/db/BOTS.md): every kind x every size x every skill, results as JSON lines
## and the BOTS.md table. Headless, one Godot process, a sim clock.
##   godot --headless --path game --script res://world/dungeons/db/tools/run_db_bots.gd -- \
##     [--mode=full|ci] [--kinds=cave,mine] [--sizes=hold] [--skills=steady] [--setting=<delve setting id>] [--seeds=11,12] \
##     [--out=<results .jsonl>] [--md=<docs/cloud/db/BOTS.md>] [--from=<results .jsonl>]
## Every row is printed as it finishes (BOT_ROW {json}); the table and the faults at the end (BOT_TABLE / BOT_FAULT).
## --md writes the results (per skill, every row, the faults, the bands) between the `<!-- bots:results -->` and
## `<!-- /bots:results -->` marks of that file (res:// or a path from the game folder); --from renders a run already
## made (its JSON lines) without playing again.

var _out_f: FileAccess = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _arg(name: String, def := "") -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % name):
			return a.substr(name.length() + 3)
	return def


func _list(name: String) -> Array:
	var v := _arg(name)
	if v == "":
		return []
	var out: Array = []
	for x: String in v.split(",", false):
		out.append(x.strip_edges())
	return out


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	var cfg := DelveBotRun.config()
	var mode := _arg("mode", "full")
	var setting := _arg("setting", "")
	SitePosts.dealt = _arg("posts", "1") != "0"       # 0: without what POSTS.md adds (the row before)
	var opts := {}
	if not _list("kinds").is_empty():
		opts["kinds"] = _list("kinds")
	if not _list("sizes").is_empty():
		opts["sizes"] = _list("sizes")
	if not _list("seeds").is_empty():
		var s: Array = []
		for x: String in _list("seeds"):
			s.append(int(x))
		opts["seeds"] = s
	var skills: Array = _list("skills")
	if skills.is_empty():
		skills = ((cfg.get("sample", {}) as Dictionary).get(mode, {}) as Dictionary).get("skills", ["novice", "steady", "expert"])
	var rows := DelveBotRun.sample(mode, cfg, opts)
	print("BOTS mode=%s kinds=%d sizes=%s rows=%d skills=%s setting=%s" % [mode, DelveBotRun.kinds().size(),
		str(DelveBotRun.sizes(cfg).map(func(b: Dictionary) -> String: return String(b.id))), rows.size(), str(skills), setting])
	var results: Array = []
	var vs: ValleySession = null
	var world: DelveBotWorld = null
	if _arg("from", "") != "":
		var f := FileAccess.open(_arg("from", ""), FileAccess.READ)
		while f != null and not f.eof_reached():
			var line := f.get_line().strip_edges()
			if line != "":
				results.append(JSON.parse_string(line))
	else:
		var path := _arg("out", "")
		if path != "":
			_out_f = FileAccess.open(path, FileAccess.WRITE)
		vs = DelveBotRun.boot(setting)
		world = DelveBotWorld.new()
		world.name = "DelveBotWorld"
		root.add_child(world)
		world.setup(vs)
		results = DelveBotRun.play(world, rows, skills, cfg, setting, func(r: Dictionary) -> void:
			var js := JSON.stringify(DelveBotRun.json_safe(r))
			print("BOT_ROW " + js)
			if _out_f != null:
				_out_f.store_line(js)
				_out_f.flush())
	if _arg("replay", "") == "1" and world != null:
		var rs: Array = _list("replay_skills") if not _list("replay_skills").is_empty() else skills
		var again := DelveBotRun.play(world, rows, rs, cfg, setting, Callable(), "_again")
		var orig: Array = results.filter(func(r: Dictionary) -> bool: return rs.has(String(r.skill)))
		for i in mini(again.size(), orig.size()):
			var results_i: Dictionary = orig[i]
			for k: Variant in results_i.keys():
				if String(k) in ["wall_ms", "site_id"]:
					continue
				if JSON.stringify(DelveBotRun.json_safe({v = results_i[k]})) != JSON.stringify(DelveBotRun.json_safe({v = (again[i] as Dictionary).get(k)})):
					print("BOT_REPLAY_DIFF %s %s: %s vs %s" % [String(results_i.site_id), String(k), str(results_i[k]), str((again[i] as Dictionary).get(k))])
	print("BOT_TABLE\n" + DelveBotRun.table_md(results))
	for f: Dictionary in DelveBotRun.faults(results, cfg):
		print("BOT_FAULT %s" % JSON.stringify(f))
	print("BOT_SUMMARY %s" % JSON.stringify(DelveBotRun.summary(results)))
	var md := _arg("md", "")
	if md != "":
		var ok := DelveBotRun.write_md(md, DelveBotRun.report_md(results, cfg, mode, setting))
		print("BOTS wrote %s: %s" % [md, str(ok)])
	if world != null:
		world.release()
		root.remove_child(world)
		world.free()
	if vs != null:
		vs.release()
	print("BOTS done in %d ms" % (Time.get_ticks_msec() - t0))
	quit(0)
