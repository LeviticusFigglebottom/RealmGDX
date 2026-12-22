class_name L10nStringTable
extends RefCounted
## Canonical Localisation String-Table Runtime, Per-Slot 2P Locale Isolation & Pseudo-Locale Auditor (Gap G-35).
##
## Architecture:
##   - Loads `data/l10n/ui_<locale>.json` cleanly via `DataRoot` (or an explicit override dir for tests)
##     with automatic fallback to canonical English (`en`) when a key is missing in a secondary locale.
##   - Supports single-pass named `{placeholder}` substitution (`{player}`, `{count}`, `{copper}`,
##     `{settlement}`, `{days}`, etc.) with `{{`/`}}` literal brace escapes and ICU-style plural
##     selection (`zero` / `one` / `other`).
##   - Strictly MULTIPLAYER_READY (`PlayerSlots` per-slot isolation): Player 1 (slot 0) can run `en`
##     while Player 2 (slot 1) runs `pseudo` or any other locale with ZERO cross-slot bleed!
##   - Includes deterministic accented +35% expansion pseudo-locale generator (`generate_pseudo_string`)
##     preserving `{placeholders}` and BBCode tags verbatim, plus `audit_locale_parity()` verifying
##     key, plural-form, and placeholder parity between `en` and any target locale.
##   - Lossless state export/import via `export_state_dict()` / `import_state_dict()` + SHA-256 digest
##     via `RealmRng.hash_variant()` (ZERO `var_to_bytes`/`store_var`, ZERO raw RNG, ZERO raw keys,
##     ZERO player singletons, ZERO static mutable state).

const DataRoot := preload("res://core/data_root.gd")
const RngLib := preload("res://core/rng.gd")
const PlayerSlotsT := preload("res://core/commands/player_slots.gd")

const TABLE_FORMAT := "realm-l10n-string-table/1"
const STATE_FORMAT := "realm-l10n-state/1"
const SCHEMA_VERSION := 1
const DEFAULT_LOCALE := "en"
const PSEUDO_LOCALE := "pseudo"
const L10N_SUBDIR := "l10n"
const FILE_PREFIX := "ui_"
const FILE_SUFFIX := ".json"
const MAX_SLOT := 254
const MAX_DIAGNOSTICS := 256

const REQUIRED_GROUPS: PackedStringArray = [
	"menu",
	"pause",
	"hud",
	"screen",
	"prefs",
	"opening",
]

const VALID_DIRECTIONS: PackedStringArray = ["ltr", "rtl"]
const VALID_PLURAL_FORMS: PackedStringArray = ["zero", "one", "two", "few", "many", "other"]

## Universal Latin-1 Supplement accented map verified 100% present across all 18 bundled SIL OFL fonts.
const PSEUDO_MAP: Dictionary = {
	"a": "å", "b": "ß", "c": "ç", "d": "ð", "e": "ë", "i": "î",
	"n": "ñ", "o": "ö", "p": "þ", "u": "û", "x": "×", "y": "ÿ",
	"A": "Å", "C": "Ç", "D": "Ð", "E": "Ë", "I": "Î", "N": "Ñ",
	"O": "Ö", "P": "Þ", "U": "Û", "X": "×", "Y": "Ý",
}

const BBCODE_TAGS: PackedStringArray = [
	"b", "i", "u", "s", "code", "center", "left", "right", "fill", "indent",
	"url", "img", "font", "font_size", "color", "bgcolor", "fgcolor",
	"outline_size", "outline_color", "table", "cell", "ul", "ol", "hint",
]

var default_locale: String = DEFAULT_LOCALE
var l10n_dir_override: String = ""

# Strictly instance-scoped tables and per-slot state (ZERO static mutable vars)
var _tables: Dictionary = {}             # locale: String -> {meta, strings, sorted_keys, path}
var _slot_locales: Dictionary = {}       # slot_id: int -> locale: String
var _missing_keys: Dictionary = {}       # key: String -> hit_count: int
var _slot_missing_keys: Dictionary = {}  # slot_id: int -> Dictionary(key -> hit_count)
var _fallback_hits: Array[Dictionary] = []
var _placeholder_warnings: Array[Dictionary] = []


func _init(auto_load_en: bool = true, p_l10n_dir_override: String = "") -> void:
	l10n_dir_override = p_l10n_dir_override.strip_edges()
	if auto_load_en:
		load_locale(DEFAULT_LOCALE)


# ==============================================================================
# Locale Resolution & DataRoot Loading
# ==============================================================================

func resolve_l10n_dir() -> String:
	if l10n_dir_override != "":
		return l10n_dir_override.simplify_path()
	return DataRoot.path(L10N_SUBDIR)


func locale_file_path(locale: String) -> String:
	var norm := normalize_locale(locale)
	if norm == "":
		return ""
	return resolve_l10n_dir().path_join("%s%s%s" % [FILE_PREFIX, norm, FILE_SUFFIX])


## Loads `data/l10n/schema.json` via DataRoot (or `l10n_dir_override`).
func load_schema() -> Dictionary:
	if l10n_dir_override == "":
		var loaded: Variant = DataRoot.load_json("%s/schema.json" % L10N_SUBDIR)
		return (loaded as Dictionary) if loaded is Dictionary else {}
	var p := resolve_l10n_dir().path_join("schema.json")
	if not FileAccess.file_exists(p):
		return {}
	var parsed := RngLib.parse_json_safe(FileAccess.get_file_as_string(p))
	return (parsed["value"] as Dictionary) if bool(parsed["ok"]) and parsed["value"] is Dictionary else {}


static func is_valid_locale_id(locale: String) -> bool:
	return normalize_locale(locale) != ""


static func normalize_locale(raw: String) -> String:
	var s := raw.strip_edges().to_lower().replace("-", "_")
	if s.length() < 2 or s.length() > 24:
		return ""
	if s.contains("..") or s.contains("/") or s.contains("\\"):
		return ""
	for i in s.length():
		var c := s.unicode_at(i)
		var is_alpha := c >= 97 and c <= 122
		var is_digit := c >= 48 and c <= 57
		var is_under := c == 95
		if i == 0 and not is_alpha:
			return ""
		if not (is_alpha or is_digit or is_under):
			return ""
	if s.begins_with("_") or s.ends_with("_") or s.contains("__"):
		return ""
	return s


func available_locales() -> PackedStringArray:
	var dir_path := resolve_l10n_dir()
	var found: Array[String] = []
	var d := DirAccess.open(dir_path)
	if d != null:
		for fn: String in d.get_files():
			if fn.begins_with(FILE_PREFIX) and fn.ends_with(FILE_SUFFIX):
				var stem := fn.substr(FILE_PREFIX.length(), fn.length() - FILE_PREFIX.length() - FILE_SUFFIX.length())
				var norm := normalize_locale(stem)
				if norm != "" and not found.has(norm):
					found.append(norm)
	for loc: Variant in _tables.keys():
		var ls := String(loc)
		if not found.has(ls):
			found.append(ls)
	found.sort()
	return PackedStringArray(found)


func has_locale(locale: String) -> bool:
	var norm := normalize_locale(locale)
	return norm != "" and _tables.has(norm)


## Loads `data/l10n/ui_<locale>.json` via DataRoot (or `l10n_dir_override`).
## Never crashes or emits engine stderr on missing, BOM-prefixed, or corrupt files.
func load_locale(locale: String = DEFAULT_LOCALE, force_reload: bool = false) -> Dictionary:
	var norm := normalize_locale(locale)
	if norm == "":
		return {
			"ok": false,
			"locale": "",
			"key_count": 0,
			"path": "",
			"errors": ["invalid locale id '%s'" % locale],
			"warnings": [],
		}
	if _tables.has(norm) and not force_reload:
		var cached: Dictionary = _tables[norm]
		return {
			"ok": true,
			"cached": true,
			"locale": norm,
			"key_count": (cached["strings"] as Dictionary).size(),
			"path": String(cached["path"]),
			"errors": [],
			"warnings": [],
		}

	var path := locale_file_path(norm)
	if not FileAccess.file_exists(path):
		return {
			"ok": false,
			"cached": false,
			"locale": norm,
			"key_count": 0,
			"path": path,
			"errors": ["locale file not found: %s" % path],
			"warnings": [],
		}

	var raw_bytes := FileAccess.get_file_as_bytes(path)
	var errors: Array[String] = []
	var warnings: Array[String] = []
	if raw_bytes.size() >= 3 and raw_bytes[0] == 0xEF and raw_bytes[1] == 0xBB and raw_bytes[2] == 0xBF:
		errors.append("UTF-8 BOM is forbidden in %s" % path)
		return {
			"ok": false,
			"cached": false,
			"locale": norm,
			"key_count": 0,
			"path": path,
			"errors": errors,
			"warnings": warnings,
		}

	var raw_text := raw_bytes.get_string_from_utf8()
	var parsed := RngLib.parse_json_safe(raw_text)
	if not bool(parsed["ok"]):
		errors.append("malformed JSON in %s: %s" % [path, String(parsed["error"])])
		return {
			"ok": false,
			"cached": false,
			"locale": norm,
			"key_count": 0,
			"path": path,
			"errors": errors,
			"warnings": warnings,
		}

	var root_v: Variant = parsed["value"]
	if not (root_v is Dictionary):
		errors.append("root JSON value must be an object in %s" % path)
		return {
			"ok": false,
			"cached": false,
			"locale": norm,
			"key_count": 0,
			"path": path,
			"errors": errors,
			"warnings": warnings,
		}

	var root: Dictionary = root_v
	if String(root.get("format", "")) != TABLE_FORMAT:
		errors.append("expected format '%s', got '%s'" % [TABLE_FORMAT, String(root.get("format", ""))])
	if int(root.get("schema_version", 0)) != SCHEMA_VERSION:
		errors.append("expected schema_version %d, got %s" % [SCHEMA_VERSION, str(root.get("schema_version", 0))])
	if normalize_locale(String(root.get("locale", ""))) != norm:
		errors.append("declared locale '%s' does not match '%s'" % [String(root.get("locale", "")), norm])
	if not VALID_DIRECTIONS.has(String(root.get("direction", ""))):
		errors.append("invalid direction '%s'" % String(root.get("direction", "")))
	if not (root.get("strings") is Dictionary):
		errors.append("missing or non-object 'strings' map")

	if not errors.is_empty():
		return {
			"ok": false,
			"cached": false,
			"locale": norm,
			"key_count": 0,
			"path": path,
			"errors": errors,
			"warnings": warnings,
		}

	var strings_map: Dictionary = (root["strings"] as Dictionary).duplicate(true)
	var sorted_keys := _sorted_dict_keys(strings_map)
	var meta := {
		"format": String(root["format"]),
		"schema_version": int(root["schema_version"]),
		"locale": norm,
		"display_name": String(root.get("display_name", norm)),
		"direction": String(root["direction"]),
		"plural_forms": root.get("plural_forms", ["one", "other"]),
	}
	_tables[norm] = {
		"meta": meta,
		"strings": strings_map,
		"sorted_keys": sorted_keys,
		"path": path,
	}
	return {
		"ok": true,
		"cached": false,
		"locale": norm,
		"key_count": sorted_keys.size(),
		"path": path,
		"errors": [],
		"warnings": warnings,
	}


## Registers an in-memory string table for a locale (useful for partial-locale fallback tests or mods).
func register_memory_locale(locale: String, strings: Dictionary, meta_overrides: Dictionary = {}) -> Dictionary:
	var norm := normalize_locale(locale)
	if norm == "":
		return {"ok": false, "error": "invalid locale id '%s'" % locale}
	var strings_copy: Dictionary = strings.duplicate(true)
	var sorted_keys := _sorted_dict_keys(strings_copy)
	var meta := {
		"format": TABLE_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"locale": norm,
		"display_name": String(meta_overrides.get("display_name", norm)),
		"direction": String(meta_overrides.get("direction", "ltr")),
		"plural_forms": meta_overrides.get("plural_forms", ["one", "other"]),
	}
	_tables[norm] = {
		"meta": meta,
		"strings": strings_copy,
		"sorted_keys": sorted_keys,
		"path": "<memory:%s>" % norm,
	}
	return {"ok": true, "locale": norm, "key_count": sorted_keys.size(), "error": ""}


func get_locale_meta(locale: String = DEFAULT_LOCALE) -> Dictionary:
	var norm := normalize_locale(locale)
	if norm == "" or not _tables.has(norm):
		return {}
	return (_tables[norm]["meta"] as Dictionary).duplicate(true)


func key_count(locale: String = DEFAULT_LOCALE) -> int:
	var norm := normalize_locale(locale)
	if norm == "":
		return 0
	if not _tables.has(norm):
		load_locale(norm)
	if not _tables.has(norm):
		return 0
	return (_tables[norm]["sorted_keys"] as PackedStringArray).size()


func all_keys(locale: String = DEFAULT_LOCALE) -> PackedStringArray:
	var norm := normalize_locale(locale)
	if norm == "":
		return PackedStringArray()
	if not _tables.has(norm):
		load_locale(norm)
	if not _tables.has(norm):
		return PackedStringArray()
	return (_tables[norm]["sorted_keys"] as PackedStringArray).duplicate()


func has_key(key: String, locale: String = "") -> bool:
	var target := _resolve_target_locale(locale)
	if not _tables.has(target):
		load_locale(target)
	if _tables.has(target) and (_tables[target]["strings"] as Dictionary).has(key):
		return true
	return false


func is_plural_key(key: String, locale: String = DEFAULT_LOCALE) -> bool:
	var target := _resolve_target_locale(locale)
	if not _tables.has(target):
		load_locale(target)
	if _tables.has(target):
		var tbl: Dictionary = _tables[target]["strings"]
		if tbl.has(key):
			return tbl[key] is Dictionary
	return false


func keys_with_prefix(prefix: String, locale: String = DEFAULT_LOCALE) -> PackedStringArray:
	var out: Array[String] = []
	for k: String in all_keys(locale):
		if k.begins_with(prefix):
			out.append(k)
	return PackedStringArray(out)


func get_group_counts(locale: String = DEFAULT_LOCALE) -> Dictionary:
	var counts: Dictionary = {}
	for g: String in REQUIRED_GROUPS:
		counts[g] = 0
	for k: String in all_keys(locale):
		var dot := k.find(".")
		var grp := k.substr(0, dot) if dot > 0 else k
		counts[grp] = int(counts.get(grp, 0)) + 1
	return counts


# ==============================================================================
# Core Translation & ICU-Style Plural API
# ==============================================================================

## Resolves `key` for `locale` (defaulting to `default_locale`), substituting `{named}` placeholders.
## Automatically falls back to `en` when missing in a secondary locale (recording diagnostics without crashing).
## Returns safe `[MISSING:<key>]` marker if unknown across all fallback layers.
func tr_key(key: String, params: Dictionary = {}, locale: String = "") -> String:
	return _tr_key_internal(key, params, locale, -1)


## Resolves ICU-style plural rules (`zero` / `one` / `other`) for `key_base` and `count`.
## Supports both plural Dictionary entries and `.zero`/`.one`/`.other` sibling keys.
## Never mutates caller's `params` dictionary.
func tr_plural(key_base: String, count: int, params: Dictionary = {}, locale: String = "") -> String:
	return _tr_plural_internal(key_base, count, params, locale, -1)


func _tr_key_internal(key: String, params: Dictionary, locale: String, slot_id: int) -> String:
	var target := _resolve_target_locale(locale)
	var lookup := _lookup_entry_with_fallback(key, target, slot_id)
	if not bool(lookup["found"]):
		_record_missing_key(key, slot_id)
		return "[MISSING:%s]" % key

	var val: Variant = lookup["value"]
	var used_locale := String(lookup["resolved_locale"])
	if val is Dictionary:
		var count_val := int(params.get("count", 2))
		return _render_plural_dict(key, val as Dictionary, count_val, params, used_locale, slot_id)

	var tmpl := String(val)
	return _format_with_diagnostics(key, tmpl, params, used_locale, slot_id)


func _tr_plural_internal(key_base: String, count: int, params: Dictionary, locale: String, slot_id: int) -> String:
	var target := _resolve_target_locale(locale)
	var merged := params.duplicate()
	if not merged.has("count"):
		merged["count"] = count

	var lookup := _lookup_entry_with_fallback(key_base, target, slot_id)
	if bool(lookup["found"]):
		var val: Variant = lookup["value"]
		var used_locale := String(lookup["resolved_locale"])
		if val is Dictionary:
			return _render_plural_dict(key_base, val as Dictionary, count, merged, used_locale, slot_id)
		return _format_with_diagnostics(key_base, String(val), merged, used_locale, slot_id)

	# Fallback support for suffixed sibling keys (`key_base.zero`, `key_base.one`, `key_base.other`)
	var suffixed_forms: Array[String] = []
	if count == 0:
		suffixed_forms.append("zero")
	if absi(count) == 1:
		suffixed_forms.append("one")
	suffixed_forms.append("other")
	for form_name: String in suffixed_forms:
		var sub_key := "%s.%s" % [key_base, form_name]
		var sub_lookup := _lookup_entry_with_fallback(sub_key, target, slot_id)
		if bool(sub_lookup["found"]) and sub_lookup["value"] is String:
			return _format_with_diagnostics(sub_key, String(sub_lookup["value"]), merged, String(sub_lookup["resolved_locale"]), slot_id)

	_record_missing_key(key_base, slot_id)
	return "[MISSING:%s]" % key_base


func _render_plural_dict(
	key: String,
	forms: Dictionary,
	count: int,
	params: Dictionary,
	used_locale: String,
	slot_id: int
) -> String:
	var merged := params.duplicate()
	if not merged.has("count"):
		merged["count"] = count
	var form_name := select_plural_form(count, used_locale, forms)
	var tmpl := ""
	if forms.has(form_name) and forms[form_name] is String:
		tmpl = String(forms[form_name])
	elif forms.has("other") and forms["other"] is String:
		tmpl = String(forms["other"])
	elif forms.has("one") and forms["one"] is String:
		tmpl = String(forms["one"])
	else:
		_record_missing_key(key, slot_id)
		return "[MISSING:%s]" % key
	return _format_with_diagnostics(key, tmpl, merged, used_locale, slot_id)


static func select_plural_form(count: int, _locale: String = DEFAULT_LOCALE, available_forms: Dictionary = {}) -> String:
	if count == 0 and available_forms.has("zero"):
		return "zero"
	if absi(count) == 1 and (available_forms.is_empty() or available_forms.has("one")):
		return "one"
	return "other"


func _resolve_target_locale(locale: String) -> String:
	if locale == "":
		return default_locale
	var norm := normalize_locale(locale)
	return norm if norm != "" else default_locale


func _lookup_entry_with_fallback(key: String, target_locale: String, slot_id: int) -> Dictionary:
	var chain := _build_fallback_chain(target_locale)
	for loc: String in chain:
		if not _tables.has(loc):
			load_locale(loc)
		if _tables.has(loc):
			var tbl: Dictionary = _tables[loc]["strings"]
			if tbl.has(key):
				if loc != target_locale:
					_record_fallback_hit(target_locale, loc, key, slot_id)
				return {
					"found": true,
					"value": tbl[key],
					"resolved_locale": loc,
					"fell_back": loc != target_locale,
				}
	return {"found": false, "value": null, "resolved_locale": "", "fell_back": false}


func _build_fallback_chain(target_locale: String) -> PackedStringArray:
	var out: Array[String] = []
	var norm := normalize_locale(target_locale)
	if norm == "":
		norm = DEFAULT_LOCALE
	out.append(norm)
	var under := norm.find("_")
	if under > 0:
		var base_lang := norm.substr(0, under)
		if base_lang != "" and not out.has(base_lang):
			out.append(base_lang)
	if not out.has(DEFAULT_LOCALE):
		out.append(DEFAULT_LOCALE)
	return PackedStringArray(out)


# ==============================================================================
# Per-Player `PlayerSlots` 2P Co-op Locale Isolation
# ==============================================================================

static func is_valid_slot(slot_id: int) -> bool:
	return slot_id >= 0 and slot_id <= MAX_SLOT


## Assigns an independent UI locale to a player slot (Slot 0 = Player 1, Slot 1 = Player 2, ...).
## Mutates ONLY `slot_id` — zero cross-slot bleed!
func set_slot_locale(slot_id: int, locale: String) -> Dictionary:
	if not is_valid_slot(slot_id):
		return {"ok": false, "slot_id": slot_id, "locale": "", "error": "invalid slot_id %d" % slot_id}
	var norm := normalize_locale(locale)
	if norm == "":
		return {"ok": false, "slot_id": slot_id, "locale": "", "error": "invalid locale '%s'" % locale}
	if not _tables.has(norm):
		load_locale(norm)
	_slot_locales[slot_id] = norm
	return {
		"ok": true,
		"slot_id": slot_id,
		"locale": norm,
		"loaded": _tables.has(norm),
		"fallback_to_en": not _tables.has(norm) and norm != DEFAULT_LOCALE,
		"error": "",
	}


func get_slot_locale(slot_id: int) -> String:
	if not is_valid_slot(slot_id):
		return default_locale
	if _slot_locales.has(slot_id):
		return String(_slot_locales[slot_id])
	return default_locale


func clear_slot_locale(slot_id: int) -> void:
	_slot_locales.erase(slot_id)
	_slot_missing_keys.erase(slot_id)


func tr_slot(slot_id: int, key: String, params: Dictionary = {}) -> String:
	var loc := get_slot_locale(slot_id)
	return _tr_key_internal(key, params, loc, slot_id)


func tr_slot_plural(slot_id: int, key_base: String, count: int, params: Dictionary = {}) -> String:
	var loc := get_slot_locale(slot_id)
	return _tr_plural_internal(key_base, count, params, loc, slot_id)


## Synchronises slot locale registrations with active `PlayerSlots` rows without overwriting
## already configured per-slot locales.
func sync_with_player_slots(player_slots: PlayerSlotsT) -> PackedInt32Array:
	var active_ids: Array[int] = []
	if player_slots == null:
		return PackedInt32Array()
	for row_v: Variant in player_slots.players():
		if row_v is Dictionary:
			var sid := int((row_v as Dictionary).get("slot", -1))
			if is_valid_slot(sid):
				active_ids.append(sid)
				if not _slot_locales.has(sid):
					_slot_locales[sid] = default_locale
	active_ids.sort()
	return PackedInt32Array(active_ids)


# ==============================================================================
# Single-Pass `{placeholder}` Inspection & Formatting
# ==============================================================================

static func inspect_placeholders(text: String) -> Dictionary:
	var placeholders: Array[String] = []
	var errors: Array[String] = []
	var n := text.length()
	var i := 0
	while i < n:
		var ch := text.substr(i, 1)
		if ch == "{":
			if i + 1 < n and text.substr(i + 1, 1) == "{":
				i += 2
				continue
			var j := i + 1
			var close_idx := -1
			var nested := false
			while j < n:
				var c2 := text.substr(j, 1)
				if c2 == "}":
					close_idx = j
					break
				if c2 == "{":
					nested = true
					break
				j += 1
			if nested:
				errors.append("nested or unclosed '{' at index %d" % i)
				i = j
				continue
			if close_idx < 0:
				errors.append("unclosed '{' at index %d" % i)
				break
			var token := text.substr(i + 1, close_idx - i - 1)
			if token == "":
				errors.append("empty placeholder '{}' at index %d" % i)
			elif not _is_valid_placeholder_ident(token):
				errors.append("invalid placeholder '{%s}' at index %d" % [token, i])
			elif not placeholders.has(token):
				placeholders.append(token)
			i = close_idx + 1
		elif ch == "}":
			if i + 1 < n and text.substr(i + 1, 1) == "}":
				i += 2
				continue
			errors.append("unmatched '}' at index %d" % i)
			i += 1
		else:
			i += 1
	placeholders.sort()
	return {
		"ok": errors.is_empty(),
		"placeholders": PackedStringArray(placeholders),
		"errors": errors,
	}


static func format_template(template: String, params: Dictionary = {}) -> String:
	return String(format_template_checked(template, params)["text"])


static func format_template_checked(template: String, params: Dictionary = {}) -> Dictionary:
	var parts := PackedStringArray()
	var used: Dictionary = {}
	var missing: Array[String] = []
	var n := template.length()
	var i := 0
	var lit_start := 0

	while i < n:
		var ch := template.substr(i, 1)
		if ch == "{":
			if i + 1 < n and template.substr(i + 1, 1) == "{":
				if i > lit_start:
					parts.append(template.substr(lit_start, i - lit_start))
				parts.append("{")
				i += 2
				lit_start = i
				continue
			var close_idx := _find_placeholder_close(template, i)
			if close_idx > i + 1:
				var token := template.substr(i + 1, close_idx - i - 1)
				if _is_valid_placeholder_ident(token):
					if i > lit_start:
						parts.append(template.substr(lit_start, i - lit_start))
					used[token] = true
					if params.has(token) and params[token] != null:
						parts.append(str(params[token]))
					else:
						parts.append("{%s}" % token)
						if not missing.has(token):
							missing.append(token)
					i = close_idx + 1
					lit_start = i
					continue
			i += 1
		elif ch == "}":
			if i + 1 < n and template.substr(i + 1, 1) == "}":
				if i > lit_start:
					parts.append(template.substr(lit_start, i - lit_start))
				parts.append("}")
				i += 2
				lit_start = i
				continue
			i += 1
		else:
			i += 1

	if lit_start < n:
		parts.append(template.substr(lit_start, n - lit_start))

	var extra: Array[String] = []
	for k: String in _sorted_dict_keys(params):
		if not used.has(k):
			extra.append(k)

	return {
		"ok": missing.is_empty(),
		"text": "".join(parts),
		"missing": PackedStringArray(missing),
		"extra": PackedStringArray(extra),
	}


# ==============================================================================
# Deterministic Pseudo-Locale Generator (+35% Expansion, Preserves `{placeholders}`)
# ==============================================================================

## Deterministic accented +35% length expansion wrapped in `[!! ... !!]` brackets.
## Preserves `{placeholders}`, `{{`/`}}` escapes, and known BBCode tags verbatim.
## Uses exclusively universal Latin-1 Supplement accented glyphs verified in all 18 bundled OFL fonts.
static func generate_pseudo_string(src: String) -> String:
	if src == "":
		return ""
	var out := PackedStringArray()
	var vis := 0
	var i := 0
	var n := src.length()

	while i < n:
		var ch := src.substr(i, 1)
		if (ch == "{" or ch == "}") and i + 1 < n and src.substr(i + 1, 1) == ch:
			out.append(src.substr(i, 2))
			i += 2
			continue
		if ch == "{":
			var close_idx := _find_placeholder_close(src, i)
			if close_idx > i + 1:
				var token := src.substr(i + 1, close_idx - i - 1)
				if _is_valid_placeholder_ident(token):
					out.append(src.substr(i, close_idx - i + 1))
					i = close_idx + 1
					continue
		if ch == "[":
			var bb_end := _find_bbcode_tag_end(src, i)
			if bb_end > i:
				out.append(src.substr(i, bb_end - i + 1))
				i = bb_end + 1
				continue
		if PSEUDO_MAP.has(ch):
			out.append(String(PSEUDO_MAP[ch]))
		else:
			out.append(ch)
		vis += 1
		i += 1

	var basis := maxi(maxi(vis, n), 4)
	var pad_tildes := maxi(2, int(ceil(float(basis) * 0.35)))
	var chunks := PackedStringArray()
	var rem := pad_tildes
	while rem > 0:
		var take := mini(4, rem)
		chunks.append("~".repeat(take))
		rem -= take
	var pad := " ".join(chunks)
	return "[!!%s %s!!]" % ["".join(out), pad]


# ==============================================================================
# Locale Parity & Placeholder Auditor
# ==============================================================================

## Audits key parity, plural-form parity, empty entries, placeholder syntax, and `{placeholder}`
## set equality between `base_locale` (typically `"en"`) and `target_locale` (e.g. `"pseudo"`).
func audit_locale_parity(base_locale: String = DEFAULT_LOCALE, target_locale: String = PSEUDO_LOCALE) -> Dictionary:
	var base_norm := normalize_locale(base_locale)
	var target_norm := normalize_locale(target_locale)
	var errors: Array[String] = []
	var missing_keys: Array[String] = []
	var extra_keys: Array[String] = []
	var type_mismatches: Array[String] = []
	var plural_form_mismatches: Array[String] = []
	var placeholder_mismatches: Array[Dictionary] = []
	var empty_values: Array[String] = []
	var syntax_errors: Array[String] = []

	if base_norm == "" or target_norm == "":
		errors.append("invalid base ('%s') or target ('%s') locale" % [base_locale, target_locale])
		return _build_parity_report(
			base_norm, target_norm, 0, 0, missing_keys, extra_keys, type_mismatches,
			plural_form_mismatches, placeholder_mismatches, empty_values, syntax_errors,
			errors, {"checked_strings": 0, "min_ratio": 0.0, "max_ratio": 0.0, "avg_ratio": 0.0, "all_ge_135": false}
		)

	if not _tables.has(base_norm):
		var lr_b := load_locale(base_norm)
		if not bool(lr_b["ok"]):
			errors.append("failed to load base locale '%s': %s" % [base_norm, str(lr_b["errors"])])
	if not _tables.has(target_norm):
		var lr_t := load_locale(target_norm)
		if not bool(lr_t["ok"]):
			errors.append("failed to load target locale '%s': %s" % [target_norm, str(lr_t["errors"])])

	if not errors.is_empty():
		return _build_parity_report(
			base_norm, target_norm, 0, 0, missing_keys, extra_keys, type_mismatches,
			plural_form_mismatches, placeholder_mismatches, empty_values, syntax_errors,
			errors, {"checked_strings": 0, "min_ratio": 0.0, "max_ratio": 0.0, "avg_ratio": 0.0, "all_ge_135": false}
		)

	var base_map: Dictionary = _tables[base_norm]["strings"]
	var target_map: Dictionary = _tables[target_norm]["strings"]
	var base_keys: PackedStringArray = _tables[base_norm]["sorted_keys"]
	var target_keys: PackedStringArray = _tables[target_norm]["sorted_keys"]

	for bk: String in base_keys:
		if not target_map.has(bk):
			missing_keys.append(bk)
	for tk: String in target_keys:
		if not base_map.has(tk):
			extra_keys.append(tk)

	var checked_strings := 0
	var ratio_sum := 0.0
	var min_ratio := 999999.0
	var max_ratio := 0.0
	var all_ge_135 := true

	for k: String in base_keys:
		if not target_map.has(k):
			continue
		var bv: Variant = base_map[k]
		var tv: Variant = target_map[k]
		if (bv is Dictionary) != (tv is Dictionary):
			type_mismatches.append(k)
			continue
		if bv is String:
			var bs := String(bv)
			var ts := String(tv)
			var exp_r := _audit_string_pair(k, bs, ts, empty_values, syntax_errors, placeholder_mismatches)
			checked_strings += 1
			ratio_sum += exp_r
			min_ratio = minf(min_ratio, exp_r)
			max_ratio = maxf(max_ratio, exp_r)
			if exp_r < 1.35:
				all_ge_135 = false
		elif bv is Dictionary:
			var bd: Dictionary = bv
			var td: Dictionary = tv
			var b_forms := _sorted_dict_keys(bd)
			var t_forms := _sorted_dict_keys(td)
			for bf: String in b_forms:
				if not td.has(bf):
					plural_form_mismatches.append("%s.%s (missing in %s)" % [k, bf, target_norm])
			for tf: String in t_forms:
				if not bd.has(tf):
					plural_form_mismatches.append("%s.%s (extra in %s)" % [k, tf, target_norm])
			for bf: String in b_forms:
				if not td.has(bf):
					continue
				if not (bd[bf] is String) or not (td[bf] is String):
					type_mismatches.append("%s.%s" % [k, bf])
					continue
				var exp_r := _audit_string_pair("%s.%s" % [k, bf], String(bd[bf]), String(td[bf]), empty_values, syntax_errors, placeholder_mismatches)
				checked_strings += 1
				ratio_sum += exp_r
				min_ratio = minf(min_ratio, exp_r)
				max_ratio = maxf(max_ratio, exp_r)
				if exp_r < 1.35:
					all_ge_135 = false
		else:
			type_mismatches.append(k)

	var exp_stats := {
		"checked_strings": checked_strings,
		"min_ratio": min_ratio if checked_strings > 0 else 0.0,
		"max_ratio": max_ratio,
		"avg_ratio": (ratio_sum / float(checked_strings)) if checked_strings > 0 else 0.0,
		"all_ge_135": all_ge_135 and checked_strings > 0,
	}
	return _build_parity_report(
		base_norm, target_norm, base_keys.size(), target_keys.size(),
		missing_keys, extra_keys, type_mismatches, plural_form_mismatches,
		placeholder_mismatches, empty_values, syntax_errors, errors, exp_stats
	)


func _audit_string_pair(
	label: String,
	base_str: String,
	target_str: String,
	empty_values: Array[String],
	syntax_errors: Array[String],
	placeholder_mismatches: Array[Dictionary]
) -> float:
	if base_str.strip_edges() == "":
		empty_values.append("base:%s" % label)
	if target_str.strip_edges() == "":
		empty_values.append("target:%s" % label)
	var b_insp := inspect_placeholders(base_str)
	var t_insp := inspect_placeholders(target_str)
	for e1: String in (b_insp["errors"] as Array):
		syntax_errors.append("base:%s: %s" % [label, e1])
	for e2: String in (t_insp["errors"] as Array):
		syntax_errors.append("target:%s: %s" % [label, e2])
	var b_ph: PackedStringArray = b_insp["placeholders"]
	var t_ph: PackedStringArray = t_insp["placeholders"]
	if b_ph != t_ph:
		placeholder_mismatches.append({
			"key": label,
			"base_placeholders": Array(b_ph),
			"target_placeholders": Array(t_ph),
		})
	var denom := float(maxi(1, base_str.length()))
	return float(target_str.length()) / denom


func _build_parity_report(
	base_norm: String,
	target_norm: String,
	base_count: int,
	target_count: int,
	missing_keys: Array[String],
	extra_keys: Array[String],
	type_mismatches: Array[String],
	plural_form_mismatches: Array[String],
	placeholder_mismatches: Array[Dictionary],
	empty_values: Array[String],
	syntax_errors: Array[String],
	errors: Array[String],
	expansion_stats: Dictionary
) -> Dictionary:
	var ok := (
		errors.is_empty()
		and missing_keys.is_empty()
		and extra_keys.is_empty()
		and type_mismatches.is_empty()
		and plural_form_mismatches.is_empty()
		and placeholder_mismatches.is_empty()
		and empty_values.is_empty()
		and syntax_errors.is_empty()
	)
	var matched := maxi(0, base_count - missing_keys.size())
	var parity_pct := (100.0 * float(matched) / float(base_count)) if base_count > 0 else 0.0
	return {
		"ok": ok,
		"base_locale": base_norm,
		"target_locale": target_norm,
		"base_key_count": base_count,
		"target_key_count": target_count,
		"missing_keys": missing_keys,
		"extra_keys": extra_keys,
		"type_mismatches": type_mismatches,
		"plural_form_mismatches": plural_form_mismatches,
		"placeholder_mismatches": placeholder_mismatches,
		"empty_values": empty_values,
		"syntax_errors": syntax_errors,
		"errors": errors,
		"parity_pct": parity_pct,
		"expansion_stats": expansion_stats,
	}


# ==============================================================================
# Diagnostics & Lossless State Export / Import
# ==============================================================================

func get_missing_keys(slot_id: int = -1) -> PackedStringArray:
	if slot_id >= 0:
		if not _slot_missing_keys.has(slot_id):
			return PackedStringArray()
		return _sorted_dict_keys(_slot_missing_keys[slot_id] as Dictionary)
	return _sorted_dict_keys(_missing_keys)


func get_fallback_hits() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for hit: Dictionary in _fallback_hits:
		out.append(hit.duplicate(true))
	return out


func get_placeholder_warnings() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for w: Dictionary in _placeholder_warnings:
		out.append(w.duplicate(true))
	return out


func clear_diagnostics() -> void:
	_missing_keys.clear()
	_slot_missing_keys.clear()
	_fallback_hits.clear()
	_placeholder_warnings.clear()


## Lossless deterministic state dictionary export (NEVER uses var_to_bytes/store_var).
func export_state_dict() -> Dictionary:
	var slots_out: Dictionary = {}
	var slot_ids: Array[int] = []
	for sid_v: Variant in _slot_locales.keys():
		slot_ids.append(int(sid_v))
	slot_ids.sort()
	for sid: int in slot_ids:
		slots_out[str(sid)] = String(_slot_locales[sid])

	var missing_out: Dictionary = {}
	for mk: String in _sorted_dict_keys(_missing_keys):
		missing_out[mk] = int(_missing_keys[mk])

	var slot_missing_out: Dictionary = {}
	var sm_ids: Array[int] = []
	for sid_v2: Variant in _slot_missing_keys.keys():
		sm_ids.append(int(sid_v2))
	sm_ids.sort()
	for sid2: int in sm_ids:
		var inner_src: Dictionary = _slot_missing_keys[sid2]
		var inner_out: Dictionary = {}
		for ik: String in _sorted_dict_keys(inner_src):
			inner_out[ik] = int(inner_src[ik])
		slot_missing_out[str(sid2)] = inner_out

	var loaded_locs: Array[String] = []
	for loc: String in _sorted_dict_keys(_tables):
		loaded_locs.append(loc)

	var fb_out: Array[Dictionary] = []
	for h: Dictionary in _fallback_hits:
		fb_out.append({
			"fallback_locale": String(h.get("fallback_locale", "")),
			"key": String(h.get("key", "")),
			"locale": String(h.get("locale", "")),
			"slot_id": int(h.get("slot_id", -1)),
		})

	var payload := {
		"schema_format": STATE_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"default_locale": default_locale,
		"slot_locales": slots_out,
		"loaded_locales": loaded_locs,
		"missing_keys": missing_out,
		"slot_missing_keys": slot_missing_out,
		"fallback_hits": fb_out,
	}
	payload["state_digest"] = RngLib.hash_variant(payload)
	return payload


## Restores per-slot locales and diagnostics losslessly from `export_state_dict()`.
func import_state_dict(state: Variant) -> Dictionary:
	if not (state is Dictionary):
		return {"ok": false, "error": "state must be a Dictionary"}
	var d: Dictionary = state
	if String(d.get("schema_format", "")) != STATE_FORMAT:
		return {"ok": false, "error": "unexpected schema_format '%s'" % String(d.get("schema_format", ""))}
	if int(d.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "unexpected schema_version %s" % str(d.get("schema_version", 0))}

	var def_loc := normalize_locale(String(d.get("default_locale", DEFAULT_LOCALE)))
	default_locale = def_loc if def_loc != "" else DEFAULT_LOCALE
	if not _tables.has(default_locale):
		load_locale(default_locale)

	_slot_locales.clear()
	var sl_v: Variant = d.get("slot_locales", {})
	if sl_v is Dictionary:
		for k_v: Variant in (sl_v as Dictionary).keys():
			var sid := int(String(k_v))
			var loc := normalize_locale(String((sl_v as Dictionary)[k_v]))
			if is_valid_slot(sid) and loc != "":
				_slot_locales[sid] = loc
				if not _tables.has(loc):
					load_locale(loc)

	_missing_keys.clear()
	var mk_v: Variant = d.get("missing_keys", {})
	if mk_v is Dictionary:
		for k_v2: Variant in (mk_v as Dictionary).keys():
			_missing_keys[String(k_v2)] = int((mk_v as Dictionary)[k_v2])

	_slot_missing_keys.clear()
	var smk_v: Variant = d.get("slot_missing_keys", {})
	if smk_v is Dictionary:
		for s_v: Variant in (smk_v as Dictionary).keys():
			var sid2 := int(String(s_v))
			var inner_v: Variant = (smk_v as Dictionary)[s_v]
			if is_valid_slot(sid2) and inner_v is Dictionary:
				var restored_inner: Dictionary = {}
				for ik_v: Variant in (inner_v as Dictionary).keys():
					restored_inner[String(ik_v)] = int((inner_v as Dictionary)[ik_v])
				_slot_missing_keys[sid2] = restored_inner

	_fallback_hits.clear()
	var fb_v: Variant = d.get("fallback_hits", [])
	if fb_v is Array:
		for item: Variant in (fb_v as Array):
			if item is Dictionary and _fallback_hits.size() < MAX_DIAGNOSTICS:
				var hd: Dictionary = item
				_fallback_hits.append({
					"locale": String(hd.get("locale", "")),
					"fallback_locale": String(hd.get("fallback_locale", "")),
					"key": String(hd.get("key", "")),
					"slot_id": int(hd.get("slot_id", -1)),
				})

	return {"ok": true, "error": "", "state_digest": compute_state_digest()}


func compute_state_digest() -> String:
	return String(export_state_dict().get("state_digest", ""))


# ==============================================================================
# Internal Helpers
# ==============================================================================

func _format_with_diagnostics(
	key: String,
	template: String,
	params: Dictionary,
	used_locale: String,
	slot_id: int
) -> String:
	var res := format_template_checked(template, params)
	if not bool(res["ok"]) and _placeholder_warnings.size() < MAX_DIAGNOSTICS:
		_placeholder_warnings.append({
			"key": key,
			"locale": used_locale,
			"slot_id": slot_id,
			"missing": Array(res["missing"] as PackedStringArray),
		})
	# An action marker ("[@interact]") reads as the slot's present key or pad button (InputPrompt).
	return InputPrompt.fill(String(res["text"]), maxi(slot_id, 0))


func _record_missing_key(key: String, slot_id: int) -> void:
	_missing_keys[key] = int(_missing_keys.get(key, 0)) + 1
	if is_valid_slot(slot_id):
		if not _slot_missing_keys.has(slot_id):
			_slot_missing_keys[slot_id] = {}
		var sm: Dictionary = _slot_missing_keys[slot_id]
		sm[key] = int(sm.get(key, 0)) + 1


func _record_fallback_hit(requested_locale: String, fallback_locale: String, key: String, slot_id: int) -> void:
	if _fallback_hits.size() >= MAX_DIAGNOSTICS:
		return
	_fallback_hits.append({
		"locale": requested_locale,
		"fallback_locale": fallback_locale,
		"key": key,
		"slot_id": slot_id,
	})


static func _sorted_dict_keys(d: Dictionary) -> PackedStringArray:
	var arr: Array[String] = []
	for k: Variant in d.keys():
		arr.append(String(k))
	arr.sort()
	return PackedStringArray(arr)


static func _find_placeholder_close(text: String, open_idx: int) -> int:
	var j := open_idx + 1
	var n := text.length()
	while j < n:
		var ch := text.substr(j, 1)
		if ch == "}":
			return j
		if ch == "{":
			return -1
		j += 1
	return -1


static func _is_valid_placeholder_ident(token: String) -> bool:
	if token == "":
		return false
	for i in token.length():
		var c := token.unicode_at(i)
		var is_alpha := (c >= 65 and c <= 90) or (c >= 97 and c <= 122)
		var is_digit := c >= 48 and c <= 57
		var is_under := c == 95
		if i == 0:
			if not (is_alpha or is_under):
				return false
		else:
			if not (is_alpha or is_digit or is_under):
				return false
	return true


static func _find_bbcode_tag_end(text: String, open_idx: int) -> int:
	var close_idx := text.find("]", open_idx + 1)
	if close_idx <= open_idx + 1:
		return -1
	var inner := text.substr(open_idx + 1, close_idx - open_idx - 1).strip_edges()
	if inner.begins_with("/"):
		inner = inner.substr(1)
	var eq := inner.find("=")
	var tag := (inner.substr(0, eq) if eq >= 0 else inner).strip_edges().to_lower()
	# An action marker ("[@interact]", InputPrompt) stays whole like a tag: it becomes a key when drawn.
	return close_idx if BBCODE_TAGS.has(tag) or (tag.begins_with("@") and tag.length() > 1) else -1
