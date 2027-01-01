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

const SitePlan := preload("res://world/grammar/valley_site_plan.gd")
const TABLE := "lands/seats.json"
const ID := "seat"
const WARD := "castle"                 # theme-lint: ok (an id of the rules' compounds)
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
static func compound(r: Dictionary, culture: String, work: Array, small := false, tight := false, tower := "") -> Dictionary:
	var rule: Dictionary = of(r, culture, small).duplicate()
	if tower != "":
		var spot := tower_spot(r, rule)
		if spot.is_finite():
			rule["props"] = (rule.get("props", []) as Array) + [[tower, spot.x, spot.y, 0]]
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
	if (rule.get("ring", []) as Array).is_empty():      # a khan's tents have no wall to draw in: their ground stays as wide as it is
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
		var ph := TOWER_HALF + 1.6 if String(pr[0]).begins_with("great_") else 2.0
		for c2: Vector2 in [Vector2(ph, ph), Vector2(-ph, ph), Vector2(ph, -ph), Vector2(-ph, -ph)]:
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


## The walls of a ring as spans in the seat's own metres: [middle, outward, length, is a gate]. A gate stands in the middle of its edge.
## The mound a great lord's ward stands on (number 5 on), by its town's rank: a village's hall stands on the village's ground, a capital's is
## seen from the next valley. Its side falls MOUND_SIDE metres for every one it is high, before a gate MOUND_WAY.
const MOUND := {"town": 2.0, "city": 3.0, "metropolis": 4.0, "capital": 4.5}
## The tower that stands in such a ward, by people; a capital's is half as high again and more (its `_high`). Who builds none has his hall alone.
const TOWERS := {"clanfolk": "great_round", "hearthfolk": "great_square", "forgefolk": "great_dark", "imperial": "great_pale",
	"fjordfolk": "great_stave", "canopy_kin": "great_stave", "wellfolk": "great_slim"}      # theme-lint: ok (ids of peoples and forms)
const TOWER_HALF := 3.5
const MOUND_SIDE := 1.6
const MOUND_WAY := 3.6
const MOUND_RISE := 1.1                # ... and is no higher over its way's foot than so many times itself
const WAY_MORE := 10.0                  # so much longer than its mound's height asks may a way up be
const WAY_FLAT := 3.25                # before a gate the top lies level a little farther: as far as the gate's own floor is laid
const MOUND_FLAT := 2.5                # so far outside the line of its wall the top still lies level


## How high the mound is of a seat with this rule: none where it has no wall, or a house of its own outside it.
static func mound_m(rule: Dictionary, tier: String) -> float:
	var ring := PackedVector2Array()
	for q: Array in rule.get("ring", []):
		ring.append(Vector2(float(q[0]), float(q[1])))
	if ring.size() < 3 or (rule["items"] as Array).any(func(it: Array) -> bool: return not Geometry2D.is_point_in_polygon(Vector2(float(it[1]), float(it[2])), ring)):
		return 0.0
	return float(MOUND.get(tier, 0.0))


## The common castle ward of a city no realm is ruled from, told as a seat is: with the line of its wall, and its lord's tower.
static func ward(r: Dictionary, cp: Dictionary, tower: String) -> Dictionary:
	var rule: Dictionary = (cp["rule"] as Dictionary).duplicate()
	var x := float(rule["half"][0]) - 2.0
	var y := float(rule["half"][1]) - 2.0
	rule["ring"] = [[-x, y], [x, y], [x, -y], [-x, -y]]
	rule["gates"] = [0]
	if tower != "":
		var told := rule.merged({"items": (cp["items"] as Array).map(func(it: Array) -> Array: return [String(it[0]["type"]), it[1][1], it[1][2], it[1][3]])}, true)
		var spot := tower_spot(r, told)
		if spot.is_finite():
			rule["props"] = (rule.get("props", []) as Array) + [[tower, spot.x, spot.y, 0]]
	return rule


## Which tower the lord of this town has: a city's and a capital's castle have one.
static func tower_of(culture: String, tier: String) -> String:
	if not TOWERS.has(culture) or float(MOUND.get(tier, 0.0)) < float(MOUND["city"]):
		return ""
	return String(TOWERS[culture]) + ("_high" if float(MOUND[tier]) >= float(MOUND["metropolis"]) else "")


## Where in the ward it stands: clear of every house, thing, rack of arms and the ward's own street, as near the great hall as that allows.
static func tower_spot(r: Dictionary, rule: Dictionary) -> Vector2:
	var ring := PackedVector2Array()
	for q: Array in rule.get("ring", []):
		ring.append(Vector2(float(q[0]), float(q[1])))
	if ring.size() < 3:
		return Vector2.INF
	var solid: Array[Rect2] = []
	for it: Array in rule["items"]:
		var type := String(it[0])
		var fp: Array = (r["footprints"] as Dictionary).get(String((rule.get("forms", {}) as Dictionary).get(type, type)), [3.6, 4.2])
		var h: Vector2 = SettlementPlanner._world_half(Vector2(float(fp[0]), float(fp[1])), int(it[3]))
		solid.append(Rect2(Vector2(float(it[1]), float(it[2])) - h, h * 2.0).grow(0.8))
		var face := SitePlan.turn(int(it[3]), Vector2(0, 1))                    # and the step before its door
		solid.append(Rect2(Vector2(float(it[1]), float(it[2])) + face * (absf(face.x) * h.x + absf(face.y) * h.y + 1.5) - Vector2(1.5, 1.5), Vector2(3, 3)))
	for pr: Array in rule.get("props", []):
		solid.append(Rect2(Vector2(float(pr[1]), float(pr[2])) - Vector2(1.6, 1.6), Vector2(3.2, 3.2)))
	for a: Array in rule.get("arms", []):
		solid.append(Rect2(Vector2(float(a[0]), float(a[1])) - Vector2(1, 1), Vector2(2, 2)))
	var hw := float(rule.get("way_half_m", 2.0)) + 0.6
	var way_end := float(rule.get("way", -4.0))
	solid.append(Rect2(-hw, way_end, hw * 2.0, 99.0))
	var walls: Array = []
	for line: Dictionary in [rule, rule.get("inner", {})]:
		var pts: Array = line.get("ring", [])
		for i in pts.size():
			walls.append([Vector2(float(pts[i][0]), float(pts[i][1])), Vector2(float(pts[(i + 1) % pts.size()][0]), float(pts[(i + 1) % pts.size()][1]))])
	var hall := Vector2(float(rule["items"][0][1]), float(rule["items"][0][2]))
	var best := Vector2.INF
	for i in range(-60, 61):
		for j in range(-60, 61):
			var p := Vector2(i, j) * 0.5
			if not Geometry2D.is_point_in_polygon(p, ring) or best.is_finite() and p.distance_to(hall) >= best.distance_to(hall) - 0.01:
				continue
			var own := Rect2(p - Vector2(TOWER_HALF, TOWER_HALF), Vector2(TOWER_HALF, TOWER_HALF) * 2.0)
			if solid.any(func(s: Rect2) -> bool: return s.intersects(own)):
				continue
			if walls.all(func(w: Array) -> bool: return SettlementPlanner.seg_dist(p, w[0], w[1]) > TOWER_HALF + 1.8):
				best = p
	return best


## The seat's rule with ground enough round it for its mound: what _place_compound looks for.
static func with_room(rule: Dictionary, m: float) -> Dictionary:
	var h: Array = rule["half"]
	var aside: float = MOUND_WAY if (rule.get("gates", []) as Array).size() > 1 else MOUND_SIDE
	return rule.merged({"half": [float(h[0]) + aside * m, float(h[1]) + MOUND_WAY * m], "made": true}, true)


## A mound as the ground knows it (SettlementPlanner._Ctx.mounds): the line its top reaches to, its level, how wide its side is, and its ways up.
static func mound(rule: Dictionary, p: Vector2, rot: int, y: float, m: float) -> Dictionary:
	var ring := PackedVector2Array()
	for q: Array in rule["ring"]:
		ring.append(p + SitePlan.turn(rot, Vector2(float(q[0]), float(q[1]))))
	var ways: Array = []
	for sp: Array in spans(rule, 7.4):
		if bool(sp[3]):
			ways.append([p + SitePlan.turn(rot, sp[0]), SitePlan.turn(rot, sp[1])])
	return {"ring": ring, "y": y, "side": m * MOUND_SIDE, "way": m * MOUND_WAY, "ways": ways}


## How long this way up it is: on a slope the one to the low side is longer.
static func way_m(mo: Dictionary, w: Array) -> float:
	return float(w[2]) if w.size() > 2 else float(mo["way"])


## The ground at `p`, where without the mound it lay at `h`.
static func mound_y(mo: Dictionary, p: Vector2, h: float) -> float:
	var t := 0.0
	var ring: PackedVector2Array = mo["ring"]
	if not Geometry2D.is_point_in_polygon(p, ring):
		var off := INF
		for i in ring.size():
			off = minf(off, SettlementPlanner.seg_dist(p, ring[i], ring[(i + 1) % ring.size()]))
		t = clampf((off - MOUND_FLAT) / float(mo["side"]), 0.0, 1.0)
		for w: Array in mo["ways"]:
			var d := p - (w[0] as Vector2)
			var on := d.dot(w[1])
			var by := absf(d.dot((w[1] as Vector2).orthogonal()))
			if on > 0.0 and by < 7.0:
				t = lerpf(minf(t, clampf((on - WAY_FLAT) / way_m(mo, w), 0.0, 1.0)), t, smoothstep(3.0, 7.0, by))
	return lerpf(float(mo["y"]), h, t)


## All the ground a mound takes: its foot, and before each gate the foot of the way up.
static func foot_of(mo: Dictionary) -> PackedVector2Array:
	var all := TownQuarters.grown(mo["ring"], MOUND_FLAT + float(mo["side"]))
	for w: Array in mo["ways"]:
		var end := (w[0] as Vector2) + (w[1] as Vector2) * (WAY_FLAT + way_m(mo, w))
		for s: float in [-3.5, 3.5]:
			all.append(end + (w[1] as Vector2).orthogonal() * s)
	all = Geometry2D.convex_hull(all)
	all.remove_at(all.size() - 1)
	return all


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
