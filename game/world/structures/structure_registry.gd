class_name StructureRegistry
extends RefCounted
## Unified 132 / 132 Canonical Structure Registry & Dispatch Facade for REALM: Living World (`RealmGDX`).
##
## Dispatches EVERY SINGLE ONE of the 132 structure types defined in `data/structures/_index.json`
## and `data/structures/types/*.json` across all 7 rollouts (M3, M4, M5, M7, M8, M9, M12) and all
## 9 native builders with 100% 1-to-1 bijection:
##   - M3  (5):  m3_hamlet        (CottageBuilder / M4CottageShell + HamletRealizer: cottage, farmstead, barn, wayside_shrine, well)
##   - M4  (13): m4               (M4StructureBuilder)
##   - M5  (15): m5               (M5StructureBuilder)
##   - M7  (16): m7               (M7StructureBuilder)
##   - M8  (23): m8_town          (M8TownStructureBuilder)
##   - M8  (22): m8_city          (M8CityStructureBuilder)
##   - M9  (2):  m9               (M9Structures)
##   - M12 (18): m12_craft_civic  (M12CraftCivicBuilder)
##   - M12 (18): m12_grand_sacred (M12GrandSacredBuilder)
##
## Features:
##   - Strictly read-only catalog loading via canonical Step 0 `DataRoot` (`_index.json` + `types/*.json`).
##   - Optional `furnish: bool = false` hook safely invoking `InteriorKitAssembler.furnish_shell(...)`
##     on compatible interior rooms with 0 floaters, 0 wall overwrites, and palette < 255.
##   - Shared-volume multi-rollout palette safety (`world.get_meta(&"m4_palette")` < 255, 0 ID collisions).
##   - Pure stateless facade: ZERO `to_dict`/`from_dict`, ZERO player singletons, ZERO raw RNG,
##     ZERO raw KEY/MOUSE checks, ZERO `var_to_bytes`.

const GROUND_PAD_DEPTH := 12

const ROLLOUT_ORDER: Array[String] = ["M3", "M4", "M5", "M7", "M8", "M9", "M12"]

const BUILDER_KEYS: Array[StringName] = [
	&"m3_hamlet",
	&"m4",
	&"m5",
	&"m7",
	&"m8_town",
	&"m8_city",
	&"m9",
	&"m12_craft_civic",
	&"m12_grand_sacred",
]

const M3_TYPES: Array[StringName] = [
	&"cottage",
	&"farmstead",
	&"barn",
	&"wayside_shrine",
	&"well",
]

const M3_LOT_SIZES := {
	&"cottage": Vector3i(124, 128, 112),
	&"farmstead": Vector3i(144, 156, 124),
	&"barn": Vector3i(128, 124, 112),
	&"wayside_shrine": Vector3i(80, 88, 80),
	&"well": Vector3i(80, 84, 80),
}

const M3_META := {
	&"cottage":        {group = &"rural", role = &"dwelling",  setting = &"both",  rollout = "M3", dark = false},
	&"farmstead":      {group = &"rural", role = &"farmstead", setting = &"rural", rollout = "M3", dark = false},
	&"barn":           {group = &"rural", role = &"farmstead", setting = &"rural", rollout = "M3", dark = false},
	&"wayside_shrine": {group = &"rural", role = &"temple",    setting = &"wild",  rollout = "M3", dark = false},
	&"well":           {group = &"rural", role = &"well",      setting = &"both",  rollout = "M3", dark = false},
}

## Building type -> furnish archetype now lives in theme data, `data/themes/<theme>/structures/furnish_archetypes.json`
## (read through ThemeData; docs/prod/theme/AUDIT.md finding 20). Use `furnish_archetypes()`.
static var _furnish_cache: Dictionary = {}       # StringName type_id -> StringName archetype
static var _furnish_cache_theme := ""
static var _furnish_lock := Mutex.new()           # furnish_archetypes() may be reached from builder worker tasks

static var _catalog_cache: Dictionary = {}        # data_dir -> Dictionary (StringName -> entry)
static var _dispatch_map: Dictionary = {}         # StringName type_id -> StringName builder_key
static var _duplicate_ownership: Array[String] = []
static var _dispatch_ready := false
static var _hamlet_pal_cache: HamletPalette = null
static var _model_memo: Dictionary = {}           # type id -> model type id (model_of), for types no builder owns
static var _model_lock := Mutex.new()


static func clear_cache() -> void:
	_catalog_cache.clear()
	_model_lock.lock()
	_model_memo.clear()
	_model_lock.unlock()
	_furnish_lock.lock()
	_furnish_cache = {}
	_furnish_cache_theme = ""
	_furnish_lock.unlock()
	_dispatch_map.clear()
	_duplicate_ownership.clear()
	_dispatch_ready = false
	_hamlet_pal_cache = null


static func _norm_id(raw: Variant) -> StringName:
	if raw == null:
		return &""
	var s := String(raw).strip_edges().to_lower()
	return StringName(s)


static func _ensure_dispatch() -> void:
	if _dispatch_ready:
		return
	_dispatch_map.clear()
	_duplicate_ownership.clear()
	var groups: Array = [
		[&"m3_hamlet", M3_TYPES],
		[&"m4", M4StructureBuilder.ALL_TYPES],
		[&"m5", M5StructureBuilder.ALL_TYPES],
		[&"m7", M7StructureBuilder.ALL_TYPES],
		[&"m8_town", M8TownStructureBuilder.ALL_TYPES],
		[&"m8_city", M8CityStructureBuilder.ALL_TYPES],
		[&"m9", M9Structures.ALL_TYPES],
		[&"m12_craft_civic", M12CraftCivicBuilder.ALL_TYPES],
		[&"m12_grand_sacred", M12GrandSacredBuilder.ALL_TYPES],
	]
	for pair: Array in groups:
		var bkey: StringName = pair[0]
		var ids: Array = pair[1]
		for raw_id: Variant in ids:
			var sn := _norm_id(raw_id)
			if sn == &"":
				continue
			if _dispatch_map.has(sn):
				_duplicate_ownership.append("%s:%s+%s" % [String(sn), String(_dispatch_map[sn]), String(bkey)])
			else:
				_dispatch_map[sn] = bkey
	_dispatch_ready = true


static func _read_json_dict(path: String) -> Dictionary:
	var layered := DataPacks.overlaid_rel(path)
	if layered != "":
		# Layered read (docs/prod/packs/DESIGN.md): a theme override or a data pack touches this file.
		var merged: Variant = DataPacks.load_json(layered)
		return merged if merged is Dictionary else {}
	if not FileAccess.file_exists(path):
		return {}
	var txt := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(txt)
	return parsed if parsed is Dictionary else {}


static func _sort_string_names(arr: Array[StringName]) -> Array[StringName]:
	arr.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return arr


# ===================================================================== Public Catalog & Introspection API

## Loads the full 132-structure catalog from `data/structures/_index.json` + all `data/structures/types/*.json`
## via canonical Step 0 `DataRoot`. Returns a Dictionary keyed by `StringName` type_id with exact metadata
## `{id, group, role, setting, rollout, dark, tall, builder_key, rooms, exterior, footprint_bays, storeys, type_def}`.
static func load_catalog(data_dir := "") -> Dictionary:
	_ensure_dispatch()
	var ddir := data_dir.strip_edges() if data_dir.strip_edges() != "" else DataRoot.dir()
	if _catalog_cache.has(ddir):
		return (_catalog_cache[ddir] as Dictionary).duplicate(true)

	var idx_path := ddir.path_join("structures/_index.json")
	var idx_json := _read_json_dict(idx_path)
	var groups_dict: Dictionary = idx_json.get("groups", {})
	var reg_arr: Array = idx_json.get("registry", [])

	# Load every `data/structures/types/<group>.json` referenced by _index.json (plus directory scan).
	var type_defs: Dictionary = {}
	var group_files: Dictionary = {}
	for gname: Variant in groups_dict.keys():
		group_files[String(gname)] = true
	var types_dir := ddir.path_join("structures/types")
	var da := DirAccess.open(types_dir)
	if da != null:
		da.list_dir_begin()
		var fname := da.get_next()
		while fname != "":
			if not da.current_is_dir() and fname.ends_with(".json"):
				group_files[fname.trim_suffix(".json")] = true
			fname = da.get_next()
		da.list_dir_end()
	if DataPacks.lists_differ(types_dir):
		# A data pack adds or removes a group file: the folder's list after every layer (DESIGN.md).
		for gname: Variant in group_files.keys():
			if not groups_dict.has(gname):
				group_files.erase(gname)
		for fname2: String in DataPacks.list_json(DataPacks.rel_of(types_dir)):
			group_files[fname2.trim_suffix(".json")] = true

	var sorted_groups: Array[String] = []
	for gk: Variant in group_files.keys():
		sorted_groups.append(String(gk))
	sorted_groups.sort()

	for gk: String in sorted_groups:
		var tjson := _read_json_dict(types_dir.path_join(gk + ".json"))
		var tarr: Variant = tjson.get("types", [])
		if tarr is Array:
			for td_v: Variant in (tarr as Array):
				if td_v is Dictionary and (td_v as Dictionary).has("id"):
					var td: Dictionary = td_v
					var tid := _norm_id(td["id"])
					if tid != &"":
						type_defs[tid] = td

	var catalog: Dictionary = {}
	for row_v: Variant in reg_arr:
		if not (row_v is Dictionary):
			continue
		var row: Dictionary = row_v
		var tid := _norm_id(row.get("id", &""))
		if tid == &"":
			continue
		var tdef: Dictionary = type_defs.get(tid, {})
		var grp := _norm_id(row.get("group", tdef.get("group", &"")))
		var rol := _norm_id(row.get("role", tdef.get("role", &"")))
		var setting := _norm_id(row.get("setting", tdef.get("setting", &"both")))
		var rollout := String(row.get("rollout", tdef.get("rollout", ""))).strip_edges().to_upper()
		var is_dark := bool(row.get("dark", tdef.get("dark", false)))
		var is_tall := bool(tdef.get("tall", false))
		var bkey: StringName = _dispatch_map.get(tid, _dispatch_map.get(_norm_id(tdef.get("model", "")), &""))
		catalog[tid] = {
			id = tid,
			group = grp,
			role = rol,
			setting = setting,
			rollout = rollout,
			dark = is_dark,
			tall = is_tall,
			builder_key = bkey,
			rooms = (tdef.get("rooms", []) as Array).duplicate(true) if tdef.get("rooms") is Array else [],
			exterior = (tdef.get("exterior", []) as Array).duplicate(true) if tdef.get("exterior") is Array else [],
			footprint_bays = (tdef.get("footprint_bays", []) as Array).duplicate(true) if tdef.get("footprint_bays") is Array else [],
			storeys = tdef.get("storeys", 1),
			type_def = tdef.duplicate(true),
		}

	_catalog_cache[ddir] = catalog
	return catalog.duplicate(true)


## Returns true if `type_id` is one of the exact 132 canonical catalog structure IDs.
static func has_type(type_id: StringName) -> bool:
	_ensure_dispatch()
	var sn := _norm_id(type_id)
	return sn != &"" and _dispatch_map.has(sn)


## Lists structure type IDs in deterministic sorted order, optionally filtered by rollout (e.g. "M8")
## and/or group (e.g. "rural", "seat", "dark").
static func list_types(filter_rollout := "", filter_group := "") -> Array[StringName]:
	var cat := load_catalog()
	var want_r := filter_rollout.strip_edges().to_upper()
	var want_g := filter_group.strip_edges().to_lower()
	var out: Array[StringName] = []
	for tid: StringName in cat:
		var entry: Dictionary = cat[tid]
		if want_r != "" and String(entry.rollout).to_upper() != want_r:
			continue
		if want_g != "" and String(entry.group).to_lower() != want_g:
			continue
		out.append(tid)
	return _sort_string_names(out)


## Returns the owning native builder key for `type_id`, or `&""` if unknown. A type with no builder of its own (a
## data pack's) is raised by the builder of its `model` (model_of).
static func builder_for(type_id: StringName) -> StringName:
	_ensure_dispatch()
	var sn := _norm_id(type_id)
	if _dispatch_map.has(sn):
		return _dispatch_map[sn]
	return _dispatch_map.get(model_of(sn), &"")


## The type a structure is built as: itself when a native builder owns it; otherwise the `model` its registry row
## names (data/structures/types/*.json), when a native builder owns that one. So a data pack adds a building type
## with no code: its own id, role, tags and words, raised as an existing model. `&""`-safe; unknown ids map to
## themselves.
static func model_of(type_id: StringName) -> StringName:
	_ensure_dispatch()
	var sn := _norm_id(type_id)
	if sn == &"" or _dispatch_map.has(sn):
		return sn
	_model_lock.lock()
	var hit: Variant = _model_memo.get(sn)
	_model_lock.unlock()
	if hit is StringName:
		return hit
	var entry: Dictionary = load_catalog().get(sn, {})
	var m := _norm_id((entry.get("type_def", {}) as Dictionary).get("model", ""))
	var out := m if m != &"" and _dispatch_map.has(m) else sn
	_model_lock.lock()
	_model_memo[sn] = out
	_model_lock.unlock()
	return out


## Returns the canonical lot size (in voxels) for `type_id` under cardinal `facing`.
static func lot_size_for(type_id: StringName, facing: Vector3i = Vector3i(0, 0, 1)) -> Vector3i:
	var sn := model_of(_norm_id(type_id))
	var bkey := builder_for(sn)
	if bkey == &"":
		return Vector3i.ZERO
	var canon := Vector3i(128, 136, 120)
	match bkey:
		&"m3_hamlet":        canon = M3_LOT_SIZES.get(sn, canon)
		&"m4":               canon = M4StructureBuilder.LOT_SIZES.get(sn, canon)
		&"m5":               canon = M5StructureBuilder.LOT_SIZES.get(sn, canon)
		&"m7":               canon = M7StructureBuilder.LOT_SIZES.get(sn, canon)
		&"m8_town":          canon = M8TownStructureBuilder.LOT_SIZES.get(sn, canon)
		&"m8_city":          canon = M8CityStructureBuilder.LOT_SIZES.get(sn, canon)
		&"m9":               canon = M9Structures.LOT_SIZES.get(sn, canon)
		&"m12_craft_civic":  canon = M12CraftCivicBuilder.LOT_SIZES.get(sn, canon)
		&"m12_grand_sacred": canon = M12GrandSacredBuilder.LOT_SIZES.get(sn, canon)
	var qf := _quantize_facing(facing)
	if qf.x != 0:
		return Vector3i(canon.z, canon.y, canon.x)
	return canon


## Verifies exact 1-to-1 bijection between `data/structures/_index.json`, `data/structures/types/*.json`,
## and all 9 native builders (`132/132` implemented, `0` missing, `0` orphans, `0` duplicate ownerships,
## exact `dark:true` parity).
static func verify_catalog_coverage(data_dir := "") -> Dictionary:
	_ensure_dispatch()
	var ddir := data_dir.strip_edges() if data_dir.strip_edges() != "" else DataRoot.dir()
	var catalog := load_catalog(ddir)

	var types_dir := ddir.path_join("structures/types")
	var types_json_map: Dictionary = {}
	var da := DirAccess.open(types_dir)
	if da != null:
		da.list_dir_begin()
		var fname := da.get_next()
		while fname != "":
			if not da.current_is_dir() and fname.ends_with(".json"):
				var tj := _read_json_dict(types_dir.path_join(fname))
				var tarr: Variant = tj.get("types", [])
				if tarr is Array:
					for td_v: Variant in (tarr as Array):
						if td_v is Dictionary and (td_v as Dictionary).has("id"):
							var tid := _norm_id((td_v as Dictionary)["id"])
							if tid != &"":
								types_json_map[tid] = td_v
			fname = da.get_next()
		da.list_dir_end()

	var missing: Array[StringName] = []
	var orphans: Array[StringName] = []
	var by_rollout: Dictionary = {}
	var by_builder: Dictionary = {}
	var by_group: Dictionary = {}
	var dark_catalog: Array[StringName] = []
	var types_json_mismatch: Array[String] = []

	for r: String in ROLLOUT_ORDER:
		by_rollout[r] = 0
	for bk: StringName in BUILDER_KEYS:
		by_builder[bk] = 0

	for tid: StringName in catalog:
		var entry: Dictionary = catalog[tid]
		var r: String = String(entry.rollout)
		by_rollout[r] = int(by_rollout.get(r, 0)) + 1
		var g: String = String(entry.group)
		by_group[g] = int(by_group.get(g, 0)) + 1
		if bool(entry.dark):
			dark_catalog.append(tid)
		if not _dispatch_map.has(tid):
			missing.append(tid)
		if not types_json_map.has(tid):
			types_json_mismatch.append("missing_in_types_json:%s" % String(tid))
		else:
			var td: Dictionary = types_json_map[tid]
			if _norm_id(td.get("group", &"")) != entry.group:
				types_json_mismatch.append("group_mismatch:%s" % String(tid))
			if String(td.get("rollout", "")).strip_edges().to_upper() != r:
				types_json_mismatch.append("rollout_mismatch:%s" % String(tid))
			if bool(td.get("dark", false)) != bool(entry.dark):
				types_json_mismatch.append("dark_mismatch:%s" % String(tid))

	for tid: StringName in _dispatch_map:
		var bk: StringName = _dispatch_map[tid]
		by_builder[bk] = int(by_builder.get(bk, 0)) + 1
		if not catalog.has(tid):
			orphans.append(tid)

	for tid: StringName in types_json_map:
		if not catalog.has(tid):
			types_json_mismatch.append("extra_in_types_json:%s" % String(tid))

	# Gather implemented dark types directly from owning builders' DARK_TYPES tables!
	var dark_impl_set: Dictionary = {}
	for dt: StringName in M5StructureBuilder.DARK_TYPES:
		dark_impl_set[_norm_id(dt)] = true
	for dt: StringName in M7StructureBuilder.DARK_TYPES:
		dark_impl_set[_norm_id(dt)] = true
	for dt: StringName in M8CityStructureBuilder.DARK_TYPES:
		dark_impl_set[_norm_id(dt)] = true
	for dt: StringName in M12GrandSacredBuilder.DARK_TYPES:
		dark_impl_set[_norm_id(dt)] = true

	var dark_implemented: Array[StringName] = []
	for dt: StringName in dark_impl_set:
		dark_implemented.append(dt)
	_sort_string_names(dark_catalog)
	_sort_string_names(dark_implemented)
	_sort_string_names(missing)
	_sort_string_names(orphans)

	var dark_mismatch: Array[String] = []
	for dt: StringName in dark_catalog:
		if not dark_impl_set.has(dt):
			dark_mismatch.append("missing_dark_impl:%s" % String(dt))
	for dt: StringName in dark_implemented:
		if not catalog.has(dt) or not bool((catalog[dt] as Dictionary).dark):
			dark_mismatch.append("unexpected_dark_impl:%s" % String(dt))

	var ok := (
		catalog.size() == 132
		and types_json_map.size() == 132
		and _dispatch_map.size() == 132
		and missing.is_empty()
		and orphans.is_empty()
		and _duplicate_ownership.is_empty()
		and dark_mismatch.is_empty()
		and types_json_mismatch.is_empty()
	)
	return {
		ok = ok,
		catalog_count = catalog.size(),
		types_json_count = types_json_map.size(),
		implemented_count = _dispatch_map.size(),
		missing = missing,
		orphans = orphans,
		duplicates = _duplicate_ownership.duplicate(),
		by_rollout = by_rollout,
		by_builder = by_builder,
		by_group = by_group,
		dark_catalog = dark_catalog,
		dark_implemented = dark_implemented,
		dark_count = dark_catalog.size(),
		dark_mismatch = dark_mismatch,
		types_json_mismatch = types_json_mismatch,
	}


# ===================================================================== Canonical Plan & Build Dispatch

## Generates a pure, deterministic structure plan via the exact owning builder for `type_id`.
## Returns `{}` if `type_id` is not in the canonical 132-structure catalog.
static func plan_for(type_id: StringName, spec: Dictionary = {}) -> Variant:
	var reg_id := _norm_id(type_id)
	var sn := model_of(reg_id)
	var bkey := builder_for(sn)
	if bkey == &"":
		return {}

	var b: Dictionary = spec.duplicate(true)
	b["type"] = sn
	var ctx: Dictionary = {}
	if spec.has("ctx") and spec["ctx"] is Dictionary:
		ctx = (spec["ctx"] as Dictionary).duplicate(true)
	for ck: String in ["biome", "culture", "culture_map", "variant", "wealth", "wealth_tier",
			"condition", "facing", "gore_level", "lot_size", "magic_law", "data_dir", "prices"]:
		if spec.has(ck) and not ctx.has(ck):
			ctx[ck] = spec[ck]

	var plan: Dictionary = {}
	match bkey:
		&"m3_hamlet":
			plan = _plan_m3(sn, b, ctx)
		&"m4":
			plan = M4StructureBuilder.plan_for(b, ctx)
		&"m5":
			plan = M5StructureBuilder.plan_for(b, ctx)
		&"m7":
			plan = M7StructureBuilder.plan_for(b, ctx)
		&"m8_town":
			plan = M8TownStructureBuilder.plan_for(b, ctx)
		&"m8_city":
			plan = M8CityStructureBuilder.plan_for(b, ctx)
		&"m9":
			plan = M9Structures.plan_for(b, ctx)
		&"m12_craft_civic":
			plan = M12CraftCivicBuilder.plan_for(b, ctx)
		&"m12_grand_sacred":
			plan = M12GrandSacredBuilder.plan_for(b, ctx)

	var cat := load_catalog(str(ctx.get("data_dir", "")))
	var entry: Dictionary = cat.get(reg_id, {})
	plan["registry_type_id"] = reg_id
	if reg_id != sn:
		plan["model_type_id"] = sn
	plan["builder_key"] = bkey
	plan["rollout"] = String(entry.get("rollout", ""))
	if not plan.has("group"):
		plan["group"] = entry.get("group", &"")
	if not plan.has("dark"):
		plan["dark"] = bool(entry.get("dark", false))
	return plan


## Builds ANY of the 132 structure types into `world` via its exact owning native builder.
## Returns standardized `{ok, type_id, builder_key, rollout, group, dark, voxel_count, lot_size,
## anchors, hash_hex, furnished, ...}`.
## When `furnish == true` on compatible room interiors, safely invokes `InteriorKitAssembler.furnish_shell(...)`
## with 0 floaters, 0 wall overwrites, and palette < 255.
static func build(type_id: StringName, spec: Dictionary, world: VoxelVolume, pal: VoxelPalette = null,
		seed: int = 1, furnish: bool = false) -> Dictionary:
	var sn := _norm_id(type_id)
	var bkey := builder_for(sn)
	if bkey == &"":
		return _error_result(sn, &"unknown_structure_type")
	if world == null:
		return _error_result(sn, &"null_volume", bkey)
	var vsz := world.get_size()
	if vsz.x <= 0 or vsz.y <= 0 or vsz.z <= 0:
		return _error_result(sn, &"empty_volume", bkey)

	var eff_spec: Dictionary = spec.duplicate(true)
	if not eff_spec.has("seed") and not eff_spec.has("plan_seed"):
		eff_spec["seed"] = seed

	var plan_v: Variant = plan_for(sn, eff_spec)
	if not (plan_v is Dictionary) or (plan_v as Dictionary).is_empty():
		return _error_result(sn, &"plan_failed", bkey)
	var plan: Dictionary = plan_v

	# Respect a pre-bound lean caller palette only when world has no m4_palette yet.
	if pal != null and not world.has_meta(&"m4_palette"):
		var pe: Array = pal.get("_entries")
		if pe.size() > 1 and pe.size() <= 225 and pal.groups.has(&"ashlar"):
			var seed_pal := pal.clone_with_same_ids()
			seed_pal.apply_to(world)
			world.set_meta(&"m4_palette", seed_pal)
			world.set_meta(&"m4_water_biome", plan.get("biome", &"temperate_meadow"))

	var lot_sz: Vector3i = plan.get("lot_size", lot_size_for(sn))
	var origin: Vector3i = _resolve_origin(eff_spec, vsz, lot_sz)

	var raw_res: Dictionary = {}
	var did_furnish := false
	var furnish_res: Dictionary = {}

	match bkey:
		&"m3_hamlet":
			var m3_out := _build_m3(sn, plan, eff_spec, world, origin, furnish)
			raw_res = m3_out.res
			did_furnish = bool(m3_out.furnished)
			furnish_res = m3_out.furnish_result
		&"m4":
			raw_res = M4StructureBuilder.build(plan, world, origin)
		&"m5":
			raw_res = M5StructureBuilder.build(plan, world, origin)
		&"m7":
			raw_res = M7StructureBuilder.build(plan, world, origin)
		&"m8_town":
			raw_res = M8TownStructureBuilder.build(plan, world, origin)
		&"m8_city":
			raw_res = M8CityStructureBuilder.build(plan, world, origin)
		&"m9":
			raw_res = M9Structures.build(plan, world, origin)
		&"m12_craft_civic":
			raw_res = M12CraftCivicBuilder.build(plan, world, origin)
		&"m12_grand_sacred":
			raw_res = M12GrandSacredBuilder.build(plan, world, origin)

	if raw_res.is_empty():
		return _error_result(sn, &"build_failed", bkey)

	var active_pal: VoxelPalette = world.get_meta(&"m4_palette", null) as VoxelPalette
	if active_pal == null:
		active_pal = raw_res.get("palette", pal) as VoxelPalette

	# Optional furnishing hook for non-M3 compatible ground-floor room interiors.
	if furnish and not did_furnish and bkey != &"m3_hamlet" and active_pal != null:
		var hooked := _try_furnish_existing_result(sn, plan, eff_spec, raw_res, world, active_pal)
		if bool(hooked.furnished):
			did_furnish = true
			furnish_res = hooked.furnish_result

	# Synchronize caller's passed VoxelPalette instance so pal._entries / pal.groups match world's live palette.
	if pal != null and active_pal != null and pal != active_pal:
		_sync_palette(pal, active_pal)

	var actual_lot: Vector3i = raw_res.get("lot_size", lot_sz)
	var actual_origin: Vector3i = raw_res.get("lot_origin", origin)
	var scan := _scan_lot_voxels_and_hash(world, actual_origin, actual_lot)
	var pal_count := (active_pal.get("_entries") as Array).size() if active_pal != null else 0

	var cat := load_catalog(str(plan.get("data_dir", "")))
	var entry: Dictionary = cat.get(sn, {})
	var merged_lights: Array = (raw_res.get("lights", []) as Array).duplicate(true)
	if did_furnish and furnish_res.has("lights"):
		for fl: Variant in (furnish_res.lights as Array):
			merged_lights.append(fl)

	var merged_slots: Dictionary = (raw_res.get("room_slots", {}) as Dictionary).duplicate(true)
	if did_furnish and furnish_res.has("room_slots"):
		var fs: Dictionary = furnish_res.room_slots
		for sk: Variant in fs:
			if not merged_slots.has(sk):
				merged_slots[sk] = []
			(merged_slots[sk] as Array).append_array(fs[sk] as Array)

	return {
		ok = int(scan.voxel_count) > 0,
		type_id = sn,
		builder_key = bkey,
		rollout = String(entry.get("rollout", plan.get("rollout", ""))),
		group = entry.get("group", plan.get("group", &"")),
		role = entry.get("role", raw_res.get("role", &"")),
		dark = bool(entry.get("dark", plan.get("dark", false))),
		biome = plan.get("biome", raw_res.get("biome", &"temperate_meadow")),
		seed = int(plan.get("seed", seed)),
		voxel_count = int(scan.voxel_count),
		lot_origin = actual_origin,
		lot_size = actual_lot,
		footprint = raw_res.get("footprint", Rect2i(actual_origin.x, actual_origin.z, actual_lot.x, actual_lot.z)),
		bounds = raw_res.get("bounds", AABB(
			Vector3(actual_origin.x, actual_origin.y - GROUND_PAD_DEPTH, actual_origin.z),
			Vector3(actual_lot.x, actual_lot.y + GROUND_PAD_DEPTH, actual_lot.z)
		)),
		door_world_pos = raw_res.get("door_world_pos", actual_origin + Vector3i(actual_lot.x / 2, 0, actual_lot.z - 1)),
		door_facing = raw_res.get("door_facing", _quantize_facing(plan.get("facing", Vector3i(0, 0, 1)))),
		floors = raw_res.get("floors", []),
		stair_links = raw_res.get("stair_links", []),
		room_slots = merged_slots,
		anchors = raw_res.get("anchors", {}),
		lights = merged_lights,
		palette = active_pal,
		palette_count = pal_count,
		hash_hex = String(scan.hash_hex),
		builder_hash = String(raw_res.get("hash", "")),
		furnished = did_furnish,
		furnish_result = furnish_res,
	}


# ===================================================================== M3 Hamlet Structures Adapter (5 Types)

static func _plan_m3(stype: StringName, b: Dictionary, ctx: Dictionary) -> Dictionary:
	var raw_biome: Variant = ctx.get("biome", b.get("biome", &"temperate_meadow"))
	var biome := _norm_id(raw_biome)
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = &"temperate_meadow"
	var raw_culture: Variant = ctx.get("culture", b.get("culture", b.get("style_culture", null)))
	var cmap: Dictionary = ctx.get("culture_map", {})
	var culture := M4BiomeData.resolve_culture_id(raw_culture, biome, cmap)
	var data_dir := str(ctx.get("data_dir", b.get("data_dir", "")))
	var b_seed: int = int(b.get("seed", b.get("plan_seed", ctx.get("seed", 101))))

	var raw_wealth: Variant = b.get("wealth", ctx.get("wealth", &"common"))
	var wealth := _norm_id(raw_wealth)
	if not (wealth in [&"poor", &"common", &"wealthy"]):
		var wt := int(ctx.get("wealth_tier", 1))
		wealth = &"poor" if wt <= 0 else (&"wealthy" if wt >= 2 else &"common")

	var condition := clampi(int(b.get("condition", ctx.get("condition", 100))), 0, 100)
	var facing := _quantize_facing(b.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = M3_LOT_SIZES.get(stype, Vector3i(124, 128, 112))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var lot_sz := rot_lot
	var custom_lot: Variant = b.get("lot_size", ctx.get("lot_size", null))
	if custom_lot is Vector3i:
		var cl: Vector3i = custom_lot
		if cl.x > 0 and cl.y > 0 and cl.z > 0:
			lot_sz = cl
	var meta: Dictionary = M3_META.get(stype, M3_META[&"cottage"])
	return {
		version = 2,
		id = int(b.get("id", 0)),
		type = stype,
		group = meta.group,
		role = meta.role,
		setting = meta.setting,
		rollout = "M3",
		dark = false,
		biome = biome,
		culture = culture,
		variant = _norm_id(b.get("variant", ctx.get("variant", &"standard"))),
		seed = b_seed,
		wealth = wealth,
		condition = condition,
		facing = facing,
		lot_size = lot_sz,
		canon_lot_size = canon_lot,
		ground_pad_depth = GROUND_PAD_DEPTH,
		data_dir = data_dir,
	}


static func _build_m3(stype: StringName, plan: Dictionary, spec: Dictionary,
		world: VoxelVolume, origin: Vector3i, furnish: bool) -> Dictionary:
	var biome: StringName = plan.get("biome", &"temperate_meadow")
	var culture: Variant = plan.get("culture", &"")
	var data_dir := str(plan.get("data_dir", ""))
	var prof := M4BiomeData.profile(biome, culture, data_dir)

	var bound := M4BiomeData.bind_palette_to_volume(world, prof)
	var active_pal: VoxelPalette = bound.palette
	prof.palette = active_pal
	prof.materials = bound.materials

	var facing := _quantize_facing(plan.get("facing", Vector3i(0, 0, 1)))
	var canon_lot: Vector3i = M3_LOT_SIZES.get(stype, Vector3i(124, 128, 112))
	var default_rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var dest_lot: Vector3i = plan.get("lot_size", default_rot_lot)

	# Clear destination lot above-ground air cleanly before building.
	var vsz := world.get_size()
	var cx0 := clampi(origin.x, 0, vsz.x - 1)
	var cy0 := clampi(origin.y, 0, vsz.y - 1)
	var cz0 := clampi(origin.z, 0, vsz.z - 1)
	var cx1 := clampi(origin.x + dest_lot.x - 1, 0, vsz.x - 1)
	var cy1 := clampi(origin.y + dest_lot.y - 1, 0, vsz.y - 1)
	var cz1 := clampi(origin.z + dest_lot.z - 1, 0, vsz.z - 1)
	if cx0 <= cx1 and cy0 <= cy1 and cz0 <= cz1:
		world.fill_box(Vector3i(cx0, cy0, cz0), Vector3i(cx1, cy1, cz1), 0)

	var need_stage := (facing != Vector3i(0, 0, 1)) \
		or dest_lot.x < canon_lot.x or dest_lot.y < canon_lot.y or dest_lot.z < canon_lot.z

	if not need_stage:
		return _build_m3_canonical(stype, plan, spec, prof, active_pal, world, origin, canon_lot, furnish)

	var pad := 12
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 8, canon_lot.z + pad * 2))
	active_pal.apply_to(stage_vol)
	var staged := _build_m3_canonical(stype, plan, spec, prof, active_pal, stage_vol, s_origin, canon_lot, furnish)
	var xform_res := _blit_and_transform_m3(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, staged.res)
	return {
		res = xform_res,
		furnished = staged.furnished,
		furnish_result = staged.furnish_result,
	}


static func _build_m3_canonical(stype: StringName, plan: Dictionary, spec: Dictionary,
		prof: Dictionary, active_pal: VoxelPalette, vol: VoxelVolume, origin: Vector3i,
		lot: Vector3i, furnish: bool) -> Dictionary:
	var st := M4StructureBuilder._BuildState.new(vol, active_pal, prof, plan, origin, lot)
	st.fill_ground_pad()
	var shell_info: Dictionary = {}
	var did_furnish := false
	var furnish_res: Dictionary = {}

	match stype:
		&"cottage":
			shell_info = _build_m3_cottage(st, plan)
		&"farmstead":
			shell_info = _build_m3_farmstead(st, plan)
		&"barn":
			_build_m3_barn(st, plan)
		&"wayside_shrine":
			_build_m3_hamlet_kit(st, &"wayside_shrine", plan, active_pal)
		&"well":
			_build_m3_hamlet_kit(st, &"well", plan, active_pal)

	if furnish and not shell_info.is_empty():
		var f_spec := _build_furnish_spec(stype, plan, spec)
		furnish_res = InteriorKitAssembler.furnish_shell(vol, active_pal, shell_info, f_spec)
		did_furnish = int(furnish_res.get("prop_count", 0)) > 0

	var res := st.finalize()
	return {
		res = res,
		furnished = did_furnish,
		furnish_result = furnish_res,
	}


static func _pick_pal_group(pal: VoxelPalette, mats: Dictionary, role: StringName, fallbacks: Array) -> StringName:
	if mats.has(role):
		var mg: StringName = mats[role]
		if pal.groups.has(mg):
			return mg
	for fb: Variant in fallbacks:
		var sn := StringName(fb)
		if pal.groups.has(sn):
			return sn
	return &"stone"


static func _build_m3_cottage(st: M4StructureBuilder._BuildState, _plan: Dictionary) -> Dictionary:
	var bx := 5
	var bz := 3
	var facade := {
		south = ["brace_l", "window", "door", "window", "brace_r"],
		north = ["brace_l", "window", "plain", "window", "brace_r"],
		west = ["brace_l", "plain", "brace_r"],
		east = ["brace_l", "window", "brace_r"],
	}
	var ox := (st.lot.x - (bx * 16 + 1)) / 2
	var oz := 18
	var bp := st.make_cottage_plan(bx, bz, 1.0, facade, {
		plate = 48,
		chimney = {side = &"west", breast_half = 5, breast_depth = 6, stack_half = 3, stack_depth = 4, shoulder = 18, above_apex = 8},
		entrance = {steps = true, steps_depth = 12, lamp = true, lamp_side = 1},
		porch = {style = &"gabled"},
		flower_boxes = true,
	})
	var cb := st.build_cottage_shell(bp, Vector3i(ox, 0, oz))
	var g_y := cb.y0 + 7
	var door_pos := Vector3i((cb.x0 + cb.x1) / 2, g_y, cb.z1 + 1)
	if cb.anchors.has(&"doors") and not (cb.anchors[&"doors"] as Array).is_empty():
		door_pos = Vector3i((cb.anchors[&"doors"][0] as Dictionary).at)
	st.door_world_pos = door_pos
	st.door_facing = Vector3i(0, 0, 1)
	st.paint_path(ox + 30, oz + bz * 16 + 10, ox + 52, st.lot.z - 1)
	var i_rect := Rect2i(cb.x0 + 1, cb.z0 + 1, cb.x1 - cb.x0 - 1, cb.z1 - cb.z0 - 1)
	st.floors.append({id = &"ground", name = &"hearth_room", y = g_y, rect = i_rect, rooms = [&"hearth_room"]})
	st.anchors[&"front_door"] = door_pos
	st.anchors[&"hearth_center"] = Vector3i(cb.x0 + 6, g_y, (cb.z0 + cb.z1) / 2)
	# Seed a small rustic front-yard stone border on west/east of the cobble path (grounded on y=0).
	var stone_g := _pick_pal_group(st.pal, st.mats, &"plinth", [&"cobble", &"ashlar", &"stone"])
	for lz in range(oz + bz * 16 + 16, st.lot.z - 4, 5):
		for lx: int in [ox + 28, ox + 54]:
			var p := st.wp(lx, 0, lz)
			if st.in_lot(p) and st.vol.get_voxel(p.x, p.y, p.z) == 0:
				st.put_g(lx, 0, lz, stone_g)
	return {
		interior_rect = i_rect,
		floor_y = g_y,
		ceiling_y = cb.wall_top - 1,
		door_pos = door_pos,
		door_facing = Vector3i(0, 0, 1),
		materials = st.prof.materials,
		is_underground = bool(st.prof.is_underground),
		cutaway = false,
	}


static func _build_m3_farmstead(st: M4StructureBuilder._BuildState, _plan: Dictionary) -> Dictionary:
	var bx := 5
	var bz := 3
	var facade := {
		south = ["brace_l", "door", "window", "window", "brace_r"],
		north = ["brace_l", "window", "plain", "window", "brace_r"],
		west = ["brace_l", "plain", "brace_r"],
		east = ["brace_l", "window", "brace_r"],
	}
	var ox := 14
	var oz := 18
	var bp := st.make_cottage_plan(bx, bz, 2.0, facade, {
		plate = 44,
		upper_h = 34,
		dormers = [],
		chimney = {side = &"west", breast_half = 5, breast_depth = 6, stack_half = 3, stack_depth = 4, shoulder = 18, above_apex = 8},
		entrance = {steps = true, steps_depth = 12, lamp = true, lamp_side = 1},
		porch = {style = &"hood"},
		flower_boxes = true,
	})
	var cb := st.build_cottage_shell(bp, Vector3i(ox, 0, oz))
	var g_y := cb.y0 + 7
	var door_pos := Vector3i(cb.x0 + 24, g_y, cb.z1 + 1)
	if cb.anchors.has(&"doors") and not (cb.anchors[&"doors"] as Array).is_empty():
		door_pos = Vector3i((cb.anchors[&"doors"][0] as Dictionary).at)
	st.door_world_pos = door_pos
	st.door_facing = Vector3i(0, 0, 1)
	st.paint_path(ox + 14, oz + bz * 16 + 10, ox + 36, st.lot.z - 1)

	# Grounded east timber woodshed / farmstead lean-to bay (100% 6-connected to ground & gable wall).
	var sx0 := ox + bx * 16 + 2
	var sx1 := mini(st.lot.x - 8, sx0 + 26)
	var sz0 := oz + 8
	var sz1 := oz + bz * 16 - 4
	var timber_g := _pick_pal_group(st.pal, st.mats, &"timber", [&"oak", &"wood"])
	var plank_g := _pick_pal_group(st.pal, st.mats, &"plank", [&"plank", &"wood"])
	var roof_g := _pick_pal_group(st.pal, st.mats, &"roof", [&"shingle", &"straw", &"thatch", &"slate"])
	var hay_g := _pick_pal_group(st.pal, st.mats, &"hay", [&"straw", &"thatch", &"ochre"])
	if sx1 - sx0 >= 12:
		# Corner & intermediate timber posts reaching solidly up into the sloped roof deck
		for px: int in [sx0 + 1, sx1 - 1]:
			var drop_p := int((px - sx0) * 8 / maxi(1, sx1 - sx0 + 2))
			var top_p := 28 - drop_p
			for pz: int in [sz0, (sz0 + sz1) / 2, sz1]:
				st.fill_box_g(Vector3i(px, 0, pz), Vector3i(px + 1, top_p, pz + 1), timber_g)
		# Back north wall plank screen
		st.fill_box_g(Vector3i(sx0 + 1, 0, sz0), Vector3i(sx1, 20, sz0 + 1), plank_g)
		# Sloped timber lean-to roof (2 vox thick for strict 6-connectivity)
		for lx in range(sx0, sx1 + 3):
			var drop := int((lx - sx0) * 8 / maxi(1, sx1 - sx0 + 2))
			var ry := 28 - drop
			for lz in range(sz0 - 1, sz1 + 3):
				st.put_g(lx, ry, lz, roof_g)
				st.put_g(lx, ry - 1, lz, timber_g)
		# Stacked hay bales under the lean-to shelter
		st.fill_box_g(Vector3i(sx0 + 4, 0, sz0 + 4), Vector3i(sx0 + 14, 9, sz0 + 14), hay_g)
		st.fill_box_g(Vector3i(sx0 + 6, 10, sz0 + 5), Vector3i(sx0 + 12, 16, sz0 + 12), hay_g)

	# Grounded rustic split-rail farmyard fence along south-east yard edge.
	var fz := st.lot.z - 8
	var fx_end := st.lot.x - 10
	for fx in range(ox + 44, fx_end + 1, 12):
		st.fill_box_g(Vector3i(fx, 0, fz), Vector3i(fx + 1, 13, fz + 1), timber_g)
	st.fill_box_g(Vector3i(fx_end, 0, fz), Vector3i(fx_end + 1, 13, fz + 1), timber_g)
	for lx in range(ox + 44, fx_end + 1):
		st.put_g(lx, 5, fz, plank_g)
		st.put_g(lx, 10, fz, plank_g)
	# Stacked timber farm crates beside fence
	st.fill_box_g(Vector3i(ox + 50, 0, fz - 12), Vector3i(ox + 58, 8, fz - 4), plank_g)
	st.fill_box_g(Vector3i(ox + 61, 0, fz - 10), Vector3i(ox + 68, 6, fz - 3), plank_g)

	var i_rect := Rect2i(cb.x0 + 1, cb.z0 + 1, cb.x1 - cb.x0 - 1, cb.z1 - cb.z0 - 1)
	st.floors.append({id = &"ground", name = &"hearth_room", y = g_y, rect = i_rect, rooms = [&"hearth_room"]})
	st.anchors[&"front_door"] = door_pos
	st.anchors[&"woodshed"] = st.wp((sx0 + sx1) / 2, 0, (sz0 + sz1) / 2)
	return {
		interior_rect = i_rect,
		floor_y = g_y,
		ceiling_y = cb.y0 + bp.plate - 1,
		door_pos = door_pos,
		door_facing = Vector3i(0, 0, 1),
		materials = st.prof.materials,
		is_underground = bool(st.prof.is_underground),
		cutaway = false,
	}


static func _build_m3_barn(st: M4StructureBuilder._BuildState, _plan: Dictionary) -> void:
	var bx := 5
	var bz := 3
	var facade := {
		south = ["brace_l", "vent_slit", "loading_door", "vent_slit", "brace_r"],
		north = ["brace_l", "vent_slit", "plain", "vent_slit", "brace_r"],
		west = ["brace_l", "vent_slit", "brace_r"],
		east = ["brace_l", "vent_slit", "brace_r"],
	}
	var ox := (st.lot.x - (bx * 16 + 1)) / 2
	var oz := 18
	var bp := st.make_cottage_plan(bx, bz, 1.0, facade, {
		plate = 48,
		pitch = 1.12,
		chimney = {side = &""},
		gable_window = {west = false, east = false, lo = 16, width = 10},
		entrance = {steps = true, steps_depth = 8, lamp = false, lamp_side = 1},
		flower_boxes = false,
		materials_override = {plaster = &"plank", door = &"wood"},
	})
	var cb := st.build_cottage_shell(bp, Vector3i(ox, 0, oz), &"plank")
	var g_y := cb.y0 + 7
	var lg_y := g_y - st.origin.y
	var lbx0 := cb.x0 - st.origin.x
	var lbx1 := cb.x1 - st.origin.x
	var lbz0 := cb.z0 - st.origin.z
	var door_pos := Vector3i((cb.x0 + cb.x1) / 2, g_y, cb.z1 + 1)
	st.door_world_pos = door_pos
	st.door_facing = Vector3i(0, 0, 1)
	st.paint_path(ox + 28, oz + bz * 16 + 6, ox + 54, st.lot.z - 1)

	# Grounded interior hay stacks & canvas grain sacks (0 floaters!).
	var hay_g := _pick_pal_group(st.pal, st.mats, &"hay", [&"straw", &"thatch", &"ochre"])
	var sack_g := _pick_pal_group(st.pal, st.mats, &"canvas", [&"linen", &"plast", &"sand"])
	var timber_g := _pick_pal_group(st.pal, st.mats, &"timber", [&"oak", &"wood"])
	# West bay hay stack
	st.fill_box_g(Vector3i(lbx0 + 3, lg_y, lbz0 + 3), Vector3i(lbx0 + 22, lg_y + 13, lbz0 + 18), hay_g)
	st.fill_box_g(Vector3i(lbx0 + 5, lg_y + 14, lbz0 + 5), Vector3i(lbx0 + 19, lg_y + 20, lbz0 + 15), hay_g)
	# East bay hay stack + timber stall partition
	st.fill_box_g(Vector3i(lbx1 - 22, lg_y, lbz0 + 3), Vector3i(lbx1 - 3, lg_y + 12, lbz0 + 17), hay_g)
	st.fill_box_g(Vector3i(lbx1 - 24, lg_y, lbz0 + 2), Vector3i(lbx1 - 23, lg_y + 18, lbz0 + 22), timber_g)
	# Grain sacks along north wall
	for k in 3:
		var sx := lbx0 + 28 + k * 8
		st.fill_box_g(Vector3i(sx, lg_y, lbz0 + 4), Vector3i(sx + 5, lg_y + 7, lbz0 + 9), sack_g)

	var i_rect := Rect2i(cb.x0 + 1, cb.z0 + 1, cb.x1 - cb.x0 - 1, cb.z1 - cb.z0 - 1)
	st.floors.append({id = &"ground", name = &"barn_floor", y = g_y, rect = i_rect, rooms = [&"barn_floor"]})
	st.anchors[&"front_door"] = door_pos
	st.anchors[&"hay_store"] = Vector3i(cb.x0 + 12, g_y, cb.z0 + 10)


static func _build_m3_hamlet_kit(st: M4StructureBuilder._BuildState, stype: StringName,
		plan: Dictionary, active_pal: VoxelPalette) -> void:
	if _hamlet_pal_cache == null:
		_hamlet_pal_cache = HamletPalette.new()
	var m3_pal: HamletPalette = _hamlet_pal_cache
	var realizer := HamletRealizer.new(m3_pal)
	var bp := BuildingPlan.new()
	bp.type = stype
	bp.seed = int(plan.get("seed", 1))
	bp.culture = plan.get("culture", &"hearthfolk")
	bp.kit = m3_pal._kit
	var bstate := BuildingState.new()
	var realized := realizer.realize(bp, bstate)
	var rvol: VoxelVolume = realized.vol
	var rdata := rvol.get_data()
	var rsz: Vector3i = realized.size
	var lo: Vector3i = realized.lo
	var hi: Vector3i = realized.hi
	var y0_src: int = int(realized.y0)
	var remap := HamletPalette.build_remap(m3_pal, active_pal)

	# Paint a crisp biome cobble apron / village plaza ring under the well or shrine.
	var cx := st.lot.x / 2
	var cz := st.lot.z / 2
	var cobble_g := _pick_pal_group(st.pal, st.mats, &"cobble", [&"ashlar", &"path", &"stone"])
	var rad := 24 if stype == &"well" else 20
	for lz in range(maxi(2, cz - rad), mini(st.lot.z - 2, cz + rad + 1)):
		for lx in range(maxi(2, cx - rad), mini(st.lot.x - 2, cx + rad + 1)):
			var dx := lx - cx
			var dz := lz - cz
			if dx * dx + dz * dz <= rad * rad:
				st.put_g(lx, -1, lz, cobble_g)
	st.paint_path(cx - 8, cz + rad - 4, cx + 8, st.lot.z - 1)

	# Center & blit remapped prefab voxels strictly inside lot bounds (0 overflow, 0 extra palette IDs).
	var w_src := maxi(1, hi.x - lo.x + 1)
	var d_src := maxi(1, hi.z - lo.z + 1)
	var dst_x0 := (st.lot.x - w_src) / 2
	var dst_z0 := (st.lot.z - d_src) / 2
	var sx := rsz.x
	var sz := rsz.z
	for sy in range(lo.y, hi.y + 1):
		var ly := sy - y0_src
		if ly < -GROUND_PAD_DEPTH or ly >= st.lot.y:
			continue
		for sz_i in range(lo.z, hi.z + 1):
			var row := sx * (sz_i + sz * sy)
			var lz := dst_z0 + (sz_i - lo.z)
			if lz < 0 or lz >= st.lot.z:
				continue
			for sx_i in range(lo.x, hi.x + 1):
				var vid := rdata[row + sx_i]
				if vid == 0:
					continue
				var lx := dst_x0 + (sx_i - lo.x)
				if lx < 0 or lx >= st.lot.x:
					continue
				var mapped_id := int(remap[vid])
				if mapped_id != 0:
					st.put_w(st.wp(lx, ly, lz), mapped_id)

	var door_pos := st.wp(cx, 0, mini(st.lot.z - 4, dst_z0 + d_src + 4))
	st.door_world_pos = door_pos
	st.door_facing = Vector3i(0, 0, 1)
	st.floors.append({id = &"plaza", name = stype, y = st.origin.y, rect = Rect2i(st.origin.x + 4, st.origin.z + 4, st.lot.x - 8, st.lot.z - 8), rooms = [stype]})
	st.anchors[stype] = st.wp(cx, 0, cz)
	if stype == &"wayside_shrine":
		st.add_light(Vector3(st.wp(cx, 20, cz + 1)), &"LAMP", 0.9, 4.0)


# ===================================================================== Interior Furnishing Hook

## The active theme's building type -> furnish archetype table (StringName keys and values), cached per theme.
static func furnish_archetypes() -> Dictionary:
	var tid := ThemeData.active_id()
	_furnish_lock.lock()
	if _furnish_cache_theme != tid:
		var out: Dictionary = {}
		var raw: Variant = ThemeData.load_json("structures/furnish_archetypes.json")
		if raw is Dictionary and (raw as Dictionary).get("types") is Dictionary:
			var types: Dictionary = (raw as Dictionary)["types"]
			for k: Variant in types:
				out[StringName(String(k))] = StringName(String(types[k]))
		else:
			push_warning("StructureRegistry: no structures/furnish_archetypes.json for theme '%s'" % tid)
		_furnish_cache = out
		_furnish_cache_theme = tid
	var res := _furnish_cache
	_furnish_lock.unlock()
	return res


static func _build_furnish_spec(stype: StringName, plan: Dictionary, spec: Dictionary) -> Dictionary:
	var arch: StringName = furnish_archetypes().get(stype, &"cottage_living")
	if spec.has("furnish_archetype"):
		arch = InteriorKitAssembler.canonical_archetype(spec["furnish_archetype"])
	var w_raw: StringName = plan.get("wealth", &"common")
	var w_int: StringName = &"modest"
	if w_raw == &"poor":
		w_int = &"poor"
	elif w_raw == &"wealthy":
		w_int = &"wealthy"
	return {
		archetype = arch,
		biome = plan.get("biome", &"temperate_meadow"),
		wealth = w_int,
		traits = spec.get("traits", {}),
		seed = int(plan.get("seed", 1)),
		data_dir = str(plan.get("data_dir", "")),
	}


static func _try_furnish_existing_result(stype: StringName, plan: Dictionary, spec: Dictionary,
		raw_res: Dictionary, world: VoxelVolume, active_pal: VoxelPalette) -> Dictionary:
	if not furnish_archetypes().has(stype):
		return {furnished = false, furnish_result = {}}
	var door_f: Vector3i = _quantize_facing(raw_res.get("door_facing", Vector3i(0, 0, 1)))
	if door_f != Vector3i(0, 0, 1):
		return {furnished = false, furnish_result = {}}
	var floors: Array = raw_res.get("floors", [])
	if floors.is_empty():
		return {furnished = false, furnish_result = {}}
	var f0: Dictionary = floors[0] if floors[0] is Dictionary else {}
	var r_v: Variant = f0.get("rect", f0.get("walkable_cells_bbox", null))
	if not (r_v is Rect2i):
		return {furnished = false, furnish_result = {}}
	var rect: Rect2i = r_v
	if rect.size.x < 44 or rect.size.y < 36:
		return {furnished = false, furnish_result = {}}
	var fy := int(f0.get("y", 0))
	if fy <= 0:
		return {furnished = false, furnish_result = {}}
	var door_p: Vector3i = raw_res.get("door_world_pos", Vector3i(rect.position.x + rect.size.x / 2, fy, rect.end.y))
	var prof := M4BiomeData.profile(plan.get("biome", &"temperate_meadow"), plan.get("culture", &""), str(plan.get("data_dir", "")))
	var shell_info := {
		interior_rect = rect,
		floor_y = fy,
		ceiling_y = fy + 38,
		door_pos = door_p,
		door_facing = Vector3i(0, 0, 1),
		materials = prof.materials,
		is_underground = bool(prof.is_underground),
		cutaway = false,
	}
	var f_spec := _build_furnish_spec(stype, plan, spec)
	var f_res := InteriorKitAssembler.furnish_shell(world, active_pal, shell_info, f_spec)
	return {
		furnished = int(f_res.get("prop_count", 0)) > 0,
		furnish_result = f_res,
	}


# ===================================================================== Rotation, Voxel Scan & Palette Helpers

static func _quantize_facing(raw: Variant) -> Vector3i:
	if raw is Vector3i:
		var v: Vector3i = raw
		if absi(v.x) >= absi(v.z) and v.x != 0:
			return Vector3i(signi(v.x), 0, 0)
		if v.z != 0:
			return Vector3i(0, 0, signi(v.z))
	elif raw is Vector3:
		var vf: Vector3 = raw
		if absf(vf.x) >= absf(vf.z) and absf(vf.x) > 0.01:
			return Vector3i(1 if vf.x > 0.0 else -1, 0, 0)
		if absf(vf.z) > 0.01:
			return Vector3i(0, 0, 1 if vf.z > 0.0 else -1)
	elif raw is String or raw is StringName:
		match String(raw).strip_edges().to_lower():
			"north": return Vector3i(0, 0, -1)
			"east": return Vector3i(1, 0, 0)
			"west": return Vector3i(-1, 0, 0)
	return Vector3i(0, 0, 1)


static func _rot_local_pt(lp: Vector3i, canon_lot: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(1, 0, 0):
		return Vector3i(lp.z, lp.y, canon_lot.x - 1 - lp.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(canon_lot.x - 1 - lp.x, lp.y, canon_lot.z - 1 - lp.z)
	if facing == Vector3i(-1, 0, 0):
		return Vector3i(canon_lot.z - 1 - lp.z, lp.y, lp.x)
	return lp


static func _rot_dir(d: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(1, 0, 0):
		return Vector3i(d.z, d.y, -d.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(-d.x, d.y, -d.z)
	if facing == Vector3i(-1, 0, 0):
		return Vector3i(-d.z, d.y, d.x)
	return d


static func _blit_and_transform_m3(src: VoxelVolume, s_origin: Vector3i, canon_lot: Vector3i,
		dst: VoxelVolume, d_origin: Vector3i, dest_lot: Vector3i, facing: Vector3i, res: Dictionary) -> Dictionary:
	var sdata := src.get_data()
	var ssz := src.get_size()
	var dsz := dst.get_size()
	var ssx := ssz.x
	var sszz := ssz.z
	var y_end := mini(canon_lot.y, dest_lot.y)
	for ly in range(-GROUND_PAD_DEPTH, y_end):
		var sy := s_origin.y + ly
		var dy := d_origin.y + ly
		if sy < 0 or sy >= ssz.y or dy < 0 or dy >= dsz.y:
			continue
		var sy_base := sy * sszz
		for lz in range(0, canon_lot.z):
			var sz := s_origin.z + lz
			var row_s := ssx * (sz + sy_base)
			for lx in range(0, canon_lot.x):
				var id := sdata[s_origin.x + lx + row_s]
				if id == 0:
					continue
				var rl := _rot_local_pt(Vector3i(lx, ly, lz), canon_lot, facing)
				if rl.x < 0 or rl.x >= dest_lot.x or rl.z < 0 or rl.z >= dest_lot.z:
					continue
				var wx := d_origin.x + rl.x
				var wz := d_origin.z + rl.z
				if wx >= 0 and wx < dsz.x and wz >= 0 and wz < dsz.z:
					dst.set_voxel(wx, dy, wz, id)

	var rot_wp := func(wp_in: Vector3i) -> Vector3i:
		return d_origin + _rot_local_pt(wp_in - s_origin, canon_lot, facing)

	var out := res.duplicate(false)
	out["lot_origin"] = d_origin
	out["lot_size"] = dest_lot
	out["footprint"] = Rect2i(d_origin.x, d_origin.z, dest_lot.x, dest_lot.z)
	out["bounds"] = AABB(
		Vector3(d_origin.x, d_origin.y - GROUND_PAD_DEPTH, d_origin.z),
		Vector3(dest_lot.x, dest_lot.y + GROUND_PAD_DEPTH, dest_lot.z)
	)
	if res.has("door_world_pos") and res["door_world_pos"] is Vector3i:
		out["door_world_pos"] = rot_wp.call(res["door_world_pos"])
	if res.has("door_facing") and res["door_facing"] is Vector3i:
		out["door_facing"] = _rot_dir(res["door_facing"], facing)
	var new_anchors := {}
	for ak in (res.get("anchors", {}) as Dictionary):
		var av: Variant = (res.anchors as Dictionary)[ak]
		new_anchors[ak] = rot_wp.call(av) if av is Vector3i else av
	out["anchors"] = new_anchors
	var new_lights: Array = []
	for ld_v: Variant in (res.get("lights", []) as Array):
		if ld_v is Dictionary and (ld_v as Dictionary).has("pos"):
			var nl := (ld_v as Dictionary).duplicate(true)
			var pv: Vector3 = nl["pos"]
			var ri: Vector3i = rot_wp.call(Vector3i(floori(pv.x), floori(pv.y), floori(pv.z)))
			nl["pos"] = Vector3(ri) + Vector3(0.5, 0.5, 0.5)
			new_lights.append(nl)
	out["lights"] = new_lights
	return out


static func _resolve_origin(spec: Dictionary, vsz: Vector3i, lot: Vector3i) -> Vector3i:
	if spec.has("origin") and spec["origin"] is Vector3i:
		return spec["origin"]
	var ox := 16 if vsz.x >= lot.x + 32 else maxi(0, (vsz.x - lot.x) / 2)
	var oy := 16 if vsz.y >= lot.y + 16 else maxi(GROUND_PAD_DEPTH, vsz.y - lot.y)
	var oz := 16 if vsz.z >= lot.z + 32 else maxi(0, (vsz.z - lot.z) / 2)
	return Vector3i(ox, oy, oz)


static func _sync_palette(dst: VoxelPalette, src: VoxelPalette) -> void:
	dst._kit = src._kit
	var src_entries: Array = src.get("_entries")
	dst.set("_entries", src_entries.duplicate(true))
	var new_groups := {}
	for k in src.groups:
		var arr: Array[int] = []
		for v in (src.groups[k] as Array):
			arr.append(int(v))
		new_groups[k] = arr
	dst.groups = new_groups


## Fast native C++ voxel count + pure geometry SHA-256 over the exact lot bounding box.
static func _scan_lot_voxels_and_hash(world: VoxelVolume, origin: Vector3i, lot: Vector3i) -> Dictionary:
	var vsz := world.get_size()
	var data := world.get_data()
	var sx := vsz.x
	var szz := vsz.z
	var x0 := clampi(origin.x, 0, sx)
	var x1 := clampi(origin.x + lot.x, 0, sx)
	var y0 := clampi(origin.y - GROUND_PAD_DEPTH, 0, vsz.y)
	var y1 := clampi(origin.y + lot.y, 0, vsz.y)
	var z0 := clampi(origin.z, 0, szz)
	var z1 := clampi(origin.z + lot.z, 0, szz)
	var len_x := maxi(0, x1 - x0)
	var len_z := maxi(0, z1 - z0)
	var len_y := maxi(0, y1 - y0)

	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(("LOT:%d,%d,%d\n" % [len_x, len_y, len_z]).to_utf8_buffer())

	if len_x == 0 or len_y == 0 or len_z == 0:
		return {voxel_count = 0, hash_hex = ctx.finish().hex_encode()}

	var slab_sz := sx * szz
	if x0 == 0 and x1 == sx and z0 == 0 and z1 == szz:
		var slice_all := data.slice(y0 * slab_sz, y1 * slab_sz)
		ctx.update(slice_all)
		var vcount := slice_all.size() - slice_all.count(0)
		return {voxel_count = vcount, hash_hex = ctx.finish().hex_encode()}

	var zero_slab := PackedByteArray()
	zero_slab.resize(slab_sz)
	zero_slab.fill(0)
	var zero_lot_slab := PackedByteArray()
	zero_lot_slab.resize(len_x * len_z)
	zero_lot_slab.fill(0)

	var voxel_count := 0
	for y in range(y0, y1):
		var y_off := y * slab_sz
		if data.slice(y_off, y_off + slab_sz) == zero_slab:
			ctx.update(zero_lot_slab)
			continue
		var vy := y * szz
		for z in range(z0, z1):
			var row_start := x0 + sx * (z + vy)
			var row := data.slice(row_start, row_start + len_x)
			ctx.update(row)
			voxel_count += len_x - row.count(0)

	return {
		voxel_count = voxel_count,
		hash_hex = ctx.finish().hex_encode(),
	}


static func _error_result(type_id: StringName, err_code: StringName, bkey := &"") -> Dictionary:
	return {
		ok = false,
		error = String(err_code),
		type_id = type_id,
		builder_key = bkey,
		rollout = "",
		group = &"",
		role = &"",
		dark = false,
		voxel_count = 0,
		lot_origin = Vector3i.ZERO,
		lot_size = Vector3i.ZERO,
		anchors = {},
		lights = [],
		palette = null,
		palette_count = 0,
		hash_hex = "",
		builder_hash = "",
		furnished = false,
		furnish_result = {},
	}
