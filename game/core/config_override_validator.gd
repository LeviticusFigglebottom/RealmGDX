class_name ConfigOverrideValidator
extends RefCounted
## Runtime Config Override & Client Preferences Validator for REALM: Living World (Gap #10).
##
## Authoritatively validates arbitrary runtime JSON/Dictionary overrides against:
##   1. `data/config/schema.json`       — deterministic host-authoritative world knobs (275+ knobs)
##   2. `data/config/client_prefs.json` — per-player client preferences & host save-policy (44 prefs)
##
## Guarantees:
##   - Strict type checking (`bool`, `int`, `float`, `string`, `enum`, plus `set`, `int_range`,
##     `weights`, `biome_set`, `seed`, `macro`) with clean fallback to schema default on mismatch.
##   - Inclusive numeric `[min, max]` range clamping with structured warning records (`range_clamped`).
##   - Enum option validation (including `unavailable` options & `option_migrations`) restoring
##     schema defaults on unknown choices (`invalid_enum` / `unavailable_enum`).
##   - Unknown-key detection (`unknown_key_ignored`) with alias suggestions, zero crashes.
##   - MULTIPLAYER_READY rule 10 enforcement: Slot 0 = host authority; non-host slots are blocked
##     from mutating host-authoritative world knobs or host-scoped prefs (`host_authority_required`),
##     while every `PlayerSlots` slot (0..254) maintains strictly isolated validated `ClientPrefs`.
##   - Cross-schema collision guard ensuring 0 key collisions between `schema.json` & `client_prefs.json`.
##   - Graceful corrupt/malformed JSON file handling (uses `RealmRng.parse_json_safe`, zero crashes).
##   - Lossless `export_state_dict()` / `import_state_dict()` (NO `save`/`load`/`to_dict`/`from_dict`,
##     NO `var_to_bytes`/`store_var`) + deterministic SHA-256 config fingerprints.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys.

const STATE_FORMAT := "realm-config-override-validator/1"
const STATE_VERSION := 1
const WORLD_SCHEMA_REL := "config/schema.json"
const CLIENT_PREFS_REL := "config/client_prefs.json"
const HOST_SLOT := 0
const MAX_SLOT := 254

const DIAG_TYPE_MISMATCH := "type_mismatch"
const DIAG_NON_FINITE := "non_finite_number"
const DIAG_RANGE_CLAMPED := "range_clamped"
const DIAG_SUPPORTED_RANGE := "supported_range_warning"
const DIAG_INVALID_ENUM := "invalid_enum"
const DIAG_UNAVAILABLE_ENUM := "unavailable_enum"
const DIAG_UNKNOWN_KEY := "unknown_key_ignored"
const DIAG_HOST_REQUIRED := "host_authority_required"
const DIAG_INVALID_SLOT := "invalid_slot"
const DIAG_DIVISIBILITY := "divisibility_violation"
const DIAG_MULTIPLE_OF := "multiple_of_violation"
const DIAG_INVALID_SET := "invalid_set"
const DIAG_INVALID_INT_RANGE := "invalid_int_range"
const DIAG_INVALID_WEIGHTS := "invalid_weights"
const DIAG_INVALID_BIOME_SET := "invalid_biome_set"
const DIAG_INVALID_SEED := "invalid_seed"
const DIAG_MALFORMED_JSON := "malformed_json"
const DIAG_FILE_NOT_FOUND := "file_not_found"
const DIAG_LEGACY_MIGRATED := "legacy_key_migrated"
const DIAG_OPTION_MIGRATED := "option_migrated"
const DIAG_SCHEMA_COLLISION := "schema_key_collision"
const DIAG_NON_STRING_KEY := "non_string_key"

# Schema metadata (read-only after `load_schemas`)
var world_schema_version: int = 0
var client_prefs_schema_version: int = 0
var world_schema_path: String = ""
var client_prefs_path: String = ""
var schema_load_errors: Array[String] = []
var schema_collisions: Array[String] = []

var world_knobs_ordered: Array[Dictionary] = []
var world_knobs_by_key: Dictionary = {}       # key -> normalized knob def
var world_aliases: Dictionary = {}            # alias -> canonical key
var world_option_migrations: Dictionary = {}  # key -> {old_opt -> new_opt}
var known_biomes: Array[String] = []

var client_prefs_ordered: Array[Dictionary] = []
var client_prefs_by_key: Dictionary = {}      # key -> normalized pref def
var per_player_pref_keys: Array[String] = []
var host_pref_keys: Array[String] = []
var legacy_pref_map: Dictionary = {}          # legacy_key -> canonical key

# Optional non-owning PlayerSlots binding
var player_slots: PlayerSlots = null

# Authoritative validated state (losslessly persisted via export_state_dict / import_state_dict)
var _world_overrides: Dictionary = {}         # sparse validated world overrides
var _host_prefs: Dictionary = {}              # validated host-scoped client prefs
var _slot_prefs: Dictionary = {}              # int slot -> Dictionary of validated per-player prefs
var _last_diagnostics: Array[Dictionary] = []
var _audit_counters: Dictionary = {
	"accepted": 0,
	"clamped": 0,
	"rejected_type": 0,
	"rejected_enum": 0,
	"rejected_constraint": 0,
	"unknown_ignored": 0,
	"host_blocked": 0,
	"parse_errors": 0,
	"legacy_migrated": 0,
}


func _init(
	auto_load: bool = true,
	p_world_schema_path: String = "",
	p_client_prefs_path: String = ""
) -> void:
	if auto_load:
		load_schemas(p_world_schema_path, p_client_prefs_path)


static func is_valid_slot(slot: Variant) -> bool:
	return (slot is int) and not (slot is bool) and int(slot) >= 0 and int(slot) <= MAX_SLOT


static func is_host_slot(slot: int) -> bool:
	return slot == HOST_SLOT


func bind_player_slots(p_slots: PlayerSlots) -> void:
	player_slots = p_slots


func is_ready() -> bool:
	return (
		not world_knobs_by_key.is_empty()
		and not client_prefs_by_key.is_empty()
		and schema_load_errors.is_empty()
		and schema_collisions.is_empty()
	)


func world_knob_count() -> int:
	return world_knobs_ordered.size()


func client_pref_count() -> int:
	return client_prefs_ordered.size()


func per_player_pref_count() -> int:
	return per_player_pref_keys.size()


func host_pref_count() -> int:
	return host_pref_keys.size()


func has_world_knob(key: String) -> bool:
	return world_knobs_by_key.has(key)


func has_client_pref(key: String) -> bool:
	return client_prefs_by_key.has(key) or legacy_pref_map.has(key)


func resolve_legacy_pref_key(key: String) -> String:
	if client_prefs_by_key.has(key):
		return key
	if legacy_pref_map.has(key):
		return String(legacy_pref_map[key])
	return ""


func is_host_authoritative_key(key: String) -> bool:
	if world_knobs_by_key.has(key):
		return true
	var ck := resolve_legacy_pref_key(key)
	if ck != "" and client_prefs_by_key.has(ck):
		var pd: Dictionary = client_prefs_by_key[ck]
		return String(pd.get("scope", "per_player")) == "host"
	return false


func is_per_player_pref_key(key: String) -> bool:
	var ck := resolve_legacy_pref_key(key)
	if ck == "" or not client_prefs_by_key.has(ck):
		return false
	var pd: Dictionary = client_prefs_by_key[ck]
	return String(pd.get("scope", "per_player")) == "per_player"


func get_world_knob_def(key: String) -> Dictionary:
	if not world_knobs_by_key.has(key):
		return {}
	return (world_knobs_by_key[key] as Dictionary).duplicate(true)


func get_client_pref_def(key: String) -> Dictionary:
	var ck := resolve_legacy_pref_key(key)
	if ck == "" or not client_prefs_by_key.has(ck):
		return {}
	return (client_prefs_by_key[ck] as Dictionary).duplicate(true)


# ==============================================================================
# Schema Loading & Cross-Schema Collision Guard
# ==============================================================================

## Loads `data/config/schema.json`, `data/config/client_prefs.json`, and canonical biome ids via DataRoot.
func load_schemas(p_world_schema_path: String = "", p_client_prefs_path: String = "") -> Dictionary:
	world_knobs_ordered.clear()
	world_knobs_by_key.clear()
	world_aliases.clear()
	world_option_migrations.clear()
	known_biomes.clear()

	client_prefs_ordered.clear()
	client_prefs_by_key.clear()
	per_player_pref_keys.clear()
	host_pref_keys.clear()
	legacy_pref_map.clear()

	schema_load_errors.clear()
	schema_collisions.clear()
	_world_overrides.clear()
	_host_prefs.clear()
	_slot_prefs.clear()
	_last_diagnostics.clear()
	world_schema_version = 0
	client_prefs_schema_version = 0

	world_schema_path = p_world_schema_path if p_world_schema_path != "" else DataRoot.path(WORLD_SCHEMA_REL)
	client_prefs_path = p_client_prefs_path if p_client_prefs_path != "" else DataRoot.path(CLIENT_PREFS_REL)

	# 1. Load world schema.json
	var w_parsed := _read_json_file_strict(world_schema_path)
	if not bool(w_parsed["ok"]):
		schema_load_errors.append("world_schema: %s" % String(w_parsed["error"]))
	elif not (w_parsed["value"] is Dictionary):
		schema_load_errors.append("world_schema: root must be a JSON object")
	else:
		var wroot: Dictionary = w_parsed["value"] as Dictionary
		if String(wroot.get("format", "")) != "realm-config-schema":
			schema_load_errors.append("world_schema: unexpected format '%s'" % String(wroot.get("format", "")))
		if not (wroot.get("knobs") is Array):
			schema_load_errors.append("world_schema: missing knobs[]")
		else:
			world_schema_version = int(wroot.get("schema_version", 1))
			if wroot.get("requested_aliases") is Dictionary:
				var ra: Dictionary = wroot["requested_aliases"] as Dictionary
				for ak: Variant in ra.keys():
					world_aliases[String(ak)] = String(ra[ak])
			if wroot.get("option_migrations") is Dictionary:
				var om: Dictionary = wroot["option_migrations"] as Dictionary
				for ok_key: Variant in om.keys():
					var entry_v: Variant = om[ok_key]
					if entry_v is Dictionary and (entry_v as Dictionary).get("map") is Dictionary:
						world_option_migrations[String(ok_key)] = ((entry_v as Dictionary)["map"] as Dictionary).duplicate(true)
			for kv: Variant in (wroot["knobs"] as Array):
				if not (kv is Dictionary):
					schema_load_errors.append("world_schema: non-object entry in knobs[]")
					continue
				var kd := _normalize_definition(kv as Dictionary, "world")
				var kname := String(kd.get("key", ""))
				if kname == "":
					schema_load_errors.append("world_schema: knob missing key")
					continue
				if world_knobs_by_key.has(kname):
					schema_load_errors.append("world_schema: duplicate knob key '%s'" % kname)
					continue
				world_knobs_ordered.append(kd)
				world_knobs_by_key[kname] = kd

	# 2. Load client_prefs.json
	var c_parsed := _read_json_file_strict(client_prefs_path)
	if not bool(c_parsed["ok"]):
		schema_load_errors.append("client_prefs: %s" % String(c_parsed["error"]))
	elif not (c_parsed["value"] is Dictionary):
		schema_load_errors.append("client_prefs: root must be a JSON object")
	else:
		var croot: Dictionary = c_parsed["value"] as Dictionary
		if String(croot.get("format", "")) != "realm-client-prefs-schema":
			schema_load_errors.append("client_prefs: unexpected format '%s'" % String(croot.get("format", "")))
		if not (croot.get("prefs") is Array):
			schema_load_errors.append("client_prefs: missing prefs[]")
		else:
			client_prefs_schema_version = int(croot.get("schema_version", 1))
			for pv: Variant in (croot["prefs"] as Array):
				if not (pv is Dictionary):
					schema_load_errors.append("client_prefs: non-object entry in prefs[]")
					continue
				var pd := _normalize_definition(pv as Dictionary, "client_pref")
				var pname := String(pd.get("key", ""))
				if pname == "":
					schema_load_errors.append("client_prefs: pref missing key")
					continue
				if client_prefs_by_key.has(pname):
					schema_load_errors.append("client_prefs: duplicate pref key '%s'" % pname)
					continue
				client_prefs_ordered.append(pd)
				client_prefs_by_key[pname] = pd
				var pscope := String(pd.get("scope", "per_player"))
				if pscope == "host":
					host_pref_keys.append(pname)
					_host_prefs[pname] = _clone_val(pd.get("default"))
				else:
					per_player_pref_keys.append(pname)
				var leg := String(pd.get("legacy_key", "")).strip_edges()
				if leg != "":
					legacy_pref_map[leg] = pname

	# 3. Load canonical biome registry IDs via DataRoot
	known_biomes = _discover_biome_ids()

	# 4. Cross-schema key collision check
	var col_res := check_schema_collisions()
	return {
		"ok": schema_load_errors.is_empty() and bool(col_res["ok"]),
		"errors": schema_load_errors.duplicate(),
		"collisions": (col_res["collisions"] as Array).duplicate(),
		"world_knob_count": world_knobs_ordered.size(),
		"client_pref_count": client_prefs_ordered.size(),
		"per_player_pref_count": per_player_pref_keys.size(),
		"host_pref_count": host_pref_keys.size(),
		"biome_count": known_biomes.size(),
		"world_schema_version": world_schema_version,
		"client_prefs_schema_version": client_prefs_schema_version,
	}


## Verifies strictly ZERO key collisions between `data/config/schema.json` and `data/config/client_prefs.json`.
func check_schema_collisions() -> Dictionary:
	schema_collisions.clear()
	for pkey: String in client_prefs_by_key.keys():
		if world_knobs_by_key.has(pkey):
			schema_collisions.append(pkey)
	schema_collisions.sort()
	return {
		"ok": schema_collisions.is_empty(),
		"collisions": schema_collisions.duplicate(),
		"world_knob_count": world_knobs_ordered.size(),
		"client_pref_count": client_prefs_ordered.size(),
		"per_player_pref_count": per_player_pref_keys.size(),
		"host_pref_count": host_pref_keys.size(),
	}


static func _discover_biome_ids() -> Array[String]:
	var biomes: Array[String] = []
	var bdir := DataRoot.biomes_dir()
	var bfiles: PackedStringArray = PackedStringArray()
	if bdir.begins_with("res://") or bdir.begins_with("user://"):
		var bd := DirAccess.open(bdir)
		if bd != null:
			bfiles = bd.get_files()
	elif DirAccess.dir_exists_absolute(bdir):
		bfiles = DirAccess.get_files_at(bdir)
	for fn: String in bfiles:
		if fn.ends_with(".json") and not fn.begins_with("_"):
			biomes.append(fn.trim_suffix(".json"))
	biomes.sort()
	return biomes


static func _normalize_definition(raw: Dictionary, origin: String) -> Dictionary:
	var d := raw.duplicate(true)
	d["key"] = String(d.get("key", "")).strip_edges()
	var t := String(d.get("type", "")).strip_edges().to_lower()
	d["type"] = t
	d["_origin"] = origin

	# Normalize allowed enum options across schema.json (`options`) and client_prefs.json (`values` Array)
	if t == "enum" or t == "set":
		var opts: Array[String] = []
		var raw_opts: Variant = d.get("options", null)
		if not (raw_opts is Array) and (d.get("values") is Array):
			raw_opts = d["values"]
		if raw_opts is Array:
			for ov: Variant in (raw_opts as Array):
				opts.append(String(ov))
		d["_allowed_options"] = opts
		var unavail: Array[String] = []
		if d.get("unavailable") is Array:
			for uv: Variant in (d["unavailable"] as Array):
				unavail.append(String(uv))
		d["_unavailable_options"] = unavail

	match t:
		"bool":
			d["default"] = bool(d.get("default", false))
		"int":
			d["default"] = int(round(float(d.get("default", 0))))
			if d.get("range") is Array and (d["range"] as Array).size() == 2:
				var r: Array = d["range"] as Array
				d["range"] = [int(round(float(r[0]))), int(round(float(r[1])))]
			if d.get("supported_range") is Array and (d["supported_range"] as Array).size() == 2:
				var sr: Array = d["supported_range"] as Array
				d["supported_range"] = [int(round(float(sr[0]))), int(round(float(sr[1])))]
		"float", "macro":
			d["default"] = float(d.get("default", 0.0))
			if d.get("range") is Array and (d["range"] as Array).size() == 2:
				var r: Array = d["range"] as Array
				d["range"] = [float(r[0]), float(r[1])]
			if d.get("supported_range") is Array and (d["supported_range"] as Array).size() == 2:
				var sr: Array = d["supported_range"] as Array
				d["supported_range"] = [float(sr[0]), float(sr[1])]
		"string", "enum":
			d["default"] = String(d.get("default", ""))
		"int_range":
			var def_arr: Array = d.get("default", [0, 0]) if d.get("default") is Array else [0, 0]
			if def_arr.size() == 2:
				d["default"] = [int(round(float(def_arr[0]))), int(round(float(def_arr[1])))]
			if d.get("range") is Array and (d["range"] as Array).size() == 2:
				var r: Array = d["range"] as Array
				d["range"] = [int(round(float(r[0]))), int(round(float(r[1])))]
		"set":
			var sdef: Array[String] = []
			if d.get("default") is Array:
				for sv: Variant in (d["default"] as Array):
					sdef.append(String(sv))
			d["default"] = sdef
		"weights":
			if not (d.get("default") is Dictionary):
				d["default"] = {}
			if d.get("range") is Array and (d["range"] as Array).size() == 2:
				var r: Array = d["range"] as Array
				d["range"] = [float(r[0]), float(r[1])]
		"biome_set":
			var bdef: Variant = d.get("default", "all")
			if bdef is String or bdef is StringName:
				d["default"] = String(bdef)
			elif bdef is Array:
				var out_b: Array[String] = []
				for bv: Variant in (bdef as Array):
					out_b.append(String(bv))
				d["default"] = out_b
			else:
				d["default"] = "all"
		"seed":
			var sd: Variant = d.get("default", "random")
			if (sd is int) and not (sd is bool):
				d["default"] = int(sd)
			else:
				d["default"] = String(sd)

	return d


# ==============================================================================
# Core Single-Value Validator (All Schema & Client-Pref Types)
# ==============================================================================

## Validates a single candidate value against any normalized knob/pref definition.
## Never crashes; returns `{ok, accepted, clamped, value, diagnostics[]}`.
func validate_definition_value(
	kdef: Dictionary,
	raw_value: Variant,
	clamp_numeric: bool = true,
	slot_context: int = -1
) -> Dictionary:
	var key := String(kdef.get("key", ""))
	var ktype := String(kdef.get("type", ""))
	var def_val: Variant = _clone_val(kdef.get("default"))
	var rng: Array = kdef.get("range", []) if kdef.get("range") is Array else []
	var diags: Array[Dictionary] = []

	match ktype:
		"bool":
			if not (raw_value is bool):
				diags.append(_make_diag(
					"error", DIAG_TYPE_MISMATCH, key,
					"expected bool, got %s" % type_string(typeof(raw_value)),
					raw_value, def_val, slot_context
				))
				return {"ok": false, "accepted": false, "clamped": false, "value": def_val, "diagnostics": diags}
			return {"ok": true, "accepted": true, "clamped": false, "value": bool(raw_value), "diagnostics": diags}

		"int":
			if (raw_value is bool) or not (raw_value is int or raw_value is float):
				diags.append(_make_diag(
					"error", DIAG_TYPE_MISMATCH, key,
					"expected int, got %s" % type_string(typeof(raw_value)),
					raw_value, def_val, slot_context
				))
				return {"ok": false, "accepted": false, "clamped": false, "value": def_val, "diagnostics": diags}
			var iv: int = 0
			if raw_value is float:
				var fv := float(raw_value)
				if not is_finite(fv):
					diags.append(_make_diag(
						"error", DIAG_NON_FINITE, key,
						"non-finite number for int knob",
						raw_value, def_val, slot_context
					))
					return {"ok": false, "accepted": false, "clamped": false, "value": def_val, "diagnostics": diags}
				if absf(fv - roundf(fv)) > 1e-6 or fv < -float(RealmRng.MAX_JSON_SAFE_INT) or fv > float(RealmRng.MAX_JSON_SAFE_INT):
					diags.append(_make_diag(
						"error", DIAG_TYPE_MISMATCH, key,
						"expected whole int, got fractional float %s" % str(raw_value),
						raw_value, def_val, slot_context
					))
					return {"ok": false, "accepted": false, "clamped": false, "value": def_val, "diagnostics": diags}
				iv = int(round(fv))
			else:
				iv = int(raw_value)

			var clamped := false
			if rng.size() == 2:
				var lo := int(rng[0])
				var hi := int(rng[1])
				if iv < lo or iv > hi:
					if clamp_numeric:
						var orig_iv := iv
						iv = clampi(iv, lo, hi)
						clamped = true
						diags.append(_make_diag(
							"warning", DIAG_RANGE_CLAMPED, key,
							"int %d clamped to [%d, %d]" % [orig_iv, lo, hi],
							orig_iv, iv, slot_context
						))
					else:
						diags.append(_make_diag(
							"error", DIAG_RANGE_CLAMPED, key,
							"int %d outside [%d, %d]" % [iv, lo, hi],
							iv, def_val, slot_context
						))
						return {"ok": false, "accepted": false, "clamped": false, "value": def_val, "diagnostics": diags}

			if kdef.has("divides"):
				var div_target := int(kdef["divides"])
				if iv <= 0 or (div_target % iv) != 0:
					diags.append(_make_diag(
						"error", DIAG_DIVISIBILITY, key,
						"int %d must evenly divide %d" % [iv, div_target],
						raw_value, def_val, slot_context
					))
					return {"ok": false, "accepted": false, "clamped": false, "value": def_val, "diagnostics": diags}

			if kdef.has("multiple_of"):
				var mult := int(kdef["multiple_of"])
				if mult > 0 and (iv % mult) != 0:
					diags.append(_make_diag(
						"error", DIAG_MULTIPLE_OF, key,
						"int %d must be a multiple of %d" % [iv, mult],
						raw_value, def_val, slot_context
					))
					return {"ok": false, "accepted": false, "clamped": false, "value": def_val, "diagnostics": diags}

			_append_supported_range_warning(kdef, float(iv), key, slot_context, diags)
			return {"ok": true, "accepted": true, "clamped": clamped, "value": iv, "diagnostics": diags}

		"float", "macro":
			if (raw_value is bool) or not (raw_value is int or raw_value is float):
				diags.append(_make_diag(
					"error", DIAG_TYPE_MISMATCH, key,
					"expected float, got %s" % type_string(typeof(raw_value)),
					raw_value, def_val, slot_context
				))
				return {"ok": false, "accepted": false, "clamped": false, "value": def_val, "diagnostics": diags}
			var fv := float(raw_value)
			if not is_finite(fv):
				diags.append(_make_diag(
					"error", DIAG_NON_FINITE, key,
					"non-finite float (NaN/Inf) rejected",
					raw_value, def_val, slot_context
				))
				return {"ok": false, "accepted": false, "clamped": false, "value": def_val, "diagnostics": diags}
			var clamped := false
			if rng.size() == 2:
				var lo := float(rng[0])
				var hi := float(rng[1])
				if fv < lo or fv > hi:
					if clamp_numeric:
						var orig_fv := fv
						fv = clampf(fv, lo, hi)
						clamped = true
						diags.append(_make_diag(
							"warning", DIAG_RANGE_CLAMPED, key,
							"float %.4f clamped to [%.4f, %.4f]" % [orig_fv, lo, hi],
							orig_fv, snappedf(fv, 0.0001), slot_context
						))
					else:
						diags.append(_make_diag(
							"error", DIAG_RANGE_CLAMPED, key,
							"float %.4f outside [%.4f, %.4f]" % [fv, lo, hi],
							fv, def_val, slot_context
						))
						return {"ok": false, "accepted": false, "clamped": false, "value": def_val, "diagnostics": diags}
			var snapped := snappedf(fv, 0.0001)
			_append_supported_range_warning(kdef, snapped, key, slot_context, diags)
			return {"ok": true, "accepted": true, "clamped": clamped, "value": snapped, "diagnostics": diags}

		"string":
			if not (raw_value is String or raw_value is StringName):
				diags.append(_make_diag(
					"error", DIAG_TYPE_MISMATCH, key,
					"expected string, got %s" % type_string(typeof(raw_value)),
					raw_value, def_val, slot_context
				))
				return {"ok": false, "accepted": false, "clamped": false, "value": def_val, "diagnostics": diags}
			return {"ok": true, "accepted": true, "clamped": false, "value": String(raw_value), "diagnostics": diags}

		"enum":
			if not (raw_value is String or raw_value is StringName):
				diags.append(_make_diag(
					"error", DIAG_TYPE_MISMATCH, key,
					"expected enum string, got %s" % type_string(typeof(raw_value)),
					raw_value, def_val, slot_context
				))
				return {"ok": false, "accepted": false, "clamped": false, "value": def_val, "diagnostics": diags}
			var sv := String(raw_value)
			var allowed: Array = kdef.get("_allowed_options", [])
			var unavail: Array = kdef.get("_unavailable_options", [])
			if world_option_migrations.has(key):
				var omap: Dictionary = world_option_migrations[key] as Dictionary
				if omap.has(sv):
					var mapped := String(omap[sv])
					diags.append(_make_diag(
						"info", DIAG_OPTION_MIGRATED, key,
						"migrated deprecated option '%s' -> '%s'" % [sv, mapped],
						sv, mapped, slot_context
					))
					sv = mapped
			if sv in unavail:
				diags.append(_make_diag(
					"error", DIAG_UNAVAILABLE_ENUM, key,
					"enum choice '%s' is unavailable; restored default '%s'" % [sv, str(def_val)],
					raw_value, def_val, slot_context
				))
				return {"ok": false, "accepted": false, "clamped": false, "value": def_val, "diagnostics": diags}
			if not (sv in allowed):
				diags.append(_make_diag(
					"error", DIAG_INVALID_ENUM, key,
					"unknown enum choice '%s' (allowed: %s); restored default '%s'" % [sv, ", ".join(allowed), str(def_val)],
					raw_value, def_val, slot_context
				))
				return {"ok": false, "accepted": false, "clamped": false, "value": def_val, "diagnostics": diags}
			return {"ok": true, "accepted": true, "clamped": false, "value": sv, "diagnostics": diags}

		"set":
			if not (raw_value is Array):
				diags.append(_make_diag(
					"error", DIAG_TYPE_MISMATCH, key,
					"expected set Array, got %s" % type_string(typeof(raw_value)),
					raw_value, def_val, slot_context
				))
				return {"ok": false, "accepted": false, "clamped": false, "value": def_val, "diagnostics": diags}
			var allowed_s: Array = kdef.get("_allowed_options", [])
			var unavail_s: Array = kdef.get("_unavailable_options", [])
			var omap_s: Dictionary = world_option_migrations.get(key, {}) as Dictionary
			var out_set: Array[String] = []
			var seen_s: Dictionary = {}
			for item: Variant in (raw_value as Array):
				if not (item is String or item is StringName):
					diags.append(_make_diag(
						"error", DIAG_INVALID_SET, key,
						"set element must be String, got %s" % type_string(typeof(item)),
						raw_value, def_val, slot_context
					))
					return {"ok": false, "accepted": false, "clamped": false, "value": def_val, "diagnostics": diags}
				var is_s := String(item)
				if omap_s.has(is_s):
					var mapped_s := String(omap_s[is_s])
					diags.append(_make_diag(
						"info", DIAG_OPTION_MIGRATED, key,
						"migrated set option '%s' -> '%s'" % [is_s, mapped_s],
						is_s, mapped_s, slot_context
					))
					is_s = mapped_s
				if not (is_s in allowed_s) or (is_s in unavail_s) or seen_s.has(is_s):
					diags.append(_make_diag(
						"error", DIAG_INVALID_SET, key,
						"invalid or duplicate set option '%s'; restored default" % is_s,
						raw_value, def_val, slot_context
					))
					return {"ok": false, "accepted": false, "clamped": false, "value": def_val, "diagnostics": diags}
				seen_s[is_s] = true
				out_set.append(is_s)
			return {"ok": true, "accepted": true, "clamped": false, "value": out_set, "diagnostics": diags}

		"int_range":
			if not (raw_value is Array) or (raw_value as Array).size() != 2:
				diags.append(_make_diag(
					"error", DIAG_INVALID_INT_RANGE, key,
					"expected [min, max] int pair",
					raw_value, def_val, slot_context
				))
				return {"ok": false, "accepted": false, "clamped": false, "value": def_val, "diagnostics": diags}
			var arr: Array = raw_value as Array
			var pa := _try_exact_int(arr[0])
			var pb := _try_exact_int(arr[1])
			if not bool(pa["ok"]) or not bool(pb["ok"]):
				diags.append(_make_diag(
					"error", DIAG_TYPE_MISMATCH, key,
					"int_range bounds must be whole ints",
					raw_value, def_val, slot_context
				))
				return {"ok": false, "accepted": false, "clamped": false, "value": def_val, "diagnostics": diags}
			var a := int(pa["value"])
			var b := int(pb["value"])
			if a > b:
				diags.append(_make_diag(
					"error", DIAG_INVALID_INT_RANGE, key,
					"int_range min %d > max %d; restored default" % [a, b],
					raw_value, def_val, slot_context
				))
				return {"ok": false, "accepted": false, "clamped": false, "value": def_val, "diagnostics": diags}
			var clamped_ir := false
			if rng.size() == 2:
				var rlo := int(rng[0])
				var rhi := int(rng[1])
				if a < rlo or b > rhi or a > rhi or b < rlo:
					if clamp_numeric:
						a = clampi(a, rlo, rhi)
						b = clampi(b, rlo, rhi)
						if a > b:
							a = b
						clamped_ir = true
						diags.append(_make_diag(
							"warning", DIAG_RANGE_CLAMPED, key,
							"int_range clamped to [%d, %d]" % [rlo, rhi],
							raw_value, [a, b], slot_context
						))
					else:
						diags.append(_make_diag(
							"error", DIAG_INVALID_INT_RANGE, key,
							"int_range [%d, %d] outside [%d, %d]" % [a, b, rlo, rhi],
							raw_value, def_val, slot_context
						))
						return {"ok": false, "accepted": false, "clamped": false, "value": def_val, "diagnostics": diags}
			return {"ok": true, "accepted": true, "clamped": clamped_ir, "value": [a, b], "diagnostics": diags}

		"weights":
			if not (raw_value is Dictionary):
				diags.append(_make_diag(
					"error", DIAG_TYPE_MISMATCH, key,
					"expected weights Dictionary, got %s" % type_string(typeof(raw_value)),
					raw_value, def_val, slot_context
				))
				return {"ok": false, "accepted": false, "clamped": false, "value": def_val, "diagnostics": diags}
			var dom_v: Variant = kdef.get("domain", [])
			var valid_names: Array = known_biomes if (dom_v is String and String(dom_v) == "biome_registry") else (dom_v if dom_v is Array else [])
			var wd: Dictionary = raw_value as Dictionary
			var out_w: Dictionary = {}
			var clamped_w := false
			var wkeys: Array[String] = []
			for wk: Variant in wd.keys():
				if not (wk is String or wk is StringName):
					diags.append(_make_diag(
						"error", DIAG_INVALID_WEIGHTS, key,
						"weights key must be String",
						raw_value, def_val, slot_context
					))
					return {"ok": false, "accepted": false, "clamped": false, "value": def_val, "diagnostics": diags}
				wkeys.append(String(wk))
			wkeys.sort()
			for wks: String in wkeys:
				if not (wks in valid_names):
					diags.append(_make_diag(
						"error", DIAG_INVALID_WEIGHTS, key,
						"unknown weights domain key '%s'; restored default" % wks,
						raw_value, def_val, slot_context
					))
					return {"ok": false, "accepted": false, "clamped": false, "value": def_val, "diagnostics": diags}
				var wv: Variant = wd[wks] if wd.has(wks) else wd[StringName(wks)]
				if (wv is bool) or not (wv is int or wv is float) or not is_finite(float(wv)):
					diags.append(_make_diag(
						"error", DIAG_INVALID_WEIGHTS, key,
						"weights['%s'] must be a finite number" % wks,
						raw_value, def_val, slot_context
					))
					return {"ok": false, "accepted": false, "clamped": false, "value": def_val, "diagnostics": diags}
				var wf := float(wv)
				if rng.size() == 2:
					var wlo := float(rng[0])
					var whi := float(rng[1])
					if wf < wlo or wf > whi:
						if clamp_numeric:
							var orig_wf := wf
							wf = clampf(wf, wlo, whi)
							clamped_w = true
							diags.append(_make_diag(
								"warning", DIAG_RANGE_CLAMPED, "%s.%s" % [key, wks],
								"weight %.4f clamped to [%.4f, %.4f]" % [orig_wf, wlo, whi],
								orig_wf, snappedf(wf, 0.0001), slot_context
							))
						else:
							diags.append(_make_diag(
								"error", DIAG_INVALID_WEIGHTS, key,
								"weight %.4f outside [%.4f, %.4f]" % [wf, wlo, whi],
								raw_value, def_val, slot_context
							))
							return {"ok": false, "accepted": false, "clamped": false, "value": def_val, "diagnostics": diags}
				out_w[wks] = snappedf(wf, 0.0001)
			return {"ok": true, "accepted": true, "clamped": clamped_w, "value": out_w, "diagnostics": diags}

		"biome_set":
			if (raw_value is String or raw_value is StringName) and String(raw_value) == "all":
				return {"ok": true, "accepted": true, "clamped": false, "value": "all", "diagnostics": diags}
			if raw_value is Array:
				var out_b: Array[String] = []
				var seen_b: Dictionary = {}
				for item: Variant in (raw_value as Array):
					if not (item is String or item is StringName):
						diags.append(_make_diag(
							"error", DIAG_INVALID_BIOME_SET, key,
							"biome_set item must be String",
							raw_value, def_val, slot_context
						))
						return {"ok": false, "accepted": false, "clamped": false, "value": def_val, "diagnostics": diags}
					var bs := String(item)
					if seen_b.has(bs) or not (bs in known_biomes):
						diags.append(_make_diag(
							"error", DIAG_INVALID_BIOME_SET, key,
							"unknown or duplicate biome id '%s'" % bs,
							raw_value, def_val, slot_context
						))
						return {"ok": false, "accepted": false, "clamped": false, "value": def_val, "diagnostics": diags}
					seen_b[bs] = true
					out_b.append(bs)
				return {"ok": true, "accepted": true, "clamped": false, "value": out_b, "diagnostics": diags}
			diags.append(_make_diag(
				"error", DIAG_INVALID_BIOME_SET, key,
				"biome_set must be 'all' or Array of valid biome ids",
				raw_value, def_val, slot_context
			))
			return {"ok": false, "accepted": false, "clamped": false, "value": def_val, "diagnostics": diags}

		"seed":
			if (raw_value is int) and not (raw_value is bool):
				return {"ok": true, "accepted": true, "clamped": false, "value": int(raw_value), "diagnostics": diags}
			if raw_value is String or raw_value is StringName:
				var ss := String(raw_value).strip_edges()
				if ss == "random" or _valid_seed_string(ss):
					return {"ok": true, "accepted": true, "clamped": false, "value": ss, "diagnostics": diags}
			diags.append(_make_diag(
				"error", DIAG_INVALID_SEED, key,
				"seed must be 'random', int, or u64 decimal/0x-hex string",
				raw_value, def_val, slot_context
			))
			return {"ok": false, "accepted": false, "clamped": false, "value": def_val, "diagnostics": diags}

		_:
			diags.append(_make_diag(
				"error", DIAG_TYPE_MISMATCH, key,
				"unsupported schema type '%s'" % ktype,
				raw_value, def_val, slot_context
			))
			return {"ok": false, "accepted": false, "clamped": false, "value": def_val, "diagnostics": diags}


# ==============================================================================
# Batch Validation: World Config Overrides & Per-Player Client Prefs
# ==============================================================================

## Validates a world config override Dictionary against `data/config/schema.json`.
## Enforces MULTIPLAYER_READY rule 10: non-host slots (`acting_slot != 0`) are rejected
## with `host_authority_required` without mutating host state.
func validate_world_overrides(
	overrides: Dictionary,
	acting_slot: int = HOST_SLOT,
	clamp_numeric: bool = true,
	host_override: int = -1
) -> Dictionary:
	var effective_host := is_host_slot(acting_slot) if host_override < 0 else (host_override != 0)
	var diagnostics: Array[Dictionary] = []
	var validated_overrides: Dictionary = {}
	var rejected_keys: Array[String] = []
	var clamped_keys: Array[String] = []
	var unknown_keys: Array[String] = []
	var host_blocked_keys: Array[String] = []

	var sorted_keys := _sorted_string_keys_checked(overrides, diagnostics, acting_slot)

	for key: String in sorted_keys:
		var raw_v: Variant = overrides[key] if overrides.has(key) else overrides[StringName(key)]
		if not world_knobs_by_key.has(key):
			unknown_keys.append(key)
			var hint := ""
			if world_aliases.has(key):
				hint = " (did you mean '%s'?)" % String(world_aliases[key])
			elif client_prefs_by_key.has(key) or legacy_pref_map.has(key):
				hint = " (belongs in client_prefs.json, not world schema.json)"
			diagnostics.append(_make_diag(
				"warning", DIAG_UNKNOWN_KEY, key,
				"unknown world config key '%s' ignored%s" % [key, hint],
				raw_v, null, acting_slot
			))
			continue

		var kdef: Dictionary = world_knobs_by_key[key] as Dictionary
		var fallback_val: Variant = _clone_val(_world_overrides.get(key, kdef.get("default")))

		# MULTIPLAYER_READY rule 10: only host may override world knobs
		if not effective_host:
			host_blocked_keys.append(key)
			rejected_keys.append(key)
			diagnostics.append(_make_diag(
				"error", DIAG_HOST_REQUIRED, key,
				"slot %d lacks host authority to override world knob '%s'" % [acting_slot, key],
				raw_v, fallback_val, acting_slot
			))
			continue

		var vr := validate_definition_value(kdef, raw_v, clamp_numeric, acting_slot)
		for dg: Dictionary in (vr["diagnostics"] as Array):
			diagnostics.append(dg)
		if bool(vr["ok"]):
			validated_overrides[key] = vr["value"]
			if bool(vr["clamped"]):
				clamped_keys.append(key)
		else:
			rejected_keys.append(key)
			validated_overrides[key] = _clone_val(kdef.get("default"))

	var resolved := get_world_defaults()
	for ok_k: String in _world_overrides.keys():
		resolved[ok_k] = _clone_val(_world_overrides[ok_k])
	if effective_host:
		for vk: String in validated_overrides.keys():
			resolved[vk] = _clone_val(validated_overrides[vk])

	var had_errors := false
	for dg: Dictionary in diagnostics:
		if String(dg.get("severity", "")) == "error":
			had_errors = true
			break

	return {
		"ok": not had_errors,
		"acting_slot": acting_slot,
		"is_host": effective_host,
		"validated_overrides": validated_overrides,
		"resolved": resolved,
		"diagnostics": diagnostics,
		"rejected_keys": rejected_keys,
		"clamped_keys": clamped_keys,
		"unknown_keys": unknown_keys,
		"host_blocked_keys": host_blocked_keys,
		"fingerprint": RealmRng.hash_variant(resolved),
	}


## Validates and applies world config overrides into authoritative validator state.
## Non-host calls NEVER mutate host state and record `host_authority_required` diagnostics.
func apply_world_overrides(
	overrides: Dictionary,
	acting_slot: int = HOST_SLOT,
	clamp_numeric: bool = true,
	host_override: int = -1
) -> Dictionary:
	var res := validate_world_overrides(overrides, acting_slot, clamp_numeric, host_override)
	_record_diagnostics(res["diagnostics"] as Array, res["validated_overrides"] as Dictionary, res["rejected_keys"] as Array)
	if bool(res["is_host"]):
		var val_ov: Dictionary = res["validated_overrides"] as Dictionary
		for k: String in val_ov.keys():
			_world_overrides[k] = _clone_val(val_ov[k])
	res["world_fingerprint"] = compute_world_fingerprint()
	return res


## Validates a client preferences override Dictionary for `slot` against `data/config/client_prefs.json`.
## Allows per-player prefs independently for any valid slot (0..254) with 0 cross-slot bleed,
## while rejecting non-host attempts to mutate host-scoped prefs or world knobs (`host_authority_required`).
func validate_client_prefs(
	slot: int,
	overrides: Dictionary,
	clamp_numeric: bool = true,
	host_override: int = -1
) -> Dictionary:
	var diagnostics: Array[Dictionary] = []
	if not is_valid_slot(slot):
		diagnostics.append(_make_diag(
			"error", DIAG_INVALID_SLOT, "slot",
			"invalid player slot %d (must be 0..%d)" % [slot, MAX_SLOT],
			slot, HOST_SLOT, slot
		))
		return {
			"ok": false,
			"slot": slot,
			"is_host": false,
			"validated_per_player": {},
			"validated_host": {},
			"resolved_slot": {},
			"diagnostics": diagnostics,
			"rejected_keys": ["slot"],
			"clamped_keys": [],
			"unknown_keys": [],
			"host_blocked_keys": [],
		}

	var effective_host := is_host_slot(slot) if host_override < 0 else (host_override != 0)
	var validated_per_player: Dictionary = {}
	var validated_host: Dictionary = {}
	var rejected_keys: Array[String] = []
	var clamped_keys: Array[String] = []
	var unknown_keys: Array[String] = []
	var host_blocked_keys: Array[String] = []

	var sorted_keys := _sorted_string_keys_checked(overrides, diagnostics, slot)

	for raw_key: String in sorted_keys:
		var raw_v: Variant = overrides[raw_key] if overrides.has(raw_key) else overrides[StringName(raw_key)]
		var canon_key := resolve_legacy_pref_key(raw_key)

		if canon_key == "":
			# Check if a non-host tried to smuggle a host-authoritative world knob through client prefs!
			if world_knobs_by_key.has(raw_key):
				var wdef: Dictionary = world_knobs_by_key[raw_key] as Dictionary
				var wfallback: Variant = _clone_val(_world_overrides.get(raw_key, wdef.get("default")))
				if not effective_host:
					host_blocked_keys.append(raw_key)
					rejected_keys.append(raw_key)
					diagnostics.append(_make_diag(
						"error", DIAG_HOST_REQUIRED, raw_key,
						"slot %d cannot override host-authoritative world knob '%s' via client prefs" % [slot, raw_key],
						raw_v, wfallback, slot
					))
				else:
					unknown_keys.append(raw_key)
					diagnostics.append(_make_diag(
						"warning", DIAG_UNKNOWN_KEY, raw_key,
						"world knob '%s' ignored in client prefs (apply via world overrides)" % raw_key,
						raw_v, null, slot
					))
				continue

			unknown_keys.append(raw_key)
			diagnostics.append(_make_diag(
				"warning", DIAG_UNKNOWN_KEY, raw_key,
				"unknown client pref key '%s' ignored" % raw_key,
				raw_v, null, slot
			))
			continue

		if raw_key != canon_key:
			diagnostics.append(_make_diag(
				"info", DIAG_LEGACY_MIGRATED, canon_key,
				"migrated legacy client pref key '%s' -> '%s'" % [raw_key, canon_key],
				raw_key, canon_key, slot
			))

		var pdef: Dictionary = client_prefs_by_key[canon_key] as Dictionary
		var pscope := String(pdef.get("scope", "per_player"))

		if pscope == "host":
			var hfallback: Variant = _clone_val(_host_prefs.get(canon_key, pdef.get("default")))
			if not effective_host:
				host_blocked_keys.append(canon_key)
				rejected_keys.append(canon_key)
				diagnostics.append(_make_diag(
					"error", DIAG_HOST_REQUIRED, canon_key,
					"slot %d lacks host authority to modify host-scoped pref '%s'" % [slot, canon_key],
					raw_v, hfallback, slot
				))
				continue
			var hvr := validate_definition_value(pdef, raw_v, clamp_numeric, slot)
			for dg: Dictionary in (hvr["diagnostics"] as Array):
				diagnostics.append(dg)
			if bool(hvr["ok"]):
				validated_host[canon_key] = hvr["value"]
				if bool(hvr["clamped"]):
					clamped_keys.append(canon_key)
			else:
				rejected_keys.append(canon_key)
				validated_host[canon_key] = _clone_val(pdef.get("default"))
		else:
			var pvr := validate_definition_value(pdef, raw_v, clamp_numeric, slot)
			for dg: Dictionary in (pvr["diagnostics"] as Array):
				diagnostics.append(dg)
			if bool(pvr["ok"]):
				validated_per_player[canon_key] = pvr["value"]
				if bool(pvr["clamped"]):
					clamped_keys.append(canon_key)
			else:
				rejected_keys.append(canon_key)
				validated_per_player[canon_key] = _clone_val(pdef.get("default"))

	var resolved_slot := get_slot_prefs(slot)
	for pk: String in validated_per_player.keys():
		resolved_slot[pk] = _clone_val(validated_per_player[pk])

	var had_errors := false
	for dg: Dictionary in diagnostics:
		if String(dg.get("severity", "")) == "error":
			had_errors = true
			break

	return {
		"ok": not had_errors,
		"slot": slot,
		"is_host": effective_host,
		"validated_per_player": validated_per_player,
		"validated_host": validated_host,
		"resolved_slot": resolved_slot,
		"diagnostics": diagnostics,
		"rejected_keys": rejected_keys,
		"clamped_keys": clamped_keys,
		"unknown_keys": unknown_keys,
		"host_blocked_keys": host_blocked_keys,
		"slot_fingerprint": RealmRng.hash_variant(resolved_slot),
	}


## Validates and applies client prefs for `slot` with strict per-slot isolation (0 cross-slot bleed!).
func apply_client_prefs(
	slot: int,
	overrides: Dictionary,
	clamp_numeric: bool = true,
	host_override: int = -1
) -> Dictionary:
	var res := validate_client_prefs(slot, overrides, clamp_numeric, host_override)
	if not is_valid_slot(slot):
		_record_diagnostics(res["diagnostics"] as Array, {}, res["rejected_keys"] as Array)
		return res
	var vpp: Dictionary = res["validated_per_player"] as Dictionary
	var vh: Dictionary = res["validated_host"] as Dictionary
	var combined_applied: Dictionary = {}
	for k: String in vpp.keys():
		combined_applied[k] = vpp[k]
	for k: String in vh.keys():
		combined_applied[k] = vh[k]
	_record_diagnostics(res["diagnostics"] as Array, combined_applied, res["rejected_keys"] as Array)

	var sv := _ensure_slot_prefs(slot)
	for pk: String in vpp.keys():
		sv[pk] = _clone_val(vpp[pk])
	if bool(res["is_host"]):
		for hk: String in vh.keys():
			_host_prefs[hk] = _clone_val(vh[hk])
	res["resolved_slot"] = get_slot_prefs(slot)
	res["slot_fingerprint"] = compute_slot_prefs_fingerprint(slot)
	return res


# ==============================================================================
# JSON File Validation (Graceful Corrupt / Malformed JSON Handling)
# ==============================================================================

func validate_world_override_file(
	path: String,
	acting_slot: int = HOST_SLOT,
	clamp_numeric: bool = true,
	host_override: int = -1
) -> Dictionary:
	var parsed := _read_json_file_strict(path)
	if not bool(parsed["ok"]):
		var code := DIAG_FILE_NOT_FOUND if bool(parsed.get("missing", false)) else DIAG_MALFORMED_JSON
		var dg := _make_diag("error", code, path, String(parsed["error"]), null, get_world_defaults(), acting_slot)
		_audit_counters["parse_errors"] = int(_audit_counters["parse_errors"]) + 1
		_last_diagnostics.append(dg)
		return {
			"ok": false,
			"parse_error": true,
			"acting_slot": acting_slot,
			"is_host": is_host_slot(acting_slot) if host_override < 0 else (host_override != 0),
			"validated_overrides": {},
			"resolved": get_world_resolved(),
			"diagnostics": [dg],
			"rejected_keys": [],
			"clamped_keys": [],
			"unknown_keys": [],
			"host_blocked_keys": [],
		}
	if not (parsed["value"] is Dictionary):
		var dg2 := _make_diag("error", DIAG_MALFORMED_JSON, path, "override JSON root must be an object", parsed["value"], get_world_defaults(), acting_slot)
		_audit_counters["parse_errors"] = int(_audit_counters["parse_errors"]) + 1
		_last_diagnostics.append(dg2)
		return {
			"ok": false,
			"parse_error": true,
			"acting_slot": acting_slot,
			"is_host": is_host_slot(acting_slot) if host_override < 0 else (host_override != 0),
			"validated_overrides": {},
			"resolved": get_world_resolved(),
			"diagnostics": [dg2],
			"rejected_keys": [],
			"clamped_keys": [],
			"unknown_keys": [],
			"host_blocked_keys": [],
		}
	var res := validate_world_overrides(parsed["value"] as Dictionary, acting_slot, clamp_numeric, host_override)
	res["parse_error"] = false
	return res


func apply_world_override_file(
	path: String,
	acting_slot: int = HOST_SLOT,
	clamp_numeric: bool = true,
	host_override: int = -1
) -> Dictionary:
	var parsed := _read_json_file_strict(path)
	if not bool(parsed["ok"]) or not (parsed["value"] is Dictionary):
		return validate_world_override_file(path, acting_slot, clamp_numeric, host_override)
	var res := apply_world_overrides(parsed["value"] as Dictionary, acting_slot, clamp_numeric, host_override)
	res["parse_error"] = false
	return res


func validate_client_prefs_file(
	slot: int,
	path: String,
	clamp_numeric: bool = true,
	host_override: int = -1
) -> Dictionary:
	var parsed := _read_json_file_strict(path)
	if not bool(parsed["ok"]) or not (parsed["value"] is Dictionary):
		var code := DIAG_FILE_NOT_FOUND if bool(parsed.get("missing", false)) else DIAG_MALFORMED_JSON
		var err_s := String(parsed.get("error", "client prefs JSON root must be an object"))
		if err_s == "":
			err_s = "client prefs JSON root must be an object"
		var dg := _make_diag("error", code, path, err_s, null, get_slot_prefs(slot), slot)
		_audit_counters["parse_errors"] = int(_audit_counters["parse_errors"]) + 1
		_last_diagnostics.append(dg)
		return {
			"ok": false,
			"parse_error": true,
			"slot": slot,
			"is_host": is_host_slot(slot) if host_override < 0 else (host_override != 0),
			"validated_per_player": {},
			"validated_host": {},
			"resolved_slot": get_slot_prefs(slot),
			"diagnostics": [dg],
			"rejected_keys": [],
			"clamped_keys": [],
			"unknown_keys": [],
			"host_blocked_keys": [],
		}
	var res := validate_client_prefs(slot, parsed["value"] as Dictionary, clamp_numeric, host_override)
	res["parse_error"] = false
	return res


func apply_client_prefs_file(
	slot: int,
	path: String,
	clamp_numeric: bool = true,
	host_override: int = -1
) -> Dictionary:
	var parsed := _read_json_file_strict(path)
	if not bool(parsed["ok"]) or not (parsed["value"] is Dictionary):
		return validate_client_prefs_file(slot, path, clamp_numeric, host_override)
	var res := apply_client_prefs(slot, parsed["value"] as Dictionary, clamp_numeric, host_override)
	res["parse_error"] = false
	return res


# ==============================================================================
# State Queries, Defaults, Fingerprints & Lossless Export / Import
# ==============================================================================

func get_world_defaults() -> Dictionary:
	var out: Dictionary = {}
	for kd: Dictionary in world_knobs_ordered:
		out[String(kd["key"])] = _clone_val(kd.get("default"))
	return out


func get_client_pref_defaults(scope_filter: String = "per_player") -> Dictionary:
	var out: Dictionary = {}
	for pd: Dictionary in client_prefs_ordered:
		var sc := String(pd.get("scope", "per_player"))
		if scope_filter == "all" or sc == scope_filter:
			out[String(pd["key"])] = _clone_val(pd.get("default"))
	return out


func get_world_overrides() -> Dictionary:
	return _world_overrides.duplicate(true)


func get_world_resolved() -> Dictionary:
	var out := get_world_defaults()
	for k: String in _world_overrides.keys():
		out[k] = _clone_val(_world_overrides[k])
	return out


func get_world_value(key: String) -> Variant:
	if _world_overrides.has(key):
		return _clone_val(_world_overrides[key])
	if world_knobs_by_key.has(key):
		return _clone_val((world_knobs_by_key[key] as Dictionary).get("default"))
	return null


func get_host_prefs() -> Dictionary:
	var out := get_client_pref_defaults("host")
	for k: String in _host_prefs.keys():
		out[k] = _clone_val(_host_prefs[k])
	return out


func get_host_pref_value(key: String) -> Variant:
	var ck := resolve_legacy_pref_key(key)
	if ck == "" or not client_prefs_by_key.has(ck):
		return null
	if _host_prefs.has(ck):
		return _clone_val(_host_prefs[ck])
	return _clone_val((client_prefs_by_key[ck] as Dictionary).get("default"))


func _ensure_slot_prefs(slot: int) -> Dictionary:
	if not _slot_prefs.has(slot):
		_slot_prefs[slot] = get_client_pref_defaults("per_player")
	return _slot_prefs[slot] as Dictionary


func get_slot_prefs(slot: int) -> Dictionary:
	if not is_valid_slot(slot):
		return {}
	if not _slot_prefs.has(slot):
		return get_client_pref_defaults("per_player")
	return (_slot_prefs[slot] as Dictionary).duplicate(true)


func get_slot_pref_value(slot: int, key: String) -> Variant:
	var ck := resolve_legacy_pref_key(key)
	if ck == "" or not client_prefs_by_key.has(ck):
		return null
	var pd: Dictionary = client_prefs_by_key[ck] as Dictionary
	if String(pd.get("scope", "per_player")) == "host":
		return get_host_pref_value(ck)
	if not is_valid_slot(slot):
		return _clone_val(pd.get("default"))
	if _slot_prefs.has(slot):
		var sv: Dictionary = _slot_prefs[slot] as Dictionary
		if sv.has(ck):
			return _clone_val(sv[ck])
	return _clone_val(pd.get("default"))


func active_pref_slots() -> Array[int]:
	var out: Array[int] = []
	for sk: Variant in _slot_prefs.keys():
		out.append(int(sk))
	out.sort()
	return out


func get_last_diagnostics() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for dg: Dictionary in _last_diagnostics:
		out.append(dg.duplicate(true))
	return out


func clear_diagnostics() -> void:
	_last_diagnostics.clear()


func get_audit_summary() -> Dictionary:
	return {
		"world_knob_count": world_knob_count(),
		"client_pref_count": client_pref_count(),
		"per_player_pref_count": per_player_pref_count(),
		"host_pref_count": host_pref_count(),
		"schema_collisions": schema_collisions.size(),
		"active_world_overrides": _world_overrides.size(),
		"active_pref_slots": active_pref_slots(),
		"counters": _audit_counters.duplicate(true),
		"world_fingerprint": compute_world_fingerprint(),
		"config_fingerprint": compute_config_fingerprint(),
	}


## Deterministic SHA-256 of the resolved host-authoritative world config ONLY
## (strictly invariant to per-player client prefs per MULTIPLAYER_READY rule 10).
func compute_world_fingerprint() -> String:
	return RealmRng.hash_variant({
		"schema_version": world_schema_version,
		"world": get_world_resolved(),
	})


## Deterministic SHA-256 of one player slot's validated per-player client prefs.
func compute_slot_prefs_fingerprint(slot: int) -> String:
	return RealmRng.hash_variant({
		"schema_version": client_prefs_schema_version,
		"slot": slot,
		"prefs": get_slot_prefs(slot),
	})


## Deterministic SHA-256 of the complete exported validator state.
func compute_config_fingerprint() -> String:
	return RealmRng.hash_variant(export_state_dict())


## Lossless JSON-safe state export (NO var_to_bytes, NO save/load/to_dict/from_dict).
func export_state_dict() -> Dictionary:
	var slot_map: Dictionary = {}
	for sl: int in active_pref_slots():
		slot_map[str(sl)] = (_slot_prefs[sl] as Dictionary).duplicate(true)
	var raw_state := {
		"format": STATE_FORMAT,
		"version": STATE_VERSION,
		"world_schema_version": world_schema_version,
		"client_prefs_schema_version": client_prefs_schema_version,
		"world_overrides": _world_overrides.duplicate(true),
		"host_prefs": _host_prefs.duplicate(true),
		"slot_prefs": slot_map,
		"audit_counters": _audit_counters.duplicate(true),
	}
	var enc := RealmRng.encode_json_safe_checked(raw_state)
	if not bool(enc["ok"]):
		return raw_state
	return enc["value"] as Dictionary


## Lossless state import with full schema re-validation on every imported override.
func import_state_dict(raw_state: Variant) -> Dictionary:
	if not (raw_state is Dictionary):
		return {"ok": false, "error": "state payload must be a Dictionary"}
	var dec := RealmRng.decode_json_safe_checked(raw_state)
	if not bool(dec["ok"]) or not (dec["value"] is Dictionary):
		return {"ok": false, "error": String(dec.get("error", "invalid encoded state"))}
	var d: Dictionary = dec["value"] as Dictionary
	if String(d.get("format", "")) != STATE_FORMAT:
		return {"ok": false, "error": "unexpected state format '%s'" % String(d.get("format", ""))}

	if world_knobs_by_key.is_empty() or client_prefs_by_key.is_empty():
		var lr := load_schemas()
		if not bool(lr["ok"]):
			return {"ok": false, "error": "failed to load schemas during import"}

	# Stage clean state before committing
	var prev_world := _world_overrides.duplicate(true)
	var prev_host := _host_prefs.duplicate(true)
	var prev_slots := _slot_prefs.duplicate(true)
	var prev_counters := _audit_counters.duplicate(true)

	_world_overrides.clear()
	_host_prefs = get_client_pref_defaults("host")
	_slot_prefs.clear()

	var w_in: Variant = d.get("world_overrides", {})
	if not (w_in is Dictionary):
		_world_overrides = prev_world
		_host_prefs = prev_host
		_slot_prefs = prev_slots
		return {"ok": false, "error": "world_overrides must be a Dictionary"}
	var w_res := validate_world_overrides(w_in as Dictionary, HOST_SLOT, true, 1)
	for wk: String in (w_res["validated_overrides"] as Dictionary).keys():
		_world_overrides[wk] = _clone_val((w_res["validated_overrides"] as Dictionary)[wk])

	var h_in: Variant = d.get("host_prefs", {})
	if h_in is Dictionary:
		var h_res := validate_client_prefs(HOST_SLOT, h_in as Dictionary, true, 1)
		for hk: String in (h_res["validated_host"] as Dictionary).keys():
			_host_prefs[hk] = _clone_val((h_res["validated_host"] as Dictionary)[hk])

	var s_in: Variant = d.get("slot_prefs", {})
	if s_in is Dictionary:
		var sd: Dictionary = s_in as Dictionary
		var s_keys: Array[String] = []
		for sk: Variant in sd.keys():
			s_keys.append(String(sk))
		s_keys.sort()
		for sks: String in s_keys:
			if not sks.is_valid_int():
				continue
			var sl := sks.to_int()
			if not is_valid_slot(sl):
				continue
			var row_v: Variant = sd[sks]
			if not (row_v is Dictionary):
				continue
			var p_res := validate_client_prefs(sl, row_v as Dictionary, true, 1 if sl == HOST_SLOT else 0)
			var dest := _ensure_slot_prefs(sl)
			for pk: String in (p_res["validated_per_player"] as Dictionary).keys():
				dest[pk] = _clone_val((p_res["validated_per_player"] as Dictionary)[pk])

	var ac_in: Variant = d.get("audit_counters", {})
	if ac_in is Dictionary:
		var acd: Dictionary = ac_in as Dictionary
		for ak: String in _audit_counters.keys():
			if acd.has(ak):
				_audit_counters[ak] = int(acd[ak])
	else:
		_audit_counters = prev_counters

	return {
		"ok": true,
		"error": "",
		"world_fingerprint": compute_world_fingerprint(),
		"config_fingerprint": compute_config_fingerprint(),
	}


# ==============================================================================
# Internal Helpers
# ==============================================================================

static func _read_json_file_strict(path: String) -> Dictionary:
	var resolved := DataRoot.path(path)
	if not FileAccess.file_exists(resolved):
		return {"ok": false, "missing": true, "value": null, "error": "file not found: %s" % resolved}
	var raw := FileAccess.get_file_as_string(resolved)
	if raw.strip_edges() == "":
		return {"ok": false, "missing": false, "value": null, "error": "empty JSON file: %s" % resolved}
	var parsed := RealmRng.parse_json_safe(raw)
	if not bool(parsed["ok"]):
		return {"ok": false, "missing": false, "value": null, "error": "malformed JSON in %s: %s" % [resolved, String(parsed["error"])]}
	return {"ok": true, "missing": false, "value": parsed["value"], "error": ""}


static func _make_diag(
	severity: String,
	code: String,
	key: String,
	reason: String,
	original: Variant,
	clamped_or_fallback: Variant,
	slot: int
) -> Dictionary:
	return {
		"severity": severity,
		"code": code,
		"key": key,
		"reason": reason,
		"original": _clone_val(original),
		"clamped_or_fallback": _clone_val(clamped_or_fallback),
		"slot": slot,
	}


static func _clone_val(v: Variant) -> Variant:
	if v is Dictionary:
		return (v as Dictionary).duplicate(true)
	if v is Array:
		return (v as Array).duplicate(true)
	return v


static func _try_exact_int(v: Variant) -> Dictionary:
	if v is bool:
		return {"ok": false, "value": 0}
	if v is int:
		return {"ok": true, "value": int(v)}
	if v is float:
		var fv := float(v)
		if is_finite(fv) and absf(fv - roundf(fv)) <= 1e-6:
			return {"ok": true, "value": int(round(fv))}
	return {"ok": false, "value": 0}


static func _append_supported_range_warning(
	kdef: Dictionary,
	fv: float,
	key: String,
	slot: int,
	diags: Array[Dictionary]
) -> void:
	if not (kdef.get("supported_range") is Array):
		return
	var sr: Array = kdef["supported_range"] as Array
	if sr.size() != 2:
		return
	var slo := float(sr[0])
	var shi := float(sr[1])
	if fv < slo or fv > shi:
		diags.append(_make_diag(
			"warning", DIAG_SUPPORTED_RANGE, key,
			"%s=%s outside supported_range [%s, %s]" % [key, str(fv), str(sr[0]), str(sr[1])],
			fv, fv, slot
		))


static func _sorted_string_keys_checked(
	d: Dictionary,
	diagnostics: Array[Dictionary],
	slot: int
) -> Array[String]:
	var keys: Array[String] = []
	var seen: Dictionary = {}
	for k: Variant in d.keys():
		if not (k is String or k is StringName):
			diagnostics.append(_make_diag(
				"error", DIAG_NON_STRING_KEY, str(k),
				"override key must be String, got %s" % type_string(typeof(k)),
				k, null, slot
			))
			continue
		var ks := String(k)
		if not seen.has(ks):
			seen[ks] = true
			keys.append(ks)
	keys.sort()
	return keys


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


func _record_diagnostics(diags: Array, applied_map: Dictionary, rejected_keys: Array) -> void:
	var rej_set: Dictionary = {}
	for rk: Variant in rejected_keys:
		rej_set[String(rk)] = true
	for ak: Variant in applied_map.keys():
		if not rej_set.has(String(ak)):
			_audit_counters["accepted"] = int(_audit_counters["accepted"]) + 1
	for dg_v: Variant in diags:
		if not (dg_v is Dictionary):
			continue
		var dg: Dictionary = dg_v as Dictionary
		_last_diagnostics.append(dg.duplicate(true))
		var code := String(dg.get("code", ""))
		match code:
			DIAG_RANGE_CLAMPED:
				_audit_counters["clamped"] = int(_audit_counters["clamped"]) + 1
			DIAG_TYPE_MISMATCH, DIAG_NON_FINITE:
				_audit_counters["rejected_type"] = int(_audit_counters["rejected_type"]) + 1
			DIAG_INVALID_ENUM, DIAG_UNAVAILABLE_ENUM:
				_audit_counters["rejected_enum"] = int(_audit_counters["rejected_enum"]) + 1
			DIAG_DIVISIBILITY, DIAG_MULTIPLE_OF, DIAG_INVALID_SET, DIAG_INVALID_INT_RANGE, DIAG_INVALID_WEIGHTS, DIAG_INVALID_BIOME_SET, DIAG_INVALID_SEED:
				_audit_counters["rejected_constraint"] = int(_audit_counters["rejected_constraint"]) + 1
			DIAG_UNKNOWN_KEY:
				_audit_counters["unknown_ignored"] = int(_audit_counters["unknown_ignored"]) + 1
			DIAG_HOST_REQUIRED:
				_audit_counters["host_blocked"] = int(_audit_counters["host_blocked"]) + 1
			DIAG_LEGACY_MIGRATED:
				_audit_counters["legacy_migrated"] = int(_audit_counters["legacy_migrated"]) + 1
	if _last_diagnostics.size() > 256:
		_last_diagnostics = _last_diagnostics.slice(_last_diagnostics.size() - 256)
