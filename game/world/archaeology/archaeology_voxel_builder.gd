class_name ArchaeologyVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Chronicle-Anchored Ancient Ruins, Archaeological Excavation
## Strata & Scholar's Restoration Camp natively inside `game/world/archaeology/` for REALM: Living World (`RealmGDX`).
##
## Exact 4 archaeological & ancient-ruin voxel dioramas (1/16 m voxel scale, 4-way cardinal facing):
##   1. `stratified_dig_trench`    — Stepped wooden-shored excavation pit revealing 3 color-coded geological
##                                   strata (topsoil loam, scorched ash-layer, golden-ochre dawn clay over
##                                   an inlaid ancient Imperial mosaic floor) with surveyor's string grid,
##                                   angled sifting screen, glowing lanterns & iron pickaxes.
##   2. `overgrown_sunken_archway` — Moss-draped weathered Imperial stone triumphal arch half-buried in
##                                   forest loam with voussoir arch ring, crumbling parapet, fallen carved
##                                   stone capital, vine-wrapped fluted columns & explorer trail lantern.
##   3. `ancient_rune_obelisk_site`— Cracked weathered First Dawn monolith inscribed with glowing faded
##                                   gold & cyan era glyphs on a concentric stepped sanctuary ring surrounded
##                                   by broken plinth stones and a fallen capstone shard.
##   4. `scholars_restoration_tent`— Open canvas expedition pavilion with illuminated blueprint drafting table,
##                                   numbered ceramic shard trays, restored bronze-and-gold crown on velvet
##                                   display pedestal, vanished-house Heraldry banner & cartography chests.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/interactable/light transforms
##   - Compact 8-bit `VoxelPalette` strictly < 255 entries (`<= 180`)
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, STYLE_RULES §3.4)
##   - 100% deterministic via `RealmRng` & `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons).

const ALL_ASSEMBLIES: Array[StringName] = [
	&"stratified_dig_trench",
	&"overgrown_sunken_archway",
	&"ancient_rune_obelisk_site",
	&"scholars_restoration_tent",
]

const LOT_SIZES := {
	&"stratified_dig_trench":     Vector3i(132, 62, 112),
	&"overgrown_sunken_archway":  Vector3i(128, 78, 112),
	&"ancient_rune_obelisk_site": Vector3i(124, 84, 112),
	&"scholars_restoration_tent": Vector3i(128, 68, 112),
}

const DEFAULT_BIOME := {
	&"stratified_dig_trench":     &"temperate_meadow",
	&"overgrown_sunken_archway":  &"deepwood",
	&"ancient_rune_obelisk_site": &"pine_upland",
	&"scholars_restoration_tent": &"temperate_meadow",
}

const GROUND_PAD_DEPTH := 8

## All cloth palette group names audited for STYLE_RULES §3.4 (sway == 0.0, glow == false, Surface.CLOTH).
const CLOTH_GROUPS: Array[StringName] = [
	&"canvas",
	&"linen",
	&"rope",
	&"rug",
	&"arch_canvas_cream",
	&"arch_canvas_ochre",
	&"arch_crimson",
	&"arch_gold_cloth",
	&"arch_azure",
	&"arch_emerald",
	&"arch_plum",
	&"arch_sable",
	&"arch_argent",
	&"arch_string",
]

## Lean biome shade caps keeping the merged archaeology palette strictly <= 180 / 255.
const _SHADE_CAPS := {
	&"grass": 3, &"path": 2, &"dirt": 3, &"sand": 2, &"soil": 2, &"pebble": 2,
	&"stone": 3, &"dstone": 3, &"ashlar": 4, &"cobble": 3, &"mortar": 1, &"found": 2,
	&"wood": 3, &"plank": 3, &"oak": 3, &"doak": 3, &"trunk": 2, &"bark": 2, &"pinebark": 2,
	&"iron": 3, &"dark": 1, &"plast": 2, &"whitewash": 2, &"brick": 2, &"slate": 2,
	&"moss": 3, &"deepmoss": 3, &"leaf": 2, &"oakleaf": 3, &"pine": 2, &"bush": 2,
	&"tuft": 1, &"canvas": 3, &"linen": 2, &"rope": 2, &"rug": 2,
	&"lamp": 1, &"ember": 2,
}

## Curated archaeological strata, mosaic, weathered ruin stone, glowing runic inlay, bronze crown,
## ceramic shard, and matte non-swaying canvas/heraldic cloth groups.
const _ARCH_EXTRA_GROUPS := [
	# Matte non-swaying canvas, expedition tent trim, surveyor string & heraldic banner cloths (STYLE_RULES §3.4)
	[&"arch_canvas_cream", ["#ebe1c8", "#f7f0dc", "#cfc2a4"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"arch_canvas_ochre", ["#c8984c", "#dfb266", "#9a7030"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"arch_crimson",      ["#a42422", "#ca3a34", "#6e1514"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"arch_gold_cloth",   ["#d8a82e", "#f4cf62", "#9e7518"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"arch_azure",        ["#1f4c8f", "#356bba", "#122e59"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"arch_emerald",      ["#23693c", "#358c54", "#144224"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"arch_plum",         ["#662872", "#8a3e99", "#3f1647"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"arch_sable",        ["#222228", "#3a3a44", "#101014"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"arch_argent",       ["#ece6d8", "#fcfaf2", "#b4ac9a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"arch_string",       ["#dfd3b4", "#cbbe9e"],            0.0, false, VoxelPalette.Surface.CLOTH],
	# 3 Vivid Color-Coded Geological Excavation Strata (Topsoil / War of Ashes / First Dawn Ochre Clay)
	[&"stratum_topsoil",   ["#6a4628", "#58391e", "#7c5432"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"stratum_ash",       ["#6e6c68", "#54524e", "#87847e", "#2d2a28"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"stratum_dawn",      ["#c48e44", "#a87430", "#d8a458"], 0.0, false, VoxelPalette.Surface.SOIL],
	# Ancient Imperial Mosaic Tiles & Ceramic Shards
	[&"mosaic_ivory",      ["#e6dcc4", "#d6cab0", "#f4ecd8"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"mosaic_azure",      ["#245488", "#366ea8", "#183b62"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"mosaic_crimson",    ["#9c3424", "#bc4634", "#742216"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"mosaic_gold",       ["#cf9e32", "#e8ba4c", "#9c721c"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"terracotta",        ["#b45a36", "#ce6e46", "#8c4224"], 0.0, false, VoxelPalette.Surface.STONE],
	# Weathered Ancient Ruin Stone, Monolith Basalt & Lush Overgrown Vines
	[&"ruin_stone",        ["#8d887a", "#787468", "#a49e8e", "#636056"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"obelisk_stone",     ["#4a4e54", "#5c6168", "#383b40", "#6e737a"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"vine_stem",         ["#2c4a20", "#3a5e2a", "#1e3616"], 0.0, false, VoxelPalette.Surface.LEAF],
	[&"vine_leaf",         ["#3a7228", "#4c8a34", "#2a561c"], 0.0, false, VoxelPalette.Surface.LEAF],
	[&"forest_loam",       ["#3a2b1d", "#483624", "#2c2015"], 0.0, false, VoxelPalette.Surface.SOIL],
	# Metals (Restored Bronze Crown, Antique Gold, Brass Lanterns, Pickaxe Steel) & Scholar Books
	[&"bronze",            ["#a66e2c", "#cc8c3e", "#764c1a"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"gold",              ["#c49622", "#e8bc3e", "#fae07e"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",             ["#866222", "#b88a36", "#dcaf52"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"steel",             ["#6e7682", "#949ca8", "#4a505a"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"book_binding",      ["#6e2420", "#224634", "#2c3462", "#7a5422"], 0.0, false, VoxelPalette.Surface.WOOD],
	# Glowing Faded Era Runes & Expedition Lantern Cores ONLY (never cloth!)
	[&"rune_gold",         ["#e6b83e", "#ffe27a"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"rune_cyan",         ["#38c6d8", "#84f2ff"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"arch_lamp",         ["#ffe492", "#ffbe54"],            0.0, true,  VoxelPalette.Surface.GLASS],
]

## Maps HeraldryGenerator tinctures to our matte non-swaying archaeological cloth groups.
const TINCTURE_TO_CLOTH := {
	"or": &"arch_gold_cloth",
	"argent": &"arch_argent",
	"gules": &"arch_crimson",
	"azure": &"arch_azure",
	"vert": &"arch_emerald",
	"sable": &"arch_sable",
	"purpure": &"arch_plum",
}


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ASSEMBLIES:
		return sn
	return &"stratified_dig_trench"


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


## Builds a compact deterministic 8-bit `VoxelPalette` (strictly < 185 / 255 entries)
## combining M4BiomeData terrain/stone/timber ramps with curated strata, mosaic, rune & matte cloth groups.
static func archaeology_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("archaeology_" + String(valid_b))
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
			if dst_entries.size() >= 150:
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

	for item: Array in _ARCH_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	# Guarantee essential fallback groups exist across all biomes
	if not compact.groups.has(&"mortar"):
		compact.register_group(&"mortar", ["#524d46"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"ashlar"):
		compact.register_group(&"ashlar", ["#9a9286", "#8a8276", "#7a7268", "#a49c8e"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"dstone"):
		compact.register_group(&"dstone", ["#4c4844", "#5c5750", "#3e3a36"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"cobble"):
		compact.register_group(&"cobble", ["#6e6a62", "#7e7a70", "#5e5a54"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"oak"):
		compact.register_group(&"oak", ["#5e4630", "#4c3826", "#3c2c1e"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"doak"):
		compact.register_group(&"doak", ["#3e2c1e", "#30221a", "#241a12"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"plank"):
		compact.register_group(&"plank", ["#7a5534", "#6c4a2c", "#86603c"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"iron"):
		compact.register_group(&"iron", ["#383a3e", "#4c4e54", "#26282c"], 0.0, false, VoxelPalette.Surface.METAL)
	if not compact.groups.has(&"canvas"):
		compact.register_group(&"canvas", ["#d6cbab", "#c8bc9c", "#b8ac8c"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"linen"):
		compact.register_group(&"linen", ["#eae0c8", "#d4c6a6"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rope"):
		compact.register_group(&"rope", ["#a89264", "#8e7a52"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"grass"):
		compact.register_group(&"grass", ["#5c7c2c", "#66882f", "#4f6e26"], 0.0, false, VoxelPalette.Surface.GRASS)
	if not compact.groups.has(&"moss"):
		compact.register_group(&"moss", ["#3c5a22", "#4a6a28", "#567a2e"], 0.0, false, VoxelPalette.Surface.GRASS)
	if not compact.groups.has(&"deepmoss"):
		compact.register_group(&"deepmoss", ["#244a24", "#305e2e", "#1b3a1c"], 0.0, false, VoxelPalette.Surface.GRASS)
	if not compact.groups.has(&"dirt"):
		compact.register_group(&"dirt", ["#6b4a2b", "#5c3f24", "#7a5533"], 0.0, false, VoxelPalette.Surface.SOIL)
	if not compact.groups.has(&"sand"):
		compact.register_group(&"sand", ["#c2a86c", "#b39a60"], 0.0, false, VoxelPalette.Surface.SOIL)
	if not compact.groups.has(&"bark"):
		compact.register_group(&"bark", ["#3a2a1c", "#463222"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"oakleaf"):
		compact.register_group(&"oakleaf", ["#2e541e", "#3c6826", "#4c7a30"], 0.0, false, VoxelPalette.Surface.LEAF)
	if not compact.groups.has(&"whitewash"):
		compact.register_group(&"whitewash", ["#ece4d2", "#ddd3be"], 0.0, false, VoxelPalette.Surface.STONE)

	prof.palette = compact
	return prof


## Audits every cloth group in `pal` for strict STYLE_RULES §3.4 compliance:
## matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`) and palette < 255.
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
		"sway_violations": sway_violations,
		"glow_violations": glow_violations,
		"surface_violations": surface_violations,
	}


## Pure deterministic planner for all 4 archaeological & ancient-ruin voxel dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"stratified_dig_trench"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 1403))), 1403)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(128, 68, 112))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	var dynasty_arms: Dictionary = {}
	var raw_arms: Variant = spec.get("dynasty_arms", ctx.get("dynasty_arms", {}))
	if raw_arms is Dictionary:
		dynasty_arms = (raw_arms as Dictionary).duplicate(true)

	var voxd_cells: Array = []
	var raw_voxd: Variant = spec.get("voxd_carved_cells", ctx.get("voxd_carved_cells", []))
	if raw_voxd is Array:
		for c_v in (raw_voxd as Array):
			if c_v is Dictionary:
				voxd_cells.append((c_v as Dictionary).duplicate(true))

	return {
		"version": 1,
		"assembly_id": aid,
		"biome": biome,
		"seed": p_seed,
		"facing": facing,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"dynasty_arms": dynasty_arms,
		"voxd_carved_cells": voxd_cells,
		"data_dir": str(ctx.get("data_dir", "")),
	}


## Builds the planned archaeological voxel diorama into `world` anchored at `origin` (`origin.y` = base walk level).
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
	var prof := archaeology_profile(biome, &"", str(norm.get("data_dir", "")))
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
		var st := _ArchBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _ArchBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _ArchBuildState) -> void:
	match aid:
		&"stratified_dig_trench":
			_build_stratified_dig_trench(st)
		&"overgrown_sunken_archway":
			_build_overgrown_sunken_archway(st)
		&"ancient_rune_obelisk_site":
			_build_ancient_rune_obelisk_site(st)
		&"scholars_restoration_tent":
			_build_scholars_restoration_tent(st)


# ===================================================================== 1. stratified_dig_trench

static func _build_stratified_dig_trench(st: _ArchBuildState) -> void:
	st.fill_ground_pad(&"stratum_dawn")

	# 1. Elevated Stratified Archaeological Tell Mound (y = 0..19) wrapping North, West & East around
	#    a wide stepped cutaway excavation trench opening South (+Z) so all 3 geological strata +
	#    ancient mosaic floor read dramatically!
	#    Stratum 3 (First Dawn Ochre Clay): y = 0..5
	#    Stratum 2 (Old Empire / War of Ashes Scorched Ash Layer): y = 6..11
	#    Stratum 1 (Topsoil Loam + Meadow Turf Cap): y = 12..18 (turf cap y = 19)
	for lz in range(4, 108):
		for lx in range(4, 128):
			# Determine stepped pit carving floor height at (lx, lz):
			# Inner Deep Mosaic Chamber (Stratum 3 cleared): x = 34..96, z = 28..86 -> open to y = 0!
			# Mid-Bench Step (revealing Stratum 2 Ash face & Stratum 3 Clay bench): x = 22..108, z = 18..92 -> y <= 6!
			# Upper Rim Bench (revealing Stratum 1 Topsoil face & Stratum 2 Ash bench): x = 14..116, z = 11..98 -> y <= 12!
			# South Cutaway Access Ramp (z = 87..107, x = 28..102): gentle stepped trench apron down to y = 0!
			var h_top := 19
			# Soft organic rounded corners on outer mound berm
			var dx_edge := mini(lx - 4, 127 - lx)
			var dz_edge := mini(lz - 4, 107 - lz)
			if dx_edge + dz_edge < 6:
				h_top = maxi(6, 12 + dx_edge + dz_edge)

			var in_deep := (lx >= 34 and lx <= 96 and lz >= 28 and lz <= 86)
			var in_south_cut := (lx >= 28 and lx <= 102 and lz >= 87 and lz <= 107)
			var in_mid := (lx >= 22 and lx <= 108 and lz >= 18 and lz <= 92)
			var in_upper := (lx >= 14 and lx <= 116 and lz >= 11 and lz <= 98)

			if in_deep or in_south_cut:
				h_top = -1  # Excavated cleanly down to mosaic floor / South cutaway floor!
			elif in_mid:
				# Leave a crisp 10-voxel terrace step at y = 5 (exposing the bright golden First Dawn ochre clay shelf!)
				h_top = 5
			elif in_upper:
				# Leave a crisp 8-voxel terrace step at y = 11 (exposing the scorched grey-charcoal Ash Layer shelf!)
				h_top = 11

			# South-West & South-East outer slopes taper cleanly down to camp grade so foreground stays open!
			if lz >= 86 and not in_south_cut:
				var taper := (lz - 85) / 2
				h_top = maxi(0, h_top - taper)

			if h_top < 0:
				continue

			for ly in range(0, h_top + 1):
				if ly == h_top and h_top >= 17:
					# Meadow grass turf & moss crown along the intact top of the mound
					var p := st.wp(lx, ly, lz)
					st.put_w(p, st.pal.ppick(&"grass", p.x, p.y, p.z, 5.0))
				elif ly >= 12:
					# STRATUM 1: Rich brown topsoil humus loam with occasional dark root flecks
					var h_r := VoxelVolume.hash3(lx, ly, lz)
					if ly == 13 and h_r > 0.88:
						st.put_g(lx, ly, lz, &"bark", 0)
					else:
						st.put_g(lx, ly, lz, &"stratum_topsoil", -1)
				elif ly >= 6:
					# STRATUM 2: Unmistakable pale-to-charcoal scorched Ash Layer with embedded red terracotta rubble!
					var h_a := VoxelVolume.hash3(lx * 3, ly * 5, lz * 3)
					if ly == 8 and h_a > 0.72:
						st.put_g(lx, ly, lz, &"stratum_ash", 3)  # Sooty charcoal burn band!
					elif (ly == 7 or ly == 9) and h_a < 0.08:
						st.put_g(lx, ly, lz, &"terracotta", 0)   # Embedded burnt roof-tile shards!
					else:
						st.put_g(lx, ly, lz, &"stratum_ash", int(h_a * 3.0) % 3)
				else:
					# STRATUM 3: Warm golden-ochre First Dawn clay & ancient sandstone bedding
					var h_d := VoxelVolume.hash3(lx, ly * 7, lz)
					if ly == 2 and h_d < 0.12:
						st.put_g(lx, ly, lz, &"ruin_stone", 1)
					else:
						st.put_g(lx, ly, lz, &"stratum_dawn", -1)

	# 2. South Cutaway Dirt Ramp & Ground Apron (z = 86..107)
	st.paint_path(24, 86, 106, 108, &"dirt")
	for lz in range(0, 112):
		for lx in range(0, 132):
			if lx < 4 or lx >= 128 or lz < 4 or lz >= 108:
				var p := st.wp(lx, -1, lz)
				st.put_w(p, st.pal.ppick(&"grass", p.x, p.y, p.z, 6.0))

	# 3. UNCOVERED ANCIENT IMPERIAL MOSAIC FLOOR (x = 36..94, z = 30..82, y = 0 — sitting directly on grounded y = -1!)
	var mcx := 65
	var mcz := 56
	for lz in range(30, 83):
		for lx in range(36, 95):
			var on_outer := (lx <= 38 or lx >= 92 or lz <= 32 or lz >= 80)
			var on_key_band := (lx == 40 or lx == 90 or lz == 34 or lz == 78)
			var dx := absi(lx - mcx)
			var dz := absi(lz - mcz)
			var d_manh := dx + dz
			var d_sq := dx * dx + dz * dz
			var g: StringName = &"mosaic_ivory"
			var shade := 0
			if on_outer:
				g = &"mosaic_azure" if ((lx + lz) % 3 != 0) else &"mosaic_gold"
			elif on_key_band:
				# Classical meander key-border in imperial crimson & gold
				g = &"mosaic_crimson" if (((lx + lz) / 2) % 2 == 0) else &"mosaic_ivory"
			elif d_sq <= 16:
				# Central gilded sunburst medallion
				g = &"mosaic_gold"
				shade = 1 if d_sq <= 6 else 0
			elif d_manh >= 12 and d_manh <= 15:
				# Diamond imperial frame in lapis azure & gold
				g = &"mosaic_azure" if ((dx + dz) % 2 == 0) else &"mosaic_gold"
			elif d_manh >= 6 and d_manh <= 9:
				g = &"mosaic_crimson"
			elif (dx == dz or dx == 0 or dz == 0) and d_manh <= 22:
				g = &"mosaic_gold" if (d_manh % 2 == 0) else &"mosaic_azure"
			else:
				# Subtle ivory & pale stone checkerboard tesserae
				g = &"mosaic_ivory"
				shade = 0 if ((lx / 2 + lz / 2) % 2 == 0) else 1
			# Add authentic archaeological patina — a few dusty ochre dirt patches near the North-West corner
			if lx < 43 and lz < 37 and VoxelVolume.hash3(lx, 3, lz) > 0.55:
				g = &"stratum_dawn"
				shade = 0
			st.put_g(lx, 0, lz, g, shade)

	# Half-unearthed carved ancient stone frieze & gilded bronze relic coffer emerging on the mosaic!
	st.fill_box_g(Vector3i(46, 1, 38), Vector3i(54, 4, 43), &"ruin_stone", 0)
	st.fill_box_g(Vector3i(47, 5, 39), Vector3i(53, 5, 42), &"mosaic_gold", 0)
	st.fill_box_g(Vector3i(62, 1, 48), Vector3i(68, 4, 53), &"bronze", 0)
	st.fill_box_g(Vector3i(63, 4, 49), Vector3i(67, 5, 52), &"gold", 1)
	st.put_g(65, 5, 53, &"rune_cyan", 0)  # Glowing First Dawn lock seal on excavated coffer!
	# Half-buried terracotta amphora leaning against the West mosaic edge
	st.fill_box_g(Vector3i(38, 1, 58), Vector3i(43, 5, 63), &"terracotta", 0)
	st.fill_box_g(Vector3i(39, 6, 59), Vector3i(42, 7, 62), &"terracotta", 1)
	st.fill_box_g(Vector3i(40, 8, 60), Vector3i(41, 9, 61), &"terracotta", 2)

	# 4. HEAVY TIMBER SHORING FRAMES PINNING THE STEPPED STRATA WALLS (North, West & East)
	#    Vertical oak stanchions + horizontal lag-planks + diagonal strut braces!
	# North lower & mid shoring posts (z = 27)
	for sx: int in [36, 52, 65, 78, 94]:
		st.fill_timber_box(Vector3i(sx, 0, 26), Vector3i(sx + 1, 13, 27), true, &"doak")
		# Horizontal shoring rails along North Stratum 3 & Stratum 2 break
		if sx < 94:
			st.fill_timber_box(Vector3i(sx + 2, 5, 27), Vector3i(sx + 14, 6, 27), false, &"plank")
		# Angled timber kick-braces pinned solidly into mosaic floor edge
		st.line6_g(Vector3i(sx, 1, 31), Vector3i(sx, 6, 27), &"oak", 0)
	# North upper retaining boards along Stratum 2 / Stratum 1 step (z = 17, y = 6..14)
	for sx: int in [24, 44, 65, 86, 106]:
		st.fill_timber_box(Vector3i(sx, 6, 16), Vector3i(sx + 1, 19, 17), true, &"doak")
	st.fill_timber_box(Vector3i(24, 11, 17), Vector3i(107, 12, 17), false, &"plank")
	st.fill_timber_box(Vector3i(24, 16, 17), Vector3i(107, 17, 17), false, &"oak")

	# West & East pit wall shoring posts (x = 33 and x = 97)
	for sz: int in [34, 52, 70, 84]:
		st.fill_timber_box(Vector3i(32, 0, sz), Vector3i(33, 13, sz + 1), true, &"doak")
		st.fill_timber_box(Vector3i(97, 0, sz), Vector3i(98, 13, sz + 1), true, &"doak")
		st.line6_g(Vector3i(36, 1, sz), Vector3i(33, 6, sz), &"oak", 0)
		st.line6_g(Vector3i(94, 1, sz), Vector3i(97, 6, sz), &"oak", 0)
	st.fill_timber_box(Vector3i(33, 5, 28), Vector3i(33, 6, 85), false, &"plank")
	st.fill_timber_box(Vector3i(97, 5, 28), Vector3i(97, 6, 85), false, &"plank")

	# 5. WOODEN EXCAVATION LADDER DESCENDING THE EAST STRATUM WALL (x = 92..95, z = 60..64, y = 0..19)
	st.fill_timber_box(Vector3i(95, 0, 58), Vector3i(96, 12, 58), true, &"oak")
	st.fill_timber_box(Vector3i(95, 0, 65), Vector3i(96, 12, 65), true, &"oak")
	for ry in range(2, 12, 3):
		st.fill_timber_box(Vector3i(95, ry, 59), Vector3i(95, ry, 64), false, &"plank")

	# 6. SURVEYOR'S TAUT STRING GRID WITH RED MARKER STAKES (y = 14 across the open excavation trench!)
	#    Strictly 6-connected straight horizontal lines spanning between grounded oak stakes!
	var grid_xs := [34, 55, 76, 96]
	var grid_zs := [28, 46, 64, 82]
	var string_y := 13
	# Perimeter grounded oak surveying stakes rising cleanly from terrace bench / pit rim to y = 17
	for gx: int in grid_xs:
		# North stakes at z = 25 (sitting solidly on bench y = 5 -> 17)
		st.fill_timber_box(Vector3i(gx, 6, 25), Vector3i(gx, 16, 25), true, &"oak")
		st.fill_box_g(Vector3i(gx, 15, 24), Vector3i(gx + 2, 16, 24), &"arch_crimson", 0)  # Matte red survey flag!
		# South stakes at z = 84 (grounded from y = 0 -> 16)
		st.fill_timber_box(Vector3i(gx, 0, 84), Vector3i(gx, 16, 84), true, &"oak")
		st.fill_box_g(Vector3i(gx, 15, 85), Vector3i(gx + 2, 16, 85), &"arch_crimson", 0)
		# Taut N-S surveyor string spanning cleanly from North stake to South stake at y = string_y!
		for sz in range(25, 85):
			st.put_g(gx, string_y, sz, &"arch_string", 0)
	for gz: int in grid_zs:
		# West stakes at x = 31 (sitting solidly on bench y = 5 -> 16)
		st.fill_timber_box(Vector3i(31, 6, gz), Vector3i(31, 16, gz), true, &"oak")
		# East stakes at x = 99 (sitting solidly on bench y = 5 -> 16)
		st.fill_timber_box(Vector3i(99, 6, gz), Vector3i(99, 16, gz), true, &"oak")
		# Taut E-W surveyor string spanning cleanly from West stake to East stake!
		for sx in range(31, 100):
			st.put_g(sx, string_y, gz, &"arch_string", 0)

	# 7. ANGLED WOODEN SIFTING SCREEN & SIFTED SPOIL HEAP (South-West cutaway terrace, x = 28..48, z = 88..104)
	# Mounded spoil dirt heap sitting solidly on y = 0..6
	for dz in range(-6, 7):
		for dx in range(-7, 8):
			var d2 := dx * dx + dz * dz
			if d2 <= 44:
				var mh := maxi(1, 6 - int(sqrt(float(d2)) * 0.85))
				for my in range(0, mh):
					st.put_g(36 + dx, my, 96 + dz, &"stratum_topsoil" if my > 2 else &"stratum_ash", -1)
	# A-frame sifting screen straddling the spoil heap (grounded legs + tilted timber sieve frame!)
	st.fill_timber_box(Vector3i(44, 0, 90), Vector3i(45, 11, 91), true, &"oak")
	st.fill_timber_box(Vector3i(44, 0, 100), Vector3i(45, 11, 101), true, &"oak")
	st.fill_timber_box(Vector3i(53, 0, 90), Vector3i(54, 7, 91), true, &"oak")
	st.fill_timber_box(Vector3i(53, 0, 100), Vector3i(54, 7, 101), true, &"oak")
	# Sloped sifting frame side rails & wooden lattice bars (6-connected!)
	st.line6_g(Vector3i(44, 11, 90), Vector3i(54, 7, 90), &"doak", 0)
	st.line6_g(Vector3i(44, 11, 101), Vector3i(54, 7, 101), &"doak", 0)
	for step_i in range(0, 11):
		var sx := 44 + step_i
		var sy := 11 - (step_i * 4) / 10
		if step_i == 0 or step_i == 10 or (step_i % 2 == 0):
			st.fill_box_g(Vector3i(sx, sy, 90), Vector3i(sx, sy, 101), &"oak" if (step_i == 0 or step_i == 10) else &"rope", 0)
		else:
			st.put_g(sx, sy, 90, &"doak", 0)
			st.put_g(sx, sy, 101, &"doak", 0)
			for gz in range(92, 100, 2):
				st.put_g(sx, sy, gz, &"rope", 1)

	# 8. EXPEDITION PICKAXES, SHOVEL, ARTIFACT CRATE & GLOWING TRIPOD LANTERNS!
	# Wooden artifact crate with recovered painted shards (South-East pit apron, x = 80..92, z = 88..98)
	st.fill_timber_box(Vector3i(82, 0, 89), Vector3i(92, 6, 97), false, &"plank")
	st.fill_timber_box(Vector3i(83, 2, 90), Vector3i(91, 6, 96), false, &"doak")  # Recessed interior wall
	st.fill_box_g(Vector3i(84, 5, 91), Vector3i(90, 6, 95), &"stratum_dawn", 2)    # Packing sand
	st.fill_box_g(Vector3i(85, 7, 92), Vector3i(87, 7, 94), &"terracotta", 1)      # Pottery shards
	st.fill_box_g(Vector3i(88, 7, 92), Vector3i(90, 7, 94), &"mosaic_azure", 1)    # Glazed tiles
	# Iron-headed Archaeological Pickaxes (one standing propped against East crate, one leaning by North mosaic!)
	_build_pickaxe_prop(st, 78, 0, 90, true)
	_build_pickaxe_prop(st, 74, 1, 34, false)

	# 3 Warm Glowing Brass Tripod Lanterns illuminating the mosaic floor & stepped strata walls!
	_build_tripod_lantern(st, 42, 1, 76, 14)
	_build_tripod_lantern(st, 88, 1, 76, 14)
	_build_tripod_lantern(st, 65, 6, 22, 14)

	# Optional live VOXD carved cell overlay (carves small brush/pickaxe notches inside the upper/mid bench if supplied!)
	var voxd_cells: Array = st.plan.get("voxd_carved_cells", [])
	for cv in voxd_cells:
		if cv is Dictionary:
			var cx := clampi(int((cv as Dictionary).get("x", 0)), 0, 10)
			var cz := clampi(int((cv as Dictionary).get("z", 0)), 0, 10)
			var strat := clampi(int((cv as Dictionary).get("stratum", 1)), 1, 3)
			var wy := 12 if strat == 1 else (6 if strat == 2 else 1)
			st.put_g(24 + cx, wy, 20 + cz, &"stratum_dawn" if strat == 3 else (&"stratum_ash" if strat == 2 else &"stratum_topsoil"), 0)

	st.anchors[&"mosaic_floor"] = st.wp(65, 2, 56)
	st.anchors[&"stratum_wall_north"] = st.wp(65, 10, 20)
	st.anchors[&"sifting_screen"] = st.wp(49, 8, 95)
	st.anchors[&"relic_coffer"] = st.wp(65, 4, 51)
	st.door_world_pos = st.wp(65, 0, 104)
	st.door_facing = Vector3i(0, 0, 1)
	st.walk_start_world = st.wp(32, 0, 105)
	st.walk_target_world = st.wp(98, 0, 105)
	st.walk_waypoints_world = [st.wp(32, 0, 105), st.wp(65, 0, 105), st.wp(98, 0, 105)]
	st.interactables.append({"id": &"dig_trench_survey", "command_op": &"arch_excavate_layer", "world_pos": st.wp(65, 4, 51), "stand_pos": st.wp(65, 1, 62)})


static func _build_pickaxe_prop(st: _ArchBuildState, cx: int, y0: int, cz: int, tall: bool) -> void:
	# Grounded timber handle leaning slightly + curved forged steel double-head pickaxe!
	var h := 13 if tall else 11
	st.fill_timber_box(Vector3i(cx, y0, cz), Vector3i(cx, y0 + h, cz), true, &"oak")
	st.fill_box_g(Vector3i(cx - 1, y0 + h - 1, cz), Vector3i(cx + 1, y0 + h, cz), &"iron", 0)
	st.fill_box_g(Vector3i(cx - 4, y0 + h - 1, cz), Vector3i(cx + 4, y0 + h - 1, cz), &"steel", 0)
	st.put_g(cx - 5, y0 + h - 2, cz, &"steel", 1)
	st.put_g(cx + 5, y0 + h - 2, cz, &"steel", 1)
	st.put_g(cx - 4, y0 + h - 2, cz, &"steel", 0)
	st.put_g(cx + 4, y0 + h - 2, cz, &"steel", 0)


static func _build_tripod_lantern(st: _ArchBuildState, cx: int, y0: int, cz: int, height: int) -> void:
	# 3-legged wooden surveyor tripod (6-connected cleanly to ground y0) + brass hanging lantern!
	var top_y := y0 + height
	st.line6_g(Vector3i(cx - 3, y0, cz + 2), Vector3i(cx, top_y, cz), &"doak", 0)
	st.line6_g(Vector3i(cx + 3, y0, cz + 2), Vector3i(cx, top_y, cz), &"doak", 0)
	st.line6_g(Vector3i(cx, y0, cz - 3), Vector3i(cx, top_y, cz), &"doak", 0)
	# Iron top collar + short hanging chain down to glowing brass lantern cage (6-connected!)
	st.fill_box_g(Vector3i(cx - 1, top_y, cz - 1), Vector3i(cx + 1, top_y + 1, cz + 1), &"iron", 0)
	st.fill_box_g(Vector3i(cx, top_y - 2, cz), Vector3i(cx, top_y, cz), &"iron", 1)
	st.fill_box_g(Vector3i(cx - 1, top_y - 6, cz - 1), Vector3i(cx + 1, top_y - 2, cz + 1), &"brass", 1)
	for ly in range(top_y - 5, top_y - 2):
		st.put_g(cx, ly, cz + 1, &"arch_lamp", 0)
		st.put_g(cx, ly, cz - 1, &"arch_lamp", 0)
		st.put_g(cx + 1, ly, cz, &"arch_lamp", 0)
		st.put_g(cx - 1, ly, cz, &"arch_lamp", 0)
	st.add_light(Vector3(st.wp(cx, top_y - 4, cz)), &"LAMP", 1.8, 7.5)


# ===================================================================== 2. overgrown_sunken_archway

static func _build_overgrown_sunken_archway(st: _ArchBuildState) -> void:
	st.fill_ground_pad(&"forest_loam")

	# 1. Undulating Mossy Forest Loam Floor & Half-Buried Ancient Imperial Road Slabs (y = -1..6)
	for lz in range(0, 112):
		for lx in range(0, 128):
			# Gentle forest loam berms rising along flanks and behind arch, dipping along the sunken central road!
			var dist_road := absi(lx - 64)
			var mound_h := 0
			if dist_road > 24:
				mound_h = mini(7, (dist_road - 22) / 5 + int(VoxelVolume.value_noise(lx * 0.08, lz * 0.08, 19) * 3.0))
			elif lz < 24:
				mound_h = mini(5, (24 - lz) / 5)
			for ly in range(0, mound_h):
				var is_top := (ly == mound_h - 1)
				if is_top:
					var g_top: StringName = &"deepmoss" if VoxelVolume.hash3(lx, ly, lz) > 0.32 else &"forest_loam"
					st.put_g(lx, ly, lz, g_top, -1)
				else:
					st.put_g(lx, ly, lz, &"forest_loam", -1)
			if mound_h == 0:
				# Sunken ancient stone causeway stones peeking through rich moss & forest loam!
				var on_slab := (dist_road <= 18 and ((lx / 6 + lz / 6) % 2 == 0 or VoxelVolume.hash3(lx / 4, 2, lz / 4) > 0.35))
				if on_slab and posmod(lx, 6) != 0 and posmod(lz, 6) != 0:
					st.put_g(lx, -1, lz, &"ruin_stone", -1)
					if VoxelVolume.hash3(lx, 7, lz) > 0.72:
						st.put_g(lx, 0, lz, &"moss", -1)
				else:
					var p := st.wp(lx, -1, lz)
					st.put_w(p, st.pal.ppick(&"deepmoss" if VoxelVolume.hash3(lx, 1, lz) > 0.4 else &"forest_loam", p.x, p.y, p.z, 5.0))

	# 2. MONUMENTAL WEATHERED IMPERIAL TRIUMPHAL ARCH (x = 24..104, z = 36..58, height up to y = 66)
	var acx := 64
	var z0 := 38
	var z1 := 56
	var arch_r_in := 17
	var arch_r_out := 23
	var arch_cy := 31

	for ly in range(0, 65):
		for lz in range(z0, z1 + 1):
			for lx in range(24, 105):
				# Architectural stepped plinth base (y = 0..7)
				var is_plinth := (ly <= 7)
				var x_min := 24 if is_plinth else 26
				var x_max := 104 if is_plinth else 102
				var z_min := z0 - 2 if is_plinth else z0
				var z_max := z1 + 2 if is_plinth else z1
				if lx < x_min or lx > x_max or lz < z_min or lz > z_max:
					continue

				# Dramatic ruined diagonal parapet erosion (West side survives to y = 63, East side crumbles down to y = 47!)
				var erode_top := 63 - maxi(0, (lx - 68) / 2) - int(VoxelVolume.value_noise(lx * 0.14, lz * 0.14, 73) * 6.0)
				if ly > erode_top:
					continue

				# Central grand semicircular triumphal archway tunnel cutout!
				var dx := lx - acx
				var dy := ly - arch_cy
				var in_tunnel := false
				if ly <= arch_cy and absi(dx) <= arch_r_in:
					in_tunnel = true
				elif ly > arch_cy and (dx * dx + dy * dy) <= arch_r_in * arch_r_in:
					in_tunnel = true
				if in_tunnel:
					continue

				# Recessed decorative side niches carved into the thick flanking piers (front +Z face, y = 14..32)
				var in_left_niche := (lx >= 33 and lx <= 41 and ly >= 14 and ly <= 32 and lz >= z1 - 3)
				var in_right_niche := (lx >= 87 and lx <= 95 and ly >= 14 and ly <= 32 and lz >= z1 - 3)
				if in_left_niche or in_right_niche:
					continue

				# Determine stone material: radiating carved voussoir arch ring, moulded cornice band, or weathered ashlar!
				var d2 := dx * dx + dy * dy
				var on_voussoir := (ly >= arch_cy - 1 and d2 > arch_r_in * arch_r_in and d2 <= arch_r_out * arch_r_out and (lz <= z0 + 2 or lz >= z1 - 2))
				var on_cornice := (ly == 52 or ly == 53 or ly == 8)
				var p := st.wp(lx, ly, lz)
				if on_voussoir:
					var ang := atan2(float(dy), float(dx))
					var is_keystone := (absi(dx) <= 3 and ly >= arch_cy + arch_r_in)
					if is_keystone:
						st.put_g(lx, ly, lz, &"gold" if (ly == arch_cy + arch_r_in + 3 and absi(dx) <= 1 and lz == z1) else &"ashlar", 3)
					else:
						st.put_w(p, Masonry.voussoir(st.pal, ang, sqrt(float(d2))))
				elif on_cornice:
					st.put_g(lx, ly, lz, &"ashlar", 3 if (posmod(lx, 4) < 2) else 1)
				else:
					var vid := Masonry.ashlar(st.pal, p.x, p.y, p.z, &"ruin_stone")
					# Weathered damp moss staining near base & broken parapet edge
					if (ly <= 5 or ly >= erode_top - 2) and VoxelVolume.hash3(lx, ly, lz) > 0.56:
						st.put_g(lx, ly, lz, &"moss", -1)
					else:
						st.put_w(p, vid)

	# Engaged Fluted Imperial Columns framing the triumphal opening on BOTH front faces (x = 29, 44, 84, 99 at z = z1 + 1..2)
	for col_x: int in [29, 44, 84, 99]:
		var col_top := 51 if col_x < 85 else (47 if col_x < 95 else 38)  # East outer column fractured shorter!
		# Molded plinth base
		st.fill_box_g(Vector3i(col_x - 2, 0, z1), Vector3i(col_x + 2, 7, z1 + 4), &"ruin_stone", 1)
		# Fluted shaft
		for ly in range(8, col_top):
			for dx in range(-1, 2):
				var shade := 3 if dx == 0 else 1
				st.put_g(col_x + dx, ly, z1 + 1, &"ashlar", shade)
				st.put_g(col_x + dx, ly, z1 + 2, &"ashlar", shade)
				if dx == 0:
					st.put_g(col_x, ly, z1 + 3, &"ashlar", 3)
		# Carved capital crown (if intact!)
		if col_top >= 47:
			st.fill_box_g(Vector3i(col_x - 2, col_top, z1), Vector3i(col_x + 2, col_top + 2, z1 + 4), &"ashlar", 3)
			st.fill_box_g(Vector3i(col_x - 2, col_top + 1, z1 + 3), Vector3i(col_x + 2, col_top + 1, z1 + 4), &"gold", 0)

	# 3. THICK MOSS CARPETING & 6-CONNECTED CLIMBING VINES COILING UP COLUMNS & DRAPING THE ARCH!
	# Top moss blanket across the ruined parapet crown (strictly anchored to stone below!)
	for lz in range(z0, z1 + 1):
		for lx in range(26, 103):
			for ly in range(64, 34, -1):
				if st.get_local(lx, ly, lz) != 0:
					if ly >= 42 and VoxelVolume.hash3(lx, ly, lz) > 0.25:
						st.put_g(lx, ly + 1, lz, &"deepmoss" if (lx + lz) % 2 == 0 else &"moss", -1)
						if VoxelVolume.hash3(lx * 3, ly, lz * 2) > 0.65:
							st.put_g(lx, ly + 2, lz, &"vine_leaf", -1)
					break

	# Coiling 6-connected vines wrapping West column (x = 44) & East pier (x = 84), climbing from ground to arch crown!
	for v_spec: Array in [[44, 1, 50], [84, -1, 46], [29, 1, 48]]:
		var vx0: int = v_spec[0]
		var dir_s: int = v_spec[1]
		var vmax_y: int = v_spec[2]
		var prev_pt := Vector3i(vx0, 0, z1 + 3)
		for ly in range(0, vmax_y):
			var swirl := int(round(sin(float(ly) * 0.28) * 2.0)) * dir_s
			var cur_pt := Vector3i(vx0 + swirl, ly, z1 + 3)
			st.line6_g(prev_pt, cur_pt, &"vine_stem", 0)
			if ly % 3 == 0:
				st.put_g(cur_pt.x + dir_s, ly, cur_pt.z, &"vine_leaf", 0)
				st.put_g(cur_pt.x, ly, cur_pt.z + 1, &"vine_leaf", 1)
			prev_pt = cur_pt
	# Hanging 6-connected vine garlands dropping 4..9 voxels from the arch soffit!
	for lx in range(acx - 14, acx + 15, 4):
		var dx := lx - acx
		var soffit_y := arch_cy + int(sqrt(maxf(0.0, float(arch_r_in * arch_r_in - dx * dx))))
		var drop := 4 + (absi(dx * 5) % 6)
		for dy in range(0, drop):
			var vy := soffit_y + 1 - dy
			if vy >= 8:
				st.put_g(lx, vy, z1, &"vine_stem" if dy < drop - 2 else &"vine_leaf", -1)
				if dy % 2 == 1:
					st.put_g(lx + 1, vy, z1, &"vine_leaf", 1)

	# 4. FALLEN CARVED STONE CAPITAL & BROKEN COLUMN DRUM HALF-BURIED IN FOREGROUND LOAM!
	# Fallen Corinthian/Imperial carved capital (South-East foreground: x = 76..94, z = 72..88)
	st.fill_box_g(Vector3i(78, 0, 74), Vector3i(92, 6, 86), &"ruin_stone", 2)
	st.fill_box_g(Vector3i(76, 1, 72), Vector3i(94, 4, 88), &"ashlar", 1)
	# Carved corner volute scrolls & gilded acanthus frieze on the fallen capital!
	for vx: int in [76, 93]:
		for vz: int in [72, 87]:
			st.fill_box_g(Vector3i(vx, 0, vz), Vector3i(vx + 1, 8, vz + 1), &"ashlar", 3)
			st.put_g(vx, 7, vz, &"gold", 0)
	st.fill_box_g(Vector3i(80, 7, 76), Vector3i(90, 9, 84), &"ashlar", 0)
	st.fill_box_g(Vector3i(81, 10, 77), Vector3i(88, 10, 82), &"moss", 1)  # Moss patch crowning fallen stone!
	# Broken fluted column drum lying diagonally in South-West foreground (x = 28..48, z = 74..86)
	for lx in range(30, 48):
		for dy in range(0, 7):
			for dz in range(-3, 4):
				if (dy - 3) * (dy - 3) + dz * dz <= 11:
					var g_c: StringName = &"ashlar" if (dy % 2 == 0) else &"ruin_stone"
					st.put_g(lx, dy, 80 + dz, g_c, 3 if dy >= 5 else 1)
		if lx % 4 == 0:
			st.put_g(lx, 7, 80, &"moss", 0)

	# 5. ANCIENT DEEPWOOD FOREST TREES FRAMING THE ARCHWAY + WARM EXPLORER TRAIL LANTERN!
	_build_gnarled_ruin_tree(st, 12, 22, 46)
	_build_gnarled_ruin_tree(st, 114, 26, 42)
	_build_gnarled_ruin_tree(st, 16, 88, 34)
	# Explorer's warm brass camp lantern resting atop a fallen ashlar block beside the causeway (casts golden glow onto arch!)
	st.fill_box_g(Vector3i(50, 0, 78), Vector3i(55, 5, 83), &"ruin_stone", 1)
	st.fill_box_g(Vector3i(52, 6, 80), Vector3i(54, 10, 82), &"brass", 1)
	for ly in range(7, 10):
		st.put_g(53, ly, 82, &"arch_lamp", 0)
		st.put_g(53, ly, 80, &"arch_lamp", 0)
		st.put_g(54, ly, 81, &"arch_lamp", 0)
		st.put_g(52, ly, 81, &"arch_lamp", 0)
	st.add_light(Vector3(st.wp(53, 11, 81)), &"LAMP", 2.7, 11.5)
	# Soft twilight moonlight-cyan aura tucked inside the archway keystone!
	st.add_light(Vector3(st.wp(acx, 28, 55)), &"RUNE", 1.25, 10.0)

	st.anchors[&"arch_center"] = st.wp(acx, 18, 47)
	st.anchors[&"fallen_capital"] = st.wp(85, 6, 80)
	st.anchors[&"broken_column"] = st.wp(39, 4, 80)
	st.door_world_pos = st.wp(acx, 0, 102)
	st.door_facing = Vector3i(0, 0, 1)
	st.walk_start_world = st.wp(acx, 0, 104)
	st.walk_target_world = st.wp(acx, 0, 14)
	st.walk_waypoints_world = [st.wp(acx, 0, 104), st.wp(acx, 0, 56), st.wp(acx, 0, 14)]
	st.interactables.append({"id": &"sunken_arch_survey", "command_op": &"arch_survey_site", "world_pos": st.wp(85, 8, 80), "stand_pos": st.wp(72, 0, 86)})


static func _build_gnarled_ruin_tree(st: _ArchBuildState, cx: int, cz: int, height: int) -> void:
	# Grounded spreading gnarled roots + tapered ancient oak trunk + multi-tiered organic canopy (100% 6-connected!)
	for rdir: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
		st.line6_g(Vector3i(cx + rdir.x * 6, 0, cz + rdir.z * 6), Vector3i(cx, 7, cz), &"bark", 0)
	var top_y := mini(st.lot.y - 16, height)
	for ly in range(0, top_y):
		var rad := 2 if ly < 14 else 1
		for dz in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				if rad == 2 and absi(dx) == 2 and absi(dz) == 2:
					continue
				st.put_g(cx + dx, ly, cz + dz, &"bark", -1)
	# Multi-tiered asymmetric cathedral-oak branches + lush layered leaf domes + short moss wisps!
	var b_specs := [
		[Vector3i(cx - 8, top_y - 3, cz + 4), 22],
		[Vector3i(cx + 8, top_y - 1, cz - 3), 24],
		[Vector3i(cx + 3, top_y + 2, cz + 7), 22],
		[Vector3i(cx - 4, top_y + 1, cz - 7), 20],
		[Vector3i(cx,     top_y + 7, cz),     30],
	]
	for bs: Array in b_specs:
		var be: Vector3i = bs[0]
		var r2_max: int = int(bs[1])
		st.line6_g(Vector3i(cx, top_y - 8, cz), be, &"bark", 0)
		for dy in range(-5, 6):
			for dz in range(-6, 7):
				for dx in range(-6, 7):
					if dx * dx + dy * dy * 2 + dz * dz <= r2_max:
						if st.get_local(be.x + dx, be.y + dy, be.z + dz) == 0:
							var lg: StringName = &"oakleaf" if ((dx + dy + dz) % 3 != 0) else (&"vine_leaf" if dy > 0 else &"deepmoss")
							st.put_g(be.x + dx, be.y + dy, be.z + dz, lg, -1)


# ===================================================================== 3. ancient_rune_obelisk_site

static func _build_ancient_rune_obelisk_site(st: _ArchBuildState) -> void:
	st.fill_ground_pad(&"grass")

	var cx := 62
	var cz := 54
	# 1. Concentric Ruined Sanctuary Flagstone Ring & Moss-Cracked Pavement
	for lz in range(0, 112):
		for lx in range(0, 124):
			var dx := lx - cx
			var dz := lz - cz
			var d2 := dx * dx + dz * dz
			if d2 <= 44 * 44:
				var on_outer_ring := (d2 >= 36 * 36 and d2 <= 42 * 42)
				var on_inner_ring := (d2 >= 18 * 18 and d2 <= 22 * 22)
				if on_outer_ring or on_inner_ring:
					st.put_g(lx, -1, lz, &"ruin_stone", 2 if (posmod(lx + lz, 6) != 0) else 3)
				elif d2 < 36 * 36:
					var flag_g: StringName = &"cobble" if VoxelVolume.hash3(lx / 3, 2, lz / 3) > 0.25 else &"moss"
					st.put_g(lx, -1, lz, flag_g, -1)

	# 2. Stepped Octagonal Sanctuary Pedestal (y = 0..10)
	for ly in range(0, 11):
		var r := 16 if ly < 4 else (13 if ly < 8 else 10)
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if absi(dx) + absi(dz) <= (r * 3) / 2 and absi(dx) <= r and absi(dz) <= r:
					var is_trim := (ly == 3 or ly == 7 or ly == 10)
					if is_trim and (absi(dx) == r or absi(dz) == r):
						st.put_g(cx + dx, ly, cz + dz, &"ruin_stone", 2)
					else:
						var p := st.wp(cx + dx, ly, cz + dz)
						st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"obelisk_stone"))

	# 3. TOWERING CRACKED WEATHERED FIRST-DAWN MONOLITH (y = 11..78) WITH GLOWING GOLD & CYAN ERA GLYPHS!
	for ly in range(11, 79):
		var hw := 6 if ly < 36 else (5 if ly < 60 else (4 if ly < 70 else maxi(1, 4 - (ly - 70) / 2)))
		for dz in range(-hw, hw + 1):
			for dx in range(-hw, hw + 1):
				# Subtle beveled corners on lower shaft
				if hw >= 5 and absi(dx) == hw and absi(dz) == hw:
					continue
				var on_face := (absi(dx) == hw or absi(dz) == hw)
				# Diagonal structural crack carved 1 voxel into the front & side stone (never disconnects interior core!)
				var crack_a := on_face and absi((ly - 42) - dx * 2) <= 0 and ly >= 34 and ly <= 50 and dz >= 0
				var crack_b := on_face and absi((ly - 24) + dx * 2) <= 0 and ly >= 18 and ly <= 30 and dz >= 0
				if crack_a or crack_b:
					continue

				if on_face and ly >= 16 and ly <= 66:
					# Carved glowing faded gold & cyan era glyph patterns down all 4 faces!
					var u := dx if absi(dz) == hw else dz
					var band := (ly - 16) % 14
					var is_gold_glyph := false
					var is_cyan_glyph := false
					if band == 2 or band == 10:
						is_gold_glyph = (absi(u) <= 2)
					elif band == 6:
						is_cyan_glyph = (absi(u) <= 1)
					elif (band == 4 or band == 8) and absi(u) == 2:
						is_gold_glyph = true
					elif (band == 5 or band == 7) and absi(u) == 1:
						is_cyan_glyph = true
					elif band == 12 and u == 0:
						is_gold_glyph = true

					if is_cyan_glyph:
						st.put_g(cx + dx, ly, cz + dz, &"rune_cyan", 0 if (ly % 2 == 0) else 1)
						continue
					elif is_gold_glyph:
						st.put_g(cx + dx, ly, cz + dz, &"rune_gold", 0 if (ly % 3 == 0) else 1)
						continue

				# Pyramidion apex gilded rune veins!
				if ly >= 71 and (dx == 0 or dz == 0):
					st.put_g(cx + dx, ly, cz + dz, &"rune_gold", 1)
				else:
					var sh := 0 if ((lx_hash_obelisk(cx + dx, ly, cz + dz)) > 0.45) else 2
					st.put_g(cx + dx, ly, cz + dz, &"obelisk_stone", sh)

	st.add_light(Vector3(st.wp(cx, 38, cz + 9)), &"RUNE", 1.9, 10.0)
	st.add_light(Vector3(st.wp(cx, 56, cz - 9)), &"LAMP", 1.4, 8.5)

	# 4. 6 RADIAL BROKEN PLINTH STONES & FALLEN CAPSTONE SHARD RINGING THE MONOLITH!
	var plinth_specs := [
		[cx - 32, cz - 20, 26, true],
		[cx + 32, cz - 20, 22, true],
		[cx - 36, cz + 14, 18, false],
		[cx + 36, cz + 14, 24, true],
		[cx - 20, cz + 34, 14, false],
		[cx + 20, cz + 34, 19, true],
	]
	for ps: Array in plinth_specs:
		var px: int = ps[0]
		var pz: int = ps[1]
		var ph: int = ps[2]
		var has_rune: bool = ps[3]
		st.fill_box_g(Vector3i(px - 4, 0, pz - 4), Vector3i(px + 4, 3, pz + 4), &"ruin_stone", 1)
		for ly in range(4, ph):
			for dz in range(-2, 3):
				for dx in range(-2, 3):
					# Jagged diagonal fracture top!
					if ly > ph - 5 + (dx + dz) / 2:
						continue
					var is_r := has_rune and (ly == 10 or ly == 11) and dx == 0 and dz == 2
					st.put_g(px + dx, ly, pz + dz, &"rune_cyan" if is_r else &"obelisk_stone", 0 if is_r else 1)

	# Toppled broken monolith shard lying on moss in South-East foreground
	st.fill_box_g(Vector3i(cx + 12, 0, cz + 18), Vector3i(cx + 24, 4, cz + 23), &"obelisk_stone", 1)
	st.fill_box_g(Vector3i(cx + 15, 4, cz + 19), Vector3i(cx + 21, 5, cz + 22), &"obelisk_stone", 0)
	st.fill_box_g(Vector3i(cx + 17, 5, cz + 20), Vector3i(cx + 19, 5, cz + 21), &"rune_gold", 0)

	st.anchors[&"obelisk_center"] = st.wp(cx, 36, cz)
	st.anchors[&"fallen_shard"] = st.wp(cx + 18, 3, cz + 20)
	st.door_world_pos = st.wp(cx, 0, 102)
	st.door_facing = Vector3i(0, 0, 1)
	st.walk_start_world = st.wp(20, 0, 100)
	st.walk_target_world = st.wp(104, 0, 100)
	st.walk_waypoints_world = [st.wp(20, 0, 100), st.wp(cx, 0, 100), st.wp(104, 0, 100)]
	st.interactables.append({"id": &"obelisk_inscription", "command_op": &"arch_survey_site", "world_pos": st.wp(cx, 24, cz + 6), "stand_pos": st.wp(cx, 0, cz + 20)})


static func lx_hash_obelisk(x: int, y: int, z: int) -> float:
	return VoxelVolume.hash3(x * 3, y / 2, z * 3)


# ===================================================================== 4. scholars_restoration_tent

static func _build_scholars_restoration_tent(st: _ArchBuildState) -> void:
	var seed_v := int(st.plan["seed"])
	st.fill_ground_pad(&"grass")

	# Camp apron: packed dirt clearing with cobblestone border & duckboard approach walkway
	st.paint_path(12, 12, 116, 100, &"dirt")
	st.paint_cobble_rect(20, 16, 108, 78)
	# Timber duckboard walkway approaching South tent entrance (x = 54..74, z = 80..104)
	for lz in range(80, 105, 3):
		st.fill_timber_box(Vector3i(54, 0, lz), Vector3i(74, 0, lz + 1), false, &"plank")
	st.fill_timber_box(Vector3i(56, 0, 80), Vector3i(57, 0, 104), false, &"doak")
	st.fill_timber_box(Vector3i(71, 0, 80), Vector3i(72, 0, 104), false, &"doak")

	# 1. RAISED TIMBER PAVILION DECK (x = 22..106, z = 18..76, y = 0..3)
	st.fill_timber_box(Vector3i(22, 0, 18), Vector3i(106, 2, 76), false, &"doak")
	st.fill_timber_box(Vector3i(23, 3, 19), Vector3i(105, 3, 75), false, &"plank")
	# Warm scholars' woven rug down the center studio bay (matte non-swaying CLOTH!)
	st.fill_box_g(Vector3i(48, 3, 28), Vector3i(82, 3, 66), &"arch_crimson", 0)
	for lx in range(48, 83):
		st.put_g(lx, 3, 28, &"arch_gold_cloth", 1)
		st.put_g(lx, 3, 66, &"arch_gold_cloth", 1)
	for lz in range(28, 67):
		st.put_g(48, 3, lz, &"arch_gold_cloth", 1)
		st.put_g(82, 3, lz, &"arch_gold_cloth", 1)

	# 2. HEAVY OAK PAVILION FRAME & TAUT GUY-ROPES STAKED TO GROUND!
	var px_list := [23, 64, 104]
	var pz_list := [19, 47, 74]
	for px: int in px_list:
		for pz: int in pz_list:
			if px == 64 and pz == 47:
				continue  # Keep interior studio wide open!
			if px == 64 and pz == 74:
				continue  # Open grand South front portal for unobstructed view into restoration studio!
			var h_pole := 37
			st.fill_timber_box(Vector3i(px, 3, pz), Vector3i(px + 1, h_pole, pz + 1), true, &"oak")
			st.fill_box_g(Vector3i(px, h_pole + 1, pz), Vector3i(px + 1, h_pole + 2, pz + 1), &"brass", 1)
	# Eave perimeter beams tying poles cleanly together (y = 36..38)
	st.fill_timber_box(Vector3i(22, 36, 18), Vector3i(106, 38, 20), false, &"doak")
	st.fill_timber_box(Vector3i(22, 36, 73), Vector3i(106, 38, 75), false, &"doak")
	st.fill_timber_box(Vector3i(22, 36, 18), Vector3i(24, 38, 75), false, &"doak")
	st.fill_timber_box(Vector3i(104, 36, 18), Vector3i(106, 38, 75), false, &"doak")

	# Taut 6-connected guy-ropes from corner eaves down to grounded oak tent stakes!
	for gr: Array in [
		[Vector3i(22, 36, 18), Vector3i(10, 0, 10)],
		[Vector3i(106, 36, 18), Vector3i(118, 0, 10)],
		[Vector3i(22, 36, 75), Vector3i(10, 0, 84)],
		[Vector3i(106, 36, 75), Vector3i(118, 0, 84)],
	]:
		var stake: Vector3i = gr[1]
		st.fill_timber_box(Vector3i(stake.x, 0, stake.z), Vector3i(stake.x + 1, 5, stake.z + 1), true, &"doak")
		st.line6_g(Vector3i(stake.x, 4, stake.z), gr[0] as Vector3i, &"rope", 0)

	# 3. CREAM-AND-OCHRE STRIPED CANVAS EXPEDITION PAVILION ROOF & REAR CURTAIN (STRICT MATTE CLOTH!)
	# Rear canvas curtain wall (z = 19, y = 4..36) + partial West/East rear wind flaps (z = 19..42)
	for ly in range(4, 37):
		for lx in range(25, 104):
			var stripe: StringName = &"arch_canvas_cream" if (posmod(lx, 12) < 8) else &"arch_canvas_ochre"
			st.put_g(lx, ly, 19, stripe, 0 if (ly > 5 and ly < 35) else 2)
		for lz in range(20, 42):
			var s_side: StringName = &"arch_canvas_cream" if (posmod(lz, 10) < 7) else &"arch_canvas_ochre"
			st.put_g(23, ly, lz, s_side, 0)
			st.put_g(105, ly, lz, s_side, 0)

	# Pitched expedition canvas canopy roof (y = 38..56, hollow underneath, solid 6-connected shell!)
	var rx0 := 20
	var rx1 := 108
	var rz0 := 16
	var rz1 := 77
	for step in range(19):
		var ry := 38 + step
		var ix0 := rx0 + step
		var ix1 := rx1 - step
		var iz0 := mini(rz0 + step, (rz0 + rz1) / 2 - 1)
		var iz1 := maxi(rz1 - step, (rz0 + rz1) / 2 + 1)
		if ix0 > ix1:
			break
		for lz in range(iz0, iz1 + 1):
			for lx in range(ix0, ix1 + 1):
				var on_shell := (lx <= ix0 + 1 or lx >= ix1 - 1 or lz <= iz0 + 1 or lz >= iz1 - 1 or step == 0 or step == 18)
				if not on_shell:
					continue
				var band := (posmod(lx - rx0, 14) < 9)
				var cg: StringName = &"arch_canvas_cream" if band else &"arch_canvas_ochre"
				if step == 18:
					cg = &"arch_azure"
				st.put_g(lx, ry, lz, cg, 1 if (step % 4 == 0) else 0)
	# Scalloped scholarly azure & gold valance along front eaves (y = 33..37)
	for lx in range(rx0, rx1 + 1):
		var drop := 3 if (posmod(lx, 8) < 4) else 5
		for dy in range(1, drop + 1):
			var vg: StringName = &"arch_gold_cloth" if dy == drop else (&"arch_azure" if (posmod(lx, 14) < 5) else &"arch_canvas_cream")
			st.put_g(lx, 38 - dy, rz1, vg, 0)
	# Twin brass roof peak finials & expedition pennons (y = 56..64)
	var ridge_z := (rz0 + rz1) / 2
	for fx: int in [46, 82]:
		st.fill_box_g(Vector3i(fx, 56, ridge_z), Vector3i(fx + 1, 63, ridge_z + 1), &"brass", 1)
		st.put_g(fx, 64, ridge_z, &"gold", 2)
		for dx in range(1, 8):
			var ph := 3 if dx < 4 else (2 if dx < 6 else 1)
			for py in range(63 - ph, 63):
				st.put_g(fx + 1 + dx, py, ridge_z, &"arch_azure" if dx < 4 else &"arch_gold_cloth", 0)

	# 4. ILLUMINATED DRAFTING TABLE WITH VELLUM BLUEPRINTS & SCROLLS (West bay: x = 27..47, z = 44..66)
	# Trestle legs
	st.fill_timber_box(Vector3i(29, 4, 46), Vector3i(31, 14, 48), true, &"doak")
	st.fill_timber_box(Vector3i(43, 4, 46), Vector3i(45, 14, 48), true, &"doak")
	st.fill_timber_box(Vector3i(29, 4, 62), Vector3i(31, 14, 64), true, &"doak")
	st.fill_timber_box(Vector3i(43, 4, 62), Vector3i(45, 14, 64), true, &"doak")
	# Broad tabletop (y = 14..15)
	st.fill_timber_box(Vector3i(27, 14, 44), Vector3i(47, 15, 66), false, &"plank")
	# Spread-out archaeological stratigraphy map / blueprint (matte linen parchment with azure/crimson drawn grid!)
	st.fill_box_g(Vector3i(30, 16, 47), Vector3i(44, 16, 63), &"linen", 0)
	for lx in range(32, 43):
		st.put_g(lx, 16, 51, &"arch_azure", 0)
		st.put_g(lx, 16, 55, &"arch_crimson", 0)
		st.put_g(lx, 16, 59, &"arch_gold_cloth", 0)
	# Rolled scroll tubes & brass surveyor's lamp standing on drafting corner!
	st.fill_box_g(Vector3i(28, 16, 45), Vector3i(29, 17, 52), &"arch_canvas_cream", 0)
	st.put_g(28, 17, 48, &"arch_crimson", 0)
	st.fill_box_g(Vector3i(43, 16, 46), Vector3i(45, 22, 48), &"brass", 1)
	for ly in range(18, 21):
		st.put_g(44, ly, 48, &"arch_lamp", 0)
		st.put_g(45, ly, 47, &"arch_lamp", 0)
		st.put_g(43, ly, 47, &"arch_lamp", 0)
		st.put_g(44, ly, 46, &"arch_lamp", 0)
	st.add_light(Vector3(st.wp(44, 21, 52)), &"LAMP", 2.0, 7.5)

	# 5. NUMBERED CERAMIC SHARD TRAYS BENCH (Center-South bay: x = 48..78, z = 54..68)
	st.fill_timber_box(Vector3i(50, 4, 56), Vector3i(52, 12, 66), true, &"doak")
	st.fill_timber_box(Vector3i(74, 4, 56), Vector3i(76, 12, 66), true, &"doak")
	st.fill_timber_box(Vector3i(48, 12, 55), Vector3i(78, 13, 67), false, &"plank")
	# 3 Partitioned wooden ceramic shard trays with chalk tag labels & colorful ancient shards!
	var tray_xs := [50, 60, 70]
	var shard_mats: Array[StringName] = [&"terracotta", &"mosaic_azure", &"gold"]
	for ti in 3:
		var tx: int = tray_xs[ti]
		st.fill_timber_box(Vector3i(tx, 14, 57), Vector3i(tx + 7, 15, 65), false, &"oak")
		st.fill_box_g(Vector3i(tx + 1, 15, 58), Vector3i(tx + 6, 15, 64), &"linen", 1)
		# Ceramic shards arranged cleanly inside each numbered tray!
		st.fill_box_g(Vector3i(tx + 1, 16, 59), Vector3i(tx + 3, 16, 61), shard_mats[ti], 0)
		st.fill_box_g(Vector3i(tx + 4, 16, 61), Vector3i(tx + 6, 16, 63), shard_mats[ti], 1)
		st.put_g(tx + 2, 16, 63, &"terracotta" if ti != 0 else &"mosaic_ivory", 0)
		# Crisp numbered white specimen tag propped on front rim of tray
		st.fill_box_g(Vector3i(tx + 2, 15, 66), Vector3i(tx + 5, 16, 66), &"whitewash", 0)

	# 6. HERO RESTORED BRONZE & GOLD SOVEREIGN CROWN ON CRIMSON VELVET DISPLAY STAND (Center-East: x = 80..98, z = 44..60)
	var crx := 89
	var crz := 52
	# Stepped dark-oak museum pedestal (y = 4..18)
	st.fill_timber_box(Vector3i(crx - 6, 4, crz - 6), Vector3i(crx + 6, 7, crz + 6), false, &"doak")
	st.fill_timber_box(Vector3i(crx - 4, 8, crz - 4), Vector3i(crx + 4, 16, crz + 4), true, &"doak")
	st.fill_timber_box(Vector3i(crx - 5, 17, crz - 5), Vector3i(crx + 5, 18, crz + 5), false, &"oak")
	# Brass corner bands on pedestal
	st.fill_box_g(Vector3i(crx - 5, 17, crz + 5), Vector3i(crx + 5, 17, crz + 5), &"brass", 1)
	# Crimson velvet cushion atop pedestal (matte non-swaying CLOTH!)
	st.fill_box_g(Vector3i(crx - 4, 19, crz - 4), Vector3i(crx + 4, 21, crz + 4), &"arch_crimson", 2)
	st.fill_box_g(Vector3i(crx - 3, 22, crz - 3), Vector3i(crx + 3, 22, crz + 3), &"arch_crimson", 0)
	# GLEAMING RESTORED ANCIENT BRONZE & GOLD CROWN (bold diadem ring with tall gilded fleurons & cyan Dawn gems!)
	for dz in range(-3, 4):
		for dx in range(-3, 4):
			var on_ring := (absi(dx) == 3 or absi(dz) == 3)
			if not on_ring:
				continue
			st.put_g(crx + dx, 23, crz + dz, &"bronze", 2)
			st.put_g(crx + dx, 24, crz + dz, &"bronze", 0)
			st.put_g(crx + dx, 25, crz + dz, &"gold", 1 if ((dx + dz) % 2 == 0) else 0)
			# Tall sovereign crown fleurons at corners & cardinal midpoints
			var is_spire := (dx == 0 or dz == 0 or (absi(dx) == 3 and absi(dz) == 3))
			if is_spire:
				st.put_g(crx + dx, 26, crz + dz, &"bronze", 1)
				st.put_g(crx + dx, 27, crz + dz, &"gold", 2)
				if dx == 0 and dz == 3:
					st.put_g(crx + dx, 26, crz + dz, &"rune_cyan", 1)  # Glowing First Dawn jewel at front apex!
					st.put_g(crx + dx, 28, crz + dz, &"gold", 2)
				elif dx == 0 or dz == 0:
					st.put_g(crx + dx, 28, crz + dz, &"gold", 1)
	# Brass museum lamp flanking the crown display (elevated so bronze crown relief stays crisp & unclipped!)
	st.fill_box_g(Vector3i(crx + 7, 4, crz - 3), Vector3i(crx + 8, 27, crz - 2), &"brass", 0)
	st.fill_box_g(Vector3i(crx + 6, 27, crz - 4), Vector3i(crx + 9, 31, crz - 1), &"brass", 1)
	for ly in range(28, 31):
		st.put_g(crx + 7, ly, crz - 1, &"arch_lamp", 0)
		st.put_g(crx + 8, ly, crz - 1, &"arch_lamp", 0)
		st.put_g(crx + 6, ly, crz - 3, &"arch_lamp", 0)
		st.put_g(crx + 9, ly, crz - 3, &"arch_lamp", 0)
	st.add_light(Vector3(st.wp(crx + 2, 30, crz + 4)), &"LAMP", 1.35, 7.5)

	# 7. CARTOGRAPHY CHESTS & CODEX BOOKSHELF (Rear Studio Wall, z = 22..34)
	# Tall scholar's codex bookshelf (center rear, x = 52..76, z = 21..27, y = 4..28)
	st.fill_timber_box(Vector3i(52, 4, 21), Vector3i(76, 28, 27), true, &"doak")
	for sy: int in [8, 15, 22]:
		st.fill_timber_box(Vector3i(53, sy, 22), Vector3i(75, sy, 27), false, &"oak")
		for bx in range(54, 75, 2):
			var bh := 4 + (bx % 2)
			for by in range(sy + 1, sy + bh):
				st.put_g(bx, by, 26, &"book_binding", (bx + sy) % 4)
				st.put_g(bx + 1, by, 26, &"book_binding", (bx + sy + 1) % 4)
	# Twin brass-bound Cartography Chests packed with rolled maps (flanking the rear bookshelf!)
	for chest_x: int in [30, 82]:
		st.fill_timber_box(Vector3i(chest_x, 4, 24), Vector3i(chest_x + 16, 12, 34), false, &"doak")
		# Brass chest straps
		for sx: int in [chest_x + 3, chest_x + 13]:
			st.fill_box_g(Vector3i(sx, 4, 34), Vector3i(sx + 1, 12, 34), &"brass", 1)
			st.fill_box_g(Vector3i(sx, 12, 24), Vector3i(sx + 1, 12, 34), &"brass", 1)
		# Protruding rolled cartography scrolls resting cleanly atop the open chest lid
		for rx in range(chest_x + 2, chest_x + 15, 3):
			st.fill_box_g(Vector3i(rx, 13, 26), Vector3i(rx + 1, 14, 33), &"linen", 0)
			st.put_g(rx, 14, 29, &"arch_crimson", 0)

	# 8. VANISHED-HOUSE HERALDIC EXPEDITION BANNER POST AT SOUTH-WEST ENTRANCE (wired to HeraldryGenerator!)
	var d_arms: Dictionary = st.plan.get("dynasty_arms", {})
	if d_arms.is_empty():
		d_arms = HeraldryGenerator.generate_arms(seed_v, 9401, "imperial", {
			"division": "chevron",
			"field_primary": "azure",
			"field_secondary": "or",
			"charge": "crown",
			"charge_tincture": "gules",
		})
	_build_dynasty_banner_post(st, 16, 68, d_arms)

	# Warm entrance camp lantern post at South-East corner
	_build_tripod_lantern(st, 112, 0, 74, 18)

	st.anchors[&"drafting_table"] = st.wp(37, 16, 55)
	st.anchors[&"shard_trays"] = st.wp(63, 16, 61)
	st.anchors[&"bronze_crown_stand"] = st.wp(crx, 24, crz)
	st.anchors[&"cartography_chests"] = st.wp(38, 12, 29)
	st.door_world_pos = st.wp(64, 0, 102)
	st.door_facing = Vector3i(0, 0, 1)
	st.walk_start_world = st.wp(64, 0, 104)
	st.walk_target_world = st.wp(64, 4, 68)
	st.walk_waypoints_world = [st.wp(64, 0, 104), st.wp(64, 4, 78), st.wp(64, 4, 68)]
	st.interactables.append({"id": &"restoration_bench", "command_op": &"arch_restore_artifact", "world_pos": st.wp(63, 16, 61), "stand_pos": st.wp(63, 4, 70)})


static func _build_dynasty_banner_post(st: _ArchBuildState, cx: int, cz: int, arms: Dictionary) -> void:
	# Grounded stone socket + oak standard pole + horizontal iron crossbar + matte non-swaying Heraldry banner!
	st.fill_box_g(Vector3i(cx - 2, 0, cz - 2), Vector3i(cx + 2, 3, cz + 2), &"ruin_stone", 1)
	st.fill_timber_box(Vector3i(cx, 4, cz), Vector3i(cx + 1, 38, cz + 1), true, &"doak")
	st.fill_box_g(Vector3i(cx, 39, cz), Vector3i(cx + 1, 41, cz + 1), &"gold", 1)
	# Crossbar at y = 34 projecting symmetrically in X (cx - 5 .. cx + 6, z = cz + 1..2)
	st.fill_box_g(Vector3i(cx - 5, 34, cz + 1), Vector3i(cx + 6, 35, cz + 2), &"iron", 0)
	st.put_g(cx - 6, 34, cz + 2, &"gold", 1)
	st.put_g(cx + 7, 34, cz + 2, &"gold", 1)

	var div := String(arms.get("division", "plain")).to_lower()
	var f1 := String(arms.get("field_primary", "azure")).to_lower()
	var f2 := String(arms.get("field_secondary", f1)).to_lower()
	var ch := String(arms.get("charge", "crown")).to_lower()
	var ct := String(arms.get("charge_tincture", "or")).to_lower()
	var g1: StringName = TINCTURE_TO_CLOTH.get(f1, &"arch_azure")
	var g2: StringName = TINCTURE_TO_CLOTH.get(f2, &"arch_gold_cloth")
	var gc: StringName = TINCTURE_TO_CLOTH.get(ct, &"arch_gold_cloth")

	# 11x16 Hanging Heraldic Cloth Banner (6-connected downwards from crossbar y = 34 -> y = 18!)
	for dy in range(16):
		var wy := 33 - dy
		for dx in range(-5, 6):
			# Swallowtail notch at bottom 4 rows
			if dy >= 12 and absi(dx) <= (dy - 12):
				continue
			var nx := (dx * 1000) / 5
			var ny := (dy * 1000) / 15
			var slot := HeraldryGenerator._division_slot_at(div, nx, ny)
			var fg: StringName = g1 if slot == 0 else g2
			if dy == 15 or absi(dx) == 5:
				fg = &"arch_gold_cloth"
			st.put_g(cx + dx, wy, cz + 2, fg, 0)
			if dy >= 2 and dy <= 10 and absi(dx) <= 3:
				var gx := ((dx + 3) * 24) / 7
				var gy := ((dy - 2) * 24) / 9
				if HeraldryGenerator.sample_charge_glyph(ch, gx, gy) > 0:
					st.put_g(cx + dx, wy, cz + 3, gc, 1)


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

class _ArchBuildState:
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
		walk_start_world = o + Vector3i(12, 0, ls.z - 8)
		walk_target_world = o + Vector3i(ls.x - 12, 0, ls.z - 8)

	func wp(lx: int, ly: int, lz: int) -> Vector3i:
		return origin + Vector3i(lx, ly, lz)

	func in_lot(p: Vector3i) -> bool:
		return p.x >= origin.x and p.x < origin.x + lot.x \
			and p.z >= origin.z and p.z < origin.z + lot.z \
			and p.y >= origin.y - GROUND_PAD_DEPTH and p.y < origin.y + lot.y

	func get_local(lx: int, ly: int, lz: int) -> int:
		var p := wp(lx, ly, lz)
		if not in_lot(p):
			return 0
		var sz := vol.get_size()
		if p.x < 0 or p.y < 0 or p.z < 0 or p.x >= sz.x or p.y >= sz.y or p.z >= sz.z:
			return 0
		return vol.get_voxel(p.x, p.y, p.z)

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

	func fill_ground_pad(surface_group := &"grass") -> void:
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"grass"
		var sub_g: StringName = &"dirt" if pal.groups.has(&"dirt") else &"dstone"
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

	func paint_cobble_rect(x0: int, z0: int, x1: int, z1: int) -> void:
		for lz in range(mini(z0, z1), maxi(z0, z1) + 1):
			for lx in range(mini(x0, x1), maxi(x0, x1) + 1):
				var p := wp(lx, -1, lz)
				var is_seam := (posmod(lx, 8) == 0 or posmod(lz, 8) == 0)
				if is_seam and pal.groups.has(&"mortar"):
					put_w(p, pal.groups[&"mortar"][0])
				else:
					put_w(p, pal.pick(&"cobble", p.x / 2, 1, p.z / 2))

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
		res["hash"] = ArchaeologyVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
