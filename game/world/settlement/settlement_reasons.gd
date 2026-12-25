class_name SettlementReasons
extends RefCounted
## Reasons to go (docs/slice/b1/SETTLEMENTS.md step 5, section 14): with the region on, the quests, contracts, caravans
## and deeds that exist today point at real places in the outlying settlements, and their results are heard there.
##   - bind(session, world): ValleyWorld says it is the session's country (one line in build_valley; region off it
##     unbinds). Nothing else is stored: every answer is read from the world and the session when asked.
##   - target(session, settlement_id, person_id): ValleyWorld.place_of at the Chronicle's hour (the person's spot at
##     that hour, else the settlement's centre); {} when the region is off or the settlement is not an outlying one.
##   - pin(session, slot, label, settlement_id, person_id): the map pin of a quest, contract, caravan or deed there, at
##     its world x, z in metres (the convention OrientationLine's pins use). False = not ours: the caller pins as before.
##   - waypoint(session, slot): where the slot's pinned quest leads now (the giver walks through the day).
##   - news_for(session, slot, settlement_id): what that settlement says of the work done there (the notice board's
##     proclamations and the slot's deed and contract rumours), said first when a resident there is talked to.
##   - on_contract(session, slot, engine, op, contract_id): a RumourContractEngine contract taken or closed.
## Per player slot; no player singletons. Region off nothing here does anything (no bind, no pin, no news).

const META := &"settlement_reasons_world"
const NEWS_MAX := 3
const OWN_NEWS_TICKS := 6 * 1440      # so long a closed affair of his own goes before other news
const TICKS_PER_DAY := 1440


## The world (a ValleyWorld, or anything with `place_of` and `region`) whose country the session's work points into.
static func bind(session: Object, world: Object) -> void:
	if session == null:
		return
	if world == null:
		if session.has_meta(META):
			session.remove_meta(META)
		return
	session.set_meta(META, weakref(world))


static func world_of(session: Object) -> Object:
	if session == null or not session.has_meta(META):
		return null
	var w: Variant = (session.get_meta(META) as WeakRef).get_ref()
	if not (w is Object) or not is_instance_valid(w) or (w as Object).get(&"region") == null:
		return null
	return w as Object


static func design_of(session: Object) -> RegionDesign:
	var w := world_of(session)
	if w == null:
		return null
	var r: Object = w.get(&"region")
	return r.get(&"design") as RegionDesign if r != null else null


## The Chronicle's hour of the day (its ticks are clock minutes and follow the sky clock).
static func hour_of(session: Object) -> float:
	var ch: Variant = session.get(&"chronicle") if is_instance_valid(session) else null
	if not (ch is Object) or not (ch as Object).has_method(&"get_tick"):
		return -1.0
	return fposmod(float(int((ch as Object).call(&"get_tick"))), float(TICKS_PER_DAY)) / 60.0


## `settlement_id` when it is one of the region's outlying settlements, else 0.
static func region_settlement(session: Object, settlement_id: int) -> int:
	var d := design_of(session)
	return settlement_id if d != null and not SettlementPlaces.record_of(d, settlement_id).is_empty() else 0


## {ok, pos: Vector3, settlement_id, person_id, hour, label} or {}.
static func target(session: Object, settlement_id: int, person_id := 0, hour := -2.0) -> Dictionary:
	if region_settlement(session, settlement_id) == 0:
		return {}
	var w := world_of(session)
	var h := hour_of(session) if hour < -1.5 else hour
	var p: Vector3 = w.call(&"place_of", settlement_id, person_id, h)
	if not p.is_finite():
		return {}
	var rec := SettlementPlaces.record_of(design_of(session), settlement_id)
	return {"ok": true, "pos": p, "settlement_id": settlement_id, "person_id": person_id, "hour": h, "label": String(rec.get("name", ""))}


## The pin position for a settlement: its place in the country (world x, z in metres) when the region holds it, else
## `fallback` (the roster's own encoding, unchanged).
static func pin_pos(session: Object, settlement_id: int, fallback: Vector2i, person_id := 0) -> Vector2i:
	var t := target(session, settlement_id, person_id)
	if t.is_empty():
		return fallback
	var p: Vector3 = t["pos"]
	return Vector2i(roundi(p.x), roundi(p.z))


## Pins `label` at the settlement's (or the person's) place on `slot`'s map. False when the region does not hold the
## settlement: the caller pins as it always did.
static func pin(session: Object, slot: int, label: String, settlement_id: int, person_id := 0) -> bool:
	var t := target(session, settlement_id, person_id)
	if t.is_empty():
		return false
	var surf: Object = session.get(&"surfaces")
	if surf == null or not bool(surf.call(&"has_player", slot)):
		return true
	var p: Vector3 = t["pos"]
	surf.call(&"submit", slot, &"add_map_pin", {pos = Vector2i(roundi(p.x), roundi(p.z)), label = label, confidence = 100})
	surf.call(&"flush")
	return true


## Where `slot`'s pinned quest leads at this hour ({} when it is not in an outlying settlement): the quest's giver at
## their place for the hour, else the settlement's centre.
static func waypoint(session: Object, slot: int) -> Dictionary:
	if world_of(session) == null:
		return {}
	var log: Object = session.get(&"quest_log")
	if log == null:
		return {}
	var qid := String(log.call(&"get_pinned_quest_id", slot))
	if qid == "":
		return {}
	var q: Dictionary = {}
	var qd: Object = session.get(&"quest_director")
	if qd != null:
		q = qd.call(&"get_quest", qid)
	if q.is_empty():
		var board: Object = session.get(&"quest_board")
		var dens: Object = board.get(&"density") if board != null else null
		if dens != null:
			q = (dens.get(&"beat_engine") as Object).call(&"get_quest", qid)
	if q.is_empty():
		return {}
	var t := target(session, int(q.get("settlement_id", 0)), int(q.get("giver_id", 0)))
	if not t.is_empty():
		t["quest_id"] = qid
		t["title"] = String((q.get("surfaces", {}) as Dictionary).get("title", qid))
	return t


## What the people of an outlying settlement say of the work done there, newest first: the notice board's
## proclamations for it and `slot`'s rumours of it (deeds, contracts). Empty with the region off.
static func news_for(session: Object, slot: int, settlement_id: int) -> Array[String]:
	var out: Array[String] = []
	if region_settlement(session, settlement_id) == 0:
		return out
	var rows: Array = []     # [tick, text, his own: he took it up himself]
	var board: Object = session.get(&"quest_board")
	var mine := {}
	var density: Variant = board.get(&"density") if board != null else null
	if density is Object:
		mine = ((density as Object).call(&"get_slot_state", slot) as Dictionary).get("accepted_quests", {})
	if board != null:
		for p: Dictionary in board.get(&"proclamations"):
			if int(p.get("settlement_id", 0)) == settlement_id and String(p.get("text", "")) != "" and not String(p.get("quest_id", "")).begins_with("realm:laws|"):      # cloud X: the laws are told one by one (RealmLawBook.folk_say)
				rows.append([int(p.get("tick", 0)), String(p["text"]), mine.has(String(p.get("quest_id", "-")))])
	var log: Object = session.get(&"quest_log")
	if log != null:
		for r: Dictionary in log.call(&"get_rumors", slot):
			if int(r.get("settlement_id", 0)) == settlement_id and String(r.get("text", "")) != "" and not String(r.get("rumor_id", "")).begins_with("realm_laws_"):
				rows.append([int(r.get("tick", 0)), String(r["text"]), false])
	# The realm's wars and tolls fill a town's three pieces of news by themselves: what he had a hand in lately is told him first.
	var newest := 0
	for r: Array in rows:
		newest = maxi(newest, int(r[0]))
	var first := func(r: Array) -> bool: return bool(r[2]) and newest - int(r[0]) <= OWN_NEWS_TICKS
	rows.sort_custom(func(a: Array, b: Array) -> bool:
		if bool(first.call(a)) != bool(first.call(b)):
			return bool(first.call(a))
		return int(a[0]) > int(b[0]))
	for r: Array in rows:
		if not out.has(String(r[1])):
			out.append(String(r[1]))
		if out.size() >= NEWS_MAX:
			break
	return out


## A contract of the notice board (RumourContractEngine) after `op` by `slot`: taken, its issuer's place is pinned;
## closed (resolved, hushed, expired), the settlement's place is pinned with how it ended and the slot hears of it
## there (a rumour of that settlement, said by its people). One call after the engine's op; nothing region off.
static func on_contract(session: Object, slot: int, engine: Object, op: StringName, contract_id: int) -> void:
	if engine == null or contract_id == 0 or world_of(session) == null:
		return
	var c: Dictionary = engine.call(&"get_contract", contract_id)
	var sid := int(c.get("settlement_id", 0))
	if c.is_empty() or region_settlement(session, sid) == 0:
		return
	var title := String(c.get("title", "A contract"))
	var status := String(c.get("status", "open"))
	if op == &"emergent_accept_contract" and status == "open":
		pin(session, slot, title, sid, int(c.get("issuer_id", 0)))
		return
	if status == "open":
		return
	var log: Object = session.get(&"quest_log")
	var rid := "contract_%d_%s" % [contract_id, status]
	if log == null:
		return
	for r: Dictionary in log.call(&"get_rumors", slot):
		if String(r.get("rumor_id", "")) == rid:
			return
	var place := String(c.get("settlement_name", ""))
	var words := {"resolved": "Settled", "covered_up": "Hushed", "expired": "Too late"}
	var line := {"resolved": "They say the matter of \"%s\" is closed, and the right one named.",
		"covered_up": "They say the matter of \"%s\" was hushed up, and money changed hands.",
		"expired": "They say nobody ever got to the bottom of \"%s\"."}
	var text := String(line.get(status, "They say the matter of \"%s\" is over.")) % title
	var ch: Variant = session.get(&"chronicle")
	var tick := int((ch as Object).call(&"get_tick")) if ch is Object else 0
	log.call(&"record_rumor", slot, {"rumor_id": rid, "settlement_id": sid, "tick": tick, "text": text})
	pin(session, slot, "%s: %s" % [String(words.get(status, "Closed")), title if place == "" else "%s (%s)" % [title, place]], sid)
