class_name Quarter
extends RefCounted
## A quarter: four to nine houses round ONE common thing, with a purpose, a way in, an edge and a plot for each house
## (docs/cloud/TOWNS_PLAN.md). A hamlet is one of them, a village two or three, a town and a city are made of many. Only in a country
## that has them (RegionSwitch.QUARTERED). The common ground itself is a MarketPlace: this class says how large it is and what form
## it takes, puts every building where its door looks on it, and keeps the record.
## What a quarter is made of: data/themes/<theme>/lands/quarters.json (cloud CT's table: kinds, sizes, niches, peoples).
## How it lies on its ground: lands/quarter_ground.json.

const SitePlan := preload("res://world/grammar/valley_site_plan.gd")
const F := preload("res://world/grammar/voxel_terrain_field.gd")
const QuarterEdge := preload("res://world/settlement/dress/quarter_edge.gd")
const TABLE := "lands/quarters.json"
const GROUND := "lands/quarter_ground.json"
enum { K_KIND = 101, K_GAP = 102, K_BACK = 103, K_MAY = 104, K_LAY = 105, K_RIM = 106, K_PLOT = 107, K_ACRE = 108, K_WORN = 109, K_GREEN = 110 }
const BIG_M := 2.5                    # half of a common thing that would fill a small ground: it stands at the open side's edge
const STRIP_M := 3.0
const ROAD_YARD_M := 2.0
const SHORE_M := 5.0                  # the strip of bank nobody ploughs or builds on, but at a landing
## Tools only (square_plans quarters=1): a near country's places by these rules, without its number.
static var tool_on := false


static func table() -> Dictionary:
	var v: Variant = ThemeData.load_json(TABLE)
	return v if v is Dictionary else {}


## The kinds the plan of a town itself asks for by name: who sits there, what lies by the road, what comes first before the gate.
static func plan_words() -> Dictionary:
	return table()["plan"]


## Which land lives by digging: a pit or a forge is the trade of ore land (stone or iron in its economy), a rare one elsewhere.
## What a trade is worth to a place by its land and its road: how much more of its good this land gives than the usual land does
## (by the square root: the Chronicle's figures differ more than people's lives), times what the ground at the place itself and the ways
## that meet there make of it. A wooded country has its woodcutters in the wood, not at every place with a tree in sight.
static func worth(r: Dictionary, economy: float, trade: String, fit: Dictionary) -> float:
	var ru: Dictionary = r["quarters"]["trades"]
	var by: Dictionary = (ru["ground"] as Dictionary)[trade]
	if by.has("water_m") and float(fit["river_m"]) > float(by["water_m"]):
		return 0.0
	var gain := float(by["base"])
	for k: String in by.get("fit", {}):
		gain += float(by["fit"][k]) * float(fit.get(k, 0.0))
	return sqrt(economy / float((ru["usual"] as Dictionary)[trade])) * maxf(gain, 0.0)


## How much of the land about a place is wood, 0..1 (what a village can walk to, not only its own rim).
static func wood(design: RegionDesign, c: Vector2) -> float:
	var out := 0.0
	for r: float in [80.0, 140.0, 200.0]:
		for d in SettlementPlanner.dodecagon():
			out += design.woods(c.x + d.x * r, c.y + d.y * r) / 36.0
	return clampf(out, 0.0, 1.0)


static func digs(r: Dictionary, land: Dictionary, trade: String) -> float:
	var ru: Dictionary = r["quarters"]["trades"]
	if not (ru["digging"] as Array).has(trade) or is_ore(ru, land):
		return 1.0
	return float(ru["elsewhere"])


static func is_ore(ru: Dictionary, land: Dictionary) -> bool:
	var eco: Dictionary = land.get("economy", {})
	return maxf(float(eco.get("stone", 0.0)), float(eco.get("iron", 0.0))) >= float(ru["ore_from"])  # theme-lint: ok (a key of the Chronicle)


## What a trade is worth to place `i` beside those that have theirs: a little less for each that lives by the same (between near
## equals the country has both), less again where that is a neighbour, nothing for a second
## digging place in a country whose land there is no ore land.
static func beside(r: Dictionary, all: Array, i: int, trade: String) -> float:
	var ru: Dictionary = r["quarters"]["trades"]
	var at: Vector2 = all[i]["hamlet"]["pos"]
	var digging: Array = ru["digging"]
	var of := String((all[i]["hamlet"] as Dictionary).get("of", ""))
	var out := 1.0
	for o: Dictionary in all:
		if not o.has("trade"):
			continue
		if String(o["trade"]) == trade:
			if of != "" and trade != "grain" and (String(o["hamlet"]["id"]) == of or String((o["hamlet"] as Dictionary).get("of", "")) == of):
				return 0.0                           # no hamlet lives by what its village or its neighbour there lives by; corn has its farm and its mill
			out *= float(ru["again"]) * (float(ru["neighbour"]) if at.distance_to(o["hamlet"]["pos"]) < float(ru["neighbour_m"]) else 1.0)
		if digging.has(trade) and digging.has(o["trade"]) and not is_ore(ru, SettlementPlanner.biome_settlement(String((all[i]["hamlet"] as Dictionary).get("biome", "")))):
			return 0.0
	return out


## The planner's rules for it, laid over a country's others (SettlementPlanner.quartered_rules).
static func over() -> Dictionary:
	var v: Variant = ThemeData.load_json(GROUND)
	if not (v is Dictionary):
		return {}
	var t := table()
	var tiers: Dictionary = (v["tiers"] as Dictionary).duplicate(true)
	for k: String in ["houses", "must"]:                      # CT's table says what a village's core has
		(tiers["village"] as Dictionary)[k] = t["sizes"]["village"][k]
	return {"quarters": {"tiers": tiers, "by_shore": v["by_shore"], "else_kinds": v["else_kinds"], "core_acres": v["core_acres"], "reasons": v["reasons"], "lays": v["lays"], "green": v["green"], "empty_plot": v["empty_plot"], "acres": v["acres"], "beside": v["beside"], "trades": v["trades"], "centre_of": v["centre_of"], "names": v["names"], "sea": v["sea"], "kinds": t["quarters"], "niches": t["niches"], "sizes": t["sizes"], "peoples": t["peoples"]}}


## What a country whose towns are made so too has over that (RegionSwitch.TOWNED; SettlementPlanner.towned_rules): from a town up a
## people's own walls and the hall where it decides, and a building for every word of a town's plan.
static func towns() -> Dictionary:
	var v: Variant = ThemeData.load_json(GROUND)
	return {"plan_words": v["plan_words"], "town_cultures": v["town_cultures"], "town_grounds": v["town_grounds"], "compounds": v["town_compounds"], "town_whys": v["town_whys"]} if v is Dictionary else {}


## What such a country has over the region's rules (RegionPlanInputs).
static func region(part := "region") -> Dictionary:
	var v: Variant = ThemeData.load_json(GROUND)
	return (v as Dictionary).get(part, {}) if v is Dictionary else {}


## How a place of this tier is laid as quarters; {} where the country has none, or the tier is not laid out so yet.
static func rule(r: Dictionary, tier: String) -> Dictionary:
	return ((r.get("quarters", {}) as Dictionary).get("tiers", {}) as Dictionary).get(tier, {})


## Every house a quarter may ask for (they need a footprint); none where the country has no quarters.
static func types(r: Dictionary) -> Array:
	var out: Array = []
	var q: Dictionary = r.get("quarters", {})
	var kinds: Array = (q.get("kinds", {}) as Dictionary).values()
	for people: Dictionary in (q.get("peoples", {}) as Dictionary).values():
		kinds.append_array(people.values())
	kinds.append_array((r.get("town_grounds", {}) as Dictionary).values().filter(func(g: Variant) -> bool: return g is Dictionary))      # (a town's quarters have things of their own: the quay's crane)
	for k: Dictionary in kinds:
		for thing: String in k.get("common", []):             # what is grown like a house stands like one (CultureForms)
			if CultureForms.THING_SIZES.has(StringName(thing)):
				out.append(thing)
		out.append_array((k.get("may", []) as Array) + (k.get("may+", []) as Array))
		for row: Array in k.get("must", []):
			out.append_array(row)
		for more: Array in (k.get("wealth", {}) as Dictionary).values():
			out.append_array(more)
	return out


## A kind of quarter as this people has it: `must` and `common` in place of the table's, `may+` beside it.
static func kind_of(r: Dictionary, kind: String, culture: String) -> Dictionary:
	var out: Dictionary = (r["quarters"]["kinds"][kind] as Dictionary).duplicate(true)
	var own: Dictionary = ((r["quarters"]["peoples"] as Dictionary).get(culture, {}) as Dictionary).get(kind, {})
	for k: String in own:
		if k == "may+":
			out["may"] = (out["may"] as Array) + (own[k] as Array)
		else:
			out[k] = own[k]
	out["kind"] = kind
	out["common"] = (out["common"] as Array).filter(func(t: String) -> bool: return t != "jetty")      # its jetty is laid by the water it stands in (jetty())
	return out


## What a hamlet is: the work quarter of its niche (until the niche is known, of its trade). The first of the row unless the
## seed takes another; never one whose house by the water has no water.
static func hamlet_kind(r: Dictionary, pf: Dictionary, culture: String, lie: Dictionary, s: int, ent: int) -> Dictionary:
	var niches: Dictionary = r["quarters"]["niches"]
	var row: Array = (niches.get(String(pf.get("niche", pf["trade"])), niches.get(String(pf["trade"]), ["farmyard"])) as Array).duplicate()
	if row.size() > 1 and RealmRng.draw_f01(s, ent, K_KIND, 0) < 0.4:
		row.push_front(row.pop_at(1))
	var had: Array = (pf.get("kin_places", []) as Array).map(func(o: Dictionary) -> String: return String((o["quarters"][0] as Dictionary)["kind"]) if not (o.get("quarters", []) as Array).is_empty() else "")
	for kind: String in row:
		if not had.has(kind) and _has_ground(kind, lie, pf["fit"]):
			return kind_of(r, kind, culture)
	if had.is_empty():
		return kind_of(r, "farmyard", culture)
	for other: Array in r["quarters"]["else_kinds"]:           # [kind, what it lives by]: a parish has no two alike
		if not had.has(String(other[0])) and _has_ground(String(other[0]), lie, pf["fit"]):
			return kind_of(r, String(other[0]), culture).merged({"lives_by": other[1]})
	return kind_of(r, "farmyard", culture).merged({"lives_by": "grain"})


## Has the place what this work cannot do without?
static func _has_ground(kind: String, lie: Dictionary, fit: Dictionary) -> bool:
	match kind:
		"landing":
			return float(lie["water"]) <= 60.0
		"mill_yard":
			return turns(lie)
		"saw_yard", "burners":
			return float(fit.get("wood", 1.0)) >= 0.2
	return true


## A place that lives by another trade than the one it was given.
static func live_by(r: Dictionary, pf: Dictionary, trade: String) -> Dictionary:
	var out := pf.duplicate()
	for t: Dictionary in r["trades"]:
		if String(t["id"]) == trade and String(pf["trade"]) != trade:
			out["trade"] = trade
			out["trade_rec"] = t
			for k: String in TownNiches.KEYS:
				out.erase(k)
	return out


const APART_M := 27.0                 # open land between a village's houses and those of its hamlet

## Where the houses of this place may not come: near those of its parish that stand, and near the ground where one will: [where, metres].
static func keep_off(design: RegionDesign, hm: Dictionary, laid: Array) -> Array:
	var out: Array = []
	for rec: Dictionary in laid:
		for b: Dictionary in rec["buildings"]:
			out.append([b["pos"], SettlementPlanner.own_half(b).length() + APART_M])
	if not hm.has("of"):
		for h: Dictionary in design.plan.get("hamlets", []):
			if String(h.get("of", "")) == String(hm["id"]):
				out.append([h["pos"], float(h["radius_m"]) + APART_M + 12.0])
	return out


## A village's core: one common ground with what its work brings there, laid out by that work's reasons, and round it and along its
## road the heart's houses (its hall, its inn), what no village is without (`must` of its tier) and the work's own.
static func village_kind(r: Dictionary, ru: Dictionary, work: Dictionary, culture: String, s: int, ent: int) -> Dictionary:
	var heart := kind_of(r, "heart", culture)
	var out := work.duplicate(true)
	out["core"] = true
	out["houses"] = ru["houses"]
	out["homes"] = ru["homes"]
	out["reasons"] = ru["reasons"]
	var rows: Array = (heart["must"] as Array).duplicate(true)
	rows.append_array(work["must"])
	rows.append_array(ru["must"])
	rows.append_array(((r["tiers"] as Dictionary)["village"] as Dictionary).get("duties", []))      # a smith, a watch, a stable: what no place of its size is without
	out["must"] = rows
	out["may"] = (work["may"] as Array) + (heart["may"] as Array)
	out["wealth"] = heart["wealth"]
	var commons: Dictionary = ru["commons"]
	var of: Array = commons.get(work["kind"], commons["default"])
	out["common"] = of[int(RealmRng.draw_f01(s, ent, K_KIND, 1) * float(of.size()))]
	out["ground"] = String((ru["grounds"] as Dictionary).get(work["kind"], ""))
	return out


## A hamlet of a village's parish bears the village's name and what it lives by; the second of a kind there takes the next name.
static func name_it(r: Dictionary, rec: Dictionary, hm: Dictionary, before: Array) -> void:
	rec["of"] = String(hm["of"])
	var kind := String(((rec.get("quarters", []) as Array)[0] as Dictionary)["kind"]) if not (rec.get("quarters", []) as Array).is_empty() else "farmyard"
	var names: Array = ((r["quarters"]["names"] as Dictionary).get(kind, ["%s"]) as Array).map(func(n: String) -> String: return n % String(hm["name"]))
	for n2: String in names:
		if not before.any(func(o: Dictionary) -> bool: return String(o["name"]) == n2):
			rec["name"] = n2
			return
	rec["name"] = names[-1]


const CORE_ROAD_M := 95.0             # so far from its middle a village lines its road
const WHEEL_M := 40.0                 # so near the water a mill has a wheel
const SAILS_M := 1.5                  # ... and on so high a knoll it has sails


## Does anything turn a mill here: running water by it, or the wind of a height?
static func turns(lie: Dictionary) -> bool:
	return float(lie["water"]) <= WHEEL_M or float(lie["knoll"]) >= SAILS_M


## [fewest, most] houses of it: what its kind may have, within what the size of place allows; a rich one may have one more.
static func span(ru: Dictionary, q: Dictionary, wealth: int) -> Array:
	var n: Array = q["houses"]
	var own: Array = ru.get("houses", n)
	var most := int(own[1]) + (1 if wealth >= 3 else 0)
	return [maxi(int(n[0]), int(own[0])), mini(int(n[1]), most)]


## Its houses: {works: [{type, role}], homes}. A must-house stands in a home's place, it is not added. `asked`: the homes the
## records' rules would give; `water`: metres to the nearest.
static func houses(r: Dictionary, ru: Dictionary, q: Dictionary, asked: int, pf: Dictionary, plan_works: Array, water: float, s: int, ent: int) -> Dictionary:
	var feet: Dictionary = r["footprints"]
	var n := span(ru, q, int(pf["wealth"]))
	var souls := int((pf.get("hamlet", {}) as Dictionary).get("population", 0))      # as many as live there; where nobody is counted, what the records' rules give
	var of: Array = ru["souls"] if souls > 0 else ru["asked"]
	var t := clampf(float((souls if souls > 0 else asked) - int(of[0])) / float(maxi(int(of[1]) - int(of[0]), 1)), 0.0, 1.0)
	var all := int(roundf(lerpf(float(n[0]), float(n[1]), t)))
	all = clampi(maxi(all, int(ceilf((ground_m(ru, q, all) - 8.0) / float(ru["front_m"])))), int(n[0]), int(n[1]))      # a wide ground wants its sides closed
	var works: Array = []
	var has := {}
	var of_village := (pf.get("hamlet", {}) as Dictionary).has("of")      # a bed, a shrine: the village has them
	var add := func(type: String, role: String) -> void:
		if not has.has(type) and feet.has(type):
			has[type] = true
			works.append({"type": type, "role": role})
	for w: Dictionary in plan_works:                          # its bed for the night, and what the records tell of
		if String(w["role"]) == "inn" and not of_village or w.has("since"):  # theme-lint: ok (a role id of the record)
			if not has.has(String(w["type"])):
				has[String(w["type"])] = true
				works.append(w)
	for row: Array in q["must"]:
		if row.any(func(x: String) -> bool: return has.has(x)) or row.has("inn") and works.any(func(w1: Dictionary) -> bool: return String(w1["role"]) == "inn"):  # theme-lint: ok (a role id of the record)
			continue
		var by: Array = row.duplicate()
		if by.has("watermill") and water <= WHEEL_M:       # theme-lint: ok (a building type id)
			by.erase("watermill")                           # theme-lint: ok (a building type id)
			by.push_front("watermill")                      # theme-lint: ok (a building type id)
		for type: String in by:
			if feet.has(type) and not (type == "watermill" and water > WHEEL_M):  # theme-lint: ok (a building type id)
				add.call(type, "work")
				break
	if all >= int(ru["landmark_from"]) and not of_village:
		add.call(String(pf.get("landmark", "")), "landmark")
	var most := all - maxi(int(roundf(float(all) * float(q["homes"]))), 1)
	var may: Array = (q["may"] as Array) + ((q["wealth"] as Dictionary).get(str(int(pf["wealth"])), []) as Array)
	var from := int(RealmRng.draw_f01(s, ent, K_MAY, 0) * maxi(may.size(), 1))
	for i in may.size():
		if works.size() >= most:
			break
		var more := String(may[(from + i) % may.size()])
		if (r["quarters"].get("sea", []) as Array).has(more) and float((pf["fit"] as Dictionary).get("sea", 0.0)) <= 0.0:
			continue                                         # no lighthouse on a river in the woods
		add.call(more, "work")
	return {"works": works, "homes": maxi(all - works.size(), 2)}


## The size of its common ground for so many houses, [wide, long]: as many fronts as it needs, and room round the thing itself.
static func size(ru: Dictionary, q: Dictionary, count: int, at_edge := false) -> Array:
	var n: Array = q["houses"]
	var t := clampf(float(count - int(n[0])) / float(maxi(int(n[1]) - int(n[0]), 1)), 0.0, 1.0)
	var h := SettlementCity._square_half(String((q["common"] as Array)[0]), 0)
	var room := ((1.5 if at_edge else maxf(h.x, h.y)) + float(ru["free_m"]) + MarketPlace.LANE_HALF) * 2.0
	return [maxf(lerpf(float(ru["wide"][0]), float(ru["wide"][1]), t), room), maxf(lerpf(float(ru["long"][0]), float(ru["long"][1]), t), room)]


## Metres round it.
static func ground_m(ru: Dictionary, q: Dictionary, count: int) -> float:
	var s := size(ru, q, count)
	return (float(s[0]) + float(s[1])) * 2.0


# ------------------------------------------------------------------ the reason of its form

## Why it lies as it does: the first reason of its kind (lands/quarter_ground.json) whose lie is there, for one in three the next.
static func reason(r: Dictionary, q: Dictionary, lie: Dictionary, ways: int, has: Array, s: int, ent: int, tried: Array = []) -> String:
	var all: Dictionary = q.get("reasons", r["quarters"]["reasons"])
	var li := lie.merged({"ways": ways})
	var can: Array = []
	for id: String in (all.get(q["kind"], all["default"]) as Array) + (all["default"] as Array):
		if id == "stream" and not has.has("watermill"):  # theme-lint: ok (a building type id)
			continue
		if not can.has(id) and VillageShape.can(r["quarters"]["lays"][id], li):
			can.append(id)
	var fresh := can.filter(func(x0: String) -> bool: return not tried.has(x0))      # (what was tried already left some of its buildings without ground: short_of)
	if not fresh.is_empty():
		can = fresh
	var own := can.filter(func(x: String) -> bool: return (all.get(q["kind"], []) as Array).has(x))
	return String(own[1] if own.size() > 1 and RealmRng.draw_f01(s, ent, K_LAY, 0) > 0.67 else can[0])


## How much of what a place of quarters should have found no ground: its buildings (the homes together count as one), its common thing.
static func short_of(rec: Dictionary) -> int:
	var n := 0
	for why: String in rec["misses"]:
		n += int(why.begins_with("quarter_"))
	for q: Dictionary in rec.get("quarters", []):      # and whether its own thing stands in its middle
		n += int((q["common"] as Dictionary).is_empty() or not bool(q["common"]["first"]))
	return n if rec.has("quarters") else 0


## Its common ground by that reason, in the words of MarketPlace.space, and besides: lies (the reason), open (the way its open side
## looks, or zero), way (a lane from the road's end to it), row (the lane up the hill its homes stand on), back, gap.
static func lay(g: SettlementCity.Ground, r: Dictionary, ru: Dictionary, tier: String, q: Dictionary, count: int, has: Array, ms: Array, first: Vector2, s: int, ent: int, tried: Array = []) -> Dictionary:
	var design := g.cx.design
	var lie := VillageShape.lie(design, g.c)
	var id := reason(r, q, lie, ms.size(), has, s, ent, tried)
	var by: Dictionary = r["quarters"]["lays"][id]
	var h := SettlementCity._square_half(String((q["common"] as Array)[0]), 0)
	var over := String(by["open"]) == "across"       # over the way goes what belongs to the fields there; a forge stays where it is worked
	var at_edge := maxf(h.x, h.y) > BIG_M and String(by["open"]) != ""
	var at_end := at_edge and over and String((q["common"] as Array)[0]) != "shepherd_fold"
	var wl := size(ru, q, count, at_edge)
	var room := (1.5 if at_edge else maxf(h.x, h.y)) + float(ru["free_m"]) + MarketPlace.LANE_HALF      # never narrower than a cart needs round the thing itself
	var hl := maxf(float(wl[1]) * 0.5 * float(by["long"]), room)
	var hw := maxf(float(wl[0]) * 0.5 * float(by["wide"]), room)
	if at_end:                                   # it has the yard's one end to itself
		hl += h.y
		hw = maxf(hw, h.x + 1.5)
	var out := {}
	if id == "through":                          # a road that goes on: the widening, the wedge and the corner of every place on one
		out = MarketPlace.space(g, tier, {}, _roomy(r, tier, wl), ms, first, s, ent)
	else:
		out = _one_road(g, id, by, lie, hl, hw, ms, first, s, ent)
	if id == "bank":                             # its yard lies dry
		var wp: Vector2 = lie["water_at"]
		for _w in 12:
			if design.water_at(wp.x, wp.y) > RegionDesign.NO_WATER:
				g.cx.dry_y = design.water_at(wp.x, wp.y) + 0.45
				break
			wp += ((lie["water_at"] as Vector2) - g.c).normalized()
	if not out.has("open"):
		out["open"] = Vector2.ZERO
	if bool(q.get("core", false)) and count > 14 and not out.has("row"):
		var side := side_lane(g, out, s, ent)
		if side.size() > 2:
			out["row"] = side
	out["core"] = bool(q.get("core", false))
	_even(g, out)
	out["lies"] = id
	out["back"] = by["back"]
	out["gap"] = by["gap"]
	out["alehouse"] = bool(by.get("alehouse", false))  # theme-lint: ok (a key of quarters.json)
	out["at_edge"] = at_edge
	out["at_end"] = at_end
	out["water_m"] = float(lie["water"])
	out["by_water"] = float(lie["water"]) < 45.0            # who lives by a stream digs no well
	out["beside"] = (r["quarters"]["beside"] as Dictionary).get(q["kind"], [])
	return out


## No cart climbs out of the yard: where the land beside it rises or falls faster than a way may (RegionSites.WAY_GRADE) its rim and the lane on it draw in.
static func _even(g: SettlementCity.Ground, place: Dictionary) -> void:
	var mid := SettlementCity.poly_mid(place["poly"])
	var y0 := g.cx.lay_y(mid)
	var steps := g.cx.design.country_rev >= RegionSwitch.QUARTERED      # a bank of broken rock is no yard's edge either: laid land runs smoothly past it
	for key: String in ["poly", "edge"]:
		var pts: PackedVector2Array = place[key]
		for i in pts.size():
			var arm := pts[i] - mid
			var t := 1.0
			while t > 0.55 and (absf(g.cx.lay_y(mid + arm * t) - y0) > arm.length() * t * RegionSites.WAY_GRADE * 0.8 + 0.25 or steps and _step_m(g, mid + arm * t) > OFF_LAND_M * 0.85):
				t -= 0.05
			if steps and _step_m(g, mid + arm * t) > OFF_LAND_M * 0.85:      # rock right through the arm: in as far as good ground goes, or where it breaks least
				var least := INF
				var kept := t
				var u := 1.0
				while u > 0.25:
					var off := _step_m(g, mid + arm * u)
					if off <= OFF_LAND_M * 0.85 and u < kept:
						t = u
						break
					if off < least:
						least = off
						t = u
					u -= 0.05
			pts[i] = mid + arm * t
		place[key] = pts
	_boxed(place)


## How far the land breaks away from what is laid there, within a stride of `p`.
static func _step_m(g: SettlementCity.Ground, p: Vector2) -> float:
	var y := g.cx.lay_y(p)
	var most := 0.0
	for o: Vector2 in [Vector2.ZERO, Vector2(1.25, 0), Vector2(-1.25, 0), Vector2(0, 1.25), Vector2(0, -1.25)]:
		most = maxf(most, absf(g.cx.design.design_height(p.x + o.x, p.y + o.y) - y))
	return most


## A village that is more than its common and its road has a lane behind: from the ground's rim over dry land no road crosses, along the
## slope rather than up it, on the side where it has most room; it bends as a lane does that nobody drew.
static func side_lane(g: SettlementCity.Ground, place: Dictionary, s: int, ent: int) -> PackedVector2Array:
	var design := g.cx.design
	var poly: PackedVector2Array = place["poly"]
	var mid := SettlementCity.poly_mid(poly)
	var best := PackedVector2Array()
	var best_s := -INF
	var turn := 0.30 if RealmRng.draw_f01(s, ent, K_LAY, 7) < 0.5 else -0.30
	for i in poly.size():
		var out := (poly[i] - mid).normalized()
		if is_open(poly[i], place):
			continue
		for bend: float in [turn, -turn]:
			var line := PackedVector2Array([poly[i]])
			var room := 30.0
			var climb := 0.0
			for k in range(1, 10):
				var p := line[k - 1] + out.rotated(bend * sin(float(k) * 0.5)) * 6.0
				if VillageShape.water_m(design, p) < 22.0:
					break
				climb += absf(g.cx.lay_y(p) - g.cx.lay_y(line[k - 1]))
				room = minf(room, g.cx.road_m(p, room) + maxf(18.0 - float(k) * 4.0, 0.0))
				line.append(p)
			if line.size() < 6 or room < 15.0:
				continue
			var worth := room + float(line.size()) * 3.0 - climb * 3.0 + 6.0 * RealmRng.draw_f01(s, ent, K_LAY, 20 + i)
			if worth > best_s:
				best_s = worth
				best = line
	return best


static func _roomy(r: Dictionary, tier: String, wl: Array) -> Dictionary:
	var out := r.duplicate()
	var sq: Dictionary = (r["squares"] as Dictionary).duplicate()
	var tiers: Dictionary = (sq["tiers"] as Dictionary).duplicate()
	tiers[tier] = (tiers[tier] as Dictionary).merged({"wide": wl[0], "long": wl[1], "forms": ["widening", "wedge", "corner"]}, true)
	sq["tiers"] = tiers
	out["squares"] = sq
	return out


static func _one_road(g: SettlementCity.Ground, id: String, by: Dictionary, lie: Dictionary, hl: float, hw: float, ms: Array, first: Vector2, s: int, ent: int) -> Dictionary:
	var design := g.cx.design
	var left := 1.0 if RealmRng.draw_f01(s, ent, K_LAY, 1) < 0.5 else -1.0
	var up: Vector2 = lie["up"]
	var u := -first                              # along the ground, away from where one comes in
	var c := g.c + u * hl
	var open := Vector2.ZERO
	var out := {"form": "yard", "green": false}
	match String(by["open"]):
		"water":
			open = ((lie["water_at"] as Vector2) - g.c).normalized()
			u = Vector2(-open.y, open.x) * left
			var far := maxf(float(lie["water"]) - 2.5 - hw, 0.0)
			while far > 0.0 and not _dry(design, g.c + open * far, u, open, hl, hw):
				far -= 2.0
			c = g.c + open * maxf(far, 0.0)
		"across":                                  # the road is its one side, the fields begin on the other
			var side := Vector2(-first.y, first.x) * left
			if VillageShape.water_m(design, g.c + side * 30.0) < 14.0 or VillageShape.water_m(design, g.c - side * 30.0) > 30.0 and up.dot(side) < -0.4 and float(lie["slope"]) > 0.03:
				side = -side                       # on the dry side, and rather above the way than below it
			if _free(g, first, side, hl, hw) < _free(g, first, -side, hl, hw) - 6.0:
				side = -side                       # and where no other road takes the houses' ground
			open = -side
			var road: PackedVector2Array = _road_of(ms, g.c, first, hl * 2.0)
			var in_m := hw * 2.0
			var poly := road.duplicate()
			var far_side := PackedVector2Array()
			for i in road.size():
				var t := float(i) / float(road.size() - 1)
				far_side.append(road[i] + side * in_m * (0.8 + 0.2 * sin(t * PI) + 0.12 * RealmRng.draw_f01(s, ent, K_RIM, i)))
			var edge := PackedVector2Array([road[0]])
			edge.append_array(far_side)
			edge.append(road[road.size() - 1])
			far_side.reverse()
			poly.append_array(far_side)
			out.merge({"poly": MarketPlace._tidy(poly), "edge": MarketPlace._tidy(edge), "closed": false, "along": first, "out": side, "open": open})
			out["head"] = SettlementPlanner.poly_at(out["edge"], SettlementPlanner.poly_len(out["edge"]) * 0.35)[0]
			return _boxed(out)
		"wood":                                    # it was cleared from the road inwards, and never to a line
			open = (-first + Vector2(-first.y, first.x) * left * 1.2).normalized()
		"side":
			open = Vector2(-first.y, first.x) * left
	if id == "climb":
		u = up if up.dot(first) < 0.5 else (up - first).normalized()
		c = g.c + u * hl
	if String(by["open"]) != "water" and float(lie["water"]) < 90.0:      # only a landing opens at the waterline
		for _n in 14:
			if _shore_m(design, c, maxf(hl, hw)) >= SHORE_M + 3.0:
				break
			c += (c - (lie["water_at"] as Vector2)).normalized() * 2.0
	var v := Vector2(-u.y, u.x)
	if open != Vector2.ZERO and absf(v.dot(open)) > 0.5:
		v = v * signf(v.dot(open))
	var rim := PackedVector2Array()
	var rag := 0.26 if id == "clearing" else 0.14
	if id == "clearing":
		hl *= 0.94
	for i2 in 24:
		var d := SettlementCity.round24()[i2]
		var e4 := pow(d.x * d.x * d.x * d.x + d.y * d.y * d.y * d.y, 0.25)          # between a round and a square
		var p := Vector2(d.x * hl, d.y * hw) * (lerpf(1.0, 1.0 / e4, 0.5) * (1.0 - rag + rag * (RealmRng.draw_f01(s, ent, K_RIM, i2 / 2) + RealmRng.draw_f01(s, ent, K_RIM, ((i2 + 1) / 2) % 12))))
		if id == "goose":                          # narrow where the flock is driven in, broad at its head
			p.y *= lerpf(0.45, 1.12, clampf(0.5 + p.x / hl * 0.5, 0.0, 1.0))
		rim.append(c + u * p.x + v * p.y)
	out["poly"] = rim
	out["open"] = open
	out["along"] = v if open == Vector2.ZERO else u
	out["out"] = u if open == Vector2.ZERO else open
	out["head"] = c + u * hl
	# the lane before the fronts: round the whole ground, or only where houses stand
	var ring := PackedVector2Array()
	if open == Vector2.ZERO:
		ring = rim.duplicate()
		ring.append(rim[0])
	else:
		var from := 0
		var most := 0
		for i3 in 24:                             # a ragged rim comes back to the open side more than once: the longest stretch between
			if is_open(rim[i3], out) and not is_open(rim[(i3 + 1) % 24], out):
				var run := 0
				while run < 24 and not is_open(rim[(i3 + 1 + run) % 24], out):
					run += 1
				if run > most:
					most = run
					from = i3 + 1
		for i4 in 24:
			var pt := rim[(from + i4) % 24]
			if is_open(pt, out):
				break
			ring.append(pt)
	out["edge"] = ring
	out["closed"] = open == Vector2.ZERO
	var near := rim[0]
	for p2 in rim:
		if p2.distance_to(g.c) < near.distance_to(g.c):
			near = p2
	if near.distance_to(g.c) > 3.0 and not Geometry2D.is_point_in_polygon(g.c, rim):
		out["way"] = PackedVector2Array([g.c, near.lerp(c, 0.15)])
	if by.has("row"):
		var top := c + u * hl * 0.92
		var row := PackedVector2Array([top])
		var turn := 0.35 * left
		for i5 in range(1, int(float(by["row"]) / 6.0) + 1):
			row.append(row[row.size() - 1] + u.rotated(turn * sin(float(i5) * 0.55)) * 6.0)
		out["row"] = row
	return _boxed(out)


## Does this side of it stay open? `p` seen from its middle.
static func is_open(p: Vector2, place: Dictionary) -> bool:
	var o: Vector2 = place["open"]
	if o == Vector2.ZERO:
		return false
	var mid := SettlementCity.poly_mid(place["poly"])
	var most := 0.1
	for q: Vector2 in place["poly"]:
		most = maxf(most, (q - mid).dot(o))
	return (p - mid).dot(o) > most * 0.45


static func _boxed(out: Dictionary) -> Dictionary:
	var rc := Rect2((out["poly"] as PackedVector2Array)[0], Vector2.ZERO)
	for p: Vector2 in out["poly"]:
		rc = rc.expand(p)
	out["rect"] = rc
	return out


## How far the ground of the houses on this side of the way is clear of every other road, 40 m at most.
static func _free(g: SettlementCity.Ground, first: Vector2, side: Vector2, hl: float, hw: float) -> float:
	var out := 40.0
	for rd: Dictionary in g.cx.design.plan.get("roads", []):
		for t: float in [0.2, 1.0, 1.8]:
			var p := g.c + first * hl * t + side * (hw * 2.0 + 9.0)
			var d := SettlementPlanner.poly_dist(p, rd["points"])
			if d < hw * 2.0 + 4.0:
				out = minf(out, d)
	return out


const REACH_M := 4.0                   # so near a way a field and a yard begin
const LAND_M := 0.3                    # so far its ground is smoothed away from the land it lies on,
const OFF_LAND_M := 1.0               # so far at most a yard or a field is cut into its land or made up over it
const DECK_M := 0.6                   # a jetty's boards lie so far over the water,
const WAY_FALL := 0.5                 # the way down to it falls no steeper than this,
const BOAT_M := 0.7                   # ... and a boat floats at its head in at least this much


## A landing's jetty: footed on the bank as high as its boards lie, out over the water until a boat floats at its head, never past two
## fifths of the river; and the trodden way down to it from the ground's rim. {id, pos, dir (out over the water), half_len, half_width, deck_y, water_y, deep (at its
## head), way}, a bridge's record (RegionDesign.bridges) with one end; {} where the bank has no place for one.
static func jetty(b: SettlementCity.Build, place: Dictionary, gy: float) -> Dictionary:
	var cx := b.g.cx
	var d := cx.design
	var best := {}
	var poly: PackedVector2Array = place["poly"]
	var o: Vector2 = place["open"]
	for i in poly.size():
		if (poly[i] - SettlementCity.poly_mid(poly)).dot(o) <= 0.0:
			continue
		for turn: float in [0.0, 0.25, -0.25, 0.5, -0.5]:
			var out := o.rotated(turn)
			var k := 0.0
			while k < 40.0 and VillageShape.water_m(d, poly[i] + out * k) > -0.5:
				k += 0.5
			var wy := d.water_at((poly[i] + out * k).x, (poly[i] + out * k).y)
			if k >= 40.0 or wy <= RegionDesign.NO_WATER:
				continue
			var deck := ceilf((wy + DECK_M) * 4.0) * 0.25
			var foot := k
			while foot > 0.0 and cx.lay_y(poly[i] + out * foot) < deck - 0.12:
				foot -= 0.5
			foot = maxf(foot - 0.6, 0.0)
			var river := d._query_river_info((poly[i] + out * k).x, (poly[i] + out * k).y).y * 2.0
			var head := k + 1.5
			var deep := 0.0
			while head < k + maxf(river * 0.45, 3.5):
				var h := poly[i] + out * head
				deep = wy - d.sample_height(h.x, h.y)
				if deep >= BOAT_M and head >= k + 4.5:
					break
				head += 0.5
			var score := head - foot + foot * 0.6 + absf(turn) * 4.0 + (20.0 if deep < BOAT_M else 0.0) + (20.0 if absf(cx.lay_y(poly[i] + out * foot) - deck) > 0.45 else 0.0)
			if best.is_empty() or score < float(best["score"]):
				best = {"score": score, "rim": poly[i], "out": out, "foot": foot, "head": head, "deck": deck, "wy": wy, "deep": deep}
	if best.is_empty():
		cx.miss("jetty")
		return {}
	var at: Vector2 = best["rim"]
	var dir: Vector2 = best["out"]
	var way := PackedVector2Array()
	var q := -1.0
	while q <= float(best["foot"]) + 0.8:
		var p := (at + dir * q).snapped(Vector2(0.25, 0.25))
		var fall := WAY_FALL * maxf(float(best["foot"]) - q, 0.0)       # a high bank is cut down to the boards, a low one made up to them
		var py := clampf(MarketPlace._y(cx, p, gy), float(best["deck"]) - fall, float(best["deck"]) + fall)
		SettlementPlanner._pad(cx, SettlementPlanner._group(cx, p, 0, 0.0), PackedFloat64Array([p.x, p.y, 1.4, py, float(F.Mat.DIRT) + (RegionPageField.LAND if d.country_rev >= RegionSwitch.TOWNED else 0.0), 0.0, 0.0, 2.5 if d.country_rev >= RegionSwitch.TOWNED else 0.5]))      # (its cut through the bank is a slope, not a trench)
		way.append(p)
		q += 1.0
	place["shore"] = [at + dir * float(best["foot"]), dir]           # where nets dry and barrels wait
	var half := (float(best["head"]) - float(best["foot"])) * 0.5
	var mid := at + dir * (float(best["foot"]) + half)
	b.g.take_all(SettlementCity.foot_rects(at + dir * float(best["head"]) * 0.5, Vector2(1.9, float(best["head"]) * 0.5), dir, 0.3))
	return {"id": "%s_jetty" % b.sid, "jetty": true, "pos": mid, "dir": dir, "half_len": half, "half_width": 1.1, "deck_y": float(best["deck"]), "water_y": float(best["wy"]), "deep": float(best["deep"]), "way": way}


## Metres of bank round a ground of this size.
static func _shore_m(design: RegionDesign, c: Vector2, r: float) -> float:
	var out := 999.0
	for d: Vector2 in SettlementCity.round24():
		out = minf(out, VillageShape.water_m(design, c + d * r))
	return out


## Within `m` metres of any water: the river, a lake, or a pond.
static func is_wet(design: RegionDesign, p: Vector2, m: float) -> bool:
	if VillageShape.water_m(design, p) < m:
		return true
	for d: Vector2 in [Vector2.ZERO, Vector2(m, 0), Vector2(-m, 0), Vector2(0, m), Vector2(0, -m)]:
		var q := p + d
		if design.water_at(q.x, q.y) > design.sample_height(q.x, q.y):
			return true
	return false


static func _dry(design: RegionDesign, c: Vector2, u: Vector2, v: Vector2, hl: float, hw: float) -> bool:
	for x: float in [-0.9, -0.45, 0.0, 0.45, 0.9]:
		if VillageShape.water_m(design, c + u * hl * x + v * hw * sqrt(1.0 - x * x * 0.8)) < 3.0:
			return false
	return true


## The road's last `m` metres before the place's middle, from there outwards.
static func _road_of(ms: Array, c: Vector2, first: Vector2, m: float) -> PackedVector2Array:
	for road: Dictionary in ms:
		if MarketPlace._way_out(road["points"], c).dot(first) > 0.7:
			return MarketPlace._cut_at(road["points"], c, m)
	return MarketPlace._cut_at(PackedVector2Array([c, c + first * 80.0]), c, m)


## Every point of a street from which a door looks on the common ground: [street, metres along, side, the front's edge].
static func _fronts(b: SettlementCity.Build, place: Dictionary) -> Array:
	var poly: PackedVector2Array = place["poly"]
	var out: Array = []
	for si in b.streets.size():
		var st: Dictionary = b.streets[si]
		if st.has("court"):
			continue
		var pts: PackedVector2Array = st["points"]
		var L := SettlementPlanner.poly_len(pts)
		var hw := float(st["half_width"])
		var k := 0.5
		while k < L:
			var pa: Array = SettlementPlanner.poly_at(pts, k)
			var tg: Vector2 = pa[1]
			for side: float in [1.0, -1.0]:
				var nrm := Vector2(-tg.y, tg.x) * side
				var edge: Vector2 = (pa[0] as Vector2) + nrm * hw
				if bool(st.get("row", false)):
					if k > 5.0:
						out.append([si, k, side, edge, true])
				elif not Geometry2D.is_point_in_polygon(edge + nrm * 0.5, poly) and _sees(edge, -nrm, poly) and not is_open(edge, place):
					out.append([si, k, side, edge, false])
			k += 1.0
	return out


static func _sees(door: Vector2, dir: Vector2, poly: PackedVector2Array) -> bool:
	for m: float in [1.0, 3.0, 5.0, 7.0]:
		if Geometry2D.is_point_in_polygon(door + dir * m, poly):
			return true
	return false


## Its buildings, each with its door to the common ground: what the traveller asks for by the way in, the landmark at the head, the
## work where carts and its trade want it, the homes shoulder to shoulder between them. Returns the homes raised.
static func build(b: SettlementCity.Build, place: Dictionary, kind: Dictionary, works: Array, homes_n: int, trade: Dictionary, first: Vector2, gy: float) -> int:
	var cx := b.g.cx
	var poly: PackedVector2Array = place["poly"]
	if bool(place.get("at_edge", false)):          # the fold and the fields have their ground before anybody builds on it
		place["edge_at"] = at_the_edge(b, place, String((place["common"] as Array)[0]))
	_passing(b, SettlementCity.poly_mid(poly))
	if bool(kind.get("core", false)):
		place["alehouse"] = true                 # a village has its inn   # theme-lint: ok (a key of quarters.json)
	if String(place["lies"]) == "bank":             # and the way to the boats before anybody builds across it
		place["jetty"] = jetty(b, place, gy)
	place["acres"] = []
	acres(b, place, kind, gy, true)
	var fronts := _fronts(b, place)
	var on_row := fronts.filter(func(f: Array) -> bool: return bool(f[4]))
	var on_ground := fronts.filter(func(f: Array) -> bool: return not bool(f[4]))
	var on_road := _along(b, place, CORE_ROAD_M if bool(kind.get("core", false)) else 62.0)       # where the ground is too narrow, as in a fork, the rest stand on the road
	var this_bank := on_road.filter(func(f: Array) -> bool: return not bool(f[5]))
	var small := _homes(b)
	var mid := SettlementCity.poly_mid(poly)
	var road := mid + first * 30.0
	var wet: Array = trade.get("work_by_water", [])
	var ranks := {"inn": 0, "landmark": 1, "work": 2}  # theme-lint: ok (a role id of the record)
	var order: Array = works.duplicate()
	order.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return int(ranks.get(p["role"], 2)) < int(ranks.get(q["role"], 2)))
	for w: Dictionary in order:
		var type := String(w["type"])
		var role := String(w["role"])
		var cost := func(f: Array) -> float:
			var e: Vector2 = f[3]
			if wet.has(type):
				return VillageShape.water_m(cx.design, e)
			match role:
				"inn":  # theme-lint: ok (a role id of the record)
					return e.distance_to(road)
				"landmark":
					return e.distance_to(place["head"])
			return e.distance_to(road) * 0.5 - e.distance_to(place["head"]) * 0.5 + (0.0 if bool(b.streets[int(f[0])]["real"]) else 6.0)
		var extra := {"quarter": "q0"}
		if w.has("since"):
			extra.merge({"since": int(w["since"]), "fate": w.get("fate", [])})
		var model0 := _model(b, w)
		if role == "inn" and not bool(place["alehouse"]):      # six houses do not carry an inn: somebody has a bed to let # theme-lint: ok (a role id of the record)
			model0 = String(small[small.size() / 2])
			extra["let"] = true
		if not _put(b, on_ground, place, type, role, model0, cost, extra) and not _put(b, this_bank, place, type, role, model0, cost, extra):
			cx.miss("quarter_%s" % type)
			w["out"] = true
	var made := 0
	for n in homes_n:
		var model := String(small[small.size() - 1]) if n == 0 else String(small[0])      # the old house, and the small ones that came after it
		if n > 0 and small.size() > 2 and RealmRng.draw_f01(cx.s, cx.ent, K_PLOT, 10 + n) < 0.35:
			model = String(small[1])
		var cost2 := func(f: Array) -> float:                  # beside the last neighbour: no house stands alone in a gap
			var near := 60.0 if b.buildings.is_empty() or not bool(f[4]) else 0.4 * (f[3] as Vector2).distance_to(place["head"])
			for h: Dictionary in b.buildings:
				near = minf(near, (h["edge"] as Vector2).distance_to(f[3]))
			return near
		if n == homes_n / 2 and homes_n > 2 and RealmRng.draw_f01(cx.s, cx.ent, K_PLOT, 0) < float(b.r["quarters"]["empty_plot"]):
			_leave(b, on_row if not on_row.is_empty() else on_ground, place, String(small[0]), cost2)
		var where := on_row if not on_row.is_empty() and n > 0 and not bool(kind.get("core", false)) else on_ground      # the old house by the ground, the rest up the hill
		var stands := false
		for m: String in ([model] if model == String(small[0]) else [model, String(small[0])]):      # no room for the large one: a small one
			var said := {"quarter": "q0", "old": true} if n == 0 and m == model else {"quarter": "q0"}
			stands = _put(b, where, place, m, "home", m, cost2, said) or _put(b, on_row, place, m, "home", m, cost2, said) or _put(b, fronts, place, m, "home", m, cost2, said) or _put(b, on_road, place, m, "home", m, cost2, said)
			if stands:
				break
		if not stands and b.buildings.size() < int(kind["houses"][0]):      # fewer than make a quarter: further along the road
			stands = _put(b, _along(b, place, CORE_ROAD_M), place, String(small[0]), "home", String(small[0]), cost2, {"quarter": "q0"})
		if not stands:
			cx.miss("quarter_home")
			break
		b._yard(trade, b.last_spot, b.buildings.size() - 1)
		made += 1
	acres(b, place, kind, gy, false)               # what is still wanting, where nobody lives
	place["watering"] = watering(b, place, gy)
	return made


## The country's roads that pass close by without ending here are streets of the place too: its houses and fields may lie on them.
static func _passing(b: SettlementCity.Build, mid: Vector2) -> void:
	var had := b.streets.map(func(s0: Dictionary) -> String: return String(s0.get("road", "")))
	for rd: Dictionary in b.g.cx.design.plan.get("roads", []):
		if had.has(String(rd["id"])) or SettlementPlanner.poly_dist(mid, rd["points"]) > 34.0:
			continue
		var near := PackedVector2Array()
		for p in SettlementPlanner.poly_steps(rd["points"], 4.0):
			if p.distance_to(mid) < 95.0:
				near.append(p)
			elif near.size() > 5:
				break
			else:
				near.clear()
		if near.size() > 5:
			var st := {"points": near, "half_width": float(rd["half_width"]), "real": true, "ring": false, "lane": false, "from_m": 0.0, "level": 0, "main": true, "road": String(rd["id"]), "passing": true}
			b.streets.append(st)
			b.g.add_street(st, b.streets.size() - 1)


## A road in two, each from the point nearest to `mid` outwards.
static func _halves(pts: PackedVector2Array, mid: Vector2) -> Array:
	var at := 0
	for i in pts.size():
		if pts[i].distance_squared_to(mid) < pts[at].distance_squared_to(mid):
			at = i
	var back := pts.slice(0, at + 1)
	back.reverse()
	return [pts.slice(at), back].filter(func(h: PackedVector2Array) -> bool: return h.size() > 3)


## Does the river run between the two? A home may stand beyond the bridge; its works and its inn keep to the bank of their ground.
static func _over_water(design: RegionDesign, a: Vector2, c: Vector2) -> bool:
	var L := a.distance_to(c)
	var k := 0.0
	while k < L:
		var w := VillageShape.water_m(design, a.lerp(c, k / L))
		if w < 0.0:
			return true
		k += maxf(w, 1.0)
	return false


## Both sides of its road from the ground outwards, but not the open side before it: [street, metres along, side, edge, true, beyond the river].
static func _along(b: SettlementCity.Build, place: Dictionary, reach: float) -> Array:
	var out: Array = []
	var mid := SettlementCity.poly_mid(place["poly"])
	var o: Vector2 = place["open"]
	for si in b.streets.size():
		var st: Dictionary = b.streets[si]
		if not bool(st.get("real", false)):
			continue
		var pts: PackedVector2Array = st["points"]
		var k := 0.5
		var L := SettlementPlanner.poly_len(pts) if bool(st.get("passing", false)) else minf(SettlementPlanner.poly_len(pts), reach)
		while k < L:
			var pa: Array = SettlementPlanner.poly_at(pts, k)
			if (pa[0] as Vector2).distance_to(mid) > reach:
				k += 1.0
				continue
			var beyond := _over_water(b.g.cx.design, mid, pa[0])
			for side: float in [1.0, -1.0]:
				var nrm := Vector2(-(pa[1] as Vector2).y, (pa[1] as Vector2).x) * side
				var edge: Vector2 = (pa[0] as Vector2) + nrm * float(st["half_width"])
				var off := edge - mid
				if Geometry2D.is_point_in_polygon(edge + nrm, place["poly"]) or o != Vector2.ZERO and nrm.dot(o) > 0.3 and absf(off.dot(Vector2(-o.y, o.x))) < 20.0:
					continue
				out.append([si, k, side, edge, true, beyond])
			k += 1.0
	return out


## Where the thing that is too large for the middle stands: at the ground's open side, half outside, and over the road where that is the
## open side: [pos, the way it looks], or []. Chosen before the houses, which keep off it.
static func at_the_edge(b: SettlementCity.Build, place: Dictionary, type: String) -> Array:
	var h := SettlementCity._square_half(type, 0)
	var poly: PackedVector2Array = place["poly"]
	var mid := SettlementCity.poly_mid(poly)
	var o: Vector2 = place["open"]
	var x := Vector2(-o.y, o.x)
	var over := String(place["lies"]) == "fields"
	if bool(place.get("at_end", false)):          # a forge at the end of its yard, its fire to the men who work there
		for e: Vector2 in [place["along"], -(place["along"] as Vector2)]:
			var far := 0.0
			for p0: Vector2 in poly:
				far = maxf(far, (p0 - mid).dot(e))
			for k in 6:
				var a2 := (mid + e * (far - h.y - 0.6 - float(k)) - o * 0.5).snapped(Vector2(0.125, 0.125))
				var ex := Vector2(-e.y, e.x)
				if [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)].all(func(s: Vector2) -> bool: return Geometry2D.is_point_in_polygon(a2 + ex * h.x * s.x + e * h.y * s.y, poly)):
					return [a2, -e]
		return []
	for o1: Vector2 in [o, x, -x]:                 # on the open side; where the land gives no room there, at an end of the ground
		var x1 := Vector2(-o1.y, o1.x)
		var most := 0.0
		for p: Vector2 in poly:
			most = maxf(most, (p - mid).dot(o1))
		for off: float in ([h.y + 5.0, h.y + 6.5, h.y + 8.0, h.y + 11.0] if over and o1 == o else [0.0, 1.5, 3.0, h.y + 1.0, h.y + 4.0]):
			for i in 15:
				var along := float((i + 1) / 2) * 2.0 * (1.0 if (i & 1) == 0 else -1.0)
				var at := (mid + o1 * (most + off) + x1 * along).snapped(Vector2(0.125, 0.125))
				if VillageShape.water_m(b.g.cx.design, at) < h.length() + 1.0 or b.g.street_hit_turned(at, -o1, h, 0.8) \
						or not RegionSites.pad_allowed(b.g.cx.design, PackedFloat64Array([at.x, at.y, h.length(), 0.0, -1.0, 0.0, 0.0, 1.0])):
					continue
				if b.g.cx.by_road(at, h.y + 0.8):
					continue
				b.g.take_all(SettlementCity.foot_rects(at, h, -o1, 1.5))
				return [at, -o1]
	return []


## A farm's own fields: two or three side by side, each a few long strips that run away from the road, a track between them. They begin
## at the open side of its ground, laid before anybody builds there; where it has none, or the land is taken, along the road that comes in,
## after the houses. place["acres"]: each
## {pos, dir (away from the road), half (across, along), strips [[where it begins, how long]]}, and gives the farmhands and the scarecrow a square inside each (b.fields).
static func acres(b: SettlementCity.Build, place: Dictionary, q: Dictionary, gy: float, before_houses: bool) -> void:
	var cx := b.g.cx
	var out: Array = place["acres"]
	var want := int((b.r["quarters"]["core_acres" if bool(q.get("core", false)) else "acres"] as Dictionary).get(q["kind"], 2 if bool(q.get("core", false)) else 0))      # a village eats, whatever its work
	var o: Vector2 = place["open"]
	if want == 0 or before_houses and o == Vector2.ZERO:
		return
	var ways: Array = []
	var mid := SettlementCity.poly_mid(place["poly"])
	for s0: Dictionary in b.streets:
		if bool(s0.get("passing", false)):
			for half: PackedVector2Array in _halves(s0["points"], mid):
				ways.append({"points": half, "half_width": s0["half_width"]})
		elif bool(s0.get("real", false)):
			ways.append(s0)
	for st: Dictionary in ways:
		var pts: PackedVector2Array = st["points"]
		var L := minf(SettlementPlanner.poly_len(pts), 95.0)
		var tg0: Vector2 = SettlementPlanner.poly_at(pts, 12.0)[1]
		var sides := [1.0, -1.0]
		if o != Vector2.ZERO and Vector2(-tg0.y, tg0.x).dot(o) < 0.0:
			sides.reverse()
		for side: float in (sides.slice(0, 1) if before_houses else sides):
			var k := 2.0
			while k < L and out.size() < want:
				var n := 4 + int(RealmRng.draw_f01(cx.s, cx.ent, K_ACRE, out.size()) * 3.0)      # strips
				var pa: Array = SettlementPlanner.poly_at(pts, k + float(n) * STRIP_M * 0.5)
				var away := Vector2(-(pa[1] as Vector2).y, (pa[1] as Vector2).x) * side
				var x := Vector2(-away.y, away.x)
				var runs: Array = []
				for i in n:
					var from: Vector2 = (pa[0] as Vector2) + x * (float(i) - float(n - 1) * 0.5) * STRIP_M + away * (float(st["half_width"]) + 3.0)
					var ask := 30.0 + 16.0 * RealmRng.draw_f01(cx.s, cx.ent, K_ACRE, 20 + out.size()) + 4.0 * RealmRng.draw_f01(cx.s, cx.ent, K_ACRE, 40 + out.size() * 8 + i)
					runs.append([from, _run(b, from, away, ask, pts)])
				runs = runs.filter(func(rn: Array) -> bool: return float(rn[1]) >= 15.0)
				if runs.size() < 3 or absf(((runs[-1][0] as Vector2) - (runs[0][0] as Vector2)).length() - float(runs.size() - 1) * STRIP_M) > 0.1:
					k += 3.0
					continue
				_plough(b, place, out, runs, away, gy)
				k += float(n) * STRIP_M + 3.2            # and the track beside it


## How far a strip from here may go that way: to a house, a road, the water, or a step in the land.
static func _run(b: SettlementCity.Build, from: Vector2, away: Vector2, most: float, own: PackedVector2Array) -> float:
	var cx := b.g.cx
	var got := 0.0
	var last := cx.lay_y(from)
	var steps := cx.design.country_rev >= RegionSwitch.QUARTERED
	while got < most:
		var p := from + away * (got + 1.5)
		var hl := Vector2(STRIP_M * 0.5, 1.5)
		var y := cx.lay_y(p)
		if absf(y - last) > 0.55 or steps and _step_m(b.g, p) > OFF_LAND_M * 0.85 or VillageShape.water_m(cx.design, p) < SHORE_M + 3.0 or is_wet(cx.design, p, STRIP_M * 0.5 + 2.0) or SettlementPlanner.poly_dist(p, own) < 2.5 \
				or not b.g.all_free(SettlementCity.foot_rects(p, hl, away, 0.4)) or b.g.street_hit_turned(p, away, hl, 0.3) \
				or not RegionSites.pad_allowed(cx.design, PackedFloat64Array([p.x, p.y, 2.0, 0.0, -1.0, 0.0, 0.0, 1.0])):
			cx.miss("acre")
			break
		if cx.by_road(p, 2.2):
			cx.miss("acre_road")
			return got
		last = y
		got += 3.0
	return got


## A place a few steps from water has its trodden path to it, where the bank lets one down: from the ground's rim or the road, past
## no house and over no field. Its line, or nothing.
static func watering(b: SettlementCity.Build, place: Dictionary, gy: float) -> PackedVector2Array:
	var cx := b.g.cx
	var out := PackedVector2Array()
	if float(place["water_m"]) > 72.0 or String(place["lies"]) == "bank" or String(place["lies"]) == "stream":
		return out
	var mid := SettlementCity.poly_mid(place["poly"])
	var shore: Array = []
	for d: Vector2 in SettlementCity.round24():
		var r := 10.0
		while r < 84.0:
			if VillageShape.water_m(cx.design, mid + d * r) < 1.0:
				shore.append(mid + d * r)
				break
			r += 2.0
	var from: Array = []
	for i in (place["poly"] as PackedVector2Array).size():
		if i % 2 == 0:
			from.append(place["poly"][i])
	for st: Dictionary in b.streets:
		if bool(st.get("real", false)):
			var k := 4.0
			while k < minf(SettlementPlanner.poly_len(st["points"]), 60.0):
				from.append(SettlementPlanner.poly_at(st["points"], k)[0])
				k += 4.0
	var pairs: Array = []
	for f: Vector2 in from:
		for s: Vector2 in shore:
			if f.distance_to(s) < 60.0:
				pairs.append([f.distance_to(s) + 0.25 * f.distance_to(mid), f, s])
	pairs.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0] if p[0] != q[0] else (p[1] as Vector2) < (q[1] as Vector2))
	for pr: Array in pairs.slice(0, 60):
		var a: Vector2 = pr[1]
		var z: Vector2 = pr[2]
		if b.house_on(a, z, 1.6) or (place["acres"] as Array).any(func(ac: Dictionary) -> bool: return SettlementCity.crosses((a + z) * 0.5, (z - a).normalized(), Vector2(1.2, a.distance_to(z) * 0.5), ac["pos"], ac["dir"], ac["half"], 0.0)):
			continue
		if place.has("edge_at") and not (place["edge_at"] as Array).is_empty() and SettlementPlanner.seg_dist(place["edge_at"][0], a, z) < 7.5:
			continue
		var line := PackedVector2Array()
		var x := Vector2(-(z - a).y, (z - a).x).normalized()
		var m := a.distance_to(z)
		var ok := true
		var last := cx.lay_y(a)
		var k2 := 0.0
		while k2 <= m:
			var p := a.lerp(z, k2 / m) + x * sin(k2 / m * PI) * minf(m * 0.06, 2.0)
			if VillageShape.water_m(cx.design, p) < 0.8:
				break
			var y := cx.lay_y(p)
			if absf(y - last) > 0.45 or not RegionSites.pad_allowed(cx.design, PackedFloat64Array([p.x, p.y, 1.0, 0.0, -1.0, 0.0, 0.0, 0.5])):
				ok = false
				break
			last = y
			line.append(p.snapped(Vector2(0.25, 0.25)))
			k2 += 1.0
		if not ok or line.size() < 5:
			continue
		for p2: Vector2 in line:
			SettlementPlanner._pad(cx, SettlementPlanner._group(cx, p2, 0, 0.0), PackedFloat64Array([p2.x, p2.y, 0.8, MarketPlace._y(cx, p2, gy), float(F.Mat.DIRT), 0.0, 0.0, 0.5]))
		return line
	return out


## Its common ground follows its land: earth where it is a yard (`mat`), else the turf that grows there, and only what is walked is worn (worn).
static func common(cx: SettlementPlanner._Ctx, place: Dictionary, mat: int) -> void:
	if mat < 0 or bool(place.get("core", false)):
		return
	var poly: PackedVector2Array = place["poly"]
	var rc: Rect2 = place["rect"]
	var z := rc.position.y + 0.75
	while z < rc.end.y:
		var x := rc.position.x + 0.75
		while x < rc.end.x:
			var p := Vector2(x, z)
			if Geometry2D.is_point_in_polygon(p, poly):
				SettlementPlanner._pad(cx, "c", PackedFloat64Array([p.x, p.y, 1.9, cx.lay_y(p), float(mat) + RegionPageField.LAND, 0.0, 0.0, 1.25]))
			x += 2.0
		z += 2.0


const WORN_HALF := 1.1
const LANE_M := 1.6                    # half a village's lane: a cart, and one who walks by it
const CARTS_M := 2.2                   # and before its hall and its inn, where carts pass

## Where a village walks: from every door on its green and from every way that comes to it to the well, a trodden line, never quite straight; and
## stone only where feet and buckets make a mire of the turf, round the well and before the hall.
static func worn(b: SettlementCity.Build, place: Dictionary, pieces: Array) -> void:
	var cx := b.g.cx
	banks(b)
	if not bool(place.get("core", false)):
		return
	var poly: PackedVector2Array = place["poly"]
	var well := Vector2.INF
	for pc: Dictionary in pieces:
		if String(pc["type"]).contains("well"):
			well = pc["pos"]
	var to := well if well.is_finite() else SettlementCity.poly_mid(poly)
	for h: Dictionary in b.buildings:
		if MarketPlace.looks_on(h, poly):
			if String(h["role"]) == "landmark":
				var f := SettlementPlanner.in_world(h, Vector2(0, 1))
				var x := SettlementPlanner.in_world(h, Vector2(1, 0))
				for i in 3:
					var pp := (h["door"] as Vector2) + f * 2.2 + x * (float(i) - 1.0) * 1.8
					SettlementPlanner._pad(cx, "c", PackedFloat64Array([pp.x, pp.y, 1.9, cx.lay_y(pp), float(F.Mat.COBBLE) + RegionPageField.LAND, 0.0, 0.0, 0.75]))
	for line: PackedVector2Array in worn_lines(b, place, pieces):
		for i2 in line.size():
			var q := line[i2]
			if b.buildings.any(func(h: Dictionary) -> bool: return SettlementCity.crosses(q, Vector2(0, 1), Vector2(0.9, 0.9), h["pos"], SettlementPlanner.in_world(h, Vector2(0, 1)), SettlementPlanner.own_half(h), 0.2)):
				continue
			SettlementPlanner._pad(cx, "c", PackedFloat64Array([q.x, q.y, WORN_HALF, cx.lay_y(q), float(F.Mat.DIRT) + RegionPageField.LAND, 0.0, 0.0, 0.75]))
	if well.is_finite():
		SettlementPlanner._pad(cx, "c", PackedFloat64Array([well.x, well.y, 3.4, cx.lay_y(well), float(F.Mat.COBBLE) + RegionPageField.LAND, 0.0, 0.0, 1.0]))


## The lines a village treads over its green: from the doors that look on it and from each road that passes, to the well; a point a metre.
static func worn_lines(b: SettlementCity.Build, place: Dictionary, pieces: Array) -> Array[PackedVector2Array]:
	var cx := b.g.cx
	var poly: PackedVector2Array = place["poly"]
	var to := SettlementCity.poly_mid(poly)
	for pc: Dictionary in pieces:
		if String(pc["type"]).contains("well"):
			to = pc["pos"]
	var from: Array = []
	for h: Dictionary in b.buildings:
		if MarketPlace.looks_on(h, poly):
			from.append((h["door"] as Vector2) + SettlementPlanner.in_world(h, Vector2(0, 1)) * 1.0)
	for st: Dictionary in b.streets:
		if bool(st.get("real", false)):
			var near := Vector2.INF
			var k := 0.0
			while k < SettlementPlanner.poly_len(st["points"]):
				var p: Vector2 = SettlementPlanner.poly_at(st["points"], k)[0]
				if p.distance_to(to) < near.distance_to(to):
					near = p
				k += 2.0
			if near.distance_to(to) < 45.0:
				from.append(near)
	from.sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.distance_squared_to(to) < q.distance_squared_to(to) if p.distance_squared_to(to) != q.distance_squared_to(to) else p < q)
	var out: Array[PackedVector2Array] = []
	var taken: Array[Vector2] = []
	for n in from.size():
		var a: Vector2 = from[n]
		var m := a.distance_to(to)
		var toward := (a - to).normalized()
		if m < 4.0 or taken.any(func(o: Vector2) -> bool: return o.dot(toward) > 0.72):      # who comes from the same side goes in the same tread
			continue
		taken.append(toward)
		var side := Vector2(-(to - a).y, (to - a).x) / m
		var bend := (RealmRng.draw_f01(cx.s, cx.ent, K_WORN, n) - 0.5) * minf(m * 0.16, 4.0)
		var line := PackedVector2Array()
		var k2 := 0.0
		while k2 < m - 2.0:
			line.append(a.lerp(to, k2 / m) + side * bend * sin(k2 / m * PI))
			k2 += 1.0
		out.append(line)
	return out


## What a village keeps on its green (quarter_ground.json, green): each thing at the edge of a line that is trodden to it, none in a way, none
## within a few metres of another.
static func on_green(st: MarketPlace.Stand) -> void:
	var b := st.b
	var cx := b.g.cx
	var ru: Dictionary = b.r["quarters"].get("green", {})
	var lines := worn_lines(b, st.sp, st.pieces)
	if ru.is_empty() or lines.is_empty():
		return
	for line: PackedVector2Array in lines:
		st.near_lanes.append([line, 0.7])
	var folk := String(st.sp.get("people", ""))
	var want: Array = [(ru["stone"] as Dictionary).get(folk, ru["stone"]["else"])]
	want.append_array(ru["things"])
	for n0 in want.size() * 2:
		var n := n0 % want.size()
		var small := n0 >= want.size()                       # a small green with one thing on it: they stand closer, nearer the lines' ends, and a second bench far from the first is one too
		if small and st.pieces.filter(func(o: Dictionary) -> bool: return String(o["by"]) == "worn").size() >= 2:
			break
		var type := String(want[n])
		if n > 0 and not small and st.pieces.any(func(o: Dictionary) -> bool: return String(o["type"]) == type):
			continue
		var h := st.half(type)
		var at0 := int(RealmRng.draw_f01(cx.s, cx.ent, K_GREEN, n) * float(lines.size()))
		var done := false
		for q in lines.size():
			var line2: PackedVector2Array = lines[(at0 + q) % lines.size()]
			for step in range(1 if small else line2.size() / 4, line2.size() - 2):
				var p := line2[step]
				var tg := (line2[step + 1] - p).normalized()
				for sg: float in [1.0, -1.0]:
					var out := Vector2(-tg.y, tg.x) * sg
					var at := p + out * (0.7 + 0.45 + h.y)
					if small and st.pieces.any(func(o2: Dictionary) -> bool: return String(o2["type"]) == type and (o2["pos"] as Vector2).distance_to(at) < 12.0):
						continue
					if done or st.stood.any(func(s0: Array) -> bool: return (s0[0] as Vector2).distance_to(at) < (2.5 if small else 5.0) + h.x) or not st.can(type, at, -out, 0.6):
						continue
					st.put(type, at, -out, "worn")
					done = true
				if done:
					break
			if done:
				break


## The ways of a village as its ground draws them (RegionPageField._trodden): its roads a lane wide while they are its own, broader before the
## hall and the inn; the yard's own lane; the lines over its green; and from every door to the way it stands on.
static func lanes(b: SettlementCity.Build, place: Dictionary, pieces: Array) -> Array:
	var out: Array = []
	var doors: Array = b.buildings.filter(func(h: Dictionary) -> bool: return ["landmark", "inn"].has(String(h["role"]))).map(func(h: Dictionary) -> Vector2: return h["door"])      # theme-lint: ok (role ids of the record)
	var ways: Array = []
	for st: Dictionary in b.streets:
		var real := bool(st.get("real", false))
		var pts: PackedVector2Array = st["points"]
		var m := SettlementPlanner.poly_len(pts)
		if m < 1.0:
			continue
		var n := maxi(int(m / 2.0), 1)
		var line := PackedVector2Array()
		var half := PackedFloat32Array()
		var warm := PackedFloat32Array()
		var far := [SettlementPlanner.poly_dist(pts[0], place["poly"]) > 14.0, SettlementPlanner.poly_dist(pts[pts.size() - 1], place["poly"]) > 14.0]
		for i in n + 1:
			var k := m * float(i) / float(n)
			var p: Vector2 = SettlementPlanner.poly_at(pts, k)[0]
			var own := 1.0
			if real and far[0]:
				own = minf(own, k / 16.0)
			if real and far[1]:
				own = minf(own, (m - k) / 16.0)
			var by := INF
			for d0: Vector2 in doors:
				by = minf(by, d0.distance_to(p))
			if not real and by_road(b.streets, p, float(st["half_width"])):      # there the road is the lane (SettlementCity.Build.lay_streets)
				if line.size() > 1:
					ways.append(line)
					out.append(_lane_rec(line, half, warm, float(st["half_width"]) + 0.9, false))
				line = PackedVector2Array()
				half = PackedFloat32Array()
				warm = PackedFloat32Array()
				continue
			line.append(p)
			warm.append(own)
			half.append(lerpf(float(st["half_width"]), lerpf(CARTS_M, minf(LANE_M, float(st["half_width"])), smoothstep(7.0, 14.0, by)), own))
		if line.size() > 1:
			ways.append(line)
			out.append(_lane_rec(line, half, warm, float(st["half_width"]) + 0.9, real))
	for w: PackedVector2Array in worn_lines(b, place, pieces):
		if w.size() > 1:
			out.append(_even_lane(w, 0.55))
	for h2: Dictionary in b.buildings:
		var door: Vector2 = h2["door"]
		var to := Vector2.INF
		for l2: PackedVector2Array in ways:
			for i2 in range(1, l2.size()):
				var c := Geometry2D.get_closest_point_to_segment(door, l2[i2 - 1], l2[i2])
				if c.distance_to(door) < to.distance_to(door):
					to = c
		if to.is_finite() and to.distance_to(door) < 14.0 and to.distance_to(door) > 1.0:
			out.append(_even_lane(PackedVector2Array([door, to]), 0.5))
	return out


## Does a lane so wide run here along a road that does its work?
static func by_road(streets: Array, p: Vector2, hw: float) -> bool:
	return streets.any(func(o: Dictionary) -> bool: return bool(o.get("real", false)) and SettlementPlanner.poly_dist(p, o["points"]) < float(o["half_width"]) + hw + 1.5)


const BANK_M := 4.0

## A house on a slope stands on a bank of turf that runs out evenly to the land. (The strips under a turned house each had a skirt of their own,
## laid one after the other: they lay across the slope as level bands.)
static func banks(b: SettlementCity.Build) -> void:
	var cx := b.g.cx
	const R := 1.0
	for h: Dictionary in b.buildings:
		var half := SettlementPlanner.own_half(h)
		var f := SettlementPlanner.in_world(h, Vector2(0, 1))
		var x := SettlementPlanner.in_world(h, Vector2(1, 0))
		var pos: Vector2 = h["pos"]
		var y := float(h["y"])
		var most := 0.0
		for k in 12:                                # on level ground it needs none
			var u := Vector2.from_angle(TAU * k / 12.0)
			var e := pos + x * u.x * (half.x + 2.5) + f * u.y * (half.y + 2.5)
			most = maxf(most, absf(cx.lay_y(e) - y))
		if most < 0.4:
			continue
		var ring: Array = []
		var near: Array = []                        # the pieces of ways close by: [a, b, half width]
		for s: Dictionary in b.streets:
			var pts: PackedVector2Array = s["points"]
			for i0 in range(1, pts.size()):
				if SettlementPlanner.seg_dist(pos, pts[i0 - 1], pts[i0]) < half.length() + BANK_M * 2.0 + float(s["half_width"]):
					near.append([pts[i0 - 1], pts[i0], float(s["half_width"])])
		var i := -half.x - BANK_M
		while i <= half.x + BANK_M:
			var j := -half.y - BANK_M
			while j <= half.y + BANK_M:
				var d := Vector2(maxf(absf(i) - half.x, 0.0), maxf(absf(j) - half.y, 0.0)).length()
				if d >= R + 0.2 and d <= BANK_M:
					var p := pos + x * i + f * j
					var room := BANK_M                  # down to the way before it, however near that is
					for w: Array in near:
						room = minf(room, d + SettlementPlanner.seg_dist(p, w[0], w[1]) - float(w[2]))
					if room >= d + 0.3:
						ring.append([p, lerpf(y, cx.lay_y(p), smoothstep(0.6, room, d))])
				j += 0.75
			i += 0.75
		for at: Array in ring:
			var q: Vector2 = at[0]
			if b.buildings.any(func(o: Dictionary) -> bool: return (o["pos"] as Vector2).distance_to(q) < 24.0 and (SettlementCity.crosses(q, Vector2(0, 1), Vector2(R, R), o["pos"], SettlementPlanner.in_world(o, Vector2(0, 1)), SettlementPlanner.own_half(o), 0.4) \
						or (o["path"] as PackedVector2Array).size() > 1 and SettlementPlanner.poly_dist(q, o["path"]) < R + 1.0 or (o["yard"] as Rect2).grow(R).has_point(q))) \
					or b.fields.any(func(r: Rect2) -> bool: return r.grow(R).has_point(q)):
				continue
			SettlementPlanner._pad(cx, String(h["group"]), PackedFloat64Array([q.x, q.y, R, float(at[1]), float(F.Mat.MEADOW) + RegionPageField.LAND, 0.0, 0.0, 0.75]))


static func _even_lane(line: PackedVector2Array, hw: float) -> Dictionary:
	var half := PackedFloat32Array()
	half.resize(line.size())
	half.fill(hw)
	var warm := PackedFloat32Array()
	warm.resize(line.size())
	warm.fill(1.0)
	return _lane_rec(line, half, warm, hw + 0.7, false)


static func _lane_rec(line: PackedVector2Array, half: PackedFloat32Array, warm: PackedFloat32Array, reach: float, ruts: bool) -> Dictionary:
	var box := Rect2(line[0], Vector2.ZERO)
	for p in line:
		box = box.expand(p)
	return {"points": line, "half": half, "warm": warm, "reach": reach, "ruts": ruts, "box": box.grow(reach)}


static func _plough(b: SettlementCity.Build, place: Dictionary, out: Array, runs: Array, away: Vector2, gy: float) -> void:
	var cx := b.g.cx
	var n := out.size()
	var x := ((runs[1][0] as Vector2) - (runs[0][0] as Vector2)).normalized()
	var long := 0.0
	for ie in runs.size():                        # turf round it all: the verge by the road, the balk beside it, and at either end the headland the plough turns on
		var ke := -1.5
		while ke <= float(runs[ie][1]) + 2.0:
			var pe := (runs[ie][0] as Vector2) + away * ke
			SettlementPlanner._pad(cx, SettlementPlanner._group(cx, pe, 0, ke), PackedFloat64Array([pe.x, pe.y, 2.9, cx.lay_y(pe), float(F.Mat.MEADOW) + RegionPageField.LAND, 0.0, 0.0, 1.0]))
			ke += 2.5
	for i0 in runs.size():                        # and bare earth between the strips
		var k0 := 1.0
		while k0 <= float(runs[i0][1]) - 0.5:
			var p0 := (runs[i0][0] as Vector2) + away * k0
			SettlementPlanner._pad(cx, SettlementPlanner._group(cx, p0, 0, k0), PackedFloat64Array([p0.x, p0.y, 2.1, cx.lay_y(p0), float(F.Mat.YARD) + RegionPageField.LAND, 0.0, 0.0, 0.75]))
			k0 += 2.0
	for i in runs.size():
		var from: Vector2 = runs[i][0]
		var m: float = runs[i][1]
		long = maxf(long, m)
		var k := 1.5
		while k <= m - 1.5:
			var p := (from + away * k).snapped(Vector2(0.25, 0.25))
			# Ridge and furrow: the standing strip lies a hand higher than the ploughed one, and no plough holds a ruler's line.
			var r01 := RealmRng.draw_f01(cx.s, cx.ent, K_ACRE, 1000 + n * 400 + i * 40 + int(k / 1.5))
			var corn := (i + n) % 2 != 0
			var off := x * (r01 - 0.5) * 0.5
			SettlementPlanner._pad(cx, SettlementPlanner._group(cx, p, 0, k), PackedFloat64Array([p.x + off.x, p.y + off.y, 1.3 + 0.35 * r01, cx.lay_y(p) + (0.2 if corn else 0.0), float(F.Mat.SILT if corn else F.Mat.SOIL) + RegionPageField.LAND, 0.0, 0.0, 0.5]))
			k += 1.5
	var mid := ((runs[0][0] as Vector2) + (runs[-1][0] as Vector2)) * 0.5 + away * long * 0.5
	var half := Vector2(float(runs.size()) * STRIP_M * 0.5, long * 0.5)
	b.g.take_all(SettlementCity.foot_rects(mid, half, away, 0.8))
	# the track beside it, from the road to its far end
	var t0 := (runs[-1][0] as Vector2) + x * (STRIP_M * 0.5 + 1.5) - away * 1.6
	var k2 := 0.0
	while k2 < long and n == 0:
		var tp := (t0 + away * k2).snapped(Vector2(0.25, 0.25))
		if k2 > 1.0 and (not b.g.is_free(Rect2(tp - Vector2(0.6, 0.6), Vector2(1.2, 1.2))) or VillageShape.water_m(cx.design, tp) < 5.0):
			break
		SettlementPlanner._pad(cx, SettlementPlanner._group(cx, tp, 0, k2), PackedFloat64Array([tp.x, tp.y, 1.2, cx.lay_y(tp), float(F.Mat.YARD) + RegionPageField.LAND, 0.0, 0.0, 0.75]))
		k2 += 1.0
	var inner := minf(half.x, 5.5) * 0.72         # the square a turned field holds whatever way it lies
	b.fields.append(Rect2(mid - Vector2(inner, inner), Vector2(inner, inner) * 2.0))
	var at := (mid + x * (half.x - 2.2) * (1.0 if (n & 1) == 0 else -1.0)).snapped(Vector2(0.25, 0.25))
	at = at.clamp(mid - Vector2(inner, inner), mid + Vector2(inner, inner))
	var grp := SettlementPlanner._group(cx, at, 0, 0.0)
	SettlementPlanner._part(cx, grp, "%s_f%d_field" % [b.sid, n + 1], "prop", "field_corner_scarecrow" if (n & 1) == 0 else "hay_rick_and_wain", at, SitePlan.quarter(-away), 3 + n % 4, MarketPlace._y(cx, at, gy), {})["of"] = "field"
	out.append({"pos": mid, "dir": away, "half": half, "strips": runs})


static func _model(b: SettlementCity.Build, w: Dictionary) -> String:
	var type := String(w["type"])
	if w.get("model", "") != "":
		type = String(w["model"])
	return b.form_of(String(w["type"]), type)


static func _put(b: SettlementCity.Build, fronts: Array, place: Dictionary, type: String, role: String, model: String, cost: Callable, extra: Dictionary) -> bool:
	var sp := _find(b, fronts, place, model, cost)
	if sp.is_empty():
		return false
	b.last_spot = sp
	b.raise(sp, type, role, model, 0.4, extra)
	return true


## A plot nobody has built on again: a gap in the row, kept free.
static func _leave(b: SettlementCity.Build, fronts: Array, place: Dictionary, model: String, cost: Callable) -> void:
	var sp := _find(b, fronts, place, model, cost)
	if sp.is_empty():
		return
	b.g.take_all(SettlementCity.foot_rects(sp["pos"], sp["half_l"], sp["dir"], 0.4))
	var hl: Vector2 = sp["half_l"]
	place["empty"] = [sp["pos"], sp["dir"], hl]


## The homes of this people for its wealth, the smallest first.
static func _homes(b: SettlementCity.Build) -> Array:
	var out: Array = []
	for n in 24:
		var m := b.home_model("", n)
		if not out.has(m):
			out.append(m)
	var m2 := func(t: String) -> float:
		var h := b.half_of(t, 0)
		return h.x * h.y
	out.sort_custom(func(a: String, c: String) -> bool: return m2.call(a) < m2.call(c) if m2.call(a) != m2.call(c) else a < c)
	return out


## A house turned a little out of its street's line, its door where it was.
static func _askew(sp: Dictionary, a: float) -> void:
	var dir := (sp["dir"] as Vector2).rotated(a)
	var hl: Vector2 = sp["half_l"]
	var door := (sp["pos"] as Vector2) + (sp["dir"] as Vector2) * hl.y
	sp["pos"] = (door - dir * hl.y - (sp["dir"] as Vector2) * hl.x * absf(sin(a))).snapped(Vector2(0.125, 0.125))
	sp["dir"] = dir
	sp["nrm"] = -dir
	sp["tg"] = (sp["tg"] as Vector2).rotated(a)
	sp["rot"] = SitePlan.quarter(dir)
	sp["half"] = Vector2(absf(dir.y) * hl.x + absf(dir.x) * hl.y, absf(dir.x) * hl.x + absf(dir.y) * hl.y)


## From here to the edge of the nearest road or street.
static func _to_way(rec: Dictionary, design: RegionDesign, p: Vector2) -> float:
	var near := INF
	for w: Dictionary in rec["streets"] + design.plan.get("roads", []):
		near = minf(near, SettlementPlanner.poly_dist(p, w["points"]) - float(w["half_width"]))
	return near


static func _too_near(place: Dictionary, p: Vector2, r: float) -> bool:
	return (place.get("keep_off", []) as Array).any(func(k: Array) -> bool: return (k[0] as Vector2).distance_to(p) < float(k[1]) + r)


static func _find(b: SettlementCity.Build, fronts: Array, place: Dictionary, model: String, cost: Callable) -> Dictionary:
	var poly: PackedVector2Array = place["poly"]
	var backs: Array = place["back"]
	var gaps: Array = place["gap"]
	var n := b.buildings.size()
	var cand: Array = []
	for f: Array in fronts:
		cand.append([cost.call(f), f])
	cand.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0] if p[0] != q[0] else (p[1][0] < q[1][0] if p[1][0] != q[1][0] else p[1][1] < q[1][1]))
	var gap := lerpf(float(gaps[0]), float(gaps[1]), RealmRng.draw_f01(b.g.cx.s, b.g.cx.ent, K_GAP, n))
	if not fronts.is_empty() and bool(fronts[0][4]):
		gap += 3.0 * RealmRng.draw_f01(b.g.cx.s, b.g.cx.ent, K_GAP, 100 + n)
	var back0 := lerpf(float(backs[0]), float(backs[1]), RealmRng.draw_f01(b.g.cx.s, b.g.cx.ent, K_BACK, n))
	for tight0: Array in [[gap, back0], [0.4, 0.6]]:
		for c: Array in cand:
			var f2: Array = c[1]
			# carts go by on a road: two metres of yard between them and the door
			var tight := [tight0[0], maxf(tight0[1], ROAD_YARD_M) if bool(b.streets[int(f2[0])].get("real", false)) else tight0[1]]
			var by_road: bool = bool(f2[4]) and float(tight0[0]) != 0.4      # along a road and a lane everybody built as they liked: farther back or nearer, a little askew
			if by_road:
				tight = [tight[0], float(tight[1]) + 3.4 * RealmRng.draw_f01(b.g.cx.s, b.g.cx.ent, K_BACK, 100 + n)]
			var sp := b.spot(int(f2[0]), float(f2[1]), float(f2[2]), model, float(tight[1]))
			if by_road:
				_askew(sp, 0.17 * (2.0 * RealmRng.draw_f01(b.g.cx.s, b.g.cx.ent, K_BACK, 200 + n) - 1.0))
			var hl: Vector2 = sp["half_l"]
			if not bool(f2[4]) and not _sees((sp["pos"] as Vector2) + (sp["dir"] as Vector2) * (hl.y - maxf(float(tight[1]) - 2.0, 0.0)), sp["dir"], poly) or not b.fits(sp, float(tight[0]), true) \
					or not b.g.all_free(SettlementCity.foot_rects(sp["pos"], hl, sp["dir"], 0.4)) or _too_near(place, sp["pos"], hl.length()):      # (a wide gap is measured by its rim: a whole house can stand inside that)
				continue
			return sp
	return {}


# ------------------------------------------------------------------ its record

## (lies: the reason of its form; open: the way its open side looks, or zero; a plot of use "empty" has no building.)
## {id, kind (lands/quarters.json), niche, people, wealth, common: {type, pos, rot (quarter turns), dir (the way its front looks), first}, form, poly (the common ground), ways: [where one comes in], way_streets,
## edge: the line round its plots, plots: [{building, type, use, poly}]}. Every building of it carries "quarter": id and "quarter_kind": kind.
static func record(b: SettlementCity.Build, place: Dictionary, pieces: Array, q: Dictionary, pf: Dictionary, ru: Dictionary) -> Dictionary:
	var plots: Array = []
	var all := PackedVector2Array()
	for p: Vector2 in place["poly"]:
		all.append(p)
	for h: Dictionary in b.buildings:
		if String(h.get("quarter", "")) != "q0" and not MarketPlace.looks_on(h, place["poly"]):
			continue
		var f := SettlementPlanner.in_world(h, Vector2(0, 1))
		var x := SettlementPlanner.in_world(h, Vector2(1, 0))
		var own := SettlementPlanner.own_half(h)
		var front := (h["pos"] as Vector2) + f * own.y
		var deep := own.y * 2.0 + float(ru["garden_m"])
		var w := own.x + 1.0
		while deep > own.y * 2.0 + 1.0 and String(place["lies"]) != "bank" and (VillageShape.water_m(b.g.cx.design, front - f * deep) < SHORE_M \
				or VillageShape.water_m(b.g.cx.design, front - f * deep + x * w) < SHORE_M or VillageShape.water_m(b.g.cx.design, front - f * deep - x * w) < SHORE_M):
			deep -= 1.0                                         # its garden ends before the bank
		var lot := PackedVector2Array([front - x * w, front + x * w, front + x * w - f * deep, front - x * w - f * deep])
		h["quarter"] = "q0"
		h["quarter_kind"] = q["kind"]
		plots.append({"building": h["id"], "type": h["type"], "use": "garden" if String(h["role"]) == "home" else String(h["role"]), "poly": lot})
		all.append_array(lot)
	if place.has("empty"):
		var e: Array = place["empty"]
		var f3: Vector2 = e[1]
		var x3 := Vector2(f3.y, -f3.x) * ((e[2] as Vector2).x + 1.0)
		var at := (e[0] as Vector2) + f3 * (e[2] as Vector2).y
		var in3 := f3 * ((e[2] as Vector2).y * 2.0 + float(ru["garden_m"]))
		var gone := PackedVector2Array([at - x3, at + x3, at + x3 - in3, at - x3 - in3])
		plots.append({"building": "", "type": "", "use": "empty", "poly": gone})
		all.append_array(gone)
	var edge := Geometry2D.convex_hull(all)
	var ways := PackedVector2Array()
	var way_streets := PackedInt32Array()                      # the same ways, as places in rec["streets"]
	for si in b.streets.size():
		var st: Dictionary = b.streets[si]
		var pts: PackedVector2Array = st["points"]
		if not (bool(st.get("real", false)) or bool(st.get("whole", false))):      # a road, or the quarter's own way from one
			continue
		for i in range(1, pts.size()):
			for k in range(1, edge.size()):
				var hit: Variant = Geometry2D.segment_intersects_segment(pts[i - 1], pts[i], edge[k - 1], edge[k])
				if hit != null:
					ways.append(hit)
					if not way_streets.has(si):
						way_streets.append(si)
		if bool(st.get("whole", false)) and not way_streets.has(si):      # laid within the hull, it still leads in over the fence
			way_streets.append(si)
	if ways.is_empty():                                        # its street was cut short of the edge: the road itself
		for rd: Dictionary in b.g.cx.design.plan.get("roads", []):
			var rp: PackedVector2Array = rd["points"]
			if SettlementPlanner.poly_dist(b.g.c, rp) > 60.0:
				continue
			for i7 in range(1, rp.size()):
				for k7 in range(1, edge.size()):
					var hit7: Variant = Geometry2D.segment_intersects_segment(rp[i7 - 1], rp[i7], edge[k7 - 1], edge[k7])
					if hit7 != null:
						ways.append(hit7)
	edge.remove_at(edge.size() - 1)                            # (a hull ends where it began; the record does not say a point twice)
	var common := {}
	for want: String in q["common"]:                           # the thing itself, else the next of its row, else its well
		for pc: Dictionary in pieces:
			if common.is_empty() and (String(pc["type"]) == want or MarketPlace.WELLS.has(want) and MarketPlace.WELLS.has(String(pc["type"]))):      # (each people has a well of its own)
				common = {"type": pc["type"], "pos": pc["pos"], "rot": int(pc["rot"]), "dir": pc["dir"], "first": want == String((q["common"] as Array)[0])}
	for pc2: Dictionary in pieces:
		if common.is_empty() and MarketPlace.WELLS.has(String(pc2["type"])):
			common = {"type": pc2["type"], "pos": pc2["pos"], "rot": int(pc2["rot"]), "dir": pc2["dir"], "first": false}
	var out := {"id": "q0", "kind": q["kind"], "niche": String(pf.get("niche", pf["trade"])), "people": String(pf["culture"]), "wealth": int(pf["wealth"]),
		"common": common, "form": place["form"], "lies": String(place["lies"]), "open": place["open"], "poly": place["poly"], "ways": ways, "way_streets": way_streets, "edge": edge, "plots": plots,
		"space": {"acres": place["acres"], "edge_at": place.get("edge_at", []), "edge_half": SettlementCity._square_half(String((q["common"] as Array)[0]), 0), "watering": place.get("watering", PackedVector2Array()), "jetty": place.get("jetty", {})}}
	if bool(q.get("core", false)):
		out["core"] = true
		out["lanes"] = lanes(b, place, pieces)
		out["asks"] = {"houses": q["houses"], "must": q["must"], "common": q["common"]}
	way_streets.append_array(QuarterEdge.led_through(out, b.buildings, b.streets))
	out["way_streets"] = way_streets
	return out


## The middle of such a place in the words of rules.centres, by the thing that stands there, whatever its trade would have had: its people, its
## beasts and what one says of it go by that.
static func centre_of(rec: Dictionary, r: Dictionary) -> String:
	var by: Dictionary = r["quarters"]["centre_of"]
	var core: Dictionary = (rec["quarters"] as Array)[0]
	for q: Dictionary in rec["quarters"]:
		if bool(q.get("core", false)):
			core = q
	return String(by.get(String((core.get("common", {}) as Dictionary).get("type", "")), by[""]))


## What a check can measure of it (SettlementAudit).
static func faults(rec: Dictionary, design: RegionDesign = null) -> Array:
	var out: Array = []
	var r := SettlementPlanner.quartered_rules()
	for q: Dictionary in rec["quarters"]:
		var tag := "quarter %s %s:" % [q["id"], q["kind"]]
		var of := kind_of(r, String(q["kind"]), String(q["people"])).merged(q["asks"] if q.has("asks") else {}, true)      # (a village's core asks for more: village_kind)
		if (q["common"] as Dictionary).is_empty():
			out.append("%s nothing common in its middle" % tag)
		elif not bool(q["common"]["first"]):
			out.append("%s its middle is a %s, not its %s" % [tag, q["common"]["type"], (of["common"] as Array)[0]])
		if (q["ways"] as PackedVector2Array).is_empty():
			out.append("%s no way in" % tag)
		var plots: Array = (q["plots"] as Array).filter(func(p0: Dictionary) -> bool: return String(p0["use"]) != "empty")
		if plots.size() < int(of["houses"][0]) or plots.size() > int(of["houses"][1]):
			out.append("%s %d houses round it, %s is right" % [tag, plots.size(), of["houses"]])
		for row: Array in of["must"]:
			if row.has("inn") and (rec["buildings"] as Array).any(func(bi: Dictionary) -> bool: return String(bi["role"]) == "inn"):  # theme-lint: ok (a role id of the record)
				continue                              # whatever its house is called: a tavern keeps guests too
			if not plots.any(func(p: Dictionary) -> bool: return row.has(String(p["type"]))):
				out.append("%s no %s" % [tag, " or ".join(PackedStringArray(row))])
		for p2: Dictionary in plots:
			if (of["never"] as Array).has(String(p2["type"])):
				out.append("%s a %s does not belong there" % [tag, p2["type"]])
	var all: Array = rec["buildings"]
	if design != null and not (rec["quarters"] as Array).any(func(q9: Dictionary) -> bool: return String(q9["lies"]) == "bank"):
		var at_risk: Array = []                                    # [what, where, how much bank it needs]
		for b8: Dictionary in all:
			var h8 := SettlementPlanner.own_half(b8)
			for c8: Vector2 in [Vector2(h8.x, h8.y), Vector2(-h8.x, h8.y), Vector2(h8.x, -h8.y), Vector2(-h8.x, -h8.y)]:
				at_risk.append(["the %s %s" % [b8["type"], b8["id"]], (b8["pos"] as Vector2) + SettlementPlanner.in_world(b8, c8), 1.0])
		for ac: Dictionary in (rec.get("space", {}) as Dictionary).get("acres", []):
			for sr: Array in ac["strips"]:
				var k8 := 0.0
				while k8 <= float(sr[1]):
					at_risk.append(["a field", (sr[0] as Vector2) + (ac["dir"] as Vector2) * k8, STRIP_M * 0.5 + 1.0])
					k8 += 2.0
		for q8: Dictionary in rec["quarters"]:
			for p8: Vector2 in q8["poly"]:
				at_risk.append(["the common ground", p8, 2.0])
		var said := {}
		for w8: Array in at_risk:
			if not said.has(w8[0]) and is_wet(design, w8[1], float(w8[2])):
				said[w8[0]] = true
				out.append("quarter: %s lies in the water at %s" % [w8[0], w8[1]])
	for qj: Dictionary in rec["quarters"]:
		if design != null:
			for bw: Dictionary in all:
				if ["work", "inn", "landmark"].has(String(bw["role"])) and _over_water(design, SettlementCity.poly_mid(qj["poly"]), bw["door"]):  # theme-lint: ok (role ids of the record)
					out.append("quarter: the %s %s stands beyond the river" % [bw["type"], bw["id"]])
		if String(qj["kind"]) == "mill_yard" and design != null and not turns(VillageShape.lie(design, rec["pos"])):
			out.append("quarter: nothing turns the mill, neither water nor wind")
		if String(qj["kind"]) == "farmyard" and ((rec.get("space", {}) as Dictionary).get("acres", []) as Array).is_empty():
			out.append("quarter: a farm without a field")
		if String(qj["lies"]) != "bank" or design == null:
			continue
		var jt: Dictionary = (rec.get("space", {}) as Dictionary).get("jetty", {})
		if jt.is_empty():
			out.append("quarter: the landing has no jetty")
			continue
		var tip: Vector2 = (jt["pos"] as Vector2) + (jt["dir"] as Vector2) * float(jt["half_len"])
		var root: Vector2 = (jt["pos"] as Vector2) - (jt["dir"] as Vector2) * float(jt["half_len"])
		var deep := design.water_at(tip.x, tip.y) - design.sample_height(tip.x, tip.y)
		if VillageShape.water_m(design, tip) > -1.0 or deep < BOAT_M - 0.1:
			out.append("quarter: the landing does not reach its water: its head stands %.1f m from it, in %.2f m" % [VillageShape.water_m(design, tip), maxf(deep, 0.0)])
		if absf(design.sample_height(root.x, root.y) - float(jt["deck_y"])) > 0.5:
			out.append("quarter: the jetty's foot stands %.2f m off its bank" % (design.sample_height(root.x, root.y) - float(jt["deck_y"])))
	if design != null:                                         # a cart comes to every field and every yard
		for ac3: Dictionary in (rec.get("space", {}) as Dictionary).get("acres", []):
			var foot := INF
			for sr3: Array in ac3["strips"]:
				foot = minf(foot, _to_way(rec, design, sr3[0]))
			if foot > REACH_M:
				out.append("quarter: no way comes to the field at %s, the nearest passes %.1f m off" % [ac3["pos"], foot])
		for qw: Dictionary in rec["quarters"]:
			var rim := INF
			for pw: Vector2 in qw["poly"]:
				rim = minf(rim, _to_way(rec, design, pw))
			if rim > REACH_M:
				out.append("quarter: no way comes to its yard, the nearest passes %.1f m off" % rim)
	if design != null:                                         # its ground follows the land: no yard on a shelf, no field on a wall
		var off := [0.0, Vector2.ZERO, ""]
		var asked: Array = []
		for qg: Dictionary in rec["quarters"]:
			for pg: Vector2 in qg["poly"]:
				asked.append([pg, "the common ground"])
		for ac2: Dictionary in (rec.get("space", {}) as Dictionary).get("acres", []):
			for sr2: Array in ac2["strips"]:
				var kg := 1.5
				while kg < float(sr2[1]):
					asked.append([(sr2[0] as Vector2) + (ac2["dir"] as Vector2) * kg, "a field"])
					kg += 3.0
		for ask: Array in asked:
			var pt: Vector2 = ask[0]
			var step := absf(design.sample_height(pt.x, pt.y) - design.design_height(pt.x, pt.y))
			if step > float(off[0]):
				off = [step, pt, ask[1]]
		if float(off[0]) > OFF_LAND_M:
			var by: Array = []                       # what lifts or cuts it there: each pad's middle, half width and height
			var hit := design._pads_at((off[1] as Vector2).x, (off[1] as Vector2).y)
			for kh in range(0, hit.size(), 3):
				var ph := int(hit[kh])
				by.append("(%.1f, %.1f) %.1f/%.1f wide at %.2f" % [design.site_pads[ph], design.site_pads[ph + 1], design.site_pads[ph + 2], design.site_pads[ph + 5], design.site_pads[ph + 3]])
			out.append("quarter: %s lies %.2f m off its land at %s (its land %.2f; pads %s)" % [off[2], off[0], off[1], design.design_height((off[1] as Vector2).x, (off[1] as Vector2).y), ", ".join(PackedStringArray(by))])
	for i in all.size():
		for k in range(i + 1, all.size()):
			if SettlementCity.overlap(all[i], all[k]):
				out.append("quarter: %s %s and %s %s stand in one another" % [all[i]["type"], all[i]["id"], all[k]["type"], all[k]["id"]])
	for b: Dictionary in rec["buildings"]:
		if not b.has("quarter"):
			out.append("quarter: %s %s at %s belongs to none" % [b["type"], b["id"], b["pos"]])
	return out
