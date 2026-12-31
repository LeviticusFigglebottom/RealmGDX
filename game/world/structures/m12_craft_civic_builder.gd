class_name M12CraftCivicBuilder
extends RefCounted
## M12 Structures Pack A — 18 Craft, Commerce, Rural & Urban Culture Structures Builder
## Native in `game/` on canonical DataRoot, RealmRng, M4BiomeData, M4Ops, M4StructureBuilder,
## M5Ops, M8TownOps, M12CraftCivicOps, Masonry, VoxelPalette, and realm_voxel DLL.
##
## Exact 18 M12 Pack A structure types (verified against data/structures/_index.json & types/*.json):
##   Commerce (2):     covered_bazaar, gaming_house
##   Craft (11):       printing_house, shipyard, shambles, tannery, dyeworks, weaver,
##                     pottery, glassworks, cooperage, goldsmith, bowyer
##   Rural (3):        quarry, dovecote, salt_works
##   Urban Civic (2):  shanty, theatre
##
## SiteDescriptor-compatible contract (matches M4/M5/M7/M8 builders):
##   plan_for(b: Dictionary, ctx: Dictionary = {}) -> Dictionary
##   build(plan: Dictionary, world: VoxelVolume, origin_or_pal: Variant = Vector3i(16, 16, 16), origin_opt: Vector3i = Vector3i(16, 16, 16)) -> Dictionary
##   build_type(type_id: Variant, spec: Dictionary, world: VoxelVolume, pal_or_origin: Variant = null, seed_val: int = 101, origin: Vector3i = Vector3i(16, 16, 16)) -> Dictionary

const ALL_TYPES: Array[StringName] = [
	&"covered_bazaar",
	&"gaming_house",
	&"printing_house",
	&"shipyard",
	&"shambles",
	&"tannery",
	&"dyeworks",
	&"weaver",
	&"pottery",
	&"glassworks",
	&"cooperage",
	&"goldsmith",
	&"bowyer",
	&"quarry",
	&"dovecote",
	&"salt_works",
	&"shanty",
	&"theatre",
]

const COMMERCE_TYPES: Array[StringName] = [
	&"covered_bazaar",
	&"gaming_house",
]

const CRAFT_TYPES: Array[StringName] = [
	&"printing_house",
	&"shipyard",
	&"shambles",
	&"tannery",
	&"dyeworks",
	&"weaver",
	&"pottery",
	&"glassworks",
	&"cooperage",
	&"goldsmith",
	&"bowyer",
]

const RURAL_TYPES: Array[StringName] = [
	&"quarry",
	&"dovecote",
	&"salt_works",
]

const URBAN_CIVIC_TYPES: Array[StringName] = [
	&"shanty",
	&"theatre",
]

const TYPE_ALIASES := {
	&"bazaar": &"covered_bazaar",
	&"souk": &"covered_bazaar",
	&"gambling_den": &"gaming_house",
	&"dice_house": &"gaming_house",
	&"printshop": &"printing_house",
	&"press_house": &"printing_house",
	&"boatyard": &"shipyard",
	&"drydock": &"shipyard",
	&"butcher": &"shambles",
	&"butchery": &"shambles",
	&"tanner": &"tannery",
	&"dyehouse": &"dyeworks",
	&"loom_house": &"weaver",
	&"potter": &"pottery",
	&"glasshouse": &"glassworks",
	&"cooper": &"cooperage",
	&"jeweller": &"goldsmith",
	&"fletcher": &"bowyer",
	&"stone_quarry": &"quarry",
	&"columbarium_tower": &"dovecote",
	&"salt_pans": &"salt_works",
	&"hovel": &"shanty",
	&"playhouse": &"theatre",
}

## Canonical (+Z south-facing) per-type lot dimensions (x, height, z) in voxels (1/16 m).
## Every voxel written stays strictly inside [origin .. origin + lot_size - 1].
const LOT_SIZES := {
	&"covered_bazaar": Vector3i(160, 136, 124),
	&"gaming_house":   Vector3i(132, 168, 120),
	&"printing_house": Vector3i(136, 168, 120),
	&"shipyard":       Vector3i(160, 136, 136),
	&"shambles":       Vector3i(132, 164, 116),
	&"tannery":        Vector3i(156, 164, 124),
	&"dyeworks":       Vector3i(156, 164, 128),
	&"weaver":         Vector3i(136, 168, 120),
	&"pottery":        Vector3i(152, 148, 124),
	&"glassworks":     Vector3i(152, 156, 128),
	&"cooperage":      Vector3i(156, 164, 124),
	&"goldsmith":      Vector3i(132, 168, 120),
	&"bowyer":         Vector3i(156, 164, 128),
	&"quarry":         Vector3i(156, 144, 136),
	&"dovecote":       Vector3i(116, 156, 116),
	&"salt_works":     Vector3i(156, 132, 132),
	&"shanty":         Vector3i(112, 104, 108),
	&"theatre":        Vector3i(164, 164, 152),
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
	return &"covered_bazaar"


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
	if stype in COMMERCE_TYPES:
		return &"commerce"
	if stype in CRAFT_TYPES:
		return &"craft"
	if stype in RURAL_TYPES:
		return &"rural"
	return &"urban_civic"


static func _role_for(stype: StringName) -> StringName:
	match stype:
		&"covered_bazaar": return &"market"
		&"gaming_house":   return &"tavern"
		&"shipyard":       return &"dock"
		&"dovecote":       return &"farmstead"
		&"shanty":         return &"dwelling"
		&"theatre":        return &"venue"
		_:                 return &"workshop"


static func _default_variant(stype: StringName, biome: StringName) -> StringName:
	match stype:
		&"dyeworks":
			return &"spore_dye" if biome == &"underdeep" else &"standard"
		&"glassworks":
			return &"lens_works" if biome == &"pine_upland" else &"standard"
		&"cooperage":
			return &"wheelwright" if biome == &"temperate_meadow" else &"cooper"
		&"shipyard":
			return &"lake_yard" if biome == &"lakeland" else &"coastal_yard"
		&"quarry":
			return &"granite_quarry" if biome == &"pine_upland" else (&"deep_quarry" if biome == &"underdeep" else &"limestone_quarry")
		&"theatre":
			return &"wooden_o"
	return &"standard"


const _M12_SHADE_CAPS := {
	&"wood": 2, &"goak": 2, &"brick": 3, &"pot": 1, &"quilt": 2,
	&"ash": 1, &"pebble": 1,
	&"moss": 3, &"fern": 1, &"leaf": 1, &"reed": 1, &"bush": 1,
	&"tuft": 1, &"stained": 3, &"fish": 1, &"bread": 2, &"cheese": 1,
	&"meat": 1, &"ale": 1, &"clay": 1, &"granite": 3,
	&"deepmoss": 3, &"lakegrass": 2, &"goldlitter": 2, &"willowbark": 2, &"beechbark": 2,
}


## Resolves canonical M4BiomeData.profile(...) across all 6 canonical biomes with lean shade caps
## (zero extra palette groups -> ~185/255 per biome & guaranteed < 255 across all 6 biomes + M4+M5+M7+M8+M12!).
static func m12_profile(biome: StringName, culture: Variant = &"", data_dir := "") -> Dictionary:
	var bid := biome if biome in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(bid, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")
	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("m12_" + String(prof.biome))
	var dst_entries: Array = compact.get("_entries")
	for gname: StringName in src_pal.groups:
		var ids: Array = src_pal.groups[gname]
		var cap: int = int(_M12_SHADE_CAPS.get(gname, ids.size()))
		var take := mini(ids.size(), cap)
		var out_ids: Array[int] = []
		for i in take:
			if dst_entries.size() >= 255:
				break
			var sid: int = int(ids[i])
			dst_entries.append((src_entries[sid] as Array).duplicate())
			out_ids.append(dst_entries.size() - 1)
		if not out_ids.is_empty():
			compact.groups[gname] = out_ids
	prof.palette = compact
	return prof


## Pure deterministic planner matching Chronicle SiteDescriptor & M4/M5/M7/M8 builders.
static func plan_for(b: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var raw_t: Variant = b.get("type", b.get("role", &"covered_bazaar"))
	var requested_type := StringName(str(raw_t).strip_edges().to_lower())
	var stype := canonical_type(raw_t)
	var raw_biome: Variant = ctx.get("biome", b.get("biome", &"temperate_meadow"))
	var biome := StringName(str(raw_biome).strip_edges().to_lower()) if typeof(raw_biome) != TYPE_NIL else &"temperate_meadow"
	if not (biome in M4BiomeData.M4_BIOMES):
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
	var facing := _quantize_facing(b.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))

	var canon_lot: Vector3i = LOT_SIZES.get(stype, Vector3i(136, 160, 124))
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
		data_dir = data_dir,
		meta = {
			chronicle_lot = b.get("lot", []) if (b.get("lot", null) is Array) else [],
			storeys = _safe_int(b.get("storeys", 0), 0),
			flags = b.get("flags", []) if (b.get("flags", null) is Array) else [],
		},
	}


## Convenience entry supporting both `(type_id, spec, vol, pal, seed, origin)` and `(type_id, spec, vol, origin, seed)`.
static func build_type(type_id: Variant, spec: Dictionary, world: VoxelVolume, pal_or_origin: Variant = null,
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
	var actual_origin := origin
	if pal_or_origin is Vector3i:
		actual_origin = pal_or_origin
	var plan := plan_for(b, ctx)
	return build(plan, world, actual_origin)


## Builds the planned M12 Pack A structure into `world` anchored at `origin` (lot NW corner, origin.y = ground air level).
## Also accepts `(plan, world, pal, origin)` calling form seamlessly.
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
	if not plan.has("version") or not plan.has("seed") or not plan.has("variant") or not plan.has("group"):
		norm_plan = plan_for(plan, {})
	var stype := canonical_type(norm_plan.get("type", &"covered_bazaar"))
	var raw_biome: Variant = norm_plan.get("biome", &"temperate_meadow")
	var biome := StringName(str(raw_biome).strip_edges().to_lower()) if typeof(raw_biome) != TYPE_NIL else &"temperate_meadow"
	if not (biome in M4BiomeData.M4_BIOMES):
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
		&"covered_bazaar": _build_covered_bazaar(st)
		&"gaming_house":   _build_gaming_house(st)
		&"printing_house": _build_printing_house(st)
		&"shipyard":       _build_shipyard(st)
		&"shambles":       _build_shambles(st)
		&"tannery":        _build_tannery(st)
		&"dyeworks":       _build_dyeworks(st)
		&"weaver":         _build_weaver(st)
		&"pottery":        _build_pottery(st)
		&"glassworks":     _build_glassworks(st)
		&"cooperage":      _build_cooperage(st)
		&"goldsmith":      _build_goldsmith(st)
		&"bowyer":         _build_bowyer(st)
		&"quarry":         _build_quarry(st)
		&"dovecote":       _build_dovecote(st)
		&"salt_works":     _build_salt_works(st)
		&"shanty":         _build_shanty(st)
		&"theatre":        _build_theatre(st)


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
			if [&"straw", &"reedthatch"].has(mats.thatch) and pal.groups.has(&"tile"):
				mats.thatch = &"tile"
				mats.roof = &"tile"
				mats.ridge = &"tile"
				prof.roof_style = &"tile"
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
			if [&"tile", &"slate"].has(mats.roof) and pal.groups.has(&"straw"):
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
	for k in 8:
		var lx := 3 + posmod(int(VoxelVolume.hash3(s, k * 31 + 11, 47) * 991.0), st.lot.x - 6)
		var lz := 2 + posmod(int(VoxelVolume.hash3(s, k * 19 + 5, 53) * 89.0), 4)
		var p := st.wp(lx, -1, lz)
		if st.in_lot(p) and st.vol.get_voxel(p.x, p.y, p.z) != 0 and st.vol.get_voxel(p.x, p.y + 1, p.z) == 0:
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
		hall = [],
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
		if not pal.groups.has(top_g):
			top_g = &"moss" if pal.groups.has(&"moss") else (&"grass" if pal.groups.has(&"grass") else &"dirt")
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
		if not pal.groups.has(pg):
			pg = &"path" if pal.groups.has(&"path") else &"dirt"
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
		var res := M12CraftCivicOps.place(op_name, vol, pal, wp(local_pos.x, local_pos.y, local_pos.z), o)
		ops_placed.append(res)
		_absorb_op_lights(res)
		return res

	func place_m8_op(op_name: StringName, local_pos: Vector3i, opts: Dictionary = {}) -> Dictionary:
		var o := opts.duplicate(true)
		if not o.has("materials"):
			o["materials"] = mats
		if not o.has("seed"):
			o["seed"] = int(plan.seed) + ops_placed.size() * 97
		var res := M8TownOps.place(op_name, vol, pal, wp(local_pos.x, local_pos.y, local_pos.z), o)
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
		res["hash"] = M12CraftCivicBuilder._compute_world_hash(vol, origin, lot, res)
		return res


# ===================================================================== shared architectural helpers

## Guaranteed 17-wide straight stair (SCALE.md S1-S7) running along +X (dir_x=+1) or -X (dir_x=-1).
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
				st.put_w(Vector3i(x, mid_y, side_z), st.pal.second(plank_g))
				if prev_rail_y >= 0 and prev_rail_y != rail_y:
					for y in range(mini(prev_rail_y, rail_y), maxi(prev_rail_y, rail_y) + 1):
						st.put_w(Vector3i(x, y, side_z), st.pal.groups[timber_g][0])
				if prev_mid_y >= 0 and prev_mid_y != mid_y:
					for y in range(mini(prev_mid_y, mid_y), maxi(prev_mid_y, mid_y) + 1):
						st.put_w(Vector3i(x, y, side_z), st.pal.second(plank_g))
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
					st.put_w(Vector3i(x, u_y + 7, side_z), st.pal.second(plank_g))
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
					st.put_w(Vector3i(back_rail_x, u_y + 7, z), st.pal.second(plank_g))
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


static func _build_side_steps_east(st: _BuildState, wall_x: int, cz: int, half_w: int, floor_y: int, mat_g := &"") -> void:
	var g: StringName = mat_g if mat_g != &"" else st.mats.stone
	if floor_y <= 0:
		return
	var n_risers := ceili(float(floor_y) / 4.0)
	var m_steps := n_risers - 1
	for k in range(0, m_steps):
		var sy := floor_y - (k + 1) * 4
		if sy <= 0:
			break
		var x0 := wall_x + 1 + k * 5
		var x1 := x0 + 4
		st.fill_stone_box(Vector3i(x0, -1, cz - half_w), Vector3i(x1, sy - 1, cz + half_w), g)


static func _carve_arch_door(st: _BuildState, cx: int, base_y: int, z0: int, z1: int, half_w: int, clear_h: int, stone_g := &"") -> void:
	var sg: StringName = stone_g if stone_g != &"" else st.mats.stone
	st.clear_box(Vector3i(cx - half_w, base_y, z0 - 1), Vector3i(cx + half_w, base_y + clear_h - 1, z1 + 1))
	st.fill_stone_box(Vector3i(cx - half_w - 2, base_y, z0), Vector3i(cx - half_w - 1, base_y + clear_h + 2, z1 + 1), sg)
	st.fill_stone_box(Vector3i(cx + half_w + 1, base_y, z0), Vector3i(cx + half_w + 2, base_y + clear_h + 2, z1 + 1), sg)
	st.fill_stone_box(Vector3i(cx - half_w - 2, base_y + clear_h, z0), Vector3i(cx + half_w + 2, base_y + clear_h + 3, z1 + 1), sg)
	st.fill_box_g(Vector3i(cx - 1, base_y + clear_h + 1, z1 + 1), Vector3i(cx + 1, base_y + clear_h + 4, z1 + 2), sg, 3 if float(st.pal.groups[sg].size()) > 3 else 0)


static func _carve_east_door(st: _BuildState, cz: int, base_y: int, x0: int, x1: int, half_w: int, clear_h: int, trim_g := &"") -> void:
	var tg: StringName = trim_g if trim_g != &"" else st.mats.timber
	st.clear_box(Vector3i(x0 - 1, base_y, cz - half_w), Vector3i(x1 + 1, base_y + clear_h - 1, cz + half_w))
	st.fill_timber_box(Vector3i(x0, base_y, cz - half_w - 2), Vector3i(x1, base_y + clear_h + 1, cz - half_w - 1), true, tg)
	st.fill_timber_box(Vector3i(x0, base_y, cz + half_w + 1), Vector3i(x1, base_y + clear_h + 1, cz + half_w + 2), true, tg)
	st.fill_timber_box(Vector3i(x0, base_y + clear_h, cz - half_w - 2), Vector3i(x1, base_y + clear_h + 2, cz + half_w + 2), false, tg)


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


## Shared 2-storey half-timbered / stone-ground urban workshop shell builder (guaranteed H1/H4 >= 38!).
static func _build_two_storey_shell(st: _BuildState, x0: int, x1: int, z0: int, z1: int,
		g_y: int, u_y: int, u_top: int, stone_ground := true, jetty_s := 2,
		roof_ovr := &"", plaster_ovr := &"", ridge_x := true) -> int:
	var st_g: StringName = st.mats.stone
	var tim_g: StringName = st.mats.timber
	var pl_g: StringName = plaster_ovr if plaster_ovr != &"" else st.mats.plaster
	var fl_g: StringName = st.mats.floor
	var roof_g: StringName = roof_ovr if roof_ovr != &"" else st.mats.roof

	st.fill_stone_box(Vector3i(x0, -6, z0), Vector3i(x1, g_y - 1, z1), st_g)
	st.fill_box_g(Vector3i(x0 + 3, g_y - 1, z0 + 3), Vector3i(x1 - 3, g_y - 1, z1 - 3), fl_g, -1)

	if stone_ground:
		st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x1, u_y - 1, z0 + 2), st_g)
		st.fill_stone_box(Vector3i(x0, g_y, z1 - 2), Vector3i(x1, u_y - 1, z1), st_g)
		st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x0 + 2, u_y - 1, z1), st_g)
		st.fill_stone_box(Vector3i(x1 - 2, g_y, z0), Vector3i(x1, u_y - 1, z1), st_g)
	else:
		for lx in range(x0, x1 + 1):
			var post := posmod(lx - x0, 14) <= 1 or lx <= x0 + 1 or lx >= x1 - 1
			for y in range(g_y, u_y):
				var g := st_g if y < g_y + 6 else (tim_g if (post or y >= u_y - 2) else pl_g)
				st.put_g(lx, y, z0, g, 0 if post else -1)
				st.put_g(lx, y, z0 + 1, g, 1)
				st.put_g(lx, y, z0 + 2, g, 1)
				st.put_g(lx, y, z1 - 2, g, 1)
				st.put_g(lx, y, z1 - 1, g, 1)
				st.put_g(lx, y, z1, g, 0 if post else -1)
		for lz in range(z0, z1 + 1):
			var post := posmod(lz - z0, 14) <= 1 or lz <= z0 + 1 or lz >= z1 - 1
			for y in range(g_y, u_y):
				var g := st_g if y < g_y + 6 else (tim_g if (post or y >= u_y - 2) else pl_g)
				st.put_g(x0, y, lz, g, 0 if post else -1)
				st.put_g(x0 + 1, y, lz, g, 1)
				st.put_g(x0 + 2, y, lz, g, 1)
				st.put_g(x1 - 2, y, lz, g, 1)
				st.put_g(x1 - 1, y, lz, g, 1)
				st.put_g(x1, y, lz, g, 0 if post else -1)

	var uz1 := z1 + jetty_s
	st.fill_timber_box(Vector3i(x0, u_y - 3, z0), Vector3i(x1, u_y - 2, uz1), false, tim_g)
	st.fill_box_g(Vector3i(x0 + 2, u_y - 1, z0 + 2), Vector3i(x1 - 2, u_y - 1, uz1 - 2), fl_g, -1)
	if jetty_s > 0:
		for cx_c in range(x0 + 4, x1 - 3, 12):
			st.fill_timber_box(Vector3i(cx_c, u_y - 5, z1 + 1), Vector3i(cx_c + 1, u_y - 3, uz1), true, tim_g)

	for lx in range(x0, x1 + 1):
		var stud := posmod(lx - x0, 12) <= 1 or lx <= x0 + 1 or lx >= x1 - 1
		for y in range(u_y, u_top + 1):
			var g := tim_g if (stud or y <= u_y + 1 or y >= u_top - 1) else pl_g
			st.put_g(lx, y, z0, g, 0 if stud else -1)
			st.put_g(lx, y, z0 + 1, g, 1)
			st.put_g(lx, y, uz1 - 1, g, 1)
			st.put_g(lx, y, uz1, g, 0 if stud else -1)
	for lz in range(z0, uz1 + 1):
		var stud := posmod(lz - z0, 12) <= 1 or lz <= z0 + 1 or lz >= uz1 - 1
		for y in range(u_y, u_top + 1):
			var g := tim_g if (stud or y <= u_y + 1 or y >= u_top - 1) else pl_g
			st.put_g(x0, y, lz, g, 0 if stud else -1)
			st.put_g(x0 + 1, y, lz, g, 1)
			st.put_g(x1 - 1, y, lz, g, 1)
			st.put_g(x1, y, lz, g, 0 if stud else -1)

	return _build_pitched_roof(st, x0, x1, z0, uz1, u_top + 1, 3, 3, roof_g, pl_g, ridge_x)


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
	st.host.close()


static func _interior_hearth(st: _BuildState, lx: int, fy: int, lz: int, facing: Vector3i, top_h := 34, half_w := 5) -> void:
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


static func _ceiling_lantern(st: _BuildState, lx: int, ceil_y: int, lz: int, floor_y: int) -> void:
	var bot_y := maxi(floor_y + 34, ceil_y - 7)
	if bot_y + 3 > ceil_y:
		return
	for y in range(bot_y + 3, ceil_y + 1):
		st.put_g(lx, y, lz, &"iron", 0)
	st.fill_box_g(Vector3i(lx - 1, bot_y, lz - 1), Vector3i(lx + 1, bot_y + 3, lz + 1), &"iron", 0)
	st.put_g(lx, bot_y + 1, lz, st.mats.lamp, 0)
	st.put_g(lx, bot_y + 2, lz, st.mats.lamp, 0)
	st.add_light(Vector3(st.wp(lx, bot_y + 1, lz)), &"COLD" if st.prof.is_underground else &"LAMP", 1.3, 6.0)


static func _wall_window(st: _BuildState, cx: int, y0: int, y1: int, z0: int, z1: int, along_x := true, stained := false, barred := false, shuttered := false) -> void:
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
					if barred and (posmod(lx - (cx - hw), 2) == 0 or y == (y0 + y1) / 2):
						st.put_g(lx, y, z1, &"iron", 0)
		st.fill_timber_box(Vector3i(cx - hw - 1, y0 - 1, z0), Vector3i(cx + hw + 1, y0 - 1, z1 + 1), false)
		if shuttered:
			st.fill_timber_box(Vector3i(cx - hw - 3, y0, z1 + 1), Vector3i(cx - hw - 1, y1, z1 + 1), true, &"doak")
			st.fill_timber_box(Vector3i(cx + hw + 1, y0, z1 + 1), Vector3i(cx + hw + 3, y1, z1 + 1), true, &"doak")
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


static func _wall_shelf(st: _BuildState, lx: int, fy: int, lz: int, w: int, h := 24, items_ovr: Array = []) -> void:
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
	var items: Array = items_ovr if not items_ovr.is_empty() else [&"pot", &"book", &"cheese", &"bread", &"herb", &"potion"]
	for sy: int in [2, 10, 18]:
		if sy + 4 >= h:
			continue
		for dx in range(2, w - 3, 4):
			var ig: StringName = items[posmod(int(st.plan.seed) + dx + sy, items.size())]
			st.fill_box_g(Vector3i(lx + dx, fy + sy, lz + 1), Vector3i(lx + dx + 2, fy + sy + 3, lz + 3), ig, 0)
	st.host.close()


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


static func _wall_torch(st: _BuildState, lx: int, ly: int, lz: int, out_z := 1) -> void:
	st.fill_box_g(Vector3i(lx, ly, lz), Vector3i(lx, ly + 2, lz + out_z), &"iron", 0)
	st.put_g(lx, ly + 3, lz + out_z, &"ember", 0)
	st.add_light(Vector3(st.wp(lx, ly + 4, lz + out_z * 2)), &"FIRE", 1.3, 5.5)


static func _exterior_chimney(st: _BuildState, cx: int, cz: int, top_y: int) -> void:
	var sg: StringName = st.mats.hearth_stone
	st.fill_stone_box(Vector3i(cx - 4, -2, cz - 4), Vector3i(cx + 4, 24, cz + 4), sg)
	st.fill_stone_box(Vector3i(cx - 3, 25, cz - 3), Vector3i(cx + 3, top_y - 2, cz + 3), sg)
	st.fill_stone_box(Vector3i(cx - 4, top_y - 1, cz - 4), Vector3i(cx + 4, top_y, cz + 4), sg)
	st.clear_box(Vector3i(cx - 1, top_y - 3, cz - 1), Vector3i(cx + 1, top_y, cz + 1))
	st.anchors[&"chimney"] = st.wp(cx, top_y + 1, cz)


static func _striped_awning(st: _BuildState, x0: int, x1: int, wall_z: int, top_y: int, depth := 7, col_a := &"rpaint", col_b := &"canvas") -> void:
	for dz in range(1, depth + 1):
		var ay := top_y - dz / 2
		for lx in range(x0, x1 + 1):
			var stp := posmod(lx - x0, 6) < 3
			var cg: StringName = col_a if stp else col_b
			st.put_g(lx, ay, wall_z + dz, cg, 0)
			st.put_g(lx, ay - 1, wall_z + dz, cg, 1)
			if dz == depth and posmod(lx - x0, 3) != 0:
				st.put_g(lx, ay - 2, wall_z + dz, cg, 0)


# ===================================================================== 1. COVERED BAZAAR (Commerce)

static func _build_covered_bazaar(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var dome_g: StringName = &"tile" if (not bool(st.prof.is_underground) and st.pal.groups.has(&"tile")) else st.mats.roof
	var accent_g: StringName = &"ochre" if (not bool(st.prof.is_underground) and st.pal.groups.has(&"ochre")) else st.mats.plaster
	var x0 := 12
	var x1 := 148
	var z0 := 16
	var z1 := 92
	var g_y := 4
	var wall_top := 45  # clear headroom = 41 >= 32!
	var cx := (x0 + x1) / 2
	var cz := (z0 + z1) / 2

	st.paint_path(cx - 14, z1 + 1, cx + 14, st.lot.z - 2, st.mats.cobble)
	st.paint_path(12, z1 + 1, 148, z1 + 12, st.mats.cobble)

	# Raised mosaic bazaar street platform & alternating ochre/ashlar vaulted walls
	st.fill_stone_box(Vector3i(x0, -6, z0), Vector3i(x1, g_y - 1, z1), st_g)
	for lz in range(z0 + 3, z1 - 2):
		for lx in range(x0 + 3, x1 - 2):
			var chk := posmod(lx / 4 + lz / 4, 2) == 0
			st.put_g(lx, g_y - 1, lz, accent_g if chk else st_g, 0)

	# Perimeter arcade walls with warm horizontal ochre trim courses
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x1, wall_top, z0 + 2), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z1 - 2), Vector3i(x1, wall_top, z1), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x0 + 2, wall_top, z1), st_g)
	st.fill_stone_box(Vector3i(x1 - 2, g_y, z0), Vector3i(x1, wall_top, z1), st_g)
	for by: int in [14, 26, 38]:
		st.fill_box_g(Vector3i(x0, by, z1), Vector3i(x1, by + 1, z1), accent_g, 0)
		st.fill_box_g(Vector3i(x0, by, z0), Vector3i(x1, by + 1, z0), accent_g, 0)

	# Flat stone terrace parapet roof (y = wall_top + 1 .. wall_top + 3) + battlement cornice
	st.fill_stone_box(Vector3i(x0 - 1, wall_top + 1, z0 - 1), Vector3i(x1 + 1, wall_top + 2, z1 + 1), st_g)
	for lx in range(x0 - 1, x1 + 2):
		if posmod(lx - x0, 6) < 4:
			st.fill_box_g(Vector3i(lx, wall_top + 3, z0 - 1), Vector3i(lx, wall_top + 5, z0), accent_g, 0)
			st.fill_box_g(Vector3i(lx, wall_top + 3, z1), Vector3i(lx, wall_top + 5, z1 + 1), accent_g, 0)

	# Signature TRIPLE RIBBED BAZAAR DOMES crowning the vaulted bazaar spine!
	if not bool(st.prof.is_underground):
		var dome_specs := [[38, 17, 22], [cx, 22, 30], [122, 17, 22]]
		for ds: Array in dome_specs:
			var dcx: int = ds[0]
			var drad: float = float(ds[1])
			var dh: int = ds[2]
			# Clear circular oculus ceiling under dome drum cleanly
			for lz in range(cz - int(drad) + 3, cz + int(drad) - 2):
				for lx in range(dcx - int(drad) + 3, dcx + int(drad) - 2):
					if Vector2(float(lx - dcx), float(lz - cz)).length() <= drad - 3.0:
						st.put_w(st.wp(lx, wall_top + 1, lz), 0)
						st.put_w(st.wp(lx, wall_top + 2, lz), 0)
			for dy in range(1, dh + 1):
				var t := float(dy) / float(dh)
				var r_out := maxf(4.2, drad * sqrt(maxf(0.04, 1.0 - t * t * 0.95)))
				var r_in := maxf(2.0, r_out - 3.0)
				var ri := ceili(r_out)
				for dz in range(-ri, ri + 1):
					for dx in range(-ri, ri + 1):
						var d := Vector2(float(dx), float(dz)).length()
						if d <= r_out and (dy == 1 or d >= r_in):
							var rib := posmod(roundi(atan2(float(dz), float(dx)) * 8.0 / PI), 2) == 0
							st.put_g(dcx + dx, wall_top + 2 + dy, cz + dz, accent_g if rib else dome_g, dy % 2)
			# Brass finial & glazed oculus cap crowning each dome
			var fy := wall_top + 3 + dh
			st.fill_box_g(Vector3i(dcx - 3, fy - 1, cz - 3), Vector3i(dcx + 3, fy + 1, cz + 3), st_g, 0)
			st.fill_box_g(Vector3i(dcx - 1, fy + 2, cz - 1), Vector3i(dcx + 1, fy + 3, cz + 1), &"gold", 1)
			st.fill_box_g(Vector3i(dcx, fy + 4, cz), Vector3i(dcx, fy + 7, cz), &"gold", 1)

	# Monumental central south bazaar_vault_arcade portal (cx=80, z=92 -> clear 19x34!)
	st.clear_box(Vector3i(cx - 10, g_y, z1 - 3), Vector3i(cx + 10, g_y + 40, z1 + 3))
	st.place_op(&"bazaar_vault_arcade", Vector3i(cx, g_y, z1), {facing = Vector3i(0, 0, 1), open_hw = 9, pier_w = 5, spring_y = 34, arch_rise = 8, depth_half = 3})
	# Flanking south striped market awnings & stained clerestory windows
	_striped_awning(st, x0 + 6, cx - 18, z1, g_y + 39, 7, &"rug", &"canvas")
	_striped_awning(st, cx + 18, x1 - 6, z1, g_y + 39, 7, &"dpaint", &"linen")
	_wall_window(st, 34, g_y + 14, g_y + 26, z1 - 2, z1, true, true)
	_wall_window(st, 126, g_y + 14, g_y + 26, z1 - 2, z1, true, true)
	_wall_window(st, x0 + 1, g_y + 16, g_y + 28, cz, cz, false, true)

	# Interior vaulted colonnade piers & stocked merchant stall bays along east/west & north walls!
	for px: int in [48, 110]:
		for pz: int in [34, 70]:
			st.fill_stone_box(Vector3i(px, g_y, pz), Vector3i(px + 2, wall_top, pz + 2), st_g)
	# Stocked stall counters along west, east, and north recesses (leaving central promenade x=56..104 100% open!)
	_counter(st, x0 + 5, g_y, 26, 14, 18, 12)
	_counter(st, x0 + 5, g_y, 56, 14, 18, 12)
	_counter(st, x1 - 19, g_y, 26, 14, 18, 12)
	_counter(st, x1 - 19, g_y, 56, 14, 18, 12)
	# Colorful textile rolls & spice jars on bazaar counters
	for sy: int in [30, 60]:
		st.fill_box_g(Vector3i(x0 + 8, g_y + 12, sy), Vector3i(x0 + 14, g_y + 15, sy + 8), &"rug" if sy == 30 else &"quilt", 0)
		st.fill_box_g(Vector3i(x1 - 15, g_y + 12, sy), Vector3i(x1 - 9, g_y + 15, sy + 8), &"pot" if sy == 30 else &"gold", 0)
	_floor_rug(st, cx - 14, g_y, cz - 14, 28, 28, 0)
	_wall_shelf(st, cx - 14, g_y, z0 + 3, 28, 24, [&"rug", &"pot", &"gold", &"potion"])
	_ceiling_lantern(st, 56, wall_top + 1, cz, g_y)
	_ceiling_lantern(st, 104, wall_top + 1, cz, g_y)

	st.door_world_pos = st.wp(cx, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"bazaar_arcade", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 3, st.origin.z + z0 + 3, x1 - x0 - 6, z1 - z0 - 6), rooms = [&"stall_bay", &"counting_room"]},
	]
	st.add_slot(&"hall", &"bazaar_crossing", st.wp(cx, g_y, cz + 6), &"ground", &"stall_bay", Vector3i(0, 0, -1), &"bazaar_vault_arcade")
	st.add_slot(&"shop", &"bazaar_stall_west", st.wp(36, g_y, 62), &"ground", &"stall_bay", Vector3i(-1, 0, 0))
	st.add_slot(&"shop", &"bazaar_stall_east", st.wp(124, g_y, 62), &"ground", &"stall_bay", Vector3i(1, 0, 0))
	st.add_slot(&"work", &"bazaar_counting", st.wp(cx, g_y, 34), &"ground", &"counting_room", Vector3i(0, 0, -1))
	st.cutaway_y = 38


# ===================================================================== 2. GAMING HOUSE (Commerce)

static func _build_gaming_house(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var roof_g: StringName = &"slate" if (not bool(st.prof.is_underground) and st.pal.groups.has(&"slate")) else st.mats.roof
	var x0 := 18
	var x1 := 114
	var z0 := 16
	var z1 := 82
	var g_y := 5
	var u_y := 45
	var u_top := 83
	var cx := (x0 + x1) / 2

	st.paint_path(12, z1 + 1, st.lot.x - 12, st.lot.z - 2, st.mats.cobble)
	var apex := _build_two_storey_shell(st, x0, x1, z0, z1, g_y, u_y, u_top, true, 3, roof_g, st.mats.plaster, true)
	_exterior_chimney(st, x0 - 2, 48, apex + 5)

	# Shuttered dark-oak nightlife facade + crimson-framed entrance arch & hanging merchant sign!
	_carve_arch_door(st, cx, g_y, z1 - 2, z1, 7, 34, &"rpaint")
	_build_entry_steps(st, cx, z1, 9, g_y, st_g)
	_wall_window(st, cx - 26, g_y + 13, g_y + 25, z1 - 2, z1, true, false, false, true)
	_wall_window(st, cx + 26, g_y + 13, g_y + 25, z1 - 2, z1, true, false, false, true)
	_wall_window(st, cx - 20, u_y + 11, u_y + 23, z1 + 2, z1 + 3, true, true, false, true)
	_wall_window(st, cx + 20, u_y + 11, u_y + 23, z1 + 2, z1 + 3, true, true, false, true)
	_wall_torch(st, cx - 12, 36, z1 + 1, 1)
	_wall_torch(st, cx + 12, 36, z1 + 1, 1)
	st.place_m8_op(&"merchant_sign", Vector3i(cx + 34, 0, z1 + 12), {facing = Vector3i(0, 0, 1)})

	# Straight 17-wide stair along north wall (g_y=5 -> u_y=45!)
	var sl := _build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 38, st.origin.z + z0 + 3, STAIR_WIDTH, 1,
			st.origin.x + x0 + 2, st.origin.x + x1 - 2, st.origin.z + z0 + 2, st.origin.z + z1 - 2,
			&"ground", &"upper", STAIR_GOING, true, true)
	st.anchors[&"stair"] = sl

	# Ground taproom & hazard hall: gaming_dice_table (west), bar counter (east), warm hearth
	st.place_op(&"gaming_dice_table", Vector3i(40, g_y, 58), {facing = Vector3i(0, 0, 1)})
	_counter(st, 88, g_y, 50, 18, 16, 12)
	_wall_shelf(st, 90, g_y, z0 + 3, 18, 22, [&"ale", &"potion", &"gold"])
	_floor_rug(st, 30, g_y, 48, 46, 24, 0)
	_ceiling_lantern(st, cx, u_y - 3, 60, g_y)

	# Upper floor: private high-stakes counting room & secret backroom strongbox!
	_interior_hearth(st, x0 + 2, u_y, 56, Vector3i(1, 0, 0), 34, 5)
	st.kit.table(st.wp(42, u_y, 56), 16, 10, 12)
	st.kit.chest(st.wp(94, u_y, 62), Vector3i(1, 0, 0), Vector3i(0, 0, -1), false)
	_pallet_bed(st, 88, u_y, 46, true, true)
	_floor_rug(st, 36, u_y, 50, 32, 20, 1)

	st.door_world_pos = st.wp(cx, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"hazard_taproom", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 3, st.origin.z + z0 + 3, x1 - x0 - 6, z1 - z0 - 6), rooms = [&"taproom", &"counting_room"]},
		{id = &"upper", name = &"high_stakes_parlor", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, x1 - x0 - 4, (z1 + 3) - z0 - 4), rooms = [&"counting_room", &"secret_room"]},
	]
	st.add_slot(&"bar", &"gaming_dice_seat", st.wp(56, g_y, 58), &"ground", &"taproom", Vector3i(-1, 0, 0), &"gaming_dice_table")
	st.add_slot(&"bar", &"gaming_bar_order", st.wp(78, g_y, 58), &"ground", &"taproom", Vector3i(1, 0, 0))
	st.add_slot(&"vault", &"gaming_secret_box", st.wp(82, u_y, 66), &"upper", &"secret_room", Vector3i(1, 0, 0))
	st.add_slot(&"work", &"gaming_ledger", st.wp(50, u_y, 72), &"upper", &"counting_room", Vector3i(0, 0, -1))
	st.cutaway_y = 38


# ===================================================================== 3. PRINTING HOUSE (Craft)

static func _build_printing_house(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var tim_g: StringName = st.mats.timber
	var pl_g: StringName = &"whitewash" if (not bool(st.prof.is_underground) and st.pal.groups.has(&"whitewash")) else st.mats.plaster
	var x0 := 20
	var x1 := 116
	var z0 := 16
	var z1 := 82
	var g_y := 5
	var u_y := 45
	var u_top := 83
	var cx := (x0 + x1) / 2

	st.paint_path(12, z1 + 1, st.lot.x - 12, st.lot.z - 2, st.mats.cobble)
	# Street-facing guild gable (ridge along Z!) with attic paper hoist beam
	var apex := _build_two_storey_shell(st, x0, x1, z0, z1, g_y, u_y, u_top, true, 2, st.mats.roof, pl_g, false)
	_exterior_chimney(st, x0 - 2, 46, apex + 5)
	if not bool(st.prof.is_underground):
		st.fill_timber_box(Vector3i(cx - 1, apex - 9, z1 + 2), Vector3i(cx + 1, apex - 7, z1 + 12), false, tim_g)
		for y in range(apex - 21, apex - 9):
			st.put_g(cx, y, z1 + 10, &"rope", y % 2)
		st.fill_box_g(Vector3i(cx - 1, apex - 23, z1 + 9), Vector3i(cx + 1, apex - 21, z1 + 11), &"iron", 0)

	# Wide shopfront doorway, broadsheet windows, exterior notice board & guild signboard!
	_carve_arch_door(st, cx, g_y, z1 - 2, z1, 7, 34, st_g)
	_build_entry_steps(st, cx, z1, 9, g_y, st_g)
	_wall_window(st, cx - 26, g_y + 12, g_y + 26, z1 - 2, z1, true, false)
	_wall_window(st, cx + 26, g_y + 12, g_y + 26, z1 - 2, z1, true, false)
	_wall_window(st, cx - 20, u_y + 12, u_y + 24, z1 + 1, z1 + 2, true, false)
	_wall_window(st, cx + 20, u_y + 12, u_y + 24, z1 + 1, z1 + 2, true, false)
	st.place_m5_op(&"notice_board", Vector3i(cx + 32, 0, z1 + 16), {facing = Vector3i(0, 0, 1)})
	st.place_m8_op(&"merchant_sign", Vector3i(cx - 34, 0, z1 + 12), {facing = Vector3i(0, 0, 1)})

	# Straight 17-wide stair along north wall (g_y=5 -> u_y=45!)
	var sl := _build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 40, st.origin.z + z0 + 3, STAIR_WIDTH, 1,
			st.origin.x + x0 + 2, st.origin.x + x1 - 2, st.origin.z + z0 + 2, st.origin.z + z1 - 2,
			&"ground", &"upper", STAIR_GOING, true, true)
	st.anchors[&"stair"] = sl

	# Ground press room & bookshop: printing_press (west), bookshop counter & bookshelves (east)
	st.place_op(&"printing_press", Vector3i(40, g_y, 56), {facing = Vector3i(0, 0, 1)})
	_counter(st, 88, g_y, 54, 18, 12, 12)
	st.fill_box_g(Vector3i(92, g_y + 12, 57), Vector3i(98, g_y + 14, 62), &"linen", 0)
	_wall_shelf(st, 88, g_y, z0 + 3, 20, 24, [&"book", &"linen", &"book"])
	_ceiling_lantern(st, cx, u_y - 3, 58, g_y)

	# Upper paper drying rack loft & master printer's quarters
	_interior_hearth(st, x0 + 2, u_y, 54, Vector3i(1, 0, 0), 34, 5)
	_wall_shelf(st, 36, u_y, z1 - 5, 22, 22, [&"linen", &"book", &"linen"])
	_pallet_bed(st, 90, u_y, 54, true, false)
	st.kit.table(st.wp(64, u_y, 54), 14, 10, 12)

	st.door_world_pos = st.wp(cx, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"press_room", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 3, st.origin.z + z0 + 3, x1 - x0 - 6, z1 - z0 - 6), rooms = [&"press_room", &"shopfront"]},
		{id = &"upper", name = &"paper_loft", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, x1 - x0 - 4, (z1 + 2) - z0 - 4), rooms = [&"storeroom", &"bedchamber"]},
	]
	st.add_slot(&"work", &"print_press_station", st.wp(40, g_y, 68), &"ground", &"press_room", Vector3i(0, 0, -1), &"printing_press")
	st.add_slot(&"shop", &"print_book_counter", st.wp(94, g_y, 70), &"ground", &"shopfront", Vector3i(0, 0, -1))
	st.add_slot(&"sleep", &"printer_loft_bed", st.wp(82, u_y, 62), &"upper", &"bedchamber", Vector3i(1, 0, 0))
	st.cutaway_y = 38


# ===================================================================== 4. SHIPYARD (Craft)

static func _build_shipyard(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var tim_g: StringName = st.mats.timber
	var plk_g: StringName = st.mats.plank
	var roof_g: StringName = st.mats.roof
	var wat_g: StringName = st.mats.water
	var sx0 := 12
	var sx1 := 82
	var sz0 := 16
	var sz1 := 92
	var g_y := 2
	var plate_y := 42  # clear headroom = 40 >= 32!
	var door_cx := 48

	# Cobbled work quay across south & east slipway yard, with shallow launching basin strictly at SE foot (z=98..126, x=94..148)!
	st.paint_path(12, sz1 + 1, 90, st.lot.z - 2, st.mats.cobble)
	st.paint_path(82, 16, 148, 98, st.mats.cobble)
	# Shallow stone-curbed coastal/lake launching water apron at SE corner (well east of door_cx=48!)
	for lz in range(96, 128):
		for lx in range(90, 150):
			var rim := lx == 90 or lx == 149 or lz == 96 or lz == 127
			if rim:
				st.fill_stone_box(Vector3i(lx, -3, lz), Vector3i(lx, 0, lz), st_g)
			else:
				st.put_g(lx, -3, lz, st_g, 0)
				st.put_g(lx, -2, lz, wat_g, 0)
				st.put_g(lx, -1, lz, wat_g, 1 if posmod(lx + lz, 5) == 0 else 0)

	# West tall open-bay heavy timber boat-shed (x=12..82, z=16..92)
	st.fill_stone_box(Vector3i(sx0, -6, sz0), Vector3i(sx1, g_y - 1, sz1), st_g)
	st.fill_box_g(Vector3i(sx0 + 2, g_y - 1, sz0 + 2), Vector3i(sx1 - 2, g_y - 1, sz1 - 2), plk_g, -1)
	# Heavy timber post bays + north & west plank walls (east & south partially open-bay toward slipway!)
	for px: int in [sx0, sx0 + 22, sx0 + 46, sx1 - 2]:
		for pz: int in [sz0, sz0 + 24, sz0 + 50, sz1 - 2]:
			if px > sx0 and px < sx1 - 2 and pz > sz0 and pz < sz1 - 2:
				continue
			st.fill_timber_box(Vector3i(px, g_y, pz), Vector3i(px + 2, plate_y, pz + 2), true, tim_g)
	# Solid timber board cladding along north & west walls + upper south lintel
	st.fill_box_g(Vector3i(sx0, g_y, sz0), Vector3i(sx1, plate_y, sz0 + 1), plk_g, -1)
	st.fill_box_g(Vector3i(sx0, g_y, sz0), Vector3i(sx0 + 1, plate_y, sz1), plk_g, -1)
	st.fill_timber_box(Vector3i(sx0, plate_y - 3, sz1 - 2), Vector3i(sx1, plate_y, sz1), false, tim_g)
	st.fill_timber_box(Vector3i(sx1 - 2, plate_y - 3, sz0), Vector3i(sx1, plate_y, sz1), false, tim_g)
	# South flanking shop wall wings leaving wide 20-vox boat-shed entrance at door_cx=48!
	st.fill_box_g(Vector3i(sx0, g_y, sz1 - 1), Vector3i(door_cx - 10, plate_y - 3, sz1), plk_g, -1)
	st.fill_box_g(Vector3i(door_cx + 10, g_y, sz1 - 1), Vector3i(sx1, plate_y - 3, sz1), plk_g, -1)
	# Pitched boat-shed roof (ridge along Z!)
	_build_pitched_roof(st, sx0, sx1, sz0, sz1, plate_y + 1, 4, 3, roof_g, plk_g, false)

	# East open-air stone-revetted launching yard featuring monumental shipyard_slipway + ship hull in progress!
	st.place_op(&"shipyard_slipway", Vector3i(118, 0, 58), {facing = Vector3i(0, 0, 1), half_len = 22, half_beam = 10})
	# Timber timber-hoisting bollard & coiled rigging lines on quay between shed & slipway
	for bz: int in [80, 94]:
		st.fill_timber_box(Vector3i(86, 0, bz), Vector3i(88, 7, bz + 2), true, tim_g)
		st.fill_box_g(Vector3i(86, 3, bz), Vector3i(88, 4, bz + 2), &"rope", 0)
	# Stacked seasoned oak keel planks inside west boat-shed + shipwright's bench & chandlery counter!
	st.fill_timber_box(Vector3i(sx0 + 5, g_y, sz0 + 6), Vector3i(sx0 + 38, g_y + 7, sz0 + 14), false, plk_g)
	_counter(st, sx0 + 5, g_y, 50, 16, 12, 12)
	_wall_shelf(st, sx0 + 44, g_y, sz0 + 3, 24, 22, [&"rope", &"canvas", &"iron", &"pot"])
	st.fill_timber_box(Vector3i(sx0, plate_y - 1, 53), Vector3i(sx1, plate_y, 55), false, tim_g)
	_ceiling_lantern(st, door_cx, plate_y - 1, 54, g_y)

	st.door_world_pos = st.wp(door_cx, g_y, sz1)
	st.floors = [
		{id = &"ground", name = &"boat_shed", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + sx0 + 3, st.origin.z + sz0 + 3, sx1 - sx0 - 6, sz1 - sz0 - 6), rooms = [&"workshop_floor", &"storeroom"]},
		{id = &"yard", name = &"slipway_yard", y = st.origin.y, rect = Rect2i(st.origin.x + 84, st.origin.z + 20, 62, 74), rooms = [&"yard"]},
	]
	st.add_slot(&"work", &"shipyard_bench", st.wp(door_cx, g_y, 56), &"ground", &"workshop_floor", Vector3i(-1, 0, 0))
	st.add_slot(&"work", &"shipyard_slipway_work", st.wp(96, 0, 62), &"yard", &"yard", Vector3i(1, 0, 0), &"shipyard_slipway")
	st.add_slot(&"shop", &"shipyard_chandlery", st.wp(sx0 + 28, g_y, 56), &"ground", &"storeroom", Vector3i(-1, 0, 0))
	st.cutaway_y = 36


# ===================================================================== 5. SHAMBLES (Craft)

static func _build_shambles(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var x0 := 18
	var x1 := 114
	var z0 := 16
	var z1 := 78
	var g_y := 5
	var u_y := 45
	var u_top := 83
	var cx := (x0 + x1) / 2

	st.paint_path(12, z1 + 1, st.lot.x - 12, st.lot.z - 2, st.mats.cobble)
	# Recessed stone wash-down market gutter running along street front (z=98..100, flush y=-1 -> zero trip hazard!)
	st.fill_box_g(Vector3i(14, -1, 98), Vector3i(st.lot.x - 14, -1, 100), &"dflag", 0)

	var apex := _build_two_storey_shell(st, x0, x1, z0, z1, g_y, u_y, u_top, false, 4, st.mats.roof, st.mats.plaster, true)
	# Prominent brick smokehouse curing chimney on west gable
	_exterior_chimney(st, x0 - 2, 46, apex + 6)

	# Bold red-and-cream striped butcher's awning along south front (high >= 36 vox clear!)
	_striped_awning(st, x0 + 2, cx - 10, z1, g_y + 36, 7, &"rpaint", &"linen")
	_striped_awning(st, cx + 10, x1 - 2, z1, g_y + 36, 7, &"rpaint", &"linen")
	_carve_arch_door(st, cx, g_y, z1 - 2, z1, 7, 34, st_g)
	_build_entry_steps(st, cx, z1, 9, g_y, st_g)
	_wall_window(st, cx - 26, g_y + 12, g_y + 24, z1 - 2, z1, true, false)
	_wall_window(st, cx + 26, g_y + 12, g_y + 24, z1 - 2, z1, true, false)
	_wall_window(st, cx, u_y + 11, u_y + 23, z1 + 3, z1 + 4, true, false)

	# Straight 17-wide stair along north wall (g_y=5 -> u_y=45!)
	var sl := _build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 38, st.origin.z + z0 + 3, STAIR_WIDTH, 1,
			st.origin.x + x0 + 2, st.origin.x + x1 - 2, st.origin.z + z0 + 2, st.origin.z + z1 - 2,
			&"ground", &"upper", STAIR_GOING, true, true)
	st.anchors[&"stair"] = sl

	# Ground butcher hall: butcher_gantry (west), meat display counter (east), stone flag floor
	st.place_op(&"butcher_gantry", Vector3i(40, g_y, 54), {facing = Vector3i(0, 0, 1)})
	_counter(st, 86, g_y, 50, 18, 14, 12)
	st.fill_box_g(Vector3i(90, g_y + 12, 54), Vector3i(98, g_y + 14, 60), &"meat", 1)
	_wall_shelf(st, 88, g_y, z0 + 3, 20, 22, [&"meat", &"pot", &"herb"])
	_ceiling_lantern(st, cx, u_y - 3, 56, g_y)

	# Upper master butcher's bedchamber & curing hearth
	_interior_hearth(st, x0 + 2, u_y, 54, Vector3i(1, 0, 0), 34, 5)
	_pallet_bed(st, 90, u_y, 52, true, false)
	st.kit.table(st.wp(56, u_y, 54), 16, 10, 12)

	st.door_world_pos = st.wp(cx, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"shambles_floor", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 3, st.origin.z + z0 + 3, x1 - x0 - 6, z1 - z0 - 6), rooms = [&"stall_bay", &"shopfront", &"smoke_room"]},
		{id = &"upper", name = &"butcher_loft", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, x1 - x0 - 4, (z1 + 4) - z0 - 4), rooms = [&"bedchamber"]},
	]
	st.add_slot(&"work", &"shambles_gantry", st.wp(40, g_y, 66), &"ground", &"stall_bay", Vector3i(0, 0, -1), &"butcher_gantry")
	st.add_slot(&"shop", &"shambles_counter", st.wp(78, g_y, 56), &"ground", &"shopfront", Vector3i(1, 0, 0))
	st.add_slot(&"sleep", &"shambles_bed", st.wp(82, u_y, 58), &"upper", &"bedchamber", Vector3i(1, 0, 0))
	st.cutaway_y = 38


# ===================================================================== 6. TANNERY (Craft)

static func _build_tannery(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var tim_g: StringName = st.mats.timber
	var x0 := 14
	var x1 := 102
	var z0 := 16
	var z1 := 82
	var g_y := 5
	var u_y := 45
	var u_top := 83
	var cx := (x0 + x1) / 2

	st.paint_path(12, z1 + 1, 148, st.lot.z - 2, st.mats.path)
	st.paint_path(103, 20, 148, 92, st.mats.cobble)

	var apex := _build_two_storey_shell(st, x0, x1, z0, z1, g_y, u_y, u_top, true, 0, st.mats.roof, st.mats.plaster, true)
	_exterior_chimney(st, x0 - 2, 48, apex + 5)

	# South workshop doorway + east side door leading directly into walled tan-pit yard!
	_carve_arch_door(st, cx, g_y, z1 - 2, z1, 7, 34, st_g)
	_build_entry_steps(st, cx, z1, 9, g_y, st_g)
	_carve_east_door(st, 66, g_y, x1 - 2, x1, 6, 34, tim_g)
	_build_side_steps_east(st, x1, 66, 7, g_y, st_g)
	_wall_window(st, cx - 22, g_y + 13, g_y + 24, z1 - 2, z1, true, false)
	_wall_window(st, cx + 22, g_y + 13, g_y + 24, z1 - 2, z1, true, false)
	# Upper louvered ventilation drying slats along south upper wall
	for lx in range(x0 + 14, x1 - 13, 14):
		_wall_window(st, lx, u_y + 11, u_y + 23, z1 - 1, z1, true, false, false, true)

	# East walled open-air tan-pit yard (x=103..148, z=20..92) with low perimeter stone wall & tanning_vat_row!
	st.fill_stone_box(Vector3i(103, -2, 20), Vector3i(148, 12, 22), st_g)
	st.fill_stone_box(Vector3i(146, -2, 20), Vector3i(148, 12, 92), st_g)
	st.fill_stone_box(Vector3i(132, -2, 90), Vector3i(148, 12, 92), st_g)
	st.place_op(&"tanning_vat_row", Vector3i(126, 0, 44), {facing = Vector3i(0, 0, 1)})
	# Stacked oak-bark fuel & curing barrels in south-east yard
	st.kit.barrel(st.wp(140, 0, 82), 3, 8)
	st.kit.barrel(st.wp(132, 0, 82), 3, 8)

	# Straight 17-wide stair along north wall (g_y=5 -> u_y=45!)
	var sl := _build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 34, st.origin.z + z0 + 3, STAIR_WIDTH, 1,
			st.origin.x + x0 + 2, st.origin.x + x1 - 2, st.origin.z + z0 + 2, st.origin.z + z1 - 2,
			&"ground", &"upper", STAIR_GOING, true, true)
	st.anchors[&"stair"] = sl

	# Ground leather workshop & upper drying loft
	_counter(st, 22, g_y, 50, 16, 14, 12)
	st.fill_box_g(Vector3i(25, g_y + 12, 53), Vector3i(34, g_y + 14, 60), &"clay", 0)
	_wall_shelf(st, 78, g_y, z0 + 3, 18, 22, [&"clay", &"fur", &"pot"])
	_ceiling_lantern(st, cx, u_y - 3, 56, g_y)
	_pallet_bed(st, 22, u_y, 54, true, false)
	st.kit.table(st.wp(64, u_y, 54), 16, 10, 12)

	st.door_world_pos = st.wp(cx, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"tannery_shop", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 3, st.origin.z + z0 + 3, x1 - x0 - 6, z1 - z0 - 6), rooms = [&"shopfront"]},
		{id = &"yard", name = &"tan_yard", y = st.origin.y, rect = Rect2i(st.origin.x + 105, st.origin.z + 24, 40, 64), rooms = [&"tan_yard"]},
		{id = &"upper", name = &"drying_loft", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, x1 - x0 - 4, z1 - z0 - 4), rooms = [&"bedchamber"]},
	]
	st.add_slot(&"work", &"tannery_pits", st.wp(126, 0, 62), &"yard", &"tan_yard", Vector3i(0, 0, -1), &"tanning_vat_row")
	st.add_slot(&"shop", &"tannery_counter", st.wp(44, g_y, 58), &"ground", &"shopfront", Vector3i(-1, 0, 0))
	st.add_slot(&"sleep", &"tannery_loft_bed", st.wp(44, u_y, 60), &"upper", &"bedchamber", Vector3i(-1, 0, 0))
	st.cutaway_y = 38


# ===================================================================== 7. DYEWORKS (Craft)

static func _build_dyeworks(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var tim_g: StringName = st.mats.timber
	var x0 := 14
	var x1 := 102
	var z0 := 16
	var z1 := 82
	var g_y := 5
	var u_y := 45
	var u_top := 83
	var cx := (x0 + x1) / 2

	st.paint_path(12, z1 + 1, 148, st.lot.z - 2, st.mats.cobble)
	st.paint_path(103, 18, 148, 102, st.mats.cobble)

	var apex := _build_two_storey_shell(st, x0, x1, z0, z1, g_y, u_y, u_top, true, 2, st.mats.roof, st.mats.plaster, true)
	# Ridge steam-vent cupola on dyehouse roof!
	if not bool(st.prof.is_underground):
		var mz := (z0 + z1) / 2
		for lx in range(cx - 12, cx + 13):
			var post := posmod(lx - (cx - 12), 6) <= 1
			for y in range(apex - 5, apex + 5):
				if post:
					st.put_g(lx, y, mz - 3, tim_g, 0)
					st.put_g(lx, y, mz + 3, tim_g, 0)
				if y == apex + 4:
					st.fill_box_g(Vector3i(lx, y, mz - 4), Vector3i(lx, y, mz + 4), st.mats.roof, 0)
	_exterior_chimney(st, x0 - 2, 48, apex + 6)

	# Doorway + east yard access + vibrant dyed bolt awning over front!
	_carve_arch_door(st, cx, g_y, z1 - 2, z1, 7, 34, st_g)
	_build_entry_steps(st, cx, z1, 9, g_y, st_g)
	_carve_east_door(st, 66, g_y, x1 - 2, x1, 6, 34, tim_g)
	_build_side_steps_east(st, x1, 66, 7, g_y, st_g)
	_striped_awning(st, x0 + 4, cx - 10, z1, g_y + 36, 6, &"dpaint", &"rug")
	_wall_window(st, cx - 22, g_y + 12, g_y + 24, z1 - 2, z1, true, false)
	_wall_window(st, cx + 22, g_y + 12, g_y + 24, z1 - 2, z1, true, false)
	_wall_window(st, cx, u_y + 11, u_y + 23, z1 + 1, z1 + 2, true, true)

	# East sun-drenched dye drying courtyard with TWO bold dye_drying_frame ops!
	st.place_op(&"dye_drying_frame", Vector3i(126, 0, 34), {facing = Vector3i(0, 0, 1), half_w = 11, height = 28, seed = int(st.plan.seed) + 1})
	st.place_op(&"dye_drying_frame", Vector3i(126, 0, 78), {facing = Vector3i(0, 0, 1), half_w = 11, height = 26, seed = int(st.plan.seed) + 2})
	# Colored dye runoff channel along south-east yard edge (flush y=-1 -> zero trip obstacle!)
	st.fill_box_g(Vector3i(110, -1, 102), Vector3i(144, -1, 104), &"dpaint", 0)

	# Straight 17-wide stair along north wall (g_y=5 -> u_y=45!)
	var sl := _build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 34, st.origin.z + z0 + 3, STAIR_WIDTH, 1,
			st.origin.x + x0 + 2, st.origin.x + x1 - 2, st.origin.z + z0 + 2, st.origin.z + z1 - 2,
			&"ground", &"upper", STAIR_GOING, true, true)
	st.anchors[&"stair"] = sl

	# Ground pigment & dye-vat workshop + upper cloth loft
	_counter(st, 22, g_y, 50, 16, 14, 12)
	st.fill_box_g(Vector3i(24, g_y + 12, 53), Vector3i(35, g_y + 14, 61), &"rug", 1)
	_wall_shelf(st, 78, g_y, z0 + 3, 18, 22, [&"potion", &"rug", &"quilt", &"pot"])
	_ceiling_lantern(st, cx, u_y - 3, 56, g_y)
	_pallet_bed(st, 22, u_y, 54, true, false)
	_floor_rug(st, 48, u_y, 50, 32, 20, 0)

	st.door_world_pos = st.wp(cx, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"dyehouse", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 3, st.origin.z + z0 + 3, x1 - x0 - 6, z1 - z0 - 6), rooms = [&"shopfront"]},
		{id = &"yard", name = &"dye_yard", y = st.origin.y, rect = Rect2i(st.origin.x + 106, st.origin.z + 20, 40, 78), rooms = [&"dye_yard"]},
		{id = &"upper", name = &"cloth_loft", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, x1 - x0 - 4, (z1 + 2) - z0 - 4), rooms = [&"bedchamber"]},
	]
	st.add_slot(&"work", &"dyeworks_tenter_yard", st.wp(126, 0, 56), &"yard", &"dye_yard", Vector3i(0, 0, -1), &"dye_drying_frame")
	st.add_slot(&"shop", &"dyeworks_counter", st.wp(44, g_y, 58), &"ground", &"shopfront", Vector3i(-1, 0, 0))
	st.add_slot(&"sleep", &"dyeworks_loft_bed", st.wp(44, u_y, 60), &"upper", &"bedchamber", Vector3i(-1, 0, 0))
	st.cutaway_y = 38


# ===================================================================== 8. WEAVER (Craft)

static func _build_weaver(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var tim_g: StringName = st.mats.timber
	var x0 := 18
	var x1 := 116
	var z0 := 16
	var z1 := 80
	var g_y := 5
	var u_y := 45
	var u_top := 83
	var cx := (x0 + x1) / 2

	st.paint_path(12, z1 + 1, st.lot.x - 12, st.lot.z - 2, st.mats.path)
	var apex := _build_two_storey_shell(st, x0, x1, z0, z1, g_y, u_y, u_top, false, 3, st.mats.roof, st.mats.plaster, true)
	_exterior_chimney(st, x0 - 2, 46, apex + 5)

	# Signature medieval WEAVER'S CONTINUOUS UPPER RIBBON WINDOWS flooding the loom loft with daylight!
	var uz1 := z1 + 3
	for wx in range(x0 + 12, x1 - 11, 10):
		_wall_window(st, wx, u_y + 10, u_y + 26, uz1 - 1, uz1, true, false)

	_carve_arch_door(st, cx, g_y, z1 - 2, z1, 7, 34, st_g)
	_build_entry_steps(st, cx, z1, 9, g_y, st_g)
	_wall_window(st, cx - 26, g_y + 12, g_y + 24, z1 - 2, z1, true, false)
	_wall_window(st, cx + 26, g_y + 12, g_y + 24, z1 - 2, z1, true, false)
	st.place_m8_op(&"merchant_sign", Vector3i(cx - 36, 0, z1 + 12), {facing = Vector3i(0, 0, 1)})

	# Front-east exterior wooden tenter stretching frame holding fresh woven cloth (x=92..114, z=96..98)!
	st.fill_timber_box(Vector3i(92, -1, 96), Vector3i(93, 20, 97), true, tim_g)
	st.fill_timber_box(Vector3i(113, -1, 96), Vector3i(114, 20, 97), true, tim_g)
	st.fill_timber_box(Vector3i(92, 19, 96), Vector3i(114, 20, 97), false, tim_g)
	st.fill_timber_box(Vector3i(92, 6, 96), Vector3i(114, 7, 97), false, tim_g)
	st.fill_box_g(Vector3i(94, 8, 96), Vector3i(112, 18, 97), &"quilt", 0)

	# Straight 17-wide stair along north wall (g_y=5 -> u_y=45!)
	var sl := _build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 38, st.origin.z + z0 + 3, STAIR_WIDTH, 1,
			st.origin.x + x0 + 2, st.origin.x + x1 - 2, st.origin.z + z0 + 2, st.origin.z + z1 - 2,
			&"ground", &"upper", STAIR_GOING, true, true)
	st.anchors[&"stair"] = sl

	# Ground loom hall: jacquard_loom (west), drapery counter & bolt shelves (east)
	st.place_op(&"jacquard_loom", Vector3i(42 if int(st.plan.get("rooms", 0)) >= 1 else 40, g_y, 50),      # the way to the stair goes behind it
			 {facing = Vector3i(0, 0, 1)})
	_counter(st, 88, g_y, 50, 18, 14, 12)
	st.fill_box_g(Vector3i(91, g_y + 12, 53), Vector3i(102, g_y + 15, 60), &"linen", 0)
	_wall_shelf(st, 88, g_y, z0 + 3, 20, 22, [&"rug", &"quilt", &"linen"])
	_ceiling_lantern(st, cx, u_y - 3, 56, g_y)

	# Upper sunlit loom gallery & bedchamber
	_pallet_bed(st, 90, u_y, 54, true, false)
	_floor_rug(st, 30, u_y, 50, 44, 22, 1)
	st.kit.table(st.wp(42, u_y, 54), 18, 10, 12)

	st.door_world_pos = st.wp(cx, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"loom_room", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 3, st.origin.z + z0 + 3, x1 - x0 - 6, z1 - z0 - 6), rooms = [&"loom_room", &"shopfront"]},
		{id = &"upper", name = &"weaver_gallery", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, x1 - x0 - 4, uz1 - z0 - 4), rooms = [&"bedchamber"]},
	]
	st.add_slot(&"work", &"weaver_broadloom", st.wp(40, g_y, 68), &"ground", &"loom_room", Vector3i(0, 0, -1), &"jacquard_loom")
	st.add_slot(&"shop", &"weaver_drapery", st.wp(80, g_y, 58), &"ground", &"shopfront", Vector3i(1, 0, 0))
	st.add_slot(&"sleep", &"weaver_bed", st.wp(80, u_y, 60), &"upper", &"bedchamber", Vector3i(1, 0, 0))
	st.cutaway_y = 38


# ===================================================================== 9. POTTERY (Craft)

static func _build_pottery(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var tim_g: StringName = st.mats.timber
	var pl_g: StringName = st.mats.plaster
	var fl_g: StringName = st.mats.floor
	var roof_g: StringName = &"tile" if (not bool(st.prof.is_underground) and st.pal.groups.has(&"tile")) else st.mats.roof
	var x0 := 14
	var x1 := 84
	var z0 := 18
	var z1 := 86
	var g_y := 4
	var plate_y := 44  # clear headroom = 40 >= 32!
	var cx := (x0 + x1) / 2

	st.paint_path(12, z1 + 1, 144, st.lot.z - 2, st.mats.path)
	st.paint_path(85, 20, 144, 96, st.mats.cobble)

	# West timber-and-plaster pottery throwing workshop (x=14..84, z=18..86)
	st.fill_stone_box(Vector3i(x0, -6, z0), Vector3i(x1, g_y - 1, z1), st_g)
	st.fill_box_g(Vector3i(x0 + 3, g_y - 1, z0 + 3), Vector3i(x1 - 3, g_y - 1, z1 - 3), fl_g, -1)
	for lx in range(x0, x1 + 1):
		var post := posmod(lx - x0, 14) <= 1 or lx <= x0 + 1 or lx >= x1 - 1
		for y in range(g_y, plate_y + 1):
			var g := st_g if y < g_y + 7 else (tim_g if (post or y >= plate_y - 1) else pl_g)
			st.put_g(lx, y, z0, g, 0 if post else -1)
			st.put_g(lx, y, z0 + 1, g, 1)
			st.put_g(lx, y, z1 - 1, g, 1)
			st.put_g(lx, y, z1, g, 0 if post else -1)
	for lz in range(z0, z1 + 1):
		var post := posmod(lz - z0, 14) <= 1 or lz <= z0 + 1 or lz >= z1 - 1
		for y in range(g_y, plate_y + 1):
			var g := st_g if y < g_y + 7 else (tim_g if (post or y >= plate_y - 1) else pl_g)
			st.put_g(x0, y, lz, g, 0 if post else -1)
			st.put_g(x0 + 1, y, lz, g, 1)
			st.put_g(x1 - 1, y, lz, g, 1)
			st.put_g(x1, y, lz, g, 0 if post else -1)

	_build_pitched_roof(st, x0, x1, z0, z1, plate_y + 1, 4, 3, roof_g, pl_g, true)
	_carve_arch_door(st, cx, g_y, z1 - 1, z1, 7, 34, st_g)
	_carve_east_door(st, 68, g_y, x1 - 1, x1, 6, 34, tim_g)
	_wall_window(st, cx - 20, g_y + 13, g_y + 24, z1 - 1, z1, true, false, false, true)
	_wall_window(st, cx + 20, g_y + 13, g_y + 24, z1 - 1, z1, true, false, false, true)

	# East cobbled firing yard dominated by iconic brick beehive potter_wheel_kiln & clay pugging trough!
	st.place_op(&"potter_wheel_kiln", Vector3i(116, 0, 50), {facing = Vector3i(0, 0, 1), radius = 12, dome_h = 24, flue_h = 22})
	# Timber firewood cord & terracotta display crates along south-east yard
	st.fill_timber_box(Vector3i(126, 0, 82), Vector3i(142, 8, 90), false, &"bark")
	for px: int in [94, 102]:
		st.fill_box_g(Vector3i(px, 0, 82), Vector3i(px + 3, 5, 85), &"pot", (px / 4) % 2)

	# Interior pottery throwing workshop: display counter, wedging bench, terracotta glaze shelves
	_counter(st, 22, g_y, 30, 16, 12, 12)
	st.fill_box_g(Vector3i(25, g_y + 12, 33), Vector3i(34, g_y + 16, 38), &"pot", 0)
	_wall_shelf(st, 48, g_y, z0 + 2, 26, 24, [&"pot", &"clay", &"pot", &"potion"])
	st.kit.table(st.wp(24, g_y, 56), 14, 10, 12)
	st.fill_timber_box(Vector3i(x0, plate_y - 1, 53), Vector3i(x1, plate_y, 55), false, tim_g)
	_ceiling_lantern(st, cx, plate_y - 1, 54, g_y)

	st.door_world_pos = st.wp(cx, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"throwing_shop", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 3, st.origin.z + z0 + 3, x1 - x0 - 6, z1 - z0 - 6), rooms = [&"shopfront", &"kiln_room"]},
		{id = &"yard", name = &"kiln_yard", y = st.origin.y, rect = Rect2i(st.origin.x + 88, st.origin.z + 24, 54, 70), rooms = [&"kiln_room"]},
	]
	st.add_slot(&"work", &"pottery_kiln_wheel", st.wp(116, 0, 78), &"yard", &"kiln_room", Vector3i(0, 0, -1), &"potter_wheel_kiln")
	st.add_slot(&"shop", &"pottery_shop_counter", st.wp(cx, g_y, 54), &"ground", &"shopfront", Vector3i(-1, 0, 0))
	st.cutaway_y = 36


# ===================================================================== 10. GLASSWORKS (Craft)

static func _build_glassworks(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var brk_g: StringName = &"brick" if st.pal.groups.has(&"brick") else st.mats.hearth_stone
	var roof_g: StringName = &"slate" if (not bool(st.prof.is_underground) and st.pal.groups.has(&"slate")) else st.mats.roof
	var x0 := 16
	var x1 := 136
	var z0 := 16
	var z1 := 92
	var g_y := 4
	var wall_top := 46  # clear headroom = 42 >= 32!
	var door_cx := 94
	var cone_x := 52
	var cone_z := 50

	st.paint_path(door_cx - 12, z1 + 1, door_cx + 12, st.lot.z - 2, st.mats.cobble)

	# Heavy fire-proof brick & ashlar glasshouse hall (x=16..136, z=16..92)
	st.fill_stone_box(Vector3i(x0, -6, z0), Vector3i(x1, g_y - 1, z1), st_g)
	st.fill_box_g(Vector3i(x0 + 3, g_y - 1, z0 + 3), Vector3i(x1 - 3, g_y - 1, z1 - 3), &"dflag", -1)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x1, wall_top, z0 + 2), brk_g)
	st.fill_stone_box(Vector3i(x0, g_y, z1 - 2), Vector3i(x1, wall_top, z1), brk_g)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x0 + 2, wall_top, z1), brk_g)
	st.fill_stone_box(Vector3i(x1 - 2, g_y, z0), Vector3i(x1, wall_top, z1), brk_g)
	# Dressed ashlar corner quoins
	for qx: int in [x0, x1 - 3]:
		for qz: int in [z0, z1 - 3]:
			st.fill_stone_box(Vector3i(qx, g_y, qz), Vector3i(qx + 3, wall_top, qz + 3), st_g)

	# Pitched slate glasshouse roof pierced dramatically by the towering tapering BRICK GLASS-CONE CHIMNEY!
	_build_pitched_roof(st, x0, x1, z0, z1, wall_top + 1, 4, 3, roof_g, brk_g, true)
	# Roaring glass_glory_hole furnace inside west bay (x=52, z=50) rising cleanly up into roof cone!
	var cone_top := 124 if not bool(st.prof.is_underground) else wall_top + 10
	st.place_op(&"glass_glory_hole", Vector3i(cone_x, g_y, cone_z), {facing = Vector3i(0, 0, 1), radius = 10, flue_top = 44})
	# Towering conical brick glasshouse stack rising from roof collar (y=46) all the way up to cone_top!
	if not bool(st.prof.is_underground):
		for y in range(wall_top - 2, cone_top + 1):
			var t := clampf(float(y - (wall_top - 2)) / float(maxi(1, cone_top - (wall_top - 2))), 0.0, 1.0)
			var r_out := lerpf(15.0, 5.2, t)
			var r_in := maxf(2.4, r_out - 3.0)
			var ri := ceili(r_out)
			for dz in range(-ri, ri + 1):
				for dx in range(-ri, ri + 1):
					var d := Vector2(float(dx), float(dz)).length()
					if d <= r_out and d >= r_in:
						var hoop := posmod(y, 16) == 0 and d >= r_out - 1.1
						st.put_g(cone_x + dx, y, cone_z + dz, &"iron" if hoop else brk_g, 0 if hoop else -1)
		# Molded brick crown collar at chimney summit
		for dz in range(-6, 7):
			for dx in range(-6, 7):
				var d := Vector2(float(dx), float(dz)).length()
				if d <= 6.2 and d >= 2.8:
					st.put_g(cone_x + dx, cone_top + 1, cone_z + dz, st_g, 0)
					st.put_g(cone_x + dx, cone_top + 2, cone_z + dz, st_g, 0)

	# South grand arched portal (cx=94) + stained-glass showcase windows!
	_carve_arch_door(st, door_cx, g_y, z1 - 2, z1, 8, 34, st_g)
	_wall_window(st, 36, g_y + 14, g_y + 28, z1 - 2, z1, true, true)
	_wall_window(st, 62, g_y + 14, g_y + 28, z1 - 2, z1, true, true)
	_wall_window(st, 120, g_y + 14, g_y + 28, z1 - 2, z1, true, true)
	_wall_torch(st, door_cx - 12, 34, z1 + 1, 1)
	_wall_torch(st, door_cx + 12, 34, z1 + 1, 1)
	# Outdoor stacked cordwood fuel pile west of entrance
	st.fill_timber_box(Vector3i(22, 0, z1 + 4), Vector3i(46, 9, z1 + 12), false, &"bark")

	# Interior glassware display counter & blown-glass shelves along east bay
	_counter(st, 112, g_y, 50, 16, 18, 12)
	st.fill_box_g(Vector3i(115, g_y + 12, 54), Vector3i(124, g_y + 15, 64), &"stained", 1)
	_wall_shelf(st, 96, g_y, z0 + 3, 28, 24, [&"stained", &"potion", &"glass", &"pane"])
	st.fill_timber_box(Vector3i(door_cx - 2, wall_top - 1, z0), Vector3i(door_cx + 2, wall_top, z1), false, st.mats.timber)
	_ceiling_lantern(st, door_cx, wall_top - 1, 56, g_y)

	st.door_world_pos = st.wp(door_cx, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"furnace_hall", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 3, st.origin.z + z0 + 3, x1 - x0 - 6, z1 - z0 - 6), rooms = [&"furnace_room", &"shopfront"]},
	]
	st.add_slot(&"work", &"glassworks_glory_hole", st.wp(cone_x, g_y, cone_z + 22), &"ground", &"furnace_room", Vector3i(0, 0, -1), &"glass_glory_hole")
	st.add_slot(&"shop", &"glassworks_display", st.wp(door_cx, g_y, 60), &"ground", &"shopfront", Vector3i(1, 0, 0))
	st.cutaway_y = 38


# ===================================================================== 11. COOPERAGE (Craft)

static func _build_cooperage(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var tim_g: StringName = st.mats.timber
	var roof_g: StringName = st.mats.roof
	var x0 := 14
	var x1 := 102
	var z0 := 16
	var z1 := 82
	var g_y := 5
	var u_y := 45
	var u_top := 83
	var cx := (x0 + x1) / 2

	st.paint_path(12, z1 + 1, 148, st.lot.z - 2, st.mats.path)
	st.paint_path(103, 22, 148, 92, st.mats.cobble)

	var apex := _build_two_storey_shell(st, x0, x1, z0, z1, g_y, u_y, u_top, false, 2, roof_g, st.mats.plaster, true)
	_exterior_chimney(st, x0 - 2, 48, apex + 5)

	# East open timber lean-to roof sheltering the cask yard (x=103..146, z=24..82, clear >= 34 vox!)
	st.fill_timber_box(Vector3i(144, -1, 24), Vector3i(146, 36, 26), true, tim_g)
	st.fill_timber_box(Vector3i(144, -1, 52), Vector3i(146, 36, 54), true, tim_g)
	st.fill_timber_box(Vector3i(144, -1, 80), Vector3i(146, 36, 82), true, tim_g)
	st.fill_timber_box(Vector3i(144, 35, 24), Vector3i(146, 36, 82), false, tim_g)
	if not bool(st.prof.is_underground):
		for lx in range(103, 148):
			var t := float(lx - 103) / 44.0
			var ry := roundi(lerpf(48.0, 36.0, t))
			for lz in range(23, 84):
				st.put_g(lx, ry, lz, roof_g, lx % 2)
				st.put_g(lx, ry - 1, lz, tim_g, 1)

	# Doorways & windows
	_carve_arch_door(st, cx, g_y, z1 - 2, z1, 7, 34, st_g)
	_build_entry_steps(st, cx, z1, 9, g_y, st_g)
	_carve_east_door(st, 66, g_y, x1 - 2, x1, 6, 34, tim_g)
	_build_side_steps_east(st, x1, 66, 7, g_y, st_g)
	_wall_window(st, cx - 22, g_y + 12, g_y + 24, z1 - 2, z1, true, false)
	_wall_window(st, cx + 22, g_y + 12, g_y + 24, z1 - 2, z1, true, false)
	_wall_window(st, cx, u_y + 11, u_y + 23, z1 + 1, z1 + 2, true, false)

	# East covered cask yard featuring cooper_cask_rack & finished barrel stacks!
	st.place_op(&"cooper_cask_rack", Vector3i(124, 0, 44), {facing = Vector3i(0, 0, 1)})
	st.kit.barrel(st.wp(134, 0, 86), 3, 8)
	st.kit.barrel(st.wp(126, 0, 86), 3, 8)
	st.kit.barrel(st.wp(118, 0, 86), 3, 8)

	# Straight 17-wide stair along north wall (g_y=5 -> u_y=45!)
	var sl := _build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 34, st.origin.z + z0 + 3, STAIR_WIDTH, 1,
			st.origin.x + x0 + 2, st.origin.x + x1 - 2, st.origin.z + z0 + 2, st.origin.z + z1 - 2,
			&"ground", &"upper", STAIR_GOING, true, true)
	st.anchors[&"stair"] = sl

	# Ground cooper bench + upper stave loft & quarters
	_counter(st, 22, g_y, 50, 16, 14, 12)
	_wall_shelf(st, 78, g_y, z0 + 3, 18, 22, [&"iron", &"plank", &"ale"])
	_ceiling_lantern(st, cx, u_y - 3, 56, g_y)
	_pallet_bed(st, 22, u_y, 54, true, false)
	st.kit.table(st.wp(64, u_y, 54), 16, 10, 12)

	st.door_world_pos = st.wp(cx, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"cooper_shop", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 3, st.origin.z + z0 + 3, x1 - x0 - 6, z1 - z0 - 6), rooms = [&"workshop_floor", &"shopfront"]},
		{id = &"yard", name = &"cask_yard", y = st.origin.y, rect = Rect2i(st.origin.x + 105, st.origin.z + 26, 38, 56), rooms = [&"workshop_floor"]},
		{id = &"upper", name = &"stave_loft", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, x1 - x0 - 4, (z1 + 2) - z0 - 4), rooms = [&"bedchamber"]},
	]
	st.add_slot(&"work", &"cooper_cask_station", st.wp(124, 0, 62), &"yard", &"workshop_floor", Vector3i(0, 0, -1), &"cooper_cask_rack")
	st.add_slot(&"shop", &"cooper_counter", st.wp(44, g_y, 58), &"ground", &"shopfront", Vector3i(-1, 0, 0))
	st.add_slot(&"sleep", &"cooper_loft_bed", st.wp(44, u_y, 60), &"upper", &"bedchamber", Vector3i(-1, 0, 0))
	st.cutaway_y = 38


# ===================================================================== 12. GOLDSMITH (Craft)

static func _build_goldsmith(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var roof_g: StringName = &"slate" if (not bool(st.prof.is_underground) and st.pal.groups.has(&"slate")) else st.mats.roof
	var pl_g: StringName = &"whitewash" if (not bool(st.prof.is_underground) and st.pal.groups.has(&"whitewash")) else st.mats.plaster
	var x0 := 18
	var x1 := 114
	var z0 := 16
	var z1 := 82
	var g_y := 5
	var u_y := 45
	var u_top := 83
	var cx := (x0 + x1) / 2

	st.paint_path(12, z1 + 1, st.lot.x - 12, st.lot.z - 2, st.mats.cobble)
	var apex := _build_two_storey_shell(st, x0, x1, z0, z1, g_y, u_y, u_top, true, 2, roof_g, pl_g, true)
	# Twin prestigious stone crucible chimneys!
	_exterior_chimney(st, x0 - 2, 48, apex + 5)
	_exterior_chimney(st, x1 + 2, 48, apex + 5)

	# Gilded cornice frieze band & iron-barred security shop windows!
	st.fill_box_g(Vector3i(x0, u_y - 3, z1 + 1), Vector3i(x1, u_y - 2, z1 + 2), &"gold", 1)
	_carve_arch_door(st, cx, g_y, z1 - 2, z1, 7, 34, st_g)
	_build_entry_steps(st, cx, z1, 9, g_y, st_g)
	_wall_window(st, cx - 26, g_y + 13, g_y + 25, z1 - 2, z1, true, true, true, true)
	_wall_window(st, cx + 26, g_y + 13, g_y + 25, z1 - 2, z1, true, true, true, true)
	_wall_window(st, cx - 22, u_y + 11, u_y + 23, z1 + 1, z1 + 2, true, true)
	_wall_window(st, cx + 22, u_y + 11, u_y + 23, z1 + 1, z1 + 2, true, true)
	st.place_m8_op(&"merchant_sign", Vector3i(cx + 34, 0, z1 + 12), {facing = Vector3i(0, 0, 1), seed = 0})

	# Straight 17-wide stair along north wall (g_y=5 -> u_y=45!)
	var sl := _build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 38, st.origin.z + z0 + 3, STAIR_WIDTH, 1,
			st.origin.x + x0 + 2, st.origin.x + x1 - 2, st.origin.z + z0 + 2, st.origin.z + z1 - 2,
			&"ground", &"upper", STAIR_GOING, true, true)
	st.anchors[&"stair"] = sl

	# Ground jeweller's showroom & fortified goldsmith_vault (west) + gilded display counter (east)
	st.place_op(&"goldsmith_vault", Vector3i(38, g_y, 56 if int(st.plan.get("rooms", 0)) >= 1 else 54), {facing = Vector3i(0, 0, 1)})
	_counter(st, 88, g_y, 50, 18, 16, 12)
	st.fill_box_g(Vector3i(91, g_y + 12, 54), Vector3i(102, g_y + 14, 62), &"gold", 1)
	_wall_shelf(st, 88, g_y, z0 + 3, 20, 22, [&"gold", &"brass", &"stained"])
	_floor_rug(st, 52, g_y, 48, 30, 24, 0)
	_ceiling_lantern(st, cx, u_y - 3, 58, g_y)

	# Upper wealthy master goldsmith's solar & four-poster bedchamber
	_interior_hearth(st, x0 + 2, u_y, 54, Vector3i(1, 0, 0), 34, 5)
	_pallet_bed(st, 88, u_y, 52, true, true)
	_floor_rug(st, 36, u_y, 50, 38, 22, 1)
	st.kit.table(st.wp(48, u_y, 56), 16, 10, 12)

	st.door_world_pos = st.wp(cx, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"goldsmith_hall", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 3, st.origin.z + z0 + 3, x1 - x0 - 6, z1 - z0 - 6), rooms = [&"workshop_floor", &"shopfront", &"treasury_vault"]},
		{id = &"upper", name = &"master_solar", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, x1 - x0 - 4, (z1 + 2) - z0 - 4), rooms = [&"bedchamber"]},
	]
	st.add_slot(&"vault", &"goldsmith_strongbox", st.wp(38, g_y, 68), &"ground", &"treasury_vault", Vector3i(0, 0, -1), &"goldsmith_vault")
	st.add_slot(&"shop", &"goldsmith_counter", st.wp(78, g_y, 58), &"ground", &"shopfront", Vector3i(1, 0, 0))
	st.add_slot(&"sleep", &"goldsmith_bed", st.wp(80, u_y, 60), &"upper", &"bedchamber", Vector3i(1, 0, 0))
	st.cutaway_y = 38


# ===================================================================== 13. BOWYER (Craft)

static func _build_bowyer(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var tim_g: StringName = st.mats.timber
	var x0 := 14
	var x1 := 102
	var z0 := 16
	var z1 := 82
	var g_y := 5
	var u_y := 45
	var u_top := 83
	var cx := (x0 + x1) / 2

	st.paint_path(12, z1 + 1, 146, st.lot.z - 2, st.mats.path)

	var apex := _build_two_storey_shell(st, x0, x1, z0, z1, g_y, u_y, u_top, false, 2, st.mats.roof, st.mats.plaster, true)
	_exterior_chimney(st, x0 - 2, 48, apex + 5)

	_carve_arch_door(st, cx, g_y, z1 - 2, z1, 7, 34, st_g)
	_build_entry_steps(st, cx, z1, 9, g_y, st_g)
	_carve_east_door(st, 66, g_y, x1 - 2, x1, 6, 34, tim_g)
	_build_side_steps_east(st, x1, 66, 7, g_y, st_g)
	_wall_window(st, cx - 22, g_y + 12, g_y + 24, z1 - 2, z1, true, false)
	_wall_window(st, cx + 22, g_y + 12, g_y + 24, z1 - 2, z1, true, false)
	_wall_window(st, cx, u_y + 11, u_y + 23, z1 + 1, z1 + 2, true, false)
	st.place_m8_op(&"merchant_sign", Vector3i(cx - 32, 0, z1 + 12), {facing = Vector3i(0, 0, 1)})

	# East fenced archery test range yard (x=104..148, z=18..104) with earthen timber backstop & bowyer_tiller_bench!
	st.fill_timber_box(Vector3i(108, -1, 18), Vector3i(144, 18, 22), true, tim_g)
	st.fill_box_g(Vector3i(110, 0, 23), Vector3i(142, 4, 25), st.mats.sub, 0)
	for lz in range(22, 102, 8):
		st.fill_timber_box(Vector3i(146, -1, lz), Vector3i(147, 10, lz + 1), true, tim_g)
		if lz + 8 <= 102:
			st.fill_timber_box(Vector3i(146, 5, lz), Vector3i(147, 6, lz + 8), false, tim_g)
			st.fill_timber_box(Vector3i(146, 9, lz), Vector3i(147, 10, lz + 8), false, tim_g)
	st.place_op(&"bowyer_tiller_bench", Vector3i(124, 0, 44), {facing = Vector3i(0, 0, 1)})
	# Second distant painted circular archery target butt at north end of range (x=126, z=28)!
	st.fill_timber_box(Vector3i(125, 0, 25), Vector3i(127, 16, 26), true, tim_g)
	for dy in range(-5, 6):
		for dx in range(-5, 6):
			var d := Vector2(float(dx), float(dy)).length()
			if d <= 5.2:
				st.put_g(126 + dx, 11 + dy, 26, &"straw", 0)
				var fg: StringName = &"gold" if d <= 1.3 else (&"rpaint" if d <= 2.7 else (&"whitewash" if d <= 4.0 else &"straw"))
				st.put_g(126 + dx, 11 + dy, 27, fg, 0)

	# Straight 17-wide stair along north wall (g_y=5 -> u_y=45!)
	var sl := _build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 34, st.origin.z + z0 + 3, STAIR_WIDTH, 1,
			st.origin.x + x0 + 2, st.origin.x + x1 - 2, st.origin.z + z0 + 2, st.origin.z + z1 - 2,
			&"ground", &"upper", STAIR_GOING, true, true)
	st.anchors[&"stair"] = sl

	# Ground fletching shop & upper stave curing loft
	_counter(st, 22, g_y, 50, 16, 14, 12)
	_wall_shelf(st, 78, g_y, z0 + 3, 18, 22, [&"oak", &"linen", &"rpaint"])
	_ceiling_lantern(st, cx, u_y - 3, 56, g_y)
	_pallet_bed(st, 22, u_y, 54, true, false)
	st.kit.table(st.wp(64, u_y, 54), 16, 10, 12)

	st.door_world_pos = st.wp(cx, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"bowyer_shop", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 3, st.origin.z + z0 + 3, x1 - x0 - 6, z1 - z0 - 6), rooms = [&"workshop_floor", &"shopfront"]},
		{id = &"yard", name = &"archery_butts", y = st.origin.y, rect = Rect2i(st.origin.x + 106, st.origin.z + 28, 38, 70), rooms = [&"workshop_floor"]},
		{id = &"upper", name = &"stave_loft", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, x1 - x0 - 4, (z1 + 2) - z0 - 4), rooms = [&"bedchamber"]},
	]
	st.add_slot(&"work", &"bowyer_range_shoot", st.wp(124, 0, 74), &"yard", &"workshop_floor", Vector3i(0, 0, -1), &"bowyer_tiller_bench")
	st.add_slot(&"shop", &"bowyer_counter", st.wp(44, g_y, 58), &"ground", &"shopfront", Vector3i(-1, 0, 0))
	st.add_slot(&"sleep", &"bowyer_bed", st.wp(44, u_y, 60), &"upper", &"bedchamber", Vector3i(-1, 0, 0))
	st.cutaway_y = 38


# ===================================================================== 14. QUARRY (Rural)

static func _build_quarry(st: _BuildState) -> void:
	st.fill_ground_pad()
	var rock_g: StringName = &"granite" if (not bool(st.prof.is_underground) and st.pal.groups.has(&"granite")) else st.mats.stone
	var st_g: StringName = st.mats.stone
	var tim_g: StringName = st.mats.timber
	var roof_g: StringName = st.mats.roof
	var top_g: StringName = st.mats.ground
	var door_cx := 88
	var door_z := 108

	# Wide compacted quarry cart yard floor
	st.paint_path(24, 48, 144, st.lot.z - 2, st.mats.cobble)

	# Dramatic 3-TIER STEPPED QUARRIED CLIFF FACE along North (z=10..44) & West (x=10..34)
	# Tier 1 (tallest back cliff, y=0..62, z=10..22 & x=10..20)
	st.fill_stone_box(Vector3i(10, -2, 10), Vector3i(144, 60, 22), rock_g)
	st.fill_stone_box(Vector3i(10, -2, 10), Vector3i(22, 54, 72), rock_g)
	# Tier 2 (middle cut bench, y=0..38, z=23..33 & x=23..30)
	st.fill_stone_box(Vector3i(22, -2, 23), Vector3i(142, 36, 33), st_g)
	st.fill_stone_box(Vector3i(22, -2, 33), Vector3i(32, 32, 62), st_g)
	# Tier 3 (lower cut extraction shelf, y=0..16, z=34..43)
	st.fill_stone_box(Vector3i(32, -2, 34), Vector3i(136, 15, 43), rock_g)
	# Mossy natural overburden turf lip crowning the uncut upper cliff rim!
	if not bool(st.prof.is_underground):
		st.fill_box_g(Vector3i(10, 61, 10), Vector3i(144, 62, 21), top_g, -1)
		st.fill_box_g(Vector3i(10, 55, 22), Vector3i(21, 56, 70), top_g, -1)

	# Monumental quarry_derrick_step A-frame crane hoisting a cut ashlar block in the quarry heart!
	st.place_op(&"quarry_derrick_step", Vector3i(92, 0, 58), {facing = Vector3i(0, 0, 1), mast_h = 38, jib_reach = 14})

	# South-West open-bay timber stone-mason's cutting shed (x=16..64, z=66..104, clear height >= 36!)
	var sx0 := 16
	var sx1 := 64
	var sz0 := 66
	var sz1 := 104
	var plate_y := 38
	for px: int in [sx0, sx0 + 22, sx1 - 2]:
		for pz: int in [sz0, sz1 - 2]:
			st.fill_timber_box(Vector3i(px, -1, pz), Vector3i(px + 2, plate_y, pz + 2), true, tim_g)
	st.fill_timber_box(Vector3i(sx0, plate_y - 2, sz0), Vector3i(sx1, plate_y, sz0 + 2), false, tim_g)
	st.fill_timber_box(Vector3i(sx0, plate_y - 2, sz1 - 2), Vector3i(sx1, plate_y, sz1), false, tim_g)
	st.fill_timber_box(Vector3i(sx0, plate_y - 2, sz0), Vector3i(sx0 + 2, plate_y, sz1), false, tim_g)
	st.fill_timber_box(Vector3i(sx1 - 2, plate_y - 2, sz0), Vector3i(sx1, plate_y, sz1), false, tim_g)
	# Back west wall & low mason's dressing bench inside shed
	st.fill_box_g(Vector3i(sx0, 0, sz0 + 2), Vector3i(sx0 + 1, plate_y - 2, sz1 - 2), st.mats.plank, -1)
	_build_pitched_roof(st, sx0, sx1, sz0, sz1, plate_y + 1, 3, 3, roof_g, st.mats.plank, true)
	st.fill_stone_box(Vector3i(24, 0, 74), Vector3i(40, 9, 82), st_g)
	st.kit.crate(st.wp(24, 0, 90), Vector3i(9, 8, 9))

	# East neat stacks of freshly quarried dressed ashlar blocks + stone rubble spoil heap!
	st.fill_stone_box(Vector3i(118, 0, 62), Vector3i(136, 9, 76), st_g)
	st.fill_stone_box(Vector3i(120, 10, 64), Vector3i(132, 16, 72), st_g)
	for dy in range(0, 10):
		var rad := 9.0 - float(dy) * 0.75
		var ri := ceili(rad)
		for dz in range(-ri, ri + 1):
			for dx in range(-ri, ri + 1):
				if Vector2(float(dx), float(dz)).length() <= rad:
					st.put_g(132 + dx, dy, 96 + dz, &"cobble", (dx + dy + dz) % 2)

	# Low timber entry gate posts framing south cart entrance (cx=88, z=108 -> clear width 22!)
	st.fill_timber_box(Vector3i(door_cx - 12, -1, door_z - 1), Vector3i(door_cx - 10, 16, door_z + 1), true, tim_g)
	st.fill_timber_box(Vector3i(door_cx + 10, -1, door_z - 1), Vector3i(door_cx + 12, 16, door_z + 1), true, tim_g)
	st.put_g(door_cx - 11, 17, door_z, &"ember", 0)
	st.put_g(door_cx + 11, 17, door_z, &"ember", 0)
	st.add_light(Vector3(st.wp(door_cx, 18, door_z)), &"FIRE", 1.5, 6.5)

	st.door_world_pos = st.wp(door_cx, 0, door_z)
	st.floors = [
		{id = &"ground", name = &"quarry_yard", y = st.origin.y, rect = Rect2i(st.origin.x + 22, st.origin.z + 52, 112, 54), rooms = [&"yard", &"workshop_floor"]},
	]
	st.add_slot(&"work", &"quarry_derrick_post", st.wp(92, 0, 86), &"ground", &"yard", Vector3i(0, 0, -1), &"quarry_derrick_step")
	st.add_slot(&"work", &"quarry_mason_shed", st.wp(48, 0, 86), &"ground", &"workshop_floor", Vector3i(-1, 0, 0))
	st.add_slot(&"shop", &"quarry_tally", st.wp(110, 0, 86), &"ground", &"yard", Vector3i(1, 0, 0))
	st.cutaway_y = 36


# ===================================================================== 15. DOVECOTE (Rural)

static func _build_dovecote(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var roof_g: StringName = &"tile" if (not bool(st.prof.is_underground) and st.pal.groups.has(&"tile")) else st.mats.roof
	var tim_g: StringName = st.mats.timber
	var cx := 58
	var cz := 54
	var g_y := 4
	var rot_top := 44  # clear headroom = 40 >= 32!
	var r_out := 26.0
	var r_in := 21.0

	st.paint_path(cx - 10, cz + 24, cx + 10, st.lot.z - 2, st.mats.path)

	# Grounded circular Norman manor dovecote rotunda (outer r=26, inner walkable r=21 -> 42-vox dia chamber!)
	for y in range(-6, rot_top + 1):
		var is_ring := (y == 22) or (y == rot_top)
		var ro := r_out + (1.4 if is_ring else 0.0)
		var ri := ceili(ro)
		for dz in range(-ri, ri + 1):
			for dx in range(-ri, ri + 1):
				var d := Vector2(float(dx), float(dz)).length()
				if d > ro:
					continue
				if y < g_y:
					st.put_g(cx + dx, y, cz + dz, st.mats.cobble if (y == g_y - 1 and d < r_in) else st_g, -1)
				elif d >= r_in:
					# Recessed dark stone pigeonhole nesting rings lining the upper interior wall!
					var ang_i := posmod(roundi(atan2(float(dz), float(dx)) * 16.0 / PI), 32)
					var niche := d <= r_in + 1.4 and y >= 14 and y <= rot_top - 4 and posmod(y, 4) == 1 and posmod(ang_i, 2) == 0
					if niche:
						st.put_g(cx + dx, y, cz + dz, &"dark", 0)
					else:
						var p := st.wp(cx + dx, y, cz + dz)
						st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, st_g) if st.pal.groups.has(&"mortar") else st.pal.pick(st_g, p.x, p.y, p.z))

	# Moulded stone transitional vault deck (y = rot_top + 1 .. rot_top + 3) + stepped roof eaves apron
	for dy in range(1, 4):
		var ro := r_out + 1.5 - float(dy) * 1.6
		var ri := ceili(ro)
		for dz in range(-ri, ri + 1):
			for dx in range(-ri, ri + 1):
				var d := Vector2(float(dx), float(dz)).length()
				if d <= ro:
					st.put_g(cx + dx, rot_top + dy, cz + dz, roof_g if (dy >= 2 and d >= 18.0 and not bool(st.prof.is_underground)) else st_g, dy % 2)

	# Crowning cylindrical pigeonhole drum, steep conical roof & louvered flight cupola via M12CraftCivicOps!
	if not bool(st.prof.is_underground):
		st.place_op(&"dovecote_pigeonhole_drum", Vector3i(cx, rot_top + 3, cz), {
			facing = Vector3i(0, 0, 1),
			radius = 18,
			drum_h = 26,
			standalone = false,
		})
	else:
		st.place_op(&"dovecote_pigeonhole_drum", Vector3i(cx, rot_top + 3, cz), {
			facing = Vector3i(0, 0, 1),
			radius = 14,
			drum_h = 18,
			standalone = false,
		})

	# Grand arched south doorway carved cleanly through cylindrical wall (z = 74..81, half_w = 8, clear_h = 34!)
	var door_z := cz + 26
	st.clear_box(Vector3i(cx - 8, g_y, cz + 19), Vector3i(cx + 8, g_y + 34, door_z + 2))
	st.fill_stone_box(Vector3i(cx - 10, g_y, door_z - 2), Vector3i(cx - 9, g_y + 36, door_z + 1), st_g)
	st.fill_stone_box(Vector3i(cx + 9, g_y, door_z - 2), Vector3i(cx + 10, g_y + 36, door_z + 1), st_g)
	st.fill_stone_box(Vector3i(cx - 10, g_y + 35, door_z - 2), Vector3i(cx + 10, g_y + 38, door_z + 1), st_g)
	_wall_torch(st, cx - 10, 30, door_z + 1, 1)
	_wall_torch(st, cx + 10, 30, door_z + 1, 1)

	# Interior rotating oak potence ladder pillar (offset north to cz - 7 = 47 so walkthrough z=72..80 is 100% clear!)
	st.fill_timber_box(Vector3i(cx - 1, g_y, cz - 8), Vector3i(cx + 1, rot_top, cz - 6), true, tim_g)
	st.fill_timber_box(Vector3i(cx + 2, g_y + 12, cz - 7), Vector3i(cx + 11, g_y + 13, cz - 7), false, tim_g)
	st.fill_timber_box(Vector3i(cx + 10, g_y, cz - 8), Vector3i(cx + 11, g_y + 32, cz - 7), true, tim_g)
	# Grain feed bin & water trough outside west of entrance
	st.fill_timber_box(Vector3i(24, 0, 82), Vector3i(36, 7, 90), false, tim_g)
	st.fill_box_g(Vector3i(26, 8, 84), Vector3i(34, 8, 88), &"straw", 0)
	_ceiling_lantern(st, cx, rot_top, cz + 4, g_y)

	st.door_world_pos = st.wp(cx, g_y, door_z)
	st.floors = [
		{id = &"ground", name = &"dovecote_rotunda", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + cx - 18, st.origin.z + cz - 18, 36, 36), rooms = [&"dovecote_chamber"]},
	]
	st.add_slot(&"hall", &"dovecote_center", st.wp(cx, g_y, cz + 6), &"ground", &"dovecote_chamber", Vector3i(0, 0, -1), &"dovecote_pigeonhole_drum")
	st.add_slot(&"work", &"dovecote_potence", st.wp(cx - 10, g_y, cz - 2), &"ground", &"dovecote_chamber", Vector3i(1, 0, 0))
	st.cutaway_y = 38


# ===================================================================== 16. SALT WORKS (Rural)

static func _build_salt_works(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var tim_g: StringName = st.mats.timber
	var pl_g: StringName = st.mats.plaster
	var fl_g: StringName = st.mats.floor
	var roof_g: StringName = st.mats.roof
	var x0 := 14
	var x1 := 76
	var z0 := 18
	var z1 := 88
	var g_y := 4
	var plate_y := 44  # clear headroom = 40 >= 32!
	var cx := (x0 + x1) / 2

	st.paint_path(12, z1 + 1, 146, st.lot.z - 2, st.mats.path)
	st.paint_path(78, 18, 146, 108, st.mats.cobble)

	# West brine boiling house & salt storeroom (x=14..76, z=18..88)
	st.fill_stone_box(Vector3i(x0, -6, z0), Vector3i(x1, g_y - 1, z1), st_g)
	st.fill_box_g(Vector3i(x0 + 3, g_y - 1, z0 + 3), Vector3i(x1 - 3, g_y - 1, z1 - 3), fl_g, -1)
	for lx in range(x0, x1 + 1):
		var post := posmod(lx - x0, 14) <= 1 or lx <= x0 + 1 or lx >= x1 - 1
		for y in range(g_y, plate_y + 1):
			var g := st_g if y < g_y + 8 else (tim_g if (post or y >= plate_y - 1) else pl_g)
			st.put_g(lx, y, z0, g, 0 if post else -1)
			st.put_g(lx, y, z0 + 1, g, 1)
			st.put_g(lx, y, z1 - 1, g, 1)
			st.put_g(lx, y, z1, g, 0 if post else -1)
	for lz in range(z0, z1 + 1):
		var post := posmod(lz - z0, 14) <= 1 or lz <= z0 + 1 or lz >= z1 - 1
		for y in range(g_y, plate_y + 1):
			var g := st_g if y < g_y + 8 else (tim_g if (post or y >= plate_y - 1) else pl_g)
			st.put_g(x0, y, lz, g, 0 if post else -1)
			st.put_g(x0 + 1, y, lz, g, 1)
			st.put_g(x1 - 1, y, lz, g, 1)
			st.put_g(x1, y, lz, g, 0 if post else -1)

	var apex := _build_pitched_roof(st, x0, x1, z0, z1, plate_y + 1, 4, 3, roof_g, pl_g, true)
	_exterior_chimney(st, x0 - 2, 48, apex + 8)
	_carve_arch_door(st, cx, g_y, z1 - 1, z1, 7, 34, st_g)
	_carve_east_door(st, 66, g_y, x1 - 1, x1, 6, 34, tim_g)
	_wall_window(st, cx - 18, g_y + 14, g_y + 24, z1 - 1, z1, true, false)
	_wall_window(st, cx + 18, g_y + 14, g_y + 24, z1 - 1, z1, true, false)

	# East coastal crystalline salt evaporation pan terraces — TWO gleaming salt_evaporation_pan arrays!
	st.place_op(&"salt_evaporation_pan", Vector3i(114, 0, 34), {facing = Vector3i(0, 0, 1), half_x = 16})
	st.place_op(&"salt_evaporation_pan", Vector3i(114, 0, 74), {facing = Vector3i(0, 0, 1), half_x = 16})

	# Interior iron brine boiling pan over glowing brick firebox + stacked white salt sacks!
	st.fill_stone_box(Vector3i(20, g_y, 26), Vector3i(38, g_y + 6, 42), st.mats.hearth_stone)
	st.fill_box_g(Vector3i(22, g_y + 1, 41), Vector3i(36, g_y + 3, 42), &"ember", 0)
	st.fill_box_g(Vector3i(20, g_y + 7, 26), Vector3i(38, g_y + 10, 42), &"iron", 0)
	st.fill_box_g(Vector3i(22, g_y + 9, 28), Vector3i(36, g_y + 10, 40), &"whitewash", 0)
	# Salt sacks stacked along north-east storeroom wall
	for sx: int in [50, 58, 66]:
		st.fill_box_g(Vector3i(sx, g_y, 24), Vector3i(sx + 5, g_y + 7, 30), &"linen", 0)
	st.fill_timber_box(Vector3i(x0, plate_y - 1, 55), Vector3i(x1, plate_y, 57), false, tim_g)
	_ceiling_lantern(st, cx, plate_y - 1, 56, g_y)

	st.door_world_pos = st.wp(cx, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"boiling_house", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 3, st.origin.z + z0 + 3, x1 - x0 - 6, z1 - z0 - 6), rooms = [&"workshop_floor", &"storeroom"]},
		{id = &"yard", name = &"salt_pans", y = st.origin.y, rect = Rect2i(st.origin.x + 82, st.origin.z + 20, 62, 84), rooms = [&"workshop_floor"]},
	]
	st.add_slot(&"work", &"salt_boiling_pan", st.wp(34, g_y, 54), &"ground", &"workshop_floor", Vector3i(0, 0, -1))
	st.add_slot(&"shop", &"salt_store_tally", st.wp(58, g_y, 44), &"ground", &"storeroom", Vector3i(0, 0, -1))
	st.add_slot(&"work", &"salt_pan_rake", st.wp(114, 0, 96), &"yard", &"workshop_floor", Vector3i(0, 0, -1), &"salt_evaporation_pan")
	st.cutaway_y = 36


# ===================================================================== 17. SHANTY (Urban Civic)

static func _build_shanty(st: _BuildState) -> void:
	st.fill_ground_pad()
	var wood_g: StringName = &"wood"
	var plk_g: StringName = st.mats.plank
	var goak_g: StringName = &"goak" if st.pal.groups.has(&"goak") else &"dplank"
	var straw_g: StringName = &"straw" if st.pal.groups.has(&"straw") else st.mats.roof
	var shing_g: StringName = &"shingle" if st.pal.groups.has(&"shingle") else st.mats.roof
	var can_g: StringName = &"canvas"
	var x0 := 16
	var x1 := 76
	var z0 := 20
	var z1 := 74
	var g_y := 1
	var back_y := 39  # clear headroom = 38 >= 32 everywhere!
	var front_y := 46
	var cx := (x0 + x1) / 2

	st.paint_path(cx - 9, z1 + 1, cx + 9, st.lot.z - 2, st.mats.sub)

	# Packed-earth & mismatched scrap-plank floor
	st.fill_box_g(Vector3i(x0, -2, z0), Vector3i(x1, g_y - 1, z1), st.mats.sub, -1)
	for lz in range(z0 + 2, z1 - 1):
		for lx in range(x0 + 2, x1 - 1):
			if VoxelVolume.hash3(lx / 4 + int(st.plan.seed), 3, lz / 4) > 0.35:
				st.put_g(lx, g_y - 1, lz, goak_g if (lx + lz) % 2 == 0 else plk_g, 0)

	# Mismatched scavenged timber walls sloping cleanly up from back_y (north) to front_y (south)
	for lx in range(x0, x1 + 1):
		for y in range(g_y, back_y + 1):
			var p := posmod(lx / 5 + y / 6 + int(st.plan.seed), 3)
			var wg: StringName = goak_g if p == 0 else (plk_g if p == 1 else wood_g)
			st.put_g(lx, y, z0, wg, p % 2)
			st.put_g(lx, y, z0 + 1, wg, 0)
		for y in range(g_y, front_y + 1):
			var p := posmod(lx / 4 + y / 5 + int(st.plan.seed), 3)
			var wg: StringName = plk_g if p == 0 else (wood_g if p == 1 else goak_g)
			st.put_g(lx, y, z1 - 1, wg, 0)
			st.put_g(lx, y, z1, wg, p % 2)
	for side_x: int in [x0, x1 - 1]:
		for lz in range(z0, z1 + 1):
			var t := float(lz - z0) / float(z1 - z0)
			var wy := roundi(lerpf(float(back_y), float(front_y), t))
			for y in range(g_y, wy + 1):
				var p := posmod(lz / 5 + y / 5 + int(st.plan.seed), 3)
				var wg: StringName = wood_g if p == 0 else (goak_g if p == 1 else plk_g)
				st.put_g(side_x, y, lz, wg, p % 2)
				st.put_g(side_x + 1, y, lz, wg, 0)

	# Mono-pitched 2-vox-thick PATCHWORK ROOF (straw + shingle + matte canvas patches -> 0 floaters!)
	for lz in range(z0 - 2, z1 + 3):
		var t := clampf(float(lz - (z0 - 2)) / float(z1 - z0 + 4), 0.0, 1.0)
		var ry := roundi(lerpf(float(back_y), float(front_y), t)) if not bool(st.prof.is_underground) else back_y + 2
		for lx in range(x0 - 2, x1 + 3):
			var sec := posmod((lx + 7) / 8 + (lz + 3) / 7 + int(st.plan.seed), 3)
			var rg: StringName = straw_g if sec == 0 else (shing_g if sec == 1 else can_g)
			st.put_g(lx, ry, lz, rg, sec % 2)
			st.put_g(lx, ry - 1, lz, plk_g, 1)

	# Crooked iron stove-pipe chimney rising along west flank
	st.fill_box_g(Vector3i(x0 - 2, 0, 42), Vector3i(x0 - 1, back_y + 18, 43), &"iron", 0)
	st.fill_box_g(Vector3i(x0 - 3, back_y + 18, 41), Vector3i(x0, back_y + 19, 44), &"iron", 1)

	# Open patched doorway (clear 15x34) + crooked window + attached east shanty_patch_lean_to scrap shelter!
	st.clear_box(Vector3i(cx - 7, g_y, z1 - 2), Vector3i(cx + 7, g_y + 34, z1 + 1))
	st.fill_timber_box(Vector3i(cx - 8, g_y, z1 - 1), Vector3i(cx - 8, g_y + 35, z1), true, wood_g)
	st.fill_timber_box(Vector3i(cx + 8, g_y, z1 - 1), Vector3i(cx + 8, g_y + 35, z1), true, wood_g)
	st.fill_timber_box(Vector3i(cx - 8, g_y + 35, z1 - 1), Vector3i(cx + 8, g_y + 36, z1), false, wood_g)
	_wall_window(st, x0 + 12, g_y + 14, g_y + 22, z1 - 1, z1, true, false)
	st.place_op(&"shanty_patch_lean_to", Vector3i(88, 0, 50), {facing = Vector3i(0, 0, 1), half_w = 8, half_d = 6, back_h = 20})

	# Humble interior: iron brazier hearth, straw pallet cot, wooden crate table
	st.fill_stone_box(Vector3i(x0 + 4, g_y, 38), Vector3i(x0 + 10, g_y + 1, 46), st.mats.cobble)
	st.fill_box_g(Vector3i(x0 + 5, g_y + 2, 40), Vector3i(x0 + 9, g_y + 5, 44), &"iron", 0)
	st.put_g(x0 + 7, g_y + 5, 42, &"ember", 0)
	st.add_light(Vector3(st.wp(x0 + 7, g_y + 7, 42)), &"FIRE", 1.3, 5.0)
	_pallet_bed(st, x1 - 22, g_y, z0 + 6, true, false)
	st.kit.crate(st.wp(x0 + 6, g_y, z0 + 6), Vector3i(9, 8, 9))

	st.door_world_pos = st.wp(cx, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"shanty_room", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 2, st.origin.z + z0 + 2, x1 - x0 - 4, z1 - z0 - 4), rooms = [&"hearth_room"]},
	]
	st.add_slot(&"work", &"shanty_stove", st.wp(38, g_y, 44), &"ground", &"hearth_room", Vector3i(-1, 0, 0))
	st.add_slot(&"sleep", &"shanty_pallet", st.wp(58, g_y, 44), &"ground", &"hearth_room", Vector3i(0, 0, -1))
	st.cutaway_y = 36


# ===================================================================== 18. THEATRE (Urban Civic)

static func _build_theatre(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var tim_g: StringName = st.mats.timber
	var pl_g: StringName = &"whitewash" if (not bool(st.prof.is_underground) and st.pal.groups.has(&"whitewash")) else st.mats.plaster
	var fl_g: StringName = st.mats.floor
	var roof_g: StringName = &"tile" if (not bool(st.prof.is_underground) and st.pal.groups.has(&"tile")) else st.mats.roof
	var x0 := 12
	var x1 := 152
	var z0 := 16
	var z1 := 124
	var g_y := 0
	var u_y := 40  # rise = 40 -> exact 10 risers x 4.0!
	var u_top := 78
	var cx := (x0 + x1) / 2
	var pit_x0 := 44
	var pit_x1 := 120
	var pit_z0 := 42
	var pit_z1 := 98

	# Cobbled plaza approach + cobbled open-air groundlings' theatre pit!
	st.paint_path(cx - 16, z1 + 1, cx + 16, st.lot.z - 2, st.mats.cobble)
	st.paint_path(x0 + 2, z0 + 2, x1 - 2, z1 - 2, st.mats.cobble)

	# Helper to test if (lx, lz) lies inside the chamfered octagonal "Wooden O" outer playhouse shell
	var in_oct := func(lx: int, lz: int, margin: int) -> bool:
		var ix0 := x0 + margin
		var ix1 := x1 - margin
		var iz0 := z0 + margin
		var iz1 := z1 - margin
		if lx < ix0 or lx > ix1 or lz < iz0 or lz > iz1:
			return false
		var bevel := 8
		if (lx - ix0) + (lz - iz0) < bevel: return false
		if (ix1 - lx) + (lz - iz0) < bevel: return false
		if (lx - ix0) + (iz1 - lz) < bevel: return false
		if (ix1 - lx) + (iz1 - lz) < bevel: return false
		return true

	# Ground & 2nd-storey chamfered octagonal timber-framed outer ring walls (y = 0..u_top)!
	for lz in range(z0, z1 + 1):
		for lx in range(x0, x1 + 1):
			if not bool(in_oct.call(lx, lz, 0)):
				continue
			var on_outer: bool = not bool(in_oct.call(lx, lz, 3))
			if on_outer:
				var stud := posmod(lx + lz, 12) <= 1
				for y in range(0, u_top + 1):
					var is_plinth := y <= 6
					var is_band := y == u_y - 2 or y == u_y - 1 or y >= u_top - 1
					var g := st_g if is_plinth else (tim_g if (stud or is_band) else pl_g)
					st.put_g(lx, y, lz, g, 0 if (stud or is_band) else -1)
			else:
				# Covered gallery floor deck at u_y - 2..u_y - 1 around the open-air central pit!
				var in_pit := lx >= pit_x0 and lx <= pit_x1 and lz >= pit_z0 and lz <= pit_z1
				if not in_pit:
					st.put_g(lx, u_y - 2, lz, tim_g, 0)
					st.put_g(lx, u_y - 1, lz, fl_g, -1)

	# Inner timber gallery colonnade posts & oak spectator balustrade overlooking the central open pit!
	for px: int in [pit_x0 - 1, 64, 100, pit_x1 + 1]:
		st.fill_timber_box(Vector3i(px, 0, pit_z1 + 1), Vector3i(px + 1, u_top, pit_z1 + 2), true, tim_g)
	for pz: int in [pit_z0, 74, pit_z1]:
		st.fill_timber_box(Vector3i(pit_x0 - 2, 0, pz), Vector3i(pit_x0 - 1, u_top, pz + 1), true, tim_g)
		st.fill_timber_box(Vector3i(pit_x1 + 1, 0, pz), Vector3i(pit_x1 + 2, u_top, pz + 1), true, tim_g)
	# Upper spectator balustrade railing wrapping east, west & south edges of pit!
	for lx in range(pit_x0 - 1, pit_x1 + 2):
		if posmod(lx, 6) == 0:
			st.fill_timber_box(Vector3i(lx, u_y, pit_z1 + 1), Vector3i(lx, u_y + 12, pit_z1 + 1), true, tim_g)
		else:
			st.put_g(lx, u_y + 6, pit_z1 + 1, st.mats.plank, 1)
			st.put_g(lx, u_y + 12, pit_z1 + 1, tim_g, 0)
	for lz in range(pit_z0, pit_z1 + 2):
		for sx: int in [pit_x0 - 1, pit_x1 + 1]:
			if posmod(lz, 6) == 0:
				st.fill_timber_box(Vector3i(sx, u_y, lz), Vector3i(sx, u_y + 12, lz), true, tim_g)
			else:
				st.put_g(sx, u_y + 6, lz, st.mats.plank, 1)
				st.put_g(sx, u_y + 12, lz, tim_g, 0)

	# Ring gallery pitched roof sloping smoothly inward toward the open-air central pit!
	if not bool(st.prof.is_underground):
		for step in 12:
			var ry := u_top + 1 + step
			var m_out := maxi(0, step - 2)
			var m_in := maxi(0, 12 - step)
			for lz in range(z0 - 2, z1 + 3):
				for lx in range(x0 - 2, x1 + 3):
					var inside_outer: bool = in_oct.call(lx, lz, m_out)
					var inside_pit_hole := lx >= pit_x0 + m_in - 12 and lx <= pit_x1 - m_in + 12 and lz >= pit_z0 + m_in - 12 and lz <= pit_z1 - m_in + 12
					if inside_outer and not inside_pit_hole:
						# Ring band thickness >= 4 so adjacent sloped steps are 100% 6-connected!
						var near_outer: bool = not bool(in_oct.call(lx, lz, m_out + 5))
						var near_inner := lx >= pit_x0 - 14 + m_in and lx <= pit_x1 + 14 - m_in and lz >= pit_z0 - 14 + m_in and lz <= pit_z1 + 14 - m_in
						if near_outer or near_inner or step == 11:
							st.put_g(lx, ry, lz, roof_g, step % 2)
							st.put_g(lx, ry - 1, lz, tim_g, 1)
	else:
		for lz in range(z0, z1 + 1):
			for lx in range(x0, x1 + 1):
				var in_pit := lx >= pit_x0 and lx <= pit_x1 and lz >= pit_z0 and lz <= pit_z1
				if in_oct.call(lx, lz, 0) and not in_pit:
					st.put_g(lx, u_top + 1, lz, st_g, 0)
					st.put_g(lx, u_top + 2, lz, st_g, 0)

	# Iconic taller North STAGE HOUSE / TIRING HOUSE rising proudly above the gallery ring + CRIMSON PERFORMANCE FLAG!
	var sh_x0 := 48
	var sh_x1 := 116
	var sh_z0 := 18
	var sh_z1 := 48
	var sh_top := u_top + 20
	st.fill_timber_box(Vector3i(sh_x0, u_top, sh_z0), Vector3i(sh_x1, sh_top, sh_z0 + 2), true, tim_g)
	st.fill_timber_box(Vector3i(sh_x0, u_top, sh_z1 - 2), Vector3i(sh_x1, sh_top, sh_z1), true, tim_g)
	st.fill_timber_box(Vector3i(sh_x0, u_top, sh_z0), Vector3i(sh_x0 + 2, sh_top, sh_z1), true, tim_g)
	st.fill_timber_box(Vector3i(sh_x1 - 2, u_top, sh_z0), Vector3i(sh_x1, sh_top, sh_z1), true, tim_g)
	st.fill_box_g(Vector3i(sh_x0 + 2, u_top + 2, sh_z1 - 1), Vector3i(sh_x1 - 2, sh_top - 2, sh_z1), pl_g, -1)
	var sh_apex := _build_pitched_roof(st, sh_x0, sh_x1, sh_z0, sh_z1, sh_top + 1, 3, 3, roof_g, pl_g, true)
	# Performance-day crimson theatrical pennant flying from stage-house ridge mast (matte non-swaying!)
	if not bool(st.prof.is_underground):
		var mz := (sh_z0 + sh_z1) / 2
		st.fill_timber_box(Vector3i(cx, sh_apex - 2, mz), Vector3i(cx, sh_apex + 22, mz), true, tim_g)
		st.put_g(cx, sh_apex + 23, mz, &"gold", 1)
		for dx in range(1, 16):
			var fh := 9 - dx / 3
			for dy in range(0, fh):
				var trim := dy == 0 or dy == fh - 1
				st.put_g(cx + dx, sh_apex + 21 - dy, mz, &"gold" if trim else &"rpaint", 1 if trim else 0)

	# Monumental South Arched Theatre Entrance Portal (cx=82, z=124 -> clear 17x34!) + playbill notice board!
	_carve_arch_door(st, cx, g_y, z1 - 3, z1, 8, 34, st_g)
	_wall_window(st, cx - 32, g_y + 14, g_y + 26, z1 - 2, z1, true, true)
	_wall_window(st, cx + 32, g_y + 14, g_y + 26, z1 - 2, z1, true, true)
	_wall_window(st, cx - 24, u_y + 12, u_y + 24, z1 - 2, z1, true, true)
	_wall_window(st, cx, u_y + 12, u_y + 24, z1 - 2, z1, true, true)
	_wall_window(st, cx + 24, u_y + 12, u_y + 24, z1 - 2, z1, true, true)
	_wall_torch(st, cx - 13, 32, z1 + 1, 1)
	_wall_torch(st, cx + 13, 32, z1 + 1, 1)
	st.place_m5_op(&"notice_board", Vector3i(cx + 30, 0, z1 + 16), {facing = Vector3i(0, 0, 1)})

	# Grand North thrust proscenium stage facing south across the pit via M12CraftCivicOps!
	st.place_op(&"theatre_proscenium_stage", Vector3i(cx, g_y, 50), {facing = Vector3i(0, 0, 1), half_w = 20, stage_h = 6, arch_h = 38})
	# Covered 17-wide South-West gallery stair climbing cleanly g_y=0 -> u_y=40!
	# (foot_x=28 -> foot_pos=23, treads 28..72, arr_x=73, top_pos=77 -> 100% clear of south entrance x=74..90!)
	var sl := _build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 28, st.origin.z + 101, STAIR_WIDTH, 1,
			st.origin.x + x0 + 3, st.origin.x + x1 - 3, st.origin.z + pit_z1 + 1, st.origin.z + z1 - 3,
			&"ground", &"upper", STAIR_GOING, true, true)
	st.anchors[&"stair"] = sl

	# Upper spectator seating benches along east & west covered galleries
	st.fill_timber_box(Vector3i(pit_x1 + 8, u_y, 62), Vector3i(pit_x1 + 13, u_y + 6, 88), false, tim_g)
	st.fill_timber_box(Vector3i(pit_x0 - 13, u_y, 62), Vector3i(pit_x0 - 8, u_y + 6, 88), false, tim_g)
	_ceiling_lantern(st, cx, u_y - 3, 110, g_y)
	_ceiling_lantern(st, 118, u_y - 3, 110, g_y)

	st.door_world_pos = st.wp(cx, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"auditorium_pit", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + pit_x0, st.origin.z + pit_z0, pit_x1 - pit_x0, pit_z1 - pit_z0), rooms = [&"auditorium", &"stage"]},
		{id = &"upper", name = &"spectator_gallery", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + x0 + 4, st.origin.z + z0 + 4, x1 - x0 - 8, z1 - z0 - 8), rooms = [&"auditorium"]},
	]
	st.add_slot(&"hall", &"theatre_pit_center", st.wp(cx, g_y, 80), &"ground", &"auditorium", Vector3i(0, 0, -1))
	st.add_slot(&"work", &"theatre_proscenium", st.wp(cx, g_y + 6, 52), &"ground", &"stage", Vector3i(0, 0, 1), &"theatre_proscenium_stage")
	st.add_slot(&"hall", &"theatre_upper_box", st.wp(cx + 22, u_y, 110), &"upper", &"auditorium", Vector3i(0, 0, -1))
	st.cutaway_y = 38
