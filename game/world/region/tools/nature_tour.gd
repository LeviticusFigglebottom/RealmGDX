extends "res://world/region/tools/region_tour.gd"
## The nature lane's tour: for every biome of the plan the same spots each time (from the design alone, so a change of
## plants or trees never moves them): the road from a walker's eye and a rider's, a forest's edge, its inside, a meadow
## and a clearing. region_tour's arguments, with nature=1; `ids=a,b` keeps those biomes, `kinds=ride,walk,edge,path,inside,meadow,clearing` those views; `kinds=home` is Belorgard,
## `kinds=sheet` the four pictures a biome is judged by (_sheet_shots).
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
	if kinds.has("home"):
		return _home_shots() + (_mood_shots(d, ids) if kinds.has("moods") else [])
	if kinds.has("pieces") or kinds.has("moods"):
		return _piece_shots(d) if kinds.has("pieces") else _mood_shots(d, ids)
	if kinds.has("sheet"):
		return _sheet_shots(d, ids)
	if kinds.is_empty():
		kinds = ["ride", "edge", "path", "meadow"]        # some 9 minutes for six biomes; also walk and clearing
	var out: Array = []
	for s: Dictionary in nature_shots(d):
		if (ids.is_empty() or ids.has(String(s["biome"]))) and (kinds.is_empty() or kinds.has(String(s["kind"]))):
			out.append(s)
	return out


## Four pictures to judge a biome by (kinds=sheet): from afar, at a walk, at the feet, and at dusk by the wood's edge.
func _sheet_shots(d: RegionDesign, ids: PackedStringArray) -> Array:
	var by := {}
	for s: Dictionary in nature_shots(d):
		by["%s|%s" % [s["biome"], s["kind"]]] = s
	var out: Array = []
	for id: String in ids:
		var open: Dictionary = by.get(id + "|meadow", by.get(id + "|clearing", {}))
		var edge: Dictionary = by.get(id + "|edge", by.get(id + "|inside", open))
		if open.is_empty():
			print("nature_tour: the plan has no open place in %s" % id)
			continue
		var walk: Dictionary = by.get(id + "|walk", edge)
		var at: Vector2 = open["at"]
		var to := ((open["look"] as Vector2) - at).normalized()
		out.append({"name": "%s_1_afar" % id, "biome": id, "at": at, "look": at + to * 90.0, "h": 14.0, "lh": 2.0})
		out.append({"name": "%s_3_feet" % id, "biome": id, "at": at, "look": at + to * 3.4, "h": EYE_WALK, "lh": 0.1})
		out.append({"name": "%s_2_walk" % id, "biome": id, "at": walk["at"], "look": walk["look"], "h": EYE_WALK, "lh": 1.6})
		out.append({"name": "%s_4_dusk" % id, "biome": id, "at": edge["at"], "look": edge["look"], "h": EYE_WALK, "lh": 2.2, "hour": 18.4})
	# A run cut short is taken up again: what lies in the folder already is not photographed twice.
	var there := DirAccess.get_files_at(_out)
	return out.filter(func(s: Dictionary) -> bool: return not Array(there).any(func(f: String) -> bool: return f.begins_with(String(s["name"]))))


## One of each kind of set piece, the nearest to Belorgard, from a walker's eye a little beyond its edge; and a fey pool
## and a glow ring by night among the hours asked for.
func _piece_shots(d: RegionDesign) -> Array:
	var seen := {}
	var all := _rg.places.items_in(Rect2(-d.half, -d.half, d.half * 2.0, d.half * 2.0))
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["pos"] as Vector2).length_squared() < (b["pos"] as Vector2).length_squared())
	for it: Dictionary in all:
		if not seen.has(it["kind"]):
			seen[it["kind"]] = it
	var out: Array = []
	var ks := seen.keys()
	ks.sort()
	for k: String in ks:
		var it2: Dictionary = seen[k]
		var p: Vector2 = it2["pos"]
		var u := Vector2.from_angle(-float(it2["yaw"]) + 1.05)      # three quarters on: arches and brooks run along z
		out.append({"name": "piece_" + k, "kind": "pieces", "biome": it2["biome"], "at": p + u * (float(it2["radius"]) + 5.5), "look": p, "h": 1.9, "lh": 1.2, "note": String(it2["biome"])})
	return out


## Belorgard's own woods: its thickest place, the edge of it, and the road where most trees stand by.
func _home_shots() -> Array:
	var land: ValleyLandscapeBuilder = _rg.overworld.landscape
	var fld: VoxelTerrainField = _rg.overworld.field
	var best := {}
	for j in range(-11, 12):
		for i in range(-11, 12):
			var p := Vector2(float(i) * 20.0, float(j) * 20.0)
			if fld.height_at(p.x, p.y) < fld.water_level + 0.5 or p.length() < 60.0:
				continue
			var w := 0.0
			var hi := -1.0
			var to := Vector2.RIGHT
			for k in 8:
				var u := Vector2.from_angle(TAU * float(k) / 8.0)
				var f := float(land.sample_biome(p.x + u.x * 22.0, p.y + u.y * 22.0)["forest_weight"])
				w += f / 8.0
				if f > hi:
					hi = f
					to = u
			var own := float(land.sample_biome(p.x, p.y)["forest_weight"])
			var road := fld.road_edge_at(p.x, p.y)
			for e: Array in [["inside", w * own if road > 14.0 else 0.0], ["edge", (hi - own) * (1.0 - own)], ["road", w if road < 1.0 else 0.0]]:
				if float(e[1]) > float((best.get(e[0], [0.05]) as Array)[0]):
					best[e[0]] = [e[1], p, p + to * 30.0]
	var out: Array = []
	for k2: String in best:
		out.append({"name": "home_" + k2, "kind": "home", "biome": "home", "at": best[k2][1], "look": best[k2][2], "h": 1.8, "lh": 2.0, "note": "%.2f" % float(best[k2][0])})
	return out


## The middle of the largest fey and stark patches (`ids`: in those biomes only), and a deep place in the closest wood.
func _mood_shots(d: RegionDesign, ids: PackedStringArray = []) -> Array:
	var nd := NatureDesign.new(d.seed_val)
	var best := {}
	var z := -d.half + 100.0
	while z < d.half - 100.0:
		var x := -d.half + 100.0
		while x < d.half - 100.0:
			var o := d.water_at(x, z) < -900.0 and d.pads_height(x, z, -999.0) == -999.0 and d._query_road_info(x, z).x > 12.0 and maxf(absf(x), absf(z)) > 330.0
			if o and d.woods(x, z) > 0.45 and (ids.is_empty() or ids.has(d.biome_at(x, z))):
				for k in 2:
					var sc := 0.0
					for a in 6:
						var m := nd.mood(x + cos(TAU * float(a) / 6.0) * 18.0, z + sin(TAU * float(a) / 6.0) * 18.0)
						sc += m.x if k == 0 else m.y
					if sc > float((best.get(k, [0.5]) as Array)[0]):
						best[k] = [sc, Vector2(x, z)]
			x += 16.0
		z += 16.0
	var out: Array = []
	for k2: int in best:
		var p: Vector2 = best[k2][1]
		for t in 2:
			var u := Vector2.from_angle(TAU * 0.25 * float(t * 2 + 1) * 0.5)
			out.append({"name": "mood_%s_%d" % ["fey" if k2 == 0 else "stark", t], "kind": "moods", "biome": d.biome_at(p.x, p.y), "at": p - u * 12.0, "look": p + u * 14.0, "h": 1.8, "lh": 1.6, "note": "%.1f" % float(best[k2][0])})
	return out


## With every picture, what its draw calls are made of.
func _save(shot: String) -> void:
	var rid := root.get_viewport_rid()
	var row: Array = []
	for t: int in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
		row.append([RenderingServer.viewport_get_render_info(rid, t, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), RenderingServer.viewport_get_render_info(rid, t, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)])
	var gc := root.find_child("GroundCarpet", true, false)
	var ff := root.find_child("FloraField", true, false)
	var t0 := Time.get_ticks_msec()
	while gc != null and not bool(gc.call(&"settled")) and Time.get_ticks_msec() - t0 < 12000:
		await process_frame
	print("nature_tour: %s plants down %d ms after the wait, view %s shadow %s fps %.0f carpet %s field %s" % [shot, Time.get_ticks_msec() - t0, row[0], row[1], Engine.get_frames_per_second(), gc.get(&"stats") if gc != null else {}, ff.get(&"stats") if ff != null else {}])
	await super._save(shot)


static func nature_shots(d: RegionDesign) -> Array:
	var o := PackedFloat64Array()
	o.resize(RegionDesign.O_N)
	var nd := NatureDesign.new(d.seed_val)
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
			# The land itself: no village in the picture, and none of the rare enchanted or burnt patches.
			var md := nd.mood(p.x, p.y)
			if maxf(md.x, md.y) > 0.1 or d.settlement_recs.any(func(rec: Dictionary) -> bool: return (rec["pos"] as Vector2).distance_to(p) < float(rec.get("radius", 40.0)) + 120.0):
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
			if w0 > 0.5:
				keep.call(int(a[0]), "path", ease * w0 * ring / (1.0 + minf(nd.path_dist(p.x, p.y), 40.0) * 0.6), p, p + nd.path_dir(p.x, p.y) * 20.0)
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
		if kind == "path":
			# From the found point onto the middle of its deer path, looking the way it goes.
			var p0: Vector2 = b[1]
			var at := p0
			for q in 900:
				var c := p0 + Vector2.from_angle(2.4 * float(q)) * 0.9 * sqrt(float(q))
				if nd.path_dist(c.x, c.y) < 0.25:
					at = c
					break
			var on := at + nd.path_dir(at.x, at.y) * 9.0
			b = [b[0], at, on + nd.path_dir(on.x, on.y) * 9.0]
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
