class_name DataPacks
extends RefCounted
## The one resolver for layered design data (docs/prod/packs/DESIGN.md).
##
## Layer order, lowest first; a later layer wins:
##   0  core    <data>/<rel>                                   (DataRoot)
##   1  theme   <data>/themes/<active>/overrides/<rel>         (only if the theme ships that folder)
##   2+ packs   <mods>/<pack id>/data/<rel>                    sorted by (priority, id)
##
## With no theme overrides and no enabled pack, `load_json(rel)` IS `DataRoot.load_core_json(rel)` and
## `has_overlay(rel)` is false for every path, so loaders behave exactly as they did before packs existed.
##
## Packs are opt-in data: only ids listed in <mods>/enabled.json load (<mods> = user://mods or REALM_MODS_DIR;
## REALM_NO_MODS=1 turns every pack off). Nothing in a pack is executed; see DataPackScan for the input rules.
##
## The pack set is read once, on first use (or after `configure` / `reset`). Loaders cache what they read, so
## switching packs in a running game needs a restart.

const _Refs := preload("res://core/packs/data_pack_refs.gd")
const CORE := "core"
const DEFAULT_MODS_DIR := "user://mods"
const DEFAULT_THEME := "fantasy"  # theme-lint: ok (default theme id; equal to registries.json theme.default, tested)
const THEME_DIR := "themes"
const OVERRIDES_DIR := "overrides"
const ENABLED_FILE := "enabled.json"
## Actions that change data. A change whose `previous` is another pack is a conflict between packs.
## So is an `add` / `add_file` whose `previous` is another pack: it puts back what that pack removed.
const CONFLICT_ACTIONS := ["add", "add_file", "override", "remove", "set", "replace_list", "replace_file", "remove_file"]
const VERB := {
	"add": "add", "override": "override", "remove": "remove", "set": "set", "replace_list": "replace list",
	"add_file": "add file", "replace_file": "replace file", "remove_file": "remove file",
}

static var _ready := false      # op_lint: static ok, _ensure builds under _mutex and says _ready last
static var _mutex := Mutex.new()
static var _data_dir := ""      # op_lint: static ok, _ensure builds under _mutex and says _ready last
static var _cfg: Dictionary = {}
static var _spec: DataPackSpec = null      # op_lint: static ok, _ensure builds under _mutex and says _ready last
static var _theme := ""      # op_lint: static ok, _ensure builds under _mutex and says _ready last
static var _layers: Array = []        # [{kind, id, priority, version, files: {rel: path}, remove_files: []}]      # op_lint: static ok, _ensure builds under _mutex and says _ready last
static var _setup: DataPackMerge.Report = null      # op_lint: static ok, _ensure builds under _mutex and says _ready last
static var _content_key := ""         # memo of content_key(); "" = not worked out yet      # op_lint: static ok, _ensure builds under _mutex and says _ready last


# ------------------------------------------------------------------------------------------------ set-up
## Explicit set-up, mainly for tests and tools. Keys (all optional):
##   theme      String   active theme id
##   mods_dir   String   folder holding <pack id>/ folders and enabled.json
##   pack_dirs  Array    pack folders to load directly (enabled.json is not consulted)
##   no_mods    bool     load no pack at all
static func configure(opts: Dictionary) -> void:
	_mutex.lock()
	_cfg = opts.duplicate(true)
	_ready = false
	_mutex.unlock()
	DataRoot.forget_shared()


## Forgets `configure` and re-reads everything on next use.
static func reset() -> void:
	_mutex.lock()
	_cfg = {}
	_ready = false
	_mutex.unlock()
	DataRoot.forget_shared()


## The theme whose documents `theme_rel` answers with and whose overrides/ tree is the theme layer. The caller
## side (ThemeData.set_active, lane c-theme) calls this so both follow one id. A no-op when the id is unchanged.
static func set_active_theme(theme_id: String) -> void:
	_mutex.lock()
	if String(_cfg.get("theme", DEFAULT_THEME)) != theme_id:
		_cfg["theme"] = theme_id
		_ready = false
	_mutex.unlock()
	DataRoot.forget_shared()


static func active_theme() -> String:
	_ensure()
	return _theme


## "themes/<active theme>/<sub>": the address of one of the active theme's own documents.
## A file the active theme does not ship is answered with the default theme's copy, so a partial theme boots.
## "Ships" is asked of every layer, so a theme (or one file of it) that only a pack provides is found, and the
## fallback is per file: a theme with its own `quests/nouns.json` and nothing else gets every other document
## from the default theme. Under the default theme the answer is the old literal path, with no file check.
static func theme_rel(sub: String) -> String:
	_ensure()
	var clean := sub.trim_prefix("/")
	var want := "%s/%s/%s" % [THEME_DIR, _theme, clean]
	if _theme != DEFAULT_THEME:
		var full := DataRoot.path(want)
		if not file_exists(full) and not _dir_exists_layered(want):
			return "%s/%s/%s" % [THEME_DIR, DEFAULT_THEME, clean]
	return want


## The active theme's document at `sub` ("quests/nouns.json") after every layer, or null. The one read behind
## the caller side's `ThemeData.load_json` (docs/prod/packs/README.md "Coordination with c-theme").
static func theme_json(sub: String) -> Variant:
	return load_json(theme_rel(sub))


## True when data/<rel>/ exists in core data or some layer puts a file below it.
static func _dir_exists_layered(rel: String) -> bool:
	if DirAccess.dir_exists_absolute(DataRoot.path(rel)):
		return true
	var prefix := rel.trim_suffix("/") + "/"
	for layer_v: Variant in _layers:
		for file_rel: Variant in ((layer_v as Dictionary)["files"] as Dictionary):
			if String(file_rel).begins_with(prefix):
				return true
	return false


static func mods_dir() -> String:
	if _cfg.has("mods_dir"):
		return String(_cfg["mods_dir"])
	var env := OS.get_environment("REALM_MODS_DIR").strip_edges()
	return env if env != "" else DEFAULT_MODS_DIR


## True when `id` has the shape of a theme or pack id; checked without the rule file so the no-pack path
## never needs it (test_data_packs keeps this equal to the patterns in registries.json).
static func _plain_id(id: String) -> bool:
	if id.length() < 3 or id.length() > 32:
		return false
	for i: int in id.length():
		var c := id.unicode_at(i)
		var lower := c >= 97 and c <= 122
		if not (lower or (i > 0 and ((c >= 48 and c <= 57) or c == 95))):
			return false
	return true


static func _ensure() -> void:
	var dir := DataRoot.dir()
	if _ready and dir == _data_dir:
		return
	# Loaders run on worker threads too: build the layer set once, and publish it only when it is whole.
	_mutex.lock()
	if not (_ready and dir == _data_dir):
		_ready = false
		_build()
		_data_dir = dir
		_ready = true
	_mutex.unlock()


## Could anything sit above core data? Answered from folder checks alone. When the answer is no (the game as
## shipped, and every test that enables no pack) the rule file is not even read and every query below is the
## plain core read.
static func _may_layer(theme: String, no_mods: bool) -> bool:
	if is_instance_valid(DirAccess.open(DataRoot.path("%s/%s/%s" % [THEME_DIR, theme, OVERRIDES_DIR]))):
		return true
	if no_mods:
		return false
	if _cfg.has("pack_dirs"):
		return not (_cfg["pack_dirs"] as Array).is_empty()
	var mods := mods_dir()
	if not is_instance_valid(DirAccess.open(mods)):
		return false
	var enabled := mods.path_join(ENABLED_FILE)
	return FileAccess.file_exists(enabled) or DataPackScan._is_link(enabled)


static func _build() -> void:
	_content_key = ""
	_layers = []
	_spec = null
	_setup = DataPackMerge.Report.new()
	_theme = String(_cfg.get("theme", DEFAULT_THEME))
	if not _plain_id(_theme):
		_setup.add("reject", "theme:" + _theme.substr(0, 40), "", "", "", "", "theme id is not allowed")
		_theme = DEFAULT_THEME
	var no_mods := bool(_cfg.get("no_mods", false)) or OS.get_environment("REALM_NO_MODS").strip_edges() == "1"
	if not _may_layer(_theme, no_mods):
		return
	_spec = DataPackSpec.from_doc(DataRoot.load_core_json(DataPackSpec.SPEC_REL))
	if not is_instance_valid(_spec):
		# A data folder without usable pack rules: nothing can be layered, core data is served as is.
		_setup.add("reject", "mods", "", "", "", "", "the pack rules (data/%s) are missing; no pack is loaded"
				% DataPackSpec.SPEC_REL)
		return
	var events := _setup.events
	_setup = DataPackMerge.Report.new(_spec.limit("max_report_events"))
	_setup.events.append_array(events)
	_add_theme_layer()
	if no_mods:
		return
	var dirs: Array = []
	if _cfg.has("pack_dirs"):
		dirs = (_cfg["pack_dirs"] as Array).duplicate()
	else:
		dirs = _discover(mods_dir())
	_add_packs(dirs)


static func _new_layer(kind: String, id: String, priority := 0, version := "") -> Dictionary:
	return {"kind": kind, "id": id, "priority": priority, "version": version, "files": {}, "remove_files": []}


static func _add_theme_layer() -> void:
	var th := _spec.theme
	var root := DataRoot.path("%s/%s/%s" % [String(th["dir"]), _theme, String(th["overrides_dir"])])
	if not is_instance_valid(DirAccess.open(root)):
		return
	var layer := _new_layer("theme", "theme:" + _theme)
	_walk_theme(root, "", layer, 0)
	if not (layer["files"] as Dictionary).is_empty():
		_layers.append(layer)


static func _walk_theme(root: String, sub: String, layer: Dictionary, depth: int) -> void:
	var here := root.path_join(sub) if sub != "" else root
	var da := DirAccess.open(here)
	if not is_instance_valid(da) or depth > DataPackScan.MAX_DIR_DEPTH:
		return
	var files: Array = Array(da.get_files())
	files.sort()
	for fn_v: Variant in files:
		var fn := String(fn_v)
		if not fn.ends_with(".json"):
			continue
		var rel := fn if sub == "" else sub + "/" + fn
		if _spec.safe_rel(rel) != "" or _spec.is_closed(rel) or rel.begins_with(String(_spec.theme["dir"]) + "/"):
			_setup.add("reject", String(layer["id"]), rel, "", "", "", "a theme cannot override this path")
			continue
		(layer["files"] as Dictionary)[rel] = here.path_join(fn)
	var dirs: Array = Array(da.get_directories())
	dirs.sort()
	for d_v: Variant in dirs:
		var d := String(d_v)
		_walk_theme(root, d if sub == "" else sub + "/" + d, layer, depth + 1)


## Pack folders to load from a mods folder: the ids in enabled.json, sorted; the list's order means nothing.
static func _discover(mods: String) -> Array:
	var out: Array = []
	if not is_instance_valid(DirAccess.open(mods)):
		return out
	var got := DataPackScan.read_enabled(mods, _spec)
	if String(got["reason"]) != "":
		_setup.add("reject", "mods", "", "", "", "", String(got["reason"]))
	var ids: Array = (got["enabled"] as Array).duplicate()
	ids.sort()
	# The folder must be spelled exactly like the id: a file system that ignores case must not load what a
	# case-sensitive one would not find.
	var present := {}
	for d: String in DirAccess.open(mods).get_directories():
		present[d] = true
	for pid: Variant in ids:
		var root := mods.path_join(String(pid))
		if not present.has(String(pid)) or not is_instance_valid(DirAccess.open(root)) or DataPackScan._is_link(root):
			_setup.add("reject", "mods", "", "", "", "", "enabled pack '%s' has no folder" % String(pid))
			continue
		out.append(root)
	return out


static func _pack_less(a: DataPackScan.PackInfo, b: DataPackScan.PackInfo) -> bool:
	if a.priority != b.priority:
		return a.priority < b.priority
	return a.id < b.id


static func _add_packs(dirs: Array) -> void:
	# Two folders that claim one id: neither loads. Which one "came first" would depend on the caller's order.
	var infos: Array = []
	var times := {}
	for dir_v: Variant in dirs:
		var scanned := DataPackScan.scan_pack(String(dir_v), _spec)
		infos.append(scanned)
		times[scanned.id] = int(times.get(scanned.id, 0)) + 1
	var usable: Array = []
	for info_v: Variant in infos:
		var info := info_v as DataPackScan.PackInfo
		var lid := "pack:" + info.id
		for ig: Variant in info.ignored:
			_setup.add("ignore", lid, String((ig as Array)[0]), "", "", "", String((ig as Array)[1]))
		for w: Variant in info.warnings:
			_setup.add("warn", lid, "", "", "", "", String(w))
		if not info.ok:
			for e: Variant in info.errors:
				_setup.add("reject", lid, "", "", "", "", "pack refused: " + String(e))
			continue
		if int(times[info.id]) > 1:
			_setup.add("reject", lid, "", "", "", "", "pack refused: %d folders use this id; ids must be unique"
					% int(times[info.id]))
			continue
		if not info.themes.is_empty() and not info.themes.has(_theme):
			_setup.add("warn", lid, "", "", "", "", "pack skipped: it is for theme %s, the active theme is %s"
					% [", ".join(PackedStringArray(info.themes)), _theme])
			continue
		for rj: Variant in info.rejected:
			_setup.add("reject", lid, String((rj as Array)[0]), "", "", "", String((rj as Array)[1]))
		usable.append(info)
	usable.sort_custom(_pack_less)
	var cap := _spec.limit("max_packs")
	for i: int in usable.size():
		var info := usable[i] as DataPackScan.PackInfo
		if i >= cap:
			_setup.add("reject", "pack:" + info.id, "", "", "", "", "pack refused: more than %d packs" % cap)
			continue
		var layer := _new_layer("pack", "pack:" + info.id, info.priority, info.version)
		layer["files"] = info.files.duplicate()
		layer["themes"] = info.themes.duplicate()
		layer["title"] = info.title if info.title != "" else info.id
		for rel_a: Variant in info.files:
			if _spec.is_add_only(String(rel_a)) and FileAccess.file_exists(DataRoot.path(String(rel_a))):
				(layer["files"] as Dictionary).erase(rel_a)
				_setup.add("reject", String(layer["id"]), String(rel_a), "", "", "", DataPackMerge.ADD_ONLY_REASON)
		# A file the game ships is never removed. Decided here, once, so that folder lists, `has_overlay` and
		# the fingerprint all agree with what `load_json` answers.
		for rel_v: Variant in info.remove_files:
			if FileAccess.file_exists(DataRoot.path(String(rel_v))):
				_setup.add("reject", String(layer["id"]), String(rel_v), "", "", "", DataPackMerge.CORE_FILE_REASON)
			else:
				(layer["remove_files"] as Array).append(rel_v)
		_layers.append(layer)


# ------------------------------------------------------------------------------------------------ queries
## Does any layer above core add, change or remove the file at `rel`?
static func has_overlay(rel: String) -> bool:
	_ensure()
	for layer_v: Variant in _layers:
		var layer := layer_v as Dictionary
		if (layer["files"] as Dictionary).has(rel) or (layer["remove_files"] as Array).has(rel):
			return true
	return false


## The path under data/ for an absolute path inside the data root, or "" when it is not inside it.
## For loaders that build absolute paths themselves.
static func rel_of(abs_path: String) -> String:
	var root := DataRoot.dir().simplify_path()
	var p := abs_path.simplify_path()
	if root == "" or not p.begins_with(root + "/"):
		return ""
	return p.substr(root.length() + 1)


## For a loader that opens files itself: "" when the file at `abs_path` is to be read exactly as before (it is
## not under the data root, or no layer touches it), otherwise its path under data/, to read with `load_json`.
static func overlaid_rel(abs_path: String) -> String:
	_ensure()
	if _layers.is_empty():
		return ""
	var rel := rel_of(abs_path)
	return rel if rel != "" and has_overlay(rel) else ""


## For a loader that lists a folder itself: true when a layer adds or removes a JSON file directly in the
## folder at `abs_dir`, so the loader must ask `list_json(rel_of(abs_dir))` instead of the file system.
static func lists_differ(abs_dir: String) -> bool:
	_ensure()
	if _layers.is_empty():
		return false
	var rel := rel_of(abs_dir)
	if rel == "":
		return false
	for touched_rel: String in touched():
		if touched_rel.get_base_dir() == rel:
			return true
	return false


## `FileAccess.file_exists(abs_path)` after every layer: a pack can add a file under data/ or remove one.
## With nothing layered, or for a path no layer touches, it is the plain file check.
static func file_exists(abs_path: String) -> bool:
	var rel := overlaid_rel(abs_path)
	if rel != "":
		return typeof(load_json(rel)) != TYPE_NIL
	return FileAccess.file_exists(abs_path)


## `DirAccess.get_files_at(abs_dir)` after every layer. When no layer adds or removes a JSON file in that folder
## the engine's own listing is returned untouched; otherwise the folder's other files plus `list_json`, sorted.
static func files_at(abs_dir: String) -> PackedStringArray:
	var plain := DirAccess.get_files_at(abs_dir)
	if not lists_differ(abs_dir):
		return plain
	var names := {}
	for fn: String in plain:
		if not fn.ends_with(".json"):
			names[fn] = true
	for fn: String in list_json(rel_of(abs_dir)):
		names[fn] = true
	var out := PackedStringArray()
	for fn: Variant in names:
		out.append(String(fn))
	out.sort()
	return out


## True when anything at all is layered over core data.
static func is_active() -> bool:
	_ensure()
	return not _layers.is_empty()


## The merged document at `rel` (a path under data/), or null when no layer has it.
## Identical to `DataRoot.load_core_json(rel)` whenever `has_overlay(rel)` is false.
static func load_json(rel: String) -> Variant:
	_ensure()
	if _layers.is_empty() or not has_overlay(rel):
		return DataRoot.load_core_json(rel)
	# Only reached with a layer over this file. One merge at a time: loaders call in from worker threads.
	_mutex.lock()
	var out: Variant = _resolve(rel, DataPackMerge.Report.new(_setup.limit))
	_mutex.unlock()
	return out


static func _resolve(rel: String, rep: DataPackMerge.Report) -> Variant:
	var doc: Variant = DataRoot.load_core_json(rel)
	var owner := CORE if typeof(doc) != TYPE_NIL else ""
	if not is_instance_valid(_spec) or _spec.safe_rel(rel) != "" or _spec.is_closed(rel):
		return doc
	var owners := {}
	var gone := ""                 # the layer whose remove_files took the file away, while it stays away
	var max_bytes := _spec.limit("max_file_bytes")
	var max_depth := _spec.limit("max_depth")
	for layer_v: Variant in _layers:
		var layer := layer_v as Dictionary
		var lid := String(layer["id"])
		if (layer["remove_files"] as Array).has(rel):
			if typeof(doc) == TYPE_NIL:
				rep.add("noop", lid, rel, "", "", "", "nothing to remove: no such file")
			elif owner == CORE:
				rep.add("reject", lid, rel, "", "", "", DataPackMerge.CORE_FILE_REASON)
			elif not _spec.append_only_collections(rel).is_empty():
				rep.add("reject", lid, rel, "", "", "", DataPackMerge.APPEND_ONLY_REASON)
			else:
				rep.add("remove_file", lid, rel, "", "", owner)
				doc = null
				owner = ""
				gone = lid
				owners.clear()
		if not (layer["files"] as Dictionary).has(rel):
			continue
		var got := DataPackScan.read_json_file(String((layer["files"] as Dictionary)[rel]), max_bytes, max_depth)
		var reason := String(got["reason"])
		if reason == "":
			reason = DataPackMerge.check_content(got["value"], _spec)
		if reason != "":
			rep.add("reject", lid, rel, "", "", "", reason)
			continue
		var ctx := DataPackMerge.Ctx.new(_spec, rel, lid, rep, owners, owner)
		if typeof(doc) == TYPE_NIL:
			ctx.reference = _reference_shape(rel)
			ctx.gone_owner = gone if gone != lid else ""
		doc = DataPackMerge.merge_document(doc, got["value"], ctx)
		if ctx.took_file:
			owner = lid
			gone = ""
	if not owners.is_empty() or owner.begins_with("pack:"):
		_Refs.refuse_unknown(doc, rel, owners, owner, _spec, _quiet, rep)
	return doc


## The merged document at `rel` for a rule that only asks what it holds (called inside a merge: no lock of its own).
static func _quiet(rel: String) -> Variant:
	return _resolve(rel, DataPackMerge.Report.new(_setup.limit)) if has_overlay(rel) else DataRoot.load_core_json(rel)


## The packs this start wanted and could not use, or not whole: their names ([] when all went well, or no pack is on).
static func refused() -> Array[String]:
	_ensure()
	var out: Array[String] = []
	if _setup.events.is_empty() and _layers.is_empty():
		return out
	for e: Dictionary in report()["events"]:
		var lid := String(e["layer"])
		if String(e["severity"]) != "error" or lid.begins_with("theme:"):
			continue
		var id := lid.trim_prefix("pack:")
		var m: Variant = DataPackScan.read_json_file(mods_dir().path_join(id).path_join("pack.json"), 65536, 8)["value"] if lid != "mods" else null
		var nm := String((m as Dictionary).get("name", id)).left(80) if m is Dictionary and (m as Dictionary).get("name") is String else id
		if lid == "mods":      # a folder the list names and nobody has: its id stands in the reason
			nm = String(e["reason"]).get_slice("'", 1) if String(e["reason"]).contains("'") else id
		if not out.has(DataPackMerge.plain(nm)):
			out.append(DataPackMerge.plain(nm))
	return out


## What of the pack at `files` ({path under data/: ...}) is met only in the wide country round the town, in words; "" when
## nothing is, or when this game has that country on.
static func wide_country(files: Dictionary) -> String:
	_ensure()
	if DataRoot.country_on() or not is_instance_valid(_spec):
		return ""
	var rule: Dictionary = _spec.raw.get("wide_country", {})
	var kinds := PackedStringArray()
	for row: Dictionary in rule.get("kinds", []):
		if files.keys().any(func(f: Variant) -> bool: return DataPackSpec.match_path(String(row["match"]), String(f))):
			kinds.append(String(row["what"]))
	return String(rule.get("words", "")).replace("{kinds}", ", ".join(kinds)) if not kinds.is_empty() else ""


## For a file no lower layer has, in a registry of many files (biomes/<id>.json): the shape of the core files of
## that registry between them (DataPackMerge.shape_of), so the new file is held to its siblings. Else null.
static func _reference_shape(rel: String) -> Variant:
	if not _spec.is_one_file_per_id(rel):
		return null
	var reg: Variant = _spec.registry_for(rel)
	var folder := rel.get_base_dir()
	var da := DirAccess.open(DataRoot.path(folder))
	var names: Array = Array(da.get_files()) if is_instance_valid(da) else []
	names.sort()
	var docs: Array = []
	for fn_v: Variant in names:
		var other := folder + "/" + String(fn_v)
		if String(fn_v).ends_with(".json") and is_same(_spec.registry_for(other), reg):
			var doc: Variant = DataRoot.load_core_json(other)
			if typeof(doc) != TYPE_NIL:
				docs.append(doc)
	# A theme's own document is also held to the default theme's copy of it: the callers were written against that.
	var parts := rel.split("/")
	if parts.size() > 2 and parts[0] == THEME_DIR and parts[1] != DEFAULT_THEME:
		parts[1] = DEFAULT_THEME
		var twin: Variant = DataRoot.load_core_json("/".join(parts))
		if typeof(twin) != TYPE_NIL:
			docs.append(twin)
	return DataPackMerge.shape_of(docs) if not docs.is_empty() else null


## Sorted names of the JSON files directly in data/<dir_rel>/ after every layer.
static func list_json(dir_rel: String) -> Array[String]:
	_ensure()
	var clean := dir_rel.trim_prefix("/").trim_suffix("/")
	var names := {}
	var da := DirAccess.open(DataRoot.path(clean))
	if is_instance_valid(da):
		for fn: String in da.get_files():
			if fn.ends_with(".json"):
				names[fn] = true
	var prefix := clean + "/"
	for layer_v: Variant in _layers:
		var layer := layer_v as Dictionary
		for rel_v: Variant in (layer["remove_files"] as Array):
			var rel := String(rel_v)
			if rel.begins_with(prefix) and not rel.substr(prefix.length()).contains("/"):
				names.erase(rel.substr(prefix.length()))
		for rel_v: Variant in (layer["files"] as Dictionary):
			var rel := String(rel_v)
			if rel.begins_with(prefix) and not rel.substr(prefix.length()).contains("/"):
				names[rel.substr(prefix.length())] = true
	if clean == "biomes" and DataRoot.country_on():      # the country's own biomes: the folder and the index name the same ones (DataRoot._with_country)
		for e: Variant in DataRoot.country_registry().get("add", []):
			names[String((e as Dictionary).get("id", "")) + ".json"] = true
	var out: Array[String] = []
	for n: Variant in names:
		out.append(String(n))
	out.sort()
	return out


## Every path under data/ that some layer above core changes, sorted.
static func touched() -> Array[String]:
	_ensure()
	var set := {}
	for layer_v: Variant in _layers:
		var layer := layer_v as Dictionary
		for rel: Variant in (layer["files"] as Dictionary):
			set[rel] = true
		for rel: Variant in (layer["remove_files"] as Array):
			set[rel] = true
	var out: Array[String] = []
	for rel: Variant in set:
		out.append(String(rel))
	out.sort()
	return out


## The topmost layer that holds the file at `rel`: {id, title, themes: the settings its pack is for, [] for all}; {} for none.
static func layer_with(rel: String) -> Dictionary:
	_ensure()
	for i: int in range(_layers.size() - 1, -1, -1):
		var layer := _layers[i] as Dictionary
		if (layer["files"] as Dictionary).has(rel):
			return {"id": String(layer["id"]), "title": String(layer.get("title", "")), "themes": (layer.get("themes", []) as Array).duplicate()}
	return {}


## The packs that are on, in load order: [{id, title, files: {path under data/: ...}}].
static func pack_layers() -> Array:
	_ensure()
	var out: Array = []
	for layer_v: Variant in _layers:
		var layer := layer_v as Dictionary
		if String(layer["kind"]) == "pack":
			out.append({"id": String(layer["id"]).trim_prefix("pack:"), "title": String(layer.get("title", "")), "files": layer["files"]})
	return out


## [{order, kind, id, priority, version, files}], core first.
static func layers() -> Array:
	_ensure()
	var out: Array = [{"order": 0, "kind": "core", "id": CORE, "priority": 0, "version": "", "files": 0}]
	for i: int in _layers.size():
		var layer := _layers[i] as Dictionary
		out.append({
			"order": i + 1, "kind": String(layer["kind"]), "id": String(layer["id"]),
			"priority": int(layer["priority"]), "version": String(layer["version"]),
			"files": (layer["files"] as Dictionary).size() + (layer["remove_files"] as Array).size(),
		})
	return out


## "" with nothing layered over core; else a SHA-256 over the ordered layers and the bytes they add. A save or
## a network peer can record it to know which data a world ran on.
static func fingerprint() -> String:
	_ensure()
	if _layers.is_empty():
		return ""
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	for layer_v: Variant in _layers:
		var layer := layer_v as Dictionary
		h.update(("%s|%d|%s\n" % [String(layer["id"]), int(layer["priority"]), String(layer["version"])]).to_utf8_buffer())
		var removes: Array = (layer["remove_files"] as Array).duplicate()
		removes.sort()
		for rel: Variant in removes:
			h.update(("-%s\n" % String(rel)).to_utf8_buffer())
		var rels: Array = (layer["files"] as Dictionary).keys()
		rels.sort()
		for rel: Variant in rels:
			var path := String((layer["files"] as Dictionary)[rel])
			h.update(("+%s|%s\n" % [String(rel), FileAccess.get_sha256(path)]).to_utf8_buffer())
	return h.finish().hex_encode()


## What a cache built from design data adds to its key (the craft and terrain-field caches under user://cache).
## "" for the game as shipped (default theme, nothing layered), so those keys are the ones they were before
## packs existed; otherwise a SHA-256 over the active theme, its own documents and `fingerprint()`. Two runs get
## the same value exactly when they read the same theme and the same layers, so a cache written without a pack
## is never read with one, nor the reverse, nor across two different pack sets.
static func content_key() -> String:
	_ensure()
	if _layers.is_empty() and _theme == DEFAULT_THEME:
		return ""
	_mutex.lock()
	if _content_key == "":
		var h := HashingContext.new()
		h.start(HashingContext.HASH_SHA256)
		h.update(("theme %s\n" % _theme).to_utf8_buffer())
		if _theme != DEFAULT_THEME:
			var rels: Array[String] = []
			_walk_core("%s/%s" % [THEME_DIR, _theme], rels, 0)
			for rel: String in rels:
				h.update(("%s|%s\n" % [rel, FileAccess.get_sha256(DataRoot.path(rel))]).to_utf8_buffer())
		h.update(("layers %s\n" % fingerprint()).to_utf8_buffer())
		_content_key = h.finish().hex_encode()
	var out := _content_key
	_mutex.unlock()
	return out


## Sorted paths (under data/) of the JSON files below data/<dir_rel>/, core files only.
static func _walk_core(dir_rel: String, out: Array[String], depth: int) -> void:
	var da := DirAccess.open(DataRoot.path(dir_rel))
	if not is_instance_valid(da) or depth > DataPackScan.MAX_DIR_DEPTH:
		return
	var files: Array = Array(da.get_files())
	files.sort()
	for fn: Variant in files:
		if String(fn).ends_with(".json"):
			out.append(dir_rel + "/" + String(fn))
	var dirs: Array = Array(da.get_directories())
	dirs.sort()
	for d: Variant in dirs:
		_walk_core(dir_rel + "/" + String(d), out, depth + 1)


# ------------------------------------------------------------------------------------------------ report
## Every decision: {layers, fingerprint, events, dropped, errors, warnings}. Each event is
## {action, severity, layer, file, where, id, previous, reason}; see DESIGN.md §4.
static func report() -> Dictionary:
	_ensure()
	var rep := DataPackMerge.Report.new(_setup.limit)
	rep.events.append_array(_setup.events)
	_mutex.lock()
	for rel: String in touched():
		_resolve(rel, rep)
	_mutex.unlock()
	return {
		"schema": "realm-pack-report/1", "layers": layers(), "fingerprint": fingerprint(),
		"events": rep.events, "dropped": rep.dropped,
		"errors": rep.count("error"), "warnings": rep.count("warn"),
		"conflicts": conflicts(rep.events).size(),
	}


## A rule value as the Chronicle may take it. The Chronicle (C++) checks biome ids against the shipped biome index
## and plans its world from the shipped biomes; a pack's biomes live in the layered registry the GDScript worldgen
## (the region plan) reads. So a "biome_set" or biome-registry "weights" knob keeps, for the Chronicle, only ids the
## shipped index has (a set left empty is "all"); the full value still drives the region. Any other knob: unchanged.
static func chronicle_value(kdef: Dictionary, val: Variant) -> Variant:
	var t := String(kdef.get("type", ""))
	var dom: Variant = kdef.get("domain", "")   # a list of keys on other weights knobs: never String(Array)
	var by_reg := t == "weights" and dom is String and String(dom) == "biome_registry"
	if String(kdef.get("key", "")).begins_with("culture."):
		return _core_peoples(kdef, val)
	if t != "biome_set" and not by_reg:
		return val
	var core := {}
	var idx: Variant = DataRoot.load_core_json("biomes/_index.json")
	if idx is Dictionary:
		for e: Variant in (idx as Dictionary).get("biomes", []):
			if e is Dictionary:
				core[String((e as Dictionary).get("id", ""))] = true
	if t == "biome_set" and val is Array:
		var keep: Array = (val as Array).filter(func(x: Variant) -> bool: return core.has(String(x)))
		return keep if not keep.is_empty() else "all"
	if by_reg and val is Dictionary:
		var w := {}
		for k: Variant in (val as Dictionary).keys():
			if core.has(String(k)):
				w[k] = (val as Dictionary)[k]
		return w
	return val


## The same for culture.enabled and culture.weights: only the ids the core's option list has; a list left empty is its default.
static func _core_peoples(kdef: Dictionary, val: Variant) -> Variant:
	if val is Array:
		var keep: Array = (val as Array).filter(func(x: Variant) -> bool: return (kdef.get("options", []) as Array).has(String(x)))
		return keep if not keep.is_empty() else kdef.get("default", [])
	if val is Dictionary and kdef.get("domain") is Array:
		var w := {}
		for k: Variant in val as Dictionary:
			if (kdef["domain"] as Array).has(String(k)):
				w[k] = (val as Dictionary)[k]
		return w
	return val


## The events where one pack changed what another pack had written (not core, not the theme): the cases a
## player with two mods needs to see. The later layer won; the report says which.
static func conflicts(events: Array) -> Array:
	var out: Array = []
	for e_v: Variant in events:
		var e := e_v as Dictionary
		var prev := String(e["previous"])
		if CONFLICT_ACTIONS.has(e["action"]) and prev.begins_with("pack:") and prev != String(e["layer"]):
			out.append(e)
	return out


static func _subject(e: Dictionary) -> String:
	var bits := PackedStringArray()
	for key: String in ["where", "id"]:
		if String(e[key]) != "":
			bits.append(String(e[key]))
	return "  ".join(bits)


## The report as text a pack author can read: layers, what each one changed and over whom, what was rejected.
static func report_text() -> String:
	var rep := report()
	var events := rep["events"] as Array
	var lines := PackedStringArray()
	lines.append("DataPacks: theme %s, %d layer(s) over core" % [_theme, _layers.size()])
	lines.append("")
	lines.append("Layers (applied top to bottom; a later layer wins):")
	for layer_v: Variant in (rep["layers"] as Array):
		var layer := layer_v as Dictionary
		var extra := ""
		if String(layer["kind"]) == "pack":
			extra = "  priority %d  version %s  (%d files)" % [int(layer["priority"]), String(layer["version"]), int(layer["files"])]
		elif String(layer["kind"]) == "theme":
			extra = "  (%d override files)" % int(layer["files"])
		lines.append("  %d  %s%s" % [int(layer["order"]), String(layer["id"]), extra])
	var changes: Array = events.filter(func(e: Dictionary) -> bool: return VERB.has(e["action"]))
	lines.append("")
	lines.append("Changes (%d):" % changes.size())
	var last := ""
	for e_v: Variant in changes:
		var e := e_v as Dictionary
		if String(e["file"]) != last:
			last = String(e["file"])
			lines.append("  " + last)
		var won := String(e["layer"])
		if String(e["previous"]) == String(e["layer"]):
			won += " (after its own remove)"
		elif String(e["previous"]) != "":
			won += " over " + String(e["previous"])
		var subject := _subject(e)
		lines.append("    %-12s %-44s %s" % [String(VERB[e["action"]]), subject if subject != "" else "(whole file)", won])
	if changes.is_empty():
		lines.append("  none")
	var clashes := conflicts(events)
	lines.append("")
	lines.append("Conflicts between packs (%d):" % clashes.size())
	for e_v: Variant in clashes:
		var e := e_v as Dictionary
		var subject := _subject(e)
		lines.append("  %s  %s: %s wins over %s (%s)" % [String(e["file"]), subject if subject != "" else "(whole file)",
				String(e["layer"]), String(e["previous"]), String(VERB[e["action"]])])
	if clashes.is_empty():
		lines.append("  none")
	for pair: Array in [["error", "Rejected"], ["warn", "Warnings"]]:
		var group: Array = events.filter(func(e: Dictionary) -> bool: return String(e["severity"]) == String(pair[0]))
		lines.append("")
		lines.append("%s (%d):" % [String(pair[1]), group.size()])
		for e_v: Variant in group:
			var e := e_v as Dictionary
			var bits := PackedStringArray()
			if String(e["file"]) != "":
				bits.append(String(e["file"]))
			if _subject(e) != "":
				bits.append(_subject(e))
			var where := " ".join(bits)
			lines.append("  %s%s: %s" % [String(e["layer"]), ("  " + where) if where != "" else "", String(e["reason"])])
		if group.is_empty():
			lines.append("  none")
	var ignored: Array = events.filter(func(e: Dictionary) -> bool: return String(e["action"]) == "ignore")
	if not ignored.is_empty():
		lines.append("")
		lines.append("Not data, never read (%d):" % ignored.size())
		for e_v: Variant in ignored:
			var e := e_v as Dictionary
			lines.append("  %s  %s: %s" % [String(e["layer"]), String(e["file"]), String(e["reason"])])
	if int(rep["dropped"]) > 0:
		lines.append("")
		lines.append("(%d more events not shown)" % int(rep["dropped"]))
	return "\n".join(lines)
