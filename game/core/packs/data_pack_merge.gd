class_name DataPackMerge
extends RefCounted
## Merges one pack (or theme override) document onto a base document: add, override and remove rows by id.
## Rules: docs/prod/packs/DESIGN.md §3. Twin of tools/mod_lint/packlib/merge.py, function for function; the
## shared fixture tools/mod_lint/tests/fixtures/expected.json keeps the two equal.
## Pure data in, data out: this file never touches the file system and never instantiates anything.

const SEVERITY := {"reject": "error", "noop": "warn", "warn": "warn"}
const APPEND_ONLY_REASON := "rows of this registry cannot be removed or reordered: saves, built-in tables or the game's own code refer to them"
const ADD_ONLY_REASON := "this file is the game's own and stays as it is; give yours a name and an id of its own"
const CORE_FILE_REASON := "a file the game ships cannot be removed; change or remove rows inside it instead"
const STRUCTURE_REASON := "only rows can be removed; this key is part of the file's structure (set it to a new value instead)"
const MAX_REPORT_FIELD := 300


## True for a character that would let pack text forge or reorder report lines: controls, line and paragraph
## separators, and the direction marks and overrides.
static func _unsafe_code(c: int) -> bool:
	return c < 32 or c == 0x7F or c == 0x85 or c == 0x2028 or c == 0x2029 or c == 0x200E or c == 0x200F \
			or c == 0x061C or c == 0xFEFF or (c >= 0x202A and c <= 0x202E) or (c >= 0x2066 and c <= 0x2069)


## Pack text as it may appear in a report: one line, bounded, nothing that hides or reorders characters.
static func plain(text: String) -> String:
	var clean := text.length() <= MAX_REPORT_FIELD
	if clean:
		for i: int in text.length():
			if _unsafe_code(text.unicode_at(i)):
				clean = false
				break
	if clean:
		return text
	var out := PackedStringArray()
	for i: int in mini(text.length(), MAX_REPORT_FIELD):
		var c := text.unicode_at(i)
		out.append(("\\u%04x" % c) if _unsafe_code(c) else String.chr(c))
	if text.length() > MAX_REPORT_FIELD:
		out.append("...")
	return "".join(out)


## Every decision the resolver made, in the order it made it.
class Report extends RefCounted:
	var events: Array = []
	var limit := 5000
	var dropped := 0

	func _init(p_limit := 5000) -> void:
		limit = p_limit

	func add(action: String, layer: String, rel := "", where := "", row_id := "", prev := "", reason := "") -> void:
		if events.size() >= limit:
			dropped += 1
			return
		events.append({
			"action": action, "severity": String(SEVERITY.get(action, "info")), "layer": DataPackMerge.plain(layer),
			"file": DataPackMerge.plain(rel), "where": DataPackMerge.plain(where), "id": DataPackMerge.plain(row_id),
			"previous": prev, "reason": DataPackMerge.plain(reason),
		})

	func mark() -> int:
		return events.size()

	func rollback(to: int) -> void:
		events.resize(to)

	func count(severity: String) -> int:
		var n := 0
		for e: Variant in events:
			if String((e as Dictionary)["severity"]) == severity:
				n += 1
		return n


class Ctx extends RefCounted:
	var spec: DataPackSpec
	var rel := ""
	var layer := ""
	var report: Report
	var owners: Dictionary = {}    # "<collection path>\n<row id>" -> layer that last wrote the row
	var base_owner := ""           # layer that supplied the base document
	var took_file := false         # set when this layer added or replaced the whole file
	var reference: Variant = null  # shape_of the core files of the same registry, to hold a brand-new file to
	var shapes: Dictionary = {}    # collection place -> shape_of its rows as this layer found them
	var folded: Dictionary = {}    # collection place -> {lower-case row id: row id} (rows there, plus the ones added)
	var gone_owner := ""           # the layer that removed this file, when a lower layer had it and it is gone

	func _init(p_spec: DataPackSpec, p_rel: String, p_layer: String, p_report: Report, p_owners: Dictionary,
			p_base_owner: String) -> void:
		spec = p_spec
		rel = p_rel
		layer = p_layer
		report = p_report
		owners = p_owners
		base_owner = p_base_owner

	func event(action: String, where := "", row_id := "", prev := "", reason := "") -> void:
		report.add(action, layer, rel, where, row_id, prev, reason)


# ---------------------------------------------------------------------------------------------- content
## "" when a parsed pack document is inside every limit, else the first reason it is not.
static func check_content(doc: Variant, spec: DataPackSpec) -> String:
	var max_nodes := spec.limit("max_nodes_per_file")
	var max_depth := spec.limit("max_depth")
	var max_key := spec.limit("max_key_chars")
	var max_string := spec.limit("max_string_chars")
	var dkey := spec.directive_key
	var nodes := 0
	var stack: Array = [[doc, 1]]
	while not stack.is_empty():
		var top: Array = stack.pop_back()
		var node: Variant = top[0]
		var depth := int(top[1])
		nodes += 1
		if nodes > max_nodes:
			return "more than %d values" % max_nodes
		if node is Dictionary:
			if depth > max_depth:
				return "nested deeper than %d levels" % max_depth
			var d := node as Dictionary
			for k_v: Variant in d:
				var k := String(k_v)
				if k.length() > max_key:
					return "a key is longer than %d characters" % max_key
				if k == dkey:
					var v: Variant = d[k_v]
					if not (v is String) or not spec.directives.has(v):
						var names := spec.directives.duplicate()
						names.sort()
						return "'%s' must be one of %s" % [dkey, ", ".join(PackedStringArray(names))]
					continue
				var key_reason := _check_string(k, spec)
				if key_reason != "":
					return key_reason
				stack.append([d[k_v], depth + 1])
		elif node is Array:
			if depth > max_depth:
				return "nested deeper than %d levels" % max_depth
			for v: Variant in (node as Array):
				stack.append([v, depth + 1])
		elif node is String:
			var s := node as String
			if s.length() > max_string:
				return "a string is longer than %d characters" % max_string
			var reason := _check_string(s, spec)
			if reason != "":
				return reason
		elif node is float and not is_finite(node as float):
			return "a number is not finite"
	return ""


static func _check_string(s: String, spec: DataPackSpec) -> String:
	if s.to_utf8_buffer().has(0):
		return "a string holds a NUL character"
	if spec.is_allowed_resource(s):
		return ""
	# Anywhere in the text, not only at its start: a loader may join strings, and rich text can name a resource.
	var low := s.to_lower()
	for part: Variant in spec.forbidden_parts:
		if low.contains(String(part)):
			return "resource path '%s' is not allowed in a pack" % s.substr(0, 80)
	if _looks_absolute(s):
		return "absolute file path '%s' is not allowed in a pack" % s.substr(0, 80)
	if _names_a_resource_file(s, spec):
		return "file name '%s' is not allowed in a pack" % s.substr(0, 80)
	if low.contains(".."):
		for seg: String in s.replace("\\", "/").split("/"):
			if seg.strip_edges() == "..":
				return "path with '..' is not allowed in a pack: '%s'" % s.substr(0, 80)
	return ""


## One word that ends in a script, scene, resource, library or font extension: a loader that takes a file name
## from data would open it.
static func _names_a_resource_file(s: String, spec: DataPackSpec) -> bool:
	var dot := s.rfind(".")
	if dot < 0 or not spec.resource_extensions.has(s.substr(dot + 1).to_lower()):
		return false
	for i: int in s.length():
		if s.unicode_at(i) <= 32:
			return false
	return true


## "/x", "\\x" or "C:/x": a string that an OS would read as a path from the root of a drive.
static func _looks_absolute(s: String) -> bool:
	var t := s.strip_edges()
	if t.length() < 2:
		return false
	var c0 := t.unicode_at(0)
	var c1 := t.unicode_at(1)
	if (c0 == 47 or c0 == 92) and c1 > 32:
		return true
	var letter := (c0 >= 65 and c0 <= 90) or (c0 >= 97 and c0 <= 122)
	return letter and c1 == 58 and t.length() >= 3 and (t.unicode_at(2) == 47 or t.unicode_at(2) == 92)


## The directive on an object ("remove" / "replace"), or "" when it has none.
static func _directive(v: Variant, spec: DataPackSpec) -> String:
	if v is Dictionary and (v as Dictionary).has(spec.directive_key):
		return String((v as Dictionary)[spec.directive_key])
	return ""


static func _strip(v: Variant, spec: DataPackSpec) -> Variant:
	if v is Dictionary and (v as Dictionary).has(spec.directive_key):
		var out := {}
		for k: Variant in (v as Dictionary):
			if String(k) != spec.directive_key:
				out[k] = (v as Dictionary)[k]
		return out
	return v


static func _has_directive(v: Variant, spec: DataPackSpec) -> bool:
	var stack: Array = [v]
	while not stack.is_empty():
		var node: Variant = stack.pop_back()
		if node is Dictionary:
			if (node as Dictionary).has(spec.directive_key):
				return true
			stack.append_array((node as Dictionary).values())
		elif node is Array:
			stack.append_array(node as Array)
	return false


static func _kind(v: Variant) -> String:
	if v is Dictionary:
		return "object"
	if v is Array:
		return "list"
	if v is String:
		return "text"
	if v is bool:
		return "true/false"
	if v is int or v is float:
		return "number"
	return "null"


## A value keeps the kind the loader was written for. Only a null in the lower layer accepts any plain value.
static func _same_kind(base: Variant, over: Variant) -> bool:
	var kb := _kind(base)
	var ko := _kind(over)
	return kb == ko or (kb == "null" and ko != "object" and ko != "list")


static func _kind_names(have: Dictionary) -> String:
	var names: Array = have.keys()
	names.sort()
	return " or ".join(PackedStringArray(names))


# ---------------------------------------------------------------------------------------------- siblings alike
# What a loader was written against is the data the game ships. A value a pack adds or changes is therefore held
# to the shape of its siblings (the other rows of its collection, the other files of its registry, or the value
# it replaces), at every depth: the same kind of value under the same key, the same kind of item in the same list.
# Nothing here knows what a key means, so no model kind (voxel grid, mesh, rig) is assumed; a key the siblings
# do not have is free, unless every entry beside it is a container (a map of rows), which it then must be too.

static func _new_shape() -> Dictionary:
	return {"kinds": {}, "keys": {}, "items": null}


static func _shape_add(shape: Dictionary, v: Variant) -> void:
	(shape["kinds"] as Dictionary)[_kind(v)] = true
	if v is Dictionary:
		var keys := shape["keys"] as Dictionary
		for k: Variant in (v as Dictionary):
			if not keys.has(k):
				keys[k] = _new_shape()
			_shape_add(keys[k] as Dictionary, (v as Dictionary)[k])
	elif v is Array:
		if typeof(shape["items"]) == TYPE_NIL:
			shape["items"] = _new_shape()
		for x: Variant in (v as Array):
			_shape_add(shape["items"] as Dictionary, x)


static func _shape_merge(into: Dictionary, other: Dictionary) -> void:
	(into["kinds"] as Dictionary).merge(other["kinds"] as Dictionary)
	var keys := into["keys"] as Dictionary
	for k: Variant in (other["keys"] as Dictionary):
		if not keys.has(k):
			keys[k] = _new_shape()
		_shape_merge(keys[k] as Dictionary, (other["keys"] as Dictionary)[k] as Dictionary)
	if typeof(other["items"]) != TYPE_NIL:
		if typeof(into["items"]) == TYPE_NIL:
			into["items"] = _new_shape()
		_shape_merge(into["items"] as Dictionary, other["items"] as Dictionary)


## The shape that a set of sibling values has between them: {kinds, keys: {key: shape}, items: shape or null}.
static func shape_of(values: Array) -> Dictionary:
	var shape := _new_shape()
	for v: Variant in values:
		_shape_add(shape, v)
	return shape


## The shape of "any entry" of an object: every key's shape merged. Worked out on first need.
static func _shape_each(shape: Dictionary) -> Dictionary:
	if not shape.has("each"):
		var each := _new_shape()
		for k: Variant in (shape["keys"] as Dictionary):
			_shape_merge(each, (shape["keys"] as Dictionary)[k] as Dictionary)
		shape["each"] = each
	return shape["each"] as Dictionary


## "" when `cand` has, wherever it and its siblings both have a value, a kind of value the siblings use there.
## `tail` ends the reason ("the rows already there have"). `path` is the dotted place inside the entry.
static func siblings_alike(cand: Variant, shape: Variant, tail: String, path := "") -> String:
	if not (shape is Dictionary):
		return ""
	var kinds := (shape as Dictionary)["kinds"] as Dictionary
	var kind := _kind(cand)
	if not kinds.is_empty() and not kinds.has(kind):
		# Siblings that only ever hold null say nothing about a plain value; they do rule out a container.
		var only_null := kinds.size() == 1 and kinds.has("null")
		if not only_null or kind == "object" or kind == "list":
			return "'%s' is %s; %s %s" % [path if path != "" else "(the entry)", kind, tail, _kind_names(kinds)]
	if cand is Dictionary:
		var keys := (shape as Dictionary)["keys"] as Dictionary
		for k_v: Variant in (cand as Dictionary):
			var child := String(k_v) if path == "" else path + "." + String(k_v)
			var reason := ""
			if keys.has(k_v):
				reason = siblings_alike((cand as Dictionary)[k_v], keys[k_v], tail, child)
			elif not keys.is_empty():
				var each := _shape_each(shape as Dictionary)
				var ek := each["kinds"] as Dictionary
				if ek.size() == 1 and (ek.has("object") or ek.has("list")):
					reason = siblings_alike((cand as Dictionary)[k_v], each, tail, child)
			if reason != "":
				return reason
	elif cand is Array and typeof((shape as Dictionary)["items"]) != TYPE_NIL:
		for x: Variant in (cand as Array):
			var reason := siblings_alike(x, (shape as Dictionary)["items"], tail, path + "[]")
			if reason != "":
				return reason
	return ""


const ROWS_TAIL := "the rows already there have"
const FILES_TAIL := "the game's own files of this kind have"
const VALUE_TAIL := "the value it replaces has"


## "" when a list replaced whole holds only the kinds of value it held before.
static func _list_kinds_reason(base: Array, over: Array) -> String:
	var have := {}
	for v: Variant in base:
		have[_kind(v)] = true
	if have.is_empty():
		return ""
	for v: Variant in over:
		if not have.has(_kind(v)):
			return "the list held %s, the pack puts %s in it" % [_kind_names(have), _kind(v)]
	return ""


## "" when `doc` has every top-level key of `base` with the same kind (a file replaced whole).
static func _shape_reason(base: Variant, doc: Variant) -> String:
	if not (base is Dictionary) or not (doc is Dictionary):
		return ""
	for k: Variant in (base as Dictionary):
		if not (doc as Dictionary).has(k):
			return "the replacement drops the key '%s'" % String(k)
		if not _same_kind((base as Dictionary)[k], (doc as Dictionary)[k]):
			return "'%s' is %s, it was %s" % [String(k), _kind((doc as Dictionary)[k]), _kind((base as Dictionary)[k])]
	return ""


static func _copy(v: Variant) -> Variant:
	if v is Dictionary:
		return (v as Dictionary).duplicate(true)
	if v is Array:
		return (v as Array).duplicate(true)
	return v


# ---------------------------------------------------------------------------------------------- rows
## "" when a merged row satisfies its collection's rules. `col` is null for collections the spec does not name.
static func validate_row(row: Variant, col: Variant, row_id: String, _spec: DataPackSpec) -> String:
	if typeof(col) == TYPE_NIL:
		return ""
	var c := col as Dictionary
	if not (row is Dictionary):
		return "row is not an object"
	if String(c["kind"]) == "list":
		var have: Variant = (row as Dictionary).get(String(c["key"]))
		if not (have is String) or (have as String) != row_id:
			return "row changes its own '%s'" % String(c["key"])
	for req: Variant in (c.get("required", []) as Array):
		if not bool(DataPackSpec.dig(row, String(req))["found"]):
			return "missing required key '%s'" % String(req)
	return ""


## "id" when every row is an object with its own unique string "id", else "".
static func _auto_key(rows: Array) -> String:
	if rows.is_empty():
		return ""
	var seen := {}
	for r: Variant in rows:
		if not (r is Dictionary):
			return ""
		var id: Variant = (r as Dictionary).get("id")
		if not (id is String) or seen.has(id):
			return ""
		seen[id] = true
	return "id"


static func _owner_key(col_path: String, row_id: String) -> String:
	return col_path + "\n" + row_id


## {lower-case id: id} for the rows of a collection (`ids` as the layer found them).
static func _fold_ids(ids: Array) -> Dictionary:
	var out := {}
	for id_v: Variant in ids:
		if id_v is String and not out.has((id_v as String).to_lower()):
			out[(id_v as String).to_lower()] = id_v
	return out


## The keys (at most three, quoted, in the first row's order) that every object in `rows` has and `cand` lacks.
static func _missing_common_keys(cand: Variant, rows: Array) -> String:
	if not (cand is Dictionary):
		return ""
	var first: Variant = null
	for r: Variant in rows:
		if r is Dictionary:
			first = r
			break
	if typeof(first) == TYPE_NIL:
		return ""
	var out := PackedStringArray()
	for k: Variant in (first as Dictionary):
		if (cand as Dictionary).has(k):
			continue
		var everywhere := true
		for r: Variant in rows:
			if r is Dictionary and not (r as Dictionary).has(k):
				everywhere = false
				break
		if everywhere:
			out.append("'%s'" % String(k))
			if out.size() == 3:
				break
	return ", ".join(out)


static func _list_ids(rows: Array, key: String) -> Array:
	var out: Array = []
	for r: Variant in rows:
		if r is Dictionary and (r as Dictionary).get(key) is String:
			out.append((r as Dictionary)[key])
	return out


## The layer that last wrote the value at `where`: its own claim, else the claim on the nearest value around it
## that a layer set or replaced whole (a pack that replaced "classes" wrote "classes.lane" too), else the layer
## that supplied the file.
static func _owner_at(ctx: Ctx, where: String) -> String:
	var at := where
	while true:
		var key := _owner_key("", at)
		if ctx.owners.has(key):
			return String(ctx.owners[key])
		var dot := at.rfind(".")
		if dot < 0:
			return ctx.base_owner
		at = at.substr(0, dot)
	return ctx.base_owner


## Records that this layer now owns the value at `where`; returns the layer that owned it before.
static func _claim(ctx: Ctx, where: String) -> String:
	var prev := _owner_at(ctx, where)
	ctx.owners[_owner_key("", where)] = ctx.layer
	return prev


## Decides one row. Returns {"verdict": "keep" | "set" | "drop", "row": Variant}.
static func _apply_row(ctx: Ctx, col: Variant, col_path: String, where: String, row_id: String, exists: bool,
		base_row: Variant, over_row: Variant, rows: Array) -> Dictionary:
	var spec := ctx.spec
	var okey := _owner_key(col_path, row_id)
	var prev := String(ctx.owners[okey]) if ctx.owners.has(okey) else _owner_at(ctx, where)
	var directive := _directive(over_row, spec)
	var keep := {"verdict": "keep", "row": null}
	# The rows as this layer found them: a pack is held to what was there, not to what it has just written.
	if not ctx.shapes.has(where):
		ctx.shapes[where] = shape_of(rows)
	var shape: Variant = ctx.shapes[where]
	if directive == "remove":
		if not exists:
			var by := String(ctx.owners.get(okey, ""))
			ctx.event("noop", where, row_id, "", "nothing to remove: no such row"
					+ ((" (%s already removed it)" % by) if by != "" else ""))
			return keep
		if typeof(col) != TYPE_NIL and bool((col as Dictionary).get("append_only", false)):
			ctx.event("reject", where, row_id, "", APPEND_ONLY_REASON)
			return keep
		ctx.owners[okey] = ctx.layer
		ctx.event("remove", where, row_id, prev)
		return {"verdict": "drop", "row": null}
	var cand: Variant
	if not exists:
		if not spec.is_row_id(row_id):
			ctx.event("reject", where, row_id, "", "id is not allowed (letters, digits, '_', '.', ':', '-')")
			return keep
		cand = _strip(over_row, spec)
		if _has_directive(cand, spec):
			ctx.event("reject", where, row_id, "", "a new row cannot hold '%s' directives" % spec.directive_key)
			return keep
		# A row a lower layer removed is gone: what arrives now is a new row, held to the rules of one, and the
		# report names the layer whose removal it undoes (a conflict when that is another pack).
		var gone := String(ctx.owners.get(okey, ""))
		var new_reason := validate_row(cand, col, row_id, spec)
		if new_reason == "":
			new_reason = siblings_alike(cand, shape, ROWS_TAIL)
		if new_reason != "":
			if gone != "" and gone != ctx.layer:
				new_reason += " (%s removed this row, so it is a new row here and must be whole)" % gone
			ctx.event("reject", where, row_id, "", new_reason)
			return keep
		# An id that differs from a row's only by letter case is legal and almost always a mistake: say so.
		var fold := ctx.folded.get(where, {}) as Dictionary
		var twin := String(fold.get(row_id.to_lower(), row_id))
		if twin != row_id:
			ctx.event("warn", where, row_id, "", "id differs only by letter case from the row '%s' already there; it is added as a separate row" % twin)
		elif ctx.folded.has(where):
			fold[row_id.to_lower()] = row_id
		# An override written for a row that another layer has since removed arrives as a part of a row.
		if gone != "" and gone != ctx.layer:
			var lacks := _missing_common_keys(cand, rows)
			if lacks != "":
				ctx.event("warn", where, row_id, "", "%s removed this row; it is put back without %s, which every other row has" % [gone, lacks])
		ctx.owners[okey] = ctx.layer
		ctx.event("add", where, row_id, gone)
		return {"verdict": "set", "row": _copy(cand)}
	if directive == "replace" or not (base_row is Dictionary and over_row is Dictionary):
		if _kind(base_row) != _kind(over_row):
			ctx.event("reject", where, row_id, "", "type mismatch: %s over %s" % [_kind(over_row), _kind(base_row)])
			return keep
		cand = _copy(_strip(over_row, spec))
		if _has_directive(cand, spec):
			ctx.event("reject", where, row_id, "",
					"a replaced row cannot hold '%s' directives" % spec.directive_key)
			return keep
	else:
		cand = _copy(base_row)
		if not _merge_dict(cand as Dictionary, over_row as Dictionary, false, "", where + "[" + row_id + "]", ctx, true):
			ctx.event("reject", where, row_id, "", "a value inside the row was rejected, so the row is unchanged")
			return keep
	var reason := validate_row(cand, col, row_id, spec)
	if reason == "":
		reason = siblings_alike(cand, shape, ROWS_TAIL)
	if reason != "":
		ctx.event("reject", where, row_id, "", reason)
		return keep
	ctx.owners[okey] = ctx.layer
	ctx.event("override", where, row_id, prev)
	return {"verdict": "set", "row": cand}


static func _merge_map_rows(bmap: Dictionary, omap: Dictionary, col: Variant, col_path: String, where: String,
		ctx: Ctx) -> void:
	if not ctx.folded.has(where):
		ctx.folded[where] = _fold_ids(bmap.keys())
	for rid_v: Variant in omap:
		var rid := String(rid_v)
		if rid == ctx.spec.directive_key:
			continue
		var exists := bmap.has(rid_v)
		var res := _apply_row(ctx, col, col_path, where, rid, exists, bmap.get(rid_v), omap[rid_v], bmap.values())
		if String(res["verdict"]) == "set":
			bmap[rid_v] = res["row"]
		elif String(res["verdict"]) == "drop":
			bmap.erase(rid_v)


static func _merge_list_rows(blist: Array, olist: Array, key: String, col: Variant, col_path: String,
		where: String, ctx: Ctx) -> void:
	if not ctx.folded.has(where):
		ctx.folded[where] = _fold_ids(_list_ids(blist, key))
	for orow: Variant in olist:
		var rid_v: Variant = (orow as Dictionary).get(key) if orow is Dictionary else null
		if not (rid_v is String) or (rid_v as String) == "":
			ctx.event("reject", where, "", "", "row has no string '%s'" % key)
			continue
		var rid := rid_v as String
		var idx := -1
		for i: int in blist.size():
			var brow: Variant = blist[i]
			if brow is Dictionary:
				var have: Variant = (brow as Dictionary).get(key)
				if have is String and (have as String) == rid:
					idx = i
					break
		var res := _apply_row(ctx, col, col_path, where, rid, idx >= 0, blist[idx] if idx >= 0 else null, orow, blist)
		if String(res["verdict"]) == "set":
			if idx >= 0:
				blist[idx] = res["row"]
			else:
				blist.append(res["row"])
		elif String(res["verdict"]) == "drop":
			blist.remove_at(idx)


## Merges `over` into `base` in place. `dotted` is the path from the document root while it is still made of
## object keys only; `in_doc` is false inside a row, where the spec's collections no longer apply.
## Returns false when a quiet merge hit a reject.
static func _merge_dict(base: Dictionary, over: Dictionary, in_doc: bool, dotted: String, where: String, ctx: Ctx,
		quiet: bool) -> bool:
	var spec := ctx.spec
	var ok := true
	for k_v: Variant in over:
		var k := String(k_v)
		if k == spec.directive_key:
			continue
		var child := k if dotted == "" else dotted + "." + k
		var cwhere := k if where == "" else where + "." + k
		var ov: Variant = over[k_v]
		var directive := _directive(ov, spec)
		if directive == "remove":
			if not quiet:
				# Outside a row every key is something a loader reads by name: it can change, never vanish.
				if base.has(k_v):
					ctx.event("reject", cwhere, "", "", STRUCTURE_REASON)
					ok = false
				else:
					ctx.event("noop", cwhere, "", "", "nothing to remove: no such key")
			elif base.has(k_v):
				base.erase(k_v)
			continue
		if not base.has(k_v) or directive == "replace":
			var existed := base.has(k_v)
			var cand: Variant = _strip(ov, spec)
			if _has_directive(cand, spec):
				ctx.event("reject", cwhere, "", "", "a new value cannot hold '%s' directives" % spec.directive_key)
				ok = false
				continue
			if existed and not _same_kind(base[k_v], cand):
				ctx.event("reject", cwhere, "", "", "type mismatch: %s over %s" % [_kind(cand), _kind(base[k_v])])
				ok = false
				continue
			var was_reason := ""
			if existed:
				was_reason = _shape_reason(base[k_v], cand)
				if was_reason == "":
					was_reason = siblings_alike(cand, shape_of([base[k_v]]), VALUE_TAIL, k)
			if was_reason != "":
				ctx.event("reject", cwhere, "", "", was_reason)
				ok = false
				continue
			base[k_v] = _copy(cand)
			if not quiet:
				var prev := _claim(ctx, cwhere)
				ctx.event("set", cwhere, "", prev if existed else "")
			continue
		var bv: Variant = base[k_v]
		if bv is Dictionary and ov is Dictionary:
			var col: Variant = spec.collection(ctx.rel, child) if in_doc else null
			if typeof(col) != TYPE_NIL and String((col as Dictionary)["kind"]) == "map" and not quiet:
				_merge_map_rows(bv as Dictionary, ov as Dictionary, col, child, cwhere, ctx)
			elif not _merge_dict(bv as Dictionary, ov as Dictionary, in_doc, child, cwhere, ctx, quiet):
				ok = false
		elif bv is Array and ov is Array:
			var lcol: Variant = spec.collection(ctx.rel, child) if in_doc else null
			var declared := typeof(lcol) != TYPE_NIL and String((lcol as Dictionary)["kind"]) == "list"
			var key := String((lcol as Dictionary)["key"]) if declared else _auto_key(bv as Array)
			if key == "":
				if _has_directive(ov, spec):
					ctx.event("reject", cwhere, "", "",
							"list has no id key, so it is replaced whole and cannot hold directives")
					ok = false
					continue
				var list_reason := _list_kinds_reason(bv as Array, ov as Array)
				if list_reason == "":
					list_reason = siblings_alike(ov, shape_of([bv]), VALUE_TAIL, k)
				if list_reason != "":
					ctx.event("reject", cwhere, "", "", list_reason)
					ok = false
					continue
				base[k_v] = _copy(ov)
				if not quiet:
					ctx.event("replace_list", cwhere, "", _claim(ctx, cwhere))
			elif quiet:
				var sub := Ctx.new(spec, ctx.rel, ctx.layer, Report.new(ctx.report.limit), {}, ctx.base_owner)
				_merge_list_rows(bv as Array, ov as Array, key, null, "", cwhere, sub)
				for e: Variant in sub.report.events:
					if String((e as Dictionary)["severity"]) == "error":
						ctx.report.events.append(e)
						ok = false
			else:
				_merge_list_rows(bv as Array, ov as Array, key, lcol, child if typeof(lcol) != TYPE_NIL else cwhere, cwhere, ctx)
		elif not _same_kind(bv, ov):
			ctx.event("reject", cwhere, "", "", "type mismatch: %s over %s" % [_kind(ov), _kind(bv)])
			ok = false
		else:
			base[k_v] = ov
			if not quiet:
				ctx.event("set", cwhere, "", _claim(ctx, cwhere))
	return ok


# ---------------------------------------------------------------------------------------------- documents
## "" when a whole (new or merged) file satisfies its registry's document rules.
static func validate_document(doc: Variant, rel: String, spec: DataPackSpec) -> String:
	if not (doc is Dictionary):
		return "the file's root is not an object"
	var reg: Variant = spec.registry_for(rel)
	if typeof(reg) == TYPE_NIL or not (reg as Dictionary).has("document"):
		return ""
	var block := (reg as Dictionary)["document"] as Dictionary
	for req: Variant in (block.get("required", []) as Array):
		if not bool(DataPackSpec.dig(doc, String(req))["found"]):
			return "missing required key '%s'" % String(req)
	var field := String(block.get("id_field", ""))
	if field != "":
		var stem := rel.get_file().trim_suffix(".json")
		var have: Variant = (doc as Dictionary).get(field)
		if not (have is String) or (have as String) != stem:
			return "'%s' must equal the file name '%s'" % [field, stem]
	return ""


## A file no lower layer has: drop the rows of its declared collections that break the rules.
static func prune_new_document(doc: Dictionary, ctx: Ctx) -> void:
	var spec := ctx.spec
	var reg: Variant = spec.registry_for(ctx.rel)
	if typeof(reg) == TYPE_NIL:
		return
	for col_v: Variant in ((reg as Dictionary).get("collections", []) as Array):
		var col := col_v as Dictionary
		var path := String(col["path"])
		var got := DataPackSpec.dig(doc, path)
		if not bool(got["found"]):
			continue
		var rows: Variant = got["value"]
		if String(col["kind"]) == "map" and rows is Dictionary:
			var map := rows as Dictionary
			for rid_v: Variant in map.keys():
				var rid := String(rid_v)
				var reason := "" if spec.is_row_id(rid) else "id is not allowed"
				if reason == "":
					reason = validate_row(map[rid_v], col, rid, spec)
				if reason != "":
					map.erase(rid_v)
					ctx.event("reject", path, rid, "", reason)
		elif String(col["kind"]) == "list" and rows is Array:
			var list := rows as Array
			var key := String(col["key"])
			var kept: Array = []
			var seen := {}
			for row: Variant in list:
				var rid_v: Variant = (row as Dictionary).get(key) if row is Dictionary else null
				if not (rid_v is String) or (rid_v as String) == "":
					ctx.event("reject", path, "", "", "row has no string '%s'" % key)
					continue
				var rid := rid_v as String
				var reason := "" if spec.is_row_id(rid) else "id is not allowed"
				if reason == "" and seen.has(rid):
					reason = "id appears twice"
				if reason == "":
					reason = validate_row(row, col, rid, spec)
				if reason != "":
					ctx.event("reject", path, rid, "", reason)
					continue
				seen[rid] = true
				kept.append(row)
			list.assign(kept)


## {collection path: [row ids in order]} for the append-only collections of the file at `rel`.
static func _append_only_ids(doc: Variant, rel: String, spec: DataPackSpec) -> Dictionary:
	var out := {}
	if typeof(doc) == TYPE_NIL:
		return out
	for col_v: Variant in spec.append_only_collections(rel):
		out[String((col_v as Dictionary)["path"])] = DataPackSpec.row_ids(doc, col_v as Dictionary)
	return out


## "" when every append-only collection still starts with the rows it had, else the first collection that does not.
static func _append_only_broken(before: Dictionary, doc: Variant, rel: String, spec: DataPackSpec) -> String:
	if before.is_empty():
		return ""
	for col_v: Variant in spec.append_only_collections(rel):
		var path := String((col_v as Dictionary)["path"])
		var was := before.get(path, []) as Array
		var now := DataPackSpec.row_ids(doc, col_v as Dictionary)
		if now.size() < was.size() or now.slice(0, was.size()) != was:
			return path
	return ""


## Returns the document after `overlay` (already content-checked) is applied to `base` (null = the file does
## not exist yet). `base` is consumed. A rejected overlay returns `base` unchanged.
static func merge_document(base: Variant, overlay: Variant, ctx: Ctx) -> Variant:
	var spec := ctx.spec
	if not (overlay is Dictionary):
		ctx.event("reject", "", "", "", "the file's root is not an object")
		return base
	var directive := _directive(overlay, spec)
	var whole := typeof(base) == TYPE_NIL or str(directive) == "replace"
	if directive == "remove":
		ctx.event("reject", "", "", "", "a file is removed with the manifest's remove_files, not with a directive")
		return base
	var mark := ctx.report.mark()
	var owners_before := ctx.owners.duplicate()
	var fixed := _append_only_ids(base, ctx.rel, spec)
	if whole:
		var doc: Variant = _copy(_strip(overlay, spec))
		if _has_directive(doc, spec):
			ctx.event("reject", "", "", "",
					"a new or replaced file cannot hold '%s' directives" % spec.directive_key)
			return base
		var new_reason := validate_document(doc, ctx.rel, spec)
		if new_reason == "":
			if typeof(base) == TYPE_NIL:
				new_reason = siblings_alike(doc, ctx.reference, FILES_TAIL)
			else:
				new_reason = _shape_reason(base, doc)
				if new_reason == "":
					new_reason = siblings_alike(doc, shape_of([base]), VALUE_TAIL)
		if new_reason != "":
			ctx.event("reject", "", "", "", new_reason)
			return base
		ctx.event("add_file" if typeof(base) == TYPE_NIL else "replace_file", "", "", ctx.gone_owner if typeof(base) == TYPE_NIL else ctx.base_owner)
		prune_new_document(doc as Dictionary, ctx)
		var lost := _append_only_broken(fixed, doc, ctx.rel, spec)
		if lost != "":
			ctx.report.rollback(mark)
			ctx.event("reject", lost, "", "", APPEND_ONLY_REASON)
			return base
		ctx.owners.clear()
		ctx.took_file = true
		return doc
	if not (base is Dictionary):
		ctx.event("reject", "", "", "", "the core file's root is not an object; replace the file whole instead")
		return base
	var backup: Variant = _copy(base)
	_merge_dict(base as Dictionary, overlay as Dictionary, true, "", "", ctx, false)
	var reason := validate_document(base, ctx.rel, spec)
	if reason == "" and _append_only_broken(fixed, base, ctx.rel, spec) != "":
		reason = "'%s': %s" % [_append_only_broken(fixed, base, ctx.rel, spec), APPEND_ONLY_REASON]
	if reason != "":
		ctx.report.rollback(mark)
		ctx.owners.clear()
		ctx.owners.merge(owners_before)
		ctx.event("reject", "", "", "", "after merging, " + reason)
		return backup
	return base
