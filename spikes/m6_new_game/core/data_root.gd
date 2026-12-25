class_name M6DataRoot
extends RefCounted
## Portable data-root helper locating the repository's `data/` directory from `spikes/m6_new_game/`.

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
	_dir = repo
	return _dir


static func config_dir() -> String:
	return dir().path_join("config")


static func schema_path() -> String:
	return config_dir().path_join("schema.json")


static func presets_dir() -> String:
	return config_dir().path_join("presets")


static func preset_path(preset_name: String) -> String:
	var stem := preset_name.trim_suffix(".json")
	return presets_dir().path_join(stem + ".json")


static func biomes_index_path() -> String:
	return dir().path_join("biomes/_index.json")


static func cultures_index_path() -> String:
	return dir().path_join("cultures/_index.json")


static func missing_error() -> String:
	var d := dir()
	if not DirAccess.dir_exists_absolute(d):
		return "REALM M6 New Game: data folder not found at %s" % d
	for req: String in [
		"config/schema.json",
		"config/presets/old_empire.json",
		"config/presets/daggerfall_classic.json",
		"config/presets/dark_age.json",
		"config/presets/free_cities.json",
		"config/presets/frontier_colonies.json",
		"config/presets/shattered_provinces.json",
		"biomes/_index.json",
		"cultures/_index.json",
	]:
		var p := d.path_join(req)
		if not FileAccess.file_exists(p):
			return "REALM M6 New Game: missing required data file %s" % p
	return ""
