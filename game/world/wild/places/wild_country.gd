class_name WildCountry
extends RefCounted
## Cloud Y (owner's order 2026-12-22 item 2): the wild places of the wide country (REALM_REGION=1), beyond Belorgard's
## own page. Pure of a CountryTerrain and the seed: rows of the same shape as WildPlaces.plan, so ValleyPlaces offers
## them exactly as it offers the valley's (prompt, card, choices, found, pin, the road director's hooks).
##
## Where (wild_places.json `country`):
##   roads     along every region road (not the basin's), places at uneven gaps (road_gaps_m) of its length (the first at
##             road_first_m plus a seeded shift), beside the road (a roadside kind) or a little off it;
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
const DRAWS := 10                 # how many kinds of the deck are tried on a spot before it stays empty


## What the planner needs of the country. RegionTerrain reads the region's design (never a loaded page: the same
## answer whatever is streamed in); tests give their own.
class CountryTerrain extends WildPlaces.Terrain:
	func biome(_x: float, _z: float) -> String:
		return ""
	func roads() -> Array:                       # [{id, points: PackedVector2Array}] the country's own roads
		return []
	func towns() -> Array:                       # [{pos: Vector2, radius: float, hub: bool}]
		return []
	func keep_outs() -> Array:                   # [{pos, kind, id, gate, lane: Vector2 (a farmstead's gateway, its track's end on the lane)}]
		return []
	func playable() -> Rect2:
		return Rect2(-1000, -1000, 2000, 2000)
	func basin() -> Rect2:                       # Belorgard's own page (the valley's places are there)
		return Rect2(-256, -256, 512, 512)
	func pages() -> Array:                       # [Rect2] the country's open pages
		return []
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
	func road_edge(x: float, z: float) -> float:
		return (d.call(&"_query_road_info", x, z) as Vector2).x
	func river_edge(x: float, z: float) -> float:
		return (d.call(&"_query_river_info", x, z) as Vector2).x
	func building_clear(x: float, z: float) -> bool:
		return bool((d.call(&"sample_biome", x, z) as Dictionary).get("building_clear", true))
	func biome(x: float, z: float) -> String:
		return String(d.call(&"biome_at", x, z))
	func roads() -> Array:
		var out: Array = []
		var plan: Dictionary = d.get(&"plan")
		var spl: Dictionary = d.get(&"road_splines")
		for rd: Dictionary in plan.get("roads", []):
			if bool(rd.get("basin", false)) or not spl.has(String(rd["id"])):
				continue
			out.append({"id": String(rd["id"]), "points": spl[String(rd["id"])] as PackedVector2Array})
		return out
	func towns() -> Array:
		var out: Array = []
		for h: Dictionary in hamlet_places:
			out.append({"pos": h["pos"] as Vector2, "radius": float(h.get("radius_m", 50.0)), "hub": int(h.get("idx", -1)) == 0})
		return out
	func keep_outs() -> Array:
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


## Tests only: these kinds are the deck of every land.
static var only: Array = []

var wp: WildPlaces
var rules: Dictionary = {}
var _grounded := false
var _known: Dictionary = {}      # kinds Belorgard's own valley already has
var stats: Dictionary = {}       # what the last plan did: {roads_m, by_source, tried, ms}


func _init(p_wp: WildPlaces) -> void:
	wp = p_wp
	rules = wp.data.get("country", {})


func _r(k: String, def: Variant) -> Variant:
	return rules.get(k, def)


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
		if e.is_empty() or String(e.get("template", "")) in skip or _known.has(poi):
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


func _spaced(p: Vector2, poi: String, out: Array) -> bool:
	var sp := float(_r("spacing_m", 150.0))
	var rep := float(_r("repeat_m", 650.0))
	for o: Dictionary in out:
		var q := Vector2((o["pos"] as Vector3).x, (o["pos"] as Vector3).z)
		var d := p.distance_to(q)
		if d < sp or (String(o["poi"]) == poi and (d < rep or poi.begins_with(WildPlaces.SCENIC))):
			return false
	return true


## The kind for a spot: drawn by weight from the biome's deck, the first that is not too near its own kind.
func _pick(world_seed: int, t: CountryTerrain, at: Vector2, out: Array, key: int) -> String:
	var b := t.biome(at.x, at.y)
	var deck := deck_of(b if b != "" else String(_r("default_biome", "temperate_meadow")))
	if deck.is_empty():
		deck = deck_of(String(_r("default_biome", "temperate_meadow")))
	for n in 6:
		if deck.is_empty():
			return ""
		var ws: Array = []
		for dd: Dictionary in deck:
			ws.append(float(dd["w"]))
		var i := RealmRng.pick_weighted_index(ws, world_seed, ENTITY, STREAM_PLACE, key, n)
		var poi := String(deck[i]["poi"])
		if _spaced(at, poi, out):
			return poi
		deck.remove_at(i)
	return ""


## A kind of the land's deck that finds its own ground near `at`, laid and added to `out`. The reach is the kind's own.
func _settle(world_seed: int, t: CountryTerrain, at: Vector2, out: Array, key: int, how: String, extra := {}) -> bool:
	var b := t.biome(at.x, at.y)
	var deck := deck_of(b if b != "" else String(_r("default_biome", "temperate_meadow")))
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
		var g := t.ground_for(poi, at)
		if g.is_empty() or not _spaced(g["pos"], poi, out):
			continue
		var c: Vector2 = g["call"]
		out.append(_row(poi, Vector3(c.x, float(g["call_y"]), c.y), how, extra.merged({"ground": g})))
		t.took(g)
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
func _near(t: CountryTerrain, at: Vector2, r0: float, r1: float, key: int, world_seed: int) -> Vector3:
	var a0 := RealmRng.draw_f01(world_seed, ENTITY, STREAM_PLACE, key, 9) * TAU
	for k in 16:
		var a := a0 + float(k) * TAU * 0.381966
		var r := lerpf(r0, r1, float(k % 4) / 3.0)
		var q := at + Vector2(cos(a), sin(a)) * r
		stats["tried"] = int(stats.get("tried", 0)) + 1
		if t.road_edge(q.x, q.y) < float((_r("off_road_m", [8.0, 18.0]) as Array)[0]):
			continue
		if ground_ok(t, q.x, q.y) == "":
			return Vector3(q.x, t.height(q.x, q.y), q.y)
	return Vector3.INF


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


## `known`: the rows of Belorgard's own valley; a kind that stands there is not drawn again out here.
func plan(world_seed: int, t: CountryTerrain, known: Array = []) -> Array:
	_known.clear()
	for k_v: Variant in known:
		_known[String((k_v as Dictionary).get("poi", ""))] = true
	var t0 := Time.get_ticks_usec()
	stats = {"roads_m": 0.0, "by_source": {}, "tried": 0}
	_grounded = t.grounded()
	var out: Array = []
	var max_n := int(_r("max_places", 40))
	# the farmstead (and any later site of the kind): its own small act, first so nothing crowds it
	for k: Dictionary in t.keep_outs():
		if String(k["kind"]) == "farmstead" and wp.places.has(FARM_POI):
			var c: Vector2 = k["pos"]                 # called from the lane, where its track meets the road
			var g: Vector2 = k.get("lane", c) if k.get("lane", c) is Vector2 else c
			var p := g if g.distance_to(c) > 0.5 else c
			out.append(_row(FARM_POI, Vector3(p.x, t.height(p.x, p.y), p.y), "site", {"site_id": String(k["id"])}))
	# along the roads
	var step := mean_gap_m()
	var key := 0
	for rd: Dictionary in t.roads():
		var pts: PackedVector2Array = rd["points"]
		var along := 0.0
		var next := float(_r("road_first_m", 120.0)) + RealmRng.draw_f01(world_seed, RealmRng.hash_string(String(rd["id"])) & 0x7FFFFFFF, STREAM_PLACE, 1) * step * 0.5
		for i in range(1, pts.size()):
			var a := pts[i - 1]
			var b := pts[i]
			var seg := a.distance_to(b)
			stats["roads_m"] = float(stats["roads_m"]) + seg
			while seg > 0.01 and along + seg >= next and out.size() < max_n:
				var at := a.lerp(b, (next - along) / seg)
				key += 1
				next += _gap(world_seed, key)
				if ground_ok(t, at.x, at.y) in ["edge", "basin", "town", "keep_out"]:
					continue
				if _grounded:
					_settle(world_seed, t, at, out, key, "road", {"road": String(rd["id"])})
					continue
				var poi := _pick(world_seed, t, at, out, key)
				if poi == "":
					continue
				var q := _beside(t, poi, at, (b - a).normalized(), key, world_seed)
				if q.is_finite() and _spaced(Vector2(q.x, q.z), poi, out):
					out.append(_row(poi, q, "road", {"road": String(rd["id"])}))
			along += seg
	# round the outlying hamlets
	var ring: Array = _r("hamlet_ring_m", [70.0, 120.0])
	for tw: Dictionary in t.towns():
		if bool(tw.get("hub", false)) or out.size() >= max_n:
			continue
		key += 1
		var c: Vector2 = tw["pos"]
		var r0 := float(tw["radius"]) + float(ring[0])
		var q := _near(t, c, r0, float(tw["radius"]) + float(ring[1]), key, world_seed)
		if not q.is_finite():
			continue
		if _grounded:
			_settle(world_seed, t, Vector2(q.x, q.z), out, key, "hamlet")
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
		var q := _near(t, mid, 40.0, float(_r("page_reach_m", 200.0)), key, world_seed)
		if not q.is_finite():
			continue
		if _grounded:
			_settle(world_seed, t, Vector2(q.x, q.z), out, key, "page")
			continue
		var poi := _pick(world_seed, t, Vector2(q.x, q.z), out, key)
		if poi != "" and _spaced(Vector2(q.x, q.z), poi, out):
			out.append(_row(poi, q, "page"))
	for o: Dictionary in out:
		var hw := String(o["how"])
		(stats["by_source"] as Dictionary)[hw] = int((stats["by_source"] as Dictionary).get(hw, 0)) + 1
	stats["ms"] = float(Time.get_ticks_usec() - t0) / 1000.0
	return out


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
	var roads_v := t.roads()
	for bm_v: Variant in names:
		var bm := String(bm_v)
		var at: Array = lands[bm_v]
		# A detour, not a secret: the spots about detour_m off a road first, each shifted a little by the seed.
		var want := float(_r("scenic_detour_m", 140.0))
		var ranked: Array = []
		for i in at.size():
			var far := WildCountryNests.road_dist(roads_v, at[i] as Vector2)
			ranked.append([absf(far - want) + 120.0 * RealmRng.draw_f01(world_seed, RealmRng.hash_string(bm) & 0x7FFFFFFF, STREAM_PLACE, i, 3), i])
		ranked.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]) or (float(x[0]) == float(y[0]) and int(x[1]) < int(y[1])))
		for poi: String in scenic_of(bm):
			if out.any(func(o: Dictionary) -> bool: return String(o["poi"]) == poi):
				continue
			for k in at.size():
				key += 1
				var q := _near(t, at[int(ranked[k][1])] as Vector2, 10.0, 90.0, key, world_seed)
				if not q.is_finite() or t.biome(q.x, q.z) != bm or not _spaced(Vector2(q.x, q.z), poi, out):
					continue
				if nests.any(func(n: Dictionary) -> bool: return Vector2((n["pos"] as Vector3).x - q.x, (n["pos"] as Vector3).z - q.z).length() < den_clear_m):
					continue
				var row := _row(poi, q, "scenic")
				out.append(row)
				added.append(row)
				break
	return added
