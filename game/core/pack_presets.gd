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


## The name of the pack preset `id` comes from ("heathland_kit").
static func pack_of(id: String) -> String:
	return String(DataPacks.layer_with(rel_of(id)).get("id", "")).trim_prefix("pack:")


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


## The file the Chronicle reads preset `id` from: the pack's preset with all it inherits, written to the user's folder.
## "" when it cannot be written.
static func path_of(id: String) -> String:
	var chain := _chain(id)
	if chain.is_empty():
		return ""
	# Typed by the schema: JSON reads 150 as 150.0, and the Chronicle takes no such number for a whole one.
	var whole: Dictionary = (load("res://core/journey_knobs.gd") as GDScript).call(&"preset_rules", id)
	var doc: Dictionary = chain[0].duplicate(true)
	doc["inherits"] = null
	doc["overrides"] = whole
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
