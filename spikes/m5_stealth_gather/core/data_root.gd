extends RefCounted
## Portable resolver for the repository's canonical `data/` directory from inside `spikes/m5_stealth_gather/`.
## Reads `../../data` in the repo layout (or `<exe_dir>/data` in an exported template build).
## Preload this file; it intentionally defines no class_name to mirror `game/core/data_root.gd`.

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
		push_error("REALM: no data folder beside executable (%s); falling back to %s" % [beside, repo])
	_dir = repo
	return _dir


static func missing_error() -> String:
	var d := dir()
	if not DirAccess.dir_exists_absolute(d):
		return "REALM: data folder not found at %s" % d
	for req: String in [
		"crafting/materials.json",
		"crafting/ingredients.json",
		"monsters/species.json",
		"biomes/temperate_meadow.json",
		"biomes/mixed_forest.json",
		"biomes/pine_upland.json",
		"biomes/lakeland.json",
		"biomes/deepwood.json",
		"biomes/underdeep.json",
	]:
		var p := d.path_join(req)
		if not FileAccess.file_exists(p):
			return "REALM: missing required stealth/gather data file %s" % p
	return ""
