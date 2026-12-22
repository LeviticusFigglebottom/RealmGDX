extends SceneTree
## The proof bots, full mode (docs/cloud/db/BOTS.md): every kind x every size x every skill, results as JSON lines
## and the BOTS.md table. Headless, one Godot process, a sim clock.
##   godot --headless --path game --script res://world/dungeons/db/tools/run_db_bots.gd -- \
##     [--mode=full|ci] [--kinds=cave,mine] [--sizes=hold] [--skills=steady] [--setting=<delve setting id>] [--seeds=11,12] \
##     [--out=<results .jsonl>] [--md=<table .md>]
## Every row is printed as it finishes (BOT_ROW {json}); the table and the faults at the end (BOT_TABLE / BOT_FAULT).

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
	var path := _arg("out", "")
	if path != "":
		_out_f = FileAccess.open(path, FileAccess.WRITE)
	var vs := DelveBotRun.boot(setting)
	var world := DelveBotWorld.new()
	world.name = "DelveBotWorld"
	root.add_child(world)
	world.setup(vs)
	var results := DelveBotRun.play(world, rows, skills, cfg, setting, func(r: Dictionary) -> void:
		var js := JSON.stringify(DelveBotRun.json_safe(r))
		print("BOT_ROW " + js)
		if _out_f != null:
			_out_f.store_line(js)
			_out_f.flush())
	print("BOT_TABLE\n" + DelveBotRun.table_md(results))
	for f: Dictionary in DelveBotRun.faults(results, cfg):
		print("BOT_FAULT %s" % JSON.stringify(f))
	print("BOT_SUMMARY %s" % JSON.stringify(DelveBotRun.summary(results)))
	var md := _arg("md", "")
	if md != "":
		var mf := FileAccess.open(md, FileAccess.WRITE)
		mf.store_string(DelveBotRun.table_md(results) + "\n")
	world.release()
	root.remove_child(world)
	world.free()
	vs.release()
	print("BOTS done in %d ms" % (Time.get_ticks_msec() - t0))
	quit(0)
