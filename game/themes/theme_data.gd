class_name ThemeData
extends RefCounted
## Caller-side accessor for the active theme's data folder, `data/themes/<active>/` (B5 / M10,
## docs/prod/theme/AUDIT.md finding 1-5). Callers ask for a path *inside* the theme ("structures/heraldry.json")
## and never spell `themes/fantasy/`.
##
## The active id follows `GameSession.theme_id` (its setter calls `set_active`). A file the active theme does
## not ship falls back to the default theme's copy, so a partial pack still boots. This is a stand-in for the
## layered resolver (core -> data/themes/<active>/ -> user://mods/<pack>/) the c-packs lane owns: when that
## lands, `resolve_rel` / `load_json` should delegate to it and this file shrinks to a shim.
##
## Under the default theme every path is exactly the old literal, so fantasy output is byte-identical.

const DEFAULT_ID := "fantasy"  # theme-lint: ok (the one home of the default theme id; schema.json "theme")
## A theme document with this "layer" names only what it changes over the default theme's copy (`over_default`).
const LAYER_OVER_DEFAULT := "over_default"

static var _active := DEFAULT_ID
## theme id -> folder laid out like `data/themes/<id>/`, read ahead of the data root. The slot the layered
## resolver fills for a pack's theme folder; headless tests point it at a fixture (themes/tests/fixtures/).
static var _pack_roots: Dictionary = {}
static var _tables: Dictionary = {}       # "<theme>|<data root>|<sub>" -> parsed document (cached_json)
static var _fast_theme := ""
static var _fast_root_ver := -1
static var _fast_tables: Dictionary = {}  # sub -> parsed document for (_fast_theme, _fast_root_ver)
static var _fast_ints: Dictionary = {}    # sub -> int_table for (_fast_theme, _fast_root_ver)
static var _lock := Mutex.new()           # cached_json may be reached from planner worker tasks


## The active theme id ("fantasy" unless a session chose another).
static func active_id() -> String:
	return _active


## Sets the active theme id. Empty or malformed ids (anything but a-z, 0-9, '_') fall back to the default.
static func set_active(theme_id: String) -> String:
	var was := _active
	_active = normalize(theme_id)
	DataPacks.set_active_theme(_active)   # one theme id: its overrides/ layer, and the packs made for it, follow
	if _active != was:
		# Documents read once a run and kept: another theme's layer may hold other words for them.
		_lock.lock()
		_fast_tables.clear()
		_fast_ints.clear()
		_fast_theme = ""
		_lock.unlock()
		AiData.clear_cache()
	ThemeWording.follow(_active)
	return _active


static func normalize(theme_id: String) -> String:
	var t := theme_id.strip_edges().to_lower()
	if t == "":
		return DEFAULT_ID
	for i in t.length():
		var c := t.unicode_at(i)
		var ok := (c >= 97 and c <= 122) or (c >= 48 and c <= 57) or c == 95
		if not ok:
			return DEFAULT_ID
	return t


## `themes/<theme>/<sub>` relative to the data root (no fallback; `theme` defaults to the active one).
static func rel(sub: String, theme_id: String = "") -> String:
	var t := _active if theme_id == "" else normalize(theme_id)
	var s := sub.trim_prefix("/")
	return "themes/%s" % t if s == "" else "themes/%s/%s" % [t, s]


## The theme-relative path to read: the active theme's copy when it exists under `base_dir` (default: the
## data root), else the default theme's. Returns a path relative to the data root.
static func resolve_rel(sub: String, base_dir: String = "") -> String:
	var want := rel(sub)
	if _active == DEFAULT_ID:
		return want
	var root := base_dir.strip_edges()
	if root == "":
		root = DataRoot.dir()
	var full := root.path_join(want)
	if FileAccess.file_exists(full) or DirAccess.dir_exists_absolute(full):
		return want
	return rel(sub, DEFAULT_ID)


## Loads `<sub>` from the active theme (falling back to the default theme) via `DataRoot.load_json`.
## THE ONE SWAP POINT for the c-packs resolver (docs/prod/theme/README.md "Meeting c-packs"): this and
## `resolve_rel` become `DataRoot.load_json(DataPacks.theme_rel(sub))` / `DataPacks.theme_rel(sub)`, `set_active`
## also calls `DataPacks.set_active_theme`, and `set_pack_root` becomes `DataPacks.configure({pack_dirs})` in tests.
## Every caller (table, int_table, cached_json, dir_path) stays as it is.
static func load_json(sub: String) -> Variant:
	var v: Variant = null
	var root := String(_pack_roots.get(_active, ""))
	if root != "":
		v = DataRoot.load_json(root.path_join(sub.trim_prefix("/")))
		if typeof(v) != TYPE_NIL:
			return v
	v = DataRoot.load_json(rel(sub))
	if typeof(v) == TYPE_NIL and _active != DEFAULT_ID:
		v = DataRoot.load_json(rel(sub, DEFAULT_ID))
	return over_default(v, sub)


## The layer rule for a theme document (generic; no theme is named): a document whose top level carries
## `"layer": "over_default"` holds only what the theme changes, and is merged onto the default theme's copy of the
## same document (`sub`, read under `base_dir`, default the data root): dictionaries key by key, recursively;
## arrays and values replace. Any other document is returned as it is, so the default theme reads exactly as before.
static func over_default(doc: Variant, sub: String, base_dir: String = "") -> Variant:
	if not (doc is Dictionary) or String((doc as Dictionary).get("layer", "")) != LAYER_OVER_DEFAULT:
		return doc
	var root := base_dir.strip_edges()
	var base_path := rel(sub, DEFAULT_ID) if root == "" else root.path_join(rel(sub, DEFAULT_ID))
	var base: Variant = DataRoot.load_json(base_path)
	if not (base is Dictionary):
		return doc
	var out: Variant = merge_over(base, doc)
	(out as Dictionary).erase("layer")
	return out


## `top` merged onto `base`: dictionaries key by key (recursively), anything else from `top`. New containers.
static func merge_over(base: Variant, top: Variant) -> Variant:
	if base is Dictionary and top is Dictionary:
		var d: Dictionary = (base as Dictionary).duplicate(true)
		for k: Variant in top:
			d[k] = merge_over(d.get(k), (top as Dictionary)[k]) if d.has(k) else _copy((top as Dictionary)[k])
		return d
	return _copy(top)


static func _copy(v: Variant) -> Variant:
	if v is Dictionary:
		return (v as Dictionary).duplicate(true)
	if v is Array:
		return (v as Array).duplicate(true)
	return v


## Absolute folder for `<sub>` (e.g. "ui"), with the same fallback as `resolve_rel`.
static func dir_path(sub: String) -> String:
	return DataRoot.path(resolve_rel(sub))


static func _sync_fast_locked() -> void:
	if _fast_theme != _active or _fast_root_ver != DataRoot.shared_version:
		_fast_tables.clear()
		_fast_ints.clear()
		_fast_theme = _active
		_fast_root_ver = DataRoot.shared_version


## `load_json(sub)` parsed once per theme and shared: callers read it, never change it. Planner tables
## (quest resolution branches, chronicle tag labels...) come through here.
static func cached_json(sub: String) -> Variant:
	_lock.lock()
	_sync_fast_locked()
	if _fast_tables.has(sub):
		var hit: Variant = _fast_tables[sub]
		_lock.unlock()
		return hit
	var key := "%s|%s|%s" % [_active, DataRoot.dir(), sub]
	if not _tables.has(key):
		var v: Variant = load_json(sub)
		if typeof(v) == TYPE_NIL:
			push_warning("ThemeData: no %s for theme '%s'" % [sub, _active])
		_tables[key] = v
	var res: Variant = _tables[key]
	_fast_tables[sub] = res
	_lock.unlock()
	return res


## `cached_json(sub)` when it is a Dictionary, else {}.
static func table(sub: String) -> Dictionary:
	var v: Variant = cached_json(sub)
	return v if v is Dictionary else {}


## `table(sub)` with every whole-number float turned back into an int (JSON has one number type), for tables
## that were integer-only GDScript constants: same values, same types, so their text and digests do not move.
static func int_table(sub: String) -> Dictionary:
	_lock.lock()
	_sync_fast_locked()
	var fhit: Variant = _fast_ints.get(sub, null)
	if fhit is Dictionary:
		_lock.unlock()
		return fhit as Dictionary
	var key := "%s|%s|%s|ints" % [_active, DataRoot.dir(), sub]
	var hit: Variant = _tables.get(key)
	if hit is Dictionary:
		_fast_ints[sub] = hit
		_lock.unlock()
		return hit as Dictionary
	_lock.unlock()
	var out: Variant = ints(table(sub))
	_lock.lock()
	_sync_fast_locked()
	_tables[key] = out
	if out is Dictionary:
		_fast_ints[sub] = out
	_lock.unlock()
	return out


## A copy of `v` with whole-number floats (|x| < 2^53) as ints, through Dictionaries and Arrays.
static func ints(v: Variant) -> Variant:
	if v is float:
		var f: float = v
		if f == floorf(f) and absf(f) < 9007199254740992.0:
			return int(f)
		return f
	if v is Dictionary:
		var d := {}
		for k: Variant in v:
			d[k] = ints(v[k])
		return d
	if v is Array:
		var a := []
		for x: Variant in v:
			a.append(ints(x))
		return a
	return v


## Serves theme `theme_id`'s documents from `dir` (a folder laid out like data/themes/<id>/) ahead of the
## data root; "" removes it. Clears the cached tables.
static func set_pack_root(theme_id: String, dir: String) -> void:
	var t := normalize(theme_id)
	_lock.lock()
	if dir.strip_edges() == "":
		_pack_roots.erase(t)
	else:
		_pack_roots[t] = dir.strip_edges()
	_tables.clear()
	_fast_tables.clear()
	_fast_ints.clear()
	_fast_theme = ""
	_lock.unlock()
	DataRoot.forget_shared()              # whoever keeps an answer made of a theme's table hears of it


static func clear_cache() -> void:
	_lock.lock()
	_tables.clear()
	_fast_tables.clear()
	_fast_ints.clear()
	_fast_theme = ""
	_lock.unlock()


## A word of the hand-made town the active theme may re-word (B5): `words/town.json` {"words": {key: text}} of the
## active theme; `fallback` (the default theme's text, kept where it is written) when the theme ships no such word.
## The default theme ships no words/town.json, so its text is exactly the fallback.
const TOWN_WORDS := "words/town.json"


static func word(key: String, fallback: String) -> String:
	if _active == DEFAULT_ID:
		return fallback
	var have: Variant = _tables.get("%s|%s|%s|has" % [_active, DataRoot.dir(), TOWN_WORDS])
	if have == null:
		have = FileAccess.file_exists(DataRoot.path(rel(TOWN_WORDS))) or _pack_roots.has(_active)
		_lock.lock()
		_tables["%s|%s|%s|has" % [_active, DataRoot.dir(), TOWN_WORDS]] = have
		_lock.unlock()
	if not bool(have):
		return fallback
	var w: Variant = (table(TOWN_WORDS).get("words", {}) as Dictionary).get(key)
	return String(w) if w is String else fallback

