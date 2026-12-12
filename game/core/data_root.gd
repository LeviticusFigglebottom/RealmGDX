extends RefCounted
## Where the design data (the repo's data/ folder: materials, combat, people, dialogue, config) is read from.
##   - an exported build reads <folder of the exe>/data, so a release zip carries data/ beside REALM_M2.exe and
##     runs from wherever it is unzipped (M2 recheck: the export read res://../data, i.e. the folder ABOVE the
##     exe, and a zip of _out alone crashed on load);
##   - the editor binary (tests, Play_M2.bat) reads res://../data: data/ next to game/ in the repo.
## An exported build with no data/ beside it falls back to res://../data and reports the folder it looked in.
## Used by CombatData, MatterRegistry and PeopleData (preload this file; it has no class_name).

static var _dir := ""


static func reset(override_dir := "") -> void:
	_dir = override_dir


static func dir() -> String:
	if _dir != "":
		return _dir
	var repo := ProjectSettings.globalize_path("res://").path_join("../data").simplify_path()
	if OS.has_feature("template"):
		var beside := OS.get_executable_path().get_base_dir().path_join("data")
		if DirAccess.dir_exists_absolute(beside):
			_dir = beside
			return _dir
		push_error("REALM: no data folder beside the game (%s); trying %s" % [beside, repo])
	_dir = repo
	return _dir


## Non-empty human-readable error if the resolved data/ folder is missing or incomplete.
static func missing_error() -> String:
	var d := dir()
	if not DirAccess.dir_exists_absolute(d):
		return "REALM: no data folder found at %s (keep the data/ folder beside the game)." % d
	for req: String in ["magic/materials.json", "config/schema.json"]:
		var p := d.path_join(req)
		if not FileAccess.file_exists(p):
			return "REALM: data folder incomplete (missing %s)." % p
	return ""
