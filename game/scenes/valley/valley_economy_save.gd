class_name ValleyEconomySave
extends RefCounted
## WS7 save adapters for the Living Valley. They plug into GameSession's subsystem save protocol (see
## GameSession.register_subsystem), so the quick save, the autosave ring and Continue all carry them:
##   - LedgerAdapter   ("LDGR", slot scope): the per-slot ItemLedger (M9WorldState.item_ledger).
##   - ProgressAdapter ("PROG", mixed scope): the valley's ProgressionWorld (skills, factions, companions, deeds).
##   - PlayerAdapter   ("TRVL", mixed scope, beside "valley_state"): per slot the player's position, facing,
##     place and four-slot weapon loadout; shared, the road encounter, wilderness site, activity station and
##     caravan party states (the autosave used to leave road and wilderness state out).
## The models may not exist yet when a save is read into a fresh ValleySession (M9WorldState is built after the
## Chronicle loads), so each adapter stages what it read and ValleySession applies it once the models exist.
## Positions are whole millimetres and yaw whole milliradians: JSON keeps them exact, so a save read back gives
## the same bytes.

const SCHEMA_VERSION := 1
## The per-slot player record. 2: the dungeon stands at ValleyWorld.DUNGEON_WORLD_OFFSET (x = 8192; schema 1 had it at
## x = 1400), and `frame` says what `pos_mm` is measured in: "valley" (the valley of hamlet `hamlet_idx`) or
## "country" (the paged country's one world frame, where `hamlet_idx` is only the hamlet nearest that position).
const PLAYER_SCHEMA_VERSION := 2
const LOADOUT_SLOTS := 4


class LedgerAdapter extends RefCounted:
	var _session: Object
	var staged: Dictionary = {}   # player_slot -> slot dict read before the ledger existed

	func _init(p_session: Object) -> void:
		_session = p_session

	func _ledger() -> ItemLedger:
		var m9: Variant = _session.get("m9_world")
		return (m9 as M9WorldState).item_ledger if m9 is M9WorldState else null

	func save_chunk_tag() -> String:
		return "LDGR"

	func save_chunk_scope() -> String:
		return "slot"

	func to_dict(slot: int) -> Dictionary:
		var led := _ledger()
		if led == null:
			return (staged.get(slot, {}) as Dictionary).duplicate(true)
		var purse: Variant = _session.get("purse")
		if purse is ValleyPurse and led.is_slot_active(slot):
			(purse as ValleyPurse).reconcile(slot)
		return led.to_dict(slot)

	func from_dict(slot: int, d: Variant) -> Dictionary:
		if not (d is Dictionary):
			return {"ok": false, "error": "LDGR slot %d is not a Dictionary" % slot}
		var led := _ledger()
		if led == null:
			if not (d as Dictionary).is_empty():
				staged[slot] = (d as Dictionary).duplicate(true)
			return {"ok": true, "error": ""}
		return led.from_dict(slot, d)

	## Applies what was read before the ledger existed. Returns the first error, or "".
	func apply_staged() -> String:
		var led := _ledger()
		if led == null or staged.is_empty():
			return ""
		var keys := staged.keys()
		keys.sort()
		var err := ""
		for k: Variant in keys:
			var r: Dictionary = led.from_dict(int(k), staged[k])
			if not bool(r.get("ok", false)) and err == "":
				err = String(r.get("error", "ledger restore failed"))
		staged.clear()
		return err


class ProgressAdapter extends RefCounted:
	var _session: Object
	var staged_shared: Variant = null
	var staged: Dictionary = {}

	func _init(p_session: Object) -> void:
		_session = p_session

	func _prog() -> ProgressionWorld:
		var p: Variant = _session.get("progression")
		return p as ProgressionWorld if p is ProgressionWorld else null

	func save_chunk_tag() -> String:
		return "PROG"

	func save_chunk_scope() -> String:
		return "mixed"

	func save_shared_dict() -> Dictionary:
		var pw := _prog()
		if pw == null:
			return (staged_shared as Dictionary).duplicate(true) if staged_shared is Dictionary else {}
		return pw.save_shared_dict()

	func load_shared_dict(d: Variant) -> Dictionary:
		var pw := _prog()
		if pw == null:
			if not (d is Dictionary):
				return {"ok": false, "error": "PROG shared section is not a Dictionary"}
			staged_shared = (d as Dictionary).duplicate(true)
			return {"ok": true, "error": ""}
		return pw.load_shared_dict(d)

	func to_dict(slot: int) -> Dictionary:
		var pw := _prog()
		if pw == null:
			return (staged.get(slot, {}) as Dictionary).duplicate(true)
		var purse: Variant = _session.get("purse")
		if purse is ValleyPurse and pw.has_slot(slot):
			(purse as ValleyPurse).reconcile(slot)
		return pw.to_dict(slot) if pw.has_slot(slot) else {}

	func from_dict(slot: int, d: Variant) -> Dictionary:
		if not (d is Dictionary):
			return {"ok": false, "error": "PROG slot %d is not a Dictionary" % slot}
		if (d as Dictionary).is_empty():
			return {"ok": true, "error": ""}
		var pw := _prog()
		if pw == null:
			staged[slot] = (d as Dictionary).duplicate(true)
			return {"ok": true, "error": ""}
		return pw.from_dict(slot, d)

	func apply_staged() -> String:
		var pw := _prog()
		if pw == null:
			return ""
		var err := ""
		if staged_shared is Dictionary:
			var r0: Dictionary = pw.load_shared_dict(staged_shared)
			if not bool(r0.get("ok", false)):
				err = String(r0.get("error", "progression restore failed"))
		var keys := staged.keys()
		keys.sort()
		for k: Variant in keys:
			var r: Dictionary = pw.from_dict(int(k), staged[k])
			if not bool(r.get("ok", false)) and err == "":
				err = String(r.get("error", "progression restore failed"))
		staged_shared = null
		staged.clear()
		return err


class PlayerAdapter extends RefCounted:
	## Live capture: Callable(slot: int) -> Dictionary and Callable() -> Dictionary, set by the scene that owns
	## the player body and the roadside systems. Without them the last captured or loaded state is kept.
	var capture_slot: Callable = Callable()
	var capture_shared: Callable = Callable()
	## Runs first when a save is collected (TRVL is collected before ECON and LDGR), so the purse mirrors are
	## reconciled into ValleySurfaces before either is written.
	var pre_save: Callable = Callable()
	var _slots: Dictionary = {}
	var _shared: Dictionary = {}
	var restored_slots: Dictionary = {}   # player_slot -> dict read by the last load, until the scene applies it
	var restored_shared: Dictionary = {}

	func save_chunk_tag() -> String:
		return "TRVL"

	func save_chunk_scope() -> String:
		return "mixed"

	func begin_staged_load() -> void:
		restored_slots.clear()
		restored_shared.clear()

	func save_shared_dict() -> Dictionary:
		if pre_save.is_valid():
			pre_save.call()
		if capture_shared.is_valid():
			var cap: Variant = capture_shared.call()
			if cap is Dictionary and not (cap as Dictionary).is_empty():
				_shared = (cap as Dictionary).duplicate(true)
		var out := _shared.duplicate(true)
		out["schema_version"] = SCHEMA_VERSION
		return out

	func load_shared_dict(d: Variant) -> Dictionary:
		if not (d is Dictionary):
			return {"ok": false, "error": "valley_player shared section is not a Dictionary"}
		for k: String in ["road_encounters_state", "wilderness_sites_state", "activity_stations_state", "caravans_state"]:
			if (d as Dictionary).has(k) and not ((d as Dictionary)[k] is Dictionary):
				return {"ok": false, "error": "valley_player.%s is not a Dictionary" % k}
		_shared = (d as Dictionary).duplicate(true)
		_shared.erase("schema_version")
		restored_shared = _shared.duplicate(true)
		return {"ok": true, "error": ""}

	func to_dict(slot: int) -> Dictionary:
		if capture_slot.is_valid():
			var cap: Variant = capture_slot.call(slot)
			if cap is Dictionary and not (cap as Dictionary).is_empty():
				_slots[slot] = (cap as Dictionary).duplicate(true)
		return (_slots.get(slot, {}) as Dictionary).duplicate(true)

	func from_dict(slot: int, d: Variant) -> Dictionary:
		if not (d is Dictionary):
			return {"ok": false, "error": "valley_player[%d] is not a Dictionary" % slot}
		var dd: Dictionary = d
		if dd.is_empty():
			return {"ok": true, "error": ""}
		var err := ValleyEconomySave.validate_player_slot(dd)
		if err != "":
			return {"ok": false, "error": "valley_player[%d]: %s" % [slot, err]}
		dd = ValleyEconomySave.migrate_player_slot(dd)
		_slots[slot] = dd.duplicate(true)
		restored_slots[slot] = dd.duplicate(true)
		return {"ok": true, "error": ""}

	## Returns (and forgets) what the last load restored for `slot`, or {}.
	func take_restored_slot(slot: int) -> Dictionary:
		var d: Dictionary = restored_slots.get(slot, {})
		restored_slots.erase(slot)
		return d

	func take_restored_shared() -> Dictionary:
		var d := restored_shared
		restored_shared = {}
		return d


## The per-slot player record written by PlayerAdapter. `pos_mm` whole millimetres, `yaw_mrad` milliradians.
static func make_player_slot(pos: Vector3, yaw: float, hamlet_idx: int, in_dungeon: bool, loadout: Dictionary, frame := "valley") -> Dictionary:
	return {
		"schema_version": PLAYER_SCHEMA_VERSION,
		"pos_mm": [roundi(pos.x * 1000.0), roundi(pos.y * 1000.0), roundi(pos.z * 1000.0)],
		"yaw_mrad": roundi(wrapf(yaw, -PI, PI) * 1000.0),
		"hamlet_idx": hamlet_idx,
		"in_dungeon": in_dungeon,
		"frame": frame,
		"loadout": loadout.duplicate(true),
	}


## The hero's wounds in his record (`hp_permille`, of his full health, 1..1000): a load gives back the man who was saved;
## without it F5 and F9 healed him whole (QA, the playtest audit). A share and not points, so a perk that raises his full
## health before or after the load changes nothing. A man down is not written: the defeat's hours end before any save.
static func put_health(rec: Dictionary, vitals: Variant) -> void:
	if not (vitals is Object) or float((vitals as Object).get(&"max_hp")) <= 0.0 or float((vitals as Object).get(&"hp")) <= 0.0:
		return
	rec["hp_permille"] = clampi(roundi(float((vitals as Object).get(&"hp")) * 1000.0 / float((vitals as Object).get(&"max_hp"))), 1, 1000)


## Puts the record's wounds on the body; false (and a whole man) when the record has none: every older journey.
static func take_health(rec: Dictionary, vitals: Variant) -> bool:
	if not rec.has("hp_permille") or not (vitals is Object):
		return false
	(vitals as Object).set(&"hp", float((vitals as Object).get(&"max_hp")) * clampf(float(rec["hp_permille"]) / 1000.0, 0.001, 1.0))
	return true


## A player record of any schema as today's (a copy; a record of today's schema comes back as it is). Schema 1 kept
## the dungeon at x = 1400: a position there moves to the same place in the dungeon where it stands now, in whole
## millimetres, so the record stays exact.
static func migrate_player_slot(d: Dictionary) -> Dictionary:
	var out := d.duplicate(true)
	if int(out.get("schema_version", 1)) >= PLAYER_SCHEMA_VERSION:
		return out
	var p: Array = out.get("pos_mm", [0, 0, 0])
	var old := ValleyWorld.DUNGEON_WORLD_OFFSET_V1
	var now := ValleyWorld.DUNGEON_WORLD_OFFSET
	if float(p[0]) >= (old.x - 40.0) * 1000.0:
		out["pos_mm"] = [int(p[0]) + roundi((now.x - old.x) * 1000.0), int(p[1]) + roundi((now.y - old.y) * 1000.0), int(p[2]) + roundi((now.z - old.z) * 1000.0)]
		out["in_dungeon"] = true
	out["frame"] = "valley"
	out["schema_version"] = PLAYER_SCHEMA_VERSION
	return out


static func player_pos(d: Dictionary) -> Vector3:
	var p: Array = d.get("pos_mm", [0, 0, 0])
	return Vector3(float(p[0]) / 1000.0, float(p[1]) / 1000.0, float(p[2]) / 1000.0)


static func player_yaw(d: Dictionary) -> float:
	return float(d.get("yaw_mrad", 0)) / 1000.0


static func _is_whole(v: Variant) -> bool:
	return (v is int) or (v is float and is_finite(float(v)) and float(v) == floorf(float(v)))


static func validate_player_slot(d: Dictionary) -> String:
	var p: Variant = d.get("pos_mm", null)
	if not (p is Array) or (p as Array).size() != 3:
		return "pos_mm must be three whole numbers"
	for v: Variant in (p as Array):
		if not _is_whole(v) or absf(float(v)) > 1.0e9:
			return "pos_mm must be three whole numbers"
	if not _is_whole(d.get("yaw_mrad", 0)):
		return "yaw_mrad must be a whole number"
	if not _is_whole(d.get("hamlet_idx", 0)):
		return "hamlet_idx must be a whole number"
	if d.has("hp_permille") and (not _is_whole(d["hp_permille"]) or int(d["hp_permille"]) < 1 or int(d["hp_permille"]) > 1000):
		return "hp_permille must be a whole number from 1 to 1000"
	if d.has("in_dungeon") and not (d["in_dungeon"] is bool):
		return "in_dungeon must be a bool"
	if d.has("frame") and not (d["frame"] is String and String(d["frame"]) in ["valley", "country"]):
		return "frame must be \"valley\" or \"country\""
	var mouth_err := SettlementEntrances.validate_save(d.get("mouth"))    # optional (ENTRANCES.md): the mouth gone in by
	if mouth_err != "":
		return mouth_err
	var lo: Variant = d.get("loadout", {})
	if not (lo is Dictionary):
		return "loadout must be a Dictionary"
	var ls: Variant = (lo as Dictionary).get("slots", {})
	if not (ls is Dictionary):
		return "loadout.slots must be a Dictionary"
	for k: Variant in (ls as Dictionary):
		if not String(k).is_valid_int() or int(String(k)) < 1 or int(String(k)) > LOADOUT_SLOTS:
			return "loadout slot '%s' out of range" % String(k)
		if not ((ls as Dictionary)[k] is Dictionary):
			return "loadout slot '%s' is not a Dictionary" % String(k)
	return ""
