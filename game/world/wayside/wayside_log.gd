class_name WaysideLog
extends RefCounted
## Cloud U parts 2 and 3: what each player slot did beside the road and saw cross it. Saved as the GameSession
## subsystem `wayside` (PLYR chunk, per slot: to_dict(slot) / from_dict(slot, d)).
##
## Per slot:
##   used       {"<choice>|<site>": day} the last day a once-a-day choice (rest, help, pray, drink) was taken there
##   seen       {scene_id: day} scenes the slot has opened (the journal line is written once)
##   log        newest last, capped at LOG_CAP: {kind, scene, choice, day, text}
##   walked_m   metres walked outside the town (the animals' pacing); last_m at the last sighting; checks; seq
##   sightings  newest last, capped at LOG_CAP: {species, count, day, hour, road}
##   heard      ids already reported to the rumours provider (a hanging is told once)
## The scenes themselves are not saved: they are derived from the seed, the clock and the Chronicle.
## Per player slot; the object lives on the session (meta), so a scene rebuild keeps it. No player singletons.

const SUB_NAME := "wayside"
const META := &"wayside_log"
const SCHEMA_VERSION := 1
const LOG_CAP := 32

var _slots: Dictionary = {}


static func register(session: Object) -> WaysideLog:
	var _qt := ValleyLife.QB()
	var _qr: WaysideLog = register_q113(session)
	ValleyLife.QE("wayside_log.register", _qt)
	return _qr


static func register_q113(session: Object) -> WaysideLog:
	if session == null:
		return null
	var cur: WaysideLog = session.get_meta(META) as WaysideLog if session.has_meta(META) else null
	if cur == null:
		cur = WaysideLog.new()
		session.set_meta(META, cur)
	var gs: Variant = session.get(&"game_session")
	if gs is Object and gs != null and (gs as Object).call(&"get_subsystem", SUB_NAME) != cur:
		(gs as Object).call(&"register_subsystem", SUB_NAME, cur)
	return cur


static func of(session: Object) -> WaysideLog:
	var _qt := ValleyLife.QB()
	var _qr: WaysideLog = of_q113(session)
	ValleyLife.QE("wayside_log.of", _qt)
	return _qr


static func of_q113(session: Object) -> WaysideLog:
	return register(session)


static func blank() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = blank_q113()
	ValleyLife.QE("wayside_log.blank", _qt)
	return _qr


static func blank_q113() -> Dictionary:
	return {"used": {}, "seen": {}, "log": [], "walked_m": 0.0, "last_m": -1.0e9, "checks": 0, "seq": 1, "sightings": [], "heard": []}


func slot(s: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = slot_q113(s)
	ValleyLife.QE("wayside_log.slot", _qt)
	return _qr


func slot_q113(s: int) -> Dictionary:
	if not _slots.has(s):
		_slots[s] = blank()
	return _slots[s]


func used_today(s: int, key: String, day: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = used_today_q113(s, key, day)
	ValleyLife.QE("wayside_log.used_today", _qt)
	return _qr


func used_today_q113(s: int, key: String, day: int) -> bool:
	return int((slot(s)["used"] as Dictionary).get(key, -1)) == day


func mark_used(s: int, key: String, day: int) -> void:
	var _qt := ValleyLife.QB()
	mark_used_q113(s, key, day)
	ValleyLife.QE("wayside_log.mark_used", _qt)


func mark_used_q113(s: int, key: String, day: int) -> void:
	var u: Dictionary = slot(s)["used"]
	u[key] = day
	if u.size() > 64:
		var ks: Array = u.keys()
		ks.sort_custom(func(a: Variant, b: Variant) -> bool: return int(u[a]) < int(u[b]))
		for k: Variant in ks.slice(0, u.size() - 64):
			u.erase(k)


func add(s: int, key: String, row: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	add_q113(s, key, row)
	ValleyLife.QE("wayside_log.add", _qt)


func add_q113(s: int, key: String, row: Dictionary) -> void:
	var lg: Array = slot(s)[key]
	lg.append(row.duplicate(true))
	if lg.size() > LOG_CAP:
		slot(s)[key] = lg.slice(lg.size() - LOG_CAP)


# ------------------------------------------------------------------ GameSession subsystem (PLYR, per slot)

func save_chunk_tag() -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = save_chunk_tag_q113()
	ValleyLife.QE("wayside_log.save_chunk_tag", _qt)
	return _qr


func save_chunk_tag_q113() -> String:
	return "PLYR"


func save_chunk_scope() -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = save_chunk_scope_q113()
	ValleyLife.QE("wayside_log.save_chunk_scope", _qt)
	return _qr


func save_chunk_scope_q113() -> String:
	return "slot"


func on_join_slot(_s: int, _person_id: int = 0, _tick: int = 0) -> void:
	var _qt := ValleyLife.QB()
	on_join_slot_q113(_s, _person_id, _tick)
	ValleyLife.QE("wayside_log.on_join_slot", _qt)


func on_join_slot_q113(_s: int, _person_id: int = 0, _tick: int = 0) -> void:
	pass


func on_leave_slot(s: int) -> void:
	var _qt := ValleyLife.QB()
	on_leave_slot_q113(s)
	ValleyLife.QE("wayside_log.on_leave_slot", _qt)


func on_leave_slot_q113(s: int) -> void:
	_slots.erase(s)


func to_dict(s: int = -1) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = to_dict_q113(s)
	ValleyLife.QE("wayside_log.to_dict", _qt)
	return _qr


func to_dict_q113(s: int = -1) -> Dictionary:
	if s < 0 or not _slots.has(s):
		return {}
	var st: Dictionary = _slots[s]
	return {"schema_version": SCHEMA_VERSION, "used": (st["used"] as Dictionary).duplicate(), "seen": (st["seen"] as Dictionary).duplicate(),
		"log": (st["log"] as Array).duplicate(true), "walked_mm": roundi(float(st["walked_m"]) * 1000.0),
		"last_mm": roundi(maxf(-1.0e9, float(st["last_m"])) * 1000.0), "checks": int(st["checks"]), "seq": int(st["seq"]),
		"sightings": (st["sightings"] as Array).duplicate(true), "heard": (st["heard"] as Array).duplicate()}


func from_dict(s: Variant, d: Variant = null) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = from_dict_q113(s, d)
	ValleyLife.QE("wayside_log.from_dict", _qt)
	return _qr


func from_dict_q113(s: Variant, d: Variant = null) -> Dictionary:
	if not (s is int):
		return {"ok": false, "error": "PLYR.wayside needs a slot"}
	var si := int(s)
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].wayside is not a Dictionary" % si}
	var dd: Dictionary = d
	if dd.is_empty():
		_slots.erase(si)
		return {"ok": true, "error": ""}
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION or not (dd.get("used") is Dictionary) or not (dd.get("log") is Array) \
			or not (dd.get("sightings") is Array):
		return {"ok": false, "error": "PLYR[%d].wayside: bad schema" % si}
	var used: Dictionary = {}
	for k: Variant in (dd["used"] as Dictionary).keys():
		used[String(k)] = int((dd["used"] as Dictionary)[k])     # a save's JSON numbers come back as floats
	var seen: Dictionary = {}
	for k: Variant in (dd.get("seen", {}) as Dictionary).keys():
		seen[String(k)] = int((dd["seen"] as Dictionary)[k])
	var heard: Array = []
	for h: Variant in dd.get("heard", []):
		heard.append(String(h))
	var lg: Array = []
	for e: Variant in dd["log"]:
		if e is Dictionary:
			var row: Dictionary = (e as Dictionary).duplicate(true)
			if row.has("day"):
				row["day"] = int(row["day"])
			lg.append(row)
	var sg: Array = []
	for e: Variant in dd["sightings"]:
		if e is Dictionary:
			var row: Dictionary = (e as Dictionary).duplicate(true)
			for k: String in ["count", "day"]:
				if row.has(k):
					row[k] = int(row[k])
			sg.append(row)
	_slots[si] = {"used": used, "seen": seen, "log": lg, "walked_m": float(dd.get("walked_mm", 0)) / 1000.0,
		"last_m": float(dd.get("last_mm", -1.0e12)) / 1000.0, "checks": int(dd.get("checks", 0)), "seq": maxi(1, int(dd.get("seq", 1))),
		"sightings": sg, "heard": heard}
	return {"ok": true, "error": ""}
