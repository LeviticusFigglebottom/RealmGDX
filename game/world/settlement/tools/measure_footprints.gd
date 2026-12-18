extends SceneTree
## Measures the real half extents (m, local x across, z front to back) of every building type the settlement rules
## place, over a few seeds, cultures, biomes and wealths, and compares them with `footprints` in
## data/world/settlement_rules.json (the planner keeps plots apart by that table):
##   godot --headless --path game --script res://world/settlement/tools/measure_footprints.gd [-- seeds=3]
## Prints one line per type: table, measured max, and OK or SMALL (the table must be at least the measured size).

const Craft := preload("res://world/grammar/voxel_craft.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var n := 3
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			n = a.substr(6).to_int()
	var r := SettlementPlanner.rules()
	var fps: Dictionary = r["footprints"]
	var styles := [{"culture": "hearthfolk", "biome": "temperate_meadow", "wealth": 1},
		{"culture": "fjordfolk", "biome": "pine_upland", "wealth": 2}, {"culture": "fenfolk", "biome": "fen", "wealth": 0},
		{"culture": "hedgefolk", "biome": "deepwood", "wealth": 3}]
	var craft := Craft.new()
	var small := 0
	for type: String in fps:
		var mx := Vector2.ZERO
		var ms := 0.0
		for k in n:
			var st: Dictionary = styles[k % styles.size()]
			var t0 := Time.get_ticks_msec()
			var pf := craft.finish_structure(craft.grow_structure(type, 101 + k * 13, st))
			ms = maxf(ms, float(Time.get_ticks_msec() - t0))
			var aabb := (pf["mesh"] as ArrayMesh).get_aabb()
			# Half extents round the prefab's origin (the site's position), so an off-centre lean-to counts.
			mx.x = maxf(mx.x, maxf(-aabb.position.x, aabb.end.x))
			mx.y = maxf(mx.y, maxf(-aabb.position.z, aabb.end.z))
		var tb := Vector2(float(fps[type][0]), float(fps[type][1]))
		var ok := tb.x + 0.01 >= mx.x and tb.y + 0.01 >= mx.y
		if not ok:
			small += 1
		print("footprint %-16s table (%.2f, %.2f) measured (%.2f, %.2f) %s  [slowest grow %.0f ms]" % [type, tb.x, tb.y, mx.x, mx.y, "OK" if ok else "SMALL", ms])
	print("FOOTPRINTS: %d too small" % small)
	quit(0 if small == 0 else 1)
