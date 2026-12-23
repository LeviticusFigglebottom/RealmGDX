class_name JourneyRules
extends RefCounted
## The rules a journey was begun with, for the Chronicle's book (docs/GAME_PLAN.md 5.1: the world settings page is made
## from the schema). Every rule New Journey offers is here, by the name, the note and the words it had there
## (M6SchemaConfig): what the player changed first, then the rest under their subjects.
## Read from the session's own rules (JourneyKnobs), which the save carries. Nothing is written; no state but the
## parsed schema.

const Knobs := preload("res://core/journey_knobs.gd")
const Words := preload("res://ui/kit/screen_words.gd")

static var _schema: M6SchemaConfig = null


static func schema() -> M6SchemaConfig:
	if _schema == null:
		_schema = M6SchemaConfig.new()
		_schema.load_all()
	return _schema


## The page's entries, in order: {kind: start | changed | head | rule, key, name, value, was, doc}.
static func entries(preset: String, seed_val: int, overrides: Dictionary) -> Array[Dictionary]:
	var sc := schema()
	var out: Array[Dictionary] = [{"kind": "start", "key": "", "name": String(sc.get_preset(preset).get("label", M6SchemaConfig.option_label(preset))), "value": str(seed_val)}]
	var usual := LiveCadence.with_live_knobs(Knobs.world_rules(preset, {}))
	var changed: Array[Dictionary] = []
	var by_group: Dictionary = {}
	for kd: Dictionary in sc.knobs_ordered:
		var key := String(kd["key"])
		if not sc.is_offered(key) or String(kd["type"]) == "seed":
			continue
		var was: Variant = usual.get(key, kd.get("default"))
		var now: Variant = overrides.get(key, was)
		var plain := JourneyWords.page_line(key)        # the line it had on New Journey's page
		var row := {"kind": "rule", "key": key, "name": sc.rule_label(key), "value": value_words(kd, now), "was": value_words(kd, was),
			"doc": plain if plain != "" else String(M6SchemaConfig.RULE_DOCS.get(key, M6SchemaConfig._player_doc(String(kd.get("doc", "")))))}
		if not M6SchemaConfig._values_equal(now, was):
			row["kind"] = "changed"
			changed.append(row)
			continue
		var gid := String(kd.get("group", ""))
		if not by_group.has(gid):
			by_group[gid] = []
		(by_group[gid] as Array).append(row)
	out.append_array(changed)
	for g: Dictionary in sc.groups_ordered:
		var rows: Array = by_group.get(String(g["id"]), [])
		if not rows.is_empty():
			out.append({"kind": "head", "key": "", "name": String(g.get("label", g["id"])), "value": ""})
			for r: Dictionary in rows:
				out.append(r)
	return out


static func of_session(session: Object) -> Array[Dictionary]:
	return entries(String(session.get(&"preset_name")), int(session.get(&"world_seed")), Knobs.overrides_of(session))


## A rule's value as New Journey words it.
static func value_words(kd: Dictionary, v: Variant) -> String:
	if v is bool:
		return Words.w("screen.rules.on" if v else "screen.rules.off")
	if v is Dictionary:
		var parts := PackedStringArray()
		for k: Variant in v as Dictionary:
			parts.append("%s %s" % [M6SchemaConfig.option_label(String(k)), value_words({}, (v as Dictionary)[k])])
		return ", ".join(parts)
	if v is Array:
		var a := v as Array
		if String(kd.get("type", "")) == "int_range" and a.size() == 2:
			return Words.w("screen.rules.range", {"a": str(int(a[0])), "b": str(int(a[1]))})
		if a.is_empty():
			return Words.w("screen.rules.nothing")
		var names := PackedStringArray()
		for x: Variant in a:
			names.append(value_words({}, x))
		return ", ".join(names)
	if v is float or v is int:
		return String.num(float(v), 3)
	return M6SchemaConfig.option_label(str(v))
