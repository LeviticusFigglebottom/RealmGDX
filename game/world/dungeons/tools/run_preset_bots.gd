extends SceneTree
## The proof bots (docs/cloud/db/BOTS.md) in the dungeons laid out by hand: every preset x the skills x the delve
## settings, one session a setting. Rows as BOT_ROW {json}, then the table and what the bots call unfair or dull.
##   godot --headless --path game --script res://world/dungeons/tools/run_preset_bots.gd -- \
##     [--ids=a,b] [--skills=steady,expert] [--settings=story,wayfarer,...] [--seeds=11]
##     [--generated]   the same kinds, sizes and tiers as the planner makes them, to compare with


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
				rows.append({kind = String(D.kind), size = String(D.size), tier = int(D.tier), seed = int(sd), preset = "" if OS.get_cmdline_user_args().has("--generated") else String(id), size_own = false,
					minutes_band = SiteSize.minutes({size = String(D.size), tier = int(D.tier)})})
		results.append_array(DelveBotRun.play(world, rows, _list("skills", ["steady", "expert"]), cfg, String(setting), func(r: Dictionary) -> void:
			print("BOT_ROW " + JSON.stringify(DelveBotRun.json_safe(r)))))
		var cat := SiteLootCatalog.get_default()
		for id2: Variant in ids:
			var relic := cat.relic_of(String(id2))
			print("BOT_RELIC %s %s: %s %s" % [String(setting), String(id2), String(cat.row("uniques", relic).get("name", "")),
				"found" if SiteLootBook.is_taken(SiteDungeonSave.of(vs), relic) else "NOT FOUND"])
		world.release()
		root.remove_child(world)
		world.free()
		vs.release()
	print("BOT_TABLE\n" + DelveBotRun.table_md(results))
	for x: Dictionary in DelveBotRun.faults(results, cfg):
		print("BOT_FAULT %s" % JSON.stringify(x))
	quit(0)
