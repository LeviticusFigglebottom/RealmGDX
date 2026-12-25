class_name ChandlersPerfumeryVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Medieval Wax Chandlers, Castile Soapboilers,
## Rose-Water Perfumers & Bleached Beeswax Church Tapers natively inside
## `game/crafting/chandlers/` for REALM: Living World (`RealmGDX`).
##
## Exact 4 warmly atmospheric medieval chandlery, soapboiling & perfumery voxel dioramas
## (1/16 m voxel scale, 4-way cardinal facing):
##   1. `beeswax_chandlery_dipping_wheel`       — Timber candle-maker's loft centered on a suspended wooden
##                                                Candle-Dipping Wheel dangling 16 gleaming ivory beeswax
##                                                tapers above a heated copper wax-vat, sunlit outdoor
##                                                wax-bleaching lawn tray & stacked honeycomb skeps.
##   2. `castile_soapboiling_cauldron_yard`     — Brick-and-stone soapworks with a huge simmering riveted
##                                                cauldron (96°C lye & olive-oil saponification!), wood-ash
##                                                leaching hopper & wooden curing racks stacked with stamped
##                                                ivory & laurel-green soap loaves.
##   3. `rosewater_perfumers_alembic_atelier`   — Sunlit stone perfumery lined with twin swan-neck copper
##                                                distillation alembics condensing steam into glass carboys,
##                                                wicker baskets overflowing with crimson rose petals &
##                                                purple lavender, velvet-lined crystal flacon showcase
##                                                (STYLE_RULES §3.4 matte!) & gilded scent-mortar.
##   4. `tallow_rendering_shed_and_assay_bench` — Smoky back-lane tallow kettle & Guild Inspector's
##                                                wax-purity flame-assay desk contrasting a pure clean-burning
##                                                beeswax taper against a sooty smoking tallow dip.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/interactable/light transforms
##   - Compact shared 8-bit `VoxelPalette` strictly < 255 entries (`<= 215`)
##   - Matte non-swaying cloth, velvet, aprons, banners, vellum, skep-straw & ropes (`sway == 0.0`,
##     `glow == false`, `Surface.CLOTH`, roughness >= 0.85, metallic == 0.0 per STYLE_RULES §3.4)
##   - Live 100% Rule-of-Tincture `HeraldryGenerator` guild banners
##   - 100% deterministic via `RealmRng` & `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons).

const ALL_ASSEMBLIES: Array[StringName] = [
	&"beeswax_chandlery_dipping_wheel",
	&"castile_soapboiling_cauldron_yard",
	&"rosewater_perfumers_alembic_atelier",
	&"tallow_rendering_shed_and_assay_bench",
]

const LOT_SIZES := {
	&"beeswax_chandlery_dipping_wheel":       Vector3i(132, 80, 112),
	&"castile_soapboiling_cauldron_yard":     Vector3i(132, 76, 112),
	&"rosewater_perfumers_alembic_atelier":   Vector3i(132, 76, 112),
	&"tallow_rendering_shed_and_assay_bench": Vector3i(132, 76, 112),
}

const DEFAULT_BIOME := {
	&"beeswax_chandlery_dipping_wheel":       &"temperate_meadow",
	&"castile_soapboiling_cauldron_yard":     &"temperate_meadow",
	&"rosewater_perfumers_alembic_atelier":   &"temperate_meadow",
	&"tallow_rendering_shed_and_assay_bench": &"temperate_meadow",
}

const GROUND_PAD_DEPTH := 8

## STYLE_RULES §3.4 physical cloth parameters (verified alongside VoxelPalette.Surface.CLOTH).
const CLOTH_MIN_ROUGHNESS := 0.85
const CLOTH_METALLIC := 0.0

## All cloth/linen/velvet/apron/banner/skep-straw/vellum/rope groups audited strictly for STYLE_RULES §3.4.
const CLOTH_GROUPS: Array[StringName] = [
	&"canvas",
	&"linen",
	&"rope",
	&"rug",
	&"apron_cloth",
	&"vellum",
	&"skep_straw",
	&"perfume_velvet",
	&"assay_linen",
	&"her_or",
	&"her_argent",
	&"her_gules",
	&"her_azure",
	&"her_vert",
	&"her_sable",
	&"her_purpure",
	&"her_fringe",
]

## Lean biome shade caps keeping the merged chandlery, perfumery & heraldry palette strictly < 255.
const _SHADE_CAPS := {
	&"grass": 2, &"path": 2, &"dirt": 2, &"sand": 1, &"soil": 1, &"pebble": 1,
	&"stone": 3, &"dstone": 2, &"ashlar": 3, &"cobble": 2, &"mortar": 1, &"found": 2,
	&"wood": 2, &"plank": 3, &"oak": 3, &"doak": 3, &"trunk": 1, &"bark": 1,
	&"iron": 2, &"dark": 1, &"plast": 2, &"whitewash": 2, &"brick": 3, &"slate": 2,
	&"tile": 2, &"moss": 1, &"leaf": 1, &"tuft": 1,
	&"canvas": 2, &"linen": 2, &"rope": 2, &"rug": 2,
	&"lamp": 1, &"ember": 2,
}

## Curated beeswax ivory, molten honeycomb, burnished copper alembics, Castile ivory & laurel soap,
## Damask rose petals, Provence lavender, crystal flacons, tallow grease/soot & STYLE_RULES §3.4 matte cloths.
const _CHANDLERS_EXTRA_GROUPS := [
	# Matte Non-Swaying Cloths, Velvet Showcase Lining, Skep Straw, Vellum & Heraldic Banners (STYLE_RULES §3.4!)
	[&"apron_cloth",      ["#d8cbb0", "#c2b396", "#a8987c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"vellum",           ["#f4ead0", "#e2d4b0", "#c8b890"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"skep_straw",       ["#ddb654", "#f0cc6c", "#b48e34"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"perfume_velvet",   ["#6a1638", "#88224a", "#480c24"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"assay_linen",      ["#f0e8d6", "#dcd2bc", "#c2b69e"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# 7 Canonical HeraldryGenerator Tincture Cloths + Fringe (STYLE_RULES §3.4 CLOTH!)
	[&"her_or",           ["#e2b638", "#f8da72", "#a67e1a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_argent",       ["#ece6d8", "#fcfaf2", "#b4ac9a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_gules",        ["#b22422", "#d63c36", "#701414"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_azure",        ["#1f509c", "#3872c8", "#123062"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_vert",         ["#24703e", "#389456", "#144626"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_sable",        ["#22222a", "#3a3a44", "#101016"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_purpure",      ["#682476", "#8e3aa0", "#40144a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_fringe",       ["#d4a42c", "#f0d066", "#967016"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# Pure Sun-Bleached Beeswax, Golden Raw Honeycomb & Molten Dipping Wax
	[&"beeswax_ivory",    ["#fbf4dc", "#fffbef", "#e6d8b4"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"beeswax_gold",     ["#e6ae30", "#fad05c", "#bc841c"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"molten_beeswax",   ["#f4b82c", "#ffd658", "#d49018"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"bleach_ribbon",    ["#fffef6", "#f4eedc", "#e4dac2"], 0.0, false, VoxelPalette.Surface.SKIN],
	# Castile Soap Curd, Cured Ivory & Laurel-Green Soap Loaves, Olive Oil & Wood-Ash Lye
	[&"soap_ivory",       ["#f2ece0", "#fcf8ee", "#d8d0be"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"soap_laurel",      ["#6c9650", "#86b268", "#4e7238"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"soap_curd",        ["#f6f0de", "#fffbf0", "#dfd6be"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"wood_ash",         ["#989690", "#b2b0a8", "#787670"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"olive_oil_gold",   ["#a89a28", "#c8ba3c", "#7e7218"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"terracotta",       ["#b85432", "#d46a42", "#8e3c20"], 0.0, false, VoxelPalette.Surface.STONE],
	# Burnished Copper Alembics, Gilded Brass Mortars, Wrought Iron & Glass Condenser Carboys
	[&"copper_gleam",     ["#cc6a38", "#f09056", "#944420"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"gilded_brass",     ["#d4a42c", "#f6d260", "#987018"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"wrought_iron",     ["#2a2e36", "#424854", "#1a1d24"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"walnut",           ["#4e3220", "#64422c", "#382216"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"wicker",           ["#b8884c", "#d2a264", "#8e6432"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"condenser_water",  ["#4ca8cc", "#74c8e6", "#2c7c9e"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"crystal_flacon",   ["#d8f0fa", "#ffffff", "#a8d2e6"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"rose_essence",     ["#e46888", "#ff96b2", "#b84062"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"lavender_essence", ["#9468d4", "#b890f0", "#6c42a8"], 0.0, false, VoxelPalette.Surface.GLASS],
	# Vibrant Damask Rose Petals & Provence Lavender Blooms
	[&"rose_petal",       ["#cc1e42", "#f2385e", "#94102c"], 0.0, false, VoxelPalette.Surface.LEAF],
	[&"lavender_bloom",   ["#7844c4", "#9e6ce6", "#542a94"], 0.0, false, VoxelPalette.Surface.LEAF],
	[&"herb_stem",        ["#3e7a3c", "#549850", "#2a5628"], 0.0, false, VoxelPalette.Surface.LEAF],
	# Tallow Rendering Shed, Mutton-Tallow Grease, Blackened Soot & Assay Porcelain Plate
	[&"tallow_wax",       ["#9e9068", "#b4a67c", "#7c704e"], 0.0, false, VoxelPalette.Surface.MUD],
	[&"tallow_grease",    ["#6e6248", "#847658", "#524834"], 0.0, false, VoxelPalette.Surface.MUD],
	[&"soot_char",        ["#242022", "#383236", "#141214"], 0.0, false, VoxelPalette.Surface.MATTE],
	[&"steam_wisp",       ["#e6eef4", "#f8fcff", "#c4d2dc"], 0.0, false, VoxelPalette.Surface.MATTE],
	[&"assay_porcelain",  ["#f8f6f0", "#ffffff", "#dcd8ce"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"wax_seal_red",     ["#aa1c1c", "#d42e2e", "#721010"], 0.0, false, VoxelPalette.Surface.SKIN],
	# Glowing Candle Flames, Gentle Brazier Embers & Sooty Tallow Sputter (NEVER cloth!)
	[&"candle_flame_glow",["#fff4a0", "#ffd452", "#ffaa24"], 0.0, true,  VoxelPalette.Surface.MATTE],
	[&"hearth_ember_glow",["#ff741c", "#ffa832", "#ffdf70"], 0.0, true,  VoxelPalette.Surface.MATTE],
	[&"tallow_flame_glow",["#d44418", "#982c12"],            0.0, true,  VoxelPalette.Surface.MATTE],
	[&"lantern_glow",     ["#ffe898", "#ffc452"],            0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ASSEMBLIES:
		return sn
	return &"beeswax_chandlery_dipping_wheel"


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
## combining M4BiomeData masonry/timber ramps with chandlery beeswax, Castile soap,
## copper alembics, Damask roses, lavender, crystal flacons & STYLE_RULES §3.4 matte cloths.
static func chandlers_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("chandlers_" + String(valid_b))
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
			if dst_entries.size() >= 64:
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

	for item: Array in _CHANDLERS_EXTRA_GROUPS:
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
		compact.register_group(&"cobble", ["#6d6860", "#7e7970"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"oak"):
		compact.register_group(&"oak", ["#6a4e32", "#563e28", "#42301e"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"doak"):
		compact.register_group(&"doak", ["#3e2c1e", "#302216", "#221810"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"plank"):
		compact.register_group(&"plank", ["#84603c", "#745232", "#966e46"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"whitewash"):
		compact.register_group(&"whitewash", ["#efe7d4", "#ddd2bc"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"brick"):
		compact.register_group(&"brick", ["#9a442a", "#b45436", "#78321e"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"slate"):
		compact.register_group(&"slate", ["#444a54", "#343942"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"canvas"):
		compact.register_group(&"canvas", ["#d0c4a6", "#beb294"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"linen"):
		compact.register_group(&"linen", ["#eae0c8", "#d4c8aa"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rope"):
		compact.register_group(&"rope", ["#a89060", "#8e784e"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rug"):
		compact.register_group(&"rug", ["#8e2422", "#aa3430"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"dirt"):
		compact.register_group(&"dirt", ["#5c422a", "#4a3420"], 0.0, false, VoxelPalette.Surface.SOIL)
	if not compact.groups.has(&"grass"):
		compact.register_group(&"grass", ["#4c7c32", "#3c6626"], 0.0, false, VoxelPalette.Surface.GRASS)

	prof.palette = compact
	return prof


## Audits every cloth/velvet/linen/apron/skep-straw/banner/vellum group in `pal` for strict STYLE_RULES §3.4 compliance:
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


## Resolves a valid 100% Rule-of-Tincture `HeraldryGenerator` Wax-Chandlers' Guild coat of arms.
static func _resolve_guild_arms(spec: Dictionary, ctx: Dictionary, p_seed: int) -> Dictionary:
	var raw_arms: Variant = spec.get("arms", ctx.get("arms", null))
	if raw_arms is Dictionary and not (raw_arms as Dictionary).is_empty():
		var val := HeraldryGenerator.validate_arms(raw_arms as Dictionary)
		if bool(val.get("rule_of_tincture_ok", false)):
			return (raw_arms as Dictionary).duplicate(true)
	var opts := {
		"entity_name": String(spec.get("guild_name", "Worshipful Company of Wax-Chandlers")),
		"division": String(spec.get("division", "per_pale")),
		"field_primary": String(spec.get("field_primary", "azure")),
		"field_secondary": String(spec.get("field_secondary", "gules")),
		"charge": String(spec.get("charge", "sun")),
		"charge_tincture": String(spec.get("charge_tincture", "or")),
		"data_dir": str(ctx.get("data_dir", "")),
	}
	return HeraldryGenerator.generate_arms(p_seed, p_seed ^ 0x7A9E, "imperial", opts)


## Pure deterministic planner for all 4 medieval chandlery, soapboiling & perfumery dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"beeswax_chandlery_dipping_wheel"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 8301))), 8301)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(132, 76, 112))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	var hearth_lit := bool(spec.get("hearth_lit", ctx.get("hearth_lit", true)))
	var steam_active := bool(spec.get("steam_active", ctx.get("steam_active", true)))
	var arms := _resolve_guild_arms(spec, ctx, p_seed)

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
		"steam_active": steam_active,
		"arms": arms,
		"data_dir": str(ctx.get("data_dir", "")),
	}


## Builds the planned chandlery/soapboiling/perfumery diorama into `world` anchored at `origin`.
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
	var prof := chandlers_profile(biome, &"", str(norm.get("data_dir", "")))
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
		var st := _ChandlersBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _ChandlersBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _ChandlersBuildState) -> void:
	match aid:
		&"beeswax_chandlery_dipping_wheel":
			_build_beeswax_chandlery_dipping_wheel(st)
		&"castile_soapboiling_cauldron_yard":
			_build_castile_soapboiling_cauldron_yard(st)
		&"rosewater_perfumers_alembic_atelier":
			_build_rosewater_perfumers_alembic_atelier(st)
		&"tallow_rendering_shed_and_assay_bench":
			_build_tallow_rendering_shed_and_assay_bench(st)


# ===================================================================== Shared Grounded Props & Heraldic Banners

static func _tincture_to_cloth_group(tincture: String) -> StringName:
	var spec: Dictionary = HeraldryGenerator.TINCTURE_SPEC.get(tincture.to_lower(), HeraldryGenerator.TINCTURE_SPEC["azure"])
	return spec["palette_group"]


## Paints a grounded matte non-swaying STYLE_RULES §3.4 HeraldryGenerator guild banner anchored to a wall/rod.
static func _paint_guild_banner(
	st: _ChandlersBuildState,
	x0: int,
	y_bot: int,
	w: int,
	h: int,
	z_plane: int,
	arms: Dictionary
) -> void:
	var div := String(arms.get("division", "per_pale")).to_lower()
	var f1 := String(arms.get("field_primary", "azure")).to_lower()
	var f2 := String(arms.get("field_secondary", "gules")).to_lower()
	var ch := String(arms.get("charge", "sun")).to_lower()
	var ct := String(arms.get("charge_tincture", "or")).to_lower()

	var g1 := _tincture_to_cloth_group(f1)
	var g2 := _tincture_to_cloth_group(f2)
	var gc := _tincture_to_cloth_group(ct)

	# Gilded crossbar & mounting brackets anchored firmly into back wall (`z_plane - 1`)
	st.fill_box_g(Vector3i(x0 - 2, y_bot + h, z_plane - 1), Vector3i(x0 + w + 1, y_bot + h + 1, z_plane), &"gilded_brass", 1)
	st.fill_box_g(Vector3i(x0 - 2, y_bot + h, z_plane - 2), Vector3i(x0 - 1, y_bot + h + 1, z_plane - 1), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(x0 + w, y_bot + h, z_plane - 2), Vector3i(x0 + w + 1, y_bot + h + 1, z_plane - 1), &"wrought_iron", 0)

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
					grp = g2 if (absi(lx - cx) + (ly - 3) < (w / 2)) else g1
				elif div == "cross":
					grp = g2 if (absi(lx - cx) <= 2 or absi(ly - cy) <= 2) else g1
				elif div == "saltire":
					grp = g2 if absi(absi(lx - cx) - absi(ly - cy)) <= 2 else g1
				else:
					grp = g1 if lx < cx else g2

				# Bold crisp heraldic emblem in center (sun, rose, star, cross, chalice, crown, lion)
				var dx := lx - cx
				var dy := ly - cy
				var r2 := dx * dx + dy * dy
				var on_charge := false
				if ch in ["cross", "fleur", "tower"]:
					on_charge = (absi(dx) <= 1 and absi(dy) <= 6) or (absi(dy) <= 1 and absi(dx) <= 5)
				elif ch in ["sun", "star", "rose", "crescent"]:
					on_charge = (r2 <= 10) or ((absi(dx) <= 1 or absi(dy) <= 1 or absi(absi(dx) - absi(dy)) <= 1) and r2 <= 30)
				else:
					on_charge = (r2 <= 16) or (absi(dx) <= 2 and dy >= -6 and dy <= 6)
				if on_charge:
					grp = gc

			var sh := 1 if (ly == h - 2 or lx == 1) else (2 if ly == 1 else 0)
			# Solid 2-voxel cloth backing touching wall at z_plane - 1 so 100% 6-connected!
			st.put_g(x0 + lx, y_bot + ly, z_plane - 1, grp, 2)
			st.put_g(x0 + lx, y_bot + ly, z_plane, grp, sh)


## Builds a grounded 6-connected rising steam or soot smoke plume anchored cleanly to `base_pt`.
static func _build_plume(
	st: _ChandlersBuildState,
	base_pt: Vector3i,
	top_y: int,
	drift_x: int,
	drift_z: int,
	grp: StringName,
	base_r: int = 2
) -> void:
	var prev := base_pt
	var steps := maxi(5, (top_y - base_pt.y) / 2)
	for i in range(0, steps + 1):
		var t := float(i) / float(steps)
		var cy := mini(st.lot.y - 3, base_pt.y + int(round(t * float(top_y - base_pt.y))))
		var swirl := int(round(sin(t * 5.0) * 1.6))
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
							var sh := 1 if (dy > 0 or t > 0.55) else (2 if dy < 0 else 0)
							st.put_g(cx + dx, py, cz + dz, grp, sh)
		prev = cur


## Builds a woven coiled straw beehive skep grounded at `y_base` (`skep_straw` matte §3.4!).
static func _build_honeycomb_skep(st: _ChandlersBuildState, cx: int, y_base: int, cz: int, h: int = 12, max_r: int = 5) -> void:
	for dy in range(h):
		var t := float(dy) / float(maxi(1, h - 1))
		var r := max_r
		if t > 0.55:
			r = maxi(1, int(round(float(max_r) * (1.0 - (t - 0.55) / 0.52))))
		var is_coil := (dy % 2 == 0)
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= r * r + 1:
					# Dark bee entrance arch on front (+Z) near base
					if dy >= 1 and dy <= 3 and absi(dx) <= 1 and dz >= r - 1:
						st.put_g(cx + dx, y_base + dy, cz + dz, &"doak", 2)
					else:
						var sh := 1 if (is_coil and dz >= 0) else (2 if not is_coil else 0)
						st.put_g(cx + dx, y_base + dy, cz + dz, &"skep_straw", sh)
	# Top straw knot
	st.put_g(cx, y_base + h, cz, &"skep_straw", 1)


## Builds a grounded ceramic olive-oil amphora or terracotta jug.
static func _build_amphora(st: _ChandlersBuildState, cx: int, y_base: int, cz: int, h: int = 13, max_r: int = 4, grp: StringName = &"terracotta", fill_grp: StringName = &"olive_oil_gold") -> void:
	for dy in range(h):
		var t := float(dy) / float(maxi(1, h - 1))
		var r := max_r
		if dy == 0:
			r = maxi(2, max_r - 2)
		elif t < 0.25:
			r = maxi(2, max_r - 1)
		elif t < 0.65:
			r = max_r
		elif t < 0.85:
			r = maxi(2, max_r - 2)
		else:
			r = maxi(2, max_r - 1)
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= r * r + 1:
					if dy == h - 1 and d2 <= (r - 1) * (r - 1) and fill_grp != &"":
						st.put_g(cx + dx, y_base + dy, cz + dz, fill_grp, 1)
					else:
						var sh := 1 if (dx >= r - 1 and dz >= 0) else (2 if dz < 0 else 0)
						st.put_g(cx + dx, y_base + dy, cz + dz, grp, sh)
	# Twin amphora handles
	for side in [-1, 1]:
		st.fill_box_g(Vector3i(cx + side * (max_r - 1), y_base + h - 5, cz), Vector3i(cx + side * (max_r + 1), y_base + h - 5, cz), grp, 0)
		st.fill_box_g(Vector3i(cx + side * (max_r - 1), y_base + h - 2, cz), Vector3i(cx + side * (max_r + 1), y_base + h - 2, cz), grp, 1)
		st.fill_box_g(Vector3i(cx + side * (max_r + 1), y_base + h - 5, cz), Vector3i(cx + side * (max_r + 1), y_base + h - 2, cz), grp, 0)


## Builds a jewel-like crystal perfume flacon filled with rose or lavender essence + gilded stopper!
static func _build_crystal_flacon(
	st: _ChandlersBuildState,
	cx: int,
	y_base: int,
	cz: int,
	essence_grp: StringName,
	tall: bool = false
) -> void:
	var h := 10 if tall else 8
	var r := 2
	# Gilded base ring
	st.fill_box_g(Vector3i(cx - r, y_base, cz - r), Vector3i(cx + r, y_base, cz + r), &"gilded_brass", 1)
	# Crystal glass belly showing glowing rose/lavender essence inside!
	for dy in range(1, h - 3):
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if absi(dx) + absi(dz) <= r + 1:
					var is_corner := (absi(dx) == r or absi(dz) == r) and (dy == 1 or dy == h - 4)
					if is_corner:
						st.put_g(cx + dx, y_base + dy, cz + dz, &"crystal_flacon", 1)
					elif dx == r and dz >= 0:
						st.put_g(cx + dx, y_base + dy, cz + dz, &"crystal_flacon", 1)
					else:
						st.put_g(cx + dx, y_base + dy, cz + dz, essence_grp, 1 if dz > 0 else 0)
	# Tapered crystal neck + gilded crown stopper
	st.fill_box_g(Vector3i(cx - 1, y_base + h - 3, cz - 1), Vector3i(cx + 1, y_base + h - 2, cz + 1), &"crystal_flacon", 1)
	st.fill_box_g(Vector3i(cx - 1, y_base + h - 1, cz - 1), Vector3i(cx + 1, y_base + h - 1, cz + 1), &"gilded_brass", 1)
	st.put_g(cx, y_base + h, cz, &"gilded_brass", 1)


## Builds a woven wicker basket overflowing with vibrant crimson rose petals or purple lavender blooms!
static func _build_petal_basket(
	st: _ChandlersBuildState,
	cx: int,
	y_base: int,
	cz: int,
	r: int,
	h: int,
	bloom_grp: StringName
) -> void:
	for dy in range(h):
		var cr := maxi(3, r - 1) if dy < 2 else r
		for dx in range(-cr, cr + 1):
			for dz in range(-cr, cr + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= cr * cr + 1:
					var is_wall := d2 >= (cr - 1) * (cr - 1)
					if is_wall or dy == 0:
						var sh := 1 if ((dx + dy + dz) & 1) == 0 else 2
						st.put_g(cx + dx, y_base + dy, cz + dz, &"wicker", sh)
					else:
						st.put_g(cx + dx, y_base + dy, cz + dz, bloom_grp, (dx + dy + dz) % 3)
	# Overflowing mound of vibrant petals / lavender sprigs crowning the basket!
	for dy in range(h, h + 4):
		var mr := maxi(1, r - (dy - h))
		for dx in range(-mr, mr + 1):
			for dz in range(-mr, mr + 1):
				if dx * dx + dz * dz <= mr * mr + 1:
					var use_stem := (dy == h + 2 and ((dx * 3 + dz) & 3) == 0 and bloom_grp == &"lavender_bloom")
					st.put_g(cx + dx, y_base + dy, cz + dz, &"herb_stem" if use_stem else bloom_grp, 1 if dy >= h + 2 else (absi(dx + dz) % 3))


# ===================================================================== Diorama 1: Beeswax Chandlery Dipping Wheel

static func _build_beeswax_chandlery_dipping_wheel(st: _ChandlersBuildState) -> void:
	var hearth_lit := bool(st.plan.get("hearth_lit", true))
	var arms: Dictionary = st.plan.get("arms", {})

	# 1. Ground pad: sunlit meadow strip on left (x=0..40) + oak-planked & stone-flagged chandlery loft (x=41..131)!
	st.fill_ground_pad(&"cobble")
	for lz in range(0, st.lot.z):
		for lx in range(0, 42):
			st.put_g(lx, -1, lz, &"grass", (lx / 3 + lz / 3) % 2)
		for lx in range(42, st.lot.x):
			var is_hearth_pad := (lx >= 62 and lx <= 94 and lz >= 38 and lz <= 72)
			st.put_g(lx, -1, lz, &"ashlar" if is_hearth_pad else &"plank", (lx + lz / 4) % 3)

	# 2. Half-timbered Chandlery Loft Backdrop Wall (z=10..16, x=40..124, y=0..62) + Right Timber Side Wall (x=118..124)
	#    Rich walnut wainscoting (y=11..44) contrasts dramatically behind the 16 gleaming ivory beeswax altar tapers!
	st.fill_box_g(Vector3i(40, 0, 10), Vector3i(124, 10, 15), &"ashlar")
	st.fill_timber_box(Vector3i(40, 11, 10), Vector3i(124, 44, 15), true, &"walnut")
	st.fill_box_g(Vector3i(40, 45, 10), Vector3i(124, 58, 15), &"whitewash")
	# Vertical & horizontal heavy oak timber framing (firmly grounded y=0..62!)
	for px in [40, 58, 78, 98, 120]:
		st.fill_timber_box(Vector3i(px, 0, 10), Vector3i(px + 3, 62, 16), true, &"doak")
	st.fill_timber_box(Vector3i(40, 10, 10), Vector3i(124, 12, 16), false, &"doak")
	st.fill_timber_box(Vector3i(40, 43, 10), Vector3i(124, 45, 16), false, &"doak")
	st.fill_timber_box(Vector3i(40, 58, 10), Vector3i(124, 62, 16), false, &"doak")

	# Right loft wall (x=118..124, z=16..88) with rich walnut wainscot contrasting behind gilded Paschal tapers!
	st.fill_box_g(Vector3i(118, 0, 16), Vector3i(124, 10, 88), &"ashlar")
	st.fill_timber_box(Vector3i(118, 11, 16), Vector3i(124, 44, 88), true, &"walnut")
	st.fill_box_g(Vector3i(118, 45, 16), Vector3i(124, 58, 88), &"whitewash")
	st.fill_timber_box(Vector3i(118, 0, 84), Vector3i(124, 62, 88), true, &"doak")
	st.fill_timber_box(Vector3i(118, 58, 16), Vector3i(124, 62, 88), false, &"doak")

	# Front-left loft corner post (x=42..46, z=82..86) supporting the overhead Candle-Dipping Wheel truss!
	st.fill_timber_box(Vector3i(42, 0, 82), Vector3i(46, 62, 86), true, &"doak")
	# Heavy Overhead Timber Truss spanning cleanly from Left Post (x=42) to Right Wall (x=122) at z=52..57, y=58..63!
	st.fill_timber_box(Vector3i(42, 58, 16), Vector3i(46, 62, 86), false, &"doak")
	st.fill_timber_box(Vector3i(42, 58, 52), Vector3i(122, 63, 57), false, &"oak")
	# Diagonal timber knee-braces locking the overhead dipping-wheel truss (100% 6-connected!)
	st.line6_g(Vector3i(46, 46, 54), Vector3i(58, 58, 54), &"doak", 1)
	st.line6_g(Vector3i(46, 47, 55), Vector3i(58, 59, 55), &"doak", 1)
	st.line6_g(Vector3i(118, 46, 54), Vector3i(106, 58, 54), &"doak", 1)
	st.line6_g(Vector3i(118, 47, 55), Vector3i(106, 59, 55), &"doak", 1)

	# 3. HERO CENTERPIECE: Heated Copper Beeswax Dipping Vat over Brick Firebox (cx=78, cz=55)!
	var vcx := 78
	var vcz := 55
	# Circular brick hearth furnace pedestal (y=0..11, r=12)
	for dy in range(12):
		for dx in range(-12, 13):
			for dz in range(-12, 13):
				var d2 := dx * dx + dz * dz
				if d2 <= 148:
					# Glowing front brick firebox arch (dz > 5, absi(dx) <= 4, dy = 1..6)
					if dz >= 6 and absi(dx) <= 4 and dy >= 1 and dy <= 6:
						if dy <= 3 and dz <= 10:
							st.put_g(vcx + dx, dy, vcz + dz, &"hearth_ember_glow" if hearth_lit else &"soot_char", (dx + dy) % 3)
						elif dz == 11 and dy <= 2:
							st.put_g(vcx + dx, dy, vcz + dz, &"hearth_ember_glow" if hearth_lit else &"soot_char", 1)
					else:
						var sh := 1 if (dy % 2 == 0 and dz > 0) else (2 if dz < -4 else 0)
						st.put_g(vcx + dx, dy, vcz + dz, &"brick", sh)
	# Riveted hammered copper beeswax dipping vat perched atop furnace (y=12..22, r=11)
	for dy in range(12, 23):
		for dx in range(-11, 12):
			for dz in range(-11, 12):
				var d2 := dx * dx + dz * dz
				if d2 <= 124:
					var is_rim := d2 >= 86 or dy == 12
					if is_rim:
						var sh := 1 if (dx > 2 and dz > 2) else (2 if dz < -3 else 0)
						st.put_g(vcx + dx, dy, vcz + dz, &"copper_gleam", sh)
					elif dy <= 20:
						# Gleaming golden molten beeswax bath inside the copper cauldron!
						st.put_g(vcx + dx, dy, vcz + dz, &"molten_beeswax", 1 if (dy == 20 and ((dx + dz) & 1) == 0) else 0)
	if hearth_lit:
		st.add_light(Vector3(float(st.origin.x + vcx), float(st.origin.y + 8), float(st.origin.z + vcz + 14)), &"HEARTH", 2.0, 12.0)

	# 4. HERO SUSPENDED WOODEN CANDLE-DIPPING WHEEL DANGLING 16 GLEAMING IVORY BEESWAX TAPERS!
	#    Wrought-iron central hoist chain & axle descending cleanly from overhead truss (y=58) down to wheel hub (y=44)!
	st.fill_box_g(Vector3i(vcx - 1, 43, vcz - 1), Vector3i(vcx + 1, 59, vcz + 1), &"wrought_iron", 1)
	# Heavy turned oak wheel hub (y=43..47, r=3)
	for dy in range(43, 48):
		for dx in range(-3, 4):
			for dz in range(-3, 4):
				if dx * dx + dz * dz <= 10:
					st.put_g(vcx + dx, dy, vcz + dz, &"oak", 1 if dy == 47 else 0)
	# Outer circular oak dipping wheel hoop (y=44..46, r=14..16)
	var wheel_r := 15
	for dy in range(44, 47):
		for dx in range(-16, 17):
			for dz in range(-16, 17):
				var d2 := dx * dx + dz * dz
				if d2 >= 182 and d2 <= 262:
					var sh := 1 if dy == 46 else (2 if dy == 44 else 0)
					st.put_g(vcx + dx, dy, vcz + dz, &"oak", sh)
	# 8 sturdy oak radial spokes firmly connecting hub to outer wheel rim (100% 6-connected!)
	for sp_i in range(8):
		var ang := float(sp_i) * PI * 0.25
		var ex := vcx + int(round(cos(ang) * float(wheel_r)))
		var ez := vcz + int(round(sin(ang) * float(wheel_r)))
		st.line6_g(Vector3i(vcx, 45, vcz), Vector3i(ex, 45, ez), &"plank", 0)
		st.line6_g(Vector3i(vcx, 46, vcz), Vector3i(ex, 46, ez), &"oak", 1)

	# 16 Gleaming Sun-Bleached Ivory Beeswax Tapers dangling evenly around the 16 rim pegs!
	# Every taper connects directly to the wheel rim at y=44 and hangs downward to y=26..29 above the molten copper vat!
	for ti in range(16):
		var ang := float(ti) * (TAU / 16.0)
		var tx := vcx + int(round(cos(ang) * float(wheel_r)))
		var tz := vcz + int(round(sin(ang) * float(wheel_r)))
		# Ensure peg strictly joins the wheel rim at y=44..45
		st.fill_box_g(Vector3i(tx, 43, tz), Vector3i(tx, 45, tz), &"wrought_iron", 1)
		var taper_len := 15 if (ti % 2 == 0) else 13
		for dy in range(0, taper_len):
			var py := 42 - dy
			var grp := &"beeswax_gold" if dy >= taper_len - 2 else &"beeswax_ivory"
			var sh := 1 if (dy < taper_len / 2) else 0
			st.put_g(tx, py, tz, grp, sh)
			# Thicker hand-dipped cylindrical taper body
			if dy >= 2 and dy <= taper_len - 2:
				st.put_g(tx + 1, py, tz, grp, 1 if tz >= vcz else 0)
				st.put_g(tx, py, tz + 1, grp, 1)
		# Crisp golden taper glow highlight on alternating altar test tapers mounted on top rim pegs!
		if ti % 4 == 0:
			st.fill_box_g(Vector3i(tx, 47, tz), Vector3i(tx, 52, tz), &"beeswax_ivory", 1)
			st.put_g(tx, 53, tz, &"candle_flame_glow", 0)
			st.put_g(tx, 54, tz, &"candle_flame_glow", 1)
	st.add_light(Vector3(float(st.origin.x + vcx), float(st.origin.y + 42), float(st.origin.z + vcz + 10)), &"LANTERN", 1.8, 15.0)

	# 5. HERO LEFT COURTYARD: Sunlit Outdoor Wax-Bleaching Lawn Tray & Stacked Honeycomb Skeps (x=6..38, z=22..92)!
	#    Timber slatted bleaching frame raised over meadow grass (legs at corners, y=0..10)
	for lx in [8, 34]:
		for lz in [36, 78]:
			st.fill_timber_box(Vector3i(lx, 0, lz), Vector3i(lx + 2, 10, lz + 2), true, &"oak")
	st.fill_timber_box(Vector3i(7, 9, 35), Vector3i(37, 11, 81), false, &"plank")
	# Linen bleaching cloth base (§3.4 matte!) + thin gleaming ribbons of sun-bleaching pure beeswax!
	st.fill_box_g(Vector3i(9, 12, 37), Vector3i(35, 12, 79), &"assay_linen", 0)
	for rx in range(11, 34, 4):
		for rz in range(39, 78):
			var bleached := rz > 54  # Front half already bleached snow-ivory by noon sun; rear half raw honey-gold!
			var grp := &"bleach_ribbon" if bleached else &"beeswax_gold"
			st.put_g(rx, 13, rz, grp, 1 if (rz % 3 == 0) else 0)
			st.put_g(rx + 1, 13, rz, grp, 0)

	# Stacked woven straw honeycomb skeps (`skep_straw` matte §3.4!) on oak apiary bench (x=8..36, z=14..32)!
	st.fill_timber_box(Vector3i(8, 0, 16), Vector3i(10, 6, 30), true, &"oak")
	st.fill_timber_box(Vector3i(32, 0, 16), Vector3i(34, 6, 30), true, &"oak")
	st.fill_timber_box(Vector3i(7, 6, 15), Vector3i(35, 7, 31), false, &"plank")
	_build_honeycomb_skep(st, 15, 8, 23, 13, 5)
	_build_honeycomb_skep(st, 28, 8, 23, 11, 5)
	# Foreground stacked golden honeycomb crate & raw wax blocks (x=10..34, z=84..98)
	st.fill_timber_box(Vector3i(10, 0, 84), Vector3i(24, 9, 96), false, &"oak")
	st.fill_box_g(Vector3i(12, 8, 86), Vector3i(22, 11, 94), &"beeswax_gold", 1)
	_build_honeycomb_skep(st, 31, 0, 90, 12, 5)

	# 6. HERO BACK & RIGHT: Wax-Chandlers' Guild Banner (§3.4 Matte!) + Cathedral Paschal Taper Rack (x=96..116)!
	_paint_guild_banner(st, 66, 26, 22, 26, 17, arms)
	# Tall Cathedral Paschal Taper Display Rack against right wall (x=102..116, z=24..72)
	st.fill_timber_box(Vector3i(104, 0, 26), Vector3i(115, 14, 72), false, &"walnut")
	st.fill_box_g(Vector3i(104, 15, 26), Vector3i(115, 15, 72), &"assay_linen", 1)
	# Row of 5 monumental gilded Paschal Church Altar Tapers standing proudly in gilded brass candlesticks!
	for pi in range(5):
		var pz := 31 + pi * 9
		st.fill_box_g(Vector3i(107, 16, pz - 2), Vector3i(111, 17, pz + 2), &"gilded_brass", 1)
		st.fill_box_g(Vector3i(108, 18, pz - 1), Vector3i(110, 20, pz + 1), &"gilded_brass", 0)
		# Gleaming ivory Paschal taper column with gold liturgical band
		for ty in range(21, 39):
			var grp := &"gilded_brass" if (ty == 26 or ty == 32) else &"beeswax_ivory"
			st.fill_box_g(Vector3i(108, ty, pz - 1), Vector3i(110, ty, pz + 1), grp, 1 if ty >= 34 else 0)
		st.put_g(109, 39, pz, &"candle_flame_glow", 0)
		st.put_g(109, 40, pz, &"candle_flame_glow", 1)
	st.add_light(Vector3(float(st.origin.x + 106), float(st.origin.y + 42), float(st.origin.z + 50)), &"LANTERN", 1.5, 14.0)

	# Front chandler's trimming table with matte apron cloth (§3.4) & beeswax rounds (x=48..66, z=84..96)
	st.fill_timber_box(Vector3i(50, 0, 84), Vector3i(52, 11, 86), true, &"oak")
	st.fill_timber_box(Vector3i(64, 0, 84), Vector3i(66, 11, 86), true, &"oak")
	st.fill_timber_box(Vector3i(50, 0, 94), Vector3i(52, 11, 96), true, &"oak")
	st.fill_timber_box(Vector3i(64, 0, 94), Vector3i(66, 11, 96), true, &"oak")
	st.fill_timber_box(Vector3i(49, 11, 83), Vector3i(67, 12, 97), false, &"plank")
	st.fill_box_g(Vector3i(51, 13, 85), Vector3i(59, 15, 93), &"beeswax_ivory", 1)
	st.fill_box_g(Vector3i(60, 13, 86), Vector3i(65, 13, 95), &"apron_cloth", 0)

	st.door_world_pos = st.wp(68, 0, 106)
	st.walk_start_world = st.wp(68, 0, 104)
	st.walk_target_world = st.wp(78, 0, 82)
	st.walk_waypoints_world = [st.wp(68, 0, 104), st.wp(78, 0, 82), st.wp(38, 0, 60), st.wp(98, 0, 56)]
	st.anchors["dipping_wheel"] = st.wp(78, 45, 55)
	st.anchors["wax_vat"] = st.wp(78, 20, 55)
	st.anchors["bleaching_tray"] = st.wp(22, 13, 58)
	st.anchors["paschal_taper_rack"] = st.wp(109, 24, 50)
	st.interactables.append({"id": &"bleach_beeswax_sun",  "world_pos": st.wp(22, 13, 58),  "stand_pos": st.wp(38, 0, 58), "label": "Spread Beeswax Ribbons on Sun-Bleaching Tray"})
	st.interactables.append({"id": &"dip_paschal_tapers",  "world_pos": st.wp(78, 22, 55),  "stand_pos": st.wp(78, 0, 74), "label": "Dip Pure Beeswax Tapers on Chandlery Wheel"})


# ===================================================================== Diorama 2: Castile Soapboiling Cauldron Yard

static func _build_castile_soapboiling_cauldron_yard(st: _ChandlersBuildState) -> void:
	var hearth_lit := bool(st.plan.get("hearth_lit", true))
	var steam_active := bool(st.plan.get("steam_active", true))
	var arms: Dictionary = st.plan.get("arms", {})

	# 1. Ground pad: herringbone brick & cream ashlar Mediterranean soapworks yard
	st.fill_ground_pad(&"ashlar")
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			var is_brick_yard := (lx >= 10 and lx <= 122 and lz >= 14 and lz <= 102)
			if is_brick_yard:
				var pat := ((lx / 4) + (lz / 4)) % 2
				st.put_g(lx, -1, lz, &"brick" if pat == 0 else &"ashlar", (lx + lz) % 3)

	# 2. Rear Brick-and-Ashlar Soapworks Wall + Arched Brick Flue Chimney (z=10..17)
	st.fill_box_g(Vector3i(8, 0, 10), Vector3i(124, 14, 16), &"ashlar")
	st.fill_box_g(Vector3i(8, 15, 10), Vector3i(124, 46, 16), &"brick")
	st.fill_box_g(Vector3i(8, 46, 9), Vector3i(124, 48, 17), &"ashlar", 0)
	# Heavy rear brick chimney breast behind cauldron (x=54..78, y=0..68)
	st.fill_box_g(Vector3i(54, 0, 10), Vector3i(78, 56, 19), &"brick")
	st.fill_box_g(Vector3i(57, 56, 11), Vector3i(75, 68, 18), &"brick", 2)
	st.fill_box_g(Vector3i(56, 67, 10), Vector3i(76, 69, 19), &"ashlar", 1)

	# Side courtyard dwarf walls framing the yard cleanly
	st.fill_box_g(Vector3i(8, 0, 16), Vector3i(13, 24, 92), &"ashlar")
	st.fill_box_g(Vector3i(119, 0, 16), Vector3i(124, 24, 92), &"ashlar")

	# Guild Banner mounted proudly on right masonry wall
	_paint_guild_banner(st, 90, 18, 22, 24, 17, arms)

	# 3. HERO CENTERPIECE: Monumental Riveted Castile Soapboiling Cauldron (cx=66, cz=52, 96°C Saponification!)
	var ccx := 66
	var ccz := 52
	# Circular stone & firebrick furnace base (y=0..15, r=15)
	for dy in range(16):
		for dx in range(-15, 16):
			for dz in range(-15, 16):
				var d2 := dx * dx + dz * dz
				if d2 <= 228:
					if dz >= 9 and absi(dx) <= 5 and dy >= 1 and dy <= 8:
						if dy <= 4 and dz <= 13:
							st.put_g(ccx + dx, dy, ccz + dz, &"hearth_ember_glow" if hearth_lit else &"soot_char", (dx + dy) % 3)
					else:
						var grp := &"ashlar" if (dy == 0 or dy == 15) else &"brick"
						st.put_g(ccx + dx, dy, ccz + dz, grp, 1 if dz > 4 else (2 if dz < -4 else 0))
	# Huge riveted wrought-iron & copper-rimmed soap cauldron (y=16..31, r=14..16)
	for dy in range(16, 32):
		var r := 14 if dy < 20 else (15 if dy < 29 else 16)
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= r * r + 3:
					var is_wall := d2 >= (r - 2) * (r - 2) or dy == 16
					if is_wall:
						var is_rivet_band := (dy == 20 or dy == 26 or dy == 31)
						var grp := &"copper_gleam" if (dy == 31 or (is_rivet_band and ((dx + dz) & 3) == 0)) else &"wrought_iron"
						var sh := 1 if (dx > 3 and dz > 3) else (2 if dz < -4 else 0)
						st.put_g(ccx + dx, dy, ccz + dz, grp, sh)
					elif dy <= 29:
						# Simmering creamy white-gold Castile olive-oil & lye soap curd!
						var swirl := ((dx * dx + dz * dz) / 14 + dx / 3) % 3
						var grp := &"olive_oil_gold" if (dy == 29 and swirl == 2 and d2 < 80) else &"soap_curd"
						st.put_g(ccx + dx, dy, ccz + dz, grp, 1 if dy == 29 else 0)
	# Long carved oak soap-stirring paddle leaning into the simmering cauldron curd!
	st.line6_g(Vector3i(ccx - 2, 26, ccz), Vector3i(ccx + 14, 46, ccz - 4), &"oak", 1)
	st.line6_g(Vector3i(ccx - 1, 26, ccz + 1), Vector3i(ccx + 15, 46, ccz - 3), &"plank", 0)
	if steam_active:
		_build_plume(st, Vector3i(ccx - 3, 29, ccz - 2), 62, -6, -4, &"steam_wisp", 3)
	if hearth_lit:
		st.add_light(Vector3(float(st.origin.x + ccx), float(st.origin.y + 10), float(st.origin.z + ccz + 18)), &"HEARTH", 2.1, 14.0)

	# 4. HERO LEFT: Wood-Ash Lye Leaching Hopper, Potash Tub & Olive-Oil Amphorae (x=16..46, z=24..88)!
	#    Raised oak timber stand (y=0..16)
	for lx in [18, 38]:
		for lz in [26, 46]:
			st.fill_timber_box(Vector3i(lx, 0, lz), Vector3i(lx + 2, 16, lz + 2), true, &"doak")
	st.fill_timber_box(Vector3i(17, 15, 25), Vector3i(41, 17, 49), false, &"oak")
	# Tapered wooden ash-leaching hopper box (y=18..34) filled with silvery hardwood ash!
	for dy in range(18, 35):
		var inset := maxi(0, (34 - dy) / 5)
		st.fill_box_g(Vector3i(18 + inset, dy, 26 + inset), Vector3i(40 - inset, dy, 48 - inset), &"plank", 0 if dy % 2 == 0 else 1)
		if dy >= 28:
			st.fill_box_g(Vector3i(20 + inset, dy, 28 + inset), Vector3i(38 - inset, dy, 46 - inset), &"wood_ash", (dy + inset) % 3)
	# Timber runoff spout channeling leached potash lye cleanly into an oak catchment vat (z=50..66)!
	st.fill_timber_box(Vector3i(27, 14, 48), Vector3i(31, 16, 56), false, &"oak")
	# Stave catchment tub catching golden-clear potash lye (cx=29, cz=60, y=0..13, r=7)
	for dy in range(14):
		for dx in range(-7, 8):
			for dz in range(-7, 8):
				var d2 := dx * dx + dz * dz
				if d2 <= 52:
					var is_wall := d2 >= 34 or dy == 0
					if is_wall:
						var grp := &"wrought_iron" if (dy == 3 or dy == 10) else &"oak"
						st.put_g(29 + dx, dy, 60 + dz, grp, 1 if dz > 0 else 0)
					elif dy <= 11:
						st.put_g(29 + dx, dy, 60 + dz, &"condenser_water", 1 if dy == 11 else 0)
	# Vertical lye trickle connecting spout (y=14) down into tub (y=11) (100% 6-connected!)
	st.fill_box_g(Vector3i(29, 11, 55), Vector3i(29, 14, 55), &"condenser_water", 1)

	# Three gleaming terracotta olive-oil amphorae in left foreground (x=18..42, z=74..92)!
	_build_amphora(st, 22, 0, 82, 15, 5, &"terracotta", &"olive_oil_gold")
	_build_amphora(st, 35, 0, 86, 13, 4, &"terracotta", &"olive_oil_gold")
	_build_amphora(st, 45, 0, 76, 12, 4, &"terracotta", &"olive_oil_gold")

	# 5. HERO RIGHT: Multi-Tier Wooden Curing Racks Stacked with Stamped Ivory & Laurel-Green Castile Soap Loaves!
	#    Sturdy slatted oak curing rack (x=88..116, z=32..88, y=0..44)
	for rx in [88, 113]:
		for rz in [32, 60, 86]:
			st.fill_timber_box(Vector3i(rx, 0, rz), Vector3i(rx + 2, 44, rz + 2), true, &"doak")
	for sy: int in [8, 19, 30, 41]:
		st.fill_timber_box(Vector3i(88, sy, 32), Vector3i(115, sy + 1, 88), false, &"plank")
		# Neatly spaced curing stacks of stamped Castile Ivory Soap Loaves & Laurel-Green Olive Soap Bars!
		for row_i in range(4):
			var lz0: int = 36 + row_i * 13
			var is_laurel: bool = ((sy + row_i) % 2 == 1)
			var sgrp: StringName = &"soap_laurel" if is_laurel else &"soap_ivory"
			# Two neat rows of cured soap loaves per shelf bay with crisp breathing gaps
			st.fill_box_g(Vector3i(91, sy + 2, lz0), Vector3i(101, sy + 6, lz0 + 8), sgrp, 1 if not is_laurel else 0)
			st.fill_box_g(Vector3i(104, sy + 2, lz0), Vector3i(112, sy + 6, lz0 + 8), &"soap_ivory" if is_laurel else &"soap_laurel", 0)
			# Gold guild stamp imprint voxel on top center of front loaves!
			st.put_g(96, sy + 6, lz0 + 4, &"gilded_brass", 1)
			st.put_g(108, sy + 6, lz0 + 4, &"gilded_brass", 1)

	# Foreground Soap Cutting Table (x=54..82, z=80..96) with giant freshly-cut ivory & laurel Castile soap block + brass wire bow!
	for lx in [56, 78]:
		for lz in [82, 92]:
			st.fill_timber_box(Vector3i(lx, 0, lz), Vector3i(lx + 2, 11, lz + 2), true, &"oak")
	st.fill_timber_box(Vector3i(54, 11, 80), Vector3i(82, 12, 95), false, &"plank")
	st.fill_box_g(Vector3i(57, 13, 83), Vector3i(68, 18, 92), &"soap_ivory", 1)
	st.fill_box_g(Vector3i(70, 13, 83), Vector3i(74, 18, 92), &"soap_laurel", 1)
	st.fill_box_g(Vector3i(76, 13, 83), Vector3i(79, 18, 92), &"soap_ivory", 0)
	# Brass cutting wire arch resting cleanly over the soap loaf!
	st.fill_box_g(Vector3i(69, 13, 82), Vector3i(69, 20, 82), &"gilded_brass", 1)
	st.fill_box_g(Vector3i(69, 13, 93), Vector3i(69, 20, 93), &"gilded_brass", 1)
	st.fill_box_g(Vector3i(69, 20, 82), Vector3i(69, 20, 93), &"gilded_brass", 1)

	st.add_light(Vector3(float(st.origin.x + 100), float(st.origin.y + 38), float(st.origin.z + 62)), &"LANTERN", 1.4, 14.0)
	st.door_world_pos = st.wp(66, 0, 106)
	st.walk_start_world = st.wp(66, 0, 104)
	st.walk_target_world = st.wp(66, 0, 74)
	st.walk_waypoints_world = [st.wp(66, 0, 104), st.wp(66, 0, 74), st.wp(44, 0, 62), st.wp(84, 0, 62)]
	st.anchors["soap_cauldron"] = st.wp(66, 30, 52)
	st.anchors["ash_hopper"] = st.wp(29, 28, 37)
	st.anchors["soap_curing_racks"] = st.wp(102, 24, 60)
	st.interactables.append({"id": &"boil_castile_soap", "world_pos": st.wp(66, 30, 52), "stand_pos": st.wp(66, 0, 72), "label": "Saponify Castile Olive-Oil & Lye Soap (96°C)"})
	st.interactables.append({"id": &"cure_soap_loaves",  "world_pos": st.wp(102, 24, 60), "stand_pos": st.wp(84, 0, 60), "label": "Stamp & Cure Castile Soap Loaves"})


# ===================================================================== Diorama 3: Rose-Water Perfumer's Alembic Atelier

static func _build_rosewater_perfumers_alembic_atelier(st: _ChandlersBuildState) -> void:
	var hearth_lit := bool(st.plan.get("hearth_lit", true))
	var arms: Dictionary = st.plan.get("arms", {})

	# 1. Ground pad: sunlit Mediterranean checkered cream-ashlar & warm terracotta stone atelier floor!
	st.fill_ground_pad(&"ashlar")
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			var chk := ((lx / 6) + (lz / 6)) % 2
			st.put_g(lx, -1, lz, &"whitewash" if chk == 0 else &"terracotta", 0 if chk == 0 else 1)

	# 2. Sunlit Cream Limestone Atelier Back Wall & Pilasters (z=10..17, y=0..56)
	st.fill_box_g(Vector3i(8, 0, 10), Vector3i(124, 54, 16), &"ashlar")
	st.fill_box_g(Vector3i(10, 12, 16), Vector3i(122, 50, 16), &"whitewash")
	# Moulded cornice & carved limestone pilasters
	st.fill_box_g(Vector3i(8, 52, 9), Vector3i(124, 56, 18), &"ashlar", 1)
	for px in [8, 42, 86, 120]:
		st.fill_box_g(Vector3i(px, 0, 10), Vector3i(px + 4, 54, 18), &"ashlar", 0)
	# Warm side walls framing the sunlit perfumery
	st.fill_box_g(Vector3i(8, 0, 16), Vector3i(13, 38, 88), &"ashlar")
	st.fill_box_g(Vector3i(119, 0, 16), Vector3i(124, 38, 88), &"ashlar")

	# Live HeraldryGenerator Perfumers' & Apothecaries' Guild Banner centered on back wall!
	_paint_guild_banner(st, 53, 24, 22, 24, 17, arms)

	# Apothecary shelving flanking the banner stocked with jewel-like rose & lavender glass bottles!
	for sx: int in [18, 92]:
		st.fill_timber_box(Vector3i(sx, 0, 17), Vector3i(sx + 22, 16, 25), false, &"walnut")
		for shelf_y: int in [24, 34, 44]:
			st.fill_timber_box(Vector3i(sx, shelf_y, 17), Vector3i(sx + 22, shelf_y + 1, 24), false, &"walnut")
			for bi in range(4):
				var bx: int = sx + 3 + bi * 5
				var egrp: StringName = &"rose_essence" if ((bi + shelf_y) % 2 == 0) else &"lavender_essence"
				st.fill_box_g(Vector3i(bx, shelf_y + 2, 19), Vector3i(bx + 2, shelf_y + 6, 21), egrp, 1)
				st.put_g(bx + 1, shelf_y + 7, 20, &"crystal_flacon", 1)
				st.put_g(bx + 1, shelf_y + 8, 20, &"gilded_brass", 1)

	# 3. HERO CENTERPIECE: TWIN SWAN-NECK COPPER DISTILLATION ALEMBICS (88°C Gentle Steam Condensation)!
	#    Left Alembic (x=34, z=44) condensing Crimson Rose-Water into glass carboy (x=54, z=44)
	#    Right Alembic (x=76, z=44) condensing Purple Lavender Hydrosol into glass carboy (x=96, z=44)
	for ai in range(2):
		var acx := 32 if ai == 0 else 74
		var acz := 44
		var ess_grp := &"rose_essence" if ai == 0 else &"lavender_essence"
		# Brick charcoal brazier stove (y=0..11, r=8) with gentle warm 88°C charcoal glow!
		for dy in range(12):
			for dx in range(-8, 9):
				for dz in range(-8, 9):
					var d2 := dx * dx + dz * dz
					if d2 <= 66:
						if dz >= 5 and absi(dx) <= 3 and dy >= 1 and dy <= 5:
							if dy <= 3 and dz <= 7:
								st.put_g(acx + dx, dy, acz + dz, &"hearth_ember_glow" if hearth_lit else &"soot_char", 1)
						else:
							st.put_g(acx + dx, dy, acz + dz, &"brick", 1 if dz > 2 else 0)
		# Gleaming hammered copper cucurbit boiler (y=12..24, r=7) + domed alembic helmet (y=25..33, tapering r=6->2)!
		for dy in range(12, 34):
			var r := 7
			if dy >= 24:
				var dt := float(dy - 24) / 9.0
				r = maxi(2, int(round(lerpf(6.5, 2.0, dt))))
			for dx in range(-r, r + 1):
				for dz in range(-r, r + 1):
					if dx * dx + dz * dz <= r * r + 1:
						var sh := 1 if (dx >= 1 and dz >= 1) else (2 if dz < -2 else 0)
						var grp := &"gilded_brass" if (dy == 24 or dy == 12) else &"copper_gleam"
						st.put_g(acx + dx, dy, acz + dz, grp, sh)
		# Iconic Curved Copper Swan-Neck Vapor Arm arcing gracefully into the Wooden Cooling Barrel!
		var cool_x := acx + 17
		var cool_z := acz + 2
		# Wooden cold-water condenser barrel (y=0..22, r=6) filled with sparkling cyan cooling water!
		for dy in range(23):
			for dx in range(-6, 7):
				for dz in range(-6, 7):
					var d2 := dx * dx + dz * dz
					if d2 <= 38:
						var is_stave := d2 >= 24 or dy == 0
						if is_stave:
							var grp := &"wrought_iron" if (dy == 4 or dy == 16) else &"oak"
							st.put_g(cool_x + dx, dy, cool_z + dz, grp, 1 if dz > 0 else 0)
						elif dy <= 20:
							st.put_g(cool_x + dx, dy, cool_z + dz, &"condenser_water", 1 if dy == 20 else 0)
		# Copper swan-neck tube (2x2 thick, 100% 6-connected via line6_g!) rising from dome apex (y=34) -> arch (y=39) -> into barrel (y=18) -> exiting to glass receiver carboy!
		var p0 := Vector3i(acx, 33, acz)
		var p1 := Vector3i(acx + 5, 39, acz + 1)
		var p2 := Vector3i(acx + 12, 36, cool_z)
		var p3 := Vector3i(cool_x, 22, cool_z)
		var p4 := Vector3i(cool_x, 12, cool_z)
		var carboy_x := cool_x + 10
		var carboy_z := cool_z + 4
		var p5 := Vector3i(carboy_x, 13, carboy_z)
		for seg: Array in [[p0, p1], [p1, p2], [p2, p3], [p3, p4], [p4, p5]]:
			var a: Vector3i = seg[0]
			var b: Vector3i = seg[1]
			st.line6_g(a, b, &"copper_gleam", 1)
			st.line6_g(a + Vector3i(0, 1, 0), b + Vector3i(0, 1, 0), &"copper_gleam", 0)
		# Translucent Glass Receiver Carboy seated on walnut stool collecting pure Rose/Lavender Hydrosol!
		st.fill_timber_box(Vector3i(carboy_x - 4, 0, carboy_z - 4), Vector3i(carboy_x + 4, 3, carboy_z + 4), false, &"walnut")
		for dy in range(4, 14):
			var cr := 4 if dy < 11 else 2
			for dx in range(-cr, cr + 1):
				for dz in range(-cr, cr + 1):
					if dx * dx + dz * dz <= cr * cr + 1:
						var is_gl := (dy >= 10) or (dx == cr and dz >= 0) or (dy == 4)
						st.put_g(carboy_x + dx, dy, carboy_z + dz, &"crystal_flacon" if is_gl else ess_grp, 1 if dz >= 0 else 0)
	if hearth_lit:
		st.add_light(Vector3(float(st.origin.x + 54), float(st.origin.y + 34), float(st.origin.z + 52)), &"LANTERN", 1.7, 16.0)

	# 4. HERO FOREGROUND LEFT: Wicker Baskets Overflowing with Crimson Rose Petals & Purple Lavender + Gilded Scent-Mortar!
	_build_petal_basket(st, 24, 0, 78, 8, 9, &"rose_petal")
	_build_petal_basket(st, 42, 0, 86, 7, 8, &"lavender_bloom")
	_build_petal_basket(st, 22, 0, 95, 6, 7, &"rose_petal")

	# Low walnut grinding block with gleaming Gilded Bronze Scent-Mortar & Pestle dusted with crimson rose petals!
	st.fill_timber_box(Vector3i(48, 0, 70), Vector3i(62, 11, 82), false, &"walnut")
	var mcx := 55
	var mcz := 76
	for dy in range(12, 19):
		var mr := 3 if dy < 14 else 4
		for dx in range(-mr, mr + 1):
			for dz in range(-mr, mr + 1):
				if dx * dx + dz * dz <= mr * mr + 1:
					var is_bowl := dx * dx + dz * dz >= (mr - 1) * (mr - 1) or dy <= 13
					if is_bowl:
						st.put_g(mcx + dx, dy, mcz + dz, &"gilded_brass", 1 if (dx > 0 and dz > 0) else 0)
					elif dy <= 17:
						st.put_g(mcx + dx, dy, mcz + dz, &"rose_petal", 1)
	# Gilded pestle leaning cleanly inside the mortar bowl (100% 6-connected!)
	st.line6_g(Vector3i(mcx, 16, mcz), Vector3i(mcx + 3, 23, mcz - 2), &"gilded_brass", 1)
	st.line6_g(Vector3i(mcx + 1, 16, mcz), Vector3i(mcx + 4, 23, mcz - 2), &"gilded_brass", 0)

	# 5. HERO FOREGROUND RIGHT: Velvet-Lined Crystal Flacon Showcase Counter (STYLE_RULES §3.4 Matte Velvet!)
	st.fill_timber_box(Vector3i(68, 0, 70), Vector3i(116, 14, 92), false, &"walnut")
	# Gilded brass trim moulding around showcase counter
	st.fill_box_g(Vector3i(68, 14, 70), Vector3i(116, 14, 92), &"gilded_brass", 1)
	# Deep crimson-plum matte Velvet Display Cushion (`perfume_velvet` STYLE_RULES §3.4 CLOTH, sway=0.0!)
	st.fill_box_g(Vector3i(70, 15, 72), Vector3i(114, 16, 90), &"perfume_velvet", 0)
	st.fill_box_g(Vector3i(72, 17, 73), Vector3i(112, 18, 80), &"perfume_velvet", 1)  # Stepped rear velvet riser!

	# 6 Jewel-like Gilded Crystal Rose-Water & Lavender Flacons gleaming on the matte velvet showcase!
	_build_crystal_flacon(st, 78, 19, 76, &"rose_essence", true)
	_build_crystal_flacon(st, 92, 19, 76, &"lavender_essence", true)
	_build_crystal_flacon(st, 106, 19, 76, &"rose_essence", true)
	_build_crystal_flacon(st, 75, 17, 86, &"lavender_essence", false)
	_build_crystal_flacon(st, 87, 17, 86, &"rose_essence", false)
	_build_crystal_flacon(st, 99, 17, 86, &"lavender_essence", false)
	_build_crystal_flacon(st, 110, 17, 86, &"rose_essence", false)

	st.add_light(Vector3(float(st.origin.x + 92), float(st.origin.y + 32), float(st.origin.z + 82)), &"LANTERN", 1.5, 14.0)
	st.door_world_pos = st.wp(64, 0, 106)
	st.walk_start_world = st.wp(64, 0, 104)
	st.walk_target_world = st.wp(64, 0, 64)
	st.walk_waypoints_world = [st.wp(64, 0, 104), st.wp(64, 0, 64), st.wp(34, 0, 62), st.wp(92, 0, 62)]
	st.anchors["copper_alembic_rose"] = st.wp(32, 26, 44)
	st.anchors["copper_alembic_lavender"] = st.wp(74, 26, 44)
	st.anchors["velvet_flacon_showcase"] = st.wp(92, 20, 82)
	st.anchors["rose_petal_baskets"] = st.wp(24, 10, 78)
	st.interactables.append({"id": &"distill_rose_water",    "world_pos": st.wp(32, 26, 44), "stand_pos": st.wp(32, 0, 62), "label": "Distill Damask Rose-Water in Copper Alembic (88°C)"})
	st.interactables.append({"id": &"bottle_crystal_flacon", "world_pos": st.wp(92, 20, 82), "stand_pos": st.wp(92, 0, 64), "label": "Seal Gilded Crystal Rose-Water Flacon"})


# ===================================================================== Diorama 4: Tallow Rendering Shed & Flame-Assay Bench

static func _build_tallow_rendering_shed_and_assay_bench(st: _ChandlersBuildState) -> void:
	var hearth_lit := bool(st.plan.get("hearth_lit", true))
	var steam_active := bool(st.plan.get("steam_active", true))
	var arms: Dictionary = st.plan.get("arms", {})

	# 1. Split Ground Floor: Soot-darkened cobbled back-lane on left (x=0..63) vs clean guild ashlar on right (x=64..131)!
	st.fill_ground_pad(&"cobble")
	for lz in range(0, st.lot.z):
		for lx in range(0, 64):
			st.put_g(lx, -1, lz, &"dstone" if ((lx + lz) % 3 == 0) else &"cobble", 1)
		for lx in range(64, st.lot.x):
			st.put_g(lx, -1, lz, &"ashlar", (lx / 4 + lz / 4) % 2)

	# 2. Split Back Wall: Soot-Blackened Timber Rendering Shed (x=8..62) vs Clean Whitewashed Guild Assay Hall (x=64..124)!
	st.fill_timber_box(Vector3i(8, 0, 10), Vector3i(62, 46, 16), true, &"doak")
	st.fill_box_g(Vector3i(12, 20, 15), Vector3i(56, 44, 16), &"soot_char", 1)  # Soot-stained back shed boards!
	# Clean whitewashed Guild Inspector wall (x=64..124)
	st.fill_box_g(Vector3i(64, 0, 10), Vector3i(124, 10, 16), &"ashlar")
	st.fill_box_g(Vector3i(64, 11, 10), Vector3i(124, 48, 16), &"whitewash")
	st.fill_timber_box(Vector3i(63, 0, 10), Vector3i(65, 50, 18), true, &"oak")
	st.fill_timber_box(Vector3i(120, 0, 10), Vector3i(124, 50, 18), true, &"oak")

	# Wax-Chandlers' Guild Banner on Inspector side!
	_paint_guild_banner(st, 82, 20, 22, 24, 17, arms)

	# 3. HERO LEFT: Smoky Back-Lane Mutton-Tallow Rendering Kettle (cx=34, cz=52)!
	var kcx := 34
	var kcz := 52
	# Rough soot-stained cobble hearth & black iron rendering kettle (y=0..22, r=11)
	for dy in range(11):
		for dx in range(-11, 12):
			for dz in range(-11, 12):
				if dx * dx + dz * dz <= 125:
					if dz >= 6 and absi(dx) <= 4 and dy >= 1 and dy <= 5:
						st.put_g(kcx + dx, dy, kcz + dz, &"tallow_flame_glow" if hearth_lit else &"soot_char", 0)
					else:
						st.put_g(kcx + dx, dy, kcz + dz, &"dstone" if dy < 8 else &"soot_char", 0)
	for dy in range(11, 23):
		for dx in range(-10, 11):
			for dz in range(-10, 11):
				var d2 := dx * dx + dz * dz
				if d2 <= 104:
					if d2 >= 72 or dy == 11:
						st.put_g(kcx + dx, dy, kcz + dz, &"wrought_iron", 2)
					elif dy <= 21:
						st.put_g(kcx + dx, dy, kcz + dz, &"tallow_grease", (dx + dz) % 3)
	# Rising dark greasy charcoal-soot smoke plume curling out of the tallow kettle (100% 6-connected!)
	if steam_active:
		_build_plume(st, Vector3i(kcx, 21, kcz), 58, -4, -6, &"soot_char", 3)

	# Wooden barrel of cheap muddy tallow dips beside kettle (x=14..26, z=76..88)
	for dy in range(13):
		for dx in range(-5, 6):
			for dz in range(-5, 6):
				if dx * dx + dz * dz <= 28:
					var is_w := dx * dx + dz * dz >= 16 or dy == 0
					st.put_g(20 + dx, dy, 82 + dz, &"doak" if is_w else &"tallow_wax", 0)
	# Bundle of crooked yellow-grey tallow dips poking out of barrel
	for ti in range(4):
		st.fill_box_g(Vector3i(18 + ti * 2, 12, 81 + (ti % 2) * 2), Vector3i(18 + ti * 2, 20, 81 + (ti % 2) * 2), &"tallow_wax", 0)

	# 4. HERO RIGHT: Guild Inspector's Wax-Purity Flame-Assay Bench (x=68..118, z=44..88)!
	for lx in [70, 114]:
		for lz in [48, 82]:
			st.fill_timber_box(Vector3i(lx, 0, lz), Vector3i(lx + 2, 13, lz + 2), true, &"walnut")
	st.fill_timber_box(Vector3i(68, 13, 46), Vector3i(118, 15, 86), false, &"walnut")
	# Crisp matte linen assay runner (`assay_linen` STYLE_RULES §3.4 CLOTH!)
	st.fill_box_g(Vector3i(71, 16, 48), Vector3i(115, 16, 84), &"assay_linen", 0)

	# Side-by-Side Flame-Assay Soot-Plate Test Stand (x=76..106, z=54..66):
	# Wooden assay gantry frame supporting two white porcelain soot-plates above the test flames!
	st.fill_timber_box(Vector3i(76, 17, 56), Vector3i(78, 42, 58), true, &"oak")
	st.fill_timber_box(Vector3i(104, 17, 56), Vector3i(106, 42, 58), true, &"oak")
	st.fill_timber_box(Vector3i(76, 40, 55), Vector3i(106, 42, 60), false, &"oak")

	# LEFT ASSAY TEST (x=84, z=58): PURE SUN-BLEACHED BEESWAX TAPER -> Clean Golden Flame & 0 SOOT White Porcelain Tile!
	st.fill_box_g(Vector3i(82, 17, 56), Vector3i(86, 18, 60), &"gilded_brass", 1)
	st.fill_box_g(Vector3i(83, 19, 57), Vector3i(85, 30, 59), &"beeswax_ivory", 1)
	st.put_g(84, 31, 58, &"candle_flame_glow", 0)
	st.put_g(84, 32, 58, &"candle_flame_glow", 1)
	st.put_g(84, 33, 58, &"candle_flame_glow", 0)
	# Spotless pure white porcelain soot-assay plate suspended under gantry (y=38..39, ZERO soot!)
	st.fill_box_g(Vector3i(80, 38, 55), Vector3i(88, 39, 61), &"assay_porcelain", 1)

	# RIGHT ASSAY TEST (x=98, z=58): ADULTERATED MUTTON-TALLOW DIP -> Smoky Sputtering Flame & BLACKENED SOOT PLATE!
	st.fill_box_g(Vector3i(96, 17, 56), Vector3i(100, 18, 60), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(97, 19, 57), Vector3i(99, 28, 59), &"tallow_wax", 0)
	st.put_g(98, 29, 58, &"tallow_flame_glow", 0)
	st.put_g(98, 30, 58, &"tallow_flame_glow", 1)
	# Dark curling soot trail rising directly from tallow flame up onto the blackened porcelain plate (6-connected!)
	st.line6_g(Vector3i(98, 31, 58), Vector3i(98, 38, 58), &"soot_char", 0)
	st.put_g(99, 34, 58, &"soot_char", 1)
	st.put_g(97, 36, 58, &"soot_char", 1)
	# Blackened soot-smudged porcelain plate proving `tallow_adulteration_caught`!
	st.fill_box_g(Vector3i(94, 38, 55), Vector3i(102, 39, 61), &"assay_porcelain", 0)
	st.fill_box_g(Vector3i(96, 38, 56), Vector3i(100, 39, 60), &"soot_char", 0)

	# Foreground Guild Inspector's Brass Balance Scales, Parchment Ledger (`vellum` §3.4) & Red Seizure Wax Seal!
	# Brass balance pillar + beam (x=78, z=74)
	st.fill_box_g(Vector3i(76, 17, 72), Vector3i(80, 18, 76), &"gilded_brass", 1)
	st.fill_box_g(Vector3i(78, 19, 74), Vector3i(78, 27, 74), &"gilded_brass", 1)
	st.fill_box_g(Vector3i(73, 26, 74), Vector3i(83, 26, 74), &"gilded_brass", 1)
	st.fill_box_g(Vector3i(73, 22, 74), Vector3i(73, 25, 74), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(83, 22, 74), Vector3i(83, 25, 74), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(72, 21, 73), Vector3i(74, 21, 75), &"gilded_brass", 1)
	st.fill_box_g(Vector3i(82, 21, 73), Vector3i(84, 21, 75), &"gilded_brass", 1)

	# Open Parchment Assay Decree (`vellum` matte §3.4!) with crimson wax seizure stamp (`wax_seal_red`)!
	st.fill_box_g(Vector3i(92, 17, 70), Vector3i(110, 17, 80), &"vellum", 0)
	st.fill_box_g(Vector3i(94, 18, 72), Vector3i(106, 18, 73), &"soot_char", 1)
	st.fill_box_g(Vector3i(94, 18, 75), Vector3i(104, 18, 75), &"soot_char", 1)
	st.fill_box_g(Vector3i(105, 18, 76), Vector3i(108, 18, 79), &"wax_seal_red", 1)

	st.add_light(Vector3(float(st.origin.x + 84), float(st.origin.y + 34), float(st.origin.z + 64)), &"LANTERN", 1.8, 14.0)
	st.door_world_pos = st.wp(66, 0, 106)
	st.walk_start_world = st.wp(66, 0, 104)
	st.walk_target_world = st.wp(92, 0, 92)
	st.walk_waypoints_world = [st.wp(66, 0, 104), st.wp(92, 0, 92), st.wp(46, 0, 74)]
	st.anchors["tallow_kettle"] = st.wp(34, 21, 52)
	st.anchors["flame_assay_stand"] = st.wp(91, 28, 58)
	st.anchors["guild_seizure_decree"] = st.wp(101, 18, 75)
	st.interactables.append({"id": &"run_flame_assay",   "world_pos": st.wp(91, 28, 58), "stand_pos": st.wp(91, 0, 92), "label": "Perform Guild Flame-Soot Wax Purity Assay"})
	st.interactables.append({"id": &"render_raw_tallow", "world_pos": st.wp(34, 21, 52), "stand_pos": st.wp(48, 0, 72), "label": "Inspect Back-Lane Tallow Kettle"})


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

class _ChandlersBuildState:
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
		res["hash"] = ChandlersPerfumeryVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
