class_name CcData
extends RefCounted
## Integrated Repository Data Loader & Shared Type/Validation Helpers for M7 Craft Sessions & Crime (`game/crime/`).
## Uses canonical `DataRoot` (`res://core/data_root.gd`) and `RealmRng` (`res://core/rng.gd`) — ZERO forked helpers.
## Reads canonical JSON registries from `data/`:
##   - data/crafting/{materials,processes,cooking,ingredients,cuisines}.json
##   - data/combat/weapons.json
##   - data/cultures/{hearthfolk,fenfolk,imperial,clanfolk,fjordfolk}.json
##   - data/dialogue/deed_surfacing.json

const CULTURE_IDS := ["hearthfolk", "fenfolk", "imperial", "clanfolk", "fjordfolk"]

const REQUIRED_FILES := [
	"crafting/materials.json",
	"crafting/processes.json",
	"crafting/cooking.json",
	"crafting/ingredients.json",
	"crafting/cuisines.json",
	"combat/weapons.json",
	"cultures/hearthfolk.json",
	"cultures/fenfolk.json",
	"cultures/imperial.json",
	"cultures/clanfolk.json",
	"cultures/fjordfolk.json",
	"dialogue/deed_surfacing.json",
]

var loaded: bool = false
var load_errors: Array[String] = []

var materials: Dictionary = {}        # id -> row
var heat_sources: Dictionary = {}     # id -> row
var quench_media: Dictionary = {}     # id -> row
var tempers: Dictionary = {}          # id -> row
var stations: Dictionary = {}         # id -> row
var cook_methods: Dictionary = {}     # id -> row
var dish_templates: Dictionary = {}   # id -> row
var drink_templates: Dictionary = {}  # id -> row
var cook_buffs: Dictionary = {}       # id -> row
var spoilage_cfg: Dictionary = {}     # container_mult, states, etc.
var ingredients: Dictionary = {}      # id -> row
var cuisines: Dictionary = {}         # culture_id -> row
var weapons: Dictionary = {}          # id -> row
var quality_bands: Dictionary = {}    # crude/common/fine/masterwork -> multipliers
var culture_laws: Dictionary = {}     # culture_id -> law block
var deed_judgements: Dictionary = {}  # deed.X -> judgement block


func _init(auto_load: bool = true) -> void:
	if auto_load:
		load_all()


# ==============================================================================
# SHARED VALIDATION & ARITHMETIC HELPERS (strict typing, full signed int64)
# ==============================================================================

static func as_int(v: Variant) -> Dictionary:
	if v is bool:
		return {"ok": false, "value": 0}
	if v is int:
		return {"ok": true, "value": int(v)}
	if v is float:
		var fv := float(v)
		if is_finite(fv) and absf(fv - round(fv)) < 1e-9 and absf(fv) <= float(RealmRng.MAX_JSON_SAFE_INT):
			return {"ok": true, "value": int(round(fv))}
	return {"ok": false, "value": 0}


static func as_float(v: Variant) -> Dictionary:
	if v is bool:
		return {"ok": false, "value": 0.0}
	if v is float or v is int:
		var fv := float(v)
		if is_finite(fv):
			return {"ok": true, "value": fv}
	return {"ok": false, "value": 0.0}


static func as_bool(v: Variant) -> Dictionary:
	if v is bool:
		return {"ok": true, "value": bool(v)}
	return {"ok": false, "value": false}


static func as_string(v: Variant) -> Dictionary:
	if v is String or v is StringName:
		return {"ok": true, "value": String(v)}
	return {"ok": false, "value": ""}


static func is_valid_slot(slot: int) -> bool:
	return slot >= 0 and slot < SaveGame.SHARED_SECTION


static func is_canonical_slot_key(k: Variant) -> bool:
	if k is bool or not (k is String or k is StringName or k is int):
		return false
	var s := str(k)
	if s.is_empty() or s != s.strip_edges() or s.length() > 3:
		return false
	if s.length() > 1 and s.unicode_at(0) == 48:
		return false
	for i in s.length():
		var c := s.unicode_at(i)
		if c < 48 or c > 57:
			return false
	var val := s.to_int()
	return val >= 0 and val < SaveGame.SHARED_SECTION and str(val) == s


static func has_non_finite(v: Variant, depth: int = 0) -> bool:
	if depth > 64:
		return true
	if v is float:
		return not is_finite(float(v))
	if v is Array:
		for item: Variant in (v as Array):
			if has_non_finite(item, depth + 1):
				return true
	elif v is Dictionary:
		for k: Variant in (v as Dictionary).keys():
			if has_non_finite((v as Dictionary)[k], depth + 1):
				return true
	return false


static func add_int_safe(a: int, b: int) -> Dictionary:
	if b > 0 and a > RealmRng.INT64_MAX - b:
		return {"ok": false, "value": 0, "error": "int64_overflow"}
	if b < 0 and a < RealmRng.INT64_MIN - b:
		return {"ok": false, "value": 0, "error": "int64_underflow"}
	return {"ok": true, "value": a + b, "error": ""}


static func add_int_clamped(a: int, b: int) -> int:
	if b > 0 and a > RealmRng.INT64_MAX - b:
		return RealmRng.INT64_MAX
	if b < 0 and a < RealmRng.INT64_MIN - b:
		return RealmRng.INT64_MIN
	return a + b


static func round_n(v: float, decimals: int) -> float:
	var p := pow(10.0, float(decimals))
	return round(v * p) / p


# ==============================================================================
# CANONICAL DATA LOADING
# ==============================================================================

func _read_json(rel_path: String) -> Variant:
	var full := DataRoot.path(rel_path)
	# Layered read (docs/prod/packs/DESIGN.md): the same document as DataRoot unless a theme override or a data
	# pack touches the file (a pack may also supply a file the core lacks).
	if not FileAccess.file_exists(full) and not DataPacks.has_overlay(rel_path):
		load_errors.append("missing_file:%s" % rel_path)
		return null
	var data_v: Variant = DataPacks.load_json(rel_path)
	if data_v == null:
		load_errors.append("json_parse_error:%s" % rel_path)
		return null
	return data_v


func load_all() -> Dictionary:
	load_errors.clear()
	materials.clear()
	heat_sources.clear()
	quench_media.clear()
	tempers.clear()
	stations.clear()
	cook_methods.clear()
	dish_templates.clear()
	drink_templates.clear()
	cook_buffs.clear()
	spoilage_cfg.clear()
	ingredients.clear()
	cuisines.clear()
	weapons.clear()
	quality_bands.clear()
	culture_laws.clear()
	deed_judgements.clear()

	var missing := DataRoot.missing_error(REQUIRED_FILES)
	if missing != "":
		load_errors.append(missing)
		loaded = false
		return {"ok": false, "errors": load_errors.duplicate()}

	# 1. data/crafting/materials.json
	var mat_doc: Variant = _read_json("crafting/materials.json")
	if mat_doc is Dictionary:
		for row: Variant in (mat_doc as Dictionary).get("materials", []):
			if row is Dictionary and (row as Dictionary).has("id"):
				materials[String((row as Dictionary)["id"])] = row

	# 2. data/crafting/processes.json
	var proc_doc: Variant = _read_json("crafting/processes.json")
	if proc_doc is Dictionary:
		var pd: Dictionary = proc_doc
		for row: Variant in pd.get("heat_sources", []):
			if row is Dictionary and (row as Dictionary).has("id"):
				heat_sources[String((row as Dictionary)["id"])] = row
		for row: Variant in pd.get("quench_media", []):
			if row is Dictionary and (row as Dictionary).has("id"):
				quench_media[String((row as Dictionary)["id"])] = row
		for row: Variant in pd.get("tempers", []):
			if row is Dictionary and (row as Dictionary).has("id"):
				tempers[String((row as Dictionary)["id"])] = row
		for row: Variant in pd.get("stations", []):
			if row is Dictionary and (row as Dictionary).has("id"):
				stations[String((row as Dictionary)["id"])] = row

	# 3. data/crafting/cooking.json
	var cook_doc: Variant = _read_json("crafting/cooking.json")
	if cook_doc is Dictionary:
		var cd: Dictionary = cook_doc
		for row: Variant in cd.get("methods", []):
			if row is Dictionary and (row as Dictionary).has("id"):
				cook_methods[String((row as Dictionary)["id"])] = row
		for row: Variant in cd.get("dish_templates", []):
			if row is Dictionary and (row as Dictionary).has("id"):
				dish_templates[String((row as Dictionary)["id"])] = row
		for row: Variant in cd.get("drink_templates", []):
			if row is Dictionary and (row as Dictionary).has("id"):
				drink_templates[String((row as Dictionary)["id"])] = row
		for row: Variant in cd.get("buffs", []):
			if row is Dictionary and (row as Dictionary).has("id"):
				cook_buffs[String((row as Dictionary)["id"])] = row
		if cd.get("spoilage") is Dictionary:
			spoilage_cfg = (cd["spoilage"] as Dictionary).duplicate(true)

	# 4. data/crafting/ingredients.json
	var ing_doc: Variant = _read_json("crafting/ingredients.json")
	if ing_doc is Dictionary:
		for row: Variant in (ing_doc as Dictionary).get("ingredients", []):
			if row is Dictionary and (row as Dictionary).has("id"):
				ingredients[String((row as Dictionary)["id"])] = row

	# 5. data/crafting/cuisines.json
	var cui_doc: Variant = _read_json("crafting/cuisines.json")
	if cui_doc is Dictionary:
		var cmap: Variant = (cui_doc as Dictionary).get("cultures", {})
		if cmap is Dictionary:
			for cid: Variant in (cmap as Dictionary).keys():
				cuisines[String(cid)] = (cmap as Dictionary)[cid]

	# 6. data/combat/weapons.json
	var wpn_doc: Variant = _read_json("combat/weapons.json")
	if wpn_doc is Dictionary:
		var wd: Dictionary = wpn_doc
		for row: Variant in wd.get("melee", []):
			if row is Dictionary and (row as Dictionary).has("id"):
				weapons[String((row as Dictionary)["id"])] = row
		if wd.get("quality") is Dictionary:
			for qk: Variant in (wd["quality"] as Dictionary).keys():
				var qv: Variant = (wd["quality"] as Dictionary)[qk]
				if qv is Dictionary:
					quality_bands[String(qk)] = qv

	# 7. data/cultures/*.json (punishments & crime severity tables)
	for cid: String in CULTURE_IDS:
		var cdoc: Variant = _read_json("cultures/%s.json" % cid)
		if cdoc is Dictionary and (cdoc as Dictionary).get("law") is Dictionary:
			culture_laws[cid] = ((cdoc as Dictionary)["law"] as Dictionary).duplicate(true)

	# 8. data/dialogue/deed_surfacing.json (canonical deed judgement weights)
	var ddoc: Variant = _read_json("dialogue/deed_surfacing.json")
	if ddoc is Dictionary:
		var jblk: Variant = (ddoc as Dictionary).get("judgement", {})
		if jblk is Dictionary and (jblk as Dictionary).get("deeds") is Dictionary:
			deed_judgements = ((jblk as Dictionary)["deeds"] as Dictionary).duplicate(true)

	loaded = load_errors.is_empty()
	return validate_integrity()


func validate_integrity() -> Dictionary:
	var errs: Array[String] = load_errors.duplicate()
	if materials.size() < 40:
		errs.append("insufficient_materials:%d" % materials.size())
	if ingredients.size() < 40:
		errs.append("insufficient_ingredients:%d" % ingredients.size())
	if heat_sources.size() < 10:
		errs.append("insufficient_heat_sources:%d" % heat_sources.size())
	if quench_media.size() < 8:
		errs.append("insufficient_quench_media:%d" % quench_media.size())
	if stations.size() < 12:
		errs.append("insufficient_stations:%d" % stations.size())
	if dish_templates.size() < 10:
		errs.append("insufficient_dish_templates:%d" % dish_templates.size())
	if weapons.is_empty():
		errs.append("no_weapons_loaded")
	if culture_laws.size() != CULTURE_IDS.size():
		errs.append("culture_laws_incomplete:%d" % culture_laws.size())
	return {
		"ok": errs.is_empty(),
		"errors": errs,
		"counts": {
			"materials": materials.size(),
			"ingredients": ingredients.size(),
			"heat_sources": heat_sources.size(),
			"quench_media": quench_media.size(),
			"tempers": tempers.size(),
			"stations": stations.size(),
			"cook_methods": cook_methods.size(),
			"dish_templates": dish_templates.size(),
			"cook_buffs": cook_buffs.size(),
			"cuisines": cuisines.size(),
			"weapons": weapons.size(),
			"culture_laws": culture_laws.size(),
			"deed_judgements": deed_judgements.size(),
		},
	}


func resolve_quench_id(raw_id: String) -> String:
	var key := raw_id.strip_edges().to_lower()
	match key:
		"air": return "q.air"
		"oil": return "q.oil"
		"water": return "q.water"
		"brine": return "q.brine"
		"tallow", "fat": return "q.fat"
		"blood": return "q.blood"
		"holy_water": return "q.holy_water"
		"snow": return "q.snow"
		"spring_water": return "q.spring_water"
		_: return raw_id


func resolve_temper_id(raw_id: String) -> String:
	var key := raw_id.strip_edges().to_lower()
	match key:
		"none": return "t.none"
		"straw": return "t.straw"
		"bronze": return "t.bronze"
		"blue": return "t.blue"
		"grey": return "t.grey"
		_: return raw_id


func is_station_heat_legal(station_id: String, hs_id: String) -> bool:
	if not stations.has(station_id) or not heat_sources.has(hs_id):
		return false
	var hs: Dictionary = heat_sources[hs_id]
	if bool(hs.get("any_station", false)):
		return true
	var st: Dictionary = stations[station_id]
	var allowed: Array = st.get("heat_sources", [])
	return allowed.has(hs_id)


func quality_band_of(q_u8: int) -> String:
	if q_u8 < 64:
		return "crude"
	if q_u8 < 160:
		return "common"
	if q_u8 < 224:
		return "fine"
	return "masterwork"


func quality_multipliers(band: String) -> Dictionary:
	if quality_bands.has(band):
		return quality_bands[band]
	return {"dmg": 1.0, "durability": 1.0, "value": 1.0}


func get_material_props(material_id: String) -> Dictionary:
	if not materials.has(material_id):
		return {}
	var row: Dictionary = materials[material_id]
	var matter: Dictionary = row.get("matter", {})
	var props: Dictionary = matter.get("props", {})
	return props


func get_crime_severity(culture_id: String, deed_kind: String) -> int:
	var law: Dictionary = culture_laws.get(culture_id, culture_laws.get("hearthfolk", {}))
	var sev_map: Dictionary = law.get("crime_severity", {})
	var k := deed_kind.to_lower()
	match k:
		"theft", "pickpocket", "plant": return int(sev_map.get("theft", 2))
		"smuggling", "fence": return int(sev_map.get("smuggling", 1))
		"assault", "brawling", "wound": return int(sev_map.get("brawling", 1)) + 1
		"arson": return int(sev_map.get("arson", 4))
		"kill", "murder": return int(sev_map.get("murder", 5))
		"bribe": return 2
		"trespass": return 1
		_: return int(sev_map.get(k, 2))
