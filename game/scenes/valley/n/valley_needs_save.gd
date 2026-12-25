class_name ValleyNeedsSave
extends RefCounted
## Lane N needs: the valley's needs layer saved with the journey: a GameSession subsystem adapter, `valley_needs`,
## in the TRVL chunk (mixed scope, like valley_mounts). The shared section carries Belorgard's outbreak
## (NeedsOutbreak.to_dict) once a `player.needs = full` journey has planned one; otherwise only the schema version.
## The player's own hunger, thirst, fatigue, warmth and diseases are not here: they are FullNeedsDiseaseSim state and
## already travel in LivelihoodsSession's export (TRVL valley_state.livelihoods_json).
## The live capture is ValleyNeeds.capture_shared; a load stages what it read until the valley's world is ready
## (ValleyNeeds.build, from ValleyEconomyBinding.after_world_ready).

const SCHEMA_VERSION := 1


class Adapter extends RefCounted:
	var capture_shared: Callable = Callable()
	var _shared: Dictionary = {}
	var restored_shared: Dictionary = {}
	var load_seq := 0

	func save_chunk_tag() -> String:
		return "TRVL"

	func save_chunk_scope() -> String:
		return "mixed"

	func save_shared_dict() -> Dictionary:
		if capture_shared.is_valid():
			var cap: Variant = capture_shared.call()
			if cap is Dictionary:
				_shared = (cap as Dictionary).duplicate(true)
		var out := {"schema_version": SCHEMA_VERSION}
		if not _shared.is_empty():
			out["outbreak"] = _shared.duplicate(true)
		return out

	func load_shared_dict(d: Variant) -> Dictionary:
		if not (d is Dictionary):
			return {"ok": false, "error": "valley_needs shared section is not a Dictionary"}
		var dd: Dictionary = d
		if dd.has("outbreak"):
			if not (dd["outbreak"] is Dictionary):
				return {"ok": false, "error": "valley_needs.outbreak is not a Dictionary"}
			var err := NeedsOutbreak.validate(dd["outbreak"] as Dictionary)
			if err != "":
				return {"ok": false, "error": "valley_needs.outbreak: " + err}
			_shared = (dd["outbreak"] as Dictionary).duplicate(true)
			restored_shared = _shared.duplicate(true)
		return {"ok": true, "error": ""}

	func begin_staged_load() -> void:
		restored_shared.clear()
		_shared.clear()
		load_seq += 1

	func to_dict(_slot: int) -> Dictionary:
		return {}

	func from_dict(slot: int, d: Variant) -> Dictionary:
		if not (d is Dictionary):
			return {"ok": false, "error": "valley_needs[%d] is not a Dictionary" % slot}
		return {"ok": true, "error": ""}

	## What the last load read ({} when nothing), and forgets it.
	func take_restored() -> Dictionary:
		var d := restored_shared.duplicate(true)
		restored_shared.clear()
		return d


# ------------------------------------------------------------------ ValleySession hooks

## ValleySession._register_session_subsystems: one adapter per session, kept on its meta.
static func register(session: Object) -> void:
	var zzt := Time.get_ticks_usec()
	session.get(&"game_session").call(&"register_subsystem", "valley_needs", adapter_of(session))


static func adapter_of(session: Object) -> Adapter:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_needs_save.gd adapter_of:80")
	var have: Variant = session.get_meta(&"lane_n_needs_save") if session.has_meta(&"lane_n_needs_save") else null
	zzt = LoadTrace.zz(zzt, "valley_needs_save.gd adapter_of:81")
	if have is Adapter:
		return have as Adapter
	zzt = LoadTrace.zz(zzt, "valley_needs_save.gd adapter_of:83")
	var a := Adapter.new()
	zzt = LoadTrace.zz(zzt, "valley_needs_save.gd adapter_of:84")
	session.set_meta(&"lane_n_needs_save", a)
	zzt = LoadTrace.zz(zzt, "valley_needs_save.gd adapter_of:85")
	return a


## ValleySession.load_valley, before anything is read.
static func begin_load(session: Object) -> void:
	var zzt := Time.get_ticks_usec()
	var a := adapter_of(session)
	zzt = LoadTrace.zz(zzt, "valley_needs_save.gd begin_load:91")
	if a != null:
		a.begin_staged_load()
