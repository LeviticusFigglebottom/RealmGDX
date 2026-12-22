class_name WildEncounterLog
extends RefCounted
## Cloud Y part 1: what each player slot met on the road, and the director's pacing for that slot. Saved as the
## GameSession subsystem `wild_encounters` (PLYR chunk, per slot: to_dict(slot) / from_dict(slot, d)).
##
## Per slot:
##   log      newest last, capped at pacing.log_cap: {id, kind, tick, road, choice, outcome, trace, money_delta,
##            text, species, where ("road" | "travel")}
##   memory   the last pacing.memory kinds met (the director does not draw them again)
##   walked_m metres walked outside Belorgard's streets since the journey began; last_m: at the last encounter
##   last_min game minute of the last encounter; checks: the director's check counter (its RNG key)
##   seq      the next encounter id
## The live encounter itself (bodies on the road) is not saved: a load lets it wander off, which is what an
## encounter left behind does anyway.
## Per player slot; the object lives on the session (meta), so a scene rebuild keeps it. No player singletons.

const SUB_NAME := "wild_encounters"
const META := &"wild_encounter_log"
const SCHEMA_VERSION := 1
const INT_FIELDS := ["id", "tick", "money_delta", "count"]

var _slots: Dictionary = {}     # slot -> Dictionary (see above)


## The session's log, created and registered with its GameSession on first use (and again after a rebuilt
## GameSession). ValleySession._register_session_subsystems calls this so a fresh session can load it.
static func register(session: Object) -> WildEncounterLog:
	if session == null:
		return null
	var cur: WildEncounterLog = session.get_meta(META) as WildEncounterLog if session.has_meta(META) else null
	if cur == null:
		cur = WildEncounterLog.new()
		session.set_meta(META, cur)
	var gs: Variant = session.get(&"game_session")
	if gs is Object and gs != null and (gs as Object).call(&"get_subsystem", SUB_NAME) != cur:
		(gs as Object).call(&"register_subsystem", SUB_NAME, cur)
	return cur


static func of(session: Object) -> WildEncounterLog:
	return register(session)


static func blank() -> Dictionary:
	return {"log": [], "memory": [], "walked_m": 0.0, "last_m": 0.0, "last_min": -1.0, "checks": 0, "seq": 1}


func slot(s: int) -> Dictionary:
	if not _slots.has(s):
		_slots[s] = blank()
	return _slots[s]


func has_slot(s: int) -> bool:
	return _slots.has(s)


## Records one finished encounter: the log, the memory, the stretch restarts.
func record(s: int, entry: Dictionary, pacing: Dictionary) -> void:
	var st := slot(s)
	var lg: Array = st["log"]
	lg.append(entry.duplicate(true))
	var cap := int(pacing.get("log_cap", 48))
	if lg.size() > cap:
		st["log"] = lg.slice(lg.size() - cap)


## A kind was met (placed or passed in travel): into the short memory.
func remember(s: int, kind: String, pacing: Dictionary) -> void:
	var st := slot(s)
	var mem: Array = st["memory"]
	mem.append(kind)
	var n := maxi(1, int(pacing.get("memory", 4)))
	if mem.size() > n:
		st["memory"] = mem.slice(mem.size() - n)


## {trace: count} over the slot's last `window` encounters.
func traces(s: int, window: int) -> Dictionary:
	var out: Dictionary = {}
	var lg: Array = slot(s)["log"]
	for e: Variant in lg.slice(maxi(0, lg.size() - window)):
		var t := String((e as Dictionary).get("trace", ""))
		if t != "":
			out[t] = int(out.get(t, 0)) + 1
	return out


func entries(s: int) -> Array:
	return (slot(s)["log"] as Array).duplicate(true)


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
	return {"schema_version": SCHEMA_VERSION, "log": (st["log"] as Array).duplicate(true), "memory": (st["memory"] as Array).duplicate(),
		"walked_mm": roundi(float(st["walked_m"]) * 1000.0), "last_mm": roundi(float(st["last_m"]) * 1000.0),
		"last_min": roundi(float(st["last_min"])), "checks": int(st["checks"]), "seq": int(st["seq"])}


func from_dict(s: Variant, d: Variant = null) -> Dictionary:
	if not (s is int):
		return {"ok": false, "error": "PLYR.wild_encounters needs a slot"}
	var si := int(s)
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].wild_encounters is not a Dictionary" % si}
	var dd: Dictionary = d
	if dd.is_empty():
		_slots.erase(si)
		return {"ok": true, "error": ""}
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION or not (dd.get("log") is Array) or not (dd.get("memory") is Array):
		return {"ok": false, "error": "PLYR[%d].wild_encounters: bad schema" % si}
	var mem: Array = []
	for k: Variant in dd["memory"]:
		mem.append(String(k))
	var lg: Array = []
	for e: Variant in dd["log"]:
		if e is Dictionary:
			var row: Dictionary = (e as Dictionary).duplicate(true)
			for k: String in INT_FIELDS:
				if row.has(k):
					row[k] = int(row[k])         # a save's JSON numbers come back as floats
			lg.append(row)
	_slots[si] = {"log": lg, "memory": mem, "walked_m": float(dd.get("walked_mm", 0)) / 1000.0,
		"last_m": float(dd.get("last_mm", 0)) / 1000.0, "last_min": float(dd.get("last_min", -1)),
		"checks": int(dd.get("checks", 0)), "seq": maxi(1, int(dd.get("seq", 1)))}
	return {"ok": true, "error": ""}
