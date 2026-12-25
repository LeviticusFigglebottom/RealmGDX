class_name ValleyEarthSave
extends RefCounted
## Lane DG: the changed ground saved with the journey (docs/SAVES.md). A GameSession subsystem adapter, `valley_earth`,
## in the ECON chunk, mixed scope: the ground is one for all (shared), the hand is the slot's.
##   shared:   EarthLedger.to_dict (format, plots), written only once a cell was changed
##   per slot: {schema_version, spoil, part {good: cells towards the next measure}, minutes}
## Live capture through ValleyEarth; a load stages what it read until the valley's world stands (ValleyEarth.build).

const SCHEMA_VERSION := 1


class Adapter extends RefCounted:
	var capture_shared := Callable()
	var capture_slot := Callable()
	var _shared := {}
	var _slots := {}
	var restored := {}
	var restored_slots := {}

	func save_chunk_tag() -> String:
		return "ECON"  # l10n: ok (a save's fault, for the log)

	func save_chunk_scope() -> String:
		return "mixed"

	func save_shared_dict() -> Dictionary:
		if capture_shared.is_valid():
			_shared = capture_shared.call()
		return _shared.duplicate(true)

	func load_shared_dict(d: Variant) -> Dictionary:
		if not (d is Dictionary):
			return {"ok": false, "error": "valley_earth shared section is not a Dictionary"}
		if (d as Dictionary).is_empty():
			return {"ok": true, "error": ""}
		var err := EarthLedger.new().from_dict(d)
		if err != "":
			return {"ok": false, "error": "valley_earth: %s" % err}
		_shared = (d as Dictionary).duplicate(true)
		restored = _shared.duplicate(true)
		return {"ok": true, "error": ""}

	func begin_staged_load() -> void:
		restored = {}
		restored_slots = {}
		_shared = {}
		_slots = {}
		capture_shared = Callable()
		capture_slot = Callable()

	func to_dict(slot: int) -> Dictionary:
		if capture_slot.is_valid():
			_slots[slot] = capture_slot.call(slot)
		return (_slots.get(slot, {}) as Dictionary).duplicate(true)

	func from_dict(slot: int, d: Variant) -> Dictionary:
		if not (d is Dictionary):
			return {"ok": false, "error": "valley_earth[%d] is not a Dictionary" % slot}
		if not (d as Dictionary).is_empty() and int((d as Dictionary).get("schema_version", 0)) != SCHEMA_VERSION:
			return {"ok": false, "error": "valley_earth[%d]: unknown version" % slot}
		_slots[slot] = (d as Dictionary).duplicate(true)
		restored_slots[slot] = _slots[slot].duplicate(true)
		return {"ok": true, "error": ""}


static func adapter(session: Object) -> Adapter:
	var zzt := Time.get_ticks_usec()
	return session.get_meta(&"valley_earth_save") as Adapter if session != null and session.has_meta(&"valley_earth_save") else null


static func register(session: ValleySession) -> void:
	var zzt := Time.get_ticks_usec()
	var a := Adapter.new()
	zzt = LoadTrace.zz(zzt, "valley_earth_save.gd register:72")
	session.set_meta(&"valley_earth_save", a)
	zzt = LoadTrace.zz(zzt, "valley_earth_save.gd register:73")
	session.game_session.register_subsystem("valley_earth", a)


static func begin_load(session: Object) -> void:
	var zzt := Time.get_ticks_usec()
	var a := adapter(session)
	zzt = LoadTrace.zz(zzt, "valley_earth_save.gd begin_load:78")
	if a != null:
		a.begin_staged_load()


static func take_restored(session: Object) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var a := adapter(session)
	zzt = LoadTrace.zz(zzt, "valley_earth_save.gd take_restored:84")
	if a == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_earth_save.gd take_restored:86")
	var d := a.restored if not a.restored.is_empty() else a._shared
	zzt = LoadTrace.zz(zzt, "valley_earth_save.gd take_restored:87")
	a.restored = {}
	zzt = LoadTrace.zz(zzt, "valley_earth_save.gd take_restored:88")
	return d


static func take_slot(session: Object, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var a := adapter(session)
	zzt = LoadTrace.zz(zzt, "valley_earth_save.gd take_slot:93")
	return (a._slots.get(slot, {}) as Dictionary) if a != null else {}
