class_name DataPackScan
extends RefCounted
## Reads a pack folder as untrusted input: manifest, file walk and JSON parsing, all behind hard limits
## (docs/prod/packs/DESIGN.md §6). Twin of tools/mod_lint/packlib/scan.py.
##
## Packs are data only. Only `pack.json` and `data/**/*.json` are ever opened, each through
## `read_json_file` (FileAccess + JSON). Nothing here instantiates a resource, a script or a scene, and no
## path is built from a pack's content.

const MANIFEST_MAX_BYTES := 65536
const MAX_DIR_DEPTH := 8
const MANIFEST_TEXT_MAX := 2000


## What `scan_pack` learned about one pack folder.
class PackInfo extends RefCounted:
	var root := ""
	var dir_name := ""
	var id := ""
	var title := ""                  # the manifest's name
	var ok := false
	var manifest: Dictionary = {}
	var priority := 0
	var version := ""
	var themes: Array = []
	var remove_files: Array = []
	var files: Dictionary = {}       # rel under data/ -> full path (accepted JSON files only)
	var errors: Array = []           # reasons the whole pack is refused
	var rejected: Array = []         # [path inside the pack, reason]: single files refused
	var ignored: Array = []          # [path inside the pack, reason]: files that are not data
	var warnings: Array = []


static func _is_link(path: String) -> bool:
	var da := DirAccess.open(path.get_base_dir())
	return is_instance_valid(da) and da.is_link(path)


static func _dir_exists(path: String) -> bool:
	return is_instance_valid(DirAccess.open(path))


## {"value": Variant, "reason": String}: reason is "" on success. Never fails hard on bad input.
static func read_json_file(path: String, max_bytes: int, max_depth: int) -> Dictionary:
	if _is_link(path):
		return {"value": null, "reason": "is a symbolic link"}
	if not FileAccess.file_exists(path):
		return {"value": null, "reason": "cannot read: No such file or directory"}
	var f := FileAccess.open(path, FileAccess.READ)
	if not is_instance_valid(f):
		return {"value": null, "reason": "cannot read: %s" % error_string(FileAccess.get_open_error())}
	var size := int(f.get_length())
	if size > max_bytes:
		f.close()
		return {"value": null, "reason": "is %d bytes, over the %d byte limit" % [size, max_bytes]}
	var raw := f.get_buffer(size)
	f.close()
	if raw.size() >= 3 and raw[0] == 0xEF and raw[1] == 0xBB and raw[2] == 0xBF:
		return {"value": null, "reason": "starts with a byte-order mark; save it as plain UTF-8"}
	if not _is_utf8(raw):
		return {"value": null, "reason": "is not valid UTF-8"}
	var text := raw.get_string_from_utf8()
	if _bracket_depth(text, max_depth):
		return {"value": null, "reason": "nested deeper than %d levels" % max_depth}
	# The engine's parser keeps the last of two equal keys without a word; which one a reader meant is a guess.
	var twice := _duplicate_key(text)
	if twice != "":
		return {"value": null, "reason": "is not valid JSON: key '%s' appears twice in one object" % twice.substr(0, 80)}
	var parser := JSON.new()
	if parser.parse(text) != OK:
		return {"value": null, "reason": "is not valid JSON: %s" % parser.get_error_message().substr(0, 160)}
	return {"value": parser.data, "reason": ""}


## Strict UTF-8 check on the raw bytes, done before the engine decodes them (a decode of bad bytes logs errors).
static func _is_utf8(raw: PackedByteArray) -> bool:
	var i := 0
	var n := raw.size()
	while i < n:
		var b := raw[i]
		if b < 0x80:
			i += 1
			continue
		var need := 0
		var lo := 0x80
		var hi := 0xBF
		if b >= 0xC2 and b <= 0xDF:
			need = 1
		elif b == 0xE0:
			need = 2
			lo = 0xA0
		elif b >= 0xE1 and b <= 0xEC or b == 0xEE or b == 0xEF:
			need = 2
		elif b == 0xED:
			need = 2
			hi = 0x9F
		elif b == 0xF0:
			need = 3
			lo = 0x90
		elif b >= 0xF1 and b <= 0xF3:
			need = 3
		elif b == 0xF4:
			need = 3
			hi = 0x8F
		else:
			return false
		if i + need > n - 1:
			return false
		var c := raw[i + 1]
		if c < lo or c > hi:
			return false
		for j: int in range(2, need + 1):
			c = raw[i + j]
			if c < 0x80 or c > 0xBF:
				return false
		i += need + 1
	return true


## True when the text nests brackets deeper than `limit` (strings skipped): refuses a deep bomb before parsing.
static func _bracket_depth(text: String, limit: int) -> bool:
	var depth := 0
	var in_str := false
	var esc := false
	for i: int in text.length():
		var ch := text.unicode_at(i)
		if in_str:
			if esc:
				esc = false
			elif ch == 92:
				esc = true
			elif ch == 34:
				in_str = false
		elif ch == 34:
			in_str = true
		elif ch == 91 or ch == 123:
			depth += 1
			if depth > limit:
				return true
		elif ch == 93 or ch == 125:
			depth -= 1
	return false


## The first key that one object holds twice, or "" (also "" for text that is not JSON: the parser reports that).
## Read off the text before parsing, because the parsed value no longer shows it.
static func _duplicate_key(text: String) -> String:
	var stack: Array = []          # one entry per open bracket: the object's keys so far, or null for a list
	var expect_key := false
	var i := 0
	var n := text.length()
	while i < n:
		var ch := text.unicode_at(i)
		if ch == 34:
			var j := i + 1
			var escaped := false
			while j < n:
				var c := text.unicode_at(j)
				if c == 92:
					escaped = true
					j += 2
					continue
				if c == 34:
					break
				j += 1
			if expect_key and not stack.is_empty() and typeof(stack.back()) != TYPE_NIL:
				var key := text.substr(i + 1, j - i - 1)
				if escaped:
					var parser := JSON.new()
					if parser.parse("\"" + key + "\"") == OK and parser.data is String:
						key = parser.data as String
				var seen := stack.back() as Dictionary
				if seen.has(key):
					return key
				seen[key] = true
				expect_key = false
			i = j + 1
			continue
		if ch == 123:
			stack.append({})
			expect_key = true
		elif ch == 91:
			stack.append(null)
			expect_key = false
		elif ch == 125 or ch == 93:
			if not stack.is_empty():
				stack.pop_back()
			expect_key = false
		elif ch == 44:
			expect_key = not stack.is_empty() and typeof(stack.back()) != TYPE_NIL
		i += 1
	return ""


static func _pair_less(a: Array, b: Array) -> bool:
	if String(a[0]) != String(b[0]):
		return String(a[0]) < String(b[0])
	return String(a[1]) < String(b[1])


static func _q(v: Variant) -> String:
	return "'%s'" % (v as String) if v is String else "(not text)"


static func _is_whole_number(v: Variant) -> bool:
	if v is int:
		return true
	return v is float and is_finite(v as float) and (v as float) == floorf(v as float)


## Inspects one pack folder. `info.ok` is false when the pack must not be used at all.
static func scan_pack(root: String, spec: DataPackSpec) -> PackInfo:
	var info := PackInfo.new()
	info.root = root.simplify_path()
	info.dir_name = info.root.get_file()
	info.id = info.dir_name
	var pk := spec.pack
	if _is_link(info.root):
		info.errors.append("the pack folder is a symbolic link")
		return info
	if not _dir_exists(info.root):
		info.errors.append("not a folder")
		return info
	if not spec.is_pack_id(info.dir_name):
		info.errors.append(("folder name '%s' is not a valid pack id (lower-case letters, digits and '_', "
				+ "3 to 32 characters, starting with a letter)") % info.dir_name)
		return info

	# The manifest must be spelled exactly: a disk that ignores case would otherwise open 'Pack.json' here and a
	# case-sensitive one would not.
	var got := {"value": null, "reason": "cannot read: No such file or directory"}
	var top := DirAccess.open(info.root)
	if is_instance_valid(top) and Array(top.get_files()).has(String(pk["manifest"])):
		got = read_json_file(info.root.path_join(String(pk["manifest"])), MANIFEST_MAX_BYTES, 4)
	if String(got["reason"]) != "":
		info.errors.append("%s %s" % [String(pk["manifest"]), String(got["reason"])])
	else:
		_read_manifest(info, got["value"], spec)

	var state := {"total": 0, "count": 0, "entries": 0, "stop": false}
	_walk(info, spec, "", 0, state)
	info.errors.sort()
	info.warnings.sort()
	info.rejected.sort_custom(_pair_less)
	info.ignored.sort_custom(_pair_less)
	info.ok = info.errors.is_empty()
	return info


## One folder of the pack: names in sorted order, folders entered as they are met.
static func _walk(info: PackInfo, spec: DataPackSpec, sub: String, depth: int, state: Dictionary) -> void:
	var pk := spec.pack
	var here := info.root.path_join(sub) if sub != "" else info.root
	var da := DirAccess.open(here)
	if not is_instance_valid(da):
		info.errors.append("cannot list %s" % (sub if sub != "" else "."))
		return
	da.include_hidden = true
	da.include_navigational = false
	var dirs := {}
	var names: Array = []
	for d: String in da.get_directories():
		dirs[d] = true
		names.append(d)
	for fn: String in da.get_files():
		names.append(fn)
	names.sort()
	# Every entry counts, read or not: a folder of a million stray files must not cost a million report lines.
	state["entries"] = int(state["entries"]) + names.size()
	if int(state["entries"]) > spec.limit("max_entries_per_pack"):
		info.errors.append("more than %d files and folders" % spec.limit("max_entries_per_pack"))
		state["stop"] = true
		return
	# Two names that differ only by letter case are one file on Windows and two here: refuse, do not guess.
	var folded := {}
	for name_v: Variant in names:
		var low := String(name_v).to_lower()
		if folded.has(low):
			var first := String(folded[low])
			info.errors.append("%s and %s differ only by letter case" % [
					first if sub == "" else sub + "/" + first, String(name_v) if sub == "" else sub + "/" + String(name_v)])
		else:
			folded[low] = name_v
	var forbidden := pk["forbidden_extensions"] as Array
	var manifest_name := String(pk["manifest"])
	var prefix := String(pk["data_dir"]) + "/"
	for name_v: Variant in names:
		if bool(state["stop"]):
			return
		var name := String(name_v)
		var inner := name if sub == "" else sub + "/" + name
		var full := here.path_join(name)
		if da.is_link(full):
			info.errors.append("%s is a symbolic link; packs may not contain links" % inner)
			continue
		if name.begins_with("."):
			info.ignored.append([inner, "hidden file or folder"])
			continue
		if not spec.is_file_name(name):
			info.errors.append("%s: the name holds characters that are not allowed" % inner)
			continue
		if dirs.has(name):
			if depth + 1 > MAX_DIR_DEPTH:
				info.errors.append("%s: folders nested deeper than %d" % [inner, MAX_DIR_DEPTH])
				continue
			_walk(info, spec, inner, depth + 1, state)
			continue
		var ext := name.get_extension().to_lower() if name.contains(".") else ""
		if forbidden.has(ext):
			info.errors.append("%s: packs are data only; .%s files are not allowed" % [inner, ext])
			continue
		if inner == manifest_name:
			continue
		if ext != "json" or not inner.begins_with(prefix):
			info.ignored.append([inner, ("not under %s" % prefix) if ext == "json" else "not a .json data file"])
			continue
		var rel := inner.substr(prefix.length())
		state["count"] = int(state["count"]) + 1
		if int(state["count"]) > spec.limit("max_files_per_pack"):
			info.errors.append("more than %d data files" % spec.limit("max_files_per_pack"))
			state["stop"] = true
			return
		var f := FileAccess.open(full, FileAccess.READ)
		if not is_instance_valid(f):
			info.errors.append("%s is not a regular file" % inner)
			continue
		var size := int(f.get_length())
		f.close()
		if size > spec.limit("max_file_bytes"):
			info.rejected.append([inner, "is %d bytes, over the %d byte limit" % [size, spec.limit("max_file_bytes")]])
			continue
		state["total"] = int(state["total"]) + size
		if int(state["total"]) > spec.limit("max_pack_bytes"):
			info.errors.append("data files total more than %d bytes" % spec.limit("max_pack_bytes"))
			state["stop"] = true
			return
		var bad := spec.safe_rel(rel)
		if bad != "":
			info.rejected.append([inner, bad])
			continue
		if spec.is_closed(rel):
			info.rejected.append([inner, "%s is closed to packs" % rel.split("/")[0]])
			continue
		info.files[rel] = full


static func _read_manifest(info: PackInfo, m_v: Variant, spec: DataPackSpec) -> void:
	var pk := spec.pack
	var mname := String(pk["manifest"])
	if not (m_v is Dictionary):
		info.errors.append("%s is not a JSON object" % mname)
		return
	var m := m_v as Dictionary
	info.manifest = m
	# Manifest text is shown to the player by the mod list: it obeys the same string rules as data.
	var content := DataPackMerge.check_content(m, spec)
	if content != "":
		info.errors.append("%s: %s" % [mname, content])
	for key_v: Variant in spec.manifest_text:
		var key := String(key_v)
		var v: Variant = m.get(key, "")
		var texts: Array = (v as Array) if key == "authors" and v is Array else [v]
		var text_ok := true
		for t: Variant in texts:
			if not (t is String) or (t as String).length() > MANIFEST_TEXT_MAX:
				text_ok = false
				break
			for i: int in (t as String).length():
				var c := (t as String).unicode_at(i)
				if c < 32 or c == 127:
					text_ok = false
		if not text_ok:
			info.errors.append("%s must be plain text of at most %d characters" % [key, MANIFEST_TEXT_MAX])
	var required := pk["manifest_required"] as Array
	var optional := pk["manifest_optional"] as Array
	for key: Variant in required:
		if not m.has(key):
			info.errors.append("%s is missing '%s'" % [mname, String(key)])
	for key: Variant in m:
		if not required.has(key) and not optional.has(key):
			info.warnings.append("%s: unknown key '%s' is ignored" % [mname, String(key)])
	if m.has("format") and not (m["format"] is String and (m["format"] as String) == String(pk["format"])):
		info.errors.append("format is %s, this build reads '%s'" % [_q(m["format"]), String(pk["format"])])
	if m.has("id") and not (m["id"] is String and (m["id"] as String) == info.dir_name):
		info.errors.append("id %s does not match the folder name '%s'" % [_q(m["id"]), info.dir_name])
	if m.has("name"):
		var nm: Variant = m["name"]
		if not (nm is String) or (nm as String).strip_edges() == "" or (nm as String).length() > 80:
			info.errors.append("name must be 1 to 80 characters of text")
		else:
			info.title = nm as String
	var version: Variant = m.get("version", "")
	if m.has("version") and (not (version is String) or not spec.is_version(version as String)):
		info.errors.append("version must look like 1.0.0")
	else:
		info.version = (version as String) if version is String else ""
	var pmin := int(pk["priority_min"])
	var pmax := int(pk["priority_max"])
	var pr: Variant = m.get("priority", pk["priority_default"])
	if not _is_whole_number(pr) or float(pr) < pmin or float(pr) > pmax:
		info.errors.append("priority must be a whole number from %d to %d" % [pmin, pmax])
	else:
		info.priority = int(pr)
	var themes: Variant = m.get("themes", [])
	var themes_ok := themes is Array
	if themes_ok:
		for t: Variant in (themes as Array):
			if not (t is String) or not spec.is_theme_id(t as String):
				themes_ok = false
	if not themes_ok:
		info.errors.append("themes must be a list of theme ids")
	else:
		info.themes = (themes as Array).duplicate()
	var removes: Variant = m.get("remove_files", [])
	if not (removes is Array) or (removes as Array).size() > spec.limit("max_files_per_pack"):
		info.errors.append("remove_files must be a list of paths under data/")
		return
	for rel: Variant in (removes as Array):
		var bad := spec.safe_rel(rel)
		if bad == "" and spec.is_closed(rel as String):
			bad = "closed to packs"
		if bad != "":
			info.errors.append("remove_files entry %s: %s" % [_q(rel), bad])
		else:
			info.remove_files.append(rel)


## {"enabled": Array of pack ids in file order, "reason": String}. A missing file means no pack is enabled.
static func read_enabled(mods_dir: String, spec: DataPackSpec) -> Dictionary:
	var name := String(spec.pack["enabled_file"])
	var path := mods_dir.path_join(name)
	if not FileAccess.file_exists(path) and not _is_link(path):
		return {"enabled": [], "reason": ""}
	var cap := spec.limit("max_enabled_ids")
	var got := read_json_file(path, MANIFEST_MAX_BYTES, 4)
	if String(got["reason"]) != "":
		return {"enabled": [], "reason": "%s %s" % [name, String(got["reason"])]}
	var doc: Variant = got["value"]
	var fmt := String(spec.pack["enabled_format"])
	if not (doc is Dictionary) or not ((doc as Dictionary).get("format") is String) \
			or String((doc as Dictionary)["format"]) != fmt or not ((doc as Dictionary).get("enabled") is Array):
		return {"enabled": [], "reason": "%s must be {\"format\": \"%s\", \"enabled\": [...]}" % [name, fmt]}
	var out: Array = []
	var listed := (doc as Dictionary)["enabled"] as Array
	if listed.size() > cap:
		return {"enabled": [], "reason": "%s lists more than %d packs" % [name, cap]}
	for pid: Variant in listed:
		if pid is String and spec.is_pack_id(pid as String) and not out.has(pid):
			out.append(pid)
	return {"enabled": out, "reason": ""}
