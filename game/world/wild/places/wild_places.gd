class_name WildPlaces
extends RefCounted
## Cloud Y part 3: places outside towns worth finding (data/surfacing/wild_places.json; docs/cloud/y/PLACES.md).
## Pure: the planner puts a bounded set of the 88 point-of-interest types on the walked valley's countryside, and
## the card logic turns a place, the hour, the Chronicle's history and what players did there into a card and the
## outcome of a choice. No nodes, no session: ValleyPlaces (valley_places.gd) reads the world and applies outcomes.
##
## Placement (plan): anchors first (the valley's own landmarks: the wayside shrine, the standing stones, the falls,
## the crag), then the nests and grounds are reserved (WildNests), then biome-native places drawn from the valley
## districts' biome POI lists (each kind once), then up to max_chronicle_places from the Chronicle's own sites near
## the valley (a battlefield where a battle was recorded, a lair, a shrine), set on the bearing the Chronicle gives.
## Natives come before the Chronicle's so a new battle never moves an old place. Every place stands on valid ground:
## outside the town (town_clear_m), off the water, off the roads (or beside one, for a roadside kind), clear of
## buildings, combat grounds and the keep_clear list, on a gentle slope, and spaced by its POI's min_spacing_km
## scaled to the valley (km_to_valley_m, never under min_spacing_m). MAX_PLACES (max_places) bounds the count.
##
## State (what the world and the players did) is a small dictionary per place, kept by WildPlacesStore:
##   tended_until  a shrine tended by an offering (else the town's prosperity decides tended or neglected)
##   laid_until    the dead laid to rest
##   looted_until  searched or robbed: nothing to find until then
##   cleared_until a camp raided, or looters driven off (they return after rules.looters_return_days)
## Per slot (MULTIPLAYER_READY): what was used today, boons and their last day, what was discovered.

const DATA_REL := "surfacing/wild_places.json"
const POIS_REL := "biomes/_pois.json"
const KIND_NEST := "nest"
## Placement draws: one stream, keyed by the world seed and the POI kind's hash, so a seed always lays the same land.
const STREAM_PLACE := RealmRng.STREAM_WG_POI

static var _cache: Dictionary = {}

var data: Dictionary = {}
var places: Dictionary = {}      # poi id -> entry
var templates: Dictionary = {}
var valley: Dictionary = {}
var rules: Dictionary = {}


static func load_json(rel: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = load_json_q151(rel)
	ValleyLife.QE("wild_places.load_json", _qt)
	return _qr


static func load_json_q151(rel: String) -> Dictionary:
	var key := rel + ("|country" if DataRoot.country_on() else "")      # the list of lands is another one with the country on
	if _cache.has(key):
		return _cache[key]
	var d: Variant = DataRoot.load_json(rel)
	var out: Dictionary = d if d is Dictionary else {}
	_cache[key] = out
	return out


func _init(p_data: Dictionary = {}) -> void:
	data = p_data if not p_data.is_empty() else load_json(DATA_REL)
	places = data.get("places", {})
	templates = data.get("templates", {})
	valley = data.get("valley", {})
	rules = data.get("rules", {})


## The places data with the acts of data/surfacing/nature_acts.json joined in (its places, templates, items, boons and
## words beside the 88's; a key of its own never replaces one of theirs). A copy: the cached file is not touched.
static func with_acts(base: Dictionary, acts: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = with_acts_q151(base, acts)
	ValleyLife.QE("wild_places.with_acts", _qt)
	return _qr


static func with_acts_q151(base: Dictionary, acts: Dictionary) -> Dictionary:
	var out := base.duplicate()
	for k: String in ["places", "templates", "items", "boons", "words"]:
		var m: Dictionary = (base.get(k, {}) as Dictionary).duplicate()
		var add: Dictionary = acts.get(k, {})
		for ak: Variant in add.keys():
			if not m.has(ak):
				m[ak] = add[ak]
		out[k] = m
	for k: String in ["by_biome"]:
		if acts.has(k):
			out[k] = acts[k]
	out["acts"] = acts
	return out


## The scenic places by biome (data/surfacing/scenic.json, docs/cloud/y/SCENIC.md), joined as the nature acts are.
const SCENIC_REL := "surfacing/scenic.json"
const SCENIC := "sc:"             # a scenic place's kind: sc:<id>; each stands once in a country


## The whole of the wild places' data: the registry's kinds, the scenic places, the nature lane's set pieces.
static func whole(acts: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = whole_q151(acts)
	ValleyLife.QE("wild_places.whole", _qt)
	return _qr


static func whole_q151(acts: Dictionary) -> Dictionary:
	return with_acts(with_acts(with_acts(load_json(DATA_REL), load_json(SCENIC_REL)), load_json(WarPlaces.ACTS_REL)), acts)


## The registry's POI ids (data/biomes/_pois.json), in registry order.
static func registry_ids() -> Array[String]:
	var _qt := ValleyLife.QB()
	var _qr: Array[String] = registry_ids_q151()
	ValleyLife.QE("wild_places.registry_ids", _qt)
	return _qr


static func registry_ids_q151() -> Array[String]:
	var out: Array[String] = []
	for p_v: Variant in load_json(POIS_REL).get("pois", []):
		if p_v is Dictionary:
			out.append(String((p_v as Dictionary).get("id", "")))
	return out


static func registry_row(poi: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = registry_row_q151(poi)
	ValleyLife.QE("wild_places.registry_row", _qt)
	return _qr


static func registry_row_q151(poi: String) -> Dictionary:
	for p_v: Variant in load_json(POIS_REL).get("pois", []):
		if p_v is Dictionary and String((p_v as Dictionary).get("id", "")) == poi:
			return p_v
	return {}


## Every registry POI resolves: an entry, a known template, a prompt, a line of its own (no two alike), a title.
## Returns the problems ([] = all 88 resolved). The data test plants a missing id and expects it named here.
static func check(p_data: Dictionary, ids: Array[String]) -> Array[String]:
	var _qt := ValleyLife.QB()
	var _qr: Array[String] = check_q151(p_data, ids)
	ValleyLife.QE("wild_places.check", _qt)
	return _qr


static func check_q151(p_data: Dictionary, ids: Array[String]) -> Array[String]:
	var errs: Array[String] = []
	var pl: Dictionary = p_data.get("places", {})
	var tp: Dictionary = p_data.get("templates", {})
	var lines := {}
	for id: String in ids:
		if not pl.has(id):
			errs.append("%s: no entry in wild_places.json" % id)
			continue
		var e: Dictionary = pl[id]
		var t := String(e.get("template", ""))
		if not tp.has(t):
			errs.append("%s: unknown template '%s'" % [id, t])
		for k: String in ["prompt", "line", "title"]:
			if String(e.get(k, "")).strip_edges() == "":
				errs.append("%s: empty %s" % [id, k])
		var ln := String(e.get("line", ""))
		if lines.has(ln):
			errs.append("%s: same line as %s" % [id, String(lines[ln])])
		lines[ln] = id
		var fit := String((e.get("valley", {}) as Dictionary).get("fit", ""))
		if fit != "" and not (fit in ["roadside", "meadow", "woodland", "high", "riverside", "rocky"]):
			errs.append("%s: unknown valley fit '%s'" % [id, fit])
	for id_v: Variant in pl.keys():
		if not (String(id_v) in ids):
			errs.append("%s: not a registry POI" % String(id_v))
	for t_v: Variant in tp.keys():
		var ch_ids := {}
		for c_v: Variant in (tp[t_v] as Dictionary).get("choices", []):
			var cid := String((c_v as Dictionary).get("id", ""))
			if cid == "" or ch_ids.has(cid):
				errs.append("template %s: empty or repeated choice id '%s'" % [String(t_v), cid])
			ch_ids[cid] = true
	return errs


## QA audit 1 #10: every place has, at every hour, at least one act that costs nothing and changes something
## (heals, pays, gives, blesses, marks the map, points you to another place, or changes the place). Lore alone is
## not one. Returns "poi@hour" for each place and hour with none; [] is good.
const CONSEQUENCE_KEYS: Array[String] = ["heal", "pay_cp", "item", "boon", "mark", "reveal", "tend_days", "lay_days", "loot_days", "clear_days", "drink", "trace"]
const CHECK_HOURS: Array[float] = [2.0, 6.5, 12.0, 19.0]


func consequence_gaps(ids: Array[String]) -> Array[String]:
	var _qt := ValleyLife.QB()
	var _qr: Array[String] = consequence_gaps_q151(ids)
	ValleyLife.QE("wild_places.consequence_gaps", _qt)
	return _qr


func consequence_gaps_q151(ids: Array[String]) -> Array[String]:
	var gaps: Array[String] = []
	for poi: String in ids:
		var e: Dictionary = places.get(poi, {})
		if e.is_empty() or String(e.get("template", "")) == KIND_NEST:
			continue
		for h: float in CHECK_HOURS:
			var states := states_of(poi, {}, 10, h, {"prosperity": 0.5, "occupied": true})
			var ok := false
			for c: Dictionary in choices_of(poi, states):
				var eff: Dictionary = c.get("effect", {})
				if eff.is_empty() or _as_int(eff.get("cost_cp", 0)) > 0:
					continue
				if String(eff.get("hours", "")) != "" and not in_hours(String(eff["hours"]), h):
					continue
				if String(eff.get("needs_state", "")) != "" and not (String(eff["needs_state"]) in states):
					continue
				if String(eff.get("needs_not_state", "")) != "" and (String(eff["needs_not_state"]) in states):
					continue
				for k: String in CONSEQUENCE_KEYS:
					var v: Variant = eff.get(k, null)
					if v != null and not (v is String and String(v) == "") and not (v is bool and not v) and not ((v is int or v is float) and is_zero_approx(float(v))):
						ok = true
			if not ok:
				gaps.append("%s@%d" % [poi, int(h)])
	return gaps


# ------------------------------------------------------------------ the ground the planner reads

## What the planner needs to know of the ground. The valley's own is ValleyTerrain; tests may give their own.
class Terrain extends RefCounted:
	func ground_key() -> Array:                         # what the shape of the ground hangs on; [] = not to be kept
		return []
	func height(_x: float, _z: float) -> float:
		return 0.0
	func grounds(xs: PackedFloat64Array, zs: PackedFloat64Array) -> PackedFloat64Array:      # height at many points
		var out := PackedFloat64Array()
		out.resize(xs.size())
		for i in xs.size():
			out[i] = height(xs[i], zs[i])
		return out
	func road_edge(_x: float, _z: float) -> float:      # metres from the nearest road's edge (negative on it)
		return 999.0
	func river_edge(_x: float, _z: float) -> float:     # metres from the river's edge (negative in it)
		return 999.0
	func building_clear(_x: float, _z: float) -> bool:
		return true
	func taken(_mid: Vector2, _half: Vector2, _yaw: float) -> bool:      # does a box of ground lie on what something else holds?
		return false
	func forest(_x: float, _z: float) -> float:
		return 0.0
	func rock(_x: float, _z: float) -> float:
		return 0.0
	func district(_x: float, _z: float) -> String:
		return ""
	func landmark(_name: String) -> Vector3:
		return Vector3.INF
	func combat_rings() -> Array:                       # [{center: Vector3, radius: float}]
		return []


## The walked valley's ground (ValleyLandscapeBuilder: heights, road and river buckets, landmarks, districts).
class ValleyTerrain extends Terrain:
	var ls: Object
	func _init(p_landscape: Object) -> void:
		ls = p_landscape
	func ground_key() -> Array:
		return [ls.get_instance_id(), combat_rings(), (ls.get(&"landmarks") as Dictionary).duplicate(), hash([ls.get(&"clearance_rects"), ls.get(&"clearance_circles")])]
	func height(x: float, z: float) -> float:
		return float(ls.call(&"ground_y_at", x, z))
	func road_edge(x: float, z: float) -> float:
		return (ls.call(&"_query_road_info", x, z) as Vector2).x
	func river_edge(x: float, z: float) -> float:
		return (ls.call(&"_query_river_info", x, z) as Vector2).x
	func building_clear(x: float, z: float) -> bool:
		return bool(ls.call(&"_is_building_clear", x, z))
	func forest(x: float, z: float) -> float:
		return float((ls.call(&"sample_biome", x, z) as Dictionary).get("forest_weight", 0.0))
	func rock(x: float, z: float) -> float:
		return float((ls.call(&"sample_biome", x, z) as Dictionary).get("rock_weight", 0.0))
	func district(x: float, z: float) -> String:
		return String(ls.call(&"get_district_at", Vector3(x, 0.0, z)))
	func landmark(name: String) -> Vector3:
		var lm: Dictionary = ls.get(&"landmarks")
		return lm[name] if lm.has(name) else Vector3.INF
	func combat_rings() -> Array:
		var out: Array = []
		var ca: Dictionary = ls.get(&"combat_anchors")
		for k: Variant in ca.keys():
			var a: Dictionary = ca[k]
			out.append({"center": a["center"] as Vector3, "radius": float(a.get("radius", 8.0))})
		return out


# ------------------------------------------------------------------ the planner

class _Cell:
	var x := 0.0
	var z := 0.0
	var h := 0.0
	var road := 999.0
	var river := 999.0
	var forest := 0.0
	var rock := 0.0
	var district := ""


## Kept while the ground is the same: the valley is planned anew every day, and its 1500 squares were measured again each time.
var _cells_kept: Array = []
var _cells_key: Array = []

func _cells(t: Terrain) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _cells_q151(t)
	ValleyLife.QE("wild_places._cells", _qt)
	return _qr


func _cells_q151(t: Terrain) -> Array:
	var key := t.ground_key()
	if key.is_empty():
		return _cells_new(t)
	if key != _cells_key:
		_cells_kept = _cells_new(t)
		_cells_key = key
	return _cells_kept


func _cells_new(t: Terrain) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _cells_new_q151(t)
	ValleyLife.QE("wild_places._cells_new", _qt)
	return _qr


func _cells_new_q151(t: Terrain) -> Array:
	var out: Array = []
	var b := float(valley.get("bounds_m", 228.0))
	var g := float(valley.get("grid_m", 12.0))
	var town := float(valley.get("town_clear_m", 72.0))
	var slope_max := float(valley.get("max_slope", 0.55))
	var river_clear := float(valley.get("river_clear_m", 3.0))
	var rings: Array = t.combat_rings()
	var pad := 6.0
	var keep: Array = []
	for k_v: Variant in valley.get("keep_clear", []):
		var k: Dictionary = k_v
		if k.has("xz"):
			keep.append([Vector2(float(k["xz"][0]), float(k["xz"][1])), float(k.get("radius_m", 10.0))])
		elif String(k.get("from", "")) == "combat_anchors":
			pad = float(k.get("pad_m", 6.0))
	var n := int(floor(b / g))
	for iz in range(-n, n + 1):
		for ix in range(-n, n + 1):
			var x := float(ix) * g
			var z := float(iz) * g
			if Vector2(x, z).length() < town:
				continue
			var river := t.river_edge(x, z)
			if river < river_clear or not t.building_clear(x, z):
				continue
			var h := t.height(x, z)
			var dh := maxf(absf(t.height(x + 2.0, z) - h), absf(t.height(x, z + 2.0) - h)) / 2.0
			if dh > slope_max:
				continue
			var blocked := false
			for r_v: Variant in rings:
				var c: Vector3 = (r_v as Dictionary)["center"]
				if Vector2(x - c.x, z - c.z).length() < float((r_v as Dictionary)["radius"]) + pad:
					blocked = true
					break
			for kp: Array in keep:
				if Vector2(x, z).distance_to(kp[0] as Vector2) < float(kp[1]):
					blocked = true
					break
			if blocked:
				continue
			var c := _Cell.new()
			c.x = x
			c.z = z
			c.h = h
			c.road = t.road_edge(x, z)
			c.river = river
			c.forest = t.forest(x, z)
			c.rock = t.rock(x, z)
			c.district = t.district(x, z)
			out.append(c)
	return out


## Does a cell suit a valley fit? `high_h` is the height the top (1 - high_ground_quantile) of the land stands above.
func _fits(c: _Cell, fit: String, high_h: float) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _fits_q151(c, fit, high_h)
	ValleyLife.QE("wild_places._fits", _qt)
	return _qr


func _fits_q151(c: _Cell, fit: String, high_h: float) -> bool:
	var band: Array = valley.get("roadside_m", [3.0, 12.0])
	if fit == "roadside":
		return c.road >= float(band[0]) and c.road <= float(band[1])
	if c.road < float(valley.get("road_clear_m", 6.0)):
		return false
	match fit:
		"high":
			return c.h >= high_h
		"woodland":
			return c.forest >= 0.4
		"riverside":
			return c.river <= 22.0
		"rocky":
			return c.rock >= 0.3 or c.district.begins_with("Northern")
		"meadow":
			return c.forest < 0.3 and c.rock < 0.3
		"any":
			return true
	return false


func spacing_m(poi: String) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = spacing_m_q151(poi)
	ValleyLife.QE("wild_places.spacing_m", _qt)
	return _qr


func spacing_m_q151(poi: String) -> float:
	var km := float(registry_row(poi).get("min_spacing_km", 1.0))
	return maxf(float(valley.get("min_spacing_m", 36.0)), km * float(valley.get("km_to_valley_m", 22.0)))


static func _far_enough(x: float, z: float, taken: Array, need: float) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _far_enough_q151(x, z, taken, need)
	ValleyLife.QE("wild_places._far_enough", _qt)
	return _qr


static func _far_enough_q151(x: float, z: float, taken: Array, need: float) -> bool:
	for tk: Array in taken:
		if Vector2(x, z).distance_to(tk[0] as Vector2) < maxf(need, float(tk[1])):
			return false
	return true


## The valley's POI deck: each fitting kind (a valley fit, not a nest: nests come from WildNests) weighted by how
## often the valley districts' biomes carry it, times its own valley weight. Sorted by id for determinism.
func native_deck(cells: Array) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = native_deck_q151(cells)
	ValleyLife.QE("wild_places.native_deck", _qt)
	return _qr


func native_deck_q151(cells: Array) -> Array:
	var dist_biome: Dictionary = valley.get("districts", {})
	var seen_d := {}
	for c: _Cell in cells:
		seen_d[c.district] = true
	var w := {}
	for d_v: Variant in seen_d.keys():
		var biome := String(dist_biome.get(String(d_v), ""))
		if biome == "":
			continue
		for row_v: Variant in load_json("biomes/%s.json" % biome).get("pois", []):
			var row: Dictionary = row_v
			var poi := String(row.get("poi", ""))
			w[poi] = float(w.get(poi, 0.0)) + float(row.get("weight", 1.0))
	var out: Array = []
	var ids := places.keys()
	ids.sort()
	for id_v: Variant in ids:
		var e: Dictionary = places[id_v]
		var v: Dictionary = e.get("valley", {})
		if v.is_empty() or String(e.get("template", "")) == KIND_NEST:
			continue
		out.append({"poi": String(id_v), "fit": String(v.get("fit", "")), "w": (float(w.get(id_v, 0.0)) + 0.5) * float(v.get("weight", 1.0))})
	return out


## Puts the valley's places. `reserved`: [[Vector2, radius]] already taken (nests and grounds). `rows`: the
## Chronicle's get_sites rows; `valley_sid` and `home_xz` (the settlement's voxel x, z) pick and bear them.
## `own`: what this world's past has left here (ValleyMemory.own_places), set down after the natives.
func plan(world_seed: int, t: Terrain, rows: Array = [], valley_sid: int = 0, home_xz := Vector2.ZERO, reserved: Array = [], own: Array = []) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = plan_q151(world_seed, t, rows, valley_sid, home_xz, reserved, own)
	ValleyLife.QE("wild_places.plan", _qt)
	return _qr


func plan_q151(world_seed: int, t: Terrain, rows: Array = [], valley_sid: int = 0, home_xz := Vector2.ZERO, reserved: Array = [], own: Array = []) -> Array:
	var out: Array = []
	var taken: Array = reserved.duplicate()
	var max_n := int(valley.get("max_places", 14))
	# 1. anchors: the valley's own landmarks
	for a_v: Variant in valley.get("anchors", []):
		var a: Dictionary = a_v
		var at := Vector3.INF
		if a.has("landmark"):
			var lm := t.landmark(String(a["landmark"]))
			if lm.is_finite():
				var off: Array = a.get("offset", [0.0, 0.0])
				at = Vector3(lm.x + float(off[0]), 0.0, lm.z + float(off[1]))
		elif a.has("xz"):
			at = Vector3(float(a["xz"][0]), 0.0, float(a["xz"][1]))
		if not at.is_finite():
			continue
		at.y = t.height(at.x, at.z)
		var poi := String(a["poi"])
		out.append({"id": "wp:" + poi, "poi": poi, "pos": at, "anchor": true, "source": "anchor", "site": {}})
		taken.append([Vector2(at.x, at.z), spacing_m(poi) * 0.5])
	var cells := _cells(t)
	var hs: Array = []
	for c: _Cell in cells:
		hs.append(c.h)
	hs.sort()
	var high_h: float = hs[clampi(int(float(hs.size()) * float(valley.get("high_ground_quantile", 0.7))), 0, hs.size() - 1)] if not hs.is_empty() else 0.0
	# 2. biome-native places, each kind at most once, drawn by weight
	var deck := native_deck(cells)
	var placed := {}
	for o: Dictionary in out:
		placed[String(o["poi"])] = true
	var draw := 0
	var native_cap := max_n - int(valley.get("max_chronicle_places", 4)) - int(valley.get("max_own_places", 2))
	while out.size() < native_cap and not deck.is_empty() and draw < 64:
		var ws: Array = []
		for d: Dictionary in deck:
			ws.append(float(d["w"]))
		var i := RealmRng.pick_weighted_index(ws, world_seed, 0x57504C, STREAM_PLACE, 1, draw)
		draw += 1
		var pick: Dictionary = deck[i]
		deck.remove_at(i)
		var poi := String(pick["poi"])
		if placed.has(poi):
			continue
		var at := _site_for(world_seed, poi, String(pick["fit"]), cells, taken, high_h, Vector2.INF)
		if not at.is_finite():
			continue
		at.y = t.height(at.x, at.z)
		out.append({"id": "wp:" + poi, "poi": poi, "pos": at, "anchor": false, "source": "native", "site": {}})
		taken.append([Vector2(at.x, at.z), spacing_m(poi) * 0.5])
		placed[poi] = true
	for o: Dictionary in own:
		var at := _own_site(world_seed, o, t, cells, taken)
		if at.is_finite():
			at.y = t.height(at.x, at.z)
			out.append({"id": String(o["id"]), "poi": String(o["poi"]), "pos": at, "anchor": false, "source": "memory", "site": {}, "radius": float(o["radius"])})
			taken.append([Vector2(at.x, at.z), float(o["apart_m"])])
	# 3. the Chronicle's sites near the valley, on their bearing from the town
	var mine: Array = []
	for r_v: Variant in rows:
		if r_v is Dictionary and int((r_v as Dictionary).get("near", 0)) == valley_sid and valley_sid != 0:
			mine.append(r_v)
	mine.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var da := float(a.get("near_m", 0.0))
		var db := float(b.get("near_m", 0.0))
		return da < db if da != db else int(a.get("id", 0)) < int(b.get("id", 0)))
	var n_chr := 0
	for r: Dictionary in mine:
		if n_chr >= int(valley.get("max_chronicle_places", 4)) or out.size() >= max_n:
			break
		var poi := chronicle_poi(r)
		if poi == "":
			continue
		var bear := Vector2(float(int(r.get("x", 0))) - home_xz.x, float(int(r.get("z", 0))) - home_xz.y)
		var dir := bear.normalized() if bear.length() > 0.5 else Vector2(0.0, 1.0)
		var want := dir * float(valley.get("bounds_m", 228.0)) * 0.72
		var fit := String((places[poi].get("valley", {}) as Dictionary).get("fit", "any"))
		var at := _site_for(world_seed, poi, fit, cells, taken, high_h, want)
		if not at.is_finite():
			at = _site_for(world_seed, poi, "any", cells, taken, high_h, want)
		if not at.is_finite():
			continue
		at.y = t.height(at.x, at.z)
		out.append({"id": "wp:%s:s%d" % [poi, int(r.get("id", 0))], "poi": poi, "pos": at, "anchor": false, "source": "chronicle", "site": r})
		taken.append([Vector2(at.x, at.z), spacing_m(poi) * 0.5])
		n_chr += 1
	return out


## The registry POI a Chronicle site row stands for: its own POI when this file knows it (and it is not a nest),
## else its role through valley.chronicle_kinds.
func chronicle_poi(r: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = chronicle_poi_q151(r)
	ValleyLife.QE("wild_places.chronicle_poi", _qt)
	return _qr


func chronicle_poi_q151(r: Dictionary) -> String:
	var poi := String(r.get("poi", ""))
	if places.has(poi) and String((places[poi] as Dictionary).get("template", "")) != KIND_NEST:
		return poi
	var by_kind := ""
	for m_v: Variant in valley.get("chronicle_kinds", []):
		if String((m_v as Dictionary).get("role", "")) == String(r.get("kind", "")):
			by_kind = String((m_v as Dictionary).get("poi", ""))
	if places.has(by_kind) and String((places[by_kind] as Dictionary).get("template", "")) != KIND_NEST:
		return by_kind
	return ""


## Ground for one of the past's own places: the most level there is within reach of a road and of the town, apart from the others.
func _own_site(world_seed: int, o: Dictionary, t: Terrain, cells: Array, taken: Array) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _own_site_q151(world_seed, o, t, cells, taken)
	ValleyLife.QE("wild_places._own_site", _qt)
	return _qr


func _own_site_q151(world_seed: int, o: Dictionary, t: Terrain, cells: Array, taken: Array) -> Vector3:
	var rad := float(o["radius"])
	var road: Array = o["road_m"]
	var town: Array = o["town_m"]
	var best := Vector3.INF
	var low := INF
	for c: _Cell in cells:
		var from := Vector2(c.x, c.z).length()
		if c.road < maxf(float(road[0]), rad) or c.road > float(road[1]) or c.river < rad + 3.0 or from < float(town[0]) or from > float(town[1]) \
				or not _far_enough(c.x, c.z, taken, float(o["apart_m"])):
			continue
		var rise := 0.0
		var free := true
		for k in 8:
			var u := Vector2.from_angle(TAU * float(k) / 8.0) * (rad + 3.0)
			rise = maxf(rise, absf(t.height(c.x + u.x, c.z + u.y) - c.h))
			free = free and t.building_clear(c.x + u.x, c.z + u.y) and t.road_edge(c.x + u.x, c.z + u.y) > 0.5
		if not free:
			continue
		var s := rise * 1.6 + c.road * 0.03 + from * 0.008 + c.forest * 1.2 \
			+ 1.4 * RealmRng.draw_f01(world_seed, RealmRng.hash_string("%s:%d:%d" % [String(o["poi"]), roundi(c.x), roundi(c.z)]) & 0x7FFFFFFF, STREAM_PLACE, 4, 0)
		if s < low:
			low = s
			best = Vector3(c.x, 0.0, c.z)
	return best


## The best cell for `poi`: fits, spaced, then nearest `want` (or a seeded draw among the fitting cells).
func _site_for(world_seed: int, poi: String, fit: String, cells: Array, taken: Array, high_h: float, want: Vector2) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _site_for_q151(world_seed, poi, fit, cells, taken, high_h, want)
	ValleyLife.QE("wild_places._site_for", _qt)
	return _qr


func _site_for_q151(world_seed: int, poi: String, fit: String, cells: Array, taken: Array, high_h: float, want: Vector2) -> Vector3:
	var need := spacing_m(poi)
	var ok: Array = []
	for c: _Cell in cells:
		if _fits(c, fit, high_h) and _far_enough(c.x, c.z, taken, need):
			ok.append(c)
	if ok.is_empty():
		return Vector3.INF
	var best: _Cell = null
	if want.is_finite():
		var bd := INF
		for c: _Cell in ok:
			var d := Vector2(c.x, c.z).distance_to(want)
			if d < bd:
				bd = d
				best = c
	else:
		best = ok[RealmRng.draw_int_range(world_seed, RealmRng.hash_string(poi) & 0x7FFFFFFF, STREAM_PLACE, 2, 0, 0, ok.size() - 1)]
	return Vector3(best.x, 0.0, best.z)


## The nearest valid ground to (x, z) within `snap_m` for a fixed spot (a nest, a ground). INF when none.
func snap(t: Terrain, x: float, z: float, snap_m: float) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = snap_q151(t, x, z, snap_m)
	ValleyLife.QE("wild_places.snap", _qt)
	return _qr


func snap_q151(t: Terrain, x: float, z: float, snap_m: float) -> Vector3:
	var best := Vector3.INF
	var bd := INF
	var step := 3.0
	var n := int(ceil(snap_m / step))
	for iz in range(-n, n + 1):
		for ix in range(-n, n + 1):
			var px := x + float(ix) * step
			var pz := z + float(iz) * step
			var d := Vector2(px - x, pz - z).length()
			if d > snap_m or d >= bd:
				continue
			if t.river_edge(px, pz) < float(valley.get("river_clear_m", 3.0)) or t.road_edge(px, pz) < 2.0 or not t.building_clear(px, pz):
				continue
			best = Vector3(px, t.height(px, pz), pz)
			bd = d
	return best


# ------------------------------------------------------------------ hours and states

## `night` is the dark and `day` is the rest of it (OrientationLine.is_dark, the valley's one rule), so no hour is too dark
## for work and too bright for stars at once. Dusk and dawn keep their hours in the data's `rules`.
func in_hours(kind: String, hour: float) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = in_hours_q151(kind, hour)
	ValleyLife.QE("wild_places.in_hours", _qt)
	return _qr


func in_hours_q151(kind: String, hour: float) -> bool:
	if kind == "":
		return true
	if kind == "night" or kind == "day":
		return OrientationLine.is_dark(floori(hour * 60.0 + 0.0001)) == (kind == "night")
	var r: Array = rules.get(kind + "_hours", [0, 24])
	var a := float(r[0])
	var b := float(r[1])
	return (hour >= a and hour < b) if a <= b else (hour >= a or hour < b)


## The place's states now: what the hour, the Chronicle (facts) and the players (st) make of it.
## facts: {"battle_years_ago": int (-1 none), "prosperity": float, "occupied": bool}
func states_of(poi: String, st: Dictionary, today: int, hour: float, facts: Dictionary) -> Array[String]:
	var _qt := ValleyLife.QB()
	var _qr: Array[String] = states_of_q151(poi, st, today, hour, facts)
	ValleyLife.QE("wild_places.states_of", _qt)
	return _qr


func states_of_q151(poi: String, st: Dictionary, today: int, hour: float, facts: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var t := String((places.get(poi, {}) as Dictionary).get("template", ""))
	out.append("night" if in_hours("night", hour) else "day")
	if int(st.get("laid_until", -1)) > today:
		out.append("laid")
	if int(st.get("looted_until", -1)) > today:
		out.append("looted")
	match t:
		"shrine":
			var kept := float(facts.get("prosperity", 1.0)) >= float(rules.get("neglect_below_prosperity", 0.35))
			out.append("tended" if (int(st.get("tended_until", -1)) > today or kept) else "neglected")
		"battle":
			var ya := int(facts.get("battle_years_ago", -1))
			if ya >= 0 and ya <= int(rules.get("fresh_battle_years", 6)) and int(st.get("cleared_until", -1)) <= today \
					and not ("looted" in out) and not ("laid" in out):
				out.append("fresh")
		"camp":
			out.append("cleared" if (int(st.get("cleared_until", -1)) > today or not bool(facts.get("occupied", true))) else "occupied")
	return out


## Who is there, by the first of the place's occupant states that holds (then "default").
func occupant(poi: String, states: Array[String]) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = occupant_q151(poi, states)
	ValleyLife.QE("wild_places.occupant", _qt)
	return _qr


func occupant_q151(poi: String, states: Array[String]) -> String:
	var occ: Dictionary = (places.get(poi, {}) as Dictionary).get("occupants", {})
	for s: String in ["fresh", "looted", "laid", "tended", "neglected", "occupied", "cleared", "night", "day"]:
		if s in states and occ.has(s):
			return String(occ[s])
	return String(occ.get("default", (data.get("words", {}) as Dictionary).get("nobody", "nobody")))


# ------------------------------------------------------------------ words

static func fill(tpl: String, vars: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = fill_q151(tpl, vars)
	ValleyLife.QE("wild_places.fill", _qt)
	return _qr


static func fill_q151(tpl: String, vars: Dictionary) -> String:
	var s := tpl
	for k: Variant in vars.keys():
		s = s.replace("{" + String(k) + "}", str(vars[k]))
	return s


static func cap(s: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = cap_q151(s)
	ValleyLife.QE("wild_places.cap", _qt)
	return _qr


static func cap_q151(s: String) -> String:
	return s.substr(0, 1).to_upper() + s.substr(1) if s != "" else s


func boon_name(id: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = boon_name_q151(id)
	ValleyLife.QE("wild_places.boon_name", _qt)
	return _qr


func boon_name_q151(id: String) -> String:
	return String(((data.get("boons", {}) as Dictionary).get(id, {}) as Dictionary).get("name", id))


func boon_text(id: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = boon_text_q151(id)
	ValleyLife.QE("wild_places.boon_text", _qt)
	return _qr


func boon_text_q151(id: String) -> String:
	return String(((data.get("boons", {}) as Dictionary).get(id, {}) as Dictionary).get("text", ""))


func item_name(id: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = item_name_q151(id)
	ValleyLife.QE("wild_places.item_name", _qt)
	return _qr


func item_name_q151(id: String) -> String:
	return String((data.get("items", {}) as Dictionary).get(id, id.replace("_", " ")))


## The same good once it has been named: "the sack of flour" (a template that says "the" must not put it before the
## good's own article: AUDIT_2 #9, "stow the a sack of flour").
func item_the(id: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = item_the_q151(id)
	ValleyLife.QE("wild_places.item_the", _qt)
	return _qr


func item_the_q151(id: String) -> String:
	return definite(item_name(id))


static func definite(noun: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = definite_q151(noun)
	ValleyLife.QE("wild_places.definite", _qt)
	return _qr


static func definite_q151(noun: String) -> String:
	for art: String in ["a ", "an ", "the "]:
		if noun.begins_with(art):
			return "the " + noun.substr(art.length())
	return noun if noun.split(" ")[0].ends_with("'s") else "the " + noun


## The place's words for filling a template (ritual, boon, item, who, hours...).
func vars_of(poi: String, states: Array[String]) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = vars_of_q151(poi, states)
	ValleyLife.QE("wild_places.vars_of", _qt)
	return _qr


func vars_of_q151(poi: String, states: Array[String]) -> Dictionary:
	var e: Dictionary = places.get(poi, {})
	var w: Dictionary = data.get("words", {})
	var hours := String(e.get("hours", ""))
	var boon := String(e.get("boon", ""))
	var item := String(e.get("item", ""))
	return {
		"title": String(e.get("title", poi)), "Title": cap(String(e.get("title", poi))), "line": String(e.get("line", "")),
		"ritual": String(e.get("ritual", "")), "ritual_cost": int(e.get("ritual_cost", 0)), "cost": 2,
		"blessing": String(e.get("blessing", "")), "boon": boon, "boon_text": boon_text(boon), "item": item, "item_name": item_name(item), "item_the": item_the(item),
		"pay": int(e.get("pay", 5)), "hours": hours, "hours_word": String((data.get("hours_word", {}) as Dictionary).get(hours, hours)),
		"hours_hint": String((w.get("hours_hint", {}) as Dictionary).get(hours, "")), "lore": String(e.get("lore", "story")),
		"who": occupant(poi, states), "tale": String(e.get("tale", "")),
	}


## A lore line: the kind's text filled from facts (the Chronicle's), else its fallback.
func lore_line(kind: String, facts: Dictionary, vars: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = lore_line_q151(kind, facts, vars)
	ValleyLife.QE("wild_places.lore_line", _qt)
	return _qr


func lore_line_q151(kind: String, facts: Dictionary, vars: Dictionary) -> String:
	var l: Dictionary = (data.get("lore", {}) as Dictionary).get(kind, {})
	var f: Dictionary = facts.get(kind, {})
	var all := vars.duplicate()
	all.merge(f, true)
	if not f.is_empty():
		return cap(fill(String(l.get("text", "{line}")), all))
	return cap(fill(String(l.get("fallback", "{line}")), all))


## The template's choice records for a place, with braces in effect values resolved to the place's own.
func choices_of(poi: String, states: Array[String]) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = choices_of_q151(poi, states)
	ValleyLife.QE("wild_places.choices_of", _qt)
	return _qr


func choices_of_q151(poi: String, states: Array[String]) -> Array:
	var e: Dictionary = places.get(poi, {})
	var vars := vars_of(poi, states)
	var out: Array = []
	var rows: Array = ((templates.get(String(e.get("template", "")), {}) as Dictionary).get("choices", []) as Array).duplicate()
	for m_v: Variant in e.get("more", []):                 # acts only this place has, before the last ("go on your way")
		rows.insert(maxi(0, rows.size() - 1), m_v)
	var also: Dictionary = e.get("also", {})               # what a template's act does besides, here: {choice id: effect keys}
	var says: Dictionary = e.get("says", {})               # its own words for what a template's act brings: {choice id: words; choice id + "_day": refused by day}
	for c_v: Variant in rows:
		var c: Dictionary = (c_v as Dictionary).duplicate(true)
		if says.has(String(c.get("id", ""))):
			c["result"] = String(says[String(c["id"])])
		if says.has(String(c.get("id", "")) + "_day"):
			c["refused_hours"] = String(says[String(c["id"]) + "_day"])
		var eff: Dictionary = c.get("effect", {})
		eff.merge(also.get(String(c.get("id", "")), {}) as Dictionary, true)
		for k: Variant in eff.keys():
			var v: Variant = eff[k]
			if v is String and String(v).begins_with("{") and String(v).ends_with("}"):
				eff[k] = vars.get(String(v).trim_prefix("{").trim_suffix("}"), "")
		for k: String in ["cost_cp", "pay_cp", "count", "boon_days", "tend_days", "lay_days", "loot_days", "clear_days"]:
			if eff.has(k):
				eff[k] = _as_int(eff[k])
		var cv := vars.duplicate()
		cv["cost"] = int(eff.get("cost_cp", 0))
		c["text"] = fill(String(c.get("text", "")), cv)
		c["hint"] = fill(String(c.get("hint", "")), cv)
		out.append(c)
	return out


## A number from the data (JSON gives floats) or a filled word ("" = 0).
static func _as_int(v: Variant) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _as_int_q151(v)
	ValleyLife.QE("wild_places._as_int", _qt)
	return _qr


static func _as_int_q151(v: Variant) -> int:
	if v is int or v is float:
		return int(v)
	var t := str(v)
	return int(t) if t.is_valid_int() else (int(float(t)) if t.is_valid_float() else 0)


# ------------------------------------------------------------------ a choice and its outcome

## Why a choice (a row of choices_of) would be refused now: [why, the words], ["", ""] when it holds. Asked by the card's button
## and by the deed, so that no lit button refuses (cloud CT, S12). ctx as `resolve` has it.
func refusal(poi: String, c: Dictionary, ctx: Dictionary, states: Array[String]) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = refusal_q151(poi, c, ctx, states)
	ValleyLife.QE("wild_places.refusal", _qt)
	return _qr


func refusal_q151(poi: String, c: Dictionary, ctx: Dictionary, states: Array[String]) -> Array:
	var eff: Dictionary = c.get("effect", {})
	var w: Dictionary = data.get("words", {})
	var vars := vars_of(poi, states)
	if String(eff.get("hours", "")) != "" and not in_hours(String(eff["hours"]), float(ctx.get("hour", 12.0))):
		return ["hours", fill(String(c.get("refused_hours", w.get("once_today", ""))), vars)]
	var gone := fill(String(c.get("refused_state", "")), vars)
	if String(eff.get("needs_state", "")) != "" and not (String(eff["needs_state"]) in states):
		return ["state", gone]
	if String(eff.get("needs_not_state", "")) != "" and String(eff["needs_not_state"]) in states:
		return ["state", gone]
	if eff.has("item") and eff.has("loot_days") and "looted" in states:
		return ["state", gone]
	var used: Dictionary = (ctx.get("slot_st", {}) as Dictionary).get("used", {})
	if bool(eff.get("once_per_day", false)) and int(used.get("%s|%s" % [poi, String(c.get("id", ""))], -1)) == int(ctx.get("day", 0)):
		return ["today", String(w.get("once_today", ""))]
	if int(eff.get("cost_cp", 0)) > int(ctx.get("money", 0)):
		return ["broke", String(w.get("broke", ""))]
	return ["", ""]


## What happens when a player takes `choice_id` at a place. Pure: returns the outcome; the caller applies it.
## ctx: {day, hour, money (copper the slot holds), st (the place's shared state), slot_st (the slot's), facts (lore and state facts)}
## Outcome: {ok, text, refused (why) | "", cost_cp, pay_cp, heal, hurt, item, count, boon, boon_days, mark, rumour,
##           set: {key: day} (place state), used_key}
func resolve(poi: String, choice_id: String, ctx: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = resolve_q151(poi, choice_id, ctx)
	ValleyLife.QE("wild_places.resolve", _qt)
	return _qr


func resolve_q151(poi: String, choice_id: String, ctx: Dictionary) -> Dictionary:
	var day := int(ctx.get("day", 0))
	var hour := float(ctx.get("hour", 12.0))
	var st: Dictionary = ctx.get("st", {})
	var slot_st: Dictionary = ctx.get("slot_st", {})
	var facts: Dictionary = ctx.get("facts", {})
	var states := states_of(poi, st, day, hour, facts)
	var w: Dictionary = data.get("words", {})
	var c: Dictionary = {}
	for c_v: Variant in choices_of(poi, states):
		if String((c_v as Dictionary).get("id", "")) == choice_id:
			c = c_v
	var out := {"ok": false, "text": "", "refused": "", "choice": choice_id, "poi": poi, "set": {}}
	if c.is_empty():
		out["refused"] = "unknown"
		return out
	var eff: Dictionary = c.get("effect", {})
	var vars := vars_of(poi, states)
	if eff.is_empty():
		out["ok"] = true
		out["leave"] = true
		return out
	var used_key := "%s|%s" % [poi, choice_id]
	var cost := int(eff.get("cost_cp", 0))
	var no := refusal(poi, c, ctx, states)
	if String(no[0]) != "":
		out["refused"] = no[0]
		out["text"] = no[1]
		return out
	out["ok"] = true
	out["cost_cp"] = cost
	out["pay_cp"] = int(eff.get("pay_cp", 0))
	out["minutes"] = int(eff.get("minutes", 0))          # what the act takes of the day (ValleyPlaces passes it)
	out["heal"] = float(eff.get("heal", 0.0))
	out["hurt"] = float(eff.get("hurt", 0.0))
	out["item"] = String(eff.get("item", ""))
	out["count"] = int(eff.get("count", 1))
	out["boon"] = String(eff.get("boon", ""))
	out["boon_days"] = int(eff.get("boon_days", 1))
	out["mark"] = bool(eff.get("mark", false))
	out["rumour"] = String(eff.get("rumour", ""))
	out["reveal"] = bool(eff.get("reveal", false))
	out["reveal_n"] = int(eff.get("reveal_n", 0))        # scenic.json: an act that marks so many places of its own accord
	out["bless"] = String(eff.get("bless", ""))          # the day's blessing by the shrine's kind: the caller gives it (TownBlessing)
	out["drink"] = float(eff.get("drink", 0.0))          # nature_acts.json: thirst quenched (ValleyNeeds)
	out["risk"] = (eff.get("risk", {}) as Dictionary).duplicate()   # drawn by the caller (RealmRng)
	out["trace"] = bool(eff.get("trace", false))         # who camped here: a hook for the road director
	out["sky"] = bool(eff.get("sky", false))             # the moon and the stars: the caller reads them (ValleyWildernessSites.read_sky)
	out["used_key"] = used_key if bool(eff.get("once_per_day", false)) else ""
	var setd: Dictionary = out["set"]
	if eff.has("tend_days"):
		setd["tended_until"] = day + int(eff["tend_days"])
	if eff.has("lay_days"):
		setd["laid_until"] = day + int(eff["lay_days"])
	if eff.has("loot_days"):
		setd["looted_until"] = day + int(eff["loot_days"])
	if eff.has("clear_days"):
		setd["cleared_until"] = day + int(eff["clear_days"])
	var lore_kind := String(eff.get("lore", ""))
	if lore_kind != "":
		vars["lore_text"] = lore_line(lore_kind, facts, vars)
	vars["boon_text"] = boon_text(String(out["boon"])) if String(out["boon"]) != "" else ""
	vars["boon_note"] = ""
	var does := String((w.get("does", {}) as Dictionary).get(String((data.get("boons", {}).get(String(out["boon"]), {}) as Dictionary).get("does", "")), ""))
	if String(vars["boon_text"]) != "" and does != "":
		vars["boon_note"] = "(%s: %s.)" % [boon_name(String(out["boon"])), does]     # scenic places: the act has said the rest itself
		vars["boon_text"] = "%s (%s: %s.)" % [String(vars["boon_text"]), boon_name(String(out["boon"])), does]
	if bool(out["sky"]):
		vars["sky_text"] = String(ctx.get("sky_text", ""))
	out["text"] = fill(String(c.get("result", "")), vars).strip_edges()
	return out
