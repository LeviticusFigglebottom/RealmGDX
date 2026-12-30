class_name ClientPrefsStore
extends RefCounted
## Canonical data-driven client preferences & host save-policy store for RealmGDX
## (data/config/client_prefs.json, JOB-032, docs/CLIENT_PREFS.md, docs/MULTIPLAYER_READY.md rule 10).
##
## - Loads all 40 prefs (34 `per_player` + 6 `host`) across 7 groups dynamically via DataRoot.
## - Strictly validates types, clamps ranges, enforces enum domains, and rejects NaN/Inf.
## - Persists per-slot `prefs_<slot>.cfg` and host `host_prefs.cfg` cleanly OUTSIDE world saves
##   (migrating legacy `m2_prefs_<slot>.cfg` keys automatically on first read).
## - Exposes `player_scope_knobs(slot)` for `PLYR` chunk mirroring (docs/SAVES.md §2 & §4).
## - ZERO player singletons, ZERO raw RNG calls, ZERO var_to_bytes.

const SCHEMA_REL_PATH := "config/client_prefs.json"
const MAX_SLOT := 254
const PLYR_MIRROR_VERSION := 1

var schema_version: int = 0
var storage_cfg: Dictionary = {
	"per_player": "user://prefs_<slot>.cfg",
	"host": "user://host_prefs.cfg",
	"legacy_per_player": "user://m2_prefs_<slot>.cfg",
}
## Defaults that changed with the camera overhaul (COMBAT_CONTROLS_AUDIT_SPEC 7.3): key -> the old default.
## A prefs file written before the overhaul (it has no FLIP_MARKER_KEY row) that still holds the old default
## is read as "never set" (see load_slot).
const FLIPPED_DEFAULTS := {"camera.perspective": "first_person", "camera.fov_deg": 68.0}
const FLIP_MARKER_KEY := "camera.tp_distance_m"

## The picture's quality has a value of its own; before, a choice was kept as the draw distance, and read by these limits.
const QUALITY_KEY := "graphics.quality"
const DISTANCE_KEY := "display.render_distance"

var storage_dir: String = "user://"

var groups_ordered: Array[Dictionary] = []
var groups_by_id: Dictionary = {}
var prefs_ordered: Array[Dictionary] = []
var prefs_by_key: Dictionary = {}
var per_player_keys: Array[String] = []
var host_keys: Array[String] = []
var legacy_key_map: Dictionary = {}       # legacy_key -> canonical key
var action_id_map: Dictionary = {}        # action_id -> canonical key

# Strictly per-slot values (`slot: int -> Dictionary`) and host policy values
var _slot_values: Dictionary = {}
var _host_values: Dictionary = {}


func _init(auto_load: bool = true, custom_schema_path: String = "", custom_storage_dir: String = "") -> void:
	if custom_storage_dir != "":
		storage_dir = custom_storage_dir
	if auto_load:
		load_schema(custom_schema_path)


static func is_valid_slot(slot: int) -> bool:
	return slot >= 0 and slot <= MAX_SLOT


## Loads data/config/client_prefs.json dynamically via DataRoot (or an explicit path).
func load_schema(custom_path: String = "") -> Dictionary:
	groups_ordered.clear()
	groups_by_id.clear()
	prefs_ordered.clear()
	prefs_by_key.clear()
	per_player_keys.clear()
	host_keys.clear()
	legacy_key_map.clear()
	action_id_map.clear()
	_slot_values.clear()
	_host_values.clear()
	schema_version = 0

	var target := custom_path if custom_path != "" else SCHEMA_REL_PATH
	var parsed: Variant = DataRoot.load_json(target)
	if not (parsed is Dictionary):
		return {"ok": false, "error": "cannot load client prefs schema from %s" % target}
	var root: Dictionary = parsed
	if String(root.get("format", "")) != "realm-client-prefs-schema":
		return {"ok": false, "error": "unexpected client prefs format '%s'" % String(root.get("format", ""))}
	if not (root.get("groups") is Array) or not (root.get("prefs") is Array):
		return {"ok": false, "error": "client_prefs.json missing groups[] or prefs[]"}

	schema_version = int(root.get("schema_version", 1))
	if root.get("storage") is Dictionary:
		storage_cfg = (root["storage"] as Dictionary).duplicate(true)

	for g_v in (root["groups"] as Array):
		if g_v is Dictionary and (g_v as Dictionary).has("id"):
			var gd := (g_v as Dictionary).duplicate(true)
			groups_ordered.append(gd)
			groups_by_id[String(gd["id"])] = gd

	for p_v in (root["prefs"] as Array):
		if not (p_v is Dictionary):
			continue
		var pd := (p_v as Dictionary).duplicate(true)
		var key := String(pd.get("key", "")).strip_edges()
		if key == "" or prefs_by_key.has(key):
			continue
		var ptype := String(pd.get("type", ""))
		if ptype == "int":
			pd["default"] = int(pd.get("default", 0))
			if pd.get("range") is Array and (pd["range"] as Array).size() == 2:
				pd["range"] = [int((pd["range"] as Array)[0]), int((pd["range"] as Array)[1])]
			if pd.has("step"):
				pd["step"] = int(pd["step"])
		elif ptype == "float":
			pd["default"] = float(pd.get("default", 0.0))
			if pd.get("range") is Array and (pd["range"] as Array).size() == 2:
				pd["range"] = [float((pd["range"] as Array)[0]), float((pd["range"] as Array)[1])]
			if pd.has("step"):
				pd["step"] = float(pd["step"])
		elif ptype == "bool":
			pd["default"] = bool(pd.get("default", false))
		elif ptype == "enum":
			pd["default"] = String(pd.get("default", ""))

		prefs_ordered.append(pd)
		prefs_by_key[key] = pd
		var scope := String(pd.get("scope", "per_player"))
		if scope == "host":
			host_keys.append(key)
			_host_values[key] = pd["default"]
		else:
			per_player_keys.append(key)
		if pd.has("legacy_key") and String(pd["legacy_key"]).strip_edges() != "":
			legacy_key_map[String(pd["legacy_key"]).strip_edges()] = key
		if pd.has("action_id") and String(pd["action_id"]).strip_edges() != "":
			action_id_map[String(pd["action_id"]).strip_edges()] = key

	return {
		"ok": true,
		"error": "",
		"total": prefs_ordered.size(),
		"per_player": per_player_keys.size(),
		"host": host_keys.size(),
		"groups": groups_ordered.size(),
	}


func pref_count() -> int:
	return prefs_ordered.size()


func per_player_count() -> int:
	return per_player_keys.size()


func host_count() -> int:
	return host_keys.size()


func has_pref(key: String) -> bool:
	return prefs_by_key.has(key)


func get_pref_def(key: String) -> Dictionary:
	return (prefs_by_key.get(key, {}) as Dictionary).duplicate(true)


func prefs_in_group(group_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for pd: Dictionary in prefs_ordered:
		if String(pd.get("group", "")) == group_id:
			out.append(pd.duplicate(true))
	return out


func _ensure_slot(slot: int) -> Dictionary:
	if not _slot_values.has(slot):
		var defs: Dictionary = {}
		for key: String in per_player_keys:
			defs[key] = (prefs_by_key[key] as Dictionary)["default"]
		_slot_values[slot] = defs
	return _slot_values[slot]


## Validates (and optionally clamps) a single preference value against data/config/client_prefs.json.
func validate_value(key: String, raw_value: Variant, clamp_ranges: bool = true) -> Dictionary:
	if not prefs_by_key.has(key):
		return {"ok": false, "value": null, "clamped": false, "error": "unknown client pref '%s'" % key}
	var pd: Dictionary = prefs_by_key[key]
	var ptype := String(pd.get("type", ""))
	var rng: Array = pd.get("range", []) if pd.get("range") is Array else []

	match ptype:
		"bool":
			if not (raw_value is bool):
				return {"ok": false, "value": null, "clamped": false, "error": "%s expects bool" % key}
			return {"ok": true, "value": bool(raw_value), "clamped": false, "error": ""}
		"int":
			if raw_value is bool or not (raw_value is int or raw_value is float):
				return {"ok": false, "value": null, "clamped": false, "error": "%s expects int" % key}
			var iv: int = 0
			if raw_value is float:
				var fv := float(raw_value)
				if not is_finite(fv) or absf(fv - roundf(fv)) > 1e-6:
					return {"ok": false, "value": null, "clamped": false, "error": "%s expects whole finite int" % key}
				iv = int(round(fv))
			else:
				iv = int(raw_value)
			var clamped := false
			if rng.size() == 2:
				var lo := int(rng[0])
				var hi := int(rng[1])
				if iv < lo or iv > hi:
					if not clamp_ranges:
						return {"ok": false, "value": null, "clamped": false, "error": "%s=%d outside [%d, %d]" % [key, iv, lo, hi]}
					iv = clampi(iv, lo, hi)
					clamped = true
			return {"ok": true, "value": iv, "clamped": clamped, "error": ""}
		"float":
			if raw_value is bool or not (raw_value is int or raw_value is float):
				return {"ok": false, "value": null, "clamped": false, "error": "%s expects float" % key}
			var fv := float(raw_value)
			if not is_finite(fv):
				return {"ok": false, "value": null, "clamped": false, "error": "%s must be finite" % key}
			var clamped := false
			if rng.size() == 2:
				var lo := float(rng[0])
				var hi := float(rng[1])
				if fv < lo or fv > hi:
					if not clamp_ranges:
						return {"ok": false, "value": null, "clamped": false, "error": "%s=%.3f outside [%.3f, %.3f]" % [key, fv, lo, hi]}
					fv = clampf(fv, lo, hi)
					clamped = true
			return {"ok": true, "value": snappedf(fv, 0.0001), "clamped": clamped, "error": ""}
		"enum":
			if not (raw_value is String or raw_value is StringName):
				return {"ok": false, "value": null, "clamped": false, "error": "%s expects enum String" % key}
			var sv := String(raw_value)
			var vals: Array = pd.get("values", [])
			if not (sv in vals):
				return {"ok": false, "value": null, "clamped": false, "error": "invalid option '%s' for %s (allowed: %s)" % [sv, key, ", ".join(vals)]}
			return {"ok": true, "value": sv, "clamped": false, "error": ""}
		_:
			return {"ok": false, "value": null, "clamped": false, "error": "unsupported pref type '%s'" % ptype}


func get_pref(slot: int, key: String) -> Variant:
	if not prefs_by_key.has(key):
		return null
	var pd: Dictionary = prefs_by_key[key]
	if String(pd.get("scope", "per_player")) == "host":
		return _host_values.get(key, pd["default"])
	if not is_valid_slot(slot):
		return pd["default"]
	var sv := _ensure_slot(slot)
	return sv.get(key, pd["default"])


## Effective head bob intensity for `slot`: forced to 0.0 whenever accessibility.motion_reduction is true.
func effective_head_bob(slot: int) -> float:
	if bool(get_pref(slot, "accessibility.motion_reduction")):
		return 0.0
	return float(get_pref(slot, "camera.head_bob"))


func set_pref(slot: int, key: String, raw_value: Variant, clamp_ranges: bool = true, is_host_caller: bool = true) -> Dictionary:
	if not prefs_by_key.has(key):
		return {"ok": false, "error": "unknown client pref '%s'" % key}
	var pd: Dictionary = prefs_by_key[key]
	var scope := String(pd.get("scope", "per_player"))
	if scope == "host":
		if not is_host_caller:
			return {"ok": false, "code": "host_only", "error": "host preference '%s' is read-only for remote players" % key}
		return set_host_pref(key, raw_value, clamp_ranges)
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid player slot %d" % slot}
	var vr := validate_value(key, raw_value, clamp_ranges)
	if not bool(vr["ok"]):
		return vr
	var sv := _ensure_slot(slot)
	sv[key] = vr["value"]
	return {"ok": true, "error": "", "slot": slot, "key": key, "value": vr["value"], "clamped": bool(vr["clamped"])}


func set_host_pref(key: String, raw_value: Variant, clamp_ranges: bool = true) -> Dictionary:
	if not prefs_by_key.has(key):
		return {"ok": false, "error": "unknown client pref '%s'" % key}
	var pd: Dictionary = prefs_by_key[key]
	if String(pd.get("scope", "per_player")) != "host":
		return {"ok": false, "error": "'%s' is a per_player preference, not a host preference" % key}
	var vr := validate_value(key, raw_value, clamp_ranges)
	if not bool(vr["ok"]):
		return vr
	_host_values[key] = vr["value"]
	return {"ok": true, "error": "", "key": key, "value": vr["value"], "clamped": bool(vr["clamped"])}


func get_slot_prefs(slot: int) -> Dictionary:
	if not is_valid_slot(slot):
		return {}
	return _ensure_slot(slot).duplicate(true)


func get_host_prefs() -> Dictionary:
	return _host_values.duplicate(true)


func reset_slot(slot: int, group_filter: String = "") -> void:
	if not is_valid_slot(slot):
		return
	var sv := _ensure_slot(slot)
	for key: String in per_player_keys:
		var pd: Dictionary = prefs_by_key[key]
		if group_filter != "" and String(pd.get("group", "")) != group_filter:
			continue
		sv[key] = pd["default"]


func reset_host(group_filter: String = "") -> void:
	for key: String in host_keys:
		var pd: Dictionary = prefs_by_key[key]
		if group_filter != "" and String(pd.get("group", "")) != group_filter:
			continue
		_host_values[key] = pd["default"]


# ---- Persistence cleanly outside world saves (prefs_<slot>.cfg & host_prefs.cfg) ----

func _resolve_storage_path(filename: String) -> String:
	if storage_dir.ends_with("://"):
		return storage_dir + filename
	return storage_dir.path_join(filename)


func slot_prefs_path(slot: int) -> String:
	return _resolve_storage_path("prefs_%d.cfg" % slot)


func legacy_slot_prefs_path(slot: int) -> String:
	return _resolve_storage_path("m2_prefs_%d.cfg" % slot)


func host_prefs_path() -> String:
	return _resolve_storage_path("host_prefs.cfg")


static func _ensure_parent_dir(p: String) -> void:
	var abs_p := ProjectSettings.globalize_path(p) if (p.begins_with("user://") or p.begins_with("res://")) else p
	var parent := abs_p.get_base_dir()
	if parent != "" and not DirAccess.dir_exists_absolute(parent):
		DirAccess.make_dir_recursive_absolute(parent)


func save_slot(slot: int) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid player slot %d" % slot}
	var sv := _ensure_slot(slot)
	var p := slot_prefs_path(slot)
	_ensure_parent_dir(p)
	var cf := ConfigFile.new()
	cf.set_value("meta", "schema_version", schema_version)
	cf.set_value("meta", "slot", slot)
	var keys := per_player_keys.duplicate()
	keys.sort()
	for key: String in keys:
		cf.set_value("prefs", key, sv.get(key, (prefs_by_key[key] as Dictionary)["default"]))
	var err := cf.save(p)
	if err != OK:
		return {"ok": false, "error": "cannot save prefs to %s (err=%d)" % [p, err]}
	return {"ok": true, "error": "", "path": p}


static func _safe_load_config(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false, "exists": false, "cf": null}
	var txt := FileAccess.get_file_as_string(path)
	if txt.strip_edges() == "":
		return {"ok": false, "exists": true, "cf": null}
	# Pre-validate basic INI/ConfigFile structure so corrupt files never emit C++ ConfigFile ERROR logs.
	var in_section := false
	for raw_line: String in txt.split("\n"):
		var line := raw_line.strip_edges()
		if line == "" or line.begins_with(";") or line.begins_with("#"):
			continue
		if line.begins_with("["):
			if not line.ends_with("]") or line.length() < 3 or line.find("[", 1) >= 0:
				return {"ok": false, "exists": true, "cf": null}
			in_section = true
			continue
		if not in_section or line.find("=") <= 0:
			return {"ok": false, "exists": true, "cf": null}
	var cf := ConfigFile.new()
	if cf.parse(txt) != OK:
		return {"ok": false, "exists": true, "cf": null}
	return {"ok": true, "exists": true, "cf": cf}


func load_slot(slot: int) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid player slot %d" % slot}
	reset_slot(slot)
	var sv := _ensure_slot(slot)
	var p := slot_prefs_path(slot)
	var legacy_p := legacy_slot_prefs_path(slot)
	var used_path := p
	var migrated_legacy := false

	var cf: ConfigFile = null
	var primary := _safe_load_config(p)
	if bool(primary["ok"]):
		cf = primary["cf"]
	elif bool(primary["exists"]):
		return {"ok": true, "loaded": false, "reset_to_defaults": true, "warning": "Saved preferences corrupt; reset to defaults.", "path": p, "error": ""}
	else:
		var leg := _safe_load_config(legacy_p)
		if bool(leg["ok"]):
			cf = leg["cf"]
			used_path = legacy_p
			migrated_legacy = true
		else:
			return {"ok": true, "loaded": false, "reset_to_defaults": false, "warning": "", "path": p, "error": ""}

	var clamped_keys: Array[String] = []
	var defaulted_keys: Array[String] = []
	var stale_defaults := not migrated_legacy and not cf.has_section_key("prefs", FLIP_MARKER_KEY)
	for key: String in per_player_keys:
		var pd: Dictionary = prefs_by_key[key]
		var found := false
		var raw_val: Variant = pd["default"]
		if cf.has_section_key("prefs", key):
			raw_val = cf.get_value("prefs", key, pd["default"])
			found = true
		elif pd.has("legacy_key"):
			var lk := String(pd["legacy_key"])
			if cf.has_section_key("prefs", lk):
				raw_val = cf.get_value("prefs", lk, pd["default"])
				found = true
		if found and stale_defaults and FLIPPED_DEFAULTS.has(key) and raw_val == FLIPPED_DEFAULTS[key]:
			# save_slot writes every key, so a file from before the flip holds the OLD default whether or not
			# the player ever chose it. Such a value takes the new default, once (the next save has the marker).
			found = false
			defaulted_keys.append(key)
		if found:
			var vr := validate_value(key, raw_val, true)
			if bool(vr["ok"]):
				sv[key] = vr["value"]
				if bool(vr["clamped"]):
					clamped_keys.append(key)
			else:
				sv[key] = pd["default"]
				defaulted_keys.append(key)
	if prefs_by_key.has(QUALITY_KEY) and prefs_by_key.has(DISTANCE_KEY) and not cf.has_section_key("prefs", QUALITY_KEY):
		# A file from before: any distance but the default was a choice of quality. The default itself (192, once read as
		# Medium) stands in every file and says nothing. The next save holds the value, and the distance has no say again.
		var d := int(sv[DISTANCE_KEY])
		if d != int((prefs_by_key[DISTANCE_KEY] as Dictionary)["default"]):
			sv[QUALITY_KEY] = "low" if d <= 140 else ("medium" if d <= 200 else ("ultra" if d >= 340 else "high"))

	return {
		"ok": true,
		"loaded": true,
		"migrated_legacy": migrated_legacy,
		"reset_to_defaults": false,
		"clamped_keys": clamped_keys,
		"defaulted_keys": defaulted_keys,
		"path": used_path,
		"error": "",
	}


func save_host() -> Dictionary:
	var p := host_prefs_path()
	_ensure_parent_dir(p)
	var cf := ConfigFile.new()
	cf.set_value("meta", "schema_version", schema_version)
	var keys := host_keys.duplicate()
	keys.sort()
	for key: String in keys:
		cf.set_value("host", key, _host_values.get(key, (prefs_by_key[key] as Dictionary)["default"]))
	var err := cf.save(p)
	if err != OK:
		return {"ok": false, "error": "cannot save host prefs to %s (err=%d)" % [p, err]}
	return {"ok": true, "error": "", "path": p}


func load_host() -> Dictionary:
	reset_host()
	var p := host_prefs_path()
	var res := _safe_load_config(p)
	if not bool(res["ok"]):
		if bool(res["exists"]):
			return {"ok": true, "loaded": false, "reset_to_defaults": true, "warning": "Host preferences corrupt; reset to defaults.", "path": p, "error": ""}
		return {"ok": true, "loaded": false, "reset_to_defaults": false, "warning": "", "path": p, "error": ""}
	var cf: ConfigFile = res["cf"]

	var clamped_keys: Array[String] = []
	for key: String in host_keys:
		if cf.has_section_key("host", key):
			var raw_val: Variant = cf.get_value("host", key, (prefs_by_key[key] as Dictionary)["default"])
			var vr := validate_value(key, raw_val, true)
			if bool(vr["ok"]):
				_host_values[key] = vr["value"]
				if bool(vr["clamped"]):
					clamped_keys.append(key)
			else:
				_host_values[key] = (prefs_by_key[key] as Dictionary)["default"]
	return {"ok": true, "loaded": true, "reset_to_defaults": false, "clamped_keys": clamped_keys, "path": p, "error": ""}


# ---- PLYR chunk mirroring (docs/SAVES.md §2 & §4: client prefs stay outside world saves, player-scope knobs mirror into PLYR) ----

## Returns a deterministic JSON-safe dictionary of player-scope knobs for mirroring into SaveGame's PLYR slot section.
func player_scope_knobs(slot: int) -> Dictionary:
	if not is_valid_slot(slot):
		return {}
	var sv := _ensure_slot(slot)
	var hold_toggles: Dictionary = {}
	var aids := action_id_map.keys()
	aids.sort()
	for aid_v in aids:
		var aid := String(aid_v)
		var pkey := String(action_id_map[aid])
		hold_toggles[aid] = bool(sv.get(pkey, false))
	return {
		"schema_version": PLYR_MIRROR_VERSION,
		"combat.style": String(sv.get("gameplay.combat_style", "simple")),
		"content.gore": String(sv.get("gameplay.gore", "low")),
		"camera.default": String(sv.get("camera.perspective", "first_person")),
		"accessibility.text_size": float(sv.get("accessibility.text_size", 1.0)),
		"accessibility.colour_blind_cues": String(sv.get("accessibility.colour_blind_cues", "off")),
		"accessibility.motion_reduction": bool(sv.get("accessibility.motion_reduction", false)),
		"input.hold_toggles": hold_toggles,
	}


## GameSession subsystem hooks (optional registration into PLYR chunk).
func save_chunk_tag() -> String:
	return "PLYR"


func to_dict(slot: int) -> Dictionary:
	return player_scope_knobs(slot)


func from_dict(slot: int, d: Variant) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid player slot %d" % slot}
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR player_scope_knobs must be Dictionary"}
	var snap: Dictionary = d
	if snap.has("combat.style"):
		set_pref(slot, "gameplay.combat_style", snap["combat.style"])
	if snap.has("content.gore"):
		set_pref(slot, "gameplay.gore", snap["content.gore"])
	if snap.has("camera.default"):
		set_pref(slot, "camera.perspective", snap["camera.default"])
	if snap.has("accessibility.text_size"):
		set_pref(slot, "accessibility.text_size", snap["accessibility.text_size"])
	if snap.has("accessibility.colour_blind_cues"):
		set_pref(slot, "accessibility.colour_blind_cues", snap["accessibility.colour_blind_cues"])
	if snap.has("accessibility.motion_reduction"):
		set_pref(slot, "accessibility.motion_reduction", snap["accessibility.motion_reduction"])
	if snap.get("input.hold_toggles") is Dictionary:
		var ht: Dictionary = snap["input.hold_toggles"]
		for aid_v in ht.keys():
			var aid := String(aid_v)
			if action_id_map.has(aid):
				set_pref(slot, String(action_id_map[aid]), ht[aid_v])
	return {"ok": true, "error": ""}


func slot_digest(slot: int) -> String:
	return RealmRng.hash_variant(get_slot_prefs(slot))
