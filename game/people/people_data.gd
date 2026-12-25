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
	var zzt := Time.get_ticks_usec()
	if root_override != "":
		return root_override
	zzt = LoadTrace.zz(zzt, "people_data.gd root:16")
	return DataRoot.dir()


## Loads `<data root>/<rel>`.
## Layered (docs/prod/packs/DESIGN.md): when a theme override or a data pack touches the file, DataPacks
## supplies the merged document (cached under the same key); otherwise the file is read as before. A
## `root_override` (tests with their own data folder) is never layered.
static func data(rel: String) -> Variant:
	var zzt := Time.get_ticks_usec()
	var p := root().path_join(rel)
	zzt = LoadTrace.zz(zzt, "people_data.gd data:25")
	_lock.lock()
	zzt = LoadTrace.zz(zzt, "people_data.gd data:26")
	if root_override == "" and not _cache.has(p) and DataPacks.has_overlay(rel):
		var merged: Variant = DataPacks.load_json(rel)
		if typeof(merged) == TYPE_NIL:
			push_error("PeopleData: cannot open %s" % p)
		_cache[p] = merged
	zzt = LoadTrace.zz(zzt, "people_data.gd data:31")
	var v: Variant = _load_locked(p)
	zzt = LoadTrace.zz(zzt, "people_data.gd data:32")
	_lock.unlock()
	zzt = LoadTrace.zz(zzt, "people_data.gd data:33")
	return v


## Loads res://people/data/<name> (or any res:// / absolute path).
static func local(name: String) -> Variant:
	var zzt := Time.get_ticks_usec()
	return load_path("res://people/data/" + name)


static func load_path(p: String) -> Variant:
	var zzt := Time.get_ticks_usec()
	_lock.lock()
	zzt = LoadTrace.zz(zzt, "people_data.gd load_path:43")
	var v: Variant = _load_locked(p)
	zzt = LoadTrace.zz(zzt, "people_data.gd load_path:44")
	_lock.unlock()
	zzt = LoadTrace.zz(zzt, "people_data.gd load_path:45")
	return v


static func _load_locked(p: String) -> Variant:
	var zzt := Time.get_ticks_usec()
	if _cache.has(p):
		return _cache[p]
	zzt = LoadTrace.zz(zzt, "people_data.gd _load_locked:51")
	var f := FileAccess.open(p, FileAccess.READ)
	zzt = LoadTrace.zz(zzt, "people_data.gd _load_locked:52")
	if not is_instance_valid(f):
		push_error("PeopleData: cannot open %s" % p)
		return null
	zzt = LoadTrace.zz(zzt, "people_data.gd _load_locked:55")
	var v: Variant = JSON.parse_string(f.get_as_text())
	zzt = LoadTrace.zz(zzt, "people_data.gd _load_locked:56")
	if typeof(v) == TYPE_NIL:
		push_error("PeopleData: bad JSON %s" % p)
	zzt = LoadTrace.zz(zzt, "people_data.gd _load_locked:58")
	_cache[p] = v
	zzt = LoadTrace.zz(zzt, "people_data.gd _load_locked:59")
	return v


## Schema defaults (data/config/schema.json knobs[].default), keyed by knob key.
static func knob_defaults() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "people_data.gd knob_defaults:65")
	var s: Variant = data("config/schema.json")
	zzt = LoadTrace.zz(zzt, "people_data.gd knob_defaults:66")
	if s is Dictionary:
		for k: Dictionary in s.get("knobs", []):
			out[k["key"]] = k.get("default")
	zzt = LoadTrace.zz(zzt, "people_data.gd knob_defaults:69")
	return out
