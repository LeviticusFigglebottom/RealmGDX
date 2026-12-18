extends RefCounted
## Placement faults of a planned place of interest, read off the design it stands in (docs/cloud/l/POIS.md,
## "Placement"): shared by test_poi_setpieces.gd and tools/poi_landform_probe.gd.
##   const Check := preload("res://world/pois/tests/poi_place_check.gd")
## `fault(d, st)`: "" or why the place breaks the rules: a footprint point in water (river, lake, pool, mire) unless the
## kind spans the river; on a road unless it is a road post; the ground under it rising more than its kind allows (a
## cliff, a mesa's or canyon's wall); a drop of more than EDGE_DROP_M within EDGE_M of its footprint (on a mesa's rim,
## a canyon's lip, a crag's edge; the cliff behind a place at a cave mouth is meant; a road post stands in its road's own graded cut and is not asked); outside the playable bounds; a road post off its road.
## `fit(d, st)`: the grown set piece against the ground the pages will draw (pads in): columns whose footing ends
## over a gap (floating) and columns sunk under the ground (buried).

const EDGE_M := 6.0                    # how far past the footprint's edge (beyond its pad's apron) a cliff counts
const EDGE_DROP_M := 4.0
const FLOAT_GAP_M := 0.3               # a footing ending this far over the ground shows a gap
const BURY_M := 1.0                    # the ground this far over a column's base buries it


static func _local_to_world(st: Dictionary, v: Vector2) -> Vector2:
	return (st["pos"] as Vector2) + PoiSetpiecePlan.turn_yaw(PoiSetpiecePlan.yaw_of(st), v)


## The place's half extents in its own axes (old plans kept only the world-axis box of a quarter turn).
static func local_half(st: Dictionary) -> Vector2:
	if st.has("local_half"):
		return st["local_half"]
	var h: Vector2 = st["half"]
	return h if (int(st["rot"]) & 1) == 0 else Vector2(h.y, h.x)


static func fault(d: RegionDesign, st: Dictionary) -> String:
	var poi: Dictionary = st["poi"]
	var def := PoiSetpieceGrammar.kind_def(String(poi["kind"]))
	var place := String(def.get("place", ""))
	var c: Vector2 = st["pos"]
	var lh := local_half(st)
	var lo := INF
	var hi := -INF
	var span := place == "river_span"
	for i in 9:
		for j in 9:
			var p := _local_to_world(st, Vector2(lerpf(-lh.x, lh.x, float(i) / 8.0), lerpf(-lh.y, lh.y, float(j) / 8.0)))
			var wet := PoiSetpiecePlan.wet(d, p.x, p.y)
			if wet and not span:
				return "in the water at (%.1f, %.1f)" % [p.x, p.y]
			if not wet:
				var gh := d.design_height(p.x, p.y)
				lo = minf(lo, gh)
				hi = maxf(hi, gh)
			if place != "on_road" and RegionSites._road_at(d, p.x, p.y).x < 0.0:
				return "on a road at (%.1f, %.1f)" % [p.x, p.y]
	if hi - lo > float(def.get("relief_max", 2.5)) + 0.01:
		return "on a cliff: relief %.1f m" % (hi - lo)
	if not span and place != "on_road":
		# A drop beside it: the ground round the footprint, past the pad's apron.
		var y := float(st["y"])
		var out := EDGE_M + 3.0
		for a in 36:
			var ang := TAU * float(a) / 36.0
			var dir := Vector2(cos(ang), sin(ang))
			if st.has("cave") and dir.y < 0.25:
				continue                       # a place at a cave mouth has its back to the cliff, as it should
			var rim := Vector2(clampf(dir.x * 1.0e3, -lh.x, lh.x), clampf(dir.y * 1.0e3, -lh.y, lh.y))
			var p2 := _local_to_world(st, rim + dir * out)
			if PoiSetpiecePlan.wet(d, p2.x, p2.y) or RegionSites._road_at(d, p2.x, p2.y).x < 1.0:
				continue
			var gh2 := d.design_height(p2.x, p2.y)
			if absf(gh2 - y) > EDGE_DROP_M + float(def.get("relief_max", 2.5)) * 0.5:
				return "on an edge: %.1f m %s at (%.1f, %.1f)" % [absf(gh2 - y), "down" if gh2 < y else "up", p2.x, p2.y]
	if not d.playable().has_point(c):
		return "outside the playable bounds"
	if place == "on_road" and RegionSites._road_at(d, c.x, c.y).x > 0.0:
		return "a road post off its road"
	return ""


## The grown set piece against the page ground (the design's height with the sites' pads): every 4th column of the
## canvas (0.5 m). {columns, floating, buried, worst_gap, worst_bury}.
static func fit(d: RegionDesign, st: Dictionary) -> Dictionary:
	var part: Dictionary = st["parts"][0]
	var g := PoiSetpieceGrammar.grow(part["spec"])
	var cv: PoiCanvas = g["canvas"]
	var data := cv.vol.get_data()
	var lay := cv.sx * cv.sz
	var y := float(part["y"])
	var out := {"columns": 0, "floating": 0, "buried": 0, "worst_gap": 0.0, "worst_bury": 0.0}
	var span := String(PoiSetpieceGrammar.kind_def(String(st["poi"]["kind"])).get("place", "")) == "river_span"
	# A bridge stands on its abutments and piers, which reach its bed layer; its arches and deck hang over the water.
	var bed := maxi(cv.gy - cv.vn(float((part["spec"]["extras"] as Dictionary).get("drop_m", 3.0))), 2) if span else 0
	for k in range(PoiCanvas.BORDER, cv.sz - PoiCanvas.BORDER, 4):
		for i in range(PoiCanvas.BORDER, cv.sx - PoiCanvas.BORDER, 4):
			var col := i + cv.sx * k
			if data[col + (cv.gy - 1) * lay] == 0:
				continue                       # nothing reaches the ground here (an overhang, a deck, air)
			var low := cv.gy - 1
			while low > 0 and data[col + (low - 1) * lay] != 0:
				low -= 1
			if span and low > bed + 2:
				continue
			var lm := cv.at_m(i, cv.gy, k)
			var w := _local_to_world(st, Vector2(lm.x, lm.z))
			var gh := d.sample_height(w.x, w.y)
			if span and PoiSetpiecePlan.wet(d, w.x, w.y):
				gh = minf(gh, d.design_height(w.x, w.y))
			var bottom := y + float(low - cv.gy) * PoiCanvas.S
			out["columns"] = int(out["columns"]) + 1
			if gh < bottom - FLOAT_GAP_M:
				out["floating"] = int(out["floating"]) + 1
				out["worst_gap"] = maxf(float(out["worst_gap"]), bottom - gh)
			if gh > y + BURY_M and not span:
				out["buried"] = int(out["buried"]) + 1
				out["worst_bury"] = maxf(float(out["worst_bury"]), gh - y)
	return out
