class_name RoyalArmouryVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Royal Armourers, Proof-Tested Tournament Plate,
## Water-Powered Trip-Hammers, Acid-Etched Gilding & Ballistic Proving natively inside
## `game/crafting/armoury/` for REALM: Living World (`RealmGDX`).
##
## Exact 4 medieval armouring & ballistic proving voxel dioramas (1/16 m scale, 4-way cardinal facing):
##   1. `water_driven_trip_hammer_armoury`       — Heavy timber-and-stone forge powered by a rushing
##                                                 waterwheel cam-shaft lifting a massive iron helve
##                                                 Trip-Hammer over a glowing 860°C orange steel
##                                                 breastplate blank on an anvil block, twin leather
##                                                 bellows, warm linseed-oil quench trough & guild banner.
##   2. `crossbow_ballistic_proving_butt`        — Walled courtyard proving range with timber-framed
##                                                 sand-butt holding a mounted proof-marked Gothic
##                                                 breastplate (and pierced bog-iron fail sample),
##                                                 heavy cranked windlass arbalest on oak tripod bench,
##                                                 quiver of bodkin bolts & Guild Inspector's stamp table.
##   3. `gothic_plate_etching_and_gilding_bench` — Sunlit master armourer's finishing bench holding a
##                                                 fluted Gothic sallet & breastplate with gleaming
##                                                 fire-gilt trim and blued-steel channels, beeswax
##                                                 resist pots, copper acid-etching tray, burnishing
##                                                 irons & heraldic pattern drawings.
##   4. `royal_arsenal_and_armour_gallery`       — Vaulted stone castle gallery displaying three standing
##                                                 mannequins in full Gothic fluted, blued-and-gilt, and
##                                                 black-munitions plate harnesses flanked by racked
##                                                 poleaxes, halberds & live Royal Arsenal standards.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/interactable/light transforms
##   - Compact shared 8-bit `VoxelPalette` strictly < 255 entries (`<= 195`)
##   - Matte non-swaying cloth, banners, velvet, baize, vellum & ropes (`sway == 0.0`, `glow == false`,
##     `Surface.CLOTH`, roughness >= 0.85, metallic == 0.0 per STYLE_RULES §3.4)
##   - Live `HeraldryGenerator` armourer guild & Royal Arsenal standards (100% Rule-of-Tincture!)
##   - 100% deterministic via `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons).

const ALL_ASSEMBLIES: Array[StringName] = [
	&"water_driven_trip_hammer_armoury",
	&"crossbow_ballistic_proving_butt",
	&"gothic_plate_etching_and_gilding_bench",
	&"royal_arsenal_and_armour_gallery",
]

const LOT_SIZES := {
	&"water_driven_trip_hammer_armoury":       Vector3i(136, 84, 116),
	&"crossbow_ballistic_proving_butt":        Vector3i(132, 76, 116),
	&"gothic_plate_etching_and_gilding_bench": Vector3i(128, 76, 112),
	&"royal_arsenal_and_armour_gallery":       Vector3i(136, 88, 116),
}

const DEFAULT_BIOME := {
	&"water_driven_trip_hammer_armoury":       &"pine_upland",
	&"crossbow_ballistic_proving_butt":        &"temperate_meadow",
	&"gothic_plate_etching_and_gilding_bench": &"temperate_meadow",
	&"royal_arsenal_and_armour_gallery":       &"temperate_meadow",
}

const GROUND_PAD_DEPTH := 10

## STYLE_RULES §3.4 physical cloth parameters (verified alongside VoxelPalette.Surface.CLOTH).
const CLOTH_MIN_ROUGHNESS := 0.85
const CLOTH_METALLIC := 0.0

## All cloth, velvet, baize, vellum, rope & live HeraldryGenerator banner groups strictly audited!
const CLOTH_GROUPS: Array[StringName] = [
	&"canvas",
	&"linen",
	&"rope",
	&"rug",
	&"velvet_crimson",
	&"velvet_royal",
	&"baize_bench",
	&"vellum_draft",
	&"her_or",
	&"her_argent",
	&"her_gules",
	&"her_azure",
	&"her_vert",
	&"her_sable",
	&"her_purpure",
]

## Lean biome shade caps keeping the merged royal armoury palette strictly <= 195 / 255.
const _SHADE_CAPS := {
	&"grass": 2, &"path": 2, &"dirt": 2, &"sand": 1, &"soil": 2, &"pebble": 1,
	&"stone": 3, &"dstone": 3, &"ashlar": 3, &"cobble": 3, &"mortar": 1, &"found": 2,
	&"wood": 2, &"plank": 2, &"oak": 3, &"doak": 2, &"trunk": 1, &"bark": 1,
	&"iron": 2, &"dark": 1, &"plast": 2, &"whitewash": 2, &"brick": 2, &"slate": 2,
	&"tile": 2, &"moss": 1, &"leaf": 1, &"oakleaf": 1, &"tuft": 1,
	&"canvas": 2, &"linen": 2, &"rope": 2, &"rug": 2,
	&"lamp": 1, &"ember": 2,
}

## Curated Royal Armoury palette: mirror-bright Gothic fluted steel, royal heat-blued steel,
## black munitions plate, mercury fire-gilt gold, warm linseed oil, rushing mill-race water,
## incandescent 860°C forging steel, nitric acid tray, beeswax & STYLE_RULES §3.4 matte textiles.
const _ARMOURY_EXTRA_GROUPS := [
	# Matte Non-Swaying Cloth, Velvet, Green Baize & Heraldic Pattern Vellum (STRICT STYLE_RULES §3.4!)
	[&"velvet_crimson",  ["#8e1c22", "#ae2a32", "#681216"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"velvet_royal",    ["#1d3c74", "#2e5294", "#122850"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"baize_bench",     ["#245a3a", "#30724a", "#184228"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"vellum_draft",    ["#efe3c2", "#dfd0a8", "#cab88a"],            0.0, false, VoxelPalette.Surface.CLOTH],
	# Castle Ashlar, Vault Trim, Firebrick, Sand-Butt & Charcoal Forge Bed
	[&"castle_ashlar",   ["#ccc4b2", "#ded6c4", "#b4aa96", "#9e9482"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"vault_trim",      ["#e4dcc8", "#efe8d6", "#c6bca6"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"slate_roof",      ["#384050", "#485266", "#282e3a"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"firebrick",       ["#7e3426", "#984230", "#5c2218"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"sand_butt",       ["#d8ba80", "#c4a468", "#e6cb94"],            0.0, false, VoxelPalette.Surface.SOIL],
	[&"charcoal_bed",    ["#202226", "#30333a", "#14161a"],            0.0, false, VoxelPalette.Surface.SOIL],
	# Heavy Oak Helve, Walnut Arbalest/Bench, Ash Poleaxe Shafts, Oiled Leather Bellows & Beeswax
	[&"heavy_oak",       ["#6c4828", "#825a34", "#52361c"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"walnut_bench",    ["#4e3220", "#64422c", "#382214"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"ash_haft",        ["#c4a26c", "#d6b682", "#a48450"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"leather_bellows", ["#6a3c22", "#824c2c", "#4e2a16"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"beeswax",         ["#e8c85a", "#d4b242"],                       0.0, false, VoxelPalette.Surface.SKIN],
	# Armoury Metals: Mirror-Polished Gothic Steel, Royal Blued Steel, Black Munitions Iron, Wrought Iron, Fire-Gilt Gold, Brass, Copper
	[&"gothic_steel",    ["#d2dce8", "#eef4fa", "#9eb0c4", "#75889e"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"blued_steel",     ["#3c5678", "#54729a", "#263c58"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"munitions_iron",  ["#32363e", "#464c56", "#20232a"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"wrought_iron",    ["#282c34", "#3e4450", "#1a1d24"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"fire_gilt",       ["#f4cb46", "#ffe578", "#c89a1e"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",           ["#c89630", "#e2b44c", "#9a701c"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"copper_acid",     ["#b85c34", "#d47448", "#8c4020"],            0.0, false, VoxelPalette.Surface.METAL],
	# Mill-Race Water, Wheel Splash Foam, Warm Linseed-Oil Quench, Acid Mordant & Emissive Forge/860°C Glowing Steel (NEVER cloth!)
	[&"mill_water",      ["#327ca8", "#4ea0cc", "#245e84"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"water_foam",      ["#d4ecf8", "#b0d8ee"],                       0.0, false, VoxelPalette.Surface.GLASS],
	[&"linseed_oil",     ["#7a5418", "#9c6e24", "#583c10"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"acid_bath",       ["#769c54", "#94bc6e"],                       0.0, false, VoxelPalette.Surface.GLASS],
	[&"window_glass",    ["#d6e8f6", "#eef6fc"],                       0.0, false, VoxelPalette.Surface.GLASS],
	[&"glowing_steel",   ["#fff098", "#ff9c24", "#f24e10"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"forge_coals",     ["#fff6b8", "#ffa828", "#e03c0c"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"lantern_glow",    ["#ffe68c", "#ffc24c"],                       0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ASSEMBLIES:
		return sn
	return &"water_driven_trip_hammer_armoury"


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
## combining M4BiomeData masonry/timber ramps with curated Gothic steel, fire-gilt gold, blued steel,
## incandescent 860°C forging steel, linseed oil, mill water, all 7 live `HeraldryGenerator` tinctures
## & STYLE_RULES §3.4 matte non-swaying textiles.
static func armoury_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("royal_armoury_" + String(valid_b))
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
				# Enforce STYLE_RULES §3.4 strictly on every inherited cloth/rope group!
				entry[1] = 0.0
				entry[2] = false
				entry[3] = VoxelPalette.Surface.CLOTH
			dst_entries.append(entry)
			out_ids.append(dst_entries.size() - 1)
		if not out_ids.is_empty():
			compact.groups[gname] = out_ids

	for item: Array in _ARMOURY_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	# Register all 7 live HeraldryGenerator matte cloth tinctures (STYLE_RULES §3.4: sway == 0, glow == false, CLOTH)
	for t: String in HeraldryGenerator.ALL_TINCTURES:
		var tspec: Dictionary = HeraldryGenerator.TINCTURE_SPEC[t]
		var hg: StringName = tspec["palette_group"]
		if not compact.groups.has(hg):
			compact.register_group(
				hg,
				[String(tspec["hex"]), String(tspec["light"]), String(tspec["dark"])],
				0.0,
				false,
				VoxelPalette.Surface.CLOTH
			)

	# Guarantee essential fallback groups across every biome
	if not compact.groups.has(&"mortar"):
		compact.register_group(&"mortar", ["#524d46"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"ashlar"):
		compact.register_group(&"ashlar", ["#8c867c", "#7a746c", "#6c665e"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"dstone"):
		compact.register_group(&"dstone", ["#444240", "#54504c", "#363432"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"cobble"):
		compact.register_group(&"cobble", ["#605e5a", "#706c66", "#504e4a"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"oak"):
		compact.register_group(&"oak", ["#624830", "#503a26", "#402e1e"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"doak"):
		compact.register_group(&"doak", ["#3c2a1c", "#2e2016"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"plank"):
		compact.register_group(&"plank", ["#7a5634", "#6b4a2c"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"canvas"):
		compact.register_group(&"canvas", ["#d6cba8", "#c2b696"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"linen"):
		compact.register_group(&"linen", ["#eae0c6", "#d4c6a6"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rope"):
		compact.register_group(&"rope", ["#a89062", "#8e784e"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rug"):
		compact.register_group(&"rug", ["#882824", "#a23630"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"dirt"):
		compact.register_group(&"dirt", ["#5a4028", "#4a331e"], 0.0, false, VoxelPalette.Surface.SOIL)
	if not compact.groups.has(&"grass"):
		compact.register_group(&"grass", ["#4a7b32", "#5a8e3e"], 0.0, false, VoxelPalette.Surface.GRASS)

	prof.palette = compact
	return prof


## Audits every cloth, banner, velvet, baize, vellum & rope group in `pal` for strict STYLE_RULES §3.4 compliance.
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


## Pure deterministic planner for all 4 Royal Armoury & Ballistic Proving voxel dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"water_driven_trip_hammer_armoury"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 8301))), 8301)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(136, 84, 116))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	var lanterns_lit := bool(spec.get("lanterns_lit", ctx.get("lanterns_lit", true)))
	var forge_lit := bool(spec.get("forge_lit", ctx.get("forge_lit", true)))
	var arms_list: Array = []
	var raw_arms: Variant = spec.get("heraldry_arms", ctx.get("heraldry_arms", []))
	if raw_arms is Array:
		for av in (raw_arms as Array):
			if av is Dictionary:
				arms_list.append((av as Dictionary).duplicate(true))
	if arms_list.is_empty():
		arms_list = [
			HeraldryGenerator.generate_arms(p_seed, 83011, "forgefolk", {"charge": "anvil", "division": "chevron"}),
			HeraldryGenerator.generate_arms(p_seed, 83022, "imperial", {"charge": "crown", "division": "quarterly"}),
			HeraldryGenerator.generate_arms(p_seed, 83033, "hearthfolk", {"charge": "lion", "division": "per_pale"}),
		]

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
		"forge_lit": forge_lit,
		"heraldry_arms": arms_list,
		"data_dir": str(ctx.get("data_dir", "")),
	}


## Builds the planned royal armoury or proving diorama into `world` anchored at `origin`.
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
	var prof := armoury_profile(biome, &"", str(norm.get("data_dir", "")))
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
		var st := _ArmouryBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _ArmouryBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _ArmouryBuildState) -> void:
	match aid:
		&"water_driven_trip_hammer_armoury":
			_build_water_driven_trip_hammer_armoury(st)
		&"crossbow_ballistic_proving_butt":
			_build_crossbow_ballistic_proving_butt(st)
		&"gothic_plate_etching_and_gilding_bench":
			_build_gothic_plate_etching_and_gilding_bench(st)
		&"royal_arsenal_and_armour_gallery":
			_build_royal_arsenal_and_armour_gallery(st)


# ===================================================================== 1. water_driven_trip_hammer_armoury
# Heavy timber-and-stone forge powered by a rushing waterwheel cam-shaft lifting a massive iron
# helve Trip-Hammer over a glowing 860°C orange steel breastplate blank on an anvil block, twin
# leather bellows, warm linseed-oil quench trough & live HeraldryGenerator guild banner!

static func _build_water_driven_trip_hammer_armoury(st: _ArmouryBuildState) -> void:
	st.fill_ground_pad(&"cobble")
	var lit := bool(st.plan.get("lanterns_lit", true))
	var hot := bool(st.plan.get("forge_lit", true))
	var arms_arr: Array = st.plan.get("heraldry_arms", [])
	var guild_arms: Dictionary = arms_arr[0] if not arms_arr.is_empty() else {}

	# 1. Forged Flagstone Workshop Floor (x = 30..128, z = 12..106) & Sunken Stone Mill-Race Flume (x = 4..29, z = 4..112)
	for lz in range(4, 112):
		for lx in range(30, 128):
			var pat := ((lx / 6) + (lz / 6)) % 2
			st.put_g(lx, -1, lz, &"dstone" if pat == 0 else &"cobble", (lx + lz) % 3)

	# Stone Mill-Race Channel Walls & Rushing Water with Foam
	st.fill_box_g(Vector3i(4, -5, 4), Vector3i(29, -1, 112), &"dstone")
	st.fill_box_g(Vector3i(8, -4, 6), Vector3i(25, -1, 110), &"mill_water")
	for lz in range(8, 108):
		for lx in range(9, 25):
			var ripple := ((lx * 3 + lz * 5) % 11 == 0) or (lz >= 34 and lz <= 70 and (lx + lz) % 4 == 0)
			if ripple:
				st.put_g(lx, -1, lz, &"water_foam", (lx + lz) % 2)
	# Flume stone curb walls flanking the waterwheel
	st.fill_box_g(Vector3i(4, 0, 6), Vector3i(8, 12, 110), &"castle_ashlar")
	st.fill_box_g(Vector3i(25, 0, 6), Vector3i(30, 14, 110), &"castle_ashlar")
	# Overhead wooden head-race launder chute feeding water onto the breastshot wheel top (z = 6..38)!
	st.fill_box_g(Vector3i(8, 0, 6), Vector3i(25, 22, 14), &"castle_ashlar")
	st.fill_timber_box(Vector3i(10, 22, 10), Vector3i(23, 28, 36), false, &"heavy_oak")
	st.fill_box_g(Vector3i(12, 24, 10), Vector3i(21, 28, 36), &"air_clear")
	st.fill_box_g(Vector3i(12, 23, 10), Vector3i(21, 26, 37), &"mill_water")
	# Cascading waterfall curtain from launder into wheel buckets (z = 36..39, y = 0..26, grounded!)
	for wy in range(0, 26):
		for wx in range(13, 21):
			st.put_g(wx, wy, 37, &"mill_water" if (wx + wy) % 3 != 0 else &"water_foam", wy % 2)

	# 2. Cutaway Stone North & East Forge Walls + Heavy Timber Roof Trusses (Open South/West view!)
	st.fill_box_g(Vector3i(28, 0, 10), Vector3i(128, 69, 15), &"castle_ashlar")
	st.fill_box_g(Vector3i(122, 0, 10), Vector3i(128, 52, 54), &"castle_ashlar")
	st.fill_box_g(Vector3i(122, 0, 54), Vector3i(128, 30, 92), &"castle_ashlar")  # Cutaway East parapet for dramatic sightline!
	st.fill_box_g(Vector3i(121, 30, 54), Vector3i(128, 32, 92), &"vault_trim")
	# Stone Quoin Pilasters & Wainscot Ledge
	for px: int in [30, 58, 86, 122]:
		st.fill_box_g(Vector3i(px, 0, 15), Vector3i(px + 3, 56, 17), &"vault_trim")
	# Mounted Armourer's Tongs, Swage Hammers & Finished Gothic Breastplate Trophy on East Wall (`x = 121, z = 58..86`)!
	st.fill_timber_box(Vector3i(120, 18, 58), Vector3i(121, 20, 86), false, &"walnut_bench")
	for tz: int in [61, 66, 71]:
		st.fill_box_g(Vector3i(120, 10, tz), Vector3i(121, 24, tz), &"wrought_iron", 0)
		st.fill_box_g(Vector3i(119, 21, tz - 1), Vector3i(121, 24, tz + 1), &"gothic_steel", 2)
	# Trophy Fluted Breastplate mounted on East Wall (`z = 76..84`)
	st.fill_box_g(Vector3i(120, 13, 76), Vector3i(121, 26, 84), &"gothic_steel", 0)
	st.fill_box_g(Vector3i(119, 15, 78), Vector3i(120, 24, 82), &"blued_steel", 1)
	st.put_g(119, 22, 80, &"fire_gilt", 0)
	# Arched Industrial Clerestory Window in North Wall (x = 40..54, y = 24..42)
	for lx in range(40, 55):
		var rise := _pointed_arch_rise(lx, 47, 8, 6)
		for ly in range(24, 38 + rise):
			st.fill_box_g(Vector3i(lx, ly, 11), Vector3i(lx, ly, 15), &"window_glass", 0)
			if lx == 47 or ly == 31:
				st.fill_box_g(Vector3i(lx, ly, 11), Vector3i(lx, ly, 15), &"wrought_iron", 0)
	# Heavy Timber Wall Posts & Rear Half-Gable Slate Roof (open front cutaway so Trip-Hammer & Anvil shine!)
	st.fill_timber_box(Vector3i(30, 0, 90), Vector3i(34, 48, 94), true, &"heavy_oak")
	st.fill_timber_box(Vector3i(122, 32, 90), Vector3i(126, 48, 94), true, &"heavy_oak")
	st.fill_timber_box(Vector3i(30, 48, 14), Vector3i(126, 52, 18), false, &"heavy_oak")
	st.fill_timber_box(Vector3i(30, 46, 50), Vector3i(126, 50, 54), false, &"heavy_oak")
	st.fill_timber_box(Vector3i(30, 46, 14), Vector3i(34, 50, 94), false, &"heavy_oak")
	st.fill_timber_box(Vector3i(122, 46, 14), Vector3i(126, 50, 94), false, &"heavy_oak")
	# Rear pitched slate canopy covering z = 10..52 solidly supported by North wall, East gable & beam!
	for step_z in range(0, 43):
		var lz := 10 + step_z
		var ry := 49 + (42 - step_z) / 2
		st.fill_box_g(Vector3i(28, ry, lz), Vector3i(128, ry + 2, lz), &"slate_roof")
		st.fill_box_g(Vector3i(122, 50, lz), Vector3i(128, ry, lz), &"castle_ashlar")
		if step_z == 0 or step_z == 42:
			st.fill_box_g(Vector3i(28, ry + 2, lz), Vector3i(128, ry + 3, lz), &"vault_trim")

	# 3. MASSIVE BREASTSHOT WATERWHEEL (Center x = 16, y = 18, z = 54, radius = 17 voxels!)
	var wx_c := 16
	var wy_c := 18
	var wz_c := 54
	# Grounded stone wheel-journal bearings on both banks supporting the main horizontal axle
	st.fill_box_g(Vector3i(5, 0, wz_c - 3), Vector3i(9, wy_c + 2, wz_c + 3), &"castle_ashlar")
	st.fill_box_g(Vector3i(25, 0, wz_c - 3), Vector3i(31, wy_c + 2, wz_c + 3), &"castle_ashlar")
	st.fill_box_g(Vector3i(26, wy_c - 2, wz_c - 2), Vector3i(30, wy_c + 2, wz_c + 2), &"wrought_iron")
	# Main Heavy Oak Cam-Shaft Axle (x = 7..56, y = 17..19, z = 53..55) — iron-hooped!
	st.fill_timber_box(Vector3i(7, wy_c - 1, wz_c - 1), Vector3i(56, wy_c + 1, wz_c + 1), false, &"heavy_oak")
	st.fill_box_g(Vector3i(53, 0, wz_c - 3), Vector3i(57, wy_c + 2, wz_c + 3), &"heavy_oak")  # East journal oak stanchion
	st.fill_box_g(Vector3i(53, wy_c - 2, wz_c - 2), Vector3i(57, wy_c + 2, wz_c + 2), &"wrought_iron")

	# Sculpt solid 6-connected Double-Rim Waterwheel with 12 Wooden Paddles & Iron Tire Bands!
	var r_out := 17
	var r_in := 13
	for dy in range(-r_out, r_out + 1):
		for dz in range(-r_out, r_out + 1):
			var d2 := dy * dy + dz * dz
			if d2 <= r_out * r_out and d2 >= r_in * r_in:
				# Outer & inner wooden shroud cheeks (x = 11..12 and x = 20..21)
				var is_band := d2 >= (r_out - 1) * (r_out - 1)
				var mat: StringName = &"wrought_iron" if is_band else &"heavy_oak"
				st.put_g(11, wy_c + dy, wz_c + dz, mat, 0)
				st.put_g(12, wy_c + dy, wz_c + dz, &"heavy_oak", 1)
				st.put_g(20, wy_c + dy, wz_c + dz, &"heavy_oak", 1)
				st.put_g(21, wy_c + dy, wz_c + dz, mat, 0)
				# Bucket paddles spanning x = 13..19 every 30 degrees (cardinal + diagonal spokes!)
				if absi(dy) <= 1 or absi(dz) <= 1 or absi(absi(dy) - absi(dz)) <= 1:
					st.fill_box_g(Vector3i(13, wy_c + dy, wz_c + dz), Vector3i(19, wy_c + dy, wz_c + dz), &"oak")
	# 8 Heavy Radial Wheel Spokes linking Axle Hub -> Both Shrouds (100% 6-connected!)
	for rx: int in [12, 20]:
		st.line6_g(Vector3i(rx, wy_c - r_in, wz_c), Vector3i(rx, wy_c + r_in, wz_c), &"heavy_oak", 0)
		st.line6_g(Vector3i(rx, wy_c, wz_c - r_in), Vector3i(rx, wy_c, wz_c + r_in), &"heavy_oak", 0)
		st.line6_g(Vector3i(rx, wy_c - 10, wz_c - 10), Vector3i(rx, wy_c + 10, wz_c + 10), &"heavy_oak", 1)
		st.line6_g(Vector3i(rx, wy_c - 10, wz_c + 10), Vector3i(rx, wy_c + 10, wz_c - 10), &"heavy_oak", 1)
	# Heavy Iron Cam-Drum & 4 Protruding Iron Wiper Cams on the Cam-Shaft (x = 40..48)!
	st.fill_box_g(Vector3i(40, wy_c - 3, wz_c - 3), Vector3i(48, wy_c + 3, wz_c + 3), &"wrought_iron")
	st.fill_box_g(Vector3i(42, wy_c + 3, wz_c - 1), Vector3i(46, wy_c + 7, wz_c + 1), &"brass")
	st.fill_box_g(Vector3i(42, wy_c - 7, wz_c - 1), Vector3i(46, wy_c - 3, wz_c + 1), &"brass")
	st.fill_box_g(Vector3i(42, wy_c - 1, wz_c + 3), Vector3i(46, wy_c + 1, wz_c + 7), &"brass")
	st.fill_box_g(Vector3i(42, wy_c - 1, wz_c - 7), Vector3i(46, wy_c + 1, wz_c - 3), &"brass")

	# 4. COLOSSAL WATER-DRIVEN HELVE TRIP-HAMMER & ANVIL WITH GLOWING 860°C STEEL BREASTPLATE BLANK!
	# Twin Massive Oak Fulcrum Hurst-Frame Posts (x = 42..46, z = 64..70)
	st.fill_timber_box(Vector3i(39, 0, 64), Vector3i(43, 34, 68), true, &"heavy_oak")
	st.fill_timber_box(Vector3i(47, 0, 64), Vector3i(51, 34, 68), true, &"heavy_oak")
	st.fill_timber_box(Vector3i(38, 32, 63), Vector3i(52, 36, 69), false, &"heavy_oak")
	st.fill_box_g(Vector3i(38, 20, 65), Vector3i(52, 25, 67), &"wrought_iron")  # Iron trunnion pivot pin!
	# Heavy Oak Helve Beam tilted upward at strike-ready angle: cam tail (z = 54, y = 21) -> fulcrum (z = 66, y = 25) -> raised Hammerhead (z = 82, y = 30)!
	for dz in range(0, 31):
		var hz := 54 + dz
		var hy := 21 + (dz * 10) / 30
		st.fill_box_g(Vector3i(44, hy, hz), Vector3i(46, hy + 3, hz), &"heavy_oak")
		if dz == 0 or dz == 12 or dz == 28:
			st.fill_box_g(Vector3i(43, hy - 1, hz), Vector3i(47, hy + 4, hz), &"wrought_iron")  # Iron binding collars
	# Colossal Forged Iron Trip-Hammer Head (x = 42..48, y = 25..36, z = 79..86) poised cleanly 7 voxels above the glowing steel plate!
	st.fill_box_g(Vector3i(42, 26, 79), Vector3i(48, 35, 86), &"wrought_iron")
	st.fill_box_g(Vector3i(43, 24, 80), Vector3i(47, 26, 85), &"gothic_steel", 1)  # Bright hardened steel striking face!
	st.fill_box_g(Vector3i(44, 35, 81), Vector3i(46, 37, 84), &"fire_gilt")        # Gilded top wedge key

	# Massive Iron-Hooped Oak Anvil Stump & Horned Royal Armourer's Anvil (centered x = 45, z = 82)
	st.fill_timber_box(Vector3i(39, 0, 76), Vector3i(51, 9, 88), true, &"heavy_oak")
	st.fill_box_g(Vector3i(38, 3, 76), Vector3i(52, 4, 88), &"wrought_iron")
	st.fill_box_g(Vector3i(38, 7, 76), Vector3i(52, 8, 88), &"wrought_iron")
	# Horned Anvil Body (y = 10..15)
	st.fill_box_g(Vector3i(41, 10, 79), Vector3i(49, 12, 85), &"wrought_iron")
	st.fill_box_g(Vector3i(42, 12, 80), Vector3i(48, 13, 84), &"wrought_iron")
	st.fill_box_g(Vector3i(40, 14, 78), Vector3i(52, 15, 86), &"munitions_iron")
	st.fill_box_g(Vector3i(52, 14, 80), Vector3i(56, 15, 84), &"munitions_iron")  # Tapered bick/horn
	st.fill_box_g(Vector3i(56, 14, 81), Vector3i(58, 15, 83), &"gothic_steel", 3)
	# GLOWING 860°C INCANDESCENT ORANGE STEEL BREASTPLATE BLANK UNDER THE TRIP-HAMMER (y = 16..17)!
	var blank_g: StringName = &"glowing_steel" if hot else &"gothic_steel"
	st.fill_box_g(Vector3i(42, 16, 79), Vector3i(49, 17, 85), blank_g, 1)
	st.fill_box_g(Vector3i(44, 17, 80), Vector3i(47, 18, 84), blank_g, 0)          # Raised central breast ridge!
	# Long Iron Forging Tongs gripping the blank and resting on a side iron rest
	st.line6_g(Vector3i(49, 16, 82), Vector3i(62, 14, 88), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(60, 0, 86), Vector3i(63, 14, 90), &"heavy_oak")
	if hot:
		st.add_light(Vector3(st.wp(46, 19, 82)), &"FORGE_GLOW", 3.1, 14.0)

	# 5. STONE REHEATING HEARTH, HOODED CHIMNEY & TWIN LEATHER BELLOWS (East Wing: x = 76..118, z = 18..52)
	st.fill_box_g(Vector3i(78, 0, 20), Vector3i(110, 14, 44), &"firebrick")
	st.fill_box_g(Vector3i(77, 14, 19), Vector3i(111, 15, 45), &"castle_ashlar")
	# Recessed Roaring Charcoal Firebox & Glowing Crucible Steel Billets
	st.fill_box_g(Vector3i(84, 12, 26), Vector3i(104, 15, 39), &"charcoal_bed")
	if hot:
		st.fill_box_g(Vector3i(86, 14, 28), Vector3i(102, 16, 37), &"forge_coals")
		st.fill_box_g(Vector3i(89, 16, 30), Vector3i(99, 18, 35), &"glowing_steel", 0)
		st.add_light(Vector3(st.wp(94, 21, 33)), &"FORGE_HEARTH", 3.4, 17.0)
	# Stepped Masonry Smoke Hood & Tall Brick Chimney Stack (rising cleanly through roof to y = 78!)
	st.fill_box_g(Vector3i(78, 16, 20), Vector3i(81, 30, 24), &"castle_ashlar")
	st.fill_box_g(Vector3i(107, 16, 20), Vector3i(110, 30, 24), &"castle_ashlar")
	st.fill_box_g(Vector3i(78, 16, 40), Vector3i(81, 30, 44), &"castle_ashlar")
	st.fill_box_g(Vector3i(107, 16, 40), Vector3i(110, 30, 44), &"castle_ashlar")
	for step_h in range(0, 12):
		var inset := mini(8, step_h)
		st.fill_box_g(
			Vector3i(78 + inset, 30 + step_h, 20 + inset / 2),
			Vector3i(110 - inset, 30 + step_h, 44 - inset),
			&"castle_ashlar"
		)
	st.fill_box_g(Vector3i(86, 42, 22), Vector3i(102, 76, 34), &"firebrick")
	st.fill_box_g(Vector3i(85, 76, 21), Vector3i(103, 78, 35), &"vault_trim")

	# Twin Giant Ribbed Leather Great-Bellows (x = 110..120, z = 24..46) with Brass Tuyere & Rocker Pole!
	st.fill_timber_box(Vector3i(111, 0, 26), Vector3i(119, 12, 42), true, &"heavy_oak")
	for bz in [28, 37]:
		st.fill_box_g(Vector3i(111, 13, bz), Vector3i(119, 19, bz + 5), &"leather_bellows")
		st.fill_box_g(Vector3i(111, 13, bz), Vector3i(119, 13, bz + 5), &"heavy_oak")
		st.fill_box_g(Vector3i(111, 20, bz), Vector3i(119, 20, bz + 5), &"heavy_oak")
		st.fill_box_g(Vector3i(108, 15, bz + 2), Vector3i(111, 16, bz + 3), &"brass")  # Brass tuyere nozzle!
	st.line6_g(Vector3i(115, 20, 35), Vector3i(115, 36, 48), &"heavy_oak", 0)
	st.line6_g(Vector3i(115, 36, 48), Vector3i(122, 36, 48), &"wrought_iron", 0)

	# 6. WARM LINSEED-OIL QUENCH TROUGH & CRUCIBLE STEEL BILLET RACK (South-East: x = 76..114, z = 62..94)
	# Heavy Iron-Banded Stone Oil-Quench Tank filled with Amber Linseed Oil (`linseed_oil`)
	st.fill_box_g(Vector3i(78, 0, 62), Vector3i(106, 12, 78), &"dstone")
	st.fill_box_g(Vector3i(81, 4, 65), Vector3i(103, 12, 75), &"air_clear")
	st.fill_box_g(Vector3i(81, 4, 65), Vector3i(103, 10, 75), &"linseed_oil")
	st.fill_box_g(Vector3i(78, 11, 62), Vector3i(106, 12, 63), &"wrought_iron")
	st.fill_box_g(Vector3i(78, 11, 77), Vector3i(106, 12, 78), &"wrought_iron")
	# Small Warning Water-Quench Oak Barrel beside it (`mill_water` surface)
	st.fill_timber_box(Vector3i(110, 0, 64), Vector3i(118, 12, 72), true, &"heavy_oak")
	st.fill_box_g(Vector3i(110, 4, 64), Vector3i(118, 4, 72), &"wrought_iron")
	st.fill_box_g(Vector3i(110, 9, 64), Vector3i(118, 9, 72), &"wrought_iron")
	st.fill_box_g(Vector3i(112, 11, 66), Vector3i(116, 12, 70), &"mill_water")

	# Stacked Crucible-Steel Billets & Freshly Hammered Fluted Plate Sheets on Oak Bench (x = 76..106, z = 84..96)
	st.fill_timber_box(Vector3i(76, 0, 84), Vector3i(106, 10, 96), false, &"walnut_bench")
	st.fill_box_g(Vector3i(79, 0, 86), Vector3i(103, 7, 94), &"air_clear")
	for bi in range(4):
		st.fill_box_g(Vector3i(79 + bi * 6, 11, 86), Vector3i(83 + bi * 6, 13, 94), &"gothic_steel", bi % 2)
	# Finished Proof-Ready Gothic Breastplate resting upright on bench right side!
	st.fill_box_g(Vector3i(100, 11, 87), Vector3i(105, 19, 93), &"gothic_steel", 1)
	st.fill_box_g(Vector3i(101, 13, 86), Vector3i(104, 17, 86), &"blued_steel", 1)
	st.put_g(102, 17, 94, &"fire_gilt", 0)

	# 7. Live HeraldryGenerator Royal Armourer Guild Banner hung prominently below North beam + Hanging Iron Lanterns
	_build_wall_heraldic_banner(st, 66, 38, 15, guild_arms)
	_build_hanging_lantern(st, 58, 46, 52, lit)
	_build_hanging_lantern(st, 94, 46, 52, lit)

	st.door_world_pos = st.wp(68, 0, 108)
	st.door_facing = Vector3i(0, 0, 1)
	st.walk_start_world = st.wp(68, 0, 108)
	st.walk_target_world = st.wp(66, 0, 74)
	st.walk_waypoints_world = [st.wp(68, 0, 108), st.wp(66, 0, 74)]
	st.anchors["waterwheel"] = st.wp(16, 18, 54)
	st.anchors["trip_hammer"] = st.wp(45, 25, 82)
	st.anchors["anvil_glowing_plate"] = st.wp(45, 16, 82)
	st.anchors["oil_quench_trough"] = st.wp(92, 10, 70)
	st.anchors["reheating_hearth"] = st.wp(94, 16, 33)
	st.interactables.append({"id": &"operate_trip_hammer", "world_pos": st.wp(45, 17, 82), "stand_pos": st.wp(56, 0, 90)})
	st.interactables.append({"id": &"quench_linseed_oil", "world_pos": st.wp(92, 10, 70), "stand_pos": st.wp(92, 0, 82)})


# ===================================================================== 2. crossbow_ballistic_proving_butt
# Walled courtyard proving range with timber-framed sand-butt holding a mounted proof-marked
# steel breastplate target (plus a punctured bog-iron reject!), heavy cranked windlass arbalest
# mounted on an oak tripod bench, quiver of steel bodkin bolts & Guild Inspector's proof-stamp table!

static func _build_crossbow_ballistic_proving_butt(st: _ArmouryBuildState) -> void:
	st.fill_ground_pad(&"cobble")
	var lit := bool(st.plan.get("lanterns_lit", true))
	var arms_arr: Array = st.plan.get("heraldry_arms", [])
	var royal_arms: Dictionary = arms_arr[1] if arms_arr.size() > 1 else (arms_arr[0] if not arms_arr.is_empty() else {})

	# 1. Courtyard Flagstone Range Pavement & White-Stone Firing-Line Distance Markers (20 paces!)
	for lz in range(6, 110):
		for lx in range(6, 126):
			var is_lane := lz >= 44 and lz <= 82 and lx >= 24 and lx <= 108
			if is_lane and (lx == 38 or lx == 56 or lx == 74):
				st.put_g(lx, -1, lz, &"vault_trim", 0)  # Calibration distance lines across range!
			elif is_lane:
				st.put_g(lx, -1, lz, &"cobble", (lx + lz) % 3)
			else:
				st.put_g(lx, -1, lz, &"dstone" if ((lx / 6 + lz / 6) % 2 == 0) else &"cobble", (lx + lz) % 3)

	# 2. Crenellated Castle Proving Courtyard Back Wall (North z = 8..16) & West Wall (x = 6..12)
	st.fill_box_g(Vector3i(6, 0, 8), Vector3i(126, 44, 15), &"castle_ashlar")
	st.fill_box_g(Vector3i(6, 0, 8), Vector3i(13, 36, 98), &"castle_ashlar")
	# Stone Crenellations / Merlons along the North Proving Wall
	for mx in range(8, 122, 12):
		st.fill_box_g(Vector3i(mx, 44, 8), Vector3i(mx + 6, 50, 15), &"castle_ashlar")
		st.fill_box_g(Vector3i(mx, 50, 8), Vector3i(mx + 6, 51, 15), &"vault_trim")
	# Low Guard Parapet Framing South-East & South-West Corners
	st.fill_box_g(Vector3i(6, 0, 98), Vector3i(32, 10, 104), &"castle_ashlar")
	st.fill_box_g(Vector3i(98, 0, 98), Vector3i(126, 10, 104), &"castle_ashlar")

	# 3. MASSIVE TIMBER-FRAMED BALLISTIC SAND-BUTT (East Wing: x = 94..124, z = 26..88, y = 0..46)
	# Thick Oak Crib Containment Frame + Bright Sunlit Golden Ballistic Sand-Butt Mound (`sand_butt`)!
	st.fill_timber_box(Vector3i(96, 0, 26), Vector3i(122, 36, 86), false, &"heavy_oak")
	st.fill_box_g(Vector3i(95, 2, 30), Vector3i(118, 34, 82), &"sand_butt")
	for step_s in range(0, 10):
		st.fill_box_g(Vector3i(91 + step_s, 0, 31), Vector3i(95, 2 + step_s * 3, 81), &"sand_butt")
	# Heavy Vertical Oak Framing Posts & Elevated Rain-Hood Roof letting sunlight illuminate both armour targets!
	for pz: int in [26, 56, 86]:
		st.fill_timber_box(Vector3i(93, 0, pz - 2), Vector3i(97, 48, pz + 2), true, &"heavy_oak")
		st.fill_timber_box(Vector3i(118, 0, pz - 2), Vector3i(122, 42, pz + 2), true, &"heavy_oak")
	for rx in range(91, 125):
		var ry := 49 - (rx - 91) / 4
		st.fill_box_g(Vector3i(rx, ry, 24), Vector3i(rx, ry + 2, 88), &"slate_roof")
	# Iron Butt-Frame Tie Brackets
	st.fill_box_g(Vector3i(92, 36, 26), Vector3i(98, 38, 86), &"wrought_iron")

	# 4. MOUNTED BALLISTIC PROOF TARGETS IN FRONT OF THE SAND-BUTT (Staggered cleanly so BOTH read clearly!)
	# TARGET A (HERO CENTER-SOUTH: x = 80..88, z = 58..72): PROOF-MARKED FLUTED GOTHIC STEEL BREASTPLATE!
	st.fill_box_g(Vector3i(79, 0, 59), Vector3i(87, 3, 71), &"dstone")
	st.fill_timber_box(Vector3i(82, 3, 63), Vector3i(84, 34, 67), true, &"heavy_oak")
	st.fill_timber_box(Vector3i(82, 25, 57), Vector3i(84, 27, 73), false, &"heavy_oak")  # Shoulder crossbar!
	# Sculpted Fluted Gothic Steel Breastplate facing West (-X) toward the Windlass Arbalest!
	for ly in range(13, 31):
		var half_w := 6 if (ly >= 18 and ly <= 27) else 5
		var bulge := 3 if (ly >= 18 and ly <= 26) else 2
		for dz in range(-half_w, half_w + 1):
			var flute := ((dz + 10) % 2 == 0)
			var bx := 82 - bulge + (1 if absi(dz) >= 4 else 0)
			st.fill_box_g(Vector3i(bx, ly, 65 + dz), Vector3i(82, ly, 65 + dz), &"gothic_steel", 1 if flute else 3)
	# Articulated Steel Tassets (waist plates, y = 9..13) & Blued Gorget Collar (y = 31..33)
	st.fill_box_g(Vector3i(80, 9, 61), Vector3i(83, 13, 69), &"gothic_steel", 2)
	st.fill_box_g(Vector3i(81, 31, 62), Vector3i(83, 33, 68), &"blued_steel", 1)
	# VISIBLE 140J ARBALEST PROOF-DENT + GUILD DOUBLE-CROWN STAMP ON UPPER CHEST!
	st.put_g(79, 23, 65, &"wrought_iron", 2)     # Deep dark certified proof-dent dimple
	st.put_g(79, 24, 65, &"fire_gilt", 0)        # Guild double-crown gold proof-stamp right beside dent!
	st.put_g(79, 24, 66, &"fire_gilt", 1)
	st.put_g(79, 22, 66, &"fire_gilt", 0)
	# Deflected Spent Bodkin Quarrel lying cleanly on the cobblestones below the breastplate!
	st.line6_g(Vector3i(66, 0, 66), Vector3i(75, 0, 70), &"ash_haft", 0)
	st.put_g(75, 0, 70, &"gothic_steel", 0)

	# TARGET B (NORTH SAMPLE: x = 76..84, z = 32..44): FAILED BOG-IRON MUNITIONS PLATE PUNCTURED BY BODKIN BOLT!
	st.fill_box_g(Vector3i(76, 0, 33), Vector3i(84, 3, 43), &"dstone")
	st.fill_timber_box(Vector3i(79, 3, 36), Vector3i(81, 31, 40), true, &"heavy_oak")
	st.fill_box_g(Vector3i(77, 13, 33), Vector3i(79, 29, 43), &"munitions_iron", 0)
	# Steel Bodkin Crossbow Quarrel PUNCTURED CLEANLY THROUGH the Bog-Iron chest!
	st.fill_box_g(Vector3i(66, 21, 38), Vector3i(84, 21, 38), &"ash_haft", 0)
	st.fill_box_g(Vector3i(81, 21, 38), Vector3i(85, 21, 38), &"gothic_steel", 1)  # Steel bodkin point emerging behind!
	st.fill_box_g(Vector3i(66, 20, 38), Vector3i(68, 22, 38), &"velvet_crimson", 1)  # Vivid crimson fletching vane (matte cloth!)

	# 5. HEAVY CRANKED WINDLASS ARBALEST MOUNTED ON OAK TRIPOD BENCH (West Firing Line: x = 22..52, z = 52..72)
	# Massive Grounded Oak Tripod Firing Rest (`y = 0..17`)
	st.fill_timber_box(Vector3i(24, 0, 54), Vector3i(28, 17, 58), true, &"heavy_oak")
	st.fill_timber_box(Vector3i(24, 0, 66), Vector3i(28, 17, 70), true, &"heavy_oak")
	st.fill_timber_box(Vector3i(44, 0, 60), Vector3i(48, 17, 64), true, &"heavy_oak")
	st.fill_timber_box(Vector3i(22, 16, 54), Vector3i(49, 18, 70), false, &"walnut_bench")
	st.fill_box_g(Vector3i(36, 18, 60), Vector3i(40, 21, 64), &"wrought_iron")   # Swivel cradle pivot
	# Walnut Arbalest Tiller Stock aimed directly East (+X) at Target A (`z = 61..63, x = 24..52, y = 21..23`)!
	st.fill_timber_box(Vector3i(24, 21, 61), Vector3i(50, 23, 63), false, &"walnut_bench")
	st.fill_box_g(Vector3i(24, 20, 61), Vector3i(29, 23, 63), &"walnut_bench", 2) # Butt stock shoulder rest
	st.fill_box_g(Vector3i(49, 21, 61), Vector3i(53, 23, 63), &"brass")           # Steel/brass foot stirrup mount
	st.fill_box_g(Vector3i(52, 19, 60), Vector3i(53, 24, 64), &"wrought_iron")    # Arbalest spanning stirrup!
	# Heavy Curved Steel Proving Prod Bow sweeping cleanly North & South (`z = 47..77`, `x = 42..50`)!
	st.line6_g(Vector3i(49, 22, 62), Vector3i(47, 22, 54), &"blued_steel", 0)
	st.line6_g(Vector3i(47, 22, 54), Vector3i(42, 22, 47), &"blued_steel", 1)
	st.line6_g(Vector3i(49, 22, 62), Vector3i(47, 22, 70), &"blued_steel", 0)
	st.line6_g(Vector3i(47, 22, 70), Vector3i(42, 22, 77), &"blued_steel", 1)
	st.fill_box_g(Vector3i(47, 21, 60), Vector3i(50, 24, 64), &"brass")           # Heavy brass prod bridle lashing
	# Taut Matte Linen Bowstring (`rope`, STYLE_RULES §3.4!) drawn back to the brass rolling nut (`x = 34, z = 62`)!
	st.line6_g(Vector3i(42, 22, 47), Vector3i(34, 23, 62), &"rope", 0)
	st.line6_g(Vector3i(42, 22, 77), Vector3i(34, 23, 62), &"rope", 0)
	st.put_g(34, 23, 62, &"brass", 1)
	# Twin Iron & Brass Windlass Crank Pulleys & Handles mounted at butt of stock (`x = 24..30`)!
	st.fill_box_g(Vector3i(25, 22, 58), Vector3i(29, 25, 60), &"wrought_iron")
	st.fill_box_g(Vector3i(25, 22, 64), Vector3i(29, 25, 66), &"wrought_iron")
	st.line6_g(Vector3i(27, 24, 58), Vector3i(27, 29, 56), &"brass", 0)
	st.line6_g(Vector3i(27, 24, 66), Vector3i(27, 19, 68), &"brass", 0)
	# Loaded Heavy Steel Bodkin Proof-Quarrel resting in the grooved tiller rail (`x = 35..51, y = 24, z = 62`)!
	st.fill_box_g(Vector3i(35, 24, 62), Vector3i(49, 24, 62), &"ash_haft", 0)
	st.fill_box_g(Vector3i(49, 24, 62), Vector3i(53, 24, 62), &"gothic_steel", 1)
	st.put_g(36, 25, 62, &"velvet_crimson", 0)

	# 6. GUILD PROOF-INSPECTOR'S STAMP TABLE & QUIVER OF BODKIN BOLTS (North-West: x = 22..60, z = 20..36)
	st.fill_timber_box(Vector3i(24, 0, 22), Vector3i(56, 13, 34), false, &"heavy_oak")
	st.fill_box_g(Vector3i(27, 0, 24), Vector3i(53, 10, 32), &"air_clear")
	# Matte Crimson Guild Cloth Runner (`velvet_crimson`, §3.4) draped across table top
	st.fill_box_g(Vector3i(25, 14, 23), Vector3i(55, 14, 33), &"velvet_crimson", 0)
	# Assay Ledger Scroll (`vellum_draft`), Brass Proof Calipers, Guild Double-Crown Iron Punches & Mallet
	st.fill_box_g(Vector3i(28, 15, 25), Vector3i(38, 15, 31), &"vellum_draft", 0)
	st.fill_box_g(Vector3i(41, 15, 25), Vector3i(46, 16, 29), &"fire_gilt", 0)     # Double-crown brass proof stamp box
	st.fill_box_g(Vector3i(49, 15, 26), Vector3i(53, 18, 28), &"wrought_iron", 0)  # Inspector's stamping hammer
	# Standing Leather Quiver Barrel bristling with 6 Steel-Tipped Bodkin Bolts (`x = 16..22, z = 44..50`)
	st.fill_box_g(Vector3i(16, 0, 44), Vector3i(22, 13, 50), &"leather_bellows")
	for qx: int in [17, 19, 21]:
		for qz: int in [45, 48]:
			st.fill_box_g(Vector3i(qx, 14, qz), Vector3i(qx, 21, qz), &"ash_haft", 0)
			st.put_g(qx, 22, qz, &"gothic_steel", 1)

	# 7. Live HeraldryGenerator Royal Proving Standard & Courtyard Torch Brazier Lanterns
	_build_wall_heraldic_banner(st, 66, 38, 15, royal_arms)
	_build_courtyard_brazier_post(st, 18, 86, lit)
	_build_courtyard_brazier_post(st, 74, 88, lit)

	st.door_world_pos = st.wp(64, 0, 108)
	st.door_facing = Vector3i(0, 0, 1)
	st.walk_start_world = st.wp(64, 0, 108)
	st.walk_target_world = st.wp(38, 0, 82)
	st.walk_waypoints_world = [st.wp(64, 0, 108), st.wp(38, 0, 82)]
	st.anchors["windlass_arbalest"] = st.wp(38, 22, 62)
	st.anchors["proof_target_cuirass"] = st.wp(82, 22, 61)
	st.anchors["failed_bog_iron_target"] = st.wp(82, 21, 40)
	st.anchors["inspector_stamp_table"] = st.wp(40, 15, 28)
	st.interactables.append({"id": &"fire_windlass_arbalest", "world_pos": st.wp(34, 22, 62), "stand_pos": st.wp(20, 0, 62)})
	st.interactables.append({"id": &"stamp_proof_mark", "world_pos": st.wp(43, 15, 28), "stand_pos": st.wp(43, 0, 40)})


# ===================================================================== 3. gothic_plate_etching_and_gilding_bench
# Sunlit master armourer's finishing bench holding a fluted Gothic sallet & breastplate with
# gleaming fire-gilt trim and blued-steel channels, beeswax resist pots, copper acid-etching
# tray, burnishing irons, gilding brazier & heraldic pattern drawings!

static func _build_gothic_plate_etching_and_gilding_bench(st: _ArmouryBuildState) -> void:
	st.fill_ground_pad(&"castle_ashlar")
	var lit := bool(st.plan.get("lanterns_lit", true))
	var hot := bool(st.plan.get("forge_lit", true))
	var arms_arr: Array = st.plan.get("heraldry_arms", [])
	var patron_arms: Dictionary = arms_arr[2] if arms_arr.size() > 2 else (arms_arr[0] if not arms_arr.is_empty() else {})

	# 1. Sunlit Atelier Checkered Limestone & Slate Pavement
	for lz in range(6, 106):
		for lx in range(6, 122):
			var chk := ((lx / 8) + (lz / 8)) % 2 == 0
			st.put_g(lx, -1, lz, &"castle_ashlar" if chk else &"dstone", (lx + lz) % 3)

	# 2. Cutaway Gothic North & West Atelier Walls with Tall Mullioned Studio Windows
	st.fill_box_g(Vector3i(8, 0, 10), Vector3i(120, 56, 15), &"castle_ashlar")
	st.fill_box_g(Vector3i(8, 0, 10), Vector3i(14, 52, 92), &"castle_ashlar")
	st.fill_box_g(Vector3i(8, 56, 10), Vector3i(120, 59, 16), &"vault_trim")
	# Twin Tall Gothic Studio Windows letting crisp daylight onto the gilding bench
	for wx_c: int in [34, 92]:
		for lx in range(wx_c - 9, wx_c + 10):
			var rise := _pointed_arch_rise(lx, wx_c, 10, 7)
			for ly in range(18, 40 + rise):
				st.fill_box_g(Vector3i(lx, ly, 11), Vector3i(lx, ly, 15), &"window_glass", 0)
				if lx == wx_c or ly == 28 or ly == 36:
					st.fill_box_g(Vector3i(lx, ly, 11), Vector3i(lx, ly, 15), &"vault_trim", 0)

	# 3. GRAND MASTER ARMOURER'S ETCHING & GILDING BENCH (Center: x = 22..106, z = 40..72, y = 0..17)
	st.fill_timber_box(Vector3i(24, 0, 42), Vector3i(104, 15, 70), false, &"walnut_bench")
	st.fill_box_g(Vector3i(28, 0, 44), Vector3i(100, 12, 68), &"air_clear")
	# Solid Lower Stretcher Shelf carrying jars & polishing cloths
	st.fill_timber_box(Vector3i(26, 4, 44), Vector3i(102, 5, 68), false, &"heavy_oak")
	# Matte Green Baize Working Cloth (`baize_bench`, STYLE_RULES §3.4!) over bench top
	st.fill_box_g(Vector3i(25, 16, 43), Vector3i(103, 16, 69), &"baize_bench", 0)

	# HERO PIECE A (Center-Left: x = 52..68, z = 48..62): FLUTED GOTHIC BREASTPLATE WITH BLUED CHANNELS & FIRE-GILT TRIM!
	st.fill_timber_box(Vector3i(58, 16, 53), Vector3i(62, 22, 57), true, &"heavy_oak")  # Armourer's T-stake post
	for ly in range(21, 37):
		var hw := 7 if (ly >= 25 and ly <= 34) else 5
		for dx in range(-hw, hw + 1):
			var is_flute := ((dx + 8) % 3 == 0)
			var is_gilt_edge := (ly == 21 or ly == 36 or absi(dx) == hw)
			var g: StringName = &"fire_gilt" if is_gilt_edge else (&"blued_steel" if is_flute else &"gothic_steel")
			st.fill_box_g(Vector3i(60 + dx, ly, 53), Vector3i(60 + dx, ly, 58), g, 0)
	# Etched Gold Sunburst Crest on breastplate chest!
	st.fill_box_g(Vector3i(59, 28, 59), Vector3i(61, 31, 59), &"fire_gilt", 1)

	# HERO PIECE B (Center-Right: x = 76..90, z = 48..62): GOTHIC SALLET HELMET ON CRIMSON VELVET CUSHION!
	st.fill_box_g(Vector3i(76, 17, 49), Vector3i(90, 19, 61), &"velvet_crimson", 0)
	# Swept-Tail Gothic Sallet Bowl (`gothic_steel` + `fire_gilt` brow band + dark visor eye-slit!)
	st.fill_box_g(Vector3i(78, 20, 50), Vector3i(88, 29, 60), &"gothic_steel", 1)
	st.fill_box_g(Vector3i(79, 30, 51), Vector3i(87, 32, 59), &"gothic_steel", 0)
	st.fill_box_g(Vector3i(82, 32, 52), Vector3i(84, 34, 58), &"fire_gilt", 0)  # Gilded Gothic comb ridge!
	st.fill_box_g(Vector3i(78, 23, 47), Vector3i(88, 25, 50), &"blued_steel", 1)  # Swept articulated lobster tail!
	st.fill_box_g(Vector3i(79, 25, 60), Vector3i(87, 26, 61), &"wrought_iron", 2) # Crisp horizontal eye-slit!
	st.fill_box_g(Vector3i(78, 27, 60), Vector3i(88, 27, 61), &"fire_gilt", 1)    # Fire-gilt brow fillet!

	# COPPER ACID-ETCHING TRAY, BEESWAX RESIST POTS, BURNISHERS & HERALDIC PATTERN SCROLLS (West Half of Bench)
	st.fill_box_g(Vector3i(28, 17, 46), Vector3i(46, 20, 58), &"copper_acid")
	st.fill_box_g(Vector3i(30, 18, 48), Vector3i(44, 20, 56), &"acid_bath")        # Nitric/vinegar mordant!
	st.fill_box_g(Vector3i(33, 19, 50), Vector3i(41, 20, 54), &"gothic_steel", 2)  # Immersed etched pauldrons!
	# Golden Beeswax Resist Pots & Burnishing Irons
	st.fill_box_g(Vector3i(28, 17, 61), Vector3i(32, 21, 65), &"brass")
	st.fill_box_g(Vector3i(29, 21, 62), Vector3i(31, 22, 64), &"beeswax")
	st.fill_box_g(Vector3i(35, 17, 61), Vector3i(39, 21, 65), &"brass")
	st.fill_box_g(Vector3i(36, 21, 62), Vector3i(38, 22, 64), &"beeswax", 1)
	# Matte Vellum Heraldic Etching Pattern Drawings (STYLE_RULES §3.4)
	st.fill_box_g(Vector3i(43, 17, 61), Vector3i(55, 17, 67), &"vellum_draft", 0)
	st.fill_box_g(Vector3i(93, 17, 50), Vector3i(101, 17, 64), &"vellum_draft", 0)
	st.line6_g(Vector3i(94, 18, 53), Vector3i(100, 18, 61), &"brass", 0)  # Engraving burin & agate burnisher

	# 4. FIRE-GILDING AMALGAM CHARCOAL BRAZIER (North-East: x = 98..116, z = 20..36)
	st.fill_box_g(Vector3i(100, 0, 20), Vector3i(116, 15, 34), &"firebrick")
	st.fill_box_g(Vector3i(103, 14, 23), Vector3i(113, 16, 31), &"forge_coals" if hot else &"charcoal_bed")
	st.fill_box_g(Vector3i(105, 16, 25), Vector3i(111, 17, 29), &"fire_gilt", 1)  # Gold amalgam crucible!
	if hot:
		st.add_light(Vector3(st.wp(108, 20, 27)), &"GILDING_BRAZIER", 2.4, 13.0)

	# 5. Live HeraldryGenerator Patron Arms Banner on North Wall + Hanging Atelier Lantern
	_build_wall_heraldic_banner(st, 64, 46, 15, patron_arms)
	st.fill_timber_box(Vector3i(14, 46, 52), Vector3i(116, 49, 55), false, &"heavy_oak")
	st.fill_timber_box(Vector3i(114, 0, 52), Vector3i(118, 49, 56), true, &"heavy_oak")
	_build_hanging_lantern(st, 64, 46, 54, lit)

	st.door_world_pos = st.wp(64, 0, 104)
	st.door_facing = Vector3i(0, 0, 1)
	st.walk_start_world = st.wp(64, 0, 104)
	st.walk_target_world = st.wp(64, 0, 80)
	st.walk_waypoints_world = [st.wp(64, 0, 104), st.wp(64, 0, 80)]
	st.anchors["gothic_breastplate"] = st.wp(60, 28, 56)
	st.anchors["gothic_sallet"] = st.wp(83, 25, 55)
	st.anchors["acid_etching_tray"] = st.wp(37, 19, 52)
	st.anchors["gilding_brazier"] = st.wp(108, 17, 27)
	st.interactables.append({"id": &"acid_etch_plate", "world_pos": st.wp(37, 19, 52), "stand_pos": st.wp(37, 0, 78)})
	st.interactables.append({"id": &"fire_gild_garniture", "world_pos": st.wp(60, 28, 56), "stand_pos": st.wp(60, 0, 78)})


# ===================================================================== 4. royal_arsenal_and_armour_gallery
# Vaulted stone castle gallery displaying THREE standing full-plate mannequins (Black-Munitions,
# Center Hero Blued-and-Fire-Gilt Gothic Tournament Garniture, Mirror-Polished Fluted Maximilian)
# flanked by racked Pattern-Welded Poleaxes, Royal Halberds & THREE live Royal Arsenal standards!

static func _build_royal_arsenal_and_armour_gallery(st: _ArmouryBuildState) -> void:
	st.fill_ground_pad(&"castle_ashlar")
	var lit := bool(st.plan.get("lanterns_lit", true))
	var arms_arr: Array = st.plan.get("heraldry_arms", [])
	var a0: Dictionary = arms_arr[0] if arms_arr.size() > 0 else {}
	var a1: Dictionary = arms_arr[1] if arms_arr.size() > 1 else a0
	var a2: Dictionary = arms_arr[2] if arms_arr.size() > 2 else a0

	# 1. Grand Royal Gallery Checkered Ashlar & Dark Slate Pavement + Crimson Carpet Runner
	for lz in range(4, 112):
		for lx in range(4, 132):
			var chk := ((lx / 8) + (lz / 8)) % 2 == 0
			st.put_g(lx, -1, lz, &"castle_ashlar" if chk else &"dstone", (lx + lz) % 3)
	# Matte Royal Crimson Gallery Carpet Runner leading up to the Armour Dais (STYLE_RULES §3.4!)
	for lz in range(62, 108):
		for lx in range(56, 81):
			var is_gold_border := (lx == 56 or lx == 57 or lx == 79 or lx == 80)
			st.put_g(lx, -1, lz, &"her_or" if is_gold_border else &"velvet_crimson", 0)

	# 2. Vaulted Gothic North Gallery Arcade Wall (z = 10..16, y = 0..76) & Flanking Side Piers
	st.fill_box_g(Vector3i(6, 0, 10), Vector3i(130, 74, 16), &"castle_ashlar")
	st.fill_box_g(Vector3i(6, 0, 10), Vector3i(13, 66, 98), &"castle_ashlar")
	st.fill_box_g(Vector3i(123, 0, 10), Vector3i(130, 66, 98), &"castle_ashlar")
	# 4 Gothic Ribbed Stone Columns & Pointed Vault Arches framing the 3 Mannequin Bays!
	var pier_xs := [16, 51, 85, 120]
	for px: int in pier_xs:
		st.fill_box_g(Vector3i(px - 3, 0, 16), Vector3i(px + 3, 68, 22), &"vault_trim")
		st.fill_box_g(Vector3i(px - 4, 0, 16), Vector3i(px + 4, 6, 23), &"dstone")  # Molded plinth
		st.fill_box_g(Vector3i(px - 4, 66, 15), Vector3i(px + 4, 70, 23), &"vault_trim")
	# Pointed Gothic Rib Arches spanning between each pair of gallery piers (y = 58..74)
	for bi in range(3):
		var x_l: int = pier_xs[bi]
		var x_r: int = pier_xs[bi + 1]
		var cx := (x_l + x_r) / 2
		var hspan := (x_r - x_l) / 2
		for lx in range(x_l, x_r + 1):
			var rise := _pointed_arch_rise(lx, cx, hspan, 14)
			st.fill_box_g(Vector3i(lx, 58 + rise, 16), Vector3i(lx, 74, 21), &"vault_trim")
	# Upper Vaulted Cornice & Overhead Cross-Ribs for Hanging Gallery Chandeliers
	st.fill_box_g(Vector3i(6, 74, 10), Vector3i(130, 79, 24), &"castle_ashlar")
	st.fill_box_g(Vector3i(6, 78, 10), Vector3i(130, 81, 25), &"vault_trim")
	# Two Overhead Transverse Stone Vault Ribs spanning West-to-East at z = 54 & z = 82 (100% grounded via side walls!)
	for rz: int in [54, 82]:
		st.fill_box_g(Vector3i(13, 0, rz - 2), Vector3i(17, 64, rz + 2), &"vault_trim")
		st.fill_box_g(Vector3i(119, 0, rz - 2), Vector3i(123, 64, rz + 2), &"vault_trim")
		for lx in range(13, 124):
			var rise := _pointed_arch_rise(lx, 68, 56, 14)
			st.fill_box_g(Vector3i(lx, 62 + rise, rz - 1), Vector3i(lx, 65 + rise, rz + 1), &"vault_trim")

	# 3. THREE LIVE `HeraldryGenerator` ROYAL ARSENAL STANDARDS HUNG HIGH IN THE 3 VAULTED BAYS!
	_build_wall_heraldic_banner(st, 34, 62, 16, a0)
	_build_wall_heraldic_banner(st, 68, 64, 16, a1)
	_build_wall_heraldic_banner(st, 102, 62, 16, a2)

	# 4. STEPPED ROYAL CRIMSON-CARPETED ARMOUR DAIS (x = 18..118, z = 24..60, y = 0..6)
	st.fill_box_g(Vector3i(18, 0, 24), Vector3i(118, 2, 60), &"vault_trim")
	st.fill_box_g(Vector3i(21, 3, 26), Vector3i(115, 5, 56), &"castle_ashlar")
	# Matte Royal Crimson & Gold-Trimmed Dais Carpet (STYLE_RULES §3.4!)
	st.fill_box_g(Vector3i(22, 6, 27), Vector3i(114, 6, 55), &"velvet_crimson", 0)
	st.fill_box_g(Vector3i(22, 6, 54), Vector3i(114, 6, 55), &"her_or", 0)
	# Central Elevated Hero Pedestal for the Blued-and-Fire-Gilt Tournament Garniture!
	st.fill_box_g(Vector3i(56, 6, 34), Vector3i(80, 9, 52), &"dstone")
	st.fill_box_g(Vector3i(58, 10, 36), Vector3i(78, 10, 50), &"velvet_royal", 0)

	# 5. THREE SCULPTED STANDING FULL-PLATE ARMOUR MANNEQUINS (100% 6-CONNECTED & GROUNDED!)
	# West Mannequin (`x = 34, z = 44, base_y = 7`): Black-Munitions Infantry Plate Harness!
	_build_standing_plate_mannequin(st, 34, 7, 44, &"munitions_iron", &"wrought_iron", &"brass", false, false)
	# Center Hero Mannequin (`x = 68, z = 43, base_y = 11`): ROYAL BLUED-AND-FIRE-GILT GOTHIC TOURNAMENT GARNITURE!
	_build_standing_plate_mannequin(st, 68, 11, 43, &"blued_steel", &"gothic_steel", &"fire_gilt", true, true)
	# East Mannequin (`x = 102, z = 44, base_y = 7`): MIRROR-POLISHED FLUTED GOTHIC FIELD HARNESS (crisp silver/steel contrast!)
	_build_standing_plate_mannequin(st, 102, 7, 44, &"gothic_steel", &"blued_steel", &"wrought_iron", true, false)

	# 6. FLANKING OAK WEAPON RACKS BRISTLING WITH PATTERN-WELDED POLEAXES & ROYAL HALBERDS!
	_build_polearm_weapon_rack(st, 20, 66, 94, true)   # West Rack (facing East into gallery)
	_build_polearm_weapon_rack(st, 116, 66, 94, false) # East Rack (facing West into gallery)

	# 7. Hanging Brass-and-Iron Gallery Lanterns anchored cleanly along flanking bays (ZERO banner obstruction!)
	var rib_y_26 := 62 + _pointed_arch_rise(26, 68, 56, 14)
	var rib_y_110 := 62 + _pointed_arch_rise(110, 68, 56, 14)
	_build_hanging_lantern(st, 26, rib_y_26, 54, lit)
	_build_hanging_lantern(st, 110, rib_y_110, 54, lit)
	_build_hanging_lantern(st, 26, rib_y_26, 82, lit)
	_build_hanging_lantern(st, 110, rib_y_110, 82, lit)

	st.door_world_pos = st.wp(68, 0, 108)
	st.door_facing = Vector3i(0, 0, 1)
	st.walk_start_world = st.wp(68, 0, 108)
	st.walk_target_world = st.wp(68, 0, 70)
	st.walk_waypoints_world = [st.wp(68, 0, 108), st.wp(68, 0, 70)]
	st.anchors["mannequin_munitions"] = st.wp(34, 24, 44)
	st.anchors["mannequin_royal_gilt"] = st.wp(68, 28, 43)
	st.anchors["mannequin_fluted_gothic"] = st.wp(102, 24, 44)
	st.anchors["polearm_rack_west"] = st.wp(20, 18, 80)
	st.anchors["polearm_rack_east"] = st.wp(116, 18, 80)
	st.interactables.append({"id": &"inspect_royal_garniture", "world_pos": st.wp(68, 26, 43), "stand_pos": st.wp(68, 0, 66)})
	st.interactables.append({"id": &"draw_pattern_poleaxe", "world_pos": st.wp(20, 18, 80), "stand_pos": st.wp(30, 0, 80)})


# ===================================================================== Sculpting Helpers (All Strictly 6-Connected!)

static func _pointed_arch_rise(coord: int, center: int, half_span: int, peak_rise: int) -> int:
	var dist := absi(coord - center)
	if dist >= half_span or half_span <= 0:
		return 0
	var frac := 1.0 - float(dist) / float(half_span)
	return roundi(pow(frac, 0.72) * float(peak_rise))


## Sculpts a heroic, unmistakably medieval standing Full-Plate Armour Mannequin (height ~34 voxels)
## anchored on a grounded walnut armour-stand plinth so every single voxel is 100% 6-connected!
static func _build_standing_plate_mannequin(
	st: _ArmouryBuildState,
	cx: int,
	base_y: int,
	cz: int,
	primary_g: StringName,
	flute_g: StringName,
	trim_g: StringName,
	with_proof_mark: bool,
	with_plume: bool
) -> void:
	# Carved Walnut Armour-Stand Plinth & Central Post
	st.fill_timber_box(Vector3i(cx - 7, base_y, cz - 5), Vector3i(cx + 7, base_y + 1, cz + 5), false, &"walnut_bench")
	st.fill_timber_box(Vector3i(cx - 1, base_y + 2, cz - 1), Vector3i(cx + 1, base_y + 28, cz + 1), true, &"heavy_oak")

	# Sabatons (pointed armoured Gothic feet), Greaves (shins), Poleyn (knee cops) & Cuisses (thighs) — Left & Right!
	for side: int in [-1, 1]:
		var lx := cx + side * 3
		# Sabaton boot resting directly on plinth (`base_y + 2..3`)
		st.fill_box_g(Vector3i(lx - 1, base_y + 2, cz - 1), Vector3i(lx + 1, base_y + 3, cz + 3), primary_g, 0)
		st.put_g(lx, base_y + 2, cz + 4, trim_g, 0)
		# Articulated Greave & Knee Poleyn (`base_y + 4..10`)
		st.fill_box_g(Vector3i(lx - 1, base_y + 4, cz - 1), Vector3i(lx + 1, base_y + 9, cz + 1), primary_g, 1)
		st.fill_box_g(Vector3i(lx - 1, base_y + 8, cz + 2), Vector3i(lx + 1, base_y + 9, cz + 2), trim_g, 0)  # Knee boss
		# Thigh Cuisse (`base_y + 10..15`) joining solidly to waist fauld
		st.fill_box_g(Vector3i(lx - 2, base_y + 10, cz - 2), Vector3i(lx + 1 if side < 0 else lx + 2, base_y + 14, cz + 2), primary_g, 0)

	# Articulated Waist Fauld & Fluted Tassets (`base_y + 14..18`)
	st.fill_box_g(Vector3i(cx - 5, base_y + 14, cz - 2), Vector3i(cx + 5, base_y + 17, cz + 3), primary_g, 1)
	st.fill_box_g(Vector3i(cx - 5, base_y + 14, cz + 3), Vector3i(cx + 5, base_y + 14, cz + 3), trim_g, 0)

	# Sculpted Globose / Fluted Gothic Breastplate & Backplate (`base_y + 18..28`)
	for dy in range(18, 29):
		var half_x := 6 if (dy >= 22 and dy <= 27) else 5
		var bulge_z := 4 if (dy >= 21 and dy <= 26) else 3
		for dx in range(-half_x, half_x + 1):
			var is_flute := ((dx + 8) % 2 == 0)
			var is_trim := (dy == 18 or dy == 28 or absi(dx) == half_x)
			var mg: StringName = trim_g if is_trim else (flute_g if is_flute else primary_g)
			st.fill_box_g(Vector3i(cx + dx, base_y + dy, cz - 2), Vector3i(cx + dx, base_y + dy, cz + bulge_z), mg, 0)
	# Visible Certified Crossbow Proof-Dent & Gold Crown Stamp on Upper-Left Chest!
	if with_proof_mark:
		st.put_g(cx - 2, base_y + 24, cz + 4, &"wrought_iron", 2)
		st.put_g(cx - 1, base_y + 24, cz + 4, &"fire_gilt", 1)
		st.put_g(cx - 1, base_y + 25, cz + 4, &"fire_gilt", 0)
	# Royal Lance-Rest Bracket on Right Chest
	st.fill_box_g(Vector3i(cx + 4, base_y + 23, cz + 4), Vector3i(cx + 5, base_y + 24, cz + 6), trim_g, 0)

	# Articulated Shoulder Pauldrons, Rerebraces, Vambraces & Gauntlets (`cx +- 7..9`)
	for side: int in [-1, 1]:
		var sx := cx + side * 7
		st.fill_box_g(Vector3i(sx - 1, base_y + 24, cz - 2), Vector3i(sx + 1, base_y + 28, cz + 3), primary_g, 0)
		st.fill_box_g(Vector3i(sx - 1, base_y + 28, cz - 2), Vector3i(sx + 1, base_y + 28, cz + 3), trim_g, 0)
		# Upper & Lower Arm Armour + Fingered Steel Gauntlets hanging cleanly alongside hips
		st.fill_box_g(Vector3i(sx, base_y + 16, cz - 1), Vector3i(sx + side, base_y + 24, cz + 1), primary_g, 1)
		st.fill_box_g(Vector3i(sx, base_y + 14, cz - 1), Vector3i(sx + side, base_y + 16, cz + 2), trim_g, 1)

	# Gorget Neck Collar & Sculpted Gothic Visored Armet / Sallet Helmet (`base_y + 29..36`)
	st.fill_box_g(Vector3i(cx - 2, base_y + 29, cz - 2), Vector3i(cx + 2, base_y + 30, cz + 2), trim_g, 0)
	st.fill_box_g(Vector3i(cx - 3, base_y + 31, cz - 2), Vector3i(cx + 3, base_y + 36, cz + 3), primary_g, 0)
	st.fill_box_g(Vector3i(cx - 2, base_y + 37, cz - 1), Vector3i(cx + 2, base_y + 37, cz + 2), primary_g, 1)
	# Crisp Pointed Visor & Dark Eye-Slit facing South (+Z)
	st.fill_box_g(Vector3i(cx - 2, base_y + 32, cz + 4), Vector3i(cx + 2, base_y + 34, cz + 4), flute_g, 0)
	st.fill_box_g(Vector3i(cx - 2, base_y + 35, cz + 4), Vector3i(cx + 2, base_y + 35, cz + 4), &"wrought_iron", 2)
	st.fill_box_g(Vector3i(cx - 1, base_y + 37, cz - 2), Vector3i(cx + 1, base_y + 38, cz + 3), trim_g, 0)
	# Hero Royal Tournament Plume (matte non-swaying velvet cloth per STYLE_RULES §3.4!)
	if with_plume:
		st.fill_box_g(Vector3i(cx - 1, base_y + 38, cz - 2), Vector3i(cx + 1, base_y + 42, cz + 1), &"velvet_crimson", 1)
		st.fill_box_g(Vector3i(cx - 1, base_y + 36, cz - 5), Vector3i(cx + 1, base_y + 40, cz - 2), &"her_or", 0)


## Builds a grounded Oak Polearm Rack holding 5 sculpted Pattern-Welded Poleaxes & Royal Halberds!
static func _build_polearm_weapon_rack(st: _ArmouryBuildState, cx: int, z0: int, z1: int, face_east: bool) -> void:
	var dir_x := 1 if face_east else -1
	st.fill_timber_box(Vector3i(cx - 3, 0, z0), Vector3i(cx + 3, 2, z1), false, &"walnut_bench")
	st.fill_timber_box(Vector3i(cx - 2, 2, z0), Vector3i(cx + 2, 20, z0 + 2), true, &"heavy_oak")
	st.fill_timber_box(Vector3i(cx - 2, 2, z1 - 2), Vector3i(cx + 2, 20, z1), true, &"heavy_oak")
	st.fill_timber_box(Vector3i(cx - 1, 16, z0), Vector3i(cx + 1, 18, z1), false, &"heavy_oak")
	for wi in range(5):
		var wz := z0 + 4 + wi * 5
		# Grounded Ash Polearm Haft rising cleanly from rack floor (y = 3..28)
		st.fill_box_g(Vector3i(cx, 3, wz), Vector3i(cx, 28, wz), &"ash_haft", wi % 2)
		st.fill_box_g(Vector3i(cx, 21, wz), Vector3i(cx, 25, wz), &"brass", 0)  # Langet reinforcement collar
		# Top Armour-Piercing Quadrangular Spike (`y = 29..34`)
		st.fill_box_g(Vector3i(cx, 29, wz), Vector3i(cx, 33, wz), &"gothic_steel", 1)
		if wi % 2 == 0:
			# Pattern-Welded Poleaxe Head: Curved Axe Blade + Fluke Hammer Poll
			st.fill_box_g(Vector3i(cx + dir_x, 24, wz), Vector3i(cx + dir_x * 3, 28, wz), &"gothic_steel", 0)
			st.fill_box_g(Vector3i(cx - dir_x, 25, wz), Vector3i(cx - dir_x * 2, 27, wz), &"blued_steel", 1)
		else:
			# Royal Ceremonial Halberd Head: Swept Crescent Blade + Rear Armour Hook + Gilt Tassel
			st.fill_box_g(Vector3i(cx + dir_x, 23, wz), Vector3i(cx + dir_x * 4, 29, wz), &"gothic_steel", 1)
			st.fill_box_g(Vector3i(cx - dir_x, 25, wz), Vector3i(cx - dir_x * 3, 26, wz), &"wrought_iron", 0)
			st.put_g(cx + dir_x, 22, wz, &"velvet_crimson", 0)


## Wall-mounted live `HeraldryGenerator` swallowtail/royal cloth standard (STYLE_RULES §3.4 matte, 0 sway!)
static func _build_wall_heraldic_banner(st: _ArmouryBuildState, cx: int, top_y: int, wall_z: int, arms: Dictionary) -> void:
	# Iron wall brackets plugged directly into stone wall at wall_z - 1 -> crossbar at wall_z + 1 (100% 6-connected!)
	st.fill_box_g(Vector3i(cx - 5, top_y, wall_z - 1), Vector3i(cx - 5, top_y + 1, wall_z + 1), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(cx + 5, top_y, wall_z - 1), Vector3i(cx + 5, top_y + 1, wall_z + 1), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(cx - 7, top_y, wall_z + 1), Vector3i(cx + 7, top_y + 1, wall_z + 1), &"wrought_iron", 1)
	st.put_g(cx - 8, top_y, wall_z + 1, &"fire_gilt", 0)
	st.put_g(cx + 8, top_y, wall_z + 1, &"fire_gilt", 0)

	var div := String(arms.get("division", "chevron")).to_lower()
	var f1 := String(arms.get("field_primary", "gules")).to_lower()
	var f2 := String(arms.get("field_secondary", "or")).to_lower()
	var ch := String(arms.get("charge", "anvil")).to_lower()
	var ct := String(arms.get("charge_tincture", "or")).to_lower()

	var g1: StringName = StringName("her_" + f1) if st.pal.groups.has(StringName("her_" + f1)) else &"her_gules"
	var g2: StringName = StringName("her_" + f2) if st.pal.groups.has(StringName("her_" + f2)) else &"her_or"
	var gc: StringName = StringName("her_" + ct) if st.pal.groups.has(StringName("her_" + ct)) else &"her_or"

	# 13x20 Matte Non-Swaying Heraldic Standard hanging downwards from top_y - 1 -> top_y - 20!
	for dy in range(20):
		var wy := top_y - 1 - dy
		for dx in range(-6, 7):
			if dy >= 15 and absi(dx) <= (dy - 15):
				continue  # Classic swallowtail notch
			var nx := (dx * 1000) / 6
			var ny := (dy * 1000) / 19
			var slot := HeraldryGenerator._division_slot_at(div, nx, ny)
			var fg: StringName = g1 if slot == 0 else g2
			if dy == 19 or absi(dx) == 6:
				fg = &"her_or"
			st.put_g(cx + dx, wy, wall_z + 1, fg, 0)
			if dy >= 3 and dy <= 12 and absi(dx) <= 4:
				var gx := ((dx + 4) * 24) / 9
				var gy := ((dy - 3) * 24) / 10
				if HeraldryGenerator.sample_charge_glyph(ch, gx, gy) > 0:
					st.put_g(cx + dx, wy, wall_z + 2, gc, 1)


static func _build_hanging_lantern(st: _ArmouryBuildState, cx: int, top_y: int, cz: int, lit: bool) -> void:
	st.fill_box_g(Vector3i(cx, top_y - 3, cz), Vector3i(cx, top_y + 1, cz), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(cx - 2, top_y - 4, cz - 2), Vector3i(cx + 2, top_y - 4, cz + 2), &"brass", 1)
	for dx: int in [-2, 2]:
		for dz: int in [-2, 2]:
			st.fill_box_g(Vector3i(cx + dx, top_y - 8, cz + dz), Vector3i(cx + dx, top_y - 5, cz + dz), &"wrought_iron", 1)
	st.fill_box_g(Vector3i(cx - 1, top_y - 8, cz - 1), Vector3i(cx + 1, top_y - 5, cz + 1), &"lantern_glow" if lit else &"window_glass", 0)
	st.fill_box_g(Vector3i(cx - 2, top_y - 9, cz - 2), Vector3i(cx + 2, top_y - 9, cz + 2), &"brass", 0)
	if lit:
		st.add_light(Vector3(st.wp(cx, top_y - 7, cz)), &"LANTERN", 2.1, 13.0)


static func _build_courtyard_brazier_post(st: _ArmouryBuildState, cx: int, cz: int, lit: bool) -> void:
	st.fill_box_g(Vector3i(cx - 2, 0, cz - 2), Vector3i(cx + 2, 2, cz + 2), &"dstone")
	st.fill_box_g(Vector3i(cx, 3, cz), Vector3i(cx, 18, cz), &"wrought_iron")
	st.fill_box_g(Vector3i(cx - 2, 18, cz - 2), Vector3i(cx + 2, 20, cz + 2), &"wrought_iron")
	st.fill_box_g(Vector3i(cx - 1, 20, cz - 1), Vector3i(cx + 1, 21, cz + 1), &"forge_coals" if lit else &"charcoal_bed")
	if lit:
		st.add_light(Vector3(st.wp(cx, 22, cz)), &"BRAZIER", 1.8, 12.0)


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

class _ArmouryBuildState:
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
		if group == &"air_clear":
			put_w(wp(lx, ly, lz), 0)
			return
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
		res["hash"] = RoyalArmouryVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
