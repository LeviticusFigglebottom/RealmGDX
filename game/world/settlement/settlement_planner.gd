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
const _HamletTheme := preload("res://world/hamlet/hamlet_theme.gd")
const RegionPlanInputs := preload("res://world/region/region_plan_inputs.gd")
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


## The rules a design's towns are planned by: today's, and for a journey of the first country (RegionSwitch.first) as they were when it
## was begun, else its towns would stand elsewhere at the next opening: no building raised for a duty the plan has none for, no
## footprint for a farmstead or a barn, and a barn is a barn, whatever its people build (docs/cloud/x/roles.md).
static func rules_of(design: RegionDesign) -> Dictionary:
	if design.country_rev >= RegionSwitch.TOWNED:
		return towned_rules()
	if design.country_rev >= RegionSwitch.QUARTERED or Quarter.tool_on and design.country_rev >= RegionSwitch.GROUNDED:
		return quartered_rules()
	var r := first_rules() if RegionSwitch.first(design.country_rev) else shaped_rules() if design.country_rev >= RegionSwitch.GROUNDED else rules()
	return SeatPlan.laid_over(r) if SeatPlan.tool_on else r


## ... and with the villages' own shapes (VillageShape), as a country begun today has them.
static func shaped_rules() -> Dictionary:
	var key := DataRoot.path(RULES_REL) + "#shaped"
	_cache_mutex.lock()
	var kept: Variant = _rules_cache.get(key)
	_cache_mutex.unlock()
	if kept is Dictionary:
		return kept
	var ov := VillageShape.over()
	var r: Dictionary = RegionPlanInputs.laid_over(rules().duplicate(true), ov.get("settlement", {}))
	r = RegionPlanInputs.laid_over(r, PlaceWorks.over().get("settlement", {}))      # cloud CT: which public houses, by people, trade and wealth
	for t: Dictionary in r.get("trades", []):
		if (ov.get("trade_needs", {}) as Dictionary).has(t["id"]):
			t["needs"] = ov["trade_needs"][t["id"]]
	_cache_mutex.lock()
	_rules_cache[key] = r
	_cache_mutex.unlock()
	return r


## ... and made of quarters (Quarter).
static func quartered_rules() -> Dictionary:
	var key := DataRoot.path(RULES_REL) + "#quarters"
	_cache_mutex.lock()
	var kept: Variant = _rules_cache.get(key)
	_cache_mutex.unlock()
	if kept is Dictionary:
		return kept
	var r: Dictionary = RegionPlanInputs.laid_over(shaped_rules().duplicate(true), Quarter.over())
	_cache_mutex.lock()
	_rules_cache[key] = r
	_cache_mutex.unlock()
	return r


## ... and its towns and cities as well (Quarter.towns).
static func towned_rules() -> Dictionary:
	var key := DataRoot.path(RULES_REL) + "#towns"
	_cache_mutex.lock()
	var kept: Variant = _rules_cache.get(key)
	_cache_mutex.unlock()
	if kept is Dictionary:
		return kept
	var r: Dictionary = SeatPlan.laid_over(RegionPlanInputs.laid_over(quartered_rules().duplicate(true), Quarter.towns()))      # ... and a realm's seat is its people's own (cloud CT)
	_cache_mutex.lock()
	_rules_cache[key] = r
	_cache_mutex.unlock()
	return r


static func first_rules() -> Dictionary:
	var key := DataRoot.path(RULES_REL) + "#first"
	_cache_mutex.lock()
	var kept: Variant = _rules_cache.get(key)
	_cache_mutex.unlock()
	if kept is Dictionary:
		return kept
	var r := rules().duplicate(true)
	for tier: String in r.get("tiers", {}):
		if r["tiers"][tier] is Dictionary:
			(r["tiers"][tier] as Dictionary).erase("duties")
	for type: String in ["farmstead", "barn"]:
		(r.get("footprints", {}) as Dictionary).erase(type)
	for people: Variant in (r.get("town_cultures", {}) as Dictionary).values():
		if people is Dictionary:
			((people as Dictionary).get("swap", {}) as Dictionary).erase("barn")
	_cache_mutex.lock()
	_rules_cache[key] = r
	_cache_mutex.unlock()
	return r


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
	# Through DataRoot.load_json so a theme or pack layer is seen (docs/prod/packs/README.md); as shipped it is the
	# same FileAccess + JSON read of the core file, null when the file is missing or not JSON.
	var v: Variant = DataRoot.load_json(DataRoot.biomes_dir().path_join(biome_id + ".json"))
	if v is Dictionary and (v as Dictionary).get("settlement") is Dictionary:
		out = (v as Dictionary)["settlement"]
	_cache_mutex.lock()
	_biome_cache[biome_id] = out
	_cache_mutex.unlock()
	return out


## How warm a land is to build in: frozen, warm, hot, or "" (cool, as at home), by the middle of its own temperatures.
static func land_warmth(biome_id: String) -> String:
	var key := "warmth:" + biome_id
	_cache_mutex.lock()
	var hit: Variant = _biome_cache.get(key)
	_cache_mutex.unlock()
	if hit is String:
		return hit
	var out := ""
	var v: Variant = DataRoot.load_json(DataRoot.biomes_dir().path_join(biome_id + ".json")) if biome_id != "" else null
	if v is Dictionary:
		var t: Array = ((v as Dictionary).get("placement", {}) as Dictionary).get("temperature_c", [])
		if t.size() == 2:
			var mid := (float(t[0]) + float(t[1])) * 0.5
			out = "frozen" if mid <= 1.0 else ("hot" if mid >= 22.0 else ("warm" if mid >= 17.0 else ""))
	_cache_mutex.lock()
	_biome_cache[key] = out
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


## One culture's registry record (data/cultures/<id>.json), {} when there is none.
static func culture_rec(id: String) -> Dictionary:
	_cache_mutex.lock()
	var hit: Variant = _culture_cache.get("rec/" + id)
	_cache_mutex.unlock()
	if hit is Dictionary:
		return hit
	var d: Variant = DataRoot.load_json("cultures/%s.json" % id) if id != "" else null
	var out: Dictionary = d if d is Dictionary else {}
	_cache_mutex.lock()
	_culture_cache["rec/" + id] = out
	_cache_mutex.unlock()
	return out


# ------------------------------------------------------------------ a journey's inputs

const MAX_TIER_WEALTH := {"hamlet": 0, "village": 1, "town": 2, "city": 3, "metropolis": 3}
const SIZE_SCALE := {"many_small": 0.75, "balanced": 1.0, "few_large": 1.3, "one_metropolis": 1.15}


## The settlement settings the planner obeys, from New Journey overrides (schema keys) over the schema's defaults:
## {rural_spread, identity_strength, max_wealth, size}.
static func knobs_from(overrides: Dictionary) -> Dictionary:
	var get_k := func(k: String, dflt: Variant) -> Variant: return overrides.get("settlement." + k, dflt)
	var out := {
		"rural_spread": clampf(float(get_k.call("rural_spread", 1.0)), 0.0, 2.0),
		"identity_strength": clampf(float(get_k.call("identity_strength", 1.0)), 0.0, 2.0),
		"max_wealth": int(MAX_TIER_WEALTH.get(String(get_k.call("max_tier", "city")), 3)),
		"size": float(SIZE_SCALE.get(String(get_k.call("size_distribution", "balanced")), 1.0)),
	}
	var look := LookKnobs.from(overrides)          # the rules that change how things look; none on a default journey
	if not look.is_empty():
		out["look"] = look
	return out


## The Chronicle's facts for the plan's settlements: {settlement id: {culture, prosperity, unrest, founding_reason}}.
static func facts_from(chronicle: Object, plan: Dictionary) -> Dictionary:
	var out := {}
	if chronicle == null or not chronicle.has_method(&"get_settlements"):
		return out
	var ids: Array = (plan.get("inputs", {}) as Dictionary).get("settlement_ids", [])
	var want := {}
	for i: Variant in ids:
		want[int(i)] = true
	var world: Array = chronicle.call(&"get_settlements")
	var seats := {}                       # where a living realm's ruler sits (SeatPlan)
	for rm: Dictionary in chronicle.call(&"get_realms") if chronicle.has_method(&"get_realms") else []:
		if bool(rm.get("alive", false)) and int(rm.get("capital", 0)) != 0:
			seats[int(rm["capital"])] = int(rm["id"])
	for st: Variant in world:
		if not (st is Dictionary) or not want.has(int((st as Dictionary).get("id", 0))):
			continue
		var d: Dictionary = st
		var fr: Variant = d.get("founding_reason", "")
		var f := {"prosperity": float(d.get("prosperity", 0.5)), "unrest": float(d.get("unrest", 0.0)),
			"founding_reason": str(fr) if fr != null else "", "border": _at_border(d, world)}
		if seats.get(int(d["id"]), -1) == int(d.get("owner", 0)):
			f["seat"] = true
		# Worldgen v2: the settlement's own plan (kind, tier, structures, walls, districts, history), "null" on classic.
		if chronicle.has_method(&"get_site_plan_json"):
			var pj: Variant = JSON.parse_string(str(chronicle.call(&"get_site_plan_json", int(d["id"]))))
			if pj is Dictionary:
				f["plan"] = pj
		var folk := CultureRegistry.id_of(_culture_of(chronicle, d))
		if folk != "":
			f["culture"] = folk
		out[int(d["id"])] = f
	return out


## Cloud W: does the nearest other settlement of the world answer to another realm?
static func _at_border(d: Dictionary, world: Array) -> bool:
	var best := 0
	var other: Dictionary = {}
	for o: Variant in world:
		if o is Dictionary and int(o.get("id", 0)) != int(d["id"]):
			var dx := int(o.get("x", 0)) - int(d.get("x", 0))
			var dz := int(o.get("z", 0)) - int(d.get("z", 0))
			var q := dx * dx + dz * dz
			if other.is_empty() or q < best:
				best = q
				other = o
	return int(d.get("owner", 0)) != 0 and int(other.get("owner", 0)) != 0 and int(d["owner"]) != int(other["owner"])


static var _cultures := {}                      # chronicle, settlement and its name -> its people's number
static var _cultures_mutex := Mutex.new()

## The number of the people a settlement is of, -1 when nobody says. It is founded so and never changes: asked of the Chronicle
## once, for the answer comes with the whole of the place written out (some 14 ms a town, for one number, at every arrival).
static func _culture_of(chronicle: Object, row: Dictionary) -> int:
	if not chronicle.has_method(&"get_site_descriptor"):
		return -1
	var key := "%d|%d|%s" % [chronicle.get_instance_id(), int(row["id"]), row.get("name", "")]
	_cultures_mutex.lock()
	var known := int(_cultures.get(key, -1))
	_cultures_mutex.unlock()
	if known >= 0:
		return known
	var sd: Variant = chronicle.call(&"get_site_descriptor", int(row["id"]))
	if not (sd is Dictionary and (sd as Dictionary).has("culture")):
		return -1
	var ci := int((sd as Dictionary)["culture"])
	_cultures_mutex.lock()
	if _cultures.size() > 512:
		_cultures.clear()
	_cultures[key] = ci
	_cultures_mutex.unlock()
	return ci


## What RegionPager.prepare hands the design for a journey: {facts, knobs}.
static func journey_inputs(session: Object, plan: Dictionary, lay_key := "") -> Dictionary:
	var over := {}
	var ch: Object = null
	if session != null:
		var c: Variant = session.get("chronicle")
		ch = c if c is Object else null
		var gs: Variant = session.get("game_session")
		if gs is Object and (gs as Object).get("config_overrides") is Dictionary:
			over = (gs as Object).get("config_overrides")
	var poi_plan := preload("res://world/pois/setpieces/poi_setpiece_plan.gd")
	var out := {"knobs": knobs_from(over), "poi_knobs": poi_plan.knobs_from(over),
		"poi_sites": poi_plan.sites_from(ch, plan), "poi_events": poi_plan.events_from(ch, plan)}
	if plan.has("wide"):
		out["ruined"] = ruined_of(ch, plan)      # as it is today: what befell a town since is what he finds there
	var lay := RegionLay.register(session) if lay_key != "" else null
	# As they stood when the country was first built, not as they stand today (RegionLay).
	out["facts"] = lay.facts(lay_key, func() -> Dictionary: return facts_from(ch, plan)) if lay != null and ch != null else facts_from(ch, plan)
	return out


## The share of each of the plan's towns that lies in ruins now: settlement id -> 0..1. The Chronicle counts the houses a siege, a sack or a
## fire has ruined and nobody has mended (`ruined`), of all its households (some five souls each).
const SOULS_A_HOUSE := 5.0
static func ruined_of(chronicle: Object, plan: Dictionary) -> Dictionary:
	var out := {}
	if chronicle == null or not chronicle.has_method(&"get_settlements"):
		return out
	var want := {}
	for i: Variant in (plan.get("inputs", {}) as Dictionary).get("settlement_ids", []):
		want[int(i)] = true
	for st: Variant in chronicle.call(&"get_settlements"):
		var n := int((st as Dictionary).get("ruined", 0)) if st is Dictionary else 0
		if n > 0 and want.has(int(st["id"])):
			out[int(st["id"])] = clampf(float(n) / maxf(float(int(st.get("population", 0))) / SOULS_A_HOUSE + float(n), 1.0), 0.0, 0.8)
	return out


## Which of a town's homes those are: house id -> "burnt", as many as the share asks for and one at least; the same houses whenever it is
## asked, and more of them when more is ruined. For apply_marks.
static func ruin_marks(rec: Dictionary, share: float, s: int) -> Dictionary:
	var out := {}
	if share <= 0.0:
		return out
	var homes: Array = []
	for b: Dictionary in rec["buildings"]:
		if String((b.get("laid", b) as Dictionary)["role"]) == "home":
			homes.append([RealmRng.draw_f01(s, RealmRng.hash_string(String(b["id"])) & 0x7FFFFFFF, S_PROFILE, 77), String(b["id"])])
	homes.sort()
	for k in mini(maxi(int(round(share * float(homes.size()))), 1), homes.size()):
		out[homes[k][1]] = "burnt"
	return out


# ------------------------------------------------------------------ worldgen v2: the Chronicle's plan of the place

## Structures of a plan that are not raised as plots: walls and gates (the wall ring is its own work), houses (the
## homes are), and the well (the centre has one).
const PLAN_SKIP := ["curtain_wall", "palisade", "gatehouse", "wall_tower", "sea_wall", "earthwork", "cottage", "croft",
	"longhouse", "townhouse", "shop_house", "smithy_house", "well", "farmstead", "barn"]
## How many homes by the plan's tier name: [least, most]; where its households stand in the tier's usual range
## (PLAN_HH) decides inside it, so a place that grew between two jump-ins has more homes.
const PLAN_HOMES := {"farmstead": [2, 5], "hamlet": [6, 15], "village": [14, 32], "town": [44, 76], "city": [90, 150],
	"metropolis": [160, 230], "capital": [170, 240]}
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
	for tbl: Dictionary in [CultureForms.LOT_SIZES, CultureForms.THING_SIZES, PeopleHalls.PIECES, M7StructureBuilder.LOT_SIZES, M8TownStructureBuilder.LOT_SIZES, M8CityStructureBuilder.LOT_SIZES,
			M4StructureBuilder.LOT_SIZES, M5StructureBuilder.LOT_SIZES, M9Structures.LOT_SIZES, M12CraftCivicBuilder.LOT_SIZES,
			M12GrandSacredBuilder.LOT_SIZES]:
		if tbl.has(kn):
			lot = tbl[kn]
			break
	if not (lot is Vector3i):
		return []
	var l: Vector3i = lot
	return [snappedf(float(l.x + 4) / 32.0 + 0.3, 0.1), snappedf(float(l.z + 4) / 32.0 + 0.3, 0.1)]


## The kind that is raised for a word of a town's plan where the rules have "plan_words" (RegionSwitch.TOWNED, from a town up):
## "customs" is a toll house, "lofts" the net lofts of a fishery (tools/worldgen/plan_kinds_lint.py). Elsewhere the word itself.
static func plan_kind(r: Dictionary, plan: Dictionary, word: String) -> String:
	if not r.has("plan_words") or String(plan.get("tier_name", "")) in ["", "farmstead", "hamlet", "village"]:
		return word
	return String((r["plan_words"] as Dictionary).get(word, word))


## The rules with footprints for every structure type the plan asks for that a builder can raise.
static func rules_for_plan(r: Dictionary, plan: Dictionary) -> Dictionary:
	if plan.is_empty():
		return r
	var out := r.duplicate()
	var fps: Dictionary = (r["footprints"] as Dictionary).duplicate()
	for st: Variant in plan.get("structures", []):
		var t := plan_kind(r, plan, String((st as Dictionary).get("type", "")))
		if not fps.has(t) and not PLAN_SKIP.has(t):
			var fp := plan_footprint(t)
			if not fp.is_empty():
				fps[t] = fp
	out["footprints"] = fps
	return out


## The rules with a footprint for each of `types` that a builder can raise and the rules do not name.
static func with_footprints(r: Dictionary, types: Array) -> Dictionary:
	var fps: Dictionary = (r["footprints"] as Dictionary).duplicate()
	for t: String in types:
		if not fps.has(t):
			var fp := plan_footprint(t)
			if not fp.is_empty():
				fps[t] = fp
	var out := r.duplicate()
	out["footprints"] = fps
	return out


## The plan's structures as plot work, required first then typical then optional, each as many times as the plan says
## (at most 3): only types with a footprint, never walls or houses. [{type, since, fate}].
static func plan_work(plan: Dictionary, r: Dictionary) -> Array:
	var out: Array = []
	for need: String in ["required", "typical", "optional"]:
		for st: Variant in plan.get("structures", []):
			var sd: Dictionary = st
			var t := plan_kind(r, plan, String(sd.get("type", "")))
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


## poly_at at 0, `step`, 2 * `step` ... to its end, in one walk along it.
static func poly_steps(poly: PackedVector2Array, step: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var length := poly_len(poly)
	var acc := 0.0
	var i := 1
	var k := 0.0
	while k <= length:
		while i < poly.size() - 1 and acc + poly[i - 1].distance_to(poly[i]) < k:
			acc += poly[i - 1].distance_to(poly[i])
			i += 1
		var l := poly[i - 1].distance_to(poly[i]) if i < poly.size() else 0.0
		out.append(poly[i - 1] + (poly[i] - poly[i - 1]) * clampf((k - acc) / l, 0.0, 1.0) if l > 0.0 else poly_at(poly, k)[0])
		k += step
	return out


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


## A building's (or a piece's) own frame in the world: x across its front, y out of it. A town's houses front their street at
## any angle (`dir`, the way the front looks); a hamlet's stand in quarter turns (`rot`).
static func in_world(b: Dictionary, v: Vector2) -> Vector2:
	if b.has("dir"):
		var f: Vector2 = b["dir"]
		return Vector2(f.y, -f.x) * v.x + f * v.y
	return SitePlan.turn(int(b["rot"]), v)


## Its half sizes in its own frame.
static func own_half(b: Dictionary) -> Vector2:
	if b.has("half_l"):
		return b["half_l"]
	var h: Vector2 = b["half"]
	return h if (int(b["rot"]) & 1) == 0 else Vector2(h.y, h.x)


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
	var r := rules_of(design)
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
		if i < tool_facts.size():
			fx = fx.merged(tool_facts[i], true)
		if String(hm.get("ruled_by", "")) == "governor":      # no capital lies near enough to ride to: the realm's governor has a hall here (RegionPlanner._choose_seat)
			fx = fx.merged({"seat": true}, true)
		if hm.has("of"):                                    # how its village fares, not what stands there: the hall, the smith and the ruins are the village's
			var kept := {}
			for k0: String in ["prosperity", "culture"]:
				if fx.has(k0):
					kept[k0] = fx[k0]
			fx = kept
		var fit := fit_of(design, hm, r)
		if r.has("quarters"):
			fit["wood"] = snappedf(Quarter.wood(design, hm["pos"]), 1.0 / 64.0)
			fit["open"] = 1.0 - float(fit["wood"])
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
			if r.has("quarters"):
				scores.append(Quarter.worth(r, sc, String(t["id"]), fit) * jitter * Quarter.digs(r, bs, String(t["id"])))
			else:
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
			if (out[i]["hamlet"] as Dictionary).has("of") and left.any(func(o: int) -> bool: return not (out[o]["hamlet"] as Dictionary).has("of")):
				continue                           # the villages choose first; their hamlets do what is left to do there
			var sc: Array = out[i]["scores"]
			for t in sc.size():
				if taken_t.has(t) and taken_t.size() < trades.size() and not r.has("quarters"):
					continue
				var worth := float(sc[t])
				if r.has("quarters"):
					worth *= Quarter.beside(r, out, i, String(trades[t]["id"]))
				if worth > best:
					best = worth
					bi = i
					bt = t
		out[bi]["trade"] = String(trades[bt]["id"])
		out[bi]["trade_rec"] = trades[bt]
		taken_t[bt] = true
		left.erase(bi)
	_niches(design, out, trades)
	# Centre and pattern, hamlet by hamlet: centres differ, (pattern, centre) differs from the hub's and each other's.
	var used_c := {}
	var used_p := {}
	var used_l := {}
	var used_f := {String(hub_form.get("pattern", "")) + "|" + String(hub_form.get("centre", "")): true}
	var used_i := {}
	var used_shape := {}
	var kin := {}                                      # culture -> [its towns so far, the walls of the land they took]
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
		if VillageShape.on(r):
			var hm3: Dictionary = pf["hamlet"]
			if int(pf["index"]) < tool_tiers.size():
				hm3 = hm3.merged({"tier": int(tool_tiers[int(pf["index"])])}, true)
			if SettlementTown.tier_of(hm3, plan_of(pf)) == "village":       # no second village of a country has a shape while its ground allows another
				pf["shape"] = VillageShape.pick(r, SettlementCity.culture_rules(r, String(pf["culture"])), VillageShape.lie(design, hm3["pos"]), "", s, int(pf["entity"]), used_shape)
				used_shape[pf["shape"]] = true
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
		# A people has its own few looks. Where it holds more than one town of a valley, each after the first begins with
		# another of them and builds some of its houses with a wall of the land round it (SettlementCity.setup_looks).
		var own: Array = SettlementCity.culture_rules(r, String(pf["culture"])).get("looks", [])
		var of_kin: Array = kin.get_or_add(String(pf["culture"]), [0, []])
		pf["kin"] = int(of_kin[0])
		if int(of_kin[0]) > 0 and not own.is_empty():
			for lk: Dictionary in looks_for(r, String((pf["hamlet"] as Dictionary).get("biome", "")), String(pf["trade"]), s, int(pf["entity"])):
				var wall := String(lk["walls"])
				if not (of_kin[1] as Array).has(wall) and not own.any(func(x: Array) -> bool: return String(x[0]) == wall):
					pf["land_wall"] = wall
					(of_kin[1] as Array).append(wall)
					break
		of_kin[0] = int(of_kin[0]) + 1
	return out


## Cloud W (docs/cloud/w/NICHES.md): what each place lives by. In a country of number TownNiches.FROM or later the niche comes first and
## gives the trade and the goods; in an older one it is read out of the trade the place was built for, and nothing else changes.
static func _niches(design: RegionDesign, out: Array, trades: Array) -> void:
	var bound := design.country_rev < TownNiches.FROM
	var got := TownNiches.plan(TownNiches.places_of(design, out, bound), design.seed_val)
	for i in out.size():
		var n: Dictionary = got[i]
		(out[i] as Dictionary).merge(TownNiches.told(n, out), true)
		if bound or n.is_empty():
			continue
		for t: Dictionary in trades:
			if String(t["id"]) == String(n["trade"]):
				out[i]["trade"] = String(t["id"])
				out[i]["trade_rec"] = t.merged({"goods": n["goods"]}, true)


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
## `lk` (LookKnobs) and `culture`: under content.variety 1 fewer looks, down to one; culture.biome_adaptation under 0.8 puts
## the culture's own walls and roofs in place of the land's, over it the trade's outlandish ones go.
static func looks_for(r: Dictionary, biome: String, trade: String, s: int, ent: int, lk: Dictionary = {}, culture := "") -> Array:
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
	if lk.has("adapt"):
		var ad := LookKnobs.num(lk, "adapt")
		if ad > 0.8:
			bt = {}
		else:
			var arch: Dictionary = culture_rec(culture).get("architecture", {})
			var cw: Array = []
			for w3: Variant in (arch.get("materials_default", {}) as Dictionary).get("walls", []):
				if not cw.has(String(w3)):
					cw.append(String(w3))
			var cr: Array = _culture_roofs(arch)
			var keep := ad / 0.8                                # the share of the land's own looks that stays
			walls = cw + walls.slice(0, int(roundf(float(walls.size()) * keep))).filter(func(w4: String) -> bool: return not cw.has(w4))
			roofs = cr + roofs.slice(0, int(roundf(float(roofs.size()) * keep))).filter(func(r4: String) -> bool: return not cr.has(r4))
			if ad < 0.4:
				bt = {}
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
	if LookKnobs.num(lk, "variety") < 1.0 and not out.is_empty():
		out = out.slice(0, maxi(1, int(roundf(float(out.size()) * LookKnobs.num(lk, "variety")))))
	return out


## A culture's roof styles, the commonest first (architecture.materials_default.roof_styles: [{style, weight}]).
static func _culture_roofs(arch: Dictionary) -> Array:
	var rows: Array = []
	for e: Variant in (arch.get("materials_default", {}) as Dictionary).get("roof_styles", []):
		if e is Dictionary:
			rows.append([float((e as Dictionary).get("weight", 0.0)), String((e as Dictionary).get("style", ""))])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] if a[0] != b[0] else String(a[1]) < String(b[1]))
	var out: Array = []
	for row: Array in rows:
		if row[1] != "" and not out.has(row[1]):
			out.append(row[1])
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


# ------------------------------------------------------------------ the plan of one settlement

class _Ctx:
	extends RefCounted
	static var on_lap := Callable()        # told the name of each step as it ends: only tools/plan_times.gd sets it (a planner reads no clock)

	## What the planning has asked for so far, without a clock: places for a house tried, and points of the land and of the roads
	## looked at. Only counted up; test_settlement_planner sets them to 0 and holds them to a limit.
	static var spots := 0
	static var points := 0

	static func lap(what: String) -> void:
		if on_lap.is_valid():
			on_lap.call(what)

	var design: RegionDesign
	var hm: Dictionary
	var r: Dictionary
	var s := 0
	var ent := 0
	var occupied: Array[Rect2] = []
	var streets: Array = []
	var items: Array = []          # {group, kind: part|pad, ...}
	var level_r := 0.0
	var cell_m := 0.0              # a town's parts group by square cells of this size (SettlementTown), 0: by street
	var why := {}

	func miss(k: String) -> void:
		why[k] = int(why.get(k, 0)) + 1

	func free_rect(rc: Rect2) -> bool:
		for o in occupied:
			if o.intersects(rc):
				return false
		return true

	var _street_bb: Array[Rect2] = []

	## Each street's bounds grown by its half width (a town has many lanes: a point far from one skips it).
	func _bbs() -> Array[Rect2]:
		if _street_bb.size() != streets.size():
			_street_bb.clear()
			for st: Dictionary in streets:
				var pts: PackedVector2Array = st["points"]
				var bb := Rect2(pts[0], Vector2.ZERO)
				for q in pts:
					bb = bb.expand(q)
				_street_bb.append(bb.grow(float(st["half_width"])))
		return _street_bb

	func street_clear(rc: Rect2, margin: float, skip := -1) -> bool:
		var bbs := _bbs()
		var near: Array[int] = []
		var rg := rc.grow(margin + 0.01)
		for i in streets.size():
			if i != skip and bbs[i].intersects(rg):
				near.append(i)
		var step := 1.0 if cell_m > 0.0 else 1.5      # a town samples finer: a road's corner between two samples
		var x := rc.position.x
		while x <= rc.end.x + 0.01:
			var z := rc.position.y
			while z <= rc.end.y + 0.01:
				var p := Vector2(x, z)
				for i in near:
					var st: Dictionary = streets[i]
					if SettlementPlanner.poly_dist(p, st["points"]) < float(st["half_width"]) + margin:
						return false
				var o := PackedFloat64Array()
				o.resize(RegionDesign.O_N)
				points += 1
				design._road(x, z, o)
				if o[RegionDesign.O_ROAD] < margin:
					return false
				z += minf(step, maxf(rc.size.y, 0.5))
			x += minf(step, maxf(rc.size.x, 0.5))
		return true

	const ROADS_M := 500.0         # so far from the place its list of the country's roads reaches
	var _road_parts: Array = []    # [box, points, half width]: the roads near here in lengths of sixteen segments
	var _road_parts_made := false

	## Lies `p` within `m` metres of the edge of any of the plan's roads? Only the lengths near the place are looked at, not the whole country's.
	func by_road(p: Vector2, m: float) -> bool:
		for rp: Array in _roads_here(p, m):
			if (rp[0] as Rect2).grow(float(rp[2]) + m + 0.1).has_point(p) and SettlementPlanner.poly_dist(p, rp[1]) < float(rp[2]) + m:
				return true
		return false

	## Metres from `p` to the middle of the nearest of those roads; `most` where none is nearer.
	func road_m(p: Vector2, most: float) -> float:
		var out := most
		for rp: Array in _roads_here(p, most):
			if (rp[0] as Rect2).grow(out + 0.1).has_point(p):
				out = minf(out, SettlementPlanner.poly_dist(p, rp[1]))
		return out

	func _roads_here(p: Vector2, m: float) -> Array:
		points += 1
		var c: Vector2 = hm["pos"]
		if not _road_parts_made:
			_road_parts_made = true
			for rd: Dictionary in design.plan.get("roads", []):
				var pts: PackedVector2Array = rd["points"]
				for from in range(0, pts.size() - 1, 16):
					var part := pts.slice(from, from + 17)
					var box := Rect2(part[0], Vector2.ZERO)
					for q in part:
						box = box.expand(q)
					if SettlementCity.rect_pt_dist(box, c) < ROADS_M:
						_road_parts.append([box, part, float(rd["half_width"])])
		assert(p.distance_to(c) + m < ROADS_M - 20.0, "asked too far from the place")
		return _road_parts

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
				points += 1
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

	## A town's one ground (SettlementCity): the country's height smoothed over some eight metres, easing into the level middle, the
	## compounds' levels (`flats`: [rect, y]) and the beds of the region's roads. Streets, houses and yards all take theirs from
	## it, so where two meet they agree and no street climbs by more than the smoothed slope.
	var smooth := false
	var land_m := 0.0              # a quarter's ground is cut into its land or made up over it by no more than this (0: as the smoothing has it)
	var dry_y := -INF              # a ground on a bank: never laid lower than this over the water beside it
	var rows := false
	var flats: Array = []
	var mounds: Array = []         # a castle's made ground (SeatPlan.mound)
	var _lay := {}
	var _land := {}                # Vector2i (2 m) -> the country's height there, as long as this place is planned

	func lay_y(p: Vector2) -> float:
		var q := p * 0.5
		var i := int(floor(q.x))
		var j := int(floor(q.y))
		var t := q - Vector2(i, j)
		return lerpf(lerpf(_lay_node(i, j), _lay_node(i + 1, j), t.x), lerpf(_lay_node(i, j + 1), _lay_node(i + 1, j + 1), t.x), t.y)

	func _lay_node(i: int, j: int) -> float:
		var k := Vector2i(i, j)
		if _lay.has(k):
			return _lay[k]
		var p := Vector2(i, j) * 2.0
		var h := 0.0
		for a in range(-2, 3):
			for b in range(-2, 3):
				var at := Vector2i(i + a * 2, j + b * 2)      # its neighbours ask for most of the same points: each is sampled once
				var y: float = _land.get(at, NAN)
				if is_nan(y):
					points += 1
					y = design.sample_height(p.x + float(a) * 4.0, p.y + float(b) * 4.0)
					_land[at] = y
				h += y
		h /= 25.0
		var o := PackedFloat64Array()
		o.resize(RegionDesign.O_N)
		points += 1
		design._road(p.x, p.y, o)
		if o[RegionDesign.O_ROAD] < 14.0:
			h = lerpf(o[RegionDesign.O_BED], h, RegionDesign._ss(1.0, 14.0, o[RegionDesign.O_ROAD]))
		for f: Array in flats:
			var d := SettlementCity.rect_pt_dist(f[0], p)
			if d < 14.0:
				h = lerpf(float(f[1]), h, RegionDesign._ss(2.0, 14.0, d))
		var far := p.distance_to(hm["pos"])
		if far < level_r + 16.0:
			h = lerpf(float(hm["ground_y"]), h, RegionDesign._ss(level_r + 3.0, level_r + 16.0, far))
		if land_m > 0.0:
			var land := design.design_height(p.x, p.y)
			h = clampf(h, land - land_m, land + land_m)
		h = maxf(h, dry_y)
		for mo: Dictionary in mounds:
			h = SeatPlan.mound_y(mo, p, h)
		_lay[k] = h
		return h

	func dry(rc: Rect2) -> bool:
		var m := float(r["plots"]["river_clear_m"])
		for p: Vector2 in [rc.position, rc.end, Vector2(rc.position.x, rc.end.y), Vector2(rc.end.x, rc.position.y), rc.get_center()]:
			if not design.is_dry(p.x, p.y, m):
				return false
		return true

	func pads_ok(pads: PackedFloat64Array) -> bool:
		for p in range(0, pads.size(), 8):
			if not RegionSites.pad_allowed(design, pads, p):
				return false
		return true


## The bed or lane level at street point `p`.
static func _street_y(cx: _Ctx, st: Dictionary, p: Vector2) -> float:
	if cx.smooth:
		return snappedf(cx.lay_y(p), 0.25)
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
	if cx.cell_m > 0.0:
		# a town's many lanes would make a site of every short lane: one site a cell keeps the draws few
		return "g%d_%d" % [int(floor((p.x - c.x) / cx.cell_m)), int(floor((p.y - c.y) / cx.cell_m))]
	return "s%d_%d" % [street_i, int(floor(s_along / 44.0))]


static func _part(cx: _Ctx, group: String, pid: String, kind: String, type: String, pos: Vector2, rot: int, sd: int, y: float, style: Dictionary) -> Dictionary:
	var p := {"id": pid, "kind": kind, "type": type, "pos": pos, "rot": rot & 3, "seed": sd, "y": y}
	if kind == "structure" and not style.is_empty():
		p["style"] = style.duplicate()
	if kind == "structure" and RoomsSwitch.for_site(type) != RoomsSwitch.OLD:
		p["rooms"] = RoomsSwitch.for_site(type)
	cx.items.append({"group": group, "part": p})
	return p


static func _pad(cx: _Ctx, group: String, pads: PackedFloat64Array) -> void:
	cx.items.append({"group": group, "pads": pads})


## Tools only (town_plans, settlement_draw_calls): the tier index of hamlet_1, hamlet_2 ... in turn, as a Chronicle
## record would give it; empty in the game.
static var tool_tiers: Array = []
## Tools only: the shape asked of hamlet_1, hamlet_2 ... in turn (rules "village_shapes"); empty in the game.
static var tool_shapes: Array = []
## Tools only (town_lab, tier_frames): facts laid over hamlet_1, hamlet_2 ...: {culture, prosperity, plan}; empty in the game.
static var tool_facts: Array = []


## Plans one settlement from its profile. Returns {record, sites}.
static func plan_one(design: RegionDesign, pf: Dictionary, knobs: Dictionary = {}) -> Dictionary:
	var plan := plan_of(pf)
	var r := rules_for_plan(rules_of(design), plan)
	var hm: Dictionary = pf["hamlet"]
	var hk := String(hm.get("id", "")).trim_prefix("hamlet_").to_int() - 1
	if hk >= 0 and hk < tool_tiers.size():
		hm = hm.duplicate()
		hm["tier"] = int(tool_tiers[hk])
	if hk >= 0 and hk < tool_shapes.size():
		hm = hm.duplicate()
		hm["shape"] = String(tool_shapes[hk])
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
	# Every place, a farmstead to a capital, is laid out by one plan (SettlementCity, SETTLEMENTS.md 21) with its tier's rules.
	var tier := SettlementTown.tier_of(hm, plan)
	var tw := SettlementTown.tier_rules(r, tier)
	cx.cell_m = float(tw.get("group_cell_m", 40.0))
	var out := SettlementCity.plan(cx, pf, knobs, r, plan, tier, tw)
	if RegionSwitch.first(design.country_rev) and out.get("record") is Dictionary:
		(out["record"] as Dictionary)["first"] = true       # nobody he knows there loses their house (SettlementPeople.vacant_homes)
	return out


## The end of a settlement's plan, the hamlet's and the town's (SettlementCity): the parts and pads grouped into sites, and
## the record. `o`: {sid, town, target, wealth, buildings, pieces, lamps, fields, arrival} and, of a town, {tier, layout,
## net, districts, walls, compounds, square}.
static func finish_place(cx: _Ctx, pf: Dictionary, r: Dictionary, plan: Dictionary, o: Dictionary) -> Dictionary:
	var design := cx.design
	var hm := cx.hm
	var c: Vector2 = hm["pos"]
	var gy := float(hm["ground_y"])
	var sid := String(o["sid"])
	var wealth := int(o["wealth"])
	var tr: Dictionary = pf["trade_rec"]
	var inn_v: Dictionary = pf.get("inn", {})
	var buildings: Array = o["buildings"]
	var pieces: Array = o["pieces"]
	var lamps: Array = o["lamps"]
	var fields: Array = o["fields"]
	var arrival: Vector2 = o["arrival"]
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
			if cx.land_m <= 0.0 and (fr2.has_point(gc) or gc.distance_to(fr2.get_center()) < 40.0):      # (in a quarter the corn stands on it, and its earth keeps the wild off)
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
		street_recs.append({"points": st5["points"], "half_width": st5["half_width"], "real": st5["real"], "ring": st5["ring"]})
		if bool(o["town"]):
			(street_recs[street_recs.size() - 1] as Dictionary)["level"] = int(st5.get("level", 1))
		street_len += poly_len(st5["points"])
	var rec := {"id": sid, "hamlet_id": String(hm["id"]), "settlement_id": int(hm.get("settlement_id", 0)),
		"name": String(hm.get("name", "")), "pos": c, "radius": float(hm["radius_m"]), "ground_y": gy,
		"culture": String(pf["culture"]), "biome": String(hm.get("biome", "")), "wealth": wealth,
		"trade": String(pf["trade"]), "goods": tr.get("goods", []), "centre": String(pf["centre"]),
		"pattern": String(pf["pattern"]), "landmark": String(pf.get("landmark", "")), "inn": String(inn_v.get("id", "")), "fit": pf["fit"], "buildings": buildings, "centre_pieces": pieces,
		"lamps": lamps, "streets": street_recs, "fields": fields, "sites": sites.map(func(x: Dictionary) -> String: return String(x["id"])),
		"max_reach": max_reach, "misses": cx.why}
	if hm.has("founded_on"):
		rec["founded_on"] = String(hm["founded_on"])          # why it lies where it does (RegionPlanner._whys)
	if hm.has("ruled_by"):
		rec["ruled_by"] = String(hm["ruled_by"])              # "realm": its ruler sits here; "governor": one who rules in the ruler's name
	for k8: String in TownNiches.KEYS:
		if pf.has(k8):
			rec[k8] = pf[k8]
	if bool(o["town"]):
		for k9: String in ["tier", "layout", "net", "districts", "walls", "compounds", "square", "own_ground", "shape", "own_houses"] + (["space"] if not (o.get("space", {}) as Dictionary).is_empty() else []) + (["quarters"] if not (o.get("quarters", []) as Array).is_empty() else []):
			rec[k9] = o[k9]
	if not (o.get(TownQuarters.KEY, []) as Array).is_empty():
		rec[TownQuarters.KEY] = o[TownQuarters.KEY]
		if not (o.get("town_edge", {}) as Dictionary).is_empty():
			rec["town_edge"] = o["town_edge"]
		rec["town_gardens"] = o["gardens"]
		if not (o["yard"] as Dictionary).is_empty():
			rec["yard"] = o["yard"]                           # where its watch drills: {type, pos, rot, dir, free_m}
	var arr := arrival
	if not plan.is_empty():
		rec["plan"] = {"kind_id": String(plan.get("kind_id", "")), "tier_name": String(plan.get("tier_name", "")),
			"realm": int(plan.get("realm", 0)), "year": int(plan.get("year", 0)), "walls": plan.get("walls", {}),
			"districts": plan.get("districts", []), "quarters": plan.get("quarters", []), "captured": plan.get("captured", []),
			"layout": String(plan.get("layout", "")), "castle": bool(plan.get("castle", false))}
	rec["arrival"] = _snap(arr)
	rec["arrival_look"] = c
	if not (rec.get("quarters", []) as Array).is_empty():
		rec["centre"] = Quarter.centre_of(rec, r)
	rec["signature"] = signature(rec)
	return {"record": rec, "sites": sites, "town": bool(o["town"]), "target": int(o["target"]), "built": buildings.size()}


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
## [{id, plan_site, poi, slot, pos, rot, y, mouth: Vector2, out, seed, piece}], one per dungeon site.
static func plan_entrances(design: RegionDesign) -> Array:
	# One mouth per dungeon site of the roster, planned by the region's sites (docs/slice/b1/ENTRANCES.md); the piece
	# is still `rules.entrances` (RegionSites.entrance_piece reads it).
	return RegionSites.plan_mouths(design)


## Plans every outlying settlement and adds their sites and pads to the design (RegionSites.plan calls it).
## Returns the settlement records (also stored in design.settlement_recs). Dungeon entrances come first.
static func plan_all(design: RegionDesign, facts: Dictionary = {}, knobs: Dictionary = {}) -> Array:
	design.entrances = plan_entrances(design)
	var recs: Array = []
	for pf: Dictionary in profiles(design, facts, knobs):
		LoadTrace.tick()                 # the loading card moves on between two towns
		if (pf["hamlet"] as Dictionary).has("of"):
			var home_id := String(pf["hamlet"]["of"])
			pf["kin_places"] = recs.filter(func(o: Dictionary) -> bool: return String(o["hamlet_id"]) == home_id or String(o.get("of", "")) == home_id)
		var out := plan_one(design, pf, knobs)
		# A town short of three quarters of its buildings (its lanes ran out on rough or wet ground: every pass walked,
		# every frontage taken) is planned again reaching farther (x1.25, x1.5, then x2, its tier's reach_m stretched alike).
		# Deterministic: the same draws, a longer reach. The fuller plan is kept.
		for rk: float in [1.15, 1.35, 1.7]:
			if not bool(out.get("town", false)) or int(out["built"]) * 4 >= int(out["target"]) * 3 or (out["record"] as Dictionary).has("quarters"):      # (a quarter is as large as its common ground)
				break
			var k2 := knobs.duplicate()
			k2["_town_reach_k"] = rk
			var out2 := plan_one(design, pf, k2)
			if int(out2["built"]) > int(out["built"]):
				out = out2
		# A place of quarters whose common ground left some of its buildings without a plot is laid the next way its land allows; the fullest is kept.
		var tried: Array = []
		for _t in 3:
			var short := Quarter.short_of(out["record"])
			if short == 0:
				break
			tried.append(String((out["record"]["quarters"] as Array)[0]["lies"]))
			var k3 := knobs.duplicate()
			k3["_not_lying"] = tried.duplicate()
			var out3 := plan_one(design, pf, k3)
			var lies3 := String((out3["record"]["quarters"] as Array)[0]["lies"])
			if Quarter.short_of(out3["record"]) < short:
				out = out3
			elif tried.has(lies3):
				break                                        # no other way is left
			else:
				tried.append(lies3)
		if (pf["hamlet"] as Dictionary).has("of"):
			Quarter.name_it(rules_of(design), out["record"], pf["hamlet"], recs)
		recs.append(out["record"])
		var jt: Dictionary = ((out["record"] as Dictionary).get("space", {}) as Dictionary).get("jetty", {})
		if not jt.is_empty():
			design.jetties.append(jt)
		for tq: Dictionary in (out["record"] as Dictionary).get(TownQuarters.KEY, []):
			if tq.has("jetty"):
				design.jetties.append(tq["jetty"])
		for st: Dictionary in out["sites"]:
			design.sites.append(st)
			design.site_pads.append_array(st["pads"])
		if not (out["sites"] as Array).is_empty():
			var mended := MarketPlace.mend(out["record"], design)
			var last: Dictionary = out["sites"][-1]
			var its: PackedFloat64Array = last["pads"]
			its.append_array(mended)
			last["pads"] = its
			design.site_pads.append_array(mended)
	if design.country_rev >= RegionSwitch.QUARTERED:      # a wide country has more places than trades: what troubles the millers is told in one of them, a village before its hamlets
		var told := {}
		for parish: bool in [false, true]:
			for rec: Dictionary in recs:
				if rec.has("of") != parish:
					continue
				if told.has(rec["trade"]):
					rec["matter_told"] = true
				told[rec["trade"]] = true
		for rec1: Dictionary in recs:
			HouseTrades.settle(rec1, design.seed_val)      # whose house each one is
			if design.country_rev >= RegionSwitch.TOWNED:
				HouseRecipe.settle(rec1, design.seed_val)      # and the one odd thing in it
	return recs


## What has befallen houses since the town was laid (the dungeons lane's TownMarks): `variant_of` (settlement id, house id) gives
## "" or a state ("scorched", "burnt", "scaffold"). A marked house is grown in that state, by itself: it is no longer one of the
## shared prefabs. Burnt or under scaffolding nobody lives in it: its role is "ruin", and `was` keeps what it was. Run after
## assign_variants; again after a mark changes (a house whose mark is gone is as it was laid). Returns the ids that changed.
static func apply_marks(design: RegionDesign, rec: Dictionary, variant_of: Callable) -> Array:
	var changed: Array = []
	var part_of := {}
	for st: Dictionary in design.sites:
		if String(st.get("settlement", "")) == String(rec["id"]):
			for p: Dictionary in st["parts"]:
				part_of[String(p["id"])] = p
	for b: Dictionary in rec["buildings"]:
		var id := String(b["id"])
		var state := String(variant_of.call(int(rec.get("settlement_id", 0)), id))
		if state == String(b.get("mark", "")) or not part_of.has(id):
			continue
		var part: Dictionary = part_of[id]
		if not b.has("laid"):                            # as the planner left it, to go back to
			b["laid"] = {"role": b["role"], "variant": part.get("variant"), "style": (part.get("style", {}) as Dictionary).duplicate(true), "look": (part["look"] as Dictionary).duplicate(true) if part.get("look") is Dictionary else null}
		var laid: Dictionary = b["laid"]
		b["role"] = laid["role"]
		b.erase("was")
		part["style"] = (laid["style"] as Dictionary).duplicate(true)
		if laid["look"] != null:
			part["look"] = (laid["look"] as Dictionary).duplicate(true)
		if laid["variant"] != null:
			part["variant"] = laid["variant"]
		if state != "":
			part["style"]["state"] = state
			if part.get("look") is Dictionary:
				part["look"]["state"] = state              # the dressed style stands for `style` when the prefab is grown
			part.erase("variant")
			if state != "scorched":
				b["was"] = laid["role"]
				b["role"] = "ruin"
		b["mark"] = state
		changed.append(id)
	return changed


## The ids of a place's houses that people live in, or did before a fire (`was`): the ones that may burn, in the plan's order.
static func homes_of(design: RegionDesign, settlement_id: int) -> Array:
	var out: Array = []
	for rec: Dictionary in design.settlement_recs:
		if int(rec.get("settlement_id", 0)) == settlement_id and not rec.has("of"):
			for b: Dictionary in rec["buildings"]:
				if String(b["role"]) == "home" or String(b.get("was", "")) == "home":
					out.append(String(b["id"]))
	return out


## A town's houses and wall runs as variants (requests/worldgen.md; settlement_rules.json tiers.variants), after the
## dressing has given each house its materials: the houses of one (type, culture, wealth, look) take at most per_type
## prefabs, the place at most prefabs_max, and each carries its own tint and wear, so a city of hundreds of houses grows
## and holds a few dozen. RegionSites draws a part with `variant` as an instance of its prefab. The biome is no part of
## the group: with an explicit look it only shades a few boards, and houses that differed by it alone were grown twice.
## Hamlets keep a prefab a house (each is its own already); inns, landmarks, work and gates stay one of a kind.
static func assign_variants(design: RegionDesign, rec: Dictionary) -> void:
	if not rec.has("tier"):
		return
	var vr: Dictionary = (rules().get("tiers", {}) as Dictionary).get("variants", {})
	if vr.is_empty():
		return
	var role := {}
	for b: Dictionary in rec["buildings"]:
		role[String(b["id"])] = b
	var by_tier: Dictionary = vr["prefabs_max"]
	var max_all := int(by_tier.get(String(rec["tier"]), by_tier.get("default", 40)))
	var per := maxi(int(vr["per_type"]), 1)
	var tint: Array = vr["tint"]
	var ent := RealmRng.hash_string(String(rec["id"])) % 1000000
	var groups := {}                                  # type|culture|wealth|look -> the parts' {seed, style} so far
	var by_type := {}                                 # type -> its groups' keys, in order
	var last := {}                                    # group -> the variant the house before took
	var total := 0
	var n := 0
	for st: Dictionary in design.sites:
		if String(st.get("settlement", "")) != String(rec["id"]):
			continue
		for p: Dictionary in st["parts"]:
			if String(p["kind"]) != "structure":
				continue
			if not role.has(String(p["id"])):
				if String(p.get("wall", "")) == "run":
					p["variant"] = 0                  # the wall's runs and towers: one prefab each, all round the town
				continue
			var bld: Dictionary = role[String(p["id"])]
			if String(bld["role"]) != "home":
				continue
			var field := "look" if p.has("look") else "style"
			var sty: Dictionary = p.get(field, {})
			var lk: Dictionary = sty.get("look", {})
			var g := "%s|%s|%d|%s/%s" % [p["type"], sty.get("culture", ""), int(sty.get("wealth", 1)), lk.get("walls", ""), lk.get("roof", "")]
			if not groups.has(g) and total >= max_all and by_type.has(p["type"]):
				var gs: Array = by_type[p["type"]]        # the place has its prefabs: a look already standing in it
				g = gs[int(RealmRng.draw_f01(design.seed_val, ent, S_LOOK, n, 0) * gs.size()) % gs.size()]
			if not groups.has(g):
				groups[g] = []
				(by_type.get_or_add(p["type"], []) as Array).append(g)
			var have: Array = groups[g]
			var v := have.size()
			if have.is_empty() or (v < per and total < max_all):
				if v > 0:
					p["seed"] = 101 + (absi(RealmRng.hash_string("%s|v%d" % [g, v])) % 9973) * 13 + (design.seed_val % 89)
				have.append({"seed": int(p["seed"]), "style": (sty as Dictionary).duplicate(true)})
				total += 1
			else:
				v = int(RealmRng.draw_f01(design.seed_val, ent, S_LOOK, n, 1) * have.size()) % have.size()
				if have.size() > 1 and v == int(last.get(g, -1)):
					v = (v + 1) % have.size()          # never the house next door again
			last[g] = v
			p["seed"] = have[v]["seed"]
			p[field] = (have[v]["style"] as Dictionary).duplicate(true)
			p["variant"] = v
			if not (bld.get("look", {}) as Dictionary).is_empty():
				bld["look"] = ((p[field] as Dictionary).get("look", {}) as Dictionary).duplicate()
			var dv := RealmRng.draw_f01(design.seed_val, ent, S_LOOK, n, 2) * 2.0 - 1.0
			var dw := RealmRng.draw_f01(design.seed_val, ent, S_LOOK, n, 3) * 2.0 - 1.0
			var val := 1.0 + dv * float(tint[0])
			var warm := dw * float(tint[1])
			p["tint"] = Color(val * (1.0 + warm), val, val * (1.0 - warm))
			var wear: Array = vr["wear"]
			p["wear"] = clampf(float(wear[clampi(int(sty.get("wealth", 1)), 0, wear.size() - 1)])
					+ (RealmRng.draw_f01(design.seed_val, ent, S_LOOK, n, 4) * 2.0 - 1.0) * float(vr["wear_spread"]), 0.0, 1.0)
			n += 1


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
		var ol := own_half(b)
		var house := PackedVector2Array([pos + Vector2(-half.x, -half.y), pos + Vector2(half.x, -half.y), pos + Vector2(half.x, half.y), pos + Vector2(-half.x, half.y)])
		if b.has("dir"):
			house = PackedVector2Array([pos + in_world(b, -ol), pos + in_world(b, Vector2(ol.x, -ol.y)), pos + in_world(b, ol), pos + in_world(b, Vector2(-ol.x, ol.y))])
		var door: Vector2 = b["door"]
		var keep: Array = [Rect2(pos - half, half * 2.0).grow(0.5 if not b.has("dir") else 0.0), Rect2(door + fr - Vector2(1, 1), Vector2(2, 2))]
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
	var recs := design.settlement_recs.filter(func(r: Dictionary) -> bool: return not r.has("of") or String(r["hamlet_id"]) == want or String(r["id"]) == want)
	if want == "" or want == "hub" or recs.is_empty():
		return {}
	if want == "any":
		var i := mini(int(RealmRng.draw_f01(design.seed_val, int(rules().get("entity_base", 4300)) + 99, S_PROFILE, 7) * recs.size()), recs.size() - 1)
		return recs[i]
	for rec: Dictionary in recs:
		if String(rec["hamlet_id"]) == want or String(rec["id"]) == want:
			return rec
	return {}
