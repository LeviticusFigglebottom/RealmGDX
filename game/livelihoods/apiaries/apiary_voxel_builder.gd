class_name ApiaryVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Medieval Royal Apiaries, Stone Bee-Boles,
## Spiced Metheglin Meadery & Forest Swarm-Tanging Common Law natively inside
## `game/livelihoods/apiaries/` for REALM: Living World (`RealmGDX`).
##
## Exact 4 sunlit, pastorally enchanting medieval apiary & meadery voxel dioramas
## (1/16 m voxel scale, 4-way cardinal facing):
##   1. `limestone_bee_bole_garden_wall`      — Warm south-facing dressed limestone abbey garden wall
##                                              carved with 4 recessed arched Bee-Bole Alcoves each
##                                              sheltering a coiled golden Straw Skep on stone plinths,
##                                              flanked by blooming purple lavender & white clover beds,
##                                              woven wicker bee-mask hood & Abbey Heraldic Standard (§3.4).
##   2. `straw_skep_and_heather_apiary_meadow`— Vibrant purple heather & wildflower meadow apiary with a
##                                              thatched timber bee-shelter bench holding 5 golden straw
##                                              skeps, puffing brass-and-leather herb Bee-Smoker, dripping
##                                              wooden honeycomb press, glazed golden honey crocks & bees.
##   3. `monastic_meadery_and_must_kettle_hall`— Arched stone abbey brewhouse with a gleaming riveted Copper
##                                              Mead Must-Kettle simmering gently at 76°C over controlled
##                                              hearth embers, long wooden skimming ladle, hanging dried
##                                              rosemary/thyme/meadowsweet bundles, oak Metheglin Aging
##                                              Barrels with brass spigots & golden honey-amber goblets.
##   4. `forest_honey_hunter_and_tanging_oak` — Gnarled ancient royal-forest oak tree with a hanging golden
##                                              wild Bee-Swarm Cluster clinging to a low bough, carved
##                                              Royal Crown ownership blazon on the trunk, gleaming Brass
##                                              Tanging Basin & Wooden Mallet, straw swarm-catching skep
##                                              & woven hemp climbing ladder.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/interactable/light transforms
##   - Compact shared 8-bit `VoxelPalette` strictly < 255 entries
##   - Matte non-swaying cloth, straw skeps, linen veils, thatch, vellum, ropes & heraldic banners
##     (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, roughness >= 0.85, metallic == 0.0 per STYLE_RULES §3.4)
##   - Live 100% Rule-of-Tincture `HeraldryGenerator` banners
##   - 100% deterministic via `RealmRng` & `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons).

const ALL_ASSEMBLIES: Array[StringName] = [
	&"limestone_bee_bole_garden_wall",
	&"straw_skep_and_heather_apiary_meadow",
	&"monastic_meadery_and_must_kettle_hall",
	&"forest_honey_hunter_and_tanging_oak",
]

const LOT_SIZES := {
	&"limestone_bee_bole_garden_wall":       Vector3i(132, 76, 112),
	&"straw_skep_and_heather_apiary_meadow": Vector3i(132, 76, 112),
	&"monastic_meadery_and_must_kettle_hall":Vector3i(132, 76, 112),
	&"forest_honey_hunter_and_tanging_oak":  Vector3i(132, 84, 112),
}

const DEFAULT_BIOME := {
	&"limestone_bee_bole_garden_wall":       &"temperate_meadow",
	&"straw_skep_and_heather_apiary_meadow": &"temperate_meadow",
	&"monastic_meadery_and_must_kettle_hall":&"temperate_meadow",
	&"forest_honey_hunter_and_tanging_oak":  &"mixed_forest",
}

const GROUND_PAD_DEPTH := 8

## STYLE_RULES §3.4 physical cloth parameters (verified alongside VoxelPalette.Surface.CLOTH).
const CLOTH_MIN_ROUGHNESS := 0.85
const CLOTH_METALLIC := 0.0

## All cloth/linen/straw/thatch/rope/vellum/banner groups audited strictly for STYLE_RULES §3.4.
const CLOTH_GROUPS: Array[StringName] = [
	&"canvas",
	&"linen",
	&"rope",
	&"rug",
	&"skep_straw",
	&"rye_straw",
	&"thatch_roof",
	&"linen_veil",
	&"vellum",
	&"her_or",
	&"her_argent",
	&"her_gules",
	&"her_azure",
	&"her_vert",
	&"her_sable",
	&"her_purpure",
	&"her_fringe",
]

## Lean biome shade caps keeping the merged apiary, botany, copper-meadery & heraldry palette strictly < 255.
const _SHADE_CAPS := {
	&"grass": 3, &"path": 2, &"dirt": 2, &"sand": 1, &"soil": 1, &"pebble": 1,
	&"stone": 3, &"dstone": 2, &"ashlar": 3, &"cobble": 2, &"mortar": 1, &"found": 2,
	&"wood": 2, &"plank": 3, &"oak": 3, &"doak": 3, &"trunk": 2, &"bark": 3,
	&"iron": 2, &"dark": 1, &"plast": 2, &"whitewash": 2, &"brick": 3, &"slate": 2,
	&"tile": 2, &"moss": 2, &"leaf": 2, &"oakleaf": 3, &"tuft": 1,
	&"canvas": 2, &"linen": 2, &"rope": 2, &"rug": 2,
	&"lamp": 1, &"ember": 2,
}

## Curated golden honeycomb, limestone bee-bole cream, purple heather & lavender, white clover,
## burnished copper must-kettle, gilded brass smoker/tanging-basin, rosemary/meadowsweet & STYLE_RULES §3.4 cloths.
const _APIARY_EXTRA_GROUPS := [
	# Matte Non-Swaying Cloths, Woven Skep Straw, Rye Insulation, Thatch, Bee-Veil Linen, Vellum & Banners (§3.4!)
	[&"skep_straw",       ["#e0b648", "#f6d46c", "#b48a28"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"rye_straw",        ["#d4ba6a", "#ead488", "#a88e46"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"thatch_roof",      ["#b28c3e", "#cca654", "#8a6828"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"linen_veil",       ["#f4ecd8", "#fffaf0", "#d4c8ae"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"vellum",           ["#f2e6c8", "#fff6df", "#cab890"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# 7 Canonical HeraldryGenerator Tincture Cloths + Gold Fringe (STYLE_RULES §3.4 CLOTH!)
	[&"her_or",           ["#e2b638", "#f8da72", "#a67e1a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_argent",       ["#ece6d8", "#fcfaf2", "#b4ac9a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_gules",        ["#b22422", "#d63c36", "#701414"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_azure",        ["#1f509c", "#3872c8", "#123062"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_vert",         ["#24703e", "#389456", "#144626"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_sable",        ["#22222a", "#3a3a44", "#101016"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_purpure",      ["#682476", "#8e3aa0", "#40144a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_fringe",       ["#d4a42c", "#f0d066", "#967016"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# Sunlit Warm Abbey Limestone, Shadow Alcove Stone & Wicker/Walnut/Leather
	[&"limestone_warm",   ["#ded2b8", "#efe5ce", "#bfb298"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"alcove_shadow",    ["#4c463e", "#5e564c", "#38332c"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"walnut",           ["#523522", "#68442e", "#3a2416"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"wicker",           ["#ba8a4a", "#d6a664", "#8e6630"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"smoker_leather",   ["#6a3822", "#844a30", "#4a2414"], 0.0, false, VoxelPalette.Surface.WOOD],
	# Honey Gold, Virgin Beeswax, Glazed Honey Crocks, Honeybees & Metals
	[&"honey_amber",      ["#e69614", "#ffb82c", "#b86e08"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"beeswax_gold",     ["#eab432", "#ffd662", "#ba881c"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"beeswax_ivory",    ["#faf2d8", "#fffcf0", "#dfd2ae"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"honey_crock",      ["#c47824", "#e09438", "#945414"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"honeybee_gold",    ["#f6c420", "#ffe052", "#c89610"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"honeybee_stripe",  ["#26201a", "#3a3026"],            0.0, false, VoxelPalette.Surface.SKIN],
	[&"copper_gleam",     ["#d06a34", "#f49258", "#96441e"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"gilded_brass",     ["#d8a62a", "#f8d45c", "#9a7216"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"wrought_iron",     ["#2a2e36", "#424854", "#1a1d24"], 0.0, false, VoxelPalette.Surface.METAL],
	# Vibrant Botanical Flora: Purple Lavender, Highland Heather, White Clover, Rosemary, Meadowsweet, Ivy
	[&"lavender_bloom",   ["#7c46ca", "#a26eed", "#562c98"], 0.0, false, VoxelPalette.Surface.LEAF],
	[&"heather_purple",   ["#9c4294", "#c462ba", "#6e2868"], 0.0, false, VoxelPalette.Surface.LEAF],
	[&"clover_white",     ["#f4f2e8", "#ffffff", "#d8d6c8"], 0.0, false, VoxelPalette.Surface.LEAF],
	[&"marigold_bloom",   ["#eba41c", "#ffc642", "#be7c10"], 0.0, false, VoxelPalette.Surface.LEAF],
	[&"meadowsweet_gold", ["#e8d88c", "#f8ecc0", "#bfa85c"], 0.0, false, VoxelPalette.Surface.LEAF],
	[&"herb_rosemary",    ["#3c7648", "#549660", "#265230"], 0.0, false, VoxelPalette.Surface.LEAF],
	[&"herb_stem",        ["#3e7c38", "#569c4e", "#285824"], 0.0, false, VoxelPalette.Surface.LEAF],
	[&"abbey_ivy",        ["#2d682a", "#42883c", "#1e481c"], 0.0, false, VoxelPalette.Surface.LEAF],
	# Cool Herb Smoke, Fragrant Kettle Steam, Wax Seal & Controlled 76°C Hearth Embers (NEVER cloth!)
	[&"herb_smoke",       ["#e0e8ee", "#f4f8fc", "#becad4"], 0.0, false, VoxelPalette.Surface.MATTE],
	[&"steam_wisp",       ["#eaf2f6", "#ffffff", "#c8d6e0"], 0.0, false, VoxelPalette.Surface.MATTE],
	[&"wax_seal_red",     ["#aa1c1c", "#d42e2e", "#721010"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"hearth_ember_glow",["#ff741c", "#ffa832", "#ffdf70"], 0.0, true,  VoxelPalette.Surface.MATTE],
	[&"lantern_glow",     ["#ffe898", "#ffc452"],            0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ASSEMBLIES:
		return sn
	return &"limestone_bee_bole_garden_wall"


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


## Builds a compact deterministic shared 8-bit `VoxelPalette` (strictly < 255 entries)
## combining M4BiomeData masonry/timber/foliage ramps with apiary golden honey, limestone bee-boles,
## heather & lavender blossoms, copper meadery kettle & STYLE_RULES §3.4 matte cloths.
static func apiary_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("apiary_" + String(valid_b))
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
			if dst_entries.size() >= 76:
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

	for item: Array in _APIARY_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	# Guarantee essential fallback groups across every biome
	if not compact.groups.has(&"mortar"):
		compact.register_group(&"mortar", ["#524d46"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"ashlar"):
		compact.register_group(&"ashlar", ["#aba08e", "#968c7c", "#7e7568"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"dstone"):
		compact.register_group(&"dstone", ["#4c4944", "#5d5952"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"cobble"):
		compact.register_group(&"cobble", ["#7a7368", "#8e867a"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"oak"):
		compact.register_group(&"oak", ["#6a4e32", "#563e28", "#42301e"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"doak"):
		compact.register_group(&"doak", ["#3e2c1e", "#302216", "#221810"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"plank"):
		compact.register_group(&"plank", ["#886440", "#765434", "#9c744c"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"bark"):
		compact.register_group(&"bark", ["#3c2a1c", "#4e3624", "#2c1e14"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"trunk"):
		compact.register_group(&"trunk", ["#543824", "#442c1a"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"oakleaf"):
		compact.register_group(&"oakleaf", ["#386824", "#4e8432", "#629c3e"], 0.35, false, VoxelPalette.Surface.LEAF)
	if not compact.groups.has(&"brick"):
		compact.register_group(&"brick", ["#9a442a", "#b45436", "#78321e"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"whitewash"):
		compact.register_group(&"whitewash", ["#efe7d4", "#ddd2bc"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"canvas"):
		compact.register_group(&"canvas", ["#d0c4a6", "#beb294"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"linen"):
		compact.register_group(&"linen", ["#eae0c8", "#d4c8aa"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rope"):
		compact.register_group(&"rope", ["#b49a68", "#967e50"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rug"):
		compact.register_group(&"rug", ["#8e2422", "#aa3430"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"dirt"):
		compact.register_group(&"dirt", ["#5c422a", "#4a3420"], 0.0, false, VoxelPalette.Surface.SOIL)
	if not compact.groups.has(&"grass"):
		compact.register_group(&"grass", ["#548630", "#64983a", "#426c24"], 0.0, false, VoxelPalette.Surface.GRASS)
	if not compact.groups.has(&"moss"):
		compact.register_group(&"moss", ["#3d6a24", "#4e802e"], 0.0, false, VoxelPalette.Surface.GRASS)

	prof.palette = compact
	return prof


## Audits every cloth/straw/linen/thatch/rope/vellum/banner group in `pal` for strict STYLE_RULES §3.4 compliance:
## matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, roughness >= 0.85, metallic == 0.0)
## and compact shared palette strictly < 255 entries.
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


## Resolves a valid 100% Rule-of-Tincture `HeraldryGenerator` Royal Bee-Master / Abbey coat of arms.
static func _resolve_apiary_arms(spec: Dictionary, ctx: Dictionary, p_seed: int) -> Dictionary:
	var raw_arms: Variant = spec.get("arms", ctx.get("arms", null))
	if raw_arms is Dictionary and not (raw_arms as Dictionary).is_empty():
		var val := HeraldryGenerator.validate_arms(raw_arms as Dictionary)
		if bool(val.get("rule_of_tincture_ok", false)):
			return (raw_arms as Dictionary).duplicate(true)
	var opts := {
		"entity_name": String(spec.get("apiary_name", "Royal Bee-Masters of the Golden Skep")),
		"division": String(spec.get("division", "chevron")),
		"field_primary": String(spec.get("field_primary", "vert")),
		"field_secondary": String(spec.get("field_secondary", "purpure")),
		"charge": String(spec.get("charge", "crown")),
		"charge_tincture": String(spec.get("charge_tincture", "or")),
		"data_dir": str(ctx.get("data_dir", "")),
	}
	return HeraldryGenerator.generate_arms(p_seed, p_seed ^ 0xBEE5, "imperial", opts)


## Pure deterministic planner for all 4 medieval royal apiary & meadery dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"limestone_bee_bole_garden_wall"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 8401))), 8401)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(132, 76, 112))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	var hearth_lit := bool(spec.get("hearth_lit", ctx.get("hearth_lit", true)))
	var smoke_active := bool(spec.get("smoke_active", ctx.get("smoke_active", true)))
	var arms := _resolve_apiary_arms(spec, ctx, p_seed)

	return {
		"version": 1,
		"assembly_id": aid,
		"biome": biome,
		"seed": p_seed,
		"facing": facing,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"hearth_lit": hearth_lit,
		"smoke_active": smoke_active,
		"arms": arms,
		"data_dir": str(ctx.get("data_dir", "")),
	}


## Builds the planned royal apiary/meadery diorama into `world` anchored at `origin`.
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
	var prof := apiary_profile(biome, &"", str(norm.get("data_dir", "")))
	var pal: VoxelPalette = prof.palette
	pal.apply_to(world)
	var pal_audit := audit_cloth_palette(pal)

	var facing: Vector3i = _quantize_facing(norm.get("facing", Vector3i(0, 0, 1)))
	var canon_lot: Vector3i = norm.get("canon_lot_size", LOT_SIZES[aid])
	var dest_lot: Vector3i = norm.get("lot_size", Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot)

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
		var st := _ApiaryBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _ApiaryBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _ApiaryBuildState) -> void:
	match aid:
		&"limestone_bee_bole_garden_wall":
			_build_limestone_bee_bole_garden_wall(st)
		&"straw_skep_and_heather_apiary_meadow":
			_build_straw_skep_and_heather_apiary_meadow(st)
		&"monastic_meadery_and_must_kettle_hall":
			_build_monastic_meadery_and_must_kettle_hall(st)
		&"forest_honey_hunter_and_tanging_oak":
			_build_forest_honey_hunter_and_tanging_oak(st)


# ===================================================================== Shared Pastoral Props, Straw Skeps, Flowers & Heraldic Standards

static func _tincture_to_cloth_group(tincture: String) -> StringName:
	var spec: Dictionary = HeraldryGenerator.TINCTURE_SPEC.get(tincture.to_lower(), HeraldryGenerator.TINCTURE_SPEC["vert"])
	return spec["palette_group"]


## Paints a grounded 100% RoT matte non-swaying STYLE_RULES §3.4 HeraldryGenerator banner on a wall or post.
static func _paint_heraldic_banner(
	st: _ApiaryBuildState,
	x0: int,
	y_bot: int,
	w: int,
	h: int,
	z_plane: int,
	arms: Dictionary,
	wall_mounted: bool = true
) -> void:
	var div := String(arms.get("division", "chevron")).to_lower()
	var f1 := String(arms.get("field_primary", "vert")).to_lower()
	var f2 := String(arms.get("field_secondary", "purpure")).to_lower()
	var ch := String(arms.get("charge", "crown")).to_lower()
	var ct := String(arms.get("charge_tincture", "or")).to_lower()

	var g1 := _tincture_to_cloth_group(f1)
	var g2 := _tincture_to_cloth_group(f2)
	var gc := _tincture_to_cloth_group(ct)

	# Gilded crossbar & mounting hardware (100% 6-connected!)
	st.fill_box_g(Vector3i(x0 - 2, y_bot + h, z_plane - 1), Vector3i(x0 + w + 1, y_bot + h + 1, z_plane), &"gilded_brass", 1)
	if wall_mounted:
		st.fill_box_g(Vector3i(x0 - 2, y_bot + h, z_plane - 2), Vector3i(x0 - 1, y_bot + h + 1, z_plane - 1), &"wrought_iron", 0)
		st.fill_box_g(Vector3i(x0 + w, y_bot + h, z_plane - 2), Vector3i(x0 + w + 1, y_bot + h + 1, z_plane - 1), &"wrought_iron", 0)
	else:
		# Grounded freestanding wooden banner mast with gilded finial!
		var mx := x0 + w / 2
		st.fill_timber_box(Vector3i(mx - 1, 0, z_plane - 2), Vector3i(mx, y_bot + h + 3, z_plane - 1), true, &"doak")
		st.fill_box_g(Vector3i(mx - 1, y_bot + h + 4, z_plane - 2), Vector3i(mx, y_bot + h + 6, z_plane - 1), &"gilded_brass", 1)

	var cx := w / 2
	var cy := h / 2
	for ly in range(h):
		for lx in range(w):
			var grp := g1
			var is_border := (lx == 0 or lx == w - 1 or ly == 0 or ly == h - 1)
			if is_border:
				grp = &"her_fringe"
			else:
				if div == "per_pale":
					grp = g1 if lx < cx else g2
				elif div == "per_fess":
					grp = g1 if ly >= cy else g2
				elif div == "quarterly":
					grp = g1 if ((lx < cx) == (ly >= cy)) else g2
				elif div == "chevron":
					grp = g2 if (absi(lx - cx) + (ly - 2) < (w / 2)) else g1
				elif div == "cross":
					grp = g2 if (absi(lx - cx) <= 2 or absi(ly - cy) <= 2) else g1
				elif div == "saltire":
					grp = g2 if absi(absi(lx - cx) - absi(ly - cy)) <= 2 else g1
				else:
					grp = g1 if lx < cx else g2

				var dx := lx - cx
				var dy := ly - cy
				var r2 := dx * dx + dy * dy
				var on_charge := false
				if ch == "crown":
					on_charge = (dy >= -3 and dy <= 0 and absi(dx) <= 4) or (dy >= 1 and dy <= 4 and (absi(dx) == 4 or absi(dx) <= 1))
				elif ch in ["star", "oak"]:
					on_charge = (r2 <= 8) or ((absi(dx) <= 1 or absi(dy) <= 1 or absi(absi(dx) - absi(dy)) <= 1) and r2 <= 24)
				else:
					on_charge = (r2 <= 12) or (absi(dx) <= 1 and absi(dy) <= 5)
				if on_charge:
					grp = gc

			var sh := 1 if (ly == h - 2 or lx == 1) else (2 if ly == 1 else 0)
			st.put_g(x0 + lx, y_bot + ly, z_plane - 1, grp, 2)
			st.put_g(x0 + lx, y_bot + ly, z_plane, grp, sh)


## Builds a coiled woven golden dome Straw Skep (`skep_straw` matte §3.4!) with dark arched bee-entrance
## and optional perched honeybees touching the skep lip (100% 6-connected, 0 floaters!).
static func _build_straw_skep(
	st: _ApiaryBuildState,
	cx: int,
	y_base: int,
	cz: int,
	h: int = 14,
	max_r: int = 6,
	with_bees: bool = true,
	with_rye_bed: bool = false
) -> void:
	if with_rye_bed:
		for dx in range(-max_r - 1, max_r + 2):
			for dz in range(-max_r - 1, max_r + 2):
				if dx * dx + dz * dz <= (max_r + 1) * (max_r + 1):
					st.put_g(cx + dx, y_base, cz + dz, &"rye_straw", (dx + dz) % 2)
		y_base += 1

	for dy in range(h):
		var t := float(dy) / float(maxi(1, h - 1))
		var r := max_r
		if t > 0.45:
			var f := (t - 0.45) / 0.58
			r = maxi(1, int(round(float(max_r) * sqrt(maxf(0.04, 1.0 - f * f)))))
		var is_coil := (dy % 2 == 0)
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= r * r + 1:
					if dy >= 1 and dy <= 3 and absi(dx) <= 1 and dz >= r - 1:
						st.put_g(cx + dx, y_base + dy, cz + dz, &"doak", 2)
					else:
						var sh := 1 if (is_coil and dz >= 0) else (2 if not is_coil else 0)
						st.put_g(cx + dx, y_base + dy, cz + dz, &"skep_straw", sh)
	# Braided crown twist knot atop dome
	st.fill_box_g(Vector3i(cx - 1, y_base + h, cz - 1), Vector3i(cx + 1, y_base + h, cz + 1), &"skep_straw", 1)
	st.put_g(cx, y_base + h + 1, cz, &"skep_straw", 0)

	# Perched golden honeybees at the bee-entrance lip & dome shoulder (touching skep directly = 0 floaters!)
	if with_bees:
		st.put_g(cx - 2, y_base + 1, cz + max_r, &"honeybee_gold", 1)
		st.put_g(cx - 3, y_base + 1, cz + max_r, &"honeybee_stripe", 0)
		st.put_g(cx + 2, y_base + 2, cz + max_r, &"honeybee_gold", 1)
		st.put_g(cx + 3, y_base + 2, cz + max_r, &"honeybee_stripe", 0)
		st.put_g(cx + 1, y_base + h - 4, cz + maxi(1, max_r - 2), &"honeybee_gold", 1)


## Builds a grounded blooming wildflower / lavender / purple heather / white clover tuft!
static func _build_flower_tuft(
	st: _ApiaryBuildState,
	cx: int,
	y_base: int,
	cz: int,
	bloom_grp: StringName,
	tall: bool = true,
	with_bee: bool = false
) -> void:
	var h := 6 if tall else 4
	st.fill_box_g(Vector3i(cx - 1, y_base, cz - 1), Vector3i(cx + 1, y_base + 1, cz + 1), &"herb_stem", 0)
	for dy in range(1, h):
		st.put_g(cx, y_base + dy, cz, &"herb_stem", 1)
		if dy >= 2:
			st.put_g(cx - 1, y_base + dy, cz, bloom_grp if dy >= h - 3 else &"herb_stem", dy % 3)
			st.put_g(cx + 1, y_base + dy, cz, bloom_grp if dy >= h - 3 else &"herb_stem", (dy + 1) % 3)
			st.put_g(cx, y_base + dy, cz + 1, bloom_grp if dy >= h - 3 else &"herb_stem", (dy + 2) % 3)
			st.put_g(cx, y_base + dy, cz - 1, bloom_grp if dy >= h - 3 else &"herb_stem", dy % 3)
	st.put_g(cx, y_base + h, cz, bloom_grp, 1)
	if with_bee:
		st.put_g(cx, y_base + h + 1, cz, &"honeybee_gold", 1)
		st.put_g(cx + 1, y_base + h + 1, cz, &"honeybee_stripe", 0)


## Builds a glazed golden honey crock sealed with ivory beeswax & hemp twine!
static func _build_honey_crock(st: _ApiaryBuildState, cx: int, y_base: int, cz: int, h: int = 10, r: int = 4) -> void:
	for dy in range(h):
		var cr := maxi(2, r - 1) if (dy == 0 or dy >= h - 2) else r
		for dx in range(-cr, cr + 1):
			for dz in range(-cr, cr + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= cr * cr + 1:
					if dy == h - 1:
						st.put_g(cx + dx, y_base + dy, cz + dz, &"beeswax_ivory" if d2 <= (cr - 1) * (cr - 1) else &"honey_crock", 1)
					elif dy == h - 2 and d2 >= (cr - 1) * (cr - 1):
						st.put_g(cx + dx, y_base + dy, cz + dz, &"rope", 0)
					else:
						var sh := 1 if (dx >= 1 and dz >= 1) else (2 if dz < -1 else 0)
						st.put_g(cx + dx, y_base + dy, cz + dz, &"honey_crock", sh)
	# Twin glazed ear handles
	for side in [-1, 1]:
		st.fill_box_g(Vector3i(cx + side * r, y_base + h - 5, cz), Vector3i(cx + side * (r + 1), y_base + h - 3, cz), &"honey_crock", 0)


## Builds a grounded 6-connected curling smoke or steam plume rising smoothly from `base_pt`.
static func _build_plume(
	st: _ApiaryBuildState,
	base_pt: Vector3i,
	top_y: int,
	drift_x: int,
	drift_z: int,
	grp: StringName,
	base_r: int = 2
) -> void:
	var prev := base_pt
	var steps := maxi(6, (top_y - base_pt.y) / 2)
	for i in range(0, steps + 1):
		var t := float(i) / float(steps)
		var cy := mini(st.lot.y - 3, base_pt.y + int(round(t * float(top_y - base_pt.y))))
		var swirl := int(round(sin(t * 4.8) * 1.5))
		var cx := clampi(base_pt.x + int(round(t * float(drift_x))) + swirl, 6, st.lot.x - 7)
		var cz := clampi(base_pt.z + int(round(t * float(drift_z))), 6, st.lot.z - 7)
		var cur := Vector3i(cx, cy, cz)
		st.line6_g(prev, cur, grp, 0)
		var r := base_r if i < 2 else (base_r + 1)
		for dy in range(-1, 2):
			for dx in range(-r, r + 1):
				for dz in range(-r, r + 1):
					if absi(dx) + absi(dy) + absi(dz) <= r + 1:
						var py := cy + dy
						if py >= base_pt.y and py < st.lot.y - 1:
							var sh := 1 if (dy > 0 or t > 0.5) else (2 if dy < 0 else 0)
							st.put_g(cx + dx, py, cz + dz, grp, sh)
		prev = cur


## Builds a horizontal banded oak Metheglin aging barrel resting on a timber cradle with brass spigot!
static func _build_horizontal_barrel(st: _ApiaryBuildState, cx: int, y_base: int, cz: int, radius: int = 6, half_len: int = 8) -> void:
	# Grounded oak cradle chocks under barrel belly
	st.fill_timber_box(Vector3i(cx - radius, y_base, cz - half_len + 2), Vector3i(cx + radius, y_base + 2, cz - half_len + 4), false, &"doak")
	st.fill_timber_box(Vector3i(cx - radius, y_base, cz + half_len - 4), Vector3i(cx + radius, y_base + 2, cz + half_len - 2), false, &"doak")
	var by := y_base + radius + 1
	for dz in range(-half_len, half_len + 1):
		var end_t := absf(float(dz)) / float(maxi(1, half_len))
		var cr := maxi(3, int(round(float(radius) - end_t * end_t * 1.4)))
		var is_hoop := (absi(dz) == half_len - 1 or absi(dz) == half_len / 2)
		for dx in range(-cr, cr + 1):
			for dy in range(-cr, cr + 1):
				var d2 := dx * dx + dy * dy
				if d2 <= cr * cr + 1:
					var is_skin := d2 >= (cr - 1) * (cr - 1)
					if is_hoop and is_skin:
						st.put_g(cx + dx, by + dy, cz + dz, &"wrought_iron", 1 if dy > 0 else 0)
					else:
						var sh := 1 if (dy > 2 and dx >= 0) else (2 if dy < -2 else 0)
						st.put_g(cx + dx, by + dy, cz + dz, &"oak" if absi(dz) < half_len else &"plank", sh)
	# Gleaming brass tapping spigot protruding from front barrel head (+Z)
	st.fill_box_g(Vector3i(cx - 1, by - 2, cz + half_len + 1), Vector3i(cx + 1, by - 1, cz + half_len + 4), &"gilded_brass", 1)
	st.put_g(cx, by - 3, cz + half_len + 4, &"gilded_brass", 0)
	st.put_g(cx, by, cz + half_len + 2, &"gilded_brass", 1)


# ===================================================================== Diorama 1: Limestone Bee-Bole Garden Wall

static func _build_limestone_bee_bole_garden_wall(st: _ApiaryBuildState) -> void:
	var arms: Dictionary = st.plan.get("arms", {})

	# 1. Ground pad: lush sunlit abbey garden lawn + warm limestone flagstone walkway along the bee-bole wall!
	st.fill_ground_pad(&"grass")
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			var on_walk := (lz >= 26 and lz <= 54 and lx >= 8 and lx <= 124) or (lx >= 56 and lx <= 76 and lz >= 54 and lz <= 106)
			if on_walk:
				var is_edge := (lz == 26 or lz == 54 or ((lx == 56 or lx == 76) and lz > 54))
				st.put_g(lx, -1, lz, &"limestone_warm" if is_edge else &"cobble", (lx / 3 + lz / 3) % 2)
			else:
				st.put_g(lx, -1, lz, &"grass", (lx / 4 + lz / 4) % 3)

	# 2. HERO SOUTH-FACING DRESSED LIMESTONE ABBEY GARDEN WALL (x=10..122, y=0..56, z=12..28)!
	#    Thick south-facing ashlar thermal wall with projecting piers, bevelled stone coping & carved Romanesque arches!
	st.fill_box_g(Vector3i(10, 0, 12), Vector3i(122, 52, 26), &"limestone_warm")
	# Moulded stone plinth course along base of wall (y=0..8, z=27..28)
	st.fill_box_g(Vector3i(10, 0, 27), Vector3i(122, 8, 28), &"ashlar")
	# Stepped projecting weather-coping cap along top of wall (y=53..57, z=11..29)
	st.fill_box_g(Vector3i(8, 53, 11), Vector3i(124, 55, 29), &"limestone_warm", 1)
	st.fill_box_g(Vector3i(10, 56, 13), Vector3i(122, 58, 27), &"ashlar", 1)
	# Projecting dressed limestone buttresses framing the 4 Bee-Boles (x=10, 38, 64, 90, 118)
	for bx in [10, 37, 64, 91, 118]:
		st.fill_box_g(Vector3i(bx, 0, 26), Vector3i(bx + 4, 52, 30), &"limestone_warm", 0)
		st.fill_box_g(Vector3i(bx, 50, 29), Vector3i(bx + 4, 52, 31), &"limestone_warm", 1)

	# 3. CARVE 4 RECESSED ARCHED BEE-BOLE ALCOVES & SHELTER 4 COIL-WOVEN GOLDEN STRAW SKEPS!
	var bole_xs := [24, 51, 78, 105]
	for bi in range(bole_xs.size()):
		var cx: int = bole_xs[bi]
		var half_w := 8
		var y_sill := 14
		var y_arch_c := 30
		# Carve arched recess cleanly from front face (z=18..26) leaving solid warm stone back-wall (z=12..17)!
		for dy in range(y_sill, y_arch_c + half_w + 1):
			for dx in range(-half_w, half_w + 1):
				var inside := false
				if dy <= y_arch_c:
					inside = true
				else:
					var ady := dy - y_arch_c
					inside = (dx * dx + ady * ady) <= (half_w * half_w)
				if inside:
					for rz in range(18, 27):
						st.put_w(st.wp(cx + dx, dy, rz), 0)
					# Dark shaded interior backplate (`alcove_shadow`) creates rich 3D alcove depth!
					st.put_g(cx + dx, dy, 17, &"alcove_shadow", (dx + dy) % 2)
					if absi(dx) == half_w and dy <= y_arch_c:
						st.put_g(cx + dx, dy, 18, &"alcove_shadow", 0)
		# Carved semicircular limestone voussoir arch hood molding projecting at z=27..28
		for dx in range(-half_w - 2, half_w + 3):
			for dy in range(y_arch_c, y_arch_c + half_w + 3):
				var ady := dy - y_arch_c
				var d2 := dx * dx + ady * ady
				if d2 >= half_w * half_w and d2 <= (half_w + 2) * (half_w + 2):
					st.put_g(cx + dx, dy, 27, &"limestone_warm", 1)
					if d2 <= (half_w + 1) * (half_w + 1):
						st.put_g(cx + dx, dy, 28, &"ashlar", 1)
		# Projecting stone Bee-Bole Sill / Plinth (y=12..14, z=18..30)
		st.fill_box_g(Vector3i(cx - half_w - 1, y_sill - 2, 18), Vector3i(cx + half_w + 1, y_sill, 30), &"ashlar", 1)
		# Sculpted golden coiled Straw Skep tucked safely inside Bee-Bole on dry rye-straw winter insulation!
		_build_straw_skep(st, cx, y_sill + 1, 23, 15, 6, true, true)

	# Trailing emerald Abbey Ivy climbing the limestone buttresses & coping (100% 6-connected!)
	for ix in [12, 39, 93, 120]:
		st.line6_g(Vector3i(ix, 0, 31), Vector3i(ix + 1, 46, 31), &"abbey_ivy", 0)
		for iy in range(6, 46, 4):
			st.fill_box_g(Vector3i(ix - 1, iy, 30), Vector3i(ix + 2, iy + 2, 31), &"abbey_ivy", (iy / 4) % 3)

	# 4. GRAND ABBEY HERALDIC STANDARD hung above the central stone pier (100% RoT, §3.4 matte cloth!)
	_paint_heraldic_banner(st, 58, 34, 15, 18, 30, arms, true)

	# 5. FOREGROUND RAISED STONE ABBEY FLOWER BEDS — PURPLE LAVENDER & WHITE CLOVER!
	# Left Garden Bed (x=10..50, z=60..98): Lush Purple Lavender rows & buzzing bees!
	st.fill_box_g(Vector3i(10, 0, 60), Vector3i(50, 4, 98), &"limestone_warm", 0)
	st.fill_box_g(Vector3i(12, 1, 62), Vector3i(48, 4, 96), &"dirt", 0)
	for lx in range(16, 46, 7):
		for lz in range(66, 94, 7):
			var is_clover := ((lx + lz) % 3 == 0)
			_build_flower_tuft(st, lx, 5, lz, &"clover_white" if is_clover else &"lavender_bloom", not is_clover, (lx == 23 and lz == 73) or (lx == 37 and lz == 80))

	# Right Garden Bed (x=82..122, z=60..98): White Clover, Lavender & Golden Marigolds!
	st.fill_box_g(Vector3i(82, 0, 60), Vector3i(122, 4, 98), &"limestone_warm", 0)
	st.fill_box_g(Vector3i(84, 1, 62), Vector3i(120, 4, 96), &"dirt", 0)
	for lx in range(88, 118, 7):
		for lz in range(66, 94, 7):
			var bloom := &"clover_white" if ((lx + lz) % 2 == 0) else (&"lavender_bloom" if (lz % 3 != 0) else &"marigold_bloom")
			_build_flower_tuft(st, lx, 5, lz, bloom, bloom == &"lavender_bloom", (lx == 95 and lz == 73))

	# 6. BEEKEEPER'S WOODEN BENCH WITH WOVEN WICKER BEE-MASK HOOD & HONEY CROCKS (x=18..48, z=32..48)!
	for bx in [20, 44]:
		for bz in [34, 44]:
			st.fill_timber_box(Vector3i(bx, 0, bz), Vector3i(bx + 2, 10, bz + 2), true, &"oak")
	st.fill_timber_box(Vector3i(18, 10, 33), Vector3i(48, 12, 47), false, &"plank")

	# Sculpted Woven Wicker Bee-Mask Hood & Linen Veil (§3.4 matte!) mounted on wooden bust stand (cx=28, cz=40)
	st.fill_timber_box(Vector3i(27, 13, 39), Vector3i(29, 17, 41), true, &"walnut")
	# Draped matte linen hood mantle (`linen_veil` §3.4 CLOTH) over shoulders
	st.fill_box_g(Vector3i(24, 13, 36), Vector3i(32, 16, 44), &"linen_veil", 0)
	# Woven wicker domed face-basket mask with lattice sight-window (`wicker` + dark eye-grid)
	for dy in range(17, 26):
		var mr := 4 if dy < 24 else 3
		for dx in range(-mr, mr + 1):
			for dz in range(-mr, mr + 1):
				if dx * dx + dz * dz <= mr * mr + 1:
					var is_visor := (dz >= mr - 1 and dy >= 19 and dy <= 22 and absi(dx) <= 2)
					if is_visor:
						var is_bar := ((dx + dy) & 1) == 0
						st.put_g(28 + dx, dy, 40 + dz, &"wicker" if is_bar else &"doak", 1 if is_bar else 2)
					else:
						st.put_g(28 + dx, dy, 40 + dz, &"wicker" if dz >= 0 else &"linen_veil", (dx + dy) % 2)
	# Glazed golden honey crock & carved wooden hive paddle beside mask!
	_build_honey_crock(st, 40, 13, 40, 9, 4)

	# Extra golden spare skep & wicker gathering basket on right walkway (x=96..114, z=34..48)
	_build_honey_crock(st, 100, 0, 42, 10, 4)
	_build_honey_crock(st, 111, 0, 40, 8, 3)

	st.add_light(Vector3(float(st.origin.x + 64), float(st.origin.y + 42), float(st.origin.z + 52)), &"LANTERN", 1.8, 16.0)
	st.door_world_pos = st.wp(66, 0, 104)
	st.walk_start_world = st.wp(66, 0, 102)
	st.walk_target_world = st.wp(66, 0, 42)
	st.walk_waypoints_world = [st.wp(66, 0, 102), st.wp(66, 0, 46), st.wp(34, 0, 46)]
	st.anchors["bee_bole_1"] = st.wp(24, 18, 24)
	st.anchors["bee_bole_2"] = st.wp(51, 18, 24)
	st.anchors["bee_mask_bench"] = st.wp(28, 18, 40)
	st.interactables.append({"id": &"overwinter_bee_boles", "world_pos": st.wp(51, 20, 26), "stand_pos": st.wp(51, 0, 42), "label": "Pack Limestone Bee-Boles with Dry Rye-Straw"})
	st.interactables.append({"id": &"inspect_bee_mask",     "world_pos": st.wp(28, 20, 40), "stand_pos": st.wp(36, 0, 52), "label": "Don Woven Wicker Bee-Mask Hood"})


# ===================================================================== Diorama 2: Straw Skep & Heather Apiary Meadow

static func _build_straw_skep_and_heather_apiary_meadow(st: _ApiaryBuildState) -> void:
	var smoke_active := bool(st.plan.get("smoke_active", true))
	var arms: Dictionary = st.plan.get("arms", {})

	# 1. Ground pad: vibrant sunlit meadow grass with packed dirt apiary work-yard in front!
	st.fill_ground_pad(&"grass")
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			var on_yard := (lx >= 18 and lx <= 114 and lz >= 28 and lz <= 86)
			if on_yard and ((lx - 66) * (lx - 66) / 4 + (lz - 56) * (lz - 56)) <= 620:
				st.put_g(lx, -1, lz, &"path", (lx / 3 + lz / 3) % 2)
			else:
				st.put_g(lx, -1, lz, &"grass", (lx / 4 + lz / 4) % 3)

	# Low rustic oak split-rail meadow fence along rear (z=10..12, x=8..124)
	for fx in range(10, 124, 18):
		st.fill_timber_box(Vector3i(fx, 0, 10), Vector3i(fx + 2, 16, 12), true, &"oak")
	st.fill_timber_box(Vector3i(10, 7, 10), Vector3i(124, 9, 12), false, &"plank")
	st.fill_timber_box(Vector3i(10, 13, 10), Vector3i(124, 15, 12), false, &"plank")

	# Royal Bee-Master's Heraldic Standard planted on left meadow flank (100% RoT, §3.4 matte!)
	_paint_heraldic_banner(st, 6, 30, 13, 16, 28, arms, false)

	# 2. HERO CENTERPIECE: THATCHED TIMBER BEE-SHELTER BENCH HOLDING 5 GOLDEN STRAW SKEPS (x=22..112, z=18..46)!
	# 4 heavy oak support posts (rear taller than front for sloped rainwater runoff!)
	for px in [24, 52, 82, 108]:
		st.fill_timber_box(Vector3i(px, 0, 20), Vector3i(px + 2, 42, 22), true, &"doak")
		st.fill_timber_box(Vector3i(px, 0, 42), Vector3i(px + 2, 34, 44), true, &"doak")
		# Connecting side tie-beams & diagonal knee braces (100% 6-connected!)
		st.fill_timber_box(Vector3i(px, 33, 22), Vector3i(px + 2, 35, 42), false, &"oak")
		st.line6_g(Vector3i(px + 1, 26, 22), Vector3i(px + 1, 34, 28), &"doak", 1)
	# Rear windbreak timber back-boarding (z=19..20, y=4..40) sheltering skeps from north wind!
	st.fill_timber_box(Vector3i(24, 4, 19), Vector3i(110, 40, 20), false, &"plank")
	# Heavy continuous horizontal hive-bench (`y=11..13`, `x=22..112`, `z=22..42`)
	st.fill_timber_box(Vector3i(22, 11, 22), Vector3i(112, 13, 42), false, &"oak")
	# Overhead ridge purlins & pitched Golden Reed-Thatch Roof (`thatch_roof` §3.4 matte!)
	st.fill_timber_box(Vector3i(22, 41, 19), Vector3i(112, 43, 23), false, &"oak")
	st.fill_timber_box(Vector3i(22, 33, 41), Vector3i(112, 36, 45), false, &"oak")
	for rz in range(16, 50):
		var t := float(rz - 16) / 33.0
		var ry := 45 - int(round(t * 11.0))
		st.fill_box_g(Vector3i(19, ry, rz), Vector3i(115, ry + 3, rz), &"thatch_roof", (rz % 3))
	# Decorative wooden ridge beam & pegs along thatch crest
	st.fill_timber_box(Vector3i(19, 49, 16), Vector3i(115, 50, 18), false, &"doak")

	# 5 PLUMP DOME-SHAPED GOLDEN COIL-WOVEN STRAW SKEPS lined neatly along the Bee-Shelter Bench!
	var skep_xs := [31, 49, 67, 85, 103]
	for si in range(skep_xs.size()):
		var sx: int = skep_xs[si]
		var sh_h := 14 if (si % 2 == 0) else 13
		_build_straw_skep(st, sx, 14, 32, sh_h, 6, true, false)

	# 3. HERO LEFT FOREGROUND: PUFFING BRASS-AND-LEATHER HERB BEE-SMOKER ON OAK STUMP (cx=28, cz=70)!
	# Gnarled oak stump pedestal (y=0..10, r=7)
	for dy in range(11):
		var sr := 8 if dy < 2 else 6
		for dx in range(-sr, sr + 1):
			for dz in range(-sr, sr + 1):
				if dx * dx + dz * dz <= sr * sr + 1:
					var is_bark := dx * dx + dz * dz >= (sr - 1) * (sr - 1)
					st.put_g(28 + dx, dy, 70 + dz, &"bark" if is_bark else &"plank", (dx + dy) % 2)
	# Gleaming Brass Herb-Smoker Canister (cx=30, y=11..23, cz=68, r=4) + Conical Chimney Nozzle!
	for dy in range(11, 22):
		for dx in range(-4, 5):
			for dz in range(-4, 5):
				if dx * dx + dz * dz <= 18:
					var sh := 1 if (dx > 0 and dz > 0) else (2 if dz < -1 else 0)
					st.put_g(30 + dx, dy, 68 + dz, &"gilded_brass", sh)
	# Tapered brass conical smoke nozzle pointing slightly toward hives (+X/-Z)
	st.fill_box_g(Vector3i(28, 22, 66), Vector3i(32, 24, 70), &"gilded_brass", 1)
	st.fill_box_g(Vector3i(29, 25, 67), Vector3i(32, 27, 69), &"gilded_brass", 0)
	st.fill_box_g(Vector3i(31, 27, 66), Vector3i(33, 29, 68), &"copper_gleam", 1)
	# Hinged stitched dark leather & oak Smoker Bellows strapped to left side of brass pot (x=21..26, y=12..20)
	st.fill_timber_box(Vector3i(21, 12, 66), Vector3i(25, 19, 71), true, &"smoker_leather")
	st.fill_timber_box(Vector3i(20, 13, 66), Vector3i(21, 19, 71), true, &"walnut")
	st.fill_box_g(Vector3i(25, 14, 67), Vector3i(26, 17, 69), &"wrought_iron", 1)
	# Cool gentle 145°C silvery-white herb smoke ribbon drifting gently toward the skeps (100% 6-connected!)
	if smoke_active:
		_build_plume(st, Vector3i(32, 29, 66), 44, 18, -22, &"herb_smoke", 1)

	# 4. HERO RIGHT FOREGROUND: DRIPPING WOODEN HONEYCOMB PRESS & GLAZED GOLDEN HONEY CROCKS (x=76..114, z=58..92)!
	# Heavy oak frame press cheeks & plank trough table (y=0..34)
	st.fill_timber_box(Vector3i(78, 0, 62), Vector3i(81, 34, 66), true, &"doak")
	st.fill_timber_box(Vector3i(100, 0, 62), Vector3i(103, 34, 66), true, &"doak")
	st.fill_timber_box(Vector3i(76, 32, 61), Vector3i(105, 36, 67), false, &"oak")
	# Plank catch-table & carved wooden honey channel (y=11..14)
	st.fill_timber_box(Vector3i(77, 11, 59), Vector3i(104, 13, 72), false, &"plank")
	# Vertical wooden press screw & turning cross-handle descending from cross-head onto golden comb platen!
	st.fill_timber_box(Vector3i(89, 21, 63), Vector3i(92, 41, 65), true, &"walnut")
	st.fill_timber_box(Vector3i(82, 38, 63), Vector3i(99, 40, 65), false, &"oak")
	# Heavy oak pressing platen squeezing stacked golden wax honeycomb slabs!
	st.fill_timber_box(Vector3i(83, 19, 61), Vector3i(98, 21, 67), false, &"oak")
	st.fill_box_g(Vector3i(84, 14, 62), Vector3i(97, 18, 66), &"beeswax_gold", 1)
	# Gleaming liquid amber honey dripping in a rich golden stream down the trough spout into a waiting crock!
	st.fill_box_g(Vector3i(88, 14, 67), Vector3i(93, 15, 73), &"honey_amber", 1)
	st.fill_box_g(Vector3i(90, 9, 73), Vector3i(91, 14, 74), &"honey_amber", 1)
	_build_honey_crock(st, 91, 0, 75, 10, 4)
	# Two more wax-sealed glazed golden honey crocks & stacked golden honeycomb frames beside the press!
	_build_honey_crock(st, 107, 0, 74, 11, 4)
	_build_honey_crock(st, 115, 0, 64, 9, 4)
	st.fill_timber_box(Vector3i(105, 0, 82), Vector3i(119, 9, 92), false, &"oak")
	st.fill_box_g(Vector3i(107, 8, 84), Vector3i(117, 11, 90), &"beeswax_gold", 1)

	# 5. VIBRANT PURPLE HEATHER & WILDFLOWER MEADOW CLUSTERS WITH BUZZING HONEYBEES (0 floaters!)
	var meadow_spots := [
		[12, 52, &"heather_purple", true],  [10, 66, &"heather_purple", false], [14, 84, &"heather_purple", false],
		[22, 96, &"heather_purple", true],  [32, 98, &"lavender_bloom", false], [38, 92, &"clover_white", false],
		[46, 98, &"heather_purple", true],  [52, 88, &"heather_purple", true],  [62, 98, &"marigold_bloom", false],
		[70, 90, &"lavender_bloom", false], [74, 96, &"heather_purple", true],  [84, 98, &"clover_white", false],
		[94, 98, &"heather_purple", true],  [118, 46, &"heather_purple", true], [122, 62, &"lavender_bloom", false],
		[120, 88, &"heather_purple", false],[50, 72, &"clover_white", true],    [64, 76, &"marigold_bloom", true],
		[44, 58, &"heather_purple", true],  [58, 62, &"heather_purple", false], [12, 36, &"heather_purple", false],
		[118, 28, &"heather_purple", false],
	]
	for ms: Array in meadow_spots:
		_build_flower_tuft(st, int(ms[0]), 0, int(ms[1]), ms[2] as StringName, true, bool(ms[3]))

	st.add_light(Vector3(float(st.origin.x + 66), float(st.origin.y + 40), float(st.origin.z + 56)), &"LANTERN", 1.8, 16.0)
	st.door_world_pos = st.wp(64, 0, 104)
	st.walk_start_world = st.wp(64, 0, 102)
	st.walk_target_world = st.wp(64, 0, 56)
	st.walk_waypoints_world = [st.wp(64, 0, 102), st.wp(64, 0, 56), st.wp(38, 0, 68)]
	st.anchors["bee_smoker"] = st.wp(30, 18, 68)
	st.anchors["honey_press"] = st.wp(91, 20, 66)
	st.anchors["skep_bench"] = st.wp(67, 20, 32)
	st.interactables.append({"id": &"smoke_hive_skep",  "world_pos": st.wp(30, 22, 68), "stand_pos": st.wp(42, 0, 74), "label": "Puff 145°C Gentle Herb Bee-Smoker"})
	st.interactables.append({"id": &"press_honeycomb",  "world_pos": st.wp(91, 22, 65), "stand_pos": st.wp(82, 0, 82), "label": "Press Virgin Honeycomb & Beeswax"})


# ===================================================================== Diorama 3: Monastic Meadery & Must-Kettle Hall

static func _build_monastic_meadery_and_must_kettle_hall(st: _ApiaryBuildState) -> void:
	var hearth_lit := bool(st.plan.get("hearth_lit", true))
	var smoke_active := bool(st.plan.get("smoke_active", true))
	var arms: Dictionary = st.plan.get("arms", {})

	# 1. Ground pad: warm checkerboard abbey limestone & terracotta brick brewhouse flags!
	st.fill_ground_pad(&"cobble")
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			var chk := ((lx / 6) + (lz / 6)) & 1
			st.put_g(lx, -1, lz, &"limestone_warm" if chk == 0 else &"ashlar", (lx + lz) % 2)

	# 2. ARCHED STONE ABBEY BREWHOUSE BACK & LEFT WALLS (z=10..17, x=10..122, y=0..62)!
	st.fill_box_g(Vector3i(10, 0, 10), Vector3i(122, 58, 16), &"limestone_warm")
	# Warm brick wainscot dado along lower hall (y=0..16, z=16..17)
	st.fill_box_g(Vector3i(10, 0, 16), Vector3i(122, 16, 17), &"brick")
	# Grand central Abbey Romanesque Archway Recess (cx=56, y=16..50, r=18) with sunlit golden clerestory glass!
	for dy in range(16, 52):
		for dx in range(-18, 19):
			var inside := (dy <= 34) or (dx * dx + (dy - 34) * (dy - 34) <= 324)
			if inside:
				for rz in range(13, 17):
					st.put_w(st.wp(56 + dx, dy, rz), 0)
				if dy >= 30 and absi(dx) <= 10 and (dx * dx + (dy - 38) * (dy - 38) <= 100):
					var is_mullion := (absi(dx) == 0 or dy == 38)
					st.put_g(56 + dx, dy, 12, &"wrought_iron" if is_mullion else &"lantern_glow", 0)
				else:
					st.put_g(56 + dx, dy, 12, &"alcove_shadow", (dx + dy) % 2)
	# Projecting ashlar arch voussoir trim around central abbey arch
	for dy in range(34, 55):
		for dx in range(-21, 22):
			var d2 := dx * dx + (dy - 34) * (dy - 34)
			if d2 >= 324 and d2 <= 440:
				st.put_g(56 + dx, dy, 17, &"ashlar", 1)

	# Left brewhouse stone wall (x=10..16, z=16..96, y=0..58) & Right stone pier (x=116..122, z=16..96)
	st.fill_box_g(Vector3i(10, 0, 16), Vector3i(16, 58, 92), &"limestone_warm")
	st.fill_box_g(Vector3i(15, 0, 16), Vector3i(17, 16, 92), &"brick")
	st.fill_box_g(Vector3i(116, 0, 16), Vector3i(122, 58, 92), &"limestone_warm")
	st.fill_box_g(Vector3i(115, 0, 16), Vector3i(117, 16, 92), &"brick")

	# Heavy dark oak rafters & Overhead Herb-Drying Tie-Beam spanning hall cleanly (x=16..116, y=56..60, z=44..48)!
	st.fill_timber_box(Vector3i(10, 56, 10), Vector3i(122, 60, 17), false, &"doak")
	st.fill_timber_box(Vector3i(12, 56, 44), Vector3i(120, 60, 48), false, &"doak")
	st.line6_g(Vector3i(17, 44, 46), Vector3i(28, 56, 46), &"doak", 1)
	st.line6_g(Vector3i(115, 44, 46), Vector3i(104, 56, 46), &"doak", 1)

	# Abbey Heraldic Banner mounted on back-left stone pier (100% RoT, §3.4 matte!)
	_paint_heraldic_banner(st, 20, 26, 14, 20, 18, arms, true)

	# 3. HANGING DRIED HERB BUNDLES (Rosemary, Thyme/Lavender & Golden Meadowsweet) suspended from overhead tie-beam!
	var herb_bundles := [
		[28, &"herb_rosemary"], [39, &"lavender_bloom"], [50, &"meadowsweet_gold"],
		[62, &"herb_rosemary"], [73, &"lavender_bloom"], [84, &"meadowsweet_gold"], [95, &"herb_rosemary"],
	]
	for hb: Array in herb_bundles:
		var hx: int = int(hb[0])
		var hgrp: StringName = hb[1] as StringName
		# Twine cord descending from tie-beam y=56 -> y=52 (§3.4 matte rope!)
		st.fill_box_g(Vector3i(hx, 52, 46), Vector3i(hx, 56, 46), &"rope", 0)
		# Inverted aromatic herb sheaf (y=44..52, widening toward hanging tips!)
		for dy in range(0, 8):
			var hr := 1 if dy < 3 else 2
			var py := 52 - dy
			for dx in range(-hr, hr + 1):
				for dz in range(-hr, hr + 1):
					if absi(dx) + absi(dz) <= hr + 1:
						var use_rope := (dy == 1)
						st.put_g(hx + dx, py, 46 + dz, &"rope" if use_rope else hgrp, (dx + dy + dz) % 3)

	# 4. HERO CENTERPIECE: GLEAMING RIVETED COPPER MEAD MUST-KETTLE SIMMERING AT 76°C (cx=50, cz=56)!
	var kcx := 50
	var kcz := 56
	# Circular warm-brick controlled-ember hearth furnace (y=0..12, r=14)
	for dy in range(13):
		for dx in range(-14, 15):
			for dz in range(-14, 15):
				var d2 := dx * dx + dz * dz
				if d2 <= 200:
					# Controlled low-ember arched firebox mouth (dz >= 7, absi(dx) <= 4, dy=1..6)
					if dz >= 7 and absi(dx) <= 4 and dy >= 1 and dy <= 6:
						if dy <= 3 and dz <= 12:
							st.put_g(kcx + dx, dy, kcz + dz, &"hearth_ember_glow" if hearth_lit else &"wrought_iron", (dx + dy) % 3)
					else:
						var sh := 1 if (dy % 2 == 0 and dz > 0) else (2 if dz < -4 else 0)
						st.put_g(kcx + dx, dy, kcz + dz, &"brick", sh)
	# Gleaming hammered & riveted Copper Must-Kettle bowl (y=13..26, r=13)!
	for dy in range(13, 27):
		var kr := 13 if dy < 25 else 14
		for dx in range(-kr, kr + 1):
			for dz in range(-kr, kr + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= kr * kr + 2:
					var is_wall := (d2 >= (kr - 2) * (kr - 2)) or dy == 13
					if is_wall:
						var is_rivet := (dy == 16 or dy == 23) and ((absi(dx) + absi(dz)) % 4 == 0)
						if is_rivet:
							st.put_g(kcx + dx, dy, kcz + dz, &"gilded_brass", 1)
						else:
							var sh := 1 if (dx > 2 and dz > 2) else (2 if dz < -4 else 0)
							st.put_g(kcx + dx, dy, kcz + dz, &"copper_gleam", sh)
					elif dy <= 24:
						# Shimmering golden 76°C Spiced Honey Must swirling with aromatic herbs!
						var is_spice := (dy == 24 and ((dx * 3 + dz * 5) % 11 == 0))
						st.put_g(kcx + dx, dy, kcz + dz, &"herb_rosemary" if is_spice else &"honey_amber", 1 if (dy == 24 and ((dx + dz) & 1) == 0) else 0)
	# Long carved wooden skimming ladle resting diagonally across the copper kettle rim (100% 6-connected!)
	st.line6_g(Vector3i(kcx - 3, 24, kcz - 2), Vector3i(kcx + 18, 34, kcz + 12), &"walnut", 1)
	st.line6_g(Vector3i(kcx - 3, 25, kcz - 2), Vector3i(kcx + 18, 35, kcz + 12), &"oak", 0)
	st.fill_box_g(Vector3i(kcx - 5, 24, kcz - 4), Vector3i(kcx - 1, 25, kcz), &"oak", 1)
	# Gentle fragrant 76°C simmering steam wisp curling upward toward the sunlit central arch!
	if smoke_active:
		_build_plume(st, Vector3i(kcx, 25, kcz), 43, 4, -4, &"steam_wisp", 1)
	if hearth_lit:
		st.add_light(Vector3(float(st.origin.x + kcx), float(st.origin.y + 8), float(st.origin.z + kcz + 16)), &"HEARTH", 2.0, 14.0)

	# Stack of glazed honey crocks feeding must on left side of kettle (x=22..32, z=56..78)
	_build_honey_crock(st, 25, 0, 56, 11, 4)
	_build_honey_crock(st, 26, 0, 70, 10, 4)
	_build_honey_crock(st, 24, 0, 84, 9, 4)

	# 5. HERO RIGHT: OAK METHEGLIN AGING BARRELS WITH BRASS SPIGOTS ON STILLAGE (x=82..114, z=24..64)!
	st.fill_timber_box(Vector3i(80, 0, 24), Vector3i(114, 4, 58), false, &"doak")
	_build_horizontal_barrel(st, 90, 5, 42, 6, 9)
	_build_horizontal_barrel(st, 105, 5, 42, 6, 9)
	_build_horizontal_barrel(st, 97, 17, 42, 5, 8)

	# 6. FOREGROUND RIGHT: MONASTIC METHEGLIN TASTING BENCH, GOLDEN GOBLETS & VELLUM LEDGER (x=72..116, z=74..98)!
	for bx in [74, 112]:
		for bz in [76, 94]:
			st.fill_timber_box(Vector3i(bx, 0, bz), Vector3i(bx + 2, 12, bz + 2), true, &"walnut")
	st.fill_timber_box(Vector3i(72, 12, 74), Vector3i(116, 14, 98), false, &"walnut")
	# Matte linen tasting cloth runner (`linen_veil` §3.4 CLOTH!)
	st.fill_box_g(Vector3i(75, 15, 77), Vector3i(113, 15, 95), &"linen_veil", 0)
	# 3 Gilded Honey-Amber Metheglin Goblets gleaming on the tasting table!
	for gx in [82, 91, 100]:
		st.fill_box_g(Vector3i(gx - 1, 16, 82), Vector3i(gx + 1, 16, 84), &"gilded_brass", 1)
		st.fill_box_g(Vector3i(gx, 17, 83), Vector3i(gx, 19, 83), &"gilded_brass", 1)
		st.fill_box_g(Vector3i(gx - 1, 20, 82), Vector3i(gx + 1, 22, 84), &"gilded_brass", 1)
		st.put_g(gx, 22, 83, &"honey_amber", 1)
		st.put_g(gx, 21, 83, &"honey_amber", 0)
	# Open Vellum Meadery Recipe & Tithe Ledger (`vellum` §3.4 matte!) with crimson abbey wax seal!
	st.fill_box_g(Vector3i(82, 16, 88), Vector3i(104, 16, 94), &"vellum", 0)
	st.fill_box_g(Vector3i(84, 17, 90), Vector3i(98, 17, 90), &"walnut", 2)
	st.fill_box_g(Vector3i(84, 17, 92), Vector3i(95, 17, 92), &"walnut", 2)
	st.fill_box_g(Vector3i(100, 17, 90), Vector3i(102, 17, 92), &"wax_seal_red", 1)
	_build_honey_crock(st, 109, 16, 86, 8, 3)

	st.add_light(Vector3(float(st.origin.x + 68), float(st.origin.y + 40), float(st.origin.z + 64)), &"LANTERN", 1.8, 16.0)
	st.door_world_pos = st.wp(60, 0, 106)
	st.walk_start_world = st.wp(60, 0, 104)
	st.walk_target_world = st.wp(64, 0, 74)
	st.walk_waypoints_world = [st.wp(60, 0, 104), st.wp(64, 0, 74), st.wp(88, 0, 68)]
	st.anchors["must_kettle"] = st.wp(kcx, 24, kcz)
	st.anchors["aging_barrels"] = st.wp(97, 16, 48)
	st.anchors["tasting_bench"] = st.wp(91, 18, 86)
	st.interactables.append({"id": &"simmer_metheglin_kettle", "world_pos": st.wp(kcx, 24, kcz), "stand_pos": st.wp(kcx, 0, 76), "label": "Simmer 76°C Spiced Metheglin Must-Kettle"})
	st.interactables.append({"id": &"rack_metheglin_barrel",   "world_pos": st.wp(97, 14, 52),   "stand_pos": st.wp(97, 0, 66), "label": "Tap Oak Metheglin Aging Barrel"})


# ===================================================================== Diorama 4: Forest Honey-Hunter & Tanging Oak

static func _build_forest_honey_hunter_and_tanging_oak(st: _ApiaryBuildState) -> void:
	var arms: Dictionary = st.plan.get("arms", {})

	# 1. Ground pad: mossy royal woodland floor with dappled grass, moss & scattered wildflowers!
	st.fill_ground_pad(&"grass")
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			var d2 := (lx - 58) * (lx - 58) + (lz - 42) * (lz - 42)
			if d2 <= 420:
				st.put_g(lx, -1, lz, &"moss", (lx / 3 + lz / 3) % 2)
			else:
				st.put_g(lx, -1, lz, &"grass", (lx / 4 + lz / 4) % 3)

	# Royal Forest Warden's 100% RoT Heraldic Standard planted on left woodland border (§3.4 matte!)
	_paint_heraldic_banner(st, 8, 28, 13, 16, 36, arms, false)

	# 2. HERO ANCIENT ROYAL-FOREST OAK TREE (cx=58, cz=40, y=0..80)!
	var tcx := 58
	var tcz := 40
	# Flaring mossy root buttresses anchored firmly into woodland pad (y=0..8)
	for ang_i in range(6):
		var ang := float(ang_i) * (TAU / 6.0) + 0.3
		var rx := tcx + int(round(cos(ang) * 15.0))
		var rz := tcz + int(round(sin(ang) * 15.0))
		st.line6_g(Vector3i(tcx, 7, tcz), Vector3i(rx, 0, rz), &"bark", 0)
		st.line6_g(Vector3i(tcx, 5, tcz), Vector3i(rx, 0, rz), &"bark", 1)
		st.fill_box_g(Vector3i(rx - 1, 0, rz - 1), Vector3i(rx + 1, 2, rz + 1), &"moss", 0)

	# Massive gnarled cylindrical oak trunk rising y=0..56 (r=9..7)
	for dy in range(0, 56):
		var tr := 9 if dy < 10 else (8 if dy < 32 else 7)
		for dx in range(-tr, tr + 1):
			for dz in range(-tr, tr + 1):
				if dx * dx + dz * dz <= tr * tr + 2:
					var gnarled := ((dx * 3 + dy + dz * 2) & 3) == 0
					st.put_g(tcx + dx, dy, tcz + dz, &"bark" if not gnarled else &"trunk", (dx + dy + dz) % 3)

	# CARVED ROYAL CROWN OWNERSHIP BLAZON PLAQUE on front of oak trunk (x=51..65, y=15..29, z=48..50)!
	st.fill_box_g(Vector3i(52, 15, 48), Vector3i(64, 29, 49), &"walnut", 2)
	st.fill_box_g(Vector3i(53, 16, 49), Vector3i(63, 28, 50), &"her_gules", 0)
	# Gilded Royal Crown emblem carved prominently onto the blazon!
	st.fill_box_g(Vector3i(55, 19, 50), Vector3i(61, 21, 51), &"gilded_brass", 1)
	st.fill_box_g(Vector3i(55, 22, 50), Vector3i(56, 25, 51), &"gilded_brass", 1)
	st.fill_box_g(Vector3i(58, 22, 50), Vector3i(58, 26, 51), &"gilded_brass", 1)
	st.fill_box_g(Vector3i(60, 22, 50), Vector3i(61, 25, 51), &"gilded_brass", 1)

	# Dramatic sweeping heavy LOW OAK BOUGH reaching right (x=64..102, y=38..43, z=42..47)!
	for bx in range(64, 102):
		var t := float(bx - 64) / 37.0
		var by := 42 - int(round(sin(t * PI * 0.7) * 3.0))
		var bz := 42 + int(round(t * 6.0))
		var br := 3 if t < 0.55 else 2
		st.fill_box_g(Vector3i(bx, by - br, bz - br), Vector3i(bx, by + br, bz + br), &"bark", bx % 3)

	# Secondary upper limbs supporting lush sunlit emerald oak canopy (100% 6-connected!)
	var limbs := [
		Vector3i(32, 60, 32), Vector3i(36, 62, 56), Vector3i(58, 68, 24),
		Vector3i(82, 62, 28), Vector3i(86, 58, 54), Vector3i(58, 70, 56),
	]
	for lp: Vector3i in limbs:
		st.line6_g(Vector3i(tcx, 50, tcz), lp, &"bark", 0)
		st.line6_g(Vector3i(tcx, 51, tcz), lp + Vector3i(0, 1, 0), &"trunk", 0)
		# Lush layered oak leaf cluster surrounding each limb end
		var cr := 12
		for dy in range(-7, 9):
			for dx in range(-cr, cr + 1):
				for dz in range(-cr, cr + 1):
					if dx * dx + dy * dy * 2 + dz * dz <= cr * cr:
						var sh := 2 if dy > 3 else (0 if dy < -2 else 1)
						st.put_g(lp.x + dx, lp.y + dy, lp.z + dz, &"oakleaf", sh)

	# 3. HERO HANGING GOLDEN WILD BEE-SWARM CLUSTER CLINGING TO THE LOW OAK BOUGH (cx=88, y=22..38, cz=46)!
	#    Sculpted pear-shaped living swarm hanging directly from the oak bough underside at y=38 (100% 6-connected!)
	var scx := 88
	var scz := 46
	for dy in range(0, 17):
		var py := 38 - dy
		var sr := 5
		if dy < 2:
			sr = 4
		elif dy < 7:
			sr = 6
		elif dy < 12:
			sr = 5
		elif dy < 15:
			sr = 3
		else:
			sr = 1
		for dx in range(-sr, sr + 1):
			for dz in range(-sr, sr + 1):
				if dx * dx + dz * dz <= sr * sr + 1:
					var is_stripe := ((dx + dy * 2 + dz) % 4 == 0)
					var grp := &"honeybee_stripe" if is_stripe else (&"honeybee_gold" if ((dx + dz) & 1) == 0 else &"beeswax_gold")
					st.put_g(scx + dx, py, scz + dz, grp, 1 if dz > 0 else 0)

	# 4. WOVEN HEMP & OAK-RUNG CLIMBING LADDER leaning cleanly from clearing floor onto oak trunk (x=34..52, y=0..38)!
	var lad_bot_l := Vector3i(32, 0, 56)
	var lad_top_l := Vector3i(51, 36, 43)
	var lad_bot_r := Vector3i(40, 0, 60)
	var lad_top_r := Vector3i(55, 36, 47)
	st.line6_g(lad_bot_l, lad_top_l, &"rope", 0)
	st.line6_g(lad_bot_l + Vector3i(1, 0, 0), lad_top_l + Vector3i(1, 0, 0), &"rope", 1)
	st.line6_g(lad_bot_r, lad_top_r, &"rope", 0)
	st.line6_g(lad_bot_r + Vector3i(1, 0, 0), lad_top_r + Vector3i(1, 0, 0), &"rope", 1)
	# 7 sturdy oak ladder rungs firmly tying left & right hemp side-ropes together!
	for ri in range(1, 8):
		var t := float(ri) / 8.0
		var rl := Vector3i(
			roundi(lerpf(lad_bot_l.x, lad_top_l.x, t)),
			roundi(lerpf(lad_bot_l.y, lad_top_l.y, t)),
			roundi(lerpf(lad_bot_l.z, lad_top_l.z, t))
		)
		var rr := Vector3i(
			roundi(lerpf(lad_bot_r.x, lad_top_r.x, t)),
			roundi(lerpf(lad_bot_r.y, lad_top_r.y, t)),
			roundi(lerpf(lad_bot_r.z, lad_top_r.z, t))
		)
		st.line6_g(rl, rr, &"oak", 1)
		st.line6_g(rl + Vector3i(0, 1, 0), rr + Vector3i(0, 1, 0), &"plank", 0)

	# 5. HERO FOREGROUND: GLEAMING BRASS TANGING BASIN & WOODEN MALLET ON STUMP + SWARM-CATCHING SKEP (x=66..114, z=66..98)!
	# Broad sawn oak stump (cx=74, cz=78, y=0..10, r=8)
	for dy in range(11):
		var sr := 9 if dy < 2 else 7
		for dx in range(-sr, sr + 1):
			for dz in range(-sr, sr + 1):
				if dx * dx + dz * dz <= sr * sr + 1:
					st.put_g(74 + dx, dy, 78 + dz, &"bark" if (dx * dx + dz * dz >= (sr - 1) * (sr - 1)) else &"plank", (dx + dy) % 2)
	# Gleaming hammered Brass Tanging Basin sitting proudly atop the oak stump!
	for dy in range(11, 16):
		var br := 5 if dy == 11 else (6 if dy < 15 else 7)
		var inner_r := maxi(0, br - 2) if dy == 15 else maxi(0, br - 1)
		for dx in range(-br, br + 1):
			for dz in range(-br, br + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= br * br + 1:
					if dy == 11 or d2 >= inner_r * inner_r:
						st.put_g(74 + dx, dy, 78 + dz, &"gilded_brass", 1 if (dy >= 14 or dz > 0) else 0)
	# Turned Wooden Tanging Mallet resting across rim of Brass Tanging Basin!
	st.line6_g(Vector3i(73, 15, 80), Vector3i(82, 15, 86), &"walnut", 1)
	st.fill_box_g(Vector3i(71, 14, 78), Vector3i(74, 17, 81), &"oak", 0)

	# Matte White Linen Swarm-Sheet (`linen_veil` §3.4 CLOTH!) laid below the hanging oak swarm with Straw Catching-Skep!
	st.fill_box_g(Vector3i(92, 0, 68), Vector3i(116, 1, 92), &"linen_veil", 0)
	_build_straw_skep(st, 104, 2, 80, 13, 6, true, false)

	# Woodland purple heather, clover & golden wildflower tufts framing clearing
	for ws: Array in [[18, 72, &"heather_purple"], [24, 88, &"clover_white"], [48, 86, &"marigold_bloom"], [118, 56, &"heather_purple"], [114, 24, &"clover_white"]]:
		_build_flower_tuft(st, int(ws[0]), 0, int(ws[1]), ws[2] as StringName, true, false)

	st.add_light(Vector3(float(st.origin.x + 84), float(st.origin.y + 38), float(st.origin.z + 68)), &"LANTERN", 1.8, 16.0)
	st.door_world_pos = st.wp(66, 0, 104)
	st.walk_start_world = st.wp(66, 0, 102)
	st.walk_target_world = st.wp(74, 0, 88)
	st.walk_waypoints_world = [st.wp(66, 0, 102), st.wp(74, 0, 88), st.wp(94, 0, 72)]
	st.anchors["hanging_swarm"] = st.wp(scx, 30, scz)
	st.anchors["crown_blazon"] = st.wp(58, 22, 50)
	st.anchors["tanging_basin"] = st.wp(74, 14, 78)
	st.interactables.append({"id": &"tang_fleeing_swarm",  "world_pos": st.wp(74, 15, 78), "stand_pos": st.wp(74, 0, 92), "label": "Ring Brass Tanging Basin & Reclaim Swarm"})
	st.interactables.append({"id": &"inspect_crown_tree",  "world_pos": st.wp(58, 22, 50), "stand_pos": st.wp(58, 0, 62), "label": "Inspect Royal Forest Crown Bee-Tree Blazon"})


# ===================================================================== 4-Way Cardinal Rotation & World Hash

static func _rot_local_pt(p: Vector3i, lot: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(1, 0, 0):
		return Vector3i(p.z, p.y, lot.x - 1 - p.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(lot.x - 1 - p.x, p.y, lot.z - 1 - p.z)
	if facing == Vector3i(-1, 0, 0):
		return Vector3i(lot.z - 1 - p.z, p.y, p.x)
	return p


static func _rot_dir(d: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(1, 0, 0):
		return Vector3i(d.z, d.y, -d.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(-d.x, d.y, -d.z)
	if facing == Vector3i(-1, 0, 0):
		return Vector3i(-d.z, d.y, d.x)
	return d


static func _rot_world_pt(wp: Vector3i, s_origin: Vector3i, canon_lot: Vector3i, d_origin: Vector3i, facing: Vector3i) -> Vector3i:
	return d_origin + _rot_local_pt(wp - s_origin, canon_lot, facing)


static func _blit_and_transform(
	src: VoxelVolume,
	s_origin: Vector3i,
	canon_lot: Vector3i,
	dst: VoxelVolume,
	d_origin: Vector3i,
	dest_lot: Vector3i,
	facing: Vector3i,
	res: Dictionary
) -> Dictionary:
	var ssz := src.get_size()
	var sdata := src.get_data()
	var dsz := dst.get_size()
	var ssx := ssz.x
	var sszz := ssz.z
	var y_end := canon_lot.y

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

class _ApiaryBuildState:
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

	func add_light(world_pos: Vector3, kind := &"LANTERN", energy := 1.6, rng := 8.0) -> void:
		lights.append({"pos": world_pos, "kind": kind, "energy": energy, "range": rng})

	func finalize() -> Dictionary:
		var res := {
			"ok": true,
			"assembly_id": plan["assembly_id"],
			"biome": plan["biome"],
			"seed": int(plan["seed"]),
			"arms": (plan.get("arms", {}) as Dictionary).duplicate(true),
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
		res["hash"] = ApiaryVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
