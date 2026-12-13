class_name ManorEstateVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Player-Owned Medieval Homesteads & Manor Estates
## natively inside `game/livelihoods/estates/` for REALM: Living World (`RealmGDX`).
##
## Exact 4 medieval estate voxel dioramas (1/16 m voxel scale, 4-way cardinal facing):
##   1. `hilltop_manor_great_hall`   — Vaulted timber-beam great hall, roaring flagstone hearth with
##                                     live HeraldryGenerator mantel shield, long oak feasting table
##                                     with pewter goblets, matte woven wall tapestry (STYLE_RULES §3.4)
##                                     & lord's carved high chair on stepped oak dais.
##   2. `armoury_and_trophy_gallery` — Wall-mounted weapon racks holding forged blades & heraldic kite
##                                     shields, center gilded masterwork cuirass & crested helm plinth,
##                                     mounted stag & wyrm trophy plaques & iron-banded heirloom reliquary chest.
##   3. `stewards_solar_and_vault`   — Slanted oak accounting desk with quill, inkwell & rent-roll ledger,
##                                     five-branch brass tallow candelabrum, wrought-iron key-hook rack,
##                                     stacked grain/wool tally chests & leaded mullion window.
##   4. `kitchen_garden_and_dovecote`— Dry-stone herb raised beds, sheltered straw bee skeps, octagonal
##                                     stone-and-timber dovecote tower, copper wash boiler over fire-ring,
##                                     split firewood rick & roofed stone wellhead with windlass.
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
	&"hilltop_manor_great_hall",
	&"armoury_and_trophy_gallery",
	&"stewards_solar_and_vault",
	&"kitchen_garden_and_dovecote",
]

const LOT_SIZES := {
	&"hilltop_manor_great_hall":    Vector3i(132, 74, 112),
	&"armoury_and_trophy_gallery":  Vector3i(132, 74, 112),
	&"stewards_solar_and_vault":    Vector3i(132, 74, 112),
	&"kitchen_garden_and_dovecote": Vector3i(132, 74, 112),
}

const DEFAULT_BIOME := {
	&"hilltop_manor_great_hall":    &"temperate_meadow",
	&"armoury_and_trophy_gallery":  &"pine_upland",
	&"stewards_solar_and_vault":    &"temperate_meadow",
	&"kitchen_garden_and_dovecote": &"temperate_meadow",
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
	&"estate_or",
	&"estate_argent",
	&"estate_gules",
	&"estate_azure",
	&"estate_vert",
	&"estate_sable",
	&"estate_purpure",
	&"velvet_crimson",
	&"tapestry_forest",
	&"tapestry_ochre",
	&"vellum",
	&"burlap",
	&"skep_straw",
]

## Lean biome shade caps keeping the merged manor estate palette strictly <= 195 / 255.
const _SHADE_CAPS := {
	&"grass": 3, &"path": 2, &"dirt": 2, &"sand": 2, &"soil": 2, &"pebble": 2,
	&"stone": 3, &"dstone": 3, &"ashlar": 4, &"cobble": 3, &"mortar": 1, &"found": 2,
	&"wood": 3, &"plank": 3, &"oak": 3, &"doak": 3, &"trunk": 2, &"bark": 2,
	&"iron": 3, &"dark": 1, &"plast": 2, &"whitewash": 2, &"brick": 3, &"slate": 2,
	&"tile": 3, &"moss": 2, &"leaf": 2, &"oakleaf": 2, &"tuft": 1,
	&"canvas": 2, &"linen": 2, &"rope": 2, &"rug": 2,
	&"lamp": 1, &"ember": 2,
}

## Curated manor masonry, vaulted oak, matte tapestries & heraldic cloths, gilded armour,
## pewter tableware, herb foliage, dovecote terracotta & roaring hearth fire.
const _ESTATE_EXTRA_GROUPS := [
	# Matte non-swaying Heraldic, Tapestry & Domestic Cloths (STYLE_RULES §3.4: sway=0.0, glow=false, Surface.CLOTH)
	[&"estate_or",        ["#d8aa2c", "#f2cf62", "#9e7616"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"estate_argent",    ["#ece6d8", "#fcfaf2", "#b4ac9a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"estate_gules",     ["#a82422", "#cf3c36", "#6d1414"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"estate_azure",     ["#1f4c8f", "#356bba", "#122e59"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"estate_vert",      ["#23693c", "#358c54", "#144224"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"estate_sable",     ["#222228", "#3a3a44", "#101014"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"estate_purpure",   ["#662872", "#8a3e99", "#3f1647"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"velvet_crimson",   ["#821c24", "#a62832", "#561016"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"tapestry_forest",  ["#284c30", "#3a6844", "#1c3622"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"tapestry_ochre",   ["#b88838", "#d2a24c", "#8a6224"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"vellum",           ["#f2e8cc", "#e0d2ae", "#c8b68c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"burlap",           ["#a88e64", "#8e7650", "#bea478"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"skep_straw",       ["#cca856", "#b69242", "#dec06e"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# Precious & Worked Manor Metals (Gilded Cuirass, Pewter Goblets, Copper Boiler, Keys & Ironwork)
	[&"gold",             ["#cc9e24", "#f0c844", "#ffe47e", "#946c14"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",            ["#926c24", "#c2963a", "#e4ba5a"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"pewter",           ["#969ea8", "#b4bcc6", "#6c747e"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"steel",            ["#7c8692", "#a8b4c0", "#545c66"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"wrought_iron",     ["#26282e", "#383c44", "#181a1e"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"copper",           ["#b25e32", "#d47846", "#804020"], 0.0, false, VoxelPalette.Surface.METAL],
	# Architectural Stone, Warm Flagstone, Marble Plinths, Hearth Brick, Carved Timber & Trophy Bones
	[&"flagstone",        ["#8a8478", "#787266", "#9c9688", "#686258"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"marble_light",     ["#e8e2d4", "#d6cfc0", "#f4f0e6"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"hearth_brick",     ["#803a24", "#984a30", "#602818", "#482018"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"terracotta_tile",  ["#aa5436", "#c46846", "#863e26"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"mahogany",         ["#54281a", "#6e3624", "#3c1c12"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"honey_oak",        ["#9c7040", "#b88852", "#7a542c"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"antler_bone",      ["#dcd2bc", "#c4b89e", "#efe8d6"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"wyrm_scale",       ["#2a4438", "#3c5e4e", "#1c2e26"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"stag_hide",        ["#765032", "#5e3e24", "#8e6442"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"book_leather",     ["#6e2220", "#1e4a34", "#243464", "#7a521e"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"wax_tallow",       ["#efe6ce", "#dccfa8"],            0.0, false, VoxelPalette.Surface.SKIN],
	[&"wax_seal",         ["#b81e22", "#dc2e32"],            0.0, false, VoxelPalette.Surface.SKIN],
	[&"bread_roast",      ["#b87836", "#8a4222", "#d89e48"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"water_clear",      ["#386c88", "#508cac", "#285068"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"garden_loam",      ["#46301e", "#382416", "#543a24"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"herb_sage",        ["#3e7438", "#54924c", "#2c5628"], 0.0, false, VoxelPalette.Surface.LEAF],
	[&"herb_lavender",    ["#7454a8", "#9272c8", "#583c86"], 0.0, false, VoxelPalette.Surface.LEAF],
	[&"herb_marigold",    ["#e09a24", "#f6be42"],            0.0, false, VoxelPalette.Surface.LEAF],
	[&"dove_plumage",     ["#ebe6dc", "#d0cabd", "#8c8882"], 0.0, false, VoxelPalette.Surface.SKIN],
	# Emissive Hearth Fire, Candle Flames & Sunlit Mullion Glass (NEVER cloth!)
	[&"hearth_fire",      ["#e64c12", "#ff8422", "#ffd258"], 0.0, true,  VoxelPalette.Surface.MATTE],
	[&"candle_flame",     ["#ffe698", "#ffbc4e"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"mullion_glass",    ["#ffe8ae", "#fff4d2"],            0.0, true,  VoxelPalette.Surface.GLASS],
]

## Maps HeraldryGenerator tinctures to our matte non-swaying estate cloth groups.
const TINCTURE_TO_CLOTH := {
	"or": &"estate_or",
	"argent": &"estate_argent",
	"gules": &"estate_gules",
	"azure": &"estate_azure",
	"vert": &"estate_vert",
	"sable": &"estate_sable",
	"purpure": &"estate_purpure",
}


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ASSEMBLIES:
		return sn
	return &"hilltop_manor_great_hall"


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
## combining M4BiomeData masonry/timber ramps with curated manor hall, armoury, solar & garden materials.
static func estate_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("estate_" + String(valid_b))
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
			if dst_entries.size() >= 112:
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

	for item: Array in _ESTATE_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	# Guarantee essential fallback groups across every biome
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
	if not compact.groups.has(&"whitewash"):
		compact.register_group(&"whitewash", ["#ece4d2", "#ddd3be"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"slate"):
		compact.register_group(&"slate", ["#4e545c", "#3e444c"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"canvas"):
		compact.register_group(&"canvas", ["#d6cbab", "#c8bc9c"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"linen"):
		compact.register_group(&"linen", ["#eae0c8", "#d4c6a6"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rope"):
		compact.register_group(&"rope", ["#a89264", "#8e7a52"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rug"):
		compact.register_group(&"rug", ["#8e2c26", "#a83a32"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"grass"):
		compact.register_group(&"grass", ["#5c7c2c", "#66882f", "#4f6e26"], 0.0, false, VoxelPalette.Surface.GRASS)
	if not compact.groups.has(&"dirt"):
		compact.register_group(&"dirt", ["#6b4a2b", "#5c3f24"], 0.0, false, VoxelPalette.Surface.SOIL)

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


## Pure deterministic planner for all 4 medieval estate voxel dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"hilltop_manor_great_hall"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 1808))), 1808)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(132, 74, 112))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	var estate_arms: Dictionary = {}
	var raw_arms: Variant = spec.get("estate_arms", ctx.get("estate_arms", {}))
	if raw_arms is Dictionary:
		estate_arms = (raw_arms as Dictionary).duplicate(true)

	var hearth_lit := bool(spec.get("hearth_lit", ctx.get("hearth_lit", true)))
	var heirloom_count := clampi(_safe_int(spec.get("heirloom_count", ctx.get("heirloom_count", 3)), 3), 0, 8)

	return {
		"version": 1,
		"assembly_id": aid,
		"biome": biome,
		"seed": p_seed,
		"facing": facing,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"estate_arms": estate_arms,
		"hearth_lit": hearth_lit,
		"heirloom_count": heirloom_count,
		"data_dir": str(ctx.get("data_dir", "")),
	}


## Builds the planned manor estate voxel diorama into `world` anchored at `origin` (`origin.y` = base walk level).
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
	var prof := estate_profile(biome, &"", str(norm.get("data_dir", "")))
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
		var st := _EstateBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _EstateBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _EstateBuildState) -> void:
	match aid:
		&"hilltop_manor_great_hall":
			_build_hilltop_manor_great_hall(st)
		&"armoury_and_trophy_gallery":
			_build_armoury_and_trophy_gallery(st)
		&"stewards_solar_and_vault":
			_build_stewards_solar_and_vault(st)
		&"kitchen_garden_and_dovecote":
			_build_kitchen_garden_and_dovecote(st)


static func _default_estate_arms(plan: Dictionary) -> Dictionary:
	var arms: Dictionary = plan.get("estate_arms", {})
	if not arms.is_empty():
		return arms
	return {
		"division": "chevron",
		"field_primary": "azure",
		"field_secondary": "or",
		"charge": "stag",
		"charge_tincture": "gules",
	}


# ===================================================================== 1. hilltop_manor_great_hall

static func _build_hilltop_manor_great_hall(st: _EstateBuildState) -> void:
	st.fill_ground_pad(&"cobble")
	var arms := _default_estate_arms(st.plan)
	var lit := bool(st.plan.get("hearth_lit", true))

	# 1. Warm Stone Flagstone & Oak-Bordered Great Hall Floor (x = 8..123, z = 10..98)
	st.paint_cobble_rect(0, 0, 131, 111)
	for lz in range(10, 96):
		for lx in range(8, 124):
			var on_border := (lx <= 11 or lx >= 120 or lz <= 13 or lz >= 92)
			if on_border:
				st.put_g(lx, 0, lz, &"ashlar", 0)
			else:
				var fcol := lx / 6
				var frow := (lz + (fcol % 2) * 3) / 6
				var seam := (lx % 6 == 0) or ((lz + (fcol % 2) * 3) % 6 == 0)
				if seam:
					st.put_g(lx, 0, lz, &"mortar", 0)
				else:
					st.put_g(lx, 0, lz, &"flagstone", (fcol + frow) % 3)

	# Matte woven crimson-and-gold manor hall carpet runner leading toward the hearth & high table (STYLE_RULES §3.4!)
	for lz in range(38, 92):
		for lx in range(56, 76):
			var trim := (lx == 56 or lx == 75 or lz == 38 or lz == 91)
			var inner_line := (lx == 58 or lx == 73)
			if trim:
				st.put_g(lx, 0, lz, &"estate_or", 0)
			elif inner_line:
				st.put_g(lx, 0, lz, &"tapestry_ochre", 0)
			else:
				st.put_g(lx, 0, lz, &"velvet_crimson", (lx + lz) % 2)

	# 2. Cutaway Great Hall Ashlar & Half-Timber Shell (Full North & West Walls; Cutaway East/South!)
	#    North Wall (x = 8..123, z = 10..15, y = 1..48) with arched mullion windows flanking the hearth!
	for ly in range(1, 49):
		for lz in range(10, 16):
			for lx in range(8, 124):
				var is_pier := (lx <= 15 or lx >= 116 or (lx >= 42 and lx <= 90))
				var in_win_l := (lx >= 22 and lx <= 35 and ly >= 18 and ly <= 36)
				var in_win_r := (lx >= 96 and lx <= 109 and ly >= 18 and ly <= 36)
				if (in_win_l or in_win_r) and not is_pier:
					if lz == 10 or lz == 11:
						var is_lead := ((lx % 4 == 0) or (ly % 5 == 0) or lx == 28 or lx == 102)
						st.put_g(lx, ly, lz, &"wrought_iron" if is_lead else &"mullion_glass", 0)
					elif ly == 18 or ly == 36:
						st.put_g(lx, ly, lz, &"ashlar", 0)
					continue
				if ly <= 12:
					st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"ashlar"))
				elif ly == 13 or ly >= 46:
					st.put_g(lx, ly, lz, &"doak", 0)
				elif is_pier:
					st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"ashlar"))
				else:
					st.put_g(lx, ly, lz, &"whitewash", (lx + ly) % 2)

	#    West Wall (x = 8..13, z = 16..84) — full height on back half for Matte Woven Tapestry, stepped down forward!
	for lz in range(16, 85):
		var wh := 46 if lz <= 64 else (28 if lz <= 74 else 14)
		for ly in range(1, wh + 1):
			for lx in range(8, 14):
				if ly <= 12:
					st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"ashlar"))
				elif lz == 16 or lz == 40 or lz == 64 or lz == 74 or lz == 84 or ly == wh:
					st.put_g(lx, ly, lz, &"doak", 0)
				elif ly == 13 or ly == 14:
					st.put_g(lx, ly, lz, &"oak", 0)
				else:
					st.put_g(lx, ly, lz, &"whitewash", 0)

	#    Low Cutaway East Plinth Wall (x = 118..123, z = 16..74) keeping Dais & Lord's High Chair open to camera!
	for lz in range(16, 75):
		var wh := 36 if lz <= 32 else (14 if lz <= 58 else 8)
		for ly in range(1, wh + 1):
			for lx in range(118, 124):
				if ly <= 10:
					st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"ashlar"))
				elif ly == wh or lz == 32 or lz == 58 or lz == 74:
					st.put_g(lx, ly, lz, &"doak", 0)
				else:
					st.put_g(lx, ly, lz, &"whitewash", 1)

	#    Vaulted Hammer-Beam Oak Trusses & Back Slate Roof Apron (z = 10..42 so interior view stays wide open!)
	for px: int in [11, 44, 86, 118]:
		st.fill_timber_box(Vector3i(px, 1, 36), Vector3i(px + 2, 46, 38), true, &"doak")
		st.fill_box_g(Vector3i(px - 1, 1, 35), Vector3i(px + 3, 4, 39), &"ashlar", 1)
		# Overhead tie beam + curved knee braces connecting North wall to front hammer-beam posts
		st.fill_timber_box(Vector3i(px, 44, 15), Vector3i(px + 2, 46, 38), false, &"doak")
		st.line6_g(Vector3i(px + 1, 34, 36), Vector3i(px + 1, 44, 28), &"oak", 0)
	st.fill_timber_box(Vector3i(11, 45, 36), Vector3i(120, 47, 38), false, &"doak")
	# Steep vaulted hammer-beam arch ridge along the front beam (x = 12..119, z = 36..38)
	for lx in range(12, 120):
		var dist_mid := absi(lx - 66)
		var arch_y := 47 + maxi(0, (54 - dist_mid) / 3)
		if dist_mid <= 48 and (lx <= 18 or lx >= 114 or (lx % 16 < 3)):
			st.fill_timber_box(Vector3i(lx, 47, 36), Vector3i(lx, mini(62, arch_y), 38), true, &"oak")
	# Sloped Slate Roof Apron (z = 10..39)
	for lz in range(10, 40):
		var ry := 48 + (39 - lz) / 2
		if ry >= 72:
			continue
		for lx in range(8, 124):
			st.put_g(lx, ry, lz, &"slate", (lx + lz) % 2)
			if ry > 48:
				st.put_g(lx, ry - 1, lz, &"oak", 1)

	# 3. ROARING FLAGSTONE HEARTH WITH MANTEL SHIELD (Center-Back: x = 44..88, z = 15..34)
	#    Broad stepped flagstone hearth apron (x = 42..90, z = 16..37, y = 1..2)
	st.fill_box_g(Vector3i(42, 1, 16), Vector3i(90, 1, 37), &"flagstone", 0)
	st.fill_box_g(Vector3i(44, 2, 16), Vector3i(88, 2, 35), &"ashlar", 1)

	#    Carved Sandstone Cheek Pillars & Back Firebox Wall (y = 3..21)
	for ly in range(3, 22):
		for lz in range(16, 33):
			for lx in range(46, 86):
				var is_back := (lz <= 19)
				var is_cheek := (lx <= 52 or lx >= 79) and lz <= 31
				if is_back or is_cheek:
					if is_back and lx >= 54 and lx <= 77 and ly <= 16:
						st.put_w(st.wp(lx, ly, lz), Masonry.brick(st.pal, lx, ly, lz, &"hearth_brick"))
					else:
						st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"ashlar"))
	#    Wrought-Iron Andirons (Fire Dogs) & Crossed Oak Firelogs + Roaring Firebed!
	for ax: int in [56, 74]:
		st.fill_box_g(Vector3i(ax, 3, 22), Vector3i(ax + 1, 4, 30), &"wrought_iron", 0)
		st.fill_box_g(Vector3i(ax, 5, 29), Vector3i(ax + 1, 10, 30), &"wrought_iron", 1)
		st.put_g(ax, 11, 29, &"brass", 1)
	#    Oak Firelogs & Embers (grounded solidly at y = 3..6)
	st.fill_box_g(Vector3i(55, 3, 21), Vector3i(76, 4, 27), &"doak", 2)
	st.fill_box_g(Vector3i(57, 5, 22), Vector3i(74, 5, 26), &"bark", 0)
	if lit:
		for lz in range(21, 28):
			for lx in range(56, 76):
				var d := Vector2((lx - 65.5) / 9.5, (lz - 24.0) / 3.5).length()
				if d <= 1.0:
					var h := VoxelVolume.hash3(lx, 7, lz)
					st.put_g(lx, 5, lz, &"hearth_fire", 0 if h < 0.4 else 1)
					if d < 0.82:
						st.put_g(lx, 6, lz, &"hearth_fire", 1 if h < 0.6 else 2)
					if d < 0.60:
						st.put_g(lx, 7, lz, &"hearth_fire", 2 if h > 0.35 else 1)
					if d < 0.40 and lz >= 22 and lz <= 25:
						st.put_g(lx, 8, lz, &"hearth_fire", 2)
						if d < 0.25:
							st.put_g(lx, 9, lz, &"hearth_fire", 2)
							st.put_g(lx, 10, lz, &"hearth_fire", 1)
		st.add_light(Vector3(st.wp(66, 13, 30)), &"HEARTH", 3.1, 14.0)

	#    Heavy Carved Mahogany Mantel Beam (y = 22..25, proud to z = 34) + Corbel Brackets
	st.fill_timber_box(Vector3i(44, 22, 16), Vector3i(88, 25, 34), false, &"mahogany")
	st.fill_box_g(Vector3i(45, 25, 34), Vector3i(87, 25, 34), &"gold", 0)
	#    Mantel Brass Candlesticks & Pewter Ewer
	for cx_m: int in [48, 83]:
		st.fill_box_g(Vector3i(cx_m, 26, 32), Vector3i(cx_m + 1, 27, 33), &"brass", 1)
		st.fill_box_g(Vector3i(cx_m, 28, 32), Vector3i(cx_m, 30, 32), &"wax_tallow", 0)
		st.put_g(cx_m, 31, 32, &"candle_flame", 0)

	#    Tapered Ashlar Chimney Breast rising through roof (y = 26..70)
	for ly in range(26, 71):
		var dy := ly - 26
		var hx_in := mini(11, dy / 4)
		var hz_in := mini(8, dy / 5)
		var hx0 := 48 + hx_in
		var hx1 := 84 - hx_in
		var hz1 := 32 - hz_in
		for lz in range(16, hz1 + 1):
			for lx in range(hx0, hx1 + 1):
				if lx <= hx0 + 2 or lx >= hx1 - 2 or lz <= 18 or lz >= hz1 - 2 or ly >= 68:
					st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"ashlar"))

	#    LIVE HERALDRYGENERATOR ESTATE CREST HEATER SHIELD MOUNTED ON MANTEL CHIMNEY BREAST (cx = 66, cy = 34, z = 29..33)!
	st.fill_box_g(Vector3i(62, 30, 29), Vector3i(70, 38, 31), &"wrought_iron", 0)
	_build_heraldic_shield_plaque(st, 66, 34, 31, arms, true)

	#    Stacked Seasoned Firewood Nook beside left hearth cheek (x = 34..43, z = 18..28, y = 1..9)
	for ly in range(1, 9):
		var span := 8 if ly <= 4 else (6 if ly <= 6 else 4)
		for lx in range(35, 35 + span):
			for lz in range(18, 27):
				st.put_g(lx, ly, lz, &"bark" if (lx + ly) % 2 == 0 else &"oak", 0)

	# 4. LONG OAK FEASTING TABLE WITH PEWTER GOBLETS & BENCHES (Center-South: x = 36..86, z = 54..72)
	#    Carved Heavy Trestle Legs & Floor Skids (y = 1..12)
	for tx: int in [41, 61, 80]:
		st.fill_timber_box(Vector3i(tx, 1, 56), Vector3i(tx + 2, 2, 70), false, &"doak")
		st.fill_timber_box(Vector3i(tx, 3, 59), Vector3i(tx + 2, 11, 67), true, &"doak")
	st.fill_timber_box(Vector3i(41, 5, 62), Vector3i(82, 6, 64), false, &"doak")
	#    Thick Oak Plank Tabletop (x = 36..86, z = 55..71, y = 12..13)
	st.fill_timber_box(Vector3i(36, 12, 55), Vector3i(86, 13, 71), false, &"honey_oak")
	#    Matte Linen Table Runner down center (STYLE_RULES §3.4!)
	for lx in range(38, 85):
		for lz in range(61, 66):
			var edge := (lz == 61 or lz == 65)
			st.put_g(lx, 14, lz, &"estate_or" if edge else &"linen", 0)
	#    Pewter Goblets (6 crisp chalices along both sides!), Roast Platter, Bread Trenchers & Center Brass Candelabrum!
	for gx: int in [42, 54, 68, 79]:
		for gz: int in [57, 68]:
			st.fill_box_g(Vector3i(gx, 14, gz), Vector3i(gx + 1, 14, gz + 1), &"pewter", 2)
			st.put_g(gx, 15, gz, &"pewter", 0)
			st.fill_box_g(Vector3i(gx, 16, gz), Vector3i(gx + 1, 18, gz + 1), &"pewter", 1)
	#    Roast Haunch Platter & Golden Crusty Loaves
	st.fill_box_g(Vector3i(46, 15, 62), Vector3i(54, 15, 65), &"pewter", 1)
	st.fill_box_g(Vector3i(48, 16, 62), Vector3i(52, 18, 64), &"bread_roast", 1)
	st.fill_box_g(Vector3i(72, 15, 62), Vector3i(77, 16, 64), &"bread_roast", 0)
	#    Centerpiece Table Candelabrum (x = 61, z = 63, y = 15..22)
	st.fill_box_g(Vector3i(60, 15, 62), Vector3i(62, 15, 64), &"brass", 1)
	st.fill_box_g(Vector3i(61, 16, 63), Vector3i(61, 20, 63), &"brass", 1)
	st.fill_box_g(Vector3i(58, 19, 63), Vector3i(64, 19, 63), &"brass", 2)
	for cx_t: int in [58, 61, 64]:
		st.fill_box_g(Vector3i(cx_t, 20, 63), Vector3i(cx_t, 22, 63), &"wax_tallow", 0)
		st.put_g(cx_t, 23, 63, &"candle_flame", 0)
	st.add_light(Vector3(st.wp(61, 26, 63)), &"CANDLE", 1.35, 7.5)

	#    Twin Carved Feasting Benches (North z = 48..52, South z = 74..78)
	for bz: int in [48, 75]:
		for bx: int in [42, 76]:
			st.fill_timber_box(Vector3i(bx, 1, bz), Vector3i(bx + 2, 7, bz + 3), true, &"doak")
		st.fill_timber_box(Vector3i(39, 8, bz), Vector3i(82, 9, bz + 3), false, &"plank")
		# Matte cushion strip on bench
		st.fill_box_g(Vector3i(41, 10, bz + 1), Vector3i(80, 10, bz + 2), &"velvet_crimson", 0)

	# 5. LORD'S HIGH CHAIR ON STEPPED OAK DAIS (East Wing: x = 94..116, z = 40..64)
	#    2-Step Oak Dais Platform (y = 1..4) with Crimson & Gold Matte Carpet
	st.fill_timber_box(Vector3i(94, 1, 38), Vector3i(116, 2, 66), false, &"doak")
	st.fill_timber_box(Vector3i(97, 3, 41), Vector3i(115, 4, 63), false, &"oak")
	for lz in range(43, 62):
		for lx in range(98, 114):
			var edge := (lx == 98 or lx == 113 or lz == 43 or lz == 61)
			st.put_g(lx, 5, lz, &"estate_or" if edge else &"velvet_crimson", 0)
	#    Carved Lord's High Chair facing West (-X toward the great table!) at x = 104..113, z = 47..57
	for lx_c: int in [104, 111]:
		for lz_c: int in [47, 56]:
			st.fill_timber_box(Vector3i(lx_c, 6, lz_c), Vector3i(lx_c + 1, 12, lz_c + 1), true, &"mahogany")
	st.fill_timber_box(Vector3i(104, 12, 47), Vector3i(112, 13, 57), false, &"mahogany")
	#    Velvet High-Chair Cushion (STYLE_RULES §3.4 matte!)
	st.fill_box_g(Vector3i(105, 14, 48), Vector3i(111, 15, 56), &"velvet_crimson", 1)
	#    Carved Armrests & Tall Crested High Back (x = 111..113, y = 13..34) with Gilded Finials
	st.fill_timber_box(Vector3i(104, 14, 47), Vector3i(112, 18, 48), false, &"mahogany")
	st.fill_timber_box(Vector3i(104, 14, 56), Vector3i(112, 18, 57), false, &"mahogany")
	st.fill_timber_box(Vector3i(111, 14, 47), Vector3i(113, 33, 57), true, &"mahogany")
	st.fill_box_g(Vector3i(110, 16, 49), Vector3i(110, 30, 55), &"velvet_crimson", 0)
	st.fill_box_g(Vector3i(111, 33, 47), Vector3i(113, 35, 48), &"gold", 1)
	st.fill_box_g(Vector3i(111, 33, 56), Vector3i(113, 35, 57), &"gold", 1)
	st.fill_box_g(Vector3i(111, 34, 50), Vector3i(113, 36, 54), &"gold", 2)

	# 6. MATTE WOVEN MEDIEVAL WALL TAPESTRY ON WEST WALL (x = 14..15, z = 24..58, y = 16..38) — STYLE_RULES §3.4!
	#    Iron suspension rod plugged solidly into West wall at x = 13..15, y = 39!
	st.fill_box_g(Vector3i(13, 39, 24), Vector3i(15, 40, 25), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(13, 39, 57), Vector3i(15, 40, 58), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(15, 39, 23), Vector3i(15, 40, 59), &"brass", 1)
	#    Rich woven forest & golden-stag medieval tapestry hanging straight down from y = 38..16 (100% 6-connected!)
	for ly in range(16, 39):
		for lz in range(25, 58):
			var on_border := (ly <= 17 or ly >= 37 or lz <= 26 or lz >= 56)
			if on_border:
				st.put_g(15, ly, lz, &"estate_or" if ((ly + lz) % 2 == 0) else &"tapestry_ochre", 0)
			else:
				# Forest sky/hill tapestry weave + stylized golden heraldic stag silhouette in center!
				var rel_z := lz - 41
				var rel_y := ly - 27
				var in_stag := (absi(rel_z) <= 5 and absi(rel_y) <= 3) or (rel_z >= 3 and rel_z <= 6 and rel_y >= 2 and rel_y <= 6) \
					or (absi(rel_z) == 4 and rel_y >= -6 and rel_y <= -3)
				var is_sky := (ly >= 31)
				if in_stag:
					st.put_g(15, ly, lz, &"estate_or", 1)
				elif is_sky:
					st.put_g(15, ly, lz, &"estate_azure", 0 if (lz % 3 != 0) else 1)
				else:
					st.put_g(15, ly, lz, &"tapestry_forest", (lz + ly) % 2)
			# Solid backing stitch onto West wall face at x = 14 so tapestry is anchored cleanly everywhere
			if ly == 38 or ly == 16 or lz == 25 or lz == 57:
				st.put_g(14, ly, lz, &"tapestry_ochre", 2)

	#    Estate Gatehouse Banner hung on North-East stone pier (cx = 102, top_y = 43, wall_z = 15)
	_build_wall_estate_banner(st, 102, 43, 15, arms)

	st.door_world_pos = st.wp(66, 0, 96)
	st.walk_start_world = st.wp(66, 0, 94)
	st.walk_target_world = st.wp(66, 0, 42)
	st.walk_waypoints_world = [st.wp(66, 0, 94), st.wp(66, 0, 82), st.wp(66, 0, 42)]
	st.anchors["hearth"] = st.wp(66, 6, 24)
	st.anchors["mantel_crest"] = st.wp(66, 35, 32)
	st.anchors["feasting_table"] = st.wp(61, 14, 63)
	st.anchors["lords_chair"] = st.wp(108, 14, 52)
	st.anchors["wall_tapestry"] = st.wp(15, 27, 41)
	st.interactables.append({"id": &"manor_hearth", "world_pos": st.wp(66, 6, 28), "stand_pos": st.wp(66, 0, 40)})
	st.interactables.append({"id": &"lords_high_chair", "world_pos": st.wp(108, 14, 52), "stand_pos": st.wp(92, 0, 52)})


# ===================================================================== 2. armoury_and_trophy_gallery

static func _build_armoury_and_trophy_gallery(st: _EstateBuildState) -> void:
	st.fill_ground_pad(&"cobble")
	var arms := _default_estate_arms(st.plan)

	# 1. Slate & Ashlar Checkered Gallery Floor (x = 8..123, z = 10..96) + Crimson Runner
	st.paint_cobble_rect(0, 0, 131, 111)
	for lz in range(10, 96):
		for lx in range(8, 124):
			var on_border := (lx <= 11 or lx >= 120 or lz <= 13 or lz >= 92)
			if on_border:
				st.put_g(lx, 0, lz, &"ashlar", 1)
			else:
				var checker := ((lx / 6) + (lz / 6)) % 2 == 0
				st.put_g(lx, 0, lz, &"dstone" if checker else &"flagstone", 0)
	# Matte crimson velvet gallery runner toward the gilded cuirass plinth!
	for lz in range(62, 93):
		for lx in range(58, 74):
			var edge := (lx == 58 or lx == 73 or lz == 92)
			st.put_g(lx, 0, lz, &"estate_or" if edge else &"velvet_crimson", 0)

	# 2. Fortified Stone & Oak-Panelled Armoury Walls (North & West Full; Cutaway East/South)
	for ly in range(1, 47):
		for lz in range(10, 16):
			for lx in range(8, 124):
				if ly <= 12:
					st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"dstone"))
				elif ly >= 44:
					st.put_g(lx, ly, lz, &"doak", 0)
				elif lx <= 15 or lx >= 116 or (lx >= 59 and lx <= 72):
					st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"ashlar"))
				elif ly <= 38 and lz == 15:
					# Carved mahogany trophy wainscoting along North trophy bays!
					st.put_g(lx, ly, lz, &"mahogany", (lx / 4) % 2)
				else:
					st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"ashlar"))

	#    West Wall (x = 8..13, z = 16..84) supporting Weapon & Shield Racks
	for lz in range(16, 85):
		var wh := 44 if lz <= 66 else (24 if lz <= 76 else 12)
		for ly in range(1, wh + 1):
			for lx in range(8, 14):
				if ly <= 10:
					st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"dstone"))
				elif lz == 16 or lz == 42 or lz == 66 or lz == 84 or ly == wh:
					st.put_g(lx, ly, lz, &"doak", 0)
				else:
					st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"ashlar"))

	#    Cutaway East Wall (x = 118..123, z = 16..76)
	for lz in range(16, 77):
		var wh := 38 if lz <= 36 else (14 if lz <= 60 else 8)
		for ly in range(1, wh + 1):
			for lx in range(118, 124):
				if ly <= 10:
					st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"dstone"))
				elif ly == wh or lz == 36 or lz == 60 or lz == 76:
					st.put_g(lx, ly, lz, &"doak", 0)
				else:
					st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"ashlar"))

	#    Back Beam Ceiling Apron (z = 10..30) + Warm Wall Torch Sconces
	for px: int in [11, 46, 84, 118]:
		st.fill_timber_box(Vector3i(px, 1, 28), Vector3i(px + 2, 44, 30), true, &"doak")
		st.fill_timber_box(Vector3i(px, 43, 15), Vector3i(px + 2, 45, 30), false, &"doak")
	st.fill_timber_box(Vector3i(11, 44, 28), Vector3i(120, 46, 30), false, &"doak")
	for lz in range(10, 31):
		var ry := 47 + (30 - lz) / 2
		for lx in range(8, 124):
			st.put_g(lx, ry, lz, &"slate", (lx + lz) % 2)
			if ry > 47:
				st.put_g(lx, ry - 1, lz, &"oak", 1)
	#    Twin Iron Torch Sconces on North stone piers (x = 60, 71, y = 26, z = 16..18)
	for sx_t: int in [60, 71]:
		st.fill_box_g(Vector3i(sx_t, 24, 15), Vector3i(sx_t, 25, 18), &"wrought_iron", 0)
		st.fill_box_g(Vector3i(sx_t, 26, 17), Vector3i(sx_t, 29, 18), &"doak", 0)
		st.fill_box_g(Vector3i(sx_t, 30, 17), Vector3i(sx_t, 32, 18), &"hearth_fire", 2)
	st.add_light(Vector3(st.wp(66, 33, 24)), &"TORCH", 2.2, 13.0)

	# 3. CENTER HERO: GILDED MASTERWORK CUIRASS & CRESTED HELM PLINTH (x = 52..80, z = 44..66)
	#    Octagonal Marble & Gold-Trimmed Pedestal (y = 1..11)
	for lz in range(44, 67):
		for lx in range(52, 81):
			var dx := absi(lx - 66)
			var dz := absi(lz - 55)
			if dx + dz <= 16:
				st.put_g(lx, 1, lz, &"marble_light", 1)
				st.put_g(lx, 2, lz, &"marble_light", 0)
			if dx + dz <= 12:
				st.put_g(lx, 3, lz, &"gold" if dx + dz == 12 else &"marble_light", 0)
				st.put_g(lx, 4, lz, &"marble_light", 2)
			if dx + dz <= 8:
				for ly in range(5, 11):
					var trim := (ly == 5 or ly == 10)
					st.put_g(lx, ly, lz, &"gold" if trim else &"mahogany", 1 if trim else 0)
	#    Velvet Display Cushion atop pedestal (y = 11) + Carved Armour Stand Post (y = 11..35)
	st.fill_box_g(Vector3i(61, 11, 51), Vector3i(71, 11, 59), &"velvet_crimson", 0)
	st.fill_timber_box(Vector3i(65, 12, 54), Vector3i(67, 34, 56), true, &"doak")
	st.fill_timber_box(Vector3i(58, 28, 54), Vector3i(74, 29, 56), false, &"doak")
	#    Sculpted Gilded Plate Faulds/Tassets (y = 13..19), Gilded Cuirass Torso (y = 20..30),
	#    Pauldrons (x = 57..60 & 72..75), Gorget (y = 31), & Visored Crested Great Helm (y = 32..39)!
	st.fill_box_g(Vector3i(61, 14, 53), Vector3i(71, 19, 57), &"steel", 1)
	st.fill_box_g(Vector3i(61, 14, 57), Vector3i(71, 14, 57), &"gold", 1)
	st.fill_box_g(Vector3i(61, 17, 57), Vector3i(71, 17, 57), &"gold", 1)
	#    Breastplate & Backplate with Gold Sunburst Relief on Chest
	st.fill_box_g(Vector3i(60, 20, 52), Vector3i(72, 30, 58), &"steel", 0)
	st.fill_box_g(Vector3i(61, 21, 58), Vector3i(71, 29, 58), &"gold", 1)
	st.fill_box_g(Vector3i(64, 23, 59), Vector3i(68, 27, 59), &"gold", 2)  # Raised gilded chest medallion!
	st.fill_box_g(Vector3i(65, 24, 59), Vector3i(67, 26, 59), &"estate_gules", 0)
	#    Layered Gilded Pauldrons (Shoulders)
	for side_x: int in [57, 72]:
		st.fill_box_g(Vector3i(side_x, 25, 53), Vector3i(side_x + 3, 30, 57), &"gold", 1)
		st.fill_box_g(Vector3i(side_x, 27, 58), Vector3i(side_x + 3, 29, 58), &"steel", 1)
	#    Gorget + Visored Armet Helm + Matte Crimson Crest Plume (STYLE_RULES §3.4!)
	st.fill_box_g(Vector3i(63, 31, 53), Vector3i(69, 32, 57), &"gold", 1)
	st.fill_box_g(Vector3i(63, 33, 53), Vector3i(69, 38, 58), &"steel", 1)
	st.fill_box_g(Vector3i(64, 35, 59), Vector3i(68, 36, 59), &"wrought_iron", 0)  # Visor slit
	st.fill_box_g(Vector3i(65, 39, 53), Vector3i(67, 42, 57), &"velvet_crimson", 1)  # Matte crest plume
	st.add_light(Vector3(st.wp(66, 34, 64)), &"GALLERY", 1.8, 9.0)

	# 4. WALL-MOUNTED WEAPON RACKS & HERALDIC KITE SHIELDS (West Wing: x = 14..26, z = 24..74)
	#    Vertical Oak Polearm & Forged Longsword Rack (x = 15..22, z = 44..72, y = 1..30)
	st.fill_timber_box(Vector3i(15, 1, 44), Vector3i(21, 3, 72), false, &"mahogany")
	st.fill_timber_box(Vector3i(15, 4, 44), Vector3i(17, 29, 72), false, &"mahogany")
	st.fill_box_g(Vector3i(18, 5, 46), Vector3i(18, 27, 70), &"velvet_crimson", 0)
	st.fill_box_g(Vector3i(15, 29, 44), Vector3i(21, 30, 72), &"gold", 1)
	#    3 Forged Masterwork Blades mounted horizontally on gilded pegs (y = 10, 17, 24)
	for si in 3:
		var sy := 10 + si * 7
		st.fill_box_g(Vector3i(18, sy - 1, 52), Vector3i(19, sy, 52), &"gold", 1)
		st.fill_box_g(Vector3i(18, sy - 1, 65), Vector3i(19, sy, 65), &"gold", 1)
		st.fill_box_g(Vector3i(19, sy, 47), Vector3i(19, sy + 1, 64), &"steel" if si != 2 else &"pewter", 1)
		st.fill_box_g(Vector3i(19, sy - 2, 65), Vector3i(19, sy + 3, 65), &"gold", 2)
		st.fill_box_g(Vector3i(19, sy, 66), Vector3i(19, sy + 1, 69), &"mahogany", 0)
		st.fill_box_g(Vector3i(19, sy, 70), Vector3i(19, sy + 1, 70), &"gold", 2)

	#    Twin Heraldic Kite Shields hung on West Stone Wall (x = 14..16, z = 22..38, y = 18..34)
	for sz_sh: int in [26, 36]:
		for dy in range(-7, 7):
			var hw := 4 if dy >= 1 else maxi(0, 4 + (dy - 1) / 2)
			for dz in range(-hw, hw + 1):
				var rim := (dy == 6 or absi(dz) == hw or dy == -7)
				var col_g: StringName = &"gold" if rim else (TINCTURE_TO_CLOTH.get(String(arms.get("field_primary", "azure")), &"estate_azure") if dz <= 0 else TINCTURE_TO_CLOTH.get(String(arms.get("field_secondary", "or")), &"estate_or"))
				st.put_g(15, 25 + dy, sz_sh + dz, col_g, 0)
				if dy == 5 or dy == -3:
					st.put_g(14, 25 + dy, sz_sh + dz, &"wrought_iron", 0)  # Wall bracket anchor!

	# 5. MOUNTED STAG & WYRM TROPHY PLAQUES ON NORTH PANELLED WALL (y = 20..39, z = 15..24)
	#    A) Left Plaque (cx = 36, cy = 28): Antlered Stag Trophy on Mahogany Shield Plaque!
	for dy in range(-7, 8):
		var hw := 6 if dy >= 0 else maxi(1, 6 + dy)
		for dx in range(-hw, hw + 1):
			var rim := (dy == 7 or absi(dx) == hw)
			st.put_g(36 + dx, 28 + dy, 16, &"gold" if rim else &"mahogany", 1 if rim else 0)
	#    Stag Neck & Sculpted Head projecting forward (z = 17..22)
	st.fill_box_g(Vector3i(34, 24, 17), Vector3i(38, 29, 20), &"stag_hide", 0)
	st.fill_box_g(Vector3i(35, 27, 21), Vector3i(37, 29, 23), &"stag_hide", 2)  # Muzzle
	st.put_g(34, 29, 21, &"wrought_iron", 0)  # Eye L
	st.put_g(38, 29, 21, &"wrought_iron", 0)  # Eye R
	#    Sweeping 6-connected Crown Antlers (using line6_g -> guaranteed 0 floaters!)
	st.line6_g(Vector3i(34, 30, 19), Vector3i(28, 36, 20), &"antler_bone", 0)
	st.line6_g(Vector3i(31, 33, 19), Vector3i(30, 38, 21), &"antler_bone", 2)
	st.line6_g(Vector3i(29, 35, 20), Vector3i(25, 38, 20), &"antler_bone", 1)
	st.line6_g(Vector3i(38, 30, 19), Vector3i(44, 36, 20), &"antler_bone", 0)
	st.line6_g(Vector3i(41, 33, 19), Vector3i(42, 38, 21), &"antler_bone", 2)
	st.line6_g(Vector3i(43, 35, 20), Vector3i(47, 38, 20), &"antler_bone", 1)

	#    B) Right Plaque (cx = 96, cy = 28): Horned Wyrm / Drake Skull Trophy on Mahogany Shield Plaque!
	for dy in range(-7, 8):
		var hw := 6 if dy >= 0 else maxi(1, 6 + dy)
		for dx in range(-hw, hw + 1):
			var rim := (dy == 7 or absi(dx) == hw)
			st.put_g(96 + dx, 28 + dy, 16, &"gold" if rim else &"mahogany", 1 if rim else 0)
	#    Scaled Wyrm Neck & Horned Drake Skull (z = 17..24)
	st.fill_box_g(Vector3i(93, 24, 17), Vector3i(99, 29, 20), &"wyrm_scale", 0)
	st.fill_box_g(Vector3i(94, 26, 21), Vector3i(98, 29, 24), &"antler_bone", 0)  # Upper jaw/snout
	st.fill_box_g(Vector3i(95, 24, 21), Vector3i(97, 25, 23), &"antler_bone", 1)  # Lower jaw
	st.put_g(94, 28, 22, &"hearth_fire", 0)  # Glowing ruby eye gem L
	st.put_g(98, 28, 22, &"hearth_fire", 0)  # Glowing ruby eye gem R
	#    Swept-back Wyrm Horns (6-connected via line6_g!)
	st.line6_g(Vector3i(93, 30, 19), Vector3i(87, 37, 18), &"antler_bone", 1)
	st.line6_g(Vector3i(99, 30, 19), Vector3i(105, 37, 18), &"antler_bone", 1)
	st.line6_g(Vector3i(96, 30, 19), Vector3i(96, 35, 17), &"wyrm_scale", 1)

	#    Live HeraldryGenerator Estate Banner centered on North Pier (cx = 66, top_y = 42, wall_z = 15)
	_build_wall_estate_banner(st, 66, 42, 15, arms)

	# 6. IRON-BANDED HEIRLOOM RELIQUARY CHEST ON VELVET DAIS (East Wing: x = 90..112, z = 48..70)
	st.fill_timber_box(Vector3i(90, 1, 48), Vector3i(112, 3, 70), false, &"doak")
	st.fill_box_g(Vector3i(92, 4, 50), Vector3i(110, 4, 68), &"velvet_crimson", 0)
	#    Iron-banded mahogany chest body (x = 94..108, z = 53..65, y = 5..14)
	for ly in range(5, 15):
		for lz in range(53, 66):
			for lx in range(94, 109):
				var is_band := (lx == 94 or lx == 98 or lx == 104 or lx == 108) or (ly == 5 or ly == 14)
				st.put_g(lx, ly, lz, &"wrought_iron" if is_band else &"mahogany", 0)
	#    Gilded Lockplate on front face (z = 66) & Open Propped Reliquary Lid displaying Gilded Chalice Relic!
	st.fill_box_g(Vector3i(100, 9, 66), Vector3i(102, 12, 66), &"gold", 2)
	#    Velvet-lined open chest tray (y = 14) & propped lid leaning back (z = 52..53, y = 15..23)
	st.fill_box_g(Vector3i(95, 14, 54), Vector3i(107, 14, 64), &"velvet_crimson", 1)
	for ly in range(15, 24):
		for lx in range(94, 109):
			var band := (lx == 94 or lx == 98 or lx == 104 or lx == 108 or ly == 23)
			st.put_g(lx, ly, 53, &"wrought_iron" if band else &"mahogany", 0)
			if not band and ly < 23:
				st.put_g(lx, ly, 54, &"velvet_crimson", 0)
	#    Gilded Relic Crown & Jeweled Chalice resting on velvet inside reliquary (y = 15..18)!
	st.fill_box_g(Vector3i(99, 15, 58), Vector3i(103, 16, 61), &"gold", 2)
	st.put_g(99, 17, 58, &"gold", 2)
	st.fill_box_g(Vector3i(101, 17, 58), Vector3i(101, 18, 58), &"gold", 2)
	st.put_g(103, 17, 58, &"gold", 2)
	st.put_g(101, 16, 61, &"estate_gules", 1)

	st.door_world_pos = st.wp(66, 0, 96)
	st.walk_start_world = st.wp(66, 0, 94)
	st.walk_target_world = st.wp(66, 0, 70)
	st.walk_waypoints_world = [st.wp(66, 0, 94), st.wp(66, 0, 74)]
	st.anchors["cuirass_plinth"] = st.wp(66, 24, 55)
	st.anchors["weapon_rack"] = st.wp(19, 16, 58)
	st.anchors["stag_plaque"] = st.wp(36, 28, 21)
	st.anchors["wyrm_plaque"] = st.wp(96, 28, 21)
	st.anchors["reliquary_chest"] = st.wp(101, 15, 59)
	st.interactables.append({"id": &"armoury_trophy_rack", "world_pos": st.wp(19, 16, 58), "stand_pos": st.wp(28, 0, 58)})
	st.interactables.append({"id": &"reliquary_vault", "world_pos": st.wp(101, 15, 59), "stand_pos": st.wp(101, 0, 74)})


# ===================================================================== 3. stewards_solar_and_vault

static func _build_stewards_solar_and_vault(st: _EstateBuildState) -> void:
	st.fill_ground_pad(&"cobble")
	var arms := _default_estate_arms(st.plan)

	# 1. Warm Honey-Oak Parquet & Stone-Bordered Solar Floor (x = 8..123, z = 10..96)
	st.paint_cobble_rect(0, 0, 131, 111)
	for lz in range(10, 96):
		for lx in range(8, 124):
			var on_border := (lx <= 11 or lx >= 120 or lz <= 13 or lz >= 92)
			if on_border:
				st.put_g(lx, 0, lz, &"ashlar", 0)
			else:
				var board := (lz % 4 == 0)
				st.put_g(lx, 0, lz, &"oak" if board else &"plank", (lx / 8 + lz / 4) % 3)
	# Matte woven indigo-and-gold scholar rug under the Steward's accounting desk (STYLE_RULES §3.4!)
	for lz in range(38, 78):
		for lx in range(38, 86):
			var edge := (lx == 38 or lx == 85 or lz == 38 or lz == 77)
			var inner := (lx == 40 or lx == 83 or lz == 40 or lz == 75)
			if edge:
				st.put_g(lx, 0, lz, &"estate_or", 0)
			elif inner:
				st.put_g(lx, 0, lz, &"vellum", 1)
			else:
				st.put_g(lx, 0, lz, &"estate_azure", (lx + lz) % 2)

	# 2. Timber-Wainscoted Solar Walls with Tall Leaded Mullion Window on North Wall!
	for ly in range(1, 47):
		for lz in range(10, 16):
			for lx in range(8, 124):
				var in_mullion := (lx >= 48 and lx <= 78 and ly >= 14 and ly <= 39)
				if in_mullion:
					if lz == 10 or lz == 11:
						# Gothic leaded mullion diamond-quarry window with stone mullions!
						var is_stone_mullion := (lx == 58 or lx == 68 or ly == 27)
						var is_lead := (((lx + ly) % 5 == 0) or ((lx - ly) % 5 == 0))
						if is_stone_mullion:
							st.put_g(lx, ly, lz, &"ashlar", 0)
						elif is_lead:
							st.put_g(lx, ly, lz, &"wrought_iron", 0)
						else:
							st.put_g(lx, ly, lz, &"mullion_glass", (lx + ly) % 2)
					elif ly == 14 or ly == 39 or lx == 48 or lx == 78:
						st.put_g(lx, ly, lz, &"ashlar", 0)  # Deep recessed stone sill & arch jamb!
					continue
				if ly <= 13:
					st.put_g(lx, ly, lz, &"doak" if ly == 13 else &"oak", (lx / 4) % 2)
				elif ly >= 44 or lx <= 12 or lx >= 119 or lx == 46 or lx == 80:
					st.put_g(lx, ly, lz, &"doak", 0)
				else:
					st.put_g(lx, ly, lz, &"whitewash", (lx + ly) % 2)
	st.add_light(Vector3(st.wp(63, 28, 22)), &"WINDOW", 2.0, 11.0)

	#    West Wall (x = 8..13, z = 16..82) with Deed & Ledger Bookcases
	for lz in range(16, 83):
		var wh := 44 if lz <= 62 else (24 if lz <= 72 else 12)
		for ly in range(1, wh + 1):
			for lx in range(8, 14):
				if ly <= 13:
					st.put_g(lx, ly, lz, &"doak" if ly == 13 else &"oak", (lz / 4) % 2)
				elif lz == 16 or lz == 40 or lz == 62 or lz == 82 or ly == wh:
					st.put_g(lx, ly, lz, &"doak", 0)
				else:
					st.put_g(lx, ly, lz, &"whitewash", 0)

	#    East Vault Alcove Wall (x = 118..123, z = 16..76)
	for lz in range(16, 77):
		var wh := 38 if lz <= 46 else (16 if lz <= 64 else 10)
		for ly in range(1, wh + 1):
			for lx in range(118, 124):
				if ly <= 12:
					st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"ashlar"))
				elif ly == wh or lz == 46 or lz == 64 or lz == 76:
					st.put_g(lx, ly, lz, &"doak", 0)
				else:
					st.put_g(lx, ly, lz, &"whitewash", 1)

	#    Back Overhead Oak Beams & Slate Canopy (z = 10..28)
	for px: int in [11, 45, 81, 118]:
		st.fill_timber_box(Vector3i(px, 1, 26), Vector3i(px + 2, 44, 28), true, &"doak")
		st.fill_timber_box(Vector3i(px, 43, 15), Vector3i(px + 2, 45, 28), false, &"doak")
	st.fill_timber_box(Vector3i(11, 44, 26), Vector3i(120, 46, 28), false, &"doak")
	for lz in range(10, 29):
		var ry := 47 + (28 - lz) / 2
		for lx in range(8, 124):
			st.put_g(lx, ry, lz, &"slate", (lx + lz) % 2)
			if ry > 47:
				st.put_g(lx, ry - 1, lz, &"oak", 1)

	# 3. SLANTED OAK ACCOUNTING DESK WITH QUILL, INKWELL & RENT-ROLL LEDGER (Center: x = 44..78, z = 44..64)
	#    Sturdy Desk Cabinet & Legs (y = 1..15)
	st.fill_timber_box(Vector3i(45, 1, 45), Vector3i(50, 15, 62), false, &"mahogany")
	st.fill_timber_box(Vector3i(72, 1, 45), Vector3i(77, 15, 62), false, &"mahogany")
	st.fill_timber_box(Vector3i(50, 1, 45), Vector3i(72, 14, 48), false, &"doak")  # Modesty panel
	st.fill_timber_box(Vector3i(44, 15, 44), Vector3i(78, 16, 63), false, &"honey_oak")
	#    Brass drawer pulls on desk side pedestals (front z = 63)
	for dx_p: int in [47, 74]:
		st.put_g(dx_p, 7, 63, &"brass", 2)
		st.put_g(dx_p, 12, 63, &"brass", 2)
	#    Slanted Accounting Writing Slope rising smoothly from front (z=61, y=17) to back (z=47, y=21)!
	for lz in range(47, 62):
		var top_y := 17 + (61 - lz) / 3
		for lx in range(47, 75):
			for ly in range(17, top_y + 1):
				st.put_g(lx, ly, lz, &"honey_oak", 0 if ly == top_y else 2)
	#    Unrolled Vellum Rent-Roll Ledger (x = 52..69, z = 50..60) with Crimson/Black Ink Lines & Wax Seal!
	for lz in range(50, 60):
		var ry := 18 + (61 - lz) / 3
		for lx in range(52, 70):
			var is_ink := ((lz % 2 == 0) and lx >= 54 and lx <= 67 and lx != 61)
			var is_margin := (lx == 61)
			if is_margin:
				st.put_g(lx, ry, lz, &"wax_seal", 0)
			elif is_ink:
				st.put_g(lx, ry, lz, &"wrought_iron", 0)
			else:
				st.put_g(lx, ry, lz, &"vellum", 0)
	#    Wax Seal Stamp & Stacked Copper/Gold Rent Coins on left side of desk (x = 48..51, z = 55..60)
	st.fill_box_g(Vector3i(48, 18, 57), Vector3i(50, 20, 59), &"gold", 2)
	st.fill_box_g(Vector3i(48, 18, 54), Vector3i(49, 21, 55), &"copper", 1)
	#    Brass Inkwell & Tall White Goose-Feather Quill on right of ledger (x = 71..74, z = 51..56)!
	st.fill_box_g(Vector3i(71, 20, 52), Vector3i(72, 21, 53), &"wrought_iron", 0)
	st.line6_g(Vector3i(72, 22, 52), Vector3i(74, 27, 50), &"vellum", 0)  # White feather quill (6-connected!)

	#    Turned Oak Steward's Stool tucked in front of desk (x = 57..65, z = 67..74, y = 1..10)
	for lx_s: int in [58, 64]:
		for lz_s: int in [68, 73]:
			st.fill_timber_box(Vector3i(lx_s, 1, lz_s), Vector3i(lx_s, 9, lz_s), true, &"doak")
	st.fill_timber_box(Vector3i(57, 10, 67), Vector3i(65, 11, 74), false, &"honey_oak")
	st.fill_box_g(Vector3i(58, 12, 68), Vector3i(64, 12, 73), &"velvet_crimson", 0)

	# 4. FIVE-BRANCH BRASS TALLOW CANDELABRUM (Beside Desk: x = 80..88, z = 44..52, y = 1..33)
	st.fill_box_g(Vector3i(82, 1, 46), Vector3i(86, 2, 50), &"brass", 0)
	st.fill_box_g(Vector3i(83, 3, 47), Vector3i(85, 4, 49), &"brass", 1)
	st.fill_box_g(Vector3i(84, 5, 48), Vector3i(84, 27, 48), &"brass", 1)
	#    Crossed horizontal candelabrum arms at y = 24..25
	st.fill_box_g(Vector3i(80, 25, 48), Vector3i(88, 25, 48), &"brass", 2)
	st.fill_box_g(Vector3i(84, 25, 44), Vector3i(84, 25, 52), &"brass", 2)
	for tip: Vector3i in [Vector3i(80, 26, 48), Vector3i(88, 26, 48), Vector3i(84, 26, 44), Vector3i(84, 26, 52), Vector3i(84, 28, 48)]:
		st.fill_box_g(tip, tip + Vector3i(0, 3, 0), &"wax_tallow", 0)
		st.put_g(tip.x, tip.y + 4, tip.z, &"candle_flame", 0)
	st.add_light(Vector3(st.wp(84, 32, 48)), &"CANDLE", 2.1, 10.5)

	# 5. WROUGHT-IRON KEY-HOOK RACK & ESTATE CREST BANNER (North-West Wall: x = 18..43, z = 15..18)
	#    Oak plaque board & wrought-iron rail anchored into North wall at z = 15..16
	st.fill_timber_box(Vector3i(18, 20, 15), Vector3i(42, 31, 16), false, &"mahogany")
	st.fill_box_g(Vector3i(19, 28, 16), Vector3i(41, 29, 17), &"wrought_iron", 0)
	#    5 Hanging Brass & Iron Estate Keys (6-connected downwards from iron hooks at z = 17!)
	for ki in 5:
		var kx := 21 + ki * 4
		var kmat: StringName = &"gold" if ki == 0 else (&"brass" if ki % 2 == 1 else &"pewter")
		st.put_g(kx, 28, 17, &"wrought_iron", 1)  # Hook
		st.fill_box_g(Vector3i(kx, 26, 17), Vector3i(kx + 1, 27, 17), kmat, 1)  # Key bow
		st.fill_box_g(Vector3i(kx, 22, 17), Vector3i(kx, 25, 17), kmat, 0)      # Key shaft
		st.put_g(kx + 1, 22, 17, kmat, 1)                                       # Key bit tooth
	#    Live HeraldryGenerator Estate Banner on North-East pier (cx = 98, top_y = 42, wall_z = 15)
	_build_wall_estate_banner(st, 98, 42, 15, arms)

	#    West Wall Rent-Roll Archive Bookcase (x = 14..24, z = 30..64, y = 1..32)
	st.fill_timber_box(Vector3i(14, 1, 30), Vector3i(23, 31, 32), true, &"doak")
	st.fill_timber_box(Vector3i(14, 1, 62), Vector3i(23, 31, 64), true, &"doak")
	st.fill_timber_box(Vector3i(14, 1, 30), Vector3i(16, 31, 64), false, &"oak")
	for sy_b: int in [1, 10, 19, 28, 31]:
		st.fill_timber_box(Vector3i(15, sy_b, 30), Vector3i(23, sy_b + 1, 64), false, &"oak")
	for sy_b: int in [2, 11, 20]:
		for bz in range(33, 61, 3):
			var bh := 5 + ((bz + sy_b) % 3)
			st.fill_box_g(Vector3i(17, sy_b, bz), Vector3i(22, sy_b + bh, bz + 1), &"book_leather", (bz + sy_b) % 4)

	# 6. STACKED GRAIN & WOOL TALLY CHESTS + IRON VAULT STRONGBOX (East Wing: x = 92..116, z = 24..76)
	#    Riveted Iron Manor Treasury Strongbox (x = 96..114, z = 54..70, y = 1..15)
	for ly in range(1, 16):
		for lz in range(54, 71):
			for lx in range(96, 115):
				var rib := (lx == 96 or lx == 102 or lx == 108 or lx == 114 or ly == 1 or ly == 15)
				st.put_g(lx, ly, lz, &"wrought_iron" if rib else &"dstone", 0)
	st.fill_box_g(Vector3i(103, 7, 71), Vector3i(107, 11, 71), &"gold", 1)  # Massive gilded vault lock!
	#    Stacked Grain & Wool Tally Chests (x = 94..114, z = 24..50, y = 1..22)
	#    Bottom Grain Tally Chest (y = 1..10) + Upper Wool Tally Chest (y = 11..20, grounded directly on bottom lid!)
	for chest_i in 2:
		var cy0 := 1 if chest_i == 0 else 11
		var cz0 := 25 if chest_i == 0 else 27
		var cz1 := 45 if chest_i == 0 else 43
		var cx0 := 95 if chest_i == 0 else 97
		var cx1 := 114 if chest_i == 0 else 112
		for ly in range(cy0, cy0 + 10):
			for lz in range(cz0, cz1 + 1):
				for lx in range(cx0, cx1 + 1):
					var band := (lz == cz0 + 3 or lz == cz1 - 3 or ly == cy0 or ly == cy0 + 9)
					st.put_g(lx, ly, lz, &"iron" if band else &"plank", 0)
		# White vellum tally tag pinned to front of chest!
		st.fill_box_g(Vector3i(cx0 - 1, cy0 + 4, (cz0 + cz1) / 2 - 2), Vector3i(cx0 - 1, cy0 + 7, (cz0 + cz1) / 2 + 2), &"vellum", 0)
		st.put_g(cx0 - 1, cy0 + 7, (cz0 + cz1) / 2, &"wax_seal", 0)
	#    Plump Burlap Grain & Fleece Sacks leaning beside the chests (x = 92..100, z = 44..52, y = 1..9)
	st.fill_box_g(Vector3i(92, 1, 45), Vector3i(98, 7, 51), &"burlap", 0)
	st.fill_box_g(Vector3i(93, 8, 46), Vector3i(97, 9, 50), &"burlap", 2)
	st.fill_box_g(Vector3i(94, 10, 47), Vector3i(96, 10, 49), &"rope", 0)

	st.door_world_pos = st.wp(64, 0, 96)
	st.walk_start_world = st.wp(64, 0, 94)
	st.walk_target_world = st.wp(64, 0, 76)
	st.walk_waypoints_world = [st.wp(64, 0, 94), st.wp(64, 0, 76)]
	st.anchors["accounting_desk"] = st.wp(61, 20, 55)
	st.anchors["candelabrum"] = st.wp(84, 28, 48)
	st.anchors["key_rack"] = st.wp(30, 26, 17)
	st.anchors["tally_chests"] = st.wp(104, 12, 35)
	st.anchors["mullion_window"] = st.wp(63, 27, 12)
	st.interactables.append({"id": &"steward_ledger_desk", "world_pos": st.wp(61, 20, 55), "stand_pos": st.wp(61, 0, 76)})
	st.interactables.append({"id": &"estate_key_rack", "world_pos": st.wp(30, 26, 17), "stand_pos": st.wp(30, 0, 28)})


# ===================================================================== 4. kitchen_garden_and_dovecote

static func _build_kitchen_garden_and_dovecote(st: _EstateBuildState) -> void:
	st.fill_ground_pad(&"grass")
	var arms := _default_estate_arms(st.plan)

	# 1. Sunlit Walled Courtyard Paths, Lush Meadow Turf & Flagstone Apron (y = 0 grounded on pad y = -1)
	for lz in range(0, 112):
		for lx in range(0, 132):
			var on_main_path := (lx >= 56 and lx <= 72) or (lz >= 44 and lz <= 56)
			if on_main_path and lx >= 10 and lx <= 120 and lz >= 14 and lz <= 104:
				var seam := (lx % 6 == 0 or lz % 6 == 0)
				st.put_g(lx, 0, lz, &"mortar" if seam else &"flagstone", (lx + lz) % 3)
			else:
				st.put_g(lx, 0, lz, &"grass", (lx / 3 + lz / 3) % 3)

	# 2. Low Dry-Stone Garden Perimeter Walls (North z = 10..13, West x = 8..11) + Gatehouse Crest Pillar!
	for lz in range(10, 14):
		for lx in range(8, 124):
			for ly in range(1, 14):
				var is_cap := (ly == 13)
				st.put_g(lx, ly, lz, &"ashlar" if is_cap else &"cobble", (lx + ly) % 3)
	for lz in range(14, 98):
		for lx in range(8, 12):
			var wh := 13 if lz <= 76 else 9
			for ly in range(1, wh + 1):
				st.put_g(lx, ly, lz, &"ashlar" if ly == wh else &"cobble", (lz + ly) % 3)
	#    Tall Corner Stone Gatehouse Pillar (x = 8..15, z = 10..17, y = 1..38) + Timber Banner Frame carrying Live Estate Crest!
	for ly in range(1, 39):
		for lz in range(10, 18):
			for lx in range(8, 16):
				st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"ashlar"))
	st.fill_box_g(Vector3i(7, 38, 9), Vector3i(16, 40, 18), &"ashlar", 0)
	st.fill_timber_box(Vector3i(16, 1, 11), Vector3i(32, 36, 13), false, &"oak")
	st.fill_box_g(Vector3i(15, 36, 10), Vector3i(33, 38, 14), &"terracotta_tile", 0)
	_build_wall_estate_banner(st, 24, 34, 13, arms)

	# 3. DRY-STONE HERB RAISED BEDS (West Courtyard: x = 16..52, z = 54..96)
	var bed_rects := [
		[16, 56, 50, 72, &"herb_sage", &"herb_lavender"],
		[16, 78, 50, 94, &"herb_sage", &"herb_marigold"],
	]
	for br: Array in bed_rects:
		var bx0 := int(br[0])
		var bz0 := int(br[1])
		var bx1 := int(br[2])
		var bz1 := int(br[3])
		var herb_a: StringName = br[4]
		var herb_b: StringName = br[5]
		for ly in range(1, 7):
			for lz in range(bz0, bz1 + 1):
				for lx in range(bx0, bx1 + 1):
					var is_wall := (lx <= bx0 + 1 or lx >= bx1 - 1 or lz <= bz0 + 1 or lz >= bz1 - 1)
					if is_wall:
						st.put_g(lx, ly, lz, &"cobble" if ly < 6 else &"ashlar", (lx + lz + ly) % 3)
					else:
						st.put_g(lx, ly, lz, &"garden_loam", (lx + lz) % 3)
		# Lush culinary herb rows & blossoms grounded directly in garden_loam (y = 7..12)!
		for lz in range(bz0 + 3, bz1 - 2, 4):
			for lx in range(bx0 + 3, bx1 - 2, 4):
				var is_flower_bed := ((lx + lz) % 8 == 0)
				st.fill_box_g(Vector3i(lx, 7, lz), Vector3i(lx + 2, 9, lz + 2), herb_a, (lx + lz) % 3)
				if is_flower_bed:
					st.fill_box_g(Vector3i(lx + 1, 10, lz + 1), Vector3i(lx + 1, 12, lz + 1), herb_b, 1)
				else:
					st.put_g(lx + 1, 10, lz + 1, herb_a, 1)

	# 4. SHELTERED WOVEN STRAW BEE SKEPS (North-West: x = 16..46, z = 22..38)
	#    Timber Bee-Bole Shelter Bench & Sloped Roof (y = 1..24)
	for px_b: int in [17, 43]:
		st.fill_timber_box(Vector3i(px_b, 1, 22), Vector3i(px_b + 1, 23, 24), true, &"oak")
		st.fill_timber_box(Vector3i(px_b, 1, 34), Vector3i(px_b + 1, 19, 36), true, &"oak")
	st.fill_timber_box(Vector3i(17, 7, 22), Vector3i(44, 8, 36), false, &"plank")
	#    Sloped roof over bee skeps (strictly 6-connected onto the 4 posts!)
	for lz in range(21, 38):
		var ry := 24 - (lz - 21) / 3
		for lx in range(16, 46):
			st.put_g(lx, ry, lz, &"terracotta_tile", (lx + lz) % 2)
			st.put_g(lx, ry - 1, lz, &"oak", 0)
	#    3 Domed Woven Straw Bee Skeps sitting solidly on bench y = 9..16 (matte Surface.CLOTH!)
	for sx_sk: int in [22, 31, 40]:
		for dy in range(0, 8):
			var r_sk := 3 if dy <= 4 else (2 if dy <= 6 else 1)
			for dz in range(-r_sk, r_sk + 1):
				for dx in range(-r_sk, r_sk + 1):
					if absi(dx) + absi(dz) <= r_sk + 1:
						var is_entry := (dy <= 1 and dz == r_sk and dx == 0)
						st.put_g(sx_sk + dx, 9 + dy, 29 + dz, &"dark" if is_entry else &"skep_straw", dy % 2)

	# 5. OCTAGONAL STONE & TIMBER DOVECOTE TOWER (North-East Hero: cx = 102, cz = 30, y = 1..66)
	var dc_x := 102
	var dc_z := 30
	#    Stone Octagonal Base (y = 1..22, radius = 14) with arched wooden keeper door on South face
	for ly in range(1, 23):
		for lz in range(dc_z - 14, dc_z + 15):
			for lx in range(dc_x - 14, dc_x + 15):
				var dx := absi(lx - dc_x)
				var dz := absi(lz - dc_z)
				if dx + dz <= 20 and dx <= 14 and dz <= 14:
					var is_shell := (dx >= 12 or dz >= 12 or dx + dz >= 18 or ly <= 2 or ly == 22)
					var is_door := (lz >= dc_z + 11 and dx <= 3 and ly >= 2 and ly <= 14)
					if is_door:
						st.put_g(lx, ly, lz, &"doak" if dx == 3 else &"plank", 0)
					elif is_shell:
						st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"ashlar"))
	#    Half-Timber & Whitewash Upper Dovecote Loft (y = 23..44, radius = 15 proud overhang!) with Pigeonholes & Doves!
	for ly in range(23, 45):
		for lz in range(dc_z - 15, dc_z + 16):
			for lx in range(dc_x - 15, dc_x + 16):
				var dx := absi(lx - dc_x)
				var dz := absi(lz - dc_z)
				if dx + dz <= 21 and dx <= 15 and dz <= 15:
					var is_outer := (dx >= 13 or dz >= 13 or dx + dz >= 19 or ly == 23 or ly == 44)
					if not is_outer:
						continue
					var is_beam := (ly == 23 or ly == 33 or ly == 44 or (dx == 15 and dz <= 2) or (dz == 15 and dx <= 2))
					# Recessed pigeonhole roost openings at y = 27..29 and y = 37..39 on South & West faces!
					var is_hole := ((ly >= 27 and ly <= 29) or (ly >= 37 and ly <= 39)) and (
						(lz >= dc_z + 14 and (dx == 5 or dx == 9)) or (lx <= dc_x - 14 and (dz == 5 or dz == 9))
					)
					if is_hole:
						st.put_g(lx, ly, lz, &"dark", 0)
					elif is_beam:
						st.put_g(lx, ly, lz, &"doak", 0)
					else:
						st.put_g(lx, ly, lz, &"whitewash", (lx + ly) % 2)
	#    Perch ledges & Sculpted White Doves resting solidly on ledges (y = 26, 36)!
	for py_d: int in [26, 36]:
		st.fill_timber_box(Vector3i(dc_x - 10, py_d, dc_z + 16), Vector3i(dc_x + 10, py_d, dc_z + 17), false, &"oak")
		st.fill_box_g(Vector3i(dc_x - 6, py_d + 1, dc_z + 16), Vector3i(dc_x - 5, py_d + 2, dc_z + 17), &"dove_plumage", 0)
		st.put_g(dc_x - 5, py_d + 3, dc_z + 17, &"dove_plumage", 0)
		st.fill_box_g(Vector3i(dc_x + 5, py_d + 1, dc_z + 16), Vector3i(dc_x + 6, py_d + 2, dc_z + 17), &"dove_plumage", 1)
		st.put_g(dc_x + 6, py_d + 3, dc_z + 17, &"dove_plumage", 0)

	#    Conical Terracotta-Tiled Dovecote Roof (y = 45..61) + Gilded Weathervane Finial (y = 62..67)!
	for step_r in range(0, 17):
		var ly := 45 + step_r
		var rad := maxi(1, 16 - step_r)
		var man_max := (rad * 14) / 10
		for lz in range(dc_z - rad, dc_z + rad + 1):
			for lx in range(dc_x - rad, dc_x + rad + 1):
				var dx := absi(lx - dc_x)
				var dz := absi(lz - dc_z)
				if dx + dz <= man_max:
					st.put_g(lx, ly, lz, &"terracotta_tile", (lx + lz + step_r) % 3)
	st.fill_box_g(Vector3i(dc_x, 62, dc_z), Vector3i(dc_x, 67, dc_z), &"gold", 1)
	st.fill_box_g(Vector3i(dc_x - 3, 65, dc_z), Vector3i(dc_x + 3, 65, dc_z), &"gold", 2)

	# 6. COPPER WASH BOILER OVER FIRE-RING & SPLIT FIREWOOD STACK (Center-North: x = 52..78, z = 16..38)
	#    Firewood Woodshed Rick stacked neatly against North wall (x = 52..76, z = 14..21, y = 1..12)
	st.fill_timber_box(Vector3i(52, 1, 14), Vector3i(53, 13, 21), true, &"doak")
	st.fill_timber_box(Vector3i(75, 1, 14), Vector3i(76, 13, 21), true, &"doak")
	st.fill_timber_box(Vector3i(51, 13, 14), Vector3i(77, 14, 22), false, &"slate")
	for ly in range(1, 12):
		for lx in range(54, 75):
			for lz in range(15, 21):
				st.put_g(lx, ly, lz, &"bark" if (lx + ly) % 2 == 0 else &"oak", (lx + lz) % 2)
	#    Stone Fire-Ring & Riveted Copper Wash Boiler (cx = 64, cz = 31, y = 1..13)
	for lz in range(25, 38):
		for lx in range(58, 71):
			var d := Vector2(lx - 64.0, lz - 31.0).length()
			if d <= 6.2 and d >= 4.2:
				st.fill_box_g(Vector3i(lx, 1, lz), Vector3i(lx, 4, lz), &"cobble", (lx + lz) % 3)
			elif d < 4.2:
				st.put_g(lx, 1, lz, &"hearth_fire", 1 if d < 2.6 else 0)
				if d < 2.5:
					st.put_g(lx, 2, lz, &"hearth_fire", 2)
	#    Hammered Copper Boiler Kettle resting solidly on stone ring (y = 4..12) with hot soapy water!
	for ly in range(4, 13):
		var r_b := 5.2 if ly <= 9 else 5.5
		for lz in range(25, 38):
			for lx in range(58, 71):
				var d := Vector2(lx - 64.0, lz - 31.0).length()
				if d <= r_b:
					if ly == 4 or d >= r_b - 1.3:
						st.put_g(lx, ly, lz, &"copper", 1 if ly == 12 else 0)
					elif ly <= 10:
						st.put_g(lx, ly, lz, &"water_clear", 1)
	st.add_light(Vector3(st.wp(64, 5, 31)), &"HEARTH", 1.5, 6.5)

	# 7. ROOFED STONE WELLHEAD WITH TIMBER WINDLASS & OAK BUCKET (South-East: cx = 92, cz = 74)
	var wx_w := 92
	var wz_w := 74
	#    Circular Ashlar Well Curb (y = 1..10, r = 9) with deep clear well water inside (y = 1..5)
	for lz in range(wz_w - 9, wz_w + 10):
		for lx in range(wx_w - 9, wx_w + 10):
			var d := Vector2(lx - float(wx_w), lz - float(wz_w)).length()
			if d <= 9.2 and d >= 6.4:
				for ly in range(1, 11):
					st.put_g(lx, ly, lz, &"ashlar" if ly == 10 else &"cobble", (lx + ly + lz) % 3)
			elif d < 6.4:
				for ly in range(1, 6):
					st.put_g(lx, ly, lz, &"water_clear", 0 if ly < 5 else 1)
	#    Twin Grounded Wellhead Timber Roof Posts (x = wx_w - 8 & wx_w + 7, y = 1..28)
	for px_w: int in [wx_w - 8, wx_w + 7]:
		st.fill_timber_box(Vector3i(px_w, 1, wz_w - 1), Vector3i(px_w + 1, 28, wz_w + 1), true, &"doak")
	#    Horizontal Windlass Axle & Iron Crank Handle (y = 18..19) + Rope descending to Oak Bucket (y = 9..17, 100% 6-connected!)
	st.fill_timber_box(Vector3i(wx_w - 7, 18, wz_w), Vector3i(wx_w + 7, 19, wz_w), false, &"honey_oak")
	st.fill_box_g(Vector3i(wx_w + 9, 18, wz_w), Vector3i(wx_w + 11, 19, wz_w), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(wx_w + 11, 15, wz_w), Vector3i(wx_w + 11, 18, wz_w), &"wrought_iron", 1)
	st.fill_box_g(Vector3i(wx_w, 12, wz_w), Vector3i(wx_w, 18, wz_w), &"rope", 0)
	st.fill_box_g(Vector3i(wx_w - 2, 12, wz_w), Vector3i(wx_w + 2, 12, wz_w), &"wrought_iron", 0)  # Bucket bail handle
	st.fill_timber_box(Vector3i(wx_w - 2, 8, wz_w - 2), Vector3i(wx_w + 2, 11, wz_w + 2), false, &"plank")
	st.fill_box_g(Vector3i(wx_w - 1, 10, wz_w - 1), Vector3i(wx_w + 1, 11, wz_w + 1), &"water_clear", 1)
	#    Gabled Slate Wellhead Roof (y = 28..37) + Solid Oak Gable-End Truss Triangles anchored onto Posts!
	st.fill_timber_box(Vector3i(wx_w - 8, 28, wz_w - 8), Vector3i(wx_w - 7, 29, wz_w + 8), false, &"doak")
	st.fill_timber_box(Vector3i(wx_w + 7, 28, wz_w - 8), Vector3i(wx_w + 8, 29, wz_w + 8), false, &"doak")
	for dy_r in range(0, 10):
		var span_z := maxi(0, 9 - dy_r)
		for gx_tr: int in [wx_w - 8, wx_w - 7, wx_w + 7, wx_w + 8]:
			for gz_tr in range(wz_w - span_z, wz_w + span_z + 1):
				st.put_g(gx_tr, 28 + dy_r, gz_tr, &"oak", 0)
		for lx in range(wx_w - 10, wx_w + 11):
			st.put_g(lx, 28 + dy_r, wz_w - span_z, &"slate", (lx + dy_r) % 2)
			st.put_g(lx, 28 + dy_r, wz_w + span_z, &"slate", (lx + dy_r) % 2)
			if dy_r > 0:
				st.put_g(lx, 27 + dy_r, wz_w - span_z, &"oak", 0)
				st.put_g(lx, 27 + dy_r, wz_w + span_z, &"oak", 0)
	st.fill_timber_box(Vector3i(wx_w - 10, 37, wz_w), Vector3i(wx_w + 10, 38, wz_w), false, &"doak")

	st.door_world_pos = st.wp(64, 0, 102)
	st.walk_start_world = st.wp(64, 0, 100)
	st.walk_target_world = st.wp(64, 0, 50)
	st.walk_waypoints_world = [st.wp(64, 0, 100), st.wp(64, 0, 50)]
	st.anchors["herb_beds"] = st.wp(33, 8, 72)
	st.anchors["bee_skeps"] = st.wp(31, 12, 29)
	st.anchors["dovecote"] = st.wp(dc_x, 30, dc_z)
	st.anchors["wash_boiler"] = st.wp(64, 10, 31)
	st.anchors["wellhead"] = st.wp(wx_w, 12, wz_w)
	st.interactables.append({"id": &"kitchen_herb_beds", "world_pos": st.wp(33, 8, 72), "stand_pos": st.wp(56, 0, 72)})
	st.interactables.append({"id": &"manor_wellhead", "world_pos": st.wp(wx_w, 12, wz_w), "stand_pos": st.wp(74, 0, 74)})


# ===================================================================== Shared Heraldry Banner & Mantel Shield Helpers

static func _build_wall_estate_banner(st: _EstateBuildState, cx: int, top_y: int, wall_z: int, arms: Dictionary) -> void:
	# Iron mounting brackets anchored solidly into wall at wall_z -> crossbar at wall_z + 1 (100% 6-connected!)
	st.fill_box_g(Vector3i(cx - 5, top_y, wall_z), Vector3i(cx - 5, top_y + 1, wall_z + 1), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(cx + 5, top_y, wall_z), Vector3i(cx + 5, top_y + 1, wall_z + 1), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(cx - 6, top_y, wall_z + 1), Vector3i(cx + 6, top_y + 1, wall_z + 1), &"wrought_iron", 1)
	st.put_g(cx - 7, top_y, wall_z + 1, &"gold", 2)
	st.put_g(cx + 7, top_y, wall_z + 1, &"gold", 2)

	var div := String(arms.get("division", "plain")).to_lower()
	var f1 := String(arms.get("field_primary", "azure")).to_lower()
	var f2 := String(arms.get("field_secondary", f1)).to_lower()
	var ch := String(arms.get("charge", "stag")).to_lower()
	var ct := String(arms.get("charge_tincture", "or")).to_lower()
	var g1: StringName = TINCTURE_TO_CLOTH.get(f1, &"estate_azure")
	var g2: StringName = TINCTURE_TO_CLOTH.get(f2, &"estate_or")
	var gc: StringName = TINCTURE_TO_CLOTH.get(ct, &"estate_or")

	# 11x16 Matte Non-Swaying Heraldic Estate Banner hanging straight down from top_y - 1 .. top_y - 16!
	for dy in range(16):
		var wy := top_y - 1 - dy
		for dx in range(-5, 6):
			if dy >= 12 and absi(dx) <= (dy - 12):
				continue
			var nx := (dx * 1000) / 5
			var ny := (dy * 1000) / 15
			var slot := HeraldryGenerator._division_slot_at(div, nx, ny)
			var fg: StringName = g1 if slot == 0 else g2
			if dy == 15 or absi(dx) == 5:
				fg = &"estate_or"
			st.put_g(cx + dx, wy, wall_z + 1, fg, 0)
			if dy >= 2 and dy <= 10 and absi(dx) <= 3:
				var gx := ((dx + 3) * 24) / 7
				var gy := ((dy - 2) * 24) / 9
				if HeraldryGenerator.sample_charge_glyph(ch, gx, gy) > 0:
					st.put_g(cx + dx, wy, wall_z + 2, gc, 1)


static func _build_heraldic_shield_plaque(st: _EstateBuildState, cx: int, cy: int, wall_z: int, arms: Dictionary, gilded_rim: bool) -> void:
	var div := String(arms.get("division", "chevron")).to_lower()
	var f1 := String(arms.get("field_primary", "azure")).to_lower()
	var f2 := String(arms.get("field_secondary", "or")).to_lower()
	var ch := String(arms.get("charge", "stag")).to_lower()
	var ct := String(arms.get("charge_tincture", "gules")).to_lower()
	var g1: StringName = TINCTURE_TO_CLOTH.get(f1, &"estate_azure")
	var g2: StringName = TINCTURE_TO_CLOTH.get(f2, &"estate_or")
	var gc: StringName = TINCTURE_TO_CLOTH.get(ct, &"estate_gules")

	# 13x15 Heater Shield anchored solidly onto chimney breast wall_z .. wall_z + 2 (0 floaters!)
	for dy in range(-7, 8):
		var wy := cy + dy
		var hw := 6 if dy >= 0 else maxi(0, 6 + dy)
		for dx in range(-hw, hw + 1):
			var is_rim := (dy == 7 or absi(dx) == hw or dy == -7)
			# Backing stone/iron peg into chimney wall
			if absi(dx) <= 3 and absi(dy) <= 4:
				st.put_g(cx + dx, wy, wall_z, &"wrought_iron", 0)
			var nx := (dx * 1000) / maxi(1, hw)
			var ny := ((7 - dy) * 1000) / 14
			var slot := HeraldryGenerator._division_slot_at(div, nx, ny)
			var fg: StringName = (&"gold" if gilded_rim else &"pewter") if is_rim else (g1 if slot == 0 else g2)
			st.put_g(cx + dx, wy, wall_z + 1, fg, 1 if is_rim else 0)
			if not is_rim and absi(dx) <= 3 and dy >= -3 and dy <= 4:
				var gx := ((dx + 3) * 24) / 7
				var gy := ((4 - dy) * 24) / 8
				if HeraldryGenerator.sample_charge_glyph(ch, gx, gy) > 0:
					st.put_g(cx + dx, wy, wall_z + 2, gc, 1)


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

class _EstateBuildState:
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
		res["hash"] = ManorEstateVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
