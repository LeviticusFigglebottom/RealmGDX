class_name ValleyPeopleSave
extends RefCounted
## WS5b save adapters for the Living Valley's people and quest loop (docs/slice/ws5b/README.md), on the GameSession
## subsystem protocol like WS7's ValleyEconomySave, so the quick save, the autosave ring and Continue carry them:
##   - PeopleAdapter  ("CRIM", mixed, shared section): Belorgard's PersonStore (persons, memories, rumours, the watch's
##     warrants and goals, the inbox and journal), the DialogueService's per-player memories, the BarkDirector's
##     cooldowns, the slot -> Person map and the deed log (ValleyDeeds); and the Crime page's CcSession.
##   - BoardAdapter   ("NOTB", mixed, shared section): the notice board's proclamations and what it has seen
##     (ValleyQuestBoard), and the M5 director with its beat engine (SituationDensityDirector.to_save_dict).
##   - CouncilAdapter ("ECON", mixed, shared section): the Council page's counting houses (M8Session.to_save_dict).
## The objects these hold are rebuilt when a save is read into a fresh session, so each adapter stages what it read;
## ValleySession.load_valley calls apply_staged() once the Chronicle is committed, and ensure_hub_models() applies the
## Council and Crime state when it builds those models.
##
## Payloads are JSON (the envelope's canonical JSON). Types JSON lacks are written as small tagged objects by
## `encode()` ({"$v": kind, ...}: StringName, float bits, vectors, packed arrays, typed arrays, int-keyed
## dictionaries, script objects such as DialogueMemory), so a store read back is the same store, byte for byte.

const SCHEMA_VERSION := 1
const TAG := "$v"

## PersonStore fields that are data tables loaded by its constructor, not state.
const STORE_SKIP := ["quirk_reg", "activities"]
## Fields of the dialogue and bark objects that point at other objects (rebuilt with them) or at the scene.
const SVC_SKIP := ["store", "grammar", "witness_fn", "skill_book"]      # (the skill book is the session's: SkHooksPresence hands it over)


# ------------------------------------------------------------------ the codec

## A JSON-safe copy of `v` that `decode()` turns back into the same Variant (types, key types, typed arrays).
## Fails (ok = false) on what cannot be saved: Callables, nodes, objects without a script.
static func encode(v: Variant, depth: int = 0) -> Dictionary:
	if depth > 64:
		return {"ok": false, "error": "nesting too deep"}
	match typeof(v):
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_STRING:
			return {"ok": true, "v": v}
		TYPE_FLOAT:
			return {"ok": true, "v": {TAG: "f", "d": _fbits(float(v))}}
		TYPE_STRING_NAME:
			return {"ok": true, "v": {TAG: "sn", "d": String(v)}}
		TYPE_VECTOR2, TYPE_VECTOR3, TYPE_VECTOR4, TYPE_COLOR, TYPE_QUATERNION:
			var comps: Array = []
			var n: int = {TYPE_VECTOR2: 2, TYPE_VECTOR3: 3, TYPE_VECTOR4: 4, TYPE_COLOR: 4, TYPE_QUATERNION: 4}[typeof(v)]
			for i in n:
				comps.append(_fbits(float(v[i])))
			return {"ok": true, "v": {TAG: "vf", "t": typeof(v), "d": comps}}
		TYPE_VECTOR2I, TYPE_VECTOR3I, TYPE_VECTOR4I:
			var ic: Array = []
			var ni: int = {TYPE_VECTOR2I: 2, TYPE_VECTOR3I: 3, TYPE_VECTOR4I: 4}[typeof(v)]
			for i in ni:
				ic.append(int(v[i]))
			return {"ok": true, "v": {TAG: "vi", "t": typeof(v), "d": ic}}
		TYPE_PACKED_BYTE_ARRAY:
			return {"ok": true, "v": {TAG: "pb", "d": Marshalls.raw_to_base64(v)}}
		TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY:
			return {"ok": true, "v": {TAG: "pi", "t": typeof(v), "d": Array(v)}}
		TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_FLOAT64_ARRAY:
			var fl: Array = []
			for x: float in v:
				fl.append(_fbits(x))
			return {"ok": true, "v": {TAG: "pf", "t": typeof(v), "d": fl}}
		TYPE_PACKED_STRING_ARRAY:
			return {"ok": true, "v": {TAG: "ps", "d": Array(v)}}
		TYPE_PACKED_VECTOR2_ARRAY, TYPE_PACKED_VECTOR3_ARRAY, TYPE_PACKED_COLOR_ARRAY, TYPE_PACKED_VECTOR4_ARRAY:
			var items: Array = []
			for it: Variant in v:
				var e := encode(it, depth + 1)
				if not bool(e.ok):
					return e
				items.append(e.v)
			return {"ok": true, "v": {TAG: "pv", "t": typeof(v), "d": items}}
		TYPE_ARRAY:
			var arr: Array = v
			var out: Array = []
			for it2: Variant in arr:
				var e2 := encode(it2, depth + 1)
				if not bool(e2.ok):
					return e2
				out.append(e2.v)
			if arr.is_typed():
				var scr: Script = arr.get_typed_script()
				return {"ok": true, "v": {TAG: "ta", "t": arr.get_typed_builtin(), "c": String(arr.get_typed_class_name()),
					"s": scr.resource_path if scr != null else "", "d": out}}
			return {"ok": true, "v": out}
		TYPE_DICTIONARY:
			var d: Dictionary = v
			var pairs: Array = []
			for k: Variant in d:
				var ek := encode(k, depth + 1)
				if not bool(ek.ok):
					return ek
				var ev := encode(d[k], depth + 1)
				if not bool(ev.ok):
					return ev
				pairs.append([ek.v, ev.v])
			return {"ok": true, "v": {TAG: "d", "d": pairs}}
		TYPE_OBJECT:
			var o: Object = v
			if o is Node or o.get_script() == null or (o.get_script() as Script).resource_path == "":
				return {"ok": false, "error": "cannot save an object of class %s" % o.get_class()}
			var cap := capture(o, [])
			if not bool(cap.ok):
				return cap
			return {"ok": true, "v": {TAG: "o", "s": (o.get_script() as Script).resource_path, "d": cap.v}}
	return {"ok": false, "error": "cannot save a %s" % type_string(typeof(v))}


## The Variant `encode()` wrote.
static func decode(v: Variant) -> Variant:
	if v is Array:
		var out: Array = []
		for it: Variant in v:
			out.append(decode(it))
		return out
	if not (v is Dictionary):
		return v
	var d: Dictionary = v
	match String(d.get(TAG, "")):
		"f":
			return _bitsf(int(d.d))
		"sn":
			return StringName(String(d.d))
		"vf":
			var c: Array = (d.d as Array).map(func(b: Variant) -> float: return _bitsf(int(b)))
			match int(d.t):
				TYPE_VECTOR2: return Vector2(c[0], c[1])
				TYPE_VECTOR3: return Vector3(c[0], c[1], c[2])
				TYPE_VECTOR4: return Vector4(c[0], c[1], c[2], c[3])
				TYPE_COLOR: return Color(c[0], c[1], c[2], c[3])
				TYPE_QUATERNION: return Quaternion(c[0], c[1], c[2], c[3])
		"vi":
			var ic: Array = d.d
			match int(d.t):
				TYPE_VECTOR2I: return Vector2i(int(ic[0]), int(ic[1]))
				TYPE_VECTOR3I: return Vector3i(int(ic[0]), int(ic[1]), int(ic[2]))
				TYPE_VECTOR4I: return Vector4i(int(ic[0]), int(ic[1]), int(ic[2]), int(ic[3]))
		"pb":
			return Marshalls.base64_to_raw(String(d.d))
		"pi":
			return PackedInt32Array(d.d) if int(d.t) == TYPE_PACKED_INT32_ARRAY else PackedInt64Array(d.d)
		"pf":
			var fl: Array = (d.d as Array).map(func(b: Variant) -> float: return _bitsf(int(b)))
			return PackedFloat32Array(fl) if int(d.t) == TYPE_PACKED_FLOAT32_ARRAY else PackedFloat64Array(fl)
		"ps":
			return PackedStringArray(d.d)
		"pv":
			var its: Array = decode(d.d)
			match int(d.t):
				TYPE_PACKED_VECTOR2_ARRAY: return PackedVector2Array(its)
				TYPE_PACKED_VECTOR3_ARRAY: return PackedVector3Array(its)
				TYPE_PACKED_COLOR_ARRAY: return PackedColorArray(its)
				TYPE_PACKED_VECTOR4_ARRAY: return PackedVector4Array(its)
		"ta":
			var scr: Script = load(String(d.s)) as Script if String(d.s) != "" else null
			return Array(decode(d.d), int(d.t), StringName(String(d.c)), scr)
		"d":
			var out_d := {}
			for p: Array in d.d:
				out_d[decode(p[0])] = decode(p[1])
			return out_d
		"o":
			var sc: Script = load(String(d.s)) as Script
			if sc == null:
				return null
			var obj: Object = sc.new()
			restore(obj, d.d)
			return obj
	# A plain JSON object that was not one of ours (never written by encode, kept for safety).
	var plain := {}
	for k: Variant in d:
		plain[k] = decode(d[k])
	return plain


## Every script variable of `obj` except `skip` (and Callables, which belong to the scene), encoded.
static func capture(obj: Object, skip: Array) -> Dictionary:
	var out := {}
	for p: Dictionary in obj.get_property_list():
		if (int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE) == 0:
			continue
		var nm := String(p.name)
		if nm in skip:
			continue
		var val: Variant = obj.get(nm)
		if val is Callable or val is Signal:
			continue
		var e := encode(val)
		if not bool(e.ok):
			return {"ok": false, "error": "%s.%s: %s" % [obj.get_class(), nm, String(e.error)]}
		out[nm] = e.v
	return {"ok": true, "v": out}


## Writes captured variables back onto `obj` (variables it no longer has are ignored).
static func restore(obj: Object, d: Dictionary) -> void:
	var have := {}
	for p: Dictionary in obj.get_property_list():
		if (int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE) != 0:
			have[String(p.name)] = true
	for nm: String in d:
		if have.has(nm):
			obj.set(nm, decode(d[nm]))


static func _fbits(f: float) -> int:
	var b := PackedFloat64Array([f]).to_byte_array()
	return b.decode_s64(0)


static func _bitsf(i: int) -> float:
	var b := PackedByteArray()
	b.resize(8)
	b.encode_s64(0, i)
	return b.decode_double(0)


## Canonical text of a captured state (tests: byte-exact comparisons).
static func canonical(state: Dictionary) -> String:
	return RealmRng.canonical_json(state, false)


# ------------------------------------------------------------------ ValleyDeeds

## Belorgard's people as they stand: {} when they were never built (a fresh journey that has not met anyone).
static func capture_people(deeds: Object) -> Dictionary:
	if deeds == null or deeds.get(&"store") == null:
		return {}
	var st := capture(deeds.store, STORE_SKIP)
	var dg := capture(deeds.dialogue, SVC_SKIP) if deeds.dialogue != null else {"ok": true, "v": {}}
	var bk := capture(deeds.barks, SVC_SKIP) if deeds.barks != null else {"ok": true, "v": {}}
	var sl := encode(deeds.slots)
	var lg := encode(deeds.log)
	for r: Dictionary in [st, dg, bk, sl, lg]:
		if not bool(r.ok):
			push_warning("ValleyPeopleSave: %s" % String(r.error))
			return {}
	return {"store_seed": int(deeds.store_seed), "store": st.v, "dialogue": dg.v, "barks": bk.v, "slots": sl.v, "log": lg.v}


## Puts captured people back on `deeds` (built at the store's own seed, then every variable restored).
static func restore_people(deeds: Object, d: Dictionary) -> String:
	if deeds == null:
		return "no ValleyDeeds"
	if d.is_empty() or not d.has("store"):
		return ""
	deeds.store = null
	deeds.ensure()                       # a store, DialogueService and BarkDirector of this build's code
	deeds.store_seed = int(d.get("store_seed", deeds.store_seed))
	restore(deeds.store, d["store"])
	restore(deeds.dialogue, d.get("dialogue", {}))
	restore(deeds.barks, d.get("barks", {}))
	deeds.slots = decode(d.get("slots", {"$v": "d", "d": []}))
	deeds.log = decode(d.get("log", []))
	deeds._granary_cache.clear()
	return ""


# ------------------------------------------------------------------ ValleyQuestBoard

const BOARD_FIELDS := ["proclamations", "_seen_closed", "_density_joined", "_open_seen", "town_work", "asked_state"]


static func capture_board(board: Object) -> Dictionary:
	if board == null:
		return {}
	var out := {}
	for f: String in BOARD_FIELDS:
		var e := encode(board.get(f))
		if not bool(e.ok):
			push_warning("ValleyPeopleSave: board.%s: %s" % [f, String(e.error)])
			return {}
		out[f] = e.v
	if board.density != null:
		out["density"] = board.density.to_save_dict()
	return out


static func restore_board(board: Object, d: Dictionary) -> String:
	if board == null or d.is_empty():
		return ""
	for f: String in BOARD_FIELDS:
		if d.has(f):
			board.set(f, decode(d[f]))
		elif f in ["town_work", "asked_state"]:
			board.set(f, {})                 # a save from before them: the town's work is drawn anew
	if d.has("density"):
		board.density = null
		var sess: Object = board.session
		var dd: Object = board.ensure_density()
		if dd == null:
			return "the M5 director could not be built"
		var r: Dictionary = dd.from_dict(d["density"])
		if not bool(r.get("ok", false)):
			board.density = null
			return "M5 director: %s" % String(r.get("error", ""))
		if sess != null and sess.get(&"notice_feed") != null:
			dd.attach_notice_feed(sess.notice_feed)
	return ""


# ------------------------------------------------------------------ the adapters

class _Staged extends RefCounted:
	var _session: Object
	var staged: Dictionary = {}          # read by the last load, until apply_staged()
	var has_staged := false

	func _init(p_session: Object) -> void:
		_session = p_session

	func save_chunk_scope() -> String:
		return "mixed"

	func begin_staged_load() -> void:
		staged = {}
		has_staged = false

	func _stage(d: Variant, tag: String) -> Dictionary:
		if not (d is Dictionary):
			return {"ok": false, "error": "%s shared section is not a Dictionary" % tag}
		if int((d as Dictionary).get("schema_version", -1)) != SCHEMA_VERSION:
			return {"ok": false, "error": "%s: unsupported schema_version" % tag}
		staged = (d as Dictionary).duplicate(true)
		has_staged = true
		return {"ok": true, "error": ""}


class PeopleAdapter extends _Staged:
	func save_chunk_tag() -> String:
		return "CRIM"

	func save_shared_dict() -> Dictionary:
		var out := {"schema_version": SCHEMA_VERSION}
		var people := ValleyPeopleSave.capture_people(_session.get(&"deeds"))
		if people.is_empty() and has_staged:
			people = staged.get("people", {})
		out["people"] = people
		var cc: Variant = _session.get(&"hub_cc")
		if cc != null:
			out["crime_page"] = (cc as Object).call(&"to_save_dict")
		elif has_staged and staged.has("crime_page"):
			out["crime_page"] = staged["crime_page"]
		return out

	func load_shared_dict(d: Variant) -> Dictionary:
		return _stage(d, "CRIM.valley_people")


class BoardAdapter extends _Staged:
	func save_chunk_tag() -> String:
		return "NOTB"

	func save_shared_dict() -> Dictionary:
		var out := {"schema_version": SCHEMA_VERSION}
		out["board"] = ValleyPeopleSave.capture_board(_session.get(&"quest_board"))
		return out

	func load_shared_dict(d: Variant) -> Dictionary:
		return _stage(d, "NOTB.valley_board")


class CouncilAdapter extends _Staged:
	func save_chunk_tag() -> String:
		return "ECON"

	func save_shared_dict() -> Dictionary:
		var out := {"schema_version": SCHEMA_VERSION}
		var m8: Variant = _session.get(&"hub_m8")
		if m8 != null:
			out["council"] = (m8 as Object).call(&"to_save_dict")
		elif has_staged and staged.has("council"):
			out["council"] = staged["council"]
		return out

	func load_shared_dict(d: Variant) -> Dictionary:
		return _stage(d, "ECON.valley_council")


## The Council page's political verbs (ValleySession.hub_notables / hub_political, RankGatedPoliticalActions): section
## 255 the shared notables sim and the lobby tallies (PoliticalActions.save_shared_dict), each slot's section its own
## political ledger (favours, endorsements, plots joined, coin spent; PoliticalActions.to_slot_save_dict). The model
## is built lazily from the Chronicle, so a load stages what it read and ValleySession._ensure_hub_politics applies it
## (apply_politics) when it builds the model. The council's motions and enacted policies are the FactionLedger's
## (PROG, progression).
class PoliticsAdapter extends _Staged:
	var staged_slots: Dictionary = {}    # slot -> the slot section read by the last load

	func save_chunk_tag() -> String:
		return "NOTB"

	func begin_staged_load() -> void:
		super()
		staged_slots = {}

	func _pol() -> Object:
		var p: Variant = _session.get(&"hub_political")
		return p as Object if p != null else null

	func save_shared_dict() -> Dictionary:
		var out := {"schema_version": SCHEMA_VERSION}
		var pol := _pol()
		if pol != null:
			out["politics"] = pol.call(&"save_shared_dict")
		elif has_staged and staged.has("politics"):
			out["politics"] = staged["politics"]
		return out

	func load_shared_dict(d: Variant) -> Dictionary:
		return _stage(d, "NOTB.valley_politics")

	func to_dict(slot: int) -> Dictionary:
		var pol := _pol()
		if pol != null:
			var ledgers: Variant = pol.get(&"slot_ledgers")
			return pol.call(&"to_slot_save_dict", slot) if ledgers is Dictionary and (ledgers as Dictionary).has(slot) else {}
		return (staged_slots.get(slot, {}) as Dictionary).duplicate(true)

	func from_dict(slot: int, d: Variant) -> Dictionary:
		if not (d is Dictionary):
			return {"ok": false, "error": "NOTB[%d].valley_politics is not a Dictionary" % slot}
		if (d as Dictionary).is_empty():
			staged_slots.erase(slot)
		else:
			staged_slots[slot] = (d as Dictionary).duplicate(true)
		return {"ok": true, "error": ""}


# ------------------------------------------------------------------ ValleySession hooks

## The three adapters, registered on `session.game_session` (ValleySession._register_session_subsystems).
static func register(session: Object) -> void:
	var gs: Object = session.get(&"game_session")
	var have: Variant = session.get_meta(&"ws5b_save") if session.has_meta(&"ws5b_save") else null
	if not (have is Dictionary):
		have = {"people": PeopleAdapter.new(session), "board": BoardAdapter.new(session), "council": CouncilAdapter.new(session)}
		session.set_meta(&"ws5b_save", have)
	if not (have as Dictionary).has("politics"):
		(have as Dictionary)["politics"] = PoliticsAdapter.new(session)
	gs.call(&"register_subsystem", "valley_people", have["people"])
	gs.call(&"register_subsystem", "valley_board", have["board"])
	gs.call(&"register_subsystem", "valley_council", have["council"])
	gs.call(&"register_subsystem", "valley_politics", have["politics"])


static func _adapters(session: Object) -> Dictionary:
	var have: Variant = session.get_meta(&"ws5b_save") if session.has_meta(&"ws5b_save") else null
	return have if have is Dictionary else {}


## At the start of a load (nothing read yet).
static func begin_load(session: Object) -> void:
	for a: _Staged in _adapters(session).values():
		a.begin_staged_load()


## After a load committed the Chronicle: the people and the board as they were saved (a save without them keeps the
## people rebuilt from that day, as before). Returns the first error, or "".
static func apply_staged(session: Object) -> String:
	var ad := _adapters(session)
	var err := ""
	var pa: _Staged = ad.get("people")
	if pa != null and pa.has_staged:
		err = restore_people(session.get(&"deeds"), pa.staged.get("people", {}))
		pa.staged.erase("people")
		pa.has_staged = pa.staged.has("crime_page")      # the Crime page waits for ensure_hub_models
	var ba: _Staged = ad.get("board")
	if ba != null and ba.has_staged:
		var e2 := restore_board(session.get(&"quest_board"), ba.staged.get("board", {}))
		if err == "":
			err = e2
		ba.begin_staged_load()
	return err


## ValleySession.ensure_hub_models, right after it builds the Council (M8Session) or Crime (CcSession) model: the
## saved state replaces the fresh one. Returns the first error, or "".
static func apply_hub(session: Object) -> String:
	var ad := _adapters(session)
	var err := ""
	var ca: _Staged = ad.get("council")
	var m8: Variant = session.get(&"hub_m8")
	if ca != null and ca.has_staged and ca.staged.has("council") and m8 != null:
		var r: Dictionary = (m8 as Object).call(&"from_save_dict", ca.staged["council"])
		if not bool(r.get("ok", false)):
			err = "Council: %s" % String(r.get("error", ""))
		ca.begin_staged_load()
	var pa: _Staged = ad.get("people")
	var cc: Variant = session.get(&"hub_cc")
	if pa != null and pa.has_staged and pa.staged.has("crime_page") and cc != null:
		var r2: Dictionary = (cc as Object).call(&"from_save_dict", pa.staged["crime_page"])
		if not bool(r2.get("ok", false)) and err == "":
			err = "Crime page: %s" % String(r2.get("error", ""))
		pa.begin_staged_load()
	return err


## ValleySession._ensure_hub_politics, right after it builds the Council page's political verbs: the saved notables,
## lobby tallies and each slot's political ledger replace the fresh ones. Returns the first error, or "".
static func apply_politics(session: Object) -> String:
	var pa: Variant = _adapters(session).get("politics")
	var pol: Variant = session.get(&"hub_political")
	if not (pa is PoliticsAdapter) or pol == null:
		return ""
	var a: PoliticsAdapter = pa
	if not a.has_staged and a.staged_slots.is_empty():
		return ""
	var err := ""
	if a.has_staged and a.staged.has("politics"):
		var r: Dictionary = (pol as Object).call(&"load_shared_dict", a.staged["politics"])
		if not bool(r.get("ok", false)):
			err = "Council politics: %s" % String(r.get("error", ""))
	if err == "":
		var ks := a.staged_slots.keys()
		ks.sort()
		for s_v: Variant in ks:
			var r2: Dictionary = (pol as Object).call(&"from_slot_save_dict", int(s_v), a.staged_slots[s_v])
			if not bool(r2.get("ok", false)):
				err = "Council politics[%d]: %s" % [int(s_v), String(r2.get("error", ""))]
				break
	a.begin_staged_load()
	return err
