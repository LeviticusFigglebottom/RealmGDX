class_name TownWorkPlace
extends RefCounted
## Cloud MQ (Z's REACH.md: paid work on every town's board). The places the town's own work (ValleyErrands) needs in a town of the country,
## read from the walked world whenever asked (SettlementReasons.design_of); in the home basin, or with the country off, everything here is empty
## and the valley's own stalls and board serve.
##   country(session, sid)           is it a town of the country, with a board on its square
##   board_pos(session, sid)         where its board stands (INF: none)
##   sells(session, sid, good)       has one of its stalls that good
##   seller(session, sid, good)      the nearest other town whose stalls have it: {sid, name}, {} for none
##   stall_pos(session, sid, good, near)  the front of its stall that sells the good, the nearest to `near` (INF: none)
##   market(session, sid)            its market in ValleySurfaces, opened and priced (&"" in the basin)
## Pure: nothing is stored or saved.

static func rec_of(session: Object, sid: int) -> Dictionary:
	return SettlementPlaces.record_of(SettlementReasons.design_of(session), sid)


static func board_pos(session: Object, sid: int) -> Vector3:
	var rec := rec_of(session, sid)
	for p: Dictionary in rec.get("centre_pieces", []):
		if String(p.get("type", "")) == TownBoard.PIECE:
			return Vector3((p["pos"] as Vector2).x, float(rec["ground_y"]), (p["pos"] as Vector2).y)
	return Vector3.INF


static func country(session: Object, sid: int) -> bool:
	return board_pos(session, sid).is_finite()


## [[pos, goods]] of every stall of the town.
static func _stalls(session: Object, sid: int) -> Array:
	var d := SettlementReasons.design_of(session)
	var rec := SettlementPlaces.record_of(d, sid)
	if rec.is_empty():
		return []
	return SettlementServices.points_of(d, null, Vector2.INF).filter(func(p: Dictionary) -> bool: return String(p["kind"]) == "stall" and String(p["settlement"]) == String(rec["id"])) \
		.map(func(p: Dictionary) -> Array: return [p["pos"], SettlementServices.tradable((p["stall"] as Dictionary).get("goods", []), rec)])


static func sells(session: Object, sid: int, good: String) -> bool:
	return _stalls(session, sid).any(func(s: Array) -> bool: return (s[1] as Array).has(good))


static func stall_pos(session: Object, sid: int, good: String, near: Vector3) -> Vector3:
	var best := Vector3.INF
	for s: Array in _stalls(session, sid):
		if (s[1] as Array).has(good) and (not best.is_finite() or near.distance_squared_to(s[0]) < near.distance_squared_to(best)):
			best = s[0]
	return best


static func seller(session: Object, sid: int, good: String) -> Dictionary:
	var d := SettlementReasons.design_of(session)
	var rec := SettlementPlaces.record_of(d, sid)
	if rec.is_empty():
		return {}
	var others: Array = d.settlement_recs.filter(func(r: Dictionary) -> bool: return int(r["settlement_id"]) != 0 and int(r["settlement_id"]) != sid and not r.has("of"))
	others.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return (a["pos"] as Vector2).distance_squared_to(rec["pos"]) < (b["pos"] as Vector2).distance_squared_to(rec["pos"]))
	for r: Dictionary in others.slice(0, 4):                  # no further than a neighbour's neighbour: eight days, and on foot
		if sells(session, int(r["settlement_id"]), good):
			return {"sid": int(r["settlement_id"]), "name": SettlementServices.place_name(r)}
	return {}


static func market(session: Object, sid: int) -> StringName:
	var rec := rec_of(session, sid)
	return SettlementServices.open_market(session.get(&"surfaces") as ValleySurfaces, rec, session.get(&"chronicle") as Object, session) if not rec.is_empty() else &""
