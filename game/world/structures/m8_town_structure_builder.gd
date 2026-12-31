class_name M8TownStructureBuilder
extends RefCounted
## M8 Pack A — Town, Rural & Commerce Structures Builder (all 23 Pack A structure types)
## Native in `game/` on canonical DataRoot, RealmRng, M4BiomeData, M4Ops, M4StructureBuilder,
## M5Ops, M8TownOps, Masonry, VoxelPalette, and realm_voxel DLL.
##
## Exact 23 M8 Pack A structure types (data/structures/_index.json):
##   Rural & Homestead (11):
##     longhouse, stabbur, corn_kiln, windmill, shepherd_hut, hunting_lodge,
##     wayside_inn, beacon, kiln_works, posting_house, herder_camp
##   Urban Civic (7):
##     townhouse_row, merchant_house, tenement, noble_mansion, watch_house, bathhouse, almshouse
##   Infrastructure (1):
##     cistern
##   Commerce (4):
##     market_hall, exchange, inn, caravanserai
##
## SiteDescriptor-compatible contract (matches M4StructureBuilder & M5StructureBuilder):
##   plan_for(b: Dictionary, ctx: Dictionary = {}) -> Dictionary
##   build(plan: Dictionary, world: VoxelVolume, origin: Vector3i) -> Dictionary
##   build_type(type_id: Variant, spec: Dictionary, world: VoxelVolume, pal: VoxelPalette = null, seed_val: int = 101) -> Dictionary

const ALL_TYPES: Array[StringName] = [
	&"longhouse",
	&"stabbur",
	&"corn_kiln",
	&"windmill",
	&"shepherd_hut",
	&"hunting_lodge",
	&"wayside_inn",
	&"beacon",
	&"kiln_works",
	&"posting_house",
	&"herder_camp",
	&"townhouse_row",
	&"merchant_house",
	&"tenement",
	&"noble_mansion",
	&"watch_house",
	&"bathhouse",
	&"almshouse",
	&"cistern",
	&"market_hall",
	&"exchange",
	&"inn",
	&"caravanserai",
]

const RURAL_TYPES: Array[StringName] = [
	&"longhouse",
	&"stabbur",
	&"corn_kiln",
	&"windmill",
	&"shepherd_hut",
	&"hunting_lodge",
	&"wayside_inn",
	&"beacon",
	&"kiln_works",
	&"posting_house",
	&"herder_camp",
]

const URBAN_CIVIC_TYPES: Array[StringName] = [
	&"townhouse_row",
	&"merchant_house",
	&"tenement",
	&"noble_mansion",
	&"watch_house",
	&"bathhouse",
	&"almshouse",
]

const INFRASTRUCTURE_TYPES: Array[StringName] = [
	&"cistern",
]

const COMMERCE_TYPES: Array[StringName] = [
	&"market_hall",
	&"exchange",
	&"inn",
	&"caravanserai",
]

const TYPE_ALIASES := {
	&"post_mill": &"windmill",
	&"tower_mill": &"windmill",
	&"bothy": &"shepherd_hut",
	&"coaching_inn": &"wayside_inn",
	&"signal_beacon": &"beacon",
	&"brickworks": &"kiln_works",
	&"relay_stable": &"posting_house",
	&"yurt_camp": &"herder_camp",
	&"townhouse": &"townhouse_row",
	&"burgher_house": &"merchant_house",
	&"bunkhouse": &"tenement",
	&"mansion": &"noble_mansion",
	&"watchhouse": &"watch_house",
	&"baths": &"bathhouse",
	&"hospice": &"almshouse",
	&"water_cistern": &"cistern",
	&"bank": &"exchange",
	&"hostel": &"inn",
	&"khan": &"caravanserai",
}

## Extended M8 biomes mapped onto canonical M4BiomeData palettes (< 225/255 entries, shared-volume safe!).
const EXTENDED_M8_BIOMES: Array[StringName] = [
	&"chalk_downs",
	&"highland_moor",
	&"coastal_cliffs",
	&"fen",
	&"alpine",
	&"desert_dunes",
]

## Canonical (+Z south-facing) per-type lot dimensions (x, height, z) in voxels (1/16 m).
## Every voxel written stays strictly inside.
const LOT_SIZES := {
	&"longhouse":      Vector3i(156, 120, 108),
	&"stabbur":        Vector3i(116, 160, 112),
	&"corn_kiln":      Vector3i(124, 128, 108),
	&"windmill":       Vector3i(132, 188, 132),
	&"shepherd_hut":   Vector3i(120, 108, 112),
	&"hunting_lodge":  Vector3i(144, 168, 124),
	&"wayside_inn":    Vector3i(148, 168, 128),
	&"beacon":         Vector3i(116, 164, 116),
	&"kiln_works":     Vector3i(132, 128, 116),
	&"posting_house":  Vector3i(148, 160, 132),
	&"herder_camp":    Vector3i(124, 112, 120),
	&"townhouse_row":  Vector3i(140, 172, 116),
	&"merchant_house": Vector3i(136, 172, 124),
	&"tenement":       Vector3i(136, 164, 120),
	&"noble_mansion":  Vector3i(156, 172, 140),
	&"watch_house":    Vector3i(124, 172, 116),
	&"bathhouse":      Vector3i(136, 148, 124),
	&"almshouse":      Vector3i(144, 164, 120),
	&"cistern":        Vector3i(128, 136, 128),
	&"market_hall":    Vector3i(152, 176, 128),
	&"exchange":       Vector3i(148, 172, 132),
	&"inn":            Vector3i(148, 168, 132),
	&"caravanserai":   Vector3i(164, 164, 152),
}

const GROUND_PAD_DEPTH := 12
const STAIR_WIDTH := 17
const STAIR_RISER := 4
const STAIR_GOING := 5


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
	return &"market_hall"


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


static func _group_for(stype: StringName) -> StringName:
	if stype in RURAL_TYPES:
		return &"rural"
	if stype in URBAN_CIVIC_TYPES:
		return &"urban_civic"
	if stype in INFRASTRUCTURE_TYPES:
		return &"infrastructure"
	return &"commerce"


static func _role_for(stype: StringName) -> StringName:
	match stype:
		&"longhouse", &"shepherd_hut", &"herder_camp", &"townhouse_row", &"merchant_house", &"tenement", &"noble_mansion":
			return &"dwelling"
		&"stabbur", &"corn_kiln": return &"granary"
		&"windmill": return &"mill"
		&"hunting_lodge": return &"hall"
		&"wayside_inn", &"inn", &"caravanserai": return &"tavern"
		&"beacon": return &"tower"
		&"kiln_works": return &"workshop"
		&"posting_house": return &"stable"
		&"watch_house": return &"barracks"
		&"bathhouse": return &"bath"
		&"almshouse": return &"hospice"
		&"cistern": return &"well"
		&"market_hall": return &"market"
		&"exchange": return &"bank"
		_: return &"dwelling"


static func _default_variant(stype: StringName, biome: StringName) -> StringName:
	match stype:
		&"windmill":
			return &"drainage_mill" if biome in [&"lakeland", &"fen"] else &"tower_mill"
		&"longhouse":
			return &"blackhouse" if biome in [&"pine_upland", &"highland_moor"] else &"mead_longhouse"
		&"bathhouse":
			return &"timber_sauna" if biome == &"pine_upland" else &"domed_baths"
		&"caravanserai":
			return &"desert_khan" if biome == &"desert_dunes" else &"trade_khan"
		&"herder_camp":
			return &"hide_camp" if biome in [&"pine_upland", &"deepwood"] else &"felt_yurt"
		&"cistern":
			return &"cavern_cistern" if biome == &"underdeep" else &"vaulted_cistern"
	return &"standard"


## Resolves canonical M4BiomeData.profile(...) for all 6 M4 biomes AND cleanly adapts
## extended M8 biomes (chalk_downs, highland_moor, coastal_cliffs, fen, alpine, desert_dunes)
## without bloating palette IDs past 225/255!
static func m8_profile(biome: StringName, culture: Variant = &"", data_dir := "") -> Dictionary:
	if biome in M4BiomeData.M4_BIOMES:
		return M4BiomeData.profile(biome, culture, data_dir)
	var base_biome := &"temperate_meadow"
	match biome:
		&"highland_moor", &"alpine": base_biome = &"pine_upland"
		&"fen": base_biome = &"lakeland"
		&"coastal_cliffs", &"chalk_downs", &"desert_dunes": base_biome = &"temperate_meadow"
		_: return M4BiomeData.profile(&"temperate_meadow", culture, data_dir)
	var prof := M4BiomeData.profile(base_biome, culture, data_dir)
	prof.biome = biome
	var mats: Dictionary = prof.materials
	match biome:
		&"chalk_downs":
			prof.masonry = &"flint"
			mats.plinth = &"flint"
			mats.stone = &"flint"
			mats.plaster = &"whitewash"
			mats.roof = &"straw"
			mats.thatch = &"straw"
			prof.roof_style = &"thatch"
		&"highland_moor":
			prof.masonry = &"rubble"
			mats.plinth = &"cobble"
			mats.stone = &"cobble"
			mats.roof = &"turf"
			mats.thatch = &"turf"
			prof.roof_style = &"turf"
			mats.timber = &"goak"
		&"coastal_cliffs":
			prof.masonry = &"ashlar"
			mats.plinth = &"ashlar"
			mats.stone = &"ashlar"
			mats.roof = &"slate"
			mats.thatch = &"slate"
			mats.ridge = &"sridge"
			prof.roof_style = &"slate"
			mats.timber = &"goak"
		&"fen":
			prof.masonry = &"brick"
			mats.plinth = &"brick"
			mats.timber = &"doak"
			mats.roof = &"reedthatch"
			mats.thatch = &"reedthatch"
			prof.roof_style = &"thatch"
		&"alpine":
			prof.masonry = &"ashlar"
			mats.plinth = &"granite"
			mats.stone = &"granite"
			mats.roof = &"slate"
			mats.thatch = &"slate"
			mats.ridge = &"sridge"
			prof.roof_style = &"slate"
		&"desert_dunes":
			prof.masonry = &"ashlar"
			mats.ground = &"sand"
			mats.sub = &"sand"
			mats.path = &"sand"
			mats.plaster = &"ochre"
			mats.plinth = &"ochre"
			mats.stone = &"ochre"
			mats.roof = &"tile"
			mats.thatch = &"tile"
			mats.ridge = &"tile"
			prof.roof_style = &"tile"
	return prof


## Pure deterministic planner compatible with Chronicle SiteDescriptor building entries.
static func plan_for(b: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var raw_t: Variant = b.get("type", b.get("role", &"market_hall"))
	var requested_type := StringName(str(raw_t).strip_edges().to_lower())
	var stype := canonical_type(raw_t)
	var raw_biome: Variant = ctx.get("biome", b.get("biome", &"temperate_meadow"))
	var biome := StringName(str(raw_biome).strip_edges().to_lower()) if typeof(raw_biome) != TYPE_NIL else &"temperate_meadow"
	if not (biome in M4BiomeData.M4_BIOMES) and not (biome in EXTENDED_M8_BIOMES):
		biome = &"temperate_meadow"

	var raw_culture: Variant = ctx.get("culture", b.get("culture", b.get("style_culture", null)))
	var raw_cmap: Variant = ctx.get("culture_map", {})
	var cmap: Dictionary = raw_cmap if raw_cmap is Dictionary else {}
	var base_b: StringName = biome if (biome in M4BiomeData.M4_BIOMES) else &"temperate_meadow"
	var culture_ovr := M4BiomeData.resolve_culture_id(raw_culture, base_b, cmap)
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
	var facing := _quantize_facing(b.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))

	var canon_lot: Vector3i = LOT_SIZES.get(stype, Vector3i(136, 160, 124))
	var rotated_default := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var custom_lot: Variant = b.get("lot_size", ctx.get("lot_size", null))
	var lot_sz: Vector3i = _resolve_lot_size(custom_lot, rotated_default)
	var raw_role: Variant = b.get("role", _role_for(stype))
	var role_sn := StringName(str(raw_role).strip_edges().to_lower()) if typeof(raw_role) != TYPE_NIL else _role_for(stype)
	if role_sn == &"":
		role_sn = _role_for(stype)
	var raw_prices: Variant = ctx.get("prices", b.get("prices", {}))
	var prices: Dictionary = (raw_prices as Dictionary).duplicate(true) if raw_prices is Dictionary else {}

	return {
		version = 2,
		id = b_id,
		type = stype,
		requested_type = requested_type,
		group = _group_for(stype),
		role = role_sn,
		biome = biome,
		culture = prof.culture,
		variant = variant,
		seed = b_seed,
		facing = facing,
		wealth = wealth,
		condition = condition,
		lot_size = lot_sz,
		canon_lot_size = canon_lot,
		ground_pad_depth = GROUND_PAD_DEPTH,
		prices = prices,
		data_dir = data_dir,
		meta = {
			chronicle_lot = b.get("lot", []) if (b.get("lot", null) is Array) else [],
			storeys = _safe_int(b.get("storeys", 0), 0),
			flags = b.get("flags", []) if (b.get("flags", null) is Array) else [],
		},
	}


## Convenience entry matching `(type_id, spec, vol, pal, seed)` calling style.
static func build_type(type_id: Variant, spec: Dictionary, world: VoxelVolume, _pal: VoxelPalette = null,
		seed_val: int = 101, origin: Vector3i = Vector3i(16, 16, 16)) -> Dictionary:
	var b := spec.duplicate(true)
	b["type"] = type_id
	if not b.has("seed"):
		b["seed"] = seed_val
	var ctx := {}
	if b.has("biome"):
		ctx["biome"] = b["biome"]
	if b.has("culture"):
		ctx["culture"] = b["culture"]
	var plan := plan_for(b, ctx)
	return build(plan, world, origin)


## Builds the planned M8 Pack A structure into `world` anchored at `origin`
## (lot NW corner, origin.y = ground air level).
static func build(plan: Dictionary, world: VoxelVolume, origin: Vector3i) -> Dictionary:
	if not is_instance_valid(world):
		return {}
	var vsz := world.get_size()
	if vsz.x <= 0 or vsz.y <= 0 or vsz.z <= 0:
		return {}
	var norm_plan: Dictionary = plan
	if not plan.has("version") or not plan.has("seed") or not plan.has("variant") or not plan.has("group"):
		norm_plan = plan_for(plan, {})
	var stype := canonical_type(norm_plan.get("type", &"market_hall"))
	var raw_biome: Variant = norm_plan.get("biome", &"temperate_meadow")
	var biome := StringName(str(raw_biome).strip_edges().to_lower()) if typeof(raw_biome) != TYPE_NIL else &"temperate_meadow"
	if not (biome in M4BiomeData.M4_BIOMES) and not (biome in EXTENDED_M8_BIOMES):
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
	var canon_lot: Vector3i = LOT_SIZES.get(stype, Vector3i(136, 160, 124))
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
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_build(stype: StringName, st: _BuildState) -> void:
	match stype:
		&"longhouse":      _build_longhouse(st)
		&"stabbur":        _build_stabbur(st)
		&"corn_kiln":      _build_corn_kiln(st)
		&"windmill":       _build_windmill(st)
		&"shepherd_hut":   _build_shepherd_hut(st)
		&"hunting_lodge":  _build_hunting_lodge(st)
		&"wayside_inn":    _build_wayside_inn(st)
		&"beacon":         _build_beacon(st)
		&"kiln_works":     _build_kiln_works(st)
		&"posting_house":  _build_posting_house(st)
		&"herder_camp":    _build_herder_camp(st)
		&"townhouse_row":  _build_townhouse_row(st)
		&"merchant_house": _build_merchant_house(st)
		&"tenement":       _build_tenement(st)
		&"noble_mansion":  _build_noble_mansion(st)
		&"watch_house":    _build_watch_house(st)
		&"bathhouse":      _build_bathhouse(st)
		&"almshouse":      _build_almshouse(st)
		&"cistern":        _build_cistern(st)
		&"market_hall":    _build_market_hall(st)
		&"exchange":       _build_exchange(st)
		&"inn":            _build_inn(st)
		&"caravanserai":   _build_caravanserai(st)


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
			if str(mats.thatch) in ["straw", "reedthatch"] and pal.groups.has(&"tile"):
				mats.thatch = &"tile"
				mats.roof = &"tile"
				mats.ridge = &"tile"
				prof.roof_style = &"tile"
	elif wealth == &"poor":
		if not bool(prof.is_underground):
			if str(mats.plinth) == "ashlar" and pal.groups.has(&"cobble"):
				mats.plinth = &"cobble"
				mats.stone = &"cobble"
			if str(mats.door) in ["rpaint", "dpaint"]:
				mats.door = &"wood"
			if str(mats.plaster) == "whitewash":
				mats.plaster = &"plast"
			if str(mats.roof) in ["tile", "slate"] and pal.groups.has(&"straw"):
				mats.roof = &"straw"
				mats.thatch = &"straw"
				mats.ridge = &"ridge"
				prof.roof_style = &"thatch"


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
		if st.in_lot(p) and st.vol.get_voxel(p.x, p.y, p.z) != 0 and st.vol.get_voxel(p.x, p.y + 1, p.z) == 0:
			st.put_w(p, st.pal.pick(moss_g if k % 2 == 0 else sub_g, p.x, p.y, p.z))


static func _seed_approach_pebbles(st: _BuildState) -> void:
	var s: int = _safe_int(st.plan.get("seed", 101), 101)
	var pg: StringName = st.mats.cobble
	for k in 16:
		var lx := 3 + posmod(int(VoxelVolume.hash3(s, k * 17 + 3, 19) * 997.0), st.lot.x - 6)
		var lz := st.lot.z - 2 - posmod(int(VoxelVolume.hash3(s, k * 29 + 7, 31) * 97.0), 4)
		var p := st.wp(lx, -1, lz)
		if st.in_lot(p) and st.vol.get_voxel(p.x, p.y, p.z) != 0:
			st.put_w(p, st.pal.pick(pg, p.x, p.y, p.z))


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

	var y_end := mini(canon_lot.y, dest_lot.y)
	var dlx := dest_lot.x
	var dlz := dest_lot.z
	var clx := canon_lot.x
	var clz := canon_lot.z
	var clx1 := clx - 1
	var clz1 := clz - 1
	var dsx := dsz.x
	var dszz := dsz.z
	var ox := d_origin.x
	var oz := d_origin.z
	var sox := s_origin.x
	var soz := s_origin.z
	var mode := 0
	if facing == Vector3i(1, 0, 0):
		mode = 1
	elif facing == Vector3i(0, 0, -1):
		mode = 2
	elif facing == Vector3i(-1, 0, 0):
		mode = 3

	for ly in range(-GROUND_PAD_DEPTH, y_end):
		var sy := s_origin.y + ly
		var dy := d_origin.y + ly
		if sy < 0 or sy >= ssz.y or dy < 0 or dy >= dsz.y:
			continue
		var sy_base := sy * sszz
		for lz in range(0, clz):
			var row_s := ssx * (soz + lz + sy_base) + sox
			if mode == 1:
				var rlx := lz
				if rlx >= dlx:
					continue
				var wx := ox + rlx
				if wx < 0 or wx >= dsx:
					continue
				for lx in range(0, clx):
					var id := sdata[row_s + lx]
					if id == 0:
						continue
					var rlz := clx1 - lx
					if rlz < 0 or rlz >= dlz:
						continue
					var wz := oz + rlz
					if wz >= 0 and wz < dszz:
						dst.set_voxel(wx, dy, wz, id)
			elif mode == 2:
				var rlz := clz1 - lz
				if rlz < 0 or rlz >= dlz:
					continue
				var wz := oz + rlz
				if wz < 0 or wz >= dszz:
					continue
				for lx in range(0, clx):
					var id := sdata[row_s + lx]
					if id == 0:
						continue
					var rlx := clx1 - lx
					if rlx < 0 or rlx >= dlx:
						continue
					var wx := ox + rlx
					if wx >= 0 and wx < dsx:
						dst.set_voxel(wx, dy, wz, id)
			elif mode == 3:
				var rlx := clz1 - lz
				if rlx < 0 or rlx >= dlx:
					continue
				var wx := ox + rlx
				if wx < 0 or wx >= dsx:
					continue
				for lx in range(0, clx):
					var id := sdata[row_s + lx]
					if id == 0:
						continue
					var rlz := lx
					if rlz >= dlz:
						continue
					var wz := oz + rlz
					if wz >= 0 and wz < dszz:
						dst.set_voxel(wx, dy, wz, id)
			else:
				var wz := oz + lz
				if lz >= dlz or wz < 0 or wz >= dszz:
					continue
				var lx_lim := mini(clx, dlx)
				for lx in range(0, lx_lim):
					var id := sdata[row_s + lx]
					if id == 0:
						continue
					var wx := ox + lx
					if wx >= 0 and wx < dsx:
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
		group = String(res.group),
		biome = String(res.biome),
		culture = String(res.culture),
		variant = String(res.variant),
		door = [res.door_world_pos.x, res.door_world_pos.y, res.door_world_pos.z],
		facing = [res.door_facing.x, res.door_facing.y, res.door_facing.z],
		floors = (res.floors as Array).map(func(f: Dictionary) -> Array: return [String(f.id), f.y, f.rect.position.x, f.rect.position.y, f.rect.size.x, f.rect.size.y]),
		stairs = (res.stair_links as Array).map(func(s: Dictionary) -> Array: return [String(s.from_floor), String(s.to_floor), s.foot.x, s.foot.y, s.foot.z, s.top.x, s.top.y, s.top.z, s.width]),
		slots = slots_canon,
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
		bar = [],
		shop = [],
		price_board = [],
		shrine = [],
		hall = [],
		bath = [],
		stable = [],
		vault = [],
	}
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
		host.pieces = pl.get("pieces")
		kit = M4StructureBuilder._M4Kit.new(host)
		door_world_pos = o + Vector3i(ls.x / 2, 0, ls.z - 6)

	func wp(lx: int, ly: int, lz: int) -> Vector3i:
		return origin + Vector3i(lx, ly, lz)

	func in_lot(p: Vector3i) -> bool:
		return p.x >= origin.x and p.x < origin.x + lot.x \
			and p.z >= origin.z and p.z < origin.z + lot.z \
			and p.y >= origin.y - GROUND_PAD_DEPTH and p.y < origin.y + lot.y

	func put_w(p: Vector3i, id: int) -> void:
		if not in_lot(p):
			return
		var sz := vol.get_size()
		if p.x < 0 or p.y < 0 or p.z < 0 or p.x >= sz.x or p.y >= sz.y or p.z >= sz.z:
			return
		if is_instance_valid(host.pieces):
			host.pieces.note(p, vol.get_voxel(p.x, p.y, p.z), id)
		vol.set_voxel(p.x, p.y, p.z, id)

	func put_g(lx: int, ly: int, lz: int, group: StringName, idx := -1) -> void:
		var g: StringName = group if pal.groups.has(group) else mats.get(group, &"stone")
		if not pal.groups.has(g):
			g = &"stone"
		var p := wp(lx, ly, lz)
		var arr: Array = pal.groups[g]
		var id: int = arr[clampi(idx, 0, arr.size() - 1)] if idx >= 0 else pal.pick(g, p.x, p.y, p.z)
		put_w(p, id)

	func clear_box(a: Vector3i, b: Vector3i) -> void:
		var sz := vol.get_size()
		var x0 := clampi(origin.x + mini(a.x, b.x), maxi(0, origin.x), mini(sz.x - 1, origin.x + lot.x - 1))
		var x1 := clampi(origin.x + maxi(a.x, b.x), maxi(0, origin.x), mini(sz.x - 1, origin.x + lot.x - 1))
		var y0 := clampi(origin.y + mini(a.y, b.y), maxi(0, origin.y - GROUND_PAD_DEPTH), mini(sz.y - 1, origin.y + lot.y - 1))
		var y1 := clampi(origin.y + maxi(a.y, b.y), maxi(0, origin.y - GROUND_PAD_DEPTH), mini(sz.y - 1, origin.y + lot.y - 1))
		var z0 := clampi(origin.z + mini(a.z, b.z), maxi(0, origin.z), mini(sz.z - 1, origin.z + lot.z - 1))
		var z1 := clampi(origin.z + maxi(a.z, b.z), maxi(0, origin.z), mini(sz.z - 1, origin.z + lot.z - 1))
		if x0 <= x1 and y0 <= y1 and z0 <= z1:
			vol.fill_box(Vector3i(x0, y0, z0), Vector3i(x1, y1, z1), 0)

	func fill_box_g(a: Vector3i, b: Vector3i, group: StringName, idx := -1) -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					put_g(x, y, z, group, idx)

	func fill_stone_box(a: Vector3i, b: Vector3i, group := &"") -> void:
		var g: StringName = group if group != &"" else mats.stone
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					var p := wp(x, y, z)
					var id: int
					if str(prof.masonry) == "rubble":
						id = Masonry.rubble(pal, p.x, p.y, p.z, g)
					elif str(prof.masonry) == "flint" and str(g) == "flint":
						id = Masonry.flint(pal, p.x, p.y, p.z, g)
					elif (str(prof.masonry) == "brick" or str(g) == "brick") and pal.groups.has(&"mortar") and pal.groups.has(&"brick") and str(g) == "brick":
						id = Masonry.brick(pal, p.x, p.y, p.z, g)
					elif pal.groups.has(&"mortar"):
						id = Masonry.ashlar(pal, p.x, p.y, p.z, g)
					else:
						id = pal.pick(g, p.x, p.y, p.z)
					put_w(p, id)

	func fill_timber_box(a: Vector3i, b: Vector3i, vertical: bool, group := &"") -> void:
		var g: StringName = group if group != &"" else mats.timber
		if not pal.groups.has(g):
			g = &"oak"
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
		var g_sub: StringName = sub_g if pal.groups.has(sub_g) else &"stone"
		var sub_id: int = pal.groups[g_sub][0]
		var sz := vol.get_size()
		var fx0 := clampi(origin.x, 0, sz.x - 1)
		var fx1 := clampi(origin.x + lot.x - 1, 0, sz.x - 1)
		var fy0 := clampi(origin.y - GROUND_PAD_DEPTH, 0, sz.y - 1)
		var fy1 := clampi(origin.y - 2, 0, sz.y - 1)
		var fz0 := clampi(origin.z, 0, sz.z - 1)
		var fz1 := clampi(origin.z + lot.z - 1, 0, sz.z - 1)
		if fx0 <= fx1 and fy0 <= fy1 and fz0 <= fz1:
			vol.fill_box(Vector3i(fx0, fy0, fz0), Vector3i(fx1, fy1, fz1), sub_id)
		var top_y := origin.y - 1
		if top_y >= 0 and top_y < sz.y:
			for lz in range(0, lot.z):
				var wz := origin.z + lz
				if wz < 0 or wz >= sz.z:
					continue
				for lx in range(0, lot.x):
					var wx := origin.x + lx
					if wx >= 0 and wx < sz.x:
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

	func place_op(op_name: StringName, local_pos: Vector3i, opts: Dictionary = {}) -> Dictionary:
		var o := opts.duplicate(true)
		if not o.has("materials"):
			o["materials"] = mats
		if not o.has("seed"):
			o["seed"] = int(plan.seed) + ops_placed.size() * 97
		var res := M8TownOps.place(op_name, vol, pal, wp(local_pos.x, local_pos.y, local_pos.z), o)
		ops_placed.append(res)
		_absorb_op_lights(res)
		return res

	func place_m4_op(op_name: StringName, local_pos: Vector3i, opts: Dictionary = {}) -> Dictionary:
		var o := opts.duplicate(true)
		if not o.has("materials"):
			o["materials"] = mats
		if not o.has("seed"):
			o["seed"] = int(plan.seed) + ops_placed.size() * 97
		var res := M4Ops.place(op_name, vol, pal, wp(local_pos.x, local_pos.y, local_pos.z), o)
		ops_placed.append(res)
		_absorb_op_lights(res)
		return res

	func place_m5_op(op_name: StringName, local_pos: Vector3i, opts: Dictionary = {}) -> Dictionary:
		var o := opts.duplicate(true)
		if not o.has("materials"):
			o["materials"] = mats
		if not o.has("seed"):
			o["seed"] = int(plan.seed) + ops_placed.size() * 97
		var res := M5Ops.place(op_name, vol, pal, wp(local_pos.x, local_pos.y, local_pos.z), o)
		ops_placed.append(res)
		_absorb_op_lights(res)
		return res

	func _absorb_op_lights(res: Dictionary) -> void:
		if res.has("anchors"):
			var a: Dictionary = res.anchors
			if a.has(&"light"):
				var lt: Dictionary = a[&"light"]
				add_light(Vector3(lt.pos), lt.kind, 1.7, 6.5)
			elif a.has(&"lamp"):
				add_light(Vector3(a[&"lamp"]), &"COLD" if prof.is_underground else &"LAMP", 1.2, 5.0)
			elif a.has(&"hearth"):
				add_light(Vector3(a[&"hearth"]), &"FIRE", 1.5, 5.5)

	func make_cottage_plan(bays_x: int, bays_z: int, storeys: float, facade: Dictionary, opts: Dictionary = {}) -> BuildingPlan:
		var bp := BuildingPlan.new()
		bp.type = plan.type
		bp.seed = int(plan.seed)
		bp.culture = prof.culture
		bp.kit = pal._kit
		bp.v2 = true
		bp.bay = 16
		bp.bays_x = bays_x
		bp.bays_z = bays_z
		bp.plate = int(opts.get("plate", 44 if storeys > 1.0 else 46))
		bp.plinth_top = int(opts.get("plinth_top", 6))
		bp.eave = int(opts.get("eave", mini(int(prof.proportions.eave), 6)))
		bp.verge = int(opts.get("verge", mini(int(prof.proportions.verge), 5)))
		var max_pitch := 1.05 if storeys > 1.0 else 1.20
		bp.pitch = minf(float(opts.get("pitch", prof.proportions.pitch)), max_pitch)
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
		bp.entrance = opts.get("entrance", {steps = true, steps_depth = 10, lamp = true, lamp_side = 1})
		bp.porch = opts.get("porch", {})
		bp.wing = opts.get("wing", {})
		bp.lean_to = opts.get("lean_to", {})
		bp.dormers = opts.get("dormers", [])
		if storeys > 1.0:
			var up_h: int = int(opts.get("upper_h", 38))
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

	func build_cottage_shell(bp: BuildingPlan, local_origin: Vector3i, wall_mode_ovr := &"", stilt_found := false) -> M4StructureBuilder._M4CottageShell:
		var cb := M4StructureBuilder._M4CottageShell.new(vol, pal, bp, wp(local_origin.x, local_origin.y, local_origin.z))
		cb.auto_interior = false
		cb.wall_infill_mode = wall_mode_ovr if wall_mode_ovr != &"" else prof.wall_mode
		cb.stilt_foundation = stilt_found
		cb.window_slit_mode = str(prof.window_style) == "slit"
		cb.build()
		if cb.anchors.has(&"lamp") and cb.anchors[&"lamp"] is Vector3i:
			add_light(Vector3(cb.anchors[&"lamp"]), &"COLD" if prof.is_underground else &"LAMP", 1.1, 4.5)
		return cb

	func finalize() -> Dictionary:
		for lp: Variant in host.anchors.get(&"lamps", []):
			if lp is Vector3:
				add_light(lp, &"COLD" if prof.is_underground else &"LAMP", 1.1, 5.0)
		for cp: Variant in host.anchors.get(&"candles", []):
			if cp is Vector3:
				add_light(cp, &"LAMP", 0.55, 3.0)
		var fp := Rect2i(origin.x, origin.z, lot.x, lot.z)
		var bnd := AABB(Vector3(origin.x, origin.y - GROUND_PAD_DEPTH, origin.z), Vector3(lot.x, lot.y + GROUND_PAD_DEPTH, lot.z))
		var res := {
			type = plan.type,
			group = plan.group,
			role = plan.role,
			biome = plan.biome,
			culture = prof.culture,
			variant = plan.variant,
			seed = int(plan.seed),
			wealth = plan.wealth,
			condition = int(plan.condition),
			door_world_pos = door_world_pos,
			door_facing = door_facing,
			floors = floors,
			stair_links = stair_links,
			room_slots = room_slots,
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
		res["hash"] = M8TownStructureBuilder._compute_world_hash(vol, origin, lot, res)
		return res


# ===================================================================== shared architectural helpers

## Builds a guaranteed 17-wide straight stair (SCALE.md S1-S7) running along +X (dir = +1) or -X (dir = -1)
## between world elevations `g_y` -> `u_y`.
static func _build_straight_stair(st: _BuildState, g_y: int, u_y: int, foot_x: int, z_lo: int, width: int,
		dir_x: int, wall_x0: int, wall_x1: int, wall_z0: int, wall_z1: int,
		from_floor := &"ground", to_floor := &"upper", going := STAIR_GOING,
		cut_deck := true, upper_balustrade := true) -> Dictionary:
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
	var timber_g: StringName = st.mats.timber
	var plank_g: StringName = st.mats.plank

	var cut_x0 := maxi(mini(x_lo, foot_x - dir_x * 4), wall_x0 + 1)
	var cut_x1 := mini(maxi(x_hi, foot_x - dir_x * 4), wall_x1 - 1)
	if cut_deck:
		for y in range(u_y - 3, u_y + 36):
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
					st.put_w(p, st.pal.pick(grp, p.x, p.y, p.z) if is_top else st.pal.groups[grp][0 if is_side else 1])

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
				st.put_w(Vector3i(x, y, side_z), st.pal.groups[timber_g][0 if trim else 1])
			if is_post:
				for y in range(tread_y, rail_y + 1):
					st.put_w(Vector3i(x, y, side_z), st.pal.groups[timber_g][0])
			else:
				st.put_w(Vector3i(x, rail_y, side_z), st.pal.groups[timber_g][0])
				st.put_w(Vector3i(x, mid_y, side_z), st.pal.groups[plank_g][1])
				if prev_rail_y >= 0 and prev_rail_y != rail_y:
					for y in range(mini(prev_rail_y, rail_y), maxi(prev_rail_y, rail_y) + 1):
						st.put_w(Vector3i(x, y, side_z), st.pal.groups[timber_g][0])
				if prev_mid_y >= 0 and prev_mid_y != mid_y:
					for y in range(mini(prev_mid_y, mid_y), maxi(prev_mid_y, mid_y) + 1):
						st.put_w(Vector3i(x, y, side_z), st.pal.groups[plank_g][1])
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
					st.put_w(Vector3i(x, u_y + 7, side_z), st.pal.groups[plank_g][1])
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
					st.put_w(Vector3i(back_rail_x, u_y + 7, z), st.pal.groups[plank_g][1])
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


## Helper: stepped stone or timber entry steps along +Z (rise <= 4, going 5) climbing from 0 to `floor_y`.
static func _build_entry_steps(st: _BuildState, cx: int, wall_z: int, half_w: int, floor_y: int, mat_g := &"", as_timber := false) -> void:
	var g: StringName = mat_g if mat_g != &"" else (st.mats.timber if as_timber else st.mats.stone)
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
		if as_timber:
			st.fill_timber_box(Vector3i(cx - half_w, -1, z0), Vector3i(cx + half_w, sy - 1, z1), false, g)
		else:
			st.fill_stone_box(Vector3i(cx - half_w, -1, z0), Vector3i(cx + half_w, sy - 1, z1), g)


## Helper: carve arched masonry doorway in south (+Z) wall with clear opening >= (half_w*2+1) x clear_h.
static func _carve_arch_door(st: _BuildState, cx: int, base_y: int, z0: int, z1: int, half_w: int, clear_h: int, stone_g := &"") -> void:
	var sg: StringName = stone_g if stone_g != &"" else st.mats.stone
	st.clear_box(Vector3i(cx - half_w, base_y, z0 - 1), Vector3i(cx + half_w, base_y + clear_h - 1, z1 + 1))
	st.fill_stone_box(Vector3i(cx - half_w - 2, base_y, z0), Vector3i(cx - half_w - 1, base_y + clear_h + 2, z1 + 1), sg)
	st.fill_stone_box(Vector3i(cx + half_w + 1, base_y, z0), Vector3i(cx + half_w + 2, base_y + clear_h + 2, z1 + 1), sg)
	st.fill_stone_box(Vector3i(cx - half_w - 2, base_y + clear_h, z0), Vector3i(cx + half_w + 2, base_y + clear_h + 3, z1 + 1), sg)
	st.fill_box_g(Vector3i(cx - 1, base_y + clear_h + 1, z1 + 1), Vector3i(cx + 1, base_y + clear_h + 4, z1 + 2), sg, 3 if float(st.pal.groups[sg].size()) > 3 else 0)


## Helper: build a pitched gable roof over `[x0..x1] x [z0..z1]` with ridge along X (`ridge_x = true`) or Z.
## Automatically switches to a flat corbelled cavern deck in underdeep (`prof.is_underground`).
static func _build_pitched_roof(st: _BuildState, x0: int, x1: int, z0: int, z1: int, base_y: int,
		eave := 4, verge := 3, roof_g := &"", gable_g := &"", ridge_along_x := true) -> int:
	var rg: StringName = roof_g if roof_g != &"" else st.mats.roof
	var gg: StringName = gable_g if gable_g != &"" else st.mats.plaster
	var tg: StringName = st.mats.timber
	if st.prof.is_underground:
		st.fill_stone_box(Vector3i(x0 - 2, base_y, z0 - 2), Vector3i(x1 + 2, base_y + 2, z1 + 2), st.mats.stone)
		for lx in range(x0 - 2, x1 + 3):
			st.fill_stone_box(Vector3i(lx, base_y + 3, z0 - 2), Vector3i(lx, base_y + 4, z0 - 1), st.mats.stone)
			st.fill_stone_box(Vector3i(lx, base_y + 3, z1 + 1), Vector3i(lx, base_y + 4, z1 + 2), st.mats.stone)
		for lz in range(z0 - 2, z1 + 3):
			st.fill_stone_box(Vector3i(x0 - 2, base_y + 3, lz), Vector3i(x0 - 1, base_y + 4, lz), st.mats.stone)
			st.fill_stone_box(Vector3i(x1 + 1, base_y + 3, lz), Vector3i(x1 + 2, base_y + 4, lz), st.mats.stone)
		return base_y + 4

	var apex := base_y
	if ridge_along_x:
		var half_z := (z1 - z0) / 2 + eave
		for step in range(0, half_z + 1):
			var ry := base_y + step
			var rz0 := z0 - eave + step
			var rz1 := z1 + eave - step
			if rz0 > rz1:
				break
			apex = ry
			st.fill_box_g(Vector3i(x0 - verge, ry, rz0), Vector3i(x1 + verge, ry, mini(rz0 + 2, rz1)), rg, step % 2)
			st.fill_box_g(Vector3i(x0 - verge, ry, maxi(rz1 - 2, rz0)), Vector3i(x1 + verge, ry, rz1), rg, step % 2)
			if rz0 + 2 <= rz1 - 2:
				st.fill_box_g(Vector3i(x0, ry, rz0 + 2), Vector3i(x0 + 1, ry, rz1 - 2), gg, -1)
				st.fill_box_g(Vector3i(x1 - 1, ry, rz0 + 2), Vector3i(x1, ry, rz1 - 2), gg, -1)
		st.fill_timber_box(Vector3i(x0 - verge, apex + 1, (z0 + z1) / 2 - 1), Vector3i(x1 + verge, apex + 2, (z0 + z1) / 2 + 1), false, tg)
	else:
		var half_x := (x1 - x0) / 2 + eave
		for step in range(0, half_x + 1):
			var ry := base_y + step
			var rx0 := x0 - eave + step
			var rx1 := x1 + eave - step
			if rx0 > rx1:
				break
			apex = ry
			st.fill_box_g(Vector3i(rx0, ry, z0 - verge), Vector3i(mini(rx0 + 2, rx1), ry, z1 + verge), rg, step % 2)
			st.fill_box_g(Vector3i(maxi(rx1 - 2, rx0), ry, z0 - verge), Vector3i(rx1, ry, z1 + verge), rg, step % 2)
			if rx0 + 2 <= rx1 - 2:
				st.fill_box_g(Vector3i(rx0 + 2, ry, z0), Vector3i(rx1 - 2, ry, z0 + 1), gg, -1)
				st.fill_box_g(Vector3i(rx0 + 2, ry, z1 - 1), Vector3i(rx1 - 2, ry, z1), gg, -1)
		st.fill_timber_box(Vector3i((x0 + x1) / 2 - 1, apex + 1, z0 - verge), Vector3i((x0 + x1) / 2 + 1, apex + 2, z1 + verge), false, tg)
	return apex + 2


## Helper: solid grounded counter/bar (local coords).
static func _counter(st: _BuildState, lx: int, fy: int, lz: int, w: int, d: int, top_h := 12) -> void:
	st.host.open(&"_counter")
	var tg: StringName = st.mats.timber
	var pg: StringName = st.mats.plank
	for y in range(0, top_h):
		for dz in range(0, d):
			for dx in range(0, w):
				var top := y >= top_h - 2
				var wall := dx == 0 or dx == w - 1 or dz == 0 or dz == d - 1 or y == 0
				if top or wall:
					var grp := pg if (y == top_h - 1 and not (dx == 0 or dx == w - 1 or dz == 0 or dz == d - 1)) else tg
					st.put_g(lx + dx, fy + y, lz + dz, grp, -1)
	st.host.close()


## Helper: grounded rustic pallet cot / sleeping bunk (0 floaters).
static func _pallet_bed(st: _BuildState, lx: int, fy: int, lz: int, along_x := true, rich := false) -> void:
	st.host.open(&"_pallet_bed")
	var frame_g: StringName = st.mats.timber
	var mat_g: StringName = &"rug" if rich else &"quilt"
	var pil_g: StringName = &"linen"
	if along_x:
		st.fill_timber_box(Vector3i(lx, fy, lz), Vector3i(lx + 15, fy + 2, lz + 8), false, frame_g)
		st.fill_box_g(Vector3i(lx + 1, fy + 3, lz + 1), Vector3i(lx + 14, fy + 4, lz + 7), mat_g, 0 if rich else 1)
		st.fill_box_g(Vector3i(lx + 1, fy + 4, lz + 1), Vector3i(lx + 4, fy + 5, lz + 7), pil_g, 0)
		if rich:
			for px: int in [lx, lx + 15]:
				for pz: int in [lz, lz + 8]:
					st.fill_timber_box(Vector3i(px, fy, pz), Vector3i(px, fy + 16, pz), true, frame_g)
					st.put_g(px, fy + 17, pz, &"gold", 1)
	else:
		st.fill_timber_box(Vector3i(lx, fy, lz), Vector3i(lx + 8, fy + 2, lz + 15), false, frame_g)
		st.fill_box_g(Vector3i(lx + 1, fy + 3, lz + 1), Vector3i(lx + 7, fy + 4, lz + 14), mat_g, 0 if rich else 1)
		st.fill_box_g(Vector3i(lx + 1, fy + 4, lz + 1), Vector3i(lx + 7, fy + 5, lz + 4), pil_g, 0)
		if rich:
			for px: int in [lx, lx + 8]:
				for pz: int in [lz, lz + 15]:
					st.fill_timber_box(Vector3i(px, fy, pz), Vector3i(px, fy + 16, pz), true, frame_g)
					st.put_g(px, fy + 17, pz, &"gold", 1)
	st.host.close()


## Helper: grounded interior stone fireplace inglenook (local coords).
static func _interior_hearth(st: _BuildState, lx: int, fy: int, lz: int, facing: Vector3i, top_h := 34, half_w := 6) -> void:
	st.host.open(&"_interior_hearth")
	var sg: StringName = st.mats.hearth_stone
	var tg: StringName = st.mats.timber
	var r := Vector3i(facing.z, 0, -facing.x)
	var base := st.wp(lx, fy, lz)
	var at := func(u: int, y: int, d: int) -> Vector3i:
		st.host.close()
		return base + r * u + Vector3i(0, y, 0) + facing * d
	for y in range(-1, top_h):
		for d in range(0, 6):
			for u in range(-half_w, half_w + 1):
				var back := d <= 1
				var cheek := absi(u) >= half_w - 2 and d <= 5
				var hood := y >= 17 and d <= maxi(1, 5 - (y - 17) / 3)
				if y == -1 or (y < 17 and (back or cheek)) or hood:
					var p: Vector3i = at.call(u, y, d)
					var mantel := y >= 17 and y <= 18 and d == 5
					st.put_w(p, st.pal.groups[tg][0] if mantel else Masonry.ashlar(st.pal, p.x, p.y, p.z, sg))
				elif y >= 0 and y < 17:
					st.put_w(at.call(u, y, d), 0)
	for u in range(-half_w + 3, half_w - 2):
		for d in range(2, 5):
			var p: Vector3i = at.call(u, 0, d)
			var h := VoxelVolume.hash3(p.x, p.y, p.z)
			st.put_w(p, st.pal.groups[&"wood"][0] if d == 3 else st.pal.groups[&"char"][0])
			if absi(u) <= half_w - 3 and d == 3 and h > 0.3:
				st.put_w(at.call(u, 1, d), st.pal.groups[&"ember"][0 if h > 0.6 else 1])
	st.add_light(Vector3(at.call(0, 6, 4)), &"FIRE", 1.7, 6.5)
	st.host.close()


## Helper: hanging warm lantern strictly >= 34 vox above floor_y (H4 compliant, 6-connected to ceiling).
static func _ceiling_lantern(st: _BuildState, lx: int, ceil_y: int, lz: int, floor_y: int) -> void:
	var bot_y := maxi(floor_y + 34, ceil_y - 8)
	if bot_y + 3 > ceil_y:
		return
	for y in range(bot_y + 3, ceil_y + 1):
		st.put_g(lx, y, lz, &"iron", 0)
	st.fill_box_g(Vector3i(lx - 1, bot_y, lz - 1), Vector3i(lx + 1, bot_y + 3, lz + 1), &"iron", 0)
	st.put_g(lx, bot_y + 1, lz, st.mats.lamp, 0)
	st.put_g(lx, bot_y + 2, lz, st.mats.lamp, 0)
	st.add_light(Vector3(st.wp(lx, bot_y + 1, lz)), &"COLD" if st.prof.is_underground else &"LAMP", 1.3, 6.0)


## Helper: matte non-swaying cloth heraldic banner mounted flush against a wall.
static func _wall_banner(st: _BuildState, lx: int, top_y: int, lz: int, half_w := 3, h := 14, trim_g := &"gold") -> void:
	st.fill_box_g(Vector3i(lx - half_w - 1, top_y, lz), Vector3i(lx + half_w + 1, top_y, lz), &"iron", 0)
	for dy in range(1, h + 1):
		var y := top_y - dy
		var w := half_w if dy < h - 2 else maxi(0, half_w - (dy - (h - 2)))
		for dx in range(-w, w + 1):
			var edge := absi(dx) == w or dy == h - 2
			st.put_g(lx + dx, y, lz, trim_g if edge else st.mats.ribbon, 1 if edge else 0)


## Helper: grounded stocked timber wall shelf.
static func _wall_shelf(st: _BuildState, lx: int, fy: int, lz: int, w: int, h := 24) -> void:
	st.host.open(&"_wall_shelf")
	var tg: StringName = st.mats.timber
	var pg: StringName = st.mats.plank
	for y in range(0, h):
		for dz in range(0, 5):
			for dx in range(0, w):
				var side := dx == 0 or dx == w - 1
				var back := dz == 0
				var shelf := y == 1 or y == 9 or y == 17 or y == h - 1
				if side or back or shelf:
					st.put_g(lx + dx, fy + y, lz + dz, tg if side else pg, 0 if (side or back) else 1)
	var items: Array[StringName] = [&"pot", &"book", &"cheese", &"bread", &"herb", &"potion"]
	for sy: int in [2, 10, 18]:
		if sy + 4 >= h:
			continue
		for dx in range(2, w - 3, 4):
			var ig: StringName = items[posmod(int(st.plan.seed) + dx + sy, items.size())]
			st.fill_box_g(Vector3i(lx + dx, fy + sy, lz + 1), Vector3i(lx + dx + 2, fy + sy + 3, lz + 3), ig, 0)
	st.host.close()


## Helper: woven floor rug (replaces floor surface voxels at fy - 1, zero obstacle!).
static func _floor_rug(st: _BuildState, lx: int, fy: int, lz: int, w: int, d: int, primary := 0) -> void:
	st.host.open(&"_floor_rug")
	var rg: Array = st.pal.groups[&"rug"]
	for dz in range(0, d):
		for dx in range(0, w):
			var edge := dx == 0 or dx == w - 1 or dz == 0 or dz == d - 1
			var pat := posmod(dx + dz, 4) == 0 and dx > 1 and dx < w - 2 and dz > 1 and dz < d - 2
			var idx := 2 if edge else (1 if pat else primary)
			st.put_w(st.wp(lx + dx, fy - 1, lz + dz), rg[idx % rg.size()])
	st.host.close()


## Helper: raised stone-bordered medicinal herb / flower bed (grounded, 6-connected).
static func _herb_bed(st: _BuildState, x0: int, z0: int, x1: int, z1: int) -> void:
	for lz in range(z0, z1 + 1):
		for lx in range(x0, x1 + 1):
			var rim := lx == x0 or lx == x1 or lz == z0 or lz == z1
			if rim:
				st.put_g(lx, -1, lz, st.mats.stone, 0)
				st.put_g(lx, 0, lz, st.mats.stone, 1)
				st.put_g(lx, 1, lz, st.mats.stone, 0)
			else:
				st.put_g(lx, -1, lz, &"soil", 0)
				st.put_g(lx, 0, lz, &"soil", 1)
				var h := VoxelVolume.hash3(lx + int(st.plan.seed), 5, lz)
				if h > 0.35:
					st.put_g(lx, 1, lz, st.mats.flower if h > 0.72 else &"herb", 0)


## Helper: clear recessed leaded/slit window in a stone/timber wall.
static func _wall_window(st: _BuildState, cx: int, y0: int, y1: int, z0: int, z1: int, along_x := true, stained := false) -> void:
	var pane_g: StringName = &"stained" if (stained and st.pal.groups.has(&"stained")) else st.mats.pane
	var is_slit: bool = str(st.prof.window_style) == "slit"
	var hw := 2 if is_slit else 4
	if along_x:
		st.clear_box(Vector3i(cx - hw, y0, z0), Vector3i(cx + hw, y1, z1))
		var mid_z := (z0 + z1) / 2
		for y in range(y0, y1 + 1):
			for lx in range(cx - hw, cx + hw + 1):
				if is_slit:
					if lx == cx:
						st.put_g(lx, y, mid_z, &"iron", 0)
				else:
					var mul := lx == cx or posmod(lx + y, 4) == 0
					st.put_g(lx, y, mid_z, &"lead" if mul else pane_g, posmod(lx + y, 4) if stained else 0)
		st.fill_timber_box(Vector3i(cx - hw - 1, y0 - 1, z0), Vector3i(cx + hw + 1, y0 - 1, z1 + 1), false)
	else:
		st.clear_box(Vector3i(z0, y0, cx - hw), Vector3i(z1, y1, cx + hw))
		var mid_x := (z0 + z1) / 2
		for y in range(y0, y1 + 1):
			for lz in range(cx - hw, cx + hw + 1):
				if is_slit:
					if lz == cx:
						st.put_g(mid_x, y, lz, &"iron", 0)
				else:
					var mul := lz == cx or posmod(lz + y, 4) == 0
					st.put_g(mid_x, y, lz, &"lead" if mul else pane_g, posmod(lz + y, 4) if stained else 0)
		st.fill_timber_box(Vector3i(z0 - 1, y0 - 1, cx - hw - 1), Vector3i(z1 + 1, y0 - 1, cx + hw + 1), false)


## Helper: wall-mounted exterior torch sconce at safe height >= 36 above ground.
static func _wall_torch(st: _BuildState, lx: int, ly: int, lz: int, out_z := 1) -> void:
	st.fill_box_g(Vector3i(lx, ly, lz), Vector3i(lx, ly + 2, lz + out_z), &"iron", 0)
	st.put_g(lx, ly + 3, lz + out_z, &"ember", 0)
	st.add_light(Vector3(st.wp(lx, ly + 4, lz + out_z * 2)), &"FIRE", 1.3, 5.5)


## Helper: grounded stone & timber fireplace chimney rising past roof apex on a gable end.
static func _exterior_chimney(st: _BuildState, cx: int, cz: int, top_y: int) -> void:
	var sg: StringName = st.mats.hearth_stone
	st.fill_stone_box(Vector3i(cx - 4, -2, cz - 4), Vector3i(cx + 4, 24, cz + 4), sg)
	st.fill_stone_box(Vector3i(cx - 3, 25, cz - 3), Vector3i(cx + 3, top_y - 2, cz + 3), sg)
	st.fill_stone_box(Vector3i(cx - 4, top_y - 1, cz - 4), Vector3i(cx + 4, top_y, cz + 4), sg)
	st.clear_box(Vector3i(cx - 1, top_y - 3, cz - 1), Vector3i(cx + 1, top_y, cz + 1))
	st.anchors[&"chimney"] = st.wp(cx, top_y + 1, cz)


# ===================================================================== 1. LONGHOUSE (Rural)

static func _build_longhouse(st: _BuildState) -> void:
	st.fill_ground_pad()
	var tim_g: StringName = st.mats.timber
	var pl_g: StringName = st.mats.plaster
	var st_g: StringName = st.mats.stone
	var fl_g: StringName = st.mats.floor
	var roof_g: StringName = st.mats.roof
	var x0 := 14
	var x1 := 142
	var z0 := 22
	var z1 := 74
	var g_y := 5
	var plate_y := 43  # clear headroom = 38 vox >= 32!
	var cx := (x0 + x1) / 2

	st.paint_path(cx - 10, z1 + 1, cx + 10, st.lot.z - 2)

	# Grounded low stone plinth & slightly bowed timber longhouse walls (authentic Nordic bow-wall silhouette!)
	for lx in range(x0, x1 + 1):
		var norm := (float(lx - cx) / float((x1 - x0) * 0.5))
		var bow := roundi((1.0 - norm * norm) * 4.0)
		var bz0 := z0 - bow
		var bz1 := z1 + bow
		st.fill_stone_box(Vector3i(lx, -6, bz0), Vector3i(lx, g_y - 1, bz1), st_g)
		st.fill_box_g(Vector3i(lx, g_y - 1, bz0 + 2), Vector3i(lx, g_y - 1, bz1 - 2), fl_g, -1)
		# North & south bowed walls
		var is_post := posmod(lx - x0, 16) <= 1 or lx <= x0 + 1 or lx >= x1 - 1
		for y in range(g_y, plate_y + 1):
			var wall_m: StringName = tim_g if (is_post or y <= g_y + 2 or y >= plate_y - 1) else pl_g
			st.put_g(lx, y, bz0, wall_m, 0 if is_post else -1)
			st.put_g(lx, y, bz0 + 1, wall_m, 1 if is_post else -1)
			st.put_g(lx, y, bz1 - 1, wall_m, 1 if is_post else -1)
			st.put_g(lx, y, bz1, wall_m, 0 if is_post else -1)
	# West & east end walls
	for side_x: int in [x0, x1 - 1]:
		st.fill_timber_box(Vector3i(side_x, g_y, z0), Vector3i(side_x + 1, plate_y, z1), true, tim_g)
		st.fill_box_g(Vector3i(side_x, g_y + 3, z0 + 2), Vector3i(side_x + 1, plate_y - 2, z1 - 2), pl_g, -1)

	# Steep turf/thatch/shingle longhouse roof with raised central smoke-vent louver along the ridge!
	var apex := _build_pitched_roof(st, x0, x1, z0 - 4, z1 + 4, plate_y + 1, 4, 4, roof_g, pl_g, true)
	if not bool(st.prof.is_underground):
		var mid_z := (z0 + z1) / 2
		for lx in range(cx - 18, cx + 19):
			var post := posmod(lx - (cx - 18), 9) <= 1
			for y in range(apex - 7, apex + 4):
				if post:
					st.put_g(lx, y, mid_z - 3, tim_g, 0)
					st.put_g(lx, y, mid_z + 3, tim_g, 0)
				if y == apex + 3:
					st.fill_box_g(Vector3i(lx, y, mid_z - 4), Vector3i(lx, y, mid_z + 4), roof_g, 0)
		st.fill_timber_box(Vector3i(cx - 19, apex + 4, mid_z - 1), Vector3i(cx + 19, apex + 4, mid_z + 1), false, tim_g)

	# South hooded entrance porch & wide doorway (cx=78, bowed south wall at z1+4 = 78 -> clear 15 x 34!)
	var door_z := z1 + 4
	_carve_arch_door(st, cx, g_y, door_z - 3, door_z, 7, 34, st_g)
	_build_entry_steps(st, cx, door_z, 9, g_y, st_g)
	# Flanking carved Nordic totem posts & drying rack outside!
	st.place_m4_op(&"carved_post", Vector3i(cx - 18, 0, door_z + 6), {facing = Vector3i(0, 0, 1), height = 34})
	st.place_m4_op(&"carved_post", Vector3i(cx + 18, 0, door_z + 6), {facing = Vector3i(0, 0, 1), height = 34})
	st.place_op(&"laundry_rack", Vector3i(x1 - 14, 0, door_z + 12), {facing = Vector3i(0, 0, 1)})
	# Small windows along bowed north wall (flush with each bowed section!)
	for wx: int in [36, 56, 100, 120]:
		var wnorm := float(wx - cx) / float((x1 - x0) * 0.5)
		var wbow := roundi((1.0 - wnorm * wnorm) * 4.0)
		_wall_window(st, wx, g_y + 14, g_y + 24, z0 - wbow, z0 - wbow + 1, true, false)

	# Interior: timber hall posts + central transverse tie-beam (supports lantern 6-connected!), long stone firepit, feast tables & beds
	for px: int in [46, 110]:
		st.fill_timber_box(Vector3i(px, g_y, z0 + 6), Vector3i(px + 1, plate_y, z0 + 7), true, tim_g)
		st.fill_timber_box(Vector3i(px, g_y, z1 - 7), Vector3i(px + 1, plate_y, z1 - 6), true, tim_g)
	st.fill_timber_box(Vector3i(cx - 1, plate_y - 1, z0 - 4), Vector3i(cx + 1, plate_y, z1 + 4), false, tim_g)
	# Long central stone fire-trough at z = 36..44, x = 66..90 (leaves door entry z = 54..76 completely open!)
	for lx in range(66, 91):
		for lz in range(36, 45):
			var rim := lx == 66 or lx == 90 or lz == 36 or lz == 44
			if rim:
				st.fill_stone_box(Vector3i(lx, g_y, lz), Vector3i(lx, g_y + 2, lz), st_g)
			else:
				st.put_g(lx, g_y, lz, &"char", 0)
				if posmod(lx + lz + int(st.plan.seed), 3) == 0:
					st.put_g(lx, g_y + 1, lz, &"ember", 0)
	st.add_light(Vector3(st.wp(78, g_y + 6, 40)), &"FIRE", 1.9, 7.5)
	_floor_rug(st, 62, g_y, 50, 32, 16, 0)
	# Banquet tables & benches flanking hall
	st.kit.table(st.wp(50, g_y, 50), 10, 16, 12)
	st.kit.table(st.wp(96, g_y, 50), 10, 16, 12)
	# West sleeping alcove (2 beds) + east pantry & byre barrels/hay
	_pallet_bed(st, x0 + 5, g_y, z0 + 6, true, true)
	_pallet_bed(st, x0 + 5, g_y, z1 - 15, true, false)
	st.kit.barrel(st.wp(x1 - 10, g_y, z0 + 10), 3, 8)
	st.kit.barrel(st.wp(x1 - 18, g_y, z0 + 10), 3, 8)
	st.kit.crate(st.wp(x1 - 16, g_y, z1 - 14), Vector3i(8, 8, 8))
	_wall_banner(st, 78, g_y + 34, z0 - 2, 4, 14)
	_ceiling_lantern(st, 78, plate_y - 1, 56, g_y)

	st.door_world_pos = st.wp(cx, g_y, door_z)
	st.floors = [
		{id = &"ground", name = &"great_hall", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, x1 - x0 - 4, z1 - z0 - 4), rooms = [&"great_hall", &"byre", &"bedchamber"]},
	]
	st.add_slot(&"hall", &"longhouse_feast_seat", st.wp(cx, g_y, 58), &"ground", &"great_hall", Vector3i(0, 0, -1))
	st.add_slot(&"sleep", &"longhouse_bed_north", st.wp(x0 + 26, g_y, z0 + 14), &"ground", &"bedchamber", Vector3i(-1, 0, 0))
	st.add_slot(&"sleep", &"longhouse_bed_south", st.wp(x0 + 26, g_y, z1 - 11), &"ground", &"bedchamber", Vector3i(-1, 0, 0))
	st.add_slot(&"work", &"longhouse_pantry", st.wp(x1 - 22, g_y, 48), &"ground", &"byre", Vector3i(1, 0, 0))
	st.cutaway_y = 34


# ===================================================================== 2. STABBUR (Rural)

static func _build_stabbur(st: _BuildState) -> void:
	st.fill_ground_pad()
	var tim_g: StringName = st.mats.timber
	var plk_g: StringName = st.mats.plank
	var fl_g: StringName = st.mats.floor
	var st_g: StringName = st.mats.stone
	var roof_g: StringName = st.mats.roof
	var x0 := 20
	var x1 := 96
	var z0 := 18
	var z1 := 74
	var g_y := 12   # Raised on carved staddle-stone mushroom stilts!
	var u_y := 52   # Cantilevered upper loft (rise = 40 -> exact 10 risers x 4.0!)
	var cx := (x0 + x1) / 2

	st.paint_path(cx - 10, z1 + 1, cx + 10, st.lot.z - 2)

	# Carved staddle-stone stilts & raised timber bearer frame under entire storehouse!
	st.place_op(&"stabbur_stilts", Vector3i(cx, 0, (z0 + z1) / 2), {half_x = 34, half_z = 24, deck_y = g_y - 1})
	st.fill_box_g(Vector3i(x0, g_y - 2, z0), Vector3i(x1, g_y - 1, z1), fl_g, -1)

	# Ground log/plank storehouse walls (y = g_y .. u_y - 2)
	for lx in range(x0, x1 + 1):
		var is_post := posmod(lx - x0, 16) <= 1 or lx <= x0 + 1 or lx >= x1 - 1
		for y in range(g_y, u_y - 1):
			var g := tim_g if (is_post or posmod(y, 4) == 0) else plk_g
			st.put_g(lx, y, z0, g, 0 if is_post else -1)
			st.put_g(lx, y, z0 + 1, g, 1 if is_post else -1)
			st.put_g(lx, y, z1 - 1, g, 1 if is_post else -1)
			st.put_g(lx, y, z1, g, 0 if is_post else -1)
	for lz in range(z0, z1 + 1):
		var is_post := posmod(lz - z0, 16) <= 1
		for y in range(g_y, u_y - 1):
			var g := tim_g if (is_post or posmod(y, 4) == 0) else plk_g
			st.put_g(x0, y, lz, g, 0 if is_post else -1)
			st.put_g(x0 + 1, y, lz, g, 1 if is_post else -1)
			st.put_g(x1 - 1, y, lz, g, 1 if is_post else -1)
			st.put_g(x1, y, lz, g, 0 if is_post else -1)

	# Stepped timber entry porch stairs rising 0 -> 4 -> 8 -> 12 cleanly up to carved portal!
	_carve_arch_door(st, cx, g_y, z1 - 1, z1, 7, 34, tim_g)
	_build_entry_steps(st, cx, z1, 9, g_y, tim_g, true)
	# Carved ornate portal jamb posts flanking the stabbur door
	st.fill_timber_box(Vector3i(cx - 10, g_y, z1 + 1), Vector3i(cx - 8, g_y + 36, z1 + 2), true, tim_g)
	st.fill_timber_box(Vector3i(cx + 8, g_y, z1 + 1), Vector3i(cx + 10, g_y + 36, z1 + 2), true, tim_g)

	# Cantilevered wider upper loft storey (overhanging ALL 4 sides by 4 vox — signature Stabbur silhouette!)
	var ux0 := x0 - 4
	var ux1 := x1 + 4
	var uz0 := z0 - 4
	var uz1 := z1 + 4
	st.fill_timber_box(Vector3i(ux0, u_y - 3, uz0), Vector3i(ux1, u_y - 2, uz1), false, tim_g)
	st.fill_box_g(Vector3i(ux0 + 1, u_y - 1, uz0 + 1), Vector3i(ux1 - 1, u_y - 1, uz1 - 1), fl_g, -1)
	# Decorative jetty corbels supporting front overhang
	st.place_op(&"jetty_corbel", Vector3i(cx, 0, z1), {standalone = false, half_w = 32, beam_y = u_y - 4})
	# Upper loft walls (y = u_y .. u_y + 36)
	var u_top := u_y + 36
	for lx in range(ux0, ux1 + 1):
		var post := posmod(lx - ux0, 16) <= 1 or lx <= ux0 + 1 or lx >= ux1 - 1
		for y in range(u_y, u_top + 1):
			var door_g: StringName = st.mats.door
			var g: StringName = tim_g if (post or y <= u_y + 1 or y >= u_top - 1) else (door_g if str(st.plan.wealth) == "wealthy" else plk_g)
			st.put_g(lx, y, uz0, g, 0 if post else -1)
			st.put_g(lx, y, uz0 + 1, g, 1)
			st.put_g(lx, y, uz1 - 1, g, 1)
			st.put_g(lx, y, uz1, g, 0 if post else -1)
	for lz in range(uz0, uz1 + 1):
		var post := posmod(lz - uz0, 16) <= 1
		for y in range(u_y, u_top + 1):
			var g := tim_g if (post or y <= u_y + 1 or y >= u_top - 1) else plk_g
			st.put_g(ux0, y, lz, g, 0 if post else -1)
			st.put_g(ux0 + 1, y, lz, g, 1)
			st.put_g(ux1 - 1, y, lz, g, 1)
			st.put_g(ux1, y, lz, g, 0 if post else -1)
	_wall_window(st, cx, u_y + 12, u_y + 22, uz1 - 1, uz1, true, false)
	_build_pitched_roof(st, ux0, ux1, uz0, uz1, u_top + 1, 5, 4, roof_g, plk_g, true)

	# Straight 17-vox stair along north wall climbing g_y=12 -> u_y=52!
	var sl := _build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 34, st.origin.z + z0 + 2, STAIR_WIDTH, 1,
			st.origin.x + x0 + 1, st.origin.x + x1 - 1, st.origin.z + z0 + 1, st.origin.z + z1 - 1,
			&"ground", &"upper", STAIR_GOING, true, true)
	st.anchors[&"stair"] = sl

	# Ground grain bins & sacks + Upper loft fine chests & guest cot
	st.kit.barrel(st.wp(x0 + 8, g_y, z1 - 12), 3, 9)
	st.kit.barrel(st.wp(x0 + 16, g_y, z1 - 12), 3, 9)
	st.kit.crate(st.wp(x1 - 16, g_y, z1 - 14), Vector3i(9, 8, 8))
	st.fill_box_g(Vector3i(x1 - 26, g_y, z1 - 11), Vector3i(x1 - 18, g_y + 6, z1 - 5), &"straw", -1)
	_ceiling_lantern(st, cx, u_y - 3, 56, g_y)
	_pallet_bed(st, ux0 + 6, u_y, uz1 - 16, true, true)
	st.kit.chest(st.wp(ux1 - 22, u_y, uz1 - 14), Vector3i(1, 0, 0), Vector3i(0, 0, -1), false)
	_wall_shelf(st, ux0 + 28, u_y, uz1 - 6, 18, 22)

	st.door_world_pos = st.wp(cx, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"grain_bin", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, x1 - x0 - 4, z1 - z0 - 4), rooms = [&"grain_bin", &"storeroom"]},
		{id = &"upper", name = &"loft", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + ux0 + 2, st.origin.z + uz0 + 2, ux1 - ux0 - 4, uz1 - uz0 - 4), rooms = [&"loft"]},
	]
	st.add_slot(&"work", &"stabbur_store_check", st.wp(cx, g_y, 56), &"ground", &"grain_bin", Vector3i(0, 0, -1))
	st.add_slot(&"sleep", &"stabbur_loft_bed", st.wp(ux0 + 30, u_y, uz1 - 12), &"upper", &"loft", Vector3i(-1, 0, 0))
	st.add_slot(&"shop", &"stabbur_chest", st.wp(ux1 - 28, u_y, uz1 - 20), &"upper", &"loft", Vector3i(1, 0, 0))
	st.cutaway_y = 44


# ===================================================================== 3. CORN KILN (Rural)

static func _build_corn_kiln(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var tim_g: StringName = st.mats.timber
	var fl_g: StringName = st.mats.floor
	var roof_g: StringName = st.mats.roof
	var x0 := 12
	var x1 := 76
	var z0 := 18
	var z1 := 74
	var g_y := 5
	var plate_y := 45
	var door_cx := 44

	st.paint_path(door_cx - 10, z1 + 1, door_cx + 10, st.lot.z - 2)
	st.paint_path(x1 + 1, 24, st.lot.x - 10, 86, st.mats.cobble)

	# Heavy stone-and-timber grain drying shed
	st.fill_stone_box(Vector3i(x0, -6, z0), Vector3i(x1, g_y - 1, z1), st_g)
	st.fill_box_g(Vector3i(x0 + 3, g_y - 1, z0 + 3), Vector3i(x1 - 3, g_y - 1, z1 - 3), fl_g, -1)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x1, plate_y, z0 + 2), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z1 - 2), Vector3i(x1, plate_y, z1), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x0 + 2, plate_y, z1), st_g)
	st.fill_stone_box(Vector3i(x1 - 2, g_y, z0), Vector3i(x1, plate_y, z1), st_g)
	st.clear_box(Vector3i(x0 + 3, g_y, z0 + 3), Vector3i(x1 - 3, plate_y, z1 - 3))
	_build_pitched_roof(st, x0, x1, z0, z1, plate_y + 1, 4, 3, roof_g, st_g, true)

	# Wide south threshing doorway + steps
	_carve_arch_door(st, door_cx, g_y, z1 - 2, z1, 8, 34, st_g)
	_build_entry_steps(st, door_cx, z1, 10, g_y, st_g)
	_wall_window(st, x0 + 18, g_y + 15, g_y + 25, z0, z0 + 2, true, false)

	# Projecting brick/stone bottle kiln dome joined to east gable wall via brick flue bridge!
	st.place_op(&"kiln_dome", Vector3i(98, 0, 46), {facing = Vector3i(0, 0, 1), radius = 12, dome_h = 24, flue_h = 14})
	# Masonry flue duct connecting kiln chamber into east drying shed wall
	st.fill_stone_box(Vector3i(x1, 0, 41), Vector3i(88, 12, 51), st.mats.hearth_stone)

	# Interior drying floor slatted grain rack, grain bins, sacks & outside fuel cordwood stack
	st.fill_timber_box(Vector3i(x0 + 6, g_y, z0 + 6), Vector3i(x0 + 26, g_y + 5, z0 + 22), false, tim_g)
	st.fill_box_g(Vector3i(x0 + 7, g_y + 6, z0 + 7), Vector3i(x0 + 25, g_y + 7, z0 + 21), &"straw", -1)
	st.kit.barrel(st.wp(x1 - 10, g_y, z0 + 12), 3, 8)
	st.kit.crate(st.wp(x0 + 8, g_y, z1 - 14), Vector3i(8, 8, 8))
	st.kit.table(st.wp(x1 - 22, g_y, z0 + 24), 14, 10, 12)
	st.fill_timber_box(Vector3i(door_cx - 1, plate_y - 1, z0 + 2), Vector3i(door_cx + 1, plate_y, z1 - 2), false, tim_g)
	_ceiling_lantern(st, door_cx, plate_y - 1, 46, g_y)
	# Cordwood pile outside by kiln mouth
	for tier in 3:
		st.fill_box_g(Vector3i(86 + tier, tier * 2, 74), Vector3i(110 - tier, tier * 2 + 1, 82), st.mats.bark, -1)

	st.door_world_pos = st.wp(door_cx, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"kiln_room", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 3, st.origin.z + z0 + 3, x1 - x0 - 6, z1 - z0 - 6), rooms = [&"kiln_room", &"grain_bin"]},
	]
	st.add_slot(&"work", &"corn_kiln_drying", st.wp(door_cx, g_y, 50), &"ground", &"kiln_room", Vector3i(0, 0, -1))
	st.add_slot(&"work", &"corn_kiln_firebox", st.wp(98, 0, 66), &"ground", &"kiln_room", Vector3i(0, 0, -1), &"kiln_dome")
	st.cutaway_y = 34


# ===================================================================== 4. WINDMILL (Rural)

static func _build_windmill(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var tim_g: StringName = st.mats.timber
	var pl_g: StringName = st.mats.plaster
	var fl_g: StringName = st.mats.floor
	var roof_g: StringName = st.mats.roof
	var cx := 66
	var cz := 58
	var x0 := 24
	var x1 := 108
	var z0 := 20
	var z1 := 96
	var g_y := 7
	var u_y := 47  # rise = 40 -> 10 risers x 4.0!
	var cap_y := 86  # upper mill floor headroom = 39 vox >= 32!
	var is_timber_mill: bool = str(st.plan.variant) == "drainage_mill" or str(st.prof.wall_mode) == "log"

	st.paint_path(cx - 12, z1 + 1, cx + 12, st.lot.z - 2)

	# Chamfered octagonal tower mill foundation & walls (chamfer=11 at corners -> full 78-vox inner X span at z=32..84!)
	for y in range(-6, cap_y + 1):
		var taper := 0 if y < 56 else ((y - 56) / 10)
		var lx0 := x0 + taper
		var lx1 := x1 - taper
		var lz0 := z0 + taper
		var lz1 := z1 - taper
		var ch := maxi(6, 11 - taper)
		for lz in range(lz0, lz1 + 1):
			for lx in range(lx0, lx1 + 1):
				var corner_d := maxi(0, (lx0 + ch) - lx) + maxi(0, (lz0 + ch) - lz) \
					+ maxi(0, lx - (lx1 - ch)) + maxi(0, lz - (lz1 - ch))
				# Check each of 4 corners independently
				var c_nw := (lx0 + ch - lx) + (lz0 + ch - lz)
				var c_ne := (lx - (lx1 - ch)) + (lz0 + ch - lz)
				var c_sw := (lx0 + ch - lx) + (lz - (lz1 - ch))
				var c_se := (lx - (lx1 - ch)) + (lz - (lz1 - ch))
				var out_c := (lx < lx0 + ch and lz < lz0 + ch and c_nw > ch) \
					or (lx > lx1 - ch and lz < lz0 + ch and c_ne > ch) \
					or (lx < lx0 + ch and lz > lz1 - ch and c_sw > ch) \
					or (lx > lx1 - ch and lz > lz1 - ch and c_se > ch)
				if out_c:
					continue
				var _unused_cd := corner_d
				var is_wall := lx < lx0 + 3 or lx > lx1 - 3 or lz < lz0 + 3 or lz > lz1 - 3 \
					or (lx < lx0 + ch and lz < lz0 + ch and c_nw >= ch - 3) \
					or (lx > lx1 - ch and lz < lz0 + ch and c_ne >= ch - 3) \
					or (lx < lx0 + ch and lz > lz1 - ch and c_sw >= ch - 3) \
					or (lx > lx1 - ch and lz > lz1 - ch and c_se >= ch - 3)
				if y < g_y:
					if y == g_y - 1 and not is_wall:
						st.put_g(lx, y, lz, fl_g, -1)
					else:
						st.put_g(lx, y, lz, st_g, -1)
				elif y == u_y - 2 or y == u_y - 1:
					st.put_g(lx, y, lz, tim_g if y == u_y - 2 else fl_g, -1)
				elif y == cap_y - 1 or y == cap_y:
					st.put_g(lx, y, lz, tim_g, 0)
				elif is_wall:
					if is_timber_mill and y >= g_y + 12:
						st.put_g(lx, y, lz, tim_g if posmod(y, 5) == 0 else st.mats.plank, -1)
					elif y >= 32 and not bool(st.prof.is_underground):
						var band := posmod(y, 12) == 0
						st.put_g(lx, y, lz, tim_g if band else pl_g, 0 if band else -1)
					else:
						var p := st.wp(lx, y, lz)
						st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, st_g) if st.pal.groups.has(&"mortar") else st.pal.pick(st_g, p.x, p.y, p.z))

	# Iconic curved boat-shaped timber/shingle windmill cap (y = cap_y+1 .. cap_y+26)
	var cap_h := 24
	for dy in range(1, cap_h + 1):
		var t := float(dy) / float(cap_h)
		var r_cur := lerpf(37.0, 6.0, t * t * 0.85 + t * 0.15)
		var ri := ceili(r_cur)
		for dz in range(-ri, ri + 1):
			for dx in range(-ri, ri + 1):
				var d := Vector2(float(dx), float(dz) * 0.92).length()
				if d <= r_cur and (dy <= 2 or dy >= cap_h - 1 or d >= r_cur - 3.2):
					st.put_g(cx + dx, cap_y + dy, cz + dz, roof_g if dy < cap_h else tim_g, dy % 2)
	# Cap windshaft dormer housing projecting +Z so sails mount solidly onto cap!
	st.fill_timber_box(Vector3i(cx - 8, cap_y + 4, cz + 20), Vector3i(cx + 8, cap_y + 20, z1 - 2), false, tim_g)
	# Rear (-Z) timber tailpole brace descending from cap to rear ground wheel!
	for step in 20:
		var ty := cap_y + 6 - step * 4
		var tz := cz - 30 - step
		if ty < 0 or tz < 4:
			break
		st.fill_timber_box(Vector3i(cx - 1, maxi(0, ty - 4), tz), Vector3i(cx + 1, ty, tz + 1), false, tim_g)

	# Massive 4-arm canvas lattice windmill sails projecting dramatically on +Z!
	st.place_op(&"windmill_sails", Vector3i(cx, cap_y + 12, z1 - 1), {
		facing = Vector3i(0, 0, 1), standalone = false, radius = 31, blade_w = 7, hub_y = 0, angle_deg = 22.0,
	})

	# South arched ground doorway (cx=66, z=93..96) + stone entry steps
	_carve_arch_door(st, cx, g_y, z1 - 3, z1, 7, 34, st_g)
	_build_entry_steps(st, cx, z1, 9, g_y, st_g)
	_wall_window(st, cx - 22, g_y + 16, g_y + 26, z1 - 3, z1, true, false)
	_wall_window(st, cx + 22, g_y + 16, g_y + 26, z1 - 3, z1, true, false)
	_wall_window(st, cx, u_y + 14, u_y + 24, z0 + 1, z0 + 5, true, false)

	# Interior 17-vox straight stair running across the wide central band (z = 33..49)!
	var sl := _build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 42, st.origin.z + 33, STAIR_WIDTH, 1,
			st.origin.x + x0 + 3, st.origin.x + x1 - 3, st.origin.z + z0 + 3, st.origin.z + z1 - 3,
			&"ground", &"upper", STAIR_GOING, true, true)
	st.anchors[&"stair"] = sl

	# Ground grain-receiving sacks/crates & Upper grinding millstones (M4Ops.millstones!)
	st.kit.barrel(st.wp(x0 + 14, g_y, 76), 3, 9)
	st.kit.crate(st.wp(x1 - 24, g_y, 74), Vector3i(9, 8, 8))
	st.kit.table(st.wp(x0 + 14, g_y, 58), 14, 10, 12)
	_ceiling_lantern(st, cx, u_y - 3, 72, g_y)
	st.place_m4_op(&"millstones", Vector3i(cx, u_y, 66), {facing = Vector3i(0, 0, 1)})
	_ceiling_lantern(st, cx, cap_y - 2, 68, u_y)

	st.door_world_pos = st.wp(cx, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"storeroom", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 4, st.origin.z + z0 + 4, x1 - x0 - 8, z1 - z0 - 8), rooms = [&"storeroom"]},
		{id = &"upper", name = &"mill_floor", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + x0 + 6, st.origin.z + z0 + 6, x1 - x0 - 12, z1 - z0 - 12), rooms = [&"mill_floor"]},
	]
	st.add_slot(&"work", &"windmill_sack_floor", st.wp(cx, g_y, 72), &"ground", &"storeroom", Vector3i(0, 0, -1))
	st.add_slot(&"work", &"windmill_miller", st.wp(46, u_y, 68), &"upper", &"mill_floor", Vector3i(1, 0, 0), &"millstones")
	st.cutaway_y = 38


# ===================================================================== 5. SHEPHERD HUT (Rural)

static func _build_shepherd_hut(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var fl_g: StringName = st.mats.floor
	var roof_g: StringName = st.mats.roof
	var x0 := 14
	var x1 := 68
	var z0 := 18
	var z1 := 66
	var g_y := 5
	var plate_y := 41  # headroom = 36 >= 32!
	var cx := (x0 + x1) / 2

	st.paint_path(cx - 8, z1 + 1, cx + 8, st.lot.z - 2)
	st.paint_path(x1 + 2, 34, 108, 86, st.mats.path)

	# Cozy dry-stone & timber upland shepherd's bothy
	st.fill_stone_box(Vector3i(x0, -6, z0), Vector3i(x1, g_y - 1, z1), st_g)
	st.fill_box_g(Vector3i(x0 + 3, g_y - 1, z0 + 3), Vector3i(x1 - 3, g_y - 1, z1 - 3), fl_g, -1)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x1, plate_y, z0 + 2), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z1 - 2), Vector3i(x1, plate_y, z1), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x0 + 2, plate_y, z1), st_g)
	st.fill_stone_box(Vector3i(x1 - 2, g_y, z0), Vector3i(x1, plate_y, z1), st_g)
	st.clear_box(Vector3i(x0 + 3, g_y, z0 + 3), Vector3i(x1 - 3, plate_y, z1 - 3))
	var apex := _build_pitched_roof(st, x0, x1, z0, z1, plate_y + 1, 4, 3, roof_g, st_g, true)
	_exterior_chimney(st, x0 - 2, (z0 + z1) / 2, apex + 8)

	# South doorway + steps + small glazed window
	_carve_arch_door(st, cx, g_y, z1 - 2, z1, 7, 34, st_g)
	_build_entry_steps(st, cx, z1, 9, g_y, st_g)
	_wall_window(st, cx, g_y + 14, g_y + 24, z0, z0 + 2, true, false)

	# Attached dry-stone fenced sheep paddock + stone trail cairn on east yard!
	st.place_op(&"herd_fencing", Vector3i(92, 0, 50), {facing = Vector3i(0, 0, 1)})
	# Stone trail cairn near approach (lx=84, lz=84)
	for dy in 8:
		var r := 3 if dy < 3 else (2 if dy < 6 else 1)
		st.fill_stone_box(Vector3i(84 - r, dy, 84 - r), Vector3i(84 + r, dy, 84 + r), st_g)

	# Cozy hearth interior: fireplace against west wall, cot along north, table + cat!
	_interior_hearth(st, x0 + 3, g_y, (z0 + z1) / 2, Vector3i(1, 0, 0), 34, 5)
	_pallet_bed(st, x1 - 20, g_y, z0 + 5, true, false)
	st.kit.table(st.wp(x1 - 18, g_y, z1 - 16), 12, 9, 12)
	st.kit.cat(st.wp(x0 + 16, g_y, z0 + 12), &"ginger")
	_floor_rug(st, cx - 8, g_y, z0 + 18, 16, 14, 1)
	_ceiling_lantern(st, cx, plate_y, 44, g_y)

	st.door_world_pos = st.wp(cx, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"hearth_room", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 3, st.origin.z + z0 + 3, x1 - x0 - 6, z1 - z0 - 6), rooms = [&"hearth_room"]},
	]
	st.add_slot(&"sleep", &"shepherd_cot", st.wp(x1 - 14, g_y, z0 + 20), &"ground", &"hearth_room", Vector3i(0, 0, -1))
	st.add_slot(&"work", &"shepherd_paddock", st.wp(92, 0, 58), &"ground", &"hearth_room", Vector3i(0, 0, -1), &"herd_fencing")
	st.cutaway_y = 32


# ===================================================================== 6. HUNTING LODGE (Rural)

static func _build_hunting_lodge(st: _BuildState) -> void:
	st.fill_ground_pad()
	var bx := 6
	var bz := 3
	var facade := {
		south = ["brace_l", "window", "door", "window", "window", "brace_r"],
		north = ["brace_l", "window", "plain", "window", "plain", "brace_r"],
		west = ["brace_l", "plain", "brace_r"],
		east = ["brace_l", "window", "brace_r"],
	}
	var bp := st.make_cottage_plan(bx, bz, 2.0, facade, {
		plate = 44,
		upper_h = 38,
		jetty_s = 2,
		chimney = {side = &"west", breast_half = 6, breast_depth = 7, stack_half = 3, stack_depth = 4, shoulder = 22, above_apex = 8},
		porch = {style = &"hood"},
		flower_boxes = false,
	})
	var ox := 24
	var oz := 22
	var cb := st.build_cottage_shell(bp, Vector3i(ox, 0, oz))
	var g_y := 7
	var u_y := cb._y_up - st.origin.y  # 47!
	var door_x := ox + 2 * 16 + 8      # bay 2 center = 64
	var door_z := oz + bz * 16 + 1     # 71

	st.paint_path(door_x - 10, door_z + 1, door_x + 10, st.lot.z - 2)
	st.paint_path(16, door_z + 10, st.lot.x - 16, door_z + 24, st.mats.path)

	# Iconic carved Antler Gable Trophy Crest mounted above the south hooded porch!
	var ay := 44
	var az := door_z + 3
	st.fill_box_g(Vector3i(door_x - 2, ay, az), Vector3i(door_x + 2, ay + 4, az + 1), &"bone", 1)
	for side: int in [-1, 1]:
		for k in range(1, 8):
			var ax := door_x + side * (2 + k)
			var ty := ay + 3 + k / 2
			st.put_g(ax, ty, az + 1, &"bone", 0)
			st.put_g(ax, ty + 1, az + 1, &"bone", 1)
			if k == 3 or k == 6:
				st.put_g(ax, ty + 2, az + 1, &"bone", 1)
				st.put_g(ax, ty + 3, az + 1, &"bone", 1)
	# Flanking heraldic banners on south facade + hitching rail & kennel yard outside!
	_wall_banner(st, ox + 16, 42, door_z + 2, 3, 14)
	_wall_banner(st, ox + 80, 42, door_z + 2, 3, 14)
	st.place_op(&"hitching_trough", Vector3i(108, 0, 96), {facing = Vector3i(0, 0, 1)})
	st.place_op(&"laundry_rack", Vector3i(28, 0, 96), {facing = Vector3i(0, 0, 1)})

	# Straight 17-vox stair along north wall climbing g_y=7 -> u_y=47!
	var sl := _build_straight_stair(st, cb.y0 + 7, cb._y_up,
			cb.x0 + 20, cb.z0 + 2, STAIR_WIDTH, 1,
			cb.x0, cb.x1, cb.z0, cb.z1, &"ground", &"upper", STAIR_GOING, true, true)
	st.anchors[&"stair"] = sl

	# Ground great hall: grand west stone hearth, banquet table, heraldic rug, barrels & crates
	_interior_hearth(st, ox + 2, g_y, oz + 28, Vector3i(1, 0, 0), 34, 5)
	_floor_rug(st, ox + 30, g_y, oz + 24, 34, 18, 0)
	st.kit.table(st.wp(ox + 64, g_y, oz + 26), 22, 12, 12)
	st.kit.stool(st.wp(ox + 68, g_y, oz + 22))
	st.kit.stool(st.wp(ox + 78, g_y, oz + 22))
	st.kit.barrel(st.wp(ox + 88, g_y, oz + 8), 3, 8)
	_ceiling_lantern(st, ox + 48, u_y - 2, oz + 32, g_y)
	# Upper noble bedchamber & solar
	_pallet_bed(st, ox + 6, u_y, oz + 26, true, true)
	_pallet_bed(st, ox + 74, u_y, oz + 26, true, false)
	_floor_rug(st, ox + 34, u_y, oz + 24, 28, 16, 1)
	st.kit.chest(st.wp(ox + 42, u_y, oz + 38), Vector3i(1, 0, 0), Vector3i(0, 0, -1), false)

	st.door_world_pos = st.wp(door_x, g_y, door_z)
	st.floors = [
		{id = &"ground", name = &"great_hall", y = st.origin.y + g_y, rect = Rect2i(cb.x0 + 2, cb.z0 + 2, cb.x1 - cb.x0 - 4, cb.z1 - cb.z0 - 4), rooms = [&"great_hall", &"kitchen"]},
		{id = &"upper", name = &"noble_bedchamber", y = cb._y_up, rect = Rect2i(cb.x0 + 2, cb.rz0 + 2, cb.x1 - cb.x0 - 4, cb.rz1 - cb.rz0 - 4), rooms = [&"noble_bedchamber"]},
	]
	st.add_slot(&"hall", &"lodge_great_hall", st.wp(door_x, g_y, oz + 32), &"ground", &"great_hall", Vector3i(0, 0, -1))
	st.add_slot(&"work", &"lodge_stable_yard", st.wp(108, 0, 108), &"ground", &"stable", Vector3i(0, 0, -1), &"hitching_trough")
	st.add_slot(&"sleep", &"lodge_master_bed", st.wp(ox + 30, u_y, oz + 32), &"upper", &"noble_bedchamber", Vector3i(-1, 0, 0))
	st.add_slot(&"sleep", &"lodge_guest_bed", st.wp(ox + 66, u_y, oz + 32), &"upper", &"noble_bedchamber", Vector3i(1, 0, 0))
	st.cutaway_y = 38


# ===================================================================== 7. WAYSIDE INN (Rural)

static func _build_wayside_inn(st: _BuildState) -> void:
	st.fill_ground_pad()
	var bx := 5
	var bz := 3
	var facade := {
		south = ["window", "brace_l", "door", "window", "brace_r"],
		north = ["brace_l", "window", "plain", "window", "brace_r"],
		west = ["brace_l", "plain", "brace_r"],
		east = ["brace_l", "window", "brace_r"],
	}
	var bp := st.make_cottage_plan(bx, bz, 2.0, facade, {
		plate = 44,
		upper_h = 38,
		jetty_s = 3,
		chimney = {side = &"west", breast_half = 6, breast_depth = 7, stack_half = 3, stack_depth = 4, shoulder = 22, above_apex = 8},
		porch = {style = &"hood"},
		flower_boxes = true,
	})
	var ox := 16
	var oz := 18
	var cb := st.build_cottage_shell(bp, Vector3i(ox, 0, oz))
	var g_y := 7
	var u_y := cb._y_up - st.origin.y
	var door_x := ox + 2 * 16 + 8  # 56
	var door_z := oz + bz * 16 + 1 # 67

	st.paint_path(door_x - 10, door_z + 1, door_x + 10, st.lot.z - 2)
	st.paint_path(12, door_z + 12, st.lot.x - 12, st.lot.z - 14, st.mats.cobble)

	# Attached open-sided timber stable wing on east side (x = 98..136, z = 22..66)!
	var sx0 := 98
	var sx1 := 136
	var sz0 := 22
	var sz1 := 66
	var tim_g: StringName = st.mats.timber
	var roof_g: StringName = st.mats.roof
	st.paint_path(sx0, sz0, sx1, sz1, st.mats.path)
	st.fill_timber_box(Vector3i(sx0, 0, sz0), Vector3i(sx1, 36, sz0 + 1), false, tim_g)
	st.fill_timber_box(Vector3i(sx1 - 1, 0, sz0), Vector3i(sx1, 36, sz1), false, tim_g)
	for px: int in [sx0 + 2, sx0 + 20, sx1 - 1]:
		st.fill_timber_box(Vector3i(px, 0, sz1 - 1), Vector3i(px + 1, 36, sz1), true, tim_g)
	# Stall divider & hay trough inside stable wing
	st.fill_timber_box(Vector3i(sx0 + 20, 0, sz0 + 2), Vector3i(sx0 + 21, 14, sz0 + 26), false, tim_g)
	st.fill_box_g(Vector3i(sx0 + 4, 0, sz0 + 3), Vector3i(sx1 - 4, 6, sz0 + 10), &"straw", -1)
	_build_pitched_roof(st, sx0, sx1, sz0, sz1, 37, 3, 2, roof_g, tim_g, true)

	# Roadside coaching inn exterior ops: hanging merchant sign, hitching rail & notice board!
	st.place_op(&"merchant_sign", Vector3i(door_x - 24, 0, door_z + 24), {facing = Vector3i(0, 0, 1)})
	st.place_op(&"hitching_trough", Vector3i(116, 0, 86), {facing = Vector3i(0, 0, 1)})
	st.place_m5_op(&"notice_board", Vector3i(door_x + 26, 0, door_z + 26), {facing = Vector3i(0, 0, 1)})

	# Straight stair along north wall g_y=7 -> u_y=47!
	var sl := _build_straight_stair(st, cb.y0 + 7, cb._y_up,
			cb.x0 + 16, cb.z0 + 2, STAIR_WIDTH, 1,
			cb.x0, cb.x1, cb.z0, cb.z1, &"ground", &"upper", STAIR_GOING, true, true)
	st.anchors[&"stair"] = sl

	# Ground taproom: hearth, oak bar counter, ale barrels, dining table
	_interior_hearth(st, ox + 2, g_y, oz + 28, Vector3i(1, 0, 0), 34, 5)
	_counter(st, ox + 52, g_y, oz + 36, 24, 7, 12)
	st.kit.barrel(st.wp(ox + 72, g_y, oz + 44), 3, 8)
	st.kit.table(st.wp(ox + 14, g_y, oz + 34), 14, 10, 12)
	_ceiling_lantern(st, door_x, u_y - 2, oz + 32, g_y)
	# Upper floor: 2 cosy traveller guest rooms (cleanly south of stair balustrade so walk corridor stays >= 15 vox wide!)
	_pallet_bed(st, ox + 6, u_y, oz + 36, true, false)
	_pallet_bed(st, ox + 58, u_y, oz + 36, true, true)
	_floor_rug(st, ox + 30, u_y, oz + 30, 22, 16, 0)

	st.door_world_pos = st.wp(door_x, g_y, door_z)
	st.floors = [
		{id = &"ground", name = &"taproom", y = st.origin.y + g_y, rect = Rect2i(cb.x0 + 2, cb.z0 + 2, cb.x1 - cb.x0 - 4, cb.z1 - cb.z0 - 4), rooms = [&"taproom", &"stable"]},
		{id = &"upper", name = &"guest_room", y = cb._y_up, rect = Rect2i(cb.x0 + 2, cb.rz0 + 2, cb.x1 - cb.x0 - 4, cb.rz1 - cb.rz0 - 4), rooms = [&"guest_room"]},
	]
	st.add_slot(&"bar", &"wayside_inn_bar", st.wp(ox + 60, g_y, oz + 28), &"ground", &"taproom", Vector3i(0, 0, 1))
	st.add_slot(&"work", &"wayside_inn_tap", st.wp(door_x, g_y, oz + 34), &"ground", &"taproom", Vector3i(0, 0, -1))
	st.add_slot(&"stable", &"wayside_inn_stable", st.wp(108, 0, 52), &"ground", &"stable", Vector3i(0, 0, 1), &"hitching_trough")
	st.add_slot(&"sleep", &"wayside_inn_guest_w", st.wp(ox + 34, u_y, oz + 36), &"upper", &"guest_room", Vector3i(-1, 0, 0))
	st.add_slot(&"sleep", &"wayside_inn_guest_e", st.wp(ox + 48, u_y, oz + 36), &"upper", &"guest_room", Vector3i(1, 0, 0))
	st.cutaway_y = 38


# ===================================================================== 8. BEACON (Rural)

static func _build_beacon(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var tim_g: StringName = st.mats.timber
	var fl_g: StringName = st.mats.floor
	var x0 := 20
	var x1 := 96
	var z0 := 18
	var z1 := 86
	var g_y := 7
	var u_y := 47  # rise = 40 -> 10 risers x 4.0!
	var cx := (x0 + x1) / 2

	st.paint_path(cx - 10, z1 + 1, cx + 10, st.lot.z - 2)

	# Battered stone foundation & fortified ground watch room (y = -6 .. u_y-1)
	st.fill_stone_box(Vector3i(x0 - 2, -6, z0 - 2), Vector3i(x1 + 2, g_y - 1, z1 + 2), st_g)
	st.fill_box_g(Vector3i(x0 + 3, g_y - 1, z0 + 3), Vector3i(x1 - 3, g_y - 1, z1 - 3), fl_g, -1)
	for lx in range(x0, x1 + 1):
		st.fill_stone_box(Vector3i(lx, g_y, z0), Vector3i(lx, u_y - 1, z0 + 2), st_g)
		st.fill_stone_box(Vector3i(lx, g_y, z1 - 2), Vector3i(lx, u_y - 1, z1), st_g)
	for lz in range(z0, z1 + 1):
		st.fill_stone_box(Vector3i(x0, g_y, lz), Vector3i(x0 + 2, u_y - 1, lz), st_g)
		st.fill_stone_box(Vector3i(x1 - 2, g_y, lz), Vector3i(x1, u_y - 1, lz), st_g)
	# Heavy battered corner buttresses
	for bx: int in [x0 - 2, x1 - 2]:
		for bz: int in [z0 - 2, z1 - 2]:
			st.fill_stone_box(Vector3i(bx, -2, bz), Vector3i(bx + 4, u_y, bz + 4), st_g)

	# South arched doorway + stone steps + arrow slits
	_carve_arch_door(st, cx, g_y, z1 - 2, z1, 7, 34, st_g)
	_build_entry_steps(st, cx, z1, 9, g_y, st_g)
	_wall_torch(st, cx - 12, 38, z1 + 1, 1)
	_wall_torch(st, cx + 12, 38, z1 + 1, 1)

	# Cantilevered upper stone & timber signal platform (y = u_y-3 .. u_y-1) + parapet rail (y = u_y .. u_y+12)
	st.fill_stone_box(Vector3i(x0 - 3, u_y - 3, z0 - 3), Vector3i(x1 + 3, u_y - 1, z1 + 3), st_g)
	st.fill_box_g(Vector3i(x0 - 1, u_y - 1, z0 - 1), Vector3i(x1 + 1, u_y - 1, z1 + 1), &"dflag" if not bool(st.prof.is_underground) else fl_g, -1)
	for lx in range(x0 - 3, x1 + 4):
		var merlon := posmod(lx - x0, 10) < 6
		var mh := 13 if merlon else 8
		st.fill_stone_box(Vector3i(lx, u_y, z0 - 3), Vector3i(lx, u_y + mh, z0 - 1), st_g)
		st.fill_stone_box(Vector3i(lx, u_y, z1 + 1), Vector3i(lx, u_y + mh, z1 + 3), st_g)
	for lz in range(z0 - 3, z1 + 4):
		var merlon := posmod(lz - z0, 10) < 6
		var mh := 13 if merlon else 8
		st.fill_stone_box(Vector3i(x0 - 3, u_y, lz), Vector3i(x0 - 1, u_y + mh, lz), st_g)
		st.fill_stone_box(Vector3i(x1 + 1, u_y, lz), Vector3i(x1 + 3, u_y + mh, lz), st_g)

	# Straight 17-vox stair along north wall climbing g_y=7 -> u_y=47!
	var sl := _build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 34, st.origin.z + z0 + 3, STAIR_WIDTH, 1,
			st.origin.x + x0 + 2, st.origin.x + x1 - 2, st.origin.z + z0 + 2, st.origin.z + z1 - 2,
			&"ground", &"upper", STAIR_GOING, true, true)
	st.anchors[&"stair"] = sl

	# Monumental blazing Signal Beacon Brazier Tower on the south-center of the upper signal deck!
	st.place_op(&"beacon_tower", Vector3i(cx, u_y, 64), {facing = Vector3i(0, 0, 1), height = 42})
	# Reserve signal firewood stack on SW deck + watch banner mast on NE deck
	for tier in 3:
		st.fill_box_g(Vector3i(x0 + 4 + tier, u_y + tier * 2, 62), Vector3i(x0 + 18 - tier, u_y + tier * 2 + 1, 74), st.mats.bark, -1)
	st.fill_timber_box(Vector3i(x1 - 6, u_y, z0 + 4), Vector3i(x1 - 5, u_y + 44, z0 + 5), true, tim_g)
	for dx in range(1, 14):
		for dy in range(0, 8 if dx < 10 else 4):
			st.put_g(x1 - 6 - dx, u_y + 42 - dy, z0 + 4, st.mats.ribbon if dy > 0 else &"gold", 0)

	# Ground watch shelter interior: cot, fuel crates, table & ceiling lantern
	_pallet_bed(st, x0 + 5, g_y, 58, true, false)
	st.kit.table(st.wp(x1 - 22, g_y, 58), 14, 10, 12)
	st.kit.crate(st.wp(x0 + 6, g_y, 72), Vector3i(8, 8, 8))
	_ceiling_lantern(st, cx, u_y - 3, 60, g_y)

	st.door_world_pos = st.wp(cx, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"watch_shelter", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 3, st.origin.z + z0 + 3, x1 - x0 - 6, z1 - z0 - 6), rooms = [&"tower_level"]},
		{id = &"upper", name = &"beacon_deck", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + x0, st.origin.z + z0, x1 - x0, z1 - z0), rooms = [&"tower_level"]},
	]
	st.add_slot(&"work", &"beacon_guard_ground", st.wp(cx, g_y, 64), &"ground", &"tower_level", Vector3i(0, 0, 1))
	st.add_slot(&"sleep", &"beacon_watch_cot", st.wp(x0 + 26, g_y, 62), &"ground", &"tower_level", Vector3i(-1, 0, 0))
	st.add_slot(&"work", &"beacon_keeper", st.wp(x1 - 14, u_y, 64), &"upper", &"tower_level", Vector3i(-1, 0, 0), &"beacon_tower")
	st.cutaway_y = 36


# ===================================================================== 9. KILN WORKS (Rural)

static func _build_kiln_works(st: _BuildState) -> void:
	st.fill_ground_pad()
	var tim_g: StringName = st.mats.timber
	var st_g: StringName = st.mats.stone
	var roof_g: StringName = st.mats.roof
	var x0 := 12
	var x1 := 70
	var z0 := 16
	var z1 := 68
	var g_y := 3
	var plate_y := 42
	var door_cx := 41

	# Brick-and-cobble industrial work yard
	st.paint_path(10, 14, st.lot.x - 10, st.lot.z - 6, st.mats.cobble)
	st.paint_path(door_cx - 10, z1 + 1, door_cx + 10, st.lot.z - 2, st.mats.path)

	# Open-fronted timber-and-brick pottery/brickworks drying shed
	st.fill_stone_box(Vector3i(x0, -6, z0), Vector3i(x1, g_y - 1, z1), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x1, plate_y, z0 + 2), st.mats.hearth_stone)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x0 + 2, plate_y, z1), st.mats.hearth_stone)
	st.fill_stone_box(Vector3i(x1 - 2, g_y, z0), Vector3i(x1, plate_y, z1), st.mats.hearth_stone)
	# Heavy timber front arcade posts leaving wide open south work-bay (door_cx - 12 .. door_cx + 12)
	for px: int in [x0, x0 + 14, x1 - 15, x1 - 1]:
		st.fill_timber_box(Vector3i(px, g_y, z1 - 1), Vector3i(px + 1, plate_y, z1), true, tim_g)
	st.fill_timber_box(Vector3i(x0, plate_y - 2, z1 - 1), Vector3i(x1, plate_y, z1), false, tim_g)
	_build_pitched_roof(st, x0, x1, z0, z1, plate_y + 1, 4, 3, roof_g, st.mats.hearth_stone, true)
	_build_entry_steps(st, door_cx, z1, 14, g_y, st_g)

	# Twin glowing domed bottle kilns dominating the east courtyard!
	st.place_op(&"kiln_dome", Vector3i(102, 0, 34), {facing = Vector3i(0, 0, 1), radius = 11, dome_h = 22, flue_h = 14})
	st.place_op(&"kiln_dome", Vector3i(102, 0, 74), {facing = Vector3i(0, 0, 1), radius = 10, dome_h = 20, flue_h = 12})

	# Interior potter's benches, clay/brick drying shelves, stacked bricks & clay trough
	_wall_shelf(st, x0 + 6, g_y, z0 + 3, 24, 24)
	_counter(st, x1 - 24, g_y, z0 + 6, 18, 9, 12)
	st.fill_box_g(Vector3i(x0 + 6, g_y, z0 + 26), Vector3i(x0 + 14, g_y + 6, z0 + 38), &"brick", -1)
	st.fill_box_g(Vector3i(x1 - 16, g_y, z0 + 32), Vector3i(x1 - 8, g_y + 5, z0 + 40), &"clay", -1)
	st.fill_timber_box(Vector3i(door_cx - 1, plate_y - 1, z0 + 2), Vector3i(door_cx + 1, plate_y, z1 - 1), false, tim_g)
	_ceiling_lantern(st, door_cx, plate_y - 1, 44, g_y)
	# Outdoor stacked clay pots & brick stacks on SW yard
	st.fill_box_g(Vector3i(16, 0, 82), Vector3i(28, 6, 90), &"brick", -1)
	st.kit.crate(st.wp(56, 0, 82), Vector3i(8, 7, 8))

	st.door_world_pos = st.wp(door_cx, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"kiln_room", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 3, st.origin.z + z0 + 3, x1 - x0 - 6, z1 - z0 - 4), rooms = [&"kiln_room", &"yard"]},
	]
	st.add_slot(&"work", &"kiln_works_shed", st.wp(door_cx, g_y, 46), &"ground", &"kiln_room", Vector3i(0, 0, -1))
	st.add_slot(&"work", &"kiln_works_north_kiln", st.wp(102, 0, 54), &"ground", &"yard", Vector3i(0, 0, -1), &"kiln_dome")
	st.add_slot(&"shop", &"kiln_works_yard_sales", st.wp(41, 0, 88), &"ground", &"yard", Vector3i(0, 0, 1))
	st.cutaway_y = 34


# ===================================================================== 10. POSTING HOUSE (Rural)

static func _build_posting_house(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var tim_g: StringName = st.mats.timber
	var pl_g: StringName = st.mats.plaster
	var fl_g: StringName = st.mats.floor
	var roof_g: StringName = st.mats.roof
	var cx := 74
	var gate_z := 106

	# Large cobbled U-courtyard + road approach
	st.paint_path(12, 16, 136, gate_z + 1, st.mats.cobble)
	st.paint_path(cx - 12, gate_z + 1, cx + 12, st.lot.z - 2, st.mats.path)

	# South perimeter courtyard wall + grand arched carriage gatehouse!
	st.fill_stone_box(Vector3i(12, -2, gate_z - 2), Vector3i(cx - 15, 22, gate_z + 2), st_g)
	st.fill_stone_box(Vector3i(cx + 15, -2, gate_z - 2), Vector3i(136, 22, gate_z + 2), st_g)
	st.place_op(&"courtyard_arch", Vector3i(cx, 0, gate_z), {facing = Vector3i(0, 0, 1), open_hw = 10, pier_w = 5, spring_y = 34})
	st.place_op(&"merchant_sign", Vector3i(cx - 26, 0, gate_z + 6), {facing = Vector3i(0, 0, 1)})

	# West horse stable wing (x=12..40, z=57..104) & East carriage bay (x=108..136, z=57..104) flush with north hostler house (nz1=56)!
	for side: int in [-1, 1]:
		var wx0 := 12 if side < 0 else 108
		var wx1 := 40 if side < 0 else 136
		var outer_x := wx0 if side < 0 else wx1 - 1
		var inner_x := wx1 - 1 if side < 0 else wx0
		st.fill_stone_box(Vector3i(outer_x, -2, 57), Vector3i(outer_x + 1, 36, 104), st_g)
		st.fill_stone_box(Vector3i(wx0, -2, 57), Vector3i(wx1, 36, 58), st_g)
		for pz: int in [58, 74, 90, 102]:
			st.fill_timber_box(Vector3i(inner_x, 0, pz), Vector3i(inner_x + 1, 36, pz + 1), true, tim_g)
		st.fill_timber_box(Vector3i(inner_x, 34, 57), Vector3i(inner_x + 1, 36, 104), false, tim_g)
		_build_pitched_roof(st, wx0, wx1, 57, 104, 37, 2, 2, roof_g, tim_g, false)
	# Horse stall dividers & hay mangers in west wing + barrels/crates in east bay
	for sz: int in [74, 90]:
		st.fill_timber_box(Vector3i(14, 0, sz), Vector3i(34, 13, sz + 1), false, tim_g)
	st.fill_box_g(Vector3i(15, 0, 59), Vector3i(22, 6, 72), &"straw", -1)
	st.kit.crate(st.wp(118, 0, 62), Vector3i(10, 9, 10))
	st.kit.barrel(st.wp(122, 0, 82), 3, 9)
	st.kit.barrel(st.wp(122, 0, 92), 3, 9)

	# Courtyard hitching rail & water trough on east side (keeps central gate->north hall lane clear!)
	st.place_op(&"hitching_trough", Vector3i(88, 0, 76), {facing = Vector3i(-1, 0, 0)})

	# North 2-storey Hostler's House & Coach Loft (x=32..116, z=12..56, g_y=7 -> u_y=47!)
	var nx0 := 32
	var nx1 := 116
	var nz0 := 12
	var nz1 := 56
	var g_y := 7
	var u_y := 47
	var u_top := 83
	st.fill_stone_box(Vector3i(nx0, -6, nz0), Vector3i(nx1, g_y - 1, nz1), st_g)
	st.fill_box_g(Vector3i(nx0 + 2, g_y - 1, nz0 + 2), Vector3i(nx1 - 2, g_y - 1, nz1 - 2), fl_g, -1)
	st.fill_box_g(Vector3i(nx0, g_y, nz0), Vector3i(nx1, u_top, nz0 + 1), pl_g, -1)
	st.fill_box_g(Vector3i(nx0, g_y, nz1 - 1), Vector3i(nx1, u_top, nz1), pl_g, -1)
	st.fill_box_g(Vector3i(nx0, g_y, nz0), Vector3i(nx0 + 1, u_top, nz1), pl_g, -1)
	st.fill_box_g(Vector3i(nx1 - 1, g_y, nz0), Vector3i(nx1, u_top, nz1), pl_g, -1)
	# Timber framing posts & upper deck
	for lx in range(nx0, nx1 + 1, 16):
		st.fill_timber_box(Vector3i(lx, g_y, nz0), Vector3i(mini(lx + 1, nx1), u_top, nz0 + 1), true, tim_g)
		st.fill_timber_box(Vector3i(lx, g_y, nz1 - 1), Vector3i(mini(lx + 1, nx1), u_top, nz1), true, tim_g)
	st.fill_timber_box(Vector3i(nx0, u_y - 2, nz0), Vector3i(nx1, u_y - 1, nz1), false, fl_g)
	_carve_arch_door(st, cx, g_y, nz1 - 1, nz1, 7, 34, st_g)
	_build_entry_steps(st, cx, nz1, 9, g_y, st_g)
	_wall_window(st, cx - 22, g_y + 14, g_y + 24, nz1 - 1, nz1, true, false)
	_wall_window(st, cx + 22, g_y + 14, g_y + 24, nz1 - 1, nz1, true, false)
	_wall_window(st, cx, u_y + 12, u_y + 22, nz1 - 1, nz1, true, false)
	_build_pitched_roof(st, nx0, nx1, nz0, nz1, u_top + 1, 4, 3, roof_g, pl_g, true)

	# Straight 17-vox stair along north inner wall g_y=7 -> u_y=47!
	var sl := _build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 48, st.origin.z + nz0 + 2, STAIR_WIDTH, 1,
			st.origin.x + nx0 + 1, st.origin.x + nx1 - 1, st.origin.z + nz0 + 1, st.origin.z + nz1 - 1,
			&"ground", &"upper", STAIR_GOING, true, true)
	st.anchors[&"stair"] = sl

	_interior_hearth(st, nx0 + 2, g_y, 38, Vector3i(1, 0, 0), 34, 5)
	st.kit.table(st.wp(nx1 - 24, g_y, 38), 14, 10, 12)
	_ceiling_lantern(st, cx, u_y - 3, 42, g_y)
	_pallet_bed(st, nx0 + 6, u_y, nz1 - 14, true, false)
	_pallet_bed(st, nx1 - 24, u_y, nz1 - 14, true, false)

	st.door_world_pos = st.wp(cx, 0, gate_z)
	st.floors = [
		{id = &"ground", name = &"courtyard_stable", y = st.origin.y, rect = Rect2i(st.origin.x + 42, st.origin.z + 60, 64, 44), rooms = [&"yard", &"stable"]},
		{id = &"hostler", name = &"hearth_room", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + nx0 + 2, st.origin.z + nz0 + 2, nx1 - nx0 - 4, nz1 - nz0 - 4), rooms = [&"hearth_room"]},
		{id = &"upper", name = &"loft", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + nx0 + 2, st.origin.z + nz0 + 2, nx1 - nx0 - 4, nz1 - nz0 - 4), rooms = [&"loft"]},
	]
	st.add_slot(&"stable", &"posting_west_stable", st.wp(30, 0, 82), &"ground", &"stable", Vector3i(1, 0, 0))
	st.add_slot(&"stable", &"posting_trough", st.wp(74, 0, 78), &"ground", &"yard", Vector3i(1, 0, 0), &"hitching_trough")
	st.add_slot(&"work", &"posting_hostler_desk", st.wp(cx, g_y, 44), &"hostler", &"hearth_room", Vector3i(0, 0, 1))
	st.add_slot(&"sleep", &"posting_loft_bed", st.wp(nx0 + 28, u_y, nz1 - 10), &"upper", &"loft", Vector3i(-1, 0, 0))
	st.cutaway_y = 38


# ===================================================================== 11. HERDER CAMP (Rural)

static func _build_herder_camp(st: _BuildState) -> void:
	st.fill_ground_pad()
	var yurt_x := 46
	var yurt_z := 50
	var yurt_r := 23

	st.paint_path(yurt_x - 10, yurt_z + yurt_r, yurt_x + 10, st.lot.z - 2, st.mats.path)
	st.paint_path(24, 72, 106, 98, st.mats.path)

	# Large walkable central circular felt/hide yurt (M8TownOps.yurt_tent, doorway >= 15x33!)
	var yr := st.place_op(&"yurt_tent", Vector3i(yurt_x, 0, yurt_z), {facing = Vector3i(0, 0, 1), radius = yurt_r})
	# Furnish inside the yurt cleanly around the central fire ring
	_pallet_bed(st, yurt_x - 17, 0, yurt_z - 12, false, true)
	_pallet_bed(st, yurt_x + 9, 0, yurt_z - 12, false, false)
	st.kit.chest(st.wp(yurt_x - 7, 0, yurt_z - 17), Vector3i(1, 0, 0), Vector3i(0, 0, 1), false)

	# Camp exterior: hide drying rack, carved clan totem post, sheep/horse paddock fence & wood stack
	st.place_op(&"laundry_rack", Vector3i(96, 0, 34), {facing = Vector3i(0, 0, 1)})
	st.place_op(&"herd_fencing", Vector3i(94, 0, 78), {facing = Vector3i(0, 0, 1)})
	st.place_m4_op(&"carved_post", Vector3i(16, 0, 86), {facing = Vector3i(0, 0, 1), height = 34})
	# Secondary open supply awning on NE corner (y = 0..24)
	var tim_g: StringName = st.mats.timber
	for sx: int in [82, 108]:
		st.fill_timber_box(Vector3i(sx, 0, 12), Vector3i(sx + 1, 24, 13), true, tim_g)
		st.fill_timber_box(Vector3i(sx, 0, 24), Vector3i(sx + 1, 20, 25), true, tim_g)
	for lz in range(11, 26):
		var ay := roundi(lerpf(25.0, 20.0, float(lz - 11) / 14.0))
		st.fill_box_g(Vector3i(81, ay - 1, lz), Vector3i(110, ay, lz), &"canvas", lz % 2)
	st.kit.crate(st.wp(92, 0, 15), Vector3i(8, 7, 8))

	st.door_world_pos = yr.anchors.door
	st.floors = [
		{id = &"ground", name = &"tent_interior", y = st.origin.y, rect = Rect2i(st.origin.x + yurt_x - 19, st.origin.z + yurt_z - 19, 38, 38), rooms = [&"tent_interior"]},
	]
	st.add_slot(&"sleep", &"herder_yurt_west", st.wp(yurt_x - 6, 0, yurt_z + 10), &"ground", &"tent_interior", Vector3i(-1, 0, 0), &"yurt_tent")
	st.add_slot(&"sleep", &"herder_yurt_east", st.wp(yurt_x + 6, 0, yurt_z + 10), &"ground", &"tent_interior", Vector3i(1, 0, 0), &"yurt_tent")
	st.add_slot(&"work", &"herder_paddock", st.wp(94, 0, 84), &"ground", &"yard", Vector3i(0, 0, -1), &"herd_fencing")
	st.cutaway_y = 26


# ===================================================================== 12. TOWNHOUSE ROW (Urban Civic)

static func _build_townhouse_row(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var tim_g: StringName = st.mats.timber
	var pl_a: StringName = st.mats.plaster
	var pl_b: StringName = &"whitewash" if (st.pal.groups.has(&"whitewash") and pl_a != &"whitewash") else (&"ochre" if st.pal.groups.has(&"ochre") else pl_a)
	var fl_g: StringName = st.mats.floor
	var roof_a: StringName = st.mats.roof
	var roof_b: StringName = &"tile" if (not bool(st.prof.is_underground) and st.pal.groups.has(&"tile") and roof_a != &"tile") else (&"slate" if (not bool(st.prof.is_underground) and st.pal.groups.has(&"slate")) else roof_a)
	var x0 := 14
	var x1 := 126
	var mid_x := 70  # Shared masonry firebreak party wall!
	var z0 := 18
	var z1 := 76
	var g_y := 5
	var u_y := 45    # rise = 40 -> 10 risers x 4.0!
	var u_top := 83
	var door_cx := 42

	# Urban cobbled street frontage + sidewalk
	st.paint_path(8, z1 + 1, st.lot.x - 8, st.lot.z - 2, st.mats.cobble)

	# Ground foundation & floor slab spanning both conjoined narrow townhouses
	st.fill_stone_box(Vector3i(x0, -6, z0), Vector3i(x1, g_y - 1, z1), st_g)
	st.fill_box_g(Vector3i(x0 + 2, g_y - 1, z0 + 2), Vector3i(x1 - 2, g_y - 1, z1 - 2), fl_g, -1)

	# Ground walls (west townhouse = pl_a, east townhouse = pl_b, shared stone party wall at mid_x-1..mid_x+1!)
	for lx in range(x0, x1 + 1):
		var pg := pl_a if lx < mid_x else pl_b
		var post := posmod(lx - x0, 14) <= 1
		for y in range(g_y, u_y - 1):
			var use_st := y <= g_y + 5
			var g := st_g if use_st else (tim_g if post else pg)
			st.put_g(lx, y, z0, g, 0 if post else -1)
			st.put_g(lx, y, z0 + 1, g, 1)
			st.put_g(lx, y, z1 - 1, g, 1)
			st.put_g(lx, y, z1, g, 0 if post else -1)
	for lz in range(z0, z1 + 1):
		st.fill_stone_box(Vector3i(x0, g_y, lz), Vector3i(x0 + 1, u_top, lz), st_g)
		st.fill_stone_box(Vector3i(x1 - 1, g_y, lz), Vector3i(x1, u_top, lz), st_g)
		# Shared firebreak masonry party wall (with wide interior connecting archway at z=46..62!)
		st.fill_stone_box(Vector3i(mid_x - 1, g_y, lz), Vector3i(mid_x + 1, u_top + 26, lz), st_g)
	st.clear_box(Vector3i(mid_x - 1, g_y, 46), Vector3i(mid_x + 1, g_y + 34, 62))
	st.clear_box(Vector3i(mid_x - 1, u_y, 48), Vector3i(mid_x + 1, u_y + 34, 64))
	# Clear stair landing archway through the party wall (z=z0+2..z0+20) while keeping stepped firebreak parapet intact above!
	st.clear_box(Vector3i(mid_x - 1, g_y, z0 + 2), Vector3i(mid_x + 1, u_y + 35, z0 + 20))

	# Jettied upper storey overhanging street (+Z by 4 vox -> uz1 = z1 + 4 = 80!) + corbel rows
	var uz1 := z1 + 4
	st.fill_timber_box(Vector3i(x0, u_y - 3, z0), Vector3i(x1, u_y - 2, uz1), false, tim_g)
	st.fill_box_g(Vector3i(x0 + 2, u_y - 1, z0 + 2), Vector3i(x1 - 2, u_y - 1, uz1 - 2), fl_g, -1)
	st.place_op(&"jetty_corbel", Vector3i(42, 0, z1), {standalone = false, half_w = 24, beam_y = u_y - 4})
	st.place_op(&"jetty_corbel", Vector3i(98, 0, z1), {standalone = false, half_w = 24, beam_y = u_y - 4})
	# Upper walls (y = u_y .. u_top)
	for lx in range(x0 + 2, x1 - 1):
		if absi(lx - mid_x) <= 1:
			continue
		var pg := pl_a if lx < mid_x else pl_b
		var post := posmod(lx - x0, 14) <= 1
		for y in range(u_y, u_top + 1):
			var g := tim_g if (post or y <= u_y + 1 or y >= u_top - 1) else pg
			st.put_g(lx, y, z0, g, 0 if post else -1)
			st.put_g(lx, y, z0 + 1, g, 1)
			st.put_g(lx, y, uz1 - 1, g, 1)
			st.put_g(lx, y, uz1, g, 0 if post else -1)

	# Twin distinct street-facing pitched gables (ridge along Z!) separated by proud stepped stone party parapet!
	_build_pitched_roof(st, x0, mid_x - 2, z0, uz1, u_top + 1, 2, 3, roof_a, pl_a, false)
	_build_pitched_roof(st, mid_x + 2, x1, z0, uz1, u_top + 1, 2, 3, roof_b, pl_b, false)
	# Projecting corbelled oriel bay window on east upper facade + shopfront & painted doors on ground!
	st.place_op(&"oriel_window", Vector3i(98, 0, uz1), {standalone = false, sill_y = u_y + 8})
	_carve_arch_door(st, door_cx, g_y, z1 - 1, z1, 7, 34, st_g)
	_build_entry_steps(st, door_cx, z1, 9, g_y, st_g)
	_carve_arch_door(st, 98, g_y, z1 - 1, z1, 7, 34, st_g)
	_build_entry_steps(st, 98, z1, 9, g_y, st_g)
	_wall_window(st, 26, g_y + 14, g_y + 26, z1 - 1, z1, true, false)
	_wall_window(st, 112, g_y + 14, g_y + 26, z1 - 1, z1, true, false)
	_wall_window(st, 42, u_y + 12, u_y + 24, uz1 - 1, uz1, true, false)
	# Street merchant sign on west shopfront corner
	st.place_op(&"merchant_sign", Vector3i(20, 0, z1 + 10), {facing = Vector3i(0, 0, 1)})

	# Straight 17-vox stair along north wall spanning cleanly across the east/west interior!
	var sl := _build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 26, st.origin.z + z0 + 2, STAIR_WIDTH, 1,
			st.origin.x + x0 + 2, st.origin.x + x1 - 2, st.origin.z + z0 + 2, st.origin.z + z1 - 2,
			&"ground", &"upper", STAIR_GOING, true, true)
	st.anchors[&"stair"] = sl

	# Interiors: west ground shop counter + shelves, east parlor hearth + table, upper twin bedchambers
	_counter(st, 18, g_y, 54, 14, 14, 12)
	_wall_shelf(st, 82, g_y, z0 + 2, 24, 24)
	_interior_hearth(st, x1 - 2, g_y, 52, Vector3i(-1, 0, 0), 34, 5)
	st.kit.table(st.wp(80, g_y, 44), 14, 10, 12)
	_ceiling_lantern(st, door_cx, u_y - 3, 56, g_y)
	_ceiling_lantern(st, 98, u_y - 3, 56, g_y)
	_pallet_bed(st, 22, u_y, 54, true, false)
	_pallet_bed(st, 88, u_y, 54, true, true)
	_floor_rug(st, 36, u_y, 50, 22, 18, 0)

	st.door_world_pos = st.wp(door_cx, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"shopfront_parlor", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, x1 - x0 - 4, z1 - z0 - 4), rooms = [&"shopfront", &"hearth_room"]},
		{id = &"upper", name = &"bedchamber", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, x1 - x0 - 4, uz1 - z0 - 4), rooms = [&"bedchamber"]},
	]
	st.add_slot(&"shop", &"townhouse_shop_counter", st.wp(42, g_y, 58), &"ground", &"shopfront", Vector3i(-1, 0, 0))
	st.add_slot(&"work", &"townhouse_hearth", st.wp(98, g_y, 58), &"ground", &"hearth_room", Vector3i(1, 0, 0))
	st.add_slot(&"sleep", &"townhouse_bed_w", st.wp(44, u_y, 58), &"upper", &"bedchamber", Vector3i(-1, 0, 0))
	st.add_slot(&"sleep", &"townhouse_bed_e", st.wp(82, u_y, 58), &"upper", &"bedchamber", Vector3i(1, 0, 0))
	st.cutaway_y = 38


# ===================================================================== 13. MERCHANT HOUSE (Urban Civic)

static func _build_merchant_house(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var tim_g: StringName = st.mats.timber
	var pl_g: StringName = st.mats.plaster
	var fl_g: StringName = st.mats.floor
	var roof_g: StringName = st.mats.roof
	var x0 := 22
	var x1 := 114
	var z0 := 18
	var z1 := 82
	var g_y := 7
	var u_y := 47  # rise = 40!
	var u_top := 85
	var cx := (x0 + x1) / 2

	st.paint_path(12, z1 + 1, st.lot.x - 12, st.lot.z - 2, st.mats.cobble)

	# Dressed ashlar/brick ground mercantile floor + rear warehouse wing aesthetic
	st.fill_stone_box(Vector3i(x0, -6, z0), Vector3i(x1, g_y - 1, z1), st_g)
	st.fill_box_g(Vector3i(x0 + 3, g_y - 1, z0 + 3), Vector3i(x1 - 3, g_y - 1, z1 - 3), fl_g, -1)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x1, u_y - 1, z0 + 2), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z1 - 2), Vector3i(x1, u_y - 1, z1), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x0 + 2, u_y - 1, z1), st_g)
	st.fill_stone_box(Vector3i(x1 - 2, g_y, z0), Vector3i(x1, u_y - 1, z1), st_g)

	# Jettied timber-framed upper burgher storey (+4 vox south overhang!) + corbels
	var uz1 := z1 + 4
	st.fill_timber_box(Vector3i(x0 - 2, u_y - 3, z0 - 1), Vector3i(x1 + 2, u_y - 2, uz1), false, tim_g)
	st.fill_box_g(Vector3i(x0 + 1, u_y - 1, z0 + 1), Vector3i(x1 - 1, u_y - 1, uz1 - 1), fl_g, -1)
	st.place_op(&"jetty_corbel", Vector3i(cx, 0, z1), {standalone = false, half_w = 40, beam_y = u_y - 4})

	for lx in range(x0, x1 + 1):
		var stud := posmod(lx - x0, 8) <= 1
		for y in range(u_y, u_top + 1):
			var g := tim_g if (stud or y <= u_y + 1 or y >= u_top - 1) else pl_g
			st.put_g(lx, y, z0, g, 0 if stud else -1)
			st.put_g(lx, y, z0 + 1, g, 1)
			st.put_g(lx, y, uz1 - 1, g, 1)
			st.put_g(lx, y, uz1, g, 0 if stud else -1)
	for lz in range(z0, uz1 + 1):
		var stud := posmod(lz - z0, 12) <= 1
		for y in range(u_y, u_top + 1):
			var g := tim_g if (stud or y <= u_y + 1 or y >= u_top - 1) else pl_g
			st.put_g(x0, y, lz, g, 0 if stud else -1)
			st.put_g(x0 + 1, y, lz, g, 1)
			st.put_g(x1 - 1, y, lz, g, 1)
			st.put_g(x1, y, lz, g, 0 if stud else -1)

	# Street-facing grand gable roof + projecting attic loading hoist beam & pulley!
	var apex := _build_pitched_roof(st, x0, x1, z0, uz1, u_top + 1, 3, 4, roof_g, pl_g, false)
	if not bool(st.prof.is_underground):
		st.fill_timber_box(Vector3i(cx - 1, apex - 8, uz1), Vector3i(cx + 1, apex - 6, uz1 + 12), false, tim_g)
		for y in range(apex - 22, apex - 8):
			st.put_g(cx, y, uz1 + 10, &"rope", y % 2)
		st.fill_box_g(Vector3i(cx - 1, apex - 24, uz1 + 9), Vector3i(cx + 1, apex - 22, uz1 + 11), &"iron", 0)

	# Projecting carved oriel window on upper facade + street doorway + large shop windows + merchant sign!
	st.place_op(&"oriel_window", Vector3i(cx - 22, 0, uz1), {standalone = false, sill_y = u_y + 8})
	_wall_window(st, cx + 22, u_y + 12, u_y + 24, uz1 - 1, uz1, true, false)
	_carve_arch_door(st, cx, g_y, z1 - 2, z1, 8, 34, st_g)
	_build_entry_steps(st, cx, z1, 10, g_y, st_g)
	_wall_window(st, cx - 26, g_y + 12, g_y + 26, z1 - 2, z1, true, false)
	_wall_window(st, cx + 26, g_y + 12, g_y + 26, z1 - 2, z1, true, false)
	st.place_op(&"merchant_sign", Vector3i(cx + 38, 0, z1 + 14), {facing = Vector3i(0, 0, 1)})
	_exterior_chimney(st, x0 - 2, 50, apex + 6)

	# Straight 17-vox stair along north wall g_y=7 -> u_y=47!
	var sl := _build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 42, st.origin.z + z0 + 3, STAIR_WIDTH, 1,
			st.origin.x + x0 + 2, st.origin.x + x1 - 2, st.origin.z + z0 + 2, st.origin.z + z1 - 2,
			&"ground", &"upper", STAIR_GOING, true, true)
	st.anchors[&"stair"] = sl

	# Ground mercantile floor: brass counting desk, stocked wall shelves, warehouse crates & barrels
	st.place_op(&"counting_desk", Vector3i(x0 + 20, g_y, 56), {facing = Vector3i(0, 0, 1)})
	_wall_shelf(st, x1 - 26, g_y, z0 + 4, 20, 24)
	st.kit.crate(st.wp(x1 - 16, g_y, 64), Vector3i(9, 8, 9))
	st.kit.barrel(st.wp(x1 - 24, g_y, 70), 3, 8)
	_ceiling_lantern(st, cx, u_y - 3, 62, g_y)
	# Upper rich solar & bedchamber
	_interior_hearth(st, x0 + 2, u_y, 54, Vector3i(1, 0, 0), 34, 5)
	_pallet_bed(st, x1 - 24, u_y, 54, true, true)
	_floor_rug(st, cx - 16, u_y, 52, 32, 22, 0)
	st.kit.table(st.wp(cx - 10, u_y, 56), 18, 12, 12)

	st.door_world_pos = st.wp(cx, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"shopfront", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 3, st.origin.z + z0 + 3, x1 - x0 - 6, z1 - z0 - 6), rooms = [&"shopfront", &"counting_room", &"storeroom"]},
		{id = &"upper", name = &"solar", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, x1 - x0 - 4, uz1 - z0 - 4), rooms = [&"hearth_room", &"bedchamber"]},
	]
	st.add_slot(&"shop", &"merchant_counter", st.wp(x0 + 20, g_y, 68), &"ground", &"shopfront", Vector3i(0, 0, -1), &"counting_desk")
	st.add_slot(&"work", &"merchant_store", st.wp(cx, g_y, 60), &"ground", &"storeroom", Vector3i(1, 0, 0))
	st.add_slot(&"sleep", &"merchant_bed", st.wp(x1 - 30, u_y, 60), &"upper", &"bedchamber", Vector3i(1, 0, 0))
	st.add_slot(&"sleep", &"merchant_parlor_seat", st.wp(cx - 22, u_y, 60), &"upper", &"hearth_room", Vector3i(1, 0, 0))
	st.cutaway_y = 38


# ===================================================================== 14. TENEMENT (Urban Civic)

static func _build_tenement(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var tim_g: StringName = st.mats.timber
	var pl_g: StringName = st.mats.plaster
	var fl_g: StringName = st.mats.floor
	var roof_g: StringName = st.mats.roof
	var x0 := 14
	var x1 := 120
	var z0 := 14
	var z1 := 68
	var g_y := 4
	var u_y := 44  # rise = 40 -> 10 risers x 4.0!
	var u_top := 82
	var door_cx := 38

	# Cobbled front alley & raised courtyard apron terrace (y=4, z=69..89) with flush single 4-vox step from street z>=90!
	st.paint_path(8, 88, st.lot.x - 8, st.lot.z - 2, st.mats.cobble)
	st.fill_stone_box(Vector3i(x0, -6, z0), Vector3i(x1, g_y - 1, 89), st_g)
	st.fill_box_g(Vector3i(x0 + 2, g_y - 1, z0 + 2), Vector3i(x1 - 2, g_y - 1, z1 - 2), fl_g, -1)

	# 2-storey dense timber-and-plaster lodging block (x=14..120, z=14..68)
	for lx in range(x0, x1 + 1):
		var post := posmod(lx - x0, 15) <= 1
		for y in range(g_y, u_top + 1):
			var g := tim_g if (post or y == u_y - 1 or y == u_top) else pl_g
			st.put_g(lx, y, z0, g, 0 if post else -1)
			st.put_g(lx, y, z0 + 1, g, 1)
			st.put_g(lx, y, z1 - 1, g, 1)
			st.put_g(lx, y, z1, g, 0 if post else -1)
	for lz in range(z0, z1 + 1):
		var post := posmod(lz - z0, 14) <= 1
		for y in range(g_y, u_top + 1):
			var g := tim_g if (post or y == u_y - 1 or y == u_top) else pl_g
			st.put_g(x0, y, lz, g, 0 if post else -1)
			st.put_g(x0 + 1, y, lz, g, 1)
			st.put_g(x1 - 1, y, lz, g, 1)
			st.put_g(x1, y, lz, g, 0 if post else -1)
	st.fill_timber_box(Vector3i(x0 + 1, u_y - 2, z0 + 1), Vector3i(x1 - 1, u_y - 1, z1 - 1), false, fl_g)

	# Signature overhanging covered exterior timber balcony gallery (z = 69..90 at y = u_y = 44)!
	st.fill_timber_box(Vector3i(x0, u_y - 2, z1 + 1), Vector3i(x1, u_y - 1, 90), false, fl_g)
	for px: int in [x0, 50, 100, x1 - 1]:
		st.fill_timber_box(Vector3i(px, g_y, 89), Vector3i(px + 1, u_top, 90), true, tim_g)
	# Upper gallery balustrade railing along z=90 (y = u_y .. u_y+12)
	for lx in range(x0, x1 + 1):
		if posmod(lx - x0, 8) == 0:
			st.fill_timber_box(Vector3i(lx, u_y, 90), Vector3i(lx, u_y + 12, 90), true, tim_g)
		else:
			st.put_g(lx, u_y + 6, 90, st.mats.plank, 1)
			st.put_g(lx, u_y + 12, 90, tim_g, 0)

	# Continuous pitched roof sheltering BOTH main block AND exterior upper gallery!
	_build_pitched_roof(st, x0, x1, z0, 90, u_top + 1, 3, 3, roof_g, pl_g, true)

	# Ground & upper lodging doors + windows (east upper door x=109 opens directly off the 20x21 upper stair landing!)
	_carve_arch_door(st, door_cx, g_y, z1 - 1, z1, 7, 34, tim_g)
	_carve_arch_door(st, door_cx, u_y, z1 - 1, z1, 7, 34, tim_g)
	_carve_arch_door(st, 109, u_y, z1 - 1, z1, 7, 34, tim_g)
	_wall_window(st, 68, g_y + 14, g_y + 24, z1 - 1, z1, true, false)
	_wall_window(st, 98, g_y + 14, g_y + 24, z1 - 1, z1, true, false)
	_wall_window(st, 68, u_y + 12, u_y + 22, z1 - 1, z1, true, false)

	# Authentic Covered Exterior Wooden Stair climbing along the courtyard terrace (x = 54..98 -> open landing x=99..119!)
	var sl := _build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 54, st.origin.z + 71, STAIR_WIDTH, 1,
			st.origin.x + x0, st.origin.x + x1, st.origin.z + z1, st.origin.z + 90,
			&"ground", &"upper", STAIR_GOING, true, true)
	st.anchors[&"stair"] = sl

	# Courtyard laundry rack & shared fuel crates on street side
	st.place_op(&"laundry_rack", Vector3i(88, 0, 104), {facing = Vector3i(0, 0, 1)})
	st.kit.crate(st.wp(18, 0, 102), Vector3i(9, 8, 9))

	# Dense subdivided lodging rooms: ground beds + shared table + hearth, upper multi-bed dormitory
	_interior_hearth(st, x0 + 2, g_y, 40, Vector3i(1, 0, 0), 34, 5)
	_pallet_bed(st, 60, g_y, z0 + 6, true, false)
	_pallet_bed(st, 96, g_y, z0 + 6, true, false)
	st.kit.table(st.wp(74, g_y, 44), 16, 10, 12)
	_ceiling_lantern(st, door_cx, u_y - 3, 44, g_y)
	_ceiling_lantern(st, 88, u_y - 3, 44, g_y)
	_pallet_bed(st, 20, u_y, z0 + 6, true, false)
	_pallet_bed(st, 58, u_y, z0 + 6, true, false)
	_pallet_bed(st, 96, u_y, z0 + 6, true, false)
	st.kit.table(st.wp(58, u_y, 44), 14, 10, 12)

	st.door_world_pos = st.wp(door_cx, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"dormitory_lower", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, x1 - x0 - 4, z1 - z0 - 4), rooms = [&"dormitory", &"hearth_room"]},
		{id = &"upper", name = &"dormitory_upper", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, x1 - x0 - 4, z1 - z0 - 4), rooms = [&"dormitory"]},
	]
	st.add_slot(&"sleep", &"tenement_bed_g1", st.wp(68, g_y, z0 + 22), &"ground", &"dormitory", Vector3i(0, 0, -1))
	st.add_slot(&"work", &"tenement_courtyard", st.wp(door_cx, g_y, 82), &"ground", &"hearth_room", Vector3i(0, 0, 1))
	st.add_slot(&"sleep", &"tenement_bed_u1", st.wp(38, u_y, 44), &"upper", &"dormitory", Vector3i(0, 0, -1))
	st.add_slot(&"sleep", &"tenement_bed_u2", st.wp(96, u_y, 44), &"upper", &"dormitory", Vector3i(0, 0, -1))
	st.cutaway_y = 38


# ===================================================================== 15. NOBLE MANSION (Urban Civic)

static func _build_noble_mansion(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var tim_g: StringName = st.mats.timber
	var pl_g: StringName = &"whitewash" if (not bool(st.prof.is_underground) and st.pal.groups.has(&"whitewash")) else st.mats.plaster
	var fl_g: StringName = st.mats.floor
	var roof_g: StringName = &"slate" if (not bool(st.prof.is_underground) and st.pal.groups.has(&"slate")) else st.mats.roof
	var cx := 78
	var gate_z := 118
	var x0 := 20
	var x1 := 136
	var z0 := 14
	var z1 := 68
	var g_y := 7
	var u_y := 47  # rise = 40!
	var u_top := 85

	# Walled cobbled noble forecourt with front gatehouse arch, octagonal stone fountain & herb beds!
	st.paint_path(16, z1 + 1, 140, gate_z + 1, st.mats.cobble)
	st.paint_path(cx - 12, gate_z + 1, cx + 12, st.lot.z - 2, st.mats.cobble)
	st.fill_stone_box(Vector3i(16, -2, gate_z - 2), Vector3i(cx - 15, 22, gate_z + 2), st_g)
	st.fill_stone_box(Vector3i(cx + 15, -2, gate_z - 2), Vector3i(140, 22, gate_z + 2), st_g)
	st.fill_stone_box(Vector3i(16, -2, z1), Vector3i(19, 22, gate_z), st_g)
	st.fill_stone_box(Vector3i(137, -2, z1), Vector3i(140, 22, gate_z), st_g)
	st.place_op(&"courtyard_arch", Vector3i(cx, 0, gate_z), {facing = Vector3i(0, 0, 1), open_hw = 10, pier_w = 5, spring_y = 34})
	# Central carved stone fountain (z=80..98, front plinth 98..101 -> leaves wide 16-vox carriage lane z=102..117 to gate!) + flanking herb beds
	st.place_op(&"fountain_court", Vector3i(cx, 0, 89), {facing = Vector3i(0, 0, 1), radius = 9})
	_herb_bed(st, 24, 84, 46, 104)
	_herb_bed(st, 110, 84, 132, 104)

	# Grand H-plan 2-storey stone-ground & fine timber-upper noble residence!
	st.fill_stone_box(Vector3i(x0, -6, z0), Vector3i(x1, g_y - 1, z1), st_g)
	st.fill_box_g(Vector3i(x0 + 3, g_y - 1, z0 + 3), Vector3i(x1 - 3, g_y - 1, z1 - 3), fl_g, -1)
	# Dressed ashlar ground storey walls (y = g_y .. u_y - 1)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x1, u_y - 1, z0 + 2), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z1 - 2), Vector3i(x1, u_y - 1, z1), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x0 + 2, u_y - 1, z1), st_g)
	st.fill_stone_box(Vector3i(x1 - 2, g_y, z0), Vector3i(x1, u_y - 1, z1), st_g)
	# Projecting twin south corner wing pavilions (x=20..44 and x=112..136 extending z=68..78!)
	for wx0: int in [x0, x1 - 24]:
		st.fill_stone_box(Vector3i(wx0, -4, z1), Vector3i(wx0 + 24, u_y - 1, z1 + 10), st_g)
		st.clear_box(Vector3i(wx0 + 3, g_y, z1 - 2), Vector3i(wx0 + 21, u_y - 2, z1 + 7))
		st.fill_box_g(Vector3i(wx0 + 3, g_y - 1, z1 - 2), Vector3i(wx0 + 21, g_y - 1, z1 + 7), fl_g, -1)
		_wall_window(st, wx0 + 12, g_y + 14, g_y + 26, z1 + 8, z1 + 10, true, true)
	# Upper floor deck & balustrade terrace overlooking the fountain courtyard!
	st.fill_stone_box(Vector3i(x0, u_y - 2, z0), Vector3i(x1, u_y - 1, z1 + 10), st_g)
	st.fill_box_g(Vector3i(x0 + 2, u_y - 1, z0 + 2), Vector3i(x1 - 2, u_y - 1, z1 + 8), fl_g, -1)
	for lx in range(x0 + 24, x1 - 23):
		if posmod(lx, 6) == 0:
			st.fill_stone_box(Vector3i(lx, u_y, z1 + 9), Vector3i(lx, u_y + 12, z1 + 10), st_g)
		else:
			st.put_g(lx, u_y + 12, z1 + 10, st_g, 3 if float(st.pal.groups[st_g].size()) > 3 else 0)

	# Upper noble storey walls (y = u_y .. u_top) + central oriel bay window + banners!
	for lx in range(x0, x1 + 1):
		var post := posmod(lx - x0, 14) <= 1
		for y in range(u_y, u_top + 1):
			var g := tim_g if (post or y <= u_y + 1 or y >= u_top - 1) else pl_g
			st.put_g(lx, y, z0, g, 0 if post else -1)
			st.put_g(lx, y, z0 + 1, g, 1)
			st.put_g(lx, y, z1 - 1, g, 1)
			st.put_g(lx, y, z1, g, 0 if post else -1)
	for lz in range(z0, z1 + 1):
		var post := posmod(lz - z0, 14) <= 1
		for y in range(u_y, u_top + 1):
			var g := tim_g if (post or y <= u_y + 1 or y >= u_top - 1) else pl_g
			st.put_g(x0, y, lz, g, 0 if post else -1)
			st.put_g(x0 + 1, y, lz, g, 1)
			st.put_g(x1 - 1, y, lz, g, 1)
			st.put_g(x1, y, lz, g, 0 if post else -1)
	_build_pitched_roof(st, x0, x1, z0, z1, u_top + 1, 4, 4, roof_g, pl_g, true)
	st.place_op(&"oriel_window", Vector3i(cx, 0, z1), {standalone = false, sill_y = u_y + 8})
	_wall_banner(st, x0 + 12, u_y - 6, z1 + 11, 4, 16)
	_wall_banner(st, x1 - 12, u_y - 6, z1 + 11, 4, 16)

	# Mansion front grand portal & steps
	_carve_arch_door(st, cx, g_y, z1 - 2, z1, 8, 34, st_g)
	_build_entry_steps(st, cx, z1, 10, g_y, st_g)

	# Ceremonial 17-vox straight stair along north inner wall g_y=7 -> u_y=47!
	var sl := _build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 54, st.origin.z + z0 + 3, STAIR_WIDTH, 1,
			st.origin.x + x0 + 2, st.origin.x + x1 - 2, st.origin.z + z0 + 2, st.origin.z + z1 - 2,
			&"hall", &"upper", STAIR_GOING, true, true)
	st.anchors[&"stair"] = sl

	# Grand banquet hall & opulent upper solar
	_interior_hearth(st, x0 + 3, g_y, 44, Vector3i(1, 0, 0), 34, 6)
	_floor_rug(st, cx - 22, g_y, 44, 44, 18, 0)
	st.kit.table(st.wp(cx + 16, g_y, 46), 24, 12, 12)
	_ceiling_lantern(st, cx, u_y - 3, 52, g_y)
	_pallet_bed(st, x0 + 8, u_y, 46, true, true)
	_pallet_bed(st, x1 - 28, u_y, 46, true, true)
	_floor_rug(st, cx - 18, u_y, 46, 36, 16, 1)
	st.kit.chest(st.wp(cx - 7, u_y, 54), Vector3i(1, 0, 0), Vector3i(0, 0, -1), false)

	st.door_world_pos = st.wp(cx, 0, gate_z)
	st.floors = [
		{id = &"ground", name = &"forecourt", y = st.origin.y, rect = Rect2i(st.origin.x + 20, st.origin.z + 78, 116, 38), rooms = [&"yard"]},
		{id = &"hall", name = &"great_hall", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 3, st.origin.z + z0 + 3, x1 - x0 - 6, z1 - z0 - 6), rooms = [&"great_hall", &"kitchen"]},
		{id = &"upper", name = &"solar", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, x1 - x0 - 4, z1 - z0 - 4), rooms = [&"solar", &"noble_bedchamber"]},
	]
	st.add_slot(&"hall", &"mansion_great_hall", st.wp(cx, g_y, 52), &"hall", &"great_hall", Vector3i(0, 0, -1))
	st.add_slot(&"work", &"mansion_fountain_court", st.wp(cx, 0, 109), &"ground", &"yard", Vector3i(0, 0, -1), &"fountain_court")
	st.add_slot(&"sleep", &"mansion_noble_w", st.wp(x0 + 30, u_y, 52), &"upper", &"noble_bedchamber", Vector3i(-1, 0, 0))
	st.add_slot(&"sleep", &"mansion_noble_e", st.wp(x1 - 34, u_y, 52), &"upper", &"solar", Vector3i(1, 0, 0))
	st.cutaway_y = 38


# ===================================================================== 16. WATCH HOUSE (Urban Civic)

static func _build_watch_house(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var tim_g: StringName = st.mats.timber
	var pl_g: StringName = st.mats.plaster
	var fl_g: StringName = st.mats.floor
	var roof_g: StringName = &"slate" if (not bool(st.prof.is_underground) and st.pal.groups.has(&"slate")) else st.mats.roof
	var x0 := 18
	var x1 := 106
	var z0 := 16
	var z1 := 76
	var g_y := 7
	var u_y := 47  # rise = 40!
	var u_top := 83
	var cx := (x0 + x1) / 2

	st.paint_path(10, z1 + 1, st.lot.x - 10, st.lot.z - 2, st.mats.cobble)

	# Fortified stone ground guardhouse + timber upper watch quarters
	st.fill_stone_box(Vector3i(x0, -6, z0), Vector3i(x1, g_y - 1, z1), st_g)
	st.fill_box_g(Vector3i(x0 + 3, g_y - 1, z0 + 3), Vector3i(x1 - 3, g_y - 1, z1 - 3), fl_g, -1)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x1, u_y - 1, z0 + 2), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z1 - 2), Vector3i(x1, u_y - 1, z1), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x0 + 2, u_y - 1, z1), st_g)
	st.fill_stone_box(Vector3i(x1 - 2, g_y, z0), Vector3i(x1, u_y - 1, z1), st_g)
	st.fill_timber_box(Vector3i(x0, u_y - 2, z0), Vector3i(x1, u_y - 1, z1), false, fl_g)

	for lx in range(x0, x1 + 1):
		var post := posmod(lx - x0, 14) <= 1
		for y in range(u_y, u_top + 1):
			var g := tim_g if (post or y <= u_y + 1 or y >= u_top - 1) else pl_g
			st.put_g(lx, y, z0, g, 0 if post else -1)
			st.put_g(lx, y, z0 + 1, g, 1)
			st.put_g(lx, y, z1 - 1, g, 1)
			st.put_g(lx, y, z1, g, 0 if post else -1)
	for lz in range(z0, z1 + 1):
		var post := posmod(lz - z0, 14) <= 1
		for y in range(u_y, u_top + 1):
			var g := tim_g if (post or y <= u_y + 1 or y >= u_top - 1) else pl_g
			st.put_g(x0, y, lz, g, 0 if post else -1)
			st.put_g(x0 + 1, y, lz, g, 1)
			st.put_g(x1 - 1, y, lz, g, 1)
			st.put_g(x1, y, lz, g, 0 if post else -1)

	# Pitched slate roof crowned by prominent Civic Alarm Bell Turret!
	var apex := _build_pitched_roof(st, x0, x1, z0, z1, u_top + 1, 4, 3, roof_g, pl_g, true)
	st.place_op(&"bell_turret", Vector3i(cx, apex - 4, (z0 + z1) / 2), {facing = Vector3i(0, 0, 1)})

	# South arched watch doorway + steps + red fire-bucket rack + propped fire ladder + civic notice board!
	_carve_arch_door(st, cx, g_y, z1 - 2, z1, 7, 34, st_g)
	_build_entry_steps(st, cx, z1, 9, g_y, st_g)
	_wall_window(st, cx - 24, g_y + 15, g_y + 25, z1 - 2, z1, true, false)
	_wall_window(st, cx + 24, g_y + 15, g_y + 25, z1 - 2, z1, true, false)
	_wall_window(st, cx, u_y + 12, u_y + 22, z1 - 1, z1, true, false)
	_wall_torch(st, cx - 12, 38, z1 + 1, 1)
	_wall_torch(st, cx + 12, 38, z1 + 1, 1)
	# Red Fire-Brigade Bucket Rack (x = x0+4 .. x0+22, z = z1+1..z1+4)
	st.fill_timber_box(Vector3i(x0 + 4, 0, z1 + 1), Vector3i(x0 + 5, 16, z1 + 2), true, tim_g)
	st.fill_timber_box(Vector3i(x0 + 21, 0, z1 + 1), Vector3i(x0 + 22, 16, z1 + 2), true, tim_g)
	st.fill_timber_box(Vector3i(x0 + 4, 14, z1 + 1), Vector3i(x0 + 22, 15, z1 + 2), false, tim_g)
	for bx: int in [x0 + 7, x0 + 12, x0 + 17]:
		st.fill_box_g(Vector3i(bx, 8, z1 + 2), Vector3i(bx + 2, 13, z1 + 4), &"rpaint", 0)
		st.put_g(bx + 1, 14, z1 + 3, &"iron", 0)
	# Civic notice board on SE forecourt
	st.place_m5_op(&"notice_board", Vector3i(x1 - 14, 0, z1 + 16), {facing = Vector3i(0, 0, 1)})

	# Straight 17-vox stair along north inner wall g_y=7 -> u_y=47!
	var sl := _build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 38, st.origin.z + z0 + 3, STAIR_WIDTH, 1,
			st.origin.x + x0 + 2, st.origin.x + x1 - 2, st.origin.z + z0 + 2, st.origin.z + z1 - 2,
			&"ground", &"upper", STAIR_GOING, true, true)
	st.anchors[&"stair"] = sl

	# Ground guardroom: duty table, weapon rack, detention bench, barrels; Upper: watch bunks
	st.kit.table(st.wp(x1 - 26, g_y, 52), 16, 10, 12)
	st.fill_timber_box(Vector3i(x0 + 5, g_y, 50), Vector3i(x0 + 7, g_y + 18, 66), true, tim_g)
	for pz: int in [53, 57, 61]:
		st.fill_box_g(Vector3i(x0 + 6, g_y, pz), Vector3i(x0 + 6, g_y + 18, pz), &"iron", 1)
	_ceiling_lantern(st, cx, u_y - 3, 56, g_y)
	_pallet_bed(st, x0 + 6, u_y, 52, true, false)
	_pallet_bed(st, x1 - 24, u_y, 52, true, false)

	st.door_world_pos = st.wp(cx, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"guardroom", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 3, st.origin.z + z0 + 3, x1 - x0 - 6, z1 - z0 - 6), rooms = [&"guardroom", &"storeroom"]},
		{id = &"upper", name = &"watch_bunks", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, x1 - x0 - 4, z1 - z0 - 4), rooms = [&"guardroom"]},
	]
	st.add_slot(&"work", &"watch_duty_post", st.wp(cx, g_y, 56), &"ground", &"guardroom", Vector3i(0, 0, 1))
	st.add_slot(&"work", &"watch_notice_board", st.wp(x1 - 14, 0, z1 + 24), &"ground", &"guardroom", Vector3i(0, 0, -1), &"notice_board")
	st.add_slot(&"sleep", &"watch_bunk_w", st.wp(x0 + 28, u_y, 56), &"upper", &"guardroom", Vector3i(-1, 0, 0))
	st.add_slot(&"sleep", &"watch_bunk_e", st.wp(x1 - 30, u_y, 56), &"upper", &"guardroom", Vector3i(1, 0, 0))
	st.cutaway_y = 38


# ===================================================================== 17. BATHHOUSE (Urban Civic)

static func _build_bathhouse(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var tile_g: StringName = &"whitewash" if (not bool(st.prof.is_underground) and st.pal.groups.has(&"whitewash")) else st.mats.plaster
	var dome_g: StringName = &"tile" if (not bool(st.prof.is_underground) and st.pal.groups.has(&"tile")) else st.mats.roof
	var x0 := 18
	var x1 := 118
	var z0 := 18
	var z1 := 94
	var g_y := 5
	var wall_top := 47  # 42 vox tall vaulted bath hall!
	var cx := (x0 + x1) / 2
	var cz := (z0 + z1) / 2

	st.paint_path(cx - 12, z1 + 1, cx + 12, st.lot.z - 2, st.mats.cobble)

	# Heavy Romanesque/medieval ashlar bathhouse block
	st.fill_stone_box(Vector3i(x0, -6, z0), Vector3i(x1, g_y - 1, z1), st_g)
	# Tiled bathhouse floor
	for lz in range(z0 + 3, z1 - 2):
		for lx in range(x0 + 3, x1 - 2):
			var chk := posmod(lx / 3 + lz / 3, 2) == 0
			st.put_g(lx, g_y - 1, lz, tile_g if chk else st_g, 0)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x1, wall_top, z0 + 2), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z1 - 2), Vector3i(x1, wall_top, z1), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x0 + 2, wall_top, z1), st_g)
	st.fill_stone_box(Vector3i(x1 - 2, g_y, z0), Vector3i(x1, wall_top, z1), st_g)
	# Corner quoins & moulded cornice
	st.fill_box_g(Vector3i(x0 - 1, wall_top + 1, z0 - 1), Vector3i(x1 + 1, wall_top + 2, z1 + 1), st_g, 3 if float(st.pal.groups[st_g].size()) > 3 else 0)
	# Clear circular central hall ceiling opening strictly inside the dome drum (zero corner gaps!)
	for lz in range(z0 + 4, z1 - 3):
		for lx in range(x0 + 4, x1 - 3):
			if Vector2(float(lx - cx), float(lz - cz)).length() < 34.5:
				st.put_w(st.wp(lx, wall_top + 1, lz), 0)
				st.put_w(st.wp(lx, wall_top + 2, lz), 0)

	# Iconic Stepped Octagonal Masonry Bathhouse Dome + Glazed Steam-Oculus Lantern!
	if not bool(st.prof.is_underground):
		var dome_h := 34
		for dy in range(1, dome_h + 1):
			var t := float(dy) / float(dome_h)
			var r_out := maxf(6.8, 39.0 * sqrt(maxf(0.03, 1.0 - t * t * 0.97)))
			var r_in := maxf(4.2, r_out - 3.6)
			var ri := ceili(r_out)
			for dz in range(-ri, ri + 1):
				for dx in range(-ri, ri + 1):
					var d := Vector2(float(dx), float(dz)).length()
					if d <= r_out and d >= r_in:
						var rib := posmod(roundi(atan2(float(dz), float(dx)) * 8.0 / PI), 2) == 0
						st.put_g(cx + dx, wall_top + 2 + dy, cz + dz, st_g if rib else dome_g, dy % 2)
		# Moulded stone oculus collar ring bridging dome crown cleanly to lantern base (0 floaters!)
		var oy := wall_top + 2 + dome_h
		for dy in range(-1, 1):
			for dz in range(-10, 11):
				for dx in range(-10, 11):
					var d := Vector2(float(dx), float(dz)).length()
					if d <= 9.8 and d >= 4.2:
						st.put_g(cx + dx, oy + dy, cz + dz, st_g, 0)
		# Glazed oculus steam lantern crowning the dome apex (y = oy .. oy+11)
		for dy in range(0, 9):
			for dz in range(-6, 7):
				for dx in range(-6, 7):
					var d := Vector2(float(dx), float(dz)).length()
					if d <= 6.2 and d >= 4.2:
						var post := absi(dx) <= 1 or absi(dz) <= 1
						st.put_g(cx + dx, oy + dy, cz + dz, st_g if (post or dy == 0 or dy >= 7) else &"pane", 0)
		st.fill_box_g(Vector3i(cx - 5, oy + 8, cz - 5), Vector3i(cx + 5, oy + 9, cz + 5), dome_g, 0)
		st.fill_box_g(Vector3i(cx - 2, oy + 10, cz - 2), Vector3i(cx + 2, oy + 11, cz + 2), &"brass", 1)
	# Tall rear hypocaust furnace chimney on north wall!
	_exterior_chimney(st, cx, z0 - 2, wall_top + 38)

	# South grand arched portico doorway + steps + stained clerestory windows
	_carve_arch_door(st, cx, g_y, z1 - 2, z1, 8, 34, st_g)
	_build_entry_steps(st, cx, z1, 10, g_y, st_g)
	_wall_window(st, cx - 26, g_y + 18, g_y + 30, z1 - 2, z1, true, true)
	_wall_window(st, cx + 26, g_y + 18, g_y + 30, z1 - 2, z1, true, true)
	_wall_torch(st, cx - 14, 38, z1 + 1, 1)
	_wall_torch(st, cx + 14, 38, z1 + 1, 1)

	# Grand central tiled sunken plunge bath pool (M8TownOps.bath_pool) + corner stone columns + changing benches!
	st.place_op(&"bath_pool", Vector3i(cx, g_y, cz - 4), {facing = Vector3i(0, 0, 1), half_x = 16, half_z = 12})
	# Four corner colonnade pillars framing the bath hall
	for px: int in [x0 + 12, x1 - 14]:
		for pz: int in [z0 + 12, z1 - 16]:
			st.fill_stone_box(Vector3i(px, g_y, pz), Vector3i(px + 2, wall_top, pz + 2), st_g)
	# Changing benches & folded linen towels along west & east aisles
	st.fill_timber_box(Vector3i(x0 + 5, g_y, cz - 10), Vector3i(x0 + 9, g_y + 6, cz + 12), false)
	st.fill_box_g(Vector3i(x0 + 6, g_y + 7, cz - 6), Vector3i(x0 + 8, g_y + 8, cz - 2), &"linen", 0)
	st.fill_timber_box(Vector3i(x1 - 9, g_y, cz - 10), Vector3i(x1 - 5, g_y + 6, cz + 12), false)
	st.fill_box_g(Vector3i(x1 - 8, g_y + 7, cz + 2), Vector3i(x1 - 6, g_y + 8, cz + 6), &"linen", 1)

	st.door_world_pos = st.wp(cx, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"bath_hall", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 3, st.origin.z + z0 + 3, x1 - x0 - 6, z1 - z0 - 6), rooms = [&"bath_hall", &"hearth_room"]},
	]
	st.add_slot(&"bath", &"bathhouse_pool_south", st.wp(cx, g_y, z1 - 14), &"ground", &"bath_hall", Vector3i(0, 0, -1), &"bath_pool")
	st.add_slot(&"bath", &"bathhouse_pool_west", st.wp(x0 + 22, g_y, cz), &"ground", &"bath_hall", Vector3i(1, 0, 0), &"bath_pool")
	st.add_slot(&"work", &"bathhouse_attendant", st.wp(x1 - 22, g_y, cz), &"ground", &"bath_hall", Vector3i(-1, 0, 0))
	st.cutaway_y = 36


# ===================================================================== 18. ALMSHOUSE (Urban Civic)

static func _build_almshouse(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var tim_g: StringName = st.mats.timber
	var pl_g: StringName = st.mats.plaster
	var fl_g: StringName = st.mats.floor
	var roof_g: StringName = st.mats.roof
	var x0 := 14
	var x1 := 130
	var z0 := 14
	var z1 := 70
	var g_y := 7
	var u_y := 47  # rise = 40!
	var u_top := 83
	var door_cx := 62

	st.paint_path(door_cx - 10, z1 + 1, door_cx + 10, st.lot.z - 2, st.mats.path)
	# Flanking front medicinal herb gardens!
	_herb_bed(st, 16, z1 + 12, 46, z1 + 32)
	_herb_bed(st, 82, z1 + 12, 118, z1 + 32)

	# Long 2-storey stone-and-plaster charitable hospice + east stained-glass chapel wing!
	st.fill_stone_box(Vector3i(x0, -6, z0), Vector3i(x1, g_y - 1, z1), st_g)
	st.fill_box_g(Vector3i(x0 + 3, g_y - 1, z0 + 3), Vector3i(x1 - 3, g_y - 1, z1 - 3), fl_g, -1)
	# Ground stone walls + upper plaster-and-timber walls
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x1, u_y - 1, z0 + 2), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z1 - 2), Vector3i(x1, u_y - 1, z1), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x0 + 2, u_y - 1, z1), st_g)
	st.fill_stone_box(Vector3i(x1 - 2, g_y, z0), Vector3i(x1, u_y - 1, z1), st_g)
	st.fill_timber_box(Vector3i(x0, u_y - 2, z0), Vector3i(x1, u_y - 1, z1), false, fl_g)

	for lx in range(x0, x1 + 1):
		var post := posmod(lx - x0, 16) <= 1
		for y in range(u_y, u_top + 1):
			var g := tim_g if (post or y <= u_y + 1 or y >= u_top - 1) else pl_g
			st.put_g(lx, y, z0, g, 0 if post else -1)
			st.put_g(lx, y, z0 + 1, g, 1)
			st.put_g(lx, y, z1 - 1, g, 1)
			st.put_g(lx, y, z1, g, 0 if post else -1)
	for lz in range(z0, z1 + 1):
		var post := posmod(lz - z0, 14) <= 1
		for y in range(u_y, u_top + 1):
			var g := tim_g if (post or y <= u_y + 1 or y >= u_top - 1) else pl_g
			st.put_g(x0, y, lz, g, 0 if post else -1)
			st.put_g(x0 + 1, y, lz, g, 1)
			st.put_g(x1 - 1, y, lz, g, 1)
			st.put_g(x1, y, lz, g, 0 if post else -1)

	# Continuous roof topped with a Chapel Bell Cote on the east end!
	var apex := _build_pitched_roof(st, x0, x1, z0, z1, u_top + 1, 4, 3, roof_g, pl_g, true)
	st.place_op(&"bell_turret", Vector3i(x1 - 18, apex - 4, (z0 + z1) / 2), {facing = Vector3i(0, 0, 1)})

	# South doorway + alms-giving charity hatch window + stained chapel windows on east end!
	_carve_arch_door(st, door_cx, g_y, z1 - 2, z1, 7, 34, st_g)
	_build_entry_steps(st, door_cx, z1, 9, g_y, st_g)
	_wall_window(st, 34, g_y + 14, g_y + 24, z1 - 2, z1, true, false)
	_wall_window(st, 108, g_y + 12, g_y + 28, z1 - 2, z1, true, true)
	_wall_window(st, 42, g_y + 14, g_y + 28, x1 - 2, x1, false, true)
	_wall_window(st, 62, u_y + 12, u_y + 22, z1 - 1, z1, true, false)

	# Straight 17-vox stair along north wall g_y=7 -> u_y=47!
	var sl := _build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 44, st.origin.z + z0 + 3, STAIR_WIDTH, 1,
			st.origin.x + x0 + 2, st.origin.x + x1 - 2, st.origin.z + z0 + 2, st.origin.z + z1 - 2,
			&"ground", &"upper", STAIR_GOING, true, true)
	st.anchors[&"stair"] = sl

	# Ground infirmary ward (west beds + apothecary shelf clear of stair foot!) & quiet east chapel altar!
	_pallet_bed(st, x0 + 6, g_y, 50, true, false)
	_pallet_bed(st, x0 + 26, g_y, 50, true, false)
	_wall_shelf(st, x0 + 4, g_y, z0 + 3, 14, 24)
	# East chapel stone altar + candles
	st.fill_stone_box(Vector3i(x1 - 12, g_y, 38), Vector3i(x1 - 5, g_y + 11, 56), st_g)
	st.fill_box_g(Vector3i(x1 - 12, g_y + 12, 38), Vector3i(x1 - 5, g_y + 12, 56), &"linen", 0)
	st.kit.candle(st.wp(x1 - 8, g_y + 13, 41), 3)
	st.kit.candle(st.wp(x1 - 8, g_y + 13, 53), 3)
	_ceiling_lantern(st, door_cx, u_y - 3, 52, g_y)
	# Upper caretaker & pilgrim dormitory
	_pallet_bed(st, x0 + 8, u_y, 50, true, false)
	_pallet_bed(st, x1 - 28, u_y, 50, true, false)
	st.kit.table(st.wp(60, u_y, 50), 16, 10, 12)

	st.door_world_pos = st.wp(door_cx, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"sickroom", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 3, st.origin.z + z0 + 3, x1 - x0 - 6, z1 - z0 - 6), rooms = [&"sickroom", &"chapel_room"]},
		{id = &"upper", name = &"dormitory", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, x1 - x0 - 4, z1 - z0 - 4), rooms = [&"dormitory"]},
	]
	st.add_slot(&"sleep", &"almshouse_ward_bed", st.wp(x0 + 24, g_y, 44), &"ground", &"sickroom", Vector3i(0, 0, 1))
	st.add_slot(&"shrine", &"almshouse_chapel", st.wp(x1 - 20, g_y, 47), &"ground", &"chapel_room", Vector3i(1, 0, 0))
	st.add_slot(&"work", &"almshouse_healer", st.wp(door_cx, g_y, 52), &"ground", &"sickroom", Vector3i(0, 0, -1))
	st.add_slot(&"sleep", &"almshouse_dorm_bed", st.wp(x0 + 30, u_y, 54), &"upper", &"dormitory", Vector3i(-1, 0, 0))
	st.cutaway_y = 38


# ===================================================================== 19. CISTERN (Infrastructure)

static func _build_cistern(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var wat_g: StringName = st.mats.water
	var roof_g: StringName = &"slate" if (not bool(st.prof.is_underground) and st.pal.groups.has(&"slate")) else st.mats.roof
	var x0 := 18
	var x1 := 110
	var z0 := 16
	var z1 := 104
	var g_y := 5
	var u_y := 45  # Vaulted upper parapet terrace (rise = 40 -> 10 risers x 4.0!)
	var cx := (x0 + x1) / 2
	var cz := (z0 + z1) / 2

	st.paint_path(12, 12, st.lot.x - 12, st.lot.z - 4, st.mats.cobble)

	# Raised stone cistern platform & sunken perimeter drainage channels
	st.fill_stone_box(Vector3i(x0, -6, z0), Vector3i(x1, g_y - 1, z1), st_g)
	for lx in range(x0 + 4, x1 - 3):
		st.put_g(lx, g_y - 1, z0 + 6, wat_g, 0)
		st.put_g(lx, g_y - 1, z1 - 6, wat_g, 0)

	# Heavy corner stone piers & vaulted perimeter arches on all 4 facades (open civic water pavilion!)
	for px: int in [x0, x1 - 5]:
		for pz: int in [z0, z1 - 5]:
			st.fill_stone_box(Vector3i(px, g_y, pz), Vector3i(px + 5, u_y - 1, pz + 5), st_g)
	# South & north grand cistern arches (segmental Tudor arch fits cleanly under u_y=45 while keeping >=32 headroom!)
	st.place_op(&"courtyard_arch", Vector3i(cx, g_y, z1 - 2), {facing = Vector3i(0, 0, 1), open_hw = 10, pier_w = 5, spring_y = 32, arch_rise = 5, depth_half = 2})
	st.place_op(&"courtyard_arch", Vector3i(cx, g_y, z0 + 2), {facing = Vector3i(0, 0, -1), open_hw = 10, pier_w = 5, spring_y = 32, arch_rise = 5, depth_half = 2})
	# Fill flank walls between corner piers & arches
	st.fill_stone_box(Vector3i(x0 + 5, g_y, z1 - 4), Vector3i(cx - 15, u_y - 1, z1), st_g)
	st.fill_stone_box(Vector3i(cx + 15, g_y, z1 - 4), Vector3i(x1 - 5, u_y - 1, z1), st_g)
	st.fill_stone_box(Vector3i(x0 + 5, g_y, z0), Vector3i(cx - 15, u_y - 1, z0 + 4), st_g)
	st.fill_stone_box(Vector3i(cx + 15, g_y, z0), Vector3i(x1 - 5, u_y - 1, z0 + 4), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z0 + 5), Vector3i(x0 + 4, u_y - 1, z1 - 5), st_g)
	st.fill_stone_box(Vector3i(x1 - 4, g_y, z0 + 5), Vector3i(x1, u_y - 1, z1 - 5), st_g)
	_wall_window(st, cz, g_y + 14, g_y + 28, x0, x0 + 4, false, false)
	_wall_window(st, cz, g_y + 14, g_y + 28, x1 - 4, x1, false, false)
	_build_entry_steps(st, cx, z1, 11, g_y, st_g)

	# Vaulted stone upper roof deck & open inspection terrace at u_y = 45 (with central wellhead dome shaft!)
	st.fill_stone_box(Vector3i(x0 - 1, u_y - 3, z0 - 1), Vector3i(x1 + 1, u_y - 1, z1 + 1), st_g)
	# Stone parapet railing around upper terrace
	for lx in range(x0 - 1, x1 + 2):
		st.fill_stone_box(Vector3i(lx, u_y, z0 - 1), Vector3i(lx, u_y + 10, z0 + 1), st_g)
		st.fill_stone_box(Vector3i(lx, u_y, z1 - 1), Vector3i(lx, u_y + 10, z1 + 1), st_g)
	for lz in range(z0 - 1, z1 + 2):
		st.fill_stone_box(Vector3i(x0 - 1, u_y, lz), Vector3i(x0 + 1, u_y + 10, lz), st_g)
		st.fill_stone_box(Vector3i(x1 - 1, u_y, lz), Vector3i(x1 + 1, u_y + 10, lz), st_g)

	# Central vaulted stone Cistern Basin + Windlass (roof_h=28 meets vault soffit cleanly without poking through u_y=45!)
	st.place_op(&"cistern_basin", Vector3i(cx, g_y, cz + 6), {facing = Vector3i(0, 0, 1), roof_h = 28})
	# Upper terrace decorative stone rain-collector cupola over the cistern center (u_y .. u_y + 30)
	var cup_z := cz + 6
	for sx: int in [-10, 9]:
		for sz: int in [-10, 9]:
			st.fill_stone_box(Vector3i(cx + sx, u_y, cup_z + sz), Vector3i(cx + sx + 1, u_y + 22, cup_z + sz + 1), st_g)
	for step in 12:
		var hw := maxi(1, 12 - step)
		st.fill_box_g(Vector3i(cx - hw, u_y + 22 + step, cup_z - hw), Vector3i(cx + hw, u_y + 22 + step, cup_z + hw), roof_g, step % 2)
	st.fill_box_g(Vector3i(cx - 1, u_y + 34, cup_z - 1), Vector3i(cx + 1, u_y + 37, cup_z + 1), &"brass", 1)

	# Straight 17-vox stone stair along north interior wall climbing g_y=5 -> u_y=45!
	var sl := _build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 40, st.origin.z + z0 + 6, STAIR_WIDTH, 1,
			st.origin.x + x0 + 4, st.origin.x + x1 - 4, st.origin.z + z0 + 4, st.origin.z + z1 - 4,
			&"ground", &"upper", STAIR_GOING, true, true)
	st.anchors[&"stair"] = sl

	_ceiling_lantern(st, cx - 26, u_y - 3, cz + 14, g_y)
	_ceiling_lantern(st, cx + 26, u_y - 3, cz + 14, g_y)

	st.door_world_pos = st.wp(cx, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"undercroft", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 5, st.origin.z + z0 + 5, x1 - x0 - 10, z1 - z0 - 10), rooms = [&"undercroft"]},
		{id = &"upper", name = &"terrace", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, x1 - x0 - 4, z1 - z0 - 4), rooms = [&"undercroft"]},
	]
	st.add_slot(&"work", &"cistern_wellhead", st.wp(cx, g_y, z1 - 14), &"ground", &"undercroft", Vector3i(0, 0, -1), &"cistern_basin")
	st.add_slot(&"work", &"cistern_inspector", st.wp(cx - 24, u_y, cz + 16), &"upper", &"undercroft", Vector3i(1, 0, 0))
	st.cutaway_y = 38


# ===================================================================== 20. MARKET HALL (Commerce)

static func _build_market_hall(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var tim_g: StringName = st.mats.timber
	var pl_g: StringName = st.mats.plaster
	var fl_g: StringName = st.mats.floor
	var roof_g: StringName = st.mats.roof
	var x0 := 14
	var x1 := 138
	var z0 := 16
	var z1 := 88
	var g_y := 5
	var u_y := 45  # rise = 40 -> 10 risers x 4.0!
	var u_top := 83
	var cx := (x0 + x1) / 2

	st.paint_path(8, 12, st.lot.x - 8, st.lot.z - 2, st.mats.cobble)

	# Raised cobbled Market Loggia ground floor (y = -6 .. g_y-1)
	st.fill_stone_box(Vector3i(x0, -6, z0), Vector3i(x1, g_y - 1, z1), st_g)
	st.fill_box_g(Vector3i(x0 + 2, g_y - 1, z0 + 2), Vector3i(x1 - 2, g_y - 1, z1 - 2), st.mats.cobble, -1)

	# Iconic Open Stone-Pillared Ground Arcade along south (+Z) facade (segmental arches fit cleanly under u_y=45 with >=32 headroom!)
	st.place_op(&"courtyard_arch", Vector3i(cx - 34, g_y, z1 - 2), {facing = Vector3i(0, 0, 1), open_hw = 10, pier_w = 5, spring_y = 32, arch_rise = 5, depth_half = 2})
	st.place_op(&"courtyard_arch", Vector3i(cx, g_y, z1 - 2), {facing = Vector3i(0, 0, 1), open_hw = 10, pier_w = 5, spring_y = 32, arch_rise = 5, depth_half = 2})
	st.place_op(&"courtyard_arch", Vector3i(cx + 34, g_y, z1 - 2), {facing = Vector3i(0, 0, 1), open_hw = 10, pier_w = 5, spring_y = 32, arch_rise = 5, depth_half = 2})
	# North & end masonry walls supporting the grand cantilevered timber council hall above!
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x1, u_y - 1, z0 + 3), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x0 + 4, u_y - 1, z1), st_g)
	st.fill_stone_box(Vector3i(x1 - 4, g_y, z0), Vector3i(x1, u_y - 1, z1), st_g)
	# Bridge narrow gaps between the 3 south arches
	st.fill_stone_box(Vector3i(x0 + 4, g_y, z1 - 4), Vector3i(cx - 49, u_y - 1, z1), st_g)
	st.fill_stone_box(Vector3i(cx - 19, g_y, z1 - 4), Vector3i(cx - 15, u_y - 1, z1), st_g)
	st.fill_stone_box(Vector3i(cx + 15, g_y, z1 - 4), Vector3i(cx + 19, u_y - 1, z1), st_g)
	st.fill_stone_box(Vector3i(cx + 49, g_y, z1 - 4), Vector3i(x1 - 4, u_y - 1, z1), st_g)
	_build_entry_steps(st, cx, z1, 14, g_y, st_g)
	_build_entry_steps(st, cx - 34, z1, 11, g_y, st_g)
	_build_entry_steps(st, cx + 34, z1, 11, g_y, st_g)

	# Proud cantilevered Timber-Framed Upper Council & Guild Hall (y = u_y .. u_top) + central Bell Turret!
	var ux0 := x0 - 2
	var ux1 := x1 + 2
	var uz1 := z1 + 3
	st.fill_timber_box(Vector3i(ux0, u_y - 3, z0 - 1), Vector3i(ux1, u_y - 2, uz1), false, tim_g)
	st.fill_box_g(Vector3i(ux0 + 2, u_y - 1, z0 + 2), Vector3i(ux1 - 2, u_y - 1, uz1 - 2), fl_g, -1)
	for lx in range(ux0, ux1 + 1):
		var post := posmod(lx - ux0, 14) <= 1
		for y in range(u_y, u_top + 1):
			var g := tim_g if (post or y <= u_y + 1 or y >= u_top - 1) else pl_g
			st.put_g(lx, y, z0, g, 0 if post else -1)
			st.put_g(lx, y, z0 + 1, g, 1)
			st.put_g(lx, y, uz1 - 1, g, 1)
			st.put_g(lx, y, uz1, g, 0 if post else -1)
	for lz in range(z0, uz1 + 1):
		var post := posmod(lz - z0, 14) <= 1
		for y in range(u_y, u_top + 1):
			var g := tim_g if (post or y <= u_y + 1 or y >= u_top - 1) else pl_g
			st.put_g(ux0, y, lz, g, 0 if post else -1)
			st.put_g(ux0 + 1, y, lz, g, 1)
			st.put_g(ux1 - 1, y, lz, g, 1)
			st.put_g(ux1, y, lz, g, 0 if post else -1)
	for wx: int in [cx - 38, cx, cx + 38]:
		_wall_window(st, wx, u_y + 12, u_y + 24, uz1 - 1, uz1, true, false)
	var apex := _build_pitched_roof(st, ux0, ux1, z0, uz1, u_top + 1, 4, 4, roof_g, pl_g, true)
	st.place_op(&"bell_turret", Vector3i(cx, apex - 4, (z0 + uz1) / 2), {facing = Vector3i(0, 0, 1)})

	# Straight 17-vox stair along north wall climbing g_y=5 -> u_y=45!
	var sl := _build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 54, st.origin.z + z0 + 4, STAIR_WIDTH, 1,
			st.origin.x + x0 + 4, st.origin.x + x1 - 4, st.origin.z + z0 + 3, st.origin.z + z1 - 4,
			&"ground", &"upper", STAIR_GOING, true, true)
	st.anchors[&"stair"] = sl

	# Ground arcaded market stalls (west & east bays, keeping center aisle clear!) + canonical M4 Price Board outside!
	st.place_op(&"market_stall", Vector3i(x0 + 22, g_y, 56), {facing = Vector3i(0, 0, 1), half_w = 11})
	st.place_op(&"market_stall", Vector3i(x1 - 22, g_y, 56), {facing = Vector3i(0, 0, 1), half_w = 11})
	st.place_m4_op(&"price_board", Vector3i(cx + 38, 0, z1 + 20), {facing = Vector3i(0, 0, 1), prices = st.plan.prices})
	_ceiling_lantern(st, cx, u_y - 3, 62, g_y)
	# Upper council & guild counting chamber
	st.place_op(&"counting_desk", Vector3i(cx, u_y, 56), {facing = Vector3i(0, 0, 1)})
	_floor_rug(st, cx - 24, u_y, 50, 48, 22, 0)
	_wall_banner(st, cx - 28, u_y + 32, z0 + 2, 4, 15)
	_wall_banner(st, cx + 28, u_y + 32, z0 + 2, 4, 15)

	st.door_world_pos = st.wp(cx, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"sales_floor", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 4, st.origin.z + z0 + 4, x1 - x0 - 8, z1 - z0 - 8), rooms = [&"sales_floor"]},
		{id = &"upper", name = &"council_chamber", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + ux0 + 2, st.origin.z + z0 + 2, ux1 - ux0 - 4, uz1 - z0 - 4), rooms = [&"council_chamber", &"counting_room"]},
	]
	st.add_slot(&"shop", &"market_hall_stall_w", st.wp(x0 + 22, g_y, 70), &"ground", &"sales_floor", Vector3i(0, 0, -1), &"market_stall")
	st.add_slot(&"shop", &"market_hall_stall_e", st.wp(x1 - 22, g_y, 70), &"ground", &"sales_floor", Vector3i(0, 0, -1), &"market_stall")
	st.add_slot(&"price_board", &"market_hall_prices", st.wp(cx + 38, 0, z1 + 28), &"ground", &"sales_floor", Vector3i(0, 0, -1), &"price_board")
	st.add_slot(&"hall", &"market_hall_council", st.wp(cx, u_y, 72), &"upper", &"council_chamber", Vector3i(0, 0, -1), &"counting_desk")
	st.cutaway_y = 38


# ===================================================================== 21. EXCHANGE (Commerce / Bank)

static func _build_exchange(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var fl_g: StringName = &"dflag" if not bool(st.prof.is_underground) else st.mats.floor
	var roof_g: StringName = &"slate" if (not bool(st.prof.is_underground) and st.pal.groups.has(&"slate")) else st.mats.roof
	var x0 := 18
	var x1 := 130
	var z0 := 16
	var z1 := 86
	var g_y := 7
	var u_y := 47  # rise = 40!
	var u_top := 85
	var cx := (x0 + x1) / 2

	st.paint_path(10, z1 + 1, st.lot.x - 10, st.lot.z - 2, st.mats.cobble)

	# Monumental Classical Ashlar Stone Banking House + Front Colonnade Portico (z = z1 .. z1 + 12)!
	st.fill_stone_box(Vector3i(x0, -6, z0), Vector3i(x1, g_y - 1, z1 + 12), st_g)
	st.fill_box_g(Vector3i(x0 + 3, g_y - 1, z0 + 3), Vector3i(x1 - 3, g_y - 1, z1 + 10), fl_g, -1)
	# Thick ashlar perimeter walls (y = g_y .. u_top)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x1, u_top, z0 + 2), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z1 - 2), Vector3i(x1, u_top, z1), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x0 + 2, u_top, z1), st_g)
	st.fill_stone_box(Vector3i(x1 - 2, g_y, z0), Vector3i(x1, u_top, z1), st_g)
	st.fill_stone_box(Vector3i(x0, u_y - 2, z0), Vector3i(x1, u_y - 1, z1), st_g)

	# Classical 6-Column Front Portico & Triangular Pediment (z = z1+10..z1+12)!
	var col_xs: Array[int] = [x0 + 4, x0 + 24, cx - 16, cx + 14, x1 - 26, x1 - 6]
	for px: int in col_xs:
		st.fill_stone_box(Vector3i(px - 1, g_y, z1 + 9), Vector3i(px + 2, g_y + 4, z1 + 12), st_g)
		st.fill_stone_box(Vector3i(px, g_y + 5, z1 + 10), Vector3i(px + 1, u_y - 4, z1 + 11), st_g)
		st.fill_stone_box(Vector3i(px - 1, u_y - 3, z1 + 9), Vector3i(px + 2, u_y - 1, z1 + 12), st_g)
	# Entablature & stepped classical triangular pediment spanning portico
	st.fill_stone_box(Vector3i(x0, u_y - 2, z1 + 1), Vector3i(x1, u_y + 2, z1 + 12), st_g)
	for step in 14:
		var hw := maxi(6, 52 - step * 4)
		st.fill_stone_box(Vector3i(cx - hw, u_y + 3 + step, z1 + 10), Vector3i(cx + hw, u_y + 3 + step, z1 + 12), st_g)
	# Gold crest emblem in pediment center
	st.fill_box_g(Vector3i(cx - 3, u_y + 6, z1 + 13), Vector3i(cx + 3, u_y + 10, z1 + 13), &"gold", 1)
	_build_pitched_roof(st, x0, x1, z0, z1, u_top + 1, 3, 3, roof_g, st_g, true)

	# Grand central portal + wide portico stairs + tall windows + exterior Price Board + banners!
	_carve_arch_door(st, cx, g_y, z1 - 2, z1, 8, 34, st_g)
	_build_entry_steps(st, cx, z1 + 12, 16, g_y, st_g)
	for wx: int in [x0 + 22, x1 - 22]:
		_wall_window(st, wx, g_y + 14, g_y + 28, z1 - 2, z1, true, false)
		_wall_window(st, wx, u_y + 12, u_y + 26, z1 - 2, z1, true, false)
	_wall_window(st, cx, u_y + 12, u_y + 26, z1 - 2, z1, true, false)
	_wall_banner(st, cx - 22, u_y + 1, z1 + 13, 3, 14)
	_wall_banner(st, cx + 22, u_y + 1, z1 + 13, 3, 14)
	st.place_m4_op(&"price_board", Vector3i(x1 - 14, 0, z1 + 26), {facing = Vector3i(0, 0, 1), prices = st.plan.prices})

	# Straight 17-vox stair along north inner wall g_y=7 -> u_y=47!
	var sl := _build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 50, st.origin.z + z0 + 3, STAIR_WIDTH, 1,
			st.origin.x + x0 + 2, st.origin.x + x1 - 2, st.origin.z + z0 + 2, st.origin.z + z1 - 2,
			&"ground", &"upper", STAIR_GOING, true, true)
	st.anchors[&"stair"] = sl

	# Ground Trading Floor: west counting desk + EAST IRON-BARRED TREASURY VAULT (open iron gate, walkable inside!)
	st.place_op(&"counting_desk", Vector3i(x0 + 20, g_y, 56), {facing = Vector3i(0, 0, 1)})
	# Treasury vault cage (x = x1-34 .. x1-3, z = 44..78, wide open 14x34 entrance on west side z=56..70!)
	for y in range(g_y, u_y - 2):
		for lz in range(44, 79):
			if lz >= 55 and lz <= 71 and y < g_y + 34:
				continue
			if posmod(lz, 3) == 0 or y == g_y + 16 or y == g_y + 34:
				st.put_g(x1 - 34, y, lz, &"iron", 0)
		for lx in range(x1 - 34, x1 - 2):
			if posmod(lx, 3) == 0 or y == g_y + 16 or y == g_y + 34:
				st.put_g(lx, y, 44, &"iron", 0)
	# Gold bullion stack & iron chests inside vault (cleanly east/south of treasury slot!)
	st.fill_box_g(Vector3i(x1 - 15, g_y, 47), Vector3i(x1 - 6, g_y + 5, 55), &"gold", 1)
	st.kit.chest(st.wp(x1 - 19, g_y, 77), Vector3i(1, 0, 0), Vector3i(0, 0, -1), true)
	_ceiling_lantern(st, cx, u_y - 3, 62, g_y)
	# Upper directors' exchange & counting chamber
	st.place_op(&"counting_desk", Vector3i(cx, u_y, 58), {facing = Vector3i(0, 0, 1)})
	_floor_rug(st, cx - 22, u_y, 52, 44, 20, 1)

	st.door_world_pos = st.wp(cx, g_y, z1 + 12)
	st.floors = [
		{id = &"ground", name = &"sales_floor", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 3, st.origin.z + z0 + 3, x1 - x0 - 6, z1 - z0 - 6), rooms = [&"sales_floor", &"treasury_vault", &"counting_room"]},
		{id = &"upper", name = &"counting_room", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + x0 + 3, st.origin.z + z0 + 3, x1 - x0 - 6, z1 - z0 - 6), rooms = [&"counting_room"]},
	]
	st.add_slot(&"work", &"exchange_teller", st.wp(x0 + 20, g_y, 70), &"ground", &"sales_floor", Vector3i(0, 0, -1), &"counting_desk")
	st.add_slot(&"vault", &"exchange_treasury", st.wp(x1 - 24, g_y, 62), &"ground", &"treasury_vault", Vector3i(1, 0, 0))
	st.add_slot(&"price_board", &"exchange_prices", st.wp(x1 - 14, 0, z1 + 34), &"ground", &"sales_floor", Vector3i(0, 0, -1), &"price_board")
	st.add_slot(&"shop", &"exchange_director", st.wp(cx, u_y, 72), &"upper", &"counting_room", Vector3i(0, 0, -1))
	st.cutaway_y = 38


# ===================================================================== 22. INN (Commerce — Galleried Courtyard Inn)

static func _build_inn(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var tim_g: StringName = st.mats.timber
	var pl_g: StringName = st.mats.plaster
	var fl_g: StringName = st.mats.floor
	var roof_g: StringName = st.mats.roof
	var cx := 74
	var gate_z := 106
	var x0 := 16
	var x1 := 132
	var z0 := 14
	var z1 := 68
	var g_y := 5
	var u_y := 45  # rise = 40!
	var u_top := 83

	# Cobbled coaching courtyard & street frontage
	st.paint_path(12, z1 + 1, 136, gate_z + 1, st.mats.cobble)
	st.paint_path(cx - 12, gate_z + 1, cx + 12, st.lot.z - 2, st.mats.cobble)

	# South street wall with grand carriage arch, gilded hanging inn sign & notice board!
	st.fill_stone_box(Vector3i(16, -2, gate_z - 2), Vector3i(cx - 15, 22, gate_z + 2), st_g)
	st.fill_stone_box(Vector3i(cx + 15, -2, gate_z - 2), Vector3i(132, 22, gate_z + 2), st_g)
	st.fill_stone_box(Vector3i(16, -2, z1), Vector3i(18, 22, gate_z), st_g)
	st.fill_stone_box(Vector3i(130, -2, z1), Vector3i(132, 22, gate_z), st_g)
	st.place_op(&"courtyard_arch", Vector3i(cx, 0, gate_z), {facing = Vector3i(0, 0, 1), open_hw = 10, pier_w = 5, spring_y = 34})
	st.place_op(&"merchant_sign", Vector3i(cx - 26, 0, gate_z + 8), {facing = Vector3i(0, 0, 1)})
	st.place_m5_op(&"notice_board", Vector3i(cx + 28, 0, gate_z + 8), {facing = Vector3i(0, 0, 1)})
	# Courtyard hitching rail tucked cleanly on east side (keeps central gate->taproom lane open!)
	st.place_op(&"hitching_trough", Vector3i(110, 0, 86), {facing = Vector3i(-1, 0, 0)})

	# Main 2-storey Half-Timbered Coaching Inn Block with Dramatic Courtyard Gallery Balcony!
	st.fill_stone_box(Vector3i(x0, -6, z0), Vector3i(x1, g_y - 1, z1), st_g)
	st.fill_box_g(Vector3i(x0 + 2, g_y - 1, z0 + 2), Vector3i(x1 - 2, g_y - 1, z1 - 2), fl_g, -1)
	for lx in range(x0, x1 + 1):
		var post := posmod(lx - x0, 14) <= 1
		for y in range(g_y, u_top + 1):
			var g := st_g if y <= g_y + 4 else (tim_g if (post or y == u_y - 1 or y == u_top) else pl_g)
			st.put_g(lx, y, z0, g, 0 if post else -1)
			st.put_g(lx, y, z0 + 1, g, 1)
			st.put_g(lx, y, z1 - 1, g, 1)
			st.put_g(lx, y, z1, g, 0 if post else -1)
	for lz in range(z0, z1 + 1):
		var post := posmod(lz - z0, 14) <= 1
		for y in range(g_y, u_top + 1):
			var g := st_g if y <= g_y + 4 else (tim_g if (post or y == u_y - 1 or y == u_top) else pl_g)
			st.put_g(x0, y, lz, g, 0 if post else -1)
			st.put_g(x0 + 1, y, lz, g, 1)
			st.put_g(x1 - 1, y, lz, g, 1)
			st.put_g(x1, y, lz, g, 0 if post else -1)
	st.fill_timber_box(Vector3i(x0 + 1, u_y - 2, z0 + 1), Vector3i(x1 - 1, u_y - 1, z1 - 1), false, fl_g)

	# Iconic Overhanging Second-Storey Wooden Courtyard Gallery Balcony (z = z1+1 .. z1+12 at y = u_y = 45)!
	var gal_z := z1 + 12
	st.fill_timber_box(Vector3i(x0, u_y - 2, z1 + 1), Vector3i(x1, u_y - 1, gal_z), false, fl_g)
	for px: int in [x0, x0 + 36, x1 - 37, x1 - 1]:
		st.fill_timber_box(Vector3i(px, 0, gal_z - 1), Vector3i(px + 1, u_top, gal_z), true, tim_g)
	for lx in range(x0, x1 + 1):
		if posmod(lx - x0, 8) == 0:
			st.fill_timber_box(Vector3i(lx, u_y, gal_z), Vector3i(lx, u_y + 12, gal_z), true, tim_g)
		else:
			st.put_g(lx, u_y + 6, gal_z, st.mats.plank, 1)
			st.put_g(lx, u_y + 12, gal_z, tim_g, 0)
	_build_pitched_roof(st, x0, x1, z0, gal_z, u_top + 1, 3, 3, roof_g, pl_g, true)

	# Taproom south portal + steps + warm glazed windows + balcony doorway!
	_carve_arch_door(st, cx, g_y, z1 - 1, z1, 8, 34, st_g)
	_build_entry_steps(st, cx, z1, 10, g_y, st_g)
	_carve_arch_door(st, cx, u_y, z1 - 1, z1, 7, 34, tim_g)
	for wx: int in [38, 110]:
		_wall_window(st, wx, g_y + 14, g_y + 24, z1 - 1, z1, true, false)
		_wall_window(st, wx, u_y + 12, u_y + 22, z1 - 1, z1, true, false)

	# Straight 17-vox stair along north wall climbing g_y=5 -> u_y=45!
	var sl := _build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 50, st.origin.z + z0 + 2, STAIR_WIDTH, 1,
			st.origin.x + x0 + 2, st.origin.x + x1 - 2, st.origin.z + z0 + 2, st.origin.z + z1 - 2,
			&"taproom", &"upper", STAIR_GOING, true, true)
	st.anchors[&"stair"] = sl

	# Ground Taproom: stone hearth, long oak bar counter, ale kegs, dining tables & stools
	_interior_hearth(st, x0 + 2, g_y, 46, Vector3i(1, 0, 0), 34, 6)
	_counter(st, x1 - 36, g_y, 44, 28, 7, 12)
	st.kit.barrel(st.wp(x1 - 14, g_y, 58), 3, 9)
	st.kit.barrel(st.wp(x1 - 24, g_y, 58), 3, 9)
	st.kit.table(st.wp(38, g_y, 46), 16, 10, 12)
	_floor_rug(st, 58, g_y, 44, 28, 18, 0)
	_ceiling_lantern(st, cx, u_y - 3, 52, g_y)
	# Upper floor: 3 furnished guest beds + balcony overlook
	_pallet_bed(st, x0 + 6, u_y, 48, true, true)
	_pallet_bed(st, 52, u_y, 48, true, false)
	_pallet_bed(st, x1 - 24, u_y, 48, true, true)

	st.door_world_pos = st.wp(cx, 0, gate_z)
	st.floors = [
		{id = &"ground", name = &"courtyard", y = st.origin.y, rect = Rect2i(st.origin.x + 20, st.origin.z + 74, 108, 30), rooms = [&"yard"]},
		{id = &"taproom", name = &"taproom", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, x1 - x0 - 4, z1 - z0 - 4), rooms = [&"taproom", &"kitchen"]},
		{id = &"upper", name = &"guest_gallery", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, x1 - x0 - 4, gal_z - z0 - 4), rooms = [&"guest_room"]},
	]
	st.add_slot(&"bar", &"inn_bar_counter", st.wp(x1 - 24, g_y, 38), &"taproom", &"taproom", Vector3i(0, 0, 1))
	st.add_slot(&"work", &"inn_courtyard_host", st.wp(cx, 0, 88), &"ground", &"yard", Vector3i(0, 0, 1))
	st.add_slot(&"sleep", &"inn_guest_1", st.wp(x0 + 28, u_y, 52), &"upper", &"guest_room", Vector3i(-1, 0, 0))
	st.add_slot(&"sleep", &"inn_guest_2", st.wp(cx, u_y, 74), &"upper", &"guest_room", Vector3i(0, 0, 1))
	st.add_slot(&"sleep", &"inn_guest_3", st.wp(x1 - 30, u_y, 52), &"upper", &"guest_room", Vector3i(1, 0, 0))
	st.cutaway_y = 38


# ===================================================================== 23. CARAVANSERAI (Commerce — Fortified Courtyard Khan)

static func _build_caravanserai(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var tim_g: StringName = st.mats.timber
	var fl_g: StringName = st.mats.floor
	var x0 := 14
	var x1 := 150
	var z0 := 14
	var z1 := 130
	var cx := (x0 + x1) / 2  # 82
	var u_y := 40            # Upper arcaded merchant gallery & fortified parapet walk (rise = 40 -> 10 x 4.0!)
	var gal_d := 22          # Perimeter arcade depth

	# Vast cobbled trade courtyard + exterior caravan road
	st.paint_path(x0, z0, x1, z1, st.mats.cobble)
	st.paint_path(cx - 14, z1 + 1, cx + 14, st.lot.z - 2, st.mats.path)

	# Fortified Outer Stone Perimeter Walls (3 vox thick, y = -4 .. u_y + 18) + 4 Corner Buttress Turrets!
	st.fill_stone_box(Vector3i(x0, -4, z0), Vector3i(x1, u_y + 14, z0 + 3), st_g)
	st.fill_stone_box(Vector3i(x0, -4, z1 - 3), Vector3i(cx - 16, u_y + 14, z1), st_g)
	st.fill_stone_box(Vector3i(cx + 16, -4, z1 - 3), Vector3i(x1, u_y + 14, z1), st_g)
	st.fill_stone_box(Vector3i(x0, -4, z0), Vector3i(x0 + 3, u_y + 14, z1), st_g)
	st.fill_stone_box(Vector3i(x1 - 3, -4, z0), Vector3i(x1, u_y + 14, z1), st_g)
	# Crenellated merlons crowning outer curtain wall!
	for lx in range(x0, x1 + 1):
		if posmod(lx - x0, 10) < 6:
			st.fill_stone_box(Vector3i(lx, u_y + 15, z0), Vector3i(lx, u_y + 20, z0 + 2), st_g)
			st.fill_stone_box(Vector3i(lx, u_y + 15, z1 - 2), Vector3i(lx, u_y + 20, z1), st_g)
	for lz in range(z0, z1 + 1):
		if posmod(lz - z0, 10) < 6:
			st.fill_stone_box(Vector3i(x0, u_y + 15, lz), Vector3i(x0 + 2, u_y + 20, lz), st_g)
			st.fill_stone_box(Vector3i(x1 - 2, u_y + 15, lz), Vector3i(x1, u_y + 20, lz), st_g)
	# Four corner fortified bastion turrets (7x7 rising to u_y + 28!)
	for tx: int in [x0 - 2, x1 - 5]:
		for tz: int in [z0 - 2, z1 - 5]:
			st.fill_stone_box(Vector3i(tx, -4, tz), Vector3i(tx + 7, u_y + 26, tz + 7), st_g)
			st.fill_box_g(Vector3i(tx - 1, u_y + 27, tz - 1), Vector3i(tx + 8, u_y + 28, tz + 8), st_g, 3 if float(st.pal.groups[st_g].size()) > 3 else 0)

	# Monumental South Arched Caravan Gatehouse (M8TownOps.courtyard_arch, clear >=21x33!)
	st.place_op(&"courtyard_arch", Vector3i(cx, 0, z1 - 1), {facing = Vector3i(0, 0, 1), open_hw = 11, pier_w = 5, spring_y = 33, arch_rise = 10, depth_half = 3})
	st.fill_stone_box(Vector3i(cx - 17, 46, z1 - 5), Vector3i(cx + 17, u_y + 30, z1 + 2), st_g)
	_wall_banner(st, cx - 12, u_y + 22, z1 + 3, 3, 16)
	_wall_banner(st, cx + 12, u_y + 22, z1 + 3, 3, 16)

	# Upper Perimeter Arcaded Merchant Gallery Deck (N, W, E wings at y = u_y = 40 -> clear 38 vox ground arcades below!)
	var in_x0 := x0 + gal_d
	var in_x1 := x1 - gal_d
	var in_z0 := z0 + gal_d
	var in_z1 := z1 - 4
	# North gallery deck (x0+3..x1-3, z0+3..in_z0)
	st.fill_stone_box(Vector3i(x0 + 3, u_y - 2, z0 + 3), Vector3i(x1 - 3, u_y - 1, in_z0), st_g)
	st.fill_box_g(Vector3i(x0 + 4, u_y - 1, z0 + 4), Vector3i(x1 - 4, u_y - 1, in_z0 - 1), fl_g, -1)
	# West & East gallery decks (z0+3..in_z1-16)
	st.fill_stone_box(Vector3i(x0 + 3, u_y - 2, in_z0), Vector3i(in_x0, u_y - 1, in_z1 - 16), st_g)
	st.fill_box_g(Vector3i(x0 + 4, u_y - 1, in_z0), Vector3i(in_x0 - 1, u_y - 1, in_z1 - 17), fl_g, -1)
	st.fill_stone_box(Vector3i(in_x1, u_y - 2, in_z0), Vector3i(x1 - 3, u_y - 1, in_z1 - 16), st_g)
	st.fill_box_g(Vector3i(in_x1 + 1, u_y - 1, in_z0), Vector3i(x1 - 4, u_y - 1, in_z1 - 17), fl_g, -1)
	# Supporting stone arcade pillars & inner courtyard balustrades on upper gallery!
	for px: int in range(in_x0, in_x1 + 1, 22):
		st.fill_stone_box(Vector3i(px - 1, 0, in_z0 - 2), Vector3i(px + 1, u_y - 2, in_z0), st_g)
	for pz: int in range(in_z0 + 20, in_z1 - 15, 22):
		st.fill_stone_box(Vector3i(in_x0 - 2, 0, pz - 1), Vector3i(in_x0, u_y - 2, pz + 1), st_g)
		st.fill_stone_box(Vector3i(in_x1, 0, pz - 1), Vector3i(in_x1 + 2, u_y - 2, pz + 1), st_g)
	# Upper courtyard waist-high stone parapet railing (keeps gallery safe & visually iconic!)
	for lx in range(in_x0, in_x1 + 1):
		if posmod(lx, 6) == 0:
			st.fill_stone_box(Vector3i(lx, u_y, in_z0 - 1), Vector3i(lx, u_y + 11, in_z0), st_g)
		else:
			st.put_g(lx, u_y + 11, in_z0, st_g, 3 if float(st.pal.groups[st_g].size()) > 3 else 0)
	for lz in range(in_z0, in_z1 - 15):
		if posmod(lz, 6) == 0:
			st.fill_stone_box(Vector3i(in_x0 - 1, u_y, lz), Vector3i(in_x0, u_y + 11, lz), st_g)
			st.fill_stone_box(Vector3i(in_x1, u_y, lz), Vector3i(in_x1 + 1, u_y + 11, lz), st_g)
		else:
			st.put_g(in_x0, u_y + 11, lz, st_g, 3 if float(st.pal.groups[st_g].size()) > 3 else 0)
			st.put_g(in_x1, u_y + 11, lz, st_g, 3 if float(st.pal.groups[st_g].size()) > 3 else 0)
	# Upper timber shade canopies over north guest rooms (high at u_y + 36 -> >= 36 headroom!)
	for px: int in [x0 + 6, x0 + 36, x1 - 36, x1 - 6]:
		st.fill_timber_box(Vector3i(px, u_y, in_z0 - 1), Vector3i(px + 1, u_y + 36, in_z0), true, tim_g)
	st.fill_box_g(Vector3i(x0 + 4, u_y + 36, z0 + 4), Vector3i(x0 + 38, u_y + 37, in_z0), st.mats.roof, 0)
	st.fill_box_g(Vector3i(x1 - 38, u_y + 36, z0 + 4), Vector3i(x1 - 4, u_y + 37, in_z0), st.mats.roof, 0)

	# Wide 17-vox Courtyard Straight Stair climbing along north arcade face (0 -> 40 onto upper gallery!)
	var sl := _build_straight_stair(st, st.origin.y, st.origin.y + u_y,
			st.origin.x + 58, st.origin.z + in_z0 + 1, STAIR_WIDTH, 1,
			st.origin.x + x0 + 4, st.origin.x + x1 - 4, st.origin.z + z0 + 4, st.origin.z + z1 - 4,
			&"ground", &"upper", STAIR_GOING, false, false)
	st.anchors[&"stair"] = sl
	# Bridge stair top cleanly onto north gallery deck!
	st.fill_stone_box(Vector3i(103, u_y - 2, in_z0 + 1), Vector3i(124, u_y - 1, in_z0 + STAIR_WIDTH), st_g)
	st.fill_stone_box(Vector3i(122, 0, in_z0 + 1), Vector3i(124, u_y - 2, in_z0 + STAIR_WIDTH), st_g)
	st.clear_box(Vector3i(104, u_y, in_z0 - 1), Vector3i(122, u_y + 14, in_z0))

	# Central Courtyard Carved Octagonal Stone Fountain (at cx=82, cz=84 -> clear of gate lane z=114..148!)
	st.place_op(&"fountain_court", Vector3i(cx, 0, 84), {facing = Vector3i(0, 0, 1), radius = 11})
	# Perimeter Ground Arcaded Stalls, Camel/Horse Hitching Trough, Cargo Crates & East Prayer Shrine Niche!
	st.place_op(&"market_stall", Vector3i(x0 + 14, 0, 74), {facing = Vector3i(1, 0, 0), half_w = 10})
	st.place_op(&"hitching_trough", Vector3i(x0 + 28, 0, 108), {facing = Vector3i(0, 0, -1)})
	st.kit.crate(st.wp(x1 - 24, 0, 102), Vector3i(9, 8, 9))
	st.kit.barrel(st.wp(x1 - 12, 0, 94), 3, 9)
	# Quiet East Travellers' Shrine Niche (x = x1-12..x1-4, z = 68..82)
	st.fill_stone_box(Vector3i(x1 - 10, 0, 68), Vector3i(x1 - 4, 11, 82), st_g)
	st.fill_box_g(Vector3i(x1 - 10, 12, 68), Vector3i(x1 - 4, 12, 82), &"rug", 0)
	st.kit.candle(st.wp(x1 - 7, 13, 71), 3)
	st.kit.candle(st.wp(x1 - 7, 13, 79), 3)
	# Upper merchant sleeping rooms on NW & NE corners of upper gallery
	_pallet_bed(st, x0 + 6, u_y, z0 + 6, true, true)
	_pallet_bed(st, x1 - 24, u_y, z0 + 6, true, true)
	st.kit.chest(st.wp(x0 + 8, u_y, z0 + 22), Vector3i(1, 0, 0), Vector3i(0, 0, -1), false)

	st.door_world_pos = st.wp(cx, 0, z1)
	st.floors = [
		{id = &"ground", name = &"courtyard", y = st.origin.y, rect = Rect2i(st.origin.x + x0 + 4, st.origin.z + z0 + 4, x1 - x0 - 8, z1 - z0 - 8), rooms = [&"yard", &"stable", &"storeroom", &"shrine_niche"]},
		{id = &"upper", name = &"guest_gallery", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + x0 + 4, st.origin.z + z0 + 4, x1 - x0 - 8, gal_d - 4), rooms = [&"guest_room"]},
	]
	st.add_slot(&"work", &"caravanserai_fountain", st.wp(cx, 0, 104), &"ground", &"yard", Vector3i(0, 0, -1), &"fountain_court")
	st.add_slot(&"shop", &"caravanserai_stall", st.wp(x0 + 28, 0, 74), &"ground", &"yard", Vector3i(-1, 0, 0), &"market_stall")
	st.add_slot(&"stable", &"caravanserai_trough", st.wp(x0 + 28, 0, 96), &"ground", &"stable", Vector3i(0, 0, 1), &"hitching_trough")
	st.add_slot(&"shrine", &"caravanserai_shrine", st.wp(x1 - 15, 0, 68), &"ground", &"shrine_niche", Vector3i(1, 0, 0))
	st.add_slot(&"sleep", &"caravanserai_guest_nw", st.wp(x0 + 28, u_y, z0 + 12), &"upper", &"guest_room", Vector3i(-1, 0, 0))
	st.add_slot(&"sleep", &"caravanserai_guest_ne", st.wp(x1 - 30, u_y, z0 + 12), &"upper", &"guest_room", Vector3i(1, 0, 0))
	st.cutaway_y = 36
