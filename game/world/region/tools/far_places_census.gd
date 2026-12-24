extends SceneTree
## Which real towns and cities the Chronicle has round a journey's first settlement, by world and seed: the ground the far
## country's choice of places (RegionPlanner, rules `far`) stands on.
##   godot --headless --path game --script res://world/region/tools/far_places_census.gd -- seeds=1-10 presets=old_empire,dark_age


func _initialize() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	var span := String(args.get("seeds", "1-10")).split("-")
	var names: PackedStringArray = String(args.get("presets", "old_empire,dark_age,shattered_provinces,free_cities,frontier_colonies,daggerfall_classic")).split(",")
	for pn in names:
		for s in range(span[0].to_int(), span[span.size() - 1].to_int() + 1):
			var ch: Object = ClassDB.instantiate(&"Chronicle")
			ch.call(&"set_threads", 2)
			if not ch.call(&"create", DataRoot.preset_path(pn), s, DataRoot.schema_path()):
				print("CENSUS %s %d: %s" % [pn, s, str(ch.call(&"get_error"))])
				continue
			ch.call(&"run_years", 2)
			var rows: Array = ch.call(&"get_settlements")
			var hub: Dictionary = rows[0]
			for r: Dictionary in rows:
				if int(r["id"]) < int(hub["id"]):
					hub = r
			var tiers := {}
			var out: Array = []
			for r2: Dictionary in rows:
				tiers[int(r2["tier"])] = int(tiers.get(int(r2["tier"]), 0)) + 1
				if int(r2["id"]) != int(hub["id"]):
					var d := Vector2(int(r2["x"]) - int(hub["x"]), int(r2["z"]) - int(hub["z"]))
					out.append([d.length(), int(r2["tier"]), int(r2["population"]), d.normalized(), String(r2["name"])])
			out.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
			var line := "CENSUS %s %d n=%d hub_tier=%d tiers=%s |" % [pn, s, rows.size(), int(hub["tier"]), str(tiers)]
			for k in out.size():
				if k < 5 or int(out[k][1]) >= 2:
					line += " #%d:%.0f t%d p%d (%.1f,%.1f)" % [k, out[k][0], out[k][1], out[k][2], (out[k][3] as Vector2).x, (out[k][3] as Vector2).y]
			print(line)
	quit(0)
