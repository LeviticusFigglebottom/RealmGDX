class_name BanquetVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Medieval Royal Banquets, Great-Hall Sugar Subtleties,
## Exotic Spicery Guilds & Cupbearer's Ewery Sideboards natively inside
## `game/livelihoods/banquets/` for REALM: Living World (`RealmGDX`).
##
## Exact 4 opulent medieval royal feast voxel dioramas (1/16 m voxel scale, 4-way cardinal facing):
##   1. `great_hall_royal_high_table_dais`    — Stone-and-oak Great Hall dais hung with matte crimson
##                                              royal canopy & 100% RoT `HeraldryGenerator` tapestries
##                                              (§3.4), linen-draped High Table crowned with a Gilded
##                                              Ship-Shaped Silver Nef Salt-Cellar, sculpted Heraldic
##                                              Sugar-Castle Subtlety Entremet, golden roast boar
##                                              platter, ruby wine goblets & beeswax ring chandeliers!
##   2. `great_kitchen_hearth_and_rotisserie` — Soaring brick castle kitchen hearth blazing with glowing
##                                              amber coals, iron clockwork spit-jack turning a golden
##                                              roast stag & wild boar, bubbling 165°C copper sugar-
##                                              caramelizing pan, hanging copper pots & braided herbs,
##                                              and veined marble pastry dresser!
##   3. `exotic_spicery_guild_and_assay_vault`— Vaulted merchant spicery guildhall with tiered carved
##                                              walnut spice-drawers & crimson-saffron / clove /
##                                              cinnamon / white cane-sugar cone displays, precision
##                                              brass spice balance scale, spice-grinding mortar &
##                                              silk-draped Levantine shipping chests (§3.4 matte)!
##   4. `cupbearers_ewery_and_bezoar_sideboard`—Arched stone royal ewery & 3-tier credenza buffet
##                                              displaying chased gold drinking ewers, silver Hippocras
##                                              jugs, Gilded Bezoar & Spiraled Narwhal-Horn Poison-
##                                              Tasting Stand, sealed assay chest & crimson-draped
##                                              Royal Steward lectern!
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/interactable/light transforms
##   - Compact shared 8-bit `VoxelPalette` strictly < 255 entries (`<= 215`)
##   - Matte non-swaying cloth, velvet, linen, silk, carpets, banners & vellum (`sway == 0.0`,
##     `glow == false`, `Surface.CLOTH`, roughness >= 0.85, metallic == 0.0 per STYLE_RULES §3.4)
##   - Live 100% Rule-of-Tincture `HeraldryGenerator` royal tapestries & sugar-castle arms
##   - 100% deterministic via `RealmRng` & `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons).

const ALL_ASSEMBLIES: Array[StringName] = [
	&"great_hall_royal_high_table_dais",
	&"great_kitchen_hearth_and_rotisserie",
	&"exotic_spicery_guild_and_assay_vault",
	&"cupbearers_ewery_and_bezoar_sideboard",
]

const LOT_SIZES := {
	&"great_hall_royal_high_table_dais":      Vector3i(132, 82, 112),
	&"great_kitchen_hearth_and_rotisserie":   Vector3i(132, 80, 112),
	&"exotic_spicery_guild_and_assay_vault":  Vector3i(132, 78, 112),
	&"cupbearers_ewery_and_bezoar_sideboard": Vector3i(132, 78, 112),
}

const DEFAULT_BIOME := {
	&"great_hall_royal_high_table_dais":      &"temperate_meadow",
	&"great_kitchen_hearth_and_rotisserie":   &"temperate_meadow",
	&"exotic_spicery_guild_and_assay_vault":  &"temperate_meadow",
	&"cupbearers_ewery_and_bezoar_sideboard": &"temperate_meadow",
}

const GROUND_PAD_DEPTH := 8

## STYLE_RULES §3.4 physical cloth parameters (verified alongside VoxelPalette.Surface.CLOTH).
const CLOTH_MIN_ROUGHNESS := 0.85
const CLOTH_METALLIC := 0.0

## All cloth/linen/velvet/silk/carpet/banner/vellum/rope groups audited strictly for STYLE_RULES §3.4.
const CLOTH_GROUPS: Array[StringName] = [
	&"canvas",
	&"linen",
	&"rope",
	&"rug",
	&"banquet_linen",
	&"canopy_crimson",
	&"royal_carpet",
	&"spicery_silk",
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

## Lean biome shade caps keeping the merged royal banquet, spicery & heraldry palette strictly < 255.
const _SHADE_CAPS := {
	&"grass": 1, &"path": 1, &"dirt": 2, &"sand": 1, &"soil": 1, &"pebble": 1,
	&"stone": 3, &"dstone": 2, &"ashlar": 3, &"cobble": 2, &"mortar": 1, &"found": 2,
	&"wood": 2, &"plank": 3, &"oak": 3, &"doak": 3, &"trunk": 1, &"bark": 1,
	&"iron": 2, &"dark": 1, &"plast": 2, &"whitewash": 2, &"brick": 3, &"slate": 2,
	&"tile": 2, &"moss": 1, &"leaf": 1, &"tuft": 1,
	&"canvas": 2, &"linen": 2, &"rope": 2, &"rug": 2,
	&"lamp": 1, &"ember": 2,
}

## Curated royal hall gilding, silver Nef, caramelized Sugar-Castle, golden roast boar, Levantine saffron/spices,
## narwhal ivory, emerald bezoar, ruby Hippocras, marble pastry counters & STYLE_RULES §3.4 matte cloths.
const _BANQUET_EXTRA_GROUPS := [
	# Matte Non-Swaying Cloths, Damask Linen, Crimson Canopies, Royal Carpets, Silk Drapes & Vellum (§3.4!)
	[&"banquet_linen",    ["#f6f0e0", "#fffcf2", "#dcd2bc"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"canopy_crimson",   ["#8c1824", "#b42434", "#5c0e16"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"royal_carpet",     ["#7a1622", "#9e2432", "#4e0d15"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"spicery_silk",     ["#22467c", "#3464a8", "#162e54"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"vellum",           ["#f2e6c8", "#fff6dc", "#d2c29c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# 7 Canonical HeraldryGenerator Tincture Cloths + Gold Fringe (STYLE_RULES §3.4 CLOTH!)
	[&"her_or",           ["#e2b638", "#f8da72", "#a67e1a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_argent",       ["#ece6d8", "#fcfaf2", "#b4ac9a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_gules",        ["#b22422", "#d63c36", "#701414"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_azure",        ["#1f509c", "#3872c8", "#123062"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_vert",         ["#24703e", "#389456", "#144626"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_sable",        ["#22222a", "#3a3a44", "#101016"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_purpure",      ["#682476", "#8e3aa0", "#40144a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_fringe",       ["#d8a82e", "#f6d668", "#9a7416"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# Noble Metals: Chased Royal Gold, Burnished Silver Nef, Hammered Copper Pots & Wrought Iron
	[&"royal_gold",       ["#e0b02c", "#ffe066", "#a27814"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"silver_nef",       ["#cfd6de", "#f4f8fc", "#8e96a2"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"copper_pan",       ["#cc6834", "#f49256", "#8c401c"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"wrought_iron",     ["#2a2e36", "#424854", "#181b22"], 0.0, false, VoxelPalette.Surface.METAL],
	# Rich Banquet Woods & Veined Marble Pastry Dresser
	[&"walnut",           ["#4c301e", "#66422a", "#341e12"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"cedar_chest",      ["#7e4426", "#9c5834", "#5a2e18"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"marble_counter",   ["#ece8df", "#ffffff", "#c8c2b6"], 0.0, false, VoxelPalette.Surface.STONE],
	# Sugar-Castle Subtlety, Caramelized Gold, Cane-Sugar Cones & Narwhal Ivory
	[&"sugar_ivory",      ["#faf4e6", "#ffffff", "#e0d6be"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"caramel_gold",     ["#d88c22", "#f6b440", "#9c5e10"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"narwhal_ivory",    ["#f2e8ce", "#fff9e8", "#cabca0"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"bezoar_stone",     ["#567838", "#7ea452", "#344e20"], 0.0, false, VoxelPalette.Surface.GLASS],
	# Feast Meats, Pie Crusts, Ruby Hippocras Wine & Glass Vessels
	[&"roast_boar_gold",  ["#a84e1e", "#cf6c30", "#723010"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"pie_crust",        ["#d49c48", "#ecc06c", "#a47228"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"ruby_wine",        ["#8a1026", "#c21e3a", "#520816"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"glass_crystal",    ["#cce6f2", "#f2fbff", "#96bdd0"], 0.0, false, VoxelPalette.Surface.GLASS],
	# Exotic Levantine Spices & Kitchen Herbs
	[&"saffron_crimson",  ["#d42c16", "#f85224", "#98180a"], 0.0, false, VoxelPalette.Surface.LEAF],
	[&"clove_umber",      ["#462418", "#623624", "#2c140c"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"cinnamon_bark",    ["#9c4e24", "#bc6634", "#6e3214"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"nutmeg_ochre",     ["#c28636", "#dea44c", "#8e5c1e"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"culinary_herb",    ["#347434", "#4e984c", "#204e20"], 0.0, false, VoxelPalette.Surface.LEAF],
	[&"garlic_bulb",      ["#efeae0", "#ffffff", "#cfc6b6"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"beeswax_taper",    ["#faf2d8", "#fffdf0", "#dfd2ae"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"wax_seal_red",     ["#aa1a1c", "#d62c2e", "#6c0e10"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"steam_wisp",       ["#e8eef4", "#f8fcff", "#c4d0da"], 0.0, false, VoxelPalette.Surface.MATTE],
	[&"soot_char",        ["#221e20", "#342e32", "#121012"], 0.0, false, VoxelPalette.Surface.MATTE],
	# Warm Glowing Beeswax Candle Flames & Blazing Kitchen Hearth Coals (NEVER cloth!)
	[&"candle_flame_glow",["#fff4a4", "#ffd252", "#ffa424"], 0.0, true,  VoxelPalette.Surface.MATTE],
	[&"hearth_ember_glow",["#ff5c14", "#ff9624", "#ffda5c"], 0.0, true,  VoxelPalette.Surface.MATTE],
	[&"hearth_flame_glow",["#ffaa22", "#ffe064", "#ff6814"], 0.0, true,  VoxelPalette.Surface.MATTE],
]


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ASSEMBLIES:
		return sn
	return &"great_hall_royal_high_table_dais"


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
## combining M4BiomeData masonry/timber with gilded silver Nef, Sugar-Castle, Levantine spices,
## narwhal ivory, emerald bezoar, ruby Hippocras & STYLE_RULES §3.4 matte cloths.
static func banquet_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("banquets_" + String(valid_b))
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
			if dst_entries.size() >= 60:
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

	for item: Array in _BANQUET_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	# Guarantee essential structural fallback groups across every biome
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
	if not compact.groups.has(&"brick"):
		compact.register_group(&"brick", ["#984228", "#b45234", "#74301c"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"slate"):
		compact.register_group(&"slate", ["#444a54", "#343942"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"whitewash"):
		compact.register_group(&"whitewash", ["#efe7d4", "#ddd2bc"], 0.0, false, VoxelPalette.Surface.STONE)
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

	prof.palette = compact
	return prof


## Audits every cloth/linen/velvet/silk/carpet/banner/vellum group in `pal` for strict STYLE_RULES §3.4 compliance.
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


static func _resolve_royal_arms(spec: Dictionary, ctx: Dictionary, p_seed: int) -> Dictionary:
	var raw_arms: Variant = spec.get("arms", ctx.get("arms", null))
	if raw_arms is Dictionary and not (raw_arms as Dictionary).is_empty():
		var val := HeraldryGenerator.validate_arms(raw_arms as Dictionary)
		if bool(val.get("rule_of_tincture_ok", false)):
			return (raw_arms as Dictionary).duplicate(true)
	var opts := {
		"entity_name": String(spec.get("hall_name", "Royal Court of Aethelgard")),
		"division": String(spec.get("division", "quarterly")),
		"field_primary": String(spec.get("field_primary", "gules")),
		"field_secondary": String(spec.get("field_secondary", "azure")),
		"charge": String(spec.get("charge", "crown")),
		"charge_tincture": String(spec.get("charge_tincture", "or")),
		"data_dir": str(ctx.get("data_dir", "")),
	}
	return HeraldryGenerator.generate_arms(p_seed, p_seed ^ 0x5B4A, "imperial", opts)


## Pure deterministic planner for all 4 medieval royal banquet, kitchen hearth, spicery & ewery dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"great_hall_royal_high_table_dais"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 8801))), 8801)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(132, 78, 112))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	var hearth_lit := bool(spec.get("hearth_lit", ctx.get("hearth_lit", true)))
	var steam_active := bool(spec.get("steam_active", ctx.get("steam_active", true)))
	var arms := _resolve_royal_arms(spec, ctx, p_seed)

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


## Builds the planned royal banquet diorama into `world` anchored at `origin`.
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
	var prof := banquet_profile(biome, &"", str(norm.get("data_dir", "")))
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
		var st := _BanquetBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _BanquetBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _BanquetBuildState) -> void:
	match aid:
		&"great_hall_royal_high_table_dais":
			_build_great_hall_royal_high_table_dais(st)
		&"great_kitchen_hearth_and_rotisserie":
			_build_great_kitchen_hearth_and_rotisserie(st)
		&"exotic_spicery_guild_and_assay_vault":
			_build_exotic_spicery_guild_and_assay_vault(st)
		&"cupbearers_ewery_and_bezoar_sideboard":
			_build_cupbearers_ewery_and_bezoar_sideboard(st)


# ===================================================================== Shared Heraldic Tapestries & Grounded Props

static func _tincture_to_cloth_group(tincture: String) -> StringName:
	var spec: Dictionary = HeraldryGenerator.TINCTURE_SPEC.get(tincture.to_lower(), HeraldryGenerator.TINCTURE_SPEC["gules"])
	return spec["palette_group"]


## Paints a grounded matte non-swaying STYLE_RULES §3.4 HeraldryGenerator royal tapestry anchored to wall (`z_plane - 1`).
static func _paint_royal_tapestry(
	st: _BanquetBuildState,
	x0: int,
	y_bot: int,
	w: int,
	h: int,
	z_plane: int,
	arms: Dictionary
) -> void:
	var div := String(arms.get("division", "quarterly")).to_lower()
	var f1 := String(arms.get("field_primary", "gules")).to_lower()
	var f2 := String(arms.get("field_secondary", "azure")).to_lower()
	var ch := String(arms.get("charge", "crown")).to_lower()
	var ct := String(arms.get("charge_tincture", "or")).to_lower()

	var g1 := _tincture_to_cloth_group(f1)
	var g2 := _tincture_to_cloth_group(f2)
	var gc := _tincture_to_cloth_group(ct)

	# Gilded tapestry rod & wrought-iron wall mounts anchored cleanly into masonry at z_plane - 1
	st.fill_box_g(Vector3i(x0 - 2, y_bot + h, z_plane - 1), Vector3i(x0 + w + 1, y_bot + h + 1, z_plane), &"royal_gold", 1)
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

				var dx := lx - cx
				var dy := ly - cy
				var r2 := dx * dx + dy * dy
				var on_charge := false
				if ch == "crown":
					on_charge = (dy >= -3 and dy <= 0 and absi(dx) <= 5) \
						or (dy >= 1 and dy <= 4 and (absi(dx) <= 1 or absi(absi(dx) - 4) <= 1))
				elif ch in ["tower", "cross"]:
					on_charge = (absi(dx) <= 2 and absi(dy) <= 6) or (dy >= 4 and dy <= 6 and absi(dx) <= 4 and ((dx & 1) == 0))
				elif ch in ["star", "crescent"]:
					on_charge = (r2 <= 10) or ((absi(dx) <= 1 or absi(dy) <= 1 or absi(absi(dx) - absi(dy)) <= 1) and r2 <= 28)
				else:
					on_charge = (r2 <= 15) or (absi(dx) <= 2 and dy >= -5 and dy <= 5)
				if on_charge:
					grp = gc

			var sh := 1 if (ly == h - 2 or lx == 1) else (2 if ly == 1 else 0)
			st.put_g(x0 + lx, y_bot + ly, z_plane - 1, grp, 2)
			st.put_g(x0 + lx, y_bot + ly, z_plane, grp, sh)


## Builds a grounded 6-connected rising steam or fragrant roast smoke wisp anchored cleanly to `base_pt`.
static func _build_plume(
	st: _BanquetBuildState,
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
		var swirl := int(round(sin(t * 5.0) * 1.4))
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


## Builds a golden banquet goblet or chalice filled with ruby spiced Hippocras wine.
static func _build_wine_goblet(st: _BanquetBuildState, cx: int, y_base: int, cz: int, gold: bool = true) -> void:
	var mgrp := &"royal_gold" if gold else &"silver_nef"
	st.fill_box_g(Vector3i(cx - 1, y_base, cz - 1), Vector3i(cx + 1, y_base, cz + 1), mgrp, 0)
	st.put_g(cx, y_base + 1, cz, mgrp, 1)
	st.put_g(cx, y_base + 2, cz, mgrp, 1)
	st.fill_box_g(Vector3i(cx - 1, y_base + 3, cz - 1), Vector3i(cx + 1, y_base + 5, cz + 1), mgrp, 1)
	st.put_g(cx, y_base + 5, cz, &"ruby_wine", 1)


## Builds a tall chased gold or silver drinking ewer with spout, curved handle & ruby wine sheen.
static func _build_ewer(st: _BanquetBuildState, cx: int, y_base: int, cz: int, h: int = 11, mgrp: StringName = &"royal_gold") -> void:
	for dy in range(h):
		var r := 2
		if dy == 0:
			r = 2
		elif dy <= 2:
			r = 1
		elif dy <= h - 4:
			r = 3
		else:
			r = 1
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if dx * dx + dz * dz <= r * r + 1:
					var sh := 1 if (dx >= 0 and dz >= 0) else (2 if dz < 0 else 0)
					st.put_g(cx + dx, y_base + dy, cz + dz, mgrp, sh)
	# Spout (+X) & arched handle (-X)
	st.line6_g(Vector3i(cx + 1, y_base + h - 2, cz), Vector3i(cx + 3, y_base + h, cz), mgrp, 1)
	st.line6_g(Vector3i(cx - 2, y_base + h - 2, cz), Vector3i(cx - 4, y_base + h - 4, cz), mgrp, 0)
	st.line6_g(Vector3i(cx - 4, y_base + h - 4, cz), Vector3i(cx - 3, y_base + 4, cz), mgrp, 0)
	st.put_g(cx, y_base + h - 1, cz, &"ruby_wine", 1)


## Builds a conical white Levantine refined cane-sugar loaf wrapped at base in blue paper (`spicery_silk` matte §3.4!).
static func _build_sugar_cone(st: _BanquetBuildState, cx: int, y_base: int, cz: int, h: int = 10, max_r: int = 3) -> void:
	for dy in range(h):
		var t := float(dy) / float(maxi(1, h - 1))
		var r := maxi(0, int(round(float(max_r) * (1.0 - t * 0.88))))
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if dx * dx + dz * dz <= r * r + 1:
					var grp := &"spicery_silk" if dy <= 2 else &"sugar_ivory"
					var sh := 1 if (dy >= h - 3 or dz > 0) else 0
					st.put_g(cx + dx, y_base + dy, cz + dz, grp, sh)


## Builds a tall brass floor candelabra with 3 glowing ivory beeswax tapers (`candle_flame_glow`).
static func _build_candelabra(st: _BanquetBuildState, cx: int, y_base: int, cz: int, h: int = 24) -> void:
	st.fill_box_g(Vector3i(cx - 2, y_base, cz - 2), Vector3i(cx + 2, y_base + 1, cz + 2), &"royal_gold", 0)
	st.fill_box_g(Vector3i(cx - 1, y_base + 2, cz - 1), Vector3i(cx + 1, y_base + 3, cz + 1), &"royal_gold", 1)
	st.fill_box_g(Vector3i(cx, y_base + 4, cz), Vector3i(cx, y_base + h, cz), &"royal_gold", 1)
	# Crossbar arms for 3 tapers
	st.fill_box_g(Vector3i(cx - 4, y_base + h - 2, cz), Vector3i(cx + 4, y_base + h - 2, cz), &"royal_gold", 1)
	for ox in [-4, 0, 4]:
		var th := 6 if ox == 0 else 5
		st.fill_box_g(Vector3i(cx + ox - 1, y_base + h - 1, cz - 1), Vector3i(cx + ox + 1, y_base + h - 1, cz + 1), &"royal_gold", 0)
		st.fill_box_g(Vector3i(cx + ox, y_base + h, cz), Vector3i(cx + ox, y_base + h + th, cz), &"beeswax_taper", 1)
		st.put_g(cx + ox, y_base + h + th + 1, cz, &"candle_flame_glow", 0)
		st.put_g(cx + ox, y_base + h + th + 2, cz, &"candle_flame_glow", 1)


# ===================================================================== Diorama 1: Great Hall Royal High Table Dais

static func _build_great_hall_royal_high_table_dais(st: _BanquetBuildState) -> void:
	var arms: Dictionary = st.plan.get("arms", {})

	# 1. Ground pad: polished checkered limestone & dark slate Great Hall floor with matte crimson approach runner (§3.4!)
	st.fill_ground_pad(&"ashlar")
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			if lx >= 48 and lx <= 84 and lz >= 64 and lz <= 108:
				var is_edge := (lx <= 50 or lx >= 82)
				st.put_g(lx, -1, lz, &"her_fringe" if is_edge else &"royal_carpet", 1 if (lz % 4 == 0) else 0)
			else:
				var pat := ((lx / 6) + (lz / 6)) % 2
				st.put_g(lx, -1, lz, &"ashlar" if pat == 0 else &"slate", (lx + lz) % 2)

	# 2. Raised 2-Step Stone & Oak Royal Dais (`x=14..118, z=16..74, y=0..5`) draped in crimson dais carpet!
	st.fill_box_g(Vector3i(12, 0, 16), Vector3i(120, 2, 76), &"ashlar")
	st.fill_box_g(Vector3i(16, 3, 16), Vector3i(116, 5, 71), &"ashlar")
	st.fill_box_g(Vector3i(20, 5, 20), Vector3i(112, 5, 68), &"royal_carpet", 0)
	st.fill_box_g(Vector3i(20, 5, 67), Vector3i(112, 5, 68), &"her_fringe", 1)

	# 3. Soaring Gothic Stone Great Hall Back Wall (`z=8..16, x=8..124, y=0..68`) + Side Piers + Hammer-Beam Trusses!
	st.fill_box_g(Vector3i(8, 0, 8), Vector3i(124, 68, 15), &"ashlar")
	# Gothic stone wall pilasters & side gallery piers (grounded y=0..68)
	for px in [8, 36, 92, 120]:
		st.fill_box_g(Vector3i(px, 0, 8), Vector3i(px + 4, 68, 18), &"dstone")
	st.fill_box_g(Vector3i(8, 0, 16), Vector3i(13, 66, 86), &"ashlar")
	st.fill_box_g(Vector3i(119, 0, 16), Vector3i(124, 66, 86), &"ashlar")
	# Rich dark walnut Great Hall wainscot paneling behind dais
	st.fill_timber_box(Vector3i(14, 6, 15), Vector3i(118, 26, 16), true, &"walnut")
	st.fill_timber_box(Vector3i(14, 26, 15), Vector3i(118, 27, 17), false, &"royal_gold")
	# Massive overhead oak hammer-beam ceiling trusses (`y=62..67`) anchored into side piers!
	st.fill_timber_box(Vector3i(8, 62, 16), Vector3i(124, 67, 22), false, &"doak")
	st.fill_timber_box(Vector3i(8, 62, 48), Vector3i(124, 67, 54), false, &"doak")
	st.fill_timber_box(Vector3i(8, 62, 80), Vector3i(124, 67, 86), false, &"doak")
	st.fill_timber_box(Vector3i(8, 62, 16), Vector3i(14, 67, 86), false, &"doak")
	st.fill_timber_box(Vector3i(118, 62, 16), Vector3i(124, 67, 86), false, &"doak")
	# Diagonal oak knee-braces supporting the central chandelier beam
	for side_x: int in [14, 118]:
		var dir: int = 1 if side_x == 14 else -1
		st.line6_g(Vector3i(side_x, 48, 51), Vector3i(side_x + dir * 14, 62, 51), &"oak", 1)
		st.line6_g(Vector3i(side_x, 49, 52), Vector3i(side_x + dir * 14, 63, 52), &"oak", 1)

	# 4. Royal Cloth of Estate Matte Crimson Canopy (`canopy_crimson` + `her_fringe` §3.4!) + Twin RoT Heraldic Tapestries!
	#    Center Cloth of Estate backdrop behind sovereign's throne (`x=52..80, y=26..60, z=16..17`) + projecting canopy valance (`z=16..34, y=56..60`)
	st.fill_box_g(Vector3i(52, 26, 16), Vector3i(80, 60, 17), &"canopy_crimson", 0)
	st.fill_box_g(Vector3i(51, 56, 16), Vector3i(81, 61, 34), &"canopy_crimson", 1)
	st.fill_box_g(Vector3i(51, 55, 16), Vector3i(81, 56, 35), &"her_fringe", 1)
	# Twin Royal Coat-of-Arms Tapestries (`HeraldryGenerator` 100% Rule-of-Tincture!) flanking the Canopy
	_paint_royal_tapestry(st, 18, 30, 22, 28, 17, arms)
	_paint_royal_tapestry(st, 92, 30, 22, 28, 17, arms)

	# Carved Oak & Gold Sovereign Throne centered beneath the Royal Canopy (`x=58..74, z=21..33, y=6..30`)
	st.fill_timber_box(Vector3i(59, 6, 22), Vector3i(73, 14, 32), false, &"walnut")
	st.fill_box_g(Vector3i(61, 14, 24), Vector3i(71, 15, 31), &"canopy_crimson", 1)
	st.fill_timber_box(Vector3i(59, 14, 22), Vector3i(73, 32, 24), true, &"walnut")
	st.fill_box_g(Vector3i(61, 16, 25), Vector3i(71, 29, 25), &"canopy_crimson", 0)
	st.fill_box_g(Vector3i(62, 32, 22), Vector3i(70, 35, 24), &"royal_gold", 1)
	# Flanking Noble Guest Chairs on the Dais
	for gx in [32, 92]:
		st.fill_timber_box(Vector3i(gx, 6, 24), Vector3i(gx + 10, 13, 32), false, &"oak")
		st.fill_timber_box(Vector3i(gx, 13, 24), Vector3i(gx + 10, 25, 25), true, &"oak")
		st.fill_box_g(Vector3i(gx + 1, 13, 26), Vector3i(gx + 9, 14, 31), &"spicery_silk", 0)

	# 5. HERO HIGH TABLE DRAPED IN PLEATED IVORY DAMASK LINEN (`x=22..110, z=43..61, y=6..19`, matte §3.4!)
	st.fill_timber_box(Vector3i(24, 6, 45), Vector3i(108, 17, 59), false, &"oak")
	# Pleated white banquet linen tablecloth falling cleanly to dais floor (`y=6..19`)
	for ly in range(6, 20):
		for lx in range(22, 111):
			var pleat := 1 if (lx % 4 == 0) else (2 if (lx % 4 == 2) else 0)
			if ly == 19:
				for lz in range(43, 62):
					st.put_g(lx, ly, lz, &"banquet_linen", 1 if (lz > 52) else 0)
			else:
				st.put_g(lx, ly, 61, &"banquet_linen", pleat)
				st.put_g(lx, ly, 43, &"banquet_linen", pleat)
				if ly == 7:
					st.put_g(lx, ly, 61, &"her_fringe", 1)
	for ly in range(6, 19):
		for lz in range(43, 62):
			st.put_g(22, ly, lz, &"banquet_linen", 0)
			st.put_g(110, ly, lz, &"banquet_linen", 0)

	# 6. HERO CENTERPIECE A (LEFT-CENTER): GILDED SHIP-SHAPED SILVER NEF SALT-CELLAR (`cx=42, cz=52, y=20..38`)!
	var ncx := 42
	var ncz := 52
	# Ornate gold pedestal foot & stem (`y=20..24`)
	st.fill_box_g(Vector3i(ncx - 4, 20, ncz - 3), Vector3i(ncx + 4, 21, ncz + 3), &"royal_gold", 1)
	st.fill_box_g(Vector3i(ncx - 2, 22, ncz - 2), Vector3i(ncx + 2, 24, ncz + 2), &"royal_gold", 0)
	# Sweeping Silver Cog Ship Hull (`x=ncx-10..ncx+10, y=25..30`) with golden gunwale trim & white salt mound inside!
	for dy in range(6):
		var hx := 7 + dy
		var hz := 3 + (dy / 2)
		for dx in range(-hx, hx + 1):
			for dz in range(-hz, hz + 1):
				var is_shell := (absi(dx) >= hx - 1 or absi(dz) >= hz or dy == 0)
				if is_shell:
					var grp := &"royal_gold" if (dy == 5 or absi(dx) == hx) else &"silver_nef"
					st.put_g(ncx + dx, 25 + dy, ncz + dz, grp, 1 if dz > 0 else 0)
				elif dy <= 4:
					st.put_g(ncx + dx, 25 + dy, ncz + dz, &"sugar_ivory", 1)
	# Raised Forecastle & Sterncastle gold turrets
	st.fill_box_g(Vector3i(ncx - 11, 29, ncz - 3), Vector3i(ncx - 8, 32, ncz + 3), &"royal_gold", 1)
	st.fill_box_g(Vector3i(ncx + 8, 29, ncz - 3), Vector3i(ncx + 11, 32, ncz + 3), &"royal_gold", 1)
	# Twin Gilded Masts & Curved Silver-Gold Sails (`y=30..41`)
	st.fill_box_g(Vector3i(ncx, 29, ncz), Vector3i(ncx, 41, ncz), &"royal_gold", 1)
	st.fill_box_g(Vector3i(ncx - 4, 33, ncz + 1), Vector3i(ncx + 4, 39, ncz + 1), &"silver_nef", 1)
	st.fill_box_g(Vector3i(ncx - 4, 36, ncz + 2), Vector3i(ncx + 4, 37, ncz + 2), &"her_gules", 1)
	st.put_g(ncx, 42, ncz, &"her_gules", 1)
	st.put_g(ncx + 1, 42, ncz, &"her_gules", 1)

	# 7. HERO CENTERPIECE B (RIGHT-CENTER): SCULPTED HERALDIC SUGAR-CASTLE SUBTLETY ENTREMET (`cx=86, cz=52, y=20..44`)!
	var scx := 86
	var scz := 52
	# Caramelized golden sugar platter base (`y=20..21`)
	st.fill_box_g(Vector3i(scx - 12, 20, scz - 7), Vector3i(scx + 12, 21, scz + 7), &"caramel_gold", 1)
	# Ivory-Sugar Curtain Walls with Gilded Caramel Crenellations (`y=22..30`)
	for dx in range(-10, 11):
		for dz in range(-5, 6):
			var on_wall := (absi(dx) == 10 or absi(dz) == 5)
			if on_wall:
				for dy in range(22, 30):
					if dy == 29 and ((dx + dz) & 1) == 0:
						st.put_g(scx + dx, dy, scz + dz, &"caramel_gold", 1)
					elif dy < 29:
						st.put_g(scx + dx, dy, scz + dz, &"sugar_ivory", 1 if dz > 0 else 0)
	# Gatehouse arch on front face (+Z) filled with caramelized amber portcullis
	st.fill_box_g(Vector3i(scx - 2, 22, scz + 5), Vector3i(scx + 2, 27, scz + 5), &"caramel_gold", 2)
	# 4 Corner Sugar-Castle Turrets (`y=22..37`) with Crimson & Gold Spun-Sugar Conical Roofs!
	for tx_off: int in [-10, 10]:
		for tz_off: int in [-5, 5]:
			var tx: int = scx + tx_off
			var tz: int = scz + tz_off
			st.fill_box_g(Vector3i(tx - 2, 22, tz - 2), Vector3i(tx + 2, 34, tz + 2), &"sugar_ivory", 1)
			st.fill_box_g(Vector3i(tx - 2, 34, tz - 2), Vector3i(tx + 2, 35, tz + 2), &"caramel_gold", 1)
			st.fill_box_g(Vector3i(tx - 1, 36, tz - 1), Vector3i(tx + 1, 37, tz + 1), &"her_gules", 1)
			st.put_g(tx, 38, tz, &"royal_gold", 1)
	# Towering Central Sugar-Castle Keep (`y=22..43`) flying miniature royal pennant!
	st.fill_box_g(Vector3i(scx - 4, 22, scz - 3), Vector3i(scx + 4, 39, scz + 3), &"sugar_ivory", 1)
	st.fill_box_g(Vector3i(scx - 4, 38, scz - 3), Vector3i(scx + 4, 39, scz + 3), &"royal_gold", 1)
	st.fill_box_g(Vector3i(scx - 2, 40, scz - 2), Vector3i(scx + 2, 42, scz + 2), &"caramel_gold", 1)
	st.fill_box_g(Vector3i(scx, 42, scz), Vector3i(scx, 46, scz), &"royal_gold", 1)
	st.fill_box_g(Vector3i(scx + 1, 44, scz), Vector3i(scx + 4, 46, scz), &"her_gules", 1)

	# 8. HERO CENTER PLATTER: ROASTED GOLDEN WILD BOAR ON SILVER TRENCHER (`cx=64, cz=52, y=20..27`) + RUBY GOBLETS!
	st.fill_box_g(Vector3i(58, 20, 47), Vector3i(70, 20, 57), &"silver_nef", 1)
	st.fill_box_g(Vector3i(60, 21, 49), Vector3i(68, 25, 55), &"roast_boar_gold", 1)
	st.fill_box_g(Vector3i(61, 26, 50), Vector3i(67, 26, 54), &"roast_boar_gold", 0)
	# Boar snout (+Z) with red apple garnish & ivory tusks + rosemary green garnish
	st.fill_box_g(Vector3i(62, 22, 56), Vector3i(66, 24, 57), &"roast_boar_gold", 0)
	st.put_g(64, 22, 58, &"wax_seal_red", 1)
	st.put_g(62, 23, 58, &"narwhal_ivory", 1)
	st.put_g(66, 23, 58, &"narwhal_ivory", 1)
	for hx in [59, 69]:
		st.fill_box_g(Vector3i(hx, 21, 49), Vector3i(hx, 21, 55), &"culinary_herb", 1)
	# Spiced Herring Pie (`x=25..31`) & Golden Ruby-Wine Goblets & Ewers flanking High Table!
	st.fill_box_g(Vector3i(25, 20, 49), Vector3i(31, 22, 55), &"pie_crust", 1)
	st.fill_box_g(Vector3i(26, 23, 50), Vector3i(30, 23, 54), &"pie_crust", 0)
	for gpos in [[28, 58], [55, 57], [73, 57], [103, 54]]:
		_build_wine_goblet(st, int(gpos[0]), 20, int(gpos[1]), true)
	_build_ewer(st, 104, 20, 48, 10, &"royal_gold")

	# 9. OVERHEAD WROUGHT-IRON & BEESWAX RING CHANDELIERS (100% 6-connected to overhead beam y=62!)
	for ch_x: int in [44, 88]:
		st.fill_box_g(Vector3i(ch_x, 47, 51), Vector3i(ch_x, 62, 51), &"wrought_iron", 1)
		var cr := 9
		for dx in range(-cr, cr + 1):
			for dz in range(-cr, cr + 1):
				var d2 := dx * dx + dz * dz
				if d2 >= 62 and d2 <= 86:
					st.put_g(ch_x + dx, 47, 51 + dz, &"wrought_iron", 1)
					st.put_g(ch_x + dx, 48, 51 + dz, &"royal_gold", 0)
		for sp_i in range(4):
			var ang := float(sp_i) * PI * 0.5
			var ex: int = ch_x + int(round(cos(ang) * float(cr)))
			var ez: int = 51 + int(round(sin(ang) * float(cr)))
			st.line6_g(Vector3i(ch_x, 47, 51), Vector3i(ex, 47, ez), &"wrought_iron", 0)
		for ci in range(8):
			var ang := float(ci) * (TAU / 8.0)
			var tx: int = ch_x + int(round(cos(ang) * float(cr)))
			var tz: int = 51 + int(round(sin(ang) * float(cr)))
			st.fill_box_g(Vector3i(tx, 49, tz), Vector3i(tx, 52, tz), &"beeswax_taper", 1)
			st.put_g(tx, 53, tz, &"candle_flame_glow", 0)
			st.put_g(tx, 54, tz, &"candle_flame_glow", 1)
		st.add_light(Vector3(float(st.origin.x + ch_x), float(st.origin.y + 46), float(st.origin.z + 52)), &"LANTERN", 2.2, 16.0)

	# Flanking Tall Brass Floor Candelabras on Great Hall Floor Steps
	_build_candelabra(st, 22, 0, 82, 24)
	_build_candelabra(st, 110, 0, 82, 24)
	st.add_light(Vector3(float(st.origin.x + 22), float(st.origin.y + 26), float(st.origin.z + 82)), &"LANTERN", 1.5, 13.0)
	st.add_light(Vector3(float(st.origin.x + 110), float(st.origin.y + 26), float(st.origin.z + 82)), &"LANTERN", 1.5, 13.0)

	st.door_world_pos = st.wp(66, 0, 106)
	st.walk_start_world = st.wp(66, 0, 102)
	st.walk_target_world = st.wp(66, 6, 68)
	st.walk_waypoints_world = [st.wp(66, 0, 102), st.wp(66, 0, 80), st.wp(66, 6, 68)]
	st.anchors["silver_nef"] = st.wp(42, 26, 52)
	st.anchors["sugar_castle_subtlety"] = st.wp(86, 28, 52)
	st.anchors["high_table_boar"] = st.wp(64, 24, 52)
	st.anchors["sovereign_throne"] = st.wp(66, 15, 28)
	st.interactables.append({"id": &"host_peace_banquet", "world_pos": st.wp(64, 24, 52), "stand_pos": st.wp(64, 6, 66), "label": "Convene 3-Remove Royal Peace Banquet"})
	st.interactables.append({"id": &"inspect_sugar_subtlety", "world_pos": st.wp(86, 28, 52), "stand_pos": st.wp(86, 6, 66), "label": "Admire Heraldic Sugar-Castle Subtlety"})


# ===================================================================== Diorama 2: Great Kitchen Hearth & Rotisserie

static func _build_great_kitchen_hearth_and_rotisserie(st: _BanquetBuildState) -> void:
	var hearth_lit := bool(st.plan.get("hearth_lit", true))
	var steam_active := bool(st.plan.get("steam_active", true))

	# 1. Ground pad: worn castle kitchen stone flagstones & brick hearth apron
	st.fill_ground_pad(&"cobble")
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			var in_apron := (lx >= 22 and lx <= 108 and lz >= 10 and lz <= 46)
			st.put_g(lx, -1, lz, &"brick" if in_apron else &"ashlar", (lx / 3 + lz / 3) % 3)

	# 2. Soaring Brick Castle Kitchen Hearth & Tapering Stone Chimney Hood (`x=22..108, z=8..32, y=0..74`)!
	st.fill_box_g(Vector3i(8, 0, 8), Vector3i(124, 60, 14), &"ashlar")
	st.fill_box_g(Vector3i(8, 0, 14), Vector3i(14, 60, 86), &"ashlar")
	st.fill_box_g(Vector3i(118, 0, 14), Vector3i(124, 60, 86), &"ashlar")
	# Heavy brick fireplace cheeks (`x=22..33` & `x=97..108`, `z=14..34`, `y=0..42`)
	st.fill_box_g(Vector3i(22, 0, 14), Vector3i(33, 42, 34), &"brick")
	st.fill_box_g(Vector3i(97, 0, 14), Vector3i(108, 42, 34), &"brick")
	# Soot-darkened arched fireback inside the great hearth (`x=34..96, z=14..18, y=0..40`)
	st.fill_box_g(Vector3i(34, 0, 14), Vector3i(96, 40, 17), &"brick", 2)
	st.fill_box_g(Vector3i(38, 8, 18), Vector3i(92, 36, 18), &"soot_char", 1)
	# Heavy Ashlar Stone Mantel Beam & Tapering Brick Chimney Hood (`y=38..74`)
	st.fill_box_g(Vector3i(20, 38, 14), Vector3i(110, 43, 37), &"ashlar", 1)
	for dy in range(0, 30):
		var inset := mini(18, (dy * 2) / 3)
		var zin := mini(12, dy / 3)
		st.fill_box_g(Vector3i(22 + inset, 44 + dy, 14), Vector3i(108 - inset, 44 + dy, 35 - zin), &"brick", (dy % 3))

	# 3. Blazing Oak-Log Firebed & Glowing Amber Coals (`x=36..94, z=19..30, y=0..9`)!
	st.fill_box_g(Vector3i(35, 0, 19), Vector3i(95, 2, 31), &"soot_char", 0)
	if hearth_lit:
		for lx in range(38, 92):
			for lz in range(20, 29):
				var hot_c := (lx >= 42 and lx <= 88 and lz >= 21 and lz <= 27)
				var h := 4 + ((lx * 3 + lz * 5) % 4) if hot_c else 2
				for ly in range(2, h + 1):
					var grp := &"hearth_flame_glow" if ly >= h - 1 else &"hearth_ember_glow"
					st.put_g(lx, ly, lz, grp, (lx + ly + lz) % 3)
		# Charred oak fire-logs resting across wrought-iron andirons
		st.fill_box_g(Vector3i(42, 3, 25), Vector3i(86, 5, 27), &"doak", 2)
		st.add_light(Vector3(float(st.origin.x + 65), float(st.origin.y + 18), float(st.origin.z + 36)), &"HEARTH", 2.8, 18.0)

	# 4. HERO CLOCKWORK IRON SPIT-JACK & TURNING GOLDEN WILD BOAR + RED-STAG VENISON (`x=34..98, z=30..34`)!
	#    Left iron spit-rack upright (`x=34..36`) & Right Geared Clockwork Spit-Jack Housing (`x=91..99, y=0..34`)!
	st.fill_box_g(Vector3i(34, 0, 30), Vector3i(36, 30, 33), &"wrought_iron", 1)
	st.fill_box_g(Vector3i(92, 0, 30), Vector3i(97, 34, 34), &"wrought_iron", 0)
	# Gleaming Brass Clockwork Gear Wheels on the Spit-Jack (`x=98, y=18..28`)
	for dy in range(-4, 5):
		for dz in range(-4, 5):
			var d2 := dy * dy + dz * dz
			if d2 >= 6 and d2 <= 18:
				st.put_g(98, 22 + dy, 32 + dz, &"royal_gold", 1 if ((dy + dz) & 1) == 0 else 0)
	# Twin heavy iron spit-rods spanning the roaring hearth (`y=15` lower stag venison, `y=24` upper whole boar!)
	st.fill_box_g(Vector3i(35, 15, 31), Vector3i(95, 15, 31), &"wrought_iron", 1)
	st.fill_box_g(Vector3i(35, 24, 31), Vector3i(95, 24, 31), &"wrought_iron", 1)
	# Upper Golden Basted Wild Boar on Spit (`x=46..78, y=20..28, z=28..34`)
	for lx in range(46, 79):
		var rx := absi(lx - 62)
		var rad := 4 if rx <= 9 else (3 if rx <= 13 else 2)
		for dy in range(-rad, rad + 1):
			for dz in range(-rad, rad + 1):
				if dy * dy + dz * dz <= rad * rad + 1:
					var sh := 1 if (dy > 0 and dz > 0) else (2 if dy < -2 else 0)
					st.put_g(lx, 24 + dy, 31 + dz, &"roast_boar_gold", sh)
	# Ivory boar tusks on left snout
	st.put_g(45, 23, 30, &"narwhal_ivory", 1)
	st.put_g(45, 23, 32, &"narwhal_ivory", 1)
	# Lower Spiced Red-Stag Venison Haunches (`x=50..82, y=12..18, z=29..33`)
	for lx in range(52, 80):
		var rx := absi(lx - 66)
		var rad := 3 if rx <= 8 else 2
		for dy in range(-rad, rad + 1):
			for dz in range(-rad, rad + 1):
				if dy * dy + dz * dz <= rad * rad:
					st.put_g(lx, 15 + dy, 31 + dz, &"roast_boar_gold", 1 if dz > 0 else 0)
	# Gleaming Copper Dripping-Pan catching golden jus under the turning spits (`x=44..84, z=29..35, y=0..4`)
	st.fill_box_g(Vector3i(44, 0, 29), Vector3i(84, 3, 35), &"copper_pan", 1)
	st.fill_box_g(Vector3i(46, 3, 30), Vector3i(82, 3, 34), &"caramel_gold", 1)

	# 5. HERO LEFT-FOREGROUND: BUBBLING 165°C COPPER SUGAR-CARAMELIZING PAN ON BRICK STOVE (`cx=36, cz=68`)!
	var pcx := 36
	var pcz := 68
	for dy in range(14):
		for dx in range(-12, 13):
			for dz in range(-12, 13):
				if dx * dx + dz * dz <= 148:
					if dz >= 6 and absi(dx) <= 4 and dy >= 1 and dy <= 6:
						if dy <= 3 and dz <= 10:
							st.put_g(pcx + dx, dy, pcz + dz, &"hearth_ember_glow" if hearth_lit else &"soot_char", (dx + dy) % 3)
					else:
						st.put_g(pcx + dx, dy, pcz + dz, &"brick", 1 if dz > 0 else 0)
	# Wide hammered copper confectioner's caramelizing pan (`y=14..21, r=11`) filled with 165°C molten amber caramel!
	for dy in range(14, 22):
		for dx in range(-11, 12):
			for dz in range(-11, 12):
				var d2 := dx * dx + dz * dz
				if d2 <= 124:
					if d2 >= 86 or dy == 14:
						st.put_g(pcx + dx, dy, pcz + dz, &"copper_pan", 1 if (dx > 0 and dz > 0) else 0)
					elif dy <= 19:
						st.put_g(pcx + dx, dy, pcz + dz, &"caramel_gold", 1 if (dy == 19 and ((dx + dz) & 1) == 0) else 0)
	# Wooden confectioner's caramel stirring paddle leaning cleanly into molten sugar (`6-connected`!)
	st.line6_g(Vector3i(pcx + 3, 18, pcz), Vector3i(pcx + 12, 32, pcz + 4), &"oak", 1)
	if steam_active:
		_build_plume(st, Vector3i(pcx - 4, 20, pcz - 2), 30, -3, -2, &"steam_wisp", 1)
	st.add_light(Vector3(float(st.origin.x + pcx), float(st.origin.y + 16), float(st.origin.z + pcz + 12)), &"HEARTH", 1.8, 12.0)

	# 6. HERO RIGHT-FOREGROUND: VEINED MARBLE PASTRY & SUGAR-SCULPTING DRESSER (`x=66..114, z=56..86, y=0..34`)!
	for lx in [68, 110]:
		for lz in [58, 82]:
			st.fill_timber_box(Vector3i(lx, 0, lz), Vector3i(lx + 3, 15, lz + 3), true, &"walnut")
	st.fill_timber_box(Vector3i(66, 13, 56), Vector3i(114, 15, 86), false, &"walnut")
	st.fill_box_g(Vector3i(66, 16, 56), Vector3i(114, 18, 86), &"marble_counter", 1)
	# Half-sculpted Miniature Sugar-Castle Turret Mold + White Sugar Cones + Spiced Herring Pies on Marble Counter!
	st.fill_box_g(Vector3i(72, 19, 62), Vector3i(82, 27, 72), &"sugar_ivory", 1)
	st.fill_box_g(Vector3i(73, 27, 63), Vector3i(81, 29, 71), &"caramel_gold", 1)
	st.fill_box_g(Vector3i(75, 30, 65), Vector3i(79, 34, 69), &"sugar_ivory", 1)
	st.put_g(77, 35, 67, &"royal_gold", 1)
	_build_sugar_cone(st, 90, 19, 64, 10, 3)
	_build_sugar_cone(st, 98, 19, 64, 9, 3)
	# Twin golden Spiced Herring Pies on brass baking sheets
	st.fill_box_g(Vector3i(88, 19, 74), Vector3i(98, 22, 82), &"pie_crust", 1)
	st.fill_box_g(Vector3i(102, 19, 74), Vector3i(111, 22, 82), &"pie_crust", 0)

	# 7. OVERHEAD OAK POT-RACK WITH HANGING COPPER POTS & BRAIDED GARLIC / HERBS (6-connected to walls!)
	st.fill_timber_box(Vector3i(14, 56, 56), Vector3i(118, 59, 60), false, &"doak")
	for px: int in [28, 44, 60, 76, 92, 106]:
		st.fill_box_g(Vector3i(px, 50, 58), Vector3i(px, 56, 58), &"wrought_iron", 1)
		if px % 32 == 12:
			# Braided white garlic & green culinary herbs hanging from rack
			st.fill_box_g(Vector3i(px - 1, 45, 57), Vector3i(px + 1, 50, 59), &"culinary_herb", 1)
			st.fill_box_g(Vector3i(px - 1, 46, 58), Vector3i(px + 1, 49, 59), &"garlic_bulb", 1)
		else:
			# Gleaming hanging hammered copper saucepans
			st.fill_box_g(Vector3i(px - 3, 46, 56), Vector3i(px + 3, 50, 60), &"copper_pan", 1)
			st.fill_box_g(Vector3i(px - 2, 47, 57), Vector3i(px + 2, 49, 59), &"copper_pan", 0)

	st.door_world_pos = st.wp(66, 0, 106)
	st.walk_start_world = st.wp(66, 0, 102)
	st.walk_target_world = st.wp(66, 0, 48)
	st.walk_waypoints_world = [st.wp(66, 0, 102), st.wp(54, 0, 72), st.wp(66, 0, 48)]
	st.anchors["spit_roast_hearth"] = st.wp(64, 24, 31)
	st.anchors["sugar_caramel_pan"] = st.wp(36, 19, 68)
	st.anchors["marble_pastry_dresser"] = st.wp(90, 20, 70)
	st.interactables.append({"id": &"roast_feast_boar", "world_pos": st.wp(64, 24, 31), "stand_pos": st.wp(64, 0, 46), "label": "Turn Clockwork Spit-Jack (180–200°C Roast)"})
	st.interactables.append({"id": &"sculpt_sugar_subtlety", "world_pos": st.wp(36, 19, 68), "stand_pos": st.wp(54, 0, 70), "label": "Caramelize Sugar-Castle Subtlety (165°C)"})


# ===================================================================== Diorama 3: Exotic Spicery Guild & Assay Vault

static func _build_exotic_spicery_guild_and_assay_vault(st: _BanquetBuildState) -> void:
	var arms: Dictionary = st.plan.get("arms", {})

	# 1. Ground pad: warm merchant guild limestone flagstones & woven Levantine hall rug (§3.4 matte!)
	st.fill_ground_pad(&"ashlar")
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			if lx >= 26 and lx <= 106 and lz >= 34 and lz <= 82:
				var is_b := (lx <= 28 or lx >= 104 or lz <= 36 or lz >= 80)
				st.put_g(lx, -1, lz, &"her_fringe" if is_b else &"spicery_silk", 1 if ((lx / 4 + lz / 4) % 2 == 0) else 0)
			else:
				st.put_g(lx, -1, lz, &"ashlar", (lx / 4 + lz / 4) % 3)

	# 2. Vaulted Stone Merchant Spicery Walls & Arched Timber Ceiling Beams (`z=8..16, y=0..64`)
	st.fill_box_g(Vector3i(8, 0, 8), Vector3i(124, 64, 15), &"ashlar")
	st.fill_box_g(Vector3i(8, 0, 15), Vector3i(14, 60, 88), &"ashlar")
	st.fill_box_g(Vector3i(118, 0, 15), Vector3i(124, 60, 88), &"ashlar")
	st.fill_timber_box(Vector3i(8, 56, 15), Vector3i(124, 61, 20), false, &"walnut")
	st.fill_timber_box(Vector3i(8, 56, 52), Vector3i(124, 61, 56), false, &"walnut")
	# Spicery Guild Coat-of-Arms Banner mounted high center-right
	_paint_royal_tapestry(st, 96, 30, 18, 22, 17, arms)

	# 3. HERO BACK WALL: TIERED CARVED WALNUT SPICE-DRAWER CABINETRY & SUGAR CONE DISPLAY (`x=18..90, z=16..28, y=0..48`)!
	st.fill_timber_box(Vector3i(18, 0, 16), Vector3i(90, 48, 26), true, &"walnut")
	# Carved shelf cornices with gilded brass trim
	for sy in [12, 24, 36, 47]:
		st.fill_timber_box(Vector3i(17, sy, 16), Vector3i(91, sy + 1, 29), false, &"oak")
		st.fill_box_g(Vector3i(17, sy + 1, 29), Vector3i(91, sy + 1, 29), &"royal_gold", 1)
	# Bottom Tier (y=2..11): Carved wooden apothecary spice drawers with brass handles
	for dx in range(21, 86, 9):
		st.fill_timber_box(Vector3i(dx, 2, 26), Vector3i(dx + 7, 10, 27), false, &"cedar_chest")
		st.fill_box_g(Vector3i(dx + 3, 6, 28), Vector3i(dx + 4, 6, 28), &"royal_gold", 1)
	# Second Tier (y=14..23): Open Spice Bins overflowing with Crimson Saffron, Cloves, Cinnamon & Nutmeg!
	var spice_bins := [
		[22, &"saffron_crimson"],
		[39, &"clove_umber"],
		[56, &"cinnamon_bark"],
		[73, &"nutmeg_ochre"],
	]
	for sb: Array in spice_bins:
		var bx := int(sb[0])
		var sgrp: StringName = sb[1]
		st.fill_timber_box(Vector3i(bx, 14, 24), Vector3i(bx + 13, 19, 28), false, &"oak")
		st.fill_box_g(Vector3i(bx + 1, 16, 25), Vector3i(bx + 12, 21, 27), sgrp, 1)
		st.fill_box_g(Vector3i(bx + 3, 22, 26), Vector3i(bx + 10, 22, 27), sgrp, 0)
	# Third Tier (y=26..35): Tall White Levantine Cane-Sugar Cones lined up proudly!
	for sx in [24, 34, 44, 54, 64, 74, 84]:
		_build_sugar_cone(st, sx, 26, 25, 9, 3)
	# Top Tier (y=38..46): Ceramic Apothecary Spice Jars & Copper Canisters
	for jx in [24, 36, 48, 60, 72, 84]:
		st.fill_box_g(Vector3i(jx - 2, 38, 23), Vector3i(jx + 2, 44, 27), &"copper_pan" if (jx % 24 == 0) else &"glass_crystal", 1)
		st.fill_box_g(Vector3i(jx - 1, 45, 24), Vector3i(jx + 1, 46, 26), &"royal_gold", 1)

	# 4. HERO CENTER COUNTER: PRECISION BRASS SPICE BALANCE SCALE, WOODEN MORTAR & SAFFRON ASSAY BEAKERS (`x=24..106, z=48..68`)!
	st.fill_timber_box(Vector3i(24, 0, 48), Vector3i(106, 15, 68), false, &"walnut")
	st.fill_timber_box(Vector3i(23, 15, 47), Vector3i(107, 16, 69), false, &"oak")
	# Matte silk assay cloth runner draped cleanly across the counter center (`spicery_silk` matte §3.4!)
	st.fill_box_g(Vector3i(48, 17, 48), Vector3i(84, 17, 68), &"spicery_silk", 1)
	st.fill_box_g(Vector3i(48, 8, 69), Vector3i(84, 17, 69), &"spicery_silk", 0)
	st.fill_box_g(Vector3i(48, 7, 69), Vector3i(84, 7, 69), &"her_fringe", 1)

	# Monumental Precision Brass Spice Balance Scale (`cx=66, cz=58, y=18..40`)!
	st.fill_box_g(Vector3i(61, 18, 54), Vector3i(71, 20, 62), &"royal_gold", 0)
	st.fill_box_g(Vector3i(65, 21, 57), Vector3i(67, 38, 59), &"royal_gold", 1)
	st.fill_box_g(Vector3i(50, 35, 58), Vector3i(82, 36, 58), &"royal_gold", 1)
	st.put_g(66, 39, 58, &"royal_gold", 1)
	# Twin hanging brass pans (6-connected by vertical iron/gold rods from beam y=35 down to y=24!)
	for side_x: int in [52, 80]:
		st.fill_box_g(Vector3i(side_x, 24, 58), Vector3i(side_x, 35, 58), &"wrought_iron", 1)
		st.fill_box_g(Vector3i(side_x - 4, 23, 55), Vector3i(side_x + 4, 24, 61), &"royal_gold", 1)
	# Left pan heaped with vivid crimson Levant saffron; Right pan holds calibrated brass dram weights!
	st.fill_box_g(Vector3i(50, 25, 56), Vector3i(54, 27, 60), &"saffron_crimson", 1)
	st.fill_box_g(Vector3i(78, 25, 56), Vector3i(82, 27, 60), &"copper_pan", 1)

	# Left Counter: Carved Oak & Brass Spice-Grinding Mortar & Pestle (`cx=36, cz=58, y=17..29`)
	for dy in range(9):
		var r := 4 if dy <= 1 else (5 if dy >= 5 else 4)
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= r * r + 1:
					if d2 >= (r - 1) * (r - 1) or dy <= 2:
						st.put_g(36 + dx, 17 + dy, 58 + dz, &"royal_gold" if dy == 8 else &"cedar_chest", 1 if dz > 0 else 0)
					elif dy <= 5:
						st.put_g(36 + dx, 17 + dy, 58 + dz, &"saffron_crimson", 0)
	st.line6_g(Vector3i(36, 22, 58), Vector3i(42, 31, 61), &"oak", 1)

	# Right Counter: Saffron Water-Steep Assay Glass Beakers & Open Spicery Charter Scroll (`vellum` §3.4!)
	for bx in [90, 99]:
		st.fill_box_g(Vector3i(bx - 2, 17, 54), Vector3i(bx + 2, 24, 58), &"glass_crystal", 1)
		var fill_g := &"caramel_gold" if bx == 90 else &"soot_char"
		st.fill_box_g(Vector3i(bx - 1, 18, 55), Vector3i(bx + 1, 22, 57), fill_g, 1)
	st.fill_box_g(Vector3i(88, 17, 61), Vector3i(104, 17, 67), &"vellum", 0)
	st.fill_box_g(Vector3i(99, 18, 63), Vector3i(102, 18, 66), &"wax_seal_red", 1)

	# 5. FOREGROUND: SILK-DRAPED LEVANT SHIPPING CHESTS, BURLAP SPICE SACKS & SUGAR CRATES (`z=78..98`)!
	#    Left iron-bound cedar Levant chest (`x=16..42, z=80..96`) draped in crimson & azure Levantine silk (§3.4 matte!)
	st.fill_timber_box(Vector3i(16, 0, 80), Vector3i(42, 14, 96), false, &"cedar_chest")
	st.fill_box_g(Vector3i(16, 13, 80), Vector3i(42, 15, 96), &"wrought_iron", 1)
	st.fill_box_g(Vector3i(20, 15, 81), Vector3i(38, 16, 97), &"canopy_crimson", 1)
	st.fill_box_g(Vector3i(20, 6, 97), Vector3i(38, 15, 97), &"canopy_crimson", 0)
	st.fill_box_g(Vector3i(20, 5, 97), Vector3i(38, 5, 97), &"her_fringe", 1)
	# Center open burlap sacks (`canvas` matte §3.4!) brimming with saffron & cinnamon
	for sk in [[52, &"saffron_crimson"], [66, &"cinnamon_bark"], [80, &"nutmeg_ochre"]]:
		var skx := int(sk[0])
		var skg: StringName = sk[1]
		st.fill_box_g(Vector3i(skx - 5, 0, 82), Vector3i(skx + 5, 11, 92), &"canvas", 0)
		st.fill_box_g(Vector3i(skx - 4, 10, 83), Vector3i(skx + 4, 13, 91), skg, 1)
	# Right shipping crate overflowing with tall white Levantine cane-sugar cones!
	st.fill_timber_box(Vector3i(92, 0, 80), Vector3i(116, 10, 96), false, &"oak")
	_build_sugar_cone(st, 98, 10, 88, 11, 3)
	_build_sugar_cone(st, 106, 10, 86, 12, 3)
	_build_sugar_cone(st, 111, 10, 91, 10, 3)

	st.add_light(Vector3(float(st.origin.x + 66), float(st.origin.y + 42), float(st.origin.z + 60)), &"LANTERN", 2.0, 16.0)
	st.door_world_pos = st.wp(66, 0, 106)
	st.walk_start_world = st.wp(66, 0, 102)
	st.walk_target_world = st.wp(66, 0, 72)
	st.walk_waypoints_world = [st.wp(66, 0, 102), st.wp(66, 0, 72), st.wp(46, 0, 72)]
	st.anchors["spice_balance_scale"] = st.wp(66, 30, 58)
	st.anchors["spice_drawer_wall"] = st.wp(54, 22, 26)
	st.anchors["levant_chests"] = st.wp(29, 15, 88)
	st.interactables.append({"id": &"audit_spicery_purity", "world_pos": st.wp(66, 26, 58), "stand_pos": st.wp(66, 0, 72), "label": "Weigh & Assay Levantine Saffron Purity"})


# ===================================================================== Diorama 4: Cupbearer's Ewery & Bezoar Sideboard

static func _build_cupbearers_ewery_and_bezoar_sideboard(st: _BanquetBuildState) -> void:
	var arms: Dictionary = st.plan.get("arms", {})

	# 1. Ground pad: polished Gothic castle ewery limestone floor & crimson carpet square (§3.4 matte!)
	st.fill_ground_pad(&"ashlar")
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			if lx >= 34 and lx <= 98 and lz >= 46 and lz <= 86:
				var is_edge := (lx <= 36 or lx >= 96 or lz <= 48 or lz >= 84)
				st.put_g(lx, -1, lz, &"her_fringe" if is_edge else &"royal_carpet", 0)
			else:
				st.put_g(lx, -1, lz, &"ashlar" if ((lx / 6 + lz / 6) % 2 == 0) else &"slate", 0)

	# 2. Arched Stone Royal Ewery Vault Wall & Gothic Ribbed Alcove (`z=8..16, y=0..64`)
	st.fill_box_g(Vector3i(8, 0, 8), Vector3i(124, 64, 15), &"ashlar")
	st.fill_box_g(Vector3i(8, 0, 15), Vector3i(14, 60, 88), &"ashlar")
	st.fill_box_g(Vector3i(118, 0, 15), Vector3i(124, 60, 88), &"ashlar")
	for px in [14, 114]:
		st.fill_box_g(Vector3i(px, 0, 15), Vector3i(px + 4, 60, 22), &"dstone")
	st.fill_box_g(Vector3i(14, 56, 15), Vector3i(118, 62, 22), &"dstone")
	# Twin Royal Tapestries flanking the Ewery Credenza
	_paint_royal_tapestry(st, 19, 32, 16, 22, 17, arms)
	_paint_royal_tapestry(st, 97, 32, 16, 22, 17, arms)

	# 3. HERO BACK PIECE: 3-TIERED CARVED OAK ROYAL CREDENZA BUFFET WITH GOLD EWERS & SILVER HIPPOCRAS JUGS (`x=36..96, z=17..35, y=0..46`)!
	#    Tier 1 Base (`y=0..16, z=17..35`), Tier 2 (`y=17..28, z=17..30`), Tier 3 (`y=29..38, z=17..25`)!
	st.fill_timber_box(Vector3i(36, 0, 17), Vector3i(96, 15, 35), false, &"walnut")
	st.fill_box_g(Vector3i(36, 16, 17), Vector3i(96, 16, 35), &"banquet_linen", 1)
	st.fill_box_g(Vector3i(36, 11, 36), Vector3i(96, 16, 36), &"canopy_crimson", 0)
	st.fill_box_g(Vector3i(36, 10, 36), Vector3i(96, 10, 36), &"her_fringe", 1)

	st.fill_timber_box(Vector3i(38, 17, 17), Vector3i(94, 27, 29), false, &"walnut")
	st.fill_box_g(Vector3i(38, 28, 17), Vector3i(94, 28, 29), &"banquet_linen", 1)
	st.fill_timber_box(Vector3i(42, 29, 17), Vector3i(90, 37, 24), false, &"walnut")
	st.fill_box_g(Vector3i(42, 38, 17), Vector3i(90, 38, 24), &"banquet_linen", 1)
	# Tiered gleaming chased-gold ewers, silver Hippocras jugs & golden wine goblets!
	for ex in [48, 66, 84]:
		_build_ewer(st, ex, 39, 21, 10, &"royal_gold")
	for sx in [44, 58, 74, 88]:
		_build_ewer(st, sx, 29, 25, 10, &"silver_nef")
	for gx: int in [44, 54, 66, 78, 88]:
		_build_wine_goblet(st, gx, 17, 32, gx % 12 == 6)

	# 4. HERO CENTERPIECE: GILDED BEZOAR & SPIRALED NARWHAL-HORN POISON-TASTING STAND (`x=42..90, z=52..72, y=0..42`)!
	st.fill_timber_box(Vector3i(42, 0, 52), Vector3i(90, 15, 72), false, &"walnut")
	st.fill_box_g(Vector3i(41, 16, 51), Vector3i(91, 16, 73), &"banquet_linen", 1)
	st.fill_box_g(Vector3i(41, 6, 73), Vector3i(91, 16, 73), &"canopy_crimson", 0)
	st.fill_box_g(Vector3i(41, 5, 73), Vector3i(91, 5, 73), &"her_fringe", 1)

	# Left Half of Assay Table: Spiraled Ivory Narwhal-Horn ("Unicorn Horn") Tasting Stand (`cx=54, cz=62, y=17..42`)!
	st.fill_box_g(Vector3i(49, 17, 57), Vector3i(59, 19, 67), &"royal_gold", 1)
	st.fill_box_g(Vector3i(51, 20, 59), Vector3i(57, 22, 65), &"royal_gold", 0)
	# Spiraled tapering ivory horn rising 20 voxels tall!
	for dy in range(20):
		var r := 2 if dy < 7 else (1 if dy < 15 else 0)
		var spiral_sh := 1 if ((dy % 3) == 0) else 0
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if dx * dx + dz * dz <= r * r + 1:
					var grp := &"royal_gold" if (dy == 6 or dy == 13) else &"narwhal_ivory"
					st.put_g(54 + dx, 23 + dy, 62 + dz, grp, spiral_sh)
	# Hanging silver-gilt tasting spoons mounted cleanly onto the gold collar (`y=29`)
	st.fill_box_g(Vector3i(50, 29, 62), Vector3i(58, 29, 62), &"royal_gold", 1)
	st.fill_box_g(Vector3i(50, 25, 62), Vector3i(50, 28, 62), &"silver_nef", 1)
	st.fill_box_g(Vector3i(58, 25, 62), Vector3i(58, 28, 62), &"silver_nef", 1)

	# Right Half of Assay Table: Gilded Claw-Mounted Emerald Bezoar Stone & Spiced Hippocras Assay Ewer (`cx=74, cz=62`)!
	st.fill_box_g(Vector3i(68, 17, 58), Vector3i(76, 19, 66), &"royal_gold", 1)
	st.fill_box_g(Vector3i(70, 20, 60), Vector3i(74, 22, 64), &"royal_gold", 0)
	# Glossy Bezoar Stone cradled inside gilded claws (`y=23..29`)
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			for dz in range(-3, 4):
				if dx * dx + dy * dy + dz * dz <= 10:
					var is_claw := (absi(dx) == 3 and dy <= 1) or (absi(dz) == 3 and dy <= 1)
					st.put_g(72 + dx, 26 + dy, 62 + dz, &"royal_gold" if is_claw else &"bezoar_stone", 1 if dy > 0 else 0)
	# Spiced Hippocras Assay Ewer & Ruby Tasting Cup beside Bezoar
	_build_ewer(st, 84, 17, 60, 11, &"silver_nef")
	_build_wine_goblet(st, 82, 17, 68, true)

	# 5. LEFT: SEALED IRON-BOUND ROYAL ASSAY CHEST (`x=14..32, z=66..86`) | RIGHT: CRIMSON-DRAPED STEWARD LECTERN (`x=98..116, z=66..86`)!
	st.fill_timber_box(Vector3i(15, 0, 68), Vector3i(33, 13, 84), false, &"walnut")
	st.fill_box_g(Vector3i(15, 12, 68), Vector3i(33, 14, 84), &"wrought_iron", 1)
	st.fill_box_g(Vector3i(22, 7, 85), Vector3i(26, 11, 85), &"royal_gold", 1)
	st.fill_box_g(Vector3i(23, 8, 86), Vector3i(25, 10, 86), &"wax_seal_red", 1)

	# Crimson-Draped Royal Steward Lectern (`x=98..114, z=68..84, y=0..30`, matte §3.4!)
	st.fill_timber_box(Vector3i(100, 0, 70), Vector3i(112, 2, 82), false, &"walnut")
	st.fill_timber_box(Vector3i(104, 3, 74), Vector3i(108, 22, 78), true, &"walnut")
	st.fill_timber_box(Vector3i(99, 22, 69), Vector3i(113, 25, 83), false, &"oak")
	st.fill_box_g(Vector3i(99, 14, 83), Vector3i(113, 25, 84), &"canopy_crimson", 1)
	st.fill_box_g(Vector3i(99, 13, 84), Vector3i(113, 13, 84), &"her_fringe", 1)
	# Illuminated Banquet Menu & Treason Warrant Scroll atop Lectern (`vellum` §3.4!)
	st.fill_box_g(Vector3i(101, 26, 71), Vector3i(111, 26, 81), &"vellum", 1)
	st.fill_box_g(Vector3i(107, 27, 77), Vector3i(109, 27, 79), &"wax_seal_red", 1)

	# Twin flanking candelabras bathing the Bezoar & Ewery in warm candlelight
	_build_candelabra(st, 26, 0, 44, 24)
	_build_candelabra(st, 106, 0, 44, 24)
	st.add_light(Vector3(float(st.origin.x + 66), float(st.origin.y + 36), float(st.origin.z + 62)), &"LANTERN", 2.0, 16.0)

	st.door_world_pos = st.wp(66, 0, 106)
	st.walk_start_world = st.wp(66, 0, 102)
	st.walk_target_world = st.wp(66, 0, 78)
	st.walk_waypoints_world = [st.wp(66, 0, 102), st.wp(66, 0, 78), st.wp(94, 0, 76)]
	st.anchors["bezoar_stand"] = st.wp(72, 26, 62)
	st.anchors["narwhal_horn_stand"] = st.wp(54, 30, 62)
	st.anchors["credenza_buffet"] = st.wp(66, 28, 28)
	st.interactables.append({"id": &"run_cupbearer_assay", "world_pos": st.wp(72, 26, 62), "stand_pos": st.wp(66, 0, 78), "label": "Assay Hippocras Ewer with Bezoar & Narwhal Horn"})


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

class _BanquetBuildState:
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

	func fill_ground_pad(surface_group := &"ashlar") -> void:
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"ashlar"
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
		res["hash"] = BanquetVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
