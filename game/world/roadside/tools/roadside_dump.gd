extends SceneTree
## Dumps the roadside of two seeds as JSON for the top-down pictures (tools/roadside_map.py draws them).
## REALM_ROADSIDE_DUMP=<dir> godot --headless --path game --script res://world/roadside/tools/roadside_dump.gd


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := OS.get_environment("REALM_ROADSIDE_DUMP")
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "build_visuals": false, "build_dungeon": false, "build_nav": false})
	var rg: RegionPager = vw.region
	for sd: int in [rg.seed_val, rg.seed_val + 41]:
		var d := rg.design
		if sd != rg.seed_val:
			d = RegionDesign.new()
			d.setup(vw.landscape, sd, RegionDesign.make_plan(sd), rg.use_native)
		var rs := RegionRoadside.new()
		rs.setup(d, sd, {"hub_culture": "hearthfolk"})
		var cell := 8.0
		var h := d.half
		var n := int(2.0 * h / cell) + 1
		var hs: Array = []
		var wet: Array = []
		for j in n:
			var xs := PackedFloat64Array()
			var zs := PackedFloat64Array()
			for i in n:
				xs.append(-h + float(i) * cell)
				zs.append(-h + float(j) * cell)
			var row := d.design_heights(xs, zs)
			hs.append(Array(row).map(func(v: float) -> float: return snappedf(v, 0.1)))
			var wr: Array = []
			for i in n:
				wr.append(1 if d._query_river_info(xs[i], zs[i]).x < 0.0 else 0)
			wet.append(wr)
		var roads: Array = []
		for rd: Dictionary in d.plan["roads"]:
			roads.append({"id": rd["id"], "kind": rd["kind"], "basin": rd["basin"], "hw": rd["half_width"],
				"pts": Array(rd["points"] as PackedVector2Array).map(func(p: Vector2) -> Array: return [p.x, p.y])})
		var items: Array = []
		for it: Dictionary in rs.items:
			var e := {"kind": it["kind"], "pos": [(it["pos"] as Vector2).x, (it["pos"] as Vector2).y], "culture": it["culture"], "prefab": it["prefab"], "text": it.get("text", ""), "y": snappedf(d.sample_height((it["pos"] as Vector2).x, (it["pos"] as Vector2).y), 0.1),
				"face": [(it["face"] as Vector2).x, (it["face"] as Vector2).y], "node": it.get("node", "")}
			if it.has("arms"):
				e["arms"] = (it["arms"] as Array).map(func(a: Dictionary) -> Dictionary: return {"dir": [(a["dir"] as Vector2).x, (a["dir"] as Vector2).y], "text": a["text"]})
			items.append(e)
		var trav: Array = []
		for k in 6:
			var t := 600.0 * 3.0 + float(k) * 90.0
			for i in rs.travellers.roster.size():
				for m: Dictionary in rs.travellers.members(i, t):
					trav.append({"kind": rs.travellers.roster[i]["kind"], "what": m["what"], "pos": [(m["pos"] as Vector2).x, (m["pos"] as Vector2).y], "k": k})
		var places: Array = []
		for pid: String in rs.places:
			var pl: Dictionary = rs.places[pid]
			places.append({"id": pid, "name": pl["name"], "culture": pl["culture"], "pos": [(pl["pos"] as Vector2).x, (pl["pos"] as Vector2).y], "r": pl["radius"]})
		var doc := {"seed": sd, "half": h, "cell": cell, "n": n, "h": hs, "wet": wet, "roads": roads, "items": items, "travellers": trav, "places": places,
			"river": Array(d.plan["river"]["points"] as PackedVector2Array).map(func(p: Vector2) -> Array: return [p.x, p.y]),
			"digest": rs.digest()}
		var f := FileAccess.open(out_dir.path_join("roadside_seed_%d.json" % sd), FileAccess.WRITE)
		f.store_string(JSON.stringify(doc))
		f.close()
		print("dumped seed %d: %d items" % [sd, rs.items.size()])
	vw.queue_free()
	quit(0)
