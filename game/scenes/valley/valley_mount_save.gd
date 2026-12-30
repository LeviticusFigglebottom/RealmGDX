class_name ValleyMountSave
extends RefCounted
## The horses saved with the journey (lane prod-mount): a GameSession subsystem adapter, `valley_mounts`, in the TRVL
## chunk (docs/SAVES.md: TRVL carries a slot's mounts), mixed scope like TRVL's other adapters. Per player slot: the horses owned, each one's
## state (stabled / at_large / ridden), where she stands (coarse: whole centimetres, facing in milliradians) and her
## stamina (tenths), and since lane N what her keep stands at (`keep`, optional). JSON keeps whole numbers exact, so Continue gives back the same bytes.
## The live capture is ValleyMounts.capture_slot (set while the valley runs); a load stages what it read until the
## valley's world is ready (ValleyMounts.apply_restored, from ValleyEconomyBinding.after_world_ready).

const SCHEMA_VERSION := 1
const STATES := ["stabled", "at_large", "ridden"]


class Adapter extends RefCounted:
	var capture_slot: Callable = Callable()
	var _slots: Dictionary = {}          # slot -> last captured or loaded record
	var restored: Dictionary = {}        # slot -> record read by the last load, until the valley applies it
	var load_seq := 0                    # bumped by every load (begin_load), so a load without our section resets

	func save_chunk_tag() -> String:
		return "TRVL"  # l10n: ok (a save's fault, for the log)

	func save_chunk_scope() -> String:
		return "mixed"          # TRVL's registry scope; the shared section only carries the schema version

	func save_shared_dict() -> Dictionary:
		return {"schema_version": SCHEMA_VERSION}

	func load_shared_dict(d: Variant) -> Dictionary:
		if not (d is Dictionary):
			return {"ok": false, "error": "valley_mounts shared section is not a Dictionary"}
		return {"ok": true, "error": ""}

	func begin_staged_load() -> void:
		restored.clear()
		load_seq += 1

	func to_dict(slot: int) -> Dictionary:
		if capture_slot.is_valid():
			var cap: Variant = capture_slot.call(slot)
			if cap is Dictionary:
				_slots[slot] = (cap as Dictionary).duplicate(true)
		return (_slots.get(slot, {}) as Dictionary).duplicate(true)

	func from_dict(slot: int, d: Variant) -> Dictionary:
		if not (d is Dictionary):
			return {"ok": false, "error": "valley_mounts[%d] is not a Dictionary" % slot}
		var dd: Dictionary = d
		if dd.is_empty():
			return {"ok": true, "error": ""}
		var err := ValleyMountSave.validate(dd)
		if err != "":
			return {"ok": false, "error": "valley_mounts[%d]: %s" % [slot, err]}
		_slots[slot] = dd.duplicate(true)
		restored[slot] = dd.duplicate(true)
		return {"ok": true, "error": ""}

	## What the last load read for `slot` ({} when it had nothing), and forgets it.
	func take_restored(slot: int) -> Dictionary:
		var d: Dictionary = restored.get(slot, {})
		restored.erase(slot)
		return d


## One horse's record. `pos` metres, `yaw` radians, `stamina` points.
static func make_horse(id: String, state: String, pos: Vector3, yaw: float, stamina: float) -> Dictionary:
	return {
		"id": id,
		"state": state,
		"pos_cm": [roundi(pos.x * 100.0), roundi(pos.y * 100.0), roundi(pos.z * 100.0)],
		"yaw_mrad": roundi(wrapf(yaw, -PI, PI) * 1000.0),
		"stamina_x10": roundi(clampf(stamina, 0.0, 1000.0) * 10.0),
	}


static func make_slot(horses: Array) -> Dictionary:
	return {"schema_version": SCHEMA_VERSION, "horses": horses.duplicate(true)}


static func horse_pos(h: Dictionary) -> Vector3:
	var p: Array = h.get("pos_cm", [0, 0, 0])
	return Vector3(float(p[0]), float(p[1]), float(p[2])) / 100.0


static func horse_yaw(h: Dictionary) -> float:
	return float(h.get("yaw_mrad", 0)) / 1000.0


static func horse_stamina(h: Dictionary) -> float:
	return float(h.get("stamina_x10", 1000)) / 10.0


## Is `a` a place [x, y, z in mm, yaw in mrad]?
static func whole_place(a: Variant) -> bool:
	return a is Array and (a as Array).size() == 4 and (a as Array).all(func(v: Variant) -> bool: return _whole(v) and absf(float(v)) < 1.0e9)


## What her wounds have taken of her strength (points); written only while she has any, so a sound horse's record is as it was.
static func horse_wounds(h: Dictionary) -> float:
	return maxf(0.0, float(h.get("wounds_x10", 0)) / 10.0)


static func _whole(v: Variant) -> bool:
	return (v is int) or (v is float and is_finite(float(v)) and float(v) == floorf(float(v)))


static func validate(d: Dictionary) -> String:
	if int(d.get("schema_version", -1)) != SCHEMA_VERSION:
		return "unsupported schema_version"
	var hs: Variant = d.get("horses", [])
	if not (hs is Array):
		return "horses must be an Array"  # l10n: ok (a save's fault, for the log)
	if d.has("goods") and not (d["goods"] is Dictionary):
		return "goods must be a Dictionary"          # cloud WE (HorseBook): read leniently, row by row  # l10n: ok (a save's fault, for the log)
	var st: Variant = d.get("stables", {})           # settlement id -> [x, y, z in mm, yaw in mrad]: where his stable stands (not in older saves)
	if not (st is Dictionary) or not (st as Dictionary).values().all(func(a: Variant) -> bool: return whole_place(a)):
		return "stables must name places of four whole numbers"  # l10n: ok (a save's fault, for the log)
	for h_v: Variant in (hs as Array):
		if not (h_v is Dictionary):
			return "a horse is not a Dictionary"  # l10n: ok (a save's fault, for the log)
		var h: Dictionary = h_v
		if not (h.get("id") is String) or String(h["id"]) == "":
			return "a horse has no id"  # l10n: ok (a save's fault, for the log)
		if not (String(h.get("state", "")) in STATES):
			return "horse %s: unknown state" % String(h["id"])  # l10n: ok (a save's fault, for the log)
		var p: Variant = h.get("pos_cm")
		if not (p is Array) or (p as Array).size() != 3:
			return "horse %s: pos_cm must be three whole numbers" % String(h["id"])
		for v: Variant in (p as Array):
			if not _whole(v) or absf(float(v)) > 1.0e8:
				return "horse %s: pos_cm must be three whole numbers" % String(h["id"])
		if not _whole(h.get("wounds_x10", 0)):
			return "horse %s: wounds_x10 must be a whole number" % String(h["id"])
		if not _whole(h.get("yaw_mrad", 0)) or not _whole(h.get("stamina_x10", 0)):
			return "horse %s: yaw_mrad and stamina_x10 must be whole numbers" % String(h["id"])
		if h.has("keep"):                      # lane N: her keep (ValleyHorseKeep); a save from before has none
			var ke := ValleyHorseKeep.validate(h["keep"])
			if ke != "":
				return "horse %s: %s" % [String(h["id"]), ke]
	return ""


# ------------------------------------------------------------------ ValleySession hooks

## ValleySession._register_session_subsystems: one adapter per session, kept on its meta.
static func register(session: Object) -> void:
	session.get(&"game_session").call(&"register_subsystem", "valley_mounts", adapter_of(session))


static func adapter_of(session: Object) -> Adapter:
	if session == null:
		return null
	var have: Variant = session.get_meta(&"prod_mount_save") if session.has_meta(&"prod_mount_save") else null
	if have is Adapter:
		return have as Adapter
	var a := Adapter.new()
	session.set_meta(&"prod_mount_save", a)
	return a


## ValleySession.load_valley, before anything is read.
static func begin_load(session: Object) -> void:
	var a := adapter_of(session)
	if a != null:
		a.begin_staged_load()
