extends SceneTree
## Headless: the town's plan as JSON for a top-down map (tools/visual_audit/town_map.py draws it).
##   godot --headless --path game --script res://tools/visual_audit/town_map_dump.gd -- out=<file.json> [r=70]
## Writes every site (id, type, pos, rot, half, radius) and, on a 0.5 m grid within r of the crossroads, the
## ground's material id and height and the road-edge distance.

func _initialize() -> void:
	var out := "user://town_map.json"
	var rr := 70.0
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		elif a.begins_with("r="):
			rr = float(a.substr(2))
	var lb := ValleyLandscapeBuilder.new()
	lb.prepare(1, &"temperate_meadow", false)
	var f: RefCounted = lb.voxel_field
	var sites: Array = []
	for st: Dictionary in lb.site_plan.sites:
		var p: Vector2 = st["pos"]
		if p.length() > rr + 10.0:
			continue
		var h: Vector2 = st.get("half", Vector2.ZERO)
		sites.append({"id": st["id"], "type": st["type"], "x": p.x, "z": p.y, "rot": st["rot"], "hx": h.x, "hz": h.y, "r": st["radius"]})
	var grid: Array = []
	var n := int(rr * 4.0)
	for j in n:
		var row: Array = []
		var z := -rr + (float(j) + 0.5) * 0.5
		for i in n:
			var x := -rr + (float(i) + 0.5) * 0.5
			row.append([f.call("mat_at", x, z), snappedf(float(f.call("height_at", x, z)), 0.01), snappedf(float(f.call("road_edge_at", x, z)), 0.1)])
		grid.append(row)
	var fa := FileAccess.open(out, FileAccess.WRITE)
	fa.store_string(JSON.stringify({"r": rr, "sites": sites, "grid": grid, "trees": lb.site_plan.town_trees.map(func(t: Dictionary) -> Array: return [(t["pos"] as Vector2).x, (t["pos"] as Vector2).y])}))
	fa.close()
	print("town_map_dump: %d sites -> %s" % [sites.size(), out])
	quit()
