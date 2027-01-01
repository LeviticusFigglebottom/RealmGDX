class_name WildCountry
extends RefCounted
## Cloud Y (owner's order 2026-12-22 item 2): the wild places of the wide country (REALM_REGION=1), beyond Belorgard's
## own page. Pure of a CountryTerrain and the seed: rows of the same shape as WildPlaces.plan, so ValleyPlaces offers
## them exactly as it offers the valley's (prompt, card, choices, found, pin, the road director's hooks).
##
## Where (wild_places.json `country`):
##   roads     along every region road (not the basin's), places at uneven gaps (road_gaps_m) of its length (the first at
##             road_first_m plus a seeded shift; where one finds no room the next try is road_retry_m on, WC0), beside the road (a roadside kind) or a little off it;
##   hamlets   one place on a ring round each outlying hamlet (hamlet_ring_m past its pad);
##   scenic    the two scenic places of each biome (WildPlaces.SCENIC, data/surfacing/scenic.json), once each, on the pages of
##             that biome, last of all, round what the roads, the hamlets and the dens have (add_scenic);
##   pages     a page of the country with nothing within page_empty_m of its middle gets one place of its own;
##   sites     the region's farmstead is a place too (its own small act: the "work" card; `farmstead`).
## Never inside Belorgard's page (basin_margin_m), a town's radius plus town_clear_m, near a dungeon mouth or the
## farmstead (keep_out_m), on water, a road, a pad or a steep slope, nor beyond the playable country (edge_m in).
## The POI is drawn by the biome there (data/biomes/<biome>.json pois, weighted), skipping skip_templates; the same
## kind never twice within repeat_m; all places spaced spacing_m. Bounded by max_places. Deterministic by seed.

const STREAM_PLACE := RealmRng.STREAM_WG_POI
const ENTITY := 0x57434E          # "WCN": the country's draws
const SOURCE := "country"
const FARM_POI := "site:farmstead"
## In the design (`design_rows`) a kind stands on ground of its own (PlaceGround): each row has it as `ground`, and `pos` is where
## one who comes to it stands. That is the only time ground can be made level, so the rows are the design's (RegionDesign.places).
## Where no kind finds ground the road is walked on so far and asked again, till the next place's own turn (tests: INF, once only).
static var walk_on_m := 120.0
const ASKED := 3                  # spots asked round a hamlet and in an empty page
const DRAWS := 10                 # how many kinds of the deck are tried on a spot before it stays empty


## What the planner needs of the country. RegionTerrain reads the region's design (never a loaded page: the same
## answer whatever is streamed in); tests give their own.
class CountryTerrain extends WildPlaces.Terrain:
	func heights(xs: PackedFloat64Array, zs: PackedFloat64Array) -> PackedFloat64Array:
		var out := PackedFloat64Array()
		out.resize(xs.size())
		for i in xs.size():
			out[i] = height(xs[i], zs[i])
		return out
	func beside_road(_x: float, _z: float, h: float) -> float:      # the ground there (`h`), let down into a road's cutting or up its bank
		return h
	func biome(_x: float, _z: float) -> String:
		return ""
	func roads() -> Array:                       # [{id, points: PackedVector2Array}] the country's own roads
		return []
	func towns() -> Array:                       # [{pos: Vector2, radius: float, hub: bool}]
		return []
	func tilled() -> Array:                      # [PackedVector2Array] the ground of the places made of quarters, with their fields
		return []
	func pool_at(_p: Vector2) -> bool:           # standing water no river has: a mire's pools (asked from country number 4 on)
		return false
	func keep_outs() -> Array:                   # [{pos, kind, id, gate, lane: Vector2 (a farmstead's gateway, its track's end on the lane)}]
		return []
	func stands() -> Array[Vector3]:             # (x, z, radius) of what is built out here: a ring of stones, a watchtower, a barrow's mouth
		return []
	func playable() -> Rect2:
		return Rect2(-1000, -1000, 2000, 2000)
	func basin() -> Rect2:                       # Belorgard's own page (the valley's places are there)
		return Rect2(-256, -256, 512, 512)
	func pages() -> Array:                       # [Rect2] the country's open pages
		return []
	func wide() -> Dictionary:                   # what a wide country (region plan's `wide`) changes in these rules
		return {}
	func wide_dens() -> Dictionary:              # ... and in WildCountryNests'
		return {}
	func lair_dist(_p: Vector2) -> float:        # metres to the nearest live lair of the open country (WildMonsters)
		return INF
	func grounded() -> bool:                     # whether kinds get ground of their own here (DesignTerrain)
		return false
	func ground_for(_poi: String, _at: Vector2, _reach := 0.0) -> Dictionary:
		return {}
	func took(_ground: Dictionary) -> void:
		pass


class RegionTerrain extends CountryTerrain:
	var d: Object                                # RegionDesign
	var hamlet_places: Array
	var monsters: Object                         # WildMonsters, or null
	func _init(p_design: Object, p_hamlets: Array, p_monsters: Object = null) -> void:
		d = p_design
		hamlet_places = p_hamlets
		monsters = p_monsters
	func height(x: float, z: float) -> float:
		return float(d.call(&"sample_height", x, z))
	func heights(xs: PackedFloat64Array, zs: PackedFloat64Array) -> PackedFloat64Array:      # many at once: the native sampler's own way
		return d.call(&"design_heights", xs, zs)
	func beside_road(x: float, z: float, h: float) -> float:
		var o := PackedFloat64Array()
		o.resize(RegionDesign.O_N)
		(d as RegionDesign)._road(x, z, o)
		if o[RegionDesign.O_ROAD] >= 99.0:
			return h
		var off := maxf(o[RegionDesign.O_ROAD], 0.0) * CUT_SLOPE
		return clampf(h, o[RegionDesign.O_BED] - off, o[RegionDesign.O_BED] + off)
	func road_edge(x: float, z: float) -> float:
		return (d.call(&"_query_road_info", x, z) as Vector2).x
	var _lines: Array = []
	var fronts := true                           # false: a journey of the first country, whose places lie as that game laid them
	func road_way(at: Vector2) -> Vector2:
		if not fronts:
			return Vector2.ZERO
		if _lines.is_empty():
			_lines = roads()
		var best := INF
		var to := Vector2.ZERO
		for rd: Dictionary in _lines:
			var pts: PackedVector2Array = rd["points"]
			for i in range(1, pts.size()):
				var q := Geometry2D.get_closest_point_to_segment(at, pts[i - 1], pts[i])
				if q.distance_squared_to(at) < best:
					best = q.distance_squared_to(at)
					to = q - at
		return to.normalized()
	func river_edge(x: float, z: float) -> float:
		return (d.call(&"_query_river_info", x, z) as Vector2).x
	func building_clear(x: float, z: float) -> bool:
		return (d as RegionDesign).pad_weight(x, z) < 0.5
	func grounds(xs: PackedFloat64Array, zs: PackedFloat64Array) -> PackedFloat64Array:
		return (d as RegionDesign).sample_heights(xs, zs)
	func taken(mid: Vector2, half: Vector2, yaw: float) -> bool:
		var box := PoiBody.corners(mid, half, yaw)
		var far := half.length() + 90.0
		for st: Dictionary in d.get(&"sites"):
			if (st["pos"] as Vector2).distance_to(mid) > far:
				continue
			for rc: Rect2 in st.get("keep_rects", []):
				if rc.grow(1.0).intersects(Rect2(mid - Vector2.ONE * half.length(), Vector2.ONE * half.length() * 2.0)) \
						and not Geometry2D.intersect_polygons(box, PackedVector2Array([rc.position, Vector2(rc.end.x, rc.position.y), rc.end, Vector2(rc.position.x, rc.end.y)])).is_empty():
					return true
			for kc: Vector3 in st.get("keep_clear", []):
				var c := Vector2(kc.x, kc.y)
				if c.distance_to(mid) < half.length() + kc.z and (Geometry2D.is_point_in_polygon(c, box) or PoiBody.box_dist(box, c) < kc.z):
					return true
		return false
	func biome(x: float, z: float) -> String:
		return String(d.call(&"biome_at", x, z))
	func wide() -> Dictionary:
		return ((d.get(&"plan") as Dictionary).get("wide", {}) as Dictionary).get("places", {})
	func wide_dens() -> Dictionary:
		return ((d.get(&"plan") as Dictionary).get("wide", {}) as Dictionary).get("dens", {})
	func roads() -> Array:
		var out: Array = []
		var plan: Dictionary = d.get(&"plan")
		var spl: Dictionary = d.get(&"road_splines")
		for rd: Dictionary in plan.get("roads", []):
			if bool(rd.get("basin", false)) or not spl.has(String(rd["id"])):
				continue
			out.append({"id": String(rd["id"]), "points": spl[String(rd["id"])] as PackedVector2Array, "kind": String(rd.get("kind", ""))})
		return out
	## Asked for every spot tried, hundreds of times a plan: made once, the design does not change while it is planned on.
	var _towns: Array = []
	var _keep: Array = []
	func towns() -> Array:
		if _towns.is_empty():
			_towns = _all_towns()
		return _towns
	func pool_at(p: Vector2) -> bool:
		var rd := d as RegionDesign
		return is_instance_valid(rd) and rd.country_rev >= RegionSwitch.QUARTERED and rd.water_at(p.x, p.y) > rd.sample_height(p.x, p.y) + 0.02
	var _tilled: Array = []
	func tilled() -> Array:
		if _tilled.is_empty() and d is RegionDesign:
			for rec: Dictionary in (d as RegionDesign).settlement_recs:
				for q: Dictionary in rec.get("quarters", []):
					var all := (q["edge"] as PackedVector2Array).duplicate()
					for ac: Dictionary in (q["space"] as Dictionary)["acres"]:
						var h: Vector2 = ac["half"]
						var along := (ac["dir"] as Vector2) * h.y
						var across := (ac["dir"] as Vector2).orthogonal() * h.x
						for c: Vector2 in [along + across, along - across, -along + across, -along - across]:
							all.append((ac["pos"] as Vector2) + c)
					_tilled.append_array(Geometry2D.offset_polygon(Geometry2D.convex_hull(all), 6.0))
		return _tilled
	func keep_outs() -> Array:
		if _keep.is_empty():
			_keep = _all_keep_outs()
		return _keep
	func _all_towns() -> Array:
		var out: Array = []
		for h: Dictionary in hamlet_places:
			var part := ""
			for ph: Dictionary in ((d.get(&"plan") as Dictionary).get("hamlets", []) if d.get(&"plan") is Dictionary else []):
				if (ph["pos"] as Vector2).distance_squared_to(h["pos"] as Vector2) < 1.0:
					part = String(ph.get("part", ""))
			out.append({"pos": h["pos"] as Vector2, "radius": float(h.get("radius_m", 50.0)), "hub": int(h.get("idx", -1)) == 0, "part": part})
		return out
	func _all_keep_outs() -> Array:
		var out: Array = []
		for s: Dictionary in d.get(&"sites"):
			var k := String(s.get("kind", ""))
			if k == "entrance" or k == "farmstead":
				var tr: Variant = s.get("track", PackedVector2Array())
				out.append({"pos": s["pos"] as Vector2, "kind": k, "id": String(s.get("id", "")), "gate": s.get("gate", s["pos"]),
					"lane": (tr as PackedVector2Array)[(tr as PackedVector2Array).size() - 1] if tr is PackedVector2Array and not (tr as PackedVector2Array).is_empty() else s.get("gate", s["pos"])})
		for e: Dictionary in d.get(&"entrances"):
			if e.get("mouth") is Vector2:
				out.append({"pos": e["mouth"] as Vector2, "kind": "entrance", "id": String(e.get("id", ""))})
		return out
	func stands() -> Array[Vector3]:
		var out: Array[Vector3] = []
		for s: Dictionary in (d as RegionDesign).grounds():            # the sites, and the places on ground of their own
			var p: Vector2 = s["pos"]
			if not p.is_finite():
				continue
			var h: Variant = s.get("half")
			out.append(Vector3(p.x, p.y, maxf((h as Vector2).x, (h as Vector2).y) if h is Vector2 else 9.0))
		return out
	func playable() -> Rect2:
		var h := float(d.get(&"half"))
		return Rect2(-h, -h, h * 2.0, h * 2.0)
	func pages() -> Array:
		var out: Array = []
		for pg: Vector2i in d.call(&"open_pages"):
			out.append(Rect2(float(pg.x) * 512.0 - 256.0, float(pg.y) * 512.0 - 256.0, 512.0, 512.0))
		return out
	func lair_dist(p: Vector2) -> float:         # WildMonsters.plan: the same on every visit, whatever stands now
		if monsters == null or not is_instance_valid(monsters) or not bool(monsters.call(&"enabled")):
			return INF
		var cell := float(WildPlaces.load_json("monsters/wilds.json").get("cell_m", 176.0))
		var c := Vector2i((p / cell).floor())
		var best := INF
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var l: Dictionary = monsters.call(&"plan", c.x + dx, c.y + dz)
				if not l.is_empty():
					best = minf(best, p.distance_to(l["at"] as Vector2))
		return best


## The country while it is designed: its towns are the plan's, and it has ground to give.
class DesignTerrain extends RegionTerrain:
	var pg: PlaceGround
	func _init(p_design: RegionDesign) -> void:
		var hs: Array = []
		for i in p_design.hamlets.size():
			hs.append({"pos": p_design.hamlets[i]["pos"], "radius_m": float(p_design.hamlets[i]["radius_m"]), "idx": i + 1})
		super(p_design, hs)
		pg = PlaceGround.new(p_design)
	func building_clear(_x: float, _z: float) -> bool:
		return true                              # PlaceGround looks at every site and pad itself
	func grounded() -> bool:
		return true
	func ground_for(poi: String, at: Vector2, reach := 0.0) -> Dictionary:
		return pg.fit(poi, at, reach)
	func took(ground: Dictionary) -> void:
		pg.take(ground)


## The country's places of the 88 kinds with their ground, asked by RegionSites.plan. `stats_out` gets what was refused.
static func design_rows(design: RegionDesign, stats_out := {}) -> Array:
	var w := WildCountry.new(WildPlaces.new(WildPlaces.whole(WildPlaces.load_json("surfacing/nature_acts.json"))))
	var t := DesignTerrain.new(design)
	var out := w.plan(design.seed_val, t)
	for row: Dictionary in out:                      # a camp that moves with the season has a ground for each
		if not (row.get("ground", {}) as Dictionary).is_empty() and PlaceGround.row_of(String(row["poi"])).has("lands"):
			row["grounds"] = t.pg.seasons(row["ground"])
	stats_out.merge(w.stats, true)
	stats_out["why"] = t.pg.why
	return out


## Of a journey's rows those on ground of their own: the design lays them.
static func with_ground(rows: Array) -> Array:
	return rows.filter(func(r: Dictionary) -> bool: return not (r.get("ground", {}) as Dictionary).is_empty())


## New places for a journey that began before there were any on ground of their own. `there`: its rows, which stay as they are and
## keep their room; `closed` (where, reach) says why nothing new may stand there. The rows to add: each a kind the country has not
## (`repeat_m`), over all of it in an order drawn from the seed, `grow_spacing_m` from any other, `grow_most` at most. (By the rules of a
## new country, which want 150 m, two or three found room beside the 34 that are there.)
const GROW_STEP_M := 90.0

static func grow(design: RegionDesign, there: Array, valley: Array, closed: Callable, stats_out := {}) -> Array:
	var w := WildCountry.new(WildPlaces.new(WildPlaces.whole(WildPlaces.load_json("surfacing/nature_acts.json"))))
	var t := DesignTerrain.new(design)
	t.pg.closed = closed
	w._grounded = true
	for v: Dictionary in valley + there:             # what is there already takes no draw (`repeat_m` is wider than this country)
		w._known[String(v.get("poi", ""))] = true
	w.stats = {"roads_m": 0.0, "by_source": {}, "tried": 0}
	w.rules = w.rules.merged({"spacing_m": float(w._r("grow_spacing_m", 110.0))}, true)
	var land := t.playable()
	var cells: Array = []
	for iz in int(land.size.y / GROW_STEP_M):
		for ix in int(land.size.x / GROW_STEP_M):
			var key := 0x20000 + iz * 256 + ix
			var at := land.position + (Vector2(ix, iz) + Vector2(RealmRng.draw_f01(design.seed_val, ENTITY, STREAM_PLACE, key, 1),
				RealmRng.draw_f01(design.seed_val, ENTITY, STREAM_PLACE, key, 2))) * GROW_STEP_M
			cells.append([RealmRng.draw_f01(design.seed_val, ENTITY, STREAM_PLACE, key, 3), key, at])
	cells.sort()
	var all := there.duplicate()
	for c: Array in cells:
		if all.size() >= there.size() + int(w._r("grow_most", 8)):
			break
		if w.ground_ok(t, c[2].x, c[2].y) == "" and closed.call(c[2], 0.0) == "":
			w._settle(design.seed_val, t, c[2], all, c[1], "grown")
	var out := all.slice(there.size())
	for row: Dictionary in out:
		if PlaceGround.row_of(String(row["poi"])).has("lands"):
			row["grounds"] = t.pg.seasons(row["ground"])
	stats_out.merge(w.stats, true)
	stats_out["why"] = t.pg.why
	return out


## Tests only: these kinds are the deck of every land.
static var only: Array = []

var wp: WildPlaces
var rules: Dictionary = {}
var _grounded := false
var _none_near: Dictionary = {}  # kind -> [where it found no ground], while the country is laid
var _known: Dictionary = {}      # kinds Belorgard's own valley already has
var stats: Dictionary = {}       # what the last plan did: {roads_m, by_source, tried, ms}


func _init(p_wp: WildPlaces) -> void:
	wp = p_wp
	rules = wp.data.get("country", {})


func _r(k: String, def: Variant) -> Variant:
	return rules.get(k, def)


## Does this kind of place lead below (tag dungeon_entry)? Then its places are the region's dungeon sites, each with its body, its mouth
## and what lies behind it (RegionSites.plan_mouths); a second one here would be a card with nothing behind it.
static var _mouths: Dictionary = {}
static var _mouths_lock := Mutex.new()     # the country is laid on workers

static func has_mouth(poi: String) -> bool:
	_mouths_lock.lock()
	if _mouths.is_empty():
		var out := {"": true}
		for p: Variant in WildPlaces.load_json("biomes/_pois.json").get("pois", []):
			if p is Dictionary and ((p as Dictionary).get("tags", []) as Array).has("dungeon_entry"):
				out[String((p as Dictionary).get("id", ""))] = true
		_mouths = out
	var has := _mouths.has(poi)
	_mouths_lock.unlock()
	return has


## The biome's deck: [{poi, w}] of kinds this file knows, not skipped, sorted by id.
func deck_of(biome: String) -> Array:
	if not only.is_empty():
		return only.filter(func(k0: String) -> bool: return wp.places.has(k0)).map(func(k1: String) -> Dictionary: return {"poi": k1, "w": 1.0})
	var skip: Array = _r("skip_grounded", ["nest"]) if _grounded else _r("skip_templates", ["nest"])
	var by := {}
	for row_v: Variant in WildPlaces.load_json("biomes/%s.json" % biome).get("pois", []):
		var row: Dictionary = row_v
		var poi := String(row.get("poi", ""))
		var e: Dictionary = wp.places.get(poi, {})
		if first and row.has("since"):               # a kind this land has offered only since: not in the first country
			continue
		if e.is_empty() or String(e.get("template", "")) in skip or _known.has(poi) or (has_mouth(poi) and not first):
			continue
		by[poi] = float(by.get(poi, 0.0)) + float(row.get("weight", 1.0))
	var out: Array = []
	var ks := by.keys()
	ks.sort()
	for k: Variant in ks:
		out.append({"poi": String(k), "w": float(by[k])})
	return out


## The scenic places of a biome (WildPlaces.SCENIC), in the data's order.
func scenic_of(biome: String) -> Array[String]:
	var out: Array[String] = []
	for poi: Variant in (wp.data.get("by_biome", {}) as Dictionary).get(biome, []):
		if wp.places.has(poi):
			out.append(String(poi))
	return out


## Is (x, z) ground a place may stand on (not the fit: that is the caller's)?
func ground_ok(t: CountryTerrain, x: float, z: float) -> String:
	var p := Vector2(x, z)
	var edge := float(_r("edge_m", 40.0))
	var pl := t.playable().grow(-edge)
	if not pl.has_point(p):
		return "edge"
	if t.basin().grow(float(_r("basin_margin_m", 24.0))).has_point(p):
		return "basin"
	for tw: Dictionary in t.towns():
		if p.distance_to(tw["pos"] as Vector2) < float(tw["radius"]) + float(_r("town_clear_m", 70.0)):
			return "town"
	var ko: Dictionary = _r("keep_out_m", {})
	for k: Dictionary in t.keep_outs():
		if p.distance_to(k["pos"] as Vector2) < float(ko.get(String(k["kind"]), 40.0)):
			return "keep_out"
	if t.river_edge(x, z) < float(_r("river_clear_m", 4.0)):
		return "water"
	var h := t.height(x, z)
	var dh := maxf(absf(t.height(x + 2.0, z) - h), absf(t.height(x, z + 2.0) - h)) / 2.0
	if dh > float(_r("max_slope", 0.6)):
		return "slope"
	if not t.building_clear(x, z):
		return "pad"
	return ""


var _like_k := 1.0
var first := false            # for a journey of the first country (RegionSwitch.first): the places as they were found then


func _spaced(p: Vector2, poi: String, out: Array) -> bool:
	var sp := float(_r("spacing_m", 150.0))
	var rep := float(_r("repeat_m", 650.0)) * _like_k
	for o: Dictionary in out:
		var q := Vector2((o["pos"] as Vector3).x, (o["pos"] as Vector3).z)
		var d := p.distance_to(q)
		if d < sp or (String(o["poi"]) == poi and (d < rep or poi.begins_with(WildPlaces.SCENIC))):
			return false
	return true


## A country of many short roads can end each of them before its first gap does (seeds 12, 15, 27 of forty had two places by the road):
## then its roads are gone along once more, step by step, until road_least places stand by them.
func _least_by_road(world_seed: int, t: CountryTerrain, out: Array, key0: int) -> void:
	var n := out.filter(func(o: Dictionary) -> bool: return String(o["how"]) == "road").size()
	var step := float(_r("road_retry_m", 60.0))
	var key := key0 + 0x10000                       # draws of its own: the hamlets' and pages' stay as they are
	for rd: Dictionary in t.roads():
		var pts: PackedVector2Array = rd["points"]
		var along := 0.0
		var next := step
		for i in range(1, pts.size()):
			var a := pts[i - 1]
			var seg := a.distance_to(pts[i])
			while seg > 0.01 and along + seg >= next:
				if n >= int(_r("road_least", 3)) or out.size() >= int(_r("max_places", 40)):
					return
				var at := a.lerp(pts[i], (next - along) / seg)
				next += step
				key += 1
				if ground_ok(t, at.x, at.y) in ["edge", "basin", "town", "keep_out"]:
					continue
				var poi := _pick(world_seed, t, at, out, key)
				var q := _beside(t, poi, at, (pts[i] - a).normalized(), key, world_seed) if poi != "" else Vector3.INF
				if q.is_finite() and _spaced(Vector2(q.x, q.z), poi, out):
					out.append(_row(poi, q, "road", {"road": String(rd["id"])}))
					n += 1
			along += seg


## No place of any kind within `m` metres of `p`?
static func _apart(p: Vector2, m: float, out: Array) -> bool:
	return not out.any(func(o: Dictionary) -> bool: return Vector2((o["pos"] as Vector3).x - p.x, (o["pos"] as Vector3).z - p.y).length() < m)


func _deck_at(b: String) -> Array:
	return deck_of(b if b != "" else String(_r("default_biome", "temperate_meadow")))


## The deck of a spot whose land nobody names (a rule of the file).
func _no_land() -> String:
	return String(_r("default_biome", "temperate_meadow"))


## The kind for a spot: drawn by weight from the biome's deck, the first that is not too near its own kind.
func _pick(world_seed: int, t: CountryTerrain, at: Vector2, out: Array, key: int, tries := 6, land := "") -> String:
	var b := t.biome(at.x, at.y) if land == "" else land
	var deck := _deck_at(b)
	if deck.is_empty():
		deck = deck_of(_no_land())
	var kin := _kin_near(at, out)
	var like := ""
	for n in tries if kin == "" else tries * 2:
		if deck.is_empty():
			return like
		var ws: Array = []
		for dd: Dictionary in deck:
			ws.append(float(dd["w"]))
		var i := RealmRng.pick_weighted_index(ws, world_seed, ENTITY, STREAM_PLACE, key, n)
		var poi := String(deck[i]["poi"])
		if _spaced(at, poi, out) and (kin == "" or String(_families().get(poi, poi)) not in kin.split(",")):
			return poi
		if _spaced(at, poi, out) and like == "":
			like = poi                                   # another of the family he has just passed: better than nothing
		deck.remove_at(i)
	return like


## The families (place_kin.json) of the places next to `at`, "a,b": what a rider has just passed or comes to next. Asked for only where the
## country's rules say `unlike` (metres to look): a country laid without it stays as it is.
func _kin_near(at: Vector2, out: Array) -> String:
	var m := float(_r("unlike", 0.0))
	var near: Array = []
	for o: Dictionary in out if m > 0.0 else []:
		var d := at.distance_to(Vector2((o["pos"] as Vector3).x, (o["pos"] as Vector3).z))
		if d < m:
			near.append([d, String(_families().get(String(o["poi"]), String(o["poi"])))])
	near.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	return ",".join(near.slice(0, 2).map(func(a: Array) -> String: return String(a[1])))


static var _fam: Dictionary = {}
static var _fam_lock := Mutex.new()        # the country is laid on workers

static func _families() -> Dictionary:
	_fam_lock.lock()
	if _fam.is_empty():
		var out := {}
		var f: Dictionary = (WildPlaces.load_json("surfacing/place_kin.json") as Dictionary).get("families", {})
		for k: String in f:
			for poi: String in f[k]:
				out[poi] = k
		_fam = out
	var got := _fam
	_fam_lock.unlock()
	return got


## A kind of the land's deck that finds its own ground near `at`, laid and added to `out`. The reach is the kind's own.
func _settle(world_seed: int, t: CountryTerrain, at: Vector2, out: Array, key: int, how: String, extra := {}) -> bool:
	var b := t.biome(at.x, at.y)
	var deck := _deck_at(b)
	for n in DRAWS:
		if deck.is_empty():
			return false
		var ws: Array = []
		for dd: Dictionary in deck:
			ws.append(float(dd["w"]))
		var i := RealmRng.pick_weighted_index(ws, world_seed, ENTITY, STREAM_PLACE, key, n)
		var poi := String(deck[i]["poi"])
		deck.remove_at(i)
		if out.any(func(o: Dictionary) -> bool: return String(o["poi"]) == poi and at.distance_to(Vector2((o["pos"] as Vector3).x, (o["pos"] as Vector3).z)) < float(_r("repeat_m", 650.0))):
			continue
		var none: Array = _none_near.get(poi, [])            # it found nothing close by just now: the same ground is not searched twice
		if is_finite(walk_on_m) and none.any(func(o2: Vector2) -> bool: return o2.distance_to(at) < float(PlaceGround.row_of(poi).get("reach_m", 0.0)) * 0.5):
			continue
		var g := t.ground_for(poi, at)
		if g.is_empty():
			_none_near[poi] = none + [at]
		if g.is_empty() or not _spaced(g["pos"], poi, out):
			continue
		var c: Vector2 = g["call"]
		out.append(_row(poi, Vector3(c.x, float(g["call_y"]), c.y), how, extra.merged({"ground": g})))
		t.took(g)
		return true
	return false


## One place between `r0` and `r1` metres from `c`: a spot without ground for any kind is not the last word.
func _ask_round(world_seed: int, t: CountryTerrain, c: Vector2, r0: float, r1: float, out: Array, key: int, how: String) -> bool:
	for n in ASKED if is_finite(walk_on_m) else 1:
		var k := key + n * 100000
		var q := _near(t, c, r0, r1, k, world_seed)
		if q.is_finite() and _settle(world_seed, t, Vector2(q.x, q.z), out, k, how):
			return true
	return false


## Where beside a road point the place stands: a roadside kind within roadside_m of the road's edge, else off_road_m;
## both sides, a few steps along. INF when none.
func _beside(t: CountryTerrain, poi: String, at: Vector2, dir: Vector2, key: int, world_seed: int) -> Vector3:
	var fit := String(((wp.places.get(poi, {}) as Dictionary).get("valley", {}) as Dictionary).get("fit", ""))
	var band: Array = _r("roadside_m", [3.0, 8.0]) if fit == "roadside" else _r("off_road_m", [8.0, 18.0])
	var side := 1.0 if RealmRng.draw_f01(world_seed, ENTITY, STREAM_PLACE, key, 7) < 0.5 else -1.0
	var nrm := Vector2(-dir.y, dir.x)
	for along: float in [0.0, 24.0, -24.0, 48.0, -48.0]:
		for s: float in [side, -side]:
			for f: float in [0.35, 0.7, 1.0]:
				var off := lerpf(float(band[0]), float(band[1]), f) + 3.0
				var q := at + dir * along + nrm * s * off
				var e := t.road_edge(q.x, q.y)
				if e < float(band[0]) or e > float(band[1]) + 12.0:
					continue
				stats["tried"] = int(stats.get("tried", 0)) + 1
				if ground_ok(t, q.x, q.y) == "":
					return Vector3(q.x, t.height(q.x, q.y), q.y)
	return Vector3.INF


## Off-road ground near `at` (a ring of tries): INF when none.
func _near(t: CountryTerrain, at: Vector2, r0: float, r1: float, key: int, world_seed: int, level_m := 0.0) -> Vector3:
	var best := Vector3.INF                              # with level_m: the most level of them over so many metres
	var best_s := INF
	var a0 := RealmRng.draw_f01(world_seed, ENTITY, STREAM_PLACE, key, 9) * TAU
	for k in 16:
		var a := a0 + float(k) * TAU * 0.381966
		var r := lerpf(r0, r1, float(k % 4) / 3.0)
		var q := at + Vector2(cos(a), sin(a)) * r
		stats["tried"] = int(stats.get("tried", 0)) + 1
		if t.road_edge(q.x, q.y) < float((_r("off_road_m", [8.0, 18.0]) as Array)[0]):
			continue
		if ground_ok(t, q.x, q.y) == "":
			if level_m <= 0.0:
				return Vector3(q.x, t.height(q.x, q.y), q.y)
			var s := unevenness(t, q, level_m, best_s)
			if s < best_s - 0.01:
				best_s = s
				best = Vector3(q.x, t.height(q.x, q.y), q.y)
	return best


## The metres between the highest and the lowest of the ground round `q`, water and roads counted as cliffs.
## `good`: no need to look closer once it is worse than that.
static func unevenness(t: CountryTerrain, q: Vector2, rad: float, good := INF) -> float:
	var lo := INF
	var hi := -INF
	var off := 0.0
	for k in 13:
		var d := 0.0 if k == 0 else (rad if k % 2 == 0 else rad * 0.55)
		var p := q + Vector2(cos(TAU * float(k) / 12.0), sin(TAU * float(k) / 12.0)) * d
		var h := t.height(p.x, p.y)
		lo = minf(lo, h)
		hi = maxf(hi, h)
		if t.road_edge(p.x, p.y) < 1.0 or t.river_edge(p.x, p.y) < 1.0:
			off += 3.0
		if hi - lo + off >= good:
			return hi - lo + off
	for k in 4:                                          # pads last: the dearest question
		if not t.building_clear(q.x + cos(TAU * float(k) / 4.0) * rad, q.y + sin(TAU * float(k) / 4.0) * rad):
			off += 3.0
	return hi - lo + off


## The way from `p` to the nearest road, as a yaw: a scenic place turns its open side to whoever comes from there.
static func road_yaw(roads: Array, p: Vector2) -> float:
	var to := road_point(roads, p) - p
	return atan2(to.x, to.y)


## The point of a road nearest to `p` (a step south of it where there are none).
static func road_point(roads: Array, p: Vector2) -> Vector2:
	var best := INF
	var to := p + Vector2(0.0, 1.0)
	for rd: Dictionary in roads:
		var pts: PackedVector2Array = rd["points"]
		for i in range(1, pts.size()):
			var q := Geometry2D.get_closest_point_to_segment(p, pts[i - 1], pts[i])
			if q.distance_to(p) < best:
				best = q.distance_to(p)
				to = q
	return to


## The metres to the next place on a road: one of road_gaps_m by weight.
func _gap(world_seed: int, key: int) -> float:
	var gaps: Array = _r("road_gaps_m", [[600.0, 1.0]])
	var ws: Array = []
	for g_v: Variant in gaps:
		ws.append(float((g_v as Array)[1]))
	return maxf(40.0, float((gaps[RealmRng.pick_weighted_index(ws, world_seed, ENTITY, STREAM_PLACE, key, 11)] as Array)[0]))


func mean_gap_m() -> float:
	var sum := 0.0
	var w := 0.0
	for g_v: Variant in _r("road_gaps_m", [[600.0, 1.0]]):
		sum += float((g_v as Array)[0]) * float((g_v as Array)[1])
		w += float((g_v as Array)[1])
	return sum / maxf(0.001, w)


static func _row(poi: String, at: Vector3, how: String, extra := {}) -> Dictionary:
	var r := {"id": "wc:%s:%d_%d" % [poi.replace("site:", ""), roundi(at.x), roundi(at.z)], "poi": poi, "pos": at, "anchor": false,
		"source": SOURCE, "how": how, "site": {}}
	r.merge(extra, true)
	return r


## `known`: the rows of Belorgard's own valley; a kind that stands there is not drawn again out here. `there`: rows the country has
## already; they come first in what is returned.
func plan(world_seed: int, t: CountryTerrain, known: Array = [], there: Array = []) -> Array:
	_known.clear()
	for k_v: Variant in known:
		_known[String((k_v as Dictionary).get("poi", ""))] = true
	var t0 := Time.get_ticks_usec()
	stats = {"roads_m": 0.0, "by_source": {}, "tried": 0}
	rules = rules.merged(t.wide(), true)      # a wide country has more, and like ones farther apart
	_grounded = t.grounded()
	_none_near.clear()
	var out: Array = there.duplicate()
	var max_n := int(_r("max_places", 40))
	# the farmstead (and any later site of the kind): its own small act, first so nothing crowds it
	for k: Dictionary in t.keep_outs():
		if String(k["kind"]) == "farmstead" and wp.places.has(FARM_POI) and there.is_empty():
			var c: Vector2 = k["pos"]                 # called from the lane, where its track meets the road
			var g: Vector2 = k.get("lane", c) if k.get("lane", c) is Vector2 else c
			var p := g if g.distance_to(c) > 0.5 else c
			out.append(_row(FARM_POI, Vector3(p.x, t.height(p.x, p.y), p.y), "site", {"site_id": String(k["id"])}))
	var step := mean_gap_m()
	var key := 0
	if rules.has("approach"):
		key = _approaches(world_seed, t, out, key)
	# along the roads
	for rd: Dictionary in t.roads():
		var pts: PackedVector2Array = rd["points"]
		var along := 0.0
		var after := 0.0                                 # where the next place has its turn, whatever becomes of this one
		var next := float(_r("road_first_m", 120.0)) + RealmRng.draw_f01(world_seed, RealmRng.hash_string(String(rd["id"])) & 0x7FFFFFFF, STREAM_PLACE, 1) * step * 0.5
		for i in range(1, pts.size()):
			var a := pts[i - 1]
			var b := pts[i]
			var seg := a.distance_to(b)
			stats["roads_m"] = float(stats["roads_m"]) + seg
			while seg > 0.01 and along + seg >= next and out.size() < max_n:
				var at := a.lerp(b, (next - along) / seg)
				key += 1
				if _grounded:
					if after <= next:
						after = next + _gap(world_seed, key)
					var stood := not ground_ok(t, at.x, at.y) in ["edge", "basin", "town", "keep_out"] and _settle(world_seed, t, at, out, key, "road", {"road": String(rd["id"])})
					next = after if stood else minf(next + walk_on_m, after)
					continue
				var poi := ""
				var q := Vector3.INF
				if not ground_ok(t, at.x, at.y) in ["edge", "basin", "town", "keep_out"]:
					poi = _pick(world_seed, t, at, out, key)
					if poi != "":
						q = _beside(t, poi, at, (b - a).normalized(), key, world_seed)
				if q.is_finite() and _spaced(Vector2(q.x, q.z), poi, out):
					out.append(_row(poi, q, "road", {"road": String(rd["id"])}))
					next += _gap(world_seed, key)
				elif first:
					next += _gap(world_seed, key)
				else:                                # no room here (a town, a mouth, a slope, water): a little further on, not a whole gap lost
					next += float(_r("road_retry_m", 60.0))
			along += seg
	if not first and not _grounded:
		_least_by_road(world_seed, t, out, key)
	# round the outlying hamlets
	var ring: Array = _r("hamlet_ring_m", [70.0, 120.0])
	for tw: Dictionary in t.towns():
		if bool(tw.get("hub", false)) or out.size() >= max_n:
			continue
		key += 1
		var c: Vector2 = tw["pos"]
		var r0 := float(tw["radius"]) + float(ring[0])
		if _grounded:
			_ask_round(world_seed, t, c, r0, float(tw["radius"]) + float(ring[1]), out, key, "hamlet")
			continue
		var q := _near(t, c, r0, float(tw["radius"]) + float(ring[1]), key, world_seed)
		if not q.is_finite():
			continue
		var poi := _pick(world_seed, t, Vector2(q.x, q.z), out, key)
		if poi != "" and _spaced(Vector2(q.x, q.z), poi, out):
			out.append(_row(poi, q, "hamlet"))
	# a page with nothing near its middle
	for pg: Rect2 in t.pages():
		if out.size() >= max_n:
			break
		key += 1
		var mid := pg.get_center()
		var empty := true
		for o: Dictionary in out:
			if mid.distance_to(Vector2((o["pos"] as Vector3).x, (o["pos"] as Vector3).z)) < float(_r("page_empty_m", 260.0)):
				empty = false
				break
		if not empty or not t.playable().grow(-float(_r("edge_m", 40.0))).intersects(pg):
			continue
		if _grounded:
			_ask_round(world_seed, t, mid, 40.0, float(_r("page_reach_m", 200.0)), out, key, "page")
			continue
		var q := _near(t, mid, 40.0, float(_r("page_reach_m", 200.0)), key, world_seed)
		if not q.is_finite():
			continue
		var poi := _pick(world_seed, t, Vector2(q.x, q.z), out, key)
		if poi != "" and _spaced(Vector2(q.x, q.z), poi, out):
			out.append(_row(poi, q, "page"))
	if rules.has("empty_m"):
		_fill_empty(world_seed, t, out, key, max_n)
	for o: Dictionary in out:
		var hw := String(o["how"])
		(stats["by_source"] as Dictionary)[hw] = int((stats["by_source"] as Dictionary).get(hw, 0)) + 1
	stats["ms"] = float(Time.get_ticks_usec() - t0) / 1000.0
	return out


## The wide country: what a rider passes on the last stretch before a town's gate (rules approach: [[metres from its ground, [kinds]], ...]):
## a shrine, a mill, the gallows. Set down first, along every highroad that comes in; a kind that stands before one gate already gives
## way to the next of its row.
func _approaches(world_seed: int, t: CountryTerrain, out: Array, key: int) -> int:
	for tw: Dictionary in t.towns():
		if not String(tw.get("part", "")) in ["town", "city"]:
			continue
		for rd: Dictionary in t.roads():
			if String(rd.get("kind", "")) != "highroad":
				continue
			var pts: PackedVector2Array = rd["points"]
			for row: Array in rules["approach"]:
				var want := float(tw["radius"]) + float(row[0])
				for i in range(1, pts.size()):
					var a := pts[i - 1].distance_to(tw["pos"])
					var b := pts[i].distance_to(tw["pos"])
					if (a - want) * (b - want) > 0.0 or a == b:
						continue
					key += 1
					for poi: Variant in row[1]:
						if not wp.places.has(String(poi)):
							continue
						_like_k = 0.7                    # one may stand at the town and one at the city
						var q := _beside(t, String(poi), pts[i], (pts[i] - pts[i - 1]).normalized(), key, world_seed)
						var ok := q.is_finite() and _spaced(Vector2(q.x, q.z), String(poi), out)
						_like_k = 1.0
						if ok:
							out.append(_row(String(poi), q, "approach", {"road": String(rd["id"])}))
							break
					break
	return key


## The wide country: nowhere is farther than empty_m from something to find. The emptiest spot gets a place as near to it as the ground
## allows, and again, until none is left; a spot whose surroundings take none (a lake's middle, a cliff) is passed over.
const EMPTY_STEP_M := 90.0
func _fill_empty(world_seed: int, t: CountryTerrain, out: Array, key: int, max_n: int) -> void:
	var limit := float(_r("empty_m", 640.0))
	var r := t.playable().grow(-float(_r("edge_m", 40.0)))
	var nx := int(r.size.x / EMPTY_STEP_M) + 1
	var nz := int(r.size.y / EMPTY_STEP_M) + 1
	var gap := PackedFloat32Array()
	gap.resize(nx * nz)
	gap.fill(1.0e9)
	var at := func(i: int) -> Vector2: return r.position + Vector2(i % nx, i / nx) * EMPTY_STEP_M
	var near := func(p: Vector2, own_r: float) -> void:
		for i in nx * nz:
			gap[i] = minf(gap[i], r.position.distance_to(p - Vector2(i % nx, i / nx) * EMPTY_STEP_M) - own_r)
	near.call(t.basin().get_center(), t.basin().size.x * 0.5)
	for tw: Dictionary in t.towns():
		near.call(tw["pos"], float(tw["radius"]))
	for ko: Dictionary in t.keep_outs():
		near.call(ko["pos"], 0.0)
	for o: Dictionary in out:
		near.call(Vector2((o["pos"] as Vector3).x, (o["pos"] as Vector3).z), 0.0)
	var filled := 0
	while out.size() < max_n:
		var worst := -1
		for i in nx * nz:
			if gap[i] > limit and (worst < 0 or gap[i] > gap[worst]):
				worst = i
		if worst < 0:
			break
		var p: Vector2 = at.call(worst)
		var set_down := false
		var no_kind := false
		for turn: Array in [[90.0, 1.0], [180.0, 1.0], [300.0, 1.0], [180.0, 0.7], [300.0, 0.7]]:      # [reach, how near its like it may stand, of repeat_m]
			key += 1
			var q := _near(t, p, 0.0, turn[0], key, world_seed)
			if not q.is_finite():
				continue
			_like_k = turn[1]                 # a wide land has few kinds of its own: rather a like one a good way off than nothing
			var poi := _pick(world_seed, t, Vector2(q.x, q.z), out, key, 40)
			if poi == "":                     # none of its own left that far from its like: one of a land that lies next to it
				for way in 8:
					var nb := t.biome(q.x + cos(TAU * way / 8.0) * 1000.0, q.z + sin(TAU * way / 8.0) * 1000.0)
					if poi == "" and nb != "" and nb != t.biome(q.x, q.z):
						poi = _pick(world_seed, t, Vector2(q.x, q.z), out, key, 40, nb)
			var ok := poi != "" and _spaced(Vector2(q.x, q.z), poi, out)
			_like_k = 1.0
			no_kind = no_kind or not ok
			if ok:
				out.append(_row(poi, q, "empty"))
				near.call(Vector2(q.x, q.z), 0.0)
				gap[worst] = minf(gap[worst], limit)          # as near as this ground allows
				filled += 1
				set_down = true
				break
		if not set_down:
			gap[worst] = 0.0
			var why := "empty_no_kind" if no_kind else "empty_no_ground"
			stats[why] = int(stats.get(why, 0)) + 1
	stats["filled"] = filled


## Each biome's own scenic places (WildPlaces.SCENIC), once in the country, on the open pages that lie in it. Called last, with the dens and grounds (`nests`: rows with a pos) in place, so that
## neither the roads' rhythm nor the dens lose their room (den_clear_m: how far a den keeps from any place). Returns the rows added (also appended to `out`).
func add_scenic(world_seed: int, t: CountryTerrain, out: Array, nests: Array, den_clear_m := 260.0) -> Array:
	var added: Array = []
	var lands := {}
	for pg: Rect2 in t.pages():
		for i in 16:                                       # four by four over the page
			var q := pg.position + pg.size * Vector2(0.125 + 0.25 * (i % 4), 0.125 + 0.25 * (i / 4))
			var bm := t.biome(q.x, q.y)
			if not lands.has(bm):
				lands[bm] = []
			(lands[bm] as Array).append(q)
	var names: Array = lands.keys()
	names.sort()
	var key := 500000
	var roads_v := WildCountryNests.Roads.new(t.roads())
	var stands := t.stands()
	for bm_v: Variant in names:
		var bm := String(bm_v)
		var at: Array = lands[bm_v]
		var fars: Array[float] = []
		for q: Vector2 in at:
			fars.append(roads_v.dist(q))
		for poi: String in scenic_of(bm):
			# A detour, not a secret: the spots about detour_m off a road first (one with a form: as far off as it is made out from the
			# road, through the gap the woods leave), each shifted a little by the seed.
			var want := float(_r("scenic_detour_m", 140.0))
			if ScenicStand.seen_m(poi) > 0.0:
				want = clampf(ScenicStand.seen_m(poi) * 0.75, 45.0, want)
			var ranked: Array = []
			for i in at.size():
				ranked.append([absf(fars[i] - want) + 120.0 * RealmRng.draw_f01(world_seed, RealmRng.hash_string(bm) & 0x7FFFFFFF, STREAM_PLACE, i, 3), i])
			ranked.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]) or (float(x[0]) == float(y[0]) and int(x[1]) < int(y[1])))
			if out.any(func(o: Dictionary) -> bool: return String(o["poi"]) == poi):
				continue
			var best := {}                                   # no spot without a fault: the one with the least (levels, climb, how far out of sight, hidden)
			var best_s := INF
			var tried := 0
			var seen := ScenicStand.seen_m(poi)
			var stood := false
			for round_k in at.size() * 3:                    # a small land may have no room at the first asking: other spots of it, then nearer to its neighbours
				if ((tried >= SCENIC_TRIES and best_s < SCENIC_FAIR) or round_k >= at.size()) and not best.is_empty():
					break
				var k := round_k % at.size()
				key += 1
				var q := _near(t, at[int(ranked[k][1])] as Vector2, 10.0, 90.0, key, world_seed, ScenicStand.radius_of(poi))
				if not q.is_finite() or t.biome(q.x, q.z) != bm:
					continue
				if not _apart(Vector2(q.x, q.z), SCENIC_APART_M if round_k < at.size() * 2 else SCENIC_APART_M * 0.5, out):
					continue
				if nests.any(func(n: Dictionary) -> bool: return Vector2((n["pos"] as Vector3).x - q.x, (n["pos"] as Vector3).z - q.z).length() < den_clear_m):
					continue
				if stands.any(func(o: Vector3) -> bool: return Vector2(o.x - q.x, o.y - q.z).length() < o.z + ScenicStand.radius_of(poi) + STANDS_CLEAR_M):
					continue
				var way := way_from(t, t.roads(), Vector2(q.x, q.z), seen, ScenicStand.tall_m(poi), stands)
				var to_road := (way["road"] as Vector2) - Vector2(q.x, q.z)
				var row := _row(poi, q, "scenic", {"yaw": atan2(to_road.x, to_road.y), "road": way["road"]})
				if seen > 0.0:
					tried += 1
					var rough := unevenness(t, Vector2(q.x, q.z), ScenicStand.radius_of(poi), LEVEL_M)
					var beyond := maxf(to_road.length() - seen, 0.0)
					if rough >= LEVEL_M or float(way["climb"]) > RIDE_SLOPE or beyond > 0.0 or bool(way["hidden"]) or bool(way["blocked"]):
						var score := rough + 14.0 * maxf(float(way["climb"]) - RIDE_SLOPE, 0.0) + (beyond + maxf(beyond - 200.0, 0.0)) / 16.0 + (3.0 if bool(way["hidden"]) else 0.0) + (3.0 if bool(way["blocked"]) else 0.0)
						row["climb"] = float(way["climb"])
						row["faults"] = "level %.1f, climb %.2f, %.0f m out of sight%s: %.1f" % [rough, float(way["climb"]), beyond, ", hidden" if bool(way["hidden"]) else (", something built on the way" if bool(way["blocked"]) else ""), score]
						if score < best_s:
							best_s = score
							best = row
						continue
				stood = true
				out.append(row)
				added.append(row)
				break
			if not stood and not best.is_empty():
				out.append(best)
				added.append(best)
	return added


## The stretch of road a place is best come to from: of the nearest road point and some others about as near, the one whose straight way
## a horse can climb and from which the land leaves the top of the thing in view. {road: Vector2, climb: metres a metre at the steepest,
## hidden: the land stands between (only asked within `seen` metres), blocked: something built (`stands`) is on the way}.
static func way_from(t: CountryTerrain, roads: Array, at: Vector2, seen: float, tall: float, stands: Array[Vector3] = []) -> Dictionary:
	var near := road_point(roads, at)
	var near_m := near.distance_to(at)
	var stops: Array[Vector2] = [near]
	var far := maxf(near_m * 1.35, minf(seen * 0.95, near_m + 60.0))
	for rd: Dictionary in roads:
		var pts: PackedVector2Array = rd["points"]
		for i in pts.size():
			if stops.size() >= WAY_STOPS:
				break
			var p := pts[i]
			if p.distance_to(at) <= far and not stops.any(func(o: Vector2) -> bool: return o.distance_to(p) < 24.0):
				stops.append(p)
	var best := {}
	var best_s := INF
	for road in stops:
		var w := look_up(t, at, road, seen, tall)
		w["blocked"] = stands.any(func(o: Vector3) -> bool:
			var c := Vector2(o.x, o.y)
			return Geometry2D.get_closest_point_to_segment(c, at, road).distance_to(c) < o.z + 2.0)
		var s := (3.0 if bool(w["blocked"]) else 0.0) + maxf(float(w["climb"]) - RIDE_SLOPE, 0.0) * 14.0 + (3.0 if bool(w["hidden"]) else 0.0) + road.distance_to(at) / 400.0
		if s < best_s:
			best_s = s
			best = w
		if best_s < 0.5:                                 # the nearest will do
			break
	return best


## One straight way from `road` to `at`, its ground read once every 2 m (not beyond 200 m from the place).
static func look_up(t: CountryTerrain, at: Vector2, road: Vector2, seen: float, tall: float) -> Dictionary:
	var m := road.distance_to(at)
	var n := clampi(int(m / 2.0), 1, 100)
	var xs := PackedFloat64Array()
	var zs := PackedFloat64Array()
	for i in n + 1:
		var p := at.move_toward(road, 2.0 * float(i))
		xs.append(p.x)
		zs.append(p.y)
	xs.append(road.x)
	zs.append(road.y)
	var hs := t.heights(xs, zs)
	hs[n + 1] = t.beside_road(road.x, road.y, hs[n + 1])
	for i in range(maxi(1, int((m - CUT_M) / 2.0)), n + 1):
		if 2.0 * float(i) <= m + 0.01:                    # the last steps go down into the road's cutting, or up its bank
			hs[i] = t.beside_road(xs[i], zs[i], hs[i])
	var climb := 0.0
	for i in n:
		climb = maxf(climb, absf(hs[i + 1] - hs[i]) / 2.0)
	var hidden := false
	if m <= seen:
		var top := hs[0] + maxf(tall * 0.8, 1.0)
		var eye := hs[n + 1] + 1.6
		for i in range(1, n):
			if hs[i] > lerpf(top, eye, 2.0 * float(i) / m) - VIEW_CLEAR_M:
				hidden = true
				break
	return {"road": road, "climb": climb, "hidden": hidden}


const STANDS_CLEAR_M := 14.0      # between a scenic place and anything built
const VIEW_CLEAR_M := 0.9         # the line of sight over the plan's ground: the ground itself has steps of half a metre, and banks along its roads
const CUT_SLOPE := 1.5             # a road's cutting rises so much a metre (measured: seven metres deep at (-966, 377) of seed 5)
const CUT_M := 14.0
const WAY_STOPS := 9             # road points looked at for one spot
const SCENIC_TRIES := 80         # spots looked at for one scenic place, those at the wished distance from a road first
const SCENIC_FAIR := 5.0         # ... and on through the whole land while the best of them has worse faults than this
const SCENIC_APART_M := 120.0    # from any other place at the least (each stands once, so no more is asked); half of it where a land is small
const LEVEL_M := 1.4             # a form stands on ground no rougher than this from edge to edge, where there is such
const RIDE_SLOPE := 0.36          # metres up a metre, over two: a horse refuses 36 degrees over her own length (data/ai/mounts.json max_climb_deg), and the ground has steps

