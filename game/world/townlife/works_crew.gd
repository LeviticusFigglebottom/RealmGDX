class_name WorksCrew
extends RefCounted
## Cloud PR (SIM_CONTRACT 20.26): who stands at the crown's works in a country town, and where. For the days of a work (TownYear.work_of) three
## to five of its people who have no trade of their own stand at the place of it, tool in hand, in the hours of `crew.hours`; the same ones all
## the while, by the event's own number. The place is a heap of what they work with, set down by the thing itself: a burnt house, the granary,
## the well, the road's mouth, the bridge where one is near (else the road's mouth: it is that road's bridge).
## Pure: the settlement's record and cast in, {id, work, at, face, stands, tools, who} out. TownWorks gives it to the crowd
## (SettlementCrowd.set_to_work), which lays it under a matter's call and a given word. Numbers: data/themes/<theme>/towns/year.json `crew`.

const KIND := "works"              # the kind of their place, beside CityDay's own ("centre", "work" ...); its id is which of the stands
const RING_DEG := [0.0, 36.0, -36.0, 72.0, -72.0, 108.0, -108.0]
const LOT := 0x5757                # which draw of the schedule's stream


static func rules() -> Dictionary:
	return TownYear.doc().get("crew", {})


## The crew of the work `w` (a row of TownWorks.now) in the town `rec`; {} where the theme has no words for
## it, {id, who: {}} where nobody is free for it.
static func of(rec: Dictionary, cast: Dictionary, ctx: Dictionary, w: Dictionary, bridges: Array, seed: int) -> Dictionary:
	var ru := rules()
	if ru.is_empty():
		return {}
	var eid := int(String(w["id"]))
	var out := place(rec, String(w["work"]), eid, bridges)
	var n: Array = ru["people"]
	var free := hands(rec, cast, ctx, eid, seed, out["at"])
	var who := free.slice(0, mini(int(n[0]) + posmod(eid, int(n[1]) - int(n[0]) + 1), (out["stands"] as Array).size()))
	if who.is_empty():
		return {"id": String(w["id"]), "who": {}}
	out.merge({"id": String(w["id"]), "work": String(w["work"]), "tools": ((ru["tools"] as Dictionary)[String(w["work"])] as Array).duplicate(), "who": {}, "next": free.slice(who.size(), who.size() * 2)})
	# Of a morning they stay at home until they go: whoever was out in the fields at seven (spring and autumn) had no time left to be there by nine.
	var first := int(((ru["hours"] as Array)[0] as Array)[0])
	for k in who.size():
		out["who"][who[k]] = [[first - 2, first, "home", ""]] + (ru["hours"] as Array).map(func(h: Array) -> Array: return [int(h[0]), int(h[1]), KIND, str(k)])
	return out


# ------------------------------------------------------------------ who

## The ids of those who may be taken on, the first asked first: grown, without a trade, a stall, a watch or an office. Whoever fetches the water or has the village's
## lantern comes last, so that a door has somebody behind it. The nearest houses are asked first, `crew.near_m` by `crew.near_m` (whoever was
## drawn from the far end of a walled town was two hours on the way, stood there at a quarter past ten, and spent his noon in the street).
static func hands(rec: Dictionary, cast: Dictionary, ctx: Dictionary, eid: int, seed: int, at: Vector2) -> Array:
	var ru := rules()
	var ent := RealmRng.hash_string(String(rec["id"])) % 100000
	var sellers: Dictionary = ctx.get("sellers", {})
	var can: Array = []
	var door := {}
	for b: Dictionary in rec.get("buildings", []):
		door[String(b["id"])] = b["door"]
	var residents: Array = cast.get("residents", [])
	for ri in residents.size():
		var r: Dictionary = residents[ri]
		var id := String(r["id"])
		if not String(r.get("age_band", "")) in (ru["ages"] as Array) or CityDay.work_of(r, ctx) != "" or sellers.has(id) or r.has("watch") or r.has("visitor") \
				or String(r.get("role", "")) == "innkeep" or int(r.get("person", 0)) != 0:
			continue
		var last := (ctx.get("water", {}) as Dictionary).has(id) or String(ctx.get("lantern", "")) == id
		var far := floorf(at.distance_to(door.get(String(r.get("home", "")), rec["pos"])) / float(ru["near_m"]))
		can.append([RealmRng.draw_f01(seed, ent * 1000 + ri, RealmRng.STREAM_PPL_SCHEDULE, LOT, eid & 0x7FFFFFFF) + far + (1000.0 if last else 0.0), id])
	can.sort()
	return can.map(func(c: Array) -> String: return String(c[1]))


## Whom of `crew` the day `st` (CityDay's) leaves at it, as `st.called` has it: nobody on a feast, a day of rest or in one of `crew.spared`'s
## troubles, nor in the hours of a curfew; and not who has gone to a market or to the next place that day: the next one asked (`crew.next`) has
## his place and his tool while he is away (of three to five as good as two were gone some days, and the heap was one man's). `called`: whom a
## matter has called elsewhere in those hours (SettlementCrowd.call_out); they are away like the others, but for `crew.sure`, who have given their word.
static func today(crew: Dictionary, st: Dictionary, called := {}) -> Dictionary:
	var out := {}
	var risen := RiotCrew.is_crowd(crew)      # hunger keeps no feast (RiotCrew), nor does the bench (TownTrial)
	var spared: Array = (RiotCrew.rules() if risen else rules()).get("spared", [])
	if crew.is_empty() or (not risen and (bool(st.get("feast", false)) or bool(st.get("rest", false)))) \
			or (st.get("crises", []) as Array).any(func(c: Variant) -> bool: return String(c) in spared):
		return out
	var away: Dictionary = (st.get("absent", {}) as Dictionary).merged(NeighbourWalk.gone(st))
	var sure: Array = crew.get("sure", [])
	var next: Array = (crew.get("next", []) as Array).filter(func(id: String) -> bool: return not away.has(id) and not called.has(id))
	for id: String in crew["who"]:
		var rows := (crew["who"][id] as Array).filter(func(r: Array) -> bool: return not _curfew(st, int(r[0]), int(r[1])))
		var busy: Array = called.get(id, []) if not sure.has(id) else []
		var his := rows.filter(func(r: Array) -> bool: return not away.has(id) and not _meets(r, busy))
		if his.any(_at_work):
			out[id] = his
		var theirs := rows.filter(func(r: Array) -> bool: return not _at_work(r) or not his.has(r))      # (at home until they go, like him)
		if theirs.any(_at_work) and not (crew.get("watch", []) as Array).has(id) and not next.is_empty():
			out[next.pop_front()] = theirs
	return out


static func _at_work(row: Array) -> bool:
	return String(row[2]) == KIND


## Whether one of `calls` falls into the hours of `row`, one at the work.
static func _meets(row: Array, calls: Array) -> bool:
	return _at_work(row) and calls.any(func(c: Array) -> bool: return int(c[0]) < int(row[1]) and int(row[0]) < int(c[1]))


static func _curfew(st: Dictionary, from: int, until: int) -> bool:
	for c: Array in [["curfew_from", "curfew_until", 6], ["law_from", "law_until", 5]]:
		if int(st.get(c[0], -1)) >= 0 and range(from, until).any(func(h: int) -> bool: return CityDay._in(h, int(st[c[0]]), int(st.get(c[1], c[2])))):
			return true
	return false


# ------------------------------------------------------------------ where

## {at, face, stands}: the heap, the side they come to it from, and up to five places round it with nothing in them.
static func place(rec: Dictionary, work: String, eid: int, bridges: Array) -> Dictionary:
	var spots: Array = []                     # [at, face], the best first
	match work:
		"roofs":
			spots = _by_house(_burnt(rec, eid))
		"granary":
			spots = _by_house(_granary(rec))
		"well":
			spots = _by_well(rec)
		"bridge":
			spots = _by_bridge(rec, bridges)
	for s: Array in spots + _by_road(rec) + _by_square(rec):
		var st := _ring(rec, s[0], s[1])
		if _free(rec, s[0], 0.9) and st.size() >= int((rules()["people"] as Array)[1]):
			return {"at": s[0], "face": s[1], "stands": st}
	var c: Vector2 = rec["pos"]
	return {"at": c, "face": Vector2(0, 1), "stands": _ring(rec, c, Vector2(0, 1), true)}


static func _ring(rec: Dictionary, at: Vector2, face: Vector2, anyhow := false) -> Array:
	var out: Array = []
	for d: float in RING_DEG:
		var p := at + face.rotated(deg_to_rad(d)) * float(rules()["ring_m"])
		if out.size() < int((rules()["people"] as Array)[1]) and (anyhow or _free(rec, p, 0.45)):
			out.append(p)
	return out


## Whether nothing of the place stands within `r` of `p`: no house, no doorway, no piece of its middle.
static func _free(rec: Dictionary, p: Vector2, r: float) -> bool:
	for b: Dictionary in rec.get("buildings", []):
		var half: Vector2 = b["half"]
		if Rect2((b["pos"] as Vector2) - half, half * 2.0).grow(r).has_point(p) or (b["door"] as Vector2).distance_to(p) < r + 0.8:
			return false
	return not (rec.get("centre_pieces", []) as Array).any(func(c: Dictionary) -> bool: return (c["pos"] as Vector2).distance_to(p) < r + 1.0)


static func _of(rec: Dictionary, ok: Callable) -> Array:
	return (rec.get("buildings", []) as Array).filter(ok)


## The house whose roof is off: one that lies in ruins, else a dwelling by the event's number.
static func _burnt(rec: Dictionary, eid: int) -> Dictionary:
	var l := _of(rec, func(b: Dictionary) -> bool: return String(b.get("role", "")) == "ruin")
	if l.is_empty():
		l = _of(rec, func(b: Dictionary) -> bool: return not String(b.get("role", "")) in ["work", "inn", "landmark"])      # theme-lint: ok (the building role every planner writes)
	return l[posmod(eid, l.size())] if not l.is_empty() else {}


## Where the bread lies: the first of `crew.granaries` the town has, else any house of work.
static func _granary(rec: Dictionary) -> Dictionary:
	for t: String in rules()["granaries"]:
		for b: Dictionary in rec.get("buildings", []):
			if String(b["type"]).contains(t):
				return b
	var l := _of(rec, func(b: Dictionary) -> bool: return String(b.get("role", "")) == "work")
	return l[0] if not l.is_empty() else {}


## Before the front of the house, beside its door.
static func _by_house(b: Dictionary) -> Array:
	var out: Array = []
	if b.is_empty():
		return out
	var door: Vector2 = b["door"]
	var o := door - (b["pos"] as Vector2)
	o = o.normalized() if o.length() > 0.01 else Vector2(0, 1)
	for fwd: float in [1.6, 2.6, 3.8]:
		for lat: float in [2.8, -2.8, 3.8, -3.8, 5.0, -5.0]:
			out.append([door + o * fwd + Vector2(-o.y, o.x) * lat, o])
	return out


static func _by_well(rec: Dictionary) -> Array:
	var out: Array = []
	for w: String in SettlementCrowd.WELLS:
		for p: Dictionary in rec.get("centre_pieces", []):
			if String(p["type"]) == w:
				for far: float in [2.6, 3.4, 4.4]:
					for k in 12:
						var d := Vector2(0, 1).rotated(TAU * k / 12.0)
						out.append([(p["pos"] as Vector2) + d * far, d])
	return out


## At the side of the street by which one comes in, from its mouth inward.
static func _by_road(rec: Dictionary) -> Array:
	var out: Array = []
	var from: Vector2 = rec.get("arrival", rec["pos"])
	var best := {}
	for s: Dictionary in rec.get("streets", []):
		var pts: PackedVector2Array = s["points"]
		for i in range(1, pts.size()):
			var q := Geometry2D.get_closest_point_to_segment(from, pts[i - 1], pts[i])
			if best.is_empty() or q.distance_to(from) < float(best["d"]):
				best = {"d": q.distance_to(from), "q": q, "hw": float(s.get("half_width", 1.5)), "dir": (pts[i] - pts[i - 1]).normalized()}
	if best.is_empty():
		return out
	var dir: Vector2 = best["dir"]
	if dir.dot((rec["pos"] as Vector2) - (best["q"] as Vector2)) < 0.0:
		dir = -dir
	for on: float in [1.0, 4.0, 8.0, 13.0]:
		for side: float in [1.0, -1.0]:
			var lat := Vector2(-dir.y, dir.x) * side
			out.append([(best["q"] as Vector2) + dir * on + lat * (float(best["hw"]) + 0.4), -lat])
	return out


## At the near end of a bridge within `crew.bridge_m` of the road's mouth.
static func _by_bridge(rec: Dictionary, bridges: Array) -> Array:
	var out: Array = []
	var from: Vector2 = rec.get("arrival", rec["pos"])
	var least := float(rules()["bridge_m"])
	for b: Dictionary in bridges:
		var d: Vector2 = b["dir"]
		for side: float in [1.0, -1.0]:
			var end := (b["pos"] as Vector2) + d * side * (float(b["half_len"]) + 3.0)
			if end.distance_to(from) < least:
				least = end.distance_to(from)
				var lat := Vector2(-d.y, d.x) * maxf(0.5, float(b["half_width"]) - 0.6)
				out = [[end + lat, d * side], [end - lat, d * side]]
	return out


static func _by_square(rec: Dictionary) -> Array:
	var out: Array = []
	for far: float in [3.0, 5.0, 7.0, 10.0]:
		for k in 12:
			var d := Vector2(0, 1).rotated(TAU * k / 12.0)
			out.append([(rec["pos"] as Vector2) + d * far, d])
	return out
