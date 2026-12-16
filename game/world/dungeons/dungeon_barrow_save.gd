class_name DungeonBarrowSave
extends RefCounted
## WS8b: the Hollowbone Barrow's occupant faction in the valley save (docs/slice/ws8b/README.md).
##
## A GameSession subsystem ("barrow", chunk `DUNG`, mixed scope) beside WS7's ValleyEconomySave adapters, so the
## quick save, the autosave ring and Continue all carry it:
##   - shared section 255: the faction (DungeonBestiary.capture_state): per occupant alive/dead, hp, a coarse
##     position and facing, loot taken, the skeleton's rise; per lair arena the silk, straw, ash and char cells;
##   - per slot: that slot's kills and the hoards it took (the items themselves are in its ItemLedger, LDGR).
## A save is read before the world (and so the barrow) is built, so what is read is staged and applied when
## ValleyWorld mounts the barrow (`bind`). A world rebuilt without a load (travel between hamlets) keeps the faction
## as it stood: the outgoing barrow's state is staged as it leaves the tree. Whole numbers only (JSON keeps them
## exact); no var_to_bytes.

const SUB_NAME := "barrow"
const SCHEMA_VERSION := 1

var _live: WeakRef = null
var staged_shared: Dictionary = {}
var staged_slots: Dictionary = {}       # player_slot -> Dictionary
var staged_from_load := false
var last_apply_error := ""


## Registers the adapter on `session.game_session` (ValleySession._rebuild_subsystems); idempotent.
static func register(session: Object) -> DungeonBarrowSave:
	var gs: GameSession = session.get("game_session") as GameSession if session != null else null
	if gs == null:
		return null
	var cur: Object = gs.get_subsystem(SUB_NAME)
	if cur is DungeonBarrowSave:
		return cur as DungeonBarrowSave
	var a := DungeonBarrowSave.new()
	gs.register_subsystem(SUB_NAME, a)
	return a


static func of(session: Object) -> DungeonBarrowSave:
	var gs: GameSession = session.get("game_session") as GameSession if session != null else null
	if gs == null:
		return null
	var cur: Object = gs.get_subsystem(SUB_NAME)
	return cur as DungeonBarrowSave if cur is DungeonBarrowSave else register(session)


## Called when ValleyWorld mounts the barrow: applies a loaded (or carried-over) state to it and watches it.
static func bind(session: Object, best: DungeonBestiary) -> String:
	var a := of(session)
	if a == null or best == null:
		return ""
	return a.attach(best)


func live() -> DungeonBestiary:
	var o: Variant = _live.get_ref() if _live != null else null
	return o as DungeonBestiary if o is DungeonBestiary and is_instance_valid(o) else null


func attach(best: DungeonBestiary) -> String:
	var old := live()
	if old != null and old != best and staged_shared.is_empty() and not old.occupants.is_empty():
		_stash(old)
	_live = weakref(best)
	if not best.has_meta(&"barrow_save_watched"):
		best.set_meta(&"barrow_save_watched", true)
		best.tree_exiting.connect(_on_barrow_leaving.bind(best))
	last_apply_error = ""
	if not staged_shared.is_empty():
		last_apply_error = best.restore_state(staged_shared)
		if last_apply_error != "":
			push_warning("DungeonBarrowSave: %s; the barrow starts fresh" % last_apply_error)
	if last_apply_error == "":
		var keys := staged_slots.keys()
		keys.sort()
		for k: Variant in keys:
			best.restore_slot(int(k), staged_slots[k] as Dictionary)
	staged_shared = {}
	staged_slots = {}
	staged_from_load = false
	return last_apply_error


func _stash(best: DungeonBestiary) -> void:
	staged_shared = best.capture_state()
	staged_slots = {}
	for s: int in best.history_slots():
		var d := best.capture_slot(s)
		if not d.is_empty():
			staged_slots[s] = d
	staged_from_load = false


func _on_barrow_leaving(best: DungeonBestiary) -> void:
	if live() != best:
		return
	if not staged_from_load and not best.occupants.is_empty():
		_stash(best)
	_live = null


# ------------------------------------------------------------------ GameSession subsystem protocol

func save_chunk_tag() -> String:
	return "DUNG"


func save_chunk_scope() -> String:
	return "mixed"


func save_shared_dict() -> Dictionary:
	var b := live()
	if b != null and not b.occupants.is_empty():
		return b.capture_state()
	return staged_shared.duplicate(true)


func load_shared_dict(d: Variant) -> Dictionary:
	if not (d is Dictionary):
		return {"ok": false, "error": "DUNG[255].barrow is not a Dictionary"}
	var dd: Dictionary = d
	if not dd.is_empty():
		if int(dd.get("schema_version", 0)) != SCHEMA_VERSION:
			return {"ok": false, "error": "DUNG[255].barrow schema_version %s" % str(dd.get("schema_version", "?"))}
		if not (dd.get("occupants", null) is Array) or not (dd.get("arenas", {}) is Dictionary):
			return {"ok": false, "error": "DUNG[255].barrow needs occupants (Array) and arenas (Dictionary)"}
	staged_shared = dd.duplicate(true)
	staged_slots = {}
	staged_from_load = true
	return {"ok": true, "error": ""}


func to_dict(slot: int) -> Dictionary:
	var b := live()
	if b != null and not b.occupants.is_empty():
		return b.capture_slot(slot)
	return (staged_slots.get(slot, {}) as Dictionary).duplicate(true)


func from_dict(slot: int, d: Variant) -> Dictionary:
	if not (d is Dictionary):
		return {"ok": false, "error": "DUNG[%d].barrow is not a Dictionary" % slot}
	var dd: Dictionary = d
	if dd.is_empty():
		return {"ok": true, "error": ""}
	if not (dd.get("looted", []) is Array):
		return {"ok": false, "error": "DUNG[%d].barrow.looted is not an Array" % slot}
	staged_slots[slot] = dd.duplicate(true)
	staged_from_load = true
	return {"ok": true, "error": ""}
