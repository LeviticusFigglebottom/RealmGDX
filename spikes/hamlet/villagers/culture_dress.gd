class_name CultureDress
extends RefCounted
## Read-only access to the culture data the assembler needs: `dress` (CULTURES.md §8), `trait_means`,
## `heraldry`, `values`, and `body`. Resolves spike-local `res://data/cultures/` first, then
## `DataRoot`-compatible repo (`res://../data/cultures/`) or `<exe>/data/cultures/` paths so moving
## `villagers/*.gd` into `game/` works without code edits. Call `set_dir()` to override explicitly.
## The cache is filled once and never mutated afterwards (pure data, safe to share between players).

const DEFAULT_DIR := "res://data/cultures/"
const FALLBACK := &"hearthfolk"

static var _dir_override := ""
static var _resolved_dir := ""
static var _cache := {}
static var _people_cache: Array[StringName] = []


static func set_dir(path: String) -> void:
	_dir_override = path
	_resolved_dir = ""
	_cache.clear()
	_people_cache.clear()


static func data_dir() -> String:
	if _dir_override != "":
		return _dir_override if _dir_override.ends_with("/") else _dir_override + "/"
	if _resolved_dir != "":
		return _resolved_dir
	if FileAccess.file_exists(DEFAULT_DIR + "hearthfolk.json"):
		_resolved_dir = DEFAULT_DIR
		return _resolved_dir
	if OS.has_feature("template"):
		var beside := OS.get_executable_path().get_base_dir().path_join("data/cultures")
		if DirAccess.dir_exists_absolute(beside):
			_resolved_dir = beside + "/"
			return _resolved_dir
	var repo := ProjectSettings.globalize_path("res://").path_join("../data/cultures").simplify_path()
	if DirAccess.dir_exists_absolute(repo):
		_resolved_dir = repo + "/"
		return _resolved_dir
	var repo2 := ProjectSettings.globalize_path("res://").path_join("../../data/cultures").simplify_path()
	if DirAccess.dir_exists_absolute(repo2):
		_resolved_dir = repo2 + "/"
		return _resolved_dir
	_resolved_dir = DEFAULT_DIR
	return _resolved_dir


static func _load_raw(id: StringName) -> Dictionary:
	var s := String(id)
	if s == "" or s.begins_with("_") or s.contains("/") or s.contains("\\"):
		return {}
	var path := data_dir() + s + ".json"
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


static func get_culture(id: StringName) -> Dictionary:
	if _cache.has(id):
		return _cache[id]
	var raw := _load_raw(id)
	var d: Dictionary = raw if raw.get("kind", "") == "people" else {}
	if d.is_empty() and id != FALLBACK:
		d = get_culture(FALLBACK)
	_cache[id] = d
	return d


static func dress(id: StringName) -> Dictionary:
	var v: Variant = get_culture(id).get("dress", {})
	return v if v is Dictionary else {}


static func heraldry(id: StringName) -> Dictionary:
	var v: Variant = get_culture(id).get("heraldry", {})
	return v if v is Dictionary else {}


static func values(id: StringName) -> Dictionary:
	var v: Variant = get_culture(id).get("values", {})
	return v if v is Dictionary else {}


const TRAIT_ORDER: Array[StringName] = [&"bold", &"kind", &"honest", &"greedy", &"pious", &"ambitious", &"loyal", &"hot"]


static func trait_means(id: StringName) -> Dictionary:
	var raw: Variant = get_culture(id).get("trait_means", [])
	if raw is Dictionary:
		return raw
	var out := {}
	if raw is Array:
		var arr: Array = raw
		for i in mini(arr.size(), TRAIT_ORDER.size()):
			out[String(TRAIT_ORDER[i])] = float(arr[i])
	return out


## Resolve String | StringName | int culture spec to a valid `kind == "people"` culture StringName.
## Rejects non-people files (e.g. goblin_warren), `_`-prefixed shared metadata, and null/unknown ids.
static func resolve_id(spec: Variant) -> StringName:
	if spec == null:
		return FALLBACK
	var all := people_cultures()
	if spec is int or spec is float:
		if all.is_empty():
			return FALLBACK
		return all[posmod(roundi(float(spec)), all.size())]
	if not (spec is String or spec is StringName):
		return FALLBACK
	var s := String(spec).strip_edges().to_lower()
	if s == "" or s.begins_with("_") or s.contains("/") or s.contains("\\"):
		return FALLBACK
	var id := StringName(s)
	if id in all:
		return id
	return FALLBACK


## The human cultures (kind = people), sorted by id.
static func people_cultures() -> Array[StringName]:
	if not _people_cache.is_empty():
		return _people_cache.duplicate()
	var seen := {}
	var out: Array[StringName] = []
	var dpath := data_dir()
	var files: PackedStringArray = DirAccess.get_files_at(dpath)
	for raw_f: String in files:
		var f := raw_f.trim_suffix(".remap")
		if f.begins_with("_") or not f.ends_with(".json"):
			continue
		var id := StringName(f.get_basename())
		if seen.has(id):
			continue
		seen[id] = true
		var raw := _load_raw(id)
		if raw.get("kind", "") == "people":
			_cache[id] = raw
			out.append(id)
	out.sort()
	_people_cache = out
	return out.duplicate()
