class_name HamletDataRoot
extends RefCounted
## Portable design-data root for the M3 Hamlet build (data/config, data/cultures, data/biomes, data/combat, ...).
## Resolution priority:
##   1. Explicit override via reset(override_dir) (used by tests and negative controls).
##   2. REALM_DATA_DIR environment variable (explicit override; fails fast if invalid).
##   3. <executable directory>/data (standalone exported release zip beside REALM_M3_Hamlet.exe).
##   4. <res://>/../../data (editor / repo checkout under spikes/hamlet/).
##   5. res://data (project-local bundle, if present).
## When none exist, returns the primary expected location (<exe>/data in exported builds, ../../data in editor)
## so missing_error() reports an actionable path.

const REQUIRED_DIRS := ["config", "cultures", "biomes"]
const REQUIRED_FILES := [
	"config/schema.json",
	"config/presets/old_empire.json",
	"cultures/_shared.json",
	"cultures/hearthfolk.json",
	"biomes/pine_upland.json",
]

static var _override := ""
static var _cached := ""


static func reset(override_dir := "") -> void:
	_override = override_dir.strip_edges()
	_cached = ""


static func clear_cache() -> void:
	_cached = ""


static func has_override() -> bool:
	return _override != "" or OS.get_environment("REALM_DATA_DIR").strip_edges() != ""


static func _dir_exists(p: String) -> bool:
	if p == "":
		return false
	if p.begins_with("res://") or p.begins_with("user://"):
		return DirAccess.open(p) != null
	return DirAccess.dir_exists_absolute(p)


static func dir() -> String:
	if _override != "":
		return _override.simplify_path()
	var env_dir := OS.get_environment("REALM_DATA_DIR").strip_edges()
	if env_dir != "":
		return env_dir.simplify_path()
	if _cached != "":
		return _cached
	var beside := OS.get_executable_path().get_base_dir().path_join("data").simplify_path()
	if _dir_exists(beside):
		_cached = beside
		return _cached
	var res_abs := ProjectSettings.globalize_path("res://").simplify_path()
	var repo := res_abs.path_join("../../data").simplify_path() if res_abs != "" else ""
	if _dir_exists(repo):
		_cached = repo
		return _cached
	if _dir_exists("res://data") or FileAccess.file_exists("res://data/config/schema.json"):
		_cached = "res://data"
		return _cached
	return beside if OS.has_feature("template") else (repo if repo != "" else beside)


static func path(rel: String) -> String:
	return dir().path_join(rel)


## Returns "" if the resolved data/ folder exists and contains all required M3 data files,
## or a clear one-line human-readable error string otherwise.
static func missing_error() -> String:
	var d := dir()
	if not _dir_exists(d):
		return "REALM Hamlet: missing data/ folder at %s (keep data/ beside REALM_M3_Hamlet.exe or set REALM_DATA_DIR)." % d
	for sub: String in REQUIRED_DIRS:
		var sp := d.path_join(sub)
		if not _dir_exists(sp):
			return "REALM Hamlet: incomplete data/ folder at %s (missing required directory %s/)." % [d, sub]
	for rel: String in REQUIRED_FILES:
		var fp := d.path_join(rel)
		if not FileAccess.file_exists(fp):
			return "REALM Hamlet: incomplete data/ folder at %s (missing required file %s)." % [d, rel]
	return ""
