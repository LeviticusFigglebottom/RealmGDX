class_name SettlementPlanner
extends RefCounted
## The valley's outlying settlements, each its own place (docs/slice/b1/SETTLEMENTS.md).
##
## For every outlying hamlet of the region plan: a profile (culture, wealth, trade, centre, street pattern) from the
## plan, the biome and culture registries, `data/world/settlement_rules.json` and, when a journey gives them, the
## Chronicle's facts; then a site plan in PADS.md terms (docs/slice/b1/PADS.md section 2): streets that follow the
## real roads into the hamlet, a centre, plots with their front door to the street, yards, fields, lamps.
## Pure: reads the design, the data and the seed; every draw is RealmRng; only + - * / sqrt floor (no trig), so
## Linux and Windows agree. Called by RegionSites.plan before any page field is built.
##
## A settlement record (design.settlement_recs):
##   {id, hamlet_id, settlement_id, name, pos, radius, ground_y, culture, biome, wealth, trade, centre, pattern,
##    roads (count), fit {..}, buildings [{id, type, role, pos, rot, y, half, door, street, site}], centre_pieces [..],
##    lamps [Vector2], streets [{points, half_width, real}], fields [Rect2], sites [site ids], signature {..}}

const F := preload("res://world/grammar/voxel_terrain_field.gd")
const SitePlan := preload("res://world/grammar/valley_site_plan.gd")
const RegionPlan := preload("res://world/region/region_plan.gd")
const RULES_REL := "world/settlement_rules.json"
const CULTURES_REL := "cultures/_index.json"

## Streams of the RealmRng draws (entity = rules.entity_base + hamlet index).
enum { S_PROFILE = 1, S_PATTERN, S_PLOTS, S_MIX, S_PROPS, S_CULTURE, S_LOOK, S_INN }

static var _rules_cache: Dictionary = {}
static var _biome_cache: Dictionary = {}
static var _culture_cache: Dictionary = {}
static var _cache_mutex := Mutex.new()


# ------------------------------------------------------------------ data

static func rules() -> Dictionary:
	_cache_mutex.lock()
	var key := DataRoot.path(RULES_REL)
	var r: Variant = _rules_cache.get(key)
	_cache_mutex.unlock()
	if r is Dictionary:
		return r
	var v: Variant = DataRoot.load_json(RULES_REL)
	var d: Dictionary = v if v is Dictionary else {}
	_cache_mutex.lock()
	_rules_cache[key] = d
	_cache_mutex.unlock()
	return d


static func clear_cache() -> void:
	_cache_mutex.lock()
	_rules_cache.clear()
	_biome_cache.clear()
	_culture_cache.clear()
	_cache_mutex.unlock()


## A biome's `settlement` block from the registry ({} when the biome has none).
static func biome_settlement(biome_id: String) -> Dictionary:
	_cache_mutex.lock()
	var hit: Variant = _biome_cache.get(biome_id)
	_cache_mutex.unlock()
	if hit is Dictionary:
		return hit
	var out := {}
	var p := DataRoot.biomes_dir().path_join(biome_id + ".json")
	if FileAccess.file_exists(p):
		var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
		if v is Dictionary and (v as Dictionary).get("settlement") is Dictionary:
			out = (v as Dictionary)["settlement"]
	_cache_mutex.lock()
	_biome_cache[biome_id] = out
	_cache_mutex.unlock()
	return out


## The people cultures of the registry: [{id, top_biomes, default_weight, layout}] in registry order.
static func cultures() -> Array:
	_cache_mutex.lock()
	var hit: Variant = _culture_cache.get("_all")
	_cache_mutex.unlock()
	if hit is Array:
		return hit
	var out: Array = []
	var idx: Variant = DataRoot.load_json(CULTURES_REL)
	if idx is Dictionary:
		for c: Variant in (idx as Dictionary).get("cultures", []):
			if not (c is Dictionary) or String((c as Dictionary).get("kind", "")) != "people":
				continue
			var cd: Dictionary = c
			var layout := {}
			var full: Variant = DataRoot.load_json("cultures/%s.json" % String(cd["id"]))
			if full is Dictionary and (full as Dictionary).get("settlement") is Dictionary:
				var lay: Variant = ((full as Dictionary)["settlement"] as Dictionary).get("layout")
				if lay is Dictionary:
					layout = lay
			out.append({"id": String(cd["id"]), "top_biomes": cd.get("top_biomes", []),
				"default_weight": float(cd.get("default_weight", 1.0)), "layout": layout})
	_cache_mutex.lock()
	_culture_cache["_all"] = out
	_cache_mutex.unlock()
	return out


# ------------------------------------------------------------------ a journey's inputs

const MAX_TIER_WEALTH := {"hamlet": 0, "village": 1, "town": 2, "city": 3, "metropolis": 3}
const SIZE_SCALE := {"many_small": 0.75, "balanced": 1.0, "few_large": 1.3, "one_metropolis": 1.15}


## The settlement settings the planner obeys, from New Journey overrides (schema keys) over the schema's defaults:
## {rural_spread, identity_strength, max_wealth, size}.
static func knobs_from(overrides: Dictionary) -> Dictionary:
	var get_k := func(k: String, dflt: Variant) -> Variant: return overrides.get("settlement." + k, dflt)
	return {
		"rural_spread": clampf(float(get_k.call("rural_spread", 1.0)), 0.0, 2.0),
		"identity_strength": clampf(float(get_k.call("identity_strength", 1.0)), 0.0, 2.0),
		"max_wealth": int(MAX_TIER_WEALTH.get(String(get_k.call("max_tier", "city")), 3)),
		"size": float(SIZE_SCALE.get(String(get_k.call("size_distribution", "balanced")), 1.0)),
	}


## The Chronicle's facts for the plan's settlements: {settlement id: {culture, prosperity, unrest, founding_reason}}.
static func facts_from(chronicle: Object, plan: Dictionary) -> Dictionary:
	var out := {}
	if chronicle == null or not chronicle.has_method(&"get_settlements"):
		return out
	var ids: Array = (plan.get("inputs", {}) as Dictionary).get("settlement_ids", [])
	var want := {}
	for i: Variant in ids:
		want[int(i)] = true
	for st: Variant in chronicle.call(&"get_settlements"):
		if not (st is Dictionary) or not want.has(int((st as Dictionary).get("id", 0))):
			continue
		var d: Dictionary = st
		var fr: Variant = d.get("founding_reason", "")
		var f := {"prosperity": float(d.get("prosperity", 0.5)), "unrest": float(d.get("unrest", 0.0)),
			"founding_reason": str(fr) if fr != null else ""}
		# Worldgen v2: the settlement's own plan (kind, tier, structures, walls, districts, history), "null" on classic.
		if chronicle.has_method(&"get_site_plan_json"):
			var pj: Variant = JSON.parse_string(str(chronicle.call(&"get_site_plan_json", int(d["id"]))))
			if pj is Dictionary:
				f["plan"] = pj
		if chronicle.has_method(&"get_site_descriptor"):
			var sd: Variant = chronicle.call(&"get_site_descriptor", int(d["id"]))
			if sd is Dictionary and (sd as Dictionary).has("culture"):
				var ci := int((sd as Dictionary)["culture"])
				if ci >= 0 and ci < HamletPlanAdapter.CULTURE_ORDER.size():
					f["culture"] = String(HamletPlanAdapter.CULTURE_ORDER[ci])
		out[int(d["id"])] = f
	return out


## What RegionPager.prepare hands the design for a journey: {facts, knobs}.
static func journey_inputs(session: Object, plan: Dictionary) -> Dictionary:
	var over := {}
	var ch: Object = null
	if session != null:
		var c: Variant = session.get("chronicle")
		ch = c if c is Object else null
		var gs: Variant = session.get("game_session")
		if gs is Object and (gs as Object).get("config_overrides") is Dictionary:
			over = (gs as Object).get("config_overrides")
	return {"facts": facts_from(ch, plan), "knobs": knobs_from(over)}


# ------------------------------------------------------------------ worldgen v2: the Chronicle's plan of the place

## Structures of a plan that are not raised as plots: walls and gates (the wall ring is its own work), houses (the
## homes are), and the well (the centre has one).
const PLAN_SKIP := ["curtain_wall", "palisade", "gatehouse", "wall_tower", "sea_wall", "earthwork", "cottage", "croft",
	"longhouse", "townhouse", "shop_house", "smithy_house", "well", "farmstead", "barn"]
## How many homes by the plan's tier name: [least, most]; where its households stand in the tier's usual range
## (PLAN_HH) decides inside it, so a place that grew between two jump-ins has more homes.
const PLAN_HOMES := {"farmstead": [2, 5], "hamlet": [6, 15], "village": [12, 26], "town": [22, 40], "city": [32, 50],
	"metropolis": [40, 56], "capital": [40, 56]}
const PLAN_HH := {"farmstead": [0, 3], "hamlet": [6, 15], "village": [15, 90], "town": [80, 420], "city": [400, 1300],
	"metropolis": [1200, 3000], "capital": [400, 1600]}


## The settlement's Chronicle plan (docs/prod/worldgen/RECORDS.md section 2) from a profile, {} on classic worlds.
static func plan_of(pf: Dictionary) -> Dictionary:
	var fx: Dictionary = pf.get("facts", {})
	var p: Variant = fx.get("plan")
	return p if p is Dictionary else {}


## Footprint half sizes (m, [x, z]) of a structure type from its builder's canonical lot, [] when no builder has one.
static func plan_footprint(type: String) -> Array:
	var kn := StringName(type)
	var lot: Variant = null
	for tbl: Dictionary in [M7StructureBuilder.LOT_SIZES, M8TownStructureBuilder.LOT_SIZES, M8CityStructureBuilder.LOT_SIZES,
			M4StructureBuilder.LOT_SIZES, M5StructureBuilder.LOT_SIZES]:
		if tbl.has(kn):
			lot = tbl[kn]
			break
	if not (lot is Vector3i):
		return []
	var l: Vector3i = lot
	return [snappedf(float(l.x + 4) / 32.0 + 0.3, 0.1), snappedf(float(l.z + 4) / 32.0 + 0.3, 0.1)]


## The rules with footprints for every structure type the plan asks for that a builder can raise.
static func rules_for_plan(r: Dictionary, plan: Dictionary) -> Dictionary:
	if plan.is_empty():
		return r
	var out := r.duplicate()
	var fps: Dictionary = (r["footprints"] as Dictionary).duplicate()
	for st: Variant in plan.get("structures", []):
		var t := String((st as Dictionary).get("type", ""))
		if not fps.has(t) and not PLAN_SKIP.has(t):
			var fp := plan_footprint(t)
			if not fp.is_empty():
				fps[t] = fp
	out["footprints"] = fps
	return out


## The plan's structures as plot work, required first then typical then optional, each as many times as the plan says
## (at most 3): only types with a footprint, never walls or houses. [{type, since, fate}].
static func plan_work(plan: Dictionary, r: Dictionary) -> Array:
	var out: Array = []
	for need: String in ["required", "typical", "optional"]:
		for st: Variant in plan.get("structures", []):
			var sd: Dictionary = st
			var t := String(sd.get("type", ""))
			if String(sd.get("need", "")) != need or PLAN_SKIP.has(t) or not (r["footprints"] as Dictionary).has(t):
				continue
			for _k in clampi(int(sd.get("count", 1)), 1, 3):
				out.append({"type": t, "since": int(sd.get("since", 0)), "fate": sd.get("fate", [])})
	return out


## Whether the plan's place keeps a market: a market town, city, capital or port, or a market cross or hall in its list.
static func plan_has_market(plan: Dictionary) -> bool:
	if plan.is_empty():
		return false
	if ["market_town", "city", "capital", "port"].has(String(plan.get("kind_id", ""))):
		return true
	for st: Variant in plan.get("structures", []):
		if ["market_cross", "market_hall"].has(String((st as Dictionary).get("type", ""))):
			return true
	return false


## How many homes the plan's place has: its households, held inside its tier's range.
static func plan_homes(plan: Dictionary) -> int:
	var rng: Array = PLAN_HOMES.get(String(plan.get("tier_name", "hamlet")), [6, 15])
	var lo := int(rng[0])
	var hi := int(rng[1])
	var hr: Array = PLAN_HH.get(String(plan.get("tier_name", "hamlet")), [6, 15])
	var t := clampf(float(int(plan.get("households", 0)) - int(hr[0])) / float(maxi(int(hr[1]) - int(hr[0]), 1)), 0.0, 1.0)
	return lo + int(round(float(hi - lo) * t))


# ------------------------------------------------------------------ geometry helpers (no trig)

## Point and unit tangent at arc length `s` along `poly` (clamped to its ends).
static func poly_at(poly: PackedVector2Array, s: float) -> Array:
	var acc := 0.0
	for i in range(1, poly.size()):
		var a := poly[i - 1]
		var b := poly[i]
		var l := a.distance_to(b)
		if l <= 0.0:
			continue
		if acc + l >= s or i == poly.size() - 1:
			var t := clampf((s - acc) / l, 0.0, 1.0)
			return [a + (b - a) * t, (b - a) / l]
		acc += l
	if poly.size() >= 2:
		return [poly[poly.size() - 1], (poly[poly.size() - 1] - poly[poly.size() - 2]).normalized()]
	return [poly[0] if poly.size() > 0 else Vector2.ZERO, Vector2(1, 0)]


static func poly_len(poly: PackedVector2Array) -> float:
	var l := 0.0
	for i in range(1, poly.size()):
		l += poly[i - 1].distance_to(poly[i])
	return l


static func seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.dot(ab)
	var t := 0.0 if l2 <= 0.0 else clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_to(a + ab * t)


static func poly_dist(p: Vector2, poly: PackedVector2Array) -> float:
	var best := INF
	for i in range(1, poly.size()):
		best = minf(best, seg_dist(p, poly[i - 1], poly[i]))
	return best


## The 12 unit directions of a regular dodecagon, made with sqrt only.
static func dodecagon() -> Array[Vector2]:
	var c := sqrt(3.0) * 0.5
	return [Vector2(1, 0), Vector2(c, 0.5), Vector2(0.5, c), Vector2(0, 1), Vector2(-0.5, c), Vector2(-c, 0.5),
		Vector2(-1, 0), Vector2(-c, -0.5), Vector2(-0.5, -c), Vector2(0, -1), Vector2(0.5, -c), Vector2(c, -0.5)]


static func _snap(v: Vector2) -> Vector2:
	return v.snapped(Vector2(0.5, 0.5))


static func _world_half(half: Vector2, rot: int) -> Vector2:
	return half if (rot & 1) == 0 else Vector2(half.y, half.x)


# ------------------------------------------------------------------ profiles

## Local facts of a hamlet's place: how near the river, how rough, how wooded, how many roads meet, how near a site.
static func fit_of(design: RegionDesign, hm: Dictionary, r: Dictionary) -> Dictionary:
	var f: Dictionary = r.get("fit", {})
	var c: Vector2 = hm["pos"]
	var river := float(RegionPlan.river_at(design.plan, c.x, c.y)["edge_m"])
	var probe := float(f.get("relief_probe_m", 60.0))
	var lo := INF
	var hi := -INF
	var woods := 0.0
	var dirs := dodecagon()
	for k in range(0, 12, 3):
		var p := c + dirs[k] * probe
		var h := design.sample_height(p.x, p.y)
		lo = minf(lo, h)
		hi = maxf(hi, h)
		var p2 := c + dirs[k] * (probe + 40.0)
		woods += design.woods(p2.x, p2.y)
	woods /= 4.0
	var roads := road_arms(design, hm).size()
	var site_d := INF
	for st: Dictionary in design.plan.get("sites", []):
		site_d = minf(site_d, (st["pos"] as Vector2).distance_to(c))
	var near := float(f.get("river_near_m", 150.0))
	var far := float(f.get("river_far_m", 320.0))
	var relief := clampf((hi - lo) / float(f.get("relief_m", 6.0)), 0.0, 1.5)
	return {
		"river_m": snappedf(river, 0.5),
		"river": clampf((far - river) / maxf(far - near, 1.0), 0.0, 1.0),
		"relief": snappedf(relief, 1.0 / 64.0),
		"flat": snappedf(clampf(1.0 - relief, 0.0, 1.0), 1.0 / 64.0),
		"woods": snappedf(clampf(woods / float(f.get("woods_near", 0.35)), 0.0, 1.5), 1.0 / 64.0),
		"roads": clampf(float(roads - 1) / maxf(float(f.get("roads_meet", 3)) - 1.0, 1.0), 0.0, 1.0),
		"road_count": roads,
		"site": clampf(1.0 - site_d / float(f.get("site_near_m", 420.0)), 0.0, 1.0),
	}


static func _economy(bs: Dictionary, good: String) -> float:
	var eco: Dictionary = bs.get("economy", {})
	if eco.has(good):
		return float(eco[good])
	var ext: Dictionary = eco.get("extended", {})
	return float(ext.get(good, 0.5))


## Culture of a hamlet: the Chronicle's when known, else a people culture whose home biomes hold this biome.
static func culture_of(hm: Dictionary, facts: Dictionary, s: int, ent: int) -> String:
	if String(facts.get("culture", "")) != "":
		return String(facts["culture"])
	if String(hm.get("culture", "")) != "":
		return String(hm["culture"])
	var cs := cultures()
	if cs.is_empty():
		return ""
	var biome := String(hm.get("biome", ""))
	var weights: Array = []
	var any := false
	for c: Dictionary in cs:
		var tb: Array = c["top_biomes"]
		var at := tb.find(biome)
		var w := 0.0 if at < 0 else float(3 - mini(at, 2)) * float(c["default_weight"])
		any = any or w > 0.0
		weights.append(w)
	if not any:
		weights = []
		for c2: Dictionary in cs:
			weights.append(float(c2["default_weight"]))
	var i := RealmRng.pick_weighted_index(weights, s, ent, S_CULTURE, 0)
	return String(cs[clampi(i, 0, cs.size() - 1)]["id"])


## The profile of every outlying hamlet of the design, chosen together so that no two share a trade or a form.
## `facts`: settlement id -> Chronicle facts ({culture, prosperity, ...}); `knobs`: settlement knobs (resolved).
static func profiles(design: RegionDesign, facts: Dictionary = {}, knobs: Dictionary = {}) -> Array:
	var r := rules()
	if r.is_empty():
		return []
	var s := design.seed_val
	var trades: Array = r["trades"]
	var hub_form: Dictionary = r.get("hub_form", {})
	var chaos := clampf(float(knobs.get("identity_strength", 1.0)), 0.0, 2.0)
	var max_tier := int(knobs.get("max_wealth", 3))
	var out: Array = []
	for i in design.hamlets.size():
		var hm: Dictionary = design.hamlets[i]
		var ent := int(r.get("entity_base", 4300)) + i
		var fx: Dictionary = facts.get(int(hm.get("settlement_id", 0)), {})
		var fit := fit_of(design, hm, r)
		var bs := biome_settlement(String(hm.get("biome", "")))
		var wl: Dictionary = r["wealth"]
		var tb: Array = wl["tier_base"]
		var w := int(tb[clampi(int(hm.get("tier", 0)), 0, tb.size() - 1)])
		var pop := int(hm.get("population", 0))
		if pop >= int(wl["pop_rich"]):
			w += 1
		elif pop > 0 and pop <= int(wl["pop_poor"]):
			w -= 1
		if fx.has("prosperity"):
			var pr := float(fx["prosperity"])
			if pr >= float(wl["prosperity_rich"]):
				w += 1
			elif pr <= float(wl["prosperity_poor"]):
				w -= 1
		if int(hm.get("settlement_id", 0)) == 0 and pop <= 0:
			w = int(RealmRng.draw_f01(s, ent, S_PROFILE, 900) * 3.0)      # a synthetic hamlet: no Chronicle to ask
		w = clampi(w, 0, mini(3, max_tier))
		var scores: Array = []
		for t: Dictionary in trades:
			var sc := _economy(bs, String(t["economy"]))
			var gain := 1.0
			var tf: Dictionary = t.get("fit", {})
			for k: String in tf:
				gain += float(tf[k]) * float(fit.get(k, 0.0))
			var needs: Dictionary = t.get("needs", {})
			for k2: String in needs:
				if float(fit.get(k2, 0.0)) < float(needs[k2]):
					gain = 0.0
			var jitter := 1.0 + (RealmRng.draw_f01(s, ent, S_PROFILE, scores.size()) - 0.5) * 2.0 * float(r["fit"].get("draw", 0.12)) * chaos
			scores.append(sc * gain * jitter)
		out.append({"index": i, "hamlet": hm, "entity": ent, "fit": fit, "wealth": w, "scores": scores,
			"culture": culture_of(hm, fx, s, ent), "layout_bias": String(bs.get("layout_bias", "")), "facts": fx})
	# Trades: the best (hamlet, trade) pair first, each trade once while trades last.
	var taken_t := {}
	var left := range(out.size())
	while not left.is_empty():
		var best := -1.0
		var bi := -1
		var bt := -1
		for i in left:
			var sc: Array = out[i]["scores"]
			for t in sc.size():
				if taken_t.has(t) and taken_t.size() < trades.size():
					continue
				if float(sc[t]) > best:
					best = float(sc[t])
					bi = i
					bt = t
		out[bi]["trade"] = String(trades[bt]["id"])
		out[bi]["trade_rec"] = trades[bt]
		taken_t[bt] = true
		left.erase(bi)
	# Centre and pattern, hamlet by hamlet: centres differ, (pattern, centre) differs from the hub's and each other's.
	var used_c := {}
	var used_p := {}
	var used_l := {}
	var used_f := {String(hub_form.get("pattern", "")) + "|" + String(hub_form.get("centre", "")): true}
	var used_i := {}
	var pats: Dictionary = r["patterns"]
	for pf: Dictionary in out:
		var cl: Array = (pf["trade_rec"] as Dictionary).get("centres", [])
		var centre := ""
		for c: Variant in cl:
			if not used_c.has(String(c)):
				centre = String(c)
				break
		if centre == "":
			for c2: String in (r["centres"] as Dictionary).keys():
				if not used_c.has(c2):
					centre = c2
					break
		if centre == "":
			centre = String(cl[0])
		if plan_has_market(plan_of(pf)):
			centre = "market"                             # worldgen v2: a market town (city, port) has its market square
		used_c[centre] = true
		var lb: Dictionary = (r["layout_bias"] as Dictionary).get(String(pf["layout_bias"]), (r["layout_bias"] as Dictionary).get("", {}))
		var cult_lay := {}
		for c3: Dictionary in cultures():
			if String(c3["id"]) == String(pf["culture"]):
				cult_lay = c3["layout"]
		var best_p := ""
		var best_w := -1.0
		var pnames: Array = pats.keys()
		pnames.sort()
		for k in pnames.size():
			var pn := String(pnames[k])
			var wv := float(lb.get(pn, 0.15))
			for lay: String in cult_lay:
				var cl2: Dictionary = (r["culture_layout"] as Dictionary).get(lay, {})
				wv += float(cl2.get(pn, 0.0)) * float(cult_lay[lay]) * 0.25
			if used_p.has(pn):
				wv *= 0.3
			if used_f.has(pn + "|" + centre):
				continue
			wv *= 1.0 + RealmRng.draw_f01(s, int(pf["entity"]), S_PATTERN, k) * 0.25 * chaos
			if wv > best_w:
				best_w = wv
				best_p = pn
		pf["centre"] = centre
		pf["pattern"] = best_p
		var landmark := ""
		for lm: Variant in (pf["trade_rec"] as Dictionary).get("landmarks", []):
			if not used_l.has(String(lm)):
				landmark = String(lm)
				break
		if landmark == "":                                # the trade's own are taken: any other trade's not yet in the valley
			for tr_l: Dictionary in r["trades"]:
				for lm: Variant in tr_l.get("landmarks", []):
					if landmark == "" and not used_l.has(String(lm)):
						landmark = String(lm)
		pf["landmark"] = landmark
		used_l[landmark] = true
		used_p[best_p] = true
		used_f[best_p + "|" + centre] = true
		pf["inn"] = inn_variant(r, int(pf["wealth"]), String(pf["trade"]), used_i, s, int(pf["entity"]))
		used_i[String(pf["inn"].get("id", ""))] = true
	return out


## The inn a settlement builds (rules.inns, SETTLEMENTS.md 18): one its wealth allows, not yet taken in this valley
## while others last, weighted (`weight`, times `trade_weight` for its own trades) by the seed. {} without rules.inns.
static func inn_variant(r: Dictionary, wealth: int, trade: String, used: Dictionary, s: int, ent: int) -> Dictionary:
	var inns: Array = r.get("inns", [])
	if inns.is_empty():
		return {}
	var fits: Array = []
	for v: Dictionary in inns:
		if wealth >= int(v.get("wealth_min", 0)) and wealth <= int(v.get("wealth_max", 3)):
			fits.append(v)
	if fits.is_empty():
		fits = inns.duplicate()
	var fresh := fits.filter(func(v: Dictionary) -> bool: return not used.has(String(v["id"])))
	if fresh.is_empty():
		fresh = inns.filter(func(v: Dictionary) -> bool: return not used.has(String(v["id"])))
	if fresh.is_empty():
		fresh = fits
	var weights: Array = []
	for v2: Dictionary in fresh:
		var wt := float(v2.get("weight", 1.0))
		if (v2.get("trades", []) as Array).has(trade):
			wt *= float(v2.get("trade_weight", 3.0))
		weights.append(wt)
	var i := RealmRng.pick_weighted_index(weights, s, ent, S_INN, 0)
	return fresh[clampi(i, 0, fresh.size() - 1)]


## The looks {walls, roof} a settlement's houses take, in the order they are handed out (SETTLEMENTS.md 18): the biome's
## own walls and roofs first (data/biomes settlement.materials.walls, roof_styles), then its trade's (rules.looks.by_trade),
## every pairing once, turned by the seed so that two places of one biome and trade still begin differently.
static func looks_for(r: Dictionary, biome: String, trade: String, s: int, ent: int) -> Array:
	var lr: Dictionary = r.get("looks", {})
	if lr.is_empty():
		return []
	var bs := biome_settlement(biome)
	var walls: Array = []
	var roofs: Array = []
	for w: Variant in (bs.get("materials", {}) as Dictionary).get("walls", []):
		if not walls.has(String(w)):
			walls.append(String(w))
	var rsty: Array = (bs.get("roof_styles", []) as Array).duplicate()
	rsty.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.get("weight", 0)) > float(b.get("weight", 0)))
	for e: Dictionary in rsty:
		if not roofs.has(String(e.get("style", ""))):
			roofs.append(String(e.get("style", "")))
	var bt: Dictionary = (lr.get("by_trade", {}) as Dictionary).get(trade, {})
	for w2: Variant in bt.get("walls", []):
		if not walls.has(String(w2)):
			walls.append(String(w2))
	for r2: Variant in bt.get("roofs", []):
		if not roofs.has(String(r2)):
			roofs.append(String(r2))
	var out: Array = []
	for k in walls.size() + roofs.size():           # diagonals first: each new look changes walls and roof together
		for i in walls.size():
			var j := k - i
			if j >= 0 and j < roofs.size():
				out.append({"walls": walls[i], "roof": roofs[j]})
	if out.size() > 1:
		var turn := int(RealmRng.draw_f01(s, ent, S_LOOK, 0) * float(mini(out.size(), maxi(walls.size(), 1))))
		var head := out.slice(0, turn)
		out = out.slice(turn) + head
	return out


# ------------------------------------------------------------------ streets

## The roads that end at the hamlet's node, each as a polyline from the centre outward: [{id, points, half_width}].
static func road_arms(design: RegionDesign, hm: Dictionary) -> Array:
	var node_id := String(hm.get("node", hm.get("id", "")))
	var out: Array = []
	for rd: Dictionary in design.plan.get("roads", []):
		var pts: PackedVector2Array = rd["points"]
		if pts.size() < 2:
			continue
		if String(rd.get("from", "")) == node_id:
			out.append({"id": String(rd["id"]), "points": pts, "half_width": float(rd["half_width"])})
		elif String(rd.get("to", "")) == node_id:
			var rev := PackedVector2Array()
			for i in range(pts.size() - 1, -1, -1):
				rev.append(pts[i])
			out.append({"id": String(rd["id"]), "points": rev, "half_width": float(rd["half_width"])})
	return out


static func _cut(poly: PackedVector2Array, length: float) -> PackedVector2Array:
	var out := PackedVector2Array([poly[0]])
	var acc := 0.0
	for i in range(1, poly.size()):
		var l := poly[i - 1].distance_to(poly[i])
		if acc + l >= length:
			out.append(poly[i - 1] + (poly[i] - poly[i - 1]) * ((length - acc) / maxf(l, 0.001)))
			return out
		acc += l
		out.append(poly[i])
	return out


## The streets of a pattern: [{points (from the centre outward), half_width, real, ring}].
static func streets(design: RegionDesign, hm: Dictionary, pattern: Dictionary, lane_hw: float) -> Array:
	var c: Vector2 = hm["pos"]
	var arm_m := float(pattern.get("arm_m", 60.0))
	var arms := road_arms(design, hm)
	var out: Array = []
	for a: Dictionary in arms:
		out.append({"points": _cut(a["points"], arm_m), "half_width": float(a["half_width"]), "real": true, "ring": false, "road": a["id"]})
	var first := Vector2(1, 0)
	if not arms.is_empty():
		var pa: PackedVector2Array = arms[0]["points"]
		first = (poly_at(pa, 12.0)[0] - c).normalized()
	var mode := String(pattern.get("arms", "through"))
	var want: Array[Vector2] = []
	match mode:
		"through", "roads":
			if arms.size() < 2:
				want.append(-first)
		"four":
			for d: Vector2 in [first, -first, Vector2(-first.y, first.x), Vector2(first.y, -first.x)]:
				want.append(d)
		"ring":
			var rr := float(pattern.get("ring_m", 20.0))
			var ring := PackedVector2Array()
			for d2 in dodecagon():
				ring.append(c + d2 * rr)
			ring.append(ring[0])
			out.append({"points": ring, "half_width": lane_hw, "real": false, "ring": true})
	for d3: Vector2 in want:
		var covered := false
		for a2: Dictionary in arms:
			var pa2: PackedVector2Array = a2["points"]
			if (poly_at(pa2, 12.0)[0] - c).normalized().dot(d3) > 0.7:
				covered = true
		if covered:
			continue
		var l := arm_m * (1.0 if mode != "four" else 0.8)
		var pts := PackedVector2Array()
		var k := 0.0
		while k <= l:
			pts.append(c + d3 * k)
			k += 10.0
		out.append({"points": pts, "half_width": lane_hw, "real": false, "ring": false})
	return out


## Back lanes of a plan place (worldgen v2). While the frontage of its streets (each one's length past the centre over
## the plot step, times plots.back_lane.fill) holds fewer plots than the homes and work it needs, the streets of at
## least from_m + min_len_m take, one side at a time, a lane that leaves the street from_m past the centre, turns, and
## runs parallel depth_m behind it: the second row of homes faces it, and lanes of two arms meet in block corners.
## A lane ends where its ground turns wet or steep, meets another street or road, or leaves the region; one whose
## parallel run is shorter than min_len_m is dropped. [] when the frontage is enough (every hamlet so far).
static func back_lanes(cx: _Ctx, rc: float, spacing: float, sides: int, target: int, lane_hw: float, plots: Dictionary) -> Array:
	var bl: Dictionary = plots.get("back_lane", {})
	var fill := float(bl.get("fill", 0.3))
	var depth := float(bl.get("depth_m", 26.0))
	var from := float(bl.get("from_m", 10.0))
	var min_len := float(bl.get("min_len_m", 24.0))
	# a plot is at least a house and its gaps wide (plots.back_lane.plot_w_m), whatever the pattern's spacing says
	var step := maxf(maxf(spacing, float(bl.get("plot_w_m", 9.6))) * (0.5 if sides == 2 else 1.0), 0.5)
	var cap := 0.0
	var mains: Array[int] = []
	for i in cx.streets.size():
		var st: Dictionary = cx.streets[i]
		if bool(st["ring"]):
			continue
		var l := poly_len(st["points"]) - rc - 3.0
		if l > 0.0:
			cap += fill * l / step
		if l >= from + min_len:
			mains.append(i)
	var out: Array = []
	var k := 0
	while cap < float(target) and k < mains.size() * 2:
		var si: int = mains[int(k / 2.0)]
		var sgn := 1.0 if k % 2 == 0 else -1.0
		k += 1
		var st: Dictionary = cx.streets[si]
		var pts: PackedVector2Array = st["points"]
		var a := rc + 3.0 + from
		var pa: Array = poly_at(pts, a)
		var t0: Vector2 = pa[1]
		var n0 := Vector2(-t0.y, t0.x) * sgn
		var hw := float(st["half_width"])
		var lane := PackedVector2Array()
		var d := hw + lane_hw * 0.5
		var lead := 0                                   # the first points touch their own street by design
		while d < depth:
			lane.append(_snap((pa[0] as Vector2) + n0 * d))
			if d < hw + lane_hw + 2.0:
				lead += 1
			d += 3.0
		var s := a
		while s <= poly_len(pts):
			var q: Array = poly_at(pts, s)
			var tq: Vector2 = q[1]
			lane.append(_snap((q[0] as Vector2) + Vector2(-tq.y, tq.x) * sgn * depth))
			s += 3.0
		var keep := PackedVector2Array()
		for j in lane.size():
			var p := lane[j]
			var rr := Rect2(p - Vector2(lane_hw, lane_hw), Vector2(lane_hw, lane_hw) * 2.0)
			if not cx.dry(rr) or cx.level(rr, 1.75) == null or not cx.pads_ok(PackedFloat64Array([p.x, p.y, lane_hw, 0.0, 0.0, 0.0, 0.0, 1.5])):
				break
			if j >= lead and not cx.street_clear(rr, 0.5, si):
				break
			keep.append(p)
		var run := poly_len(keep) - (depth - hw)
		if run < min_len:
			continue
		out.append({"points": keep, "half_width": lane_hw, "real": false, "ring": false, "back": true, "from_m": 0.0, "src": si})
		cap += fill * run / step
	return out


## Wall pieces by the plan's wall type: [run, gate, corner tower].
const WALL_PIECES := {"palisade": ["town_wall_palisade", "palisade", "watchtower"],
	"curtain_wall": ["town_wall_stone", "gatehouse", "wall_tower"]}


## The wall ring of a walled plan place (worldgen v2, plan.walls). It follows the built outline in 8 m steps: the
## houses, yards and the square (plots.walls.margin_m clear inside), not the fields, which lie outside as they would.
## The outline is cells of an 8 m grid: a cell is in when something built reaches it, one-cell notches are closed,
## holes filled, and only the body round the square is kept (an outlying farm stays outside, a suburb). Every cell
## edge between in and out is one run, facing out (local +Z), so merlons and the palisade's ditch are outside. The grid
## is shifted (under 8 m on each axis) so that the roads leaving the town cross the middle of a run: that run is the
## gate (M5 palisade / M8 gatehouse), and a run beside it that the same road also crosses stays open. A run on wet
## ground leaves a gap (the river closes the ring there), as does one on ground too steep (plots.walls.relief_m) or on
## a building. Towers stand on the outline's outer corners, at least plots.walls.tower_gap_m apart.
## Returns {type, rect, cells, runs, gates, open, towers, gaps, gate_at, shift} and adds the parts and pads to the plan.
static func wall_ring(cx: _Ctx, buildings: Array, fields: Array, wtype: String, sid: String, style: Dictionary) -> Dictionary:
	var pieces: Array = WALL_PIECES.get(wtype, WALL_PIECES["palisade"])
	var wcfg: Dictionary = (cx.r["plots"] as Dictionary).get("walls", {})
	var margin := float(wcfg.get("margin_m", 4.0))
	var relief := float(wcfg.get("relief_m", 3.0))
	var tower_gap := float(wcfg.get("tower_gap_m", 24.0))
	var fps: Dictionary = cx.r["footprints"]
	fps[pieces[0]] = [4.4, 1.4]
	for t: String in [pieces[1], pieces[2]]:
		if not fps.has(t):
			var fp := plan_footprint(t)
			fps[t] = fp if not fp.is_empty() else [4.2, 3.8]
	var c: Vector2 = cx.hm["pos"]
	var built: Array[Rect2] = [Rect2(c - Vector2(10, 10), Vector2(20, 20))]       # the square
	for b: Dictionary in buildings:
		var wh: Vector2 = b["half"]
		built.append(Rect2((b["pos"] as Vector2) - wh, wh * 2.0).grow(margin))
		if (b["yard"] as Rect2).has_area():
			built.append((b["yard"] as Rect2).grow(margin * 0.5))
	# What a run may not stand on: what was planned before the ring, but the fields (a wall may skirt a field's edge;
	# its scarecrow or hay rick in the middle is kept clear).
	var blockers: Array[Rect2] = []
	for o: Rect2 in cx.occupied:
		if not fields.has(o):
			blockers.append(o)
	for fr: Rect2 in fields:
		blockers.append(Rect2(fr.get_center() - Vector2(2.5, 2.5), Vector2(5, 5)))
	# First pass unshifted: where do the roads cross? Then shift the grid so the crossings fall mid-run.
	var shift := Vector2.ZERO
	var first := _ring_edges(cx, built, c, shift)
	var sx := []
	var sz := []
	for e: Dictionary in first:
		if e["cross"] != null:
			var dlt: Vector2 = (e["cross"] as Vector2) - (e["mid"] as Vector2)
			if absf((e["n"] as Vector2).y) > 0.5:
				sx.append(dlt.x)
			else:
				sz.append(dlt.y)
	if not sx.is_empty() or not sz.is_empty():
		shift = Vector2(_median(sx), _median(sz)).snapped(Vector2(0.5, 0.5))
	var edges := _ring_edges(cx, built, c, shift) if shift != Vector2.ZERO else first
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for e: Dictionary in edges:
		lo = lo.min(e["mid"])
		hi = hi.max(e["mid"])
	var out := {"type": wtype, "rect": [lo.x, lo.y, hi.x, hi.y], "cells": 0, "runs": 0, "gates": 0, "open": 0, "towers": 0,
		"gaps": 0, "gate_at": [], "shift": [shift.x, shift.y]}
	if edges.is_empty():
		return out
	out["cells"] = int(edges[0]["cells"])
	# Crossed runs in touching groups: the one the road crosses most squarely (longest span on the road) is the gate.
	var key := func(m: Vector2) -> String: return "%d,%d" % [roundi(m.x * 2.0), roundi(m.y * 2.0)]
	var by_key := {}
	for e: Dictionary in edges:
		by_key[key.call(e["mid"])] = e
	var role := {}
	for e: Dictionary in edges:
		if e["cross"] == null or role.has(key.call(e["mid"])):
			continue
		var group: Array = [e]
		var q: Array = [e]
		role[key.call(e["mid"])] = "open"
		while not q.is_empty():
			var a: Dictionary = q.pop_back()
			for e2: Dictionary in edges:
				if e2["cross"] == null or role.has(key.call(e2["mid"])):
					continue
				if (e2["mid"] as Vector2).distance_to(a["mid"]) <= 8.01:      # shares a corner
					role[key.call(e2["mid"])] = "open"
					group.append(e2)
					q.append(e2)
		var best: Dictionary = group[0]
		for g: Dictionary in group:
			if float(g["span"]) > float(best["span"]):
				best = g
		role[key.call(best["mid"])] = "gate"
	var n := 0
	for e: Dictionary in edges:
		var p: Vector2 = e["mid"]
		var o: Vector2 = e["n"]
		var rot := SitePlan.quarter(o)
		var hw := _world_half(Vector2(4.0, 1.0), rot)
		var rc := Rect2(p - hw, hw * 2.0)
		var r_of := String(role.get(key.call(p), "run"))
		if r_of == "open":
			out["open"] = int(out["open"]) + 1
			continue
		if not cx.dry(rc):
			out["gaps"] = int(out["gaps"]) + 1
			cx.miss("wall_wet")
			continue
		var gate := r_of == "gate"
		var type := String(pieces[1] if gate else pieces[0])
		var fp: Array = fps[type]
		var wh2 := _world_half(Vector2(float(fp[0]), float(fp[1])), rot)
		var foot := Rect2(p - wh2, wh2 * 2.0)
		var y: Variant = cx.level(foot, relief)
		var taken := false
		if not gate:
			for bl: Rect2 in blockers:
				if bl.intersects(rc):
					taken = true
					break
		if y == null or taken:
			out["gaps"] = int(out["gaps"]) + 1
			cx.miss("wall_steep" if y == null else "wall_taken")
			continue
		var pads := PackedFloat64Array([p.x, p.y, 0.0, float(y), -1.0, wh2.x + 0.5, wh2.y + 0.5, 2.0])
		if not cx.pads_ok(pads):
			out["gaps"] = int(out["gaps"]) + 1
			cx.miss("wall_pad")
			continue
		var g := "w%d_%d" % [rot, n >> 2]
		_pad(cx, g, pads)
		_part(cx, g, "%s_w%d" % [sid, n], "structure", type, _snap(p), rot, 211 + n * 17 + cx.s % 83, float(y), style)
		cx.occupied.append(foot.grow(-0.5))
		n += 1
		if gate:
			out["gates"] = int(out["gates"]) + 1
			(out["gate_at"] as Array).append([p.x, p.y, (e["cross"] as Vector2).distance_to(p)])
		else:
			out["runs"] = int(out["runs"]) + 1
	# Towers on the outer corners (a cell with two boundary edges at a right angle), spaced out.
	var towers: Array[Vector2] = []
	var corners: Array = edges[0]["corners"]
	var tfp: Array = fps[String(pieces[2])]
	for cr: Array in corners:
		var at: Vector2 = cr[0]
		var face: Vector2 = cr[1]
		var far_ok := true
		for t0: Vector2 in towers:
			if t0.distance_to(at) < tower_gap:
				far_ok = false
		if not far_ok:
			continue
		var trot := SitePlan.quarter(face)
		var twh := _world_half(Vector2(float(tfp[0]), float(tfp[1])), trot)
		var tfoot := Rect2(at - twh, twh * 2.0)
		var ty: Variant = cx.level(tfoot, relief)
		if ty == null or not cx.dry(tfoot) or not cx.street_clear(tfoot, 0.0):
			continue
		var blocked := false
		for bl2: Rect2 in blockers:
			if bl2.intersects(tfoot):
				blocked = true
				break
		if blocked:
			continue
		var tpads := PackedFloat64Array([at.x, at.y, 0.0, float(ty), -1.0, twh.x + 0.5, twh.y + 0.5, 2.0])
		if not cx.pads_ok(tpads):
			continue
		var tg := "w%d_t%d" % [trot, towers.size()]
		_pad(cx, tg, tpads)
		_part(cx, tg, "%s_wt%d" % [sid, towers.size()], "structure", String(pieces[2]), _snap(at), trot, 409 + towers.size() * 31 + cx.s % 71, float(ty), style)
		cx.occupied.append(tfoot)
		towers.append(at)
	out["towers"] = towers.size()
	return out


static func _median(a: Array) -> float:
	if a.is_empty():
		return 0.0
	var s := a.duplicate()
	s.sort()
	return float(s[s.size() >> 1])


## The ring's runs on the 8 m grid whose cell (0, 0) is centred on `c + shift`: [{mid, n (outward), cross (the middle
## of the road's span on this run, or null), span (metres of the run on a road)}], in a fixed order. The first edge
## also carries `cells` (cells inside) and `corners` ([[point, diagonal out]] of the outline's outer corners).
static func _ring_edges(cx: _Ctx, built: Array[Rect2], c: Vector2, shift: Vector2) -> Array:
	const S := 8.0
	var o0 := c + shift - Vector2(S, S) * 0.5
	var bb := built[0]
	for r0: Rect2 in built:
		bb = bb.merge(r0)
	var i0 := int(floor((bb.position.x - o0.x) / S)) - 2
	var j0 := int(floor((bb.position.y - o0.y) / S)) - 2
	var w := int(ceil((bb.end.x - o0.x) / S)) - i0 + 2
	var h := int(ceil((bb.end.y - o0.y) / S)) - j0 + 2
	var cell := PackedByteArray()
	cell.resize(w * h)
	for i in w:
		for j in h:
			var rc := Rect2(o0 + Vector2(i + i0, j + j0) * S, Vector2(S, S)).grow(-1.0)
			for r1: Rect2 in built:
				if r1.intersects(rc):
					cell[i + j * w] = 1
					break
	# Close one-cell notches: grow by one cell (8-neighbours), then shrink by one.
	for pass_i in 2:
		var grow := pass_i == 0
		var nxt := cell.duplicate()
		for i in w:
			for j in h:
				var any := false
				var all := true
				for di in range(-1, 2):
					for dj in range(-1, 2):
						var ii := i + di
						var jj := j + dj
						var v: int = 0 if ii < 0 or jj < 0 or ii >= w or jj >= h else cell[ii + jj * w]
						any = any or v == 1
						all = all and v == 1
				nxt[i + j * w] = (1 if any else 0) if grow else (1 if all else 0)
		cell = nxt
	# Keep the body round the square (cell 0,0), holes filled: what the outside cannot reach is in.
	var ci := -i0
	var cj := -j0
	var body := PackedByteArray()
	body.resize(w * h)
	var st: Array = [Vector2i(ci, cj)]
	if cell[ci + cj * w] == 1:
		body[ci + cj * w] = 1
	else:
		st.clear()
	while not st.is_empty():
		var q: Vector2i = st.pop_back()
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nq := q + d
			if nq.x >= 0 and nq.y >= 0 and nq.x < w and nq.y < h and cell[nq.x + nq.y * w] == 1 and body[nq.x + nq.y * w] == 0:
				body[nq.x + nq.y * w] = 1
				st.append(nq)
	var outside := PackedByteArray()
	outside.resize(w * h)
	st = []
	for i in w:
		for j in h:
			if (i == 0 or j == 0 or i == w - 1 or j == h - 1) and body[i + j * w] == 0:
				outside[i + j * w] = 1
				st.append(Vector2i(i, j))
	while not st.is_empty():
		var q2: Vector2i = st.pop_back()
		for d2: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nq2 := q2 + d2
			if nq2.x >= 0 and nq2.y >= 0 and nq2.x < w and nq2.y < h and body[nq2.x + nq2.y * w] == 0 and outside[nq2.x + nq2.y * w] == 0:
				outside[nq2.x + nq2.y * w] = 1
				st.append(nq2)
	var is_in := func(i: int, j: int) -> bool: return i >= 0 and j >= 0 and i < w and j < h and outside[i + j * w] == 0
	var edges: Array = []
	var corners: Array = []
	var n_in := 0
	var dirs: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
	for j in h:
		for i in w:
			if not is_in.call(i, j):
				continue
			n_in += 1
			var ctr := o0 + (Vector2(i + i0, j + j0) + Vector2(0.5, 0.5)) * S
			for k in 4:
				var d3 := dirs[k]
				if is_in.call(i + d3.x, j + d3.y):
					continue
				var nv := Vector2(d3)
				var mid := ctr + nv * S * 0.5
				var tan := Vector2(-nv.y, nv.x)
				var on: Array = []
				var t := -3.75
				while t <= 3.76:
					if _on_road(cx, mid + tan * t):
						on.append(t)
					t += 0.5
				var cross: Variant = null
				if not on.is_empty():
					cross = mid + tan * (float(on[0]) + float(on[-1])) * 0.5
				edges.append({"mid": mid, "n": nv, "cross": cross, "span": on.size() * 0.5})
				# An outer corner: this edge and the next one round (k + 1) both face out of the same cell.
				var d4 := dirs[(k + 1) % 4]
				if not is_in.call(i + d4.x, j + d4.y):
					corners.append([ctr + (nv + Vector2(d4)) * S * 0.5, (nv + Vector2(d4)).normalized()])
	if not edges.is_empty():
		edges[0]["cells"] = n_in
		edges[0]["corners"] = corners
	return edges


## On a street of the plan or on a road of the region (its bed).
static func _on_road(cx: _Ctx, p: Vector2) -> bool:
	for st: Dictionary in cx.streets:
		if poly_dist(p, st["points"]) < float(st["half_width"]):
			return true
	var o := PackedFloat64Array()
	o.resize(RegionDesign.O_N)
	cx.design._road(p.x, p.y, o)
	return o[RegionDesign.O_ROAD] < 0.5


# ------------------------------------------------------------------ the plan of one settlement

class _Ctx:
	extends RefCounted
	var design: RegionDesign
	var hm: Dictionary
	var r: Dictionary
	var s := 0
	var ent := 0
	var occupied: Array[Rect2] = []
	var streets: Array = []
	var items: Array = []          # {group, kind: part|pad, ...}
	var level_r := 0.0
	var why := {}

	func miss(k: String) -> void:
		why[k] = int(why.get(k, 0)) + 1

	func free_rect(rc: Rect2) -> bool:
		for o in occupied:
			if o.intersects(rc):
				return false
		return true

	func street_clear(rc: Rect2, margin: float, skip := -1) -> bool:
		var x := rc.position.x
		while x <= rc.end.x + 0.01:
			var z := rc.position.y
			while z <= rc.end.y + 0.01:
				var p := Vector2(x, z)
				for i in streets.size():
					if i == skip:
						continue
					var st: Dictionary = streets[i]
					if SettlementPlanner.poly_dist(p, st["points"]) < float(st["half_width"]) + margin:
						return false
				var o := PackedFloat64Array()
				o.resize(RegionDesign.O_N)
				design._road(x, z, o)
				if o[RegionDesign.O_ROAD] < margin:
					return false
				z += minf(1.5, maxf(rc.size.y, 0.5))
			x += minf(1.5, maxf(rc.size.x, 0.5))
		return true

	## The level of ground under `rc`: the hamlet's own when inside its disc, else the mean (null when too rough).
	## A pad whose apron could reach the hamlet's level disc takes the disc's level: the plan's pad stays level
	## (test_region_pages) and the plot sits flush with the street.
	func level(rc: Rect2, limit := -1.0) -> Variant:
		var c: Vector2 = hm["pos"]
		var far := maxf(maxf(absf(rc.position.x - c.x), absf(rc.end.x - c.x)), maxf(absf(rc.position.y - c.y), absf(rc.end.y - c.y)))
		if far * 1.415 <= level_r:
			return float(hm["ground_y"])
		var near := Vector2(clampf(c.x, rc.position.x, rc.end.x), clampf(c.y, rc.position.y, rc.end.y)).distance_to(c)
		var on_disc := near < level_r + 5.0
		var lo := float(hm["ground_y"]) if on_disc else INF
		var hi := lo if on_disc else -INF
		var x := rc.position.x
		while x <= rc.end.x + 0.01:
			var z := rc.position.y
			while z <= rc.end.y + 0.01:
				var h := design.sample_height(x, z)
				lo = minf(lo, h)
				hi = maxf(hi, h)
				z += 2.0
			x += 2.0
		if hi - lo > (float(r["plots"]["relief_m"]) if limit < 0.0 else limit):
			return null
		if on_disc:
			return float(hm["ground_y"])
		return snappedf((lo + hi) * 0.5, 0.25)

	func dry(rc: Rect2) -> bool:
		var m := float(r["plots"]["river_clear_m"])
		for p: Vector2 in [rc.position, rc.end, Vector2(rc.position.x, rc.end.y), Vector2(rc.end.x, rc.position.y), rc.get_center()]:
			if design._query_river_info(p.x, p.y).x < m or design.water_at(p.x, p.y) > RegionDesign.NO_WATER:
				return false
		return true

	func pads_ok(pads: PackedFloat64Array) -> bool:
		for p in range(0, pads.size(), 8):
			if not RegionSites.pad_allowed(design, pads, p):
				return false
		return true


## The bed or lane level at street point `p`.
static func _street_y(cx: _Ctx, st: Dictionary, p: Vector2) -> float:
	var c0: Vector2 = cx.hm["pos"]
	if p.distance_to(c0) <= cx.level_r + 5.0:
		return float(cx.hm["ground_y"])          # on (or reaching) the level disc: its level, as the plan keeps it
	if bool(st["real"]):
		var o := PackedFloat64Array()
		o.resize(RegionDesign.O_N)
		cx.design._road(p.x, p.y, o)
		if o[RegionDesign.O_ROAD] < 0.5:
			return o[RegionDesign.O_BED]
	return snappedf(cx.design.sample_height(p.x, p.y), 0.25)


static func _group(cx: _Ctx, p: Vector2, street_i: int, s_along: float) -> String:
	var c: Vector2 = cx.hm["pos"]
	if p.distance_to(c) <= float(cx.r["sites"]["centre_m"]):
		return "c"
	return "s%d_%d" % [street_i, int(floor(s_along / 44.0))]


static func _part(cx: _Ctx, group: String, pid: String, kind: String, type: String, pos: Vector2, rot: int, sd: int, y: float, style: Dictionary) -> Dictionary:
	var p := {"id": pid, "kind": kind, "type": type, "pos": pos, "rot": rot & 3, "seed": sd, "y": y}
	if kind == "structure" and not style.is_empty():
		p["style"] = style.duplicate()
	cx.items.append({"group": group, "part": p})
	return p


static func _pad(cx: _Ctx, group: String, pads: PackedFloat64Array) -> void:
	cx.items.append({"group": group, "pads": pads})


## Plans one settlement from its profile. Returns {record, sites}.
static func plan_one(design: RegionDesign, pf: Dictionary, knobs: Dictionary = {}) -> Dictionary:
	var plan := plan_of(pf)
	var r := rules_for_plan(rules(), plan)
	var hm: Dictionary = pf["hamlet"]
	var cx := _Ctx.new()
	cx.design = design
	cx.hm = hm
	cx.r = r
	cx.s = design.seed_val
	cx.ent = int(pf["entity"])
	cx.level_r = float(hm["radius_m"]) - 2.0
	for other: Dictionary in design.sites:            # the farmstead and settlements planned before this one
		for kr: Rect2 in other.get("keep_rects", []):
			cx.occupied.append(kr)
	var c: Vector2 = hm["pos"]
	var gy := float(hm["ground_y"])
	var wealth := int(pf["wealth"])
	var pat: Dictionary = r["patterns"][String(pf["pattern"])]
	var spread := clampf(float(knobs.get("rural_spread", 1.0)), 0.5, 2.0)
	var cen: Dictionary = r["centres"][String(pf["centre"])]
	var tr: Dictionary = pf["trade_rec"]
	var lanes: Dictionary = r["lanes"]
	var plots: Dictionary = r["plots"]
	var style := {"culture": String(pf["culture"]), "biome": String(hm.get("biome", "")), "wealth": wealth}
	var sid := "settlement_%s" % String(hm["id"])
	pat = pat.duplicate()
	var size_k := clampf(float(knobs.get("size", 1.0)), 0.5, 1.5)
	pat["arm_m"] = float(pat.get("arm_m", 60.0)) * spread * size_k   # rural_spread and size: a looser or larger place reaches farther
	pat["ring_m"] = float(pat.get("ring_m", 20.0)) * spread
	# Worldgen v2: the Chronicle's plan sets the size (its homes by households and tier) and the work (its structures);
	# a town's streets reach farther and cross, so its frontage holds it.
	var pwork: Array = plan_work(plan, r) if not plan.is_empty() else []
	if plan_has_market(plan) and String(pf["centre"]) == "market":
		for q in pwork.size():
			if String(pwork[q]["type"]) == "market_cross":
				pwork.remove_at(q)                    # the square's own cross stands in the centre
				break
	var plan_target: int = (plan_homes(plan) + pwork.size()) if not plan.is_empty() else 0
	if plan_target > 0:
		pat["arm_m"] = maxf(float(pat["arm_m"]) * clampf(float(plan_target) / 11.0, 1.2, 3.6), 25.0 + 2.5 * float(plan_target))
		if plan_target >= 16:
			pat["arms"] = "four"                           # a ring or a single street cannot hold a town's frontage
	cx.streets = streets(design, hm, pat, float(lanes["half_width"]))
	var lane_mat := int(F.Mat.get(String((lanes["ground"] as Array)[wealth]), F.Mat.DIRT))
	# ---- the centre: an open pad of its ground, its pieces turned to face the first road.
	var rc := float(cen["radius"])
	var crot := 0
	if not cx.streets.is_empty() and not bool(cx.streets[0]["ring"]):
		crot = SitePlan.quarter(poly_at(cx.streets[0]["points"], 12.0)[0] - c)
	var cmat := int(F.Mat.get(String(cen.get("ground", "")), -1)) if String(cen.get("ground", "")) != "" else -1
	_pad(cx, "c", PackedFloat64Array([c.x, c.y, rc, gy, float(cmat), 0.0, 0.0, 2.0]))
	cx.occupied.append(Rect2(c - Vector2(rc, rc), Vector2(rc, rc) * 2.0))
	var pieces: Array = []
	var n := 0
	for pc: Array in cen["pieces"]:
		var lp := Vector2(float(pc[1]), float(pc[2]))
		var wp := _snap(c + SitePlan.turn(crot, lp))
		var type := String(pc[0])
		var kind := "structure" if r["footprints"].has(type) else "prop"
		_part(cx, "c", "%s_c%d" % [sid, n], kind, type, wp, crot, 31 + n * 7 + cx.s % 97, gy, style)
		pieces.append({"type": type, "pos": wp})
		n += 1
	# Worldgen v2: a place whose homes outnumber its street frontage grows back lanes (a cross lane off the street, then a
	# lane parallel to it one plot-row behind): the second row of homes faces them, and blocks form where they meet.
	if plan_target > 0:
		var spc0 := lerpf(float(pat["spacing"][0]), float(pat["spacing"][1]), float(wealth) / 3.0) * spread
		for bl: Dictionary in back_lanes(cx, rc, spc0, int(pat.get("sides", 2)), plan_target, float(lanes["half_width"]), plots):
			cx.streets.append(bl)
	# ---- streets: synthetic lanes become pads (real roads keep their beds).
	for si in cx.streets.size():
		var st: Dictionary = cx.streets[si]
		if bool(st["real"]):
			continue
		var pts: PackedVector2Array = st["points"]
		var L := poly_len(pts)
		var k := 0.0
		while k <= L:
			var at: Vector2 = poly_at(pts, k)[0]
			var pad := PackedFloat64Array([snappedf(at.x, 0.25), snappedf(at.y, 0.25), float(st["half_width"]), _street_y(cx, st, at), float(lane_mat), 0.0, 0.0, float(lanes["apron_m"])])
			if cx.pads_ok(pad):
				_pad(cx, _group(cx, at, si, k), pad)
			k += float(lanes["step_m"])
	# The arrival, known before any plot: the lines from it to the landmark and the inn are kept clear (plots.sight_m wide).
	var arrival := _arrival(design, hm, c, cx.streets)
	var sight_half := float(plots.get("sight_m", 0.0)) * 0.5 * spread
	var sight_to: Array[Vector2] = []                # the landmark and the inn, once they stand
	# ---- plots along the frontages, round-robin over the streets so every street grows.
	var target := int((plots["count"] as Array)[wealth])
	var pop := int(hm.get("population", 0))
	if pop > 0:
		target = clampi(int(round(float(target) * clampf(float(pop) / 100.0, 0.6, 1.4))), 4, 22)
	target = clampi(int(round(float(target) * clampf(float(knobs.get("size", 1.0)), 0.5, 1.5))), 4, 24)
	if plan_target > 0:
		target = plan_target
	var spacing := lerpf(float(pat["spacing"][0]), float(pat["spacing"][1]), float(wealth) / 3.0) * spread
	var setback := lerpf(float(pat["setback"][0]), float(pat["setback"][1]), float(wealth) / 3.0)
	var sides := int(pat.get("sides", 2))
	var strand_side := 1.0 if RealmRng.draw_f01(cx.s, cx.ent, S_PLOTS, 999) < 0.5 else -1.0
	var cursors: Array = []
	for st2: Dictionary in cx.streets:
		cursors.append(0.0 if bool(st2["ring"]) else float(st2.get("from_m", rc + 3.0)))
	var work: Array = (tr.get("work", []) as Array).duplicate()
	if not pwork.is_empty():
		var pw: Array = pwork.map(func(x: Dictionary) -> String: return String(x["type"]))
		for t0: Variant in work:
			if not pw.has(String(t0)):
				pw.append(String(t0))                      # the trade's own work after the plan's
		work = pw
	if String(pf.get("landmark", "")) != "":
		work.insert(0, String(pf["landmark"]))            # the thing worth the ride stands first, nearest the centre
	var road_count := int(pf["fit"].get("road_count", 0))
	if road_count >= int(plots["inn_roads"]) and wealth >= int(plots.get("inn_wealth", 1)) and not work.has("tavern"):
		work.insert(1 if not work.is_empty() else 0, "tavern")
	var homes: Array = (tr.get("homes", ["cottage"]) as Array).duplicate()
	if wealth >= 3 and not homes.has("townhouse"):
		homes.append("townhouse")
	if wealth == 0:
		homes.erase("townhouse")
		homes.erase("shop_house")
	var buildings: Array = []
	var fields: Array = []
	var lamps: Array = []
	# Looks (SETTLEMENTS.md 18): no look on more than `looks.max_each` buildings of the place; the inn its variant's model.
	var looks := looks_for(r, String(hm.get("biome", "")), String(pf["trade"]), cx.s, cx.ent)
	var look_models: Array = (r.get("looks", {}) as Dictionary).get("models", [])
	var look_max := int((r.get("looks", {}) as Dictionary).get("max_each", 2))
	var look_used := {}
	var look_next := 0
	var inn_v: Dictionary = pf.get("inn", {})
	var tries := 0
	var head_since := 0
	var open := range(cx.streets.size())
	# A trade's water work (trades[].work_by_water: the fishery) waits for a frontage near the river: within
	# plots.water_slack_m of the street point nearest it, at most plots.water_patience tries, never past the room left.
	var by_water: Array = tr.get("work_by_water", [])
	var water_best := INF
	if not by_water.is_empty():
		for st_w: Dictionary in cx.streets:
			var pts_w: PackedVector2Array = st_w["points"]
			var kw := 0.0 if bool(st_w["ring"]) else rc + 3.0
			while kw <= poly_len(pts_w):
				var pw: Vector2 = poly_at(pts_w, kw)[0]
				water_best = minf(water_best, float(RegionPlan.river_at(cx.design.plan, pw.x, pw.y)["edge_m"]))
				kw += 4.0
	var water_slack := float(plots.get("water_slack_m", 18.0))
	var water_patience := int(plots.get("water_patience", 60))
	# Worldgen v2: the plan's districts as areas of the place (settlement_rules.json "districts"): each takes a main street
	# (its back lanes with it), its work waits a while for a frontage there (homes go up elsewhere meanwhile), and the
	# homes on it are the district's kinds. A sacked place's last main street is its burned district: those homes stand
	# in the rebuilt look (newer walls and roofs) with the year of the sack.
	var dcfg: Dictionary = r.get("districts", {}) if not plan.is_empty() else {}
	var street_district := {}
	var district_of_type := {}
	var burned_streets := {}
	var burned_since := 0
	if not dcfg.is_empty():
		var mains: Array[int] = []
		for i in cx.streets.size():
			if not bool(cx.streets[i]["ring"]) and not bool(cx.streets[i].get("back", false)):
				mains.append(i)
		var dl: Array = plan.get("districts", [])
		for i in mini(dl.size(), mains.size()):
			street_district[mains[i]] = String(dl[i])
			for t: Variant in (dcfg.get("types", {}) as Dictionary).get(String(dl[i]), []):
				district_of_type[String(t)] = String(dl[i])
		for q: Variant in plan.get("quarters", []):
			if String((q as Dictionary).get("name", "")) == "burned_district":
				burned_since = maxi(burned_since, int((q as Dictionary).get("since", 0)))
		if burned_since != 0 and mains.size() > 1:
			burned_streets[mains[mains.size() - 1]] = true
		for i in cx.streets.size():
			var src := int(cx.streets[i].get("src", -1))
			if src >= 0:
				if street_district.has(src):
					street_district[i] = street_district[src]
				if burned_streets.has(src):
					burned_streets[i] = true
	var d_patience := int(dcfg.get("patience", 16))
	var rebuilt_look: Dictionary = dcfg.get("rebuilt_look", {})
	while buildings.size() < target and not open.is_empty() and tries < maxi(400, target * 30):
		tries += 1
		var waits := not work.is_empty() and by_water.has(String(work[0])) and tries - head_since <= water_patience
		var head_d := String(district_of_type.get(String(work[0]), "")) if not work.is_empty() and not by_water.has(String(work[0])) else ""
		if not work.is_empty() and tries - head_since > (water_patience + 24 if by_water.has(String(work[0])) else d_patience + 24 if head_d != "" else 24):
			cx.miss("dropped_" + String(work[0]))       # no room for it here: the next one tries
			work.remove_at(0)
			head_since = tries
		var si2: int = open[tries % open.size()]
		var st3: Dictionary = cx.streets[si2]
		var pts2: PackedVector2Array = st3["points"]
		var L2 := poly_len(pts2)
		var s_at: float = cursors[si2]
		if s_at > L2 - 2.0:
			open.erase(si2)
			continue
		# Uneven steps and setbacks (plots.jitter_step, jitter_setback_m): a street grown house by house, not ruled.
		var jit := RealmRng.draw_f01(cx.s, cx.ent, S_PLOTS, 2000 + tries) * 2.0 - 1.0
		cursors[si2] = s_at + spacing * (0.5 if sides == 2 else 1.0) * (1.0 + float(plots.get("jitter_step", 0.0)) * jit)
		var setback_j := setback + float(plots.get("jitter_setback_m", 0.0)) * spread * RealmRng.draw_f01(cx.s, cx.ent, S_PLOTS, 3000 + tries)
		var pa: Array = poly_at(pts2, s_at)
		var p0: Vector2 = pa[0]
		var tg: Vector2 = pa[1]
		var side := 1.0
		if sides == 2:
			side = 1.0 if int(round(s_at / maxf(spacing * 0.5, 0.1))) % 2 == 0 else -1.0
		elif bool(st3["ring"]):
			side = 1.0 if Vector2(-tg.y, tg.x).dot(p0 - c) > 0.0 else -1.0
		else:
			side = strand_side
		var nrm := Vector2(-tg.y, tg.x) * side
		var role := "home"
		var type2 := ""
		var far_water := waits and float(RegionPlan.river_at(cx.design.plan, p0.x, p0.y)["edge_m"]) > water_best + water_slack
		# Not the head's district street yet: a home goes up here meanwhile (never past the room left).
		far_water = far_water or (head_d != "" and String(street_district.get(si2, "")) != head_d and tries - head_since <= d_patience)
		if far_water and buildings.size() + work.size() >= target:
			cx.miss("water_wait")                         # the last room is the water work's: this frontage stays open
			continue
		if not work.is_empty() and not far_water:
			type2 = String(work[0])
			role = "inn" if (type2 == "tavern" or type2 == "inn" or type2 == "wayside_inn") else "landmark" if type2 == String(pf.get("landmark", "")) else "work"
		else:
			var hl: Array = homes
			var dh: Array = (dcfg.get("homes", {}) as Dictionary).get(String(street_district.get(si2, "")), [])
			if not dh.is_empty():
				hl = dh.filter(func(h: Variant) -> bool: return (r["footprints"] as Dictionary).has(String(h)))
				if hl.is_empty():
					hl = homes
			var hi := mini(int(RealmRng.draw_f01(cx.s, cx.ent, S_MIX, buildings.size()) * hl.size()), hl.size() - 1)
			type2 = String(hl[hi])
		var model := type2
		if role == "inn" and String(inn_v.get("model", "")) != "":
			model = String(inn_v["model"])
		var fp: Array = r["footprints"].get(model, [3.6, 4.2])
		var half := Vector2(float(fp[0]), float(fp[1]))
		var rot := SitePlan.quarter(-nrm)
		var wh := _world_half(half, rot)
		var e := absf(nrm.x) * wh.x + absf(nrm.y) * wh.y
		var bc := _snap(p0 + nrm * (float(st3["half_width"]) + setback_j + e))
		var foot := Rect2(bc - wh, wh * 2.0)
		var grown := foot.grow(float(plots["gap_m"]))
		if not cx.free_rect(grown):
			cx.miss("taken")
			# plots.retry_step_m (settle lane): a plot that meets its neighbour slides along by that much and tries again,
			# instead of skipping a whole step: a tight street stays tight past a wide house. Absent: as before.
			var rs := float(plots.get("retry_step_m", 0.0))
			if rs > 0.0:
				cursors[si2] = minf(float(cursors[si2]), s_at + rs)
			continue
		if not cx.street_clear(foot.grow(float(plots["road_clear_m"])), 0.0):
			cx.miss("street")
			continue
		if not cx.dry(foot):
			cx.miss("wet")
			continue
		if sight_half > 0.0 and sight_to.any(func(tgt: Vector2) -> bool: return _crosses(foot.grow(sight_half), arrival, tgt)) \
				and (role == "home" or tries - head_since <= 12):
			cx.miss("sight")                              # the views from the arrival to the landmark and the inn stay open
			continue
		var y: Variant = cx.level(foot.grow(1.0))
		if y == null:
			cx.miss("relief")
			continue
		# A home needs level ground round it for its yard (the dressing's ringed yard and garden).
		if role == "home" and cx.level(foot.grow(float(plots.get("yard_room_m", 0.0))), float(plots.get("yard_relief_m", 1.5))) == null:
			cx.miss("yard_relief")
			continue
		var door := bc + SitePlan.turn(rot, Vector2(0.0, half.y))
		var edge := p0 + nrm * float(st3["half_width"])
		var sy := _street_y(cx, st3, edge)
		var plen := door.distance_to(edge)
		if absf(float(y) - sy) > maxf(plen, 1.0) * float(plots["path_grade"]) + 0.25:
			cx.miss("grade")
			continue
		var pads := PackedFloat64Array()
		var path_pts := PackedVector2Array()
		var steps := maxi(1, int(ceil(plen / 1.0)))
		var bmat := float(F.Mat.YARD) if role != "home" and bool(plots.get("yard_rect", true)) else -1.0      # false: the dressing lays worn ground instead
		pads.append_array(PackedFloat64Array([bc.x, bc.y, 0.0, float(y), bmat, wh.x + 1.0, wh.y + 1.0, 2.5]))
		# The door path is laid after the plot's pad (a later pad's material wins), and starts under the house: the
		# rules' footprints are larger than the grown prefabs (SettlementDoors), so a path begun at the footprint's
		# edge stopped metres short of the real doorway. A pad shows its material only 0.5 m inside its rim, hence
		# the half width (plots.path_half_m): at 0.75 the path was a row of single stones.
		var path_r := float(plots.get("path_half_m", 1.25))
		var inward := (bc - door).normalized()
		for k1 in range(mini(int(ceil(float(plots.get("path_inset_m", 4.0)))), int(floor(half.y))), -1, -1):
			var pi := door + inward * float(k1)
			pads.append_array(PackedFloat64Array([snappedf(pi.x, 0.25), snappedf(pi.y, 0.25), path_r, float(y), float(F.Mat.DIRT), 0.0, 0.0, 0.75]))
			path_pts.append(Vector2(snappedf(pi.x, 0.25), snappedf(pi.y, 0.25)))
		for k2 in range(1, steps + 1):
			var t := float(k2) / float(steps)
			var pp := door.lerp(edge, t)
			pads.append_array(PackedFloat64Array([snappedf(pp.x, 0.25), snappedf(pp.y, 0.25), path_r, snappedf(lerpf(float(y), sy, t), 0.25), float(F.Mat.DIRT), 0.0, 0.0, 0.75]))
			path_pts.append(Vector2(snappedf(pp.x, 0.25), snappedf(pp.y, 0.25)))
		if not cx.pads_ok(pads):
			cx.miss("pad")
			continue
		var g := _group(cx, bc, si2, s_at)
		var bid := "%s_b%d" % [sid, buildings.size()]
		var look := {}
		var bstyle := style
		if look_models.has(model) and not looks.is_empty():
			# the first look under its cap, from where the last one left off; past every cap the round begins again
			for _k in looks.size():
				var lk: Dictionary = looks[look_next % looks.size()]
				look_next += 1
				if int(look_used.get("%s/%s" % [lk["walls"], lk["roof"]], 0)) < look_max:
					look = lk
					break
			if look.is_empty():
				look = looks[look_next % looks.size()]
				look_next += 1
				cx.miss("look_repeat")
			var lkey := "%s/%s" % [look["walls"], look["roof"]]
			look_used[lkey] = int(look_used.get(lkey, 0)) + 1
			bstyle = style.duplicate()
			bstyle["look"] = look.duplicate()
		var burned := burned_streets.has(si2) and role == "home"
		if burned and look_models.has(model) and not rebuilt_look.is_empty():
			# Rebuilt after the sack: the newer walls and roofs, by the house's own draw.
			var rw: Array = rebuilt_look.get("walls", ["brick"])
			var rr: Array = rebuilt_look.get("roofs", ["slate"])
			var dr := RealmRng.draw_f01(cx.s, cx.ent, S_MIX, 5000 + buildings.size())
			look = {"walls": String(rw[mini(int(dr * rw.size()), rw.size() - 1)]), "roof": String(rr[mini(int(dr * 7.0 * rr.size()) % rr.size(), rr.size() - 1)])}
			bstyle = style.duplicate()
			bstyle["look"] = look.duplicate()
		_pad(cx, g, pads)
		_part(cx, g, bid, "structure", model, bc, rot, 101 + buildings.size() * 13 + (cx.s % 89), float(y), bstyle)
		cx.occupied.append(grown)
		if role == "landmark" or role == "inn":
			sight_to.append(bc)
		if not work.is_empty() and not far_water:
			work.remove_at(0)
			head_since = tries
		var across := absf(tg.x) * wh.x + absf(tg.y) * wh.y
		buildings.append({"id": bid, "type": type2, "model": model, "look": look, "role": role, "pos": bc, "rot": rot, "y": float(y), "half": wh,
			"door": door, "street": si2, "group": g, "edge": edge, "front": -nrm, "tangent": tg,
			"plot_depth": setback_j + 2.0 * e + float(plots["yard_depth_m"]), "plot_half": across + float(plots["gap_m"]),
			"path": path_pts, "path_half_m": path_r, "yard": Rect2(), "field": Rect2()})
		if street_district.has(si2):
			buildings[buildings.size() - 1]["district"] = String(street_district[si2])
		if burned:
			buildings[buildings.size() - 1]["quarter"] = "burned_district"
			buildings[buildings.size() - 1]["since"] = burned_since
		for q2 in pwork.size():                          # the plan's year it stood from and what befell it
			if role != "home" and String(pwork[q2]["type"]) == type2:
				buildings[buildings.size() - 1]["since"] = int(pwork[q2]["since"])
				buildings[buildings.size() - 1]["fate"] = pwork[q2]["fate"]
				pwork.remove_at(q2)
				break
		# A yard piece beside the house, and a field behind it for farming trades on the outer half.
		var yard: Array = tr.get("yard", [])
		if not yard.is_empty():
			var yt := String(yard[buildings.size() % yard.size()])
			var yside := Vector2(-nrm.y, nrm.x) * (1.0 if buildings.size() % 2 == 0 else -1.0)
			# plots.yard_half_m (settle lane): a yard piece's own half size where it is larger than the 1.75 m default
			# (the 12 m shepherd fold stood across a neighbour's door path once the plots were close).
			var yh := float((plots.get("yard_half_m", {}) as Dictionary).get(yt, 1.75))
			var yp := _snap(bc + yside * (absf(yside.x) * wh.x + absf(yside.y) * wh.y + 0.75 + yh))
			var yr := Rect2(yp - Vector2(yh, yh), Vector2(yh, yh) * 2.0)
			var on_path := false
			for ob: Dictionary in buildings:
				for pp: Vector2 in ob["path"]:
					if yr.grow(float(ob["path_half_m"]) + 0.5).has_point(pp):
						on_path = true
			if not on_path and cx.free_rect(yr) and cx.street_clear(yr, 0.75) and cx.dry(yr):
				var yy: Variant = cx.level(yr)
				if yy != null:
					var ypad := PackedFloat64Array([yp.x, yp.y, yh, float(yy), -1.0, 0.0, 0.0, 1.0])
					if cx.pads_ok(ypad):
						_pad(cx, g, ypad)
						_part(cx, g, bid + "_yard", "prop", yt, yp, rot, 7 + buildings.size(), float(yy), {})
						cx.occupied.append(yr)
						buildings[-1]["yard"] = yr
		if bool(tr.get("fields", false)) and bc.distance_to(c) > rc + 18.0:
			var fs: Array = plots["field"]
			var fh := Vector2(float(fs[0]), float(fs[1])) * 0.5
			var fwh := _world_half(fh, rot)
			var fe := absf(nrm.x) * fwh.x + absf(nrm.y) * fwh.y
			var fc := _snap(bc + nrm * (e + float(plots["yard_depth_m"]) + fe))
			var fr := Rect2(fc - fwh, fwh * 2.0)
			if cx.free_rect(fr) and cx.street_clear(fr, 1.0) and cx.dry(fr):
				var fy: Variant = cx.level(Rect2(fc - Vector2(1.5, 1.5), Vector2(3, 3)))
				if fy != null:
					fields.append(fr)
					cx.occupied.append(fr)
					var ft := "field_corner_scarecrow" if fields.size() % 2 == 1 else "hay_rick_and_wain"
					var fpad := PackedFloat64Array([fc.x, fc.y, 2.0, float(fy), -1.0, 0.0, 0.0, 1.5])
					if cx.pads_ok(fpad):
						_pad(cx, g, fpad)
						_part(cx, g, bid + "_field", "prop", ft, fc, rot, 3 + fields.size(), float(fy), {})
					buildings[-1]["field"] = fr
	# ---- the wall ring (worldgen v2, plan.walls): round everything built, gates where the streets go out.
	var ring := {}
	if not plan.is_empty() and String((plan.get("walls", {}) as Dictionary).get("type", "none")) != "none" and not buildings.is_empty():
		ring = wall_ring(cx, buildings, fields, String((plan["walls"] as Dictionary)["type"]), sid, style)
	# ---- lamps on the streets (not in a poor place), every so many metres, kept off the plots.
	if wealth >= int(plots["lamp_from"]):
		for si3 in cx.streets.size():
			var st4: Dictionary = cx.streets[si3]
			var pts3: PackedVector2Array = st4["points"]
			var L3 := poly_len(pts3)
			var k3 := rc + 4.0 if not bool(st4["ring"]) else 3.0
			var alt := 1.0
			while k3 < minf(L3, 60.0):
				var pa3: Array = poly_at(pts3, k3)
				var tg3: Vector2 = pa3[1]
				var lp2 := _snap((pa3[0] as Vector2) + Vector2(-tg3.y, tg3.x) * alt * (float(st4["half_width"]) + 0.9))
				var lr := Rect2(lp2 - Vector2(0.5, 0.5), Vector2(1, 1))
				if cx.free_rect(lr) and cx.dry(lr) and cx.street_clear(lr, 0.2):
					var ly: Variant = cx.level(lr)
					if ly != null:
						var lpad := PackedFloat64Array([lp2.x, lp2.y, 0.75, float(ly), -1.0, 0.0, 0.0, 0.75])
						if cx.pads_ok(lpad):
							var g3 := _group(cx, lp2, si3, k3)
							_pad(cx, g3, lpad)
							_part(cx, g3, "%s_l%d" % [sid, lamps.size()], "prop", "lamp_post", lp2, 0, 1 + lamps.size(), float(ly), {})
							lamps.append(lp2)
							cx.occupied.append(lr)
				alt = -alt
				k3 += float(plots["lamp_every_m"])
	# ---- group the parts and pads into sites (PADS.md 2: each within reach of its centre, owned by its block).
	var groups := {}
	for it: Dictionary in cx.items:
		var gk := String(it["group"])
		if not groups.has(gk):
			groups[gk] = {"parts": [], "pads": PackedFloat64Array(), "pts": PackedVector2Array()}
		var gd: Dictionary = groups[gk]
		var gpts: PackedVector2Array = gd["pts"]
		if it.has("part"):
			(gd["parts"] as Array).append(it["part"])
			gpts.append(it["part"]["pos"])
		else:
			var pp2: PackedFloat64Array = it["pads"]
			var gpads: PackedFloat64Array = gd["pads"]
			gpads.append_array(pp2)
			gd["pads"] = gpads
			for q in range(0, pp2.size(), 8):
				gpts.append(Vector2(pp2[q], pp2[q + 1]))
		gd["pts"] = gpts
	var sites: Array = []
	var keys: Array = groups.keys()
	keys.sort()
	var max_reach := 0.0
	for gk2: String in keys:
		var gd2: Dictionary = groups[gk2]
		var pts4: PackedVector2Array = gd2["pts"]
		if pts4.is_empty():
			continue
		var sum := Vector2.ZERO
		for p4 in pts4:
			sum += p4
		var gc := c if gk2 == "c" else _snap(sum / float(pts4.size()))
		var reach := 0.0
		var lo := gc
		var hi2 := gc
		for p5 in pts4:
			reach = maxf(reach, p5.distance_to(gc))
			lo = Vector2(minf(lo.x, p5.x), minf(lo.y, p5.y))
			hi2 = Vector2(maxf(hi2.x, p5.x), maxf(hi2.y, p5.y))
		max_reach = maxf(max_reach, reach)
		var keep_rects: Array = []
		var keep_clear: Array = []
		for pr: Dictionary in gd2["parts"]:
			if String(pr["kind"]) == "structure":
				var fpp: Array = r["footprints"].get(String(pr["type"]), [3.6, 4.2])
				var whp := _world_half(Vector2(float(fpp[0]), float(fpp[1])), int(pr["rot"]))
				keep_rects.append(Rect2((pr["pos"] as Vector2) - whp - Vector2(1, 1), whp * 2.0 + Vector2(2, 2)))
			else:
				keep_clear.append(Vector3((pr["pos"] as Vector2).x, (pr["pos"] as Vector2).y, 2.0))
		var pads2: PackedFloat64Array = gd2["pads"]
		for q2 in range(0, pads2.size(), 8):
			var rad := pads2[q2 + 2]
			if pads2[q2 + 5] > 0.0:
				keep_rects.append(Rect2(Vector2(pads2[q2] - pads2[q2 + 5], pads2[q2 + 1] - pads2[q2 + 6]), Vector2(pads2[q2 + 5], pads2[q2 + 6]) * 2.0))
			else:
				keep_clear.append(Vector3(pads2[q2], pads2[q2 + 1], rad + 0.5))
		for fr2: Rect2 in fields:
			if fr2.has_point(gc) or gc.distance_to(fr2.get_center()) < 40.0:
				keep_rects.append(fr2)
		var door2 := gc
		for b: Dictionary in buildings:
			if String(b["group"]) == gk2:
				door2 = b["door"]
				break
		sites.append({"id": "%s_%s" % [sid, gk2], "kind": "settlement", "settlement": sid, "pos": gc, "rot": 0,
			"seed": cx.s ^ (cx.ent * 7919 + sites.size()), "y": gy, "half": (hi2 - lo) * 0.5,
			"parts": gd2["parts"], "hedge": PackedVector2Array(), "posts": PackedVector2Array(), "gate": gc,
			"track": PackedVector2Array(), "door": door2, "keep_rects": keep_rects, "keep_clear": keep_clear,
			"pads": pads2, "road": "", "reach": reach})
	var street_recs: Array = []
	var street_len := 0.0
	for st5: Dictionary in cx.streets:
		street_recs.append({"points": st5["points"], "half_width": st5["half_width"], "real": st5["real"], "ring": st5["ring"], "back": bool(st5.get("back", false))})
		street_len += poly_len(st5["points"])
	var rec := {"id": sid, "hamlet_id": String(hm["id"]), "settlement_id": int(hm.get("settlement_id", 0)),
		"name": String(hm.get("name", "")), "pos": c, "radius": float(hm["radius_m"]), "ground_y": gy,
		"culture": String(pf["culture"]), "biome": String(hm.get("biome", "")), "wealth": wealth,
		"trade": String(pf["trade"]), "goods": tr.get("goods", []), "centre": String(pf["centre"]),
		"pattern": String(pf["pattern"]), "landmark": String(pf.get("landmark", "")), "inn": String(inn_v.get("id", "")), "fit": pf["fit"], "buildings": buildings, "centre_pieces": pieces,
		"lamps": lamps, "streets": street_recs, "fields": fields, "sites": sites.map(func(x: Dictionary) -> String: return String(x["id"])),
		"max_reach": max_reach, "misses": cx.why}
	var arr := arrival
	if not plan.is_empty():
		rec["plan"] = {"kind_id": String(plan.get("kind_id", "")), "tier_name": String(plan.get("tier_name", "")),
			"realm": int(plan.get("realm", 0)), "year": int(plan.get("year", 0)), "walls": plan.get("walls", {}),
			"districts": plan.get("districts", []), "quarters": plan.get("quarters", []), "captured": plan.get("captured", []),
			"layout": String(plan.get("layout", "")), "castle": bool(plan.get("castle", false))}
		if not ring.is_empty():
			rec["ring"] = ring
	rec["arrival"] = _snap(arr)
	rec["arrival_look"] = c
	rec["signature"] = signature(rec)
	return {"record": rec, "sites": sites}


## True when the segment a-b passes through `rc` (sampled every 0.5 m).
static func _crosses(rc: Rect2, a: Vector2, b: Vector2) -> bool:
	var n := maxi(1, int(ceil(a.distance_to(b) / 0.5)))
	for i in n + 1:
		if rc.has_point(a.lerp(b, float(i) / float(n))):
			return true
	return false


## Where a traveller arrives at a settlement: on the first real road just inside its edge, looking in (first impression).
static func _arrival(design: RegionDesign, hm: Dictionary, c: Vector2, streets_of: Array) -> Vector2:
	# Inside, so the hamlet the traveller is at (ValleyWorld.hamlet_containing: the plan pad) is this one on arrival.
	# The plan's own road is walked out from the hamlet's node to the first point past the edge (a street inside may
	# stop short of it); without one, the first real street, else due east.
	var arr_m := maxf(float(hm["radius_m"]) - 8.0, float(hm["radius_m"]) * 0.6)
	var arr := c + Vector2(arr_m, 0.0)
	var arr_found := false
	for rd: Dictionary in design.plan.get("roads", []):
		if arr_found:
			break
		var rpts: PackedVector2Array = rd["points"]
		if rpts.size() < 2 or (String(rd.get("from", "")) != String(hm["id"]) and String(rd.get("to", "")) != String(hm["id"])):
			continue
		if String(rd.get("from", "")) != String(hm["id"]):
			rpts = rpts.duplicate()
			rpts.reverse()
		var walked := rpts.duplicate()
		walked.set(0, c)
		if poly_len(walked) < arr_m:
			continue
		for k in range(1, walked.size()):
			if walked[k].distance_to(c) >= arr_m:
				var a0 := walked[k - 1]
				var a1 := walked[k]
				var t := 1.0
				for _i in 24:
					t -= 1.0 / 24.0
					if a0.lerp(a1, t).distance_to(c) < arr_m:
						t += 1.0 / 24.0
						break
				arr = a0.lerp(a1, clampf(t, 0.0, 1.0))
				arr_found = true
				break
	if not arr_found:
		for st6: Dictionary in streets_of:
			if bool(st6["real"]):
				arr = poly_at(st6["points"], minf(arr_m, poly_len(st6["points"])))[0]
				break
	return arr


# ------------------------------------------------------------------ the whole valley

## The plan's dungeon sites get an entrance (rules.entrances: a craft piece by POI, cut into the ground at the site,
## its mouth turned to the trail): sites of kind "entrance" in the design, records in design.entrances
## [{id, plan_site, poi, pos, rot, y, mouth: Vector2, seed}]. A site whose ground is too rough keeps no entrance.
static func plan_entrances(design: RegionDesign) -> Array:
	var r := rules()
	var er: Dictionary = r.get("entrances", {})
	var out: Array = []
	if er.is_empty():
		return out
	for i in (design.plan.get("sites", []) as Array).size():
		var ps: Dictionary = design.plan["sites"][i]
		var c := _snap(ps["pos"])
		var spec: Dictionary = (er.get("by_poi", {}) as Dictionary).get(String(ps.get("poi", "")), er["default"])
		# The way in faces the trail (the road that ends at the site's node), else the nearest road.
		var face := Vector2(0, 1)
		for rd: Dictionary in design.plan.get("roads", []):
			if String(ps.get("node", "")) != "" and (String(rd.get("from", "")) == String(ps["node"]) or String(rd.get("to", "")) == String(ps["node"])):
				var pts: PackedVector2Array = rd["points"]
				var near := pts[1] if pts[0].distance_to(c) < pts[pts.size() - 1].distance_to(c) else pts[pts.size() - 2]
				face = (near - c).normalized()
				break
		var rot := SitePlan.quarter(face)
		var half := _world_half(Vector2(float(spec["half"][0]), float(spec["half"][1])), rot)
		var front := SitePlan.turn(rot, Vector2(0, 1))
		var fm := float(spec.get("forecourt_m", 5.0))
		var lo := INF
		var hi := -INF
		for v: Vector2 in [c, c + half, c - half, c + Vector2(half.x, -half.y), c + Vector2(-half.x, half.y), c + front * (half.y + fm)]:
			var h := design.sample_height(v.x, v.y)
			lo = minf(lo, h)
			hi = maxf(hi, h)
		if hi - lo > float(er.get("relief_m", 3.0)):
			continue
		var y := snappedf((lo + hi) * 0.5, 0.25)
		var mouth := c + front * (half.y + fm * 0.5)
		var pads := PackedFloat64Array([c.x, c.y, 0.0, y, -1.0, half.x, half.y, 3.0,
			mouth.x, mouth.y, fm * 0.6, y, float(F.Mat.DIRT), 0.0, 0.0, 2.0])
		var ok := true
		for p in range(0, pads.size(), 8):
			ok = ok and RegionSites.pad_allowed(design, pads, p)
		if not ok:
			continue
		var id := "entrance_%s" % String(ps["id"])
		var sd := int(ps.get("seed", i)) & 0x7fffffff
		var part := {"id": id + "_arch", "kind": "prop", "type": String(spec["type"]), "pos": c, "rot": rot, "seed": 59 + (sd % 7), "y": y}
		design.sites.append({"id": id, "kind": "entrance", "pos": c, "rot": rot, "seed": sd, "y": y, "half": half,
			"parts": [part], "hedge": PackedVector2Array(), "posts": PackedVector2Array(), "gate": mouth,
			"track": PackedVector2Array(), "door": mouth, "keep_rects": [Rect2(c - half - Vector2(1, 1), half * 2.0 + Vector2(2, 2))],
			"keep_clear": [Vector3(mouth.x, mouth.y, fm)], "pads": pads, "road": "", "reach": half.length() + fm})
		design.site_pads.append_array(pads)
		out.append({"id": id, "plan_site": String(ps["id"]), "poi": String(ps.get("poi", "")), "pos": c, "rot": rot, "y": y, "mouth": mouth, "seed": sd})
	return out


## Plans every outlying settlement and adds their sites and pads to the design (RegionSites.plan calls it).
## Returns the settlement records (also stored in design.settlement_recs). Dungeon entrances come first.
static func plan_all(design: RegionDesign, facts: Dictionary = {}, knobs: Dictionary = {}) -> Array:
	design.entrances = plan_entrances(design)
	var recs: Array = []
	for pf: Dictionary in profiles(design, facts, knobs):
		var out := plan_one(design, pf, knobs)
		recs.append(out["record"])
		for st: Dictionary in out["sites"]:
			design.sites.append(st)
			design.site_pads.append_array(st["pads"])
	return recs


## A form signature (SETTLEMENTS.md section 3): what a level designer would call its shape, as numbers.
static func signature(rec: Dictionary) -> Dictionary:
	var c: Vector2 = rec["pos"]
	var bs: Array = rec["buildings"]
	var dsum := 0.0
	var orient := [0, 0, 0, 0]
	var lo := c
	var hi := c
	for b: Dictionary in bs:
		var p: Vector2 = b["pos"]
		dsum += p.distance_to(c)
		orient[int(b["rot"]) & 3] += 1
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	var nn := 0.0
	for i in bs.size():
		var best := INF
		for j in bs.size():
			if i != j:
				best = minf(best, (bs[i]["pos"] as Vector2).distance_to(bs[j]["pos"]))
		if best < INF:
			nn += best
	var ext := hi - lo
	var types := {}
	var models := {}
	for b2: Dictionary in bs:
		types[String(b2["type"])] = int(types.get(String(b2["type"]), 0)) + 1
		var mk := model_key(b2)
		models[mk] = int(models.get(mk, 0)) + 1
	var slen := 0.0
	for st: Dictionary in rec["streets"]:
		slen += poly_len(st["points"])
	return {"pattern": rec["pattern"], "centre": rec["centre"], "trade": rec["trade"], "buildings": bs.size(),
		"mean_dist": snappedf(dsum / maxf(float(bs.size()), 1.0), 0.5),
		"mean_nn": snappedf(nn / maxf(float(bs.size()), 1.0), 0.5),
		"aspect": snappedf(maxf(ext.x, ext.y) / maxf(minf(ext.x, ext.y), 1.0), 0.05),
		"orient": orient, "types": types, "models": models, "street_m": snappedf(slen, 1.0), "streets": (rec["streets"] as Array).size()}


## What a building looks like from the street: its grown model and its look ("cottage plank/shingle"); the rule of
## SETTLEMENTS.md 18 counts these.
static func model_key(b: Dictionary) -> String:
	var lk: Dictionary = b.get("look", {})
	var m := String(b.get("model", b.get("type", "")))
	return m if lk.is_empty() else "%s %s/%s" % [m, String(lk.get("walls", "")), String(lk.get("roof", ""))]


## The plots of a settlement for the dressing pass (SETTLEMENTS.md 18; the signature is in docs/cloud/STATUS_F.md):
## one Dictionary per building, in rec.buildings order. Pure: computed from the record alone.
static func plots_of(rec: Dictionary) -> Array:
	var out: Array = []
	for b: Dictionary in rec.get("buildings", []):
		if not b.has("edge"):
			continue
		var edge: Vector2 = b["edge"]
		var fr: Vector2 = b["front"]
		var tg: Vector2 = b["tangent"]
		var nrm := -fr
		var hw := float(b["plot_half"])
		var dp := float(b["plot_depth"])
		var poly := PackedVector2Array([edge - tg * hw, edge + tg * hw, edge + tg * hw + nrm * dp, edge - tg * hw + nrm * dp])
		var area := 0.0
		for i in 4:
			area += poly[i].x * poly[(i + 1) % 4].y - poly[(i + 1) % 4].x * poly[i].y
		if area < 0.0:
			poly.reverse()
		var pos: Vector2 = b["pos"]
		var half: Vector2 = b["half"]
		var house := PackedVector2Array([pos + Vector2(-half.x, -half.y), pos + Vector2(half.x, -half.y), pos + Vector2(half.x, half.y), pos + Vector2(-half.x, half.y)])
		var door: Vector2 = b["door"]
		var keep: Array = [Rect2(pos - half, half * 2.0).grow(0.5), Rect2(door + fr - Vector2(1, 1), Vector2(2, 2))]
		var pr := float(b.get("path_half_m", 1.25))
		for pp: Vector2 in b.get("path", PackedVector2Array()):
			keep.append(Rect2(pp - Vector2(pr, pr), Vector2(pr, pr) * 2.0))
		var strip := Rect2(edge - tg * hw, Vector2.ZERO).expand(edge + tg * hw).expand(edge + nrm * 0.75 - tg * hw).expand(edge + nrm * 0.75 + tg * hw)
		keep.append(strip)
		out.append({"id": String(b["id"]), "settlement": String(rec.get("id", "")), "role": String(b.get("role", "")),
			"type": String(b["type"]), "model": String(b.get("model", b["type"])), "trade": String(rec.get("trade", "")),
			"look": (b.get("look", {}) as Dictionary).duplicate(), "y": float(b["y"]), "front": fr, "poly": poly, "house": house,
			"door": door, "door_cell": Vector2i(floori(door.x / 0.5), floori(door.y / 0.5)), "path": b.get("path", PackedVector2Array()),
			"path_half_m": pr, "street": int(b["street"]), "street_edge": edge, "yard": b.get("yard", Rect2()),
			"field": b.get("field", Rect2()), "keep_free": keep})
	return out


## How unlike two signatures are (0 = the same shape): pattern and centre count 1 each, then the numbers.
static func form_distance(a: Dictionary, b: Dictionary) -> float:
	var d := 0.0
	d += 1.0 if a["pattern"] != b["pattern"] else 0.0
	d += 1.0 if a["centre"] != b["centre"] else 0.0
	d += 0.5 if a["trade"] != b["trade"] else 0.0
	d += absf(float(a["mean_nn"]) - float(b["mean_nn"])) / maxf(float(a["mean_nn"]) + float(b["mean_nn"]), 1.0)
	d += absf(float(a["mean_dist"]) - float(b["mean_dist"])) / maxf(float(a["mean_dist"]) + float(b["mean_dist"]), 1.0)
	d += absf(float(a["aspect"]) - float(b["aspect"])) / maxf(float(a["aspect"]) + float(b["aspect"]), 1.0)
	var oa: Array = a["orient"]
	var ob: Array = b["orient"]
	var na := maxf(float(int(oa[0]) + int(oa[1]) + int(oa[2]) + int(oa[3])), 1.0)
	var nb := maxf(float(int(ob[0]) + int(ob[1]) + int(ob[2]) + int(ob[3])), 1.0)
	for k in 4:
		d += 0.25 * absf(float(oa[k]) / na - float(ob[k]) / nb)
	return d


## The settlement record whose hamlet centre is `pos` (within 1 m), or {}.
static func record_at(recs: Array, pos: Vector2) -> Dictionary:
	for rec: Dictionary in recs:
		if (rec["pos"] as Vector2).distance_to(pos) < 1.0:
			return rec
	return {}


## The settlement a journey starts at (start.place): "" or "hub" none (Belorgard), "hamlet_N" that plan hamlet's,
## "any" one chosen by the seed. {} when there is none such.
static func start_record(design: RegionDesign, want: String) -> Dictionary:
	var recs := design.settlement_recs
	if want == "" or want == "hub" or recs.is_empty():
		return {}
	if want == "any":
		var i := mini(int(RealmRng.draw_f01(design.seed_val, int(rules().get("entity_base", 4300)) + 99, S_PROFILE, 7) * recs.size()), recs.size() - 1)
		return recs[i]
	for rec: Dictionary in recs:
		if String(rec["hamlet_id"]) == want or String(rec["id"]) == want:
			return rec
	return {}
