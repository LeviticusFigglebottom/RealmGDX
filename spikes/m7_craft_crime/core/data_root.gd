class_name M7DataRoot
extends RefCounted
## Portable data root resolver for spikes/m7_craft_crime.
## Resolves the repository's `data/` directory cleanly whether running from:
##   - an exported build (`<exe_dir>/data`),
##   - a top-level Godot project (`res://../data`), or
##   - a spike project two levels deep (`res://../../data`).

static var _dir := ""


static func reset(override_dir := "") -> void:
	_dir = override_dir


static func dir() -> String:
	if _dir != "":
		return _dir
	if OS.has_feature("template"):
		var beside := OS.get_executable_path().get_base_dir().path_join("data").simplify_path()
		if DirAccess.dir_exists_absolute(beside):
			_dir = beside
			return _dir
	var base := ProjectSettings.globalize_path("res://")
	for rel: String in ["../data", "../../data", "../../../data"]:
		var cand := base.path_join(rel).simplify_path()
		if DirAccess.dir_exists_absolute(cand) and FileAccess.file_exists(cand.path_join("crafting/materials.json")):
			_dir = cand
			return _dir
	_dir = base.path_join("../../data").simplify_path()
	return _dir


static func missing_error() -> String:
	var d := dir()
	if not DirAccess.dir_exists_absolute(d):
		return "M7_CRAFT_CRIME: data root not found at %s" % d
	for req: String in [
		"crafting/materials.json",
		"crafting/processes.json",
		"crafting/cooking.json",
		"crafting/ingredients.json",
		"crafting/cuisines.json",
		"combat/weapons.json",
		"cultures/hearthfolk.json",
		"dialogue/deed_surfacing.json",
	]:
		var p := d.path_join(req)
		if not FileAccess.file_exists(p):
			return "M7_CRAFT_CRIME: incomplete data root (missing %s)" % p
	return ""
