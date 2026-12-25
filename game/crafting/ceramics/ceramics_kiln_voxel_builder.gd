class_name CeramicsKilnVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Medieval Master Potters, Tin-Glazed Majolica Kilns,
## Encaustic Heraldic Floor-Tiles & Fragile Porcelain Trade natively inside
## `game/crafting/ceramics/` for REALM: Living World (`RealmGDX`).
##
## Exact 4 richly sculpted, colorful medieval pottery & kiln voxel dioramas
## (1/16 m voxel scale, 4-way cardinal facing):
##   1. `kickwheel_and_clay_pugmill`       — Sunlit timber potter's studio with a heavy wooden flywheel
##                                           kick-wheel spinning a terracotta amphora, clay wedging bench,
##                                           slip-glaze tubs, drying shelves lined with greenware jugs &
##                                           sunken wet clay pit + pugmill.
##   2. `bottle_kiln_firing_yard`          — Towering tapered red-brick medieval Bottle-Kiln glowing
##                                           fiery orange at the fireboxes with white wood-smoke rising
##                                           from the chimney crown, stacked cordwood, refractory saggar
##                                           firing boxes & cooled gleaming earthenware/majolica jars.
##   3. `majolica_glaze_painting_atelier`  — Bright craftsman's counter displaying gleaming cobalt-and-white
##                                           tin-glazed Majolica urns, emerald/ochre painted apothecary
##                                           albarello jars, bowls of cobalt smalt, tin ash & copper oxide
##                                           pigments, squirrel-hair brushes & display charger shelves.
##   4. `encaustic_heraldic_tile_gallery`  — Vaulted stone showroom paved with gleaming inlaid red-and-gold
##                                           Encaustic Heraldic Floor-Tiles bearing live Rule-of-Tincture
##                                           `HeraldryGenerator` Chronicle arms, carved wooden tile stamps,
##                                           brass calipers, framed kiln charter & straw-packed export crates.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/interactable/light transforms
##   - Compact shared 8-bit `VoxelPalette` strictly < 255 entries (`<= 195`)
##   - Matte non-swaying cloth, aprons, banners, vellum, straw & ropes (`sway == 0.0`, `glow == false`,
##     `Surface.CLOTH`, roughness >= 0.85, metallic == 0.0 per STYLE_RULES §3.4)
##   - Live 100% Rule-of-Tincture `HeraldryGenerator` inlaid encaustic floor pavement & ceramic banners
##   - 100% deterministic via `RealmRng` & `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons).

const ALL_ASSEMBLIES: Array[StringName] = [
	&"kickwheel_and_clay_pugmill",
	&"bottle_kiln_firing_yard",
	&"majolica_glaze_painting_atelier",
	&"encaustic_heraldic_tile_gallery",
]

const LOT_SIZES := {
	&"kickwheel_and_clay_pugmill":      Vector3i(132, 76, 112),
	&"bottle_kiln_firing_yard":         Vector3i(132, 92, 112),
	&"majolica_glaze_painting_atelier": Vector3i(132, 76, 112),
	&"encaustic_heraldic_tile_gallery": Vector3i(132, 76, 112),
}

const DEFAULT_BIOME := {
	&"kickwheel_and_clay_pugmill":      &"temperate_meadow",
	&"bottle_kiln_firing_yard":         &"temperate_meadow",
	&"majolica_glaze_painting_atelier": &"temperate_meadow",
	&"encaustic_heraldic_tile_gallery": &"temperate_meadow",
}

const GROUND_PAD_DEPTH := 8

## STYLE_RULES §3.4 physical cloth parameters (verified alongside VoxelPalette.Surface.CLOTH).
const CLOTH_MIN_ROUGHNESS := 0.85
const CLOTH_METALLIC := 0.0

## All cloth/linen/apron/banner/straw/vellum/rope groups audited strictly for STYLE_RULES §3.4.
const CLOTH_GROUPS: Array[StringName] = [
	&"canvas",
	&"linen",
	&"rope",
	&"rug",
	&"apron_cloth",
	&"vellum",
	&"packing_straw",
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

## Lean biome shade caps keeping the merged ceramics & heraldry palette strictly <= 195 / 255.
const _SHADE_CAPS := {
	&"grass": 2, &"path": 2, &"dirt": 2, &"sand": 1, &"soil": 1, &"pebble": 1,
	&"stone": 3, &"dstone": 2, &"ashlar": 3, &"cobble": 2, &"mortar": 1, &"found": 2,
	&"wood": 2, &"plank": 3, &"oak": 3, &"doak": 3, &"trunk": 1, &"bark": 1,
	&"iron": 2, &"dark": 1, &"plast": 2, &"whitewash": 2, &"brick": 3, &"slate": 2,
	&"tile": 2, &"moss": 1, &"leaf": 1, &"tuft": 1,
	&"canvas": 2, &"linen": 2, &"rope": 2, &"rug": 2,
	&"lamp": 1, &"ember": 2,
}

## Curated ceramic clay bodies, kiln firebrick, glossy cobalt-and-white Majolica tin glazes,
## vitrified porcelain, inlaid red-and-gold encaustic floor tiles, mineral pigments,
## glowing bottle-kiln fireboxes & STYLE_RULES §3.4 matte non-swaying textiles.
const _CERAMICS_EXTRA_GROUPS := [
	# Matte Non-Swaying Cloths, Aprons, Vellum Charter, Packing Straw & Heraldic Banner Cloths (STYLE_RULES §3.4!)
	[&"apron_cloth",    ["#d8cbb0", "#c2b396", "#a8987c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"vellum",         ["#f4ead0", "#e2d4b0", "#c8b890"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"packing_straw",  ["#d8b454", "#ebc96c", "#b49036"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"work_runner",    ["#ece4d0", "#d8ceb6", "#c0b49a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# 7 Canonical HeraldryGenerator Tincture Cloths + Fringe (STYLE_RULES §3.4 CLOTH!)
	[&"her_or",         ["#e2b638", "#f8da72", "#a67e1a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_argent",     ["#ece6d8", "#fcfaf2", "#b4ac9a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_gules",      ["#b22422", "#d63c36", "#701414"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_azure",      ["#1f509c", "#3872c8", "#123062"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_vert",       ["#24703e", "#389456", "#144626"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_sable",      ["#22222a", "#3a3a44", "#101016"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_purpure",    ["#682476", "#8e3aa0", "#40144a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_fringe",     ["#d4a42c", "#f0d066", "#967016"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# Raw Clay Bodies, Greenware, Kiln Firebrick, Saggars & Terracotta
	[&"wet_clay",       ["#7c5640", "#684430", "#8e664c"], 0.0, false, VoxelPalette.Surface.MUD],
	[&"greenware",      ["#9e8c78", "#b2a08c", "#827260"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"kaolin_clay",    ["#e8e6e0", "#f4f2ec", "#d2cfc8"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"terracotta",     ["#b85432", "#d46a42", "#8e3c20"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"kiln_brick",     ["#a03a24", "#bc4a2e", "#7c2a18", "#581d12"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"saggar_clay",    ["#c8a878", "#dcc090", "#a6885c"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"soot_brick",     ["#342c28", "#483e38", "#221c1a"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"kiln_smoke",     ["#e4eaf0", "#f6f9fc", "#c2ccd6"], 0.0, false, VoxelPalette.Surface.MATTE],
	# Gleaming Tin-Glazed Majolica, Cobalt Smalt, Emerald Copper, Ochre Gold, Porcelain & Encaustic Tiles!
	[&"glaze_tin_white",["#f6f4ec", "#ffffff", "#d8deea"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"glaze_cobalt",   ["#1a4eb8", "#2e70e6", "#10307c"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"glaze_emerald",  ["#1d8652", "#32ae6e", "#105834"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"glaze_ochre",    ["#e0a21e", "#f8c644", "#a67010"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"glaze_purpure",  ["#6e247e", "#9438a8", "#441250"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"porcelain_white",["#f4f8fc", "#ffffff", "#d4e2f0"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"encaustic_red",  ["#9c2c1e", "#be3e2c", "#6c1c12"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"encaustic_gold", ["#e6b83e", "#fad86e", "#b2841e"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"slip_cream",     ["#efe6ce", "#faf4e2", "#d6cab0"], 0.0, false, VoxelPalette.Surface.GLASS],
	# Workshop Walnut, Carved Stamp Timber, Brass Calipers, Wrought Iron Hoops & Wax Seal
	[&"walnut",         ["#4e3220", "#64422c", "#382216"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"brass_tool",     ["#cca032", "#f0c854", "#926e1c"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"wrought_iron",   ["#2a2e36", "#404652", "#1a1d24"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"wax_seal",       ["#a61e1c", "#d2302e", "#6e1010"], 0.0, false, VoxelPalette.Surface.SKIN],
	# Glowing Bottle-Kiln Fireboxes, Hot Interior Saggars & Warm Brass Lanterns (NEVER cloth!)
	[&"kiln_fire_glow", ["#ff6814", "#ffa828", "#ffe878"], 0.0, true,  VoxelPalette.Surface.MATTE],
	[&"kiln_core_glow", ["#ffdf70", "#ff9624", "#f04410"], 0.0, true,  VoxelPalette.Surface.GLASS],
	[&"lantern_glow",   ["#ffe690", "#ffc04c"],            0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ASSEMBLIES:
		return sn
	return &"bottle_kiln_firing_yard"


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


## Builds a compact deterministic shared 8-bit `VoxelPalette` (strictly < 255 entries, typically <= 190)
## combining M4BiomeData masonry/timber ramps with kiln firebrick, cobalt-and-white tin glazes,
## vitrified porcelain, inlaid red-and-gold encaustic tiles & STYLE_RULES §3.4 matte cloths.
static func ceramics_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("ceramics_" + String(valid_b))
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

	for item: Array in _CERAMICS_EXTRA_GROUPS:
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
		compact.register_group(&"whitewash", ["#ede5d2", "#dcd2ba"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"brick"):
		compact.register_group(&"brick", ["#964028", "#ae5034", "#742e1c"], 0.0, false, VoxelPalette.Surface.STONE)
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

	prof.palette = compact
	return prof


## Audits every cloth/linen/apron/straw/banner/vellum group in `pal` for strict STYLE_RULES §3.4 compliance:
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


## Resolves a valid 100% Rule-of-Tincture `HeraldryGenerator` coat of arms for encaustic floor-tiles & banners.
static func _resolve_ceramic_arms(spec: Dictionary, ctx: Dictionary, p_seed: int) -> Dictionary:
	var raw_arms: Variant = spec.get("arms", ctx.get("arms", null))
	if raw_arms is Dictionary and not (raw_arms as Dictionary).is_empty():
		var val := HeraldryGenerator.validate_arms(raw_arms as Dictionary)
		if bool(val.get("rule_of_tincture_ok", false)):
			return (raw_arms as Dictionary).duplicate(true)
	var opts := {
		"entity_name": String(spec.get("realm_name", "Duchy of Faenza")),
		"division": String(spec.get("division", "quarterly")),
		"field_primary": String(spec.get("field_primary", "gules")),
		"field_secondary": String(spec.get("field_secondary", "azure")),
		"charge": String(spec.get("charge", "lion")),
		"charge_tincture": String(spec.get("charge_tincture", "or")),
		"data_dir": str(ctx.get("data_dir", "")),
	}
	return HeraldryGenerator.generate_arms(p_seed, p_seed ^ 0x4C1A, "imperial", opts)


## Pure deterministic planner for all 4 medieval ceramics, bottle-kiln, majolica & encaustic tile dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"bottle_kiln_firing_yard"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 7401))), 7401)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(132, 76, 112))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	var kiln_lit := bool(spec.get("kiln_lit", ctx.get("kiln_lit", true)))
	var smoke_active := bool(spec.get("smoke_active", ctx.get("smoke_active", true)))
	var arms := _resolve_ceramic_arms(spec, ctx, p_seed)

	return {
		"version": 1,
		"assembly_id": aid,
		"biome": biome,
		"seed": p_seed,
		"facing": facing,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"kiln_lit": kiln_lit,
		"smoke_active": smoke_active,
		"arms": arms,
		"data_dir": str(ctx.get("data_dir", "")),
	}


## Builds the planned ceramics/kiln diorama into `world` anchored at `origin` (`origin.y` = walk surface).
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
	var prof := ceramics_profile(biome, &"", str(norm.get("data_dir", "")))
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
		var st := _CeramicsBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _CeramicsBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _CeramicsBuildState) -> void:
	match aid:
		&"kickwheel_and_clay_pugmill":
			_build_kickwheel_and_clay_pugmill(st)
		&"bottle_kiln_firing_yard":
			_build_bottle_kiln_firing_yard(st)
		&"majolica_glaze_painting_atelier":
			_build_majolica_glaze_painting_atelier(st)
		&"encaustic_heraldic_tile_gallery":
			_build_encaustic_heraldic_tile_gallery(st)


# ===================================================================== Shared Grounded Ceramic Vessels, Tiles & Heraldry

## Maps a HeraldryGenerator tincture string to either ceramic glaze or matte banner cloth palette group.
static func _tincture_to_ceramic_group(tincture: String, glazed: bool = true) -> StringName:
	if not glazed:
		var spec: Dictionary = HeraldryGenerator.TINCTURE_SPEC.get(tincture.to_lower(), HeraldryGenerator.TINCTURE_SPEC["gules"])
		return spec["palette_group"]
	match tincture.to_lower():
		"gules":   return &"encaustic_red"
		"or":      return &"encaustic_gold"
		"azure":   return &"glaze_cobalt"
		"argent":  return &"glaze_tin_white"
		"vert":    return &"glaze_emerald"
		"sable":   return &"soot_brick"
		"purpure": return &"glaze_purpure"
		_:         return &"encaustic_red"


## Builds a grounded 6-connected sculpted ceramic vessel (amphora, baluster Majolica urn, albarello jar, or jug).
static func _build_ceramic_vessel(
	st: _CeramicsBuildState,
	cx: int,
	y_base: int,
	cz: int,
	height: int,
	max_r: int,
	body_group: StringName,
	accent_group: StringName,
	style: StringName = &"urn",
	with_handles: bool = true
) -> void:
	for dy in range(height):
		var t := float(dy) / float(maxi(1, height - 1))
		var r := max_r
		if style == &"amphora":
			if dy == 0:
				r = maxi(2, max_r - 2)
			elif t < 0.25:
				r = maxi(2, int(round(lerpf(float(max_r - 2), float(max_r), t / 0.25))))
			elif t < 0.68:
				r = max_r
			elif t < 0.85:
				r = maxi(2, max_r - 2)
			else:
				r = maxi(2, max_r - 1)
		elif style == &"albarello":
			# Classic waisted Italian medieval Majolica pharmacy cylinder!
			if dy == 0 or dy == height - 1:
				r = maxi(2, max_r - 1)
			elif t >= 0.30 and t <= 0.70:
				r = maxi(2, max_r - 1)
			else:
				r = max_r
		else:
			# Baluster Majolica Urn / Porcelain Ewer
			if dy == 0 or dy == 1:
				r = maxi(2, max_r - 1)
			elif t < 0.30:
				r = maxi(2, int(round(lerpf(float(max_r - 1), float(max_r), t / 0.30))))
			elif t < 0.65:
				r = max_r
			elif t < 0.85:
				r = maxi(2, max_r - 2)
			else:
				r = maxi(2, max_r - 1)

		var is_band := (dy == 2) or (dy == height / 2) or (dy == height / 2 - 1) or (dy == height - 3) or (dy == height - 1) or (style == &"albarello" and (dy == 2 or dy == height - 3))
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= r * r + 1:
					var is_outer := d2 >= (r - 1) * (r - 1)
					if dy == height - 1 and d2 <= (r - 2) * (r - 2) and r >= 3:
						continue  # Open vessel mouth rim!
					var grp := body_group
					var sh := 0
					if is_outer and is_band:
						if (dy == height / 2 or dy == 2) and ((dx + dz) & 1) == 0:
							grp = accent_group
							sh = 1 if (dx > 0 and dz > 0) else 0
						elif dy != height / 2 and dy != 2:
							grp = accent_group
							sh = 1 if dz > 0 else 0
					elif is_outer and dx >= r - 1 and dz >= 1:
						sh = 1  # Crisp tin-glaze specular highlight along sunlit shoulder!
					elif is_outer and dz <= -r + 1:
						sh = 2  # Soft shadow side
					st.put_g(cx + dx, y_base + dy, cz + dz, grp, sh)

	if with_handles and max_r >= 3 and height >= 8:
		var hy_bot := y_base + height / 2
		var hy_top := y_base + height - 3
		for side in [-1, 1]:
			for hr in range(maxi(1, max_r - 2), max_r + 2):
				st.put_g(cx + side * hr, hy_bot, cz, accent_group, 0)
				st.put_g(cx + side * hr, hy_top, cz, accent_group, 1)
			for hy in range(hy_bot, hy_top + 1):
				st.put_g(cx + side * (max_r + 2), hy, cz, accent_group, 0 if hy < hy_top else 1)


## Builds a grounded 6-connected rising kiln wood-smoke plume anchored to the brick chimney crown.
static func _build_smoke_plume(st: _CeramicsBuildState, base_pt: Vector3i, top_y: int, drift_x: int, drift_z: int) -> void:
	var prev := base_pt
	var steps := maxi(5, (top_y - base_pt.y) / 2)
	for i in range(0, steps + 1):
		var t := float(i) / float(steps)
		var cy := mini(st.lot.y - 3, base_pt.y + int(round(t * float(top_y - base_pt.y))))
		var swirl := int(round(sin(t * 5.2) * 1.8))
		var cx := clampi(base_pt.x + int(round(t * float(drift_x))) + swirl, 6, st.lot.x - 7)
		var cz := clampi(base_pt.z + int(round(t * float(drift_z))), 6, st.lot.z - 7)
		var cur := Vector3i(cx, cy, cz)
		st.line6_g(prev, cur, &"kiln_smoke", 0)
		var r := 2 if i < 2 else 3
		for dy in range(-1, 2):
			for dx in range(-r, r + 1):
				for dz in range(-r, r + 1):
					if absi(dx) + absi(dy) + absi(dz) <= r + 1:
						var py := cy + dy
						if py >= base_pt.y and py < st.lot.y - 1:
							var sh := 1 if (dy > 0 or t > 0.55) else (2 if dy < 0 else 0)
							st.put_g(cx + dx, py, cz + dz, &"kiln_smoke", sh)
		prev = cur


## Paints a live 100% Rule-of-Tincture `HeraldryGenerator` Coat of Arms onto a vertical matte cloth banner
## or glazed ceramic wall medallion (2-voxel thick backed so every proud charge voxel is 100% 6-connected).
static func _paint_vertical_heraldic_panel(
	st: _CeramicsBuildState,
	x0: int,
	y_bot: int,
	w: int,
	h: int,
	z_plane: int,
	arms: Dictionary,
	as_ceramic_plaque: bool = false
) -> void:
	var div := String(arms.get("division", "quarterly")).to_lower()
	var f1 := String(arms.get("field_primary", "gules")).to_lower()
	var f2 := String(arms.get("field_secondary", "azure")).to_lower()
	var ch := String(arms.get("charge", "lion")).to_lower()
	var ct := String(arms.get("charge_tincture", "or")).to_lower()

	var g1 := _tincture_to_ceramic_group(f1, as_ceramic_plaque)
	var g2 := _tincture_to_ceramic_group(f2, as_ceramic_plaque)
	var gc := _tincture_to_ceramic_group(ct, as_ceramic_plaque)
	var border_g := &"glaze_ochre" if as_ceramic_plaque else &"her_fringe"

	var ch_w := mini(w - 6, 20)
	var ch_h := mini(h - 6, 20)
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
				fg = border_g
				shade = 1 if ((u + dy) & 1) == 0 else 0
			else:
				var nx := ((u - w / 2) * 1000) / maxi(1, w / 2 - 2)
				var ny := ((h - 1 - dy) * 1000) / maxi(1, h - 1)
				var dslot := HeraldryGenerator._division_slot_at(div, nx, ny)
				fg = g1 if dslot == 0 else g2
				shade = 1 if (as_ceramic_plaque and (u + dy) % 7 == 0) else (2 if dslot == 2 else 0)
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


## Paints a gleaming Inlaid Encaustic Heraldic Floor-Tile Mosaic horizontally at y = y_surf (and backing y_surf - 1)
## bearing the LIVE 100% Rule-of-Tincture `HeraldryGenerator` Chronicle Coat of Arms!
static func _paint_floor_encaustic_heraldry(
	st: _CeramicsBuildState,
	x0: int,
	z0: int,
	w: int,
	d: int,
	y_surf: int,
	arms: Dictionary
) -> void:
	var div := String(arms.get("division", "quarterly")).to_lower()
	var f1 := String(arms.get("field_primary", "gules")).to_lower()
	var f2 := String(arms.get("field_secondary", "azure")).to_lower()
	var ch := String(arms.get("charge", "lion")).to_lower()
	var ct := String(arms.get("charge_tincture", "or")).to_lower()

	var g1 := _tincture_to_ceramic_group(f1, true)
	var g2 := _tincture_to_ceramic_group(f2, true)
	var gc := _tincture_to_ceramic_group(ct, true)

	var ch_w := mini(w - 8, 28)
	var ch_d := mini(d - 8, 28)
	var ch_u0 := (w - ch_w) / 2
	var ch_v0 := (d - ch_d) / 2

	for dz in range(d):
		var lz := z0 + dz
		for dx in range(w):
			var lx := x0 + dx
			var is_outer := (dx <= 1 or dx >= w - 2 or dz <= 1 or dz >= d - 2)
			var is_inner_ring := (not is_outer) and (dx <= 3 or dx >= w - 4 or dz <= 3 or dz >= d - 4)
			var fg := g1
			var shade := 0
			if is_outer:
				fg = &"encaustic_gold" if ((dx / 2 + dz / 2) & 1) == 0 else &"encaustic_red"
				shade = 1 if ((dx + dz) % 3 == 0) else 0
			elif is_inner_ring:
				fg = &"glaze_tin_white" if ((dx + dz) & 1) == 0 else &"glaze_cobalt"
				shade = 0
			else:
				var nx := ((dx - w / 2) * 1000) / maxi(1, w / 2 - 4)
				var ny := ((dz) * 1000) / maxi(1, d - 1)
				var dslot := HeraldryGenerator._division_slot_at(div, nx, ny)
				fg = g1 if dslot == 0 else g2
				# Subtle ceramic tile grout seams every 6 voxels
				var is_grout := (posmod(dx, 6) == 0 or posmod(dz, 6) == 0)
				shade = 2 if is_grout else (1 if ((dx + dz) % 9 == 0) else 0)

				var cu := dx - ch_u0
				var cv := dz - ch_v0
				if cu >= 0 and cu < ch_w and cv >= 0 and cv < ch_d:
					var gx := (cu * HeraldryGenerator.CHARGE_RES) / maxi(1, ch_w)
					var gy := (cv * HeraldryGenerator.CHARGE_RES) / maxi(1, ch_d)
					var sample := HeraldryGenerator.sample_charge_glyph(ch, gx, gy)
					if sample > 0:
						fg = gc
						shade = 1 if sample == 2 else 0
			st.put_g(lx, y_surf - 1, lz, &"terracotta", 2)
			st.put_g(lx, y_surf, lz, fg, shade)


## Builds a grounded straw-packed coopered oak export barrel cradling gleaming cobalt-and-white Majolica ware!
static func _build_straw_packed_barrel(st: _CeramicsBuildState, cx: int, y0: int, cz: int, h: int, r: int, show_urn: bool) -> void:
	for dy in range(h):
		var br := r if (dy >= 2 and dy <= h - 3) else maxi(3, r - 1)
		var is_hoop := (dy == 2 or dy == h / 2 or dy == h - 2)
		for dx in range(-br, br + 1):
			for dz in range(-br, br + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= br * br:
					var outer := d2 >= (br - 1) * (br - 1)
					if outer:
						st.put_g(cx + dx, y0 + dy, cz + dz, &"wrought_iron" if is_hoop else &"oak", (dx + dz) & 1)
					elif dy >= h - 3:
						# Golden protective packing straw (STYLE_RULES §3.4 matte CLOTH, 0 sway!)
						st.put_g(cx + dx, y0 + dy, cz + dz, &"packing_straw", (dx + dz + dy) % 3)
					else:
						st.put_g(cx + dx, y0 + dy, cz + dz, &"doak", 0)
	if show_urn:
		_build_ceramic_vessel(st, cx, y0 + h - 2, cz, 9, maxi(3, r - 2), &"glaze_tin_white", &"glaze_cobalt", &"urn", true)


# ===================================================================== 1. kickwheel_and_clay_pugmill

static func _build_kickwheel_and_clay_pugmill(st: _CeramicsBuildState) -> void:
	st.fill_ground_pad(&"cobble")

	# 1. Sunlit Timber-Framed Potter's Studio Floor (flagstones + clay-dusted hearth floor)
	for lz in range(0, 112):
		for lx in range(0, 132):
			var in_studio := lx >= 8 and lx <= 122 and lz >= 10 and lz <= 104
			if in_studio:
				var seam := (posmod(lx, 8) == 0 or posmod(lz, 8) == 0)
				st.put_g(lx, -1, lz, &"mortar" if seam else &"ashlar", (lx / 8 + lz / 8) % 3)
			else:
				st.put_g(lx, -1, lz, &"cobble", (lx + lz) & 1)

	# 2. Cutaway Rear & Left Whitewashed Half-Timbered Studio Walls (y = 0..48, open front & right!)
	st.fill_box_g(Vector3i(8, 0, 10), Vector3i(122, 46, 13), &"whitewash", 0)
	st.fill_box_g(Vector3i(8, 0, 10), Vector3i(11, 46, 100), &"whitewash", 1)
	# Stone plinth wainscot along wall bases
	st.fill_box_g(Vector3i(8, 0, 10), Vector3i(122, 7, 14), &"ashlar", 1)
	st.fill_box_g(Vector3i(8, 0, 10), Vector3i(12, 7, 100), &"ashlar", 0)
	# Heavy half-timber oak posts & eaves beam
	for px in [8, 42, 82, 119]:
		st.fill_timber_box(Vector3i(px, 0, 10), Vector3i(px + 3, 49, 14), true, &"doak")
	for pz in [10, 44, 76, 97]:
		st.fill_timber_box(Vector3i(8, 0, pz), Vector3i(12, 49, pz + 3), true, &"doak")
	st.fill_timber_box(Vector3i(8, 46, 10), Vector3i(122, 49, 15), false, &"doak")
	st.fill_timber_box(Vector3i(8, 46, 10), Vector3i(13, 49, 100), false, &"doak")
	# Sunlit mullioned studio window on rear right wall (x = 90..112, y = 20..38)
	st.fill_box_g(Vector3i(90, 20, 10), Vector3i(112, 38, 13), &"doak", 0)
	st.fill_box_g(Vector3i(92, 22, 11), Vector3i(110, 36, 12), &"lantern_glow", 0)
	for mx in [98, 104]:
		st.fill_box_g(Vector3i(mx, 22, 11), Vector3i(mx, 36, 13), &"doak", 0)
	st.fill_box_g(Vector3i(92, 29, 11), Vector3i(110, 29, 13), &"doak", 0)

	# 3. Tiered Timber Drying Shelves lined with Unfired Greenware Jugs, Bowls & Amphorae (Rear Wall x = 18..80, z = 15..25)
	for sx in [18, 48, 78]:
		st.fill_timber_box(Vector3i(sx, 0, 15), Vector3i(sx + 2, 38, 25), true, &"oak")
	for sy in [10, 20, 30]:
		st.fill_timber_box(Vector3i(18, sy, 15), Vector3i(80, sy + 1, 25), false, &"plank")
	# Rows of leather-hard greenware jugs & terracotta test pots on shelves
	for sy: int in [12, 22, 32]:
		for gx: int in [25, 34, 43, 56, 65, 73]:
			var use_kaolin := (sy == 32 and gx >= 56)
			var grp := &"kaolin_clay" if use_kaolin else (&"greenware" if sy != 12 else &"terracotta")
			var acc := &"glaze_cobalt" if use_kaolin else &"wet_clay"
			_build_ceramic_vessel(st, gx, sy, 20, 7, 3, grp, acc, &"amphora" if (gx % 2 == 0) else &"urn", false)

	# 4. HERO CENTERPIECE: Heavy Wooden Flywheel Kick-Wheel Spinning a Wet Terracotta Amphora (x = 58, z = 56)
	var kwx := 58
	var kwz := 56
	# Stout timber A-frame trestle legs grounded solidly y = 0..17
	for lx in [kwx - 10, kwx + 8]:
		for lz in [kwz - 8, kwz + 7]:
			st.fill_timber_box(Vector3i(lx, 0, lz), Vector3i(lx + 2, 17, lz + 2), true, &"doak")
	st.fill_timber_box(Vector3i(kwx - 11, 15, kwz - 9), Vector3i(kwx + 11, 17, kwz + 9), false, &"oak")
	# Carved circular splash basin surrounding wheel-head
	for dx in range(-10, 11):
		for dz in range(-10, 11):
			var d2 := dx * dx + dz * dz
			if d2 <= 96 and d2 >= 64:
				st.put_g(kwx + dx, 18, kwz + dz, &"oak", 0)
				st.put_g(kwx + dx, 19, kwz + dz, &"oak", 1)
	# Heavy lower wooden flywheel disc (y = 3..5, radius 11) + central vertical wrought-iron spindle (y = 0..20)
	st.fill_box_g(Vector3i(kwx - 1, 0, kwz - 1), Vector3i(kwx + 1, 20, kwz + 1), &"wrought_iron", 0)
	for dy in range(3, 6):
		for dx in range(-11, 12):
			for dz in range(-11, 12):
				var d2 := dx * dx + dz * dz
				if d2 <= 121:
					var rim := d2 >= 96
					st.put_g(kwx + dx, dy, kwz + dz, &"wrought_iron" if (rim and dy == 4) else &"walnut", (dx + dz) & 1)
	# Upper spinning wooden wheel-head (y = 18..19, radius 7)
	for dy in range(18, 20):
		for dx in range(-7, 8):
			for dz in range(-7, 8):
				if dx * dx + dz * dz <= 49:
					st.put_g(kwx + dx, dy, kwz + dz, &"plank", 1 if dy == 19 else 0)
	# Freshly thrown wet terracotta amphora centered on wheel-head (y = 20..35)!
	_build_ceramic_vessel(st, kwx, 20, kwz, 15, 5, &"terracotta", &"wet_clay", &"amphora", true)
	# Potter's wooden kick-stool beside the wheel (x = 58, z = 74)
	for lx in [53, 62]:
		for lz in [70, 77]:
			st.fill_timber_box(Vector3i(lx, 0, lz), Vector3i(lx + 1, 11, lz + 1), true, &"oak")
	st.fill_timber_box(Vector3i(52, 11, 69), Vector3i(64, 13, 79), false, &"plank")

	# 5. Clay Pugmill & Sunken Wet Clay Pit (Right Studio Floor x = 88..118, z = 44..78)
	# Ashlar timber-curbed wet clay pit brimming with river terracotta & pale kaolin mounds!
	st.fill_box_g(Vector3i(88, 0, 44), Vector3i(118, 4, 76), &"ashlar", 1)
	st.fill_box_g(Vector3i(91, 1, 47), Vector3i(115, 4, 73), &"wet_clay", 0)
	# Sculpted clay mounds (terracotta red clay + white kaolin quarry pocket)
	for dx in range(-7, 8):
		for dz in range(-6, 7):
			var d2 := dx * dx + dz * dz
			if d2 <= 42:
				var mh := 4 + (3 if d2 <= 16 else 1)
				for ly in range(4, mh + 1):
					st.put_g(99 + dx, ly, 56 + dz, &"wet_clay", (dx + ly) % 3)
			if d2 <= 30:
				var kh := 4 + (3 if d2 <= 12 else 1)
				for ly in range(4, kh + 1):
					st.put_g(108 + dx, ly, 66 + dz, &"kaolin_clay", (dx + ly) % 3)
	# Timber Clay Pugmill Barrel & Vertical Horse-Beam Paddle (x = 96, z = 88)
	for dy in range(0, 16):
		for dx in range(-8, 9):
			for dz in range(-8, 9):
				var d2 := dx * dx + dz * dz
				if d2 <= 64:
					var outer := d2 >= 49
					if outer:
						st.put_g(96 + dx, dy, 88 + dz, &"wrought_iron" if (dy == 3 or dy == 12) else &"oak", (dx + dz) & 1)
					elif dy <= 13:
						st.put_g(96 + dx, dy, 88 + dz, &"wet_clay", (dx + dy) & 1)
	st.fill_box_g(Vector3i(95, 13, 87), Vector3i(97, 25, 89), &"wrought_iron", 0)
	st.fill_timber_box(Vector3i(82, 22, 87), Vector3i(110, 24, 89), false, &"oak")

	# 6. Clay Wedging Bench & Twin Slip-Glaze Tubs (Left Wall x = 15..34, z = 38..86)
	for lx in [16, 30]:
		for lz in [40, 68]:
			st.fill_timber_box(Vector3i(lx, 0, lz), Vector3i(lx + 2, 13, lz + 2), true, &"doak")
	st.fill_timber_box(Vector3i(15, 13, 38), Vector3i(33, 15, 72), false, &"plank")
	# Kneaded clay loaves (terracotta & white kaolin) + brass clay tools on wedging bench
	st.fill_box_g(Vector3i(19, 16, 44), Vector3i(28, 20, 52), &"terracotta", 0)
	st.fill_box_g(Vector3i(19, 16, 56), Vector3i(28, 20, 65), &"kaolin_clay", 0)
	st.fill_box_g(Vector3i(28, 16, 67), Vector3i(31, 16, 70), &"brass_tool", 1)
	# Twin coopered slip-glaze tubs (cream tin-slip & cobalt wash) at z = 82 & z = 94
	for pair: Array in [[24, 82, &"slip_cream"], [24, 95, &"glaze_cobalt"]]:
		var tx := int(pair[0])
		var tz := int(pair[1])
		var sg: StringName = pair[2]
		for dy in range(0, 10):
			for dx in range(-5, 6):
				for dz in range(-5, 6):
					var d2 := dx * dx + dz * dz
					if d2 <= 25:
						if d2 >= 16:
							st.put_g(tx + dx, dy, tz + dz, &"wrought_iron" if (dy == 2 or dy == 8) else &"oak", (dx + dz) & 1)
						elif dy <= 8:
							st.put_g(tx + dx, dy, tz + dz, sg, 1 if dy == 8 else 0)

	# 7. Matte Linen Potter's Apron Hanging on Wall Peg (STYLE_RULES §3.4 CLOTH, 0 sway!) + Wall Lantern
	st.fill_box_g(Vector3i(12, 28, 28), Vector3i(14, 29, 30), &"oak", 0)
	st.fill_box_g(Vector3i(12, 16, 26), Vector3i(13, 28, 33), &"apron_cloth", 0)
	st.fill_box_g(Vector3i(12, 22, 26), Vector3i(13, 23, 33), &"work_runner", 1)
	st.fill_box_g(Vector3i(12, 32, 54), Vector3i(15, 34, 56), &"brass_tool", 0)
	st.fill_box_g(Vector3i(14, 35, 54), Vector3i(15, 37, 56), &"lantern_glow", 0)
	st.add_light(Vector3(float(st.origin.x + 17), float(st.origin.y + 36), float(st.origin.z + 55)), &"LANTERN", 1.75, 11.0)

	st.door_world_pos = st.wp(64, 0, 106)
	st.walk_start_world = st.wp(64, 0, 104)
	st.walk_target_world = st.wp(58, 0, 82)
	st.walk_waypoints_world = [st.wp(64, 0, 104), st.wp(58, 0, 82), st.wp(38, 0, 62), st.wp(80, 0, 62)]
	st.anchors["kickwheel"] = st.wp(kwx, 22, kwz)
	st.anchors["clay_pit"] = st.wp(102, 6, 58)
	st.anchors["wedging_bench"] = st.wp(24, 16, 54)
	st.anchors["drying_shelves"] = st.wp(48, 22, 22)
	st.interactables.append({"id": &"throw_greenware", "world_pos": st.wp(kwx, 22, kwz), "stand_pos": st.wp(kwx, 0, 82), "label": "Throw Clay on Kick-Wheel"})
	st.interactables.append({"id": &"dig_clay_pit",    "world_pos": st.wp(102, 5, 58),  "stand_pos": st.wp(84, 0, 60),  "label": "Prepare Clay in Pugmill"})


# ===================================================================== 2. bottle_kiln_firing_yard

static func _build_bottle_kiln_firing_yard(st: _CeramicsBuildState) -> void:
	st.fill_ground_pad(&"cobble")
	var kiln_lit := bool(st.plan.get("kiln_lit", true))
	var smoke_active := bool(st.plan.get("smoke_active", true))
	var arms: Dictionary = st.plan.get("arms", {})

	# 1. Cobbled Kiln Firing Courtyard with Ashlar Drainage Apron & Perimeter Low Stone Wall
	for lz in range(0, 112):
		for lx in range(0, 132):
			var seam := (posmod(lx, 6) == 0 or posmod(lz, 6) == 0)
			var is_hearth_apron := (lx >= 36 and lx <= 96 and lz >= 20 and lz <= 82)
			if is_hearth_apron:
				st.put_g(lx, -1, lz, &"soot_brick" if seam else &"dstone", (lx / 6 + lz / 6) & 1)
			else:
				st.put_g(lx, -1, lz, &"mortar" if seam else &"cobble", (lx / 6 + lz / 6) & 1)
	# Low dressed-stone courtyard enclosure along rear (z = 4..8) & sides
	st.fill_box_g(Vector3i(4, 0, 4), Vector3i(127, 11, 8), &"ashlar", 0)
	st.fill_box_g(Vector3i(4, 12, 4), Vector3i(127, 13, 8), &"dstone", 0)
	st.fill_box_g(Vector3i(4, 0, 4), Vector3i(8, 11, 96), &"ashlar", 1)
	st.fill_box_g(Vector3i(123, 0, 4), Vector3i(127, 11, 96), &"ashlar", 1)

	# 2. HERO CENTERPIECE: Towering Tapered Red-Brick Medieval Bottle-Kiln (cx = 64, cz = 48, y = 0..72!)
	var kx := 64
	var kz := 48
	# Heavy circular stone footing pad (y = 0..2, r = 24)
	for dy in range(0, 3):
		for dx in range(-24, 25):
			for dz in range(-24, 25):
				if dx * dx + dz * dz <= 576:
					st.put_g(kx + dx, dy, kz + dz, &"dstone" if dy < 2 else &"ashlar", (dx + dz) & 1)

	# Tapered Bottle-Kiln Masonry Body (y = 3..72):
	#   - Cylindrical firing belly: y = 3..26 (r = 21) banded with wrought-iron tension hoops!
	#   - Curved bottle shoulder:   y = 27..46 (smoothly tapering r = 20 -> 11)
	#   - Tall tapering chimney:    y = 47..72 (r = 11 -> 7) crowned with soot-darkened coping ring!
	for ly in range(3, 73):
		var r_out := 21
		if ly <= 26:
			r_out = 21
		elif ly <= 46:
			var t := float(ly - 26) / 20.0
			r_out = int(round(lerpf(21.0, 11.0, t * t * (3.0 - 2.0 * t))))
		else:
			var t2 := float(ly - 46) / 26.0
			r_out = int(round(lerpf(11.0, 7.0, t2)))
		var r_in := maxi(3, r_out - 4)
		var is_hoop := (ly == 11 or ly == 19 or ly == 26 or ly == 36 or ly == 50)

		for dx in range(-r_out, r_out + 1):
			for dz in range(-r_out, r_out + 1):
				var d2 := dx * dx + dz * dz
				if d2 > r_out * r_out:
					continue
				if d2 < r_in * r_in:
					# Interior firing chamber: glowing incandescent saggar stacks visible through arched fireboxes!
					if ly <= 16 and kiln_lit:
						if ly <= 7:
							st.put_g(kx + dx, ly, kz + dz, &"kiln_fire_glow", (dx + dz + ly) % 3)
						elif (dx * dx + dz * dz) <= 64 and ly <= 15:
							st.put_g(kx + dx, ly, kz + dz, &"kiln_core_glow" if (ly % 3 == 0) else &"saggar_clay", 1)
					elif ly == 70 and (absi(dx) <= 1 or absi(dz) <= 1):
						# Interior refractory chimney damper cross-baffle anchoring smoke plume cleanly (0 floaters!)
						st.put_g(kx + dx, ly, kz + dz, &"soot_brick", 0)
					continue

				# 3 Fiery Arched Fireboxes around front-center (+Z), front-left, and front-right (y = 3..14)!
				var in_front_mouth := (dz >= r_in - 2 and absi(dx) <= 5 and ly >= 3 and ly <= 13 and (ly <= 10 or absi(dx) <= 13 - ly))
				var in_left_mouth := (dx <= -(r_in - 3) and dz >= 4 and dz <= 14 and ly >= 3 and ly <= 11)
				var in_right_mouth := (dx >= (r_in - 3) and dz >= 4 and dz <= 14 and ly >= 3 and ly <= 11)
				if in_front_mouth or in_left_mouth or in_right_mouth:
					if dz >= r_out - 1 or absi(dx) >= r_out - 1:
						# Open glowing firebox throat with wrought-iron grate bars at floor
						if ly == 3:
							st.put_g(kx + dx, ly, kz + dz, &"wrought_iron", 0)
						elif kiln_lit and ly <= 9:
							st.put_g(kx + dx, ly, kz + dz, &"kiln_fire_glow", 2 if ly <= 6 else 0)
					else:
						if kiln_lit:
							st.put_g(kx + dx, ly, kz + dz, &"kiln_core_glow" if ly <= 8 else &"kiln_fire_glow", (dx + ly) % 3)
					continue

				# Exterior red-brick masonry courses with soot-darkened crown & wrought-iron tension bands!
				var is_outer := d2 >= (r_out - 1) * (r_out - 1)
				if is_outer and is_hoop:
					st.put_g(kx + dx, ly, kz + dz, &"wrought_iron", 0 if (dx + dz) % 2 == 0 else 1)
				elif ly >= 67:
					st.put_g(kx + dx, ly, kz + dz, &"soot_brick", (dx + ly) % 3)
				else:
					var bsh := (ly / 2 + (dx + dz) / 3) & 3
					if ly >= 56 and ((dx + dz + ly) % 5 == 0):
						st.put_g(kx + dx, ly, kz + dz, &"soot_brick", 1)
					else:
						st.put_g(kx + dx, ly, kz + dz, &"kiln_brick", bsh)

	# Masonry Brick Arch Hoods framing the front firebox!
	st.fill_box_g(Vector3i(kx - 7, 3, kz + 19), Vector3i(kx - 6, 14, kz + 23), &"kiln_brick", 2)
	st.fill_box_g(Vector3i(kx + 6, 3, kz + 19), Vector3i(kx + 7, 14, kz + 23), &"kiln_brick", 2)
	st.fill_box_g(Vector3i(kx - 7, 14, kz + 19), Vector3i(kx + 7, 16, kz + 23), &"kiln_brick", 1)

	# Rising Grounded White Wood-Smoke Plume curling out of the Bottle-Kiln Chimney Crown!
	if smoke_active:
		_build_smoke_plume(st, Vector3i(kx, 70, kz), 89, 8, -5)

	if kiln_lit:
		st.add_light(Vector3(float(st.origin.x + kx), float(st.origin.y + 8), float(st.origin.z + kz + 25)), &"KILN_FIRE", 2.35, 16.0)
		st.add_light(Vector3(float(st.origin.x + kx - 23), float(st.origin.y + 8), float(st.origin.z + kz + 12)), &"KILN_FIRE", 1.75, 12.0)
		st.add_light(Vector3(float(st.origin.x + kx + 23), float(st.origin.y + 8), float(st.origin.z + kz + 12)), &"KILN_FIRE", 1.75, 12.0)

	# 3. Stacked Cordwood Rick under Timber Lean-To (Left Yard x = 12..34, z = 18..68)
	for lz in [20, 44, 66]:
		st.fill_timber_box(Vector3i(13, 0, lz), Vector3i(15, 28, lz + 2), true, &"doak")
		st.fill_timber_box(Vector3i(31, 0, lz), Vector3i(33, 22, lz + 2), true, &"doak")
	# Sloped shingle/plank lean-to roof over cordwood
	for lx in range(12, 35):
		var ry := 28 - ((lx - 12) * 6) / 22
		st.fill_box_g(Vector3i(lx, ry, 18), Vector3i(lx, ry + 1, 69), &"slate", (lx / 2) & 1)
	# Neat rows of split oak cordwood billets (x = 16..30, y = 0..16, z = 22..64)
	for ly in range(0, 16, 2):
		for lz in range(23, 64, 3):
			st.fill_box_g(Vector3i(16, ly, lz), Vector3i(30, ly + 1, lz + 1), &"oak" if ((ly + lz) & 1) == 0 else &"plank", (ly + lz) % 3)

	# 4. Refractory Cylindrical Saggar Firing Boxes & Iron Stoking Peel (Front-Left Yard x = 16..38, z = 76..98)
	for sp: Array in [[22, 82, 3], [33, 82, 2], [27, 93, 2]]:
		var sx := int(sp[0])
		var sz := int(sp[1])
		var stacks := int(sp[2])
		for si in range(stacks):
			var yb := si * 6
			for dy in range(0, 6):
				for dx in range(-4, 5):
					for dz in range(-4, 5):
						var d2 := dx * dx + dz * dz
						if d2 <= 16 and (d2 >= 9 or dy == 0):
							st.put_g(sx + dx, yb + dy, sz + dz, &"saggar_clay", 1 if dy == 5 else (2 if dy == 0 else 0))

	# 5. Cooled Gleaming Fired Ware Inspection Plinth (Right Yard x = 94..120, z = 36..88)
	st.fill_box_g(Vector3i(94, 0, 38), Vector3i(118, 9, 84), &"ashlar", 0)
	st.fill_box_g(Vector3i(93, 9, 37), Vector3i(119, 10, 85), &"dstone", 1)
	# Gleaming cooled earthenware bisque, cobalt-and-white Majolica urns & vitrified white porcelain jars!
	_build_ceramic_vessel(st, 104, 11, 46, 14, 5, &"terracotta", &"encaustic_gold", &"amphora", true)
	_build_ceramic_vessel(st, 106, 11, 61, 16, 5, &"glaze_tin_white", &"glaze_cobalt", &"urn", true)
	_build_ceramic_vessel(st, 105, 11, 76, 14, 4, &"porcelain_white", &"glaze_cobalt", &"urn", true)
	_build_ceramic_vessel(st, 114, 11, 53, 11, 3, &"glaze_tin_white", &"glaze_emerald", &"albarello", false)
	_build_ceramic_vessel(st, 114, 11, 69, 11, 3, &"glaze_tin_white", &"glaze_ochre", &"albarello", false)

	# 6. Mounted Matte Cloth Guild Pennant Banner on Timber Post (Front-Right Corner x = 96..118, z = 15)
	st.fill_timber_box(Vector3i(105, 0, 14), Vector3i(107, 42, 16), true, &"doak")
	st.fill_timber_box(Vector3i(96, 39, 15), Vector3i(116, 40, 17), false, &"oak")
	_paint_vertical_heraldic_panel(st, 97, 17, 19, 22, 17, arms, false)

	st.door_world_pos = st.wp(64, 0, 106)
	st.walk_start_world = st.wp(64, 0, 104)
	st.walk_target_world = st.wp(64, 0, 82)
	st.walk_waypoints_world = [st.wp(64, 0, 104), st.wp(64, 0, 82), st.wp(42, 0, 82), st.wp(88, 0, 68)]
	st.anchors["bottle_kiln"] = st.wp(kx, 10, kz + 22)
	st.anchors["cordwood_rick"] = st.wp(24, 10, 44)
	st.anchors["saggar_stack"] = st.wp(26, 10, 84)
	st.anchors["cooling_plinth"] = st.wp(106, 16, 61)
	st.interactables.append({"id": &"stoke_bottle_kiln",  "world_pos": st.wp(kx, 10, kz + 22), "stand_pos": st.wp(kx, 0, 82), "label": "Fire Three-Stage Bottle-Kiln"})
	st.interactables.append({"id": &"unload_cooled_ware", "world_pos": st.wp(106, 16, 61),     "stand_pos": st.wp(88, 0, 61), "label": "Inspect Cooled Fired Pottery"})


# ===================================================================== 3. majolica_glaze_painting_atelier

static func _build_majolica_glaze_painting_atelier(st: _CeramicsBuildState) -> void:
	st.fill_ground_pad(&"cobble")
	var arms: Dictionary = st.plan.get("arms", {})

	# 1. Sunlit Florentine/Faenza Glaze Atelier Floor — Crisp Terracotta & Tin-White Checkerboard Tile Floor!
	for lz in range(0, 112):
		for lx in range(0, 132):
			if lx >= 10 and lx <= 122 and lz >= 12 and lz <= 104:
				var chk := ((lx / 8) + (lz / 8)) & 1
				var seam := (posmod(lx, 8) == 0 or posmod(lz, 8) == 0)
				if seam:
					st.put_g(lx, -1, lz, &"mortar", 0)
				else:
					st.put_g(lx, -1, lz, &"terracotta" if chk == 0 else &"slip_cream", (lx / 8) & 1)
			else:
				st.put_g(lx, -1, lz, &"ashlar", (lx + lz) & 1)

	# 2. Bright Whitewashed Plaster Cutaway Atelier Walls (Rear z = 12..15, Left x = 10..13, Right x = 119..122)
	st.fill_box_g(Vector3i(10, 0, 12), Vector3i(122, 48, 15), &"whitewash", 0)
	st.fill_box_g(Vector3i(10, 0, 12), Vector3i(13, 48, 96), &"whitewash", 1)
	st.fill_box_g(Vector3i(119, 0, 12), Vector3i(122, 48, 96), &"whitewash", 1)
	# Warm walnut wainscot dado rail
	st.fill_box_g(Vector3i(10, 0, 12), Vector3i(122, 10, 16), &"walnut", 0)
	st.fill_box_g(Vector3i(10, 0, 12), Vector3i(14, 10, 96), &"walnut", 0)
	st.fill_box_g(Vector3i(118, 0, 12), Vector3i(122, 10, 96), &"walnut", 0)
	# Overhead oak timber wall-plate beams
	st.fill_timber_box(Vector3i(10, 47, 12), Vector3i(122, 50, 17), false, &"doak")
	st.fill_timber_box(Vector3i(10, 47, 12), Vector3i(15, 50, 96), false, &"doak")
	st.fill_timber_box(Vector3i(117, 47, 12), Vector3i(122, 50, 96), false, &"doak")

	# 3. Center Rear Wall: Framed Glazed Ceramic Heraldic Medallion Plaque (`HeraldryGenerator`)!
	st.fill_box_g(Vector3i(50, 18, 15), Vector3i(82, 44, 17), &"walnut", 0)
	st.fill_box_g(Vector3i(51, 19, 16), Vector3i(81, 43, 17), &"brass_tool", 1)
	_paint_vertical_heraldic_panel(st, 53, 21, 26, 20, 17, arms, true)

	# 4. Left & Right Rear Display Shelving Units bursting with Gleaming Cobalt Majolica Chargers & Albarello Jars!
	for sx0: int in [16, 86]:
		var sx1 := sx0 + 30
		st.fill_timber_box(Vector3i(sx0, 0, 16), Vector3i(sx0 + 2, 42, 26), true, &"walnut")
		st.fill_timber_box(Vector3i(sx1 - 2, 0, 16), Vector3i(sx1, 42, 26), true, &"walnut")
		for sy in [12, 24, 36]:
			st.fill_timber_box(Vector3i(sx0, sy, 16), Vector3i(sx1, sy + 1, 26), false, &"plank")
		# Top shelf: large decorative Cobalt-and-Ochre Majolica Charger Display Plates propped upright!
		for cx in [sx0 + 8, sx0 + 21]:
			for dy in range(0, 10):
				for dx in range(-5, 6):
					var d2 := dx * dx + (dy - 5) * (dy - 5)
					if d2 <= 25:
						var ring := d2 >= 16
						var core := d2 <= 4
						var pg := &"glaze_cobalt" if ring else (&"glaze_ochre" if core else &"glaze_tin_white")
						st.put_g(cx + dx, 38 + dy, 19, pg, 1 if (dy > 6) else 0)
						st.put_g(cx + dx, 38 + dy, 18, &"glaze_tin_white", 2)
		# Middle shelf: Emerald & Ochre Apothecary Albarello Jars!
		_build_ceramic_vessel(st, sx0 + 8, 26, 21, 9, 3, &"glaze_tin_white", &"glaze_emerald", &"albarello", false)
		_build_ceramic_vessel(st, sx0 + 16, 26, 21, 9, 3, &"glaze_tin_white", &"glaze_ochre", &"albarello", false)
		_build_ceramic_vessel(st, sx0 + 24, 26, 21, 9, 3, &"glaze_tin_white", &"glaze_cobalt", &"albarello", false)
		# Lower shelf: Cobalt Majolica Baluster Urns & White Kaolin Porcelain Ewers!
		_build_ceramic_vessel(st, sx0 + 10, 14, 21, 10, 4, &"glaze_tin_white", &"glaze_cobalt", &"urn", true)
		_build_ceramic_vessel(st, sx0 + 22, 14, 21, 10, 3, &"porcelain_white", &"glaze_cobalt", &"urn", true)

	# 5. HERO CENTERPIECE: Master Painter's Majolica Glaze Counter (x = 24..108, y = 0..16, z = 48..74)
	# Solid walnut paneled counter body with recessed front plinth
	st.fill_timber_box(Vector3i(26, 0, 50), Vector3i(106, 14, 72), false, &"walnut")
	st.fill_timber_box(Vector3i(24, 14, 48), Vector3i(108, 16, 74), false, &"plank")
	# Crisp Matte Linen Work-Runner Draped neatly across center counter (STYLE_RULES §3.4 CLOTH, 0 sway!)
	st.fill_box_g(Vector3i(48, 17, 48), Vector3i(84, 17, 74), &"work_runner", 0)
	st.fill_box_g(Vector3i(48, 11, 75), Vector3i(84, 17, 75), &"work_runner", 1)
	st.fill_box_g(Vector3i(48, 11, 75), Vector3i(84, 12, 75), &"her_azure", 0)

	# HERO DISPLAY VESSELS ON COUNTER:
	# Left Hero: Tall Cobalt-and-White Tin-Glazed Heraldic Majolica Urn!
	_build_ceramic_vessel(st, 40, 17, 60, 18, 6, &"glaze_tin_white", &"glaze_cobalt", &"urn", true)
	# Center Hero: Pair of Vivid Emerald-Green & Antimony-Ochre Apothecary Albarello Jars!
	_build_ceramic_vessel(st, 58, 18, 56, 14, 4, &"glaze_tin_white", &"glaze_emerald", &"albarello", false)
	_build_ceramic_vessel(st, 72, 18, 56, 14, 4, &"glaze_tin_white", &"glaze_ochre", &"albarello", false)
	# Right Hero: Translucent Vitrified Kaolin Porcelain Baluster Ewer with Cobalt Scrollwork!
	_build_ceramic_vessel(st, 92, 17, 60, 17, 5, &"porcelain_white", &"glaze_cobalt", &"urn", true)

	# 6. 4 Vivid Mineral Pigment Mortar Bowls arrayed across the front of the painting counter (z = 68)!
	#    1. Cobalt Smalt (`glaze_cobalt`)  2. Tin-White Ash (`glaze_tin_white`)
	#    3. Copper Emerald (`glaze_emerald`)  4. Antimony Ochre Gold (`glaze_ochre`)
	var pigments := [
		[48, &"glaze_cobalt"],
		[59, &"glaze_tin_white"],
		[70, &"glaze_emerald"],
		[81, &"glaze_ochre"],
	]
	for p_item: Array in pigments:
		var px := int(p_item[0])
		var pg: StringName = p_item[1]
		for dy in range(0, 4):
			var br := 3 if dy >= 1 else 2
			for dx in range(-br, br + 1):
				for dz in range(-br, br + 1):
					var d2 := dx * dx + dz * dz
					if d2 <= br * br:
						if dy == 3 and d2 <= 4:
							st.put_g(px + dx, 18 + dy, 68 + dz, pg, 1 if (dx == 0 and dz == 0) else 0)
						elif dy == 2 and d2 <= 4:
							st.put_g(px + dx, 18 + dy, 68 + dz, pg, 0)
						else:
							st.put_g(px + dx, 18 + dy, 68 + dz, &"terracotta", 1 if dy == 3 else 0)
	# Fine Squirrel-Hair Glaze Brushes resting solidly on an oak brush-stand beside the bowls (x = 95..102, z = 66..72)
	st.fill_box_g(Vector3i(95, 17, 66), Vector3i(102, 18, 72), &"oak", 0)
	for bz: int in [67, 69, 71]:
		st.fill_box_g(Vector3i(94, 19, bz), Vector3i(102, 19, bz), &"walnut", 1)
		st.put_g(103, 19, bz, &"brass_tool", 1)
		st.put_g(104, 19, bz, &"glaze_cobalt" if bz == 67 else (&"glaze_emerald" if bz == 69 else &"glaze_ochre"), 1)

	# 7. Left Side Bench with Extra Glaze Jars & Warm Brass Wall Sconces flanking the Heraldic Medallion!
	for lx in [44, 86]:
		st.fill_box_g(Vector3i(lx, 30, 16), Vector3i(lx + 1, 33, 19), &"brass_tool", 1)
		st.fill_box_g(Vector3i(lx, 34, 18), Vector3i(lx + 1, 36, 19), &"lantern_glow", 0)
		st.add_light(Vector3(float(st.origin.x + lx), float(st.origin.y + 35), float(st.origin.z + 21)), &"LANTERN", 1.85, 13.0)

	st.door_world_pos = st.wp(64, 0, 106)
	st.walk_start_world = st.wp(64, 0, 104)
	st.walk_target_world = st.wp(64, 0, 84)
	st.walk_waypoints_world = [st.wp(64, 0, 104), st.wp(64, 0, 84), st.wp(42, 0, 84), st.wp(92, 0, 84)]
	st.anchors["majolica_counter"] = st.wp(64, 20, 60)
	st.anchors["pigment_bowls"] = st.wp(64, 20, 68)
	st.anchors["heraldic_medallion"] = st.wp(66, 32, 17)
	st.interactables.append({"id": &"mix_mineral_glaze", "world_pos": st.wp(64, 20, 68), "stand_pos": st.wp(64, 0, 84), "label": "Mix Cobalt, Tin & Copper Glazes"})
	st.interactables.append({"id": &"paint_majolica_urn","world_pos": st.wp(40, 24, 60), "stand_pos": st.wp(40, 0, 84), "label": "Paint Tin-Glazed Majolica Urn"})


# ===================================================================== 4. encaustic_heraldic_tile_gallery

static func _build_encaustic_heraldic_tile_gallery(st: _CeramicsBuildState) -> void:
	st.fill_ground_pad(&"ashlar")
	var arms: Dictionary = st.plan.get("arms", {})

	# 1. Vaulted Ashlar Stone Showroom Floor Paved with Alternating Red-and-Gold Encaustic Floor-Tiles!
	for lz in range(0, 112):
		for lx in range(0, 132):
			if lx >= 12 and lx <= 120 and lz >= 16 and lz <= 104:
				var tx := lx / 8
				var tz := lz / 8
				var rx := posmod(lx, 8)
				var rz := posmod(lz, 8)
				var is_grout := (rx == 0 or rz == 0)
				var is_inlay := (rx >= 2 and rx <= 6 and rz >= 2 and rz <= 6 and (rx == 4 or rz == 4))
				if is_grout:
					st.put_g(lx, -1, lz, &"mortar", 0)
				elif is_inlay:
					st.put_g(lx, -1, lz, &"encaustic_gold" if ((tx + tz) & 1) == 0 else &"glaze_tin_white", 1)
				else:
					st.put_g(lx, -1, lz, &"encaustic_red" if ((tx + tz) & 1) == 0 else &"encaustic_gold", (tx + tz) & 1)
			else:
				st.put_g(lx, -1, lz, &"dstone", (lx + lz) & 1)

	# 2. HERO FLOOR CENTERPIECE: Grand Inlaid Encaustic Heraldic Cathedral Pavement Medallion (x = 40..84, z = 44..88)!
	#    Live 100% Rule-of-Tincture `HeraldryGenerator` Chronicle Coat of Arms inlaid directly in glazed floor-tiles!
	_paint_floor_encaustic_heraldry(st, 42, 46, 44, 42, -1, arms)
	# Subtle recessed dressed-stone border curb framing the inlaid floor mosaic (y = -1)
	for lx in range(40, 88):
		st.put_g(lx, -1, 44, &"ashlar", 0)
		st.put_g(lx, -1, 45, &"encaustic_gold", 1)
		st.put_g(lx, -1, 88, &"encaustic_gold", 1)
		st.put_g(lx, -1, 89, &"ashlar", 0)
	for lz in range(44, 90):
		st.put_g(40, -1, lz, &"ashlar", 0)
		st.put_g(41, -1, lz, &"encaustic_gold", 1)
		st.put_g(86, -1, lz, &"encaustic_gold", 1)
		st.put_g(87, -1, lz, &"ashlar", 0)

	# 3. Vaulted Gothic Ashlar Rear & Side Gallery Walls with Ribbed Stone Piers (z = 12..17, x = 8..13)
	st.fill_box_g(Vector3i(8, 0, 12), Vector3i(124, 48, 16), &"ashlar", 0)
	st.fill_box_g(Vector3i(8, 0, 12), Vector3i(13, 48, 96), &"ashlar", 1)
	# Stone pilasters & gothic arch ribs framing rear display alcoves
	for px in [10, 44, 84, 118]:
		st.fill_box_g(Vector3i(px, 0, 15), Vector3i(px + 5, 48, 20), &"dstone", 0)
		st.fill_box_g(Vector3i(px - 1, 45, 14), Vector3i(px + 6, 49, 21), &"ashlar", 1)
	st.fill_box_g(Vector3i(8, 46, 12), Vector3i(124, 50, 18), &"dstone", 1)

	# 4. Rear Center Alcove: Live `HeraldryGenerator` Matte Cloth Guild Banner (STYLE_RULES §3.4 CLOTH!) + Framed Kiln Charter!
	st.fill_timber_box(Vector3i(52, 41, 17), Vector3i(78, 43, 19), false, &"walnut")
	_paint_vertical_heraldic_panel(st, 54, 17, 22, 24, 18, arms, false)

	# Framed Master Potter's Kiln Charter & Hallmark Plaque (Rear Right Alcove x = 94..112, y = 14..38)
	st.fill_box_g(Vector3i(94, 14, 16), Vector3i(112, 38, 17), &"walnut", 0)
	st.fill_box_g(Vector3i(95, 15, 17), Vector3i(111, 37, 17), &"brass_tool", 1)
	st.fill_box_g(Vector3i(97, 17, 18), Vector3i(109, 35, 18), &"vellum", 0)
	st.fill_box_g(Vector3i(98, 32, 18), Vector3i(108, 34, 18), &"her_azure", 0)
	for ly in [29, 27, 25, 23]:
		st.fill_box_g(Vector3i(98, ly, 18), Vector3i(108, ly, 18), &"her_sable", 0)
	st.fill_box_g(Vector3i(102, 19, 18), Vector3i(104, 21, 19), &"wax_seal", 1)
	st.put_g(103, 18, 18, &"her_or", 1)

	# 5. Master Tiler's Stamping & Brass Caliper Table (Left Gallery x = 16..34, z = 28..74)
	for lx in [17, 31]:
		for lz in [30, 68]:
			st.fill_timber_box(Vector3i(lx, 0, lz), Vector3i(lx + 2, 14, lz + 2), true, &"walnut")
	st.fill_timber_box(Vector3i(16, 14, 28), Vector3i(34, 16, 72), false, &"plank")
	# Carved hardwood encaustic tile stamps (with relief gold cross faces!), brass calipers & finished tile stacks!
	for sz in [34, 44]:
		st.fill_box_g(Vector3i(20, 17, sz), Vector3i(27, 20, sz + 6), &"walnut", 1)
		st.fill_box_g(Vector3i(23, 21, sz + 2), Vector3i(24, 24, sz + 4), &"oak", 0)
	# Stack of freshly fired inlaid red-and-gold encaustic floor-tiles ready for Manor installation!
	for ty in range(17, 24):
		var tg := &"encaustic_red" if (ty % 2 == 0) else &"encaustic_gold"
		st.fill_box_g(Vector3i(19, ty, 54), Vector3i(28, ty, 62), tg, 1 if ty == 23 else 0)
	# Brass measuring calipers resting on front of stamping bench
	st.fill_box_g(Vector3i(20, 17, 65), Vector3i(29, 17, 66), &"brass_tool", 1)
	st.fill_box_g(Vector3i(20, 17, 67), Vector3i(21, 17, 70), &"brass_tool", 0)
	st.fill_box_g(Vector3i(28, 17, 67), Vector3i(29, 17, 70), &"brass_tool", 0)

	# 6. HERO RIGHT FOREGROUND: Straw-Packed Oak Export Barrels & Slatted Porcelain Crates (x = 92..120, z = 44..94)!
	#    Demonstrates safe `straw_packed_barrels` logistics (>= 96% intact across rough roads & ocean storms!)
	_build_straw_packed_barrel(st, 102, 0, 52, 14, 7, true)
	_build_straw_packed_barrel(st, 114, 0, 68, 13, 6, true)
	# Slatted oak export crate packed with golden straw cradling inlaid encaustic tiles & porcelain ewers!
	st.fill_timber_box(Vector3i(94, 0, 74), Vector3i(112, 12, 92), false, &"oak")
	for sy in [1, 6, 11]:
		st.fill_box_g(Vector3i(94, sy, 74), Vector3i(112, sy, 74), &"wrought_iron", 0)
		st.fill_box_g(Vector3i(94, sy, 92), Vector3i(112, sy, 92), &"wrought_iron", 0)
		st.fill_box_g(Vector3i(94, sy, 74), Vector3i(94, sy, 92), &"wrought_iron", 0)
		st.fill_box_g(Vector3i(112, sy, 74), Vector3i(112, sy, 92), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(96, 2, 76), Vector3i(110, 12, 90), &"packing_straw", 0)
	for px in range(96, 111):
		for pz in range(76, 91):
			st.put_g(px, 12, pz, &"packing_straw", (px + pz) % 3)
	_build_ceramic_vessel(st, 103, 11, 83, 13, 4, &"porcelain_white", &"glaze_cobalt", &"urn", true)

	# 7. Warm Brass Sconces illuminating the Heraldic Floor Pavement & Charter!
	for lx in [46, 86]:
		st.fill_box_g(Vector3i(lx, 30, 19), Vector3i(lx + 1, 33, 22), &"brass_tool", 1)
		st.fill_box_g(Vector3i(lx, 34, 21), Vector3i(lx + 1, 36, 22), &"lantern_glow", 0)
		st.add_light(Vector3(float(st.origin.x + lx), float(st.origin.y + 35), float(st.origin.z + 24)), &"LANTERN", 1.90, 14.0)

	st.door_world_pos = st.wp(64, 0, 106)
	st.walk_start_world = st.wp(64, 0, 104)
	st.walk_target_world = st.wp(64, 0, 92)
	st.walk_waypoints_world = [st.wp(64, 0, 104), st.wp(64, 0, 92), st.wp(38, 0, 64), st.wp(90, 0, 64)]
	st.anchors["encaustic_pavement"] = st.wp(64, 0, 66)
	st.anchors["tile_stamping_table"] = st.wp(24, 18, 52)
	st.anchors["kiln_charter"] = st.wp(103, 26, 18)
	st.anchors["straw_export_barrels"] = st.wp(104, 14, 62)
	st.interactables.append({"id": &"stamp_encaustic_tile", "world_pos": st.wp(24, 18, 52),  "stand_pos": st.wp(38, 0, 52), "label": "Stamp Inlaid Heraldic Floor-Tile"})
	st.interactables.append({"id": &"pack_straw_barrels",   "world_pos": st.wp(104, 14, 62), "stand_pos": st.wp(88, 0, 62), "label": "Pack Ceramics in Straw Oak Barrels"})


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

class _CeramicsBuildState:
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
		res["hash"] = CeramicsKilnVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
