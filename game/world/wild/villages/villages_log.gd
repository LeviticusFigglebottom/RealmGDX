class_name VillagesLog
extends RefCounted
## Cloud Y (docs/cloud/y/VILLAGES.md): what each player slot did in the towns away from home. The GameSession subsystem
## `villages` (PLYR chunk, per slot, canonical JSON, no var_to_bytes):
##   towns   settlement id (as text) -> {met, regard (-5..5), trouble, choice (the last answered), day (when), told (its
##           end was told), done (troubles answered)}
## Which trouble a town has is not saved: it follows from the live Chronicle and `done`.

const SUB_NAME := "villages"
const META := &"villages_log"
const SCHEMA_VERSION := 1
const REGARD_MAX := 5

var _slots: Dictionary = {}


static func register(session: Object) -> VillagesLog:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return null
	zzt = LoadTrace.zz(zzt, "villages_log.gd register:20")
	var cur: VillagesLog = session.get_meta(META) as VillagesLog if session.has_meta(META) else null
	zzt = LoadTrace.zz(zzt, "villages_log.gd register:21")
	if cur == null:
		cur = VillagesLog.new()
		session.set_meta(META, cur)
	zzt = LoadTrace.zz(zzt, "villages_log.gd register:24")
	var gs: Variant = session.get(&"game_session")
	zzt = LoadTrace.zz(zzt, "villages_log.gd register:25")
	if gs is Object and gs != null and (gs as Object).call(&"get_subsystem", SUB_NAME) != cur:
		(gs as Object).call(&"register_subsystem", SUB_NAME, cur)
	zzt = LoadTrace.zz(zzt, "villages_log.gd register:27")
	return cur


static func of(session: Object) -> VillagesLog:
	var zzt := Time.get_ticks_usec()
	return register(session)


static func blank() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"met": false, "regard": 0, "trouble": "", "choice": "", "day": -1, "told": true, "done": 0}


func town(slot: int, sid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not _slots.has(slot):
		_slots[slot] = {}
	zzt = LoadTrace.zz(zzt, "villages_log.gd town:41")
	var ts: Dictionary = _slots[slot]
	zzt = LoadTrace.zz(zzt, "villages_log.gd town:42")
	if not ts.has(str(sid)):
		ts[str(sid)] = blank()
	zzt = LoadTrace.zz(zzt, "villages_log.gd town:44")
	return ts[str(sid)]


## A trouble answered: kept until the next one.
func answer(slot: int, sid: int, trouble: String, choice: String, day: int, regard: int) -> void:
	var zzt := Time.get_ticks_usec()
	var t := town(slot, sid)
	zzt = LoadTrace.zz(zzt, "villages_log.gd answer:50")
	t["trouble"] = trouble
	zzt = LoadTrace.zz(zzt, "villages_log.gd answer:51")
	t["choice"] = choice
	zzt = LoadTrace.zz(zzt, "villages_log.gd answer:52")
	t["day"] = day
	zzt = LoadTrace.zz(zzt, "villages_log.gd answer:53")
	t["told"] = false
	zzt = LoadTrace.zz(zzt, "villages_log.gd answer:54")
	t["done"] = int(t["done"]) + 1
	zzt = LoadTrace.zz(zzt, "villages_log.gd answer:55")
	t["regard"] = clampi(int(t["regard"]) + regard, -REGARD_MAX, REGARD_MAX)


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
	zzt = LoadTrace.zz(zzt, "villages_log.gd to_dict:79")
	return {"schema_version": SCHEMA_VERSION, "towns": (_slots.get(s, {}) as Dictionary).duplicate(true)}


func from_dict(s: Variant, d: Variant = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (s is int):
		return {"ok": false, "error": "PLYR.villages needs a slot"}
	zzt = LoadTrace.zz(zzt, "villages_log.gd from_dict:85")
	var si := int(s)
	zzt = LoadTrace.zz(zzt, "villages_log.gd from_dict:86")
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].villages is not a Dictionary" % si}
	zzt = LoadTrace.zz(zzt, "villages_log.gd from_dict:88")
	var dd: Dictionary = d
	zzt = LoadTrace.zz(zzt, "villages_log.gd from_dict:89")
	if dd.is_empty():
		_slots.erase(si)
		return {"ok": true, "error": ""}
	zzt = LoadTrace.zz(zzt, "villages_log.gd from_dict:92")
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION or not (dd.get("towns") is Dictionary):
		return {"ok": false, "error": "PLYR[%d].villages: bad schema" % si}
	zzt = LoadTrace.zz(zzt, "villages_log.gd from_dict:94")
	var towns := {}
	zzt = LoadTrace.zz(zzt, "villages_log.gd from_dict:95")
	for k: Variant in (dd["towns"] as Dictionary):
		var v: Variant = (dd["towns"] as Dictionary)[k]
		if not (v is Dictionary) or not String(k).is_valid_int():
			continue
		var r: Dictionary = v
		towns[String(k)] = {"met": bool(r.get("met", false)), "regard": clampi(int(r.get("regard", 0)), -REGARD_MAX, REGARD_MAX),
			"trouble": String(r.get("trouble", "")), "choice": String(r.get("choice", "")), "day": int(r.get("day", -1)),
			"told": bool(r.get("told", true)), "done": maxi(0, int(r.get("done", 0)))}
	zzt = LoadTrace.zz(zzt, "villages_log.gd from_dict:103")
	_slots[si] = towns
	zzt = LoadTrace.zz(zzt, "villages_log.gd from_dict:104")
	return {"ok": true, "error": ""}
