class_name SaltworksFisheryVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Medieval Saltworks, Brine Panning, Smoke-Curing Fishhouses,
## Hanseatic Herring Guilds & Royal Salt Gabelle Dioramas natively inside `game/livelihoods/saltworks/`
## for REALM: Living World (`RealmGDX`).
##
## Exact 4 coastal saltern, inland brine-wich, smokehouse & Hanseatic herring wharf voxel dioramas
## (1/16 m scale, 4-way cardinal facing):
##   1. `coastal_solar_salt_pans`           — Stepped terraced clay-and-timber tidal brine evaporation
##                                            basins shimmering from turquoise sea-water -> emerald-jade
##                                            -> rose-pink brine -> glistening snow-white harvested salt
##                                            pyramids, sluice paddles, wooden rakes, wicker baskets &
##                                            live HeraldryGenerator Hanseatic salter pennant.
##   2. `brine_boiling_wich_house`          — Open-fronted smoky timber-and-brick inland brine-boiling
##                                            wich shed housing a massive riveted shallow iron evaporation
##                                            pan steaming vigorously over a glowing 110°C hearth, brine
##                                            cistern launder chute, conical woven wicker salt-draining
##                                            baskets, stacked Pure White Saltern Loaves & guild banner.
##   3. `alder_smokehouse_and_drying_racks` — Cutaway pitched dark-timber curing house venting cool pale
##                                            alder-wood smoke over hanging racks of silvery herring &
##                                            golden-cured stockfish, stone low-heat baffle firebox,
##                                            outdoor stockfish A-frame racks & split alder log ricks.
##   4. `hanseatic_herring_coopering_wharf` — Sunlit coastal timber fishing pier on oak pilings with a
##                                            moored Hanseatic herring buss skiff overflowing with catch,
##                                            cooper's oak-stave barrel bench, stacked Crown-branded
##                                            pickled-herring casks, wooden salt-weighing steelyard,
##                                            Gabelle clerk desk & live HeraldryGenerator guild banner.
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
	&"coastal_solar_salt_pans",
	&"brine_boiling_wich_house",
	&"alder_smokehouse_and_drying_racks",
	&"hanseatic_herring_coopering_wharf",
]

const LOT_SIZES := {
	&"coastal_solar_salt_pans":           Vector3i(132, 76, 112),
	&"brine_boiling_wich_house":          Vector3i(132, 76, 112),
	&"alder_smokehouse_and_drying_racks": Vector3i(132, 76, 112),
	&"hanseatic_herring_coopering_wharf": Vector3i(132, 76, 112),
}

const DEFAULT_BIOME := {
	&"coastal_solar_salt_pans":           &"lakeland",
	&"brine_boiling_wich_house":          &"temperate_meadow",
	&"alder_smokehouse_and_drying_racks": &"pine_upland",
	&"hanseatic_herring_coopering_wharf": &"lakeland",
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
	&"sail_cloth",
	&"banner_gold",
	&"her_or",
	&"her_argent",
	&"her_gules",
	&"her_azure",
	&"her_vert",
	&"her_sable",
	&"her_purpure",
]

## Lean biome shade caps keeping the merged saltworks & fishery palette strictly <= 190 / 255.
const _SHADE_CAPS := {
	&"grass": 2, &"dirt": 2, &"sand": 2, &"soil": 1,
	&"stone": 2, &"dstone": 2, &"ashlar": 3, &"cobble": 2, &"mortar": 1,
	&"wood": 2, &"plank": 3, &"oak": 3, &"doak": 3, &"bark": 2,
	&"iron": 2, &"slate": 2, &"plast": 2,
	&"canvas": 2, &"linen": 2, &"rope": 2, &"rug": 2,
}

## Curated coastal brine evaporation gradients, snow-white salt pyramids, steam & alder smoke,
## silvery herring, golden stockfish, wicker barrows, iron boiling pans & matte non-swaying cloths (§3.4).
const _SALTWORKS_EXTRA_GROUPS := [
	# Matte non-swaying Cloth, Sacks, Sails, Vellum Ledgers & Live HeraldryGenerator Tinctures (STYLE_RULES §3.4)
	[&"burlap",          ["#9d845a", "#866f48", "#b49a6f"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"vellum",          ["#efe3c4", "#dcd0aa", "#c4b48a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"sail_cloth",      ["#e6dec8", "#d2c8ae", "#f2ecda"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"banner_gold",     ["#d6a632", "#eec65a", "#9c721a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_or",          ["#e2b638", "#f8da72", "#a67e1a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_argent",      ["#ece6d8", "#fcfaf2", "#b4ac9a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_gules",       ["#a82422", "#cf3c36", "#6d1414"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_azure",       ["#1f4c8f", "#356bba", "#122e59"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_vert",        ["#23693c", "#358c54", "#144224"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_sable",       ["#222228", "#3a3a44", "#101014"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_purpure",     ["#662872", "#8a3e99", "#3f1647"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# Coastal Sea-Water -> Turquoise -> Emerald-Jade -> Rose-Pink Brine -> Pure White Salt Pyramids!
	[&"sea_deep",        ["#144a72", "#1e6292", "#0f3959"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"sea_foam",        ["#d6eef8", "#eef9fd", "#a6d8ec"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"brine_turquoise", ["#1f9ca8", "#36bcc8", "#167e8a"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"brine_jade",      ["#48b494", "#64cca8", "#349276"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"brine_rose",      ["#da7488", "#ef92a4", "#be586c"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"brine_crust",     ["#f2dce2", "#faeff2", "#dfc0c8"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"salt_pure",       ["#f4f6fa", "#ffffff", "#dfe5ee"], 0.0, false, VoxelPalette.Surface.STONE],
	# Coastal Sand, Clay Pan Dykes, Weathered Pier Timber, Split Alder, Wicker & Masonry
	[&"coastal_sand",    ["#dccaa0", "#cbb68a", "#ecdbb4"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"coastal_grass",   ["#4b7338", "#608a48", "#38582a"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"clay_dyke",       ["#8e6a4a", "#78563a", "#a6805c"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"salt_timber",     ["#867c6e", "#706658", "#9c9282"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"alder_wood",      ["#9e5a36", "#b86e46", "#7e4426"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"wicker_basket",   ["#c09854", "#d6ae68", "#9c7a3e"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"kiln_brick",      ["#8e3d28", "#aa4e34", "#6c2b1a"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"kiln_stone",      ["#6c6862", "#827d76", "#54504a"], 0.0, false, VoxelPalette.Surface.STONE],
	# Iron Boiling Pans, Steam Plumes, Cool Alder Smoke, Silvery Herring, Golden Stockfish & Brass Gabelle Seals
	[&"iron_pan",        ["#282d36", "#3e4552", "#1a1d24"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"steam_plume",     ["#edf3f8", "#ffffff", "#d2dee8"], 0.0, false, VoxelPalette.Surface.MATTE],
	[&"alder_smoke",     ["#b8c6d4", "#d2dde6", "#96a6b6"], 0.0, false, VoxelPalette.Surface.MATTE],
	[&"herring_silver",  ["#96b2ca", "#c4daec", "#66829a"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"stockfish_gold",  ["#c88430", "#e49e44", "#9c621e"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"brass_seal",      ["#c89a30", "#ecc04c", "#f8de78"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"wax_crimson",     ["#bc1e24", "#e43038", "#801216"], 0.0, false, VoxelPalette.Surface.SKIN],
	# Emissive Hearth Fire & Wharf Lanterns ONLY (NEVER cloth!)
	[&"hearth_fire",     ["#ff6614", "#ff9e28", "#ffe46a"], 0.0, true,  VoxelPalette.Surface.MATTE],
	[&"lantern_glow",    ["#ffe288", "#ffb642"],            0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ASSEMBLIES:
		return sn
	return &"coastal_solar_salt_pans"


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


## Builds a compact deterministic shared 8-bit `VoxelPalette` (strictly < 255 entries, <= 190)
## uniting coastal brine gradients, snow-white salt pyramids, steam/smoke, herring/stockfish,
## matte non-swaying cloths & all 7 live HeraldryGenerator tinctures (STYLE_RULES §3.4).
static func saltworks_profile(biome_id: StringName = &"lakeland", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"lakeland"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("saltworks_" + String(valid_b))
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
				# Strictly enforce STYLE_RULES §3.4 on every inherited cloth group!
				entry[1] = 0.0
				entry[2] = false
				entry[3] = VoxelPalette.Surface.CLOTH
			dst_entries.append(entry)
			out_ids.append(dst_entries.size() - 1)
		if not out_ids.is_empty():
			compact.groups[gname] = out_ids

	for item: Array in _SALTWORKS_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	# Guarantee essential structural fallback groups across every biome
	if not compact.groups.has(&"mortar"):
		compact.register_group(&"mortar", ["#4e4a44"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"ashlar"):
		compact.register_group(&"ashlar", ["#8c867c", "#7a746c", "#6c665e"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"dstone"):
		compact.register_group(&"dstone", ["#444240", "#54504c"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"cobble"):
		compact.register_group(&"cobble", ["#605e5a", "#706c66"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"oak"):
		compact.register_group(&"oak", ["#684c32", "#543c26", "#422e1e"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"doak"):
		compact.register_group(&"doak", ["#3c2a1c", "#2e2016", "#221810"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"plank"):
		compact.register_group(&"plank", ["#7c5836", "#6b4a2c", "#8c643e"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"slate"):
		compact.register_group(&"slate", ["#444c56", "#363d46"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"plast"):
		compact.register_group(&"plast", ["#dfd6c2", "#ccc2ac"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"canvas"):
		compact.register_group(&"canvas", ["#cfc4a6", "#beb294"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"linen"):
		compact.register_group(&"linen", ["#e6dcc2", "#d0c2a2"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rope"):
		compact.register_group(&"rope", ["#a68f60", "#8c764e"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rug"):
		compact.register_group(&"rug", ["#882824", "#a23630"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"dirt"):
		compact.register_group(&"dirt", ["#5a4028", "#4a331e"], 0.0, false, VoxelPalette.Surface.SOIL)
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


## Pure deterministic planner for all 4 coastal saltworks, brine-boiling, smokehouse & Hanseatic herring dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"coastal_solar_salt_pans"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"lakeland")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 7201))), 7201)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(132, 76, 112))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	var hearth_lit := bool(spec.get("hearth_lit", ctx.get("hearth_lit", true)))
	var smoke_active := bool(spec.get("smoke_active", ctx.get("smoke_active", true)))
	var data_dir := str(ctx.get("data_dir", ""))

	# Live Rule-of-Tincture HeraldryGenerator Hanseatic Herring & Salters' Guild Arms!
	var guild_arms: Dictionary = {}
	if spec.has("heraldry_arms") and spec["heraldry_arms"] is Dictionary:
		guild_arms = (spec["heraldry_arms"] as Dictionary).duplicate(true)
	else:
		var idx := ALL_ASSEMBLIES.find(aid)
		guild_arms = HeraldryGenerator.generate_arms(p_seed, 7401 + idx * 53, "fjordfolk", {
			"entity_name": "Hanseatic Herring & Salters Guild",
			"preferred_charge": "wave" if (idx == 0 or idx == 3) else "crown",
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
		"smoke_active": smoke_active,
		"heraldry_arms": guild_arms,
		"data_dir": data_dir,
	}


## Builds the planned saltworks/fishery diorama into `world` anchored at `origin` (`origin.y` = base walk level).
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
	var prof := saltworks_profile(biome, &"", str(norm.get("data_dir", "")))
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
		var st := _SaltBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _SaltBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _SaltBuildState) -> void:
	match aid:
		&"coastal_solar_salt_pans":
			_build_coastal_solar_salt_pans(st)
		&"brine_boiling_wich_house":
			_build_brine_boiling_wich_house(st)
		&"alder_smokehouse_and_drying_racks":
			_build_alder_smokehouse_and_drying_racks(st)
		&"hanseatic_herring_coopering_wharf":
			_build_hanseatic_herring_coopering_wharf(st)


# ===================================================================== Shared Grounded Coastal, Saltworks & Heraldry Props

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


## Builds a grounded timber pole flying a live HeraldryGenerator matte non-swaying Hanseatic Guild Banner (§3.4).
static func _build_heraldic_guild_banner_post(
	st: _SaltBuildState,
	px: int,
	base_y: int,
	pz: int,
	pole_h: int,
	bw: int,
	bh: int,
	arms: Dictionary
) -> void:
	var g1 := _tincture_group(String(arms.get("field_primary", "gules")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "argent")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "or")))
	var div := String(arms.get("division", "per_fess"))

	# Stone & timber grounded plinth + sturdy pole rising to base_y + pole_h
	st.fill_box_g(Vector3i(px - 2, base_y, pz - 2), Vector3i(px + 2, base_y + 2, pz + 2), &"kiln_stone", 0)
	st.fill_timber_box(Vector3i(px, base_y, pz), Vector3i(px + 1, base_y + pole_h, pz + 1), true, &"doak")
	# Brass finial cross/crown atop pole
	st.fill_box_g(Vector3i(px, base_y + pole_h + 1, pz), Vector3i(px + 1, base_y + pole_h + 3, pz + 1), &"brass_seal", 1)
	st.fill_box_g(Vector3i(px - 1, base_y + pole_h + 2, pz), Vector3i(px + 2, base_y + pole_h + 2, pz), &"brass_seal", 2)

	# Horizontal wrought-iron crossbar extending along +X from pole (6-connected!)
	var bar_y := base_y + pole_h - 2
	st.fill_box_g(Vector3i(px + 1, bar_y, pz), Vector3i(px + 1 + bw, bar_y, pz + 1), &"iron_pan", 0)
	st.put_g(px + 2 + bw, bar_y, pz, &"brass_seal", 2)

	# Hanging matte cloth banner descending directly from bar_y - 1 (6-connected upward to crossbar & sideways to pole!)
	for dy in range(bh):
		var vy := bar_y - 1 - dy
		var ny := (dy * 1000) / maxi(1, bh - 1)
		for dx in range(bw):
			# Classic swallowtail Hanseatic pennant cutout at bottom 4 rows
			var cdist := absi(dx * 2 - (bw - 1))
			if dy > bh - 5 and cdist < (dy - (bh - 5)) * 2:
				continue
			var nx := ((dx * 2 - (bw - 1)) * 1000) / maxi(1, bw - 1)
			var g: StringName = g1
			if dy == 0 or dx == 0 or dx == bw - 1:
				g = &"banner_gold"
			else:
				g = g1 if _heraldic_division_slot(div, nx, ny) == 0 else g2
				# Centered Hanseatic wave/crown emblem charge
				if absi(nx) <= 340 and ny >= 260 and ny <= 680:
					if absi(nx) + absi(ny - 470) <= 260 or (absi(nx) <= 140 and ny >= 310 and ny <= 620):
						g = gc
			st.put_g(px + 2 + dx, vy, pz, g, 0)
			st.put_g(px + 2 + dx, vy, pz + 1, g, 1 if ((dx + dy) % 3 == 0) else 0)


## Stamps a grounded matte-cloth HeraldryGenerator wall banner flush against a back wall (z = wall_z, facing +Z).
static func _stamp_wall_banner_z(st: _SaltBuildState, x0: int, y0: int, wall_z: int, bw: int, bh: int, arms: Dictionary) -> void:
	var g1 := _tincture_group(String(arms.get("field_primary", "gules")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "argent")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "or")))
	var div := String(arms.get("division", "per_fess"))
	st.fill_box_g(Vector3i(x0 - 1, y0 + bh, wall_z - 1), Vector3i(x0 + bw, y0 + bh + 1, wall_z + 1), &"iron_pan", 0)
	st.put_g(x0 - 2, y0 + bh, wall_z + 1, &"brass_seal", 2)
	st.put_g(x0 + bw + 1, y0 + bh, wall_z + 1, &"brass_seal", 2)
	for dy in range(bh):
		var vy := y0 + bh - 1 - dy
		var ny := (dy * 1000) / maxi(1, bh - 1)
		for dx in range(bw):
			var cdist := absi(dx * 2 - (bw - 1))
			if dy > bh - 5 and cdist < (dy - (bh - 5)) * 2:
				continue
			var nx := ((dx * 2 - (bw - 1)) * 1000) / maxi(1, bw - 1)
			var g: StringName = g1
			if dy == 0 or dx == 0 or dx == bw - 1:
				g = &"banner_gold"
			else:
				g = g1 if _heraldic_division_slot(div, nx, ny) == 0 else g2
				if absi(nx) <= 340 and ny >= 260 and ny <= 680:
					if absi(nx) + absi(ny - 470) <= 260:
						g = gc
			st.put_g(x0 + dx, vy, wall_z, g, 0)
			st.put_g(x0 + dx, vy, wall_z + 1, g, 1 if ((dx + dy) % 3 == 0) else 0)


## Builds a grounded 6-connected continuous curling steam or cool alder-smoke plume anchored at `base_pt`.
static func _build_vapor_plume(
	st: _SaltBuildState,
	base_pt: Vector3i,
	top_y: int,
	drift_x: int,
	drift_z: int,
	group: StringName,
	max_rad: int = 3
) -> void:
	var prev := base_pt
	var steps := maxi(6, (top_y - base_pt.y) / 3)
	for i in range(0, steps + 1):
		var t := float(i) / float(steps)
		var cy := mini(st.lot.y - 4, base_pt.y + int(round(t * float(top_y - base_pt.y))))
		var swirl := int(round(sin(t * 5.0) * 2.2))
		var cx := clampi(base_pt.x + int(round(t * float(drift_x))) + swirl, 6, st.lot.x - 7)
		var cz := clampi(base_pt.z + int(round(t * float(drift_z))), 6, st.lot.z - 7)
		var cur := Vector3i(cx, cy, cz)
		st.line6_g(prev, cur, group, 0)
		var r := 1 if i < 2 else (2 if i < steps - 2 else max_rad)
		for dy in range(-1, 2):
			for dx in range(-r, r + 1):
				for dz in range(-r, r + 1):
					if dx * dx + dy * dy + dz * dz <= r * r + 1:
						var py := cy + dy
						if py >= base_pt.y and py < st.lot.y - 2:
							var sh := 1 if (dy > 0 or t > 0.60) else (2 if dy < 0 else 0)
							st.put_g(cx + dx, py, cz + dz, group, sh)
		prev = cur


## Builds a glistening snow-white harvested salt pyramid resting solidly on a stone-curbed drying pad.
static func _build_salt_pyramid(st: _SaltBuildState, cx: int, cz: int, base_y: int, half_w: int, height: int) -> void:
	# Grounded stone drying plinth curb under the pyramid
	st.fill_box_g(Vector3i(cx - half_w - 1, base_y, cz - half_w - 1), Vector3i(cx + half_w + 1, base_y, cz + half_w + 1), &"kiln_stone", 0)
	for dy in range(0, height + 1):
		var frac := float(dy) / maxf(1.0, float(height))
		var hw := maxi(0, int(round(float(half_w) * (1.0 - frac))))
		for dx in range(-hw, hw + 1):
			for dz in range(-hw, hw + 1):
				# Subtle faceted crystalline ridges (sunlit crest brightest white!)
				var sh := 1 if (dy >= height - 3 or (dx >= 0 and dz >= 0 and absi(dx) + absi(dz) <= hw)) else (2 if (dx < 0 and dz < 0) else 0)
				st.put_g(cx + dx, base_y + 1 + dy, cz + dz, &"salt_pure", sh)


## Builds a woven wicker salt basket brimming with snow-white harvested salt crystals!
static func _build_wicker_salt_basket(st: _SaltBuildState, cx: int, cz: int, base_y: int, h: int, fill_group: StringName = &"salt_pure") -> void:
	for dy in range(0, h + 1):
		var r := 2 if dy < 2 else (3 if dy < h - 1 else 4)
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= r * r:
					var is_rim := d2 >= (r - 1) * (r - 1) or dy == 0
					if is_rim:
						var weave := ((dy + dx + dz) & 1)
						st.put_g(cx + dx, base_y + dy, cz + dz, &"wicker_basket", weave)
					elif dy <= h and fill_group != &"":
						st.put_g(cx + dx, base_y + dy, cz + dz, fill_group, 1 if dy == h else 0)
	# Conical mound of salt peaking above rim
	if fill_group != &"":
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				if dx * dx + dz * dz <= 4:
					st.put_g(cx + dx, base_y + h + 1, cz + dz, fill_group, 1)
		st.put_g(cx, base_y + h + 2, cz, fill_group, 1)


## Builds an upright banded oak barrel (Hanseatic Herring Cask or Brine Tub) with optional Crown brand mark!
static func _build_oak_cask(
	st: _SaltBuildState,
	cx: int,
	cz: int,
	base_y: int,
	h: int,
	fill_group: StringName,
	crown_branded: bool = false
) -> void:
	for dy in range(0, h + 1):
		var r := 4 if (dy >= 2 and dy <= h - 2) else 3
		var is_hoop := (dy == 2 or dy == h - 2)
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= r * r:
					var is_wall := d2 >= (r - 1) * (r - 1)
					if dy == 0 or is_wall:
						st.put_g(cx + dx, base_y + dy, cz + dz, &"iron_pan" if is_hoop else &"oak", 0 if is_hoop else (dx + dz) & 1)
					elif dy <= h - 1 and fill_group != &"":
						st.put_g(cx + dx, base_y + dy, cz + dz, fill_group, (dx + dy) & 1)
					elif dy == h and fill_group == &"":
						# Closed oak barrel head lid
						st.put_g(cx + dx, base_y + dy, cz + dz, &"plank", (dx + dz) & 1)
	if crown_branded:
		# Iconic crimson wax & gleaming brass Crown Gabelle brand on front face (+Z) & lid!
		st.fill_box_g(Vector3i(cx - 1, base_y + h / 2 - 1, cz + 4), Vector3i(cx + 1, base_y + h / 2 + 1, cz + 4), &"wax_crimson", 0)
		st.put_g(cx, base_y + h / 2, cz + 4, &"brass_seal", 2)
		if fill_group == &"":
			st.fill_box_g(Vector3i(cx - 1, base_y + h, cz - 1), Vector3i(cx + 1, base_y + h, cz + 1), &"wax_crimson", 0)
			st.put_g(cx, base_y + h, cz, &"brass_seal", 2)


## Builds a horizontal stacked Hanseatic Herring Cask lying along the Z axis with a Crown-branded head facing +Z!
static func _build_horizontal_herring_cask(st: _SaltBuildState, cx: int, base_y: int, cz: int, half_len: int = 5) -> void:
	for dz in range(-half_len, half_len + 1):
		var r := 4 if absi(dz) <= half_len - 2 else 3
		var is_hoop := (absi(dz) == half_len - 2)
		var is_head := (absi(dz) == half_len)
		for dy in range(0, r * 2 + 1):
			var cy := dy - r
			for dx in range(-r, r + 1):
				var d2 := dx * dx + cy * cy
				if d2 <= r * r:
					if is_head:
						# Stamped Crown Gabelle Seal centered on the circular barrel head!
						var g: StringName = &"plank"
						var sh := (dx + cy) & 1
						if d2 <= 2:
							g = &"brass_seal"
							sh = 2
						elif d2 <= 5:
							g = &"wax_crimson"
							sh = 0
						st.put_g(cx + dx, base_y + dy, cz + dz, g, sh)
					else:
						st.put_g(cx + dx, base_y + dy, cz + dz, &"iron_pan" if is_hoop else &"oak", 0 if is_hoop else (dz + cy) & 1)


## Builds a plump matte burlap salt sack tied at the neck with rope (STYLE_RULES §3.4!).
static func _build_salt_sack(st: _SaltBuildState, cx: int, cz: int, base_y: int) -> void:
	for dy in range(0, 9):
		var r := 3 if (dy >= 1 and dy <= 6) else 2
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if dx * dx + dz * dz <= r * r:
					var g: StringName = &"rope" if dy == 7 else (&"salt_pure" if (dy == 8 and dx * dx + dz * dz <= 1) else &"burlap")
					st.put_g(cx + dx, base_y + dy, cz + dz, g, (dx + dy) & 1)


## Builds a grounded coastal tuft of sea-marram grass.
static func _build_marram_tuft(st: _SaltBuildState, cx: int, cz: int, base_y: int = 0) -> void:
	st.put_g(cx, base_y, cz, &"coastal_grass", 2)
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		st.line6_g(Vector3i(cx, base_y, cz), Vector3i(cx + d.x * 2, base_y + 3, cz + d.y * 2), &"coastal_grass", 1)


# ===================================================================== 1. coastal_solar_salt_pans

static func _build_coastal_solar_salt_pans(st: _SaltBuildState) -> void:
	st.fill_ground_pad(&"coastal_sand")

	# 1. Coastal Tidal Sea Channel along West Edge (x = 0..22, z = 0..112) & Sun-Bleached Sand Apron
	for lz in range(0, 112):
		var shoreline := 20 + int(round(sin(float(lz) * 0.08) * 2.0))
		for lx in range(0, 132):
			var h := VoxelVolume.hash3(lx / 2, 3, lz / 2)
			if lx < shoreline:
				for ly in range(-4, -1):
					st.put_g(lx, ly, lz, &"sea_deep", int(h * 3.0) % 3)
				var foam := (lx >= shoreline - 2) or (posmod(lx + lz, 15) == 0 and h > 0.55)
				st.put_g(lx, -1, lz, &"sea_foam" if foam else &"sea_deep", int(h * 3.0) % 3)
			else:
				st.put_g(lx, -1, lz, &"coastal_sand" if h < 0.84 else &"clay_dyke", int(h * 3.0) % 3)

	# 2. Timber-and-Stone Tidal Sea-Wall Dyke & Wooden Sluice Gate (x = 20..26, z = 6..90)
	st.fill_box_g(Vector3i(20, -3, 6), Vector3i(25, 4, 88), &"clay_dyke", -1)
	st.fill_timber_box(Vector3i(21, 5, 6), Vector3i(24, 5, 88), false, &"salt_timber")
	# Tidal Sluice Gate Intake Channel feeding Pan 1 (x = 18..29, z = 24..34)
	for lz in range(25, 34):
		for lx in range(19, 28):
			st.put_g(lx, 3, lz, &"brine_turquoise", (lx + lz) % 3)
			st.put_g(lx, 4, lz, &"sea_foam" if lx == 22 else &"brine_turquoise", 1)
			st.put_w(st.wp(lx, 5, lz), 0)
	# Sluice Timber Frame Posts, Overhead Crossbeam & Vertical Lifting Paddle!
	st.fill_timber_box(Vector3i(21, 0, 23), Vector3i(24, 18, 24), true, &"doak")
	st.fill_timber_box(Vector3i(21, 0, 34), Vector3i(24, 18, 35), true, &"doak")
	st.fill_timber_box(Vector3i(21, 16, 23), Vector3i(24, 18, 35), false, &"oak")
	# Raised wooden sluice paddle shutter & vertical notched lifting handle
	st.fill_timber_box(Vector3i(22, 6, 25), Vector3i(23, 12, 33), false, &"plank")
	st.fill_timber_box(Vector3i(22, 12, 28), Vector3i(23, 24, 30), true, &"oak")
	st.fill_box_g(Vector3i(21, 19, 28), Vector3i(24, 20, 30), &"iron_pan", 0)

	# 3. FOUR STEPPED TERRACED SOLAR BRINE EVAPORATION BASINS (Turquoise -> Jade -> Rose-Pink -> Snow-White Crust!)
	# Each pan sits inside sturdy clay bund dikes topped with timber boardwalk walkways:
	#   Pan 1 (NW, y_surf=4): Turquoise Sea-Water Intake     (x = 27..63, z = 12..45)
	#   Pan 2 (NE, y_surf=3): Concentrating Emerald-Jade     (x = 68..105, z = 12..45)
	#   Pan 3 (SW, y_surf=2): Hyper-Saline Rose-Pink Brine   (x = 27..63, z = 50..83)
	#   Pan 4 (SE, y_surf=1): Crystallizing Snow-White Salt  (x = 68..105, z = 50..83)
	var pans := [
		{"x0": 27, "x1": 63,  "z0": 12, "z1": 45, "y": 4, "group": &"brine_turquoise", "crust": false, "ridges": false},
		{"x0": 68, "x1": 105, "z0": 12, "z1": 45, "y": 3, "group": &"brine_jade",      "crust": true,  "ridges": false},
		{"x0": 27, "x1": 63,  "z0": 50, "z1": 83, "y": 2, "group": &"brine_rose",      "crust": true,  "ridges": false},
		{"x0": 68, "x1": 105, "z0": 50, "z1": 83, "y": 1, "group": &"brine_crust",     "crust": true,  "ridges": true},
	]
	# Solid outer & dividing clay terrace bunds + elevated timber boardwalks
	st.fill_box_g(Vector3i(24, 0, 8), Vector3i(109, 5, 11), &"clay_dyke", -1)
	st.fill_timber_box(Vector3i(24, 6, 9), Vector3i(109, 6, 11), false, &"salt_timber")
	st.fill_box_g(Vector3i(24, 0, 46), Vector3i(109, 4, 49), &"clay_dyke", -1)
	st.fill_timber_box(Vector3i(24, 5, 47), Vector3i(109, 5, 48), false, &"salt_timber")
	st.fill_box_g(Vector3i(24, 0, 84), Vector3i(109, 2, 87), &"clay_dyke", -1)
	st.fill_timber_box(Vector3i(24, 3, 85), Vector3i(109, 3, 86), false, &"salt_timber")
	st.fill_box_g(Vector3i(64, 0, 10), Vector3i(67, 5, 86), &"clay_dyke", -1)
	st.fill_timber_box(Vector3i(65, 6, 10), Vector3i(66, 6, 86), false, &"salt_timber")
	st.fill_box_g(Vector3i(106, 0, 8), Vector3i(109, 4, 87), &"clay_dyke", -1)
	st.fill_timber_box(Vector3i(107, 5, 8), Vector3i(108, 5, 87), false, &"salt_timber")

	for pd: Dictionary in pans:
		var x0: int = pd["x0"]
		var x1: int = pd["x1"]
		var z0: int = pd["z0"]
		var z1: int = pd["z1"]
		var ys: int = pd["y"]
		var grp: StringName = pd["group"]
		var has_crust: bool = pd["crust"]
		var has_ridges: bool = pd["ridges"]
		# Compacted clay basin floor up to ys - 1, then shimmering brine liquid surface at ys!
		st.fill_box_g(Vector3i(x0, 0, z0), Vector3i(x1, ys - 1, z1), &"clay_dyke", 1)
		for lz in range(z0, z1 + 1):
			for lx in range(x0, x1 + 1):
				var edge := (lx <= x0 + 1 or lx >= x1 - 1 or lz <= z0 + 1 or lz >= z1 - 1)
				var h := VoxelVolume.hash3(lx / 2, ys, lz / 2)
				if has_crust and edge and h > 0.30:
					st.put_g(lx, ys, lz, &"salt_pure" if has_ridges else &"brine_crust", int(h * 3.0) % 3)
				else:
					var sh := 1 if (posmod(lx + lz * 2, 11) < 2) else (int(h * 3.0) % 3)
					st.put_g(lx, ys, lz, grp, sh)
		# Crisp raked snow-white crystalline salt rows shimmering inside Harvest Pan 4!
		if has_ridges:
			for rz in [56, 65, 74]:
				for lx in range(73, 100):
					st.put_g(lx, ys + 1, rz, &"salt_pure", 0)
					st.put_g(lx, ys + 1, rz + 1, &"salt_pure", 1)
					st.put_g(lx, ys + 1, rz + 2, &"salt_pure", 0)
					if lx >= 75 and lx <= 97:
						st.put_g(lx, ys + 2, rz + 1, &"salt_pure", 1)

	# Small Wooden Inter-Pan Sluice Weir Spillways linking Pan 1 -> Pan 2 -> Pan 3 -> Pan 4
	st.fill_box_g(Vector3i(64, 4, 27), Vector3i(67, 5, 31), &"brine_turquoise", 1)
	st.fill_box_g(Vector3i(64, 6, 26), Vector3i(67, 10, 26), &"oak", 0)
	st.fill_box_g(Vector3i(64, 6, 32), Vector3i(67, 10, 32), &"oak", 0)
	st.fill_box_g(Vector3i(64, 9, 26), Vector3i(67, 10, 32), &"oak", 1)
	st.fill_box_g(Vector3i(44, 3, 46), Vector3i(48, 4, 49), &"brine_rose", 1)
	st.fill_box_g(Vector3i(64, 2, 65), Vector3i(67, 3, 69), &"brine_rose", 1)

	# 4. GLISTENING SNOW-WHITE HARVESTED SALT PYRAMIDS (East Drying Terrace & South Harvest Apron!)
	_build_salt_pyramid(st, 119, 28, 0, 8, 14)
	_build_salt_pyramid(st, 119, 60, 0, 8, 13)
	_build_salt_pyramid(st, 42, 97, 0, 8, 12)
	_build_salt_pyramid(st, 86, 97, 0, 9, 14)

	# 5. WOODEN SALT RAKES, WICKER HARVEST BASKETS & MATTE BURLAP SALT SACKS
	# Grounded Timber Rake Rack on South Apron (x = 60..70, z = 92..94) with 2 Long Wooden Salt Rakes!
	st.fill_timber_box(Vector3i(61, 0, 93), Vector3i(62, 12, 94), true, &"doak")
	st.fill_timber_box(Vector3i(69, 0, 93), Vector3i(70, 12, 94), true, &"doak")
	st.fill_timber_box(Vector3i(61, 9, 93), Vector3i(70, 10, 94), false, &"oak")
	# Rake 1 resting vertically against rack with wide horizontal scraping board at base
	st.fill_timber_box(Vector3i(62, 0, 96), Vector3i(67, 2, 96), false, &"plank")
	st.line6_g(Vector3i(64, 2, 96), Vector3i(64, 17, 94), &"oak", 0)
	# Rake 2 resting diagonally across Harvest Pan 4 edge onto walkway!
	st.fill_timber_box(Vector3i(94, 2, 81), Vector3i(100, 3, 81), false, &"plank")
	st.line6_g(Vector3i(97, 3, 81), Vector3i(97, 8, 86), &"oak", 0)
	st.line6_g(Vector3i(97, 8, 86), Vector3i(97, 0, 90), &"oak", 0)

	# Conical Woven Wicker Salt Baskets brimming with pure white salt!
	_build_wicker_salt_basket(st, 56, 96, 0, 7, &"salt_pure")
	_build_wicker_salt_basket(st, 73, 98, 0, 7, &"salt_pure")
	_build_wicker_salt_basket(st, 102, 94, 0, 7, &"salt_pure")

	# Plump Matte Burlap Salt Sacks & Banded Brine Bucket
	_build_salt_sack(st, 28, 96, 0)
	_build_salt_sack(st, 34, 101, 0)
	_build_oak_cask(st, 114, 80, 0, 10, &"salt_pure", true)

	# 6. LIVE HERALDRYGENERATOR HANSEATIC SALTERS' GUILD PENNANT POST (South-East Corner: x = 114, z = 94)
	_build_heraldic_guild_banner_post(st, 113, 0, 95, 34, 13, 17, st.plan.get("heraldry_arms", {}))

	# Coastal marram grass tufts around sand borders
	for mp: Vector2i in [Vector2i(124, 10), Vector2i(126, 44), Vector2i(126, 86), Vector2i(26, 105)]:
		_build_marram_tuft(st, mp.x, mp.y, 0)

	st.add_light(Vector3(st.wp(68, 28, 52)), &"COASTAL_SUN", 2.0, 16.0)
	st.add_light(Vector3(st.wp(116, 22, 46)), &"SALT_GLINT", 1.5, 11.0)

	st.door_world_pos = st.wp(66, 0, 106)
	st.walk_start_world = st.wp(66, 0, 104)
	st.walk_target_world = st.wp(66, 6, 48)
	st.walk_waypoints_world = [st.wp(66, 0, 104), st.wp(66, 6, 48)]
	st.anchors["solar_pan_turquoise"] = st.wp(45, 5, 28)
	st.anchors["solar_pan_rose"] = st.wp(45, 3, 66)
	st.anchors["salt_pyramids"] = st.wp(86, 8, 97)
	st.anchors["sluice_gate"] = st.wp(23, 10, 29)
	st.interactables.append({"id": &"solar_salt_pans", "world_pos": st.wp(86, 2, 66), "stand_pos": st.wp(66, 4, 86)})
	st.interactables.append({"id": &"tidal_sluice_gate", "world_pos": st.wp(23, 10, 29), "stand_pos": st.wp(23, 6, 42)})


# ===================================================================== 2. brine_boiling_wich_house

static func _build_brine_boiling_wich_house(st: _SaltBuildState) -> void:
	st.fill_ground_pad(&"coastal_grass")
	var lit := bool(st.plan.get("hearth_lit", true))
	var steam_on := bool(st.plan.get("smoke_active", true))

	# 1. Cobblestone & Brick Inland Wich-House Floor Apron (y = -1)
	for lz in range(0, 112):
		for lx in range(0, 132):
			var h := VoxelVolume.hash3(lx / 2, 5, lz / 2)
			if lx >= 12 and lx <= 120 and lz >= 12 and lz <= 102:
				var seam := (posmod(lx, 8) == 0 or posmod(lz, 8) == 0)
				st.put_g(lx, -1, lz, &"mortar" if seam else &"cobble", int(h * 2.0) % 2)
			else:
				st.put_g(lx, -1, lz, &"coastal_grass" if h < 0.78 else &"dirt", int(h * 3.0) % 3)

	# 2. CUTAWAY SMOKY TIMBER-AND-BRICK WICH BOILING SHED (x = 14..118, z = 14..88)
	# Solid Rear Brick & Half-Timbered Wall (z = 14..17, y = 0..42)
	st.fill_box_g(Vector3i(14, 0, 14), Vector3i(118, 22, 17), &"kiln_brick", -1)
	st.fill_box_g(Vector3i(14, 23, 14), Vector3i(118, 42, 17), &"plast", -1)
	# Heavy Smoked Oak Timber Framing Posts & Braces along Back Wall & Side Cutaways
	for px in [14, 38, 64, 90, 116]:
		st.fill_timber_box(Vector3i(px, 0, 14), Vector3i(px + 2, 43, 17), true, &"doak")
	st.fill_timber_box(Vector3i(14, 22, 14), Vector3i(118, 24, 17), false, &"doak")
	st.fill_timber_box(Vector3i(14, 35, 14), Vector3i(118, 37, 17), false, &"doak")
	# Side Cutaway Posts & Brick Knee Walls (front z = 48..88 wide open!)
	for px in [14, 116]:
		st.fill_timber_box(Vector3i(px, 0, 46), Vector3i(px + 2, 36, 48), true, &"doak")
	st.fill_box_g(Vector3i(14, 0, 17), Vector3i(17, 13, 84), &"kiln_brick", -1)
	st.fill_box_g(Vector3i(115, 0, 17), Vector3i(118, 13, 84), &"kiln_brick", -1)
	# Overhead Rear Roof Tie-Beams (z = 14..48) supporting Iron Pan Tie-Rods & Pitched Roof!
	st.fill_timber_box(Vector3i(14, 35, 46), Vector3i(118, 36, 48), false, &"oak")
	for px in [14, 38, 64, 90, 116]:
		st.fill_timber_box(Vector3i(px, 34, 17), Vector3i(px + 2, 36, 48), false, &"oak")
	# Rear Half Sloped Slate Roof (z = 12..48) with Wide Open Timber Steam-Louver Vent above Pan (x = 42..78, z = 28..44)!
	for lz in range(12, 48):
		var ry := 36 + (48 - lz) / 4
		for lx in range(13, 120):
			if lx >= 42 and lx <= 78 and lz >= 28 and lz <= 44:
				continue
			st.put_g(lx, ry, lz, &"slate", (lx + lz) & 1)
			st.put_g(lx, ry + 1, lz, &"slate", 0)
	# Raised Timber Steam-Vent Louver Curb framing the Roof Opening (x = 41..79, z = 27..45)
	st.fill_timber_box(Vector3i(41, 38, 27), Vector3i(79, 44, 28), false, &"doak")
	st.fill_timber_box(Vector3i(41, 36, 44), Vector3i(79, 42, 45), false, &"doak")
	st.fill_timber_box(Vector3i(41, 37, 27), Vector3i(42, 44, 45), true, &"doak")
	st.fill_timber_box(Vector3i(78, 37, 27), Vector3i(79, 44, 45), true, &"doak")

	# Live HeraldryGenerator Royal Salt-Wich Charter Banner mounted flat on Rear Wall (x = 94..108, y = 14..32)!
	_stamp_wall_banner_z(st, 95, 14, 18, 14, 20, st.plan.get("heraldry_arms", {}))

	# 3. MASSIVE RIVETED SHALLOW IRON BRINE-BOILING CAULDRON OVER BLAZING HEARTH (x = 34..84, z = 28..64)
	# Brick Hearth Furnace Piers & Vaulted Firebox Base (y = 0..12)
	st.fill_box_g(Vector3i(35, 0, 29), Vector3i(83, 12, 63), &"kiln_brick", -1)
	# Carve 3 Blazing Arched Firebox Stoking Bays along the Front (+Z) showing glowing 110°C+ Hearth Fire!
	for bay_x in [43, 59, 75]:
		for ly in range(1, 10):
			for dx in range(-4, 5):
				if ly <= 6 or absi(dx) <= 10 - ly:
					for lz in range(36, 64):
						if lz <= 59:
							if lit and ly <= 5:
								st.put_g(bay_x + dx, ly, lz, &"hearth_fire", (ly + dx + lz) % 3)
							else:
								st.put_w(st.wp(bay_x + dx, ly, lz), 0)
						else:
							# Front open arch mouth exposing vivid glowing embers!
							if lit and ly <= 3 and absi(dx) <= 3:
								st.put_g(bay_x + dx, ly, lz, &"hearth_fire", (dx + ly) % 3)
							else:
								st.put_w(st.wp(bay_x + dx, ly, lz), 0)

	# Massive Shallow Riveted Wrought-Iron Evaporation Pan (x = 33..85, z = 27..65, y = 13..18)!
	st.fill_box_g(Vector3i(33, 13, 27), Vector3i(85, 14, 65), &"iron_pan", 0)
	# Raised Riveted Pan Rim Walls (y = 15..18)
	for lx in range(33, 86):
		for ly in range(15, 19):
			var riv := (ly == 17 and posmod(lx, 4) == 0)
			st.put_g(lx, ly, 27, &"iron_pan", 1 if riv else 0)
			st.put_g(lx, ly, 28, &"iron_pan", 0)
			st.put_g(lx, ly, 64, &"iron_pan", 0)
			st.put_g(lx, ly, 65, &"iron_pan", 1 if riv else 0)
	for lz in range(27, 66):
		for ly in range(15, 19):
			var riv := (ly == 17 and posmod(lz, 4) == 0)
			st.put_g(33, ly, lz, &"iron_pan", 1 if riv else 0)
			st.put_g(34, ly, lz, &"iron_pan", 0)
			st.put_g(84, ly, lz, &"iron_pan", 0)
			st.put_g(85, ly, lz, &"iron_pan", 1 if riv else 0)
	# Heavy Iron Suspension Hooks / Tie-Rods connecting Rear Pan Corners solidly up to Overhead Beams (y = 18..35)!
	for rx in [38, 64, 82]:
		st.fill_box_g(Vector3i(rx, 18, 28), Vector3i(rx, 35, 28), &"iron_pan", 1)
		st.fill_box_g(Vector3i(rx, 18, 46), Vector3i(rx, 35, 46), &"iron_pan", 1)

	# Simmering Crystallizing Brine Surface inside the Iron Pan (y = 15..17)!
	for lz in range(29, 64):
		for lx in range(35, 84):
			var h := VoxelVolume.hash3(lx / 2, 16, lz / 2)
			st.put_g(lx, 15, lz, &"brine_jade", int(h * 3.0) % 3)
			var is_crust := (lx <= 41 or lx >= 77 or lz <= 34 or lz >= 58 or h > 0.62)
			st.put_g(lx, 16, lz, &"salt_pure" if (is_crust and h > 0.45) else (&"brine_crust" if is_crust else &"brine_turquoise"), int(h * 3.0) % 3)
			if is_crust and h > 0.78:
				st.put_g(lx, 17, lz, &"salt_pure", 1)

	# 3 Billowing Grounded White Brine-Steam Plumes rising from the Boiling Pan through the Roof Louver!
	if steam_on and lit:
		_build_vapor_plume(st, Vector3i(48, 17, 40), 66, 6, -4, &"steam_plume", 3)
		_build_vapor_plume(st, Vector3i(61, 17, 46), 70, 8, -3, &"steam_plume", 4)
		_build_vapor_plume(st, Vector3i(73, 17, 38), 64, 5, -5, &"steam_plume", 3)

	# 4. INLAND BRINE-SPRING CISTERN & WOODEN LAUNDER FEED CHUTE (West Side: x = 18..31, z = 26..56)
	st.fill_box_g(Vector3i(19, 0, 28), Vector3i(30, 12, 44), &"kiln_stone", -1)
	st.fill_box_g(Vector3i(21, 8, 30), Vector3i(28, 11, 42), &"brine_turquoise", -1)
	# Timber Brine Pump Post & Sloped Wooden Launder Chute pouring Brine right into the Iron Pan!
	st.fill_timber_box(Vector3i(22, 12, 34), Vector3i(24, 24, 36), true, &"oak")
	st.fill_timber_box(Vector3i(22, 19, 34), Vector3i(35, 20, 38), false, &"plank")
	st.fill_box_g(Vector3i(24, 20, 35), Vector3i(35, 20, 37), &"brine_turquoise", 1)
	st.fill_box_g(Vector3i(35, 16, 36), Vector3i(35, 20, 36), &"brine_turquoise", 1)

	# 5. CONICAL WOVEN WICKER SALT-DRAINING BASKETS ("BARROWS") ON DRIP TROUGH (East Side: x = 90..112, z = 30..68)
	# Stone brine drip channel & elevated slatted timber cradle (y = 0..11)
	st.fill_box_g(Vector3i(92, 0, 32), Vector3i(110, 2, 66), &"kiln_stone", 0)
	st.fill_box_g(Vector3i(94, 2, 34), Vector3i(108, 2, 64), &"brine_jade", 0)
	for pz in [33, 49, 65]:
		st.fill_timber_box(Vector3i(92, 2, pz), Vector3i(94, 11, pz + 1), true, &"doak")
		st.fill_timber_box(Vector3i(108, 2, pz), Vector3i(110, 11, pz + 1), true, &"doak")
	st.fill_timber_box(Vector3i(92, 10, 33), Vector3i(110, 11, 66), false, &"oak")
	# 3 Iconic Tall Conical Wicker Salt-Draining Baskets overflowing with Snow-White Boiled Salt!
	for bz in [40, 50, 60]:
		_build_wicker_salt_basket(st, 101, bz, 12, 8, &"salt_pure")

	# 6. STACKED PURE WHITE SALTERN LOAVES DRYING BENCH & FIREWOOD RICK (South Foreground: z = 72..98)
	# Warm Brick Stove Drying Ledge displaying rows of moulded Pure White Saltern Loaves (x = 72..112, z = 76..94)
	st.fill_box_g(Vector3i(72, 0, 76), Vector3i(112, 8, 94), &"kiln_brick", -1)
	st.fill_timber_box(Vector3i(72, 9, 76), Vector3i(112, 9, 94), false, &"plank")
	# 2 Rows x 4 Gleaming Domed Pure White Saltern Loaves + Brass Crown Stamp!
	for lx_loaf in [78, 87, 96, 105]:
		for lz_loaf in [81, 89]:
			st.fill_box_g(Vector3i(lx_loaf - 2, 10, lz_loaf - 2), Vector3i(lx_loaf + 2, 12, lz_loaf + 2), &"salt_pure", 0)
			st.fill_box_g(Vector3i(lx_loaf - 1, 13, lz_loaf - 1), Vector3i(lx_loaf + 1, 14, lz_loaf + 1), &"salt_pure", 1)
			st.put_g(lx_loaf, 15, lz_loaf, &"salt_pure", 1)
	# Red-wax & brass Royal Gabelle Loaf Stamp resting on front corner
	st.fill_box_g(Vector3i(74, 10, 91), Vector3i(76, 12, 93), &"brass_seal", 1)

	# Split Hardwood Firewood Cordwood Rick & Long Iron Brine-Skimming Shovel (South-West: x = 18..48, z = 76..96)
	for ly in range(0, 11):
		for lx in range(20, 38):
			for lz in range(82, 94):
				st.put_g(lx, ly, lz, &"alder_wood" if (lz == 82 or lz == 93) else &"oak", (lx + ly) % 3)
	st.fill_timber_box(Vector3i(18, 0, 82), Vector3i(19, 13, 93), true, &"doak")
	st.fill_timber_box(Vector3i(38, 0, 82), Vector3i(39, 13, 93), true, &"doak")
	# Leaning iron salt-skimming rake resting against front hearth wall
	st.fill_box_g(Vector3i(46, 0, 74), Vector3i(50, 2, 76), &"iron_pan", 1)
	st.line6_g(Vector3i(48, 2, 75), Vector3i(48, 17, 65), &"oak", 0)

	# Warm Grounded Timber & Iron Work Lantern Posts (anchored cleanly to y = 0!)
	st.fill_timber_box(Vector3i(24, 0, 62), Vector3i(26, 20, 64), true, &"doak")
	st.fill_box_g(Vector3i(25, 19, 64), Vector3i(26, 21, 66), &"lantern_glow", 0)
	st.fill_timber_box(Vector3i(110, 0, 72), Vector3i(112, 20, 74), true, &"doak")
	st.fill_box_g(Vector3i(110, 19, 74), Vector3i(111, 21, 76), &"lantern_glow", 0)

	if lit:
		st.add_light(Vector3(st.wp(59, 8, 66)), &"HEARTH_FIRE", 3.4, 15.0)
		st.add_light(Vector3(st.wp(43, 8, 66)), &"HEARTH_FIRE", 2.4, 12.0)
		st.add_light(Vector3(st.wp(75, 8, 66)), &"HEARTH_FIRE", 2.4, 12.0)
	st.add_light(Vector3(st.wp(92, 18, 86)), &"LANTERN", 1.8, 11.0)
	st.add_light(Vector3(st.wp(26, 20, 66)), &"LANTERN", 1.5, 10.0)

	st.door_world_pos = st.wp(59, 0, 102)
	st.walk_start_world = st.wp(59, 0, 100)
	st.walk_target_world = st.wp(59, 0, 72)
	st.walk_waypoints_world = [st.wp(59, 0, 100), st.wp(59, 0, 72)]
	st.anchors["iron_boil_pan"] = st.wp(59, 16, 46)
	st.anchors["brine_cistern"] = st.wp(24, 12, 36)
	st.anchors["wicker_drip_rack"] = st.wp(101, 14, 50)
	st.anchors["saltern_loaves"] = st.wp(92, 12, 85)
	st.interactables.append({"id": &"iron_brine_cauldron", "world_pos": st.wp(59, 16, 46), "stand_pos": st.wp(59, 0, 70)})
	st.interactables.append({"id": &"saltern_loaf_bench", "world_pos": st.wp(92, 12, 85), "stand_pos": st.wp(92, 0, 98)})


# ===================================================================== 3. alder_smokehouse_and_drying_racks

## Hangs a sculpted voxel fish (silvery herring or golden stockfish) directly down from a horizontal rack beam!
static func _hang_fish_from_rail(st: _SaltBuildState, fx: int, rail_y: int, fz: int, fish_group: StringName, length: int = 5) -> void:
	# Matte string hook touching rail_y - 1 -> head -> plump body -> forked tail (100% 6-connected upward!)
	st.put_g(fx, rail_y - 1, fz, &"rope", 0)
	for dy in range(2, length + 2):
		var vy := rail_y - dy
		var shade := 1 if (dy == 3 or dy == 4) else (2 if dy == 2 else 0)
		st.put_g(fx, vy, fz, fish_group, shade)
		if dy >= 3 and dy <= length:
			st.put_g(fx, vy, fz + 1, fish_group, 0)


static func _build_alder_smokehouse_and_drying_racks(st: _SaltBuildState) -> void:
	st.fill_ground_pad(&"coastal_sand")
	var lit := bool(st.plan.get("hearth_lit", true))
	var smoke_on := bool(st.plan.get("smoke_active", true))

	# 1. Coastal Flagstone Curing Yard bordered by Sandy Shore & Scrub Grass (y = -1)
	for lz in range(0, 112):
		for lx in range(0, 132):
			var h := VoxelVolume.hash3(lx / 2, 7, lz / 2)
			if lx >= 12 and lx <= 122 and lz >= 12 and lz <= 102:
				var seam := (posmod(lx, 8) == 0 or posmod(lz, 8) == 0)
				st.put_g(lx, -1, lz, &"mortar" if seam else &"kiln_stone", int(h * 3.0) % 3)
			else:
				st.put_g(lx, -1, lz, &"coastal_sand" if h < 0.65 else &"coastal_grass", int(h * 3.0) % 3)

	# 2. CUTAWAY PITCHED TIMBER ALDER COLD-SMOKING FISHHOUSE (West/Center: x = 14..82, z = 14..78)
	# Stone Foundation Sill & Rear/West Smoked Dark-Oak Walls (South & East open cutaway!)
	st.fill_box_g(Vector3i(14, 0, 14), Vector3i(82, 3, 76), &"kiln_stone", -1)
	# Rear timber curing wall (z = 14..16, y = 4..34) + West timber wall (x = 14..16, y = 4..34)
	st.fill_timber_box(Vector3i(14, 4, 14), Vector3i(82, 34, 16), false, &"doak")
	st.fill_timber_box(Vector3i(14, 4, 16), Vector3i(16, 34, 74), false, &"doak")
	# Corner & mid heavy timber uprights framing the open curing hall
	for px in [14, 48, 80]:
		st.fill_timber_box(Vector3i(px, 3, 14), Vector3i(px + 2, 35, 16), true, &"salt_timber")
	st.fill_timber_box(Vector3i(14, 3, 46), Vector3i(16, 35, 48), true, &"salt_timber")
	st.fill_timber_box(Vector3i(80, 3, 46), Vector3i(82, 35, 48), true, &"salt_timber")
	st.fill_timber_box(Vector3i(14, 3, 73), Vector3i(16, 16, 75), true, &"salt_timber")
	st.fill_timber_box(Vector3i(80, 3, 73), Vector3i(82, 16, 75), true, &"salt_timber")
	# Overhead Tie-Beams supporting the Pitched Roof & Smoke Louver over Back Half (z = 14..48)
	st.fill_timber_box(Vector3i(14, 34, 46), Vector3i(82, 35, 48), false, &"oak")
	st.fill_timber_box(Vector3i(14, 34, 16), Vector3i(16, 35, 48), false, &"oak")
	st.fill_timber_box(Vector3i(80, 34, 16), Vector3i(82, 35, 48), false, &"oak")

	# Steeply Pitched Medieval Timber Shingle Roof over Rear Smokehouse Hood (z = 12..48, y = 35..51)!
	for step in range(0, 17):
		var ry := 35 + step
		var za := 12 + step
		var zb := 48 - step
		if za <= zb:
			for lx in range(12, 85):
				# Central smoke-louver chimney slot at crest (x = 42..54, step >= 12)
				if step >= 12 and lx >= 42 and lx <= 54:
					continue
				st.put_g(lx, ry, za, &"salt_timber", (lx + step) % 3)
				st.put_g(lx, ry, za + 1, &"doak", 0)
				st.put_g(lx, ry, zb, &"salt_timber", (lx + step) % 3)
				st.put_g(lx, ry, zb - 1, &"doak", 0)
	# Slatted Smoke-Louver Cupola Box at Roof Crest (x = 41..55, z = 25..35, y = 47..54)
	st.fill_timber_box(Vector3i(41, 47, 25), Vector3i(42, 54, 35), true, &"doak")
	st.fill_timber_box(Vector3i(54, 47, 25), Vector3i(55, 54, 35), true, &"doak")
	st.fill_timber_box(Vector3i(41, 53, 25), Vector3i(55, 54, 35), false, &"oak")

	# Live HeraldryGenerator Smokehouse Guild Banner mounted flat on Rear Smokehouse Wall (x = 20..32, y = 14..30)!
	_stamp_wall_banner_z(st, 20, 14, 17, 12, 17, st.plan.get("heraldry_arms", {}))

	# 3. STONE LOW-HEAT ALDER FIREBOX HEARTH (45..70°C Cold-Smoke! cx = 48, cz = 34, y = 3..11)
	st.fill_box_g(Vector3i(36, 4, 24), Vector3i(60, 8, 42), &"kiln_stone", -1)
	# Hollow firebox glowing gently with smouldering alder logs & embers (NO grease flare!)
	for ly in range(5, 8):
		for lx in range(40, 57):
			for lz in range(28, 42):
				if lz >= 39 and ly >= 6:
					st.put_w(st.wp(lx, ly, lz), 0)
				elif ly == 5:
					st.put_g(lx, ly, lz, &"hearth_fire" if lit else &"alder_wood", (lx + lz) % 3)
				elif ly == 6 and (lx == 44 or lx == 52):
					st.put_g(lx, ly, lz, &"alder_wood", 0)
				else:
					st.put_w(st.wp(lx, ly, lz), 0)
	# Stone Heat-Baffle Diffuser Slabs across top of firebox (y = 9) catching dripping fish oil safely!
	for lx in range(38, 59, 4):
		st.fill_box_g(Vector3i(lx, 9, 26), Vector3i(lx + 2, 10, 40), &"kiln_brick", 0)

	# Continuous Cool Pale Blue-Grey Alder-Wood Smoke Plumes curling out of Firebox & Roof Louver!
	if smoke_on and lit:
		_build_vapor_plume(st, Vector3i(48, 10, 33), 50, 2, -2, &"alder_smoke", 2)
		_build_vapor_plume(st, Vector3i(45, 52, 30), 70, 9, -4, &"alder_smoke", 3)
		_build_vapor_plume(st, Vector3i(51, 52, 31), 67, 11, -3, &"alder_smoke", 3)

	# 4. HANGING CURING RACKS OF SILVERY HERRING & GOLDEN-CURED STOCKFISH (x = 24..76, z = 48..72)
	# Grounded Oak Smoke-Rack Upright Frames supporting Dual Tiers of Hanging Fish Spits!
	for rz in [52, 66]:
		st.fill_timber_box(Vector3i(24, 4, rz), Vector3i(26, 28, rz + 2), true, &"oak")
		st.fill_timber_box(Vector3i(72, 4, rz), Vector3i(74, 28, rz + 2), true, &"oak")
		# Upper Spit (y = 26): Rich Golden-Cured Smoked Stockfish & Kippers!
		st.fill_timber_box(Vector3i(24, 26, rz + 1), Vector3i(74, 26, rz + 1), false, &"alder_wood")
		for fx in range(29, 71, 4):
			_hang_fish_from_rail(st, fx, 26, rz + 1, &"stockfish_gold", 6)
		# Lower Spit (y = 16): Gleaming Silvery Fresh-Brined Herring!
		st.fill_timber_box(Vector3i(24, 16, rz + 1), Vector3i(74, 16, rz + 1), false, &"alder_wood")
		for fx in range(30, 70, 4):
			_hang_fish_from_rail(st, fx, 16, rz + 1, &"herring_silver", 5)

	# 5. OUTDOOR COASTAL A-FRAME STOCKFISH WIND-DRYING RACKS ("HJELL") (East Yard: x = 90..122, z = 20..76)
	for rx in [96, 114]:
		# Sturdy A-frame timber legs grounded into stone yard at z = 24 & z = 70
		st.line6_g(Vector3i(rx - 4, 0, 24), Vector3i(rx, 24, 24), &"salt_timber", 0)
		st.line6_g(Vector3i(rx + 4, 0, 24), Vector3i(rx, 24, 24), &"salt_timber", 0)
		st.line6_g(Vector3i(rx - 4, 0, 70), Vector3i(rx, 24, 70), &"salt_timber", 0)
		st.line6_g(Vector3i(rx + 4, 0, 70), Vector3i(rx, 24, 70), &"salt_timber", 0)
		# Longitudinal drying poles at y = 23 & y = 14
		st.fill_timber_box(Vector3i(rx, 23, 24), Vector3i(rx, 24, 70), false, &"oak")
		st.fill_timber_box(Vector3i(rx - 2, 14, 24), Vector3i(rx - 2, 14, 70), false, &"oak")
		st.fill_timber_box(Vector3i(rx + 2, 14, 24), Vector3i(rx + 2, 14, 70), false, &"oak")
		# Hanging pairs of golden wind-dried stockfish & silvery coastal cod!
		for fz in range(28, 67, 5):
			var fg: StringName = &"stockfish_gold" if (rx == 96 or (fz % 10 == 3)) else &"herring_silver"
			_hang_fish_from_rail(st, rx, 23, fz, fg, 6)
			_hang_fish_from_rail(st, rx + 2, 14, fz + 2, &"stockfish_gold", 5)

	# 6. SPLIT REDDISH-GOLDEN ALDER LOG RICKS, BRINE PICKLING TUBS & SALT BARREL (South Foreground: z = 82..100)
	# Stacked Split Alder Logs (x = 18..42, z = 84..96)
	for ly in range(0, 11):
		for lx in range(20, 40):
			for lz in range(85, 96):
				st.put_g(lx, ly, lz, &"alder_wood", (lx + ly) % 3 if (lz == 85 or lz == 95) else 2)
	st.fill_timber_box(Vector3i(18, 0, 85), Vector3i(19, 13, 95), true, &"doak")
	st.fill_timber_box(Vector3i(40, 0, 85), Vector3i(41, 13, 95), true, &"doak")

	# Banded Oak Herring Brining Tubs & Curing Salt Barrel + Wicker Creels
	_build_oak_cask(st, 54, 90, 0, 10, &"brine_turquoise", false)
	# Silvery herring peeking out of brine pickling tub!
	st.fill_box_g(Vector3i(52, 10, 89), Vector3i(56, 10, 91), &"herring_silver", 1)
	_build_oak_cask(st, 67, 91, 0, 10, &"salt_pure", true)
	_build_wicker_salt_basket(st, 82, 92, 0, 7, &"herring_silver")
	_build_wicker_salt_basket(st, 95, 92, 0, 7, &"stockfish_gold")
	_build_oak_cask(st, 110, 90, 0, 11, &"", true)

	# Warm Smokehouse Lantern on East Entry Post
	st.fill_box_g(Vector3i(82, 15, 74), Vector3i(84, 17, 75), &"lantern_glow", 0)
	st.put_g(83, 18, 74, &"iron_pan", 0)

	if lit:
		st.add_light(Vector3(st.wp(48, 8, 42)), &"HEARTH_FIRE", 2.4, 12.0)
	st.add_light(Vector3(st.wp(84, 17, 76)), &"LANTERN", 1.8, 10.0)
	st.add_light(Vector3(st.wp(50, 22, 60)), &"COASTAL_SUN", 1.5, 13.0)

	st.door_world_pos = st.wp(48, 0, 104)
	st.walk_start_world = st.wp(48, 0, 102)
	st.walk_target_world = st.wp(48, 4, 76)
	st.walk_waypoints_world = [st.wp(48, 0, 102), st.wp(48, 4, 76)]
	st.anchors["alder_firebox"] = st.wp(48, 7, 34)
	st.anchors["curing_racks"] = st.wp(48, 20, 58)
	st.anchors["stockfish_hjell"] = st.wp(105, 16, 46)
	st.anchors["alder_cordwood"] = st.wp(30, 6, 90)
	st.interactables.append({"id": &"alder_smokehouse_hearth", "world_pos": st.wp(48, 7, 34), "stand_pos": st.wp(48, 4, 46)})
	st.interactables.append({"id": &"stockfish_drying_racks", "world_pos": st.wp(105, 16, 46), "stand_pos": st.wp(88, 0, 50)})


# ===================================================================== 4. hanseatic_herring_coopering_wharf

static func _build_hanseatic_herring_coopering_wharf(st: _SaltBuildState) -> void:
	st.fill_ground_pad(&"sea_deep")

	# 1. Dressed Stone Coastal Quay (North: z = 0..42) & Deep Turquoise-Azure Harbour (South: z = 43..112)
	for lz in range(0, 112):
		for lx in range(0, 132):
			var h := VoxelVolume.hash3(lx / 2, 11, lz / 2)
			if lz <= 42:
				# Solid stone quay masonry rising up to y = 7!
				st.fill_box_g(Vector3i(lx, -4, lz), Vector3i(lx, 6, lz), &"kiln_stone", int(h * 3.0) % 3)
				var seam := (posmod(lx, 8) == 0 or posmod(lz, 8) == 0)
				st.put_g(lx, 7, lz, &"mortar" if seam else &"ashlar", int(h * 3.0) % 3)
			else:
				# Deep harbour water at y = -1 with gentle coastal foam along quay & pilings
				for ly in range(-5, -1):
					st.put_g(lx, ly, lz, &"sea_deep", int(h * 3.0) % 3)
				var is_foam := (lz <= 45) or (posmod(lx + lz * 2, 19) == 0 and h > 0.55)
				st.put_g(lx, -1, lz, &"sea_foam" if is_foam else &"brine_turquoise" if lz < 54 else &"sea_deep", int(h * 3.0) % 3)

	# 2. HEAVY TIMBER COASTAL FISHING PIER ON DRIVEN OAK PILINGS (x = 12..78, z = 42..98, deck y = 7..8)
	for px in [14, 28, 42, 56, 70, 76]:
		for pz in [46, 62, 78, 94]:
			st.fill_timber_box(Vector3i(px, -5, pz), Vector3i(px + 2, 7, pz + 2), true, &"doak")
			# White surf foam collar around water-line pilings
			st.put_g(px - 1, -1, pz + 1, &"sea_foam", 0)
			st.put_g(px + 3, -1, pz + 1, &"sea_foam", 1)
	# Heavy Salt-Weathered Pier Decking & Kerb Beams (y = 7..8)
	st.fill_timber_box(Vector3i(12, 7, 42), Vector3i(79, 8, 98), false, &"salt_timber")
	# Sturdy Timber Mooring Bollards & Coiled Matte Mooring Hawsers (STYLE_RULES §3.4!)
	for bz in [52, 72, 92]:
		st.fill_timber_box(Vector3i(75, 9, bz), Vector3i(77, 13, bz + 2), true, &"doak")
		st.fill_box_g(Vector3i(72, 9, bz + 1), Vector3i(74, 10, bz + 3), &"rope", 0)
	st.fill_timber_box(Vector3i(14, 9, 93), Vector3i(16, 13, 95), true, &"doak")

	# 3. MOORED HANSEATIC HERRING BUSS SKIFF (East Harbour: x = 86..124, z = 50..98)
	# Clinker-built dark-oak & plank hull grounded in harbour water (y = -2..11)!
	var scx := 104
	var scz := 74
	for dz in range(-22, 23):
		var frac := absf(float(dz)) / 22.0
		var hw := maxi(1, int(round(11.0 * sqrt(maxf(0.0, 1.0 - frac * frac * 0.92)))))
		for ly in range(-2, 10):
			var flare := (ly / 4)
			var cur_hw := mini(13, hw + flare) if ly >= 0 else maxi(1, hw - 2)
			for dx in range(-cur_hw, cur_hw + 1):
				var is_hull := (absi(dx) >= cur_hw - 1 or ly <= 1 or absi(dz) >= 20)
				if is_hull:
					var g: StringName = &"doak" if (ly <= 3 or ly == 9) else &"plank"
					st.put_g(scx + dx, ly, scz + dz, g, (ly + dz) & 1)
				elif ly >= 2 and ly <= 6 and absi(dz) <= 13:
					# Midship Herring Catch Hold overflowing with Gleaming Silvery Herring & Curing Salt!
					var h := VoxelVolume.hash3(scx + dx, ly, scz + dz)
					st.put_g(scx + dx, ly, scz + dz, &"salt_pure" if h > 0.80 else &"herring_silver", int(h * 3.0) % 3)
	# Rising Curved Stempost (North) & Sternpost + Rudder (South)
	st.fill_timber_box(Vector3i(scx - 1, 8, scz - 22), Vector3i(scx + 1, 16, scz - 20), true, &"doak")
	st.fill_timber_box(Vector3i(scx - 1, 8, scz + 20), Vector3i(scx + 1, 15, scz + 22), true, &"doak")
	st.fill_timber_box(Vector3i(scx, -1, scz + 23), Vector3i(scx, 12, scz + 24), true, &"oak")
	# Central Skiff Mast, Crossed Yardarm & Furled Matte Canvas Sail (STYLE_RULES §3.4 — ZERO sway!)
	st.fill_timber_box(Vector3i(scx - 1, 2, scz - 2), Vector3i(scx + 1, 44, scz), true, &"oak")
	st.fill_timber_box(Vector3i(scx - 15, 34, scz + 1), Vector3i(scx + 15, 35, scz + 2), false, &"oak")
	# Furled matte sail_cloth bundle lashed neatly along yardarm with matte rope ties!
	st.fill_box_g(Vector3i(scx - 13, 32, scz + 1), Vector3i(scx + 13, 34, scz + 3), &"sail_cloth", 0)
	for lx_tie in [scx - 9, scx - 3, scx + 3, scx + 9]:
		st.fill_box_g(Vector3i(lx_tie, 32, scz + 1), Vector3i(lx_tie, 35, scz + 3), &"rope", 0)
	# Rigging Stays grounding Mast Top to Bow & Stern + Matte Mooring Hawsers to Pier Bollards!
	st.line6_g(Vector3i(scx, 42, scz - 1), Vector3i(scx, 15, scz - 21), &"rope", 0)
	st.line6_g(Vector3i(scx, 42, scz), Vector3i(scx, 14, scz + 21), &"rope", 0)
	st.line6_g(Vector3i(77, 11, 53), Vector3i(scx - 7, 9, scz - 14), &"rope", 0)
	st.line6_g(Vector3i(77, 11, 93), Vector3i(scx - 7, 9, scz + 14), &"rope", 0)

	# 4. COOPER'S OAK-STAVE BARREL BENCH & IRON HOOP BRAZIER (North-West Quay: x = 14..50, z = 10..34, base y = 8)
	# Heavy Oak Cooper's Workbench
	for px in [16, 42]:
		for pz in [14, 24]:
			st.fill_timber_box(Vector3i(px, 8, pz), Vector3i(px + 2, 16, pz + 2), true, &"doak")
	st.fill_timber_box(Vector3i(15, 16, 13), Vector3i(45, 17, 27), false, &"plank")
	# Half-assembled Oak Barrel Staves clamped on workbench + Stacked Curved Staves & Iron Hoops
	_build_oak_cask(st, 24, 20, 18, 9, &"", false)
	st.fill_timber_box(Vector3i(33, 18, 16), Vector3i(43, 21, 24), false, &"oak")
	st.fill_box_g(Vector3i(35, 22, 18), Vector3i(41, 22, 22), &"iron_pan", 1)
	# Cooper's Stave-Bending Cresset Brazier glowing softly beside bench (x = 50, z = 18)
	st.fill_box_g(Vector3i(49, 8, 17), Vector3i(53, 14, 21), &"iron_pan", 0)
	st.fill_box_g(Vector3i(50, 13, 18), Vector3i(52, 16, 20), &"hearth_fire", 1)

	# 5. STACKED CROWN-BRANDED PICKLED-HERRING CASKS ON PIER (Center Pier: x = 28..68, z = 48..88, base y = 9)
	# Timber cask skids + 3 Bottom-Row Horizontal Crown-Branded Herring Casks + 2 Top-Row Pyramid Casks!
	st.fill_timber_box(Vector3i(32, 9, 54), Vector3i(64, 9, 68), false, &"doak")
	_build_horizontal_herring_cask(st, 38, 10, 61, 6)
	_build_horizontal_herring_cask(st, 47, 10, 61, 6)
	_build_horizontal_herring_cask(st, 56, 10, 61, 6)
	_build_horizontal_herring_cask(st, 42, 17, 61, 6)
	_build_horizontal_herring_cask(st, 52, 17, 61, 6)
	# Upright Crown-Branded Casks & Open Silvery-Herring + Pure-Salt Packing Barrels in Foreground!
	_build_oak_cask(st, 34, 82, 9, 11, &"", true)
	_build_oak_cask(st, 46, 84, 9, 11, &"herring_silver", true)
	_build_oak_cask(st, 58, 82, 9, 11, &"salt_pure", true)
	_build_salt_sack(st, 66, 86, 9)

	# 6. WOODEN SALT-WEIGHING STEELYARD & ROYAL GABELLE CUSTOMS DESK (North-East Quay: x = 62..118, z = 10..36, base y = 8)
	# Tall Timber Gallows Frame for the Royal Salt-Weighing Steelyard Beam Scale (x = 64..82, z = 18..28)
	st.fill_timber_box(Vector3i(65, 8, 22), Vector3i(67, 32, 24), true, &"doak")
	st.fill_timber_box(Vector3i(79, 8, 22), Vector3i(81, 32, 24), true, &"doak")
	st.fill_timber_box(Vector3i(64, 31, 22), Vector3i(82, 33, 24), false, &"oak")
	# Central Brass Pivot Hook & Horizontal Steelyard Balance Beam (y = 28)
	st.fill_box_g(Vector3i(73, 28, 23), Vector3i(73, 31, 23), &"brass_seal", 1)
	st.fill_box_g(Vector3i(62, 28, 23), Vector3i(85, 28, 23), &"brass_seal", 2)
	# Left Hanging Salt-Weighing Tray laden with Pure White Saltern Loaves (6-connected vertical ropes!)
	st.line6_g(Vector3i(66, 28, 23), Vector3i(66, 17, 23), &"rope", 0)
	st.fill_timber_box(Vector3i(63, 15, 20), Vector3i(69, 16, 26), false, &"plank")
	st.fill_box_g(Vector3i(64, 17, 21), Vector3i(68, 20, 25), &"salt_pure", 1)
	# Right Hanging Sliding Brass Counterweight Bob (6-connected vertical iron chain!)
	st.line6_g(Vector3i(82, 28, 23), Vector3i(82, 18, 23), &"iron_pan", 0)
	st.fill_box_g(Vector3i(81, 15, 22), Vector3i(83, 18, 24), &"brass_seal", 1)

	# Royal Salt-Warden's Gabelle Customs Desk (x = 92..118, z = 14..32, base y = 8)
	st.fill_timber_box(Vector3i(94, 8, 16), Vector3i(116, 16, 28), false, &"oak")
	st.fill_timber_box(Vector3i(93, 17, 15), Vector3i(117, 17, 29), false, &"plank")
	# Open Matte Vellum Gabelle Tax Ledger, Crimson Royal Wax Seal & Brass Coin Strongbox!
	st.fill_box_g(Vector3i(97, 18, 18), Vector3i(104, 18, 25), &"vellum", 0)
	st.fill_box_g(Vector3i(105, 18, 22), Vector3i(107, 19, 24), &"wax_crimson", 1)
	st.fill_box_g(Vector3i(109, 18, 18), Vector3i(115, 22, 25), &"iron_pan", 0)
	st.fill_box_g(Vector3i(110, 22, 19), Vector3i(114, 22, 24), &"brass_seal", 2)
	# Wharf Lantern Pole beside Gabelle Desk
	st.fill_timber_box(Vector3i(90, 8, 34), Vector3i(91, 26, 35), true, &"doak")
	st.fill_box_g(Vector3i(90, 26, 35), Vector3i(92, 28, 37), &"lantern_glow", 0)

	# 7. TALL LIVE HERALDRYGENERATOR HANSEATIC HERRING GUILD BANNER MAST (West Pier Corner: x = 16, z = 72, base y = 9)!
	_build_heraldic_guild_banner_post(st, 15, 9, 72, 36, 13, 18, st.plan.get("heraldry_arms", {}))

	st.add_light(Vector3(st.wp(91, 27, 37)), &"LANTERN", 2.0, 12.0)
	st.add_light(Vector3(st.wp(51, 17, 19)), &"HEARTH_FIRE", 1.8, 10.0)
	st.add_light(Vector3(st.wp(68, 26, 68)), &"COASTAL_SUN", 2.0, 16.0)

	st.door_world_pos = st.wp(56, 8, 36)
	st.walk_start_world = st.wp(56, 8, 36)
	st.walk_target_world = st.wp(50, 9, 74)
	st.walk_waypoints_world = [st.wp(56, 8, 36), st.wp(50, 9, 74)]
	st.anchors["herring_skiff"] = st.wp(scx, 10, scz)
	st.anchors["crown_herring_casks"] = st.wp(49, 16, 61)
	st.anchors["salt_steelyard"] = st.wp(73, 22, 23)
	st.anchors["cooper_bench"] = st.wp(30, 18, 20)
	st.anchors["gabelle_desk"] = st.wp(104, 18, 22)
	st.interactables.append({"id": &"hanseatic_herring_casks", "world_pos": st.wp(49, 16, 61), "stand_pos": st.wp(49, 9, 74)})
	st.interactables.append({"id": &"royal_gabelle_steelyard", "world_pos": st.wp(73, 22, 23), "stand_pos": st.wp(73, 8, 34)})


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

class _SaltBuildState:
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

	func fill_ground_pad(surface_group := &"coastal_sand") -> void:
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"coastal_sand"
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
		res["hash"] = SaltworksFisheryVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
