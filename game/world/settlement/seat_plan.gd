class_name SeatPlan
extends RefCounted
## The seat of a realm, one a people (cloud CT, docs/cloud/ct/SEATS.md; data/themes/<theme>/lands/seats.json): its own line of wall, its
## own hall, and who rules, advises, guards, prays and keeps stores in which house. It is laid as a compound of SettlementCity in a
## capital, in place of the common castle ward and palace court, where a country's rules have "seats" (over()); old journeys have none.
## Where a small realm's ruler lives in a village or a town (the Chronicle's fact "seat", SettlementPlanner.facts_from), its people's small
## seat stands there: hall, guard and store in one ring.
##
## The record of such a place has in rec["compounds"] a row {id: "seat", rect, rot, seat: <people>, serves: {rule: building id, ..},
## arms: [[Vector2, quarter turns], ..], gates: [[Vector2, dir], ..], walls: its own pieces, as in rec["walls"]}. Tests: test_seats; the data: tools/town_life/seats_lint.py.

const TABLE := "lands/seats.json"
const ID := "seat"
const GREAT := ["capital", "metropolis", "city"]
const SMALL := ["town", "village"]

## Tools and tests only: every country has them, whatever its number.
static var tool_on := false


static func table() -> Dictionary:
	var v: Variant = ThemeData.load_json(TABLE)
	return v if v is Dictionary else {}


## What a country with seats has over the settlement rules.
static func over() -> Dictionary:
	var t := table()
	return {} if t.is_empty() else {"seats": {"relief_m": t["relief_m"], "gather": t["gather"], "peoples": t["seats"], "small": t["small"]}}


static func on(r: Dictionary) -> bool:
	return not (r.get("seats", {}) as Dictionary).is_empty()


## Rules with the seats laid over them (a copy; `r` stays as it is).
static func laid_over(r: Dictionary) -> Dictionary:
	return r if on(r) else r.merged(over(), true)


## This people's seat, great or small (what the small one does not say is as in the great one); {} where the country has none.
static func of(r: Dictionary, culture: String, small := false) -> Dictionary:
	var out: Dictionary = ((r.get("seats", {}) as Dictionary).get("peoples", {}) as Dictionary).get(culture, {})
	if not small or out.is_empty():
		return out
	out = out.duplicate()
	for k: String in ["inner", "tower", "props"]:
		out.erase(k)
	return out.merged(r["seats"]["small"][culture], true)


## Which seat this place is laid with: "great", "small", or "" where it is none. A place the Chronicle plans as a capital is one, and any
## other from a village up where it says that a realm's ruler sits there (`told`).
static func here(r: Dictionary, tier: String, culture: String, told: bool) -> String:
	if of(r, culture).is_empty() or not (told or tier == "capital"):
		return ""
	return "great" if tier in GREAT else "small" if tier in SMALL else ""


## Every body the seats may raise (they need a footprint).
static func types(r: Dictionary) -> Array:
	var out: Array = []
	var s: Dictionary = r.get("seats", {})
	for seat: Dictionary in (s.get("peoples", {}) as Dictionary).values() + (s.get("small", {}) as Dictionary).values():
		for it: Array in seat["items"]:
			out.append(String(it[0]))
		out.append_array((seat["forms"] as Dictionary).values())
	return out


## In a village a house stands on a lot with room round it; those of the seat stand on their own bodies there too, within one ring.
static func on_bodies(r: Dictionary, culture: String) -> Dictionary:
	var seat := of(r, culture, true)
	var feet: Dictionary = (r["footprints"] as Dictionary).duplicate()
	for t: String in (seat["items"] as Array).map(func(it: Array) -> String: return String((seat["forms"] as Dictionary).get(it[0], it[0]))):
		if (r["bodies"] as Dictionary).has(t):
			feet[t] = r["bodies"][t]
	return r.merged({"footprints": feet}, true)


## The seat as a compound {id, rule, items, uses}: what the plan has already of its houses is taken out of `work`, the rest is raised too.
static func compound(r: Dictionary, culture: String, work: Array, small := false, tight := false) -> Dictionary:
	var rule: Dictionary = of(r, culture, small).duplicate()
	rule["district"] = r["seats"]["gather"]["at"]
	rule["reliefs"] = r["seats"]["relief_m"]
	rule["relief_m"] = float((rule["reliefs"] as Array)[-1])
	if tight:
		drawn_in(r, rule)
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
	for w2: Dictionary in work.filter(func(x: Dictionary) -> bool: return (r["seats"]["gather"]["one_hall"] as Array).has(String(x["type"]))):
		work.erase(w2)
	return {"id": ID, "rule": rule, "items": items, "uses": uses, "n": 0}


## The seat's wall drawn in to what stands within it, so that its houses lean on their wall and the ward between them is a yard and no meadow
## (a town of quarters): each corner comes towards the middle as far as the houses, the props and the inner wall let it, the gate's two together.
static func drawn_in(r: Dictionary, rule: Dictionary) -> void:
	if not rule.has("ring"):
		return
	var pts := PackedVector2Array()
	for q: Array in rule["ring"]:
		pts.append(Vector2(float(q[0]), float(q[1])))
	var hold := PackedVector2Array()            # what must stay within, and how far off the wall
	for it: Array in rule["items"]:
		var type := String(it[0])
		var fp: Array = (r["footprints"] as Dictionary).get(String((rule.get("forms", {}) as Dictionary).get(type, type)), [3.6, 4.2])
		var h: Vector2 = SettlementPlanner._world_half(Vector2(float(fp[0]), float(fp[1])), int(it[3])) + Vector2(1.6, 1.6)
		for c: Vector2 in [h, -h, Vector2(h.x, -h.y), Vector2(-h.x, h.y)]:
			hold.append(Vector2(float(it[1]), float(it[2])) + c)
	for pr: Array in rule.get("props", []):
		for c2: Vector2 in [Vector2(2, 2), Vector2(-2, 2), Vector2(2, -2), Vector2(-2, -2)]:
			hold.append(Vector2(float(pr[1]), float(pr[2])) + c2)
	for q2: Array in (rule.get("inner", {}) as Dictionary).get("ring", []):
		var v := Vector2(float(q2[0]), float(q2[1]))
		hold.append(v + v.normalized() * 5.0)
	hold = Geometry2D.convex_hull(hold)
	var gate := {}
	for g: Variant in rule.get("gates", []):
		gate[int(g)] = true
		gate[(int(g) + 1) % pts.size()] = true
	var done := {}
	for _step in 24:
		for i in pts.size():
			var set_of: Array = [i]
			if gate.has(i):                     # the gate's side only moves straight in
				set_of = [i, (i + 1) % pts.size()] if (rule["gates"] as Array).any(func(g2: Variant) -> bool: return int(g2) == i) else []
			if set_of.is_empty() or done.has(i):
				continue
			var trial := pts.duplicate()
			for k: int in set_of:
				trial[k] = pts[k] - (Vector2(0.0, signf(pts[k].y)) * 0.5 if gate.has(k) and absf(pts[set_of[0]].y - pts[set_of[-1]].y) < 0.1 and set_of.size() > 1 else (Vector2(signf(pts[k].x), 0.0) * 0.5 if gate.has(k) else pts[k].normalized() * 0.5))
			var ok := Geometry2D.convex_hull(trial).size() == trial.size() + 1      # still a ring without a dent
			for h2 in hold:
				ok = ok and Geometry2D.is_point_in_polygon(h2, trial)
			if ok:
				pts = trial
			else:
				done[i] = true
	rule["ring"] = Array(pts).map(func(p: Vector2) -> Array: return [p.x, p.y])
	var most := Vector2.ZERO
	for p2 in pts:
		most = most.max(p2.abs())
	rule["half"] = [minf(ceilf(most.x + 1.0), float(rule["half"][0])), minf(ceilf(most.y + 1.0), float(rule["half"][1]))]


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


## Who lives near whom, once the seat has its ground (TOWNS_PLAN.md section 3): the noble houses between it and the old middle, the garrison
## at its side towards the main gate, the poor on the far side of the town, where there is land.
static func gather(r: Dictionary, districts: Array, design: RegionDesign, seat: Vector2, half: float, c: Vector2, reach: float, first: Vector2) -> void:
	var away := (c - seat).normalized() if seat.distance_to(c) > 1.0 else first
	var beside := Vector2(-away.y, away.x)
	if beside.dot(first) < 0.0:
		beside = -beside
	var who: Dictionary = r["seats"]["gather"]
	for d: Dictionary in districts:
		var to: Vector2 = d["anchor"]
		var id := String(d["id"])
		if id == String(who["foot"]):
			to = seat + away * (half + 14.0) if seat.distance_to(c) > half + 55.0 else seat - beside * (half + 14.0)      # where the market comes near, on its free side
		elif id == String(who["gate"]):
			to = seat + beside * (half + 12.0)
		elif id == String(who["far"]) and to.distance_to(seat) < reach:
			to = c + away * reach * 0.85
		if design.water_at(to.x, to.y) <= RegionDesign.NO_WATER:
			d["anchor"] = SettlementPlanner._snap(to)


## Where the ring's towers stand: at its corners, but not beside a gate, which has towers of its own (a people's gate is up to 10.5 m wide).
const GATE_CLEAR_M := 9.0


static func corners(ring: Dictionary) -> Array:
	var pts: Array = (ring.get("ring", []) as Array).map(func(q: Array) -> Vector2: return Vector2(float(q[0]), float(q[1])))
	var gates: Array = (ring.get("gates", []) as Array).map(func(g: Variant) -> Vector2: return ((pts[int(g)] as Vector2) + (pts[(int(g) + 1) % pts.size()] as Vector2)) * 0.5)
	return pts.filter(func(p: Vector2) -> bool: return not gates.any(func(g: Vector2) -> bool: return g.distance_to(p) < GATE_CLEAR_M))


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
