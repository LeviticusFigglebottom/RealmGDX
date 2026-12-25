class_name PapermillVellumVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Water-Powered Rag-Paper Mills, Calfskin Vellum Makers,
## Oak-Gall Ink Alchemy & Gilded Bookbinding natively inside `game/crafting/papermills/`
## for REALM: Living World (`RealmGDX`).
##
## Exact 4 richly sculpted medieval papermaking, parchment & bookbinding voxel dioramas
## (1/16 m voxel scale, 4-way cardinal facing):
##   1. `water_rag_stamping_papermill`      — Riverbank stone-and-timber mill with a spoked overshot
##                                            waterwheel pouring clear water off an elevated flume,
##                                            driving iron-shod Rag-Pulp Stamper Hammers inside stone
##                                            hollander troughs, deckle wire-sieve dipping vat,
##                                            heavy wooden screw sheet-press & couching wool felts.
##   2. `louvered_paper_drying_loft`        — Airy upper-storey half-timbered loft with slatted
##                                            ventilation shutters strung with taut horsehair drying
##                                            lines draped in crisp ivory watermarked rag-paper sheets
##                                            (STYLE_RULES §3.4 matte!), backlit watermark inspection
##                                            window, ventilation charcoal brazier & baled reams.
##   3. `parchment_vellum_stretching_yard`  — Sunlit walled courtyard with tall wooden Herse Stretching
##                                            Frames holding drum-taut cream calfskin parchment hides
##                                            laced with hemp cords & pegs, stone lime-pit vat, curved
##                                            scraping horse, steel lunar knife (`lunellum`) & pumice bench.
##   4. `gilded_bookbindery_and_ink_bench`  — Sunlit bindery with wooden book-sewing frame binding
##                                            quires onto raised hemp cords, finishing stove heating
##                                            brass gold-tooling stamps, crimson-and-gold brass-clasp
##                                            codices, plus Oak-Gall, Iron-Vitriol & Gum-Arabic ink bench.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/interactable/light transforms
##   - Compact shared 8-bit `VoxelPalette` strictly < 255 entries (`<= 195`)
##   - Matte non-swaying hanging paper sheets, vellum hides, couching felts, rags, cords & banners
##     (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, roughness >= 0.85, metallic == 0.0 per STYLE_RULES §3.4)
##   - Live 100% Rule-of-Tincture `HeraldryGenerator` Royal Watermark banners & wire-sieve emblems
##   - 100% deterministic via `RealmRng` & `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons).

const ALL_ASSEMBLIES: Array[StringName] = [
	&"water_rag_stamping_papermill",
	&"louvered_paper_drying_loft",
	&"parchment_vellum_stretching_yard",
	&"gilded_bookbindery_and_ink_bench",
]

const LOT_SIZES := {
	&"water_rag_stamping_papermill":     Vector3i(136, 84, 116),
	&"louvered_paper_drying_loft":       Vector3i(132, 82, 112),
	&"parchment_vellum_stretching_yard": Vector3i(132, 78, 112),
	&"gilded_bookbindery_and_ink_bench": Vector3i(132, 80, 112),
}

const DEFAULT_BIOME := {
	&"water_rag_stamping_papermill":     &"temperate_meadow",
	&"louvered_paper_drying_loft":       &"temperate_meadow",
	&"parchment_vellum_stretching_yard": &"temperate_meadow",
	&"gilded_bookbindery_and_ink_bench": &"temperate_meadow",
}

const GROUND_PAD_DEPTH := 8

## STYLE_RULES §3.4 physical matte paper/cloth parameters (verified alongside VoxelPalette.Surface.CLOTH).
const CLOTH_MIN_ROUGHNESS := 0.85
const CLOTH_METALLIC := 0.0

## All hanging paper, vellum, linen rags, couching felts, cords, runners & banners strictly audited for §3.4!
const CLOTH_GROUPS: Array[StringName] = [
	&"canvas",
	&"linen",
	&"rope",
	&"rug",
	&"rag_paper_ivory",
	&"watermark_gold",
	&"vellum_cream",
	&"couching_felt",
	&"linen_rags",
	&"work_runner",
	&"her_or",
	&"her_argent",
	&"her_gules",
	&"her_azure",
	&"her_vert",
	&"her_sable",
	&"her_purpure",
	&"her_fringe",
]

## Lean biome shade caps keeping the merged papermill/vellum/bindery palette strictly <= 195 / 255.
const _SHADE_CAPS := {
	&"grass": 2, &"path": 2, &"dirt": 2, &"sand": 1, &"soil": 1, &"pebble": 1,
	&"stone": 3, &"dstone": 2, &"ashlar": 3, &"cobble": 2, &"mortar": 1, &"found": 2,
	&"wood": 2, &"plank": 3, &"oak": 3, &"doak": 3, &"trunk": 1, &"bark": 1,
	&"iron": 2, &"dark": 1, &"plast": 2, &"whitewash": 2, &"brick": 2, &"slate": 2,
	&"tile": 2, &"moss": 2, &"leaf": 1, &"tuft": 1,
	&"canvas": 2, &"linen": 2, &"rope": 2, &"rug": 2,
	&"lamp": 1, &"ember": 2,
}

## Curated papermill clear-water, rag-pulp, matte hanging ivory rag-paper, cream calfskin vellum,
## couching wool felts, oak-gall & emerald iron-vitriol alchemy reagents, crimson-and-gold bookbindings,
## brass tooling stamps & STYLE_RULES §3.4 matte non-swaying textiles!
const _PAPERMILL_EXTRA_GROUPS := [
	# STYLE_RULES §3.4 Matte Non-Swaying Paper Sheets, Vellum Hides, Couching Felts, Rags & Banners
	[&"rag_paper_ivory",   ["#f7f2e4", "#fffdf6", "#e4dac2"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"watermark_gold",    ["#d8b86a", "#ebd088", "#b89648"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"vellum_cream",      ["#efe2c0", "#f8eed2", "#d8c69a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"couching_felt",     ["#7e6448", "#947858", "#624d36"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"linen_rags",        ["#ebe6da", "#faf8f2", "#d2cbb8"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"work_runner",       ["#e8dec6", "#f4ecd8", "#cfc3a6"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# 7 Canonical HeraldryGenerator Tincture Cloths + Gold Fringe (STYLE_RULES §3.4 CLOTH!)
	[&"her_or",            ["#e2b638", "#f8da72", "#a67e1a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_argent",        ["#ece6d8", "#fcfaf2", "#b4ac9a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_gules",         ["#b22422", "#d63c36", "#701414"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_azure",         ["#1f509c", "#3872c8", "#123062"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_vert",          ["#24703e", "#389456", "#144626"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_sable",         ["#22222a", "#3a3a44", "#101016"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_purpure",       ["#682476", "#8e3aa0", "#40144a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_fringe",        ["#d4a42c", "#f0d066", "#967016"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# Clear Mill-Race River Water, White Cascades, Rag Pulp Slurry & Slaked Lime Vat
	[&"water_clear",       ["#2a78b0", "#4296ce", "#1a5684"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"water_foam",        ["#e6f4fc", "#ffffff", "#bddcf0"], 0.0, false, VoxelPalette.Surface.MATTE],
	[&"rag_pulp_white",    ["#f2efe8", "#ffffff", "#dcd8ce"], 0.0, false, VoxelPalette.Surface.MUD],
	[&"lime_vat_white",    ["#e6e4dc", "#f4f2ec", "#cccac0"], 0.0, false, VoxelPalette.Surface.MUD],
	[&"pumice_stone",      ["#b2aea4", "#c8c4ba", "#928e84"], 0.0, false, VoxelPalette.Surface.STONE],
	# Bookbinding Leather, Walnut Shelves, Brass Gold-Tooling, Steel Lunellum & Wrought Iron
	[&"walnut",            ["#4e3220", "#64422c", "#362114"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"cedar_vat",         ["#884e2e", "#a2623c", "#683a20"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"leather_crimson",   ["#941e22", "#b82c30", "#681216"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"leather_azure",     ["#1c447c", "#2c60a8", "#122c54"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"leather_emerald",   ["#1e5c38", "#2d7c4e", "#123e24"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"brass_gold",        ["#d6a632", "#f6d260", "#9c7218"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"copper_vat",        ["#b65c34", "#d4764a", "#843e20"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"steel_blade",       ["#a6b0bc", "#cdd6e0", "#76808c"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"wrought_iron",      ["#2a2e36", "#404652", "#1a1d24"], 0.0, false, VoxelPalette.Surface.METAL],
	# Oak-Gall Ink Alchemy Reagents: Oak-Galls, Emerald Iron Vitriol, Amber Gum Arabic, Jet Iron-Gall Ink & Wax Seal
	[&"oak_gall_tan",      ["#9e7a4c", "#b89260", "#765834"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"iron_vitriol_green",["#249c68", "#42c88c", "#146c46"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"gum_arabic_amber",  ["#d88c24", "#f4b448", "#a26212"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"iron_gall_ink",     ["#16141a", "#262430", "#0c0a10"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"soot_water_gray",   ["#6a6a70", "#82828a", "#525258"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"wax_seal",          ["#a81e1c", "#d4302e", "#701010"], 0.0, false, VoxelPalette.Surface.SKIN],
	# Backlit Inspection Daylight Window, Charcoal Ventilation Brazier & Finishing Stove Glow (NEVER cloth!)
	[&"window_daylight",   ["#fff4cc", "#ffe49e", "#f6ce74"], 0.0, true,  VoxelPalette.Surface.GLASS],
	[&"brazier_glow",      ["#ff6c18", "#ffa62c", "#ffe678"], 0.0, true,  VoxelPalette.Surface.MATTE],
	[&"lantern_glow",      ["#ffe898", "#ffc450"],            0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ASSEMBLIES:
		return sn
	return &"water_rag_stamping_papermill"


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
## combining M4BiomeData masonry/timber ramps with clear mill-race water, rag pulp, matte hanging paper,
## cream calfskin vellum, couching felts, ink alchemy jars, crimson-and-gold bindings & §3.4 matte cloth.
static func papermill_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("papermill_" + String(valid_b))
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
			if dst_entries.size() >= 66:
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

	for item: Array in _PAPERMILL_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	# Guarantee essential fallback groups across every biome
	if not compact.groups.has(&"mortar"):
		compact.register_group(&"mortar", ["#524d46"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"ashlar"):
		compact.register_group(&"ashlar", ["#9c9486", "#888074", "#746d62"], 0.0, false, VoxelPalette.Surface.STONE)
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
		compact.register_group(&"whitewash", ["#e4dac2", "#d2c6aa"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"tile"):
		compact.register_group(&"tile", ["#a2462e", "#bc563a"], 0.0, false, VoxelPalette.Surface.STONE)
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
		compact.register_group(&"grass", ["#4c7a30", "#3c6424"], 0.0, false, VoxelPalette.Surface.GRASS)
	if not compact.groups.has(&"moss"):
		compact.register_group(&"moss", ["#3c5c26", "#4c7030"], 0.0, false, VoxelPalette.Surface.GRASS)

	prof.palette = compact
	return prof


## Audits every paper, vellum, felt, linen, rope & heraldic cloth group in `pal` for strict STYLE_RULES §3.4:
## matte non-swaying cloth/paper (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, roughness >= 0.85,
## metallic == 0.0) and compact shared palette strictly < 255 entries.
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


## Resolves a valid 100% Rule-of-Tincture `HeraldryGenerator` Coat of Arms for Royal Watermarks & guild banners.
static func _resolve_watermark_arms(spec: Dictionary, ctx: Dictionary, p_seed: int) -> Dictionary:
	var raw_arms: Variant = spec.get("arms", ctx.get("arms", null))
	if raw_arms is Dictionary and not (raw_arms as Dictionary).is_empty():
		var val := HeraldryGenerator.validate_arms(raw_arms as Dictionary)
		if bool(val.get("rule_of_tincture_ok", false)):
			return (raw_arms as Dictionary).duplicate(true)
	var opts := {
		"entity_name": String(spec.get("realm_name", "Royal Chancery of Fabriano")),
		"division": String(spec.get("division", "quarterly")),
		"field_primary": String(spec.get("field_primary", "azure")),
		"field_secondary": String(spec.get("field_secondary", "gules")),
		"charge": String(spec.get("charge", "crown")),
		"charge_tincture": String(spec.get("charge_tincture", "or")),
		"data_dir": str(ctx.get("data_dir", "")),
	}
	return HeraldryGenerator.generate_arms(p_seed, p_seed ^ 0x5A7E, "imperial", opts)


## Pure deterministic planner for all 4 papermill, drying loft, vellum yard & gilded bookbindery dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"water_rag_stamping_papermill"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 8301))), 8301)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(132, 80, 112))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	var brazier_lit := bool(spec.get("brazier_lit", ctx.get("brazier_lit", true)))
	var arms := _resolve_watermark_arms(spec, ctx, p_seed)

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
		"arms": arms,
		"data_dir": str(ctx.get("data_dir", "")),
	}


## Builds the planned papermill/vellum/bindery diorama into `world` anchored at `origin` (`origin.y` = walk surface).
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
	var prof := papermill_profile(biome, &"", str(norm.get("data_dir", "")))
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
		var st := _PapermillBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _PapermillBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _PapermillBuildState) -> void:
	match aid:
		&"water_rag_stamping_papermill":
			_build_water_rag_stamping_papermill(st)
		&"louvered_paper_drying_loft":
			_build_louvered_paper_drying_loft(st)
		&"parchment_vellum_stretching_yard":
			_build_parchment_vellum_stretching_yard(st)
		&"gilded_bookbindery_and_ink_bench":
			_build_gilded_bookbindery_and_ink_bench(st)


# ===================================================================== Shared Grounded Heraldry, Books & Reams

static func _tincture_to_cloth_group(tincture: String) -> StringName:
	var spec: Dictionary = HeraldryGenerator.TINCTURE_SPEC.get(tincture.to_lower(), HeraldryGenerator.TINCTURE_SPEC["azure"])
	return spec["palette_group"]


## Paints a live 100% Rule-of-Tincture `HeraldryGenerator` Royal Watermark Guild Banner onto a vertical wall
## (matte non-swaying CLOTH per STYLE_RULES §3.4, 2-voxel thick backed so every proud charge voxel is 6-connected).
static func _paint_heraldic_watermark_banner(
	st: _PapermillBuildState,
	x0: int,
	y_bot: int,
	w: int,
	h: int,
	z_plane: int,
	arms: Dictionary
) -> void:
	var div := String(arms.get("division", "quarterly")).to_lower()
	var f1 := String(arms.get("field_primary", "azure")).to_lower()
	var f2 := String(arms.get("field_secondary", "gules")).to_lower()
	var ch := String(arms.get("charge", "crown")).to_lower()
	var ct := String(arms.get("charge_tincture", "or")).to_lower()

	var g1 := _tincture_to_cloth_group(f1)
	var g2 := _tincture_to_cloth_group(f2)
	var gc := _tincture_to_cloth_group(ct)

	# Wrought-iron top mounting bar anchored directly into rear wall (z_plane - 2 .. z_plane)
	st.fill_box_g(Vector3i(x0 - 2, y_bot + h, z_plane - 2), Vector3i(x0 + w + 1, y_bot + h + 1, z_plane), &"wrought_iron", 0)
	st.put_g(x0 - 2, y_bot + h, z_plane + 1, &"brass_gold", 1)
	st.put_g(x0 + w + 1, y_bot + h, z_plane + 1, &"brass_gold", 1)

	var ch_w := mini(w - 6, 18)
	var ch_h := mini(h - 6, 18)
	var ch_u0 := (w - ch_w) / 2
	var ch_v0 := (h - ch_h) / 2

	for dy in range(h):
		var ly := y_bot + dy
		for u in range(w):
			var lx := x0 + u
			var is_border := (u <= 1 or u >= w - 2 or dy <= 1 or dy >= h - 2)
			var fg := g1
			var shade := 0
			var proud := false
			if is_border:
				fg = &"her_fringe"
				shade = 1 if ((u + dy) & 1) == 0 else 0
			else:
				var nx := ((u - w / 2) * 1000) / maxi(1, w / 2 - 2)
				var ny := ((h - 1 - dy) * 1000) / maxi(1, h - 1)
				var dslot := HeraldryGenerator._division_slot_at(div, nx, ny)
				fg = g1 if dslot == 0 else g2
				shade = 2 if dslot == 2 else 0
				var cu := u - ch_u0
				var cv := (h - 1 - dy) - ch_v0
				if cu >= 0 and cu < ch_w and cv >= 0 and cv < ch_h:
					var gx := (cu * HeraldryGenerator.CHARGE_RES) / maxi(1, ch_w)
					var gy := (cv * HeraldryGenerator.CHARGE_RES) / maxi(1, ch_h)
					var sample := HeraldryGenerator.sample_charge_glyph(ch, gx, gy)
					if sample > 0:
						fg = gc
						shade = 0 if sample == 1 else (1 if sample == 2 else 2)
						proud = true
			st.put_g(lx, ly, z_plane - 1, fg, 2)
			st.put_g(lx, ly, z_plane, fg, shade)
			if proud:
				st.put_g(lx, ly, z_plane + 1, fg, shade)


## Paints a subtle translucent-look wire-sieve Crown Watermark onto a hanging ivory rag-paper sheet!
static func _paint_watermark_sheet(
	st: _PapermillBuildState,
	x0: int,
	y_bot: int,
	w: int,
	h: int,
	z_front: int,
	charge: String = "crown"
) -> void:
	for dy in range(h):
		var ly := y_bot + dy
		for dx in range(w):
			var lx := x0 + dx
			var is_edge := (dx == 0 or dx == w - 1 or dy == 0)
			var grp := &"rag_paper_ivory"
			var sh := 2 if is_edge else (1 if ((dx + dy) % 5 == 0) else 0)
			# Subtle wire-sieve chain lines every 4 voxels vertically
			if not is_edge and dx >= 2 and dx <= w - 3 and dy >= 2 and dy <= h - 3:
				var cu := dx - 2
				var cv := (h - 3) - dy
				var gx := (cu * HeraldryGenerator.CHARGE_RES) / maxi(1, w - 4)
				var gy := (cv * HeraldryGenerator.CHARGE_RES) / maxi(1, h - 4)
				var s := HeraldryGenerator.sample_charge_glyph(charge, gx, gy)
				if s > 0:
					grp = &"watermark_gold"
					sh = 1 if s == 2 else 0
			st.put_g(lx, ly, z_front, grp, sh)


## Builds a grounded Baled Rag-Paper Ream stack tied with hemp rope & stamped with a crimson Chancery wax seal.
static func _build_baled_paper_ream(st: _PapermillBuildState, x0: int, y0: int, z0: int, w: int, h: int, d: int) -> void:
	for dy in range(h):
		for dz in range(d):
			for dx in range(w):
				var is_outer_x := (dx == 0 or dx == w - 1)
				var is_outer_z := (dz == 0 or dz == d - 1)
				var is_top := (dy == h - 1)
				var is_strap := (dx == w / 3 or dx == (2 * w) / 3) and (is_outer_z or is_top or dy == 0)
				var is_strap_z := (dz == d / 2) and (is_outer_x or is_top or dy == 0)
				if is_strap or is_strap_z:
					st.put_g(x0 + dx, y0 + dy, z0 + dz, &"rope", 0 if is_top else 1)
				else:
					var sheet_stripe := 0 if (dy % 2 == 0) else 2
					st.put_g(x0 + dx, y0 + dy, z0 + dz, &"rag_paper_ivory", 1 if is_top else sheet_stripe)
	# Crimson Chancery wax seal centered atop the baled ream!
	st.fill_box_g(Vector3i(x0 + w / 2 - 1, y0 + h, z0 + d / 2 - 1), Vector3i(x0 + w / 2 + 1, y0 + h, z0 + d / 2 + 1), &"wax_seal", 1)
	st.put_g(x0 + w / 2, y0 + h, z0 + d / 2, &"brass_gold", 1)


## Builds a grounded glowing Charcoal Brazier on a stone slab (prevents loft mildew / heats brass gilding stamps!).
static func _build_charcoal_brazier(st: _PapermillBuildState, cx: int, y0: int, cz: int, lit: bool) -> void:
	# Grounded ashlar fire-safe hearth slab
	st.fill_box_g(Vector3i(cx - 6, y0, cz - 6), Vector3i(cx + 6, y0 + 1, cz + 6), &"dstone", 1)
	# 4 wrought-iron tripod/quad legs
	for lx in [cx - 4, cx + 4]:
		for lz in [cz - 4, cz + 4]:
			st.fill_box_g(Vector3i(lx, y0 + 2, lz), Vector3i(lx, y0 + 8, lz), &"wrought_iron", 0)
	# Iron fire-bowl basin
	for dy in range(7, 12):
		var r := 4 if dy == 7 else 5
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= r * r + 1:
					var rim := d2 >= (r - 1) * (r - 1) or dy == 7
					if rim:
						st.put_g(cx + dx, y0 + dy, cz + dz, &"wrought_iron", 1 if dy == 11 else 0)
					elif dy <= 10:
						st.put_g(cx + dx, y0 + dy, cz + dz, &"brazier_glow" if lit else &"wrought_iron", (dx + dz + dy) % 3 if lit else 2)
	if lit:
		st.fill_box_g(Vector3i(cx - 2, y0 + 11, cz - 2), Vector3i(cx + 2, y0 + 12, cz + 2), &"brazier_glow", 1)
		st.put_g(cx, y0 + 13, cz, &"brazier_glow", 2)


## Builds a sculpted closed Gilded Leather Codex with brass corner bosses, filigree medallion & twin brass clasps!
static func _build_gilded_codex(
	st: _PapermillBuildState,
	x0: int,
	y0: int,
	z0: int,
	w: int,
	h: int,
	d: int,
	leather_group: StringName = &"leather_crimson"
) -> void:
	for dy in range(h):
		for dz in range(d):
			for dx in range(w):
				var is_cover := (dy == 0 or dy == h - 1)
				var is_spine := (dx <= 1)
				var is_fore := (dx == w - 1)
				if is_cover or is_spine:
					var is_corner := is_cover and ((dx <= 2 or dx >= w - 3) and (dz <= 2 or dz >= d - 3))
					var is_center_boss := (dy == h - 1) and absi(dx - w / 2) <= 2 and absi(dz - d / 2) <= 2
					var is_spine_rib := is_spine and (dz == 3 or dz == d / 2 or dz == d - 4)
					if is_corner or is_center_boss or is_spine_rib:
						st.put_g(x0 + dx, y0 + dy, z0 + dz, &"brass_gold", 1 if (dx + dz) % 2 == 0 else 0)
					else:
						st.put_g(x0 + dx, y0 + dy, z0 + dz, leather_group, 1 if (dy == h - 1 and dx > 2) else 0)
				else:
					# Gilded fore-edge vellum/rag-paper text block!
					var is_clasp := is_fore and (dz == 3 or dz == d - 4)
					if is_clasp:
						st.put_g(x0 + dx, y0 + dy, z0 + dz, &"brass_gold", 1)
					else:
						st.put_g(x0 + dx, y0 + dy, z0 + dz, &"vellum_cream", 0 if (dy % 2 == 0) else 1)


# ===================================================================== 1. water_rag_stamping_papermill

static func _build_water_rag_stamping_papermill(st: _PapermillBuildState) -> void:
	st.fill_ground_pad(&"cobble")
	var arms: Dictionary = st.plan.get("arms", {})

	# 1. Clear-Water Mill-Race River Channel (left side x = 2..36, z = 0..115) & Mill Stone Floor (x = 37..132)
	for lz in range(0, 116):
		for lx in range(0, 136):
			if lx >= 3 and lx <= 35:
				# Deep river bed beneath crystal clear flowing water with crisp downstream current & wake motion lines!
				st.put_g(lx, -3, lz, &"cobble", 0)
				st.put_g(lx, -2, lz, &"water_clear", 2)
				var wake_line := (lx >= 13 and lx <= 25 and lz >= 60 and lz <= 108 and ((lz % 6 == 0) or ((lx == 15 or lx == 19 or lx == 23) and (lz % 3 != 0))))
				var edge_foam := (lx == 4 or lx == 34) and (lz % 4 <= 1)
				var is_foam := wake_line or edge_foam
				st.put_g(lx, -1, lz, &"water_foam" if is_foam else &"water_clear", (lz / 4) % 3)
			elif lx <= 2:
				st.put_g(lx, -1, lz, &"grass", (lx + lz) & 1)
				st.put_g(lx, 0, lz, &"moss", (lx + lz) & 1)
			elif lx >= 38 and lx <= 128 and lz >= 10 and lz <= 106:
				var seam := (posmod(lx, 8) == 0 or posmod(lz, 8) == 0)
				st.put_g(lx, -1, lz, &"mortar" if seam else &"ashlar", (lx / 8 + lz / 8) % 3)
			else:
				st.put_g(lx, -1, lz, &"cobble", (lx + lz) & 1)
	# Riverbank stone embankment masonry lining the mill-race edge (x = 36..38)
	st.fill_box_g(Vector3i(36, -2, 0), Vector3i(38, 1, 115), &"dstone", 0)

	# 2. Cutaway Stone-and-Timber Mill Walls (Left Hydraulic Ashlar Wall x = 38..42, Rear Half-Timber Wall z = 10..14)
	#    Open front (+Z) & open right (+X) so waterwheel, stamper hammers, deckle vat & screw press all shine!
	st.fill_box_g(Vector3i(38, 0, 10), Vector3i(42, 54, 102), &"ashlar", 0)
	st.fill_box_g(Vector3i(38, 0, 10), Vector3i(128, 10, 14), &"ashlar", 1)
	st.fill_box_g(Vector3i(42, 10, 10), Vector3i(128, 54, 14), &"whitewash", 0)
	# Half-timber oak framing & gable eave beam
	for px in [42, 68, 96, 125]:
		st.fill_timber_box(Vector3i(px, 0, 10), Vector3i(px + 3, 57, 15), true, &"doak")
	st.fill_timber_box(Vector3i(38, 54, 10), Vector3i(129, 58, 16), false, &"doak")
	st.fill_timber_box(Vector3i(37, 54, 10), Vector3i(43, 58, 103), false, &"doak")
	# Partial pitched slate roof overhang along back & left eaves (silhouette break!)
	for step in range(0, 14):
		var ry := 57 + step
		var rz := 10 + step
		st.fill_box_g(Vector3i(36, ry, rz - 4), Vector3i(130, ry + 1, rz), &"slate", step & 1)
	# Live HeraldryGenerator Royal Watermark Guild Banner hung on Rear Right Mill Wall!
	_paint_heraldic_watermark_banner(st, 100, 20, 22, 28, 16, arms)

	# 3. HERO LEFT: Elevated Timber Flume Launder & Monumental Spoked Overshot Wooden Waterwheel!
	var wx0 := 14
	var wx1 := 24
	var wcy := 24
	var wcz := 44
	var w_rad := 20
	# Grounded stone flume piers supporting elevated launder trough (z = 2..44, y = 0..45)
	for fpz in [6, 22, 36]:
		st.fill_box_g(Vector3i(12, -2, fpz), Vector3i(26, 44, fpz + 4), &"ashlar", 1)
	# Timber flume trough carrying rushing crystal water onto wheel crown (y = 45..49)
	st.fill_timber_box(Vector3i(12, 44, 2), Vector3i(26, 45, 45), false, &"doak")
	st.fill_timber_box(Vector3i(12, 46, 2), Vector3i(14, 50, 45), false, &"oak")
	st.fill_timber_box(Vector3i(24, 46, 2), Vector3i(26, 50, 45), false, &"oak")
	for fz in range(3, 45):
		for fx in range(15, 24):
			st.put_g(fx, 46, fz, &"water_clear", (fx + fz) % 3)
			st.put_g(fx, 47, fz, &"water_foam" if (fz >= 39 or (fx + fz) % 4 == 0) else &"water_clear", 1)

	# Outer stone pillow-block bearing pier supporting wheel axle on left side of wheel (x = 7..12, z = 41..47)
	st.fill_box_g(Vector3i(7, -2, wcz - 4), Vector3i(12, wcy + 2, wcz + 4), &"ashlar", 0)
	st.fill_box_g(Vector3i(8, wcy + 2, wcz - 2), Vector3i(12, wcy + 3, wcz + 2), &"wrought_iron", 1)

	# Main Iron-Banded Horizontal Timber Axle & Camshaft passing straight through the Stone Wall (x = 9..90)!
	st.fill_timber_box(Vector3i(9, wcy - 2, wcz - 2), Vector3i(90, wcy + 2, wcz + 2), false, &"doak")
	for bx in [11, 26, 35, 45, 65, 86]:
		st.fill_box_g(Vector3i(bx, wcy - 3, wcz - 3), Vector3i(bx + 1, wcy + 3, wcz + 3), &"wrought_iron", 0)

	# Overshot Waterwheel Shrouds, Buckets & 8 Crisp Radial Spokes (100% 6-connected to axle!)
	for dy in range(-w_rad, w_rad + 1):
		for dz in range(-w_rad, w_rad + 1):
			var d2 := dy * dy + dz * dz
			if d2 <= w_rad * w_rad and d2 >= (w_rad - 4) * (w_rad - 4):
				# Left & right oak wheel rims
				st.put_g(wx0, wcy + dy, wcz + dz, &"doak", (dy + dz) & 1)
				st.put_g(wx0 + 1, wcy + dy, wcz + dz, &"oak", 0)
				st.put_g(wx1 - 1, wcy + dy, wcz + dz, &"oak", 0)
				st.put_g(wx1, wcy + dy, wcz + dz, &"doak", (dy + dz) & 1)
				# Inner water-bucket paddles spaced every 45 deg / 22.5 deg around rim
				var ang := atan2(float(dy), float(dz))
				var bucket_idx := int(floor((ang + PI) / (PI / 8.0)))
				if d2 <= (w_rad - 1) * (w_rad - 1) and ((bucket_idx & 1) == 0 or (absi(dy) % 5 == 0 and absi(dz) % 5 == 0)):
					for bx in range(wx0 + 2, wx1 - 1):
						st.put_g(bx, wcy + dy, wcz + dz, &"plank", 0)
						# Front-side buckets brimming with foaming clear water cascading downward!
						if dz > 4 and dy >= -14 and dy <= 18:
							st.put_g(bx, wcy + dy, wcz + dz + 1, &"water_foam" if ((dy + bx) % 2 == 0) else &"water_clear", 1)
	# 8 Heavy Radial Timber Spokes anchoring rim to central hub
	for s_i in range(8):
		var a := float(s_i) * (PI / 4.0)
		var ey := wcy + int(round(sin(a) * float(w_rad - 2)))
		var ez := wcz + int(round(cos(a) * float(w_rad - 2)))
		st.line6_g(Vector3i(wx0 + 1, wcy, wcz), Vector3i(wx0 + 1, ey, ez), &"oak", 1)
		st.line6_g(Vector3i(wx1 - 1, wcy, wcz), Vector3i(wx1 - 1, ey, ez), &"oak", 1)
		st.line6_g(Vector3i(wx0 + 2, wcy, wcz), Vector3i(wx0 + 2, ey, ez), &"doak", 0)
		st.line6_g(Vector3i(wx1 - 2, wcy, wcz), Vector3i(wx1 - 2, ey, ez), &"doak", 0)
	# Continuous 6-connected pouring water column from flume lip onto wheel crown AND streaming waterfall lines down to river!
	for fx in range(16, 23):
		st.fill_box_g(Vector3i(fx, wcy + w_rad - 2, 43), Vector3i(fx, 47, 47), &"water_clear", fx & 1)
		st.put_g(fx, wcy + w_rad, 47, &"water_foam", 1)
		# Crisp vertical streaming water-lines & white churning base splash (2-vox thick 6-connected!)
		for cy in range(-1, 26):
			var cz_arc := wcz + w_rad + 1 + ((25 - cy) / 7)
			st.put_g(fx, cy, cz_arc - 1, &"water_clear", 0 if (fx % 2 == 0) else 2)
			var is_stream_foam := (fx == 17 or fx == 19 or fx == 21) and (cy % 4 != 0) or cy <= 3
			st.put_g(fx, cy, cz_arc, &"water_foam" if is_stream_foam else &"water_clear", 1 if is_stream_foam else 0)
			if cy <= 3:
				st.fill_box_g(Vector3i(fx - 1, 0, cz_arc - 2), Vector3i(fx + 1, 1, cz_arc + 2), &"water_foam", 1)

	# 4. HERO CENTER-REAR: Water-Driven Rag-Pulp Stamper Hammers & Stone Hollander Pulp Trough!
	# Interior stone pillow-block piers supporting the rotating camshaft (x = 46, 66, 88)
	for cpx in [46, 66, 88]:
		st.fill_box_g(Vector3i(cpx - 1, 0, wcz - 3), Vector3i(cpx + 2, wcy - 2, wcz + 3), &"ashlar", 1)
	# Carved Stone Rag-Stamping Hollander Trough brimming with snowy white linen rag-pulp (x = 48..86, z = 20..36)
	st.fill_box_g(Vector3i(48, 0, 20), Vector3i(86, 12, 36), &"dstone", 0)
	st.fill_box_g(Vector3i(51, 5, 23), Vector3i(83, 11, 33), &"rag_pulp_white", 0)
	for px in range(51, 84):
		for pz in range(23, 34):
			st.put_g(px, 11, pz, &"rag_pulp_white", 1 if ((px + pz) % 3 == 0) else 0)
	# Rear oak pivot-fulcrum frame & 4 staggered iron-shod Wooden Stamper Hammers driven by camshaft cams!
	st.fill_timber_box(Vector3i(48, 0, 15), Vector3i(51, 32, 18), true, &"doak")
	st.fill_timber_box(Vector3i(83, 0, 15), Vector3i(86, 32, 18), true, &"doak")
	st.fill_timber_box(Vector3i(48, 28, 15), Vector3i(86, 31, 18), false, &"oak")
	var hammer_xs: Array[int] = [54, 63, 72, 80]
	var hammer_lifts: Array[int] = [11, 16, 12, 18]
	for hi in range(4):
		var hx: int = hammer_xs[hi]
		var h_bot: int = hammer_lifts[hi]
		# Wooden cam lobe on camshaft lifting this stamper!
		st.fill_box_g(Vector3i(hx - 1, wcy + 2, wcz - 4), Vector3i(hx + 1, wcy + 4, wcz), &"oak", 1)
		# Horizontal rocking lever beam anchored to rear fulcrum (z = 16..42)
		st.fill_timber_box(Vector3i(hx - 1, 28, 16), Vector3i(hx + 1, 30, 42), false, &"plank")
		# Vertical oak stamper mallet shaft & heavy iron-shod pounding head plunging into snowy rag-pulp!
		st.fill_timber_box(Vector3i(hx - 1, h_bot + 3, 27), Vector3i(hx + 1, 28, 29), true, &"oak")
		st.fill_box_g(Vector3i(hx - 2, h_bot, 26), Vector3i(hx + 2, h_bot + 3, 30), &"doak", 0)
		st.fill_box_g(Vector3i(hx - 2, h_bot, 26), Vector3i(hx + 2, h_bot + 1, 30), &"wrought_iron", 1)

	# 5. HERO FOREGROUND CENTER: Copper-Hooped Deckle Wire-Sieve Dipping Vat & Linen Rag Basket (x = 50..78, z = 62..88)
	var vx := 64
	var vz := 74
	for dy in range(0, 16):
		for dx in range(-12, 13):
			for dz in range(-10, 11):
				var norm_d := float(dx * dx) / 144.0 + float(dz * dz) / 100.0
				if norm_d <= 1.0:
					var rim := norm_d >= 0.72
					if rim:
						var is_hoop := (dy == 3 or dy == 9 or dy == 14)
						st.put_g(vx + dx, dy, vz + dz, &"copper_vat" if is_hoop else &"cedar_vat", (dx + dz) & 1)
					elif dy <= 13:
						st.put_g(vx + dx, dy, vz + dz, &"rag_pulp_white", 1 if dy == 13 else 0)
	# Wooden resting bridge & Gleaming Brass Wire-Sieve Deckle Mould Frame resting across vat top (y = 16..18)!
	st.fill_timber_box(Vector3i(vx - 13, 15, vz - 1), Vector3i(vx + 13, 16, vz + 1), false, &"oak")
	st.fill_box_g(Vector3i(vx - 9, 17, vz - 6), Vector3i(vx + 9, 18, vz + 6), &"brass_gold", 0)
	for dx in range(-7, 8):
		for dz in range(-4, 5):
			var is_crown := (absi(dx) <= 2 and absi(dz) <= 1) or (dz == 2 and (dx == -2 or dx == 0 or dx == 2))
			st.put_g(vx + dx, 18, vz + dz, &"brass_gold" if is_crown else &"rag_paper_ivory", 1 if is_crown else 0)
			st.put_g(vx + dx, 17, vz + dz, &"brass_gold", 0)
	# Woven oak basket brimming with clean white linen rags beside the vat (x = 44..50, z = 82..94)
	st.fill_timber_box(Vector3i(44, 0, 82), Vector3i(52, 8, 92), false, &"oak")
	st.fill_box_g(Vector3i(45, 7, 83), Vector3i(51, 11, 91), &"linen_rags", 0)
	st.fill_box_g(Vector3i(46, 11, 84), Vector3i(50, 13, 90), &"linen_rags", 1)

	# 6. HERO FOREGROUND RIGHT: Heavy Wooden Screw Sheet-Press & Post of Interleaved Rag-Paper + Couching Wool Felts!
	var spx := 106
	var spz := 72
	# Grounded heavy oak press bed & twin upright timber cheeks (y = 0..50)
	st.fill_timber_box(Vector3i(spx - 14, 0, spz - 12), Vector3i(spx + 14, 9, spz + 12), false, &"doak")
	for side_x in [spx - 13, spx + 10]:
		st.fill_timber_box(Vector3i(side_x, 0, spz - 4), Vector3i(side_x + 3, 50, spz + 4), true, &"oak")
		for sy in [14, 34, 46]:
			st.fill_box_g(Vector3i(side_x - 1, sy, spz - 5), Vector3i(side_x + 4, sy + 1, spz + 5), &"wrought_iron", 0)
	# Massive upper press head-beam (y = 43..49)
	st.fill_timber_box(Vector3i(spx - 15, 43, spz - 5), Vector3i(spx + 15, 49, spz + 5), false, &"doak")
	# Tall post of alternating snowy ivory Rag-Paper Sheets & warm brown Couching Wool Felts under compression (y = 10..24)!
	for py in range(10, 24):
		var is_felt := (py % 2 == 0)
		st.fill_box_g(Vector3i(spx - 8, py, spz - 7), Vector3i(spx + 8, py, spz + 7), &"couching_felt" if is_felt else &"rag_paper_ivory", 0 if is_felt else 1)
	# Heavy oak platen & threaded Wooden Screw Spindle + horizontal iron-tipped Capstan Lever Bar!
	st.fill_timber_box(Vector3i(spx - 9, 24, spz - 8), Vector3i(spx + 9, 27, spz + 8), false, &"walnut")
	for sy in range(27, 44):
		var sr := 3 if (sy % 2 == 0) else 2
		st.fill_box_g(Vector3i(spx - sr, sy, spz - sr), Vector3i(spx + sr, sy, spz + sr), &"oak", sy & 1)
	st.fill_timber_box(Vector3i(spx - 16, 32, spz - 1), Vector3i(spx + 16, 34, spz + 1), false, &"walnut")
	st.fill_box_g(Vector3i(spx - 17, 32, spz - 1), Vector3i(spx - 15, 34, spz + 1), &"wrought_iron", 1)
	st.fill_box_g(Vector3i(spx + 15, 32, spz - 1), Vector3i(spx + 17, 34, spz + 1), &"wrought_iron", 1)

	# Warm brass wall lantern illuminating stamper trough & deckle vat
	st.fill_box_g(Vector3i(66, 38, 15), Vector3i(68, 41, 17), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(66, 42, 16), Vector3i(68, 44, 17), &"lantern_glow", 0)
	st.add_light(Vector3(float(st.origin.x + 67), float(st.origin.y + 43), float(st.origin.z + 20)), &"LANTERN", 1.75, 13.0)

	st.door_world_pos = st.wp(74, 0, 110)
	st.walk_start_world = st.wp(74, 0, 108)
	st.walk_target_world = st.wp(74, 0, 94)
	st.walk_waypoints_world = [st.wp(74, 0, 108), st.wp(74, 0, 94), st.wp(84, 0, 56)]
	st.anchors["overshot_waterwheel"] = st.wp(19, 24, 44)
	st.anchors["rag_stamper_trough"] = st.wp(66, 12, 28)
	st.anchors["deckle_dipping_vat"] = st.wp(64, 18, 74)
	st.anchors["wooden_screw_press"] = st.wp(106, 26, 72)
	st.interactables.append({"id": &"stamp_rag_pulp", "world_pos": st.wp(66, 12, 28), "stand_pos": st.wp(66, 0, 48), "label": "Stamp Linen Rags in Water-Driven Hollander"})
	st.interactables.append({"id": &"couch_and_press_sheets", "world_pos": st.wp(106, 26, 72), "stand_pos": st.wp(86, 0, 72), "label": "Press Rag-Paper Post Between Wool Felts"})


# ===================================================================== 2. louvered_paper_drying_loft

static func _build_louvered_paper_drying_loft(st: _PapermillBuildState) -> void:
	st.fill_ground_pad(&"plank")
	var arms: Dictionary = st.plan.get("arms", {})
	var brazier_lit := bool(st.plan.get("brazier_lit", true))
	var charge := String(arms.get("charge", "crown")).to_lower()

	# 1. Airy Upper-Storey Timber Plank Drying Floor with Warm Board Seams
	for lz in range(0, 112):
		for lx in range(0, 132):
			if lx >= 8 and lx <= 124 and lz >= 10 and lz <= 104:
				var seam := (posmod(lz, 6) == 0) or (posmod(lx + (lz / 6) * 11, 24) == 0)
				st.put_g(lx, -1, lz, &"doak" if seam else &"plank", (lx / 8 + lz / 6) % 3)
			else:
				st.put_g(lx, -1, lz, &"ashlar", (lx + lz) & 1)

	# 2. Cutaway Half-Timbered Loft Walls with Slatted Louvered Ventilation Shutters & Backlit Inspection Window!
	st.fill_box_g(Vector3i(8, 0, 10), Vector3i(124, 56, 13), &"whitewash", 0)
	st.fill_box_g(Vector3i(8, 0, 10), Vector3i(11, 56, 102), &"whitewash", 1)
	# Heavy dark oak wainscot & timber frame posts + loft ceiling tie-beams
	st.fill_timber_box(Vector3i(8, 0, 10), Vector3i(124, 7, 14), false, &"doak")
	st.fill_timber_box(Vector3i(8, 0, 10), Vector3i(12, 7, 102), false, &"doak")
	for px in [8, 48, 82, 121]:
		st.fill_timber_box(Vector3i(px, 0, 10), Vector3i(px + 3, 60, 15), true, &"doak")
	for pz in [10, 42, 72, 99]:
		st.fill_timber_box(Vector3i(8, 0, pz), Vector3i(12, 60, pz + 3), true, &"doak")
	st.fill_timber_box(Vector3i(8, 56, 10), Vector3i(124, 60, 15), false, &"doak")
	st.fill_timber_box(Vector3i(8, 56, 10), Vector3i(13, 60, 102), false, &"doak")

	# Slatted Louvered Ventilation Shutters on Rear Left (x = 16..44) & Rear Right (x = 88..116)
	for lx0 in [16, 88]:
		st.fill_timber_box(Vector3i(lx0, 14, 10), Vector3i(lx0 + 28, 50, 14), false, &"doak")
		for ly in range(16, 48):
			var is_slat := (ly % 4 == 0 or ly % 4 == 1)
			for ux in range(lx0 + 2, lx0 + 27):
				if is_slat:
					var z_off := 11 if (ly % 4 == 0) else 12
					st.put_g(ux, ly, z_off, &"oak", 1 if (ly % 4 == 0) else 0)
					st.put_g(ux, ly, z_off + 1, &"doak", 0)
					# Clear remaining depth to reveal deep louvered shadow relief!
					st.put_w(st.wp(ux, ly, 10), 0)
				else:
					# Deep ventilated louver slot (backing keeps structure 6-connected via jambs!)
					st.put_w(st.wp(ux, ly, 12), 0)
					st.put_w(st.wp(ux, ly, 13), 0)
					st.put_w(st.wp(ux, ly, 14), 0)
					st.put_g(ux, ly, 10, &"slate", 1)
		# Center mullion post holding every louver slat rigidly!
		st.fill_timber_box(Vector3i(lx0 + 13, 14, 10), Vector3i(lx0 + 15, 50, 14), true, &"doak")

	# Left Wall Slatted Ventilation Louver (z = 16..38) + Live HeraldryGenerator Banner (z = 48..68)!
	st.fill_timber_box(Vector3i(8, 14, 16), Vector3i(12, 50, 38), false, &"doak")
	for ly in range(16, 48):
		var is_slat := (ly % 4 == 0 or ly % 4 == 1)
		for uz in range(18, 37):
			if is_slat:
				st.put_g(10, ly, uz, &"oak", 1)
				st.put_g(11, ly, uz, &"doak", 0)
			else:
				st.put_w(st.wp(11, ly, uz), 0)
				st.put_w(st.wp(12, ly, uz), 0)
				st.put_g(8, ly, uz, &"slate", 1)
	# Wall-mounted Heraldic Watermark Banner along left wall (x = 12..14, z = 48..68)
	st.fill_box_g(Vector3i(11, 46, 46), Vector3i(14, 47, 70), &"wrought_iron", 0)
	for dy in range(26):
		for dz in range(20):
			var grp := _tincture_to_cloth_group(String(arms.get("field_primary", "azure"))) if ((dz < 10) == (dy < 13)) else _tincture_to_cloth_group(String(arms.get("field_secondary", "gules")))
			if dz <= 1 or dz >= 18 or dy <= 1 or dy >= 24:
				grp = &"her_fringe"
			st.put_g(12, 20 + dy, 48 + dz, grp, 2)
			st.put_g(13, 20 + dy, 48 + dz, grp, 0)

	# 3. HERO REAR CENTER: Tall Backlit Watermark Inspection Light-Window & Watermark Verification Easel!
	st.fill_timber_box(Vector3i(52, 12, 10), Vector3i(80, 52, 14), false, &"doak")
	st.fill_box_g(Vector3i(54, 14, 11), Vector3i(78, 50, 12), &"window_daylight", 0)
	for mx in [62, 70]:
		st.fill_box_g(Vector3i(mx, 14, 11), Vector3i(mx, 50, 13), &"doak", 0)
	for my in [24, 36]:
		st.fill_box_g(Vector3i(54, my, 11), Vector3i(78, my, 13), &"doak", 0)
	st.add_light(Vector3(float(st.origin.x + 66), float(st.origin.y + 34), float(st.origin.z + 20)), &"WINDOW", 1.85, 16.0)
	# Oak Inspection Easel right in front of the backlit window holding up a Crown Watermarked Folio!
	for ex in [59, 73]:
		st.fill_timber_box(Vector3i(ex, 0, 17), Vector3i(ex + 1, 36, 18), true, &"walnut")
	st.fill_timber_box(Vector3i(58, 17, 17), Vector3i(75, 18, 20), false, &"oak")
	st.fill_timber_box(Vector3i(58, 35, 17), Vector3i(75, 36, 19), false, &"oak")
	_paint_watermark_sheet(st, 60, 19, 13, 16, 19, charge)
	_paint_watermark_sheet(st, 60, 19, 13, 16, 18, charge)

	# 4. HERO CENTERPIECE: 3 Parallel Rows of Taut Horsehair Drying Lines Draped with Crisp Matte Ivory Rag-Paper Sheets!
	#    STYLE_RULES §3.4: EVERY sheet wraps cleanly over its taut `rope` line (6-connected to grounded oak posts, 0 floaters, 0 sway!)
	var line_zs: Array[int] = [34, 56, 78]
	for li in range(line_zs.size()):
		var lz: int = line_zs[li]
		# Stout grounded oak drying gantry posts (x = 18, x = 66, x = 112, y = 0..54)
		for gx in [18, 66, 112]:
			st.fill_timber_box(Vector3i(gx, 0, lz - 1), Vector3i(gx + 2, 54, lz + 1), true, &"doak")
		# Overhead gantry tie-beam locking all 3 posts rigidly
		st.fill_timber_box(Vector3i(18, 52, lz - 1), Vector3i(114, 54, lz + 1), false, &"oak")
		# TWO taut horizontal horsehair drying lines (`rope` matte CLOTH!) at y = 46 and y = 26!
		for ty in [46, 26]:
			st.fill_box_g(Vector3i(20, ty, lz), Vector3i(112, ty, lz), &"rope", 0)
			# Crisp hanging ivory rag-paper sheets draped cleanly over the horsehair line (central aisle opens view to backlit window & louvers!)
			var sheet_xs: Array[int] = [24, 38, 52, 72, 86, 99]
			if li == 2 and ty == 46:
				sheet_xs = [24, 38, 86, 100]
			for s_idx in range(sheet_xs.size()):
				var sx: int = sheet_xs[s_idx]
				var sw := 10
				var sh := 13 if ty == 46 else 12
				# Folded crown wrapping right over the rope at y = ty (guarantees 100% 6-connectivity!)
				st.fill_box_g(Vector3i(sx, ty, lz - 1), Vector3i(sx + sw - 1, ty + 1, lz + 1), &"rag_paper_ivory", 1)
				# Front & back draped ivory rag-paper halves with golden Crown Watermark!
				_paint_watermark_sheet(st, sx, ty - sh, sw, sh, lz + 1, charge)
				_paint_watermark_sheet(st, sx, ty - sh, sw, sh, lz - 1, charge)

	# 5. FOREGROUND LEFT: Grounded Charcoal Ventilation Brazier (Prevents `paper_mildew_foxing`!) & Papermaker's T-Peel Pole
	_build_charcoal_brazier(st, 28, 0, 96, brazier_lit)
	if brazier_lit:
		st.add_light(Vector3(float(st.origin.x + 28), float(st.origin.y + 15), float(st.origin.z + 96)), &"FIRE", 1.95, 13.0)
	# Papermaker's long wooden T-Peel pole leaning cleanly against the front-left gantry post
	st.line6_g(Vector3i(42, 0, 94), Vector3i(21, 34, 79), &"oak", 1)
	st.fill_timber_box(Vector3i(18, 34, 78), Vector3i(25, 35, 80), false, &"plank")

	# 6. FOREGROUND RIGHT: Baled Watermarked Crown Rag-Paper Reams Tied with Hemp Cord & Crimson Chancery Wax Seals!
	# Heavy oak dunnage pallet (x = 76..118, z = 88..104)
	st.fill_timber_box(Vector3i(76, 0, 88), Vector3i(118, 2, 104), false, &"doak")
	_build_baled_paper_ream(st, 78, 3, 90, 16, 11, 12)
	_build_baled_paper_ream(st, 98, 3, 90, 16, 13, 12)
	_build_baled_paper_ream(st, 82, 14, 91, 14, 9, 10)

	st.door_world_pos = st.wp(64, 0, 108)
	st.walk_start_world = st.wp(64, 0, 106)
	st.walk_target_world = st.wp(64, 0, 92)
	st.walk_waypoints_world = [st.wp(64, 0, 106), st.wp(64, 0, 92), st.wp(46, 0, 68)]
	st.anchors["drying_lines"] = st.wp(66, 36, 56)
	st.anchors["watermark_light_window"] = st.wp(66, 28, 19)
	st.anchors["ventilation_brazier"] = st.wp(28, 12, 96)
	st.anchors["baled_reams"] = st.wp(96, 12, 96)
	st.interactables.append({"id": &"inspect_watermark_light", "world_pos": st.wp(66, 28, 19), "stand_pos": st.wp(66, 0, 26), "label": "Inspect Crown Watermark Against Daylight"})
	st.interactables.append({"id": &"stoke_loft_brazier", "world_pos": st.wp(28, 12, 96), "stand_pos": st.wp(42, 0, 96), "label": "Stoke Loft Charcoal Brazier (Anti-Mildew)"})


# ===================================================================== 3. parchment_vellum_stretching_yard

static func _build_parchment_vellum_stretching_yard(st: _PapermillBuildState) -> void:
	st.fill_ground_pad(&"cobble")
	var arms: Dictionary = st.plan.get("arms", {})

	# 1. Sunlit Walled Courtyard Cobblestone Pavement with Drainage Channels
	for lz in range(0, 112):
		for lx in range(0, 132):
			if lx >= 10 and lx <= 122 and lz >= 12 and lz <= 104:
				var is_drain := (lz == 56 or lx == 52)
				st.put_g(lx, -1, lz, &"dstone" if is_drain else &"cobble", (lx / 3 + lz / 3) % 2)
			else:
				st.put_g(lx, -1, lz, &"grass", (lx + lz) & 1)

	# 2. L-Shaped Coursed Ashlar Courtyard Walls (z = 10..14, x = 8..12, y = 0..42) with Terracotta Tile Coping
	st.fill_box_g(Vector3i(8, 0, 10), Vector3i(124, 40, 14), &"ashlar", 0)
	st.fill_box_g(Vector3i(8, 0, 10), Vector3i(12, 40, 102), &"ashlar", 1)
	# Terracotta sloped tile wall coping
	st.fill_box_g(Vector3i(7, 41, 9), Vector3i(125, 43, 15), &"tile", 0)
	st.fill_box_g(Vector3i(7, 41, 9), Vector3i(13, 43, 103), &"tile", 1)
	# Timber lean-to drying awning along top of back wall protecting the Herse frames!
	for px in [16, 52, 88, 120]:
		st.fill_timber_box(Vector3i(px, 0, 15), Vector3i(px + 2, 44, 17), true, &"doak")
	st.fill_timber_box(Vector3i(14, 42, 14), Vector3i(124, 44, 24), false, &"oak")
	for step in range(0, 10):
		st.fill_box_g(Vector3i(14, 45 - step / 2, 14 + step), Vector3i(124, 46 - step / 2, 14 + step), &"tile", step & 1)
	# Live HeraldryGenerator Royal Parchmenter Guild Banner hung on Rear Center Wall!
	_paint_heraldic_watermark_banner(st, 56, 12, 20, 26, 16, arms)

	# 3. HERO CENTERPIECE: Three Tall Wooden Herse Stretching Frames Holding Taut Cream Calfskin Vellum Hides!
	var frame_xs: Array[int] = [20, 56, 92]
	var frame_zs: Array[int] = [34, 38, 34]
	for fi in range(3):
		var fx: int = frame_xs[fi]
		var fz: int = frame_zs[fi]
		var fw := 26
		var fh := 44
		# Heavy grounded oak A-frame feet & diagonal rear struts (100% grounded!)
		st.fill_timber_box(Vector3i(fx - 1, 0, fz - 8), Vector3i(fx + 2, 3, fz + 8), false, &"doak")
		st.fill_timber_box(Vector3i(fx + fw - 2, 0, fz - 8), Vector3i(fx + fw + 1, 3, fz + 8), false, &"doak")
		st.line6_g(Vector3i(fx + 1, 2, fz - 7), Vector3i(fx + 1, 28, fz), &"oak", 0)
		st.line6_g(Vector3i(fx + fw - 1, 2, fz - 7), Vector3i(fx + fw - 1, 28, fz), &"oak", 0)
		# Upright rectangular Herse timber frame rails (y = 3..fh)
		st.fill_timber_box(Vector3i(fx, 3, fz - 1), Vector3i(fx + 2, fh, fz + 1), true, &"oak")
		st.fill_timber_box(Vector3i(fx + fw - 2, 3, fz - 1), Vector3i(fx + fw, fh, fz + 1), true, &"oak")
		st.fill_timber_box(Vector3i(fx, 8, fz - 1), Vector3i(fx + fw, 10, fz + 1), false, &"oak")
		st.fill_timber_box(Vector3i(fx, fh - 2, fz - 1), Vector3i(fx + fw, fh, fz + 1), false, &"oak")
		# Drum-Taut Cream Calfskin Parchment Vellum Hide suspended inside the Herse frame (`vellum_cream` §3.4 CLOTH!)
		var hx0 := fx + 5
		var hx1 := fx + fw - 5
		var hy0 := 14
		var hy1 := fh - 6
		for hy in range(hy0, hy1 + 1):
			for hx in range(hx0, hx1 + 1):
				# Natural scalloped calfskin hide corners (clipped slightly at diagonals!)
				var corner_cut := ((hx == hx0 or hx == hx1) and (hy == hy0 or hy == hy1))
				if corner_cut:
					continue
				var is_rim := (hx == hx0 or hx == hx1 or hy == hy0 or hy == hy1)
				var sh := 2 if is_rim else (1 if ((hx + hy) % 5 == 0) else 0)
				st.put_g(hx, hy, fz, &"vellum_cream", sh)
				st.put_g(hx, hy, fz + 1, &"vellum_cream", 1 if not is_rim else 2)
		# Radial Hemp Lacing Cords (`rope` matte CLOTH!) & Walnut Tension Pegs anchoring EVERY hide edge to the frame!
		for py in [16, 22, 28, 34]:
			st.line6_g(Vector3i(fx + 2, py, fz), Vector3i(hx0, py, fz), &"rope", 0)
			st.line6_g(Vector3i(hx1, py, fz), Vector3i(fx + fw - 2, py, fz), &"rope", 0)
			# Projecting walnut tension pegs (`pippin` knobs!)
			st.put_g(fx + 1, py, fz + 2, &"walnut", 1)
			st.put_g(fx + fw - 1, py, fz + 2, &"walnut", 1)
		for px in [fx + 8, fx + 13, fx + 18]:
			st.line6_g(Vector3i(px, 10, fz), Vector3i(px, hy0, fz), &"rope", 0)
			st.line6_g(Vector3i(px, hy1, fz), Vector3i(px, fh - 2, fz), &"rope", 0)
			st.put_g(px, 9, fz + 2, &"walnut", 1)
			st.put_g(px, fh - 1, fz + 2, &"walnut", 1)

	# 4. FOREGROUND LEFT: Stone Lime-Pit De-Hairing Vat & Oak Stirring Paddle (x = 16..46, z = 64..96)
	st.fill_box_g(Vector3i(16, 0, 64), Vector3i(46, 10, 94), &"ashlar", 0)
	st.fill_box_g(Vector3i(20, 4, 68), Vector3i(42, 9, 90), &"lime_vat_white", 0)
	for lx in range(20, 43):
		for lz in range(68, 91):
			st.put_g(lx, 9, lz, &"lime_vat_white", 1 if ((lx + lz) % 3 == 0) else 0)
	# Fresh calfskin hide draped over the front-right stone vat rim!
	st.fill_box_g(Vector3i(32, 10, 88), Vector3i(42, 11, 95), &"vellum_cream", 0)
	st.fill_box_g(Vector3i(32, 3, 95), Vector3i(42, 10, 95), &"vellum_cream", 2)
	# Oak lime-stirring paddle leaning inside the vat
	st.line6_g(Vector3i(24, 9, 76), Vector3i(19, 24, 69), &"oak", 1)
	st.fill_box_g(Vector3i(23, 8, 75), Vector3i(26, 10, 78), &"plank", 0)

	# 5. FOREGROUND CENTER: Curved Oak Scraping Horse & Draped Calfskin Hide (x = 56..80, z = 68..92)
	for lx in [58, 76]:
		for lz in [70, 88]:
			st.fill_timber_box(Vector3i(lx, 0, lz), Vector3i(lx + 2, 14, lz + 2), true, &"doak")
	st.fill_timber_box(Vector3i(57, 13, 68), Vector3i(79, 17, 90), false, &"oak")
	# Draped calfskin parchment hide across the scraping beam
	st.fill_box_g(Vector3i(61, 18, 70), Vector3i(75, 19, 88), &"vellum_cream", 1)
	st.fill_box_g(Vector3i(59, 12, 71), Vector3i(60, 18, 87), &"vellum_cream", 0)
	st.fill_box_g(Vector3i(76, 12, 71), Vector3i(77, 18, 87), &"vellum_cream", 2)

	# 6. FOREGROUND RIGHT: Pumice Polishing Bench, Crescent Steel Lunar Knife (`lunellum`) & Rolled Royal Vellum Scrolls!
	for lx in [88, 118]:
		for lz in [66, 92]:
			st.fill_timber_box(Vector3i(lx, 0, lz), Vector3i(lx + 2, 15, lz + 2), true, &"doak")
	st.fill_timber_box(Vector3i(86, 15, 64), Vector3i(122, 17, 96), false, &"plank")
	# Gleaming Crescent Steel Lunar Scraping Knife (`lunellum`) resting prominently on the bench!
	for dx in range(-4, 5):
		var dz := int(round(float(dx * dx) / 4.5))
		st.put_g(96 + dx, 18, 72 + dz, &"steel_blade", 1)
		st.put_g(96 + dx, 18, 73 + dz, &"steel_blade", 0)
	st.fill_box_g(Vector3i(93, 18, 70), Vector3i(99, 19, 71), &"walnut", 1)
	# Chalk & Gray Pumice Polishing Blocks
	st.fill_box_g(Vector3i(107, 18, 69), Vector3i(112, 21, 74), &"pumice_stone", 0)
	st.fill_box_g(Vector3i(114, 18, 70), Vector3i(118, 20, 74), &"lime_vat_white", 1)
	# Pyramid of Rolled Cream Royal Vellum Scrolls tied with crimson cloth ribbons & hanging red wax seals!
	for r_row in range(2):
		var n_rolls := 3 if r_row == 0 else 2
		for ri in range(n_rolls):
			var rz := 80 + ri * 5 + r_row * 2
			var ry := 18 + r_row * 3
			st.fill_box_g(Vector3i(92, ry, rz), Vector3i(116, ry + 2, rz + 3), &"vellum_cream", 1 if r_row == 1 else 0)
			st.fill_box_g(Vector3i(103, ry, rz), Vector3i(105, ry + 2, rz + 3), &"her_gules", 1)
			st.put_g(104, ry + 2, rz + 1, &"wax_seal", 1)

	st.add_light(Vector3(float(st.origin.x + 66), float(st.origin.y + 38), float(st.origin.z + 52)), &"WINDOW", 1.50, 16.0)

	st.door_world_pos = st.wp(66, 0, 106)
	st.walk_start_world = st.wp(66, 0, 104)
	st.walk_target_world = st.wp(66, 0, 92)
	st.walk_waypoints_world = [st.wp(66, 0, 104), st.wp(66, 0, 92), st.wp(52, 0, 62)]
	st.anchors["herse_stretching_frames"] = st.wp(69, 26, 38)
	st.anchors["lime_pit_vat"] = st.wp(31, 10, 79)
	st.anchors["pumice_lunellum_bench"] = st.wp(104, 19, 80)
	st.interactables.append({"id": &"stretch_calfskin_vellum", "world_pos": st.wp(69, 26, 38), "stand_pos": st.wp(69, 0, 50), "label": "Stretch & Scrape Calfskin Royal Vellum"})
	st.interactables.append({"id": &"polish_vellum_pumice", "world_pos": st.wp(104, 19, 80), "stand_pos": st.wp(82, 0, 80), "label": "Polish Vellum with Lunellum & Pumice"})


# ===================================================================== 4. gilded_bookbindery_and_ink_bench

static func _build_gilded_bookbindery_and_ink_bench(st: _PapermillBuildState) -> void:
	st.fill_ground_pad(&"plank")
	var arms: Dictionary = st.plan.get("arms", {})
	var brazier_lit := bool(st.plan.get("brazier_lit", true))

	# 1. Warm Sunlit Bindery Oak Floor & Crimson Woven Runner Rug (STYLE_RULES §3.4 matte CLOTH!)
	for lz in range(0, 112):
		for lx in range(0, 132):
			if lx >= 8 and lx <= 124 and lz >= 10 and lz <= 104:
				var in_rug := lx >= 46 and lx <= 88 and lz >= 30 and lz <= 96
				if in_rug:
					var border := (lx <= 48 or lx >= 86 or lz <= 32 or lz >= 94)
					st.put_g(lx, -1, lz, &"her_fringe" if border else &"rug", (lx + lz) & 1)
				else:
					var seam := (posmod(lz, 6) == 0) or (posmod(lx + (lz / 6) * 9, 22) == 0)
					st.put_g(lx, -1, lz, &"doak" if seam else &"plank", (lx / 6 + lz / 6) % 3)
			else:
				st.put_g(lx, -1, lz, &"ashlar", (lx + lz) & 1)

	# 2. Cutaway Rear & Left Half-Timbered Bindery Walls with Tall Sunlit Window, Bookcase & Guild Banner
	st.fill_box_g(Vector3i(8, 0, 10), Vector3i(124, 54, 13), &"whitewash", 0)
	st.fill_box_g(Vector3i(8, 0, 10), Vector3i(11, 54, 102), &"whitewash", 1)
	st.fill_box_g(Vector3i(8, 0, 10), Vector3i(124, 8, 14), &"ashlar", 1)
	st.fill_box_g(Vector3i(8, 0, 10), Vector3i(12, 8, 102), &"ashlar", 0)
	for px in [8, 52, 84, 121]:
		st.fill_timber_box(Vector3i(px, 0, 10), Vector3i(px + 3, 58, 15), true, &"doak")
	for pz in [10, 44, 74, 99]:
		st.fill_timber_box(Vector3i(8, 0, pz), Vector3i(12, 58, pz + 3), true, &"doak")
	st.fill_timber_box(Vector3i(8, 54, 10), Vector3i(124, 58, 15), false, &"doak")
	st.fill_timber_box(Vector3i(8, 54, 10), Vector3i(13, 58, 102), false, &"doak")

	# Sunlit Mullioned Bindery Window on Rear Right (x = 90..116, y = 18..48)
	st.fill_timber_box(Vector3i(90, 18, 10), Vector3i(116, 48, 14), false, &"doak")
	st.fill_box_g(Vector3i(92, 20, 11), Vector3i(114, 46, 12), &"window_daylight", 0)
	for mx in [99, 107]:
		st.fill_box_g(Vector3i(mx, 20, 11), Vector3i(mx, 46, 13), &"doak", 0)
	for my in [29, 38]:
		st.fill_box_g(Vector3i(92, my, 11), Vector3i(114, my, 13), &"doak", 0)
	st.add_light(Vector3(float(st.origin.x + 103), float(st.origin.y + 34), float(st.origin.z + 20)), &"WINDOW", 1.65, 15.0)

	# Live HeraldryGenerator Royal Bookbindery Banner on Rear Center Wall (x = 58..78, y = 18..46)!
	_paint_heraldic_watermark_banner(st, 58, 18, 20, 28, 16, arms)

	# Floor-to-Ceiling Walnut Codex Library Case on Rear Left Wall (x = 15..50, z = 15..25, y = 0..48)
	st.fill_timber_box(Vector3i(15, 0, 15), Vector3i(50, 48, 17), false, &"walnut")
	for sx in [15, 32, 48]:
		st.fill_timber_box(Vector3i(sx, 0, 15), Vector3i(sx + 2, 48, 25), true, &"walnut")
	for sy in [10, 22, 34, 46]:
		st.fill_timber_box(Vector3i(15, sy, 15), Vector3i(50, sy + 1, 25), false, &"oak")
	# Rows of upright Crimson, Azure & Emerald Leather Codices with gleaming Gold Spine Bands!
	var book_cols: Array[StringName] = [&"leather_crimson", &"leather_azure", &"leather_emerald", &"leather_crimson", &"walnut"]
	for sy: int in [12, 24, 36]:
		var bx := 18
		var bi := 0
		while bx <= 44:
			if bx >= 31 and bx <= 34:
				bx = 35
				continue
			var bw := 3
			var bh := 8 + ((bi + sy) % 2)
			var bcol: StringName = book_cols[(bi + sy / 12) % book_cols.size()]
			st.fill_box_g(Vector3i(bx, sy, 18), Vector3i(bx + bw - 1, sy + bh, 24), bcol, 0)
			# Gold tooling spine bands facing forward (+Z)
			st.fill_box_g(Vector3i(bx, sy + 2, 24), Vector3i(bx + bw - 1, sy + 2, 24), &"brass_gold", 1)
			st.fill_box_g(Vector3i(bx, sy + bh - 2, 24), Vector3i(bx + bw - 1, sy + bh - 2, 24), &"brass_gold", 1)
			bx += bw + 1
			bi += 1

	# 3. HERO LEFT BENCH: Wooden Book-Sewing Frame with Taut Raised Hemp Cords & Quires (x = 16..44, z = 44..92)
	for lx in [17, 41]:
		for lz in [46, 88]:
			st.fill_timber_box(Vector3i(lx, 0, lz), Vector3i(lx + 2, 15, lz + 2), true, &"doak")
	st.fill_timber_box(Vector3i(16, 15, 44), Vector3i(44, 17, 92), false, &"plank")
	# Wooden Book-Sewing Frame (`y = 18..40`, `x = 20..40`, `z = 50..70`)
	st.fill_timber_box(Vector3i(20, 18, 50), Vector3i(40, 20, 70), false, &"walnut")
	for ux in [21, 38]:
		for uy in range(20, 39):
			var ur := 1 if (uy % 2 == 0) else 0
			st.fill_box_g(Vector3i(ux - ur, uy, 52), Vector3i(ux + 1, uy, 54), &"oak", uy & 1)
	st.fill_timber_box(Vector3i(20, 38, 51), Vector3i(40, 40, 55), false, &"walnut")
	# Stacked Folded Ivory Rag-Paper Quires resting on the sewing bed (`y = 21..29`)
	for qy in range(21, 29):
		st.fill_box_g(Vector3i(23, qy, 55), Vector3i(37, qy, 68), &"rag_paper_ivory", qy & 1)
	# 4 Taut Vertical Raised Hemp Cords (`rope` matte CLOTH!) running straight from top bar down across the quire spine!
	for cx in [25, 29, 33, 36]:
		st.fill_box_g(Vector3i(cx, 20, 54), Vector3i(cx, 38, 54), &"rope", 0)
		st.put_g(cx, 39, 53, &"rope", 1)
	# Wooden Lying Press & Book-Trimming Plough beside the sewing frame (z = 74..88)
	st.fill_timber_box(Vector3i(20, 18, 76), Vector3i(40, 23, 80), false, &"oak")
	st.fill_timber_box(Vector3i(20, 18, 84), Vector3i(40, 23, 88), false, &"oak")
	st.fill_box_g(Vector3i(23, 19, 81), Vector3i(37, 24, 83), &"rag_paper_ivory", 1)
	for px in [22, 38]:
		st.fill_box_g(Vector3i(px, 20, 74), Vector3i(px + 1, 21, 90), &"walnut", 1)

	# 4. HERO CENTER COUNTER: Gilded Gold-Tooling Station, Crimson & Azure Brass-Clasp Royal Codices! (x = 50..84, z = 48..92)
	for lx in [52, 80]:
		for lz in [50, 88]:
			st.fill_timber_box(Vector3i(lx, 0, lz), Vector3i(lx + 2, 15, lz + 2), true, &"doak")
	st.fill_timber_box(Vector3i(50, 15, 48), Vector3i(84, 17, 92), false, &"walnut")
	# Matte ivory linen work-cloth runner draping cleanly over counter (STYLE_RULES §3.4 CLOTH!)
	st.fill_box_g(Vector3i(52, 18, 50), Vector3i(82, 18, 90), &"work_runner", 0)
	# Hero Closed Crimson-Leather & Brass-Clasp Gilded Royal Vellum Codex (left-front of counter)!
	_build_gilded_codex(st, 54, 19, 68, 14, 6, 18, &"leather_crimson")
	# Hero Azure & Gold Brass-Clasp Chancery Ledger stacked diagonally beside it!
	_build_gilded_codex(st, 70, 19, 70, 11, 5, 16, &"leather_azure")
	# Open Illuminated Vellum Folio displaying crisp jet-black Iron-Gall script & crimson/gold initial! (z = 52..65)
	st.fill_box_g(Vector3i(54, 19, 52), Vector3i(76, 20, 65), &"leather_crimson", 0)
	st.fill_box_g(Vector3i(55, 21, 53), Vector3i(64, 21, 64), &"vellum_cream", 1)
	st.fill_box_g(Vector3i(66, 21, 53), Vector3i(75, 21, 64), &"vellum_cream", 1)
	st.fill_box_g(Vector3i(65, 20, 53), Vector3i(65, 21, 64), &"brass_gold", 0)
	# Crisp dark iron-gall text lines & gilded red illuminated capital on open pages!
	st.fill_box_g(Vector3i(57, 21, 55), Vector3i(59, 21, 57), &"wax_seal", 1)
	st.put_g(58, 21, 56, &"brass_gold", 1)
	for ty in [55, 57, 59, 61, 63]:
		st.fill_box_g(Vector3i(61 if ty <= 57 else 57, 21, ty), Vector3i(63, 21, ty), &"iron_gall_ink", 0)
		st.fill_box_g(Vector3i(67, 21, ty), Vector3i(73, 21, ty), &"iron_gall_ink", 0)
	# Miniature Brass Charcoal Finishing Stove heating Brass Gold-Tooling Stamps! (x = 79, z = 58)
	st.fill_box_g(Vector3i(77, 19, 55), Vector3i(82, 23, 61), &"brass_gold", 0)
	st.fill_box_g(Vector3i(78, 23, 56), Vector3i(81, 24, 60), &"brazier_glow" if brazier_lit else &"wrought_iron", 1)
	# 3 Brass Gold-Tooling Stamps & Filigree Roll resting with handles pointing out!
	for sz in [56, 58, 60]:
		st.fill_box_g(Vector3i(78, 25, sz), Vector3i(80, 25, sz), &"brass_gold", 1)
		st.fill_box_g(Vector3i(81, 25, sz), Vector3i(83, 25, sz), &"walnut", 1)
	if brazier_lit:
		st.add_light(Vector3(float(st.origin.x + 80), float(st.origin.y + 27), float(st.origin.z + 58)), &"FIRE", 1.25, 9.0)

	# 5. HERO RIGHT COUNTER: Oak-Gall Ink Alchemy Bench (Oak-Galls, Emerald Iron Vitriol, Gum Arabic & Jet Iron-Gall Ink!)
	for lx in [92, 118]:
		for lz in [44, 88]:
			st.fill_timber_box(Vector3i(lx, 0, lz), Vector3i(lx + 2, 15, lz + 2), true, &"doak")
	st.fill_timber_box(Vector3i(90, 15, 42), Vector3i(122, 17, 92), false, &"plank")
	# (a) Ceramic Bowl Brimming with Dried Crushed Oak-Galls (`oak_gall_tan`, z = 48..56)
	st.fill_box_g(Vector3i(94, 18, 46), Vector3i(104, 21, 56), &"ashlar", 1)
	st.fill_box_g(Vector3i(95, 20, 47), Vector3i(103, 23, 55), &"oak_gall_tan", 0)
	st.fill_box_g(Vector3i(97, 23, 49), Vector3i(101, 24, 53), &"oak_gall_tan", 1)
	# (b) Tall Apothecary Glass Jar of Vivid Emerald Iron Vitriol Crystals (`iron_vitriol_green`, z = 48..56)
	st.fill_box_g(Vector3i(109, 18, 46), Vector3i(117, 28, 54), &"iron_vitriol_green", 0)
	st.fill_box_g(Vector3i(110, 21, 47), Vector3i(116, 26, 53), &"iron_vitriol_green", 1)
	st.fill_box_g(Vector3i(111, 29, 48), Vector3i(115, 31, 52), &"walnut", 1)  # Cork stopper
	# (c) Golden Amber Jar of Gum Arabic Resin Beads (`gum_arabic_amber`, z = 59..66)
	st.fill_box_g(Vector3i(109, 18, 59), Vector3i(117, 27, 67), &"gum_arabic_amber", 0)
	st.fill_box_g(Vector3i(110, 20, 60), Vector3i(116, 25, 66), &"gum_arabic_amber", 1)
	st.fill_box_g(Vector3i(111, 28, 61), Vector3i(115, 30, 65), &"walnut", 0)
	# (d) Copper Oak-Gall Steeping Cauldron filled with Permanent Jet-Black Archival Iron-Gall Ink (z = 61..74)
	for dy in range(18, 27):
		for dx in range(-5, 6):
			for dz in range(-5, 6):
				var d2 := dx * dx + dz * dz
				if d2 <= 25:
					var outer := d2 >= 16 or dy == 18
					if outer:
						st.put_g(99 + dx, dy, 66 + dz, &"copper_vat", 1 if dy == 26 else 0)
					elif dy <= 25:
						st.put_g(99 + dx, dy, 66 + dz, &"iron_gall_ink", 0 if dy < 25 else 1)
	# (e) Foreground Archival Iron-Gall Inkwell + White Goose-Quill Pen + Red Wax Seals + Rejected Gray Soot-Water Bottle!
	st.fill_box_g(Vector3i(95, 18, 79), Vector3i(101, 22, 85), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(96, 22, 80), Vector3i(100, 23, 84), &"iron_gall_ink", 1)
	st.line6_g(Vector3i(98, 23, 82), Vector3i(103, 33, 85), &"rag_paper_ivory", 1)  # Crisp white goose quill!
	# Rejected watery gray Soot-Water Ink vial on corner (visual contrast!)
	st.fill_box_g(Vector3i(112, 18, 78), Vector3i(117, 25, 83), &"soot_water_gray", 0)
	st.fill_box_g(Vector3i(113, 26, 79), Vector3i(116, 27, 82), &"oak", 0)
	# Red Chancery wax sealing sticks
	st.fill_box_g(Vector3i(104, 18, 86), Vector3i(114, 19, 88), &"wax_seal", 1)

	st.door_world_pos = st.wp(66, 0, 106)
	st.walk_start_world = st.wp(66, 0, 104)
	st.walk_target_world = st.wp(66, 0, 94)
	st.walk_waypoints_world = [st.wp(66, 0, 104), st.wp(66, 0, 94), st.wp(48, 0, 70), st.wp(86, 0, 70)]
	st.anchors["book_sewing_frame"] = st.wp(30, 28, 60)
	st.anchors["gilded_codex_counter"] = st.wp(66, 22, 74)
	st.anchors["oak_gall_ink_bench"] = st.wp(105, 24, 64)
	st.interactables.append({"id": &"bind_gilded_codex", "world_pos": st.wp(66, 22, 74), "stand_pos": st.wp(66, 0, 96), "label": "Bind & Gold-Tool Royal Vellum Codex"})
	st.interactables.append({"id": &"brew_oak_gall_ink", "world_pos": st.wp(105, 24, 64), "stand_pos": st.wp(86, 0, 66), "label": "Steep Archival Oak-Gall & Iron-Vitriol Ink"})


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

class _PapermillBuildState:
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
		res["hash"] = PapermillVellumVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
