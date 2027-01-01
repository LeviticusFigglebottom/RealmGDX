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
##   fled     sid -> {road, t, s, heading}: a party running back the way it came (the model's saved delta); from a beast also {mps, beast, id, way,
##            v, lost, door}, and once it has come back {turn}
##   den      optional, cloud W (RoadDen): the last cart beasts stopped by the home town, where it lies, and how far he is with it
## Nothing else of a party is saved: where it is follows from the valley time and the world (RoadParties).
## Per player slot; the object lives on the session (meta), so a scene rebuild keeps it. No player singletons.

const SUB_NAME := "road_life"
const META := &"road_life_log"
const SCHEMA_VERSION := 1
const DID_CAP := 8

var _slots: Dictionary = {}


static func register(session: Object) -> RoadLifeLog:
	if session == null:
		return null
	var cur: RoadLifeLog = session.get_meta(META) as RoadLifeLog if session.has_meta(META) else null
	if cur == null:
		cur = RoadLifeLog.new()
		session.set_meta(META, cur)
	var gs: Variant = session.get(&"game_session")
	if gs is Object and gs != null and (gs as Object).call(&"get_subsystem", SUB_NAME) != cur:
		(gs as Object).call(&"register_subsystem", SUB_NAME, cur)
	return cur


static func of(session: Object) -> RoadLifeLog:
	return register(session)


static func blank() -> Dictionary:
	return {"met": {}, "dangers": [], "fled": {}}


func slot(s: int) -> Dictionary:
	if not _slots.has(s):
		_slots[s] = blank()
	return _slots[s]


func memory_of(s: int, sid: String) -> Dictionary:
	return (slot(s)["met"] as Dictionary).get(sid, {}) as Dictionary


## Remembers meeting party `p` (a RoadParties record) at valley minute `t`, and what was done (`did`, may be "").
func remember(s: int, p: Dictionary, did: String, t: float, cap: int) -> Dictionary:
	var met: Dictionary = slot(s)["met"]
	var sid := String(p.get("sid", ""))
	var m: Dictionary = met.get(sid, {})
	if m.is_empty():
		var names: Array = p.get("names", []) as Array
		m = {"name": String(names[0]) if not names.is_empty() else "", "kind": String(p.get("kind", "")), "from": String(p.get("from", "")),
			"to": String(p.get("to", "")), "road": String(p.get("road", "")), "first": roundi(t), "last": roundi(t), "times": 0, "did": [],
			"bought": {}, "helped": false, "harmed": false}
		met[sid] = m
		m["times"] = 1
	elif did == "":
		m["times"] = int(m["times"]) + 1
	m["last"] = roundi(t)
	if did != "":
		var dl: Array = m["did"]
		dl.append(did)
		if dl.size() > DID_CAP:
			m["did"] = dl.slice(dl.size() - DID_CAP)
		if did == "help":
			m["helped"] = true
		elif did == "threaten":
			m["harmed"] = true
	if met.size() > cap:
		var oldest := ""
		var ot := INF
		for k: String in met.keys():
			if k != sid and float((met[k] as Dictionary).get("last", 0)) < ot:
				ot = float((met[k] as Dictionary).get("last", 0))
				oldest = k
		met.erase(oldest)
	return m


func note_bought(s: int, sid: String, good: String) -> void:
	var m: Dictionary = (slot(s)["met"] as Dictionary).get(sid, {})
	if m.is_empty():
		return
	var b: Dictionary = m["bought"]
	b[good] = int(b.get(good, 0)) + 1


func add_danger(s: int, rec: Dictionary, cap: int) -> void:
	var dl: Array = slot(s)["dangers"]
	dl.append(rec.duplicate())
	if dl.size() > cap:
		slot(s)["dangers"] = dl.slice(dl.size() - cap)


## [[t, level], ...] for one road (RoadParties' danger input).
func danger_reports(s: int, road: String) -> Array:
	var out: Array = []
	for r_v: Variant in slot(s)["dangers"]:
		var r: Dictionary = r_v
		if String(r.get("road", "")) == road:
			out.append([float(r["t"]), float(r.get("level", 1.0))])
	return out


func set_fled(s: int, sid: String, rec: Dictionary) -> void:
	(slot(s)["fled"] as Dictionary)[sid] = rec.duplicate()


## Drops flights older than `max_age` minutes, or from a valley clock that has since gone back (a load).
func prune(s: int, now: float, max_age: float) -> void:
	var fl: Dictionary = slot(s)["fled"]
	for k: String in fl.keys():
		var t := float((fl[k] as Dictionary).get("t", 0.0))
		if now - t > max_age * (3.0 if (fl[k] as Dictionary).has("turn") else 1.0) or t > now + 5.0:      # one that came back goes on by it till its way is done
			fl.erase(k)


## A save's JSON numbers come back as floats; everything in "den" is whole.
static func whole(d: Dictionary) -> Dictionary:
	var out := {}
	for k: String in d:
		out[k] = whole(d[k]) if d[k] is Dictionary else (int(d[k]) if d[k] is float else d[k])
	return out


# ------------------------------------------------------------------ GameSession subsystem (PLYR, per slot)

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
	var st: Dictionary = _slots[s]
	var out := {"schema_version": SCHEMA_VERSION, "met": (st["met"] as Dictionary).duplicate(true), "dangers": (st["dangers"] as Array).duplicate(true),
		"fled": (st["fled"] as Dictionary).duplicate(true)}
	if not (st.get("den", {}) as Dictionary).is_empty():
		out["den"] = (st["den"] as Dictionary).duplicate(true)
	return out


func from_dict(s: Variant, d: Variant = null) -> Dictionary:
	if not (s is int):
		return {"ok": false, "error": "PLYR.road_life needs a slot"}
	var si := int(s)
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].road_life is not a Dictionary" % si}
	var dd: Dictionary = d
	if dd.is_empty():
		_slots.erase(si)
		return {"ok": true, "error": ""}
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION or not (dd.get("met") is Dictionary) or not (dd.get("dangers") is Array) \
			or not (dd.get("fled") is Dictionary):
		return {"ok": false, "error": "PLYR[%d].road_life: bad schema" % si}
	var met: Dictionary = {}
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
	var dangers: Array = []
	for r: Variant in dd["dangers"]:
		if r is Dictionary:
			dangers.append((r as Dictionary).duplicate())
	var fled: Dictionary = {}
	for k2: Variant in (dd["fled"] as Dictionary).keys():
		if (dd["fled"] as Dictionary)[k2] is Dictionary:
			fled[String(k2)] = ((dd["fled"] as Dictionary)[k2] as Dictionary).duplicate()
	_slots[si] = {"met": met, "dangers": dangers, "fled": fled}
	if dd.get("den") is Dictionary:
		_slots[si]["den"] = whole(dd["den"])
	return {"ok": true, "error": ""}
