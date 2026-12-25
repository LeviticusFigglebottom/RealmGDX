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


## Local (x, z) of a place turned by `yaw` (radians about +Y, Basis(UP, yaw)), in world axes; a quarter turn `rot`
## is yaw rot * PI / 2 (SitePlan.turn).
static func turn_yaw(yaw: float, v: Vector2) -> Vector2:
	var c := cos(yaw)
	var s := sin(yaw)
	return Vector2(v.x * c + v.y * s, -v.x * s + v.y * c)


## A site's yaw: its free turn when it has one, else its quarter turn.
static func yaw_of(st: Dictionary) -> float:
	return float(st["yaw"]) if st.has("yaw") else float(int(st["rot"])) * PI * 0.5


## Whether (x, z) is under water: the river, a lake, a pool or a mire (the design node's own water and shore).
static func wet(design: RegionDesign, x: float, z: float, margin := 0.1) -> bool:
	if maxf(absf(x), absf(z)) <= RegionDesign.HALF_B:
		return false
	var h := 0.0
	var edge := 0.0
	var w := RegionDesign.NO_WATER
	if is_instance_valid(design.native):
		var nv: PackedFloat64Array = design.native.call(&"node_values", x, z)
		h = nv[0]
		edge = nv[RegionDesign.O_EDGE + 1]
		w = nv[RegionDesign.O_WATER + 1]
	else:
		var o := PackedFloat64Array()
		o.resize(RegionDesign.O_N)
		h = design._height(x, z, o)
		edge = o[RegionDesign.O_EDGE]
		w = o[RegionDesign.O_WATER]
	if edge < 0.0:
		return true
	return w > RegionDesign.NO_WATER + 1.0 and h <= w + margin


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
	r = r.merged((design.plan.get("wide", {}) as Dictionary).get("pois", {}), true)      # the wide country has more of them, and like ones farther apart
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
	var lay_n := {}
	# The Chronicle's own sites first (design meta poi_sites, from sites_from): each stands as near its recorded spot
	# as the rules allow, with the Chronicle's history and plan seed. The seed's places fill only what is left.
	var rows: Array = design.get_meta(&"poi_sites", []) if design.has_meta(&"poi_sites") else []
	var snap_m := float(r.get("chronicle_snap_m", 160.0))
	for ri in rows.size():
		if placed.size() >= want:
			break
		var row: Dictionary = rows[ri]
		var kind0 := String(row.get("kind", ""))
		if not defs.has(kind0) or float(weight[kind0]) <= 0.0:
			why["chronicle_unknown"] = int(why.get("chronicle_unknown", 0)) + 1
			continue
		var at := _row_pos(design, row)
		if not design.playable().has_point(at):
			why["chronicle_outside"] = int(why.get("chronicle_outside", 0)) + 1
			continue
		var tc0 := Time.get_ticks_usec()
		var tiers0 := _pool_of(design, kind0, defs[kind0], s, pr, segs, pools, raw)
		t_cand += Time.get_ticks_usec() - tc0
		var near: Array = []
		for tier: Array in tiers0:
			for c1: Dictionary in tier:
				var dd := (c1["pos"] as Vector2).distance_to(at)
				if dd <= snap_m:
					near.append([dd, c1])
		near.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
		var st0 := {}
		var tt0 := Time.get_ticks_usec()
		for q in mini(near.size(), int(r.get("tries_per_poi", 90))):
			st0 = _try(design, kind0, defs[kind0], near[q][1], placed, r, s, 7000 + ri * 131 + q, why, true)
			if not st0.is_empty():
				break
		t_try += Time.get_ticks_usec() - tt0
		if st0.is_empty():
			why["chronicle_no_spot"] = int(why.get("chronicle_no_spot", 0)) + 1
			continue
		deck[kind0] = true
		_story(design, st0, defs[kind0], r, s, placed.size(), knobs, used, lay_n, row)
		placed.append(st0)
	why["chronicle_placed"] = placed.size()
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
		var tc := Time.get_ticks_usec()
		var tiers := _pool_of(design, kind, def, s, pr, segs, pools, raw)
		t_cand += Time.get_ticks_usec() - tc
		var st := {}
		var tries := int(r.get("tries_per_poi", 90))
		var tt := Time.get_ticks_usec()
		# Tiers in order (a shipwreck tries the lakes' shores before the river's banks).
		for ti in tiers.size():
			var pool: Array = tiers[ti]
			for n in tries:
				if pool.is_empty():
					break
				var c: Dictionary = pool[mini(int(_d(s, K_SPOT, n + ti * 977, attempt) * float(pool.size())), pool.size() - 1)]
				st = _try(design, kind, def, c, placed, r, s, attempt * 131 + n + ti * 4099, why)
				if not st.is_empty():
					break
			if not st.is_empty():
				break
		t_try += Time.get_ticks_usec() - tt
		if st.is_empty():
			failed[kind] = true
			why["no_spot_" + kind] = int(why.get("no_spot_" + kind, 0)) + 1
			continue
		_story(design, st, def, r, s, placed.size(), knobs, used, lay_n, {})
		placed.append(st)
	why["ms_candidates"] = t_cand / 1000.0
	why["ms_tries"] = t_try / 1000.0
	return placed


# ------------------------------------------------------------------ candidates

## A kind's candidate spots in tiers (tried in order), made once per kind (grid kinds share one raw grid).
static func _pool_of(design: RegionDesign, kind: String, def: Dictionary, s: int, pr: Rect2, segs: Dictionary, pools: Dictionary, raw: Dictionary) -> Array:
	if pools.has(kind):
		return pools[kind]
	var place := String(def.get("place", "open"))
	var rk := "grid" if place in GRID_PLACES else (place if place in ["on_road", "river_span"] else kind)
	if not raw.has(rk):
		raw[rk] = _candidates(design, place, def, s, pr)
		if rk == "grid":
			for c0: Dictionary in raw[rk]:
				c0["rd"] = _road_dist(segs, c0["pos"])
	var all := _filter_road(design, raw[rk], def, segs)
	var tiers: Array = []
	if place == "shore":
		# Lakes' shores first (a wreck on a lake), the river's banks as the fallback.
		var lake: Array = all.filter(func(c: Dictionary) -> bool: return String(c.get("shore_of", "")) == "lake")
		var river: Array = all.filter(func(c: Dictionary) -> bool: return String(c.get("shore_of", "")) != "lake")
		if not lake.is_empty():
			tiers.append(lake)
		tiers.append(river)
	else:
		tiers.append(all)
	pools[kind] = tiers
	return tiers


const GRID_PLACES := ["remote", "woods", "open", "rise", "rocky"]


## Whether a place of this kind turns freely (any yaw) rather than in quarter turns (_rules.json free_yaw_places).
static func _free(place: String) -> bool:
	return place in (PoiSetpieceGrammar.rules().get("free_yaw_places", []) as Array)


## A candidate whose local +Z points along `dir`: its yaw when the kind turns freely, and its nearest quarter turn.
static func _facing(c: Dictionary, dir: Vector2, free: bool) -> Dictionary:
	c["rot"] = RegionSites.SitePlan.quarter(dir)
	if free:
		c["yaw"] = atan2(dir.x, dir.y)
	return c


## Spots a kind of place may try: {pos, rot, yaw (free turns), extra}. Roads, the river and the lakes' shores are
## walked; open ground is a jittered grid.
static func _candidates(design: RegionDesign, place: String, def: Dictionary, s: int, pr: Rect2) -> Array:
	var out: Array = []
	var rr := PoiSetpieceGrammar.rules()
	var step := float(rr.get("road_probe_step_m", 18.0))
	var free := _free(place)
	var axis_cos := cos(deg_to_rad(float(rr.get("quarter_turn_slack_deg", 20.0))))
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
						var hz := float(hv[1])               # local +Z faces the road, whatever the turn
						var gap := lerpf(float(rm[0]), float(rm[1]), _d(s, 9, q, int(side + 1.0)))
						var hw := 3.0
						out.append(_facing({"pos": (poly[q] + nrm * (hw + gap + hz)).snapped(SNAP)}, -nrm, free))
		"on_road":
			for id2: String in design.road_ids:
				if int(design.road_kinds.get(id2, 0)) != 1:
					continue
				var poly2: PackedVector2Array = design.road_splines[id2]
				for q2 in range(2, poly2.size() - 2):
					var tg2 := (poly2[q2 + 1] - poly2[q2 - 1]).normalized()
					if not pr.has_point(poly2[q2]):
						continue                      # past the bounds: the highroad's climb out of the valley
					if free:
						# Any heading, on a straight enough stretch (the road along local Z).
						var ta := (poly2[q2] - poly2[q2 - 2]).normalized()
						var tb := (poly2[q2 + 2] - poly2[q2]).normalized()
						if ta.dot(tb) >= cos(deg_to_rad(float(rr.get("straight_deg", 14.0)))):
							var c2 := _facing({"pos": poly2[q2].snapped(SNAP), "road": id2}, tg2, true)
							out.append(c2)
					elif absf(tg2.x) > axis_cos or absf(tg2.y) > axis_cos:
						# Road along local Z: rot 0 when it runs north-south, 1 when east-west.
						out.append({"pos": poly2[q2].snapped(SNAP), "rot": 0 if absf(tg2.y) > axis_cos else 1, "road": id2})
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
					if hw3 > float(def.get("max_river_half_m", 9.0)):
						continue
					if free:
						# Local Z along the river, the span along local X.
						out.append(_facing({"pos": p.snapped(SNAP), "river_hw": hw3}, tg3, true))
					elif absf(tg3.x) > axis_cos or absf(tg3.y) > axis_cos:
						out.append({"pos": p.snapped(SNAP), "rot": 0 if absf(tg3.y) > axis_cos else 1, "river_hw": hw3})
				else:
					var hv2: Array = def.get("half", [6, 11])
					for side2: float in [-1.0, 1.0]:
						var nrm2 := Vector2(-tg3.y, tg3.x) * side2
						var hz2 := float(hv2[1])             # the bow (local +Z) toward the water
						if q3 % 2 == 1:
							continue
						var edge := _edge_along(design, p, nrm2, hw3 + 40.0)
						if edge < 0.0:
							continue
						for back: float in [1.0, 3.0, 5.0]:
							out.append(_facing({"pos": (p + nrm2 * (edge + hz2 + back)).snapped(SNAP), "shore_of": "river"}, -nrm2, free))
			if place == "shore":
				# Round every lake: its shore walked every lake.shore_step_m, the bow toward the middle.
				var hv3: Array = def.get("half", [6, 11])
				var sstep := float(rr.get("lake_shore_step_m", 9.0))
				for lk: Dictionary in design.lakes:
					var lc: Vector2 = lk["pos"]
					var rad := float(lk["radius"])
					var nseg := maxi(int(TAU * rad / sstep), 8)
					for a in nseg:
						var dir := Vector2.from_angle(TAU * float(a) / float(nseg))
						var edge2 := _edge_along(design, lc, dir, rad * 1.7)
						if edge2 < 0.0:
							continue
						for back2: float in [1.0, 3.0]:
							out.append(_facing({"pos": (lc + dir * (edge2 + float(hv3[1]) + back2)).snapped(SNAP), "shore_of": "lake"}, -dir, free))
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


## The water's edge walking out from `from` (in the water) along `dir`: the distance to the first dry ground, by
## bisection between the wet start and a dry point `reach` out; -1 when the start is dry or the far point wet.
static func _edge_along(design: RegionDesign, from: Vector2, dir: Vector2, reach: float) -> float:
	if not wet(design, from.x, from.y):
		return -1.0
	var far := from + dir * reach
	if wet(design, far.x, far.y):
		return -1.0
	var lo := 0.0
	var hi := reach
	for _b in 7:
		var mid := (lo + hi) * 0.5
		var mp := from + dir * mid
		if wet(design, mp.x, mp.y):
			lo = mid
		else:
			hi = mid
	return hi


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

static func _try(design: RegionDesign, kind: String, def: Dictionary, cand: Dictionary, placed: Array, r: Dictionary, s: int, n: int, why: Dictionary, chronicle := false) -> Dictionary:
	var place := String(def.get("place", "open"))
	var centre: Vector2 = cand["pos"]
	var rot := int(cand["rot"])
	var has_yaw := cand.has("yaw")
	var yaw := float(cand["yaw"]) if has_yaw else float(rot) * PI * 0.5
	var hv: Array = def.get("half", [8, 8])
	var lh := Vector2(float(hv[0]), float(hv[1]))
	var along := turn_yaw(yaw, Vector2(0.0, 1.0))      # local +Z in the world
	var across := turn_yaw(yaw, Vector2(1.0, 0.0))     # local +X
	if place == "river_span":
		# The design's own river (it wanders off the plan's line): the bridge's middle must be in it, and so must the
		# water a little up and down stream (the span crosses square, not along a bend).
		var rc := design._query_river_info(centre.x, centre.y)
		if rc.x > -1.0 or rc.y > float(def.get("max_river_half_m", 9.0)):
			why["span"] = int(why.get("span", 0)) + 1
			return {}
		if has_yaw:
			for sd: float in [-1.0, 1.0]:
				var e := centre + along * sd * lh.y
				if design._query_river_info(e.x, e.y).x > -0.5:
					why["span"] = int(why.get("span", 0)) + 1
					return {}
		cand = cand.duplicate()
		cand["river_hw"] = rc.y
		lh.x = rc.y + 6.0
	if place == "on_road" and has_yaw:
		# The road runs straight through: on its carriageway at both ends of the place too.
		for sd2: float in [-1.0, 1.0]:
			var e2 := centre + along * sd2 * lh.y
			if RegionSites._road_at(design, e2.x, e2.y).x > -0.8:
				why["bend"] = int(why.get("bend", 0)) + 1
				return {}
	if place == "shore":
		# The bow end must reach the water: wet within 6 m past it (river or lake), its own ground dry.
		var bow := centre + along * lh.y
		var tip := bow + along * float(r.get("shore_reach_m", 6.0))
		if wet(design, bow.x, bow.y) or not wet(design, tip.x, tip.y):
			why["shore"] = int(why.get("shore", 0)) + 1
			return {}
	# The world box of the turned footprint.
	var ca := absf(cos(yaw))
	var sa := absf(sin(yaw))
	var half := Vector2(ca * lh.x + sa * lh.y, sa * lh.x + ca * lh.y)
	var reach := lh.length()
	if not design.playable().grow(-20.0 - reach).has_point(centre):
		why["bounds"] = int(why.get("bounds", 0)) + 1
		return {}
	# Spacing.
	for o: Dictionary in placed:
		var dd := (o["pos"] as Vector2).distance_to(centre)
		var same := String(o["kind"]) == "poi_" + kind and not chronicle
		if dd < float(r.get("min_spacing_m", 70.0)) or (same and dd < float(r.get("same_kind_spacing_m", 380.0))):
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
	if place in GRID_PLACES:
		var rd := float(cand.get("rd", road_c if road_c < 99.0 else 9999.0))
		if rd - reach * 0.5 < float(rm[0]) or rd > float(rm[1]) + reach:
			why["road_dist"] = int(why.get("road_dist", 0)) + 1
			return {}
	var xs := PackedFloat64Array()
	var zs := PackedFloat64Array()
	var nx := int(ceil(lh.x)) + 1
	var nz := int(ceil(lh.y)) + 1
	for gi in nx + 1:
		for gj in nz + 1:
			var wp := centre + turn_yaw(yaw, Vector2(-lh.x + lh.x * 2.0 * float(gi) / float(nx), -lh.y + lh.y * 2.0 * float(gj) / float(nz)))
			xs.append(wp.x)
			zs.append(wp.y)
	var lane := float(def.get("road_lane_m", 3.2))
	var water_ok := place == "river_span"
	# Cheapest first: the relief at the corners and the middle.
	var cx9 := PackedFloat64Array()
	var cz9 := PackedFloat64Array()
	for cc: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2.ZERO]:
		var wc := centre + turn_yaw(yaw, cc * lh)
		cx9.append(wc.x)
		cz9.append(wc.y)
	var hs9 := design.design_heights(cx9, cz9)
	var lo9 := INF
	var hi9 := -INF
	for h9 in hs9:
		lo9 = minf(lo9, h9)
		hi9 = maxf(hi9, h9)
	if hi9 - lo9 > float(def.get("relief_max", 2.5)) and not water_ok:
		why["relief"] = int(why.get("relief", 0)) + 1
		return {}
	var road_far := road_c > reach + 6.0 and place != "on_road"
	var wets := PackedByteArray()
	wets.resize(xs.size())
	for k in xs.size():
		# Any water: the river, a lake, a pool, a mire (the design node's own).
		if wet(design, xs[k], zs[k]):
			if not water_ok:
				why["water"] = int(why.get("water", 0)) + 1
				return {}
			wets[k] = 1
		if place != "on_road" and not road_far and RegionSites._road_at(design, xs[k], zs[k]).x < float(r.get("road_clear_m", 3.0)):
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
		if wets[k2] == 1:
			continue
		lo = minf(lo, hs[k2])
		hi = maxf(hi, hs[k2])
		sum += hs[k2]
		cnt += 1
	if cnt == 0 or hi - lo > float(def.get("relief_max", 2.5)):
		why["relief"] = int(why.get("relief", 0)) + 1
		return {}
	# The same footprint on a 9 x 9 lattice (the placement check's, tests/poi_place_check.gd): the metre grid above can
	# step over a bank's lowest dry strip at the water's edge (an old bridge passed at 4.4 m that is 5.6 m).
	var xl := PackedFloat64Array()
	var zl := PackedFloat64Array()
	for li in 9:
		for lj in 9:
			var lp := centre + turn_yaw(yaw, Vector2(lerpf(-lh.x, lh.x, float(li) / 8.0), lerpf(-lh.y, lh.y, float(lj) / 8.0)))
			if not wet(design, lp.x, lp.y):
				xl.append(lp.x)
				zl.append(lp.y)
	for hl in design.design_heights(xl, zl):
		lo = minf(lo, hl)
		hi = maxf(hi, hl)
	if hi - lo > float(def.get("relief_max", 2.5)):
		why["relief"] = int(why.get("relief", 0)) + 1
		return {}
	var y := snappedf(sum / float(cnt), 0.25)
	if place == "on_road":
		y = snappedf(RegionSites._road_at(design, centre.x, centre.y).y, 0.25)
		# The canvas is level: the road's bed may not climb or fall more than road_bed_dev_m along the place (it
		# would bury one end of it and leave the other standing on air).
		var dev := float(r.get("road_bed_dev_m", 0.5))
		var rhw := lane
		for sd3: float in [-1.0, -0.5, 0.5, 1.0]:
			var e3 := centre + along * sd3 * (lh.y + 0.75)
			if absf(RegionSites._road_at(design, e3.x, e3.y).y - y) > dev:
				why["grade"] = int(why.get("grade", 0)) + 1
				return {}
			# ... and its shoulders (no pad is laid within a metre of the carriageway).
			for sh: float in [-1.0, 1.0]:
				var e4 := e3 + across * sh * (rhw + 0.5)
				if absf(design.design_height(e4.x, e4.y) - y) > dev + 0.3:
					why["grade"] = int(why.get("grade", 0)) + 1
					return {}
	# No drop beside it: a mesa's rim, a canyon's lip, a crag's edge (the ground past the pad's apron). A road post
	# stands in its road's own graded cut.
	if not water_ok and place != "on_road":
		var ring := float(r.get("edge_ring_m", 9.0))
		var drop := float(r.get("edge_drop_m", 4.0)) + float(def.get("relief_max", 2.5)) * 0.5
		var ex := PackedFloat64Array()
		var ez := PackedFloat64Array()
		var en := int(r.get("edge_points", 32))
		for a in en:
			var dir := Vector2.from_angle(TAU * float(a) / float(en))
			var rim := Vector2(clampf(dir.x * 1.0e3, -lh.x, lh.x), clampf(dir.y * 1.0e3, -lh.y, lh.y))
			var wp2 := centre + turn_yaw(yaw, rim + dir * ring)
			ex.append(wp2.x)
			ez.append(wp2.y)
		var eh := design.design_heights(ex, ez)
		for a2 in en:
			if absf(eh[a2] - y) > drop and not wet(design, ex[a2], ez[a2]) and RegionSites._road_at(design, ex[a2], ez[a2]).x >= 1.0:
				why["edge"] = int(why.get("edge", 0)) + 1
				return {}
	# The kind's own ground: woods, a rise, rock.
	match place:
		"woods":
			if design.woods(centre.x, centre.y) < float(def.get("woods_min", 0.25)):
				why["woods"] = int(why.get("woods", 0)) + 1
				return {}
		"rise":
			var around := 0.0
			for a3 in 8:
				var ang := float(a3) * TAU / 8.0
				around += design.design_height(centre.x + cos(ang) * 45.0, centre.y + sin(ang) * 45.0)
			if y < around / 8.0 + 0.5:
				why["rise"] = int(why.get("rise", 0)) + 1
				return {}
		"rocky":
			var rock := float(design.sample_biome(centre.x, centre.y).get("rock_weight", 0.0))
			var hi2 := -INF
			var lo2 := INF
			for a4 in 6:
				var ang2 := float(a4) * TAU / 6.0
				var hh := design.design_height(centre.x + cos(ang2) * 30.0, centre.y + sin(ang2) * 30.0)
				hi2 = maxf(hi2, hh)
				lo2 = minf(lo2, hh)
			if rock < 0.25 and hi2 - lo2 < 3.0:
				why["rocky"] = int(why.get("rocky", 0)) + 1
				return {}
	# The biome must fit the kind (the Chronicle's own sites stand where it put them).
	var biome := design.biome_at(centre.x, centre.y)
	var fam := String(PoiStyle.biome_json(biome).get("family", ""))
	var bf: Dictionary = def.get("biomes", {})
	var fit := float((bf.get("families", {}) as Dictionary).get(fam, bf.get("default", 1.0)))
	if not chronicle and _d(s, 13, n) * 2.0 > fit:
		why["biome"] = int(why.get("biome", 0)) + 1
		return {}
	# Pads: the place's own, or the two banks of a bridge. A freely turned place lays a chain of round pads along
	# its long axis (pads are rectangles on the world's axes or discs).
	var pads := PackedFloat64Array()
	var mat := float(def.get("pad_mat", -1))
	var apron := float(r.get("pad_apron_m", 3.0))
	var extras := {}
	if place == "river_span":
		var hw := float(cand.get("river_hw", 6.0))
		var w := float(def.get("half", [0, 3.0])[1])
		var wy := design.water_at(centre.x, centre.y)
		# The piers reach the river's bed: the lowest ground under the span, the plan's and the page's (a deeper bed than
		# 2.5 m under the water left them standing on nothing once the river's levels moved, planner_rev 3).
		var bx := PackedFloat64Array()
		var bz := PackedFloat64Array()
		var bh2 := lh + Vector2(1.0, 2.0)               # the abutments' and cutwaters' reach past the deck
		var nbi := int(ceil(bh2.x * 2.0 / 0.5))        # every 0.5 m, as the pier columns stand: a narrow channel between
		var nbj := int(ceil(bh2.y * 2.0 / 0.5))        # coarser samples left piers short of it
		for bi in nbi + 1:
			for bj in nbj + 1:
				var bpp := centre + turn_yaw(yaw, Vector2(lerpf(-bh2.x, bh2.x, float(bi) / float(nbi)), lerpf(-bh2.y, bh2.y, float(bj) / float(nbj))))
				bx.append(bpp.x)
				bz.append(bpp.y)
		var bed_y := wy - 2.5
		for bh in design.design_heights(bx, bz):
			bed_y = minf(bed_y, bh)
		for bk in bx.size():
			bed_y = minf(bed_y, design.sample_height(bx[bk], bz[bk]))      # the page's own ground, carved channel and all
		extras = {"span_half": lh.x, "deck_m": 0.5, "drop_m": clampf(y - bed_y + 0.25, 2.0, 12.0)}
		for side: float in [-1.0, 1.0]:
			var bp := centre + across * side * (hw + 3.5)
			if has_yaw:
				pads.append_array(PackedFloat64Array([bp.x, bp.y, maxf(w, 1.5), y, mat, 0.0, 0.0, 2.0]))
			else:
				var bh := Vector2(1.5, w) if (rot & 1) == 0 else Vector2(w, 1.5)
				pads.append_array(PackedFloat64Array([bp.x, bp.y, 0.0, y, mat, bh.x, bh.y, 2.0]))
	elif has_yaw and absf(fmod(yaw, PI * 0.5)) > 0.001:
		pads.append_array(_disc_chain(centre, yaw, lh, y, mat, apron))
	else:
		pads.append_array(PackedFloat64Array([centre.x, centre.y, 0.0, y, mat, half.x, half.y, apron]))
	if place == "on_road":
		extras["road_lane_m"] = lane
	for p in range(0, pads.size(), 8):
		if not RegionSites.pad_allowed(design, pads, p):
			why["pad"] = int(why.get("pad", 0)) + 1
			return {}
	var id := "poi_%s_%d_%d" % [kind, int(centre.x), int(centre.y)]
	var out := {"id": id, "kind": "poi_" + kind, "pos": centre, "rot": rot, "seed": s, "y": y, "half": half,
		"local_half": lh, "parts": [], "hedge": PackedVector2Array(), "posts": PackedVector2Array(), "gate": centre, "door": centre,
		"track": PackedVector2Array(), "keep_rects": [Rect2(centre - half, half * 2.0)], "keep_clear": [], "pads": pads,
		"road": String(cand.get("road", "")), "biome": biome, "extras": extras}
	if has_yaw:
		out["yaw"] = yaw
	if cand.has("shore_of"):
		out["shore_of"] = String(cand["shore_of"])
	return out


## Round pads covering a turned rectangle (half extents lh, turned by yaw): discs along its long axis, each wide
## enough to reach the corners of its stretch.
static func _disc_chain(centre: Vector2, yaw: float, lh: Vector2, y: float, mat: float, apron: float) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	var long_x := lh.x >= lh.y
	var lng := lh.x if long_x else lh.y
	var sht := lh.y if long_x else lh.x
	var n := maxi(int(ceil(lng / maxf(sht, 0.5))), 1)
	var seg := lng / float(n)                 # half length of each disc's stretch
	var rad := sqrt(seg * seg + sht * sht)
	for i in n:
		var t := -lng + seg * (2.0 * float(i) + 1.0)
		var lp := Vector2(t, 0.0) if long_x else Vector2(0.0, t)
		var wp := centre + turn_yaw(yaw, lp)
		out.append_array(PackedFloat64Array([wp.x, wp.y, rad, y, mat, 0.0, 0.0, apron]))
	return out


# ------------------------------------------------------------------ the story

## Layout, state, era, cause, culture, hook and what it leads to; then the one part the block's worker grows.
## `row`: the Chronicle's site row the place stands for ({} for a seed-made place): its plan seed grows the set piece,
## its history gives the cause, the era and the state.
static func _story(design: RegionDesign, st: Dictionary, def: Dictionary, r: Dictionary, s: int, idx: int, knobs: Dictionary, used: Dictionary, lay_n: Dictionary, row: Dictionary) -> void:
	var kind := String(st["kind"]).substr(4)
	var key := K_STORY * 100 + idx
	var ids: Array = []
	for l: Dictionary in def.get("layouts", []):
		ids.append(String(l["id"]))
	var nth := int(lay_n.get(kind, 0))
	lay_n[kind] = nth + 1
	var chron := not row.is_empty()
	var pseed := int(row.get("plan_seed", 0)) & 0x7fffffff if chron else int(RealmRng.draw_u64(s, ENT, STREAM, key, 9) & 0x7fffffff)
	# The layout: a kind walks its layouts with a stride of its own, so two seeds in a row never give a kind the same
	# layout (its first place; later places of the kind step on). A Chronicle site takes its role's layout when the
	# kind names one (role_layouts), else one from its plan seed.
	var layout := ""
	if chron and (def.get("role_layouts", {}) as Dictionary).has(String(row.get("role", ""))):
		layout = String(def["role_layouts"][String(row["role"])])
	elif chron:
		layout = String(ids[pseed % ids.size()]) if not ids.is_empty() else ""
	else:
		layout = _cycle_layout(kind, ids, s, nth)
	# The state: the Chronicle's history when it says (a sack ruins, a plague empties, an occupant holds), else a
	# draw; a valley never holds the same kind, layout and state twice.
	var states: Dictionary = def.get("states", {})
	var history := _history(r, kind, row)
	var state := String(history.get("state", ""))
	if state == "":
		for again in 24:
			state = _pick(states, s, key, 2 + again * 16)
			if not used.has("%s/%s/%s" % [kind, layout, state]):
				break
		if used.has("%s/%s/%s" % [kind, layout, state]):
			# Every state of this layout is taken: the next layout of the kind.
			for li in ids.size():
				var alt := String(ids[(ids.find(layout) + 1 + li) % ids.size()])
				if not used.has("%s/%s/%s" % [kind, alt, state]):
					layout = alt
					break
	used["%s/%s/%s" % [kind, layout, state]] = true
	var source := "chronicle" if chron else "seed"
	var cause := String(history.get("cause", ""))
	if cause == "":
		# The region's Chronicle events (design meta poi_events) that fit the kind, else the seed's.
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
	if history.has("years_ago"):
		years_ago = int(history["years_ago"])
		era = _era_of(r, years_ago, era)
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
	var reg_poi := String(row.get("poi", "")) if chron and String(row.get("poi", "")) != "" else String(def.get("registry_poi", ""))
	var situations: Array = _registry_situations(reg_poi) if chron and reg_poi != String(def.get("registry_poi", "")) else def.get("situations", _registry_situations(reg_poi))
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
	st["poi"] = {"kind": kind, "layout": layout, "culture": culture, "biome": String(st["biome"]), "era": era,
		"years_ago": years_ago, "cause": cause, "state": state, "hook": hook, "hook_detail": detail, "leads_to": leads_to,
		"history_source": source, "registry_poi": reg_poi, "dark": bool(def.get("dark", false)),
		"situations": situations, "plan_seed": pseed}
	if chron:
		st["poi"]["chronicle_id"] = row.get("id", 0)
		st["poi"]["role"] = String(row.get("role", ""))
		st["poi"]["history"] = row.get("history", [])
	# Where the hook is: its anchor (data) in the place's own axes, and in the world.
	var hv: Array = def.get("half", [8, 8])
	var lh := Vector2(float(hv[0]), float(hv[1]))
	if lh.x <= 0.0:
		lh.x = float((st["extras"] as Dictionary).get("span_half", 9.0))
	var anchors: Dictionary = (PoiStyle._json(HOOKS_REL).get("anchors", {}) as Dictionary).duplicate()
	anchors.merge(def.get("anchors", {}), true)
	var fa: Array = anchors.get(hook, [0.0, 0.8])
	var local := Vector2(float(fa[0]) * lh.x, float(fa[1]) * lh.y).snapped(Vector2(0.125, 0.125))
	var world: Vector2 = (st["pos"] as Vector2) + turn_yaw(yaw_of(st), local)
	st["poi"]["hook_pos"] = world
	st["poi"]["hook_y"] = float(st["y"])
	st["poi"]["hook_facing"] = int(st["rot"])
	var spec := {"kind": kind, "layout": layout, "state": state, "culture": culture, "biome": String(st["biome"]),
		"seed": pseed, "gore": String(knobs.get("gore", "low")), "cause": cause, "era": era, "extras": st["extras"],
		"hook": hook, "hook_detail": detail, "hook_local": local}
	st["parts"] = [{"id": String(st["id"]) + "_set", "kind": "poi", "type": kind, "pos": st["pos"], "rot": st["rot"],
		"seed": pseed, "y": st["y"], "spec": spec}]
	if st.has("yaw"):
		st["parts"][0]["yaw"] = float(st["yaw"])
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


## The layout of a kind's nth place in a valley of seed `s`: the kind's layouts walked from a start and with a
## stride of the kind's own (a hash of its name; the stride shares no factor with the count), one step a seed, so a
## kind never shows the same layout in two seeds in a row; its later places in one valley step on from the first.
static func _cycle_layout(kind: String, ids: Array, s: int, nth: int) -> String:
	var n := ids.size()
	if n == 0:
		return ""
	var hh := 0
	for ch in kind.to_utf8_buffer():
		hh = (hh * 131 + ch) & 0x7fffffff
	var strides: Array = []
	for k in range(1, n):
		var a := k
		var b := n
		while b != 0:
			var t := a % b
			a = b
			b = t
		if a == 1:
			strides.append(k)
	if strides.is_empty():
		strides = [1]
	var stride: int = strides[(hh / 7) % strides.size()]
	var i := posmod(hh % n + s * stride + nth, n)
	return String(ids[i])


## What a Chronicle site's history says of the place: {cause, state, years_ago} (each only when it says it). The
## events map through _rules.json chronicle_causes (the first that names the kind gives the cause) and
## chronicle_states (cause -> state); an occupant makes it occupied.
static func _history(r: Dictionary, kind: String, row: Dictionary) -> Dictionary:
	var out := {}
	if row.is_empty():
		return out
	var cc: Dictionary = r.get("chronicle_causes", {})
	var cs: Dictionary = r.get("chronicle_states", {})
	var evs: Array = row.get("history", []) if row.get("history", []) is Array else []
	for ev: Variant in evs:
		var tok := ""
		var ago := -1
		if ev is Dictionary:
			var d: Dictionary = ev
			tok = String(d.get("kind_token", d.get("kind", d.get("event", ""))))
			if d.has("years_ago"):
				ago = int(d["years_ago"])
			elif d.has("year") and row.has("now_year"):
				ago = int(row["now_year"]) - int(d["year"])
		else:
			tok = String(ev)
		if cc.has(tok) and kind in (cc[tok] as Array):
			out["cause"] = tok
			if cs.has(tok):
				out["state"] = String(cs[tok])
			if ago >= 0:
				out["years_ago"] = ago
			break
	var occ: Variant = row.get("occupant", null)
	if not out.has("state") and occ != null and str(occ) != "" and str(occ) != "0":
		out["state"] = "occupied"
	return out


## The era whose years hold `years_ago` (the first in _rules.json eras), else `fallback`.
static func _era_of(r: Dictionary, years_ago: int, fallback: String) -> String:
	for e: Dictionary in r.get("eras", []):
		var ya: Array = e.get("years_ago", [0, 0])
		if years_ago >= int(ya[0]) and years_ago <= int(ya[1]):
			return String(e["id"])
	return fallback


## Where a Chronicle site row stands in the region (metres from the region's centre): beside its nearest settlement's
## hamlet when that settlement is drawn here (the cut moves the hamlets: a site keeps its offset from its own), else
## from the focus settlement at the centre.
static func _row_pos(design: RegionDesign, row: Dictionary) -> Vector2:
	var off := Vector2(float(row.get("dx_m", 0.0)), float(row.get("dz_m", 0.0)))
	var near := int(row.get("near_id", 0))
	if near != 0:
		for hm: Dictionary in design.hamlets:
			if int(hm.get("settlement_id", -1)) == near:
				return (hm["pos"] as Vector2) + off
	return Vector2(float(row.get("fx_m", 0.0)), float(row.get("fz_m", 0.0)))


## The Chronicle's non-settlement sites (Chronicle.get_sites, docs/prod/worldgen/RECORDS.md section 4) that fall in a
## journey's region, as the rows the planner reads (design meta poi_sites): {id, role, poi, kind, plan_seed, history,
## occupant, dark, fx_m, fz_m (from the focus settlement), near_id, dx_m, dz_m (from its nearest settlement)}.
## Positions are voxels (1/16 m, origin the world's north-west corner); the focus settlement stands at the region's
## centre. A row's kind: its registry POI's (_rules.json chronicle_pois), else its role's (chronicle_roles); rows of
## no kind (dungeons: cloud K's) are left out. Empty when the Chronicle has no get_sites (today).
static func sites_from(chronicle: Object, plan: Dictionary) -> Array:
	var out: Array = []
	if chronicle == null or not chronicle.has_method(&"get_sites") or not chronicle.has_method(&"get_settlements"):
		return out
	var inputs: Dictionary = plan.get("inputs", {})
	var focus := int(inputs.get("focus_settlement_id", 0))
	var vox := {}
	for st: Variant in chronicle.call(&"get_settlements"):
		if st is Dictionary:
			vox[int((st as Dictionary).get("id", 0))] = Vector2(float((st as Dictionary).get("x", 0)), float((st as Dictionary).get("z", 0)))
	if not vox.has(focus):
		return out
	var fv: Vector2 = vox[focus]
	var half := float((plan.get("bounds", {}) as Dictionary).get("half_m", 1000.0))
	var region_ids := {}
	for i: Variant in inputs.get("settlement_ids", []):
		region_ids[int(i)] = true
	var r := PoiSetpieceGrammar.rules()
	var vpm := float(r.get("chronicle_voxels_per_m", 16.0))
	var now: Variant = chronicle.call(&"get_date") if chronicle.has_method(&"get_date") else null
	var rows: Array = []
	for v: Variant in chronicle.call(&"get_sites"):
		if v is Dictionary:
			rows.append(v)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("id", 0)) < int(b.get("id", 0)))
	for d: Dictionary in rows:
		var kind := kind_of_row(r, d)
		if kind == "":
			continue
		var p := Vector2(float(d.get("x", 0)), float(d.get("z", 0)))
		var f := (p - fv) / vpm
		var near := int(d.get("near", 0))
		var anchor_in := near != 0 and near != focus and region_ids.has(near) and vox.has(near)
		if not anchor_in and (absf(f.x) > half or absf(f.y) > half):
			continue                       # outside the region's cut
		var o := (p - (vox[near] as Vector2)) / vpm if anchor_in else Vector2.ZERO
		if anchor_in and o.length() > float(r.get("chronicle_near_m", 700.0)):
			continue
		var row := {"id": d.get("id", 0), "role": String(d.get("kind", "")), "poi": String(d.get("poi", "")), "kind": kind,
			"plan_seed": int(d.get("plan_seed", 0)), "history": d.get("history", []), "occupant": d.get("occupant", null),
			"dark": bool(d.get("dark", false)), "fx_m": f.x, "fz_m": f.y, "near_id": near if anchor_in else 0,
			"dx_m": o.x, "dz_m": o.y}
		if now is Dictionary and (now as Dictionary).has("year"):
			row["now_year"] = int((now as Dictionary)["year"])
		out.append(row)
	return out


## The Chronicle's positioned events (Chronicle.get_poi_events, docs/prod/worldgen/RECORDS.md section 4) that fall in
## a journey's region, as the rows the planner reads (design meta poi_events): {event_id, year, kind_token, place,
## fx_m, fz_m (from the focus settlement), years_ago (when the Chronicle has a date)}, in event order. An event at a
## settlement of the region counts wherever the cut moved it; any other only inside the region's square. A set piece
## whose own history says nothing takes its cause from these (chronicle_causes), so a seed-placed ruin stands where
## the region's real history (a sack, a fire, a plague) can explain it. Empty without a live Chronicle.
static func events_from(chronicle: Object, plan: Dictionary) -> Array:
	var out: Array = []
	if chronicle == null or not chronicle.has_method(&"get_poi_events") or not chronicle.has_method(&"get_settlements"):
		return out
	var inputs: Dictionary = plan.get("inputs", {})
	var focus := int(inputs.get("focus_settlement_id", 0))
	var vox := {}
	for st: Variant in chronicle.call(&"get_settlements"):
		if st is Dictionary:
			vox[int((st as Dictionary).get("id", 0))] = Vector2(float((st as Dictionary).get("x", 0)), float((st as Dictionary).get("z", 0)))
	if not vox.has(focus):
		return out
	var fv: Vector2 = vox[focus]
	var half := float((plan.get("bounds", {}) as Dictionary).get("half_m", 1000.0))
	var region_ids := {}
	for i: Variant in inputs.get("settlement_ids", []):
		region_ids[int(i)] = true
	region_ids[focus] = true
	var r := PoiSetpieceGrammar.rules()
	var vpm := float(r.get("chronicle_voxels_per_m", 16.0))
	var cc: Dictionary = r.get("chronicle_causes", {})
	var now: Variant = chronicle.call(&"get_date") if chronicle.has_method(&"get_date") else null
	var now_year := int((now as Dictionary).get("year", 0)) if now is Dictionary else 0
	var rows: Array = []
	for v: Variant in chronicle.call(&"get_poi_events"):
		if v is Dictionary and cc.has(String((v as Dictionary).get("kind_token", ""))):
			rows.append(v)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("event_id", 0)) < int(b.get("event_id", 0)))
	for d: Dictionary in rows:
		var f := (Vector2(float(d.get("x", 0)), float(d.get("z", 0))) - fv) / vpm
		if not region_ids.has(int(d.get("place", 0))) and (absf(f.x) > half or absf(f.y) > half):
			continue                       # outside the region's cut
		var row := {"event_id": int(d.get("event_id", 0)), "year": int(d.get("year", 0)), "kind_token": String(d.get("kind_token", "")),
			"place": int(d.get("place", 0)), "fx_m": f.x, "fz_m": f.y}
		if now is Dictionary:
			row["years_ago"] = maxi(0, now_year - int(d.get("year", 0)))
		out.append(row)
	return out


## The set-piece kind of a Chronicle site row: its registry POI's (chronicle_pois), else its role's (chronicle_roles).
static func kind_of_row(r: Dictionary, d: Dictionary) -> String:
	var by_poi: Dictionary = r.get("chronicle_pois", {})
	var by_role: Dictionary = r.get("chronicle_roles", {})
	var poi := String(d.get("poi", ""))
	if by_poi.has(poi):
		return String(by_poi[poi])
	return String(by_role.get(String(d.get("kind", "")), ""))
