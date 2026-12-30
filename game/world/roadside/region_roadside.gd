class_name RegionRoadside
extends RefCounted
## Roadside life between the places of the paged region (docs/cloud/l/ROADSIDE.md): milestones on the highroads in
## their kingdom's style, a fingerpost at every fork naming the next places along each road with their distance,
## wayside graves (from the Chronicle's deaths when a journey has them) and travellers' cairns, broken-down and resting
## carts; and the roster of travellers (RoadsideTravellers) that walk the same roads.
##
## The plan (`setup`) is a pure function of the region plan, the design's ground, the world seed, the data
## (data/themes/fantasy/lands/roadside.json, data/cultures/<id>.json) and the Chronicle facts it is given: the same
## inputs give the same items on every machine (`digest`). Every draw is RealmRng's. Items are world data, made once
## when the region opens; a block's items are built on that block's worker (`build_block`, one call from
## RegionPager._block_task) as one merged mesh, one static body and upright labels, and freed with the block.
##
## An item: {id, kind ("milestone" | "signpost" | "grave" | "cairn" | "cart"), pos: Vector2, face: Vector2 (unit,
## from the item toward the road: its +Z), road, s (m along the plan road from its `from` node), culture, realm,
## prefab (props key), radius, text, arms: [{dir: Vector2, place, ref, dist_m, text}], epitaph, form, source}.
## The kingdom of a stretch of road is the place nearest it along the roads (the hub or a hamlet); its culture styles
## the milestones and graves there.

const DATA_REL := "lands/roadside.json"   # under the active theme (ThemeData)
const Props := preload("res://world/roadside/roadside_props.gd")
const Travellers := preload("res://world/roadside/roadside_travellers.gd")
const Kit := preload("res://world/grammar/voxel_mesh_kit.gd")
const HALF_B := 256.0
const ENT := 0x52D000                    # RealmRng entity base of the roadside's draws (+ road index * 64)
const STREAM := RealmRng.STREAM_CNT_BIOME_POI
const K_MILE := 1
const K_GRAVE := 2
const K_CAIRN := 3
const K_CART := 4
const K_CHRON := 5
const K_SIGN := 6

var design: RegionDesign = null
var seed_val := 1
var rules := {}
var facts := {}                          # {hub_culture, realms: {sid: {name, color}}, settlements: {sid: {realm}}, deaths: [...]}
var items: Array = []
var places := {}                         # node id -> {name, culture, realm, pos, hamlet}
var adj := {}                            # node id -> [[road id, other node id, length m]] (region roads and the basin's gate roads)
var road_poly := {}                      # region road id -> PackedVector2Array (plan points, from `from` to `to`)
var road_cum := {}                       # road id -> PackedFloat64Array of arc length at each point
var road_rec := {}                       # road id -> plan road
var node_pos := {}                       # node id -> Vector2
var dist_from := {}                      # place node id -> {node id: m}
var names: RegionNames = null
var travellers = null                    # RoadsideTravellers
var kit = null                           # RoadsideProps: prefabs, shared by the block tasks
var plan_ms := 0.0
var _culture_cache := {}
var _bucket := {}                        # Vector2i(16 m cell) -> [item index]: the spacing test


## `p_facts`: from `facts_from(chronicle, plan)` plus {hub_culture}; {} plans from the seed alone.
func setup(p_design: RegionDesign, p_seed: int, p_facts: Dictionary = {}) -> void:
	var t0 := Time.get_ticks_usec()
	design = p_design
	seed_val = p_seed
	facts = p_facts
	var raw: Variant = ThemeData.load_json(DATA_REL)
	rules = raw if raw is Dictionary else {}
	kit = Props.new(rules.get("palette", {}))
	items = []
	_bucket = {}
	_graph()
	_places()
	_milestones()
	_signposts()
	_chronicle_graves()
	_scatter()
	travellers = Travellers.new()
	travellers.setup(self)
	plan_ms = (Time.get_ticks_usec() - t0) / 1000.0


## SHA-256 prefix of every item and the travellers' roster: the same seed and plan give the same digest.
func digest() -> String:
	var c := HashingContext.new()
	c.start(HashingContext.HASH_SHA256)
	c.update(var_to_bytes(items))
	if travellers != null:
		c.update(var_to_bytes(travellers.roster))
	return c.finish().hex_encode().substr(0, 16)


func count(kind: String) -> int:
	var n := 0
	for it: Dictionary in items:
		if String(it["kind"]) == kind:
			n += 1
	return n


# ------------------------------------------------------------------ Chronicle facts

## What RegionPager.prepare hands the roadside for a journey (`p_settle["roadside"]`): the Chronicle's facts and the
## hub's culture.
static func journey_facts(session: Object, plan: Dictionary, hub_culture: String) -> Dictionary:
	var ch: Object = null
	if session != null:
		var c: Variant = session.get("chronicle")
		ch = c if c is Object else null
	var out := facts_from(ch, plan)
	out["hub_culture"] = hub_culture
	return out

## What the roadside reads of a journey's Chronicle: each plan settlement's realm (name and colour), and the deaths
## at those settlements whose kinds the data names, newest first. {} without a Chronicle.
static func facts_from(chronicle: Object, plan: Dictionary) -> Dictionary:
	var out := {"realms": {}, "settlements": {}, "deaths": []}
	if chronicle == null or not chronicle.has_method(&"get_settlements"):
		return out
	var raw: Variant = ThemeData.load_json(DATA_REL)
	var r: Dictionary = raw if raw is Dictionary else {}
	var want := {}
	for i: Variant in (plan.get("inputs", {}) as Dictionary).get("settlement_ids", []):
		want[int(i)] = true
	for st: Variant in chronicle.call(&"get_settlements"):
		if st is Dictionary and want.has(int((st as Dictionary).get("id", 0))):
			out["settlements"][int(st["id"])] = {"realm": int((st as Dictionary).get("owner", 0))}
	if chronicle.has_method(&"get_realms"):
		for rl: Variant in chronicle.call(&"get_realms"):
			if rl is Dictionary:
				out["realms"][int(rl["id"])] = {"name": String((rl as Dictionary).get("name", "")), "color": (rl as Dictionary).get("color", Color.WHITE)}
	if chronicle.has_method(&"events_since"):
		var kinds := {}
		for k: Variant in (r.get("graves", {}) as Dictionary).get("event_kinds", []):
			kinds[int(k)] = true
		var deaths: Array = []
		for ev: Variant in chronicle.call(&"events_since", 0, 0.0, false):
			if ev is Dictionary and kinds.has(int(ev.get("kind", 0))) and want.has(int(ev.get("place", 0))):
				deaths.append({"id": int(ev["id"]), "tick": int(ev.get("tick", 0)), "place": int(ev["place"]),
					"text": String(ev.get("text", "")), "date": String(ev.get("date", "")), "kind": int(ev["kind"])})
		deaths.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["tick"]) > int(b["tick"]) or (int(a["tick"]) == int(b["tick"]) and int(a["id"]) < int(b["id"])))
		var cap := int((r.get("graves", {}) as Dictionary).get("chronicle_max", 6))
		out["deaths"] = deaths.slice(0, cap * 4)
	return out


# ------------------------------------------------------------------ the road graph and the places

func _graph() -> void:
	adj = {}
	road_poly = {}
	road_cum = {}
	road_rec = {}
	node_pos = {}
	for nd: Dictionary in design.plan["nodes"]:
		node_pos[String(nd["id"])] = nd["pos"]
		adj[String(nd["id"])] = []
	for rd: Dictionary in design.plan["roads"]:
		var a := String(rd["from"])
		var b := String(rd["to"])
		if a == "" or b == "" or not adj.has(a) or not adj.has(b):
			continue
		var id := String(rd["id"])
		var l := float(rd["length_m"])
		(adj[a] as Array).append([id, b, l])
		(adj[b] as Array).append([id, a, l])
		if bool(rd["basin"]):
			continue
		road_rec[id] = rd
		var poly: PackedVector2Array = rd["points"]
		road_poly[id] = poly
		var cum := PackedFloat64Array()
		cum.resize(poly.size())
		for q in range(1, poly.size()):
			cum[q] = cum[q - 1] + float(poly[q].distance_to(poly[q - 1]))
		road_cum[id] = cum


## Shortest road distance from `from` to every node: {node: m}; with `first`, {node: road id of the first step}.
func dijkstra(from: String, first := {}) -> Dictionary:
	var dist := {from: 0.0}
	var done := {}
	var ids: Array = adj.keys()
	ids.sort()
	while true:
		var best := ""
		var bd := INF
		for n: String in ids:
			if dist.has(n) and not done.has(n) and float(dist[n]) < bd:
				bd = float(dist[n])
				best = n
		if best == "":
			break
		done[best] = true
		for e: Array in adj[best]:
			var nb := String(e[1])
			var nd := bd + float(e[2])
			if not dist.has(nb) or nd < float(dist[nb]) - 0.0001:
				dist[nb] = nd
				first[nb] = String(e[0]) if best == from else String(first.get(best, ""))
	return dist


func _places() -> void:
	places = {}
	dist_from = {}
	var hs: Array = []
	for h: Dictionary in design.plan["hamlets"]:
		if not bool(h.get("hub", false)):
			hs.append({"pos": RegionPlaces.hamlet_pos(h), "radius_m": float(h.get("radius_m", 0.0)), "name": String(h.get("name", ""))})
	names = RegionNames.new()
	names.setup(design, seed_val, hs)
	var k := 0
	for h: Dictionary in design.plan["hamlets"]:
		var nid := String(h["node"])
		var sid := int(h.get("settlement_id", 0))
		var cul := ""
		var nm := ""
		if bool(h.get("hub", false)):
			nm = ValleyMap.HOME_NAME
			cul = String(facts.get("hub_culture", ""))
		else:
			nm = String(names.places[k]["name"])
			k += 1
			for rec: Dictionary in design.settlement_recs:
				if String(rec.get("hamlet_id", "")) == String(h["id"]):
					cul = String(rec.get("culture", ""))
			if cul == "":
				cul = String(h.get("culture", ""))
		if cul == "" or not (rules.get("cultures", {}) as Dictionary).has(cul):
			cul = String(rules.get("default_culture", "hearthfolk"))
		var realm := ""
		var sf: Dictionary = (facts.get("settlements", {}) as Dictionary).get(sid, {})
		if not sf.is_empty():
			realm = String(((facts.get("realms", {}) as Dictionary).get(int(sf.get("realm", 0)), {}) as Dictionary).get("name", ""))
		places[nid] = {"name": nm, "culture": cul, "realm": realm, "pos": h["pos"], "hamlet": String(h["id"]),
			"settlement_id": sid, "radius": float(h.get("radius_m", 0.0))}
		dist_from[nid] = dijkstra(nid)


## The place (node id) nearest a point `s` m along region road `id` by road, and its distance.
func kingdom_at(id: String, s: float) -> Array:
	var rd: Dictionary = road_rec[id]
	var a := String(rd["from"])
	var b := String(rd["to"])
	var l := float(rd["length_m"])
	var best := ""
	var bd := INF
	var keys: Array = places.keys()
	keys.sort()
	for p: String in keys:
		var dm: Dictionary = dist_from[p]
		var d := minf(float(dm.get(a, INF)) + s, float(dm.get(b, INF)) + maxf(l - s, 0.0))
		if d < bd:
			bd = d
			best = p
	return [best, bd]


func culture_style(cul: String) -> Dictionary:
	var cs: Dictionary = rules.get("cultures", {})
	return cs.get(cul, cs.get(String(rules.get("default_culture", "hearthfolk")), {}))


# ------------------------------------------------------------------ geometry

## Point and unit tangent at arc length `s` along region road `id` (clamped to its ends).
func road_at(id: String, s: float) -> Array:
	return poly_at(road_poly[id], road_cum[id], s)


static func poly_at(poly: PackedVector2Array, cum: PackedFloat64Array, s: float) -> Array:
	var n := poly.size()
	if n < 2:
		return [poly[0] if n > 0 else Vector2.ZERO, Vector2(1, 0)]
	var lo := 0
	var hi := n - 1
	s = clampf(s, 0.0, cum[n - 1])
	while hi - lo > 1:
		var m := (lo + hi) >> 1
		if cum[m] <= s:
			lo = m
		else:
			hi = m
	var seg := float(cum[hi] - cum[lo])
	var t := (s - float(cum[lo])) / seg if seg > 0.0 else 0.0
	var d := (poly[hi] - poly[lo])
	return [poly[lo].lerp(poly[hi], t), d / maxf(d.length(), 0.0001)]


func _f(key: int, a: int, b: int) -> float:
	return RealmRng.draw_f01(seed_val, ENT + a * 64 + key, STREAM, key, b)


func _v(path: String, dflt: Variant) -> Variant:
	var cur: Variant = rules
	for part in path.split("."):
		if not (cur is Dictionary) or not (cur as Dictionary).has(part):
			return dflt
		cur = cur[part]
	return cur


## Why a spot on the verge is refused ("" when it is good): footprint `radius` (m).
func spot_refusal(p: Vector2, radius: float) -> String:
	var vg: Dictionary = rules.get("verge", {})
	var m := maxf(absf(p.x), absf(p.y))
	if m > design.half - radius - 2.0:
		return "bounds"
	if m < HALF_B + float(vg.get("basin_clear_m", 6.0)) + radius:
		return "basin"
	if design._query_road_info(p.x, p.y).x < float(vg.get("clear_of_road_m", 0.35)) + radius:
		return "road"
	if design._query_river_info(p.x, p.y).x < float(vg.get("clear_of_water_m", 6.0)) + radius:
		return "water"
	for pl: Dictionary in places.values():
		if (pl["pos"] as Vector2).distance_to(p) < float(pl["radius"]) + float(vg.get("hamlet_clear_m", 8.0)) + radius:
			return "hamlet"
	for rec: Dictionary in design.settlement_recs:
		if (rec["pos"] as Vector2).distance_to(p) < float(rec.get("radius", 0.0)) + float(vg.get("hamlet_clear_m", 8.0)) + radius:
			return "hamlet"
	for bg: Dictionary in design.bridges:
		if (bg["pos"] as Vector2).distance_to(p) < float(bg["half_len"]) + float(vg.get("bridge_clear_m", 14.0)) + radius:
			return "bridge"
	# (In a journey of the first country the stones and graves stood before the places that came later, which keep clear of them.)
	for st: Dictionary in (design.grounds() if design.country_rev >= RegionSwitch.GROUNDED else design.sites):
		for rc: Rect2 in st["keep_rects"]:
			if rc.grow(radius + 1.0).has_point(p):
				return "site"
		for kc: Vector3 in st["keep_clear"]:
			if Vector2(kc.x, kc.y).distance_to(p) < kc.z + radius:
				return "site"
	if slope_at(p) > float(vg.get("max_slope", 0.42)):
		return "steep"
	var gap := float(vg.get("min_gap_m", 6.0))
	var c := Vector2i(floori(p.x / 16.0), floori(p.y / 16.0))
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			for i: int in _bucket.get(c + Vector2i(dx, dz), []):
				var it: Dictionary = items[i]
				if (it["pos"] as Vector2).distance_to(p) < gap + radius + float(it["radius"]):
					return "crowded"
	return ""


## The ground's slope (rise over run) at a point, from the design's heights `probe_m` either side on both axes.
func slope_at(p: Vector2) -> float:
	var pr := float(_v("verge.probe_m", 1.0))
	var hs := design.design_heights(PackedFloat64Array([p.x - pr, p.x + pr, p.x, p.x]), PackedFloat64Array([p.y, p.y, p.y - pr, p.y + pr]))
	var gx := (hs[1] - hs[0]) / (2.0 * pr)
	var gz := (hs[3] - hs[2]) / (2.0 * pr)
	return sqrt(gx * gx + gz * gz)


## A spot on the verge of road `id` near `s`: tries `side` first, then the other, then steps along the road.
## Returns [pos, face, s] or [] when no spot near passes.
func verge_spot(id: String, s: float, side: float, radius: float, offset: float) -> Array:
	var rd: Dictionary = road_rec[id]
	var hw := float(rd["half_width"])
	var l := float(rd["length_m"])
	var step := float(_v("verge.retry_step_m", 4.0))
	var tries := int(_v("verge.retries", 6))
	for k in tries + 1:
		var ds := float((k + 1) / 2) * step * (1.0 if k % 2 == 1 else -1.0)
		var sk := s + ds
		if sk < 0.0 or sk > l:
			continue
		var pt: Array = road_at(id, sk)
		var tg: Vector2 = pt[1]
		var nrm := Vector2(-tg.y, tg.x)
		for sd: float in [side, -side]:
			var p: Vector2 = (pt[0] as Vector2) + nrm * sd * (hw + offset + radius)
			p = p.snapped(Vector2(1.0 / 16.0, 1.0 / 16.0))
			if spot_refusal(p, radius) == "":
				return [p, -nrm * sd, sk]
	return []


func _add(it: Dictionary) -> void:
	it["id"] = "%s_%d" % [it["kind"], items.size()]
	items.append(it)
	var p: Vector2 = it["pos"]
	var c := Vector2i(floori(p.x / 16.0), floori(p.y / 16.0))
	if not _bucket.has(c):
		_bucket[c] = []
	(_bucket[c] as Array).append(items.size() - 1)


func _road_ids() -> Array:
	var ids: Array = road_rec.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return _num(a) < _num(b) if _num(a) != _num(b) else a < b)
	return ids


static func _num(id: String) -> int:
	var d := id.get_slice("_", id.get_slice_count("_") - 1)
	return int(d) if d.is_valid_int() else 0


# ------------------------------------------------------------------ distances as players read them

## A distance (m) as a sign says it in culture `cul`: "2½ mi", or the data's near text.
func say_distance(m: float, cul: String) -> String:
	var u: Dictionary = rules.get("units", {})
	var units := m / float(u.get("unit_m", 200.0))
	var rt := float(u.get("round_to", 0.5))
	var r := snappedf(units, rt)
	if units < float(u.get("least", 0.5)):
		return String(u.get("near_text", "near"))
	var whole := int(floor(r))
	var frac := r - float(whole)
	var txt := str(whole) if whole > 0 else ""
	if frac >= 0.74:
		txt += "¾"
	elif frac >= 0.49:
		txt += "½"
	elif frac >= 0.24:
		txt += "¼"
	var st := culture_style(cul)
	var word := String(st.get("unit_one", st.get("unit", ""))) if r <= 1.0 else String(st.get("unit", ""))    # "1 furlong", "½ league"
	return "%s %s" % [txt, word]


## A count in a culture's numerals (arabic | roman | tally).
func numeral(n: int, cul: String) -> String:
	match String(culture_style(cul).get("numerals", "arabic")):
		"roman":
			var vals := [[10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"]]
			var out := ""
			var left := n
			for v: Array in vals:
				while left >= int(v[0]):
					out += String(v[1])
					left -= int(v[0])
			return out
		"tally":
			var t := ""
			for i in n:
				t += "|" if (i + 1) % 5 != 0 else "/"
			return t
	return str(n)


# ------------------------------------------------------------------ milestones

func _milestones() -> void:
	var ms: Dictionary = rules.get("milestones", {})
	var unit := float(_v("units.unit_m", 200.0)) * float(ms.get("every_units", 1.0))
	var first := float(_v("units.unit_m", 200.0)) * float(ms.get("first_units", 1.0))
	var kinds: Array = ms.get("road_kinds", ["highroad"])
	var hub_d: Dictionary = dist_from.get("hub", {})
	var radius := float(ms.get("radius_m", 0.5))
	var ri := 0
	for id: String in _road_ids():
		ri += 1
		var rd: Dictionary = road_rec[id]
		if not kinds.has(String(rd["kind"])):
			continue
		var l := float(rd["length_m"])
		var da := float(hub_d.get(String(rd["from"]), INF))
		var db := float(hub_d.get(String(rd["to"]), INF))
		if is_inf(da) and is_inf(db):
			continue
		var rev := db < da
		var d0 := minf(da, db)
		var m := first
		while m < d0:
			m += unit
		var side := 1.0 if _f(K_MILE, ri, 0) < 0.5 else -1.0
		var n := 0
		while m <= d0 + l + 0.001:
			var along := m - d0
			var s := l - along if rev else along
			n += 1
			# Facing out from the hub; the stone stands on the outbound right (or the seed's side) of the road.
			var spot := verge_spot(id, s, side * (-1.0 if rev else 1.0), radius, float(_v("verge.offset_m", [0.9, 1.8])[0]))
			if not spot.is_empty():
				var kg := kingdom_at(id, float(spot[2]))
				var pl: Dictionary = places[kg[0]]
				var cul := String(pl["culture"])
				var cs := culture_style(cul)
				var count := int(round(m / float(_v("units.unit_m", 200.0))))
				_add({"kind": "milestone", "pos": spot[0], "face": spot[1], "road": id, "s": spot[2], "culture": cul,
					"realm": pl["realm"], "radius": radius, "hub_m": m, "count": count,
					"prefab": "milestone|%s|%s|%s|%s" % [cs.get("shape", "slab"), cs.get("stone", "ashlar"), cs.get("mark", "rpaint"), cs.get("mark_kind", "band")],
					"text": String(ms.get("text_format", "{place}\n{n}")).format({"place": ValleyMap.HOME_NAME, "n": numeral(count, cul)}),
					"source": "rule"})
			m += unit


# ------------------------------------------------------------------ fingerposts

## Every node where `min_arms` region roads meet.
func junction_nodes() -> Array:
	var out: Array = []
	var ids: Array = adj.keys()
	ids.sort()
	for n: String in ids:
		var deg := 0
		for e: Array in adj[n]:
			if road_rec.has(String(e[0])):
				deg += 1
		if deg >= int(_v("signposts.min_arms", 3)) and not places.has(n):
			out.append(n)
	return out


## What each arm of the fingerpost at node `n` names: [{road, dir, entries: [{place, ref, dist_m, far}]}].
func arms_at(n: String) -> Array:
	var first := {}
	var dist := dijkstra(n, first)
	var per := int(_v("signposts.places_per_arm", 2))
	var out: Array = []
	var p0: Vector2 = node_pos[n]
	for e: Array in adj[n]:
		var rid := String(e[0])
		if not road_rec.has(rid):
			continue
		var rd: Dictionary = road_rec[rid]
		var from_start := String(rd["from"]) == n
		var l := float(rd["length_m"])
		var probe: Array = road_at(rid, minf(10.0, l * 0.5) if from_start else maxf(l - 10.0, l * 0.5))
		var dir := ((probe[0] as Vector2) - p0).normalized()
		var cands: Array = []
		var pk: Array = places.keys()
		pk.sort()
		for pid: String in pk:
			if dist.has(pid) and String(first.get(pid, "")) == rid:
				cands.append({"place": String(places[pid]["name"]), "ref": pid, "dist_m": float(dist[pid]), "far": false})
		cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["dist_m"]) < float(b["dist_m"]))
		var ents: Array = cands.slice(0, per)
		if ents.is_empty():
			# No place that way: the country at the way's far end (a ruin's wood, the rise the highroad climbs).
			var bestn := ""
			var bd := INF
			var nk: Array = dist.keys()
			nk.sort()
			for nid: String in nk:
				if String(first.get(nid, "")) == rid and float(dist[nid]) < bd and (nid.begins_with("edge_") or _is_end(nid)):
					bd = float(dist[nid])
					bestn = nid
			if bestn != "":
				var ep: Vector2 = node_pos[bestn]
				var far := bestn.begins_with("edge_")
				var at := ep + ep.normalized() * 40.0 if far else ep
				var there := _beyond(ep) if far else ""
				ents = [{"place": there if there != "" else names.name_at(at.x, at.y), "ref": bestn, "dist_m": bd, "far": far}]
		ents.append_array(_poi_entries(rid, from_start))
		out.append({"road": rid, "dir": dir, "entries": ents})
	return out


## The place of the Chronicle that a road leaving the wide country at `ep` leads to: the nearest within 40 degrees of its bearing. "" for none
## (and in a near country, whose posts name the land beyond).
func _beyond(ep: Vector2) -> String:
	for b: Dictionary in (design.plan.get("wide", {}) as Dictionary).get("beyond", []):
		if Vector2(float(b["x"]), float(b["z"])).normalized().dot(ep.normalized()) >= 0.766:
			return String(b["name"])
	return ""


## Places of interest along road `rid` that an arm may name too (roadside.json signposts.poi_names, by kind and
## state; docs/cloud/l/POIS.md): a road post on the road itself, or a place within signposts.poi_road_m of it; the
## nearest signposts.pois_per_arm, with their distance along the road from the post's end.
func _poi_entries(rid: String, from_start: bool) -> Array:
	var names_by: Dictionary = _v("signposts.poi_names", {})
	if names_by.is_empty() or not road_poly.has(rid):
		return []
	var poly: PackedVector2Array = road_poly[rid]
	var cum: PackedFloat64Array = road_cum[rid]
	var l := cum[cum.size() - 1]
	var reach := float(_v("signposts.poi_road_m", 30.0))
	var out: Array = []
	for st: Dictionary in design.sites:
		var k := String(st["kind"])
		if not k.begins_with("poi_") or not names_by.has(k.substr(4)) or not st.has("poi"):
			continue
		var p: Vector2 = st["pos"]
		var best := INF
		var bs := 0.0
		for q in range(1, poly.size()):
			var a := poly[q - 1]
			var ab := poly[q] - a
			var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
			var d := p.distance_to(a + ab * t)
			if d < best:
				best = d
				bs = float(cum[q - 1]) + ab.length() * t
		if String(st.get("road", "")) != rid and best > reach:
			continue
		var dm := bs if from_start else l - bs
		if dm < float(_v("signposts.poi_min_m", 25.0)):
			continue
		var nm: Dictionary = names_by[k.substr(4)]
		var txt := String(nm.get(String((st["poi"] as Dictionary).get("state", "")), nm.get("_", "")))
		if txt != "":
			out.append({"place": txt, "ref": String(st["id"]), "dist_m": dm, "far": false, "poi": true})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["dist_m"]) < float(b["dist_m"]))
	return out.slice(0, int(_v("signposts.pois_per_arm", 1)))


func _is_end(nid: String) -> bool:
	var deg := 0
	for e: Array in adj[nid]:
		if road_rec.has(String(e[0])):
			deg += 1
	return deg == 1


func _signposts() -> void:
	var sp: Dictionary = rules.get("signposts", {})
	var radius := float(sp.get("radius_m", 0.6))
	for n: String in junction_nodes():
		var arms := arms_at(n)
		var p0: Vector2 = node_pos[n]
		var hw := 0.0
		for a: Dictionary in arms:
			hw = maxf(hw, float(road_rec[String(a["road"])]["half_width"]))
		# The corner between the two arms with the widest angle, then the others: the post stands in it, off every road.
		var dirs: Array = arms.map(func(a: Dictionary) -> Vector2: return a["dir"])
		var gaps: Array = []
		for i in dirs.size():
			var a: Vector2 = dirs[i]
			var best := -1
			var bang := INF
			for j in dirs.size():
				if j == i:
					continue
				var ang := fposmod(a.angle_to(dirs[j] as Vector2), TAU)
				if ang < bang:
					bang = ang
					best = j
			if best >= 0:
				var bis := (a.rotated(bang * 0.5))
				gaps.append([bang, bis])
		gaps.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) > float(y[0]))
		var spot := Vector2.INF
		for g: Array in gaps:
			for k in 6:
				var r := hw + float(sp.get("verge_m", 1.4)) + radius + float(k) * 1.0
				var p := (p0 + (g[1] as Vector2) * r / maxf(sin(minf(float(g[0]) * 0.5, PI * 0.5)), 0.35)).snapped(Vector2(1.0 / 16.0, 1.0 / 16.0))
				if spot_refusal(p, radius) == "":
					spot = p
					break
			if spot != Vector2.INF:
				break
		if spot == Vector2.INF:
			spot = _spot_up_an_arm(p0, arms, radius)      # no corner is free: beside the first arm that has room, still in sight of the crossing
		if spot == Vector2.INF:
			var clear := float(_v("verge.hamlet_clear_m", 8.0))
			if not places.values().any(func(pl: Dictionary) -> bool: return (pl["pos"] as Vector2).distance_to(p0) < float(pl["radius"]) + clear):
				push_warning("roadside: no verge for the fingerpost at %s" % n)      # (a crossing in a village's own ground wants none)
			continue
		# Its kingdom: the place nearest the node by road.
		var kb := ""
		var kd := INF
		var pk: Array = places.keys()
		pk.sort()
		for pid: String in pk:
			var d := float((dist_from[pid] as Dictionary).get(n, INF))
			if d < kd:
				kd = d
				kb = pid
		var cul := String(places[kb]["culture"]) if kb != "" else String(rules.get("default_culture", "hearthfolk"))
		var cs := culture_style(cul)
		var arm_recs: Array = []
		for a: Dictionary in arms:
			for en: Dictionary in a["entries"]:
				var txt := String(sp.get("arm_format_far", "{place}")).format({"place": en["place"]}) if bool(en["far"]) \
					else String(sp.get("arm_format", "{place} {dist} {unit}")).format({"place": en["place"], "dist": say_distance(float(en["dist_m"]), cul), "unit": ""}).strip_edges()
				arm_recs.append({"dir": a["dir"], "road": a["road"], "place": en["place"], "ref": en["ref"], "dist_m": en["dist_m"], "far": en["far"], "text": txt})
		_add({"kind": "signpost", "pos": spot, "face": (p0 - spot).normalized(), "road": "", "s": 0.0, "node": n, "culture": cul,
			"realm": places[kb]["realm"] if kb != "" else "", "radius": radius, "arms": arm_recs,
			"prefab": "post|%s|%s" % [cs.get("post", "oak"), cs.get("cap", "none")], "arm_prefab": "arm|%s" % cs.get("arm", "plank"),
			"text": "", "source": "rule"})


## A place for a fingerpost beside one of the roads that meet at `p0`, as near the crossing as there is room, INF when none has.
func _spot_up_an_arm(p0: Vector2, arms: Array, radius: float) -> Vector2:
	for m in range(5, 19):
		for a: Dictionary in arms:
			var dir: Vector2 = (a["dir"] as Vector2).normalized()
			var off := float(road_rec[String(a["road"])]["half_width"]) + float(_v("signposts.verge_m", 1.4)) + radius
			for side: float in [1.0, -1.0]:
				var p := (p0 + dir * float(m) + Vector2(-dir.y, dir.x) * side * off).snapped(Vector2(1.0 / 16.0, 1.0 / 16.0))
				if spot_refusal(p, radius) == "":
					return p
	return Vector2.INF


# ------------------------------------------------------------------ graves, cairns, carts

func _burial_form(cul: String, key: int, a: int, b: int) -> String:
	if not _culture_cache.has(cul):
		var raw: Variant = DataRoot.load_json("cultures/%s.json" % cul)
		_culture_cache[cul] = raw if raw is Dictionary else {}
	var bur: Dictionary = ((_culture_cache[cul] as Dictionary).get("death_customs", {}) as Dictionary).get("burial", {})
	var forms: Dictionary = _v("graves.burial_forms", {})
	var ks: Array = bur.keys()
	ks.sort()
	var tot := 0.0
	for k: String in ks:
		tot += float(bur[k])
	var pick := _f(key, a, b) * tot
	for k: String in ks:
		pick -= float(bur[k])
		if pick <= 0.0:
			return String(forms.get(k, _v("graves.default_form", "headstone")))
	return String(_v("graves.default_form", "headstone"))


func _grave_item(id: String, spot: Array, key: int, a: int, b: int, epitaph: String, source: String) -> Dictionary:
	var kg := kingdom_at(id, float(spot[2]))
	var cul := String(places[kg[0]]["culture"])
	var form := _burial_form(cul, key, a, b + 7)
	var cs := culture_style(cul)
	var stone := String(cs.get("stone", "stone"))
	if form == "post" or form == "stake":
		stone = String(cs.get("post", "oak"))
	return {"kind": "grave", "pos": spot[0], "face": spot[1], "road": id, "s": spot[2], "culture": cul, "realm": places[kg[0]]["realm"],
		"radius": float(_v("graves.radius_m", 0.7)), "form": form, "prefab": "grave|%s|%s|%d" % [form, stone, a % 3],
		"epitaph": epitaph, "text": "", "source": source}


func _chronicle_graves() -> void:
	var deaths: Array = facts.get("deaths", [])
	var cap := int(_v("graves.chronicle_max", 6))
	var reach := float(_v("graves.reach_m", 420.0))
	var near := float(_v("graves.near_place_m", 30.0))
	var made := 0
	for di in deaths.size():
		if made >= cap:
			break
		var ev: Dictionary = deaths[di]
		var pid := ""
		for k: String in places:
			if int(places[k]["settlement_id"]) == int(ev["place"]) and int(ev["place"]) != 0:
				pid = k
		if pid == "":
			continue
		# A road out of that place (the hub's leave by its gates): seeded among them, a seeded way along it.
		var outs: Array = []
		for rid: String in _road_ids():
			var rd: Dictionary = road_rec[rid]
			var a := String(rd["from"])
			var b := String(rd["to"])
			var da := float((dist_from[pid] as Dictionary).get(a, INF))
			var db := float((dist_from[pid] as Dictionary).get(b, INF))
			if minf(da, db) < 300.0:
				outs.append([rid, da <= db, minf(da, db)])
		if outs.is_empty():
			continue
		var pick: Array = outs[mini(int(_f(K_CHRON, di, 0) * outs.size()), outs.size() - 1)]
		var rid2 := String(pick[0])
		var l := float(road_rec[rid2]["length_m"])
		var along := clampf(near + float(places[pid]["radius"]) - float(pick[2]) + _f(K_CHRON, di, 1) * (reach - near), 4.0, l - 4.0)
		var s := along if bool(pick[1]) else l - along
		var spot := verge_spot(rid2, s, 1.0 if _f(K_CHRON, di, 2) < 0.5 else -1.0, float(_v("graves.radius_m", 0.7)), float(_v("verge.offset_m", [0.9, 1.8])[1]))
		if spot.is_empty():
			continue
		var ep := String(ev["text"]) + (" (" + String(ev["date"]) + ")" if String(ev.get("date", "")) != "" else "")
		var it := _grave_item(rid2, spot, K_CHRON, di, 3, ep, "chronicle")
		it["event"] = int(ev["id"])
		_add(it)
		made += 1


func _scatter() -> void:
	var off: Array = _v("verge.offset_m", [0.9, 1.8])
	var ri := 0
	for id: String in _road_ids():
		ri += 1
		var rd: Dictionary = road_rec[id]
		var kind := String(rd["kind"])
		var l := float(rd["length_m"])
		var rlen := l / 1000.0
		for spec: Array in [["graves", K_GRAVE], ["cairns", K_CAIRN], ["carts", K_CART]]:
			var key := int(spec[1])
			var per := float(((_v(String(spec[0]) + ".per_km", {}) as Dictionary).get(kind, 0.0)))
			var expect := per * rlen
			if key == K_CAIRN:
				expect *= _climb_boost(id)
			var n := int(floor(expect + _f(key, ri, 0)))
			var radius := float(_v(String(spec[0]) + ".radius_m", 0.8))
			for j in n:
				var s := 8.0 + _f(key, ri, 10 + j) * maxf(l - 16.0, 0.0)
				var side := 1.0 if _f(key, ri, 40 + j) < 0.5 else -1.0
				var o := lerpf(float(off[0]), float(off[1]), _f(key, ri, 70 + j))
				var spot := verge_spot(id, s, side, radius, o)
				if spot.is_empty():
					continue
				match key:
					K_GRAVE:
						_add(_grave_item(id, spot, K_GRAVE, ri, 100 + j, "", "seed"))
					K_CAIRN:
						var kg := kingdom_at(id, float(spot[2]))
						_add({"kind": "cairn", "pos": spot[0], "face": spot[1], "road": id, "s": spot[2], "culture": places[kg[0]]["culture"],
							"realm": places[kg[0]]["realm"], "radius": radius, "prefab": "cairn|%d" % (j % 2), "text": "", "source": "seed"})
					K_CART:
						var broken := _f(K_CART, ri, 130 + j) < float(_v("carts.broken_share", 0.45))
						var kg2 := kingdom_at(id, float(spot[2]))
						_add({"kind": "cart", "pos": spot[0], "face": spot[1], "road": id, "s": spot[2], "culture": places[kg2[0]]["culture"],
							"realm": places[kg2[0]]["realm"], "radius": radius, "broken": broken,
							"prefab": "cart|%s|%d" % ["broken" if broken else "resting", j % 2], "text": "", "source": "seed"})


## How much likelier a cairn is on this road: `climb_boost` when its steepest stretch climbs more than `climb_grade`.
func _climb_boost(id: String) -> float:
	var beds: PackedFloat64Array = design.road_beds.get(id, PackedFloat64Array())
	var poly: PackedVector2Array = design.road_splines.get(id, PackedVector2Array())
	var g := 0.0
	for q in range(1, mini(beds.size(), poly.size())):
		var run := float(poly[q].distance_to(poly[q - 1]))
		if run > 0.5:
			g = maxf(g, absf(beds[q] - beds[q - 1]) / run)
	return float(_v("cairns.climb_boost", 2.5)) if g > float(_v("cairns.climb_grade", 0.08)) else 1.0


# ------------------------------------------------------------------ on a block's worker

## The items whose centre lies in `r`.
func items_in(r: Rect2) -> Array:
	var out: Array = []
	for it: Dictionary in items:
		if r.has_point(it["pos"]):
			out.append(it)
	return out


## Keep-out circles (Vector3(x, z, r)) of the items that can reach `r`: the flora scatter's.
func keep_clear(r: Rect2) -> Array:
	var out: Array = []
	var near := r.grow(8.0)
	for it: Dictionary in items:
		var p: Vector2 = it["pos"]
		if near.has_point(p):
			out.append(Vector3(p.x, p.y, float(it["radius"]) + 0.6))
	return out


## The height a prop stands at: the lowest ground under its footprint (its footing reaches half a metre down).
static func stand_y(ground: Callable, p: Vector2, radius: float) -> float:
	var y := float(ground.call(p.x, p.y))
	for d: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		y = minf(y, float(ground.call(p.x + d.x * radius * 0.7, p.y + d.y * radius * 0.7)))
	return y


## Builds a block's roadside off the tree: one merged mesh of every prop, their upright labels, one static body.
## `ground`: (x, z) -> height (the block's page field). Returns {node, body, count, ms} or {} with no items.
func build_block(r: Rect2, ground: Callable, visuals: bool, mat: Material, glow_mat: Material) -> Dictionary:
	var its := items_in(r)
	if its.is_empty():
		return {}
	if not is_instance_valid(kit):
		kit = Props.new(rules.get("palette", {}))
	var t0 := Time.get_ticks_usec()
	var node := Node3D.new()
	node.name = "Roadside_%d_%d" % [int(r.position.x), int(r.position.y)]
	var batch := Kit.Batch.new()
	var faces := PackedVector3Array()
	var labels: Array = []
	for it: Dictionary in its:
		var p: Vector2 = it["pos"]
		var y := stand_y(ground, p, float(it["radius"]))
		var fc: Vector2 = it["face"]
		var xf := Transform3D(Basis(Vector3.UP, atan2(fc.x, fc.y)), Vector3(p.x, y, p.y))
		var pf: Dictionary = kit.prefab(String(it["prefab"]), visuals)
		if pf.is_empty():
			continue
		if visuals:
			for sf: Array in pf["surfaces"]:
				batch.add_arrays(sf[0] as Array, xf, bool(sf[1]))
		faces.append_array(xf * (pf["col"] as PackedVector3Array))
		match String(it["kind"]):
			"milestone":
				if visuals:
					var fp: Vector3 = pf.get("face", Vector3(0, 0.6, 0.15))
					labels.append(_label(String(it["text"]), xf * fp, xf.basis, float(_v("milestones.label_range_m", 22.0)), 0.0022, Color("#2a2018"), Color("#d8ccb0", 0.0)))
			"signpost":
				var arm: Dictionary = kit.prefab(String(it["arm_prefab"]), visuals)
				var k := 0
				for a: Dictionary in it["arms"]:
					var d: Vector2 = a["dir"]
					var hy := y + float(Props.ARM_TOP - k * Props.ARM_STEP) / 16.0 - float(arm.get("mid_y", 0.12))
					var axf := Transform3D(Basis(Vector3.UP, atan2(-d.y, d.x)), Vector3(p.x, hy, p.y))
					if visuals:
						for af: Array in arm["surfaces"]:
							batch.add_arrays(af[0] as Array, axf, bool(af[1]))
						var mid := axf * Vector3(float(Props.ARM_FROM + Props.ARM_LEN / 2) / 16.0, float(arm.get("mid_y", 0.12)), 0.0)
						var range_m := float(_v("signposts.label_range_m", 30.0))
						for side: float in [1.0, -1.0]:
							var lb := Basis(Vector3.UP, atan2(-d.y, d.x) + (0.0 if side > 0.0 else PI))
							labels.append(_label(String(a["text"]), mid + axf.basis.z * side * 0.045, lb, range_m, 0.0032, Color("#f2e5c8"), Color("#1e150e")))
					k += 1
	if visuals and not batch.is_empty():
		var mi := MeshInstance3D.new()
		mi.name = "RoadsideProps"
		mi.mesh = batch.commit(mat, glow_mat)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		mi.visibility_range_end = 260.0
		node.add_child(mi)
	for lb: Label3D in labels:
		node.add_child(lb)
	var body := StaticBody3D.new()
	body.name = "RoadsideCollision_%d_%d" % [int(r.position.x), int(r.position.y)]
	body.collision_layer = 1
	body.collision_mask = 0
	if not faces.is_empty():
		var sh := ConcavePolygonShape3D.new()
		sh.backface_collision = true
		sh.set_faces(faces)
		var cs := CollisionShape3D.new()
		cs.shape = sh
		body.add_child(cs)
	return {"node": node, "body": body, "count": its.size(), "labels": labels.size(), "ms": (Time.get_ticks_usec() - t0) / 1000.0}


## An upright label (never a billboard): text on a face, turned only about the vertical.
static func _label(text: String, at: Vector3, basis: Basis, range_m: float, px: float, col: Color, outline: Color) -> Label3D:
	var lbl := Label3D.new()
	lbl.text = text
	lbl.pixel_size = px
	lbl.font_size = 28
	lbl.outline_size = 9 if outline.a > 0.0 else 0
	lbl.modulate = col
	lbl.outline_modulate = outline
	lbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	lbl.double_sided = false
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.transform = Transform3D(basis, at)
	lbl.visibility_range_end = range_m
	lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return lbl
