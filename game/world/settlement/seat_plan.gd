class_name SeatPlan
extends RefCounted
## The seat of a realm, one a people (cloud CT, docs/cloud/ct/SEATS.md; data/themes/<theme>/lands/seats.json): its own line of wall, its
## own hall, and who rules, advises, guards, prays and keeps stores in which house. It is laid as a compound of SettlementCity in a
## capital, in place of the common castle ward and palace court, where a country's rules have "seats" (over()); old journeys have none.
##
## The record of such a place has in rec["compounds"] a row {id: "seat", rect, rot, seat: <people>, serves: {rule: building id, ..},
## arms: [[Vector2, quarter turns], ..], gates: [[Vector2, dir], ..], walls: its own pieces, as in rec["walls"]}. Tests: test_seats; the data: tools/town_life/seats_lint.py.

const TABLE := "lands/seats.json"
const ID := "seat"
const TIER := "capital"

## Tools and tests only: every country has them, whatever its number.
static var tool_on := false


static func table() -> Dictionary:
	var v: Variant = ThemeData.load_json(TABLE)
	return v if v is Dictionary else {}


## What a country with seats has over the settlement rules.
static func over() -> Dictionary:
	var t := table()
	return {} if t.is_empty() else {"seats": {"relief_m": t["relief_m"], "peoples": t["seats"]}}


static func on(r: Dictionary) -> bool:
	return not (r.get("seats", {}) as Dictionary).is_empty()


## Rules with the seats laid over them (a copy; `r` stays as it is).
static func laid_over(r: Dictionary) -> Dictionary:
	return r if on(r) else r.merged(over(), true)


static func of(r: Dictionary, culture: String) -> Dictionary:
	return ((r.get("seats", {}) as Dictionary).get("peoples", {}) as Dictionary).get(culture, {})


## Whether this place is a realm's seat and laid as one.
static func here(r: Dictionary, tier: String, culture: String) -> bool:
	return tier == TIER and not of(r, culture).is_empty()


## Every body the seats may raise (they need a footprint).
static func types(r: Dictionary) -> Array:
	var out: Array = []
	for seat: Dictionary in ((r.get("seats", {}) as Dictionary).get("peoples", {}) as Dictionary).values():
		for it: Array in seat["items"]:
			out.append(String(it[0]))
		out.append_array((seat["forms"] as Dictionary).values())
	return out


## The seat as a compound {id, rule, items, uses}: what the plan has already of its houses is taken out of `work`, the rest is raised too.
static func compound(r: Dictionary, culture: String, work: Array) -> Dictionary:
	var rule: Dictionary = of(r, culture).duplicate()
	rule["district"] = ["palace", "garrison", "noble", "fort"]
	rule["reliefs"] = r["seats"]["relief_m"]
	rule["relief_m"] = float((rule["reliefs"] as Array)[-1])
	var uses: Array = []
	var items: Array = []
	for it: Array in rule["items"]:
		var got := {}
		for w: Dictionary in work:
			if String(w["type"]) == String(it[0]) and not uses.has(w):
				got = w
				uses.append(w)
				break
		items.append([got if not got.is_empty() else {"type": String(it[0]), "role": "work"}, it])
	for u: Dictionary in uses:
		work.erase(u)
	# One ruler, one hall: what the plan names of the common ward besides would stand in the town as a second castle.
	for w2: Dictionary in work.filter(func(x: Dictionary) -> bool: return String(x["type"]) in ["palace", "concentric_castle", "citadel", "stone_keep"]):      # theme-lint: ok (ids of building types)
		work.erase(w2)
	return {"id": ID, "rule": rule, "items": items, "uses": uses, "n": 0}


## What a piece of ground is to this people's seat, in metres to be counted against it: the land it looks for costs nothing.
static func lies(rule: Dictionary, design: RegionDesign, p: Vector2, middle_y: float) -> float:
	var best := INF
	for want: String in rule.get("land", []):
		var cost := 30.0
		match want:
			"high":
				cost = clampf(30.0 - (design.sample_height(p.x, p.y) - middle_y) * 6.0, 0.0, 60.0)
			"low":
				cost = clampf(30.0 + (design.sample_height(p.x, p.y) - middle_y) * 6.0, 0.0, 60.0)
			"flat":
				cost = 12.0
		best = minf(best, cost)
	return best if best < INF else 0.0


## The walls of a ring as spans in the seat's own metres: [middle, outward, length, is a gate]. A gate stands in the middle of its edge.
static func spans(ring: Dictionary, gate_m: float) -> Array:
	var out: Array = []
	var pts: Array = ring.get("ring", [])
	for i in pts.size():
		if (ring.get("open", []) as Array).any(func(o: Variant) -> bool: return int(o) == i):
			continue
		var a := Vector2(float(pts[i][0]), float(pts[i][1]))
		var nx: Array = pts[(i + 1) % pts.size()]
		var b := Vector2(float(nx[0]), float(nx[1]))
		var along := (b - a).normalized()
		var outward := Vector2(-along.y, along.x)
		var l := a.distance_to(b)
		if not (ring.get("gates", []) as Array).any(func(g: Variant) -> bool: return int(g) == i):
			out.append([(a + b) * 0.5, outward, l, false])
			continue
		var side := (l - gate_m) * 0.5
		out.append([(a + b) * 0.5, outward, gate_m, true])
		if side > 0.5:
			out.append([a + along * side * 0.5, outward, side, false])
			out.append([b - along * side * 0.5, outward, side, false])
	return out
