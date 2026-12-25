class_name ThemeRegistry
extends RefCounted
## Theme-Agnostic Theme Pack Discovery, Validation, Active-Theme Switching & Zero-Core-Fork Auditor.
## Core code references ONLY role tokens, canonical indices, and registry hashes — never setting nouns.

const CORE_GOOD_TOKENS := [
	"STAPLE", "FARE", "FUEL", "BUILD", "METAL", "TOOL", "CLOTH", "LUXURY"
]

const REQUIRED_GOOD_ROLES := [
	"food", "fare", "fuel", "build", "ore", "tools", "textile", "prestige"
]

const REQUIRED_STRUCTURE_ROLES := [
	"shelter", "dwelling", "shrine"
]

const REQUIRED_ANCHOR_ROLES := [
	"entrance", "hearth"
]

const REQUIRED_CORE_RULES := [
	"rule_hearth_sanctity", "rule_seasonal_harvest", "rule_kin_oath"
]

const REQUIRED_PALETTE_ROLES := [
	"ground", "soil", "stone_primary", "wood_primary", "ember", "ash"
]

const REQUIRED_DOMAINS := [
	"currency", "goods", "structures", "policies", "polities",
	"dialogue", "quests", "magic", "world_terms", "palettes", "ui_skin"
]

var _packs: Dictionary = {}
var _active_theme_id: String = ""


## The game's theme registry, built one way for every caller (menu, world HUD, theme-choice model, launcher):
## the default theme's script pack first, then every data theme with a manifest `data/themes/<id>/theme.json`, then
## every other script pack. A script pack is `res://themes/<id>/<id>_pack.gd` or `<id>_adapter.gd` with a static
## `build_pack()` (or, for a `_pack.gd`, `register_into(registry)`); it is loaded by path, so core imports no theme class. The default
## theme is left active. No theme but the default is named in code: a new theme is a folder. `op_registry`
## (optional) also gets each data theme's builder ops.
static func build_default(op_registry: ThemeOpRegistry = null) -> ThemeRegistry:
	var reg := ThemeRegistry.new()
	reg._register_script_pack(ThemeData.DEFAULT_ID)
	for id: String in data_theme_ids():
		if reg.has_pack(id):
			continue
		var res := reg.load_pack_from_file(data_manifest_rel(id))
		if bool(res.get("ok", false)) and op_registry != null:
			op_registry.register_pack_module(reg.get_pack(id))
		elif not bool(res.get("ok", false)):
			push_warning("ThemeRegistry: data theme '%s' did not load: %s" % [id, str(res.get("errors", []))])
	var script_ids := Array(DirAccess.get_directories_at("res://themes"))
	script_ids.sort()
	for id_v: Variant in script_ids:
		if not reg.has_pack(String(id_v)):
			reg._register_script_pack(String(id_v))
	if reg.has_pack(ThemeData.DEFAULT_ID):
		reg.switch_theme(ThemeData.DEFAULT_ID)
	return reg


func _register_script_pack(id: String) -> void:
	for suffix: String in ["pack", "adapter"]:
		var spath := "res://themes/%s/%s_%s.gd" % [id, id, suffix]
		if not ResourceLoader.exists(spath):
			continue
		var scr: Variant = ResourceLoader.load(spath)
		if not (scr is Script):
			continue
		# `build_pack()` (a pack built in code) first; else a `<id>_pack.gd`'s `register_into(ThemeRegistry)`. An
		# adapter's own `register_into` registers builder ops (ThemeOpRegistry), so it is not called here.
		if (scr as Script).has_method(&"build_pack"):
			var sp: Variant = (scr as Script).call(&"build_pack")
			if sp is Dictionary and not (sp as Dictionary).is_empty():
				register_pack(sp as Dictionary)
		elif suffix == "pack" and (scr as Script).has_method(&"register_into"):
			(scr as Script).call(&"register_into", self)
		if has_pack(id):
			return


## Ids of the data themes: folders under `data/themes/` holding a `theme.json` manifest, sorted.
static func data_theme_ids() -> Array[String]:
	var out: Array[String] = []
	var root := DataRoot.path("themes")
	for d: String in DirAccess.get_directories_at(root):
		if ThemeData.normalize(d) == d and FileAccess.file_exists(DataRoot.path(data_manifest_rel(d))):
			out.append(d)
	out.sort()
	return out


## `themes/<id>/theme.json`, relative to the data root.
static func data_manifest_rel(theme_id: String) -> String:
	return "themes/%s/theme.json" % theme_id


## Registered ids in menu order: the default theme first, then the others by id.
func ordered_ids() -> Array[String]:
	var out: Array[String] = []
	if _packs.has(ThemeData.DEFAULT_ID):
		out.append(ThemeData.DEFAULT_ID)
	for id: String in list_pack_ids():
		if id != ThemeData.DEFAULT_ID:
			out.append(id)
	return out


## Whether a theme has a world of its own to begin in, by its data: the default theme always, any other when it ships
## the start town (`structures/town.json`, ThemeTown).
static func has_world(theme_id: String) -> bool:
	return theme_id == ThemeData.DEFAULT_ID or DataPacks.file_exists(DataRoot.path(ThemeData.rel("structures/town.json", theme_id)))


## The themes a new journey may begin in, in menu order. The others stay registered: a save made in one still loads.
func offered_ids() -> Array[String]:
	var out: Array[String] = []
	for id: String in ordered_ids():
		if has_world(id):
			out.append(id)
	return out


func register_pack(pack: Dictionary) -> Dictionary:
	var report := validate_pack(pack)
	if not bool(report["ok"]):
		return report
	var pid := String(pack["id"])
	var frozen: Dictionary = pack.duplicate(true)
	var sha := RealmRng.hash_variant(frozen)
	var h64 := RealmRng.hash_string(sha)
	frozen["registry_sha256"] = sha
	frozen["registry_hash"] = RealmRng.to_hex64(h64)
	frozen["registry_hash_u64"] = h64
	_packs[pid] = frozen
	if _active_theme_id.is_empty():
		_active_theme_id = pid
	return {
		"ok": true,
		"id": pid,
		"registry_hash": String(frozen["registry_hash"]),
		"registry_hash_u64": h64,
		"registry_sha256": sha,
		"errors": [],
	}


func unregister_pack(pack_id: String) -> bool:
	if not _packs.has(pack_id):
		return false
	_packs.erase(pack_id)
	if _active_theme_id == pack_id:
		var remaining := list_pack_ids()
		_active_theme_id = remaining[0] if not remaining.is_empty() else ""
	return true


func has_pack(pack_id: String) -> bool:
	return _packs.has(pack_id)


func get_pack(pack_id: String) -> Dictionary:
	if not _packs.has(pack_id):
		return {}
	return _packs[pack_id]


func list_pack_ids() -> Array[String]:
	var out: Array[String] = []
	for k: Variant in _packs.keys():
		out.append(String(k))
	out.sort()
	return out


func get_active_theme_id() -> String:
	return _active_theme_id


func get_active_pack() -> Dictionary:
	if _active_theme_id.is_empty():
		return {}
	return get_pack(_active_theme_id)


func set_active_theme(pack_id: String) -> Dictionary:
	return switch_theme(pack_id)


func switch_theme(pack_id: String) -> Dictionary:
	if not _packs.has(pack_id):
		return {
			"ok": false,
			"error": "unknown_theme:%s" % pack_id,
			"active": _active_theme_id,
		}
	var prev := _active_theme_id
	_active_theme_id = pack_id
	var active_pack: Dictionary = _packs[pack_id]
	return {
		"ok": true,
		"previous": prev,
		"active": pack_id,
		"registry_hash": String(active_pack.get("registry_hash", "")),
		"registry_hash_u64": int(active_pack.get("registry_hash_u64", 0)),
	}


## Loads a single-file theme JSON or a manifest JSON with external domain `files`, then registers it.
func load_pack_from_file(json_path: String) -> Dictionary:
	var loaded: Variant = DataRoot.load_json(json_path)
	if not (loaded is Dictionary) or (loaded as Dictionary).is_empty():
		return {"ok": false, "errors": ["missing_or_invalid_manifest:%s" % json_path]}
	var manifest: Dictionary = (loaded as Dictionary).duplicate(true)
	var base_dir := json_path.get_base_dir()
	var files: Dictionary = manifest.get("files", {})
	for domain_key: Variant in files.keys():
		var rel := String(files[domain_key])
		var full := base_dir.path_join(rel)
		var dom: Variant = DataRoot.load_json(full)
		if not (dom is Dictionary) or (dom as Dictionary).is_empty():
			return {"ok": false, "errors": ["missing_domain_file:%s:%s" % [String(domain_key), full]]}
		manifest[String(domain_key)] = dom
	manifest["pack_source"] = json_path
	return register_pack(manifest)


## Discovers and registers any `*_theme.json` or `theme.json` packs under `root_dir`.
func discover_packs_in_dir(root_dir: String) -> Dictionary:
	var found := _list_matching_files(root_dir, func(fname: String) -> bool:
		return fname == "theme.json" or fname.ends_with("_theme.json")
	)
	var registered: Array[String] = []
	var failed: Array[Dictionary] = []
	for path: String in found:
		var res := load_pack_from_file(path)
		if bool(res.get("ok", false)):
			registered.append(String(res["id"]))
		else:
			failed.append({"path": path, "errors": res.get("errors", [])})
	registered.sort()
	return {
		"ok": failed.is_empty() and not registered.is_empty(),
		"discovered": found.size(),
		"registered": registered,
		"failed": failed,
	}


func validate_pack(pack: Dictionary) -> Dictionary:
	var errs: Array[String] = []
	if pack.is_empty():
		return {"ok": false, "errors": ["empty_pack"]}

	for top_key: String in ["id", "name", "format"]:
		if not pack.has(top_key) or String(pack[top_key]).strip_edges().is_empty():
			errs.append("missing_header:%s" % top_key)

	for dom: String in REQUIRED_DOMAINS:
		if not pack.has(dom) or not (pack[dom] is Dictionary) or (pack[dom] as Dictionary).is_empty():
			errs.append("missing_domain:%s" % dom)

	if not errs.is_empty():
		return {"ok": false, "errors": errs}

	# Currency / exchange-mode validation
	var cur: Dictionary = pack["currency"]
	var mode := String(cur.get("mode", ""))
	if mode.is_empty():
		errs.append("currency_missing_mode")
	var num_kind := String(cur.get("numeraire_kind", ""))
	if num_kind == "good_role":
		var nrole := String(cur.get("numeraire_role", ""))
		if not REQUIRED_GOOD_ROLES.has(nrole):
			errs.append("currency_invalid_numeraire_role:%s" % nrole)

	# Goods validation: all 8 core indices 0..7 and all 8 role tokens present
	var goods_dom: Dictionary = pack["goods"]
	var items: Array = goods_dom.get("items", [])
	if items.size() != CORE_GOOD_TOKENS.size():
		errs.append("goods_count_mismatch:%d" % items.size())
	var seen_roles: Dictionary = {}
	for i in items.size():
		var row: Dictionary = items[i]
		if int(row.get("index", -1)) != i:
			errs.append("good_index_order_mismatch:%d" % i)
		var ctok := String(row.get("core_token", ""))
		if i < CORE_GOOD_TOKENS.size() and ctok != CORE_GOOD_TOKENS[i]:
			errs.append("good_core_token_mismatch:%d:%s" % [i, ctok])
		var role := String(row.get("role", ""))
		if not role.is_empty():
			seen_roles[role] = true
		if String(row.get("name", "")).strip_edges().is_empty():
			errs.append("good_missing_name:%d" % i)
	for req_role: String in REQUIRED_GOOD_ROLES:
		if not seen_roles.has(req_role):
			errs.append("missing_good_role:%s" % req_role)

	# Structures validation: every required building role resolves to a valid blueprint
	var struct_dom: Dictionary = pack["structures"]
	var role_map: Dictionary = struct_dom.get("role_to_type", {})
	var types: Dictionary = struct_dom.get("types", {})
	for srole: String in REQUIRED_STRUCTURE_ROLES:
		if not role_map.has(srole):
			errs.append("missing_structure_role:%s" % srole)
		else:
			var tid := String(role_map[srole])
			if not types.has(tid):
				errs.append("structure_role_missing_blueprint:%s->%s" % [srole, tid])
			else:
				var bp: Dictionary = types[tid]
				if not bp.has("ops") or not (bp["ops"] is Array) or (bp["ops"] as Array).is_empty():
					errs.append("structure_missing_ops:%s" % tid)
				var lot: Variant = bp.get("lot_size", [])
				if not (lot is Array) or (lot as Array).size() != 3:
					errs.append("structure_invalid_lot_size:%s" % tid)
				else:
					var la: Array = lot
					if int(la[0]) <= 0 or int(la[1]) <= 0 or int(la[2]) <= 0:
						errs.append("structure_nonpositive_lot_size:%s" % tid)
	var anchors: Dictionary = struct_dom.get("anchor_roles", {})
	for arole: String in REQUIRED_ANCHOR_ROLES:
		if not anchors.has(arole):
			errs.append("missing_anchor_role:%s" % arole)

	# Magic / substance validation
	var magic_dom: Dictionary = pack["magic"]
	var allowed: Array = magic_dom.get("allowed_substances", [])
	var schools: Dictionary = magic_dom.get("schools", {})
	if allowed.is_empty():
		errs.append("magic_no_allowed_substances")
	for sub_v: Variant in allowed:
		var sub := normalize_substance_token(String(sub_v))
		if not schools.has(sub):
			errs.append("magic_missing_school_for_substance:%s" % sub)

	# Policies / rules validation
	var pol_dom: Dictionary = pack["policies"]
	var rule_map: Dictionary = pol_dom.get("by_core_rule", {})
	for req_rule: String in REQUIRED_CORE_RULES:
		if not rule_map.has(req_rule):
			errs.append("missing_core_rule_mapping:%s" % req_rule)

	# Palettes validation
	var pal_dom: Dictionary = pack["palettes"]
	var groups: Dictionary = pal_dom.get("groups", {})
	for req_pal: String in REQUIRED_PALETTE_ROLES:
		if not groups.has(req_pal):
			errs.append("missing_palette_role:%s" % req_pal)

	# UI skin validation via canonical UiSkin (WCAG >= 4.5:1, margins, fonts, material/frame)
	var skin_spec: Dictionary = pack["ui_skin"]
	var ui_check := UiSkin.validate_skin_spec(skin_spec)
	if not bool(ui_check.get("ok", false)):
		for uerr: Variant in (ui_check.get("errors", []) as Array):
			errs.append("ui_skin:%s" % String(uerr))

	return {"ok": errs.is_empty(), "errors": errs}


static func normalize_substance_token(tok: String) -> String:
	var s := tok.strip_edges()
	if s.begins_with("Substance."):
		return s.substr(10).to_lower()
	return s.to_lower()


static func resolve_good_by_role(pack: Dictionary, role_token: String) -> Dictionary:
	var goods_dom: Dictionary = pack.get("goods", {})
	var items: Array = goods_dom.get("items", [])
	for row_v: Variant in items:
		var row: Dictionary = row_v
		if String(row.get("role", "")) == role_token:
			return row
	return {}


static func resolve_good_by_id(pack: Dictionary, good_id: String) -> Dictionary:
	var goods_dom: Dictionary = pack.get("goods", {})
	var items: Array = goods_dom.get("items", [])
	for row_v: Variant in items:
		var row: Dictionary = row_v
		if String(row.get("id", "")) == good_id:
			return row
	return {}


static func resolve_good_by_index(pack: Dictionary, idx: int) -> Dictionary:
	var goods_dom: Dictionary = pack.get("goods", {})
	var items: Array = goods_dom.get("items", [])
	if idx < 0 or idx >= items.size():
		return {}
	return items[idx]


static func resolve_structure_for_role(pack: Dictionary, structure_role: String) -> Dictionary:
	var sdom: Dictionary = pack.get("structures", {})
	var rmap: Dictionary = sdom.get("role_to_type", {})
	var tid := String(rmap.get(structure_role, structure_role))
	var types: Dictionary = sdom.get("types", {})
	if not types.has(tid):
		return {}
	var bp: Dictionary = (types[tid] as Dictionary).duplicate(true)
	bp["id"] = tid
	return bp


static func resolve_world_term(pack: Dictionary, term_key: String, fallback: String = "") -> String:
	var wt: Dictionary = pack.get("world_terms", {})
	return String(wt.get(term_key, fallback if not fallback.is_empty() else term_key))


static func list_gd_files(dir_path: String, recursive: bool = true) -> Array[String]:
	return _list_matching_files(dir_path, func(fname: String) -> bool:
		return fname.ends_with(".gd")
	, recursive)


static func _list_matching_files(dir_path: String, pred: Callable, recursive: bool = true) -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir_path)
	if d == null:
		return out
	var files: PackedStringArray = d.get_files()
	for f: String in files:
		if bool(pred.call(f)):
			out.append(dir_path.path_join(f))
	if recursive:
		var subdirs: PackedStringArray = d.get_directories()
		for sub: String in subdirs:
			if sub.begins_with("."):
				continue
			out.append_array(_list_matching_files(dir_path.path_join(sub), pred, true))
	out.sort()
	return out


## Strict whole-word static leak audit across an explicit list of script paths.
static func lint_files_for_terms(files: Array, forbidden_terms: Array) -> Dictionary:
	var violations: Array[Dictionary] = []
	var patterns: Array[Dictionary] = _compile_term_patterns(forbidden_terms)

	for fpath_v: Variant in files:
		var fpath := String(fpath_v)
		if not FileAccess.file_exists(fpath):
			continue
		var txt := FileAccess.get_file_as_string(fpath)
		var lines := txt.split("\n")
		for li in lines.size():
			var line := lines[li]
			for pat: Dictionary in patterns:
				var rx: RegEx = pat["rx"]
				if rx.search(line) != null:
					violations.append({
						"file": fpath,
						"line": li + 1,
						"term": String(pat["term"]),
						"text": line.strip_edges(),
					})
	return {
		"ok": violations.is_empty(),
		"files_scanned": files.size(),
		"violation_count": violations.size(),
		"violations": violations,
	}


static func lint_directory_for_terms(dir_path: String, forbidden_terms: Array, recursive: bool = false) -> Dictionary:
	var files := list_gd_files(dir_path, recursive)
	return lint_files_for_terms(files, forbidden_terms)


## Check arbitrary generated text array for any forbidden setting terms (whole-word, case-insensitive).
static func lint_texts_for_terms(texts: Array, forbidden_terms: Array) -> Dictionary:
	var violations: Array[Dictionary] = []
	var patterns: Array[Dictionary] = _compile_term_patterns(forbidden_terms)

	for idx in texts.size():
		var s := String(texts[idx])
		for pat: Dictionary in patterns:
			var rx: RegEx = pat["rx"]
			if rx.search(s) != null:
				violations.append({
					"index": idx,
					"term": String(pat["term"]),
					"text": s,
				})
	return {
		"ok": violations.is_empty(),
		"texts_scanned": texts.size(),
		"violation_count": violations.size(),
		"violations": violations,
	}


## Zero-core-fork verifier: proves core scripts contain zero setting terms and zero pack imports.
static func verify_zero_core_fork(core_files: Array, forbidden_terms: Array, forbidden_imports: Array) -> Dictionary:
	var term_scan := lint_files_for_terms(core_files, forbidden_terms)
	var import_hits: Array[Dictionary] = []
	for fpath_v: Variant in core_files:
		var fpath := String(fpath_v)
		if not FileAccess.file_exists(fpath):
			continue
		var lines := FileAccess.get_file_as_string(fpath).split("\n")
		for li in lines.size():
			var line := lines[li]
			for needle_v: Variant in forbidden_imports:
				var needle := String(needle_v)
				if not needle.is_empty() and line.contains(needle):
					import_hits.append({
						"file": fpath,
						"line": li + 1,
						"needle": needle,
						"text": line.strip_edges(),
					})
	return {
		"ok": bool(term_scan["ok"]) and import_hits.is_empty(),
		"files_scanned": int(term_scan["files_scanned"]),
		"term_violations": term_scan["violations"],
		"term_violation_count": int(term_scan["violation_count"]),
		"import_violations": import_hits,
		"import_violation_count": import_hits.size(),
	}


static func _compile_term_patterns(forbidden_terms: Array) -> Array[Dictionary]:
	var patterns: Array[Dictionary] = []
	var seen: Dictionary = {}
	for term_v: Variant in forbidden_terms:
		var term := String(term_v).strip_edges().to_lower()
		if term.is_empty() or seen.has(term):
			continue
		seen[term] = true
		var rx := RegEx.new()
		rx.compile("(?i)(?:^|[^a-z0-9_])" + _escape_regex(term) + "(?:$|[^a-z0-9_])")
		patterns.append({"term": term, "rx": rx})
	return patterns


static func _escape_regex(s: String) -> String:
	var out := ""
	var special := "\\.^$*+?()[]{}|"
	for i in s.length():
		var ch := s.substr(i, 1)
		if special.find(ch) >= 0:
			out += "\\"
		out += ch
	return out
