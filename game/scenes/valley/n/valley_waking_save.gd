class_name ValleyWakingSave
extends RefCounted
## Lane N waking (docs/cloud/n/reach/waking.md): what a slot's nights in the open remember, saved with the journey: a
## GameSession subsystem adapter `valley_waking` in the TRVL chunk, mixed scope like its neighbours. Whole
## numbers and strings only. A save from before has nothing: its first night after the load is a quiet one.
##   {schema_version, first, last, over {}}: `first` the night the journey began in, `last` the last broken one (-1 none).
##   shared: {schema_version, road_day}: the day the sky's clock counts, which the roads' people are drawn by (RoadParties):
##   without it a load began the count anew, and other people stood on the road than when he saved.
##   over: who stands over him, or the night still to be slept out ({} none): {stage, mode, src, sid, kind, grp, name, what,
##   from, to, text, found, hound, horse, dist, count, woke, wake, slept, total, miss, miss_s, food}

const SCHEMA_VERSION := 1
const STAGES := ["woken", "fight", "after"]
const MODES := ["sleep", "wait"]
const SOURCES := ["road", "band"]
const GROUPS := ["cart", "watch", "host", "rider", "folk", "traveller", "band"]
const INTS := ["found", "hound", "horse", "dist", "count", "woke", "wake", "slept", "total", "miss", "miss_s", "food"]
const TEXTS := ["sid", "kind", "name", "what", "from", "to", "text"]
const TEXT_MAX := 600


class Adapter extends RefCounted:
	var capture_slot: Callable = Callable()
	var capture_day: Callable = Callable()
	var road_day := -1                 # what a load brought (-1: a save from before)
	var _slots: Dictionary = {}
	var restored: Dictionary = {}
	var load_seq := 0

	func save_chunk_tag() -> String:
		return "TRVL"  # l10n: ok (a save's fault, for the log)

	func save_chunk_scope() -> String:
		return "mixed"

	func save_shared_dict() -> Dictionary:
		if capture_day.is_valid():
			road_day = int(capture_day.call())
		return {"schema_version": SCHEMA_VERSION, "road_day": road_day}

	func load_shared_dict(d: Variant) -> Dictionary:
		if not (d is Dictionary):
			return {"ok": false, "error": "valley_waking shared section is not a Dictionary"}
		var day: Variant = (d as Dictionary).get("road_day", -1)
		if not ValleyLandSave._whole(day) or int(day) < -1 or int(day) > 1000000:
			return {"ok": false, "error": "valley_waking.road_day must be a day's number"}
		road_day = int(day)
		return {"ok": true, "error": ""}

	func begin_staged_load() -> void:
		restored.clear()
		road_day = -1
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
			return {"ok": false, "error": "valley_waking[%d] is not a Dictionary" % slot}
		var dd: Dictionary = d
		if dd.is_empty():
			return {"ok": true, "error": ""}
		var err := ValleyWakingSave.validate(dd)
		if err != "":
			return {"ok": false, "error": "valley_waking[%d]: %s" % [slot, err]}
		_slots[slot] = dd.duplicate(true)
		restored[slot] = dd.duplicate(true)
		return {"ok": true, "error": ""}


static func make_slot(rec: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if rec.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_waking_save.gd make_slot:80")
	var out := {"schema_version": SCHEMA_VERSION, "first": int(rec["first"]), "last": int(rec["last"]), "over": {}}
	zzt = LoadTrace.zz(zzt, "valley_waking_save.gd make_slot:81")
	var o: Dictionary = rec.get("over", {})
	zzt = LoadTrace.zz(zzt, "valley_waking_save.gd make_slot:82")
	if not o.is_empty():
		var w := {"stage": String(o["stage"]), "mode": String(o["mode"]), "src": String(o["src"]), "grp": String(o["grp"])}
		for k: String in INTS:
			w[k] = int(o[k])
		for k: String in TEXTS:
			w[k] = String(o[k]).left(TEXT_MAX)
		out["over"] = w
	zzt = LoadTrace.zz(zzt, "valley_waking_save.gd make_slot:89")
	return out


## The live record from a validated save (JSON's numbers whole again).
static func read_slot(d: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return make_slot(d)


static func validate(d: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	if not ValleyLandSave._whole(d.get("schema_version")) or int(d["schema_version"]) != SCHEMA_VERSION:
		return "unsupported schema_version"
	zzt = LoadTrace.zz(zzt, "valley_waking_save.gd validate:100")
	for k: String in ["first", "last"]:
		if not ValleyLandSave._whole(d.get(k)) or int(d[k]) < -1:
			return "%s must be a night's number" % k  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_waking_save.gd validate:103")
	if not (d.get("over") is Dictionary):
		return "over must be a Dictionary"  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_waking_save.gd validate:105")
	var o: Dictionary = d["over"]
	zzt = LoadTrace.zz(zzt, "valley_waking_save.gd validate:106")
	if o.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "valley_waking_save.gd validate:108")
	if not (o.get("stage") in STAGES) or not (o.get("mode") in MODES) or not (o.get("src") in SOURCES) or not (o.get("grp") in GROUPS):
		return "over's stage, mode, src or grp is not known"  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_waking_save.gd validate:110")
	for k: String in INTS:
		if not ValleyLandSave._whole(o.get(k)) or int(o[k]) < 0:
			return "over.%s must be a whole number" % k  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_waking_save.gd validate:113")
	for k: String in TEXTS:
		if not (o.get(k) is String) or String(o[k]).length() > TEXT_MAX:
			return "over.%s must be a short text" % k  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_waking_save.gd validate:116")
	if int(o["total"]) < 1 or int(o["total"]) > 1440 or int(o["slept"]) > int(o["total"]) or int(o["woke"]) >= int(o["wake"]) or int(o["wake"]) - int(o["woke"]) > 1440:
		return "over's hours do not fit in a night"  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_waking_save.gd validate:118")
	return ""


# ------------------------------------------------------------------ ValleySession hooks

static func register(session: Object) -> void:
	var zzt := Time.get_ticks_usec()
	session.get(&"game_session").call(&"register_subsystem", "valley_waking", adapter_of(session))


static func adapter_of(session: Object) -> Adapter:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_waking_save.gd adapter_of:130")
	var have: Variant = session.get_meta(&"n_waking_save") if session.has_meta(&"n_waking_save") else null
	zzt = LoadTrace.zz(zzt, "valley_waking_save.gd adapter_of:131")
	if have is Adapter:
		return have as Adapter
	zzt = LoadTrace.zz(zzt, "valley_waking_save.gd adapter_of:133")
	var a := Adapter.new()
	zzt = LoadTrace.zz(zzt, "valley_waking_save.gd adapter_of:134")
	session.set_meta(&"n_waking_save", a)
	zzt = LoadTrace.zz(zzt, "valley_waking_save.gd adapter_of:135")
	return a


static func begin_load(session: Object) -> void:
	var zzt := Time.get_ticks_usec()
	var a := adapter_of(session)
	zzt = LoadTrace.zz(zzt, "valley_waking_save.gd begin_load:140")
	if a != null:
		a.begin_staged_load()
