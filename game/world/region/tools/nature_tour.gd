extends "res://world/region/tools/region_tour.gd"
## The nature lane's tour: for every biome of the plan the same spots each time (from the design alone, so a change of
## plants or trees never moves them): the road from a walker's eye and a rider's, a forest's edge, its inside, a meadow
## and a clearing. region_tour's arguments, with nature=1; `ids=a,b` keeps those biomes, `kinds=ride,walk,edge,inside,meadow,clearing` those views.
##   REALM_REGION=1 godot --path game --script res://world/region/tools/nature_tour.gd -- out=<dir> nature=1 ...

const EYE_WALK := 1.7
const EYE_RIDE := 2.7


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("nature="):
			_want["water"] = int(a.get_slice("=", 1))         # region_tour's hook for a list made from the design
	await super._run()


func _water_shots(d: RegionDesign, _n: int) -> Array:
	var ids: PackedStringArray = []
	var kinds: PackedStringArray = []
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("ids="):
			ids = a.substr(4).split(",", false)
		elif a.begins_with("kinds="):
			kinds = a.substr(6).split(",", false)
	if kinds.is_empty():
		kinds = ["ride", "edge", "inside", "meadow"]        # some 9 minutes for six biomes; also walk and clearing
	var out: Array = []
	for s: Dictionary in nature_shots(d):
		if (ids.is_empty() or ids.has(String(s["biome"]))) and (kinds.is_empty() or kinds.has(String(s["kind"]))):
			out.append(s)
	return out


## With every picture, what its draw calls are made of.
func _save(shot: String) -> void:
	var rid := root.get_viewport_rid()
	var row: Array = []
	for t: int in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
		row.append([RenderingServer.viewport_get_render_info(rid, t, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), RenderingServer.viewport_get_render_info(rid, t, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)])
	var gc := root.find_child("GroundCarpet", true, false)
	var ff := root.find_child("FloraField", true, false)
	print("nature_tour: %s view %s shadow %s fps %.0f carpet %s field %s" % [shot, row[0], row[1], Engine.get_frames_per_second(), gc.get(&"stats") if gc != null else {}, ff.get(&"stats") if ff != null else {}])
	await super._save(shot)


static func nature_shots(d: RegionDesign) -> Array:
	var o := PackedFloat64Array()
	o.resize(RegionDesign.O_N)
	var best := {}                                # "biome|kind" -> [score, at, look]
	var keep := func(b: int, kind: String, score: float, at: Vector2, look: Vector2) -> void:
		var k := "%02d|%s" % [b, kind]
		if score > float((best.get(k, [0.02]) as Array)[0]):
			best[k] = [score, at, look]
	var pure := func(p: Vector2) -> Array:
		var w := d.biome_weights(p.x, p.y)
		var top := 0
		for b in w.size():
			if w[b] > w[top]:
				top = b
		return [top, w[top] if not w.is_empty() else 0.0]
	var lim := d.half - 90.0
	# Roads: where the wood stands thickest by the way, 60 m of it ahead.
	for id: Variant in d.road_splines:
		var poly: PackedVector2Array = d.road_splines[id]
		for i in range(4, poly.size() - 8):
			var p := poly[i]
			if maxf(absf(p.x), absf(p.y)) < 320.0 or maxf(absf(p.x), absf(p.y)) > lim or p.distance_to(poly[i + 1]) < 0.01:
				continue
			var j := i
			while j < poly.size() - 1 and poly[j].distance_to(p) < 34.0:
				j += 1
			var q := poly[j]
			if d.pads_height(p.x, p.y, -999.0) != -999.0 or d.pads_height(q.x, q.y, -999.0) != -999.0:
				continue
			var a: Array = pure.call(p)
			var b2: Array = pure.call(q)
			if int(a[0]) != int(b2[0]):
				continue
			keep.call(int(a[0]), "road", float(a[1]) * float(b2[1]) * (0.4 + d.woods(q.x, q.y)), p, q)
	var z := -lim
	while z <= lim:
		var x := -lim
		while x <= lim:
			var p := Vector2(x, z)
			x += 30.0
			if maxf(absf(p.x), absf(p.y)) < 330.0 or d.water_at(p.x, p.y) > -900.0 or d.pads_height(p.x, p.y, -999.0) != -999.0:
				continue
			d.node(p.x, p.y, o)
			if o[RegionDesign.O_ROAD] < 12.0 or o[RegionDesign.O_EDGE] < 24.0 or o[RegionDesign.O_RISE] > 25.0:
				continue
			var w0 := o[RegionDesign.O_FOREST]
			var a: Array = pure.call(p)
			var h0 := d.design_height(p.x, p.y)
			var ring := 0.0
			var up := Vector2.RIGHT
			var hi := -1.0
			var flat := Vector2.RIGHT
			var lo := INF
			for k in 8:
				var u := Vector2.from_angle(TAU * float(k) / 8.0)
				var wk := d.woods(p.x + u.x * 30.0, p.y + u.y * 30.0)
				ring += wk / 8.0
				if wk > hi:
					hi = wk
					up = u
				var st := absf(d.design_height(p.x + u.x * 14.0, p.y + u.y * 14.0) - h0) + absf(d.design_height(p.x + u.x * 30.0, p.y + u.y * 30.0) - h0) * 0.5
				if st < lo:
					lo = st
					flat = u
			var ease := float(a[1]) / (1.0 + lo * 0.25)
			keep.call(int(a[0]), "inside", ease * w0 * minf(ring, w0), p, p + flat * 30.0)
			keep.call(int(a[0]), "edge", ease * (hi - w0) * (1.0 - w0), p, p + up * 30.0)
			keep.call(int(a[0]), "meadow", ease * (1.0 - w0) * (1.0 - ring), p, p + flat * 40.0)
			keep.call(int(a[0]), "clearing", ease * maxf(ring - w0, 0.0) * 2.0, p, p + flat * 25.0)
		z += 30.0
	var ks := best.keys()
	ks.sort()
	var out: Array = []
	for k: String in ks:
		var id := String(d.biome_ids[int(k.get_slice("|", 0))])
		var kind := k.get_slice("|", 1)
		var b: Array = best[k]
		var row := {"name": "%s_%s" % [id, kind], "biome": id, "kind": kind, "at": b[1], "look": b[2], "h": EYE_WALK, "lh": 1.2,
			"note": "score %.2f" % float(b[0])}
		if kind == "road":
			row["name"] = "%s_road_walk" % id
			row["kind"] = "walk"
			out.append(row)
			row = row.duplicate()
			row["name"] = "%s_road_ride" % id
			row["kind"] = "ride"
			row["h"] = EYE_RIDE
		out.append(row)
	return out
