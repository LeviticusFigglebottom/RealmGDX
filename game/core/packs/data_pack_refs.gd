extends RefCounted
## What a pack's rows name must exist: a good, an item, a hoard, a spell (`refs` in data/packs/registries.json).
## Mirrors tools/mod_lint/packlib/refs.py. Asked on the merged document, for the rows a pack wrote. (DataPacks preloads it.)

const NAMES_SHOWN := 12
## Tests only (the planted fault): true asks nothing, as before the rule.
static var planted_off := false


## The names at `field` of a row: "goal.good", "table[].item" (each entry), "ends[].take{}" (each key).
static func named(row: Variant, field: String) -> Array:
	var here: Array = [row]
	for part: String in field.split("."):
		var name := part.replace("[]", "").replace("{}", "")
		var got: Array = []
		for v: Variant in here:
			if not (v is Dictionary) or not (v as Dictionary).has(name):
				continue
			var vals: Array = [(v as Dictionary)[name]]
			for _i in part.count("[]"):
				var inner: Array = []
				for y: Variant in vals:
					if y is Array:
						inner.append_array(y as Array)
				vals = inner
			if part.ends_with("{}"):
				var keys: Array = []
				for y: Variant in vals:
					if y is Dictionary:
						keys.append_array((y as Dictionary).keys())
				vals = keys
			got.append_array(vals)
		here = got
	return here.filter(func(n: Variant) -> bool: return n is String and String(n) != "")


## The names there are, in order; null when the document that holds them is not there to ask.
static func known(ref: Dictionary, rel: String, doc: Variant, spec: DataPackSpec, load_doc: Callable) -> Variant:
	if bool(ref.get("market", false)):
		var prices: Variant = (spec.raw.get("market", {}) as Dictionary).get("base_price")
		return (prices as Dictionary).keys() if prices is Dictionary else null
	var other := String(ref["doc"])
	var parts := rel.split("/")
	if other.contains("*") and parts.size() > 2:
		other = other.replace("*", parts[1])
	var at := DataPackSpec.dig(doc if other == rel else load_doc.call(other), String(ref["at"]))
	if at["value"] is Dictionary:
		return (at["value"] as Dictionary).keys()
	if at["value"] is Array:
		var ids: Array = []
		for r: Variant in at["value"]:
			if r is Dictionary and (r as Dictionary).get(ref.get("key", "id")) is String:
				ids.append(r[ref.get("key", "id")])
		return ids
	return null


## "" when everything the row names exists, else the reason in plain words.
static func problem(row: Variant, col: Dictionary, rel: String, doc: Variant, spec: DataPackSpec, load_doc: Callable, memo: Dictionary) -> String:
	for ch: Dictionary in col.get("choices", []):
		var why := _choice(row, ch)
		if why != "":
			return why
	for ref: Dictionary in col.get("refs", []):
		var names := named(row, String(ref["field"]))
		if names.is_empty():
			continue
		if ref.has("file"):
			for n: Variant in names:
				if not (ref["file"] as Array).any(func(f: String) -> bool: return typeof(load_doc.call(f.replace("{}", String(n)))) != TYPE_NIL):
					return "the %s '%s' has no file %s" % [ref["what"], n, String((ref["file"] as Array)[0]).replace("{}", String(n))]
			continue
		var key := "%s\n%s\n%s" % [ref.get("doc", ""), ref.get("at", ""), ref.get("market", false)]
		if not memo.has(key):
			memo[key] = known(ref, rel, doc, spec, load_doc)
		if not (memo[key] is Array):
			continue
		var have: Array = memo[key]
		for n: Variant in names:
			if not have.has(n):
				var shown := ", ".join(PackedStringArray(have.slice(0, NAMES_SHOWN))) + (", ..." if have.size() > NAMES_SHOWN else "")
				return "there is no %s '%s' (%s); there are: %s" % [ref["what"], n, ref["field"], shown]
	return ""


## "" when the row is of a kind there is and says what that kind needs, else the reason. A row that has the field `unless`
## names is of another sort and is not asked (an errand a resident asks in talk ends by its `ways`).
static func _choice(row: Variant, ch: Dictionary) -> String:
	if ch.has("unless") and row is Dictionary and (row as Dictionary).get(ch["unless"]) is Array and not ((row as Dictionary)[ch["unless"]] as Array).is_empty():
		return ""
	var parts := String(ch["field"]).split(".")
	var at: Variant = row
	for i in parts.size() - 1:
		at = (at as Dictionary).get(parts[i]) if at is Dictionary else null
	if not (at is Dictionary):
		return ""
	var of: Dictionary = ch["of"]
	var got: Variant = (at as Dictionary).get(parts[-1], ch["default"])
	if not (got is String) or not of.has(got):
		return "there is no %s '%s' (%s); there are: %s" % [ch["what"], str(got), ch["field"], ", ".join(PackedStringArray(of.keys()))]
	for need: String in of[got]:
		var v: Variant = (at as Dictionary).get(need)
		if typeof(v) == TYPE_NIL or (v is String and String(v) == ""):
			return "the %s '%s' needs \"%s\" (%s)" % [ch["what"], got, need, ".".join(parts.slice(0, -1))]
	return ""


## Takes every pack-written row that names something that is not there out of `doc` (a row of the game's goes back to what
## the game ships), and says so in the report. `load_doc` (rel) answers the merged document at another path.
static func refuse_unknown(doc: Variant, rel: String, owners: Dictionary, file_owner: String, spec: DataPackSpec, load_doc: Callable, rep: DataPackMerge.Report) -> void:
	var reg: Variant = spec.registry_for(rel)
	if planted_off or not (reg is Dictionary) or not (doc is Dictionary):
		return
	var memo := {}
	for col: Dictionary in (reg as Dictionary).get("collections", []):
		if not col.has("refs") and not col.has("choices"):
			continue
		var path := String(col["path"])
		var rows: Variant = DataPackSpec.dig(doc, path)["value"]
		if not (rows is Dictionary or rows is Array):
			continue
		var is_map := rows is Dictionary
		var ids: Array = (rows as Dictionary).keys() if is_map else (rows as Array).map(func(r: Variant) -> String:
			return str((r as Dictionary).get(col["key"], "")) if r is Dictionary else "")
		var drop: Array = []
		for i in ids.size():
			var rid := String(ids[i])
			var by := String(owners.get(DataPackMerge._owner_key(path, rid), file_owner))
			if not by.begins_with("pack:"):
				continue
			var why := problem(rows[rid] if is_map else rows[i], col, rel, doc, spec, load_doc, memo)
			if why == "":
				continue
			rep.add("reject", by, rel, path, rid, "", why)
			var core: Variant = DataPackSpec.dig(DataRoot.load_core_json(rel), path)["value"]
			var old: Variant = null
			if is_map and core is Dictionary:
				old = (core as Dictionary).get(rid)
			elif core is Array:
				for r: Variant in core:
					if r is Dictionary and str((r as Dictionary).get(col["key"], "")) == rid:
						old = r
			if typeof(old) == TYPE_NIL:
				drop.push_front(rid if is_map else i)
			elif is_map:
				(rows as Dictionary)[rid] = old
			else:
				(rows as Array)[i] = old
		for k: Variant in drop:
			if is_map:
				(rows as Dictionary).erase(k)
			else:
				(rows as Array).remove_at(int(k))
