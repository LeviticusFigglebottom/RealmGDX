class_name Quarter
extends RefCounted
## A quarter: four to nine houses round ONE common thing, with a purpose, a way in, an edge and a plot for each house
## (docs/cloud/TOWNS_PLAN.md). A hamlet is one of them, a village two or three, a town and a city are made of many. Only in a country
## that has them (RegionSwitch.QUARTERED). The common ground itself is a MarketPlace: this class says how large it is and what form
## it takes, puts every building where its door looks on it, and keeps the record.
## What a quarter is made of: data/themes/<theme>/lands/quarters.json (cloud CT's table: kinds, sizes, niches, peoples).
## How it lies on its ground: lands/quarter_ground.json.

const TABLE := "lands/quarters.json"
const GROUND := "lands/quarter_ground.json"
enum { K_KIND = 101, K_GAP = 102, K_BACK = 103, K_MAY = 104 }
## Tools only (square_plans quarters=1): a near country's places by these rules, without its number.
static var tool_on := false


static func table() -> Dictionary:
	var v: Variant = ThemeData.load_json(TABLE)
	return v if v is Dictionary else {}


## The planner's rules for it, laid over a country's others (SettlementPlanner.quartered_rules).
static func over() -> Dictionary:
	var v: Variant = ThemeData.load_json(GROUND)
	if not (v is Dictionary):
		return {}
	var t := table()
	return {"quarters": {"tiers": v["tiers"], "forms": v["forms"], "kinds": t["quarters"], "niches": t["niches"], "sizes": t["sizes"], "peoples": t["peoples"]}}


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
	for k: Dictionary in kinds:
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
	return out


## What a hamlet is: the work quarter of its niche (until the niche is known, of its trade). The first of the row unless the
## seed takes another; never one whose house by the water has no water.
static func hamlet_kind(r: Dictionary, pf: Dictionary, culture: String, water: float, s: int, ent: int) -> Dictionary:
	var row: Array = (r["quarters"]["niches"] as Dictionary).get(String(pf.get("niche", pf["trade"])), ["farmyard"])
	var at := 0
	if row.size() > 1 and RealmRng.draw_f01(s, ent, K_KIND, 0) < 0.4:
		at = 1
	var out := kind_of(r, String(row[at]), culture)
	if out["kind"] == "landing" and water > 60.0:
		out = kind_of(r, "farmyard", culture)
	return out


## Its houses: {works: [{type, role}], homes}. A must-house stands in a home's place, it is not added. `asked`: the homes the
## records' rules would give; `water`: metres to the nearest.
static func houses(r: Dictionary, ru: Dictionary, q: Dictionary, asked: int, pf: Dictionary, plan_works: Array, water: float, s: int, ent: int) -> Dictionary:
	var feet: Dictionary = r["footprints"]
	var of: Array = ru["asked"]
	var n: Array = q["houses"]
	var t := clampf(float(asked - int(of[0])) / float(maxi(int(of[1]) - int(of[0]), 1)), 0.0, 1.0)
	var all := int(roundf(lerpf(float(n[0]), float(n[1]), t)))
	all = clampi(maxi(all, int(ceilf((ground_m(ru, q, all) - 8.0) / float(ru["front_m"])))), int(n[0]), int(n[1]))      # a wide ground wants its sides closed
	var works: Array = []
	var has := {}
	var add := func(type: String, role: String) -> void:
		if not has.has(type) and feet.has(type):
			has[type] = true
			works.append({"type": type, "role": role})
	for w: Dictionary in plan_works:                          # its bed for the night, and what the records tell of
		if String(w["role"]) == "inn" or w.has("since"):
			if not has.has(String(w["type"])):
				has[String(w["type"])] = true
				works.append(w)
	for row: Array in q["must"]:
		if row.any(func(x: String) -> bool: return has.has(x)):
			continue
		for type: String in row:
			if feet.has(type) and not (type == "watermill" and water > 40.0):
				add.call(type, "work")
				break
	if all >= int(ru["landmark_from"]):
		add.call(String(pf.get("landmark", "")), "landmark")
	var most := all - maxi(int(roundf(float(all) * float(q["homes"]))), 1)
	var may: Array = (q["may"] as Array) + ((q["wealth"] as Dictionary).get(str(int(pf["wealth"])), []) as Array)
	var from := int(RealmRng.draw_f01(s, ent, K_MAY, 0) * maxi(may.size(), 1))
	for i in may.size():
		if works.size() >= most:
			break
		add.call(String(may[(from + i) % may.size()]), "work")
	return {"works": works, "homes": maxi(all - works.size(), 1)}


## The size of its common ground for so many houses, [wide, long]: as many fronts as it needs, and room round the thing itself.
static func size(ru: Dictionary, q: Dictionary, count: int) -> Array:
	var n: Array = q["houses"]
	var t := clampf(float(count - int(n[0])) / float(maxi(int(n[1]) - int(n[0]), 1)), 0.0, 1.0)
	var h := SettlementCity._square_half(String((q["common"] as Array)[0]), 0)
	var room := (maxf(h.x, h.y) + float(ru["free_m"]) + MarketPlace.LANE_HALF) * 2.0
	return [maxf(lerpf(float(ru["wide"][0]), float(ru["wide"][1]), t), room), maxf(lerpf(float(ru["long"][0]), float(ru["long"][1]), t), room)]


## Metres round it.
static func ground_m(ru: Dictionary, q: Dictionary, count: int) -> float:
	var s := size(ru, q, count)
	return (float(s[0]) + float(s[1])) * 2.0


## The rules its common ground is laid by (MarketPlace.space): as large as so many fronts and the common thing itself need, in a
## form its kind has a use for.
static func ground_rules(r: Dictionary, ru: Dictionary, tier: String, q: Dictionary, count: int) -> Dictionary:
	var out := r.duplicate()
	var sq: Dictionary = (r["squares"] as Dictionary).duplicate()
	var tiers: Dictionary = (sq["tiers"] as Dictionary).duplicate()
	var row: Dictionary = (tiers[tier] as Dictionary).duplicate()
	var wl := size(ru, q, count)
	row["wide"] = wl[0]
	row["long"] = wl[1]
	var by: Dictionary = r["quarters"]["forms"]
	row["forms"] = by.get(q["kind"], by["default"])
	tiers[tier] = row
	sq["tiers"] = tiers
	out["squares"] = sq
	return out


## Every point of a street from which a door looks on the common ground: [street, metres along, side, the front's edge].
static func _fronts(b: SettlementCity.Build, poly: PackedVector2Array) -> Array:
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
				if not Geometry2D.is_point_in_polygon(edge + nrm * 0.5, poly) and _sees(edge, -nrm, poly):
					out.append([si, k, side, edge])
			k += 1.0
	return out


static func _sees(door: Vector2, dir: Vector2, poly: PackedVector2Array) -> bool:
	for m: float in [1.0, 3.0, 5.0, 7.0]:
		if Geometry2D.is_point_in_polygon(door + dir * m, poly):
			return true
	return false


## Its buildings, each with its door to the common ground: what the traveller asks for by the way in, the landmark at the head, the
## work where carts and its trade want it, the homes shoulder to shoulder between them. Returns the homes raised.
static func build(b: SettlementCity.Build, place: Dictionary, works: Array, homes_n: int, trade: Dictionary, first: Vector2) -> int:
	var cx := b.g.cx
	var poly: PackedVector2Array = place["poly"]
	var fronts := _fronts(b, poly)
	var mid := SettlementCity.poly_mid(poly)
	var road := mid + first * 30.0
	var wet: Array = trade.get("work_by_water", [])
	var ranks := {"inn": 0, "landmark": 1, "work": 2}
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
				"inn":
					return e.distance_to(road)
				"landmark":
					return e.distance_to(place["head"])
			return e.distance_to(road) * 0.5 - e.distance_to(place["head"]) * 0.5 + (0.0 if bool(b.streets[int(f[0])]["real"]) else 6.0)
		var extra := {}
		if w.has("since"):
			extra = {"since": int(w["since"]), "fate": w.get("fate", [])}
		if not _put(b, fronts, poly, type, role, _model(b, w), cost, extra):
			cx.miss("quarter_%s" % type)
			w["out"] = true
	var made := 0
	for n in homes_n:
		var model := b.home_model(b.district_at(mid), n)
		var cost2 := func(f: Array) -> float:                  # beside the last neighbour: no house stands alone in a gap
			var near := 60.0
			for h: Dictionary in b.buildings:
				near = minf(near, (h["edge"] as Vector2).distance_to(f[3]))
			return near
		if not _put(b, fronts, poly, model, "home", model, cost2, {}):
			cx.miss("quarter_home")
			break
		b._yard(trade, b.last_spot, b.buildings.size() - 1)
		made += 1
	return made


static func _model(b: SettlementCity.Build, w: Dictionary) -> String:
	var type := String(w["type"])
	if w.get("model", "") != "":
		type = String(w["model"])
	return b.form_of(String(w["type"]), type)


static func _put(b: SettlementCity.Build, fronts: Array, poly: PackedVector2Array, type: String, role: String, model: String, cost: Callable, extra: Dictionary) -> bool:
	var n := b.buildings.size()
	var cand: Array = []
	for f: Array in fronts:
		cand.append([cost.call(f), f])
	cand.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0] if p[0] != q[0] else (p[1][0] < q[1][0] if p[1][0] != q[1][0] else p[1][1] < q[1][1]))
	var gap := 0.5 + 1.1 * RealmRng.draw_f01(b.g.cx.s, b.g.cx.ent, K_GAP, n)
	var back := 0.7 + 1.6 * RealmRng.draw_f01(b.g.cx.s, b.g.cx.ent, K_BACK, n)
	for tight: Array in [[gap, back], [0.4, 0.6]]:
		for c: Array in cand:
			var f2: Array = c[1]
			var sp := b.spot(int(f2[0]), float(f2[1]), float(f2[2]), model, float(tight[1]))
			var hl: Vector2 = sp["half_l"]
			if not _sees((sp["pos"] as Vector2) + (sp["dir"] as Vector2) * hl.y, sp["dir"], poly) or not b.fits(sp, float(tight[0]), true):
				continue
			b.last_spot = sp
			b.raise(sp, type, role, model, float(tight[0]), extra)
			return true
	return false


# ------------------------------------------------------------------ its record

## {id, kind (lands/quarters.json), niche, people, wealth, common: {type, pos}, form, poly (the common ground), ways: [where one comes in], way_streets,
## edge: the line round its plots, plots: [{building, type, use, poly}]}. Every building of it carries "quarter": id.
static func record(b: SettlementCity.Build, place: Dictionary, pieces: Array, q: Dictionary, pf: Dictionary, ru: Dictionary) -> Dictionary:
	var plots: Array = []
	var all := PackedVector2Array()
	for p: Vector2 in place["poly"]:
		all.append(p)
	for h: Dictionary in b.buildings:
		if not MarketPlace.looks_on(h, place["poly"]):
			continue
		var f := SettlementPlanner.in_world(h, Vector2(0, 1))
		var x := SettlementPlanner.in_world(h, Vector2(1, 0))
		var own := SettlementPlanner.own_half(h)
		var front := (h["pos"] as Vector2) + f * own.y
		var deep := own.y * 2.0 + float(ru["garden_m"])
		var w := own.x + 1.0
		var lot := PackedVector2Array([front - x * w, front + x * w, front + x * w - f * deep, front - x * w - f * deep])
		h["quarter"] = "q0"
		plots.append({"building": h["id"], "type": h["type"], "use": "garden" if String(h["role"]) == "home" else String(h["role"]), "poly": lot})
		all.append_array(lot)
	var edge := Geometry2D.convex_hull(all)
	var ways := PackedVector2Array()
	var way_streets := PackedInt32Array()                      # the same ways, as places in rec["streets"]
	for si in b.streets.size():
		var st: Dictionary = b.streets[si]
		var pts: PackedVector2Array = st["points"]
		if not bool(st.get("real", false)):
			continue
		for i in range(1, pts.size()):
			for k in range(1, edge.size()):
				var hit: Variant = Geometry2D.segment_intersects_segment(pts[i - 1], pts[i], edge[k - 1], edge[k])
				if hit != null:
					ways.append(hit)
					if not way_streets.has(si):
						way_streets.append(si)
	edge.remove_at(edge.size() - 1)                            # (a hull ends where it began; the record does not say a point twice)
	var common := {}
	for want: String in q["common"]:                           # the thing itself, else the next of its row, else its well
		for pc: Dictionary in pieces:
			if common.is_empty() and String(pc["type"]) == want:
				common = {"type": want, "pos": pc["pos"], "first": want == String((q["common"] as Array)[0])}
	for pc2: Dictionary in pieces:
		if common.is_empty() and MarketPlace.WELLS.has(String(pc2["type"])):
			common = {"type": pc2["type"], "pos": pc2["pos"], "first": false}
	return {"id": "q0", "kind": q["kind"], "niche": String(pf.get("niche", pf["trade"])), "people": String(pf["culture"]), "wealth": int(pf["wealth"]),
		"common": common, "form": place["form"], "poly": place["poly"], "ways": ways, "way_streets": way_streets, "edge": edge, "plots": plots}


## What a check can measure of it (SettlementAudit).
static func faults(rec: Dictionary) -> Array:
	var out: Array = []
	var r := SettlementPlanner.quartered_rules()
	for q: Dictionary in rec["quarters"]:
		var tag := "quarter %s %s:" % [q["id"], q["kind"]]
		var of := kind_of(r, String(q["kind"]), String(q["people"]))
		if (q["common"] as Dictionary).is_empty():
			out.append("%s nothing common in its middle" % tag)
		elif not bool(q["common"]["first"]):
			out.append("%s its middle is a %s, not its %s" % [tag, q["common"]["type"], (of["common"] as Array)[0]])
		if (q["ways"] as PackedVector2Array).is_empty():
			out.append("%s no way in" % tag)
		var plots: Array = q["plots"]
		if plots.size() < int(of["houses"][0]) or plots.size() > int(of["houses"][1]):
			out.append("%s %d houses round it, %s is right" % [tag, plots.size(), of["houses"]])
		for row: Array in of["must"]:
			if not plots.any(func(p: Dictionary) -> bool: return row.has(String(p["type"]))):
				out.append("%s no %s" % [tag, " or ".join(PackedStringArray(row))])
		for p2: Dictionary in plots:
			if (of["never"] as Array).has(String(p2["type"])):
				out.append("%s a %s does not belong there" % [tag, p2["type"]])
	for b: Dictionary in rec["buildings"]:
		if not b.has("quarter"):
			out.append("quarter: %s %s at %s belongs to none" % [b["type"], b["id"], b["pos"]])
	return out
