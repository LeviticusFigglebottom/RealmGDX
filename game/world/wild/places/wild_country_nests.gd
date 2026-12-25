class_name WildCountryNests
extends RefCounted
## Cloud Y: the dens, nests and hunting grounds of the wide country (REALM_REGION=1), beyond Belorgard's own page.
## Pure of a WildCountry.CountryTerrain and the seed, as WildCountry is. What it returns are WildNests records (kind,
## capacity, growth_r, words...) with a place to stand, so they live, are hunted, cleared and resettled by the same
## rules as the basin's five (data/surfacing/wild_nests.json `country`).
##
## How many    count = [lo, hi], drawn by the seed: a small fixed set, never one a page.
## Where       off_road_m from a region road's edge: near enough to be come upon, never on the road, and with no rise
##             between it and the road (seen_from_road, by WildSight: a den no one can see is never found); those
##             the roads have no room for stand out in the pages' middles (page_reach_m), for whoever leaves them. Never where WildCountry would
##             not put a place (town, basin, dungeon mouth, water, pad, slope, edge), further from towns
##             (town_extra_m), apart_m from each other, place_clear_m from a country place, lair_clear_m from a live
##             lair of the open country (WildMonsters).
## What        a kind whose species lives in that biome (data/monsters/species.json habitat / suggest_biomes for a
##             nest; data/biomes/<biome>.json fauna for a ground) and whose `fit` the ground has (waterside, high).
##             Each kind and each species at most once a country, per_biome_max to a biome, kind_max nests and grounds. Two kinds
##             of one beast (`like`: the great boars and the wild ones) count as one.
## Its id is `country_<kind>`, not its position: what a save knows of it holds if a planner rule moves it a little.

const STREAM_PLACE := RealmRng.STREAM_WG_LAIRS
const ENTITY := 0x574E54          # "WNT": the country's nests' draws
const SOURCE := "country"
const ID_PREFIX := "country_"
const BEND_M := 6.0               # a road's bends: how much nearer than the polyline's own point the band may come

var wc: WildCountry
var rules: Dictionary = {}
var kinds: Array[Dictionary] = []   # {id, kind: nest | ground, rec, at: {biome: weight}}
var stats: Dictionary = {}          # what the last plan did: {want, by_kind, tried, relaxed, ms}


func _init(p_wc: WildCountry, p_data: Dictionary = {}) -> void:
	var zzt := Time.get_ticks_usec()
	wc = p_wc
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd _init:35")
	rules = (p_data if not p_data.is_empty() else WildNests.load_data()).get("country", {})
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd _init:36")
	for list: String in ["nests", "grounds"]:
		for r_v: Variant in rules.get(list, []):
			var rec: Dictionary = r_v
			var kind := "nest" if list == "nests" else "ground"
			kinds.append({"id": String(rec["id"]), "kind": kind, "rec": rec, "at": biomes_of(rec, kind)})


func _r(k: String, def: Variant) -> Variant:
	var zzt := Time.get_ticks_usec()
	return rules.get(k, def)


## Where a kind may live: {biome: weight}, read from the species and the biomes, never written twice.
static func biomes_of(rec: Dictionary, kind: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd biomes_of:50")
	var only: Array = rec.get("biomes", [])        # the kind's words fit these only ([] = wherever it lives)
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd biomes_of:51")
	if kind == "nest":
		var sp: Dictionary = (WildPlaces.load_json("monsters/species.json").get("species", {}) as Dictionary).get(String(rec.get("species", "")), {})
		for field: String in ["habitat", "suggest_biomes"]:
			for b: Variant in (sp.get(field, {}) as Dictionary).keys():
				if only.is_empty() or String(b) in only:
					out[String(b)] = maxf(float(out.get(String(b), 0.0)), float(sp[field][b]))
		return out
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd biomes_of:58")
	var animals: Array = rec.get("fauna", [])
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd biomes_of:59")
	for e: Dictionary in WildPlaces.load_json("biomes/_index.json").get("biomes", []):
		var bid := String(e.get("id", ""))
		if not only.is_empty() and not (bid in only):
			continue
		var fauna: Dictionary = WildPlaces.load_json("biomes/%s.json" % bid).get("fauna", {})
		for row: String in ["game", "birds", "critters"]:
			for a: Variant in fauna.get(row, []):
				if String(a) in animals:
					out[bid] = 2.0
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd biomes_of:68")
	return out


## Metres from (x, z) to the nearest region road's edge (the design's own query answers only within a few metres).
static func road_dist(roads: Array, p: Vector2, half_w := 3.0) -> float:
	var zzt := Time.get_ticks_usec()
	var best := INF
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd road_dist:74")
	for rd: Dictionary in roads:
		var pts: PackedVector2Array = rd["points"]
		for i in range(1, pts.size()):
			var a := pts[i - 1]
			var b := pts[i]
			if minf(a.x, b.x) - best > p.x or maxf(a.x, b.x) + best < p.x or minf(a.y, b.y) - best > p.y or maxf(a.y, b.y) + best < p.y:
				continue
			best = minf(best, Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p))
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd road_dist:82")
	return best - half_w


## `road_dist` for many points of one country, the same number to the bit: the roads' segments by squares of CELL_M, looked through
## from the point's own square outwards until nothing nearer can come. A wide country has some forty kilometres of road.
class Roads extends RefCounted:
	const CELL_M := 128.0
	var _cells := {}                              # Vector2i -> Array of [a, b]
	var _lo := Vector2i.ZERO
	var _hi := Vector2i.ZERO

	func _init(roads: Array) -> void:
		for rd: Dictionary in roads:
			var pts: PackedVector2Array = rd["points"]
			for i in range(1, pts.size()):
				var seg := [pts[i - 1], pts[i]]
				var from := Vector2i((pts[i - 1].min(pts[i]) / CELL_M).floor())
				var to := Vector2i((pts[i - 1].max(pts[i]) / CELL_M).floor())
				for cz in range(from.y, to.y + 1):
					for cx in range(from.x, to.x + 1):
						var c := Vector2i(cx, cz)
						if _cells.is_empty():
							_lo = c
							_hi = c
						_lo = _lo.min(c)
						_hi = _hi.max(c)
						(_cells.get_or_add(c, []) as Array).append(seg)

	func dist(p: Vector2, half_w := 3.0) -> float:
		var best := INF
		if _cells.is_empty():
			return best
		var at := Vector2i((p / CELL_M).floor())
		var last := maxi(maxi(absi(at.x - _lo.x), absi(at.x - _hi.x)), maxi(absi(at.y - _lo.y), absi(at.y - _hi.y)))
		for ring in last + 1:
			if best <= float(ring - 1) * CELL_M:      # the squares of this ring begin at least that far off
				break
			for cz in range(at.y - ring, at.y + ring + 1):
				var step := 1 if absi(cz - at.y) == ring else maxi(ring * 2, 1)
				for cx in range(at.x - ring, at.x + ring + 1, step):
					for seg: Array in _cells.get(Vector2i(cx, cz), []):
						best = minf(best, Geometry2D.get_closest_point_to_segment(p, seg[0], seg[1]).distance_to(p))
		return best - half_w


## Does the ground have what the kind asks for?
func fits(t: WildCountry.CountryTerrain, fit: String, p: Vector2) -> bool:
	var zzt := Time.get_ticks_usec()
	match fit:
		"waterside":
			return t.river_edge(p.x, p.y) <= float(_r("waterside_m", 34.0))
		"high":
			var sum := 0.0
			for k in 8:
				var a := TAU * float(k) / 8.0
				sum += t.height(p.x + cos(a) * 40.0, p.y + sin(a) * 40.0)
			return t.height(p.x, p.y) - sum / 8.0 >= float(_r("high_m", 0.8))
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd fits:138")
	return true


## The beast of a kind, for "each at most once".
static func beast_of(rec: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return String(rec.get("like", rec.get("species", rec.get("animal", ""))))


## Why (x, z) may not hold a den or a ground ("" = it may). `road`: metres to the nearest road's edge.
func spot_fault(t: WildCountry.CountryTerrain, p: Vector2, road: float, places: Array, rows: Array) -> String:
	var zzt := Time.get_ticks_usec()
	var why := crowd_fault(p, places, rows)
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd spot_fault:149")
	return why if why != "" else ground_fault(t, p, road)


## What already stands too near.
func crowd_fault(p: Vector2, places: Array, rows: Array) -> String:
	var zzt := Time.get_ticks_usec()
	for r: Dictionary in rows:
		if p.distance_to(Vector2((r["pos"] as Vector3).x, (r["pos"] as Vector3).z)) < float(_r("apart_m", 380.0)):
			return "crowded"
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd crowd_fault:157")
	for r: Dictionary in places:
		if p.distance_to(Vector2((r["pos"] as Vector3).x, (r["pos"] as Vector3).z)) < float(_r("place_clear_m", 80.0)):
			return "place"
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd crowd_fault:160")
	return ""


## What the land itself says; the same whatever else is planned.
func ground_fault(t: WildCountry.CountryTerrain, p: Vector2, road: float) -> String:
	var zzt := Time.get_ticks_usec()
	if road < float((_r("off_road_m", [25.0, 45.0]) as Array)[0]):
		return "road"
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd ground_fault:167")
	for tw: Dictionary in t.towns():
		if p.distance_to(tw["pos"] as Vector2) < float(tw["radius"]) + float(wc.rules.get("town_clear_m", 70.0)) + float(_r("town_extra_m", 60.0)):
			return "town"
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd ground_fault:170")
	var why := wc.ground_ok(t, p.x, p.y)
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd ground_fault:171")
	if why != "":
		return why
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd ground_fault:173")
	return "lair" if t.lair_dist(p) < float(_r("lair_clear_m", 60.0)) else ""


## Can a rider at `from` on the road see a den's post at p over the ground between?
func seen_from(t: WildCountry.CountryTerrain, from: Vector2, p: Vector2) -> bool:
	var zzt := Time.get_ticks_usec()
	var sight: Dictionary = (wc.wp.valley.get("sight", {}) as Dictionary).duplicate()
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd seen_from:179")
	sight["sight_m"] = 200.0
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd seen_from:180")
	var eye := Vector3(from.x, t.height(from.x, from.y) + float(sight.get("eye_h", 1.6)), from.y)
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd seen_from:181")
	return bool(WildSight.sees(eye, Vector3.ZERO, Vector3(p.x, t.height(p.x, p.y), p.y), Callable(t, &"height"), sight)["seen"])


## The kinds that may stand at p now: not used, its species not used, its cap not reached, its ground there.
func _deck(t: WildCountry.CountryTerrain, p: Vector2, biome: String, want: String, rows: Array) -> Array:
	var zzt := Time.get_ticks_usec()
	var used := {}
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd _deck:187")
	var n := {"nest": 0, "ground": 0}
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd _deck:188")
	var here := 0
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd _deck:189")
	for r: Dictionary in rows:
		var rec: Dictionary = r["rec"]
		used[String(r["kind_id"])] = true
		used["beast:" + beast_of(rec)] = true
		n[String(r["kind"])] = int(n[String(r["kind"])]) + 1
		if String(r["biome"]) == biome:
			here += 1
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd _deck:196")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd _deck:197")
	if here >= int(_r("per_biome_max", 2)):
		return out
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd _deck:199")
	for k: Dictionary in kinds:
		var rec: Dictionary = k["rec"]
		if (want != "" and String(k["kind"]) != want) or not (k["at"] as Dictionary).has(biome) or used.has(String(k["id"])) \
				or used.has("beast:" + beast_of(rec)) or int(n[String(k["kind"])]) >= int(_r("kind_max", 4)):
			continue
		if fits(t, String(rec.get("fit", "")), p):
			out.append(k)
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd _deck:206")
	return out


## Beside the roads: [{p, key}] every road_step_m along each, both sides, a drawn way off.
func _road_spots(world_seed: int, t: WildCountry.CountryTerrain) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd _road_spots:212")
	var band: Array = _r("off_road_m", [25.0, 45.0])
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd _road_spots:213")
	var step := maxf(4.0, float(_r("road_step_m", 24.0)))
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd _road_spots:214")
	for rd: Dictionary in t.roads():
		var pts: PackedVector2Array = rd["points"]
		var rk := RealmRng.hash_string(String(rd["id"])) & 0x3FFFFF
		var along := 0.0
		var next := step
		var n := 0
		for i in range(1, pts.size()):
			var seg := pts[i - 1].distance_to(pts[i])
			while seg > 0.01 and along + seg >= next:
				var at := pts[i - 1].lerp(pts[i], (next - along) / seg)
				var dir := (pts[i] - pts[i - 1]) / seg
				next += step
				n += 1
				for s: int in 2:
					var key := (rk << 12) + n * 2 + s
					var off := 3.0 + lerpf(float(band[0]) + 1.0, float(band[1]) - 1.0, RealmRng.draw_f01(world_seed, ENTITY, STREAM_PLACE, key, 1))
					out.append({"p": at + Vector2(-dir.y, dir.x) * off * (1.0 if s == 0 else -1.0), "key": key, "how": "road", "from": at})
			along += seg
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd _road_spots:232")
	return out


## Out in the country's pages, away from the roads: for those the roads have no room for.
func _page_spots(world_seed: int, t: WildCountry.CountryTerrain) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd _page_spots:238")
	var n := 0
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd _page_spots:239")
	for pg: Rect2 in t.pages():
		n += 1
		for k in 12:
			var key := (0x7A6E << 12) + n * 16 + k
			var a := RealmRng.draw_f01(world_seed, ENTITY, STREAM_PLACE, key, 1) * TAU
			var r := RealmRng.draw_f01(world_seed, ENTITY, STREAM_PLACE, key, 2) * float(_r("page_reach_m", 200.0))
			out.append({"p": pg.get_center() + Vector2(cos(a), sin(a)) * r, "key": key, "how": "page"})
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd _page_spots:246")
	return out


## The country's dens and grounds: [{id, kind, kind_id, pos, biome, how, road_m, from, rec}], rec ready
## for WildNests, `from` the road point it is seen from.
## `places`: WildCountry's rows (kept clear of).
func plan(world_seed: int, t: WildCountry.CountryTerrain, places: Array) -> Array:
	var zzt := Time.get_ticks_usec()
	var t0 := Time.get_ticks_usec()
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd plan:254")
	rules = rules.merged(t.wide_dens(), true)      # a wide country has more
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd plan:255")
	var count: Array = _r("count", [4, 7])
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd plan:256")
	var want := RealmRng.draw_int_range(world_seed, ENTITY, STREAM_PLACE, 1, 0, int(count[0]), int(count[1]))
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd plan:257")
	stats = {"want": want, "tried": 0, "by_how": {}, "ms": 0.0}
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd plan:258")
	var rows: Array = []
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd plan:259")
	if kinds.is_empty():
		return rows
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd plan:261")
	var roads := Roads.new(t.roads())
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd plan:262")
	var turn := "nest" if RealmRng.draw_f01(world_seed, ENTITY, STREAM_PLACE, 2) < 0.5 else "ground"
	# First by the roads, nests and grounds by turns; then whichever kind fits there; then out in the pages.
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd plan:264")
	var by_road := _in_order(world_seed, _road_spots(world_seed, t))
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd plan:265")
	for pass_no in 3:
		if rows.size() >= want:
			break
		for s: Dictionary in (by_road if pass_no < 2 else _in_order(world_seed, _page_spots(world_seed, t))):
			if rows.size() >= want:
				break
			var p: Vector2 = s["p"]
			if s.has("no") or crowd_fault(p, places, rows) != "":
				continue
			if not s.has("biome"):                     # the land's own answer, asked once a spot
				stats["tried"] = int(stats["tried"]) + 1
				s["biome"] = t.biome(p.x, p.y)
				s["road"] = roads.dist(p)
				if ground_fault(t, p, float(s["road"])) != "" \
						or String(s["how"]) == "road" and float(s["road"]) > float((_r("off_road_m", [25.0, 45.0]) as Array)[1]) + BEND_M \
						or s.has("from") and bool(_r("seen_from_road", true)) and not seen_from(t, s["from"], p):
					s["no"] = true
					continue
			var biome := String(s["biome"])
			var deck := _deck(t, p, biome, turn if pass_no == 0 else "", rows)
			if deck.is_empty():
				continue
			var ws: Array = []
			for k: Dictionary in deck:
				ws.append(float((k["at"] as Dictionary)[biome]))
			var k: Dictionary = deck[RealmRng.pick_weighted_index(ws, world_seed, ENTITY, STREAM_PLACE, int(s["key"]), 4)]
			var row := _row(k, Vector3(p.x, t.height(p.x, p.y), p.y), biome, String(s["how"]), float(s["road"]))
			row["from"] = s.get("from", p)
			rows.append(row)
			(stats["by_how"] as Dictionary)[String(s["how"])] = int((stats["by_how"] as Dictionary).get(String(s["how"]), 0)) + 1
			turn = "ground" if turn == "nest" else "nest"
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd plan:296")
	stats["ms"] = float(Time.get_ticks_usec() - t0) / 1000.0
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd plan:297")
	return rows


## The spots in the seed's own order.
static func _in_order(world_seed: int, spots: Array) -> Array:
	var zzt := Time.get_ticks_usec()
	for s: Dictionary in spots:
		s["o"] = RealmRng.draw_f01(world_seed, ENTITY, STREAM_PLACE, int(s["key"]), 3)
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd _in_order:304")
	spots.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["o"]) < float(b["o"]) or (float(a["o"]) == float(b["o"]) and int(a["key"]) < int(b["key"])))
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd _in_order:306")
	return spots


## What a journey keeps of its rows: which kind lies where. Their records (numbers, words) are the data's.
static func to_keep(rows: Array) -> Array:
	var zzt := Time.get_ticks_usec()
	return rows.map(func(r: Dictionary) -> Dictionary:
		var o := r.duplicate()
		o.erase("rec")
		return o)


## The rows again. A kind the data no longer has is left out.
func from_kept(list: Array) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd from_kept:320")
	for r: Dictionary in list:
		for k: Dictionary in kinds:
			if String(k["id"]) == String(r["kind_id"]) and String(k["kind"]) == String(r["kind"]):
				var row := _row(k, r["pos"], String(r["biome"]), String(r["how"]), float(r["road_m"]))
				row["from"] = r["from"]
				for k2: String in ["bare", "lay"]:
					if r.has(k2):
						row[k2] = r[k2]
				out.append(row)
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd from_kept:329")
	return out


static func _row(k: Dictionary, at: Vector3, biome: String, how: String, road: float) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rec: Dictionary = (k["rec"] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd _row:334")
	rec["id"] = ID_PREFIX + String(k["id"])
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd _row:335")
	rec["kind"] = String(k["kind"])
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd _row:336")
	rec["source"] = SOURCE
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd _row:337")
	rec["biome"] = biome
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd _row:338")
	rec["fight"] = "card"                              # only the basin's wolves are a live pack
	zzt = LoadTrace.zz(zzt, "wild_country_nests.gd _row:339")
	return {"id": String(rec["id"]), "kind": String(k["kind"]), "kind_id": String(k["id"]), "pos": at, "biome": biome, "how": how, "road_m": road, "rec": rec}
