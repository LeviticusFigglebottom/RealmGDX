class_name CaravanVoxelBuilder
extends RefCounted
## Deterministic 3D voxel builder for Physical Caravan Parties (`docs/GAME_PLAN.md` §7.3
## "Never cut: caravans as physical parties") natively inside `game/world/caravans/`.
##
## Exact 4 physical caravan assemblies (1/16 m voxel scale, 4-way cardinal facing):
##   1. `covered_trade_wagon`   — Canvas-hooped merchant wagon on cobblestone highway with spoked
##                                wooden wheels, cargo crates/barrels, hanging brass lantern & driver's box.
##   2. `armoured_bullion_cart` — Iron-banded treasury vault wagon at a carved road milestone with
##                                guild banner standard, riveted iron plates & guard footboards.
##   3. `pack_mule_train`       — Laden 3-mule pack convoy with strapped cargo panniers, iron-hooped
##                                water casks, woven saddle blankets & lead merchant trestle.
##   4. `roadside_camp_laager`  — Nighttime defensive wagon laager circling a glowing campfire brazier
##                                & cauldron tripod, timber tether post, tethered mule & sentry watch.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to the grounded pad at y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/waypoint/light transforms
##   - Compact 8-bit `VoxelPalette` strictly < 255 entries (`<= 210`)
##   - Walkable perimeter & camp clearances verified with real `RigActor` collision
##   - 100% deterministic via `RealmRng` & `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons)

const ALL_ASSEMBLIES: Array[StringName] = [
	&"covered_trade_wagon",
	&"armoured_bullion_cart",
	&"pack_mule_train",
	&"roadside_camp_laager",
]

const LOT_SIZES := {
	&"covered_trade_wagon":   Vector3i(112, 64, 96),
	&"armoured_bullion_cart": Vector3i(112, 72, 96),
	&"pack_mule_train":       Vector3i(120, 56, 96),
	&"roadside_camp_laager":  Vector3i(136, 72, 128),
}

const DEFAULT_BIOME := {
	&"covered_trade_wagon":   &"temperate_meadow",
	&"armoured_bullion_cart": &"temperate_meadow",
	&"pack_mule_train":       &"pine_upland",
	&"roadside_camp_laager":  &"mixed_forest",
}

const GROUND_PAD_DEPTH := 10

## Lean palette shade caps keeping the merged caravan palette strictly <= 210 / 255.
const _SHADE_CAPS := {
	&"wood": 3, &"plank": 3, &"oak": 3, &"doak": 3, &"goak": 2,
	&"cobble": 4, &"ashlar": 4, &"stone": 3, &"dstone": 2, &"found": 2,
	&"canvas": 3, &"rope": 2, &"iron": 2, &"paint": 2, &"rpaint": 3, &"dpaint": 2,
	&"grass": 3, &"path": 3, &"dirt": 3, &"pebble": 2, &"sand": 2, &"mud": 2, &"soil": 1,
	&"moss": 2, &"fern": 1, &"leaf": 2, &"oakleaf": 2, &"pine": 2, &"bush": 2, &"tuft": 1,
	&"bark": 2, &"pinebark": 2, &"trunk": 2, &"straw": 3, &"hay": 2, &"thatch": 2,
	&"whitewash": 2, &"ochre": 2, &"rosewash": 1, &"bluewash": 1, &"brick": 2, &"flint": 1,
	&"shingle": 2, &"slate": 2, &"sridge": 1, &"tile": 2, &"reedthatch": 1, &"pot": 2,
	&"plast": 2, &"rug": 3, &"linen": 2, &"ember": 2,
	&"skin": 1, &"hair": 2, &"tunic": 2, &"belt": 2, &"trous": 2, &"boot": 2,
	&"flower": 2, &"reed": 1, &"autumn": 1, &"granite": 2,
}

## Caravan-specific material groups (metals, heraldry, pack-mule coats, spices, warm brazier glow).
const _CARAVAN_EXTRA_GROUPS := [
	[&"brass",     ["#7a581c", "#b0862e", "#dca946"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"gold",      ["#b88e20", "#e6bc3e", "#ffe074"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"leather",   ["#6a4224", "#54321a", "#7e502d", "#3e2412"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"mulefur",   ["#6c5846", "#584636", "#806b56", "#463628"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"banner",    ["#8e2420", "#b83628", "#204672", "#d8aa3c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"clothbolt", ["#28507a", "#8a2c38", "#3a6e46", "#c48a2c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"spice",     ["#c86c1e", "#b2321c", "#d8a828"],            0.0, false, VoxelPalette.Surface.SOIL],
	[&"hot",       ["#b8360c", "#f2741c", "#ffd670"],            0.0, true,  VoxelPalette.Surface.MATTE],
	[&"ash",       ["#5e5a54", "#76726b"],                       0.0, false, VoxelPalette.Surface.SOIL],
	[&"char",      ["#201a16", "#2e2620"],                       0.0, false, VoxelPalette.Surface.WOOD],
	[&"steel",     ["#585c64", "#727882", "#3e4248"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"water",     ["#2e6478", "#428096"],                       0.0, false, VoxelPalette.Surface.GLASS],
]


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ASSEMBLIES:
		return sn
	return &"covered_trade_wagon"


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
	return fallback


## Builds a compact deterministic 8-bit `VoxelPalette` (strictly < 210 / 255 entries) & biome profile.
static func caravan_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("caravan_" + String(valid_b))
	var dst_entries: Array = compact.get("_entries")
	for gname: StringName in src_pal.groups:
		var ids: Array = src_pal.groups[gname]
		var cap: int = int(_SHADE_CAPS.get(gname, mini(2, ids.size())))
		var take := mini(ids.size(), cap)
		var out_ids: Array[int] = []
		for i in take:
			if dst_entries.size() >= 220:
				break
			var sid := int(ids[i])
			dst_entries.append((src_entries[sid] as Array).duplicate())
			out_ids.append(dst_entries.size() - 1)
		if not out_ids.is_empty():
			compact.groups[gname] = out_ids

	for item: Array in _CARAVAN_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	prof.palette = compact
	return prof


## Pure deterministic planner for all 4 physical caravan assemblies.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"covered_trade_wagon"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 401))), 401)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var banner_style := clampi(_safe_int(spec.get("banner_style", ctx.get("banner_style", 0)), 0), 0, 3)
	var night_lit := bool(spec.get("night_lit", ctx.get("night_lit", aid == &"roadside_camp_laager")))
	var cargo_richness := clampi(_safe_int(spec.get("cargo_richness", ctx.get("cargo_richness", 3)), 3), 1, 4)

	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(112, 64, 96))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	return {
		"version": 1,
		"assembly_id": aid,
		"biome": biome,
		"seed": p_seed,
		"facing": facing,
		"banner_style": banner_style,
		"night_lit": night_lit,
		"cargo_richness": cargo_richness,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"data_dir": str(ctx.get("data_dir", "")),
	}


## Builds the planned caravan assembly into `world` anchored at `origin` (lot NW corner, origin.y = ground walk level).
static func build(plan: Dictionary, world: VoxelVolume, origin: Vector3i) -> Dictionary:
	if world == null:
		return {"ok": false, "error": "null_voxel_volume"}
	var vsz := world.get_size()
	if vsz.x <= 0 or vsz.y <= 0 or vsz.z <= 0:
		return {"ok": false, "error": "empty_voxel_volume"}

	var norm := plan
	if not plan.has("version") or not plan.has("assembly_id") or not plan.has("canon_lot_size"):
		norm = plan_for(plan, {})

	var aid := canonical_assembly_id(norm["assembly_id"])
	var biome: StringName = StringName(norm.get("biome", DEFAULT_BIOME[aid]))
	var prof := caravan_profile(biome, &"", str(norm.get("data_dir", "")))
	var bound := M4BiomeData.bind_palette_to_volume(world, prof)
	var pal: VoxelPalette = bound.palette
	prof.palette = pal
	prof.materials = bound.materials

	var facing: Vector3i = _quantize_facing(norm.get("facing", Vector3i(0, 0, 1)))
	var canon_lot: Vector3i = norm.get("canon_lot_size", LOT_SIZES[aid])
	var dest_lot: Vector3i = norm.get("lot_size", Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot)

	# Clear pre-existing above-ground volume strictly inside destination lot
	var cx0 := clampi(origin.x, 0, vsz.x - 1)
	var cy0 := clampi(origin.y, 0, vsz.y - 1)
	var cz0 := clampi(origin.z, 0, vsz.z - 1)
	var cx1 := clampi(origin.x + dest_lot.x - 1, 0, vsz.x - 1)
	var cy1 := clampi(origin.y + dest_lot.y - 1, 0, vsz.y - 1)
	var cz1 := clampi(origin.z + dest_lot.z - 1, 0, vsz.z - 1)
	if cx0 <= cx1 and cy0 <= cy1 and cz0 <= cz1:
		world.fill_box(Vector3i(cx0, cy0, cz0), Vector3i(cx1, cy1, cz1), 0)

	var need_stage := facing != Vector3i(0, 0, 1)
	if not need_stage:
		var st := _CaravanBuildState.new(world, pal, prof, norm, origin, canon_lot)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 10
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 8, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _CaravanBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _CaravanBuildState) -> void:
	match aid:
		&"covered_trade_wagon":
			_build_covered_trade_wagon(st)
		&"armoured_bullion_cart":
			_build_armoured_bullion_cart(st)
		&"pack_mule_train":
			_build_pack_mule_train(st)
		&"roadside_camp_laager":
			_build_roadside_camp_laager(st)


# ===================================================================== 1. covered_trade_wagon

static func _build_covered_trade_wagon(st: _CaravanBuildState) -> void:
	var seed_v: int = int(st.plan["seed"])
	st.fill_ground_pad(&"grass")
	# Wide crowned cobblestone highway running east-west (x = 0..lot.x-1, z = 20..76) with stone curb & grassy verges!
	_paint_cobble_highway_x(st, 20, 76, seed_v, true)

	# Roadside grass tufts & mossy verge stones along north & south shoulders (well clear of walkable loop!)
	_scatter_verge_flora(st, 4, 15, seed_v)
	_scatter_verge_flora(st, 81, st.lot.z - 5, seed_v + 17)
	# Small timber waypost & merchant mile-sign at NE roadside verge (lx=94, lz=13)
	_build_roadside_signpost(st, 94, 0, 13, &"oak", &"plank", &"iron")

	# Hero Covered Trade Wagon centered on highway (lx=28..88, lz=34..62; facing +X down the road)
	_build_hooped_merchant_wagon(st, 30, 0, 35, 52, 26, seed_v, true)

	# Roadside trade crate & banded ale cask staged beside rear unloading tailboard (grounded at y=0, clear of walk path!)
	_build_cargo_crate(st, 20, 0, 38, 7, 6, 7, &"plank", &"iron", &"brass")
	_build_banded_barrel(st, 22, 0, 52, 3, 7, &"oak", &"iron")

	st.anchors[&"wagon_center"] = st.wp(56, 12, 48)
	st.anchors[&"driver_box"] = st.wp(78, 12, 48)
	st.anchors[&"cargo_tail"] = st.wp(30, 9, 48)
	st.anchors[&"lantern"] = st.wp(81, 25, 62)

	# Unobstructed clockwise RigActor perimeter walk along the cobblestone highway around the wagon!
	st.door_world_pos = st.wp(56, 0, 70)
	st.door_facing = Vector3i(0, 0, 1)
	st.walk_start_world = st.wp(12, 0, 70)
	st.walk_target_world = st.wp(100, 0, 26)
	st.walk_waypoints_world = [
		st.wp(12, 0, 70),
		st.wp(98, 0, 70),
		st.wp(100, 0, 26),
		st.wp(12, 0, 26),
	]
	st.interactables.append({
		"id": &"wagon_cargo_tail",
		"command_op": &"caravan_trade_enroute",
		"world_pos": st.wp(30, 9, 48),
		"stand_pos": st.wp(16, 0, 48),
	})


# ===================================================================== 2. armoured_bullion_cart

static func _build_armoured_bullion_cart(st: _CaravanBuildState) -> void:
	var seed_v: int = int(st.plan["seed"])
	var bstyle: int = int(st.plan.get("banner_style", 0))
	st.fill_ground_pad(&"grass")
	# Royal paved ashlar-and-cobble trade highway (z = 22..76)
	_paint_cobble_highway_x(st, 22, 76, seed_v + 5, true)
	_scatter_verge_flora(st, 4, 16, seed_v + 31)
	_scatter_verge_flora(st, 82, st.lot.z - 5, seed_v + 47)

	# Carved Roadside Stone Milestone Pillar at North-East road shoulder (lx=86..96, lz=10..19)
	_build_road_milestone(st, 90, 0, 14)
	# Heavy iron-capped wooden verge bollard beside milestone
	st.fill_timber_box(Vector3i(74, -1, 16), Vector3i(76, 9, 18), true, &"doak")
	st.fill_box_g(Vector3i(74, 10, 16), Vector3i(76, 11, 18), &"iron", 0)
	st.fill_timber_box(Vector3i(24, -1, 16), Vector3i(26, 9, 18), true, &"doak")
	st.fill_box_g(Vector3i(24, 10, 16), Vector3i(26, 11, 18), &"iron", 0)

	# Hero Armoured Bullion Cart centered on highway (lx=28..80, lz=36..62)
	_build_bullion_vault_wagon(st, 30, 0, 37, 46, 24, bstyle, seed_v)

	st.anchors[&"cart_center"] = st.wp(53, 14, 49)
	st.anchors[&"vault_door"] = st.wp(30, 13, 49)
	st.anchors[&"guild_banner"] = st.wp(37, 50, 39)
	st.anchors[&"milestone"] = st.wp(90, 14, 14)

	st.door_world_pos = st.wp(54, 0, 70)
	st.door_facing = Vector3i(0, 0, 1)
	st.walk_start_world = st.wp(12, 0, 70)
	st.walk_target_world = st.wp(100, 0, 27)
	st.walk_waypoints_world = [
		st.wp(12, 0, 70),
		st.wp(98, 0, 70),
		st.wp(100, 0, 27),
		st.wp(12, 0, 27),
	]
	st.interactables.append({
		"id": &"bullion_vault_lock",
		"command_op": &"caravan_raid_cargo",
		"world_pos": st.wp(30, 13, 49),
		"stand_pos": st.wp(18, 0, 49),
	})


# ===================================================================== 3. pack_mule_train

static func _build_pack_mule_train(st: _CaravanBuildState) -> void:
	var seed_v: int = int(st.plan["seed"])
	st.fill_ground_pad(&"grass")
	# Upland packed dirt & flagstone pack-track (z = 22..74)
	_paint_pack_trail_x(st, 22, 74, seed_v + 9)
	_scatter_verge_flora(st, 4, 17, seed_v + 61)
	_scatter_verge_flora(st, 79, st.lot.z - 5, seed_v + 79)

	# Lead Merchant Trestle & Trade Scale Table at east front-side (lx=88..104, lz=36..52)
	_build_merchant_trestle(st, 90, 0, 38)

	# Three Laden Pack Mules in a slightly staggered overland train (facing +X toward lead trestle)
	# Mule 1 (Lead): lx=66, lz=45 — spice sacks, brass lantern & water casks
	_build_pack_mule(st, 66, 0, 45, 0, true)
	# Mule 2 (Middle): lx=44, lz=49 — rolled cloth bolts & iron-banded pack panniers
	_build_pack_mule(st, 44, 0, 49, 1, false)
	# Mule 3 (Rear): lx=22, lz=45 — twin water casks, stacked trade chests & camp kettle
	_build_pack_mule(st, 22, 0, 45, 2, false)

	# Continuous taut hemp lead ropes (strictly 6-connected via line6_g!) linking trestle -> mule 1 -> mule 2 -> mule 3!
	st.line6_g(Vector3i(89, 10, 44), Vector3i(82, 11, 45), &"rope", 0)
	st.line6_g(Vector3i(67, 10, 45), Vector3i(60, 11, 49), &"rope", 0)
	st.line6_g(Vector3i(45, 10, 49), Vector3i(38, 11, 45), &"rope", 0)

	# Stacked trade bale & iron-banded water cask beside lead trestle
	_build_banded_barrel(st, 96, 0, 56, 3, 7, &"oak", &"iron")
	_build_cargo_crate(st, 82, 0, 56, 7, 6, 7, &"plank", &"iron", &"brass")

	st.anchors[&"lead_trestle"] = st.wp(96, 10, 44)
	st.anchors[&"lead_mule"] = st.wp(70, 12, 45)
	st.anchors[&"rear_mule"] = st.wp(26, 12, 45)

	st.door_world_pos = st.wp(60, 0, 70)
	st.door_facing = Vector3i(0, 0, 1)
	st.walk_start_world = st.wp(10, 0, 70)
	st.walk_target_world = st.wp(110, 0, 28)
	st.walk_waypoints_world = [
		st.wp(10, 0, 70),
		st.wp(110, 0, 70),
		st.wp(110, 0, 28),
		st.wp(10, 0, 28),
	]
	st.interactables.append({
		"id": &"merchant_trestle",
		"command_op": &"caravan_trade_enroute",
		"world_pos": st.wp(96, 10, 44),
		"stand_pos": st.wp(96, 0, 66),
	})


# ===================================================================== 4. roadside_camp_laager

static func _build_roadside_camp_laager(st: _CaravanBuildState) -> void:
	var seed_v: int = int(st.plan["seed"])
	st.fill_ground_pad(&"grass")

	# Cobblestone highway skirting the south edge (lz=100..124) + tamped earth circular laager camp yard!
	_paint_cobble_highway_x(st, 100, 124, seed_v + 13, false)
	var cx := 68
	var cz := 58
	for lz in range(10, 104):
		for lx in range(12, st.lot.x - 12):
			var d := Vector2(float(lx - cx), float(lz - cz)).length()
			if d <= 48.0:
				var h := VoxelVolume.hash3(lx + seed_v, 9, lz)
				st.put_g(lx, -1, lz, &"path" if h > 0.35 else &"dirt")
	# Wide unobstructed south entry track connecting highway (z=100) right into camp hearth yard (z=68)
	st.paint_path(54, 68, 82, 102, &"path")

	# 1) North-West Covered Trade Wagon forming main defensive laager wall (lx=20..70, lz=16..42)
	_build_hooped_merchant_wagon(st, 20, 0, 16, 48, 24, seed_v + 2, true)

	# 2) East Flank Supply Cart oriented North-South (lx=94..116, lz=32..76) closing the defensive arc!
	_build_north_south_supply_cart(st, 94, 0, 34, 22, 42, seed_v + 4)

	# 3) West Timber Barricade Crates & Supply Barrels closing the west arc (lx=18..34, lz=48..84)
	_build_cargo_crate(st, 18, 0, 50, 9, 8, 9, &"plank", &"iron", &"brass")
	_build_cargo_crate(st, 20, 8, 52, 6, 5, 6, &"oak", &"iron", &"brass")
	_build_banded_barrel(st, 22, 0, 64, 4, 8, &"oak", &"iron")
	_build_banded_barrel(st, 28, 0, 71, 3, 7, &"plank", &"iron")
	# Rolled bedrolls & saddle blanket beside west wagon
	st.fill_box_g(Vector3i(33, 0, 48), Vector3i(42, 2, 54), &"rug", 0)
	st.fill_box_g(Vector3i(34, 2, 48), Vector3i(41, 3, 50), &"linen", 0)

	# 4) Central Stone-Ringed Campfire Brazier & Iron Cauldron Tripod (cx=62, cz=58)
	_build_camp_brazier_and_tripod(st, 62, 0, 58)
	# Split-log camp benches facing the fire (south-west and north-east, clear of walk waypoints!)
	st.fill_timber_box(Vector3i(45, 0, 62), Vector3i(50, 4, 72), false, &"oak")
	st.fill_box_g(Vector3i(46, 0, 63), Vector3i(49, 2, 65), &"doak", 0)
	st.fill_box_g(Vector3i(46, 0, 70), Vector3i(49, 2, 71), &"doak", 0)

	# 5) Timber Tether Post, Water Trough, Hay Bale & Resting Pack Mule (NE interior: lx=74..90, lz=18..30)
	_build_tether_post_and_trough(st, 74, 0, 20)
	_build_pack_mule(st, 74, 0, 33, 0, false)
	st.line6_g(Vector3i(81, 10, 24), Vector3i(90, 11, 33), &"rope", 0)

	# 6) Elevated Timber Sentry Watch Post with Hanging Watch-Lantern & Shield/Spear Rack (SE camp gate: lx=88..106, lz=80..95)
	_build_sentry_watch_post(st, 88, 0, 80)

	# Low perimeter camp boulders & brush well outside the road & camp entry
	_scatter_verge_flora(st, 4, 12, seed_v + 93)
	for bpos: Vector2i in [Vector2i(14, 90), Vector2i(120, 22), Vector2i(120, 86)]:
		_build_roadside_boulder(st, bpos.x, 0, bpos.y, 4)

	st.anchors[&"campfire_brazier"] = st.wp(62, 6, 58)
	st.anchors[&"tether_post"] = st.wp(81, 8, 22)
	st.anchors[&"sentry_watch"] = st.wp(96, 22, 87)
	st.anchors[&"laager_wagon"] = st.wp(44, 12, 28)

	st.door_world_pos = st.wp(68, 0, 96)
	st.door_facing = Vector3i(0, 0, 1)
	st.walk_start_world = st.wp(20, 0, 112)
	st.walk_target_world = st.wp(74, 0, 68)
	# Clear unobstructed walk from cobblestone highway into the firelit camp courtyard & around the hearth!
	st.walk_waypoints_world = [
		st.wp(20, 0, 112),
		st.wp(68, 0, 112),
		st.wp(68, 0, 84),
		st.wp(76, 0, 66),
		st.wp(76, 0, 50),
	]
	st.interactables.append({
		"id": &"laager_campfire",
		"command_op": &"caravan_accept_escort",
		"world_pos": st.wp(62, 6, 58),
		"stand_pos": st.wp(74, 0, 62),
	})


# ===================================================================== Shared Vehicle & Camp Sub-Builders

static func _paint_cobble_highway_x(st: _CaravanBuildState, z0: int, z1: int, seed_v: int, with_curb: bool) -> void:
	for lz in range(z0, z1 + 1):
		var is_curb := with_curb and (lz == z0 or lz == z0 + 1 or lz == z1 - 1 or lz == z1)
		var is_rut := absi(lz - (z0 + 14)) <= 1 or absi(lz - (z1 - 14)) <= 1
		for lx in range(0, st.lot.x):
			if is_curb:
				var blk := (lx / 6) % 2
				st.put_g(lx, -1, lz, &"ashlar" if blk == 0 else &"found", posmod(lx / 6, 3))
			elif is_rut and VoxelVolume.hash3(lx + seed_v, 3, lz) > 0.25:
				st.put_g(lx, -1, lz, &"path", posmod(lx + lz, 3))
			else:
				var p := st.wp(lx, -1, lz)
				if posmod(lx + (lz / 3) * 2, 5) == 0 or posmod(lz, 3) == 0:
					st.put_g(lx, -1, lz, &"dstone", 0)
				else:
					st.put_w(p, st.pal.ppick(&"cobble", p.x, p.y, p.z, 4.0))


static func _paint_pack_trail_x(st: _CaravanBuildState, z0: int, z1: int, seed_v: int) -> void:
	for lz in range(z0, z1 + 1):
		var edge_dist := mini(lz - z0, z1 - lz)
		for lx in range(0, st.lot.x):
			var h := VoxelVolume.hash3(lx + seed_v, 5, lz)
			if edge_dist <= 2:
				st.put_g(lx, -1, lz, &"dirt" if h > 0.35 else &"pebble")
			elif h > 0.78:
				st.put_g(lx, -1, lz, &"cobble", posmod(lx + lz, 3))
			else:
				st.put_g(lx, -1, lz, &"path", posmod(lx + lz, 3))


static func _scatter_verge_flora(st: _CaravanBuildState, z0: int, z1: int, seed_v: int) -> void:
	for i in 12:
		var lx := 8 + int(VoxelVolume.hash3(i, seed_v, 11) * float(st.lot.x - 16))
		var lz := z0 + int(VoxelVolume.hash3(i, seed_v, 23) * float(maxi(1, z1 - z0)))
		if i % 3 == 0:
			# Grounded low roadside bush (y=0..3, 6-connected)
			st.fill_box_g(Vector3i(lx - 1, 0, lz - 1), Vector3i(lx + 1, 2, lz + 1), &"bush", i % 2)
			st.put_g(lx, 3, lz, &"leaf", 0)
		elif i % 3 == 1:
			# Mossy verge stones
			st.fill_box_g(Vector3i(lx - 1, 0, lz - 1), Vector3i(lx + 1, 1, lz), &"stone", i % 3)
			st.put_g(lx, 2, lz, &"moss", 0)
		else:
			# Grass tufts & wildflowers
			st.put_g(lx, 0, lz, &"tuft", 0)
			st.put_g(lx + 1, 0, lz, &"flower", i % 2)


static func _build_roadside_boulder(st: _CaravanBuildState, cx: int, fy: int, cz: int, rad: int) -> void:
	for dy in range(0, rad + 1):
		var r := float(rad) * sqrt(maxf(0.0, 1.0 - float(dy * dy) / float((rad + 1) * (rad + 1))))
		for dz in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				if Vector2(dx, dz).length() <= r + 0.15:
					st.put_g(cx + dx, fy + dy, cz + dz, &"stone" if dy < rad - 1 else &"moss", posmod(dx + dz + dy, 3))


static func _build_roadside_signpost(st: _CaravanBuildState, cx: int, fy: int, cz: int, tim_g: StringName, plk_g: StringName, iron_g: StringName) -> void:
	# Grounded stone cairn base + sturdy oak post + twin painted direction arms
	st.fill_box_g(Vector3i(cx - 2, fy - 1, cz - 2), Vector3i(cx + 2, fy + 2, cz + 2), &"stone", 1)
	st.fill_timber_box(Vector3i(cx, fy, cz), Vector3i(cx + 1, fy + 24, cz + 1), true, tim_g)
	st.fill_box_g(Vector3i(cx - 1, fy + 25, cz - 1), Vector3i(cx + 2, fy + 25, cz + 2), iron_g, 0)
	# Eastbound pointer board
	st.fill_box_g(Vector3i(cx + 2, fy + 19, cz), Vector3i(cx + 11, fy + 22, cz + 1), plk_g, 0)
	st.put_g(cx + 12, fy + 20, cz, plk_g, 1)
	st.put_g(cx + 12, fy + 21, cz, plk_g, 1)
	# Westbound pointer board
	st.fill_box_g(Vector3i(cx - 9, fy + 14, cz), Vector3i(cx - 1, fy + 17, cz + 1), plk_g, 1)
	st.put_g(cx - 10, fy + 15, cz, plk_g, 0)
	st.put_g(cx - 10, fy + 16, cz, plk_g, 0)


static func _build_road_milestone(st: _CaravanBuildState, cx: int, fy: int, cz: int) -> void:
	# Stepped carved ashlar stone plinth + fluted obelisk milestone with brass/iron league marker!
	st.fill_box_g(Vector3i(cx - 5, fy - 1, cz - 4), Vector3i(cx + 5, fy + 2, cz + 4), &"found", 0)
	st.fill_box_g(Vector3i(cx - 4, fy + 3, cz - 3), Vector3i(cx + 4, fy + 5, cz + 3), &"ashlar", 1)
	# Tapered ashlar shaft with Masonry coursing
	for y in range(fy + 6, fy + 23):
		for dz in range(-2, 3):
			for dx in range(-3, 4):
				if absi(dx) == 3 and absi(dz) == 2:
					continue
				var p := st.wp(cx + dx, y, cz + dz)
				st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z))
	# Iron collar band & brass league plaque facing south (+Z) toward the highway
	st.fill_box_g(Vector3i(cx - 3, fy + 13, cz - 2), Vector3i(cx + 3, fy + 14, cz + 2), &"iron", 0)
	st.fill_box_g(Vector3i(cx - 2, fy + 15, cz + 2), Vector3i(cx + 2, fy + 19, cz + 3), &"brass", 1)
	st.put_g(cx, fy + 17, cz + 3, &"dark", 0)
	# Carved stone pyramidion cap
	st.fill_box_g(Vector3i(cx - 2, fy + 23, cz - 2), Vector3i(cx + 2, fy + 25, cz + 2), &"ashlar", 0)
	st.fill_box_g(Vector3i(cx - 1, fy + 26, cz - 1), Vector3i(cx + 1, fy + 27, cz + 1), &"ashlar", 2)
	st.put_g(cx, fy + 28, cz, &"brass", 2)


## Builds a 14-vox-diameter upright spoked wooden wheel (axle along Z if `along_z` else along X).
## Strictly 6-connected: tire rim touches ground at `fy` (y=0), spokes radiate cleanly from hub to rim!
static func _build_spoked_wheel(st: _CaravanBuildState, cx: int, fy: int, cz: int, radius: int, axle_along_z: bool, wood_g: StringName, iron_g: StringName) -> void:
	var cy := fy + radius
	for dy in range(-radius, radius + 1):
		for du in range(-radius, radius + 1):
			var d := Vector2(float(du), float(dy)).length()
			var is_rim := d >= float(radius) - 1.55 and d <= float(radius) + 0.35
			var is_tire := d >= float(radius) - 0.55 and d <= float(radius) + 0.35
			var is_hub := d <= 2.15
			var is_spoke := d < float(radius) - 1.1 and (du == 0 or dy == 0 or absi(du) == absi(dy) or absi(absi(du) - absi(dy)) == 1 and d < float(radius) - 2.2)
			if not (is_rim or is_hub or is_spoke):
				continue
			var g: StringName = iron_g if (is_tire or (is_hub and d <= 1.2)) else wood_g
			var idx := 0 if is_tire else (1 if is_spoke else 0)
			# Wheel thickness = 2 voxels across axle axis for robust 6-connectivity & chunky silhouette
			for thick in range(0, 2):
				var lx := cx + du if axle_along_z else cx + thick
				var lz := cz + thick if axle_along_z else cz + du
				st.put_g(lx, cy + dy, lz, g, idx)
			# Ensure solid ground contact foot at bottom of wheel (dy == -radius)
			if dy == -radius and absi(du) <= 1:
				var gx := cx + du if axle_along_z else cx
				var gz := cz if axle_along_z else cz + du
				st.put_g(gx, fy, gz, iron_g, 0)
				st.put_g(gx, fy + 1, gz, wood_g, 0)
	# Bridge diagonal spokes cleanly with 6-connected line6_g from hub to rim!
	for sx: int in [-1, 1]:
		for sy: int in [-1, 1]:
			var r_end := radius - 1
			if axle_along_z:
				st.line6_g(Vector3i(cx, cy, cz), Vector3i(cx + sx * r_end * 7 / 10, cy + sy * r_end * 7 / 10, cz), wood_g, 1)
			else:
				st.line6_g(Vector3i(cx, cy, cz), Vector3i(cx, cy + sy * r_end * 7 / 10, cz + sx * r_end * 7 / 10), wood_g, 1)
	# Protruding iron hub boss cap
	if axle_along_z:
		st.fill_box_g(Vector3i(cx - 1, cy - 1, cz - 1), Vector3i(cx + 1, cy + 1, cz + 2), iron_g, 1)
	else:
		st.fill_box_g(Vector3i(cx - 1, cy - 1, cz - 1), Vector3i(cx + 2, cy + 1, cz + 1), iron_g, 1)


## Hero Canvas-Hooped Covered Merchant Wagon (facing +X: rear cargo opening at x0, driver's box & shafts at x0+wlen).
static func _build_hooped_merchant_wagon(st: _CaravanBuildState, x0: int, fy: int, z0: int, wlen: int, wwid: int, seed_v: int, with_lantern: bool) -> void:
	var wheel_r := 7
	var axle_y := fy + wheel_r
	var deck_y := axle_y + 2
	var body_x0 := x0 + 2
	var body_x1 := x0 + wlen - 8
	var drv_x0 := body_x1 + 1
	var drv_x1 := x0 + wlen
	var z_mid := z0 + wwid / 2

	# 1) Four spoked wooden wheels (rear larger r=7, front r=6) + heavy oak axles & bolster beams!
	var rear_ax_x := body_x0 + 8
	var front_ax_x := body_x1 - 5
	_build_spoked_wheel(st, rear_ax_x, fy, z0 - 2, wheel_r, true, &"oak", &"iron")
	_build_spoked_wheel(st, rear_ax_x, fy, z0 + wwid, wheel_r, true, &"oak", &"iron")
	_build_spoked_wheel(st, front_ax_x, fy, z0 - 2, wheel_r - 1, true, &"oak", &"iron")
	_build_spoked_wheel(st, front_ax_x, fy, z0 + wwid, wheel_r - 1, true, &"oak", &"iron")

	# Solid transverse axle beams + spring bolsters lifting cleanly to wagon deck
	st.fill_timber_box(Vector3i(rear_ax_x - 1, axle_y - 1, z0 - 1), Vector3i(rear_ax_x + 1, axle_y + 1, z0 + wwid + 1), false, &"doak")
	st.fill_timber_box(Vector3i(front_ax_x - 1, axle_y - 2, z0 - 1), Vector3i(front_ax_x + 1, axle_y, z0 + wwid + 1), false, &"doak")
	st.fill_timber_box(Vector3i(rear_ax_x - 1, axle_y + 1, z0 + 2), Vector3i(rear_ax_x + 1, deck_y, z0 + wwid - 2), false, &"oak")
	st.fill_timber_box(Vector3i(front_ax_x - 1, axle_y, z0 + 2), Vector3i(front_ax_x + 1, deck_y, z0 + wwid - 2), false, &"oak")
	# Longitudinal chassis stringers + forward draft tongue shafts (grounded cleanly via resting yoke prop!)
	st.fill_timber_box(Vector3i(body_x0, deck_y - 1, z0 + 3), Vector3i(drv_x1, deck_y, z0 + 5), false, &"doak")
	st.fill_timber_box(Vector3i(body_x0, deck_y - 1, z0 + wwid - 5), Vector3i(drv_x1, deck_y, z0 + wwid - 3), false, &"doak")
	# Twin oak harness shafts extending east from front bolster (x = drv_x1..drv_x1+10) + yoke crossbar + prop strut
	for sz: int in [z_mid - 5, z_mid + 4]:
		st.fill_timber_box(Vector3i(drv_x1, deck_y - 2, sz), Vector3i(drv_x1 + 10, deck_y - 1, sz + 1), false, &"oak")
	st.fill_timber_box(Vector3i(drv_x1 + 8, deck_y - 2, z_mid - 6), Vector3i(drv_x1 + 9, deck_y - 1, z_mid + 6), false, &"doak")
	st.fill_timber_box(Vector3i(drv_x1 + 8, fy, z_mid), Vector3i(drv_x1 + 9, deck_y - 2, z_mid + 1), true, &"oak") # resting prop leg

	# 2) Heavy Plank Wagon Bed & Slatted Hardwood Sideboards with Iron Corner Straps
	st.fill_timber_box(Vector3i(body_x0, deck_y, z0 + 1), Vector3i(drv_x1, deck_y + 1, z0 + wwid - 1), false, &"plank")
	var wall_h := 10
	for lx in range(body_x0, body_x1 + 1):
		var is_post := (lx == body_x0 or lx == body_x1 or posmod(lx - body_x0, 9) == 0)
		for dy in range(2, wall_h + 1):
			var g: StringName = &"iron" if (is_post and (dy == 3 or dy == wall_h - 1)) else (&"doak" if is_post else &"plank")
			st.put_g(lx, deck_y + dy, z0 + 1, g, posmod(lx + dy, 2))
			st.put_g(lx, deck_y + dy, z0 + 2, &"oak", 1)
			st.put_g(lx, deck_y + dy, z0 + wwid - 1, g, posmod(lx + dy, 2))
			st.put_g(lx, deck_y + dy, z0 + wwid - 2, &"oak", 1)
	# Front headboard behind driver's box (full height up to hoop base) & half-height rear drop tailboard
	st.fill_timber_box(Vector3i(body_x1 - 1, deck_y + 2, z0 + 2), Vector3i(body_x1, deck_y + wall_h + 1, z0 + wwid - 2), false, &"oak")
	st.fill_timber_box(Vector3i(body_x0, deck_y + 2, z0 + 2), Vector3i(body_x0 + 1, deck_y + 6, z0 + wwid - 2), false, &"plank")
	# Iron hinge straps on rear tailboard
	for hz: int in [z0 + 6, z0 + wwid - 6]:
		st.fill_box_g(Vector3i(body_x0, deck_y + 2, hz), Vector3i(body_x0, deck_y + 6, hz + 1), &"iron", 0)

	# 3) Driver's Box at Front (drv_x0..drv_x1): Sloped Footboard, Leather Seat Bench & Coiled Rope
	st.fill_timber_box(Vector3i(drv_x0, deck_y + 2, z0 + 2), Vector3i(drv_x1 - 2, deck_y + 6, z0 + wwid - 2), false, &"doak")
	st.fill_box_g(Vector3i(drv_x0 + 1, deck_y + 7, z0 + 3), Vector3i(drv_x1 - 2, deck_y + 8, z0 + wwid - 3), &"leather", 0)
	# Front dashboard & foot rail
	st.fill_timber_box(Vector3i(drv_x1 - 1, deck_y + 2, z0 + 2), Vector3i(drv_x1, deck_y + 7, z0 + wwid - 2), false, &"oak")
	st.fill_box_g(Vector3i(drv_x1, deck_y + 7, z0 + 2), Vector3i(drv_x1, deck_y + 8, z0 + wwid - 2), &"iron", 1)
	# Coiled driver's rope & whip post on north side of driver's box
	st.fill_box_g(Vector3i(drv_x0 + 1, deck_y + 9, z0 + 3), Vector3i(drv_x0 + 3, deck_y + 10, z0 + 5), &"rope", 0)

	# 4) Interior Stacked Cargo Visible Through Open Rear Flap (Crates, Barrels, Cloth Bolts & Spice Sacks!)
	var inner_y := deck_y + 2
	_build_cargo_crate(st, body_x0 + 3, inner_y, z0 + 4, 8, 7, 8, &"plank", &"iron", &"brass")
	_build_cargo_crate(st, body_x0 + 14, inner_y, z0 + 4, 9, 8, 8, &"oak", &"iron", &"brass")
	_build_banded_barrel(st, body_x0 + 6, inner_y, z0 + wwid - 8, 3, 7, &"oak", &"iron")
	# Colorful rolled guild cloth bolts & bulging spice sacks stacked on deck
	st.fill_box_g(Vector3i(body_x0 + 14, inner_y, z0 + wwid - 10), Vector3i(body_x0 + 24, inner_y + 3, z0 + wwid - 4), &"clothbolt", seed_v % 4)
	st.fill_box_g(Vector3i(body_x0 + 15, inner_y + 4, z0 + wwid - 9), Vector3i(body_x0 + 23, inner_y + 6, z0 + wwid - 5), &"clothbolt", (seed_v + 1) % 4)
	st.fill_box_g(Vector3i(body_x0 + 26, inner_y, z0 + 5), Vector3i(body_x0 + 34, inner_y + 6, z0 + wwid - 5), &"spice", seed_v % 3)

	# 5) Curved Ash-Wood Canopy Hoops & Weathered Canvas Tilt Cover (strictly 6-connected arches!)
	var arch_base_y := deck_y + wall_h
	var half_z := (wwid - 2) / 2
	var arch_h := 14
	for lx in range(body_x0, body_x1 + 1):
		var is_hoop := (lx == body_x0 or lx == body_x1 or posmod(lx - body_x0, 9) == 0)
		var sag := 0 if is_hoop else (-1 if posmod(lx - body_x0, 9) in [4, 5] else 0)
		var prev_p := Vector3i(lx, arch_base_y, z0 + 1)
		for dz in range(-half_z, half_z + 1):
			var t := clampf(float(dz) / float(maxi(1, half_z)), -1.0, 1.0)
			var hy := arch_base_y + roundi(float(arch_h) * sqrt(maxf(0.0, 1.0 - t * t * 0.92))) + sag
			var cur_p := Vector3i(lx, hy, z_mid + dz)
			# Connect smoothly via 6-connected step along arch!
			if is_hoop:
				st.line6_g(prev_p, cur_p, &"oak", 0)
				# Canvas layer directly over hoop (1 vox above, guaranteed 6-connected to hoop & neighbors!)
				st.put_g(cur_p.x, cur_p.y + 1, cur_p.z, &"canvas", 2)
			else:
				var c_shade := 0 if (absi(dz) < half_z - 2) else 1
				st.line6_g(prev_p, cur_p, &"canvas", c_shade)
				st.put_g(cur_p.x, cur_p.y + 1, cur_p.z, &"canvas", posmod(lx + dz, 2))
			prev_p = cur_p
	# Front canvas valance closure above driver headboard (leaves rear open to showcase cargo!)
	for dz in range(-half_z + 1, half_z):
		var t := clampf(float(dz) / float(maxi(1, half_z)), -1.0, 1.0)
		var hy := arch_base_y + roundi(float(arch_h) * sqrt(maxf(0.0, 1.0 - t * t * 0.92)))
		for y in range(arch_base_y, hy):
			st.put_g(body_x1, y, z_mid + dz, &"canvas", 1)
	# Rolled canvas valance trim across top of open rear hoop
	for dz in range(-half_z + 2, half_z - 1):
		var t := clampf(float(dz) / float(maxi(1, half_z)), -1.0, 1.0)
		var hy := arch_base_y + roundi(float(arch_h) * sqrt(maxf(0.0, 1.0 - t * t * 0.92)))
		st.put_g(body_x0, hy - 1, z_mid + dz, &"rope", 0)
		st.put_g(body_x0, hy - 2, z_mid + dz, &"canvas", 1)

	# Painted Merchant House Stripe along both sideboards
	for lx in range(body_x0 + 2, body_x1 - 1):
		st.put_g(lx, deck_y + 6, z0 + 1, &"banner", 0)
		st.put_g(lx, deck_y + 6, z0 + wwid - 1, &"banner", 0)

	# 6) Hanging Brass Lantern on Wrought-Iron Crook off Front-South Bow (strictly 6-connected!)
	if with_lantern:
		var lx_l := body_x1
		var lz_l := z0 + wwid - 1
		var ly_top := arch_base_y + 5
		# Vertical iron stanchion bolted to sideboard post + overhanging iron bracket arm
		st.fill_box_g(Vector3i(lx_l, arch_base_y - 1, lz_l), Vector3i(lx_l, ly_top, lz_l), &"iron", 0)
		st.fill_box_g(Vector3i(lx_l, ly_top, lz_l), Vector3i(lx_l + 3, ly_top, lz_l + 3), &"iron", 0)
		# Lantern stem, brass cap, glowing lamp core, brass base
		st.put_g(lx_l + 3, ly_top - 1, lz_l + 3, &"brass", 0)
		st.fill_box_g(Vector3i(lx_l + 2, ly_top - 2, lz_l + 2), Vector3i(lx_l + 4, ly_top - 2, lz_l + 4), &"brass", 1)
		st.fill_box_g(Vector3i(lx_l + 2, ly_top - 5, lz_l + 2), Vector3i(lx_l + 4, ly_top - 3, lz_l + 4), &"lamp", 0)
		st.put_g(lx_l + 2, ly_top - 4, lz_l + 2, &"brass", 0)
		st.put_g(lx_l + 4, ly_top - 4, lz_l + 4, &"brass", 0)
		st.fill_box_g(Vector3i(lx_l + 2, ly_top - 6, lz_l + 2), Vector3i(lx_l + 4, ly_top - 6, lz_l + 4), &"brass", 1)
		st.add_light(Vector3(st.wp(lx_l + 3, ly_top - 4, lz_l + 3)), &"LAMP", 1.55, 7.0)


## Hero Iron-Banded Armoured Bullion Cart with Treasury Vault, Guard Footboards & Guild Banner Standard!
static func _build_bullion_vault_wagon(st: _CaravanBuildState, x0: int, fy: int, z0: int, wlen: int, wwid: int, bstyle: int, _seed_v: int) -> void:
	var wheel_r := 7
	var axle_y := fy + wheel_r
	var deck_y := axle_y + 2
	var vault_x0 := x0 + 4
	var vault_x1 := x0 + wlen - 10
	var drv_x0 := vault_x1 + 1
	var drv_x1 := x0 + wlen
	var z_mid := z0 + wwid / 2

	# 1) Four Heavy Iron-Bound Spoked Wheels + Reinforced Dark-Oak Axles & Under-Chassis
	var rear_ax_x := vault_x0 + 7
	var front_ax_x := vault_x1 - 4
	_build_spoked_wheel(st, rear_ax_x, fy, z0 - 2, wheel_r, true, &"doak", &"iron")
	_build_spoked_wheel(st, rear_ax_x, fy, z0 + wwid, wheel_r, true, &"doak", &"iron")
	_build_spoked_wheel(st, front_ax_x, fy, z0 - 2, wheel_r - 1, true, &"doak", &"iron")
	_build_spoked_wheel(st, front_ax_x, fy, z0 + wwid, wheel_r - 1, true, &"doak", &"iron")

	st.fill_timber_box(Vector3i(rear_ax_x - 1, axle_y - 1, z0 - 1), Vector3i(rear_ax_x + 1, axle_y + 1, z0 + wwid + 1), false, &"doak")
	st.fill_timber_box(Vector3i(front_ax_x - 1, axle_y - 2, z0 - 1), Vector3i(front_ax_x + 1, axle_y, z0 + wwid + 1), false, &"doak")
	st.fill_timber_box(Vector3i(rear_ax_x - 1, axle_y + 1, z0 + 1), Vector3i(rear_ax_x + 1, deck_y, z0 + wwid - 1), false, &"iron")
	st.fill_timber_box(Vector3i(front_ax_x - 1, axle_y, z0 + 1), Vector3i(front_ax_x + 1, deck_y, z0 + wwid - 1), false, &"iron")

	# Heavy dark-oak chassis bed + forward draft shafts with iron yoke & ground prop
	st.fill_timber_box(Vector3i(x0, deck_y, z0 + 1), Vector3i(drv_x1, deck_y + 1, z0 + wwid - 1), false, &"doak")
	for sz: int in [z_mid - 4, z_mid + 3]:
		st.fill_timber_box(Vector3i(drv_x1, deck_y - 2, sz), Vector3i(drv_x1 + 10, deck_y - 1, sz + 1), false, &"doak")
	st.fill_box_g(Vector3i(drv_x1 + 8, deck_y - 2, z_mid - 5), Vector3i(drv_x1 + 9, deck_y - 1, z_mid + 5), &"iron", 0)
	st.fill_timber_box(Vector3i(drv_x1 + 8, fy, z_mid), Vector3i(drv_x1 + 9, deck_y - 2, z_mid + 1), true, &"doak")

	# 2) Guard Footboards (Rear Standing Step & Side Running Boards with Iron Grab-Rails!)
	# Rear guard step at x0..vault_x0-1 (y = deck_y - 2..deck_y - 1, bridged down cleanly from chassis!)
	st.fill_box_g(Vector3i(x0, deck_y - 2, z0 + 3), Vector3i(vault_x0, deck_y - 1, z0 + wwid - 3), &"iron", 0)
	st.fill_timber_box(Vector3i(x0, deck_y - 1, z0 + 4), Vector3i(vault_x0 - 1, deck_y - 1, z0 + wwid - 4), false, &"plank")
	st.fill_box_g(Vector3i(x0, deck_y, z0 + 3), Vector3i(x0 + 1, deck_y + 14, z0 + 4), &"iron", 1)
	st.fill_box_g(Vector3i(x0, deck_y, z0 + wwid - 4), Vector3i(x0 + 1, deck_y + 14, z0 + wwid - 3), &"iron", 1)
	# Side guard running footboards (between front and rear wheels, bolted solidly into chassis!)
	st.fill_box_g(Vector3i(rear_ax_x + 8, deck_y - 2, z0 - 2), Vector3i(front_ax_x - 7, deck_y - 1, z0 - 1), &"iron", 0)
	st.fill_box_g(Vector3i(rear_ax_x + 9, deck_y - 1, z0 - 1), Vector3i(front_ax_x - 8, deck_y, z0 + 1), &"doak", 0)
	st.fill_box_g(Vector3i(rear_ax_x + 8, deck_y - 2, z0 + wwid), Vector3i(front_ax_x - 7, deck_y - 1, z0 + wwid + 1), &"iron", 0)
	st.fill_box_g(Vector3i(rear_ax_x + 9, deck_y - 1, z0 + wwid - 1), Vector3i(front_ax_x - 8, deck_y, z0 + wwid), &"doak", 0)

	# 3) Armoured Iron-Banded Bullion Vault Box (vault_x0..vault_x1, y = deck_y+2..deck_y+19)
	var vy0 := deck_y + 2
	var vy1 := deck_y + 19
	for y in range(vy0, vy1 + 1):
		for lz in range(z0 + 2, z0 + wwid - 1):
			for lx in range(vault_x0, vault_x1 + 1):
				var on_x := (lx == vault_x0 or lx == vault_x1)
				var on_z := (lz == z0 + 2 or lz == z0 + wwid - 2)
				var on_top := (y == vy1)
				if not (on_x or on_z or on_top):
					continue
				# Vertical & horizontal riveted iron strapping bands over dark tarred oak vault walls!
				var is_strap := (y == vy0 or y == vy0 + 8 or y == vy1 or lx == vault_x0 or lx == vault_x1 \
					or posmod(lx - vault_x0, 7) == 0 or lz == z0 + 2 or lz == z0 + wwid - 2)
				var is_edge_band := (on_x and on_z) or (on_top and (on_x or on_z))
				var is_rivet := is_strap and not is_edge_band and ((posmod(lx, 3) == 0 and y == vy0 + 8) or (posmod(y, 4) == 0 and posmod(lx - vault_x0, 7) == 0))
				# Barred iron observation slit on both sides
				if on_z and y >= vy0 + 11 and y <= vy0 + 14 and lx >= vault_x0 + 8 and lx <= vault_x1 - 8:
					if posmod(lx, 3) == 0:
						st.put_g(lx, y, lz, &"steel", 1)
					else:
						st.put_g(lx, y, lz, &"dark", 0)
					continue
				if is_rivet:
					st.put_g(lx, y, lz, &"brass", 1)
				elif is_edge_band or (on_top and posmod(lx - vault_x0, 7) == 0):
					st.put_g(lx, y, lz, &"steel", 0)
				elif is_strap and (y == vy0 or y == vy0 + 8 or y == vy1 or posmod(lx - vault_x0, 7) == 0):
					st.put_g(lx, y, lz, &"iron", 0)
				else:
					st.put_g(lx, y, lz, &"doak", posmod(lx + y, 2))
	# Slight crowned iron vault roof cap + wrought-iron roof gallery rail + chained bullion coffer on top!
	st.fill_box_g(Vector3i(vault_x0 + 1, vy1 + 1, z0 + 3), Vector3i(vault_x1 - 1, vy1 + 2, z0 + wwid - 3), &"steel", 0)
	# Roof gallery rail posts & top bar
	for rx: int in [vault_x0 + 2, (vault_x0 + vault_x1) / 2, vault_x1 - 2]:
		for rz: int in [z0 + 4, z0 + wwid - 4]:
			st.fill_box_g(Vector3i(rx, vy1 + 3, rz), Vector3i(rx, vy1 + 6, rz), &"iron", 1)
	st.fill_box_g(Vector3i(vault_x0 + 2, vy1 + 6, z0 + 4), Vector3i(vault_x1 - 2, vy1 + 6, z0 + 4), &"iron", 1)
	st.fill_box_g(Vector3i(vault_x0 + 2, vy1 + 6, z0 + wwid - 4), Vector3i(vault_x1 - 2, vy1 + 6, z0 + wwid - 4), &"iron", 1)
	# Locked brass-bound bullion strongbox strapped onto roof rack
	_build_cargo_crate(st, vault_x0 + 10, vy1 + 3, z_mid - 4, 12, 6, 8, &"doak", &"iron", &"gold")

	# Heavy Brass Guild Seal & Padlock Hasps on Rear Vault Door & Side Escutcheon
	st.fill_box_g(Vector3i(vault_x0 - 1, vy0 + 5, z_mid - 3), Vector3i(vault_x0, vy0 + 11, z_mid + 3), &"brass", 1)
	st.fill_box_g(Vector3i(vault_x0 - 1, vy0 + 7, z_mid - 1), Vector3i(vault_x0 - 1, vy0 + 9, z_mid + 1), &"gold", 2)
	for side_z: int in [z0 + 1, z0 + wwid - 1]:
		st.fill_box_g(Vector3i((vault_x0 + vault_x1) / 2 - 2, vy0 + 3, side_z), Vector3i((vault_x0 + vault_x1) / 2 + 2, vy0 + 7, side_z), &"gold", 1)

	# 4) Armoured Front Driver Seat with Iron Shield Breastwork & Guard Lantern
	st.fill_timber_box(Vector3i(drv_x0, deck_y + 2, z0 + 3), Vector3i(drv_x1 - 2, deck_y + 7, z0 + wwid - 3), false, &"doak")
	st.fill_box_g(Vector3i(drv_x0 + 1, deck_y + 8, z0 + 4), Vector3i(drv_x1 - 2, deck_y + 9, z0 + wwid - 4), &"leather", 1)
	st.fill_box_g(Vector3i(drv_x1 - 1, deck_y + 2, z0 + 2), Vector3i(drv_x1, deck_y + 10, z0 + wwid - 2), &"steel", 0)
	st.fill_box_g(Vector3i(drv_x1, deck_y + 9, z0 + 2), Vector3i(drv_x1, deck_y + 10, z0 + wwid - 2), &"brass", 1)
	# Mounted guard lantern at front-south corner of vault (bolted solidly into outer vault wall at z0+wwid-2)
	var ly_l := vy1 - 2
	st.fill_box_g(Vector3i(vault_x1, ly_l, z0 + wwid - 2), Vector3i(vault_x1 + 3, ly_l, z0 + wwid + 2), &"iron", 0)
	st.fill_box_g(Vector3i(vault_x1 + 2, ly_l - 4, z0 + wwid + 1), Vector3i(vault_x1 + 4, ly_l - 1, z0 + wwid + 3), &"lamp", 0)
	st.fill_box_g(Vector3i(vault_x1 + 2, ly_l - 5, z0 + wwid + 1), Vector3i(vault_x1 + 4, ly_l - 5, z0 + wwid + 3), &"brass", 1)
	st.add_light(Vector3(st.wp(vault_x1 + 3, ly_l - 3, z0 + wwid + 2)), &"LAMP", 1.45, 6.5)

	# 5) Tall Merchant Guild Banner Standard mounted solidly on rear-north roof corner (6-connected!)
	var px := vault_x0 + 3
	var pz := z0 + 4
	var py0 := vy1 + 2
	var py1 := vy1 + 31
	st.fill_box_g(Vector3i(px - 1, py0, pz - 1), Vector3i(px + 1, py0 + 3, pz + 1), &"iron", 0)
	st.fill_box_g(Vector3i(px, py0, pz), Vector3i(px, py1, pz), &"iron", 1)
	st.fill_box_g(Vector3i(px, py1 + 1, pz), Vector3i(px, py1 + 3, pz), &"gold", 2) # gilded spearhead finial!
	# Fluttering swallowtail guild pennant streaming west (-X) from pole (strictly 6-connected!)
	var main_col := bstyle % 3
	for dx in range(1, 15):
		var drop := dx / 5
		var half_h := maxi(2, 5 - (dx / 4))
		var flutter_z := 1 if (dx >= 6 and dx <= 10) else 0
		for dy in range(-half_h, half_h + 1):
			if dx >= 12 and absi(dy) <= 1:
				continue # swallowtail notch!
			var yy := py1 - 6 - drop + dy
			var is_trim := (absi(dy) == half_h) or (dx == 5 or dx == 6)
			st.put_g(px - dx, yy, pz + flutter_z, &"gold" if is_trim else &"banner", 1 if is_trim else main_col)
			if dx == 6 or dx == 10:
				# Bridge flutter Z transition 6-connectedly at both ends of wave!
				st.put_g(px - dx, yy, pz, &"gold" if is_trim else &"banner", 1 if is_trim else main_col)


## Builds a sculpted, grounded voxel Pack Mule laden with twin cargo panniers, water casks & saddle blanket!
static func _build_pack_mule(st: _CaravanBuildState, x0: int, fy: int, cz: int, pack_variant: int, with_lantern: bool) -> void:
	# 1) Four solid grounded legs with dark hooves (y = fy..fy+6)
	var leg_xs := [x0 + 2, x0 + 11]
	var leg_zs := [cz - 2, cz + 2]
	for lx: int in leg_xs:
		for lz: int in leg_zs:
			st.fill_box_g(Vector3i(lx, fy, lz), Vector3i(lx + 1, fy + 1, lz), &"dark", 0)       # iron-shod hoof
			st.fill_box_g(Vector3i(lx, fy + 2, lz), Vector3i(lx + 1, fy + 7, lz), &"mulefur", 1) # sturdy leg

	# 2) Elongated Mule Barrel Torso (x = x0+1..x0+13, y = fy+7..fy+12, z = cz-2..cz+2)
	st.fill_box_g(Vector3i(x0 + 1, fy + 7, cz - 2), Vector3i(x0 + 13, fy + 12, cz + 2), &"mulefur", 0)
	st.fill_box_g(Vector3i(x0 + 2, fy + 12, cz - 1), Vector3i(x0 + 12, fy + 13, cz + 1), &"mulefur", 2) # spine ridge
	# Tail drooping cleanly at rear (x0)
	st.fill_box_g(Vector3i(x0, fy + 6, cz), Vector3i(x0, fy + 11, cz), &"char", 0)

	# 3) Neck, Sculpted Head, Bridle & Signature Long Mule Ears at Front (+X)
	st.fill_box_g(Vector3i(x0 + 12, fy + 10, cz - 1), Vector3i(x0 + 15, fy + 16, cz + 1), &"mulefur", 0)
	st.fill_box_g(Vector3i(x0 + 11, fy + 12, cz), Vector3i(x0 + 13, fy + 17, cz), &"char", 1) # mane crest
	# Head & muzzle reaching forward to x0+18
	st.fill_box_g(Vector3i(x0 + 14, fy + 13, cz - 1), Vector3i(x0 + 18, fy + 16, cz + 1), &"mulefur", 2)
	st.fill_box_g(Vector3i(x0 + 17, fy + 12, cz - 1), Vector3i(x0 + 19, fy + 14, cz + 1), &"mulefur", 3) # muzzle
	st.put_g(x0 + 16, fy + 15, cz - 1, &"dark", 0) # eyes
	st.put_g(x0 + 16, fy + 15, cz + 1, &"dark", 0)
	# Leather halter bridle around snout & neck
	st.fill_box_g(Vector3i(x0 + 16, fy + 12, cz - 1), Vector3i(x0 + 16, fy + 14, cz + 1), &"leather", 0)
	st.put_g(x0 + 16, fy + 11, cz, &"brass", 1) # tether ring
	# Tall signature mule ears!
	st.fill_box_g(Vector3i(x0 + 14, fy + 17, cz - 1), Vector3i(x0 + 15, fy + 20, cz - 1), &"mulefur", 1)
	st.fill_box_g(Vector3i(x0 + 14, fy + 17, cz + 1), Vector3i(x0 + 15, fy + 20, cz + 1), &"mulefur", 1)

	# 4) Woven Saddle Blanket & Heavy Leather Pack-Saddle Frame
	st.fill_box_g(Vector3i(x0 + 3, fy + 9, cz - 3), Vector3i(x0 + 11, fy + 13, cz + 3), &"rug", pack_variant % 3)
	st.fill_box_g(Vector3i(x0 + 4, fy + 13, cz - 2), Vector3i(x0 + 10, fy + 14, cz + 2), &"leather", 0)
	# Leather belly girth strap
	st.fill_box_g(Vector3i(x0 + 7, fy + 6, cz - 2), Vector3i(x0 + 8, fy + 13, cz + 2), &"leather", 1)

	# 5) Twin Bulging Side Pannier Packs, Water Casks & Top Cargo Bundle (strictly 6-connected to saddle!)
	if pack_variant == 0:
		# Spice sacks & strapped wooden water casks
		for side: int in [-1, 1]:
			var pz0 := cz + side * 3
			var pz1 := cz + side * 6
			st.fill_box_g(Vector3i(x0 + 3, fy + 8, mini(pz0, pz1)), Vector3i(x0 + 10, fy + 14, maxi(pz0, pz1)), &"canvas", 0)
			st.fill_box_g(Vector3i(x0 + 5, fy + 8, mini(pz0, pz1)), Vector3i(x0 + 5, fy + 14, maxi(pz0, pz1)), &"rope", 0)
			st.fill_box_g(Vector3i(x0 + 8, fy + 8, mini(pz0, pz1)), Vector3i(x0 + 8, fy + 14, maxi(pz0, pz1)), &"rope", 0)
		st.fill_box_g(Vector3i(x0 + 4, fy + 15, cz - 3), Vector3i(x0 + 10, fy + 17, cz + 3), &"spice", 0)
	elif pack_variant == 1:
		# Rolled dyed guild cloth bolts & lashed timber cargo boxes
		for side: int in [-1, 1]:
			var pz0 := cz + side * 3
			var pz1 := cz + side * 6
			st.fill_box_g(Vector3i(x0 + 3, fy + 8, mini(pz0, pz1)), Vector3i(x0 + 10, fy + 13, maxi(pz0, pz1)), &"plank", 0)
			st.fill_box_g(Vector3i(x0 + 3, fy + 10, mini(pz0, pz1)), Vector3i(x0 + 10, fy + 10, maxi(pz0, pz1)), &"iron", 0)
		st.fill_box_g(Vector3i(x0 + 3, fy + 15, cz - 3), Vector3i(x0 + 11, fy + 18, cz + 3), &"clothbolt", 0)
		st.fill_box_g(Vector3i(x0 + 4, fy + 18, cz - 2), Vector3i(x0 + 10, fy + 19, cz + 2), &"clothbolt", 1)
	else:
		# Twin iron-hooped water casks & brass camp kettle
		for side: int in [-1, 1]:
			var pz0 := cz + side * 3
			var pz1 := cz + side * 6
			st.fill_box_g(Vector3i(x0 + 3, fy + 8, mini(pz0, pz1)), Vector3i(x0 + 11, fy + 13, maxi(pz0, pz1)), &"oak", 0)
			st.fill_box_g(Vector3i(x0 + 5, fy + 8, mini(pz0, pz1)), Vector3i(x0 + 5, fy + 13, maxi(pz0, pz1)), &"iron", 0)
			st.fill_box_g(Vector3i(x0 + 9, fy + 8, mini(pz0, pz1)), Vector3i(x0 + 9, fy + 13, maxi(pz0, pz1)), &"iron", 0)
		st.fill_box_g(Vector3i(x0 + 5, fy + 15, cz - 2), Vector3i(x0 + 9, fy + 18, cz + 2), &"brass", 1)

	# Optional lead mule pack-lantern on wooden crook rising from front saddle pommel
	if with_lantern:
		st.fill_box_g(Vector3i(x0 + 10, fy + 14, cz + 2), Vector3i(x0 + 10, fy + 21, cz + 3), &"iron", 0)
		st.fill_box_g(Vector3i(x0 + 10, fy + 18, cz + 4), Vector3i(x0 + 12, fy + 20, cz + 5), &"lamp", 0)
		st.put_g(x0 + 11, fy + 21, cz + 4, &"brass", 1)
		st.add_light(Vector3(st.wp(x0 + 11, fy + 19, cz + 4)), &"LAMP", 1.2, 5.5)


## Lead Merchant Trestle Table with Balance Scale, Ledger, Spice Jars & Tether Post!
static func _build_merchant_trestle(st: _CaravanBuildState, x0: int, fy: int, z0: int) -> void:
	# Grounded crossed X-legs + sturdy plank tabletop (14 x 12 vox)
	for lx: int in [x0 + 1, x0 + 12]:
		st.line6_g(Vector3i(lx, fy, z0 + 1), Vector3i(lx, fy + 9, z0 + 10), &"oak", 0)
		st.line6_g(Vector3i(lx, fy, z0 + 10), Vector3i(lx, fy + 9, z0 + 1), &"oak", 1)
	st.fill_timber_box(Vector3i(x0 + 1, fy + 4, z0 + 5), Vector3i(x0 + 12, fy + 5, z0 + 6), false, &"doak")
	st.fill_timber_box(Vector3i(x0, fy + 9, z0), Vector3i(x0 + 13, fy + 10, z0 + 11), false, &"plank")
	# Linen merchant runner + brass balance scale + ledger scroll + spice jars on tabletop
	st.fill_box_g(Vector3i(x0 + 3, fy + 11, z0 + 2), Vector3i(x0 + 10, fy + 11, z0 + 9), &"linen", 0)
	# Brass balance scale (strictly 6-connected!)
	st.fill_box_g(Vector3i(x0 + 5, fy + 11, z0 + 5), Vector3i(x0 + 6, fy + 17, z0 + 6), &"brass", 1)
	st.fill_box_g(Vector3i(x0 + 3, fy + 16, z0 + 5), Vector3i(x0 + 8, fy + 16, z0 + 5), &"brass", 2)
	st.fill_box_g(Vector3i(x0 + 3, fy + 14, z0 + 5), Vector3i(x0 + 3, fy + 15, z0 + 5), &"gold", 1)
	st.fill_box_g(Vector3i(x0 + 8, fy + 14, z0 + 5), Vector3i(x0 + 8, fy + 15, z0 + 5), &"gold", 1)
	# Ceramic spice jars & merchant strongbox on trestle
	st.fill_box_g(Vector3i(x0 + 9, fy + 11, z0 + 2), Vector3i(x0 + 11, fy + 14, z0 + 4), &"pot", 0)
	st.fill_box_g(Vector3i(x0 + 9, fy + 11, z0 + 7), Vector3i(x0 + 12, fy + 14, z0 + 10), &"doak", 0)
	st.put_g(x0 + 10, fy + 13, z0 + 10, &"brass", 2)
	# Grounded upright mule hitch-post on west side of trestle (connects to lead mule rope!)
	st.fill_timber_box(Vector3i(x0 - 1, fy - 1, z0 + 5), Vector3i(x0, fy + 13, z0 + 6), true, &"doak")
	st.put_g(x0 - 1, fy + 10, z0 + 6, &"iron", 0)


## Secondary North-South Open Supply Cart forming the east flank of the Roadside Camp Laager!
static func _build_north_south_supply_cart(st: _CaravanBuildState, x0: int, fy: int, z0: int, wwid: int, wlen: int, seed_v: int) -> void:
	var wheel_r := 6
	var axle_y := fy + wheel_r
	var deck_y := axle_y + 2
	var rear_az := z0 + 9
	var front_az := z0 + wlen - 9

	# 4 spoked wheels with axles along X
	_build_spoked_wheel(st, x0 - 2, fy, rear_az, wheel_r, false, &"oak", &"iron")
	_build_spoked_wheel(st, x0 + wwid, fy, rear_az, wheel_r, false, &"oak", &"iron")
	_build_spoked_wheel(st, x0 - 2, fy, front_az, wheel_r, false, &"oak", &"iron")
	_build_spoked_wheel(st, x0 + wwid, fy, front_az, wheel_r, false, &"oak", &"iron")

	st.fill_timber_box(Vector3i(x0 - 1, axle_y - 1, rear_az - 1), Vector3i(x0 + wwid + 1, axle_y + 1, rear_az + 1), false, &"doak")
	st.fill_timber_box(Vector3i(x0 - 1, axle_y - 1, front_az - 1), Vector3i(x0 + wwid + 1, axle_y + 1, front_az + 1), false, &"doak")
	st.fill_timber_box(Vector3i(x0 + 2, axle_y + 1, rear_az - 1), Vector3i(x0 + wwid - 2, deck_y, rear_az + 1), false, &"oak")
	st.fill_timber_box(Vector3i(x0 + 2, axle_y + 1, front_az - 1), Vector3i(x0 + wwid - 2, deck_y, front_az + 1), false, &"oak")

	# Plank deck & low slatted sides + piled cargo crates, barrels & draped canvas tarp!
	st.fill_timber_box(Vector3i(x0 + 1, deck_y, z0 + 2), Vector3i(x0 + wwid - 1, deck_y + 1, z0 + wlen - 2), false, &"plank")
	for lz in range(z0 + 2, z0 + wlen - 1):
		var is_p := (lz == z0 + 2 or lz == z0 + wlen - 2 or posmod(lz - z0, 9) == 0)
		for dy in range(2, 9):
			st.put_g(x0 + 1, deck_y + dy, lz, &"doak" if is_p else &"plank", posmod(lz + dy, 2))
			st.put_g(x0 + wwid - 1, deck_y + dy, lz, &"doak" if is_p else &"plank", posmod(lz + dy, 2))
	st.fill_timber_box(Vector3i(x0 + 2, deck_y + 2, z0 + 2), Vector3i(x0 + wwid - 2, deck_y + 8, z0 + 3), false, &"oak")
	st.fill_timber_box(Vector3i(x0 + 2, deck_y + 2, z0 + wlen - 3), Vector3i(x0 + wwid - 2, deck_y + 8, z0 + wlen - 2), false, &"oak")

	# Cargo load inside supply cart
	_build_cargo_crate(st, x0 + 4, deck_y + 2, z0 + 6, 13, 8, 10, &"plank", &"iron", &"brass")
	_build_banded_barrel(st, x0 + 7, deck_y + 2, z0 + 22, 3, 8, &"oak", &"iron")
	_build_banded_barrel(st, x0 + 14, deck_y + 2, z0 + 22, 3, 8, &"oak", &"iron")
	st.fill_box_g(Vector3i(x0 + 4, deck_y + 2, z0 + 28), Vector3i(x0 + 17, deck_y + 9, z0 + 37), &"clothbolt", seed_v % 4)
	# Half-draped canvas tarp over rear crates
	st.fill_box_g(Vector3i(x0 + 3, deck_y + 10, z0 + 5), Vector3i(x0 + 18, deck_y + 11, z0 + 17), &"canvas", 0)
	st.fill_box_g(Vector3i(x0 + 3, deck_y + 9, z0 + 5), Vector3i(x0 + 18, deck_y + 9, z0 + 6), &"rope", 0)


## Central Campfire Brazier Ring + Wrought-Iron Tripod & Hanging Cooking Cauldron!
static func _build_camp_brazier_and_tripod(st: _CaravanBuildState, cx: int, fy: int, cz: int) -> void:
	# Circular ashlar/cobble stone hearth ring (radius 7)
	for dz in range(-7, 8):
		for dx in range(-7, 8):
			var d := Vector2(dx, dz).length()
			if d >= 5.2 and d <= 7.2:
				st.fill_box_g(Vector3i(cx + dx, fy - 1, cz + dz), Vector3i(cx + dx, fy + 2, cz + dz), &"dstone" if (dx + dz) % 2 == 0 else &"stone", posmod(dx + dz, 2))
			elif d < 5.2:
				st.put_g(cx + dx, fy - 1, cz + dz, &"ash", posmod(dx + dz, 2))
				st.put_g(cx + dx, fy, cz + dz, &"char" if d > 3.2 else &"ember", 0)
	# Crossed charred firewood logs & glowing ember pyramid + bright flickering flame core!
	for k in range(-4, 5):
		st.put_g(cx + k, fy + 1, cz, &"char", 0)
		st.put_g(cx, fy + 1, cz + k, &"char", 1)
		if absi(k) <= 3:
			st.put_g(cx + k, fy + 1, cz + k, &"wood", 0)
			st.put_g(cx + k, fy + 1, cz - k, &"wood", 1)
	# Glowing coal bed & leaping fire tongue (strictly 6-connected!)
	for dz in range(-3, 4):
		for dx in range(-3, 4):
			var d := Vector2(dx, dz).length()
			if d <= 3.1:
				st.put_g(cx + dx, fy + 2, cz + dz, &"hot" if d <= 2.1 else &"ember", 1 if d <= 1.2 else 0)
			if d <= 2.1:
				st.put_g(cx + dx, fy + 3, cz + dz, &"hot", 2 if d <= 1.0 else 1)
			if d <= 1.2:
				st.put_g(cx + dx, fy + 4, cz + dz, &"hot", 2)
				st.put_g(cx + dx, fy + 5, cz + dz, &"hot", 2)
	st.put_g(cx, fy + 6, cz, &"hot", 2)

	# Wrought-iron 3-legged cooking tripod arching cleanly from outside stone ring up to apex (y=fy+18)!
	var apex := Vector3i(cx, fy + 18, cz)
	st.line6_g(Vector3i(cx - 7, fy, cz - 4), apex, &"iron", 0)
	st.line6_g(Vector3i(cx + 7, fy, cz - 4), apex, &"iron", 0)
	st.line6_g(Vector3i(cx, fy, cz + 8), apex, &"iron", 0)
	# Hanging iron chain descending from apex -> suspended blackened iron cooking cauldron above fire!
	st.fill_box_g(Vector3i(cx, fy + 11, cz), Vector3i(cx, fy + 18, cz), &"iron", 1)
	for dy in range(7, 12):
		var cr := 2 if (dy == 7 or dy == 11) else 3
		for dz in range(-cr, cr + 1):
			for dx in range(-cr, cr + 1):
				if absi(dx) + absi(dz) <= cr + 1:
					st.put_g(cx + dx, fy + dy, cz + dz, &"iron", 0)
	# Warm glowing camp fire light illuminating the entire laager!
	st.add_light(Vector3(st.wp(cx, fy + 8, cz)), &"FIRE", 2.4, 11.5)


## Timber Hitching Rail / Tether Post, Water Trough & Golden Hay Bale!
static func _build_tether_post_and_trough(st: _CaravanBuildState, x0: int, fy: int, z0: int) -> void:
	# Twin oak hitching posts + horizontal rail
	st.fill_timber_box(Vector3i(x0, fy - 1, z0 + 3), Vector3i(x0 + 1, fy + 13, z0 + 4), true, &"doak")
	st.fill_timber_box(Vector3i(x0 + 14, fy - 1, z0 + 3), Vector3i(x0 + 15, fy + 13, z0 + 4), true, &"doak")
	st.fill_timber_box(Vector3i(x0, fy + 10, z0 + 3), Vector3i(x0 + 15, fy + 11, z0 + 4), false, &"oak")
	st.put_g(x0 + 7, fy + 10, z0 + 4, &"iron", 0)
	# Wooden watering trough filled with shimmering water
	st.fill_timber_box(Vector3i(x0 + 3, fy, z0), Vector3i(x0 + 12, fy + 4, z0 + 3), false, &"oak")
	st.fill_box_g(Vector3i(x0 + 4, fy + 3, z0 + 1), Vector3i(x0 + 11, fy + 4, z0 + 2), &"water", 1)
	# Tied hay bale beside post
	st.fill_box_g(Vector3i(x0 + 16, fy, z0 + 1), Vector3i(x0 + 22, fy + 5, z0 + 6), &"hay", 1)
	st.fill_box_g(Vector3i(x0 + 18, fy, z0 + 1), Vector3i(x0 + 18, fy + 5, z0 + 6), &"rope", 0)
	st.fill_box_g(Vector3i(x0 + 20, fy, z0 + 1), Vector3i(x0 + 20, fy + 5, z0 + 6), &"rope", 0)


## Timber Sentry Watch Platform overlooking the highway approach with Watch-Lantern & Shield/Spears!
static func _build_sentry_watch_post(st: _CaravanBuildState, x0: int, fy: int, z0: int) -> void:
	# 4 corner oak posts rising to y=20 (platform at y=16, breastwork parapet at y=17..23, watch pole to y=36!)
	var w := 14
	var d := 14
	for px: int in [x0, x0 + w - 2]:
		for pz: int in [z0, z0 + d - 2]:
			st.fill_timber_box(Vector3i(px, fy - 1, pz), Vector3i(px + 1, fy + 24, pz + 1), true, &"doak")
	# Cross X-bracing struts
	st.line6_g(Vector3i(x0 + 1, fy + 2, z0 + d - 1), Vector3i(x0 + w - 2, fy + 15, z0 + d - 1), &"oak", 0)
	st.line6_g(Vector3i(x0 + w - 2, fy + 2, z0 + d - 1), Vector3i(x0 + 1, fy + 15, z0 + d - 1), &"oak", 1)
	# Elevated plank watch deck (y = fy+15..fy+16)
	st.fill_timber_box(Vector3i(x0, fy + 15, z0), Vector3i(x0 + w - 1, fy + 16, z0 + d - 1), false, &"plank")
	# Waist-high timber parapet breastwork around south/east/west edges (north open for ladder!)
	st.fill_timber_box(Vector3i(x0, fy + 17, z0 + d - 2), Vector3i(x0 + w - 1, fy + 23, z0 + d - 1), false, &"oak")
	st.fill_timber_box(Vector3i(x0, fy + 17, z0), Vector3i(x0 + 1, fy + 23, z0 + d - 1), false, &"oak")
	st.fill_timber_box(Vector3i(x0 + w - 2, fy + 17, z0), Vector3i(x0 + w - 1, fy + 23, z0 + d - 1), false, &"oak")
	# Heraldic round guard shield hung on south parapet facing the road
	st.fill_box_g(Vector3i(x0 + 5, fy + 18, z0 + d), Vector3i(x0 + 9, fy + 22, z0 + d), &"banner", 2)
	st.put_g(x0 + 7, fy + 20, z0 + d, &"gold", 2)
	# Leaning timber ladder on north side (6-connected!)
	st.line6_g(Vector3i(x0 + 4, fy, z0 - 4), Vector3i(x0 + 4, fy + 16, z0), &"oak", 0)
	st.line6_g(Vector3i(x0 + 9, fy, z0 - 4), Vector3i(x0 + 9, fy + 16, z0), &"oak", 0)
	for step in range(2, 16, 3):
		var rz := z0 - 4 + (step * 4) / 16
		st.fill_box_g(Vector3i(x0 + 4, fy + step, rz), Vector3i(x0 + 9, fy + step, rz), &"plank", 0)
	# Upright watch spears leaning inside corner + tall lantern gibbet arm holding bright sentry lamp!
	st.fill_box_g(Vector3i(x0 + 2, fy + 17, z0 + 2), Vector3i(x0 + 2, fy + 33, z0 + 2), &"oak", 0)
	st.fill_box_g(Vector3i(x0 + 2, fy + 34, z0 + 2), Vector3i(x0 + 2, fy + 36, z0 + 2), &"steel", 1)
	# Tall lantern post at SW corner of watchtower (x0, z0+d-2) rising to y=36 with overhanging arm & warm lamp
	st.fill_timber_box(Vector3i(x0, fy + 24, z0 + d - 2), Vector3i(x0 + 1, fy + 36, z0 + d - 1), true, &"doak")
	st.fill_box_g(Vector3i(x0 - 4, fy + 35, z0 + d - 1), Vector3i(x0, fy + 36, z0 + d - 1), &"iron", 0)
	st.fill_box_g(Vector3i(x0 - 4, fy + 31, z0 + d - 2), Vector3i(x0 - 2, fy + 34, z0 + d), &"lamp", 0)
	st.fill_box_g(Vector3i(x0 - 4, fy + 30, z0 + d - 2), Vector3i(x0 - 2, fy + 30, z0 + d), &"brass", 1)
	st.add_light(Vector3(st.wp(x0 - 3, fy + 32, z0 + d - 1)), &"LAMP", 1.7, 8.5)


static func _build_cargo_crate(st: _CaravanBuildState, x0: int, fy: int, z0: int, sx: int, sy: int, sz: int, wood_g: StringName, iron_g: StringName, brass_g: StringName) -> void:
	for y in range(fy, fy + sy):
		for lz in range(z0, z0 + sz):
			for lx in range(x0, x0 + sx):
				var edge_x := (lx == x0 or lx == x0 + sx - 1)
				var edge_y := (y == fy or y == fy + sy - 1)
				var edge_z := (lz == z0 or lz == z0 + sz - 1)
				var edges := int(edge_x) + int(edge_y) + int(edge_z)
				if edges >= 2:
					st.put_g(lx, y, lz, iron_g, 0)
				else:
					st.put_g(lx, y, lz, wood_g, posmod(lx + y + lz, 2))
	# Brass clasp on south face
	st.put_g(x0 + sx / 2, fy + sy - 2, z0 + sz - 1, brass_g, 1)


static func _build_banded_barrel(st: _CaravanBuildState, cx: int, fy: int, cz: int, rad: int, hgt: int, wood_g: StringName, iron_g: StringName) -> void:
	for dy in range(0, hgt):
		var is_hoop := (dy == 1 or dy == hgt - 2)
		var r := float(rad) - (0.35 if (dy == 0 or dy == hgt - 1) else 0.0)
		for dz in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				if Vector2(dx, dz).length() <= r + 0.15:
					st.put_g(cx + dx, fy + dy, cz + dz, iron_g if is_hoop else wood_g, posmod(dx + dz, 2))


# ===================================================================== 4-Way Rotation & Deterministic Hash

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
	out["volume"] = dst
	out["lot_origin"] = d_origin
	out["lot_size"] = dest_lot
	out["footprint"] = Rect2i(d_origin.x, d_origin.z, dest_lot.x, dest_lot.z)
	out["bounds"] = AABB(Vector3(d_origin.x, d_origin.y - GROUND_PAD_DEPTH, d_origin.z), Vector3(dest_lot.x, dest_lot.y + GROUND_PAD_DEPTH, dest_lot.z))
	out["door_world_pos"] = _rot_world_pt(res["door_world_pos"], s_origin, canon_lot, d_origin, facing)
	out["door_facing"] = _rot_dir(res["door_facing"], facing)
	out["walk_start_world"] = _rot_world_pt(res["walk_start_world"], s_origin, canon_lot, d_origin, facing)
	out["walk_target_world"] = _rot_world_pt(res["walk_target_world"], s_origin, canon_lot, d_origin, facing)

	var nwp: Array[Vector3i] = []
	for pt: Vector3i in res["walk_waypoints_world"]:
		nwp.append(_rot_world_pt(pt, s_origin, canon_lot, d_origin, facing))
	out["walk_waypoints_world"] = nwp

	var new_anchors := {}
	for ak in res["anchors"]:
		var av: Variant = res["anchors"][ak]
		if av is Vector3i:
			new_anchors[ak] = _rot_world_pt(av, s_origin, canon_lot, d_origin, facing)
		else:
			new_anchors[ak] = av
	out["anchors"] = new_anchors

	var new_inter: Array = []
	for it: Dictionary in res["interactables"]:
		var ni := it.duplicate(true)
		if ni.has("world_pos") and ni["world_pos"] is Vector3i:
			ni["world_pos"] = _rot_world_pt(ni["world_pos"], s_origin, canon_lot, d_origin, facing)
		if ni.has("stand_pos") and ni["stand_pos"] is Vector3i:
			ni["stand_pos"] = _rot_world_pt(ni["stand_pos"], s_origin, canon_lot, d_origin, facing)
		new_inter.append(ni)
	out["interactables"] = new_inter

	var new_lights: Array = []
	for ld: Dictionary in res["lights"]:
		var nl := ld.duplicate(true)
		var lp_i := Vector3i(floori((ld["pos"] as Vector3).x), floori((ld["pos"] as Vector3).y), floori((ld["pos"] as Vector3).z))
		var rp_i := _rot_world_pt(lp_i, s_origin, canon_lot, d_origin, facing)
		nl["pos"] = Vector3(rp_i) + Vector3(0.5, 0.5, 0.5)
		new_lights.append(nl)
	out["lights"] = new_lights

	out["hash"] = _compute_world_hash(dst, d_origin, dest_lot, out)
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
	var meta := {
		"assembly_id": String(res["assembly_id"]),
		"biome": String(res["biome"]),
		"facing": [res["door_facing"].x, res["door_facing"].y, res["door_facing"].z],
		"door": [res["door_world_pos"].x, res["door_world_pos"].y, res["door_world_pos"].z],
	}
	ctx.update(RealmRng.canonical_json(meta).to_utf8_buffer())
	return ctx.finish().hex_encode()


# ===================================================================== Internal Build State

class _CaravanBuildState:
	var vol: VoxelVolume
	var pal: VoxelPalette
	var prof: Dictionary
	var plan: Dictionary
	var origin: Vector3i
	var lot: Vector3i
	var mats: Dictionary

	var door_world_pos: Vector3i
	var door_facing := Vector3i(0, 0, 1)
	var walk_start_world: Vector3i
	var walk_target_world: Vector3i
	var walk_waypoints_world: Array[Vector3i] = []
	var anchors := {}
	var interactables: Array = []
	var lights: Array = []

	func _init(v: VoxelVolume, p: VoxelPalette, pr: Dictionary, pl: Dictionary, o: Vector3i, ls: Vector3i) -> void:
		vol = v
		pal = p
		prof = pr
		plan = pl
		origin = o
		lot = ls
		mats = pr.materials
		door_world_pos = o + Vector3i(ls.x / 2, 0, ls.z - 8)
		walk_start_world = o + Vector3i(12, 0, ls.z - 12)
		walk_target_world = o + Vector3i(ls.x - 12, 0, 12)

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
		vol.set_voxel(p.x, p.y, p.z, id)

	func put_g(lx: int, ly: int, lz: int, group: StringName, idx := -1) -> void:
		var g: StringName = group if pal.groups.has(group) else mats.get(group, &"stone")
		if not pal.groups.has(g):
			g = &"stone"
		var p := wp(lx, ly, lz)
		var arr: Array = pal.groups[g]
		var id: int = arr[clampi(idx, 0, arr.size() - 1)] if idx >= 0 else pal.pick(g, p.x, p.y, p.z)
		put_w(p, id)

	func fill_box_g(a: Vector3i, b: Vector3i, group: StringName, idx := -1) -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					put_g(x, y, z, group, idx)

	func fill_timber_box(a: Vector3i, b: Vector3i, vertical: bool, group := &"") -> void:
		var g: StringName = group if (group != &"" and pal.groups.has(group)) else mats.timber
		if not pal.groups.has(g):
			g = &"wood"
		var arr: Array = pal.groups[g]
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					var p := wp(x, y, z)
					var n := VoxelVolume.hash3(p.x, p.y / 5 if vertical else p.y, p.z) if vertical else VoxelVolume.hash3(p.x / 5, p.y, p.z / 5)
					var idx := 0 if n > 0.72 else (mini(2, arr.size() - 1) if n < 0.14 else mini(1, arr.size() - 1))
					put_w(p, arr[idx])

	func line6_g(a: Vector3i, b: Vector3i, group: StringName, idx := -1) -> void:
		var cur := a
		var steps := absi(b.x - a.x) + absi(b.y - a.y) + absi(b.z - a.z)
		put_g(cur.x, cur.y, cur.z, group, idx)
		if steps == 0:
			return
		for i in range(1, steps + 1):
			var t := float(i) / float(steps)
			var tgt := Vector3i(roundi(lerpf(a.x, b.x, t)), roundi(lerpf(a.y, b.y, t)), roundi(lerpf(a.z, b.z, t)))
			while cur != tgt:
				if cur.y != tgt.y:
					cur.y += signi(tgt.y - cur.y)
				elif cur.x != tgt.x:
					cur.x += signi(tgt.x - cur.x)
				elif cur.z != tgt.z:
					cur.z += signi(tgt.z - cur.z)
				put_g(cur.x, cur.y, cur.z, group, idx)

	func fill_ground_pad(surface_group := &"") -> void:
		var top_g: StringName = surface_group if surface_group != &"" else mats.ground
		if not pal.groups.has(top_g):
			top_g = &"grass"
		var sub_g: StringName = mats.sub
		if not pal.groups.has(sub_g):
			sub_g = &"dirt"
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if ly == -1:
						var p := wp(lx, ly, lz)
						put_w(p, pal.ppick(top_g, p.x, p.y, p.z, 6.0))
					else:
						put_g(lx, ly, lz, sub_g, 0)

	func paint_path(x0: int, z0: int, x1: int, z1: int, group := &"path") -> void:
		var pg: StringName = group if pal.groups.has(group) else &"dirt"
		for lz in range(mini(z0, z1), maxi(z0, z1) + 1):
			for lx in range(mini(x0, x1), maxi(x0, x1) + 1):
				var p := wp(lx, -1, lz)
				put_w(p, pal.ppick(pg, p.x, p.y, p.z, 5.0))

	func add_light(world_pos: Vector3, kind := &"LAMP", energy := 1.4, rng := 6.0) -> void:
		lights.append({"pos": world_pos, "kind": kind, "energy": energy, "range": rng})

	func finalize() -> Dictionary:
		var res := {
			"ok": true,
			"assembly_id": plan["assembly_id"],
			"biome": plan["biome"],
			"seed": int(plan["seed"]),
			"volume": vol,
			"palette": pal,
			"palette_size": (pal.get("_entries") as Array).size(),
			"lot_origin": origin,
			"lot_size": lot,
			"ground_pad_depth": GROUND_PAD_DEPTH,
			"ground_y": origin.y - 1,
			"footprint": Rect2i(origin.x, origin.z, lot.x, lot.z),
			"bounds": AABB(Vector3(origin.x, origin.y - GROUND_PAD_DEPTH, origin.z), Vector3(lot.x, lot.y + GROUND_PAD_DEPTH, lot.z)),
			"door_world_pos": door_world_pos,
			"door_facing": door_facing,
			"walk_start_world": walk_start_world,
			"walk_target_world": walk_target_world,
			"walk_waypoints_world": walk_waypoints_world,
			"anchors": anchors,
			"interactables": interactables,
			"lights": lights,
		}
		res["hash"] = CaravanVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
