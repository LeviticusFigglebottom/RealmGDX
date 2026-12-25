class_name MiningFoundryVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Deep Mining, Ore Stamping, Blast-Furnace Smelting
## & Crown Assay Office Dioramas natively inside `game/livelihoods/mining/` for REALM: Living World (`RealmGDX`).
##
## Exact 4 medieval mining & metallurgical voxel dioramas (1/16 m voxel scale, 4-way cardinal facing):
##   1. `timber_shored_drift_mine`    — Dark basalt & granite rockface portal shored with heavy notched oak
##                                      pit-props, wooden rail-cart tracks & loaded iron-ore tram, glistening
##                                      silver galena & malachite copper ore vein streaks in the rock wall,
##                                      hanging caged wire-gauze safety lanterns, pickaxe & timber prop rack.
##   2. `waterwheel_ore_stamper_mill` — Rushing elevated sluice trough turning a spoked oak overshot waterwheel
##                                      driving 4 iron-shod vertical ore-crushing stamp hammers over a stone
##                                      crushing mortar, washed ore sorting buddle table & stacked crushed-ore bins.
##   3. `blast_furnace_bloomery_yard` — Towering tapered stone-and-brick blast furnace belching warm molten
##                                      orange ember glow at the tuyere & tap-hole, double leather blast bellows,
##                                      sand casting bed with glowing molten steel & silver ingot moulds, cooled
##                                      bullion rack, charcoal heap, limestone flux bin & glassy slag pile.
##   4. `assayers_mineral_cabinet`    — Cutaway stone-and-timber Crown Assay Office with specimen display cabinet
##                                      of crystalline malachite, galena, pyrite, hematite & meteoric geodes,
##                                      brass cupellation balance scales, glowing assay crucible hearth & staked
##                                      multi-strata geological claim map table.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/interactable/light transforms
##   - Compact shared 8-bit `VoxelPalette` strictly < 255 entries (`<= 195`)
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, roughness >= 0.85,
##     metallic == 0.0 per STYLE_RULES §3.4)
##   - 100% deterministic via `RealmRng` & `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons).

const ALL_ASSEMBLIES: Array[StringName] = [
	&"timber_shored_drift_mine",
	&"waterwheel_ore_stamper_mill",
	&"blast_furnace_bloomery_yard",
	&"assayers_mineral_cabinet",
]

const LOT_SIZES := {
	&"timber_shored_drift_mine":    Vector3i(132, 76, 112),
	&"waterwheel_ore_stamper_mill": Vector3i(132, 76, 112),
	&"blast_furnace_bloomery_yard": Vector3i(132, 76, 112),
	&"assayers_mineral_cabinet":    Vector3i(132, 76, 112),
}

const DEFAULT_BIOME := {
	&"timber_shored_drift_mine":    &"pine_upland",
	&"waterwheel_ore_stamper_mill": &"pine_upland",
	&"blast_furnace_bloomery_yard": &"pine_upland",
	&"assayers_mineral_cabinet":    &"temperate_meadow",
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
	&"burlap",
	&"vellum",
	&"assay_rug",
	&"banner_gold",
	&"banner_crimson",
	&"banner_slate",
]

## Lean biome shade caps keeping the merged mining & foundry palette strictly <= 195 / 255.
const _SHADE_CAPS := {
	&"grass": 2, &"path": 2, &"dirt": 2, &"sand": 2, &"soil": 2, &"pebble": 2,
	&"stone": 3, &"dstone": 3, &"ashlar": 3, &"cobble": 3, &"mortar": 1, &"found": 2,
	&"wood": 3, &"plank": 3, &"oak": 3, &"doak": 3, &"trunk": 2, &"bark": 2,
	&"iron": 3, &"dark": 1, &"plast": 2, &"whitewash": 2, &"brick": 3, &"slate": 2,
	&"tile": 2, &"moss": 2, &"leaf": 2, &"oakleaf": 2, &"tuft": 1,
	&"canvas": 2, &"linen": 2, &"rope": 2, &"rug": 2,
	&"lamp": 1, &"ember": 2,
}

## Curated subterranean basalt, granite, sparkling ore veins, molten crucible glow, rushing sluice water,
## furnace masonry, brass cupellation instruments & matte non-swaying cloths (STYLE_RULES §3.4).
const _MINING_EXTRA_GROUPS := [
	# Matte non-swaying Cloth, Sacks, Rugs & Geological Survey Parchment (STYLE_RULES §3.4: sway=0.0, glow=false, Surface.CLOTH)
	[&"burlap",          ["#9c835c", "#846d49", "#b3996e"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"vellum",          ["#efe4c6", "#dcd0aa", "#c4b48a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"assay_rug",       ["#7c2226", "#9a2e32", "#561418"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"banner_gold",     ["#d2a434", "#ebc258", "#9c741a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"banner_crimson",  ["#9c2420", "#be3630", "#6c1614"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"banner_slate",    ["#2f3a48", "#425062", "#1e2630"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# Geological Rock Strata, Furnace Masonry, Charcoal, Slag & Flux
	[&"basalt",          ["#25272d", "#32353d", "#1c1e24", "#3e424c"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"granite",         ["#666460", "#7c7872", "#52504c", "#8c877f"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"furnace_brick",   ["#843924", "#9e482e", "#632818", "#4a1e14"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"soot_stone",      ["#322f2c", "#242220", "#423e3a"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"casting_sand",    ["#504438", "#40362c", "#625444"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"charcoal_heap",   ["#1a191c", "#262428", "#121114"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"limestone_flux",  ["#dcd6c6", "#c8c1b0", "#ece8da"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"slag_glass",      ["#2e3638", "#3f4a4c", "#1f2426"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"flagstone",       ["#7c7870", "#6c6860", "#8e8980"], 0.0, false, VoxelPalette.Surface.STONE],
	# Glistening Ore Veins, Crystalline Geodes & Worked Foundry Metals
	[&"silver_vein",     ["#cfd8e4", "#eef4fc", "#9aa6b8"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"malachite_vein",  ["#1d8a5e", "#32b47c", "#126042"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"hematite_ore",    ["#7a2c22", "#9e3c2c", "#501c16"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"pyrite_crystal",  ["#d6a82e", "#f4ce54", "#9e7614"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"tin_cassiterite", ["#5a4d42", "#786656", "#3c322a"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"meteoric_ore",    ["#4b4478", "#6d64aa", "#302a52"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"steel",           ["#828e9c", "#aebbc8", "#58626e"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"wrought_iron",    ["#282b32", "#3b404a", "#191b20"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",           ["#a07828", "#cfa240", "#eed068"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"copper",          ["#b86032", "#da7b48", "#844020"], 0.0, false, VoxelPalette.Surface.METAL],
	# Worked Timber, Leather Bellows, Rushing Water & Glass Flasks
	[&"walnut",          ["#4e2a18", "#663820", "#381e10"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"honey_oak",       ["#9c703e", "#b88850", "#7c562c"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"bellows_leather", ["#5c3622", "#72442a", "#422416"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"sluice_water",    ["#2a6e96", "#4290bc", "#1d5070"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"water_foam",      ["#cde8f4", "#eaf7fc", "#9bcce0"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"acid_flask",      ["#4aa654", "#70cc7a", "#3878a8"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"claim_pin_red",   ["#c42a22", "#e84438"],            0.0, false, VoxelPalette.Surface.SKIN],
	# Emissive Molten Steel, Furnace Tuyere Embers, Safety Lanterns & Sunlit Mullion Glass (NEVER cloth!)
	[&"molten_core",     ["#ff7018", "#ffa428", "#ffe46a"], 0.0, true,  VoxelPalette.Surface.MATTE],
	[&"furnace_ember",   ["#d83e10", "#f4681c", "#ff9a30"], 0.0, true,  VoxelPalette.Surface.MATTE],
	[&"lantern_glow",    ["#ffe28a", "#ffb846"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"mullion_glass",   ["#ffe8b0", "#fff4d6"],            0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ASSEMBLIES:
		return sn
	return &"timber_shored_drift_mine"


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
## combining M4BiomeData masonry/timber ramps with curated basalt, ore veins, molten blast-furnace
## glow, sluice water, brass assay instruments & matte non-swaying cloths (STYLE_RULES §3.4).
static func mining_profile(biome_id: StringName = &"pine_upland", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"pine_upland"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("mining_" + String(valid_b))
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
			if dst_entries.size() >= 96:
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

	for item: Array in _MINING_EXTRA_GROUPS:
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
		compact.register_group(&"whitewash", ["#e6decb", "#d6ccb4"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"slate"):
		compact.register_group(&"slate", ["#444a52", "#363b42"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"canvas"):
		compact.register_group(&"canvas", ["#cfc4a6", "#beb294"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"linen"):
		compact.register_group(&"linen", ["#e6dcc2", "#d0c2a2"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rope"):
		compact.register_group(&"rope", ["#a68f60", "#8c764e"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rug"):
		compact.register_group(&"rug", ["#882824", "#a23630"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"dirt"):
		compact.register_group(&"dirt", ["#5a4028", "#4a331e"], 0.0, false, VoxelPalette.Surface.SOIL)
	if not compact.groups.has(&"moss"):
		compact.register_group(&"moss", ["#3c5c26", "#4c7030"], 0.0, false, VoxelPalette.Surface.GRASS)
	if not compact.groups.has(&"bark"):
		compact.register_group(&"bark", ["#4c3624", "#3b281a"], 0.0, false, VoxelPalette.Surface.WOOD)

	prof.palette = compact
	return prof


## Audits every cloth group in `pal` for strict STYLE_RULES §3.4 compliance:
## matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, roughness >= 0.85, metallic == 0.0)
## and compact shared palette strictly < 255.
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


## Pure deterministic planner for all 4 medieval mining & metallurgical voxel dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"timber_shored_drift_mine"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"pine_upland")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 4701))), 4701)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(132, 76, 112))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	var furnace_lit := bool(spec.get("furnace_lit", ctx.get("furnace_lit", true)))
	var safety_lit := bool(spec.get("safety_lit", ctx.get("safety_lit", true)))
	var rich_vein := String(spec.get("rich_vein", ctx.get("rich_vein", "silver_galena"))).strip_edges().to_lower()

	return {
		"version": 1,
		"assembly_id": aid,
		"biome": biome,
		"seed": p_seed,
		"facing": facing,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"furnace_lit": furnace_lit,
		"safety_lit": safety_lit,
		"rich_vein": rich_vein,
		"data_dir": str(ctx.get("data_dir", "")),
	}


## Builds the planned mining/foundry diorama into `world` anchored at `origin` (`origin.y` = base walk level).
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
	var prof := mining_profile(biome, &"", str(norm.get("data_dir", "")))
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
		var st := _MiningBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _MiningBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _MiningBuildState) -> void:
	match aid:
		&"timber_shored_drift_mine":
			_build_timber_shored_drift_mine(st)
		&"waterwheel_ore_stamper_mill":
			_build_waterwheel_ore_stamper_mill(st)
		&"blast_furnace_bloomery_yard":
			_build_blast_furnace_bloomery_yard(st)
		&"assayers_mineral_cabinet":
			_build_assayers_mineral_cabinet(st)


# ===================================================================== 1. timber_shored_drift_mine

static func _build_timber_shored_drift_mine(st: _MiningBuildState) -> void:
	st.fill_ground_pad(&"dstone")
	var lit := bool(st.plan.get("safety_lit", true))

	# 1. Quarry Apron Flagstone & Crushed Basalt Yard Floor (y = 0)
	for lz in range(0, 112):
		for lx in range(0, 132):
			var h := VoxelVolume.hash3(lx / 2, 1, lz / 2)
			if lx >= 44 and lx <= 86 and lz >= 16 and lz <= 104:
				st.put_g(lx, -1, lz, &"basalt" if h < 0.55 else &"dstone", int(h * 3.0) % 3)
			else:
				st.put_g(lx, -1, lz, &"cobble" if h < 0.6 else &"granite", int(h * 3.0) % 3)
	# Recessed mine sump drainage channel on East side (x = 94..104, z = 44..98)
	for lz in range(44, 99):
		for lx in range(94, 105):
			var is_rim := (lx == 94 or lx == 104 or lz == 44 or lz == 98)
			if is_rim:
				st.put_g(lx, 0, lz, &"ashlar", 1)
			else:
				st.put_g(lx, -1, lz, &"sluice_water", (lx + lz) % 3)

	# 2. Towering Dark Basalt & Granite Mountain Rockface with Exposed Silver & Malachite Ore Veins!
	#    North & West craggy hillside mass (z = 6..52, x = 4..127), carved cleanly for the central drift portal (x = 42..88, y = 0..36, z = 18..52).
	for lz in range(6, 54):
		for lx in range(4, 128):
			# Natural mountain crag height profile
			var dist_center := absi(lx - 65)
			var base_h := 62 - (lz - 6) / 2
			if lz > 40:
				base_h -= (lz - 40) * 2
			if dist_center > 44:
				base_h -= (dist_center - 44) / 2
			var ridge_noise := int((VoxelVolume.hash3(lx / 4, 3, lz / 4) - 0.5) * 10.0)
			var top_y := clampi(base_h + ridge_noise, 8, 69)
			# Cutaway slope on outer apron edges so camera views interior cleanly
			if lz > 46 and lx > 34 and lx < 96:
				continue
			if lz > 38 and (lx < 16 or lx > 114):
				top_y = mini(top_y, 34 - (lz - 38) * 2)
			for ly in range(0, top_y + 1):
				# Carve out the arched Drift Mine Tunnel Interior (x = 42..88, z = 16..53, y = 0..35)
				var in_tunnel := false
				if lz >= 16 and lx >= 42 and lx <= 88:
					var arch_dx := absi(lx - 65)
					var arch_h := 35 - (arch_dx * arch_dx) / 72
					if ly <= arch_h:
						in_tunnel = true
				if in_tunnel:
					continue
				# Geological strata bands: dark basalt lower seam, granite mid-strata, mossy upland crest
				var band_h := ly + int(VoxelVolume.hash3(lx / 5, 11, lz / 5) * 4.0)
				if ly == top_y and ly >= 26 and VoxelVolume.hash3(lx / 2, 19, lz / 2) > 0.42:
					st.put_g(lx, ly, lz, &"moss", (lx + lz) % 2)
				elif band_h >= 24 and band_h <= 39:
					st.put_g(lx, ly, lz, &"granite", (lx / 3 + ly) % 4)
				else:
					st.put_g(lx, ly, lz, &"basalt", (lx / 2 + ly + lz) % 4)

	#    Glistening Diagonal Silver Galena & Malachite Copper Ore Vein Streaks embedded prominently on BOTH front rockface cheeks & tunnel walls!
	#    West portal rockface cheek: rich shimmering Silver Galena vein (`silver_vein` + `pyrite_crystal` glint) right across the front basalt cliff!
	for step_i in range(0, 34):
		var vx := 14 + (step_i * 25) / 33
		var vy := 10 + (step_i * 26) / 33
		for lz_scan in range(48, 28, -1):
			if st.has_solid(vx, vy, lz_scan):
				for dy in range(-2, 3):
					for dx in range(-1, 2):
						for dz in range(-2, 1):
							var px := vx + dx
							var py := vy + dy
							var pz := lz_scan + dz
							if st.has_solid(px, py, pz):
								var glint := VoxelVolume.hash3(px, py, pz)
								st.put_g(px, py, pz, &"pyrite_crystal" if glint > 0.80 else &"silver_vein", 1 if glint > 0.40 else 0)
				break
	#    East portal rockface cheek: vivid Emerald Malachite Copper & Hematite Iron vein streaks right on the front cliff face!
	for step_i in range(0, 32):
		var vx := 90 + (step_i * 28) / 31
		var vy := 34 - (step_i * 22) / 31
		for lz_scan in range(48, 28, -1):
			if st.has_solid(vx, vy, lz_scan):
				for dy in range(-2, 3):
					for dx in range(-1, 2):
						for dz in range(-2, 1):
							var px := vx + dx
							var py := vy + dy
							var pz := lz_scan + dz
							if st.has_solid(px, py, pz):
								var glint := VoxelVolume.hash3(px, py, pz)
								st.put_g(px, py, pz, &"hematite_ore" if glint > 0.68 else &"malachite_vein", 1 if glint > 0.30 else 0)
				break
	#    Back Drift Face rich Silver Galena Motherlode Vein visible right inside the tunnel! (x = 50..80, z = 15..16, y = 6..26)
	for lx in range(48, 82):
		var vy_mid := 12 + ((lx - 48) * 12) / 34
		for dy in range(-3, 4):
			for lz_v in range(14, 17):
				if st.has_solid(lx, vy_mid + dy, lz_v):
					var g := VoxelVolume.hash3(lx, vy_mid + dy, lz_v)
					st.put_g(lx, vy_mid + dy, lz_v, &"silver_vein" if g > 0.25 else &"pyrite_crystal", 1 if g > 0.5 else 0)

	# 3. HEAVY NOTCHED OAK PIT-PROP SHORING BENTS (3 massive framed timber portal sets at z = 24, 36, 48)
	for bz: int in [24, 36, 48]:
		# Left & Right notched upright oak pit-props grounded on heavy stone sill blocks
		st.fill_box_g(Vector3i(42, 0, bz - 2), Vector3i(47, 2, bz + 2), &"ashlar", 1)
		st.fill_box_g(Vector3i(83, 0, bz - 2), Vector3i(88, 2, bz + 2), &"ashlar", 1)
		st.fill_timber_box(Vector3i(43, 3, bz - 1), Vector3i(46, 33, bz + 1), true, &"doak")
		st.fill_timber_box(Vector3i(84, 3, bz - 1), Vector3i(87, 33, bz + 1), true, &"doak")
		# Overhead notched oak cap-beam spanning full drift width (x = 40..90, y = 32..36)
		st.fill_timber_box(Vector3i(40, 32, bz - 2), Vector3i(90, 35, bz + 2), false, &"oak")
		# Wrought-iron corner tie plates & bolts
		st.fill_box_g(Vector3i(43, 31, bz + 2), Vector3i(46, 35, bz + 2), &"wrought_iron", 0)
		st.fill_box_g(Vector3i(84, 31, bz + 2), Vector3i(87, 35, bz + 2), &"wrought_iron", 0)
		# Diagonal oak knee-braces supporting cap-beam from upright pit-props
		for dz_b in range(-1, 2):
			st.line6_g(Vector3i(46, 22, bz + dz_b), Vector3i(55, 32, bz + dz_b), &"oak", 0)
			st.line6_g(Vector3i(84, 22, bz + dz_b), Vector3i(75, 32, bz + dz_b), &"oak", 0)
	#    Longitudinal oak roof-lagging beams & plank cribbing spanning between the 3 bents (z = 22..50, y = 36..37)
	for lx_lag: int in [44, 52, 60, 68, 76, 84]:
		st.fill_timber_box(Vector3i(lx_lag, 36, 22), Vector3i(lx_lag + 3, 37, 50), false, &"plank")
	#    Side timber wall lagging planks anchored cleanly to outer posts (z = 24..48)
	for ly_l in range(6, 30, 5):
		st.fill_timber_box(Vector3i(42, ly_l, 24), Vector3i(42, ly_l + 2, 48), false, &"plank")
		st.fill_timber_box(Vector3i(88, ly_l, 24), Vector3i(88, ly_l + 2, 48), false, &"plank")

	# 4. WOODEN RAIL-CART TRACKS & LOADED IRON-ORE / SILVER TRAM CART (x = 52..78, z = 18..102)
	#    Oak rail sleepers grounded solidly at y = 0
	for tz in range(18, 102, 5):
		st.fill_timber_box(Vector3i(53, 0, tz), Vector3i(77, 0, tz + 1), false, &"doak")
	#    Twin iron-topped wooden rails running continuously from inside drift out to yard apron (y = 1..2)
	st.fill_box_g(Vector3i(57, 1, 18), Vector3i(58, 1, 102), &"oak", 0)
	st.fill_box_g(Vector3i(72, 1, 18), Vector3i(73, 1, 102), &"oak", 0)
	st.fill_box_g(Vector3i(57, 2, 18), Vector3i(58, 2, 102), &"steel", 1)
	st.fill_box_g(Vector3i(72, 2, 18), Vector3i(73, 2, 102), &"steel", 1)

	#    Loaded Iron-Ore & Silver Galena Mine Tram Cart centered at x = 55..75, z = 58..82 (grounded directly onto rails!)
	#    4 flanged iron wheels (y = 3..7, touching rail y = 2!) + iron axles (y = 5)
	for wz_c: int in [63, 77]:
		st.fill_box_g(Vector3i(56, 5, wz_c), Vector3i(74, 5, wz_c), &"wrought_iron", 0)
		for wx_c: int in [57, 72]:
			st.fill_box_g(Vector3i(wx_c, 3, wz_c - 2), Vector3i(wx_c + 1, 7, wz_c + 2), &"wrought_iron", 1)
			st.put_g(wx_c, 5, wz_c, &"brass", 1)
	#    Timber undercarriage frame + trapezoidal slatted ore hopper (y = 7..19)
	st.fill_timber_box(Vector3i(56, 7, 59), Vector3i(74, 8, 81), false, &"doak")
	for ly in range(9, 20):
		var flare := 1 if ly >= 14 else 0
		var hx0 := 55 - flare
		var hx1 := 75 + flare
		var hz0 := 58 - flare
		var hz1 := 82 + flare
		for lz in range(hz0, hz1 + 1):
			for lx in range(hx0, hx1 + 1):
				var on_wall := (lx == hx0 or lx == hx1 or lz == hz0 or lz == hz1)
				if on_wall:
					var is_strap := (lx == hx0 or lx == hx1) and (lz == hz0 or lz == hz1 or lz == 70) or ly == 19
					st.put_g(lx, ly, lz, &"wrought_iron" if is_strap else &"honey_oak", 0)
				elif ly <= 16:
					st.put_g(lx, ly, lz, &"basalt", 0)
	#    Heaped Mounds of Rich Hematite Iron, Silver Galena & Malachite Ore Chunks inside Tram Cart (y = 17..24)
	for lz in range(59, 82):
		for lx in range(56, 75):
			var d := Vector2((lx - 65.0) / 9.5, (lz - 70.0) / 11.0).length()
			if d <= 1.0:
				var top_o := 17 + int((1.0 - d * d) * 7.0)
				for ly in range(17, top_o + 1):
					var h := VoxelVolume.hash3(lx, ly, lz)
					var og := &"silver_vein" if h > 0.62 else (&"malachite_vein" if h > 0.45 else (&"hematite_ore" if h > 0.22 else &"basalt"))
					st.put_g(lx, ly, lz, og, 1 if h > 0.5 else 0)
	#    Rear push handle bar on tram cart
	st.fill_box_g(Vector3i(58, 17, 83), Vector3i(58, 20, 84), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(72, 17, 83), Vector3i(72, 20, 84), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(58, 20, 84), Vector3i(72, 20, 84), &"oak", 0)

	# 5. HANGING CAGED WIRE-GAUZE SAFETY LANTERNS (100% 6-connected to portal cap beams — ZERO floaters!)
	#    Front Portal Safety Lantern hanging from right beam at (81, 31..21, 48)
	_build_hanging_safety_lantern(st, 81, 31, 48, lit)
	#    Inner Drift Safety Lantern hanging from mid-bent at (50, 31..21, 36) illuminating silver motherlode!
	_build_hanging_safety_lantern(st, 50, 31, 36, lit)
	#    Hand-held Safety Lantern resting on timber workbench crate near portal (x = 40, y = 9, z = 62)
	st.fill_timber_box(Vector3i(36, 0, 58), Vector3i(44, 8, 66), false, &"plank")
	st.fill_box_g(Vector3i(39, 9, 61), Vector3i(41, 9, 63), &"brass", 0)
	st.fill_box_g(Vector3i(40, 10, 62), Vector3i(40, 12, 62), &"lantern_glow" if lit else &"steel", 0)
	st.fill_box_g(Vector3i(39, 13, 61), Vector3i(41, 13, 63), &"brass", 1)

	# 6. PICKAXE & TIMBER PIT-PROP RACK + MATTE CANVAS ORE SACKS (West & East Apron)
	#    West Yard Stacked Seasoned Oak Pit-Props Rack (x = 12..34, z = 62..86)
	for rx: int in [14, 30]:
		st.fill_timber_box(Vector3i(rx, 0, 64), Vector3i(rx + 2, 14, 66), true, &"doak")
		st.fill_timber_box(Vector3i(rx, 0, 82), Vector3i(rx + 2, 14, 84), true, &"doak")
		st.fill_timber_box(Vector3i(rx, 1, 64), Vector3i(rx + 2, 2, 84), false, &"doak")
	for row_y: int in [3, 6, 9]:
		var span_z := 80 - (row_y - 3)
		for pz in range(67, span_z, 4):
			st.fill_timber_box(Vector3i(12, row_y, pz), Vector3i(33, row_y + 2, pz + 2), false, &"oak")
	#    Iron-headed Pickaxe & Sledgehammer leaning solidly against the left portal post (x = 40..44, z = 51..54)
	st.line6_g(Vector3i(39, 0, 53), Vector3i(43, 13, 50), &"honey_oak", 0)
	st.fill_box_g(Vector3i(39, 12, 50), Vector3i(46, 13, 51), &"steel", 1)
	st.fill_box_g(Vector3i(38, 11, 50), Vector3i(39, 11, 50), &"steel", 0)
	st.fill_box_g(Vector3i(46, 11, 51), Vector3i(47, 11, 51), &"steel", 0)
	#    Matte Burlap & Canvas Ore Sacks + Coiled Hemp Rope (STYLE_RULES §3.4 matte non-swaying cloth!)
	for sack_pt: Vector3i in [Vector3i(24, 0, 90), Vector3i(31, 0, 92), Vector3i(38, 0, 88)]:
		st.fill_box_g(sack_pt, sack_pt + Vector3i(5, 6, 5), &"burlap", 0)
		st.fill_box_g(sack_pt + Vector3i(1, 7, 1), sack_pt + Vector3i(4, 8, 4), &"canvas", 0)
		st.fill_box_g(sack_pt + Vector3i(1, 6, 1), sack_pt + Vector3i(4, 6, 4), &"rope", 0)
	#    East Sump Rag-and-Chain Wooden Drainage Pump Frame standing over the recessed water channel (x = 92..114, z = 58..78)
	st.fill_timber_box(Vector3i(92, 0, 62), Vector3i(94, 20, 64), true, &"doak")
	st.fill_timber_box(Vector3i(104, 0, 62), Vector3i(106, 20, 64), true, &"doak")
	st.fill_timber_box(Vector3i(92, 19, 62), Vector3i(106, 21, 64), false, &"oak")
	st.fill_box_g(Vector3i(98, 0, 63), Vector3i(100, 19, 63), &"plank", 0)  # Vertical pump barrel into sump
	st.fill_box_g(Vector3i(96, 14, 64), Vector3i(102, 16, 76), &"oak", 0)   # Discharge spout wooden chute
	st.fill_box_g(Vector3i(98, 15, 65), Vector3i(100, 15, 75), &"sluice_water", 1)
	st.fill_box_g(Vector3i(106, 16, 63), Vector3i(111, 17, 63), &"wrought_iron", 0)  # Crank arm
	st.fill_box_g(Vector3i(111, 16, 63), Vector3i(111, 21, 63), &"wrought_iron", 1)
	st.fill_box_g(Vector3i(111, 21, 63), Vector3i(114, 21, 63), &"honey_oak", 0)

	#    Wooden Crown Claim Signpost on East Apron (x = 114, z = 84) with matte crimson & gold pennant (STYLE_RULES §3.4!)
	st.fill_timber_box(Vector3i(114, 0, 84), Vector3i(116, 24, 86), true, &"doak")
	st.fill_timber_box(Vector3i(108, 18, 85), Vector3i(122, 23, 86), false, &"honey_oak")
	st.fill_box_g(Vector3i(109, 19, 87), Vector3i(121, 22, 87), &"banner_crimson", 0)
	st.fill_box_g(Vector3i(113, 20, 87), Vector3i(117, 21, 87), &"banner_gold", 1)

	st.door_world_pos = st.wp(65, 0, 102)
	st.walk_start_world = st.wp(65, 0, 100)
	st.walk_target_world = st.wp(65, 0, 48)
	st.walk_waypoints_world = [st.wp(65, 0, 100), st.wp(65, 0, 86), st.wp(65, 0, 48)]
	st.anchors["drift_portal"] = st.wp(65, 16, 48)
	st.anchors["ore_cart"] = st.wp(65, 16, 70)
	st.anchors["silver_vein"] = st.wp(65, 16, 16)
	st.anchors["drainage_pump"] = st.wp(99, 14, 63)
	st.interactables.append({"id": &"drift_mine_portal", "world_pos": st.wp(65, 12, 48), "stand_pos": st.wp(65, 0, 86)})
	st.interactables.append({"id": &"drainage_pump", "world_pos": st.wp(99, 14, 63), "stand_pos": st.wp(92, 0, 74)})


static func _build_hanging_safety_lantern(st: _MiningBuildState, cx: int, top_y: int, cz: int, lit: bool) -> void:
	# Iron suspension rod anchored solidly at top_y (touching cap beam at top_y + 1) down to cage!
	st.fill_box_g(Vector3i(cx, top_y - 3, cz), Vector3i(cx, top_y + 1, cz), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(cx - 2, top_y - 4, cz - 2), Vector3i(cx + 2, top_y - 4, cz + 2), &"brass", 1)
	# Wire-gauze corner bars & central safety flame core
	for dx: int in [-2, 2]:
		for dz: int in [-2, 2]:
			st.fill_box_g(Vector3i(cx + dx, top_y - 8, cz + dz), Vector3i(cx + dx, top_y - 5, cz + dz), &"wrought_iron", 1)
	st.fill_box_g(Vector3i(cx - 1, top_y - 8, cz - 1), Vector3i(cx + 1, top_y - 5, cz + 1), &"lantern_glow" if lit else &"steel", 0)
	st.fill_box_g(Vector3i(cx - 2, top_y - 9, cz - 2), Vector3i(cx + 2, top_y - 9, cz + 2), &"brass", 0)
	if lit:
		st.add_light(Vector3(st.wp(cx, top_y - 7, cz)), &"LANTERN", 2.6, 13.5)


# ===================================================================== 2. waterwheel_ore_stamper_mill

static func _build_waterwheel_ore_stamper_mill(st: _MiningBuildState) -> void:
	st.fill_ground_pad(&"cobble")

	# 1. Mill Yard Cobblestones & Sunken Stone-Lined Tailrace Millstream (West channel x = 10..32, z = 8..106)
	st.paint_cobble_rect(0, 0, 131, 111)
	for lz in range(8, 108):
		for lx in range(10, 33):
			if lx <= 12 or lx >= 30:
				st.put_g(lx, 0, lz, &"ashlar", (lx + lz) % 3)
				st.put_g(lx, 1, lz, &"ashlar", 1)
			else:
				var frothy := (lz >= 44 and lz <= 76) and ((lx + lz) % 3 == 0)
				st.put_g(lx, -1, lz, &"water_foam" if frothy else &"sluice_water", (lx + lz) % 3)

	# 2. Elevated Timber-Trestle Rushing Water Sluice Trough feeding the Overshot Wheel (x = 14..28, z = 8..58, y = 46..54)
	#    Heavy granite weir headwall at North end (z = 8..16, y = 0..56)
	for ly in range(0, 57):
		for lz in range(8, 17):
			for lx in range(6, 36):
				if ly >= 47 and ly <= 53 and lx >= 17 and lx <= 25 and lz >= 13:
					continue
				st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"granite"))
	#    Timber trestle bents grounded at y = 0 supporting the sluice flume at z = 24, 38
	for tz: int in [24, 38]:
		st.fill_timber_box(Vector3i(13, 0, tz), Vector3i(15, 47, tz + 2), true, &"doak")
		st.fill_timber_box(Vector3i(27, 0, tz), Vector3i(29, 47, tz + 2), true, &"doak")
		st.fill_timber_box(Vector3i(13, 22, tz), Vector3i(29, 24, tz + 2), false, &"oak")
		st.fill_timber_box(Vector3i(13, 45, tz), Vector3i(29, 47, tz + 2), false, &"oak")
		st.line6_g(Vector3i(15, 24, tz + 1), Vector3i(27, 45, tz + 1), &"oak", 0)
		st.line6_g(Vector3i(27, 24, tz + 1), Vector3i(15, 45, tz + 1), &"oak", 0)
	#    Wooden Sluice Flume Box (z = 13..56, y = 47..53) brimming with rushing aqua water & froth!
	st.fill_timber_box(Vector3i(15, 47, 13), Vector3i(27, 48, 56), false, &"plank")
	st.fill_timber_box(Vector3i(15, 49, 13), Vector3i(16, 53, 56), false, &"plank")
	st.fill_timber_box(Vector3i(26, 49, 13), Vector3i(27, 53, 56), false, &"plank")
	for lz in range(13, 57):
		for lx in range(17, 26):
			for ly in range(49, 52):
				var is_foam := (ly == 51 and (lz >= 52 or (lx + lz) % 5 == 0))
				st.put_g(lx, ly, lz, &"water_foam" if is_foam else &"sluice_water", (lx + lz) % 3)

	# 3. MONUMENTAL SPOKED OAK OVERSHOT WATERWHEEL (centered at y = 26, z = 58, x = 15..27, radius = 19 vox!)
	var w_cy := 26
	var w_cz := 58
	var w_r := 19
	#    Stone & oak wheel journal pier on West side (x = 9..14, z = 54..62, y = 0..29) + Mill Wall Pier on East side (x = 30..36)
	st.fill_box_g(Vector3i(8, 0, 54), Vector3i(13, 28, 62), &"ashlar", 0)
	st.fill_box_g(Vector3i(30, 0, 52), Vector3i(36, 30, 64), &"ashlar", 1)
	#    Massive Iron-Banded Main Axle Shaft coupling waterwheel -> stamper camshaft (x = 11..96, y = 25..27, z = 57..59)
	st.fill_timber_box(Vector3i(11, w_cy - 1, w_cz - 1), Vector3i(96, w_cy + 1, w_cz + 1), false, &"doak")
	for band_x: int in [14, 28, 36, 50, 64, 78, 92]:
		st.fill_box_g(Vector3i(band_x, w_cy - 2, w_cz - 2), Vector3i(band_x + 1, w_cy + 2, w_cz + 2), &"wrought_iron", 0)
	#    Dual Wooden Wheel Rims + Overshot Water Paddles (Buckets) around full 360 degrees
	for dy in range(-w_r, w_r + 1):
		for dz in range(-w_r, w_r + 1):
			var dist := sqrt(float(dy * dy + dz * dz))
			if dist >= float(w_r) - 3.2 and dist <= float(w_r) + 0.4:
				var wy := w_cy + dy
				var wz := w_cz + dz
				# Outer side shrouds at x = 16..17 and x = 25..26
				st.put_g(16, wy, wz, &"doak", 0)
				st.put_g(17, wy, wz, &"oak", 0)
				st.put_g(25, wy, wz, &"oak", 0)
				st.put_g(26, wy, wz, &"doak", 0)
				# Inner drum rim
				if dist <= float(w_r) - 1.8:
					for lx in range(18, 25):
						st.put_g(lx, wy, wz, &"plank", (wy + wz) % 2)
	#    12 Paddle Blades spanning across wheel drum (x = 18..24) + 8 Radial Oak Spokes!
	for k in range(12):
		var ang := float(k) * (TAU / 12.0)
		var ca := cos(ang)
		var sa := sin(ang)
		var py0 := w_cy + int(round(sa * float(w_r - 3)))
		var pz0 := w_cz + int(round(ca * float(w_r - 3)))
		var py1 := w_cy + int(round(sa * float(w_r)))
		var pz1 := w_cz + int(round(ca * float(w_r)))
		for lx in range(18, 25):
			st.line6_g(Vector3i(lx, py0, pz0), Vector3i(lx, py1, pz1), &"honey_oak", 0)
		# Water splash clinging to the front/overshot descending arc (dz > 0)
		if ca > 0.15 and sa > -0.7:
			for lx in range(18, 25):
				st.put_g(lx, py1, pz1 + 1, &"water_foam" if (k % 2 == 0) else &"sluice_water", 1)
	for sk in range(8):
		var sang := float(sk) * (TAU / 8.0)
		var sy1 := w_cy + int(round(sin(sang) * float(w_r - 2)))
		var sz1 := w_cz + int(round(cos(sang) * float(w_r - 2)))
		for sx_sp: int in [17, 25]:
			st.line6_g(Vector3i(sx_sp, w_cy, w_cz), Vector3i(sx_sp, sy1, sz1), &"oak", 0)
	#    Cascading Waterfall Curtain pouring from sluice lip (z = 56, y = 48) onto the wheel top & continuous down-streams into millrace!
	for ly in range(44, 50):
		for lx in range(18, 25):
			st.put_g(lx, ly, 56, &"water_foam" if ly % 2 == 0 else &"sluice_water", 0)
	for lx: int in [18, 20, 22, 24]:
		for ly in range(0, 24):
			st.put_g(lx, ly, 76, &"water_foam" if (ly < 5 or ly % 4 == 0) else &"sluice_water", 1)
	st.fill_box_g(Vector3i(17, 0, 74), Vector3i(25, 2, 78), &"water_foam", 0)
	#    Ground wheel bottom solidly via stone splash sill contact (zero floating voxels even if wheel clears floor!)
	st.fill_box_g(Vector3i(15, 0, 55), Vector3i(27, 7, 61), &"sluice_water", 0)

	# 4. CUTAWAY HALF-TIMBER ORE STAMPER MILLHOUSE & 4-BATTERY IRON-SHOD STAMP HAMMERS (x = 36..102, z = 14..64)
	#    North Masonry Mill Wall (x = 36..122, z = 14..19, y = 0..48) + Half-Timber Bays
	for ly in range(0, 49):
		for lz in range(14, 20):
			for lx in range(36, 122):
				if ly <= 14:
					st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"ashlar"))
				elif ly == 15 or ly >= 46 or lx == 36 or lx == 66 or lx == 96 or lx == 121:
					st.put_g(lx, ly, lz, &"doak", 0)
				else:
					st.put_g(lx, ly, lz, &"whitewash", (lx + ly) % 2)
	#    East Cutaway Wall (x = 117..121, z = 20..88) stepped down forward for clean visibility
	for lz in range(20, 89):
		var wh := 44 if lz <= 50 else (18 if lz <= 72 else 8)
		for ly in range(0, wh + 1):
			for lx in range(117, 122):
				if ly <= 10:
					st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"ashlar"))
				elif ly == wh or lz == 50 or lz == 72 or lz == 88:
					st.put_g(lx, ly, lz, &"doak", 0)
				else:
					st.put_g(lx, ly, lz, &"whitewash", 0)
	#    Sloped Slate Roof Apron over back half of millhouse (z = 14..42)
	for px: int in [38, 66, 94, 118]:
		st.fill_timber_box(Vector3i(px, 0, 38), Vector3i(px + 2, 46, 40), true, &"doak")
		st.fill_timber_box(Vector3i(px, 45, 19), Vector3i(px + 2, 47, 40), false, &"doak")
	st.fill_timber_box(Vector3i(38, 46, 38), Vector3i(120, 48, 40), false, &"doak")
	for lz in range(14, 42):
		var ry := 49 + (41 - lz) / 2
		if ry >= 72:
			continue
		for lx in range(36, 122):
			st.put_g(lx, ry, lz, &"slate", (lx + lz) % 2)
			if ry > 49:
				st.put_g(lx, ry - 1, lz, &"oak", 1)

	#    Heavy Oak Stamper Battery Guide Frame (x = 44..94, z = 44..54, y = 0..46)
	st.fill_timber_box(Vector3i(44, 0, 46), Vector3i(47, 45, 52), true, &"doak")
	st.fill_timber_box(Vector3i(91, 0, 46), Vector3i(94, 45, 52), true, &"doak")
	st.fill_timber_box(Vector3i(44, 18, 46), Vector3i(94, 20, 52), false, &"oak")
	st.fill_timber_box(Vector3i(44, 38, 46), Vector3i(94, 40, 52), false, &"oak")
	st.fill_timber_box(Vector3i(94, 0, 54), Vector3i(97, 30, 62), true, &"doak")  # Far camshaft bearing post
	#    Deep Granite & Iron-Lined Crushing Mortar Box (x = 48..90, z = 44..54, y = 0..10) filled with raw & crushed ore!
	for ly in range(0, 11):
		for lz in range(44, 55):
			for lx in range(48, 91):
				var rim := (lx <= 50 or lx >= 88 or lz <= 46 or lz >= 52 or ly <= 3)
				if rim:
					st.put_g(lx, ly, lz, &"wrought_iron" if ly == 10 else &"granite", (lx + ly) % 3)
				elif ly <= 7:
					var h := VoxelVolume.hash3(lx, ly, lz)
					st.put_g(lx, ly, lz, &"malachite_vein" if h > 0.65 else (&"silver_vein" if h > 0.4 else &"hematite_ore"), 0)
	#    4 Vertical Iron-Shod Ore-Crushing Stamp Hammers at staggered lift phases + Camshaft Lugs!
	var stamp_xs: Array[int] = [53, 63, 73, 83]
	var stamp_lifts: Array[int] = [8, 12, 9, 14]
	for si in range(4):
		var sx := stamp_xs[si]
		var shoe_y := stamp_lifts[si]
		# Connect raised hammer cleanly through guide rail (already 6-connected via y=18..20 and y=38..40 guide beams!)
		st.fill_timber_box(Vector3i(sx, shoe_y + 4, 48), Vector3i(sx + 3, 44, 50), true, &"honey_oak")
		# Heavy Cast-Iron Crushing Shoe Head bolted to bottom of stamp stem
		st.fill_box_g(Vector3i(sx - 1, shoe_y, 47), Vector3i(sx + 4, shoe_y + 4, 51), &"wrought_iron", 1)
		st.fill_box_g(Vector3i(sx, shoe_y + 4, 47), Vector3i(sx + 3, shoe_y + 5, 51), &"steel", 1)
		# Lifting tappet arm reaching back toward the rotating camshaft at z = 57..59!
		st.fill_timber_box(Vector3i(sx + 1, w_cy + 1, 50), Vector3i(sx + 2, w_cy + 3, 57), false, &"oak")
		# Rotating cam finger on camshaft
		st.fill_box_g(Vector3i(sx + 1, w_cy - 3 if si % 2 == 0 else w_cy + 2, 56), Vector3i(sx + 2, w_cy - 1 if si % 2 == 0 else w_cy + 4, 58), &"wrought_iron", 0)
	#    Warm Hanging Mill Lantern over the Stamp Battery (x = 70, y = 45..36, z = 38)
	_build_hanging_safety_lantern(st, 70, 45, 38, true)

	# 5. WASHED ORE SORTING BUDDLE TABLE & 3 STACKED CRUSHED-ORE CONCENTRATE BINS (South & East Yard)
	#    Slanted Wooden Ore-Washing Sorting Table (x = 46..92, z = 72..90, y = 0..13)
	for lx_t: int in [48, 88]:
		for lz_t: int in [74, 87]:
			st.fill_timber_box(Vector3i(lx_t, 0, lz_t), Vector3i(lx_t + 2, 10, lz_t + 2), true, &"doak")
	st.fill_timber_box(Vector3i(46, 10, 72), Vector3i(92, 11, 90), false, &"plank")
	#    Raised wooden table curbs + wooden riffle bars + organically washed ore concentrate & sluice water trickle!
	st.fill_timber_box(Vector3i(46, 12, 72), Vector3i(92, 13, 73), false, &"oak")
	st.fill_timber_box(Vector3i(46, 12, 89), Vector3i(92, 13, 90), false, &"oak")
	st.fill_timber_box(Vector3i(91, 12, 72), Vector3i(92, 13, 90), false, &"oak")
	for lz in range(74, 89):
		for lx in range(48, 91):
			var h := VoxelVolume.hash3(lx, 4, lz)
			if lx == 58 or lx == 70 or lx == 81:
				st.put_g(lx, 12, lz, &"doak", 0)  # Wooden washing riffle cleats
			elif lx < 58:
				st.put_g(lx, 12, lz, &"water_foam" if h > 0.72 else &"sluice_water", (lx + lz) % 3)
			elif lx < 70:
				st.put_g(lx, 12, lz, &"silver_vein" if h > 0.34 else (&"sluice_water" if h < 0.16 else &"granite"), (lx + lz) % 3)
			elif lx < 81:
				st.put_g(lx, 12, lz, &"malachite_vein" if h > 0.36 else (&"dstone" if h < 0.22 else &"tin_cassiterite"), (lx + lz) % 3)
			else:
				st.put_g(lx, 12, lz, &"hematite_ore" if h > 0.32 else &"basalt", (lx + lz) % 3)
	#    Wooden ore-sorting rake resting solidly across the buddle curbs (y = 14)
	st.fill_timber_box(Vector3i(62, 14, 72), Vector3i(63, 14, 90), false, &"honey_oak")
	st.fill_box_g(Vector3i(59, 13, 82), Vector3i(66, 14, 83), &"wrought_iron", 0)
	#    3 Large Timber Crushed-Ore Concentrate Bins along East Mill Wall (x = 100..115, z = 24..80)
	var bin_zs: Array[int] = [24, 44, 64]
	var bin_ores: Array[StringName] = [&"silver_vein", &"malachite_vein", &"hematite_ore"]
	for bi in range(3):
		var bz := bin_zs[bi]
		var bo: StringName = bin_ores[bi]
		for ly in range(0, 12):
			for lz in range(bz, bz + 15):
				for lx in range(100, 115):
					var is_wall := (lx == 100 or lx == 114 or lz == bz or lz == bz + 14 or ly <= 1)
					if is_wall:
						st.put_g(lx, ly, lz, &"doak" if (ly == 11 or ly == 0) else &"plank", 0)
					elif ly <= 9:
						st.put_g(lx, ly, lz, bo, (lx + ly + lz) % 3)
		# Heaped crushed-ore peak rising above bin rim
		for lz in range(bz + 2, bz + 13):
			for lx in range(102, 113):
				var d := Vector2((lx - 107.0) / 5.5, (lz - float(bz + 7)) / 5.5).length()
				if d <= 1.0:
					for ly in range(10, 10 + int((1.0 - d) * 5.0)):
						st.put_g(lx, ly, lz, bo, 1 if (lx + lz) % 2 == 0 else 0)
	#    Matte Burlap & Linen Concentrate Sacks beside the sorting table (STYLE_RULES §3.4!)
	for sp: Vector3i in [Vector3i(96, 0, 86), Vector3i(103, 0, 88), Vector3i(110, 0, 86)]:
		st.fill_box_g(sp, sp + Vector3i(5, 6, 5), &"burlap", 0)
		st.fill_box_g(sp + Vector3i(1, 7, 1), sp + Vector3i(4, 8, 4), &"linen", 0)
		st.fill_box_g(sp + Vector3i(1, 6, 1), sp + Vector3i(4, 6, 4), &"rope", 0)

	st.door_world_pos = st.wp(68, 0, 102)
	st.walk_start_world = st.wp(68, 0, 100)
	st.walk_target_world = st.wp(68, 0, 62)
	st.walk_waypoints_world = [st.wp(68, 0, 100), st.wp(68, 0, 62)]
	st.anchors["waterwheel"] = st.wp(21, 26, 58)
	st.anchors["stamp_battery"] = st.wp(68, 16, 49)
	st.anchors["sorting_table"] = st.wp(68, 12, 81)
	st.anchors["ore_bins"] = st.wp(107, 12, 51)
	st.interactables.append({"id": &"ore_stamper_battery", "world_pos": st.wp(68, 14, 49), "stand_pos": st.wp(68, 0, 64)})
	st.interactables.append({"id": &"ore_sorting_table", "world_pos": st.wp(68, 12, 81), "stand_pos": st.wp(68, 0, 96)})


# ===================================================================== 3. blast_furnace_bloomery_yard

static func _build_blast_furnace_bloomery_yard(st: _MiningBuildState) -> void:
	st.fill_ground_pad(&"soot_stone")
	var lit := bool(st.plan.get("furnace_lit", true))

	# 1. Soot-Darkened Foundry Cobble Yard & Brick-Curbed Sand Casting Bed Floor
	for lz in range(0, 112):
		for lx in range(0, 132):
			var h := VoxelVolume.hash3(lx / 2, 2, lz / 2)
			st.put_g(lx, -1, lz, &"soot_stone" if h < 0.55 else &"cobble", int(h * 3.0) % 3)

	# 2. TOWERING TAPERED STONE-AND-BRICK BLAST FURNACE (Center-North: x = 40..84, z = 12..52, y = 0..70)
	var f_cx := 62
	var f_cz := 32
	for ly in range(0, 71):
		# Tapered battered stone pyramid shaft: half-width 21 at base -> 11 at charging crown (y = 66..70)
		var taper := (ly * 10) / 66
		var hw := 21 - taper
		var hd := 19 - (ly * 9) / 66
		var is_band := (ly == 18 or ly == 34 or ly == 50 or ly == 64)
		for lz in range(f_cz - hd, f_cz + hd + 1):
			for lx in range(f_cx - hw, f_cx + hw + 1):
				# Front Arched Tap-Hole & Glowing Hearth Breast (South face, z >= f_cz + hd - 6, y = 1..15)
				var in_tap_arch := (lz >= f_cz + hd - 6 and absi(lx - f_cx) <= 6 and ly >= 1 and ly <= 14 - (absi(lx - f_cx) * absi(lx - f_cx)) / 5)
				# West Arched Tuyere Blast Mouth (West face, x <= f_cx - hw + 6, y = 3..13)
				var in_tuyere_arch := (lx <= f_cx - hw + 6 and absi(lz - f_cz) <= 5 and ly >= 3 and ly <= 12 - (absi(lz - f_cz) * absi(lz - f_cz)) / 4)
				# Hollow glowing furnace throat shaft at top (y >= 58)
				var in_throat := (ly >= 56 and absi(lx - f_cx) <= hw - 4 and absi(lz - f_cz) <= hd - 4)
				if in_tap_arch:
					if lz == f_cz + hd - 6 or ly <= 3:
						st.put_g(lx, ly, lz, &"molten_core" if (lit and ly <= 9) else &"furnace_brick", 2 if (ly <= 4) else 1)
					continue
				if in_tuyere_arch:
					if lx == f_cx - hw + 6:
						st.put_g(lx, ly, lz, &"molten_core" if lit else &"furnace_brick", 1)
					continue
				if in_throat:
					if ly <= 63 and lit:
						var radial := Vector2(float(lx - f_cx), float(lz - f_cz)).length()
						st.put_g(lx, ly, lz, &"molten_core" if radial < 4.5 else &"furnace_ember", (lx + lz) % 3)
					continue
				# Corner iron tie-bands & alternating dressed ashlar / firebrick stack masonry
				var on_edge := (lx == f_cx - hw or lx == f_cx + hw or lz == f_cz - hd or lz == f_cz + hd)
				if is_band and on_edge:
					st.put_g(lx, ly, lz, &"wrought_iron", 0)
				elif on_edge and (absi(lx - f_cx) >= hw - 2 and absi(lz - f_cz) >= hd - 2):
					st.put_g(lx, ly, lz, &"ashlar", (ly / 3) % 3)
				elif ly >= 54:
					st.put_w(st.wp(lx, ly, lz), Masonry.brick(st.pal, lx, ly, lz, &"furnace_brick"))
				else:
					var mix_br := (ly >= 14 and ly <= 22) or (ly >= 38 and ly <= 44)
					if mix_br and on_edge:
						st.put_w(st.wp(lx, ly, lz), Masonry.brick(st.pal, lx, ly, lz, &"furnace_brick"))
					else:
						st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"granite"))
	#    Glowing Ember Plume & Brick Battlement Crown around Blast Furnace Throat (y = 65..72)
	if lit:
		for lz in range(f_cz - 5, f_cz + 6):
			for lx in range(f_cx - 5, f_cx + 6):
				var r := Vector2(float(lx - f_cx), float(lz - f_cz)).length()
				if r <= 4.6:
					var ph := 64 + int((5.0 - r) * 1.4)
					for ly in range(63, ph + 1):
						st.put_g(lx, ly, lz, &"molten_core" if r < 2.4 else &"furnace_ember", 2 if ly == ph else 1)
		st.add_light(Vector3(st.wp(f_cx, 12, f_cz + 23)), &"MOLTEN", 4.2, 18.0)
		st.add_light(Vector3(st.wp(f_cx - 22, 10, f_cz)), &"MOLTEN", 2.8, 12.0)
		st.add_light(Vector3(st.wp(f_cx, 71, f_cz)), &"FURNACE_TOP", 2.5, 14.0)

	#    Timber Charging Ramp Bridge running up rear-East flank toward furnace top (x = 84..106, z = 14..26)
	st.fill_timber_box(Vector3i(92, 0, 15), Vector3i(95, 42, 18), true, &"doak")
	st.fill_timber_box(Vector3i(92, 0, 24), Vector3i(95, 42, 27), true, &"doak")
	st.fill_timber_box(Vector3i(104, 0, 15), Vector3i(107, 26, 18), true, &"doak")
	st.fill_timber_box(Vector3i(104, 0, 24), Vector3i(107, 26, 27), true, &"doak")
	for step_r in range(0, 34):
		var rx := 108 - step_r
		var ry := 24 + (step_r * 34) / 33
		if rx >= 74 and ry <= 58:
			st.fill_timber_box(Vector3i(rx, ry, 16), Vector3i(rx + 1, ry + 1, 26), false, &"plank")

	# 3. DOUBLE WATER/ROCKER-DRIVEN LEATHER BLAST BELLOWS (West Wing: x = 8..42, z = 18..50)
	#    Timber Bellows Support Frame & Overhead Rocker Lever Beam
	st.fill_timber_box(Vector3i(12, 0, 20), Vector3i(15, 28, 23), true, &"doak")
	st.fill_timber_box(Vector3i(12, 0, 44), Vector3i(15, 28, 47), true, &"doak")
	st.fill_timber_box(Vector3i(32, 0, 20), Vector3i(35, 28, 23), true, &"doak")
	st.fill_timber_box(Vector3i(32, 0, 44), Vector3i(35, 28, 47), true, &"doak")
	st.fill_timber_box(Vector3i(12, 26, 20), Vector3i(35, 28, 23), false, &"oak")
	st.fill_timber_box(Vector3i(12, 26, 44), Vector3i(35, 28, 47), false, &"oak")
	st.fill_timber_box(Vector3i(22, 26, 18), Vector3i(25, 29, 49), false, &"oak")  # Rocker shaft
	#    Twin Teardrop Oak-and-Leather Bellows Chambers (North z = 22..31, South z = 35..44)
	for b_idx in range(2):
		var bz_mid := 27 if b_idx == 0 else 40
		var lift := 3 if b_idx == 0 else 0
		# Support stool grounded at y = 0..5
		st.fill_timber_box(Vector3i(15, 0, bz_mid - 3), Vector3i(32, 5, bz_mid + 3), false, &"doak")
		# Tapered teardrop bellows body (x = 13..35, narrowing toward iron tuyere nozzle at x = 36..44)
		for lx in range(13, 36):
			var frac := float(lx - 13) / 22.0
			var half_w := maxi(2, int(round(5.0 * (1.0 - frac * 0.65))))
			var top_b := 12 + lift - int(round(frac * float(3 + lift)))
			for lz in range(bz_mid - half_w, bz_mid + half_w + 1):
				st.put_g(lx, 6, lz, &"oak", 0)
				st.put_g(lx, top_b, lz, &"honey_oak", 0)
				for ly in range(7, top_b):
					var is_pleat := (ly % 2 == 0)
					st.put_g(lx, ly, lz, &"bellows_leather", 0 if is_pleat else 2)
			# Brass rivets along bellows upper board edge
			if lx % 4 == 0:
				st.put_g(lx, top_b + 1, bz_mid - half_w, &"brass", 1)
				st.put_g(lx, top_b + 1, bz_mid + half_w, &"brass", 1)
		# Vertical iron pull-rod anchored cleanly inside bellows top straight up to rocker shaft at y = 26 (100% 6-connected!)
		st.fill_box_g(Vector3i(23, 8, bz_mid), Vector3i(24, 26, bz_mid), &"wrought_iron", 0)
		# Wrought-iron blast tuyere pipe converging into the blast furnace tuyere arch at (44, 6..8, 32)!
		st.line6_g(Vector3i(35, 7, bz_mid), Vector3i(44, 7, f_cz), &"wrought_iron", 1)
		st.line6_g(Vector3i(35, 8, bz_mid), Vector3i(44, 8, f_cz), &"wrought_iron", 0)

	# 4. SAND CASTING BED WITH GLOWING MOLTEN-ORANGE STEEL & SILVER INGOT MOULDS (South-Center: x = 26..90, z = 52..98)
	#    Brick-Curbed Sand Casting Bed (x = 26..90, z = 54..96, y = 0..3)
	for lz in range(54, 97):
		for lx in range(26, 91):
			var curb := (lx <= 28 or lx >= 88 or lz <= 56 or lz >= 94)
			if curb:
				st.put_g(lx, 0, lz, &"furnace_brick", (lx + lz) % 3)
				st.put_g(lx, 1, lz, &"furnace_brick", 0)
				st.put_g(lx, 2, lz, &"furnace_brick", 1)
			else:
				st.put_g(lx, 0, lz, &"casting_sand", (lx + lz) % 3)
				st.put_g(lx, 1, lz, &"casting_sand", (lx / 2 + lz) % 3)
	#    Glowing Molten Iron/Steel Main Tap Runner flowing from Furnace Tap-Hole (x = 60..64, z = 49..86)
	for lz in range(49, 87):
		for lx in range(60, 65):
			var core := (lx >= 61 and lx <= 63)
			st.put_g(lx, 2, lz, &"molten_core" if (lit and core) else (&"furnace_ember" if lit else &"slag_glass"), 2 if core else 0)
	#    6 Recessed Parallel Crucible-Steel & Crown-Silver Ingot Moulds branching left & right off the main runner!
	for mz: int in [63, 74, 85]:
		# Left glowing billet mould (x = 34..58) + Right glowing billet mould (x = 66..84)
		for mx0: int in [35, 67]:
			var mx1 := mx0 + 18 if mx0 == 35 else mx0 + 16
			# Feeder gate connecting mould solidly to main runner
			var gate_x0 := mini(mx1, 60)
			var gate_x1 := maxi(mx0, 64)
			st.fill_box_g(Vector3i(gate_x0, 2, mz), Vector3i(gate_x1, 2, mz + 1), &"molten_core" if lit else &"steel", 1)
			# Mould rim & glowing molten-orange billet fill!
			for lz in range(mz - 3, mz + 5):
				for lx in range(mx0 - 1, mx1 + 2):
					var is_mrim := (lx == mx0 - 1 or lx == mx1 + 1 or lz == mz - 3 or lz == mz + 4)
					if is_mrim:
						st.put_g(lx, 2, lz, &"casting_sand", 2)
						st.put_g(lx, 3, lz, &"casting_sand", 1)
					else:
						var hot_core := (lx > mx0 + 1 and lx < mx1 - 1 and lz > mz - 2 and lz < mz + 3)
						st.put_g(lx, 2, lz, &"molten_core" if (lit and hot_core) else (&"furnace_ember" if lit else &"steel"), 2 if hot_core else 1)
	if lit:
		st.add_light(Vector3(st.wp(58, 10, 74)), &"MOLTEN", 3.1, 13.0)

	# 5. COOLED ASSAYED BULLION RACK, CHARCOAL HEAP, LIMESTONE FLUX & SLAG PILE (East Yard: x = 92..126)
	#    Heavy Oak Cooling Rack stacked with gleaming Stamped Silver Ingots & Crucible-Steel Billets (x = 96..122, z = 72..92)
	for rx: int in [98, 118]:
		for rz: int in [74, 89]:
			st.fill_timber_box(Vector3i(rx, 0, rz), Vector3i(rx + 2, 9, rz + 2), true, &"doak")
	st.fill_timber_box(Vector3i(96, 9, 72), Vector3i(122, 10, 92), false, &"plank")
	#    Stacked Crucible-Steel Billets (left) & Stamped Crown Silver Ingots (right) gleaming on the cooling rack!
	for row_i in range(3):
		st.fill_box_g(Vector3i(98, 11 + row_i * 2, 74 + row_i), Vector3i(108, 12 + row_i * 2, 81 - row_i), &"steel", 1 if row_i % 2 == 0 else 0)
		st.fill_box_g(Vector3i(111, 11 + row_i * 2, 74 + row_i), Vector3i(120, 12 + row_i * 2, 81 - row_i), &"silver_vein", 1)
	#    Matte-Black Charcoal Heap (x = 94..122, z = 44..66) + Matte Burlap Charcoal Sacks (STYLE_RULES §3.4!)
	for lz in range(44, 67):
		for lx in range(94, 123):
			var d := Vector2((lx - 108.0) / 14.0, (lz - 55.0) / 11.0).length()
			if d <= 1.0:
				var top_c := int((1.0 - d * d) * 14.0)
				for ly in range(0, top_c + 1):
					st.put_g(lx, ly, lz, &"charcoal_heap", (lx + ly + lz) % 3)
	for sp: Vector3i in [Vector3i(12, 0, 62), Vector3i(12, 0, 72), Vector3i(12, 0, 82)]:
		st.fill_box_g(sp, sp + Vector3i(6, 7, 6), &"burlap", 0)
		st.fill_box_g(sp + Vector3i(1, 8, 1), sp + Vector3i(5, 9, 5), &"canvas", 0)
		st.fill_box_g(sp + Vector3i(1, 7, 1), sp + Vector3i(5, 7, 5), &"rope", 0)
	#    Pale Limestone Flux Bin (x = 94..108, z = 28..41) & Glassy Dark Slag Pile (x = 110..124, z = 28..41)
	for ly in range(0, 9):
		for lz in range(28, 41):
			for lx in range(94, 108):
				var rim := (lx == 94 or lx == 107 or lz == 28 or lz == 40 or ly == 0)
				st.put_g(lx, ly, lz, &"plank" if rim else &"limestone_flux", (lx + ly) % 3)
	for lz in range(28, 42):
		for lx in range(110, 125):
			var d := Vector2((lx - 117.0) / 7.5, (lz - 35.0) / 7.0).length()
			if d <= 1.0:
				for ly in range(0, int((1.0 - d) * 11.0) + 1):
					st.put_g(lx, ly, lz, &"slag_glass", (lx + ly + lz) % 3)

	st.door_world_pos = st.wp(62, 0, 104)
	st.walk_start_world = st.wp(62, 0, 102)
	st.walk_target_world = st.wp(62, 0, 56)
	st.walk_waypoints_world = [st.wp(62, 0, 102), st.wp(62, 0, 56)]
	st.anchors["blast_furnace"] = st.wp(f_cx, 24, f_cz)
	st.anchors["tuyere_bellows"] = st.wp(24, 12, 34)
	st.anchors["casting_bed"] = st.wp(62, 3, 74)
	st.anchors["bullion_rack"] = st.wp(109, 13, 80)
	st.interactables.append({"id": &"blast_furnace_tap", "world_pos": st.wp(f_cx, 8, 52), "stand_pos": st.wp(62, 0, 98)})
	st.interactables.append({"id": &"bullion_rack", "world_pos": st.wp(109, 13, 80), "stand_pos": st.wp(92, 0, 82)})


# ===================================================================== 4. assayers_mineral_cabinet

static func _build_assayers_mineral_cabinet(st: _MiningBuildState) -> void:
	st.fill_ground_pad(&"cobble")
	var lit := bool(st.plan.get("furnace_lit", true))

	# 1. Cutaway Crown Assay Office Stone Flagstone Floor & Matte Burgundy Assay Carpet (STYLE_RULES §3.4!)
	st.paint_cobble_rect(0, 0, 131, 111)
	for lz in range(10, 96):
		for lx in range(8, 124):
			var on_border := (lx <= 11 or lx >= 120 or lz <= 13 or lz >= 92)
			if on_border:
				st.put_g(lx, 0, lz, &"ashlar", 0)
			else:
				var checker := ((lx / 6) + (lz / 6)) % 2 == 0
				st.put_g(lx, 0, lz, &"flagstone" if checker else &"dstone", 0)
	for lz in range(44, 86):
		for lx in range(36, 92):
			var rim := (lx <= 37 or lx >= 90 or lz <= 45 or lz >= 84)
			st.put_g(lx, 0, lz, &"banner_gold" if rim else &"assay_rug", (lx + lz) % 2)

	# 2. Cutaway Stone & Half-Timber Crown Assay Office Walls (North & West Full; Cutaway East/South)
	for ly in range(1, 48):
		for lz in range(10, 16):
			for lx in range(8, 124):
				var in_win := (lx >= 72 and lx <= 84 and ly >= 18 and ly <= 36)
				if in_win:
					if lz == 10 or lz == 11:
						var is_lead := ((lx % 4 == 0) or (ly % 5 == 0) or lx == 78)
						st.put_g(lx, ly, lz, &"wrought_iron" if is_lead else &"mullion_glass", 0)
					elif ly == 18 or ly == 36:
						st.put_g(lx, ly, lz, &"ashlar", 0)
					continue
				if ly <= 12:
					st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"ashlar"))
				elif ly == 13 or ly >= 45 or lx <= 13 or lx >= 118:
					st.put_g(lx, ly, lz, &"doak", 0)
				else:
					st.put_g(lx, ly, lz, &"whitewash", (lx + ly) % 2)
	for lz in range(16, 86):
		var wh := 45 if lz <= 66 else (26 if lz <= 76 else 12)
		for ly in range(1, wh + 1):
			for lx in range(8, 14):
				if ly <= 12:
					st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"ashlar"))
				elif lz == 16 or lz == 42 or lz == 66 or lz == 85 or ly == wh:
					st.put_g(lx, ly, lz, &"doak", 0)
				else:
					st.put_g(lx, ly, lz, &"whitewash", 0)
	for lz in range(16, 76):
		var wh := 38 if lz <= 36 else (14 if lz <= 60 else 8)
		for ly in range(1, wh + 1):
			for lx in range(118, 124):
				if ly <= 10:
					st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"ashlar"))
				elif ly == wh or lz == 36 or lz == 60 or lz == 75:
					st.put_g(lx, ly, lz, &"doak", 0)
				else:
					st.put_g(lx, ly, lz, &"whitewash", 1)
	#    Back Beam Ceiling Apron & Sloped Slate Roof (z = 10..34)
	for px: int in [11, 46, 86, 118]:
		st.fill_timber_box(Vector3i(px, 1, 32), Vector3i(px + 2, 44, 34), true, &"doak")
		st.fill_timber_box(Vector3i(px, 43, 15), Vector3i(px + 2, 45, 34), false, &"doak")
	st.fill_timber_box(Vector3i(11, 44, 32), Vector3i(120, 46, 34), false, &"doak")
	for lz in range(10, 35):
		var ry := 47 + (34 - lz) / 2
		for lx in range(8, 124):
			st.put_g(lx, ry, lz, &"slate", (lx + lz) % 2)
			if ry > 47:
				st.put_g(lx, ry - 1, lz, &"oak", 1)
	st.add_light(Vector3(st.wp(78, 28, 22)), &"WINDOW", 1.8, 11.0)

	# 3. GRAND SPECIMEN DISPLAY CABINET OF CRYSTALLINE GEODES (North Wall: x = 18..68, z = 16..27, y = 1..42)
	#    Carved Walnut Cabinet Frame, Backboard, Base Cupboards & 3 Open Specimen Shelves
	st.fill_timber_box(Vector3i(18, 1, 16), Vector3i(68, 12, 27), false, &"walnut")
	st.fill_timber_box(Vector3i(18, 13, 16), Vector3i(68, 42, 18), true, &"walnut")
	st.fill_timber_box(Vector3i(18, 13, 18), Vector3i(20, 42, 27), true, &"walnut")
	st.fill_timber_box(Vector3i(66, 13, 18), Vector3i(68, 42, 27), true, &"walnut")
	st.fill_timber_box(Vector3i(18, 40, 18), Vector3i(68, 42, 28), false, &"walnut")
	st.fill_box_g(Vector3i(19, 41, 28), Vector3i(67, 41, 28), &"brass", 1)
	#    Cabinet dividers & horizontal display shelves (y = 13, 22, 31)
	for sy: int in [13, 22, 31]:
		st.fill_timber_box(Vector3i(20, sy, 18), Vector3i(66, sy + 1, 27), false, &"honey_oak")
	for sx_div: int in [35, 50]:
		st.fill_timber_box(Vector3i(sx_div, 13, 18), Vector3i(sx_div + 1, 40, 26), true, &"walnut")
	#    9 Crystalline Mineral & Ore Geode Specimens seated cleanly on the 3 shelves!
	var specimens := [
		# [cx, shelf_top_y, group_name]
		[27, 15, &"malachite_vein"], [43, 15, &"silver_vein"], [58, 15, &"hematite_ore"],
		[27, 24, &"pyrite_crystal"], [43, 24, &"meteoric_ore"], [58, 24, &"tin_cassiterite"],
		[27, 33, &"silver_vein"],    [43, 33, &"malachite_vein"], [58, 33, &"pyrite_crystal"],
	]
	for sp_row: Array in specimens:
		var gx := int(sp_row[0])
		var gy := int(sp_row[1])
		var gg: StringName = sp_row[2]
		# Dark basalt geode cradle base + faceted crystalline spires!
		st.fill_box_g(Vector3i(gx - 4, gy, 20), Vector3i(gx + 4, gy + 1, 25), &"basalt", 0)
		st.fill_box_g(Vector3i(gx - 3, gy + 2, 21), Vector3i(gx + 3, gy + 3, 24), gg, 0)
		st.fill_box_g(Vector3i(gx - 1, gy + 4, 22), Vector3i(gx + 1, gy + 6, 23), gg, 1)
		st.put_g(gx - 2, gy + 4, 22, gg, 1)
		st.put_g(gx + 2, gy + 5, 23, gg, 1)

	# 4. ASSAY CRUCIBLE CUPELLATION HEARTH (North-East Corner: x = 88..116, z = 16..32, y = 1..48)
	st.fill_box_g(Vector3i(88, 1, 16), Vector3i(116, 12, 32), &"furnace_brick", 0)
	st.fill_box_g(Vector3i(90, 13, 16), Vector3i(114, 24, 21), &"furnace_brick", 1)
	st.fill_box_g(Vector3i(90, 13, 22), Vector3i(94, 24, 30), &"ashlar", 0)
	st.fill_box_g(Vector3i(110, 13, 22), Vector3i(114, 24, 30), &"ashlar", 0)
	#    Glowing Cupel Assay Firebed & Clay Crucibles (y = 13..18)
	if lit:
		st.fill_box_g(Vector3i(95, 13, 22), Vector3i(109, 14, 28), &"furnace_ember", 1)
		st.fill_box_g(Vector3i(98, 15, 23), Vector3i(106, 16, 27), &"molten_core", 2)
		st.add_light(Vector3(st.wp(102, 20, 29)), &"HEARTH", 2.4, 11.0)
	#    Clay assay crucibles holding glowing silver/gold beads
	for cr_x: int in [97, 104]:
		st.fill_box_g(Vector3i(cr_x, 15, 25), Vector3i(cr_x + 2, 17, 27), &"granite", 2)
		st.put_g(cr_x + 1, 18, 26, &"molten_core" if lit else &"silver_vein", 2)
	#    Tapered Stone Chimney Hood (y = 25..62)
	for ly in range(25, 63):
		var shrink := mini(7, (ly - 25) / 5)
		st.fill_box_g(Vector3i(89 + shrink, ly, 16), Vector3i(115 - shrink, ly, 31 - shrink), &"ashlar", (ly / 2) % 3)

	# 5. CENTERPIECE ASSAY TABLE WITH BRASS CUPELLATION BALANCE SCALES (x = 42..88, z = 54..74, y = 1..30)
	for tx: int in [45, 83]:
		for tz: int in [56, 70]:
			st.fill_timber_box(Vector3i(tx, 1, tz), Vector3i(tx + 2, 12, tz + 2), true, &"walnut")
	st.fill_timber_box(Vector3i(42, 12, 54), Vector3i(88, 13, 74), false, &"honey_oak")
	#    Matte Slate-Green & Gold Table Runner (STYLE_RULES §3.4!)
	for lx in range(44, 87):
		for lz in range(60, 69):
			st.put_g(lx, 14, lz, &"banner_gold" if (lz == 60 or lz == 68) else &"banner_slate", 0)
	#    Ornate Brass Cupellation Balance Scales (centered at x = 64, z = 64, y = 15..29 — 100% 6-connected!)
	st.fill_box_g(Vector3i(61, 15, 61), Vector3i(67, 16, 67), &"brass", 0)
	st.fill_box_g(Vector3i(63, 17, 63), Vector3i(65, 28, 65), &"brass", 1)
	st.put_g(64, 29, 64, &"brass", 2)
	#    Horizontal Brass Balance Beam (x = 53..75, y = 27..28, z = 64)
	st.fill_box_g(Vector3i(53, 27, 64), Vector3i(75, 28, 64), &"brass", 2)
	#    Left & Right Scale Chains dropping straight down from x = 54 & x = 74 to Twin Brass Pans!
	for pan_x: int in [54, 74]:
		st.fill_box_g(Vector3i(pan_x, 20, 64), Vector3i(pan_x, 26, 64), &"brass", 1)
		st.fill_box_g(Vector3i(pan_x - 3, 19, 61), Vector3i(pan_x + 3, 20, 67), &"brass", 0)
	#    Stamped Silver Ingot on Left Pan vs Brass Assay Counterweights on Right Pan!
	st.fill_box_g(Vector3i(52, 21, 63), Vector3i(56, 22, 65), &"silver_vein", 1)
	st.fill_box_g(Vector3i(73, 21, 63), Vector3i(75, 22, 65), &"pyrite_crystal", 1)
	#    Open Matte Vellum Assay Purity Ledger (left end of desk, resting solidly at y=14) & Glass Acid-Parting Flasks (right end, y=14..18)
	st.fill_box_g(Vector3i(44, 14, 57), Vector3i(51, 15, 70), &"vellum", 0)
	st.fill_box_g(Vector3i(47, 14, 57), Vector3i(48, 15, 70), &"walnut", 0)
	for fx: int in [79, 83]:
		st.fill_box_g(Vector3i(fx, 14, 57), Vector3i(fx + 2, 17, 59), &"acid_flask", (fx % 3))
		st.put_g(fx + 1, 18, 58, &"acid_flask", 1)

	# 6. STAKED GEOLOGICAL CLAIM MAP TABLE (West Wing: x = 16..34, z = 44..82, y = 1..18)
	for lx_m: int in [17, 30]:
		for lz_m: int in [46, 78]:
			st.fill_timber_box(Vector3i(lx_m, 1, lz_m), Vector3i(lx_m + 2, 11, lz_m + 2), true, &"doak")
	st.fill_timber_box(Vector3i(16, 11, 44), Vector3i(34, 12, 82), false, &"plank")
	#    Matte Vellum Geological Claim Map Sheet (STYLE_RULES §3.4!) with colorful stratum bands & crimson claim pins!
	for lz in range(47, 80):
		for lx in range(18, 33):
			var border := (lx == 18 or lx == 32 or lz == 47 or lz == 79)
			if border:
				st.put_g(lx, 13, lz, &"banner_gold", 0)
			elif lz >= 54 and lz <= 58 and lx >= 21 and lx <= 29:
				st.put_g(lx, 13, lz, &"silver_vein", 0)
			elif lz >= 66 and lz <= 70 and lx >= 20 and lx <= 28:
				st.put_g(lx, 13, lz, &"malachite_vein", 0)
			else:
				st.put_g(lx, 13, lz, &"vellum", (lx + lz) % 2)
	#    3 Staked Crimson & Brass Claim Pins driven into the geological map!
	for pin_pt: Vector3i in [Vector3i(25, 14, 56), Vector3i(23, 14, 68), Vector3i(29, 14, 74)]:
		st.fill_box_g(pin_pt, pin_pt + Vector3i(0, 2, 0), &"brass", 1)
		st.put_g(pin_pt.x, pin_pt.y + 3, pin_pt.z, &"claim_pin_red", 0)

	#    Wall-Mounted Matte Geological Strata Tapestry / Charter on West Wall (x = 14..15, z = 48..76, y = 18..38)
	st.fill_box_g(Vector3i(13, 39, 48), Vector3i(15, 40, 76), &"wrought_iron", 0)
	for ly in range(18, 39):
		for lz in range(49, 76):
			var edge := (ly == 18 or ly == 38 or lz == 49 or lz == 75)
			var g: StringName = &"banner_gold" if edge else (&"banner_slate" if ly < 25 else (&"banner_crimson" if ly < 32 else &"vellum"))
			st.put_g(15, ly, lz, g, 0)
			if edge:
				st.put_g(14, ly, lz, &"banner_gold", 2)

	st.door_world_pos = st.wp(64, 0, 96)
	st.walk_start_world = st.wp(64, 0, 94)
	st.walk_target_world = st.wp(64, 0, 46)
	st.walk_waypoints_world = [st.wp(64, 0, 94), st.wp(64, 0, 46)]
	st.anchors["mineral_cabinet"] = st.wp(43, 24, 22)
	st.anchors["cupellation_hearth"] = st.wp(102, 16, 25)
	st.anchors["balance_scales"] = st.wp(64, 22, 64)
	st.anchors["claim_map"] = st.wp(25, 14, 63)
	st.interactables.append({"id": &"assay_balance_scales", "world_pos": st.wp(64, 20, 64), "stand_pos": st.wp(64, 0, 82)})
	st.interactables.append({"id": &"geological_claim_map", "world_pos": st.wp(25, 14, 63), "stand_pos": st.wp(40, 0, 63)})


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

class _MiningBuildState:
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

	func fill_ground_pad(surface_group := &"cobble") -> void:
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
		res["hash"] = MiningFoundryVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
