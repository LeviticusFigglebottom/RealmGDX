class_name EarthWaysSave
extends RefCounted
## Lane DG, the ways digging matters: what is remembered of them (a GameSession subsystem, `earth_ways`, in the TRVL
## chunk, mixed scope, as `valley_siege` is). Whole numbers and words only. The holes themselves are ValleyEarth's; here
## is what became of them.
##   shared: {schema_version, cell {found, found_tick, paved}, siege {since, sid, down, raided, relieved},
##            dead {state, by, tick}, mounds {id: {state, by, cp}}, hoard {spells, taken},
##            old_cellar {made, found, taken, by}}
##   slot:   {schema_version, seq, spoon, no_pick, gone {tick}, curse {left, day, id}, clue,
##            caches [{id, x, y, z (cells), cp, goods, tick, room (1: in a cellar), fish (of the meat, fresh catch)}]}

const SUB_NAME := "earth_ways"
const SCHEMA_VERSION := 1
const META := &"earth_ways_state"


class State extends RefCounted:
	var shared: Dictionary = {}
	var slots: Dictionary = {}
	var load_seq := 0

	func save_chunk_tag() -> String:
		return "TRVL"  # l10n: ok (a save's fault, for the log)

	func save_chunk_scope() -> String:
		return "mixed"

	func save_shared_dict() -> Dictionary:
		var out := shared.duplicate(true)
		out["schema_version"] = SCHEMA_VERSION
		return out

	func load_shared_dict(d: Variant) -> Dictionary:
		if not (d is Dictionary):
			return {"ok": false, "error": "earth_ways shared section is not a Dictionary"}
		if int((d as Dictionary).get("schema_version", SCHEMA_VERSION)) != SCHEMA_VERSION:
			return {"ok": false, "error": "earth_ways shared section: unsupported"}
		shared = EarthWaysSave.whole(d) as Dictionary
		shared.erase("schema_version")
		return {"ok": true, "error": ""}

	func to_dict(slot: int) -> Dictionary:
		var out := (slots.get(slot, {}) as Dictionary).duplicate(true)
		if not out.is_empty():
			out["schema_version"] = SCHEMA_VERSION
		return out

	func from_dict(slot: int, d: Variant) -> Dictionary:
		if not (d is Dictionary):
			return {"ok": false, "error": "earth_ways[%d] is not a Dictionary" % slot}
		if (d as Dictionary).is_empty():
			slots.erase(slot)
			return {"ok": true, "error": ""}
		if int((d as Dictionary).get("schema_version", 0)) != SCHEMA_VERSION:
			return {"ok": false, "error": "earth_ways[%d]: unsupported" % slot}
		var s := EarthWaysSave.whole(d) as Dictionary
		s.erase("schema_version")
		slots[slot] = s
		return {"ok": true, "error": ""}

	## A save from before this lane has no section: what the last journey left must not stay.
	func begin_staged_load() -> void:
		shared = {}
		slots = {}
		load_seq += 1

	func on_leave_slot(slot: int) -> void:
		slots.erase(slot)

	func part(key: String) -> Dictionary:
		if not (shared.get(key) is Dictionary):
			shared[key] = {}
		return shared[key]

	func of_slot(s: int) -> Dictionary:
		if not slots.has(s):
			slots[s] = {}
		return slots[s]


## JSON gives every number back as a float: whole ones become ints again, everywhere below `v`.
static func whole(v: Variant) -> Variant:
	var zzt := Time.get_ticks_usec()
	if v is float:
		var f: float = v
		return int(f) if is_finite(f) and f == floorf(f) else f
	zzt = LoadTrace.zz(zzt, "earth_ways_save.gd whole:86")
	if v is Array:
		var a: Array = []
		for x: Variant in (v as Array):
			a.append(whole(x))
		return a
	zzt = LoadTrace.zz(zzt, "earth_ways_save.gd whole:91")
	if v is Dictionary:
		var d := {}
		for k: Variant in (v as Dictionary):
			d[String(k)] = whole((v as Dictionary)[k])
		return d
	zzt = LoadTrace.zz(zzt, "earth_ways_save.gd whole:96")
	return v


static func state_of(session: Object) -> State:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return null
	zzt = LoadTrace.zz(zzt, "earth_ways_save.gd state_of:102")
	if session.has_meta(META):
		var v: Variant = session.get_meta(META)
		if v is State:
			return v as State
	zzt = LoadTrace.zz(zzt, "earth_ways_save.gd state_of:106")
	var st := State.new()
	zzt = LoadTrace.zz(zzt, "earth_ways_save.gd state_of:107")
	session.set_meta(META, st)
	zzt = LoadTrace.zz(zzt, "earth_ways_save.gd state_of:108")
	return st


## ValleySession._register_session_subsystems (one line).
static func register(session: Object) -> void:
	var zzt := Time.get_ticks_usec()
	var gs: Variant = session.get(&"game_session")
	zzt = LoadTrace.zz(zzt, "earth_ways_save.gd register:114")
	if gs != null:
		(gs as Object).call(&"register_subsystem", SUB_NAME, state_of(session))
