class_name RoadLifeLog
extends RefCounted
## Cloud U part 1: what each player slot knows of the road's people. Saved as the GameSession subsystem `road_life`
## (PLYR chunk, per slot: to_dict(slot) / from_dict(slot, d)).
##
## Per slot:
##   met      sid -> {name, kind, from, to, road, first, last (valley minutes), times, did: [greet|news|way|trade|
##            help|threaten ...] (newest last, capped), bought: {good: n}, helped, harmed}; capped at talk.remember_cap
##            (the oldest by `last` goes first)
##   dangers  [{road, s, x, z, t, level, what}]: where this slot saw travellers flee (the road thins there until it
##            fades); capped at talk.danger_cap
##   fled     sid -> {road, t, s, heading}: a party running back the way it came (the model's saved delta)
## Nothing else of a party is saved: where it is follows from the valley time and the world (RoadParties).
## Per player slot; the object lives on the session (meta), so a scene rebuild keeps it. No player singletons.

const SUB_NAME := "road_life"
const META := &"road_life_log"
const SCHEMA_VERSION := 1
const DID_CAP := 8

var _slots: Dictionary = {}


static func register(session: Object) -> RoadLifeLog:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return null
	zzt = LoadTrace.zz(zzt, "road_life_log.gd register:27")
	var cur: RoadLifeLog = session.get_meta(META) as RoadLifeLog if session.has_meta(META) else null
	zzt = LoadTrace.zz(zzt, "road_life_log.gd register:28")
	if cur == null:
		cur = RoadLifeLog.new()
		session.set_meta(META, cur)
	zzt = LoadTrace.zz(zzt, "road_life_log.gd register:31")
	var gs: Variant = session.get(&"game_session")
	zzt = LoadTrace.zz(zzt, "road_life_log.gd register:32")
	if gs is Object and gs != null and (gs as Object).call(&"get_subsystem", SUB_NAME) != cur:
		(gs as Object).call(&"register_subsystem", SUB_NAME, cur)
	zzt = LoadTrace.zz(zzt, "road_life_log.gd register:34")
	return cur


static func of(session: Object) -> RoadLifeLog:
	var zzt := Time.get_ticks_usec()
	return register(session)


static func blank() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"met": {}, "dangers": [], "fled": {}}


func slot(s: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not _slots.has(s):
		_slots[s] = blank()
	zzt = LoadTrace.zz(zzt, "road_life_log.gd slot:48")
	return _slots[s]


func memory_of(s: int, sid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (slot(s)["met"] as Dictionary).get(sid, {}) as Dictionary


## Remembers meeting party `p` (a RoadParties record) at valley minute `t`, and what was done (`did`, may be "").
func remember(s: int, p: Dictionary, did: String, t: float, cap: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var met: Dictionary = slot(s)["met"]
	zzt = LoadTrace.zz(zzt, "road_life_log.gd remember:58")
	var sid := String(p.get("sid", ""))
	zzt = LoadTrace.zz(zzt, "road_life_log.gd remember:59")
	var m: Dictionary = met.get(sid, {})
	zzt = LoadTrace.zz(zzt, "road_life_log.gd remember:60")
	if m.is_empty():
		var names: Array = p.get("names", []) as Array
		m = {"name": String(names[0]) if not names.is_empty() else "", "kind": String(p.get("kind", "")), "from": String(p.get("from", "")),
			"to": String(p.get("to", "")), "road": String(p.get("road", "")), "first": roundi(t), "last": roundi(t), "times": 0, "did": [],
			"bought": {}, "helped": false, "harmed": false}
		met[sid] = m
		m["times"] = 1
	elif did == "":
		m["times"] = int(m["times"]) + 1
	zzt = LoadTrace.zz(zzt, "road_life_log.gd remember:69")
	m["last"] = roundi(t)
	zzt = LoadTrace.zz(zzt, "road_life_log.gd remember:70")
	if did != "":
		var dl: Array = m["did"]
		dl.append(did)
		if dl.size() > DID_CAP:
			m["did"] = dl.slice(dl.size() - DID_CAP)
		if did == "help":
			m["helped"] = true
		elif did == "threaten":
			m["harmed"] = true
	zzt = LoadTrace.zz(zzt, "road_life_log.gd remember:79")
	if met.size() > cap:
		var oldest := ""
		var ot := INF
		for k: String in met.keys():
			if k != sid and float((met[k] as Dictionary).get("last", 0)) < ot:
				ot = float((met[k] as Dictionary).get("last", 0))
				oldest = k
		met.erase(oldest)
	zzt = LoadTrace.zz(zzt, "road_life_log.gd remember:87")
	return m


func note_bought(s: int, sid: String, good: String) -> void:
	var zzt := Time.get_ticks_usec()
	var m: Dictionary = (slot(s)["met"] as Dictionary).get(sid, {})
	zzt = LoadTrace.zz(zzt, "road_life_log.gd note_bought:92")
	if m.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "road_life_log.gd note_bought:94")
	var b: Dictionary = m["bought"]
	zzt = LoadTrace.zz(zzt, "road_life_log.gd note_bought:95")
	b[good] = int(b.get(good, 0)) + 1


func add_danger(s: int, rec: Dictionary, cap: int) -> void:
	var zzt := Time.get_ticks_usec()
	var dl: Array = slot(s)["dangers"]
	zzt = LoadTrace.zz(zzt, "road_life_log.gd add_danger:100")
	dl.append(rec.duplicate())
	zzt = LoadTrace.zz(zzt, "road_life_log.gd add_danger:101")
	if dl.size() > cap:
		slot(s)["dangers"] = dl.slice(dl.size() - cap)


## [[t, level], ...] for one road (RoadParties' danger input).
func danger_reports(s: int, road: String) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "road_life_log.gd danger_reports:108")
	for r_v: Variant in slot(s)["dangers"]:
		var r: Dictionary = r_v
		if String(r.get("road", "")) == road:
			out.append([float(r["t"]), float(r.get("level", 1.0))])
	zzt = LoadTrace.zz(zzt, "road_life_log.gd danger_reports:112")
	return out


func set_fled(s: int, sid: String, rec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	(slot(s)["fled"] as Dictionary)[sid] = rec.duplicate()


## Drops flights older than `max_age` minutes, or from a valley clock that has since gone back (a load).
func prune(s: int, now: float, max_age: float) -> void:
	var zzt := Time.get_ticks_usec()
	var fl: Dictionary = slot(s)["fled"]
	zzt = LoadTrace.zz(zzt, "road_life_log.gd prune:122")
	for k: String in fl.keys():
		var t := float((fl[k] as Dictionary).get("t", 0.0))
		if now - t > max_age or t > now + 5.0:
			fl.erase(k)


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
	zzt = LoadTrace.zz(zzt, "road_life_log.gd to_dict:149")
	var st: Dictionary = _slots[s]
	zzt = LoadTrace.zz(zzt, "road_life_log.gd to_dict:150")
	return {"schema_version": SCHEMA_VERSION, "met": (st["met"] as Dictionary).duplicate(true), "dangers": (st["dangers"] as Array).duplicate(true),
		"fled": (st["fled"] as Dictionary).duplicate(true)}


func from_dict(s: Variant, d: Variant = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (s is int):
		return {"ok": false, "error": "PLYR.road_life needs a slot"}
	zzt = LoadTrace.zz(zzt, "road_life_log.gd from_dict:157")
	var si := int(s)
	zzt = LoadTrace.zz(zzt, "road_life_log.gd from_dict:158")
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].road_life is not a Dictionary" % si}
	zzt = LoadTrace.zz(zzt, "road_life_log.gd from_dict:160")
	var dd: Dictionary = d
	zzt = LoadTrace.zz(zzt, "road_life_log.gd from_dict:161")
	if dd.is_empty():
		_slots.erase(si)
		return {"ok": true, "error": ""}
	zzt = LoadTrace.zz(zzt, "road_life_log.gd from_dict:164")
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION or not (dd.get("met") is Dictionary) or not (dd.get("dangers") is Array) \
			or not (dd.get("fled") is Dictionary):
		return {"ok": false, "error": "PLYR[%d].road_life: bad schema" % si}
	zzt = LoadTrace.zz(zzt, "road_life_log.gd from_dict:167")
	var met: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "road_life_log.gd from_dict:168")
	for k: Variant in (dd["met"] as Dictionary).keys():
		var m_v: Variant = (dd["met"] as Dictionary)[k]
		if not (m_v is Dictionary):
			continue
		var m: Dictionary = (m_v as Dictionary).duplicate(true)
		for f: String in ["first", "last", "times"]:
			m[f] = int(m.get(f, 0))       # a save's JSON numbers come back as floats
		var b: Dictionary = {}
		for g: Variant in (m.get("bought", {}) as Dictionary).keys():
			b[String(g)] = int((m["bought"] as Dictionary)[g])
		m["bought"] = b
		m["did"] = (m.get("did", []) as Array).map(func(x: Variant) -> String: return String(x))
		m["helped"] = bool(m.get("helped", false))
		m["harmed"] = bool(m.get("harmed", false))
		met[String(k)] = m
	zzt = LoadTrace.zz(zzt, "road_life_log.gd from_dict:183")
	var dangers: Array = []
	zzt = LoadTrace.zz(zzt, "road_life_log.gd from_dict:184")
	for r: Variant in dd["dangers"]:
		if r is Dictionary:
			dangers.append((r as Dictionary).duplicate())
	zzt = LoadTrace.zz(zzt, "road_life_log.gd from_dict:187")
	var fled: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "road_life_log.gd from_dict:188")
	for k2: Variant in (dd["fled"] as Dictionary).keys():
		if (dd["fled"] as Dictionary)[k2] is Dictionary:
			fled[String(k2)] = ((dd["fled"] as Dictionary)[k2] as Dictionary).duplicate()
	zzt = LoadTrace.zz(zzt, "road_life_log.gd from_dict:191")
	_slots[si] = {"met": met, "dangers": dangers, "fled": fled}
	zzt = LoadTrace.zz(zzt, "road_life_log.gd from_dict:192")
	return {"ok": true, "error": ""}
