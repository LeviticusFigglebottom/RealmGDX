class_name WaysideModel
extends RefCounted
## Cloud U part 2: life beside the road, the pure model. No scene, no session: roads, sites and the world's facts in,
## scenes out. Deterministic (RealmRng, STREAM_TRV_ENCOUNTER keyed by the site and the hour block).
##
##   sites_for(doc, roads, anchors, water_fn, junctions, town)  where something may happen: the roadside vignettes the
##       world grammar placed (WorldGrammar.get_vignette_anchors), and an open site every density.open_step_m along
##       each road outside the town where no vignette stands. Each carries the scene kinds it allows (by the
##       vignette's type, or by the road's biome for an open site), near_water, near_town and junction.
##   scenes(doc, sites, roads, world)  who is there now. `world`: {seed, day, hour, season, war (0..1), fair (bool),
##       knob (0..3), deaths: [{name, how}], condemned: [{name, crime}], traces: [{id, kind, year, what}]}.
##       Returns {scenes: [...], fair: bool, target: {road: n}}; a scene is {id, site, kind, trace_kind, road, s,
##       pos (Vector2), people, cast: [{role, pose, off (Vector2), yaw, child}], fire, unique, vars, score}.
##   density(res, roads)  the measured mean: scenes, people, per road {len, count, max_gap}, mean_gap_m, max_gap_m.
##
## The loop (VISION 2.1): a target count per road from its length outside the town, the mean gap and the knob;
## night thins it, a fair fills it, war turns the people's places into traces (a burned camp, an abandoned field);
## any gap longer than max_gap_m gets the best site in it; never two scenes within min_gap_m, never more than
## cap_per_100m in any 100 m, never more than people_cap people in all.

const DOC_PATH := "surfacing/wayside_life.json"
const STREAM := RealmRng.STREAM_TRV_ENCOUNTER
## Entity salt so the wayside's draws never share a key with the road encounters' (which use the slot as entity).
const SALT := 0x5741595349444500

static var _doc_cache: Dictionary = {}


static func doc() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = doc_q144()
	ValleyLife.QE("wayside_model.doc", _qt)
	return _qr


static func doc_q144() -> Dictionary:
	if _doc_cache.is_empty():
		var d: Variant = DataRoot.load_json(DOC_PATH)
		_doc_cache = d if d is Dictionary else {}
	return _doc_cache


static func dens(d: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = dens_q144(d)
	ValleyLife.QE("wayside_model.dens", _qt)
	return _qr


static func dens_q144(d: Dictionary) -> Dictionary:
	return d.get("density", {}) as Dictionary


static func clamp_knob(d: Dictionary, k: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = clamp_knob_q144(d, k)
	ValleyLife.QE("wayside_model.clamp_knob", _qt)
	return _qr


static func clamp_knob_q144(d: Dictionary, k: float) -> float:
	var dd := dens(d)
	if not is_finite(k):
		return float(dd.get("knob_default", 1.0))
	return clampf(k, float(dd.get("knob_min", 0.0)), float(dd.get("knob_max", 3.0)))


## True when `hour` lies in the named span (or [from, to]); to < from wraps midnight.
static func in_span(d: Dictionary, span: Variant, hour: float) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = in_span_q144(d, span, hour)
	ValleyLife.QE("wayside_model.in_span", _qt)
	return _qr


static func in_span_q144(d: Dictionary, span: Variant, hour: float) -> bool:
	var sp: Variant = span
	if span is String:
		sp = (d.get("hours", {}) as Dictionary).get(String(span), [0, 24])
	if not (sp is Array) or (sp as Array).size() < 2:
		return true
	var a := float(sp[0])
	var b := float(sp[1])
	if a <= b:
		return hour >= a and hour < b
	return hour >= a or hour < b


static func is_night(d: Dictionary, hour: float) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = is_night_q144(d, hour)
	ValleyLife.QE("wayside_model.is_night", _qt)
	return _qr


static func is_night_q144(d: Dictionary, hour: float) -> bool:
	return in_span(d, "night", hour)


static func _eid(text: String) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _eid_q144(text)
	ValleyLife.QE("wayside_model._eid", _qt)
	return _qr


static func _eid_q144(text: String) -> int:
	return RealmRng.hash_string(text) ^ SALT


# ------------------------------------------------------------------ sites

## `roads`: {id: {pts: PackedVector2Array, cum: PackedFloat32Array, s0, s1, biome}}.
## `anchors`: WorldGrammar.get_vignette_anchors() rows ({id, catalogue_type, pos: Vector3, road_id, s_along_m}).
## `water_fn`: Callable(x, z) -> metres to the nearest water (invalid Callable: no water anywhere).
## `junctions`: Array of Vector2. `town`: Vector2 (the market cross). `others`: the country's other settlements the roads
## run through, Vector3(x, z, radius): a town's square and doors are its own, no scene stands there. Adds open_len to each road.
## `grounds`: the wild places' own ground, Vector3(x, z, radius) with a scene's own reach in it (WaysideLife.ground_of): no scene
## stands there, so that the place keeps its key (the gallows and the camp on one spot, lead 24 Dec).
static func sites_for(d: Dictionary, roads: Dictionary, anchors: Array, water_fn: Callable, junctions: Array, town: Vector2, others: Array = [], grounds: Array = []) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = sites_for_q144(d, roads, anchors, water_fn, junctions, town, others, grounds)
	ValleyLife.QE("wayside_model.sites_for", _qt)
	return _qr


static func sites_for_q144(d: Dictionary, roads: Dictionary, anchors: Array, water_fn: Callable, junctions: Array, town: Vector2, others: Array = [], grounds: Array = []) -> Array:
	var dd := dens(d)
	var vg: Dictionary = d.get("vignettes", {})
	var zones: Dictionary = d.get("zones", {})
	var town_clear := float(dd.get("town_clear_m", 85.0))
	var near_town := float(dd.get("near_town_m", 190.0))
	var ford := float(dd.get("ford_m", 22.0))
	var jm := float(dd.get("junction_m", 25.0))
	var out: Array = []
	var ids: Array = roads.keys()
	ids.sort()
	var first_at: Array[Vector2] = []          # where each would stand if no place were there
	# The vignettes first (on the road nearest them).
	for a_v: Variant in anchors:
		var a: Dictionary = a_v
		var ap: Vector3 = a.get("pos", Vector3.ZERO)
		var p := Vector2(ap.x, ap.z)
		if p.distance_to(town) < town_clear or in_other_town(p, others):
			continue
		var vt := String(a.get("catalogue_type", a.get("type", "")))
		var near := nearest_road(roads, p)
		if String(near["road"]) == "" or float(near["dist"]) > 20.0:
			continue
		first_at.append(p)
		if in_other_town(p, grounds):
			continue
		var kinds: Array = (vg.get(vt, []) as Array).duplicate()
		out.append(_site("v:" + String(a.get("id", vt)), String(near["road"]), float(near["s"]), p, vt, kinds, water_fn, junctions, town, ford, jm, near_town))
	# Open sites along each road where no vignette stands.
	var step := float(dd.get("open_step_m", 40.0))
	var clear := float(dd.get("open_clear_m", 18.0))
	var side_m := float(dd.get("open_side_m", 7.0))
	for rid: String in ids:
		var r: Dictionary = roads[rid]
		var s0 := float(r.get("s0", 0.0))
		var s1 := float(r.get("s1", 0.0))
		var biome := String(r.get("biome", ""))
		var zk: Array = (zones.get(biome, zones.get("default", [])) as Array)
		var open_len := 0.0
		var s := s0
		var k := 0
		var prev_in := true
		while s <= s1:
			var p := road_xz(r, s)
			var outside := p.distance_to(town) >= town_clear and not in_other_town(p, others)
			if outside and not prev_in:
				open_len += minf(2.0, s1 - s)
			prev_in = not outside
			s += 2.0
		r["open_len"] = open_len
		s = s0 + step * 0.5
		while s < s1:
			var p := road_xz(r, s)
			if p.distance_to(town) >= town_clear and not in_other_town(p, others):
				var taken := false
				for sq: Vector2 in first_at:
					if sq.distance_to(p) < clear:
						taken = true
						break
				if not taken:
					var dir := road_dir(r, s)
					var side := 1.0 if (k % 2) == 0 else -1.0
					var sp := p + Vector2(-dir.y, dir.x) * side * side_m
					first_at.append(sp)
					if in_other_town(sp, grounds):       # the road's other side, where that is clear of the place's ground; else nothing here
						sp = p - Vector2(-dir.y, dir.x) * side * side_m
					if not in_other_town(sp, grounds):
						out.append(_site("o:%s:%d" % [rid, int(s)], rid, s, sp, "", zk.duplicate(), water_fn, junctions, town, ford, jm, near_town))
					k += 1                               # the sites after it keep their sides whatever stands here
			s += step
	return out


## Whether `p` lies within one of `others` (Vector3(x, z, radius)).
static func in_other_town(p: Vector2, others: Array) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = in_other_town_q144(p, others)
	ValleyLife.QE("wayside_model.in_other_town", _qt)
	return _qr


static func in_other_town_q144(p: Vector2, others: Array) -> bool:
	for o: Vector3 in others:
		if p.distance_to(Vector2(o.x, o.y)) < o.z:
			return true
	return false


static func _site(id: String, road: String, s: float, p: Vector2, vt: String, kinds: Array, water_fn: Callable, junctions: Array,
		town: Vector2, ford: float, jm: float, near_town: float) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _site_q144(id, road, s, p, vt, kinds, water_fn, junctions, town, ford, jm, near_town)
	ValleyLife.QE("wayside_model._site", _qt)
	return _qr


static func _site_q144(id: String, road: String, s: float, p: Vector2, vt: String, kinds: Array, water_fn: Callable, junctions: Array,
		town: Vector2, ford: float, jm: float, near_town: float) -> Dictionary:
	var wd := INF
	if water_fn.is_valid():
		wd = float(water_fn.call(p.x, p.y))
	var junc := false
	for j: Variant in junctions:
		if p.distance_to(j as Vector2) <= jm:
			junc = true
	return {"id": id, "road": road, "s": s, "pos": p, "vtype": vt, "kinds": kinds, "near_water": wd <= ford,
		"near_town": p.distance_to(town) <= near_town, "junction": junc}


static func nearest_road(roads: Dictionary, p: Vector2) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = nearest_road_q144(roads, p)
	ValleyLife.QE("wayside_model.nearest_road", _qt)
	return _qr


static func nearest_road_q144(roads: Dictionary, p: Vector2) -> Dictionary:
	var best := {"road": "", "dist": INF, "s": 0.0}
	for rid: String in roads.keys():
		var r: Dictionary = roads[rid]
		var pts: PackedVector2Array = r["pts"]
		var cum: PackedFloat32Array = r["cum"]
		for i in range(1, pts.size()):
			var q := Geometry2D.get_closest_point_to_segment(p, pts[i - 1], pts[i])
			var dd := q.distance_to(p)
			if dd < float(best["dist"]) or (is_equal_approx(dd, float(best["dist"])) and rid < String(best["road"])):
				best = {"road": rid, "dist": dd, "s": cum[i - 1] + q.distance_to(pts[i - 1])}
	return best


static func road_xz(r: Dictionary, s: float) -> Vector2:
	var _qt := ValleyLife.QB()
	var _qr: Vector2 = road_xz_q144(r, s)
	ValleyLife.QE("wayside_model.road_xz", _qt)
	return _qr


static func road_xz_q144(r: Dictionary, s: float) -> Vector2:
	var pts: PackedVector2Array = r["pts"]
	var cum: PackedFloat32Array = r["cum"]
	for i in range(1, pts.size()):
		if cum[i] >= s:
			var seg := maxf(cum[i] - cum[i - 1], 0.0001)
			return pts[i - 1].lerp(pts[i], clampf((s - cum[i - 1]) / seg, 0.0, 1.0))
	return pts[pts.size() - 1]


static func road_dir(r: Dictionary, s: float) -> Vector2:
	var _qt := ValleyLife.QB()
	var _qr: Vector2 = road_dir_q144(r, s)
	ValleyLife.QE("wayside_model.road_dir", _qt)
	return _qr


static func road_dir_q144(r: Dictionary, s: float) -> Vector2:
	var a := road_xz(r, s - 1.0)
	var b := road_xz(r, s + 1.0)
	var v := b - a
	return v.normalized() if v.length() > 0.001 else Vector2(0, 1)


# ------------------------------------------------------------------ scenes

static func scenes(d: Dictionary, sites: Array, roads: Dictionary, world: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = scenes_q144(d, sites, roads, world)
	ValleyLife.QE("wayside_model.scenes", _qt)
	return _qr


static func scenes_q144(d: Dictionary, sites: Array, roads: Dictionary, world: Dictionary) -> Dictionary:
	var dd := dens(d)
	var kinds: Dictionary = d.get("kinds", {})
	var seed := int(world.get("seed", 1))
	var day := int(world.get("day", 0))
	var hour := float(world.get("hour", 12.0))
	var season := String(world.get("season", "summer"))
	var war := clampf(float(world.get("war", 0.0)), 0.0, 1.0)
	var fair := bool(world.get("fair", false)) and war <= 0.0
	var knob := clamp_knob(d, float(world.get("knob", 1.0)))
	var night := is_night(d, hour)
	var block := day * 24 + int(floor(hour / maxf(1.0, float(dd.get("block_h", 2)))))
	var min_gap := float(dd.get("min_gap_m", 28.0))
	var chosen: Array = []
	var used: Dictionary = {}
	if knob <= 0.0:
		return {"scenes": [], "fair": fair, "target": {}}
	# Traces of what happened (the Chronicle): always there, each on its own site.
	var tr_doc: Dictionary = (d.get("traces", {}) as Dictionary).get("kinds", {})
	var trace_sites := sites.duplicate()
	for t_v: Variant in world.get("traces", []):
		var t: Dictionary = t_v
		if not tr_doc.has(String(t.get("kind", ""))):
			continue
		var best: Dictionary = {}
		var best_h := 0
		for st: Dictionary in trace_sites:
			if used.has(st["id"]) or String(st["vtype"]) != "":
				continue
			var h := RealmRng.draw_u64(seed, _eid(String(st["id"])), STREAM, _eid(String(t.get("id", ""))) & 0x7fffffff, 9)
			if best.is_empty() or h < best_h:
				best = st
				best_h = h
		if best.is_empty():
			continue
		used[best["id"]] = true
		chosen.append(_trace_scene(d, best, String(t["kind"]), t, 10.0))
	# The unique scenes: a fair, a funeral, a hanging.
	var uq: Dictionary = d.get("uniques", {})
	if fair and in_span(d, (kinds.get("fair", {}) as Dictionary).get("hours", "day"), hour):
		var fs := _unique_site(sites, used, "fair", seed, day, true)
		if not fs.is_empty():
			used[fs["id"]] = true
			chosen.append(_scene(d, fs, "fair", seed, block, season, night, 9.0, {}))
	var deaths: Array = world.get("deaths", [])
	if not deaths.is_empty() and in_span(d, (kinds.get("funeral", {}) as Dictionary).get("hours", "day"), hour):
		var us := _unique_site(sites, used, "funeral", seed, day, false)
		if not us.is_empty():
			used[us["id"]] = true
			var dead: Dictionary = deaths[posmod(day, deaths.size())]
			chosen.append(_scene(d, us, "funeral", seed, block, season, night, 8.0, {"dead": String(dead.get("name", "")), "dead_how": String(dead.get("how", ""))}))
	var condemned: Array = world.get("condemned", [])
	if not condemned.is_empty() and in_span(d, (kinds.get("hanging", {}) as Dictionary).get("hours", "day"), hour):
		var hs := _unique_site(sites, used, "hanging", seed, day, true)
		if not hs.is_empty():
			used[hs["id"]] = true
			var c: Dictionary = condemned[0]
			chosen.append(_scene(d, hs, "hanging", seed, block, season, night, 8.0, {"condemned": String(c.get("name", "")), "crime": String(c.get("crime", ""))}))
	# Every other site: what could happen there now, and how much it wants to.
	var cands: Array = []
	for st: Dictionary in sites:
		if used.has(st["id"]):
			continue
		var pick := _pick_kind(d, st, seed, block, hour, season, night)
		if pick == "":
			continue
		var score := RealmRng.draw_f01(seed, _eid(String(st["id"])), STREAM, block, 1) * _kind_weight(kinds.get(pick, {}), night)
		cands.append({"site": st, "kind": pick, "score": score})
	cands.sort_custom(func(u: Dictionary, v: Dictionary) -> bool:
		return float(u["score"]) > float(v["score"]) or (float(u["score"]) == float(v["score"]) and String(u["site"]["id"]) < String(v["site"]["id"])))
	# The regulator: a target per road.
	var targets: Dictionary = {}
	var mult := (float(dd.get("night_mult", 0.7)) if night else 1.0) * (float(dd.get("fair_mult", 1.6)) if fair else 1.0)
	var mean_gap := float(dd.get("mean_gap_m", 90.0)) / knob
	for rid: String in roads.keys():
		var have := 0
		for sc: Dictionary in chosen:
			if String(sc["road"]) == rid and String(sc["kind"]) != "trace":
				have += 1
		targets[rid] = maxi(0, roundi(float((roads[rid] as Dictionary).get("open_len", 0.0)) / mean_gap * mult) - have)
	for c: Dictionary in cands:
		var st: Dictionary = c["site"]
		var rid := String(st["road"])
		if int(targets.get(rid, 0)) <= 0 or not _clear_of(chosen, st, min_gap):
			continue
		targets[rid] = int(targets[rid]) - 1
		used[st["id"]] = true
		chosen.append(_scene(d, st, String(c["kind"]), seed, block, season, night, float(c["score"]), {}))
	# War: the people leave; where their work leaves a mark it stays as a trace.
	if war > 0.0:
		var keep_share := 1.0 - war * (1.0 - float(dd.get("war_people_mult", 0.35)))
		var out: Array = []
		for sc: Dictionary in chosen:
			var spec: Dictionary = kinds.get(String(sc["kind"]), {})
			if String(sc["kind"]) == "trace" or not bool(spec.get("peace", false)):
				out.append(sc)
				continue
			if RealmRng.draw_f01(seed, _eid(String(sc["site"])), STREAM, block, 3) < keep_share:
				out.append(sc)
				continue
			var wt := String(spec.get("war_trace", ""))
			if wt != "":
				var st2 := _site_by_id(sites, String(sc["site"]))
				out.append(_trace_scene(d, st2, wt, {"id": "war:" + String(sc["site"])}, float(sc["score"])))
		chosen = out
	# No stretch longer than max_gap_m with nothing to see.
	_fill_gaps(d, chosen, cands, sites, roads, used, seed, block, season, night, hour)
	# Cloud WE: what the weather sends in is not at the roadside; those who have a fire or a flock stay by it.
	var gone: Array = (dd.get("goes_in", {}) as Dictionary).get(String(world.get("sky_asks", "")), [])
	if not gone.is_empty():
		chosen = chosen.filter(func(sc: Dictionary) -> bool: return not (String(sc["kind"]) in gone))
	_cap(d, chosen)
	_cap_people(d, chosen)
	chosen.sort_custom(func(u: Dictionary, v: Dictionary) -> bool: return String(u["id"]) < String(v["id"]))
	return {"scenes": chosen, "fair": fair, "target": targets}


static func _kind_weight(spec: Dictionary, night: bool) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _kind_weight_q144(spec, night)
	ValleyLife.QE("wayside_model._kind_weight", _qt)
	return _qr


static func _kind_weight_q144(spec: Dictionary, night: bool) -> float:
	if night and spec.has("night_weight"):
		return float(spec["night_weight"])
	return float(spec.get("weight", 1.0))


## The kind a site carries now ("" when nothing fits the hour, the season or the place).
static func _pick_kind(d: Dictionary, st: Dictionary, seed: int, block: int, hour: float, season: String, night: bool) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _pick_kind_q144(d, st, seed, block, hour, season, night)
	ValleyLife.QE("wayside_model._pick_kind", _qt)
	return _qr


static func _pick_kind_q144(d: Dictionary, st: Dictionary, seed: int, block: int, hour: float, season: String, night: bool) -> String:
	var kinds: Dictionary = d.get("kinds", {})
	var ks: Array = []
	var ws: Array = []
	for k_v: Variant in st["kinds"]:
		var k := String(k_v)
		var spec: Dictionary = kinds.get(k, {})
		if spec.is_empty() or bool(spec.get("unique", false)) or bool(spec.get("fair_only", false)):
			continue
		if not kind_fits(d, spec, st, hour, season):
			continue
		var w := _kind_weight(spec, night)
		if w <= 0.0:
			continue
		ks.append(k)
		ws.append(w)
	if ks.is_empty():
		return ""
	return String(ks[RealmRng.pick_weighted(ws, seed, _eid(String(st["id"])), STREAM, block, 0)])


static func kind_fits(d: Dictionary, spec: Dictionary, st: Dictionary, hour: float, season: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = kind_fits_q144(d, spec, st, hour, season)
	ValleyLife.QE("wayside_model.kind_fits", _qt)
	return _qr


static func kind_fits_q144(d: Dictionary, spec: Dictionary, st: Dictionary, hour: float, season: String) -> bool:
	if not in_span(d, spec.get("hours", "all"), hour):
		return false
	var ss: Array = spec.get("seasons", [])
	if not ss.is_empty() and not (season in ss):
		return false
	if bool(spec.get("near_water", false)) and not bool(st.get("near_water", false)):
		return false
	if bool(spec.get("near_town", false)) and not bool(st.get("near_town", false)):
		return false
	return true


static func _unique_site(sites: Array, used: Dictionary, kind: String, seed: int, day: int, junction_first: bool) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _unique_site_q144(sites, used, kind, seed, day, junction_first)
	ValleyLife.QE("wayside_model._unique_site", _qt)
	return _qr


static func _unique_site_q144(sites: Array, used: Dictionary, kind: String, seed: int, day: int, junction_first: bool) -> Dictionary:
	var best: Dictionary = {}
	var best_k := INF
	for st: Dictionary in sites:
		if used.has(st["id"]):
			continue
		var k := 3.0
		if kind in (st["kinds"] as Array):
			k = 0.0
		elif junction_first and bool(st["junction"]):
			k = 1.0
		elif bool(st["near_town"]) and String(st["vtype"]) == "":
			k = 2.0
		k += RealmRng.draw_f01(seed, _eid(String(st["id"])), STREAM, day, 7) * 0.5
		if k < best_k:
			best_k = k
			best = st
	return best


static func _site_by_id(sites: Array, id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _site_by_id_q144(sites, id)
	ValleyLife.QE("wayside_model._site_by_id", _qt)
	return _qr


static func _site_by_id_q144(sites: Array, id: String) -> Dictionary:
	for st: Dictionary in sites:
		if String(st["id"]) == id:
			return st
	return {}


static func _clear_of(chosen: Array, st: Dictionary, gap: float) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _clear_of_q144(chosen, st, gap)
	ValleyLife.QE("wayside_model._clear_of", _qt)
	return _qr


static func _clear_of_q144(chosen: Array, st: Dictionary, gap: float) -> bool:
	for sc: Dictionary in chosen:
		if (sc["pos"] as Vector2).distance_to(st["pos"] as Vector2) < gap:
			return false
	return true


static func _scene(d: Dictionary, st: Dictionary, kind: String, seed: int, block: int, season: String, night: bool, score: float, vars: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _scene_q144(d, st, kind, seed, block, season, night, score, vars)
	ValleyLife.QE("wayside_model._scene", _qt)
	return _qr


static func _scene_q144(d: Dictionary, st: Dictionary, kind: String, seed: int, block: int, season: String, night: bool, score: float, vars: Dictionary) -> Dictionary:
	var spec: Dictionary = (d.get("kinds", {}) as Dictionary).get(kind, {})
	var pr: Array = spec.get("people", [1, 1])
	var eid := _eid(String(st["id"]) + ":" + kind)
	var n := RealmRng.draw_int_range(seed, eid, STREAM, block, 2, int(pr[0]), int(pr[1]))
	var poses: Array = spec.get("poses", ["idle_look"])
	if night and spec.has("night_poses"):
		poses = spec["night_poses"]
	var sp: Dictionary = spec.get("season_poses", {})
	if sp.has(season):
		poses = sp[season]
	var cast: Array = []
	for i in n:
		var ang := TAU * float(i) / float(maxi(1, n)) + RealmRng.draw_float_range(seed, eid, STREAM, block, 10 + i, -0.4, 0.4)
		var r := 1.4 + 0.5 * float(i % 2) + (1.5 if n >= 6 else 0.0)
		var off := Vector2(cos(ang), sin(ang)) * r
		cast.append({"role": String(spec.get("role", "villager")), "pose": String(poses[i % poses.size()]), "off": off,
			"yaw": atan2(-off.x, -off.y), "child": bool(spec.get("child", false)) or (kind == "fair" and i % 4 == 2)})
	var v := vars.duplicate()
	v["count"] = n
	return {"id": "wayside:%s:%s" % [String(st["id"]), kind], "site": String(st["id"]), "kind": kind, "trace_kind": "",
		"road": String(st["road"]), "s": float(st["s"]), "pos": st["pos"], "people": n, "cast": cast,
		"fire": night and bool(spec.get("fire_at_night", false)), "unique": bool(spec.get("unique", false)), "vars": v, "score": score,
		"vtype": String(st["vtype"])}


static func _trace_scene(_d: Dictionary, st: Dictionary, tkind: String, t: Dictionary, score: float) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _trace_scene_q144(_d, st, tkind, t, score)
	ValleyLife.QE("wayside_model._trace_scene", _qt)
	return _qr


static func _trace_scene_q144(_d: Dictionary, st: Dictionary, tkind: String, t: Dictionary, score: float) -> Dictionary:
	return {"id": "wayside:%s:trace" % String(st["id"]), "site": String(st["id"]), "kind": "trace", "trace_kind": tkind,
		"road": String(st["road"]), "s": float(st["s"]), "pos": st["pos"], "people": 0, "cast": [], "fire": false, "unique": false,
		"vars": {"year": int(t.get("year", 0)), "what": String(t.get("what", "")), "count": 0}, "score": score, "vtype": String(st["vtype"])}


static func _fill_gaps(d: Dictionary, chosen: Array, cands: Array, sites: Array, roads: Dictionary, used: Dictionary, seed: int,
		block: int, season: String, night: bool, hour: float) -> void:
	var _qt := ValleyLife.QB()
	_fill_gaps_q144(d, chosen, cands, sites, roads, used, seed, block, season, night, hour)
	ValleyLife.QE("wayside_model._fill_gaps", _qt)


static func _fill_gaps_q144(d: Dictionary, chosen: Array, cands: Array, sites: Array, roads: Dictionary, used: Dictionary, seed: int,
		block: int, season: String, night: bool, hour: float) -> void:
	var dd := dens(d)
	var max_gap := float(dd.get("max_gap_m", 160.0))
	var min_gap := float(dd.get("min_gap_m", 28.0))
	var kinds: Dictionary = d.get("kinds", {})
	var filler := ""
	for k: String in kinds.keys():
		if bool((kinds[k] as Dictionary).get("filler", false)):
			filler = k
	for rid: String in roads.keys():
		for _guard in 24:
			var gap := _worst_gap(chosen, sites, rid)
			if float(gap["len"]) <= max_gap:
				break
			var mid := (float(gap["a"]) + float(gap["b"])) * 0.5
			var best: Dictionary = {}
			var best_d := INF
			for st: Dictionary in sites:
				if String(st["road"]) != rid or used.has(st["id"]):
					continue
				var s := float(st["s"])
				if s <= float(gap["a"]) or s >= float(gap["b"]) or not _clear_of(chosen, st, min_gap):
					continue
				if absf(s - mid) < best_d:
					best_d = absf(s - mid)
					best = st
			if best.is_empty():
				break
			used[best["id"]] = true
			var kind := ""
			for c: Dictionary in cands:
				if String((c["site"] as Dictionary)["id"]) == String(best["id"]):
					kind = String(c["kind"])
			if kind == "" and filler != "" and kind_fits(d, kinds[filler], best, hour, season):
				kind = filler
			if kind == "":
				continue
			chosen.append(_scene(d, best, kind, seed, block, season, night, 0.01, {}))


## The longest stretch of road `rid` (between its first and last site) with no scene: {a, b, len}.
static func _worst_gap(chosen: Array, sites: Array, rid: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _worst_gap_q144(chosen, sites, rid)
	ValleyLife.QE("wayside_model._worst_gap", _qt)
	return _qr


static func _worst_gap_q144(chosen: Array, sites: Array, rid: String) -> Dictionary:
	var lo := INF
	var hi := -INF
	for st: Dictionary in sites:
		if String(st["road"]) == rid:
			lo = minf(lo, float(st["s"]))
			hi = maxf(hi, float(st["s"]))
	if lo == INF:
		return {"a": 0.0, "b": 0.0, "len": 0.0}
	var ss: Array = [lo - 20.0, hi + 20.0]
	for sc: Dictionary in chosen:
		if String(sc["road"]) == rid:
			ss.append(float(sc["s"]))
	ss.sort()
	var best := {"a": 0.0, "b": 0.0, "len": 0.0}
	for i in range(1, ss.size()):
		var g := float(ss[i]) - float(ss[i - 1])
		if g > float(best["len"]):
			best = {"a": float(ss[i - 1]), "b": float(ss[i]), "len": g}
	return best


## No more than cap_per_100m scenes in any 100 m of one road: the lowest scores go (never a unique scene or a trace).
static func _cap(d: Dictionary, chosen: Array) -> void:
	var _qt := ValleyLife.QB()
	_cap_q144(d, chosen)
	ValleyLife.QE("wayside_model._cap", _qt)


static func _cap_q144(d: Dictionary, chosen: Array) -> void:
	var cap := int(dens(d).get("cap_per_100m", 3))
	for _guard in 64:
		var worst: Dictionary = {}
		for sc: Dictionary in chosen:
			var n := 0
			for o: Dictionary in chosen:
				if String(o["road"]) == String(sc["road"]) and absf(float(o["s"]) - float(sc["s"])) < 50.0:
					n += 1
			if n > cap and not bool(sc["unique"]) and String(sc["kind"]) != "trace":
				if worst.is_empty() or float(sc["score"]) < float(worst["score"]):
					worst = sc
		if worst.is_empty():
			return
		chosen.erase(worst)


static func _cap_people(d: Dictionary, chosen: Array) -> void:
	var _qt := ValleyLife.QB()
	_cap_people_q144(d, chosen)
	ValleyLife.QE("wayside_model._cap_people", _qt)


static func _cap_people_q144(d: Dictionary, chosen: Array) -> void:
	var cap := int(dens(d).get("people_cap", 40))
	var total := 0
	for sc: Dictionary in chosen:
		total += int(sc["people"])
	if total <= cap:
		return
	chosen.sort_custom(func(u: Dictionary, v: Dictionary) -> bool: return float(u["score"]) > float(v["score"]))
	var run := 0
	for sc: Dictionary in chosen:
		var left := maxi(0, cap - run)
		if int(sc["people"]) > left:
			sc["cast"] = (sc["cast"] as Array).slice(0, left)
			sc["people"] = left
			(sc["vars"] as Dictionary)["count"] = left
		run += int(sc["people"])


# ------------------------------------------------------------------ the measure

static func density(res: Dictionary, roads: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = density_q144(res, roads)
	ValleyLife.QE("wayside_model.density", _qt)
	return _qr


static func density_q144(res: Dictionary, roads: Dictionary) -> Dictionary:
	var per: Dictionary = {}
	var total_len := 0.0
	var n := 0
	var people := 0
	var max_gap := 0.0
	var traces := 0
	for rid: String in roads.keys():
		var len := float((roads[rid] as Dictionary).get("open_len", 0.0))
		var ss: Array = []
		for sc: Dictionary in res.get("scenes", []):
			if String(sc["road"]) == rid:
				ss.append(float(sc["s"]))
		ss.sort()
		var mg := 0.0
		for i in range(1, ss.size()):
			mg = maxf(mg, float(ss[i]) - float(ss[i - 1]))
		per[rid] = {"len": len, "count": ss.size(), "max_gap": mg}
		total_len += len
		n += ss.size()
		max_gap = maxf(max_gap, mg)
	for sc: Dictionary in res.get("scenes", []):
		people += int(sc["people"])
		if String(sc["kind"]) == "trace":
			traces += 1
	return {"scenes": n, "people": people, "traces": traces, "per_road": per, "open_len": total_len,
		"mean_gap_m": total_len / float(n) if n > 0 else INF, "max_gap_m": max_gap}


# ------------------------------------------------------------------ the Chronicle's facts (pure)

## Traces from positioned history: `events` are get_poi_events() rows ({event_id, year, kind/kind_token/event_kind, x, z,
## place}), `sites` get_sites() rows ({id, kind, poi, x, z, year, story/history}); `home` {x, z, id} in voxels.
## Newest first, at most traces.max, only kinds the doc words, within reach_km and the last `years`.
static func traces_from(d: Dictionary, events: Array, sites: Array, home: Dictionary, now_year: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = traces_from_q144(d, events, sites, home, now_year)
	ValleyLife.QE("wayside_model.traces_from", _qt)
	return _qr


static func traces_from_q144(d: Dictionary, events: Array, sites: Array, home: Dictionary, now_year: int) -> Array:
	var td: Dictionary = d.get("traces", {})
	var tk: Dictionary = td.get("kinds", {})
	var reach_v := float(td.get("reach_km", 60.0)) * 1000.0 * 16.0
	var years := int(td.get("years", 40))
	var hx := float(home.get("x", 0))
	var hz := float(home.get("z", 0))
	var hid := int(home.get("id", -1))
	var out: Array = []
	for e_v: Variant in events:
		if not (e_v is Dictionary):
			continue
		var e: Dictionary = e_v
		var kind := _event_kind(e)
		if not tk.has(kind):
			continue
		if int(e.get("place", -2)) != hid and Vector2(float(e.get("x", 0)) - hx, float(e.get("z", 0)) - hz).length() > reach_v:
			continue
		var yr := int(e.get("year", 0))
		if now_year > 0 and now_year - yr > years:
			continue
		out.append({"id": "ev:%d" % int(e.get("event_id", e.get("id", 0))), "kind": kind, "year": yr,
			"what": String(e.get("text", e.get("what", ""))), "order": yr})
	for s_v: Variant in sites:
		if not (s_v is Dictionary):
			continue
		var s: Dictionary = s_v
		var sk := String(s.get("kind", ""))
		var kind := {"battlefield": "battle", "mass_grave": "battle", "plague_pit": "plague"}.get(sk, "") as String
		if kind == "" or (int(s.get("near", -2)) != hid and Vector2(float(s.get("x", 0)) - hx, float(s.get("z", 0)) - hz).length() > reach_v):
			continue
		out.append({"id": "site:%d" % int(s.get("id", 0)), "kind": kind, "year": int(s.get("year", 0)),
			"what": String(s.get("story", "")), "order": int(s.get("year", 0))})
	out.sort_custom(func(u: Dictionary, v: Dictionary) -> bool: return int(u["order"]) > int(v["order"]) or (int(u["order"]) == int(v["order"]) and String(u["id"]) < String(v["id"])))
	var what_default := String(td.get("what_default", ""))
	for t: Dictionary in out:
		if String(t["what"]).strip_edges() == "":
			t["what"] = what_default
		t["what"] = _short(String(t["what"]))
	return out.slice(0, int(td.get("max", 4)))


static func _event_kind(e: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _event_kind_q144(e)
	ValleyLife.QE("wayside_model._event_kind", _qt)
	return _qr


static func _event_kind_q144(e: Dictionary) -> String:
	for k: String in ["kind_token", "event_kind", "kind"]:
		var v: Variant = e.get(k, null)
		if v is String or v is StringName:
			var t := String(v).to_snake_case().to_lower()
			if t != "":
				return t
	return ""


static func _short(t: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _short_q144(t)
	ValleyLife.QE("wayside_model._short", _qt)
	return _qr


static func _short_q144(t: String) -> String:
	var s := t.strip_edges()
	var cut := s.find(". ")
	if cut > 0:
		s = s.substr(0, cut)
	if s.length() > 140:
		s = s.substr(0, 137) + "..."
	return s.trim_suffix(".")


## Fills {name} words from `v`; {count_word} / {count_word_cap} from v.count.
static func fill(d: Dictionary, t: String, v: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = fill_q144(d, t, v)
	ValleyLife.QE("wayside_model.fill", _qt)
	return _qr


static func fill_q144(d: Dictionary, t: String, v: Dictionary) -> String:
	var out := t
	var cw: Array = (d.get("words", {}) as Dictionary).get("count_words", [])
	var n := int(v.get("count", 0))
	var word := String(cw[n]) if n >= 0 and n < cw.size() else str(n)
	if n <= 0:                                             # they are named before the last of them has sat down: "No one travellers sit" (QA)
		word = "some"
	out = out.replace("{count_word_cap}", word.substr(0, 1).to_upper() + word.substr(1)).replace("{count_word}", word)
	for k: Variant in v.keys():
		out = out.replace("{" + String(k) + "}", str(v[k]))
	return out
