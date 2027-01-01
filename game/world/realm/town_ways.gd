class_name TownWays
extends RefCounted
## Cloud U (docs/cloud/u/WEEK.md): where a town's own matters stand when that town is not Belorgard. Whoever brings a matter to the player
## (WarMessenger's riders, PlotLife's people) spoke of "the notice board" and "where the road comes into the town" wherever he was, and then
## stood at Belorgard's. Here one question has one answer for the town he is in (the session's active settlement):
##   rec(lv)       the country's record of that town; {} in Belorgard, where the callers keep their own places
##   board(lv)     its notice board in the square, else the square's middle
##   road_in(lv)   the first step outside its houses on the greatest road that reaches it
##   inn(lv)       {door, out_dir} of its inn; {} when it has none
## Pure reading, kept per town and design. MULTIPLAYER_READY: the local slot's town, as its callers' bodies are.

const OUTSIDE_M := 8.0

static var planted_belorgard := false    # op_lint: static ok, tests only (test_plot_elsewhere): as it was, everything stands at Belorgard's
static var _kept := {}                   # op_lint: static ok, pure of the design: [design's id, settlement] -> road_in


static func rec(lv: Node) -> Dictionary:
	var s: Object = lv.get(&"session") if lv != null else null
	if s == null or planted_belorgard:
		return {}
	var vm: Object = s.get(&"valley_map")
	var sid := int(s.get(&"active_settlement_id"))
	if vm == null or sid == 0 or sid == int(vm.call(&"hub_settlement_id")):
		return {}
	var d := SettlementServices.design_of(lv)
	for r: Dictionary in (d.settlement_recs if d != null else []):
		if int(r.get("settlement_id", 0)) == sid:
			return r
	return {}


static func board(lv: Node) -> Vector3:
	var r := rec(lv)
	if r.is_empty():
		return Vector3.INF
	var at: Vector2 = r["pos"]
	for p: Dictionary in r.get("centre_pieces", []):
		if String(p.get("type", "")) == TownBoard.PIECE:
			at = p["pos"]
	return _ground(lv, at)


static func road_in(lv: Node) -> Vector3:
	var r := rec(lv)
	if r.is_empty():
		return Vector3.INF
	var d := SettlementServices.design_of(lv)
	var key := [d.get_instance_id(), int(r["settlement_id"])]
	if not _kept.has(key):
		_kept[key] = way_out(d, r)
	return _ground(lv, _kept[key])


## Where the greatest road that comes within the houses crosses their edge; the side away from the middle where there is no road.
static func way_out(d: RegionDesign, r: Dictionary) -> Vector2:
	var mid: Vector2 = r["pos"]
	var out_m := float(r.get("radius", 40.0)) + OUTSIDE_M
	var ids: Array = d.road_splines.keys()
	ids.sort()
	var best := mid + Vector2(0.0, out_m)
	var best_kind := 99
	for id: String in ids:
		var kind := int(d.road_kinds.get(id, 2))
		if kind >= best_kind:
			continue
		var pts: PackedVector2Array = d.road_splines[id]
		for i in range(1, pts.size()):
			var a := pts[i - 1].distance_to(mid)
			var b := pts[i].distance_to(mid)
			if (a <= out_m) != (b <= out_m):
				best = pts[i - 1].lerp(pts[i], clampf((out_m - a) / (b - a), 0.0, 1.0))
				best_kind = kind
				break
	return best


static func inn(lv: Node) -> Dictionary:
	var r := rec(lv)
	for b: Dictionary in r.get("buildings", []):
		if String(b.get("role", "")) == "inn" and b.get("door") is Vector2:      # theme-lint: ok (a building's role id)
			var door: Vector2 = b["door"]
			var away := (door - (b.get("pos", r["pos"]) as Vector2)).normalized()
			return {"door": _ground(lv, door), "out_dir": Vector3(away.x, 0.0, away.y) if away != Vector2.ZERO else Vector3(0.0, 0.0, 1.0)}
	return {}


static func _ground(lv: Node, at: Vector2) -> Vector3:
	var w: Object = lv.get(&"world")
	return Vector3(at.x, float(w.call(&"ground_y_at", at.x, at.y)) if w != null and w.has_method(&"ground_y_at") else 0.0, at.y)
