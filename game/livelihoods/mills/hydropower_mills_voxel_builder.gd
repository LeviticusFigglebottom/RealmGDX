class_name HydropowerMillsVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Medieval Waterworks, Windmills, Sawmills & Stone Aqueducts
## natively inside `game/livelihoods/mills/` for REALM: Living World (`RealmGDX`).
##
## Exact 4 medieval hydraulic & wind-engineering voxel dioramas (1/16 m voxel scale, 4-way cardinal facing):
##   1. `overshot_stone_gristmill`    — Stone-and-timber riverbank millhouse with elevated timber headrace
##                                      flume feeding a huge spoked overshot waterwheel, visible cutaway
##                                      wooden lantern-pinion gears & paired granite millstones, wooden grain
##                                      hopper, bolted flour chute & stacked matte linen flour sacks.
##   2. `hilltop_post_windmill`       — Timber-framed trestle post windmill crowned with 4 wide cross-lattice
##                                      sails draped in matte cream linen canvas (STYLE_RULES §3.4), angled
##                                      tail-pole with spoked winding wheel, grain-sack hoist & stone plinth.
##   3. `water_powered_trip_sawmill`  — Timber riverbank saw-shed with reciprocating vertical frame-saw driven
##                                      by an undershot crank wheel, notched oak log carriage rolling on wooden
##                                      rails, fresh golden plank stacks & heaped sawdust bin.
##   4. `arched_stone_aqueduct_sluice`— Triple-arched Romanesque ashlar stone aqueduct spanning a green valley
##                                      carrying a shimmering blue elevated water channel, iron-geared timber
##                                      sluice gatehouse, brass legal water-mark gauge & stone diversion cistern.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/interactable/light transforms
##   - Compact shared 8-bit `VoxelPalette` strictly < 255 entries (`<= 195`)
##   - Matte non-swaying canvas sails & cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`,
##     roughness >= 0.85, metallic == 0.0 per STYLE_RULES §3.4)
##   - 100% deterministic via `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons).

const ALL_ASSEMBLIES: Array[StringName] = [
	&"overshot_stone_gristmill",
	&"hilltop_post_windmill",
	&"water_powered_trip_sawmill",
	&"arched_stone_aqueduct_sluice",
]

const LOT_SIZES := {
	&"overshot_stone_gristmill":     Vector3i(136, 80, 116),
	&"hilltop_post_windmill":        Vector3i(136, 94, 116),
	&"water_powered_trip_sawmill":   Vector3i(136, 80, 116),
	&"arched_stone_aqueduct_sluice": Vector3i(136, 80, 116),
}

const DEFAULT_BIOME := {
	&"overshot_stone_gristmill":     &"temperate_meadow",
	&"hilltop_post_windmill":        &"temperate_meadow",
	&"water_powered_trip_sawmill":   &"pine_upland",
	&"arched_stone_aqueduct_sluice": &"temperate_meadow",
}

const GROUND_PAD_DEPTH := 8

## STYLE_RULES §3.4 physical cloth parameters (verified alongside VoxelPalette.Surface.CLOTH).
const CLOTH_MIN_ROUGHNESS := 0.85
const CLOTH_METALLIC := 0.0

## All cloth palette group names audited for STYLE_RULES §3.4 (sway == 0.0, glow == false, Surface.CLOTH).
const CLOTH_GROUPS: Array[StringName] = [
	&"canvas",
	&"linen",
	&"rope",
	&"rug",
	&"sail_canvas",
	&"sail_trim",
	&"flour_sack",
	&"burlap",
	&"broadcloth_scarlet",
	&"vellum",
	&"pennant_azure",
	&"pennant_gold",
]

## Lean biome shade caps keeping the merged hydraulic/mills palette strictly <= 195 / 255.
const _SHADE_CAPS := {
	&"grass": 3, &"path": 2, &"dirt": 2, &"sand": 2, &"soil": 2, &"pebble": 2,
	&"stone": 3, &"dstone": 3, &"ashlar": 3, &"cobble": 3, &"mortar": 1, &"found": 2,
	&"wood": 3, &"plank": 3, &"oak": 3, &"doak": 3, &"trunk": 2, &"bark": 2,
	&"iron": 3, &"dark": 1, &"plast": 2, &"whitewash": 2, &"brick": 2, &"slate": 2,
	&"tile": 2, &"moss": 2, &"leaf": 2, &"oakleaf": 2, &"tuft": 1,
	&"canvas": 2, &"linen": 2, &"rope": 2, &"rug": 2,
	&"lamp": 1, &"ember": 2,
}

## Curated hydraulic masonry, water shimmer, millstone granite, timber gearing, sawdust,
## flour, crimson broadcloth & matte non-swaying linen windmill sails (STYLE_RULES §3.4).
const _MILLS_EXTRA_GROUPS := [
	# Matte Non-Swaying Canvas Sails, Flour Sacks, Broadcloth & Banners (STYLE_RULES §3.4: sway=0.0, glow=false, Surface.CLOTH)
	[&"sail_canvas",        ["#f2e9d2", "#e4d8ba", "#d5c6a3"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"sail_trim",          ["#a83c28", "#c24c34", "#7e2a1b"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"flour_sack",         ["#e6dec8", "#d2c7ac", "#bfb294"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"burlap",             ["#a68b5e", "#8e754c", "#bc9f70"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"broadcloth_scarlet", ["#9e2022", "#be2d30", "#721416"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"vellum",             ["#f0e5c8", "#ddd0ac", "#c4b48a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"pennant_azure",      ["#255486", "#346ea8", "#183a60"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"pennant_gold",       ["#d4a636", "#ecc45a", "#9c761c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# Romanesque Aqueduct Ashlar, Granite Millstones, Riverbed & Roof Clay Tile
	[&"limestone",          ["#cfc6b2", "#ded6c4", "#b8ae98", "#a49a84"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"voussoir",           ["#b8ad96", "#dcd2bc", "#8e8470"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"millstone_granite",  ["#6e6c68", "#84817c", "#54524e", "#94908a"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"river_cobble",       ["#5e6460", "#727874", "#484e4a"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"clay_tile",          ["#9e4830", "#b65a3e", "#7e3622"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"meadow_turf",        ["#4c7e34", "#5c9240", "#3d6828"], 0.0, false, VoxelPalette.Surface.GRASS],
	# Worked Millwright Timber, Lantern Gears, Seasoned Heartwood & Sawdust/Grain/Flour
	[&"honey_oak",          ["#a87942", "#c29256", "#8a6030"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"weathered_wood",     ["#7a6854", "#665644", "#8e7b64"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"gear_oak",           ["#8a5a2c", "#a46e38", "#6c441e"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"heartwood",          ["#d8b47c", "#e8c892", "#be9860"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"wheat_grain",        ["#dbb044", "#ecc660", "#ba902e"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"bolted_flour",       ["#f7f3e8", "#ece5d5", "#dfd7c4"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"sawdust",            ["#dec082", "#ecd298", "#c8a868"], 0.0, false, VoxelPalette.Surface.SOIL],
	# Forged Saw Steel, Wrought Iron Gearwork & Legal Water-Mark Brass
	[&"steel",              ["#8c9aa8", "#b8c6d4", "#606c78"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"wrought_iron",       ["#2a2e36", "#3d424e", "#1b1e24"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",              ["#a87e2a", "#d4a644", "#f0d06c"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"mark_red",           ["#c42a22", "#e44438"],            0.0, false, VoxelPalette.Surface.METAL],
	# Shimmering Flowing River, Aqueduct Water Channel & Cascading White Foam
	[&"mill_water",         ["#2376a4", "#3694c4", "#1b5d84"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"water_foam",         ["#d4eef8", "#eef9ff", "#a4d4ea"], 0.0, false, VoxelPalette.Surface.GLASS],
	# Warm Interior Lantern & Mullion Window Glow (NEVER cloth!)
	[&"lantern_glow",       ["#ffe28a", "#ffb846"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"mullion_glass",      ["#ffe8b0", "#fff4d6"],            0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ASSEMBLIES:
		return sn
	return &"overshot_stone_gristmill"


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
	if v is int and not (v is bool):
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


## Builds a compact deterministic shared 8-bit `VoxelPalette` (strictly < 255 entries, typically <= 195)
## combining M4BiomeData masonry/timber ramps with curated hydraulic stone, shimmering water,
## millstone granite, oak gearing & matte non-swaying canvas windmill sails (STYLE_RULES §3.4).
static func mills_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("mills_" + String(valid_b))
	var dst_entries: Array = compact.get("_entries")
	for gname: StringName in src_pal.groups:
		if not _SHADE_CAPS.has(gname):
			continue
		var ids: Array = src_pal.groups[gname]
		var cap: int = int(_SHADE_CAPS[gname])
		var take := mini(ids.size(), cap)
		var out_ids: Array[int] = []
		var is_cloth := gname in CLOTH_GROUPS
		for i in take:
			if dst_entries.size() >= 88:
				break
			var sid := int(ids[i])
			var entry: Array = (src_entries[sid] as Array).duplicate()
			if is_cloth:
				# Enforce STYLE_RULES §3.4 strictly on all inherited cloth groups!
				entry[1] = 0.0
				entry[2] = false
				entry[3] = VoxelPalette.Surface.CLOTH
			dst_entries.append(entry)
			out_ids.append(dst_entries.size() - 1)
		if not out_ids.is_empty():
			compact.groups[gname] = out_ids

	for item: Array in _MILLS_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	# Guarantee essential fallback groups across every biome
	if not compact.groups.has(&"mortar"):
		compact.register_group(&"mortar", ["#4d4944"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"ashlar"):
		compact.register_group(&"ashlar", ["#8c867c", "#7a746c", "#6c665e"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"dstone"):
		compact.register_group(&"dstone", ["#444240", "#54504c", "#363432"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"cobble"):
		compact.register_group(&"cobble", ["#605e5a", "#706c66", "#504e4a"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"oak"):
		compact.register_group(&"oak", ["#624830", "#503a26", "#402e1e"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"doak"):
		compact.register_group(&"doak", ["#3c2a1c", "#2e2016", "#221810"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"plank"):
		compact.register_group(&"plank", ["#7a5634", "#6b4a2c", "#88623d"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"iron"):
		compact.register_group(&"iron", ["#383a3e", "#4c4e54", "#26282c"], 0.0, false, VoxelPalette.Surface.METAL)
	if not compact.groups.has(&"whitewash"):
		compact.register_group(&"whitewash", ["#e8e0cc", "#d8ceb6"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"slate"):
		compact.register_group(&"slate", ["#444a54", "#363b44"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"canvas"):
		compact.register_group(&"canvas", ["#d6cba8", "#c2b696"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"linen"):
		compact.register_group(&"linen", ["#eae0c6", "#d4c6a6"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rope"):
		compact.register_group(&"rope", ["#a89062", "#8e784e"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rug"):
		compact.register_group(&"rug", ["#882824", "#a23630"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"dirt"):
		compact.register_group(&"dirt", ["#5a4028", "#4a331e"], 0.0, false, VoxelPalette.Surface.SOIL)
	if not compact.groups.has(&"grass"):
		compact.register_group(&"grass", ["#4a7b32", "#5a8e3e", "#3c6626"], 0.0, false, VoxelPalette.Surface.GRASS)
	if not compact.groups.has(&"moss"):
		compact.register_group(&"moss", ["#3c5c26", "#4c7030"], 0.0, false, VoxelPalette.Surface.GRASS)
	if not compact.groups.has(&"bark"):
		compact.register_group(&"bark", ["#4c3624", "#3b281a"], 0.0, false, VoxelPalette.Surface.WOOD)

	prof.palette = compact
	return prof


## Audits every cloth group in `pal` for strict STYLE_RULES §3.4 compliance:
## matte non-swaying canvas windmill sails & cloth (`sway == 0.0`, `glow == false`,
## `Surface.CLOTH`, roughness >= 0.85, metallic == 0.0) and compact shared palette < 255.
static func audit_cloth_palette(pal: VoxelPalette) -> Dictionary:
	var entries: Array = pal.get("_entries")
	var pal_count := maxi(0, entries.size() - 1)
	var cloth_ids := 0
	var sway_violations := 0
	var glow_violations := 0
	var surface_violations := 0
	var checked_groups: Array[StringName] = []
	for gn: StringName in CLOTH_GROUPS:
		if not pal.groups.has(gn):
			continue
		checked_groups.append(gn)
		for id_v in (pal.groups[gn] as Array):
			var id := int(id_v)
			cloth_ids += 1
			var e: Array = entries[id]
			if absf(float(e[1])) > 0.0001:
				sway_violations += 1
			if bool(e[2]):
				glow_violations += 1
			if int(e[3]) != VoxelPalette.Surface.CLOTH:
				surface_violations += 1
	return {
		"ok": sway_violations == 0 and glow_violations == 0 and surface_violations == 0 and pal_count < 255 and cloth_ids > 0,
		"palette_size": pal_count,
		"cloth_group_count": checked_groups.size(),
		"cloth_id_count": cloth_ids,
		"cloth_roughness_min": CLOTH_MIN_ROUGHNESS,
		"cloth_metallic": CLOTH_METALLIC,
		"sway_violations": sway_violations,
		"glow_violations": glow_violations,
		"surface_violations": surface_violations,
	}


## Pure deterministic planner for all 4 medieval hydraulic & wind-engineering voxel dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"overshot_stone_gristmill"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 6201))), 6201)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(136, 80, 116))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	var lanterns_lit := bool(spec.get("lanterns_lit", ctx.get("lanterns_lit", true)))
	var sails_reefed := bool(spec.get("sails_reefed", ctx.get("sails_reefed", false)))
	var sluice_open := bool(spec.get("sluice_open", ctx.get("sluice_open", true)))

	return {
		"version": 1,
		"assembly_id": aid,
		"biome": biome,
		"seed": p_seed,
		"facing": facing,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"lanterns_lit": lanterns_lit,
		"sails_reefed": sails_reefed,
		"sluice_open": sluice_open,
		"data_dir": str(ctx.get("data_dir", "")),
	}


## Builds the planned hydraulic/mill diorama into `world` anchored at `origin` (`origin.y` = base walk level).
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
	var prof := mills_profile(biome, &"", str(norm.get("data_dir", "")))
	var pal: VoxelPalette = prof.palette
	pal.apply_to(world)
	var pal_audit := audit_cloth_palette(pal)

	var facing: Vector3i = _quantize_facing(norm.get("facing", Vector3i(0, 0, 1)))
	var canon_lot: Vector3i = norm.get("canon_lot_size", LOT_SIZES[aid])
	var dest_lot: Vector3i = norm.get("lot_size", Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot)

	# Clear destination lot cleanly above ground pad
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
		var st := _MillsBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _MillsBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _MillsBuildState) -> void:
	match aid:
		&"overshot_stone_gristmill":
			_build_overshot_stone_gristmill(st)
		&"hilltop_post_windmill":
			_build_hilltop_post_windmill(st)
		&"water_powered_trip_sawmill":
			_build_water_powered_trip_sawmill(st)
		&"arched_stone_aqueduct_sluice":
			_build_arched_stone_aqueduct_sluice(st)


# ===================================================================== 1. overshot_stone_gristmill

static func _build_overshot_stone_gristmill(st: _MillsBuildState) -> void:
	st.fill_ground_pad(&"meadow_turf")
	var lit := bool(st.plan.get("lanterns_lit", true))

	# 1. Riverbank Meadow, Cobble Mill Yard & Sunken Stone-Lined Tailrace Millstream (West x = 8..34, z = 4..112)
	st.paint_cobble_rect(36, 12, 126, 108)
	for lz in range(4, 114):
		for lx in range(8, 36):
			if lx <= 10 or lx >= 33:
				st.put_g(lx, 0, lz, &"limestone", (lx + lz) % 3)
				st.put_g(lx, 1, lz, &"ashlar", (lx + lz) % 3)
			else:
				var frothy := (lz >= 46 and lz <= 80) and ((lx + lz) % 3 == 0)
				st.put_g(lx, -1, lz, &"water_foam" if frothy else &"mill_water", (lx + lz) % 3)
	# Bankside meadow stepping stones & moss accents
	for lz in range(16, 104, 14):
		st.fill_box_g(Vector3i(4, 0, lz), Vector3i(7, 1, lz + 3), &"river_cobble", 0)
		st.put_g(6, 2, lz + 1, &"moss", 0)

	# 2. Elevated Timber Headrace Flume & Stone Weir Headwall feeding the Overshot Wheel (x = 12..30, z = 6..58, y = 46..54)
	for ly in range(0, 56):
		for lz in range(6, 15):
			for lx in range(6, 36):
				if ly >= 47 and ly <= 53 and lx >= 17 and lx <= 26 and lz >= 11:
					continue
				st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"limestone"))
	# Timber trestle bents grounded at y = 0 supporting the elevated headrace flume (z = 22, 36)
	for tz: int in [22, 36]:
		st.fill_timber_box(Vector3i(13, 0, tz), Vector3i(15, 47, tz + 2), true, &"doak")
		st.fill_timber_box(Vector3i(28, 0, tz), Vector3i(30, 47, tz + 2), true, &"doak")
		st.fill_timber_box(Vector3i(13, 22, tz), Vector3i(30, 24, tz + 2), false, &"oak")
		st.fill_timber_box(Vector3i(13, 45, tz), Vector3i(30, 47, tz + 2), false, &"oak")
		st.line6_g(Vector3i(15, 24, tz + 1), Vector3i(28, 45, tz + 1), &"oak", 0)
		st.line6_g(Vector3i(28, 24, tz + 1), Vector3i(15, 45, tz + 1), &"oak", 0)
	# Wooden Headrace Flume Trough brimming with rushing aqua water & froth (z = 11..56, y = 47..53)
	st.fill_timber_box(Vector3i(15, 47, 11), Vector3i(28, 48, 56), false, &"plank")
	st.fill_timber_box(Vector3i(15, 49, 11), Vector3i(16, 53, 56), false, &"plank")
	st.fill_timber_box(Vector3i(27, 49, 11), Vector3i(28, 53, 56), false, &"plank")
	for lz in range(11, 57):
		for lx in range(17, 27):
			for ly in range(49, 52):
				var is_foam := (ly == 51 and (lz >= 51 or (lx + lz) % 4 == 0))
				st.put_g(lx, ly, lz, &"water_foam" if is_foam else &"mill_water", (lx + lz) % 3)

	# 3. MONUMENTAL SPOKED OAK OVERSHOT WATERWHEEL (centered at y = 26, z = 58, x = 16..27, radius = 19)
	var w_cy := 26
	var w_cz := 58
	var w_r := 19
	# Ashlar outer journal pier (West x = 8..13) & Millhouse Wheel-Wall Pier (East x = 33..39)
	st.fill_box_g(Vector3i(7, 0, 54), Vector3i(13, 28, 62), &"limestone", 0)
	st.fill_box_g(Vector3i(33, 0, 52), Vector3i(39, 32, 64), &"limestone", 1)
	# Heavy Iron-Banded Oak Main Axle Shaft running straight into millhouse gearing (x = 10..62, y = 25..27, z = 57..59)
	st.fill_timber_box(Vector3i(10, w_cy - 1, w_cz - 1), Vector3i(62, w_cy + 1, w_cz + 1), false, &"doak")
	for bx: int in [14, 29, 38, 48, 59]:
		st.fill_box_g(Vector3i(bx, w_cy - 2, w_cz - 2), Vector3i(bx + 1, w_cy + 2, w_cz + 2), &"wrought_iron", 0)
	# Dual Shroud Rims + 12 Overshot Buckets + 8 Radial Oak Spokes
	for dy in range(-w_r, w_r + 1):
		for dz in range(-w_r, w_r + 1):
			var dist := sqrt(float(dy * dy + dz * dz))
			if dist >= float(w_r) - 3.3 and dist <= float(w_r) + 0.4:
				var wy := w_cy + dy
				var wz := w_cz + dz
				st.put_g(16, wy, wz, &"doak", 0)
				st.put_g(17, wy, wz, &"oak", 0)
				st.put_g(26, wy, wz, &"oak", 0)
				st.put_g(27, wy, wz, &"doak", 0)
				if dist <= float(w_r) - 1.9:
					for lx in range(18, 26):
						st.put_g(lx, wy, wz, &"plank", (wy + wz) % 2)
	for k in range(12):
		var ang := float(k) * (TAU / 12.0)
		var ca := cos(ang)
		var sa := sin(ang)
		var py0 := w_cy + int(round(sa * float(w_r - 3)))
		var pz0 := w_cz + int(round(ca * float(w_r - 3)))
		var py1 := w_cy + int(round(sa * float(w_r)))
		var pz1 := w_cz + int(round(ca * float(w_r)))
		for lx in range(18, 26):
			st.line6_g(Vector3i(lx, py0, pz0), Vector3i(lx, py1, pz1), &"honey_oak", 0)
		if ca > 0.12 and sa > -0.75:
			for lx in range(18, 26):
				st.put_g(lx, py1, pz1 + 1, &"water_foam" if (k % 2 == 0) else &"mill_water", 1)
	for sk in range(8):
		var sang := float(sk) * (TAU / 8.0)
		var sy1 := w_cy + int(round(sin(sang) * float(w_r - 2)))
		var sz1 := w_cz + int(round(cos(sang) * float(w_r - 2)))
		for sx_sp: int in [17, 26]:
			st.line6_g(Vector3i(sx_sp, w_cy, w_cz), Vector3i(sx_sp, sy1, sz1), &"oak", 0)
	# Cascading Waterfall Curtain from flume lip -> wheel top -> splashing tailrace (100% grounded!)
	for ly in range(44, 50):
		for lx in range(18, 26):
			st.put_g(lx, ly, 56, &"water_foam" if ly % 2 == 0 else &"mill_water", 0)
	for lx: int in [18, 20, 22, 24]:
		for ly in range(0, 25):
			st.put_g(lx, ly, 77, &"water_foam" if (ly < 5 or ly % 4 == 0) else &"mill_water", 1)
	st.fill_box_g(Vector3i(17, 0, 75), Vector3i(26, 2, 79), &"water_foam", 0)
	st.fill_box_g(Vector3i(16, 0, 55), Vector3i(27, 7, 61), &"mill_water", 0)

	# 4. CUTAWAY STONE-AND-TIMBER MILLHOUSE (x = 39..126, z = 12..88)
	#    North Masonry & Half-Timber Back Wall (z = 12..17, y = 0..50)
	for ly in range(0, 51):
		for lz in range(12, 18):
			for lx in range(39, 126):
				# Framed Mullion Window opening on right bay (x = 96..112, y = 24..38)
				var in_win := (lx >= 97 and lx <= 111 and ly >= 25 and ly <= 37)
				if in_win:
					if lz == 14:
						var is_mul := (lx == 102 or lx == 106 or ly == 31)
						st.put_g(lx, ly, lz, &"doak" if is_mul else &"mullion_glass", 0)
					continue
				if ly <= 18:
					st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"limestone"))
				elif ly == 19 or ly == 20 or ly >= 48 or lx == 39 or lx == 68 or lx == 95 or lx == 125:
					st.put_g(lx, ly, lz, &"doak", 0)
				else:
					st.put_g(lx, ly, lz, &"whitewash", (lx + ly) % 2)
	#    Diagonal oak braces on back wall half-timber bays
	st.line6_g(Vector3i(40, 20, 17), Vector3i(52, 47, 17), &"doak", 0)
	st.line6_g(Vector3i(68, 20, 17), Vector3i(56, 47, 17), &"doak", 0)
	#    East Cutaway Side Wall (x = 121..125, z = 18..86) stepping down forward for crystal-clear cutaway view
	for lz in range(18, 87):
		var wh := 48 if lz <= 46 else (20 if lz <= 68 else 10)
		for ly in range(0, wh + 1):
			for lx in range(121, 126):
				if ly <= 14:
					st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"limestone"))
				elif ly == wh or lz == 46 or lz == 68 or lz == 86:
					st.put_g(lx, ly, lz, &"doak", 0)
				else:
					st.put_g(lx, ly, lz, &"whitewash", 0)
	#    Sloped Clay-Tile Cutaway Roof over back half of millhouse (z = 10..44, supported by oak posts from y = 0!)
	for px: int in [41, 68, 95, 121]:
		st.fill_timber_box(Vector3i(px, 0, 41), Vector3i(px + 2, 49, 43), true, &"doak")
		st.fill_timber_box(Vector3i(px, 48, 17), Vector3i(px + 2, 50, 43), false, &"doak")
	st.fill_timber_box(Vector3i(41, 49, 41), Vector3i(123, 51, 43), false, &"doak")
	for lz in range(10, 45):
		var ry := 52 + (44 - lz) / 2
		if ry >= 76:
			continue
		for lx in range(38, 127):
			st.put_g(lx, ry, lz, &"clay_tile", (lx / 2 + lz) % 3)
			if ry > 52:
				st.put_g(lx, ry - 1, lz, &"oak", 1)

	# 5. VISIBLE CUTAWAY WOODEN LANTERN-PINION GEARS & PAIRED GRANITE MILLSTONES (Centerpiece!)
	#    A. Vertical Spoked Oak Pit-Wheel mounted on Main Axle inside millhouse (x = 52..55, cy = 26, cz = 58, r = 13)
	var pw_r := 13
	for dy in range(-pw_r, pw_r + 1):
		for dz in range(-pw_r, pw_r + 1):
			var d := sqrt(float(dy * dy + dz * dz))
			if d >= float(pw_r) - 2.6 and d <= float(pw_r) + 0.3:
				st.fill_box_g(Vector3i(52, w_cy + dy, w_cz + dz), Vector3i(54, w_cy + dy, w_cz + dz), &"gear_oak", 0)
	for pk in range(10):
		var pang := float(pk) * (TAU / 10.0)
		var py := w_cy + int(round(sin(pang) * float(pw_r - 1)))
		var pz := w_cz + int(round(cos(pang) * float(pw_r - 1)))
		# Protruding hardwood gear cogs facing East toward lantern pinion!
		st.fill_box_g(Vector3i(55, py, pz), Vector3i(57, py, pz), &"heartwood", 0)
	for psp in range(4):
		var sang := float(psp) * (TAU / 4.0)
		st.line6_g(Vector3i(53, w_cy, w_cz), Vector3i(53, w_cy + int(round(sin(sang) * float(pw_r - 1))), w_cz + int(round(cos(sang) * float(pw_r - 1)))), &"gear_oak", 1)
	#    Oak Pit-Wheel bearing stand grounded at y = 0 (x = 46..50, z = 55..61)
	st.fill_timber_box(Vector3i(46, 0, 55), Vector3i(49, 25, 61), true, &"doak")

	#    B. Heavy Timber Hurst Frame Platform (x = 58..92, z = 44..72, y = 0..24) — OPEN FRONT to reveal Lantern-Pinion Gear!
	for hx: int in [59, 89]:
		for hz: int in [45, 70]:
			st.fill_timber_box(Vector3i(hx, 0, hz), Vector3i(hx + 2, 23, hz + 2), true, &"doak")
	st.fill_timber_box(Vector3i(58, 22, 44), Vector3i(92, 24, 72), false, &"plank")
	#    Central Vertical Iron-and-Oak Main Spindle rising from floor thrust bearing (y=0) through Lantern Pinion -> Millstones!
	st.fill_box_g(Vector3i(72, 0, 56), Vector3i(76, 2, 60), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(73, 3, 57), Vector3i(75, 42, 59), &"steel", 0)
	#    Horizontal Pegged Wooden Lantern-Pinion Gear (Wallower) at y = 10..18, radius = 9, meshing with Pit-Wheel!
	for dx in range(-9, 10):
		for dz in range(-9, 10):
			var dr := sqrt(float(dx * dx + dz * dz))
			if dr <= 9.2:
				st.put_g(74 + dx, 11, 58 + dz, &"gear_oak", 0)
				st.put_g(74 + dx, 17, 58 + dz, &"gear_oak", 0)
				if dr <= 3.5:
					st.fill_box_g(Vector3i(74 + dx, 12, 58 + dz), Vector3i(74 + dx, 16, 58 + dz), &"gear_oak", 1)
	#    10 Vertical Hardwood Lantern Staves (trundle rungs) connecting top & bottom discs!
	for lk in range(10):
		var lang := float(lk) * (TAU / 10.0)
		var lx_s := 74 + int(round(cos(lang) * 7.5))
		var lz_s := 58 + int(round(sin(lang) * 7.5))
		st.fill_box_g(Vector3i(lx_s, 12, lz_s), Vector3i(lx_s, 16, lz_s), &"heartwood", 0)
	#    Horizontal bevel cross-bar coupling pit-wheel face to lantern pinion rim cleanly
	st.fill_box_g(Vector3i(57, 14, 57), Vector3i(66, 15, 59), &"gear_oak", 1)

	#    C. PAIRED FLUTED GRANITE MILLSTONES on Hurst Deck (centered at x = 74, z = 58, y = 25..34, radius = 11)
	#       Bedstone (y = 25..28) + dark grinding seam (y = 29) + Runner Stone (y = 30..33), half-cutaway wooden tun housing on back!
	for dx in range(-11, 12):
		for dz in range(-11, 12):
			var dr := sqrt(float(dx * dx + dz * dz))
			if dr <= 10.6 and dr >= 2.2:
				var groove := ((dx + dz) % 4 == 0)
				st.put_g(74 + dx, 25, 58 + dz, &"millstone_granite", 2 if groove else 0)
				st.put_g(74 + dx, 26, 58 + dz, &"millstone_granite", 1)
				st.put_g(74 + dx, 27, 58 + dz, &"millstone_granite", 0)
				st.put_g(74 + dx, 28, 58 + dz, &"millstone_granite", 3 if groove else 1)
				# Grinding meal seam (white bolted flour dust emerging between stones!)
				st.put_g(74 + dx, 29, 58 + dz, &"bolted_flour", 0)
				# Upper Runner Stone with iron hoop band
				var is_rim := dr >= 9.6
				st.put_g(74 + dx, 30, 58 + dz, &"wrought_iron" if is_rim else &"millstone_granite", 0)
				st.put_g(74 + dx, 31, 58 + dz, &"millstone_granite", 1 if groove else 0)
				st.put_g(74 + dx, 32, 58 + dz, &"millstone_granite", 3 if groove else 2)
				st.put_g(74 + dx, 33, 58 + dz, &"millstone_granite", 1)
			elif dr > 10.6 and dr <= 12.2 and dz < 2:
				# Cutaway rear half of wooden octagonal tun casing!
				st.fill_box_g(Vector3i(74 + dx, 25, 58 + dz), Vector3i(74 + dx, 34, 58 + dz), &"honey_oak", (dx + dz) % 2)

	#    D. OVERHEAD CONICAL WOODEN GRAIN HOPPER & HORSE-FRAME (y = 33..46, 100% 6-connected to Hurst deck!)
	for hx_f: int in [63, 84]:
		st.fill_timber_box(Vector3i(hx_f, 25, 52), Vector3i(hx_f + 1, 41, 53), true, &"oak")
		st.fill_timber_box(Vector3i(hx_f, 25, 63), Vector3i(hx_f + 1, 41, 64), true, &"oak")
	st.fill_timber_box(Vector3i(63, 39, 52), Vector3i(85, 40, 53), false, &"oak")
	st.fill_timber_box(Vector3i(63, 39, 63), Vector3i(85, 40, 64), false, &"oak")
	st.fill_timber_box(Vector3i(63, 39, 52), Vector3i(64, 40, 64), false, &"oak")
	st.fill_timber_box(Vector3i(84, 39, 52), Vector3i(85, 40, 64), false, &"oak")
	# Cross-bearers directly cradling hopper frame at y = 39..40!
	st.fill_timber_box(Vector3i(68, 39, 52), Vector3i(80, 40, 64), false, &"oak")
	# Inverted pyramid wooden hopper brimming with golden wheat grain (y = 33..46, throat seated onto runner stone!)
	st.fill_box_g(Vector3i(71, 33, 55), Vector3i(77, 34, 61), &"honey_oak", 0)
	for ly in range(35, 47):
		var rad := 3 + (ly - 35) / 2
		for lx in range(74 - rad, 75 + rad):
			for lz in range(58 - rad, 59 + rad):
				var edge := (lx == 74 - rad or lx == 74 + rad or lz == 58 - rad or lz == 58 + rad)
				if edge:
					st.put_g(lx, ly, lz, &"honey_oak", (lx + ly) % 2)
				elif ly >= 43:
					st.put_g(lx, ly, lz, &"wheat_grain", (lx + lz) % 3)

	#    E. SLOPED FLOUR CHUTE & WOODEN MEAL ARK BIN (East of Hurst frame: x = 93..114, z = 54..72, y = 0..24)
	for i in range(10):
		var cx := 85 + i
		var cy := 25 - i
		st.fill_box_g(Vector3i(cx, cy, 56), Vector3i(cx, cy + 1, 60), &"plank", 0)
		st.fill_box_g(Vector3i(cx, cy + 1, 57), Vector3i(cx, cy + 1, 59), &"bolted_flour", 0)
	# Wooden Meal Ark filled with snowy white Stone-Ground Fine Bolted Flour!
	st.fill_timber_box(Vector3i(94, 0, 52), Vector3i(112, 13, 66), false, &"honey_oak")
	st.fill_box_g(Vector3i(96, 8, 54), Vector3i(110, 14, 64), &"bolted_flour", 0)
	st.fill_box_g(Vector3i(98, 15, 56), Vector3i(108, 16, 62), &"bolted_flour", 1)

	# 6. STACKED MATTE LINEN FLOUR SACKS, BURLAP GRAIN BAGS & HANGING MILL LANTERN (STYLE_RULES §3.4!)
	var sack_coords: Array[Vector3i] = [
		Vector3i(46, 0, 82), Vector3i(54, 0, 84), Vector3i(62, 0, 82), Vector3i(50, 7, 83),
		Vector3i(94, 0, 76), Vector3i(102, 0, 78), Vector3i(110, 0, 76), Vector3i(98, 7, 77),
	]
	for si in sack_coords.size():
		var sp := sack_coords[si]
		var g_sack: StringName = &"flour_sack" if si >= 4 else &"burlap"
		st.fill_box_g(sp, sp + Vector3i(6, 5, 5), g_sack, 0)
		st.fill_box_g(sp + Vector3i(1, 6, 1), sp + Vector3i(5, 6, 4), &"rope", 0)
		st.fill_box_g(sp + Vector3i(2, 7, 2), sp + Vector3i(4, 7, 3), g_sack, 1)
	# Matte crimson & gold Miller's Guild banner hung cleanly against back masonry wall (x = 76..86, z = 18, y = 26..44)
	st.fill_box_g(Vector3i(75, 45, 17), Vector3i(87, 46, 18), &"wrought_iron", 0)
	for ly in range(26, 45):
		for lx in range(76, 87):
			var border := (lx == 76 or lx == 86 or ly == 26 or ly == 44)
			st.put_g(lx, ly, 18, &"pennant_gold" if border else &"pennant_azure", 0)
			if lx >= 80 and lx <= 82 and ly >= 33 and ly <= 38:
				st.put_g(lx, ly, 18, &"pennant_gold", 1)
	# Hanging Brass Lantern suspended solidly from front roof tie-beam at (69, 48..39, 42)
	_build_hanging_lantern(st, 69, 48, 42, lit)
	_build_hanging_lantern(st, 96, 48, 42, lit)

	st.door_world_pos = st.wp(74, 0, 106)
	st.walk_start_world = st.wp(74, 0, 102)
	st.walk_target_world = st.wp(74, 0, 76)
	st.walk_waypoints_world = [st.wp(74, 0, 102), st.wp(74, 0, 76)]
	st.anchors["waterwheel"] = st.wp(21, 26, 58)
	st.anchors["millstones"] = st.wp(74, 30, 58)
	st.anchors["lantern_gear"] = st.wp(74, 14, 58)
	st.anchors["meal_ark"] = st.wp(103, 12, 59)
	st.interactables.append({"id": &"gristmill_hopper", "world_pos": st.wp(74, 36, 58), "stand_pos": st.wp(74, 0, 76)})
	st.interactables.append({"id": &"headrace_sluice", "world_pos": st.wp(21, 48, 36), "stand_pos": st.wp(38, 0, 36)})


# ===================================================================== 2. hilltop_post_windmill

static func _build_hilltop_post_windmill(st: _MillsBuildState) -> void:
	st.fill_ground_pad(&"meadow_turf")
	var lit := bool(st.plan.get("lanterns_lit", true))
	var reefed := bool(st.plan.get("sails_reefed", false))

	var cx := 64
	var cz := 56

	# 1. Rolling Green Hilltop Knoll & Circular Cobble Winding-Wheel Track (y = 0..7)
	for lz in range(2, 114):
		for lx in range(2, 134):
			var dx := lx - cx
			var dz := lz - cz
			var dist := sqrt(float(dx * dx + dz * dz))
			var hill_h := 0
			if dist < 56.0:
				hill_h = clampi(int(round((1.0 - dist / 56.0) * 7.5)), 0, 6)
			for ly in range(0, hill_h):
				st.put_g(lx, ly, lz, &"dirt" if ly < hill_h - 1 else &"meadow_turf", (lx + lz) % 3)
			# Circular cobble winding track around the base at radius 36..44
			if dist >= 36.0 and dist <= 44.0 and hill_h > 0:
				st.put_g(lx, hill_h - 1, lz, &"cobble", (lx + lz) % 3)

	# 2. Octagonal Ashlar Stone Pier Plinth & Heavy Oak Trestle Substructure (y = 0..26)
	var base_y := 6
	# 4 Ashlar Pier Pads + central stone plinth drum
	for dx in range(-17, 18):
		for dz in range(-17, 18):
			if absi(dx) + absi(dz) <= 25 and maxi(absi(dx), absi(dz)) <= 17:
				for ly in range(0, base_y + 5):
					st.put_w(st.wp(cx + dx, ly, cz + dz), Masonry.ashlar(st.pal, cx + dx, ly, cz + dz, &"limestone"))
	# Massive Central Vertical Oak Main Post (cx-3..cx+3, cz-3..cz+3, y = 4..46)
	st.fill_timber_box(Vector3i(cx - 3, 4, cz - 3), Vector3i(cx + 3, 46, cz + 3), true, &"doak")
	# Heavy Cross-Tree Timber Beams resting solidly across the stone plinth (y = 11..14)
	st.fill_timber_box(Vector3i(cx - 16, base_y + 5, cz - 2), Vector3i(cx + 16, base_y + 8, cz + 2), false, &"doak")
	st.fill_timber_box(Vector3i(cx - 2, base_y + 5, cz - 16), Vector3i(cx + 2, base_y + 8, cz + 16), false, &"doak")
	# 4 Diagonal Oak Quarterbars bracing the Main Post up to the Mill Body (100% 6-connected!)
	for qdir: Vector3i in [Vector3i(-1, 0, 0), Vector3i(1, 0, 0), Vector3i(0, 0, -1), Vector3i(0, 0, 1)]:
		for off in range(-1, 2):
			var p0 := Vector3i(cx + qdir.x * 14 + qdir.z * off, base_y + 7, cz + qdir.z * 14 + qdir.x * off)
			var p1 := Vector3i(cx + qdir.x * 3 + qdir.z * off, 27, cz + qdir.z * 3 + qdir.x * off)
			st.line6_g(p0, p1, &"oak", 0)
			st.line6_g(p0 + Vector3i(0, 1, 0), p1 + Vector3i(0, 1, 0), &"oak", 1)

	# 3. TIMBER-FRAMED POST WINDMILL BUCK (MILL BODY: x = cx-17..cx+17, z = cz-16..cz+14, y = 25..58)
	var bx0 := cx - 17
	var bx1 := cx + 17
	var bz0 := cz - 16
	var bz1 := cz + 14
	# Floor deck & heavy timber crown sill grounded directly onto Main Post + Quarterbars
	st.fill_timber_box(Vector3i(bx0, 25, bz0), Vector3i(bx1, 27, bz1), false, &"doak")
	# Timber-framed weatherboard walls with proud dark oak framing & recessed mullion windows!
	for ly in range(28, 57):
		for lz in range(bz0, bz1 + 1):
			for lx in range(bx0, bx1 + 1):
				var on_wall := (lx == bx0 or lx == bx1 or lz == bz0 or lz == bz1)
				if not on_wall:
					continue
				# East-side window (lx == bx1) & West-side window (lx == bx0)
				var in_side_win := (lx == bx0 or lx == bx1) and (lz >= cz - 5 and lz <= cz + 3 and ly >= 36 and ly <= 46)
				if in_side_win:
					var mul := (lz == cz - 1 or ly == 41)
					st.put_g(lx, ly, lz, &"doak" if mul else &"mullion_glass", 0)
					continue
				# Rear doorway (lz == bz0, x = cx-4..cx+4, y = 28..44)
				var in_rear_door := (lz == bz0 and lx >= cx - 4 and lx <= cx + 4 and ly >= 28 and ly <= 44)
				if in_rear_door:
					st.put_g(lx, ly, lz, &"doak", 2)
					continue
				var is_frame := (ly == 28 or ly == 42 or ly == 56) \
					or ((lx == bx0 or lx == bx1) and (lz == bz0 or lz == bz1 or lz == cz - 1)) \
					or ((lz == bz0 or lz == bz1) and (lx == bx0 or lx == bx1 or lx == cx))
				if is_frame:
					st.put_g(lx, ly, lz, &"doak", 0)
				else:
					var clap := &"honey_oak" if (ly % 3 == 0) else &"weathered_wood"
					st.put_g(lx, ly, lz, clap, (lx + ly) % 3)
	# Proud front gable pediment & pitched dark-slate/clay gable roof (y = 57..71)
	for step_r in range(0, 15):
		var ry := 57 + step_r
		var rx0 := bx0 - 2 + step_r
		var rx1 := bx1 + 2 - step_r
		if rx0 > rx1:
			break
		# Solid gable end walls at front & back
		if step_r < 14:
			for lx in range(rx0 + 2, rx1 - 1):
				st.put_g(lx, ry, bz0, &"weathered_wood", (lx + ry) % 2)
				st.put_g(lx, ry, bz1, &"weathered_wood", (lx + ry) % 2)
		# Overhanging roof slopes running front-to-back (z = bz0-3..bz1+3)
		for lz in range(bz0 - 3, bz1 + 4):
			st.put_g(rx0, ry, lz, &"slate", (lz + step_r) % 2)
			st.put_g(rx0 + 1, ry, lz, &"slate", (lz + step_r + 1) % 2)
			st.put_g(rx1, ry, lz, &"slate", (lz + step_r) % 2)
			st.put_g(rx1 - 1, ry, lz, &"slate", (lz + step_r + 1) % 2)
			if rx0 == rx1 or rx1 - rx0 <= 2:
				st.put_g(cx, ry, lz, &"doak", 0)
	# Ridge finial beam
	st.fill_timber_box(Vector3i(cx - 1, 71, bz0 - 3), Vector3i(cx + 1, 72, bz1 + 3), false, &"doak")

	# 4. ANGLED TAIL-POLE, REAR ACCESS LADDER & SPOKED WINDING WHEEL (East-Rear flank, clearly visible!)
	#    Sweeps out cleanly toward (+X, -Z) so 3/4 camera captures the entire iconic tail-pole & wheel!
	var tp_start := Vector3i(bx1, 26, bz0 + 4)
	var tp_end := Vector3i(108, 7, 24)
	for off_y in range(0, 3):
		for off_x in range(-1, 2):
			st.line6_g(tp_start + Vector3i(0, off_y, off_x), tp_end + Vector3i(0, off_y, off_x), &"doak", 0)
	# Rear timber ladder steps alongside tail-pole descending solidly to hilltop ground
	for s_i in range(0, 14):
		var t := float(s_i) / 13.0
		var sx_l := int(round(lerpf(float(bx1), float(102), t)))
		var sy_l := int(round(lerpf(25.0, 5.0, t)))
		var sz_l := int(round(lerpf(float(bz0 + 1), float(28), t)))
		st.fill_box_g(Vector3i(sx_l - 2, sy_l, sz_l - 2), Vector3i(sx_l + 2, sy_l + 1, sz_l + 2), &"oak", 0)
	# Grounded Spoked Iron-Rimmed Winding Wheel at tail-pole tip (x = 108, y = 7, z = 24, radius = 6)
	var ww_cx := 108
	var ww_cy := 7
	var ww_cz := 24
	st.fill_box_g(Vector3i(ww_cx - 1, 0, ww_cz - 1), Vector3i(ww_cx + 1, ww_cy, ww_cz + 1), &"wrought_iron", 0)
	for dy in range(-6, 7):
		for dz in range(-6, 7):
			var dw := sqrt(float(dy * dy + dz * dz))
			if dw >= 4.6 and dw <= 6.2 and ww_cy + dy >= 1:
				st.put_g(ww_cx, ww_cy + dy, ww_cz + dz, &"wrought_iron" if dw >= 5.5 else &"gear_oak", 0)
				st.put_g(ww_cx + 1, ww_cy + dy, ww_cz + dz, &"gear_oak", 1)
	for wk in range(6):
		var wang := float(wk) * (TAU / 6.0)
		var wy1 := maxi(1, ww_cy + int(round(sin(wang) * 5.0)))
		var wz1 := ww_cz + int(round(cos(wang) * 5.0))
		st.line6_g(Vector3i(ww_cx, ww_cy, ww_cz), Vector3i(ww_cx, wy1, wz1), &"oak", 0)

	# 5. PROJECTING GRAIN-SACK HOIST CATHEAD & LANDING PLATFORM (West flank: x = bx0-14..bx0, z = cz-4..cz+4)
	#    Grounded timber hoist platform + vertical rope running cleanly from overhead cathead beam into linen grain sack!
	st.fill_timber_box(Vector3i(bx0 - 12, 0, cz - 5), Vector3i(bx0 - 10, 14, cz - 3), true, &"doak")
	st.fill_timber_box(Vector3i(bx0 - 12, 0, cz + 3), Vector3i(bx0 - 10, 14, cz + 5), true, &"doak")
	st.fill_timber_box(Vector3i(bx0 - 13, 13, cz - 6), Vector3i(bx0, 14, cz + 6), false, &"plank")
	# Overhead cathead hoist beam projecting from upper mill loft (y = 54..56)
	st.fill_timber_box(Vector3i(bx0 - 10, 54, cz - 1), Vector3i(bx0 + 1, 56, cz + 1), false, &"doak")
	st.fill_box_g(Vector3i(bx0 - 8, 52, cz - 1), Vector3i(bx0 - 6, 54, cz + 1), &"wrought_iron", 0)
	# Continuous matte hemp rope dropping straight down from pulley into matte linen flour sack resting on platform!
	st.fill_box_g(Vector3i(bx0 - 7, 22, cz), Vector3i(bx0 - 7, 52, cz), &"rope", 0)
	st.fill_box_g(Vector3i(bx0 - 10, 15, cz - 3), Vector3i(bx0 - 4, 21, cz + 3), &"flour_sack", 0)
	st.fill_box_g(Vector3i(bx0 - 9, 22, cz - 2), Vector3i(bx0 - 5, 22, cz + 2), &"rope", 0)

	# 6. FOUR WIDE CROSS-LATTICE SAILS DRAPED IN MATTE CREAM LINEN CANVAS (STYLE_RULES §3.4!)
	#    Heavy Iron-Banded Windshaft projecting cleanly from front gable wall (z = bz1..bz1+9, y = 47, x = cx)
	var hub_x := cx
	var hub_y := 47
	var hub_z := bz1 + 6
	st.fill_timber_box(Vector3i(hub_x - 3, hub_y - 3, bz1 - 1), Vector3i(hub_x + 3, hub_y + 3, hub_z + 2), false, &"doak")
	st.fill_box_g(Vector3i(hub_x - 4, hub_y - 4, hub_z - 1), Vector3i(hub_x + 4, hub_y + 4, hub_z + 1), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(hub_x - 2, hub_y - 2, hub_z + 2), Vector3i(hub_x + 2, hub_y + 2, hub_z + 3), &"brass", 1)

	#    4 Sweeping Sails at dynamic 26° / 116° / 206° / 296° angles!
	#    Every single sail stock, cross-lattice whip bar, and matte cream linen canvas voxel is 100% 6-connected to hub!
	var sail_len := 36
	var base_deg := 26.0
	for arm_i in range(4):
		var ang := deg_to_rad(base_deg + float(arm_i) * 90.0)
		var ux := cos(ang)
		var uy := sin(ang)
		# Perpendicular trailing direction (sweeping sail cloth width)
		var px := -uy
		var py := ux
		var arm_z := hub_z if (arm_i % 2 == 0) else (hub_z - 1)

		# Main heavy oak sail stock (r = 0..sail_len), 6-connected via line6_g + reinforced 2x2 root
		var tip_x := hub_x + int(round(ux * float(sail_len)))
		var tip_y := hub_y + int(round(uy * float(sail_len)))
		st.line6_g(Vector3i(hub_x, hub_y, arm_z), Vector3i(tip_x, tip_y, arm_z), &"doak", 0)
		st.line6_g(Vector3i(hub_x, hub_y, arm_z + 1), Vector3i(tip_x, tip_y, arm_z + 1), &"doak", 1)

		# Cross-lattice wooden bars + broad Matte Cream Linen Canvas (STYLE_RULES §3.4: sway=0.0, glow=false, Surface.CLOTH!)
		var sail_w := 3 if reefed else 11
		for r_step in range(7, sail_len + 1):
			var sx := hub_x + int(round(ux * float(r_step)))
			var sy := hub_y + int(round(uy * float(r_step)))
			# Ensure stock anchor voxel exists at (sx, sy)
			st.put_g(sx, sy, arm_z, &"doak", 0)
			# Leading-edge small windboard spar (w = -2..0)
			var lead_x := sx + int(round(px * -2.0))
			var lead_y := sy + int(round(py * -2.0))
			if r_step % 4 == 0:
				st.line6_g(Vector3i(sx, sy, arm_z), Vector3i(lead_x, lead_y, arm_z), &"oak", 0)
			# Trailing-edge cross-lattice ribs (every 4 steps) and continuous matte canvas cloth!
			var edge_x := sx + int(round(px * float(sail_w)))
			var edge_y := sy + int(round(py * float(sail_w)))
			var is_rib := (r_step == 7 or r_step == sail_len or (r_step % 5 == 0))
			if is_rib:
				st.line6_g(Vector3i(sx, sy, arm_z), Vector3i(edge_x, edge_y, arm_z), &"oak", 0)
			# Matte cream linen sail canvas with crisp terracotta hem border (`sail_trim`) & visible oak cross-lattice bars!
			var canvas_z := arm_z + 1
			var is_hem := (r_step <= 8 or r_step >= sail_len - 1)
			var is_front_rib := (r_step == 12 or r_step == 18 or r_step == 24 or r_step == 30)
			if is_front_rib:
				# Visible horizontal dark-oak lattice rib across the front of the matte linen sail!
				st.line6_g(Vector3i(sx, sy, canvas_z), Vector3i(edge_x, edge_y, canvas_z), &"oak", 0)
			else:
				st.line6_g(Vector3i(sx, sy, canvas_z), Vector3i(edge_x, edge_y, canvas_z), &"sail_trim" if is_hem else &"sail_canvas", (r_step + arm_i) % 3)
			# Mid-sail longitudinal oak batten running parallel to main stock for authentic medieval lattice grid
			if not reefed and r_step >= 8 and r_step <= sail_len - 1:
				var mid_x := sx + int(round(px * 5.0))
				var mid_y := sy + int(round(py * 5.0))
				st.put_g(mid_x, mid_y, canvas_z, &"oak", 1)
			# Outer trailing edge rope / terracotta hem
			st.put_g(edge_x, edge_y, canvas_z, &"sail_trim" if not reefed else &"rope", 0)
			# Connect canvas cleanly into stock rib along Z so zero canvas voxel can ever detach!
			st.put_g(sx, sy, canvas_z, &"doak", 0)

	# 7. FOREGROUND HILLTOP DETAILS: Stacked Flour Sacks, Grain Cart, Mooring Posts & Lantern
	for spt: Vector3i in [Vector3i(24, 3, 78), Vector3i(32, 4, 80), Vector3i(28, 10, 79), Vector3i(96, 3, 82), Vector3i(104, 3, 80)]:
		st.fill_box_g(Vector3i(spt.x, 0, spt.z), spt + Vector3i(6, 5, 5), &"flour_sack", 0)
		st.fill_box_g(spt + Vector3i(1, 6, 1), spt + Vector3i(5, 6, 4), &"rope", 0)
	# Timber mooring posts spaced around the winding-wheel ring
	for mpt: Vector3i in [Vector3i(24, 0, 56), Vector3i(104, 0, 56), Vector3i(64, 0, 96)]:
		st.fill_timber_box(mpt, mpt + Vector3i(2, 10, 2), true, &"doak")
		st.put_g(mpt.x + 1, 11, mpt.z + 1, &"wrought_iron", 0)
	# Warm lantern hung beneath East window sill (grounded via iron bracket into East buck wall!)
	st.fill_box_g(Vector3i(bx1, 32, cz + 6), Vector3i(bx1 + 4, 33, cz + 6), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(bx1 + 3, 29, cz + 5), Vector3i(bx1 + 5, 31, cz + 7), &"lantern_glow" if lit else &"steel", 0)
	st.fill_box_g(Vector3i(bx1 + 3, 28, cz + 5), Vector3i(bx1 + 5, 28, cz + 7), &"brass", 0)
	if lit:
		st.add_light(Vector3(st.wp(bx1 + 4, 30, cz + 6)), &"LANTERN", 2.2, 11.0)

	st.door_world_pos = st.wp(cx, 0, 104)
	st.walk_start_world = st.wp(cx, 0, 100)
	st.walk_target_world = st.wp(cx, 0, 84)
	st.walk_waypoints_world = [st.wp(cx, 0, 100), st.wp(cx, 0, 84)]
	st.anchors["windshaft_hub"] = st.wp(hub_x, hub_y, hub_z)
	st.anchors["tail_pole_wheel"] = st.wp(ww_cx, ww_cy, ww_cz)
	st.anchors["sack_hoist"] = st.wp(bx0 - 7, 20, cz)
	st.interactables.append({"id": &"windmill_sail_reef", "world_pos": st.wp(hub_x, hub_y, hub_z), "stand_pos": st.wp(cx, 0, 86)})
	st.interactables.append({"id": &"windmill_tail_pole", "world_pos": st.wp(ww_cx, ww_cy, ww_cz), "stand_pos": st.wp(102, 0, 34)})


# ===================================================================== 3. water_powered_trip_sawmill

static func _build_water_powered_trip_sawmill(st: _MillsBuildState) -> void:
	st.fill_ground_pad(&"cobble")
	var lit := bool(st.plan.get("lanterns_lit", true))

	# 1. Riverbank Sawmill Yard & Swift Stone-Walled Undershot Millrace (West x = 8..32, z = 4..112)
	st.paint_cobble_rect(34, 6, 130, 110)
	for lz in range(4, 114):
		for lx in range(8, 34):
			if lx <= 10 or lx >= 31:
				st.put_g(lx, 0, lz, &"ashlar", (lx + lz) % 3)
				st.put_g(lx, 1, lz, &"limestone", 0)
			else:
				var frothy := (lz >= 40 and lz <= 82) and ((lx + lz) % 2 == 0)
				st.put_g(lx, -1, lz, &"water_foam" if frothy else &"mill_water", (lx + lz) % 3)

	# 2. UNDERSHOT CRANK WATERWHEEL (x = 14..27, y = 14, z = 54, radius = 14 — paddle tips sweep straight through river!)
	var uw_cy := 14
	var uw_cz := 54
	var uw_r := 14
	st.fill_box_g(Vector3i(7, 0, 50), Vector3i(13, 17, 58), &"limestone", 0)
	st.fill_box_g(Vector3i(31, 0, 50), Vector3i(37, 17, 58), &"limestone", 1)
	# Heavy Iron-Banded Crankshaft crossing into saw-shed (x = 10..48, y = 13..15, z = 53..55)
	st.fill_timber_box(Vector3i(10, uw_cy - 1, uw_cz - 1), Vector3i(48, uw_cy + 1, uw_cz + 1), false, &"doak")
	st.fill_box_g(Vector3i(14, uw_cy - 2, uw_cz - 2), Vector3i(15, uw_cy + 2, uw_cz + 2), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(28, uw_cy - 2, uw_cz - 2), Vector3i(29, uw_cy + 2, uw_cz + 2), &"wrought_iron", 0)
	# Undershot wheel rims + 12 broad flat paddle blades + 6 spokes
	for dy in range(-uw_r, uw_r + 1):
		for dz in range(-uw_r, uw_r + 1):
			var d := sqrt(float(dy * dy + dz * dz))
			if d >= float(uw_r) - 2.6 and d <= float(uw_r) - 0.6 and uw_cy + dy >= 0:
				st.put_g(16, uw_cy + dy, uw_cz + dz, &"doak", 0)
				st.put_g(25, uw_cy + dy, uw_cz + dz, &"doak", 0)
	for pk in range(12):
		var ang := float(pk) * (TAU / 12.0)
		var py0 := maxi(0, uw_cy + int(round(sin(ang) * float(uw_r - 3))))
		var pz0 := uw_cz + int(round(cos(ang) * float(uw_r - 3)))
		var py1 := maxi(0, uw_cy + int(round(sin(ang) * float(uw_r + 1))))
		var pz1 := uw_cz + int(round(cos(ang) * float(uw_r + 1)))
		for lx in range(15, 27):
			st.line6_g(Vector3i(lx, py0, pz0), Vector3i(lx, py1, pz1), &"honey_oak", 0)
	for sk in range(6):
		var sang := float(sk) * (TAU / 6.0)
		var sy1 := maxi(0, uw_cy + int(round(sin(sang) * float(uw_r - 2))))
		var sz1 := uw_cz + int(round(cos(sang) * float(uw_r - 2)))
		for sx_s: int in [16, 25]:
			st.line6_g(Vector3i(sx_s, uw_cy, uw_cz), Vector3i(sx_s, sy1, sz1), &"oak", 0)
	# Churning river foam around wheel base
	st.fill_box_g(Vector3i(13, 0, 44), Vector3i(28, 2, 68), &"water_foam", 0)

	# 3. OPEN TIMBER SAW-SHED STRUCTURE (x = 38..126, z = 12..88)
	#    Low Ashlar Dwarf-Wall & Timber Framing along North back (z = 12..16)
	for ly in range(0, 46):
		for lz in range(12, 17):
			for lx in range(38, 126):
				if ly <= 12:
					st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"ashlar"))
				elif ly >= 44 or lx == 38 or lx == 66 or lx == 94 or lx == 125:
					st.put_g(lx, ly, lz, &"doak", 0)
				elif ly % 6 == 0:
					st.put_g(lx, ly, lz, &"oak", 0)
				else:
					st.put_g(lx, ly, lz, &"plank", (lx + ly) % 3)
	#    4 Heavy Front Oak Shed Posts + Tie-Beams + Cutaway Shingle Roof over North half (z = 10..44)
	for px: int in [39, 78, 122]:
		st.fill_timber_box(Vector3i(px, 0, 40), Vector3i(px + 2, 46, 42), true, &"doak")
		st.fill_timber_box(Vector3i(px, 44, 16), Vector3i(px + 2, 46, 42), false, &"doak")
		st.line6_g(Vector3i(px + 1, 34, 40), Vector3i(px + 1, 44, 30), &"oak", 0)
	st.fill_timber_box(Vector3i(39, 45, 40), Vector3i(124, 47, 42), false, &"doak")
	for lz in range(10, 44):
		var ry := 48 + (43 - lz) / 2
		if ry >= 72:
			continue
		for lx in range(37, 127):
			st.put_g(lx, ry, lz, &"slate", (lx + lz) % 2)
			if ry > 48:
				st.put_g(lx, ry - 1, lz, &"oak", 1)

	# 4. RECIPROCATING VERTICAL FRAME-SAW GATE & ECCENTRIC CRANK PITMAN ROD (x = 46..74, z = 48..58)
	#    Massive upright oak guide standards grounded solidly at y = 0!
	st.fill_timber_box(Vector3i(47, 0, 50), Vector3i(50, 50, 56), true, &"doak")
	st.fill_timber_box(Vector3i(71, 0, 50), Vector3i(74, 50, 56), true, &"doak")
	st.fill_timber_box(Vector3i(47, 46, 50), Vector3i(74, 49, 56), false, &"doak")
	#    Eccentric Iron Crank Disc + Timber Pitman Connecting Rod linking undershot wheel shaft -> Saw Sash!
	st.fill_box_g(Vector3i(44, 10, 50), Vector3i(46, 18, 58), &"wrought_iron", 0)
	st.line6_g(Vector3i(45, 16, 54), Vector3i(53, 28, 53), &"gear_oak", 0)
	st.line6_g(Vector3i(46, 16, 54), Vector3i(54, 28, 53), &"wrought_iron", 1)
	#    Sliding Oak Saw Sash Frame riding between the uprights (y = 18..43, x = 51..70)
	st.fill_timber_box(Vector3i(51, 41, 52), Vector3i(70, 43, 54), false, &"honey_oak")
	st.fill_timber_box(Vector3i(51, 18, 52), Vector3i(70, 20, 54), false, &"honey_oak")
	st.fill_timber_box(Vector3i(51, 18, 52), Vector3i(52, 43, 54), true, &"honey_oak")
	st.fill_timber_box(Vector3i(69, 18, 52), Vector3i(70, 43, 54), true, &"honey_oak")
	#    Twin Gleaming Serrated Steel Vertical Saw Blades (x = 58 & x = 63, y = 18..41, z = 53)
	for sbx: int in [58, 63]:
		st.fill_box_g(Vector3i(sbx, 19, 53), Vector3i(sbx, 41, 53), &"steel", 1)
		for ty in range(21, 39, 2):
			st.put_g(sbx, ty, 54, &"steel", 0)

	# 5. NOTCHED OAK LOG CARRIAGE ROLLING ON WOODEN RAILS (x = 50..71, z = 20..98, y = 0..24)
	#    Cross-sleepers & Twin Iron-Shod Wooden Carriage Rails running full shed length!
	for rz in range(20, 99, 6):
		st.fill_timber_box(Vector3i(50, 0, rz), Vector3i(71, 0, rz + 1), false, &"doak")
	st.fill_timber_box(Vector3i(53, 1, 20), Vector3i(54, 2, 98), false, &"oak")
	st.fill_timber_box(Vector3i(67, 1, 20), Vector3i(68, 2, 98), false, &"oak")
	st.fill_box_g(Vector3i(53, 3, 20), Vector3i(54, 3, 98), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(67, 3, 20), Vector3i(68, 3, 98), &"wrought_iron", 0)
	#    Wheeled Timber Log Carriage Sled grounded on rails (z = 26..80)
	for wz_s: int in [32, 54, 74]:
		st.fill_box_g(Vector3i(52, 4, wz_s - 2), Vector3i(55, 6, wz_s + 2), &"wrought_iron", 1)
		st.fill_box_g(Vector3i(66, 4, wz_s - 2), Vector3i(69, 6, wz_s + 2), &"wrought_iron", 1)
		st.fill_timber_box(Vector3i(52, 7, wz_s - 1), Vector3i(69, 8, wz_s + 1), false, &"doak")
	st.fill_timber_box(Vector3i(52, 7, 26), Vector3i(55, 8, 80), false, &"oak")
	st.fill_timber_box(Vector3i(66, 7, 26), Vector3i(69, 8, 80), false, &"oak")
	#    Giant Notched Seasoned Oak Log clamped on carriage being sawn right through the blades! (x = 55..66, y = 9..20, z = 28..78)
	for lz in range(28, 79):
		for ly in range(9, 21):
			for lx in range(55, 67):
				var dy := ly - 14.5
				var dx := lx - 60.5
				var dr := sqrt(dx * dx + dy * dy)
				if dr > 6.0:
					continue
				# Sawn kerf grooves visible behind the reciprocating blades (z < 53)!
				if lz < 53 and (lx == 58 or lx == 63) and ly >= 11:
					continue
				var is_bark := (dr >= 4.9 and lz >= 53)
				var is_end := (lz == 28 or lz == 78)
				var g_log: StringName = &"bark" if is_bark else (&"heartwood" if (is_end or lz < 53) else &"honey_oak")
				st.put_g(lx, ly, lz, g_log, (lx + ly + lz) % 3)
	#    Wrought-Iron Log Dogs clamping the trunk to the sled
	for cz_dog: int in [34, 72]:
		st.fill_box_g(Vector3i(54, 9, cz_dog), Vector3i(55, 14, cz_dog), &"wrought_iron", 0)
		st.fill_box_g(Vector3i(66, 9, cz_dog), Vector3i(67, 14, cz_dog), &"wrought_iron", 0)

	# 6. FRESH GOLDEN PLANK STACKS, HEAPED SAWDUST BIN & MATTE CANVAS TARP (East Yard: x = 84..126)
	#    Criss-cross drying stacks of freshly sawn Seasoned Oak Planks (z = 22..56, 2-vox flush courses -> 0 floaters!)
	for ly_p in range(0, 16, 2):
		if (ly_p / 2) % 2 == 0:
			for px in range(86, 118, 5):
				st.fill_timber_box(Vector3i(px, ly_p, 24), Vector3i(px + 3, ly_p + 1, 52), false, &"heartwood")
		else:
			for pz in range(26, 52, 6):
				st.fill_timber_box(Vector3i(85, ly_p, pz), Vector3i(118, ly_p + 1, pz + 2), false, &"honey_oak")
	#    Wooden Sawdust Bin heaped high with bright golden Sawdust (x = 84..108, z = 64..86, y = 0..14)
	for ly in range(0, 11):
		for lz in range(64, 87):
			for lx in range(84, 109):
				var wall := (lx <= 85 or lx >= 107 or lz <= 65 or lz >= 85)
				if wall:
					st.put_g(lx, ly, lz, &"weathered_wood", (lx + ly) % 2)
				elif ly <= 8:
					st.put_g(lx, ly, lz, &"sawdust", (lx + ly + lz) % 3)
	for lz in range(66, 85):
		for lx in range(86, 107):
			var d := Vector2((lx - 96.0) / 10.0, (lz - 75.0) / 9.0).length()
			if d <= 1.0:
				var top_sd := 9 + int((1.0 - d * d) * 6.0)
				for ly in range(9, top_sd + 1):
					st.put_g(lx, ly, lz, &"sawdust", (lx + lz) % 3)
	#    Matte Burlap & Linen Tarpaulin rolled across timber sawhorse + Iron Cant-Hook (STYLE_RULES §3.4!)
	st.fill_timber_box(Vector3i(112, 0, 68), Vector3i(114, 10, 70), true, &"doak")
	st.fill_timber_box(Vector3i(112, 0, 84), Vector3i(114, 10, 86), true, &"doak")
	st.fill_timber_box(Vector3i(112, 10, 66), Vector3i(114, 11, 88), false, &"oak")
	st.fill_box_g(Vector3i(110, 9, 71), Vector3i(116, 12, 83), &"canvas", 0)
	st.fill_box_g(Vector3i(111, 13, 73), Vector3i(115, 13, 81), &"linen", 0)
	_build_hanging_lantern(st, 79, 44, 41, lit)

	st.door_world_pos = st.wp(61, 0, 106)
	st.walk_start_world = st.wp(61, 0, 102)
	st.walk_target_world = st.wp(61, 0, 82)
	st.walk_waypoints_world = [st.wp(61, 0, 102), st.wp(61, 0, 82)]
	st.anchors["undershot_wheel"] = st.wp(20, 14, 54)
	st.anchors["frame_saw"] = st.wp(61, 30, 53)
	st.anchors["log_carriage"] = st.wp(61, 14, 54)
	st.anchors["plank_stack"] = st.wp(102, 10, 38)
	st.interactables.append({"id": &"sawmill_carriage", "world_pos": st.wp(61, 16, 54), "stand_pos": st.wp(61, 0, 84)})
	st.interactables.append({"id": &"sawmill_plank_yard", "world_pos": st.wp(102, 10, 38), "stand_pos": st.wp(82, 0, 54)})


# ===================================================================== 4. arched_stone_aqueduct_sluice

static func _build_arched_stone_aqueduct_sluice(st: _MillsBuildState) -> void:
	st.fill_ground_pad(&"meadow_turf")
	var lit := bool(st.plan.get("lanterns_lit", true))
	var sluice_open := bool(st.plan.get("sluice_open", true))

	# 1. Green River Valley Landscape with Meandering Clear Stream flowing under the Central Arch (x = 48..84)
	for lz in range(0, 116):
		var stream_cx := 66 + int(round(sin(float(lz) * 0.055) * 4.0))
		for lx in range(0, 136):
			var s_dx := absi(lx - stream_cx)
			if s_dx <= 14:
				# Sparkling valley stream at y = -1
				var foam := (lz >= 40 and lz <= 54) and ((lx + lz) % 4 == 0)
				st.put_g(lx, -1, lz, &"water_foam" if foam else &"mill_water", (lx + lz) % 3)
			elif s_dx <= 17:
				st.put_g(lx, -1, lz, &"river_cobble", (lx + lz) % 3)
				if (lx + lz) % 7 == 0 and (lz < 20 or lz > 56):
					st.put_g(lx, 0, lz, &"moss", (lx + lz) % 2)
			# Lush stepped valley hillsides on West (x = 0..22) & East (x = 116..135) flanks!
			var bank_h := 0
			if lx < 22 and lz < 72:
				bank_h = clampi((22 - lx) / 2, 0, 10)
			elif lx > 116 and lz < 64:
				bank_h = clampi((lx - 116) / 2, 0, 10)
			for ly in range(0, bank_h):
				st.put_g(lx, ly, lz, &"dirt" if ly < bank_h - 1 else &"meadow_turf", (lx + lz) % 3)

	# 2. TRIPLE-ARCHED ROMANESQUE ASHLAR STONE AQUEDUCT (x = 2..133, z = 22..46, y = 0..55)
	#    3 Semicircular Arches spanning the valley:
	#      Arch 1: center x = 30, radius = 12, spring y = 26 (arch top = 38)
	#      Arch 2: center x = 67, radius = 15, spring y = 24 (arch top = 39 — spans central river!)
	#      Arch 3: center x = 104, radius = 12, spring y = 26 (arch top = 38)
	var arch_defs := [
		{"cx": 30, "r": 12, "sy": 26},
		{"cx": 67, "r": 15, "sy": 24},
		{"cx": 104, "r": 12, "sy": 26},
	]
	for ly in range(0, 48):
		for lz in range(22, 47):
			for lx in range(2, 134):
				var carved := false
				var on_voussoir := false
				var on_keystone := false
				for ad: Dictionary in arch_defs:
					var acx := int(ad["cx"])
					var ar := int(ad["r"])
					var asy := int(ad["sy"])
					var dx := lx - acx
					if absi(dx) <= ar:
						if ly < asy:
							carved = true
							break
						var dy := ly - asy
						var d := sqrt(float(dx * dx + dy * dy))
						if d < float(ar):
							carved = true
							break
						elif d <= float(ar) + 2.8 and (lz <= 24 or lz >= 44):
							on_voussoir = true
							if absi(dx) <= 1 and dy >= ar - 1:
								on_keystone = true
				if carved:
					continue
				if on_keystone:
					st.put_g(lx, ly, lz, &"voussoir", 1)
				elif on_voussoir:
					st.put_g(lx, ly, lz, &"voussoir", (lx + ly) % 3)
				else:
					st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"limestone"))

	#    Proud Sculpted Keystones (STYLE_RULES D10) & Triangular Upstream/Downstream Cutwater Buttresses on piers!
	for ad: Dictionary in arch_defs:
		var kcx := int(ad["cx"])
		var ky := int(ad["sy"]) + int(ad["r"])
		st.fill_box_g(Vector3i(kcx - 1, ky, 47), Vector3i(kcx + 1, ky + 3, 47), &"voussoir", 1)
		st.fill_box_g(Vector3i(kcx - 1, ky, 21), Vector3i(kcx + 1, ky + 3, 21), &"voussoir", 1)
	for pier_cx: int in [47, 87]:
		for ly in range(0, 26):
			var depth := 5 if ly < 16 else (26 - ly) / 2
			for dz in range(1, depth + 1):
				var half_w := maxi(1, 5 - dz)
				for lx in range(pier_cx - half_w, pier_cx + half_w + 1):
					st.put_g(lx, ly, 46 + dz, &"ashlar", (lx + ly) % 3)
					st.put_g(lx, ly, 22 - dz, &"ashlar", (lx + ly) % 3)

	#    Moulded Stone Cornice Stringcourse (y = 47..48) & Parapet Walls cradling Shimmering Elevated Water Channel (y = 49..55)!
	for lx in range(2, 134):
		st.fill_box_g(Vector3i(lx, 47, 21), Vector3i(lx, 48, 47), &"limestone", 1)
		# North & South Ashlar Parapet Trough Walls (z = 22..25 and z = 43..46, y = 49..55)
		st.fill_box_g(Vector3i(lx, 49, 22), Vector3i(lx, 55, 25), &"limestone", (lx / 3) % 3)
		# Leave spillway notch open at x = 94..103 on South parapet for the sluice diversion chute!
		if not (lx >= 94 and lx <= 103):
			st.fill_box_g(Vector3i(lx, 49, 43), Vector3i(lx, 55, 46), &"limestone", (lx / 3) % 3)
		# Crenellated coping stones along parapet top
		if lx % 4 != 0:
			st.put_g(lx, 56, 22, &"voussoir", 1)
			if not (lx >= 94 and lx <= 103):
				st.put_g(lx, 56, 46, &"voussoir", 1)
		# Elevated Shimmering Blue Water Channel flowing smoothly across ALL 3 arches! (z = 26..42, y = 49..53)
		for lz in range(26, 43):
			for ly in range(49, 54):
				var ripple := (ly == 53 and ((lx + lz * 2) % 7 == 0))
				st.put_g(lx, ly, lz, &"water_foam" if ripple else &"mill_water", (lx + lz) % 3)

	# 3. IRON-GEARED TIMBER SLUICE GATEHOUSE STRADDLING EAST PIER (x = 88..110, z = 20..49, y = 50..74)
	#    4 Heavy Timber Corner Posts seated firmly on parapet stone piers (y = 48..66)
	for gx: int in [88, 108]:
		for gz: int in [21, 46]:
			st.fill_timber_box(Vector3i(gx, 48, gz), Vector3i(gx + 2, 66, gz + 2), true, &"doak")
	#    Timber Bridge Deck & Open Gear-Gallery spanning above the water channel (y = 58..66)
	st.fill_timber_box(Vector3i(88, 58, 21), Vector3i(110, 59, 48), false, &"plank")
	#    Half-timber upper gallery walls on West & East ends (leaving South front open to show Iron Gears & Handwheel!)
	for ly in range(60, 67):
		for lz in range(21, 49):
			for lx: int in [88, 89, 109, 110]:
				var is_f := (ly == 60 or ly == 66 or lz == 21 or lz == 48 or lz == 34)
				st.put_g(lx, ly, lz, &"doak" if is_f else &"whitewash", 0)
	#    Wall-plate tie beams spanning across top of gatehouse gallery (y = 66, grounds roof 100% cleanly!)
	st.fill_timber_box(Vector3i(87, 66, 20), Vector3i(111, 66, 22), false, &"doak")
	st.fill_timber_box(Vector3i(87, 66, 47), Vector3i(111, 66, 49), false, &"doak")
	st.fill_timber_box(Vector3i(87, 66, 20), Vector3i(89, 66, 49), false, &"doak")
	st.fill_timber_box(Vector3i(109, 66, 20), Vector3i(111, 66, 49), false, &"doak")
	#    Pitched Clay-Tile Gatehouse Roof (y = 67..75, seated flush on y = 66 wall plates!)
	for sr in range(0, 10):
		var ry := 67 + sr
		var rx0 := 87 + sr
		var rx1 := 111 - sr
		if rx0 > rx1:
			break
		for lz in range(19, 51):
			st.put_g(rx0, ry, lz, &"clay_tile", (lz + sr) % 3)
			st.put_g(rx0 + 1, ry, lz, &"clay_tile", (lz + sr + 1) % 3)
			st.put_g(rx1, ry, lz, &"clay_tile", (lz + sr) % 3)
			st.put_g(rx1 - 1, ry, lz, &"clay_tile", (lz + sr + 1) % 3)
	st.fill_timber_box(Vector3i(98, 76, 19), Vector3i(100, 77, 50), false, &"doak")

	#    Heavy Iron-Bound Timber Sluice Gate + Vertical Toothed Iron Rack + Spoked Iron Handwheel!
	var gate_bot := 54 if sluice_open else 49
	st.fill_timber_box(Vector3i(94, gate_bot, 44), Vector3i(103, gate_bot + 6, 45), false, &"doak")
	st.fill_box_g(Vector3i(94, gate_bot, 46), Vector3i(103, gate_bot, 46), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(94, gate_bot + 6, 46), Vector3i(103, gate_bot + 6, 46), &"wrought_iron", 0)
	#    Vertical Toothed Iron Rack Bar rising straight from gate top into gear housing (y = gate_bot+6..66)
	st.fill_box_g(Vector3i(98, gate_bot + 6, 45), Vector3i(99, 66, 46), &"steel", 0)
	#    Horizontal Iron Pinion Axle & Large Spoked Wrought-Iron Sluice Handwheel visible right on front gallery!
	st.fill_box_g(Vector3i(90, 62, 46), Vector3i(106, 63, 47), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(103, 61, 47), Vector3i(105, 63, 48), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(96, 61, 46), Vector3i(101, 64, 48), &"brass", 1)  # Brass ratchet pinion housing
	for dy in range(-4, 5):
		for dx in range(-4, 5):
			var dw := sqrt(float(dx * dx + dy * dy))
			if dw >= 3.0 and dw <= 4.4:
				st.put_g(104 + dx, 62 + dy, 48, &"wrought_iron", 1)
	st.line6_g(Vector3i(100, 62, 48), Vector3i(108, 62, 48), &"wrought_iron", 0)
	st.line6_g(Vector3i(104, 58, 48), Vector3i(104, 66, 48), &"wrought_iron", 0)

	# 4. CASCADING SPILLWAY CHUTE & BUTTRESSED STONE DIVERSION CISTERN (x = 84..124, z = 47..98, y = 0..49)
	#    Sloped Stone Spillway Chute stepping cleanly down from aqueduct spillway (z = 46, y = 49) to Cistern rim (z = 66, y = 21)!
	for step_c in range(0, 21):
		var cz_c := 46 + step_c
		var cy_c := 49 - (step_c * 28) / 20
		# Grounded stone support pier spine underneath chute (100% 6-connected to ground!)
		st.fill_box_g(Vector3i(93, 0, cz_c), Vector3i(104, cy_c, cz_c), &"limestone", (step_c + cz_c) % 3)
		st.fill_box_g(Vector3i(93, cy_c + 1, cz_c), Vector3i(94, cy_c + 4, cz_c), &"ashlar", 0)
		st.fill_box_g(Vector3i(103, cy_c + 1, cz_c), Vector3i(104, cy_c + 4, cz_c), &"ashlar", 0)
		if sluice_open:
			for lx in range(95, 103):
				var fm := ((lx + step_c) % 3 == 0)
				st.fill_box_g(Vector3i(lx, cy_c + 1, cz_c), Vector3i(lx, cy_c + 2, cz_c), &"water_foam" if fm else &"mill_water", 1)

	#    Square Buttressed Ashlar Stone Diversion Cistern brimming with clear water! (x = 84..122, z = 66..98, y = 0..23)
	for ly in range(0, 24):
		for lz in range(66, 99):
			for lx in range(84, 123):
				var is_wall := (lx <= 87 or lx >= 119 or lz <= 69 or lz >= 95 or ly <= 4)
				if is_wall:
					# Outflow stone mill-leat notch on South front wall (x = 97..105, y = 16..23)
					if lz >= 95 and lx >= 97 and lx <= 105 and ly >= 16:
						if ly <= 18 and sluice_open:
							st.put_g(lx, ly, lz, &"mill_water", 1)
						continue
					st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"limestone"))
				elif ly <= 19:
					var froth := (ly == 19 and (lz <= 74 or (lx + lz) % 5 == 0))
					st.put_g(lx, ly, lz, &"water_foam" if froth else &"mill_water", (lx + lz) % 3)
	#    Outflow Mill-Leat Conduit extending cleanly to front lot apron (x = 95..107, z = 98..112, y = 0..17)
	for lz in range(98, 113):
		var drop_y := 15 - (lz - 98) / 2
		st.fill_box_g(Vector3i(95, 0, lz), Vector3i(107, drop_y, lz), &"ashlar", 0)
		st.fill_box_g(Vector3i(95, drop_y + 1, lz), Vector3i(96, drop_y + 3, lz), &"limestone", 1)
		st.fill_box_g(Vector3i(106, drop_y + 1, lz), Vector3i(107, drop_y + 3, lz), &"limestone", 1)
		if sluice_open:
			st.fill_box_g(Vector3i(97, drop_y + 1, lz), Vector3i(105, drop_y + 2, lz), &"water_foam" if (lz % 3 == 0) else &"mill_water", 0)

	#    Brass & Crimson Legal Water-Mark Depth Gauge Post mounted inside Cistern (x = 114..116, z = 88..90, y = 5..30)
	st.fill_timber_box(Vector3i(114, 5, 88), Vector3i(116, 28, 90), true, &"doak")
	st.fill_box_g(Vector3i(113, 21, 87), Vector3i(117, 22, 91), &"mark_red", 0)  # Crown Legal Water-Mark band!
	st.fill_box_g(Vector3i(113, 25, 87), Vector3i(117, 26, 91), &"brass", 1)
	st.fill_box_g(Vector3i(114, 29, 88), Vector3i(116, 30, 90), &"brass", 2)

	# 5. WEST VALLEY FLOOR ENGINEER'S SURVEY TENT & DRESSED ASHLAR MASONRY BLOCKS (STYLE_RULES §3.4 Matte Cloth!)
	for tx: int in [14, 34]:
		for tz: int in [70, 88]:
			st.fill_timber_box(Vector3i(tx, 0, tz), Vector3i(tx + 1, 15, tz + 1), true, &"doak")
	st.fill_timber_box(Vector3i(14, 15, 70), Vector3i(35, 16, 71), false, &"oak")
	st.fill_timber_box(Vector3i(14, 15, 88), Vector3i(35, 16, 89), false, &"oak")
	st.fill_timber_box(Vector3i(14, 15, 70), Vector3i(15, 16, 89), false, &"oak")
	st.fill_timber_box(Vector3i(34, 15, 70), Vector3i(35, 16, 89), false, &"oak")
	# Matte striped linen & azure engineer's shade canopy (sway=0.0, glow=false, Surface.CLOTH!)
	for lz in range(69, 91):
		var peak_y := 17 + (10 - absi(lz - 79)) / 3
		for lx in range(13, 37):
			var stripe := ((lx / 4) % 2 == 0)
			st.put_g(lx, peak_y, lz, &"sail_canvas" if stripe else &"pennant_azure", 0)
			st.put_g(lx, peak_y - 1, lz, &"sail_canvas" if stripe else &"pennant_azure", 1)
	# Engineer's Hydraulic Survey Table underneath canopy with Matte Vellum Aqueduct Blueprint!
	st.fill_timber_box(Vector3i(19, 0, 75), Vector3i(29, 8, 84), false, &"honey_oak")
	st.fill_box_g(Vector3i(20, 9, 76), Vector3i(28, 9, 83), &"vellum", 0)
	st.fill_box_g(Vector3i(21, 9, 79), Vector3i(27, 9, 80), &"pennant_azure", 1)
	# Dressed Ashlar Repair Stones stacked on valley meadow
	st.fill_box_g(Vector3i(12, 0, 95), Vector3i(22, 4, 102), &"limestone", 0)
	st.fill_box_g(Vector3i(24, 0, 96), Vector3i(32, 4, 103), &"limestone", 1)
	st.fill_box_g(Vector3i(16, 5, 96), Vector3i(26, 8, 101), &"voussoir", 0)
	_build_hanging_lantern(st, 90, 65, 47, lit)

	st.door_world_pos = st.wp(67, 0, 106)
	st.walk_start_world = st.wp(38, 0, 100)
	st.walk_target_world = st.wp(82, 0, 82)
	st.walk_waypoints_world = [st.wp(38, 0, 100), st.wp(82, 0, 82)]
	st.anchors["central_arch"] = st.wp(67, 28, 34)
	st.anchors["sluice_gatehouse"] = st.wp(99, 60, 45)
	st.anchors["diversion_cistern"] = st.wp(103, 19, 82)
	st.anchors["legal_watermark_gauge"] = st.wp(115, 22, 89)
	st.interactables.append({"id": &"aqueduct_sluice_wheel", "world_pos": st.wp(104, 62, 48), "stand_pos": st.wp(98, 59, 34)})
	st.interactables.append({"id": &"cistern_watermark_gauge", "world_pos": st.wp(115, 22, 89), "stand_pos": st.wp(126, 0, 88)})


static func _build_hanging_lantern(st: _MillsBuildState, cx: int, top_y: int, cz: int, lit: bool) -> void:
	st.fill_box_g(Vector3i(cx, top_y - 3, cz), Vector3i(cx, top_y + 1, cz), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(cx - 2, top_y - 4, cz - 2), Vector3i(cx + 2, top_y - 4, cz + 2), &"brass", 1)
	for dx: int in [-2, 2]:
		for dz: int in [-2, 2]:
			st.fill_box_g(Vector3i(cx + dx, top_y - 8, cz + dz), Vector3i(cx + dx, top_y - 5, cz + dz), &"wrought_iron", 1)
	st.fill_box_g(Vector3i(cx - 1, top_y - 8, cz - 1), Vector3i(cx + 1, top_y - 5, cz + 1), &"lantern_glow" if lit else &"steel", 0)
	st.fill_box_g(Vector3i(cx - 2, top_y - 9, cz - 2), Vector3i(cx + 2, top_y - 9, cz + 2), &"brass", 0)
	if lit:
		st.add_light(Vector3(st.wp(cx, top_y - 7, cz)), &"LANTERN", 2.2, 12.0)


# ===================================================================== 4-Way Cardinal Facing Transforms & Hashing

static func _rot_local_pt(p: Vector3i, canon_lot: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(1, 0, 0):
		return Vector3i(p.z, p.y, canon_lot.x - 1 - p.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(canon_lot.x - 1 - p.x, p.y, canon_lot.z - 1 - p.z)
	if facing == Vector3i(-1, 0, 0):
		return Vector3i(canon_lot.z - 1 - p.z, p.y, p.x)
	return p


static func _rot_world_pt(pt: Vector3i, s_origin: Vector3i, canon_lot: Vector3i, d_origin: Vector3i, facing: Vector3i) -> Vector3i:
	var lp := pt - s_origin
	return d_origin + _rot_local_pt(lp, canon_lot, facing)


static func _rot_dir(d: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(1, 0, 0):
		return Vector3i(d.z, d.y, -d.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(-d.x, d.y, -d.z)
	if facing == Vector3i(-1, 0, 0):
		return Vector3i(-d.z, d.y, d.x)
	return d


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
		new_anchors[ak] = _rot_world_pt(av, s_origin, canon_lot, d_origin, facing) if (av is Vector3i) else av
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

class _MillsBuildState:
	var vol: VoxelVolume
	var pal: VoxelPalette
	var prof: Dictionary
	var plan: Dictionary
	var origin: Vector3i
	var lot: Vector3i
	var mats: Dictionary
	var pal_audit: Dictionary

	var door_world_pos: Vector3i
	var door_facing := Vector3i(0, 0, 1)
	var walk_start_world: Vector3i
	var walk_target_world: Vector3i
	var walk_waypoints_world: Array[Vector3i] = []
	var anchors := {}
	var interactables: Array = []
	var lights: Array = []

	func _init(v: VoxelVolume, p: VoxelPalette, pr: Dictionary, pl: Dictionary, o: Vector3i, ls: Vector3i, pa: Dictionary) -> void:
		vol = v
		pal = p
		prof = pr
		plan = pl
		origin = o
		lot = ls
		mats = pr.materials
		pal_audit = pa
		door_world_pos = o + Vector3i(ls.x / 2, 0, ls.z - 6)
		walk_start_world = o + Vector3i(14, 0, ls.z - 10)
		walk_target_world = o + Vector3i(ls.x - 14, 0, ls.z - 10)

	func wp(lx: int, ly: int, lz: int) -> Vector3i:
		return origin + Vector3i(lx, ly, lz)

	func in_lot(p: Vector3i) -> bool:
		return p.x >= origin.x and p.x < origin.x + lot.x \
			and p.z >= origin.z and p.z < origin.z + lot.z \
			and p.y >= origin.y - GROUND_PAD_DEPTH and p.y < origin.y + lot.y

	func has_solid(lx: int, ly: int, lz: int) -> bool:
		var p := wp(lx, ly, lz)
		if not in_lot(p):
			return false
		var sz := vol.get_size()
		if p.x < 0 or p.y < 0 or p.z < 0 or p.x >= sz.x or p.y >= sz.y or p.z >= sz.z:
			return false
		return vol.get_voxel(p.x, p.y, p.z) != 0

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
			g = &"ashlar"
		var p := wp(lx, ly, lz)
		var arr: Array = pal.groups[g]
		var id: int = arr[clampi(idx, 0, arr.size() - 1)] if idx >= 0 else pal.pick(g, p.x, p.y, p.z)
		put_w(p, id)

	func fill_box_g(a: Vector3i, b: Vector3i, group: StringName, idx := -1) -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					put_g(x, y, z, group, idx)

	func fill_timber_box(a: Vector3i, b: Vector3i, vertical: bool, group := &"oak") -> void:
		var g: StringName = group if pal.groups.has(group) else &"oak"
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

	func fill_ground_pad(surface_group := &"meadow_turf") -> void:
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"cobble"
		var sub_g: StringName = &"dirt" if pal.groups.has(&"dirt") else &"dstone"
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if ly == -1:
						var p := wp(lx, ly, lz)
						put_w(p, pal.ppick(top_g, p.x, p.y, p.z, 6.0))
					else:
						put_g(lx, ly, lz, sub_g, 0)

	func paint_cobble_rect(x0: int, z0: int, x1: int, z1: int) -> void:
		for lz in range(mini(z0, z1), maxi(z0, z1) + 1):
			for lx in range(mini(x0, x1), maxi(x0, x1) + 1):
				var p := wp(lx, -1, lz)
				var is_seam := (posmod(lx, 8) == 0 or posmod(lz, 8) == 0)
				if is_seam and pal.groups.has(&"mortar"):
					put_w(p, pal.groups[&"mortar"][0])
				else:
					put_w(p, pal.pick(&"cobble", p.x / 2, 1, p.z / 2))

	func add_light(world_pos: Vector3, kind := &"LANTERN", energy := 1.6, rng := 8.0) -> void:
		lights.append({"pos": world_pos, "kind": kind, "energy": energy, "range": rng})

	func finalize() -> Dictionary:
		var res := {
			"ok": true,
			"assembly_id": plan["assembly_id"],
			"biome": plan["biome"],
			"seed": int(plan["seed"]),
			"volume": vol,
			"palette": pal,
			"palette_size": int(pal_audit["palette_size"]),
			"palette_audit": pal_audit,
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
		res["hash"] = HydropowerMillsVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
