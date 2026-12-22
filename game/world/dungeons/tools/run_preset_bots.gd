extends SceneTree
## The proof bots (docs/cloud/db/BOTS.md) in the dungeons laid out by hand: every preset x the skills x the delve
## settings, one session a setting. Rows as BOT_ROW {json}, then the table and what the bots call unfair or dull.
##   godot --headless --path game --script res://world/dungeons/tools/run_preset_bots.gd -- \
##     [--ids=a,b] [--skills=steady,expert] [--settings=story,wayfarer,...] [--seeds=11] [--out=<rows .jsonl>]


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _list(name: String, def: Array) -> Array:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % name):
			return Array(a.substr(name.length() + 3).split(",", false))
	return def


func _run() -> void:
	var cfg := DelveBotRun.config()
	var ids := _list("ids", SitePreset.ids())
	var out := _list("out", [])
	var f: FileAccess = FileAccess.open(String(out[0]), FileAccess.WRITE) if not out.is_empty() else null
	var results: Array = []
	for setting: Variant in _list("settings", DelveBotRun.settings()):
		var vs := DelveBotRun.boot(String(setting))
		var world := DelveBotWorld.new()
		world.name = "DelveBotWorld"
		root.add_child(world)
		world.setup(vs)
		var rows: Array = []
		for id: Variant in ids:
			for sd: Variant in _list("seeds", ["11"]):
				var D := SitePreset.doc(String(id))
				rows.append({kind = String(D.kind), size = String(D.size), tier = int(D.tier), seed = int(sd), preset = String(id), size_own = false,
					minutes_band = SiteSize.minutes({size = String(D.size), tier = int(D.tier)})})
		results.append_array(DelveBotRun.play(world, rows, _list("skills", ["steady", "expert"]), cfg, String(setting), func(r: Dictionary) -> void:
			var js := JSON.stringify(DelveBotRun.json_safe(r))
			print("BOT_ROW " + js)
			if f != null:
				f.store_line(js)
				f.flush()))
		world.release()
		root.remove_child(world)
		world.free()
		vs.release()
	print("BOT_TABLE\n" + DelveBotRun.table_md(results))
	for x: Dictionary in DelveBotRun.faults(results, cfg):
		print("BOT_FAULT %s" % JSON.stringify(x))
	quit(0)
