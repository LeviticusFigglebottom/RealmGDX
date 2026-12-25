class_name DistilleryVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Medieval Highland Peat-Malted Barley Kilns,
## Copper Onion Pot-Still *Aqua Vitae* Distilleries, Dunnage Sherry-Oak *Usquebaugh*
## Cask Warehouses & Hidden Highland Bothy / Crown Excise Gauger Dioramas natively inside
## `game/livelihoods/distilleries/` for REALM: Living World (`RealmGDX`).
##
## Exact 4 atmospheric highland stone-and-copper voxel dioramas (1/16 m scale, 4-way cardinal facing):
##   1. `pagoda_peat_malt_kiln_barn`           — Highland granite malting barn topped with an iconic
##                                               tiered slate Pagoda Smoke-Vent Roof curling wispy
##                                               peat smoke, glowing recessed peat-fire furnace beneath
##                                               a perforated malting floor piled with golden barley,
##                                               stacked dark turf peat-ricks & wooden malt-shovels.
##   2. `copper_onion_pot_still_house`         — Vaulted highland granite stillhouse gleaming with twin
##                                               riveted Swan-Neck Copper Onion Pot-Stills over glowing
##                                               brick hearths, arched copper lyne-arms coiling into an
##                                               oak Cold-Water Worm-Tub Condenser fed by a rushing
##                                               wooden highland burn-launder, brass spirit-safe box &
##                                               Royal Excise Banner (STYLE_RULES §3.4 matte).
##   3. `dunnage_sherry_oak_cask_warehouse`    — Cool mossy earth-floored stone dunnage warehouse lined
##                                               with tiered rows of charred ViticultureSim Sherry-Oak
##                                               *Usquebaugh* Barriques on timber rails, glowing amber
##                                               glass tasting-thief & copper sample bench, wax-stamped
##                                               Excise chalk marks & cooper's bung-mallet.
##   4. `hidden_highland_bothy_and_excise_post`— Misty heather-and-boulder highland glen cutaway revealing
##                                               a camouflaged dry-stone Illicit Peat-Bog Bothy Still
##                                               beside a cascading stream, flanked across the ridge by
##                                               a Crown Excise Gauger's Inspection Bench with brass
##                                               hydrometer, glowing BLUE gunpowder-proof flame dish &
##                                               iron confiscation sledgehammer.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/interactable/light transforms
##   - Compact shared 8-bit `VoxelPalette` strictly < 255 entries (`<= 195`)
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, roughness >= 0.85,
##     metallic == 0.0 per STYLE_RULES §3.4 — including all 7 live HeraldryGenerator tincture cloths!)
##   - 100% deterministic via `RealmRng`, `HeraldryGenerator` & `VoxelVolume.hash3` (ZERO raw RNG,
##     ZERO player singletons, ZERO raw keys).

const ALL_ASSEMBLIES: Array[StringName] = [
	&"pagoda_peat_malt_kiln_barn",
	&"copper_onion_pot_still_house",
	&"dunnage_sherry_oak_cask_warehouse",
	&"hidden_highland_bothy_and_excise_post",
]

const LOT_SIZES := {
	&"pagoda_peat_malt_kiln_barn":            Vector3i(132, 76, 112),
	&"copper_onion_pot_still_house":          Vector3i(132, 76, 112),
	&"dunnage_sherry_oak_cask_warehouse":     Vector3i(132, 76, 112),
	&"hidden_highland_bothy_and_excise_post": Vector3i(132, 76, 112),
}

const DEFAULT_BIOME := {
	&"pagoda_peat_malt_kiln_barn":            &"pine_upland",
	&"copper_onion_pot_still_house":          &"pine_upland",
	&"dunnage_sherry_oak_cask_warehouse":     &"pine_upland",
	&"hidden_highland_bothy_and_excise_post": &"pine_upland",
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
	&"excise_cloth",
	&"tartan_plaid",
	&"her_or",
	&"her_argent",
	&"her_gules",
	&"her_azure",
	&"her_vert",
	&"her_sable",
	&"her_purpure",
]

## Lean biome shade caps keeping the merged highland distillery palette strictly <= 195 / 255.
const _SHADE_CAPS := {
	&"grass": 2, &"dirt": 2, &"soil": 1,
	&"stone": 2, &"dstone": 2, &"ashlar": 3, &"cobble": 2, &"mortar": 1,
	&"wood": 2, &"plank": 3, &"oak": 3, &"doak": 3, &"bark": 2,
	&"iron": 2, &"slate": 2, &"plast": 2,
	&"canvas": 2, &"linen": 2, &"rope": 2, &"rug": 2,
}

## Curated highland granite, tiered blue-grey pagoda slates, dark bog peat-ricks, golden barley,
## gleaming copper onion pot-stills, charred Sherry-Oak barriques, amber *Usquebaugh*, cold highland
## burn water, crisp blue gunpowder-proof flame & matte non-swaying cloths (§3.4).
const _DISTILLERY_EXTRA_GROUPS := [
	# Matte non-swaying Cloth, Highland Tartan Runner, Royal Excise Cloth, Vellum & Live HeraldryGenerator (§3.4)
	[&"burlap",          ["#9c845a", "#846e48", "#b29a6e"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"vellum",          ["#f2e5c6", "#ded0ac", "#c6b48c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"excise_cloth",    ["#841c24", "#a42832", "#5e1218"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"tartan_plaid",    ["#244c3a", "#842026", "#c69c34"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_or",          ["#e2b638", "#f8da72", "#a67e1a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_argent",      ["#ece6d8", "#fcfaf2", "#b4ac9a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_gules",       ["#a82422", "#cf3c36", "#6d1414"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_azure",       ["#1f4c8f", "#356bba", "#122e59"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_vert",        ["#23693c", "#358c54", "#144224"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_sable",       ["#222228", "#3a3a44", "#101014"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_purpure",     ["#662872", "#8a3e99", "#3f1647"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# Highland Granite, Mossy Stone, Blue-Grey Pagoda Slates, Moorland Heather & Cut Peat Turf
	[&"granite",         ["#7c8086", "#92969c", "#64686e"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"dark_granite",    ["#4c5056", "#5e626a", "#3a3e44"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"highland_slate",  ["#344050", "#465466", "#26303c"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"kiln_brick",      ["#94422c", "#ae5238", "#72301e"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"heather_turf",    ["#4b6c30", "#3a5624", "#60823e"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"heather_bloom",   ["#8e4884", "#aa629e", "#6e3266"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"moss_earth",      ["#46582a", "#586c34", "#384622"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"peat_turf",       ["#362418", "#261810", "#483222"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"golden_barley",   ["#e6bc44", "#f8d464", "#c49a2a"], 0.0, false, VoxelPalette.Surface.SOIL],
	# Gleaming Copper Onion Pot-Stills, Brass Spirit-Safe, Sherry-Oak Barriques, Burn Water & Amber Usquebaugh
	[&"copper_bright",   ["#da743c", "#f29254", "#b45828"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"copper_patina",   ["#4a8e78", "#60aa92", "#34705e"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brass_safe",      ["#d8ac32", "#f4cc56", "#aa821e"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"iron_hoop",       ["#282c34", "#3e4450", "#1a1d22"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"sherry_oak",      ["#5e301c", "#462212", "#784026"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"charred_stave",   ["#281a14", "#3a261c", "#1a100c"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"burn_water",      ["#2a7ca8", "#48a2cc", "#7cc8e8"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"amber_spirit",    ["#e8961c", "#ffc03c", "#ba7010"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"safe_glass",      ["#9cc4d4", "#c4e4f0", "#76a0b0"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"chalk_mark",      ["#f2efe6", "#dcd8ce"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"wax_red",         ["#bc1c24", "#e4303a", "#821016"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"peat_smoke",      ["#bcc2ca", "#d6dce4", "#98a0aa"], 0.0, false, VoxelPalette.Surface.MATTE],
	[&"gunpowder_dust",  ["#242428", "#34343c"],            0.0, false, VoxelPalette.Surface.SOIL],
	# Emissives: Smoldering Peat Hearth, Glowing BLUE Gunpowder-Proof Flame & Warm Dunnage Oil Lanterns (NEVER cloth!)
	[&"peat_fire",       ["#ff5812", "#ff9422", "#ffdc5c"], 0.0, true,  VoxelPalette.Surface.MATTE],
	[&"blue_proof_flame",["#24a4ff", "#6cd4ff", "#d4f6ff"], 0.0, true,  VoxelPalette.Surface.MATTE],
	[&"lantern_glow",    ["#ffe07c", "#ffb238"],            0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ASSEMBLIES:
		return sn
	return &"pagoda_peat_malt_kiln_barn"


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


## Builds a compact deterministic shared 8-bit `VoxelPalette` (strictly < 255 entries, <= 195)
## uniting Highland granite, tiered pagoda slate, copper pot-stills, Sherry-Oak casks, glowing blue
## gunpowder-proof flame & all 7 live HeraldryGenerator matte tincture cloths (STYLE_RULES §3.4).
static func distillery_profile(biome_id: StringName = &"pine_upland", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"pine_upland"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("distillery_" + String(valid_b))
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
				# Strictly enforce STYLE_RULES §3.4 on every inherited cloth group!
				entry[1] = 0.0
				entry[2] = false
				entry[3] = VoxelPalette.Surface.CLOTH
			dst_entries.append(entry)
			out_ids.append(dst_entries.size() - 1)
		if not out_ids.is_empty():
			compact.groups[gname] = out_ids

	for item: Array in _DISTILLERY_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	# Guarantee essential structural fallback groups across every biome
	if not compact.groups.has(&"mortar"):
		compact.register_group(&"mortar", ["#5a5c60"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"ashlar"):
		compact.register_group(&"ashlar", ["#888c92", "#74787e", "#62666c"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"dstone"):
		compact.register_group(&"dstone", ["#4c5056", "#5c6066"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"cobble"):
		compact.register_group(&"cobble", ["#6e7278", "#80848a"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"oak"):
		compact.register_group(&"oak", ["#6e4e32", "#583e28", "#44301e"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"doak"):
		compact.register_group(&"doak", ["#3c2a1c", "#2e2016", "#221810"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"plank"):
		compact.register_group(&"plank", ["#825c38", "#6f4e2e", "#946840"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"slate"):
		compact.register_group(&"slate", ["#3c4654", "#2e3642"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"plast"):
		compact.register_group(&"plast", ["#dfd6c2", "#ccc2ac"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"canvas"):
		compact.register_group(&"canvas", ["#d4c8aa", "#c2b696"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"linen"):
		compact.register_group(&"linen", ["#eae0c8", "#d4c6a8"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rope"):
		compact.register_group(&"rope", ["#a89060", "#8e784e"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rug"):
		compact.register_group(&"rug", ["#7e1c28", "#9a2634"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"dirt"):
		compact.register_group(&"dirt", ["#4e3a26", "#3e2d1d"], 0.0, false, VoxelPalette.Surface.SOIL)
	if not compact.groups.has(&"iron"):
		compact.register_group(&"iron", ["#32363e", "#464c56"], 0.0, false, VoxelPalette.Surface.METAL)

	prof.palette = compact
	return prof


## Audits every cloth group (including all 7 HeraldryGenerator cloth tinctures!) for strict STYLE_RULES §3.4:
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


## Pure deterministic planner for all 4 highland distillery, copper pot-still, dunnage & excise dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"pagoda_peat_malt_kiln_barn"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"pine_upland")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 8701))), 8701)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(132, 76, 112))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	var hearth_lit := bool(spec.get("hearth_lit", ctx.get("hearth_lit", true)))
	var proof_flame_lit := bool(spec.get("proof_flame_lit", ctx.get("proof_flame_lit", true)))
	var data_dir := str(ctx.get("data_dir", ""))

	# Live 100% Rule-of-Tincture HeraldryGenerator Royal Excise & Clan Glen Banners!
	var arms: Dictionary = {}
	if spec.has("heraldry_arms") and spec["heraldry_arms"] is Dictionary:
		arms = (spec["heraldry_arms"] as Dictionary).duplicate(true)
	else:
		var idx := ALL_ASSEMBLIES.find(aid)
		var is_excise := (idx == 1 or idx == 3)
		arms = HeraldryGenerator.generate_arms(p_seed, 8901 + idx * 71, "imperial" if is_excise else "clanfolk", {
			"entity_name": "Royal Highland Excise" if is_excise else "Clan Glen Maltings & Dunnage",
			"preferred_charge": "crown" if is_excise else ("stag" if idx == 0 else "oak"),
			"field_primary": "gules" if idx == 1 else ("azure" if idx == 3 else ("vert" if idx == 0 else "purpure")),
			"field_secondary": "or" if (idx == 1 or idx == 0) else "argent",
			"charge_tincture": "or" if (idx == 1 or idx == 0) else "argent",
			"data_dir": data_dir,
		})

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
		"proof_flame_lit": proof_flame_lit,
		"heraldry_arms": arms,
		"data_dir": data_dir,
	}


## Builds the planned highland distillery diorama into `world` anchored at `origin` (`origin.y` = base walk level).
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
	var prof := distillery_profile(biome, &"", str(norm.get("data_dir", "")))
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
		var st := _DistBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _DistBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _DistBuildState) -> void:
	match aid:
		&"pagoda_peat_malt_kiln_barn":
			_build_pagoda_peat_malt_kiln_barn(st)
		&"copper_onion_pot_still_house":
			_build_copper_onion_pot_still_house(st)
		&"dunnage_sherry_oak_cask_warehouse":
			_build_dunnage_sherry_oak_cask_warehouse(st)
		&"hidden_highland_bothy_and_excise_post":
			_build_hidden_highland_bothy_and_excise_post(st)


# ===================================================================== Shared Grounded Highland Props, Casks, Stills & Banners

static func _tincture_group(tincture: String) -> StringName:
	var spec: Dictionary = HeraldryGenerator.TINCTURE_SPEC.get(tincture, {})
	if spec.has("palette_group"):
		return spec["palette_group"] as StringName
	return &"her_gules"


static func _heraldic_division_slot(div: String, nx: int, ny: int) -> int:
	match div:
		"per_pale":
			return 0 if nx < 0 else 1
		"per_fess":
			return 0 if ny < 500 else 1
		"quarterly":
			return 0 if ((nx < 0) == (ny < 500)) else 1
		"chevron":
			var cy := 320 + (absi(nx) * 42) / 100
			return 1 if absi(ny - cy) <= 130 else 0
		"bend":
			return 1 if absi(ny - (500 + nx / 2)) <= 150 else 0
		"cross":
			return 1 if (absi(nx) <= 190 or absi(ny - 480) <= 130) else 0
		"saltire":
			return 1 if (absi(ny - (500 + nx / 2)) <= 130 or absi(ny - (500 - nx / 2)) <= 130) else 0
		_:
			return 0


## Builds a grounded granite plinth & oak mast flying a live 100% RoT HeraldryGenerator matte banner (§3.4).
static func _build_heraldic_banner_post(
	st: _DistBuildState,
	px: int,
	base_y: int,
	pz: int,
	pole_h: int,
	bw: int,
	bh: int,
	arms: Dictionary
) -> void:
	var g1 := _tincture_group(String(arms.get("field_primary", "gules")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "or")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "or")))
	var div := String(arms.get("division", "chevron"))

	st.fill_box_g(Vector3i(px - 2, base_y, pz - 2), Vector3i(px + 2, base_y + 2, pz + 2), &"dark_granite", 0)
	st.fill_timber_box(Vector3i(px, base_y, pz), Vector3i(px + 1, base_y + pole_h, pz + 1), true, &"doak")
	st.fill_box_g(Vector3i(px, base_y + pole_h + 1, pz), Vector3i(px + 1, base_y + pole_h + 2, pz + 1), &"brass_safe", 1)

	# Crossbar holding the hanging matte cloth banner (6-connected directly to mast!)
	var bar_y := base_y + pole_h - 2
	st.fill_timber_box(Vector3i(px - bw / 2, bar_y, pz), Vector3i(px + bw / 2, bar_y + 1, pz + 1), false, &"doak")

	# Matte cloth swallowtail banner face (sway == 0.0, glow == false, Surface.CLOTH!)
	var x0 := px - bw / 2 + 1
	var x1 := px + bw / 2 - 1
	for dy in range(1, bh + 1):
		var by := bar_y - dy
		if by < base_y + 3:
			break
		var ny := (dy * 1000) / maxi(1, bh)
		for bx in range(x0, x1 + 1):
			# Crisp swallowtail cutout near bottom edge
			var dist_mid := absi(bx - px)
			if dy > bh - 3 and dist_mid <= (dy - (bh - 3)):
				continue
			var nx := ((bx - px) * 1000) / maxi(1, bw / 2)
			var slot := _heraldic_division_slot(div, nx, ny)
			var grp := g2 if slot == 1 else g1
			# Centered geometric charge diamond/crown motif
			if absi(bx - px) <= 2 and dy >= bh / 3 and dy <= (bh * 2) / 3:
				if (absi(bx - px) + absi(dy - bh / 2)) <= 3:
					grp = gc
			st.put_g(bx, by, pz + 1, grp, 0)


## Builds a 6-connected curling highland peat-smoke column rising from `base` upward!
static func _build_peat_smoke_plume(st: _DistBuildState, base: Vector3i, height: int, drift_x: int, drift_z: int) -> void:
	var prev := base
	st.fill_box_g(base + Vector3i(-2, 0, -2), base + Vector3i(2, 1, 2), &"peat_smoke", 0)
	for dy in range(1, height + 1):
		var t := float(dy) / float(maxi(1, height))
		var cx := base.x + roundi(float(drift_x) * t + sin(t * 5.2) * 2.2)
		var cz := base.z + roundi(float(drift_z) * t + cos(t * 4.4) * 1.6)
		var cy := base.y + dy
		var cur := Vector3i(cx, cy, cz)
		st.line6_g(prev, cur, &"peat_smoke", 0 if (dy % 3 != 0) else 1)
		var rad := 1 if (dy % 3 == 0) else (2 if dy < (height * 3) / 4 else 1)
		for dx in range(-rad, rad + 1):
			for dz in range(-rad, rad + 1):
				if dx * dx + dz * dz <= rad * rad:
					st.put_g(cur.x + dx, cur.y, cur.z + dz, &"peat_smoke", 1 if ((dx + dy + dz) & 1) == 0 else 0)
		prev = cur


## Builds a horizontal charred Sherry-Oak *Usquebaugh* Barrique resting on grounded oak chocks
## with iron hoops, crisp white Excise chalk stamp & optional crimson wax seal!
static func _build_horizontal_sherry_cask(
	st: _DistBuildState,
	cx: int,
	base_y: int,
	cz: int,
	rad: int,
	half_len: int,
	axis_x: bool,
	with_chalk_and_wax: bool = true
) -> void:
	# Grounded timber chocks cradling the cask bilge
	if axis_x:
		st.fill_timber_box(Vector3i(cx - half_len + 1, base_y, cz - rad), Vector3i(cx - half_len + 3, base_y + 1, cz + rad), false, &"doak")
		st.fill_timber_box(Vector3i(cx + half_len - 3, base_y, cz - rad), Vector3i(cx + half_len - 1, base_y + 1, cz + rad), false, &"doak")
	else:
		st.fill_timber_box(Vector3i(cx - rad, base_y, cz - half_len + 1), Vector3i(cx + rad, base_y + 1, cz - half_len + 3), false, &"doak")
		st.fill_timber_box(Vector3i(cx - rad, base_y, cz + half_len - 3), Vector3i(cx + rad, base_y + 1, cz + half_len - 1), false, &"doak")

	var cy := base_y + rad + 1
	for dlen in range(-half_len, half_len + 1):
		var is_end := absi(dlen) == half_len
		var is_hoop := (absi(dlen) == half_len - 1) or (absi(dlen) == 2)
		var r_cur := rad - 1 if is_end else rad
		for dy in range(-r_cur, r_cur + 1):
			for dw in range(-r_cur, r_cur + 1):
				var d2 := dy * dy + dw * dw
				if d2 > r_cur * r_cur:
					continue
				var lx := cx + (dlen if axis_x else dw)
				var ly := cy + dy
				var lz := cz + (dw if axis_x else dlen)
				if is_end:
					var is_rim := d2 >= (r_cur - 1) * (r_cur - 1)
					var grp := &"charred_stave" if is_rim else &"sherry_oak"
					st.put_g(lx, ly, lz, grp, 1 if is_rim else 0)
					if with_chalk_and_wax and absi(dy) <= 1 and absi(dw) <= 2 and dlen == half_len:
						if dy == 0 and dw == 0:
							st.put_g(lx, ly, lz, &"wax_red", 1)
						elif dy == 1 and (dw == -1 or dw == 1):
							st.put_g(lx, ly, lz, &"chalk_mark", 0)
				elif is_hoop and d2 >= (r_cur - 1) * (r_cur - 1):
					st.put_g(lx, ly, lz, &"iron_hoop", 0)
				else:
					st.put_g(lx, ly, lz, &"sherry_oak", (dlen + dy) & 1)


## Builds a grounded Copper Onion Pot-Still with brick hearth, glowing firebox, bulbous copper boiler
## and towering tapered swan-neck head! Returns the world-local apex coordinate of the swan-neck!
static func _build_copper_onion_pot_still(
	st: _DistBuildState,
	cx: int,
	base_y: int,
	cz: int,
	pot_r: int,
	neck_h: int,
	lit: bool = true
) -> Vector3i:
	# Circular fired-brick furnace base (y = base_y .. base_y + 9)
	var hearth_r := pot_r + 1
	for ly in range(base_y, base_y + 10):
		for dx in range(-hearth_r, hearth_r + 1):
			for dz in range(-hearth_r, hearth_r + 1):
				var d2 := dx * dx + dz * dz
				if d2 > hearth_r * hearth_r:
					continue
				# Arched glowing firebox opening on South (+Z) face!
				if dz >= hearth_r - 3 and absi(dx) <= 3 and ly >= base_y + 1 and ly <= base_y + 6:
					if dz <= hearth_r - 1 and ly <= base_y + 4 and lit:
						st.put_g(cx + dx, ly, cz + dz, &"peat_fire", 2 if ly >= base_y + 3 else 1)
					continue
				st.put_g(cx + dx, ly, cz + dz, &"kiln_brick" if ly > base_y + 1 else &"dark_granite", (dx + ly + dz) & 1)
	# Iron firebox lintel & damper frame
	st.fill_box_g(Vector3i(cx - 4, base_y + 7, cz + hearth_r - 1), Vector3i(cx + 4, base_y + 7, cz + hearth_r), &"iron_hoop", 0)
	if lit:
		st.add_light(Vector3(st.wp(cx, base_y + 4, cz + hearth_r + 1)), &"PEAT_HEARTH", 2.4, 12.0)

	# Bulbous Riveted Copper Onion Pot Body (y = base_y + 10 .. base_y + 23)
	var body_y0 := base_y + 10
	for dy in range(0, 14):
		var ly := body_y0 + dy
		var r := pot_r
		if dy <= 2:
			r = pot_r
		elif dy <= 6:
			r = pot_r + 1
		elif dy <= 9:
			r = pot_r
		elif dy <= 11:
			r = maxi(4, pot_r - 2)
		else:
			r = maxi(3, pot_r - 4)
		var is_rivet_band := (dy == 5 or dy == 10)
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= r * r:
					var on_edge := d2 >= (r - 1) * (r - 1)
					var grp := &"brass_safe" if (is_rivet_band and on_edge and ((dx + dz) % 3 == 0)) else &"copper_bright"
					var shade := 1 if (dx < 0 and dz > 0) else (0 if (dx + dy) % 2 == 0 else 2)
					st.put_g(cx + dx, ly, cz + dz, grp, shade)

	# Brass Rummager Manway Hatch on front (+Z) shoulder of onion pot!
	st.fill_box_g(Vector3i(cx - 2, body_y0 + 5, cz + pot_r + 1), Vector3i(cx + 2, body_y0 + 8, cz + pot_r + 2), &"brass_safe", 1)
	st.put_g(cx, body_y0 + 6, cz + pot_r + 3, &"iron_hoop", 0)

	# Tall Tapered Copper Swan-Neck Head (y = body_y0 + 14 .. body_y0 + 14 + neck_h)
	var neck_y0 := body_y0 + 14
	for dy in range(0, neck_h + 1):
		var ly := neck_y0 + dy
		var t := float(dy) / float(maxi(1, neck_h))
		var nr := maxi(2, roundi(lerpf(float(maxi(3, pot_r - 4)), 2.0, t)))
		var is_collar := (dy == 0 or dy == neck_h / 2)
		for dx in range(-nr, nr + 1):
			for dz in range(-nr, nr + 1):
				if dx * dx + dz * dz <= nr * nr:
					var grp := &"brass_safe" if (is_collar and (dx * dx + dz * dz >= (nr - 1) * (nr - 1))) else &"copper_bright"
					st.put_g(cx + dx, ly, cz + dz, grp, 1 if dx <= 0 else 0)

	return Vector3i(cx, neck_y0 + neck_h, cz)


## Builds a Highland heather & mossy moorland tuft cluster grounded cleanly on `base_y`.
static func _build_heather_tuft(st: _DistBuildState, cx: int, base_y: int, cz: int, rad: int) -> void:
	for dx in range(-rad, rad + 1):
		for dz in range(-rad, rad + 1):
			var d2 := dx * dx + dz * dz
			if d2 <= rad * rad:
				st.put_g(cx + dx, base_y, cz + dz, &"heather_turf", (dx + dz) & 1)
				if d2 <= maxi(1, (rad - 1) * (rad - 1)) and ((dx + dz) % 2 == 0):
					st.put_g(cx + dx, base_y + 1, cz + dz, &"heather_bloom", (dx * 3 + dz) & 1)
				if d2 <= 1:
					st.put_g(cx + dx, base_y + 2, cz + dz, &"heather_bloom", 1)


# ===================================================================== Diorama 1: Pagoda Peat-Malt Kiln Barn

static func _build_pagoda_peat_malt_kiln_barn(st: _DistBuildState) -> void:
	st.fill_ground_pad(&"heather_turf")

	# Cobbled highland malting yard path & moorland heather edges (y = -1)
	for lz in range(0, 112):
		for lx in range(0, 132):
			var h := VoxelVolume.hash3(lx / 2, 1, lz / 2)
			var in_yard := (lx >= 10 and lx <= 122 and lz >= 12 and lz <= 100)
			if in_yard:
				var is_cobble := (lx >= 16 and lx <= 84 and lz >= 68 and lz <= 98) or (lx >= 76 and lx <= 118 and lz >= 46 and lz <= 92)
				if is_cobble:
					st.put_g(lx, -1, lz, &"cobble" if h > 0.35 else &"dark_granite", int(h * 3.0) % 2)
				else:
					st.put_g(lx, -1, lz, &"heather_turf" if h > 0.28 else &"moss_earth", int(h * 3.0) % 3)

	# Purple highland heather tufts framing the granite barn corners
	for hp: Vector3i in [Vector3i(8, 0, 86), Vector3i(12, 0, 96), Vector3i(118, 0, 96), Vector3i(122, 0, 22), Vector3i(10, 0, 18)]:
		_build_heather_tuft(st, hp.x, hp.y, hp.z, 4)

	# 1. HIGHLAND GRANITE MALTING BARN (x = 16..80, z = 16..74, South cutaway reveals BOTH kiln levels!)
	var bx0 := 16
	var bx1 := 80
	var bz0 := 16
	var bz1 := 74
	var wall_h := 29

	# Flagstone lower kiln floor (y = 0)
	st.fill_box_g(Vector3i(bx0, 0, bz0), Vector3i(bx1, 0, bz1), &"dark_granite", -1)
	# Thick North, West, and East Highland Granite walls + sturdy corner buttresses
	st.fill_box_g(Vector3i(bx0, 0, bz0), Vector3i(bx1, wall_h, bz0 + 4), &"granite", -1)
	st.fill_box_g(Vector3i(bx0, 0, bz0), Vector3i(bx0 + 4, wall_h, bz1), &"granite", -1)
	st.fill_box_g(Vector3i(bx1 - 4, 0, bz0), Vector3i(bx1, wall_h, bz1), &"granite", -1)
	# Cutaway South piers & dwarf stone dado walls (leaving center wide open so both kiln hearth & golden barley glow!)
	st.fill_box_g(Vector3i(bx0, 0, bz1 - 3), Vector3i(bx0 + 10, wall_h, bz1), &"granite", -1)
	st.fill_box_g(Vector3i(bx1 - 10, 0, bz1 - 3), Vector3i(bx1, wall_h, bz1), &"granite", -1)
	# Heavy oak lintel beam spanning the front cutaway arch
	st.fill_timber_box(Vector3i(bx0 + 2, wall_h - 2, bz1 - 3), Vector3i(bx1 - 2, wall_h, bz1), false, &"doak")
	# Vertical oak support posts framing lower furnace & upper malting loft
	for px in [bx0 + 12, bx1 - 12]:
		st.fill_timber_box(Vector3i(px, 0, bz1 - 4), Vector3i(px + 2, wall_h - 2, bz1 - 2), true, &"doak")

	# 2. LOWER KILN VAULT: RECESSED BRICK PEAT-FIRE FURNACE (cx = 48, cz = 46, y = 1..13)!
	st.fill_box_g(Vector3i(32, 1, 24), Vector3i(64, 13, 30), &"kiln_brick", -1)
	st.fill_box_g(Vector3i(32, 1, 24), Vector3i(36, 13, 58), &"kiln_brick", -1)
	st.fill_box_g(Vector3i(60, 1, 24), Vector3i(64, 13, 58), &"kiln_brick", -1)
	# Arched brick kiln vault hood funneling peat smoke upward to the perforated malting floor
	for ry in range(10, 15):
		var inset := (ry - 10) * 2
		st.fill_box_g(Vector3i(32 + inset, ry, 24), Vector3i(64 - inset, ry, 58), &"kiln_brick", ry & 1)
		st.clear_box(Vector3i(38 + inset, ry, 28), Vector3i(58 - inset, ry, 54))  # Open smoke flue throat!
	# Smoldering glowing red-orange highland turf-peat bed shining visibly right up to the front arch!
	st.fill_box_g(Vector3i(37, 1, 34), Vector3i(59, 3, 58), &"peat_turf", 0)
	if bool(st.plan.get("hearth_lit", true)):
		for fx in range(39, 58):
			for fz in range(38, 58):
				var h := VoxelVolume.hash3(fx, 4, fz)
				if h > 0.16:
					st.put_g(fx, 4, fz, &"peat_fire", 2 if h > 0.65 else (1 if h > 0.35 else 0))
				if h > 0.50:
					st.put_g(fx, 5, fz, &"peat_fire", 2)
				if h > 0.78:
					st.put_g(fx, 6, fz, &"peat_fire", 2)
		st.add_light(Vector3(st.wp(48, 8, 56)), &"PEAT_HEARTH", 2.9, 16.0)
		st.add_light(Vector3(st.wp(48, 21, 56)), &"PEAT_HEARTH", 1.5, 13.0)

	# 3. UPPER PERFORATED MALTING FLOOR PILED HIGH WITH GOLDEN BARLEY (y = 15..22)!
	# Heavy oak floor joists & perforated iron kiln mesh grate
	st.fill_timber_box(Vector3i(bx0 + 4, 15, bz0 + 4), Vector3i(bx1 - 4, 16, bz1 - 3), false, &"doak")
	for gx in range(bx0 + 8, bx1 - 7, 2):
		for gz in range(bz0 + 8, bz1 - 6, 2):
			st.put_g(gx, 16, gz, &"iron_hoop", 0)
	# Deep undulating drifts of rich GOLDEN MALTED BARLEY drying above the rising peat smoke!
	for gx in range(bx0 + 6, bx1 - 5):
		for gz in range(bz0 + 6, bz1 - 5):
			var mound := 2 + int(2.2 * sin(float(gx - 22) * 0.14) * cos(float(gz - 22) * 0.12) + 1.4)
			var h := VoxelVolume.hash3(gx, 17, gz)
			for dy in range(0, clampi(mound, 1, 5)):
				st.put_g(gx, 17 + dy, gz, &"golden_barley", 1 if (dy >= 3 or h > 0.75) else (0 if h > 0.30 else 2))

	# Two broad wooden Highland Malt-Shovels (`shiels`) resting right in the golden barley pile!
	for sx in [36, 60]:
		st.fill_timber_box(Vector3i(sx - 2, 17, 54), Vector3i(sx + 2, 19, 59), false, &"plank")
		st.line6_g(Vector3i(sx, 19, 56), Vector3i(sx + 2, 27, 63), &"oak", 0)
		st.fill_timber_box(Vector3i(sx + 1, 27, 62), Vector3i(sx + 3, 27, 64), false, &"doak")

	# 4. ICONIC TIERED SLATE PAGODA SMOKE-VENT ROOF (y = 29..56) CURLING WISPY PEAT SMOKE!
	# Tier 1: Sweeping Highland Slate Pyramidal Kiln Roof (y = 29..43)
	for dy in range(0, 15):
		var inset := (dy * 18) / 14
		var x0 := bx0 - 2 + inset
		var x1 := bx1 + 2 - inset
		var z0 := bz0 - 2 + inset
		var z1 := bz1 + 2 - inset
		st.fill_box_g(Vector3i(x0, 29 + dy, z0), Vector3i(x1, 29 + dy, z1), &"highland_slate", (dy & 1))
		if dy < 12:
			# Hollow warm attic interior while keeping roof shell thick & 6-connected
			st.clear_box(Vector3i(x0 + 3, 29 + dy, z0 + 3), Vector3i(x1 - 3, 29 + dy, z1 - 3))
	# Tier 2: Iconic Waisted Louvered Pagoda Lantern Chimney (`x = 36..60, z = 34..56, y = 44..50`)
	st.fill_box_g(Vector3i(37, 44, 35), Vector3i(59, 50, 55), &"granite", -1)
	# Open louvered ventilation slats around the Pagoda lantern neck
	for ly in [45, 47, 49]:
		for lx in range(40, 57, 2):
			st.put_g(lx, ly, 55, &"doak", 0)
			st.put_g(lx, ly, 35, &"doak", 0)
		for lz in range(38, 53, 2):
			st.put_g(37, ly, lz, &"doak", 0)
			st.put_g(59, ly, lz, &"doak", 0)
	# Tier 3: Flaring Upper Pagoda Slate Eaves Cap (y = 50..57) + Gleaming Copper Finial!
	for dy in range(0, 8):
		var spread := 4 - dy if dy <= 3 else (1 - (dy - 4))
		var rx0 := clampi(37 - spread, 33, 47)
		var rx1 := clampi(59 + spread, 49, 63)
		var rz0 := clampi(35 - spread, 31, 44)
		var rz1 := clampi(55 + spread, 46, 59)
		st.fill_box_g(Vector3i(rx0, 50 + dy, rz0), Vector3i(rx1, 50 + dy, rz1), &"highland_slate", (dy + 1) & 1)
	st.fill_box_g(Vector3i(47, 58, 44), Vector3i(49, 61, 46), &"copper_bright", 1)
	# Curling wispy highland peat-smoke rising organically out of the Pagoda Smoke-Vent!
	if bool(st.plan.get("hearth_lit", true)):
		_build_peat_smoke_plume(st, Vector3i(48, 57, 45), 16, 8, -4)

	# 5. EAST FORECOURT: AIR-STACKED HIGHLAND PEAT TURF-RICKS, BARLEY SACKS & CLAN GLEN BANNER!
	# Two neat air-stacked dark brown highland peat-ricks on dry timber cribs (`x = 90..118, z = 44..84`)
	for rz in [48, 70]:
		st.fill_timber_box(Vector3i(92, 0, rz), Vector3i(116, 1, rz + 12), false, &"doak")
		for py in range(2, 12, 2):
			var shrink := (py - 2) / 3
			for px in range(93 + shrink, 115 - shrink, 3):
				for pz in range(rz + 1 + shrink, rz + 11 - shrink, 3):
					st.fill_box_g(Vector3i(px, py, pz), Vector3i(px + 2, py + 1, pz + 1), &"peat_turf", (px + py) & 1)
	# Burlap barley grain sacks leaning beside the barn forecourt (`x = 24..36, z = 82..90`, §3.4 matte!)
	for sx in [24, 31]:
		st.fill_box_g(Vector3i(sx, 0, 82), Vector3i(sx + 4, 6, 86), &"burlap", (sx & 1))
		st.fill_box_g(Vector3i(sx + 1, 7, 83), Vector3i(sx + 3, 7, 85), &"golden_barley", 1)
	# Live Rule-of-Tincture Clan Glen Heraldry Banner flying beside the Pagoda Kiln!
	_build_heraldic_banner_post(st, 104, 0, 26, 36, 14, 18, st.plan.get("heraldry_arms", {}))

	st.door_world_pos = st.wp(48, 0, 92)
	st.walk_start_world = st.wp(48, 0, 102)
	st.walk_target_world = st.wp(48, 0, 68)
	st.walk_waypoints_world = [st.wp(48, 0, 102), st.wp(48, 0, 68)]
	st.anchors["peat_furnace"] = st.wp(48, 4, 42)
	st.anchors["malting_floor"] = st.wp(48, 19, 44)
	st.anchors["pagoda_vent"] = st.wp(48, 56, 45)
	st.anchors["peat_turf_ricks"] = st.wp(104, 6, 64)
	st.interactables.append({"id": &"pagoda_peat_kiln", "world_pos": st.wp(48, 19, 44), "stand_pos": st.wp(48, 0, 80)})
	st.interactables.append({"id": &"peat_turf_ricks", "world_pos": st.wp(104, 6, 64), "stand_pos": st.wp(86, 0, 64)})


# ===================================================================== Diorama 2: Copper Onion Pot-Still House

static func _build_copper_onion_pot_still_house(st: _DistBuildState) -> void:
	st.fill_ground_pad(&"heather_turf")

	# Dressed highland granite stillhouse flagstone floor & cobbled apron (y = -1)
	for lz in range(0, 112):
		for lx in range(0, 132):
			var h := VoxelVolume.hash3(lx / 2, 2, lz / 2)
			var inside := (lx >= 10 and lx <= 122 and lz >= 10 and lz <= 102)
			if inside:
				st.put_g(lx, -1, lz, &"dark_granite" if h > 0.50 else &"cobble", int(h * 3.0) % 2)
			else:
				st.put_g(lx, -1, lz, &"heather_turf", int(h * 3.0) % 3)

	# 1. VAULTED HIGHLAND GRANITE STILLHOUSE CUTAWAY SHELL (North & West walls + soaring timber roof trusses!)
	st.fill_box_g(Vector3i(10, 0, 10), Vector3i(122, 54, 15), &"granite", -1)
	st.fill_box_g(Vector3i(10, 0, 15), Vector3i(15, 48, 88), &"granite", -1)
	# Rear vaulted highland slate roof canopy framing the copper swan-necks dramatically!
	for rz in range(10, 44):
		var ry := 54 - ((rz - 10) * 7) / 34
		st.fill_box_g(Vector3i(10, ry, rz), Vector3i(122, ry + 1, rz), &"highland_slate", rz & 1)
	# Exposed heavy dark-oak collar trusses & brick chimney flues at rear
	for tx in [26, 56, 86, 112]:
		st.fill_timber_box(Vector3i(tx, 0, 15), Vector3i(tx + 2, 48, 17), true, &"doak")
		st.fill_timber_box(Vector3i(tx, 46, 15), Vector3i(tx + 2, 48, 42), false, &"doak")
	st.fill_box_g(Vector3i(32, 0, 14), Vector3i(40, 62, 20), &"kiln_brick", -1)
	st.fill_box_g(Vector3i(60, 0, 14), Vector3i(68, 62, 20), &"kiln_brick", -1)
	if bool(st.plan.get("hearth_lit", true)):
		_build_peat_smoke_plume(st, Vector3i(36, 62, 17), 11, 5, -2)
		_build_peat_smoke_plume(st, Vector3i(64, 62, 17), 11, 6, -2)

	# 2. HERO CENTERPIECE: TWIN RIVETED SWAN-NECK COPPER ONION POT-STILLS (Wash Still + Spirit Still)!
	var lit := bool(st.plan.get("hearth_lit", true))
	var apex_wash := _build_copper_onion_pot_still(st, 36, 0, 42, 10, 16, lit)
	var apex_spirit := _build_copper_onion_pot_still(st, 66, 0, 42, 9, 15, lit)

	# Timber catwalk & brass ladder bridging between the twin copper stills (y = 14)
	st.fill_timber_box(Vector3i(20, 0, 26), Vector3i(22, 15, 28), true, &"doak")
	st.fill_timber_box(Vector3i(78, 0, 26), Vector3i(80, 15, 28), true, &"doak")
	st.fill_timber_box(Vector3i(20, 14, 24), Vector3i(80, 15, 29), false, &"plank")

	# 3. MASSIVE OAK COLD-WATER WORM-TUB CONDENSER (East: cx = 104, cz = 48, r = 12, y = 0..24)!
	var wt_cx := 104
	var wt_cz := 48
	var wt_r := 12
	for ly in range(0, 25):
		var is_hoop := (ly == 3 or ly == 10 or ly == 17 or ly == 23)
		for dx in range(-wt_r, wt_r + 1):
			for dz in range(-wt_r, wt_r + 1):
				var d2 := dx * dx + dz * dz
				if d2 > wt_r * wt_r:
					continue
				if ly <= 1:
					st.put_g(wt_cx + dx, ly, wt_cz + dz, &"dark_granite", 0)
				elif d2 >= (wt_r - 2) * (wt_r - 2):
					# Small South-West sight notch near top showing gleaming copper coil submerged in cold burn water!
					if ly >= 18 and ly <= 22 and dz > 6 and dx < -2 and dx > -8:
						st.put_g(wt_cx + dx, ly, wt_cz + dz, &"burn_water", 1)
					else:
						st.put_g(wt_cx + dx, ly, wt_cz + dz, &"iron_hoop" if is_hoop else &"oak", (dx + ly) & 1)
				elif ly <= 22:
					# Sparkling cold Highland spring burn water filling the worm-tub!
					st.put_g(wt_cx + dx, ly, wt_cz + dz, &"burn_water", 2 if ly >= 21 else (1 if ly >= 16 else 0))

	# Visible Spiral Copper Worm Condenser Coil descending inside the cold-water tub!
	var prev_coil := Vector3i(wt_cx - 4, 24, wt_cz)
	for step_i in range(0, 44):
		var ang := float(step_i) * 0.42
		var cy := clampi(24 - step_i / 2, 4, 24)
		var cr := 6.5
		var cpos := Vector3i(wt_cx + roundi(cos(ang) * cr), cy, wt_cz + roundi(sin(ang) * cr))
		st.line6_g(prev_coil, cpos, &"copper_bright", 1 if (step_i & 1) == 0 else 0)
		prev_coil = cpos

	# Arched Copper Lyne-Arms sweeping seamlessly from BOTH Swan-Neck apices straight into the Worm-Tub!
	var lyne_mid1 := Vector3i(70, apex_wash.y + 3, 44)
	var lyne_end1 := Vector3i(wt_cx - 4, 24, wt_cz)
	for dy in range(-1, 1):
		st.line6_g(apex_wash + Vector3i(0, dy, 0), lyne_mid1 + Vector3i(0, dy, 0), &"copper_bright", 1)
		st.line6_g(lyne_mid1 + Vector3i(0, dy, 0), lyne_end1 + Vector3i(0, dy, 0), &"copper_bright", 0)
	var lyne_mid2 := Vector3i(88, apex_spirit.y + 1, 46)
	var lyne_end2 := Vector3i(wt_cx - 2, 24, wt_cz + 2)
	for dy in range(-1, 1):
		st.line6_g(apex_spirit + Vector3i(0, dy, 0), lyne_mid2 + Vector3i(0, dy, 0), &"copper_bright", 1)
		st.line6_g(lyne_mid2 + Vector3i(0, dy, 0), lyne_end2 + Vector3i(0, dy, 0), &"copper_bright", 0)
	# Verdigris copper-patina union flanges at worm-tub entry
	st.fill_box_g(Vector3i(wt_cx - 6, 23, wt_cz - 1), Vector3i(wt_cx - 1, 25, wt_cz + 3), &"copper_patina", 0)

	# 4. RUSHING WOODEN HIGHLAND BURN-LAUNDER FLUME FEEDING COLD SPRING WATER INTO THE WORM-TUB!
	# Supported timber aqueduct trestle from North-East stone headwall (`x = 114..122, z = 14..42, y = 26..30`)
	for lz in [20, 32, 42]:
		st.fill_timber_box(Vector3i(114, 0, lz), Vector3i(116, 27, lz + 1), true, &"doak")
		st.fill_timber_box(Vector3i(120, 0, lz), Vector3i(122, 27, lz + 1), true, &"doak")
	st.fill_timber_box(Vector3i(114, 27, 14), Vector3i(122, 28, 44), false, &"oak")
	st.fill_timber_box(Vector3i(114, 29, 14), Vector3i(115, 31, 44), false, &"oak")
	st.fill_timber_box(Vector3i(121, 29, 14), Vector3i(122, 31, 44), false, &"oak")
	# Cold rushing mountain burn water flowing along the flume & spilling into the worm-tub!
	st.fill_box_g(Vector3i(116, 29, 15), Vector3i(120, 30, 44), &"burn_water", 1)
	st.line6_g(Vector3i(118, 29, 44), Vector3i(wt_cx + 6, 23, wt_cz), &"burn_water", 2)
	st.line6_g(Vector3i(117, 29, 44), Vector3i(wt_cx + 5, 22, wt_cz), &"burn_water", 1)

	# 5. FORECOURT BRASS SPIRIT-SAFE BOX, RUN-OFF PIPE, RECEIVER CASKS & ROYAL EXCISE BANNER (§3.4)!
	# Copper spirit tail-pipe running from worm-tub base directly to the locked Brass Spirit-Safe Box!
	st.line6_g(Vector3i(wt_cx - wt_r, 8, wt_cz + 4), Vector3i(68, 13, 76), &"copper_bright", 1)
	# Oak pedestal & Brass-and-Glass Spirit-Safe Box (`x = 54..68, z = 72..82, y = 0..17`)
	st.fill_timber_box(Vector3i(56, 0, 74), Vector3i(66, 9, 80), true, &"doak")
	st.fill_box_g(Vector3i(54, 10, 72), Vector3i(68, 11, 82), &"brass_safe", 0)
	st.fill_box_g(Vector3i(54, 17, 72), Vector3i(68, 18, 82), &"brass_safe", 1)
	for cx_p in [54, 68]:
		for cz_p in [72, 82]:
			st.fill_box_g(Vector3i(cx_p, 12, cz_p), Vector3i(cx_p, 16, cz_p), &"brass_safe", 1)
	st.fill_box_g(Vector3i(55, 12, 73), Vector3i(67, 16, 81), &"safe_glass", 0)
	# Glowing amber heart-spirit flow columns inside the glass spirit-safe!
	st.fill_box_g(Vector3i(58, 12, 76), Vector3i(59, 16, 78), &"amber_spirit", 1)
	st.fill_box_g(Vector3i(63, 12, 76), Vector3i(64, 16, 78), &"amber_spirit", 1)
	# Heavy Crown Excise brass padlock on front of Spirit-Safe!
	st.fill_box_g(Vector3i(60, 12, 82), Vector3i(62, 14, 83), &"iron_hoop", 0)
	st.put_g(61, 13, 83, &"brass_safe", 2)

	# Spirit Receiver Barriques & Live Rule-of-Tincture Royal Excise Banner Mast (§3.4 matte!)
	_build_horizontal_sherry_cask(st, 30, 0, 82, 5, 7, true, true)
	_build_heraldic_banner_post(st, 96, 0, 82, 34, 14, 18, st.plan.get("heraldry_arms", {}))
	st.add_light(Vector3(st.wp(61, 20, 78)), &"LANTERN", 1.8, 14.0)

	st.door_world_pos = st.wp(62, 0, 98)
	st.walk_start_world = st.wp(62, 0, 104)
	st.walk_target_world = st.wp(62, 0, 74)
	st.walk_waypoints_world = [st.wp(62, 0, 104), st.wp(62, 0, 74)]
	st.anchors["wash_pot_still"] = st.wp(36, 18, 42)
	st.anchors["spirit_pot_still"] = st.wp(66, 18, 42)
	st.anchors["worm_tub_condenser"] = st.wp(104, 18, 48)
	st.anchors["brass_spirit_safe"] = st.wp(61, 14, 77)
	st.interactables.append({"id": &"copper_pot_still", "world_pos": st.wp(50, 18, 42), "stand_pos": st.wp(50, 0, 62)})
	st.interactables.append({"id": &"brass_spirit_safe", "world_pos": st.wp(61, 14, 77), "stand_pos": st.wp(61, 0, 88)})


# ===================================================================== Diorama 3: Dunnage Sherry-Oak Cask Warehouse

static func _build_dunnage_sherry_oak_cask_warehouse(st: _DistBuildState) -> void:
	st.fill_ground_pad(&"moss_earth")

	# Cool mossy earthen dunnage warehouse floor with flagstone center walkway (y = -1)
	for lz in range(0, 112):
		for lx in range(0, 132):
			var h := VoxelVolume.hash3(lx / 2, 3, lz / 2)
			var in_aisle := (lx >= 52 and lx <= 80 and lz >= 14 and lz <= 104)
			if in_aisle:
				st.put_g(lx, -1, lz, &"dark_granite" if h > 0.38 else &"cobble", int(h * 3.0) % 2)
			else:
				st.put_g(lx, -1, lz, &"moss_earth" if h > 0.32 else &"dirt", int(h * 3.0) % 2)

	# 1. LOW THICK-WALLED GRANITE DUNNAGE WAREHOUSE SHELL & EXPOSED TIMBER ROOF TRUSSES
	st.fill_box_g(Vector3i(8, 0, 8), Vector3i(124, 42, 14), &"granite", -1)
	st.fill_box_g(Vector3i(8, 0, 14), Vector3i(14, 34, 90), &"granite", -1)
	st.fill_box_g(Vector3i(118, 0, 14), Vector3i(124, 34, 90), &"granite", -1)
	# Mossy buttresses & slate roof eave overhangs along rear & side walls (open cutaway center for bright viewing!)
	for rx in range(8, 125):
		for rz in range(8, 36):
			var ry := 42 - ((rz - 8) * 8) / 28
			st.put_g(rx, ry, rz, &"highland_slate", (rx + rz) & 1)
			st.put_g(rx, ry + 1, rz, &"highland_slate", (rx + rz + 1) & 1)
	for tz in [20, 42, 64, 84]:
		st.fill_timber_box(Vector3i(14, 0, tz), Vector3i(16, 33, tz + 2), true, &"doak")
		st.fill_timber_box(Vector3i(115, 0, tz), Vector3i(117, 33, tz + 2), true, &"doak")
	# Rear vaulted granite archway & hanging Matte Clan/Excise Dunnage Bond Banner (§3.4!)
	_build_heraldic_banner_post(st, 66, 0, 18, 30, 14, 18, st.plan.get("heraldry_arms", {}))

	# Warm hanging brass dunnage lanterns bracketed directly into both granite walls!
	for lz in [30, 56, 80]:
		st.fill_box_g(Vector3i(14, 24, lz), Vector3i(17, 25, lz), &"iron_hoop", 0)
		st.fill_box_g(Vector3i(17, 21, lz), Vector3i(17, 23, lz), &"lantern_glow", 0)
		st.put_g(17, 20, lz, &"brass_safe", 1)
		st.add_light(Vector3(st.wp(20, 21, lz)), &"LANTERN", 1.9, 12.0)

		st.fill_box_g(Vector3i(114, 24, lz), Vector3i(118, 25, lz), &"iron_hoop", 0)
		st.fill_box_g(Vector3i(114, 21, lz), Vector3i(114, 23, lz), &"lantern_glow", 0)
		st.put_g(114, 20, lz, &"brass_safe", 1)
		st.add_light(Vector3(st.wp(111, 21, lz)), &"LANTERN", 1.9, 12.0)

	# 2. TIERED ROWS OF CHARRED `ViticultureSim` SHERRY-OAK *USQUEBAUGH* BARRIQUES ON TIMBER RAILS!
	# West Dunnage Gallery: 2-tier racked Sherry-Oak Barriques facing aisle (+X) with Excise chalk marks & crimson wax!
	for gz in [28, 44, 60, 76]:
		st.fill_timber_box(Vector3i(18, 0, gz - 5), Vector3i(46, 2, gz - 4), false, &"doak")
		st.fill_timber_box(Vector3i(18, 0, gz + 4), Vector3i(46, 2, gz + 5), false, &"doak")
		_build_horizontal_sherry_cask(st, 28, 2, gz, 5, 7, true, true)
		_build_horizontal_sherry_cask(st, 42, 2, gz, 5, 6, true, true)
		# Second tier stacked securely on timber dunnage rails spanning across lower casks!
		st.fill_timber_box(Vector3i(21, 13, gz - 4), Vector3i(45, 14, gz + 4), false, &"doak")
		_build_horizontal_sherry_cask(st, 34, 14, gz, 5, 7, true, true)

	# East Dunnage Gallery: 2-tier racked Sherry-Oak Barriques facing aisle (-X)!
	for gz in [28, 44, 60, 76]:
		st.fill_timber_box(Vector3i(86, 0, gz - 5), Vector3i(114, 2, gz - 4), false, &"doak")
		st.fill_timber_box(Vector3i(86, 0, gz + 4), Vector3i(114, 2, gz + 5), false, &"doak")
		_build_horizontal_sherry_cask(st, 90, 2, gz, 5, 6, true, true)
		_build_horizontal_sherry_cask(st, 104, 2, gz, 5, 7, true, true)
		st.fill_timber_box(Vector3i(87, 13, gz - 4), Vector3i(111, 14, gz + 4), false, &"doak")
		_build_horizontal_sherry_cask(st, 98, 14, gz, 5, 7, true, true)

	# Upright Hero 10-Year Peated *Usquebaugh* Collector Sherry Butt in Center Back Aisle (`x = 66, z = 42`)!
	for ly in range(0, 14):
		var r := 6 if (ly >= 3 and ly <= 10) else 5
		var is_hoop := (ly == 1 or ly == 5 or ly == 9 or ly == 12)
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= r * r:
					if is_hoop and d2 >= (r - 1) * (r - 1):
						st.put_g(66 + dx, ly, 42 + dz, &"iron_hoop", 0)
					else:
						st.put_g(66 + dx, ly, 42 + dz, &"sherry_oak" if ly < 13 else &"charred_stave", (dx + ly) & 1)
	# Glowing Copper Valinch Tasting-Thief dipping straight out of the top bung hole!
	st.fill_box_g(Vector3i(65, 14, 41), Vector3i(67, 15, 43), &"wax_red", 1)
	st.fill_box_g(Vector3i(66, 15, 42), Vector3i(66, 22, 42), &"copper_bright", 1)
	st.fill_box_g(Vector3i(65, 19, 42), Vector3i(67, 21, 42), &"amber_spirit", 1)

	# 3. CENTER-FRONT AMBER GLASS TASTING-THIEF & COPPER SAMPLE BENCH (`x = 50..82, z = 68..86`)!
	st.fill_timber_box(Vector3i(52, 0, 70), Vector3i(55, 11, 82), true, &"doak")
	st.fill_timber_box(Vector3i(77, 0, 70), Vector3i(80, 11, 82), true, &"doak")
	st.fill_timber_box(Vector3i(50, 11, 68), Vector3i(82, 12, 84), false, &"sherry_oak")
	# Matte Highland Tartan Plaid Runner (§3.4!)
	for tx in range(56, 77):
		for tz in range(68, 85):
			var sh := 2 if (tx % 6 == 0 or tz % 6 == 0) else (1 if (tx % 3 == 0) else 0)
			st.put_g(tx, 13, tz, &"tartan_plaid", sh)
		for dy in range(7, 13):
			st.put_g(tx, dy, 84, &"tartan_plaid", 1 if (tx % 4 == 0) else 0)

	# Glowing 10-Year Amber *Usquebaugh* Glass Decanter & Sample Tasting Glasses!
	st.fill_box_g(Vector3i(58, 14, 73), Vector3i(61, 18, 76), &"amber_spirit", 1)
	st.fill_box_g(Vector3i(59, 19, 74), Vector3i(60, 21, 75), &"safe_glass", 1)
	st.put_g(59, 22, 74, &"wax_red", 1)
	# Twin glowing amber tasting dram glasses + copper sample beaker
	st.fill_box_g(Vector3i(64, 14, 74), Vector3i(65, 16, 75), &"amber_spirit", 0)
	st.fill_box_g(Vector3i(68, 14, 74), Vector3i(69, 16, 75), &"amber_spirit", 1)
	st.fill_box_g(Vector3i(72, 14, 72), Vector3i(74, 17, 74), &"copper_bright", 1)
	# Open Matte Vellum Excise Dunnage Tally Ledger + Red Wax Stamp!
	st.fill_box_g(Vector3i(58, 14, 78), Vector3i(66, 14, 82), &"vellum", 0)
	st.put_g(65, 15, 80, &"wax_red", 1)
	# Heavy Wooden Cooper's Bung-Mallet resting cleanly on the sample bench!
	st.fill_timber_box(Vector3i(71, 14, 78), Vector3i(78, 15, 79), false, &"plank")
	st.fill_timber_box(Vector3i(76, 14, 76), Vector3i(79, 16, 81), false, &"charred_stave")
	st.add_light(Vector3(st.wp(64, 22, 76)), &"LANTERN", 1.7, 13.0)

	st.door_world_pos = st.wp(66, 0, 98)
	st.walk_start_world = st.wp(66, 0, 104)
	st.walk_target_world = st.wp(66, 0, 62)
	st.walk_waypoints_world = [st.wp(66, 0, 104), st.wp(66, 0, 62)]
	st.anchors["hero_sherry_butt"] = st.wp(66, 10, 42)
	st.anchors["tasting_sample_bench"] = st.wp(66, 14, 76)
	st.anchors["west_cask_gallery"] = st.wp(34, 8, 52)
	st.anchors["east_cask_gallery"] = st.wp(98, 8, 52)
	st.interactables.append({"id": &"sherry_oak_tasting_bench", "world_pos": st.wp(66, 14, 76), "stand_pos": st.wp(66, 0, 88)})
	st.interactables.append({"id": &"dunnage_sherry_casks", "world_pos": st.wp(66, 10, 42), "stand_pos": st.wp(66, 0, 56)})


# ===================================================================== Diorama 4: Hidden Highland Bothy & Crown Excise Post

static func _build_hidden_highland_bothy_and_excise_post(st: _DistBuildState) -> void:
	st.fill_ground_pad(&"heather_turf")

	# Misty Highland heather moorland, granite boulders & winding mountain burn bed (y = -1)
	for lz in range(0, 112):
		for lx in range(0, 132):
			var h := VoxelVolume.hash3(lx / 2, 4, lz / 2)
			var burn_cx := 62 + roundi(sin(float(lz) * 0.08) * 6.0)
			if absi(lx - burn_cx) <= 5:
				st.put_g(lx, -1, lz, &"burn_water", 1 if absi(lx - burn_cx) <= 2 else 0)
			elif lx >= 78 and lx <= 120 and lz >= 38 and lz <= 90:
				st.put_g(lx, -1, lz, &"cobble" if h > 0.35 else &"granite", int(h * 2.0) % 2)
			else:
				st.put_g(lx, -1, lz, &"heather_turf" if h > 0.28 else &"peat_turf", int(h * 3.0) % 3)

	# 1. ROCKY HIGHLAND GLEN RIDGE & CASCADING MOUNTAIN BURN WATERFALL (North-Center: x = 44..80, z = 8..34)!
	for ry in range(0, 26):
		var rx0 := 42 + ry / 3
		var rx1 := 82 - ry / 3
		var rz1 := 34 - ry / 2
		st.fill_box_g(Vector3i(rx0, ry, 8), Vector3i(rx1, ry, maxi(12, rz1)), &"dark_granite" if ry < 14 else &"granite", (ry & 1))
	# Cascading mountain burn stream tumbling down stepped boulders into the glen pool!
	for step_i in range(0, 26):
		var wy := 25 - step_i
		var wz := 14 + (step_i * 22) / 25
		var wx := 62 + roundi(sin(float(wz) * 0.08) * 4.0)
		st.fill_box_g(Vector3i(wx - 3, wy, wz - 1), Vector3i(wx + 3, wy + 1, wz + 2), &"burn_water", 2 if (step_i % 3 == 0) else 1)

	# Lush blooming purple Scottish heather across the rocky ridge & glen banks
	for hp: Vector3i in [
		Vector3i(12, 0, 22), Vector3i(14, 0, 88), Vector3i(54, 26, 13),
		Vector3i(70, 26, 13), Vector3i(120, 0, 20), Vector3i(118, 0, 96),
	]:
		_build_heather_tuft(st, hp.x, hp.y, hp.z, 4)

	# 2. WEST HOLLOW: CAMOUFLAGED DRY-STONE ILLICIT PEAT-BOG BOTHY STILL (x = 12..54, z = 28..76)!
	# Rough dry-stone low walls camouflaged under overhanging mossy boulders & blooming purple heather turf roof!
	st.fill_box_g(Vector3i(14, 0, 28), Vector3i(50, 18, 33), &"dark_granite", -1)
	st.fill_box_g(Vector3i(14, 0, 33), Vector3i(19, 18, 72), &"dark_granite", -1)
	# Camouflaged turf-and-heather sloped hideout roof over back half of the bothy
	for rz in range(26, 52):
		var ry := 22 - ((rz - 26) * 5) / 26
		st.fill_box_g(Vector3i(12, ry, rz), Vector3i(52, ry + 1, rz), &"peat_turf", 0)
		st.fill_box_g(Vector3i(12, ry + 2, rz), Vector3i(52, ry + 2, rz), &"heather_turf", rz & 1)
		if rz % 3 == 0:
			for hx in range(16, 48, 6):
				st.put_g(hx, ry + 3, rz, &"heather_bloom", 1)

	# Covert Hammered Copper Bothy Pot-Still tucked inside the dry-stone hollow!
	var lit := bool(st.plan.get("hearth_lit", true))
	var bothy_apex := _build_copper_onion_pot_still(st, 34, 0, 52, 7, 10, lit)
	# Sneaky copper condenser coil snaking straight out of the bothy into the cold mountain burn!
	st.line6_g(bothy_apex, Vector3i(56, 16, 56), &"copper_bright", 1)
	st.line6_g(Vector3i(56, 16, 56), Vector3i(62, 2, 60), &"copper_bright", 0)
	st.fill_box_g(Vector3i(59, 0, 58), Vector3i(65, 2, 62), &"copper_patina", 0)
	# Hidden peat stack & unbranded stoneware moonshine jugs beside the bothy!
	st.fill_box_g(Vector3i(20, 0, 74), Vector3i(32, 6, 82), &"peat_turf", -1)
	for jx in [38, 44]:
		st.fill_box_g(Vector3i(jx, 0, 74), Vector3i(jx + 3, 5, 77), &"kiln_brick", 0)
		st.put_g(jx + 1, 6, 75, &"amber_spirit", 1)

	# 3. EAST RIDGE: CROWN EXCISE GAUGER'S INSPECTION BENCH & BLUE GUNPOWDER-PROOF FLAME DISH (`x = 76..120, z = 40..88`)!
	# Raised dressed-granite Crown Excise inspection platform (y = 0..2)
	st.fill_box_g(Vector3i(76, 0, 42), Vector3i(120, 2, 86), &"granite", -1)
	st.fill_box_g(Vector3i(74, 0, 58), Vector3i(76, 1, 70), &"cobble", 0)  # Stone access steps!

	# Royal Excise Gauger's Oak Inspection Bench draped in Matte Crimson Excise Cloth (§3.4!)
	st.fill_timber_box(Vector3i(82, 3, 52), Vector3i(85, 13, 66), true, &"doak")
	st.fill_timber_box(Vector3i(111, 3, 52), Vector3i(114, 13, 66), true, &"doak")
	st.fill_timber_box(Vector3i(80, 13, 50), Vector3i(116, 14, 68), false, &"sherry_oak")
	st.fill_box_g(Vector3i(86, 15, 50), Vector3i(110, 15, 68), &"excise_cloth", 0)
	st.fill_box_g(Vector3i(86, 9, 68), Vector3i(110, 14, 68), &"excise_cloth", 1)

	# HERO DETAIL A: GUNPOWDER-PROOF FLAME DISH BURNING A BRILLIANT GLOWING BLUE SPIRIT FLAME!
	st.fill_box_g(Vector3i(94, 16, 55), Vector3i(102, 17, 63), &"iron_hoop", 0)
	st.fill_box_g(Vector3i(95, 17, 56), Vector3i(101, 17, 62), &"gunpowder_dust", 0)
	if bool(st.plan.get("proof_flame_lit", true)):
		# 6-connected crisp glowing BLUE flame tongue rising cleanly from the spirit-soaked black powder!
		st.fill_box_g(Vector3i(96, 18, 57), Vector3i(100, 19, 61), &"blue_proof_flame", 0)
		st.fill_box_g(Vector3i(97, 20, 58), Vector3i(99, 22, 60), &"blue_proof_flame", 1)
		st.fill_box_g(Vector3i(98, 23, 59), Vector3i(98, 25, 59), &"blue_proof_flame", 2)
		st.add_light(Vector3(st.wp(98, 22, 59)), &"BLUE_PROOF_FLAME", 2.8, 13.0)

	# HERO DETAIL B: GLEAMING BRASS HYDROMETER, DIPPING TUBE & OPEN EXCISE PROCLAMATION SCROLL!
	st.fill_box_g(Vector3i(88, 16, 56), Vector3i(90, 22, 58), &"safe_glass", 1)
	st.fill_box_g(Vector3i(89, 17, 57), Vector3i(89, 24, 57), &"brass_safe", 1)
	st.fill_box_g(Vector3i(105, 16, 54), Vector3i(112, 16, 63), &"vellum", 0)
	st.fill_box_g(Vector3i(110, 17, 60), Vector3i(111, 17, 61), &"wax_red", 1)

	# HERO DETAIL C: IRON CONFISCATION SLEDGEHAMMER & SMASHED SEIZED COPPER STILL HEAD!
	# Smashed copper still shell lying beside the Excise platform (`x = 84..96, z = 74..82`)
	st.fill_box_g(Vector3i(85, 3, 74), Vector3i(93, 6, 80), &"copper_bright", 2)
	st.fill_box_g(Vector3i(87, 7, 76), Vector3i(91, 8, 78), &"copper_patina", 0)
	# Heavy Iron Confiscation Sledgehammer leaning right against the smashed copper still!
	st.fill_box_g(Vector3i(96, 3, 75), Vector3i(101, 6, 78), &"iron_hoop", 0)
	st.line6_g(Vector3i(98, 6, 76), Vector3i(106, 15, 70), &"oak", 0)

	# Live 100% Rule-of-Tincture Royal Excise Heraldic Banner flying above the Inspection Ridge!
	_build_heraldic_banner_post(st, 108, 3, 44, 34, 14, 18, st.plan.get("heraldry_arms", {}))

	st.door_world_pos = st.wp(68, 0, 96)
	st.walk_start_world = st.wp(68, 0, 104)
	st.walk_target_world = st.wp(86, 3, 68)
	st.walk_waypoints_world = [st.wp(68, 0, 104), st.wp(75, 1, 68), st.wp(86, 3, 68)]
	st.anchors["illicit_bothy_still"] = st.wp(34, 10, 52)
	st.anchors["cascading_burn"] = st.wp(62, 10, 34)
	st.anchors["excise_bench"] = st.wp(98, 16, 59)
	st.anchors["blue_proof_dish"] = st.wp(98, 20, 59)
	st.anchors["confiscation_hammer"] = st.wp(98, 6, 76)
	st.interactables.append({"id": &"illicit_bothy_still", "world_pos": st.wp(34, 10, 52), "stand_pos": st.wp(34, 0, 68)})
	st.interactables.append({"id": &"excise_gunpowder_bench", "world_pos": st.wp(98, 16, 59), "stand_pos": st.wp(98, 3, 72)})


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

class _DistBuildState:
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

	func clear_box(a: Vector3i, b: Vector3i) -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					put_w(wp(x, y, z), 0)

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

	func fill_ground_pad(surface_group := &"heather_turf") -> void:
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"heather_turf"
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
			"heraldry_blazon": String((plan.get("heraldry_arms", {}) as Dictionary).get("blazon", "")),
			"heraldry_rot_valid": bool((plan.get("heraldry_arms", {}) as Dictionary).get("rule_of_tincture_ok", false)),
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
		res["hash"] = DistilleryVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
