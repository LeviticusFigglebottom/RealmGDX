class_name ValleyWorksSave
extends RefCounted
## Lane DG build: what each player has built piece by piece, saved with the journey: a GameSession subsystem adapter
## `valley_works` in the TRVL chunk (docs/SAVES.md), mixed scope like TRVL's other adapters. Per player slot: the
## pieces (WorksRules records: whole numbers and short names) and the next piece's number. Which pieces make a house
## is never saved: it is judged from what stands (WorksRules.buildings). A save from before has no such section and
## loads with nothing built.
## The live capture is ValleyWorks.capture_slot (set while the valley runs); a load stages what it read until the
## valley's world is ready (ValleyWorks.build).

const SCHEMA_VERSION := 1
const PIECES_MAX := 2000


class Adapter extends RefCounted:
	var capture_slot: Callable = Callable()
	var _slots: Dictionary = {}          # slot -> last captured or loaded record
	var restored: Dictionary = {}        # slot -> record read by the last load, until the valley applies it
	var load_seq := 0                    # bumped by every load (begin_load)

	func save_chunk_tag() -> String:
		return "TRVL"  # l10n: ok (a save's fault, for the log)

	func save_chunk_scope() -> String:
		return "mixed"

	func save_shared_dict() -> Dictionary:
		return {"schema_version": SCHEMA_VERSION}

	func load_shared_dict(d: Variant) -> Dictionary:
		if not (d is Dictionary):
			return {"ok": false, "error": "valley_works shared section is not a Dictionary"}
		return {"ok": true, "error": ""}

	func begin_staged_load() -> void:
		restored.clear()
		_slots.clear()
		load_seq += 1

	func to_dict(slot: int) -> Dictionary:
		if capture_slot.is_valid():
			var cap: Variant = capture_slot.call(slot)
			if cap is Dictionary:
				_slots[slot] = (cap as Dictionary).duplicate(true)
		return (_slots.get(slot, {}) as Dictionary).duplicate(true)

	func from_dict(slot: int, d: Variant) -> Dictionary:
		if not (d is Dictionary):
			return {"ok": false, "error": "valley_works[%d] is not a Dictionary" % slot}
		var dd: Dictionary = d
		if dd.is_empty():
			return {"ok": true, "error": ""}
		var err := ValleyWorksSave.validate(dd)
		if err != "":
			return {"ok": false, "error": "valley_works[%d]: %s" % [slot, err]}
		_slots[slot] = ValleyWorksSave.make_slot(dd["pieces"] as Array, int(dd["next_id"]), ValleyWorksSave.whole_ids(dd.get("alight", []) as Array))
		restored[slot] = (_slots[slot] as Dictionary).duplicate(true)
		return {"ok": true, "error": ""}

	## What the last load read for `slot` ({} when it had nothing), and forgets it.
	func take_restored(slot: int) -> Dictionary:
		var d: Dictionary = restored.get(slot, {})
		restored.erase(slot)
		return d


## A slot's section in its one shape: the pieces by number, every number whole. `alight` (only while a house burns): the
## numbers of the pieces that burn, lit again after the load.
static func make_slot(pieces: Array, next_id: int, alight: Array[int] = []) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_works_save.gd make_slot:71")
	for p_v: Variant in pieces:
		out.append(WorksRules.canonical(p_v as Dictionary))
	zzt = LoadTrace.zz(zzt, "valley_works_save.gd make_slot:73")
	var d := {"schema_version": SCHEMA_VERSION, "next_id": next_id, "pieces": out}
	zzt = LoadTrace.zz(zzt, "valley_works_save.gd make_slot:74")
	if not alight.is_empty():
		d["alight"] = alight
	zzt = LoadTrace.zz(zzt, "valley_works_save.gd make_slot:76")
	return d


static func whole_ids(from: Array) -> Array[int]:
	var zzt := Time.get_ticks_usec()
	var out: Array[int] = []
	zzt = LoadTrace.zz(zzt, "valley_works_save.gd whole_ids:81")
	for v: Variant in from:
		out.append(int(v))
	zzt = LoadTrace.zz(zzt, "valley_works_save.gd whole_ids:83")
	return out


static func validate(d: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	if not WorksRules._whole(d.get("schema_version", -1)) or int(d.get("schema_version", -1)) != SCHEMA_VERSION:
		return "unsupported schema_version"
	zzt = LoadTrace.zz(zzt, "valley_works_save.gd validate:89")
	if not WorksRules._whole(d.get("next_id", -1)) or int(d.get("next_id", -1)) < 1:
		return "next_id must be a whole number >= 1"
	zzt = LoadTrace.zz(zzt, "valley_works_save.gd validate:91")
	var pieces: Variant = d.get("pieces", null)
	zzt = LoadTrace.zz(zzt, "valley_works_save.gd validate:92")
	if not (pieces is Array) or (pieces as Array).size() > PIECES_MAX:
		return "pieces must be a list of at most %d" % PIECES_MAX  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_works_save.gd validate:94")
	var seen := {}
	zzt = LoadTrace.zz(zzt, "valley_works_save.gd validate:95")
	for p_v: Variant in (pieces as Array):
		if not (p_v is Dictionary):
			return "a piece is not a Dictionary"  # l10n: ok (a save's fault, for the log)
		var err := WorksRules.validate(p_v as Dictionary)
		if err != "":
			return err
		var id := int((p_v as Dictionary)["id"])
		if seen.has(id) or id >= int(d["next_id"]):
			return "piece %d is there twice or out of its count" % id  # l10n: ok (a save's fault, for the log)
		seen[id] = true
	zzt = LoadTrace.zz(zzt, "valley_works_save.gd validate:105")
	var alight: Variant = d.get("alight", [])
	zzt = LoadTrace.zz(zzt, "valley_works_save.gd validate:106")
	if not (alight is Array) or (alight as Array).size() > PIECES_MAX:
		return "alight must be a list"  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_works_save.gd validate:108")
	for a_v: Variant in (alight as Array):
		if not WorksRules._whole(a_v) or not seen.has(int(a_v)):
			return "alight names a piece that is not there"  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_works_save.gd validate:111")
	return ""


# ------------------------------------------------------------------ ValleySession hooks

## ValleySession._register_session_subsystems: one adapter per session, kept on its meta.
static func register(session: Object) -> void:
	var zzt := Time.get_ticks_usec()
	session.get(&"game_session").call(&"register_subsystem", "valley_works", adapter_of(session))


static func adapter_of(session: Object) -> Adapter:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_works_save.gd adapter_of:124")
	var have: Variant = session.get_meta(&"dg_works_save") if session.has_meta(&"dg_works_save") else null
	zzt = LoadTrace.zz(zzt, "valley_works_save.gd adapter_of:125")
	if have is Adapter:
		return have as Adapter
	zzt = LoadTrace.zz(zzt, "valley_works_save.gd adapter_of:127")
	var a := Adapter.new()
	zzt = LoadTrace.zz(zzt, "valley_works_save.gd adapter_of:128")
	session.set_meta(&"dg_works_save", a)
	zzt = LoadTrace.zz(zzt, "valley_works_save.gd adapter_of:129")
	return a


## ValleySession.load_valley, before anything is read.
static func begin_load(session: Object) -> void:
	var zzt := Time.get_ticks_usec()
	var a := adapter_of(session)
	zzt = LoadTrace.zz(zzt, "valley_works_save.gd begin_load:135")
	if a != null:
		a.begin_staged_load()
