class_name PeopleData
extends RefCounted
## JSON loading for people/ and dialogue/. Data root = the repo's data/ folder next to game/ (same convention as
## combat/combat_data.gd); local data = res://people/data. Results are cached per path.
const DataRoot := preload("res://core/data_root.gd")

static var root_override := ""
static var _cache: Dictionary = {}
## Workers read this too: a cache several threads write without a lock is freed twice or read half made.
static var _lock := Mutex.new()


static func root() -> String:
	if root_override != "":
		return root_override
	return DataRoot.dir()


## Loads `<data root>/<rel>`.
## Layered (docs/prod/packs/DESIGN.md): when a theme override or a data pack touches the file, DataPacks
## supplies the merged document (cached under the same key); otherwise the file is read as before. A
## `root_override` (tests with their own data folder) is never layered.
static func data(rel: String) -> Variant:
	var p := root().path_join(rel)
	_lock.lock()
	if root_override == "" and not _cache.has(p) and DataPacks.has_overlay(rel):
		var merged: Variant = DataPacks.load_json(rel)
		if typeof(merged) == TYPE_NIL:
			push_error("PeopleData: cannot open %s" % p)
		_cache[p] = merged
	var v: Variant = _load_locked(p)
	_lock.unlock()
	return v


## Loads res://people/data/<name> (or any res:// / absolute path).
static func local(name: String) -> Variant:
	return load_path("res://people/data/" + name)


static func load_path(p: String) -> Variant:
	_lock.lock()
	var v: Variant = _load_locked(p)
	_lock.unlock()
	return v


static func _load_locked(p: String) -> Variant:
	if _cache.has(p):
		return _cache[p]
	var f := FileAccess.open(p, FileAccess.READ)
	if not is_instance_valid(f):
		push_error("PeopleData: cannot open %s" % p)
		return null
	var v: Variant = JSON.parse_string(f.get_as_text())
	if typeof(v) == TYPE_NIL:
		push_error("PeopleData: bad JSON %s" % p)
	_cache[p] = v
	return v


## Schema defaults (data/config/schema.json knobs[].default), keyed by knob key.
static func knob_defaults() -> Dictionary:
	var out := {}
	var s: Variant = data("config/schema.json")
	if s is Dictionary:
		for k: Dictionary in s.get("knobs", []):
			out[k["key"]] = k.get("default")
	return out
