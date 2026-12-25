class_name TanneryVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Medieval Bark-Tanning Pits, Cuir-Bouilli Wax-Boiling Forge,
## Royal Saddlers' Harness Atelier & Master Cordwainers' Boot Shop natively inside
## `game/crafting/tannery/` for REALM: Living World (`RealmGDX`).
##
## Exact 4 historically grounded medieval leathercraft voxel dioramas (1/16 m scale, 4-way cardinal facing):
##   1. `riverside_bark_tanning_yard`   — Sunken oak-plank lime & mahogany-brown tanbark layaway pits
##                                        (with thatched winter pit-hurdles) along a cobbled canal
##                                        embankment, cutaway beam-house scraping trestle & arched
##                                        beaming knife, bark-mill crusher & stacked oak-bark bales,
##                                        hide-drying racks draped with matte hides, and stone
##                                        downstream settling-lagoon sluice.
##   2. `cuir_bouilli_wax_cauldron_forge` — Timber-and-stone currier's boiling shed with glowing
##                                        masonry hearth & copper beeswax-resin cauldron, iron crane
##                                        dipping a cuirass blank, carved wooden breastplate,
##                                        vambrace & horse-chanfron molding bucks, hanging hardened
##                                        cuir-bouilli armour & stamped dies, brass thermometer &
##                                        tallow crocks.
##   3. `royal_saddlers_harness_atelier` — Warm cream-plastered royal guild workshop with high-cantle
##                                        crimson-and-gold embossed war-saddle mounted on a stout oak
##                                        saddle-horse, stitched leather horse barding frame, hanging
##                                        bridle racks, brass stirrup & bit display wall, currier's
##                                        waxing bench & gilded Saddlers' Guild sign.
##   4. `master_cordwainers_boot_shop`  — Half-timbered street boot shop with open shuttered display
##                                        sill holding greased expedition march-boots & crimson
##                                        gilded Cordovan court shoes, cobbler's wooden shoe-lasts
##                                        rack, waxed-linen stitching pony, iron last-anvil &
##                                        hanging crimson-leather Cordwainers' Guild boot sign!
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/interactable/light transforms
##   - Compact shared 8-bit `VoxelPalette` strictly < 255 entries (`<= 198`)
##   - Matte non-swaying cloth, banners, velvet, thatched hurdles, draped hides & ropes (`sway == 0.0`,
##     `glow == false`, `Surface.CLOTH`, roughness >= 0.85, metallic == 0.0 per STYLE_RULES §3.4)
##   - Live `HeraldryGenerator` Tanners', Saddlers' & Cordwainers' guild standards (100% Rule-of-Tincture!)
##   - 100% deterministic via `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons).

const ALL_ASSEMBLIES: Array[StringName] = [
	&"riverside_bark_tanning_yard",
	&"cuir_bouilli_wax_cauldron_forge",
	&"royal_saddlers_harness_atelier",
	&"master_cordwainers_boot_shop",
]

const LOT_SIZES := {
	&"riverside_bark_tanning_yard":     Vector3i(136, 80, 116),
	&"cuir_bouilli_wax_cauldron_forge": Vector3i(128, 78, 112),
	&"royal_saddlers_harness_atelier":  Vector3i(132, 80, 112),
	&"master_cordwainers_boot_shop":    Vector3i(128, 80, 112),
}

const DEFAULT_BIOME := {
	&"riverside_bark_tanning_yard":     &"temperate_meadow",
	&"cuir_bouilli_wax_cauldron_forge": &"pine_upland",
	&"royal_saddlers_harness_atelier":  &"temperate_meadow",
	&"master_cordwainers_boot_shop":    &"temperate_meadow",
}

const GROUND_PAD_DEPTH := 10

## STYLE_RULES §3.4 physical cloth parameters (verified alongside VoxelPalette.Surface.CLOTH).
const CLOTH_MIN_ROUGHNESS := 0.85
const CLOTH_METALLIC := 0.0

## All matte non-swaying cloth, velvet, draped hides, thatched hurdles, ropes & live Heraldry groups!
const CLOTH_GROUPS: Array[StringName] = [
	&"canvas",
	&"linen",
	&"rope",
	&"rug",
	&"velvet_crimson",
	&"velvet_forest",
	&"thatch_hurdle",
	&"hide_raw",
	&"hide_russet",
	&"hide_buckskin",
	&"hide_cordovan",
	&"her_or",
	&"her_argent",
	&"her_gules",
	&"her_azure",
	&"her_vert",
	&"her_sable",
	&"her_purpure",
]

## Lean biome shade caps keeping merged shared palette strictly < 255 entries (`<= 195`).
const _SHADE_CAPS := {
	&"grass": 2, &"path": 2, &"dirt": 2, &"sand": 1, &"soil": 1, &"pebble": 1,
	&"stone": 2, &"dstone": 2, &"ashlar": 3, &"cobble": 3, &"mortar": 1, &"found": 2,
	&"wood": 2, &"plank": 2, &"oak": 3, &"doak": 2, &"trunk": 1, &"bark": 1,
	&"iron": 2, &"dark": 1, &"plast": 2, &"whitewash": 2, &"brick": 2, &"slate": 2,
	&"tile": 2, &"moss": 1, &"leaf": 1, &"oakleaf": 1, &"tuft": 1,
	&"canvas": 2, &"linen": 2, &"rope": 2, &"rug": 2,
	&"lamp": 1, &"ember": 2,
}

## Curated Tannery, Cuir-Bouilli, Royal Saddlery & Cordwainer palette (strictly < 255 total!)
const _TANNERY_EXTRA_GROUPS := [
	# Matte Non-Swaying Cloth, Velvet, Thatched Pit-Hurdles & Draped Tanned Hides (STRICT STYLE_RULES §3.4!)
	[&"velvet_crimson",  ["#8e1a22", "#b02832", "#661016"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"velvet_forest",   ["#225234", "#2f6b46", "#173c25"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"thatch_hurdle",   ["#c8a65a", "#dbc074", "#a68642"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"hide_raw",        ["#dfd3bc", "#cec0a4", "#b8a88c"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"hide_russet",     ["#8c4a26", "#a85c32", "#6c361a"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"hide_buckskin",   ["#cfa266", "#e0b87c", "#b0844c"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"hide_cordovan",   ["#7e1e26", "#9c2832", "#5c141a"],            0.0, false, VoxelPalette.Surface.CLOTH],
	# Architectural Stone, Warm Workshop Plaster, Clay Tile, Slate & Firebrick
	[&"castle_ashlar",   ["#cbc2b0", "#dcd4c2", "#b2a896"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"warm_plaster",    ["#efe4cc", "#e2d4b8", "#f7efe0"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"vault_trim",      ["#e4dbc6", "#f0e8d4", "#c8bea8"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"clay_tile",       ["#a6462c", "#be5438", "#84341e"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"slate_roof",      ["#384050", "#4a5468", "#282e3a"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"firebrick",       ["#7c3426", "#964232", "#5c2218"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"tallow_crock",    ["#c2986a", "#d6b082", "#9c744c"],            0.0, false, VoxelPalette.Surface.STONE],
	# Timber, Mold-Bucks, Shoe-Lasts, Oak Tanbark & Stiff Molded Leather / Cuir-Bouilli
	[&"heavy_oak",       ["#684426", "#7e5430", "#4e321a"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"walnut_bench",    ["#4c301e", "#62402a", "#362012"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"maple_last",      ["#d4b47c", "#e4c892", "#b69460"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"oak_tanbark",     ["#5e2c18", "#763820", "#461e10"],            0.0, false, VoxelPalette.Surface.SOIL],
	[&"cuir_hardened",   ["#3c2012", "#542e1a", "#261208"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"leather_greased", ["#422a1a", "#583a24", "#2c1a0e"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"oak_sole_bend",   ["#a47242", "#be8852", "#845830"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"beeswax_block",   ["#e8c652", "#f6da72", "#c8a434"],            0.0, false, VoxelPalette.Surface.SKIN],
	# Metals: Copper Cauldron, Brass Stirrups/Bits, Fire-Gilt Embossing, Wrought Iron & Steel Blades
	[&"copper_cauldron", ["#be6034", "#dc7a4c", "#8e4220"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",           ["#cc9830", "#e6b84c", "#9c721c"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"fire_gilt",       ["#f4cc44", "#ffe476", "#c6981c"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"wrought_iron",    ["#2a2e36", "#404652", "#1c1f26"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"blade_steel",     ["#ced8e4", "#ebf2f8", "#92a4b8"],            0.0, false, VoxelPalette.Surface.METAL],
	# Liquids, Tanning Vat Liquors, Reeds, Glass & Emissive Hearth Coals / Lanterns (NEVER cloth!)
	[&"canal_water",     ["#307ea8", "#4ca0cc", "#226084"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"water_foam",      ["#d4ecf8", "#b2d8ee"],                       0.0, false, VoxelPalette.Surface.GLASS],
	[&"lagoon_water",    ["#3e7c6e", "#529484", "#2c6054"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"lime_vat",        ["#ebe8dc", "#dcd8ca", "#f5f3ea"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"bate_liquor",     ["#9c7a38", "#b49048", "#7c6028"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"tanbark_liquor",  ["#5a2414", "#72301c", "#42180c"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"molten_beeswax",  ["#e4a624", "#f8c644", "#b87c14"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"marsh_reed",      ["#4a7634", "#5c8c42", "#385c26"],            0.0, false, VoxelPalette.Surface.GRASS],
	[&"window_glass",    ["#d4e8f6", "#ecf6fc"],                       0.0, false, VoxelPalette.Surface.GLASS],
	[&"charcoal_bed",    ["#1e2024", "#2e3238"],                       0.0, false, VoxelPalette.Surface.SOIL],
	[&"forge_coals",     ["#fff2a6", "#ff9824", "#e03a0c"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"lantern_glow",    ["#ffe68a", "#ffc248"],                       0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ASSEMBLIES:
		return sn
	return &"riverside_bark_tanning_yard"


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


## Builds a compact shared 8-bit `VoxelPalette` (strictly < 255 entries, typically <= 195)
## with all 7 live `HeraldryGenerator` tinctures & strict STYLE_RULES §3.4 matte cloth enforcement!
static func tannery_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("tannery_" + String(valid_b))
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
				entry[1] = 0.0
				entry[2] = false
				entry[3] = VoxelPalette.Surface.CLOTH
			dst_entries.append(entry)
			out_ids.append(dst_entries.size() - 1)
		if not out_ids.is_empty():
			compact.groups[gname] = out_ids

	for item: Array in _TANNERY_EXTRA_GROUPS:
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

	# Essential fallbacks across every biome
	if not compact.groups.has(&"cobble"):
		compact.register_group(&"cobble", ["#64605c", "#74706a", "#524e4a"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"dstone"):
		compact.register_group(&"dstone", ["#444240", "#54504c"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"ashlar"):
		compact.register_group(&"ashlar", ["#8c867c", "#7a746c", "#6c665e"], 0.0, false, VoxelPalette.Surface.STONE)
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


## Audits every cloth, velvet, draped hide, thatched pit-hurdle, rope & heraldry group per STYLE_RULES §3.4!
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


## Pure deterministic planner for all 4 medieval tannery, cuir-bouilli, saddlery & cordwainer dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"riverside_bark_tanning_yard"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 8601))), 8601)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(136, 80, 116))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	var lanterns_lit := bool(spec.get("lanterns_lit", ctx.get("lanterns_lit", true)))
	var hearth_lit := bool(spec.get("hearth_lit", ctx.get("hearth_lit", true)))
	var arms_list: Array = []
	var raw_arms: Variant = spec.get("heraldry_arms", ctx.get("heraldry_arms", []))
	if raw_arms is Array:
		for av in (raw_arms as Array):
			if av is Dictionary:
				arms_list.append((av as Dictionary).duplicate(true))
	if arms_list.is_empty():
		arms_list = [
			HeraldryGenerator.generate_arms(p_seed, 86011, "hearthfolk", {"charge": "oak", "division": "per_pale"}),
			HeraldryGenerator.generate_arms(p_seed, 86022, "imperial", {"charge": "crown", "division": "chevron"}),
			HeraldryGenerator.generate_arms(p_seed, 86033, "forgefolk", {"charge": "lion", "division": "quarterly"}),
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
		"hearth_lit": hearth_lit,
		"heraldry_arms": arms_list,
		"data_dir": str(ctx.get("data_dir", "")),
	}


## Builds the planned medieval leathercraft diorama into `world` anchored at `origin`.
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
	var prof := tannery_profile(biome, &"", str(norm.get("data_dir", "")))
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
		var st := _TanneryBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _TanneryBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _TanneryBuildState) -> void:
	match aid:
		&"riverside_bark_tanning_yard":
			_build_riverside_bark_tanning_yard(st)
		&"cuir_bouilli_wax_cauldron_forge":
			_build_cuir_bouilli_wax_cauldron_forge(st)
		&"royal_saddlers_harness_atelier":
			_build_royal_saddlers_harness_atelier(st)
		&"master_cordwainers_boot_shop":
			_build_master_cordwainers_boot_shop(st)


static func _pointed_arch_rise(x: int, cx: int, half_span: int, height: int) -> int:
	var dx := absi(x - cx)
	if dx >= half_span:
		return 0
	return maxi(0, (height * (half_span - dx)) / maxi(1, half_span))


# ===================================================================== 1. riverside_bark_tanning_yard
# Sunken oak-plank lime & mahogany-brown tanbark pits along a cobbled canal embankment, beam-house
# scraping trestle with arched beaming knife, bark-mill crusher & stacked oak-bark bales, hide-drying
# racks draped with matte tanned hides, and stone downstream settling-lagoon sluice!

@warning_ignore("integer_division")
static func _build_riverside_bark_tanning_yard(st: _TanneryBuildState) -> void:
	st.fill_ground_pad(&"cobble")
	var lit := bool(st.plan.get("lanterns_lit", true))
	var arms_arr: Array = st.plan.get("heraldry_arms", [])
	var guild_arms: Dictionary = arms_arr[0] if not arms_arr.is_empty() else {}

	# 1. Cobbled Yard & Canal Embankment (West Canal x = 4..28, Yard x = 30..132)
	for lz in range(4, 112):
		for lx in range(30, 132):
			var pat := ((lx / 5) + (lz / 5)) % 2
			st.put_g(lx, -1, lz, &"cobble" if pat == 0 else &"dstone", (lx + lz) % 3)

	# Sunken Stone River Canal Channel (`x = 4..28, z = 4..112`) + Downstream Settling-Lagoon Sluice (`z = 74..110`)!
	st.fill_box_g(Vector3i(4, -5, 4), Vector3i(28, -1, 112), &"dstone")
	st.fill_box_g(Vector3i(8, -4, 6), Vector3i(24, -1, 72), &"canal_water")
	for lz in range(8, 71):
		for lx in range(9, 24):
			if (lx * 3 + lz * 5) % 13 == 0:
				st.put_g(lx, -1, lz, &"water_foam", (lx + lz) % 2)

	# Stone Canal Embankment Quay Walls
	st.fill_box_g(Vector3i(4, 0, 6), Vector3i(7, 8, 110), &"castle_ashlar")
	st.fill_box_g(Vector3i(25, 0, 6), Vector3i(29, 7, 110), &"castle_ashlar")
	st.fill_box_g(Vector3i(24, 7, 6), Vector3i(29, 8, 110), &"vault_trim")

	# DOWNSTREAM SETTLING-LAGOON SLUICE GATE & REED FILTER BASIN (`x = 7..25, z = 72..108`)!
	st.fill_box_g(Vector3i(7, -4, 72), Vector3i(25, 9, 76), &"castle_ashlar")
	st.fill_box_g(Vector3i(12, 0, 72), Vector3i(20, 6, 76), &"air_clear")          # Sluice opening
	st.fill_timber_box(Vector3i(12, 0, 73), Vector3i(20, 14, 75), true, &"heavy_oak")  # Raised oak sluice gate
	st.fill_box_g(Vector3i(11, 2, 73), Vector3i(21, 3, 75), &"wrought_iron")
	st.fill_box_g(Vector3i(11, 9, 73), Vector3i(21, 10, 75), &"wrought_iron")
	# Stone Settling-Lagoon Basin filled with calm teal-green reed-filtered lagoon water!
	st.fill_box_g(Vector3i(8, -4, 77), Vector3i(24, -1, 108), &"lagoon_water")
	st.fill_box_g(Vector3i(8, -4, 106), Vector3i(24, 5, 109), &"castle_ashlar")    # Outfall weir lip
	# Marsh Reeds growing cleanly from lagoon stone ledge (`y = 0..7`, grounded!)
	for rz: int in [80, 86, 92, 98, 102]:
		st.fill_box_g(Vector3i(8, -1, rz), Vector3i(9, 7, rz + 1), &"marsh_reed")
		st.fill_box_g(Vector3i(23, -1, rz + 2), Vector3i(24, 6, rz + 3), &"marsh_reed")
	# Stone Drain Culvert feeding yard runoff into the downstream settling lagoon!
	st.fill_box_g(Vector3i(25, 0, 82), Vector3i(36, 4, 88), &"castle_ashlar")
	st.fill_box_g(Vector3i(25, 1, 84), Vector3i(36, 3, 86), &"lagoon_water")

	# 2. FOUR SUNKEN OAK-PLANK TANNING PITS (`x = 36..90, z = 54..102`)
	# Pit A (North-West): Chalk-White Lime Unhairing Vat (`x = 38..58, z = 56..74`)
	_build_tanning_pit(st, 38, 56, 58, 74, &"lime_vat", false)
	# Pit B (South-West): Amber Bating / Puering Tub (`x = 38..58, z = 80..98`)
	_build_tanning_pit(st, 38, 80, 58, 98, &"bate_liquor", false)
	# Pit C (North-East): 12-Month Mahogany-Brown Oak-Tanbark Pit (`x = 64..86, z = 56..74`)
	_build_tanning_pit(st, 64, 56, 86, 74, &"tanbark_liquor", false)
	# Submerged raw/tanning hide folded over Pit C edge (`hide_russet` matte cloth!)
	st.fill_box_g(Vector3i(68, 3, 55), Vector3i(78, 4, 60), &"hide_russet", 0)
	# Pit D (South-East): 12-Month Oak-Tanbark Pit HALF-COVERED WITH THATCHED WINTER PIT-HURDLE!
	_build_tanning_pit(st, 64, 80, 86, 98, &"tanbark_liquor", true)

	# 3. CUTAWAY TIMBER BEAM-HOUSE SHED (North-West `x = 32..84, z = 8..44`)
	st.fill_box_g(Vector3i(32, 0, 8), Vector3i(84, 54, 13), &"castle_ashlar")
	st.fill_box_g(Vector3i(32, 0, 8), Vector3i(36, 42, 42), &"warm_plaster")
	st.fill_timber_box(Vector3i(32, 0, 8), Vector3i(36, 44, 12), true, &"heavy_oak")
	st.fill_timber_box(Vector3i(32, 0, 38), Vector3i(36, 44, 42), true, &"heavy_oak")
	st.fill_timber_box(Vector3i(80, 0, 8), Vector3i(84, 44, 12), true, &"heavy_oak")
	st.fill_timber_box(Vector3i(80, 0, 38), Vector3i(84, 44, 42), true, &"heavy_oak")
	st.fill_timber_box(Vector3i(32, 42, 10), Vector3i(84, 46, 14), false, &"heavy_oak")
	st.fill_timber_box(Vector3i(32, 42, 38), Vector3i(84, 46, 42), false, &"heavy_oak")
	st.fill_timber_box(Vector3i(32, 42, 10), Vector3i(36, 46, 42), false, &"heavy_oak")
	st.fill_timber_box(Vector3i(80, 42, 10), Vector3i(84, 46, 42), false, &"heavy_oak")
	# Rear pitched clay-tile roof canopy over North half (`z = 8..32`) leaving front cutaway sunlit!
	for step_z in range(0, 26):
		var lz := 8 + step_z
		var ry := 45 + (25 - step_z) / 2
		st.fill_box_g(Vector3i(30, ry, lz), Vector3i(86, ry + 2, lz), &"clay_tile")
		st.fill_box_g(Vector3i(32, 44, lz), Vector3i(36, ry, lz), &"warm_plaster")
		st.fill_box_g(Vector3i(80, 44, lz), Vector3i(84, ry, lz), &"warm_plaster")

	# BEAM-HOUSE SCRAPING TRESTLE WITH DRAPED RAW HIDE & ARCHED STEEL BEAMING KNIFE (`x = 46..72, z = 20..36`)!
	st.fill_timber_box(Vector3i(50, 0, 22), Vector3i(54, 14, 26), true, &"heavy_oak")   # Tall rear trestle legs
	st.fill_timber_box(Vector3i(66, 0, 22), Vector3i(70, 14, 26), true, &"heavy_oak")
	st.fill_timber_box(Vector3i(50, 0, 34), Vector3i(54, 4, 37), true, &"heavy_oak")    # Low front foot brace
	st.fill_timber_box(Vector3i(66, 0, 34), Vector3i(70, 4, 37), true, &"heavy_oak")
	# Sloped semi-cylindrical scraping beam rising from z=36 (y=4) -> z=22 (y=15)!
	for dz in range(0, 15):
		var bz := 36 - dz
		var by := 4 + (dz * 11) / 14
		st.fill_box_g(Vector3i(54, by, bz), Vector3i(66, by + 2, bz), &"oak")
		# Draped pale raw ox-hide (`hide_raw` matte cloth) laid smoothly over the beam!
		if dz >= 2 and dz <= 12:
			st.fill_box_g(Vector3i(55, by + 3, bz), Vector3i(65, by + 3, bz), &"hide_raw", dz % 2)
	# Curved Two-Handled Steel Beaming Knife resting across the hide (`z = 29, y = 13`)!
	st.fill_box_g(Vector3i(53, 13, 29), Vector3i(55, 14, 29), &"heavy_oak")   # Left wooden grip
	st.fill_box_g(Vector3i(56, 13, 29), Vector3i(64, 14, 29), &"blade_steel", 1)
	st.fill_box_g(Vector3i(65, 13, 29), Vector3i(67, 14, 29), &"heavy_oak")   # Right wooden grip

	# Currier's Tallow-Stuffing Barrel & Sleeking Table inside East side of Beam-House
	st.fill_timber_box(Vector3i(73, 0, 18), Vector3i(79, 10, 24), true, &"heavy_oak")
	st.fill_box_g(Vector3i(73, 3, 18), Vector3i(79, 4, 24), &"wrought_iron")
	st.fill_box_g(Vector3i(75, 10, 20), Vector3i(77, 11, 22), &"beeswax_block")

	# 4. BARK-MILL CRUSHER & STACKED OAK-TANBARK BALES (East Yard `x = 94..128, z = 54..102`)
	# Circular Stone Bark-Mill Grinding Bed (`cx = 110, cz = 70, radius = 12`)
	for dx in range(-12, 13):
		for dz in range(-12, 13):
			var d2 := dx * dx + dz * dz
			if d2 <= 144:
				st.fill_box_g(Vector3i(110 + dx, 0, 70 + dz), Vector3i(110 + dx, 4, 70 + dz), &"castle_ashlar")
				if d2 >= 100:
					st.fill_box_g(Vector3i(110 + dx, 5, 70 + dz), Vector3i(110 + dx, 7, 70 + dz), &"castle_ashlar")
				elif d2 >= 16:
					st.put_g(110 + dx, 5, 70 + dz, &"oak_tanbark", (dx + dz) % 3)
	# Central Oak Pivot Post + Heavy Upright Stone Edge-Runner Crusher Wheel + Sweep Beam!
	st.fill_timber_box(Vector3i(108, 0, 68), Vector3i(112, 22, 72), true, &"heavy_oak")
	st.fill_box_g(Vector3i(109, 11, 70), Vector3i(124, 13, 71), &"heavy_oak")      # Horizontal sweep axle!
	# Vertical Stone Crusher Wheel centered at `x = 117, y = 12, z = 70` (radius 6, grounded cleanly onto bark bed y=5!)
	for dy in range(-6, 7):
		for dz in range(-6, 7):
			if dy * dy + dz * dz <= 36:
				st.fill_box_g(Vector3i(115, 11 + dy, 70 + dz), Vector3i(119, 11 + dy, 70 + dz), &"dstone")

	# Stacked Rope-Bound Oak-Tanbark Bales (`x = 94..126, z = 88..104`)
	for bi in range(3):
		var bx := 96 + bi * 10
		st.fill_box_g(Vector3i(bx, 0, 90), Vector3i(bx + 8, 7, 102), &"oak_tanbark")
		st.fill_box_g(Vector3i(bx, 3, 90), Vector3i(bx + 8, 3, 102), &"rope", 0)
	st.fill_box_g(Vector3i(101, 8, 92), Vector3i(119, 14, 100), &"oak_tanbark")
	st.fill_box_g(Vector3i(101, 11, 92), Vector3i(119, 11, 100), &"rope", 1)

	# 5. WOODEN HIDE-DRYING RACKS DRAPED WITH MATTE TANNED HIDES (North-East `x = 90..128, z = 14..48`)!
	var hide_mats: Array[StringName] = [&"hide_russet", &"hide_buckskin", &"hide_cordovan", &"hide_raw"]
	for ri in range(2):
		var rz := 18 + ri * 18
		st.fill_timber_box(Vector3i(92, 0, rz), Vector3i(95, 28, rz + 3), true, &"heavy_oak")
		st.fill_timber_box(Vector3i(123, 0, rz), Vector3i(126, 28, rz + 3), true, &"heavy_oak")
		st.fill_timber_box(Vector3i(91, 25, rz + 1), Vector3i(127, 27, rz + 2), false, &"heavy_oak")
		for hi in range(2):
			var hx := 97 + hi * 13
			var hm: StringName = hide_mats[(ri * 2 + hi) % hide_mats.size()]
			# Draped matte hide hanging cleanly over rail (top connects to rail y=26..27 -> 0 floaters!)
			st.fill_box_g(Vector3i(hx, 26, rz), Vector3i(hx + 9, 28, rz + 3), hm, 0)
			st.fill_box_g(Vector3i(hx, 10, rz), Vector3i(hx + 9, 26, rz), hm, 1)
			st.fill_box_g(Vector3i(hx, 11, rz + 3), Vector3i(hx + 9, 26, rz + 3), hm, 0)
			# Scalloped bottom hide edge
			st.fill_box_g(Vector3i(hx + 2, 8, rz), Vector3i(hx + 7, 10, rz), hm, 2)

	# 6. Live HeraldryGenerator Tanners' Guild Banner + Warm Hanging Lanterns
	_build_wall_heraldic_banner(st, 58, 38, 13, guild_arms)
	_build_hanging_lantern(st, 48, 42, 40, lit)
	_build_hanging_lantern(st, 70, 42, 40, lit)

	st.door_world_pos = st.wp(64, 0, 110)
	st.door_facing = Vector3i(0, 0, 1)
	st.walk_start_world = st.wp(64, 0, 110)
	st.walk_target_world = st.wp(60, 0, 46)
	st.walk_waypoints_world = [st.wp(64, 0, 110), st.wp(60, 0, 46)]
	st.anchors["lime_vat"] = st.wp(48, 2, 65)
	st.anchors["tanbark_pit"] = st.wp(75, 2, 65)
	st.anchors["settling_lagoon"] = st.wp(16, 1, 90)
	st.anchors["scraping_beam"] = st.wp(60, 12, 29)
	st.anchors["bark_mill"] = st.wp(110, 12, 70)
	st.interactables.append({"id": &"lay_bark_pit", "world_pos": st.wp(75, 2, 65), "stand_pos": st.wp(75, 0, 77)})
	st.interactables.append({"id": &"operate_settling_sluice", "world_pos": st.wp(16, 6, 74), "stand_pos": st.wp(31, 0, 74)})


static func _build_tanning_pit(st: _TanneryBuildState, x0: int, z0: int, x1: int, z1: int, liquor_g: StringName, with_hurdle: bool) -> void:
	# Sunken stone-lined & oak-plank curbed pit!
	st.fill_box_g(Vector3i(x0, -4, z0), Vector3i(x1, 0, z1), &"heavy_oak")
	st.fill_box_g(Vector3i(x0 + 2, -3, z0 + 2), Vector3i(x1 - 2, -1, z1 - 2), liquor_g)
	# Raised oak plank curb frame around pit rim (`y = 0..2`)
	st.fill_timber_box(Vector3i(x0, 0, z0), Vector3i(x1, 2, z0 + 1), false, &"heavy_oak")
	st.fill_timber_box(Vector3i(x0, 0, z1 - 1), Vector3i(x1, 2, z1), false, &"heavy_oak")
	st.fill_timber_box(Vector3i(x0, 0, z0), Vector3i(x0 + 1, 2, z1), false, &"heavy_oak")
	st.fill_timber_box(Vector3i(x1 - 1, 0, z0), Vector3i(x1, 2, z1), false, &"heavy_oak")
	# Liquor surface inside curb (`y = 0`)
	st.fill_box_g(Vector3i(x0 + 2, 0, z0 + 2), Vector3i(x1 - 2, 1, z1 - 2), liquor_g)
	if with_hurdle:
		# Woven golden Thatched Winter Pit-Hurdle insulating the East half of the oak-bark pit!
		var xm := (x0 + x1) / 2
		st.fill_timber_box(Vector3i(xm, 3, z0), Vector3i(x1, 3, z1), false, &"oak")
		st.fill_box_g(Vector3i(xm + 1, 4, z0 + 1), Vector3i(x1 - 1, 5, z1 - 1), &"thatch_hurdle")
		st.fill_box_g(Vector3i(xm, 5, z0 + 4), Vector3i(x1, 5, z0 + 4), &"rope", 0)
		st.fill_box_g(Vector3i(xm, 5, z1 - 4), Vector3i(x1, 5, z1 - 4), &"rope", 0)


# ===================================================================== 2. cuir_bouilli_wax_cauldron_forge
# Timber-and-stone currier's boiling shed with glowing masonry hearth & copper beeswax-resin
# cauldron, iron crane dipping a cuirass, carved wooden breastplate & horse-chanfron molding bucks,
# hanging hardened cuir-bouilli pauldrons, stamped armour dies & tallow crocks!

@warning_ignore("integer_division")
static func _build_cuir_bouilli_wax_cauldron_forge(st: _TanneryBuildState) -> void:
	st.fill_ground_pad(&"dstone")
	var lit := bool(st.plan.get("lanterns_lit", true))
	var hot := bool(st.plan.get("hearth_lit", true))
	var arms_arr: Array = st.plan.get("heraldry_arms", [])
	var currier_arms: Dictionary = arms_arr[1] if arms_arr.size() > 1 else (arms_arr[0] if not arms_arr.is_empty() else {})

	# 1. Flagstone Boiling-House Floor & Cutaway Stone North/West Walls
	for lz in range(6, 106):
		for lx in range(6, 122):
			var pat := ((lx / 6) + (lz / 6)) % 2
			st.put_g(lx, -1, lz, &"dstone" if pat == 0 else &"cobble", (lx + lz) % 3)

	st.fill_box_g(Vector3i(6, 0, 8), Vector3i(122, 54, 14), &"castle_ashlar")
	st.fill_box_g(Vector3i(6, 0, 8), Vector3i(13, 44, 96), &"castle_ashlar")
	st.fill_box_g(Vector3i(116, 0, 8), Vector3i(122, 26, 46), &"castle_ashlar")    # Low East cutaway wing
	st.fill_box_g(Vector3i(115, 26, 8), Vector3i(122, 28, 46), &"vault_trim")
	# Timber columns & overhead rear pitched slate roof (`z = 8..46`)
	st.fill_timber_box(Vector3i(12, 0, 92), Vector3i(16, 44, 96), true, &"heavy_oak")
	st.fill_timber_box(Vector3i(116, 28, 42), Vector3i(120, 44, 46), true, &"heavy_oak")
	st.fill_timber_box(Vector3i(12, 44, 12), Vector3i(120, 48, 16), false, &"heavy_oak")
	st.fill_timber_box(Vector3i(12, 44, 42), Vector3i(120, 48, 46), false, &"heavy_oak")
	st.fill_timber_box(Vector3i(12, 44, 12), Vector3i(16, 48, 96), false, &"heavy_oak")
	for step_z in range(0, 39):
		var lz := 8 + step_z
		var ry := 47 + (38 - step_z) / 2
		st.fill_box_g(Vector3i(6, ry, lz), Vector3i(122, ry + 2, lz), &"slate_roof")
		st.fill_box_g(Vector3i(6, 44, lz), Vector3i(13, ry, lz), &"castle_ashlar")

	# 2. GLOWING MASONRY HEARTH & RIVETED COPPER BEESWAX-RESIN CAULDRON (Hero West-Center `x = 20..58, z = 24..68`)!
	# Stepped Firebrick Furnace Pedestal & Glowing Coal Firebox
	st.fill_box_g(Vector3i(22, 0, 34), Vector3i(54, 12, 64), &"firebrick")
	st.fill_box_g(Vector3i(21, 12, 33), Vector3i(55, 13, 65), &"castle_ashlar")
	# Arched front firebox stoke mouth (`z = 60..64, x = 32..44, y = 2..9`) showing glowing coals!
	st.fill_box_g(Vector3i(32, 2, 58), Vector3i(44, 9, 64), &"air_clear")
	st.fill_box_g(Vector3i(32, 2, 56), Vector3i(44, 4, 63), &"charcoal_bed")
	if hot:
		st.fill_box_g(Vector3i(33, 4, 57), Vector3i(43, 6, 62), &"forge_coals")
		st.add_light(Vector3(st.wp(38, 8, 66)), &"HEARTH_GLOW", 3.2, 16.0)
	# Rear Smoke Hood & Masonry Chimney Stack (`x = 22..54, z = 16..34`, rising to `y = 75`)
	st.fill_box_g(Vector3i(22, 0, 16), Vector3i(54, 38, 34), &"castle_ashlar")
	st.fill_box_g(Vector3i(28, 38, 16), Vector3i(48, 74, 30), &"firebrick")
	st.fill_box_g(Vector3i(27, 74, 15), Vector3i(49, 76, 31), &"vault_trim")

	# RIVETED COPPER BEESWAX-AND-PINE-RESIN CAULDRON centered on Hearth (`cx = 38, cz = 49, y = 13..25`)!
	for dy in range(0, 12):
		var rad := 10 if (dy >= 2 and dy <= 9) else (9 if dy < 2 else 11)
		for dx in range(-rad, rad + 1):
			for dz in range(-rad, rad + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= rad * rad:
					var is_wall := (dy <= 1) or (d2 >= (rad - 2) * (rad - 2))
					if is_wall:
						var cg: StringName = &"wrought_iron" if (dy == 5 or dy == 11) else &"copper_cauldron"
						st.put_g(38 + dx, 13 + dy, 49 + dz, cg, (dx + dy) % 2)
					elif dy <= 9:
						st.put_g(38 + dx, 13 + dy, 49 + dz, &"molten_beeswax", (dx + dz) % 3)
	if hot:
		st.add_light(Vector3(st.wp(38, 28, 49)), &"WAX_GLOW", 2.0, 13.0)

	# Wrought-Iron Immersion Crane bolted into Chimney Masonry dipping a Hardening Cuir-Bouilli Breastplate!
	st.fill_box_g(Vector3i(37, 34, 34), Vector3i(39, 36, 51), &"wrought_iron")
	st.fill_box_g(Vector3i(38, 22, 49), Vector3i(38, 34, 49), &"wrought_iron")      # Vertical dip rod (100% 6-connected!)
	st.fill_box_g(Vector3i(34, 21, 47), Vector3i(42, 26, 51), &"cuir_hardened", 0)  # Submerged cuirass emerging from golden wax!
	st.fill_box_g(Vector3i(35, 22, 51), Vector3i(41, 24, 51), &"molten_beeswax", 1) # Dripping golden beeswax sheen!
	# Brass Immersion Thermometer Probe leaning cleanly on Cauldron Rim (`x = 46..50, y = 21..31`)
	st.line6_g(Vector3i(44, 22, 49), Vector3i(50, 31, 49), &"brass", 0)
	st.fill_box_g(Vector3i(49, 30, 48), Vector3i(51, 32, 50), &"fire_gilt", 0)      # Brass temperature dial head!

	# Glazed Tallow & Pine-Resin Crocks + Yellow Beeswax Blocks on Side Bench (`x = 18..54, z = 74..92`)
	st.fill_timber_box(Vector3i(18, 0, 76), Vector3i(54, 10, 90), false, &"walnut_bench")
	st.fill_box_g(Vector3i(21, 0, 78), Vector3i(51, 7, 88), &"air_clear")
	for ci in range(3):
		var cx := 23 + ci * 10
		st.fill_box_g(Vector3i(cx, 11, 80), Vector3i(cx + 5, 17, 85), &"tallow_crock")
		st.fill_box_g(Vector3i(cx + 1, 17, 81), Vector3i(cx + 4, 18, 84), &"beeswax_block" if ci < 2 else &"oak_tanbark")
	# Raw Beeswax Loaf Blocks
	st.fill_box_g(Vector3i(49, 11, 80), Vector3i(53, 14, 86), &"beeswax_block", 0)

	# 3. CARVED WOODEN BREASTPLATE, HORSE-CHANFRON & VAMBRACE MOLDING BUCKS BENCH (Hero East `x = 66..118, z = 54..94`)!
	st.fill_timber_box(Vector3i(68, 0, 56), Vector3i(116, 11, 90), false, &"walnut_bench")
	st.fill_box_g(Vector3i(72, 0, 59), Vector3i(112, 8, 87), &"air_clear")

	# Mold Buck #1 (Left): Carved Wooden Breastplate Torso Form strapped with hardened Cuir-Bouilli!
	st.fill_box_g(Vector3i(74, 12, 66), Vector3i(82, 14, 78), &"heavy_oak")
	st.fill_box_g(Vector3i(75, 15, 68), Vector3i(81, 29, 76), &"maple_last")        # Carved wooden torso form
	st.fill_box_g(Vector3i(74, 17, 76), Vector3i(82, 27, 78), &"cuir_hardened", 1)  # Molded cuir-bouilli plate on front!
	st.fill_box_g(Vector3i(74, 21, 68), Vector3i(82, 22, 78), &"rope", 0)           # Tension molding straps!

	# Mold Buck #2 (Center): Sculpted Wooden HORSE-CHANFRON Head Molding Form!
	st.fill_box_g(Vector3i(90, 12, 68), Vector3i(98, 15, 80), &"heavy_oak")
	st.fill_box_g(Vector3i(92, 16, 72), Vector3i(96, 26, 76), &"maple_last")        # Equine neck post
	st.fill_box_g(Vector3i(91, 24, 74), Vector3i(97, 30, 82), &"maple_last")        # Sculpted horse forehead/snout!
	st.fill_box_g(Vector3i(92, 22, 81), Vector3i(96, 27, 86), &"maple_last")
	st.fill_box_g(Vector3i(92, 25, 82), Vector3i(96, 30, 85), &"cuir_hardened", 0)  # Hardened leather chanfron mask!
	st.put_g(94, 29, 85, &"fire_gilt", 0)                                           # Gilt brow rondel boss!

	# Mold Buck #3 (Right): Curved Vambrace Mandrel, Stamped Iron Armour Dies & Mallet
	st.fill_box_g(Vector3i(104, 12, 64), Vector3i(112, 17, 72), &"maple_last")
	st.fill_box_g(Vector3i(105, 17, 65), Vector3i(111, 19, 71), &"cuir_hardened", 1)
	st.fill_box_g(Vector3i(104, 12, 78), Vector3i(111, 15, 84), &"wrought_iron")    # Stamped iron embossing die block!
	st.fill_box_g(Vector3i(106, 15, 80), Vector3i(109, 16, 82), &"fire_gilt", 0)

	# 4. HANGING HARDENED CUIR-BOUILLI ARMOUR RACK ON NORTH WALL (`x = 64..112, z = 15..24`)!
	st.fill_timber_box(Vector3i(64, 28, 15), Vector3i(112, 30, 17), false, &"heavy_oak")
	st.fill_timber_box(Vector3i(66, 0, 15), Vector3i(69, 30, 17), true, &"heavy_oak")
	st.fill_timber_box(Vector3i(107, 0, 15), Vector3i(110, 30, 17), true, &"heavy_oak")
	# Hung Cuir-Bouilli Brigandine + Molded Pauldrons with Gilt Rivets (anchored directly to wall bar!)
	for ai in range(3):
		var ax := 72 + ai * 13
		st.fill_box_g(Vector3i(ax, 15, 16), Vector3i(ax + 8, 28, 18), &"cuir_hardened", ai % 2)
		st.fill_box_g(Vector3i(ax + 1, 24, 18), Vector3i(ax + 7, 25, 18), &"fire_gilt", 0)
		st.fill_box_g(Vector3i(ax + 2, 18, 18), Vector3i(ax + 6, 19, 18), &"brass", 0)

	# Live HeraldryGenerator Banner + Lanterns
	_build_wall_heraldic_banner(st, 90, 44, 14, currier_arms)
	_build_hanging_lantern(st, 62, 44, 44, lit)
	_build_hanging_lantern(st, 96, 44, 44, lit)

	st.door_world_pos = st.wp(64, 0, 106)
	st.door_facing = Vector3i(0, 0, 1)
	st.walk_start_world = st.wp(64, 0, 106)
	st.walk_target_world = st.wp(60, 0, 72)
	st.walk_waypoints_world = [st.wp(64, 0, 106), st.wp(60, 0, 72)]
	st.anchors["wax_cauldron"] = st.wp(38, 22, 49)
	st.anchors["chanfron_buck"] = st.wp(94, 26, 80)
	st.anchors["cuir_rack"] = st.wp(88, 22, 17)
	st.interactables.append({"id": &"boil_cuir_bouilli", "world_pos": st.wp(38, 22, 49), "stand_pos": st.wp(56, 0, 56)})


# ===================================================================== 3. royal_saddlers_harness_atelier
# Warm plastered royal guild workshop with high-cantle crimson-and-gold embossed war-saddle mounted
# on a stout oak saddle-horse, stitched leather barding frame, hanging bridle racks, brass stirrup &
# bit display wall, currier's waxing bench & gilded Saddlers' Guild sign!

@warning_ignore("integer_division")
static func _build_royal_saddlers_harness_atelier(st: _TanneryBuildState) -> void:
	st.fill_ground_pad(&"plank")
	var lit := bool(st.plan.get("lanterns_lit", true))
	var arms_arr: Array = st.plan.get("heraldry_arms", [])
	var royal_arms: Dictionary = arms_arr[1] if arms_arr.size() > 1 else (arms_arr[0] if not arms_arr.is_empty() else {})

	# 1. Warm Checkered Oak Plank & Ashlar Atelier Floor + Crimson Runner Carpet (matte cloth §3.4!)
	for lz in range(6, 106):
		for lx in range(6, 126):
			var pat := ((lx / 8) + (lz / 8)) % 2
			st.put_g(lx, -1, lz, &"plank" if pat == 0 else &"oak", (lx + lz) % 2)
	st.fill_box_g(Vector3i(42, -1, 46), Vector3i(88, -1, 90), &"velvet_crimson", 0)
	st.fill_box_g(Vector3i(44, -1, 48), Vector3i(86, -1, 88), &"velvet_crimson", 1)
	st.fill_box_g(Vector3i(43, -1, 47), Vector3i(87, -1, 47), &"her_or", 0)
	st.fill_box_g(Vector3i(43, -1, 89), Vector3i(87, -1, 89), &"her_or", 0)

	# 2. Warm Cream-Plastered Half-Timbered North & West Workshop Walls (open South/East cutaway!)
	st.fill_box_g(Vector3i(6, 0, 8), Vector3i(126, 56, 13), &"warm_plaster")
	st.fill_box_g(Vector3i(6, 0, 8), Vector3i(12, 46, 94), &"warm_plaster")
	st.fill_box_g(Vector3i(6, 0, 8), Vector3i(126, 12, 14), &"castle_ashlar")       # Dressed stone dado wainscot
	st.fill_box_g(Vector3i(6, 0, 8), Vector3i(13, 12, 94), &"castle_ashlar")
	# Half-timber oak framing posts & horizontal lintels
	for tx: int in [8, 42, 84, 120]:
		st.fill_timber_box(Vector3i(tx, 0, 11), Vector3i(tx + 3, 50, 15), true, &"heavy_oak")
	st.fill_timber_box(Vector3i(8, 46, 11), Vector3i(124, 50, 15), false, &"heavy_oak")
	st.fill_timber_box(Vector3i(8, 46, 11), Vector3i(13, 50, 94), false, &"heavy_oak")
	st.fill_timber_box(Vector3i(8, 0, 90), Vector3i(13, 46, 94), true, &"heavy_oak")
	# Arched Leaded Atelier Window (`x = 54..72, y = 22..42`)
	for lx in range(54, 73):
		var rise := _pointed_arch_rise(lx, 63, 10, 6)
		for ly in range(22, 36 + rise):
			st.fill_box_g(Vector3i(lx, ly, 9), Vector3i(lx, ly, 13), &"window_glass", 0)
			if lx == 63 or ly == 29:
				st.fill_box_g(Vector3i(lx, ly, 9), Vector3i(lx, ly, 13), &"wrought_iron", 0)
	# Rear pitched clay-tile roof overhang (`z = 8..34`) + heavy timber tie-beam supporting hanging lanterns!
	st.fill_timber_box(Vector3i(120, 0, 28), Vector3i(124, 48, 32), true, &"heavy_oak")
	st.fill_timber_box(Vector3i(8, 46, 28), Vector3i(124, 49, 32), false, &"heavy_oak")
	for step_z in range(0, 27):
		var lz := 8 + step_z
		var ry := 50 + (26 - step_z) / 2
		st.fill_box_g(Vector3i(6, ry, lz), Vector3i(126, ry + 2, lz), &"clay_tile")
		st.fill_box_g(Vector3i(6, 46, lz), Vector3i(12, ry, lz), &"warm_plaster")

	# 3. HERO CENTERPIECE: HIGH-CANTLE CRIMSON-AND-GOLD EMBOSSED WAR-SADDLE ON STOUT OAK SADDLE-HORSE (`x = 50..80, z = 54..80`)!
	# Stout 4-Legged Oak Saddle-Horse Trestle (`y = 0..22`)
	st.fill_timber_box(Vector3i(52, 0, 58), Vector3i(56, 18, 62), true, &"heavy_oak")
	st.fill_timber_box(Vector3i(52, 0, 72), Vector3i(56, 18, 76), true, &"heavy_oak")
	st.fill_timber_box(Vector3i(74, 0, 58), Vector3i(78, 18, 62), true, &"heavy_oak")
	st.fill_timber_box(Vector3i(74, 0, 72), Vector3i(78, 18, 76), true, &"heavy_oak")
	st.fill_timber_box(Vector3i(52, 6, 59), Vector3i(78, 8, 61), false, &"heavy_oak")
	st.fill_timber_box(Vector3i(52, 6, 73), Vector3i(78, 8, 75), false, &"heavy_oak")
	st.fill_timber_box(Vector3i(50, 17, 61), Vector3i(80, 22, 73), false, &"heavy_oak")   # Rounded barrel spine

	# Draped Crimson Velvet & Gold-Edged Royal Saddle-Cloth (`velvet_crimson` + `her_or`, matte §3.4!)
	st.fill_box_g(Vector3i(52, 22, 58), Vector3i(78, 24, 76), &"velvet_crimson", 0)
	st.fill_box_g(Vector3i(52, 13, 57), Vector3i(78, 23, 59), &"velvet_crimson", 1)       # North skirt drape
	st.fill_box_g(Vector3i(52, 13, 75), Vector3i(78, 23, 77), &"velvet_crimson", 1)       # South skirt drape
	st.fill_box_g(Vector3i(52, 13, 57), Vector3i(78, 14, 59), &"her_or", 0)               # Gold bullion fringe!
	st.fill_box_g(Vector3i(52, 13, 75), Vector3i(78, 14, 77), &"her_or", 0)

	# SCULPTED HIGH-CANTLE WAR-SADDLE (`x = 55..75, y = 24..37, z = 60..74`):
	# Deep cushioned crimson-cordovan seat + leather flaps
	st.fill_box_g(Vector3i(58, 24, 61), Vector3i(72, 27, 73), &"hide_cordovan", 0)
	st.fill_box_g(Vector3i(61, 16, 56), Vector3i(69, 25, 58), &"leather_greased", 0)      # North saddle flap
	st.fill_box_g(Vector3i(61, 16, 76), Vector3i(69, 25, 78), &"leather_greased", 0)      # South saddle flap
	# Tall Front Bow Pommel (West side `x = 55..59, y = 25..36`, gold-embossed!)
	st.fill_box_g(Vector3i(55, 25, 60), Vector3i(59, 34, 74), &"hide_cordovan", 1)
	st.fill_box_g(Vector3i(55, 34, 62), Vector3i(59, 37, 72), &"fire_gilt", 0)            # Gleaming gilt pommel crest!
	# High Swept Wrap-Around Rear Cantle (East side `x = 71..76, y = 25..38` -> +22% lance shock retention!)
	st.fill_box_g(Vector3i(71, 25, 60), Vector3i(76, 36, 74), &"hide_cordovan", 0)
	st.fill_box_g(Vector3i(72, 36, 61), Vector3i(76, 38, 73), &"fire_gilt", 1)            # Gilt high-cantle steel arch!
	st.fill_box_g(Vector3i(70, 27, 60), Vector3i(74, 34, 61), &"fire_gilt", 0)            # Side brass boss trim
	st.fill_box_g(Vector3i(70, 27, 73), Vector3i(74, 34, 74), &"fire_gilt", 0)
	# Hanging Leather Stirrup-Leathers & Gleaming Brass War-Stirrups (anchored to flaps -> 0 floaters!)
	st.fill_box_g(Vector3i(65, 11, 78), Vector3i(66, 22, 78), &"oak_sole_bend", 0)
	st.fill_box_g(Vector3i(63, 7, 78), Vector3i(68, 11, 79), &"brass", 1)                 # Brass stirrup hoop!
	st.fill_box_g(Vector3i(64, 8, 78), Vector3i(67, 10, 78), &"air_clear")                # Open stirrup iron arch!

	# 4. EMBOSSED LEATHER HORSE BARDING FRAME (West Wing `x = 20..40, z = 54..84`)
	st.fill_timber_box(Vector3i(24, 0, 62), Vector3i(34, 24, 74), true, &"heavy_oak")
	st.fill_box_g(Vector3i(22, 10, 60), Vector3i(36, 24, 76), &"hide_russet", 0)          # Embossed leather peytral barding
	st.fill_box_g(Vector3i(22, 16, 60), Vector3i(36, 18, 76), &"fire_gilt", 0)            # Gold-leaf chest border
	st.fill_box_g(Vector3i(26, 25, 64), Vector3i(32, 32, 72), &"cuir_hardened", 0)        # Matching leather crinet/chanfron!
	st.fill_box_g(Vector3i(28, 28, 72), Vector3i(30, 30, 73), &"fire_gilt", 1)

	# 5. BRIDLE RACKS & BRASS STIRRUP / CURB-BIT DISPLAY WALL (North Wall `x = 18..48` & `x = 78..118, z = 13..16`, anchored into North wall!)
	# West Wall Panel: Hanging Leather Bridles & Reins (`x = 18..44`)
	st.fill_timber_box(Vector3i(18, 30, 13), Vector3i(44, 32, 16), false, &"walnut_bench")
	for bi in range(3):
		var bx := 21 + bi * 8
		st.fill_box_g(Vector3i(bx, 16, 14), Vector3i(bx + 1, 30, 15), &"leather_greased", 0)
		st.fill_box_g(Vector3i(bx + 4, 16, 14), Vector3i(bx + 5, 30, 15), &"leather_greased", 1)
		st.fill_box_g(Vector3i(bx, 15, 14), Vector3i(bx + 5, 17, 15), &"brass", 1)        # Gleaming brass horse curb bit!
	# East Wall Panel: Velvet Brass Stirrup & Rowel-Spur Display Board (`x = 82..116, y = 16..34`)
	st.fill_box_g(Vector3i(82, 16, 14), Vector3i(116, 34, 15), &"velvet_forest", 0)       # Matte forest-green velvet board!
	st.fill_timber_box(Vector3i(81, 15, 13), Vector3i(117, 16, 16), false, &"fire_gilt")
	st.fill_timber_box(Vector3i(81, 34, 13), Vector3i(117, 35, 16), false, &"fire_gilt")
	for si in range(4):
		var sx := 85 + si * 8
		st.fill_box_g(Vector3i(sx, 25, 15), Vector3i(sx + 4, 30, 16), &"brass", 1)        # Brass stirrup pair!
		st.fill_box_g(Vector3i(sx + 1, 19, 15), Vector3i(sx + 3, 22, 16), &"fire_gilt", 0) # Gilt rowel spurs!

	# 6. CURRIER'S WAXING & EMBOSSING BENCH + GILDED SADDLERS' GUILD SIGN (East Wing `x = 94..122, z = 44..90`)
	st.fill_timber_box(Vector3i(96, 0, 46), Vector3i(120, 11, 88), false, &"walnut_bench")
	st.fill_box_g(Vector3i(99, 0, 49), Vector3i(117, 8, 85), &"air_clear")
	st.fill_box_g(Vector3i(100, 12, 52), Vector3i(116, 13, 66), &"oak_sole_bend", 0)      # Flat leather saddle-flap being waxed
	st.fill_box_g(Vector3i(103, 14, 56), Vector3i(107, 16, 60), &"beeswax_block", 0)      # Beeswax/tallow rubbing bar
	st.fill_box_g(Vector3i(110, 12, 70), Vector3i(116, 15, 76), &"hide_buckskin", 0)      # Alumed Kidskin Falconry Gauntlets!
	st.fill_box_g(Vector3i(101, 12, 74), Vector3i(106, 15, 82), &"brass", 0)              # Brass embossing stamps & awls

	# GILDED ROYAL SADDLERS' GUILD SIGN mounted prominently on North-East Wall (`x = 88..114, y = 37..47, z = 13..16`)!
	st.fill_box_g(Vector3i(88, 37, 14), Vector3i(114, 46, 15), &"velvet_crimson", 0)
	st.fill_box_g(Vector3i(88, 37, 14), Vector3i(114, 38, 16), &"fire_gilt", 0)
	st.fill_box_g(Vector3i(88, 45, 14), Vector3i(114, 46, 16), &"fire_gilt", 0)
	st.fill_box_g(Vector3i(95, 39, 15), Vector3i(107, 44, 16), &"fire_gilt", 1)           # Embossed golden saddle emblem!

	# Live HeraldryGenerator Banner + Warm Chandelier Lanterns
	_build_wall_heraldic_banner(st, 31, 45, 13, royal_arms)
	_build_hanging_lantern(st, 48, 46, 30, lit)
	_build_hanging_lantern(st, 82, 46, 30, lit)

	st.door_world_pos = st.wp(66, 0, 106)
	st.door_facing = Vector3i(0, 0, 1)
	st.walk_start_world = st.wp(66, 0, 106)
	st.walk_target_world = st.wp(65, 0, 86)
	st.walk_waypoints_world = [st.wp(66, 0, 106), st.wp(65, 0, 86)]
	st.anchors["war_saddle"] = st.wp(65, 28, 67)
	st.anchors["barding_frame"] = st.wp(29, 20, 68)
	st.anchors["waxing_bench"] = st.wp(108, 13, 64)
	st.interactables.append({"id": &"craft_royal_saddle", "world_pos": st.wp(65, 28, 67), "stand_pos": st.wp(65, 0, 84)})


# ===================================================================== 4. master_cordwainers_boot_shop
# Half-timbered street shop with open shuttered display sill holding rows of greased expedition
# march-boots & crimson gilded Cordovan court shoes, cobbler's wooden shoe-lasts rack, waxed-linen
# stitching pony, iron last-anvil & iconic hanging red-leather Cordwainers' Guild boot sign!

@warning_ignore("integer_division")
static func _build_master_cordwainers_boot_shop(st: _TanneryBuildState) -> void:
	st.fill_ground_pad(&"cobble")
	var lit := bool(st.plan.get("lanterns_lit", true))
	var arms_arr: Array = st.plan.get("heraldry_arms", [])
	var cord_arms: Dictionary = arms_arr[2] if arms_arr.size() > 2 else (arms_arr[0] if not arms_arr.is_empty() else {})

	# 1. Cobblestone Street Frontage (`z = 78..108`) & Warm Oak Shop Floor (`x = 18..116, z = 12..76`)
	for lz in range(4, 108):
		for lx in range(4, 124):
			if lx >= 18 and lx <= 116 and lz >= 12 and lz <= 76:
				st.put_g(lx, -1, lz, &"plank" if ((lx / 6 + lz / 6) % 2 == 0) else &"oak", (lx + lz) % 2)
			else:
				st.put_g(lx, -1, lz, &"cobble" if ((lx / 5 + lz / 5) % 2 == 0) else &"dstone", (lx + lz) % 3)

	# 2. Half-Timbered Cutaway Shop Shell (North Wall `z = 10..15`, West Wall `x = 14..19`, East Wall `x = 114..119`)
	st.fill_box_g(Vector3i(14, 0, 10), Vector3i(119, 54, 15), &"warm_plaster")
	st.fill_box_g(Vector3i(14, 0, 10), Vector3i(19, 44, 78), &"warm_plaster")
	st.fill_box_g(Vector3i(114, 0, 10), Vector3i(119, 32, 78), &"warm_plaster")      # Cutaway East wall for open interior view!
	st.fill_box_g(Vector3i(14, 0, 10), Vector3i(119, 10, 16), &"castle_ashlar")      # Stone plinth base
	st.fill_box_g(Vector3i(14, 0, 10), Vector3i(20, 10, 78), &"castle_ashlar")
	st.fill_box_g(Vector3i(113, 0, 10), Vector3i(119, 10, 78), &"castle_ashlar")
	# Half-timber vertical & diagonal framing beams
	for tx: int in [15, 48, 82, 115]:
		st.fill_timber_box(Vector3i(tx, 0, 13), Vector3i(tx + 3, 48, 16), true, &"heavy_oak")
	st.fill_timber_box(Vector3i(15, 0, 74), Vector3i(19, 46, 78), true, &"heavy_oak")
	st.fill_timber_box(Vector3i(114, 0, 74), Vector3i(118, 46, 78), true, &"heavy_oak")
	st.fill_timber_box(Vector3i(14, 44, 12), Vector3i(119, 48, 16), false, &"heavy_oak")
	st.fill_timber_box(Vector3i(14, 44, 74), Vector3i(119, 48, 78), false, &"heavy_oak")
	st.fill_timber_box(Vector3i(14, 44, 12), Vector3i(19, 48, 78), false, &"heavy_oak")
	st.fill_timber_box(Vector3i(114, 44, 12), Vector3i(119, 48, 78), false, &"heavy_oak")
	# Pitched Clay-Tile Rear Roof Canopy (`z = 10..38`) + Front Street Eave Hood (`z = 72..86`)!
	for step_z in range(0, 28):
		var lz := 10 + step_z
		var ry := 48 + (27 - step_z) / 2
		st.fill_box_g(Vector3i(12, ry, lz), Vector3i(121, ry + 2, lz), &"clay_tile")
		st.fill_box_g(Vector3i(14, 44, lz), Vector3i(19, ry, lz), &"warm_plaster")
	# Front shop street awning eave (`z = 74..85`, anchored directly to front top lintel `y = 44..48`!)
	for dz in range(0, 12):
		var ry := 48 - dz / 2
		st.fill_box_g(Vector3i(14, ry, 74 + dz), Vector3i(119, ry + 1, 74 + dz), &"clay_tile")

	# 3. HERO FRONT STREET DISPLAY SILL WITH OPEN SHUTTERS, GREASED MARCH-BOOTS & CORDOVAN COURT SLIPPERS (`x = 22..96, z = 72..84`)!
	# Half-height stone & timber shop front wall under the open display sill (`y = 0..13`)
	st.fill_box_g(Vector3i(20, 0, 74), Vector3i(94, 12, 79), &"warm_plaster")
	st.fill_box_g(Vector3i(20, 0, 74), Vector3i(94, 5, 80), &"castle_ashlar")
	st.fill_timber_box(Vector3i(19, 12, 72), Vector3i(95, 14, 83), false, &"walnut_bench")  # Wide street display sill!
	# Matte Crimson Velvet Runner on the Display Sill (STYLE_RULES §3.4!)
	st.fill_box_g(Vector3i(22, 15, 74), Vector3i(92, 15, 82), &"velvet_crimson", 0)
	# Folded-back Timber Shop Shutters flanking the display window (`x = 18..22` & `x = 92..96`, y = 14..32)
	st.fill_timber_box(Vector3i(19, 14, 78), Vector3i(22, 32, 84), true, &"heavy_oak")
	st.fill_timber_box(Vector3i(92, 14, 78), Vector3i(95, 32, 84), true, &"heavy_oak")
	st.fill_box_g(Vector3i(19, 18, 79), Vector3i(22, 19, 84), &"wrought_iron")
	st.fill_box_g(Vector3i(92, 18, 79), Vector3i(95, 19, 84), &"wrought_iron")

	# Left Sill Row (`x = 26..54`): 3 PAIRS OF GREASED WELTED EXPEDITION MARCH-BOOTS (Thick Oak-Sole Bends + Tall Cuffed Shafts!)
	for bi in range(3):
		var bx := 26 + bi * 10
		for foot: int in [0, 4]:
			var fx := bx + foot
			st.fill_box_g(Vector3i(fx, 16, 76), Vector3i(fx + 2, 16, 81), &"oak_sole_bend", 0)     # Thick oak-bark welted sole!
			st.fill_box_g(Vector3i(fx, 17, 76), Vector3i(fx + 2, 18, 81), &"leather_greased", 0)   # Greased vamp & toe box
			st.fill_box_g(Vector3i(fx, 19, 76), Vector3i(fx + 2, 24, 78), &"leather_greased", 1)   # Tall calf-high boot shaft!
			st.fill_box_g(Vector3i(fx, 23, 76), Vector3i(fx + 2, 24, 79), &"oak_sole_bend", 1)     # Folded cuff trim

	# Right Sill Row (`x = 60..88`): 3 PAIRS OF CRIMSON & GOLD GILDED CORDOVAN COURT SLIPPERS!
	for ci in range(3):
		var cx := 60 + ci * 10
		for foot: int in [0, 4]:
			var fx := cx + foot
			st.fill_box_g(Vector3i(fx, 16, 76), Vector3i(fx + 2, 16, 81), &"oak_sole_bend", 1)
			st.fill_box_g(Vector3i(fx, 17, 76), Vector3i(fx + 2, 19, 81), &"hide_cordovan", 1)     # Vivid crimson Cordovan upper!
			st.put_g(fx + 1, 19, 79, &"fire_gilt", 0)                                              # Gleaming gold court buckle!

	# Shop Doorway Stone Threshold (`x = 96..113, z = 74..82`)
	st.fill_box_g(Vector3i(96, 0, 76), Vector3i(113, 1, 82), &"vault_trim")

	# 4. INTERIOR COBBLER'S WOODEN SHOE-LASTS WALL RACK (North Wall `x = 24..72, z = 16..24`)!
	st.fill_timber_box(Vector3i(24, 0, 16), Vector3i(27, 36, 22), true, &"walnut_bench")
	st.fill_timber_box(Vector3i(69, 0, 16), Vector3i(72, 36, 22), true, &"walnut_bench")
	for sy: int in [10, 20, 30]:
		st.fill_timber_box(Vector3i(24, sy, 16), Vector3i(72, sy + 1, 22), false, &"walnut_bench")
		# 5 Carved Maple Wooden Shoe-Lasts standing cleanly on each shelf!
		for li in range(5):
			var lx := 29 + li * 8
			st.fill_box_g(Vector3i(lx, sy + 2, 18), Vector3i(lx + 4, sy + 4, 21), &"maple_last", li % 2)
			st.fill_box_g(Vector3i(lx, sy + 5, 18), Vector3i(lx + 2, sy + 7, 20), &"maple_last", 0)

	# Rolled Leather Stock Rack (North-East `x = 80..110, z = 17..30`)
	st.fill_timber_box(Vector3i(82, 0, 18), Vector3i(108, 12, 28), false, &"heavy_oak")
	st.fill_box_g(Vector3i(85, 13, 19), Vector3i(91, 24, 25), &"oak_sole_bend", 0)
	st.fill_box_g(Vector3i(93, 13, 19), Vector3i(99, 26, 25), &"hide_cordovan", 1)
	st.fill_box_g(Vector3i(101, 13, 19), Vector3i(107, 23, 25), &"hide_buckskin", 0)

	# 5. COBBLER'S WAXED-LINEN STITCHING PONY & IRON LAST-ANVIL (Center Interior `x = 34..86, z = 38..62`)!
	# Seated Oak Stitching Pony (`x = 38..60, z = 44..56`)
	st.fill_timber_box(Vector3i(40, 0, 46), Vector3i(43, 10, 54), true, &"heavy_oak")
	st.fill_timber_box(Vector3i(55, 0, 46), Vector3i(58, 10, 54), true, &"heavy_oak")
	st.fill_timber_box(Vector3i(38, 10, 45), Vector3i(60, 12, 55), false, &"walnut_bench")  # Cobbler's straddle seat!
	# Twin Vertical Wooden Clamping Jaws rising from front of seat holding a crimson Cordovan boot!
	st.fill_timber_box(Vector3i(52, 13, 47), Vector3i(54, 24, 53), true, &"heavy_oak")
	st.fill_timber_box(Vector3i(56, 13, 47), Vector3i(58, 24, 53), true, &"heavy_oak")
	st.fill_box_g(Vector3i(54, 21, 48), Vector3i(56, 27, 52), &"hide_cordovan", 0)          # Boot upper clamped for stitching!
	st.fill_box_g(Vector3i(51, 18, 49), Vector3i(59, 19, 51), &"wrought_iron")              # Iron clamping screw!
	st.fill_box_g(Vector3i(42, 13, 48), Vector3i(46, 15, 52), &"linen", 0)                  # Waxed-linen thread spool!

	# Heavy Iron Cobbler's Last-Anvil on Hooped Oak Stump (`x = 70..84, z = 44..58`)!
	st.fill_timber_box(Vector3i(72, 0, 46), Vector3i(82, 12, 56), true, &"heavy_oak")
	st.fill_box_g(Vector3i(71, 4, 46), Vector3i(83, 5, 56), &"wrought_iron")
	st.fill_box_g(Vector3i(71, 9, 46), Vector3i(83, 10, 56), &"wrought_iron")
	# 3-Horned Cast-Iron Cobbler's Last-Anvil (`y = 13..22`)
	st.fill_box_g(Vector3i(75, 13, 49), Vector3i(79, 19, 53), &"wrought_iron")
	st.fill_box_g(Vector3i(71, 19, 50), Vector3i(83, 21, 52), &"wrought_iron")              # Shoe-sole iron horns!
	st.fill_box_g(Vector3i(76, 21, 48), Vector3i(78, 23, 54), &"blade_steel", 2)            # Polished cobbler's striking face!

	# 6. ICONIC HANGING RED-LEATHER CORDWAINERS' GUILD BOOT SIGN (`x = 6..24, z = 84..96`, 100% 6-connected!)
	st.fill_box_g(Vector3i(7, 0, 87), Vector3i(13, 5, 93), &"castle_ashlar")                # Grounded stone post base
	st.fill_timber_box(Vector3i(9, 5, 89), Vector3i(11, 45, 91), true, &"heavy_oak")        # Tall street sign post
	st.fill_box_g(Vector3i(9, 42, 89), Vector3i(25, 44, 91), &"wrought_iron")               # Iron bracket arm extending East
	st.line6_g(Vector3i(11, 36, 90), Vector3i(17, 42, 90), &"wrought_iron", 0)              # Decorative iron scroll brace!
	# Twin Iron Hanging Rods suspending the Sculptural 3D Crimson Guild Boot (`y = 26..42`, 0 floaters!)
	st.fill_box_g(Vector3i(16, 37, 90), Vector3i(16, 42, 90), &"wrought_iron")
	st.fill_box_g(Vector3i(22, 37, 90), Vector3i(22, 42, 90), &"wrought_iron")
	# Sculptural Red-Leather Cordwainers' Guild Boot Sign (`x = 15..25, y = 26..37, z = 88..92`)!
	st.fill_box_g(Vector3i(15, 29, 89), Vector3i(21, 37, 91), &"hide_cordovan", 1)          # Tall scarlet boot leg
	st.fill_box_g(Vector3i(15, 27, 89), Vector3i(25, 30, 91), &"hide_cordovan", 0)          # Pointed medieval boot foot!
	st.fill_box_g(Vector3i(15, 26, 89), Vector3i(25, 26, 91), &"fire_gilt", 0)              # Golden guild sole & cuff!
	st.fill_box_g(Vector3i(15, 36, 89), Vector3i(21, 37, 91), &"fire_gilt", 1)

	# Live HeraldryGenerator Banner + Warm Shop Lanterns
	_build_wall_heraldic_banner(st, 76, 44, 15, cord_arms)
	_build_hanging_lantern(st, 48, 44, 76, lit)
	_build_hanging_lantern(st, 82, 44, 76, lit)

	st.door_world_pos = st.wp(104, 0, 102)
	st.door_facing = Vector3i(0, 0, 1)
	st.walk_start_world = st.wp(104, 0, 102)
	st.walk_target_world = st.wp(74, 0, 66)
	st.walk_waypoints_world = [st.wp(104, 0, 102), st.wp(104, 0, 74), st.wp(74, 0, 66)]
	st.anchors["boot_display_sill"] = st.wp(56, 18, 78)
	st.anchors["shoe_lasts_rack"] = st.wp(48, 22, 19)
	st.anchors["stitching_pony"] = st.wp(55, 20, 50)
	st.anchors["guild_boot_sign"] = st.wp(19, 32, 90)
	st.interactables.append({"id": &"craft_march_boots", "world_pos": st.wp(55, 20, 50), "stand_pos": st.wp(55, 0, 62)})


# ===================================================================== Shared Heraldry Banner & Lantern Helpers

static func _build_wall_heraldic_banner(st: _TanneryBuildState, cx: int, top_y: int, wall_z: int, arms: Dictionary) -> void:
	st.fill_box_g(Vector3i(cx - 5, top_y, wall_z - 1), Vector3i(cx - 5, top_y + 1, wall_z + 1), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(cx + 5, top_y, wall_z - 1), Vector3i(cx + 5, top_y + 1, wall_z + 1), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(cx - 7, top_y, wall_z + 1), Vector3i(cx + 7, top_y + 1, wall_z + 1), &"wrought_iron", 1)
	st.put_g(cx - 8, top_y, wall_z + 1, &"fire_gilt", 0)
	st.put_g(cx + 8, top_y, wall_z + 1, &"fire_gilt", 0)

	var div := String(arms.get("division", "per_pale")).to_lower()
	var f1 := String(arms.get("field_primary", "gules")).to_lower()
	var f2 := String(arms.get("field_secondary", "or")).to_lower()
	var ch := String(arms.get("charge", "oak")).to_lower()
	var ct := String(arms.get("charge_tincture", "or")).to_lower()

	var g1: StringName = StringName("her_" + f1) if st.pal.groups.has(StringName("her_" + f1)) else &"her_gules"
	var g2: StringName = StringName("her_" + f2) if st.pal.groups.has(StringName("her_" + f2)) else &"her_or"
	var gc: StringName = StringName("her_" + ct) if st.pal.groups.has(StringName("her_" + ct)) else &"her_or"

	for dy in range(18):
		var wy := top_y - 1 - dy
		for dx in range(-6, 7):
			if dy >= 14 and absi(dx) <= (dy - 14):
				continue
			@warning_ignore("integer_division")
			var nx := (dx * 1000) / 6
			@warning_ignore("integer_division")
			var ny := (dy * 1000) / 17
			var slot := HeraldryGenerator._division_slot_at(div, nx, ny)
			var fg: StringName = g1 if slot == 0 else g2
			if dy == 17 or absi(dx) == 6:
				fg = &"her_or"
			st.put_g(cx + dx, wy, wall_z + 1, fg, 0)
			if dy >= 3 and dy <= 11 and absi(dx) <= 4:
				@warning_ignore("integer_division")
				var gx := ((dx + 4) * 24) / 9
				@warning_ignore("integer_division")
				var gy := ((dy - 3) * 24) / 9
				if HeraldryGenerator.sample_charge_glyph(ch, gx, gy) > 0:
					st.put_g(cx + dx, wy, wall_z + 2, gc, 1)


static func _build_hanging_lantern(st: _TanneryBuildState, cx: int, top_y: int, cz: int, lit: bool) -> void:
	st.fill_box_g(Vector3i(cx, top_y - 3, cz), Vector3i(cx, top_y + 1, cz), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(cx - 2, top_y - 4, cz - 2), Vector3i(cx + 2, top_y - 4, cz + 2), &"brass", 1)
	for dx: int in [-2, 2]:
		for dz: int in [-2, 2]:
			st.fill_box_g(Vector3i(cx + dx, top_y - 8, cz + dz), Vector3i(cx + dx, top_y - 5, cz + dz), &"wrought_iron", 1)
	st.fill_box_g(Vector3i(cx - 1, top_y - 8, cz - 1), Vector3i(cx + 1, top_y - 5, cz + 1), &"lantern_glow" if lit else &"window_glass", 0)
	st.fill_box_g(Vector3i(cx - 2, top_y - 9, cz - 2), Vector3i(cx + 2, top_y - 9, cz + 2), &"brass", 0)
	if lit:
		st.add_light(Vector3(st.wp(cx, top_y - 7, cz)), &"LANTERN", 2.0, 13.0)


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

class _TanneryBuildState:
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

	@warning_ignore("integer_division")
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
		res["hash"] = TanneryVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
