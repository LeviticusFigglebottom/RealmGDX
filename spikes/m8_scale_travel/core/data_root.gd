class_name M8DataRoot
extends RefCounted
## Portable data-root helper locating the repository's `data/` directory from `spikes/m8_scale_travel/`.
## Read-only access to schema, presets, biomes (`data/biomes/*.json`), and structures metadata.

static var _dir := ""


static func reset(override_dir := "") -> void:
	_dir = override_dir


static func dir() -> String:
	if _dir != "":
		return _dir
	var repo := ProjectSettings.globalize_path("res://").path_join("../../data").simplify_path()
	if OS.has_feature("template"):
		var beside := OS.get_executable_path().get_base_dir().path_join("data")
		if DirAccess.dir_exists_absolute(beside):
			_dir = beside
			return _dir
	if not DirAccess.dir_exists_absolute(repo):
		var alt := ProjectSettings.globalize_path("res://").path_join("../data").simplify_path()
		if DirAccess.dir_exists_absolute(alt):
			_dir = alt
			return _dir
	_dir = repo
	return _dir


static func config_dir() -> String:
	return dir().path_join("config")


static func schema_path() -> String:
	return config_dir().path_join("schema.json")


static func preset_path(preset_name: String) -> String:
	var stem := preset_name.trim_suffix(".json")
	return config_dir().path_join("presets").path_join(stem + ".json")


static func biomes_dir() -> String:
	return dir().path_join("biomes")


static func biomes_index_path() -> String:
	return biomes_dir().path_join("_index.json")


static func biome_file_path(biome_id: String) -> String:
	return biomes_dir().path_join(biome_id + ".json")


static func load_json_file(abs_path: String) -> Dictionary:
	if not FileAccess.file_exists(abs_path):
		return {}
	var raw := FileAccess.get_file_as_string(abs_path)
	var parsed: Variant = JSON.parse_string(raw)
	if parsed is Dictionary:
		return parsed
	return {}


## Loads the complete biome registry from `data/biomes/_index.json` and each `data/biomes/<id>.json`.
## Returns Dictionary keyed by biome_id -> full parsed biome dictionary.
static func load_biomes_catalog() -> Dictionary:
	var idx := load_json_file(biomes_index_path())
	var out: Dictionary = {}
	if not idx.has("biomes") or not (idx["biomes"] is Array):
		return out
	for entry_v in (idx["biomes"] as Array):
		if not (entry_v is Dictionary):
			continue
		var entry: Dictionary = entry_v
		var bid := String(entry.get("id", ""))
		if bid.is_empty():
			continue
		var full := load_json_file(biome_file_path(bid))
		if not full.is_empty() and String(full.get("id", "")) == bid:
			out[bid] = full
	return out


## Returns sorted surface biome IDs rolled out by M8 (`v1`, `M4`, `M8`) and verified in `data/biomes/*.json`.
static func m8_surface_biome_ids(catalog: Dictionary) -> Array[String]:
	var ids: Array[String] = []
	for bid_v in catalog.keys():
		var bid := String(bid_v)
		var b: Dictionary = catalog[bid]
		var rollout := String(b.get("rollout", ""))
		var placement: Dictionary = b.get("placement", {}) if b.get("placement") is Dictionary else {}
		var layer := String(placement.get("layer", "surface"))
		if layer == "surface" and (rollout == "v1" or rollout == "M4" or rollout == "M8"):
			ids.append(bid)
	ids.sort()
	return ids


static func missing_error() -> String:
	var d := dir()
	if not DirAccess.dir_exists_absolute(d):
		return "REALM M8 Scale & Travel: data folder not found at %s" % d
	for req: String in [
		"config/schema.json",
		"config/presets/old_empire.json",
		"biomes/_index.json",
		"biomes/temperate_meadow.json",
		"biomes/alpine.json",
		"biomes/lakeland.json",
	]:
		var p := d.path_join(req)
		if not FileAccess.file_exists(p):
			return "REALM M8 Scale & Travel: missing required data file %s" % p
	return ""
