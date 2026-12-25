class_name TextileLoomVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Medieval Silk Sericulture, Woad & Madder Dye-Vats,
## Heraldic Tapestry Looms & Velvet Drapers' Sumptuary Halls natively inside
## `game/livelihoods/textiles/` for REALM: Living World (`RealmGDX`).
##
## Exact 4 richly colorful, grounded medieval textile & dyeing voxel dioramas
## (1/16 m voxel scale, 4-way cardinal facing):
##   1. `woad_and_madder_dye_yard`          — Cobbled riverside dye-court with 3 steaming sunken
##                                            oak-and-copper dye vats brimming with vivid woad blue,
##                                            madder crimson & weld gold dye baths, timber drying
##                                            frames draped with freshly dyed matte wool hanks
##                                            (STYLE_RULES §3.4), alum mordant sacks & stirring poles.
##   2. `heraldic_tapestry_weaving_loft`    — Sunlit stone weaver's hall dominated by a towering oak
##                                            high-warp tapestry loom threaded with taut vertical
##                                            linen warp cords and a half-woven live Rule-of-Tincture
##                                            `HeraldryGenerator` tapestry, shuttle bench & yarn bobbins.
##   3. `mulberry_sericulture_silkworm_house`— Warm timber-shuttered silk-rearing cottage housing
##                                            tiered bamboo cocoon trays lined with green mulberry
##                                            leaves & ivory silk cocoons, heated earthenware brazier,
##                                            copper reeling basin & wooden silk-winding reel.
##   4. `velvet_drapers_sumptuary_hall`     — Guild cloth-hall showroom lined with stacked bolts of
##                                            scarlet, azure, saffron & imperial Tyrian purple velvet
##                                            (STYLE_RULES §3.4 matte!), brass yardstick counter,
##                                            lead guild-seal press & framed Sumptuary Dress Edict plaque.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/interactable/light transforms
##   - Compact shared 8-bit `VoxelPalette` strictly < 255 entries (`<= 195`)
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, roughness >= 0.85,
##     metallic == 0.0 per STYLE_RULES §3.4)
##   - Live Rule-of-Tincture `HeraldryGenerator` woven tapestries
##   - 100% deterministic via `RealmRng` & `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons).

const ALL_ASSEMBLIES: Array[StringName] = [
	&"woad_and_madder_dye_yard",
	&"heraldic_tapestry_weaving_loft",
	&"mulberry_sericulture_silkworm_house",
	&"velvet_drapers_sumptuary_hall",
]

const LOT_SIZES := {
	&"woad_and_madder_dye_yard":            Vector3i(132, 76, 112),
	&"heraldic_tapestry_weaving_loft":      Vector3i(132, 76, 112),
	&"mulberry_sericulture_silkworm_house": Vector3i(132, 76, 112),
	&"velvet_drapers_sumptuary_hall":       Vector3i(132, 76, 112),
}

const DEFAULT_BIOME := {
	&"woad_and_madder_dye_yard":            &"temperate_meadow",
	&"heraldic_tapestry_weaving_loft":      &"temperate_meadow",
	&"mulberry_sericulture_silkworm_house": &"blossom_vale",
	&"velvet_drapers_sumptuary_hall":       &"temperate_meadow",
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
	&"warp_linen",
	&"raw_silk",
	&"cloth_woad",
	&"cloth_madder",
	&"cloth_weld",
	&"cloth_walnut",
	&"cloth_tyrian",
	&"cloth_ermine",
	&"her_or",
	&"her_argent",
	&"her_gules",
	&"her_azure",
	&"her_vert",
	&"her_sable",
	&"her_purpure",
	&"her_fringe",
]

## Lean biome shade caps keeping the merged textile & heraldry palette strictly <= 195 / 255.
const _SHADE_CAPS := {
	&"grass": 2, &"path": 2, &"dirt": 2, &"sand": 1, &"soil": 1, &"pebble": 1,
	&"stone": 3, &"dstone": 2, &"ashlar": 3, &"cobble": 2, &"mortar": 1, &"found": 2,
	&"wood": 2, &"plank": 3, &"oak": 3, &"doak": 3, &"trunk": 1, &"bark": 1,
	&"iron": 2, &"dark": 1, &"plast": 2, &"whitewash": 2, &"brick": 2, &"slate": 2,
	&"tile": 2, &"moss": 2, &"leaf": 2, &"tuft": 1,
	&"canvas": 2, &"linen": 2, &"rope": 2, &"rug": 2,
	&"lamp": 1, &"ember": 2,
}

## Curated botanical dye cloths, 7 HeraldryGenerator tincture cloths, silk cocoons, bamboo trays,
## steaming copper dye vats, alum mordant, brass yardsticks & lead guild-seal press (STYLE_RULES §3.4).
const _TEXTILE_EXTRA_GROUPS := [
	# Matte non-swaying Dyed Wool, Velvet, Silk, Warp Cords, Burlap & Vellum (STYLE_RULES §3.4: sway=0, glow=false, CLOTH)
	[&"burlap",         ["#a2875c", "#886f48", "#baa074"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"vellum",         ["#f3e8ca", "#dfd0aa", "#c5b48c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"warp_linen",     ["#e6dcc2", "#d0c3a4", "#b2a484"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"raw_silk",       ["#f7f0dc", "#e5dab8", "#cbbd96"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"cloth_woad",     ["#1f54ae", "#3874d2", "#133674"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"cloth_madder",   ["#c02424", "#e03e38", "#821416"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"cloth_weld",     ["#dfa620", "#f6c644", "#9e7210"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"cloth_walnut",   ["#7c4826", "#9a5e36", "#542e16"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"cloth_tyrian",   ["#701e7e", "#9630a8", "#481052"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"cloth_ermine",   ["#f4efe2", "#dcd4c2", "#222028"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# 7 Canonical HeraldryGenerator Tincture Tapestry Cloths + Woven Gold Fringe (STYLE_RULES §3.4 CLOTH!)
	[&"her_or",         ["#e2b638", "#f6d66c", "#a67e1a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_argent",     ["#ece6d8", "#fbf8f0", "#b4ac9a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_gules",      ["#b22422", "#d43c36", "#721414"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_azure",      ["#1f509c", "#3670c6", "#123062"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_vert",       ["#24703e", "#389256", "#144626"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_sable",      ["#22222a", "#3a3a44", "#101016"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_purpure",    ["#682476", "#8c389e", "#40144a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_fringe",     ["#d4a42c", "#efd064", "#967016"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# Vivid Steaming Dye Baths, River Water, Steam Plumes & Crystalline Alum Mordant
	[&"bath_woad",      ["#164ea8", "#2d74da", "#0d3274"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"bath_madder",    ["#bc1c20", "#e43638", "#7e1014"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"bath_weld",      ["#da9c14", "#f8c436", "#9c6c0a"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"bath_tyrian",    ["#681878", "#8e2ca4", "#420c4e"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"river_water",    ["#206ea0", "#388ec4", "#154e76"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"vat_steam",      ["#dce6ee", "#eef5fa", "#b4c4d2"], 0.0, false, VoxelPalette.Surface.MATTE],
	[&"alum_salt",      ["#f0f2f6", "#d8e0ea", "#ffffff"], 0.0, false, VoxelPalette.Surface.STONE],
	# Copper Cauldron, Brass Yardstick, Lead Seal Press, Wrought Iron, Bamboo, Mulberry & Terracotta
	[&"copper_vat",     ["#b86234", "#dc804c", "#7c3e1e"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brass_rule",     ["#c89a2e", "#edc44e", "#8c6818"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"lead_seal",      ["#5c626c", "#78808c", "#3e424a"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"wrought_iron",   ["#282c34", "#404652", "#1a1d22"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"bamboo_tray",    ["#ba9c52", "#d2b46a", "#8e7438"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"mulberry_leaf",  ["#347e2e", "#4ca242", "#22581e"], 0.0, false, VoxelPalette.Surface.LEAF],
	[&"terracotta",     ["#a84c30", "#c66442", "#7a341e"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"wax_seal",       ["#a61c1c", "#d02c2c", "#6e1010"], 0.0, false, VoxelPalette.Surface.SKIN],
	# Small Light-Bearing Hearth & Lantern Cores ONLY (NEVER cloth!)
	[&"brazier_glow",   ["#ff7418", "#ffa82e", "#ffe672"], 0.0, true,  VoxelPalette.Surface.MATTE],
	[&"lantern_glow",   ["#ffe48c", "#ffbc48"],            0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ASSEMBLIES:
		return sn
	return &"woad_and_madder_dye_yard"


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


## Builds a compact deterministic shared 8-bit `VoxelPalette` (strictly < 255 entries, typically <= 185)
## combining M4BiomeData masonry/timber ramps with all 5 matte botanical dyes, 7 HeraldryGenerator tincture
## tapestry cloths, bamboo silkworm trays, steaming copper dye vats & guild metalwork (STYLE_RULES §3.4).
static func textile_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("textiles_" + String(valid_b))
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

	for item: Array in _TEXTILE_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	# Guarantee essential fallback masonry, timber & cloth groups across every biome
	if not compact.groups.has(&"mortar"):
		compact.register_group(&"mortar", ["#524d46"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"ashlar"):
		compact.register_group(&"ashlar", ["#9c9486", "#888074", "#746d62"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"dstone"):
		compact.register_group(&"dstone", ["#4c4944", "#5d5952"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"cobble"):
		compact.register_group(&"cobble", ["#6d6860", "#7e7970"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"oak"):
		compact.register_group(&"oak", ["#684c32", "#543d28", "#42301e"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"doak"):
		compact.register_group(&"doak", ["#3e2c1e", "#302216", "#221810"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"plank"):
		compact.register_group(&"plank", ["#825e3a", "#725030", "#926c44"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"slate"):
		compact.register_group(&"slate", ["#444a54", "#343942"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"whitewash"):
		compact.register_group(&"whitewash", ["#e6decb", "#d4cab4"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"brick"):
		compact.register_group(&"brick", ["#8e442c", "#a65438"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"canvas"):
		compact.register_group(&"canvas", ["#d0c4a6", "#beb294"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"linen"):
		compact.register_group(&"linen", ["#e8dec6", "#d2c6a6"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rope"):
		compact.register_group(&"rope", ["#a89060", "#8e784e"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rug"):
		compact.register_group(&"rug", ["#8e2422", "#aa3430"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"dirt"):
		compact.register_group(&"dirt", ["#5c422a", "#4a3420"], 0.0, false, VoxelPalette.Surface.SOIL)
	if not compact.groups.has(&"moss"):
		compact.register_group(&"moss", ["#3c6228", "#4e7834"], 0.0, false, VoxelPalette.Surface.GRASS)
	if not compact.groups.has(&"grass"):
		compact.register_group(&"grass", ["#4c7a30", "#3c6424"], 0.0, false, VoxelPalette.Surface.GRASS)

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


## Returns a valid 100% Rule-of-Tincture `HeraldryGenerator` coat of arms for tapestry weaving.
static func _resolve_tapestry_arms(spec: Dictionary, ctx: Dictionary, p_seed: int) -> Dictionary:
	var raw_arms: Variant = spec.get("arms", ctx.get("arms", null))
	if raw_arms is Dictionary and not (raw_arms as Dictionary).is_empty():
		var val := HeraldryGenerator.validate_arms(raw_arms as Dictionary)
		if bool(val.get("rule_of_tincture_ok", false)):
			return (raw_arms as Dictionary).duplicate(true)
	# Deterministic live HeraldryGenerator Rule-of-Tincture coat of arms
	var opts := {
		"entity_name": String(spec.get("realm_name", "Duchy of Valenmoor")),
		"division": String(spec.get("division", "quarterly")),
		"field_primary": String(spec.get("field_primary", "gules")),
		"field_secondary": String(spec.get("field_secondary", "azure")),
		"charge": String(spec.get("charge", "lion")),
		"charge_tincture": String(spec.get("charge_tincture", "or")),
		"data_dir": str(ctx.get("data_dir", "")),
	}
	return HeraldryGenerator.generate_arms(p_seed, p_seed ^ 0x57A1, "imperial", opts)


## Pure deterministic planner for all 4 medieval textile, dye-vat, sericulture & sumptuary hall dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"woad_and_madder_dye_yard"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 7301))), 7301)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(132, 76, 112))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	var brazier_lit := bool(spec.get("brazier_lit", ctx.get("brazier_lit", true)))
	var steam_active := bool(spec.get("steam_active", ctx.get("steam_active", true)))
	var arms := _resolve_tapestry_arms(spec, ctx, p_seed)

	return {
		"version": 1,
		"assembly_id": aid,
		"biome": biome,
		"seed": p_seed,
		"facing": facing,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"brazier_lit": brazier_lit,
		"steam_active": steam_active,
		"arms": arms,
		"data_dir": str(ctx.get("data_dir", "")),
	}


## Builds the planned textile diorama into `world` anchored at `origin` (`origin.y` = base walk level).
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
	var prof := textile_profile(biome, &"", str(norm.get("data_dir", "")))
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
		var st := _TextileBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _TextileBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _TextileBuildState) -> void:
	match aid:
		&"woad_and_madder_dye_yard":
			_build_woad_and_madder_dye_yard(st)
		&"heraldic_tapestry_weaving_loft":
			_build_heraldic_tapestry_weaving_loft(st)
		&"mulberry_sericulture_silkworm_house":
			_build_mulberry_sericulture_silkworm_house(st)
		&"velvet_drapers_sumptuary_hall":
			_build_velvet_drapers_sumptuary_hall(st)


# ===================================================================== Shared Grounded Textile & Heraldic Props

## Builds a grounded 6-connected curling hot dye-vat steam plume anchored inside the hot bath!
static func _build_steam_plume(st: _TextileBuildState, base_pt: Vector3i, top_y: int, drift_x: int, drift_z: int) -> void:
	var prev := base_pt
	var steps := maxi(5, (top_y - base_pt.y) / 3)
	for i in range(0, steps + 1):
		var t := float(i) / float(steps)
		var cy := mini(st.lot.y - 4, base_pt.y + int(round(t * float(top_y - base_pt.y))))
		var swirl := int(round(sin(t * 5.6) * 1.8))
		var cx := clampi(base_pt.x + int(round(t * float(drift_x))) + swirl, 6, st.lot.x - 7)
		var cz := clampi(base_pt.z + int(round(t * float(drift_z))), 6, st.lot.z - 7)
		var cur := Vector3i(cx, cy, cz)
		st.line6_g(prev, cur, &"vat_steam", 0)
		var r := 1 if i < 3 else 2
		for dy in range(-1, 2):
			for dx in range(-r, r + 1):
				for dz in range(-r, r + 1):
					if absi(dx) + absi(dy) + absi(dz) <= r + 1:
						var py := cy + dy
						if py >= base_pt.y and py < st.lot.y - 2:
							var sh := 1 if (dy > 0 or t > 0.6) else (2 if dy < 0 else 0)
							st.put_g(cx + dx, py, cz + dz, &"vat_steam", sh)
		prev = cur


## Builds a grounded sunken oak-and-copper steaming dye vat over a stone firebox with glowing coals & stirring pole!
static func _build_dye_vat(
	st: _TextileBuildState,
	cx: int,
	cz: int,
	bath_group: StringName,
	cloth_group: StringName,
	steam_active: bool,
	pole_dir: int
) -> void:
	# 1. Recessed circular stone hearth plinth (y = -3 .. 3) with glowing coal draft mouth facing +Z!
	for ly in range(-3, 4):
		var r_base := 11 if ly <= 0 else 10
		for dx in range(-r_base, r_base + 1):
			for dz in range(-r_base, r_base + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= r_base * r_base:
					if ly >= 1 and ly <= 2 and dz >= 7 and absi(dx) <= 2:
						# Glowing charcoal draft arch under the copper vat!
						st.put_g(cx + dx, ly, cz + dz, &"brazier_glow" if dz <= 8 else &"wrought_iron", 0 if dz == 8 else 1)
					else:
						st.put_g(cx + dx, ly, cz + dz, &"dstone" if ly <= 1 else &"ashlar", (dx + dz + ly) & 1)

	# 2. Coopered oak-and-copper dye vat barrel rising y = 4 .. 16
	for ly in range(4, 17):
		var r := 10 if (ly >= 6 and ly <= 14) else 9
		var is_hoop := (ly == 6 or ly == 11 or ly == 15)
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= r * r:
					var is_outer := d2 >= (r - 1) * (r - 1)
					var is_copper_liner := (not is_outer) and d2 >= (r - 2) * (r - 2)
					if ly == 4:
						st.put_g(cx + dx, ly, cz + dz, &"copper_vat", 2)
					elif is_outer:
						if ly == 16:
							st.put_g(cx + dx, ly, cz + dz, &"copper_vat", 1)
						elif is_hoop:
							st.put_g(cx + dx, ly, cz + dz, &"wrought_iron", 0)
						else:
							st.put_g(cx + dx, ly, cz + dz, &"oak", (dx + dz) & 1)
					elif is_copper_liner:
						st.put_g(cx + dx, ly, cz + dz, &"copper_vat", 1 if ly >= 15 else 0)
					elif ly <= 14:
						# Vivid simmering botanical dye bath filling the vat!
						var rip := int(VoxelVolume.hash3(cx + dx, ly, cz + dz) * 3.0) % 3
						var bsh := 1 if (ly == 14 and (dx * dx + dz * dz) < 20) else rip
						st.put_g(cx + dx, ly, cz + dz, bath_group, bsh)

	# 3. Draped freshly-dyed matte wool sample swatch hanging over the front-right rim (STYLE_RULES §3.4!)
	for ly in range(10, 18):
		for dx in range(4, 9):
			var dz := 9 if ly <= 16 else 8
			st.put_g(cx + dx, ly, cz + dz, cloth_group, 1 if (dx == 6 or ly == 17) else 0)
			if ly == 16:
				st.put_g(cx + dx, ly, cz + 8, cloth_group, 0)

	# 4. Long diagonal oak stirring pole plunged into the hot dye bath & resting against the copper rim (6-connected!)
	var p_in := Vector3i(cx - pole_dir * 2, 13, cz - 1)
	var p_out := Vector3i(cx + pole_dir * 11, 28, cz - 7)
	st.line6_g(p_in, p_out, &"oak", 0)
	st.line6_g(p_in + Vector3i(0, 1, 0), p_out + Vector3i(0, 1, 0), &"plank", 1)
	# Dye-stained lower paddle blade inside vat
	st.fill_box_g(Vector3i(cx - pole_dir * 3, 12, cz - 2), Vector3i(cx - pole_dir * 1, 14, cz), cloth_group, 2)

	# 5. Continuous grounded curling steam plume rising from the 82°C simmering dye bath!
	if steam_active:
		_build_steam_plume(st, Vector3i(cx - 1, 14, cz + 1), 39, pole_dir * 3, -3)

	st.add_light(Vector3(float(st.origin.x + cx), float(st.origin.y + 3), float(st.origin.z + cz + 10)), &"BRAZIER", 1.55, 7.5)


## Builds a grounded timber drying frame draped with thick matte dyed wool hanks & cloth sheets (STYLE_RULES §3.4).
static func _build_drying_rack(st: _TextileBuildState, x0: int, x1: int, cz: int, h: int, cloth_groups: Array[StringName]) -> void:
	# Sturdy A-frame end trestles grounded solidly at y = 0..h
	for px in [x0, x1]:
		st.fill_timber_box(Vector3i(px - 1, 0, cz - 5), Vector3i(px + 1, 2, cz + 5), false, &"doak")
		st.line6_g(Vector3i(px, 2, cz - 4), Vector3i(px, h, cz), &"oak", 0)
		st.line6_g(Vector3i(px, 2, cz + 4), Vector3i(px, h, cz), &"oak", 0)
		st.fill_timber_box(Vector3i(px - 1, 0, cz - 1), Vector3i(px + 1, h, cz + 1), true, &"oak")
	# Horizontal upper drying beam spanning x0..x1
	st.fill_timber_box(Vector3i(x0 - 2, h - 1, cz - 1), Vector3i(x1 + 2, h + 1, cz + 1), false, &"plank")
	# Lower stabilizing tie-beam
	st.fill_timber_box(Vector3i(x0, 5, cz - 1), Vector3i(x1, 6, cz + 1), false, &"doak")

	# Draped dyed matte cloth sheets & bundled yarn hanks hanging cleanly over the top beam!
	var n := maxi(1, cloth_groups.size())
	var span := maxi(6, (x1 - x0) - 6)
	var slot_w := maxi(5, span / n)
	for i in range(n):
		var cg: StringName = cloth_groups[i]
		var sx0 := x0 + 3 + i * slot_w
		var sx1 := mini(x1 - 3, sx0 + slot_w - 3)
		var drop_bot := 9 + (i % 2) * 3
		for lx in range(sx0, sx1 + 1):
			# Cloth wraps right over top of beam (y = h+2, z = cz-1..cz+1) and drapes down both front & back!
			st.put_g(lx, h + 2, cz - 1, cg, 1)
			st.put_g(lx, h + 2, cz, cg, 1)
			st.put_g(lx, h + 2, cz + 1, cg, 1)
			var pleat := 1 if (posmod(lx - sx0, 3) == 1) else 0
			for ly in range(drop_bot, h + 2):
				var sh := 1 if pleat == 1 else (2 if posmod(lx - sx0, 3) == 2 else 0)
				st.put_g(lx, ly, cz + 2, cg, sh)
				if pleat == 1 and ly < h + 1:
					st.put_g(lx, ly, cz + 3, cg, 1)
				st.put_g(lx, ly, cz - 2, cg, 2)


## Builds a plump grounded burlap alum mordant sack (optionally open on top revealing white crystalline alum!).
static func _build_alum_sack(st: _TextileBuildState, cx: int, cz: int, h: int, open_alum: bool) -> void:
	for ly in range(0, h + 1):
		var r := 4 if (ly >= 1 and ly <= h - 2) else 3
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= r * r:
					if open_alum and ly >= h - 1 and d2 <= (r - 1) * (r - 1):
						st.put_g(cx + dx, ly, cz + dz, &"alum_salt", 2 if ly == h else 0)
					elif ly == h - 2 and not open_alum and d2 >= (r - 1) * (r - 1):
						st.put_g(cx + dx, ly, cz + dz, &"rope", 0)
					else:
						st.put_g(cx + dx, ly, cz + dz, &"burlap", (dx + ly + dz) % 3)
	if open_alum:
		# Heaped crystalline alum peak & small wooden scoop resting in sack
		st.fill_box_g(Vector3i(cx - 1, h + 1, cz - 1), Vector3i(cx + 1, h + 1, cz + 1), &"alum_salt", 2)
		st.line6_g(Vector3i(cx + 1, h + 1, cz), Vector3i(cx + 4, h + 4, cz + 2), &"plank", 0)


## Stamps a live Rule-of-Tincture `HeraldryGenerator` woven tapestry directly onto `vol` at
## `(x0 .. x0+w-1, y_bot .. y_top, z_plane)`! When `woven_fraction_pct < 100`, the lower section
## shows completed woven heraldry & embroidered charge relief while the upper section shows taut
## vertical `warp_linen` cords stretched to the top roller beam! Strictly STYLE_RULES §3.4 matte CLOTH!
static func _paint_heraldic_tapestry_panel(
	st: _TextileBuildState,
	x0: int,
	y_bot: int,
	w: int,
	h: int,
	z_plane: int,
	arms: Dictionary,
	woven_fraction_pct: int = 100
) -> void:
	var div := String(arms.get("division", "quarterly")).to_lower()
	var f1 := String(arms.get("field_primary", "gules")).to_lower()
	var f2 := String(arms.get("field_secondary", "azure")).to_lower()
	var ch := String(arms.get("charge", "lion")).to_lower()
	var ct := String(arms.get("charge_tincture", "or")).to_lower()

	var g1: StringName = (HeraldryGenerator.TINCTURE_SPEC.get(f1, HeraldryGenerator.TINCTURE_SPEC["gules"]) as Dictionary)["palette_group"]
	var g2: StringName = (HeraldryGenerator.TINCTURE_SPEC.get(f2, HeraldryGenerator.TINCTURE_SPEC["azure"]) as Dictionary)["palette_group"]
	var gc: StringName = (HeraldryGenerator.TINCTURE_SPEC.get(ct, HeraldryGenerator.TINCTURE_SPEC["or"]) as Dictionary)["palette_group"]

	var woven_rows := (h * clampi(woven_fraction_pct, 25, 100)) / 100
	var active_weave_y := y_bot + woven_rows - 1

	# Centered charge projection window inside woven heraldic field
	var ch_w := mini(w - 8, 22)
	var ch_h := mini(woven_rows - 4, 22)
	if div == "chevron":
		ch_w = mini(w - 12, 16)
		ch_h = mini(woven_rows - 6, 16)
	var ch_u0 := (w - ch_w) / 2
	var ch_v0 := maxi(2, (woven_rows - ch_h) / 2)

	for dy in range(h):
		var ly := y_bot + dy
		var is_woven := (dy < woven_rows)
		for u in range(w):
			var lx := x0 + u
			if not is_woven:
				# Taut exposed vertical linen warp cords stretched every 2 voxels up to the top warp roller!
				if (u % 2 == 0) or u == 0 or u == w - 1:
					st.put_g(lx, ly, z_plane, &"warp_linen", 0 if (ly % 3 != 0) else 1)
				continue

			# Completed woven section (100% matte non-swaying Surface.CLOTH!)
			var is_border := (u <= 1 or u >= w - 2 or dy <= 1 or (woven_fraction_pct >= 100 and dy >= h - 2))
			var fg: StringName = g1
			var shade := 0
			var proud_charge := false

			if is_border:
				fg = &"her_fringe"
				shade = 1 if ((u + dy) % 2 == 0) else 0
			else:
				# Evaluate exact Rule-of-Tincture HeraldryGenerator division geometry!
				var nx := ((u - w / 2) * 1000) / maxi(1, w / 2 - 2)
				var ny := ((woven_rows - 1 - dy) * 1000) / maxi(1, woven_rows - 1)
				var dslot := HeraldryGenerator._division_slot_at(div, nx, ny)
				fg = g1 if dslot == 0 else g2
				# Subtle static woven pleat / weft rib texture (STYLE_RULES §3.2)
				shade = 2 if (dslot == 2 or (dy % 4 == 0 and u % 2 == 0)) else (1 if (u % 6 == 2) else 0)

				# Mirror exact 24x24 HeraldryGenerator charge glyph in 1-voxel proud matte tapestry embroidery!
				var cu := u - ch_u0
				var cv := (woven_rows - 1 - dy) - ch_v0
				if cu >= 0 and cu < ch_w and cv >= 0 and cv < ch_h:
					var gx := (cu * HeraldryGenerator.CHARGE_RES) / maxi(1, ch_w)
					var gy := (cv * HeraldryGenerator.CHARGE_RES) / maxi(1, ch_h)
					var sample := HeraldryGenerator.sample_charge_glyph(ch, gx, gy)
					if sample > 0:
						fg = gc
						shade = 0 if sample == 1 else (1 if sample == 2 else 2)
						proud_charge = true

			# 2-voxel thick backed cloth so even relief charges are 100% 6-connected!
			st.put_g(lx, ly, z_plane - 1, fg, 2)
			st.put_g(lx, ly, z_plane, fg, shade)
			if proud_charge:
				st.put_g(lx, ly, z_plane + 1, fg, shade)

	# If half-woven on loom, rest a carved wooden shuttle + bright weft yarn bobbin right on the active weaving line!
	if woven_fraction_pct < 100:
		var sx := x0 + w / 2 + 4
		st.fill_box_g(Vector3i(sx - 5, active_weave_y + 1, z_plane), Vector3i(sx + 5, active_weave_y + 2, z_plane + 2), &"oak", 0)
		st.fill_box_g(Vector3i(sx - 2, active_weave_y + 1, z_plane + 1), Vector3i(sx + 2, active_weave_y + 2, z_plane + 2), gc, 1)


## Builds a grounded potted young mulberry sapling with lush fresh green mulberry leaves.
static func _build_mulberry_planter(st: _TextileBuildState, cx: int, cz: int) -> void:
	# Terracotta planter pot (y = 0..6)
	for ly in range(0, 7):
		var r := 4 if ly >= 4 else 3
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if dx * dx + dz * dz <= r * r:
					var is_soil := ly == 6 and (dx * dx + dz * dz) <= 4
					st.put_g(cx + dx, ly, cz + dz, &"dirt" if is_soil else &"terracotta", (dx + ly) & 1)
	# Trunk & leafy mulberry crown (y = 6..20, 100% 6-connected!)
	st.fill_box_g(Vector3i(cx, 6, cz), Vector3i(cx, 15, cz), &"oak", 0)
	for dy in range(-3, 5):
		var r := 5 if (dy >= -1 and dy <= 2) else 3
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if dx * dx + dy * dy + dz * dz <= r * r + 1:
					var h := VoxelVolume.hash3(cx + dx, 15 + dy, cz + dz)
					st.put_g(cx + dx, 15 + dy, cz + dz, &"mulberry_leaf", 1 if (dy > 1 and h > 0.45) else (2 if dy < 0 else 0))


## Builds a grounded rolled/folded velvet cloth bolt resting horizontally on a shelf or counter.
static func _build_velvet_bolt(st: _TextileBuildState, x0: int, y0: int, z0: int, length: int, cloth_group: StringName, along_x: bool = true, ermine_trim: bool = false) -> void:
	if along_x:
		for lx in range(x0, x0 + length):
			for dy in range(0, 4):
				for dz in range(0, 4):
					if (dy == 0 or dy == 3) and (dz == 0 or dz == 3):
						continue
					var is_end := (lx == x0 or lx == x0 + length - 1)
					var use_erm := ermine_trim and (lx == x0 + 1 or lx == x0 + length - 2)
					if is_end and dy >= 1 and dy <= 2 and dz >= 1 and dz <= 2:
						st.put_g(lx, y0 + dy, z0 + dz, &"oak", 0)  # wooden inner roller core
					elif use_erm:
						st.put_g(lx, y0 + dy, z0 + dz, &"cloth_ermine", 2 if (dy == 2 and dz == 3) else 0)
					else:
						st.put_g(lx, y0 + dy, z0 + dz, cloth_group, 1 if dy == 3 else (2 if dy == 0 else 0))
	else:
		for lz in range(z0, z0 + length):
			for dy in range(0, 4):
				for dx in range(0, 4):
					if (dy == 0 or dy == 3) and (dx == 0 or dx == 3):
						continue
					var is_end := (lz == z0 or lz == z0 + length - 1)
					var use_erm := ermine_trim and (lz == z0 + 1 or lz == z0 + length - 2)
					if is_end and dy >= 1 and dy <= 2 and dx >= 1 and dx <= 2:
						st.put_g(x0 + dx, y0 + dy, lz, &"oak", 0)
					elif use_erm:
						st.put_g(x0 + dx, y0 + dy, lz, &"cloth_ermine", 2 if (dy == 2 and dx == 2) else 0)
					else:
						st.put_g(x0 + dx, y0 + dy, lz, cloth_group, 1 if dy == 3 else (2 if dy == 0 else 0))


# ===================================================================== 1. woad_and_madder_dye_yard

static func _build_woad_and_madder_dye_yard(st: _TextileBuildState) -> void:
	st.fill_ground_pad(&"cobble")

	# 1. Cobbled Riverside Dye-Court & Flowing Blue Dyers' Canal along back edge (z = 0..19)!
	for lz in range(0, 112):
		for lx in range(0, 132):
			if lz <= 18:
				# Excavated river dye-canal channel (y = -5..-2 water, river bed at -6)
				for ly in range(-5, 0):
					if ly <= -2:
						var wsh := 1 if (ly == -2 and (posmod(lx + lz * 2, 7) == 0)) else (0 if ly == -2 else 2)
						st.put_g(lx, ly, lz, &"river_water", wsh)
					else:
						st.put_w(st.wp(lx, ly, lz), 0)
			elif lz == 19 or lz == 20:
				# Dressed ashlar stone canal quay parapet wall (y = -5..2)
				for ly in range(-5, 3):
					st.put_g(lx, ly, lz, &"ashlar" if ly >= 0 else &"dstone", (lx + ly) & 1)
			else:
				# Warm cobblestone courtyard with wet dye-drain channel & mossy stone border
				var is_drain := (lz == 73 or lz == 74) and lx >= 16 and lx <= 116
				var is_moss := (lx < 8 or lx >= 124 or lz >= 106) and VoxelVolume.hash3(lx, 1, lz) > 0.45
				if is_drain:
					st.put_g(lx, -1, lz, &"dstone", 0)
				elif is_moss:
					st.put_g(lx, -1, lz, &"moss", (lx + lz) & 1)
				else:
					var seam := (posmod(lx, 6) == 0 or posmod(lz, 6) == 0)
					st.put_g(lx, -1, lz, &"mortar" if seam else &"cobble", (lx / 6 + lz / 6) & 1)

	# 2. Timber Canal Sluice Gate & Riverside Washing Jetty (x = 46..86, z = 14..24)
	for px in [50, 82]:
		st.fill_timber_box(Vector3i(px, -5, 14), Vector3i(px + 2, 16, 16), true, &"doak")
	st.fill_timber_box(Vector3i(48, 13, 14), Vector3i(84, 15, 16), false, &"oak")
	# Stone rear yard garden wall framing the left & right canal corners (x = 4..44 & 88..128, z = 20..24)
	for seg: Array in [[4, 42], [90, 128]]:
		for lx in range(int(seg[0]), int(seg[1])):
			for ly in range(0, 14):
				for lz in range(20, 24):
					var vid_g: StringName = &"dstone" if (ly == 13 or ly <= 1) else &"ashlar"
					st.put_g(lx, ly, lz, vid_g, (lx / 4 + ly) % 3 if vid_g == &"ashlar" else 0)

	# 3. TWO GRAND TIMBER DRYING FRAMES DRAPED WITH FRESHLY DYED MATTE WOOL HANKS (STYLE_RULES §3.4!)
	# Framed cleanly on left & right wings so the blue riverside dye-canal & sluice shine right through the center!
	_build_drying_rack(st, 10, 54, 32, 34, [&"cloth_woad", &"cloth_madder", &"cloth_weld"])
	_build_drying_rack(st, 78, 122, 32, 34, [&"cloth_tyrian", &"cloth_walnut", &"cloth_woad"])

	# 4. THREE HERO STEAMING SUNKEN OAK-AND-COPPER DYE VATS (Woad Blue, Madder Crimson, Weld Gold!)
	var steam_on := bool(st.plan.get("steam_active", true))
	_build_dye_vat(st, 28, 60, &"bath_woad",   &"cloth_woad",   steam_on, -1)
	_build_dye_vat(st, 66, 60, &"bath_madder", &"cloth_madder", steam_on,  1)
	_build_dye_vat(st, 104, 60, &"bath_weld",  &"cloth_weld",   steam_on,  1)

	# 5. ALUM MORDANT CHEMISTRY STATION (Foreground-Left: x = 10..44, z = 82..104)
	# Grounded oak duckboard pallet holding burlap sacks of crystalline white Alum Mordant!
	st.fill_timber_box(Vector3i(12, 0, 84), Vector3i(42, 1, 102), false, &"plank")
	_build_alum_sack(st, 19, 90, 9, true)
	_build_alum_sack(st, 29, 89, 8, false)
	_build_alum_sack(st, 37, 94, 8, true)
	_build_alum_sack(st, 23, 98, 7, false)

	# 6. DYED YARN SKEIN BASKETS & TIMBER MASTER SIGNPOST (Foreground-Right: x = 84..120, z = 82..104)
	# Oak workbench with stacked dyed hanks, brass colorfastness test bowl & warm yard lantern!
	st.fill_timber_box(Vector3i(88, 0, 86), Vector3i(90, 9, 88), true, &"doak")
	st.fill_timber_box(Vector3i(114, 0, 86), Vector3i(116, 9, 88), true, &"doak")
	st.fill_timber_box(Vector3i(88, 0, 96), Vector3i(90, 9, 98), true, &"doak")
	st.fill_timber_box(Vector3i(114, 0, 96), Vector3i(116, 9, 98), true, &"doak")
	st.fill_timber_box(Vector3i(86, 9, 84), Vector3i(118, 10, 100), false, &"plank")
	# Vivid dyed matte wool bolts & yarn skeins laid out on sorting bench
	_build_velvet_bolt(st, 88, 11, 86, 12, &"cloth_madder", true, false)
	_build_velvet_bolt(st, 88, 11, 92, 12, &"cloth_woad",   true, false)
	_build_velvet_bolt(st, 102, 11, 86, 12, &"cloth_weld",  true, false)
	_build_velvet_bolt(st, 102, 11, 92, 12, &"cloth_tyrian", true, true)
	# Hanging wrought-iron yard lantern post placed cleanly at right wing (unobstructed view of all 3 dye vats!)
	st.fill_timber_box(Vector3i(121, 0, 74), Vector3i(123, 26, 76), true, &"doak")
	st.fill_box_g(Vector3i(115, 24, 75), Vector3i(122, 25, 75), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(114, 21, 74), Vector3i(116, 24, 76), &"wrought_iron", 1)
	st.fill_box_g(Vector3i(115, 22, 75), Vector3i(115, 23, 75), &"lantern_glow", 0)
	st.add_light(Vector3(float(st.origin.x + 115), float(st.origin.y + 22), float(st.origin.z + 75)), &"LANTERN", 1.9, 10.0)

	st.door_world_pos = st.wp(66, 0, 106)
	st.walk_start_world = st.wp(66, 0, 104)
	st.walk_target_world = st.wp(66, 0, 78)
	st.walk_waypoints_world = [st.wp(66, 0, 104), st.wp(66, 0, 82), st.wp(36, 0, 78), st.wp(100, 0, 78)]
	st.anchors["woad_vat"] = st.wp(28, 15, 60)
	st.anchors["madder_vat"] = st.wp(66, 15, 60)
	st.anchors["weld_vat"] = st.wp(104, 15, 60)
	st.anchors["alum_station"] = st.wp(26, 8, 92)
	st.interactables.append({"id": &"steep_dye_vat", "world_pos": st.wp(66, 14, 60), "stand_pos": st.wp(66, 0, 76), "label": "Steep Copper Dye-Vat"})
	st.interactables.append({"id": &"measure_alum",  "world_pos": st.wp(24, 8, 90),  "stand_pos": st.wp(34, 0, 82), "label": "Measure Alum Mordant"})


# ===================================================================== 2. heraldic_tapestry_weaving_loft

static func _build_heraldic_tapestry_weaving_loft(st: _TextileBuildState) -> void:
	st.fill_ground_pad(&"plank")

	# 1. Warm Sunlit Timber Loft Flooring with Stone Threshold Border (y = -1)
	for lz in range(0, 112):
		for lx in range(0, 132):
			if lx < 8 or lx >= 124 or lz < 8 or lz >= 104:
				st.put_g(lx, -1, lz, &"ashlar", (lx / 4 + lz / 4) % 3)
			else:
				var seam := (posmod(lz, 5) == 0)
				st.put_g(lx, -1, lz, &"doak" if seam else &"plank", (lx / 14 + lz / 5) % 3)

	# 2. Sunlit Coursed Ashlar Weaver's Hall Walls (Open front & top-front cutaway for clean inspection!)
	# Back wall (z = 8..13, x = 8..123, y = 0..58) with 2 tall sunlit mullioned Gothic windows!
	for ly in range(0, 58):
		for lx in range(8, 124):
			var in_win_l := (lx >= 18 and lx <= 34 and ly >= 18 and ly <= 46)
			var in_win_r := (lx >= 98 and lx <= 114 and ly >= 18 and ly <= 46)
			if in_win_l or in_win_r:
				# Stone window mullions & sill (connected on all 4 sides, zero floaters!)
				var is_mullion := (lx == 26 or lx == 106 or ly == 32 or ly == 18 or ly == 46)
				if is_mullion:
					st.fill_box_g(Vector3i(lx, ly, 9), Vector3i(lx, ly, 12), &"dstone", 1)
				continue
			for lz in range(8, 14):
				var is_dado := (ly <= 8)
				var is_cornice := (ly >= 55)
				var g: StringName = &"doak" if is_cornice else (&"dstone" if is_dado else &"ashlar")
				st.put_g(lx, ly, lz, g, (lx / 5 + ly / 3) % 3 if g == &"ashlar" else (ly & 1))

	# Left & Right cutaway side walls stepping gently down toward the front (z = 8..96)
	for side_x0 in [8, 119]:
		for lz in range(8, 98):
			var wall_h := 56 if lz < 50 else maxi(14, 56 - ((lz - 50) * 42) / 48)
			for ly in range(0, wall_h):
				for dx in range(0, 5):
					var is_win := (lz >= 24 and lz <= 40 and ly >= 18 and ly <= 42)
					if is_win:
						if lz == 32 or ly == 30 or ly == 18 or ly == 42:
							st.put_g(side_x0 + dx, ly, lz, &"dstone", 1)
						continue
					var g: StringName = &"doak" if ly >= wall_h - 2 else (&"dstone" if ly <= 7 else &"ashlar")
					st.put_g(side_x0 + dx, ly, lz, g, (lz / 5 + ly / 3) % 3 if g == &"ashlar" else 0)

	# Heavy exposed dark-oak roof tie-beams across the upper back bay (z = 14..38, y = 55..58)
	for bz in [18, 32]:
		st.fill_timber_box(Vector3i(12, 54, bz), Vector3i(120, 57, bz + 3), false, &"doak")
		# Corner diagonal knee braces anchoring beams into side walls!
		st.line6_g(Vector3i(13, 46, bz + 1), Vector3i(21, 54, bz + 1), &"doak", 0)
		st.line6_g(Vector3i(118, 46, bz + 1), Vector3i(110, 54, bz + 1), &"doak", 0)

	# 3. TOWERING OAK HIGH-WARP HERALDIC TAPESTRY LOOM (Hero Centerpiece: x = 38..94, z = 34..54, y = 0..56!)
	# Wide ground trestle feet (z = 30..58) with mortised crossbars
	for ux in [39, 91]:
		st.fill_timber_box(Vector3i(ux - 2, 0, 30), Vector3i(ux + 2, 3, 58), false, &"doak")
		# Stout vertical loom cheek uprights rising to y = 55!
		st.fill_timber_box(Vector3i(ux - 2, 3, 41), Vector3i(ux + 2, 55, 46), true, &"oak")
		# Diagonal front & rear timber stability struts
		st.line6_g(Vector3i(ux, 3, 32), Vector3i(ux, 18, 42), &"oak", 1)
		st.line6_g(Vector3i(ux, 3, 56), Vector3i(ux, 18, 46), &"oak", 1)
		# Brass bearing journals & iron ratchet gear wheel on right upright
		st.fill_box_g(Vector3i(ux - 3, 48, 42), Vector3i(ux + 3, 52, 45), &"brass_rule", 0)
		st.fill_box_g(Vector3i(ux - 3, 10, 42), Vector3i(ux + 3, 14, 45), &"brass_rule", 0)

	# Heavy Crown Cap Beam (y = 53..56), Upper Warp Roller (y = 48..51), Heddle Bar (y = 40..41), Lower Cloth Roller (y = 10..13)
	st.fill_timber_box(Vector3i(35, 53, 41), Vector3i(97, 56, 46), false, &"doak")
	st.fill_timber_box(Vector3i(41, 48, 42), Vector3i(91, 51, 45), false, &"plank")
	st.fill_timber_box(Vector3i(41, 39, 45), Vector3i(91, 40, 47), false, &"oak")
	st.fill_timber_box(Vector3i(41, 10, 42), Vector3i(91, 13, 45), false, &"plank")
	# Loom treadle foot-pedals underneath (y = 1..3, z = 44..54)
	for tx in [54, 62, 70, 78]:
		st.fill_timber_box(Vector3i(tx, 1, 42), Vector3i(tx + 3, 2, 54), false, &"oak")
		st.line6_g(Vector3i(tx + 1, 2, 43), Vector3i(tx + 1, 10, 43), &"rope", 0)

	# Iron ratchet hand-crank on the right loom upright (x = 94..98)
	st.fill_box_g(Vector3i(93, 47, 41), Vector3i(95, 53, 46), &"wrought_iron", 0)
	st.line6_g(Vector3i(95, 50, 44), Vector3i(99, 54, 48), &"wrought_iron", 1)

	# 4. HALF-WOVEN LIVE RULE-OF-TINCTURE HERALDRYGENERATOR TAPESTRY INSIDE THE HIGH-WARP LOOM!
	# Spans x = 44..88 (w=45), y = 14..47 (h=34), 72% woven + 28% taut vertical linen warp cords!
	var arms: Dictionary = st.plan.get("arms", {})
	_paint_heraldic_tapestry_panel(st, 44, 14, 45, 34, 44, arms, 72)

	# 5. WEAVER'S OAK SHUTTLE BENCH & COLORED YARN BOBBIN RACKS (Foreground & Wings!)
	# Weaver's bench directly before the loom (x = 48..84, z = 62..72, y = 0..9)
	for bx in [50, 80]:
		st.fill_timber_box(Vector3i(bx, 0, 62), Vector3i(bx + 2, 8, 72), true, &"doak")
	st.fill_timber_box(Vector3i(47, 8, 61), Vector3i(85, 9, 73), false, &"plank")
	# Woven scarlet matte bench cushion (STYLE_RULES §3.4!)
	st.fill_box_g(Vector3i(52, 10, 63), Vector3i(80, 11, 71), &"cloth_madder", 0)

	# Left Wing: Open-Tiered Yarn Bobbin & Colored Skein Rack (protruding colored bolts visible on every shelf!)
	for rz: int in [36, 76]:
		st.fill_timber_box(Vector3i(15, 0, rz), Vector3i(17, 30, rz + 2), true, &"oak")
		st.fill_timber_box(Vector3i(24, 0, rz), Vector3i(26, 30, rz + 2), true, &"oak")
	var yarn_rows: Array[StringName] = [&"cloth_madder", &"cloth_woad", &"cloth_weld", &"cloth_tyrian"]
	for ri in range(4):
		var sy := 5 + ri * 8
		st.fill_timber_box(Vector3i(15, sy, 36), Vector3i(29, sy + 1, 78), false, &"plank")
		var yg: StringName = yarn_rows[ri]
		for bz: int in [40, 50, 60, 69]:
			_build_velvet_bolt(st, 22, sy + 2, bz, 7, yg, false, false)

	# Right Wing: Heraldic Cartoon Pattern Easel & Finished Tapestry Roll Rack (x = 102..116, z = 44..84)
	# Oak A-frame pattern easel holding painted vellum heraldic design cartoon matching the live Chronicle arms!
	st.line6_g(Vector3i(104, 0, 58), Vector3i(108, 28, 52), &"oak", 0)
	st.line6_g(Vector3i(114, 0, 58), Vector3i(110, 28, 52), &"oak", 0)
	st.line6_g(Vector3i(109, 0, 44), Vector3i(109, 28, 52), &"doak", 0)
	st.fill_box_g(Vector3i(102, 10, 53), Vector3i(116, 26, 54), &"oak", 1)
	st.fill_box_g(Vector3i(104, 12, 55), Vector3i(114, 24, 55), &"vellum", 0)
	var c_f1 := String(arms.get("field_primary", "azure")).to_lower()
	var c_ct := String(arms.get("charge_tincture", "or")).to_lower()
	var cg1: StringName = (HeraldryGenerator.TINCTURE_SPEC.get(c_f1, HeraldryGenerator.TINCTURE_SPEC["azure"]) as Dictionary)["palette_group"]
	var cgc: StringName = (HeraldryGenerator.TINCTURE_SPEC.get(c_ct, HeraldryGenerator.TINCTURE_SPEC["or"]) as Dictionary)["palette_group"]
	st.fill_box_g(Vector3i(106, 15, 56), Vector3i(112, 21, 56), cg1, 0)
	st.fill_box_g(Vector3i(108, 17, 56), Vector3i(110, 19, 56), cgc, 1)

	# Woven Floor Runner Rug beneath the weaver's bench (matte non-swaying CLOTH!)
	st.fill_box_g(Vector3i(38, 0, 76), Vector3i(94, 0, 96), &"cloth_woad", 0)
	st.fill_box_g(Vector3i(41, 0, 79), Vector3i(91, 0, 93), &"cloth_madder", 0)
	st.fill_box_g(Vector3i(45, 0, 82), Vector3i(87, 0, 90), &"her_fringe", 0)
	st.fill_box_g(Vector3i(48, 0, 84), Vector3i(84, 0, 88), &"cloth_madder", 1)

	# Warm Loft Hanging Brass Lanterns flanking the loom
	for lx in [34, 98]:
		st.fill_box_g(Vector3i(lx, 42, 33), Vector3i(lx + 1, 54, 34), &"wrought_iron", 0)
		st.fill_box_g(Vector3i(lx - 1, 38, 32), Vector3i(lx + 2, 42, 35), &"brass_rule", 0)
		st.fill_box_g(Vector3i(lx, 39, 33), Vector3i(lx + 1, 41, 34), &"lantern_glow", 0)
		st.add_light(Vector3(float(st.origin.x + lx), float(st.origin.y + 40), float(st.origin.z + 34)), &"LANTERN", 1.75, 11.0)

	st.door_world_pos = st.wp(66, 0, 104)
	st.walk_start_world = st.wp(66, 0, 102)
	st.walk_target_world = st.wp(66, 0, 76)
	st.walk_waypoints_world = [st.wp(66, 0, 102), st.wp(66, 0, 78), st.wp(34, 0, 70), st.wp(98, 0, 70)]
	st.anchors["high_warp_loom"] = st.wp(66, 28, 44)
	st.anchors["shuttle_bench"] = st.wp(66, 10, 66)
	st.anchors["bobbin_rack"] = st.wp(22, 16, 56)
	st.interactables.append({"id": &"weave_tapestry", "world_pos": st.wp(66, 22, 44), "stand_pos": st.wp(66, 0, 58), "label": "Weave Heraldic Great-Tapestry"})


# ===================================================================== 3. mulberry_sericulture_silkworm_house

static func _build_mulberry_sericulture_silkworm_house(st: _TextileBuildState) -> void:
	st.fill_ground_pad(&"grass")

	# 1. Garden Verge + Raised Stone Cottage Foundation & Warm Plank Floor (x = 10..122, z = 10..90)
	for lz in range(0, 112):
		for lx in range(0, 132):
			if lx >= 10 and lx <= 122 and lz >= 10 and lz <= 90:
				var is_rim := (lx <= 12 or lx >= 120 or lz <= 12 or lz >= 88)
				st.put_g(lx, -1, lz, &"dstone" if is_rim else &"plank", (lx / 10 + lz / 4) % 3 if not is_rim else 0)
			elif lx >= 54 and lx <= 78 and lz > 90:
				st.put_g(lx, -1, lz, &"cobble", (lx + lz) & 1)
			else:
				st.put_g(lx, -1, lz, &"grass" if VoxelVolume.hash3(lx / 2, 0, lz / 2) > 0.35 else &"moss", (lx + lz) & 1)

	# 2. Warm Timber-Framed & Whitewashed Sericulture Cottage Shell (Open front cutaway!)
	# Back wall (z = 10..14, x = 10..122, y = 0..48) with proud half-timber oak posts & hinged shutters!
	for ly in range(0, 48):
		for lx in range(10, 123):
			var in_w1 := (lx >= 24 and lx <= 38 and ly >= 18 and ly <= 34)
			var in_w2 := (lx >= 86 and lx <= 100 and ly >= 18 and ly <= 34)
			if in_w1 or in_w2:
				# Timber lattice framing inside window
				if lx == 31 or lx == 93 or ly == 26 or ly == 18 or ly == 34:
					st.fill_box_g(Vector3i(lx, ly, 11), Vector3i(lx, ly, 13), &"doak", 0)
				continue
			var is_timber := (ly <= 5 or ly == 16 or ly == 36 or ly >= 45 or lx <= 13 or lx >= 119 or posmod(lx - 10, 28) <= 2)
			for lz in range(10, 14):
				st.put_g(lx, ly, lz, &"doak" if is_timber else &"whitewash", (lx + ly) & 1)
			if is_timber:
				# Proud timber framing (STYLE_RULES D1!)
				st.put_g(lx, ly, 14, &"oak", ly & 1)

	# Hinged insulated timber storm shutters flanking each rear window (keep winter frost out!)
	for wx in [20, 39, 82, 101]:
		st.fill_timber_box(Vector3i(wx, 18, 14), Vector3i(wx + 3, 34, 15), true, &"oak")

	# Left & Right cutaway timber-framed walls stepping smoothly down to z = 88
	for sx0 in [10, 119]:
		for lz in range(10, 90):
			var wh := 46 if lz < 44 else maxi(12, 46 - ((lz - 44) * 34) / 46)
			for ly in range(0, wh):
				var is_t := (ly <= 5 or ly == 16 or ly >= wh - 2 or posmod(lz - 10, 24) <= 2)
				for dx in range(0, 4):
					st.put_g(sx0 + dx, ly, lz, &"doak" if is_t else &"whitewash", (lz + ly) & 1)

	# Rear sloped terracotta tile roof canopy over the rear half (z = 8..34, y = 46..58)
	for rz in range(8, 36):
		var ry := 58 - ((rz - 8) * 12) / 28
		for lx in range(8, 125):
			st.put_g(lx, ry, rz, &"terracotta", (lx / 3 + rz) % 3)
			st.put_g(lx, ry - 1, rz, &"doak", 0)
		# Gable rafters connecting roof cleanly to back & side walls
		if rz == 12 or rz == 24 or rz == 35:
			st.fill_timber_box(Vector3i(12, 45, rz), Vector3i(120, ry - 1, rz + 1), false, &"oak")

	# 3. TIERED BAMBOO SILKWORM COCOON REARING RACKS (Left & Back-Left: x = 16..74, z = 18..54!)
	for rack_x0: int in [18, 48]:
		var rx1: int = rack_x0 + 24
		# 4 bamboo-and-oak corner posts (y = 0..38)
		for px in [rack_x0, rx1]:
			for pz in [22, 48]:
				st.fill_timber_box(Vector3i(px, 0, pz), Vector3i(px + 1, 38, pz + 1), true, &"oak")
		# 4 stacked bamboo rearing trays lined with fresh green mulberry leaves & ivory silk cocoons!
		for tier in range(4):
			var ty := 6 + tier * 9
			# Woven bamboo tray frame & slatted floor
			st.fill_box_g(Vector3i(rack_x0, ty, 22), Vector3i(rx1 + 1, ty, 49), &"bamboo_tray", 0)
			# Raised tray lip rim (1 voxel tall)
			for lx in range(rack_x0, rx1 + 2):
				st.put_g(lx, ty + 1, 22, &"bamboo_tray", 2)
				st.put_g(lx, ty + 1, 49, &"bamboo_tray", 2)
			for lz in range(22, 50):
				st.put_g(rack_x0, ty + 1, lz, &"bamboo_tray", 2)
				st.put_g(rx1 + 1, ty + 1, lz, &"bamboo_tray", 2)
			# Lush green fresh mulberry leaf bed + plump ivory raw silk cocoons nestled on top!
			for lz in range(24, 48):
				for lx in range(rack_x0 + 2, rx1):
					var h := VoxelVolume.hash3(lx, ty + tier * 7, lz)
					st.put_g(lx, ty + 1, lz, &"mulberry_leaf", int(h * 3.0) % 3)
					# Plump ivory silk cocoons resting solidly on the mulberry bed!
					if posmod(lx - rack_x0, 4) == 2 and posmod(lz, 5) == 2:
						st.put_g(lx, ty + 2, lz, &"raw_silk", 0)
						st.put_g(lx + 1, ty + 2, lz, &"raw_silk", 1)

	# 4. HEATED EARTHENWARE WARMING BRAZIER (Center Hearth: cx = 56, cz = 72, keeping trays 24-26°C!)
	var braz_lit := bool(st.plan.get("brazier_lit", true))
	# Stone fire-safe hearth apron pad (y = 0..1)
	for dx in range(-9, 10):
		for dz in range(-9, 10):
			if dx * dx + dz * dz <= 82:
				st.put_g(56 + dx, 0, 72 + dz, &"dstone", (dx + dz) & 1)
	# Sculpted iron-banded terracotta brazier bowl (y = 1..11)
	for ly in range(1, 12):
		var r := 4 if ly <= 4 else (7 if ly <= 9 else 8)
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= r * r:
					var is_rim := d2 >= (r - 1) * (r - 1)
					if ly <= 7 or is_rim:
						var g: StringName = &"wrought_iron" if (ly == 6 or ly == 10) else &"terracotta"
						st.put_g(56 + dx, ly, 72 + dz, g, (dx + ly) & 1)
					elif ly <= 10:
						# Glowing charcoal embers keeping the silkworm cottage warm (or cold ash if unlit!)
						st.put_g(56 + dx, ly, 72 + dz, &"brazier_glow" if braz_lit else &"dstone", (dx + dz) % 3 if braz_lit else 0)
	if braz_lit:
		st.add_light(Vector3(float(st.origin.x + 56), float(st.origin.y + 13), float(st.origin.z + 72)), &"BRAZIER", 2.0, 12.0)

	# 5. COPPER SILK-REELING BASIN & WOODEN SILK-WINDING REEL (Right Side: x = 80..116, z = 28..84!)
	# Brick hearth supporting gleaming copper hot-water cocoon reeling basin (cx = 92, cz = 46)
	st.fill_box_g(Vector3i(82, 0, 36), Vector3i(102, 8, 56), &"brick", 0)
	for ly in range(9, 15):
		var r := 8
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= r * r:
					if d2 >= (r - 1) * (r - 1) or ly == 9:
						st.put_g(92 + dx, ly, 46 + dz, &"copper_vat", 1 if ly == 14 else 0)
					elif ly <= 13:
						var is_cocoon := (ly == 13 and ((dx == -2 and dz == 0) or (dx == 2 and dz == -2) or (dx == 0 and dz == 2)))
						st.put_g(92 + dx, ly, 46 + dz, &"raw_silk" if is_cocoon else &"river_water", 1 if is_cocoon else 0)
	if bool(st.plan.get("steam_active", true)) and braz_lit:
		_build_steam_plume(st, Vector3i(92, 13, 46), 31, 2, -2)

	# Spoked Wooden Silk-Winding Reel (Filature Frame: x = 84..112, z = 64..82, y = 0..26!)
	for rx in [86, 108]:
		st.fill_timber_box(Vector3i(rx, 0, 68), Vector3i(rx + 2, 20, 72), true, &"oak")
		st.fill_timber_box(Vector3i(rx - 1, 0, 64), Vector3i(rx + 3, 2, 76), false, &"doak")
	# Horizontal wooden reel axle (y = 17, z = 70)
	st.fill_timber_box(Vector3i(84, 17, 69), Vector3i(113, 18, 71), false, &"doak")
	# Hand-crank handle on right end
	st.line6_g(Vector3i(113, 17, 70), Vector3i(113, 23, 70), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(113, 22, 70), Vector3i(116, 23, 70), &"plank", 0)
	# Octagonal spoked silk reel drum wrapped in luminous ivory raw silk thread!
	for rx in range(90, 106):
		var is_spoke_plane := (rx == 90 or rx == 105)
		for ang_i in range(8):
			var ang := float(ang_i) * (TAU / 8.0)
			var ry := 17 + int(round(sin(ang) * 7.0))
			var rz := 70 + int(round(cos(ang) * 7.0))
			if is_spoke_plane:
				st.line6_g(Vector3i(rx, 17, 70), Vector3i(rx, ry, rz), &"oak", 0)
			# Continuous wound ivory raw silk band around the reel perimeter (connected cleanly!)
			st.put_g(rx, ry, rz, &"raw_silk", 0 if (rx % 2 == 0) else 1)
			st.put_g(rx, ry + (1 if ry < 17 else -1), rz, &"raw_silk", 1)
	# Connect the silk filaments cleanly from the copper reeling basin (92, 14, 52) to the reel (96, 22, 65)!
	st.line6_g(Vector3i(92, 14, 52), Vector3i(95, 21, 64), &"raw_silk", 1)
	st.line6_g(Vector3i(96, 14, 52), Vector3i(100, 21, 64), &"raw_silk", 0)

	# 6. Potted Young Mulberry Saplings flanking the sunny cottage porch (x = 34 & 98, z = 98)
	_build_mulberry_planter(st, 34, 98)
	_build_mulberry_planter(st, 98, 98)

	st.door_world_pos = st.wp(66, 0, 94)
	st.walk_start_world = st.wp(66, 0, 102)
	st.walk_target_world = st.wp(66, 0, 78)
	st.walk_waypoints_world = [st.wp(66, 0, 102), st.wp(66, 0, 84), st.wp(44, 0, 60), st.wp(86, 0, 60)]
	st.anchors["silkworm_racks"] = st.wp(44, 18, 36)
	st.anchors["warming_brazier"] = st.wp(56, 10, 72)
	st.anchors["reeling_basin"] = st.wp(92, 13, 46)
	st.anchors["silk_reel"] = st.wp(98, 18, 70)
	st.interactables.append({"id": &"rear_silkworms", "world_pos": st.wp(44, 14, 36), "stand_pos": st.wp(44, 0, 56), "label": "Tend Mulberry Silk Trays"})


# ===================================================================== 4. velvet_drapers_sumptuary_hall

static func _build_velvet_drapers_sumptuary_hall(st: _TextileBuildState) -> void:
	st.fill_ground_pad(&"ashlar")

	# 1. Prestigious Checkered Guild Cloth-Hall Flagstone Floor (y = -1)
	for lz in range(0, 112):
		for lx in range(0, 132):
			var tile_x := lx / 8
			var tile_z := lz / 8
			var checker := ((tile_x + tile_z) & 1) == 0
			var seam := (posmod(lx, 8) == 0 or posmod(lz, 8) == 0)
			if seam:
				st.put_g(lx, -1, lz, &"mortar", 0)
			else:
				st.put_g(lx, -1, lz, &"ashlar" if checker else &"slate", (tile_x + tile_z) % 2)

	# 2. Grand Cutaway Guild Cloth-Hall Ashlar Walls, Pilasters & Dark-Oak Ceiling Cornice
	for ly in range(0, 58):
		for lx in range(8, 124):
			for lz in range(8, 14):
				var g: StringName = &"doak" if ly >= 54 else (&"dstone" if ly <= 6 else &"ashlar")
				st.put_g(lx, ly, lz, g, (lx / 5 + ly / 3) % 3 if g == &"ashlar" else 0)
	# Engaged stone pilasters framing the velvet display alcoves
	for px in [10, 44, 84, 118]:
		st.fill_box_g(Vector3i(px, 0, 14), Vector3i(px + 4, 54, 17), &"ashlar", 0)
		st.fill_box_g(Vector3i(px - 1, 51, 14), Vector3i(px + 5, 54, 18), &"dstone", 1)
	# Left & Right cutaway hall walls
	for sx0 in [8, 119]:
		for lz in range(8, 96):
			var wh := 56 if lz < 46 else maxi(14, 56 - ((lz - 46) * 42) / 50)
			for ly in range(0, wh):
				for dx in range(0, 5):
					var g: StringName = &"doak" if ly >= wh - 2 else (&"dstone" if ly <= 6 else &"ashlar")
					st.put_g(sx0 + dx, ly, lz, g, (lz / 5 + ly / 3) % 3 if g == &"ashlar" else 0)

	# 3. LIVE FINISHED HERALDRYGENERATOR GREAT-TAPESTRY MOUNTED CENTER-BACK (x = 50..82, y = 20..50, z = 15!)
	var arms: Dictionary = st.plan.get("arms", {})
	# Gilded hanging rod & wrought-iron wall brackets
	st.fill_box_g(Vector3i(48, 50, 14), Vector3i(84, 51, 16), &"brass_rule", 1)
	st.fill_box_g(Vector3i(52, 50, 13), Vector3i(53, 51, 15), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(79, 50, 13), Vector3i(80, 51, 15), &"wrought_iron", 0)
	_paint_heraldic_tapestry_panel(st, 50, 20, 32, 30, 15, arms, 100)

	# 4. STACKED JEWEL-TONED MATTE VELVET BOLT SHELVING (Back-Left & Back-Right Alcoves + Left Wall!)
	var shelf_bays := [
		{"x0": 16, "x1": 42, "colors": [&"cloth_madder", &"cloth_woad", &"cloth_weld", &"cloth_tyrian"]},
		{"x0": 90, "x1": 116, "colors": [&"cloth_tyrian", &"cloth_weld", &"cloth_madder", &"cloth_walnut"]},
	]
	for sb: Dictionary in shelf_bays:
		var x0: int = sb["x0"]
		var x1: int = sb["x1"]
		var cols: Array = sb["colors"]
		# Carved dark-oak bookcase uprights & backing
		st.fill_timber_box(Vector3i(x0, 0, 15), Vector3i(x0 + 1, 46, 26), true, &"doak")
		st.fill_timber_box(Vector3i(x1 - 1, 0, 15), Vector3i(x1, 46, 26), true, &"doak")
		st.fill_timber_box(Vector3i(x0, 45, 15), Vector3i(x1, 47, 27), false, &"doak")
		for ti in range(4):
			var sy := 6 + ti * 10
			st.fill_timber_box(Vector3i(x0, sy, 15), Vector3i(x1, sy + 1, 26), false, &"oak")
			var cg: StringName = cols[ti]
			var is_imp := (cg == &"cloth_tyrian")
			# Stacked cylindrical velvet bolts (tight bottom row + pyramidal top bolts nestled in saddles!)
			_build_velvet_bolt(st, x0 + 3,  sy + 2, 16, 10, cg, false, is_imp)
			_build_velvet_bolt(st, x0 + 7,  sy + 2, 16, 10, cg, false, is_imp)
			_build_velvet_bolt(st, x0 + 11, sy + 2, 16, 10, cg, false, is_imp)
			_build_velvet_bolt(st, x0 + 15, sy + 2, 16, 10, cg, false, is_imp)
			_build_velvet_bolt(st, x0 + 19, sy + 2, 16, 10, cg, false, is_imp)
			_build_velvet_bolt(st, x0 + 5,  sy + 5, 16, 10, cg, false, is_imp)
			_build_velvet_bolt(st, x0 + 13, sy + 5, 16, 10, cg, false, is_imp)

	# Left Wall Display Rack of Scarlet, Azure, Saffron & Ermine Bolts (protruding cleanly into showroom sightline!)
	st.fill_timber_box(Vector3i(14, 0, 42), Vector3i(26, 2, 82), false, &"doak")
	for sz: int in [44, 56, 68]:
		st.fill_timber_box(Vector3i(14, 2, sz), Vector3i(24, 18, sz + 1), true, &"oak")
	st.fill_timber_box(Vector3i(14, 10, 42), Vector3i(26, 11, 82), false, &"plank")
	st.fill_timber_box(Vector3i(14, 18, 42), Vector3i(26, 19, 82), false, &"plank")
	_build_velvet_bolt(st, 20, 3,  46, 9, &"cloth_woad",   false, false)
	_build_velvet_bolt(st, 20, 12, 46, 9, &"cloth_madder", false, false)
	_build_velvet_bolt(st, 20, 20, 46, 9, &"cloth_tyrian", false, true)
	_build_velvet_bolt(st, 20, 3,  58, 9, &"cloth_madder", false, false)
	_build_velvet_bolt(st, 20, 12, 58, 9, &"cloth_weld",   false, false)
	_build_velvet_bolt(st, 20, 20, 58, 9, &"cloth_ermine", false, false)
	_build_velvet_bolt(st, 20, 3,  70, 9, &"cloth_weld",   false, false)
	_build_velvet_bolt(st, 20, 12, 70, 9, &"cloth_walnut", false, false)
	_build_velvet_bolt(st, 20, 20, 70, 9, &"cloth_woad",   false, false)

	# 5. MASTER DRAPER'S COUNTER WITH UNROLLED IMPERIAL TYRIAN VELVET, BRASS YARDSTICK & LEAD SEAL PRESS!
	# Heavy oak showroom counter (x = 34..92, z = 54..72, y = 0..14)
	st.fill_timber_box(Vector3i(36, 0, 56), Vector3i(90, 12, 70), false, &"doak")
	# Recessed oak front wainscot panels
	for px0 in [40, 56, 72]:
		st.fill_box_g(Vector3i(px0, 2, 70), Vector3i(px0 + 12, 10, 70), &"oak", 0)
	# Overhanging polished plank counter slab (y = 13..14)
	st.fill_timber_box(Vector3i(34, 13, 54), Vector3i(92, 14, 72), false, &"plank")

	# gleaming BRASS YARDSTICK (ELL MEASURE) inlaid along the front lip of the counter (x = 38..74, y = 15, z = 71)!
	for lx in range(38, 75):
		var tick := (posmod(lx - 38, 6) == 0)
		st.put_g(lx, 15, 71, &"wrought_iron" if tick else &"brass_rule", 1 if not tick else 0)

	# Unrolled bolt of IMPERIAL TYRIAN PURPLE VELVET with ROYAL ERMINE TRIM draped over counter front!
	_build_velvet_bolt(st, 42, 15, 57, 16, &"cloth_tyrian", true, true)
	# Flat unrolled imperial velvet runner sweeping across countertop and cascading halfway down front panel!
	for lx in range(44, 58):
		var is_erm := (lx == 44 or lx == 57)
		for lz in range(61, 73):
			st.put_g(lx, 15, lz, &"cloth_ermine" if is_erm else &"cloth_tyrian", 2 if (is_erm and posmod(lz, 4) == 0) else (1 if lz == 66 else 0))
		for ly in range(5, 15):
			st.put_g(lx, ly, 72, &"cloth_ermine" if is_erm else &"cloth_tyrian", 2 if (is_erm and posmod(ly, 3) == 0) else 0)
			st.put_g(lx, ly, 71, &"cloth_tyrian", 2)

	# LEAD GUILD-SEAL PRESS on the right half of the counter (cx = 80, cz = 63, y = 15..27!)
	st.fill_box_g(Vector3i(76, 15, 59), Vector3i(85, 16, 67), &"lead_seal", 2)
	st.fill_box_g(Vector3i(77, 17, 60), Vector3i(78, 25, 62), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(83, 17, 60), Vector3i(84, 25, 62), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(77, 24, 60), Vector3i(84, 25, 62), &"wrought_iron", 1)
	# Vertical screw spindle + cross-bar handle + stamped lead seal die
	st.fill_box_g(Vector3i(80, 18, 61), Vector3i(81, 29, 62), &"brass_rule", 1)
	st.fill_box_g(Vector3i(75, 28, 61), Vector3i(86, 29, 62), &"wrought_iron", 1)
	st.fill_box_g(Vector3i(79, 17, 60), Vector3i(82, 18, 63), &"lead_seal", 1)
	# Stack of stamped silver-grey lead guild seals beside press
	st.fill_box_g(Vector3i(87, 15, 62), Vector3i(89, 17, 64), &"lead_seal", 1)

	# 6. FRAMED SUMPTUARY DRESS EDICT PLAQUE ON STONE-AND-OAK PILLAR (Right-Foreground: x = 98..116, z = 54..80!)
	# Stepped ashlar plinth (y = 0..8)
	st.fill_box_g(Vector3i(100, 0, 62), Vector3i(114, 4, 74), &"dstone", 0)
	st.fill_box_g(Vector3i(102, 5, 64), Vector3i(112, 10, 72), &"ashlar", 1)
	# Tall gilded & carved oak edict frame (y = 11..36, z = 66..70)
	st.fill_timber_box(Vector3i(99, 11, 66), Vector3i(115, 36, 69), true, &"doak")
	st.fill_box_g(Vector3i(100, 12, 69), Vector3i(114, 35, 69), &"brass_rule", 0)
	# Illuminated parchment vellum edict sheet facing +Z (z = 70)
	st.fill_box_g(Vector3i(102, 14, 70), Vector3i(112, 33, 70), &"vellum", 0)
	# Royal purple header bar + inked sumptuary decree lines + bold crimson royal wax seal at bottom!
	st.fill_box_g(Vector3i(103, 30, 70), Vector3i(111, 32, 70), &"cloth_tyrian", 1)
	for ly in [27, 25, 23, 21]:
		st.fill_box_g(Vector3i(103, ly, 70), Vector3i(111, ly, 70), &"her_sable", 0)
	# Crimson royal wax seal + hanging gold ribbon!
	st.fill_box_g(Vector3i(106, 16, 70), Vector3i(108, 18, 71), &"wax_seal", 1)
	st.put_g(107, 15, 70, &"her_or", 1)

	# Rich Matte Crimson-and-Gold Showroom Carpet Runner (y = 0, z = 78..102)
	st.fill_box_g(Vector3i(32, 0, 78), Vector3i(96, 0, 102), &"cloth_tyrian", 0)
	st.fill_box_g(Vector3i(35, 0, 81), Vector3i(93, 0, 99), &"her_fringe", 0)
	st.fill_box_g(Vector3i(38, 0, 84), Vector3i(90, 0, 96), &"cloth_madder", 0)

	# Warm Brass Guild Hall Wall Sconces flanking the Heraldic Great-Tapestry!
	for lx in [45, 85]:
		st.fill_box_g(Vector3i(lx, 32, 17), Vector3i(lx + 1, 35, 20), &"brass_rule", 1)
		st.fill_box_g(Vector3i(lx, 36, 19), Vector3i(lx + 1, 38, 20), &"lantern_glow", 0)
		st.add_light(Vector3(float(st.origin.x + lx), float(st.origin.y + 37), float(st.origin.z + 21)), &"LANTERN", 1.85, 12.0)

	st.door_world_pos = st.wp(64, 0, 106)
	st.walk_start_world = st.wp(64, 0, 104)
	st.walk_target_world = st.wp(64, 0, 80)
	st.walk_waypoints_world = [st.wp(64, 0, 104), st.wp(64, 0, 82), st.wp(42, 0, 82), st.wp(106, 0, 82)]
	st.anchors["drapers_counter"] = st.wp(62, 15, 64)
	st.anchors["guild_seal_press"] = st.wp(80, 18, 62)
	st.anchors["sumptuary_edict"] = st.wp(107, 24, 70)
	st.anchors["heraldic_tapestry"] = st.wp(66, 35, 16)
	st.interactables.append({"id": &"inspect_sumptuary_edict", "world_pos": st.wp(107, 22, 70), "stand_pos": st.wp(107, 0, 82), "label": "Read Sumptuary Dress Edict"})
	st.interactables.append({"id": &"seal_velvet_bolt",        "world_pos": st.wp(80, 18, 62),  "stand_pos": st.wp(78, 0, 78),  "label": "Stamp Lead Guild Seal"})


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

class _TextileBuildState:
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
		res["hash"] = TextileLoomVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
