class_name OnwardLog
extends RefCounted
## Cloud Y, the land calls him onward: what each player slot has met of the threads (OnwardThreads). A GameSession
## subsystem ("onward", chunk PLYR, per slot): to_dict(slot) / from_dict(slot, d), canonical JSON, no var_to_bytes.
##
## Per slot: first_day (the Chronicle day the journey began, or an older save was first loaded), home (the settlement he
## set out from: its 64-bit id as text, which JSON numbers would round), begin_day (the day the last thread began), told_day (the last day the town spoke of one), sign_day (the last day a thread's start came to his notice: OneVoice), runs {thread id ->
## run}. A run: state, day, open_day, end, end_day, road, vars, seen, arrived, start [x, z] and spot [x, z] in whole
## centimetres, place {id, title, dist, dir}, later {at, state, choice}, foe_until. Nothing else is live: a load rebuilds who
## stands where from this.

const SUB_NAME := "onward"
const SCHEMA_VERSION := 1

var _slots: Dictionary = {}


static func register(session: Object) -> OnwardLog:
	var gs: Object = session.get(&"game_session") as Object if session != null else null
	if gs == null:
		return null
	var cur: Object = gs.call(&"get_subsystem", SUB_NAME)
	if cur is OnwardLog:
		return cur as OnwardLog
	var log := OnwardLog.new()
	gs.call(&"register_subsystem", SUB_NAME, log)
	return log


static func of(session: Object) -> OnwardLog:
	return register(session)


static func blank() -> Dictionary:
	return {"first_day": -1, "home": "", "begin_day": -1, "told_day": -1, "sign_day": -1, "runs": {}}


func slot(s: int) -> Dictionary:
	if not _slots.has(s):
		_slots[s] = blank()
	return _slots[s]


## Before a load (ValleySession.load_valley): a save from before the threads must not keep the journey being left.
static func begin_load(session: Object) -> void:
	var log := OnwardLog.of(session)
	if log != null:
		log._slots.clear()


func save_chunk_tag() -> String:
	return "PLYR"


func save_chunk_scope() -> String:
	return "slot"


func on_join_slot(_s: int, _person_id: int = 0, _tick: int = 0) -> void:
	pass


func on_leave_slot(s: int) -> void:
	_slots.erase(s)


func to_dict(s: int = -1) -> Dictionary:
	if s < 0 or not _slots.has(s):
		return {}
	var out: Dictionary = (_slots[s] as Dictionary).duplicate(true)
	out["schema_version"] = SCHEMA_VERSION
	return out


func from_dict(s: Variant, d: Variant = null) -> Dictionary:
	if not (s is int):
		return {"ok": false, "error": "PLYR.onward needs a slot"}
	var si := int(s)
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].onward is not a Dictionary" % si}
	var dd: Dictionary = d
	if dd.is_empty():
		_slots.erase(si)
		return {"ok": true, "error": ""}
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION or not (dd.get("runs") is Dictionary):
		return {"ok": false, "error": "PLYR[%d].onward: bad schema" % si}
	var st := blank()
	for k: String in ["first_day", "begin_day", "told_day", "sign_day"]:
		st[k] = int(dd.get(k, st[k]))
	st["home"] = str(dd.get("home", ""))
	for id: Variant in (dd["runs"] as Dictionary).keys():
		var run: Variant = dd["runs"][id]
		if run is Dictionary and not OnwardThreads.thread(String(id)).is_empty():      # a thread no longer told is let go
			st["runs"][String(id)] = _whole(run)
	_slots[si] = st
	return {"ok": true, "error": ""}


## JSON brings whole numbers back as floats.
static func _whole(v: Variant) -> Variant:
	if v is float:
		return int(roundf(v))
	if v is Array:
		return (v as Array).map(_whole)
	if v is Dictionary:
		var out := {}
		for k: Variant in (v as Dictionary).keys():
			out[String(k)] = _whole(v[k])
		return out
	return v


func state_hash() -> String:
	return RealmRng.hash_variant(_slots)
