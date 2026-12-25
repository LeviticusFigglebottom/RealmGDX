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
	var zzt := Time.get_ticks_usec()
	if session == null:
		return null
	zzt = LoadTrace.zz(zzt, "wayside_log.gd register:27")
	var cur: WaysideLog = session.get_meta(META) as WaysideLog if session.has_meta(META) else null
	zzt = LoadTrace.zz(zzt, "wayside_log.gd register:28")
	if cur == null:
		cur = WaysideLog.new()
		session.set_meta(META, cur)
	zzt = LoadTrace.zz(zzt, "wayside_log.gd register:31")
	var gs: Variant = session.get(&"game_session")
	zzt = LoadTrace.zz(zzt, "wayside_log.gd register:32")
	if gs is Object and gs != null and (gs as Object).call(&"get_subsystem", SUB_NAME) != cur:
		(gs as Object).call(&"register_subsystem", SUB_NAME, cur)
	zzt = LoadTrace.zz(zzt, "wayside_log.gd register:34")
	return cur


static func of(session: Object) -> WaysideLog:
	var zzt := Time.get_ticks_usec()
	return register(session)


static func blank() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"used": {}, "seen": {}, "log": [], "walked_m": 0.0, "last_m": -1.0e9, "checks": 0, "seq": 1, "sightings": [], "heard": []}


func slot(s: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not _slots.has(s):
		_slots[s] = blank()
	zzt = LoadTrace.zz(zzt, "wayside_log.gd slot:48")
	return _slots[s]


func used_today(s: int, key: String, day: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return int((slot(s)["used"] as Dictionary).get(key, -1)) == day


func mark_used(s: int, key: String, day: int) -> void:
	var zzt := Time.get_ticks_usec()
	var u: Dictionary = slot(s)["used"]
	zzt = LoadTrace.zz(zzt, "wayside_log.gd mark_used:57")
	u[key] = day
	zzt = LoadTrace.zz(zzt, "wayside_log.gd mark_used:58")
	if u.size() > 64:
		var ks: Array = u.keys()
		ks.sort_custom(func(a: Variant, b: Variant) -> bool: return int(u[a]) < int(u[b]))
		for k: Variant in ks.slice(0, u.size() - 64):
			u.erase(k)


func add(s: int, key: String, row: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var lg: Array = slot(s)[key]
	zzt = LoadTrace.zz(zzt, "wayside_log.gd add:67")
	lg.append(row.duplicate(true))
	zzt = LoadTrace.zz(zzt, "wayside_log.gd add:68")
	if lg.size() > LOG_CAP:
		slot(s)[key] = lg.slice(lg.size() - LOG_CAP)


# ------------------------------------------------------------------ GameSession subsystem (PLYR, per slot)

func save_chunk_tag() -> String:
	var zzt := Time.get_ticks_usec()
	return "PLYR"


func save_chunk_scope() -> String:
	var zzt := Time.get_ticks_usec()
	return "slot"


func on_join_slot(_s: int, _person_id: int = 0, _tick: int = 0) -> void:
	var zzt := Time.get_ticks_usec()
	pass


func on_leave_slot(s: int) -> void:
	var zzt := Time.get_ticks_usec()
	_slots.erase(s)


func to_dict(s: int = -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if s < 0 or not _slots.has(s):
		return {}
	zzt = LoadTrace.zz(zzt, "wayside_log.gd to_dict:93")
	var st: Dictionary = _slots[s]
	zzt = LoadTrace.zz(zzt, "wayside_log.gd to_dict:94")
	return {"schema_version": SCHEMA_VERSION, "used": (st["used"] as Dictionary).duplicate(), "seen": (st["seen"] as Dictionary).duplicate(),
		"log": (st["log"] as Array).duplicate(true), "walked_mm": roundi(float(st["walked_m"]) * 1000.0),
		"last_mm": roundi(maxf(-1.0e9, float(st["last_m"])) * 1000.0), "checks": int(st["checks"]), "seq": int(st["seq"]),
		"sightings": (st["sightings"] as Array).duplicate(true), "heard": (st["heard"] as Array).duplicate()}


func from_dict(s: Variant, d: Variant = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (s is int):
		return {"ok": false, "error": "PLYR.wayside needs a slot"}
	zzt = LoadTrace.zz(zzt, "wayside_log.gd from_dict:103")
	var si := int(s)
	zzt = LoadTrace.zz(zzt, "wayside_log.gd from_dict:104")
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].wayside is not a Dictionary" % si}
	zzt = LoadTrace.zz(zzt, "wayside_log.gd from_dict:106")
	var dd: Dictionary = d
	zzt = LoadTrace.zz(zzt, "wayside_log.gd from_dict:107")
	if dd.is_empty():
		_slots.erase(si)
		return {"ok": true, "error": ""}
	zzt = LoadTrace.zz(zzt, "wayside_log.gd from_dict:110")
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION or not (dd.get("used") is Dictionary) or not (dd.get("log") is Array) \
			or not (dd.get("sightings") is Array):
		return {"ok": false, "error": "PLYR[%d].wayside: bad schema" % si}
	zzt = LoadTrace.zz(zzt, "wayside_log.gd from_dict:113")
	var used: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "wayside_log.gd from_dict:114")
	for k: Variant in (dd["used"] as Dictionary).keys():
		used[String(k)] = int((dd["used"] as Dictionary)[k])     # a save's JSON numbers come back as floats
	zzt = LoadTrace.zz(zzt, "wayside_log.gd from_dict:116")
	var seen: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "wayside_log.gd from_dict:117")
	for k: Variant in (dd.get("seen", {}) as Dictionary).keys():
		seen[String(k)] = int((dd["seen"] as Dictionary)[k])
	zzt = LoadTrace.zz(zzt, "wayside_log.gd from_dict:119")
	var heard: Array = []
	zzt = LoadTrace.zz(zzt, "wayside_log.gd from_dict:120")
	for h: Variant in dd.get("heard", []):
		heard.append(String(h))
	zzt = LoadTrace.zz(zzt, "wayside_log.gd from_dict:122")
	var lg: Array = []
	zzt = LoadTrace.zz(zzt, "wayside_log.gd from_dict:123")
	for e: Variant in dd["log"]:
		if e is Dictionary:
			var row: Dictionary = (e as Dictionary).duplicate(true)
			if row.has("day"):
				row["day"] = int(row["day"])
			lg.append(row)
	zzt = LoadTrace.zz(zzt, "wayside_log.gd from_dict:129")
	var sg: Array = []
	zzt = LoadTrace.zz(zzt, "wayside_log.gd from_dict:130")
	for e: Variant in dd["sightings"]:
		if e is Dictionary:
			var row: Dictionary = (e as Dictionary).duplicate(true)
			for k: String in ["count", "day"]:
				if row.has(k):
					row[k] = int(row[k])
			sg.append(row)
	zzt = LoadTrace.zz(zzt, "wayside_log.gd from_dict:137")
	_slots[si] = {"used": used, "seen": seen, "log": lg, "walked_m": float(dd.get("walked_mm", 0)) / 1000.0,
		"last_m": float(dd.get("last_mm", -1.0e12)) / 1000.0, "checks": int(dd.get("checks", 0)), "seq": maxi(1, int(dd.get("seq", 1))),
		"sightings": sg, "heard": heard}
	zzt = LoadTrace.zz(zzt, "wayside_log.gd from_dict:140")
	return {"ok": true, "error": ""}
