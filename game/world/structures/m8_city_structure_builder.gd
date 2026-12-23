class_name M8CityStructureBuilder
extends RefCounted
## M8 Pack B — Port, Craft, Sacred, Fortress & Dark Structures Builder (22 types across 6+ biomes)
## (docs/STRUCTURES.md §11, docs/GAME_PLAN.md §6 M8, SCALE.md, WALKABILITY.md, STYLE_RULES.md §7).
##
## Exact 22 M8 Pack B structure types (matching data/structures/_index.json & types/*.json):
##   Port & Commerce (3):   warehouse, wharf, lighthouse
##   Craft (4):             brewery, armourer, apothecary, bellows_house
##   Sacred (6):            cathedral, monastery, hermitage, stone_circle, pilgrim_hospice, pyre_ground (dark)
##   Seats & Defence (7):   tower_house, concentric_castle, palace, curtain_wall, gatehouse, wall_tower, sea_wall
##   Dark Burial (2):       mausoleum (dark), mass_grave (dark)
##
## SiteDescriptor-compatible contract (seamless parity with M4StructureBuilder & M5StructureBuilder):
##   plan_for(b: Dictionary, ctx: Dictionary = {}) -> Dictionary
##   build(plan: Dictionary, world: VoxelVolume, origin: Vector3i) -> Dictionary
##   build_type(type_id: StringName, spec: Dictionary, world: VoxelVolume, origin: Vector3i, seed_val := 101) -> Dictionary

const ALL_TYPES: Array[StringName] = [
	&"warehouse",
	&"wharf",
	&"lighthouse",
	&"brewery",
	&"armourer",
	&"apothecary",
	&"bellows_house",
	&"cathedral",
	&"monastery",
	&"hermitage",
	&"stone_circle",
	&"pilgrim_hospice",
	&"pyre_ground",
	&"tower_house",
	&"concentric_castle",
	&"palace",
	&"curtain_wall",
	&"gatehouse",
	&"wall_tower",
	&"sea_wall",
	&"mausoleum",
	&"mass_grave",
]

const DARK_TYPES: Array[StringName] = [
	&"pyre_ground",
	&"mausoleum",
	&"mass_grave",
]

const TYPE_ALIASES := {
	&"brewhouse": &"brewery",
	&"harbour_wall": &"sea_wall",
	&"town_wall": &"curtain_wall",
	&"castle": &"concentric_castle",
	&"abbey": &"monastery",
	&"dock": &"wharf",
	&"plague_pit": &"mass_grave",
}

const GORE_LEVELS: Array[StringName] = [&"off", &"low", &"full"]

## Canonical (+Z south-facing) per-type lot dimensions (x, height, z) in voxels (1/16 m).
## Every voxel written stays strictly inside [origin .. origin + lot_size - 1] (and y >= origin.y - GROUND_PAD_DEPTH).
const LOT_SIZES := {
	&"warehouse": Vector3i(124, 152, 112),
	&"wharf": Vector3i(128, 108, 120),
	&"lighthouse": Vector3i(116, 168, 116),
	&"brewery": Vector3i(124, 148, 112),
	&"armourer": Vector3i(120, 144, 112),
	&"apothecary": Vector3i(116, 144, 112),
	&"bellows_house": Vector3i(132, 144, 112),
	&"cathedral": Vector3i(144, 172, 136),
	&"monastery": Vector3i(140, 144, 132),
	&"hermitage": Vector3i(108, 116, 108),
	&"stone_circle": Vector3i(120, 100, 120),
	&"pilgrim_hospice": Vector3i(124, 148, 112),
	&"pyre_ground": Vector3i(116, 100, 116),
	&"tower_house": Vector3i(116, 152, 116),
	&"concentric_castle": Vector3i(144, 160, 136),
	&"palace": Vector3i(144, 152, 136),
	&"curtain_wall": Vector3i(128, 120, 112),
	&"gatehouse": Vector3i(128, 148, 116),
	&"wall_tower": Vector3i(116, 152, 116),
	&"sea_wall": Vector3i(128, 108, 116),
	&"mausoleum": Vector3i(116, 136, 116),
	&"mass_grave": Vector3i(116, 96, 116),
}

const GROUND_PAD_DEPTH := 12
const STAIR_WIDTH := 17
const STAIR_RISER := 4
const STAIR_GOING := 5

const M8_BIOME_SIGNATURES := {
	&"temperate_meadow": [
		{type = &"cathedral", variant = &"gothic"},
		{type = &"palace", variant = &"courtyard_palace"},
	],
	&"mixed_forest": [
		{type = &"monastery", variant = &"contemplative"},
		{type = &"brewery", variant = &"standard"},
	],
	&"pine_upland": [
		{type = &"tower_house", variant = &"border_keep"},
		{type = &"pilgrim_hospice", variant = &"pass_hospice"},
	],
	&"lakeland": [
		{type = &"wharf", variant = &"jetty"},
		{type = &"lighthouse", variant = &"standard"},
	],
	&"deepwood": [
		{type = &"stone_circle", variant = &"druid_henge"},
		{type = &"hermitage", variant = &"grotto"},
	],
	&"underdeep": [
		{type = &"concentric_castle", variant = &"bastion"},
		{type = &"mausoleum", variant = &"standard"},
	],
}


## Augments M5StructureBuilder.m5_profile(...) with the compact 2-shade `copper` metal/verdigris group
## so Brewery copper kettles & Lighthouse/Palace domes stay strictly < 255 even across all 6 biomes + M4 + M5!
static func m8_profile(biome: StringName, culture: Variant = &"", data_dir := "") -> Dictionary:
	var prof := M5StructureBuilder.m5_profile(biome, culture, data_dir)
	var pal: VoxelPalette = prof.palette
	var entries: Array = pal.get("_entries")
	if not pal.groups.has(&"copper") and entries.size() <= 252:
		pal.register_group(&"copper", ["#b8683c", "#4d8a74"], 0.0, false, VoxelPalette.Surface.METAL)
	var mats: Dictionary = prof.materials
	mats[&"copper"] = &"copper" if pal.groups.has(&"copper") else &"brass"
	prof.signatures = M8_BIOME_SIGNATURES.get(prof.biome, [])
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
	return &"warehouse"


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


static func _role_for(stype: StringName) -> StringName:
	match stype:
		&"warehouse": return &"warehouse"
		&"wharf": return &"dock"
		&"lighthouse", &"wall_tower": return &"tower"
		&"brewery", &"armourer", &"apothecary": return &"workshop"
		&"bellows_house": return &"mill"
		&"cathedral", &"monastery", &"hermitage", &"stone_circle": return &"temple"
		&"pilgrim_hospice": return &"hospice"
		&"pyre_ground", &"mausoleum", &"mass_grave": return &"crypt"
		&"tower_house", &"concentric_castle", &"palace": return &"seat"
		&"curtain_wall", &"sea_wall": return &"wall"
		&"gatehouse": return &"gate"
		_: return &"hall"


static func _default_variant(stype: StringName, biome: StringName) -> StringName:
	match stype:
		&"wharf":
			return &"naust" if biome == &"pine_upland" else (&"jetty" if biome == &"lakeland" else &"quay")
		&"apothecary":
			return &"herbalist" if biome == &"deepwood" else &"standard"
		&"armourer":
			return &"vent_forge" if biome == &"underdeep" else &"standard"
		&"pilgrim_hospice":
			return &"pass_hospice" if biome == &"pine_upland" else &"standard"
		&"monastery":
			return &"healing_order" if biome == &"lakeland" else &"contemplative"
		&"palace":
			return &"courtyard_palace"
		&"gatehouse":
			return &"causeway_gate" if biome == &"lakeland" else &"barbican"
		&"stone_circle":
			return &"druid_henge" if biome == &"deepwood" else &"standard"
	return &"standard"


## Pure deterministic planner matching Chronicle SiteDescriptor & M4/M5StructureBuilder.plan_for.
static func plan_for(b: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var raw_t: Variant = b.get("type", b.get("role", &"warehouse"))
	var requested_type := StringName(str(raw_t).strip_edges().to_lower())
	var stype := canonical_type(raw_t)
	var raw_biome: Variant = ctx.get("biome", b.get("biome", &"temperate_meadow"))
	var biome := StringName(str(raw_biome).strip_edges().to_lower())
	if not biome in M4BiomeData.M4_BIOMES:
		biome = &"temperate_meadow"

	var raw_culture: Variant = ctx.get("culture", b.get("culture", b.get("style_culture", null)))
	var raw_cmap: Variant = ctx.get("culture_map", {})
	var cmap: Dictionary = raw_cmap if raw_cmap is Dictionary else {}
	var culture_ovr := M4BiomeData.resolve_culture_id(raw_culture, biome, cmap)
	var data_dir := str(ctx.get("data_dir", "")) if typeof(ctx.get("data_dir", null)) != TYPE_NIL else ""
	var prof := m8_profile(biome, culture_ovr, data_dir)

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

	var canon_lot: Vector3i = LOT_SIZES.get(stype, Vector3i(124, 144, 116))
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


## Convenience one-shot builder accepting (type_id, spec, world, origin, seed_val).
static func build_type(type_id: StringName, spec: Dictionary, world: VoxelVolume, origin: Vector3i, seed_val := 101) -> Dictionary:
	var b := spec.duplicate(true)
	b["type"] = type_id
	if not b.has("seed"):
		b["seed"] = seed_val
	var plan := plan_for(b, spec)
	return build(plan, world, origin)


## Builds the planned M8 Pack B structure into `world` anchored at `origin` (lot NW corner, origin.y = ground air level).
static func build(plan: Dictionary, world: VoxelVolume, origin: Vector3i) -> Dictionary:
	if not is_instance_valid(world):
		return {}
	var vsz := world.get_size()
	if vsz.x <= 0 or vsz.y <= 0 or vsz.z <= 0:
		return {}
	var norm_plan: Dictionary = plan
	if not plan.has("version") or not plan.has("seed") or not plan.has("dark") or not plan.has("variant"):
		norm_plan = plan_for(plan, {})
	var stype := canonical_type(norm_plan.get("type", &"warehouse"))
	var raw_biome: Variant = norm_plan.get("biome", &"temperate_meadow")
	var biome := StringName(str(raw_biome).strip_edges().to_lower()) if typeof(raw_biome) != TYPE_NIL else &"temperate_meadow"
	if not biome in M4BiomeData.M4_BIOMES:
		biome = &"temperate_meadow"
	var culture: Variant = norm_plan.get("culture", &"")
	var data_dir: String = str(norm_plan.get("data_dir", "")) if typeof(norm_plan.get("data_dir", null)) != TYPE_NIL else ""
	var prof := m8_profile(biome, culture, data_dir)

	var bound := M4BiomeData.bind_palette_to_volume(world, prof)
	var pal: VoxelPalette = bound.palette
	prof.palette = pal
	prof.materials = bound.materials
	_apply_wealth_adaptation(prof, norm_plan)

	var facing := _quantize_facing(norm_plan.get("facing", Vector3i(0, 0, 1)))
	var canon_lot: Vector3i = LOT_SIZES.get(stype, Vector3i(124, 144, 116))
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
		&"warehouse": _build_warehouse(st)
		&"wharf": _build_wharf(st)
		&"lighthouse": _build_lighthouse(st)
		&"brewery": _build_brewery(st)
		&"armourer": _build_armourer(st)
		&"apothecary": _build_apothecary(st)
		&"bellows_house": _build_bellows_house(st)
		&"cathedral": _build_cathedral(st)
		&"monastery": _build_monastery(st)
		&"hermitage": _build_hermitage(st)
		&"stone_circle": _build_stone_circle(st)
		&"pilgrim_hospice": _build_pilgrim_hospice(st)
		&"pyre_ground": _build_pyre_ground(st)
		&"tower_house": _build_tower_house(st)
		&"concentric_castle": _build_concentric_castle(st)
		&"palace": _build_palace(st)
		&"curtain_wall": _build_curtain_wall(st)
		&"gatehouse": _build_gatehouse(st)
		&"wall_tower": _build_wall_tower(st)
		&"sea_wall": _build_sea_wall(st)
		&"mausoleum": _build_mausoleum(st)
		&"mass_grave": _build_mass_grave(st)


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
			if str(mats.door) in ["rpaint", "dpaint"]:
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
	# Also seed subtle variation on north rim so waterfront lots (south = water) stay seed-distinct!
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
			&"pyre_offerings":
				_dress_pyre_offerings(st, da, gore, seed_v)
			&"plague_pit":
				_dress_plague_pit(st, da, gore, seed_v)
			&"tomb_niche":
				_dress_tomb_niche(st, da, gore, seed_v)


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
				if n > 0.60:
					st.put_dark(da, p, st.pal.groups[&"seep"][0])
			elif gore == &"low":
				if n > 0.54:
					var sh := int(VoxelVolume.hash3(x, z, 7) * 1.99)
					st.put_dark(da, p, st.pal.groups[&"stain"][sh])
			else:
				if n > 0.50:
					var sh := int(VoxelVolume.hash3(x, z, 11) * 2.99)
					st.put_dark(da, p, st.pal.groups[&"gore"][clampi(sh, 0, int(st.pal.groups[&"gore"].size()) - 1)])
				elif n > 0.40:
					st.put_dark(da, p, st.pal.groups[&"stain"][0])


static func _dress_pyre_offerings(st: _BuildState, da: Dictionary, gore: StringName, seed_v: int) -> void:
	# Shrouded funerary bier atop pyre_bier (grounded at da.min_p.y directly on timber crib!)
	var ctr: Vector3i = da.center
	var fy: int = da.min_p.y
	if gore == &"off":
		# Clean draped white linen shroud & chalk ritual marks (0 stain, 0 gore!)
		for dz in range(-2, 3):
			for dx in range(-6, 7):
				st.put_dark(da, Vector3i(ctr.x + dx, fy, ctr.z + dz), st.pal.groups[&"linen"][0 if (dx + dz) % 2 == 0 else 1])
				if absi(dx) <= 4 and absi(dz) <= 1:
					st.put_dark(da, Vector3i(ctr.x + dx, fy + 1, ctr.z + dz), st.pal.groups[&"linen"][0])
		st.put_dark(da, Vector3i(ctr.x - 5, fy + 1, ctr.z), st.pal.groups[&"chalk"][0])
		return
	if gore == &"low":
		# Scorched rag shroud + dry bone relics + dried stain rim (0 gore!)
		for dz in range(-2, 3):
			for dx in range(-6, 7):
				var is_bone := absi(dx) >= 4 and absi(dz) <= 1
				var id: int = st.pal.groups[&"bone"][1] if is_bone else st.pal.groups[&"rag"][(dx + dz + seed_v) % 2]
				st.put_dark(da, Vector3i(ctr.x + dx, fy, ctr.z + dz), id)
				if absi(dx) <= 3 and absi(dz) <= 1:
					st.put_dark(da, Vector3i(ctr.x + dx, fy + 1, ctr.z + dz), st.pal.groups[&"bone"][0] if dx == 0 else st.pal.groups[&"stain"][0])
		return
	# Full: charred sacrifice/funerary bier with crimson gore stains & skeletal outline (matte, grounded!)
	for dz in range(-2, 3):
		for dx in range(-6, 7):
			var g_id: int = st.pal.groups[&"gore"][posmod(dx + dz, st.pal.groups[&"gore"].size())] if (absi(dx) <= 2 or absi(dz) == 2) else st.pal.groups[&"rag"][0]
			st.put_dark(da, Vector3i(ctr.x + dx, fy, ctr.z + dz), g_id)
			if absi(dx) <= 4 and absi(dz) <= 1:
				var top_id: int = st.pal.groups[&"bone"][1] if absi(dx) == 4 else st.pal.groups[&"gore"][1]
				st.put_dark(da, Vector3i(ctr.x + dx, fy + 1, ctr.z + dz), top_id)


static func _dress_plague_pit(st: _BuildState, da: Dictionary, gore: StringName, seed_v: int) -> void:
	# Grounded burial mounds inside mass_grave trench (da.min_p.y = surface layer, y+1..y+2 mounded!)
	var mn: Vector3i = da.min_p
	var mx: Vector3i = da.max_p
	var base_y: int = mn.y
	var cx := (mn.x + mx.x) / 2
	var cz := (mn.z + mx.z) / 2
	for z in range(mn.z, mx.z + 1):
		for x in range(mn.x, mx.x + 1):
			var dist := Vector2(float(x - cx) / maxf(1.0, float(mx.x - mn.x) * 0.5), float(z - cz) / maxf(1.0, float(mx.z - mn.z) * 0.5)).length()
			var n := VoxelVolume.value_noise(float(x + seed_v) / 4.0, float(z) / 4.0, 37)
			if gore == &"off":
				if dist < 0.85:
					st.put_dark(da, Vector3i(x, base_y, z), st.pal.groups[&"linen"][0] if n > 0.45 else st.pal.groups[&"chalk"][0])
					if dist < 0.52:
						st.put_dark(da, Vector3i(x, base_y + 1, z), st.pal.groups[&"canvas"][0])
			elif gore == &"low":
				if dist < 0.85:
					var id: int = st.pal.groups[&"stain"][posmod(x + z, 2)] if n > 0.62 else (st.pal.groups[&"bone"][1] if n < 0.28 else st.pal.groups[&"rag"][0])
					st.put_dark(da, Vector3i(x, base_y, z), id)
					if dist < 0.55:
						st.put_dark(da, Vector3i(x, base_y + 1, z), st.pal.groups[&"bone"][0] if (x + z) % 3 == 0 else st.pal.groups[&"rag"][1])
			else:
				if dist < 0.90:
					var id: int
					if n > 0.55:
						id = st.pal.groups[&"gore"][posmod(x + z, st.pal.groups[&"gore"].size())]
					elif n < 0.25:
						id = st.pal.groups[&"bone"][1]
					else:
						id = st.pal.groups[&"rpaint"][0] if (x % 3 == 0) else st.pal.groups[&"stain"][1]
					st.put_dark(da, Vector3i(x, base_y, z), id)
					if dist < 0.58:
						st.put_dark(da, Vector3i(x, base_y + 1, z), st.pal.groups[&"gore"][0] if (x + z) % 2 == 0 else st.pal.groups[&"bone"][1])


static func _dress_tomb_niche(st: _BuildState, da: Dictionary, gore: StringName, seed_v: int) -> void:
	_dress_floor_stain(st, da, gore, seed_v)
	var ctr: Vector3i = da.center
	if ctr.y > (da.min_p as Vector3i).y and ctr.y <= (da.max_p as Vector3i).y:
		if gore == &"off":
			st.put_dark(da, ctr, st.pal.groups[&"chalk"][0])
		elif gore == &"low":
			st.put_dark(da, ctr, st.pal.groups[&"bone"][1])
			st.put_dark(da, ctr + Vector3i(1, 0, 0), st.pal.groups[&"stain"][0])
		else:
			st.put_dark(da, ctr, st.pal.groups[&"gore"][1])
			st.put_dark(da, ctr + Vector3i(1, 0, 0), st.pal.groups[&"gore"][0])
			st.put_dark(da, ctr + Vector3i(-1, 0, 0), st.pal.groups[&"bone"][1])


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
	var cutaway_y := 36

	func _init(v: VoxelVolume, p: VoxelPalette, pr: Dictionary, pl: Dictionary, o: Vector3i, ls: Vector3i) -> void:
		vol = v
		pal = p
		prof = pr
		plan = pl
		origin = o
		lot = ls
		mats = pr.materials
		host = InteriorHost.new(v, M4BiomeData.aliased_palette(p))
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
		var x0 := clampi(origin.x + mini(a.x, b.x), maxi(0, origin.x), mini(vsz.x, origin.x + lot.x) - 1)
		var y0 := clampi(origin.y + mini(a.y, b.y), maxi(0, origin.y - GROUND_PAD_DEPTH), mini(vsz.y, origin.y + lot.y) - 1)
		var z0 := clampi(origin.z + mini(a.z, b.z), maxi(0, origin.z), mini(vsz.z, origin.z + lot.z) - 1)
		var x1 := clampi(origin.x + maxi(a.x, b.x), maxi(0, origin.x), mini(vsz.x, origin.x + lot.x) - 1)
		var y1 := clampi(origin.y + maxi(a.y, b.y), maxi(0, origin.y - GROUND_PAD_DEPTH), mini(vsz.y, origin.y + lot.y) - 1)
		var z1 := clampi(origin.z + maxi(a.z, b.z), maxi(0, origin.z), mini(vsz.z, origin.z + lot.z) - 1)
		if origin.x + maxi(a.x, b.x) < origin.x or origin.x + mini(a.x, b.x) >= origin.x + lot.x:
			return
		if origin.y + maxi(a.y, b.y) < origin.y - GROUND_PAD_DEPTH or origin.y + mini(a.y, b.y) >= origin.y + lot.y:
			return
		if origin.z + maxi(a.z, b.z) < origin.z or origin.z + mini(a.z, b.z) >= origin.z + lot.z:
			return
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

	func make_cottage_plan(bays_x: int, bays_z: int, storeys: float, facade: Dictionary, opts: Dictionary = {}) -> BuildingPlan:
		var more: Vector2i = plan.get("roomier", Vector2i.ZERO)      # a settlement's own: bays more, DoorFit
		if more != Vector2i.ZERO:
			bays_x += more.x
			bays_z += more.y
			facade = DoorFit.wider(facade, more)
			if opts.has("upper_facade"):
				opts["upper_facade"] = DoorFit.wider(opts["upper_facade"], more)
		var bp := BuildingPlan.new()
		bp.type = plan.type
		bp.seed = int(plan.seed)
		bp.culture = prof.culture
		bp.kit = pal._kit
		bp.v2 = true
		bp.bay = 16
		bp.bays_x = bays_x
		bp.bays_z = bays_z
		bp.plate = int(opts.get("plate", 44 if storeys > 1.0 else 48))
		bp.plinth_top = int(opts.get("plinth_top", 6))
		bp.eave = int(opts.get("eave", prof.proportions.eave))
		bp.verge = int(opts.get("verge", prof.proportions.verge))
		bp.pitch = float(opts.get("pitch", prof.proportions.pitch))
		bp.masonry = StringName(opts.get("masonry", prof.masonry))
		var rstyle: StringName = StringName(opts.get("roof_style", prof.roof_style))
		bp.roof = {style = rstyle}
		bp.thatch = 4 if rstyle in [&"thatch", &"turf"] else 2
		bp.facade = facade
		bp.storeys = storeys
		bp.flower_boxes = bool(opts.get("flower_boxes", false))
		bp.gable_window = opts.get("gable_window", {west = false, east = false, lo = 16, width = 10})
		var ch_ovr: Dictionary = opts.get("chimney", {side = &""})
		var ch := bp.chimney.duplicate()
		for ck in ch_ovr:
			ch[ck] = ch_ovr[ck]
		bp.chimney = ch
		bp.entrance = opts.get("entrance", {steps = true, steps_depth = 12, lamp = true, lamp_side = 1})
		bp.porch = opts.get("porch", {})
		bp.dormers = opts.get("dormers", [])
		if storeys > 1.0:
			var up_h: int = int(opts.get("upper_h", 40))
			var js: int = int(opts.get("jetty_s", 0))
			var jn: int = int(opts.get("jetty_n", 0))
			var ufac: Dictionary = opts.get("upper_facade", _default_upper_facade(bays_x, bays_z, bp.chimney.get("side", &"")))
			bp.upper = {h = up_h, jetty_s = js, jetty_n = jn, facade = ufac}
		bp.materials = bp.materials.duplicate()
		for k: StringName in bp.materials:
			if mats.has(k) and pal.groups.has(mats[k]):
				bp.materials[k] = mats[k]
		if opts.has("materials_override"):
			for k: StringName in opts.materials_override:
				var g: StringName = opts.materials_override[k]
				if pal.groups.has(g):
					bp.materials[k] = g
		return bp

	static func _default_upper_facade(bx: int, bz: int, chim_side := &"") -> Dictionary:
		var s: Array = []
		var n: Array = []
		for i in bx:
			if i == 0:
				s.append("brace_l"); n.append("brace_l")
			elif i == bx - 1:
				s.append("brace_r"); n.append("brace_r")
			else:
				s.append("window" if (i % 2 == 1) else "plain")
				n.append("window" if (i == bx / 2) else "plain")
		var w: Array = []
		var e: Array = []
		for i in bz:
			var end_tok := "brace_l" if i == 0 else ("brace_r" if i == bz - 1 else "plain")
			w.append(end_tok if (chim_side == &"west" or i != bz / 2) else "window")
			e.append(end_tok if (chim_side == &"east" or i != bz / 2) else "window")
		return {south = s, north = n, west = w, east = e}

	func build_cottage_shell(bp: BuildingPlan, local_origin: Vector3i, wall_mode_ovr := &"", slit_ovr := false) -> M4StructureBuilder._M4CottageShell:
		var cb := M4StructureBuilder._M4CottageShell.new(vol, pal, bp, wp(local_origin.x, local_origin.y, local_origin.z))
		cb.auto_interior = false
		cb.wall_infill_mode = wall_mode_ovr if wall_mode_ovr != &"" else prof.wall_mode
		cb.window_slit_mode = slit_ovr or str(prof.window_style) == "slit"
		cb.build()
		if cb.anchors.has(&"lamp") and cb.anchors[&"lamp"] is Vector3i:
			add_light(Vector3(cb.anchors[&"lamp"]), &"COLD" if (prof.is_underground or plan.dark) else &"LAMP", 1.1, 4.5)
		return cb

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
		res["hash"] = M8CityStructureBuilder._compute_world_hash(vol, origin, lot, res)
		return res


# ===================================================================== shared architectural helpers

static func build_straight_stair(st: _BuildState, g_y: int, u_y: int, foot_x: int, z_lo: int, width: int,
		dir_x: int, wall_x0: int, wall_x1: int, wall_z0: int, wall_z1: int,
		from_floor := &"ground", to_floor := &"upper", going := STAIR_GOING,
		cut_deck := true, upper_balustrade := true, stone_stair := false) -> Dictionary:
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
	var frame_g: StringName = st.mats.timber
	if along_x:
		st.fill_timber_box(Vector3i(lx, fy, lz), Vector3i(lx + 15, fy + 1, lz + 8), false, frame_g)
		st.fill_box_g(Vector3i(lx + 1, fy + 2, lz + 1), Vector3i(lx + 14, fy + 3, lz + 7), &"quilt", 0)
		st.fill_box_g(Vector3i(lx + 1, fy + 3, lz + 1), Vector3i(lx + 4, fy + 4, lz + 7), &"linen", 0)
	else:
		st.fill_timber_box(Vector3i(lx, fy, lz), Vector3i(lx + 8, fy + 1, lz + 15), false, frame_g)
		st.fill_box_g(Vector3i(lx + 1, fy + 2, lz + 1), Vector3i(lx + 7, fy + 3, lz + 14), &"quilt", 0)
		st.fill_box_g(Vector3i(lx + 1, fy + 3, lz + 1), Vector3i(lx + 7, fy + 4, lz + 4), &"linen", 0)


static func build_ribbed_dome(st: _BuildState, cx: int, base_y: int, cz: int, rad: int, dome_h: int,
		shell_g: StringName, rib_g: StringName, finial_g := &"gold") -> void:
	# Grounded solid 6-connected stepped dome crown + ribs + lantern orb finial!
	for dy in range(0, dome_h + 1):
		var t := float(dy) / float(maxi(1, dome_h))
		var dr := maxi(2, roundi(float(rad) * sqrt(maxf(0.0, 1.0 - t * t))))
		for lz in range(-dr, dr + 1):
			for lx in range(-dr, dr + 1):
				if lx * lx + lz * lz <= dr * dr + 2:
					var rib := absi(lx) <= 1 or absi(lz) <= 1
					var sh := 1 if (shell_g == &"copper" and not rib) else 0
					st.put_g(cx + lx, base_y + dy, cz + lz, rib_g if rib else shell_g, sh)
	# Lantern cupola orb & finial spire
	var top_y := base_y + dome_h + 1
	st.fill_box_g(Vector3i(cx - 2, top_y, cz - 2), Vector3i(cx + 2, top_y + 3, cz + 2), rib_g, 0)
	st.fill_box_g(Vector3i(cx - 1, top_y + 4, cz - 1), Vector3i(cx + 1, top_y + 6, cz + 1), finial_g, 1)
	st.fill_box_g(Vector3i(cx, top_y + 7, cz), Vector3i(cx, top_y + 12, cz), finial_g, 0)


static func build_pointed_spire(st: _BuildState, cx: int, base_y: int, cz: int, half_w: int, spire_h: int,
		roof_g: StringName, trim_g := &"gold", cross_finial := true) -> void:
	for dy in range(0, spire_h):
		var t := float(dy) / float(maxi(1, spire_h - 1))
		var hw := maxi(0, roundi(float(half_w) * (1.0 - t)))
		for lz in range(-hw, hw + 1):
			for lx in range(-hw, hw + 1):
				if hw >= 3 and absi(lx) == hw and absi(lz) == hw:
					continue
				st.put_g(cx + lx, base_y + dy, cz + lz, roof_g, posmod(dy, 2))
	var fy := base_y + spire_h
	st.fill_box_g(Vector3i(cx, fy, cz), Vector3i(cx, fy + 7, cz), trim_g, 1)
	if cross_finial:
		st.fill_box_g(Vector3i(cx - 2, fy + 4, cz), Vector3i(cx + 2, fy + 4, cz), trim_g, 1)
	else:
		# Fortress turret orb & pennant spike (no church crossbar!)
		st.fill_box_g(Vector3i(cx - 1, fy, cz - 1), Vector3i(cx + 1, fy + 2, cz + 1), trim_g, 1)
		st.fill_box_g(Vector3i(cx + 1, fy + 5, cz), Vector3i(cx + 4, fy + 6, cz), st.mats.ribbon, 0)


# ===================================================================== 1. WAREHOUSE

static func _build_warehouse(st: _BuildState) -> void:
	st.fill_ground_pad()
	var tim_g: StringName = st.mats.timber
	var plk_g: StringName = st.mats.plank
	var st_g: StringName = st.mats.stone
	var x0 := 18
	var z0 := 14
	var bp := st.make_cottage_plan(5, 4, 2.0, {
		south = ["plain", "loading_door", "door", "window", "brace_r"],
		north = ["brace_l", "plain", "window", "plain", "brace_r"],
		west = ["brace_l", "plain", "plain", "brace_r"],
		east = ["brace_l", "window", "plain", "brace_r"],
	}, {
		plate = 44,
		upper_h = 40,
		jetty_s = 2,
		entrance = {steps = true, steps_depth = 12, lamp = true, lamp_side = 1},
		gable_window = {west = true, east = true, lo = 16, width = 10},
	})
	var cb := st.build_cottage_shell(bp, Vector3i(x0, 0, z0))
	var g_y := 7
	var u_y: int = cb._y_up - st.origin.y
	var x1 := x0 + 80 + 16 * (st.plan.get("roomier", Vector2i.ZERO) as Vector2i).x
	var z1 := z0 + 64 + 16 * (st.plan.get("roomier", Vector2i.ZERO) as Vector2i).y
	var door_x := x0 + 2 * 16 + 8  # 58

	# Cobbled port loading apron & mooring bollards
	st.paint_path(12, z1 + 1, 112, st.lot.z - 2, st.mats.cobble)
	for bx: int in [22, 36, 86, 102]:
		st.fill_timber_box(Vector3i(bx, -1, z1 + 22), Vector3i(bx + 2, 8, z1 + 24), true, tim_g)
		st.fill_box_g(Vector3i(bx, 3, z1 + 22), Vector3i(bx + 2, 5, z1 + 24), &"rope", 0)

	# Projecting upper loading hoist beam over south bay 1 (lx = x0 + 24, beam_y = u_y + 36 -> high above steps!)
	st.place_m8(&"loading_hoist", Vector3i(x0 + 24, u_y, z1 + 3), {facing = Vector3i(0, 0, 1), beam_y = 34, ground_frame = false})
	# Exterior side cargo crates & tarped bale stack on east apron
	st.kit.crate(st.wp(x1 + 3, 0, z1 - 16), Vector3i(8, 8, 8))
	st.kit.crate(st.wp(x1 + 3, 8, z1 - 15), Vector3i(6, 6, 6))
	st.kit.barrel(st.wp(x1 + 6, 0, z1 - 4), 3, 8)
	st.kit.barrel(st.wp(x0 - 8, 0, z1 - 6), 3, 7)

	# Interior 1F storeroom: stacked goods pallets on west & east walls + counting desk
	st.kit.crate(st.wp(x0 + 5, g_y, z1 - 16), Vector3i(8, 8, 8))
	st.kit.crate(st.wp(x0 + 5, g_y + 8, z1 - 15), Vector3i(6, 6, 6))
	st.kit.barrel(st.wp(x0 + 8, g_y, z1 - 24), 3, 8)
	st.kit.table(st.wp(x1 - 20, g_y, z1 - 18), 14, 10, 12)
	st.kit.stool(st.wp(x1 - 14, g_y, z1 - 22))
	st.kit.candle(st.wp(x1 - 14, g_y + 12, z1 - 14), 3)
	ceiling_lantern(st, door_x, u_y - 2, z0 + 42, g_y, false)

	# North wall 17-wide straight stair (g_y -> u_y)
	var sl := build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 34, st.origin.z + z0 + 2, STAIR_WIDTH, 1,
			st.origin.x + x0, st.origin.x + x1, st.origin.z + z0 + 1, st.origin.z + z1,
			&"ground", &"upper", STAIR_GOING, true, true, false)
	st.anchors[&"stair"] = sl

	# 2F Upper storage loft: goods stacks + shuttered hoist hatch
	st.kit.crate(st.wp(x0 + 8, u_y, z1 - 14), Vector3i(8, 8, 8))
	st.kit.barrel(st.wp(x0 + 22, u_y, z1 - 10), 3, 8)
	st.kit.table(st.wp(x1 - 22, u_y, z1 - 16), 14, 10, 12)
	st.fill_box_g(Vector3i(x0 + 20, u_y + 2, z1 - 1), Vector3i(x0 + 28, u_y + 20, z1 + 2), plk_g, 0)
	st.fill_stone_box(Vector3i(x0 - 2, 0, z0 - 2), Vector3i(x0, 10, z0), st_g)

	st.door_world_pos = st.wp(door_x, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"storeroom", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, 76, 60), rooms = [&"storeroom", &"counting_room"]},
		{id = &"upper", name = &"storage_loft", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, 76, 60), rooms = [&"storeroom"]},
	]
	st.add_slot(&"work", &"warehouse_porter", st.wp(door_x, g_y, z1 - 14), &"ground", &"storeroom", Vector3i(0, 0, 1))
	st.add_slot(&"work", &"warehouse_clerk", st.wp(door_x + 12, g_y, z1 - 14), &"ground", &"counting_room", Vector3i(1, 0, 0))
	st.add_slot(&"shop", &"warehouse_loft_keeper", st.wp(door_x, u_y, z1 - 18), &"upper", &"storeroom", Vector3i(0, 0, 1))
	st.cutaway_y = 34


# ===================================================================== 2. WHARF

static func _build_wharf(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var tim_g: StringName = st.mats.timber
	var plk_g: StringName = st.mats.plank
	var roof_g: StringName = st.mats.roof if not bool(st.prof.is_underground) else &"slate"
	var wat_g: StringName = st.mats.water
	var quay_z := 56

	# Carve deep biome harbour water basin along south half (lz = quay_z+1 .. lot.z-1, recessed to y = -2)
	for lz in range(quay_z + 1, st.lot.z):
		for lx in range(0, st.lot.x):
			st.clear_box(Vector3i(lx, -1, lz), Vector3i(lx, 0, lz))
			st.put_g(lx, -2, lz, wat_g, -1)
			st.put_g(lx, -3, lz, st.mats.sub, 0)

	# Heavy stone quay retaining sea-wall embankment along lz = quay_z-3 .. quay_z + cobbled quay apron!
	st.fill_stone_box(Vector3i(0, -8, quay_z - 3), Vector3i(st.lot.x - 1, -1, quay_z), st_g)
	st.paint_path(6, 8, st.lot.x - 7, quay_z - 4, st.mats.cobble)

	# Wide central timber pier extending all the way to lz = lot.z - 1 (flush deck at y = -1 -> walkable stand y = 0!)
	var pier_cx := 64
	st.place_m8(&"wharf_pier", Vector3i(pier_cx, 0, quay_z + 1), {facing = Vector3i(0, 0, 1), half_w = 18, length = st.lot.z - quay_z - 2, boat = true})

	# Monumental port timber crane mounted on west side of pier shoulder (keeps central walkway lx=52..76 wide open!)
	st.place_m8(&"timber_crane", Vector3i(32, 0, quay_z - 12), {facing = Vector3i(0, 0, 1)})
	# Fishing net drying rack on east quay apron (reusing canonical M4Ops!)
	st.place_m4(&"net_rack", Vector3i(104, 0, 42), {facing = Vector3i(0, 0, 1)})

	# North-center open-front timber Dock Shed (lx = 42..92, lz = 10..36, clear headroom 36 vox!)
	var sx0 := 42
	var sx1 := 92
	var sz0 := 10
	var sz1 := 36
	st.fill_stone_box(Vector3i(sx0, -2, sz0), Vector3i(sx1, 36, sz0 + 2), st_g)
	st.fill_timber_box(Vector3i(sx0, -2, sz0), Vector3i(sx0 + 2, 36, sz1), true, tim_g)
	st.fill_timber_box(Vector3i(sx1 - 2, -2, sz0), Vector3i(sx1, 36, sz1), true, tim_g)
	st.fill_timber_box(Vector3i(sx0, 36, sz1 - 1), Vector3i(sx1, 38, sz1), false, tim_g)
	for step in 15:
		var ry := 38 + step
		var rz0 := sz0 - 3 + step
		var rz1 := sz1 + 3 - step
		if rz0 > rz1:
			break
		st.fill_box_g(Vector3i(sx0 - 3, ry, rz0), Vector3i(sx1 + 3, ry, rz0 + 1), roof_g, step % 2)
		st.fill_box_g(Vector3i(sx0 - 3, ry, rz1 - 1), Vector3i(sx1 + 3, ry, rz1), roof_g, step % 2)
		st.fill_timber_box(Vector3i(sx0, ry, rz0 + 1), Vector3i(sx0 + 1, ry, rz1 - 1), false, plk_g)
		st.fill_timber_box(Vector3i(sx1 - 1, ry, rz0 + 1), Vector3i(sx1, ry, rz1 - 1), false, plk_g)
	# Cargo crates, fish barrels & harbourmaster lantern inside dock shed (seed-varied placement!)
	var cr_off := posmod(int(st.plan.seed), 5)
	st.kit.crate(st.wp(sx0 + 5 + cr_off, 0, sz0 + 5), Vector3i(7, 7, 7))
	st.kit.barrel(st.wp(sx1 - 9 - (cr_off % 3), 0, sz0 + 6), 3, 7)
	st.add_light(Vector3(st.wp(67, 34, sz1 - 2)), &"LAMP", 1.3, 6.0)

	st.door_world_pos = st.wp(pier_cx, 0, 88)
	st.anchors[&"dock"] = st.wp(pier_cx, 0, 96)
	st.floors = [
		{id = &"ground", name = &"wharf_quay", y = st.origin.y, rect = Rect2i(st.origin.x + 48, st.origin.z + 18, 34, 92), rooms = [&"dock_shed"]},
	]
	st.add_slot(&"work", &"wharf_docker", st.wp(pier_cx, 0, 74), &"ground", &"dock_shed", Vector3i(0, 0, 1), &"wharf_pier")
	st.add_slot(&"work", &"wharf_harbourmaster", st.wp(66, 0, 26), &"ground", &"dock_shed", Vector3i(0, 0, 1))
	st.add_slot(&"shop", &"wharf_ferry_master", st.wp(pier_cx, 0, 102), &"ground", &"dock_shed", Vector3i(0, 0, 1))
	st.cutaway_y = 44


# ===================================================================== 3. LIGHTHOUSE

static func _build_lighthouse(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var band_g: StringName = &"whitewash" if not bool(st.prof.is_underground) else &"ashlar"
	var tim_g: StringName = st.mats.timber
	var fl_g: StringName = st.mats.floor
	var cx := 64
	var cz := 46
	var g_y := 7
	var u_y := 47

	# Coastal rocky headland stone terrace & south approach road
	st.paint_path(52, 76, 76, st.lot.z - 2, st.mats.cobble)
	st.fill_stone_box(Vector3i(12, -8, 12), Vector3i(104, g_y - 1, 80), st_g)
	st.fill_box_g(Vector3i(15, g_y - 1, 15), Vector3i(101, g_y - 1, 77), st.mats.cobble, -1)

	# Keeper's fortified stone annex (lx = 16..56, lz = 24..74, g_y = 7 -> upper watch terrace u_y = 47)
	var ax0 := 16
	var ax1 := 56
	var az0 := 24
	var az1 := 74
	st.fill_stone_box(Vector3i(ax0, g_y, az0), Vector3i(ax1, u_y - 1, az1), st_g)
	st.clear_box(Vector3i(ax0 + 3, g_y, az0 + 3), Vector3i(ax1 - 2, u_y - 3, az1 - 3))
	st.fill_box_g(Vector3i(ax0 + 3, g_y - 1, az0 + 3), Vector3i(ax1 - 2, g_y - 1, az1 - 3), fl_g, -1)
	# Upper watch gallery terrace deck (lx = 14..60, lz = 24..74 at y = u_y - 2 .. u_y - 1)
	st.fill_stone_box(Vector3i(14, u_y - 2, 24), Vector3i(60, u_y - 1, 74), st_g)
	st.fill_box_g(Vector3i(16, u_y - 1, 25), Vector3i(59, u_y - 1, 72), st.mats.cobble, -1)
	# Low crenellated coastal watch parapet around upper keeper terrace (leave north stair throat lx=40..60 open!)
	for lx in range(14, 61):
		var mer := posmod(lx, 10) < 6
		if lx < 40:
			st.fill_stone_box(Vector3i(lx, u_y, 24), Vector3i(lx, u_y + (13 if mer else 8), 25), st_g)
		st.fill_stone_box(Vector3i(lx, u_y, 72), Vector3i(lx, u_y + (13 if mer else 8), 74), st_g)
	for lz in range(24, 75):
		var mer := posmod(lz, 10) < 6
		st.fill_stone_box(Vector3i(14, u_y, lz), Vector3i(16, u_y + (13 if mer else 8), lz), st_g)

	# Monumental Tapered Round Stone Lighthouse Tower (center cx=74, cz=46, base r=24 -> top r=14 at y=108!)
	var tcx := 74
	var tcz := 46
	for y in range(-4, 109):
		var t := clampf(float(y) / 108.0, 0.0, 1.0)
		var rad := roundi(lerpf(23.0, 13.5, t))
		var inner_r := rad - 4
		var is_band := posmod(y / 14, 2) == 1 and y >= 12
		for dz in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= rad * rad + 4:
					if y >= g_y and y < u_y - 2 and d2 < inner_r * inner_r:
						st.put_w(st.wp(tcx + dx, y, tcz + dz), 0)
					elif d2 >= inner_r * inner_r or y < g_y or y >= u_y - 2:
						if is_band:
							st.put_g(tcx + dx, y, tcz + dz, band_g, posmod(dx + y, 2))
						else:
							st.fill_stone_box(Vector3i(tcx + dx, y, tcz + dz), Vector3i(tcx + dx, y, tcz + dz), st_g)
	# Round tower decorative interior spiral stone column (visible inside lower beacon hall!)
	for y in range(g_y, u_y - 2):
		st.fill_stone_box(Vector3i(tcx - 2, y, tcz - 2), Vector3i(tcx + 2, y, tcz + 2), st_g)
		var ang := float(y - g_y) * 0.22
		var sx := tcx + roundi(cos(ang) * 5.0)
		var sz := tcz + roundi(sin(ang) * 5.0)
		st.fill_stone_box(Vector3i(mini(tcx, sx), y, mini(tcz, sz)), Vector3i(maxi(tcx, sx), y, maxi(tcz, sz)), st_g)
	# Narrow tower slit windows climbing the lighthouse shaft
	for wy: int in [58, 76, 94]:
		st.fill_box_g(Vector3i(tcx - 1, wy, tcz + 14), Vector3i(tcx + 1, wy + 7, tcz + 22), &"pane", 0)

	# Crowning Great Lantern Room & Verdigris Cupola Dome atop tower at y = 108 (reaches y = 164!)
	st.place_m8(&"lighthouse_lantern", Vector3i(tcx, 108, tcz), {facing = Vector3i(0, 0, 1), radius = 14})

	# Connect keeper annex cleanly into ground tower chamber (wide 16 x 34 archway!)
	st.clear_box(Vector3i(ax1 - 4, g_y, 38), Vector3i(tcx - 6, g_y + 34, 54))
	# South arched doorway into keeper's hall (cx = 44, clear 15 x 34) + front steps
	carve_stone_arch_door(st, 44, g_y, az1 - 2, az1, 7, 34, st_g, true)
	build_entry_steps(st, 44, 80, 10, g_y, st_g)
	st.paint_path(34, 80, 56, st.lot.z - 2, st.mats.cobble)

	# North-side 17-wide stone watch stair (lz = 4..20, lx = 22..66 -> arr_x = 67 -> top_pos = 71, 100% open sky!)
	# Landing block strictly at lx = 67..84 (ZERO overlap with stair treads lx = 22..66!) + connecting deck to terrace!
	st.fill_stone_box(Vector3i(14, -2, 4), Vector3i(66, g_y - 1, 23), st_g)
	st.fill_stone_box(Vector3i(67, -2, 4), Vector3i(86, u_y - 1, 25), st_g)
	st.fill_box_g(Vector3i(67, u_y - 1, 4), Vector3i(85, u_y - 1, 24), st.mats.cobble, -1)
	# Flush stone bridge linking north landing (lx=67..86, lz=4..26) directly into open keeper terrace (lx=40..60, lz=24..74),
	# staying strictly at lz=22..26 so the south edge of the stair (lz=4..20) has 100% open sky headroom!
	st.fill_stone_box(Vector3i(40, u_y - 2, 22), Vector3i(86, u_y - 1, 26), st_g)
	st.fill_box_g(Vector3i(40, u_y - 1, 22), Vector3i(85, u_y - 1, 26), st.mats.cobble, -1)
	st.clear_box(Vector3i(40, u_y, 21), Vector3i(86, u_y + 38, 26))
	var sl := build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 22, st.origin.z + 4, STAIR_WIDTH, 1,
			st.origin.x + 8, st.origin.x + 92, st.origin.z + 2, st.origin.z + 22,
			&"ground", &"upper", STAIR_GOING, false, false, true)
	st.anchors[&"stair"] = sl
	# Wide west stone promenade along keeper annex (lx=4..21, lz=4..80) connecting south approach to stair foot (17, g_y, 12)!
	st.fill_stone_box(Vector3i(4, -2, 4), Vector3i(21, g_y - 1, 80), st_g)
	st.fill_box_g(Vector3i(6, g_y - 1, 6), Vector3i(20, g_y - 1, 78), st.mats.cobble, -1)
	build_entry_steps(st, 12, 80, 6, g_y, st_g)

	# Keeper's interior hearth, cot & lantern
	pallet_bed(st, ax0 + 4, g_y, az0 + 4, true)
	st.kit.table(st.wp(ax0 + 4, g_y, az1 - 16), 12, 10, 12)
	ceiling_lantern(st, 38, u_y - 3, 46, g_y, false)
	# Upper terrace spyglass post & oil cask
	st.kit.barrel(st.wp(24, u_y, 60), 3, 7)
	st.fill_timber_box(Vector3i(32, u_y, 66), Vector3i(33, u_y + 18, 67), true, tim_g)

	st.door_world_pos = st.wp(44, g_y, az1)
	st.floors = [
		{id = &"ground", name = &"hearth_room", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + ax0 + 3, st.origin.z + az0 + 3, 36, 44), rooms = [&"hearth_room", &"tower_level"]},
		{id = &"upper", name = &"lantern_gallery", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + 18, st.origin.z + 26, 40, 44), rooms = [&"lantern_room"]},
	]
	st.add_slot(&"work", &"lighthouse_keeper", st.wp(38, g_y, 48), &"ground", &"hearth_room", Vector3i(0, 0, 1))
	st.add_slot(&"sleep", &"lighthouse_bunk", st.wp(43, g_y, 34), &"ground", &"hearth_room", Vector3i(-1, 0, 0))
	st.add_slot(&"work", &"lighthouse_watch", st.wp(38, u_y, 46), &"upper", &"lantern_room", Vector3i(0, 0, 1), &"lighthouse_lantern")
	st.cutaway_y = 36


# ===================================================================== 4. BREWERY

static func _build_brewery(st: _BuildState) -> void:
	st.fill_ground_pad()
	var brk_g: StringName = st.mats.hearth_stone
	var tim_g: StringName = st.mats.timber
	var x0 := 22
	var z0 := 14
	var bp := st.make_cottage_plan(5, 4, 2.0, {
		south = ["window", "plain", "door", "window", "brace_r"],
		north = ["brace_l", "window", "plain", "window", "brace_r"],
		west = ["brace_l", "plain", "plain", "brace_r"],
		east = ["brace_l", "window", "plain", "brace_r"],
	}, {
		plate = 44,
		upper_h = 40,
		jetty_s = 2,
		entrance = {steps = true, steps_depth = 12, lamp = true, lamp_side = 1},
		gable_window = {west = false, east = true, lo = 16, width = 10},
	})
	var cb := st.build_cottage_shell(bp, Vector3i(x0, 0, z0))
	var g_y := 7
	var u_y: int = cb._y_up - st.origin.y
	var x1 := x0 + 80 + 16 * (st.plan.get("roomier", Vector2i.ZERO) as Vector2i).x
	var z1 := z0 + 64 + 16 * (st.plan.get("roomier", Vector2i.ZERO) as Vector2i).y
	var door_x := x0 + 2 * 16 + 8  # 62

	st.paint_path(door_x - 10, z1 + 1, door_x + 10, st.lot.z - 2, st.mats.cobble)

	# Iconic pyramidal brick Malt-Kiln Oast Tower & Cowl on west wall (lx = 6..22, lz = 28..52, rises to y = 136!)
	st.fill_stone_box(Vector3i(8, -2, 28), Vector3i(21, 56, 52), brk_g)
	for dy in range(0, 56):
		var shrink := dy / 8
		var kx0 := 8 + shrink
		var kx1 := 21 - shrink
		var kz0 := 28 + shrink
		var kz1 := 52 - shrink
		if kx0 > kx1 or kz0 > kz1:
			break
		st.fill_stone_box(Vector3i(kx0, 57 + dy, kz0), Vector3i(kx1, 57 + dy, kz1), brk_g)
	# Rotated whitewash/slate wooden oast kiln cowl cap at top (y = 113..126)
	st.fill_box_g(Vector3i(13, 113, 38), Vector3i(16, 122, 42), &"whitewash", 0)
	st.fill_box_g(Vector3i(13, 120, 42), Vector3i(16, 123, 47), &"whitewash", 1)

	# Exterior ale barrel yard + hanging brewer's sign bracket + upper loading hoist!
	st.place_m8(&"loading_hoist", Vector3i(x0 + 24, u_y, z1 + 3), {facing = Vector3i(0, 0, 1), beam_y = 34, ground_frame = false})
	for bi in 3:
		st.kit.barrel(st.wp(x1 + 4, 0, z1 - 24 + bi * 9), 3, 7)
	st.kit.barrel(st.wp(x0 + 6, 0, z1 + 12), 3, 7)
	# Hop vine trellis on east garden strip
	st.fill_timber_box(Vector3i(x1 + 10, -1, 20), Vector3i(x1 + 11, 28, 21), true, tim_g)
	st.fill_timber_box(Vector3i(x1 + 10, -1, 46), Vector3i(x1 + 11, 28, 47), true, tim_g)
	st.fill_timber_box(Vector3i(x1 + 10, 26, 20), Vector3i(x1 + 11, 27, 47), false, tim_g)
	st.fill_box_g(Vector3i(x1 + 9, 10, 22), Vector3i(x1 + 12, 26, 45), &"herb", -1)

	# Interior 1F vat_room: steaming riveted copper brewing kettle (M8CityOps.brew_copper_vat!) + tasting bar!
	st.place_m8(&"brew_copper_vat", Vector3i(x0 + 14, g_y, z1 - 22), {facing = Vector3i(0, 0, 1)})
	st.fill_timber_box(Vector3i(x1 - 22, g_y, z1 - 16), Vector3i(x1 - 5, g_y + 11, z1 - 11), false, tim_g)
	st.kit.barrel(st.wp(x1 - 10, g_y, z1 - 22), 3, 7)
	ceiling_lantern(st, door_x, u_y - 2, z0 + 42, g_y, false)

	# North wall 17-wide stair to 2F malting loft & brewer's chamber
	var sl := build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 38, st.origin.z + z0 + 2, STAIR_WIDTH, 1,
			st.origin.x + x0, st.origin.x + x1, st.origin.z + z0 + 1, st.origin.z + z1,
			&"ground", &"upper", STAIR_GOING, true, true, false)
	st.anchors[&"stair"] = sl

	pallet_bed(st, x1 - 20, u_y, z1 - 14, true)
	st.kit.crate(st.wp(x0 + 8, u_y, z1 - 14), Vector3i(7, 7, 7))
	st.kit.table(st.wp(x0 + 22, u_y, z1 - 16), 14, 10, 12)

	st.door_world_pos = st.wp(door_x, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"vat_room", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, 76, 60), rooms = [&"vat_room", &"shopfront"]},
		{id = &"upper", name = &"bedchamber", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, 76, 60), rooms = [&"bedchamber"]},
	]
	st.add_slot(&"work", &"brewery_master", st.wp(door_x, g_y, z1 - 20), &"ground", &"vat_room", Vector3i(-1, 0, 0), &"brew_copper_vat")
	st.add_slot(&"shop", &"brewery_tapster", st.wp(x1 - 14, g_y, z1 - 6), &"ground", &"shopfront", Vector3i(0, 0, -1))
	st.add_slot(&"sleep", &"brewery_bed", st.wp(x1 - 26, u_y, z1 - 10), &"upper", &"bedchamber", Vector3i(1, 0, 0))
	st.cutaway_y = 34


# ===================================================================== 5. ARMOURER

static func _build_armourer(st: _BuildState) -> void:
	st.fill_ground_pad()
	var tim_g: StringName = st.mats.timber
	var x0 := 18
	var z0 := 14
	var bp := st.make_cottage_plan(5, 4, 2.0, {
		south = ["window", "window", "door", "plain", "brace_r"],
		north = ["brace_l", "plain", "window", "plain", "brace_r"],
		west = ["brace_l", "plain", "plain", "brace_r"],
		east = ["brace_l", "plain", "window", "brace_r"],
	}, {
		plate = 44,
		upper_h = 40,
		jetty_s = 2,
		chimney = {side = &"west"},
		entrance = {steps = true, steps_depth = 12, lamp = true, lamp_side = 1},
		gable_window = {west = false, east = true, lo = 16, width = 10},
	})
	var cb := st.build_cottage_shell(bp, Vector3i(x0, 0, z0))
	var g_y := 7
	var u_y: int = cb._y_up - st.origin.y
	var x1 := x0 + 80 + 16 * (st.plan.get("roomier", Vector2i.ZERO) as Vector2i).x
	var z1 := z0 + 64 + 16 * (st.plan.get("roomier", Vector2i.ZERO) as Vector2i).y
	var door_x := x0 + 2 * 16 + 8  # 58

	st.paint_path(door_x - 10, z1 + 1, door_x + 10, st.lot.z - 2, st.mats.cobble)

	# Proud matte heraldic armourer's guild banner + iron-shuttered display bay on front facade
	wall_banner(st, x0 + 58, u_y + 30, z1 + 4, 4, 18, st.mats.ribbon, &"gold")
	# Side outdoor charcoal/ore coal bunker on east wall
	st.fill_timber_box(Vector3i(x1 + 2, -1, 34), Vector3i(x1 + 14, 10, 56), false, tim_g)
	st.fill_box_g(Vector3i(x1 + 3, 2, 36), Vector3i(x1 + 12, 11, 54), &"char", -1)

	# Interior 1F forge_floor & armoury: M4Ops.forge_hearth + M4Ops.anvil + M8CityOps.armour_stand!
	st.place_m4(&"forge_hearth", Vector3i(x0 + 8, g_y, z1 - 24), {facing = Vector3i(1, 0, 0)})
	st.place_m4(&"anvil", Vector3i(x0 + 24, g_y, z1 - 28), {facing = Vector3i(0, 0, 1)})
	st.place_m8(&"armour_stand", Vector3i(x1 - 20, g_y, z1 - 14), {facing = Vector3i(0, 0, 1)})
	ceiling_lantern(st, door_x, u_y - 2, z0 + 42, g_y, false)

	# North wall 17-wide stair to 2F master armourer's finishing room & bedchamber
	var sl := build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 34, st.origin.z + z0 + 2, STAIR_WIDTH, 1,
			st.origin.x + x0, st.origin.x + x1, st.origin.z + z0 + 1, st.origin.z + z1,
			&"ground", &"upper", STAIR_GOING, true, true, false)
	st.anchors[&"stair"] = sl

	st.kit.table(st.wp(x0 + 8, u_y, z1 - 16), 16, 10, 12)
	pallet_bed(st, x1 - 20, u_y, z1 - 14, true)
	st.kit.chest(st.wp(x0 + 30, u_y, z1 - 12), Vector3i(1, 0, 0), Vector3i(0, 0, 1), false)

	st.door_world_pos = st.wp(door_x, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"forge_floor", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, 76, 60), rooms = [&"forge_floor", &"armoury"]},
		{id = &"upper", name = &"bedchamber", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, 76, 60), rooms = [&"bedchamber"]},
	]
	st.add_slot(&"work", &"armourer_smith", st.wp(door_x - 10, g_y, z1 - 14), &"ground", &"forge_floor", Vector3i(-1, 0, 0), &"anvil")
	st.add_slot(&"shop", &"armourer_counter", st.wp(door_x, g_y, z1 - 14), &"ground", &"armoury", Vector3i(1, 0, 0), &"armour_stand")
	st.add_slot(&"sleep", &"armourer_bed", st.wp(x1 - 26, u_y, z1 - 10), &"upper", &"bedchamber", Vector3i(1, 0, 0))
	st.cutaway_y = 34


# ===================================================================== 6. APOTHECARY

static func _build_apothecary(st: _BuildState) -> void:
	st.fill_ground_pad()
	var tim_g: StringName = st.mats.timber
	var st_g: StringName = st.mats.stone
	var x0 := 18
	var z0 := 14
	var bp := st.make_cottage_plan(5, 4, 2.0, {
		south = ["window", "window", "door", "window", "brace_r"],
		north = ["brace_l", "window", "plain", "window", "brace_r"],
		west = ["brace_l", "window", "plain", "brace_r"],
		east = ["brace_l", "plain", "window", "brace_r"],
	}, {
		plate = 44,
		upper_h = 40,
		jetty_s = 2,
		flower_boxes = true,
		chimney = {side = &"east"},
		entrance = {steps = true, steps_depth = 12, lamp = true, lamp_side = 1},
		gable_window = {west = true, east = false, lo = 16, width = 10},
	})
	var cb := st.build_cottage_shell(bp, Vector3i(x0, 0, z0))
	var g_y := 7
	var u_y: int = cb._y_up - st.origin.y
	var x1 := x0 + 80 + 16 * (st.plan.get("roomier", Vector2i.ZERO) as Vector2i).x
	var z1 := z0 + 64 + 16 * (st.plan.get("roomier", Vector2i.ZERO) as Vector2i).y
	var door_x := x0 + 2 * 16 + 8  # 58

	st.paint_path(door_x - 8, z1 + 1, door_x + 8, st.lot.z - 2)

	# Raised stone-curbed medicinal Herb Garden flanking front SW & SE forecourt!
	for hx0: int in [14, 76]:
		var hz0 := z1 + 12
		st.fill_stone_box(Vector3i(hx0, -1, hz0), Vector3i(hx0 + 24, 3, hz0 + 18), st_g)
		st.fill_box_g(Vector3i(hx0 + 2, 1, hz0 + 2), Vector3i(hx0 + 22, 3, hz0 + 16), &"soil", 0)
		for lx in range(hx0 + 3, hx0 + 22, 3):
			for lz in range(hz0 + 3, hz0 + 16, 3):
				var fg: StringName = &"herb" if (lx + lz) % 2 == 0 else &"flower"
				st.put_g(lx, 4, lz, fg, posmod(lx, 2))
				if (lx + lz) % 3 == 0:
					st.put_g(lx, 5, lz, fg, 1)

	# Glowing coloured bottle display ledge on south front bay 1 window + iron mortar sign bracket!
	for lx in range(x0 + 19, x0 + 29, 3):
		st.fill_box_g(Vector3i(lx, 18, z1 + 2), Vector3i(lx + 1, 21, z1 + 2), &"potion" if lx % 2 == 0 else &"fungus", 0)
	st.fill_box_g(Vector3i(door_x - 10, 38, z1 + 1), Vector3i(door_x - 10, 39, z1 + 8), &"iron", 0)
	st.fill_box_g(Vector3i(door_x - 11, 34, z1 + 5), Vector3i(door_x - 9, 37, z1 + 7), &"brass", 1)

	# Interior 1F laboratory & shopfront: M8CityOps.apothecary_cabinet + M5Ops.alchemy_bench!
	st.place_m8(&"apothecary_cabinet", Vector3i(x0 + 18, g_y, z1 - 24), {facing = Vector3i(0, 0, 1)})
	st.place_m5(&"alchemy_bench", Vector3i(x1 - 18, g_y, z1 - 24), {facing = Vector3i(0, 0, 1)})
	ceiling_lantern(st, door_x, u_y - 2, z0 + 42, g_y, false)

	# North wall 17-wide stair to 2F drying loft & herbalist's bedchamber
	var sl := build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 34, st.origin.z + z0 + 2, STAIR_WIDTH, 1,
			st.origin.x + x0, st.origin.x + x1, st.origin.z + z0 + 1, st.origin.z + z1,
			&"ground", &"upper", STAIR_GOING, true, true, false)
	st.anchors[&"stair"] = sl

	pallet_bed(st, x1 - 20, u_y, z1 - 14, true)
	st.kit.table(st.wp(x0 + 8, u_y, z1 - 16), 14, 10, 12)
	st.fill_timber_box(Vector3i(x0 + 26, u_y, z1 - 10), Vector3i(x0 + 27, u_y + 18, z1 - 9), true, tim_g)

	st.door_world_pos = st.wp(door_x, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"laboratory", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, 76, 60), rooms = [&"laboratory", &"shopfront"]},
		{id = &"upper", name = &"bedchamber", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, 76, 60), rooms = [&"bedchamber"]},
	]
	st.add_slot(&"work", &"apothecary_alchemist", st.wp(x1 - 18, g_y, z1 - 12), &"ground", &"laboratory", Vector3i(0, 0, -1), &"alchemy_bench")
	st.add_slot(&"shop", &"apothecary_herbalist", st.wp(x0 + 18, g_y, z1 - 12), &"ground", &"shopfront", Vector3i(0, 0, -1), &"apothecary_cabinet")
	st.add_slot(&"sleep", &"apothecary_bed", st.wp(x1 - 26, u_y, z1 - 10), &"upper", &"bedchamber", Vector3i(1, 0, 0))
	st.cutaway_y = 34


# ===================================================================== 7. BELLOWS HOUSE

static func _build_bellows_house(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var brk_g: StringName = st.mats.hearth_stone
	var wat_g: StringName = st.mats.water
	var x0 := 18
	var z0 := 14
	var bp := st.make_cottage_plan(5, 4, 2.0, {
		south = ["window", "plain", "door", "window", "brace_r"],
		north = ["brace_l", "plain", "window", "plain", "brace_r"],
		west = ["brace_l", "plain", "plain", "brace_r"],
		east = ["brace_l", "plain", "plain", "brace_r"],
	}, {
		plate = 44,
		upper_h = 40,
		jetty_s = 0,
		entrance = {steps = true, steps_depth = 12, lamp = true, lamp_side = 1},
		gable_window = {west = true, east = false, lo = 16, width = 10},
	})
	var cb := st.build_cottage_shell(bp, Vector3i(x0, 0, z0), &"stone")
	var g_y := 7
	var u_y: int = cb._y_up - st.origin.y
	var x1 := x0 + 80  # 98
	var z1 := z0 + 64  # 78
	var door_x := x0 + 2 * 16 + 8  # 58

	st.paint_path(door_x - 10, z1 + 1, door_x + 10, st.lot.z - 2, st.mats.cobble)

	# East stone-lined Mill Race water channel (lx = x1 + 5 .. x1 + 24) driving canonical M4Ops.waterwheel!
	for lz in range(6, st.lot.z - 4):
		for lx in range(x1 + 6, x1 + 24):
			st.clear_box(Vector3i(lx, -3, lz), Vector3i(lx, 0, lz))
			st.put_g(lx, -4, lz, wat_g, -1)
			st.put_g(lx, -5, lz, st.mats.sub, 0)
		st.fill_stone_box(Vector3i(x1 + 4, -5, lz), Vector3i(x1 + 5, 2, lz), st_g)
		st.fill_stone_box(Vector3i(x1 + 24, -5, lz), Vector3i(x1 + 26, 2, lz), st_g)
	st.place_m4(&"waterwheel", Vector3i(x1 + 7, 0, 46), {facing = Vector3i(1, 0, 0), radius = 16})

	# Tall tapered stone Blast-Furnace Vent Tower rising on west flank (lx = 6..18, lz = 34..56, height 132!)
	st.fill_stone_box(Vector3i(6, -2, 34), Vector3i(17, 68, 56), brk_g)
	for dy in range(0, 56):
		var sh := dy / 10
		st.fill_stone_box(Vector3i(6 + sh, 69 + dy, 34 + sh), Vector3i(17 - sh, 69 + dy, 56 - sh), brk_g)
	st.fill_box_g(Vector3i(9, 125, 42), Vector3i(14, 127, 48), &"iron", 0)
	st.fill_box_g(Vector3i(10, 125, 43), Vector3i(13, 126, 47), &"ember", 0)

	# Interior 1F bellows & smelting floor: M8CityOps.giant_bellows coupled from east axle toward west furnace!
	st.place_m8(&"giant_bellows", Vector3i(x0 + 20, g_y, z1 - 20), {facing = Vector3i(-1, 0, 0)})
	st.kit.crate(st.wp(x1 - 14, g_y, z1 - 14), Vector3i(7, 7, 7))
	ceiling_lantern(st, door_x, u_y - 2, z0 + 42, g_y, false)

	# North wall 17-wide straight stair to 2F mechanic mezzanine
	var sl := build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 34, st.origin.z + z0 + 2, STAIR_WIDTH, 1,
			st.origin.x + x0, st.origin.x + x1, st.origin.z + z0 + 1, st.origin.z + z1,
			&"ground", &"upper", STAIR_GOING, true, true, false)
	st.anchors[&"stair"] = sl

	st.kit.table(st.wp(x0 + 8, u_y, z1 - 16), 14, 10, 12)
	st.kit.barrel(st.wp(x1 - 12, u_y, z1 - 12), 3, 7)

	st.door_world_pos = st.wp(door_x, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"mill_floor", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, 76, 60), rooms = [&"mill_floor", &"workshop_floor"]},
		{id = &"upper", name = &"upper_loft", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, 76, 60), rooms = [&"workshop_floor"]},
	]
	st.add_slot(&"work", &"bellows_operator", st.wp(door_x + 6, g_y, z1 - 14), &"ground", &"mill_floor", Vector3i(-1, 0, 0), &"giant_bellows")
	st.add_slot(&"work", &"bellows_engineer", st.wp(door_x, u_y, z1 - 18), &"upper", &"workshop_floor", Vector3i(0, 0, 1))
	st.cutaway_y = 34


# ===================================================================== 8. CATHEDRAL (Flagship Monument!)

static func _build_cathedral(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var roof_g: StringName = &"slate" if not bool(st.prof.is_underground) else &"drock"
	var fl_g: StringName = &"dflag" if st.prof.is_underground else st.mats.cobble
	var stn_g: StringName = &"stained"
	var mid_x := 72
	var g_y := 8
	var nave_x0 := 44
	var nave_x1 := 100
	var nave_z0 := 22
	var nave_z1 := 112
	var wall_top := 74  # soaring vaulted nave ceiling (66 vox clear!)

	# Grand cobbled cathedral plaza approach
	st.paint_path(mid_x - 16, nave_z1 + 1, mid_x + 16, st.lot.z - 2, st.mats.cobble)

	# Cruciform grounded foundation plinth: Nave + Transepts (lx = 18..126, lz = 44..76) + North Apse (lz = 10..24)
	st.fill_stone_box(Vector3i(nave_x0 - 2, -10, nave_z0 - 2), Vector3i(nave_x1 + 2, g_y - 1, nave_z1 + 2), st_g)
	st.fill_stone_box(Vector3i(18, -10, 44), Vector3i(126, g_y - 1, 76), st_g)
	st.fill_stone_box(Vector3i(52, -10, 10), Vector3i(92, g_y - 1, 24), st_g)

	# Main Nave Masonry Walls (4 vox thick!)
	st.fill_stone_box(Vector3i(nave_x0, g_y, nave_z0), Vector3i(nave_x0 + 3, wall_top, nave_z1), st_g)
	st.fill_stone_box(Vector3i(nave_x1 - 3, g_y, nave_z0), Vector3i(nave_x1, wall_top, nave_z1), st_g)
	st.fill_stone_box(Vector3i(nave_x0, g_y, nave_z1 - 3), Vector3i(nave_x1, wall_top, nave_z1), st_g)
	# North Choir Apse Walls
	st.fill_stone_box(Vector3i(52, g_y, 10), Vector3i(92, wall_top - 6, 13), st_g)
	st.fill_stone_box(Vector3i(52, g_y, 10), Vector3i(55, wall_top - 6, 24), st_g)
	st.fill_stone_box(Vector3i(89, g_y, 10), Vector3i(92, wall_top - 6, 24), st_g)
	st.fill_stone_box(Vector3i(nave_x0, g_y, nave_z0), Vector3i(54, wall_top, nave_z0 + 3), st_g)
	st.fill_stone_box(Vector3i(90, g_y, nave_z0), Vector3i(nave_x1, wall_top, nave_z0 + 3), st_g)
	# Projecting West & East Transept Arms (lx = 18..44 & 100..126, lz = 44..76)
	for tx_pair: Array in [[18, 44], [100, 126]]:
		var tx0: int = tx_pair[0]
		var tx1: int = tx_pair[1]
		st.fill_stone_box(Vector3i(tx0, g_y, 44), Vector3i(tx1, wall_top - 4, 47), st_g)
		st.fill_stone_box(Vector3i(tx0, g_y, 73), Vector3i(tx1, wall_top - 4, 76), st_g)
		var end_x := tx0 if tx0 < mid_x else tx1 - 3
		st.fill_stone_box(Vector3i(end_x, g_y, 44), Vector3i(end_x + 3, wall_top - 4, 76), st_g)
	# Clear spacious cruciform interior + polished flagstone floor
	st.clear_box(Vector3i(nave_x0 + 4, g_y, nave_z0 + 4), Vector3i(nave_x1 - 4, wall_top - 2, nave_z1 - 4))
	st.clear_box(Vector3i(22, g_y, 48), Vector3i(122, wall_top - 6, 72))
	st.clear_box(Vector3i(56, g_y, 14), Vector3i(88, wall_top - 8, 25))
	st.fill_box_g(Vector3i(nave_x0 + 4, g_y - 1, nave_z0 + 4), Vector3i(nave_x1 - 4, g_y - 1, nave_z1 - 4), fl_g, -1)
	st.fill_box_g(Vector3i(22, g_y - 1, 48), Vector3i(122, g_y - 1, 72), fl_g, -1)
	st.fill_box_g(Vector3i(56, g_y - 1, 14), Vector3i(88, g_y - 1, 25), fl_g, -1)
	# Crimson processional carpet runner down nave center
	st.fill_box_g(Vector3i(mid_x - 4, g_y - 1, 22), Vector3i(mid_x + 4, g_y - 1, nave_z1 - 2), &"rug", 0)

	# Steep Pitched Nave & Transept Vault Roofs (6-connected solid slab + pitched slate gable!)
	st.fill_stone_box(Vector3i(nave_x0, wall_top - 1, nave_z0), Vector3i(nave_x1, wall_top + 1, nave_z1), st_g)
	for step in 28:
		var ry := wall_top + 2 + step
		var rx0 := nave_x0 - 2 + step
		var rx1 := nave_x1 + 2 - step
		if rx0 > rx1:
			break
		st.fill_box_g(Vector3i(rx0, ry, nave_z0 - 1), Vector3i(rx1, ry, nave_z1 + 1), roof_g, step % 2)
		st.fill_stone_box(Vector3i(rx0 + 2, ry, nave_z0), Vector3i(rx1 - 2, ry, nave_z0 + 2), st_g)
		st.fill_stone_box(Vector3i(rx0 + 2, ry, nave_z1 - 2), Vector3i(rx1 - 2, ry, nave_z1), st_g)
	# Transept cross roofs & apse hip roof
	st.fill_stone_box(Vector3i(18, wall_top - 5, 44), Vector3i(126, wall_top - 3, 76), st_g)
	for step in 16:
		var ry := wall_top - 2 + step
		var rz0 := 44 - 1 + step
		var rz1 := 76 + 1 - step
		if rz0 > rz1:
			break
		st.fill_box_g(Vector3i(17, ry, rz0), Vector3i(127, ry, rz1), roof_g, step % 2)
	st.fill_stone_box(Vector3i(52, wall_top - 7, 10), Vector3i(92, wall_top - 5, 24), st_g)
	for step in 12:
		st.fill_box_g(Vector3i(52 + step, wall_top - 4 + step, 10 + step / 2), Vector3i(92 - step, wall_top - 4 + step, 24), roof_g, step % 2)

	# Twin Monumental South Facade Bell-Towers flanking the grand portal (lx = 34..54 & 90..110, rising to y = 138!)
	for tx0: int in [34, 90]:
		var tcx := tx0 + 10
		st.fill_stone_box(Vector3i(tx0, -6, nave_z1 - 14), Vector3i(tx0 + 20, 106, nave_z1 + 2), st_g)
		# Clear open belfry louvre arch near top of each bell tower (y = 84..98)
		st.clear_box(Vector3i(tcx - 4, 84, nave_z1 - 14), Vector3i(tcx + 4, 98, nave_z1 + 2))
		st.fill_box_g(Vector3i(tcx - 1, 90, nave_z1 - 6), Vector3i(tcx + 1, 98, nave_z1 - 4), &"brass", 1)  # hung bronze bell
		# Crenellated tower crown + pointed spire reaching y = 138!
		build_pointed_spire(st, tcx, 107, nave_z1 - 6, 10, 26, roof_g, &"gold")
	# Asymmetric chapter bell-turret / statue niche on West tower side so 4-way facing is unmistakable!
	st.fill_stone_box(Vector3i(26, -2, nave_z1 - 10), Vector3i(33, 52, nave_z1 - 2), st_g)
	build_pointed_spire(st, 29, 53, nave_z1 - 6, 4, 16, roof_g, &"gold")

	# Soaring Central Crossing Lantern Tower & Spire (center mid_x=72, cz=60, rises to y = 166!)
	st.fill_stone_box(Vector3i(mid_x - 11, wall_top - 4, 49), Vector3i(mid_x + 11, 118, 71), st_g)
	for sy in range(100, 113):
		st.fill_box_g(Vector3i(mid_x - 3, sy, 71), Vector3i(mid_x + 3, sy, 71), stn_g, posmod(sy, 4))
	build_pointed_spire(st, mid_x, 119, 60, 11, 40, roof_g, &"gold")

	# Four Gothic Flying Buttresses bracing West & East Nave Clerestory Walls!
	for bz: int in [34, 88]:
		st.place_m8(&"flying_buttress", Vector3i(nave_x0, 0, bz), {facing = Vector3i(-1, 0, 0), height = 56, reach = 15})
		st.place_m8(&"flying_buttress", Vector3i(nave_x1, 0, bz), {facing = Vector3i(1, 0, 0), height = 56, reach = 15})

	# Polychrome Rose Window set high above the South Grand Portal (centered at mid_x=72, base_y=48!)
	st.place_m8(&"rose_window", Vector3i(mid_x, 48, nave_z1), {facing = Vector3i(0, 0, 1), radius = 10, base_y = 0})
	# Tall stained-glass lancets in East & West transept ends + North apse
	for wx: int in [18, 125]:
		st.fill_box_g(Vector3i(wx, g_y + 16, 56), Vector3i(wx, g_y + 42, 64), stn_g, 1)
	st.fill_box_g(Vector3i(mid_x - 5, g_y + 18, 11), Vector3i(mid_x + 5, g_y + 44, 11), stn_g, 2)

	# Deeply Recessed South Grand Portal (clear 19 x 38 opening -> D1/H1!) + ceremonial steps
	carve_stone_arch_door(st, mid_x, g_y, nave_z1 - 4, nave_z1 + 1, 9, 38, st_g, true)
	build_entry_steps(st, mid_x, nave_z1 + 2, 14, g_y, st_g)

	# Interior Nave Furnishings: Twin oak pew rows south of crossing (keeping transept crossing z=48..72 100% open!)
	for pz in range(74, 102, 12):
		st.fill_timber_box(Vector3i(nave_x0 + 8, g_y, pz), Vector3i(mid_x - 11, g_y + 7, pz + 4), false, st.mats.timber)
		st.fill_timber_box(Vector3i(mid_x + 11, g_y, pz), Vector3i(nave_x1 - 8, g_y + 7, pz + 4), false, st.mats.timber)
	st.place_m5(&"altar_stone", Vector3i(mid_x, g_y, 24), {facing = Vector3i(0, 0, 1)})
	# Golden nave chandeliers hung high >= 48 above floor
	ceiling_lantern(st, mid_x, wall_top - 2, 84, g_y, false)
	ceiling_lantern(st, mid_x, wall_top - 2, 42, g_y, false)

	st.door_world_pos = st.wp(mid_x, g_y, nave_z1)
	st.anchors[&"altar"] = st.wp(mid_x, g_y, 32)
	st.floors = [
		{id = &"ground", name = &"nave", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + nave_x0 + 6, st.origin.z + 24, nave_x1 - nave_x0 - 12, nave_z1 - 30), rooms = [&"nave", &"sanctuary"]},
	]
	st.add_slot(&"shrine", &"cathedral_high_altar", st.wp(mid_x, g_y, 36), &"ground", &"sanctuary", Vector3i(0, 0, -1), &"altar_stone")
	st.add_slot(&"work", &"cathedral_bishop", st.wp(mid_x, g_y, 62), &"ground", &"nave", Vector3i(0, 0, 1))
	st.add_slot(&"shrine", &"cathedral_transept_chapel", st.wp(34, g_y, 60), &"ground", &"chapel_room", Vector3i(-1, 0, 0))
	st.cutaway_y = 44


# ===================================================================== 9. MONASTERY

static func _build_monastery(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var roof_g: StringName = st.mats.roof if not bool(st.prof.is_underground) else &"slate"
	var mid_x := 70
	var g_y := 4
	var u_y := 44

	# South cobbled abbey approach
	st.paint_path(mid_x - 12, 108, mid_x + 12, st.lot.z - 2, st.mats.cobble)

	# Courtyard Cloister Garth (lx = 36..104, lz = 44..102) with planted herb beds & central stone fountain!
	st.paint_path(36, 44, 104, 102, st.mats.cobble)
	st.place_m8(&"courtyard_fountain", Vector3i(mid_x, 0, 72), {facing = Vector3i(0, 0, 1), radius = 9})
	for gx: int in [46, 94]:
		st.fill_box_g(Vector3i(gx - 5, 0, 62), Vector3i(gx + 5, 1, 82), &"soil", 0)
		for lz in range(64, 81, 4):
			st.put_g(gx - 2, 2, lz, &"herb", 0)
			st.put_g(gx + 2, 2, lz, &"flower", 1)

	# Cloister Arcade walkways bordering West & East of the garth!
	st.place_m8(&"cloister_arcade", Vector3i(32, 0, 72), {facing = Vector3i(1, 0, 0), half_w = 24, depth = 16, open_center = true})
	st.place_m8(&"cloister_arcade", Vector3i(108, 0, 72), {facing = Vector3i(-1, 0, 0), half_w = 24, depth = 16, open_center = true})

	# North Range: Abbey Church & Dormitory Block (lx = 16..124, lz = 10..44, ground g_y=4 -> upper gallery u_y=44)
	var nx0 := 16
	var nx1 := 124
	var nz0 := 10
	var nz1 := 44
	st.fill_stone_box(Vector3i(nx0, -6, nz0), Vector3i(nx1, g_y - 1, nz1), st_g)
	st.fill_box_g(Vector3i(nx0 + 3, g_y - 1, nz0 + 3), Vector3i(nx1 - 3, g_y - 1, nz1 - 3), st.mats.floor, -1)
	st.fill_stone_box(Vector3i(nx0, g_y, nz0), Vector3i(nx1, u_y + 38, nz0 + 2), st_g)
	st.fill_stone_box(Vector3i(nx0, g_y, nz1 - 2), Vector3i(nx1, u_y + 38, nz1), st_g)
	st.fill_stone_box(Vector3i(nx0, g_y, nz0), Vector3i(nx0 + 2, u_y + 38, nz1), st_g)
	st.fill_stone_box(Vector3i(nx1 - 2, g_y, nz0), Vector3i(nx1, u_y + 38, nz1), st_g)
	# Upper floor slab at y = u_y - 2 .. u_y - 1
	st.fill_stone_box(Vector3i(nx0 + 2, u_y - 2, nz0 + 2), Vector3i(nx1 - 2, u_y - 1, nz1 - 2), st_g)
	st.fill_box_g(Vector3i(nx0 + 3, u_y - 1, nz0 + 3), Vector3i(nx1 - 3, u_y - 1, nz1 - 3), st.mats.plank, -1)
	# Pitched Abbey Church Roof + Iconic Stone Bell-Cote on West-Center Ridge (rises to y = 134!)
	st.fill_stone_box(Vector3i(nx0, u_y + 38, nz0), Vector3i(nx1, u_y + 39, nz1), st_g)
	for step in 18:
		var ry := u_y + 40 + step
		var rz0 := nz0 - 2 + step
		var rz1 := nz1 + 2 - step
		if rz0 > rz1:
			break
		st.fill_box_g(Vector3i(nx0 - 2, ry, rz0), Vector3i(nx1 + 2, ry, rz1), roof_g, step % 2)
		st.fill_stone_box(Vector3i(nx0, ry, rz0 + 1), Vector3i(nx0 + 2, ry, rz1 - 1), st_g)
		st.fill_stone_box(Vector3i(nx1 - 2, ry, rz0 + 1), Vector3i(nx1, ry, rz1 - 1), st_g)
	# Pierced Stone Bell-Cote turret at lx = 44..56, lz = 24..30 (asymmetric signature!)
	st.fill_stone_box(Vector3i(44, u_y + 52, 24), Vector3i(56, u_y + 78, 30), st_g)
	st.clear_box(Vector3i(47, u_y + 58, 24), Vector3i(53, u_y + 70, 30))
	st.fill_box_g(Vector3i(49, u_y + 63, 26), Vector3i(51, u_y + 70, 28), &"brass", 1)
	build_pointed_spire(st, 50, u_y + 79, 27, 6, 12, st_g, &"gold")

	# South Monastery Entry Gatehouse Wall (lz = 102..110, clear 19 x 36 central archway!)
	st.fill_stone_box(Vector3i(16, -4, 102), Vector3i(124, 42, 108), st_g)
	carve_stone_arch_door(st, mid_x, 0, 102, 108, 9, 36, st_g, true)
	for step in 8:
		st.fill_box_g(Vector3i(14, 43 + step, 100 + step), Vector3i(126, 43 + step, 110 - step), roof_g, step % 2)

	# North Range Arched Entry into Abbey Hall (lx = mid_x, clear 17 x 34!) + steps
	carve_stone_arch_door(st, mid_x, g_y, nz1 - 2, nz1, 8, 34, st_g, false)
	build_entry_steps(st, mid_x, nz1, 10, g_y, st_g)

	# North Range Interior: East Abbey Chapel Altar + West Scriptorium + Straight 17-wide Stair along north wall!
	st.place_m5(&"altar_stone", Vector3i(nx1 - 14, g_y, 28), {facing = Vector3i(-1, 0, 0)})
	st.kit.table(st.wp(nx0 + 4, g_y, 33), 12, 8, 11)
	# Mount ceiling lantern at lz=36 (strictly south of stair well lz=13..29 -> grounded on solid slab, clear of stairs!)
	ceiling_lantern(st, mid_x, u_y - 3, 36, g_y, false)
	var sl := build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 42, st.origin.z + nz0 + 3, STAIR_WIDTH, 1,
			st.origin.x + nx0 + 2, st.origin.x + nx1 - 2, st.origin.z + nz0 + 2, st.origin.z + nz1 - 2,
			&"ground", &"upper", STAIR_GOING, true, true, true)
	st.anchors[&"stair"] = sl
	# Upper 2F Monastic Dormitory cells (clear of stair well lx=38..87, lz=13..29!)
	pallet_bed(st, nx0 + 6, u_y, 32, true)
	pallet_bed(st, nx1 - 24, u_y, 32, true)

	st.door_world_pos = st.wp(mid_x, 0, 105)
	st.floors = [
		{id = &"ground", name = &"cloister_garth", y = st.origin.y, rect = Rect2i(st.origin.x + 36, st.origin.z + 46, 68, 54), rooms = [&"cloister", &"sanctuary"]},
		{id = &"upper", name = &"dorter", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + nx0 + 4, st.origin.z + nz0 + 4, nx1 - nx0 - 8, nz1 - nz0 - 8), rooms = [&"cell_monastic", &"scriptorium"]},
	]
	st.add_slot(&"work", &"monastery_porter", st.wp(mid_x, 0, 92), &"ground", &"cloister", Vector3i(0, 0, 1))
	st.add_slot(&"shrine", &"monastery_abbot", st.wp(nx1 - 30, g_y, 30), &"ground", &"sanctuary", Vector3i(1, 0, 0), &"altar_stone")
	st.add_slot(&"sleep", &"monastery_monk_cell", st.wp(nx1 - 32, u_y, 35), &"upper", &"cell_monastic", Vector3i(1, 0, 0))
	st.cutaway_y = 38


# ===================================================================== 10. HERMITAGE

static func _build_hermitage(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var moss_g: StringName = st.mats.moss
	var roof_g: StringName = &"turf" if (st.pal.groups.has(&"turf") and not bool(st.prof.is_underground)) else st.mats.roof
	var tim_g: StringName = st.mats.timber
	var mid_x := 54

	st.paint_path(mid_x - 8, 66, mid_x + 8, st.lot.z - 2)

	# Craggy Mossy Natural Cliff Outcrop forming the North Cave-Mouth Grotto (lx = 10..98, lz = 8..46, rises to y = 78!)
	for lz in range(8, 47):
		for lx in range(10, 99):
			var dx := float(lx - mid_x) / 45.0
			var dz := float(lz - 18) / 28.0
			var d2 := dx * dx * 0.85 + dz * dz
			if d2 <= 1.05:
				var n := VoxelVolume.value_noise(float(lx + int(st.plan.seed)) / 9.0, float(lz) / 9.0, 5)
				var h := int((66.0 + n * 16.0) * sqrt(maxf(0.0, 1.05 - d2)))
				for y in range(-2, h):
					var top := y >= h - 3
					if top and n > 0.42:
						st.put_g(lx, y, lz, moss_g, -1)
					else:
						st.fill_stone_box(Vector3i(lx, y, lz), Vector3i(lx, y, lz), &"cstone" if y < 24 else st_g)

	# Hollow arched Cave-Mouth Hermit Grotto Shrine inside rock face (lx = 34..74, lz = 20..46, clear height 38!)
	st.clear_box(Vector3i(34, 0, 20), Vector3i(74, 37, 46))
	st.fill_box_g(Vector3i(34, -1, 20), Vector3i(74, -1, 48), &"dflag", -1)
	# Small Drystone Hermit Cell Porch attached cleanly to front of cave mouth (lx = 28..80, lz = 45..70)
	var x0 := 28
	var x1 := 80
	var z0 := 45
	var z1 := 70
	st.fill_stone_box(Vector3i(x0, -2, z0), Vector3i(x0 + 3, 38, z1), st_g)
	st.fill_stone_box(Vector3i(x1 - 3, -2, z0), Vector3i(x1, 38, z1), st_g)
	st.fill_stone_box(Vector3i(x0, -2, z1 - 3), Vector3i(x1, 38, z1), st_g)
	st.fill_box_g(Vector3i(x0 + 4, -1, z0), Vector3i(x1 - 4, -1, z1 - 4), &"dflag", -1)
	# Sloped turf/shingle lean-to roof sloping smoothly from cliff face down over south doorway!
	for dz in range(0, 29):
		var ry := 48 - (dz * 9) / 28
		st.fill_box_g(Vector3i(x0 - 2, ry, z0 + dz), Vector3i(x1 + 2, ry, z0 + dz), roof_g, posmod(dz, 2))
		st.fill_timber_box(Vector3i(x0, ry - 1, z0 + dz), Vector3i(x1, ry - 1, z0 + dz), false, tim_g)
	# South arched doorway (clear 15 x 34!)
	carve_stone_arch_door(st, mid_x, 0, z1 - 3, z1, 7, 34, st_g, false)

	# Interior: Cave grotto shrine altar (north back), pallet cot (west), cozy low fire ring (east)!
	st.place_m5(&"altar_stone", Vector3i(mid_x, 0, 26), {facing = Vector3i(0, 0, 1)})
	pallet_bed(st, x0 + 5, 0, 50, false)
	st.kit.table(st.wp(x1 - 17, 0, 52), 10, 8, 11)
	st.kit.candle(st.wp(x1 - 12, 11, 56), 3)
	st.add_light(Vector3(st.wp(mid_x, 22, 32)), &"FIRE", 1.3, 6.0)

	# Exterior: Stacked pilgrimage stone cairn (west forecourt) + fenced wild herb patch (east forecourt)!
	for cy in range(0, 14):
		var cr := 4 if cy < 4 else (3 if cy < 9 else (2 if cy < 12 else 1))
		st.fill_stone_box(Vector3i(24 - cr, cy, 84 - cr), Vector3i(24 + cr, cy, 84 + cr), st_g)
	st.fill_timber_box(Vector3i(72, 0, 78), Vector3i(92, 2, 92), false, tim_g)
	st.fill_box_g(Vector3i(73, 1, 79), Vector3i(91, 2, 91), &"soil", 0)
	for lx in range(75, 90, 3):
		for lz in range(81, 90, 3):
			st.put_g(lx, 3, lz, &"herb" if (lx + lz) % 2 == 0 else &"flower", 0)

	st.door_world_pos = st.wp(mid_x, 0, z1)
	st.floors = [
		{id = &"ground", name = &"hermit_cell", y = st.origin.y, rect = Rect2i(st.origin.x + 34, st.origin.z + 24, 40, 44), rooms = [&"hearth_room", &"shrine_niche"]},
	]
	st.add_slot(&"shrine", &"hermitage_grotto", st.wp(mid_x, 0, 38), &"ground", &"shrine_niche", Vector3i(0, 0, -1), &"altar_stone")
	st.add_slot(&"sleep", &"hermitage_cot", st.wp(mid_x - 8, 0, 56), &"ground", &"hearth_room", Vector3i(-1, 0, 0))
	st.cutaway_y = 34


# ===================================================================== 11. STONE CIRCLE

static func _build_stone_circle(st: _BuildState) -> void:
	st.fill_ground_pad()
	var top_g: StringName = st.mats.ground
	var sub_g: StringName = st.mats.sub
	var moss_g: StringName = st.mats.moss
	var st_g: StringName = &"cstone"
	var cx := 60
	var cz := 58

	# Wide flat ceremonial solstice avenue entering from south (lx = 48..72)
	st.paint_path(48, 66, 72, st.lot.z - 2)

	# Encircling raised grassy earthen Henge Ring Bank (r = 45..54, leaving wide south avenue gap!)
	for lz in range(4, 114):
		for lx in range(4, 116):
			var d := Vector2(lx - cx, lz - cz).length()
			if d >= 44.0 and d <= 54.0:
				if lz > cz + 26 and absi(lx - cx) <= 15:
					continue  # clear south ceremonial entrance!
				var bank_h := int(8.0 * sin(clampf((d - 44.0) / 10.0, 0.0, 1.0) * PI))
				for y in range(0, bank_h):
					st.put_g(lx, y, lz, (moss_g if (lx + lz) % 4 == 0 else top_g) if y == bank_h - 1 else sub_g, -1)

	# Monumental Ring of 6 Megalithic Standing Trilithon Arches & Menhirs!
	# North grand trilithon, NW & NE, W (with fallen companion stone!), E, and South flanking gateway orthostats!
	st.place_m8(&"standing_trilithon", Vector3i(cx, 0, 22), {facing = Vector3i(0, 0, 1), height = 42, half_span = 11, fallen = false})
	st.place_m8(&"standing_trilithon", Vector3i(24, 0, 56), {facing = Vector3i(1, 0, 0), height = 36, half_span = 10, fallen = true})
	st.place_m8(&"standing_trilithon", Vector3i(96, 0, 56), {facing = Vector3i(-1, 0, 0), height = 38, half_span = 10, fallen = false})
	# Diagonal standing menhirs at NW, NE, SW, SE (distinct heights!)
	var menhirs := [
		[34, 30, 32],
		[86, 30, 36],
		[36, 86, 30],
		[84, 86, 34],
	]
	for mi in menhirs.size():
		var m: Array = menhirs[mi]
		var mx: int = m[0]
		var mz: int = m[1]
		var mh: int = m[2]
		for y in range(-2, mh):
			var r := 4 if y < 8 else (3 if y < mh - 6 else 2)
			st.fill_stone_box(Vector3i(mx - r, y, mz - r), Vector3i(mx + r, y, mz + r), st_g)
		st.fill_box_g(Vector3i(mx - 1, 14, mz + 3), Vector3i(mx + 1, 20, mz + 3), &"chalk", 0)

	# Central Carved Solstice Altar Slab + Ring of Offering Braziers!
	st.place_m5(&"altar_stone", Vector3i(cx, 0, 48), {facing = Vector3i(0, 0, 1)})
	for bx: int in [44, 76]:
		st.fill_stone_box(Vector3i(bx - 2, -1, 68 - 2), Vector3i(bx + 2, 7, 68 + 2), st_g)
		st.fill_box_g(Vector3i(bx - 2, 8, 68 - 2), Vector3i(bx + 2, 10, 68 + 2), &"iron", 0)
		st.fill_box_g(Vector3i(bx - 1, 9, 68 - 1), Vector3i(bx + 1, 11, 68 + 1), &"ember", 0)
		st.add_light(Vector3(st.wp(bx, 13, 68)), &"FIRE", 1.3, 6.0)

	st.door_world_pos = st.wp(cx, 0, 92)
	st.floors = [
		{id = &"ground", name = &"henge_ring", y = st.origin.y, rect = Rect2i(st.origin.x + 36, st.origin.z + 34, 48, 56), rooms = [&"stone_circle"]},
	]
	st.add_slot(&"shrine", &"stone_circle_solstice_altar", st.wp(cx, 0, 64), &"ground", &"stone_circle", Vector3i(0, 0, -1), &"altar_stone")
	st.add_slot(&"work", &"stone_circle_druid", st.wp(cx, 0, 80), &"ground", &"stone_circle", Vector3i(0, 0, 1))
	st.cutaway_y = 48


# ===================================================================== 12. PILGRIM HOSPICE

static func _build_pilgrim_hospice(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var tim_g: StringName = st.mats.timber
	var roof_g: StringName = st.mats.roof if not bool(st.prof.is_underground) else &"slate"
	var x0 := 14
	var z0 := 14
	var bp := st.make_cottage_plan(5, 4, 2.0, {
		south = ["window", "window", "door", "window", "brace_r"],
		north = ["brace_l", "window", "plain", "window", "brace_r"],
		west = ["brace_l", "plain", "window", "brace_r"],
		east = ["brace_l", "plain", "plain", "brace_r"],
	}, {
		plate = 44,
		upper_h = 40,
		jetty_s = 2,
		chimney = {side = &"west"},
		entrance = {steps = true, steps_depth = 12, lamp = true, lamp_side = 1},
		gable_window = {west = false, east = false, lo = 16, width = 10},
	})
	var cb := st.build_cottage_shell(bp, Vector3i(x0, 0, z0))
	var g_y := 7
	var u_y: int = cb._y_up - st.origin.y
	var x1 := x0 + 80  # 94
	var z1 := z0 + 64  # 78
	var door_x := x0 + 2 * 16 + 8  # 54

	st.paint_path(door_x - 10, z1 + 1, door_x + 10, st.lot.z - 2, st.mats.cobble)

	# East Attached Stone Chapel Apse & Timber Bell-Cote Alarm Tower (lx = x1..x1+20, lz = 28..62, rises to y = 136!)
	st.fill_stone_box(Vector3i(x1 - 1, -6, 28), Vector3i(x1 + 20, g_y - 1, 62), st_g)
	st.fill_stone_box(Vector3i(x1 - 1, g_y, 28), Vector3i(x1 + 20, 48, 62), st_g)
	st.clear_box(Vector3i(x1 - 2, g_y, 32), Vector3i(x1 + 16, 44, 58))
	st.fill_box_g(Vector3i(x1 - 2, g_y - 1, 32), Vector3i(x1 + 16, g_y - 1, 58), st.mats.floor, -1)
	# Stained glass east apse lancet + pitched apse roof + tall timber bell-cote with bronze pilgrim alarm bell!
	st.fill_box_g(Vector3i(x1 + 19, g_y + 12, 42), Vector3i(x1 + 20, g_y + 28, 48), &"stained", 1)
	for step in 16:
		st.fill_box_g(Vector3i(x1, 49 + step, 27 + step), Vector3i(x1 + 22 - step / 2, 49 + step, 63 - step), roof_g, step % 2)
	# Bell-cote spirelet above chapel ridge (y = 65..112)
	st.fill_timber_box(Vector3i(x1 + 4, 64, 41), Vector3i(x1 + 6, 94, 43), true, tim_g)
	st.fill_timber_box(Vector3i(x1 + 12, 64, 41), Vector3i(x1 + 14, 94, 43), true, tim_g)
	st.fill_timber_box(Vector3i(x1 + 4, 64, 47), Vector3i(x1 + 6, 94, 49), true, tim_g)
	st.fill_timber_box(Vector3i(x1 + 12, 64, 47), Vector3i(x1 + 14, 94, 49), true, tim_g)
	st.fill_timber_box(Vector3i(x1 + 4, 92, 41), Vector3i(x1 + 14, 94, 49), false, tim_g)
	st.fill_box_g(Vector3i(x1 + 8, 82, 44), Vector3i(x1 + 10, 91, 46), &"brass", 1)  # alarm bell
	build_pointed_spire(st, x1 + 9, 95, 45, 6, 16, roof_g, &"gold")

	# Exterior trailhead wayfarer's fire brazier & fenced dog kennel/stockyard on SE lawn
	st.place_m5(&"beacon_cage", Vector3i(door_x + 22, 0, z1 + 18), {facing = Vector3i(0, 0, 1)})
	st.fill_timber_box(Vector3i(16, 0, z1 + 12), Vector3i(36, 9, z1 + 26), false, tim_g)
	st.clear_box(Vector3i(18, 0, z1 + 14), Vector3i(34, 9, z1 + 24))
	st.clear_box(Vector3i(24, 0, z1 + 25), Vector3i(30, 9, z1 + 27))

	# Interior 1F refectory & chapel altar + North wall 17-wide stair to 2F Pilgrim Dormitory!
	st.kit.table(st.wp(x0 + 6, g_y, z1 - 18), 18, 10, 12)
	st.kit.candle(st.wp(x0 + 14, g_y + 12, z1 - 14), 3)
	st.place_m5(&"altar_stone", Vector3i(x1 + 8, g_y, 45), {facing = Vector3i(-1, 0, 0)})
	ceiling_lantern(st, door_x, u_y - 2, z0 + 42, g_y, false)

	var sl := build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 30, st.origin.z + z0 + 2, STAIR_WIDTH, 1,
			st.origin.x + x0, st.origin.x + x1, st.origin.z + z0 + 1, st.origin.z + z1,
			&"ground", &"upper", STAIR_GOING, true, true, false)
	st.anchors[&"stair"] = sl

	# 2F Dormitory pilgrim cots
	pallet_bed(st, x0 + 6, u_y, z1 - 14, true)
	pallet_bed(st, x0 + 30, u_y, z1 - 14, true)
	pallet_bed(st, x1 - 20, u_y, z1 - 14, true)

	st.door_world_pos = st.wp(door_x, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"refectory", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, 76, 60), rooms = [&"refectory", &"chapel_room"]},
		{id = &"upper", name = &"dormitory", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, 76, 60), rooms = [&"dormitory"]},
	]
	st.add_slot(&"work", &"hospice_warden", st.wp(door_x, g_y, z1 - 14), &"ground", &"refectory", Vector3i(0, 0, 1))
	st.add_slot(&"shrine", &"hospice_chapel_altar", st.wp(x1 - 4, g_y, 45), &"ground", &"chapel_room", Vector3i(1, 0, 0), &"altar_stone")
	st.add_slot(&"sleep", &"hospice_pilgrim_bed", st.wp(door_x, u_y, z1 - 20), &"upper", &"dormitory", Vector3i(0, 0, 1))
	st.cutaway_y = 34


# ===================================================================== 13. PYRE GROUND (dark = true)

static func _build_pyre_ground(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = &"cstone"
	var ash_g: StringName = &"ash"
	var tim_g: StringName = &"doak"
	var mid_x := 58

	# Ash-dusted approach track & broad stone ritual precinct
	st.paint_path(mid_x - 10, 74, mid_x + 10, st.lot.z - 2, st.mats.cobble)
	st.paint_path(20, 22, 96, 86, ash_g)

	# Low blackened stone precinct ring wall with wide south ceremonial entrance (lx = 44..72 open!)
	for lx in range(14, 103):
		st.fill_stone_box(Vector3i(lx, -2, 14), Vector3i(lx, 11, 16), st_g)
		if lx < 43 or lx > 73:
			st.fill_stone_box(Vector3i(lx, -2, 90), Vector3i(lx, 11, 92), st_g)
	for lz in range(14, 93):
		st.fill_stone_box(Vector3i(14, -2, lz), Vector3i(16, 11, lz), st_g)
		st.fill_stone_box(Vector3i(100, -2, lz), Vector3i(102, 11, lz), st_g)
	# Flanking monumental gate cairns at south opening
	for cx: int in [41, 75]:
		st.fill_stone_box(Vector3i(cx - 2, -2, 88), Vector3i(cx + 2, 24, 94), st_g)
		st.fill_box_g(Vector3i(cx - 1, 25, 90), Vector3i(cx + 1, 28, 92), &"iron", 0)
		st.put_g(cx, 27, 91, &"ember", 0)
		st.add_light(Vector3(st.wp(cx, 29, 91)), &"FIRE", 1.2, 5.5)

	# Centerpiece elevated Funeral Pyre Bier (M8CityOps.pyre_bier, center 58, 0, 50!)
	st.place_m8(&"pyre_bier", Vector3i(mid_x, 0, 50), {facing = Vector3i(0, 0, 1)})

	# West: Smouldering Ash Heap Mound (asymmetric!) & East: Stacked funeral firewood cord!
	for lz in range(32, 60):
		for lx in range(20, 38):
			var d := Vector2((lx - 29.0) / 9.0, (lz - 46.0) / 14.0).length()
			if d <= 1.0:
				var h := int(12.0 * (1.0 - d * d))
				for y in range(0, h):
					st.put_g(lx, y, lz, ash_g if y >= h - 2 else &"char", -1)
	# East firewood stack
	st.fill_timber_box(Vector3i(82, 0, 36), Vector3i(94, 9, 58), false, tim_g)
	# North weathered memorial stele
	st.fill_stone_box(Vector3i(mid_x - 3, 0, 20), Vector3i(mid_x + 3, 28, 23), st_g)
	st.fill_box_g(Vector3i(mid_x - 1, 14, 24), Vector3i(mid_x + 1, 22, 24), &"chalk", 0)

	# Strict dark_anchors for STYLE_RULES §7.2 gore isolation (off / low / full)!
	st.register_dark_anchor(&"pyre_bier_top", &"pyre_offerings", Vector3i(mid_x - 6, 15, 48), Vector3i(mid_x + 6, 17, 52), Vector3i(mid_x, 15, 50))
	st.register_dark_anchor(&"pyre_ash_apron", &"floor_stain", Vector3i(mid_x - 10, -1, 68), Vector3i(mid_x + 10, -1, 78), Vector3i(mid_x, -1, 73))

	st.door_world_pos = st.wp(mid_x, 0, 90)
	st.floors = [
		{id = &"ground", name = &"pyre_precinct", y = st.origin.y, rect = Rect2i(st.origin.x + 22, st.origin.z + 68, 72, 22), rooms = [&"pyre_ground"]},
	]
	st.add_slot(&"shrine", &"pyre_mourner", st.wp(mid_x, 0, 74), &"ground", &"pyre_ground", Vector3i(0, 0, -1), &"pyre_bier")
	st.add_slot(&"work", &"pyre_tender", st.wp(80, 0, 76), &"ground", &"pyre_ground", Vector3i(-1, 0, 0))
	st.cutaway_y = 44


# ===================================================================== 14. TOWER HOUSE

static func _build_tower_house(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var roof_g: StringName = &"slate" if not bool(st.prof.is_underground) else &"drock"
	var fl_g: StringName = st.mats.floor
	var mid_x := 58
	var g_y := 4
	var u_y := 44
	var roof_y := 86

	# South cobbled approach road & inner barmkin yard
	st.paint_path(mid_x - 10, 74, mid_x + 10, st.lot.z - 2, st.mats.cobble)
	st.paint_path(14, 14, 102, 98, st.mats.cobble)

	# Outer Fortified Barmkin Courtyard Wall (lx = 10..106, lz = 10..100, height = 24 with crenellations!)
	for lx in range(10, 107):
		var mer := posmod(lx, 10) < 6
		st.fill_stone_box(Vector3i(lx, -4, 10), Vector3i(lx, 18 + (5 if mer else 0), 12), st_g)
		if lx < 46 or lx > 70:
			st.fill_stone_box(Vector3i(lx, -4, 98), Vector3i(lx, 18 + (5 if mer else 0), 100), st_g)
	for lz in range(10, 101):
		var mer := posmod(lz, 10) < 6
		st.fill_stone_box(Vector3i(10, -4, lz), Vector3i(12, 18 + (5 if mer else 0), lz), st_g)
		st.fill_stone_box(Vector3i(104, -4, lz), Vector3i(106, 18 + (5 if mer else 0), lz), st_g)
	# Tall arched Barmkin South Gatehouse Arch (clear 19 x 36!)
	st.fill_stone_box(Vector3i(45, -4, 97), Vector3i(71, 42, 101), st_g)
	carve_stone_arch_door(st, mid_x, 0, 97, 101, 9, 36, st_g, true)

	# Tall Rectangular Border Keep Tower House (lx = 20..96, lz = 16..74, rises to y = 146!)
	var x0 := 20
	var x1 := 96
	var z0 := 16
	var z1 := 74
	st.fill_stone_box(Vector3i(x0 - 1, -8, z0 - 1), Vector3i(x1 + 1, g_y - 1, z1 + 1), st_g)
	st.fill_box_g(Vector3i(x0 + 3, g_y - 1, z0 + 3), Vector3i(x1 - 3, g_y - 1, z1 - 3), fl_g, -1)
	# Heavy 3-vox keep walls (y = g_y .. roof_y)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x1, roof_y, z0 + 2), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z1 - 2), Vector3i(x1, roof_y, z1), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x0 + 2, roof_y, z1), st_g)
	st.fill_stone_box(Vector3i(x1 - 2, g_y, z0), Vector3i(x1, roof_y, z1), st_g)
	# Upper Lord's Solar floor slab at u_y - 2 .. u_y - 1 & battlement deck slab at roof_y - 2 .. roof_y
	st.fill_stone_box(Vector3i(x0 + 2, u_y - 2, z0 + 2), Vector3i(x1 - 2, u_y - 1, z1 - 2), st_g)
	st.fill_box_g(Vector3i(x0 + 3, u_y - 1, z0 + 3), Vector3i(x1 - 3, u_y - 1, z1 - 3), st.mats.plank, -1)
	st.fill_stone_box(Vector3i(x0 - 2, roof_y - 1, z0 - 2), Vector3i(x1 + 2, roof_y + 1, z1 + 2), st_g)

	# Projecting Machicolation Corbel Ring & Battlement Parapet around Keep Crown (y = roof_y .. roof_y + 18)
	for lx in range(x0 - 2, x1 + 3):
		var mer := posmod(lx - x0, 10) < 6
		var mh := 15 if mer else 9
		st.fill_stone_box(Vector3i(lx, roof_y + 1, z0 - 2), Vector3i(lx, roof_y + mh, z0), st_g)
		st.fill_stone_box(Vector3i(lx, roof_y + 1, z1), Vector3i(lx, roof_y + mh, z1 + 2), st_g)
	for lz in range(z0 - 2, z1 + 3):
		var mer := posmod(lz - z0, 10) < 6
		var mh := 15 if mer else 9
		st.fill_stone_box(Vector3i(x0 - 2, roof_y + 1, lz), Vector3i(x0, roof_y + mh, lz), st_g)
		st.fill_stone_box(Vector3i(x1, roof_y + 1, lz), Vector3i(x1 + 2, roof_y + mh, lz), st_g)

	# Steep Crow-Stepped Gable Garret Roof nestled inside battlements (y = roof_y+2 .. 134) + Corner Bartizan Turrets!
	for step in 22:
		var ry := roof_y + 2 + step * 2
		var rz0 := z0 + 4 + step
		var rz1 := z1 - 4 - step
		if rz0 > rz1:
			break
		st.fill_box_g(Vector3i(x0 + 5, ry, rz0), Vector3i(x1 - 5, ry + 1, rz1), roof_g, step % 2)
		# Crow-stepped stone gable ends on west & east!
		st.fill_stone_box(Vector3i(x0 + 3, ry, rz0), Vector3i(x0 + 5, ry + 2, rz1), st_g)
		st.fill_stone_box(Vector3i(x1 - 5, ry, rz0), Vector3i(x1 - 3, ry + 2, rz1), st_g)
	# Four Corbelled Corner Bartizan Watch Turrets with pointed slate caps (reaches y = 144!)
	for bc: Vector2i in [Vector2i(x0 - 1, z0 - 1), Vector2i(x1 + 1, z0 - 1), Vector2i(x0 - 1, z1 + 1), Vector2i(x1 + 1, z1 + 1)]:
		st.fill_stone_box(Vector3i(bc.x - 4, roof_y - 4, bc.y - 4), Vector3i(bc.x + 4, roof_y + 26, bc.y + 4), st_g)
		build_pointed_spire(st, bc.x, roof_y + 27, bc.y, 5, 16, roof_g, &"gold", false)
	# Asymmetric tall stone chimney stack rising on east gable wall + heraldic clan banner on south face!
	st.fill_stone_box(Vector3i(x1 - 2, g_y, 40), Vector3i(x1 + 4, roof_y + 38, 50), st_g)
	wall_banner(st, mid_x - 16, u_y + 34, z1 + 1, 4, 18, st.mats.ribbon, &"gold")
	# Upper slit windows
	for wx: int in [38, 58, 78]:
		st.fill_box_g(Vector3i(wx - 1, u_y + 14, z1), Vector3i(wx + 1, u_y + 24, z1), &"pane", 0)

	# Keep South Arched Doorway (clear 15 x 34 -> D1!)
	carve_stone_arch_door(st, mid_x, g_y, z1 - 2, z1, 7, 34, st_g, true)

	# Ground Vaulted Great Hall: Lord's feast table, west hearth, north wall 17-wide stair up to Solar (u_y=44)!
	st.kit.table(st.wp(x0 + 6, g_y, 50), 18, 10, 12)
	st.kit.candle(st.wp(x0 + 14, g_y + 12, 54), 3)
	st.kit.crate(st.wp(x1 - 12, g_y, 58), Vector3i(7, 7, 7))
	ceiling_lantern(st, mid_x, u_y - 3, 54, g_y, false)

	var sl := build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 36, st.origin.z + z0 + 3, STAIR_WIDTH, 1,
			st.origin.x + x0 + 2, st.origin.x + x1 - 2, st.origin.z + z0 + 2, st.origin.z + z1 - 2,
			&"ground", &"upper", STAIR_GOING, true, true, true)
	st.anchors[&"stair"] = sl

	# Upper Lord's Solar: noble four-poster bed, study table, heraldic tapestry!
	pallet_bed(st, x1 - 22, u_y, 58, true)
	st.kit.table(st.wp(x0 + 8, u_y, 54), 14, 10, 12)
	wall_banner(st, mid_x, u_y + 32, z0 + 3, 4, 16, st.mats.ribbon, &"gold")
	ceiling_lantern(st, mid_x, roof_y - 2, 54, u_y, false)

	st.door_world_pos = st.wp(mid_x, 0, 99)
	st.floors = [
		{id = &"ground", name = &"great_hall", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 3, st.origin.z + z0 + 3, x1 - x0 - 6, z1 - z0 - 6), rooms = [&"great_hall"]},
		{id = &"upper", name = &"solar", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + x0 + 3, st.origin.z + z0 + 3, x1 - x0 - 6, z1 - z0 - 6), rooms = [&"solar", &"noble_bedchamber"]},
	]
	st.add_slot(&"work", &"tower_house_laird", st.wp(mid_x, g_y, 54), &"ground", &"great_hall", Vector3i(0, 0, 1))
	st.add_slot(&"guard", &"tower_house_barmkin_guard", st.wp(mid_x, 0, 86), &"ground", &"great_hall", Vector3i(0, 0, 1))
	st.add_slot(&"sleep", &"tower_house_solar_bed", st.wp(x1 - 28, u_y, 62), &"upper", &"noble_bedchamber", Vector3i(1, 0, 0))
	st.cutaway_y = 38


# ===================================================================== 15. CONCENTRIC CASTLE (Flagship Monument!)

static func _build_concentric_castle(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var roof_g: StringName = &"slate" if not bool(st.prof.is_underground) else &"drock"
	var wat_g: StringName = st.mats.water
	var tim_g: StringName = st.mats.timber
	var plk_g: StringName = st.mats.plank
	var mid_x := 72
	var g_y := 4
	var u_y := 44

	# South Castle Water Moat (lz = 114..128) spanned by a wide 24-vox solid timber Drawbridge Causeway!
	for lz in range(114, 129):
		for lx in range(4, st.lot.x - 4):
			if lx >= mid_x - 12 and lx <= mid_x + 12:
				continue
			st.clear_box(Vector3i(lx, -3, lz), Vector3i(lx, 0, lz))
			st.put_g(lx, -4, lz, wat_g, -1)
			st.put_g(lx, -5, lz, st.mats.sub, 0)
	for lz in range(112, 131):
		for lx in range(mid_x - 12, mid_x + 13):
			var curb := lx == mid_x - 12 or lx == mid_x + 12
			st.put_g(lx, -1, lz, tim_g if curb else plk_g, 0 if curb else -1)
			st.put_g(lx, -2, lz, tim_g, 1)
			if curb and posmod(lz, 6) == 0:
				st.fill_timber_box(Vector3i(lx, 0, lz), Vector3i(lx, 9, lz), true, tim_g)
	st.paint_path(mid_x - 10, 74, mid_x + 10, 111, st.mats.cobble)
	st.paint_path(mid_x - 10, 131, mid_x + 10, st.lot.z - 2, st.mats.cobble)
	st.paint_path(16, 16, 128, 104, st.mats.cobble)

	# OUTER CURTAIN WARD (lx = 10..134, lz = 10..108, crenellated height = 48!)
	var ox0 := 10
	var ox1 := 134
	var oz0 := 10
	var oz1 := 108
	for lx in range(ox0, ox1 + 1):
		var mer := posmod(lx, 12) < 7
		var mh := 46 if mer else 38
		st.fill_stone_box(Vector3i(lx, -6, oz0), Vector3i(lx, mh, oz0 + 4), st_g)
		if absi(lx - mid_x) > 16:
			st.fill_stone_box(Vector3i(lx, -6, oz1 - 4), Vector3i(lx, mh, oz1), st_g)
	for lz in range(oz0, oz1 + 1):
		var mer := posmod(lz, 12) < 7
		var mh := 46 if mer else 38
		st.fill_stone_box(Vector3i(ox0, -6, lz), Vector3i(ox0 + 4, mh, lz), st_g)
		st.fill_stone_box(Vector3i(ox1 - 4, -6, lz), Vector3i(ox1, mh, lz), st_g)

	# Four Projecting Round Outer Corner Drum Towers (r = 10, height = 74, crenellated crowns!)
	for tc: Vector2i in [Vector2i(ox0 + 2, oz0 + 2), Vector2i(ox1 - 2, oz0 + 2), Vector2i(ox0 + 2, oz1 - 2), Vector2i(ox1 - 2, oz1 - 2)]:
		for y in range(-6, 70):
			var tr := 10 if y < 60 else 11
			for dz in range(-tr, tr + 1):
				for dx in range(-tr, tr + 1):
					if dx * dx + dz * dz <= tr * tr + 2:
						st.fill_stone_box(Vector3i(tc.x + dx, y, tc.y + dz), Vector3i(tc.x + dx, y, tc.y + dz), st_g)
		# Crenellated drum crown (y = 70..78)
		for dz in range(-11, 12):
			for dx in range(-11, 12):
				var d2 := dx * dx + dz * dz
				if d2 >= 72 and d2 <= 124:
					var mer := (absi(dx) <= 2 or absi(dz) <= 2 or absi(absi(dx) - absi(dz)) <= 2)
					st.fill_stone_box(Vector3i(tc.x + dx, 70, tc.y + dz), Vector3i(tc.x + dx, 77 if mer else 72, tc.y + dz), st_g)

	# Outer Twin-Towered Portcullis Gatehouse on South Wall (center mid_x=72, lz=105, clear 21 x 36!)
	st.place_m8(&"portcullis_arch", Vector3i(mid_x, 0, 105), {facing = Vector3i(0, 0, 1), half_open = 10, clear_h = 36, depth = 10})
	for gtx: int in [mid_x - 20, mid_x + 20]:
		for y in range(-6, 78):
			for dz in range(-8, 9):
				for dx in range(-8, 9):
					if dx * dx + dz * dz <= 68:
						st.fill_stone_box(Vector3i(gtx + dx, y, 105 + dz), Vector3i(gtx + dx, y, 105 + dz), st_g)
		build_pointed_spire(st, gtx, 78, 105, 8, 22, roof_g, &"gold", false)
		wall_banner(st, gtx, 64, 114, 3, 18, st.mats.ribbon, &"gold")

	# INNER MONUMENTAL KEEP WARD (lx = 30..114, lz = 20..76, rises to y = 152!)
	var ix0 := 30
	var ix1 := 114
	var iz0 := 20
	var iz1 := 76
	var keep_top := 96
	st.fill_stone_box(Vector3i(ix0 - 1, -8, iz0 - 1), Vector3i(ix1 + 1, g_y - 1, iz1 + 1), st_g)
	st.fill_box_g(Vector3i(ix0 + 3, g_y - 1, iz0 + 3), Vector3i(ix1 - 3, g_y - 1, iz1 - 3), st.mats.floor, -1)
	st.fill_stone_box(Vector3i(ix0, g_y, iz0), Vector3i(ix1, keep_top, iz0 + 3), st_g)
	st.fill_stone_box(Vector3i(ix0, g_y, iz1 - 3), Vector3i(ix1, keep_top, iz1), st_g)
	st.fill_stone_box(Vector3i(ix0, g_y, iz0), Vector3i(ix0 + 3, keep_top, iz1), st_g)
	st.fill_stone_box(Vector3i(ix1 - 3, g_y, iz0), Vector3i(ix1, keep_top, iz1), st_g)
	# Upper keep gallery slab (u_y = 44) & high battlement roof deck (keep_top = 96)
	st.fill_stone_box(Vector3i(ix0 + 3, u_y - 2, iz0 + 3), Vector3i(ix1 - 3, u_y - 1, iz1 - 3), st_g)
	st.fill_box_g(Vector3i(ix0 + 4, u_y - 1, iz0 + 4), Vector3i(ix1 - 4, u_y - 1, iz1 - 4), st.mats.plank, -1)
	st.fill_stone_box(Vector3i(ix0 - 2, keep_top - 1, iz0 - 2), Vector3i(ix1 + 2, keep_top + 1, iz1 + 2), st_g)
	# Keep machicolation battlements & pitched slate Great Hall roof (y = 98..134)
	for lx in range(ix0 - 2, ix1 + 3):
		var mer := posmod(lx, 10) < 6
		st.fill_stone_box(Vector3i(lx, keep_top + 1, iz0 - 2), Vector3i(lx, keep_top + (15 if mer else 9), iz0), st_g)
		st.fill_stone_box(Vector3i(lx, keep_top + 1, iz1), Vector3i(lx, keep_top + (15 if mer else 9), iz1 + 2), st_g)
	for lz in range(iz0 - 2, iz1 + 3):
		var mer := posmod(lz, 10) < 6
		st.fill_stone_box(Vector3i(ix0 - 2, keep_top + 1, lz), Vector3i(ix0, keep_top + (15 if mer else 9), lz), st_g)
		st.fill_stone_box(Vector3i(ix1, keep_top + 1, lz), Vector3i(ix1 + 2, keep_top + (15 if mer else 9), lz), st_g)
	for step in 18:
		st.fill_box_g(Vector3i(ix0 + 6, keep_top + 2 + step * 2, iz0 + 6 + step), Vector3i(ix1 - 6, keep_top + 3 + step * 2, iz1 - 6 - step), roof_g, step % 2)
	# Four High Keep Corner Turrets rising to y = 152 + tall asymmetric royal banner mast on NE turret!
	for kc: Vector2i in [Vector2i(ix0, iz0), Vector2i(ix1, iz0), Vector2i(ix0, iz1), Vector2i(ix1, iz1)]:
		st.fill_stone_box(Vector3i(kc.x - 6, 0, kc.y - 6), Vector3i(kc.x + 6, 126, kc.y + 6), st_g)
		build_pointed_spire(st, kc.x, 127, kc.y, 6, 20, roof_g, &"gold", false)
	# Asymmetric East bailey signal beacon & guard standard
	st.place_m5(&"beacon_cage", Vector3i(118, 0, 88), {facing = Vector3i(0, 0, 1)})
	wall_banner(st, mid_x, keep_top - 4, iz1 + 1, 5, 22, st.mats.ribbon, &"gold")

	# Inner Keep Grand Arched Doorway (clear 17 x 36!)
	carve_stone_arch_door(st, mid_x, g_y, iz1 - 3, iz1, 8, 36, st_g, true)

	# Keep Interior: Royal Great Hall Throne Dais (west), Feast Table (east), North 17-wide Stair -> Upper Solar (u_y=44)!
	st.fill_stone_box(Vector3i(ix0 + 5, g_y, 48), Vector3i(ix0 + 18, g_y + 3, 66), st_g)
	st.fill_box_g(Vector3i(ix0 + 7, g_y + 4, 53), Vector3i(ix0 + 12, g_y + 18, 61), &"gold", 0)
	st.fill_box_g(Vector3i(ix0 + 10, g_y + 4, 54), Vector3i(ix0 + 14, g_y + 9, 60), &"rug", 0)
	st.kit.table(st.wp(ix1 - 24, g_y, 50), 16, 10, 12)
	ceiling_lantern(st, mid_x, u_y - 3, 56, g_y, false)

	var sl := build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 47, st.origin.z + iz0 + 4, STAIR_WIDTH, 1,
			st.origin.x + ix0 + 3, st.origin.x + ix1 - 3, st.origin.z + iz0 + 3, st.origin.z + iz1 - 3,
			&"ground", &"upper", STAIR_GOING, true, true, true)
	st.anchors[&"stair"] = sl

	pallet_bed(st, ix1 - 24, u_y, 58, true)
	st.kit.table(st.wp(ix0 + 8, u_y, 54), 16, 10, 12)
	ceiling_lantern(st, mid_x, keep_top - 2, 56, u_y, false)

	st.door_world_pos = st.wp(mid_x, 0, 105)
	st.anchors[&"gate_north"] = st.wp(mid_x, 0, 88)
	st.anchors[&"gate_south"] = st.wp(mid_x, 0, 128)
	st.floors = [
		{id = &"ground", name = &"great_hall", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + ix0 + 4, st.origin.z + iz0 + 4, ix1 - ix0 - 8, iz1 - iz0 - 8), rooms = [&"great_hall", &"throne_room"]},
		{id = &"upper", name = &"solar", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + ix0 + 4, st.origin.z + iz0 + 4, ix1 - ix0 - 8, iz1 - iz0 - 8), rooms = [&"solar", &"noble_bedchamber"]},
	]
	st.add_slot(&"guard", &"castle_gate_captain", st.wp(mid_x, 0, 90), &"ground", &"gate_passage", Vector3i(0, 0, 1), &"portcullis_arch")
	st.add_slot(&"throne", &"castle_sovereign", st.wp(mid_x, g_y, 58), &"ground", &"throne_room", Vector3i(-1, 0, 0))
	st.add_slot(&"sleep", &"castle_royal_bed", st.wp(ix1 - 30, u_y, 62), &"upper", &"noble_bedchamber", Vector3i(1, 0, 0))
	st.cutaway_y = 40


# ===================================================================== 16. PALACE (Flagship Monument!)

static func _build_palace(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = &"whitewash" if (not bool(st.prof.is_underground) and st.pal.groups.has(&"whitewash")) else st.mats.stone
	var trim_g: StringName = st.mats.stone
	var roof_g: StringName = &"tile" if (not bool(st.prof.is_underground) and st.pal.groups.has(&"tile")) else st.mats.roof
	var dome_g: StringName = st.mats.copper
	var mid_x := 72
	var g_y := 4
	var u_y := 44
	var roof_y := 86

	# Broad cobbled formal palace forecourt & ceremonial approach avenue
	st.paint_path(mid_x - 16, 108, mid_x + 16, st.lot.z - 2, st.mats.cobble)
	st.paint_path(34, 56, 110, 114, st.mats.cobble)

	# Formal Palace Forecourt Centerpiece: Tiered Courtyard Fountain (center 72, 0, 84, radius 9 -> clear wide lanes around!)
	st.place_m8(&"courtyard_fountain", Vector3i(mid_x, 0, 84), {facing = Vector3i(0, 0, 1), radius = 9})
	# Ornamental trimmed garden hedges & golden urn plinths flanking south court entry (asymmetric pavilion on east!)
	for hx: int in [46, 98]:
		st.fill_box_g(Vector3i(hx - 6, 0, 104), Vector3i(hx + 6, 5, 110), st.mats.leaf, -1)
		st.fill_stone_box(Vector3i(hx - 2, 0, 112), Vector3i(hx + 2, 10, 116), trim_g)
		st.fill_box_g(Vector3i(hx - 1, 11, 113), Vector3i(hx + 1, 13, 115), &"gold", 1)

	# Symmetrical U-Shaped Royal Palace Wings (West lx = 10..32, East lx = 112..134, lz = 26..108, 2 storeys!)
	for wx_pair: Array in [[10, 32], [112, 134]]:
		var wx0: int = wx_pair[0]
		var wx1: int = wx_pair[1]
		st.fill_stone_box(Vector3i(wx0, -6, 26), Vector3i(wx1, g_y - 1, 108), trim_g)
		st.fill_stone_box(Vector3i(wx0, g_y, 26), Vector3i(wx1, roof_y - 6, 108), st_g)
		# Ornate arched palace windows along courtyard & south facades
		for wz in range(38, 98, 16):
			var face_x := wx1 if wx0 < mid_x else wx0
			st.fill_box_g(Vector3i(face_x, g_y + 12, wz - 3), Vector3i(face_x, g_y + 26, wz + 3), &"pane", 0)
			st.fill_box_g(Vector3i(face_x, u_y + 12, wz - 3), Vector3i(face_x, u_y + 26, wz + 3), &"pane", 0)
		st.fill_box_g(Vector3i((wx0 + wx1) / 2 - 3, u_y + 12, 108), Vector3i((wx0 + wx1) / 2 + 3, u_y + 26, 108), &"pane", 0)
		# Hipped terracotta/tile palace wing roof (y = roof_y - 5 .. roof_y + 12)
		for step in 12:
			st.fill_box_g(Vector3i(wx0 - 2 + step, roof_y - 5 + step, 24 + step), Vector3i(wx1 + 2 - step, roof_y - 5 + step, 110 - step), roof_g, step % 2)
		wall_banner(st, (wx0 + wx1) / 2, u_y + 34, 109, 4, 18, st.mats.ribbon, &"gold")
	# Asymmetric Royal Golden Flagstaff Spire atop East Wing (4-way distinctness!)
	st.fill_timber_box(Vector3i(122, roof_y + 6, 94), Vector3i(123, roof_y + 36, 95), true, st.mats.timber)
	st.fill_box_g(Vector3i(110, roof_y + 26, 94), Vector3i(121, roof_y + 34, 95), st.mats.ribbon, 0)
	st.fill_box_g(Vector3i(122, roof_y + 37, 94), Vector3i(123, roof_y + 39, 95), &"gold", 1)

	# CENTRAL GRAND STATE PAVILION (lx = 32..112, lz = 12..56, ground g_y=4 -> upper gallery u_y=44 -> roof_y=86!)
	var px0 := 32
	var px1 := 112
	var pz0 := 12
	var pz1 := 56
	st.fill_stone_box(Vector3i(px0, -8, pz0), Vector3i(px1, g_y - 1, pz1), trim_g)
	st.fill_box_g(Vector3i(px0 + 3, g_y - 1, pz0 + 3), Vector3i(px1 - 3, g_y - 1, pz1 - 3), st.mats.cobble, -1)
	st.fill_box_g(Vector3i(mid_x - 5, g_y - 1, pz0 + 6), Vector3i(mid_x + 5, g_y - 1, pz1 - 2), &"rug", 0)
	st.fill_stone_box(Vector3i(px0, g_y, pz0), Vector3i(px1, roof_y, pz0 + 2), st_g)
	st.fill_stone_box(Vector3i(px0, g_y, pz1 - 2), Vector3i(px1, roof_y, pz1), st_g)
	st.fill_stone_box(Vector3i(px0, g_y, pz0), Vector3i(px0 + 2, roof_y, pz1), st_g)
	st.fill_stone_box(Vector3i(px1 - 2, g_y, pz0), Vector3i(px1, roof_y, pz1), st_g)
	# Upper Royal Gallery floor slab & cornice balustrade
	st.fill_stone_box(Vector3i(px0 + 2, u_y - 2, pz0 + 2), Vector3i(px1 - 2, u_y - 1, pz1 - 2), trim_g)
	st.fill_box_g(Vector3i(px0 + 3, u_y - 1, pz0 + 3), Vector3i(px1 - 3, u_y - 1, pz1 - 3), st.mats.plank, -1)
	st.fill_stone_box(Vector3i(px0 - 2, roof_y - 1, pz0 - 2), Vector3i(px1 + 2, roof_y + 2, pz1 + 2), trim_g)
	# Classical Palace Colonnade Portico across south face of State Pavilion (lz = 60, clear central 18-vox arch!)
	st.place_m8(&"palace_colonnade", Vector3i(mid_x, 0, 60), {facing = Vector3i(0, 0, 1), half_w = 34, col_h = 40, spacing = 14})
	# Grand Ribbed Verdigris-Copper & Gold Palace Rotunda Drum & Dome (center 72, 88, 34, reaches y = 146!)
	for y in range(roof_y + 2, roof_y + 22):
		for dz in range(-21, 22):
			for dx in range(-21, 22):
				var d2 := dx * dx + dz * dz
				if d2 <= 445:
					var win := y >= roof_y + 7 and y <= roof_y + 17 and (absi(dx) <= 3 or absi(dz) <= 3) and d2 >= 360
					st.put_g(mid_x + dx, y, 34 + dz, &"pane" if win else st_g, 0)
	build_ribbed_dome(st, mid_x, roof_y + 22, 34, 21, 24, dome_g, &"gold", &"gold")

	# Grand South Palace Entrance Portal into State Hall (clear 17 x 36!)
	carve_stone_arch_door(st, mid_x, g_y, pz1 - 2, pz1, 8, 36, trim_g, false)
	# Interior State Audience Hall: Royal Golden Throne Dais (east), Banquet Table (west-south, clear of stair!), North 17-wide Grand Stair!
	st.fill_stone_box(Vector3i(px1 - 18, g_y, 38), Vector3i(px1 - 4, g_y + 3, 50), trim_g)
	st.fill_box_g(Vector3i(px1 - 12, g_y + 4, 41), Vector3i(px1 - 6, g_y + 18, 47), &"gold", 1)
	st.fill_box_g(Vector3i(px1 - 14, g_y + 4, 42), Vector3i(px1 - 10, g_y + 9, 46), &"rug", 0)
	st.kit.table(st.wp(px0 + 5, g_y, 44), 14, 8, 12)
	ceiling_lantern(st, mid_x, u_y - 3, 44, g_y, false)

	var sl := build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 47, st.origin.z + pz0 + 3, STAIR_WIDTH, 1,
			st.origin.x + px0 + 2, st.origin.x + px1 - 2, st.origin.z + pz0 + 2, st.origin.z + pz1 - 2,
			&"ground", &"upper", STAIR_GOING, true, true, true)
	st.anchors[&"stair"] = sl

	# 2F Royal Gallery & Sovereign Bedchamber (bed tucked west-south so east stair landing opens cleanly!)
	pallet_bed(st, px0 + 6, u_y, 44, true)
	st.kit.table(st.wp(px0 + 30, u_y, 44), 14, 8, 12)
	ceiling_lantern(st, mid_x, roof_y - 2, 42, u_y, false)

	st.door_world_pos = st.wp(mid_x, 0, 114)
	st.floors = [
		{id = &"ground", name = &"audience_chamber", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + px0 + 3, st.origin.z + pz0 + 3, px1 - px0 - 6, pz1 - pz0 - 6), rooms = [&"throne_room", &"audience_chamber"]},
		{id = &"upper", name = &"royal_gallery", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + px0 + 3, st.origin.z + pz0 + 3, px1 - px0 - 6, pz1 - pz0 - 6), rooms = [&"noble_bedchamber", &"solar"]},
	]
	st.add_slot(&"throne", &"palace_monarch", st.wp(mid_x, g_y, 44), &"ground", &"throne_room", Vector3i(1, 0, 0))
	st.add_slot(&"guard", &"palace_courtyard_guard", st.wp(mid_x, 0, 104), &"ground", &"audience_chamber", Vector3i(0, 0, 1))
	st.add_slot(&"sleep", &"palace_royal_bed", st.wp(px1 - 18, u_y, 44), &"upper", &"noble_bedchamber", Vector3i(-1, 0, 0))
	st.cutaway_y = 40


# ===================================================================== 17. CURTAIN WALL

static func _build_curtain_wall(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var tim_g: StringName = st.mats.timber
	var plk_g: StringName = st.mats.plank
	var roof_g: StringName = st.mats.roof if not bool(st.prof.is_underground) else &"slate"
	var mid_x := 64
	var u_y := 40
	# variant "plain": a run of town wall between towers (SettlementTown's rings): no sally port, stair or hoarding.
	var plain: bool = StringName(str(st.plan.get("variant", ""))) == &"plain"

	# Cobbled roadway passing straight through central sally-port archway!
	if not plain:
		st.paint_path(mid_x - 12, 6, mid_x + 12, st.lot.z - 2, st.mats.cobble)

	# Massive Stone Curtain Wall Shaft (lx = 6..122, lz = 46..66, wall-walk deck top at y = u_y - 1 = 39!)
	var x0 := 0 if plain else 6                     # a plain run fills its lot end to end: runs 8 m apart meet
	var x1 := st.lot.x - 1 if plain else 122
	st.fill_stone_box(Vector3i(x0, -6, 46), Vector3i(x1, u_y - 1, 66), st_g)
	st.fill_box_g(Vector3i(x0, u_y - 1, 46), Vector3i(x1, u_y - 1, 64), st.mats.cobble, -1)
	# Wide Vaulted Sally-Port Archway through center (clear 21 x 36 opening -> D1/H1!)
	if not plain:
		st.clear_box(Vector3i(mid_x - 10, 0, 45), Vector3i(mid_x + 10, 35, 67))
		carve_stone_arch_door(st, mid_x, 0, 62, 66, 10, 35, st_g, true)
	# Arrow slit embrasures flanking south outer curtain face
	for sx: int in [24, 42, 86, 104]:
		st.clear_box(Vector3i(sx, 18, 63), Vector3i(sx, 30, 66))
		st.clear_box(Vector3i(sx - 2, 24, 65), Vector3i(sx + 2, 24, 66))

	# Projecting Machicolation Parapet Battlements across entire south crest (lz = 66..70, clear 17-vox deck lz = 48..63!)
	st.place_m8(&"machicolation_parapet", Vector3i(mid_x, u_y, 66), {facing = Vector3i(0, 0, 1), half_w = 64 if plain else 56, height = 8, merlon_h = 10})

	# Overhanging Timber Siege Hoarding War-Gallery on East Wall Wing (lx = 98..120, clear of stair landing lx=76..96!)
	for hx: int in (range(98, 121, 11) if not plain else []):
		st.fill_timber_box(Vector3i(hx, u_y, 46), Vector3i(hx + 2, u_y + 34, 48), true, tim_g)
		st.fill_timber_box(Vector3i(hx, u_y, 64), Vector3i(hx + 2, u_y + 34, 66), true, tim_g)
	if not plain:
		st.fill_timber_box(Vector3i(98, u_y + 34, 46), Vector3i(120, u_y + 36, 66), false, tim_g)
		for step in 11:
			st.fill_box_g(Vector3i(97, u_y + 37 + step, 45 + step), Vector3i(121, u_y + 37 + step, 67 - step), roof_g, step % 2)
	# Rear low guard parapet on north edge of wall-walk (leaving wide landing opening lx = 74..98 clear!)
	for lx in range(x0, x1 + 1):
		if lx >= 74 and lx <= 98 and not plain:
			continue
		st.fill_stone_box(Vector3i(lx, u_y, 46), Vector3i(lx, u_y + 9, 47), st_g)

	if plain:
		st.door_world_pos = st.wp(mid_x, 0, 64)
		st.floors = [{id = &"wall_walk", name = &"wall_walk", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + 10, st.origin.z + 50, 108, 12), rooms = [&"wall_walk"]}]
		st.cutaway_y = 48
		return
	# Rear North Stone Stair Landing (lx = 76..98, lz = 14..47, top at u_y - 1) + 17-wide Stone Stair (lx = 31..75, lz = 14..30)!
	st.fill_stone_box(Vector3i(76, -4, 14), Vector3i(98, u_y - 1, 47), st_g)
	st.fill_box_g(Vector3i(76, u_y - 1, 14), Vector3i(97, u_y - 1, 47), st.mats.cobble, -1)
	var sl := build_straight_stair(st, st.origin.y, st.origin.y + u_y,
			st.origin.x + 31, st.origin.z + 14, STAIR_WIDTH, 1,
			st.origin.x + 8, st.origin.x + 120, st.origin.z + 10, st.origin.z + 36,
			&"ground", &"wall_walk", STAIR_GOING, false, false, true)
	st.anchors[&"stair"] = sl

	# Signal beacon on west wall-walk + banners flanking sally-port!
	st.place_m5(&"beacon_cage", Vector3i(18, u_y, 55), {facing = Vector3i(0, 0, 1)})
	wall_banner(st, mid_x - 16, 36, 67, 3, 16, st.mats.ribbon, &"gold")
	wall_banner(st, mid_x + 16, 36, 67, 3, 16, st.mats.ribbon, &"gold")
	st.fill_box_g(Vector3i(112, u_y, 50), Vector3i(116, u_y + 4, 54), plk_g, 0)

	st.door_world_pos = st.wp(mid_x, 0, 64)
	st.anchors[&"gate_north"] = st.wp(mid_x, 0, 38)
	st.anchors[&"gate_south"] = st.wp(mid_x, 0, 88)
	st.floors = [
		{id = &"ground", name = &"sally_road", y = st.origin.y, rect = Rect2i(st.origin.x + 14, st.origin.z + 32, 98, 66), rooms = [&"wall_walk"]},
		{id = &"wall_walk", name = &"wall_walk", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + 10, st.origin.z + 50, 108, 12), rooms = [&"wall_walk"]},
	]
	st.add_slot(&"guard", &"curtain_sally_guard", st.wp(mid_x, 0, 40), &"ground", &"wall_walk", Vector3i(0, 0, 1))
	st.add_slot(&"guard", &"curtain_battlement_sentry", st.wp(mid_x, u_y, 56), &"wall_walk", &"wall_walk", Vector3i(0, 0, 1))
	st.cutaway_y = 48


# ===================================================================== 18. GATEHOUSE (Flagship Monument!)

## The town gate's arch between its towers: 47 voxels wide (2.9 m), 44 high at the jambs and 58 at the crown, a raised portcullis
## in its throat, a crenellated walk over it level with the wall's.
static func _build_town_gate_arch(st: _BuildState, mid_x: int, st_g: StringName) -> void:
	st.paint_path(mid_x - 24, 4, mid_x + 24, st.lot.z - 2, st.mats.cobble)
	st.fill_stone_box(Vector3i(36, -6, 46), Vector3i(92, 63, 68), st_g)
	for lx in range(mid_x - 23, mid_x + 24):
		var q := float(lx - mid_x) / 23.6
		var crown := 44 + int(round(sqrt(maxf(1.0 - q * q, 0.0)) * 14.0))
		st.clear_box(Vector3i(lx, 0, 44), Vector3i(lx, crown, 70))
		if posmod(lx - mid_x, 5) == 0:                       # the portcullis, drawn up: its teeth show in the arch
			st.fill_box_g(Vector3i(lx, crown - 6, 57), Vector3i(lx, crown, 57), &"iron", 0)
	# The street itself runs through the arch (RegionSites._gate_ways); no paving of the gate's own.
	for lx2 in range(38, 91):
		if posmod(lx2 - 38, 10) < 6:
			st.fill_stone_box(Vector3i(lx2, 64, 66), Vector3i(lx2, 72, 68), st_g)
			st.fill_stone_box(Vector3i(lx2, 64, 46), Vector3i(lx2, 68, 47), st_g)


static func _build_gatehouse_vault(st: _BuildState, mid_x: int, u_y: int, st_g: StringName, tim_g: StringName) -> void:
	st.paint_path(mid_x - 11, 6, mid_x + 11, 79, st.mats.cobble)
	st.paint_path(mid_x - 11, 97, mid_x + 11, st.lot.z - 2, st.mats.cobble)

	# Central Monumental Portcullis Gatehouse Vault & Raised Iron-Spiked Portcullis (clear 21 x 34 straight through!)
	st.fill_stone_box(Vector3i(42, -6, 50), Vector3i(86, u_y - 1, 66), st_g)
	st.place_m8(&"portcullis_arch", Vector3i(mid_x, 0, 58), {facing = Vector3i(0, 0, 1), half_open = 10, clear_h = 34, depth = 16})
	st.clear_box(Vector3i(mid_x - 10, 0, 44), Vector3i(mid_x + 10, 31, 70))
	# Trim portcullis_arch spandrel cleanly above bridge walk level u_y=40 so the upper deck is flat & walkable!
	st.clear_box(Vector3i(38, u_y, 46), Vector3i(90, u_y + 24, 65))
	# Continuous upper portcullis winch deck & battlement bridge (lx = 36..92, lz = 46..68, stand y = u_y = 40!)
	st.fill_stone_box(Vector3i(36, u_y - 2, 46), Vector3i(92, u_y - 1, 68), st_g)
	st.fill_box_g(Vector3i(38, u_y - 1, 47), Vector3i(90, u_y - 1, 66), st.mats.cobble, -1)
	st.place_m8(&"machicolation_parapet", Vector3i(mid_x, u_y, 67), {facing = Vector3i(0, 0, 1), half_w = 24, height = 8, merlon_h = 10})
	# Portcullis winch drum tucked against west tower cheek (lx = 42..49, lz = 55..60 -> leaves lx = 51..87 wide open!)
	st.fill_timber_box(Vector3i(42, u_y, 55), Vector3i(49, u_y + 10, 60), false, tim_g)
	st.fill_box_g(Vector3i(43, u_y + 6, 56), Vector3i(48, u_y + 8, 59), &"iron", 1)


static func _build_gate_towers(st: _BuildState, st_g: StringName, roof_g: StringName) -> void:
	# Twin Massive D-Shaped / Round Flanking Gate Towers (tcx = 22 & 106, tcz = 58, r = 17, height = 142!)
	for tcx: int in [22, 106]:
		for y in range(-6, 102):
			var tr := 17 if y < 86 else 18
			for dz in range(-tr, tr + 1):
				for dx in range(-tr, tr + 1):
					if dx * dx + dz * dz <= tr * tr + 4:
						st.fill_stone_box(Vector3i(tcx + dx, y, 58 + dz), Vector3i(tcx + dx, y, 58 + dz), st_g)
		# Cruciform arrow slits on south tower faces
		for sy: int in [24, 58]:
			st.clear_box(Vector3i(tcx, sy, 73), Vector3i(tcx, sy + 12, 76))
			st.clear_box(Vector3i(tcx - 2, sy + 6, 74), Vector3i(tcx + 2, sy + 6, 76))
		# Corbelled crenellated crown + steep conical slate turret spire (reaches y = 142!)
		for dz in range(-18, 19):
			for dx in range(-18, 19):
				var d2 := dx * dx + dz * dz
				if d2 >= 230 and d2 <= 335:
					var mer := absi(dx) <= 3 or absi(dz) <= 3 or absi(absi(dx) - absi(dz)) <= 3
					st.fill_stone_box(Vector3i(tcx + dx, 102, 58 + dz), Vector3i(tcx + dx, 111 if mer else 105, 58 + dz), st_g)
		build_pointed_spire(st, tcx, 104, 58, 14, 32, roof_g, &"gold", false)
		wall_banner(st, tcx, 82, 76, 4, 22, st.mats.ribbon, &"gold")


static func _build_gatehouse(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var roof_g: StringName = &"slate" if not bool(st.prof.is_underground) else &"drock"
	var tim_g: StringName = st.mats.timber
	var plk_g: StringName = st.mats.plank
	var mid_x := 64
	var u_y := 40

	# variant "town": the gate a road runs through (SettlementCity): an arch a rider and a laden cart pass under, no ditch, no
	# stair, nothing standing before it.
	var town: bool = StringName(str(st.plan.get("variant", ""))) == &"town"
	if town:
		_build_town_gate_arch(st, mid_x, st_g)

	# Outer dry defensive ditch across south front (lz = 82..94), spanned by flush 24-wide timber drawbridge!
	for lz in (range(82, 95) if not town else []):
		for lx in range(4, st.lot.x - 4):
			if lx >= mid_x - 12 and lx <= mid_x + 12:
				continue
			st.clear_box(Vector3i(lx, -4, lz), Vector3i(lx, 0, lz))
			st.put_g(lx, -5, lz, st.mats.sub, 0)
	for lz in (range(80, 97) if not town else []):
		for lx in range(mid_x - 12, mid_x + 13):
			var curb := lx == mid_x - 12 or lx == mid_x + 12
			st.put_g(lx, -1, lz, tim_g if curb else plk_g, 0 if curb else -1)
			st.put_g(lx, -2, lz, tim_g, 1)
	if not town:
		_build_gatehouse_vault(st, mid_x, u_y, st_g, tim_g)
	_build_gate_towers(st, st_g, roof_g)
	if town:
		st.door_world_pos = st.wp(mid_x, 0, 62)
		st.floors = [{id = &"ground", name = &"gate_passage", y = st.origin.y, rect = Rect2i(st.origin.x + 42, st.origin.z + 34, 44, 66), rooms = [&"gate_passage"]}]
		st.add_slot(&"guard", &"gatehouse_toll_guard", st.wp(46, 0, 38), &"ground", &"gate_passage", Vector3i(0, 0, 1), &"town_gate_arch")
		st.cutaway_y = 48
		return

	# Asymmetric East Signal Beacon in Forecourt + West Toll Proclamation Board in Forecourt!
	st.place_m5(&"beacon_cage", Vector3i(96, 0, 104), {facing = Vector3i(0, 0, 1)})
	st.place_m5(&"notice_board", Vector3i(32, 0, 104), {facing = Vector3i(0, 0, 1)})

	# Rear North Stone Stair Landing clear of BOTH gate passage (lx<=74) AND east tower (lx>=89): lx = 75..88, lz = 12..48!
	# 17-wide Stone Stair runs lx = 30..74, lz = 12..28 (foot_pos = 25, top_pos = 79 -> 0 -> 40!)
	st.fill_stone_box(Vector3i(75, -4, 12), Vector3i(88, u_y - 1, 48), st_g)
	st.fill_box_g(Vector3i(75, u_y - 1, 12), Vector3i(87, u_y - 1, 48), st.mats.cobble, -1)
	var sl := build_straight_stair(st, st.origin.y, st.origin.y + u_y,
			st.origin.x + 30, st.origin.z + 12, STAIR_WIDTH, 1,
			st.origin.x + 8, st.origin.x + 114, st.origin.z + 8, st.origin.z + 34,
			&"ground", &"wall_walk", STAIR_GOING, false, false, true)
	st.anchors[&"stair"] = sl

	st.door_world_pos = st.wp(mid_x, 0, 62)
	st.anchors[&"gate_north"] = st.wp(mid_x, 0, 36)
	st.anchors[&"gate_south"] = st.wp(mid_x, 0, 100)
	st.floors = [
		{id = &"ground", name = &"gate_passage", y = st.origin.y, rect = Rect2i(st.origin.x + 48, st.origin.z + 34, 32, 66), rooms = [&"gate_passage", &"guardroom"]},
		{id = &"wall_walk", name = &"wall_walk", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + 46, st.origin.z + 48, 38, 16), rooms = [&"wall_walk", &"tower_level"]},
	]
	st.add_slot(&"guard", &"gatehouse_toll_guard", st.wp(mid_x, 0, 38), &"ground", &"gate_passage", Vector3i(0, 0, 1), &"portcullis_arch")
	st.add_slot(&"work", &"gatehouse_winch_warden", st.wp(64, u_y, 56), &"wall_walk", &"wall_walk", Vector3i(0, 0, 1))
	st.cutaway_y = 48


# ===================================================================== 19. WALL TOWER

static func _build_wall_tower(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var roof_g: StringName = &"slate" if not bool(st.prof.is_underground) else &"drock"
	var mid_x := 58
	var g_y := 4
	var u_y := 40

	# Cobbled north-south bastion sally road passing through tower ground vault!
	st.paint_path(mid_x - 10, 6, mid_x + 10, st.lot.z - 2, st.mats.cobble)

	# Short flanking Curtain Wall Cheek Stubs (lx = 6..36 & 80..110, lz = 46..62, wall-walk at u_y = 40!)
	for wx_pair: Array in [[6, 36], [80, 110]]:
		var wx0: int = wx_pair[0]
		var wx1: int = wx_pair[1]
		st.fill_stone_box(Vector3i(wx0, -6, 46), Vector3i(wx1, u_y - 1, 62), st_g)
		st.fill_box_g(Vector3i(wx0, u_y - 1, 47), Vector3i(wx1, u_y - 1, 60), st.mats.cobble, -1)
		for lx in range(wx0, wx1 + 1):
			var mer := posmod(lx, 10) < 6
			st.fill_stone_box(Vector3i(lx, u_y, 60), Vector3i(lx, u_y + (15 if mer else 9), 62), st_g)

	# Projecting Round/D-Shaped Flanking Wall Tower (center mid_x=58, tcz=58, base r=24, rises to y = 146!)
	var tcz := 58
	for y in range(-6, 104):
		var tr := 24 if y < 86 else 25
		var ir := 18
		for dz in range(-tr, tr + 1):
			for dx in range(-tr, tr + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= tr * tr + 4:
					if y >= g_y and y < u_y - 2 and d2 < ir * ir:
						st.put_w(st.wp(mid_x + dx, y, tcz + dz), 0)
					elif y >= u_y and y < 84 and d2 < ir * ir:
						st.put_w(st.wp(mid_x + dx, y, tcz + dz), 0)
					else:
						st.fill_stone_box(Vector3i(mid_x + dx, y, tcz + dz), Vector3i(mid_x + dx, y, tcz + dz), st_g)
	# Ground floor flagstone & upper fighting gallery floor at u_y - 1
	for dz in range(-18, 19):
		for dx in range(-18, 19):
			if dx * dx + dz * dz <= 324:
				st.put_g(mid_x + dx, g_y - 1, tcz + dz, st.mats.floor, -1)
				st.put_g(mid_x + dx, u_y - 1, tcz + dz, st.mats.cobble, -1)
	# Upper tower battlements & steep Conical Slate Spire (y = 104..146!)
	for dz in range(-25, 26):
		for dx in range(-25, 26):
			var d2 := dx * dx + dz * dz
			if d2 >= 480 and d2 <= 635:
				var mer := absi(dx) <= 4 or absi(dz) <= 4 or absi(absi(dx) - absi(dz)) <= 4
				st.fill_stone_box(Vector3i(mid_x + dx, 104, tcz + dz), Vector3i(mid_x + dx, 113 if mer else 107, tcz + dz), st_g)
	build_pointed_spire(st, mid_x, 105, tcz, 20, 36, roof_g, &"gold", false)
	# Arrow slits on upper drum & heraldic banner on south tower breast (asymmetric!)
	for sy: int in [56, 74]:
		st.clear_box(Vector3i(mid_x, sy, tcz + 18), Vector3i(mid_x, sy + 10, tcz + 25))
		st.clear_box(Vector3i(mid_x - 2, sy + 5, tcz + 22), Vector3i(mid_x + 2, sy + 5, tcz + 25))
	wall_banner(st, mid_x - 12, 82, tcz + 23, 3, 18, st.mats.ribbon, &"gold")

	# Vaulted South & North Ground Archways straight through Tower Base (clear 17 x 34!) + upper curtain openings!
	carve_stone_arch_door(st, mid_x, g_y, tcz + 17, tcz + 24, 8, 34, st_g, true)
	carve_stone_arch_door(st, mid_x, g_y, tcz - 24, tcz - 17, 8, 34, st_g, false)
	# Upper level open archways linking tower interior to West & East wall-walks (headroom 36!)
	st.clear_box(Vector3i(28, u_y, 48), Vector3i(88, u_y + 36, 60))
	st.fill_box_g(Vector3i(28, u_y - 1, 48), Vector3i(88, u_y - 1, 60), st.mats.cobble, -1)

	# Rear North Stone Stair Landing (lx = 76..102, lz = 10..48) + 17-wide Stone Stair (lx = 31..75, lz = 10..26, 0 -> 40!)
	st.fill_stone_box(Vector3i(76, -4, 10), Vector3i(102, u_y - 1, 48), st_g)
	st.fill_box_g(Vector3i(76, u_y - 1, 10), Vector3i(101, u_y - 1, 48), st.mats.cobble, -1)
	var sl := build_straight_stair(st, st.origin.y, st.origin.y + u_y,
			st.origin.x + 31, st.origin.z + 10, STAIR_WIDTH, 1,
			st.origin.x + 8, st.origin.x + 110, st.origin.z + 6, st.origin.z + 32,
			&"ground", &"wall_walk", STAIR_GOING, false, false, true)
	st.anchors[&"stair"] = sl

	# Interior furnishings & east wall-walk signal beacon
	st.kit.crate(st.wp(mid_x - 14, g_y, tcz - 4), Vector3i(6, 6, 6))
	ceiling_lantern(st, mid_x, u_y - 3, tcz, g_y, false)
	ceiling_lantern(st, mid_x, 83, tcz, u_y, false)
	st.place_m5(&"beacon_cage", Vector3i(98, u_y, 53), {facing = Vector3i(0, 0, 1)})

	st.door_world_pos = st.wp(mid_x, g_y, tcz + 22)
	st.floors = [
		{id = &"ground", name = &"tower_base", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + mid_x - 14, st.origin.z + tcz - 14, 28, 28), rooms = [&"tower_level"]},
		{id = &"wall_walk", name = &"wall_walk", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + 38, st.origin.z + 48, 56, 16), rooms = [&"wall_walk", &"tower_level"]},
	]
	st.add_slot(&"guard", &"wall_tower_garrison", st.wp(mid_x, g_y, tcz), &"ground", &"tower_level", Vector3i(0, 0, 1))
	st.add_slot(&"guard", &"wall_tower_lookout", st.wp(mid_x, u_y, tcz - 2), &"wall_walk", &"wall_walk", Vector3i(0, 0, 1))
	st.cutaway_y = 48


# ===================================================================== 20. SEA WALL

static func _build_sea_wall(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var wat_g: StringName = st.mats.water
	var roof_g: StringName = &"slate" if not bool(st.prof.is_underground) else &"drock"
	var tim_g: StringName = st.mats.timber
	var mid_x := 64
	var u_y := 16

	# Leeward North Sheltered Harbour Roadway (lz = 6..40, y = 0)
	st.paint_path(6, 6, st.lot.x - 7, 40, st.mats.cobble)

	# Seaward South Deep Biome Ocean Basin (lz = 66..lot.z-1, recessed to y = -2 with dwater!)
	for lz in range(66, st.lot.z):
		for lx in range(0, st.lot.x):
			if lx >= mid_x - 13 and lx <= mid_x + 13:
				continue
			st.clear_box(Vector3i(lx, -1, lz), Vector3i(lx, 0, lz))
			st.put_g(lx, -2, lz, wat_g, -1)
			st.put_g(lx, -3, lz, st.mats.sub, 0)

	# Sloped Heavy Armour-Stone Sea Breakwater Wings with Tidal Sluice Culverts (lz = 44..72, crest u_y = 16!)
	st.place_m8(&"sea_breakwater", Vector3i(32, 0, 56), {facing = Vector3i(0, 0, 1), half_w = 26, height = u_y, sluice = true})
	st.place_m8(&"sea_breakwater", Vector3i(96, 0, 56), {facing = Vector3i(0, 0, 1), half_w = 26, height = u_y, sluice = true})

	# Central Bridged Promenade Deck & Solid South Harbour Mole Causeway (lx = 51..77) climbing smoothly 0 -> 16!
	st.fill_stone_box(Vector3i(50, -6, 44), Vector3i(78, u_y - 1, 62), st_g)
	st.fill_box_g(Vector3i(50, u_y - 1, 44), Vector3i(78, u_y - 1, 60), st.mats.cobble, -1)
	# Solid flush breakwater mole extending south to lot.z - 2 + stepped harbour ramp (lz = 63..77: rise 4, going 5!)
	st.fill_stone_box(Vector3i(mid_x - 13, -6, 63), Vector3i(mid_x + 13, -1, st.lot.z - 1), st_g)
	st.fill_box_g(Vector3i(mid_x - 12, -1, 63), Vector3i(mid_x + 12, -1, st.lot.z - 2), st.mats.cobble, -1)
	build_entry_steps(st, mid_x, 62, 11, u_y, st_g)
	# Harbour mooring bollards flanking south breakwater mole
	for mz: int in [88, 104]:
		for sx: int in [mid_x - 12, mid_x + 10]:
			st.fill_timber_box(Vector3i(sx, 0, mz), Vector3i(sx + 2, 7, mz + 2), true, tim_g)
			st.fill_box_g(Vector3i(sx, 2, mz), Vector3i(sx + 2, 4, mz + 2), &"rope", 0)

	# West Crest Stone Dike-Watch Shelter (lx = 10..34, lz = 44..60, headroom 36!) + East Storm Beacon Cage!
	st.fill_stone_box(Vector3i(10, u_y, 44), Vector3i(12, u_y + 36, 60), st_g)
	st.fill_stone_box(Vector3i(10, u_y, 58), Vector3i(34, u_y + 36, 60), st_g)
	st.fill_timber_box(Vector3i(32, u_y, 44), Vector3i(34, u_y + 36, 46), true, tim_g)
	for step in 10:
		st.fill_box_g(Vector3i(9, u_y + 37 + step, 43 + step), Vector3i(35, u_y + 37 + step, 61 - step), roof_g, step % 2)
	st.add_light(Vector3(st.wp(22, u_y + 32, 50)), &"LAMP", 1.3, 6.0)
	st.place_m5(&"beacon_cage", Vector3i(108, u_y, 52), {facing = Vector3i(0, 0, 1)})

	# Leeward North 17-wide Stone Stair climbing 0 -> u_y=16 (4 risers x 4, 3 treads x 5 = 15 vox run!) onto landing lx = 64..86!
	st.fill_stone_box(Vector3i(64, -4, 22), Vector3i(86, u_y - 1, 44), st_g)
	st.fill_box_g(Vector3i(64, u_y - 1, 22), Vector3i(85, u_y - 1, 44), st.mats.cobble, -1)
	var sl := build_straight_stair(st, st.origin.y, st.origin.y + u_y,
			st.origin.x + 49, st.origin.z + 22, STAIR_WIDTH, 1,
			st.origin.x + 10, st.origin.x + 118, st.origin.z + 10, st.origin.z + 44,
			&"ground", &"wall_walk", STAIR_GOING, false, false, true)
	st.anchors[&"stair"] = sl

	st.door_world_pos = st.wp(mid_x, u_y, 54)
	st.floors = [
		{id = &"ground", name = &"leeward_quay", y = st.origin.y, rect = Rect2i(st.origin.x + 12, st.origin.z + 10, 96, 12), rooms = [&"sea_wall"]},
		{id = &"wall_walk", name = &"seawall_crest", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + 16, st.origin.z + 46, 84, 12), rooms = [&"sea_wall"]},
	]
	st.add_slot(&"guard", &"sea_wall_dike_watch", st.wp(mid_x, u_y, 52), &"wall_walk", &"sea_wall", Vector3i(0, 0, 1))
	st.add_slot(&"work", &"sea_wall_sluice_keeper", st.wp(34, 0, 16), &"ground", &"sea_wall", Vector3i(0, 0, 1))
	st.cutaway_y = 32


# ===================================================================== 21. MAUSOLEUM (dark = true)

static func _build_mausoleum(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = &"cstone"
	var trim_g: StringName = st.mats.stone
	var dome_g: StringName = &"slate" if not bool(st.prof.is_underground) else &"drock"
	var mid_x := 58
	var g_y := 8
	var x0 := 22
	var x1 := 94
	var z0 := 14
	var z1 := 76
	var wall_top := 52  # 44 vox clear interior rotunda!

	st.paint_path(mid_x - 12, z1 + 8, mid_x + 12, st.lot.z - 2, st.mats.cobble)

	# Raised Classical Ashlar Tomb Podium (y = -8 .. g_y - 1) + South Steps
	st.fill_stone_box(Vector3i(x0 - 3, -8, z0 - 3), Vector3i(x1 + 3, g_y - 1, z1 + 10), st_g)
	st.fill_box_g(Vector3i(x0 + 3, g_y - 1, z0 + 3), Vector3i(x1 - 3, g_y - 1, z1 - 3), &"dflag", -1)
	build_entry_steps(st, mid_x, z1 + 10, 14, g_y, st_g)

	# Heavy Classical Mausoleum Chamber Walls with Exterior Blind Pilasters
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x1, wall_top, z0 + 3), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z1 - 3), Vector3i(x1, wall_top, z1), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x0 + 3, wall_top, z1), st_g)
	st.fill_stone_box(Vector3i(x1 - 3, g_y, z0), Vector3i(x1, wall_top, z1), st_g)
	for pz in range(z0 + 4, z1 - 2, 14):
		st.fill_stone_box(Vector3i(x0 - 2, g_y, pz), Vector3i(x0 - 1, wall_top, pz + 3), trim_g)
		st.fill_stone_box(Vector3i(x1 + 1, g_y, pz), Vector3i(x1 + 2, wall_top, pz + 3), trim_g)
	st.fill_stone_box(Vector3i(x0 - 2, wall_top, z0 - 2), Vector3i(x1 + 2, wall_top + 3, z1 + 2), trim_g)

	# Classical South Portico Colonnade + Carved Triangular Stone Pediment & Heraldic Relief (lz = z1 + 7)!
	st.place_m8(&"palace_colonnade", Vector3i(mid_x, g_y, z1 + 7), {facing = Vector3i(0, 0, 1), half_w = 32, col_h = 36, spacing = 14})
	# Triangular stone pediment resting cleanly atop colonnade cornice (y = g_y + 45 .. g_y + 62) with carved diamond shield relief!
	for step in 16:
		var hw := 34 - step * 2
		if hw < 1:
			break
		st.fill_stone_box(Vector3i(mid_x - hw, g_y + 45 + step, z1 + 4), Vector3i(mid_x + hw, g_y + 45 + step, z1 + 9), trim_g)
		if step >= 2 and step <= 10:
			var rw := mini(4, 4 - absi(step - 6))
			if rw >= 0:
				st.fill_box_g(Vector3i(mid_x - rw, g_y + 45 + step, z1 + 10), Vector3i(mid_x + rw, g_y + 45 + step, z1 + 10), &"brass", 1 if (step == 6) else 0)

	# Stepped Stone Rotunda Drum & Ribbed Funerary Dome + Urn Finial rising to y = 126!
	var dcz := (z0 + z1) / 2
	for y in range(wall_top + 3, wall_top + 22):
		for dz in range(-22, 23):
			for dx in range(-22, 23):
				if dx * dx + dz * dz <= 490:
					st.fill_stone_box(Vector3i(mid_x + dx, y, dcz + dz), Vector3i(mid_x + dx, y, dcz + dz), st_g)
	build_ribbed_dome(st, mid_x, wall_top + 22, dcz, 22, 24, dome_g, trim_g, &"brass")

	# Flanking Mourning Statues on Forecourt Plinths + Asymmetric East Cold Lantern Obelisk!
	for sx: int in [26, 90]:
		st.fill_stone_box(Vector3i(sx - 3, -2, 96), Vector3i(sx + 3, 12, 102), st_g)
		st.fill_stone_box(Vector3i(sx - 2, 13, 97), Vector3i(sx + 2, 24, 101), trim_g)
		st.fill_box_g(Vector3i(sx - 1, 25, 98), Vector3i(sx + 1, 28, 100), trim_g, 2)
	# Asymmetric East memorial obelisk + cold lamp (4-way distinctness!)
	st.fill_stone_box(Vector3i(98, -2, 76), Vector3i(104, 34, 82), st_g)
	st.fill_box_g(Vector3i(100, 35, 78), Vector3i(102, 38, 80), &"coldlamp", 0)
	st.add_light(Vector3(st.wp(101, 37, 79)), &"COLD", 1.3, 6.0)

	# Sealed Iron-Bound South Mausoleum Portal (clear 17 x 36!)
	carve_stone_arch_door(st, mid_x, g_y, z1 - 3, z1, 8, 36, st_g, true)

	# Interior Vaulted Tomb Chamber: Grand Noble Sarcophagus (west), North Reliquary Niche, Pale COLD Lanterns!
	st.place_m5(&"sarcophagus", Vector3i(36, g_y, 44), {facing = Vector3i(1, 0, 0), lid_ajar = true})
	# North carved wall reliquary niche (lx = mid_x-6..mid_x+6, lz = z0+3..z0+5)
	st.fill_stone_box(Vector3i(mid_x - 8, g_y, z0 + 3), Vector3i(mid_x + 8, g_y + 10, z0 + 6), trim_g)
	ceiling_lantern(st, mid_x, wall_top - 1, 52, g_y, true)
	ceiling_lantern(st, mid_x, wall_top - 1, 30, g_y, true)

	# Strict dark_anchors for STYLE_RULES §7.2 gore isolation!
	st.register_dark_anchor(&"mausoleum_tomb_floor", &"floor_stain", Vector3i(46, g_y - 1, 38), Vector3i(66, g_y - 1, 52), Vector3i(56, g_y - 1, 45))
	st.register_dark_anchor(&"mausoleum_north_niche", &"tomb_niche", Vector3i(mid_x - 6, g_y - 1, z0 + 4), Vector3i(mid_x + 6, g_y + 12, z0 + 12), Vector3i(mid_x, g_y + 11, z0 + 5))

	st.door_world_pos = st.wp(mid_x, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"crypt_vault", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 4, st.origin.z + z0 + 8, x1 - x0 - 8, z1 - z0 - 12), rooms = [&"crypt_vault"]},
	]
	st.add_slot(&"shrine", &"mausoleum_sarcophagus", st.wp(56, g_y, 46), &"ground", &"crypt_vault", Vector3i(-1, 0, 0), &"sarcophagus")
	st.add_slot(&"work", &"mausoleum_caretaker", st.wp(76, g_y, 56), &"ground", &"crypt_vault", Vector3i(-1, 0, 0))
	st.cutaway_y = 36


# ===================================================================== 22. MASS GRAVE (dark = true)

static func _build_mass_grave(st: _BuildState) -> void:
	st.fill_ground_pad()
	var sub_g: StringName = st.mats.sub
	var tim_g: StringName = &"doak"
	var st_g: StringName = &"cstone"
	var mid_x := 58

	# Wide cobbled gravedigger approach lane & perimeter south walkway (100% clear of trench!)
	st.paint_path(mid_x - 12, 66, mid_x + 12, st.lot.z - 2, st.mats.cobble)
	st.paint_path(18, 66, 98, 86, st.mats.path)

	# Low weathered timber post-and-rail quarantine boundary fence (open south entry lx = 44..72!)
	for lx in range(10, 107):
		var post := posmod(lx - 10, 12) == 0
		if post:
			st.fill_timber_box(Vector3i(lx, -1, 10), Vector3i(lx + 1, 13, 11), true, tim_g)
		else:
			st.put_g(lx, 6, 10, tim_g, 1)
			st.put_g(lx, 11, 10, tim_g, 0)
		if lx < 43 or lx > 73:
			if post:
				st.fill_timber_box(Vector3i(lx, -1, 92), Vector3i(lx + 1, 13, 93), true, tim_g)
			else:
				st.put_g(lx, 6, 92, tim_g, 1)
				st.put_g(lx, 11, 92, tim_g, 0)
	for lz in range(10, 93):
		var post := posmod(lz - 10, 12) == 0
		for sx: int in [10, 105]:
			if post:
				st.fill_timber_box(Vector3i(sx, -1, lz), Vector3i(sx + 1, 13, lz + 1), true, tim_g)
			else:
				st.put_g(sx, 6, lz, tim_g, 1)
				st.put_g(sx, 11, lz, tim_g, 0)

	# Wide Turned-Earth & Slaked-Lime Mass Burial Trench Mound (lx = 18..98, lz = 18..62, banked earth rim!)
	for lz in range(18, 63):
		for lx in range(18, 99):
			var edge := lx <= 21 or lx >= 95 or lz <= 21 or lz >= 59
			if edge:
				var bh := 3 + posmod(lx + lz, 3)
				st.fill_box_g(Vector3i(lx, -1, lz), Vector3i(lx, bh, lz), sub_g, -1)
				if (lx + lz) % 4 == 0:
					st.put_g(lx, bh, lz, &"chalk", 0)
			else:
				st.put_g(lx, -1, lz, &"chalk" if (lx + lz) % 3 == 0 else sub_g, 0)

	# Uneven weathered wooden Marker Crosses planted along the north earth bank (lz = 19)
	for mx: int in [32, 58, 84]:
		var mh := 20 if mx == 58 else 15
		st.fill_timber_box(Vector3i(mx, -1, 19), Vector3i(mx + 1, mh, 20), true, tim_g)
		st.fill_timber_box(Vector3i(mx - 4, mh - 5, 19), Vector3i(mx + 5, mh - 4, 20), false, tim_g)

	# Quarantine Warning Notice Board (SW), Spilled Slaked-Lime Barrels (SE), & Dead Gnarled Snag Tree (NW — asymmetric!)
	st.place_m5(&"notice_board", Vector3i(28, 0, 98), {facing = Vector3i(0, 0, 1)})
	st.kit.barrel(st.wp(88, 0, 76), 3, 7)
	st.kit.barrel(st.wp(95, 0, 78), 3, 6)
	st.fill_box_g(Vector3i(82, 0, 80), Vector3i(92, 0, 84), &"chalk", 0)
	# Dead gnarled oak snag in NW corner (lx = 18, lz = 18, branches strictly grounded via 6-connected trunks!)
	for y in range(-2, 42):
		var r := 3 if y < 10 else 2
		st.fill_box_g(Vector3i(18 - r, y, 16 - r), Vector3i(18 + r, y, 16 + r), &"bark", -1)
	st.fill_timber_box(Vector3i(18, 28, 16), Vector3i(28, 30, 18), false, &"bark")
	st.fill_timber_box(Vector3i(27, 30, 16), Vector3i(29, 38, 18), true, &"bark")
	# Cold roadside lantern post on east approach
	st.fill_timber_box(Vector3i(76, -1, 90), Vector3i(77, 39, 91), true, tim_g)
	st.fill_box_g(Vector3i(73, 38, 90), Vector3i(77, 38, 91), &"iron", 0)
	st.fill_box_g(Vector3i(72, 34, 89), Vector3i(74, 37, 91), &"iron", 0)
	st.put_g(73, 35, 90, &"coldlamp", 0)
	st.add_light(Vector3(st.wp(73, 35, 90)), &"COLD", 1.3, 6.0)
	st.fill_stone_box(Vector3i(40, -1, 90), Vector3i(42, 8, 93), st_g)

	# Strict dark_anchors inside the lime-dusted burial trench & approach stain (STYLE_RULES §7.2!)
	st.register_dark_anchor(&"mass_grave_pit_west", &"plague_pit", Vector3i(26, 0, 26), Vector3i(52, 2, 54), Vector3i(39, 0, 40))
	st.register_dark_anchor(&"mass_grave_pit_east", &"plague_pit", Vector3i(64, 0, 26), Vector3i(90, 2, 54), Vector3i(77, 0, 40))
	st.register_dark_anchor(&"mass_grave_rim_stain", &"floor_stain", Vector3i(48, -1, 68), Vector3i(68, -1, 76), Vector3i(58, -1, 72))

	st.door_world_pos = st.wp(mid_x, 0, 92)
	st.floors = [
		{id = &"ground", name = &"grave_apron", y = st.origin.y, rect = Rect2i(st.origin.x + 20, st.origin.z + 66, 72, 22), rooms = [&"mass_grave"]},
	]
	st.add_slot(&"work", &"mass_grave_digger", st.wp(mid_x, 0, 76), &"ground", &"mass_grave", Vector3i(0, 0, -1))
	st.add_slot(&"shrine", &"mass_grave_mourner", st.wp(38, 0, 76), &"ground", &"mass_grave", Vector3i(0, 0, -1))
	st.cutaway_y = 40
