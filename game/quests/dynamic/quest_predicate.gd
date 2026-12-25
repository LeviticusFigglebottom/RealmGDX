class_name QuestPredicate
extends RefCounted
## Goal predicates as data (docs/QUESTS.md §1 and §5; vocabulary in data/quests/predicates.json).
##
## A quest succeeds when its goal predicate holds in the world, whoever made it hold ("any method counts").
## This file turns the predicate rows written in data/quests/situation_kinds.json (`resolves_when`, `detector`)
## and data/quests/quest_kinds_m4.json (`goal`, `goal_variants`) into a checked tree, and evaluates that tree
## against a QuestWorldFacts snapshot.
##
## - compile(raw, bindings): binds $slots, splits "A->B" arguments, parses event queries and "k * original"
##   values; returns errors instead of guessing.
## - evaluate(node, facts, baseline): three-valued. A fact the world cannot answer yet is `null` (unknown), and
##   unknown never counts as success: `all` is unknown if any child is unknown and none is false; `any` is true
##   if any child is true.
## - progress(node, baseline, facts): 0..1, how far the world moved from the quest's opening state towards the
##   goal. QUESTS.md §5 uses it for "shared" credit (the player moved the predicate at least 50 % of the way).
## - audit(raw): a structural check of one data row with no bindings (for data checks and the doc's coverage table).
##
## Pure and deterministic: no RNG, no Chronicle calls, no engine singletons. Reads data/ only through DataRoot.

const _DataRoot = preload("res://core/data_root.gd")

const SCHEMA_VERSION := 1
const MAX_DEPTH := 8
const COMBINATORS: Array[String] = ["all", "any", "not"]
const ORDER_CMP: Array[String] = ["<", "<=", ">=", ">"]
const EQUALITY_CMP: Array[String] = ["==", "!="]
## Comparators that take no value.
const UNARY_CMP: Array[String] = ["alive", "dead"]

## Implicit target per field target kind, when a row names none. The row's Situation fills these roles
## (SIM_CONTRACT §6.11: place, subjects[3], wanting[3]); quest kinds add the rest.
const IMPLICIT_TARGET := {
	"settlement": "$place",
	"site": "$subject0",
	"party": "$subject0",
	"person": "$subject0",
	"relationship": "$debt",
	"item": "$item",
	"faction": "$place_faction",
	"building": "$building",
	"situation": "$situation",
}

## "A->B" in a feud row means the two sides of the Situation (situation_kinds.json, feud.resolves_when).
const SIDE_ALIASES := {"A": "$subject0", "B": "$subject1"}

var fields: Dictionary = {}           # field id -> definition from predicates.json
var cmp_ops: Array[String] = []
var loaded := false
var load_errors: Array[String] = []


## Loads data/quests/predicates.json through DataRoot (or `base_data_dir` when given).
func load_vocab(base_data_dir := "") -> bool:
	var zzt := Time.get_ticks_usec()
	var raw: Variant = null
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd load_vocab:57")
	if base_data_dir.is_empty():
		raw = _DataRoot.load_json("quests/predicates.json")
	else:
		var p := base_data_dir.path_join("quests").path_join("predicates.json")
		if FileAccess.file_exists(p):
			raw = JSON.parse_string(FileAccess.get_file_as_string(p))
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd load_vocab:63")
	if not (raw is Dictionary):
		load_errors.append("quests/predicates.json missing or not an object")
		loaded = false
		return false
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd load_vocab:67")
	return load_vocab_dict(raw)


func load_vocab_dict(d: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	load_errors.clear()
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd load_vocab_dict:72")
	fields.clear()
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd load_vocab_dict:73")
	cmp_ops.clear()
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd load_vocab_dict:74")
	for f in d.get("fields", []):
		if f is Dictionary and f.has("id"):
			fields[String(f["id"])] = f
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd load_vocab_dict:77")
	for c in d.get("cmp", []):
		cmp_ops.append(String(c))
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd load_vocab_dict:79")
	for c in d.get("combinators", []):
		if not (String(c) in COMBINATORS):
			load_errors.append("unknown combinator in vocabulary: %s" % c)
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd load_vocab_dict:82")
	if fields.is_empty():
		load_errors.append("predicates.json lists no fields")
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd load_vocab_dict:84")
	if cmp_ops.is_empty():
		load_errors.append("predicates.json lists no cmp")
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd load_vocab_dict:86")
	loaded = load_errors.is_empty()
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd load_vocab_dict:87")
	return loaded


func target_kind(field_id: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String((fields.get(field_id, {}) as Dictionary).get("target", ""))


## Allowed literal values for an enum field (e.g. situation.state), else [].
func enum_values(field_id: String) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd enum_values:97")
	var unit := String((fields.get(field_id, {}) as Dictionary).get("unit", ""))
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd enum_values:98")
	if unit.begins_with("enum(") and unit.ends_with(")"):
		for part in unit.substr(5, unit.length() - 6).split(","):
			out.append(part.strip_edges())
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd enum_values:101")
	return out


# ------------------------------------------------------------------------------------------------
# Compile
# ------------------------------------------------------------------------------------------------

## Compiles a raw predicate (a row or an all/any/not tree) with slot bindings.
## `bindings` maps "$slot" -> value (entity id int, tag string, or place id). Returns
## {ok, node, errors: Array[String], missing_slots: Array[String], symbols: Array[String]}.
func compile(raw: Variant, bindings: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ctx := {"errors": [] as Array[String], "missing": [] as Array[String], "symbols": [] as Array[String]}
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd compile:113")
	var node := _compile_node(raw, bindings, ctx, 0)
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd compile:114")
	var errors: Array[String] = ctx["errors"]
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd compile:115")
	var missing: Array[String] = ctx["missing"]
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd compile:116")
	return {
		"ok": errors.is_empty() and missing.is_empty() and not node.is_empty(),
		"node": node,
		"errors": errors,
		"missing_slots": missing,
		"symbols": ctx["symbols"],
	}


## Structural audit of one data predicate without bindings: every slot it needs, every symbol and
## expression it uses, and every error. Used by the data checks and the coverage table in DYNAMIC_QUESTS.md.
func audit(raw: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var r := compile(raw, {})
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd audit:129")
	var slots: Array[String] = r["missing_slots"]
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd audit:130")
	slots.sort()
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd audit:131")
	return {
		"ok": (r["errors"] as Array).is_empty(),
		"errors": r["errors"],
		"slots": slots,
		"symbols": r["symbols"],
		"evaluable": (r["errors"] as Array).is_empty() and (r["symbols"] as Array).is_empty(),
	}


func _compile_node(raw: Variant, bindings: Dictionary, ctx: Dictionary, depth: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if depth > MAX_DEPTH:
		(ctx["errors"] as Array).append("predicate deeper than %d" % MAX_DEPTH)
		return {}
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _compile_node:144")
	if not (raw is Dictionary):
		(ctx["errors"] as Array).append("predicate node is not an object: %s" % str(raw))
		return {}
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _compile_node:147")
	var d: Dictionary = raw
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _compile_node:148")
	for comb: String in COMBINATORS:
		if d.has(comb):
			return _compile_combinator(comb, d[comb], bindings, ctx, depth)
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _compile_node:151")
	return _compile_row(d, bindings, ctx)


func _compile_combinator(comb: String, children_raw: Variant, bindings: Dictionary, ctx: Dictionary, depth: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var kids_raw: Array = []
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _compile_combinator:156")
	if comb == "not":
		kids_raw = [children_raw] if children_raw is Dictionary else (children_raw if children_raw is Array else [])
	elif children_raw is Array:
		kids_raw = children_raw
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _compile_combinator:160")
	if kids_raw.is_empty() or (comb == "not" and kids_raw.size() != 1):
		(ctx["errors"] as Array).append("'%s' needs %s" % [comb, "one child" if comb == "not" else "a non-empty list"])
		return {}
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _compile_combinator:163")
	var kids: Array = []
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _compile_combinator:164")
	for k in kids_raw:
		var n := _compile_node(k, bindings, ctx, depth + 1)
		if not n.is_empty():
			kids.append(n)
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _compile_combinator:168")
	if kids.size() != kids_raw.size():
		return {}
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _compile_combinator:170")
	return {"op": comb, "children": kids}


func _compile_row(d: Dictionary, bindings: Dictionary, ctx: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var errors: Array = ctx["errors"]
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _compile_row:175")
	var field := String(d.get("field", ""))
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _compile_row:176")
	if not fields.has(field):
		errors.append("unknown field '%s'" % field)
		return {}
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _compile_row:179")
	var cmp := String(d.get("cmp", ""))
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _compile_row:180")
	if not (cmp in cmp_ops):
		errors.append("%s: unknown cmp '%s'" % [field, cmp])
		return {}
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _compile_row:183")
	if not (cmp in UNARY_CMP) and not d.has("value"):
		errors.append("%s %s: missing value" % [field, cmp])
		return {}
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _compile_row:186")
	var tkind := target_kind(field)
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _compile_row:187")
	var row := {"op": "row", "field": field, "cmp": cmp, "target": null, "arg": null, "value": null}

	# Arguments: event queries, "from->to" edges, or a plain tag/flag/slot.
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _compile_row:190")
	var arg_raw: Variant = d.get("arg", null)
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _compile_row:191")
	var target_raw: Variant = d.get("target", null)
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _compile_row:192")
	if field == "event.exists":
		if arg_raw == null:
			errors.append("event.exists needs an arg naming the event")
			return {}
		row["arg"] = _parse_event_query(String(arg_raw), bindings, ctx)
	elif arg_raw is String and String(arg_raw).contains("->"):
		var parts := String(arg_raw).split("->")
		if parts.size() != 2:
			errors.append("%s: bad edge argument '%s'" % [field, arg_raw])
			return {}
		target_raw = _alias(parts[0].strip_edges())
		row["arg"] = _bind(_alias(parts[1].strip_edges()), bindings, ctx)
	elif arg_raw != null:
		row["arg"] = _bind(arg_raw, bindings, ctx)

	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _compile_row:207")
	if field != "event.exists":
		if target_raw == null and IMPLICIT_TARGET.has(tkind):
			target_raw = IMPLICIT_TARGET[tkind]
		if target_raw != null:
			row["target"] = _bind(target_raw, bindings, ctx)

	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _compile_row:213")
	if d.has("value"):
		row["value"] = _compile_value(field, d["value"], bindings, ctx)
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _compile_row:215")
	if cmp in ORDER_CMP:
		var v: Variant = row["value"]
		var numeric := (v is int or v is float) or (v is Dictionary and String(v.get("kind", "")) in ["scaled", "symbol"])
		if not numeric:
			errors.append("%s %s needs a number, got %s" % [field, cmp, str(d.get("value"))])
			return {}
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _compile_row:221")
	return row


func _alias(s: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String(SIDE_ALIASES.get(s, s))


## Binds "$slot" strings. An unbound slot is recorded in missing_slots and left as the slot name, so
## audit() can list what a row needs.
func _bind(v: Variant, bindings: Dictionary, ctx: Dictionary) -> Variant:
	var zzt := Time.get_ticks_usec()
	if v is String and String(v).begins_with("$"):
		var key := String(v)
		if bindings.has(key):
			return bindings[key]
		var missing: Array = ctx["missing"]
		if not (key in missing):
			missing.append(key)
		return key
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _bind:239")
	return v


## Values: numbers and bools as they are; "$slot" bound; "k * original" (relative to the quest's opening
## state) and "k * $slot" as scaled values; enum literals for enum fields; anything else is a named symbol
## that the facts provider resolves (goal, expected, owner_of_record, settlement.faith, ...).
func _compile_value(field: String, v: Variant, bindings: Dictionary, ctx: Dictionary) -> Variant:
	var zzt := Time.get_ticks_usec()
	if v is bool or v is int or v is float:
		return v
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _compile_value:248")
	if not (v is String):
		(ctx["errors"] as Array).append("%s: unsupported value %s" % [field, str(v)])
		return null
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _compile_value:251")
	var s := String(v).strip_edges()
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _compile_value:252")
	if s.begins_with("$"):
		return _bind(s, bindings, ctx)
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _compile_value:254")
	if s.contains("*"):
		var parts := s.split("*")
		if parts.size() == 2:
			var a := parts[0].strip_edges()
			var b := parts[1].strip_edges()
			if a.is_valid_float():
				if b == "original":
					return {"kind": "scaled", "k": a.to_float(), "of": "original"}
				if b.begins_with("$"):
					var bound: Variant = _bind(b, bindings, ctx)
					if bound is int or bound is float:
						return float(a.to_float()) * float(bound)
					return {"kind": "scaled", "k": a.to_float(), "of": bound}
		# Expressions over other entities ("debtor.wealth * 1.5") are not settled in data: a named symbol.
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _compile_value:268")
	if s in enum_values(field):
		return s
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _compile_value:270")
	var syms: Array = ctx["symbols"]
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _compile_value:271")
	if not (s in syms):
		syms.append(s)
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _compile_value:273")
	return {"kind": "symbol", "name": s}


## "PlotRevealed", "kin_informed_of_fate", "contested_owner=$subject0",
## "Inform(kin_informed_of_fate, about=$subject0)" -> {kind, tag, roles}.
func _parse_event_query(s: String, bindings: Dictionary, ctx: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var q := {"kind": "", "tag": "", "roles": {}}
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _parse_event_query:280")
	var body := s.strip_edges()
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _parse_event_query:281")
	var inner := ""
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _parse_event_query:282")
	var open_i := body.find("(")
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _parse_event_query:283")
	if open_i > 0 and body.ends_with(")"):
		q["kind"] = body.substr(0, open_i).strip_edges()
		inner = body.substr(open_i + 1, body.length() - open_i - 2)
	elif body.contains("="):
		inner = body
	else:
		q["kind"] = body
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _parse_event_query:290")
	if not inner.is_empty():
		for part in inner.split(","):
			var p := part.strip_edges()
			if p.is_empty():
				continue
			if p.contains("="):
				var kv := p.split("=", true, 1)
				(q["roles"] as Dictionary)[kv[0].strip_edges()] = _bind(kv[1].strip_edges(), bindings, ctx)
			elif String(q["tag"]).is_empty():
				q["tag"] = p
			else:
				(ctx["errors"] as Array).append("event.exists: more than one tag in '%s'" % s)
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _parse_event_query:302")
	if String(q["kind"]).is_empty() and String(q["tag"]).is_empty() and (q["roles"] as Dictionary).is_empty():
		(ctx["errors"] as Array).append("event.exists: empty query '%s'" % s)
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _parse_event_query:304")
	return q


# ------------------------------------------------------------------------------------------------
# Evaluate
# ------------------------------------------------------------------------------------------------

## Evaluates a compiled node. `facts` is a QuestWorldFacts (duck-typed: get_fact, resolve_symbol,
## count_events). `baseline` is the facts snapshot taken when the quest opened (for "k * original");
## pass null when there is none. Returns {"value": true|false|null, "unknown": Array[String]}.
static func evaluate(node: Dictionary, facts: Object, baseline: Object = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var unknown: Array[String] = []
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd evaluate:316")
	var v: Variant = _eval(node, facts, baseline, unknown)
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd evaluate:317")
	return {"value": v, "unknown": unknown}


## True only when the predicate definitely holds.
static func holds(node: Dictionary, facts: Object, baseline: Object = null) -> bool:
	var zzt := Time.get_ticks_usec()
	return evaluate(node, facts, baseline)["value"] == true


static func _eval(node: Dictionary, facts: Object, baseline: Object, unknown: Array[String]) -> Variant:
	var zzt := Time.get_ticks_usec()
	match String(node.get("op", "")):
		"all":
			var any_unknown := false
			for k in node["children"]:
				var r: Variant = _eval(k, facts, baseline, unknown)
				if r == false:
					return false
				if r == null:
					any_unknown = true
			return null if any_unknown else true
		"any":
			var any_unknown2 := false
			for k in node["children"]:
				var r2: Variant = _eval(k, facts, baseline, unknown)
				if r2 == true:
					return true
				if r2 == null:
					any_unknown2 = true
			return null if any_unknown2 else false
		"not":
			var r3: Variant = _eval(node["children"][0], facts, baseline, unknown)
			return null if r3 == null else not bool(r3)
		"row":
			return _eval_row(node, facts, baseline, unknown)
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _eval:350")
	unknown.append("bad node")
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _eval:351")
	return null


static func _row_key(node: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return "%s|%s|%s" % [node.get("field", ""), str(node.get("target")), str(node.get("arg"))]


static func _eval_row(node: Dictionary, facts: Object, baseline: Object, unknown: Array[String]) -> Variant:
	var zzt := Time.get_ticks_usec()
	var field := String(node["field"])
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _eval_row:360")
	var cmp := String(node["cmp"])
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _eval_row:361")
	var target: Variant = node.get("target")
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _eval_row:362")
	var arg: Variant = node.get("arg")
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _eval_row:363")
	if target is String and String(target).begins_with("$"):
		unknown.append(_row_key(node) + " (unbound target)")
		return null

	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _eval_row:367")
	var lhs: Variant = null
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _eval_row:368")
	if field == "event.exists":
		var n: Variant = facts.count_events(arg)
		lhs = null if n == null else (1 if int(n) > 0 else 0)
	else:
		lhs = facts.get_fact(field, target, arg)
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _eval_row:373")
	if cmp == "alive" or cmp == "dead":
		if lhs == null:
			unknown.append(_row_key(node))
			return null
		return bool(lhs) if cmp == "alive" else not bool(lhs)
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _eval_row:378")
	if lhs == null:
		unknown.append(_row_key(node))
		return null

	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _eval_row:382")
	var rhs: Variant = _resolve_value(node, facts, baseline)
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _eval_row:383")
	if rhs == null:
		unknown.append(_row_key(node) + " (value)")
		return null
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _eval_row:386")
	return _compare(lhs, cmp, rhs)


static func _resolve_value(node: Dictionary, facts: Object, baseline: Object) -> Variant:
	var zzt := Time.get_ticks_usec()
	var v: Variant = node.get("value")
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _resolve_value:391")
	if v is String and String(v).begins_with("$"):
		return null
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _resolve_value:393")
	if v is Dictionary:
		var vd: Dictionary = v
		match String(vd.get("kind", "")):
			"symbol":
				return facts.resolve_symbol(String(vd["name"]), node.get("target"), node.get("arg"))
			"scaled":
				var of: Variant = vd.get("of")
				var base_v: Variant = null
				if of is String and String(of) == "original":
					if baseline == null:
						return null
					base_v = baseline.get_fact(String(node["field"]), node.get("target"), node.get("arg"))
				elif of is int or of is float:
					base_v = of
				if base_v == null or not (base_v is int or base_v is float):
					return null
				return float(vd["k"]) * float(base_v)
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _resolve_value:410")
	return v


static func _compare(lhs: Variant, cmp: String, rhs: Variant) -> Variant:
	var zzt := Time.get_ticks_usec()
	var num := (lhs is int or lhs is float or lhs is bool) and (rhs is int or rhs is float or rhs is bool)
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _compare:415")
	match cmp:
		"<", "<=", ">", ">=":
			if not num:
				return null
			var a := float(lhs)
			var b := float(rhs)
			match cmp:
				"<": return a < b
				"<=": return a <= b
				">": return a > b
				_: return a >= b
		"==", "at", "holds":
			return float(lhs) == float(rhs) if num else str(lhs) == str(rhs)
		"!=":
			return float(lhs) != float(rhs) if num else str(lhs) != str(rhs)
		"has_flag", "lacks_flag":
			# lhs: the entity's flags (Array/PackedStringArray) or a bool for a flag passed as arg.
			var has := false
			if lhs is bool:
				has = lhs
			elif lhs is Array or lhs is PackedStringArray:
				has = String(rhs) in lhs
			else:
				return null
			return has if cmp == "has_flag" else not has
		"member_of", "not_member_of":
			if not (lhs is Array or lhs is PackedInt64Array):
				return null
			var inside := false
			for m in lhs:
				if str(m) == str(rhs):
					inside = true
					break
			return inside if cmp == "member_of" else not inside
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _compare:449")
	return null


# ------------------------------------------------------------------------------------------------
# Progress
# ------------------------------------------------------------------------------------------------

## How far the world moved from `baseline` (opening state) towards the goal, 0..1; -1 when unknown.
## Ordered rows interpolate; other rows count 0 or 1; `all` averages, `any` takes the best, `not` is 0/1.
static func progress(node: Dictionary, baseline: Object, facts: Object) -> float:
	var zzt := Time.get_ticks_usec()
	match String(node.get("op", "")):
		"all":
			var total := 0.0
			var n := 0
			for k in node["children"]:
				var p := progress(k, baseline, facts)
				if p < 0.0:
					return -1.0
				total += p
				n += 1
			return total / float(n) if n > 0 else -1.0
		"any":
			var best := -1.0
			for k in node["children"]:
				best = maxf(best, progress(k, baseline, facts))
			return best
		"not":
			var r: Variant = evaluate(node, facts, baseline)["value"]
			return -1.0 if r == null else (1.0 if r == true else 0.0)
		"row":
			return _row_progress(node, baseline, facts)
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd progress:480")
	return -1.0


static func _row_progress(node: Dictionary, baseline: Object, facts: Object) -> float:
	var zzt := Time.get_ticks_usec()
	var now: Variant = evaluate(node, facts, baseline)["value"]
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _row_progress:485")
	if now == true:
		return 1.0
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _row_progress:487")
	if now == null:
		return -1.0
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _row_progress:489")
	var cmp := String(node["cmp"])
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _row_progress:490")
	if not (cmp in ORDER_CMP) or baseline == null or String(node["field"]) == "event.exists":
		return 0.0
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _row_progress:492")
	var start: Variant = baseline.get_fact(String(node["field"]), node.get("target"), node.get("arg"))
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _row_progress:493")
	var cur: Variant = facts.get_fact(String(node["field"]), node.get("target"), node.get("arg"))
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _row_progress:494")
	var goal: Variant = _resolve_value(node, facts, baseline)
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _row_progress:495")
	if not (start is int or start is float) or not (cur is int or cur is float) or not (goal is int or goal is float):
		return -1.0
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _row_progress:497")
	var span := float(goal) - float(start)
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _row_progress:498")
	if absf(span) < 0.000001:
		return 0.0
	zzt = LoadTrace.zz(zzt, "quest_predicate.gd _row_progress:500")
	return clampf((float(cur) - float(start)) / span, 0.0, 1.0)
