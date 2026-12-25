class_name M7DataRoot
extends RefCounted
## Portable data-root helper locating the repository's `data/` directory from `spikes/m7_progression/`.

static var _dir := ""


static func reset(override_dir := "") -> void:
	_dir = override_dir


static func dir() -> String:
	if _dir != "":
		return _dir
	if OS.has_feature("template"):
		var beside := OS.get_executable_path().get_base_dir().path_join("data")
		if DirAccess.dir_exists_absolute(beside):
			_dir = beside
			return _dir
	var one_up := ProjectSettings.globalize_path("res://").path_join("../data").simplify_path()
	if DirAccess.dir_exists_absolute(one_up):
		_dir = one_up
		return _dir
	var two_up := ProjectSettings.globalize_path("res://").path_join("../../data").simplify_path()
	_dir = two_up
	return _dir


static func path_of(rel: String) -> String:
	return dir().path_join(rel)


static func load_json(rel: String) -> Variant:
	var p := path_of(rel)
	if not FileAccess.file_exists(p):
		return null
	var text := FileAccess.get_file_as_string(p)
	return JSON.parse_string(text)


static func missing_error() -> String:
	var d := dir()
	if not DirAccess.dir_exists_absolute(d):
		return "REALM M7 Progression: data folder not found at %s" % d
	for req: String in [
		"combat/families.json",
		"combat/weapons.json",
		"combat/perks.json",
		"combat/stances.json",
		"themes/fantasy/combat/styles.json",
		"dialogue/deed_surfacing.json",
		"config/schema.json",
	]:
		var p := d.path_join(req)
		if not FileAccess.file_exists(p):
			return "REALM M7 Progression: missing required data file %s" % p
	return ""
