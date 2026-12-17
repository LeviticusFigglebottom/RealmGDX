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

static var _active := DEFAULT_ID


## The active theme id ("fantasy" unless a session chose another).
static func active_id() -> String:
	return _active


## Sets the active theme id. Empty or malformed ids (anything but a-z, 0-9, '_') fall back to the default.
static func set_active(theme_id: String) -> String:
	_active = normalize(theme_id)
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
static func load_json(sub: String) -> Variant:
	var v: Variant = DataRoot.load_json(rel(sub))
	if v == null and _active != DEFAULT_ID:
		v = DataRoot.load_json(rel(sub, DEFAULT_ID))
	return v


## Absolute folder for `<sub>` (e.g. "ui"), with the same fallback as `resolve_rel`.
static func dir_path(sub: String) -> String:
	return DataRoot.path(resolve_rel(sub))
