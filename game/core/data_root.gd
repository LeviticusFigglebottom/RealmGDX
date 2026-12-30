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
static var _override_clean := ""
static var _cached := ""
static var _env_checked := false
static var _env_dir := ""
## Workers ask for the folder too, and at a load all of them at once, as its first callers. A String written by several threads
## without a lock is freed twice (crash in dir(), 3 of 5 loads of the plants), so _cached is only touched under this.
static var _cached_lock := Mutex.new()
static var _shared := {}                 # "<folder>" -> {rel -> document} (shared_json); under _cached_lock
static var shared_version := 0           # goes up on clear_cache / forget_shared
static var files_read := 0               # documents read from the disk since the start: nothing that runs every frame may add to it


static func reset(override_dir := "") -> void:
	_cached_lock.lock()
	_override = override_dir.strip_edges()
	_override_clean = _override.simplify_path() if _override != "" else ""
	_cached = ""
	_env_checked = false
	_env_dir = ""
	_shared.clear()
	shared_version += 1
	_cached_lock.unlock()


static func clear_cache() -> void:
	_cached_lock.lock()
	_cached = ""
	_env_checked = false
	_env_dir = ""
	_shared.clear()
	shared_version += 1
	_cached_lock.unlock()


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


static func _dir_locked() -> String:
	if _override_clean != "":
		return _override_clean
	if not _env_checked:
		var env_raw := OS.get_environment("REALM_DATA_DIR").strip_edges()
		_env_dir = env_raw.simplify_path() if env_raw != "" else ""
		_env_checked = true
	if _env_dir != "":
		return _env_dir
	if _cached == "":
		_cached = _find_dir()
	return _cached if _cached != "" else _fallback_dir()


static func dir() -> String:
	_cached_lock.lock()
	var found := _dir_locked()
	_cached_lock.unlock()
	return found


static func _candidates() -> Array[String]:
	var is_tmpl := OS.has_feature("template")
	var exe_p := OS.get_executable_path()
	var res_abs := "" if is_tmpl else ProjectSettings.globalize_path("res://")
	return candidate_dirs(is_tmpl, exe_p, res_abs)


## The first candidate that is there, or "" (then nothing is kept, and the next call looks again).
static func _find_dir() -> String:
	for cand: String in _candidates():
		if cand == "res://data":
			if _dir_exists(cand) or FileAccess.file_exists("res://data/config/schema.json"):
				return cand
		elif _dir_exists(cand):
			return cand
	return ""


static func _fallback_dir() -> String:
	var cands := _candidates()
	if OS.has_feature("template"):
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
	var p := presets_dir().path_join(stem + ".json")
	if not FileAccess.file_exists(p):      # V173: a pack's own preset, handed over whole; with the pack off, the one a save brought
		var packs := (load("res://core/pack_presets.gd") as GDScript).call(&"path_of", stem) as String
		return packs if packs != "" else p
	return p


static func surfacing_path() -> String:
	return path("surfacing/channels.json")


static func biomes_dir() -> String:
	return path("biomes")


## Every land id a rule may name, sorted: the registry's (data/biomes/_index.json) with what packs and the country add. The one
## list for whoever checks a rule (GameSession, ConfigOverrideValidator).
static func biome_ids() -> Array[String]:
	var out: Array[String] = []
	var idx: Variant = load_json("biomes/_index.json")
	for e: Variant in (idx as Dictionary).get("biomes", []) if idx is Dictionary else []:
		if e is Dictionary and String((e as Dictionary).get("id", "")) != "" and not out.has(String((e as Dictionary)["id"])):
			out.append(String((e as Dictionary)["id"]))
	out.sort()
	return out


## Loads and parses a JSON file relative to DataRoot (or an absolute/res:// path).
## Returns null when missing or invalid JSON.
##
## Layered (docs/prod/packs/DESIGN.md): when a theme override or an enabled data pack touches a file under
## data/, the merged document is returned. With nothing layered (the game as shipped) this is `load_core_json`.
static func load_json(rel: String) -> Variant:
	if DataPacks.is_active():
		var layered := DataPacks.overlaid_rel(path(rel))
		if layered != "":
			return _with_country(rel, DataPacks.load_json(layered))
	return _with_country(rel, load_core_json(rel))


## `load_json(rel)` read and parsed once, for tables that rules ask again and again, some of them every frame: callers read it and never
## change it. Another data folder has its own; another theme or set of packs (DataPacks.configure, reset, set_active_theme) starts anew.
static func shared_json(rel: String) -> Variant:
	_cached_lock.lock()
	var d := _dir_locked()
	var bucket: Variant = _shared.get(d, null)
	if bucket is Dictionary and (bucket as Dictionary).has(rel):
		var hit: Variant = (bucket as Dictionary)[rel]
		_cached_lock.unlock()
		return hit
	var asked := shared_version
	_cached_lock.unlock()
	var v: Variant = load_json(rel)
	if typeof(v) != TYPE_NIL:                 # (workers ask too: no open operator, tools/op_lint)
		_cached_lock.lock()
		if asked != shared_version:             # let go meanwhile (another theme, other packs): what was read is nobody's
			_cached_lock.unlock()
			return v
		var b2: Variant = _shared.get(d, null)
		if not (b2 is Dictionary):
			b2 = {}
			_shared[d] = b2
		(b2 as Dictionary)[rel] = v
		_cached_lock.unlock()
	return v


static func forget_shared() -> void:
	_cached_lock.lock()
	_shared.clear()
	shared_version += 1
	_cached_lock.unlock()


# ------------------------------------------------------------------ the country's own biomes

## Whether the journey being played (at the title: the next one) has the country round Belorgard: RegionSwitch, the one switch.
static func country_on() -> bool:
	return RegionSwitch.on()


## The country knows biomes the registry (data/biomes) does not list (data/world/region_registry.json, region_biomes/<id>.json). The
## Chronicle reads the registry itself, so what it made of a seed, and every world saved, stays as it was. With the country on every
## system that asks for the list gets them too; a single one is found by its id at any time.
static func _with_country(rel: String, doc: Variant) -> Variant:
	if not rel.contains("biomes/"):
		return doc
	var p := path(rel)
	if p.get_base_dir().simplify_path() != biomes_dir().simplify_path():
		return doc
	if p.get_file() == "_index.json":
		if country_on() and doc is Dictionary:
			var out := (doc as Dictionary).duplicate()      # a layered document is the resolver's own
			var list: Array = (out.get("biomes", []) as Array).duplicate()
			var known := list.map(func(e: Variant) -> String: return String((e as Dictionary).get("id", "")) if e is Dictionary else "")
			for e: Variant in country_registry().get("add", []):
				if not String((e as Dictionary).get("id", "")) in known:      # a pack may list one of them itself
					list.append(e)
			out["biomes"] = list
			return out
		return doc
	if typeof(doc) == TYPE_NIL and not p.get_file().begins_with("_"):
		return load_json("world/region_biomes/" + p.get_file())      # layered like any other: a pack changes them there
	return doc


## For readers that open a biome's file by its path: the country's own copy when data/biomes has none.
static func biome_file(p: String) -> String:
	if FileAccess.file_exists(p) or p.get_base_dir().get_file() != "biomes":
		return p
	var own := p.get_base_dir().get_base_dir().path_join("world/region_biomes").path_join(p.get_file())
	return own if FileAccess.file_exists(own) else p


## data/world/region_registry.json: {add: registry entries, placement: {id: wider envelopes}}.
static func country_registry() -> Dictionary:
	var v: Variant = load_json("world/region_registry.json")
	return v if v is Dictionary else {}


## The file exactly as shipped, never layered. For the pack resolver itself and for tools that compare.
static func load_core_json(rel: String) -> Variant:
	var p := path(rel)
	if not FileAccess.file_exists(p):
		return null
	_cached_lock.lock()
	files_read += 1
	_cached_lock.unlock()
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
