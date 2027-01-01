class_name UiStrings
extends RefCounted
## Zero-singleton, locale-aware UI string table resolver & M14 localisation scaffold (G-35).
##
## Owner decision: "G-35 localisation waits until M14 with table-ready UI strings."
##
## Features:
##   - Pure RefCounted instance (ZERO player singletons, ZERO static mutable state,
##     ZERO raw engine RNG calls, ZERO var_to_bytes/store_var).
##   - Deterministic locale fallback chain:
##       <locale> -> <base_lang> (if regional e.g. fr_ca -> fr) -> "en" ->
##       optional `fallback` default -> `[missing:<key>]` sentinel (dev_mode) or bare `<key>`.
##   - Strict single-pass `{named}` placeholder interpolation (immune to nested value expansion)
##     plus `lint_params()` missing/extra placeholder lint helper and `{{` / `}}` literal brace escapes.
##   - Pluralization via `tr_plural(key, count, params)` supporting `one` / `other` (and optional `zero`).
##   - Deterministic M14 QA pseudo-localization (`pseudo_localize()`) with `[!!...!!]` framing,
##     accented Latin substitution, >=30% expansion padding, and verbatim `{placeholder}` preservation.
##   - Comprehensive `audit_table(locale)` validating UTF-8 BOM absence, JSON schema, raw-JSON
##     duplicate object keys, balanced `{placeholders}`, empty entries, non-en parity, and unused keys.

const RngLib := preload("res://core/rng.gd")

const FORMAT_ID := "realm-ui-strings/1"
const SCHEMA_VERSION := 1
const DEFAULT_LOCALE := "en"
const DEFAULT_BASE_DIR := "res://ui/strings"
const FILE_SUFFIX := "_ui.json"
const MAX_LINT_ISSUES := 256
const MAX_JSON_DEPTH := 64

const VALID_DIRECTIONS: PackedStringArray = ["ltr", "rtl"]
const VALID_PLURAL_FORMS: PackedStringArray = ["zero", "one", "two", "few", "many", "other"]

const REQUIRED_CATEGORIES: PackedStringArray = [
	"menu.",
	"new_game.",
	"save.",
	"pause.",
	"settings.",
	"hud.",
	"calendar.",
	"onboarding.",
	"notice.",
	"screen.journal.",
	"screen.inventory.",
	"screen.map.",
	"screen.market.",
	"screen.crafting.",
	"screen.chronicle.",
	"screen.character.",
	"screen.companions.",
	"screen.council.",
	"screen.crime.",
	"dialogue.",
	"empty.",
	"error.",
]

const PSEUDO_MAP: Dictionary = {
	"a": "å", "b": "ƀ", "c": "ç", "d": "ð", "e": "ë", "f": "ƒ", "g": "ğ",
	"h": "ĥ", "i": "î", "j": "ĵ", "k": "ķ", "l": "ļ", "m": "ṁ", "n": "ñ",
	"o": "ö", "p": "þ", "q": "ɋ", "r": "ŕ", "s": "ş", "t": "ţ", "u": "û",
	"v": "ṽ", "w": "ŵ", "x": "ẋ", "y": "ÿ", "z": "ž",
	"A": "Å", "B": "Ɓ", "C": "Ç", "D": "Ð", "E": "Ë", "F": "Ƒ", "G": "Ğ",
	"H": "Ĥ", "I": "Î", "J": "Ĵ", "K": "Ķ", "L": "Ļ", "M": "Ṁ", "N": "Ñ",
	"O": "Ö", "P": "Þ", "Q": "Ɋ", "R": "Ŕ", "S": "Ş", "T": "Ţ", "U": "Û",
	"V": "Ṽ", "W": "Ŵ", "X": "Ẋ", "Y": "Ÿ", "Z": "Ž",
}

const BBCODE_TAGS: PackedStringArray = [
	"b", "i", "u", "s", "code", "center", "left", "right", "fill", "indent",
	"url", "img", "font", "font_size", "color", "bgcolor", "fgcolor",
	"outline_size", "outline_color", "table", "cell", "ul", "ol", "hint",
]

var active_locale: String = DEFAULT_LOCALE
var requested_locale: String = DEFAULT_LOCALE
var base_dir: String = DEFAULT_BASE_DIR
var dev_mode: bool = true
var pseudo_localize_enabled: bool = false
var _keep_markers := false      # while tr_marked asks

# Priority-ordered locale layers: [{locale, meta, strings, path}]
var _layers: Array[Dictionary] = []
var _active_table: Dictionary = {}
var _en_table: Dictionary = {}
var _merged_keys: PackedStringArray = PackedStringArray()
var _last_load_report: Dictionary = {}

# Per-instance runtime diagnostics (strictly local, zero globals)
var _missing_keys: Dictionary = {}        # key -> true
var _accessed_keys: Dictionary = {}       # key -> true
var _lint_issues: Array[Dictionary] = []


func _init(
	auto_load: bool = true,
	locale: String = DEFAULT_LOCALE,
	p_base_dir: String = DEFAULT_BASE_DIR,
	p_dev_mode: bool = true
) -> void:
	dev_mode = p_dev_mode
	base_dir = p_base_dir
	if auto_load:
		load_locale(locale, p_base_dir)


# ==============================================================================
# Locale Loading & Fallback Chain
# ==============================================================================

## Loads `<locale>` from `<p_base_dir>/<locale>_ui.json` with deterministic fallback:
## `<locale>` -> `<base_lang>` (for regional codes like `fr_ca`) -> `"en"`.
## Never crashes or emits engine stderr on missing or corrupt locale files.
func load_locale(locale: String = DEFAULT_LOCALE, p_base_dir: String = DEFAULT_BASE_DIR) -> Dictionary:
	base_dir = p_base_dir if p_base_dir != "" else DEFAULT_BASE_DIR
	_layers.clear()
	_active_table.clear()
	_en_table.clear()
	_merged_keys = PackedStringArray()

	var errors: Array[String] = []
	var warnings: Array[String] = []

	var norm := normalize_locale(locale)
	if norm == "":
		warnings.append("invalid locale '%s'; falling back to '%s'" % [locale, DEFAULT_LOCALE])
		norm = DEFAULT_LOCALE
	requested_locale = norm

	# Build priority-ordered candidate chain without duplicates
	var candidates: PackedStringArray = PackedStringArray()
	candidates.append(norm)
	var sep_idx := norm.find("_")
	if sep_idx > 0:
		var base_lang := norm.substr(0, sep_idx)
		if base_lang != "" and not candidates.has(base_lang):
			candidates.append(base_lang)
	if not candidates.has(DEFAULT_LOCALE):
		candidates.append(DEFAULT_LOCALE)

	var exact_match := false
	for loc: String in candidates:
		var loaded := _read_locale_file(loc, base_dir)
		if bool(loaded["ok"]):
			var layer := {
				"locale": loc,
				"path": String(loaded["path"]),
				"meta": loaded["meta"],
				"strings": loaded["strings"],
			}
			_layers.append(layer)
			if loc == norm:
				exact_match = true
				_active_table = (loaded["strings"] as Dictionary).duplicate(true)
			if loc == DEFAULT_LOCALE:
				_en_table = (loaded["strings"] as Dictionary).duplicate(true)
		else:
			var msg := "%s: %s" % [loc, String(loaded["error"])]
			if loc == DEFAULT_LOCALE:
				errors.append(msg)
			else:
				warnings.append(msg)

	# Compute deterministic merged key index across all loaded layers
	var key_set: Dictionary = {}
	for layer: Dictionary in _layers:
		var tbl: Dictionary = layer["strings"]
		for k: Variant in tbl.keys():
			key_set[String(k)] = true
	var sorted_keys: Array[String] = []
	for k: Variant in key_set.keys():
		sorted_keys.append(String(k))
	sorted_keys.sort()
	_merged_keys = PackedStringArray(sorted_keys)

	var ok := not _layers.is_empty()
	if ok:
		active_locale = String(_layers[0]["locale"])
		if _active_table.is_empty():
			_active_table = (_layers[0]["strings"] as Dictionary).duplicate(true)
	else:
		active_locale = ""

	var fell_back_to_en := (norm != DEFAULT_LOCALE and active_locale == DEFAULT_LOCALE)
	_last_load_report = {
		"ok": ok,
		"exact_match": exact_match,
		"requested_locale": norm,
		"active_locale": active_locale,
		"base_dir": base_dir,
		"layer_locales": _layer_locale_names(),
		"active_count": _active_table.size(),
		"fallback_count": _en_table.size(),
		"merged_count": _merged_keys.size(),
		"fell_back_to_en": fell_back_to_en,
		"errors": errors,
		"warnings": warnings,
	}
	return _last_load_report.duplicate(true)


func get_last_load_report() -> Dictionary:
	return _last_load_report.duplicate(true)


func get_locale_meta() -> Dictionary:
	if _layers.is_empty():
		return {}
	return (_layers[0]["meta"] as Dictionary).duplicate(true)


func set_dev_mode(enabled: bool) -> void:
	dev_mode = enabled


func set_pseudo_localize(enabled: bool) -> void:
	pseudo_localize_enabled = enabled


func has_key(key: String) -> bool:
	for layer: Dictionary in _layers:
		if (layer["strings"] as Dictionary).has(key):
			return true
	return false


## The plain English of `key`, whatever tongue is set; "" for none, or for one with a count.
func english_of(key: String) -> String:
	return String(_en_table[key]) if _en_table.get(key) is String else ""


func is_plural_key(key: String) -> bool:
	for layer: Dictionary in _layers:
		var tbl: Dictionary = layer["strings"]
		if tbl.has(key):
			return tbl[key] is Dictionary
	return false


func key_count() -> int:
	return _merged_keys.size()


func all_keys() -> PackedStringArray:
	return _merged_keys.duplicate()


func keys_with_prefix(prefix: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for k: String in _merged_keys:
		if k.begins_with(prefix):
			out.append(k)
	return out


func list_available_locales(p_base_dir: String = "") -> PackedStringArray:
	var dir_path := p_base_dir if p_base_dir != "" else base_dir
	var d := DirAccess.open(dir_path)
	if d == null:
		return PackedStringArray()
	var locales: Array[String] = []
	for fn: String in d.get_files():
		if fn.ends_with(FILE_SUFFIX):
			var stem := fn.substr(0, fn.length() - FILE_SUFFIX.length())
			if is_valid_locale_id(stem):
				locales.append(stem)
	locales.sort()
	return PackedStringArray(locales)


# ==============================================================================
# Translation Lookup, Placeholder Interpolation & Pluralization
# ==============================================================================

## Resolves `key` through the locale fallback chain and substitutes `{named}` placeholders.
## Missing keys resolve to `fallback` (if provided), `[missing:<key>]` (in dev_mode), or `key`.
func tr_key(key: String, params: Dictionary = {}, fallback: String = "") -> String:
	var found := _resolve_raw_entry(key)
	if not bool(found["found"]):
		_record_missing(key)
		return _resolve_missing_output(key, params, fallback)

	_accessed_keys[key] = true
	var val: Variant = found["value"]
	if val is Dictionary:
		var count_val := int(params.get("count", 2))
		return tr_plural(key, count_val, params, fallback)

	var template := String(val)
	return _render_resolved_template(key, template, params)


## `tr_key`, with action markers ("[@interact]") left as they are: for a line that is kept and drawn later (a prompt, a
## toast, a page of the codex), whose drawer names the key or pad button of that moment.
func tr_marked(key: String, params: Dictionary = {}) -> String:
	_keep_markers = true
	var out := tr_key(key, params)
	_keep_markers = false
	return out


## Resolves a plural entry for `key` (`one` / `other` / optional `zero`) using `count`.
## Injects `count` into a copy of `params` (if absent) without mutating the caller dictionary.
func tr_plural(key: String, count: int, params: Dictionary = {}, fallback: String = "") -> String:
	var merged_params := params.duplicate()
	if not merged_params.has("count"):
		merged_params["count"] = count

	var resolved := _resolve_plural_template(key, count)
	if not bool(resolved["found"]):
		_record_missing(key)
		return _resolve_missing_output(key, merged_params, fallback)

	_accessed_keys[key] = true
	return _render_resolved_template(key, String(resolved["template"]), merged_params)


## Missing-param & extra-param lint helper for any catalog key.
func lint_params(key: String, params: Dictionary = {}, plural_form: String = "") -> Dictionary:
	var found := _resolve_raw_entry(key)
	if not bool(found["found"]):
		return {
			"ok": false,
			"key_found": false,
			"key": key,
			"expected": PackedStringArray(),
			"missing": PackedStringArray(),
			"extra": _sorted_dict_keys(params),
			"template_errors": ["missing key '%s'" % key],
		}

	var val: Variant = found["value"]
	var template := ""
	if val is String:
		template = String(val)
	elif val is Dictionary:
		var pd: Dictionary = val
		if plural_form != "" and pd.has(plural_form) and pd[plural_form] is String:
			template = String(pd[plural_form])
		elif pd.has("other") and pd["other"] is String:
			template = String(pd["other"])
		elif pd.has("one") and pd["one"] is String:
			template = String(pd["one"])
		else:
			return {
				"ok": false,
				"key_found": true,
				"key": key,
				"expected": PackedStringArray(),
				"missing": PackedStringArray(),
				"extra": _sorted_dict_keys(params),
				"template_errors": ["plural entry '%s' has no usable string form" % key],
			}
	else:
		return {
			"ok": false,
			"key_found": true,
			"key": key,
			"expected": PackedStringArray(),
			"missing": PackedStringArray(),
			"extra": _sorted_dict_keys(params),
			"template_errors": ["entry '%s' has non-string value" % key],
		}

	var insp := inspect_placeholders(template)
	var expected: PackedStringArray = insp["placeholders"]
	var missing_arr: Array[String] = []
	for name: String in expected:
		if not params.has(name) or params[name] == null:
			missing_arr.append(name)
	var extra_arr: Array[String] = []
	for k: String in _sorted_dict_keys(params):
		if not expected.has(k):
			extra_arr.append(k)

	return {
		"ok": bool(insp["ok"]) and missing_arr.is_empty(),
		"key_found": true,
		"key": key,
		"expected": expected,
		"missing": PackedStringArray(missing_arr),
		"extra": PackedStringArray(extra_arr),
		"template_errors": (insp["errors"] as Array).duplicate(),
	}


## Selects the CLDR plural category for `count` in `locale` given `available_forms`.
static func select_plural_form(count: int, _locale: String = DEFAULT_LOCALE, available_forms: Dictionary = {}) -> String:
	if count == 0 and available_forms.has("zero"):
		return "zero"
	if absi(count) == 1:
		return "one"
	return "other"


## Inspects a template string for balanced `{...}` braces and valid `[A-Za-z_][A-Za-z0-9_]*` names.
## Supports `{{` and `}}` escaped literal braces.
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
	return {
		"ok": errors.is_empty(),
		"placeholders": PackedStringArray(placeholders),
		"errors": errors,
	}


## Single-pass `{placeholder}` formatter (immune to secondary expansion of substituted values).
static func format_template(template: String, params: Dictionary = {}) -> String:
	return String(format_template_checked(template, params)["text"])


## Single-pass `{placeholder}` formatter that also reports missing and extra parameter names.
static func format_template_checked(template: String, params: Dictionary = {}) -> Dictionary:
	template = HomeCast.told(template)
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
				var name := template.substr(i + 1, close_idx - i - 1)
				if _is_valid_placeholder_ident(name):
					if i > lit_start:
						parts.append(template.substr(lit_start, i - lit_start))
					used[name] = true
					if params.has(name) and params[name] != null:
						parts.append(str(params[name]))
					else:
						parts.append("{%s}" % name)
						if not missing.has(name):
							missing.append(name)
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
# M14 QA Pseudo-Localization (Deterministic Accented Expansion `[!!...!!]`)
# ==============================================================================

## Deterministic accented expansion `[!!...!!]` for M14 UI truncation & non-table QA.
## Preserves `{placeholders}`, `{{` / `}}` escapes, and known BBCode tags verbatim,
## never alters the underlying English table, and expands visible text by >= 30%.
static func pseudo_localize(text: String) -> String:
	if text == "":
		return ""
	var out := PackedStringArray()
	var letter_count := 0
	var n := text.length()
	var i := 0

	while i < n:
		var ch := text.substr(i, 1)
		# Preserve escaped literal braces
		if (ch == "{" or ch == "}") and i + 1 < n and text.substr(i + 1, 1) == ch:
			out.append(text.substr(i, 2))
			i += 2
			continue
		# Preserve valid `{placeholder}` tokens verbatim
		if ch == "{":
			var close_idx := _find_placeholder_close(text, i)
			if close_idx > i + 1:
				var token := text.substr(i + 1, close_idx - i - 1)
				if _is_valid_placeholder_ident(token):
					out.append(text.substr(i, close_idx - i + 1))
					i = close_idx + 1
					continue
		# Preserve known BBCode tags (e.g. [b], [/b], [color=#fff]) without touching [ESC] / [WORLDLINE]
		if ch == "[":
			var bb_end := _find_bbcode_tag_end(text, i)
			if bb_end > i:
				out.append(text.substr(i, bb_end - i + 1))
				i = bb_end + 1
				continue
		if PSEUDO_MAP.has(ch):
			out.append(String(PSEUDO_MAP[ch]))
			letter_count += 1
		else:
			out.append(ch)
		i += 1

	var pad_len := maxi(2, int(ceil(float(maxi(letter_count, 4)) * 0.35)))
	return "[!!%s %s!!]" % ["".join(out), "~".repeat(pad_len)]


# ==============================================================================
# Table Schema, Duplicate-Key, Placeholder, Empty & Unused Entry Auditor
# ==============================================================================

## Audits `<locale>_ui.json` in `p_base_dir` (defaulting to `self.base_dir`):
##   - File existence & UTF-8 BOM absence
##   - Raw-JSON duplicate object key detection at every nesting scope
##   - Schema fields (`format`, `schema_version`, `locale`, `direction`, `strings`)
##   - Key naming discipline (`category.token`)
##   - Non-empty scalar and plural (`one` / `other`) entries
##   - Balanced `{placeholder}` syntax & identifier validity
##   - Non-`en` locale parity against `en_ui.json` (missing, stale extra, placeholder mismatch)
##   - Optional `used_keys` cross-check (`unused_keys` & `missing_referenced_keys`)
func audit_table(
	locale: String = DEFAULT_LOCALE,
	p_base_dir: String = "",
	used_keys: PackedStringArray = PackedStringArray()
) -> Dictionary:
	var target_dir := p_base_dir if p_base_dir != "" else base_dir
	var norm := normalize_locale(locale)
	var errors: Array[String] = []
	var warnings: Array[String] = []
	var schema_errors: Array[String] = []
	var duplicate_keys: Array[String] = []
	var placeholder_errors: Array[String] = []
	var empty_entries: Array[String] = []
	var unused_keys: Array[String] = []
	var missing_referenced_keys: Array[String] = []
	var missing_from_en: Array[String] = []
	var extra_vs_en: Array[String] = []
	var missing_categories: Array[String] = []
	var category_counts: Dictionary = {}

	if norm == "":
		var err := "invalid locale id '%s'" % locale
		schema_errors.append(err)
		errors.append(err)
		return _build_audit_result(
			locale, "", 0, 0, 0, category_counts, errors, warnings, schema_errors,
			duplicate_keys, placeholder_errors, empty_entries, unused_keys,
			missing_referenced_keys, missing_from_en, extra_vs_en, missing_categories, ""
		)

	var path := locale_file_path(norm, target_dir)
	if not FileAccess.file_exists(path):
		var err := "locale file not found: %s" % path
		schema_errors.append(err)
		errors.append(err)
		return _build_audit_result(
			norm, path, 0, 0, 0, category_counts, errors, warnings, schema_errors,
			duplicate_keys, placeholder_errors, empty_entries, unused_keys,
			missing_referenced_keys, missing_from_en, extra_vs_en, missing_categories, ""
		)

	var raw_bytes := FileAccess.get_file_as_bytes(path)
	if raw_bytes.size() >= 3 and raw_bytes[0] == 0xEF and raw_bytes[1] == 0xBB and raw_bytes[2] == 0xBF:
		var bom_err := "UTF-8 BOM forbidden in %s" % path
		schema_errors.append(bom_err)
		errors.append(bom_err)
		raw_bytes = raw_bytes.slice(3)

	var raw_text := raw_bytes.get_string_from_utf8()

	# 1. Raw JSON duplicate key scan (catches duplicates before Dictionary parsing collapses them)
	var dup_scan := scan_duplicate_json_keys(raw_text)
	for dk: String in (dup_scan["duplicates"] as Array):
		duplicate_keys.append(dk)
		errors.append("duplicate JSON key: %s" % dk)

	# 2. Strict pure-GDScript RFC-8259 JSON parse (zero engine stderr output on corrupt files)
	var parsed_res := RngLib.parse_json_safe(raw_text)
	if not bool(parsed_res["ok"]):
		var parse_err := "malformed JSON in %s: %s" % [path, String(parsed_res["error"])]
		schema_errors.append(parse_err)
		errors.append(parse_err)
		return _build_audit_result(
			norm, path, 0, 0, 0, category_counts, errors, warnings, schema_errors,
			duplicate_keys, placeholder_errors, empty_entries, unused_keys,
			missing_referenced_keys, missing_from_en, extra_vs_en, missing_categories, ""
		)

	var root_v: Variant = parsed_res["value"]
	if not (root_v is Dictionary):
		var root_err := "root JSON value must be an object"
		schema_errors.append(root_err)
		errors.append(root_err)
		return _build_audit_result(
			norm, path, 0, 0, 0, category_counts, errors, warnings, schema_errors,
			duplicate_keys, placeholder_errors, empty_entries, unused_keys,
			missing_referenced_keys, missing_from_en, extra_vs_en, missing_categories, ""
		)

	var root: Dictionary = root_v
	if String(root.get("format", "")) != FORMAT_ID:
		var e := "expected format '%s', got '%s'" % [FORMAT_ID, String(root.get("format", ""))]
		schema_errors.append(e)
		errors.append(e)
	if int(root.get("schema_version", 0)) != SCHEMA_VERSION:
		var e := "expected schema_version %d, got %s" % [SCHEMA_VERSION, str(root.get("schema_version", 0))]
		schema_errors.append(e)
		errors.append(e)
	var declared_locale := normalize_locale(String(root.get("locale", "")))
	if declared_locale != norm:
		var e := "declared locale '%s' does not match file locale '%s'" % [String(root.get("locale", "")), norm]
		schema_errors.append(e)
		errors.append(e)
	var dir_val := String(root.get("direction", ""))
	if not VALID_DIRECTIONS.has(dir_val):
		var e := "invalid or missing direction '%s' (expected ltr or rtl)" % dir_val
		schema_errors.append(e)
		errors.append(e)
	if not (root.get("strings") is Dictionary):
		var e := "missing or non-object 'strings' map"
		schema_errors.append(e)
		errors.append(e)
		return _build_audit_result(
			norm, path, 0, 0, 0, category_counts, errors, warnings, schema_errors,
			duplicate_keys, placeholder_errors, empty_entries, unused_keys,
			missing_referenced_keys, missing_from_en, extra_vs_en, missing_categories, ""
		)

	var strings_map: Dictionary = root["strings"]
	if strings_map.is_empty():
		var e := "'strings' map is empty"
		schema_errors.append(e)
		errors.append(e)

	# 3. Validate every entry in sorted deterministic order
	var sorted_keys := _sorted_dict_keys(strings_map)
	var scalar_count := 0
	var plural_count := 0
	var key_placeholders: Dictionary = {}  # key -> PackedStringArray

	for k: String in sorted_keys:
		if not _is_valid_string_key(k):
			var ke := "invalid key naming '%s' (expected lowercase dotted key)" % k
			schema_errors.append(ke)
			errors.append(ke)

		var cat := _category_for_key(k)
		category_counts[cat] = int(category_counts.get(cat, 0)) + 1

		var val: Variant = strings_map[k]
		if val is String:
			scalar_count += 1
			var sv := String(val)
			if sv.strip_edges() == "":
				empty_entries.append(k)
				errors.append("empty string entry '%s'" % k)
			else:
				var insp := inspect_placeholders(sv)
				key_placeholders[k] = insp["placeholders"]
				for pe: String in (insp["errors"] as Array):
					var msg := "%s: %s" % [k, pe]
					placeholder_errors.append(msg)
					errors.append(msg)
		elif val is Dictionary:
			plural_count += 1
			var pd: Dictionary = val
			var form_keys := _sorted_dict_keys(pd)
			if not pd.has("one") or not pd.has("other"):
				var me := "plural entry '%s' must define both 'one' and 'other'" % k
				schema_errors.append(me)
				errors.append(me)
			var combined_ph: Array[String] = []
			for fk: String in form_keys:
				if not VALID_PLURAL_FORMS.has(fk):
					var fe := "plural entry '%s' has unknown plural form '%s'" % [k, fk]
					schema_errors.append(fe)
					errors.append(fe)
					continue
				if not (pd[fk] is String):
					var te := "plural entry '%s.%s' must be a string" % [k, fk]
					schema_errors.append(te)
					errors.append(te)
					continue
				var fval := String(pd[fk])
				if fval.strip_edges() == "":
					var ek := "%s.%s" % [k, fk]
					empty_entries.append(ek)
					errors.append("empty plural form '%s'" % ek)
				else:
					var insp := inspect_placeholders(fval)
					for ph: String in (insp["placeholders"] as PackedStringArray):
						if not combined_ph.has(ph):
							combined_ph.append(ph)
					for pe: String in (insp["errors"] as Array):
						var msg := "%s.%s: %s" % [k, fk, pe]
						placeholder_errors.append(msg)
						errors.append(msg)
			combined_ph.sort()
			key_placeholders[k] = PackedStringArray(combined_ph)
		else:
			var ve := "entry '%s' has unsupported value type (expected String or plural Object)" % k
			schema_errors.append(ve)
			errors.append(ve)

	# 4. Track coverage of canonical RealmGDX UI categories
	for req_cat: String in REQUIRED_CATEGORIES:
		if int(category_counts.get(req_cat, 0)) == 0:
			missing_categories.append(req_cat)

	# 5. Non-English parity check against en_ui.json (if present in same dir)
	if norm != DEFAULT_LOCALE:
		var en_loaded := _read_locale_file(DEFAULT_LOCALE, target_dir)
		if bool(en_loaded["ok"]):
			var en_strings: Dictionary = en_loaded["strings"]
			for ek: String in _sorted_dict_keys(en_strings):
				if not strings_map.has(ek):
					missing_from_en.append(ek)
					warnings.append("missing translation for '%s' (will fall back to en)" % ek)
			for lk: String in sorted_keys:
				if not en_strings.has(lk):
					extra_vs_en.append(lk)
					warnings.append("unused/stale translation key '%s' absent from en" % lk)
				else:
					var en_ph := _extract_entry_placeholders(en_strings[lk])
					var loc_ph: PackedStringArray = key_placeholders.get(lk, PackedStringArray())
					for ph: String in loc_ph:
						if not en_ph.has(ph):
							var msg := "%s: unknown placeholder '{%s}' not present in en" % [lk, ph]
							placeholder_errors.append(msg)
							errors.append(msg)
					for ph: String in en_ph:
						if not loc_ph.has(ph):
							warnings.append("%s: omits placeholder '{%s}' present in en" % [lk, ph])

	# 6. Optional explicit `used_keys` audit (unused catalog entries & missing referenced keys)
	if not used_keys.is_empty():
		var used_set: Dictionary = {}
		for uk: String in used_keys:
			used_set[uk] = true
		for k: String in sorted_keys:
			if not used_set.has(k):
				unused_keys.append(k)
		var unique_used: Array[String] = []
		for uk: Variant in used_set.keys():
			unique_used.append(String(uk))
		unique_used.sort()
		for uk: String in unique_used:
			if not strings_map.has(uk):
				missing_referenced_keys.append(uk)

	var digest := RngLib.hash_variant(strings_map)
	return _build_audit_result(
		norm, path, sorted_keys.size(), scalar_count, plural_count, category_counts,
		errors, warnings, schema_errors, duplicate_keys, placeholder_errors,
		empty_entries, unused_keys, missing_referenced_keys, missing_from_en,
		extra_vs_en, missing_categories, digest
	)


# ==============================================================================
# Runtime Diagnostics & Hygiene Helpers
# ==============================================================================

func get_missing_keys() -> PackedStringArray:
	return _sorted_dict_keys(_missing_keys)


func get_accessed_keys() -> PackedStringArray:
	return _sorted_dict_keys(_accessed_keys)


func get_unaccessed_keys() -> PackedStringArray:
	var out: Array[String] = []
	for k: String in _merged_keys:
		if not _accessed_keys.has(k):
			out.append(k)
	return PackedStringArray(out)


func get_lint_issues() -> Array[Dictionary]:
	return _lint_issues.duplicate(true)


func clear_diagnostics() -> void:
	_missing_keys.clear()
	_accessed_keys.clear()
	_lint_issues.clear()


## Normalizes a locale tag (`en-US` -> `en_us`) and rejects path-traversal or invalid characters.
static func normalize_locale(raw: String) -> String:
	var s := raw.strip_edges().to_lower().replace("-", "_")
	if not is_valid_locale_id(s):
		return ""
	return s


static func is_valid_locale_id(loc: String) -> bool:
	if loc == "" or loc.length() > 24:
		return false
	if loc.find("..") >= 0 or loc.find("/") >= 0 or loc.find("\\") >= 0:
		return false
	var parts := loc.split("_")
	if parts.size() < 1 or parts.size() > 3:
		return false
	var lang := parts[0]
	if lang.length() < 2 or lang.length() > 8:
		return false
	for i in lang.length():
		var c := lang.unicode_at(i)
		if c < 97 or c > 122:
			return false
	for p_idx in range(1, parts.size()):
		var seg := parts[p_idx]
		if seg.length() < 2 or seg.length() > 8:
			return false
		for i in seg.length():
			var c := seg.unicode_at(i)
			var ok := (c >= 97 and c <= 122) or (c >= 48 and c <= 57)
			if not ok:
				return false
	return true


static func locale_file_path(locale: String, p_base_dir: String = DEFAULT_BASE_DIR) -> String:
	return p_base_dir.path_join("%s%s" % [locale, FILE_SUFFIX])


## Scans raw JSON text for duplicate keys within the same JSON object at any nesting depth.
static func scan_duplicate_json_keys(raw_json: String) -> Dictionary:
	var scanner := _JsonDupScanner.new(raw_json)
	return scanner.scan()


# ==============================================================================
# Internal Helpers
# ==============================================================================

func _read_locale_file(loc: String, dir_path: String) -> Dictionary:
	var path := locale_file_path(loc, dir_path)
	if not FileAccess.file_exists(path):
		return {"ok": false, "path": path, "error": "file not found (%s)" % path}
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.size() >= 3 and bytes[0] == 0xEF and bytes[1] == 0xBB and bytes[2] == 0xBF:
		bytes = bytes.slice(3)
	var text := bytes.get_string_from_utf8()
	var parsed := RngLib.parse_json_safe(text)
	if not bool(parsed["ok"]):
		return {"ok": false, "path": path, "error": "JSON parse failed: %s" % String(parsed["error"])}
	if not (parsed["value"] is Dictionary):
		return {"ok": false, "path": path, "error": "root JSON value is not an object"}
	var root: Dictionary = parsed["value"]
	if String(root.get("format", "")) != FORMAT_ID:
		return {"ok": false, "path": path, "error": "unexpected format '%s'" % String(root.get("format", ""))}
	if int(root.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "path": path, "error": "unsupported schema_version %s" % str(root.get("schema_version", 0))}
	if not (root.get("strings") is Dictionary):
		return {"ok": false, "path": path, "error": "missing 'strings' dictionary"}

	var clean_strings: Dictionary = {}
	var raw_strings: Dictionary = root["strings"]
	for k: Variant in raw_strings.keys():
		var ks := String(k)
		var v: Variant = raw_strings[k]
		if v is String:
			if String(v).strip_edges() != "":
				clean_strings[ks] = String(v)
		elif v is Dictionary:
			var pd: Dictionary = {}
			for fk: Variant in (v as Dictionary).keys():
				var fv: Variant = (v as Dictionary)[fk]
				if fv is String and String(fv).strip_edges() != "":
					pd[String(fk)] = String(fv)
			if not pd.is_empty():
				clean_strings[ks] = pd

	var meta := {
		"format": String(root.get("format", "")),
		"schema_version": int(root.get("schema_version", 0)),
		"locale": String(root.get("locale", loc)),
		"display_name": String(root.get("display_name", loc)),
		"direction": String(root.get("direction", "ltr")),
	}
	return {
		"ok": true,
		"path": path,
		"meta": meta,
		"strings": clean_strings,
		"error": "",
	}


func _resolve_raw_entry(key: String) -> Dictionary:
	if key == "":
		return {"found": false, "value": null, "locale": ""}
	var own := ThemeWording.ui(key)         # the active theme's own sentence (words/ui.json); none for the default theme
	if own != "":
		return {"found": true, "value": own, "locale": DEFAULT_LOCALE}
	for layer: Dictionary in _layers:
		var tbl: Dictionary = layer["strings"]
		if tbl.has(key):
			return {"found": true, "value": tbl[key], "locale": String(layer["locale"])}
	return {"found": false, "value": null, "locale": ""}


func _resolve_plural_template(key: String, count: int) -> Dictionary:
	if key == "":
		return {"found": false, "template": "", "locale": ""}
	for layer: Dictionary in _layers:
		var tbl: Dictionary = layer["strings"]
		if not tbl.has(key):
			continue
		var loc := String(layer["locale"])
		var val: Variant = tbl[key]
		if val is Dictionary:
			var pd: Dictionary = val
			var form := select_plural_form(count, loc, pd)
			if pd.has(form) and pd[form] is String and String(pd[form]).strip_edges() != "":
				return {"found": true, "template": String(pd[form]), "locale": loc, "form": form}
			if pd.has("other") and pd["other"] is String and String(pd["other"]).strip_edges() != "":
				return {"found": true, "template": String(pd["other"]), "locale": loc, "form": "other"}
			if pd.has("one") and pd["one"] is String and String(pd["one"]).strip_edges() != "":
				return {"found": true, "template": String(pd["one"]), "locale": loc, "form": "one"}
		elif val is String and String(val).strip_edges() != "":
			return {"found": true, "template": String(val), "locale": loc, "form": "scalar"}
	return {"found": false, "template": "", "locale": ""}


func _render_resolved_template(key: String, template: String, params: Dictionary) -> String:
	template = HomeCast.told(template)
	var effective := pseudo_localize(template) if pseudo_localize_enabled else template
	if not effective.contains("{") and not effective.contains("}"):      # most words: nothing to set in
		return InputPrompt.fill(effective) if effective.contains("[@") and not _keep_markers else effective
	var formatted := format_template_checked(effective, params)
	var missing: PackedStringArray = formatted["missing"]
	if dev_mode and not missing.is_empty() and _lint_issues.size() < MAX_LINT_ISSUES:
		_lint_issues.append({
			"kind": "missing_params",
			"key": key,
			"missing": missing,
		})
	# An action marker ("[@interact]") reads as the present key or pad button (InputPrompt).
	return String(formatted["text"]) if _keep_markers else VoiceWords.say(InputPrompt.fill(String(formatted["text"])))


func _resolve_missing_output(key: String, params: Dictionary, fallback: String) -> String:
	if fallback != "":
		var effective := pseudo_localize(fallback) if pseudo_localize_enabled else fallback
		return format_template(effective, params)
	if dev_mode:
		return "[missing:%s]" % key
	return key


func _record_missing(key: String) -> void:
	if key != "":
		_missing_keys[key] = true


func _layer_locale_names() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for layer: Dictionary in _layers:
		out.append(String(layer["locale"]))
	return out


func _build_audit_result(
	locale: String,
	path: String,
	total_keys: int,
	scalar_count: int,
	plural_count: int,
	category_counts: Dictionary,
	errors: Array[String],
	warnings: Array[String],
	schema_errors: Array[String],
	duplicate_keys: Array[String],
	placeholder_errors: Array[String],
	empty_entries: Array[String],
	unused_keys: Array[String],
	missing_referenced_keys: Array[String],
	missing_from_en: Array[String],
	extra_vs_en: Array[String],
	missing_categories: Array[String],
	digest: String
) -> Dictionary:
	return {
		"ok": errors.is_empty(),
		"locale": locale,
		"path": path,
		"key_count": total_keys,
		"scalar_count": scalar_count,
		"plural_count": plural_count,
		"category_counts": category_counts,
		"error_count": errors.size(),
		"warning_count": warnings.size(),
		"errors": errors,
		"warnings": warnings,
		"schema_errors": schema_errors,
		"duplicate_keys": duplicate_keys,
		"placeholder_errors": placeholder_errors,
		"empty_entries": empty_entries,
		"unused_keys": unused_keys,
		"missing_referenced_keys": missing_referenced_keys,
		"missing_from_en": missing_from_en,
		"extra_vs_en": extra_vs_en,
		"missing_categories": missing_categories,
		"digest": digest,
	}


static func _category_for_key(key: String) -> String:
	var parts := key.split(".")
	if parts.size() >= 2 and parts[0] == "screen":
		return "screen.%s." % parts[1]
	if parts.size() >= 1:
		return "%s." % parts[0]
	return ""


static func _extract_entry_placeholders(entry: Variant) -> PackedStringArray:
	var set: Array[String] = []
	if entry is String:
		var insp := inspect_placeholders(String(entry))
		for ph: String in (insp["placeholders"] as PackedStringArray):
			if not set.has(ph):
				set.append(ph)
	elif entry is Dictionary:
		for fk: String in _sorted_dict_keys(entry as Dictionary):
			var fv: Variant = (entry as Dictionary)[fk]
			if fv is String:
				var insp := inspect_placeholders(String(fv))
				for ph: String in (insp["placeholders"] as PackedStringArray):
					if not set.has(ph):
						set.append(ph)
	set.sort()
	return PackedStringArray(set)


static func _sorted_dict_keys(d: Dictionary) -> PackedStringArray:
	var arr: Array[String] = []
	for k: Variant in d.keys():
		arr.append(String(k))
	arr.sort()
	return PackedStringArray(arr)


static func _is_valid_placeholder_ident(name: String) -> bool:
	if name == "":
		return false
	var c0 := name.unicode_at(0)
	var first_ok := (c0 >= 65 and c0 <= 90) or (c0 >= 97 and c0 <= 122) or c0 == 95
	if not first_ok:
		return false
	for i in range(1, name.length()):
		var c := name.unicode_at(i)
		var ok := (c >= 65 and c <= 90) or (c >= 97 and c <= 122) or (c >= 48 and c <= 57) or c == 95
		if not ok:
			return false
	return true


static func _is_valid_string_key(key: String) -> bool:
	var parts := key.split(".")
	if parts.size() < 2:
		return false
	for p_idx in parts.size():
		var seg := parts[p_idx]
		if seg == "":
			return false
		var c0 := seg.unicode_at(0)
		var start_ok := (c0 >= 97 and c0 <= 122) or (p_idx > 0 and c0 >= 48 and c0 <= 57)
		if not start_ok:
			return false
		for i in range(1, seg.length()):
			var c := seg.unicode_at(i)
			var ok := (c >= 97 and c <= 122) or (c >= 48 and c <= 57) or c == 95
			if not ok:
				return false
	return true


static func _find_placeholder_close(text: String, open_idx: int) -> int:
	var j := open_idx + 1
	var n := text.length()
	while j < n:
		var c := text.substr(j, 1)
		if c == "}":
			return j
		if c == "{":
			return -1
		j += 1
	return -1


static func _find_bbcode_tag_end(text: String, open_idx: int) -> int:
	var close_idx := text.find("]", open_idx + 1)
	if close_idx <= open_idx + 1:
		return -1
	var inside := text.substr(open_idx + 1, close_idx - open_idx - 1)
	if inside.begins_with("/"):
		inside = inside.substr(1)
	var eq_idx := inside.find("=")
	var tag_name := inside.substr(0, eq_idx) if eq_idx >= 0 else inside
	# An action marker ("[@interact]", InputPrompt) is kept whole like a tag: it is replaced by a key when drawn.
	if BBCODE_TAGS.has(tag_name.to_lower()) or (inside.begins_with("@") and inside.length() > 1):
		return close_idx
	return -1


# ==============================================================================
# Lightweight RFC-8259 Raw-JSON Duplicate-Key Scanner
# ==============================================================================

class _JsonDupScanner extends RefCounted:
	var _s: String
	var _n: int
	var _i: int = 0
	var _err: String = ""
	var _duplicates: Array[String] = []

	func _init(raw: String) -> void:
		_s = raw
		_n = raw.length()

	func scan() -> Dictionary:
		_skip_ws()
		if _i < _n:
			_scan_value("", 0)
		return {
			"ok": _err == "" and _duplicates.is_empty(),
			"duplicates": _duplicates,
			"error": _err,
		}

	func _skip_ws() -> void:
		while _i < _n:
			var c := _s.unicode_at(_i)
			if c == 32 or c == 9 or c == 10 or c == 13:
				_i += 1
			else:
				break

	func _scan_value(path: String, depth: int) -> void:
		if depth > MAX_JSON_DEPTH:
			_err = "JSON nesting exceeds max depth %d" % MAX_JSON_DEPTH
			return
		_skip_ws()
		if _i >= _n:
			_err = "unexpected end of JSON"
			return
		var c := _s.unicode_at(_i)
		if c == 123:  # '{'
			_scan_object(path, depth + 1)
		elif c == 91:  # '['
			_scan_array(path, depth + 1)
		elif c == 34:  # '"'
			_read_string()
		else:
			_scan_primitive()

	func _scan_object(path: String, depth: int) -> void:
		_i += 1  # consume '{'
		_skip_ws()
		if _i < _n and _s.unicode_at(_i) == 125:  # '}'
			_i += 1
			return
		var seen: Dictionary = {}
		while _i < _n and _err == "":
			_skip_ws()
			if _i >= _n or _s.unicode_at(_i) != 34:
				_err = "expected object key string at index %d" % _i
				return
			var key := _read_string()
			if _err != "":
				return
			var child_path := key if path == "" else ("%s.%s" % [path, key])
			if seen.has(key):
				_duplicates.append(child_path)
			else:
				seen[key] = true
			_skip_ws()
			if _i >= _n or _s.unicode_at(_i) != 58:  # ':'
				_err = "expected ':' after key '%s' at index %d" % [key, _i]
				return
			_i += 1
			_scan_value(child_path, depth)
			if _err != "":
				return
			_skip_ws()
			if _i >= _n:
				_err = "unclosed object"
				return
			var sep := _s.unicode_at(_i)
			if sep == 44:  # ','
				_i += 1
			elif sep == 125:  # '}'
				_i += 1
				return
			else:
				_err = "expected ',' or '}' at index %d" % _i
				return

	func _scan_array(path: String, depth: int) -> void:
		_i += 1  # consume '['
		_skip_ws()
		if _i < _n and _s.unicode_at(_i) == 93:  # ']'
			_i += 1
			return
		var idx := 0
		while _i < _n and _err == "":
			_scan_value("%s[%d]" % [path, idx], depth)
			idx += 1
			if _err != "":
				return
			_skip_ws()
			if _i >= _n:
				_err = "unclosed array"
				return
			var sep := _s.unicode_at(_i)
			if sep == 44:  # ','
				_i += 1
			elif sep == 93:  # ']'
				_i += 1
				return
			else:
				_err = "expected ',' or ']' at index %d" % _i
				return

	func _read_string() -> String:
		_i += 1  # consume opening '"'
		var parts := PackedStringArray()
		var seg_start := _i
		while _i < _n:
			var c := _s.unicode_at(_i)
			if c == 34:  # '"'
				if _i > seg_start:
					parts.append(_s.substr(seg_start, _i - seg_start))
				_i += 1
				return "".join(parts)
			if c == 92:  # '\'
				if _i > seg_start:
					parts.append(_s.substr(seg_start, _i - seg_start))
				_i += 1
				if _i >= _n:
					_err = "unterminated escape sequence"
					return ""
				var esc := _s.unicode_at(_i)
				match esc:
					34: parts.append("\"")
					92: parts.append("\\")
					47: parts.append("/")
					98: parts.append("\b")
					102: parts.append("\f")
					110: parts.append("\n")
					114: parts.append("\r")
					116: parts.append("\t")
					117:  # \uXXXX
						if _i + 4 >= _n:
							_err = "truncated unicode escape"
							return ""
						var hex := _s.substr(_i + 1, 4)
						if not _is_hex4(hex):
							_err = "invalid unicode escape '\\u%s'" % hex
							return ""
						parts.append(String.chr(("0x" + hex).hex_to_int()))
						_i += 4
					_:
						parts.append(_s.substr(_i, 1))
				_i += 1
				seg_start = _i
			else:
				_i += 1
		_err = "unterminated string literal"
		return ""

	func _scan_primitive() -> void:
		while _i < _n:
			var c := _s.unicode_at(_i)
			if c == 44 or c == 125 or c == 93 or c == 32 or c == 9 or c == 10 or c == 13:
				break
			_i += 1

	func _is_hex4(s: String) -> bool:
		if s.length() != 4:
			return false
		for k in 4:
			var c := s.unicode_at(k)
			var ok := (c >= 48 and c <= 57) or (c >= 65 and c <= 70) or (c >= 97 and c <= 102)
			if not ok:
				return false
		return true


## A path has no spaces to break a line at: an unseen break is put after each of its marks.
static func may_break(path: String) -> String:
	var out := path
	for mark: String in ["/", "\\", "_", "-", "."]:
		out = out.replace(mark, mark + "\u200b")
	return out
