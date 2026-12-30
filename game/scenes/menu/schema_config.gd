class_name M6SchemaConfig
extends RefCounted

const LandRows := preload("res://scenes/menu/land_rows.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")
const ScreenWords := preload("res://ui/kit/screen_words.gd")
const Art := preload("res://ui/kit/ui_art.gd")
const _JourneyKnobs := preload("res://core/journey_knobs.gd")
## Integrated M6 Schema-Driven Config Model, 6-Preset Loader, Dynamic UI Generator & Live Forecast Validator.
## Built on canonical Step 0 `DataRoot` + `GameSession.validate_config_overrides` + live `Chronicle` DLL.
## Reads `data/config/schema.json` (all 277 knobs, 25 groups, 10 types, 24 rules) and all 6 canonical presets
## from `data/config/presets/*.json` dynamically with ZERO hardcoded knob lists.

const CANONICAL_PRESET_ORDER: Array[String] = [
	"old_empire",
	"shattered_provinces",
	"free_cities",
	"frontier_colonies",
	"daggerfall_classic",
	"dark_age",
]

const SUPPORTED_KNOB_TYPES: Array[String] = [
	"bool", "int", "float", "enum", "set", "int_range", "weights", "biome_set", "seed", "macro",
]
const MAX_PREVIEW_YEARS := 200
const MAX_SAFE_INT_FLOAT := 9007199254740991.0  # 2^53 - 1 exact integer range in IEEE-754 double

var schema_version: int = 0
var theme_id: String = ThemeData.DEFAULT_ID
var schema_path: String = ""
var presets_dir: String = ""

var groups_ordered: Array[Dictionary] = []
var text_scale := 1.0                 # accessibility.text_size, as the menu hands it to build_ui
var groups_by_id: Dictionary = {}
var tiers_meta: Dictionary = {}
var knobs_ordered: Array[Dictionary] = []
var knobs_by_key: Dictionary = {}
var rules: Array[Dictionary] = []
var derived_docs: Dictionary = {}
var requested_aliases: Dictionary = {}

var biome_ids: Array[String] = []
var biomes_by_id: Dictionary = {}

var presets_by_id: Dictionary = {}
var preset_order: Array[String] = []

var pack_presets: Array[String] = []        # the presets packs bring (PackPresets), after the game's own
var refused_presets: Array[Dictionary] = []  # the broken ones: {id, pack, why}

var active_preset_id: String = "old_empire"
var active_seed: int = 1

var _values: Dictionary = {}
var _preset_baseline: Dictionary = {}
var _user_overrides: Dictionary = {}
var _last_forecast: Dictionary = {}
const RuleAdvice := preload("res://scenes/menu/rule_advice.gd")
var _dynamic_keys: Dictionary = {}
## c-config: whether the menu offers the rules the country round Belorgard reads (schema `reach_region`): -1 asks
## the game (JourneyPlaces.region_on(), the switch ValleyWorld builds the region by), 0 no, 1 yes (tests).
var region_view: int = -1
var _validator_session: GameSession = null


func load_all(custom_schema_path := "", custom_presets_dir := "", custom_biomes_path := "") -> Dictionary:
	var sp := custom_schema_path if not custom_schema_path.is_empty() else DataRoot.schema_path()
	var pd := custom_presets_dir if not custom_presets_dir.is_empty() else DataRoot.presets_dir()
	var bp := custom_biomes_path if not custom_biomes_path.is_empty() else DataRoot.path("biomes/_index.json")

	var s_res := _load_schema(sp)
	if not bool(s_res["ok"]):
		return s_res
	var b_res := _load_biomes(bp)
	if not bool(b_res["ok"]):
		return b_res
	var p_res := _load_presets(pd)
	if not bool(p_res["ok"]):
		return p_res

	_dynamic_keys.clear()
	_validator_session = null

	var default_preset := "old_empire"
	for pid: String in preset_order:
		if bool((presets_by_id[pid] as Dictionary).get("is_default", false)):
			default_preset = pid
			break
	if presets_by_id.has(default_preset):
		apply_preset(default_preset)
	return {
		"ok": true,
		"error": "",
		"knob_count": knobs_ordered.size(),
		"group_count": groups_ordered.size(),
		"preset_count": preset_order.size(),
		"rule_count": rules.size(),
		"biome_count": biome_ids.size(),
	}


func _load_schema(path: String) -> Dictionary:
	schema_path = path
	if not FileAccess.file_exists(path):
		return {"ok": false, "error": "schema file not found: %s" % path}
	var parsed := _parse_json_file(path)
	if not bool(parsed["ok"]):
		return parsed
	var data: Variant = parsed["data"]
	if not (data is Dictionary):
		return {"ok": false, "error": "schema root must be JSON object"}
	var root: Dictionary = data
	if not root.has("knobs") or not (root["knobs"] is Array):
		return {"ok": false, "error": "schema missing knobs[]"}

	schema_version = int(root.get("schema_version", 0))
	theme_id = String(root.get("theme", ThemeData.DEFAULT_ID))
	var raw_tiers: Variant = root.get("tiers", {})
	if not (raw_tiers is Dictionary):
		return {"ok": false, "error": "schema tiers must be JSON object"}
	var raw_derived: Variant = root.get("derived", {})
	if not (raw_derived is Dictionary):
		return {"ok": false, "error": "schema derived must be JSON object"}
	var raw_aliases: Variant = root.get("requested_aliases", {})
	if not (raw_aliases is Dictionary):
		return {"ok": false, "error": "schema requested_aliases must be JSON object"}
	var raw_groups: Variant = root.get("groups", [])
	if not (raw_groups is Array):
		return {"ok": false, "error": "schema groups must be JSON array"}
	var raw_rules: Variant = root.get("rules", [])
	if not (raw_rules is Array):
		return {"ok": false, "error": "schema rules must be JSON array"}

	tiers_meta = (raw_tiers as Dictionary).duplicate(true)
	derived_docs = (raw_derived as Dictionary).duplicate(true)
	requested_aliases = (raw_aliases as Dictionary).duplicate(true)

	groups_ordered.clear()
	groups_by_id.clear()
	for g in (raw_groups as Array):
		if g is Dictionary and g.has("id"):
			var gd: Dictionary = (g as Dictionary).duplicate(true)
			groups_ordered.append(gd)
			groups_by_id[String(gd["id"])] = gd

	knobs_ordered.clear()
	knobs_by_key.clear()
	_values.clear()
	for k in root["knobs"]:
		if k is Dictionary and k.has("key") and k.has("type"):
			var kd: Dictionary = _normalize_knob_def(CultureRegistry.open_rule(k))
			var key := String(kd["key"])
			knobs_ordered.append(kd)
			knobs_by_key[key] = kd
			_values[key] = _deep_copy_typed(kd, _menu_default(kd))

	rules.clear()
	for r in (raw_rules as Array):
		if r is Dictionary:
			rules.append((r as Dictionary).duplicate(true))

	return {"ok": true, "error": ""}


func _load_biomes(path: String) -> Dictionary:
	biome_ids.clear()
	biomes_by_id.clear()
	if not FileAccess.file_exists(path):
		return {"ok": false, "error": "biomes index not found: %s" % path}
	var parsed := _parse_json_file(path)
	if not bool(parsed["ok"]):
		return parsed
	if not (parsed["data"] is Dictionary):
		return {"ok": false, "error": "biomes index root must be JSON object"}
	var data: Dictionary = parsed["data"]
	if path == DataRoot.path("biomes/_index.json") and DataRoot.load_json("biomes/_index.json") is Dictionary:
		data = DataRoot.load_json("biomes/_index.json")      # the registry with packs' lands and the country's
	var raw_biomes: Variant = data.get("biomes", [])
	if not (raw_biomes is Array):
		return {"ok": false, "error": "biomes index missing biomes[] array"}
	for b in (raw_biomes as Array):
		if b is Dictionary and b.has("id"):
			var bid := String(b["id"])
			biome_ids.append(bid)
			biomes_by_id[bid] = (b as Dictionary).duplicate(true)
	biome_ids.sort()
	return {"ok": true, "error": ""}


func _load_presets(dir_path: String) -> Dictionary:
	presets_dir = dir_path
	presets_by_id.clear()
	preset_order.clear()
	if not DirAccess.dir_exists_absolute(dir_path):
		return {"ok": false, "error": "presets directory not found: %s" % dir_path}
	var files := DirAccess.get_files_at(dir_path)
	var found_ids: Array[String] = []
	for fn: String in files:
		if not fn.ends_with(".json"):
			continue
		var full := dir_path.path_join(fn)
		var parsed := _parse_json_file(full)
		if not bool(parsed["ok"]):
			return parsed
		if not (parsed["data"] is Dictionary):
			return {"ok": false, "error": "preset must be JSON object: %s" % fn}
		var pd: Dictionary = (parsed["data"] as Dictionary).duplicate(true)
		var pid := String(pd.get("id", fn.get_basename()))
		pd["id"] = pid
		pd["path"] = full
		presets_by_id[pid] = pd
		found_ids.append(pid)
	found_ids.sort()
	# V173: a pack's presets stand after the game's own. A broken one is left out, and the page says why.
	refused_presets.clear()
	pack_presets.clear()
	for mid: String in PackPresets.ids() if dir_path == DataRoot.presets_dir() else ([] as Array[String]):
		var why := PackPresets.fault(mid)
		var whole := PackPresets.path_of(mid) if why == "" else ""
		if why == "" and whole == "":
			why = ScreenWords.w("new_game.it_could_not_be_written_to_the")
		if why != "":
			refused_presets.append({"id": mid, "pack": PackPresets.pack_of(mid), "why": why})
			continue
		var md: Dictionary = (DataRoot.load_json(PackPresets.rel_of(mid)) as Dictionary).duplicate(true)
		md["path"] = whole
		md["is_default"] = false
		presets_by_id[mid] = md
		pack_presets.append(mid)
	for cid: String in CANONICAL_PRESET_ORDER:
		if presets_by_id.has(cid):
			preset_order.append(cid)
	for fid: String in found_ids:
		if not preset_order.has(fid):
			preset_order.append(fid)
	preset_order.append_array(pack_presets)
	return {"ok": true, "error": ""}


## Dynamically registers an additional knob into the loaded schema (proves 0 hardcoded knob lists).
func register_dynamic_knob(raw_def: Dictionary) -> Dictionary:
	if not raw_def.has("key") or not raw_def.has("type") or not raw_def.has("default"):
		return {"ok": false, "error": "dynamic knob requires key, type, and default"}
	if typeof(raw_def["key"]) != TYPE_STRING and typeof(raw_def["key"]) != TYPE_STRING_NAME:
		return {"ok": false, "error": "dynamic knob key must be a non-empty string"}
	var key := String(raw_def["key"]).strip_edges()
	if key.is_empty():
		return {"ok": false, "error": "dynamic knob key cannot be empty"}
	var ktype := String(raw_def["type"])
	if not SUPPORTED_KNOB_TYPES.has(ktype):
		return {"ok": false, "error": "unsupported dynamic knob type '%s'" % ktype}
	if knobs_by_key.has(key):
		return {"ok": false, "error": "knob already exists: %s" % key}
	var kd := _normalize_knob_def(raw_def)
	kd["key"] = key
	knobs_by_key[key] = kd
	var def_check := validate_value(key, kd.get("default"), true, false)
	if not bool(def_check["ok"]):
		knobs_by_key.erase(key)
		return {"ok": false, "error": "invalid default for dynamic knob '%s': %s" % [key, String(def_check["error"])]}
	knobs_ordered.append(kd)
	var def_val: Variant = def_check["normalized"]
	_values[key] = _deep_copy(def_val)
	_preset_baseline[key] = _deep_copy(def_val)
	_dynamic_keys[key] = true
	return {"ok": true, "error": ""}


## Lane c-config: the menu offers a rule only when something the player meets reads it. Schema `reach`: "live" (the
## walkable world: valley, inn, hamlet, combat, the menu's own history), "chronicle" (the realm's history, which the
## player reads in the Chronicle, the map and the people), "pending" (nothing yet). Hidden (dev/perf) rules are never
## offered. A rule that is not offered keeps its value and still travels with a journey (presets, imported configs).
## Rules registered at run time (register_dynamic_knob) come from the system that reads them, so they are offered.
## With the region on, a rule whose `reach_region` is "live" is offered too (it shapes the country: test_config_region_reach).
func is_offered(key: String) -> bool:
	var kd: Dictionary = knobs_by_key.get(key, {})
	if kd.is_empty():
		return false
	if OutOfPlay.knob_hidden(key):   # read only by a system no player meets (data/ui/out_of_play.json)
		return false
	if not ThemeTown.offers_in(theme_id, "rule:" + key):   # P68: a rule about something the chosen setting has not
		return false
	if _dynamic_keys.has(key):
		return true
	if String(kd.get("tier", "advanced")) == "hidden":
		return false
	for need: Variant in (kd.get("offered_when", {}) as Dictionary):      # acts only beside another choice (rivers: the map that has them)
		if not _same_value(get_value(String(need)), (kd["offered_when"] as Dictionary)[need]):
			return false
	if OutOfPlay.country_knob(key):  # does something only in the wide country
		return region_offered()
	if String(kd.get("reach", "")) in ["live", "chronicle"]:
		return true
	return String(kd.get("reach_region", "")) == "live" and region_offered()


## Equal as a rule means it: 0 and 0.0 are one number, also inside a range.
static func _same_value(a: Variant, b: Variant) -> bool:
	if a is Array and b is Array:
		if (a as Array).size() != (b as Array).size():
			return false
		for i in (a as Array).size():
			if not _same_value(a[i], b[i]):
				return false
		return true
	if (a is int or a is float) and (b is int or b is float):
		return is_equal_approx(float(a), float(b))
	return str(a) == str(b)
## Whether what `key` (or its choice `option`) waits for is set (OutOfPlay.needs: another rule at one of some values).
func needs_met(key: String, option := "") -> bool:
	var when := OutOfPlay.needs(key, option)
	for other: Variant in when:
		if not (when[other] as Array).has(_values.get(String(other))):
			return false
	return true


## The choices New Journey lists for a rule: those of the schema that something reads, and always the one it holds now
## (a world may bring a choice the page does not offer).
func offered_options(kd: Dictionary) -> Array[String]:
	var key := String(kd["key"])
	var held: Variant = _values.get(key)
	var out: Array[String] = []
	for o: String in _allowed_options(kd):
		if not OutOfPlay.option_hidden(key, o) or (held is String and String(held) == o):
			out.append(o)
	return out


## Whether this journey's world has the region (the country round Belorgard), whose rules are then offered too.
func region_offered() -> bool:
	return region_view == 1 if region_view >= 0 else JourneyPlaces.region_on()


## Rules a world card sets that wait for the wide country (schema `reach` pending, `reach_region` live), while it is
## closed: shown with their value and what they wait for, never as a choice.
func waiting_keys() -> Array[String]:
	var out: Array[String] = []
	if region_offered():
		return out
	for kd: Dictionary in knobs_ordered:
		var key := String(kd["key"])
		if is_offered(key) or String(kd.get("reach", "")) != "pending" or String(kd.get("reach_region", "")) != "live":
			continue
		if presets_by_id.values().any(func(p: Dictionary) -> bool: return (p.get("overrides", {}) as Dictionary).has(key)):
			out.append(key)
	return out


## One waiting rule in a player's words: its name, what the chosen world makes of it, what it does.
func waiting_text(key: String) -> String:
	var v: Variant = get_value(key)
	var said := ""
	if v is Dictionary:
		var more: Array = (v as Dictionary).keys().filter(func(b: Variant) -> bool: return float((v as Dictionary)[b]) > 1.0)
		more.sort()
		said = ScreenWords.w("new_game.more_of", {"kinds": ", ".join(more.map(func(b: Variant) -> String: return String(b).replace("_", " ")))}) if not more.is_empty() else ScreenWords.w("new_game.as_usual")
	elif v is String:
		said = option_label(String(v)).to_lower()
	else:
		var usual := float((knobs_by_key[key] as Dictionary).get("default", 0.0))
		said = ScreenWords.w("new_game.as_usual") if is_equal_approx(float(v), usual) else (ScreenWords.w("new_game.more_than_usual") if float(v) > usual else ScreenWords.w("new_game.less_than_usual"))
	return "%s: %s. %s" % [rule_label(key), said, ScreenWords.w(RULE_DOCS[key]) if RULE_DOCS.has(key) else ""]


## Keys of every rule the menu offers, in schema order.
func offered_keys() -> Array[String]:
	var out: Array[String] = []
	for kd: Dictionary in knobs_ordered:
		if is_offered(String(kd["key"])):
			out.append(String(kd["key"]))
	return out


func clone_model() -> M6SchemaConfig:
	var copy: M6SchemaConfig = (get_script() as Script).new()
	copy.schema_version = schema_version
	copy.theme_id = theme_id
	copy.schema_path = schema_path
	copy.presets_dir = presets_dir
	copy.region_view = region_view
	copy.groups_ordered = groups_ordered.duplicate(true)
	copy.groups_by_id = groups_by_id.duplicate(true)
	copy.tiers_meta = tiers_meta.duplicate(true)
	copy.knobs_ordered = knobs_ordered.duplicate(true)
	copy.knobs_by_key = {}
	for kd: Dictionary in copy.knobs_ordered:
		copy.knobs_by_key[String(kd["key"])] = kd
	copy.rules = rules.duplicate(true)
	copy.derived_docs = derived_docs.duplicate(true)
	copy.requested_aliases = requested_aliases.duplicate(true)
	copy.biome_ids = biome_ids.duplicate()
	copy.biomes_by_id = biomes_by_id.duplicate(true)
	copy.presets_by_id = presets_by_id.duplicate(true)
	copy.preset_order = preset_order.duplicate()
	copy.pack_presets = pack_presets.duplicate()
	copy.refused_presets = refused_presets.duplicate(true)
	copy.active_preset_id = active_preset_id
	copy.active_seed = active_seed
	copy._values = _values.duplicate(true)
	copy._preset_baseline = _preset_baseline.duplicate(true)
	copy._user_overrides = _user_overrides.duplicate(true)
	copy._dynamic_keys = _dynamic_keys.duplicate(true)
	return copy


func get_preset(preset_id: String) -> Dictionary:
	return (presets_by_id.get(preset_id, {}) as Dictionary).duplicate(true)


func get_preset_path(preset_id := "") -> String:
	var pid := preset_id if not preset_id.is_empty() else active_preset_id
	if presets_by_id.has(pid):
		return String((presets_by_id[pid] as Dictionary).get("path", DataRoot.preset_path(pid)))
	return DataRoot.preset_path(pid)


func apply_preset(preset_id: String) -> Dictionary:
	if not presets_by_id.has(preset_id):
		return {"ok": false, "error": "unknown preset '%s'" % preset_id}

	# Build inheritance chain (root -> leaf), guarding against cycles / depth > 4.
	var chain: Array[Dictionary] = []
	var seen := {}
	var cur := preset_id
	while not cur.is_empty():
		if seen.has(cur):
			return {"ok": false, "error": "preset inheritance cycle at '%s'" % cur}
		if chain.size() >= 4:
			return {"ok": false, "error": "preset inheritance deeper than 4"}
		if not presets_by_id.has(cur):
			return {"ok": false, "error": "preset '%s' inherits unknown preset '%s'" % [preset_id, cur]}
		seen[cur] = true
		var p: Dictionary = presets_by_id[cur]
		chain.append(p)
		var inh: Variant = p.get("inherits", null)
		cur = String(inh) if inh != null and not String(inh).is_empty() else ""

	# Reset to schema defaults first.
	var next_vals := {}
	for kd: Dictionary in knobs_ordered:
		var key := String(kd["key"])
		next_vals[key] = _deep_copy_typed(kd, _menu_default(kd))

	# Apply root -> leaf overrides.
	for i in range(chain.size() - 1, -1, -1):
		var ov: Variant = chain[i].get("overrides", {})
		if not (ov is Dictionary):
			return {"ok": false, "error": "preset overrides must be object"}
		for k_raw in (ov as Dictionary).keys():
			var k := String(k_raw)
			var val_res := validate_value(k, (ov as Dictionary)[k_raw], true, true)
			if not bool(val_res["ok"]):
				return val_res
			next_vals[k] = val_res["normalized"]

	# Sync UI macro slider (`politics.realm_structure`) to match preset's `politics.max_realm_share`.
	if next_vals.has("politics.realm_structure") and next_vals.has("politics.max_realm_share"):
		next_vals["politics.realm_structure"] = clampf(float(next_vals["politics.max_realm_share"]), 0.0, 1.0)

	active_preset_id = preset_id
	_values = next_vals
	_preset_baseline = next_vals.duplicate(true)
	_user_overrides.clear()
	_last_forecast = {}                # it was of the realm chosen before
	return {"ok": true, "error": "", "preset": preset_id}


## The value a rule starts at in the menu when no preset sets it: the schema default, except history.epoch_years,
## which starts at the years a journey really opens on (JourneyKnobs.DEFAULT_PROLOGUE_YEARS) so the row shows what the
## player gets. The schema default (100) is left alone: the Chronicle's knob hash is built from it, and an untouched
## journey hands the Chronicle no epoch_years either way (lane c-config).
static func _menu_default(kd: Dictionary) -> Variant:
	if String(kd.get("key", "")) == "history.epoch_years":
		return _JourneyKnobs.DEFAULT_PROLOGUE_YEARS
	if String(kd.get("key", "")) == "camera.default":
		return CAMERA_MENU_DEFAULT
	if String(kd.get("key", "")) == "content.gore":
		return gore_now
	if CHRONICLE_MENU_DEFAULTS.has(String(kd.get("key", ""))):
		return CHRONICLE_MENU_DEFAULTS[String(kd.get("key", ""))]
	return kd.get("default")


## camera.default starts at the view a journey that leaves the row alone really opens in (Settings > Camera View's own
## default, over the shoulder): the schema row says first person, which the menu never hands the valley untouched.
const CAMERA_MENU_DEFAULT := "third_person"

## content.gore starts at the player's own setting (gameplay.gore), which a journey that leaves the row alone keeps: the
## schema's `low` is what a text or a place without a player goes by.
static var gore_now := "full"


## The player's setting, now: an untouched row follows it.
func note_gore(now: String) -> void:
	gore_now = now
	if _values.has("content.gore") and not _user_overrides.has("content.gore"):
		_values["content.gore"] = now
		_preset_baseline["content.gore"] = now


## Rules a New Journey starts at a value other than the schema's, and hands the Chronicle even untouched (the schema
## default stays as it is so the Chronicle's goldens and knob hash keep their meaning). politics.model = living keeps
## every world alive on any map, and economy.model = living keeps its markets moving (docs/VISION.md section 4 and
## P8, docs/WORLD_VITALITY.md).
const CHRONICLE_MENU_DEFAULTS := {"politics.model": "living", "economy.model": "living"}


func reset_overrides() -> void:
	_values = _preset_baseline.duplicate(true)
	_user_overrides.clear()


func get_value(key: String) -> Variant:
	if _values.has(key):
		return _deep_copy(_values[key])
	return null


func get_knob_def(key: String) -> Dictionary:
	return (knobs_by_key.get(key, {}) as Dictionary)


func get_override_diff() -> Dictionary:
	var out := {}
	var keys := _user_overrides.keys()
	keys.sort()
	for k in keys:
		var ks := String(k)
		out[ks] = {
			"baseline": _deep_copy(_preset_baseline.get(ks)),
			"current": _deep_copy(_user_overrides[ks]),
			"experimental": is_experimental(ks),
		}
	return out


func override_count() -> int:
	return _user_overrides.size()


func get_user_overrides() -> Dictionary:
	return _user_overrides.duplicate(true)


## Cross-validates active non-dynamic overrides through canonical `GameSession.validate_config_overrides(...)`.
func validate_overrides_with_session(session: GameSession = null, overrides_override: Variant = null) -> Dictionary:
	var sess: GameSession = session
	if sess == null:
		if _validator_session == null:
			_validator_session = GameSession.new(active_seed, "", false)
		sess = _validator_session
	var source: Dictionary = overrides_override if (overrides_override is Dictionary) else _user_overrides
	var filtered := {}
	for k in source.keys():
		var ks := String(k)
		if _dynamic_keys.has(ks):
			continue
		if knobs_by_key.has(ks) and String((knobs_by_key[ks] as Dictionary).get("type", "")) == "macro":
			continue
		filtered[ks] = _deep_copy(source[k])
	return sess.validate_config_overrides(filtered, schema_path)


## Strict validation matching Chronicle C++ `knobs.cpp` + `GameSession.validate_config_overrides`.
func validate_value(key: String, raw_value: Variant, from_json := false, from_preset := false) -> Dictionary:
	if not knobs_by_key.has(key):
		if requested_aliases.has(key):
			return {
				"ok": false,
				"error": ScreenWords.w("new_game.unknown_knob_alias_for_not_a", {"key": key, "requested_aliases": String(requested_aliases[key])}),
			}
		return {"ok": false, "error": "unknown knob '%s' (not in schema)" % key}

	var kd: Dictionary = knobs_by_key[key]
	var ktype := String(kd["type"])
	var rng: Array = kd.get("range", [])

	match ktype:
		"bool":
			if typeof(raw_value) != TYPE_BOOL:
				return {"ok": false, "error": "invalid value for '%s' (expected bool)" % key}
			return {"ok": true, "error": "", "normalized": bool(raw_value)}

		"int":
			var iv_res := _coerce_int(raw_value, from_json)
			if not bool(iv_res["ok"]):
				return {"ok": false, "error": "invalid value for '%s' (expected int)" % key}
			var iv: int = int(iv_res["value"])
			if rng.size() == 2 and (iv < int(rng[0]) or iv > int(rng[1])):
				return {"ok": false, "error": "value %d out of range for '%s' [%d, %d]" % [iv, key, int(rng[0]), int(rng[1])]}
			if kd.has("divides"):
				var dv := int(kd["divides"])
				if iv <= 0 or (dv % iv) != 0:
					return {"ok": false, "error": "invalid value %d for '%s' (must divide %d)" % [iv, key, dv]}
			if kd.has("multiple_of"):
				var mv := int(kd["multiple_of"])
				if mv > 0 and (iv % mv) != 0:
					return {"ok": false, "error": "invalid value %d for '%s' (must be multiple of %d)" % [iv, key, mv]}
			return {"ok": true, "error": "", "normalized": iv}

		"macro":
			if from_preset:
				return {"ok": false, "error": "preset cannot set macro knob '%s'" % key}
			var mv_res := _coerce_float(raw_value)
			if not bool(mv_res["ok"]):
				return {"ok": false, "error": "invalid value for '%s' (expected number)" % key}
			var fv: float = float(mv_res["value"])
			if rng.size() == 2 and (fv < float(rng[0]) or fv > float(rng[1])):
				return {"ok": false, "error": "value %s out of range for '%s' [%s, %s]" % [str(fv), key, str(rng[0]), str(rng[1])]}
			return {"ok": true, "error": "", "normalized": fv}

		"float":
			var fv_res := _coerce_float(raw_value)
			if not bool(fv_res["ok"]):
				return {"ok": false, "error": "invalid value for '%s' (expected number)" % key}
			var fv: float = float(fv_res["value"])
			if is_nan(fv) or is_inf(fv):
				return {"ok": false, "error": "non-finite float for '%s'" % key}
			if rng.size() == 2 and (fv < float(rng[0]) or fv > float(rng[1])):
				return {"ok": false, "error": "value %s out of range for '%s' [%s, %s]" % [str(fv), key, str(rng[0]), str(rng[1])]}
			return {"ok": true, "error": "", "normalized": fv}

		"enum":
			if typeof(raw_value) != TYPE_STRING and typeof(raw_value) != TYPE_STRING_NAME:
				return {"ok": false, "error": "invalid value for '%s' (expected enum string)" % key}
			var sv := String(raw_value)
			var allowed: Array = _allowed_options(kd)
			if not allowed.has(sv):
				return {"ok": false, "error": "invalid or unavailable option '%s' for '%s'" % [sv, key]}
			return {"ok": true, "error": "", "normalized": sv}

		"set":
			if not (raw_value is Array):
				return {"ok": false, "error": "invalid value for '%s' (expected option list)" % key}
			var allowed: Array = _allowed_options(kd)
			var out_arr: Array[String] = []
			var seen := {}
			for elem in (raw_value as Array):
				if typeof(elem) != TYPE_STRING and typeof(elem) != TYPE_STRING_NAME:
					return {"ok": false, "error": "non-string option in '%s'" % key}
				var es := String(elem)
				if not allowed.has(es):
					return {"ok": false, "error": "invalid or unavailable option '%s' for '%s'" % [es, key]}
				if seen.has(es):
					return {"ok": false, "error": "duplicate option '%s' for '%s'" % [es, key]}
				seen[es] = true
				out_arr.append(es)
			return {"ok": true, "error": "", "normalized": out_arr}

		"int_range":
			if not (raw_value is Array) or (raw_value as Array).size() != 2:
				return {"ok": false, "error": "invalid int_range for '%s' (expected [min, max])" % key}
			var arr: Array = raw_value
			var a_res := _coerce_int(arr[0], from_json)
			var b_res := _coerce_int(arr[1], from_json)
			if not bool(a_res["ok"]) or not bool(b_res["ok"]):
				return {"ok": false, "error": "invalid int_range endpoint for '%s'" % key}
			var a: int = int(a_res["value"])
			var b: int = int(b_res["value"])
			if a > b:
				return {"ok": false, "error": "invalid int_range for '%s' (min %d > max %d)" % [key, a, b]}
			if rng.size() == 2 and (a < int(rng[0]) or b > int(rng[1])):
				return {"ok": false, "error": "int_range [%d, %d] out of range for '%s' [%d, %d]" % [a, b, key, int(rng[0]), int(rng[1])]}
			var norm_r: Array[int] = [a, b]
			return {"ok": true, "error": "", "normalized": norm_r}

		"weights":
			if not (raw_value is Dictionary):
				return {"ok": false, "error": "invalid value for '%s' (expected weights dict)" % key}
			var dom: Variant = kd.get("domain", [])
			var use_biomes := (typeof(dom) == TYPE_STRING and String(dom) == "biome_registry")
			var dom_arr: Array = dom if dom is Array else []
			var norm_w := {}
			for wk_raw in (raw_value as Dictionary).keys():
				var wk := String(wk_raw)
				var ok_k := biome_ids.has(wk) if use_biomes else dom_arr.has(wk)
				if not ok_k:
					return {"ok": false, "error": "invalid weight key '%s' for '%s'" % [wk, key]}
				var wv_res := _coerce_float((raw_value as Dictionary)[wk_raw])
				if not bool(wv_res["ok"]):
					return {"ok": false, "error": "invalid weight value for '%s.%s'" % [key, wk]}
				var wv := float(wv_res["value"])
				if rng.size() == 2 and (wv < float(rng[0]) or wv > float(rng[1])):
					return {"ok": false, "error": "weight %s out of range for '%s.%s'" % [str(wv), key, wk]}
				norm_w[wk] = wv
			return {"ok": true, "error": "", "normalized": norm_w}

		"biome_set":
			if (typeof(raw_value) == TYPE_STRING or typeof(raw_value) == TYPE_STRING_NAME) and String(raw_value) == "all":
				return {"ok": true, "error": "", "normalized": "all"}
			if not (raw_value is Array):
				return {"ok": false, "error": "invalid biome_set for '%s' (expected 'all' or biome array)" % key}
			var out_b: Array[String] = []
			var seen_b := {}
			for elem in (raw_value as Array):
				if typeof(elem) != TYPE_STRING and typeof(elem) != TYPE_STRING_NAME:
					return {"ok": false, "error": "non-string biome in '%s'" % key}
				var bs := String(elem)
				if not biome_ids.has(bs):
					return {"ok": false, "error": "invalid biome '%s' for '%s'" % [bs, key]}
				if not seen_b.has(bs):
					seen_b[bs] = true
					out_b.append(bs)
			return {"ok": true, "error": "", "normalized": out_b}

		"seed":
			if typeof(raw_value) != TYPE_STRING and typeof(raw_value) != TYPE_STRING_NAME:
				return {"ok": false, "error": "invalid seed for '%s' (expected string)" % key}
			var s_str := String(raw_value)
			if not _is_valid_seed_str(s_str):
				return {"ok": false, "error": "invalid seed string '%s' for '%s'" % [s_str, key]}
			return {"ok": true, "error": "", "normalized": s_str}

		_:
			return {"ok": false, "error": "unsupported knob type '%s' for '%s'" % [ktype, key]}


func set_knob(key: String, raw_value: Variant, from_json := false) -> Dictionary:
	var vr := validate_value(key, raw_value, from_json, false)
	if not bool(vr["ok"]):
		return vr
	var kd: Dictionary = knobs_by_key[key]
	var norm: Variant = vr["normalized"]
	_values[key] = _deep_copy(norm)

	# Macro slider writes concrete target knobs and does not enter Chronicle overrides directly.
	if String(kd["type"]) == "macro":
		var written: Array[String] = []
		var chosen_stop: Dictionary = {}
		var best_at := -1e9
		for st in kd.get("writes", []):
			if st is Dictionary:
				var at_val := float(st.get("at", 0.0))
				if at_val <= float(norm) + 1e-6 and at_val >= best_at:
					best_at = at_val
					chosen_stop = st
		if chosen_stop.has("set") and chosen_stop["set"] is Dictionary:
			for tk in (chosen_stop["set"] as Dictionary).keys():
				var tks := String(tk)
				var r := set_knob(tks, (chosen_stop["set"] as Dictionary)[tk], true)
				if bool(r["ok"]):
					written.append(tks)
		return {
			"ok": true,
			"error": "",
			"key": key,
			"value": norm,
			"experimental": is_experimental(key),
			"macro_written": written,
		}

	if _values_equal(_values[key], _preset_baseline.get(key)):
		_user_overrides.erase(key)
	else:
		_user_overrides[key] = _deep_copy(_values[key])

	return {
		"ok": true,
		"error": "",
		"key": key,
		"value": _deep_copy(_values[key]),
		"experimental": is_experimental(key),
	}


## True when a knob's current value lies outside `supported_range` (or `world.size="custom"` with experimental `size_km`).
func is_experimental(key: String) -> bool:
	if not knobs_by_key.has(key) or not _values.has(key):
		return false
	var kd: Dictionary = knobs_by_key[key]
	var val: Variant = _values[key]
	if kd.has("supported_range"):
		var sr: Array = kd["supported_range"]
		if sr.size() == 2:
			var slo := float(sr[0])
			var shi := float(sr[1])
			var ktype := String(kd["type"])
			if ktype == "int" or ktype == "float" or ktype == "macro":
				var fv := float(val)
				if fv < slo - 1e-9 or fv > shi + 1e-9:
					return true
			elif ktype == "int_range" and val is Array and (val as Array).size() == 2:
				if float((val as Array)[0]) < slo - 1e-9 or float((val as Array)[1]) > shi + 1e-9:
					return true
	if key == "world.size" and String(val) == "custom" and is_experimental("world.size_km"):
		return true
	return false


func get_experimental_knobs() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for kd: Dictionary in knobs_ordered:
		var key := String(kd["key"])
		if is_experimental(key):
			out.append({
				"key": key,
				"value": _deep_copy(_values[key]),
				"supported_range": kd.get("supported_range", []),
				"range": kd.get("range", []),
			})
	return out


## Builds the `sets` Dictionary (`knob_key -> JSON string`) consumed by `Chronicle.create_with(...)`.
func build_chronicle_sets(extra_sets := {}) -> Dictionary:
	var sets := {}
	var keys := _user_overrides.keys()
	keys.sort()
	for k in keys:
		var ks := String(k)
		if _dynamic_keys.has(ks):
			continue
		if knobs_by_key.has(ks) and String((knobs_by_key[ks] as Dictionary)["type"]) == "macro":
			continue
		sets[ks] = _to_chronicle_json_value(ks, _user_overrides[ks])
	for mk: String in CHRONICLE_MENU_DEFAULTS.keys():
		if not sets.has(mk) and knobs_by_key.has(mk) and _values.has(mk) \
				and not _values_equal(_values[mk], (knobs_by_key[mk] as Dictionary).get("default")):
			sets[mk] = _to_chronicle_json_value(mk, _values[mk])
	for ek in extra_sets.keys():
		var eks := String(ek)
		var ev: Variant = extra_sets[ek]
		if typeof(ev) == TYPE_STRING and knobs_by_key.has(eks):
			var kt := String((knobs_by_key[eks] as Dictionary)["type"])
			if kt != "enum" and kt != "seed" and kt != "biome_set":
				sets[eks] = String(ev)
			else:
				sets[eks] = _to_chronicle_json_value(eks, ev)
		else:
			sets[eks] = _to_chronicle_json_value(eks, ev)
	return sets


## Runs REAL live Forecast Validation via `GameSession.validate_config_overrides` + `Chronicle.create_with(...)` + `Chronicle.get_rule_report()`.
func run_forecast(seed := -1, preview_years := 0, extra_sets := {}) -> Dictionary:
	var use_seed := seed if seed >= 0 else active_seed
	var exp_knobs := get_experimental_knobs()
	if use_seed < 0:
		return {
			"ok": false,
			"status": "invalid_input",
			"error": ScreenWords.w("new_game.seed_must_be_non_negative_got", {"use_seed": int(use_seed)}),
			"hits": [],
			"derived": {},
			"counts": {"error": 1, "warn": 0, "adjust": 0, "info": 0},
			"experimental": exp_knobs,
			"raw_report": "",
		}
	if preview_years < 0 or preview_years > MAX_PREVIEW_YEARS:
		return {
			"ok": false,
			"status": "invalid_input",
			"error": "preview_years %d out of range [0, %d]" % [preview_years, MAX_PREVIEW_YEARS],
			"hits": [],
			"derived": {},
			"counts": {"error": 1, "warn": 0, "adjust": 0, "info": 0},
			"experimental": exp_knobs,
			"raw_report": "",
		}
	if not ClassDB.class_exists("Chronicle"):
		return {
			"ok": false,
			"status": "no_dll",
			"error": "Chronicle GDExtension class not registered",
			"hits": [],
			"derived": {},
			"counts": {"error": 1, "warn": 0, "adjust": 0, "info": 0},
			"experimental": exp_knobs,
			"raw_report": "",
		}

	var session_val := validate_overrides_with_session()
	if not bool(session_val.get("ok", false)) and extra_sets.is_empty():
		var serr := "; ".join(session_val.get("errors", []))
		return {
			"ok": false,
			"status": "rejected",
			"preset": active_preset_id,
			"seed": use_seed,
			"error": serr,
			"raw_report": "",
			"hits": [],
			"derived": {},
			"counts": {"error": (session_val.get("errors", []) as Array).size(), "warn": 0, "adjust": 0, "info": 0},
			"experimental": exp_knobs,
			"sets_sent": {},
			"preview": {},
			"initial_hash": "",
			"session_validation": session_val,
		}

	var ch: Object = ClassDB.instantiate("Chronicle")
	ch.set_threads(4)
	var sets := build_chronicle_sets(extra_sets)
	var ppath := get_preset_path(active_preset_id)
	var tell := CultureRegistry.told(active_preset_id, sets, schema_path)
	var created: bool = bool(ch.create_with(ppath, use_seed, String(tell["schema"]), tell["sets"]))
	var err := String(ch.get_error())
	var raw_report := String(ch.get_rule_report())
	var parsed := _with_country_lands(parse_rule_report(raw_report))

	var preview := {}
	if created and preview_years > 0:
		ch.run_years(preview_years)
		var summ: Dictionary = ch.get_summary()
		var famines := 0
		for st: Dictionary in ch.get_settlements():
			if bool(st.get("famine", false)):
				famines += 1
		var major_evs: Array = ch.events_since(0, 0.45, true)
		preview = {
			"years": preview_years,
			"state_hash": String(ch.state_hash()),
			"realms": int(summ.get("realms", 0)),
			"settlements": int(summ.get("settlements", 0)),
			"population": int(summ.get("population", 0)),
			"events": int(summ.get("events", 0)),
			"major_events": major_evs.size(),
			"famine_settlements": famines,
		}

	var counts: Dictionary = parsed["counts"]
	var status := "healthy"
	if not created:
		status = "rejected"
	elif int(counts["adjust"]) > 0:
		status = "adjusted"
	elif int(counts["warn"]) > 0 or not exp_knobs.is_empty():
		status = "warnings"
	elif not preview.is_empty() and int(preview.get("major_events", 0)) < 3:
		status = "stagnant"

	var result := {
		"ok": created,
		"status": status,
		"preset": active_preset_id,
		"seed": use_seed,
		"error": err,
		"raw_report": raw_report,
		"hits": parsed["hits"],
		"derived": parsed["derived"],
		"counts": counts,
		"experimental": exp_knobs,
		"sets_sent": sets,
		"preview": preview,
		"initial_hash": String(ch.state_hash()) if created else "",
		"session_validation": session_val,
	}
	_last_forecast = result
	return result


## A rule report the forecast's own run brought (JourneyForecast), in run_forecast's form.
func weighed(ok: bool, report: String) -> Dictionary:
	var parsed := _with_country_lands(parse_rule_report(report))
	var counts: Dictionary = parsed["counts"]
	var exp_knobs := get_experimental_knobs()
	var status := "rejected" if not ok else "adjusted" if int(counts["adjust"]) > 0 else "warnings" if int(counts["warn"]) > 0 or not exp_knobs.is_empty() else "healthy"
	_last_forecast = {"ok": ok, "status": status, "preset": active_preset_id, "seed": active_seed, "error": "", "raw_report": report,
		"hits": parsed["hits"], "derived": parsed["derived"], "counts": counts, "experimental": exp_knobs, "preview": {}}
	return _last_forecast


func get_last_forecast() -> Dictionary:
	return _last_forecast


## How long it takes to walk across the country these rules lay, in minutes of an hour's walk (4 km); 0 with the country
## off: the realm's map is not walked then. (region_rules.json `size`, as RegionPlanner reads it.)
func walk_minutes() -> int:
	var rs: Variant = DataRoot.load_json("world/region_rules.json") if DataRoot.country_on() else null
	if not (rs is Dictionary):
		return 0
	var size: Dictionary = (rs as Dictionary)["size"]
	var km := float((get_knob_def("world.size").get("values", {}) as Dictionary).get(String(get_value("world.size")), get_value("world.size_km")))
	return roundi(clampf(float(size["base_m"]) + float(size["per_km_m"]) * km, float(size["min_m"]), float(size["max_m"])) / 4000.0 * 60.0)


## The Chronicle counts the lands it knows; the country's own three it does not (DataRoot.country_registry), the walked land does.
func _with_country_lands(parsed: Dictionary) -> Dictionary:
	var der: Dictionary = parsed["derived"]
	if DataRoot.country_on() and der.has("$biomes.enabled_surface_count"):
		der["$biomes.enabled_surface_count"] = float(LandRows.count(get_value("biomes.enabled"), biomes_by_id))
	return parsed


static func parse_rule_report(raw: String) -> Dictionary:
	var hits: Array[Dictionary] = []
	var derived := {}
	var counts := {"error": 0, "warn": 0, "adjust": 0, "info": 0}

	var re_rule := RegEx.new()
	re_rule.compile("^rule\\s+(\\S+)\\s+\\[(\\w+)\\]\\s+(.*)$")
	var re_derived := RegEx.new()
	re_derived.compile("^derived\\s+(\\$\\S+)\\s*=\\s*(.+)$")
	var re_sum := RegEx.new()
	re_sum.compile("^rules:\\s+(\\d+)\\s+error,\\s+(\\d+)\\s+warn,\\s+(\\d+)\\s+adjust,\\s+(\\d+)\\s+info$")

	for raw_line: String in raw.split("\n"):
		var line := raw_line.strip_edges()
		if line.is_empty():
			continue
		var rm := re_rule.search(line)
		if rm != null:
			var rest := rm.get_string(3)
			var msg := rest
			var action := ""
			var brace := rest.rfind("  {")
			if brace >= 0 and rest.ends_with("}"):
				msg = rest.substr(0, brace).strip_edges()
				action = rest.substr(brace + 3, rest.length() - brace - 4).strip_edges()
			var sev := rm.get_string(2)
			hits.append({
				"id": rm.get_string(1),
				"severity": sev,
				"message": msg,
				"action": action,
			})
			continue
		var dm := re_derived.search(line)
		if dm != null:
			derived[dm.get_string(1)] = dm.get_string(2).strip_edges()
			continue
		var sm := re_sum.search(line)
		if sm != null:
			counts["error"] = sm.get_string(1).to_int()
			counts["warn"] = sm.get_string(2).to_int()
			counts["adjust"] = sm.get_string(3).to_int()
			counts["info"] = sm.get_string(4).to_int()
	return {"hits": hits, "derived": derived, "counts": counts}


## Canonical JSON export of active preset + seed + sparse overrides (round-trip safe).
func export_custom_config(label := "Custom World", seed_val := -1) -> String:
	var use_seed := seed_val if seed_val >= 0 else active_seed
	var keys := _user_overrides.keys()
	keys.sort()
	var ov_ordered := {}
	for k in keys:
		var ks := String(k)
		if knobs_by_key.has(ks) and String((knobs_by_key[ks] as Dictionary)["type"]) == "macro":
			continue
		ov_ordered[ks] = _deep_copy(_user_overrides[ks])
	var payload := {
		"format": "realm-config",
		"schema_version": schema_version,
		"label": label,
		"preset": active_preset_id,
		"seed": use_seed,
		"overrides": ov_ordered,
	}
	return JSON.stringify(payload, "  ", true) + "\n"


## Atomic transactional import of custom config JSON (rejects malformed/invalid data with 0 mutation & 0 errors).
func import_custom_config(json_text: String) -> Dictionary:
	if json_text.strip_edges().is_empty():
		return {"ok": false, "error": "empty config JSON"}
	var parser := JSON.new()
	var perr := parser.parse(json_text)
	if perr != OK:
		return {"ok": false, "error": "malformed JSON at line %d: %s" % [parser.get_error_line(), parser.get_error_message()]}
	var data: Variant = parser.data
	if not (data is Dictionary):
		return {"ok": false, "error": "config root must be a JSON object"}
	var root: Dictionary = data
	if String(root.get("format", "")) != "realm-config":
		return {"ok": false, "error": "unexpected config format '%s' (expected 'realm-config')" % String(root.get("format", ""))}
	if root.has("schema_version"):
		var sv_check := _coerce_int(root["schema_version"], true)
		if not bool(sv_check["ok"]) or (schema_version > 0 and int(sv_check["value"]) != schema_version):
			return {"ok": false, "error": "incompatible schema_version '%s' (expected %d)" % [str(root["schema_version"]), schema_version]}
	var pid := String(root.get("preset", ""))
	if not presets_by_id.has(pid):
		return {"ok": false, "error": "unknown preset '%s'" % pid}
	var seed_raw: Variant = root.get("seed", 1)
	var seed_check := _coerce_int(seed_raw, true)
	if not bool(seed_check["ok"]) or int(seed_check["value"]) < 0:
		return {"ok": false, "error": "invalid seed in config JSON"}
	var ov_raw: Variant = root.get("overrides", {})
	if not (ov_raw is Dictionary):
		return {"ok": false, "error": "overrides must be a JSON object"}

	# Validate EVERY override first before mutating state.
	var validated := {}
	for k_raw in (ov_raw as Dictionary).keys():
		var k := String(k_raw)
		var vr := validate_value(k, (ov_raw as Dictionary)[k_raw], true, true)
		if not bool(vr["ok"]):
			return {"ok": false, "error": "override error: %s" % String(vr["error"])}
		validated[k] = vr["normalized"]

	# Cross-check non-dynamic overrides with canonical GameSession.validate_config_overrides
	var sess_check := validate_overrides_with_session(null, validated)
	if not bool(sess_check.get("ok", false)):
		return {"ok": false, "error": "session override validation failed: %s" % "; ".join(sess_check.get("errors", []))}

	var pres := apply_preset(pid)
	if not bool(pres["ok"]):
		return pres
	active_seed = int(seed_check["value"])
	var keys := validated.keys()
	keys.sort()
	for k in keys:
		set_knob(String(k), validated[k], false)

	return {
		"ok": true,
		"error": "",
		"preset": active_preset_id,
		"seed": active_seed,
		"override_count": _user_overrides.size(),
	}


# ------------------------------------------------------------------ Schema-Generated Dynamic UI
## Dynamically builds the complete New Game UI widget tree directly from `knobs_ordered` (0 hardcoded knob lists).
## Every knob in `schema.json` gets a real widget entry in `widget_registry[key]` (100% coverage), styled
## cleanly in the neutral leather-and-brass palette (`docs/UI_STYLE.md`).
func build_ui(parent: Control, opts := {}) -> Dictionary:
	var show_tier := String(opts.get("default_tier", "basic"))
	var max_visible_rows := int(opts.get("max_visible_rows", 0))
	var highlight_keys: Array = opts.get("highlight_keys", [])
	var compact_mode := bool(opts.get("compact", false))
	var hide_presets := bool(opts.get("hide_presets", false))
	text_scale = clampf(float(opts.get("text_scale", 1.0)), 0.75, 1.75)

	var root_box := VBoxContainer.new()
	root_box.name = "SchemaNewGamePanel"
	root_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_theme_constant_override(&"separation", 6 if compact_mode else 8)
	parent.add_child(root_box)

	# 1. Header strip: Title + Override diff counter + Experimental counter + Reset
	var hdr := _styled_panel(Color("#1a1410"), Color("#6e5a3b"), 10)
	root_box.add_child(hdr)
	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override(&"separation", 8)
	hdr.add_child(hdr_row)

	var title_vb := VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.add_theme_constant_override(&"separation", 2)
	hdr_row.add_child(title_vb)
	var title_lbl := _make_label(ScreenWords.w("new_game.the_rules_this_realm_grows_from"), 16 if compact_mode else 18, Color("#ece4d4"))
	title_vb.add_child(title_lbl)
	var pitch_lbl := _make_label("", 14, Color("#c7bca7"), true)
	title_vb.add_child(pitch_lbl)

	var diff_badge_pack := _make_badge(ScreenWords.w("new_game.nothing_changed"), Color("#2e241b"), Color("#ece4d4"))
	hdr_row.add_child(diff_badge_pack["panel"])
	var exp_badge_pack := _make_badge("", Color("#2a221c"), Color("#e8c9a0"))
	(exp_badge_pack["panel"] as Control).visible = false
	(exp_badge_pack["panel"] as Control).tooltip_text = ScreenWords.w("new_game.rules_set_outside_the_range_the")
	hdr_row.add_child(exp_badge_pack["panel"])
	var reset_btn := Button.new()
	reset_btn.text = ScreenWords.w("new_game.undo_changes")
	reset_btn.tooltip_text = ScreenWords.w("new_game.put_every_rule_back_to_what")
	reset_btn.custom_minimum_size = Vector2(64, 28)
	hdr_row.add_child(reset_btn)

	# 2. 6-Preset Selector Grid
	var preset_grid := GridContainer.new()
	preset_grid.columns = 3
	preset_grid.visible = not hide_presets
	preset_grid.add_theme_constant_override(&"h_separation", 6)
	preset_grid.add_theme_constant_override(&"v_separation", 5)
	root_box.add_child(preset_grid)
	var preset_buttons := {}
	for pid: String in preset_order:
		var pd: Dictionary = presets_by_id[pid]
		var btn := Button.new()
		btn.name = "Preset_" + pid
		btn.text = preset_label(pd, pid)
		btn.tooltip_text = preset_pitch(pd, pid)
		btn.toggle_mode = true
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override(&"font_size", 14)
		preset_grid.add_child(btn)
		preset_buttons[pid] = btn

	# 3. Filter Toolbar: Tier pills + Group OptionButton + Search LineEdit + Count
	var filter_row := (load("res://ui/kit/word_row.gd") as GDScript).new() as Container
	filter_row.set(&"separation", 6)
	root_box.add_child(filter_row)

	var basic_count := 0
	var offered_count := 0
	for kd_b: Dictionary in knobs_ordered:
		if not is_offered(String(kd_b["key"])):
			continue
		offered_count += 1
		if String(kd_b.get("tier", "")) == "basic":
			basic_count += 1
	var tier_opt := OptionButton.new()
	(load("res://polish/pad_controls.gd") as GDScript).call(&"wire_option", tier_opt)   # B9: d-pad steps it
	tier_opt.name = "TierFilter"
	for t_lbl: String in [ScreenWords.w("new_game.common_rules", {"basic_count": int(basic_count)}), ScreenWords.w("new_game.finer_rules"), ScreenWords.w("new_game.every_rule", {"offered_count": int(offered_count)}), ScreenWords.w("new_game.changed_by_you"), ScreenWords.w("new_game.outside_tried_range")]:
		tier_opt.add_item(t_lbl)
	tier_opt.tooltip_text = ScreenWords.w("new_game.which_rules_to_list")
	tier_opt.add_theme_font_size_override(&"font_size", 14)
	filter_row.add_child(tier_opt)

	var group_opt := OptionButton.new()
	(load("res://polish/pad_controls.gd") as GDScript).call(&"wire_option", group_opt)   # B9: d-pad steps it
	group_opt.name = "GroupFilter"
	group_opt.add_item(ScreenWords.w("new_game.every_subject"))
	group_opt.set_item_metadata(0, "")
	for gi in groups_ordered.size():
		var gd: Dictionary = groups_ordered[gi]
		group_opt.add_item(subject_label(String(gd["id"])))
		group_opt.set_item_metadata(gi + 1, String(gd["id"]))
	group_opt.tooltip_text = ScreenWords.w("new_game.show_one_subject_only")
	group_opt.add_theme_font_size_override(&"font_size", 14)
	filter_row.add_child(group_opt)

	var search_edit := LineEdit.new()
	search_edit.name = "KnobSearch"
	search_edit.placeholder_text = ScreenWords.w("new_game.search_the_rules")
	search_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search_edit.add_theme_font_size_override(&"font_size", 14)
	filter_row.add_child(search_edit)

	var count_lbl := _make_label("", 14, Color("#c7bca7"))
	filter_row.add_child(count_lbl)

	# Expert toggle: the data keys and types are for people who edit the rule files; off unless asked for.
	var expert_cb := CheckBox.new()
	expert_cb.name = "ExpertKeysToggle"
	expert_cb.text = ScreenWords.w("new_game.expert_show_rule_keys")
	expert_cb.tooltip_text = ScreenWords.w("new_game.show_each_rules_key_and_type_as")
	expert_cb.add_theme_font_size_override(&"font_size", 14)
	expert_cb.button_pressed = bool(opts.get("expert_keys", false))
	filter_row.add_child(expert_cb)

	# 4. Scrollable Schema Knob List (100% of knobs in `knobs_ordered` rendered dynamically!)
	var scroll := ScrollContainer.new()
	scroll.name = "KnobScroll"
	scroll.custom_minimum_size.y = 170.0 * maxf(1.0, text_scale)     # some rules stay in view on a low screen; the page around it scrolls
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_box.add_child(scroll)

	var list_vb := VBoxContainer.new()
	list_vb.name = "KnobList"
	list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_vb.add_theme_constant_override(&"separation", 5)
	scroll.add_child(list_vb)

	var widget_registry := {}
	var state_box := {"syncing": false, "tier_mode": show_tier, "group_filter": "", "search": "", "expert": bool(opts.get("expert_keys", false))}

	# 5. Live Forecast Panel (populated by live Chronicle.create_with + get_rule_report!)
	var forecast_panel := _styled_panel(Color("#17120e"), Color("#6e5a3b"), 10)
	root_box.add_child(forecast_panel)
	var fc_vb := VBoxContainer.new()
	fc_vb.add_theme_constant_override(&"separation", 4)
	forecast_panel.add_child(fc_vb)
	var fc_hdr := HBoxContainer.new()
	fc_hdr.add_theme_constant_override(&"separation", 8)
	fc_vb.add_child(fc_hdr)
	fc_hdr.add_child(_make_label(ScreenWords.w("new_game.what_these_rules_will_grow"), 14, Color("#d4b47a")))
	var fc_spacer := Control.new()
	fc_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fc_hdr.add_child(fc_spacer)
	var fc_status_pack := _make_badge(ScreenWords.w("new_game.reckoning"), Color("#332920"), Color("#ece4d4"))
	fc_hdr.add_child(fc_status_pack["panel"])
	var fc_derived_lbl := _make_label("", 14, Color("#d9ceb9"), true)
	fc_vb.add_child(fc_derived_lbl)
	var fc_hits_vb := VBoxContainer.new()
	fc_hits_vb.add_theme_constant_override(&"separation", 3)
	fc_vb.add_child(fc_hits_vb)

	var ui_handle := {
		"root": root_box,
		"preset_buttons": preset_buttons,
		"tier_opt": tier_opt,
		"group_opt": group_opt,
		"search_edit": search_edit,
		"list_vb": list_vb,
		"widget_registry": widget_registry,
		"diff_badge_label": diff_badge_pack["label"],
		"exp_badge_label": exp_badge_pack["label"],
		"pitch_label": pitch_lbl,
		"count_label": count_lbl,
		"forecast_status_panel": fc_status_pack["panel"],
		"forecast_status_label": fc_status_pack["label"],
		"forecast_derived_label": fc_derived_lbl,
		"forecast_hits_vb": fc_hits_vb,
		"state": state_box,
		"max_visible_rows": max_visible_rows,
		"highlight_keys": highlight_keys,
		"group_headers": {},
		"expert_toggle": expert_cb,
	}

	# Dynamically create a row + typed control for EVERY knob in `knobs_ordered` (0 hardcoded keys).
	# Rules are listed under their subject (the schema's group), each subject under its own heading.
	var group_headers: Dictionary = ui_handle["group_headers"]
	var grouped: Dictionary = {}
	var group_seq: Array[String] = []
	for gd0: Dictionary in groups_ordered:
		group_seq.append(String(gd0["id"]))
		grouped[String(gd0["id"])] = []
	for kd: Dictionary in knobs_ordered:
		if not is_offered(String(kd["key"])):
			continue                     # c-config: nothing the player meets reads it yet (schema `reach`)
		var gid := String(kd.get("group", ""))
		if not grouped.has(gid):
			grouped[gid] = []
			group_seq.append(gid)
		(grouped[gid] as Array).append(kd)
	for gid: String in group_seq:
		var members: Array = grouped[gid]
		if members.is_empty():
			continue
		var gdef: Dictionary = groups_by_id.get(gid, {})
		var head := VBoxContainer.new()
		head.name = "RuleGroup_" + gid
		head.add_theme_constant_override(&"separation", 0)
		var head_lbl := _make_label(subject_label(gid), 17, Color("#e9c77e"))
		head_lbl.theme_type_variation = &"SectionLabel"
		head.add_child(head_lbl)
		var gdoc := ScreenWords.row("new_game.subject.%s.line" % gid.to_lower(), String(JourneyWords.subject(gid).get("line", _player_doc(String(gdef.get("doc", ""))))))
		if gdoc != "" and not compact_mode:
			head.add_child(_make_label(gdoc, 14, Color("#bfb4a0"), true))
		list_vb.add_child(head)
		group_headers[gid] = head
		for kd: Dictionary in members:
			var key := String(kd["key"])
			var entry := _create_knob_row(kd, compact_mode, ui_handle)
			list_vb.add_child(entry["row"])
			widget_registry[key] = entry

	# The lead's order (cloud PR): no rule that does nothing without a word.
	var waiting := waiting_keys()
	if not waiting.is_empty():
		var wide := VBoxContainer.new()
		wide.name = "WideCountryRules"
		var wide_lbl := _make_label(ScreenWords.w("screen.known_land.tab_far"), 17, Color("#e9c77e"))
		wide_lbl.theme_type_variation = &"SectionLabel"
		wide.add_child(wide_lbl)
		wide.add_child(_make_label(ScreenWords.w("new_game.the_roads_out_of_the_valley_are"), 14, Color("#bfb4a0"), true))
		var wide_rows := {}
		for key: String in waiting:
			var l := _make_label("", 14, Color("#d8cdb8"), true)
			wide.add_child(l)
			wide_rows[key] = l
		list_vb.add_child(wide)
		ui_handle["waiting_labels"] = wide_rows

	# Connect preset buttons & filter toolbar.
	for pid: String in preset_order:
		var pb: Button = preset_buttons[pid]
		pb.pressed.connect(func() -> void:
			apply_preset(pid)
			refresh_ui(ui_handle, true)
		)
	reset_btn.pressed.connect(func() -> void:
		reset_overrides()
		refresh_ui(ui_handle, true)
	)
	tier_opt.item_selected.connect(func(idx: int) -> void:
		var modes := ["basic", "advanced", "all", "modified", "experimental"]
		state_box["tier_mode"] = modes[clampi(idx, 0, modes.size() - 1)]
		apply_ui_filter(ui_handle)
	)
	group_opt.item_selected.connect(func(idx: int) -> void:
		state_box["group_filter"] = String(group_opt.get_item_metadata(idx))
		apply_ui_filter(ui_handle)
	)
	search_edit.text_changed.connect(func(txt: String) -> void:
		state_box["search"] = txt.strip_edges().to_lower()
		apply_ui_filter(ui_handle)
	)
	expert_cb.toggled.connect(func(on: bool) -> void:
		state_box["expert"] = on
		apply_ui_filter(ui_handle)
	)

	match show_tier:
		"basic": tier_opt.select(0)
		"advanced": tier_opt.select(1)
		"all": tier_opt.select(2)
		"modified": tier_opt.select(3)
		"experimental": tier_opt.select(4)
		_: tier_opt.select(0)

	refresh_ui(ui_handle, bool(opts.get("run_initial_forecast", false)))
	grow_text(root_box)
	return ui_handle


## The player's text size on everything under `node` that names a size of its own (a label's, a box's, a list's): each is
## written for 100% and grows once from that. What takes its size from the page's theme has grown with it already.
func grow_text(node: Node) -> void:
	if is_equal_approx(text_scale, 1.0):
		return
	for c: Node in node.find_children("*", "Control", true, false) + [node]:
		if c is Control and (c as Control).has_theme_font_size_override(&"font_size") and not c.has_meta(&"grown"):
			c.set_meta(&"grown", true)
			(c as Control).add_theme_font_size_override(&"font_size", Metrics.font((c as Control).get_theme_font_size(&"font_size"), text_scale))


func _create_knob_row(kd: Dictionary, compact: bool, ui_handle: Dictionary) -> Dictionary:
	var key := String(kd["key"])
	var ktype := String(kd["type"])
	var group_id := String(kd.get("group", ""))
	var tier := String(kd.get("tier", "advanced"))
	var doc := String(kd.get("doc", ""))

	var row := _styled_panel(Color("#1d1712"), Color("#4f402e"), 6 if compact else 8)
	row.name = "KnobRow_" + key.replace(".", "_")
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var plain := JourneyWords.page_line(key)       # V02: what a player will see of it, for every offered rule
	row.tooltip_text = ScreenWords.w(RULE_DOCS.get(key, plain if plain != "" else _player_doc(doc)))

	var row_vb := VBoxContainer.new()
	row_vb.add_theme_constant_override(&"separation", 2)
	row.add_child(row_vb)

	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 8)
	row_vb.add_child(top)

	var left_vb := VBoxContainer.new()
	left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vb.add_theme_constant_override(&"separation", 2)
	top.add_child(left_vb)

	var name_hb := HBoxContainer.new()
	name_hb.add_theme_constant_override(&"separation", 6)
	left_vb.add_child(name_hb)

	var key_lbl := _make_label(rule_label(key), 15 if compact else 16, Color("#ece4d4"))
	key_lbl.name = "RuleName"
	if text_scale > 1.2:                      # at large text a long name takes a second line instead of pushing the choice out
		key_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		key_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_hb.add_child(key_lbl)
	var meta_lbl := _make_label("%s  (%s)" % [key, ktype], 14, Color("#b0a48e"))
	meta_lbl.name = "RuleKey"
	meta_lbl.visible = false
	name_hb.add_child(meta_lbl)

	var mod_badge := _make_badge(ScreenWords.w("new_game.changed"), Color("#3b4c39"), Color("#f0f5ea"))
	(mod_badge["panel"] as Control).visible = false
	name_hb.add_child(mod_badge["panel"])

	var exp_badge := _make_badge(ScreenWords.w("new_game.outside_tried_range"), Color("#8a3918"), Color("#fff0dc"))
	(exp_badge["panel"] as Control).visible = false
	name_hb.add_child(exp_badge["panel"])

	if not compact:
		var line_lbl := _make_label(plain if plain != "" else ScreenWords.w(RULE_DOCS.get(key, _player_doc(doc))), 14, Color("#bfb4a0"), true)
		line_lbl.name = "RuleLine"
		left_vb.add_child(line_lbl)

	# Dynamic type-specific widget
	var ctrl_holder := HBoxContainer.new()
	ctrl_holder.add_theme_constant_override(&"separation", 5)
	top.add_child(ctrl_holder)

	var controls := {}
	var state_box: Dictionary = ui_handle["state"]

	if ktype == "biome_set" or (ktype == "weights" and kd.get("domain") is String and kd["domain"] == "biome_registry"):
		controls["lands"] = LandRows.build(self, key, ktype, row_vb, ctrl_holder, func() -> void: refresh_ui(ui_handle, false))
	match "lands" if controls.has("lands") else ktype:
		"bool":
			var cb := CheckBox.new()
			cb.text = ScreenWords.w("new_game.on")
			cb.add_theme_font_size_override(&"font_size", 14)
			cb.toggled.connect(func(on: bool) -> void:
				if bool(state_box["syncing"]):
					return
				set_knob(key, on)
				refresh_ui(ui_handle, false)
			)
			ctrl_holder.add_child(cb)
			controls["checkbox"] = cb

		"int":
			var rng: Array = kd.get("range", [0, 100])
			var sb := SpinBox.new()
			sb.min_value = int(rng[0]) if rng.size() == 2 else 0
			sb.max_value = int(rng[1]) if rng.size() == 2 else 1000
			sb.step = int(kd.get("multiple_of", kd.get("step", 1)))
			sb.custom_minimum_size = Vector2(92, 24)
			sb.value_changed.connect(func(v: float) -> void:
				if bool(state_box["syncing"]):
					return
				set_knob(key, int(round(v)))
				refresh_ui(ui_handle, false)
			)
			ctrl_holder.add_child(sb)
			controls["spin"] = sb

		"float", "macro":
			var rng: Array = kd.get("range", [0.0, 1.0])
			var lo := float(rng[0]) if rng.size() == 2 else 0.0
			var hi := float(rng[1]) if rng.size() == 2 else 10.0
			var st := float(kd.get("step", 0.05 if hi - lo <= 5.0 else 0.1))
			var sl := HSlider.new()
			sl.min_value = lo
			sl.max_value = hi
			sl.step = st
			sl.custom_minimum_size = Vector2(96, 20)
			(load("res://polish/pad_controls.gd") as GDScript).call(&"wire_slider", sl)   # B9: d-pad steps it
			var sb := SpinBox.new()
			sb.min_value = lo
			sb.max_value = hi
			sb.step = st
			sb.custom_minimum_size = Vector2(78, 24)
			sl.value_changed.connect(func(v: float) -> void:
				if bool(state_box["syncing"]):
					return
				set_knob(key, v)
				refresh_ui(ui_handle, false)
			)
			sb.value_changed.connect(func(v: float) -> void:
				if bool(state_box["syncing"]):
					return
				set_knob(key, v)
				refresh_ui(ui_handle, false)
			)
			ctrl_holder.add_child(sl)
			ctrl_holder.add_child(sb)
			controls["slider"] = sl
			controls["spin"] = sb

		"enum":
			var ob := OptionButton.new()
			ob.custom_minimum_size = Vector2(138, 24)
			(load("res://polish/pad_controls.gd") as GDScript).call(&"wire_option", ob)   # B9: d-pad steps it
			ob.add_theme_font_size_override(&"font_size", 14)
			var allowed := offered_options(kd)
			for opt_s: String in allowed:
				ob.add_item(option_label(opt_s))
			ob.item_selected.connect(func(idx: int) -> void:
				if bool(state_box["syncing"]):
					return
				set_knob(key, allowed[idx])
				refresh_ui(ui_handle, false)
			)
			ctrl_holder.add_child(ob)
			controls["option"] = ob
			controls["options"] = allowed

		"set":
			# What nothing reads yet is not offered (`not_offered`); it stays legal in a saved rule set.
			var allowed: Array[String] = offered_options(kd).filter(func(o: String) -> bool: return not (o in (kd.get("not_offered", []) as Array)))
			var set_cbs := {}
			var wrap := HFlowContainer.new()      # under the words: beside them seven boxes left the words no room
			wrap.add_theme_constant_override(&"h_separation", 10)
			for opt_s: String in allowed:
				var cb := CheckBox.new()
				cb.text = option_label(opt_s)
				cb.add_theme_font_size_override(&"font_size", 14)
				cb.toggled.connect(func(_on: bool) -> void:
					if bool(state_box["syncing"]):
						return
					var chosen: Array[String] = []
					for held: Variant in _values.get(key, []):
						if not allowed.has(String(held)):
							chosen.append(String(held))      # what the page does not list is kept as it was
					for a_opt: String in allowed:
						if (set_cbs[a_opt] as CheckBox).button_pressed:
							chosen.append(a_opt)
					set_knob(key, chosen)
					refresh_ui(ui_handle, false)
				)
				wrap.add_child(cb)
				set_cbs[opt_s] = cb
			row_vb.add_child(wrap)
			controls["set_boxes"] = set_cbs

		"int_range":
			var rng: Array = kd.get("range", [0, 32])
			var s_lo := SpinBox.new()
			s_lo.min_value = int(rng[0])
			s_lo.max_value = int(rng[1])
			s_lo.custom_minimum_size = Vector2(68, 24)
			var dash := _make_label("to", 14, Color("#bfb4a0"))
			var s_hi := SpinBox.new()
			s_hi.min_value = int(rng[0])
			s_hi.max_value = int(rng[1])
			s_hi.custom_minimum_size = Vector2(68, 24)
			var on_range := func(_v: float) -> void:
				if bool(state_box["syncing"]):
					return
				var a := int(round(s_lo.value))
				var b := maxi(a, int(round(s_hi.value)))
				set_knob(key, [a, b])
				refresh_ui(ui_handle, false)
			s_lo.value_changed.connect(on_range)
			s_hi.value_changed.connect(on_range)
			ctrl_holder.add_child(s_lo)
			ctrl_holder.add_child(dash)
			ctrl_holder.add_child(s_hi)
			controls["min_spin"] = s_lo
			controls["max_spin"] = s_hi

		"weights", "seed":
			var le := LineEdit.new()
			le.custom_minimum_size = Vector2(158, 24)
			le.add_theme_font_size_override(&"font_size", 14)
			le.text_submitted.connect(func(txt: String) -> void:
				if bool(state_box["syncing"]):
					return
				if ktype == "seed":
					set_knob(key, txt.strip_edges())
				else:
					var jp := JSON.new()
					if jp.parse(txt) == OK:
						set_knob(key, jp.data, true)
				refresh_ui(ui_handle, false)
			)
			ctrl_holder.add_child(le)
			controls["line_edit"] = le

	return {
		"key": key,
		"type": ktype,
		"group": group_id,
		"tier": tier,
		"doc_lower": (doc + " " + plain + " " + rule_label(key)).to_lower(),
		"row": row,
		"key_label": meta_lbl,
		"controls": controls,
		"mod_badge": mod_badge["panel"],
		"exp_badge": exp_badge["panel"],
	}


func refresh_ui(ui_handle: Dictionary, do_forecast := false) -> void:
	var state_box: Dictionary = ui_handle["state"]
	state_box["syncing"] = true

	var pd := get_preset(active_preset_id)
	(ui_handle["pitch_label"] as Label).text = "%s: %s" % [JourneyRules.realm_name(preset_label(pd, active_preset_id), _user_overrides, {}), preset_pitch(pd, active_preset_id)]

	var preset_buttons: Dictionary = ui_handle["preset_buttons"]
	for pid in preset_buttons.keys():
		(preset_buttons[pid] as Button).button_pressed = (String(pid) == active_preset_id)

	for wk: Variant in (ui_handle.get("waiting_labels", {}) as Dictionary):
		(ui_handle["waiting_labels"][wk] as Label).text = waiting_text(String(wk))

	var ov_count := override_count()
	(ui_handle["diff_badge_label"] as Label).text = ScreenWords.w("new_game.nothing_changed") if ov_count == 0 else (ScreenWords.w("new_game.changed_2", {"count": VoiceWords.count(ov_count, "rule")}))

	var exp_list := get_experimental_knobs()
	var exp_lbl: Label = ui_handle["exp_badge_label"]
	exp_lbl.text = ScreenWords.w("new_game.outside_tried_range_2", {"exp_list": exp_list.size()})
	(exp_lbl.get_parent() as Control).visible = not exp_list.is_empty()

	var reg: Dictionary = ui_handle["widget_registry"]
	for key in reg.keys():
		var ks := String(key)
		var entry: Dictionary = reg[key]
		var val: Variant = _values.get(ks)
		var ctrls: Dictionary = entry["controls"]
		var ktype := String(entry["type"])
		match ktype:
			"bool":
				(ctrls["checkbox"] as CheckBox).button_pressed = bool(val)
			"int":
				(ctrls["spin"] as SpinBox).value = float(int(val))
			"float", "macro":
				(ctrls["slider"] as HSlider).value = float(val)
				(ctrls["spin"] as SpinBox).value = float(val)
			"enum":
				var ob: OptionButton = ctrls["option"]
				var opts_arr: Array = ctrls["options"]
				var idx := opts_arr.find(String(val))
				if idx < 0:                       # a world brought a choice the page leaves out: shown while it is held
					opts_arr.append(String(val))
					ob.add_item(option_label(String(val)))
					idx = opts_arr.size() - 1
				for oi in opts_arr.size():
					ob.set_item_disabled(oi, oi != idx and not needs_met(ks, String(opts_arr[oi])))
				ob.select(idx)
			"set":
				var chosen: Array = val if val is Array else []
				var boxes: Dictionary = ctrls["set_boxes"]
				for opt_s in boxes.keys():
					(boxes[opt_s] as CheckBox).button_pressed = chosen.has(String(opt_s))
			"int_range":
				if val is Array and (val as Array).size() == 2:
					(ctrls["min_spin"] as SpinBox).value = float(int((val as Array)[0]))
					(ctrls["max_spin"] as SpinBox).value = float(int((val as Array)[1]))
			"seed":
				(ctrls["line_edit"] as LineEdit).text = String(val)
			"biome_set":
				(ctrls["lands"]["sync"] as Callable).call(val)
			"weights":
				if ctrls.has("lands"):
					(ctrls["lands"]["sync"] as Callable).call(val)
				else:
					(ctrls["line_edit"] as LineEdit).text = JSON.stringify(val)

		var is_mod := _user_overrides.has(ks)
		var is_exp := is_experimental(ks)
		(entry["mod_badge"] as Control).visible = is_mod
		(entry["exp_badge"] as Control).visible = is_exp

	state_box["syncing"] = false
	apply_ui_filter(ui_handle)

	if do_forecast:
		var fc := run_forecast(active_seed, 0)
		display_forecast_in_ui(ui_handle, fc)


func apply_ui_filter(ui_handle: Dictionary) -> void:
	var state_box: Dictionary = ui_handle["state"]
	var tier_mode := String(state_box.get("tier_mode", "basic"))
	var group_filter := String(state_box.get("group_filter", ""))
	var search := String(state_box.get("search", ""))
	var max_rows := int(ui_handle.get("max_visible_rows", 0))
	var hl_keys: Array = ui_handle.get("highlight_keys", [])

	var reg: Dictionary = ui_handle["widget_registry"]
	var visible_count := 0
	var matched_count := 0
	var expert := bool(state_box.get("expert", false))
	var group_shown: Dictionary = {}

	for kd: Dictionary in knobs_ordered:
		var key := String(kd["key"])
		if not reg.has(key):
			continue
		var entry: Dictionary = reg[key]
		var show := true
		if not hl_keys.is_empty():
			show = hl_keys.has(key)
		else:
			match tier_mode:
				"basic": show = String(entry["tier"]) == "basic" or _user_overrides.has(key) or is_experimental(key)
				"advanced": show = String(entry["tier"]) == "advanced"
				"all": show = true
				"modified": show = _user_overrides.has(key)
				"experimental": show = is_experimental(key)
			if show and not group_filter.is_empty():
				show = String(entry["group"]) == group_filter
			if show and not search.is_empty():
				show = (key.to_lower().find(search) != -1
					or subject_label(String(entry["group"])).to_lower().find(search) != -1
					or String(entry["doc_lower"]).find(search) != -1)

		if show and not _user_overrides.has(key) and not needs_met(key):
			show = false                     # waits for another rule: it comes to the page when that one is set
		if show:
			matched_count += 1
			if max_rows > 0 and visible_count >= max_rows:
				show = false
			else:
				visible_count += 1
		(entry["row"] as Control).visible = show
		if show:
			group_shown[String(entry["group"])] = true
		var kl: Label = entry.get("key_label")
		if kl != null:
			kl.visible = expert

	var heads: Dictionary = ui_handle.get("group_headers", {})
	for gid in heads.keys():
		(heads[gid] as Control).visible = group_shown.has(String(gid))

	(ui_handle["count_label"] as Label).text = ScreenWords.w("new_game.of_shown", {"matched_count": int(matched_count), "reg": reg.size()})


func display_forecast_in_ui(ui_handle: Dictionary, fc: Dictionary) -> void:
	var status := String(fc.get("status", "pending")).to_upper()
	var st_lbl: Label = ui_handle["forecast_status_label"]
	var st_pnl: PanelContainer = ui_handle["forecast_status_panel"]
	st_lbl.text = String({"HEALTHY": ScreenWords.w("new_game.sound"), "WARNINGS": ScreenWords.w("new_game.worth_a_look"), "ADJUSTED": ScreenWords.w("new_game.adjusted_to_fit"), "REJECTED": ScreenWords.w("new_game.will_not_grow"),
		"NO_DLL": ScreenWords.w("new_game.cannot_reckon_here"), "PENDING": ScreenWords.w("new_game.reckoning")}.get(status, status.capitalize()))
	var sb_bg := Color("#26593a")
	match status:
		"HEALTHY": sb_bg = Color("#26593a")
		"WARNINGS", "ADJUSTED": sb_bg = Color("#8f5616")
		"REJECTED", "NO_DLL": sb_bg = Color("#872424")
		_: sb_bg = Color("#3a3026")
	st_pnl.add_theme_stylebox_override(&"panel", _recess_box(8.0, 3.0, _pill_tint(sb_bg)))

	var der: Dictionary = fc.get("derived", {})
	var der_parts: Array[String] = []
	var walk := walk_minutes()
	if walk > 0:
		der_parts.append(ScreenWords.w("new_game.walk_from_edge_to_edge", {"minutes": walk}))
	if der.has("$settlements.expected"):
		der_parts.append(ScreenWords.w("new_game.about_settlements", {"trim_num": _trim_num(der["$settlements.expected"])}))
	if der.has("$biomes.enabled_surface_count"):
		der_parts.append(ScreenWords.w("new_game.kinds_of_country_2", {"trim_num": _trim_num(der["$biomes.enabled_surface_count"])}))
	var der_text := " · ".join(der_parts)
	(ui_handle["forecast_derived_label"] as Label).text = der_text.left(1).to_upper() + der_text.substr(1)

	var hits_vb: VBoxContainer = ui_handle["forecast_hits_vb"]
	grow_text.call_deferred(hits_vb)      # its rows are made below
	for ch_node in hits_vb.get_children():
		ch_node.queue_free()

	var hits: Array = fc.get("hits", [])
	var exp_list: Array = fc.get("experimental", [])
	if hits.is_empty() and exp_list.is_empty():
		hits_vb.add_child(_make_label(ScreenWords.w("new_game.these_rules_agree_with_one"), 14, Color("#9de0ad"), true))
		return

	# RuleAdvice: the worst first, in plain words, with a button that takes the advice.
	const COLOURS := {"error": Color("#ff8a80"), "warn": Color("#ffc46b"), "adjust": Color("#8fd1ff")}
	var shown := 0
	for hd: Dictionary in RuleAdvice.sorted(hits):
		if shown >= 5:
			break
		var line := _make_label("", 14, COLOURS.get(String(hd.get("severity", "info")), Color("#c7bca7")), true)
		hits_vb.add_child(RuleAdvice.row(self, hd, line, _advice_taken.bind(ui_handle)))
		shown += 1

	for ed: Dictionary in exp_list:
		var txt := RuleAdvice.untried(self, ed)
		if shown >= 7 or txt == "":
			continue
		hits_vb.add_child(_make_label(txt, 14, Color("#ffad6b"), true))
		shown += 1


## The advice of a clash was taken by its button: the rows follow, and a pad or keyboard player stands on the rule list's
## first control again (the button is gone).
func _advice_taken(ui_handle: Dictionary) -> void:
	refresh_ui(ui_handle, true)
	(ui_handle["tier_opt"] as Control).grab_focus()


# ------------------------------------------------------------------ Player wording

## Names for the rules a player meets first; the others have theirs in data/config/journey_words.json (`rule_label`).
const RULE_LABELS: Dictionary = {
	"world.seed": "new_game.world_seed",
	"world.size": "new_game.size_of_the_realm",
	"world.landmass": "new_game.land_and_sea",
	"world.mountainousness": "new_game.mountains",
	"world.climate": "new_game.climate",
	"world.climate_spread": "new_game.range_of_climates",
	"world.dungeon_density": "new_game.ruins_and_deep_places",
	"biomes.target_count": "new_game.kinds_of_country",
	"biomes.weights": "new_game.kinds_of_land",
	"biomes.overlay_rate": "new_game.blighted_and_haunted_land",
	"content.age_bias": "new_game.age_of_the_ruins",
	"settlement.density": "new_game.how_settled_the_land_is",
	"politics.realm_structure": "new_game.one_crown_or_many",
	"history.epoch_years": "new_game.years_of_history_before_you",
	"history.start_mode": "new_game.how_history_is_told",
	"sim.dynamism": "new_game.how_fast_the_world_changes",
	"magic.fire_spread_in_towns": "new_game.fire_spreads_through_towns",
	"sim.fire_response": "new_game.how_folk_answer_a_fire",
	"time.day_length_min": "new_game.length_of_a_day_minutes",
	"time.start_season": "new_game.season_you_begin_in",
	"monsters.pressure": "new_game.monsters_abroad",
	"magic.prevalence": "new_game.how_common_magic_is",
	"combat.style": "new_game.way_of_fighting",
	"combat.difficulty": "new_game.how_hard_a_fight_is",
	"economy.trade_terms": "new_game.what_a_shop_pays_you",
	"quests.clock_speed": "new_game.how_fast_deadlines_run",
	"dungeon.delve_setting": "new_game.the_places_below",
	"combat.permadeath": "new_game.ironman_saves",
	"content.gore": "new_game.blood_and_wounds",
	"content.dark_places": "new_game.dark_places",
	"quests.density": "new_game.work_to_be_found",
	"camera.default": "new_game.view_you_begin_with",
	"quests.opening_hook": "new_game.how_your_story_opens",
	"dialogue.verbosity": "new_game.how_much_folk_say",
	"start.near_holiday_days": "new_game.days_until_the_next_holiday",
}

## What each common rule does, in the player's words (the schema's own notes are written for the people who
## maintain the simulation). Other rules show the schema note with file and key references cut.
const RULE_DOCS: Dictionary = {
	"world.seed": "new_game.the_number_the_whole_realm_is",
	"world.size": "new_game.how_far_the_realm_runs_from",
	"world.landmass": "new_game.where_the_sea_lies_all_around",
	"world.mountainousness": "new_game.how_high_and_broken_the_land_is",
	"world.climate": "new_game.how_warm_the_realm_is_on_the",
	"world.climate_spread": "new_game.how_much_the_weather_differs",
	"world.dungeon_density": "new_game.how_many_ruins_lairs_and_deep",
	"biomes.weights": "new_game.which_kinds_of_land_there_is",
	"biomes.overlay_rate": "new_game.how_much_of_the_land_lies_under",
	"content.age_bias": "new_game.whether_what_stands_there_is_old",
	"biomes.target_count": "new_game.how_many_different_kinds_of",
	"settlement.density": "new_game.how_many_villages_and_towns_are",
	"politics.realm_structure": "new_game.from_many_small_lordships_at",
	"history.epoch_years": "new_game.how_many_years_of_history_pass",
	"history.start_mode": "new_game.step_straight_in_or_watch_the",
	"sim.dynamism": "new_game.how_often_great_events_come_and",
	"magic.fire_spread_in_towns": "new_game.whether_a_fire_can_pass_from",
	"sim.fire_response": "new_game.what_townsfolk_do_when_fire",
	"time.day_length_min": "new_game.how_many_minutes_of_your_time",
	"time.start_season": "new_game.the_season_in_which_your",
	"monsters.pressure": "new_game.how_many_monsters_roam_and_how",
	"magic.prevalence": "new_game.how_common_those_who_work_magic",
	"combat.style": "new_game.simple_light_and_heavy_blows",
	"combat.difficulty": "new_game.how_hard_enemies_hit_and_how",
	"economy.trade_terms": "new_game.a_shop_always_pays_less_than_it",
	"quests.clock_speed": "new_game.how_soon_a_trouble_on_the_notice",
	"dungeon.delve_setting": "new_game.how_the_dwellers_of_the_places",
	"combat.permadeath": "new_game.on_your_journey_keeps_a_single",
	"content.whimsy": "new_game.how_often_folk_let_a_playful",
	"content.gore": "new_game.how_much_blood_and_how_many_of",
	"content.dark_places": "new_game.how_many_gallows_crypts_plague",
	"quests.density": "new_game.how_much_of_the_realms_trouble",
	"camera.default": "new_game.the_view_you_begin_in_left",
	"quests.opening_hook": "new_game.begin_with_something_already",
	"dialogue.verbosity": "new_game.how_much_people_say_terse_suits",
	"start.near_holiday_days": "new_game.your_journey_opens_this_many",
}

const _LABEL_WORDS: Dictionary = {
	"pct": "percent", "min": "minimum", "max": "maximum", "km": "(km)", "m": "(m)", "npc": "folk", "npcs": "folk",
	"hp": "health", "xp": "experience", "ai": "minds", "lod": "detail", "fov": "new_game.field_of_view", "rng": "chance",
	"dps": "harm", "ms": "(ms)", "s": "(seconds)", "sec": "(seconds)", "hz": "new_game.per_second", "ui": "screen", "hud": "display",
	"cfg": "settings", "mult": "strength", "prob": "chance", "num": "new_game.number_of", "avg": "average",
}


## The heading a group of rules stands under.
func subject_label(gid: String) -> String:
	return ScreenWords.row("new_game.subject.%s.name" % gid.to_lower(), String(JourneyWords.subject(gid).get("name", (groups_by_id.get(gid, {}) as Dictionary).get("label", gid.capitalize()))))


## The name a rule is shown by: a written one for the common rules, otherwise the key's own words in plain order
## ("settlement.walls_min_pop" -> "Walls minimum pop").
func rule_label(key: String) -> String:
	var named := JourneyWords.rule_name(key)
	if named != "":
		return named
	if RULE_LABELS.has(key):
		return ScreenWords.w(RULE_LABELS[key])
	var kd: Dictionary = knobs_by_key.get(key, {})
	if String(kd.get("label", "")) != "":
		return String(kd["label"])
	var tail := key.substr(key.find(".") + 1) if key.find(".") >= 0 else key
	var words: PackedStringArray = tail.replace(".", " ").replace("_", " ").split(" ", false)
	var out: PackedStringArray = PackedStringArray()
	for w: String in words:
		out.append(ScreenWords.w(_LABEL_WORDS.get(w, w)))
	var text := " ".join(out)
	return text.left(1).to_upper() + text.substr(1)


## "old_empire" -> "Old empire"; values keep their own digits and signs.
static func option_label(value: String) -> String:
	var t := value.replace("_", " ").strip_edges()
	return ScreenWords.row("new_game.option." + value.to_lower(), t.left(1).to_upper() + t.substr(1)) if t != "" else value


## What the page calls a preset, and the one line on it.
static func preset_label(pd: Dictionary, pid: String) -> String:
	return ScreenWords.row("new_game.preset.%s.label" % pid, String(pd.get("label", pid)))


static func preset_pitch(pd: Dictionary, pid: String) -> String:
	return ScreenWords.row("new_game.preset.%s.pitch" % pid, String(pd.get("pitch", "")))


## A rule's description with the file paths, type notes and cross-references to other keys taken out.
static func _player_doc(doc: String) -> String:
	var t := doc
	var cut := t.find(" Registry:")
	if cut >= 0:
		t = t.substr(0, cut)
	cut = t.find(" Every RNG stream")
	if cut >= 0:
		t = t.substr(0, cut)
	return t.strip_edges()


static func _trim_num(v: Variant) -> String:
	var f := float(String(v)) if not (v is float or v is int) else float(v)
	if is_equal_approx(f, roundf(f)):
		return str(int(roundf(f)))
	return "%.1f" % f


# ------------------------------------------------------------------ Internal Helpers
func _normalize_knob_def(raw: Dictionary) -> Dictionary:
	return raw.duplicate(true)


func _allowed_options(kd: Dictionary) -> Array[String]:
	var unavail: Array = kd.get("unavailable", [])
	var out: Array[String] = []
	for o in kd.get("options", []):
		var os := String(o)
		if not unavail.has(os):
			out.append(os)
	return out


func _deep_copy_typed(kd: Dictionary, val: Variant) -> Variant:
	var ktype := String(kd.get("type", ""))
	if ktype == "int":
		return int(val)
	if ktype == "float" or ktype == "macro":
		return float(val)
	if ktype == "bool":
		return bool(val)
	if ktype == "int_range" and val is Array and (val as Array).size() == 2:
		var a: Array[int] = [int((val as Array)[0]), int((val as Array)[1])]
		return a
	if ktype == "set" and val is Array:
		var out_s: Array[String] = []
		for x in (val as Array):
			out_s.append(String(x))
		return out_s
	return _deep_copy(val)


func _to_chronicle_json_value(key: String, raw_val: Variant) -> String:
	var ktype := String((knobs_by_key.get(key, {}) as Dictionary).get("type", ""))
	var val: Variant = raw_val      # packs' ids and all: CultureRegistry.told decides what the core gets
	if ktype == "int":
		return str(int(val))
	if ktype == "int_range" and val is Array and (val as Array).size() == 2:
		return "[%d,%d]" % [int((val as Array)[0]), int((val as Array)[1])]
	if ktype == "bool":
		return "true" if bool(val) else "false"
	if ktype == "float" or ktype == "macro":
		return _format_plain_float(float(val))
	return JSON.stringify(val)


static func _format_plain_float(v: float) -> String:
	var s := "%.6f" % v
	while s.ends_with("0") and not s.ends_with(".0"):
		s = s.substr(0, s.length() - 1)
	return s


static func _coerce_int(v: Variant, allow_whole_float: bool) -> Dictionary:
	var t := typeof(v)
	if t == TYPE_INT:
		return {"ok": true, "value": int(v)}
	if allow_whole_float and t == TYPE_FLOAT:
		var fv := float(v)
		if is_nan(fv) or is_inf(fv) or absf(fv) > MAX_SAFE_INT_FLOAT:
			return {"ok": false}
		if absf(fv - roundf(fv)) <= 1e-9:
			return {"ok": true, "value": int(round(fv))}
	return {"ok": false}


static func _coerce_float(v: Variant) -> Dictionary:
	var t := typeof(v)
	if t == TYPE_INT or t == TYPE_FLOAT:
		var fv := float(v)
		if is_nan(fv) or is_inf(fv):
			return {"ok": false}
		return {"ok": true, "value": fv}
	return {"ok": false}


static func _is_valid_seed_str(s: String) -> bool:
	if s == "random":
		return true
	var re := RegEx.new()
	re.compile("^(0x[0-9a-fA-F]{1,16}|[0-9]{1,20})$")
	return re.search(s) != null


static func _values_equal(a: Variant, b: Variant) -> bool:
	if typeof(a) == TYPE_FLOAT or typeof(b) == TYPE_FLOAT:
		if (typeof(a) == TYPE_INT or typeof(a) == TYPE_FLOAT) and (typeof(b) == TYPE_INT or typeof(b) == TYPE_FLOAT):
			return absf(float(a) - float(b)) <= 1e-9
	return JSON.stringify(a, "", true) == JSON.stringify(b, "", true)


static func _deep_copy(v: Variant) -> Variant:
	if v is Dictionary:
		return (v as Dictionary).duplicate(true)
	if v is Array:
		return (v as Array).duplicate(true)
	return v


static func _parse_json_file(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {"ok": false, "error": "cannot open file: %s" % path}
	var txt := f.get_as_text()
	f.close()
	var jp := JSON.new()
	var err := jp.parse(txt)
	if err != OK:
		return {"ok": false, "error": "JSON parse error in %s line %d: %s" % [path, jp.get_error_line(), jp.get_error_message()]}
	return {"ok": true, "error": "", "data": jp.data}


## Kit recess (no flat boxes); `tint` colours it for status pills.
static func _recess_box(pad_x: float, pad_y: float, tint: Color = Color.WHITE) -> StyleBox:
	return Art.slice("menu_gilt/recess", {"content": Vector4(pad_x, pad_y, pad_x, pad_y), "modulate": tint})


static func _pill_tint(bg: Color) -> Color:
	return Color.WHITE.lerp(bg.lightened(0.35), 0.8)


static func _styled_panel(bg: Color, bdr: Color, pad: int) -> PanelContainer:
	var p := PanelContainer.new()
	# bg/bdr are kept in the signature for callers; the kit recess is the ground.
	p.add_theme_stylebox_override(&"panel", _recess_box(maxf(8.0, float(pad)), maxf(6.0, float(pad))))
	return p


static func _make_badge(txt: String, bg: Color, fg: Color) -> Dictionary:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override(&"panel", _recess_box(8.0, 3.0, _pill_tint(bg)))
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override(&"font_size", 14)
	l.add_theme_color_override(&"font_color", fg)
	p.add_child(l)
	return {"panel": p, "label": l}


static func _make_label(txt: String, sz: int, col: Color, wrap := false) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override(&"font_size", maxi(14, sz))
	l.add_theme_color_override(&"font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l
