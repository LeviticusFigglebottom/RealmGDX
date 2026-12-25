class_name RegionPlaces
extends RefCounted
## Hamlets as places in the country's one world frame (docs/slice/b1/SAFETY.md, PAGING.md section 3): "which hamlet
## is this player in or nearest to" is asked of a world position, never stored as "which valley is loaded".
## Reads the region plan's `hamlets` (docs/slice/region/PLAN_FORMAT.md: `settlement_id`, `pos`, `radius_m`) or, until a
## plan is wired in, the session roster's own places (ValleyMap.hamlets: `settlement_id`, `pos_m`). Pure data, no nodes.


static func hamlet_pos(h: Dictionary) -> Vector2:
	var p: Variant = h.get("pos", h.get("pos_m", Vector2.ZERO))
	return p as Vector2 if p is Vector2 else Vector2.ZERO


## One place per hamlet of `src` (a plan's hamlets, or the roster itself): {idx, settlement_id, pos, radius_m}, where
## `idx` is the hamlet's index in `roster` (the session's ValleyMap.hamlets). With the region on the roster is made
## from the plan (ValleyMap.adopt_plan, docs/slice/b1/PLACES.md) and each entry names its plan hamlet (`plan_id`):
## matched on that, and `settlement_id` is the roster's (a plan hamlet with no Chronicle settlement has a roster-only
## id there). A roster not made from the plan is matched by settlement id (PLAN_FORMAT.md section 8: then the plan's
## nearest settlements and the roster's lowest ids differ); a hamlet whose settlement is not in it, or a synthetic one
## (settlement id 0), is left out. With no roster at all (a world built without a session) `src` is its own roster
## and `idx` is its index there.
static func hamlet_places(src: Array, roster: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in src.size():
		if not (src[i] is Dictionary):
			continue
		var h: Dictionary = src[i]
		var sid := int(h.get("settlement_id", 0))
		var idx := i if roster.is_empty() else roster_index(roster, sid, String(h.get("id", "")))
		if idx < 0:
			continue
		if not roster.is_empty():
			sid = int((roster[idx] as Dictionary).get("settlement_id", sid))
		out.append({"idx": idx, "settlement_id": sid, "pos": hamlet_pos(h), "radius_m": float(h.get("radius_m", 0.0))})
	return out


## The index in `roster` of plan hamlet `plan_id` (a roster made from the plan) or else of the hamlet of settlement
## `sid`; -1 when it is not there or `sid` is 0 (synthetic) and no plan id matches.
static func roster_index(roster: Array, sid: int, plan_id := "") -> int:
	if plan_id != "":
		for k in roster.size():
			if roster[k] is Dictionary and String((roster[k] as Dictionary).get("plan_id", "")) == plan_id:
				return k
	if sid == 0:
		return -1
	for k in roster.size():
		if roster[k] is Dictionary and int((roster[k] as Dictionary).get("settlement_id", 0)) == sid:
			return k
	return -1


## The place (x, z) is in (inside its pad) or else nearest to; {} when there are none. Ties go to the earlier place.
static func nearest(places: Array[Dictionary], x: float, z: float) -> Dictionary:
	var best := {}
	var best_d := INF
	for p in places:
		var d := maxf(0.0, (p["pos"] as Vector2).distance_to(Vector2(x, z)) - float(p["radius_m"]))
		if d < best_d:
			best_d = d
			best = p
	return best


## The place whose pad (`radius_m` round `pos`) holds (x, z); {} when none does. Overlaps go to the nearer centre.
static func containing(places: Array[Dictionary], x: float, z: float) -> Dictionary:
	var best := {}
	var best_d := INF
	for p in places:
		var d := (p["pos"] as Vector2).distance_to(Vector2(x, z))
		if d <= float(p["radius_m"]) and d < best_d:
			best_d = d
			best = p
	return best


static func by_idx(places: Array[Dictionary], idx: int) -> Dictionary:
	for p in places:
		if int(p["idx"]) == idx:
			return p
	return {}
