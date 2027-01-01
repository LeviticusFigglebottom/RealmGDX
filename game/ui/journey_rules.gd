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


## What a realm is called: its own name, or custom once the player changed a rule of it (docs/GAME_PLAN.md 5.2). `way`:
## the rules the chosen way to begin sets by itself (experiences.json `rules`), which are nobody's change.
static func realm_name(label: String, overrides: Dictionary, way: Dictionary) -> String:
	return Words.w("menu.realm.custom", {"realm": label}) if changed_count(overrides, way) > 0 else label


## The world a journey was begun in, as its card names it; never the id it is filed under.
static func world_name(preset: String) -> String:
	var said := String(schema().get_preset(preset).get("label", ""))
	return said if said != "" else M6SchemaConfig.option_label(preset)


## A save's label as a player reads it: the place, without the world's or the trigger's id it was filed under
## ("Galormar (old_empire)" is Galormar).
static func place_line(label: String) -> String:
	var re := RegEx.new()
	re.compile("\\s*\\((?:[a-z0-9_]+|Autosave)\\)\\s*$")
	return re.sub(label.strip_edges(), "")


static func changed_count(overrides: Dictionary, way: Dictionary) -> int:
	var n := 0
	for key: String in overrides:
		n += int(schema().is_offered(key) and not (way.has(key) and M6SchemaConfig._values_equal(overrides[key], way[key])))
	return n


## The page's entries, in order: {kind: start | changed | head | rule, key, name, value, was, doc, by_way}.
static func entries(preset: String, seed_val: int, overrides: Dictionary, way: Dictionary = {}) -> Array[Dictionary]:
	var sc := schema()
	var out: Array[Dictionary] = [{"kind": "start", "key": "", "name": "", "value": str(seed_val)}]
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
			"doc": plain if plain != "" else Words.w(M6SchemaConfig.RULE_DOCS.get(key, M6SchemaConfig._player_doc(String(kd.get("doc", "")))))}
		if not M6SchemaConfig._values_equal(now, was):
			row["kind"] = "changed"
			row["by_way"] = way.has(key) and M6SchemaConfig._values_equal(now, way[key])
			changed.append(row)
			continue
		var gid := String(kd.get("group", ""))
		if not by_group.has(gid):
			by_group[gid] = []
		(by_group[gid] as Array).append(row)
	var label := String(sc.get_preset(preset).get("label", M6SchemaConfig.option_label(preset)))
	out[0]["name"] = label if changed.all(func(r: Dictionary) -> bool: return bool(r["by_way"])) else Words.w("menu.realm.custom", {"realm": label})
	out.append_array(changed)
	for g: Dictionary in sc.groups_ordered:
		var rows: Array = by_group.get(String(g["id"]), [])
		if not rows.is_empty():
			out.append({"kind": "head", "key": "", "name": String(g.get("label", g["id"])), "value": ""})
			for r: Dictionary in rows:
				out.append(r)
	return out


static func of_session(session: Object) -> Array[Dictionary]:
	return entries(String(session.get(&"preset_name")), int(session.get(&"world_seed")), Knobs.overrides_of(session), way_rules(session))


## The rules this journey's way to begin set by itself.
static func way_rules(session: Object) -> Dictionary:
	var j: Variant = session.get(&"journey")
	var way: Variant = (j as Dictionary).get("experience") if j is Dictionary else null
	return JourneyExperiences.find(String((way as Dictionary).get("id", ""))).get("rules", {}) if way is Dictionary else {}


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
