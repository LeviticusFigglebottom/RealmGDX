class_name EnteringLog
extends RefCounted
## Cloud Y (docs/cloud/y/ENTERING.md): the troubles that were opened when a player came into a town. The GameSession subsystem
## `entering` (PLYR chunk, per slot, canonical JSON, no var_to_bytes):
##   towns   settlement id (as text) -> {day (it was opened), crisis, quest (the director's quest id), matter (the town's), n (the
##           matters begun there before), heard (somebody has told him), took (he has taken it up), open}
## Whether a town has a trouble is never saved: it is read from the live Chronicle.

const SUB_NAME := "entering"
const META := &"entering_log"
const SCHEMA_VERSION := 1

var _slots: Dictionary = {}


static func register(session: Object) -> EnteringLog:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return null
	zzt = LoadTrace.zz(zzt, "entering_log.gd register:19")
	var cur: EnteringLog = session.get_meta(META) as EnteringLog if session.has_meta(META) else null
	zzt = LoadTrace.zz(zzt, "entering_log.gd register:20")
	if cur == null:
		cur = EnteringLog.new()
		session.set_meta(META, cur)
	zzt = LoadTrace.zz(zzt, "entering_log.gd register:23")
	var gs: Variant = session.get(&"game_session")
	zzt = LoadTrace.zz(zzt, "entering_log.gd register:24")
	if gs is Object and gs != null and (gs as Object).call(&"get_subsystem", SUB_NAME) != cur:
		(gs as Object).call(&"register_subsystem", SUB_NAME, cur)
	zzt = LoadTrace.zz(zzt, "entering_log.gd register:26")
	return cur


static func of(session: Object) -> EnteringLog:
	var zzt := Time.get_ticks_usec()
	return register(session)


## The slot's towns, to read and to write.
func towns(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not _slots.has(slot):
		_slots[slot] = {}
	zzt = LoadTrace.zz(zzt, "entering_log.gd towns:37")
	return _slots[slot]


## Keeps a new record; past `cap` the oldest closed one goes.
func put(slot: int, sid: int, rec: Dictionary, cap: int) -> void:
	var zzt := Time.get_ticks_usec()
	var ts := towns(slot)
	zzt = LoadTrace.zz(zzt, "entering_log.gd put:43")
	ts[str(sid)] = rec
	zzt = LoadTrace.zz(zzt, "entering_log.gd put:44")
	while ts.size() > maxi(1, cap):
		var old := ""
		for k: String in ts:
			if k != str(sid) and (old == "" or int((ts[k] as Dictionary)["day"]) < int((ts[old] as Dictionary)["day"])):
				old = k
		if old == "":
			return
		ts.erase(old)


## The settlement whose trouble is still open for the slot, 0 when none is.
func open_at(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	for k: String in towns(slot):
		if bool((towns(slot)[k] as Dictionary)["open"]):
			return k.to_int()
	zzt = LoadTrace.zz(zzt, "entering_log.gd open_at:59")
	return 0


## Is this Situation one of the troubles still open here? The director's clock leaves it alone (SituationDensityDirector.keeper): it told a
## town that others had found the boy while the player was on his way with the answer.
func holds(quest_id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	for s: Variant in _slots:
		for rec: Dictionary in (_slots[s] as Dictionary).values():
			if bool(rec["open"]) and String(rec["quest"]) == quest_id:
				return true
	zzt = LoadTrace.zz(zzt, "entering_log.gd holds:69")
	return false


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
	if s < 0:
		return {}
	zzt = LoadTrace.zz(zzt, "entering_log.gd to_dict:93")
	return {"schema_version": SCHEMA_VERSION, "towns": towns(s).duplicate(true)}


func from_dict(s: Variant, d: Variant = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (s is int):
		return {"ok": false, "error": "PLYR.entering needs a slot"}
	zzt = LoadTrace.zz(zzt, "entering_log.gd from_dict:99")
	var si := int(s)
	zzt = LoadTrace.zz(zzt, "entering_log.gd from_dict:100")
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].entering is not a Dictionary" % si}
	zzt = LoadTrace.zz(zzt, "entering_log.gd from_dict:102")
	var dd: Dictionary = d
	zzt = LoadTrace.zz(zzt, "entering_log.gd from_dict:103")
	if dd.is_empty():
		_slots.erase(si)
		return {"ok": true, "error": ""}
	zzt = LoadTrace.zz(zzt, "entering_log.gd from_dict:106")
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION or not (dd.get("towns") is Dictionary):
		return {"ok": false, "error": "PLYR[%d].entering: bad schema" % si}
	zzt = LoadTrace.zz(zzt, "entering_log.gd from_dict:108")
	var out := {}
	zzt = LoadTrace.zz(zzt, "entering_log.gd from_dict:109")
	for k: Variant in (dd["towns"] as Dictionary):
		var v: Variant = (dd["towns"] as Dictionary)[k]
		if not (v is Dictionary) or not String(k).is_valid_int():
			continue
		var r: Dictionary = v
		out[String(k)] = {"day": int(r.get("day", 0)), "crisis": String(r.get("crisis", "")), "quest": String(r.get("quest", "")), "matter": String(r.get("matter", "")),
			"n": maxi(0, int(r.get("n", 0))), "heard": bool(r.get("heard", false)), "took": bool(r.get("took", false)), "open": bool(r.get("open", false))}
	zzt = LoadTrace.zz(zzt, "entering_log.gd from_dict:116")
	_slots[si] = out
	zzt = LoadTrace.zz(zzt, "entering_log.gd from_dict:117")
	return {"ok": true, "error": ""}
