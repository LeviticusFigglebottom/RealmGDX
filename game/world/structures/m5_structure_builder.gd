class_name M5StructureBuilder
extends RefCounted
## M5 Dark, Burial & Defence Structures Builder — all 15 M5 structure types across 6 biomes
## (docs/STRUCTURES.md §11, docs/GAME_PLAN.md §6 M5, SCALE.md, WALKABILITY.md, STYLE_RULES.md §7).
##
## Exact 15 M5 structure types (matching data/structures/types/*.json rollout == "M5"):
##   Defence & Security (4): watchtower, lockup, palisade, earthwork
##   Burial & Dungeon Entrances (4): churchyard, crypt, barrow, ossuary
##   Dark Places (5): gallows, gibbet, plague_house, hex_hut, cult_lodge
##   Monster & Outlaw Lairs (2): bandit_hideout, boss_hall
##
## SiteDescriptor-compatible contract:
##   plan_for(b: Dictionary, ctx: Dictionary = {}) -> Dictionary
##   build(plan: Dictionary, world: VoxelVolume, origin: Vector3i) -> Dictionary

const ALL_TYPES: Array[StringName] = [
	&"watchtower",
	&"lockup",
	&"palisade",
	&"earthwork",
	&"churchyard",
	&"crypt",
	&"barrow",
	&"ossuary",
	&"gallows",
	&"gibbet",
	&"plague_house",
	&"hex_hut",
	&"cult_lodge",
	&"bandit_hideout",
	&"boss_hall",
]

const DARK_TYPES: Array[StringName] = [
	&"crypt",
	&"barrow",
	&"ossuary",
	&"gallows",
	&"gibbet",
	&"plague_house",
	&"hex_hut",
	&"cult_lodge",
	&"bandit_hideout",
	&"boss_hall",
]

const DUNGEON_ENTRANCE_TYPES: Array[StringName] = [
	&"crypt",
	&"barrow",
	&"ossuary",
]

const TYPE_ALIASES := {
	&"watch_tower": &"watchtower",
	&"lock_up": &"lockup",
	&"gaol": &"lockup",
	&"jail": &"lockup",
	&"witch_hut": &"hex_hut",
	&"witchs_hut": &"hex_hut",
	&"bandit_camp": &"bandit_hideout",
}

const GORE_LEVELS: Array[StringName] = [&"off", &"low", &"full"]

## Canonical (+Z south-facing) per-type lot dimensions (x, height, z) in voxels (1/16 m).
const LOT_SIZES := {
	&"watchtower": Vector3i(116, 140, 116),
	&"lockup": Vector3i(112, 116, 108),
	&"palisade": Vector3i(124, 112, 108),
	&"earthwork": Vector3i(124, 84, 112),
	&"churchyard": Vector3i(120, 112, 120),
	&"crypt": Vector3i(116, 116, 116),
	&"barrow": Vector3i(120, 92, 116),
	&"ossuary": Vector3i(116, 116, 112),
	&"gallows": Vector3i(104, 96, 108),
	&"gibbet": Vector3i(96, 88, 96),
	&"plague_house": Vector3i(116, 120, 108),
	&"hex_hut": Vector3i(112, 128, 112),
	&"cult_lodge": Vector3i(124, 160, 120),
	&"bandit_hideout": Vector3i(124, 92, 120),
	&"boss_hall": Vector3i(132, 124, 120),
}

const GROUND_PAD_DEPTH := 12
const STAIR_WIDTH := 16
const STAIR_RISER := 4
const STAIR_GOING := 5

## M5 dark/defence signature showcase pairs per biome.
const M5_BIOME_SIGNATURES := {
	&"temperate_meadow": [
		{type = &"watchtower", variant = &"stone"},
		{type = &"churchyard", variant = &"standard"},
	],
	&"mixed_forest": [
		{type = &"bandit_hideout", variant = &"stake_palisade"},
		{type = &"gallows", variant = &"crossroads_gallows"},
	],
	&"pine_upland": [
		{type = &"watchtower", variant = &"timber"},
		{type = &"barrow", variant = &"ship_barrow"},
	],
	&"lakeland": [
		{type = &"gibbet", variant = &"sluice_gibbet"},
		{type = &"palisade", variant = &"timber"},
	],
	&"deepwood": [
		{type = &"hex_hut", variant = &"witchwood"},
		{type = &"palisade", variant = &"hedge_bank"},
	],
	&"underdeep": [
		{type = &"boss_hall", variant = &"cave_hall"},
		{type = &"ossuary", variant = &"standard"},
	],
}

## Lean per-group shade caps applied when building an M5 palette from canonical M4BiomeData,
## keeping all 6 M5 dark/gore groups + all 6 biomes merged on a single VoxelVolume strictly < 255 IDs.
const _M5_SHADE_CAPS := {
	&"wood": 2, &"goak": 2, &"ochre": 1, &"brick": 3, &"reedthatch": 3,
	&"sridge": 1, &"tile": 2, &"pot": 1, &"paint": 1, &"quilt": 2,
	&"ash": 1, &"sand": 1, &"mud": 1, &"pebble": 1, &"soil": 1,
	&"moss": 3, &"fern": 1, &"leaf": 1, &"reed": 1, &"bush": 1,
	&"tuft": 1, &"stained": 2, &"fish": 1, &"bread": 1, &"cheese": 1,
	&"meat": 1, &"ale": 1, &"clay": 1, &"granite": 3, &"turf": 3,
	&"deepmoss": 3, &"lakegrass": 2, &"goldlitter": 2, &"willowbark": 2, &"beechbark": 2,
}

const _M5_DARK_GROUPS := [
	[&"cstone", ["#5e5a54", "#4e4a45", "#706b64"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"rag",    ["#5a5244", "#464036"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"chalk",  ["#e8e4d8"],                       0.0, false, VoxelPalette.Surface.STONE],
	[&"seep",   ["#2a2824"],                       0.0, false, VoxelPalette.Surface.SEEP],
	[&"stain",  ["#3a1410", "#521c14"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"gore",   ["#2a0a08", "#3e100c", "#521812"], 0.0, false, VoxelPalette.Surface.SEEP],
]


## Augments canonical M4BiomeData.profile(...) with the 6 M5 dark/gore palette groups and materials
## without duplicating M4BiomeData or editing game/world/structures/m4_biome_data.gd.
static func m5_profile(biome: StringName, culture: Variant = &"", data_dir := "") -> Dictionary:
	var prof := M4BiomeData.profile(biome, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")
	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("m5_" + String(prof.biome))
	var dst_entries: Array = compact.get("_entries")
	for gname: StringName in src_pal.groups:
		var ids: Array = src_pal.groups[gname]
		var cap: int = int(_M5_SHADE_CAPS.get(gname, ids.size()))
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
	for item: Array in _M5_DARK_GROUPS:
		compact.register_group(item[0], item[1], float(item[2]), bool(item[3]), int(item[4]))
	prof.palette = compact
	prof.signatures = M5_BIOME_SIGNATURES.get(prof.biome, [])
	var mats: Dictionary = prof.materials
	mats[&"cstone"] = &"cstone"
	mats[&"bone"] = &"bone"
	mats[&"rag"] = &"rag"
	mats[&"chalk"] = &"chalk"
	mats[&"stain"] = &"stain"
	mats[&"gore"] = &"gore"
	mats[&"seep"] = &"seep"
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
	return &"watchtower"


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
		&"watchtower": return &"tower"
		&"lockup": return &"jail"
		&"palisade", &"earthwork": return &"wall"
		&"churchyard", &"crypt", &"barrow", &"ossuary": return &"crypt"
		&"gallows", &"gibbet": return &"gallows"
		&"plague_house": return &"hospice"
		&"hex_hut", &"bandit_hideout": return &"dwelling"
		&"cult_lodge": return &"temple"
		&"boss_hall": return &"seat"
		_: return &"dark"


static func _default_variant(stype: StringName, biome: StringName) -> StringName:
	match stype:
		&"watchtower":
			return &"timber" if biome == &"pine_upland" else &"stone"
		&"barrow":
			return &"ship_barrow" if biome == &"pine_upland" else &"standard"
		&"palisade":
			return &"hedge_bank" if biome == &"deepwood" else &"timber"
		&"gibbet":
			return &"sluice_gibbet" if biome == &"lakeland" else &"crossroads"
		&"boss_hall":
			return &"cave_hall" if biome == &"underdeep" else &"ramshackle_hall"
		&"gallows":
			return &"hanging_oak" if biome == &"deepwood" else &"crossroads_gallows"
		&"hex_hut":
			return &"witchwood" if biome == &"deepwood" else &"standard"
		&"bandit_hideout":
			return &"stake_palisade"
	return &"standard"


## Pure deterministic planner compatible with Chronicle SiteDescriptor building entries.
static func plan_for(b: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var raw_t: Variant = b.get("type", b.get("role", &"watchtower"))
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
	var prof := m5_profile(biome, culture_ovr, data_dir)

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

	var canon_lot: Vector3i = LOT_SIZES.get(stype, Vector3i(116, 116, 112))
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
		dungeon_entrance = stype in DUNGEON_ENTRANCE_TYPES,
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


## Builds the planned M5 structure into `world` anchored at `origin` (lot NW corner, origin.y = ground air level).
static func build(plan: Dictionary, world: VoxelVolume, origin: Vector3i) -> Dictionary:
	if not is_instance_valid(world):
		return {}
	var vsz := world.get_size()
	if vsz.x <= 0 or vsz.y <= 0 or vsz.z <= 0:
		return {}
	var norm_plan: Dictionary = plan
	if not plan.has("version") or not plan.has("seed") or not plan.has("dark") or not plan.has("variant"):
		norm_plan = plan_for(plan, {})
	var stype := canonical_type(norm_plan.get("type", &"watchtower"))
	var raw_biome: Variant = norm_plan.get("biome", &"temperate_meadow")
	var biome := StringName(str(raw_biome).strip_edges().to_lower()) if typeof(raw_biome) != TYPE_NIL else &"temperate_meadow"
	if not biome in M4BiomeData.M4_BIOMES:
		biome = &"temperate_meadow"
	var culture: Variant = norm_plan.get("culture", &"")
	var data_dir: String = str(norm_plan.get("data_dir", "")) if typeof(norm_plan.get("data_dir", null)) != TYPE_NIL else ""
	var prof := m5_profile(biome, culture, data_dir)

	var bound := M4BiomeData.bind_palette_to_volume(world, prof)
	var pal: VoxelPalette = bound.palette
	prof.palette = pal
	prof.materials = bound.materials
	_apply_wealth_adaptation(prof, norm_plan)

	var facing := _quantize_facing(norm_plan.get("facing", Vector3i(0, 0, 1)))
	var canon_lot: Vector3i = LOT_SIZES.get(stype, Vector3i(116, 116, 112))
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
		&"watchtower": _build_watchtower(st)
		&"lockup": _build_lockup(st)
		&"palisade": _build_palisade(st)
		&"earthwork": _build_earthwork(st)
		&"churchyard": _build_churchyard(st)
		&"crypt": _build_crypt(st)
		&"barrow": _build_barrow(st)
		&"ossuary": _build_ossuary(st)
		&"gallows": M5DarkBuilders.build_gallows(st)
		&"gibbet": M5DarkBuilders.build_gibbet(st)
		&"plague_house": M5DarkBuilders.build_plague_house(st)
		&"hex_hut": M5DarkBuilders.build_hex_hut(st)
		&"cult_lodge": M5DarkBuilders.build_cult_lodge(st)
		&"bandit_hideout": M5DarkBuilders.build_bandit_hideout(st)
		&"boss_hall": M5DarkBuilders.build_boss_hall(st)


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
	# Deterministic ground-rim variation keyed by plan.seed (zero floaters, never touches dark_anchors!)
	var s: int = _safe_int(st.plan.get("seed", 101), 101)
	var pg: StringName = st.mats.cobble
	for k in 14:
		var lx := 3 + posmod(int(VoxelVolume.hash3(s, k * 17 + 3, 19) * 997.0), st.lot.x - 6)
		var lz := st.lot.z - 2 - posmod(int(VoxelVolume.hash3(s, k * 29 + 7, 31) * 97.0), 4)
		var p := st.wp(lx, -1, lz)
		if st.in_lot(p) and not st.in_any_dark_anchor(p) and st.vol.get_voxel(p.x, p.y, p.z) != 0:
			st.put_w(p, st.pal.pick(pg, p.x, p.y, p.z))


## Strict gore_level dressing pass (STYLE_RULES §7.2): writes ONLY inside declared `dark_anchors`!
## Guarantees 0 voxel differences outside `dark_anchors` between `off`, `low`, and `full`, and
## 0 differences on non-dark structures (watchtower, lockup, palisade, earthwork, churchyard).
static func _apply_gore_dressing(st: _BuildState) -> void:
	if st.dark_anchors.is_empty():
		return
	var gore: StringName = _resolve_gore(st.plan.get("gore_level", &"low"))
	var seed_v: int = _safe_int(st.plan.get("seed", 101), 101)
	for da: Dictionary in st.dark_anchors:
		var kind: StringName = da.kind
		var mn: Vector3i = da.min_p
		var mx: Vector3i = da.max_p
		var ctr: Vector3i = da.center
		match kind:
			&"floor_stain":
				_dress_floor_stain(st, da, gore, seed_v)
			&"gallows_drop":
				_dress_gallows_drop(st, da, gore)
			&"gibbet_cage":
				_dress_gibbet_cage(st, da, gore)
			&"ritual_altar":
				_dress_ritual_altar(st, da, gore, seed_v)
			&"trophy_stake":
				_dress_trophy_stake(st, da, gore)
			_:
				var _unused := [mn, mx, ctr]


static func _dress_floor_stain(st: _BuildState, da: Dictionary, gore: StringName, seed_v: int) -> void:
	var mn: Vector3i = da.min_p
	var mx: Vector3i = da.max_p
	var floor_y: int = mn.y
	for z in range(mn.z, mx.z + 1):
		for x in range(mn.x, mx.x + 1):
			var p := Vector3i(x, floor_y, z)
			var cur := st.vol.get_voxel(x, floor_y, z)
			if cur == 0:
				continue
			var n := VoxelVolume.value_noise(float(x + seed_v) / 3.5, float(z) / 3.5, 21)
			if gore == &"off":
				if n > 0.62:
					st.put_dark(da, p, st.pal.groups[&"seep"][0])
			elif gore == &"low":
				if n > 0.56:
					var sh := int(VoxelVolume.hash3(x, z, 4) * 1.99)
					st.put_dark(da, p, st.pal.groups[&"stain"][sh])
			else: # full
				if n > 0.52:
					var sh := int(VoxelVolume.hash3(x, z, 9) * 2.99)
					st.put_dark(da, p, st.pal.groups[&"gore"][clampi(sh, 0, int(st.pal.groups[&"gore"].size()) - 1)])
				elif n > 0.42:
					st.put_dark(da, p, st.pal.groups[&"stain"][0])


static func _dress_gallows_drop(st: _BuildState, da: Dictionary, gore: StringName) -> void:
	var ctr: Vector3i = da.center  # anchor center at (beam_x, deck_y + 16, beam_z)
	var top_y: int = da.max_p.y    # connects cleanly to beam rope stub!
	if gore == &"off":
		# Empty coiled noose hanging strictly >= 32 above deck (y = top_y - 4 .. top_y)
		for y in range(top_y - 3, top_y + 1):
			st.put_dark(da, Vector3i(ctr.x, y, ctr.z), st.pal.groups[&"rope"][y % 2])
		st.put_dark(da, Vector3i(ctr.x + 1, top_y - 3, ctr.z), st.pal.groups[&"rope"][0])
		st.put_dark(da, Vector3i(ctr.x + 1, top_y - 2, ctr.z), st.pal.groups[&"rope"][1])
		return
	# Low & Full: hanging figure connected continuously from top_y down to deck + 10 (6-connected, blocks stand directly beneath so H1 stays >= 32 everywhere walkable!)
	var fig_top: int = top_y - 6
	var fig_bot: int = int(da.min_p.y) + 1
	for y in range(fig_top, top_y + 1):
		st.put_dark(da, Vector3i(ctr.x, y, ctr.z), st.pal.groups[&"rope"][y % 2])
	var hood_g: StringName = &"canvas" if gore == &"low" else &"rag"
	var body_g: StringName = &"rag" if gore == &"low" else &"rpaint"
	var leg_g: StringName = &"rag" if gore == &"low" else &"doak"
	# Hooded head (fig_top - 4 .. fig_top)
	for y in range(fig_top - 4, fig_top + 1):
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				st.put_dark(da, Vector3i(ctr.x + dx, y, ctr.z + dz), st.pal.groups[hood_g][0 if y == fig_top else 1])
	# Shoulders & hanging torso (fig_bot + 7 .. fig_top - 5)
	for y in range(fig_bot + 7, fig_top - 4):
		for dz in range(-1, 2):
			for dx in range(-2, 3):
				var id: int = st.pal.groups[body_g][0 if (y + dx) % 2 == 0 else mini(1, int(st.pal.groups[body_g].size()) - 1)]
				st.put_dark(da, Vector3i(ctr.x + dx, y, ctr.z + dz), id)
	# Legs (fig_bot .. fig_bot + 6)
	for y in range(fig_bot, fig_bot + 7):
		for sx: int in [-1, 1]:
			st.put_dark(da, Vector3i(ctr.x + sx, y, ctr.z), st.pal.groups[leg_g][0])
			st.put_dark(da, Vector3i(ctr.x + sx, y, ctr.z + 1), st.pal.groups[leg_g][0])
	if gore == &"full":
		# Subtle dark crimson shoulder/hem detail strictly on figure (still hooded, STYLE §7.2!)
		st.put_dark(da, Vector3i(ctr.x, fig_top - 6, ctr.z + 1), st.pal.groups[&"gore"][1])
		st.put_dark(da, Vector3i(ctr.x - 1, fig_bot + 8, ctr.z + 1), st.pal.groups[&"gore"][0])


static func _dress_gibbet_cage(st: _BuildState, da: Dictionary, gore: StringName) -> void:
	var c: Vector3i = da.center  # sits on cage floor y = da.min_p.y (solid iron floor at min_p.y - 1)
	var fy: int = da.min_p.y
	if gore == &"off":
		# Tattered empty canvas sack resting on cage floor
		for y in range(fy, fy + 4):
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					st.put_dark(da, Vector3i(c.x + dx, y, c.z + dz), st.pal.groups[&"canvas"][(x_mod(dx + y)) % 2])
		return
	# Low: dry bones & rag remains sitting on cage floor (STYLE §7.2!)
	for y in range(fy, fy + 9):
		st.put_dark(da, Vector3i(c.x, y, c.z), st.pal.groups[&"bone"][0 if y % 2 == 0 else 1])
	for dx in range(-2, 3):
		st.put_dark(da, Vector3i(c.x + dx, fy + 5, c.z), st.pal.groups[&"bone"][1])
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			st.put_dark(da, Vector3i(c.x + dx, fy, c.z + dz), st.pal.groups[&"rag"][0])
			st.put_dark(da, Vector3i(c.x + dx, fy + 1, c.z + dz), st.pal.groups[&"rag"][1])
	# Skull resting at top of spine
	for y in range(fy + 9, fy + 12):
		for dx in range(-1, 2):
			st.put_dark(da, Vector3i(c.x + dx, y, c.z), st.pal.groups[&"bone"][1])
	if gore == &"full":
		# Clothed remains + crimson cloth & gore stain on cage floor
		for y in range(fy + 2, fy + 8):
			for dx in range(-1, 2):
				st.put_dark(da, Vector3i(c.x + dx, y, c.z + 1), st.pal.groups[&"rpaint"][y % 2])
		st.put_dark(da, Vector3i(c.x + 1, fy, c.z + 2), st.pal.groups[&"gore"][1])
		st.put_dark(da, Vector3i(c.x - 1, fy, c.z + 2), st.pal.groups[&"gore"][0])
		st.put_dark(da, Vector3i(c.x, fy + 1, c.z + 2), st.pal.groups[&"gore"][2])


static func _dress_ritual_altar(st: _BuildState, da: Dictionary, gore: StringName, seed_v: int) -> void:
	# Floor stain inside da.min_p.y PLUS optional altar-basin / chalice accent at da.center!
	_dress_floor_stain(st, da, gore, seed_v)
	var c: Vector3i = da.center
	if c.y > (da.min_p as Vector3i).y and c.y <= (da.max_p as Vector3i).y:
		if gore == &"off":
			st.put_dark(da, c, st.pal.groups[&"chalk"][0])
		elif gore == &"low":
			st.put_dark(da, c, st.pal.groups[&"stain"][1])
			st.put_dark(da, c + Vector3i(1, 0, 0), st.pal.groups[&"stain"][0])
		else:
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					if absi(dx) + absi(dz) <= 1:
						st.put_dark(da, c + Vector3i(dx, 0, dz), st.pal.groups[&"gore"][1 if (dx == 0 and dz == 0) else 0])


static func _dress_trophy_stake(st: _BuildState, da: Dictionary, gore: StringName) -> void:
	var c: Vector3i = da.center
	var fy: int = da.min_p.y
	# Stake base grounded at fy - 1
	if gore == &"off":
		# Clean wooden warning post with rag pennant only
		for y in range(fy, mini(fy + 16, (da.max_p as Vector3i).y + 1)):
			st.put_dark(da, Vector3i(c.x, y, c.z), st.pal.groups[&"oak"][0])
		st.put_dark(da, Vector3i(c.x + 1, mini(fy + 13, da.max_p.y), c.z), st.pal.groups[&"canvas"][0])
		st.put_dark(da, Vector3i(c.x + 1, mini(fy + 12, da.max_p.y), c.z), st.pal.groups[&"canvas"][1])
		return
	for y in range(fy, mini(fy + 16, (da.max_p as Vector3i).y + 1)):
		st.put_dark(da, Vector3i(c.x, y, c.z), st.pal.groups[&"doak"][0])
	# Trophy skull on stake (low & full)
	var sy := mini(fy + 16, (da.max_p as Vector3i).y - 2)
	for dy in 3:
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				st.put_dark(da, Vector3i(c.x + dx, sy + dy, c.z + dz), st.pal.groups[&"bone"][1 if dy > 0 else 0])
	st.put_dark(da, Vector3i(c.x - 1, sy + 1, c.z + 1), st.pal.groups[&"dark"][0])
	st.put_dark(da, Vector3i(c.x + 1, sy + 1, c.z + 1), st.pal.groups[&"dark"][0])
	if gore == &"low":
		st.put_dark(da, Vector3i(c.x + 1, fy, c.z + 1), st.pal.groups[&"stain"][0])
		st.put_dark(da, Vector3i(c.x - 1, fy, c.z + 1), st.pal.groups[&"stain"][1])
	else:
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				if absi(dx) + absi(dz) <= 1 and not (dx == 0 and dz == 0):
					st.put_dark(da, Vector3i(c.x + dx, fy, c.z + dz), st.pal.groups[&"gore"][1])
		st.put_dark(da, Vector3i(c.x, sy - 1, c.z + 1), st.pal.groups[&"gore"][0])


static func x_mod(v: int) -> int:
	return posmod(v, 2)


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
		prisoner = [],
		lair = [],
		dungeon_entrance = [],
		execution = [],
		shop = [],
	}
	var dark_anchors: Array = []
	var anchors := {}
	var ops_placed: Array = []
	var lights: Array = []
	var cutaway_y := 32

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
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					put_w(wp(x, y, z), 0)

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
					elif str(prof.masonry) == "brick" and str(g) == "brick":
						id = Masonry.brick(pal, p.x, p.y, p.z, g)
					elif pal.groups.has(&"mortar"):
						id = Masonry.ashlar(pal, p.x, p.y, p.z, g)
					else:
						id = pal.pick(g, p.x, p.y, p.z)
					put_w(p, id)

	func fill_timber_box(a: Vector3i, b: Vector3i, vertical: bool, group := &"") -> void:
		var g: StringName = group if group != &"" else mats.timber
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
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if ly == -1:
						var p := wp(lx, ly, lz)
						put_w(p, pal.ppick(top_g, p.x, p.y, p.z, 6.0))
					else:
						put_g(lx, ly, lz, sub_g, 0)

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
		var res := M5Ops.place(op_name, vol, pal, wp(local_pos.x, local_pos.y, local_pos.z), o)
		ops_placed.append(res)
		if res.has("anchors"):
			var a: Dictionary = res.anchors
			if a.has(&"light"):
				var lt: Dictionary = a[&"light"]
				add_light(Vector3(lt.pos), lt.kind, 1.8, 6.5)
			elif a.has(&"lamp"):
				add_light(Vector3(a[&"lamp"]), &"COLD" if prof.is_underground else &"LAMP", 1.2, 5.0)
		return res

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
			dungeon_entrance = plan.dungeon_entrance,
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
		res["hash"] = M5StructureBuilder._compute_world_hash(vol, origin, lot, res)
		return res


# ===================================================================== shared architectural helpers

## Builds a guaranteed 16..17-wide straight stair (SCALE.md S1-S7) running along +X (dir = +1) or -X (dir = -1)
## between any two elevations `g_y` -> `u_y` inside `[wall_x0..wall_x1] x [wall_z0..wall_z1]`.
static func build_straight_stair(st: _BuildState, g_y: int, u_y: int, foot_x: int, z_lo: int, width: int,
		dir_x: int, wall_x0: int, wall_x1: int, wall_z0: int, wall_z1: int,
		from_floor := &"ground", to_floor := &"upper", going := STAIR_GOING,
		cut_deck := true, upper_balustrade := true) -> Dictionary:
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

	# Open stepped balustrade on any open side inside the room walls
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


## Helper: build flush stepped stone entry steps along +Z (rise <= 4, going 5) up to `floor_y`.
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


## Helper: wall-mounted non-swaying matte cloth banner hanging cleanly inside a wall.
static func wall_banner(st: _BuildState, lx: int, top_y: int, lz: int, half_w: int, h: int, cloth_g := &"rug", trim_g := &"gold") -> void:
	st.fill_box_g(Vector3i(lx - half_w - 1, top_y, lz), Vector3i(lx + half_w + 1, top_y, lz), &"iron", 0)
	for dy in range(1, h + 1):
		var y := top_y - dy
		var w := half_w if dy < h - 2 else maxi(0, half_w - (dy - (h - 2)))
		for dx in range(-w, w + 1):
			var edge := absi(dx) == w or dy == h - 2
			st.put_g(lx + dx, y, lz, trim_g if edge else cloth_g, 1 if edge else 0)


## Helper: arched masonry doorway frame carved into a south (+Z) wall with clear opening >= (half_w*2+1) x clear_h.
static func carve_stone_arch_door(st: _BuildState, cx: int, base_y: int, z0: int, z1: int, half_w: int, clear_h: int,
		stone_g := &"", open_iron_gate := true) -> void:
	var sg: StringName = stone_g if stone_g != &"" else st.mats.cstone
	# Clear full rectangular doorway opening (>= 12 wide x >= 34 tall!)
	st.clear_box(Vector3i(cx - half_w, base_y, z0 - 1), Vector3i(cx + half_w, base_y + clear_h - 1, z1 + 1))
	# Proud jambs & keystone arch hood on outer face (z1 + 1)
	st.fill_stone_box(Vector3i(cx - half_w - 2, base_y, z0), Vector3i(cx - half_w - 1, base_y + clear_h + 2, z1 + 1), sg)
	st.fill_stone_box(Vector3i(cx + half_w + 1, base_y, z0), Vector3i(cx + half_w + 2, base_y + clear_h + 2, z1 + 1), sg)
	st.fill_stone_box(Vector3i(cx - half_w - 2, base_y + clear_h, z0), Vector3i(cx + half_w + 2, base_y + clear_h + 3, z1 + 1), sg)
	# Proud central keystone
	st.fill_box_g(Vector3i(cx - 1, base_y + clear_h + 1, z1 + 1), Vector3i(cx + 1, base_y + clear_h + 4, z1 + 2), sg, 2)
	if open_iron_gate:
		# Open wrought-iron gate leaf tucked neatly flush against west inner jamb (does not block opening!)
		var gx := cx - half_w
		for y in range(base_y, base_y + clear_h - 2):
			for dz in range(0, 6):
				if y == base_y + 2 or y == base_y + clear_h / 2 or y == base_y + clear_h - 3 or dz == 0 or dz == 5:
					st.put_g(gx, y, z0 - 1 - dz, &"iron", 0)


## Helper: hanging cold or warm lantern mounted strictly >= 34 vox above floor_y (H4 compliant, 6-connected to ceiling).
static func ceiling_lantern(st: _BuildState, lx: int, ceil_y: int, lz: int, floor_y: int, cold := true) -> void:
	var bot_y := maxi(floor_y + 34, ceil_y - 10)
	if bot_y + 3 > ceil_y:
		return
	for y in range(bot_y + 3, ceil_y + 1):
		st.put_g(lx, y, lz, &"iron", 0)
	st.fill_box_g(Vector3i(lx - 1, bot_y, lz - 1), Vector3i(lx + 1, bot_y + 3, lz + 1), &"iron", 0)
	st.put_g(lx, bot_y + 1, lz, &"coldlamp" if cold else &"lamp", 0)
	st.put_g(lx, bot_y + 2, lz, &"coldlamp" if cold else &"lamp", 0)
	st.add_light(Vector3(st.wp(lx, bot_y + 1, lz)), &"COLD" if cold else &"LAMP", 1.3, 6.0)


## Helper: solid grounded straw/blanket pallet cot (0 floaters, clean Barony silhouette!).
static func pallet_bed(st: _BuildState, lx: int, fy: int, lz: int, along_x := true, rag_mode := false) -> void:
	st.host.open(&"pallet_bed")
	var frame_g: StringName = st.mats.timber
	var mat_g: StringName = &"rag" if rag_mode else &"quilt"
	var pil_g: StringName = &"canvas" if rag_mode else &"linen"
	if along_x:
		st.fill_timber_box(Vector3i(lx, fy, lz), Vector3i(lx + 15, fy + 1, lz + 8), false, frame_g)
		st.fill_box_g(Vector3i(lx + 1, fy + 2, lz + 1), Vector3i(lx + 14, fy + 3, lz + 7), mat_g, 0)
		st.fill_box_g(Vector3i(lx + 1, fy + 3, lz + 1), Vector3i(lx + 4, fy + 4, lz + 7), pil_g, 0)
	else:
		st.fill_timber_box(Vector3i(lx, fy, lz), Vector3i(lx + 8, fy + 1, lz + 15), false, frame_g)
		st.fill_box_g(Vector3i(lx + 1, fy + 2, lz + 1), Vector3i(lx + 7, fy + 3, lz + 14), mat_g, 0)
		st.fill_box_g(Vector3i(lx + 1, fy + 3, lz + 1), Vector3i(lx + 7, fy + 4, lz + 4), pil_g, 0)
	st.host.close()


## Helper: dungeon-style weapon rack grounded cleanly against a wall.
static func weapon_rack(st: _BuildState, lx: int, fy: int, lz: int, along_x := true) -> void:
	st.host.open(&"weapon_rack")
	var tim_g: StringName = st.mats.timber
	if along_x:
		st.fill_timber_box(Vector3i(lx, fy, lz), Vector3i(lx + 1, fy + 16, lz + 2), true, tim_g)
		st.fill_timber_box(Vector3i(lx + 12, fy, lz), Vector3i(lx + 13, fy + 16, lz + 2), true, tim_g)
		st.fill_timber_box(Vector3i(lx, fy + 10, lz + 1), Vector3i(lx + 13, fy + 11, lz + 1), false, tim_g)
	else:
		st.fill_timber_box(Vector3i(lx, fy, lz), Vector3i(lx + 2, fy + 16, lz + 1), true, tim_g)
		st.fill_timber_box(Vector3i(lx, fy, lz + 12), Vector3i(lx + 2, fy + 16, lz + 13), true, tim_g)
		st.fill_timber_box(Vector3i(lx + 1, fy + 10, lz), Vector3i(lx + 1, fy + 11, lz + 13), false, tim_g)
	st.host.close()
	# A staff and a sword lean on the rail from the room's side, the same things people carry (RackArms).
	var o := Vector3(st.wp(lx, fy, lz))
	var along := Vector3(1, 0, 0) if along_x else Vector3(0, 0, 1)
	var out := Vector3(0, 0, 1) if along_x else Vector3(1, 0, 0)
	var rest := st.wp(lx + 8, fy + 11, lz + 1) if along_x else st.wp(lx + 1, fy + 11, lz + 8)
	st.ops_placed.append({op = &"weapon_rack", origin = st.wp(lx, fy, lz), arms = [
		RackArms.lean("quarterstaff", o + along * 3.4 + out * 3.6, o + along * 3.4 + out * 2.35 + Vector3.UP * 12.0, out, rest, false),
		RackArms.lean("arming_sword", o + along * 8.8 + out * 3.2, o + along * 8.8 + out * 2.32 + Vector3.UP * 12.0, out, rest)]})


# ===================================================================== 1. WATCHTOWER

static func _build_watchtower(st: _BuildState) -> void:
	st.fill_ground_pad()
	var is_timber: bool = str(st.plan.variant) == "timber"
	var st_g: StringName = st.mats.stone
	var tim_g: StringName = st.mats.timber
	var plk_g: StringName = st.mats.plank
	var fl_g: StringName = st.mats.floor
	var x0 := 22
	var x1 := 94
	var z0 := 18
	var z1 := 90
	var g_y := 7
	var u_y := 47  # rise = 40 (10 risers x 4, 9 treads x going 5 = 45 vox! ceiling clear = 39 >= 34 H2!)

	# Approach cobbled path
	st.paint_path(50, z1 + 1, 66, st.lot.z - 2)

	# Grounded stone foundation & plinth (y=-6..6)
	st.fill_stone_box(Vector3i(x0 - 1, -6, z0 - 1), Vector3i(x1 + 1, 6, z1 + 1), st_g)
	# Ground floor surface at y=6
	st.fill_box_g(Vector3i(x0 + 3, 6, z0 + 3), Vector3i(x1 - 3, 6, z1 - 3), fl_g, -1)

	# Thick fortified tower walls (3 vox thick stone or timber-framed log tower, y=7..46)
	for side_x0: int in [x0, x1 - 2]:
		if is_timber:
			st.fill_timber_box(Vector3i(side_x0, 7, z0), Vector3i(side_x0 + 2, u_y - 1, z1), false, tim_g)
		else:
			st.fill_stone_box(Vector3i(side_x0, 7, z0), Vector3i(side_x0 + 2, u_y - 1, z1), st_g)
	for side_z0: int in [z0, z1 - 2]:
		if is_timber:
			st.fill_timber_box(Vector3i(x0, 7, side_z0), Vector3i(x1, u_y - 1, side_z0 + 2), false, tim_g)
		else:
			st.fill_stone_box(Vector3i(x0, 7, side_z0), Vector3i(x1, u_y - 1, side_z0 + 2), st_g)
	# Corner stone quoins / heavy corner timber posts
	for cx: int in [x0 - 1, x1 - 2]:
		for cz: int in [z0 - 1, z1 - 2]:
			st.fill_stone_box(Vector3i(cx, 0, cz), Vector3i(cx + 3, u_y + 1, cz + 3), st_g)

	# Clear interior guardroom hollow
	st.clear_box(Vector3i(x0 + 3, g_y, z0 + 3), Vector3i(x1 - 3, u_y - 2, z1 - 3))
	# Arrow slits on west, east & north walls (y=20..32)
	for sy in range(20, 33):
		st.clear_box(Vector3i(x0, sy, 53), Vector3i(x0 + 2, sy, 55))
		st.clear_box(Vector3i(x1 - 2, sy, 53), Vector3i(x1, sy, 55))
		st.clear_box(Vector3i(57, sy, z0), Vector3i(59, sy, z0 + 2))
		st.put_g(x0, sy, 54, &"iron", 0)
		st.put_g(x1, sy, 54, &"iron", 0)

	# South arched doorway (cx=58, clear 15 x 34 opening -> D1/H1!) + front steps
	carve_stone_arch_door(st, 58, g_y, z1 - 2, z1, 7, 34, st_g, true)
	build_entry_steps(st, 58, z1, 9, g_y, st_g)
	# Flanking wall torches outside door (high at y=40..43 -> >= 32 above exterior steps!)
	for tx: int in [47, 69]:
		st.fill_box_g(Vector3i(tx, 40, z1 + 1), Vector3i(tx, 42, z1 + 2), &"iron", 0)
		st.put_g(tx, 43, z1 + 2, &"ember", 0)
		st.add_light(Vector3(st.wp(tx, 44, z1 + 3)), &"FIRE", 1.3, 5.5)

	# Upper battlement deck floor (y=45..46 -> stand level u_y = 47) with projecting corbel ring!
	st.fill_stone_box(Vector3i(x0 - 2, u_y - 3, z0 - 2), Vector3i(x1 + 2, u_y - 2, z1 + 2), st_g)
	st.fill_box_g(Vector3i(x0 - 1, u_y - 1, z0 - 1), Vector3i(x1 + 1, u_y - 1, z1 + 1), &"dflag" if not is_timber else plk_g, -1)

	# Crenellated stone parapet around all 4 sides of battlement deck (y=47..67)
	for lx in range(x0 - 2, x1 + 3):
		var merlon := posmod(lx - x0, 12) < 7
		var mh := 17 if merlon else 10
		st.fill_stone_box(Vector3i(lx, u_y, z0 - 2), Vector3i(lx, u_y + mh, z0), st_g)
		st.fill_stone_box(Vector3i(lx, u_y, z1), Vector3i(lx, u_y + mh, z1 + 2), st_g)
		if merlon and posmod(lx - x0, 12) == 3:
			st.clear_box(Vector3i(lx, u_y + 11, z1), Vector3i(lx, u_y + 15, z1 + 2))
			st.clear_box(Vector3i(lx, u_y + 11, z0 - 2), Vector3i(lx, u_y + 15, z0))
	for lz in range(z0 - 2, z1 + 3):
		var merlon := posmod(lz - z0, 12) < 7
		var mh := 17 if merlon else 10
		st.fill_stone_box(Vector3i(x0 - 2, u_y, lz), Vector3i(x0, u_y + mh, lz), st_g)
		st.fill_stone_box(Vector3i(x1, u_y, lz), Vector3i(x1 + 2, u_y + mh, lz), st_g)

	# Interior 17-vox wide straight stair along north wall (lz = z0+3 .. z0+19 = 21..37)
	var sl := build_straight_stair(st, st.origin.y + g_y, st.origin.y + u_y,
			st.origin.x + 35, st.origin.z + z0 + 3, 17, 1,
			st.origin.x + x0 + 2, st.origin.x + x1 - 2, st.origin.z + z0 + 2, st.origin.z + z1 - 2,
			&"ground", &"upper", STAIR_GOING, true, true)
	st.anchors[&"stair"] = sl

	# Ground guardroom furnishings (strictly keeping door lane & stair foot clear!)
	weapon_rack(st, x0 + 4, g_y, 58, false)
	st.kit.table(st.wp(72, g_y, 56), 14, 10, 12)
	st.kit.stool(st.wp(68, g_y, 60))
	st.kit.candle(st.wp(76, g_y + 12, 60), 3)
	st.kit.barrel(st.wp(x0 + 8, g_y, 79), 3, 8)
	st.kit.crate(st.wp(x1 - 12, g_y, 76), Vector3i(7, 7, 7))
	wall_banner(st, 42, g_y + 34, z1 - 3, 3, 14, st.mats.ribbon, &"gold")
	ceiling_lantern(st, 58, u_y - 2, 58, g_y, false)

	# Upper battlement: corner timber lookout turret canopy (SW corner, headroom 38 vox!) + beacon_cage (SE) + tall flagstaff (NE)
	var can_x0 := x0 + 2
	var can_x1 := x0 + 26
	var can_z0 := z1 - 26
	var can_z1 := z1 - 2
	for px: int in [can_x0, can_x1 - 1]:
		for pz: int in [can_z0, can_z1 - 1]:
			st.fill_timber_box(Vector3i(px, u_y, pz), Vector3i(px + 1, u_y + 38, pz + 1), true, tim_g)
	# Sloped pitched turret roof (u_y + 38 .. u_y + 52)
	var roof_g: StringName = st.mats.roof if not bool(st.prof.is_underground) else &"slate"
	for step in 13:
		var ry := u_y + 38 + step
		var rx0 := can_x0 - 2 + step
		var rx1 := can_x1 + 2 - step
		var rz0 := can_z0 - 2 + step
		var rz1 := can_z1 + 2 - step
		if rx0 > rx1 or rz0 > rz1:
			break
		st.fill_box_g(Vector3i(rx0, ry, rz0), Vector3i(rx1, ry, rz1), roof_g, step % 2)
	# Guard watch pallet cot tucked against west parapet inside shelter
	pallet_bed(st, can_x0 + 2, u_y, can_z0 + 4, false, false)
	# SE corner signal beacon cage (M5Ops.beacon_cage)
	st.place_op(&"beacon_cage", Vector3i(x1 - 11, u_y, z1 - 12), {facing = Vector3i(0, 0, 1)})
	# NE tall flagstaff flying matte non-swaying swallowtail heraldic pennant!
	var fx := x1 - 5
	var fz := z0 + 5
	st.fill_timber_box(Vector3i(fx, u_y, fz), Vector3i(fx + 1, u_y + 56, fz + 1), true, tim_g)
	st.put_g(fx, u_y + 57, fz, &"gold", 1)
	for dx in range(1, 16):
		var h_b := 10 if dx < 11 else (8 if dx < 14 else 4)
		for dy in range(0, h_b):
			if dx >= 12 and dy >= 3 and dy <= 5:
				continue  # swallowtail notch
			st.put_g(fx - dx, u_y + 54 - dy, fz, st.mats.ribbon if dy != 0 else &"gold", 0 if dy > 0 else 1)

	st.door_world_pos = st.wp(58, g_y, z1)
	st.floors = [
		{id = &"ground", name = &"guardroom", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 3, st.origin.z + z0 + 3, x1 - x0 - 5, z1 - z0 - 5), rooms = [&"guardroom"]},
		{id = &"upper", name = &"wall_walk", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + x0 + 1, st.origin.z + z0 + 1, x1 - x0 - 1, z1 - z0 - 1), rooms = [&"tower_level", &"wall_walk"]},
	]
	st.add_slot(&"work", &"watchtower_guard_post", st.wp(58, g_y, 68), &"ground", &"guardroom", Vector3i(0, 0, 1))
	st.add_slot(&"work", &"watchtower_lookout", st.wp(62, u_y, 64), &"upper", &"wall_walk", Vector3i(0, 0, 1), &"beacon_cage")
	st.add_slot(&"sleep", &"watchtower_watch_cot", st.wp(can_x0 + 15, u_y, can_z0 + 10), &"upper", &"tower_level", Vector3i(-1, 0, 0))
	st.cutaway_y = 36


# ===================================================================== 2. LOCKUP

static func _build_lockup(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var fl_g: StringName = &"dflag"
	var x0 := 22
	var x1 := 90
	var z0 := 14
	var z1 := 64
	var g_y := 5
	var ceil_y := 45  # clear headroom = 40 vox >= 32!

	# Cobbled civic forecourt + approach path
	st.paint_path(14, z1 + 1, 98, st.lot.z - 4, st.mats.cobble)

	# Heavy stone lock-up box foundation & walls (3 vox thick!)
	st.fill_stone_box(Vector3i(x0, -6, z0), Vector3i(x1, g_y - 1, z1), st_g)
	st.fill_box_g(Vector3i(x0 + 3, g_y - 1, z0 + 3), Vector3i(x1 - 3, g_y - 1, z1 - 3), fl_g, -1)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x1, ceil_y, z0 + 2), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z1 - 2), Vector3i(x1, ceil_y, z1), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x0 + 2, ceil_y, z1), st_g)
	st.fill_stone_box(Vector3i(x1 - 2, g_y, z0), Vector3i(x1, ceil_y, z1), st_g)
	# Heavy corner quoins
	for cx: int in [x0 - 1, x1 - 2]:
		for cz: int in [z0 - 1, z1 - 2]:
			st.fill_stone_box(Vector3i(cx, 0, cz), Vector3i(cx + 3, ceil_y + 1, cz + 3), st_g)

	# Pitched stone/slate roof over lock-up (flat stone ceiling slab at ceil_y, pitched eaves above!)
	st.fill_stone_box(Vector3i(x0, ceil_y, z0), Vector3i(x1, ceil_y + 1, z1), st_g)
	var roof_g: StringName = &"slate" if not bool(st.prof.is_underground) else &"drock"
	var mid_z := (z0 + z1) / 2
	for step in 28:
		var ry := ceil_y + 2 + step
		var rz0 := z0 - 4 + step
		var rz1 := z1 + 4 - step
		if rz0 > rz1:
			break
		st.fill_box_g(Vector3i(x0 - 4, ry, rz0), Vector3i(x1 + 4, ry, rz0 + 1), roof_g, step % 2)
		st.fill_box_g(Vector3i(x0 - 4, ry, rz1 - 1), Vector3i(x1 + 4, ry, rz1), roof_g, step % 2)
		# Stone gable end fill
		st.fill_stone_box(Vector3i(x0, ry, rz0 + 1), Vector3i(x0 + 2, ry, rz1 - 1), st_g)
		st.fill_stone_box(Vector3i(x1 - 2, ry, rz0 + 1), Vector3i(x1, ry, rz1 - 1), st_g)
	# Roof ridge cap & iron bell finial
	st.fill_box_g(Vector3i(x0 - 4, ceil_y + 30, mid_z - 1), Vector3i(x1 + 4, ceil_y + 31, mid_z + 1), &"sridge", 0)

	# Narrow iron-barred slit windows on south facade flanking door + west/east walls
	for wx: int in [33, 79]:
		st.clear_box(Vector3i(wx - 2, g_y + 16, z1 - 2), Vector3i(wx + 2, g_y + 26, z1))
		for bx: int in [wx - 1, wx + 1]:
			st.fill_box_g(Vector3i(bx, g_y + 16, z1 - 1), Vector3i(bx, g_y + 26, z1 - 1), &"iron", 0)
		st.fill_box_g(Vector3i(wx - 2, g_y + 21, z1 - 1), Vector3i(wx + 2, g_y + 21, z1 - 1), &"iron", 0)
	for side_x: int in [x0, x1 - 2]:
		st.clear_box(Vector3i(side_x, g_y + 18, 28), Vector3i(side_x + 2, g_y + 27, 34))
		for bz: int in [30, 32]:
			st.fill_box_g(Vector3i(side_x + 1, g_y + 18, bz), Vector3i(side_x + 1, g_y + 27, bz), &"iron", 0)

	# South iron-framed arched door (cx=56, clear 15 x 34 -> D1!) + entry steps
	carve_stone_arch_door(st, 56, g_y, z1 - 2, z1, 7, 34, st_g, true)
	build_entry_steps(st, 56, z1, 9, g_y, st_g)

	# Interior Iron-Barred Cell Partition along lz=40 with wide 16 x 34 open iron cell gate centered at lx=56!
	for lx in range(x0 + 3, x1 - 2):
		if lx >= 48 and lx <= 64:
			continue  # wide open cell portal for cell corridor walkthrough!
		if posmod(lx, 4) == 0:
			st.fill_box_g(Vector3i(lx, g_y, 40), Vector3i(lx, ceil_y - 1, 40), &"iron", 0)
		st.put_g(lx, g_y + 10, 40, &"iron", 0)
		st.put_g(lx, g_y + 24, 40, &"iron", 0)
		st.put_g(lx, g_y + 34, 40, &"iron", 0)
	# Overhead transom iron header above open cell portal (at g_y + 34 .. ceil_y - 1 -> 34 vox clear!)
	st.fill_box_g(Vector3i(48, g_y + 34, 40), Vector3i(64, g_y + 35, 40), &"iron", 0)
	for lx in range(50, 64, 4):
		st.fill_box_g(Vector3i(lx, g_y + 36, 40), Vector3i(lx, ceil_y - 1, 40), &"iron", 0)
	# Open cell gate leaf folded flush east of portal
	for y in range(g_y, g_y + 33):
		for dz in range(0, 6):
			if y == g_y + 4 or y == g_y + 18 or y == g_y + 32 or dz == 0 or dz == 5:
				st.put_g(65, y, 41 + dz, &"iron", 1)

	# Front corridor guard station (east side) + cold cell furnishings (north gaol_cell)
	st.kit.table(st.wp(72, g_y, 48), 12, 10, 12)
	st.kit.stool(st.wp(68, g_y, 52))
	st.kit.candle(st.wp(76, g_y + 12, 52), 3)
	# Inside gaol_cell: pallet cot (NW), chalk tally marks on north wall, chamber pot (NE)
	pallet_bed(st, x0 + 4, g_y, z0 + 4, true, true)
	for k in 7:
		st.fill_box_g(Vector3i(36 + k * 2, g_y + 14, z0 + 3), Vector3i(36 + k * 2, g_y + 19, z0 + 3), &"chalk", 0)
	st.kit.barrel(st.wp(x1 - 9, g_y, z0 + 6), 2, 5)
	ceiling_lantern(st, 56, ceil_y - 1, 28, g_y, true)
	ceiling_lantern(st, 56, ceil_y - 1, 52, g_y, false)

	# Exterior civic forecourt: Stocks + Pillory (SW) & Proclamation Notice Board (SE)
	st.place_op(&"stocks", Vector3i(32, 0, 86), {facing = Vector3i(0, 0, 1)})
	st.place_op(&"notice_board", Vector3i(84, 0, 84), {facing = Vector3i(0, 0, 1)})

	st.door_world_pos = st.wp(56, g_y, z1)
	st.anchors[&"cell_center"] = st.wp(56, g_y, 28)
	st.floors = [
		{id = &"ground", name = &"gaol_cell", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 3, st.origin.z + z0 + 3, x1 - x0 - 5, z1 - z0 - 5), rooms = [&"guardroom", &"gaol_cell"]},
	]
	st.add_slot(&"work", &"lockup_gaoler_desk", st.wp(58, g_y, 52), &"ground", &"guardroom", Vector3i(1, 0, 0))
	st.add_slot(&"prisoner", &"lockup_cell_inmate", st.wp(56, g_y, 28), &"ground", &"gaol_cell", Vector3i(0, 0, 1))
	st.add_slot(&"sleep", &"lockup_cell_cot", st.wp(44, g_y, 31), &"ground", &"gaol_cell", Vector3i(-1, 0, 0))
	st.cutaway_y = 32


# ===================================================================== 3. PALISADE

static func _build_palisade(st: _BuildState) -> void:
	st.fill_ground_pad()
	var tim_g: StringName = st.mats.timber
	var plk_g: StringName = st.mats.plank
	var bark_g: StringName = st.mats.bark
	var sub_g: StringName = st.mats.sub
	var hedge_mode: bool = str(st.plan.variant) == "hedge_bank"
	var u_y := 40  # wall_walk stand height (deck top at 39, underside 38 -> 38 vox gate headroom!)
	if str(st.plan.variant) == "plain":
		# A plain run of a town's stockade between its gates (SettlementTown's rings): the stake wall end to end, 8 m.
		st.place_op(&"palisade_wall", Vector3i(64, 0, 54), {facing = Vector3i(0, 0, 1), half_w = 63, height = 42, stake_mode = false})
		st.door_world_pos = st.wp(64, 0, 56)
		st.floors = [{id = &"ground", name = &"stockade", y = st.origin.y, rect = Rect2i(st.origin.x + 4, st.origin.z + 40, 120, 30), rooms = [&"stockade"]}]
		st.cutaway_y = 48
		return

	if str(st.plan.variant) == "road":
		# A town's gate on a high road (SettlementTown's rings): 3.5 m between the posts and 3.6 m under the beam, so a
		# rider and a loaded wain pass; the leaves stand open against the stockade, a watch brattice sits on the beam.
		const LO := 36
		const HI := 92
		const BEAM := 58
		st.place_op(&"palisade_wall", Vector3i(16, 0, 54), {facing = Vector3i(0, 0, 1), half_w = 15, height = 42, stake_mode = false})
		st.place_op(&"palisade_wall", Vector3i(112, 0, 54), {facing = Vector3i(0, 0, 1), half_w = 15, height = 42, stake_mode = false})
		for px: int in [LO - 6, HI]:
			st.fill_timber_box(Vector3i(px, -4, 50), Vector3i(px + 6, BEAM + 30, 58), true, bark_g)
			for hy: int in [14, 40, 72]:
				st.fill_box_g(Vector3i(px, hy, 59), Vector3i(px + 6, hy + 1, 59), &"iron", 0)      # theme-lint: ok (palette group id, as the pieces beside it)
			# A raking strut inside, foot out from the wall.
			for k in 24:
				st.fill_timber_box(Vector3i(px + 2, k, 26 + k), Vector3i(px + 4, k + 3, 27 + k), true, tim_g)
		st.fill_timber_box(Vector3i(LO - 8, BEAM, 50), Vector3i(HI + 8, BEAM + 5, 58), false, bark_g)
		# Knee braces under the beam, clear of a rider's head in the middle.
		for k2 in 12:
			st.fill_timber_box(Vector3i(LO + 1 + k2, BEAM - 12 + k2, 52), Vector3i(LO + 3 + k2, BEAM - 9 + k2, 56), true, tim_g)
			st.fill_timber_box(Vector3i(HI - 3 - k2, BEAM - 12 + k2, 52), Vector3i(HI - 1 - k2, BEAM - 9 + k2, 56), true, tim_g)
		# The brattice: a boarded breast with a gap to look through, and a little shingled roof over it.
		st.fill_timber_box(Vector3i(LO, BEAM + 6, 56), Vector3i(HI, BEAM + 15, 57), true, plk_g)
		st.fill_timber_box(Vector3i(LO - 8, BEAM + 31, 50), Vector3i(HI + 8, BEAM + 33, 58), false, bark_g)
		for r in 9:
			st.fill_box_g(Vector3i(LO - 10, BEAM + 33 + r, 44 + r), Vector3i(HI + 10, BEAM + 34 + r, 45 + r), plk_g, -1)
			st.fill_box_g(Vector3i(LO - 10, BEAM + 33 + r, 63 - r), Vector3i(HI + 10, BEAM + 34 + r, 64 - r), plk_g, -1)
		st.fill_box_g(Vector3i(LO - 10, BEAM + 42, 53), Vector3i(HI + 10, BEAM + 43, 55), plk_g, -1)
		# The leaves, folded right back flat along the stockade: a road may cross the gate slantwise, and a leaf left
		# standing inward stopped a rider.
		for lx: int in [LO - 32, HI + 7]:
			st.fill_timber_box(Vector3i(lx, 1, 46), Vector3i(lx + 25, 46, 47), true, plk_g)
			for hy2: int in [8, 36]:
				st.fill_box_g(Vector3i(lx, hy2, 45), Vector3i(lx + 25, hy2 + 1, 45), &"iron", 0)      # theme-lint: ok (palette group id, as the pieces beside it)
		wall_banner(st, LO - 3, 46, 59, 3, 18, st.mats.ribbon, &"gold")      # theme-lint: ok (palette group id, as the pieces beside it)
		wall_banner(st, HI + 3, 46, 59, 3, 18, st.mats.ribbon, &"gold")      # theme-lint: ok (palette group id, as the pieces beside it)
		st.add_light(Vector3(st.wp(LO + 4, 40, 62)), &"FIRE", 1.4, 6.5)
		st.door_world_pos = st.wp(64, 0, 56)
		st.anchors[&"gate_north"] = st.wp(64, 0, 36)
		st.anchors[&"gate_south"] = st.wp(64, 0, 96)
		st.floors = [{id = &"ground", name = &"gate_passage", y = st.origin.y, rect = Rect2i(st.origin.x + LO, st.origin.z + 28, HI - LO, 60), rooms = [&"gate_passage"]}]
		st.add_slot(&"work", &"palisade_gate_guard", st.wp(LO + 8, 0, 34), &"ground", &"gate_passage", Vector3i(0, 0, 1))
		st.cutaway_y = 48
		return
	if str(st.plan.variant) == "town":
		# The gate a road runs through (SettlementCity): two log towers, a way a rider and a laden cart pass, a walk over it.
		for wx: int in [17, 111]:
			st.place_op(&"palisade_wall", Vector3i(wx, 0, 54), {facing = Vector3i(0, 0, 1), half_w = 16, height = 42, stake_mode = false})
		for gx: int in [28, 88]:
			for px: int in [gx, gx + 8]:
				for pz: int in [44, 58]:
					st.fill_timber_box(Vector3i(px, -4, pz), Vector3i(px + 4, 84, pz + 4), true, bark_g)
			st.fill_timber_box(Vector3i(gx, 0, 48), Vector3i(gx + 12, 56, 58), true, bark_g)
			st.fill_timber_box(Vector3i(gx, 82, 44), Vector3i(gx + 12, 84, 62), false, tim_g)
			for ry in range(0, 14):                              # a steep little roof on each
				st.fill_timber_box(Vector3i(gx - 3 + ry / 2, 85 + ry, 41 + ry), Vector3i(gx + 15 - ry / 2, 85 + ry, 65 - ry), false, plk_g)
		st.fill_timber_box(Vector3i(28, 57, 44), Vector3i(100, 60, 61), false, tim_g)
		for lx2 in range(28, 101):
			if posmod(lx2, 9) < 6:
				st.fill_timber_box(Vector3i(lx2, 61, 59), Vector3i(lx2, 74, 61), true, bark_g)
		# No boards in the way: the town's street runs through (RegionSites._gate_ways). A slab of planks here hung over the road.
		for leaf: int in [41, 87]:                               # the leaves stand open along the way
			st.fill_timber_box(Vector3i(leaf, 0, 20), Vector3i(leaf, 46, 44), true, plk_g)
			for hy: int in [8, 36]:
				st.fill_box_g(Vector3i(leaf, hy, 20), Vector3i(leaf, hy + 1, 44), &"iron", 0)
		st.door_world_pos = st.wp(64, 0, 56)
		st.floors = [{id = &"ground", name = &"stockade", y = st.origin.y, rect = Rect2i(st.origin.x + 42, st.origin.z + 20, 44, 60), rooms = [&"stockade"]}]
		st.cutaway_y = 48
		return

	# Outer dry defensive ditch along south front (lz=74..92, y=-5..-1), crossed by flush 24-vox timber bridge (lx=50..74)!
	for lz in range(74, 93):
		for lx in range(4, st.lot.x - 4):
			if lx >= 50 and lx <= 74:
				continue
			st.clear_box(Vector3i(lx, -4, lz), Vector3i(lx, 0, lz))
			st.put_g(lx, -5, lz, sub_g, 0)
	# Flush timber causeway bridge spanning ditch (lx=50..74, lz=72..94, top y=-1 flush with ground y=0!)
	for lz in range(72, 95):
		for lx in range(50, 75):
			var curb := lx == 50 or lx == 74
			st.put_g(lx, -1, lz, tim_g if curb else plk_g, 0 if curb else -1)
			st.put_g(lx, -2, lz, tim_g, 1)
			if curb and posmod(lz, 6) == 0:
				st.fill_timber_box(Vector3i(lx, 0, lz), Vector3i(lx, 10, lz), true, tim_g)
	# Inner & outer roadway paths
	st.paint_path(52, 6, 72, 71)
	st.paint_path(52, 95, 72, st.lot.z - 2)

	# Left & right palisade wall wings (M5Ops.palisade_wall at lz=54)
	st.place_op(&"palisade_wall", Vector3i(25, 0, 54), {facing = Vector3i(0, 0, 1), half_w = 21, height = 42, stake_mode = false})
	st.place_op(&"palisade_wall", Vector3i(99, 0, 54), {facing = Vector3i(0, 0, 1), half_w = 21, height = 42, stake_mode = false})
	if hedge_mode:
		# Deepwood thorn-hedge earth bank reinforcement along outer palisade foot
		st.fill_box_g(Vector3i(6, 0, 56), Vector3i(44, 9, 62), st.mats.leaf, -1)
		st.fill_box_g(Vector3i(80, 0, 56), Vector3i(118, 9, 62), st.mats.leaf, -1)

	# Gatehouse stout oak piers (lx=46..50 & 74..78, lz=42..58) -> crystal-clear 23-vox gate opening (51..73)!
	# Stop inner piers cleanly under catwalk deck (u_y-2) so the upper fighting wall-walk is 100% continuous!
	for gx0: int in [46, 74]:
		st.fill_timber_box(Vector3i(gx0, -4, 42), Vector3i(gx0 + 4, u_y - 2, 58), true, bark_g)
		st.fill_timber_box(Vector3i(gx0, u_y, 54), Vector3i(gx0 + 4, u_y + 18, 58), true, bark_g)
		st.fill_box_g(Vector3i(gx0, 14, 58), Vector3i(gx0 + 4, 16, 59), &"iron", 0)
		st.fill_box_g(Vector3i(gx0, 32, 58), Vector3i(gx0 + 4, 34, 59), &"iron", 0)
	# Open double timber gate leaves swung neatly back inside gatehouse cheeks (lx=51 & 73, lz=43..52 -> 21-vox clear passage!)
	for lx: int in [51, 73]:
		st.fill_timber_box(Vector3i(lx, 0, 43), Vector3i(lx, 34, 52), true, plk_g)
		for hy: int in [8, 26]:
			st.fill_box_g(Vector3i(lx, hy, 43), Vector3i(lx, hy + 1, 52), &"iron", 0)

	# Overhead timber wall-walk fighting catwalk (lx=10..114, lz=38..53, deck at y=38..39 -> stand u_y=40, gate clearance = 38 vox!)
	st.fill_timber_box(Vector3i(10, u_y - 2, 38), Vector3i(114, u_y - 2, 53), false, tim_g)
	st.fill_box_g(Vector3i(10, u_y - 1, 38), Vector3i(114, u_y - 1, 53), plk_g, -1)
	# Grounded timber support bents under catwalk wings (clear of gate opening & rear stair!)
	for px: int in [12, 26, 40, 84, 98, 112]:
		st.fill_timber_box(Vector3i(px, -2, 38), Vector3i(px + 2, u_y - 2, 40), true, tim_g)
	# Extended upper landing deck at east end of stair (lx=74..98, lz=11..38, y=38..39) grounded on posts
	st.fill_timber_box(Vector3i(74, u_y - 2, 11), Vector3i(98, u_y - 2, 38), false, tim_g)
	st.fill_box_g(Vector3i(74, u_y - 1, 11), Vector3i(98, u_y - 1, 38), plk_g, -1)
	for px: int in [75, 96]:
		st.fill_timber_box(Vector3i(px, -2, 11), Vector3i(px + 2, u_y - 2, 13), true, tim_g)

	# South battlement timber merlon breastwork along catwalk front (lz=54..55, y=40..56)
	for lx in range(10, 115):
		var mer := posmod(lx - 10, 10) < 6
		var mh := 16 if mer else 10
		st.fill_timber_box(Vector3i(lx, u_y, 54), Vector3i(lx, u_y + mh, 55), true, bark_g)
	# Rear safety rail seated directly ON the north edge of catwalk deck (lz=38 -> 100% grounded, 0 floaters!)
	for lx in range(10, 115):
		if lx >= 74 and lx <= 96:
			continue
		if posmod(lx - 10, 10) == 0:
			st.fill_timber_box(Vector3i(lx, u_y, 38), Vector3i(lx, u_y + 13, 38), true, tim_g)
		else:
			st.put_g(lx, u_y + 7, 38, plk_g, 1)
			st.put_g(lx, u_y + 13, 38, tim_g, 0)
	# Gatehouse gable frame posts & matte heraldic banners over the gate (y=40..72)
	for gx: int in [47, 75]:
		st.fill_timber_box(Vector3i(gx, u_y, 54), Vector3i(gx + 2, u_y + 34, 56), true, tim_g)
		wall_banner(st, gx + 1, 34, 59, 3, 14, st.mats.ribbon, &"gold")
	st.fill_timber_box(Vector3i(46, u_y + 34, 54), Vector3i(78, u_y + 36, 56), false, tim_g)

	# Rear 17-vox wide timber sentry stair climbing +X along lz=12..28 (leaving 13-vox wide courtyard lane lz=29..41!)
	# 10 risers x 4 = 40, 9 treads x going 5 = 45 vox (lx=29..73 -> foot_pos=24, top_pos=78 on landing!)
	var sl := build_straight_stair(st, st.origin.y, st.origin.y + u_y,
			st.origin.x + 29, st.origin.z + 12, 17, 1,
			st.origin.x + 6, st.origin.x + 116, st.origin.z + 6, st.origin.z + 32,
			&"ground", &"wall_walk", STAIR_GOING, false, false)
	st.anchors[&"stair"] = sl

	# East catwalk beacon cage + gate lanterns
	st.place_op(&"beacon_cage", Vector3i(104, u_y, 46), {facing = Vector3i(0, 0, 1)})
	st.add_light(Vector3(st.wp(62, 35, 58)), &"FIRE", 1.5, 6.5)

	st.door_world_pos = st.wp(62, 0, 56)
	st.anchors[&"gate_north"] = st.wp(62, 0, 36)
	st.anchors[&"gate_south"] = st.wp(62, 0, 96)
	st.floors = [
		{id = &"ground", name = &"gate_passage", y = st.origin.y, rect = Rect2i(st.origin.x + 18, st.origin.z + 28, 70, 70), rooms = [&"guardroom"]},
		{id = &"wall_walk", name = &"wall_walk", y = st.origin.y + u_y, rect = Rect2i(st.origin.x + 12, st.origin.z + 39, 100, 14), rooms = [&"wall_walk"]},
	]
	st.add_slot(&"work", &"palisade_gate_guard", st.wp(62, 0, 34), &"ground", &"guardroom", Vector3i(0, 0, 1))
	st.add_slot(&"work", &"palisade_wall_sentry", st.wp(62, u_y, 46), &"wall_walk", &"wall_walk", Vector3i(0, 0, 1))
	st.cutaway_y = 48


# ===================================================================== 4. EARTHWORK

static func _build_earthwork(st: _BuildState) -> void:
	st.fill_ground_pad()
	var tim_g: StringName = st.mats.timber
	var bark_g: StringName = st.mats.bark
	var bank_h := 16

	# Left & right earthwork rampart wings (M5Ops.rampart at lz=58 -> ditch lz=71..79, crest lz=50..62, rear ramp lz=35..49)
	st.place_op(&"rampart", Vector3i(25, 0, 58), {facing = Vector3i(0, 0, 1), half_w = 21, height = bank_h})
	st.place_op(&"rampart", Vector3i(99, 0, 58), {facing = Vector3i(0, 0, 1), half_w = 21, height = bank_h})

	# Central timber-revetted causeway sally-port (lx=48..76 -> 24-vox wide flat walkable cobbled passage!)
	st.paint_path(50, 8, 74, st.lot.z - 4, st.mats.cobble)
	# Heavy log-crib wing revetment walls retaining the cut ends of both earthen banks (lx=46..49 & 75..78)
	for rx0: int in [46, 75]:
		st.fill_timber_box(Vector3i(rx0, -4, 38), Vector3i(rx0 + 3, bank_h + 6, 68), false, bark_g)
		# Stout sally-port gate posts at front (lz=64..67) & rear (lz=42..45)
		st.fill_timber_box(Vector3i(rx0, -2, 64), Vector3i(rx0 + 3, 38, 67), true, tim_g)
	# High timber barrier header beam over sally-port at y=36..38 (36 vox clear opening -> >= 32 H1!)
	st.fill_timber_box(Vector3i(46, 36, 64), Vector3i(78, 38, 67), false, tim_g)
	wall_banner(st, 48, 34, 68, 2, 12, st.mats.ribbon, &"gold")
	wall_banner(st, 76, 34, 68, 2, 12, st.mats.ribbon, &"gold")

	# East rampart crest signal beacon & supply crate on west rampart inner court
	st.place_op(&"beacon_cage", Vector3i(104, bank_h, 55), {facing = Vector3i(0, 0, 1)})
	st.kit.crate(st.wp(28, 0, 22), Vector3i(7, 7, 7))
	st.kit.barrel(st.wp(38, 0, 22), 3, 7)

	st.door_world_pos = st.wp(62, 0, 66)
	st.floors = [
		{id = &"ground", name = &"causeway", y = st.origin.y, rect = Rect2i(st.origin.x + 14, st.origin.z + 10, 96, 26), rooms = [&"guardroom"]},
		{id = &"rampart", name = &"wall_walk", y = st.origin.y + bank_h, rect = Rect2i(st.origin.x + 8, st.origin.z + 50, 36, 13), rooms = [&"wall_walk"]},
	]
	st.add_slot(&"work", &"earthwork_sally_guard", st.wp(62, 0, 26), &"ground", &"guardroom", Vector3i(0, 0, 1))
	st.add_slot(&"work", &"earthwork_rampart_sentry", st.wp(26, bank_h, 56), &"rampart", &"wall_walk", Vector3i(0, 0, 1))
	st.cutaway_y = 32


# ===================================================================== 5. CHURCHYARD

static func _build_churchyard(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = st.mats.stone
	var tim_g: StringName = st.mats.timber
	var roof_g: StringName = st.mats.roof if not bool(st.prof.is_underground) else &"slate"
	var wx0 := 10
	var wx1 := 110
	var wz0 := 12
	var wz1 := 94

	# Central cobbled path + side walkways around grave rows
	st.paint_path(52, wz0 + 8, 68, st.lot.z - 2, st.mats.cobble)
	st.paint_path(22, 68, 98, 78, st.mats.cobble)

	# Low mossy stone churchyard boundary wall (y=-2..13) with south opening for lychgate (lx=46..74)
	for lx in range(wx0, wx1 + 1):
		st.fill_stone_box(Vector3i(lx, -2, wz0), Vector3i(lx, 12, wz0 + 2), st_g)
		st.put_g(lx, 13, wz0 + 1, st_g, 3)
		if lx < 45 or lx > 75:
			st.fill_stone_box(Vector3i(lx, -2, wz1 - 2), Vector3i(lx, 12, wz1), st_g)
			st.put_g(lx, 13, wz1 - 1, st_g, 3)
	for lz in range(wz0, wz1 + 1):
		st.fill_stone_box(Vector3i(wx0, -2, lz), Vector3i(wx0 + 2, 12, lz), st_g)
		st.fill_stone_box(Vector3i(wx1 - 2, -2, lz), Vector3i(wx1, 12, lz), st_g)

	# South Lychgate (M5Ops.lychgate -> 20 x 36 clear portal!)
	st.place_op(&"lychgate", Vector3i(60, 0, wz1 - 1), {facing = Vector3i(0, 0, 1)})

	# Neat grave rows on west & east lawns (M5Ops.grave_rows)
	st.place_op(&"grave_rows", Vector3i(32, 0, 54), {facing = Vector3i(0, 0, 1), count = 2, spacing = 16, seed = int(st.plan.seed) + 11})
	st.place_op(&"grave_rows", Vector3i(88, 0, 54), {facing = Vector3i(0, 0, 1), count = 2, spacing = 16, seed = int(st.plan.seed) + 29})
	st.place_op(&"grave_rows", Vector3i(88, 0, 32), {facing = Vector3i(0, 0, 1), count = 2, spacing = 16, seed = int(st.plan.seed) + 47})

	# Central weathered stone memorial cross at north end of path (lx=60, lz=26)
	st.fill_stone_box(Vector3i(54, 0, 20), Vector3i(66, 3, 32), &"cstone")
	st.fill_stone_box(Vector3i(57, 4, 23), Vector3i(63, 7, 29), &"cstone")
	st.fill_stone_box(Vector3i(59, 8, 25), Vector3i(61, 30, 27), &"cstone")
	st.fill_stone_box(Vector3i(54, 22, 25), Vector3i(66, 25, 27), &"cstone")

	# Ancient churchyard yew tree in NE corner (trunk lx=94, lz=20; canopy starts >= y+36 -> zero H1 violation!)
	var tx := 95
	var tz := 22
	for y in range(-2, 46):
		var rad := 4 if y < 8 else (3 if y < 34 else 2)
		for dz in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				if dx * dx + dz * dz <= rad * rad + 1:
					st.put_g(tx + dx, y, tz + dz, &"bark", -1)
	for y in range(36, 66):
		var dy := float(y - 50)
		var cr := sqrt(maxf(0.0, 225.0 - dy * dy * 0.9))
		var ri := int(cr)
		for dz in range(-ri, ri + 1):
			for dx in range(-ri, ri + 1):
				if dx * dx + dz * dz <= ri * ri:
					var wp_leaf := st.wp(tx + dx, y, tz + dz)
					if st.vol.get_voxel(wp_leaf.x, wp_leaf.y, wp_leaf.z) == 0:
						var n := VoxelVolume.hash3(tx + dx, y, tz + dz)
						if n > 0.24:
							st.put_g(tx + dx, y, tz + dz, &"pine", -1)

	# NW Gravedigger's open-front charnel/tool shed (lx=16..44, lz=16..38, headroom 36 vox!)
	st.fill_stone_box(Vector3i(16, -2, 16), Vector3i(44, 34, 18), st_g)
	st.fill_stone_box(Vector3i(16, -2, 16), Vector3i(18, 34, 38), st_g)
	st.fill_stone_box(Vector3i(42, -2, 16), Vector3i(44, 34, 38), st_g)
	st.fill_timber_box(Vector3i(16, 34, 36), Vector3i(44, 36, 38), false, tim_g)
	for step in 12:
		st.fill_box_g(Vector3i(15, 35 + step, 15 + step), Vector3i(45, 35 + step, 39 - step), roof_g, step % 2)
	st.kit.crate(st.wp(21, 0, 21), Vector3i(6, 6, 6))
	st.kit.barrel(st.wp(35, 0, 21), 3, 6)
	st.add_light(Vector3(st.wp(30, 32, 36)), &"LAMP", 1.1, 5.0)

	st.door_world_pos = st.wp(60, 0, wz1)
	st.floors = [
		{id = &"ground", name = &"churchyard", y = st.origin.y, rect = Rect2i(st.origin.x + 14, st.origin.z + 18, 92, 72), rooms = [&"churchyard"]},
	]
	st.add_slot(&"work", &"churchyard_gravedigger", st.wp(30, 0, 32), &"ground", &"churchyard", Vector3i(0, 0, 1))
	st.add_slot(&"shrine", &"churchyard_memorial_cross", st.wp(60, 0, 40), &"ground", &"churchyard", Vector3i(0, 0, -1))
	st.cutaway_y = 44


# ===================================================================== 6. CRYPT (dark + dungeon_entrance)

static func _build_crypt(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = &"cstone"
	var fl_g: StringName = &"dflag"
	var x0 := 20
	var x1 := 96
	var z0 := 14
	var z1 := 78
	var g_y := 4
	var ceil_y := 48  # clear headroom = 44 vox!

	st.paint_path(48, z1 + 1, 68, st.lot.z - 2, st.mats.cobble)

	# Heavy dark-stone mausoleum plinth & walls
	st.fill_stone_box(Vector3i(x0 - 2, -10, z0 - 2), Vector3i(x1 + 2, g_y - 1, z1 + 2), st_g)
	st.fill_box_g(Vector3i(x0 + 3, g_y - 1, z0 + 3), Vector3i(x1 - 3, g_y - 1, z1 - 3), fl_g, -1)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x1, ceil_y, z0 + 3), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z1 - 3), Vector3i(x1, ceil_y, z1), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x0 + 3, ceil_y, z1), st_g)
	st.fill_stone_box(Vector3i(x1 - 3, g_y, z0), Vector3i(x1, ceil_y, z1), st_g)
	# Exterior Gothic buttresses along west & east walls
	for bz: int in [z0 + 4, (z0 + z1) / 2, z1 - 6]:
		st.fill_stone_box(Vector3i(x0 - 3, 0, bz), Vector3i(x0 - 1, ceil_y - 4, bz + 4), st_g)
		st.fill_stone_box(Vector3i(x1 + 1, 0, bz), Vector3i(x1 + 3, ceil_y - 4, bz + 4), st_g)

	# Heavy vaulted stone-slab roof (flat ceiling underside at ceil_y, stepped stone ridge outside!)
	st.fill_stone_box(Vector3i(x0, ceil_y, z0), Vector3i(x1, ceil_y + 2, z1), st_g)
	var mid_x := (x0 + x1) / 2
	for step in 22:
		var ry := ceil_y + 3 + step
		var rx0 := x0 - 2 + step * 2
		var rx1 := x1 + 2 - step * 2
		if rx0 > rx1:
			break
		st.fill_stone_box(Vector3i(rx0, ry, z0 - 2), Vector3i(rx1, ry, z1 + 2), &"slate" if step % 2 == 0 else st_g)
	# Carved stone cross finials on south & north roof gables
	for gz: int in [z0, z1]:
		st.fill_box_g(Vector3i(mid_x - 1, ceil_y + 22, gz), Vector3i(mid_x + 1, ceil_y + 34, gz), st_g, 2)
		st.fill_box_g(Vector3i(mid_x - 4, ceil_y + 29, gz), Vector3i(mid_x + 4, ceil_y + 31, gz), st_g, 2)

	# South arched doorway (clear 17 x 36!) + front steps + twin COLD warding lamps
	carve_stone_arch_door(st, mid_x, g_y, z1 - 3, z1, 8, 36, st_g, true)
	build_entry_steps(st, mid_x, z1, 10, g_y, st_g)
	for lx: int in [mid_x - 14, mid_x + 14]:
		st.fill_stone_box(Vector3i(lx - 1, 0, z1 + 3), Vector3i(lx + 1, 20, z1 + 5), st_g)
		st.fill_box_g(Vector3i(lx - 1, 21, z1 + 3), Vector3i(lx + 1, 24, z1 + 5), &"iron", 0)
		st.put_g(lx, 22, z1 + 4, &"coldlamp", 0)
		st.put_g(lx, 23, z1 + 4, &"coldlamp", 0)
		st.add_light(Vector3(st.wp(lx, 23, z1 + 5)), &"COLD", 1.3, 5.5)

	# Interior West: Sarcophagus (lid ajar!) & East: recessed stone burial niches with bones!
	st.place_op(&"sarcophagus", Vector3i(35, g_y, 54), {facing = Vector3i(1, 0, 0), lid_ajar = true})
	for nz: int in [44, 58]:
		st.clear_box(Vector3i(x1 - 3, g_y + 6, nz - 5), Vector3i(x1 - 1, g_y + 12, nz + 5))
		st.fill_box_g(Vector3i(x1 - 2, g_y + 6, nz - 4), Vector3i(x1 - 1, g_y + 6, nz + 4), &"rag", 0)
		st.fill_box_g(Vector3i(x1 - 2, g_y + 7, nz - 3), Vector3i(x1 - 2, g_y + 8, nz + 2), &"bone", 1)
		st.fill_box_g(Vector3i(x1 - 3, g_y + 13, nz - 5), Vector3i(x1 - 1, g_y + 14, nz + 5), st_g, 2)

	# North Dungeon Entrance Descending Threshold (lx=46..70, lz=18..38): steps down g_y(4) -> 0 -> -4 into vaulted descent alcove!
	st.fill_stone_box(Vector3i(42, g_y, 32), Vector3i(45, ceil_y - 1, 36), st_g)
	st.fill_stone_box(Vector3i(71, g_y, 32), Vector3i(74, ceil_y - 1, 36), st_g)
	st.fill_stone_box(Vector3i(42, g_y + 36, 32), Vector3i(74, ceil_y - 1, 36), st_g)
	# Raised wrought-iron portcullis spikes tucked high at g_y+34..g_y+37 (headroom >= 34!)
	for px in range(47, 70, 3):
		st.fill_box_g(Vector3i(px, g_y + 34, 34), Vector3i(px, g_y + 36, 34), &"iron", 0)
	# Stepped stone descent: lz=32..36 stand y=0 (solid -1), lz=18..31 stand y=-4 (solid -5)!
	st.clear_box(Vector3i(46, 0, 32), Vector3i(70, g_y + 33, 36))
	st.fill_box_g(Vector3i(46, -1, 32), Vector3i(70, -1, 36), fl_g, 0)
	st.clear_box(Vector3i(46, -4, 18), Vector3i(70, g_y + 33, 31))
	st.fill_box_g(Vector3i(46, -5, 18), Vector3i(70, -5, 31), fl_g, 1)
	# Dark iron-barred subterranean sealed gate flat against north back wall (lz=18)
	for px in range(49, 68, 3):
		st.fill_box_g(Vector3i(px, -4, 18), Vector3i(px, 28, 18), &"iron", 0)
	st.fill_box_g(Vector3i(48, 8, 18), Vector3i(68, 9, 18), &"iron", 0)
	st.fill_box_g(Vector3i(48, 22, 18), Vector3i(68, 23, 18), &"iron", 0)
	ceiling_lantern(st, mid_x, ceil_y - 1, 56, g_y, true)
	ceiling_lantern(st, mid_x, ceil_y - 1, 25, g_y, true)

	# Dark anchors for strict gore isolation!
	st.register_dark_anchor(&"crypt_sarcophagus_floor", &"floor_stain", Vector3i(42, g_y - 1, 48), Vector3i(52, g_y - 1, 60), Vector3i(47, g_y - 1, 54))
	st.register_dark_anchor(&"crypt_threshold_stain", &"floor_stain", Vector3i(52, -5, 20), Vector3i(64, -5, 28), Vector3i(58, -5, 24))

	st.door_world_pos = st.wp(mid_x, g_y, z1)
	st.anchors[&"dungeon_portal"] = st.wp(mid_x, -4, 24)
	st.floors = [
		{id = &"ground", name = &"crypt_vault", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 4, st.origin.z + 38, x1 - x0 - 8, z1 - 42), rooms = [&"crypt_vault"]},
		{id = &"descent", name = &"dungeon_threshold", y = st.origin.y - 4, rect = Rect2i(st.origin.x + 46, st.origin.z + 18, 25, 14), rooms = [&"crypt_vault"]},
	]
	st.add_slot(&"work", &"crypt_keeper", st.wp(74, g_y, 58), &"ground", &"crypt_vault", Vector3i(-1, 0, 0))
	st.add_slot(&"shrine", &"crypt_sarcophagus_rite", st.wp(52, g_y, 54), &"ground", &"crypt_vault", Vector3i(-1, 0, 0), &"sarcophagus")
	st.add_slot(&"dungeon_entrance", &"crypt_descent_threshold", st.wp(mid_x, -4, 24), &"descent", &"crypt_vault", Vector3i(0, 0, -1))
	st.cutaway_y = 32


# ===================================================================== 7. BARROW (dark + dungeon_entrance)

static func _build_barrow(st: _BuildState) -> void:
	st.fill_ground_pad()
	var top_g: StringName = st.mats.ground
	var sub_g: StringName = st.mats.sub
	var st_g: StringName = &"cstone"
	var moss_g: StringName = st.mats.moss
	var cx := 60
	var cz := 48
	var is_ship: bool = str(st.plan.variant) == "ship_barrow"

	st.paint_path(50, 76, 70, st.lot.z - 2)

	# Elliptical grassy earth-and-turf burial mound (rx=44, rz=34, peak height=52)
	for lz in range(12, 86):
		for lx in range(14, 106):
			var dx := float(lx - cx) / 44.0
			var dz := float(lz - cz) / 34.0
			var d2 := dx * dx + dz * dz
			if d2 <= 1.0:
				var h := int(52.0 * sqrt(maxf(0.0, 1.0 - d2)))
				if h >= 1:
					for y in range(0, h):
						var is_top := y >= h - 2
						st.put_g(lx, y, lz, (moss_g if (lx + lz) % 5 == 0 else top_g) if is_top else sub_g, -1)

	# Standing kerb-stone ring around base of mound (skip south portal mouth lx=46..74!)
	for i in 16:
		var ang := float(i) * TAU / 16.0
		var kx := cx + int(cos(ang) * 45.0)
		var kz := cz + int(sin(ang) * 35.0)
		if kz > cz + 20 and absi(kx - cx) < 16:
			continue
		var kh := 12 + posmod(i * 5 + int(st.plan.seed), 8)
		st.fill_stone_box(Vector3i(kx - 2, -2, kz - 2), Vector3i(kx + 2, kh, kz + 2), st_g)
	if is_ship:
		# Pine-upland / Fjordfolk ship-barrow prow monoliths flanking south forecourt!
		st.fill_stone_box(Vector3i(32, -2, 84), Vector3i(37, 26, 89), st_g)
		st.fill_stone_box(Vector3i(83, -2, 84), Vector3i(88, 26, 89), st_g)
	else:
		# Twin flanking standing dolmen stones at south approach
		st.fill_stone_box(Vector3i(38, -2, 86), Vector3i(42, 20, 90), st_g)
		st.fill_stone_box(Vector3i(78, -2, 86), Vector3i(82, 20, 90), st_g)

	# Hollow out spacious drystone barrow burial chamber (lx=36..84, lz=26..66, floor y=0, slab ceiling y=38 -> 38 vox headroom!)
	st.clear_box(Vector3i(36, 0, 26), Vector3i(84, 37, 66))
	# Drystone floor flags, lined walls & heavy monolithic ceiling slabs (ensure mound roof stays solidly connected!)
	st.fill_box_g(Vector3i(35, -1, 25), Vector3i(85, -1, 67), &"dflag", -1)
	st.fill_stone_box(Vector3i(33, -1, 23), Vector3i(35, 39, 69), st_g)
	st.fill_stone_box(Vector3i(85, -1, 23), Vector3i(87, 39, 69), st_g)
	st.fill_stone_box(Vector3i(33, -1, 23), Vector3i(87, 39, 25), st_g)
	st.fill_stone_box(Vector3i(33, -1, 67), Vector3i(87, 39, 69), st_g)
	st.fill_stone_box(Vector3i(33, 38, 23), Vector3i(87, 40, 69), st_g)

	# South Megalithic Passage-Grave Portal (lx=50..70, lz=67..86, clear 18 x 36 passage!)
	st.clear_box(Vector3i(51, 0, 66), Vector3i(69, 35, 92))
	st.fill_box_g(Vector3i(50, -1, 66), Vector3i(70, -1, 88), &"dflag", -1)
	# Heavy rough-stone side orthostats & monumental lintel capstone (y=36..41)
	st.fill_stone_box(Vector3i(46, -2, 67), Vector3i(50, 36, 86), st_g)
	st.fill_stone_box(Vector3i(70, -2, 67), Vector3i(74, 36, 86), st_g)
	st.fill_stone_box(Vector3i(44, 36, 66), Vector3i(76, 41, 88), st_g)

	# Chamber interior: Carved knight Sarcophagus (west bay), glowing fungus/cold torches, north dark rune portal!
	st.place_op(&"sarcophagus", Vector3i(46, 0, 44), {facing = Vector3i(1, 0, 0), lid_ajar = false})
	# North inner dungeon-threshold stone frame (lx=52..68, lz=25..28)
	st.fill_stone_box(Vector3i(49, 0, 25), Vector3i(51, 36, 28), st_g)
	st.fill_stone_box(Vector3i(69, 0, 25), Vector3i(71, 36, 28), st_g)
	st.fill_box_g(Vector3i(52, 0, 25), Vector3i(68, 34, 25), &"dark", 0)
	# Glowing subterranean fungus clusters on flanking plinths (STYLE L1 cool glow!)
	for fx: int in [42, 78]:
		st.fill_stone_box(Vector3i(fx - 2, 0, 32), Vector3i(fx + 2, 4, 36), st_g)
		st.fill_box_g(Vector3i(fx - 1, 5, 33), Vector3i(fx + 1, 6, 35), &"fungus", 0)
		st.add_light(Vector3(st.wp(fx, 8, 34)), &"FUNGUS", 1.3, 6.0)
	# Portal cold lantern high under lintel (y=33..35 -> wait: floor=0, keep bottom >= 34!)
	st.fill_box_g(Vector3i(59, 34, 82), Vector3i(61, 35, 84), &"iron", 0)
	st.put_g(60, 34, 83, &"coldlamp", 0)
	st.add_light(Vector3(st.wp(60, 33, 83)), &"COLD", 1.2, 6.0)

	# Dark anchors for strict gore isolation!
	st.register_dark_anchor(&"barrow_offering_floor", &"floor_stain", Vector3i(56, -1, 40), Vector3i(68, -1, 50), Vector3i(62, -1, 45))
	st.register_dark_anchor(&"barrow_portal_stain", &"floor_stain", Vector3i(54, -1, 28), Vector3i(66, -1, 35), Vector3i(60, -1, 31))

	st.door_world_pos = st.wp(cx, 0, 84)
	st.anchors[&"dungeon_portal"] = st.wp(cx, 0, 32)
	st.floors = [
		{id = &"ground", name = &"crypt_vault", y = st.origin.y, rect = Rect2i(st.origin.x + 36, st.origin.z + 26, 48, 40), rooms = [&"crypt_vault"]},
	]
	st.add_slot(&"shrine", &"barrow_burial_plinth", st.wp(64, 0, 46), &"ground", &"crypt_vault", Vector3i(-1, 0, 0), &"sarcophagus")
	st.add_slot(&"dungeon_entrance", &"barrow_chamber_threshold", st.wp(cx, 0, 32), &"ground", &"crypt_vault", Vector3i(0, 0, -1))
	st.add_slot(&"lair", &"barrow_guardian_spot", st.wp(74, 0, 56), &"ground", &"crypt_vault", Vector3i(0, 0, 1))
	st.cutaway_y = 26


# ===================================================================== 8. OSSUARY (dark + dungeon_entrance)

static func _build_ossuary(st: _BuildState) -> void:
	st.fill_ground_pad()
	var st_g: StringName = &"cstone"
	var fl_g: StringName = &"dflag"
	var x0 := 20
	var x1 := 96
	var z0 := 14
	var z1 := 76
	var g_y := 4
	var ceil_y := 48
	var mid_x := (x0 + x1) / 2

	st.paint_path(48, z1 + 1, 68, st.lot.z - 2, st.mats.cobble)

	# Charnel chapel heavy stone shell
	st.fill_stone_box(Vector3i(x0 - 2, -8, z0 - 2), Vector3i(x1 + 2, g_y - 1, z1 + 2), st_g)
	st.fill_box_g(Vector3i(x0 + 3, g_y - 1, z0 + 3), Vector3i(x1 - 3, g_y - 1, z1 - 3), fl_g, -1)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x1, ceil_y, z0 + 3), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z1 - 3), Vector3i(x1, ceil_y, z1), st_g)
	st.fill_stone_box(Vector3i(x0, g_y, z0), Vector3i(x0 + 3, ceil_y, z1), st_g)
	st.fill_stone_box(Vector3i(x1 - 3, g_y, z0), Vector3i(x1, ceil_y, z1), st_g)

	# Exterior facade skull niches flanking south portal!
	for nx: int in [34, 82]:
		st.clear_box(Vector3i(nx - 5, g_y + 10, z1 - 1), Vector3i(nx + 5, g_y + 24, z1))
		st.fill_box_g(Vector3i(nx - 4, g_y + 11, z1 - 2), Vector3i(nx + 4, g_y + 23, z1 - 2), &"dark", 0)
		for row in 2:
			var sy := g_y + 12 + row * 6
			for sx: int in [nx - 3, nx + 1]:
				st.fill_box_g(Vector3i(sx, sy, z1 - 1), Vector3i(sx + 2, sy + 3, z1 - 1), &"bone", 1)
				st.put_g(sx, sy + 1, z1 - 1, &"dark", 0)
				st.put_g(sx + 2, sy + 1, z1 - 1, &"dark", 0)

	# Steep dark slate roof + iron ossuary cross finial
	st.fill_stone_box(Vector3i(x0, ceil_y, z0), Vector3i(x1, ceil_y + 1, z1), st_g)
	for step in 22:
		var ry := ceil_y + 2 + step
		var rx0 := x0 - 3 + step * 2
		var rx1 := x1 + 3 - step * 2
		if rx0 > rx1:
			break
		st.fill_box_g(Vector3i(rx0, ry, z0 - 2), Vector3i(rx1, ry, z1 + 2), &"slate", step % 2)
		st.fill_stone_box(Vector3i(rx0 + 2, ry, z0), Vector3i(rx1 - 2, ry, z0 + 2), st_g)
		st.fill_stone_box(Vector3i(rx0 + 2, ry, z1 - 2), Vector3i(rx1 - 2, ry, z1), st_g)
	st.fill_box_g(Vector3i(mid_x, ceil_y + 22, z1), Vector3i(mid_x, ceil_y + 34, z1), &"iron", 0)
	st.fill_box_g(Vector3i(mid_x - 3, ceil_y + 30, z1), Vector3i(mid_x + 3, ceil_y + 30, z1), &"iron", 0)

	# South arched doorway (clear 17 x 36!) + front steps
	carve_stone_arch_door(st, mid_x, g_y, z1 - 3, z1, 8, 36, st_g, true)
	build_entry_steps(st, mid_x, z1, 10, g_y, st_g)

	# Interior STYLE C6 skull_grid bone-masonry walls on north, west & east!
	st.place_op(&"skull_grid", Vector3i(mid_x, g_y, z0 + 6), {facing = Vector3i(0, 0, 1), half_w = 18, height = 34})
	st.place_op(&"skull_grid", Vector3i(x0 + 6, g_y, 48), {facing = Vector3i(1, 0, 0), half_w = 14, height = 34})
	st.place_op(&"skull_grid", Vector3i(x1 - 6, g_y, 48), {facing = Vector3i(-1, 0, 0), half_w = 14, height = 34})
	# Central carved stone reliquary altar facing south
	st.place_op(&"altar_stone", Vector3i(mid_x, g_y, 32), {facing = Vector3i(0, 0, 1)})
	# Pale COLD ossuary lanterns hung high >= 36 above floor
	ceiling_lantern(st, mid_x - 16, ceil_y - 1, 56, g_y, true)
	ceiling_lantern(st, mid_x + 16, ceil_y - 1, 56, g_y, true)

	# Dark anchors strictly around altar basin & front floor!
	st.register_dark_anchor(&"ossuary_altar_zone", &"ritual_altar", Vector3i(mid_x - 8, g_y - 1, 30), Vector3i(mid_x + 8, g_y + 15, 46), Vector3i(mid_x, g_y + 14, 32))
	st.register_dark_anchor(&"ossuary_charnel_drain", &"floor_stain", Vector3i(32, g_y - 1, 24), Vector3i(42, g_y - 1, 34), Vector3i(37, g_y - 1, 29))

	st.door_world_pos = st.wp(mid_x, g_y, z1)
	st.anchors[&"dungeon_portal"] = st.wp(36, g_y, 30)
	st.floors = [
		{id = &"ground", name = &"ossuary_gallery", y = st.origin.y + g_y, rect = Rect2i(st.origin.x + x0 + 8, st.origin.z + z0 + 8, x1 - x0 - 16, z1 - z0 - 12), rooms = [&"ossuary_gallery"]},
	]
	st.add_slot(&"shrine", &"ossuary_bone_altar", st.wp(mid_x, g_y, 47), &"ground", &"ossuary_gallery", Vector3i(0, 0, -1), &"altar_stone")
	st.add_slot(&"work", &"ossuary_gravedigger", st.wp(74, g_y, 58), &"ground", &"ossuary_gallery", Vector3i(-1, 0, 0))
	st.add_slot(&"dungeon_entrance", &"ossuary_vault_threshold", st.wp(36, g_y, 30), &"ground", &"ossuary_gallery", Vector3i(0, 0, -1))
	st.cutaway_y = 32
