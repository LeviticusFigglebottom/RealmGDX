class_name ValleyShareSave
extends RefCounted
## Lane N: the loads a slot has on the carts, saved with the journey (docs/cloud/n/reach/caravan_share.md): a GameSession
## subsystem adapter `valley_share` in the TRVL chunk, mixed scope like its neighbours, nothing shared. Whole numbers and strings
## only; the ids of towns and caravans are strings, for they are larger than a JSON number holds. A slot that has nothing on
## the road writes nothing, and a save from before has nothing.
##   {schema_version, loads: [{cart, party, to, stage, why, leaves, way_min, home, chance_bp, guarded, late_min, sum, paid, cost,
##    goods {good: n}, taken {}, sold {}, from (the town of a `village` cart, only there)}], tell {kind, good, to, day}}

const SCHEMA_VERSION := 1
const CARTS := ["valley", "caravan", "upland", "village"]
const STAGES := ["loading", "out", "back", "home", "lost"]
const INTS := ["leaves", "way_min", "home", "chance_bp", "guarded", "late_min", "sum", "paid", "cost"]
const MAPS := ["goods", "taken", "sold"]


class Adapter extends RefCounted:
	var capture_slot: Callable = Callable()
	var _slots: Dictionary = {}
	var restored: Dictionary = {}
	var load_seq := 0

	func save_chunk_tag() -> String:
		return "TRVL"  # l10n: ok (a save's fault, for the log)

	func save_chunk_scope() -> String:
		return "mixed"

	func save_shared_dict() -> Dictionary:
		return {"schema_version": SCHEMA_VERSION}

	func load_shared_dict(d: Variant) -> Dictionary:
		if not (d is Dictionary):
			return {"ok": false, "error": "valley_share shared section is not a Dictionary"}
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
			return {"ok": false, "error": "valley_share[%d] is not a Dictionary" % slot}
		var dd: Dictionary = d
		if dd.is_empty():
			return {"ok": true, "error": ""}
		var err := ValleyShareSave.validate(dd)
		if err != "":
			return {"ok": false, "error": "valley_share[%d]: %s" % [slot, err]}
		_slots[slot] = dd.duplicate(true)
		restored[slot] = dd.duplicate(true)
		return {"ok": true, "error": ""}


static func make_slot(rec: Dictionary) -> Dictionary:
	var loads: Array = []
	for l: Dictionary in rec.get("loads", []):
		var o := {"cart": String(l["cart"]), "party": str(int(l["party"])), "to": str(int(l["to"])), "stage": String(l["stage"]), "why": String(l["why"])}
		for k: String in INTS:
			o[k] = int(l[k])
		for m: String in MAPS:
			o[m] = ValleyLandSave._int_map(l[m])
		if int(l.get("from", 0)) != 0:
			o["from"] = str(int(l["from"]))
		loads.append(o)
	var t: Dictionary = rec.get("tell", {})
	if loads.is_empty() and t.is_empty():
		return {}
	var out := {"schema_version": SCHEMA_VERSION, "loads": loads}
	if not t.is_empty():
		out["tell"] = {"kind": String(t["kind"]), "good": String(t["good"]), "to": str(int(t["to"])), "day": int(t["day"])}
	return out


static func read_slot(d: Dictionary) -> Dictionary:
	var loads: Array = []
	for l: Dictionary in d.get("loads", []):
		var o := {"cart": String(l["cart"]), "party": int(String(l["party"])), "to": int(String(l["to"])), "stage": String(l["stage"]), "why": String(l["why"])}
		for k: String in INTS:
			o[k] = int(l[k])
		for m: String in MAPS:
			o[m] = ValleyLandSave._int_map(l[m])
		o["chance"] = float(o["chance_bp"]) / 10000.0
		if l.has("from"):
			o["from"] = int(String(l["from"]))
		loads.append(o)
	var out := {"loads": loads, "tell": {}}
	if d.has("tell"):
		var t: Dictionary = d["tell"]
		out["tell"] = {"kind": String(t["kind"]), "good": String(t["good"]), "to": int(String(t["to"])), "day": int(t["day"])}
	return out


static func validate(d: Dictionary) -> String:
	if not ValleyLandSave._whole(d.get("schema_version", -1)) or int(d.get("schema_version", -1)) != SCHEMA_VERSION:
		return "unsupported schema_version"
	if not (d.get("loads") is Array) or (d["loads"] as Array).size() > CARTS.size():
		return "loads must be an Array of at most %d" % CARTS.size()  # l10n: ok (a save's fault, for the log)
	for v: Variant in d["loads"]:
		if not (v is Dictionary):
			return "a load must be a Dictionary"  # l10n: ok (a save's fault, for the log)
		var l: Dictionary = v
		if not (l.get("cart") in CARTS) or not (l.get("stage") in STAGES) or not (l.get("why") is String):
			return "a load's cart, stage or why is not known"  # l10n: ok (a save's fault, for the log)
		if String(l["cart"]) == "village" and not l.has("from"):
			return "a town's cart must say whose"  # l10n: ok (a save's fault, for the log)
		for i: String in ["party", "to"] + (["from"] if l.has("from") else []):
			if not (l.get(i) is String) or not String(l[i]).is_valid_int():
				return "%s must be an id" % i  # l10n: ok (a save's fault, for the log)
		for k: String in INTS:
			if not ValleyLandSave._whole(l.get(k)) or int(l[k]) < 0:
				return "%s must be a whole number" % k  # l10n: ok (a save's fault, for the log)
		for m: String in MAPS:
			if not (l.get(m) is Dictionary):
				return "%s must be a Dictionary" % m  # l10n: ok (a save's fault, for the log)
			for g: Variant in l[m]:
				if not ValleySurfaces.BASE_PRICES.has(StringName(String(g))) or not ValleyLandSave._whole(l[m][g]) or int(l[m][g]) < 0:
					return "%s holds what is no market good, or no whole number" % m  # l10n: ok (a save's fault, for the log)
	if d.has("tell"):
		var t: Variant = d["tell"]
		if not (t is Dictionary) or not ((t as Dictionary).get("kind") is String) or not ((t as Dictionary).get("good") is String) \
				or not ((t as Dictionary).get("to") is String) or not ValleyLandSave._whole((t as Dictionary).get("day")):
			return "tell is not well formed"  # l10n: ok (a save's fault, for the log)
	return ""


# ------------------------------------------------------------------ ValleySession hooks

static func register(session: Object) -> void:
	session.get(&"game_session").call(&"register_subsystem", "valley_share", adapter_of(session))


static func adapter_of(session: Object) -> Adapter:
	if session == null:
		return null
	var have: Variant = session.get_meta(&"n_share_save") if session.has_meta(&"n_share_save") else null
	if have is Adapter:
		return have as Adapter
	var a := Adapter.new()
	session.set_meta(&"n_share_save", a)
	return a


static func begin_load(session: Object) -> void:
	var a := adapter_of(session)
	if a != null:
		a.begin_staged_load()
