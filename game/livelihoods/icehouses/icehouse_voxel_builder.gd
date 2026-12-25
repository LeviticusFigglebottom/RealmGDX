class_name IcehouseVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Medieval Royal Ice-Houses, Winter River-Ice Harvesting,
## Sawdust Cold-Chain Preservation & Summer Court Sorbetto Dioramas natively inside
## `game/livelihoods/icehouses/` for REALM: Living World (`RealmGDX`).
##
## Exact 4 winter-meets-summer medieval ice-house & cold-chain voxel dioramas
## (1/16 m scale, 4-way cardinal facing):
##   1. `frozen_river_ice_sawing_camp`            — Crisp snow-blanketed winter riverbank beside a
##                                                  translucent blue-white frozen river checkered by
##                                                  sawn dark open-water channels, timber hauling ramp,
##                                                  sled stacked with gleaming crystal ice blocks, long
##                                                  toothed ice saws & iron tongs, glowing amber twilight
##                                                  lantern-poles, frost-dusted pines & Warden banner.
##   2. `domed_brick_ice_house_cutaway`           — Dramatic cutaway of a lush summer grass-and-earth-mounded
##                                                  subterranean Domed Red-Brick Ice-House revealing a
##                                                  golden oak-sawdust insulated pit packed floor-to-vault
##                                                  with glistening pale-turquoise ice blocks, stone
##                                                  meltwater sump drain & duckboard grate, heavy double-door
##                                                  oak airlock tunnel & matte Royal Ice-Warden Banner.
##   3. `sawdust_cold_chain_fish_and_meat_cellar` — Cutaway vaulted limestone market cold-cellar lined with
##                                                  oak cold-crates packed in layered golden sawdust &
##                                                  blue ice chunks holding fresh silvery salmon & crimson
##                                                  banquet venison haunches, hanging wrought-iron balance
##                                                  scale, insulated ice-chest market wagon & purity bench.
##   4. `summer_court_sorbetto_and_iced_wine_loggia` — Sun-drenched white marble royal summer garden pavilion
##                                                  draped in a matte crimson-and-gold canopy (§3.4),
##                                                  centered on a gleaming pewter salt-ice freezing churn,
##                                                  crystal bowls heaped with Saffron-Gold & Rose-Pink
##                                                  Sorbetto, gilded silver Grand-Cru wine coolers in crushed
##                                                  ice, blooming crimson rose urns & Dynasty banners.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/interactable/light transforms
##   - Compact shared 8-bit `VoxelPalette` strictly < 255 entries (`<= 195`)
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, roughness >= 0.85,
##     metallic == 0.0 per STYLE_RULES §3.4 — including all 7 live HeraldryGenerator tincture cloths
##     and the Royal Summer Loggia crimson-and-gold canopy!)
##   - 100% deterministic via `RealmRng`, `HeraldryGenerator` & `VoxelVolume.hash3` (ZERO raw RNG,
##     ZERO player singletons, ZERO raw keys).

const ALL_ASSEMBLIES: Array[StringName] = [
	&"frozen_river_ice_sawing_camp",
	&"domed_brick_ice_house_cutaway",
	&"sawdust_cold_chain_fish_and_meat_cellar",
	&"summer_court_sorbetto_and_iced_wine_loggia",
]

const LOT_SIZES := {
	&"frozen_river_ice_sawing_camp":               Vector3i(132, 76, 112),
	&"domed_brick_ice_house_cutaway":              Vector3i(132, 76, 112),
	&"sawdust_cold_chain_fish_and_meat_cellar":    Vector3i(132, 76, 112),
	&"summer_court_sorbetto_and_iced_wine_loggia": Vector3i(132, 76, 112),
}

const DEFAULT_BIOME := {
	&"frozen_river_ice_sawing_camp":               &"pine_upland",
	&"domed_brick_ice_house_cutaway":              &"temperate_meadow",
	&"sawdust_cold_chain_fish_and_meat_cellar":    &"temperate_meadow",
	&"summer_court_sorbetto_and_iced_wine_loggia": &"temperate_meadow",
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
	&"vellum",
	&"canopy_crimson",
	&"canopy_gold",
	&"banner_gold",
	&"her_or",
	&"her_argent",
	&"her_gules",
	&"her_azure",
	&"her_vert",
	&"her_sable",
	&"her_purpure",
]

## Lean biome shade caps keeping the merged ice-house palette strictly <= 195 / 255.
const _SHADE_CAPS := {
	&"grass": 2, &"dirt": 2, &"sand": 2, &"soil": 1,
	&"stone": 2, &"dstone": 2, &"ashlar": 3, &"cobble": 2, &"mortar": 1,
	&"wood": 2, &"plank": 3, &"oak": 3, &"doak": 3, &"bark": 2,
	&"iron": 2, &"slate": 2, &"plast": 2,
	&"canvas": 2, &"linen": 2, &"rope": 2, &"rug": 2,
}

## Curated winter river ice, snow, earth-mounded brick dome, golden oak sawdust, silvery salmon,
## venison, white marble, saffron & rose-pink sorbetto, silver wine-coolers & matte cloths (§3.4).
const _ICEHOUSE_EXTRA_GROUPS := [
	# Matte non-swaying Cloth, Canopies, Vellum Patents & Live HeraldryGenerator Tinctures (STYLE_RULES §3.4)
	[&"vellum",          ["#efe4c6", "#dcd0aa", "#c2b38c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"canopy_crimson",  ["#9c1e24", "#bd2d34", "#6e1218"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"canopy_gold",     ["#d2a434", "#ebc258", "#9a721a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"banner_gold",     ["#d6a632", "#eec65a", "#9c721a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_or",          ["#e2b638", "#f8da72", "#a67e1a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_argent",      ["#ece6d8", "#fcfaf2", "#b4ac9a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_gules",       ["#a82422", "#cf3c36", "#6d1414"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_azure",       ["#1f4c8f", "#356bba", "#122e59"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_vert",        ["#23693c", "#358c54", "#144224"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_sable",       ["#222228", "#3a3a44", "#101014"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_purpure",     ["#662872", "#8a3e99", "#3f1647"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# Translucent Winter River Ice, Pale Turquoise Vault Blocks, Snow & Deep Dark Winter Water
	[&"ice_crystal",     ["#7ccce8", "#b4e6f8", "#4ca8cc"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"ice_turquoise",   ["#38acc8", "#68cee2", "#2484a0"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"ice_frost",       ["#d4eef8", "#ecf8fe", "#a6d2e4"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"snow_crisp",      ["#edf4f8", "#ffffff", "#ccdbe6"], 0.0, false, VoxelPalette.Surface.MATTE],
	[&"river_dark",      ["#102840", "#1a3c5c", "#0a1c2e"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"pine_winter",     ["#18362a", "#244c3a", "#10241c"], 0.0, false, VoxelPalette.Surface.LEAF],
	# Earth-Mounded Red-Brick Dome, Golden Oak Sawdust, Summer Grass & Cellar Stone
	[&"vault_brick",     ["#9c422c", "#b8543a", "#782e1e"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"earth_mound",     ["#4c3624", "#5e442e", "#3a281a"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"summer_grass",    ["#487e30", "#5e983e", "#366222"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"sawdust_gold",    ["#d4a652", "#e8be6c", "#b48638"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"cellar_stone",    ["#6e6b64", "#848078", "#56534c"], 0.0, false, VoxelPalette.Surface.STONE],
	# Cold-Chain Salmon, Banquet Venison, White & Rose Marble, Sorbetto, Pewter, Silver & Wine
	[&"salmon_silver",   ["#98b4cc", "#c6dcf0", "#68849e"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"salmon_rose",     ["#e27e66", "#f49c84", "#be5e48"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"venison_red",     ["#7e2420", "#a2342e", "#581614"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"marble_white",    ["#ece8e0", "#fbf9f5", "#d2ccc0"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"marble_rose",     ["#dcbcb4", "#ebd2ca", "#bfa098"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"sorbetto_saffron",["#f2b824", "#ffd658", "#d29412"], 0.0, false, VoxelPalette.Surface.MATTE],
	[&"sorbetto_rose",   ["#e66a88", "#f894ac", "#c44a68"], 0.0, false, VoxelPalette.Surface.MATTE],
	[&"pewter_silver",   ["#8c96a2", "#b4beca", "#646d78"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"silver_gilded",   ["#d8dde4", "#f4f7fb", "#a8b2be"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brass_gold",      ["#cc9c2e", "#f0c44e", "#9a7018"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"iron_steel",      ["#2e343e", "#464e5c", "#1c2028"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"wine_bottle",     ["#184a2c", "#26683e", "#0e301c"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"rose_bloom",      ["#c82236", "#ec4458", "#8e1422"], 0.0, false, VoxelPalette.Surface.LEAF],
	[&"wax_crimson",     ["#bc1e24", "#e43038", "#801216"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"salt_pure",       ["#f4f6fa", "#ffffff", "#dce4ee"], 0.0, false, VoxelPalette.Surface.STONE],
	# Emissive Twilight Lanterns & Cellar Sconces ONLY (NEVER cloth!)
	[&"lantern_glow",    ["#ffe288", "#ffb642", "#fff4ba"], 0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ASSEMBLIES:
		return sn
	return &"frozen_river_ice_sawing_camp"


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
## uniting translucent winter ice, golden sawdust, red vault brick, white marble, vibrant sorbetto,
## matte non-swaying canopies & all 7 live HeraldryGenerator tinctures (STYLE_RULES §3.4).
static func icehouse_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("icehouse_" + String(valid_b))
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

	for item: Array in _ICEHOUSE_EXTRA_GROUPS:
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
		compact.register_group(&"cobble", ["#64605c", "#74706a"], 0.0, false, VoxelPalette.Surface.STONE)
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
		compact.register_group(&"linen", ["#ece4d2", "#d8ccb2"], 0.0, false, VoxelPalette.Surface.CLOTH)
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


## Audits every cloth group (including all 7 HeraldryGenerator tinctures & summer loggia canopy!)
## for strict STYLE_RULES §3.4 compliance and compact palette strictly < 255.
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


## Pure deterministic planner for all 4 winter ice-harvesting, brick ice-house, cold-cellar & summer sorbetto dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"frozen_river_ice_sawing_camp"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 8901))), 8901)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(132, 76, 112))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var lanterns_lit := bool(spec.get("lanterns_lit", ctx.get("lanterns_lit", true)))
	var data_dir := str(ctx.get("data_dir", ""))

	# Live 100% Rule-of-Tincture HeraldryGenerator Royal Ice-House Warden Arms!
	var warden_arms: Dictionary = {}
	if spec.has("heraldry_arms") and spec["heraldry_arms"] is Dictionary:
		warden_arms = (spec["heraldry_arms"] as Dictionary).duplicate(true)
	else:
		var idx := ALL_ASSEMBLIES.find(aid)
		warden_arms = HeraldryGenerator.generate_arms(p_seed, 8911 + idx * 67, "hearthfolk" if idx != 3 else "imperial", {
			"entity_name": "Royal Ice-House Warden Charter",
			"preferred_charge": "wave" if idx == 0 else ("tower" if idx == 1 else "crown"),
			"data_dir": data_dir,
		})
	var rot_check := HeraldryGenerator.validate_arms(warden_arms)

	return {
		"version": 1,
		"assembly_id": aid,
		"biome": biome,
		"seed": p_seed,
		"facing": facing,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"lanterns_lit": lanterns_lit,
		"heraldry_arms": warden_arms,
		"heraldry_rot_ok": bool(rot_check.get("rule_of_tincture_ok", false)),
		"data_dir": data_dir,
	}


## Builds the planned ice-house diorama into `world` anchored at `origin` (`origin.y` = base walk level).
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
	var prof := icehouse_profile(biome, &"", str(norm.get("data_dir", "")))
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
		var st := _IceBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _IceBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _IceBuildState) -> void:
	match aid:
		&"frozen_river_ice_sawing_camp":
			_build_frozen_river_ice_sawing_camp(st)
		&"domed_brick_ice_house_cutaway":
			_build_domed_brick_ice_house_cutaway(st)
		&"sawdust_cold_chain_fish_and_meat_cellar":
			_build_sawdust_cold_chain_fish_and_meat_cellar(st)
		&"summer_court_sorbetto_and_iced_wine_loggia":
			_build_summer_court_sorbetto_and_iced_wine_loggia(st)


# ===================================================================== Shared Grounded Heraldry, Ice, Sawdust & Architecture Props

static func _tincture_group(tincture: String) -> StringName:
	var spec: Dictionary = HeraldryGenerator.TINCTURE_SPEC.get(tincture, {})
	if spec.has("palette_group"):
		return spec["palette_group"] as StringName
	return &"her_azure"


static func _heraldic_division_slot(div: String, nx: int, ny: int) -> int:
	match div:
		"per_pale":
			return 0 if nx < 0 else 1
		"per_fess":
			return 0 if ny < 500 else 1
		"quarterly":
			return 0 if ((nx < 0) == (ny < 500)) else 1
		"chevron":
			@warning_ignore("integer_division")
			var cy := 320 + (absi(nx) * 42) / 100
			return 1 if absi(ny - cy) <= 130 else 0
		"bend":
			@warning_ignore("integer_division")
			return 1 if absi(ny - (500 + nx / 2)) <= 150 else 0
		"cross":
			return 1 if (absi(nx) <= 190 or absi(ny - 480) <= 130) else 0
		"saltire":
			@warning_ignore("integer_division")
			return 1 if (absi(ny - (500 + nx / 2)) <= 130 or absi(ny - (500 - nx / 2)) <= 130) else 0
		_:
			return 0


## Builds a grounded timber pole flying a live HeraldryGenerator matte non-swaying Royal Ice-Warden Banner (§3.4).
static func _build_heraldic_banner_post(
	st: _IceBuildState,
	px: int,
	base_y: int,
	pz: int,
	pole_h: int,
	bw: int,
	bh: int,
	arms: Dictionary,
	root_y: int = -1
) -> void:
	var g1 := _tincture_group(String(arms.get("field_primary", "azure")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "argent")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "or")))
	var div := String(arms.get("division", "per_fess"))
	var ry := base_y if root_y < 0 else root_y

	st.fill_box_g(Vector3i(px - 2, ry, pz - 2), Vector3i(px + 2, base_y + 2, pz + 2), &"cellar_stone", 0)
	st.fill_timber_box(Vector3i(px, ry, pz), Vector3i(px + 1, base_y + pole_h, pz + 1), true, &"doak")
	# Gilded brass finial
	st.fill_box_g(Vector3i(px, base_y + pole_h + 1, pz), Vector3i(px + 1, base_y + pole_h + 3, pz + 1), &"brass_gold", 1)
	st.fill_box_g(Vector3i(px - 1, base_y + pole_h + 2, pz), Vector3i(px + 2, base_y + pole_h + 2, pz), &"brass_gold", 1)

	# Wrought-iron horizontal crossbar (6-connected!)
	var bar_y := base_y + pole_h - 2
	st.fill_box_g(Vector3i(px + 1, bar_y, pz), Vector3i(px + 1 + bw, bar_y, pz + 1), &"iron_steel", 0)
	st.put_g(px + 2 + bw, bar_y, pz, &"brass_gold", 1)

	# Hanging matte cloth banner descending directly from bar_y - 1 (6-connected upward!)
	for dy in range(bh):
		var vy := bar_y - 1 - dy
		@warning_ignore("integer_division")
		var ny := (dy * 1000) / maxi(1, bh - 1)
		for dx in range(bw):
			var cdist := absi(dx * 2 - (bw - 1))
			if dy > bh - 5 and cdist < (dy - (bh - 5)) * 2:
				continue
			@warning_ignore("integer_division")
			var nx := ((dx * 2 - (bw - 1)) * 1000) / maxi(1, bw - 1)
			var g: StringName = g1
			if dy == 0 or dx == 0 or dx == bw - 1:
				g = &"banner_gold"
			else:
				g = g1 if _heraldic_division_slot(div, nx, ny) == 0 else g2
				if absi(nx) <= 340 and ny >= 260 and ny <= 680:
					if absi(nx) + absi(ny - 470) <= 260 or (absi(nx) <= 140 and ny >= 310 and ny <= 620):
						g = gc
			st.put_g(px + 2 + dx, vy, pz, g, 0)
			st.put_g(px + 2 + dx, vy, pz + 1, g, 1 if ((dx + dy) % 3 == 0) else 0)


## Stamps a matte-cloth HeraldryGenerator wall banner flush against a back wall (z = wall_z, facing +Z).
static func _stamp_wall_banner_z(st: _IceBuildState, x0: int, y0: int, wall_z: int, bw: int, bh: int, arms: Dictionary) -> void:
	var g1 := _tincture_group(String(arms.get("field_primary", "azure")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "argent")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "or")))
	var div := String(arms.get("division", "per_fess"))
	st.fill_box_g(Vector3i(x0 - 1, y0 + bh, wall_z - 1), Vector3i(x0 + bw, y0 + bh + 1, wall_z + 1), &"iron_steel", 0)
	st.put_g(x0 - 2, y0 + bh, wall_z + 1, &"brass_gold", 1)
	st.put_g(x0 + bw + 1, y0 + bh, wall_z + 1, &"brass_gold", 1)
	for dy in range(bh):
		var vy := y0 + bh - 1 - dy
		@warning_ignore("integer_division")
		var ny := (dy * 1000) / maxi(1, bh - 1)
		for dx in range(bw):
			var cdist := absi(dx * 2 - (bw - 1))
			if dy > bh - 5 and cdist < (dy - (bh - 5)) * 2:
				continue
			@warning_ignore("integer_division")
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


## Builds a gleaming faceted translucent crystal ice block with frosted edges and pale-turquoise heart!
static func _build_ice_block(st: _IceBuildState, x0: int, y0: int, z0: int, w: int, h: int, d: int, turquoise_heart: bool = false) -> void:
	for ly in range(h):
		for lz in range(d):
			for lx in range(w):
				var on_top := (ly == h - 1)
				var on_edge := (lx == 0 or lx == w - 1 or lz == 0 or lz == d - 1)
				var g: StringName = &"ice_turquoise" if turquoise_heart else &"ice_crystal"
				var sh := 0
				if on_top and on_edge:
					g = &"ice_frost"
					sh = 1
				elif on_top:
					g = &"ice_crystal"
					sh = 1
				elif on_edge:
					g = &"ice_turquoise" if not turquoise_heart else &"ice_crystal"
					sh = 2 if (ly == 0) else 0
				else:
					sh = 0 if ((lx + ly + lz) & 1) == 0 else 1
				st.put_g(x0 + lx, y0 + ly, z0 + lz, g, sh)


## Builds a grounded frost-dusted winter spruce pine tree!
static func _build_snowy_pine(st: _IceBuildState, cx: int, base_y: int, cz: int, h: int, rad: int) -> void:
	# Grounded dark bark trunk rooted down to y=0 so sloped snow banks never leave an air gap!
	st.fill_timber_box(Vector3i(cx - 1, 0, cz - 1), Vector3i(cx + 1, base_y + h - 4, cz + 1), true, &"doak")
	var tiers := 4
	for t in range(tiers):
		@warning_ignore("integer_division")
		var ty := base_y + 7 + t * ((h - 10) / tiers)
		var tr := maxi(2, rad - t * 2)
		for dy in range(0, 6):
			var r := maxi(1, tr - dy)
			for dx in range(-r, r + 1):
				for dz in range(-r, r + 1):
					if dx * dx + dz * dz <= r * r + 1:
						var is_snow_cap := (dy >= 3 and (dx * dx + dz * dz <= r * r)) or (dy == 2 and absi(dx) + absi(dz) <= r)
						var g: StringName = &"snow_crisp" if is_snow_cap else &"pine_winter"
						var sh := 1 if (is_snow_cap and dy >= 4) else ((dx + dz) & 1)
						st.put_g(cx + dx, ty + dy, cz + dz, g, sh)
	# Snow-capped spire tip
	st.fill_box_g(Vector3i(cx, base_y + h - 3, cz), Vector3i(cx, base_y + h, cz), &"snow_crisp", 1)


## Builds a grounded twilight lantern pole with wrought-iron bracket & glowing amber lantern glass!
static func _build_lantern_pole(st: _IceBuildState, px: int, base_y: int, pz: int, pole_h: int, arm_dx: int, lit: bool) -> void:
	st.fill_box_g(Vector3i(px - 1, 0, pz - 1), Vector3i(px + 1, base_y + 2, pz + 1), &"cellar_stone", 0)
	st.fill_timber_box(Vector3i(px, 0, pz), Vector3i(px + 1, base_y + pole_h, pz + 1), true, &"doak")
	var ay := base_y + pole_h - 1
	var x_a := mini(px, px + arm_dx)
	var x_b := maxi(px + 1, px + arm_dx)
	st.fill_box_g(Vector3i(x_a, ay, pz), Vector3i(x_b, ay, pz + 1), &"iron_steel", 0)
	# Diagonal brace for 6-connected silhouette
	st.put_g(px + signi(arm_dx), ay - 1, pz, &"iron_steel", 1)
	var lx := px + arm_dx
	# Hanging wrought-iron lantern cage + glowing amber glass core (6-connected down from arm!)
	st.fill_box_g(Vector3i(lx - 1, ay - 1, pz - 1), Vector3i(lx + 1, ay - 1, pz + 1), &"iron_steel", 0)
	st.fill_box_g(Vector3i(lx - 1, ay - 5, pz - 1), Vector3i(lx + 1, ay - 5, pz + 1), &"iron_steel", 0)
	for dy in range(2, 5):
		var vy := ay - dy
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				var is_corner := (absi(dx) == 1 and absi(dz) == 1)
				if is_corner:
					st.put_g(lx + dx, vy, pz + dz, &"iron_steel", 0)
				else:
					st.put_g(lx + dx, vy, pz + dz, &"lantern_glow" if lit else &"ice_frost", 0 if dy == 3 else 1)
	if lit:
		st.add_light(Vector3(st.wp(lx, ay - 3, pz)) + Vector3(0.5, 0.5, 0.5), &"LANTERN", 2.4, 15.0)


# ===================================================================== Diorama 1: Frozen River-Ice Sawing Camp

static func _build_frozen_river_ice_sawing_camp(st: _IceBuildState) -> void:
	st.fill_ground_pad(&"snow_crisp")
	var lit := bool(st.plan.get("lanterns_lit", true))

	# 1. Snowy Winter Riverbank (left/back x=0..58, terraced softly down toward the frozen river)
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			var wave := int(round(sin(float(lz) * 0.08) * 3.0))
			var bank_edge := 54 + wave
			if lx < bank_edge:
				var bank_h := 5 if lx < bank_edge - 12 else maxi(2, 5 - (lx - (bank_edge - 12)) / 3)
				if lz < 24:
					bank_h += (24 - lz) / 6
				for ly in range(0, bank_h):
					var g: StringName = &"snow_crisp" if ly >= bank_h - 2 else &"earth_mound"
					st.put_g(lx, ly, lz, g, 1 if (ly == bank_h - 1 and ((lx + lz) % 5 == 0)) else 0)
			else:
				# 2. Gleaming Translucent Blue-White Frozen Winter River Checkered by Sawn Open-Water Channels!
				var in_saw_grid := (lx >= 64 and lx <= 122 and lz >= 20 and lz <= 96)
				var is_channel := false
				if in_saw_grid:
					# Open dark-water main saw-channel + cross-cuts forming rectangular ice blocks!
					if (lx >= 66 and lx <= 73 and lz >= 26 and lz <= 88):
						is_channel = true
					elif (lz >= 46 and lz <= 53 and lx >= 66 and lx <= 118):
						is_channel = true
					elif (lx >= 88 and lx <= 91 and lz >= 26 and lz <= 88) or (lx >= 106 and lx <= 109 and lz >= 26 and lz <= 88):
						is_channel = true
					elif (lz >= 68 and lz <= 71 and lx >= 66 and lx <= 118) or (lz >= 28 and lz <= 31 and lx >= 66 and lx <= 118):
						is_channel = true

				if is_channel:
					# Dark freezing winter river water visible down in the sawn channel!
					st.put_g(lx, 0, lz, &"river_dark", 0 if ((lx + lz) & 1) == 0 else 1)
				else:
					# Thick solid >= 20 cm translucent blue-white river ice!
					var sh_ice := 0
					var g_ice: StringName = &"ice_crystal"
					if ((lx / 6 + lz / 6) & 1) == 0:
						g_ice = &"ice_frost"
						sh_ice = 0
					elif lx > 95 and lz > 72:
						g_ice = &"ice_turquoise"
						sh_ice = 1
					st.put_g(lx, 0, lz, &"ice_turquoise", 2)
					st.put_g(lx, 1, lz, g_ice, sh_ice)
					if lx < bank_edge + 4 or lx > 124 or lz < 12:
						st.put_g(lx, 2, lz, &"snow_crisp", 0)

	# 3. Freshly Sawn Translucent Ice-Cakes Floating in the Open Saw-Channel (6-connected to y=0 river water!)
	_build_ice_block(st, 76, 1, 34, 10, 4, 10, false)
	_build_ice_block(st, 94, 1, 34, 10, 4, 10, true)
	_build_ice_block(st, 76, 1, 56, 10, 4, 10, true)
	_build_ice_block(st, 94, 1, 56, 10, 4, 10, false)
	_build_ice_block(st, 112, 1, 56, 8, 4, 10, false)
	_build_ice_block(st, 76, 1, 74, 10, 4, 10, false)

	# 4. Heavy Timber Ice-Hauling Ramp rising from river channel (x=66) up onto snowy shore (x=36)!
	for lx in range(36, 70):
		var t := float(70 - lx) / 34.0
		var ry := 1 + int(round(t * 5.0))
		# Grounded trestle support piers under ramp
		for ly in range(0, ry + 1):
			if lx == 38 or lx == 48 or lx == 58 or lx == 68:
				st.put_g(lx, ly, 45, &"doak", 0)
				st.put_g(lx, ly, 58, &"doak", 0)
			st.put_g(lx, ly, 46, &"oak", 1)
			st.put_g(lx, ly, 57, &"oak", 1)
		# Plank ramp deck & iron guide rails
		st.fill_box_g(Vector3i(lx, ry, 46), Vector3i(lx, ry, 57), &"plank", (lx & 1))
		st.put_g(lx, ry + 1, 46, &"iron_steel", 0)
		st.put_g(lx, ry + 1, 57, &"iron_steel", 0)

	# Gleaming ice block being hauled midway up the timber ramp + iron ice-tongs clamping it!
	_build_ice_block(st, 50, 5, 48, 8, 6, 8, true)
	# Iron ice-tongs gripping the block & hauling rope stretching up the ramp!
	st.fill_box_g(Vector3i(50, 7, 47), Vector3i(50, 12, 47), &"iron_steel", 1)
	st.fill_box_g(Vector3i(50, 7, 56), Vector3i(50, 12, 56), &"iron_steel", 1)
	st.fill_box_g(Vector3i(50, 12, 47), Vector3i(50, 12, 56), &"iron_steel", 1)
	st.line6_g(Vector3i(49, 12, 51), Vector3i(37, 10, 51), &"rope", 0)
	# Timber capstan winch post at top of ramp (x=34..37, z=49..53)
	st.fill_timber_box(Vector3i(34, 5, 49), Vector3i(37, 12, 53), true, &"doak")
	st.fill_box_g(Vector3i(33, 9, 50), Vector3i(38, 10, 52), &"rope", 0)
	st.fill_box_g(Vector3i(32, 12, 51), Vector3i(39, 12, 51), &"oak", 0)

	# 5. Heavy Timber Runner-Sled on Shore (x=14..38, z=66..84) Piled High with Sparkling Ice Blocks!
	var sy := 5
	# Twin curved oak sled runners
	st.fill_box_g(Vector3i(14, sy, 68), Vector3i(38, sy + 1, 70), &"doak", 0)
	st.fill_box_g(Vector3i(14, sy, 80), Vector3i(38, sy + 1, 82), &"doak", 0)
	st.fill_box_g(Vector3i(38, sy + 1, 68), Vector3i(41, sy + 4, 70), &"iron_steel", 1)
	st.fill_box_g(Vector3i(38, sy + 1, 80), Vector3i(41, sy + 4, 82), &"iron_steel", 1)
	# Sled deck & corner stakes
	st.fill_box_g(Vector3i(15, sy + 2, 68), Vector3i(37, sy + 3, 82), &"plank", 0)
	for sx_p in [16, 26, 36]:
		st.fill_timber_box(Vector3i(sx_p, sy + 3, 68), Vector3i(sx_p, sy + 13, 69), true, &"oak")
		st.fill_timber_box(Vector3i(sx_p, sy + 3, 81), Vector3i(sx_p, sy + 13, 82), true, &"oak")
	# Two gleaming tiers of freshly harvested crystal-blue ice blocks on sled!
	_build_ice_block(st, 17, sy + 4, 70, 9, 6, 10, false)
	_build_ice_block(st, 27, sy + 4, 70, 9, 6, 10, true)
	_build_ice_block(st, 21, sy + 10, 71, 10, 5, 8, false)
	# Matte hemp lashing ropes over the ice stack (§3.4!)
	for rz in range(69, 82):
		st.put_g(26, sy + 15, rz if rz >= 71 and rz <= 78 else 71, &"rope", 0)
	st.fill_box_g(Vector3i(26, sy + 10, 69), Vector3i(26, sy + 15, 70), &"rope", 0)
	st.fill_box_g(Vector3i(26, sy + 10, 79), Vector3i(26, sy + 15, 81), &"rope", 0)

	# 6. Towering Crystal Ice-Block Storage Stack Awaiting Haulage (x=8..30, z=24..44)
	_build_ice_block(st, 10, 5, 28, 9, 7, 9, true)
	_build_ice_block(st, 20, 5, 28, 9, 7, 9, false)
	_build_ice_block(st, 10, 5, 38, 9, 7, 8, false)
	_build_ice_block(st, 20, 5, 38, 9, 7, 8, true)
	_build_ice_block(st, 14, 12, 31, 10, 6, 10, false)
	_build_ice_block(st, 16, 18, 33, 6, 5, 6, true)

	# 7. Ice-Sawyers' Tool Rack with Long Toothed Steel Ice-Saws & Iron Tongs (x=34..48, z=26..36)
	st.fill_timber_box(Vector3i(35, 5, 28), Vector3i(36, 18, 29), true, &"oak")
	st.fill_timber_box(Vector3i(46, 5, 28), Vector3i(47, 18, 29), true, &"oak")
	st.fill_box_g(Vector3i(35, 16, 28), Vector3i(47, 17, 29), &"plank", 0)
	# Two long vertical toothed steel ice saws with cross T-handles resting against rack!
	for sw_x in [38, 43]:
		st.fill_box_g(Vector3i(sw_x, 5, 30), Vector3i(sw_x + 1, 17, 30), &"iron_steel", 1)
		for ty in range(6, 16, 2):
			st.put_g(sw_x + 2, ty, 30, &"pewter_silver", 1)  # gleaming saw teeth!
		st.fill_box_g(Vector3i(sw_x - 1, 18, 30), Vector3i(sw_x + 2, 19, 30), &"oak", 0)

	# 8. Glowing Amber Twilight Lantern-Poles along the Riverbank & Ice Edge!
	_build_lantern_pole(st, 48, 4, 62, 26, 5, lit)
	_build_lantern_pole(st, 48, 5, 36, 26, 5, lit)
	_build_lantern_pole(st, 10, 5, 64, 24, 5, lit)

	# 9. Frost-Dusted Winter Pines Framing the Snowy Back Ridge
	_build_snowy_pine(st, 12, 7, 12, 34, 8)
	_build_snowy_pine(st, 30, 7, 10, 38, 9)
	_build_snowy_pine(st, 48, 6, 12, 30, 7)

	# 10. Live 100% Rule-of-Tincture Royal Ice-Warden Heraldic Banner (§3.4 Matte!)
	var arms: Dictionary = st.plan.get("heraldry_arms", {})
	_build_heraldic_banner_post(st, 10, 5, 86, 30, 14, 18, arms, 0)

	st.door_world_pos = st.wp(50, 6, 52)
	st.walk_start_world = st.wp(24, 6, 94)
	st.walk_target_world = st.wp(56, 5, 52)
	st.walk_waypoints_world = [st.wp(24, 6, 94), st.wp(42, 6, 72), st.wp(56, 5, 52)]
	st.anchors = {
		"ice_ramp": st.wp(52, 5, 52),
		"hauling_sled": st.wp(26, 7, 75),
		"saw_channel": st.wp(72, 1, 50),
		"warden_banner": st.wp(10, 5, 86),
	}
	st.interactables = [
		{"kind": &"ice_saw_station", "world_pos": st.wp(42, 6, 32), "stand_pos": st.wp(42, 6, 38)},
		{"kind": &"ice_hauling_sled", "world_pos": st.wp(26, 7, 75), "stand_pos": st.wp(26, 6, 86)},
	]


# ===================================================================== Diorama 2: Earth-Mounded Domed Brick Ice-House Cutaway

static func _build_domed_brick_ice_house_cutaway(st: _IceBuildState) -> void:
	st.fill_ground_pad(&"summer_grass")
	var lit := bool(st.plan.get("lanterns_lit", true))

	# 1. Sunlit August Meadow Lawn + Cobbled Stone Approach Path in Front
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			var in_path := (lz >= 74 and lz <= 108 and lx >= 16 and lx <= 106)
			if in_path and (lx <= 42 or (lz >= 82 and lz <= 96)):
				st.put_g(lx, 0, lz, &"cobble", (lx + lz) & 1)
			else:
				st.put_g(lx, 0, lz, &"summer_grass", ((lx / 4 + lz / 4) & 1))
				if ((lx * 31 + lz * 17) % 113) == 0 and lx > 94 and lz > 72:
					st.put_g(lx, 1, lz, &"rose_bloom", 0)

	# 2. Dramatic Cutaway Subterranean Domed Red-Brick Ice-House Buried Under a Lush Green Earth Mound!
	# Centered at (cx=72, cz=46), sliced cleanly open along cutaway plane z <= 56!
	var cx := 72
	var cz := 46
	var cut_z := 56

	# Stone meltwater sump-drain basin floor (y=0..4) + slatted oak duckboard grate (y=5..6)
	for lx in range(cx - 38, cx + 39):
		for lz in range(cz - 36, cut_z + 1):
			var dx := lx - cx
			var dz := lz - cz
			var r2 := dx * dx + dz * dz
			if r2 <= 38 * 38:
				# Earth mound base & foundation ring
				if r2 > 28 * 28:
					st.put_g(lx, 0, lz, &"earth_mound", 0)
					st.put_g(lx, 1, lz, &"summer_grass", 0)
				elif r2 > 22 * 22:
					st.fill_box_g(Vector3i(lx, 0, lz), Vector3i(lx, 5, lz), &"vault_brick", (lx + lz) & 1)
				else:
					# Carved ashlar stone meltwater sump drain at bottom of pit!
					st.put_g(lx, 0, lz, &"cellar_stone", 0)
					if r2 <= 9 * 9:
						st.put_g(lx, 1, lz, &"river_dark", 0)  # cold meltwater sump pool!
						st.put_g(lx, 2, lz, &"ice_turquoise", 2)
					else:
						st.fill_box_g(Vector3i(lx, 1, lz), Vector3i(lx, 3, lz), &"cellar_stone", 1)
					# Slatted heavy oak duckboard grate above sump (y=4..5)
					if (lx % 3 != 0) or (lz % 6 == 0):
						st.put_g(lx, 4, lz, &"oak", 0)
						st.put_g(lx, 5, lz, &"plank", 0)
					else:
						st.put_g(lx, 4, lz, &"cellar_stone", 2)

	# Curved Domed Red-Brick Shell + Thick Earth Mound + Emerald Summer Turf Cap (y=6..54, z <= cut_z)!
	for ly in range(6, 55):
		# Egg-shaped domed profile tapering gracefully toward y=54
		var t := clampf(float(ly - 6) / 48.0, 0.0, 1.0)
		var dome_curve := sqrt(maxf(0.0, 1.0 - t * t * 0.94))
		var r_ice := int(round(20.0 * dome_curve)) if ly <= 37 else 0
		var r_sawdust := int(round(24.5 * dome_curve)) if ly <= 41 else 0
		var r_brick := int(round(29.5 * dome_curve)) if ly <= 46 else 0
		var r_mound := int(round(38.0 * sqrt(maxf(0.0, 1.0 - pow(float(ly - 4) / 51.0, 2.0)))))

		for lx in range(cx - 39, cx + 40):
			for lz in range(cz - 39, cut_z + 1):
				var dx := lx - cx
				var dz := lz - cz
				var r := sqrt(float(dx * dx + dz * dz))
				var is_cut_face := (lz == cut_z)

				if r <= float(r_ice) and ly >= 6 and ly <= 37:
					# Floor-to-vault packed crystal turquoise & glacier-blue ice blocks interleaved with sawdust courses!
					var local_y := ly - 6
					var is_sawdust_course := (local_y % 8 == 7)
					if is_sawdust_course:
						st.put_g(lx, ly, lz, &"sawdust_gold", (lx + lz) & 1)
					else:
						var block_x := (lx + 100) / 8
						var block_y := local_y / 8
						var is_seam := ((lx + 100) % 8 == 0)
						if is_seam:
							st.put_g(lx, ly, lz, &"ice_frost", 1)
						else:
							var use_turq := ((block_x + block_y) & 1) == 0
							st.put_g(lx, ly, lz, &"ice_turquoise" if use_turq else &"ice_crystal", 1 if is_cut_face else 0)
				elif r <= float(r_sawdust) and ly <= 41:
					# Thick Golden Oak Sawdust Insulation Blanket lining the entire brick pit!
					var sh_sd := 1 if (is_cut_face or ((lx + ly) % 3 == 0)) else 0
					st.put_g(lx, ly, lz, &"sawdust_gold", sh_sd)
				elif r <= float(r_brick) and ly <= 46:
					# Vaulted Red-Brick Masonry Dome!
					var mortar_row := (ly % 4 == 0) and (((lx + (ly / 4) * 3) % 6) == 0)
					st.put_g(lx, ly, lz, &"mortar" if mortar_row else &"vault_brick", (lx / 4 + ly) % 3)
				elif r <= float(r_mound):
					# Thick Subterranean Earth Mound with Vibrant Summer Grass Turf Skin on Top!
					var is_turf := (r >= float(r_mound) - 2.6) or (ly >= 50)
					if is_cut_face and not is_turf:
						st.put_g(lx, ly, lz, &"earth_mound", (lx + ly) & 1)
					elif is_turf:
						st.put_g(lx, ly, lz, &"summer_grass", (lx / 3 + lz / 3) & 1)
					else:
						st.put_g(lx, ly, lz, &"earth_mound", 0)

	# Warm lantern sconce mounted inside the vaulted brick ice-house arch (highlights glistening turquoise ice!)
	if lit:
		st.fill_box_g(Vector3i(cx - 1, 41, cut_z - 12), Vector3i(cx + 1, 43, cut_z - 10), &"lantern_glow", 0)
		st.fill_box_g(Vector3i(cx, 44, cut_z - 11), Vector3i(cx, 46, cut_z - 11), &"iron_steel", 0)
		st.add_light(Vector3(st.wp(cx, 38, cut_z + 4)) + Vector3(0.5, 0.5, 0.5), &"LANTERN", 2.0, 14.0)

	# 3. Heavy Double-Door Oak Airlock Entry Tunnel on the Left (x=14..42, z=52..78)!
	st.fill_box_g(Vector3i(14, 0, 50), Vector3i(44, 1, 80), &"cellar_stone", 0)
	# Brick tunnel side walls & barrel-vault roof
	st.fill_box_g(Vector3i(14, 2, 50), Vector3i(44, 20, 53), &"vault_brick", 0)
	st.fill_box_g(Vector3i(14, 2, 77), Vector3i(44, 20, 80), &"vault_brick", 0)
	for dy in range(0, 8):
		var z_in := 50 + dy
		var z_out := 80 - dy
		st.fill_box_g(Vector3i(14, 21 + dy, z_in), Vector3i(44, 21 + dy, z_out), &"vault_brick", dy % 2)
		if dy >= 4:
			st.fill_box_g(Vector3i(16, 22 + dy, z_in), Vector3i(42, 22 + dy, z_out), &"summer_grass", 0)

	# Inner Insulated Oak Airlock Door (at x=34) with heavy iron strap hinges
	st.fill_timber_box(Vector3i(34, 2, 54), Vector3i(35, 19, 76), true, &"doak")
	st.fill_box_g(Vector3i(33, 6, 55), Vector3i(33, 7, 74), &"iron_steel", 0)
	st.fill_box_g(Vector3i(33, 14, 55), Vector3i(33, 15, 74), &"iron_steel", 0)
	st.fill_box_g(Vector3i(33, 10, 64), Vector3i(33, 11, 66), &"brass_gold", 1)

	# Outer Heavy Oak Double-Doors (at x=16, one leaf swung welcomingly open +Z to reveal airlock & golden sawdust floor!)
	st.fill_box_g(Vector3i(17, 2, 54), Vector3i(33, 3, 76), &"sawdust_gold", 0)
	st.fill_timber_box(Vector3i(15, 2, 54), Vector3i(16, 19, 64), true, &"oak")
	st.fill_box_g(Vector3i(14, 6, 55), Vector3i(14, 7, 63), &"iron_steel", 0)
	st.fill_box_g(Vector3i(14, 14, 55), Vector3i(14, 15, 63), &"iron_steel", 0)
	# Swung-open second door leaf projecting cleanly outward along -X at z=76!
	st.fill_timber_box(Vector3i(6, 2, 75), Vector3i(16, 19, 76), true, &"oak")
	st.fill_box_g(Vector3i(7, 6, 77), Vector3i(15, 7, 77), &"iron_steel", 0)
	st.fill_box_g(Vector3i(7, 14, 77), Vector3i(15, 15, 77), &"iron_steel", 0)

	# 4. Foreground Sawdust Cart & Fresh Ice Hand-Barrow Ready for Summer Court Delivery (x=18..48, z=84..102)
	st.fill_box_g(Vector3i(18, 1, 86), Vector3i(36, 9, 100), &"plank", 0)
	st.fill_box_g(Vector3i(20, 3, 88), Vector3i(34, 10, 98), &"sawdust_gold", 1)
	# Heaped golden sawdust cone
	st.fill_box_g(Vector3i(23, 11, 90), Vector3i(31, 13, 96), &"sawdust_gold", 1)
	st.fill_box_g(Vector3i(25, 14, 92), Vector3i(29, 15, 94), &"sawdust_gold", 1)
	# Hand-barrow with 2 glistening turquoise ice blocks packed in sawdust (x=88..112, z=78..94)
	st.fill_box_g(Vector3i(88, 1, 80), Vector3i(110, 3, 92), &"oak", 0)
	st.fill_box_g(Vector3i(90, 4, 82), Vector3i(108, 5, 90), &"sawdust_gold", 0)
	_build_ice_block(st, 91, 6, 82, 8, 6, 8, true)
	_build_ice_block(st, 100, 6, 82, 8, 6, 8, false)

	# 5. Royal Ice-House Warden Heraldic Banner Flying Proudly Atop the Grassy Dome Crest (§3.4 Matte!)
	var arms: Dictionary = st.plan.get("heraldry_arms", {})
	_build_heraldic_banner_post(st, cx - 6, 50, cz - 4, 22, 14, 15, arms, 48)

	st.door_world_pos = st.wp(15, 2, 65)
	st.walk_start_world = st.wp(24, 1, 104)
	st.walk_target_world = st.wp(72, 1, 84)
	st.walk_waypoints_world = [st.wp(24, 1, 104), st.wp(18, 2, 66), st.wp(72, 1, 84)]
	st.anchors = {
		"ice_vault_core": st.wp(cx, 18, cz),
		"meltwater_sump": st.wp(cx, 2, cz),
		"double_airlock": st.wp(24, 3, 65),
		"warden_banner": st.wp(cx - 6, 50, cz - 4),
	}
	st.interactables = [
		{"kind": &"airlock_door", "world_pos": st.wp(15, 5, 65), "stand_pos": st.wp(10, 1, 65)},
		{"kind": &"sawdust_bin", "world_pos": st.wp(27, 8, 93), "stand_pos": st.wp(40, 1, 93)},
	]


# ===================================================================== Diorama 3: Sawdust Cold-Chain Fish & Meat Cellar

static func _build_sawdust_cold_chain_fish_and_meat_cellar(st: _IceBuildState) -> void:
	st.fill_ground_pad(&"cellar_stone")
	var lit := bool(st.plan.get("lanterns_lit", true))

	# 1. Flagstone Vaulted Market Cellar Floor & Cutaway Ribbed Limestone Walls!
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			var seam := (lx % 8 == 0) or (lz % 8 == 0)
			st.put_g(lx, 0, lz, &"mortar" if seam else &"cellar_stone", ((lx / 8 + lz / 8) % 3))

	# Back wall (z=8..14), Left wall (x=6..12), Right partial buttress wall (x=120..126, z=8..58)
	st.fill_box_g(Vector3i(6, 1, 8), Vector3i(126, 46, 14), &"ashlar", -1)
	st.fill_box_g(Vector3i(6, 1, 14), Vector3i(12, 46, 86), &"ashlar", -1)
	st.fill_box_g(Vector3i(120, 1, 14), Vector3i(126, 42, 54), &"ashlar", -1)

	# 3 Dramatic Vaulted Stone Rib Arches Spanning Across the Cellar (at z=16, z=44, z=72; front half cutaway!)
	for az in [16, 44]:
		st.fill_box_g(Vector3i(12, 1, az - 2), Vector3i(16, 34, az + 2), &"cellar_stone", 2)
		st.fill_box_g(Vector3i(116, 1, az - 2), Vector3i(120, 34, az + 2), &"cellar_stone", 2)
		for lx in range(12, 121):
			var nx := (float(lx - 66) / 54.0)
			var arch_y := 34 + int(round(sqrt(maxf(0.0, 1.0 - nx * nx)) * 22.0))
			st.fill_box_g(Vector3i(lx, arch_y, az - 2), Vector3i(lx, arch_y + 4, az + 2), &"ashlar", 0)
			# Vault spandrel back-filling above back arch only so ceiling frames interior without blocking camera!
			if az == 16:
				st.fill_box_g(Vector3i(lx, arch_y + 2, 8), Vector3i(lx, 58, 16), &"cellar_stone", 1)

	# Vaulted Stone Roof Cap over rear bay (z=8..44)
	for lx in range(12, 121):
		var nx := (float(lx - 66) / 54.0)
		var arch_y := 36 + int(round(sqrt(maxf(0.0, 1.0 - nx * nx)) * 22.0))
		st.fill_box_g(Vector3i(lx, arch_y, 16), Vector3i(lx, arch_y + 2, 44), &"cellar_stone", 0)

	# Warm Wall-Sconce Lanterns on Back Stone Wall!
	for sc_x in [32, 96]:
		st.fill_box_g(Vector3i(sc_x, 26, 14), Vector3i(sc_x + 1, 28, 17), &"iron_steel", 0)
		st.fill_box_g(Vector3i(sc_x - 1, 29, 16), Vector3i(sc_x + 2, 33, 18), &"lantern_glow" if lit else &"ice_frost", 0)
		st.fill_box_g(Vector3i(sc_x - 1, 34, 16), Vector3i(sc_x + 2, 34, 18), &"iron_steel", 0)
		if lit:
			st.add_light(Vector3(st.wp(sc_x, 31, 21)) + Vector3(0.5, 0.5, 0.5), &"LANTERN", 2.1, 16.0)

	# 2. Stepped Oak Cold-Chain Crates Packed in Layered Sawdust + Blue Ice Chunks Holding Silver Salmon & Venison!
	var crate_specs := [
		{"x": 18, "z": 22, "w": 22, "d": 16, "h": 11, "cargo": "salmon"},
		{"x": 44, "z": 22, "w": 22, "d": 16, "h": 11, "cargo": "venison"},
		{"x": 70, "z": 22, "w": 22, "d": 16, "h": 11, "cargo": "salmon"},
		{"x": 96, "z": 22, "w": 20, "d": 16, "h": 11, "cargo": "ice_blocks"},
		{"x": 18, "z": 42, "w": 24, "d": 16, "h": 10, "cargo": "venison"},
		{"x": 46, "z": 42, "w": 24, "d": 16, "h": 10, "cargo": "salmon"},
	]
	for cs: Dictionary in crate_specs:
		var x0 := int(cs["x"])
		var z0 := int(cs["z"])
		var w := int(cs["w"])
		var d := int(cs["d"])
		var h := int(cs["h"])
		var cargo := String(cs["cargo"])
		# Oak framed crate walls with cutaway front lip so layered sawdust + blue ice + cargo shine clearly!
		st.fill_box_g(Vector3i(x0, 1, z0), Vector3i(x0 + w - 1, 2, z0 + d - 1), &"doak", 0)
		st.fill_box_g(Vector3i(x0, 3, z0), Vector3i(x0 + 1, h, z0 + d - 1), &"oak", 0)
		st.fill_box_g(Vector3i(x0 + w - 2, 3, z0), Vector3i(x0 + w - 1, h, z0 + d - 1), &"oak", 0)
		st.fill_box_g(Vector3i(x0, 3, z0), Vector3i(x0 + w - 1, h, z0 + 1), &"oak", 0)
		# Lower cutaway front slat so camera sees layered sawdust + ice inside!
		st.fill_box_g(Vector3i(x0, 3, z0 + d - 2), Vector3i(x0 + w - 1, 5, z0 + d - 1), &"plank", 0)
		# Iron corner brackets
		st.fill_box_g(Vector3i(x0, 3, z0 + d - 1), Vector3i(x0, h, z0 + d - 1), &"iron_steel", 0)
		st.fill_box_g(Vector3i(x0 + w - 1, 3, z0 + d - 1), Vector3i(x0 + w - 1, h, z0 + d - 1), &"iron_steel", 0)

		# Visible cold-chain insulation layers inside crate: golden sawdust -> crushed ice -> fresh cargo!
		st.fill_box_g(Vector3i(x0 + 2, 3, z0 + 2), Vector3i(x0 + w - 3, 5, z0 + d - 3), &"sawdust_gold", 0)
		st.fill_box_g(Vector3i(x0 + 2, 6, z0 + 2), Vector3i(x0 + w - 3, 8, z0 + d - 3), &"ice_crystal", 1)
		if cargo == "salmon":
			# Rows of glistening fresh silvery salmon with pink flesh accents nestled in crushed ice!
			for fi in range(3):
				var fz := z0 + 4 + fi * 4
				st.fill_box_g(Vector3i(x0 + 4, 9, fz), Vector3i(x0 + w - 5, 10, fz + 1), &"salmon_silver", 1)
				st.fill_box_g(Vector3i(x0 + 7, 10, fz), Vector3i(x0 + w - 8, 10, fz), &"salmon_rose", 0)
				st.put_g(x0 + w - 4, 9, fz, &"salmon_silver", 2)  # tail fin
		elif cargo == "venison":
			# Rich burgundy banquet venison haunches resting on gleaming crushed ice!
			for hi in range(2):
				var hx := x0 + 4 + hi * 9
				st.fill_box_g(Vector3i(hx, 9, z0 + 4), Vector3i(hx + 6, 11, z0 + d - 5), &"venison_red", hi % 2)
				st.fill_box_g(Vector3i(hx + 2, 12, z0 + 5), Vector3i(hx + 4, 12, z0 + d - 6), &"venison_red", 1)
				st.fill_box_g(Vector3i(hx + 6, 10, z0 + 7), Vector3i(hx + 8, 10, z0 + 8), &"marble_white", 0)  # shank bone
		else:
			_build_ice_block(st, x0 + 3, 9, z0 + 3, 7, 5, 8, true)
			_build_ice_block(st, x0 + 11, 9, z0 + 3, 6, 5, 8, false)

	# 3. Hanging Wrought-Iron Market Balance Scale (x=54..72, z=66..76)
	st.fill_timber_box(Vector3i(54, 1, 68), Vector3i(56, 30, 70), true, &"doak")
	st.fill_box_g(Vector3i(54, 28, 68), Vector3i(72, 29, 70), &"oak", 0)
	st.put_g(57, 27, 69, &"oak", 1)
	# Balance beam & twin hanging brass pans (6-connected down from beam!)
	st.fill_box_g(Vector3i(66, 25, 69), Vector3i(66, 27, 69), &"iron_steel", 0)
	st.fill_box_g(Vector3i(59, 24, 69), Vector3i(73, 24, 69), &"iron_steel", 1)
	for pan_x in [60, 72]:
		st.fill_box_g(Vector3i(pan_x, 16, 69), Vector3i(pan_x, 23, 69), &"iron_steel", 0)
		st.fill_box_g(Vector3i(pan_x - 2, 15, 67), Vector3i(pan_x + 2, 15, 71), &"brass_gold", 1)
	# Fresh silvery salmon resting on left brass pan, iron weights on right pan!
	st.fill_box_g(Vector3i(58, 16, 68), Vector3i(62, 17, 70), &"salmon_silver", 1)
	st.fill_box_g(Vector3i(71, 16, 68), Vector3i(73, 17, 70), &"iron_steel", 0)

	# 4. Insulated Wooden Ice-Chest Market Wagon (x=78..118, z=62..96) on Spoked Wheels!
	for wx in [84, 112]:
		for wz in [64, 90]:
			# Spoked wagon wheel (radius 5, grounded cleanly at y=1..11)
			for dy in range(-5, 6):
				for dx in range(-5, 6):
					var d2 := dx * dx + dy * dy
					if d2 <= 25 and (d2 >= 14 or dx == 0 or dy == 0):
						st.put_g(wx + dx, 6 + dy, wz, &"iron_steel" if d2 >= 21 else &"oak", 0)
	# Axles & heavy insulated oak ice-chest wagon bed
	st.fill_box_g(Vector3i(83, 6, 65), Vector3i(85, 7, 89), &"doak", 0)
	st.fill_box_g(Vector3i(111, 6, 65), Vector3i(113, 7, 89), &"doak", 0)
	st.fill_box_g(Vector3i(78, 8, 66), Vector3i(118, 10, 88), &"doak", 0)
	st.fill_box_g(Vector3i(78, 11, 66), Vector3i(118, 22, 68), &"oak", 0)
	st.fill_box_g(Vector3i(78, 11, 86), Vector3i(118, 16, 88), &"oak", 0)  # low front cutout showing cargo!
	st.fill_box_g(Vector3i(78, 11, 66), Vector3i(80, 22, 88), &"oak", 0)
	st.fill_box_g(Vector3i(116, 11, 66), Vector3i(118, 22, 88), &"oak", 0)
	# Propped open insulated lid leaning back
	st.fill_box_g(Vector3i(79, 23, 66), Vector3i(117, 30, 67), &"plank", 0)
	# Packed golden sawdust & gleaming crystal ice blocks brimming inside the wagon!
	st.fill_box_g(Vector3i(81, 11, 69), Vector3i(115, 14, 85), &"sawdust_gold", 1)
	_build_ice_block(st, 83, 15, 70, 10, 7, 13, true)
	_build_ice_block(st, 95, 15, 70, 10, 7, 13, false)
	_build_ice_block(st, 106, 15, 70, 9, 7, 13, true)

	# 5. Ice-Inspector's Purity Seal Desk (front-left x=16..46, z=72..92)
	st.fill_timber_box(Vector3i(18, 1, 74), Vector3i(20, 12, 76), true, &"doak")
	st.fill_timber_box(Vector3i(42, 1, 74), Vector3i(44, 12, 76), true, &"doak")
	st.fill_timber_box(Vector3i(18, 1, 88), Vector3i(20, 12, 90), true, &"doak")
	st.fill_timber_box(Vector3i(42, 1, 88), Vector3i(44, 12, 90), true, &"doak")
	st.fill_box_g(Vector3i(16, 13, 72), Vector3i(46, 14, 92), &"plank", 0)
	# Vellum purity ledger, crimson wax official seal & crystal melt-assay flasks!
	st.fill_box_g(Vector3i(20, 15, 76), Vector3i(32, 15, 86), &"vellum", 0)
	st.fill_box_g(Vector3i(28, 16, 82), Vector3i(30, 16, 84), &"wax_crimson", 0)
	st.put_g(29, 17, 83, &"brass_gold", 1)
	# Clear spring-water purity sample flasks
	st.fill_box_g(Vector3i(36, 15, 77), Vector3i(38, 19, 79), &"ice_crystal", 1)
	st.put_g(37, 20, 78, &"ice_frost", 1)
	st.fill_box_g(Vector3i(40, 15, 82), Vector3i(42, 18, 84), &"ice_turquoise", 1)
	st.put_g(41, 19, 83, &"brass_gold", 1)

	# 6. Live HeraldryGenerator Wall Banner Centered on the Back Limestone Wall (§3.4 Matte!)
	var arms: Dictionary = st.plan.get("heraldry_arms", {})
	_stamp_wall_banner_z(st, 56, 20, 14, 18, 22, arms)

	st.door_world_pos = st.wp(66, 1, 104)
	st.walk_start_world = st.wp(66, 1, 106)
	st.walk_target_world = st.wp(32, 1, 96)
	st.walk_waypoints_world = [st.wp(66, 1, 106), st.wp(50, 1, 84), st.wp(32, 1, 96)]
	st.anchors = {
		"cold_crates": st.wp(54, 10, 30),
		"balance_scale": st.wp(66, 16, 69),
		"ice_wagon": st.wp(98, 16, 78),
		"purity_bench": st.wp(31, 15, 82),
	}
	st.interactables = [
		{"kind": &"purity_assay_bench", "world_pos": st.wp(31, 15, 82), "stand_pos": st.wp(31, 1, 96)},
		{"kind": &"cold_chain_wagon", "world_pos": st.wp(98, 15, 78), "stand_pos": st.wp(98, 1, 96)},
	]


# ===================================================================== Diorama 4: Summer Court Marble Sorbetto & Iced Wine Loggia

static func _build_summer_court_sorbetto_and_iced_wine_loggia(st: _IceBuildState) -> void:
	st.fill_ground_pad(&"summer_grass")

	# 1. Sunlit Garden Lawn + Raised Checkered White-and-Rose Marble Pavilion Terrace (x=14..118, z=14..96)!
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			if lx >= 14 and lx <= 118 and lz >= 14 and lz <= 96:
				# Marble plinth steps (y=0..3)
				var is_border := (lx <= 17 or lx >= 115 or lz <= 17 or lz >= 93)
				st.put_g(lx, 0, lz, &"marble_white", 2)
				st.put_g(lx, 1, lz, &"marble_white", 0)
				if not is_border:
					var checker := (((lx - 18) / 6) + ((lz - 18) / 6)) & 1
					st.put_g(lx, 2, lz, &"marble_white" if checker == 0 else &"marble_rose", 1 if checker == 0 else 0)
			else:
				st.put_g(lx, 0, lz, &"summer_grass", ((lx / 4 + lz / 4) & 1))

	# Front Marble Grand Entry Steps (x=46..86, z=93..102)
	st.fill_box_g(Vector3i(46, 0, 93), Vector3i(86, 1, 97), &"marble_white", 1)
	st.fill_box_g(Vector3i(48, 0, 98), Vector3i(84, 0, 101), &"marble_white", 0)

	# Low Carved White Marble Balustrades Along Left, Right & Back Terrace Edges
	for bx in range(20, 113):
		if bx < 46 or bx > 86:
			st.fill_box_g(Vector3i(bx, 3, 91), Vector3i(bx, 4, 92), &"marble_white", 0)
			st.fill_box_g(Vector3i(bx, 9, 91), Vector3i(bx, 10, 92), &"marble_white", 1)
			if bx % 5 == 0:
				st.fill_box_g(Vector3i(bx, 5, 91), Vector3i(bx + 1, 8, 92), &"marble_white", 0)
		st.fill_box_g(Vector3i(bx, 3, 18), Vector3i(bx, 4, 19), &"marble_white", 0)
		st.fill_box_g(Vector3i(bx, 9, 18), Vector3i(bx, 10, 19), &"marble_white", 1)
		if bx % 5 == 0:
			st.fill_box_g(Vector3i(bx, 5, 18), Vector3i(bx + 1, 8, 19), &"marble_white", 0)

	# 2. Eight Fluted White Marble Columns with Gilded Capitals Supporting Graceful Loggia Arches!
	var col_pts := [
		Vector2i(22, 22), Vector2i(52, 22), Vector2i(80, 22), Vector2i(110, 22),
		Vector2i(22, 54), Vector2i(110, 54),
		Vector2i(22, 86), Vector2i(110, 86),
	]
	for cp: Vector2i in col_pts:
		# Column base plinth
		st.fill_box_g(Vector3i(cp.x - 3, 3, cp.y - 3), Vector3i(cp.x + 3, 6, cp.y + 3), &"marble_white", 0)
		# Fluted white marble shaft (y=7..42)
		for ly in range(7, 43):
			for dx in range(-2, 3):
				for dz in range(-2, 3):
					if absi(dx) == 2 and absi(dz) == 2:
						continue
					var sh := 1 if (dx == 0 or dz == 0) else 2
					st.put_g(cp.x + dx, ly, cp.y + dz, &"marble_white", sh)
		# Gilded Corinthian capital (y=43..46)
		st.fill_box_g(Vector3i(cp.x - 3, 43, cp.y - 3), Vector3i(cp.x + 3, 44, cp.y + 3), &"brass_gold", 1)
		st.fill_box_g(Vector3i(cp.x - 4, 45, cp.y - 4), Vector3i(cp.x + 4, 46, cp.y + 4), &"marble_white", 1)

	# Marble Cornice Ring Beam & Semicircular Arches Between Back & Side Columns (y=44..49)
	st.fill_box_g(Vector3i(19, 46, 19), Vector3i(113, 49, 25), &"marble_white", 1)
	st.fill_box_g(Vector3i(19, 46, 19), Vector3i(25, 49, 89), &"marble_white", 1)
	st.fill_box_g(Vector3i(107, 46, 19), Vector3i(113, 49, 89), &"marble_white", 1)
	st.fill_box_g(Vector3i(19, 46, 83), Vector3i(113, 49, 89), &"marble_white", 1)
	# Decorative back colonnade arches (y=36..45)
	for span_x in [[25, 49], [55, 77], [83, 107]]:
		var xa := int(span_x[0])
		var xb := int(span_x[1])
		var xm := float(xa + xb) * 0.5
		var hr := float(xb - xa) * 0.5
		for lx in range(xa, xb + 1):
			var nx := (float(lx) - xm) / maxf(1.0, hr)
			var ay := 36 + int(round(sqrt(maxf(0.0, 1.0 - nx * nx)) * 9.0))
			st.fill_box_g(Vector3i(lx, ay, 21), Vector3i(lx, 46, 23), &"marble_white", 0)

	# 3. Grand Matte Crimson-and-Gold Royal Summer Canopy Draped Over the Loggia (§3.4 Matte Non-Swaying!)
	for ly in range(50, 62):
		var inset := (ly - 50) * 3
		var x0 := 19 + inset
		var x1 := 113 - inset
		var z0 := 19 + inset
		var z1 := 89 - inset
		if x0 > x1 or z0 > z1:
			break
		for lx in range(x0, x1 + 1):
			for lz in range(z0, z1 + 1):
				var on_shell := (lx <= x0 + 3 or lx >= x1 - 3 or lz <= z0 + 3 or lz >= z1 - 3 or ly >= 60)
				if on_shell:
					var stripe := ((lx / 6) & 1) == 0
					var g: StringName = &"canopy_crimson" if stripe else &"canopy_gold"
					st.put_g(lx, ly, lz, g, 1 if ly >= 58 else 0)
	# Gilded crown finial at canopy apex
	st.fill_box_g(Vector3i(64, 62, 52), Vector3i(68, 65, 56), &"brass_gold", 1)
	st.fill_box_g(Vector3i(65, 66, 53), Vector3i(67, 68, 55), &"brass_gold", 1)
	# Matte crimson-and-gold scalloped valance fringe hanging cleanly down from front & side cornice (y=42..46, 6-connected up!)
	for lx in range(20, 113):
		var drop := 3 if ((lx / 4) & 1) == 0 else 5
		for dy in range(1, drop + 1):
			var g: StringName = &"canopy_gold" if dy == drop else &"canopy_crimson"
			st.put_g(lx, 46 - dy, 89, g, 0)
			st.put_g(lx, 46 - dy, 88, g, 1)

	# 4. Ornate White Marble & Gilded Banquet Table Centered in the Pavilion (x=40..92, z=44..68)!
	for tx in [44, 88]:
		for tz in [48, 64]:
			st.fill_box_g(Vector3i(tx - 2, 3, tz - 2), Vector3i(tx + 2, 14, tz + 2), &"marble_white", 0)
			st.fill_box_g(Vector3i(tx - 2, 13, tz - 2), Vector3i(tx + 2, 14, tz + 2), &"brass_gold", 1)
	st.fill_box_g(Vector3i(40, 15, 44), Vector3i(92, 16, 68), &"marble_white", 1)
	# Matte ivory linen tablecloth & crimson royal runner (§3.4!)
	st.fill_box_g(Vector3i(42, 17, 46), Vector3i(90, 17, 66), &"linen", 0)
	st.fill_box_g(Vector3i(41, 12, 68), Vector3i(91, 16, 68), &"linen", 1)
	st.fill_box_g(Vector3i(44, 17, 52), Vector3i(88, 17, 60), &"canopy_crimson", 0)
	st.fill_box_g(Vector3i(58, 10, 68), Vector3i(74, 16, 69), &"canopy_crimson", 0)
	st.fill_box_g(Vector3i(58, 10, 69), Vector3i(74, 10, 69), &"canopy_gold", 1)

	# 5. CENTERPIECE A: Gleaming Pewter Salt-Ice Sorbetto Freezing Churn (x=44..58, z=49..63)!
	var chx := 51
	var chz := 56
	# Coopered oak outer freezing tub bound with gleaming brass hoops
	for dy in range(0, 10):
		var r := 6 if dy >= 2 else 5
		var is_hoop := (dy == 2 or dy == 8)
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= r * r:
					if d2 >= (r - 1) * (r - 1) or dy == 0:
						st.put_g(chx + dx, 18 + dy, chz + dz, &"brass_gold" if is_hoop else &"oak", 1 if is_hoop else 0)
					elif dy <= 8:
						# Packed endothermic snow-white rock-salt + crushed pale-blue ice jacket!
						var is_salt := ((dx + dz + dy) & 1) == 0
						st.put_g(chx + dx, 18 + dy, chz + dz, &"salt_pure" if is_salt else &"ice_crystal", 1)
	# Gleaming Pewter Inner Freezing Cylinder rising cleanly above the salt-ice bath + hand crank!
	for dy in range(0, 13):
		for dx in range(-3, 4):
			for dz in range(-3, 4):
				var d2 := dx * dx + dz * dz
				if d2 <= 9:
					if dy == 12 and d2 <= 4:
						st.put_g(chx + dx, 19 + dy, chz + dz, &"sorbetto_rose", 1)  # swirling frozen rose sorbetto!
					else:
						st.put_g(chx + dx, 19 + dy, chz + dz, &"pewter_silver", 1 if (dx >= 0 and dz >= 0) else 0)
	# Crank shaft & brass handle
	st.fill_box_g(Vector3i(chx, 32, chz), Vector3i(chx, 36, chz), &"iron_steel", 1)
	st.fill_box_g(Vector3i(chx, 36, chz), Vector3i(chx + 5, 36, chz), &"brass_gold", 1)
	st.fill_box_g(Vector3i(chx + 5, 36, chz), Vector3i(chx + 5, 39, chz), &"oak", 0)

	# 6. CENTERPIECE B: 3 Tall Crystal Pedestal Bowls Heaped with Saffron-Gold & Damask Rose-Pink Sorbetto!
	var bowls := [
		{"x": 66, "z": 56, "g": &"sorbetto_saffron", "h": 11},
		{"x": 77, "z": 52, "g": &"sorbetto_rose",    "h": 9},
		{"x": 82, "z": 60, "g": &"sorbetto_saffron", "h": 9},
	]
	for bw: Dictionary in bowls:
		var bx := int(bw["x"])
		var bz := int(bw["z"])
		var bg: StringName = bw["g"]
		var bh := int(bw["h"])
		# Gilded base + slender crystal stem + wide crystal coupe
		st.fill_box_g(Vector3i(bx - 2, 18, bz - 2), Vector3i(bx + 2, 18, bz + 2), &"brass_gold", 1)
		st.fill_box_g(Vector3i(bx, 19, bz), Vector3i(bx, 22, bz), &"ice_frost", 1)
		st.fill_box_g(Vector3i(bx - 3, 23, bz - 3), Vector3i(bx + 3, 24, bz + 3), &"ice_crystal", 1)
		# Heaped silky royal sorbetto dome (saffron gold / damask rose pink!)
		for dy in range(0, bh - 4):
			var sr := maxi(1, 3 - dy / 2)
			for dx in range(-sr, sr + 1):
				for dz in range(-sr, sr + 1):
					if dx * dx + dz * dz <= sr * sr:
						st.put_g(bx + dx, 25 + dy, bz + dz, bg, 1 if dy >= 2 else 0)
		st.put_g(bx, 25 + bh - 4, bz, &"rose_bloom", 1)  # petal garnish atop sorbetto!

	# 7. CENTERPIECE C: 2 Gilded Silver Grand-Cru Ice-Coolers Chilling ViticultureSim Bottles in Crushed Ice!
	for cl_x in [31, 101]:
		var cl_z := 58
		# Fluted white marble serving pedestal
		st.fill_box_g(Vector3i(cl_x - 4, 3, cl_z - 4), Vector3i(cl_x + 4, 15, cl_z + 4), &"marble_white", 0)
		st.fill_box_g(Vector3i(cl_x - 5, 16, cl_z - 5), Vector3i(cl_x + 5, 17, cl_z + 5), &"marble_rose", 1)
		# Gleaming Gilded Silver Wine-Cooler Urn packed with pale-turquoise crushed ice!
		for dy in range(0, 10):
			var r := 3 if dy < 3 else 4
			for dx in range(-r, r + 1):
				for dz in range(-r, r + 1):
					var d2 := dx * dx + dz * dz
					if d2 <= r * r:
						if d2 >= (r - 1) * (r - 1) or dy == 0:
							var is_gild := (dy == 0 or dy == 9)
							st.put_g(cl_x + dx, 18 + dy, cl_z + dz, &"brass_gold" if is_gild else &"silver_gilded", 1)
						else:
							st.put_g(cl_x + dx, 18 + dy, cl_z + dz, &"ice_turquoise" if (dy & 1) == 0 else &"ice_frost", 1)
		# 2 Dark Emerald Grand Cru Wine Bottles protruding obliquely/upright from crushed ice with crimson wax seals!
		st.fill_box_g(Vector3i(cl_x - 2, 24, cl_z - 1), Vector3i(cl_x - 1, 31, cl_z), &"wine_bottle", 1)
		st.fill_box_g(Vector3i(cl_x - 2, 32, cl_z - 1), Vector3i(cl_x - 1, 33, cl_z), &"wax_crimson", 0)
		st.fill_box_g(Vector3i(cl_x + 1, 25, cl_z), Vector3i(cl_x + 2, 32, cl_z + 1), &"wine_bottle", 0)
		st.fill_box_g(Vector3i(cl_x + 1, 33, cl_z), Vector3i(cl_x + 2, 34, cl_z + 1), &"wax_crimson", 1)

	# 8. Blooming Damask Rose Marble Urns Framing the Pavilion Entry!
	for urn_pt: Vector2i in [Vector2i(36, 90), Vector2i(96, 90), Vector2i(36, 28), Vector2i(96, 28)]:
		st.fill_box_g(Vector3i(urn_pt.x - 3, 3, urn_pt.y - 3), Vector3i(urn_pt.x + 3, 9, urn_pt.y + 3), &"marble_white", 0)
		st.fill_box_g(Vector3i(urn_pt.x - 4, 10, urn_pt.y - 4), Vector3i(urn_pt.x + 4, 12, urn_pt.y + 4), &"marble_rose", 1)
		for dy in range(0, 7):
			var br := 4 if dy < 4 else 2
			for dx in range(-br, br + 1):
				for dz in range(-br, br + 1):
					if dx * dx + dz * dz <= br * br:
						var is_rose := (((dx * 7 + dz * 11 + dy * 5) % 4) == 0) and dy >= 1
						st.put_g(urn_pt.x + dx, 13 + dy, urn_pt.y + dz, &"rose_bloom" if is_rose else &"summer_grass", 1 if is_rose else 0)

	# 9. Slender Mediterranean Garden Cypresses Framing Back Corners
	for cyp: Vector2i in [Vector2i(7, 10), Vector2i(124, 10)]:
		st.fill_timber_box(Vector3i(cyp.x, 1, cyp.y), Vector3i(cyp.x + 1, 10, cyp.y + 1), true, &"doak")
		for ly in range(8, 42):
			var cr := 3 if ly < 28 else (2 if ly < 36 else 1)
			for dx in range(-cr, cr + 1):
				for dz in range(-cr, cr + 1):
					if dx * dx + dz * dz <= cr * cr:
						st.put_g(cyp.x + dx, ly, cyp.y + dz, &"pine_winter", (ly + dx) & 1)

	# 10. Flanking Live HeraldryGenerator Royal Court Banners (§3.4 Matte!)
	var arms: Dictionary = st.plan.get("heraldry_arms", {})
	_stamp_wall_banner_z(st, 59, 22, 22, 14, 18, arms)

	st.door_world_pos = st.wp(66, 3, 96)
	st.walk_start_world = st.wp(66, 1, 106)
	st.walk_target_world = st.wp(66, 3, 76)
	st.walk_waypoints_world = [st.wp(66, 1, 106), st.wp(66, 3, 92), st.wp(66, 3, 76)]
	st.anchors = {
		"sorbetto_churn": st.wp(chx, 26, chz),
		"sorbetto_bowls": st.wp(66, 26, 56),
		"wine_cooler_left": st.wp(31, 24, 58),
		"wine_cooler_right": st.wp(101, 24, 58),
	}
	st.interactables = [
		{"kind": &"pewter_sorbetto_churn", "world_pos": st.wp(chx, 26, chz), "stand_pos": st.wp(chx, 3, 74)},
		{"kind": &"grand_cru_wine_cooler", "world_pos": st.wp(31, 24, 58), "stand_pos": st.wp(31, 3, 70)},
	]


# ===================================================================== 4-Way Cardinal Rotation & Deterministic SHA-256 Hash

static func _rot_local_pt(lp: Vector3i, canon_lot: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(0, 0, 1):
		return lp
	if facing == Vector3i(1, 0, 0):
		return Vector3i(lp.z, lp.y, canon_lot.x - 1 - lp.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(canon_lot.x - 1 - lp.x, lp.y, canon_lot.z - 1 - lp.z)
	# facing == Vector3i(-1, 0, 0)
	return Vector3i(canon_lot.z - 1 - lp.z, lp.y, lp.x)


static func _rot_world_pt(wp_src: Vector3i, s_origin: Vector3i, canon_lot: Vector3i, d_origin: Vector3i, facing: Vector3i) -> Vector3i:
	var lp := wp_src - s_origin
	var rl := _rot_local_pt(lp, canon_lot, facing)
	return d_origin + rl


static func _rot_dir(d: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(0, 0, 1):
		return d
	if facing == Vector3i(1, 0, 0):
		return Vector3i(d.z, d.y, -d.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(-d.x, d.y, -d.z)
	return Vector3i(-d.z, d.y, d.x)


static func _blit_and_transform(
	stage_vol: VoxelVolume,
	s_origin: Vector3i,
	canon_lot: Vector3i,
	dst: VoxelVolume,
	d_origin: Vector3i,
	dest_lot: Vector3i,
	facing: Vector3i,
	res: Dictionary
) -> Dictionary:
	var sdata := stage_vol.get_data()
	var ssz := stage_vol.get_size()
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

class _IceBuildState:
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
		@warning_ignore("integer_division")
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
					@warning_ignore("integer_division")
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

	func fill_ground_pad(surface_group := &"summer_grass") -> void:
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"summer_grass"
		var sub_g: StringName = &"earth_mound" if pal.groups.has(&"earth_mound") else &"dirt"
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if ly == -1:
						var p := wp(lx, ly, lz)
						put_w(p, pal.ppick(top_g, p.x, p.y, p.z, 6.0))
					else:
						put_g(lx, ly, lz, sub_g, 0)

	func add_light(world_pos: Vector3, kind := &"LANTERN", energy := 1.8, rng := 12.0) -> void:
		lights.append({"pos": world_pos, "kind": kind, "energy": energy, "range": rng})

	func finalize() -> Dictionary:
		var res := {
			"ok": true,
			"assembly_id": plan["assembly_id"],
			"biome": plan["biome"],
			"seed": int(plan["seed"]),
			"heraldry_blazon": String((plan.get("heraldry_arms", {}) as Dictionary).get("blazon", "")),
			"heraldry_rot_ok": bool(plan.get("heraldry_rot_ok", false)),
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
		res["hash"] = IcehouseVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
