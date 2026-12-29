extends RefCounted
## Someone is shot at and comes on: which way he bears this moment. The same for the dwellers below (DungeonBestiary) and
## for the outlaws and wolves above (ValleyCombatEncounters). The record keeps weave_side, weave_until, weave_n; the side
## changes every weave_s (encounter_tuning barrow.under_fire) by the record's own id, so a day played again is the same day.


static func side(rec: Dictionary, now: float, cfg: Dictionary) -> float:
	if now >= float(rec.get("weave_until", -1.0)):
		var n := int(rec.get("weave_n", 0)) + 1
		var h := absi(hash("%s|%d" % [rec.id, n]))
		var span: Array = cfg.weave_s
		rec["weave_n"] = n
		rec["weave_side"] = -float(rec.weave_side) if rec.has("weave_side") else (1.0 if h % 2 == 0 else -1.0)
		rec["weave_until"] = now + lerpf(float(span[0]), float(span[1]), float(h % 97) / 96.0)
	return float(rec.weave_side)


## Did a shot that ended at `at`, flying along `dir`, go by within `near` of `c` on its last metres?
static func went_by(at: Vector3, dir: Vector3, c: Vector3, near: float) -> bool:
	return Geometry3D.get_closest_point_to_segment(c, at - dir * 14.0, at).distance_to(c) <= near
