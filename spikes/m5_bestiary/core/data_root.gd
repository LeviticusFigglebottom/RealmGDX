extends RefCounted
## Portable resolver for the repository's canonical `data/` directory from inside `spikes/m5_bestiary/`.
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
		push_error("REALM: no data folder beside the executable (%s); falling back to %s" % [beside, repo])
	_dir = repo
	return _dir


static func missing_error() -> String:
	var d := dir()
	if not DirAccess.dir_exists_absolute(d):
		return "REALM: data folder not found at %s" % d
	for req: String in [
		"monsters/_index.json",
		"monsters/species.json",
		"monsters/archetypes.json",
		"monsters/bodies.json",
		"monsters/behaviours.json",
		"monsters/sim_responses.json",
		"monsters/lairs.json",
		"monsters/ecology.json",
		"monsters/materials.json",
		"monsters/palette.json",
		"monsters/tribes.json",
		"monsters/spawn_rows.json",
	]:
		var p := d.path_join(req)
		if not FileAccess.file_exists(p):
			return "REALM: missing required monster data file %s" % p
	return ""
