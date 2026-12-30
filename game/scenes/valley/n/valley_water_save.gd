class_name ValleyWaterSave
extends RefCounted
## Lane N water: what the boats and the horse's gear keep with the journey that the sims do not (docs/SAVES.md row
## `n_water`). A GameSession subsystem adapter in the TRVL chunk, mixed scope like `valley_mounts`. Per player slot:
## `hire` (the skiff hired from the boatwright: its boat id and the deposit he holds, {} for none) and `gear` (the
## horse gear bought and the set fitted) and `body` (his health, his wind and how wet his clothes are, thousandths of the most; {} is whole and dry). The boats themselves (where they lie, afloat or moored, who is aboard)
## save with the livelihoods state (RowboatSim, valley_state). Whole numbers only, so Continue gives back the same
## bytes. The live capture is ValleyWater.capture_slot / ValleySaddle.capture_slot; a load stages what it read until
## the valley's world is ready (ValleyWater.build, ValleySaddle.build).

const SCHEMA_VERSION := 1
const META := &"n_water_save"


class Adapter extends RefCounted:
	var capture_boats: Callable = Callable()
	var capture_gear: Callable = Callable()
	var capture_body: Callable = Callable()
	var _slots: Dictionary = {}          # slot -> last captured or loaded record
	var restored: Dictionary = {}        # slot -> record read by the last load, until the valley applies it
	var load_seq := 0

	func save_chunk_tag() -> String:
		return "TRVL"

	func save_chunk_scope() -> String:
		return "mixed"

	func save_shared_dict() -> Dictionary:
		return {"schema_version": SCHEMA_VERSION}

	func load_shared_dict(d: Variant) -> Dictionary:
		if not (d is Dictionary):
			return {"ok": false, "error": "n_water shared section is not a Dictionary"}
		return {"ok": true, "error": ""}

	func begin_staged_load() -> void:
		restored.clear()
		load_seq += 1

	func to_dict(slot: int) -> Dictionary:
		var rec: Dictionary = (_slots.get(slot, {}) as Dictionary).duplicate(true)
		if capture_boats.is_valid() or capture_gear.is_valid() or capture_body.is_valid():
			rec = ValleyWaterSave.make_slot(
				capture_boats.call(slot) if capture_boats.is_valid() else rec.get("hire", {}),
				capture_gear.call(slot) if capture_gear.is_valid() else rec.get("gear", {}),
				capture_body.call(slot) if capture_body.is_valid() else rec.get("body", {}))
			_slots[slot] = rec.duplicate(true)
		return rec

	func from_dict(slot: int, d: Variant) -> Dictionary:
		if not (d is Dictionary):
			return {"ok": false, "error": "n_water[%d] is not a Dictionary" % slot}
		var dd: Dictionary = d
		if dd.is_empty():
			return {"ok": true, "error": ""}
		var err := ValleyWaterSave.validate(dd)
		if err != "":
			return {"ok": false, "error": "n_water[%d]: %s" % [slot, err]}
		_slots[slot] = dd.duplicate(true)
		restored[slot] = dd.duplicate(true)
		return {"ok": true, "error": ""}

	## What the last load read for `slot` ({} when it had nothing). Kept until both readers took it: `part` is
	## "hire", "gear" or "body" (the body first: the record goes with the other two).
	func take_restored(slot: int, part: String) -> Variant:
		var d: Dictionary = restored.get(slot, {})
		if d.is_empty():
			return null
		var v: Variant = d.get(part, {})
		d.erase(part)
		if not d.has("hire") and not d.has("gear"):
			restored.erase(slot)
		return v


static func make_slot(hire: Variant, gear: Variant, body: Variant = {}) -> Dictionary:
	return {"schema_version": SCHEMA_VERSION,
		"hire": (hire as Dictionary).duplicate(true) if hire is Dictionary else {},
		"gear": (gear as Dictionary).duplicate(true) if gear is Dictionary else {},
		"body": (body as Dictionary).duplicate(true) if body is Dictionary else {}}


static func _whole(v: Variant) -> bool:
	return (v is int) or (v is float and is_finite(float(v)) and float(v) == floorf(float(v)))


static func validate(d: Dictionary) -> String:
	if int(d.get("schema_version", -1)) != SCHEMA_VERSION:
		return "unsupported schema_version"
	var h: Variant = d.get("hire", {})
	if not (h is Dictionary):
		return "hire must be a Dictionary"
	if not (h as Dictionary).is_empty():
		if not _whole((h as Dictionary).get("boat_id")) or int((h as Dictionary)["boat_id"]) <= 0:
			return "hire.boat_id must be a whole number above 0"
		if not _whole((h as Dictionary).get("deposit_cp", 0)) or int((h as Dictionary).get("deposit_cp", 0)) < 0:
			return "hire.deposit_cp must be a whole number"
	var g: Variant = d.get("gear", {})
	if not (g is Dictionary):
		return "gear must be a Dictionary"
	var owned: Variant = (g as Dictionary).get("owned", [])
	if not (owned is Array):
		return "gear.owned must be an Array"
	for o: Variant in (owned as Array):
		if not (o is String):
			return "gear.owned holds a non-string"
	if not ((g as Dictionary).get("fitted", {}) is Dictionary):
		return "gear.fitted must be a Dictionary"
	var b: Variant = d.get("body", {})
	if not (b is Dictionary):
		return "body must be a Dictionary"      # l10n: ok (what is wrong with a save, for the log)
	for k: String in (b as Dictionary):
		if not (k in ["hp_pm", "wind_pm", "wet_pm"]) or not _whole((b as Dictionary)[k]) or int((b as Dictionary)[k]) < 0 or int((b as Dictionary)[k]) > 1000:
			return "body.%s must be a whole number of thousandths" % k      # l10n: ok (the same)
	return ""


# ------------------------------------------------------------------ ValleySession hooks

static func register(session: Object) -> void:
	session.get(&"game_session").call(&"register_subsystem", "n_water", adapter_of(session))


static func adapter_of(session: Object) -> Adapter:
	if session == null:
		return null
	var have: Variant = session.get_meta(META) if session.has_meta(META) else null
	if have is Adapter:
		return have as Adapter
	var a := Adapter.new()
	session.set_meta(META, a)
	return a


static func begin_load(session: Object) -> void:
	var a := adapter_of(session)
	if a != null:
		a.begin_staged_load()
