class_name LeafDrifts
extends RefCounted
## Where the wind leaves the leaves of a place: along the feet of walls and at the foot of its hedges and fences, in lengths with bare ground
## between them, never before a door, on a way, in a gate or in water. rec["drifts"] (places of quarters): [{a, b, deep, side}], world metres:
## the line from `a` to `b` they lie against, how far they reach from it, and on which hand (1: to the right of a -> b as one goes, -1: left).
## What is drawn there, and in which land, is the plants' matter. Pure.

const PIECE_M := 2.5             # a wall is looked at in lengths of about so much
const DOOR_M := 1.6              # free on either hand of a door
const WAY_M := 0.25              # and so far from a way's edge
const K_LEAF := 7741
const OPEN: Array[String] = ["ring", "field", "pen", "tree"]      # what is solid to the dressing and lets leaves lie at its foot


## `near`: Callable(Rect2) -> [[Rect2, tag]], what stands there; `dry`: Callable(Vector2) -> bool.
static func of(rec: Dictionary, seed_v: int, near: Callable, dry: Callable) -> Array:
	var out: Array = []
	var box := Rect2(rec["pos"], Vector2.ZERO)
	for b0: Dictionary in rec["buildings"]:
		box = box.expand(b0["pos"])
	var ways: Array = MarketPlace.Stand._near((rec["streets"] as Array).map(func(st: Dictionary) -> Array: return [st["points"], st["half_width"]]), box.grow(24.0))
	var ent := RealmRng.hash_string(String(rec["id"])) % 100000
	var n := 0
	for b: Dictionary in rec["buildings"]:
		var h := SettlementPlanner.own_half(b)
		var at: Vector2 = b["pos"]
		# its four corners, so that outside lies to the right of each wall as one goes round
		var c := PackedVector2Array()
		for q: Vector2 in [Vector2(-h.x, -h.y), Vector2(h.x, -h.y), h, Vector2(-h.x, h.y)]:
			c.append(at + SettlementPlanner.in_world(b, q))
		for i in 4:
			var from := c[i]
			var to := c[(i + 1) % 4]
			var side := 1 if _right(from, to).dot((from + to) * 0.5 - at) > 0.0 else -1
			n = _along(out, rec, ways, from, to, side, seed_v, ent, n, 0.55, near, dry, String(b["id"]))
	for q: Dictionary in rec.get("quarters", []):
		var line: Dictionary = q.get("line", {})
		if line.is_empty():
			continue
		var mid := SettlementCity.poly_mid(line["ring"]) if (line["ring"] as PackedVector2Array).size() > 2 else rec["pos"] as Vector2
		for run: PackedVector2Array in line["runs"]:
			for k in run.size() - 1:
				var inward := 1 if _right(run[k], run[k + 1]).dot(mid - run[k]) > 0.0 else -1
				n = _along(out, rec, ways, run[k], run[k + 1], inward, seed_v, ent, n, 0.4, near, dry, "")
	return out


static func _right(a: Vector2, b: Vector2) -> Vector2:
	var d := (b - a).normalized()
	return Vector2(-d.y, d.x)


static func _along(out: Array, rec: Dictionary, ways: Array, a: Vector2, b: Vector2, side: int, seed_v: int, ent: int, n0: int, share: float, near: Callable, dry: Callable, own: String) -> int:
	var long := a.distance_to(b)
	var parts := maxi(1, roundi(long / PIECE_M))
	var off := _right(a, b) * float(side)
	var n := n0
	for i in parts:
		n += 1
		if long < 0.8 or RealmRng.draw_f01(seed_v, ent, K_LEAF, n) > share:
			continue
		var t0 := (float(i) + 0.3 * RealmRng.draw_f01(seed_v, ent, K_LEAF, n, 1)) / float(parts)
		var t1 := (float(i) + 1.0 - 0.3 * RealmRng.draw_f01(seed_v, ent, K_LEAF, n, 2)) / float(parts)
		var deep := 0.35 + 0.75 * RealmRng.draw_f01(seed_v, ent, K_LEAF, n, 3)
		var p := a.lerp(b, t0)
		var q := a.lerp(b, t1)
		if _free(rec, ways, p, q, off, deep, near, dry, own):
			out.append({"a": p, "b": q, "deep": deep, "side": side})
	return n


## Whether leaves may lie from `p` to `q` and `deep` out along `off`.
static func _free(rec: Dictionary, ways: Array, p: Vector2, q: Vector2, off: Vector2, deep: float, near: Callable, dry: Callable, own: String) -> bool:
	for t: float in [0.0, 0.5, 1.0]:
		for o: float in [0.1, deep]:
			var s := p.lerp(q, t) + off * o
			if not bool(dry.call(s)):
				return false
			for w: Array in ways:
				if SettlementPlanner.poly_dist(s, w[0]) < float(w[1]) + WAY_M:
					return false
			for b: Dictionary in rec["buildings"]:
				var d := s - (b["pos"] as Vector2)
				var h := SettlementPlanner.own_half(b)
				if String(b["id"]) != own and absf(d.dot(SettlementPlanner.in_world(b, Vector2(1, 0)))) < h.x + 0.2 and absf(d.dot(SettlementPlanner.in_world(b, Vector2(0, 1)))) < h.y + 0.2:
					return false
				for pp: Vector2 in b.get("path", PackedVector2Array()):
					if pp.distance_to(s) < DOOR_M:
						return false
			for so: Array in near.call(Rect2(s, Vector2.ZERO)):
				if (so[0] as Rect2).has_point(s) and String(so[1]) != own and not String(so[1]) in OPEN:
					return false
	for b2: Dictionary in rec["buildings"]:
		if Geometry2D.get_closest_point_to_segment(b2["door"], p, q).distance_to(b2["door"]) < DOOR_M:
			return false
	return true


## What is wrong with them (the tests): a door, a way or a house under leaves.
static func faults(rec: Dictionary, dry: Callable) -> Array[String]:
	var out: Array[String] = []
	for d: Dictionary in rec.get("drifts", []):
		var off := _right(d["a"], d["b"]) * float(d["side"])
		for b: Dictionary in rec["buildings"]:
			if Geometry2D.get_closest_point_to_segment(b["door"], d["a"], d["b"]).distance_to(b["door"]) < DOOR_M - 0.05:
				out.append("%s: leaves before the door of %s" % [rec["id"], b["id"]])
		var m := (d["a"] as Vector2).lerp(d["b"], 0.5) + off * float(d["deep"])
		for st: Dictionary in rec["streets"]:
			if SettlementPlanner.poly_dist(m, st["points"]) < float(st["half_width"]):
				out.append("%s: leaves on a way at %s" % [rec["id"], m.snappedf(0.1)])
		if not bool(dry.call(m)):
			out.append("%s: leaves in the water at %s" % [rec["id"], m.snappedf(0.1)])
	return out
