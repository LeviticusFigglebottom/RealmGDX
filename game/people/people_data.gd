class_name PeopleData
extends RefCounted
## JSON loading for people/ and dialogue/. Data root = the repo's data/ folder next to game/ (same convention as
## combat/combat_data.gd); local data = res://people/data. Results are cached per path.

static var root_override := ""
static var _cache: Dictionary = {}


static func root() -> String:
	if root_override != "":
		return root_override
	return ProjectSettings.globalize_path("res://").path_join("../data").simplify_path()


## Loads `<data root>/<rel>`.
static func data(rel: String) -> Variant:
	return load_path(root().path_join(rel))


## Loads res://people/data/<name> (or any res:// / absolute path).
static func local(name: String) -> Variant:
	return load_path("res://people/data/" + name)


static func load_path(p: String) -> Variant:
	if _cache.has(p):
		return _cache[p]
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null:
		push_error("PeopleData: cannot open %s" % p)
		return null
	var v: Variant = JSON.parse_string(f.get_as_text())
	if v == null:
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
