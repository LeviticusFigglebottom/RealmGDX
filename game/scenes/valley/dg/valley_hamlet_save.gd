class_name ValleyHamletSave
extends RefCounted
## Lane DG hamlet: what the walked valley remembers of a slot's place, a GameSession subsystem adapter `valley_hamlet`
## in the TRVL chunk (docs/SAVES.md). The place itself (its name, people, store, safety, realm) is a settlement of the
## Chronicle and is saved with it (SIM_CONTRACT 20.19); here are only the hearth's spot in the valley, the town whose
## valley it is, how far the Chronicle's news of it has been told, and the ground rent. Whole numbers only. A save
## without the adapter (from before it) loads as a slot without a place.

const SCHEMA_VERSION := 1
const FIELDS: Array[String] = ["hearth_x_cm", "hearth_z_cm", "town_serial", "seen_event", "rent_tick", "name_rolls",
	"raid_event", "raid_tick", "raid_who",      # a raid still to be met (ValleyHamletRaid); 0 none, and absent in older saves
	"fire_event", "fire_tick", "fire_state", "fire_over", "fire_lost", "fire_homes", "fire_house"]      # a fire (ValleyHamletFire), as the raid
const META := &"lane_dg_hamlet_save"
const SUB_NAME := "valley_hamlet"


class Adapter extends RefCounted:
	var capture_slot: Callable = Callable()
	var _slots: Dictionary = {}          # slot -> last captured or loaded record
	var restored: Dictionary = {}        # slot -> record read by the last load, until the valley applies it
	var load_seq := 0

	func save_chunk_tag() -> String:
		return "TRVL"  # l10n: ok (a save's fault, for the log)

	func save_chunk_scope() -> String:
		return "mixed"

	func save_shared_dict() -> Dictionary:
		return {"schema_version": SCHEMA_VERSION}

	func load_shared_dict(d: Variant) -> Dictionary:
		if not (d is Dictionary):
			return {"ok": false, "error": "valley_hamlet shared section is not a Dictionary"}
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
			return {"ok": false, "error": "valley_hamlet[%d] is not a Dictionary" % slot}
		var dd: Dictionary = d
		if dd.is_empty():
			return {"ok": true, "error": ""}
		var err := ValleyHamletSave.validate(dd)
		if err != "":
			return {"ok": false, "error": "valley_hamlet[%d]: %s" % [slot, err]}
		var rec := ValleyHamletSave.make_slot(dd)
		_slots[slot] = rec.duplicate(true)
		restored[slot] = rec
		return {"ok": true, "error": ""}

	func take_restored(slot: int) -> Dictionary:
		var d: Dictionary = restored.get(slot, {})
		restored.erase(slot)
		return d


## A slot's record in its canonical shape.
static func make_slot(d: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {"schema_version": SCHEMA_VERSION}
	zzt = LoadTrace.zz(zzt, "valley_hamlet_save.gd make_slot:72")
	for k: String in FIELDS:
		out[k] = int(d.get(k, 0))
	zzt = LoadTrace.zz(zzt, "valley_hamlet_save.gd make_slot:74")
	if not (d.get("fallen", []) as Array).is_empty():
		out["fallen"] = ValleyHamletFallen.to_save(d["fallen"])      # the dead of its raids; absent while there are none
	zzt = LoadTrace.zz(zzt, "valley_hamlet_save.gd make_slot:76")
	return out


static func validate(d: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	if int(d.get("schema_version", -1)) != SCHEMA_VERSION:
		return "unsupported schema_version"
	zzt = LoadTrace.zz(zzt, "valley_hamlet_save.gd validate:82")
	for k: String in FIELDS:
		var v: Variant = d.get(k, 0)
		if not (v is int or (v is float and is_finite(float(v)) and float(v) == floorf(float(v)))):
			return "%s must be a whole number" % k  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_save.gd validate:86")
	if int(d.get("seen_event", 0)) < 0 or int(d.get("town_serial", 0)) < 0 or int(d.get("name_rolls", 0)) < 0:
		return "counts must be >= 0"  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_save.gd validate:88")
	var bad := ValleyHamletFallen.bad(d.get("fallen", []))
	zzt = LoadTrace.zz(zzt, "valley_hamlet_save.gd validate:89")
	if bad != "":
		return bad
	zzt = LoadTrace.zz(zzt, "valley_hamlet_save.gd validate:91")
	return ""


static func register(session: Object) -> void:
	var zzt := Time.get_ticks_usec()
	session.get(&"game_session").call(&"register_subsystem", SUB_NAME, adapter_of(session))


static func adapter_of(session: Object) -> Adapter:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_hamlet_save.gd adapter_of:101")
	var have: Variant = session.get_meta(META) if session.has_meta(META) else null
	zzt = LoadTrace.zz(zzt, "valley_hamlet_save.gd adapter_of:102")
	if have is Adapter:
		return have as Adapter
	zzt = LoadTrace.zz(zzt, "valley_hamlet_save.gd adapter_of:104")
	var a := Adapter.new()
	zzt = LoadTrace.zz(zzt, "valley_hamlet_save.gd adapter_of:105")
	session.set_meta(META, a)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_save.gd adapter_of:106")
	return a


static func begin_load(session: Object) -> void:
	var zzt := Time.get_ticks_usec()
	var a := adapter_of(session)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_save.gd begin_load:111")
	if a != null:
		a.begin_staged_load()
