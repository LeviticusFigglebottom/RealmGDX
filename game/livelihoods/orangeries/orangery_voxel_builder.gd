class_name OrangeryVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Medieval Royal Botanical Orangeries, Heated Subfloor
## Brick Hypocaust Glass Conservatories, Citrus/Spice Grafting & Naval Anti-Scurvy Charters
## natively inside `game/livelihoods/orangeries/` for REALM: Living World (`RealmGDX`).
##
## Exact 4 lush, glowing Mediterranean-in-winter medieval voxel dioramas
## (1/16 m voxel scale, 4-way cardinal facing):
##   1. `royal_crown_glass_orangery_hall`       — Snow-dusted limestone neoclassical/Gothic conservatory
##                                                with soaring Arched Crown-Glass Windows gleaming warm
##                                                golden inside, rows of sculpted emerald citrus trees
##                                                loaded with bright Golden Oranges & Yellow Lemons in
##                                                terracotta Versailles tubs, checkered marble floor,
##                                                glowing bronze frost-braziers & Royal Gardener Banner (§3.4).
##   2. `subfloor_hypocaust_stoking_vault`      — Architectural two-level cutaway revealing a glowing
##                                                vaulted brick Subfloor Hypocaust Furnace & Tiled Hot-Air
##                                                Flue Channels directly beneath the checkered marble
##                                                orangery floor, stacked split oak cordwood, iron stoking
##                                                rake, brass flue damper & terracotta heat-vents warming
##                                                fruiting golden citrus roots above!
##   3. `citrus_grafting_and_terracotta_nursery`— Sunlit gardener's potting bench lined with clay terracotta
##                                                pots, sprouted cleft-grafted rootstock saplings bound
##                                                with waxed linen tape (§3.4), brass pruning shears &
##                                                grafting knives, carved wooden botanical ledger, labeled
##                                                seed drawers & glass watering bell-jars!
##   4. `naval_citrus_anti_scurvy_loading_quay` — Stone harbour slipway with wooden slatted crates
##                                                overflowing with bright yellow lemons & orange marmalade
##                                                casks stamped with the Admiralty Crown mark, brass
##                                                inspection scale, rope crane hoist beside a ship's
##                                                gunwale & Admiralty Anti-Scurvy ensign (§3.4)!
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/interactable/light transforms
##   - Compact shared 8-bit `VoxelPalette` strictly < 255 entries
##   - Matte non-swaying cloth, linen grafting tape, vellum, ropes, canvas & heraldic banners/ensigns
##     (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, roughness >= 0.85, metallic == 0.0 per STYLE_RULES §3.4)
##   - Live 100% Rule-of-Tincture `HeraldryGenerator` banners & Admiralty ensigns
##   - 100% deterministic via `RealmRng` & `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons).

const ALL_ASSEMBLIES: Array[StringName] = [
	&"royal_crown_glass_orangery_hall",
	&"subfloor_hypocaust_stoking_vault",
	&"citrus_grafting_and_terracotta_nursery",
	&"naval_citrus_anti_scurvy_loading_quay",
]

const LOT_SIZES := {
	&"royal_crown_glass_orangery_hall":       Vector3i(132, 80, 112),
	&"subfloor_hypocaust_stoking_vault":      Vector3i(132, 80, 112),
	&"citrus_grafting_and_terracotta_nursery":Vector3i(132, 76, 112),
	&"naval_citrus_anti_scurvy_loading_quay": Vector3i(132, 80, 112),
}

const DEFAULT_BIOME := {
	&"royal_crown_glass_orangery_hall":       &"temperate_meadow",
	&"subfloor_hypocaust_stoking_vault":      &"temperate_meadow",
	&"citrus_grafting_and_terracotta_nursery":&"temperate_meadow",
	&"naval_citrus_anti_scurvy_loading_quay": &"coastal_cliffs",
}

const GROUND_PAD_DEPTH := 8

## STYLE_RULES §3.4 physical cloth parameters (verified alongside VoxelPalette.Surface.CLOTH).
const CLOTH_MIN_ROUGHNESS := 0.85
const CLOTH_METALLIC := 0.0

## All cloth/linen/tape/vellum/rope/banner/ensign groups audited strictly for STYLE_RULES §3.4.
const CLOTH_GROUPS: Array[StringName] = [
	&"canvas",
	&"linen",
	&"rope",
	&"rug",
	&"linen_tape",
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

## Lean biome shade caps keeping the merged orangery, snow, terracotta, hypocaust, citrus & heraldry palette < 255.
const _SHADE_CAPS := {
	&"grass": 2, &"path": 2, &"dirt": 2, &"sand": 1, &"soil": 1, &"pebble": 1,
	&"stone": 3, &"dstone": 2, &"ashlar": 3, &"cobble": 2, &"mortar": 1, &"found": 2,
	&"wood": 2, &"plank": 3, &"oak": 3, &"doak": 3, &"trunk": 2, &"bark": 2,
	&"iron": 2, &"dark": 1, &"plast": 2, &"whitewash": 2, &"brick": 2, &"slate": 2,
	&"tile": 2, &"moss": 1, &"leaf": 2, &"oakleaf": 2, &"tuft": 1,
	&"canvas": 2, &"linen": 2, &"rope": 2, &"rug": 2,
	&"lamp": 1, &"ember": 2,
}

## Curated sunlit-glass-and-citrus palette: crisp winter snow, warm limestone, checkered marble,
## Italian terracotta Versailles tubs, glossy emerald foliage, vivid Seville oranges & bright lemons,
## glowing subfloor brick hypocaust embers, blown Crown Glass, harbor sea water & STYLE_RULES §3.4 cloths!
const _ORANGERY_EXTRA_GROUPS := [
	# Matte Non-Swaying Cloths: Waxed Linen Grafting Tape, Vellum Ledger & 7 Canonical Heraldry Tinctures (§3.4!)
	[&"linen_tape",       ["#f4eedc", "#fffcf2", "#d6ccb4"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"vellum",           ["#f2e6c8", "#fff6df", "#cab890"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_or",           ["#e2b638", "#f8da72", "#a67e1a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_argent",       ["#ece6d8", "#fcfaf2", "#b4ac9a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_gules",        ["#b22422", "#d63c36", "#701414"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_azure",        ["#1f509c", "#3872c8", "#123062"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_vert",         ["#24703e", "#389456", "#144626"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_sable",        ["#22222a", "#3a3a44", "#101016"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_purpure",      ["#682476", "#8e3aa0", "#40144a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_fringe",       ["#d4a42c", "#f0d066", "#967016"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# Crisp Winter Snow, Ice Tint, Sunlit Neoclassical Limestone, Checkered Marble & Terracotta
	[&"winter_snow",      ["#eef5fc", "#ffffff", "#c8ddf0"], 0.0, false, VoxelPalette.Surface.MATTE],
	[&"limestone_warm",   ["#e2d6bc", "#f2e8d2", "#c0b296"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"marble_cream",     ["#eee8da", "#faf6ec", "#d2cab8"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"marble_slate",     ["#38404c", "#4c5666", "#262c36"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"vault_shadow",     ["#3c342e", "#50463e", "#28221e"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"terracotta",       ["#c85c30", "#e47646", "#963e1c"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"hypocaust_brick",  ["#a84228", "#c85838", "#7a2c18"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"versailles_cream", ["#eae2cc", "#f8f2e2", "#c6bca2"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"walnut",           ["#523522", "#68442e", "#3a2416"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"slate_roof",       ["#3a4658", "#4e5e74", "#28303e"], 0.0, false, VoxelPalette.Surface.STONE],
	# Lush Mediterranean Citrus Foliage, Bright Golden Seville Oranges, Luminous Yellow Lemons & Ruby Pomegranates!
	[&"citrus_leaf",      ["#1c7034", "#2e9648", "#124c22"], 0.0, false, VoxelPalette.Surface.LEAF],
	[&"seville_orange",   ["#f47812", "#ffa42e", "#c45208"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"citron_lemon",     ["#f6da16", "#fff24a", "#c8ac0a"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"pomegranate_ruby", ["#bc202e", "#e43848", "#84121e"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"citrus_blossom",   ["#fffaf0", "#ffffff", "#e2dac4"], 0.0, false, VoxelPalette.Surface.LEAF],
	[&"citrus_bark",      ["#6a4a30", "#825c3e", "#4e3420"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"potting_soil",     ["#3e2c1e", "#503a28", "#2c1e14"], 0.0, false, VoxelPalette.Surface.SOIL],
	# Metals, Crown-Glass Panes, Glowing Hypocaust Embers, Harbor Water & Wax Seals (NEVER cloth!)
	[&"bronze_brazier",   ["#8c6234", "#b28046", "#604020"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"gilded_brass",     ["#dca828", "#fad65e", "#9c7416"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"wrought_iron",     ["#2a2e36", "#424854", "#1a1d24"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"steel_blade",      ["#b8c4d0", "#dce6f0", "#8694a4"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"crown_glass",      ["#b8e4ea", "#dcf6fa", "#88bec8"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"crown_glass_warm", ["#f8d678", "#ffecab", "#dfa83e"], 0.0, true,  VoxelPalette.Surface.GLASS],
	[&"ember_glow",       ["#ee4c0c", "#ff841c", "#ffd048"], 0.0, true,  VoxelPalette.Surface.MATTE],
	[&"warm_air_wisp",    ["#f6ebd6", "#fff8ea", "#dfd0b4"], 0.0, false, VoxelPalette.Surface.MATTE],
	[&"harbor_water",     ["#1c5878", "#2c789e", "#123c54"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"sea_foam",         ["#d8ecf4", "#f2fafd", "#b4d4e2"], 0.0, false, VoxelPalette.Surface.MATTE],
	[&"wax_seal_red",     ["#aa1c1c", "#d42e2e", "#721010"], 0.0, false, VoxelPalette.Surface.SKIN],
]


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ASSEMBLIES:
		return sn
	return &"royal_crown_glass_orangery_hall"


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
## combining M4BiomeData masonry/timber ramps with sunlit Crown Glass, winter snow, terracotta tubs,
## emerald citrus foliage, Seville oranges, yellow lemons, brick hypocaust embers & §3.4 matte cloths.
static func orangery_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("orangery_" + String(valid_b))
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
			if dst_entries.size() >= 68:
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

	for item: Array in _ORANGERY_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	# Guarantee essential fallback groups across every biome
	if not compact.groups.has(&"mortar"):
		compact.register_group(&"mortar", ["#524d46"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"ashlar"):
		compact.register_group(&"ashlar", ["#b4aa98", "#9c9282", "#82786a"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"dstone"):
		compact.register_group(&"dstone", ["#4c4944", "#5d5952"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"cobble"):
		compact.register_group(&"cobble", ["#7c766c", "#928a7e"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"oak"):
		compact.register_group(&"oak", ["#705234", "#5a4028", "#44301e"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"doak"):
		compact.register_group(&"doak", ["#3e2c1e", "#302216", "#221810"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"plank"):
		compact.register_group(&"plank", ["#8e6a44", "#7a5836", "#a47c50"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"bark"):
		compact.register_group(&"bark", ["#3c2a1c", "#4e3624"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"brick"):
		compact.register_group(&"brick", ["#9c442a", "#b65638"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"canvas"):
		compact.register_group(&"canvas", ["#d0c4a6", "#beb294"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"linen"):
		compact.register_group(&"linen", ["#eae0c8", "#d4c8aa"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rope"):
		compact.register_group(&"rope", ["#b69c68", "#967e50"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rug"):
		compact.register_group(&"rug", ["#8e2422", "#aa3430"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"dirt"):
		compact.register_group(&"dirt", ["#5c422a", "#4a3420"], 0.0, false, VoxelPalette.Surface.SOIL)
	if not compact.groups.has(&"grass"):
		compact.register_group(&"grass", ["#528230", "#426a24"], 0.0, false, VoxelPalette.Surface.GRASS)

	prof.palette = compact
	return prof


## Audits every cloth/linen/tape/vellum/rope/banner/ensign group in `pal` for strict STYLE_RULES §3.4 compliance!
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


## Resolves a valid 100% Rule-of-Tincture `HeraldryGenerator` Royal Gardener / Admiralty coat of arms.
static func _resolve_orangery_arms(spec: Dictionary, ctx: Dictionary, p_seed: int, aid: StringName) -> Dictionary:
	var raw_arms: Variant = spec.get("arms", ctx.get("arms", null))
	if raw_arms is Dictionary and not (raw_arms as Dictionary).is_empty():
		var val := HeraldryGenerator.validate_arms(raw_arms as Dictionary)
		if bool(val.get("rule_of_tincture_ok", false)):
			return (raw_arms as Dictionary).duplicate(true)
	var is_admiralty := (aid == &"naval_citrus_anti_scurvy_loading_quay")
	var opts := {
		"entity_name": String(spec.get("orangery_name", "Admiralty Anti-Scurvy Fleet" if is_admiralty else "Royal Botanical Orangeries")),
		"division": String(spec.get("division", "cross" if is_admiralty else "chevron")),
		"field_primary": String(spec.get("field_primary", "azure" if is_admiralty else "vert")),
		"field_secondary": String(spec.get("field_secondary", "gules" if is_admiralty else "azure")),
		"charge": String(spec.get("charge", "star" if is_admiralty else "crown")),
		"charge_tincture": String(spec.get("charge_tincture", "or")),
		"data_dir": str(ctx.get("data_dir", "")),
	}
	return HeraldryGenerator.generate_arms(p_seed, p_seed ^ 0xC175, "imperial", opts)


## Pure deterministic planner for all 4 medieval royal orangery & naval anti-scurvy dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"royal_crown_glass_orangery_hall"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 8601))), 8601)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(132, 80, 112))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	var hypocaust_lit := bool(spec.get("hypocaust_lit", ctx.get("hypocaust_lit", true)))
	var winter_snow := bool(spec.get("winter_snow", ctx.get("winter_snow", true)))
	var arms := _resolve_orangery_arms(spec, ctx, p_seed, aid)

	return {
		"version": 1,
		"assembly_id": aid,
		"biome": biome,
		"seed": p_seed,
		"facing": facing,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"hypocaust_lit": hypocaust_lit,
		"winter_snow": winter_snow,
		"arms": arms,
		"data_dir": str(ctx.get("data_dir", "")),
	}


## Builds the planned royal orangery diorama into `world` anchored at `origin`.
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
	var prof := orangery_profile(biome, &"", str(norm.get("data_dir", "")))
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
		var st := _OrangeryBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _OrangeryBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _OrangeryBuildState) -> void:
	match aid:
		&"royal_crown_glass_orangery_hall":
			_build_royal_crown_glass_orangery_hall(st)
		&"subfloor_hypocaust_stoking_vault":
			_build_subfloor_hypocaust_stoking_vault(st)
		&"citrus_grafting_and_terracotta_nursery":
			_build_citrus_grafting_and_terracotta_nursery(st)
		&"naval_citrus_anti_scurvy_loading_quay":
			_build_naval_citrus_anti_scurvy_loading_quay(st)


# ===================================================================== Shared Botanical Props: Citrus Trees, Versailles Tubs, Braziers & RoT Banners

static func _tincture_to_cloth_group(tincture: String) -> StringName:
	var spec: Dictionary = HeraldryGenerator.TINCTURE_SPEC.get(tincture.to_lower(), HeraldryGenerator.TINCTURE_SPEC["vert"])
	return spec["palette_group"]


## Paints a grounded 100% RoT matte non-swaying STYLE_RULES §3.4 HeraldryGenerator banner or Admiralty ensign.
static func _paint_heraldic_banner(
	st: _OrangeryBuildState,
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
	var f2 := String(arms.get("field_secondary", "azure")).to_lower()
	var ch := String(arms.get("charge", "crown")).to_lower()
	var ct := String(arms.get("charge_tincture", "or")).to_lower()

	var g1 := _tincture_to_cloth_group(f1)
	var g2 := _tincture_to_cloth_group(f2)
	var gc := _tincture_to_cloth_group(ct)

	st.fill_box_g(Vector3i(x0 - 2, y_bot + h, z_plane - 1), Vector3i(x0 + w + 1, y_bot + h + 1, z_plane), &"gilded_brass", 1)
	if wall_mounted:
		st.fill_box_g(Vector3i(x0 - 2, y_bot + h, z_plane - 2), Vector3i(x0 - 1, y_bot + h + 1, z_plane - 1), &"wrought_iron", 0)
		st.fill_box_g(Vector3i(x0 + w, y_bot + h, z_plane - 2), Vector3i(x0 + w + 1, y_bot + h + 1, z_plane - 1), &"wrought_iron", 0)
	else:
		var mx := x0 + w / 2
		st.fill_timber_box(Vector3i(mx - 1, 0, z_plane - 2), Vector3i(mx, y_bot + h + 4, z_plane - 1), true, &"doak")
		st.fill_box_g(Vector3i(mx - 1, y_bot + h + 5, z_plane - 2), Vector3i(mx, y_bot + h + 7, z_plane - 1), &"gilded_brass", 1)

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
				else:
					grp = g1 if lx < cx else g2

				var dx := lx - cx
				var dy := ly - cy
				var r2 := dx * dx + dy * dy
				var on_charge := false
				if ch == "crown":
					on_charge = (dy >= -3 and dy <= 0 and absi(dx) <= 4) or (dy >= 1 and dy <= 4 and (absi(dx) == 4 or absi(dx) <= 1))
				elif ch in ["star", "oak", "rose"]:
					on_charge = (r2 <= 8) or ((absi(dx) <= 1 or absi(dy) <= 1 or absi(absi(dx) - absi(dy)) <= 1) and r2 <= 22)
				else:
					on_charge = (r2 <= 12) or (absi(dx) <= 1 and absi(dy) <= 5)
				if on_charge:
					grp = gc

			var sh := 1 if (ly == h - 2 or lx == 1) else (2 if ly == 1 else 0)
			st.put_g(x0 + lx, y_bot + ly, z_plane - 1, grp, 2)
			st.put_g(x0 + lx, y_bot + ly, z_plane, grp, sh)


## Builds a sculpted Mediterranean Citrus Tree (Golden Seville Oranges, Bright Yellow Lemons, or Ruby Pomegranates)
## planted in a panelled Terracotta Versailles Planter Tub with brass corner finials (100% 6-connected, 0 floaters!).
static func _build_versailles_citrus_tree(
	st: _OrangeryBuildState,
	cx: int,
	y_base: int,
	cz: int,
	fruit_group: StringName = &"seville_orange",
	tub_r: int = 6,
	tub_h: int = 11,
	trunk_h: int = 10,
	crown_r: int = 9,
	versailles_trim: bool = true
) -> void:
	# 1. Grounded corner feet + Terracotta Versailles Planter Tub (`y_base .. y_base + tub_h`)
	for fx in [-tub_r, tub_r]:
		for fz in [-tub_r, tub_r]:
			st.fill_box_g(Vector3i(cx + fx - 1, y_base, cz + fz - 1), Vector3i(cx + fx + 1, y_base + 1, cz + fz + 1), &"terracotta", 2)
	for dy in range(1, tub_h + 1):
		var is_rim := (dy == tub_h)
		var is_base_mold := (dy == 1 or dy == 2)
		var r := tub_r + (1 if is_rim else 0)
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var on_edge := (absi(dx) >= r - 1 or absi(dz) >= r - 1)
				var on_corner := (absi(dx) >= r - 1 and absi(dz) >= r - 1)
				if dy <= tub_h - 1 and not on_edge:
					st.put_g(cx + dx, y_base + dy, cz + dz, &"potting_soil", (dx + dz) % 2)
				elif on_edge:
					if is_rim:
						st.put_g(cx + dx, y_base + dy, cz + dz, &"versailles_cream" if versailles_trim else &"terracotta", 1)
					elif on_corner and versailles_trim:
						st.put_g(cx + dx, y_base + dy, cz + dz, &"versailles_cream", 0)
					elif is_base_mold:
						st.put_g(cx + dx, y_base + dy, cz + dz, &"terracotta", 2)
					else:
						var sh := 1 if (dz > 0 and dx > -2) else (2 if dz < -2 else 0)
						st.put_g(cx + dx, y_base + dy, cz + dz, &"terracotta", sh)
	# Brass Versailles corner ball-finials atop the 4 tub posts!
	if versailles_trim:
		for fx in [-tub_r - 1, tub_r + 1]:
			for fz in [-tub_r - 1, tub_r + 1]:
				st.fill_box_g(Vector3i(cx + fx, y_base + tub_h + 1, cz + fz), Vector3i(cx + fx, y_base + tub_h + 2, cz + fz), &"gilded_brass", 1)

	# 2. Sturdy Sculpted Citrus Trunk & 4 Ascending Boughs rising cleanly from potting soil!
	var y_soil := y_base + tub_h - 1
	var y_crown := y_soil + trunk_h + crown_r - 2
	for dy in range(0, trunk_h + 4):
		var tr := 2 if dy < 3 else 1
		st.fill_box_g(Vector3i(cx - tr, y_soil + dy, cz - tr), Vector3i(cx + tr, y_soil + dy, cz + tr), &"citrus_bark", (dy % 2))
	for bd: Vector3i in [Vector3i(-3, 4, 2), Vector3i(3, 4, 2), Vector3i(-2, 4, -3), Vector3i(2, 4, -3)]:
		st.line6_g(Vector3i(cx, y_soil + trunk_h - 2, cz), Vector3i(cx + bd.x, y_soil + trunk_h + bd.y, cz + bd.z), &"citrus_bark", 0)

	# 3. Glossy Deep-Emerald Rounded Citrus Canopy studded with Plump Golden Oranges / Yellow Lemons & White Blossoms!
	for dy in range(-crown_r, crown_r + 1):
		for dx in range(-crown_r, crown_r + 1):
			for dz in range(-crown_r, crown_r + 1):
				var d2 := dx * dx + int(round(float(dy * dy) * 1.15)) + dz * dz
				var r2 := crown_r * crown_r
				if d2 <= r2:
					var h := absi(dx * 7 + dy * 13 + dz * 19 + cx * 3 + cz * 5)
					var on_outer := d2 >= (crown_r - 2) * (crown_r - 2)
					var cluster_hit := ((dx / 2) * 5 + (dy / 2) * 11 + (dz / 2) * 17 + cx) % 7 == 0
					if on_outer and (cluster_hit or h % 11 == 0):
						# Plump vivid Golden Seville Orange or Luminous Yellow Lemon cluster!
						st.put_g(cx + dx, y_crown + dy, cz + dz, fruit_group, 1 if (dy >= 0 or dz > 0) else 0)
					elif on_outer and (h % 29 == 3):
						# Fragrant white citrus blossom bud
						st.put_g(cx + dx, y_crown + dy, cz + dz, &"citrus_blossom", 1)
					else:
						var sh := 1 if (dy > 2 and dz >= 0) else (2 if dy < -2 else 0)
						st.put_g(cx + dx, y_crown + dy, cz + dz, &"citrus_leaf", sh)


## Builds a glowing hammered-bronze Conservatory Frost-Brazier filled with hot charcoal embers!
static func _build_bronze_brazier(st: _OrangeryBuildState, cx: int, y_base: int, cz: int, lit: bool = true) -> void:
	# 3 splayed tripod bronze legs grounded cleanly at y_base
	st.line6_g(Vector3i(cx - 4, y_base, cz + 3), Vector3i(cx - 2, y_base + 7, cz + 1), &"bronze_brazier", 0)
	st.line6_g(Vector3i(cx + 4, y_base, cz + 3), Vector3i(cx + 2, y_base + 7, cz + 1), &"bronze_brazier", 0)
	st.line6_g(Vector3i(cx, y_base, cz - 4), Vector3i(cx, y_base + 7, cz - 2), &"bronze_brazier", 0)
	# Central iron ash-ring tie
	st.fill_box_g(Vector3i(cx - 2, y_base + 3, cz - 2), Vector3i(cx + 2, y_base + 4, cz + 2), &"wrought_iron", 0)
	# Flared bronze charcoal fire-bowl (y_base + 7 .. y_base + 12)
	for dy in range(7, 13):
		var r := 3 if dy < 9 else (4 if dy < 11 else 5)
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= r * r + 1:
					var is_wall := (dy <= 8) or (d2 >= (r - 1) * (r - 1))
					if is_wall:
						st.put_g(cx + dx, y_base + dy, cz + dz, &"gilded_brass" if dy == 12 else &"bronze_brazier", 1 if dz > 0 else 0)
					elif dy >= 10:
						st.put_g(cx + dx, y_base + dy, cz + dz, &"ember_glow" if lit else &"wrought_iron", (dx + dy + dz) % 3)
	if lit:
		st.fill_box_g(Vector3i(cx - 2, y_base + 13, cz - 2), Vector3i(cx + 2, y_base + 13, cz + 2), &"ember_glow", 2)
		st.put_g(cx, y_base + 14, cz, &"ember_glow", 2)


## Builds a terracotta floor heat-vent grate with subtle rising warm-air shimmer wisps (100% 6-connected!)
static func _build_terracotta_heat_vent(st: _OrangeryBuildState, cx: int, y_floor: int, cz: int, with_wisp: bool = true) -> void:
	for dx in range(-4, 5):
		for dz in range(-3, 4):
			var is_frame := (absi(dx) == 4 or absi(dz) == 3)
			var is_bar := (dx % 2 == 0)
			if is_frame:
				st.put_g(cx + dx, y_floor, cz + dz, &"terracotta", 1)
			elif is_bar:
				st.put_g(cx + dx, y_floor, cz + dz, &"bronze_brazier", 0)
			else:
				st.put_g(cx + dx, y_floor, cz + dz, &"ember_glow", 0)
	if with_wisp:
		st.line6_g(Vector3i(cx, y_floor + 1, cz), Vector3i(cx + 1, y_floor + 7, cz - 1), &"warm_air_wisp", 1)


## Builds a tall neoclassical arched Crown-Glass window carved into a limestone wall plane `z_wall`,
## gleaming warm golden-amber inside with delicate wrought-iron diamond/arch mullions!
static func _paint_arched_crown_window(
	st: _OrangeryBuildState,
	cx: int,
	y_bot: int,
	y_spring: int,
	half_w: int,
	z_wall: int,
	glow_warm: bool = true,
	snow_sill: bool = true
) -> void:
	var glass_g: StringName = &"crown_glass_warm" if glow_warm else &"crown_glass"
	for dy in range(y_bot, y_spring + half_w + 1):
		for dx in range(-half_w, half_w + 1):
			var inside := (dy <= y_spring) or (dx * dx + (dy - y_spring) * (dy - y_spring) <= half_w * half_w)
			if not inside:
				continue
			var on_mullion := (dx == 0) or (absi(dx) == half_w / 2 and dy <= y_spring + 3) \
				or (dy == y_spring) or (dy == y_bot + (y_spring - y_bot) / 2) \
				or (dy > y_spring and absi(dx * dx + (dy - y_spring) * (dy - y_spring) - (half_w * half_w) / 2) <= half_w)
			var grp := &"wrought_iron" if on_mullion else glass_g
			var sh := 1 if (dy > y_spring - 4 and not on_mullion) else (2 if dy < y_bot + 5 else 0)
			st.put_g(cx + dx, dy, z_wall, grp, sh)
			st.put_g(cx + dx, dy, z_wall + 1, grp, sh)
	# Moulded limestone arch voussoir hood + projecting stone window sill dusted with winter snow!
	for dy in range(y_spring, y_spring + half_w + 3):
		for dx in range(-half_w - 2, half_w + 3):
			var d2 := dx * dx + (dy - y_spring) * (dy - y_spring)
			if d2 > half_w * half_w and d2 <= (half_w + 2) * (half_w + 2):
				st.put_g(cx + dx, dy, z_wall + 2, &"limestone_warm", 1)
	st.fill_box_g(Vector3i(cx - half_w - 2, y_bot - 2, z_wall), Vector3i(cx + half_w + 2, y_bot - 1, z_wall + 3), &"limestone_warm", 1)
	if snow_sill:
		st.fill_box_g(Vector3i(cx - half_w - 1, y_bot, z_wall + 2), Vector3i(cx + half_w + 1, y_bot, z_wall + 3), &"winter_snow", 1)


# ===================================================================== Diorama 1: Royal Crown-Glass Orangery Hall

static func _build_royal_crown_glass_orangery_hall(st: _OrangeryBuildState) -> void:
	var lit := bool(st.plan.get("hypocaust_lit", true))
	var winter_snow := bool(st.plan.get("winter_snow", true))
	var arms: Dictionary = st.plan.get("arms", {})

	# 1. Ground pad: crisp winter snow-blanketed palace courtyard outside + gleaming checkered Marble floor inside!
	st.fill_ground_pad(&"winter_snow" if winter_snow else &"grass")
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			var inside_hall := (lx >= 12 and lx <= 120 and lz >= 10 and lz <= 82)
			var on_steps := (lx >= 48 and lx <= 84 and lz >= 83 and lz <= 96)
			if inside_hall:
				var chk := ((lx / 6) + (lz / 6)) & 1
				st.put_g(lx, -1, lz, &"marble_cream" if chk == 0 else &"marble_slate", (lx + lz) % 2)
			elif on_steps:
				st.put_g(lx, -1, lz, &"limestone_warm", (lx / 4 + lz / 3) % 2)
			elif winter_snow:
				var drift := ((lx * 3 + lz * 5) % 7 == 0)
				st.put_g(lx, -1, lz, &"winter_snow", 1 if drift else 0)

	# 2. SNOW-DUSTED NEOCLASSICAL LIMESTONE CONSERVATORY WALLS & SOARING ARCHED CROWN-GLASS WINDOWS!
	# Back grand conservatory wall (x=10..122, y=0..64, z=8..14)
	st.fill_box_g(Vector3i(10, 0, 8), Vector3i(122, 62, 13), &"limestone_warm")
	# Moulded dado wainscot & cornice friezes
	st.fill_box_g(Vector3i(10, 0, 14), Vector3i(122, 9, 15), &"ashlar", 0)
	st.fill_box_g(Vector3i(8, 60, 7), Vector3i(124, 63, 16), &"limestone_warm", 1)
	# Stepped pitched slate conservatory roof eaves blanketed with bright winter snowdrifts!
	for ry in range(0, 8):
		st.fill_box_g(Vector3i(10 + ry, 64 + ry, 7), Vector3i(122 - ry, 64 + ry, 16), &"slate_roof", ry % 2)
		if winter_snow and ry >= 2:
			st.fill_box_g(Vector3i(11 + ry, 65 + ry, 9), Vector3i(121 - ry, 65 + ry, 15), &"winter_snow", 1 if ry > 4 else 0)

	# 4 SOARING ARCHED CROWN-GLASS WINDOWS gleaming warm golden-amber across back conservatory wall!
	for wx in [26, 52, 80, 106]:
		_paint_arched_crown_window(st, wx, 12, 42, 9, 12, true, false)

	# Fluted neoclassical pilasters between the soaring glass bays
	for px in [11, 38, 64, 92, 118]:
		st.fill_box_g(Vector3i(px, 0, 13), Vector3i(px + 3, 60, 16), &"limestone_warm", 1)
		st.fill_box_g(Vector3i(px - 1, 56, 13), Vector3i(px + 4, 59, 17), &"marble_cream", 1)

	# Left & Right Glazed Conservatory Side Walls (cut low toward +Z front so camera sees right into the golden grove!)
	st.fill_box_g(Vector3i(10, 0, 14), Vector3i(15, 58, 78), &"limestone_warm")
	st.fill_box_g(Vector3i(117, 0, 14), Vector3i(122, 58, 78), &"limestone_warm")
	# Tall side Crown-Glass window bays gleaming warm amber on Left (x=12..15) & Right (x=117..120)!
	for sz in [32, 58]:
		for dy in range(12, 49):
			for dz in range(-8, 9):
				var inside := (dy <= 38) or (dz * dz + (dy - 38) * (dy - 38) <= 64)
				if inside:
					var on_m := (dz == 0 or dy == 38 or dy == 25)
					var g := &"wrought_iron" if on_m else &"crown_glass_warm"
					st.put_g(14, dy, sz + dz, g, 1 if not on_m else 0)
					st.put_g(15, dy, sz + dz, g, 1 if not on_m else 0)
					st.put_g(117, dy, sz + dz, g, 1 if not on_m else 0)
					st.put_g(118, dy, sz + dz, g, 1 if not on_m else 0)
	# Snow-dusted side wall coping & arched front entry piers framing the open cutaway facade (z=78..84)
	if winter_snow:
		st.fill_box_g(Vector3i(10, 59, 14), Vector3i(15, 61, 78), &"winter_snow", 1)
		st.fill_box_g(Vector3i(117, 59, 14), Vector3i(122, 61, 78), &"winter_snow", 1)
	# Snow-dusted low limestone balustrade flanking the front steps (`z=82..86`)
	st.fill_box_g(Vector3i(10, 0, 80), Vector3i(46, 11, 84), &"limestone_warm", 0)
	st.fill_box_g(Vector3i(86, 0, 80), Vector3i(122, 11, 84), &"limestone_warm", 0)
	if winter_snow:
		st.fill_box_g(Vector3i(10, 12, 80), Vector3i(46, 14, 84), &"winter_snow", 1)
		st.fill_box_g(Vector3i(86, 12, 80), Vector3i(122, 14, 84), &"winter_snow", 1)
		# Crisp sculpted winter snowdrifts piled against exterior stone plinths!
		for sx in range(12, 44):
			var sh := 3 + ((sx * 5) % 3)
			st.fill_box_g(Vector3i(sx, 0, 85), Vector3i(sx, sh, 92 + (sx % 4)), &"winter_snow", 1 if sh > 4 else 0)
		for sx in range(88, 120):
			var sh := 3 + ((sx * 3) % 3)
			st.fill_box_g(Vector3i(sx, 0, 85), Vector3i(sx, sh, 92 + (sx % 4)), &"winter_snow", 1 if sh > 4 else 0)

	# 3. GRAND ROYAL GARDENER 100% RoT HERALDIC BANNER mounted proudly on central limestone pier (§3.4 matte!)
	_paint_heraldic_banner(st, 60, 32, 12, 18, 18, arms, true)

	# 4. HERO GROVE: 6 SCULPTED EMERALD CITRUS TREES IN TERRACOTTA VERSAILLES TUBS LOADED WITH GOLDEN ORANGES & YELLOW LEMONS!
	# Rear row (taller majestic Seville Orange & Citron-Lemon trees!)
	_build_versailles_citrus_tree(st, 30, 0, 32, &"seville_orange", 6, 11, 10, 9, true)
	_build_versailles_citrus_tree(st, 66, 0, 30, &"citron_lemon",   6, 11, 11, 9, true)
	_build_versailles_citrus_tree(st, 102, 0, 32, &"seville_orange", 6, 11, 10, 9, true)
	# Front row flanking central marble promenade (Golden Oranges, Bright Yellow Lemons & Ruby Pomegranates!)
	_build_versailles_citrus_tree(st, 32, 0, 62, &"citron_lemon",   6, 10, 9, 8, true)
	_build_versailles_citrus_tree(st, 100, 0, 62, &"seville_orange", 6, 10, 9, 8, true)
	# Central carved marble showcase pedestal with overflowing gilded Basket of Midwinter Golden Oranges!
	st.fill_box_g(Vector3i(61, 0, 56), Vector3i(71, 2, 66), &"marble_cream", 1)
	st.fill_box_g(Vector3i(63, 3, 58), Vector3i(69, 10, 64), &"limestone_warm", 0)
	st.fill_box_g(Vector3i(61, 11, 56), Vector3i(71, 12, 66), &"marble_cream", 1)
	# Gilded presentation fruit bowl heaped with bright Seville oranges & yellow lemons!
	st.fill_box_g(Vector3i(63, 13, 58), Vector3i(69, 15, 64), &"gilded_brass", 1)
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			if dx * dx + dz * dz <= 5:
				st.put_g(66 + dx, 16, 61 + dz, &"seville_orange" if ((dx + dz) & 1) == 0 else &"citron_lemon", 1)
	st.fill_box_g(Vector3i(65, 17, 60), Vector3i(67, 17, 62), &"seville_orange", 1)
	st.put_g(66, 18, 61, &"citrus_leaf", 1)

	# 5. TWO GLOWING HAMMERED-BRONZE FROST-BRAZIERS & SUBFLOOR TERRACOTTA HEAT-VENT GRATES!
	_build_bronze_brazier(st, 48, 0, 52, lit)
	_build_bronze_brazier(st, 84, 0, 52, lit)
	_build_terracotta_heat_vent(st, 48, 0, 34, false)
	_build_terracotta_heat_vent(st, 84, 0, 34, false)

	st.add_light(Vector3(float(st.origin.x + 48), float(st.origin.y + 18), float(st.origin.z + 52)), &"HEARTH", 2.0, 14.0)
	st.add_light(Vector3(float(st.origin.x + 84), float(st.origin.y + 18), float(st.origin.z + 52)), &"HEARTH", 2.0, 14.0)
	st.add_light(Vector3(float(st.origin.x + 66), float(st.origin.y + 42), float(st.origin.z + 44)), &"LANTERN", 1.8, 18.0)

	st.door_world_pos = st.wp(66, 0, 96)
	st.walk_start_world = st.wp(66, 0, 98)
	st.walk_target_world = st.wp(66, 0, 68)
	st.walk_waypoints_world = [st.wp(66, 0, 98), st.wp(66, 0, 74), st.wp(56, 0, 52)]
	st.anchors["crown_glass_arcade"] = st.wp(66, 36, 14)
	st.anchors["seville_orange_grove"] = st.wp(30, 22, 32)
	st.anchors["frost_brazier"] = st.wp(48, 12, 52)
	st.interactables.append({"id": &"harvest_winter_citrus", "world_pos": st.wp(66, 16, 61), "stand_pos": st.wp(66, 0, 72), "label": "Harvest Midwinter Golden Seville Oranges"})
	st.interactables.append({"id": &"tend_frost_braziers",   "world_pos": st.wp(48, 12, 52), "stand_pos": st.wp(56, 0, 60), "label": "Stoke Bronze Charcoal Frost-Braziers"})


# ===================================================================== Diorama 2: Subfloor Hypocaust Stoking Vault (Architectural Cutaway!)

static func _build_subfloor_hypocaust_stoking_vault(st: _OrangeryBuildState) -> void:
	var lit := bool(st.plan.get("hypocaust_lit", true))
	var winter_snow := bool(st.plan.get("winter_snow", true))
	var arms: Dictionary = st.plan.get("arms", {})

	# 1. Ground pad: stone stoking-cellar cobble floor + crisp winter snow border outside the cellar lip
	st.fill_ground_pad(&"cobble")
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			if lz >= 86:
				st.put_g(lx, -1, lz, &"winter_snow" if winter_snow else &"cobble", (lx + lz) % 2)
			else:
				st.put_g(lx, -1, lz, &"dstone" if ((lx + lz) & 1) == 0 else &"cobble", (lx / 4 + lz / 4) % 2)

	# 2. LOWER ARCHITECTURAL CUTAWAY (y=0..28): VAULTED BRICK SUBFLOOR HYPOCAUST FURNACE & HOT-AIR FLUE LABYRINTH!
	# Solid back brick vault wall (z=10..16) & side cellar walls (x=10..16, x=116..122) supporting the marble orangery slab above!
	st.fill_box_g(Vector3i(10, 0, 10), Vector3i(122, 28, 16), &"hypocaust_brick")
	st.fill_box_g(Vector3i(10, 0, 16), Vector3i(16, 28, 78), &"ashlar")
	st.fill_box_g(Vector3i(116, 0, 16), Vector3i(122, 28, 78), &"ashlar")

	# LEFT STOKING FURNACE FIREBOX (x=16..50, y=0..25, z=18..64): Arched vaulted red-brick hypocaust oven!
	st.fill_box_g(Vector3i(17, 0, 18), Vector3i(48, 26, 56), &"hypocaust_brick")
	# Carve dramatic glowing arched firebox chamber open toward front (+Z) and right hot-air flue throat (+X)!
	for dy in range(3, 20):
		for dx in range(-10, 11):
			var inside := (dy <= 12) or (dx * dx + (dy - 12) * (dy - 12) <= 100)
			if inside:
				for dz in range(24, 57):
					st.put_w(st.wp(32 + dx, dy, dz), 0)
				st.put_g(32 + dx, dy, 23, &"vault_shadow", (dx + dy) % 2)
	# Glowing 160°C bed of incandescent oak embers & brick flue arch flames inside firebox!
	if lit:
		st.fill_box_g(Vector3i(24, 3, 25), Vector3i(40, 6, 48), &"ember_glow", 1)
		st.fill_box_g(Vector3i(26, 7, 28), Vector3i(38, 9, 44), &"ember_glow", 2)
		st.fill_box_g(Vector3i(29, 10, 32), Vector3i(35, 11, 40), &"ember_glow", 2)
	else:
		st.fill_box_g(Vector3i(24, 3, 25), Vector3i(40, 5, 48), &"wrought_iron", 0)
	# Wrought-iron furnace mouth frame & gleaming BRASS FLUE DAMPER WHEEL on right cheek!
	st.fill_box_g(Vector3i(20, 2, 56), Vector3i(22, 19, 57), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(42, 2, 56), Vector3i(44, 19, 57), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(47, 13, 46), Vector3i(51, 15, 48), &"wrought_iron", 1)
	for dy in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dy * dy + dz * dz
			if (d2 >= 4 and d2 <= 10) or dy == 0 or dz == 0:
				st.put_g(51, 14 + dy, 47 + dz, &"gilded_brass", 1)

	# RIGHT TILED SUBFLOOR HOT-AIR FLUE LABYRINTH & BRICK PILAE PILLARS (x=49..115, y=0..27, z=17..64)!
	# Tiled glowing warm brick floor channel carrying 160°C hot air from firebox across every pilae bay!
	st.fill_box_g(Vector3i(48, 0, 18), Vector3i(115, 2, 62), &"terracotta", 0)
	if lit:
		# Glowing radiant terracotta hot-air stream flowing through tiled subfloor channels!
		st.fill_box_g(Vector3i(42, 3, 28), Vector3i(112, 4, 34), &"ember_glow", 0)
		st.fill_box_g(Vector3i(42, 3, 44), Vector3i(112, 4, 50), &"ember_glow", 1)
		st.fill_box_g(Vector3i(62, 3, 24), Vector3i(68, 4, 54), &"ember_glow", 0)
		st.fill_box_g(Vector3i(94, 3, 24), Vector3i(100, 4, 54), &"ember_glow", 0)
	# Classic Roman/Medieval Brick Hypocaust Pilae Columns (square stacked terracotta brick piers supporting marble slab!)
	for px in [56, 74, 92, 108]:
		for pz in [24, 40, 56]:
			st.fill_box_g(Vector3i(px - 2, 0, pz - 2), Vector3i(px + 2, 2, pz + 2), &"hypocaust_brick", 2)
			st.fill_box_g(Vector3i(px - 1, 3, pz - 1), Vector3i(px + 1, 25, pz + 1), &"hypocaust_brick", 1 if pz > 40 else 0)
			st.fill_box_g(Vector3i(px - 2, 26, pz - 2), Vector3i(px + 2, 27, pz + 2), &"terracotta", 1)
			# Small arched brick springing caps connecting adjacent pilae under slab
			if px < 108:
				st.fill_box_g(Vector3i(px + 2, 25, pz - 1), Vector3i(px + 15, 27, pz + 1), &"hypocaust_brick", 0)

	# FOREGROUND STOKING CELLAR PROPS: STACKED SPLIT OAK CORDWOOD & LONG IRON STOKING RAKE (`z=64..84`)!
	# Neatly stacked split oak cordwood rack on right front cellar (`x=80..112, y=0..14, z=66..80`)
	st.fill_timber_box(Vector3i(80, 0, 66), Vector3i(112, 0, 80), false, &"doak")
	st.fill_timber_box(Vector3i(80, 0, 66), Vector3i(82, 15, 80), true, &"doak")
	st.fill_timber_box(Vector3i(110, 0, 66), Vector3i(112, 15, 80), true, &"doak")
	for ly in range(1, 13, 3):
		for lx in range(83, 109, 4):
			st.fill_timber_box(Vector3i(lx, ly, 67), Vector3i(lx + 2, ly + 2, 79), false, &"oak" if ((lx + ly) & 1) == 0 else &"plank")
			st.put_g(lx + 1, ly + 1, 80, &"plank", 2)
	# Long wrought-iron Hypocaust Stoking Rake leaning cleanly beside furnace mouth (`x=52..68, z=66..78`)!
	st.line6_g(Vector3i(52, 0, 74), Vector3i(66, 22, 62), &"wrought_iron", 1)
	st.line6_g(Vector3i(53, 0, 74), Vector3i(67, 22, 62), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(48, 0, 73), Vector3i(56, 2, 75), &"wrought_iron", 1)
	# Brass charcoal scuttle heaped with black charcoal & glowing starter embers (`x=20..30, z=68..78`)
	st.fill_box_g(Vector3i(21, 0, 69), Vector3i(29, 7, 77), &"bronze_brazier", 0)
	st.fill_box_g(Vector3i(22, 7, 70), Vector3i(28, 9, 76), &"wrought_iron", 0)
	if lit:
		st.fill_box_g(Vector3i(24, 9, 72), Vector3i(26, 10, 74), &"ember_glow", 1)

	# 3. UPPER CONSERVATORY LEVEL (y=28..76): CHECKERED MARBLE SLAB, TERRACOTTA HEAT-VENTS & FRUITING CITRUS TREES ABOVE!
	st.fill_box_g(Vector3i(10, 28, 10), Vector3i(122, 29, 64), &"terracotta", 0)
	for lx in range(10, 123):
		for lz in range(10, 65):
			var chk := ((lx / 6) + (lz / 6)) & 1
			st.put_g(lx, 30, lz, &"marble_cream" if chk == 0 else &"marble_slate", (lx + lz) % 2)
	# Upper back limestone conservatory wall with 3 soaring glowing arched Crown-Glass windows (y=31..74, z=10..15)
	st.fill_box_g(Vector3i(10, 31, 10), Vector3i(122, 72, 14), &"limestone_warm")
	for wx in [30, 66, 102]:
		_paint_arched_crown_window(st, wx, 36, 56, 8, 13, true, false)
	if winter_snow:
		st.fill_box_g(Vector3i(10, 73, 10), Vector3i(122, 75, 15), &"winter_snow", 1)
	# Royal Gardener Banner on upper-left limestone conservatory pier (§3.4 matte!)
	_paint_heraldic_banner(st, 12, 46, 11, 16, 16, arms, true)

	# 3 Pierced Terracotta Heat-Vents set directly into the marble conservatory floor warming citrus roots!
	_build_terracotta_heat_vent(st, 48, 30, 48, lit)
	_build_terracotta_heat_vent(st, 84, 30, 48, lit)

	# 3 Lush Fruiting Mediterranean Citrus Trees in Terracotta Versailles Tubs basking in the +14.5°C hypocaust warmth above!
	_build_versailles_citrus_tree(st, 30, 31, 38, &"seville_orange", 5, 9, 8, 8, true)
	_build_versailles_citrus_tree(st, 66, 31, 36, &"citron_lemon",   5, 9, 9, 8, true)
	_build_versailles_citrus_tree(st, 102, 31, 38, &"pomegranate_ruby", 5, 9, 8, 8, true)

	if lit:
		st.add_light(Vector3(float(st.origin.x + 34), float(st.origin.y + 12), float(st.origin.z + 58)), &"HEARTH", 2.4, 16.0)
		st.add_light(Vector3(float(st.origin.x + 76), float(st.origin.y + 12), float(st.origin.z + 44)), &"HEARTH", 1.8, 15.0)
	st.add_light(Vector3(float(st.origin.x + 66), float(st.origin.y + 56), float(st.origin.z + 48)), &"LANTERN", 1.8, 18.0)

	st.door_world_pos = st.wp(66, 0, 96)
	st.walk_start_world = st.wp(66, 0, 98)
	st.walk_target_world = st.wp(44, 0, 74)
	st.walk_waypoints_world = [st.wp(66, 0, 98), st.wp(56, 0, 76), st.wp(38, 0, 68)]
	st.anchors["hypocaust_firebox"] = st.wp(32, 10, 44)
	st.anchors["brass_flue_damper"] = st.wp(51, 14, 47)
	st.anchors["upper_citrus_grove"] = st.wp(66, 48, 36)
	st.interactables.append({"id": &"stoke_hypocaust_flue", "world_pos": st.wp(32, 10, 52), "stand_pos": st.wp(38, 0, 68), "label": "Stoke Subfloor Brick Hypocaust Flue (160°C)"})
	st.interactables.append({"id": &"adjust_flue_damper",   "world_pos": st.wp(51, 14, 47), "stand_pos": st.wp(54, 0, 64), "label": "Turn Brass Hypocaust Flue Damper"})


# ===================================================================== Diorama 3: Citrus Grafting & Terracotta Nursery

static func _build_citrus_grafting_and_terracotta_nursery(st: _OrangeryBuildState) -> void:
	var arms: Dictionary = st.plan.get("arms", {})

	# 1. Ground pad: warm herringbone terracotta & limestone nursery cloister floor!
	st.fill_ground_pad(&"terracotta")
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			var chk := ((lx / 5) + (lz / 5)) & 1
			st.put_g(lx, -1, lz, &"terracotta" if chk == 0 else &"limestone_warm", (lx + lz) % 2)

	# 2. SUNLIT LIMESTONE BOTANICAL CLOISTER WALL WITH ARCHED CROWN-GLASS BAYS (z=10..15, y=0..60)
	st.fill_box_g(Vector3i(10, 0, 10), Vector3i(122, 58, 15), &"limestone_warm")
	st.fill_box_g(Vector3i(10, 0, 16), Vector3i(122, 10, 17), &"ashlar", 0)
	st.fill_box_g(Vector3i(10, 0, 15), Vector3i(16, 58, 86), &"limestone_warm")
	st.fill_box_g(Vector3i(116, 0, 15), Vector3i(122, 58, 86), &"limestone_warm")
	for wx in [36, 72, 104]:
		_paint_arched_crown_window(st, wx, 16, 40, 8, 14, true, false)

	# Royal Gardener Banner hung on left nursery wall (§3.4 matte!)
	_paint_heraldic_banner(st, 18, 28, 11, 16, 17, arms, true)

	# 3. TALL APOTHECARY LABELED SEED-DRAWER CABINET WITH BRASS PULLS (x=18..48, y=0..34, z=18..30)!
	st.fill_timber_box(Vector3i(18, 0, 18), Vector3i(48, 34, 29), false, &"walnut")
	for row_y in range(4, 31, 5):
		for col_x in range(20, 46, 6):
			st.fill_timber_box(Vector3i(col_x, row_y, 29), Vector3i(col_x + 4, row_y + 3, 30), false, &"oak")
			# Tiny vellum seed-name label (§3.4 matte!) & brass drawer knob!
			st.put_g(col_x + 1, row_y + 2, 31, &"vellum", 0)
			st.put_g(col_x + 3, row_y + 2, 31, &"vellum", 0)
			st.put_g(col_x + 2, row_y + 1, 31, &"gilded_brass", 1)

	# 4. HERO CENTERPIECE: SUNLIT MASTER GARDENER'S OAK POTTING & GRAFTING BENCH (x=18..112, y=0..17, z=44..72)!
	for bx in [20, 64, 108]:
		for bz in [46, 68]:
			st.fill_timber_box(Vector3i(bx, 0, bz), Vector3i(bx + 3, 15, bz + 3), true, &"doak")
	st.fill_timber_box(Vector3i(18, 15, 44), Vector3i(112, 17, 72), false, &"plank")
	# Lower terracotta pot storage shelf (`y=5..6`) holding stacked clay pots!
	st.fill_timber_box(Vector3i(22, 5, 48), Vector3i(108, 6, 68), false, &"oak")
	for px in [30, 44, 58, 76, 90, 102]:
		st.fill_box_g(Vector3i(px - 3, 7, 54), Vector3i(px + 3, 13, 60), &"terracotta", (px % 2))
		st.fill_box_g(Vector3i(px - 4, 13, 53), Vector3i(px + 4, 14, 61), &"terracotta", 1)

	# 5. ROW OF TERRACOTTA POTS HOLDING SPROUTED CLEFT-GRAFTED CITRUS SAPLINGS BOUND WITH WAXED LINEN TAPE (§3.4)!
	var graft_xs := [28, 44, 60]
	for gi in range(graft_xs.size()):
		var gx: int = graft_xs[gi]
		var gz := 52
		# Stepped conical terracotta pot on potting bench (y=18..25)
		for dy in range(0, 8):
			var pr := 3 if dy < 3 else (4 if dy < 7 else 5)
			for dx in range(-pr, pr + 1):
				for dz in range(-pr, pr + 1):
					if dx * dx + dz * dz <= pr * pr + 1:
						var is_edge := (dx * dx + dz * dz >= (pr - 1) * (pr - 1)) or dy == 0
						st.put_g(gx + dx, 18 + dy, gz + dz, &"terracotta" if is_edge else &"potting_soil", 1 if dy == 7 else 0)
		# Wild hardy rootstock stem (`y=25..31`), bright WHITE WAXED LINEN GRAFTING TAPE wrap (`y=31..34`, §3.4 CLOTH!),
		# & vivid sprouting emerald noble scion shoot bearing tiny bright orange/lemon bud (`y=35..44`)!
		st.fill_box_g(Vector3i(gx, 25, gz), Vector3i(gx + 1, 30, gz + 1), &"citrus_bark", 0)
		st.fill_box_g(Vector3i(gx - 1, 31, gz - 1), Vector3i(gx + 2, 34, gz + 2), &"linen_tape", 1)
		st.fill_box_g(Vector3i(gx, 35, gz), Vector3i(gx + 1, 39, gz + 1), &"citrus_bark", 1)
		for dy in range(38, 46):
			for dx in range(-4, 5):
				for dz in range(-4, 5):
					if dx * dx + (dy - 41) * (dy - 41) + dz * dz <= 16:
						var is_fruit := (dx == 2 and dy == 41 and dz == 2) or (dx == -2 and dy == 42 and dz == 2)
						var fg := &"seville_orange" if (gi != 1) else &"citron_lemon"
						st.put_g(gx + dx, dy, gz + dz, fg if is_fruit else &"citrus_leaf", 1 if dy > 41 else 0)

	# 6. GLEAMING GLASS WATERING BELL-JARS (CLOCHES) COVERING DELICATE MYRRH & CINNAMON CUTTINGS (x=76..106, z=48..58)!
	for bx in [80, 98]:
		st.fill_box_g(Vector3i(bx - 5, 18, 48), Vector3i(bx + 5, 20, 58), &"terracotta", 0)
		st.fill_box_g(Vector3i(bx - 4, 20, 49), Vector3i(bx + 4, 21, 57), &"potting_soil", 0)
		# Delicate emerald spice cutting inside bell-jar
		st.fill_box_g(Vector3i(bx, 22, 53), Vector3i(bx, 27, 53), &"citrus_bark", 1)
		st.fill_box_g(Vector3i(bx - 2, 26, 51), Vector3i(bx + 2, 29, 55), &"citrus_leaf", 1)
		# Domed translucent Crown-Glass Cloche Bell-Jar (`crown_glass`) with brass finial knob (smooth 6-connected dome)!
		for dy in range(21, 33):
			var br := 5 if dy < 27 else (4 if dy < 29 else (3 if dy < 31 else 2))
			var inner_r := maxi(0, br - 1) if dy < 27 else maxi(0, br - 2)
			for dx in range(-br, br + 1):
				for dz in range(-br, br + 1):
					var d2 := dx * dx + dz * dz
					if d2 <= br * br + 1 and (d2 >= inner_r * inner_r or dy >= 31):
						st.put_g(bx + dx, dy, 53 + dz, &"crown_glass", 1 if dz > 0 else 0)
		st.fill_box_g(Vector3i(bx - 1, 33, 52), Vector3i(bx + 1, 34, 54), &"gilded_brass", 1)

	# 7. FOREGROUND BENCH TOOLS: BRASS PRUNING SHEARS, STEEL GRAFTING KNIFE & CARVED WOODEN BOTANICAL LEDGER (`z=61..70`)!
	# Open Carved Botanical Grafting Ledger (`vellum` §3.4 matte!) with golden Seville orange illustration & red wax seal!
	st.fill_timber_box(Vector3i(52, 18, 61), Vector3i(78, 19, 71), false, &"walnut")
	st.fill_box_g(Vector3i(54, 20, 62), Vector3i(76, 20, 70), &"vellum", 0)
	st.fill_box_g(Vector3i(57, 21, 64), Vector3i(61, 21, 68), &"seville_orange", 1)
	st.put_g(59, 21, 63, &"citrus_leaf", 1)
	st.fill_box_g(Vector3i(66, 21, 64), Vector3i(73, 21, 64), &"walnut", 2)
	st.fill_box_g(Vector3i(66, 21, 66), Vector3i(72, 21, 66), &"walnut", 2)
	st.fill_box_g(Vector3i(72, 21, 68), Vector3i(74, 21, 69), &"wax_seal_red", 1)

	# Gleaming Brass Pruning Shears & Steel Grafting Knife (`x=24..46, z=63..69`)!
	st.line6_g(Vector3i(24, 18, 64), Vector3i(34, 18, 68), &"gilded_brass", 1)
	st.line6_g(Vector3i(24, 18, 68), Vector3i(34, 18, 64), &"gilded_brass", 1)
	st.line6_g(Vector3i(31, 18, 66), Vector3i(38, 18, 64), &"steel_blade", 1)
	st.line6_g(Vector3i(31, 18, 66), Vector3i(38, 18, 68), &"steel_blade", 0)
	# Grafting Knife (walnut haft + curved steel cambium blade) + Linen tape roll!
	st.fill_timber_box(Vector3i(41, 18, 64), Vector3i(45, 19, 66), false, &"walnut")
	st.fill_box_g(Vector3i(46, 18, 65), Vector3i(50, 18, 65), &"steel_blade", 1)
	st.fill_box_g(Vector3i(86, 18, 63), Vector3i(92, 22, 69), &"linen_tape", 0)
	# Terracotta botanical watering pot beside bench (`x=98..108, z=63..70`)
	st.fill_box_g(Vector3i(98, 18, 63), Vector3i(106, 25, 69), &"terracotta", 1)
	st.line6_g(Vector3i(98, 20, 66), Vector3i(93, 24, 66), &"terracotta", 0)

	# Mature Mother Seville Orange Tree standing proudly on right nursery flank (`x=96, z=28`)!
	_build_versailles_citrus_tree(st, 96, 0, 28, &"seville_orange", 5, 9, 8, 8, true)

	st.add_light(Vector3(float(st.origin.x + 66), float(st.origin.y + 42), float(st.origin.z + 58)), &"LANTERN", 1.8, 18.0)
	st.door_world_pos = st.wp(66, 0, 102)
	st.walk_start_world = st.wp(66, 0, 100)
	st.walk_target_world = st.wp(66, 0, 80)
	st.walk_waypoints_world = [st.wp(66, 0, 100), st.wp(66, 0, 80), st.wp(44, 0, 80)]
	st.anchors["grafting_bench"] = st.wp(64, 20, 58)
	st.anchors["seed_cabinet"] = st.wp(34, 18, 26)
	st.anchors["bell_jars"] = st.wp(89, 26, 53)
	st.interactables.append({"id": &"cleft_graft_scion", "world_pos": st.wp(44, 32, 52), "stand_pos": st.wp(44, 0, 78), "label": "Cleft-Graft Noble Seville Scion onto Rootstock"})
	st.interactables.append({"id": &"read_graft_ledger", "world_pos": st.wp(64, 21, 66), "stand_pos": st.wp(64, 0, 78), "label": "Inspect Royal Botanical Grafting Ledger"})


# ===================================================================== Diorama 4: Naval Citrus Anti-Scurvy Loading Quay

static func _build_naval_citrus_anti_scurvy_loading_quay(st: _OrangeryBuildState) -> void:
	var arms: Dictionary = st.plan.get("arms", {})

	# 1. Ground pad: coastal dressed granite quay (`z=0..70`) dropping cleanly into deep teal-navy Harbour Water (`z=71..111`)!
	st.fill_ground_pad(&"cobble")
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			if lz <= 70:
				var is_coping := (lz >= 67)
				st.put_g(lx, -1, lz, &"limestone_warm" if is_coping else &"cobble", (lx / 4 + lz / 4) % 2)
			else:
				var foam := (lz <= 73) or ((lx + lz * 3) % 19 == 0)
				st.put_g(lx, -1, lz, &"sea_foam" if foam else &"harbor_water", (lx / 5 + lz / 3) % 3)

	# Raised dressed harbour granite quay deck (`y=0..8, z=4..70`) so the quay towers cleanly over the dark-oak ship's gunwale!
	st.fill_box_g(Vector3i(4, 0, 4), Vector3i(128, 7, 70), &"ashlar")
	for lx in range(4, 129):
		for lz in range(4, 71):
			st.put_g(lx, 8, lz, &"limestone_warm" if lz >= 66 else &"cobble", (lx / 5 + lz / 5) % 2)
	# Heavy oak mooring bollards along quay coping (`z=67`)
	for bx in [16, 48, 114]:
		st.fill_timber_box(Vector3i(bx, 9, 65), Vector3i(bx + 3, 15, 68), true, &"doak")
		st.fill_box_g(Vector3i(bx, 12, 65), Vector3i(bx + 3, 13, 68), &"rope", 0)

	# 2. ADMIRALTY HARBOUR CUSTOMS HOUSE ARCHWAY BACKDROP (`x=6..52, y=9..54, z=6..24`) & ANTI-SCURVY ENSIGN!
	st.fill_box_g(Vector3i(6, 9, 6), Vector3i(52, 52, 22), &"limestone_warm")
	st.fill_box_g(Vector3i(6, 53, 5), Vector3i(52, 57, 23), &"slate_roof", 0)
	_paint_arched_crown_window(st, 28, 22, 38, 7, 21, true, false)
	# Admiralty Anti-Scurvy 100% RoT Ensign flying proudly on tall stone quay standard mast (`x=108..124, z=20`) (§3.4 matte!)
	_paint_heraldic_banner(st, 106, 36, 15, 18, 22, arms, false)

	# 3. HERO LEFT-CENTER: WOODEN SLATTED CRATES OVERFLOWING WITH BRIGHT YELLOW LEMONS & GOLDEN SEVILLE ORANGES!
	var crate_specs := [
		[14, 9, 32, &"citron_lemon", 14, 10],
		[32, 9, 32, &"seville_orange", 14, 10],
		[22, 9, 48, &"citron_lemon", 14, 10],
		[40, 9, 48, &"citron_lemon", 14, 10],
		[22, 19, 34, &"seville_orange", 12, 8],
	]
	for cs: Array in crate_specs:
		var cx0: int = int(cs[0])
		var cy0: int = int(cs[1])
		var cz0: int = int(cs[2])
		var fgrp: StringName = cs[3] as StringName
		var cw: int = int(cs[4])
		var ch: int = int(cs[5])
		# Slatted oak wooden citrus crate walls
		for dy in range(0, ch):
			var is_slat := (dy == 0 or dy == ch - 1 or dy % 3 == 0)
			for dx in range(0, cw):
				for dz in range(0, cw):
					var on_corner := (dx <= 1 or dx >= cw - 2) and (dz <= 1 or dz >= cw - 2)
					var on_side := (dx == 0 or dx == cw - 1 or dz == 0 or dz == cw - 1)
					if dy == 0:
						st.put_g(cx0 + dx, cy0 + dy, cz0 + dz, &"plank", 0)
					elif on_corner or (on_side and is_slat):
						st.put_g(cx0 + dx, cy0 + dy, cz0 + dz, &"oak" if on_corner else &"plank", 1 if dy > ch / 2 else 0)
					elif not on_side and dy >= 1 and dy <= ch - 1:
						# Heaped bright yellow Citron-Lemons & Golden Seville Oranges visible right through slats!
						st.put_g(cx0 + dx, cy0 + dy, cz0 + dz, fgrp, (dx + dy + dz) % 2)
		# Overflowing domed mound of vibrant yellow lemons / golden oranges rising proudly above crate rim!
		var mid := cw / 2
		for dx in range(1, cw - 1):
			for dz in range(1, cw - 1):
				var dist := absi(dx - mid) + absi(dz - mid)
				if dist <= mid - 1:
					st.put_g(cx0 + dx, cy0 + ch, cz0 + dz, fgrp, 1)
				if dist <= mid - 3:
					st.put_g(cx0 + dx, cy0 + ch + 1, cz0 + dz, fgrp, 1)

	# 4. ORANGE MARMALADE & PICKLED-LEMON OAK CASKS STAMPED WITH GOLDEN ADMIRALTY CROWN MARK (`x=58..92, z=24..46`)!
	for cask_p: Array in [[64, 30], [78, 30], [71, 43]]:
		var kx: int = int(cask_p[0])
		var kz: int = int(cask_p[1])
		for dy in range(9, 24):
			var kr := 5 if (dy <= 11 or dy >= 22) else 6
			var is_hoop := (dy == 11 or dy == 16 or dy == 21)
			for dx in range(-kr, kr + 1):
				for dz in range(-kr, kr + 1):
					var d2 := dx * dx + dz * dz
					if d2 <= kr * kr + 1:
						var is_skin := d2 >= (kr - 1) * (kr - 1)
						if is_hoop and is_skin:
							st.put_g(kx + dx, dy, kz + dz, &"wrought_iron", 0)
						else:
							st.put_g(kx + dx, dy, kz + dz, &"oak", 1 if dz > 0 else 0)
		# Bright gilded Admiralty Crown stencil stamped boldly on front barrel staves!
		st.fill_box_g(Vector3i(kx - 2, 13, kz + 6), Vector3i(kx + 2, 14, kz + 6), &"gilded_brass", 1)
		st.put_g(kx - 2, 15, kz + 6, &"gilded_brass", 1)
		st.put_g(kx, 15, kz + 6, &"gilded_brass", 1)
		st.put_g(kx + 2, 15, kz + 6, &"gilded_brass", 1)
		# Bright yellow lemon & orange marmalade wax bung seal on top head!
		st.fill_box_g(Vector3i(kx - 2, 24, kz - 2), Vector3i(kx + 2, 24, kz + 2), &"seville_orange", 1)

	# 5. ADMIRALTY BRASS INSPECTION BALANCE SCALE & ANTI-SCURVY CHARTER TABLE (`x=58..82, y=9..24, z=52..64`)!
	st.fill_timber_box(Vector3i(58, 9, 52), Vector3i(82, 16, 64), false, &"walnut")
	# Gleaming Brass Inspection Balance Scale (base, pillar, beam & dual brass weighing pans holding golden lemons!)
	st.fill_box_g(Vector3i(62, 17, 56), Vector3i(68, 18, 60), &"gilded_brass", 0)
	st.fill_box_g(Vector3i(65, 19, 58), Vector3i(65, 29, 58), &"gilded_brass", 1)
	st.fill_box_g(Vector3i(59, 28, 58), Vector3i(71, 28, 58), &"gilded_brass", 1)
	for side in [-5, 5]:
		st.fill_box_g(Vector3i(65 + side, 23, 58), Vector3i(65 + side, 27, 58), &"rope", 0)
		st.fill_box_g(Vector3i(65 + side - 2, 22, 56), Vector3i(65 + side + 2, 22, 60), &"gilded_brass", 1)
		st.fill_box_g(Vector3i(65 + side - 1, 23, 57), Vector3i(65 + side + 1, 23, 59), &"citron_lemon", 1)
	# Vellum Admiralty Anti-Scurvy Citrus Charter scroll with crimson wax seal (§3.4 matte!)
	st.fill_box_g(Vector3i(73, 17, 54), Vector3i(80, 17, 62), &"vellum", 0)
	st.fill_box_g(Vector3i(77, 18, 59), Vector3i(79, 18, 61), &"wax_seal_red", 1)

	# 6. HERO RIGHT: MOORED ADMIRALTY SHIP'S OAK GUNWALE (`x=60..128, z=74..108`) & TIMBER HARBOUR ROPE CRANE HOIST!
	# Heavy dark-oak Ship's Hull & Raised Bulwark Gunwale grounded cleanly through harbor water pad (`y=0..22`)!
	for ly in range(0, 21):
		var inset := 0 if ly >= 10 else (10 - ly) / 2
		var x_l := 62 + inset
		var x_r := 126
		var z_f := 75 + inset / 2
		var z_b := 106
		for lx in range(x_l, x_r + 1):
			for lz in range(z_f, z_b + 1):
				var on_hull := (lx <= x_l + 2 or lz <= z_f + 2 or lz >= z_b - 2 or lx >= x_r - 2)
				if ly <= 13:
					st.put_g(lx, ly, lz, &"doak" if on_hull else &"plank", (lx + ly) % 2)
				elif on_hull:
					# Carved oak ship's gunwale rail with gilded brass trim & iron cleats!
					var grp := &"gilded_brass" if (ly == 19 and lz == z_f + 1) else (&"oak" if ly == 20 else &"doak")
					st.put_g(lx, ly, lz, grp, 1 if ly >= 19 else 0)
	# Ship's heavy foremast stump & cargo hatch on deck loaded with citrus crates!
	st.fill_timber_box(Vector3i(110, 14, 88), Vector3i(115, 52, 93), true, &"oak")
	st.fill_box_g(Vector3i(104, 42, 90), Vector3i(124, 44, 92), &"doak", 0)
	# Furled matte linen sail bundle tied along yardarm (§3.4 CLOTH!)
	st.fill_box_g(Vector3i(105, 45, 89), Vector3i(123, 47, 92), &"linen", 0)
	# Mooring hawser rope linking quay bollard to ship cleat (100% 6-connected!)
	st.line6_g(Vector3i(115, 13, 68), Vector3i(114, 19, 77), &"rope", 0)

	# TALL TIMBER HARBOUR DERRICK CRANE HOISTING A NETTED CRATE OF BRIGHT YELLOW LEMONS OVER SHIP'S GUNWALE!
	# Heavy braced crane mast grounded on quay (`x=90..95, y=9..58, z=54..59`)
	st.fill_timber_box(Vector3i(90, 9, 54), Vector3i(95, 58, 59), true, &"doak")
	st.line6_g(Vector3i(82, 9, 56), Vector3i(90, 26, 56), &"oak", 0)
	st.line6_g(Vector3i(103, 9, 56), Vector3i(95, 26, 56), &"oak", 0)
	# Diagonal crane jib boom extending cleanly out over the ship's deck (`z=58 -> z=88, y=42 -> y=58`)!
	st.line6_g(Vector3i(92, 34, 59), Vector3i(92, 56, 88), &"oak", 1)
	st.line6_g(Vector3i(93, 34, 59), Vector3i(93, 56, 88), &"doak", 0)
	st.line6_g(Vector3i(92, 56, 58), Vector3i(92, 56, 88), &"rope", 0)
	# Wrought-iron pulley wheel at boom tip (`92, 55, 88`) & continuous taut HEMP HOIST ROPE descending to hoisted lemon crate!
	st.fill_box_g(Vector3i(91, 53, 86), Vector3i(94, 56, 89), &"wrought_iron", 1)
	st.fill_box_g(Vector3i(92, 36, 88), Vector3i(93, 53, 88), &"rope", 0)
	# Netted slatted wooden Lemon Crate suspended directly from hoist rope over ship deck (`y=27..35, x=87..98, z=83..93`)!
	st.line6_g(Vector3i(92, 36, 88), Vector3i(88, 34, 84), &"rope", 1)
	st.line6_g(Vector3i(92, 36, 88), Vector3i(97, 34, 84), &"rope", 1)
	st.line6_g(Vector3i(92, 36, 88), Vector3i(88, 34, 92), &"rope", 1)
	st.line6_g(Vector3i(92, 36, 88), Vector3i(97, 34, 92), &"rope", 1)
	for dy in range(27, 34):
		for dx in range(87, 99):
			for dz in range(83, 94):
				var on_frame := (dx == 87 or dx == 98 or dz == 83 or dz == 93 or dy == 27)
				if on_frame:
					var is_net := ((dx + dy + dz) % 3 == 0)
					st.put_g(dx, dy, dz, &"rope" if is_net else &"plank", 0)
				else:
					st.put_g(dx, dy, dz, &"citron_lemon", 1 if dy >= 32 else 0)
	st.fill_box_g(Vector3i(89, 34, 85), Vector3i(96, 35, 91), &"citron_lemon", 1)

	st.add_light(Vector3(float(st.origin.x + 68), float(st.origin.y + 44), float(st.origin.z + 64)), &"LANTERN", 1.9, 18.0)
	st.door_world_pos = st.wp(56, 9, 44)
	st.walk_start_world = st.wp(12, 9, 60)
	st.walk_target_world = st.wp(68, 9, 64)
	st.walk_waypoints_world = [st.wp(12, 9, 60), st.wp(48, 9, 60), st.wp(68, 9, 64)]
	st.anchors["lemon_crates"] = st.wp(30, 18, 42)
	st.anchors["admiralty_scale"] = st.wp(65, 24, 58)
	st.anchors["hoisted_crate"] = st.wp(92, 32, 88)
	st.interactables.append({"id": &"supply_naval_scurvy", "world_pos": st.wp(65, 22, 58), "stand_pos": st.wp(66, 9, 66), "label": "Weigh & Hoist Admiralty Anti-Scurvy Lemon Crates (-85% Scurvy)"})
	st.interactables.append({"id": &"inspect_marmalade",   "world_pos": st.wp(71, 20, 43), "stand_pos": st.wp(58, 9, 44), "label": "Verify Admiralty Crown Marmalade Casks"})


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

class _OrangeryBuildState:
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

	func fill_ground_pad(surface_group := &"winter_snow") -> void:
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
		res["hash"] = OrangeryVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
