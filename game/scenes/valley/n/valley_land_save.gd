class_name ValleyLandSave
extends RefCounted
## Lane N part land: the land's state saved with the journey (docs/cloud/n/reach/land.md). A GameSession subsystem
## adapter, `valley_land`, in the ECON chunk (mixed scope, like the livelihoods it sits beside). Typed canonical JSON,
## whole numbers only (no var_to_bytes), so Continue gives back the same bytes.
##   shared (section 255): {schema_version, day, stock {fishing, quarry, hunt}, glut {good: bp}, base_bp {good: bp}}
##   per slot:             {schema_version, tools {rod, pick, bow}, rent_until, hens, goats, fed_day, eggs, milk,
##                          caught, dug, hunted, harvested, sold {good: qty},
##                          remark_said {kind: day}, remark_fresh {kind: day}}  (lane N clock: ValleyWeave's remark
##                          bounds, so a load does not let a resident say today's line again)
## The strip's crop, the creel and its freshness are FarmingFishingSim's, saved with the livelihoods (ECON).
## The live capture is ValleyLand.capture_slot / capture_shared (set while the valley runs); a load stages what it
## read until the valley's world is ready (ValleyLand.build, from ValleyEconomyBinding.after_world_ready).

const SCHEMA_VERSION := 1
const SLOT_INTS := ["rent_until", "hens", "goats", "fed_day", "eggs", "milk", "caught", "dug", "hunted", "harvested"]
const TOOLS := ["rod", "pick", "bow"]
const STOCKS := ["fishing", "quarry", "hunt"]
const REMARK_MAPS := ["remark_said", "remark_fresh"]   # lane N clock: ValleyWeave's {kind: Chronicle day}


class Adapter extends RefCounted:
	var capture_slot: Callable = Callable()
	var capture_shared: Callable = Callable()
	var _slots: Dictionary = {}
	var _shared: Dictionary = {}
	var restored: Dictionary = {}
	var restored_shared: Dictionary = {}
	var load_seq := 0

	func save_chunk_tag() -> String:
		return "ECON"

	func save_chunk_scope() -> String:
		return "mixed"

	func save_shared_dict() -> Dictionary:
		if capture_shared.is_valid():
			var cap: Variant = capture_shared.call()
			if cap is Dictionary:
				_shared = (cap as Dictionary).duplicate(true)
		var out := _shared.duplicate(true)
		out["schema_version"] = SCHEMA_VERSION
		return out

	func load_shared_dict(d: Variant) -> Dictionary:
		if not (d is Dictionary):
			return {"ok": false, "error": "valley_land shared section is not a Dictionary"}
		var dd: Dictionary = d
		if dd.size() <= 1:
			return {"ok": true, "error": ""}
		var err := ValleyLandSave.validate_shared(dd)
		if err != "":
			return {"ok": false, "error": "valley_land shared: %s" % err}
		_shared = dd.duplicate(true)
		restored_shared = dd.duplicate(true)
		return {"ok": true, "error": ""}

	func begin_staged_load() -> void:
		restored.clear()
		restored_shared.clear()
		load_seq += 1

	func to_dict(slot: int) -> Dictionary:
		if capture_slot.is_valid():
			var cap: Variant = capture_slot.call(slot)
			if cap is Dictionary:
				_slots[slot] = (cap as Dictionary).duplicate(true)
		return (_slots.get(slot, {}) as Dictionary).duplicate(true)

	func from_dict(slot: int, d: Variant) -> Dictionary:
		if not (d is Dictionary):
			return {"ok": false, "error": "valley_land[%d] is not a Dictionary" % slot}
		var dd: Dictionary = d
		if dd.is_empty():
			return {"ok": true, "error": ""}
		var err := ValleyLandSave.validate_slot(dd)
		if err != "":
			return {"ok": false, "error": "valley_land[%d]: %s" % [slot, err]}
		_slots[slot] = dd.duplicate(true)
		restored[slot] = dd.duplicate(true)
		return {"ok": true, "error": ""}

	func take_restored(slot: int) -> Dictionary:
		var d: Dictionary = restored.get(slot, {})
		restored.erase(slot)
		return d

	func take_restored_shared() -> Dictionary:
		var d := restored_shared.duplicate(true)
		restored_shared.clear()
		return d


static func _whole(v: Variant) -> bool:
	return (v is int) or (v is float and is_finite(float(v)) and float(v) == floorf(float(v)) and absf(float(v)) < 1.0e12)


static func _int_map(d: Variant) -> Dictionary:
	var out := {}
	if d is Dictionary:
		var keys := (d as Dictionary).keys()
		keys.sort()
		for k: Variant in keys:
			out[String(k)] = int((d as Dictionary)[k])
	return out


static func make_slot(rec: Dictionary) -> Dictionary:
	var out := {"schema_version": SCHEMA_VERSION}
	for k: String in SLOT_INTS:
		out[k] = int(rec.get(k, -1 if k in ["rent_until", "fed_day"] else 0))
	var tools := {}
	for t: String in TOOLS:
		if bool((rec.get("tools", {}) as Dictionary).get(t, false)):
			tools[t] = 1
	out["tools"] = tools
	out["sold"] = _int_map(rec.get("sold", {}))
	for m: String in REMARK_MAPS:
		out[m] = _int_map(rec.get(m, {}))
	return out


static func read_slot(d: Dictionary) -> Dictionary:
	var out := {}
	for k: String in SLOT_INTS:
		out[k] = int(d.get(k, -1 if k in ["rent_until", "fed_day"] else 0))
	var tools := {}
	for t: String in TOOLS:
		if int((d.get("tools", {}) as Dictionary).get(t, 0)) != 0:
			tools[t] = true
	out["tools"] = tools
	out["sold"] = _int_map(d.get("sold", {}))
	for m: String in REMARK_MAPS:
		out[m] = _int_map(d.get(m, {}))
	return out


static func make_shared(sh: Dictionary) -> Dictionary:
	var stock := {}
	for k: String in STOCKS:
		stock[k] = int((sh.get("stock", {}) as Dictionary).get(k, 0))
	return {"schema_version": SCHEMA_VERSION, "day": int(sh.get("day", 0)), "stock": stock,
		"glut": _int_map(sh.get("glut", {})), "base_bp": _int_map(sh.get("base_bp", {}))}


static func read_shared(d: Dictionary) -> Dictionary:
	var stock := {}
	for k: String in STOCKS:
		stock[k] = int((d.get("stock", {}) as Dictionary).get(k, 0))
	return {"day": int(d.get("day", 0)), "stock": stock, "glut": _int_map(d.get("glut", {})), "base_bp": _int_map(d.get("base_bp", {}))}


static func validate_slot(d: Dictionary) -> String:
	if int(d.get("schema_version", -1)) != SCHEMA_VERSION:
		return "unsupported schema_version"
	for k: String in SLOT_INTS:
		if d.has(k) and not _whole(d[k]):
			return "%s must be a whole number" % k
	for m: String in ["tools", "sold"] + REMARK_MAPS:
		if d.has(m):
			if not (d[m] is Dictionary):
				return "%s must be a Dictionary" % m
			for v: Variant in (d[m] as Dictionary).values():
				if not _whole(v):
					return "%s holds a value that is not a whole number" % m
	return ""


static func validate_shared(d: Dictionary) -> String:
	if int(d.get("schema_version", -1)) != SCHEMA_VERSION:
		return "unsupported schema_version"
	if not _whole(d.get("day", 0)):
		return "day must be a whole number"
	for m: String in ["stock", "glut", "base_bp"]:
		if d.has(m):
			if not (d[m] is Dictionary):
				return "%s must be a Dictionary" % m
			for v: Variant in (d[m] as Dictionary).values():
				if not _whole(v):
					return "%s holds a value that is not a whole number" % m
	return ""


# ------------------------------------------------------------------ ValleySession hooks

static func register(session: Object) -> void:
	session.get(&"game_session").call(&"register_subsystem", "valley_land", adapter_of(session))


static func adapter_of(session: Object) -> Adapter:
	if session == null:
		return null
	var have: Variant = session.get_meta(&"n_land_save") if session.has_meta(&"n_land_save") else null
	if have is Adapter:
		return have as Adapter
	var a := Adapter.new()
	session.set_meta(&"n_land_save", a)
	return a


static func begin_load(session: Object) -> void:
	var a := adapter_of(session)
	if a != null:
		a.begin_staged_load()
