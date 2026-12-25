class_name CultureDress
extends RefCounted
## Read-only access to the culture data the assembler needs: `dress` (CULTURES.md §8), `trait_means`,
## `heraldry`, `values`, and `body`. Resolves via canonical DataRoot (`data/cultures/`).
## Call `set_dir()` to override explicitly. The cache is filled once and never mutated afterwards
## (pure data, safe to share between players).

const FALLBACK := &"hearthfolk"

static var _dir_override := ""
static var _cache := {}
## Workers read this too: a cache several threads write without a lock is freed twice or read half made.
static var _lock := Mutex.new()
static var _people_cache: Array[StringName] = []


static func set_dir(path: String) -> void:
	var zzt := Time.get_ticks_usec()
	_lock.lock()
	zzt = LoadTrace.zz(zzt, "culture_dress.gd set_dir:19")
	_dir_override = path
	zzt = LoadTrace.zz(zzt, "culture_dress.gd set_dir:20")
	_cache.clear()
	zzt = LoadTrace.zz(zzt, "culture_dress.gd set_dir:21")
	_people_cache.clear()
	zzt = LoadTrace.zz(zzt, "culture_dress.gd set_dir:22")
	_lock.unlock()


static func data_dir() -> String:
	var zzt := Time.get_ticks_usec()
	if _dir_override != "":
		return _dir_override if _dir_override.ends_with("/") else _dir_override + "/"
	zzt = LoadTrace.zz(zzt, "culture_dress.gd data_dir:28")
	var p := DataRoot.path("cultures")
	zzt = LoadTrace.zz(zzt, "culture_dress.gd data_dir:29")
	return p if p.ends_with("/") else p + "/"


static func _load_raw(id: StringName) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := String(id)
	zzt = LoadTrace.zz(zzt, "culture_dress.gd _load_raw:34")
	if s == "" or s.begins_with("_") or s.contains("/") or s.contains("\\"):
		return {}
	zzt = LoadTrace.zz(zzt, "culture_dress.gd _load_raw:36")
	var path := data_dir() + s + ".json"
	zzt = LoadTrace.zz(zzt, "culture_dress.gd _load_raw:37")
	var layered := DataPacks.overlaid_rel(path)
	zzt = LoadTrace.zz(zzt, "culture_dress.gd _load_raw:38")
	if layered != "":
		# Layered read (docs/prod/packs/DESIGN.md): a theme override or a data pack touches this file.
		var merged: Variant = DataPacks.load_json(layered)
		return merged if merged is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "culture_dress.gd _load_raw:42")
	if not FileAccess.file_exists(path):
		return {}
	zzt = LoadTrace.zz(zzt, "culture_dress.gd _load_raw:44")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	zzt = LoadTrace.zz(zzt, "culture_dress.gd _load_raw:45")
	return parsed if parsed is Dictionary else {}


static func get_culture(id: StringName) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	_lock.lock()
	zzt = LoadTrace.zz(zzt, "culture_dress.gd get_culture:50")
	var d := _culture_locked(id)
	zzt = LoadTrace.zz(zzt, "culture_dress.gd get_culture:51")
	_lock.unlock()
	zzt = LoadTrace.zz(zzt, "culture_dress.gd get_culture:52")
	return d


static func _culture_locked(id: StringName) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _cache.has(id):
		return _cache[id]
	zzt = LoadTrace.zz(zzt, "culture_dress.gd _culture_locked:58")
	var raw := _load_raw(id)
	zzt = LoadTrace.zz(zzt, "culture_dress.gd _culture_locked:59")
	var d: Dictionary = raw if str(raw.get("kind", "")) == "people" else {}
	zzt = LoadTrace.zz(zzt, "culture_dress.gd _culture_locked:60")
	if d.is_empty() and id != FALLBACK:
		CultureRegistry.say_plain(String(id), "how it dresses")
		d = _culture_locked(FALLBACK)
	zzt = LoadTrace.zz(zzt, "culture_dress.gd _culture_locked:63")
	_cache[id] = d
	zzt = LoadTrace.zz(zzt, "culture_dress.gd _culture_locked:64")
	return d


static func dress(id: StringName) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var v: Variant = get_culture(id).get("dress", {})
	zzt = LoadTrace.zz(zzt, "culture_dress.gd dress:69")
	return v if v is Dictionary else {}


static func heraldry(id: StringName) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var v: Variant = get_culture(id).get("heraldry", {})
	zzt = LoadTrace.zz(zzt, "culture_dress.gd heraldry:74")
	return v if v is Dictionary else {}


static func values(id: StringName) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var v: Variant = get_culture(id).get("values", {})
	zzt = LoadTrace.zz(zzt, "culture_dress.gd values:79")
	return v if v is Dictionary else {}


const TRAIT_ORDER: Array[StringName] = [&"bold", &"kind", &"honest", &"greedy", &"pious", &"ambitious", &"loyal", &"hot"]


static func trait_means(id: StringName) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var raw: Variant = get_culture(id).get("trait_means", [])
	zzt = LoadTrace.zz(zzt, "culture_dress.gd trait_means:87")
	if raw is Dictionary:
		return raw
	zzt = LoadTrace.zz(zzt, "culture_dress.gd trait_means:89")
	var out := {}
	zzt = LoadTrace.zz(zzt, "culture_dress.gd trait_means:90")
	if raw is Array:
		var arr: Array = raw
		for i in mini(arr.size(), TRAIT_ORDER.size()):
			out[String(TRAIT_ORDER[i])] = float(arr[i])
	zzt = LoadTrace.zz(zzt, "culture_dress.gd trait_means:94")
	return out


## Resolve String | StringName | int culture spec to a valid `kind == "people"` culture StringName.
## Rejects non-people files (e.g. goblin_warren), `_`-prefixed shared metadata, and null/unknown ids.
static func resolve_id(spec: Variant) -> StringName:
	var zzt := Time.get_ticks_usec()
	if typeof(spec) == TYPE_NIL:
		return FALLBACK
	zzt = LoadTrace.zz(zzt, "culture_dress.gd resolve_id:102")
	var all := people_cultures()
	zzt = LoadTrace.zz(zzt, "culture_dress.gd resolve_id:103")
	if spec is int or spec is float:
		if all.is_empty():
			return FALLBACK
		return all[posmod(roundi(float(spec)), all.size())]
	zzt = LoadTrace.zz(zzt, "culture_dress.gd resolve_id:107")
	if not (spec is String or spec is StringName):
		return FALLBACK
	zzt = LoadTrace.zz(zzt, "culture_dress.gd resolve_id:109")
	var s := String(spec).strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "culture_dress.gd resolve_id:110")
	if s == "" or s.begins_with("_") or s.contains("/") or s.contains("\\"):
		return FALLBACK
	zzt = LoadTrace.zz(zzt, "culture_dress.gd resolve_id:112")
	var id := StringName(s)
	zzt = LoadTrace.zz(zzt, "culture_dress.gd resolve_id:113")
	if id in all:
		return id
	zzt = LoadTrace.zz(zzt, "culture_dress.gd resolve_id:115")
	CultureRegistry.say_plain(s, "how it dresses")
	zzt = LoadTrace.zz(zzt, "culture_dress.gd resolve_id:116")
	return FALLBACK


## The human cultures (kind = people), sorted by id.
static func people_cultures() -> Array[StringName]:
	var zzt := Time.get_ticks_usec()
	_lock.lock()
	zzt = LoadTrace.zz(zzt, "culture_dress.gd people_cultures:122")
	var out := _people_locked()
	zzt = LoadTrace.zz(zzt, "culture_dress.gd people_cultures:123")
	_lock.unlock()
	zzt = LoadTrace.zz(zzt, "culture_dress.gd people_cultures:124")
	return out


static func _people_locked() -> Array[StringName]:
	var zzt := Time.get_ticks_usec()
	if not _people_cache.is_empty():
		return _people_cache.duplicate()
	zzt = LoadTrace.zz(zzt, "culture_dress.gd _people_locked:130")
	var seen := {}
	zzt = LoadTrace.zz(zzt, "culture_dress.gd _people_locked:131")
	var out: Array[StringName] = []
	zzt = LoadTrace.zz(zzt, "culture_dress.gd _people_locked:132")
	var dpath := data_dir()
	zzt = LoadTrace.zz(zzt, "culture_dress.gd _people_locked:133")
	var files: PackedStringArray = DataPacks.files_at(dpath)
	zzt = LoadTrace.zz(zzt, "culture_dress.gd _people_locked:134")
	for raw_f: String in files:
		var f := raw_f.trim_suffix(".remap")
		if f.begins_with("_") or not f.ends_with(".json"):
			continue
		var id := StringName(f.get_basename())
		if seen.has(id):
			continue
		seen[id] = true
		var raw := _load_raw(id)
		if str(raw.get("kind", "")) == "people":
			_cache[id] = raw
			out.append(id)
	# by text: a bare sort() orders StringNames by where they lie in memory, which differs from run to run and between
	# machines, and resolve_id(int) picks by position in this list
	zzt = LoadTrace.zz(zzt, "culture_dress.gd _people_locked:148")
	out.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	zzt = LoadTrace.zz(zzt, "culture_dress.gd _people_locked:149")
	_people_cache = out
	zzt = LoadTrace.zz(zzt, "culture_dress.gd _people_locked:150")
	return out.duplicate()
