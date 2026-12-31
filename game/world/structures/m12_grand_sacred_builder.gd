class_name M12GrandSacredBuilder
extends RefCounted
## M12 Pack B — Grand Civic, Seats, Infrastructure, Religious & Dark Structures Builder
## (18 exact M12 types across all 6 canonical biomes + M4/M5/M7/M8 shared-volume coexistence).
## (docs/STRUCTURES.md §11, docs/GAME_PLAN.md §6 M12, SCALE.md, WALKABILITY.md, STYLE_RULES.md §7.2).
##
## Exact 18 M12 Pack B structure types (matching data/structures/_index.json & types/*.json):
##   Urban Civic (2):    arena, library
##   Infrastructure (1): aqueduct
##   Seat (5):           citadel, temple_citadel, river_fort, colonial_stockade, khan_camp
##   Religious (7):      sky_altar, ancestor_hall, mystery_sanctum, twin_temple, holy_well,
##                       sky_burial_tower (dark:true), columbarium
##   Dark (3):           leper_house (dark:true), necropolis_quarter (dark:true), anatomy_theatre (dark:true)
##
## SiteDescriptor-compatible contract (seamless parity with M4/M5/M7/M8 builders):
##   plan_for(b: Dictionary, ctx: Dictionary = {}) -> Dictionary
##   build(plan: Dictionary, world: VoxelVolume, origin_or_pal: Variant = Vector3i(16, 16, 16)) -> Dictionary
##   build_type(type_id: Variant, spec: Dictionary, world: VoxelVolume, pal_or_origin: Variant = null, seed_val: int = 101) -> Dictionary

const ALL_TYPES: Array[StringName] = [
	&"arena",
	&"library",
	&"aqueduct",
	&"citadel",
	&"temple_citadel",
	&"river_fort",
	&"colonial_stockade",
	&"khan_camp",
	&"sky_altar",
	&"ancestor_hall",
	&"mystery_sanctum",
	&"twin_temple",
	&"holy_well",
	&"sky_burial_tower",
	&"columbarium",
	&"leper_house",
	&"necropolis_quarter",
	&"anatomy_theatre",
]

const DARK_TYPES: Array[StringName] = [
	&"sky_burial_tower",
	&"leper_house",
	&"necropolis_quarter",
	&"anatomy_theatre",
]

const TYPE_ALIASES := {
	&"amphitheatre": &"arena",
	&"colosseum": &"arena",
	&"great_library": &"library",
	&"water_aqueduct": &"aqueduct",
	&"star_fort": &"citadel",
	&"fortress_temple": &"temple_citadel",
	&"ford_fort": &"river_fort",
	&"stockade": &"colonial_stockade",
	&"steppe_camp": &"khan_camp",
	&"dakhma": &"sky_burial_tower",
	&"urn_wall": &"columbarium",
	&"lazar_house": &"leper_house",
	&"necropolis": &"necropolis_quarter",
	&"dissection_hall": &"anatomy_theatre",
}

const GORE_LEVELS: Array[StringName] = [&"off", &"low", &"full"]

## Canonical (+Z south-facing) per-type lot dimensions (x, height, z) in voxels (1/16 m).
## Every voxel written stays strictly inside [origin .. origin + lot_size - 1] (and y >= origin.y - GROUND_PAD_DEPTH).
const LOT_SIZES := {
	&"arena":              Vector3i(144, 132, 136),
	&"library":            Vector3i(128, 152, 116),
	&"aqueduct":           Vector3i(148, 148, 116),
	&"citadel":            Vector3i(148, 164, 140),
	&"temple_citadel":     Vector3i(148, 168, 140),
	&"river_fort":         Vector3i(144, 144, 132),
	&"colonial_stockade":  Vector3i(140, 136, 132),
	&"khan_camp":          Vector3i(144, 116, 136),
	&"sky_altar":          Vector3i(124, 120, 124),
	&"ancestor_hall":      Vector3i(144, 132, 112),
	&"mystery_sanctum":    Vector3i(124, 144, 116),
	&"twin_temple":        Vector3i(144, 160, 128),
	&"holy_well":          Vector3i(116, 124, 116),
	&"sky_burial_tower":   Vector3i(124, 136, 124),
	&"columbarium":        Vector3i(132, 132, 112),
	&"leper_house":        Vector3i(136, 136, 116),
	&"necropolis_quarter": Vector3i(144, 136, 136),
	&"anatomy_theatre":    Vector3i(140, 156, 132),
}

const GROUND_PAD_DEPTH := 12
const STAIR_WIDTH := 17
const STAIR_RISER := 4
const STAIR_GOING := 5

const M12_BIOME_SIGNATURES := {
	&"temperate_meadow": [
		{type = &"citadel", variant = &"imperial"},
		{type = &"aqueduct", variant = &"double_arcade"},
	],
	&"mixed_forest": [
		{type = &"library", variant = &"chronicle"},
		{type = &"colonial_stockade", variant = &"frontier"},
	],
	&"pine_upland": [
		{type = &"sky_altar", variant = &"hilltop"},
		{type = &"ancestor_hall", variant = &"lineage"},
	],
	&"lakeland": [
		{type = &"river_fort", variant = &"ford_toll"},
		{type = &"holy_well", variant = &"spring_house"},
	],
	&"deepwood": [
		{type = &"holy_well", variant = &"rag_tree_spring"},
		{type = &"leper_house", variant = &"woodland_lazar"},
	],
	&"underdeep": [
		{type = &"necropolis_quarter", variant = &"crypt_avenue"},
		{type = &"mystery_sanctum", variant = &"undercroft"},
	],
}


## Reuses canonical M8CityStructureBuilder.m8_profile(...) (+0 extra palette IDs!)
## so all 6 biomes + M4 + M5 + M7 + M8 + M12 coexist on ONE shared VoxelVolume strictly < 255 IDs!
static func m12_profile(biome: StringName, culture: Variant = &"", data_dir := "") -> Dictionary:
	var prof := M8CityStructureBuilder.m8_profile(biome, culture, data_dir)
	prof.signatures = M12_BIOME_SIGNATURES.get(prof.biome, [])
	return prof


static func _safe_int(v: Variant, fallback: int) -> int:
	if v is int:
		return v
	if v is float:
		return int(v) if is_finite(v) else fallback
	if v is bool:
		return 1 if v else 0
	if v is String or v is StringName:
		var s := String(v).strip_edges()
		if s.is_valid_int():
			return s.to_int()
		if s.is_valid_float():
			var fv := s.to_float()
			return int(fv) if is_finite(fv) else fallback
	return fallback


static func _resolve_lot_size(raw: Variant, default_lot: Vector3i) -> Vector3i:
	if raw is Vector3i:
		var cl: Vector3i = raw
		if cl.x > 0 and cl.y > 0 and cl.z > 0:
			return cl
	elif raw is Vector3:
		var vf: Vector3 = raw
		if is_finite(vf.x) and is_finite(vf.y) and is_finite(vf.z):
			var vi := Vector3i(int(vf.x), int(vf.y), int(vf.z))
			if vi.x > 0 and vi.y > 0 and vi.z > 0:
				return vi
	elif raw is Array:
		var arr: Array = raw
		if arr.size() == 2:
			var wx := _safe_int(arr[0], 0)
			var wz := _safe_int(arr[1], 0)
			if wx > 0 and wz > 0:
				return Vector3i(wx, default_lot.y, wz)
		elif arr.size() >= 3:
			var wx := _safe_int(arr[0], 0)
			var wy := _safe_int(arr[1], 0)
			var wz := _safe_int(arr[2], 0)
			if wx > 0 and wy > 0 and wz > 0:
				return Vector3i(wx, wy, wz)
	return default_lot


static func canonical_type(raw_type: Variant) -> StringName:
	var s := str(raw_type).strip_edges().to_lower()
	var sn := StringName(s)
	if TYPE_ALIASES.has(sn):
		return TYPE_ALIASES[sn]
	if sn in ALL_TYPES:
		return sn
	return &"citadel"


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
	return Vector3i(0, 0, 1)


static func _resolve_gore(raw: Variant) -> StringName:
	var s := str(raw).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in GORE_LEVELS:
		return sn
	return &"low"


static func _group_for(stype: StringName) -> StringName:
	match stype:
		&"arena", &"library": return &"urban_civic"
		&"aqueduct": return &"infrastructure"
		&"citadel", &"temple_citadel", &"river_fort", &"colonial_stockade", &"khan_camp": return &"seat"
		&"sky_altar", &"ancestor_hall", &"mystery_sanctum", &"twin_temple", &"holy_well", &"sky_burial_tower", &"columbarium":
			return &"religious"
		&"leper_house", &"necropolis_quarter", &"anatomy_theatre": return &"dark"
		_: return &"seat"


static func _role_for(stype: StringName) -> StringName:
	match stype:
		&"arena", &"anatomy_theatre": return &"venue"
		&"library": return &"school"
		&"aqueduct": return &"bridge"
		&"citadel", &"temple_citadel", &"river_fort", &"colonial_stockade", &"khan_camp": return &"seat"
		&"sky_altar", &"ancestor_hall", &"mystery_sanctum", &"twin_temple": return &"temple"
		&"holy_well": return &"well"
		&"sky_burial_tower", &"columbarium", &"necropolis_quarter": return &"crypt"
		&"leper_house": return &"hospice"
		_: return &"seat"


static func _default_variant(stype: StringName, biome: StringName) -> StringName:
	match stype:
		&"holy_well":
			return &"spring_house" if biome == &"pine_upland" else (&"domed_spring_house" if biome == &"lakeland" else &"standard")
		&"columbarium":
			return &"domed_tomb" if biome == &"temperate_meadow" else (&"ash_urn_wall" if biome == &"underdeep" else &"roadside_tombs")
		&"citadel":
			return &"border_citadel" if biome == &"pine_upland" else &"imperial_citadel"
		&"khan_camp":
			return &"steppe_ordu"
		&"river_fort":
			return &"ford_fort"
	return &"standard"


## Pure deterministic planner matching Chronicle SiteDescriptor & M4/M5/M7/M8 plan_for().
static func plan_for(b: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var raw_t: Variant = b.get("type", b.get("role", &"citadel"))
	var requested_type := StringName(str(raw_t).strip_edges().to_lower())
	var stype := canonical_type(raw_t)
	var raw_biome: Variant = ctx.get("biome", b.get("biome", &"temperate_meadow"))
	var biome := StringName(str(raw_biome).strip_edges().to_lower()) if typeof(raw_biome) != TYPE_NIL else &"temperate_meadow"
	if not biome in M4BiomeData.M4_BIOMES:
		biome = &"temperate_meadow"

	var raw_culture: Variant = ctx.get("culture", b.get("culture", b.get("style_culture", null)))
	var raw_cmap: Variant = ctx.get("culture_map", {})
	var cmap: Dictionary = raw_cmap if raw_cmap is Dictionary else {}
	var culture_ovr := M4BiomeData.resolve_culture_id(raw_culture, biome, cmap)
	var data_dir := str(ctx.get("data_dir", "")) if typeof(ctx.get("data_dir", null)) != TYPE_NIL else ""
	var prof := m12_profile(biome, culture_ovr, data_dir)

	var base_seed: int = _safe_int(ctx.get("seed", ctx.get("plan_seed", 101)), 101)
	var b_id: int = _safe_int(b.get("id", 0), 0)
	var b_seed: int = base_seed + b_id * 7919
	if b.has("seed") and typeof(b["seed"]) != TYPE_NIL:
		b_seed = _safe_int(b["seed"], b_seed)
	elif b.has("plan_seed") and typeof(b["plan_seed"]) != TYPE_NIL:
		b_seed = _safe_int(b["plan_seed"], b_seed)

	var raw_var: Variant = b.get("variant", ctx.get("variant", &""))
	var variant := StringName(str(raw_var).strip_edges().to_lower()) if typeof(raw_var) != TYPE_NIL else &""
	if variant == &"":
		variant = _default_variant(stype, biome)

	var raw_wealth: Variant = b.get("wealth", ctx.get("wealth", &"common"))
	var wealth := StringName(str(raw_wealth).strip_edges().to_lower()) if typeof(raw_wealth) != TYPE_NIL else &""
	if wealth == &"" or not (wealth in [&"poor", &"common", &"wealthy"]):
		var wtier: int = _safe_int(ctx.get("wealth_tier", 1), 1)
		wealth = &"poor" if wtier <= 0 else (&"wealthy" if wtier >= 2 else &"common")

	var condition: int = clampi(_safe_int(b.get("condition", ctx.get("condition", 100)), 100), 0, 100)
	var gore_level := _resolve_gore(b.get("gore_level", b.get("gore", ctx.get("gore_level", ctx.get("gore", &"low")))))
	var facing := _quantize_facing(b.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))

	var canon_lot: Vector3i = LOT_SIZES.get(stype, Vector3i(136, 144, 128))
	var rotated_default := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var custom_lot: Variant = b.get("lot_size", ctx.get("lot_size", null))
	var lot_sz: Vector3i = _resolve_lot_size(custom_lot, rotated_default)
	var raw_role: Variant = b.get("role", _role_for(stype))
	var role_sn := StringName(str(raw_role).strip_edges().to_lower()) if typeof(raw_role) != TYPE_NIL else _role_for(stype)
	if role_sn == &"":
		role_sn = _role_for(stype)

	return {
		version = 2,
		id = b_id,
		type = stype,
		requested_type = requested_type,
		group = _group_for(stype),
		role = role_sn,
		dark = stype in DARK_TYPES,
		biome = biome,
		culture = prof.culture,
		variant = variant,
		seed = b_seed,
		facing = facing,
		wealth = wealth,
		condition = condition,
		gore_level = gore_level,
		lot_size = lot_sz,
		canon_lot_size = canon_lot,
		ground_pad_depth = GROUND_PAD_DEPTH,
		data_dir = data_dir,
		meta = {
			chronicle_lot = b.get("lot", []) if (b.get("lot", null) is Array) else [],
			storeys = _safe_int(b.get("storeys", 0), 0),
			flags = b.get("flags", []) if (b.get("flags", null) is Array) else [],
		},
	}


## Convenience one-shot builder supporting both:
##   build_type(type_id, spec, world, pal, seed)         [M8Town style]
##   build_type(type_id, spec, world, origin, seed)      [M8City style]
static func build_type(type_id: Variant, spec: Dictionary, world: VoxelVolume, pal_or_origin: Variant = null,
		seed_val: int = 101, origin: Vector3i = Vector3i(16, 16, 16)) -> Dictionary:
	var b := spec.duplicate(true)
	b["type"] = type_id
	if not b.has("seed"):
		b["seed"] = seed_val
	var resolved_origin := origin
	if pal_or_origin is Vector3i:
		resolved_origin = pal_or_origin
	elif b.has("origin") and b["origin"] is Vector3i:
		resolved_origin = b["origin"]
	var plan := plan_for(b, spec)
	return build(plan, world, resolved_origin)


## Builds the planned M12 Pack B structure into `world`.
## Supports both `build(plan, world, origin: Vector3i)` and `build(plan, world, pal: VoxelPalette)`.
static func build(plan: Dictionary, world: VoxelVolume, origin_or_pal: Variant = Vector3i(16, 16, 16),
		origin_opt: Vector3i = Vector3i(16, 16, 16)) -> Dictionary:
	if not is_instance_valid(world):
		return {}
	var vsz := world.get_size()
	if vsz.x <= 0 or vsz.y <= 0 or vsz.z <= 0:
		return {}
	var origin: Vector3i = origin_opt
	if origin_or_pal is Vector3i:
		origin = origin_or_pal
	elif plan.has("origin") and plan["origin"] is Vector3i:
		origin = plan["origin"]

	var norm_plan: Dictionary = plan
	if not plan.has("version") or not plan.has("seed") or not plan.has("dark") or not plan.has("variant"):
		norm_plan = plan_for(plan, {})
	var stype := canonical_type(norm_plan.get("type", &"citadel"))
	var raw_biome: Variant = norm_plan.get("biome", &"temperate_meadow")
	var biome := StringName(str(raw_biome).strip_edges().to_lower()) if typeof(raw_biome) != TYPE_NIL else &"temperate_meadow"
	if not biome in M4BiomeData.M4_BIOMES:
		biome = &"temperate_meadow"
	var culture: Variant = norm_plan.get("culture", &"")
	var data_dir: String = str(norm_plan.get("data_dir", "")) if typeof(norm_plan.get("data_dir", null)) != TYPE_NIL else ""
	var prof := m12_profile(biome, culture, data_dir)

	var bound := M4BiomeData.bind_palette_to_volume(world, prof)
	var pal: VoxelPalette = bound.palette
	prof.palette = pal
	prof.materials = bound.materials
	_apply_wealth_adaptation(prof, norm_plan)

	var facing := _quantize_facing(norm_plan.get("facing", Vector3i(0, 0, 1)))
	var canon_lot: Vector3i = LOT_SIZES.get(stype, Vector3i(136, 144, 128))
	var default_rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var dest_lot: Vector3i = _resolve_lot_size(norm_plan.get("lot_size", null), default_rot_lot)

	# Clear pre-existing above-ground dirty terrain strictly inside the destination lot!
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
		var st := _BuildState.new(world, pal, prof, norm_plan, origin, canon_lot)
		_dispatch_build(stype, st)
		_apply_condition_weathering(st)
		_seed_approach_pebbles(st)
		_apply_gore_dressing(st)
		return st.finalize()

	var pad := 12
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 8, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _BuildState.new(stage_vol, pal, prof, norm_plan, s_origin, canon_lot)
	_dispatch_build(stype, st)
	_apply_condition_weathering(st)
	_seed_approach_pebbles(st)
	_apply_gore_dressing(st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_build(stype: StringName, st: _BuildState) -> void:
	match stype:
		&"arena": _build_arena(st)
		&"library": _build_library(st)
		&"aqueduct": _build_aqueduct(st)
		&"citadel": _build_citadel(st)
		&"temple_citadel": _build_temple_citadel(st)
		&"river_fort": _build_river_fort(st)
		&"colonial_stockade": _build_colonial_stockade(st)
		&"khan_camp": _build_khan_camp(st)
		&"sky_altar": _build_sky_altar(st)
		&"ancestor_hall": _build_ancestor_hall(st)
		&"mystery_sanctum": _build_mystery_sanctum(st)
		&"twin_temple": _build_twin_temple(st)
		&"holy_well": _build_holy_well(st)
		&"sky_burial_tower": _build_sky_burial_tower(st)
		&"columbarium": _build_columbarium(st)
		&"leper_house": _build_leper_house(st)
		&"necropolis_quarter": _build_necropolis_quarter(st)
		&"anatomy_theatre": _build_anatomy_theatre(st)


static func _apply_wealth_adaptation(prof: Dictionary, plan: Dictionary) -> void:
	var wealth: StringName = plan.get("wealth", &"common")
	if wealth == &"common":
		return
	var pal: VoxelPalette = prof.palette
	var mats: Dictionary = prof.materials
	if wealth == &"wealthy":
		if not bool(prof.is_underground):
			if str(mats.plaster) == "plast" and pal.groups.has(&"whitewash"):
				mats.plaster = &"whitewash"
			if str(mats.door) == "plank" and pal.groups.has(&"rpaint"):
				mats.door = &"rpaint"
			if str(mats.thatch) == "straw" and pal.groups.has(&"slate"):
				mats.thatch = &"slate"
				mats.roof = &"slate"
				mats.ridge = &"sridge"
				prof.roof_style = &"slate"
			if str(mats.stone) == "cobble" and pal.groups.has(&"ashlar"):
				mats.stone = &"ashlar"
				mats.plinth = &"ashlar"
	elif wealth == &"poor":
		if not bool(prof.is_underground):
			if str(mats.plinth) == "ashlar" and pal.groups.has(&"cobble"):
				mats.plinth = &"cobble"
				mats.stone = &"cobble"
			if [&"rpaint", &"dpaint"].has(mats.door):
				mats.door = &"wood"
			if str(mats.plaster) == "whitewash":
				mats.plaster = &"plast"


static func _apply_condition_weathering(st: _BuildState) -> void:
	var cond: int = clampi(_safe_int(st.plan.get("condition", 100), 100), 0, 100)
	if cond >= 60:
		return
	var s: int = _safe_int(st.plan.get("seed", 101), 101)
	var severity := clampf(float(60 - cond) / 60.0, 0.15, 1.0)
	var moss_g: StringName = st.mats.moss
	var sub_g: StringName = st.mats.sub
	var count := int(18.0 + severity * 34.0)
	for k in count:
		var lx := 4 + posmod(int(VoxelVolume.hash3(s, k * 19 + 5, cond) * 997.0), st.lot.x - 8)
		var lz := 4 + posmod(int(VoxelVolume.hash3(s, k * 23 + 11, cond + 3) * 991.0), st.lot.z - 8)
		var p := st.wp(lx, -1, lz)
		if st.in_lot(p) and not st.in_any_dark_anchor(p) and st.vol.get_voxel(p.x, p.y, p.z) != 0 and st.vol.get_voxel(p.x, p.y + 1, p.z) == 0:
			st.put_w(p, st.pal.pick(moss_g if k % 2 == 0 else sub_g, p.x, p.y, p.z))


static func _seed_approach_pebbles(st: _BuildState) -> void:
	var s: int = _safe_int(st.plan.get("seed", 101), 101)
	var pg: StringName = st.mats.cobble
	for k in 14:
		var lx := 3 + posmod(int(VoxelVolume.hash3(s, k * 17 + 3, 19) * 997.0), st.lot.x - 6)
		var lz := st.lot.z - 2 - posmod(int(VoxelVolume.hash3(s, k * 29 + 7, 31) * 97.0), 4)
		var p := st.wp(lx, -1, lz)
		if st.in_lot(p) and not st.in_any_dark_anchor(p) and st.vol.get_voxel(p.x, p.y, p.z) != 0:
			st.put_w(p, st.pal.pick(pg, p.x, p.y, p.z))
	for k in 8:
		var lx := 3 + posmod(int(VoxelVolume.hash3(s, k * 31 + 11, 47) * 991.0), st.lot.x - 6)
		var lz := 2 + posmod(int(VoxelVolume.hash3(s, k * 19 + 5, 53) * 89.0), 4)
		var p := st.wp(lx, -1, lz)
		if st.in_lot(p) and not st.in_any_dark_anchor(p) and st.vol.get_voxel(p.x, p.y, p.z) != 0 and st.vol.get_voxel(p.x, p.y + 1, p.z) == 0:
			st.put_w(p, st.pal.pick(pg, p.x, p.y, p.z))


# ===================================================================== strict gore_level pass (STYLE_RULES §7.2)

static func _apply_gore_dressing(st: _BuildState) -> void:
	if st.dark_anchors.is_empty():
		return
	var gore: StringName = _resolve_gore(st.plan.get("gore_level", &"low"))
	var seed_v: int = _safe_int(st.plan.get("seed", 101), 101)
	for da: Dictionary in st.dark_anchors:
		var kind: StringName = da.kind
		match kind:
			&"floor_stain":
				_dress_floor_stain(st, da, gore, seed_v)
			&"sky_burial_bier":
				_dress_sky_burial_bier(st, da, gore, seed_v)
			&"leper_quarantine_bed":
				_dress_leper_quarantine_bed(st, da, gore, seed_v)
			&"crypt_reliquary":
				_dress_crypt_reliquary(st, da, gore, seed_v)
			&"anatomy_slab":
				_dress_anatomy_slab(st, da, gore, seed_v)


static func _dress_floor_stain(st: _BuildState, da: Dictionary, gore: StringName, seed_v: int) -> void:
	var mn: Vector3i = da.min_p
	var mx: Vector3i = da.max_p
	var floor_y: int = mn.y
	for z in range(mn.z, mx.z + 1):
		for x in range(mn.x, mx.x + 1):
			var p := Vector3i(x, floor_y, z)
			if st.vol.get_voxel(x, floor_y, z) == 0:
				continue
			var n := VoxelVolume.value_noise(float(x + seed_v) / 3.5, float(z) / 3.5, 29)
			if gore == &"off":
				if n > 0.56:
					st.put_dark(da, p, st.pal.groups[&"seep"][0])
			elif gore == &"low":
				if n > 0.50:
					var sh := int(VoxelVolume.hash3(x, z, 7) * 1.99)
					st.put_dark(da, p, st.pal.groups[&"stain"][sh])
			else:
				if n > 0.46:
					var sh := int(VoxelVolume.hash3(x, z, 11) * 2.99)
					st.put_dark(da, p, st.pal.groups[&"gore"][clampi(sh, 0, int(st.pal.groups[&"gore"].size()) - 1)])
				elif n > 0.36:
					st.put_dark(da, p, st.pal.groups[&"stain"][0])


static func _dress_sky_burial_bier(st: _BuildState, da: Dictionary, gore: StringName, seed_v: int) -> void:
	# Grounded shrouded funerary bundle on Dakhma exposure terrace (no face detail per religious.json!)
	var ctr: Vector3i = da.center
	var fy: int = da.min_p.y
	if gore == &"off":
		for dz in range(-3, 4):
			for dx in range(-4, 5):
				if absi(dx) + absi(dz) <= 6:
					st.put_dark(da, Vector3i(ctr.x + dx, fy, ctr.z + dz), st.pal.groups[&"linen"][0 if (dx + dz) % 2 == 0 else 1])
					if absi(dx) <= 2 and absi(dz) <= 2:
						st.put_dark(da, Vector3i(ctr.x + dx, fy + 1, ctr.z + dz), st.pal.groups[&"chalk"][0])
		return
	if gore == &"low":
		for dz in range(-3, 4):
			for dx in range(-4, 5):
				if absi(dx) + absi(dz) <= 6:
					var is_bone := absi(dx) == 3 and absi(dz) <= 1
					var id: int = st.pal.groups[&"bone"][1] if is_bone else st.pal.groups[&"rag"][posmod(dx + dz + seed_v, 2)]
					st.put_dark(da, Vector3i(ctr.x + dx, fy, ctr.z + dz), id)
					if absi(dx) <= 2 and absi(dz) <= 1:
						st.put_dark(da, Vector3i(ctr.x + dx, fy + 1, ctr.z + dz), st.pal.groups[&"bone"][0] if dx == 0 else st.pal.groups[&"stain"][0])
		return
	for dz in range(-3, 4):
		for dx in range(-4, 5):
			if absi(dx) + absi(dz) <= 6:
				var g_id: int = st.pal.groups[&"gore"][posmod(dx + dz, st.pal.groups[&"gore"].size())] if (absi(dx) <= 2 or absi(dz) == 2) else st.pal.groups[&"rag"][0]
				st.put_dark(da, Vector3i(ctr.x + dx, fy, ctr.z + dz), g_id)
				if absi(dx) <= 2 and absi(dz) <= 1:
					var top_id: int = st.pal.groups[&"bone"][1] if absi(dx) == 2 else st.pal.groups[&"gore"][1]
					st.put_dark(da, Vector3i(ctr.x + dx, fy + 1, ctr.z + dz), top_id)


static func _dress_leper_quarantine_bed(st: _BuildState, da: Dictionary, gore: StringName, seed_v: int) -> void:
	# Grounded atop infirmary quarantine cot mattress (da.min_p.y sits directly on solid cot mattress!)
	var mn: Vector3i = da.min_p
	var mx: Vector3i = da.max_p
	var fy: int = mn.y
	for z in range(mn.z, mx.z + 1):
		for x in range(mn.x, mx.x + 1):
			var n := VoxelVolume.hash3(x + seed_v, fy, z)
			if gore == &"off":
				st.put_dark(da, Vector3i(x, fy, z), st.pal.groups[&"linen"][0] if n > 0.35 else st.pal.groups[&"chalk"][0])
			elif gore == &"low":
				var id: int = st.pal.groups[&"stain"][posmod(x + z, 2)] if n > 0.55 else st.pal.groups[&"rag"][posmod(x, 2)]
				st.put_dark(da, Vector3i(x, fy, z), id)
			else:
				var id: int = st.pal.groups[&"gore"][posmod(x + z, st.pal.groups[&"gore"].size())] if n > 0.45 else st.pal.groups[&"stain"][1]
				st.put_dark(da, Vector3i(x, fy, z), id)


static func _dress_crypt_reliquary(st: _BuildState, da: Dictionary, gore: StringName, seed_v: int) -> void:
	_dress_floor_stain(st, da, gore, seed_v)
	var ctr: Vector3i = da.center
	var fy: int = ctr.y
	if fy > (da.min_p as Vector3i).y and fy <= (da.max_p as Vector3i).y:
		if gore == &"off":
			st.put_dark(da, ctr, st.pal.groups[&"chalk"][0])
			st.put_dark(da, ctr + Vector3i(1, 0, 0), st.pal.groups[&"linen"][0])
		elif gore == &"low":
			st.put_dark(da, ctr, st.pal.groups[&"bone"][1])
			st.put_dark(da, ctr + Vector3i(1, 0, 0), st.pal.groups[&"stain"][0])
		else:
			st.put_dark(da, ctr, st.pal.groups[&"gore"][1])
			st.put_dark(da, ctr + Vector3i(1, 0, 0), st.pal.groups[&"gore"][0])
			st.put_dark(da, ctr + Vector3i(-1, 0, 0), st.pal.groups[&"bone"][1])


static func _dress_anatomy_slab(st: _BuildState, da: Dictionary, gore: StringName, seed_v: int) -> void:
	# Grounded directly on top of the stone dissecting table (da.min_p.y = table surface + 1)
	var ctr: Vector3i = da.center
	var fy: int = da.min_p.y
	if gore == &"off":
		# Scrubbed linen surgical drape & clean chalk anatomical marker (0 stain, 0 gore!)
		for dz in range(-2, 3):
			for dx in range(-5, 6):
				st.put_dark(da, Vector3i(ctr.x + dx, fy, ctr.z + dz), st.pal.groups[&"linen"][0 if (dx + dz) % 2 == 0 else 1])
		st.put_dark(da, Vector3i(ctr.x, fy + 1, ctr.z), st.pal.groups[&"chalk"][0])
		return
	if gore == &"low":
		# Shrouded cadaver outline + dry anatomical bone specimen + dried stain (0 gore!)
		for dz in range(-2, 3):
			for dx in range(-5, 6):
				var is_bone := absi(dx) >= 3 and absi(dz) <= 1
				var id: int = st.pal.groups[&"bone"][1] if is_bone else st.pal.groups[&"rag"][posmod(dx + dz + seed_v, 2)]
				st.put_dark(da, Vector3i(ctr.x + dx, fy, ctr.z + dz), id)
				if absi(dx) <= 3 and absi(dz) <= 1:
					st.put_dark(da, Vector3i(ctr.x + dx, fy + 1, ctr.z + dz), st.pal.groups[&"stain"][0] if dx == 0 else st.pal.groups[&"linen"][1])
		return
	# Full: open crimson anatomical study strictly atop dissecting slab (matte/SEEP, no face detail!)
	for dz in range(-2, 3):
		for dx in range(-5, 6):
			var g_id: int = st.pal.groups[&"gore"][posmod(dx + dz, st.pal.groups[&"gore"].size())] if (absi(dx) <= 3 and absi(dz) <= 1) else st.pal.groups[&"stain"][1]
			st.put_dark(da, Vector3i(ctr.x + dx, fy, ctr.z + dz), g_id)
			if absi(dx) <= 3 and absi(dz) <= 1:
				var top_id: int = st.pal.groups[&"bone"][1] if absi(dx) == 3 else st.pal.groups[&"gore"][1]
				st.put_dark(da, Vector3i(ctr.x + dx, fy + 1, ctr.z + dz), top_id)


# ===================================================================== facing rotation & hashing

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


static func _rot_world_pt(wp_in: Vector3i, s_origin: Vector3i, canon_lot: Vector3i, d_origin: Vector3i, facing: Vector3i) -> Vector3i:
	return d_origin + _rot_local_pt(wp_in - s_origin, canon_lot, facing)


static func _rot_rect(r: Rect2i, s_origin: Vector3i, canon_lot: Vector3i, d_origin: Vector3i, facing: Vector3i) -> Rect2i:
	var p0 := _rot_world_pt(Vector3i(r.position.x, s_origin.y, r.position.y), s_origin, canon_lot, d_origin, facing)
	var p1 := _rot_world_pt(Vector3i(r.position.x + r.size.x - 1, s_origin.y, r.position.y + r.size.y - 1), s_origin, canon_lot, d_origin, facing)
	var x0 := mini(p0.x, p1.x)
	var z0 := mini(p0.z, p1.z)
	return Rect2i(x0, z0, maxi(p0.x, p1.x) - x0 + 1, maxi(p0.z, p1.z) - z0 + 1)


static func _blit_and_transform(src: VoxelVolume, s_origin: Vector3i, canon_lot: Vector3i,
		dst: VoxelVolume, d_origin: Vector3i, dest_lot: Vector3i, facing: Vector3i, res: Dictionary) -> Dictionary:
	var sdata := src.get_data()
	var ssz := src.get_size()
	var dsz := dst.get_size()
	var ssx := ssz.x
	var sszz := ssz.z
	var cx_end := canon_lot.x
	var cz_end := canon_lot.z
	var y_end := mini(canon_lot.y, dest_lot.y)
	var fmode := 0
	if facing == Vector3i(1, 0, 0):
		fmode = 1
	elif facing == Vector3i(0, 0, -1):
		fmode = 2
	elif facing == Vector3i(-1, 0, 0):
		fmode = 3

	var zero_row := PackedByteArray()
	zero_row.resize(cx_end)
	zero_row.fill(0)
	for ly in range(-GROUND_PAD_DEPTH, y_end):
		var sy := s_origin.y + ly
		var dy := d_origin.y + ly
		if sy < 0 or sy >= ssz.y or dy < 0 or dy >= dsz.y:
			continue
		var sy_base := sy * sszz
		for lz in range(0, cz_end):
			var row_s := ssx * (s_origin.z + lz + sy_base) + s_origin.x
			if sdata.slice(row_s, row_s + cx_end) == zero_row:
				continue
			for lx in range(0, cx_end):
				var id := sdata[row_s + lx]
				if id == 0:
					continue
				var rx := lx
				var rz := lz
				if fmode == 1:
					rx = lz
					rz = cx_end - 1 - lx
				elif fmode == 2:
					rx = cx_end - 1 - lx
					rz = cz_end - 1 - lz
				elif fmode == 3:
					rx = cz_end - 1 - lz
					rz = lx
				if rx < 0 or rx >= dest_lot.x or rz < 0 or rz >= dest_lot.z:
					continue
				var wx := d_origin.x + rx
				var wz := d_origin.z + rz
				if wx >= 0 and wx < dsz.x and wz >= 0 and wz < dsz.z:
					dst.set_voxel(wx, dy, wz, id)

	var out := res.duplicate(false)
	out.lot_origin = d_origin
	out.lot_size = dest_lot
	out.footprint = Rect2i(d_origin.x, d_origin.z, dest_lot.x, dest_lot.z)
	out.bounds = AABB(Vector3(d_origin.x, d_origin.y - GROUND_PAD_DEPTH, d_origin.z), Vector3(dest_lot.x, dest_lot.y + GROUND_PAD_DEPTH, dest_lot.z))
	out.door_world_pos = _rot_world_pt(res.door_world_pos, s_origin, canon_lot, d_origin, facing)
	out.door_facing = _rot_dir(res.door_facing, facing)

	var new_floors: Array = []
	for fl: Dictionary in res.floors:
		var nf := fl.duplicate(true)
		nf.y = d_origin.y + (int(fl.y) - s_origin.y)
		nf.rect = _rot_rect(fl.rect, s_origin, canon_lot, d_origin, facing)
		new_floors.append(nf)
	out.floors = new_floors

	var new_stairs: Array = []
	for sl: Dictionary in res.stair_links:
		var ns := sl.duplicate(true)
		ns.foot = _rot_world_pt(sl.foot, s_origin, canon_lot, d_origin, facing)
		ns.top = _rot_world_pt(sl.top, s_origin, canon_lot, d_origin, facing)
		ns.dir = _rot_dir(sl.dir, facing)
		ns.well = _rot_rect(sl.well, s_origin, canon_lot, d_origin, facing)
		var npath: Array = []
		for pt: Vector3i in sl.path:
			npath.append(_rot_world_pt(pt, s_origin, canon_lot, d_origin, facing))
		ns.path = npath
		new_stairs.append(ns)
	out.stair_links = new_stairs

	var new_slots := {}
	for sk in res.room_slots:
		var arr: Array = []
		for s: Dictionary in res.room_slots[sk]:
			var ns := s.duplicate(true)
			ns.pos = _rot_world_pt(s.pos, s_origin, canon_lot, d_origin, facing)
			ns.facing = _rot_dir(s.facing, facing)
			arr.append(ns)
		new_slots[sk] = arr
	out.room_slots = new_slots

	var new_dark: Array = []
	for da: Dictionary in res.dark_anchors:
		var p0 := _rot_world_pt(da.min_p, s_origin, canon_lot, d_origin, facing)
		var p1 := _rot_world_pt(da.max_p, s_origin, canon_lot, d_origin, facing)
		var mn := Vector3i(mini(p0.x, p1.x), mini(p0.y, p1.y), mini(p0.z, p1.z))
		var mx := Vector3i(maxi(p0.x, p1.x), maxi(p0.y, p1.y), maxi(p0.z, p1.z))
		new_dark.append({
			id = da.id,
			kind = da.kind,
			min_p = mn,
			max_p = mx,
			center = _rot_world_pt(da.center, s_origin, canon_lot, d_origin, facing),
			bounds = AABB(Vector3(mn), Vector3(mx - mn + Vector3i.ONE)),
		})
	out.dark_anchors = new_dark

	var new_anchors := {}
	for ak in res.anchors:
		var av: Variant = res.anchors[ak]
		if av is Vector3i:
			new_anchors[ak] = _rot_world_pt(av, s_origin, canon_lot, d_origin, facing)
		elif str(ak) == "stair" and not new_stairs.is_empty():
			new_anchors[ak] = new_stairs[0]
		else:
			new_anchors[ak] = av
	out.anchors = new_anchors

	var new_lights: Array = []
	for ld: Dictionary in res.lights:
		var nl := ld.duplicate(true)
		var lp_i := Vector3i(floori((ld.pos as Vector3).x), floori((ld.pos as Vector3).y), floori((ld.pos as Vector3).z))
		var rp_i := _rot_world_pt(lp_i, s_origin, canon_lot, d_origin, facing)
		nl.pos = Vector3(rp_i) + Vector3(0.5, 0.5, 0.5)
		new_lights.append(nl)
	out.lights = new_lights

	out.hash = _compute_world_hash(dst, d_origin, dest_lot, out)
	return out


static func _compute_world_hash(vol: VoxelVolume, origin: Vector3i, lot: Vector3i, res: Dictionary) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	var sz := vol.get_size()
	var data := vol.get_data()
	var x0 := clampi(origin.x, 0, sz.x)
	var x1 := clampi(origin.x + lot.x, 0, sz.x)
	var y0 := clampi(origin.y - GROUND_PAD_DEPTH, 0, sz.y)
	var y1 := clampi(origin.y + lot.y, 0, sz.y)
	var z0 := clampi(origin.z, 0, sz.z)
	var z1 := clampi(origin.z + lot.z, 0, sz.z)
	var sx := sz.x
	var szz := sz.z
	for y in range(y0, y1):
		var ybase := y * szz
		for z in range(z0, z1):
			var start_i := x0 + sx * (z + ybase)
			ctx.update(data.slice(start_i, start_i + (x1 - x0)))
	var slots_canon := {}
	var keys := (res.room_slots as Dictionary).keys()
	keys.sort()
	for k in keys:
		var arr: Array = []
		for s: Dictionary in res.room_slots[k]:
			arr.append([String(s.id), s.pos.x, s.pos.y, s.pos.z, String(s.floor), String(s.room)])
		slots_canon[String(k)] = arr
	var meta := {
		type = String(res.type),
		biome = String(res.biome),
		culture = String(res.culture),
		variant = String(res.variant),
		door = [res.door_world_pos.x, res.door_world_pos.y, res.door_world_pos.z],
		facing = [res.door_facing.x, res.door_facing.y, res.door_facing.z],
		floors = (res.floors as Array).map(func(f: Dictionary) -> Array: return [String(f.id), f.y, f.rect.position.x, f.rect.position.y, f.rect.size.x, f.rect.size.y]),
		stairs = (res.stair_links as Array).map(func(s: Dictionary) -> Array: return [String(s.from_floor), String(s.to_floor), s.foot.x, s.foot.y, s.foot.z, s.top.x, s.top.y, s.top.z, s.width]),
		slots = slots_canon,
		dark_anchors = (res.dark_anchors as Array).map(func(d: Dictionary) -> Array: return [String(d.id), d.min_p.x, d.min_p.y, d.min_p.z, d.max_p.x, d.max_p.y, d.max_p.z]),
	}
	ctx.update(RealmRng.canonical_json(meta).to_utf8_buffer())
	return ctx.finish().hex_encode()


# ===================================================================== build state

class _BuildState:
	var vol: VoxelVolume
	var pal: VoxelPalette
	var prof: Dictionary
	var plan: Dictionary
	var origin: Vector3i
	var lot: Vector3i
	var host: InteriorHost
	var kit: BedroomKit
	var mats: Dictionary

	var door_world_pos: Vector3i
	var door_facing := Vector3i(0, 0, 1)
	var floors: Array = []
	var stair_links: Array = []
	var room_slots := {
		work = [],
		sleep = [],
		shrine = [],
		shop = [],
		guard = [],
		throne = [],
	}
	var dark_anchors: Array = []
	var anchors := {}
	var ops_placed: Array = []
	var lights: Array = []
	var cutaway_y := 38

	func _init(v: VoxelVolume, p: VoxelPalette, pr: Dictionary, pl: Dictionary, o: Vector3i, ls: Vector3i) -> void:
		vol = v
		pal = p
		prof = pr
		plan = pl
		origin = o
		lot = ls
		mats = pr.materials
		host = InteriorHost.new(v, M4BiomeData.aliased_palette(p))
		host.pieces = pl.get("pieces")
		kit = M4StructureBuilder._M4Kit.new(host)
		door_world_pos = o + Vector3i(ls.x / 2, 0, ls.z - 6)

	func wp(lx: int, ly: int, lz: int) -> Vector3i:
		return origin + Vector3i(lx, ly, lz)

	func in_lot(p: Vector3i) -> bool:
		return p.x >= origin.x and p.x < origin.x + lot.x \
			and p.z >= origin.z and p.z < origin.z + lot.z \
			and p.y >= origin.y - GROUND_PAD_DEPTH and p.y < origin.y + lot.y

	func in_any_dark_anchor(p: Vector3i) -> bool:
		for da: Dictionary in dark_anchors:
			var mn: Vector3i = da.min_p
			var mx: Vector3i = da.max_p
			if p.x >= mn.x and p.x <= mx.x and p.y >= mn.y and p.y <= mx.y and p.z >= mn.z and p.z <= mx.z:
				return true
		return false

	func put_w(p: Vector3i, id: int) -> void:
		if not in_lot(p):
			return
		var sz := vol.get_size()
		if p.x < 0 or p.y < 0 or p.z < 0 or p.x >= sz.x or p.y >= sz.y or p.z >= sz.z:
			return
		if is_instance_valid(host.pieces):
			host.pieces.note(p, vol.get_voxel(p.x, p.y, p.z), id)
		vol.set_voxel(p.x, p.y, p.z, id)

	func put_dark(da: Dictionary, p: Vector3i, id: int) -> void:
		var mn: Vector3i = da.min_p
		var mx: Vector3i = da.max_p
		if p.x < mn.x or p.x > mx.x or p.y < mn.y or p.y > mx.y or p.z < mn.z or p.z > mx.z:
			return
		put_w(p, id)

	func register_dark_anchor(id: StringName, kind: StringName, local_min: Vector3i, local_max: Vector3i, local_center: Vector3i) -> Dictionary:
		var p0 := wp(mini(local_min.x, local_max.x), mini(local_min.y, local_max.y), mini(local_min.z, local_max.z))
		var p1 := wp(maxi(local_min.x, local_max.x), maxi(local_min.y, local_max.y), maxi(local_min.z, local_max.z))
		var da := {
			id = id,
			kind = kind,
			min_p = p0,
			max_p = p1,
			center = wp(local_center.x, local_center.y, local_center.z),
			bounds = AABB(Vector3(p0), Vector3(p1 - p0 + Vector3i.ONE)),
		}
		dark_anchors.append(da)
		return da

	func put_g(lx: int, ly: int, lz: int, group: StringName, idx := -1) -> void:
		var g: StringName = group if pal.groups.has(group) else mats.get(group, &"stone")
		if not pal.groups.has(g):
			g = &"stone"
		var p := wp(lx, ly, lz)
		var arr: Array = pal.groups[g]
		var id: int = arr[clampi(idx, 0, arr.size() - 1)] if idx >= 0 else pal.pick(g, p.x, p.y, p.z)
		put_w(p, id)

	func clear_box(a: Vector3i, b: Vector3i) -> void:
		var vsz := vol.get_size()
		var lx0 := mini(a.x, b.x)
		var ly0 := mini(a.y, b.y)
		var lz0 := mini(a.z, b.z)
		var lx1 := maxi(a.x, b.x)
		var ly1 := maxi(a.y, b.y)
		var lz1 := maxi(a.z, b.z)
		if lx1 < 0 or lx0 >= lot.x or ly1 < -GROUND_PAD_DEPTH or ly0 >= lot.y or lz1 < 0 or lz0 >= lot.z:
			return
		var x0 := clampi(origin.x + lx0, maxi(0, origin.x), mini(vsz.x, origin.x + lot.x) - 1)
		var y0 := clampi(origin.y + ly0, maxi(0, origin.y - GROUND_PAD_DEPTH), mini(vsz.y, origin.y + lot.y) - 1)
		var z0 := clampi(origin.z + lz0, maxi(0, origin.z), mini(vsz.z, origin.z + lot.z) - 1)
		var x1 := clampi(origin.x + lx1, maxi(0, origin.x), mini(vsz.x, origin.x + lot.x) - 1)
		var y1 := clampi(origin.y + ly1, maxi(0, origin.y - GROUND_PAD_DEPTH), mini(vsz.y, origin.y + lot.y) - 1)
		var z1 := clampi(origin.z + lz1, maxi(0, origin.z), mini(vsz.z, origin.z + lot.z) - 1)
		if x0 <= x1 and y0 <= y1 and z0 <= z1:
			vol.fill_box(Vector3i(x0, y0, z0), Vector3i(x1, y1, z1), 0)

	func fill_box_g(a: Vector3i, b: Vector3i, group: StringName, idx := -1) -> void:
		if idx >= 0:
			var g: StringName = group if pal.groups.has(group) else mats.get(group, &"stone")
			if not pal.groups.has(g):
				g = &"stone"
			var arr: Array = pal.groups[g]
			var id: int = arr[clampi(idx, 0, arr.size() - 1)]
			var vsz := vol.get_size()
			var lx0 := mini(a.x, b.x)
			var ly0 := mini(a.y, b.y)
			var lz0 := mini(a.z, b.z)
			var lx1 := maxi(a.x, b.x)
			var ly1 := maxi(a.y, b.y)
			var lz1 := maxi(a.z, b.z)
			if lx1 < 0 or lx0 >= lot.x or ly1 < -GROUND_PAD_DEPTH or ly0 >= lot.y or lz1 < 0 or lz0 >= lot.z:
				return
			var x0 := clampi(origin.x + lx0, maxi(0, origin.x), mini(vsz.x, origin.x + lot.x) - 1)
			var y0 := clampi(origin.y + ly0, maxi(0, origin.y - GROUND_PAD_DEPTH), mini(vsz.y, origin.y + lot.y) - 1)
			var z0 := clampi(origin.z + lz0, maxi(0, origin.z), mini(vsz.z, origin.z + lot.z) - 1)
			var x1 := clampi(origin.x + lx1, maxi(0, origin.x), mini(vsz.x, origin.x + lot.x) - 1)
			var y1 := clampi(origin.y + ly1, maxi(0, origin.y - GROUND_PAD_DEPTH), mini(vsz.y, origin.y + lot.y) - 1)
			var z1 := clampi(origin.z + lz1, maxi(0, origin.z), mini(vsz.z, origin.z + lot.z) - 1)
			if x0 <= x1 and y0 <= y1 and z0 <= z1:
				vol.fill_box(Vector3i(x0, y0, z0), Vector3i(x1, y1, z1), id)
			return
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					put_g(x, y, z, group, idx)

	func fill_stone_box(a: Vector3i, b: Vector3i, group := &"") -> void:
		var g: StringName = group if (group != &"" and pal.groups.has(group)) else mats.stone
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					var p := wp(x, y, z)
					var id: int
					if str(prof.masonry) == "rubble":
						id = Masonry.rubble(pal, p.x, p.y, p.z, g)
					elif (str(prof.masonry) == "brick" or str(g) == "brick") and pal.groups.has(&"mortar"):
						id = Masonry.brick(pal, p.x, p.y, p.z, g)
					elif pal.groups.has(&"mortar"):
						id = Masonry.ashlar(pal, p.x, p.y, p.z, g)
					else:
						id = pal.pick(g, p.x, p.y, p.z)
					put_w(p, id)

	func fill_timber_box(a: Vector3i, b: Vector3i, vertical: bool, group := &"") -> void:
		var g: StringName = group if (group != &"" and pal.groups.has(group)) else mats.timber
		var arr: Array = pal.groups[g]
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					var p := wp(x, y, z)
					var n := VoxelVolume.hash3(p.x, p.y / 5 if vertical else p.y, p.z) if vertical else VoxelVolume.hash3(p.x / 5, p.y, p.z / 5)
					var idx := 0 if n > 0.75 else (mini(2, arr.size() - 1) if n < 0.12 else mini(1, arr.size() - 1))
					put_w(p, arr[idx])

	func fill_ground_pad(surface_group := &"") -> void:
		var top_g: StringName = surface_group if surface_group != &"" else mats.ground
		var sub_g: StringName = mats.sub
		var sub_id: int = pal.groups[sub_g][0] if pal.groups.has(sub_g) else 1
		var vsz := vol.get_size()
		var x0 := clampi(origin.x, 0, vsz.x - 1)
		var x1 := clampi(origin.x + lot.x - 1, 0, vsz.x - 1)
		var z0 := clampi(origin.z, 0, vsz.z - 1)
		var z1 := clampi(origin.z + lot.z - 1, 0, vsz.z - 1)
		var y_bot := clampi(origin.y - GROUND_PAD_DEPTH, 0, vsz.y - 1)
		var y_sub := clampi(origin.y - 2, 0, vsz.y - 1)
		if x0 <= x1 and z0 <= z1 and y_bot <= y_sub:
			vol.fill_box(Vector3i(x0, y_bot, z0), Vector3i(x1, y_sub, z1), sub_id)
		var top_y := origin.y - 1
		if top_y >= 0 and top_y < vsz.y:
			for lz in range(0, lot.z):
				var wz := origin.z + lz
				if wz < 0 or wz >= vsz.z:
					continue
				for lx in range(0, lot.x):
					var wx := origin.x + lx
					if wx >= 0 and wx < vsz.x:
						vol.set_voxel(wx, top_y, wz, pal.ppick(top_g, wx, top_y, wz, 6.0))

	func paint_path(x0: int, z0: int, x1: int, z1: int, group := &"") -> void:
		var pg: StringName = group if group != &"" else mats.path
		for lz in range(mini(z0, z1), maxi(z0, z1) + 1):
			for lx in range(mini(x0, x1), maxi(x0, x1) + 1):
				var p := wp(lx, -1, lz)
				put_w(p, pal.ppick(pg, p.x, p.y, p.z, 5.0))

	func add_slot(kind: StringName, id: StringName, world_pos: Vector3i, floor_id: StringName, room_name: StringName, facing := Vector3i(0, 0, 1), op_ref := &"") -> void:
		if not room_slots.has(kind):
			room_slots[kind] = []
		room_slots[kind].append({
			id = id,
			pos = world_pos,
			floor = floor_id,
			room = room_name,
			facing = facing,
			op = op_ref,
		})

	func add_light(world_pos: Vector3, kind := &"LAMP", energy := 1.4, rng := 6.0) -> void:
		lights.append({pos = world_pos, kind = kind, energy = energy, range = rng})

	func place_m12(op_name: StringName, local_pos: Vector3i, opts: Dictionary = {}) -> Dictionary:
		var o := opts.duplicate(true)
		if not o.has("materials"):
			o["materials"] = mats
		if not o.has("seed"):
			o["seed"] = int(plan.seed) + ops_placed.size() * 97
		var res := M12GrandSacredOps.place(op_name, vol, pal, wp(local_pos.x, local_pos.y, local_pos.z), o)
		ops_placed.append(res)
		_collect_op_lights(res)
		return res

	func place_m8(op_name: StringName, local_pos: Vector3i, opts: Dictionary = {}) -> Dictionary:
		var o := opts.duplicate(true)
		if not o.has("materials"):
			o["materials"] = mats
		if not o.has("seed"):
			o["seed"] = int(plan.seed) + ops_placed.size() * 97
		var res := M8CityOps.place(op_name, vol, pal, wp(local_pos.x, local_pos.y, local_pos.z), o)
		ops_placed.append(res)
		_collect_op_lights(res)
		return res

	func place_m5(op_name: StringName, local_pos: Vector3i, opts: Dictionary = {}) -> Dictionary:
		var o := opts.duplicate(true)
		if not o.has("materials"):
			o["materials"] = mats
		if not o.has("seed"):
			o["seed"] = int(plan.seed) + ops_placed.size() * 97
		var res := M5Ops.place(op_name, vol, pal, wp(local_pos.x, local_pos.y, local_pos.z), o)
		ops_placed.append(res)
		_collect_op_lights(res)
		return res

	func place_m4(op_name: StringName, local_pos: Vector3i, opts: Dictionary = {}) -> Dictionary:
		var o := opts.duplicate(true)
		if not o.has("materials"):
			o["materials"] = mats
		if not o.has("seed"):
			o["seed"] = int(plan.seed) + ops_placed.size() * 97
		var res := M4Ops.place(op_name, vol, pal, wp(local_pos.x, local_pos.y, local_pos.z), o)
		ops_placed.append(res)
		_collect_op_lights(res)
		return res

	func _collect_op_lights(res: Dictionary) -> void:
		if res.has("anchors"):
			var a: Dictionary = res.anchors
			if a.has(&"light"):
				var lt: Dictionary = a[&"light"]
				add_light(Vector3(lt.pos), lt.kind, 1.8, 7.0)
			elif a.has(&"lamp"):
				add_light(Vector3(a[&"lamp"]), &"COLD" if (prof.is_underground or plan.dark) else &"LAMP", 1.2, 5.5)

	func finalize() -> Dictionary:
		for lp: Variant in host.anchors.get(&"lamps", []):
			if lp is Vector3:
				add_light(lp, &"COLD" if (prof.is_underground or plan.dark) else &"LAMP", 1.1, 5.0)
		for cp: Variant in host.anchors.get(&"candles", []):
			if cp is Vector3:
				add_light(cp, &"LAMP", 0.55, 3.0)
		var fp := Rect2i(origin.x, origin.z, lot.x, lot.z)
		var bnd := AABB(Vector3(origin.x, origin.y - GROUND_PAD_DEPTH, origin.z), Vector3(lot.x, lot.y + GROUND_PAD_DEPTH, lot.z))
		var res := {
			type = plan.type,
			group = plan.group,
			role = plan.role,
			dark = plan.dark,
			biome = plan.biome,
			culture = prof.culture,
			variant = plan.variant,
			seed = int(plan.seed),
			wealth = plan.wealth,
			condition = int(plan.condition),
			gore_level = plan.gore_level,
			door_world_pos = door_world_pos,
			door_facing = door_facing,
			floors = floors,
			stair_links = stair_links,
			room_slots = room_slots,
			dark_anchors = dark_anchors,
			footprint = fp,
			bounds = bnd,
			lot_origin = origin,
			lot_size = lot,
			anchors = anchors,
			ops_placed = ops_placed,
			lights = lights,
			palette = pal,
			cutaway_y = cutaway_y,
		}
		res["hash"] = M12GrandSacredBuilder._compute_world_hash(vol, origin, lot, res)
		return res


# ===================================================================== shared architectural helpers

static func build_straight_stair(st: _BuildState, g_y: int, u_y: int, foot_x: int, z_lo: int, width: int,
		dir_x: int, wall_x0: int, wall_x1: int, wall_z0: int, wall_z1: int,
		from_floor := &"ground", to_floor := &"upper", going := STAIR_GOING,
		cut_deck := true, upper_balustrade := true, stone_stair := false) -> Dictionary:
	if is_instance_valid(st.host.pieces):
		st.host.pieces.foot(Vector3i(foot_x - dir_x * 8, g_y, z_lo + 8))
	var rise_total := u_y - g_y
	var n_risers := ceili(float(rise_total) / float(STAIR_RISER))
	var riser := float(rise_total) / float(n_risers)
	var m_treads := n_risers - 1
	var W := width
	var z_hi := z_lo + W - 1
	var run := m_treads * going
	var end_x := foot_x + dir_x * (run - 1)
	var x_lo := mini(foot_x, end_x)
	var x_hi := maxi(foot_x, end_x)
	var timber_g: StringName = st.mats.stone if stone_stair else st.mats.timber
	var plank_g: StringName = st.mats.cobble if stone_stair else st.mats.plank

	var cut_x0 := maxi(mini(x_lo, foot_x - dir_x * 4), wall_x0 + 1)
	var cut_x1 := mini(maxi(x_hi, foot_x - dir_x * 4), wall_x1 - 1)
	if cut_deck:
		for y in range(u_y - 3, u_y + 38):
			for z in range(z_lo, z_hi + 1):
				for x in range(cut_x0, cut_x1 + 1):
					st.put_w(Vector3i(x, y, z), 0)

	var path: Array = []
	for k in range(0, m_treads):
		var ty := g_y + roundi(float(k + 1) * riser)
		for g in range(0, going):
			var tx := foot_x + dir_x * (k * going + g)
			if g == going / 2:
				path.append(Vector3i(tx, ty, z_lo + W / 2))
			for z in range(z_lo, z_hi + 1):
				for y in range(g_y, ty):
					var is_top := y == ty - 1
					var is_side := z == z_lo or z == z_hi
					var grp := plank_g if is_top else timber_g
					var p := Vector3i(tx, y, z)
					st.put_w(p, st.pal.pick(grp, p.x, p.y, p.z) if is_top else st.pal.groups[grp][0 if is_side else mini(1, int(st.pal.groups[grp].size()) - 1)])

	for side_z: int in [z_lo - 1, z_hi + 1]:
		if side_z <= wall_z0 or side_z >= wall_z1:
			continue
		var prev_rail_y := -1
		var prev_mid_y := -1
		for x in range(x_lo, x_hi + 1):
			var dist_f := absi(x - foot_x)
			if dist_f <= 1:
				continue
			var k_step := clampi(dist_f / going, 0, m_treads - 1)
			var tread_y := g_y + roundi(float(k_step + 1) * riser)
			var rail_y := mini(u_y - 1, tread_y + 9)
			var mid_y := mini(u_y - 2, tread_y + 4)
			var is_post := dist_f == 2 or posmod(dist_f, going) == 0 or x == x_hi or x == x_lo
			for y in range(g_y, tread_y):
				var trim := y == tread_y - 1 or y == g_y
				st.put_w(Vector3i(x, y, side_z), st.pal.groups[timber_g][0 if trim else mini(1, int(st.pal.groups[timber_g].size()) - 1)])
			if is_post:
				for y in range(tread_y, rail_y + 1):
					st.put_w(Vector3i(x, y, side_z), st.pal.groups[timber_g][0])
			else:
				st.put_w(Vector3i(x, rail_y, side_z), st.pal.groups[timber_g][0])
				st.put_w(Vector3i(x, mid_y, side_z), st.pal.groups[plank_g][mini(1, int(st.pal.groups[plank_g].size()) - 1)])
				if prev_rail_y >= 0 and prev_rail_y != rail_y:
					for y in range(mini(prev_rail_y, rail_y), maxi(prev_rail_y, rail_y) + 1):
						st.put_w(Vector3i(x, y, side_z), st.pal.groups[timber_g][0])
				if prev_mid_y >= 0 and prev_mid_y != mid_y:
					for y in range(mini(prev_mid_y, mid_y), maxi(prev_mid_y, mid_y) + 1):
						st.put_w(Vector3i(x, y, side_z), st.pal.groups[plank_g][mini(1, int(st.pal.groups[plank_g].size()) - 1)])
			prev_rail_y = rail_y
			prev_mid_y = mid_y

	var arr_x := foot_x + dir_x * run
	if upper_balustrade:
		for side_z: int in [z_lo - 1, z_hi + 1]:
			if side_z <= wall_z0 or side_z >= wall_z1:
				continue
			for x in range(cut_x0, cut_x1 + 1):
				var post := x == cut_x0 or x == cut_x1 or posmod(x - cut_x0, 8) == 0
				if post:
					for y in range(u_y, u_y + 14):
						st.put_w(Vector3i(x, y, side_z), st.pal.groups[timber_g][0])
				else:
					st.put_w(Vector3i(x, u_y + 7, side_z), st.pal.groups[plank_g][mini(1, int(st.pal.groups[plank_g].size()) - 1)])
					st.put_w(Vector3i(x, u_y + 13, side_z), st.pal.groups[timber_g][0])
		var back_rail_x := cut_x0 - 1 if dir_x > 0 else cut_x1 + 1
		if back_rail_x > wall_x0 and back_rail_x < wall_x1:
			for z in range(z_lo - 1, z_hi + 2):
				if z <= wall_z0 or z >= wall_z1:
					continue
				var post := z == z_lo - 1 or z == z_hi + 1 or posmod(z - z_lo, 8) == 0
				if post:
					for y in range(u_y, u_y + 14):
						st.put_w(Vector3i(back_rail_x, y, z), st.pal.groups[timber_g][0])
				else:
					st.put_w(Vector3i(back_rail_x, u_y + 7, z), st.pal.groups[plank_g][mini(1, int(st.pal.groups[plank_g].size()) - 1)])
					st.put_w(Vector3i(back_rail_x, u_y + 13, z), st.pal.groups[timber_g][0])

	var foot_pos := Vector3i(foot_x - dir_x * 5, g_y, z_lo + W / 2)
	var top_pos := Vector3i(arr_x + dir_x * 4, u_y, z_lo + W / 2)
	var link := {
		from_floor = from_floor,
		to_floor = to_floor,
		foot = foot_pos,
		top = top_pos,
		width = W,
		riser = riser,
		going = going,
		steps = n_risers,
		dir = Vector3i(dir_x, 0, 0),
		well = Rect2i(cut_x0, z_lo, cut_x1 - cut_x0 + 1, W),
		path = path,
	}
	st.stair_links.append(link)
	return link


static func build_entry_steps(st: _BuildState, cx: int, wall_z: int, half_w: int, floor_y: int, mat_g := &"") -> void:
	var g: StringName = mat_g if mat_g != &"" else st.mats.stone
	if floor_y <= 0:
		return
	var n_risers := ceili(float(floor_y) / 4.0)
	var m_steps := n_risers - 1
	for k in range(0, m_steps):
		var sy := floor_y - (k + 1) * 4
		if sy <= 0:
			break
		var z0 := wall_z + 1 + k * 5
		var z1 := z0 + 4
		st.fill_stone_box(Vector3i(cx - half_w, -1, z0), Vector3i(cx + half_w, sy - 1, z1), g)


static func carve_stone_arch_door(st: _BuildState, cx: int, base_y: int, z0: int, z1: int, half_w: int, clear_h: int,
		stone_g := &"", open_gate := true) -> void:
	var sg: StringName = stone_g if stone_g != &"" else st.mats.stone
	st.clear_box(Vector3i(cx - half_w, base_y, z0 - 1), Vector3i(cx + half_w, base_y + clear_h - 1, z1 + 1))
	st.fill_stone_box(Vector3i(cx - half_w - 2, base_y, z0), Vector3i(cx - half_w - 1, base_y + clear_h + 2, z1 + 1), sg)
	st.fill_stone_box(Vector3i(cx + half_w + 1, base_y, z0), Vector3i(cx + half_w + 2, base_y + clear_h + 2, z1 + 1), sg)
	st.fill_stone_box(Vector3i(cx - half_w - 2, base_y + clear_h, z0), Vector3i(cx + half_w + 2, base_y + clear_h + 3, z1 + 1), sg)
	st.fill_box_g(Vector3i(cx - 1, base_y + clear_h + 1, z1 + 1), Vector3i(cx + 1, base_y + clear_h + 4, z1 + 2), sg, 3)
	if open_gate:
		var gx := cx - half_w
		for y in range(base_y, base_y + clear_h - 2):
			for dz in range(0, 6):
				if y == base_y + 2 or y == base_y + clear_h / 2 or y == base_y + clear_h - 3 or dz == 0 or dz == 5:
					st.put_g(gx, y, z0 - 1 - dz, &"iron", 0)


static func wall_banner(st: _BuildState, lx: int, top_y: int, lz: int, half_w: int, h: int, cloth_g := &"rug", trim_g := &"gold") -> void:
	st.fill_box_g(Vector3i(lx - half_w - 1, top_y, lz), Vector3i(lx + half_w + 1, top_y, lz), &"iron", 0)
	for dy in range(1, h + 1):
		var y := top_y - dy
		var w := half_w if dy < h - 2 else maxi(0, half_w - (dy - (h - 2)))
		for dx in range(-w, w + 1):
			var edge := absi(dx) == w or dy == h - 2
			st.put_g(lx + dx, y, lz, trim_g if edge else cloth_g, 1 if edge else 0)


static func ceiling_lantern(st: _BuildState, lx: int, ceil_y: int, lz: int, floor_y: int, cold := false) -> void:
	var bot_y := maxi(floor_y + 34, ceil_y - 10)
	if bot_y + 3 > ceil_y:
		return
	for y in range(bot_y + 3, ceil_y + 1):
		st.put_g(lx, y, lz, &"iron", 0)
	st.fill_box_g(Vector3i(lx - 1, bot_y, lz - 1), Vector3i(lx + 1, bot_y + 3, lz + 1), &"iron", 0)
	st.put_g(lx, bot_y + 1, lz, &"coldlamp" if cold else &"lamp", 0)
	st.put_g(lx, bot_y + 2, lz, &"coldlamp" if cold else &"lamp", 0)
	st.add_light(Vector3(st.wp(lx, bot_y + 1, lz)), &"COLD" if cold else &"LAMP", 1.3, 6.0)


static func pallet_bed(st: _BuildState, lx: int, fy: int, lz: int, along_x := true) -> void:
	st.host.open(&"pallet_bed")
	var frame_g: StringName = st.mats.timber
	if along_x:
		st.fill_timber_box(Vector3i(lx, fy, lz), Vector3i(lx + 15, fy + 1, lz + 8), false, frame_g)
		st.fill_box_g(Vector3i(lx + 1, fy + 2, lz + 1), Vector3i(lx + 14, fy + 3, lz + 7), &"quilt", 0)
		st.fill_box_g(Vector3i(lx + 1, fy + 3, lz + 1), Vector3i(lx + 4, fy + 4, lz + 7), &"linen", 0)
	else:
		st.fill_timber_box(Vector3i(lx, fy, lz), Vector3i(lx + 8, fy + 1, lz + 15), false, frame_g)
		st.fill_box_g(Vector3i(lx + 1, fy + 2, lz + 1), Vector3i(lx + 7, fy + 3, lz + 14), &"quilt", 0)
		st.fill_box_g(Vector3i(lx + 1, fy + 3, lz + 1), Vector3i(lx + 7, fy + 4, lz + 4), &"linen", 0)
	st.host.close()


static func build_pointed_spire(st: _BuildState, cx: int, base_y: int, cz: int, rad: int, spire_h: int,
		roof_g: StringName, finial_g := &"gold", cross := true) -> void:
	for dy in range(0, spire_h + 1):
		var t := float(dy) / float(maxi(1, spire_h))
		var r := maxi(0, roundi(float(rad) * (1.0 - t)))
		st.fill_box_g(Vector3i(cx - r, base_y + dy, cz - r), Vector3i(cx + r, base_y + dy, cz + r), roof_g, dy % 2)
	var top := base_y + spire_h
	st.fill_box_g(Vector3i(cx, top + 1, cz), Vector3i(cx, top + 7, cz), finial_g, 1)
	if cross:
		st.fill_box_g(Vector3i(cx - 2, top + 4, cz), Vector3i(cx + 2, top + 4, cz), finial_g, 1)
	else:
		st.fill_box_g(Vector3i(cx + 1, top + 4, cz), Vector3i(cx + 4, top + 6, cz), st.mats.ribbon, 0)


static func build_ribbed_dome(st: _BuildState, cx: int, base_y: int, cz: int, rad: int, dome_h: int,
		shell_g: StringName, rib_g: StringName, finial_g := &"gold") -> void:
	for dy in range(0, dome_h + 1):
		var t := float(dy) / float(maxi(1, dome_h))
		var dr := maxi(2, roundi(float(rad) * sqrt(maxf(0.0, 1.0 - t * t))))
		for lz in range(-dr, dr + 1):
			for lx in range(-dr, dr + 1):
				if lx * lx + lz * lz <= dr * dr + 2:
					var rib := absi(lx) <= 1 or absi(lz) <= 1 or absi(absi(lx) - absi(lz)) <= 1
					st.put_g(cx + lx, base_y + dy, cz + lz, rib_g if rib else shell_g, 0 if rib else 1)
	var top := base_y + dome_h
	st.fill_box_g(Vector3i(cx - 2, top + 1, cz - 2), Vector3i(cx + 2, top + 3, cz + 2), finial_g, 1)
	st.fill_box_g(Vector3i(cx, top + 4, cz), Vector3i(cx, top + 11, cz), finial_g, 1)


# ===================================================================== 1. ARENA (Flagship Monument!)

static func _build_arena(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var cob_g: StringName = st.mats.cobble
	var sand_g: StringName = &"sand" if st.pal.groups.has(&"sand") else st.mats.path
	var rib_g: StringName = st.mats.ribbon
	var mid_x := 72
	var cz := 54
	var rx := 58.0
	var rz := 44.0
	var u_y := 32

	# Broad cobbled amphitheatre plaza approach & sandy central combat floor
	st.paint_path(mid_x - 16, 94, mid_x + 16, st.lot.z - 2, cob_g)
	st.paint_path(12, 98, 132, 128, cob_g)

	# Monumental Two-Tier Elliptical Roman Amphitheatre Shell (rx=58, rz=44, centered (72,54), height = 64!)
	for lz in range(8, 102):
		for lx in range(12, 133):
			var nx := float(lx - mid_x) / rx
			var nz := float(lz - cz) / rz
			var d := sqrt(nx * nx + nz * nz)
			if d > 1.03:
				continue
			if d <= 0.56:
				# Flat sandy gladiatorial combat pit (y = -1 -> stand y = 0, open sky!)
				st.put_g(lx, -1, lz, sand_g, -1)
				continue
			# Leave wide clear South Gladiatorial Portal (lx = 62..82, lz > cz)
			var in_portal := lz > cz and absi(lx - mid_x) <= 10
			# Stepped interior seating tiers rising cleanly from d=0.56 -> d=0.90 (y = 0..36)
			var is_outer := d >= 0.89
			if is_outer:
				var wall_top := 64
				for y in range(-4, wall_top + 1):
					if in_portal and y >= 0 and y < 36:
						continue
					# Two-tier classical arched exterior arcade bays (1F y=8..24, 2F y=36..52)
					var ang := atan2(nz, nx)
					var bay := posmod(int(floor((ang + PI) * 16.0 / TAU)), 2)
					var in_arcade := (not in_portal) and d >= 0.94 and bay == 1 and ((y >= 8 and y <= 24) or (y >= 36 and y <= 52))
					if in_arcade:
						continue
					if y == 31 or y == 63 or y == 64:
						st.put_g(lx, y, lz, st_g, 3)
					else:
						st.fill_stone_box(Vector3i(lx, y, lz), Vector3i(lx, y, lz), st_g)
			else:
				if in_portal:
					st.put_g(lx, -1, lz, cob_g, -1)
					st.fill_stone_box(Vector3i(lx, 36, lz), Vector3i(lx, 44, lz), st_g)
				else:
					var tier_f := clampf((d - 0.56) / 0.33, 0.0, 1.0)
					var tier_idx := int(floor(tier_f * 5.0))
					var th := 10 + tier_idx * 5
					st.fill_stone_box(Vector3i(lx, -2, lz), Vector3i(lx, th - 1, lz), st_g)
					st.put_g(lx, th, lz, cob_g, 0)

	# North Imperial Spectator Loggia Box & Tiered Seating Accent (M12GrandSacredOps.arena_tiered_seating!)
	st.place_m12(&"arena_tiered_seating", Vector3i(mid_x, 0, 22), {facing = Vector3i(0, 0, 1), half_w = 18, tiers = 3, loggia = true})

	# Monumental South Gladiatorial Portcullis Archway (clear 21 x 36 straight into arena sand!)
	st.place_m8(&"portcullis_arch", Vector3i(mid_x, 0, 96), {facing = Vector3i(0, 0, 1), half_open = 10, clear_h = 36, depth = 10})
	st.clear_box(Vector3i(mid_x - 10, 0, 76), Vector3i(mid_x + 10, 35, 106))
	st.paint_path(mid_x - 10, 78, mid_x + 10, 106, sand_g)

	# Heraldic Arena Victory Standards atop North & South rims
	for bx: int in [mid_x - 18, mid_x + 18]:
		wall_banner(st, bx, 60, 99, 4, 20, rib_g, &"gold")
	# Asymmetric West Gladiators' Holding Cell Alcove & East Champion's Trophy Obelisk (4-way distinctness!)
	st.fill_stone_box(Vector3i(14, -2, 102), Vector3i(38, 28, 118), st_g)
	st.clear_box(Vector3i(18, 0, 106), Vector3i(34, 24, 118))
	for ix in range(19, 34, 3):
		st.fill_box_g(Vector3i(ix, 0, 117), Vector3i(ix, 24, 117), &"iron", 0)
	st.fill_stone_box(Vector3i(18, -2, 122), Vector3i(24, 36, 128), st_g)
	st.fill_box_g(Vector3i(20, 37, 124), Vector3i(22, 42, 126), &"gold", 1)

	# Exterior Grand Stone Concourse Stair along SE Plaza (0 -> u_y=32, 8 risers x 4, 7 treads x 5 = 35 run!)
	# Placed at lz=106..122 (strictly south of portcullis_arch lz<=102!) climbing onto East Concourse Deck (lx=118..138, lz=48..124)!
	st.fill_stone_box(Vector3i(118, -4, 48), Vector3i(138, u_y - 1, 124), st_g)
	st.fill_box_g(Vector3i(119, u_y - 1, 49), Vector3i(137, u_y - 1, 123), cob_g, -1)
	# Parapet rail along outer east rim of elevated spectator deck (keep stair arrival clear!)
	for lz in range(48, 125):
		st.fill_stone_box(Vector3i(137, u_y, lz), Vector3i(138, u_y + 9, lz), st_g)
	var sl := build_straight_stair(st, st.origin.y, st.origin.y + u_y,
			st.origin.x + 84, st.origin.z + 106, STAIR_WIDTH, 1,
			st.origin.x + 12, st.origin.x + 138, st.origin.z + 102, st.origin.z + 128,
			&"ground", &"concourse", STAIR_GOING, false, false, true)
	st.anchors[&"stair"] = sl

	# Arena perimeter fire braziers (clear of both south walkway 62..82 and SE stair lz=106..122!)
	for bp: Vector2i in [Vector2i(50, 114), Vector2i(96, 128)]:
		st.fill_stone_box(Vector3i(bp.x - 2, 0, bp.y - 2), Vector3i(bp.x + 2, 8, bp.y + 2), st_g)
		st.fill_box_g(Vector3i(bp.x - 1, 9, bp.y - 1), Vector3i(bp.x + 1, 11, bp.y + 1), &"ember", 0)
		st.add_light(Vector3(st.wp(bp.x, 13, bp.y)), &"FIRE", 1.4, 6.5)

	st.door_world_pos = st.wp(mid_x, 0, 96)
	st.anchors[&"gate_south"] = st.wp(mid_x, 0, 120)
	st.anchors[&"gate_north"] = st.wp(mid_x, 0, 74)
	st.floors = [
		{id = &"ground", name = &"arena_floor", y = st.origin.y, rect = Rect2i(st.origin.x + 48, st.origin.z + 40, 48, 34), rooms = [&"stage", &"auditorium"]},
		{id = &"concourse", name = &"spectator_gallery", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + 120, st.origin.z + 52, 16, 62), rooms = [&"auditorium"]},
	]
	st.add_slot(&"work", &"arena_champion", st.wp(mid_x, 0, 56), &"ground", &"stage", Vector3i(0, 0, 1))
	st.add_slot(&"guard", &"arena_gate_warden", st.wp(mid_x, 0, 116), &"ground", &"gaol_cell", Vector3i(0, 0, 1))
	st.add_slot(&"work", &"arena_herald", st.wp(128, u_y, 82), &"concourse", &"auditorium", Vector3i(-1, 0, 0))
	st.cutaway_y = 42


# ===================================================================== 2. LIBRARY (Flagship Monument!)

static func _build_library(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var trim_g: StringName = &"whitewash" if (not bool(st.prof.is_underground) and st.pal.groups.has(&"whitewash")) else st_g
	var roof_g: StringName = &"slate" if not bool(st.prof.is_underground) else &"drock"
	var dome_g: StringName = st.mats.copper
	var mid_x := 64
	var g_y := 4
	var u_y := 44
	var wall_top := 84
	var x0 := 14
	var x1 := 114
	var z0 := 12
	var z1 := 82

	# Grand cobbled scholar's court approach
	st.paint_path(mid_x - 14, z1 + 8, mid_x + 14, st.lot.z - 2, st.mats.cobble)

	# Raised Classical Masonry Podium (y = -8..3) + Ceremonial South Entry Steps
	st.fill_stone_box(Vector3i(x0 - 2, -8, z0 - 2), Vector3i(x1 + 2, g_y - 1, z1 + 10), st_g)
	st.fill_box_g(Vector3i(x0 + 3, g_y - 1, z0 + 3), Vector3i(x1 - 3, g_y - 1, z1 - 3), st.mats.floor, -1)
	st.fill_box_g(Vector3i(mid_x - 5, g_y - 1, z0 + 18), Vector3i(mid_x + 5, g_y - 1, z1 - 2), &"rug", 0)
	build_entry_steps(st, mid_x, z1 + 10, 14, g_y, st_g)

	# Heavy 2-Storey Classical Ashlar Library Walls + Arched Clerestory Lancet Windows
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x1, wall_top, z0 + 2), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z1 - 2), Vector3i(x1, wall_top, z1), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x0 + 2, wall_top, z1), st_g)
	st.fill_stone_box(Vector3i(x1 - 2, g_y, z0), Vector3i(x1, wall_top, z1), st_g)
	# Tall arched lancet reading windows along West, East & upper South facade
	for wz in range(26, 72, 16):
		st.fill_box_g(Vector3i(x0, g_y + 12, wz - 3), Vector3i(x0 + 1, g_y + 28, wz + 3), &"pane", 0)
		st.fill_box_g(Vector3i(x1 - 1, g_y + 12, wz - 3), Vector3i(x1, g_y + 28, wz + 3), &"pane", 0)
		st.fill_box_g(Vector3i(x0, u_y + 12, wz - 3), Vector3i(x0 + 1, u_y + 28, wz + 3), &"stained", 1)
		st.fill_box_g(Vector3i(x1 - 1, u_y + 12, wz - 3), Vector3i(x1, u_y + 28, wz + 3), &"stained", 1)
	for wx: int in [32, 64, 96]:
		st.fill_box_g(Vector3i(wx - 4, u_y + 12, z1 - 1), Vector3i(wx + 4, u_y + 28, z1), &"stained", 2)

	# Upper Scriptorium Floor Slab (y = u_y-2..u_y-1) & Classical Cornice Roof Slab (y = wall_top..wall_top+2)
	st.fill_stone_box(Vector3i(x0 + 2, u_y - 2, z0 + 2), Vector3i(x1 - 2, u_y - 1, z1 - 2), st_g)
	st.fill_box_g(Vector3i(x0 + 3, u_y - 1, z0 + 3), Vector3i(x1 - 3, u_y - 1, z1 - 3), st.mats.plank, -1)
	st.fill_stone_box(Vector3i(x0 - 2, wall_top, z0 - 2), Vector3i(x1 + 2, wall_top + 2, z1 + 2), trim_g)

	# Classical Colonnaded Front Portico & Triangular Pediment (lz = z1 + 7)
	st.place_m8(&"palace_colonnade", Vector3i(mid_x, g_y, z1 + 7), {facing = Vector3i(0, 0, 1), half_w = 38, col_h = 38, spacing = 14})
	for step in 14:
		var hw := 40 - step * 3
		if hw < 1:
			break
		st.fill_stone_box(Vector3i(mid_x - hw, g_y + 47 + step, z1 + 4), Vector3i(mid_x + hw, g_y + 47 + step, z1 + 9), trim_g)
	st.fill_box_g(Vector3i(mid_x - 3, g_y + 52, z1 + 10), Vector3i(mid_x + 3, g_y + 56, z1 + 10), &"gold", 1)

	# Pitched Classical Slate Roof (y = wall_top+3 .. 114) + Central Glazed Octagonal Scholar's Cupola (y = 110..146)!
	for step in 28:
		var ry := wall_top + 3 + step
		var rz0 := z0 - 1 + step
		var rz1 := z1 + 1 - step
		if rz0 > rz1:
			break
		st.fill_box_g(Vector3i(x0 - 2, ry, rz0), Vector3i(x1 + 2, ry, rz1), roof_g, step % 2)
		st.fill_stone_box(Vector3i(x0, ry, rz0 + 1), Vector3i(x0 + 2, ry, rz1 - 1), st_g)
		st.fill_stone_box(Vector3i(x1 - 2, ry, rz0 + 1), Vector3i(x1, ry, rz1 - 1), st_g)
	# Octagonal Rooftop Cupola Drum & Ribbed Verdigris-Copper Dome
	var dcz := (z0 + z1) / 2
	for y in range(106, 126):
		for dz in range(-12, 13):
			for dx in range(-12, 13):
				var d2 := dx * dx + dz * dz
				if d2 <= 148:
					var win := y >= 112 and y <= 122 and (absi(dx) <= 3 or absi(dz) <= 3) and d2 >= 100
					st.put_g(mid_x + dx, y, dcz + dz, &"lamp" if win else trim_g, 0)
	build_ribbed_dome(st, mid_x, 126, dcz, 12, 12, dome_g, &"gold", &"gold")

	# Asymmetric East Scholar's Statue on Plinth + West Chronicle Notice Board in Forecourt!
	st.fill_stone_box(Vector3i(98, -2, 98), Vector3i(106, 12, 106), st_g)
	st.fill_stone_box(Vector3i(100, 13, 100), Vector3i(104, 26, 104), trim_g)
	st.fill_box_g(Vector3i(101, 27, 101), Vector3i(103, 31, 103), &"gold", 1)
	st.place_m5(&"notice_board", Vector3i(28, 0, 102), {facing = Vector3i(0, 0, 1)})

	# Wide Arched South Grand Library Portal (clear 17 x 36!)
	carve_stone_arch_door(st, mid_x, g_y, z1 - 2, z1, 8, 36, st_g, false)

	# 1F Grand Reading Hall: Twin Scroll Alcoves (West & East), North 17-wide Oak Stair (4 -> 44)!
	st.place_m12(&"library_scroll_alcove", Vector3i(x0 + 9, g_y, 58), {facing = Vector3i(1, 0, 0), height = 34})
	st.place_m12(&"library_scroll_alcove", Vector3i(x1 - 9, g_y, 58), {facing = Vector3i(-1, 0, 0), height = 34})
	ceiling_lantern(st, mid_x, u_y - 3, 56, g_y, false)

	var sl := build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 41, st.origin.z + z0 + 4, STAIR_WIDTH, 1,
			st.origin.x + x0 + 2, st.origin.x + x1 - 2, st.origin.z + z0 + 2, st.origin.z + z1 - 2,
			&"ground", &"upper", STAIR_GOING, true, true, false)
	st.anchors[&"stair"] = sl

	# 2F Scriptorium Gallery & Rare-Tome Stacks (clear of stair well lx=37..86, lz=16..32!)
	st.place_m12(&"library_scroll_alcove", Vector3i(x0 + 9, u_y, 62), {facing = Vector3i(1, 0, 0), height = 34})
	st.kit.table(st.wp(mid_x - 8, u_y, 64), 16, 10, 12)
	st.kit.candle(st.wp(mid_x, u_y + 12, 68), 3)
	ceiling_lantern(st, mid_x, wall_top, 54, u_y, false)

	st.door_world_pos = st.wp(mid_x, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"reading_hall", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 18, st.origin.z + z0 + 24, 64, 42), rooms = [&"library", &"counting_room"]},
		{id = &"upper", name = &"scriptorium", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + x0 + 18, st.origin.z + z0 + 24, 64, 42), rooms = [&"library", &"scriptorium"]},
	]
	st.add_slot(&"work", &"library_head_archivist", st.wp(mid_x, g_y, 54), &"ground", &"library", Vector3i(0, 0, 1), &"library_scroll_alcove")
	st.add_slot(&"work", &"library_scribe", st.wp(mid_x + 24, u_y, 58), &"upper", &"scriptorium", Vector3i(-1, 0, 0))
	st.cutaway_y = 40


# ===================================================================== 3. AQUEDUCT (Flagship Monument!)

static func _build_aqueduct(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var cob_g: StringName = st.mats.cobble
	var wat_g: StringName = st.mats.water
	var roof_g: StringName = st.mats.roof if not bool(st.prof.is_underground) else &"slate"
	var mid_x := 74
	var u_y := 36

	# Broad cobbled Imperial Highway running straight North-South underneath the central arch!
	st.paint_path(mid_x - 12, 4, mid_x + 12, st.lot.z - 2, cob_g)

	# Shallow scenic valley river channel flowing North-South underneath the West arch (lx = 18..42)!
	for lz in range(4, st.lot.z - 4):
		for lx in range(18, 43):
			st.clear_box(Vector3i(lx, -1, lz), Vector3i(lx, 0, lz))
			st.put_g(lx, -2, lz, wat_g, -1)
			st.put_g(lx, -3, lz, st.mats.sub, 0)

	# Three Monumental Continuous Two-Tier Imperial Aqueduct Bays (M12GrandSacredOps.aqueduct_double_arch!)
	# Bay centers at lx = 30, 74, 118, lz = 56, half_w = 22 -> spans lx = 8..140, channel at y = 70..76!
	for bx: int in [30, 74, 118]:
		st.place_m12(&"aqueduct_double_arch", Vector3i(bx, 0, 56), {facing = Vector3i(0, 0, 1), half_w = 22, lower_h = 38, upper_h = 22})

	# Towering Flanking Castellum Aquae (Water-Distribution Settling Towers) at West & East ends!
	# West Castellum (lx = 4..14, h = 88) & Taller Asymmetric East Castellum Watch-Turret (lx = 134..144, h = 104)!
	st.fill_stone_box(Vector3i(4, -6, 48), Vector3i(14, 84, 64), st_g)
	st.fill_box_g(Vector3i(5, 70, 52), Vector3i(13, 73, 60), wat_g, -1)
	for step in 7:
		st.fill_box_g(Vector3i(3 + step, 85 + step, 47 + step), Vector3i(15 - step, 85 + step, 65 - step), roof_g, step % 2)

	st.fill_stone_box(Vector3i(134, -6, 48), Vector3i(144, 96, 64), st_g)
	st.fill_box_g(Vector3i(135, 70, 52), Vector3i(143, 73, 60), wat_g, -1)
	build_pointed_spire(st, 139, 97, 56, 6, 18, roof_g, &"gold", false)
	wall_banner(st, 139, 86, 65, 3, 18, st.mats.ribbon, &"gold")

	# Continuous Wide Elevated North Aqueduct Inspection Walkway (lx = 6..140, lz = 34..49 -> 13-vox clear walk 36..48!)
	# Supported cleanly by solid masonry piers at lx = 6..18, 48..56, 92..100, 128..140 (leaving central highway lx=60..88 100% open!)
	for px_pair: Array in [[6, 18], [48, 56], [92, 100], [128, 140]]:
		st.fill_stone_box(Vector3i(px_pair[0], -6, 34), Vector3i(px_pair[1], u_y - 1, 50), st_g)
	st.fill_stone_box(Vector3i(6, u_y - 3, 34), Vector3i(140, u_y - 1, 50), st_g)
	st.fill_box_g(Vector3i(7, u_y - 1, 35), Vector3i(139, u_y - 1, 49), cob_g, -1)
	# Safety parapet along north outer rim of inspection walkway (leaving landing opening lx = 6..22 clear!)
	for lx in range(23, 141):
		st.fill_stone_box(Vector3i(lx, u_y, 34), Vector3i(lx, u_y + 8, 35), st_g)

	# North-West 17-Wide Stone Service Stair climbing East-to-West from roadside (foot_x=56, y=0 -> arr_x=16, y=36)!
	# Runs along lz = 12..28, landing solidly on West Pier Deck lx = 6..16, lz = 12..50 (100% clear of central highway lx=62..86!)
	st.fill_stone_box(Vector3i(6, -4, 12), Vector3i(16, u_y - 1, 50), st_g)
	st.fill_box_g(Vector3i(7, u_y - 1, 13), Vector3i(16, u_y - 1, 49), cob_g, -1)
	var sl := build_straight_stair(st, st.origin.y, st.origin.y + u_y,
			st.origin.x + 56, st.origin.z + 12, STAIR_WIDTH, -1,
			st.origin.x + 4, st.origin.x + 142, st.origin.z + 8, st.origin.z + 32,
			&"ground", &"inspection_walk", STAIR_GOING, false, false, true)
	st.anchors[&"stair"] = sl

	# Ensure central highway arch underside has >= 35 clear headroom across lx = 62..86!
	st.clear_box(Vector3i(mid_x - 12, 0, 33), Vector3i(mid_x + 12, 32, 72))

	# Imperial Milestone Marker & Torch Bollards flanking South highway approach
	st.fill_stone_box(Vector3i(92, -1, 88), Vector3i(96, 16, 92), st_g)
	st.fill_box_g(Vector3i(93, 17, 89), Vector3i(95, 19, 91), &"ember", 0)
	st.add_light(Vector3(st.wp(94, 21, 90)), &"FIRE", 1.3, 6.0)

	st.door_world_pos = st.wp(mid_x, 0, 56)
	st.anchors[&"gate_south"] = st.wp(mid_x, 0, 96)
	st.anchors[&"gate_north"] = st.wp(mid_x, 0, 24)
	st.floors = [
		{id = &"ground", name = &"aqueduct_road", y = st.origin.y, rect = Rect2i(st.origin.x + 62, st.origin.z + 24, 24, 76), rooms = [&"aqueduct"]},
		{id = &"inspection_walk", name = &"inspection_ledge", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + 10, st.origin.z + 36, 126, 12), rooms = [&"aqueduct"]},
	]
	st.add_slot(&"guard", &"aqueduct_road_patrol", st.wp(mid_x, 0, 82), &"ground", &"aqueduct", Vector3i(0, 0, 1))
	st.add_slot(&"work", &"aqueduct_engineer", st.wp(mid_x, u_y, 42), &"inspection_walk", &"aqueduct", Vector3i(0, 0, 1))
	st.cutaway_y = 46


# ===================================================================== 4. CITADEL (Flagship Monument!)

static func _build_citadel(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var cob_g: StringName = st.mats.cobble
	var roof_g: StringName = &"slate" if not bool(st.prof.is_underground) else &"drock"
	var mid_x := 74
	var g_y := 4
	var u_y := 44
	var keep_top := 96

	# Broad paved conqueror's approach road & inner fortress courtyard
	st.paint_path(mid_x - 12, 4, mid_x + 12, st.lot.z - 2, cob_g)
	st.paint_path(18, 22, 130, 110, cob_g)

	# Outer Crenellated Citadel Curtain Ring (lx = 16..132, lz = 18..112, h = 42)
	var ox0 := 16
	var ox1 := 132
	var oz0 := 18
	var oz1 := 112
	for lx in range(ox0, ox1 + 1):
		var mer := posmod(lx, 10) < 6
		var mh := 42 if mer else 35
		if absi(lx - mid_x) > 10:
			st.fill_stone_box(Vector3i(lx, -6, oz0), Vector3i(lx, mh, oz0 + 4), st_g)
		if absi(lx - mid_x) > 14:
			st.fill_stone_box(Vector3i(lx, -6, oz1 - 4), Vector3i(lx, mh, oz1), st_g)
	for lz in range(oz0, oz1 + 1):
		var mer := posmod(lz, 10) < 6
		var mh := 42 if mer else 35
		st.fill_stone_box(Vector3i(ox0, -6, lz), Vector3i(ox0 + 4, mh, lz), st_g)
		st.fill_stone_box(Vector3i(ox1 - 4, -6, lz), Vector3i(ox1, mh, lz), st_g)

	# Four Iconic Angled Star-Bastions guarding the 4 citadel corners (M12GrandSacredOps.citadel_star_bastion!)
	st.place_m12(&"citadel_star_bastion", Vector3i(24, 0, 108), {facing = Vector3i(0, 0, 1), height = 34, radius = 12})
	st.place_m12(&"citadel_star_bastion", Vector3i(124, 0, 108), {facing = Vector3i(0, 0, 1), height = 34, radius = 12})
	st.place_m12(&"citadel_star_bastion", Vector3i(24, 0, 22), {facing = Vector3i(0, 0, -1), height = 34, radius = 12})
	st.place_m12(&"citadel_star_bastion", Vector3i(124, 0, 22), {facing = Vector3i(0, 0, -1), height = 34, radius = 12})

	# South Fortified Town-Gate Portcullis Arch (clear 21 x 36!) + North Field Sally-Gate Arch (clear 17 x 34!)
	st.place_m8(&"portcullis_arch", Vector3i(mid_x, 0, 110), {facing = Vector3i(0, 0, 1), half_open = 10, clear_h = 36, depth = 10})
	st.fill_stone_box(Vector3i(mid_x - 12, 34, oz0), Vector3i(mid_x + 12, 42, oz0 + 4), st_g)
	carve_stone_arch_door(st, mid_x, 0, oz0, oz0 + 4, 8, 34, st_g, false)

	# Commanding Inner Square Command Keep (lx = 34..114, lz = 28..84, g_y=4 -> u_y=44 -> keep_top=96 -> spires 156!)
	var ix0 := 34
	var ix1 := 114
	var iz0 := 28
	var iz1 := 84
	st.fill_stone_box(Vector3i(ix0 - 1, -8, iz0 - 1), Vector3i(ix1 + 1, g_y - 1, iz1 + 1), st_g)
	st.fill_box_g(Vector3i(ix0 + 3, g_y - 1, iz0 + 3), Vector3i(ix1 - 3, g_y - 1, iz1 - 3), st.mats.floor, -1)
	st.fill_stone_box(Vector3i(ix0, g_y, iz0), Vector3i(ix1, keep_top, iz0 + 3), st_g)
	st.fill_stone_box(Vector3i(ix0, g_y, iz1 - 3), Vector3i(ix1, keep_top, iz1), st_g)
	st.fill_stone_box(Vector3i(ix0, g_y, iz0), Vector3i(ix0 + 3, keep_top, iz1), st_g)
	st.fill_stone_box(Vector3i(ix1 - 3, g_y, iz0), Vector3i(ix1, keep_top, iz1), st_g)
	st.fill_stone_box(Vector3i(ix0 + 3, u_y - 2, iz0 + 3), Vector3i(ix1 - 3, u_y - 1, iz1 - 3), st_g)
	st.fill_box_g(Vector3i(ix0 + 4, u_y - 1, iz0 + 4), Vector3i(ix1 - 4, u_y - 1, iz1 - 4), st.mats.plank, -1)
	st.fill_stone_box(Vector3i(ix0 - 2, keep_top - 1, iz0 - 2), Vector3i(ix1 + 2, keep_top + 1, iz1 + 2), st_g)
	# Keep machicolated battlements + steep slate roof + 4 towering corner watch turrets!
	for lx in range(ix0 - 2, ix1 + 3):
		var mer := posmod(lx, 10) < 6
		st.fill_stone_box(Vector3i(lx, keep_top + 1, iz0 - 2), Vector3i(lx, keep_top + (15 if mer else 9), iz0), st_g)
		st.fill_stone_box(Vector3i(lx, keep_top + 1, iz1), Vector3i(lx, keep_top + (15 if mer else 9), iz1 + 2), st_g)
	for lz in range(iz0 - 2, iz1 + 3):
		var mer := posmod(lz, 10) < 6
		st.fill_stone_box(Vector3i(ix0 - 2, keep_top + 1, lz), Vector3i(ix0, keep_top + (15 if mer else 9), lz), st_g)
		st.fill_stone_box(Vector3i(ix1, keep_top + 1, lz), Vector3i(ix1 + 2, keep_top + (15 if mer else 9), lz), st_g)
	for step in 16:
		st.fill_box_g(Vector3i(ix0 + 6, keep_top + 2 + step * 2, iz0 + 6 + step), Vector3i(ix1 - 6, keep_top + 3 + step * 2, iz1 - 6 - step), roof_g, step % 2)
	for kc: Vector2i in [Vector2i(ix0, iz0), Vector2i(ix1, iz0), Vector2i(ix0, iz1), Vector2i(ix1, iz1)]:
		st.fill_stone_box(Vector3i(kc.x - 6, 0, kc.y - 6), Vector3i(kc.x + 6, 128, kc.y + 6), st_g)
		build_pointed_spire(st, kc.x, 129, kc.y, 6, 20, roof_g, &"gold", false)
	# Asymmetric Tall Conqueror's Signal Standard atop NW Turret & East Garrison Beacon!
	st.fill_timber_box(Vector3i(ix0, 128, iz0), Vector3i(ix0 + 1, 158, iz0 + 1), true, st.mats.timber)
	st.fill_box_g(Vector3i(ix0 + 2, 148, iz0), Vector3i(ix0 + 14, 156, iz0 + 1), st.mats.ribbon, 0)
	wall_banner(st, mid_x, keep_top - 4, iz1 + 1, 5, 22, st.mats.ribbon, &"gold")
	st.place_m5(&"beacon_cage", Vector3i(120, 0, 92), {facing = Vector3i(0, 0, 1)})

	# Inner Keep Grand Arched Doorway (clear 17 x 36!)
	carve_stone_arch_door(st, mid_x, g_y, iz1 - 3, iz1, 8, 36, st_g, true)

	# 1F War-Council & Armoury Hall + North 17-Wide Stone Stair (4 -> 44)!
	# Leave wide 14-vox corridor between stair railing (lz=49) & council table (lz=64) so capsule walks cleanly to stair foot!
	st.kit.table(st.wp(ix0 + 8, g_y, 64), 16, 10, 12)
	st.place_m8(&"armour_stand", Vector3i(ix1 - 14, g_y, 68), {facing = Vector3i(-1, 0, 0)})
	ceiling_lantern(st, mid_x, u_y - 3, 60, g_y, false)

	var sl := build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 48, st.origin.z + iz0 + 4, STAIR_WIDTH, 1,
			st.origin.x + ix0 + 3, st.origin.x + ix1 - 3, st.origin.z + iz0 + 3, st.origin.z + iz1 - 3,
			&"ground", &"upper", STAIR_GOING, true, true, true)
	st.anchors[&"stair"] = sl

	# 2F Commander's Solar & War Archive
	pallet_bed(st, ix1 - 24, u_y, 66, true)
	st.kit.table(st.wp(ix0 + 8, u_y, 64), 16, 10, 12)
	ceiling_lantern(st, mid_x, keep_top - 2, 60, u_y, false)

	st.door_world_pos = st.wp(mid_x, 0, 110)
	st.anchors[&"gate_south"] = st.wp(mid_x, 0, 132)
	st.anchors[&"gate_north"] = st.wp(mid_x, 0, 92)
	st.floors = [
		{id = &"ground", name = &"council_hall", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + ix0 + 4, st.origin.z + iz0 + 24, ix1 - ix0 - 8, iz1 - iz0 - 28), rooms = [&"great_hall", &"council_chamber", &"armoury"]},
		{id = &"upper", name = &"commander_solar", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + ix0 + 4, st.origin.z + iz0 + 24, ix1 - ix0 - 8, iz1 - iz0 - 28), rooms = [&"barrack_hall", &"treasury_vault"]},
	]
	st.add_slot(&"guard", &"citadel_gate_captain", st.wp(mid_x, 0, 96), &"ground", &"gate_passage", Vector3i(0, 0, 1), &"portcullis_arch")
	st.add_slot(&"throne", &"citadel_castellan", st.wp(mid_x, g_y, 64), &"ground", &"council_chamber", Vector3i(0, 0, 1))
	st.add_slot(&"sleep", &"citadel_barracks", st.wp(ix1 - 32, u_y, 68), &"upper", &"barrack_hall", Vector3i(1, 0, 0))
	st.cutaway_y = 42


# ===================================================================== 5. TEMPLE CITADEL (Flagship Monument!)

static func _build_temple_citadel(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var trim_g: StringName = &"whitewash" if (not bool(st.prof.is_underground) and st.pal.groups.has(&"whitewash")) else st_g
	var roof_g: StringName = &"slate" if not bool(st.prof.is_underground) else &"drock"
	var cob_g: StringName = st.mats.cobble
	var mid_x := 74
	var g_y := 4
	var u_y := 44
	var roof_y := 84

	# Sacred fortified courtyard & cobbled avenue
	st.paint_path(mid_x - 12, 86, mid_x + 12, st.lot.z - 2, cob_g)
	st.paint_path(16, 18, 132, 112, cob_g)

	# Crenellated Outer Sacred Precinct Wall (lx = 10..138, lz = 10..118, h = 34) + 4 Corner Watch Belfries!
	var ox0 := 10
	var ox1 := 138
	var oz0 := 10
	var oz1 := 118
	for lx in range(ox0, ox1 + 1):
		var mer := posmod(lx, 10) < 6
		var mh := 34 if mer else 28
		st.fill_stone_box(Vector3i(lx, -6, oz0), Vector3i(lx, mh, oz0 + 3), st_g)
		if absi(lx - mid_x) > 14:
			st.fill_stone_box(Vector3i(lx, -6, oz1 - 3), Vector3i(lx, mh, oz1), st_g)
	for lz in range(oz0, oz1 + 1):
		var mer := posmod(lz, 10) < 6
		var mh := 34 if mer else 28
		st.fill_stone_box(Vector3i(ox0, -6, lz), Vector3i(ox0 + 3, mh, lz), st_g)
		st.fill_stone_box(Vector3i(ox1 - 3, -6, lz), Vector3i(ox1, mh, lz), st_g)
	for bc: Vector2i in [Vector2i(ox0 + 4, oz0 + 4), Vector2i(ox1 - 4, oz0 + 4), Vector2i(ox0 + 4, oz1 - 4), Vector2i(ox1 - 4, oz1 - 4)]:
		st.fill_stone_box(Vector3i(bc.x - 6, -6, bc.y - 6), Vector3i(bc.x + 6, 56, bc.y + 6), st_g)
		build_pointed_spire(st, bc.x, 57, bc.y, 6, 16, roof_g, &"gold", true)

	# South Fortified Precinct Portcullis Gatehouse (clear 21 x 36!)
	st.place_m8(&"portcullis_arch", Vector3i(mid_x, 0, 114), {facing = Vector3i(0, 0, 1), half_open = 10, clear_h = 36, depth = 10})

	# Inner Fortified Basilica-Citadel (lx = 28..120, lz = 18..84, g_y=4 -> u_y=44 -> roof_y=84!)
	var bx0 := 28
	var bx1 := 120
	var bz0 := 18
	var bz1 := 84
	st.fill_stone_box(Vector3i(bx0 - 1, -8, bz0 - 1), Vector3i(bx1 + 1, g_y - 1, bz1 + 1), st_g)
	st.fill_box_g(Vector3i(bx0 + 3, g_y - 1, bz0 + 3), Vector3i(bx1 - 3, g_y - 1, bz1 - 3), st.mats.floor, -1)
	st.fill_box_g(Vector3i(mid_x - 5, g_y - 1, bz0 + 24), Vector3i(mid_x + 5, g_y - 1, bz1 - 2), &"rug", 0)
	st.fill_stone_box(Vector3i(bx0, g_y, bz0), Vector3i(bx1, roof_y, bz0 + 3), trim_g)
	st.fill_stone_box(Vector3i(bx0, g_y, bz1 - 3), Vector3i(bx1, roof_y, bz1), trim_g)
	st.fill_stone_box(Vector3i(bx0, g_y, bz0), Vector3i(bx0 + 3, roof_y, bz1), trim_g)
	st.fill_stone_box(Vector3i(bx1 - 3, g_y, bz0), Vector3i(bx1, roof_y, bz1), trim_g)
	# Tall stained-glass basilica windows
	for wx: int in [46, 102]:
		st.fill_box_g(Vector3i(wx - 4, u_y + 10, bz1 - 1), Vector3i(wx + 4, u_y + 30, bz1), &"stained", 1)
	st.fill_stone_box(Vector3i(bx0 + 3, u_y - 2, bz0 + 3), Vector3i(bx1 - 3, u_y - 1, bz1 - 3), st_g)
	st.fill_box_g(Vector3i(bx0 + 4, u_y - 1, bz0 + 4), Vector3i(bx1 - 4, u_y - 1, bz1 - 4), st.mats.plank, -1)
	st.fill_stone_box(Vector3i(bx0 - 2, roof_y - 1, bz0 - 2), Vector3i(bx1 + 2, roof_y + 1, bz1 + 2), st_g)

	# Crowning Centerpiece: Monumental Sanctuary Bell-Dome (M12GrandSacredOps.sanctuary_bell_dome, reaches y = 148!)
	st.place_m12(&"sanctuary_bell_dome", Vector3i(mid_x, roof_y + 2, 50), {facing = Vector3i(0, 0, 1), radius = 18, drum_h = 26})

	# Twin Flanking South Basilica Bell-Towers & Spires (lx = 36 & 112, lz = 78 -> reaches y = 138!)
	for tx: int in [36, 112]:
		st.fill_stone_box(Vector3i(tx - 8, 0, bz1 - 10), Vector3i(tx + 8, 108, bz1 + 2), trim_g)
		build_pointed_spire(st, tx, 109, bz1 - 4, 8, 24, roof_g, &"gold", true)
		wall_banner(st, tx, 82, bz1 + 3, 4, 20, st.mats.ribbon, &"gold")
	# Asymmetric East Inquisitor's Reliquary Obelisk in Precinct Court (4-way distinctness!)
	st.fill_stone_box(Vector3i(118, -2, 92), Vector3i(126, 38, 100), st_g)
	st.fill_box_g(Vector3i(120, 39, 94), Vector3i(124, 43, 98), &"gold", 1)

	# South Arched Basilica Portal (clear 17 x 36!)
	carve_stone_arch_door(st, mid_x, g_y, bz1 - 3, bz1, 8, 36, trim_g, true)

	# 1F Grand Theocratic Sanctuary: East High Altar, West Hierophant Dais, North 17-Wide Stair (4 -> 44)!
	st.place_m5(&"altar_stone", Vector3i(bx1 - 12, g_y, 60), {facing = Vector3i(-1, 0, 0)})
	st.fill_stone_box(Vector3i(bx0 + 5, g_y, 52), Vector3i(bx0 + 16, g_y + 3, 68), st_g)
	st.fill_box_g(Vector3i(bx0 + 7, g_y + 4, 56), Vector3i(bx0 + 11, g_y + 18, 64), &"gold", 1)
	ceiling_lantern(st, mid_x, u_y - 3, 60, g_y, false)

	var sl := build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 48, st.origin.z + bz0 + 4, STAIR_WIDTH, 1,
			st.origin.x + bx0 + 3, st.origin.x + bx1 - 3, st.origin.z + bz0 + 3, st.origin.z + bz1 - 3,
			&"ground", &"upper", STAIR_GOING, true, true, true)
	st.anchors[&"stair"] = sl

	# 2F Clergy Chapter Archive & Monastic Gallery
	st.kit.table(st.wp(bx0 + 10, u_y, 62), 18, 10, 12)
	pallet_bed(st, bx1 - 24, u_y, 64, true)
	ceiling_lantern(st, mid_x, roof_y - 2, 58, u_y, false)

	st.door_world_pos = st.wp(mid_x, 0, 114)
	st.anchors[&"gate_south"] = st.wp(mid_x, 0, 132)
	st.anchors[&"gate_north"] = st.wp(mid_x, 0, 96)
	st.floors = [
		{id = &"ground", name = &"temple_nave", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + bx0 + 18, st.origin.z + bz0 + 24, bx1 - bx0 - 34, bz1 - bz0 - 28), rooms = [&"nave", &"sanctuary", &"throne_room"]},
		{id = &"upper", name = &"chapter_gallery", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + bx0 + 10, st.origin.z + bz0 + 24, bx1 - bx0 - 20, bz1 - bz0 - 28), rooms = [&"chapter_house", &"library"]},
	]
	st.add_slot(&"shrine", &"temple_citadel_altar", st.wp(bx1 - 24, g_y, 60), &"ground", &"sanctuary", Vector3i(1, 0, 0), &"altar_stone")
	st.add_slot(&"throne", &"temple_citadel_hierophant", st.wp(mid_x, g_y, 60), &"ground", &"throne_room", Vector3i(-1, 0, 0))
	st.add_slot(&"work", &"temple_citadel_inquisitor", st.wp(mid_x, u_y, 64), &"upper", &"chapter_house", Vector3i(0, 0, 1))
	st.cutaway_y = 42


# ===================================================================== 6. RIVER FORT (Flagship Monument!)

static func _build_river_fort(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var cob_g: StringName = st.mats.cobble
	var wat_g: StringName = st.mats.water
	var tim_g: StringName = st.mats.timber
	var plk_g: StringName = st.mats.plank
	var roof_g: StringName = &"slate" if not bool(st.prof.is_underground) else &"drock"
	var mid_x := 72
	var u_y := 40

	# Flowing Blue River Channel crossing East-West across south-middle (lz = 72..98, bed y = -4, water y = -2)
	for lz in range(72, 99):
		for lx in range(2, st.lot.x - 2):
			if lx >= mid_x - 12 and lx <= mid_x + 12:
				continue
			st.clear_box(Vector3i(lx, -3, lz), Vector3i(lx, 0, lz))
			st.put_g(lx, -4, lz, st.mats.sub, 0)
			st.put_g(lx, -2, lz, wat_g, -1)
			st.put_g(lx, -3, lz, wat_g, 0)

	# Heavy Timber & Stone Ford Bridge Causeway crossing straight North-South (lx = 60..84, flush at y = -1!)
	for lz in range(68, 103):
		for lx in range(mid_x - 12, mid_x + 13):
			var curb := lx == mid_x - 12 or lx == mid_x + 12
			st.put_g(lx, -1, lz, tim_g if curb else plk_g, 0 if curb else -1)
			st.put_g(lx, -2, lz, tim_g, 1)
			if curb and posmod(lz, 8) == 0:
				st.fill_timber_box(Vector3i(lx, 0, lz), Vector3i(lx, 9, lz), true, tim_g)
	st.paint_path(mid_x - 11, 16, mid_x + 11, 67, cob_g)
	st.paint_path(mid_x - 11, 103, mid_x + 11, st.lot.z - 2, cob_g)

	# Twin Fortified River Watergates spanning the East & West river channels (M12GrandSacredOps.river_fort_watergate!)
	st.place_m12(&"river_fort_watergate", Vector3i(30, 0, 85), {facing = Vector3i(1, 0, 0), half_span = 11, clear_h = 26})
	st.place_m12(&"river_fort_watergate", Vector3i(114, 0, 85), {facing = Vector3i(-1, 0, 0), half_span = 11, clear_h = 26})

	# Main North-Bank Fortified Keep & Guardhouse Block (lx = 18..126, lz = 12..66, g_y=0 -> u_y=40 -> roof_y=80!)
	var fx0 := 18
	var fx1 := 126
	var fz0 := 12
	var fz1 := 66
	var roof_y := 80
	st.fill_stone_box(Vector3i(fx0, -6, fz0), Vector3i(fx1, -1, fz1), st_g)
	st.fill_box_g(Vector3i(fx0 + 3, -1, fz0 + 3), Vector3i(fx1 - 3, -1, fz1 - 3), cob_g, -1)
	st.fill_stone_box(Vector3i(fx0, 0, fz0), Vector3i(fx1, roof_y, fz0 + 3), st_g)
	st.fill_stone_box(Vector3i(fx0, 0, fz1 - 3), Vector3i(fx1, roof_y, fz1), st_g)
	st.fill_stone_box(Vector3i(fx0, 0, fz0), Vector3i(fx0 + 3, roof_y, fz1), st_g)
	st.fill_stone_box(Vector3i(fx1 - 3, 0, fz0), Vector3i(fx1, roof_y, fz1), st_g)
	# 2F Watch-Gallery floor slab (u_y=40) & battlement deck (roof_y=80)
	st.fill_stone_box(Vector3i(fx0 + 3, u_y - 2, fz0 + 3), Vector3i(fx1 - 3, u_y - 1, fz1 - 3), st_g)
	st.fill_box_g(Vector3i(fx0 + 4, u_y - 1, fz0 + 4), Vector3i(fx1 - 4, u_y - 1, fz1 - 4), plk_g, -1)
	st.fill_stone_box(Vector3i(fx0 - 2, roof_y - 1, fz0 - 2), Vector3i(fx1 + 2, roof_y + 1, fz1 + 2), st_g)
	for lx in range(fx0 - 2, fx1 + 3):
		var mer := posmod(lx, 10) < 6
		st.fill_stone_box(Vector3i(lx, roof_y + 1, fz0 - 2), Vector3i(lx, roof_y + (13 if mer else 8), fz0), st_g)
		st.fill_stone_box(Vector3i(lx, roof_y + 1, fz1), Vector3i(lx, roof_y + (13 if mer else 8), fz1 + 2), st_g)

	# Twin Flanking South Bridge-Gate Watch Towers (lx = 46 & 98, lz = 62 -> spires reaching y = 136!)
	for tx: int in [46, 98]:
		st.fill_stone_box(Vector3i(tx - 9, -6, fz1 - 12), Vector3i(tx + 9, 102, fz1 + 4), st_g)
		build_pointed_spire(st, tx, 103, fz1 - 4, 9, 26, roof_g, &"gold", false)
		wall_banner(st, tx, 78, fz1 + 5, 4, 18, st.mats.ribbon, &"gold")
	# Asymmetric East River Signal Beacon Tower on South Bank & West Toll Notice Board!
	st.fill_stone_box(Vector3i(102, -2, 106), Vector3i(114, 24, 118), st_g)
	st.place_m5(&"beacon_cage", Vector3i(108, 25, 112), {facing = Vector3i(0, 0, 1)})
	st.place_m5(&"notice_board", Vector3i(42, 0, 112), {facing = Vector3i(0, 0, 1)})

	# Wide South Bridge Gate Portal straight into River Fort Guardhall (clear 19 x 36!)
	carve_stone_arch_door(st, mid_x, 0, fz1 - 3, fz1 + 2, 9, 36, st_g, true)

	# 1F Guardroom, Toll Chest & Armoury + North 17-Wide Stone Stair (0 -> 40)!
	st.kit.table(st.wp(fx0 + 8, 0, 44), 16, 10, 12)
	st.kit.crate(st.wp(fx1 - 14, 0, 48), Vector3i(7, 7, 7))
	ceiling_lantern(st, mid_x, u_y - 3, 46, 0, false)

	var sl := build_straight_stair(st, st.origin.y, st.origin.y + u_y,
			st.origin.x + 46, st.origin.z + fz0 + 4, STAIR_WIDTH, 1,
			st.origin.x + fx0 + 3, st.origin.x + fx1 - 3, st.origin.z + fz0 + 3, st.origin.z + fz1 - 3,
			&"ground", &"upper", STAIR_GOING, true, true, true)
	st.anchors[&"stair"] = sl

	# 2F River-Watch Garrison Barracks
	pallet_bed(st, fx0 + 8, u_y, 48, true)
	pallet_bed(st, fx1 - 24, u_y, 48, true)
	ceiling_lantern(st, mid_x, roof_y - 2, 46, u_y, false)

	st.door_world_pos = st.wp(mid_x, 0, 64)
	st.anchors[&"gate_south"] = st.wp(mid_x, 0, 114)
	st.anchors[&"gate_north"] = st.wp(mid_x, 0, 44)
	st.floors = [
		{id = &"ground", name = &"guardroom", y = st.origin.y, rect = Rect2i(st.origin.x + fx0 + 4, st.origin.z + fz0 + 24, fx1 - fx0 - 8, fz1 - fz0 - 28), rooms = [&"guardroom", &"gate_passage", &"armoury"]},
		{id = &"upper", name = &"river_watch", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + fx0 + 4, st.origin.z + fz0 + 24, fx1 - fx0 - 8, fz1 - fz0 - 28), rooms = [&"barrack_hall", &"tower_level"]},
	]
	st.add_slot(&"guard", &"river_fort_toll_captain", st.wp(mid_x, 0, 48), &"ground", &"gate_passage", Vector3i(0, 0, 1), &"river_fort_watergate")
	st.add_slot(&"sleep", &"river_fort_garrison_cot", st.wp(mid_x, u_y, 50), &"upper", &"barrack_hall", Vector3i(0, 0, 1))
	st.cutaway_y = 38


# ===================================================================== 7. COLONIAL STOCKADE

static func _build_colonial_stockade(st: _BuildState) -> void:
	st.fill_ground_pad()
	var tim_g: StringName = st.mats.timber
	var plk_g: StringName = st.mats.plank
	var st_g: StringName = st.mats.stone
	var roof_g: StringName = &"shingle" if (st.pal.groups.has(&"shingle") and not bool(st.prof.is_underground)) else st.mats.roof
	var mid_x := 70
	var g_y := 4
	var u_y := 40

	# Packed dirt colonial parade yard & approach road
	st.paint_path(mid_x - 12, 74, mid_x + 12, st.lot.z - 2, st.mats.path)
	st.paint_path(18, 22, 122, 108, st.mats.path)

	# Square Frontier Pointed-Log Timber Palisade Curtain Wall (lx = 12..128, lz = 14..112, h = 28)
	for lx in range(12, 129):
		var ph := 28 + posmod(lx, 3)
		st.fill_timber_box(Vector3i(lx, -2, 14), Vector3i(lx, ph, 16), true, tim_g)
		if absi(lx - mid_x) > 10:
			st.fill_timber_box(Vector3i(lx, -2, 110), Vector3i(lx, ph, 112), true, tim_g)
	for lz in range(14, 113):
		var ph := 28 + posmod(lz, 3)
		st.fill_timber_box(Vector3i(12, -2, lz), Vector3i(14, ph, lz), true, tim_g)
		st.fill_timber_box(Vector3i(126, -2, lz), Vector3i(128, ph, lz), true, tim_g)

	# Four Iconic Overhanging Timber Corner Blockhouses (M12GrandSacredOps.stockade_corner_blockhouse!)
	st.place_m12(&"stockade_corner_blockhouse", Vector3i(18, 0, 20), {facing = Vector3i(0, 0, -1), radius = 8})
	st.place_m12(&"stockade_corner_blockhouse", Vector3i(122, 0, 20), {facing = Vector3i(0, 0, -1), radius = 8})
	st.place_m12(&"stockade_corner_blockhouse", Vector3i(18, 0, 106), {facing = Vector3i(0, 0, 1), radius = 8})
	st.place_m12(&"stockade_corner_blockhouse", Vector3i(122, 0, 106), {facing = Vector3i(0, 0, 1), radius = 8})

	# Twin Timber Gatehouse Towers flanking South Stockade Gate (clear 21 x 34!) + Tall Colonial Flagpole!
	for gx: int in [mid_x - 14, mid_x + 14]:
		st.fill_timber_box(Vector3i(gx - 3, -2, 107), Vector3i(gx + 3, 46, 115), true, tim_g)
		for s in 5:
			st.fill_box_g(Vector3i(gx - 4 + s, 47 + s, 106 + s), Vector3i(gx + 4 - s, 47 + s, 116 - s), roof_g, s % 2)
	st.fill_timber_box(Vector3i(mid_x - 11, 34, 108), Vector3i(mid_x + 11, 41, 114), false, tim_g)
	st.clear_box(Vector3i(mid_x - 10, 0, 106), Vector3i(mid_x + 10, 33, 116))
	# Tall Colonial Flagpole & Banner on East Gate Tower (asymmetric!)
	st.fill_timber_box(Vector3i(mid_x + 14, 52, 111), Vector3i(mid_x + 15, 92, 112), true, tim_g)
	st.fill_box_g(Vector3i(mid_x + 16, 80, 111), Vector3i(mid_x + 28, 88, 112), st.mats.ribbon, 0)
	st.fill_box_g(Vector3i(mid_x + 14, 93, 111), Vector3i(mid_x + 15, 95, 112), &"gold", 1)

	# Inner Governor's Timber Command & Barracks Hall (lx = 32..108, lz = 24..72, g_y=4 -> u_y=40 -> roof=78!)
	var hx0 := 32
	var hx1 := 108
	var hz0 := 24
	var hz1 := 72
	var htop := 76
	st.fill_stone_box(Vector3i(hx0, -4, hz0), Vector3i(hx1, g_y - 1, hz1), st_g)
	st.fill_box_g(Vector3i(hx0 + 3, g_y - 1, hz0 + 3), Vector3i(hx1 - 3, g_y - 1, hz1 - 3), plk_g, -1)
	st.fill_timber_box(Vector3i(hx0, g_y, hz0), Vector3i(hx1, htop, hz0 + 2), false, tim_g)
	st.fill_timber_box(Vector3i(hx0, g_y, hz1 - 2), Vector3i(hx1, htop, hz1), false, tim_g)
	st.fill_timber_box(Vector3i(hx0, g_y, hz0), Vector3i(hx0 + 2, htop, hz1), false, tim_g)
	st.fill_timber_box(Vector3i(hx1 - 2, g_y, hz0), Vector3i(hx1, htop, hz1), false, tim_g)
	st.fill_timber_box(Vector3i(hx0 + 2, u_y - 2, hz0 + 2), Vector3i(hx1 - 2, u_y - 1, hz1 - 2), false, tim_g)
	st.fill_box_g(Vector3i(hx0 + 3, u_y - 1, hz0 + 3), Vector3i(hx1 - 3, u_y - 1, hz1 - 3), plk_g, -1)
	# Pitched Colonial Shingle Roof + Brick Chimney on West gable
	for step in 22:
		var ry := htop + 1 + step
		var rz0 := hz0 - 2 + step
		var rz1 := hz1 + 2 - step
		if rz0 > rz1:
			break
		st.fill_box_g(Vector3i(hx0 - 2, ry, rz0), Vector3i(hx1 + 2, ry, rz1), roof_g, step % 2)
		st.fill_timber_box(Vector3i(hx0, ry, rz0 + 1), Vector3i(hx0 + 2, ry, rz1 - 1), false, tim_g)
		st.fill_timber_box(Vector3i(hx1 - 2, ry, rz0 + 1), Vector3i(hx1, ry, rz1 - 1), false, tim_g)
	st.fill_stone_box(Vector3i(hx0 - 4, 0, 44), Vector3i(hx0, htop + 28, 52), &"brick" if st.pal.groups.has(&"brick") else st_g)
	# Governor's Hall Entry Door (clear 17 x 34!)
	carve_stone_arch_door(st, mid_x, g_y, hz1 - 2, hz1, 8, 34, tim_g, false)

	# 1F Governor's Counting Room & Storeroom + North 17-Wide Timber Stair (4 -> 40, run = 40!)
	# Keep 12-vox corridor between stair rail (lz=45) and counting table (lz=58) wide open for capsule!
	st.kit.table(st.wp(hx0 + 6, g_y, 58), 14, 8, 11)
	st.kit.crate(st.wp(hx1 - 14, g_y, 60), Vector3i(7, 7, 7))
	ceiling_lantern(st, mid_x, u_y - 3, 56, g_y, false)

	var sl := build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 46, st.origin.z + hz0 + 4, STAIR_WIDTH, 1,
			st.origin.x + hx0 + 2, st.origin.x + hx1 - 2, st.origin.z + hz0 + 2, st.origin.z + hz1 - 2,
			&"ground", &"upper", STAIR_GOING, true, true, false)
	st.anchors[&"stair"] = sl

	# 2F Colonial Garrison Dormitory
	pallet_bed(st, hx0 + 6, u_y, 56, true)
	pallet_bed(st, hx1 - 24, u_y, 56, true)
	ceiling_lantern(st, mid_x, htop - 2, 56, u_y, false)

	# Parade ground supply crates (West) & colonial proclamation board (East)
	st.kit.barrel(st.wp(38, 0, 92), 3, 7)
	st.kit.crate(st.wp(44, 0, 90), Vector3i(7, 7, 7))
	st.place_m5(&"notice_board", Vector3i(102, 0, 92), {facing = Vector3i(0, 0, 1)})

	st.door_world_pos = st.wp(mid_x, 0, 111)
	st.anchors[&"gate_south"] = st.wp(mid_x, 0, 126)
	st.anchors[&"gate_north"] = st.wp(mid_x, 0, 92)
	st.floors = [
		{id = &"ground", name = &"governor_hall", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + hx0 + 4, st.origin.z + hz0 + 22, hx1 - hx0 - 8, hz1 - hz0 - 26), rooms = [&"great_hall", &"counting_room", &"storeroom"]},
		{id = &"upper", name = &"garrison_loft", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + hx0 + 4, st.origin.z + hz0 + 22, hx1 - hx0 - 8, hz1 - hz0 - 26), rooms = [&"barrack_hall"]},
	]
	st.add_slot(&"work", &"stockade_governor", st.wp(mid_x, g_y, 56), &"ground", &"counting_room", Vector3i(0, 0, 1))
	st.add_slot(&"guard", &"stockade_sentry", st.wp(mid_x, 0, 92), &"ground", &"great_hall", Vector3i(0, 0, 1))
	st.add_slot(&"sleep", &"stockade_soldier_cot", st.wp(mid_x, u_y, 56), &"upper", &"barrack_hall", Vector3i(0, 0, 1))
	st.cutaway_y = 38


# ===================================================================== 8. KHAN CAMP (Flagship Monument!)

static func _build_khan_camp(st: _BuildState) -> void:
	st.fill_ground_pad()
	var tim_g: StringName = st.mats.timber
	var rib_g: StringName = st.mats.ribbon
	var st_g: StringName = st.mats.stone
	var mid_x := 72

	# Broad packed-earth steppe processional road & camp circle
	st.paint_path(mid_x - 14, 82, mid_x + 14, st.lot.z - 2, st.mats.path)
	st.paint_path(18, 22, 126, 114, st.mats.path)

	# Centerpiece Grand Royal Felt Pavilion Ger (M12GrandSacredOps.khan_ger_pavilion: radius=24, wall_h=36, roof_h=22!)
	# Wide open walkable +Z doorway (lx = 63..81, y = 0..34) & soaring interior (headroom >= 36)!
	st.place_m12(&"khan_ger_pavilion", Vector3i(mid_x, 0, 56), {
		facing = Vector3i(0, 0, 1),
		radius = 24,
		wall_h = 36,
		roof_h = 22,
		open_door = true,
		door_hw = 9,
		door_h = 35,
	})
	# Royal Khan's Fur-and-Gold Dais Throne at North interior of Royal Ger (lx = 64..80, lz = 36..44)
	st.fill_timber_box(Vector3i(mid_x - 8, 0, 36), Vector3i(mid_x + 8, 3, 44), false, tim_g)
	st.fill_box_g(Vector3i(mid_x - 5, 4, 37), Vector3i(mid_x + 5, 16, 40), &"gold", 1)
	st.fill_box_g(Vector3i(mid_x - 4, 4, 40), Vector3i(mid_x + 4, 8, 43), rib_g, 0)
	# Steppe brass brazier fire-bowl offset West inside Royal Ger (keeps center walkthrough 100% open!)
	st.fill_box_g(Vector3i(mid_x - 14, 0, 56), Vector3i(mid_x - 10, 4, 60), &"brass", 0)
	st.fill_box_g(Vector3i(mid_x - 13, 4, 57), Vector3i(mid_x - 11, 6, 59), &"ember", 0)
	st.add_light(Vector3(st.wp(mid_x - 12, 8, 58)), &"FIRE", 1.5, 7.0)

	# Ring of 4 Flanking Escort Yurts framing the Royal Pavilion (NW, NE, SW, SE)!
	st.place_m12(&"khan_ger_pavilion", Vector3i(24, 0, 30), {facing = Vector3i(1, 0, 0), radius = 12, wall_h = 16, roof_h = 12, open_door = false})
	st.place_m12(&"khan_ger_pavilion", Vector3i(120, 0, 30), {facing = Vector3i(-1, 0, 0), radius = 12, wall_h = 16, roof_h = 12, open_door = false})
	st.place_m12(&"khan_ger_pavilion", Vector3i(22, 0, 88), {facing = Vector3i(0, 0, 1), radius = 12, wall_h = 16, roof_h = 12, open_door = false})
	st.place_m12(&"khan_ger_pavilion", Vector3i(122, 0, 88), {facing = Vector3i(0, 0, 1), radius = 12, wall_h = 16, roof_h = 12, open_door = false})

	# Tall Steppe Nine-Tailed Horse-Standard Tuq Poles flanking the forecourt (y = 0..64)
	for sx: int in [46, 98]:
		st.fill_timber_box(Vector3i(sx, -1, 106), Vector3i(sx + 1, 58, 107), true, tim_g)
		st.fill_box_g(Vector3i(sx - 2, 50, 106), Vector3i(sx + 3, 51, 107), &"gold", 1)
		st.fill_box_g(Vector3i(sx - 2, 38, 106), Vector3i(sx - 1, 50, 107), &"linen", 0)
		st.fill_box_g(Vector3i(sx + 2, 38, 106), Vector3i(sx + 3, 50, 107), rib_g, 0)
		st.fill_box_g(Vector3i(sx, 59, 106), Vector3i(sx + 1, 63, 107), &"gold", 1)

	# Asymmetric West Horse-Tethering Hitching Line & Water Trough + East Kurgan Stone Cairn!
	for lx in range(14, 42, 10):
		st.fill_timber_box(Vector3i(lx, -1, 118), Vector3i(lx + 1, 12, 119), true, tim_g)
	st.fill_timber_box(Vector3i(14, 10, 118), Vector3i(36, 11, 119), false, tim_g)
	st.fill_timber_box(Vector3i(18, 0, 122), Vector3i(32, 5, 126), false, tim_g)
	st.fill_box_g(Vector3i(19, 4, 123), Vector3i(31, 5, 125), st.mats.water, 1)
	# East Kurgan memorial cairn mound (lx = 104..128, lz = 110..128)
	for lz in range(110, 129):
		for lx in range(104, 129):
			var d := Vector2((lx - 116.0) / 12.0, (lz - 119.0) / 9.0).length()
			if d <= 1.0:
				var kh := int(16.0 * (1.0 - d * d))
				for y in range(0, kh):
					st.fill_stone_box(Vector3i(lx, y, lz), Vector3i(lx, y, lz), st_g)

	st.door_world_pos = st.wp(mid_x, 0, 80)
	st.floors = [
		{id = &"ground", name = &"royal_ger", y = st.origin.y, rect = Rect2i(st.origin.x + 56, st.origin.z + 46, 32, 30), rooms = [&"great_hall", &"tent_interior"]},
	]
	st.add_slot(&"throne", &"khan_sovereign", st.wp(mid_x, 0, 56), &"ground", &"great_hall", Vector3i(0, 0, 1), &"khan_ger_pavilion")
	st.add_slot(&"guard", &"khan_escort_guard", st.wp(mid_x, 0, 96), &"ground", &"tent_interior", Vector3i(0, 0, 1))
	st.cutaway_y = 42


# ===================================================================== 9. SKY ALTAR (Flagship Monument!)

static func _build_sky_altar(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var cob_g: StringName = st.mats.cobble
	var tim_g: StringName = st.mats.timber
	var mid_x := 62
	var cz := 56
	var top_y := 16

	# Ceremonial hilltop cobbled track approaching south steps
	st.paint_path(mid_x - 12, 92, mid_x + 12, st.lot.z - 2, cob_g)

	# Two-Tier Stepped Monumental Stone Hilltop Sanctuary Platform (Tier 1 y=8, Summit Terrace y=16!)
	st.fill_stone_box(Vector3i(12, -6, 10), Vector3i(112, 7, 94), st_g)
	st.fill_box_g(Vector3i(14, 7, 12), Vector3i(110, 7, 92), cob_g, -1)
	st.fill_stone_box(Vector3i(24, 8, 20), Vector3i(100, top_y - 1, 82), st_g)
	st.fill_box_g(Vector3i(26, top_y - 1, 22), Vector3i(98, top_y - 1, 80), cob_g, -1)

	# Wide 22-Vox Ceremonial South Steps climbing smoothly 0 -> 16 (4 risers x 4, 3 treads x 5 = 15 vox run!)
	build_entry_steps(st, mid_x, 82, 11, top_y, st_g)
	# Flanking low stepped stone stair balustrades
	for sx: int in [mid_x - 13, mid_x + 12]:
		st.fill_stone_box(Vector3i(sx, -2, 82), Vector3i(sx + 1, top_y + 4, 98), st_g)
		st.fill_box_g(Vector3i(sx, top_y + 5, 96), Vector3i(sx + 1, top_y + 7, 98), &"ember", 0)
		st.add_light(Vector3(st.wp(sx, top_y + 9, 97)), &"FIRE", 1.3, 6.0)

	# Summit Centerpiece: Carved Astronomical Bronze-and-Stone Sundial (M12GrandSacredOps.sky_altar_sundial!)
	st.place_m12(&"sky_altar_sundial", Vector3i(mid_x, top_y, 44), {facing = Vector3i(0, 0, 1), radius = 12})

	# Four Corner Stacked Pilgrimage Stone Cairns & Tall Multi-Coloured Prayer-Flag Poles!
	var cairns := [[18, 16, 22], [106, 16, 16], [18, 88, 16], [106, 88, 14]]
	for cm: Array in cairns:
		var cx: int = cm[0]
		var cz0: int = cm[1]
		var ch: int = cm[2]
		for dy in range(0, ch):
			var cr := 4 if dy < 5 else (3 if dy < 10 else (2 if dy < ch - 3 else 1))
			st.fill_stone_box(Vector3i(cx - cr, 8 + dy, cz0 - cr), Vector3i(cx + cr, 8 + dy, cz0 + cr), st_g)
	# Prayer-Flag Masts at the 4 corners of the Summit Terrace strung with taut 6-connected matte prayer flags!
	var flag_cols: Array[StringName] = [&"rug", &"gold", &"linen", &"dpaint"]
	for fx: int in [28, 96]:
		for fz: int in [24, 78]:
			st.fill_timber_box(Vector3i(fx, top_y, fz), Vector3i(fx + 1, top_y + 38, fz + 1), true, tim_g)
			st.fill_box_g(Vector3i(fx, top_y + 39, fz), Vector3i(fx + 1, top_y + 41, fz + 1), &"gold", 1)
	# Taut North, West & East Prayer-Flag Rope Lines with hanging matte pennant tabs (strictly 6-connected!)
	var prev_ny := top_y + 35
	for lx in range(29, 97):
		var sag := int(4.0 * sin(float(lx - 29) / 67.0 * PI))
		var fy := top_y + 35 - sag
		for yy in range(mini(prev_ny, fy), maxi(prev_ny, fy) + 1):
			st.put_g(lx, yy, 24, &"rope", 0)
		prev_ny = fy
		if posmod(lx, 5) < 3:
			var fc := flag_cols[posmod(lx / 5, flag_cols.size())]
			st.fill_box_g(Vector3i(lx, fy - 4, 24), Vector3i(lx, fy - 1, 24), fc, 0)
	var prev_sy := top_y + 35
	for lz in range(25, 79):
		var sag := int(4.0 * sin(float(lz - 25) / 53.0 * PI))
		var fy := top_y + 35 - sag
		for fx: int in [28, 96]:
			for yy in range(mini(prev_sy, fy), maxi(prev_sy, fy) + 1):
				st.put_g(fx, yy, lz, &"rope", 0)
			if posmod(lz, 5) < 3:
				var fc := flag_cols[posmod(lz / 5, flag_cols.size())]
				st.fill_box_g(Vector3i(fx, fy - 4, lz), Vector3i(fx, fy - 1, lz), fc, 0)
		prev_sy = fy

	# East Ceremonial Offering Stone Slab on Summit Terrace (asymmetric!)
	st.place_m5(&"altar_stone", Vector3i(86, top_y, 56), {facing = Vector3i(-1, 0, 0)})

	st.door_world_pos = st.wp(mid_x, top_y, 82)
	st.anchors[&"gate_south"] = st.wp(mid_x, 0, 108)
	st.anchors[&"gate_north"] = st.wp(mid_x, top_y, 70)
	st.floors = [
		{id = &"ground", name = &"sky_summit", y = st.origin.y + top_y, rect = Rect2i(st.origin.x + 30, st.origin.z + 60, 64, 18), rooms = [&"sky_altar"]},
	]
	st.add_slot(&"shrine", &"sky_altar_auspex", st.wp(mid_x, top_y, 68), &"ground", &"sky_altar", Vector3i(0, 0, -1), &"sky_altar_sundial")
	st.add_slot(&"work", &"sky_altar_watcher", st.wp(42, top_y, 68), &"ground", &"sky_altar", Vector3i(0, 0, 1))
	st.cutaway_y = 48


# ===================================================================== 10. ANCESTOR HALL

static func _build_ancestor_hall(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var tim_g: StringName = st.mats.timber
	var roof_g: StringName = st.mats.roof if not bool(st.prof.is_underground) else &"slate"
	var mid_x := 72
	var g_y := 4
	var x0 := 12
	var x1 := 132
	var z0 := 14
	var z1 := 76
	var wall_top := 48

	st.paint_path(mid_x - 14, z1 + 1, mid_x + 14, st.lot.z - 2, st.mats.cobble)

	# Elongated Stone Plinth & Ceremonial South Steps
	st.fill_stone_box(Vector3i(x0 - 2, -6, z0 - 2), Vector3i(x1 + 2, g_y - 1, z1 + 2), st_g)
	st.fill_box_g(Vector3i(x0 + 3, g_y - 1, z0 + 3), Vector3i(x1 - 3, g_y - 1, z1 - 3), st.mats.floor, -1)
	st.fill_box_g(Vector3i(mid_x - 5, g_y - 1, z0 + 20), Vector3i(mid_x + 5, g_y - 1, z1 - 2), &"rug", 0)
	build_entry_steps(st, mid_x, z1 + 2, 12, g_y, st_g)

	# Long Timber-and-Stone Lineage Hall Walls with Carved Exterior Name-Pilasters
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x1, wall_top, z0 + 2), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z1 - 2), Vector3i(x1, wall_top, z1), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x0 + 2, wall_top, z1), st_g)
	st.fill_stone_box(Vector3i(x1 - 2, g_y, z0), Vector3i(x1, wall_top, z1), st_g)
	# Heavy vertical timber ridge posts along south facade (skip doorway opening around mid_x!)
	for px in range(x0 + 6, x1 - 4, 16):
		if absi(px - mid_x) <= 13:
			continue
		st.fill_timber_box(Vector3i(px, g_y, z1 + 1), Vector3i(px + 2, wall_top + 2, z1 + 2), true, tim_g)
	# Solid timber vaulted ceiling deck at wall_top - 1 .. wall_top (grounds hanging lanterns solidly!)
	st.fill_timber_box(Vector3i(x0, wall_top - 1, z0), Vector3i(x1, wall_top, z1), false, tim_g)

	# Dramatic Soaring Long-Hall Pitched Roof (y = wall_top+1 .. 92) with Gilded Ridge Crest & Finials!
	for step in 34:
		var ry := wall_top + 1 + step
		var rz0 := z0 - 3 + step
		var rz1 := z1 + 3 - step
		if rz0 > rz1:
			break
		st.fill_box_g(Vector3i(x0 - 4, ry, rz0), Vector3i(x1 + 4, ry, rz1), roof_g, step % 2)
		st.fill_timber_box(Vector3i(x0, ry, rz0 + 1), Vector3i(x0 + 2, ry, rz1 - 1), false, tim_g)
		st.fill_timber_box(Vector3i(x1 - 2, ry, rz0 + 1), Vector3i(x1, ry, rz1 - 1), false, tim_g)
	var ridge_z := (z0 + z1) / 2
	st.fill_box_g(Vector3i(x0 - 4, wall_top + 34, ridge_z), Vector3i(x1 + 4, wall_top + 36, ridge_z), &"gold", 1)
	# Sculpted upturned gable horns at West & East roof peaks
	for ex: int in [x0 - 4, x1 + 4]:
		st.fill_box_g(Vector3i(ex, wall_top + 36, ridge_z - 1), Vector3i(ex, wall_top + 44, ridge_z + 1), &"gold", 1)

	# Carved Ancestor Totem Posts & Flanking Forecourt Offering Pillars (asymmetric West Totem & East Brazier!)
	st.place_m4(&"carved_post", Vector3i(28, 0, 92), {facing = Vector3i(0, 0, 1)})
	st.fill_stone_box(Vector3i(110, -1, 88), Vector3i(118, 12, 96), st_g)
	st.fill_box_g(Vector3i(112, 13, 90), Vector3i(116, 16, 94), &"brass", 0)
	st.fill_box_g(Vector3i(113, 15, 91), Vector3i(115, 17, 93), &"ember", 0)
	st.add_light(Vector3(st.wp(114, 19, 92)), &"FIRE", 1.3, 6.0)

	# Wide Grand Ancestor Double Portal (clear 19 x 36!)
	carve_stone_arch_door(st, mid_x, g_y, z1 - 2, z1, 9, 36, st_g, false)
	st.clear_box(Vector3i(mid_x - 9, g_y, z1 + 1), Vector3i(mid_x + 9, g_y + 35, z1 + 3))

	# Interior Lineage Sanctuary: Grand Ancestor Stele Row (North center) + Side Lineage Stelae (West & East)!
	st.place_m12(&"ancestor_stele_row", Vector3i(mid_x, g_y, 26), {facing = Vector3i(0, 0, 1)})
	st.place_m12(&"ancestor_stele_row", Vector3i(26, g_y, 48), {facing = Vector3i(1, 0, 0)})
	st.place_m12(&"ancestor_stele_row", Vector3i(118, g_y, 48), {facing = Vector3i(-1, 0, 0)})
	ceiling_lantern(st, mid_x - 22, wall_top - 1, 52, g_y, false)
	ceiling_lantern(st, mid_x + 22, wall_top - 1, 52, g_y, false)

	st.door_world_pos = st.wp(mid_x, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"lineage_hall", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + 38, st.origin.z + 36, 68, 34), rooms = [&"great_hall", &"shrine_niche"]},
	]
	st.add_slot(&"shrine", &"ancestor_stele_keeper", st.wp(mid_x, g_y, 44), &"ground", &"shrine_niche", Vector3i(0, 0, -1), &"ancestor_stele_row")
	st.add_slot(&"work", &"ancestor_chronicler", st.wp(mid_x, g_y, 58), &"ground", &"great_hall", Vector3i(0, 0, 1))
	st.cutaway_y = 40


# ===================================================================== 11. MYSTERY SANCTUM

static func _build_mystery_sanctum(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = &"cstone"
	var trim_g: StringName = st.mats.stone
	var tim_g: StringName = st.mats.timber
	var roof_g: StringName = &"slate" if not bool(st.prof.is_underground) else &"drock"
	var mid_x := 62
	var g_y := 4
	var u_y := 44
	var wall_top := 84
	var x0 := 14
	var x1 := 110
	var z0 := 12
	var z1 := 86

	st.paint_path(mid_x - 10, z1 + 1, mid_x + 10, st.lot.z - 2, st.mats.cobble)

	# Deceptively Plain Shuttered Urban Masonry Exterior Shell (2 Storeys: g_y=4 -> u_y=44 -> wall_top=84!)
	st.fill_stone_box(Vector3i(x0 - 1, -6, z0 - 1), Vector3i(x1 + 1, g_y - 1, z1 + 1), trim_g)
	st.fill_box_g(Vector3i(x0 + 3, g_y - 1, z0 + 3), Vector3i(x1 - 3, g_y - 1, z1 - 3), &"dflag", -1)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x1, wall_top, z0 + 2), trim_g)
	st.fill_stone_box(Vector3i(x0, g_y, z1 - 2), Vector3i(x1, wall_top, z1), trim_g)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x0 + 2, wall_top, z1), trim_g)
	st.fill_stone_box(Vector3i(x1 - 2, g_y, z0), Vector3i(x1, wall_top, z1), trim_g)
	# Tightly shuttered dark-timber windows along South exterior (outsiders see a plain shuttered house!)
	for wx: int in [32, 92]:
		st.fill_timber_box(Vector3i(wx - 4, g_y + 12, z1), Vector3i(wx + 4, g_y + 24, z1 + 1), true, tim_g)
		st.fill_timber_box(Vector3i(wx - 4, u_y + 12, z1), Vector3i(wx + 4, u_y + 24, z1 + 1), true, tim_g)
	# Upper archive floor slab (u_y=44) + Solid Attic Ceiling Slab (wall_top-1..wall_top) + Pitched Slate Roof!
	st.fill_stone_box(Vector3i(x0 + 2, u_y - 2, z0 + 2), Vector3i(x1 - 2, u_y - 1, z1 - 2), st_g)
	st.fill_box_g(Vector3i(x0 + 3, u_y - 1, z0 + 3), Vector3i(x1 - 3, u_y - 1, z1 - 3), st.mats.plank, -1)
	st.fill_stone_box(Vector3i(x0, wall_top - 1, z0), Vector3i(x1, wall_top, z1), st_g)
	for step in 28:
		var ry := wall_top + 1 + step
		var rz0 := z0 - 2 + step
		var rz1 := z1 + 2 - step
		if rz0 > rz1:
			break
		st.fill_box_g(Vector3i(x0 - 2, ry, rz0), Vector3i(x1 + 2, ry, rz1), roof_g, step % 2)
		st.fill_stone_box(Vector3i(x0, ry, rz0 + 1), Vector3i(x0 + 2, ry, rz1 - 1), trim_g)
		st.fill_stone_box(Vector3i(x1 - 2, ry, rz0 + 1), Vector3i(x1, ry, rz1 - 1), trim_g)
	# Asymmetric NW veiled roof lantern turret emitting cool twilight glow
	st.fill_stone_box(Vector3i(28, wall_top + 18, 34), Vector3i(42, wall_top + 42, 48), st_g)
	st.fill_box_g(Vector3i(32, wall_top + 28, 34), Vector3i(38, wall_top + 38, 48), &"coldlamp", 0)
	build_pointed_spire(st, 35, wall_top + 43, 41, 7, 14, roof_g, &"brass", false)

	# Plain South Doorway (clear 17 x 36!) + Ceremonial Steps + Single Mysterious Exterior Cold-Lamp Post
	carve_stone_arch_door(st, mid_x, g_y, z1 - 2, z1, 8, 36, trim_g, false)
	build_entry_steps(st, mid_x, z1, 10, g_y, trim_g)
	st.fill_timber_box(Vector3i(mid_x + 16, -1, z1 + 8), Vector3i(mid_x + 17, 26, z1 + 9), true, tim_g)
	st.fill_box_g(Vector3i(mid_x + 15, 22, z1 + 7), Vector3i(mid_x + 18, 25, z1 + 10), &"iron", 0)
	st.put_g(mid_x + 16, 23, z1 + 8, &"coldlamp", 0)
	st.add_light(Vector3(st.wp(mid_x + 16, 23, z1 + 9)), &"COLD", 1.3, 6.0)

	# Dramatic Interior Mystery Veil Partition (M12GrandSacredOps.mystery_veil_curtain at (62, 4, 62)!)
	# Wide walkable 20x36 parted curtain opening leading into the Inner Initiation Sanctum!
	st.place_m12(&"mystery_veil_curtain", Vector3i(mid_x, g_y, 62), {facing = Vector3i(0, 0, 1), half_w = 14, clear_h = 34})
	# Inner Sanctum: East Initiation Altar & Pale Cold Ceiling Lanterns
	st.place_m5(&"altar_stone", Vector3i(x1 - 12, g_y, 50), {facing = Vector3i(-1, 0, 0)})
	ceiling_lantern(st, mid_x, u_y - 3, 48, g_y, true)

	# Concealed North 17-Wide Stone Stair (4 -> 44) ascending to 2F Secret Mystery Archive!
	var sl := build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 36, st.origin.z + z0 + 4, STAIR_WIDTH, 1,
			st.origin.x + x0 + 2, st.origin.x + x1 - 2, st.origin.z + z0 + 2, st.origin.z + z1 - 2,
			&"ground", &"upper", STAIR_GOING, true, true, true)
	st.anchors[&"stair"] = sl

	# 2F Veiled Mystery Archive & Secret Council Room
	st.place_m12(&"library_scroll_alcove", Vector3i(x0 + 10, u_y, 62), {facing = Vector3i(1, 0, 0), height = 34})
	st.kit.table(st.wp(mid_x + 6, u_y, 60), 16, 10, 12)
	ceiling_lantern(st, mid_x, wall_top - 1, 58, u_y, true)

	st.door_world_pos = st.wp(mid_x, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"mystery_sanctum", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 6, st.origin.z + 36, x1 - x0 - 20, 44), rooms = [&"sanctuary", &"undercroft"]},
		{id = &"upper", name = &"secret_archive", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + x0 + 18, st.origin.z + 38, x1 - x0 - 26, 42), rooms = [&"secret_room"]},
	]
	st.add_slot(&"shrine", &"mystery_hierophant", st.wp(mid_x, g_y, 48), &"ground", &"sanctuary", Vector3i(1, 0, 0), &"mystery_veil_curtain")
	st.add_slot(&"work", &"mystery_initiate", st.wp(mid_x, u_y, 56), &"upper", &"secret_room", Vector3i(0, 0, 1))
	st.cutaway_y = 40


# ===================================================================== 12. TWIN TEMPLE (Flagship Monument!)

static func _build_twin_temple(st: _BuildState) -> void:
	st.fill_ground_pad()
	var sun_st: StringName = &"whitewash" if (not bool(st.prof.is_underground) and st.pal.groups.has(&"whitewash")) else st.mats.stone
	var moon_st: StringName = &"cstone" if st.pal.groups.has(&"cstone") else st.mats.stone
	var sun_roof: StringName = &"tile" if (not bool(st.prof.is_underground) and st.pal.groups.has(&"tile")) else st.mats.roof
	var moon_roof: StringName = &"slate" if not bool(st.prof.is_underground) else &"drock"
	var mid_x := 72
	var g_y := 4
	var x0 := 14
	var x1 := 130
	var z0 := 14
	var z1 := 92
	var wall_top := 62

	# Broad cobbled dualist sanctuary forecourt
	st.paint_path(mid_x - 16, z1 + 1, mid_x + 16, st.lot.z - 2, st.mats.cobble)

	# Dual-Toned Stepped Temple Podium (West = Solar Light Stone, East = Lunar Dark Stone!) + South Steps
	st.fill_stone_box(Vector3i(x0 - 2, -8, z0 - 2), Vector3i(mid_x, g_y - 1, z1 + 2), sun_st)
	st.fill_stone_box(Vector3i(mid_x + 1, -8, z0 - 2), Vector3i(x1 + 2, g_y - 1, z1 + 2), moon_st)
	st.fill_box_g(Vector3i(x0 + 3, g_y - 1, z0 + 3), Vector3i(mid_x, g_y - 1, z1 - 3), st.mats.cobble, -1)
	st.fill_box_g(Vector3i(mid_x + 1, g_y - 1, z0 + 3), Vector3i(x1 - 3, g_y - 1, z1 - 3), &"dflag", -1)
	# Dual processional runners down West Solar Nave & East Lunar Nave
	st.fill_box_g(Vector3i(40, g_y - 1, 24), Vector3i(46, g_y - 1, z1 - 6), &"rug", 0)
	st.fill_box_g(Vector3i(98, g_y - 1, 24), Vector3i(104, g_y - 1, z1 - 6), &"dpaint", 0)
	build_entry_steps(st, mid_x, z1 + 2, 14, g_y, st.mats.stone)

	# Twin Parallel Vaulted Nave Walls (West Solar Half x0..mid_x, East Lunar Half mid_x..x1!)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(mid_x, wall_top, z0 + 3), sun_st)
	st.fill_stone_box(Vector3i(mid_x + 1, g_y, z0), Vector3i(x1, wall_top, z0 + 3), moon_st)
	st.fill_stone_box(Vector3i(x0, g_y, z1 - 3), Vector3i(mid_x, wall_top, z1), sun_st)
	st.fill_stone_box(Vector3i(mid_x + 1, g_y, z1 - 3), Vector3i(x1, wall_top, z1), moon_st)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x0 + 3, wall_top, z1), sun_st)
	st.fill_stone_box(Vector3i(x1 - 3, g_y, z0), Vector3i(x1, wall_top, z1), moon_st)

	# Colonnaded Central Dividing Spine (lx = mid_x-2..mid_x+2) with WIDE Open Crossing Archways!
	for pz: int in [26, 62]:
		st.fill_stone_box(Vector3i(mid_x - 2, g_y, pz - 3), Vector3i(mid_x, wall_top, pz + 3), sun_st)
		st.fill_stone_box(Vector3i(mid_x + 1, g_y, pz - 3), Vector3i(mid_x + 2, wall_top, pz + 3), moon_st)
	st.fill_stone_box(Vector3i(mid_x - 2, wall_top - 12, z0), Vector3i(mid_x, wall_top, z1), sun_st)
	st.fill_stone_box(Vector3i(mid_x + 1, wall_top - 12, z0), Vector3i(mid_x + 2, wall_top, z1), moon_st)

	# Paired Twin Pitched Nave Roofs (West Warm Tile Roof, East Cool Slate Roof!)
	st.fill_stone_box(Vector3i(x0, wall_top - 1, z0), Vector3i(mid_x, wall_top + 1, z1), sun_st)
	st.fill_stone_box(Vector3i(mid_x + 1, wall_top - 1, z0), Vector3i(x1, wall_top + 1, z1), moon_st)
	for step in 22:
		var ry := wall_top + 2 + step
		var wx0 := x0 - 1 + step
		var wx1 := mid_x - step
		if wx0 <= wx1:
			st.fill_box_g(Vector3i(wx0, ry, z0 - 1), Vector3i(wx1, ry, z1 + 1), sun_roof, step % 2)
		var ex0 := mid_x + 1 + step
		var ex1 := x1 + 1 - step
		if ex0 <= ex1:
			st.fill_box_g(Vector3i(ex0, ry, z0 - 1), Vector3i(ex1, ry, z1 + 1), moon_roof, step % 2)

	# Paired Monumental South Facade Twin Bell-Towers (West Solar Spire y=150, East Lunar Spire y=144 -> dualist silhouette!)
	st.fill_stone_box(Vector3i(24, -6, z1 - 14), Vector3i(46, 108, z1 + 2), sun_st)
	st.clear_box(Vector3i(31, 86, z1 - 14), Vector3i(39, 100, z1 + 2))
	st.fill_box_g(Vector3i(34, 92, z1 - 7), Vector3i(36, 100, z1 - 5), &"gold", 1)
	build_pointed_spire(st, 35, 109, z1 - 6, 11, 32, sun_roof, &"gold", true)
	wall_banner(st, 35, 76, z1 + 3, 4, 20, &"rug", &"gold")

	st.fill_stone_box(Vector3i(98, -6, z1 - 14), Vector3i(120, 104, z1 + 2), moon_st)
	st.clear_box(Vector3i(105, 84, z1 - 14), Vector3i(113, 98, z1 + 2))
	st.fill_box_g(Vector3i(108, 90, z1 - 7), Vector3i(110, 98, z1 - 5), &"chalk", 0)
	build_pointed_spire(st, 109, 105, z1 - 6, 11, 30, moon_roof, &"chalk", true)
	wall_banner(st, 109, 76, z1 + 3, 4, 20, &"dpaint", &"chalk")

	# Stained-glass lancet windows along West Solar & East Lunar side flanks
	for wz in range(32, 78, 18):
		st.fill_box_g(Vector3i(x0, g_y + 14, wz - 3), Vector3i(x0 + 1, g_y + 38, wz + 3), &"lamp", 0)
		st.fill_box_g(Vector3i(x1 - 1, g_y + 14, wz - 3), Vector3i(x1, g_y + 38, wz + 3), &"coldlamp", 0)

	# Grand Central Portal opening straight into the Dualist Crossing (clear 19 x 36!)
	carve_stone_arch_door(st, mid_x, g_y, z1 - 3, z1, 9, 36, st.mats.stone, false)

	# Centerpiece Monument: Dualist Twin Sanctuary Pillar (height=38 -> capital clearance 35 >= 32!)
	st.place_m12(&"twin_sanctuary_pillar", Vector3i(mid_x, g_y, 42), {facing = Vector3i(0, 0, 1), height = 38})
	# Paired Opposing Sanctuaries: West Solar Altar & East Lunar Altar!
	st.place_m5(&"altar_stone", Vector3i(43, g_y, 24), {facing = Vector3i(0, 0, 1)})
	st.place_m5(&"altar_stone", Vector3i(101, g_y, 24), {facing = Vector3i(0, 0, 1)})
	ceiling_lantern(st, 43, wall_top - 2, 54, g_y, false)
	ceiling_lantern(st, 101, wall_top - 2, 54, g_y, true)

	# Forecourt Dualist Aspect Pedestals (West Solar Brazier, East Lunar Cold-Lantern Basin!)
	st.fill_stone_box(Vector3i(42, -1, 106), Vector3i(48, 10, 112), sun_st)
	st.fill_box_g(Vector3i(44, 11, 108), Vector3i(46, 13, 110), &"ember", 0)
	st.add_light(Vector3(st.wp(45, 15, 109)), &"FIRE", 1.3, 6.0)
	st.fill_stone_box(Vector3i(96, -1, 106), Vector3i(102, 10, 112), moon_st)
	st.fill_box_g(Vector3i(98, 11, 108), Vector3i(100, 13, 110), &"coldlamp", 0)
	st.add_light(Vector3(st.wp(99, 15, 109)), &"COLD", 1.3, 6.0)

	st.door_world_pos = st.wp(mid_x, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"twin_naves", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + 22, st.origin.z + 34, 100, 50), rooms = [&"nave", &"sanctuary"]},
	]
	st.add_slot(&"shrine", &"twin_temple_solar_priest", st.wp(43, g_y, 40), &"ground", &"sanctuary", Vector3i(0, 0, -1), &"altar_stone")
	st.add_slot(&"shrine", &"twin_temple_lunar_priest", st.wp(101, g_y, 40), &"ground", &"sanctuary", Vector3i(0, 0, -1), &"altar_stone")
	st.add_slot(&"work", &"twin_temple_warden", st.wp(mid_x, g_y, 76), &"ground", &"nave", Vector3i(0, 0, 1), &"twin_sanctuary_pillar")
	st.cutaway_y = 42


# ===================================================================== 13. HOLY WELL (Flagship Monument!)

static func _build_holy_well(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var moss_g: StringName = st.mats.moss
	var wat_g: StringName = st.mats.water
	var tim_g: StringName = st.mats.timber
	var mid_x := 58

	# Mossy flagstone pilgrimage path entering wide south enclosure opening
	st.paint_path(mid_x - 10, 74, mid_x + 10, st.lot.z - 2, st.mats.cobble)
	st.paint_path(28, 36, 88, 92, st.mats.cobble)

	# Natural Mossy North Spring Cliff Grotto & Shimmering Spring Trickle (lx = 12..104, lz = 6..32, h = 54)
	for lz in range(6, 33):
		for lx in range(12, 105):
			var dx := float(lx - mid_x) / 46.0
			var dz := float(lz - 10) / 22.0
			var d2 := dx * dx + dz * dz
			if d2 <= 1.05:
				var n := VoxelVolume.value_noise(float(lx + int(st.plan.seed)) / 8.0, float(lz) / 8.0, 13)
				var h := int((46.0 + n * 12.0) * sqrt(maxf(0.0, 1.05 - d2)))
				for y in range(-2, h):
					var top := y >= h - 3
					if top and n > 0.42:
						st.put_g(lx, y, lz, moss_g, -1)
					else:
						st.fill_stone_box(Vector3i(lx, y, lz), Vector3i(lx, y, lz), st_g)
	# Sacred Spring Waterfall Trickle down center of north grotto face feeding a mossy stone rill to the well!
	for y in range(0, 26):
		st.fill_box_g(Vector3i(mid_x - 2, y, 28), Vector3i(mid_x + 2, y, 29), wat_g, 1 if y % 3 == 0 else 0)
	for lz in range(29, 44):
		st.fill_box_g(Vector3i(mid_x - 2, -1, lz), Vector3i(mid_x + 2, -1, lz), wat_g, 1)

	# Centerpiece Sacred Healing Well Pavilion (M12GrandSacredOps.holy_well_canopy at (58, 0, 54)!)
	st.place_m12(&"holy_well_canopy", Vector3i(mid_x, 0, 54), {facing = Vector3i(0, 0, 1), radius = 12})

	# West Gnarled Sacred Rag-Tree hung with matte cloth votive ribbons (strictly attached to solid wood boughs!)
	var tx := 22
	var tz := 62
	for y in range(-2, 40):
		var tr := 3 if y < 8 else (2 if y < 28 else 1)
		st.fill_box_g(Vector3i(tx - tr, y, tz - tr), Vector3i(tx + tr, y, tz + tr), &"bark", -1)
	# Solid horizontal oak limbs radiating out to hold matte prayer rags (0 floaters!)
	st.fill_timber_box(Vector3i(tx, 26, tz), Vector3i(tx + 12, 28, tz + 1), false, &"bark")
	st.fill_timber_box(Vector3i(tx - 10, 28, tz), Vector3i(tx, 30, tz + 1), false, &"bark")
	st.fill_timber_box(Vector3i(tx, 30, tz - 8), Vector3i(tx + 1, 32, tz + 10), false, &"bark")
	# Matte cloth prayer rags hanging 6-connected directly underneath solid limbs!
	var rag_cols: Array[StringName] = [&"rug", &"linen", &"dpaint", &"gold"]
	for rx_i in 4:
		var rx := tx + 4 + rx_i * 2
		st.fill_box_g(Vector3i(rx, 21, tz), Vector3i(rx, 25, tz), rag_cols[rx_i % rag_cols.size()], 0)
	for rz_i in 3:
		var rz := tz + 3 + rz_i * 2
		st.fill_box_g(Vector3i(tx, 25, rz), Vector3i(tx, 29, rz), rag_cols[(rz_i + 1) % rag_cols.size()], 0)
	# Soft swaying leafy canopy crown atop solid branches (leaf sway > 0 -> non-solid, never holds solid blocks!)
	for dy in range(0, 16):
		var lr := 12 - absi(dy - 6)
		for dz in range(-lr, lr + 1):
			for dx in range(-lr, lr + 1):
				if dx * dx + dz * dz <= lr * lr + 2:
					var px := tx + dx
					var py := 32 + dy
					var pz := tz + dz
					if st.vol.get_voxel(st.origin.x + px, st.origin.y + py, st.origin.z + pz) == 0:
						st.put_g(px, py, pz, st.mats.leaf, -1)

	# East Wayside Shrine Niche & Votive Lamp Bench (asymmetric!)
	st.fill_stone_box(Vector3i(88, -1, 52), Vector3i(102, 26, 68), st_g)
	st.clear_box(Vector3i(88, 8, 56), Vector3i(95, 20, 64))
	st.fill_box_g(Vector3i(94, 8, 59), Vector3i(96, 12, 61), &"gold", 1)
	st.put_g(92, 8, 60, &"brass", 0)
	st.put_g(92, 9, 60, &"lamp", 0)
	st.add_light(Vector3(st.wp(90, 12, 60)), &"LAMP", 1.3, 6.0)
	for step in 7:
		st.fill_box_g(Vector3i(87 + step, 27 + step, 51 + step), Vector3i(103 - step, 27 + step, 69 - step), st.mats.roof, step % 2)

	# Low Mossy Drystone Sanctuary Enclosure Ring Wall with Wide South Entrance (lx = 44..72 open!)
	for lx in range(10, 107):
		if lx < 44 or lx > 72:
			st.fill_stone_box(Vector3i(lx, -2, 96), Vector3i(lx, 10, 98), st_g)
	for lz in range(28, 99):
		st.fill_stone_box(Vector3i(10, -2, lz), Vector3i(12, 10, lz), st_g)
		st.fill_stone_box(Vector3i(104, -2, lz), Vector3i(106, 10, lz), st_g)
	# Timber lych-arch framing south entrance (headroom = 36!)
	for sx: int in [43, 73]:
		st.fill_timber_box(Vector3i(sx - 1, -1, 95), Vector3i(sx + 1, 36, 99), true, tim_g)
	st.fill_timber_box(Vector3i(42, 36, 95), Vector3i(74, 38, 99), false, tim_g)
	for s in 5:
		st.fill_box_g(Vector3i(41 + s, 39 + s, 94 + s), Vector3i(75 - s, 39 + s, 100 - s), st.mats.roof, s % 2)

	st.door_world_pos = st.wp(mid_x, 0, 97)
	st.floors = [
		{id = &"ground", name = &"spring_precinct", y = st.origin.y, rect = Rect2i(st.origin.x + 30, st.origin.z + 72, 56, 22), rooms = [&"shrine_niche"]},
	]
	st.add_slot(&"shrine", &"holy_well_pilgrim", st.wp(mid_x, 0, 82), &"ground", &"shrine_niche", Vector3i(0, 0, -1), &"holy_well_canopy")
	st.add_slot(&"work", &"holy_well_keeper", st.wp(78, 0, 78), &"ground", &"shrine_niche", Vector3i(-1, 0, 0))
	st.cutaway_y = 42


# ===================================================================== 14. SKY BURIAL TOWER (dark = true)

static func _build_sky_burial_tower(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = &"cstone"
	var cob_g: StringName = st.mats.cobble
	var mid_x := 62
	var deck_y := 20

	# Somber stone pilgrimage track & bone-fenced ceremonial precinct
	st.paint_path(mid_x - 12, 92, mid_x + 12, st.lot.z - 2, cob_g)
	st.paint_path(16, 72, 108, 102, st.mats.path)

	# Monumental Cylindrical Tower of Silence (Dakhma) Drum (M12GrandSacredOps.sky_burial_dakhma_ring!)
	# Centered at (62, 0, 44), radius=24, deck_y=20, height=44 -> stark monumental cylindrical exposure tower!
	st.place_m12(&"sky_burial_dakhma_ring", Vector3i(mid_x, 0, 44), {
		facing = Vector3i(0, 0, 1),
		radius = 24,
		height = 44,
		deck_y = deck_y,
	})
	# Open wide South Open-Sky Portal straight through Dakhma drum wall onto the South Stone Terrace Landing!
	st.clear_box(Vector3i(mid_x - 9, deck_y, 60), Vector3i(mid_x + 9, 52, 74))
	# Grounded flanking portal jamb piers bonded solidly to the 44-tall drum wall
	st.fill_stone_box(Vector3i(mid_x - 11, deck_y, 64), Vector3i(mid_x - 10, 44, 69), st_g)
	st.fill_stone_box(Vector3i(mid_x + 10, deck_y, 64), Vector3i(mid_x + 11, 44, 69), st_g)

	# Elevated South Stone Terrace Landing (lx = 48..76, lz = 68..88, stand y = deck_y = 20!)
	st.fill_stone_box(Vector3i(48, -4, 68), Vector3i(76, deck_y - 1, 88), st_g)
	st.fill_box_g(Vector3i(49, deck_y - 1, 69), Vector3i(75, deck_y - 1, 87), cob_g, -1)
	# Straight 17-Wide Stone Access Stair climbing West-to-East (0 -> 20, foot_x=28, dir_x=+1, run=20 -> arr_x=48)!
	var sl := build_straight_stair(st, st.origin.y, st.origin.y + deck_y,
			st.origin.x + 28, st.origin.z + 70, STAIR_WIDTH, 1,
			st.origin.x + 10, st.origin.x + 112, st.origin.z + 66, st.origin.z + 92,
			&"ground", &"dakhma_terrace", STAIR_GOING, false, false, true)
	st.anchors[&"stair"] = sl

	# Outer Ritual Bone-Fence Precinct Boundary (West, East & South flanking wide open entry lx=48..76!)
	st.place_m5(&"bone_fence", Vector3i(12, 0, 56), {facing = Vector3i(1, 0, 0), half_w = 24})
	st.place_m5(&"bone_fence", Vector3i(112, 0, 56), {facing = Vector3i(-1, 0, 0), half_w = 24})
	st.place_m5(&"bone_fence", Vector3i(30, 0, 102), {facing = Vector3i(0, 0, 1), half_w = 14})
	st.place_m5(&"bone_fence", Vector3i(94, 0, 102), {facing = Vector3i(0, 0, 1), half_w = 14})

	# Lit Route (STYLE_RULES C7!): West Watcher's Stone Cairn & Warm Fire-Brazier + East Carrion-Roost Dead Tree!
	st.fill_stone_box(Vector3i(18, -1, 90), Vector3i(24, 14, 96), st_g)
	st.fill_box_g(Vector3i(20, 15, 92), Vector3i(22, 17, 94), &"ember", 0)
	st.add_light(Vector3(st.wp(21, 19, 93)), &"FIRE", 1.3, 6.0)
	# Cold lantern beside Dakhma terrace doorway
	st.fill_stone_box(Vector3i(72, deck_y, 72), Vector3i(74, deck_y + 16, 74), st_g)
	st.put_g(73, deck_y + 17, 73, &"coldlamp", 0)
	st.add_light(Vector3(st.wp(73, deck_y + 18, 73)), &"COLD", 1.3, 6.0)
	# Asymmetric East dead gnarled roost snag tree (strictly grounded 6-connected wood!)
	for y in range(-2, 42):
		var r := 3 if y < 10 else 2
		st.fill_box_g(Vector3i(98 - r, y, 76 - r), Vector3i(98 + r, y, 76 + r), &"bark", -1)
	st.fill_timber_box(Vector3i(88, 28, 76), Vector3i(98, 30, 78), false, &"bark")
	st.fill_timber_box(Vector3i(98, 34, 76), Vector3i(106, 36, 78), false, &"bark")

	# Strict dark_anchors on the concentric Dakhma exposure terrace (STYLE_RULES §7.2!)
	# Keeps south terrace portal & slot (62, 20, 56) 100% unobstructed!
	st.register_dark_anchor(&"dakhma_bier_west", &"sky_burial_bier", Vector3i(44, deck_y, 38), Vector3i(54, deck_y + 2, 48), Vector3i(49, deck_y, 43))
	st.register_dark_anchor(&"dakhma_bier_east", &"sky_burial_bier", Vector3i(70, deck_y, 38), Vector3i(80, deck_y + 2, 48), Vector3i(75, deck_y, 43))
	st.register_dark_anchor(&"dakhma_terrace_stain", &"floor_stain", Vector3i(56, deck_y - 1, 52), Vector3i(68, deck_y - 1, 60), Vector3i(62, deck_y - 1, 56))

	st.door_world_pos = st.wp(mid_x, 0, 102)
	st.floors = [
		{id = &"ground", name = &"dakhma_precinct", y = st.origin.y, rect = Rect2i(st.origin.x + 20, st.origin.z + 88, 84, 16), rooms = [&"sky_burial_tower"]},
		{id = &"dakhma_terrace", name = &"exposure_terrace", y = st.origin.y + deck_y, rect = Rect2i(st.origin.x + 50, st.origin.z + 52, 24, 32), rooms = [&"sky_burial_tower"]},
	]
	st.add_slot(&"work", &"sky_burial_watcher", st.wp(mid_x, 0, 94), &"ground", &"sky_burial_tower", Vector3i(0, 0, 1))
	st.add_slot(&"shrine", &"sky_burial_priest", st.wp(mid_x, deck_y, 76), &"dakhma_terrace", &"sky_burial_tower", Vector3i(0, 0, -1), &"sky_burial_dakhma_ring")
	st.cutaway_y = 48


# ===================================================================== 15. COLUMBARIUM (Flagship Monument!)

static func _build_columbarium(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var trim_g: StringName = &"whitewash" if (not bool(st.prof.is_underground) and st.pal.groups.has(&"whitewash")) else st_g
	var roof_g: StringName = &"tile" if (not bool(st.prof.is_underground) and st.pal.groups.has(&"tile")) else st.mats.roof
	var dome_g: StringName = st.mats.copper
	var mid_x := 66

	# Tranquil cobbled memorial garden court & south entrance walk
	st.paint_path(mid_x - 14, 88, mid_x + 14, st.lot.z - 2, st.mats.cobble)
	st.paint_path(18, 22, 114, 92, st.mats.cobble)

	# Monumental Main North Ash-Urn Cloister Wall (M12GrandSacredOps.columbarium_urn_wall at (60, 0, 22)!)
	st.place_m12(&"columbarium_urn_wall", Vector3i(56, 0, 22), {facing = Vector3i(0, 0, 1), half_w = 32, height = 40})
	# Sheltering pitched classical tile cornice roof crowning the North Urn Wall!
	for step in 8:
		st.fill_box_g(Vector3i(22 + step, 46 + step, 15 + step), Vector3i(90 - step, 46 + step, 29 - step), roof_g, step % 2)

	# West Wing Flanking Columbarium Urn Gallery (M12GrandSacredOps.columbarium_urn_wall at (20, 0, 60)!)
	st.place_m12(&"columbarium_urn_wall", Vector3i(20, 0, 60), {facing = Vector3i(1, 0, 0), half_w = 22, height = 36})
	for step in 7:
		st.fill_box_g(Vector3i(14 + step, 42 + step, 36 + step), Vector3i(26 - step, 42 + step, 84 - step), roof_g, step % 2)

	# Asymmetric East Ribbed Funerary Rotunda Dome Pavilion (center (104, 0, 34), radius=14, reaches y = 94!)
	var dcx := 104
	var dcz := 34
	for y in range(-4, 52):
		for dz in range(-14, 15):
			for dx in range(-14, 15):
				var d2 := dx * dx + dz * dz
				if d2 <= 200:
					var edge := d2 >= 115
					var arch := y >= 0 and y < 34 and ((absi(dx) <= 5 and dz > 0) or (absi(dz) <= 5 and dx < 0))
					if y <= 0 or y >= 46:
						st.fill_stone_box(Vector3i(dcx + dx, y, dcz + dz), Vector3i(dcx + dx, y, dcz + dz), trim_g)
					elif edge and not arch:
						st.fill_stone_box(Vector3i(dcx + dx, y, dcz + dz), Vector3i(dcx + dx, y, dcz + dz), trim_g)
	build_ribbed_dome(st, dcx, 52, dcz, 14, 18, dome_g, trim_g, &"gold")
	# Warm bronze memorial urn pedestal inside rotunda
	st.fill_stone_box(Vector3i(dcx - 3, 1, dcz - 3), Vector3i(dcx + 3, 9, dcz + 3), st_g)
	st.fill_box_g(Vector3i(dcx - 2, 10, dcz - 2), Vector3i(dcx + 2, 15, dcz + 2), &"brass", 1)
	st.add_light(Vector3(st.wp(dcx, 22, dcz)), &"LAMP", 1.3, 6.0)

	# East Low Enclosure Balustrade & Trimmed Memorial Hedges + South Classical Pedimented Portal Arch!
	for lz in range(48, 95):
		st.fill_stone_box(Vector3i(114, -2, lz), Vector3i(116, 12, lz), st_g)
	for lx in range(14, 117):
		if absi(lx - mid_x) > 10:
			st.fill_stone_box(Vector3i(lx, -2, 92), Vector3i(lx, 12, 94), st_g)
	# South Pedimented Memorial Archway (clear 19 x 36!)
	st.fill_stone_box(Vector3i(mid_x - 14, -2, 90), Vector3i(mid_x + 14, 42, 96), trim_g)
	carve_stone_arch_door(st, mid_x, 0, 90, 96, 9, 36, trim_g, false)
	for step in 8:
		st.fill_stone_box(Vector3i(mid_x - 15 + step * 2, 43 + step, 90), Vector3i(mid_x + 15 - step * 2, 43 + step, 96), trim_g)

	# Memorial Garden Stone Benches & Trimmed Cypress Planters (keeping center lane lx = 54..78 100% open!)
	for cx_p: int in [44, 92]:
		st.fill_stone_box(Vector3i(cx_p - 3, 0, 62), Vector3i(cx_p + 3, 4, 68), st_g)
		st.fill_box_g(Vector3i(cx_p - 2, 4, 63), Vector3i(cx_p + 2, 4, 67), &"soil", 0)
		st.fill_timber_box(Vector3i(cx_p, 5, 65), Vector3i(cx_p, 20, 65), true, &"bark")
		for dy in range(6, 24):
			var cr := 3 if dy < 16 else (2 if dy < 21 else 1)
			for dz in range(-cr, cr + 1):
				for dx in range(-cr, cr + 1):
					if dx * dx + dz * dz <= cr * cr and (dx != 0 or dz != 0 or dy > 20):
						st.put_g(cx_p + dx, dy, 65 + dz, st.mats.leaf, -1)

	st.door_world_pos = st.wp(mid_x, 0, 93)
	st.floors = [
		{id = &"ground", name = &"memorial_court", y = st.origin.y, rect = Rect2i(st.origin.x + 34, st.origin.z + 36, 56, 52), rooms = [&"columbarium"]},
	]
	st.add_slot(&"shrine", &"columbarium_mourner", st.wp(mid_x, 0, 44), &"ground", &"columbarium", Vector3i(0, 0, -1), &"columbarium_urn_wall")
	st.add_slot(&"work", &"columbarium_custodian", st.wp(mid_x, 0, 74), &"ground", &"columbarium", Vector3i(0, 0, 1))
	st.cutaway_y = 44


# ===================================================================== 16. LEPER HOUSE (dark = true)

static func _build_leper_house(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = &"cstone"
	var tim_g: StringName = st.mats.timber
	var roof_g: StringName = st.mats.roof if not bool(st.prof.is_underground) else &"slate"
	var mid_x := 68
	var g_y := 4
	var x0 := 18
	var x1 := 98
	var z0 := 18
	var z1 := 66
	var wall_top := 46

	# Gravel quarantine approach lane & lime-dusted courtyard
	st.paint_path(mid_x - 10, 68, mid_x + 10, st.lot.z - 2, st.mats.path)
	st.paint_path(18, 68, 118, 96, st.mats.path)

	# Low Weathered Stone Quarantine Enclosure Wall (lx = 10..126, lz = 10..98, h = 16) with Wide South Gate!
	for lx in range(10, 127):
		st.fill_stone_box(Vector3i(lx, -2, 10), Vector3i(lx, 16, 12), st_g)
		if absi(lx - mid_x) > 10:
			st.fill_stone_box(Vector3i(lx, -2, 96), Vector3i(lx, 16, 98), st_g)
	for lz in range(10, 99):
		st.fill_stone_box(Vector3i(10, -2, lz), Vector3i(12, 16, lz), st_g)
		st.fill_stone_box(Vector3i(124, -2, lz), Vector3i(126, 16, lz), st_g)

	# Iconic Roadside Quarantine Bell-Tower & Alms-Passing Hatch flanking East side of South Gate!
	st.place_m12(&"leper_quarantine_bell", Vector3i(88, 0, 96), {facing = Vector3i(0, 0, 1)})
	# West gatepost stone pier with lime-wash warning cross
	st.fill_stone_box(Vector3i(54, -2, 94), Vector3i(57, 22, 100), st_g)
	st.fill_box_g(Vector3i(55, 10, 100), Vector3i(56, 18, 100), &"chalk", 0)

	# Long Modest Timber-and-Stone Lazar Infirmary Range (lx = 18..98, lz = 18..66, g_y = 4)
	st.fill_stone_box(Vector3i(x0 - 1, -6, z0 - 1), Vector3i(x1 + 1, g_y - 1, z1 + 1), st_g)
	st.fill_box_g(Vector3i(x0 + 3, g_y - 1, z0 + 3), Vector3i(x1 - 3, g_y - 1, z1 - 3), st.mats.plank, -1)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x1, wall_top, z0 + 2), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z1 - 2), Vector3i(x1, wall_top, z1), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x0 + 2, wall_top, z1), st_g)
	st.fill_stone_box(Vector3i(x1 - 2, g_y, z0), Vector3i(x1, wall_top, z1), st_g)
	# Solid Timber Attic Ceiling Deck at wall_top - 1 .. wall_top + Pitched Infirmary Roof + Warm West Chimney!
	st.fill_timber_box(Vector3i(x0, wall_top - 1, z0), Vector3i(x1, wall_top, z1), false, tim_g)
	for step in 26:
		var ry := wall_top + 1 + step
		var rz0 := z0 - 2 + step
		var rz1 := z1 + 2 - step
		if rz0 > rz1:
			break
		st.fill_box_g(Vector3i(x0 - 2, ry, rz0), Vector3i(x1 + 2, ry, rz1), roof_g, step % 2)
		st.fill_stone_box(Vector3i(x0, ry, rz0 + 1), Vector3i(x0 + 2, ry, rz1 - 1), st_g)
		st.fill_stone_box(Vector3i(x1 - 2, ry, rz0 + 1), Vector3i(x1, ry, rz1 - 1), st_g)
	st.fill_stone_box(Vector3i(x0 - 4, 0, 38), Vector3i(x0, wall_top + 32, 46), st_g)

	# East Attached Stone Lazar Chapel End (lx = 98..120, lz = 26..58, open interior archway from infirmary!)
	st.fill_stone_box(Vector3i(98, -6, 26), Vector3i(120, g_y - 1, 58), st_g)
	st.fill_stone_box(Vector3i(98, g_y, 26), Vector3i(120, 44, 58), st_g)
	st.clear_box(Vector3i(96, g_y, 30), Vector3i(116, 40, 54))
	st.fill_box_g(Vector3i(96, g_y - 1, 30), Vector3i(116, g_y - 1, 54), st.mats.floor, -1)
	st.fill_box_g(Vector3i(119, g_y + 12, 39), Vector3i(120, g_y + 28, 45), &"stained", 1)
	for step in 16:
		st.fill_box_g(Vector3i(98, 45 + step, 25 + step), Vector3i(122 - step / 2, 45 + step, 59 - step), roof_g, step % 2)
	st.fill_box_g(Vector3i(112, 60, 42), Vector3i(112, 70, 42), &"brass", 1)
	st.fill_box_g(Vector3i(112, 66, 40), Vector3i(112, 66, 44), &"brass", 1)

	# Wide Infirmary South Arched Doorway (clear 17 x 34!) + Steps
	carve_stone_arch_door(st, mid_x, g_y, z1 - 2, z1, 8, 34, st_g, false)
	build_entry_steps(st, mid_x, z1, 10, g_y, st_g)

	# Interior Infirmary Dormitory Cots, Warm Hearth, & East Chapel Altar + Warm Lantern Route (C2/C7)!
	pallet_bed(st, 24, g_y, 24, true)
	pallet_bed(st, 24, g_y, 44, true)
	st.kit.table(st.wp(48, g_y, 22), 14, 8, 11)
	st.kit.candle(st.wp(54, g_y + 11, 26), 3)
	st.place_m5(&"altar_stone", Vector3i(112, g_y, 42), {facing = Vector3i(-1, 0, 0)})
	ceiling_lantern(st, mid_x, wall_top - 1, 42, g_y, false)
	ceiling_lantern(st, 38, wall_top - 1, 36, g_y, false)

	# Strict dark_anchors for STYLE_RULES §7.2 gore isolation!
	# 1. Atop west infirmary cot (cot mattress surface at g_y + 3 = 7 -> top dressing at g_y + 4 = 8!)
	st.register_dark_anchor(&"leper_cot_dress", &"leper_quarantine_bed", Vector3i(26, g_y + 4, 25), Vector3i(37, g_y + 4, 31), Vector3i(31, g_y + 4, 28))
	# 2. Infirmary treatment floor stain (at y = g_y - 1 = 3, clear of walk slots!)
	st.register_dark_anchor(&"leper_floor_stain", &"floor_stain", Vector3i(44, g_y - 1, 34), Vector3i(58, g_y - 1, 48), Vector3i(51, g_y - 1, 41))
	# 3. Exterior lime-wash quarantine yard apron (west yard, at y = -1!)
	st.register_dark_anchor(&"leper_yard_stain", &"floor_stain", Vector3i(24, -1, 74), Vector3i(44, -1, 86), Vector3i(34, -1, 80))

	st.door_world_pos = st.wp(mid_x, 0, 97)
	st.floors = [
		{id = &"ground", name = &"lazar_infirmary", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + 42, st.origin.z + 32, 62, 30), rooms = [&"dormitory", &"chapel_room", &"kitchen"]},
	]
	st.add_slot(&"work", &"leper_healer", st.wp(mid_x, g_y, 48), &"ground", &"dormitory", Vector3i(0, 0, 1))
	st.add_slot(&"shrine", &"leper_chaplain", st.wp(100, g_y, 42), &"ground", &"chapel_room", Vector3i(1, 0, 0), &"altar_stone")
	st.add_slot(&"guard", &"leper_bell_keeper", st.wp(mid_x, 0, 84), &"ground", &"dormitory", Vector3i(0, 0, 1), &"leper_quarantine_bell")
	st.cutaway_y = 38


# ===================================================================== 17. NECROPOLIS QUARTER (dark = true, Flagship Monument!)

static func _build_necropolis_quarter(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = &"cstone"
	var trim_g: StringName = st.mats.stone
	var dome_g: StringName = &"slate" if not bool(st.prof.is_underground) else &"drock"
	var mid_x := 72

	# Grand Paved Avenue of Tombs running straight North-South (lx = 56..88, lz = 10..134)
	st.paint_path(mid_x - 16, 12, mid_x + 16, st.lot.z - 2, st.mats.cobble)

	# South Carved Stone Lychgate Entrance Archway (lx = 54..90, lz = 112..118, clear 21 x 36!)
	st.fill_stone_box(Vector3i(12, -2, 114), Vector3i(54, 16, 116), st_g)
	st.fill_stone_box(Vector3i(90, -2, 114), Vector3i(132, 16, 116), st_g)
	st.fill_stone_box(Vector3i(54, -2, 112), Vector3i(90, 44, 118), st_g)
	carve_stone_arch_door(st, mid_x, 0, 112, 118, 10, 36, trim_g, true)
	for step in 10:
		st.fill_box_g(Vector3i(52 + step, 45 + step, 110 + step / 2), Vector3i(92 - step, 45 + step, 120 - step / 2), dome_g, step % 2)
	# Warm glowing bronze lychgate lantern (STYLE C2/C7 warm detail + lit route!)
	st.fill_box_g(Vector3i(mid_x - 1, 36, 119), Vector3i(mid_x + 1, 40, 121), &"iron", 0)
	st.put_g(mid_x, 37, 120, &"lamp", 0)
	st.add_light(Vector3(st.wp(mid_x, 38, 121)), &"LAMP", 1.4, 6.5)

	# WEST DOMED MAUSOLEUM CHAPEL (lx = 10..50, lz = 36..94, opens East onto Avenue via necropolis_crypt_portal!)
	st.fill_stone_box(Vector3i(10, -6, 36), Vector3i(50, 48, 94), st_g)
	st.clear_box(Vector3i(14, 0, 42), Vector3i(50, 40, 88))
	st.fill_box_g(Vector3i(14, -1, 42), Vector3i(50, -1, 88), &"dflag", -1)
	# Ribbed stone funerary dome atop West Mausoleum (reaches y = 104!)
	for y in range(49, 64):
		for dz in range(-18, 19):
			for dx in range(-18, 19):
				if dx * dx + dz * dz <= 330:
					st.fill_stone_box(Vector3i(30 + dx, y, 65 + dz), Vector3i(30 + dx, y, 65 + dz), st_g)
	build_ribbed_dome(st, 30, 64, 65, 18, 20, dome_g, trim_g, &"brass")
	var gate_hw := 9 if int(st.plan.get("rooms", 0)) >= 1 else 8      # their iron leaves take a voxel to each side
	st.place_m12(&"necropolis_crypt_portal", Vector3i(50, 0, 65), {facing = Vector3i(1, 0, 0), half_open = gate_hw, clear_h = 35})
	st.place_m5(&"sarcophagus", Vector3i(24, 0, 50), {facing = Vector3i(1, 0, 0), lid_ajar = true})

	# EAST STEPPED GOTHIC CHARNEL MAUSOLEUM & SPIRE (lx = 94..134, lz = 36..94, asymmetric taller spire y=118!)
	st.fill_stone_box(Vector3i(94, -6, 36), Vector3i(134, 52, 94), st_g)
	st.clear_box(Vector3i(94, 0, 42), Vector3i(130, 42, 88))
	st.fill_box_g(Vector3i(94, -1, 42), Vector3i(130, -1, 88), &"dflag", -1)
	for step in 18:
		st.fill_box_g(Vector3i(93 + step, 53 + step, 35), Vector3i(135 - step, 53 + step, 95), dome_g, step % 2)
	build_pointed_spire(st, 114, 71, 65, 11, 36, dome_g, &"brass", true)
	st.place_m12(&"necropolis_crypt_portal", Vector3i(94, 0, 65), {facing = Vector3i(-1, 0, 0), half_open = gate_hw, clear_h = 35})
	st.place_m5(&"sarcophagus", Vector3i(120, 0, 50), {facing = Vector3i(-1, 0, 0), lid_ajar = false})

	# NORTH GRAND TERMINUS CRYPT SANCTUARY (lx = 40..104, lz = 10..34, portal facing +Z down the Avenue!)
	st.fill_stone_box(Vector3i(40, -6, 10), Vector3i(104, 48, 34), st_g)
	st.clear_box(Vector3i(46, 0, 14), Vector3i(98, 40, 34))
	st.fill_box_g(Vector3i(46, -1, 14), Vector3i(98, -1, 34), &"dflag", -1)
	for step in 12:
		st.fill_box_g(Vector3i(39 + step, 49 + step, 9 + step), Vector3i(105 - step, 49 + step, 35 - step), dome_g, step % 2)
	st.place_m12(&"necropolis_crypt_portal", Vector3i(mid_x, 0, 32), {facing = Vector3i(0, 0, 1), half_open = gate_hw, clear_h = 35})
	# North Vault Reliquary Shelf (lx = 62..82, lz = 15..18)
	st.fill_stone_box(Vector3i(mid_x - 8, 0, 15), Vector3i(mid_x + 8, 9, 18), trim_g)
	ceiling_lantern(st, mid_x, 41, 24, 0, true)

	# Avenue Mourning Statues flanking South Court (clear of central roadway lx = 60..84!)
	for sx: int in [46, 98]:
		st.fill_stone_box(Vector3i(sx - 3, -1, 98), Vector3i(sx + 3, 12, 104), st_g)
		st.fill_stone_box(Vector3i(sx - 2, 13, 99), Vector3i(sx + 2, 24, 103), trim_g)

	# Strict dark_anchors inside the West, East & North crypt vaults (STYLE_RULES §7.2!)
	st.register_dark_anchor(&"necropolis_west_reliquary", &"crypt_reliquary", Vector3i(24, -1, 66), Vector3i(38, 10, 78), Vector3i(31, 0, 72))
	st.register_dark_anchor(&"necropolis_east_reliquary", &"crypt_reliquary", Vector3i(106, -1, 66), Vector3i(120, 10, 78), Vector3i(113, 0, 72))
	st.register_dark_anchor(&"necropolis_north_reliquary", &"crypt_reliquary", Vector3i(mid_x - 6, -1, 16), Vector3i(mid_x + 6, 12, 26), Vector3i(mid_x, 10, 17))

	st.door_world_pos = st.wp(mid_x, 0, 115)
	st.anchors[&"gate_south"] = st.wp(mid_x, 0, 130)
	st.anchors[&"gate_north"] = st.wp(mid_x, 0, 88)
	st.floors = [
		{id = &"ground", name = &"tomb_avenue", y = st.origin.y, rect = Rect2i(st.origin.x + 56, st.origin.z + 44, 32, 62), rooms = [&"necropolis_quarter"]},
	]
	st.add_slot(&"work", &"necropolis_gravedigger", st.wp(mid_x, 0, 92), &"ground", &"necropolis_quarter", Vector3i(0, 0, 1))
	st.add_slot(&"shrine", &"necropolis_crypt_warden", st.wp(mid_x, 0, 56), &"ground", &"necropolis_quarter", Vector3i(0, 0, -1), &"necropolis_crypt_portal")
	st.add_slot(&"guard", &"necropolis_west_vault", st.wp(36, 0, 64), &"ground", &"necropolis_quarter", Vector3i(1, 0, 0))
	st.cutaway_y = 42


# ===================================================================== 18. ANATOMY THEATRE (dark = true)

static func _build_anatomy_theatre(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = &"brick" if (not bool(st.prof.is_underground) and st.pal.groups.has(&"brick")) else st.mats.stone
	var trim_g: StringName = st.mats.stone
	var roof_g: StringName = &"slate" if not bool(st.prof.is_underground) else &"drock"
	var tim_g: StringName = st.mats.timber
	var mid_x := 70
	var cz := 60
	var outer_r := 52
	var inner_r := 47
	var g_y := 4
	var u_y := 40
	var wall_top := 80
	var thin := int(st.plan.get("rooms", 0)) >= 1              # the gallery one board thick but where the lamps hang: 2.2 m under it

	st.paint_path(mid_x - 14, 106, mid_x + 14, st.lot.z - 2, st.mats.cobble)

	# Massive Two-Storey Octagonal Renaissance Medical Lecture Rotunda (center (70, 60), outer_r=52, inner_r=47!)
	for lz in range(cz - outer_r, cz + outer_r + 1):
		for lx in range(mid_x - outer_r, mid_x + outer_r + 1):
			var dx := absi(lx - mid_x)
			var dz := absi(lz - cz)
			var in_outer := maxi(dx, dz) <= outer_r and dx + dz <= outer_r + outer_r / 2
			if not in_outer:
				continue
			var in_inner := maxi(dx, dz) <= inner_r and dx + dz <= inner_r + inner_r / 2
			# Grounded podium & flagstone operating floor (y = -8 .. g_y - 1)
			st.fill_stone_box(Vector3i(lx, -8, lz), Vector3i(lx, g_y - 1, lz), trim_g)
			if in_inner:
				st.put_g(lx, g_y - 1, lz, &"dflag", -1)
				# 2F Octagonal Spectator Observation Gallery Slab (with central octagonal light-well r <= 19 around (70,62)!)
				var ldx := absi(lx - mid_x)
				var ldz := absi(lz - 62)
				var in_well := maxi(ldx, ldz) <= 18 and ldx + ldz <= 27
				if not in_well:
					st.fill_timber_box(Vector3i(lx, u_y - (1 if thin and not (absi(ldx - 24) <= 1 and ldz <= 1) else 2), lz), Vector3i(lx, u_y - 1, lz), false, tim_g)
					st.put_g(lx, u_y - 1, lz, st.mats.plank, -1)
					# 2F Ceiling Ring Deck (wall_top - 1 .. wall_top, leaves central skylight well open!)
					st.fill_timber_box(Vector3i(lx, wall_top - 1, lz), Vector3i(lx, wall_top, lz), false, tim_g)
				# Safety timber viewing rail edging the 2F central observation light-well!
				var on_well_rim := (not in_well) and maxi(ldx, ldz) <= 20 and ldx + ldz <= 30
				if on_well_rim:
					st.fill_timber_box(Vector3i(lx, u_y, lz), Vector3i(lx, u_y + 9, lz), false, tim_g)
			else:
				# Heavy Octagonal Brick-and-Ashlar Rotunda Wall (y = g_y .. wall_top) with tall arched upper windows!
				var is_win := ((dx <= 4 and dz >= inner_r) or (dz <= 4 and dx >= inner_r))
				for y in range(g_y, wall_top + 1):
					if is_win and y >= u_y + 10 and y <= u_y + 30:
						st.put_g(lx, y, lz, &"pane", 0)
					elif y == u_y - 1 or y == wall_top:
						st.put_g(lx, y, lz, trim_g, 3)
					else:
						st.fill_stone_box(Vector3i(lx, y, lz), Vector3i(lx, y, lz), st_g)

	# Stepped Octagonal Slate Roof (y = wall_top+1 .. 114) + Tall Glazed Octagonal Skylight Lantern Dome (y = 112..148)!
	for step in 34:
		var rr := outer_r + 1 - step
		if rr < 18:
			break
		var ry := wall_top + 1 + step
		for lz in range(cz - rr, cz + rr + 1):
			for lx in range(mid_x - rr, mid_x + rr + 1):
				var dx := absi(lx - mid_x)
				var dz := absi(lz - cz)
				var in_r := maxi(dx, dz) <= rr and dx + dz <= rr + rr / 2
				var in_hole := maxi(dx, dz) <= rr - 4 and dx + dz <= (rr - 4) + (rr - 4) / 2
				if in_r and not in_hole:
					st.put_g(lx, ry, lz, roof_g, step % 2)
	# Iconic Glazed Octagonal Anatomy Lantern Roof Cupola (center (70, 60), radius 18, y = 112..148!)
	for y in range(112, 134):
		for dz in range(-18, 19):
			for dx in range(-18, 19):
				var oct := maxi(absi(dx), absi(dz)) <= 18 and absi(dx) + absi(dz) <= 27
				var rim := maxi(absi(dx), absi(dz)) >= 16 or absi(dx) + absi(dz) >= 25
				if oct and (rim or y >= 132):
					var mul := absi(dx) <= 1 or absi(dz) <= 1 or absi(absi(dx) - absi(dz)) <= 1 or y <= 115 or y >= 132
					st.put_g(mid_x + dx, y, cz + dz, &"iron" if mul else &"lamp", 0)
	build_ribbed_dome(st, mid_x, 134, cz, 17, 12, roof_g, &"iron", &"brass")

	# South Classical Entrance Vestibule Porch (lx = 52..88, lz = 104..116, clear 17 x 36 doorway + steps!)
	st.fill_stone_box(Vector3i(52, -6, 104), Vector3i(88, g_y - 1, 116), trim_g)
	st.fill_stone_box(Vector3i(52, g_y, 104), Vector3i(88, 44, 116), trim_g)
	st.clear_box(Vector3i(61, g_y, 100), Vector3i(79, g_y + 35, 118))
	carve_stone_arch_door(st, mid_x, g_y, 113, 116, 8, 36, trim_g, false)
	build_entry_steps(st, mid_x, 116, 11, g_y, trim_g)
	for step in 8:
		st.fill_stone_box(Vector3i(51 + step * 2, 45 + step, 104), Vector3i(89 - step * 2, 45 + step, 117), trim_g)
	# Asymmetric East Physician's Chimney Stack & Apothecary Lantern (4-way distinctness + warm detail!)
	st.fill_stone_box(Vector3i(118, -2, 54), Vector3i(126, 98, 66), trim_g)
	st.fill_box_g(Vector3i(mid_x + 14, g_y + 18, 117), Vector3i(mid_x + 16, g_y + 22, 119), &"iron", 0)
	st.put_g(mid_x + 15, g_y + 19, 118, &"lamp", 0)
	st.add_light(Vector3(st.wp(mid_x + 15, g_y + 20, 120)), &"LAMP", 1.4, 6.5)

	# 1F Centerpiece Sunken Anatomical Dissecting Ring (M12GrandSacredOps.anatomy_operating_ring at (70, 4, 62)!)
	st.place_m12(&"anatomy_operating_ring", Vector3i(mid_x, g_y, 62), {facing = Vector3i(0, 0, 1), radius = 15})
	# Warm overhead dissecting lanterns (STYLE C2/C7 lit route!)
	ceiling_lantern(st, mid_x - 24, u_y - 3, 62, g_y, false)
	ceiling_lantern(st, mid_x + 24, u_y - 3, 62, g_y, false)

	# North Chord 17-Wide Oak Stair (g_y=4 -> u_y=40, rise=36, 9 risers, 8 treads x 5 = 40 run!)
	# foot_x=50 -> arr_x=90, z_lo=22..38 -> strictly inside octagon interior [38..102] & north of operating ring (lz>=47)!
	var sl := build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 50, st.origin.z + 22, STAIR_WIDTH, 1,
			st.origin.x + 30, st.origin.x + 110, st.origin.z + 16, st.origin.z + 44,
			&"ground", &"upper", STAIR_GOING, true, true, false)
	st.anchors[&"stair"] = sl

	# 2F Medical Library Shelf & Tiered Spectator Benches overlooking central light-well!
	st.place_m12(&"library_scroll_alcove", Vector3i(36, u_y, 62), {facing = Vector3i(1, 0, 0), height = 32})
	st.fill_timber_box(Vector3i(96, u_y, 50), Vector3i(102, u_y + 6, 74), false, tim_g)
	ceiling_lantern(st, mid_x, wall_top - 1, 92, u_y, false)

	# Strict dark_anchors atop central dissecting table & pit drainage floor (STYLE_RULES §7.2!)
	# Dissecting table top is at g_y + 11 = 15 -> dark dressing rests solidly at y = 16..17 (table at z=59..65, x=63..77)!
	st.register_dark_anchor(&"anatomy_table_specimen", &"anatomy_slab", Vector3i(mid_x - 5, g_y + 12, 60), Vector3i(mid_x + 5, g_y + 13, 64), Vector3i(mid_x, g_y + 12, 62))
	st.register_dark_anchor(&"anatomy_pit_drainage", &"floor_stain", Vector3i(mid_x - 10, g_y - 1, 52), Vector3i(mid_x + 10, g_y - 1, 70), Vector3i(mid_x, g_y - 1, 62))

	st.door_world_pos = st.wp(mid_x, g_y, 114)
	st.floors = [
		{id = &"ground", name = &"anatomy_floor", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + 42, st.origin.z + 78, 56, 24), rooms = [&"anatomy_floor", &"cellar"]},
		{id = &"upper", name = &"observation_gallery", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + 44, st.origin.z + 82, 52, 20), rooms = [&"library", &"anatomy_floor"]},
	]
	st.add_slot(&"work", &"anatomy_surgeon", st.wp(mid_x, g_y, 84), &"ground", &"anatomy_floor", Vector3i(0, 0, -1), &"anatomy_operating_ring")
	st.add_slot(&"work", &"anatomy_lecturer", st.wp(mid_x, u_y, 90), &"upper", &"library", Vector3i(0, 0, -1))
	st.cutaway_y = 40
