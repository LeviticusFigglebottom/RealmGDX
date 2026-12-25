class_name ValleyLandSave
extends RefCounted
## Lane N part land: the land's state saved with the journey (docs/cloud/n/reach/land.md). A GameSession subsystem
## adapter, `valley_land`, in the ECON chunk (mixed scope, like the livelihoods it sits beside). Typed canonical JSON,
## whole numbers only (no var_to_bytes), so Continue gives back the same bytes.
##   shared (section 255): {schema_version, day, stock {fishing, quarry, hunt}, glut {good: bp}, base_bp {good: bp}}
##   per slot:             {schema_version, rent_until, hens, goats, fed_day, eggs, milk, caught, dug, hunted,
##                          harvested, sold {good: qty}, bunches {good: n} while a harvest waits for the next, and once a neighbour has asked for something (ValleyOrders):
##                          order {id, good, qty, until, pay, taken}, order_next, order_last, orders_done, thanks {id, day}, and once
##                          he has hired somebody hands {...} (ValleyHands), and once Halungard has asked for him upland {...}
##                          (ValleyUpland)}
## Cloud W, one inventory: the tools (rod, pick, bow) are things in the ItemLedger and the creel is its Meat & Fish
## stacks with a fresh_tick, saved with the ledger (LDGR). A save from before carries `tools {rod, pick, bow}` here
## and the fish in FarmingFishingSim's `fish_creel`; ValleyLand moves them into the ledger once, on load (`tools`
## is written again only while a tool is still waiting for a ledger to hold it). The strip's lease (`rent_until`) is
## a right, not a thing carried, and stays here. The strip's crop is FarmingFishingSim's, saved with the
## livelihoods (ECON).
## The live capture is ValleyLand.capture_slot / capture_shared (set while the valley runs); a load stages what it
## read until the valley's world is ready (ValleyLand.build, from ValleyEconomyBinding.after_world_ready).

const SCHEMA_VERSION := 1
const SLOT_INTS := ["rent_until", "hens", "goats", "fed_day", "eggs", "milk", "caught", "dug", "hunted", "harvested"]
const TOOLS := ["rod", "pick", "bow"]
const STOCKS := ["fishing", "pond", "quarry", "hunt"]


class Adapter extends RefCounted:
	var capture_slot: Callable = Callable()
	var capture_shared: Callable = Callable()
	var _slots: Dictionary = {}
	var _shared: Dictionary = {}
	var restored: Dictionary = {}
	var restored_shared: Dictionary = {}
	var load_seq := 0

	func save_chunk_tag() -> String:
		return "ECON"  # l10n: ok (a save's fault, for the log)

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
	var zzt := Time.get_ticks_usec()
	return (v is int) or (v is float and is_finite(float(v)) and float(v) == floorf(float(v)) and absf(float(v)) < 1.0e12)


static func _int_map(d: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd _int_map:106")
	if d is Dictionary:
		var keys := (d as Dictionary).keys()
		keys.sort()
		for k: Variant in keys:
			out[String(k)] = int((d as Dictionary)[k])
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd _int_map:111")
	return out


static func make_slot(rec: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {"schema_version": SCHEMA_VERSION}
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd make_slot:116")
	for k: String in SLOT_INTS:
		out[k] = int(rec.get(k, -1 if k in ["rent_until", "fed_day"] else 0))
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd make_slot:118")
	var tools := {}
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd make_slot:119")
	for t: String in TOOLS:
		if bool((rec.get("tools", {}) as Dictionary).get(t, false)):
			tools[t] = 1
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd make_slot:122")
	if not tools.is_empty():
		out["tools"] = tools    # only an old save's tools not yet in the ledger
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd make_slot:124")
	out["sold"] = _int_map(rec.get("sold", {}))
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd make_slot:125")
	if not (rec.get("bunches", {}) as Dictionary).is_empty():
		out["bunches"] = _int_map(rec["bunches"])    # a crop short of a measure, hung in the barn
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd make_slot:127")
	if int(rec.get("best_g", 0)) > 0:
		out["best_g"] = int(rec["best_g"])     # the biggest fish, in grams
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd make_slot:129")
	if int(rec.get("scraps", 0)) > 0:
		out["scraps"] = int(rec["scraps"])     # dressed meat that does not fill a measure yet
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd make_slot:131")
	ValleyOrders.put(out, rec)
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd make_slot:132")
	ValleyHands.put(out, rec)
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd make_slot:133")
	ValleyUpland.put(out, rec)
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd make_slot:134")
	return out


static func read_slot(d: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd read_slot:139")
	for k: String in SLOT_INTS:
		out[k] = int(d.get(k, -1 if k in ["rent_until", "fed_day"] else 0))
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd read_slot:141")
	var tools := {}
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd read_slot:142")
	for t: String in TOOLS:
		if int((d.get("tools", {}) as Dictionary).get(t, 0)) != 0:
			tools[t] = true
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd read_slot:145")
	if not tools.is_empty():
		out["tools"] = tools    # an old save's tools: ValleyLand._migrate_old_tools makes them things in the pack
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd read_slot:147")
	out["sold"] = _int_map(d.get("sold", {}))
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd read_slot:148")
	if d.has("bunches"):
		out["bunches"] = _int_map(d["bunches"])
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd read_slot:150")
	out["best_g"] = int(d.get("best_g", 0))
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd read_slot:151")
	out["scraps"] = int(d.get("scraps", 0))
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd read_slot:152")
	ValleyOrders.take(out, d)
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd read_slot:153")
	ValleyHands.take(out, d)
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd read_slot:154")
	ValleyUpland.take(out, d)
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd read_slot:155")
	return out


static func make_shared(sh: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var stock := {}
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd make_shared:160")
	for k: String in STOCKS:
		stock[k] = int((sh.get("stock", {}) as Dictionary).get(k, 0))
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd make_shared:162")
	var out := {"schema_version": SCHEMA_VERSION, "day": int(sh.get("day", 0)), "stock": stock,
		"glut": _int_map(sh.get("glut", {})), "base_bp": _int_map(sh.get("base_bp", {}))}
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd make_shared:164")
	_put_towns(out, sh)
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd make_shared:165")
	if not (sh.get("culled", {}) as Dictionary).is_empty():
		out["culled"] = _int_map(sh["culled"])         # beasts killed, and the day their herd is whole again (ValleyHunt)
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd make_shared:167")
	return out


## Cloud W (audit 1 item 5): the glut is a town's own. `glut` is the town the player stands in (`glut_sid`), the
## other towns' gluts wait in `glut_away` {sid: {good: bp}}. Written only when the player has traded in another town,
## so a save that never left Belorgard keeps its old shape.
static func _put_towns(out: Dictionary, sh: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var away := {}
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd _put_towns:175")
	for k: Variant in (sh.get("glut_away", {}) as Dictionary):
		var m := _int_map((sh["glut_away"] as Dictionary)[k])
		if not m.is_empty():
			away[str(int(str(k)))] = m
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd _put_towns:179")
	if not away.is_empty():
		out["glut_sid"] = int(sh.get("glut_sid", 0))
		out["glut_away"] = away


static func read_shared(d: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var stock := {}
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd read_shared:186")
	for k: String in STOCKS:                  # a water the save does not know yet is full
		stock[k] = int((d.get("stock", {}) as Dictionary).get(k, ValleyLand.cfg(k).get("stock_max", 0)))
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd read_shared:188")
	var out := {"day": int(d.get("day", 0)), "stock": stock, "glut": _int_map(d.get("glut", {})), "base_bp": _int_map(d.get("base_bp", {}))}
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd read_shared:189")
	if d.get("glut_away") is Dictionary:
		_put_towns(out, d)
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd read_shared:191")
	if d.get("culled") is Dictionary:
		out["culled"] = _int_map(d["culled"])
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd read_shared:193")
	return out


static func validate_slot(d: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	if int(d.get("schema_version", -1)) != SCHEMA_VERSION:
		return "unsupported schema_version"
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd validate_slot:199")
	for k: String in SLOT_INTS + ["best_g", "scraps"]:
		if d.has(k) and not _whole(d[k]):
			return "%s must be a whole number" % k  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd validate_slot:202")
	for m: String in ["tools", "sold", "bunches"]:
		if d.has(m):
			if not (d[m] is Dictionary):
				return "%s must be a Dictionary" % m  # l10n: ok (a save's fault, for the log)
			for v: Variant in (d[m] as Dictionary).values():
				if not _whole(v):
					return "%s holds a value that is not a whole number" % m  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd validate_slot:209")
	if not (d.get("stands", {}) is Dictionary):         # settlement id -> {place id: [x, z in mm]}: his strip and pen (not in older saves)
		return "stands must be a Dictionary"  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd validate_slot:211")
	for town: Variant in (d.get("stands", {}) as Dictionary).values():
		if not (town is Dictionary) or not (town as Dictionary).values().all(func(a: Variant) -> bool: return a is Array and (a as Array).size() == 2 and (a as Array).all(_whole)):
			return "stands must name places of two whole numbers"  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd validate_slot:214")
	var bad := ValleyOrders.validate(d)
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd validate_slot:215")
	bad = bad if bad != "" else ValleyHands.validate(d)
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd validate_slot:216")
	return bad if bad != "" else ValleyUpland.validate(d)


static func validate_shared(d: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	if int(d.get("schema_version", -1)) != SCHEMA_VERSION:
		return "unsupported schema_version"
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd validate_shared:222")
	if not _whole(d.get("day", 0)):
		return "day must be a whole number"  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd validate_shared:224")
	for m: String in ["stock", "glut", "base_bp", "culled"]:
		if d.has(m):
			if not (d[m] is Dictionary):
				return "%s must be a Dictionary" % m  # l10n: ok (a save's fault, for the log)
			for v: Variant in (d[m] as Dictionary).values():
				if not _whole(v):
					return "%s holds a value that is not a whole number" % m  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd validate_shared:231")
	if d.has("glut_away"):
		if not (d["glut_away"] is Dictionary) or not _whole(d.get("glut_sid", 0)):
			return "glut_away must be a Dictionary and glut_sid a whole number"
		for town: Variant in (d["glut_away"] as Dictionary).values():
			if not (town is Dictionary):
				return "glut_away holds a town that is not a Dictionary"
			for v2: Variant in (town as Dictionary).values():
				if not _whole(v2):
					return "glut_away holds a value that is not a whole number"
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd validate_shared:240")
	return ""


# ------------------------------------------------------------------ ValleySession hooks

static func register(session: Object) -> void:
	var zzt := Time.get_ticks_usec()
	session.get(&"game_session").call(&"register_subsystem", "valley_land", adapter_of(session))


static func adapter_of(session: Object) -> Adapter:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd adapter_of:252")
	var have: Variant = session.get_meta(&"n_land_save") if session.has_meta(&"n_land_save") else null
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd adapter_of:253")
	if have is Adapter:
		return have as Adapter
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd adapter_of:255")
	var a := Adapter.new()
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd adapter_of:256")
	session.set_meta(&"n_land_save", a)
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd adapter_of:257")
	return a


static func begin_load(session: Object) -> void:
	var zzt := Time.get_ticks_usec()
	var a := adapter_of(session)
	zzt = LoadTrace.zz(zzt, "valley_land_save.gd begin_load:262")
	if a != null:
		a.begin_staged_load()
