class_name PackPresets
extends RefCounted
## World presets that data packs bring (V173): `config/presets/<id>.json` in a pack stands on New Journey's page beside
## the game's own. The rest of config/ stays closed to packs, and the game's own presets stay as they are
## (data/packs/registries.json `add_only`).
##
## The Chronicle (C++) reads a preset from a file and looks for what it `inherits` beside it. A pack's preset lies in the
## mods folder, so it is handed over whole: `path_of` writes it with everything it inherits already in it.

const DIR := "config/presets"
const OUT_DIR := "user://pack_presets"
const MAX_CHAIN := 4

static var planted_folk := false      # tests: the old way, a pack's peoples struck from the list and the rest of it said to the Chronicle
static var _kept_paths := {}          # preset id -> the file written for a journey whose pack is off


static func rel_of(id: String) -> String:
	return "%s/%s.json" % [DIR, id]


## Whether preset `id` comes from a pack.
static func is_packs(id: String) -> bool:
	return id.is_valid_filename() and DataPacks.has_overlay(rel_of(id)) and not FileAccess.file_exists(DataRoot.path(rel_of(id)))


## The preset ids packs bring, sorted.
static func ids() -> Array[String]:
	var out: Array[String] = []
	if DataPacks.is_active():
		for rel: String in DataPacks.touched():
			var id := rel.get_file().get_basename()
			if rel.get_base_dir() == DIR and is_packs(id):
				out.append(id)
	out.sort()
	return out


## The name of the pack preset `id` comes from ("Heathland kit").
static func pack_of(id: String) -> String:
	return String(DataPacks.layer_with(rel_of(id)).get("title", ""))


## Whether the preset is there under setting `theme_id` too: a pack may be for some settings only.
static func fits(id: String, theme_id: String) -> bool:
	if not is_packs(id):
		return true
	var only: Array = DataPacks.layer_with(rel_of(id)).get("themes", [])
	return only.is_empty() or only.has(theme_id)


## The preset's document and the documents it inherits, itself first ([] when one of them is not there).
static func _chain(id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var seen := {}
	var cur := id
	while cur != "":
		var doc: Variant = DataRoot.load_json(rel_of(cur)) if cur.is_valid_filename() and not seen.has(cur) and out.size() < MAX_CHAIN else null
		if not (doc is Dictionary):
			return [] as Array[Dictionary]
		seen[cur] = true
		out.append(doc as Dictionary)
		var up: Variant = (doc as Dictionary).get("inherits")
		cur = String(up) if up is String else ""
	return out


## What is wrong with the pack preset `id`, in words a player can pass on to whoever made it; "" when it can be begun.
static func fault(id: String) -> String:
	var doc: Variant = DataRoot.load_json(rel_of(id))
	if not (doc is Dictionary):
		return "its file cannot be read"
	for k: String in ["label", "pitch"]:
		var v: Variant = (doc as Dictionary).get(k)
		if not (v is String) or String(v).strip_edges() == "":
			return "it has no \"%s\"" % k
	if String((doc as Dictionary).get("id", "")) != id:
		return "its id is not its file's name"
	if not ((doc as Dictionary).get("overrides") is Dictionary):
		return "it lists no \"overrides\""
	if _chain(id).is_empty():
		return "it builds on \"%s\", which is not a preset here" % str((doc as Dictionary).get("inherits"))
	var said := GameSession.new(0, "", false).validate_config_overrides((doc as Dictionary)["overrides"] as Dictionary)
	if not bool(said.get("ok", false)):
		return "one of its rules is wrong: %s" % String((said.get("errors", ["?"]) as Array)[0])
	return ""


## The pack preset `id` with all it inherits already in it ({} when it is not there).
static func whole_doc(id: String) -> Dictionary:
	var chain := _chain(id)
	if chain.is_empty():
		return {}
	var doc: Dictionary = chain[0].duplicate(true)
	doc["inherits"] = null
	# Typed by the schema: JSON reads 150 as 150.0, and the Chronicle takes no such number for a whole one.
	doc["overrides"] = (load("res://core/journey_knobs.gd") as GDScript).call(&"preset_rules", id)
	# Packs' peoples and lands reach the Chronicle another way (CultureRegistry.told): the core knows none of their ids here.
	var defs: Dictionary = (load("res://core/journey_knobs.gd") as GDScript).call(&"_knob_defs")
	# A list of peoples with a pack's among them is said by the folder the Chronicle is handed; said here too, without them, it would win.
	var folk: Variant = doc["overrides"].get("culture.enabled")
	if folk is Array and not planted_folk and (folk as Array).any(func(c: Variant) -> bool: return not ((defs.get("culture.enabled", {}) as Dictionary).get("options", []) as Array).has(String(c))):
		doc["overrides"].erase("culture.enabled")
	for k: Variant in doc["overrides"]:
		doc["overrides"][k] = DataPacks.chronicle_value(defs.get(String(k), {}) as Dictionary, doc["overrides"][k])
	return doc


## The file the Chronicle reads preset `id` from: the pack's preset with all it inherits, written to the user's folder.
## With the pack off, the one a journey brought back (`keep`). "" when there is none or it cannot be written.
static func path_of(id: String) -> String:
	var doc := whole_doc(id)
	if doc.is_empty():
		return String(_kept_paths.get(id, ""))
	return _write(id, doc)


## What a journey begun in preset `id` saves of it, so that it lasts without its pack: {pack, doc}. {} for the game's own.
static func to_save(id: String) -> Dictionary:
	return {"pack": pack_of(id), "doc": whole_doc(id)} if is_packs(id) and not _chain(id).is_empty() else {}


## A saved journey's preset (`to_save`) when its pack is off now: its rules are read from the save. True when that is so.
static func keep(id: String, saved: Dictionary) -> bool:
	var doc: Variant = saved.get("doc")
	if not (doc is Dictionary) or not id.is_valid_filename() or is_packs(id) or FileAccess.file_exists(DataRoot.path(rel_of(id))):
		return false
	var rules: Variant = (doc as Dictionary).get("overrides")
	if not (rules is Dictionary):
		return false
	var whole: Dictionary = (doc as Dictionary).duplicate(true)
	whole["overrides"] = (load("res://core/journey_knobs.gd") as GDScript).call(&"keep_preset_rules", id, rules)
	_kept_paths[id] = _write(id, whole)
	return true


## What the player is told of a journey whose preset's pack is off ("" when there is nothing to say).
static func off_words(id: String, saved: Dictionary) -> String:
	if saved.is_empty() or is_packs(id):
		return ""
	var doc: Variant = saved.get("doc")
	var label := String((doc as Dictionary).get("label", id)) if doc is Dictionary else id
	return "\"%s\" comes from the mod \"%s\", which is off. This journey keeps its rules and goes on." % [label, String(saved.get("pack", ""))]


static func _write(id: String, doc: Dictionary) -> String:
	var text := JSON.stringify(doc, "\t")
	var p := ProjectSettings.globalize_path(OUT_DIR.path_join(id + ".json"))
	if FileAccess.file_exists(p) and FileAccess.get_file_as_string(p) == text:
		return p
	DirAccess.make_dir_recursive_absolute(p.get_base_dir())
	var f := FileAccess.open(p, FileAccess.WRITE)
	if not is_instance_valid(f):
		return ""
	f.store_string(text)
	f.close()
	return p
