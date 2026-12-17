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
## `idx` is the hamlet's index in `roster` (the session's ValleyMap.hamlets): by settlement id when the roster knows
## it, else by order.
static func hamlet_places(src: Array, roster: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in src.size():
		if not (src[i] is Dictionary):
			continue
		var h: Dictionary = src[i]
		var sid := int(h.get("settlement_id", 0))
		var idx := -1
		if sid != 0:
			for k in roster.size():
				if roster[k] is Dictionary and int((roster[k] as Dictionary).get("settlement_id", 0)) == sid:
					idx = k
					break
		if idx < 0:
			idx = i if (roster.is_empty() or i < roster.size()) else -1
		if idx < 0:
			continue
		out.append({"idx": idx, "settlement_id": sid, "pos": hamlet_pos(h), "radius_m": float(h.get("radius_m", 0.0))})
	return out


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


static func by_idx(places: Array[Dictionary], idx: int) -> Dictionary:
	for p in places:
		if int(p["idx"]) == idx:
			return p
	return {}
