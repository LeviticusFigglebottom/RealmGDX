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
	var zzt := Time.get_ticks_usec()
	var gs: Object = session.get(&"game_session") as Object if session != null else null
	zzt = LoadTrace.zz(zzt, "onward_log.gd register:20")
	if gs == null:
		return null
	zzt = LoadTrace.zz(zzt, "onward_log.gd register:22")
	var cur: Object = gs.call(&"get_subsystem", SUB_NAME)
	zzt = LoadTrace.zz(zzt, "onward_log.gd register:23")
	if cur is OnwardLog:
		return cur as OnwardLog
	zzt = LoadTrace.zz(zzt, "onward_log.gd register:25")
	var log := OnwardLog.new()
	zzt = LoadTrace.zz(zzt, "onward_log.gd register:26")
	gs.call(&"register_subsystem", SUB_NAME, log)
	zzt = LoadTrace.zz(zzt, "onward_log.gd register:27")
	return log


static func of(session: Object) -> OnwardLog:
	var zzt := Time.get_ticks_usec()
	return register(session)


static func blank() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"first_day": -1, "home": "", "begin_day": -1, "told_day": -1, "sign_day": -1, "runs": {}}


func slot(s: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not _slots.has(s):
		_slots[s] = blank()
	zzt = LoadTrace.zz(zzt, "onward_log.gd slot:41")
	return _slots[s]


## Before a load (ValleySession.load_valley): a save from before the threads must not keep the journey being left.
static func begin_load(session: Object) -> void:
	var zzt := Time.get_ticks_usec()
	var log := OnwardLog.of(session)
	zzt = LoadTrace.zz(zzt, "onward_log.gd begin_load:47")
	if log != null:
		log._slots.clear()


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
	zzt = LoadTrace.zz(zzt, "onward_log.gd to_dict:70")
	var out: Dictionary = (_slots[s] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "onward_log.gd to_dict:71")
	out["schema_version"] = SCHEMA_VERSION
	zzt = LoadTrace.zz(zzt, "onward_log.gd to_dict:72")
	return out


func from_dict(s: Variant, d: Variant = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (s is int):
		return {"ok": false, "error": "PLYR.onward needs a slot"}
	zzt = LoadTrace.zz(zzt, "onward_log.gd from_dict:78")
	var si := int(s)
	zzt = LoadTrace.zz(zzt, "onward_log.gd from_dict:79")
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].onward is not a Dictionary" % si}
	zzt = LoadTrace.zz(zzt, "onward_log.gd from_dict:81")
	var dd: Dictionary = d
	zzt = LoadTrace.zz(zzt, "onward_log.gd from_dict:82")
	if dd.is_empty():
		_slots.erase(si)
		return {"ok": true, "error": ""}
	zzt = LoadTrace.zz(zzt, "onward_log.gd from_dict:85")
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION or not (dd.get("runs") is Dictionary):
		return {"ok": false, "error": "PLYR[%d].onward: bad schema" % si}
	zzt = LoadTrace.zz(zzt, "onward_log.gd from_dict:87")
	var st := blank()
	zzt = LoadTrace.zz(zzt, "onward_log.gd from_dict:88")
	for k: String in ["first_day", "begin_day", "told_day", "sign_day"]:
		st[k] = int(dd.get(k, st[k]))
	zzt = LoadTrace.zz(zzt, "onward_log.gd from_dict:90")
	st["home"] = str(dd.get("home", ""))
	zzt = LoadTrace.zz(zzt, "onward_log.gd from_dict:91")
	for id: Variant in (dd["runs"] as Dictionary).keys():
		var run: Variant = dd["runs"][id]
		if run is Dictionary and not OnwardThreads.thread(String(id)).is_empty():      # a thread no longer told is let go
			st["runs"][String(id)] = _whole(run)
	zzt = LoadTrace.zz(zzt, "onward_log.gd from_dict:95")
	_slots[si] = st
	zzt = LoadTrace.zz(zzt, "onward_log.gd from_dict:96")
	return {"ok": true, "error": ""}


## JSON brings whole numbers back as floats.
static func _whole(v: Variant) -> Variant:
	var zzt := Time.get_ticks_usec()
	if v is float:
		return int(roundf(v))
	zzt = LoadTrace.zz(zzt, "onward_log.gd _whole:103")
	if v is Array:
		return (v as Array).map(_whole)
	zzt = LoadTrace.zz(zzt, "onward_log.gd _whole:105")
	if v is Dictionary:
		var out := {}
		for k: Variant in (v as Dictionary).keys():
			out[String(k)] = _whole(v[k])
		return out
	zzt = LoadTrace.zz(zzt, "onward_log.gd _whole:110")
	return v


func state_hash() -> String:
	var zzt := Time.get_ticks_usec()
	return RealmRng.hash_variant(_slots)
