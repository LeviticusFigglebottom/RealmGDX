class_name ValleyHomesteadSave
extends RefCounted
## Lane N home: the valley side of a slot's homestead saved with the journey, a GameSession subsystem adapter
## `valley_homestead` in the TRVL chunk (docs/SAVES.md), mixed scope like TRVL's other adapters. Per player slot: the
## plot owned (its site index and the settlement whose valley holds it), the plan chosen, the building stuff stacked on site and not yet built in, the stage the
## builders are paid for and their days of work on it, the shop kind, and the pieces he set in their second place. The homestead itself (stage, furnishings)
## and the shop (price, counter stock, till, ledger) live in HomesteadBusinessSim and save with the livelihoods
## (TRVL livelihoods_json). Whole numbers and strings only, so Continue gives back the same bytes.
## The live capture is ValleyHomestead.capture_slot (set while the valley runs); a load stages what it read until the
## valley's world is ready (ValleyHomestead.apply_restored, from ValleyHomestead.build).

const SCHEMA_VERSION := 1
const PLACES: Array[String] = ["bed", "chest", "workbench", "shelves"]      # what he may set in its second place (V118)
const GOODS: Array[String] = ["stone", "timber", "iron"]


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
			return {"ok": false, "error": "valley_homestead shared section is not a Dictionary"}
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
			return {"ok": false, "error": "valley_homestead[%d] is not a Dictionary" % slot}
		var dd: Dictionary = d
		if dd.is_empty():
			return {"ok": true, "error": ""}
		var err := ValleyHomesteadSave.validate(dd)
		if err != "":
			return {"ok": false, "error": "valley_homestead[%d]: %s" % [slot, err]}
		_slots[slot] = dd.duplicate(true)
		restored[slot] = dd.duplicate(true)
		return {"ok": true, "error": ""}

	## What the last load read for `slot` ({} when it had nothing), and forgets it.
	func take_restored(slot: int) -> Dictionary:
		var d: Dictionary = restored.get(slot, {})
		restored.erase(slot)
		return d


## A slot's record (the canonical shape; ValleyHomestead keeps its live state in the same shape).
## `settlement` is the Chronicle settlement whose valley holds the plot (its site is placed only there).
static func make_slot(site: int, plan: String, pile: Dictionary, paid_stage: int, work_days: int, shop: String, settlement := 0, places := {}) -> Dictionary:
	var p := {}
	for g: String in GOODS:
		p[g] = maxi(0, int(pile.get(g, 0)))
	var out := {"schema_version": SCHEMA_VERSION, "site": site, "settlement": settlement, "plan": plan, "pile": p,
		"paid_stage": paid_stage, "work_days": work_days, "shop": shop}
	var pl := {}
	for k: String in PLACES:
		if int((places as Dictionary).get(k, 0)) == 1:
			pl[k] = 1
	if not pl.is_empty():
		out["places"] = pl      # only when he moved something: other records keep their bytes
	return out


static func _whole(v: Variant) -> bool:
	return (v is int) or (v is float and is_finite(float(v)) and float(v) == floorf(float(v)))


static func validate(d: Dictionary) -> String:
	if not _whole(d.get("schema_version", -1)) or int(d.get("schema_version", -1)) != SCHEMA_VERSION:
		return "unsupported schema_version"
	if not _whole(d.get("site", -1)) or int(d.get("site", -1)) < 0 or int(d.get("site", -1)) > 63:
		return "site must be a whole number 0..63"  # l10n: ok (a save's fault, for the log)
	if not _whole(d.get("settlement", 0)) or int(d.get("settlement", 0)) < 0:
		return "settlement must be a whole number >= 0"  # l10n: ok (a save's fault, for the log)
	if d.has("at") and not ValleyMountSave.whole_place(d["at"]):       # where the plot lies (not in older saves)
		return "at must be four whole numbers"  # l10n: ok (a save's fault, for the log)
	if not (d.get("plan", "") is String) or not (d.get("shop", "") is String):
		return "plan and shop must be strings"  # l10n: ok (a save's fault, for the log)
	var pile: Variant = d.get("pile", {})
	if not (pile is Dictionary):
		return "pile must be a Dictionary"  # l10n: ok (a save's fault, for the log)
	for k: Variant in (pile as Dictionary).keys():
		if not (String(k) in GOODS):
			return "pile holds an unknown good %s" % String(k)  # l10n: ok (a save's fault, for the log)
		var n: Variant = (pile as Dictionary)[k]
		if not _whole(n) or int(n) < 0 or int(n) > 100000:
			return "pile.%s must be a whole number >= 0" % String(k)  # l10n: ok (a save's fault, for the log)
	for k2: String in ["paid_stage", "work_days"]:
		if not _whole(d.get(k2, 0)) or int(d.get(k2, 0)) < -1 or int(d.get(k2, 0)) > 1000:
			return "%s must be a whole number" % k2  # l10n: ok (a save's fault, for the log)
	var pl: Variant = d.get("places", {})
	if not (pl is Dictionary):
		return "places must be a Dictionary"  # l10n: ok (a save's fault, for the log)
	for k3: Variant in (pl as Dictionary).keys():
		if not (String(k3) in PLACES):
			return "places holds an unknown piece %s" % String(k3)  # l10n: ok (a save's fault, for the log)
		if not _whole((pl as Dictionary)[k3]) or int((pl as Dictionary)[k3]) != 1:
			return "places.%s must be 1" % String(k3)  # l10n: ok (a save's fault, for the log)
	return ""


# ------------------------------------------------------------------ ValleySession hooks

## ValleySession._register_session_subsystems: one adapter per session, kept on its meta.
static func register(session: Object) -> void:
	session.get(&"game_session").call(&"register_subsystem", "valley_homestead", adapter_of(session))


static func adapter_of(session: Object) -> Adapter:
	if session == null:
		return null
	var have: Variant = session.get_meta(&"lane_n_home_save") if session.has_meta(&"lane_n_home_save") else null
	if have is Adapter:
		return have as Adapter
	var a := Adapter.new()
	session.set_meta(&"lane_n_home_save", a)
	return a


## ValleySession.load_valley, before anything is read.
static func begin_load(session: Object) -> void:
	var a := adapter_of(session)
	if a != null:
		a.begin_staged_load()
