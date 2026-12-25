class_name DataPackSpec
extends RefCounted
## The shared rule source `data/packs/registries.json` as the pack resolver reads it
## (docs/prod/packs/DESIGN.md §5). Twin of tools/mod_lint/packlib/spec.py: same file, same answers.

const SPEC_REL := "packs/registries.json"

var raw: Dictionary = {}
var limits: Dictionary = {}
var pack: Dictionary = {}
var theme: Dictionary = {}
var closed: Array = []
var add_only: Array = []       # under a closed folder: a pack may add files, never change the game's
var registries: Array = []
var directive_key := "$pack"
var directives: Array = []
var forbidden_parts: Array = []
var reserved_names: Array = []
var resource_extensions: Array = []
var manifest_text: Array = []

var _pack_id_re: RegEx
var _theme_id_re: RegEx
var _file_name_re: RegEx
var _data_path_re: RegEx
var _row_id_re: RegEx
var _version_re: RegEx
var _allowed_resource_res: Array[RegEx] = []
var _registry_cache: Dictionary = {}


## Builds a spec from the parsed registries.json. Returns null when the document is not a usable spec.
static func from_doc(doc: Variant) -> DataPackSpec:
	if not (doc is Dictionary):
		return null
	var d := doc as Dictionary
	for key: String in ["limits", "pack", "theme", "closed", "registries"]:
		if not d.has(key):
			return null
	var s := DataPackSpec.new()
	s.raw = d
	s.limits = d["limits"]
	s.pack = d["pack"]
	s.theme = d["theme"]
	s.closed = d["closed"]
	s.add_only = d.get("add_only", [])
	s.registries = d["registries"]
	s.directive_key = String(s.pack["directive_key"])
	s.directives = s.pack["directives"]
	for p: Variant in s.pack["forbidden_string_parts"]:
		s.forbidden_parts.append(String(p).to_lower())
	s.reserved_names = s.pack["reserved_names"]
	s.resource_extensions = s.pack.get("resource_string_extensions", [])
	s.manifest_text = s.pack.get("manifest_text", [])
	s._data_path_re = RegEx.create_from_string(String(s.pack["data_path_pattern"]))
	s._pack_id_re = RegEx.create_from_string(String(s.pack["id_pattern"]))
	s._theme_id_re = RegEx.create_from_string(String(s.theme["id_pattern"]))
	s._file_name_re = RegEx.create_from_string(String(s.pack["file_name_pattern"]))
	s._row_id_re = RegEx.create_from_string(String(s.pack["row_id_pattern"]))
	s._version_re = RegEx.create_from_string(String(s.pack["version_pattern"]))
	for p: Variant in s.pack["allowed_resource_patterns"]:
		s._allowed_resource_res.append(RegEx.create_from_string(String(p)))
	return s


static func _full(rx: RegEx, text: String) -> bool:
	if not is_instance_valid(rx) or not rx.is_valid():
		return false
	var m := rx.search(text)
	return is_instance_valid(m) and m.get_string() == text


func is_pack_id(text: String) -> bool:
	return _full(_pack_id_re, text)


func is_theme_id(text: String) -> bool:
	return _full(_theme_id_re, text)


func is_file_name(text: String) -> bool:
	return _full(_file_name_re, text)


func is_row_id(text: String) -> bool:
	return _full(_row_id_re, text)


func is_version(text: String) -> bool:
	return _full(_version_re, text)


func is_allowed_resource(text: String) -> bool:
	for rx: RegEx in _allowed_resource_res:
		if _full(rx, text):
			return true
	return false


func limit(key: String) -> int:
	return int(limits[key])


func is_closed(rel: String) -> bool:
	for p: Variant in closed:
		if rel.begins_with(String(p)):
			return not is_add_only(rel)
	# a theme's overrides/ tree is a layer, never an address
	var parts := rel.split("/")
	return parts.size() >= 3 and parts[0] == String(theme["dir"]) and parts[2] == String(theme["overrides_dir"])


## Under a closed folder, but a pack may add files of its own here (never change the game's).
func is_add_only(rel: String) -> bool:
	for p: Variant in add_only:
		if rel.begins_with(String(p)):
			return true
	return false


## "" when `rel` is a usable path under data/ ("area/file.json"), else the reason it is not.
func safe_rel(rel: Variant) -> String:
	if not (rel is String) or (rel as String) == "":
		return "not a path"
	var r := rel as String
	if r.contains("\\") or r.begins_with("/") or r.contains(":"):
		return "absolute or non-portable path"
	var parts := r.split("/")
	if parts.size() > 8:
		return "path is nested too deep"
	for seg: String in parts:
		if seg == "" or seg == "." or seg == ".." or not is_file_name(seg) or seg.begins_with("."):
			return "path segment '%s' is not allowed" % seg
		# One spelling per path on every OS: lower case only, and no name Windows treats as a device.
		if not _full(_data_path_re, seg):
			return "path segment '%s' must be lower-case letters, digits, '_', '-' and '.'" % seg
		if reserved_names.has(seg.get_slice(".", 0)):
			return "path segment '%s' is a reserved device name" % seg
	if not r.ends_with(".json"):
		return "not a .json file"
	return ""


## Ids of an append-only collection's rows in order ([] when the container is missing or malformed).
static func row_ids(doc: Variant, col: Dictionary) -> Array:
	var got := dig(doc, String(col["path"]))
	var out: Array = []
	if not bool(got["found"]):
		return out
	var rows: Variant = got["value"]
	if String(col["kind"]) == "map" and rows is Dictionary:
		for k: Variant in (rows as Dictionary):
			out.append(String(k))
	elif String(col["kind"]) == "list" and rows is Array:
		for row: Variant in (rows as Array):
			var id: Variant = (row as Dictionary).get(String(col["key"])) if row is Dictionary else null
			out.append(id if id is String else "")
	return out


## The registry's collections that keep every existing row in its existing order.
func append_only_collections(rel: String) -> Array:
	var out: Array = []
	var reg: Variant = registry_for(rel)
	if typeof(reg) == TYPE_NIL:
		return out
	for col_v: Variant in ((reg as Dictionary).get("collections", []) as Array):
		if bool((col_v as Dictionary).get("append_only", false)):
			out.append(col_v)
	return out


## True for registries made of many files (biomes/<id>.json): a brand-new file there has core siblings.
func is_one_file_per_id(rel: String) -> bool:
	var reg: Variant = registry_for(rel)
	return typeof(reg) != TYPE_NIL and String((reg as Dictionary)["match"]).contains("*")


func registry_for(rel: String) -> Variant:
	if not _registry_cache.has(rel):
		var found: Variant = null
		for reg_v: Variant in registries:
			var reg := reg_v as Dictionary
			if match_path(String(reg["match"]), rel, String(reg.get("underscore", "any"))):
				found = reg
				break
		_registry_cache[rel] = found
	return _registry_cache[rel]


func collection(rel: String, dotted: String) -> Variant:
	var reg: Variant = registry_for(rel)
	if typeof(reg) == TYPE_NIL:
		return null
	for col_v: Variant in ((reg as Dictionary).get("collections", []) as Array):
		if String((col_v as Dictionary)["path"]) == dotted:
			return col_v
	return null


## '*' is exactly one path segment, '*.json' any JSON file name; everything else is literal.
static func match_path(pattern: String, rel: String, underscore := "any") -> bool:
	var pp := pattern.split("/")
	var rp := rel.split("/")
	if pp.size() != rp.size():
		return false
	for i: int in pp.size():
		if pp[i] == "*":
			continue
		if pp[i] == "*.json":
			if not rp[i].ends_with(".json"):
				return false
			continue
		if pp[i] != rp[i]:
			return false
	var is_shared := rp[rp.size() - 1].begins_with("_")
	if underscore == "exclude" and is_shared:
		return false
	if underscore == "only" and not is_shared:
		return false
	return true


## Sentinel-free nested lookup: {"found": bool, "value": Variant}.
static func dig(obj: Variant, dotted: String) -> Dictionary:
	var cur: Variant = obj
	for part: String in dotted.split("."):
		if cur is Dictionary and (cur as Dictionary).has(part):
			cur = (cur as Dictionary)[part]
		else:
			return {"found": false, "value": null}
	return {"found": true, "value": cur}
