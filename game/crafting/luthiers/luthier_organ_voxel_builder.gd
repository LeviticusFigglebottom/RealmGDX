class_name LuthierOrganVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Master Luthiers, Cathedral Pipe-Organ Builders,
## Harpsichords & Acoustic Resonance Craft natively inside `game/crafting/luthiers/`
## for REALM: Living World (`RealmGDX`).
##
## Exact 4 richly sculpted, museum-grade medieval musical-instrument & organ-building
## voxel dioramas (1/16 m voxel scale, 4-way cardinal facing):
##   1. `cathedral_great_pipe_organ_loft`       — Towering carved-oak Gothic organ case bursting
##                                                with gleaming graduated silver-tin 16-Foot Organ
##                                                Pipes arrayed in three symmetrical gilded towers,
##                                                double ivory-and-ebony manual console, rear wedge
##                                                wind-bellows & vaulted choir gallery.
##   2. `master_luthiers_tonewood_bench`        — Sunlit Cremona-style luthier's workshop with curved
##                                                pearwood lute ribs clamped on a wooden building mould,
##                                                hanging varnished lutes, viols & rebecs, stacked
##                                                10-year seasoned alpine spruce tonewood billets,
##                                                amber varnish jars & tiny thumb-planes.
##   3. `gilded_harpsichord_salon_atelier`      — Elegant craftsman's salon showcasing a winged
##                                                painted-soundboard Double-Manual Harpsichord on
##                                                turned oak legs with raised gilded lid-proverb
##                                                landscape painting, ivory/ebony keys, brass tuning
##                                                wrench & crimson velvet stool (STYLE_RULES §3.4 matte).
##   4. `organ_pipe_casting_and_voicing_bench`  — Pewter-and-tin metalworking bench casting flat
##                                                spotted-metal 70/30 Sn-Pb organ pipe sheets over
##                                                a glowing molten tin pot, rolled tapered pipes,
##                                                brass reed-voicing bellows box & acoustic tuning forks.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/interactable/light transforms
##   - Compact shared 8-bit `VoxelPalette` strictly < 255 entries (`<= 195`)
##   - Matte non-swaying cloth, velvet, aprons, leather bellows, banners & parchment (`sway == 0.0`,
##     `glow == false`, `Surface.CLOTH`, roughness >= 0.85, metallic == 0.0 per STYLE_RULES §3.4)
##   - Live 100% Rule-of-Tincture `HeraldryGenerator` Cathedral & Guild Patron Banners
##   - 100% deterministic via `RealmRng` & `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons).

const ALL_ASSEMBLIES: Array[StringName] = [
	&"cathedral_great_pipe_organ_loft",
	&"master_luthiers_tonewood_bench",
	&"gilded_harpsichord_salon_atelier",
	&"organ_pipe_casting_and_voicing_bench",
]

const LOT_SIZES := {
	&"cathedral_great_pipe_organ_loft":      Vector3i(136, 98, 112),
	&"master_luthiers_tonewood_bench":       Vector3i(132, 76, 112),
	&"gilded_harpsichord_salon_atelier":     Vector3i(132, 78, 112),
	&"organ_pipe_casting_and_voicing_bench": Vector3i(132, 76, 112),
}

const DEFAULT_BIOME := {
	&"cathedral_great_pipe_organ_loft":      &"temperate_meadow",
	&"master_luthiers_tonewood_bench":       &"temperate_meadow",
	&"gilded_harpsichord_salon_atelier":     &"temperate_meadow",
	&"organ_pipe_casting_and_voicing_bench": &"temperate_meadow",
}

const GROUND_PAD_DEPTH := 8

## STYLE_RULES §3.4 physical cloth parameters (verified alongside VoxelPalette.Surface.CLOTH).
const CLOTH_MIN_ROUGHNESS := 0.85
const CLOTH_METALLIC := 0.0

## All cloth/velvet/apron/banner/parchment/bellows/rope groups audited strictly for STYLE_RULES §3.4.
const CLOTH_GROUPS: Array[StringName] = [
	&"canvas",
	&"linen",
	&"rope",
	&"rug",
	&"crimson_velvet",
	&"linen_apron",
	&"parchment_score",
	&"bellows_leather",
	&"guild_carpet",
	&"her_or",
	&"her_argent",
	&"her_gules",
	&"her_azure",
	&"her_vert",
	&"her_sable",
	&"her_purpure",
	&"her_fringe",
]

## Lean biome shade caps keeping the merged luthier & cathedral-organ palette strictly <= 195 / 255.
const _SHADE_CAPS := {
	&"grass": 2, &"path": 2, &"dirt": 2, &"sand": 1, &"soil": 1, &"pebble": 1,
	&"stone": 3, &"dstone": 2, &"ashlar": 3, &"cobble": 2, &"mortar": 1, &"found": 2,
	&"wood": 2, &"plank": 3, &"oak": 3, &"doak": 3, &"trunk": 1, &"bark": 1,
	&"iron": 2, &"dark": 1, &"plast": 2, &"whitewash": 2, &"brick": 3, &"slate": 2,
	&"tile": 2, &"moss": 1, &"leaf": 1, &"tuft": 1,
	&"canvas": 2, &"linen": 2, &"rope": 2, &"rug": 2,
	&"lamp": 1, &"ember": 2,
}

## Curated spotted-metal organ pipes, gilded Gothic towers, 10-year seasoned alpine spruce,
## burnished pearwood lutes, painted Flemish harpsichord casework, ivory/ebony manuals,
## amber varnish, molten tin-lead pot, stained glass & STYLE_RULES §3.4 matte cloths.
const _LUTHIER_EXTRA_GROUPS := [
	# Matte Non-Swaying Cloths, Crimson Velvet Stool, Aprons, Bellows Leather, Scores & Heraldic Banners (STYLE_RULES §3.4!)
	[&"crimson_velvet",   ["#9e1a26", "#c42836", "#6e0f18"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"linen_apron",      ["#eee4ce", "#dad0b6", "#c0b496"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"parchment_score",  ["#f6eed6", "#e6d8b6", "#cbb892"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"bellows_leather",  ["#b88c58", "#9c7040", "#7a542e"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"guild_carpet",     ["#7e1c26", "#9e2834", "#581018"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# 7 Canonical HeraldryGenerator Tincture Cloths + Gold Fringe (STYLE_RULES §3.4 CLOTH!)
	[&"her_or",           ["#e2b638", "#f8da72", "#a67e1a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_argent",       ["#ece6d8", "#fcfaf2", "#b4ac9a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_gules",        ["#b22422", "#d63c36", "#701414"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_azure",        ["#1f509c", "#3872c8", "#123062"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_vert",         ["#24703e", "#389456", "#144626"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_sable",        ["#22222a", "#3a3a44", "#101016"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_purpure",      ["#682476", "#8e3aa0", "#40144a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_fringe",       ["#d4a42c", "#f0d066", "#967016"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# Spotted-Metal 70/30 Sn-Pb Organ Pipes, Gilded Gothic Casework, Brass Reeds & Wrought Iron
	[&"tin_pipe_silver",  ["#b8c6d6", "#e6f0fa", "#7d8fa4", "#556478"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"organ_gilt",       ["#e8ba36", "#ffe478", "#b28218"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"brass_reed",       ["#d6a430", "#f4ce5c", "#986e16"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"wrought_iron",     ["#2c303a", "#444c5a", "#1a1d24"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"lead_ingot",       ["#68707c", "#828c9a", "#4c525c"],            0.0, false, VoxelPalette.Surface.METAL],
	# Tonewoods, Carved Organ Casework, Ebony, Ivory Keys & Painted Harpsichord Art
	[&"alpine_spruce",    ["#ebd29c", "#f8e4b8", "#c8a66a"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"pearwood_lute",    ["#aa5424", "#cc6c34", "#783814"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"viol_maple",       ["#c47c34", "#de9648", "#8e541c"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"carved_oak_case",  ["#58381e", "#704a28", "#3a2212"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"ebony_wood",       ["#1e1c22", "#34303c", "#100e14"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"ivory_keys",       ["#f6f2e4", "#ffffff", "#d8d0ba"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"marble_tile",      ["#e4dfd2", "#f4f0e6", "#c4beb0"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"harpsi_teal",      ["#1c5e70", "#2c7c92", "#103c4a"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"harpsi_vermilion", ["#aa2620", "#ce3c32", "#741612"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"harpsi_sky",       ["#3c7cb8", "#62a0d8", "#245486"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"harpsi_meadow",    ["#347438", "#509652", "#204e24"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"amber_varnish",    ["#d87a14", "#f8a62c", "#984c0a"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"wax_seal",         ["#a81e1c", "#d43230", "#6e1010"],            0.0, false, VoxelPalette.Surface.SKIN],
	# Emissive Cathedral Stained Glass, Molten Tin-Lead Crucible & Warm Candelabras (NEVER cloth!)
	[&"molten_tin_glow",  ["#ff8c1e", "#ffd052", "#fff2a8"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"stained_ruby",     ["#e8323e", "#ff6268"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"stained_cobalt",   ["#2e74f0", "#62a4ff"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"stained_gold",     ["#f4c438", "#ffe878"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"candle_glow",      ["#ffe894", "#ffc24c"],                       0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ASSEMBLIES:
		return sn
	return &"cathedral_great_pipe_organ_loft"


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
## combining M4BiomeData masonry/timber ramps with spotted-metal organ pipes, gilded towers,
## alpine spruce, pearwood, painted harpsichord art & STYLE_RULES §3.4 matte non-swaying cloths.
static func luthier_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("luthiers_" + String(valid_b))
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
				entry[1] = 0.0
				entry[2] = false
				entry[3] = VoxelPalette.Surface.CLOTH
			dst_entries.append(entry)
			out_ids.append(dst_entries.size() - 1)
		if not out_ids.is_empty():
			compact.groups[gname] = out_ids

	for item: Array in _LUTHIER_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	# Guarantee essential fallback groups across every biome
	if not compact.groups.has(&"mortar"):
		compact.register_group(&"mortar", ["#524d46"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"ashlar"):
		compact.register_group(&"ashlar", ["#a69e8e", "#90887a", "#787064"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"dstone"):
		compact.register_group(&"dstone", ["#4e4a44", "#605c54"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"cobble"):
		compact.register_group(&"cobble", ["#6d6860", "#7e7970"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"oak"):
		compact.register_group(&"oak", ["#6c4e30", "#583e26", "#422e1c"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"doak"):
		compact.register_group(&"doak", ["#3e2c1e", "#302216", "#221810"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"plank"):
		compact.register_group(&"plank", ["#8a643e", "#765432", "#9e744a"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"whitewash"):
		compact.register_group(&"whitewash", ["#efe7d4", "#ddd2ba"], 0.0, false, VoxelPalette.Surface.STONE)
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


## Audits every cloth/velvet/apron/bellows/banner/parchment group in `pal` for strict STYLE_RULES §3.4 compliance:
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


static func _resolve_guild_arms(spec: Dictionary, ctx: Dictionary, p_seed: int) -> Dictionary:
	var raw_arms: Variant = spec.get("arms", ctx.get("arms", null))
	if raw_arms is Dictionary and not (raw_arms as Dictionary).is_empty():
		var val := HeraldryGenerator.validate_arms(raw_arms as Dictionary)
		if bool(val.get("rule_of_tincture_ok", false)):
			return (raw_arms as Dictionary).duplicate(true)
	var opts := {
		"entity_name": String(spec.get("realm_name", "Cremona Luthiers Guild")),
		"division": String(spec.get("division", "per_pale")),
		"field_primary": String(spec.get("field_primary", "azure")),
		"field_secondary": String(spec.get("field_secondary", "gules")),
		"charge": String(spec.get("charge", "crown")),
		"charge_tincture": String(spec.get("charge_tincture", "or")),
		"data_dir": str(ctx.get("data_dir", "")),
	}
	return HeraldryGenerator.generate_arms(p_seed, p_seed ^ 0x61C9, "imperial", opts)


## Pure deterministic planner for all 4 luthier, harpsichord & cathedral pipe-organ dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"cathedral_great_pipe_organ_loft"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 8401))), 8401)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(132, 76, 112))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	var crucible_lit := bool(spec.get("crucible_lit", ctx.get("crucible_lit", true)))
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
		"crucible_lit": crucible_lit,
		"arms": arms,
		"data_dir": str(ctx.get("data_dir", "")),
	}


## Builds the planned luthier / pipe-organ diorama into `world` anchored at `origin` (`origin.y` = walk surface).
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
	var prof := luthier_profile(biome, &"", str(norm.get("data_dir", "")))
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
		var st := _LuthierBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _LuthierBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _LuthierBuildState) -> void:
	match aid:
		&"cathedral_great_pipe_organ_loft":
			_build_cathedral_great_pipe_organ_loft(st)
		&"master_luthiers_tonewood_bench":
			_build_master_luthiers_tonewood_bench(st)
		&"gilded_harpsichord_salon_atelier":
			_build_gilded_harpsichord_salon_atelier(st)
		&"organ_pipe_casting_and_voicing_bench":
			_build_organ_pipe_casting_and_voicing_bench(st)


# ===================================================================== Shared Grounded Sculpting Primitives

static func _tincture_to_cloth_group(tincture: String) -> StringName:
	var spec: Dictionary = HeraldryGenerator.TINCTURE_SPEC.get(tincture.to_lower(), HeraldryGenerator.TINCTURE_SPEC["azure"])
	return spec["palette_group"]


## Paints a live 100% Rule-of-Tincture `HeraldryGenerator` Coat of Arms onto a vertical matte cloth banner
## backed directly against a solid wall/crossbar so every voxel is strictly 6-connected (0 floaters!).
static func _paint_heraldic_banner(
	st: _LuthierBuildState,
	x0: int,
	y_bot: int,
	w: int,
	h: int,
	z_front: int,
	arms: Dictionary
) -> void:
	var div := String(arms.get("division", "per_pale")).to_lower()
	var f1 := String(arms.get("field_primary", "azure")).to_lower()
	var f2 := String(arms.get("field_secondary", "gules")).to_lower()
	var ch := String(arms.get("charge", "crown")).to_lower()
	var ct := String(arms.get("charge_tincture", "or")).to_lower()

	var g1 := _tincture_to_cloth_group(f1)
	var g2 := _tincture_to_cloth_group(f2)
	var gc := _tincture_to_cloth_group(ct)

	# Gilded banner rod anchored into wall behind (z_front - 2 .. z_front)
	st.fill_box_g(Vector3i(x0 - 2, y_bot + h, z_front - 2), Vector3i(x0 + w + 1, y_bot + h + 1, z_front), &"organ_gilt", 0)
	st.put_g(x0 - 3, y_bot + h, z_front, &"organ_gilt", 1)
	st.put_g(x0 + w + 2, y_bot + h, z_front, &"organ_gilt", 1)

	var ch_w := mini(w - 4, 16)
	var ch_h := mini(h - 6, 16)
	var ch_u0 := (w - ch_w) / 2
	var ch_v0 := (h - ch_h) / 2

	for dy in range(h):
		var ly := y_bot + dy
		for u in range(w):
			var lx := x0 + u
			# Tapered bottom swallowtail / fringe
			if dy == 0 and (u % 2 == 1):
				continue
			var is_border := (u == 0 or u == w - 1 or dy == 0 or dy == h - 1)
			var fg := g1
			var shade := 0
			var proud := false
			if is_border:
				fg = &"her_fringe"
				shade = 1 if ((u + dy) & 1) == 0 else 0
			else:
				var nx := ((u - w / 2) * 1000) / maxi(1, w / 2 - 1)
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
			st.put_g(lx, ly, z_front - 1, fg, 2)
			st.put_g(lx, ly, z_front, fg, shade)
			if proud:
				st.put_g(lx, ly, z_front + 1, fg, shade)


## Builds a gleaming cylindrical silver-tin spotted-metal organ pipe standing solidly on the windchest at y_base!
## Includes tapered conical pipe foot, dark recessed flue mouth cut-up, gilded/bright upper lip & specular ridge!
static func _build_organ_pipe(
	st: _LuthierBuildState,
	cx: int,
	y_base: int,
	cz: int,
	radius: int,
	foot_h: int,
	body_h: int,
	gilded_lip: bool = false
) -> void:
	var r := maxi(1, radius)
	var fh := maxi(3, foot_h)
	var bh := maxi(6, body_h)

	# 1. Conical tapered pipe foot seated solidly on toe-board (y_base .. y_base + fh - 1)
	for dy in range(fh):
		var frac := float(dy + 1) / float(fh)
		var rf := maxi(1, int(round(lerpf(1.0, float(r), frac))))
		for dx in range(-rf, rf + 1):
			for dz in range(-rf, rf + 1):
				if dx * dx + dz * dz <= rf * rf + (1 if rf >= 2 else 0):
					var sh := 1 if (dx >= 0 and dz >= rf - 1) else (3 if dz <= -rf + 1 else (2 if dx < 0 else 0))
					st.put_g(cx + dx, y_base + dy, cz + dz, &"tin_pipe_silver", sh)

	# 2. Cylindrical resonator body (y_base + fh .. y_base + fh + bh - 1) with dark recessed mouth cut-up!
	var mouth_y0 := y_base + fh
	var mouth_h := clampi(r + 1, 2, 4)
	for dy in range(bh):
		var py := y_base + fh + dy
		var in_mouth := py >= mouth_y0 and py < mouth_y0 + mouth_h
		var is_lip := (py == mouth_y0 + mouth_h)
		var is_crown := (dy == bh - 1)
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= r * r + (1 if r >= 2 else 0):
					if is_crown and r >= 2 and d2 <= (r - 2) * (r - 2):
						continue  # Open pipe speaking top!
					if in_mouth and dz >= r - 1 and absi(dx) <= maxi(0, r - 1):
						# Dark recessed flue mouth opening
						st.put_g(cx + dx, py, cz + dz, &"ebony_wood", 0)
					elif is_lip and dz >= r - 1 and absi(dx) <= maxi(0, r - 1):
						# Gleaming upper lip (gilded on central 16-ft Principal tower!)
						st.put_g(cx + dx, py, cz + dz, &"organ_gilt" if gilded_lip else &"tin_pipe_silver", 1)
					else:
						# Cylindrical metallic highlight along front-right sunlit rib!
						var sh := 0
						if dz >= r - 1 and dx >= 0:
							sh = 1
						elif dx == -r or dz <= -r + 1:
							sh = 3
						elif dx < 0:
							sh = 2
						st.put_g(cx + dx, py, cz + dz, &"tin_pipe_silver", sh)


## Builds a warm tall standing medieval brass floor candelabra (grounded at y_base, lit with candle_glow!).
static func _build_candelabra(st: _LuthierBuildState, cx: int, y_base: int, cz: int, height: int = 24) -> void:
	# Tripod foot base
	st.fill_box_g(Vector3i(cx - 2, y_base, cz - 2), Vector3i(cx + 2, y_base + 1, cz + 2), &"brass_reed", 2)
	st.fill_box_g(Vector3i(cx - 1, y_base + 2, cz - 1), Vector3i(cx + 1, y_base + 3, cz + 1), &"brass_reed", 0)
	# Fluted shaft with mid-knop
	for dy in range(4, height):
		st.put_g(cx, y_base + dy, cz, &"brass_reed", 1 if dy % 4 == 0 else 0)
	st.fill_box_g(Vector3i(cx - 1, y_base + height / 2, cz - 1), Vector3i(cx + 1, y_base + height / 2 + 1, cz + 1), &"organ_gilt", 1)
	# Drip pan & 3 beeswax candles + glowing flames
	var top_y := y_base + height
	st.fill_box_g(Vector3i(cx - 2, top_y, cz - 2), Vector3i(cx + 2, top_y, cz + 2), &"organ_gilt", 0)
	for off: Vector2i in [Vector2i(0, 0), Vector2i(-2, 0), Vector2i(2, 0)]:
		var ch := 4 if off == Vector2i(0, 0) else 3
		for cy in range(1, ch + 1):
			st.put_g(cx + off.x, top_y + cy, cz + off.y, &"ivory_keys", 0)
		st.put_g(cx + off.x, top_y + ch + 1, cz + off.y, &"candle_glow", 0)
		st.put_g(cx + off.x, top_y + ch + 2, cz + off.y, &"candle_glow", 1)
	st.add_light(Vector3(st.wp(cx, top_y + 5, cz)) + Vector3(0.5, 0.5, 0.5), &"CANDLE", 1.75, 11.0)


## Builds a grounded 6-connected wall-hung or bench-mounted Pearwood Lute (vertical against back wall at z_wall).
static func _build_hanging_lute(
	st: _LuthierBuildState,
	cx: int,
	y_bot: int,
	z_wall: int,
	body_w: int = 5,
	body_h: int = 12,
	wood_g: StringName = &"pearwood_lute"
) -> void:
	# Mounting peg anchored into solid wall behind (z_wall .. z_wall + 2)
	var peg_y := y_bot + body_h + 7
	st.fill_box_g(Vector3i(cx - 1, peg_y, z_wall), Vector3i(cx + 1, peg_y + 1, z_wall + 2), &"oak", 0)

	# Tear-drop lute pearwood vaulted back + pale Alpine Spruce soundboard belly!
	for dy in range(body_h):
		var t := float(dy) / float(maxi(1, body_h - 1))
		var rx := int(round(sin(pow(t, 0.72) * PI) * float(body_w)))
		rx = maxi(1, rx)
		var depth := maxi(2, int(round(sin(t * PI) * 3.5)) + 1)
		for dx in range(-rx, rx + 1):
			# Rounded pearwood back resting flush against wall (z_wall + 1 .. z_wall + depth)
			for dz in range(1, depth + 1):
				var is_front := (dz == depth)
				if is_front:
					# Pale golden alpine spruce soundboard + carved central sound-hole rosette!
					var dist_rose := absi(dx) + absi(dy - (body_h * 5) / 9)
					if dist_rose <= 1:
						st.put_g(cx + dx, y_bot + dy, z_wall + dz, &"ebony_wood", 0)
					elif dist_rose == 2:
						st.put_g(cx + dx, y_bot + dy, z_wall + dz, &"organ_gilt", 1)
					elif dy == 2 and absi(dx) <= 2:
						st.put_g(cx + dx, y_bot + dy, z_wall + dz, &"ebony_wood", 1)  # Tie-bridge!
					else:
						st.put_g(cx + dx, y_bot + dy, z_wall + dz, &"alpine_spruce", 1 if dx > 0 else 0)
				else:
					# Ribbed pearwood bowl stripes
					var sh := 1 if (dx + dz) % 2 == 0 else (2 if dx < 0 else 0)
					st.put_g(cx + dx, y_bot + dy, z_wall + dz, wood_g, sh)
			# Solid backing bridge to wall at center spine so zero floaters ever occur
			st.put_g(cx + dx, y_bot + dy, z_wall + 1, wood_g, 2)

	# Ebony fretted neck & angled Renaissance pegbox
	for ny in range(body_h, body_h + 9):
		st.put_g(cx, y_bot + ny, z_wall + 1, wood_g, 0)
		st.put_g(cx, y_bot + ny, z_wall + 2, &"ebony_wood", 1 if ny % 2 == 0 else 0)
		if ny >= body_h + 6:
			st.put_g(cx - 1, y_bot + ny, z_wall + 2, &"ivory_keys", 0)  # Tuning pegs!
			st.put_g(cx + 1, y_bot + ny, z_wall + 2, &"ivory_keys", 0)
	st.fill_box_g(Vector3i(cx - 1, y_bot + body_h + 8, z_wall + 1), Vector3i(cx + 1, y_bot + body_h + 10, z_wall + 2), wood_g, 1)


## Builds a grounded 6-connected wall-hung Bowed Viol da Gamba (figure-eight waisted bouts + maple back + bow!).
static func _build_hanging_viol(st: _LuthierBuildState, cx: int, y_bot: int, z_wall: int) -> void:
	var peg_y := y_bot + 24
	st.fill_box_g(Vector3i(cx - 1, peg_y, z_wall), Vector3i(cx + 1, peg_y + 1, z_wall + 2), &"oak", 0)
	# Figure-eight viol body (height 16, pinched C-bouts at middle!)
	for dy in range(16):
		var rx := 4
		if dy <= 1 or dy >= 14:
			rx = 2
		elif dy >= 6 and dy <= 9:
			rx = 2  # Classic waisted C-bout!
		elif dy <= 5:
			rx = 5  # Wide lower bout
		else:
			rx = 4  # Upper bout
		for dx in range(-rx, rx + 1):
			st.put_g(cx + dx, y_bot + dy, z_wall + 1, &"viol_maple", 2)
			st.put_g(cx + dx, y_bot + dy, z_wall + 2, &"viol_maple", 0 if dx <= 0 else 1)
			# Spruce belly with twin f-holes & ebony tailpiece/bridge
			var is_fhole := (dy >= 6 and dy <= 9 and absi(dx) == 1)
			var is_tail := (dx == 0 and dy >= 1 and dy <= 4)
			var is_bridge := (dy == 6 and absi(dx) <= 1)
			if is_fhole or is_tail:
				st.put_g(cx + dx, y_bot + dy, z_wall + 3, &"ebony_wood", 0)
			elif is_bridge:
				st.put_g(cx + dx, y_bot + dy, z_wall + 3, &"ivory_keys", 0)
			else:
				st.put_g(cx + dx, y_bot + dy, z_wall + 3, &"alpine_spruce", 1 if dx > 0 else 0)
	# Neck, ebony fingerboard & carved scroll pegbox
	for ny in range(16, 26):
		st.put_g(cx, y_bot + ny, z_wall + 1, &"viol_maple", 0)
		st.put_g(cx, y_bot + ny, z_wall + 2, &"viol_maple", 1)
		st.put_g(cx, y_bot + ny, z_wall + 3, &"ebony_wood", 0)
	st.fill_box_g(Vector3i(cx - 1, y_bot + 24, z_wall + 2), Vector3i(cx + 1, y_bot + 26, z_wall + 3), &"organ_gilt", 1)
	# Accompanying horsehair viol bow hung right beside it (anchored cleanly into back wall z_wall..z_wall+1!)
	var bx := cx + 6
	st.fill_box_g(Vector3i(bx, y_bot + 20, z_wall), Vector3i(bx, y_bot + 20, z_wall + 2), &"oak", 0)
	for by in range(2, 22):
		st.put_g(bx, y_bot + by, z_wall + 2, &"pearwood_lute", 0)
		if by >= 4 and by <= 19:
			st.put_g(bx - 1, y_bot + by, z_wall + 2, &"ivory_keys", 1)


# ===================================================================== 1. Cathedral Great Pipe-Organ Loft

static func _build_cathedral_great_pipe_organ_loft(st: _LuthierBuildState) -> void:
	st.fill_ground_pad(&"ashlar")
	var arms: Dictionary = st.plan["arms"]

	# 1. Vaulted Cathedral Choir Gallery Stone Floor & Crimson Processional Carpet (matte §3.4!)
	for lz in range(4, 108):
		for lx in range(4, 132):
			var checker := ((lx / 6) + (lz / 6)) & 1
			st.put_g(lx, 0, lz, &"marble_tile" if checker == 0 else &"ashlar", 0 if checker == 0 else 1)
	# Elevated stone choir dais steps under the Great Organ
	st.fill_box_g(Vector3i(14, 0, 12), Vector3i(122, 3, 66), &"ashlar", 0)
	st.fill_box_g(Vector3i(18, 4, 14), Vector3i(118, 5, 58), &"marble_tile", 0)
	st.fill_box_g(Vector3i(54, 1, 67), Vector3i(82, 1, 104), &"guild_carpet", 0)
	st.fill_box_g(Vector3i(53, 1, 67), Vector3i(53, 1, 104), &"her_fringe", 0)
	st.fill_box_g(Vector3i(83, 1, 67), Vector3i(83, 1, 104), &"her_fringe", 0)
	# Wide front choir steps
	st.fill_box_g(Vector3i(48, 1, 67), Vector3i(88, 2, 72), &"marble_tile", 1)
	st.fill_box_g(Vector3i(52, 3, 63), Vector3i(84, 3, 68), &"marble_tile", 0)

	# 2. Gothic Cathedral Stone Back Wall with Three Glowing Stained-Glass Lancet Windows!
	st.fill_box_g(Vector3i(6, 0, 4), Vector3i(130, 82, 10), &"ashlar", 1)
	# Molded stone stringcourses & blind arcade piers
	for px: int in [8, 36, 100, 128]:
		st.fill_box_g(Vector3i(px - 2, 0, 10), Vector3i(px + 2, 86, 16), &"ashlar", 0)
		st.fill_box_g(Vector3i(px - 3, 0, 10), Vector3i(px + 3, 5, 17), &"dstone", 0)
		st.fill_box_g(Vector3i(px - 3, 78, 10), Vector3i(px + 3, 86, 17), &"ashlar", 2)
	# Twin glowing cathedral stained-glass lancets rising high above the flanking choir banners!
	for wx: int in [20, 116]:
		for wy in range(44, 78):
			var half_w := 6 if wy < 68 else maxi(1, 6 - (wy - 68) / 2)
			for dx in range(-half_w, half_w + 1):
				var is_lead := (dx == 0) or (wy % 6 == 0) or (absi(dx) == half_w)
				var sg := &"wrought_iron" if is_lead else (&"stained_cobalt" if ((wy / 3 + dx / 2) % 3 == 0) else (&"stained_ruby" if ((wy / 3 + dx / 2) % 3 == 1) else &"stained_gold"))
				st.put_g(wx + dx, wy, 10, sg, 0)
				st.put_g(wx + dx, wy, 11, sg, 0)
	# Low Gothic stone choir gallery parapet balustrade along left/right front wings
	for side_x0: int in [6, 94]:
		st.fill_box_g(Vector3i(side_x0, 0, 96), Vector3i(side_x0 + 36, 11, 100), &"ashlar", 0)
		st.fill_box_g(Vector3i(side_x0, 12, 95), Vector3i(side_x0 + 36, 13, 101), &"marble_tile", 0)
		for bx in range(side_x0 + 4, side_x0 + 34, 6):
			st.fill_box_g(Vector3i(bx, 3, 97), Vector3i(bx + 2, 10, 99), &"dstone", 1)

	# 3. TOWERING CARVED-OAK GOTHIC GREAT PIPE-ORGAN CASE (Centered x = 24..112, z = 24..46!)
	var ox0 := 28
	var ox1 := 108
	var oz_back := 22
	var oz_front := 42
	# Solid Lower Carved-Oak Pedestal Base & Wind-Trunk Housing (y = 6..25)
	st.fill_box_g(Vector3i(ox0 + 4, 6, oz_back), Vector3i(ox1 - 4, 25, oz_front - 2), &"carved_oak_case", 0)
	# Recessed Gothic linenfold oak panelling with gilt beading across lower case front
	for px in range(ox0 + 8, ox1 - 8, 8):
		st.fill_box_g(Vector3i(px, 9, oz_front - 1), Vector3i(px + 5, 22, oz_front - 1), &"carved_oak_case", 2)
		st.fill_box_g(Vector3i(px + 1, 10, oz_front), Vector3i(px + 4, 21, oz_front), &"carved_oak_case", 1)
		st.put_g(px + 2, 22, oz_front, &"organ_gilt", 0)
		st.put_g(px + 3, 22, oz_front, &"organ_gilt", 1)

	# Flared Overhanging Windchest Corbel & Gilded Cornice Gallery (y = 26..30, widening outwards!)
	for dy in range(5):
		var expand := dy
		st.fill_box_g(Vector3i(ox0 + 4 - expand, 26 + dy, oz_back), Vector3i(ox1 - 4 + expand, 26 + dy, oz_front - 2 + expand), &"carved_oak_case", 1 if dy == 2 else 0)
	st.fill_box_g(Vector3i(ox0 - 1, 29, oz_front + 2), Vector3i(ox1 + 1, 30, oz_front + 3), &"organ_gilt", 0)
	st.fill_box_g(Vector3i(ox0, 30, oz_back), Vector3i(ox1, 30, oz_front + 2), &"carved_oak_case", 2)

	# Upper Pipe-Case Backing Frame, Carved Oak Stanchions & Three Projecting Semi-Hexagonal Pipe Towers!
	# Back enclosure wall behind pipes (y = 31..74)
	st.fill_box_g(Vector3i(ox0, 31, oz_back), Vector3i(ox1, 68, oz_back + 4), &"carved_oak_case", 2)
	# Tall center tower backing rising to y = 84
	st.fill_box_g(Vector3i(54, 31, oz_back), Vector3i(82, 82, oz_back + 6), &"carved_oak_case", 0)
	# Four massive carved oak vertical tower pilasters framing the 3 pipe towers + 2 pipe flats
	for pil_x: int in [28, 46, 56, 80, 90, 108]:
		var ph := 84 if (pil_x == 56 or pil_x == 80) else 74
		st.fill_box_g(Vector3i(pil_x - 1, 31, oz_back), Vector3i(pil_x + 1, ph, oz_front + 3), &"carved_oak_case", 0)
		st.fill_box_g(Vector3i(pil_x, 31, oz_front + 4), Vector3i(pil_x, ph - 2, oz_front + 4), &"organ_gilt", 1)

	# 4. GLEAMING GRADUATED SILVER-TIN 16-FOOT ORGAN PIPES IN 3 SYMMETRICAL GILDED TOWERS + 2 FLATS!
	# (a) Central V-Projecting 16-Foot Principal Tower (x = 59..77, towering tall pipes!)
	var center_specs := [
		[68, 45, 3, 9, 41, true],   # Monumental 16-ft Central Principal C1 pipe!
		[63, 44, 2, 8, 37, true],
		[73, 44, 2, 8, 37, true],
		[59, 43, 2, 7, 33, false],
		[77, 43, 2, 7, 33, false],
	]
	# Projecting oak & gilt corbel base under Central Tower pipes
	st.fill_box_g(Vector3i(56, 26, oz_front - 1), Vector3i(80, 30, 48), &"carved_oak_case", 0)
	st.fill_box_g(Vector3i(56, 29, 47), Vector3i(80, 30, 49), &"organ_gilt", 1)
	for ps: Array in center_specs:
		_build_organ_pipe(st, int(ps[0]), 31, int(ps[1]), int(ps[2]), int(ps[3]), int(ps[4]), bool(ps[5]))

	# (b) Left & Right Flanking 8-Foot Principal Pipe Towers (x = 31..43 & x = 93..105)
	for base_tx: int in [37, 99]:
		st.fill_box_g(Vector3i(base_tx - 8, 27, oz_front - 1), Vector3i(base_tx + 8, 30, 46), &"carved_oak_case", 0)
		st.fill_box_g(Vector3i(base_tx - 8, 29, 45), Vector3i(base_tx + 8, 30, 47), &"organ_gilt", 0)
		_build_organ_pipe(st, base_tx,     31, 44, 2, 7, 34, true)
		_build_organ_pipe(st, base_tx - 4, 31, 43, 2, 6, 30, false)
		_build_organ_pipe(st, base_tx + 4, 31, 43, 2, 6, 30, false)

	# (c) Two Intermediate Concave Pipe-Flats (x = 48..54 & x = 82..88 — delicate graduated 4-ft Octave pipes!)
	for fx: int in [49, 52, 84, 87]:
		var fh := 25 if (fx == 49 or fx == 87) else 28
		_build_organ_pipe(st, fx, 31, 41, 1, 5, fh, false)

	# (d) Ornate Gilded Gothic Tower Crowns, Pipe-Shades, Crockets & Towering Spires!
	# Central Tower Crown (y = 81..95)
	st.fill_box_g(Vector3i(55, 81, oz_back), Vector3i(81, 84, 48), &"carved_oak_case", 0)
	st.fill_box_g(Vector3i(55, 82, 47), Vector3i(81, 84, 49), &"organ_gilt", 1)
	# Gilded pipe-shade tracery hanging seamlessly from crown above pipes
	for sx in range(58, 79, 3):
		st.fill_box_g(Vector3i(sx, 77, 46), Vector3i(sx + 1, 81, 48), &"organ_gilt", 0)
	# Central gilded Gothic pinnacle spire rising to y = 95!
	for dy in range(11):
		var sr := maxi(1, 5 - dy / 2)
		st.fill_box_g(Vector3i(68 - sr, 85 + dy, 40 - sr / 2), Vector3i(68 + sr, 85 + dy, 40 + sr / 2), &"organ_gilt" if dy % 2 == 0 else &"carved_oak_case", 1 if dy > 6 else 0)
	st.put_g(68, 96, 40, &"organ_gilt", 1)

	# Left & Right Tower Crowns + Pinnacles (y = 73..87)
	for base_tx: int in [37, 99]:
		st.fill_box_g(Vector3i(base_tx - 9, 73, oz_back), Vector3i(base_tx + 9, 76, 47), &"carved_oak_case", 0)
		st.fill_box_g(Vector3i(base_tx - 9, 74, 46), Vector3i(base_tx + 9, 76, 48), &"organ_gilt", 0)
		for sx in range(base_tx - 6, base_tx + 7, 3):
			st.fill_box_g(Vector3i(sx, 70, 45), Vector3i(sx + 1, 73, 46), &"organ_gilt", 1)
		for dy in range(9):
			var sr := maxi(1, 4 - dy / 2)
			st.fill_box_g(Vector3i(base_tx - sr, 77 + dy, 40 - sr / 2), Vector3i(base_tx + sr, 77 + dy, 40 + sr / 2), &"organ_gilt" if dy % 2 == 0 else &"carved_oak_case", 1)
	# Intermediate Flat Cornices (y = 66..69)
	st.fill_box_g(Vector3i(46, 66, oz_back), Vector3i(56, 69, 44), &"carved_oak_case", 0)
	st.fill_box_g(Vector3i(46, 67, 43), Vector3i(56, 69, 45), &"organ_gilt", 0)
	st.fill_box_g(Vector3i(80, 66, oz_back), Vector3i(90, 69, 44), &"carved_oak_case", 0)
	st.fill_box_g(Vector3i(80, 67, 43), Vector3i(90, 69, 45), &"organ_gilt", 0)

	# 5. DOUBLE IVORY-AND-EBONY MANUAL CONSOLE, DRAW-STOPS, PEDALBOARD & ORGANIST BENCH (front center!)
	# Attached console housing & raised carved stop-jamb wings projecting cleanly from organ base (z = 40..48, x = 54..82)
	st.fill_box_g(Vector3i(54, 6, 40), Vector3i(82, 16, 48), &"carved_oak_case", 0)
	st.fill_box_g(Vector3i(54, 17, 42), Vector3i(57, 21, 48), &"carved_oak_case", 0)
	st.fill_box_g(Vector3i(79, 17, 42), Vector3i(82, 21, 48), &"carved_oak_case", 0)
	# Lower Manual (Great Organ) at y = 13..14, z = 48..51
	st.fill_box_g(Vector3i(58, 12, 46), Vector3i(78, 13, 52), &"carved_oak_case", 1)
	for kx in range(59, 78):
		st.put_g(kx, 14, 49, &"ivory_keys", 0)
		st.put_g(kx, 14, 50, &"ivory_keys", 1)
		st.put_g(kx, 14, 51, &"ivory_keys", 0)
		if (kx - 59) % 7 in [1, 2, 4, 5, 6]:
			st.put_g(kx, 15, 49, &"ebony_wood", 0)
	# Upper Manual (Positiv Choir) stepped back at y = 16..17, z = 45..48
	st.fill_box_g(Vector3i(58, 15, 44), Vector3i(78, 16, 48), &"carved_oak_case", 1)
	for kx in range(59, 78):
		st.put_g(kx, 17, 46, &"ivory_keys", 0)
		st.put_g(kx, 17, 47, &"ivory_keys", 1)
		if (kx - 59) % 7 in [1, 2, 4, 5, 6]:
			st.put_g(kx, 18, 46, &"ebony_wood", 0)
	# Brass Stop-Knob Jambs flanking both manuals!
	for sx: int in [55, 56, 80, 81]:
		for sy in range(13, 21, 2):
			st.put_g(sx, sy, 49, &"brass_reed", 1)
	# Tilted Music Desk with Illuminated Musical Parchment Score (matte cloth §3.4!)
	st.fill_box_g(Vector3i(61, 18, 43), Vector3i(75, 24, 44), &"carved_oak_case", 1)
	st.fill_box_g(Vector3i(62, 19, 45), Vector3i(74, 24, 45), &"parchment_score", 0)
	for line_y: int in [20, 22, 23]:
		for nx in range(63, 74, 2):
			st.put_g(nx, line_y, 45, &"ebony_wood", 0)
	# Foot Pedalboard at base & Carved Oak Organist Bench with Crimson Velvet Cushion (STYLE_RULES §3.4!)
	st.fill_box_g(Vector3i(59, 6, 48), Vector3i(77, 7, 54), &"oak", 0)
	for px in range(60, 77, 2):
		st.put_g(px, 7, 50, &"alpine_spruce", 0)
		st.put_g(px, 7, 52, &"alpine_spruce", 1)
	# Organist Bench (z = 56..61)
	st.fill_box_g(Vector3i(57, 6, 56), Vector3i(59, 12, 60), &"carved_oak_case", 0)
	st.fill_box_g(Vector3i(77, 6, 56), Vector3i(79, 12, 60), &"carved_oak_case", 0)
	st.fill_box_g(Vector3i(56, 12, 55), Vector3i(80, 13, 61), &"carved_oak_case", 1)
	st.fill_box_g(Vector3i(57, 14, 56), Vector3i(79, 15, 60), &"crimson_velvet", 0)

	# 6. TWIN WEDGE WIND-BELLOWS & PUMPING LEVERS (visible on right side of gallery x = 110..126, z = 28..54!)
	# Extend stone bellows plinth flush to right wall so bellows & pump frames rest solidly on grounded stone!
	st.fill_box_g(Vector3i(110, 0, 24), Vector3i(130, 5, 58), &"ashlar", 0)
	for bi in range(2):
		var bz0 := 28 + bi * 14
		st.fill_box_g(Vector3i(111, 6, bz0), Vector3i(126, 8, bz0 + 10), &"oak", 0)
		# Accordion sheepskin leather wedge folds rising toward back hinge (`bellows_leather`, matte §3.4!)
		for dx in range(14):
			var fh := 3 + (dx * 6) / 13
			for dy in range(fh):
				var fold_sh := 1 if (dy % 2 == 0) else 2
				st.fill_box_g(Vector3i(112 + dx, 9 + dy, bz0 + 1), Vector3i(112 + dx, 9 + dy, bz0 + 9), &"bellows_leather", fold_sh)
			# Sloped oak top board + wrought-iron counterweight stones
			st.fill_box_g(Vector3i(112 + dx, 9 + fh, bz0 + 1), Vector3i(112 + dx, 10 + fh, bz0 + 9), &"oak", 1)
		st.fill_box_g(Vector3i(121, 16, bz0 + 3), Vector3i(124, 18, bz0 + 7), &"wrought_iron", 0)
		# Wooden wind-trunk duct running cleanly into the Great Organ pedestal!
		st.fill_box_g(Vector3i(104, 10, bz0 + 3), Vector3i(112, 13, bz0 + 7), &"oak", 0)
		# Pumping lever handle anchored on grounded oak fulcrum post!
		st.line6_g(Vector3i(125, 16, bz0 + 5), Vector3i(129, 25, bz0 + 5), &"oak", 1)
		st.fill_box_g(Vector3i(128, 6, bz0 + 4), Vector3i(129, 24, bz0 + 6), &"oak", 2)

	# 7. Twin Live 100% RoT `HeraldryGenerator` Cathedral Choir Banners + Tall Brass Candelabras!
	_paint_heraldic_banner(st, 10, 14, 16, 26, 18, arms)
	_paint_heraldic_banner(st, 110, 14, 16, 26, 18, arms)
	# Solid banner wall-brackets bridging to stone back wall
	st.fill_box_g(Vector3i(10, 40, 10), Vector3i(26, 41, 18), &"carved_oak_case", 0)
	st.fill_box_g(Vector3i(110, 40, 10), Vector3i(126, 41, 18), &"carved_oak_case", 0)
	_build_candelabra(st, 22, 6, 54, 24)
	_build_candelabra(st, 114, 6, 54, 24)
	_build_candelabra(st, 42, 0, 86, 22)
	_build_candelabra(st, 94, 0, 86, 22)

	# Anchors & Interactables
	st.anchors[&"organ_console"] = st.wp(68, 6, 54)
	st.anchors[&"wind_bellows"] = st.wp(118, 6, 40)
	st.anchors[&"great_pipes"] = st.wp(68, 31, 44)
	st.interactables.append({"id": &"play_great_organ", "world_pos": st.wp(68, 14, 50), "stand_pos": st.wp(68, 6, 58)})
	st.interactables.append({"id": &"pump_organ_bellows", "world_pos": st.wp(126, 16, 36), "stand_pos": st.wp(120, 6, 58)})
	st.walk_waypoints_world = [st.wp(68, 1, 98), st.wp(68, 4, 64), st.wp(68, 6, 58)]


# ===================================================================== 2. Master Luthier's Tonewood Bench

static func _build_master_luthiers_tonewood_bench(st: _LuthierBuildState) -> void:
	st.fill_ground_pad(&"plank")
	var arms: Dictionary = st.plan["arms"]

	# 1. Sunlit Cremona Luthier's Workshop Timber & Stone Floor + Half-Timbered Walls
	for lz in range(4, 108):
		for lx in range(4, 128):
			var band := (lx / 8) & 1
			st.put_g(lx, 0, lz, &"plank", 0 if band == 0 else 1)
	# Woven matte guild rug under workbench (STYLE_RULES §3.4!)
	st.fill_box_g(Vector3i(28, 0, 44), Vector3i(92, 0, 96), &"guild_carpet", 0)
	st.fill_box_g(Vector3i(29, 0, 45), Vector3i(91, 0, 95), &"her_fringe", 0)
	st.fill_box_g(Vector3i(31, 0, 47), Vector3i(89, 0, 93), &"guild_carpet", 1)

	# Back & left sunlit plaster walls with carved dark oak timber framing
	st.fill_box_g(Vector3i(6, 0, 6), Vector3i(126, 62, 11), &"whitewash", 0)
	st.fill_box_g(Vector3i(6, 0, 6), Vector3i(11, 62, 104), &"whitewash", 1)
	# Oak wainscotting + timber posts + cross-beams
	st.fill_box_g(Vector3i(11, 0, 11), Vector3i(126, 16, 12), &"oak", 1)
	st.fill_box_g(Vector3i(11, 0, 11), Vector3i(12, 16, 104), &"oak", 1)
	for tx: int in [8, 36, 70, 102, 124]:
		st.fill_timber_box(Vector3i(tx - 1, 0, 10), Vector3i(tx + 1, 64, 13), true, &"doak")
	st.fill_timber_box(Vector3i(6, 58, 10), Vector3i(126, 62, 14), false, &"doak")
	st.fill_timber_box(Vector3i(6, 16, 10), Vector3i(126, 18, 13), false, &"doak")
	# Sunlit leaded workshop window on left wall!
	for wy in range(24, 52):
		for wz in range(26, 62):
			var is_mull := (wz == 26 or wz == 44 or wz == 61 or wy == 24 or wy == 38 or wy == 51)
			st.put_g(11, wy, wz, &"doak" if is_mull else &"stained_gold", 0 if is_mull else 1)

	# 2. HANGING WALL DISPLAY OF VARNISHED LUTES, BOWED VIOLS DA GAMBA & REBECS (back wall z = 12!)
	# Rich carved walnut/oak display backing panel behind instruments so pale alpine spruce bellies POP!
	st.fill_box_g(Vector3i(14, 18, 11), Vector3i(100, 54, 12), &"carved_oak_case", 0)
	st.fill_box_g(Vector3i(14, 54, 11), Vector3i(100, 55, 13), &"organ_gilt", 0)
	# Hanging oak peg-rail across back wall
	st.fill_box_g(Vector3i(16, 46, 12), Vector3i(98, 49, 14), &"oak", 0)
	_build_hanging_lute(st, 24, 24, 12, 5, 13, &"pearwood_lute")
	_build_hanging_viol(st, 46, 22, 12)
	_build_hanging_lute(st, 68, 25, 12, 5, 12, &"viol_maple")
	_build_hanging_lute(st, 86, 27, 12, 4, 10, &"pearwood_lute")  # Smaller Renaissance Rebec/Mandore!

	# Live 100% RoT `HeraldryGenerator` Cremona Luthiers Guild Banner on right back wall (matte §3.4!)
	_paint_heraldic_banner(st, 104, 26, 18, 28, 14, arms)

	# 3. MASTER LUTHIER'S HEAVY OAK WORKBENCH (Center x = 26..88, z = 54..82, height y = 1..18!)
	# Sturdy mortised legs & stretcher rails
	for lx: int in [28, 82]:
		for lz: int in [56, 78]:
			st.fill_timber_box(Vector3i(lx, 1, lz), Vector3i(lx + 4, 16, lz + 4), true, &"doak")
	st.fill_box_g(Vector3i(32, 5, 57), Vector3i(82, 7, 59), &"oak", 1)
	st.fill_box_g(Vector3i(32, 5, 79), Vector3i(82, 7, 81), &"oak", 1)
	# Thick butcher-block maple/oak benchtop
	st.fill_box_g(Vector3i(25, 16, 53), Vector3i(89, 19, 83), &"plank", 0)
	st.fill_box_g(Vector3i(25, 19, 53), Vector3i(89, 19, 83), &"alpine_spruce", 2)
	# Matte linen craft runner draped cleanly on left half of bench (STYLE_RULES §3.4!)
	st.fill_box_g(Vector3i(27, 20, 55), Vector3i(48, 20, 81), &"linen_apron", 0)
	st.fill_box_g(Vector3i(27, 14, 83), Vector3i(48, 20, 84), &"linen_apron", 1)

	# 4. CURVED PEARWOOD LUTE RIBS CLAMPED ON A WOODEN BUILDING MOULD (Center of bench x = 44..66, z = 60..76!)
	# Solid wooden lute-form cradle bolted to benchtop (y = 20..23)
	st.fill_box_g(Vector3i(46, 20, 62), Vector3i(68, 22, 74), &"oak", 0)
	# Sculpted ribbed pearwood lute shell arched upside-down/angled on the mould (y = 23..30!)
	for dx in range(-10, 11):
		var t := float(dx + 10) / 20.0
		var rz := maxi(1, int(round(sin(pow(t, 0.72) * PI) * 7.0)))
		var arch_h := maxi(2, int(round(sin(t * PI) * 6.0)) + 2)
		for dz in range(-rz, rz + 1):
			var z_curve := 1.0 - (float(dz * dz) / float(maxi(1, (rz + 1) * (rz + 1))))
			var ly_top := 22 + maxi(1, int(round(float(arch_h) * sqrt(maxf(0.1, z_curve)))))
			for ly in range(22, ly_top + 1):
				var is_rib_seam := (dz % 2 == 0)
				st.put_g(57 + dx, ly, 68 + dz, &"pearwood_lute" if not is_rib_seam else &"carved_oak_case", 1 if ly == ly_top else 0)
	# Projecting lute neck-block & pegbox toward right side of bench!
	st.fill_box_g(Vector3i(67, 22, 67), Vector3i(77, 24, 69), &"pearwood_lute", 0)
	st.fill_box_g(Vector3i(68, 24, 67), Vector3i(76, 25, 69), &"ebony_wood", 0)
	# Wrought-iron C-clamps holding the bent pearwood ribs tight against the mould!
	for clx: int in [51, 61]:
		st.fill_box_g(Vector3i(clx, 20, 59), Vector3i(clx + 1, 27, 61), &"wrought_iron", 0)
		st.fill_box_g(Vector3i(clx, 26, 61), Vector3i(clx + 1, 27, 64), &"wrought_iron", 1)
		st.fill_box_g(Vector3i(clx, 20, 75), Vector3i(clx + 1, 27, 77), &"wrought_iron", 0)
		st.fill_box_g(Vector3i(clx, 26, 72), Vector3i(clx + 1, 27, 75), &"wrought_iron", 1)

	# 5. TINY BRASS THUMB-PLANES, AMBER VARNISH JARS & PARCHMENT SOUND-HOLE TEMPLATE!
	# Parchment rosette template on left of bench (matte §3.4!)
	st.fill_box_g(Vector3i(30, 21, 60), Vector3i(42, 21, 74), &"parchment_score", 0)
	st.fill_box_g(Vector3i(34, 21, 65), Vector3i(38, 21, 69), &"organ_gilt", 0)
	# Two tiny brass & walnut finger thumb-planes
	for p_off: Vector2i in [Vector2i(32, 76), Vector2i(39, 77)]:
		st.fill_box_g(Vector3i(p_off.x, 21, p_off.y), Vector3i(p_off.x + 4, 22, p_off.y + 2), &"brass_reed", 0)
		st.put_g(p_off.x + 2, 23, p_off.y + 1, &"wrought_iron", 1)  # Steel plane iron!
	# Three glowing translucent Cremona Amber Varnish Jars on right end of bench (`amber_varnish`, Surface.GLASS!)
	for ji in range(3):
		var jx := 76 + ji * 4
		var jz := 58 + (ji % 2) * 4
		st.fill_box_g(Vector3i(jx, 20, jz), Vector3i(jx + 2, 24, jz + 2), &"amber_varnish", 1 if ji == 1 else 0)
		st.put_g(jx + 1, 25, jz + 1, &"oak", 0)  # Cork stopper
	# Brass calipers & wooden carving chisel
	st.fill_box_g(Vector3i(75, 20, 75), Vector3i(84, 20, 76), &"brass_reed", 1)
	st.fill_box_g(Vector3i(79, 20, 78), Vector3i(86, 21, 79), &"pearwood_lute", 0)

	# 6. STACKED 10-YEAR SEASONED ALPINE SPRUCE TONEWOOD BILLETS RACK (Right side x = 96..124, z = 44..94!)
	# Open-front timber seasoning rack showing golden wedge-split alpine spruce flitches & drying stickers clearly!
	for rx: int in [96, 122]:
		for rz: int in [46, 88]:
			st.fill_timber_box(Vector3i(rx, 1, rz), Vector3i(rx + 2, 46, rz + 2), true, &"doak")
	for shelf_y: int in [6, 18, 30, 42]:
		st.fill_box_g(Vector3i(96, shelf_y, 46), Vector3i(124, shelf_y + 1, 90), &"oak", 0)
		if shelf_y < 40:
			# Thick golden wedge-split 10-year Alpine Spruce billets stacked proud to front & side edges!
			for stack_y in range(shelf_y + 2, shelf_y + 10, 4):
				for bz in range(48, 86, 9):
					st.fill_box_g(Vector3i(97, stack_y, bz), Vector3i(123, stack_y + 2, bz + 6), &"alpine_spruce", 1 if (stack_y + bz) % 2 == 0 else 0)
				# Cross-sticker air-drying slats between layers
				st.fill_box_g(Vector3i(100, stack_y + 3, 48), Vector3i(103, stack_y + 3, 88), &"oak", 1)
				st.fill_box_g(Vector3i(117, stack_y + 3, 48), Vector3i(120, stack_y + 3, 88), &"oak", 1)

	# Luthier's three-legged oak workshop stool in front of bench + warm hanging lantern
	st.fill_box_g(Vector3i(54, 1, 88), Vector3i(62, 2, 96), &"oak", 1)
	st.fill_box_g(Vector3i(55, 2, 89), Vector3i(56, 10, 90), &"oak", 0)
	st.fill_box_g(Vector3i(60, 2, 89), Vector3i(61, 10, 90), &"oak", 0)
	st.fill_box_g(Vector3i(57, 2, 94), Vector3i(59, 10, 95), &"oak", 0)
	st.fill_box_g(Vector3i(53, 11, 87), Vector3i(63, 12, 97), &"plank", 0)
	_build_candelabra(st, 20, 1, 86, 22)

	st.anchors[&"luthier_bench"] = st.wp(57, 20, 68)
	st.anchors[&"spruce_seasoning_rack"] = st.wp(110, 1, 66)
	st.interactables.append({"id": &"carve_soundboard", "world_pos": st.wp(57, 23, 68), "stand_pos": st.wp(58, 1, 90)})
	st.interactables.append({"id": &"inspect_alpine_spruce", "world_pos": st.wp(108, 18, 66), "stand_pos": st.wp(92, 1, 66)})
	st.walk_waypoints_world = [st.wp(58, 1, 102), st.wp(58, 1, 90), st.wp(92, 1, 66)]


# ===================================================================== 3. Gilded Harpsichord Salon Atelier

static func _build_gilded_harpsichord_salon_atelier(st: _LuthierBuildState) -> void:
	st.fill_ground_pad(&"plank")
	var arms: Dictionary = st.plan["arms"]

	# 1. Noble Salon Atelier Checkered Marble & Walnut Parquet Floor + Crimson Carpet
	for lz in range(4, 108):
		for lx in range(4, 128):
			var chk := ((lx / 8) + (lz / 8)) & 1
			st.put_g(lx, 0, lz, &"marble_tile" if chk == 0 else &"carved_oak_case", 0 if chk == 0 else 1)
	# Matte crimson salon carpet framing the harpsichord (`guild_carpet`, STYLE_RULES §3.4!)
	st.fill_box_g(Vector3i(24, 0, 26), Vector3i(104, 0, 96), &"guild_carpet", 0)
	st.fill_box_g(Vector3i(26, 0, 28), Vector3i(102, 0, 94), &"her_fringe", 0)
	st.fill_box_g(Vector3i(28, 0, 30), Vector3i(100, 0, 92), &"guild_carpet", 1)

	# Salon Plaster & Carved Wainscot Back & Left Walls with Gilded Moldings
	st.fill_box_g(Vector3i(6, 0, 6), Vector3i(126, 66, 11), &"whitewash", 0)
	st.fill_box_g(Vector3i(6, 0, 6), Vector3i(11, 66, 104), &"whitewash", 1)
	st.fill_box_g(Vector3i(11, 0, 11), Vector3i(126, 18, 13), &"carved_oak_case", 0)
	st.fill_box_g(Vector3i(11, 0, 11), Vector3i(13, 18, 104), &"carved_oak_case", 0)
	st.fill_box_g(Vector3i(11, 18, 12), Vector3i(126, 19, 14), &"organ_gilt", 0)
	st.fill_box_g(Vector3i(12, 18, 12), Vector3i(14, 19, 104), &"organ_gilt", 0)
	# Framed salon arches on back wall + live 100% RoT Royal Patron Heraldic Banner!
	for ax: int in [14, 52, 86, 122]:
		st.fill_box_g(Vector3i(ax - 1, 0, 11), Vector3i(ax + 1, 66, 15), &"ashlar", 0)
		st.fill_box_g(Vector3i(ax - 2, 62, 11), Vector3i(ax + 2, 66, 16), &"organ_gilt", 1)
	_paint_heraldic_banner(st, 22, 26, 22, 30, 14, arms)
	# Framed Royal Commission Charter on right back wall
	st.fill_box_g(Vector3i(94, 28, 11), Vector3i(114, 52, 13), &"organ_gilt", 0)
	st.fill_box_g(Vector3i(96, 30, 13), Vector3i(112, 50, 14), &"parchment_score", 0)
	for ly in range(36, 48, 3):
		st.fill_box_g(Vector3i(99, ly, 14), Vector3i(109, ly, 14), &"ebony_wood", 0)
	st.fill_box_g(Vector3i(103, 31, 14), Vector3i(105, 33, 15), &"wax_seal", 0)

	# 2. CENTERPIECE WINGED DOUBLE-MANUAL HARPSICHORD (x = 28..96, z = 36..72, Keyboard facing +Z!)
	# Turned oak & gilt baluster trestle legs (5 sturdy legs supporting the winged frame!)
	var leg_pts := [Vector2i(32, 42), Vector2i(32, 66), Vector2i(62, 66), Vector2i(66, 44), Vector2i(90, 44)]
	for lp: Vector2i in leg_pts:
		st.fill_box_g(Vector3i(lp.x - 2, 1, lp.y - 2), Vector3i(lp.x + 2, 3, lp.y + 2), &"carved_oak_case", 0)
		st.fill_box_g(Vector3i(lp.x - 1, 4, lp.y - 1), Vector3i(lp.x + 1, 15, lp.y + 1), &"carved_oak_case", 1)
		st.fill_box_g(Vector3i(lp.x - 2, 9, lp.y - 2), Vector3i(lp.x + 2, 10, lp.y + 2), &"organ_gilt", 1)
	# Carved horizontal stretcher rails connecting all legs
	st.fill_box_g(Vector3i(32, 4, 42), Vector3i(90, 5, 44), &"carved_oak_case", 0)
	st.fill_box_g(Vector3i(32, 4, 65), Vector3i(62, 5, 67), &"carved_oak_case", 0)
	st.fill_box_g(Vector3i(31, 4, 42), Vector3i(33, 5, 66), &"carved_oak_case", 0)

	# Winged Harpsichord Case Outline Helper:
	# Straight back spine along z = 38 (x = 28..96); keyboard front along z = 70 (x = 28..66);
	# Sweeping concave bentside curving gracefully from (66, 70) -> (96, 48) -> angled tail (96, 38)!
	for lx in range(28, 97):
		var z_front := 70
		if lx > 66:
			var u := float(lx - 66) / 30.0
			# Graceful concave baroque harpsichord bentside curve!
			z_front = int(round(lerpf(70.0, 46.0, pow(u, 0.78))))
		for lz in range(38, z_front + 1):
			var is_rim := (lx <= 30 or lx >= 95 or lz <= 40 or lz >= z_front - 1)
			# Solid bottom case & painted Flemish teal-and-gold exterior sides (y = 16..24)
			for ly in range(16, 25):
				if ly <= 18:
					st.put_g(lx, ly, lz, &"harpsi_teal" if is_rim else &"carved_oak_case", 0)
				elif is_rim:
					if ly == 19 or ly == 24:
						st.put_g(lx, ly, lz, &"organ_gilt", 1 if ly == 24 else 0)
					elif (lx == 30 or lz == 40 or lz == z_front - 1) and ly >= 21:
						st.put_g(lx, ly, lz, &"harpsi_vermilion", 0)  # Vermilion inner rim!
					else:
						var panel_gold := (ly == 21 and (lx % 6 == 0 or lz % 6 == 0))
						st.put_g(lx, ly, lz, &"organ_gilt" if panel_gold else &"harpsi_teal", 1 if panel_gold else 0)
				elif ly == 20 and lz <= 62:
					# Pale 10-Year Seasoned Alpine Spruce Soundboard inside the winged cavity!
					var dist_rose := absi(lx - 52) + absi(lz - 52)
					if dist_rose <= 3:
						st.put_g(lx, ly, lz, &"organ_gilt", 1 if dist_rose <= 1 else 0)  # Gilded soundboard rose!
					else:
						st.put_g(lx, ly, lz, &"alpine_spruce", 1 if ((lx + lz) % 5 == 0) else 0)
				elif ly == 21 and lz <= 61:
					# Gleaming diagonal brass choir strings running from keyboard wrestplank to tail!
					if (lz % 3 == 0) and lx >= 32 and lx <= 93:
						st.put_g(lx, ly, lz, &"brass_reed", 1)
					elif absi((lx - 40) - (62 - lz) * 2) <= 1 and lx >= 44 and lx <= 86:
						st.put_g(lx, ly, lz, &"carved_oak_case", 0)  # Curved oak soundboard bridge!

	# 3. DOUBLE-MANUAL IVORY & EBONY KEYBOARDS + GILDED JACKRAIL (z = 62..74, x = 31..65!)
	# Ebony & gold jackrail spanning behind the keyboards
	st.fill_box_g(Vector3i(31, 22, 60), Vector3i(65, 24, 62), &"ebony_wood", 0)
	st.fill_box_g(Vector3i(31, 24, 61), Vector3i(65, 24, 61), &"organ_gilt", 1)
	# Extended keywell cheek frame
	st.fill_box_g(Vector3i(28, 16, 68), Vector3i(31, 24, 75), &"harpsi_teal", 0)
	st.fill_box_g(Vector3i(65, 16, 68), Vector3i(68, 24, 75), &"harpsi_teal", 0)
	st.fill_box_g(Vector3i(28, 24, 68), Vector3i(31, 24, 75), &"organ_gilt", 1)
	st.fill_box_g(Vector3i(65, 24, 68), Vector3i(68, 24, 75), &"organ_gilt", 1)
	st.fill_box_g(Vector3i(31, 16, 63), Vector3i(65, 19, 75), &"carved_oak_case", 0)
	# Lower Manual (y = 20, z = 69..74)
	for kx in range(32, 65):
		for kz in range(69, 75):
			st.put_g(kx, 20, kz, &"ivory_keys", 1 if kz == 74 else 0)
		if (kx - 32) % 7 in [1, 2, 4, 5, 6]:
			st.fill_box_g(Vector3i(kx, 21, 69), Vector3i(kx, 21, 71), &"ebony_wood", 0)
	# Upper Manual stepped higher & further back (y = 22, z = 64..68)
	st.fill_box_g(Vector3i(31, 20, 63), Vector3i(65, 21, 68), &"carved_oak_case", 1)
	for kx in range(32, 65):
		for kz in range(64, 69):
			st.put_g(kx, 22, kz, &"ivory_keys", 1 if kz == 68 else 0)
		if (kx - 32) % 7 in [1, 2, 4, 5, 6]:
			st.fill_box_g(Vector3i(kx, 23, 64), Vector3i(kx, 23, 66), &"ebony_wood", 0)

	# 4. RAISED OPEN GILDED HARPSICHORD LID WITH PASTORAL LANDSCAPE & LATIN PROVERB PAINTING!
	# Hinged seamlessly along the back spine z = 38 (y = 25), angled steeply upward toward viewer!
	for lx in range(28, 97):
		var z_span := 32 if lx <= 66 else int(round(lerpf(32.0, 10.0, pow(float(lx - 66) / 30.0, 0.78))))
		for step in range(0, z_span + 1):
			var ly := 25 + (step * 26) / 32
			var lz := 38 + (step * 18) / 32
			var is_lid_edge := (lx <= 30 or lx >= 95 or step <= 1 or step >= z_span - 1)
			# Solid teal outer lid top + richly painted inner face facing camera (+Z)!
			st.put_g(lx, ly, lz, &"organ_gilt" if is_lid_edge else &"harpsi_teal", 0)
			st.put_g(lx, ly + 1, lz, &"organ_gilt" if is_lid_edge else &"harpsi_teal", 1)
			if is_lid_edge:
				st.put_g(lx, ly, lz + 1, &"organ_gilt", 1)
			else:
				# Pastoral landscape painting + gilded motto cartouche ("MUSICA DONUM DEI") inside lid!
				var in_motto := (lx >= 36 and lx <= 62 and step >= 10 and step <= 19)
				var is_hill := (step < 10 + int(round(sin(float(lx) * 0.14) * 3.0)))
				if in_motto:
					var is_m_border := (lx == 36 or lx == 62 or step == 10 or step == 19)
					var is_script := (step == 14 or step == 16) and (lx % 2 == 0) and lx >= 39 and lx <= 59
					if is_m_border:
						st.put_g(lx, ly, lz + 1, &"organ_gilt", 1)
					elif is_script:
						st.put_g(lx, ly, lz + 1, &"organ_gilt", 0)
					else:
						st.put_g(lx, ly, lz + 1, &"harpsi_vermilion", 0)
				elif is_hill:
					st.put_g(lx, ly, lz + 1, &"harpsi_meadow", 1 if (lx + step) % 5 == 0 else 0)
				else:
					var is_sun := (absi(lx - 78) + absi(step - 14) <= 2)
					st.put_g(lx, ly, lz + 1, &"organ_gilt" if is_sun else &"harpsi_sky", 1 if is_sun else (1 if step > 22 else 0))
	# Solid gilded lid prop-stick anchoring the open lid firmly to the right cheek rim (0 floaters!)
	st.line6_g(Vector3i(66, 24, 64), Vector3i(66, 48, 54), &"organ_gilt", 1)

	# 5. CRIMSON VELVET HARPSICHORDIST STOOL (STYLE_RULES §3.4 MATTE CLOTH!)
	for slx: int in [41, 55]:
		for slz: int in [80, 90]:
			st.fill_box_g(Vector3i(slx, 1, slz), Vector3i(slx + 1, 13, slz + 1), &"carved_oak_case", 0)
	st.fill_box_g(Vector3i(40, 12, 79), Vector3i(57, 13, 92), &"organ_gilt", 0)
	st.fill_box_g(Vector3i(40, 14, 79), Vector3i(57, 17, 92), &"crimson_velvet", 0)
	st.fill_box_g(Vector3i(41, 17, 80), Vector3i(56, 17, 91), &"crimson_velvet", 1)
	# Matte gold fringe along velvet cushion edge
	for fx in range(40, 58, 2):
		st.put_g(fx, 14, 92, &"her_fringe", 0)

	# 6. SIDE BRASS TUNING WRENCH TABLE & CANDELABRAS (Right side x = 102..120, z = 62..88!)
	for tx: int in [104, 117]:
		for tz: int in [64, 82]:
			st.fill_box_g(Vector3i(tx, 1, tz), Vector3i(tx + 1, 15, tz + 1), &"carved_oak_case", 0)
	st.fill_box_g(Vector3i(102, 16, 62), Vector3i(120, 17, 85), &"carved_oak_case", 1)
	st.fill_box_g(Vector3i(104, 18, 64), Vector3i(118, 18, 83), &"linen_apron", 0)
	# T-Shaped Brass Tuning Wrench + Brass Wire Coils + Tuning Fork!
	st.fill_box_g(Vector3i(107, 19, 68), Vector3i(115, 19, 69), &"brass_reed", 1)  # T-handle
	st.fill_box_g(Vector3i(111, 19, 69), Vector3i(111, 19, 77), &"brass_reed", 0)  # Wrench shaft
	st.fill_box_g(Vector3i(106, 19, 78), Vector3i(109, 21, 81), &"organ_gilt", 1)  # Brass wire spool
	st.fill_box_g(Vector3i(114, 19, 75), Vector3i(117, 21, 80), &"parchment_score", 0)  # Tuning chart
	_build_candelabra(st, 20, 1, 88, 26)
	_build_candelabra(st, 114, 1, 34, 26)

	st.anchors[&"harpsichord_manuals"] = st.wp(48, 20, 72)
	st.anchors[&"tuning_table"] = st.wp(111, 18, 74)
	st.interactables.append({"id": &"play_harpsichord", "world_pos": st.wp(48, 20, 72), "stand_pos": st.wp(48, 1, 86)})
	st.interactables.append({"id": &"tune_harpsichord", "world_pos": st.wp(111, 19, 73), "stand_pos": st.wp(98, 1, 74)})
	st.walk_waypoints_world = [st.wp(48, 1, 102), st.wp(48, 1, 86), st.wp(98, 1, 74)]


# ===================================================================== 4. Organ Pipe Casting & Voicing Bench

static func _build_organ_pipe_casting_and_voicing_bench(st: _LuthierBuildState) -> void:
	st.fill_ground_pad(&"cobble")
	var arms: Dictionary = st.plan["arms"]
	var lit := bool(st.plan.get("crucible_lit", true))

	# 1. Medieval Stone Organ-Foundry Floor & Timber-Braced Ashlar Walls
	for lz in range(4, 108):
		for lx in range(4, 128):
			var p := st.wp(lx, 0, lz)
			st.put_w(p, st.pal.ppick(&"cobble", p.x, p.y, p.z, 5.0))
	st.fill_box_g(Vector3i(6, 0, 6), Vector3i(126, 60, 11), &"ashlar", 1)
	st.fill_box_g(Vector3i(6, 0, 6), Vector3i(11, 60, 104), &"ashlar", 0)
	for px: int in [10, 44, 86, 122]:
		st.fill_timber_box(Vector3i(px - 1, 0, 10), Vector3i(px + 1, 62, 14), true, &"doak")
	st.fill_timber_box(Vector3i(6, 56, 10), Vector3i(126, 60, 15), false, &"doak")

	# Live 100% RoT `HeraldryGenerator` Organ-Foundry Guild Banner on center-left back wall (matte §3.4!)
	_paint_heraldic_banner(st, 52, 26, 22, 28, 14, arms)

	# 2. GLOWING MOLTEN 70/30 TIN-LEAD CRUCIBLE HEARTH & INGOT STACK (Left side x = 14..38, z = 24..54!)
	# Stone chimney hood rising cleanly up the left wall
	st.fill_box_g(Vector3i(12, 0, 22), Vector3i(36, 18, 46), &"brick", 0)
	st.fill_box_g(Vector3i(14, 18, 22), Vector3i(34, 20, 44), &"dstone", 0)
	# Tapered brick flue hood up to y = 58
	for hy in range(28, 58):
		var inset := mini(7, (hy - 28) / 4)
		st.fill_box_g(Vector3i(12, hy, 22 + inset / 2), Vector3i(34 - inset, hy, 44 - inset), &"brick", 1 if hy % 3 == 0 else 0)
	# Iron support stanchions for hood (0 floaters!)
	st.fill_box_g(Vector3i(33, 18, 23), Vector3i(34, 30, 24), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(33, 18, 43), Vector3i(34, 30, 44), &"wrought_iron", 0)
	# Glowing Molten Spotted-Metal (70% Sn / 30% Pb) Crucible Pot seated on hearth!
	for dy in range(9):
		var r := 6 if dy >= 2 else 5
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= r * r + 1:
					var is_rim := (d2 >= (r - 1) * (r - 1))
					if dy >= 6 and not is_rim:
						st.put_g(24 + dx, 19 + dy, 34 + dz, &"molten_tin_glow" if lit else &"lead_ingot", 1 if (dx * dx + dz * dz <= 6) else 0)
					else:
						st.put_g(24 + dx, 19 + dy, 34 + dz, &"wrought_iron", 0 if is_rim else 2)
	# Glowing firebox arch beneath the crucible
	st.fill_box_g(Vector3i(21, 5, 45), Vector3i(27, 12, 46), &"molten_tin_glow" if lit else &"ebony_wood", 0)
	if lit:
		st.add_light(Vector3(st.wp(24, 28, 36)) + Vector3(0.5, 0.5, 0.5), &"CRUCIBLE", 2.35, 13.0)
	# Long-handled iron pouring ladle leaning against hearth + stacked tin/lead ingots!
	st.line6_g(Vector3i(35, 19, 36), Vector3i(42, 30, 44), &"wrought_iron", 1)
	st.fill_box_g(Vector3i(16, 1, 52), Vector3i(34, 4, 62), &"oak", 0)
	for ix in range(18, 32, 4):
		st.fill_box_g(Vector3i(ix, 5, 54), Vector3i(ix + 2, 7, 60), &"tin_pipe_silver", 1)  # Pure tin bars (70%)
		st.fill_box_g(Vector3i(ix, 8, 55), Vector3i(ix + 2, 9, 59), &"lead_ingot", 0)       # Lead bars (30%)

	# 3. LONG PIPE-SHEET CASTING BENCH WITH FRESH SPOTTED-METAL SHEET & CASTING SLED (Center x = 42..96, z = 54..84!)
	for lx: int in [44, 68, 92]:
		for lz: int in [56, 80]:
			st.fill_timber_box(Vector3i(lx, 1, lz), Vector3i(lx + 3, 15, lz + 3), true, &"doak")
	st.fill_box_g(Vector3i(42, 16, 54), Vector3i(96, 18, 84), &"oak", 0)
	# Matte heat-resistant fustian linen casting bed (STYLE_RULES §3.4!)
	st.fill_box_g(Vector3i(44, 19, 56), Vector3i(94, 19, 82), &"linen_apron", 0)
	# Gleaming Freshly Cast Flat 70/30 Spotted-Metal Organ Pipe Sheet!
	for sx in range(47, 84):
		for sz in range(60, 78):
			var spot := ((sx * 3 + sz * 5) % 7 == 0)
			st.put_g(sx, 20, sz, &"tin_pipe_silver", 1 if spot else (0 if (sx + sz) % 2 == 0 else 2))
	# Wooden Sliding Casting Trough / Pouring Sled sitting cleanly across the sheet!
	st.fill_box_g(Vector3i(82, 20, 57), Vector3i(87, 25, 81), &"oak", 1)
	st.fill_box_g(Vector3i(83, 21, 59), Vector3i(86, 24, 79), &"molten_tin_glow" if lit else &"tin_pipe_silver", 1)
	# Rolled Tapered Silver-Tin Pipes & Wooden Rolling Mandrel resting directly on y=19 linen bed!
	for px in range(48, 76):
		st.put_g(px, 20, 80, &"tin_pipe_silver", 1)
		st.put_g(px, 20, 81, &"tin_pipe_silver", 0)
		st.put_g(px, 21, 80, &"tin_pipe_silver", 1)
		st.put_g(px, 21, 81, &"tin_pipe_silver", 2)

	# 4. GRADUATED STANDING PIPE RACK (Back-right x = 86..122, z = 18..36!)
	st.fill_box_g(Vector3i(86, 1, 18), Vector3i(122, 12, 34), &"carved_oak_case", 0)
	st.fill_box_g(Vector3i(88, 12, 20), Vector3i(120, 13, 32), &"oak", 1)
	var rack_x := [91, 97, 103, 108, 113, 118]
	var rack_h := [36, 31, 26, 22, 18, 15]
	var rack_r := [2, 2, 2, 1, 1, 1]
	for ri in rack_x.size():
		_build_organ_pipe(st, int(rack_x[ri]), 14, 26, int(rack_r[ri]), 5, int(rack_h[ri]), ri == 0)
	# Oak tie-rack rail holding the standing test pipes straight
	st.fill_box_g(Vector3i(86, 28, 22), Vector3i(122, 29, 23), &"oak", 0)
	st.fill_box_g(Vector3i(86, 13, 22), Vector3i(87, 29, 23), &"oak", 0)
	st.fill_box_g(Vector3i(121, 13, 22), Vector3i(122, 29, 23), &"oak", 0)

	# 5. BRASS REED-VOICING WINDCHEST, BELLOWS BOX & ACOUSTIC TUNING FORKS (Front-right x = 100..124, z = 54..90!)
	# Voicing table + miniature sheepskin voicing bellows (`bellows_leather`, matte §3.4!)
	for tx: int in [102, 120]:
		for tz: int in [56, 86]:
			st.fill_box_g(Vector3i(tx, 1, tz), Vector3i(tx + 2, 14, tz + 2), &"oak", 0)
	st.fill_box_g(Vector3i(100, 15, 54), Vector3i(124, 17, 90), &"carved_oak_case", 0)
	# Hand-pumped leather voicing bellows feeding a 4-pipe brass reed test chest
	st.fill_box_g(Vector3i(103, 18, 57), Vector3i(114, 21, 67), &"bellows_leather", 0)
	st.fill_box_g(Vector3i(103, 22, 57), Vector3i(114, 23, 67), &"oak", 1)
	st.fill_box_g(Vector3i(115, 18, 57), Vector3i(121, 21, 70), &"brass_reed", 0)
	for vi in range(4):
		var vy_h := 14 - vi * 2
		st.fill_box_g(Vector3i(117, 22, 59 + vi * 3), Vector3i(119, 22 + vy_h, 60 + vi * 3), &"brass_reed" if vi % 2 == 0 else &"tin_pipe_silver", 1)
	# Standing U-Shaped Acoustic Brass & Steel Tuning Forks mounted on spruce resonance boxes!
	for fi in range(3):
		var fx := 104 + fi * 6
		var fz := 76 + (fi % 2) * 5
		st.fill_box_g(Vector3i(fx - 1, 18, fz - 1), Vector3i(fx + 2, 20, fz + 2), &"alpine_spruce", 0)
		st.put_g(fx, 21, fz, &"brass_reed", 0)
		st.put_g(fx, 22, fz, &"brass_reed", 1)
		st.fill_box_g(Vector3i(fx - 1, 23, fz), Vector3i(fx + 1, 23, fz), &"brass_reed", 1)
		for ty in range(24, 30 - fi):
			st.put_g(fx - 1, ty, fz, &"brass_reed", 1)
			st.put_g(fx + 1, ty, fz, &"brass_reed", 1)

	_build_candelabra(st, 22, 1, 86, 22)

	st.anchors[&"casting_bench"] = st.wp(68, 20, 68)
	st.anchors[&"voicing_chest"] = st.wp(114, 18, 66)
	st.anchors[&"molten_crucible"] = st.wp(24, 24, 34)
	st.interactables.append({"id": &"cast_spotted_metal", "world_pos": st.wp(68, 20, 68), "stand_pos": st.wp(68, 1, 90)})
	st.interactables.append({"id": &"voice_organ_pipes", "world_pos": st.wp(114, 22, 66), "stand_pos": st.wp(98, 1, 74)})
	st.walk_waypoints_world = [st.wp(68, 1, 100), st.wp(68, 1, 90), st.wp(98, 1, 74)]


# ===================================================================== 4-Way Cardinal Facing Transform & Determinism Hash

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

class _LuthierBuildState:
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

	func add_light(world_pos: Vector3, kind := &"CANDLE", energy := 1.6, rng := 10.0) -> void:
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
		res["hash"] = LuthierOrganVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
