class_name GameSession
extends RefCounted
## Unified multiplayer-ready session container (docs/INTEGRATION_PLAN.md §2 Step 0, docs/MULTIPLAYER_READY.md).
##
## Owns:
##   - world_seed, world_id, theme_id, preset_name, ironman flag
##   - chronicle (real native GDExtension Chronicle object)
##   - slots (PlayerSlots)
##   - bus (CommandBus)
##   - save_game (SaveGame)
##   - notice_feed (NoticeFeed)
##   - runtime config override validation against data/config/schema.json
##   - registered subsystems (join_slot / leave_slot fan-out + chunk save/load)
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO static mutable player state.

const GAME_BUILD := "realmgdx-step0"

var world_seed: int = 0
var world_id: String = ""
var theme_id: String = ThemeData.DEFAULT_ID:
	set(value):
		theme_id = value
		ThemeData.set_active(value)   # theme data reads follow the session's theme (docs/prod/theme/AUDIT.md)
var preset_name: String = "old_empire"
var ironman: bool = false
var config_overrides: Dictionary = {}

var chronicle: Object = null
var slots: PlayerSlots
var bus: CommandBus
var save_game: SaveGame
var notice_feed: NoticeFeed

var _subsystems: Dictionary = {}       # name (String) -> subsystem Object
var _subsystem_order: Array[String] = []


## What a save held for a store nobody had registered when it was read. It stands in the store's place: it is written again as it
## came, and handed over when the store registers after all. (Dropped, the next save wrote the store out empty: a player who
## continued lost what he had learnt of magic, 31 December.)
class Unclaimed:
	extends RefCounted
	var tag := ""
	var section := ""
	var shared: Variant = null
	var by_slot: Dictionary = {}
	var world: Variant = null

	func save_chunk_tag() -> String:
		return tag

	func save_section_tag() -> String:
		return section

	func to_dict(slot: int = -1) -> Dictionary:
		var d: Variant = world if slot < 0 else by_slot.get(slot)
		return (d as Dictionary).duplicate(true) if d is Dictionary else {}

	func save_shared_dict() -> Dictionary:
		return (shared as Dictionary).duplicate(true) if shared is Dictionary else {}

	func from_dict(a: Variant, b: Variant = null) -> void:
		if a is int:
			by_slot[a] = b
		else:
			world = a

	func load_shared_dict(d: Variant) -> void:
		shared = d

	func hand_over(sub: Object) -> void:
		if not sub.has_method(&"save_chunk_tag") or String(sub.call(&"save_chunk_tag")) != tag:
			return
		if shared != null and sub.has_method(&"load_shared_dict"):
			sub.call(&"load_shared_dict", shared)
		if not sub.has_method(&"from_dict"):
			return
		if world != null:
			sub.call(&"from_dict", world)
		for s: Variant in by_slot:
			var res: Variant = sub.call(&"from_dict", int(s), by_slot[s])
			if res is Dictionary and not bool((res as Dictionary).get("ok", true)):
				push_warning("GameSession: %s" % str((res as Dictionary).get("error", "")))


var _chronicle_ready: bool = false
var _chronicle_threads: int = 0
var _schema_cache: Dictionary = {}
var _schema_cache_path: String = ""
## Called before anything of this session is read for a save: whoever holds a change half made (hours passing behind a
## card, ValleyPassage) finishes it here, so no file holds half of it.
var before_save: Callable = Callable()
var _biome_ids_cache: Array[String] = []


func set_threads(n: int) -> void:
	_chronicle_threads = maxi(0, n)
	if chronicle != null and chronicle.has_method(&"set_threads"):
		chronicle.call(&"set_threads", _chronicle_threads)


func _init(p_seed: int = 0, p_world_id: String = "", auto_load_feed: bool = true) -> void:
	world_seed = p_seed
	world_id = p_world_id if p_world_id != "" else ("world-%s" % RealmRng.to_hex64(p_seed))
	if ClassDB.class_exists(&"Chronicle"):
		chronicle = ClassDB.instantiate(&"Chronicle")
	slots = PlayerSlots.new()
	bus = CommandBus.new(slots)
	bus.chronicle = chronicle
	save_game = SaveGame.new()
	notice_feed = NoticeFeed.new(auto_load_feed)


func is_chronicle_ready() -> bool:
	return _chronicle_ready and chronicle != null


## Initializes the live native Chronicle world after validating all config overrides against schema.json.
func create_world(
	seed_val: int,
	preset: String = "old_empire",
	overrides: Dictionary = {},
	schema_path_override: String = ""
) -> Dictionary:
	if chronicle == null:
		return {"ok": false, "error": "Chronicle GDExtension class is not registered"}
	if preset.strip_edges() == "" or preset.find("/") >= 0 or preset.find("\\") >= 0 or preset.find("..") >= 0 or preset.find(":") >= 0:
		return {"ok": false, "error": "invalid preset name: %s" % preset}
	var sp := schema_path_override if schema_path_override != "" else DataRoot.schema_path()
	var pp := DataRoot.preset_path(preset)
	if not FileAccess.file_exists(sp):
		return {"ok": false, "error": "schema not found: %s" % sp}
	if not FileAccess.file_exists(pp):
		return {"ok": false, "error": "preset not found: %s" % pp}

	var val := validate_config_overrides(overrides, sp)
	if not bool(val["ok"]):
		return {"ok": false, "error": "; ".join(val["errors"]), "errors": val["errors"], "warnings": val["warnings"]}

	# Convert validated overrides to String values for Chronicle.create_with()
	var knobs_meta: Dictionary = _schema_cache.get("knobs", {})
	var sets := {}
	for k in overrides.keys():
		var ks := String(k)
		var ktype := String((knobs_meta.get(ks, {}) as Dictionary).get("type", ""))
		var v: Variant = overrides[k]
		if v is bool:
			sets[ks] = "true" if v else "false"
		elif ktype == "int" and v is float:
			sets[ks] = str(int(round(float(v))))
		elif v is Array or v is Dictionary:
			sets[ks] = RealmRng.canonical_json(v)
		else:
			sets[ks] = str(v)

	# Stage on a fresh Chronicle if already booted so a failed create_world never clobbers live state
	var target_chron: Object = chronicle
	var staged := false
	if _chronicle_ready and ClassDB.class_exists(&"Chronicle"):
		target_chron = ClassDB.instantiate(&"Chronicle")
		if _chronicle_threads > 0 and target_chron.has_method(&"set_threads"):
			target_chron.call(&"set_threads", _chronicle_threads)
		staged = true

	var tell := CultureRegistry.told(preset, sets, sp)      # V174: packs' peoples and lands, as far as this generator takes them
	var ok := bool(target_chron.call(&"create_with", pp, seed_val, String(tell["schema"]), tell["sets"]))
	if not ok:
		var cerr := String(target_chron.call(&"get_error")) if target_chron.has_method(&"get_error") else "Chronicle.create_with failed"
		return {"ok": false, "error": cerr, "errors": [cerr], "warnings": val["warnings"]}

	CultureRegistry.begin(tell["plan"])
	if staged:
		chronicle = target_chron
		bus.chronicle = chronicle
	world_seed = int(chronicle.call(&"get_seed")) if chronicle.has_method(&"get_seed") else seed_val
	preset_name = preset
	config_overrides = overrides.duplicate(true)
	ironman = bool(overrides.get("combat.permadeath", false))
	_chronicle_ready = true
	_forget_unclaimed()
	if world_id == "" or world_id.begins_with("world-0000000000000000"):
		world_id = "world-%s" % RealmRng.to_hex64(world_seed)

	return {
		"ok": true,
		"error": "",
		"seed": world_seed,
		"warnings": val["warnings"],
		"rule_report": String(chronicle.call(&"get_rule_report")) if chronicle.has_method(&"get_rule_report") else "",
	}


# ---- Runtime Config Override Validator (data/config/schema.json, docs/CONFIG_SCHEMA.md §7) ----
func _load_schema_for_validation(schema_path_override: String = "") -> Dictionary:
	var sp := schema_path_override if schema_path_override != "" else DataRoot.schema_path()
	if _schema_cache_path == sp and not _schema_cache.is_empty():
		return {"ok": true, "schema": _schema_cache, "biomes": _biome_ids_cache}
	var parsed: Variant = DataRoot.load_json(sp)
	if not (parsed is Dictionary):
		return {"ok": false, "error": "cannot read schema at %s" % sp}
	var root: Dictionary = parsed
	if not (root.get("knobs") is Array):
		return {"ok": false, "error": "schema missing knobs[]"}
	var by_key: Dictionary = {}
	for k_v in (root["knobs"] as Array):
		if k_v is Dictionary and k_v.has("key"):
			by_key[String(k_v["key"])] = CultureRegistry.open_rule(k_v)
	var biomes := DataRoot.biome_ids()      # packs' lands too (CultureRegistry.told keeps off the Chronicle what it cannot take)
	_schema_cache = {"root": root, "knobs": by_key, "aliases": root.get("requested_aliases", {})}
	_schema_cache_path = sp
	_biome_ids_cache = biomes
	return {"ok": true, "schema": _schema_cache, "biomes": _biome_ids_cache}


## Validates runtime config overrides against data/config/schema.json:
## checks unknown knobs, types, numeric range, enum/set options & unavailable options,
## int_range bounds, weights domain, biome_set ids, seed format, `divides` (e.g. days_per_season | 360),
## `multiple_of` (e.g. snapshot_interval_years), and `supported_range` warnings.
func validate_config_overrides(overrides: Dictionary, schema_path_override: String = "") -> Dictionary:
	var loaded := _load_schema_for_validation(schema_path_override)
	if not bool(loaded["ok"]):
		return {"ok": false, "errors": [String(loaded["error"])], "warnings": []}

	var sc: Dictionary = loaded["schema"]
	var knobs: Dictionary = sc["knobs"]
	var aliases: Dictionary = sc["aliases"]
	var biomes: Array[String] = loaded["biomes"]
	var errors: Array[String] = []
	var warnings: Array[String] = []

	var keys: Array[String] = []
	var seen_keys: Dictionary = {}
	for k in overrides.keys():
		if not (k is String or k is StringName):
			errors.append("knob key must be String, got %s (%s)" % [type_string(typeof(k)), str(k)])
			continue
		var ks := String(k)
		if seen_keys.has(ks):
			errors.append("duplicate knob key '%s'" % ks)
			continue
		seen_keys[ks] = true
		keys.append(ks)
	keys.sort()

	for key: String in keys:
		var v: Variant = overrides[key] if overrides.has(key) else overrides[StringName(key)]
		if not knobs.has(key):
			if aliases.has(key):
				errors.append("unknown knob '%s' (did you mean '%s'?)" % [key, String(aliases[key])])
			else:
				errors.append("unknown knob '%s'" % key)
			continue

		var kdef: Dictionary = knobs[key]
		var t := String(kdef.get("type", ""))
		var rng: Array = kdef.get("range", []) if kdef.get("range") is Array else []
		var ok := true

		match t:
			"bool":
				ok = v is bool
			"int":
				if v is bool or not (v is int or v is float):
					ok = false
				elif v is float:
					var fv := float(v)
					if not is_finite(fv) or fv != floor(fv) or fv < -float(RealmRng.MAX_JSON_SAFE_INT) or fv > float(RealmRng.MAX_JSON_SAFE_INT):
						ok = false
					else:
						v = int(fv)
				if ok:
					var iv := int(v)
					if rng.size() == 2 and (iv < int(rng[0]) or iv > int(rng[1])):
						ok = false
					if ok and kdef.has("divides"):
						var div_target := int(kdef["divides"])
						if iv <= 0 or (div_target % iv) != 0:
							errors.append("%s=%d must divide %d evenly" % [key, iv, div_target])
							continue
					if ok and kdef.has("multiple_of"):
						var mult := int(kdef["multiple_of"])
						if mult > 0 and (iv % mult) != 0:
							errors.append("%s=%d must be a multiple of %d" % [key, iv, mult])
							continue
			"float", "macro":
				if v is bool or not (v is int or v is float):
					ok = false
				else:
					var fv := float(v)
					if not is_finite(fv):
						ok = false
					elif rng.size() == 2 and (fv < float(rng[0]) or fv > float(rng[1])):
						ok = false
			"enum":
				var opts: Array = kdef.get("options", [])
				var unavail: Array = kdef.get("unavailable", [])
				if not (v is String or v is StringName):
					ok = false
				else:
					var sv := String(v)
					ok = (sv in opts) and not (sv in unavail)
			"set":
				var opts: Array = kdef.get("options", [])
				var unavail: Array = kdef.get("unavailable", [])
				if not (v is Array):
					ok = false
				else:
					var seen_s: Dictionary = {}
					for item in (v as Array):
						if not (item is String or item is StringName):
							ok = false
							break
						var s := String(item)
						if seen_s.has(s) or not (s in opts) or (s in unavail):
							ok = false
							break
						seen_s[s] = true
			"int_range":
				if not (v is Array) or (v as Array).size() != 2:
					ok = false
				else:
					var arr: Array = v
					if (arr[0] is bool) or (arr[1] is bool) or not (arr[0] is int) or not (arr[1] is int):
						ok = false
					else:
						var a := int(arr[0])
						var b := int(arr[1])
						ok = a <= b
						if ok and rng.size() == 2:
							ok = a >= int(rng[0]) and b <= int(rng[1])
			"weights":
				if not (v is Dictionary):
					ok = false
				else:
					var dom_v: Variant = kdef.get("domain", [])
					var valid_names: Array = biomes if (dom_v is String and String(dom_v) == "biome_registry") else (dom_v if dom_v is Array else [])
					var wd: Dictionary = v
					for wk in wd.keys():
						if not (wk is String or wk is StringName):
							ok = false
							break
						var wks := String(wk)
						var wv: Variant = wd[wk]
						if not (wks in valid_names) or (wv is bool) or not (wv is int or wv is float):
							ok = false
							break
						var wf := float(wv)
						if not is_finite(wf):
							ok = false
							break
						if rng.size() == 2 and (wf < float(rng[0]) or wf > float(rng[1])):
							ok = false
							break
			"biome_set":
				if (v is String or v is StringName) and String(v) == "all":
					ok = true
				elif v is Array:
					var seen_b: Dictionary = {}
					for item in (v as Array):
						if not (item is String or item is StringName):
							ok = false
							break
						var bs := String(item)
						if seen_b.has(bs) or not (bs in biomes):
							ok = false
							break
						seen_b[bs] = true
				else:
					ok = false
			"seed":
				if v is int and not (v is bool):
					ok = true
				elif v is String or v is StringName:
					var sv := String(v)
					if sv == "random":
						ok = true
					else:
						ok = _valid_seed_string(sv)
				else:
					ok = false
			_:
				errors.append("schema knob '%s' has unknown type '%s'" % [key, t])
				continue

		if not ok:
			errors.append("invalid value for %s (%s): %s" % [key, t, str(v)])
		elif kdef.has("supported_range") and (v is int or v is float) and not (v is bool):
			var sr: Array = kdef["supported_range"]
			var fv := float(v)
			if sr.size() == 2 and (fv < float(sr[0]) or fv > float(sr[1])):
				warnings.append("%s=%s outside supported_range [%s, %s]" % [key, str(v), str(sr[0]), str(sr[1])])

	return {"ok": errors.is_empty(), "errors": errors, "warnings": warnings}


static func _valid_seed_string(s: String) -> bool:
	if s.begins_with("0x") or s.begins_with("0X"):
		var h := s.substr(2)
		if h.length() < 1 or h.length() > 16:
			return false
		for i in h.length():
			var c := h.unicode_at(i)
			if not ((c >= 48 and c <= 57) or (c >= 65 and c <= 70) or (c >= 97 and c <= 102)):
				return false
		return true
	if s.length() < 1 or s.length() > 20:
		return false
	for i in s.length():
		var c := s.unicode_at(i)
		if c < 48 or c > 57:
			return false
	if s.length() == 20 and s > "18446744073709551615":
		return false
	return true


# ---- Subsystem registry & slot fan-out ----
## Registers a subsystem for join_slot / leave_slot fan-out and optional chunk persistence.
## Supported optional methods on `sub`:
##   - on_join_slot(slot: int, person_id: int, tick: int)
##   - on_leave_slot(slot: int)
##   - save_chunk_tag() -> String        (e.g. "QDIR", "LDGR", "DUNG", "BUBL", "WARB")
##   - save_chunk_scope() -> String      ("world" | "slot" | "mixed" | "bubl")
##   - to_dict(slot: int) / to_dict()    and from_dict(slot: int, d: Dictionary) / from_dict(d: Dictionary)
##   - save_shared_dict() / load_shared_dict(d: Dictionary)  (for "mixed" scope section 255)
func register_subsystem(sub_name: String, sub: Object) -> void:
	if sub_name == "" or sub == null:
		return
	if not _subsystems.has(sub_name):
		_subsystem_order.append(sub_name)
	var kept: Object = _subsystems.get(sub_name)
	_subsystems[sub_name] = sub
	if sub is Unclaimed:
		return
	if kept is Unclaimed:
		(kept as Unclaimed).hand_over(sub)
	elif sub.has_method(&"save_section_tag"):      # a sectioned chunk goes by its section, whatever the store is called
		var by_section := "%s/%s" % [sub.call(&"save_chunk_tag"), sub.call(&"save_section_tag")]
		if _subsystems.get(by_section) is Unclaimed:
			(_subsystems[by_section] as Unclaimed).hand_over(sub)
			unregister_subsystem(by_section)


func unregister_subsystem(sub_name: String) -> void:
	_subsystems.erase(sub_name)
	_subsystem_order.erase(sub_name)


func get_subsystem(sub_name: String) -> Object:
	var sub: Object = _subsystems.get(sub_name)
	return null if sub is Unclaimed else sub


## Names of the stores whose part of the last loaded save nobody has asked for.
func unclaimed() -> Array[String]:
	var out: Array[String] = []
	for sub_name: String in _subsystem_order:
		if _subsystems[sub_name] is Unclaimed:
			out.append(sub_name)
	return out


static var planted_drop := false      # tests only: as it was up to 31 December

func _forget_unclaimed() -> void:
	for sub_name: String in unclaimed():
		unregister_subsystem(sub_name)


## After a load: whatever the file holds under a name nobody is registered by is kept (Unclaimed); the last file's is let go.
func _keep_unclaimed(chunks_by_tag: Dictionary) -> void:
	_forget_unclaimed()
	if planted_drop:
		return
	for tag: String in chunks_by_tag:
		var spec := SaveGame.spec_of(tag)
		if spec.is_empty() or bool(spec["contract"]):
			continue
		var chunk: Dictionary = chunks_by_tag[tag]
		if not (spec["sections"] as Array).is_empty():
			var there: Array[String] = []
			for sub_name: String in _subsystem_order:
				var sub: Object = _subsystems[sub_name]
				if sub != null and sub.has_method(&"save_chunk_tag") and String(sub.call(&"save_chunk_tag")) == tag:
					there.append(String(sub.call(&"save_section_tag")) if sub.has_method(&"save_section_tag") else sub_name.to_upper().substr(0, 4))
			for stag: String in chunk.get("decoded_sections", {}):
				if not stag in there:
					_unclaimed_of("%s/%s" % [tag, stag], tag, stag).world = chunk["decoded_sections"][stag]
		elif String(spec["scope"]) in ["slot", "mixed"]:
			var secs: Dictionary = chunk.get("decoded_sections", {})
			for sk: String in secs:
				if not (secs[sk] is Dictionary):
					continue
				for sub_name: String in secs[sk]:
					if _claimed(sub_name, tag):
						continue
					var u := _unclaimed_of(sub_name, tag)
					if sk == str(SaveGame.SHARED_SECTION):
						u.shared = secs[sk][sub_name]
					else:
						u.by_slot[sk.to_int()] = secs[sk][sub_name]
		elif chunk.get("json") is Dictionary:
			for sub_name: String in chunk["json"]:
				if not _claimed(sub_name, tag):
					_unclaimed_of(sub_name, tag).world = chunk["json"][sub_name]


func _claimed(sub_name: String, tag: String) -> bool:
	return tag == "PLYR" and sub_name == "notice_feed" or _subsystems.has(sub_name) and not (_subsystems[sub_name] is Unclaimed)


func _unclaimed_of(sub_name: String, tag: String, section := "") -> Unclaimed:
	if not _subsystems.has(sub_name):
		var u := Unclaimed.new()
		u.tag = tag
		u.section = section
		register_subsystem(sub_name, u)
	return _subsystems[sub_name]


## Joins a player slot, registers with PlayerSlots, NoticeFeed, Chronicle (if ready), and all subsystems.
## Returns the assigned slot in 0..254, or -1 if `want_slot` is invalid (< -1 or >= 255) or slots are full.
func join_slot(person_id: int, settlement_id: int = 0, want_slot: int = -1, adopt_person: int = 0) -> int:
	if want_slot < -1 or want_slot >= SaveGame.SHARED_SECTION:
		return -1
	var tick := int(chronicle.call(&"get_tick")) if is_chronicle_ready() else 0
	var s := slots.join(person_id, tick, want_slot)
	if s < 0 or s >= SaveGame.SHARED_SECTION:
		slots.leave(s)
		return -1
	notice_feed.register_slot(s)
	if is_chronicle_ready() and chronicle.has_method(&"player_join"):
		chronicle.call(&"player_join", s, settlement_id, adopt_person)
	for sub_name: String in _subsystem_order:
		var sub: Object = _subsystems[sub_name]
		if sub != null and sub.has_method(&"on_join_slot"):
			sub.call(&"on_join_slot", s, person_id, tick)
	return s


## Leaves an active player slot and fans out to PlayerSlots, Chronicle (if ready), and all subsystems.
func leave_slot(slot: int, client_seq: int = 0) -> void:
	if slot < 0 or slot >= SaveGame.SHARED_SECTION or not slots.is_active(slot):
		return
	slots.leave(slot)
	if is_chronicle_ready() and chronicle.has_method(&"player_leave"):
		chronicle.call(&"player_leave", slot, client_seq)
	for sub_name: String in _subsystem_order:
		var sub: Object = _subsystems[sub_name]
		if sub != null and sub.has_method(&"on_leave_slot"):
			sub.call(&"on_leave_slot", slot)


func active_slot_ids() -> Array[int]:
	var out: Array[int] = []
	for row_v in slots.players():
		if row_v is Dictionary:
			out.append(int((row_v as Dictionary).get("slot", 0)))
	out.sort()
	return out


func _slot_count_for_save() -> int:
	var max_s := -1
	for s: int in active_slot_ids():
		if s > max_s:
			max_s = s
	for s: int in notice_feed.slot_ids():
		if s > max_s:
			max_s = s
	if is_chronicle_ready() and chronicle.has_method(&"players"):
		for row_v in (chronicle.call(&"players") as Array):
			if row_v is Dictionary:
				var cs := int((row_v as Dictionary).get("slot", 0))
				if cs > max_s:
					max_s = cs
	return maxi(1, max_s + 1)


# ---- Unified Save / Load through SaveGame ----
func _collect_game_chunks() -> Array:
	return encode_game_plan(_collect_game_plan())


## Cloud X: a save read ahead a part at a time while nothing moves (ValleyPassage, the tree paused behind the card): the
## parts read so far by key, null when nobody reads ahead. The next take_for_save(own) uses them up.
var _ahead: Variant = null
var _ahead_until := 0
var _ahead_short := false


## Reads on for about `budget_usec` (one part at least). True when the whole session is read. The caller vouches that the
## session does not change until the save is taken, or calls `drop_read_ahead`.
func read_ahead(budget_usec: int) -> bool:
	if _ahead == null:
		_ahead = {}
	_ahead_until = Time.get_ticks_usec() + budget_usec
	_ahead_short = false
	RealmRng.hold_encoding = true
	_collect_game_plan()
	RealmRng.hold_encoding = false
	_ahead_until = 0
	return not _ahead_short


func drop_read_ahead() -> void:
	_ahead = null


func _read_part(sub: Object, method: StringName, args: Array = []) -> Variant:
	if _ahead == null:
		return sub.callv(method, args)
	var key := "%d %s %s" % [sub.get_instance_id(), method, str(args)]
	if (_ahead as Dictionary).has(key):
		return _ahead[key]
	if _ahead_short:
		return {}
	var part: Variant = sub.callv(method, args)
	_ahead[key] = part
	_ahead_short = _ahead_until > 0 and Time.get_ticks_usec() > _ahead_until
	return part


## P1 perf: what the game layer puts in a save, as plain values: {tag, json: Dictionary} or {tag, slots | tags: [[key,
## Dictionary]]}. Taking it needs the main thread (every subsystem's to_dict); writing it as JSON (encode_game_plan) does not.
func _collect_game_plan() -> Array:
	var chunks: Array = []
	var slot_list: Array[int] = []
	var seen_slots: Dictionary = {}
	for s: int in active_slot_ids():
		seen_slots[s] = true
	for s: int in notice_feed.slot_ids():
		seen_slots[s] = true
	for k in seen_slots.keys():
		slot_list.append(int(k))
	slot_list.sort()

	# 1. PLYR chunk (per-slot UI/journal/notice_feed + any PLYR subsystem data)
	var plyr_sections: Array = []
	for s: int in slot_list:
		var slot_obj := {}
		if notice_feed.has_slot(s):
			slot_obj["notice_feed"] = _read_part(notice_feed, &"to_dict", [s])
		for sub_name: String in _subsystem_order:
			var sub: Object = _subsystems[sub_name]
			if sub != null and sub.has_method(&"save_chunk_tag") and String(sub.call(&"save_chunk_tag")) == "PLYR":
				if sub.has_method(&"to_dict"):
					slot_obj[sub_name] = _read_part(sub, &"to_dict", [s])
		plyr_sections.append([s, slot_obj])
	if not plyr_sections.is_empty():
		chunks.append({"tag": "PLYR", "slots": plyr_sections})

	# 2. Additional registered subsystems grouped by chunk tag
	var by_tag: Dictionary = {}
	for sub_name: String in _subsystem_order:
		var sub: Object = _subsystems[sub_name]
		if sub == null or not sub.has_method(&"save_chunk_tag"):
			continue
		var tag := String(sub.call(&"save_chunk_tag"))
		if tag == "" or tag == "PLYR":
			continue
		if not by_tag.has(tag):
			by_tag[tag] = []
		(by_tag[tag] as Array).append({"name": sub_name, "sub": sub})

	for tag: String in by_tag.keys():
		var spec := SaveGame.spec_of(tag)
		if spec.is_empty():
			continue
		var subs: Array = by_tag[tag]
		var scope := String(spec["scope"])
		var spec_secs: Array = spec["sections"]
		if not spec_secs.is_empty():
			var bsecs: Array = []
			for entry: Dictionary in subs:
				var sub: Object = entry["sub"]
				var stag := String(sub.call(&"save_section_tag")) if sub.has_method(&"save_section_tag") else String(entry["name"]).to_upper().substr(0, 4)
				if sub.has_method(&"to_dict"):
					bsecs.append([stag, _read_part(sub, &"to_dict")])
			if not bsecs.is_empty():
				chunks.append({"tag": tag, "tags": bsecs})
		elif scope == "slot" or scope == "mixed":
			var secs: Array = []
			if scope == "mixed":
				var shared_obj: Dictionary = {}
				for entry: Dictionary in subs:
					var sub: Object = entry["sub"]
					if sub.has_method(&"save_shared_dict"):
						shared_obj[String(entry["name"])] = _read_part(sub, &"save_shared_dict")
				if not shared_obj.is_empty():
					secs.append([SaveGame.SHARED_SECTION, shared_obj])
			for s: int in slot_list:
				var sobj: Dictionary = {}
				for entry: Dictionary in subs:
					var sub: Object = entry["sub"]
					if sub.has_method(&"to_dict"):
						sobj[String(entry["name"])] = _read_part(sub, &"to_dict", [s])
				if not sobj.is_empty():
					secs.append([s, sobj])
			if not secs.is_empty():
				chunks.append({"tag": tag, "slots": secs})
		else:
			var wobj: Dictionary = {}
			for entry: Dictionary in subs:
				var sub: Object = entry["sub"]
				if sub.has_method(&"to_dict"):
					wobj[String(entry["name"])] = _read_part(sub, &"to_dict")
			if not wobj.is_empty():
				chunks.append({"tag": tag, "json": wobj})

	chunks.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return SaveGame.chunk_order(String(a["tag"])) < SaveGame.chunk_order(String(b["tag"]))
	)
	return chunks


static func _sub_call_error(res: Variant, context: String) -> String:
	if res is Dictionary and (res as Dictionary).has("ok") and not bool((res as Dictionary)["ok"]):
		return "%s: %s" % [context, String((res as Dictionary).get("error", "failed"))]
	return ""


## The plan of _collect_game_plan as save chunks. Touches nothing else: safe on a worker thread.
static func encode_game_plan(plan: Array) -> Array:
	var chunks: Array = []
	for p: Dictionary in plan:
		var tag := String(p["tag"])
		if p.has("json"):
			chunks.append(SaveGame.make_json_chunk(tag, p["json"]))
			continue
		var secs: Array = []
		for sec: Array in p.get("slots", []):
			secs.append(SaveGame.slot_section(int(sec[0]), sec[1]))
		for sec2: Array in p.get("tags", []):
			secs.append(SaveGame.tag_section(String(sec2[0]), sec2[1]))
		chunks.append(SaveGame.make_sectioned_chunk(tag, secs))
	return chunks


func _snapshot_subsystems() -> Dictionary:
	var slot_list: Array[int] = active_slot_ids()
	for s: int in notice_feed.slot_ids():
		if not (s in slot_list):
			slot_list.append(s)
	slot_list.sort()
	var snaps: Dictionary = {}
	for sub_name: String in _subsystem_order:
		var sub: Object = _subsystems[sub_name]
		if sub == null or not sub.has_method(&"save_chunk_tag"):
			continue
		var tag := String(sub.call(&"save_chunk_tag"))
		if tag == "":
			continue
		var spec := SaveGame.spec_of(tag)
		var scope := String(spec.get("scope", "world"))
		var spec_secs: Array = spec.get("sections", [])
		var rec := {"tag": tag, "scope": scope, "is_tag_sec": not spec_secs.is_empty(), "shared": null, "per_slot": {}, "world": null}
		if not spec_secs.is_empty() or (scope != "slot" and scope != "mixed"):
			if sub.has_method(&"to_dict"):
				rec["world"] = sub.call(&"to_dict")
		else:
			if scope == "mixed" and sub.has_method(&"save_shared_dict"):
				rec["shared"] = sub.call(&"save_shared_dict")
			if sub.has_method(&"to_dict"):
				var ps: Dictionary = {}
				for s: int in slot_list:
					ps[s] = sub.call(&"to_dict", s)
				rec["per_slot"] = ps
		snaps[sub_name] = rec
	return snaps


## Every registered subsystem's save state as it stands (a caller's rollback point; restore_subsystems puts it back).
func snapshot_subsystems() -> Dictionary:
	return _snapshot_subsystems()


func restore_subsystems(snaps: Dictionary) -> void:
	_restore_subsystems(snaps)


func _restore_subsystems(snaps: Dictionary) -> void:
	for sub_name: String in _subsystem_order:
		if not snaps.has(sub_name):
			continue
		var sub: Object = _subsystems[sub_name]
		if sub == null:
			continue
		var rec: Dictionary = snaps[sub_name]
		if bool(rec["is_tag_sec"]) or (String(rec["scope"]) != "slot" and String(rec["scope"]) != "mixed"):
			if rec["world"] != null and sub.has_method(&"from_dict"):
				sub.call(&"from_dict", rec["world"])
		else:
			if rec["shared"] != null and sub.has_method(&"load_shared_dict"):
				sub.call(&"load_shared_dict", rec["shared"])
			var ps: Dictionary = rec["per_slot"]
			if sub.has_method(&"from_dict"):
				for s in ps.keys():
					sub.call(&"from_dict", int(s), ps[s])


func _stage_plyr_notice_feed(env: Dictionary, target_feed: NoticeFeed) -> Dictionary:
	var chunks_by_tag: Dictionary = env.get("chunks_by_tag", {})
	if not chunks_by_tag.has("PLYR"):
		return {"ok": true, "error": ""}
	var plyr: Dictionary = chunks_by_tag["PLYR"]
	var dsecs: Dictionary = plyr.get("decoded_sections", {})
	for sk in dsecs.keys():
		var sks := String(sk)
		if not sks.is_valid_int():
			return {"ok": false, "error": "PLYR has non-integer slot key '%s'" % sks}
		var slot := sks.to_int()
		if not NoticeFeed.is_valid_slot(slot):
			return {"ok": false, "error": "PLYR has invalid slot %d" % slot}
		var sobj_v: Variant = dsecs[sk]
		if not (sobj_v is Dictionary):
			return {"ok": false, "error": "PLYR slot %d section must be a Dictionary" % slot}
		var sobj: Dictionary = sobj_v
		if sobj.has("notice_feed"):
			if not (sobj["notice_feed"] is Dictionary):
				return {"ok": false, "error": "PLYR slot %d notice_feed must be a Dictionary" % slot}
			var nres := target_feed.from_dict(slot, sobj["notice_feed"])
			if not bool(nres["ok"]):
				return nres
	return {"ok": true, "error": ""}


func _apply_subsystem_chunks(env: Dictionary) -> Dictionary:
	var chunks_by_tag: Dictionary = env.get("chunks_by_tag", {})
	if chunks_by_tag.has("PLYR"):
		var plyr: Dictionary = chunks_by_tag["PLYR"]
		var dsecs: Dictionary = plyr.get("decoded_sections", {})
		for sk in dsecs.keys():
			var slot := String(sk).to_int()
			var sobj: Dictionary = dsecs[sk]
			for sub_name: String in _subsystem_order:
				var sub: Object = _subsystems[sub_name]
				if sub != null and sub.has_method(&"save_chunk_tag") and String(sub.call(&"save_chunk_tag")) == "PLYR":
					if sobj.has(sub_name) and sub.has_method(&"from_dict"):
						var err := _sub_call_error(sub.call(&"from_dict", slot, sobj[sub_name]), "PLYR.%s[%d]" % [sub_name, slot])
						if err != "":
							return {"ok": false, "error": err}

	for sub_name: String in _subsystem_order:
		var sub: Object = _subsystems[sub_name]
		if sub == null or not sub.has_method(&"save_chunk_tag"):
			continue
		var tag := String(sub.call(&"save_chunk_tag"))
		if tag == "" or tag == "PLYR" or not chunks_by_tag.has(tag):
			continue
		var chunk: Dictionary = chunks_by_tag[tag]
		var spec := SaveGame.spec_of(tag)
		var scope := String(spec.get("scope", "world"))
		var spec_secs: Array = spec.get("sections", [])
		if not spec_secs.is_empty():
			var dsecs: Dictionary = chunk.get("decoded_sections", {})
			var stag := String(sub.call(&"save_section_tag")) if sub.has_method(&"save_section_tag") else sub_name.to_upper().substr(0, 4)
			if dsecs.has(stag) and sub.has_method(&"from_dict"):
				var err := _sub_call_error(sub.call(&"from_dict", dsecs[stag]), "%s/%s.%s" % [tag, stag, sub_name])
				if err != "":
					return {"ok": false, "error": err}
		elif scope == "slot" or scope == "mixed":
			var dsecs: Dictionary = chunk.get("decoded_sections", {})
			var shared_k := str(SaveGame.SHARED_SECTION)
			if scope == "mixed" and dsecs.has(shared_k):
				var sh: Dictionary = dsecs[shared_k]
				if sh.has(sub_name) and sub.has_method(&"load_shared_dict"):
					var serr := _sub_call_error(sub.call(&"load_shared_dict", sh[sub_name]), "%s[255].%s" % [tag, sub_name])
					if serr != "":
						return {"ok": false, "error": serr}
			for sk in dsecs.keys():
				if String(sk) == shared_k:
					continue
				var slot := String(sk).to_int()
				var sobj: Dictionary = dsecs[sk]
				if sobj.has(sub_name) and sub.has_method(&"from_dict"):
					var err := _sub_call_error(sub.call(&"from_dict", slot, sobj[sub_name]), "%s[%d].%s" % [tag, slot, sub_name])
					if err != "":
						return {"ok": false, "error": err}
		else:
			var wobj: Variant = chunk.get("json", null)
			if wobj is Dictionary and (wobj as Dictionary).has(sub_name) and sub.has_method(&"from_dict"):
				var err := _sub_call_error(sub.call(&"from_dict", (wobj as Dictionary)[sub_name]), "%s.%s" % [tag, sub_name])
				if err != "":
					return {"ok": false, "error": err}

	return {"ok": true, "error": ""}


## Saves the complete session (Chronicle + game-layer chunks) to `path` via SaveGame.
## `format`: 3 = native Format-3 TLV envelope (default); 2 = Format-2 Chronicle bridge.
func save_to_file(path: String, opts: Dictionary = {}) -> Dictionary:
	AutosaveManager.settle_all()                # P1 perf: a save still being written behind play comes first
	_settle_for_save()
	var fmt := int(opts.get("format", SaveGame.FORMAT_VERSION))
	if fmt != SaveGame.FORMAT_VERSION and fmt != SaveGame.LEGACY_FORMAT_V2:
		return {"ok": false, "code": "format_unknown", "error": "unsupported save format %d" % fmt}
	if fmt == SaveGame.LEGACY_FORMAT_V2 and is_chronicle_ready():
		return SaveGame.save_chronicle_bridge(path, chronicle, _collect_game_chunks(), bool(opts.get("keep_backup", true)))
	return write_taken(path, take_for_save(ProjectSettings.globalize_path(path) + ".chron" + SaveGame.TMP_SUFFIX, opts), opts)


func _settle_for_save() -> void:
	if before_save.is_valid():
		before_save.call()


## P1 perf: a save in two parts. take_for_save reads this session whole, on the main thread, between ticks; what it
## returns is a copy (with `own`), so write_taken can make and write the file on a worker while play goes on.
func take_for_save(chron_tmp: String, opts: Dictionary = {}, own: bool = false) -> Dictionary:
	_settle_for_save()
	if not own:
		drop_read_ahead()                       # read in the worker's form
	RealmRng.hold_encoding = own                # their JSON-safe forms too are made by whoever writes it
	var plan := _collect_game_plan()
	drop_read_ahead()
	RealmRng.hold_encoding = false
	var taken := {"ok": true, "plan": plan.duplicate(true) if own else plan}
	var header := {
		"game_build": GAME_BUILD,
		"player_slot_count": _slot_count_for_save(),
		"save_kind": int(opts.get("save_kind", SaveGame.SAVE_KIND_IRONMAN if ironman else SaveGame.SAVE_KIND_MANUAL)),
		"ironman": 1 if ironman else 0,
		"label": String(opts.get("label", preset_name)),
		"world_id": world_id,
	}
	if opts.has("wallclock_unix"):
		header["wallclock_unix"] = int(opts["wallclock_unix"])
	if is_chronicle_ready():
		var took := SaveGame.take_chronicle(chron_tmp, chronicle, own)
		if not bool(took["ok"]):
			return took
		if own:
			taken["chronicle_file"] = took["file"]
		else:
			taken["chronicle"] = took["bytes"]
	else:                                       # pure GDScript test or lightweight session
		header.merge({
			"world_seed": world_seed,
			"tick": int(opts.get("tick", 0)),
			"theme_id": theme_id,
			"registry_hash": 0,
			"schema_version": 2,
			"knob_table": "",
			"journal_cursor": 0,
		})
		taken["pslt"] = SaveGame.pslt_payload(active_slot_ids())
	taken["header"] = header
	return taken


static func write_taken(path: String, taken: Dictionary, opts: Dictionary = {}) -> Dictionary:
	if not bool(taken["ok"]):
		return taken
	if taken.has("chronicle_file"):
		taken["chronicle"] = SaveGame.chronicle_bytes(String(taken["chronicle_file"]))
	var game_chunks: Array = []
	var plan: Array = taken["plan"]
	taken.erase("plan")                         # hundreds of megabytes in a long journey: each part goes once it is in words
	while not plan.is_empty():
		game_chunks.append_array(encode_game_plan([plan.pop_front()]))
	var header: Dictionary = taken["header"]
	if opts.has("save_serial"):
		header["save_serial"] = int(opts["save_serial"])
	var keep := bool(opts.get("keep_backup", true))
	var backup := String(opts.get("backup_path", ""))
	if taken.has("chronicle"):
		return SaveGame.write_chronicle_v3(path, taken["chronicle"], game_chunks, header, keep, backup)
	var all_chunks: Array = [
		SaveGame.make_chunk("KNOB", PackedByteArray([0, 0, 0, 0])),
		SaveGame.make_chunk("PSLT", taken["pslt"]),
	]
	all_chunks.append_array(game_chunks)
	var built := SaveGame.build_envelope(header, all_chunks)
	if not bool(built["ok"]):
		return built
	return SaveGame.atomic_write(path, built["bytes"], keep, backup)

## Loads a complete session from `path` (supports Format-3 TLV and Format-2 bridge, with .bak recovery).
## Transactional: on ANY failure (I/O, CRC, Chronicle, PLYR/NoticeFeed, or subsystem error), an
## already-booted GameSession is left completely untouched.
func load_from_file(path: String, opts: Dictionary = {}) -> Dictionary:
	var peoples_before := CultureRegistry.current()
	var res := _load_from_file(path, opts)
	SaveGame.forget_read()                      # the decoded file has done its work
	if not bool(res.get("ok", false)):
		CultureRegistry.begin(peoples_before)
	return res


## The valley's part of a save's TRVL chunk ({} when the save has none).
static func _saved_journey(ctags: Dictionary) -> Dictionary:
	var shared: Variant = ((ctags.get("TRVL", {}) as Dictionary).get("decoded_sections", {}) as Dictionary).get(str(SaveGame.SHARED_SECTION))
	if shared is Dictionary:
		for part: Variant in (shared as Dictionary).values():
			if part is Dictionary and (part as Dictionary).has("preset_name") and (part as Dictionary).has("valley_map"):
				return part
	return {}


func _load_from_file(path: String, opts: Dictionary = {}) -> Dictionary:
	AutosaveManager.settle_all()
	var sp := String(opts.get("schema_path", DataRoot.schema_path()))
	var bak := String(opts.get("backup_path", ""))
	var use_chronicle := bool(opts.get("load_chronicle", chronicle != null))

	# 1. Read & validate RLMSAVE envelope (with .bak recovery) before touching any live state
	var rec := SaveGame.load_file_with_recovery(path, bak, {}, true)
	if not bool(rec["ok"]):
		return rec
	var env: Dictionary = rec["envelope"]
	var ctags: Dictionary = env.get("chunks_by_tag", {})
	CultureRegistry.begin(CultureRegistry.of_save(_saved_journey(ctags)))      # before the Chronicle: it is read beside the data it was made from
	if CultureRegistry.is_told(CultureRegistry.current()) and sp == DataRoot.schema_path():
		sp = CultureRegistry.schema_path()
	var has_full_chronicle := ctags.has("PERS") and ctags.has("SETL") and ctags.has("SCHD") and ctags.has("JRNL")

	# 2. Stage Chronicle load onto a fresh Chronicle object so failure never mutates self.chronicle
	var staged_chron: Object = null
	var loaded_chronicle := false
	var res: Dictionary = rec
	if use_chronicle and has_full_chronicle:
		if not ClassDB.class_exists(&"Chronicle"):
			return {"ok": false, "code": "chronicle", "error": "Chronicle GDExtension class is not registered"}
		staged_chron = ClassDB.instantiate(&"Chronicle")
		if _chronicle_threads > 0 and staged_chron.has_method(&"set_threads"):
			staged_chron.call(&"set_threads", _chronicle_threads)
		res = SaveGame.load_chronicle_from_recovery(rec, staged_chron, sp)
		if not bool(res["ok"]):
			return res
		loaded_chronicle = true
		env = res["envelope"]
		ctags = env.get("chunks_by_tag", {})

	# 3. Stage PlayerSlots and NoticeFeed completely off-line
	var staged_slots := PlayerSlots.new()
	var staged_feed := notice_feed.clone_empty()
	if loaded_chronicle and staged_chron.has_method(&"players"):
		for row_v in (staged_chron.call(&"players") as Array):
			if row_v is Dictionary:
				var row: Dictionary = row_v
				var s := int(row.get("slot", 0))
				var pid := int(row.get("person", 0))
				var joined := int(row.get("joined", 0))
				staged_slots.join(pid, joined, s)
				staged_feed.register_slot(s)
				if not bool(row.get("active", true)):
					staged_slots.leave(s)
	elif ctags.has("PSLT"):
		var pslt_bytes: PackedByteArray = (ctags["PSLT"] as Dictionary)["payload"]
		if pslt_bytes.size() >= 4:
			var n := SaveGame._read_u32(pslt_bytes, 0)
			for i in n:
				var off := 4 + i * SaveGame.PSLT_ROW_BYTES
				if off + SaveGame.PSLT_ROW_BYTES > pslt_bytes.size():
					break
				var s := int(pslt_bytes[off])
				var pid := SaveGame._read_u64(pslt_bytes, off + 1)
				var joined := SaveGame._read_u64(pslt_bytes, off + 9)
				var fl := int(pslt_bytes[off + 29])
				staged_slots.join(pid, joined, s)
				staged_feed.register_slot(s)
				if (fl & 2) == 0:
					staged_slots.leave(s)

	# 4. Validate and stage PLYR NoticeFeed before touching any subsystems or session fields
	var plyr_res := _stage_plyr_notice_feed(env, staged_feed)
	if not bool(plyr_res["ok"]):
		return plyr_res

	# 5. Snapshot subsystems and apply subsystem chunks (roll back subsystems if any reject)
	var sub_snaps := _snapshot_subsystems()
	var sub_res := _apply_subsystem_chunks(env)
	if not bool(sub_res["ok"]):
		_restore_subsystems(sub_snaps)
		return sub_res

	# 6. Atomic commit onto self (cannot fail)
	var hdr: Dictionary = env.get("header", {})
	if loaded_chronicle:
		chronicle = staged_chron
		bus.chronicle = chronicle
		_chronicle_ready = true
	else:
		_chronicle_ready = false
	world_seed = int(hdr.get("world_seed", world_seed))
	theme_id = String(hdr.get("theme_id", theme_id))
	if hdr.has("world_id") and String(hdr["world_id"]) != "":
		world_id = String(hdr["world_id"])
	ironman = int(hdr.get("ironman", 0)) != 0
	slots = staged_slots
	bus.slots = slots
	notice_feed = staged_feed
	_keep_unclaimed(ctags)
	return res
