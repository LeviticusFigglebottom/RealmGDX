class_name WildEncounterLog
extends RefCounted
## Cloud Y part 1: what each player slot met on the road, and the director's pacing for that slot. Saved as the
## GameSession subsystem `wild_encounters` (PLYR chunk, per slot: to_dict(slot) / from_dict(slot, d)).
##
## Per slot:
##   log      newest last, capped at pacing.log_cap: {id, kind, tick, road, choice, outcome, trace, money_delta,
##            text, species, where ("road" | "travel")}
##   memory   the last pacing.memory kinds met (the director does not draw them again)
##   play_s   seconds this slot has played in the valley (the frames' own time, not the valley clock); recent: kind ->
##            play_s when it was last met. No kind is drawn again within pacing.repeat_window_play_min of play
##            (WildEncounterDirector.barred; docs/cloud/y/ENCOUNTERS.md "an hour of play"). Saves from before these
##            two fields load with play 0 and nothing recent.
##   walked_m metres walked outside Belorgard's streets since the journey began; last_m: at the last encounter
##   last_min game minute of the last encounter; checks: the director's check counter (its RNG key)
##   seq      the next encounter id
## The live encounter itself (bodies on the road) is not saved: a load lets it wander off, which is what an
## encounter left behind does anyway.
## Per player slot; the object lives on the session (meta), so a scene rebuild keeps it. No player singletons.

const SUB_NAME := "wild_encounters"
const META := &"wild_encounter_log"
const SCHEMA_VERSION := 1
const INT_FIELDS := ["id", "tick", "money_delta", "count", "town", "town_m"]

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
	return {"log": [], "memory": [], "walked_m": 0.0, "last_m": 0.0, "last_min": -1.0, "checks": 0, "seq": 1, "play_s": 0.0, "recent": {}}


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


## The slot's play clock runs on by `dt` real seconds (WildEncounters.on_valley_tick, every frame in the valley).
func add_play(s: int, dt: float) -> void:
	if dt > 0.0 and is_finite(dt):
		var st := slot(s)
		st["play_s"] = float(st.get("play_s", 0.0)) + minf(dt, 1.0)      # a hitch or a load counts as one second at most


## Nobody is met on the road before `secs` more seconds of play (a place just found, a town just left). Not saved: it
## lasts a minute at most.
func hold(s: int, secs: float) -> void:
	var st := slot(s)
	st["hold_until_s"] = maxf(float(st.get("hold_until_s", 0.0)), float(st.get("play_s", 0.0)) + secs)


func play_s(s: int) -> float:
	return float(slot(s).get("play_s", 0.0))


## The kinds the director must not draw for the slot now: the short memory and every kind met within the hour of play.
func barred(s: int, pacing: Dictionary) -> Array:
	var st := slot(s)
	return WildEncounterDirector.barred(pacing, st["memory"], st.get("recent", {}), float(st.get("play_s", 0.0)))


## A kind was met (placed or passed in travel): into the short memory, and stamped with the slot's play clock.
func remember(s: int, kind: String, pacing: Dictionary) -> void:
	var st := slot(s)
	if not (st.get("recent") is Dictionary):
		st["recent"] = {}
	(st["recent"] as Dictionary)[kind] = float(st.get("play_s", 0.0))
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
		"last_min": roundi(float(st["last_min"])), "checks": int(st["checks"]), "seq": int(st["seq"]),
		"play_ms": roundi(float(st.get("play_s", 0.0)) * 1000.0), "recent_ms": _recent_ms(st.get("recent", {}))}


static func _recent_ms(r: Variant) -> Dictionary:
	var out: Dictionary = {}
	if r is Dictionary:
		var keys: Array = (r as Dictionary).keys()
		keys.sort()
		for k: Variant in keys:
			out[String(k)] = roundi(float((r as Dictionary)[k]) * 1000.0)
	return out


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
	var recent: Dictionary = {}
	var rm: Variant = dd.get("recent_ms", {})              # absent in saves from before the hour of play: nothing recent
	if rm is Dictionary:
		for k: Variant in (rm as Dictionary).keys():
			recent[String(k)] = float((rm as Dictionary)[k]) / 1000.0
	_slots[si] = {"log": lg, "memory": mem, "walked_m": float(dd.get("walked_mm", 0)) / 1000.0,
		"last_m": float(dd.get("last_mm", 0)) / 1000.0, "last_min": float(dd.get("last_min", -1)),
		"checks": int(dd.get("checks", 0)), "seq": maxi(1, int(dd.get("seq", 1))),
		"play_s": float(dd.get("play_ms", 0)) / 1000.0, "recent": recent}
	return {"ok": true, "error": ""}
