class_name DataRoot
extends RefCounted
## Unified portable design-data root for RealmGDX (data/config, data/magic, data/surfacing, ...).
##
## Resolution priority (strict):
##   1. Explicit override via reset(override_dir)
##   2. REALM_DATA_DIR environment variable
##   3. <exe_dir>/data (standalone exported release zip beside the game executable)
##   4. (Editor / non-template builds ONLY) res://../data, then res://../../data
##   5. res://data (project-local bundle, if present)
##
## Backwards-compatible with existing `preload("res://core/data_root.gd")` callers
## (CombatData, MatterRegistry, PeopleData, InnEvening) as well as global `DataRoot`.

const CORE_DIRS := ["config", "magic", "surfacing"]
const CORE_FILES := [
	"config/schema.json",
	"magic/materials.json",
	"surfacing/channels.json",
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
		return is_instance_valid(DirAccess.open(p))
	return DirAccess.dir_exists_absolute(p)


## Ordered candidate directories for `dir()` (pure helper; template builds never crawl ../data or ../../data).
static func candidate_dirs(is_template: bool, exe_path: String, res_abs: String) -> Array[String]:
	var out: Array[String] = []
	var beside := exe_path.get_base_dir().path_join("data").simplify_path()
	out.append(beside)
	if not is_template:
		var ra := res_abs.simplify_path()
		if ra != "":
			out.append(ra.path_join("../data").simplify_path())
			out.append(ra.path_join("../../data").simplify_path())
	out.append("res://data")
	return out


static func dir() -> String:
	if _override != "":
		return _override.simplify_path()
	var env_dir := OS.get_environment("REALM_DATA_DIR").strip_edges()
	if env_dir != "":
		return env_dir.simplify_path()
	if _cached != "":
		return _cached

	var is_tmpl := OS.has_feature("template")
	var exe_p := OS.get_executable_path()
	var res_abs := "" if is_tmpl else ProjectSettings.globalize_path("res://")
	var cands := candidate_dirs(is_tmpl, exe_p, res_abs)
	for cand: String in cands:
		if cand == "res://data":
			if _dir_exists(cand) or FileAccess.file_exists("res://data/config/schema.json"):
				_cached = cand
				return _cached
		elif _dir_exists(cand):
			_cached = cand
			return _cached

	if is_tmpl:
		return cands[0]
	return cands[1] if cands.size() > 2 else cands[0]


static func path(rel: String) -> String:
	if rel == "":
		return dir()
	if rel.is_absolute_path() or rel.begins_with("res://") or rel.begins_with("user://"):
		return rel
	return dir().path_join(rel)


static func schema_path() -> String:
	return path("config/schema.json")


static func presets_dir() -> String:
	return path("config/presets")


static func preset_path(preset_name: String) -> String:
	var stem := preset_name.trim_suffix(".json")
	return presets_dir().path_join(stem + ".json")


static func surfacing_path() -> String:
	return path("surfacing/channels.json")


static func biomes_dir() -> String:
	return path("biomes")


## Loads and parses a JSON file relative to DataRoot (or an absolute/res:// path).
## Returns null when missing or invalid JSON.
##
## Layered (docs/prod/packs/DESIGN.md): when a theme override or an enabled data pack touches a file under
## data/, the merged document is returned. With nothing layered (the game as shipped) this is `load_core_json`.
static func load_json(rel: String) -> Variant:
	if DataPacks.is_active():
		var layered := DataPacks.overlaid_rel(path(rel))
		if layered != "":
			return DataPacks.load_json(layered)
	return load_core_json(rel)


## The file exactly as shipped, never layered. For the pack resolver itself and for tools that compare.
static func load_core_json(rel: String) -> Variant:
	var p := path(rel)
	if not FileAccess.file_exists(p):
		return null
	var raw := FileAccess.get_file_as_string(p)
	var parser := JSON.new()
	if parser.parse(raw) != OK:
		return null
	return parser.data


## Non-empty single-line human-readable error if the resolved data/ folder is missing or incomplete
## (suitable for printing to stderr and exiting with code 2).
static func missing_error(extra_required: Array = []) -> String:
	var d := dir()
	if not _dir_exists(d):
		return "REALM: missing data/ folder at %s (keep data/ beside the game executable or set REALM_DATA_DIR)." % d
	for sub: String in CORE_DIRS:
		var sp := d.path_join(sub)
		if not _dir_exists(sp):
			return "REALM: incomplete data/ folder at %s (missing required directory %s/)." % [d, sub]
	for req: String in CORE_FILES:
		var fp := d.path_join(req)
		if not FileAccess.file_exists(fp):
			return "REALM: incomplete data/ folder at %s (missing required file %s)." % [d, req]
	for item_v in extra_required:
		var item := String(item_v).strip_edges()
		if item == "":
			continue
		if item.ends_with("/"):
			var sub_dir := item.trim_suffix("/")
			if not _dir_exists(d.path_join(sub_dir)):
				return "REALM: incomplete data/ folder at %s (missing required directory %s/)." % [d, sub_dir]
		else:
			var ep := d.path_join(item)
			if not FileAccess.file_exists(ep) and not _dir_exists(ep):
				return "REALM: incomplete data/ folder at %s (missing required file %s)." % [d, item]
	return ""
