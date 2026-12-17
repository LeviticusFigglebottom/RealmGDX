class_name DataPackMerge
extends RefCounted
## Merges one pack (or theme override) document onto a base document: add, override and remove rows by id.
## Rules: docs/prod/packs/DESIGN.md §3. Twin of tools/mod_lint/packlib/merge.py, function for function; the
## shared fixture tools/mod_lint/tests/fixtures/expected.json keeps the two equal.
## Pure data in, data out: this file never touches the file system and never instantiates anything.

const SEVERITY := {"reject": "error", "noop": "warn", "warn": "warn"}
const APPEND_ONLY_REASON := "rows of this registry cannot be removed or reordered: saves and built-in tables refer to them by position"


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
			"action": action, "severity": String(SEVERITY.get(action, "info")), "layer": layer,
			"file": rel, "where": where, "id": row_id, "previous": prev, "reason": reason,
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
	if low.contains(".."):
		for seg: String in s.replace("\\", "/").split("/"):
			if seg.strip_edges() == "..":
				return "path with '..' is not allowed in a pack: '%s'" % s.substr(0, 80)
	return ""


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
	return "value"


static func _copy(v: Variant) -> Variant:
	if v is Dictionary:
		return (v as Dictionary).duplicate(true)
	if v is Array:
		return (v as Array).duplicate(true)
	return v


# ---------------------------------------------------------------------------------------------- rows
## "" when a merged row satisfies its collection's rules. `col` is null for collections the spec does not name.
static func validate_row(row: Variant, col: Variant, row_id: String, _spec: DataPackSpec) -> String:
	if col == null:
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


## Records that this layer now owns the value at `where`; returns the layer that owned it before.
static func _claim(ctx: Ctx, where: String) -> String:
	var key := _owner_key("", where)
	var prev := String(ctx.owners.get(key, ctx.base_owner))
	ctx.owners[key] = ctx.layer
	return prev


## Decides one row. Returns {"verdict": "keep" | "set" | "drop", "row": Variant}.
static func _apply_row(ctx: Ctx, col: Variant, col_path: String, where: String, row_id: String, exists: bool,
		base_row: Variant, over_row: Variant) -> Dictionary:
	var spec := ctx.spec
	var okey := _owner_key(col_path, row_id)
	var prev := String(ctx.owners.get(okey, ctx.base_owner))
	var directive := _directive(over_row, spec)
	var keep := {"verdict": "keep", "row": null}
	if directive == "remove":
		if not exists:
			ctx.event("noop", where, row_id, "", "nothing to remove: no such row")
			return keep
		if col != null and bool((col as Dictionary).get("append_only", false)):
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
		var new_reason := validate_row(cand, col, row_id, spec)
		if new_reason != "":
			ctx.event("reject", where, row_id, "", new_reason)
			return keep
		ctx.owners[okey] = ctx.layer
		ctx.event("add", where, row_id)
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
	if reason != "":
		ctx.event("reject", where, row_id, "", reason)
		return keep
	ctx.owners[okey] = ctx.layer
	ctx.event("override", where, row_id, prev)
	return {"verdict": "set", "row": cand}


static func _merge_map_rows(bmap: Dictionary, omap: Dictionary, col: Variant, col_path: String, where: String,
		ctx: Ctx) -> void:
	for rid_v: Variant in omap:
		var rid := String(rid_v)
		if rid == ctx.spec.directive_key:
			continue
		var exists := bmap.has(rid_v)
		var res := _apply_row(ctx, col, col_path, where, rid, exists, bmap.get(rid_v), omap[rid_v])
		if String(res["verdict"]) == "set":
			bmap[rid_v] = res["row"]
		elif String(res["verdict"]) == "drop":
			bmap.erase(rid_v)


static func _merge_list_rows(blist: Array, olist: Array, key: String, col: Variant, col_path: String,
		where: String, ctx: Ctx) -> void:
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
		var res := _apply_row(ctx, col, col_path, where, rid, idx >= 0, blist[idx] if idx >= 0 else null, orow)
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
			if base.has(k_v):
				base.erase(k_v)
				if not quiet:
					ctx.event("remove", cwhere, "", _claim(ctx, cwhere))
			elif not quiet:
				ctx.event("noop", cwhere, "", "", "nothing to remove: no such key")
			continue
		if not base.has(k_v) or directive == "replace":
			var existed := base.has(k_v)
			var cand: Variant = _strip(ov, spec)
			if _has_directive(cand, spec):
				ctx.event("reject", cwhere, "", "", "a new value cannot hold '%s' directives" % spec.directive_key)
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
			if col != null and String((col as Dictionary)["kind"]) == "map" and not quiet:
				_merge_map_rows(bv as Dictionary, ov as Dictionary, col, child, cwhere, ctx)
			elif not _merge_dict(bv as Dictionary, ov as Dictionary, in_doc, child, cwhere, ctx, quiet):
				ok = false
		elif bv is Array and ov is Array:
			var lcol: Variant = spec.collection(ctx.rel, child) if in_doc else null
			var declared := lcol != null and String((lcol as Dictionary)["kind"]) == "list"
			var key := String((lcol as Dictionary)["key"]) if declared else _auto_key(bv as Array)
			if key == "":
				if _has_directive(ov, spec):
					ctx.event("reject", cwhere, "", "",
							"list has no id key, so it is replaced whole and cannot hold directives")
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
				_merge_list_rows(bv as Array, ov as Array, key, lcol, child if lcol != null else cwhere, cwhere, ctx)
		elif bv is Dictionary or bv is Array or ov is Dictionary or ov is Array:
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
	if reg == null or not (reg as Dictionary).has("document"):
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
	if reg == null:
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
	if doc == null:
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
	var whole := base == null or directive == "replace"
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
		if new_reason != "":
			ctx.event("reject", "", "", "", new_reason)
			return base
		ctx.event("add_file" if base == null else "replace_file", "", "", "" if base == null else ctx.base_owner)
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
