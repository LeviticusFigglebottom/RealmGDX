class_name CultureRegistry
extends RefCounted
## The one table between the Chronicle's culture numbers and the culture ids of the data (V174). Everything that turns a
## number into a people, or a people into a number, asks here.
##
## The numbers. A Chronicle knows a culture by a number (site_descriptor.culture, a building's style_culture):
##   v2 generator       the place of the id among the game's own ids sorted by text (SIM_CONTRACT 14.3)
##   classic generator  a seat, 0 .. culture.count - 1; seat n is row n of data/cultures/_index.json
## Peoples that packs bring come after the game's own, sorted by id, so no number the game gives ever moves. A classic
## world has only `culture.count` seats, so there the packs' peoples take the last ones and the rest of the game's follow.
##
## A journey keeps its table: `record()` is saved with it (TRVL `pack_peoples`) when packs brought a people or a land the
## Chronicle was told of, and `begin(saved)` puts it back, so a pack turned on, off or changed later moves nothing.
##
## What the Chronicle is told. The C++ core reads data files itself, from beside the schema it is handed. For a v2 world
## with packs' peoples or lands `told` writes such a folder (OUT_DIR): the game's own files, the packs' rows after them and
## a schema whose default for culture.enabled names them. No pack, or a classic world: the game's own folder, as ever.

const INDEX := "cultures/_index.json"
const LANDS := "biomes/_index.json"
const OUT_DIR := "user://chronicle_data"
const V2 := "v2"
const CLASSIC := "classic"
## The rules that decide the table and the folder.
const RULES: Array[String] = ["world.generator", "culture.count", "culture.enabled", "culture.weights", "biomes.enabled", "biomes.weights"]
## Files the core reads beside the schema, handed on as they are.
const CORE_FILES: Array[String] = ["structures/settlements.json", "themes/fantasy/structures/types.json"]      # theme-lint: ok (the path the C++ core reads, world_data.cpp)
## Before a pack's id in the folder: sorts after every id of the game's, so the core numbers the packs' peoples last.
const TAG := "~%02d_"

const _Knobs := preload("res://core/journey_knobs.gd")

static var _lock := Mutex.new()
static var _plan := {}                       # the journey's: {gen, order?, packs?, peoples?, lands?, enabled?}
static var _shipped := {}                    # gen -> Array[String]; read once per data folder
static var _shipped_dir := ""
static var _said := {}                       # culture id -> true: the log has been told
## Tests only (planted faults): "sorted_in" puts the packs' ids among the game's, "silent" says nothing of an unknown people.
static var planted := ""


# ------------------------------------------------------------------------------------------------ the table
## The culture ids by number, for the journey that is on.
static func order() -> Array:
	_lock.lock()
	var out := _order_of_locked(_plan)
	_lock.unlock()
	return out


static func order_of(plan_in: Dictionary) -> Array:
	_lock.lock()
	var out := _order_of_locked(plan_in)
	_lock.unlock()
	return out


static func _order_of_locked(plan_in: Dictionary) -> Array:
	var o: Variant = plan_in.get("order")
	return o as Array if o is Array and not (o as Array).is_empty() else _shipped_ids_locked(String(plan_in.get("gen", CLASSIC)))


## The culture id of the Chronicle's number, "" for a number that names none.
static func id_of(index: int) -> String:
	var o := order()
	return String(o[index]) if index >= 0 and index < o.size() else ""


## The Chronicle's number of a culture id, -1 for one this journey does not have.
static func index_of(id: String) -> int:
	return order().find(id)


static func is_known(id: String) -> bool:
	return index_of(id) >= 0


## Whose houses a people builds: a number or an id as the Chronicle or a map gives it -> a culture with building rules in
## the data. One this game has no rules for builds in the plain way (the game's first people), and the log says so.
static func builders_of(spec: Variant) -> StringName:
	if spec is int or spec is float:
		var o := order()
		spec = o[clampi(int(spec), 0, o.size() - 1)] if not o.is_empty() else ""
	var id := str(spec)
	if _own_ids().has(id):
		return StringName(id)
	var doc: Variant = DataRoot.load_json("cultures/%s.json" % id) if id.is_valid_filename() and id != "" else null
	if doc is Dictionary and (doc as Dictionary).get("architecture") is Dictionary and not ((doc as Dictionary)["architecture"] as Dictionary).is_empty():
		return StringName(id)
	say_plain(id, "how it builds")
	return plain()


## The people everything falls back to: the first of the game's own.
static func plain() -> StringName:
	return StringName(String(_own_ids()[0])) if not _own_ids().is_empty() else &""


## Tells the log, once for each people and matter, that the data does not say `what` ("how it builds").
## `taken` is whose way stands in ("" the plain one).
static func say_plain(id: String, what: String, taken := "") -> void:
	if id == "" or planted == "silent" or _own_ids().has(id):
		return
	_lock.lock()
	var key := id + "|" + what
	var first := not _said.has(key)
	_said[key] = true
	var pack := String((_plan.get("packs", {}) as Dictionary).get(id, ""))
	_lock.unlock()
	if first:
		push_warning("The people '%s'%s: nothing here says %s, so %s '%s' is taken." % [
			id, " of the mod \"%s\"" % pack if pack != "" else "", what, "the plain way of" if taken == "" else "that of", plain() if taken == "" else StringName(taken)])


## What the log has been told (tests).
static func said() -> Array:
	return _said.keys()


static func _own_ids() -> Array:
	_lock.lock()
	var out := _shipped_ids_locked(CLASSIC)
	_lock.unlock()
	return out


## The game's own ids, never a pack's: in the index's order (classic) or sorted by text (v2).
static func _shipped_ids_locked(gen: String) -> Array:
	if _shipped_dir != DataRoot.dir() or _shipped.is_empty():
		var ids := _rows(DataRoot.load_core_json(INDEX), "cultures").map(func(r: Dictionary) -> String: return String(r["id"]))
		var by_text := ids.duplicate()
		by_text.sort()
		_shipped = {CLASSIC: ids, V2: by_text}
		_shipped_dir = DataRoot.dir()
	return _shipped.get(gen, _shipped[CLASSIC])


static func _rows(doc: Variant, key: String) -> Array:
	var got: Variant = (doc as Dictionary).get(key) if doc is Dictionary else null
	return (got as Array).filter(func(r: Variant) -> bool: return r is Dictionary and String((r as Dictionary).get("id", "")) != "") if got is Array else []


# ------------------------------------------------------------------------------------------------ the journey's plan
## The peoples packs bring: [{id, row, doc, pack}], sorted by id. A people is a row of the index with its own file.
static func pack_peoples() -> Array[Dictionary]:
	return _brought(INDEX, "cultures", "cultures", func(r: Dictionary, d: Dictionary) -> bool:
		return String(r.get("kind", d.get("kind", ""))) == "people")


static func pack_lands() -> Array[Dictionary]:
	return _brought(LANDS, "biomes", "biomes", func(_r: Dictionary, _d: Dictionary) -> bool: return true)


static func _brought(index: String, key: String, folder: String, wanted: Callable) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not DataPacks.has_overlay(index):
		return out
	var own := _rows(DataRoot.load_core_json(index), key).map(func(r: Dictionary) -> String: return String(r["id"]))
	for r: Dictionary in _rows(DataPacks.load_json(index), key):
		var id := String(r["id"])
		var rel := "%s/%s.json" % [folder, id]
		if own.has(id) or not id.is_valid_filename() or out.any(func(o: Dictionary) -> bool: return o["id"] == id):
			continue
		var d: Variant = DataPacks.load_json(rel)
		if d is Dictionary and wanted.call(r, d):
			out.append({"id": id, "row": r, "doc": d, "pack": String(DataPacks.layer_with(rel).get("title", ""))})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a["id"]) < String(b["id"]))
	return out


## The table and what the Chronicle must be told for a world of these rules. Plain data: a save keeps it as it is.
static func plan(rules: Dictionary) -> Dictionary:
	var gen := V2 if String(rules.get("world.generator", CLASSIC)) == V2 else CLASSIC
	var out := {"gen": gen}
	var lands := pack_lands() if gen == V2 else ([] as Array[Dictionary])
	var asked: Variant = rules.get("culture.enabled")
	var weights: Dictionary = rules["culture.weights"] if rules.get("culture.weights") is Dictionary else {}
	var peoples := pack_peoples().filter(func(p: Dictionary) -> bool:
		return (not (asked is Array) or (asked as Array).has(p["id"])) and float(weights.get(p["id"], 1.0)) > 0.0)
	if peoples.is_empty() and lands.is_empty():
		return out
	var own: Array = order_of({"gen": gen}).duplicate()
	var ids := peoples.map(func(p: Dictionary) -> String: return String(p["id"]))
	if gen == CLASSIC:
		var seats := int(rules.get("culture.count", _default_of("culture.count", 5)))
		var keep := clampi(seats - ids.size(), 1, own.size())
		out["order"] = own.slice(0, keep) + ids + own.slice(keep)
	else:
		out["order"] = own + ids
		if planted == "sorted_in":
			(out["order"] as Array).sort()
		out["peoples"] = peoples.map(func(p: Dictionary) -> Dictionary: return _people_told(p, float(weights.get(p["id"], 1.0))))
		out["lands"] = lands.map(func(l: Dictionary) -> Dictionary: return _land_told(l))
		var on: Array = asked if asked is Array else _default_of("culture.enabled", [])
		out["enabled"] = on.filter(func(c: Variant) -> bool: return own.has(String(c)))
	out["packs"] = {}
	for p: Dictionary in peoples + lands:
		(out["packs"] as Dictionary)[p["id"]] = p["pack"]
	return out


static func _default_of(key: String, otherwise: Variant) -> Variant:
	return (_Knobs._knob_defs().get(key, {}) as Dictionary).get("default", otherwise)


## A rule of the schema with the packs' peoples among what it may name (culture.enabled: they are on until taken off).
static func open_rule(kdef: Dictionary) -> Dictionary:
	if not String(kdef.get("key", "")) in ["culture.enabled", "culture.weights"] or not DataPacks.has_overlay(INDEX):
		return kdef
	var ids := pack_peoples().map(func(p: Dictionary) -> String: return String(p["id"]))
	var out := kdef.duplicate(true)
	for k: String in ["options", "domain", "default"]:
		if out.get(k) is Array:
			(out[k] as Array).append_array(ids)
	return out


## Of a people's file only what the Chronicle reads: its home, its nature.
static func _people_told(p: Dictionary, weight: float) -> Dictionary:
	var d: Dictionary = p["doc"]
	var sd: Dictionary = d["seeding"] if d.get("seeding") is Dictionary else {}
	return {"id": p["id"], "kind": "people", "trait_means": d.get("trait_means", []), "seeding": {
		"default_weight": float(sd.get("default_weight", (p["row"] as Dictionary).get("default_weight", 1.0))) * weight,
		"homeland_biomes": sd.get("homeland_biomes", {}), "tolerated_families": sd.get("tolerated_families", {}),
		"avoid_families": sd.get("avoid_families", [])}}


static func _land_told(l: Dictionary) -> Dictionary:
	var d: Dictionary = l["doc"]
	var row: Dictionary = l["row"]
	var out := {"id": l["id"], "overlay": bool(row.get("overlay", false)), "layer": String(row.get("layer", "surface"))}
	for k: String in ["family", "placement", "default_weight", "habitability"]:
		if d.has(k):
			out[k] = d[k]
	out["settlement"] = {"max_tier": (d.get("settlement", {}) as Dictionary).get("max_tier", "city")}
	out["flora"] = (d.get("flora", []) as Array).filter(func(f: Variant) -> bool: return f is Dictionary).map(func(f: Dictionary) -> Dictionary:
		return {"op": f.get("op", ""), "density_per_ha": f.get("density_per_ha", 0)})
	return out


## Whether packs brought anything the save must keep.
static func is_told(plan_in: Dictionary) -> bool:
	return plan_in.has("order")


## The journey that is on from here: a plan just made, or the one a save kept ({} for a world of the game's own data).
static func begin(plan_in: Dictionary) -> void:
	_lock.lock()
	_plan = plan_in.duplicate(true)
	_said.clear()
	_lock.unlock()


static func current() -> Dictionary:
	_lock.lock()
	var out := _plan.duplicate(true)
	_lock.unlock()
	return out


## What the journey kept of a pack's land {id, family, placement, ...}, {} when it knows none by that id.
static func kept_land(id: String) -> Dictionary:
	_lock.lock()
	var rows: Array = _rows(_plan, "lands")
	_lock.unlock()
	for l: Dictionary in rows:
		if String(l["id"]) == id:
			return l
	return {}


## What the journey saves: its plan when packs are in it, else {}.
static func record() -> Dictionary:
	return current() if is_told(_plan) else {}


## The plan of a saved journey: the one it kept, else the game's own table for its generator. Never what packs bring now.
static func of_save(journey: Dictionary) -> Dictionary:
	var kept: Variant = journey.get("pack_peoples")
	if kept is Dictionary and fault(kept) == "" and not (kept as Dictionary).is_empty():
		return (kept as Dictionary).duplicate(true)
	var own: Dictionary = journey["own_rules"] if journey.get("own_rules") is Dictionary else {}
	var rules: Dictionary = _Knobs.preset_rules(String(journey.get("preset_name", ""))).merged(own, true) if journey.has("own_rules") else {}
	return {"gen": V2 if String(rules.get("world.generator", CLASSIC)) == V2 else CLASSIC}


## What is wrong with a saved record, "" when it can be used.
static func fault(kept: Variant) -> String:
	if not (kept is Dictionary):
		return "must be a Dictionary"
	if (kept as Dictionary).is_empty():
		return ""
	var o: Variant = (kept as Dictionary).get("order")
	if not (o is Array) or (o as Array).is_empty() or not (o as Array).all(func(c: Variant) -> bool: return c is String and String(c).is_valid_filename()):
		return "must list its peoples in order"
	for k: String in ["peoples", "lands"]:
		var rows: Variant = (kept as Dictionary).get(k, [])
		if not (rows is Array) or not (rows as Array).all(func(r: Variant) -> bool: return r is Dictionary and String((r as Dictionary).get("id", "")).is_valid_filename()):
			return "has a row without a name in \"%s\"" % k
	return ""


## What a player is told of a journey whose people's pack is off, "" when nothing is missing.
static func off_words() -> String:
	var gone := PackedStringArray()
	var packs := {}
	for id: Variant in record().get("packs", {}):
		if not DataPacks.has_overlay("cultures/%s.json" % id) and not DataPacks.has_overlay("biomes/%s.json" % id):
			gone.append(String(id).capitalize())
			packs[String((_plan["packs"] as Dictionary)[id])] = true
	if gone.is_empty():
		return ""
	return "%s: from the mod \"%s\", which is off. This journey goes on without its looks." % [", ".join(gone), ", ".join(PackedStringArray(packs.keys()))]


# ------------------------------------------------------------------------------------------------ what the Chronicle is told
## {schema, sets, plan} for `Chronicle.create_with`: `sets` are the rule sets as the menus build them (key -> JSON text), with
## the packs' ids still in them. A schema of the caller's own (tests, tools) is left alone.
static func told(preset: String, sets: Dictionary, schema := "") -> Dictionary:
	var rules := {}
	var brought: Dictionary = _Knobs.preset_rules(preset)
	for k: String in RULES:
		if sets.has(k):
			rules[k] = _read(sets[k])
		elif brought.has(k):
			rules[k] = brought[k]
	var p := plan(rules)
	if schema != "" and schema != DataRoot.schema_path():
		p = {"gen": p["gen"]}
	var out_sets := sets.duplicate()
	var whole := schema_for(p) if p.has("peoples") else ""
	for k: String in RULES:
		var kd: Dictionary = _Knobs._knob_defs().get(k, {})
		if whole != "" and k.begins_with("biomes.") and rules.has(k):
			out_sets[k] = RealmRng.canonical_json(rules[k]) if not (rules[k] is String) else String(rules[k])
		elif out_sets.has(k) and (rules[k] is Array or rules[k] is Dictionary):
			var core_only: Variant = DataPacks.chronicle_value(kd, rules[k])
			if RealmRng.canonical_json(core_only) != RealmRng.canonical_json(rules[k]):
				out_sets[k] = RealmRng.canonical_json(core_only) if not (core_only is String) else String(core_only)
			if k == "biomes.enabled" and core_only is Array and _asks_country_land(rules[k]) and not _enough_land(core_only):
				out_sets[k] = "all"          # the walked land obeys the choice; the history goes on in lands it knows
	if whole != "":
		out_sets.erase("culture.enabled")          # the folder's schema says it, packs' peoples and all
	return {"schema": whole if whole != "" else (schema if schema != "" else DataRoot.schema_path()), "sets": out_sets, "plan": p}


## Whether a choice of lands names one that only the country has: the Chronicle's maps never hold those (region_registry.json).
static func _asks_country_land(choice: Array) -> bool:
	return (DataRoot.country_registry().get("add", []) as Array).any(func(e: Variant) -> bool: return e is Dictionary and choice.has(String((e as Dictionary).get("id", ""))))


## Whether the Chronicle begins a history with these lands: its rules R06 (three to walk through) and R07 (one to live in).
static func _enough_land(ids: Array) -> bool:
	var hosts := _rows(DataRoot.load_core_json(LANDS), "biomes").filter(func(r: Dictionary) -> bool:
		return ids.has(String(r["id"])) and not bool(r.get("overlay", false)) and String(r.get("layer", "surface")) == "surface")
	return hosts.size() >= 3 and hosts.any(func(r: Dictionary) -> bool:
		return float((DataRoot.load_core_json("biomes/%s.json" % String(r["id"])) as Dictionary).get("habitability", 0.0)) >= 0.5)


static func _read(text: Variant) -> Variant:
	if not (text is String):
		return text
	var s := String(text).strip_edges()
	if s.begins_with("[") or s.begins_with("{") or s.begins_with("\"") or s.is_valid_float():
		var v: Variant = JSON.parse_string(s)
		return v if typeof(v) != TYPE_NIL else s
	return s


## The schema file whose folder holds what this plan's Chronicle was made from.
static func schema_for(plan_in: Dictionary) -> String:
	if not plan_in.has("peoples"):
		return DataRoot.schema_path()
	var dir := ProjectSettings.globalize_path(OUT_DIR).path_join(RealmRng.canonical_json(plan_in).sha256_text().substr(0, 16))
	_lock.lock()
	var p := _write_folder(dir, plan_in)
	_lock.unlock()
	return p


## The journey's own (a load, a second Chronicle of the same world).
static func schema_path() -> String:
	return schema_for(current())


static func _write_folder(dir: String, plan_in: Dictionary) -> String:
	for rel: String in CORE_FILES:
		if not _copy(rel, dir):
			return ""
	var lands: Dictionary = (DataRoot.load_core_json(LANDS) as Dictionary).duplicate(true)
	for r: Dictionary in _rows(lands, "biomes"):
		if not _copy("biomes/%s.json" % r["id"], dir):
			return ""
	for l: Dictionary in plan_in.get("lands", []):
		(lands["biomes"] as Array).append({"id": l["id"], "overlay": l.get("overlay", false), "layer": l.get("layer", "surface"), "family": l.get("family", "")})
		_put(dir.path_join("biomes/%s.json" % l["id"]), RealmRng.canonical_json(l))
	_put(dir.path_join(LANDS), RealmRng.canonical_json(lands))
	var peoples: Dictionary = (DataRoot.load_core_json(INDEX) as Dictionary).duplicate(true)
	for r: Dictionary in _rows(peoples, "cultures"):
		if not _copy("cultures/%s.json" % r["id"], dir):
			return ""
	var on: Array = (plan_in.get("enabled", []) as Array).duplicate()
	var n := 0
	for c: Dictionary in plan_in.get("peoples", []):
		var tagged := (TAG % n) + String(c["id"])
		n += 1
		on.append(tagged)
		(peoples["cultures"] as Array).append({"id": tagged, "kind": "people"})
		_put(dir.path_join("cultures/%s.json" % tagged), RealmRng.canonical_json(c))
	_put(dir.path_join(INDEX), RealmRng.canonical_json(peoples))
	var schema := _schema_with(on)
	var out := dir.path_join("config/schema.json")
	return out if schema != "" and _put(out, schema) else ""


## The game's schema, byte for byte but for one rule: culture.enabled starts from these ids and is "staged" (a rule at its
## default is left out of a save's table, so the packs' ids, which the core's fixed option list lacks, never have to pass it).
static func _schema_with(on: Array) -> String:
	var text := FileAccess.get_file_as_string(DataRoot.schema_path())
	var at := text.find("\"key\": \"culture.enabled\"")
	var from := text.find("\"default\": [", at)
	var to := text.find("]", from)
	if at < 0 or from < 0 or to < 0 or from - at > 200:
		push_error("CultureRegistry: the schema has no list for culture.enabled")
		return ""
	return text.substr(0, from) + "\"staged\": true, \"default\": " + JSON.stringify(on) + text.substr(to + 1)


static func _copy(rel: String, dir: String) -> bool:
	return _put(dir.path_join(rel), FileAccess.get_file_as_string(DataRoot.path(rel)))


static func _put(p: String, text: String) -> bool:
	if FileAccess.file_exists(p) and FileAccess.get_file_as_string(p) == text:
		return true
	DirAccess.make_dir_recursive_absolute(p.get_base_dir())
	var f := FileAccess.open(p, FileAccess.WRITE)
	if not is_instance_valid(f):
		push_error("CultureRegistry: cannot write %s" % p)
		return false
	f.store_string(text)
	f.close()
	return true
