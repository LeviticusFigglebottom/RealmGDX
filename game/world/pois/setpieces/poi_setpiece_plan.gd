class_name PoiSetpiecePlan
extends RefCounted
## Where the region's places of interest stand, and the story each carries (docs/cloud/l/POIS.md).
## `plan_into(design)` is the one call RegionSites.plan makes after the farmstead and the settlements: it adds a site
## per place (RegionSites' format, with one part of kind "poi" whose spec PoiSetpieceGrammar grows on the block's
## worker) and its pads, before the pad index is made. Pure: the design, its plan and the seed alone (RealmRng
## draws on STREAM_WG_POI); the same seed gives the same places.
##
## A place is drawn kind first, from a deck (every kind that can stand in this valley once before any twice), then a
## spot from the kind's candidates (by `place`: beside a road, on a highroad, across or beside the river, in the
## woods, on a rise, on rock, remote), which must pass: inside the open pages, clear of Belorgard, the hamlets, the
## other sites, bridges and dungeon sites, apart from the other places, off roads and out of the water (unless the
## kind is meant to be there), its ground not too steep, the biome fitting. Then its layout, state, era, cause,
## culture, hook and what it leads to.

const F := preload("res://world/grammar/voxel_terrain_field.gd")
const ENT := 7300                      # RealmRng entity of the places' draws
const STREAM := 0x010B                 # RealmRng.STREAM_WG_POI
const K_KIND := 1
const K_SPOT := 2
const K_STORY := 3
const SNAP := Vector2(0.5, 0.5)
const HOOKS_REL := "themes/fantasy/lands/pois/_hooks.json"


## The knobs the places obey, from New Journey overrides (schema keys) over the schema's defaults.
static func knobs_from(overrides: Dictionary) -> Dictionary:
	return {"density": clampf(float(overrides.get("world.poi_density", 1.0)), 0.0, 4.0),
		"dark": clampf(float(overrides.get("content.dark_places", 1.0)), 0.0, 3.0),
		"gore": String(overrides.get("content.gore", "low"))}


static func _d(s: int, key: int, n: int, k := 0) -> float:
	return RealmRng.draw_f01(s, ENT, STREAM, key * 4096 + k, n)


static func _pick(weights: Dictionary, s: int, key: int, n: int) -> String:
	var keys: Array = weights.keys()
	keys.sort()
	var ws: Array = []
	for k: Variant in keys:
		ws.append(maxf(float(weights[k]), 0.0))
	if keys.is_empty():
		return ""
	var i := RealmRng.pick_weighted_index(ws, s, ENT, STREAM, key, n)
	return String(keys[clampi(i, 0, keys.size() - 1)])


## Adds the places to the design's sites and pads (RegionSites.plan, before index_site_pads).
static func plan_into(design: RegionDesign) -> void:
	var knobs: Dictionary = design.get_meta(&"poi_knobs", {}) if design.has_meta(&"poi_knobs") else {}
	var t0 := Time.get_ticks_usec()
	var why := {}
	var out := plan(design, knobs if not knobs.is_empty() else knobs_from({}), why)
	for st: Dictionary in out:
		design.sites.append(st)
		design.site_pads.append_array(st["pads"])
	design.set_meta(&"poi_plan_ms", (Time.get_ticks_usec() - t0) / 1000.0)
	design.set_meta(&"poi_why", why)


static func plan(design: RegionDesign, knobs: Dictionary, why := {}) -> Array:
	var r := PoiSetpieceGrammar.rules()
	var kinds: Array = PoiSetpieceGrammar.index()
	if r.is_empty() or kinds.is_empty():
		return []
	var s := design.seed_val
	var pr := design.playable().grow(-40.0)
	var area_km2 := maxf(pr.get_area() - 512.0 * 512.0, 0.0) / 1.0e6
	var density := float(knobs.get("density", 1.0))
	var dark := float(knobs.get("dark", 1.0))
	var want := clampi(int(roundf(float(r.get("per_km2", 5.0)) * area_km2 * density)), 0, int(r.get("max_count", 24)))
	why["want"] = want
	var placed: Array = []
	if want == 0:
		return placed
	var defs := {}
	var weight := {}
	for k: String in kinds:
		var d := PoiSetpieceGrammar.kind_def(k)
		defs[k] = d
		var w := float(d.get("weight", 1.0))
		if bool(d.get("dark", false)):
			w *= dark
		weight[k] = w
	var pools := {}
	var raw := {}
	var tp := Time.get_ticks_usec()
	var segs := _road_segments(design)
	why["ms_road_field"] = (Time.get_ticks_usec() - tp) / 1000.0
	var t_cand := 0
	var t_try := 0
	var used := {}
	var deck := {}
	var failed := {}
	var attempt := 0
	while placed.size() < want and attempt < want * 4:
		attempt += 1
		# The deck: every kind not yet failed and not used this round; a fresh round when it is empty.
		var avail := {}
		for k2: String in kinds:
			if float(weight[k2]) > 0.0 and not deck.has(k2) and not failed.has(k2):
				avail[k2] = weight[k2]
		if avail.is_empty():
			deck = {}
			for k3: String in kinds:
				if float(weight[k3]) > 0.0 and not failed.has(k3):
					avail[k3] = weight[k3]
			if avail.is_empty():
				break
		var kind := _pick(avail, s, K_KIND, attempt)
		deck[kind] = true
		var def: Dictionary = defs[kind]
		var place := String(def.get("place", "open"))
		if not pools.has(kind):
			var rk := "grid" if place in ["remote", "woods", "open", "rise", "rocky"] else (place if place in ["on_road", "river_span"] else kind)
			var tc := Time.get_ticks_usec()
			if not raw.has(rk):
				raw[rk] = _candidates(design, place, def, s, pr)
				if rk == "grid":
					for c0: Dictionary in raw[rk]:
						c0["rd"] = _road_dist(segs, c0["pos"])
			pools[kind] = _filter_road(design, raw[rk], def, segs)
			t_cand += Time.get_ticks_usec() - tc
		var pool: Array = pools[kind]
		var st := {}
		var tries := int(r.get("tries_per_poi", 90))
		var tt := Time.get_ticks_usec()
		for n in tries:
			if pool.is_empty():
				break
			var c: Dictionary = pool[mini(int(_d(s, K_SPOT, n, attempt) * float(pool.size())), pool.size() - 1)]
			st = _try(design, kind, def, c, placed, r, s, attempt * 131 + n, why)
			if not st.is_empty():
				break
		t_try += Time.get_ticks_usec() - tt
		if st.is_empty():
			failed[kind] = true
			why["no_spot_" + kind] = int(why.get("no_spot_" + kind, 0)) + 1
			continue
		_story(design, st, def, r, s, placed.size(), knobs, used)
		placed.append(st)
	why["ms_candidates"] = t_cand / 1000.0
	why["ms_tries"] = t_try / 1000.0
	return placed


# ------------------------------------------------------------------ candidates

## Spots a kind of place may try: {pos, rot, extra}. Roads and the river are walked; open ground is a jittered grid.
static func _candidates(design: RegionDesign, place: String, def: Dictionary, s: int, pr: Rect2) -> Array:
	var out: Array = []
	var step := float(PoiSetpieceGrammar.rules().get("road_probe_step_m", 18.0))
	match place:
		"roadside":
			var rm: Array = def.get("road_m", [3, 10])
			var hv: Array = def.get("half", [5, 5])
			for id: String in design.road_ids:
				var poly: PackedVector2Array = design.road_splines[id]
				var acc := 0.0
				for q in range(1, poly.size() - 1):
					acc += poly[q].distance_to(poly[q - 1])
					if acc < step:
						continue
					acc = 0.0
					var tg := (poly[q + 1] - poly[q - 1]).normalized()
					for side: float in [-1.0, 1.0]:
						var nrm := Vector2(-tg.y, tg.x) * side
						var rot := RegionSites.SitePlan.quarter(-nrm)
						var hz := float(hv[1])               # local +Z faces the road, whatever the turn
						var gap := lerpf(float(rm[0]), float(rm[1]), _d(s, 9, q, int(side + 1.0)))
						var hw := 3.0
						out.append({"pos": (poly[q] + nrm * (hw + gap + hz)).snapped(SNAP), "rot": rot})
		"on_road":
			for id2: String in design.road_ids:
				if int(design.road_kinds.get(id2, 0)) != 1:
					continue
				var poly2: PackedVector2Array = design.road_splines[id2]
				for q2 in range(2, poly2.size() - 2):
					var tg2 := (poly2[q2 + 1] - poly2[q2 - 1]).normalized()
					if not pr.has_point(poly2[q2]):
						continue                      # past the bounds: the highroad's climb out of the valley
					if absf(tg2.x) > 0.94 or absf(tg2.y) > 0.94:
						# Road along local Z: rot 0 when it runs north-south, 1 when east-west.
						out.append({"pos": poly2[q2].snapped(SNAP), "rot": 0 if absf(tg2.y) > 0.94 else 1, "road": id2})
		"river_span", "shore":
			var rv: Dictionary = design.plan.get("river", {})
			var pts: PackedVector2Array = rv.get("points", PackedVector2Array())
			var hws: PackedFloat32Array = rv.get("half_width", PackedFloat32Array())
			for q3 in range(1, pts.size() - 1):
				var p := pts[q3]
				if maxf(absf(p.x), absf(p.y)) < 300.0:
					continue
				var tg3 := (pts[q3 + 1] - pts[q3 - 1]).normalized()
				var hw3 := float(hws[q3]) if q3 < hws.size() else 6.0
				if place == "river_span":
					if (absf(tg3.x) > 0.94 or absf(tg3.y) > 0.94) and hw3 <= float(def.get("max_river_half_m", 9.0)):
						out.append({"pos": p.snapped(SNAP), "rot": 0 if absf(tg3.y) > 0.94 else 1, "river_hw": hw3})
				else:
					var hv2: Array = def.get("half", [6, 11])
					for side2: float in [-1.0, 1.0]:
						var nrm2 := Vector2(-tg3.y, tg3.x) * side2
						var rot2 := RegionSites.SitePlan.quarter(-nrm2)  # +Z (the bow) toward the water
						var hz2 := float(hv2[1])             # the bow (local +Z) toward the water
						if q3 % 2 == 1:
							continue
						# Walk out to the design's own water's edge (its river wanders off the plan's line).
						# (Bisection between the wet middle and a dry point out on the bank.)
						if design._query_river_info(p.x, p.y).x >= 0.0:
							continue
						var lo := 0.0
						var hi := hw3 + 40.0
						var far := p + nrm2 * hi
						if design._query_river_info(far.x, far.y).x < 0.0:
							continue
						for _b in 6:
							var mid := (lo + hi) * 0.5
							var mp := p + nrm2 * mid
							if design._query_river_info(mp.x, mp.y).x >= 0.0:
								hi = mid
							else:
								lo = mid
						var edge := hi
						for back: float in [1.0, 3.0, 5.0]:
							out.append({"pos": (p + nrm2 * (edge + hz2 + back)).snapped(SNAP), "rot": rot2})
		_:
			var g := float(PoiSetpieceGrammar.rules().get("candidate_grid_m", 36.0))
			var nx := int(pr.size.x / g)
			var nz := int(pr.size.y / g)
			for j in nz:
				for i in nx:
					# (A pure hash of the cell and the seed: three thousand cells, RealmRng's stream draws cost too much.)
					var x := pr.position.x + (float(i) + 0.2 + 0.6 * VoxelVolume.hash3(i, j, s + 11)) * g
					var z := pr.position.y + (float(j) + 0.2 + 0.6 * VoxelVolume.hash3(i, j, s + 12)) * g
					if maxf(absf(x), absf(z)) < 300.0:
						continue
					out.append({"pos": Vector2(x, z).snapped(SNAP), "rot": int(VoxelVolume.hash3(i, j, s + 13) * 4.0) & 3})
	return out


## A coarse field of the distance to the nearest road (every road, the basin's lanes too), however far: 16 m cells,
## a two-pass chamfer transform from the cells the roads pass through. Good to a cell, which is all the kinds' road
## ranges ask.
static func _road_segments(design: RegionDesign) -> Dictionary:
	var cell := 16.0
	var ext := design.extent()
	var n := int(ceil(ext.size.x / cell)) + 1
	var dist := PackedFloat32Array()
	dist.resize(n * n)
	dist.fill(1.0e9)
	for id: String in design.road_splines:
		var poly: PackedVector2Array = design.road_splines[id]
		for q in range(1, poly.size()):
			var a := poly[q - 1]
			var b := poly[q]
			var steps := int(ceil(a.distance_to(b) / 4.0)) + 1
			for t in steps + 1:
				var p := a.lerp(b, float(t) / float(steps))
				var i := int(floor((p.x - ext.position.x) / cell))
				var j := int(floor((p.y - ext.position.y) / cell))
				if i >= 0 and j >= 0 and i < n and j < n:
					dist[j * n + i] = 0.0
	var dg := cell * 1.4142
	for j2 in n:
		for i2 in n:
			var v := dist[j2 * n + i2]
			if i2 > 0: v = minf(v, dist[j2 * n + i2 - 1] + cell)
			if j2 > 0: v = minf(v, dist[(j2 - 1) * n + i2] + cell)
			if i2 > 0 and j2 > 0: v = minf(v, dist[(j2 - 1) * n + i2 - 1] + dg)
			if i2 < n - 1 and j2 > 0: v = minf(v, dist[(j2 - 1) * n + i2 + 1] + dg)
			dist[j2 * n + i2] = v
	for j3 in range(n - 1, -1, -1):
		for i3 in range(n - 1, -1, -1):
			var v2 := dist[j3 * n + i3]
			if i3 < n - 1: v2 = minf(v2, dist[j3 * n + i3 + 1] + cell)
			if j3 < n - 1: v2 = minf(v2, dist[(j3 + 1) * n + i3] + cell)
			if i3 < n - 1 and j3 < n - 1: v2 = minf(v2, dist[(j3 + 1) * n + i3 + 1] + dg)
			if i3 > 0 and j3 < n - 1: v2 = minf(v2, dist[(j3 + 1) * n + i3 - 1] + dg)
			dist[j3 * n + i3] = v2
	return {"cell": cell, "o": ext.position, "n": n, "d": dist}


static func _road_dist(f: Dictionary, p: Vector2) -> float:
	var n := int(f["n"])
	var o: Vector2 = f["o"]
	var i := clampi(int(floor((p.x - o.x) / float(f["cell"]))), 0, n - 1)
	var j := clampi(int(floor((p.y - o.y) / float(f["cell"]))), 0, n - 1)
	return float((f["d"] as PackedFloat32Array)[j * n + i]) - 3.0


## Grid candidates keep only spots whose distance to a road the kind allows (with its reach), each with that distance.
static func _filter_road(design: RegionDesign, cands: Array, def: Dictionary, segs: Dictionary) -> Array:
	var place := String(def.get("place", "open"))
	if place not in ["remote", "woods", "open", "rise", "rocky"]:
		return cands
	var rm: Array = def.get("road_m", [0, 9999])
	var hv: Array = def.get("half", [8, 8])
	var reach := Vector2(float(hv[0]), float(hv[1])).length()
	var out: Array = []
	var lo := float(rm[0]) + reach * 0.5
	var hi := float(rm[1]) + reach
	for c: Dictionary in cands:
		var rd: float = c["rd"] if c.has("rd") else _road_dist(segs, c["pos"])
		if rd >= lo and rd <= hi:
			out.append(c)
	return out


# ------------------------------------------------------------------ the checks

static func _try(design: RegionDesign, kind: String, def: Dictionary, cand: Dictionary, placed: Array, r: Dictionary, s: int, n: int, why: Dictionary) -> Dictionary:
	var place := String(def.get("place", "open"))
	var centre: Vector2 = cand["pos"]
	var rot := int(cand["rot"])
	var hv: Array = def.get("half", [8, 8])
	var lh := Vector2(float(hv[0]), float(hv[1]))
	if place == "river_span":
		# The design's own river (it wanders off the plan's line): the bridge's middle must be in it.
		var rc := design._query_river_info(centre.x, centre.y)
		if rc.x > -1.0 or rc.y > float(def.get("max_river_half_m", 9.0)):
			why["span"] = int(why.get("span", 0)) + 1
			return {}
		cand = cand.duplicate()
		cand["river_hw"] = rc.y - rc.x * 0.0
		lh.x = rc.y + 6.0
	if place == "shore":
		# The bow end must reach the water's edge: within 6 m of it.
		var bow := centre + RegionSites.SitePlan.turn(rot, Vector2(0.0, lh.y))
		var re := design._query_river_info(bow.x, bow.y).x
		if re > 6.0 or re < 0.0:
			why["shore"] = int(why.get("shore", 0)) + 1
			return {}
	var half := lh if (rot & 1) == 0 else Vector2(lh.y, lh.x)
	var reach := half.length()
	if not design.playable().grow(-20.0 - reach).has_point(centre):
		why["bounds"] = int(why.get("bounds", 0)) + 1
		return {}
	# Spacing.
	for o: Dictionary in placed:
		var dd := (o["pos"] as Vector2).distance_to(centre)
		if dd < float(r.get("min_spacing_m", 70.0)) or (String(o["kind"]) == "poi_" + kind and dd < float(r.get("same_kind_spacing_m", 380.0))):
			why["spacing"] = int(why.get("spacing", 0)) + 1
			return {}
	for hm: Dictionary in design.hamlets:
		if (hm["pos"] as Vector2).distance_to(centre) < float(hm["radius_m"]) + float(r.get("hamlet_clear_m", 50.0)) + reach:
			why["hamlet"] = int(why.get("hamlet", 0)) + 1
			return {}
	var mine := Rect2(centre - half, half * 2.0).grow(float(r.get("site_clear_m", 24.0)))
	for st: Dictionary in design.sites:
		for kr: Rect2 in st.get("keep_rects", []):
			if kr.intersects(mine):
				why["site"] = int(why.get("site", 0)) + 1
				return {}
	var bclear := float(r.get("bridge_clear_m", 45.0)) * (2.5 if place == "river_span" else 1.0)
	for bg: Dictionary in design.bridges:
		if (bg["pos"] as Vector2).distance_to(centre) < bclear + reach:
			why["bridge"] = int(why.get("bridge", 0)) + 1
			return {}
	for ds: Dictionary in design.plan.get("sites", []):
		if (ds["pos"] as Vector2).distance_to(centre) < float(r.get("dungeon_clear_m", 26.0)) + reach:
			why["dungeon"] = int(why.get("dungeon", 0)) + 1
			return {}
	# The ground under it: roads, water, relief.
	var road_c := RegionSites._road_at(design, centre.x, centre.y).x
	var rm: Array = def.get("road_m", [0, 9999])
	if place in ["remote", "woods", "open", "rise", "rocky"]:
		var rd := float(cand.get("rd", road_c if road_c < 99.0 else 9999.0))
		if rd - reach * 0.5 < float(rm[0]) or rd > float(rm[1]) + reach:
			why["road_dist"] = int(why.get("road_dist", 0)) + 1
			return {}
	var xs := PackedFloat64Array()
	var zs := PackedFloat64Array()
	var nx := int(ceil(half.x)) + 1
	var nz := int(ceil(half.y)) + 1
	for gi in nx + 1:
		for gj in nz + 1:
			xs.append(centre.x - half.x + half.x * 2.0 * float(gi) / float(nx))
			zs.append(centre.y - half.y + half.y * 2.0 * float(gj) / float(nz))
	var lane := float(def.get("road_lane_m", 3.2))
	var water_ok := place == "river_span"
	# Cheapest first: the relief at the corners and the middle; a river or a road far from the whole footprint
	# skips the per-point tests.
	var hs9 := design.design_heights(PackedFloat64Array([centre.x - half.x, centre.x + half.x, centre.x - half.x, centre.x + half.x, centre.x]),
		PackedFloat64Array([centre.y - half.y, centre.y - half.y, centre.y + half.y, centre.y + half.y, centre.y]))
	var lo9 := INF
	var hi9 := -INF
	for h9 in hs9:
		lo9 = minf(lo9, h9)
		hi9 = maxf(hi9, h9)
	if hi9 - lo9 > float(def.get("relief_max", 2.5)) and not water_ok:
		why["relief"] = int(why.get("relief", 0)) + 1
		return {}
	var river_far := design._query_river_info(centre.x, centre.y).x > reach + 14.0
	var road_far := RegionSites._road_at(design, centre.x, centre.y).x > reach + 6.0 and place != "on_road"
	for k in xs.size():
		if river_far and road_far:
			break
		if river_far:
			if place != "on_road" and RegionSites._road_at(design, xs[k], zs[k]).x < float(r.get("road_clear_m", 3.0)):
				why["road"] = int(why.get("road", 0)) + 1
				return {}
			continue
		var rv := design._query_river_info(xs[k], zs[k])
		# The river's water can stand up to 12 m from its edge where the ground is low: dry means above it.
		var dry := rv.x >= 12.0 or (rv.x >= float(r.get("river_clear_m", 4.0)) and design.design_height(xs[k], zs[k]) > design.water_at(xs[k], zs[k]) + 0.4)
		if not dry and not water_ok:
			why["water"] = int(why.get("water", 0)) + 1
			return {}
		if place != "on_road" and not road_far:
			var ra := RegionSites._road_at(design, xs[k], zs[k])
			if ra.x < float(r.get("road_clear_m", 3.0)):
				why["road"] = int(why.get("road", 0)) + 1
				return {}
	if place == "on_road":
		# The road must run through the middle, along local Z, and nothing else cross the place.
		var ra2 := RegionSites._road_at(design, centre.x, centre.y)
		if ra2.x > -0.5:
			return {}
	var hs := design.design_heights(xs, zs)
	var lo := INF
	var hi := -INF
	var sum := 0.0
	var cnt := 0
	for k2 in hs.size():
		if water_ok and design._query_river_info(xs[k2], zs[k2]).x < 12.0 and hs[k2] <= design.water_at(xs[k2], zs[k2]) + 0.4:
			continue
		if not water_ok and not river_far and design._query_river_info(xs[k2], zs[k2]).x < 12.0 and hs[k2] <= design.water_at(xs[k2], zs[k2]) + 0.4:
			why["water"] = int(why.get("water", 0)) + 1
			return {}
		lo = minf(lo, hs[k2])
		hi = maxf(hi, hs[k2])
		sum += hs[k2]
		cnt += 1
	if cnt == 0 or hi - lo > float(def.get("relief_max", 2.5)):
		why["relief"] = int(why.get("relief", 0)) + 1
		return {}
	var y := snappedf(sum / float(cnt), 0.25)
	if place == "on_road":
		y = snappedf(RegionSites._road_at(design, centre.x, centre.y).y, 0.25)
	# The kind's own ground: woods, a rise, rock.
	match place:
		"woods":
			if design.woods(centre.x, centre.y) < float(def.get("woods_min", 0.25)):
				why["woods"] = int(why.get("woods", 0)) + 1
				return {}
		"rise":
			var around := 0.0
			for a in 8:
				var ang := float(a) * TAU / 8.0
				around += design.design_height(centre.x + cos(ang) * 45.0, centre.y + sin(ang) * 45.0)
			if y < around / 8.0 + 0.5:
				why["rise"] = int(why.get("rise", 0)) + 1
				return {}
		"rocky":
			var rock := float(design.sample_biome(centre.x, centre.y).get("rock_weight", 0.0))
			var hi2 := -INF
			var lo2 := INF
			for a2 in 6:
				var ang2 := float(a2) * TAU / 6.0
				var hh := design.design_height(centre.x + cos(ang2) * 30.0, centre.y + sin(ang2) * 30.0)
				hi2 = maxf(hi2, hh)
				lo2 = minf(lo2, hh)
			if rock < 0.25 and hi2 - lo2 < 3.0:
				why["rocky"] = int(why.get("rocky", 0)) + 1
				return {}
	# The biome must fit the kind.
	var biome := design.biome_at(centre.x, centre.y)
	var fam := String(PoiStyle.biome_json(biome).get("family", ""))
	var bf: Dictionary = def.get("biomes", {})
	var fit := float((bf.get("families", {}) as Dictionary).get(fam, bf.get("default", 1.0)))
	if _d(s, 13, n) * 2.0 > fit:
		why["biome"] = int(why.get("biome", 0)) + 1
		return {}
	# Pads: the place's own, or the two banks of a bridge.
	var pads := PackedFloat64Array()
	var mat := float(def.get("pad_mat", -1))
	var apron := float(r.get("pad_apron_m", 3.0))
	var extras := {}
	if place == "river_span":
		var across := Vector2(1, 0) if (rot & 1) == 0 else Vector2(0, 1)
		var hw := float(cand.get("river_hw", 6.0))
		var w := float(def.get("half", [0, 3.0])[1])
		var wy := design.water_at(centre.x, centre.y)
		extras = {"span_half": lh.x, "deck_m": 0.5, "drop_m": clampf(y - (wy - 2.5), 2.0, 6.0)}
		for side: float in [-1.0, 1.0]:
			var bp := centre + across * side * (hw + 3.5)
			var bh := Vector2(1.5, w) if (rot & 1) == 0 else Vector2(w, 1.5)
			pads.append_array(PackedFloat64Array([bp.x, bp.y, 0.0, y, mat, bh.x, bh.y, 2.0]))
	else:
		pads.append_array(PackedFloat64Array([centre.x, centre.y, 0.0, y, mat, half.x, half.y, apron]))
	if place == "on_road":
		extras["road_lane_m"] = lane
	for p in range(0, pads.size(), 8):
		if not RegionSites.pad_allowed(design, pads, p):
			why["pad"] = int(why.get("pad", 0)) + 1
			return {}
	var id := "poi_%s_%d_%d" % [kind, int(centre.x), int(centre.y)]
	return {"id": id, "kind": "poi_" + kind, "pos": centre, "rot": rot, "seed": s, "y": y, "half": half,
		"parts": [], "hedge": PackedVector2Array(), "posts": PackedVector2Array(), "gate": centre, "door": centre,
		"track": PackedVector2Array(), "keep_rects": [Rect2(centre - half, half * 2.0)], "keep_clear": [], "pads": pads,
		"road": String(cand.get("road", "")), "biome": biome, "extras": extras}


# ------------------------------------------------------------------ the story

## Layout, state, era, cause, culture, hook and what it leads to; then the one part the block's worker grows.
static func _story(design: RegionDesign, st: Dictionary, def: Dictionary, r: Dictionary, s: int, idx: int, knobs: Dictionary, used: Dictionary) -> void:
	var kind := String(st["kind"]).substr(4)
	var key := K_STORY * 100 + idx
	var layouts := {}
	for l: Dictionary in def.get("layouts", []):
		layouts[String(l["id"])] = float(l.get("weight", 1.0))
	# A valley never holds the same kind, layout and state twice: redraw until the pair is new.
	var layout := ""
	var state := ""
	for again in 24:
		layout = _pick(layouts, s, key, 1 + again * 16)
		state = _pick(def.get("states", {}), s, key, 2 + again * 16)
		if not used.has("%s/%s/%s" % [kind, layout, state]):
			break
	used["%s/%s/%s" % [kind, layout, state]] = true
	# History: the Chronicle's record when the region carries one that fits (none reach the region yet), else the
	# plan's frozen seed. The source is written down; seed-made histories are the worldgen lane's open request.
	var source := "seed"
	var cause := ""
	var events: Array = design.get_meta(&"poi_events", []) if design.has_meta(&"poi_events") else []
	var cc: Dictionary = r.get("chronicle_causes", {})
	for ev: Dictionary in events:
		var tok := String(ev.get("kind_token", ""))
		if cc.has(tok) and kind in (cc[tok] as Array) and state in ["ruined", "abandoned"]:
			cause = tok
			source = "chronicle"
			break
	if cause == "":
		cause = _pick((def.get("causes", {}) as Dictionary).get(state, {}), s, key, 3)
	var era_ok: Array = (r.get("state_eras", {}) as Dictionary).get(state, [])
	var eras := {}
	var years := {}
	for e: Dictionary in r.get("eras", []):
		if era_ok.is_empty() or String(e["id"]) in era_ok:
			eras[String(e["id"])] = float(e.get("weight", 1.0))
			years[String(e["id"])] = e.get("years_ago", [10, 50])
	var era := _pick(eras, s, key, 4)
	var ya: Array = years.get(era, [10, 50])
	var years_ago := int(lerpf(float(ya[0]), float(ya[1]), _d(s, key, 5)))
	var culture := _culture(design, st["pos"], String(st["biome"]), s, key)
	var hw: Dictionary = (def.get("hooks", {}) as Dictionary).duplicate()
	var hbs: Dictionary = (def.get("hooks_by_state", {}) as Dictionary).get(state, {})
	for hk: String in hbs:
		hw[hk] = hbs[hk]
	var hook := _pick(hw, s, key, 6)
	var hooks_r: Dictionary = r.get("hooks", {})
	var own: Dictionary = def.get("hook_details", {})
	var detail := ""
	match hook:
		"loot": detail = String(RealmRng.pick_from(own.get("loot", hooks_r.get("loot", {}).get("tables", ["trinket"])), s, ENT, STREAM, key, 7))
		"person": detail = String(RealmRng.pick_from(own.get("person", hooks_r.get("person", {}).get("roles", ["keeper"])), s, ENT, STREAM, key, 7))
		_: detail = String(RealmRng.pick_from(own.get("clue", hooks_r.get("clue", {}).get("kinds", ["letter"])), s, ENT, STREAM, key, 7))
	var lead := _pick(def.get("leads_to", {"none": 1.0}), s, key, 8)
	var situations: Array = def.get("situations", _registry_situations(String(def.get("registry_poi", ""))))
	var leads_to := "none"
	var near_d := INF
	var near_id := ""
	for ds: Dictionary in design.plan.get("sites", []):
		var dd := (ds["pos"] as Vector2).distance_to(st["pos"])
		if dd < near_d:
			near_d = dd
			near_id = String(ds["id"])
	if lead == "dungeon" and near_id != "" and near_d <= float(r.get("leads_to_dungeon_m", 320.0)):
		leads_to = "dungeon:" + near_id
	elif lead != "none":
		# The quest its situations ask for (the registry POI's situations, data/biomes/_pois.json, and the M4 quest
		# kinds' situation_kind), else the hook's.
		var q := ""
		var q_of := _quest_by_situation()
		if not situations.is_empty():
			var sit := String(situations[int(_d(s, key, 11) * float(situations.size())) % situations.size()])
			q = String(q_of.get(sit, ""))
			if q == "":
				for sit2: String in situations:
					if q_of.has(sit2):
						q = String(q_of[sit2])
						break
		if q == "":
			q = String((r.get("quests_by_hook", {}) as Dictionary).get(hook, "clear_threat"))
		leads_to = "quest:" + q
	var pseed := int(RealmRng.draw_u64(s, ENT, STREAM, key, 9) & 0x7fffffff)
	st["poi"] = {"kind": kind, "layout": layout, "culture": culture, "biome": String(st["biome"]), "era": era,
		"years_ago": years_ago, "cause": cause, "state": state, "hook": hook, "hook_detail": detail, "leads_to": leads_to,
		"history_source": source, "registry_poi": String(def.get("registry_poi", "")), "dark": bool(def.get("dark", false)),
		"situations": situations}
	# Where the hook is: its anchor (data) in the place's own axes, and in the world.
	var hv: Array = def.get("half", [8, 8])
	var lh := Vector2(float(hv[0]), float(hv[1]))
	if lh.x <= 0.0:
		lh.x = float((st["extras"] as Dictionary).get("span_half", 9.0))
	var anchors: Dictionary = (PoiStyle._json(HOOKS_REL).get("anchors", {}) as Dictionary).duplicate()
	anchors.merge(def.get("anchors", {}), true)
	var fa: Array = anchors.get(hook, [0.0, 0.8])
	var local := Vector2(float(fa[0]) * lh.x, float(fa[1]) * lh.y).snapped(Vector2(0.125, 0.125))
	var world: Vector2 = (st["pos"] as Vector2) + RegionSites.SitePlan.turn(int(st["rot"]), local)
	st["poi"]["hook_pos"] = world
	st["poi"]["hook_y"] = float(st["y"])
	st["poi"]["hook_facing"] = int(st["rot"])
	var spec := {"kind": kind, "layout": layout, "state": state, "culture": culture, "biome": String(st["biome"]),
		"seed": pseed, "gore": String(knobs.get("gore", "low")), "cause": cause, "era": era, "extras": st["extras"],
		"hook": hook, "hook_detail": detail, "hook_local": local}
	st["parts"] = [{"id": String(st["id"]) + "_set", "kind": "poi", "type": kind, "pos": st["pos"], "rot": st["rot"],
		"seed": pseed, "y": st["y"], "spec": spec}]
	st.erase("extras")


## The situations the POI registry (data/biomes/_pois.json) gives a POI id.
static func _registry_situations(poi_id: String) -> Array:
	if poi_id == "":
		return []
	for p: Dictionary in (PoiStyle._json("biomes/_pois.json") as Dictionary).get("pois", []):
		if String(p.get("id", "")) == poi_id:
			return p.get("situations", [])
	return []


## situation kind -> the M4 quest kind that answers it (data/quests/quest_kinds_m4.json).
static func _quest_by_situation() -> Dictionary:
	var out := {}
	for k: Dictionary in (PoiStyle._json("quests/quest_kinds_m4.json") as Dictionary).get("kinds", []):
		out[String(k.get("situation_kind", ""))] = String(k.get("id", ""))
	return out


## The culture of a place: the nearest settlement's within 700 m, else a people whose home biomes hold its biome.
static func _culture(design: RegionDesign, pos: Vector2, biome: String, s: int, key: int) -> String:
	var best := INF
	var out := ""
	for rec: Dictionary in design.settlement_recs:
		var dd := (rec["pos"] as Vector2).distance_to(pos)
		if dd < best and String(rec.get("culture", "")) != "":
			best = dd
			out = String(rec["culture"])
	if best <= 700.0:
		return out
	var cs := SettlementPlanner.cultures()
	var ws: Array = []
	var any := false
	for c: Dictionary in cs:
		var tb: Array = c["top_biomes"]
		var at := tb.find(biome)
		var w := 0.0 if at < 0 else float(3 - mini(at, 2)) * float(c["default_weight"])
		any = any or w > 0.0
		ws.append(w)
	if not any:
		return out if out != "" else (String(cs[0]["id"]) if not cs.is_empty() else "")
	var i := RealmRng.pick_weighted_index(ws, s, ENT, STREAM, key, 10)
	return String(cs[clampi(i, 0, cs.size() - 1)]["id"])


## The places of a design (its sites of kind poi_*), with their story records.
static func records(design: RegionDesign) -> Array:
	var out: Array = []
	for st: Dictionary in design.sites:
		if String(st["kind"]).begins_with("poi_"):
			out.append(st)
	return out
