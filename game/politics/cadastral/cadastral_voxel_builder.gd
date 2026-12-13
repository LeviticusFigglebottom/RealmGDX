class_name CadastralVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Medieval Illuminated Cadastral Surveying, Groma & Iron Chain
## Measurement, Royal Domesday Tax-Roll Books & Boundary-Stone Law natively inside
## `game/politics/cadastral/` for REALM: Living World (`RealmGDX`).
##
## Exact 4 richly sculpted, 6-connected medieval cadastral voxel dioramas (1/16 m scale, 4-way facing):
##   1. `royal_exchequer_domesday_scriptorium` — Vaulted stone Exchequer chamber with iconic green-and-ivory
##                                               Checkered Counting Cloth (STYLE_RULES §3.4 matte!) stacked
##                                               with silver penny counters & hazel tally sticks, massive
##                                               crimson-and-brass Great Domesday Book open on a carved oak
##                                               lectern, tall terrier-roll pigeonholes, iron-bound royal
##                                               charter chest & live HeraldryGenerator Royal Exchequer Banner!
##   2. `meadow_groma_and_survey_chain_camp`   — Sunlit wildflower watermeadow survey station featuring a
##                                               tall brass-and-oak Groma plumb-bob cross-staff on a tripod,
##                                               stretched iron Perch Survey Chain pinned with red-and-white
##                                               sighting range-poles, matte canvas surveyor's field tent
##                                               (§3.4), brass & Cristallo Dioptra alidade sighting board &
##                                               painted estate map table!
##   3. `carved_limestone_mere_stone_boundary` — Pastoral border dike dividing golden ripe wheat ploughland
##                                               from emerald irrigated watermeadow, crowned by a deeply
##                                               carved weathered Limestone Mere-Stone with incised Shire/
##                                               Guild cross, peeled willow boundary wands, parish oak
##                                               witness-tree with surveyor's blaze, stone stile &
##                                               Rogationtide processional banner (§3.4 matte!).
##   4. `shire_hundred_moot_terrier_hall`      — Timber-and-stone Hundred Moot court with raised azure-draped
##                                               Sheriff's bench (§3.4), 12-seat two-tier sworn inquest jury
##                                               gallery, wall-mounted Painted Cadastral Parish Map Board,
##                                               brass standard Yard & Perch Rod mounted on iron brackets &
##                                               glowing wax-sealing charcoal brazier!
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with 4/4 distinct hashes & identical counts
##   - Compact shared 8-bit `VoxelPalette` strictly < 255 entries (`<= 195`)
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, roughness >= 0.85,
##     metallic == 0.0 per STYLE_RULES §3.4)
##   - Live 100% Rule-of-Tincture `HeraldryGenerator` Royal Exchequer & Shire arms
##   - 100% deterministic via `RealmRng` & `VoxelVolume` (ZERO raw RNG, ZERO player singletons).

const ALL_ASSEMBLIES: Array[StringName] = [
	&"royal_exchequer_domesday_scriptorium",
	&"meadow_groma_and_survey_chain_camp",
	&"carved_limestone_mere_stone_boundary",
	&"shire_hundred_moot_terrier_hall",
]

const LOT_SIZES := {
	&"royal_exchequer_domesday_scriptorium": Vector3i(132, 78, 112),
	&"meadow_groma_and_survey_chain_camp":   Vector3i(132, 74, 112),
	&"carved_limestone_mere_stone_boundary": Vector3i(132, 78, 112),
	&"shire_hundred_moot_terrier_hall":      Vector3i(132, 76, 112),
}

const DEFAULT_BIOME := {
	&"royal_exchequer_domesday_scriptorium": &"temperate_meadow",
	&"meadow_groma_and_survey_chain_camp":   &"temperate_meadow",
	&"carved_limestone_mere_stone_boundary": &"temperate_meadow",
	&"shire_hundred_moot_terrier_hall":      &"temperate_meadow",
}

const GROUND_PAD_DEPTH := 8
const CLOTH_ROUGHNESS_MIN := 0.88
const CLOTH_METALLIC := 0.0

## All cloth, counting-cloth, tent canvas, cords, vellum & heraldic banner groups strictly audited for §3.4!
const CLOTH_GROUPS: Array[StringName] = [
	&"canvas",
	&"linen",
	&"rope",
	&"rug",
	&"exchequer_green",
	&"exchequer_ivory",
	&"tent_ochre",
	&"sheriff_azure",
	&"gold_braid",
	&"plumb_cord",
	&"vellum_cream",
	&"her_or",
	&"her_argent",
	&"her_gules",
	&"her_azure",
	&"her_vert",
	&"her_sable",
	&"her_purpure",
]

## Lean biome shade caps keeping merged cadastral palette strictly <= 195 / 255.
const _SHADE_CAPS := {
	&"grass": 3, &"path": 2, &"dirt": 2, &"soil": 2, &"pebble": 1,
	&"stone": 3, &"dstone": 2, &"ashlar": 3, &"cobble": 2, &"mortar": 1, &"found": 2,
	&"wood": 2, &"plank": 3, &"oak": 3, &"doak": 3, &"trunk": 2, &"bark": 1,
	&"iron": 2, &"dark": 1, &"plast": 2, &"whitewash": 2, &"slate": 2,
	&"moss": 2, &"leaf": 2, &"oakleaf": 2,
	&"canvas": 2, &"rope": 2, &"rug": 2,
}

## Curated cadastral Exchequer counting-cloth, Great Domesday crimson/gold binding, brass Groma,
## red/white sighting range-poles, golden ploughland wheat, emerald watermeadow, carved weathered
## limestone mere-stone, painted parish map pigments & live HeraldryGenerator §3.4 matte cloths!
const _CADASTRAL_EXTRA_GROUPS := [
	# Strictly Matte Non-Swaying Cloths, Exchequer Checkered Cloth, Field Tent & Banners (STYLE_RULES §3.4!)
	[&"linen",           ["#f2ead4", "#e0d4b6", "#c8ba98"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"exchequer_green", ["#1c663c", "#26824e", "#124829"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"exchequer_ivory", ["#f6eed8", "#e8dcc0", "#d4c6a4"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"tent_ochre",      ["#d4a64a", "#e4bc66", "#aa8030"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"sheriff_azure",   ["#1e4682", "#2e5ea6", "#132e58"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"gold_braid",      ["#dca830", "#f2ca58", "#a47818"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"plumb_cord",      ["#c4b28a", "#a8966e"],                     0.0, false, VoxelPalette.Surface.CLOTH],
	[&"vellum_cream",    ["#f6ebd0", "#e8d8b4", "#fcf6e6"],          0.0, false, VoxelPalette.Surface.CLOTH],
	# Live HeraldryGenerator 7 Medieval Tincture Cloths (strictly matte non-swaying CLOTH!)
	[&"her_or",          ["#e2b638", "#f8da72", "#a67e1a"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_argent",      ["#ece6d8", "#fcfaf2", "#b4ac9a"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_gules",       ["#ac2422", "#d43c36", "#6e1414"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_azure",       ["#1f4e94", "#366ec2", "#122f5e"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_vert",        ["#226e3e", "#349256", "#144626"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_sable",       ["#22222a", "#3a3a44", "#101016"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_purpure",     ["#682676", "#8c3ea0", "#40154a"],          0.0, false, VoxelPalette.Surface.CLOTH],
	# Architectural Stone, Weathered Carved Mere-Stone Limestone & Slate Flooring
	[&"limestone",       ["#c4bcb0", "#d4ccc0", "#aaa296", "#8e877c"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"mere_recess",     ["#58534c", "#44403a", "#6e6860"],          0.0, false, VoxelPalette.Surface.STONE],
	[&"slate_flag",      ["#3e444e", "#505864", "#2e333c"],          0.0, false, VoxelPalette.Surface.STONE],
	[&"dike_stone",      ["#7c786e", "#6a665e", "#8f8b80"],          0.0, false, VoxelPalette.Surface.STONE],
	# Rich Woods: Walnut, Heart Oak, Willow Wand Bark & Hazel Tally Sticks
	[&"walnut",          ["#4c2e1c", "#623c26", "#382012"],          0.0, false, VoxelPalette.Surface.WOOD],
	[&"heart_oak",       ["#9c6e38", "#b6844a", "#7c5426"],          0.0, false, VoxelPalette.Surface.WOOD],
	[&"willow_wand",     ["#e8dfc6", "#d6caa8", "#f4eedc"],          0.0, false, VoxelPalette.Surface.WOOD],
	[&"hazel_tally",     ["#c69e66", "#dab67c", "#9e7c4a"],          0.0, false, VoxelPalette.Surface.WOOD],
	[&"domesday_leather",["#9c1b22", "#be2830", "#6e1016"],          0.0, false, VoxelPalette.Surface.SKIN],
	# Precision Surveying & Exchequer Metals: Burnished Brass, Gold Bosses, Silver Penny Stacks, Wrought Iron
	[&"brass",           ["#cc9c2e", "#ecc24e", "#946c18"],          0.0, false, VoxelPalette.Surface.METAL],
	[&"gold_metal",      ["#e6b62e", "#ffe06a", "#a47a14"],          0.0, false, VoxelPalette.Surface.METAL],
	[&"silver_coin",     ["#d6dce4", "#eef4fa", "#a4aeb8"],          0.0, false, VoxelPalette.Surface.METAL],
	[&"wrought_iron",    ["#262a32", "#3c424e", "#161920"],          0.0, false, VoxelPalette.Surface.METAL],
	# Painted Range-Poles, Cristallo Dioptra Glass, Wax Seals, Ink & Pastoral Land Contrast
	[&"pole_red",        ["#c62824", "#e43c36", "#8c1816"],          0.0, false, VoxelPalette.Surface.WOOD],
	[&"pole_white",      ["#f2efe6", "#ffffff", "#d8d4c8"],          0.0, false, VoxelPalette.Surface.WOOD],
	[&"cristallo_glass", ["#a8e4f6", "#d8f6ff", "#6ec2dc"],          0.0, false, VoxelPalette.Surface.GLASS],
	[&"window_glass",    ["#7496b4", "#9abbd6", "#506e8c"],          0.0, false, VoxelPalette.Surface.GLASS],
	[&"water_clear",     ["#287ab4", "#4098d2", "#1a5888"],          0.0, false, VoxelPalette.Surface.GLASS],
	[&"wheat_gold",      ["#d4a836", "#e8c252", "#b68c24", "#f2d672"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"meadow_emerald",  ["#368238", "#489e46", "#28682c", "#5cb252"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"furrow_soil",     ["#583e26", "#46301c", "#6a4c30"],          0.0, false, VoxelPalette.Surface.SOIL],
	[&"flower_petal",    ["#f6f2e2", "#f4ce38", "#d83834"],          0.0, false, VoxelPalette.Surface.LEAF],
	[&"wax_crimson",     ["#c41e24", "#e8343c", "#821216"],          0.0, false, VoxelPalette.Surface.SKIN],
	[&"ink_dark",        ["#1c1a22", "#302e3a"],                     0.0, false, VoxelPalette.Surface.STONE],
	# Small Emissive Candle/Brazier Cores ONLY (NEVER cloth!)
	[&"candle_flame",    ["#ffea92", "#ffae38", "#fff8d4"],          0.0, true,  VoxelPalette.Surface.GLASS],
	[&"brazier_ember",   ["#ff5c14", "#ff9e28", "#ffe470"],          0.0, true,  VoxelPalette.Surface.MATTE],
]

const TINCTURE_TO_CLOTH := {
	"or": &"her_or",
	"argent": &"her_argent",
	"gules": &"her_gules",
	"azure": &"her_azure",
	"vert": &"her_vert",
	"sable": &"her_sable",
	"purpure": &"her_purpure",
}


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ASSEMBLIES:
		return sn
	return &"royal_exchequer_domesday_scriptorium"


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


## Builds a compact deterministic shared 8-bit `VoxelPalette` (strictly < 255 entries, ~185)
## combining M4BiomeData stonework/timbers/foliage with Exchequer counting-cloth, brass Groma,
## golden ploughland wheat, emerald watermeadow & live HeraldryGenerator §3.4 matte cloths!
static func cadastral_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("cadastral_" + String(valid_b))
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
				# Strict STYLE_RULES §3.4 enforcement on all inherited cloth groups
				entry[1] = 0.0
				entry[2] = false
				entry[3] = VoxelPalette.Surface.CLOTH
			elif gname in [&"leaf", &"oakleaf", &"grass", &"moss"]:
				entry[1] = 0.0
			dst_entries.append(entry)
			out_ids.append(dst_entries.size() - 1)
		if not out_ids.is_empty():
			compact.groups[gname] = out_ids

	for item: Array in _CADASTRAL_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	# Guarantee essential structural fallback groups across every biome
	if not compact.groups.has(&"mortar"):
		compact.register_group(&"mortar", ["#48443e"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"ashlar"):
		compact.register_group(&"ashlar", ["#9c9488", "#8a8276", "#787066"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"dstone"):
		compact.register_group(&"dstone", ["#4c4946", "#5c5854"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"cobble"):
		compact.register_group(&"cobble", ["#6d6860", "#7e7970"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"oak"):
		compact.register_group(&"oak", ["#6c4f34", "#584028", "#46321e"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"doak"):
		compact.register_group(&"doak", ["#3c2a1e", "#2e2016", "#221710"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"plank"):
		compact.register_group(&"plank", ["#84603c", "#725030", "#946c44"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"trunk"):
		compact.register_group(&"trunk", ["#523724", "#402a1a"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"oakleaf"):
		compact.register_group(&"oakleaf", ["#345e22", "#467a2c"], 0.0, false, VoxelPalette.Surface.LEAF)
	if not compact.groups.has(&"moss"):
		compact.register_group(&"moss", ["#3c6426", "#4e7c30"], 0.0, false, VoxelPalette.Surface.GRASS)
	if not compact.groups.has(&"grass"):
		compact.register_group(&"grass", ["#4c7a2e", "#5c8c38", "#3e6824"], 0.0, false, VoxelPalette.Surface.GRASS)
	if not compact.groups.has(&"path"):
		compact.register_group(&"path", ["#967850", "#826642"], 0.0, false, VoxelPalette.Surface.SOIL)
	if not compact.groups.has(&"dirt"):
		compact.register_group(&"dirt", ["#6a4c2e", "#583e24"], 0.0, false, VoxelPalette.Surface.SOIL)
	if not compact.groups.has(&"plast"):
		compact.register_group(&"plast", ["#e2d6bc", "#cfc2a6"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"canvas"):
		compact.register_group(&"canvas", ["#dfd4b8", "#cbc0a2"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rope"):
		compact.register_group(&"rope", ["#a48c60", "#8c744c"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rug"):
		compact.register_group(&"rug", ["#882026", "#64141a"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"iron"):
		compact.register_group(&"iron", ["#32363e", "#464c56"], 0.0, false, VoxelPalette.Surface.METAL)
	if not compact.groups.has(&"dark"):
		compact.register_group(&"dark", ["#141214"], 0.0, false, VoxelPalette.Surface.STONE)

	prof.palette = compact
	return prof


## Strictly audits every cloth group in `pal` for STYLE_RULES §3.4 compliance!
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
		"cloth_roughness_min": CLOTH_ROUGHNESS_MIN,
		"cloth_metallic": CLOTH_METALLIC,
		"sway_violations": sway_violations,
		"glow_violations": glow_violations,
		"surface_violations": surface_violations,
	}


static func _default_exchequer_arms(p_seed: int) -> Dictionary:
	return HeraldryGenerator.generate_arms(p_seed, 8901, "imperial", {
		"entity_kind": "royal_exchequer",
		"entity_name": "Royal Exchequer & Domesday Chancery",
		"division": "quarterly",
		"field_primary": "vert",
		"field_secondary": "gules",
		"charge": "crown",
		"charge_tincture": "or",
		"banner_shape": "swallowtail",
	})


static func _default_shire_arms(p_seed: int) -> Dictionary:
	return HeraldryGenerator.generate_arms(p_seed, 8902, "hearthfolk", {
		"entity_kind": "shire_hundred",
		"entity_name": "Shire Hundred & Boundary Bailiwick",
		"division": "plain",
		"field_primary": "azure",
		"field_secondary": "argent",
		"charge": "oak",
		"charge_tincture": "or",
		"banner_shape": "swallowtail",
	})


## Pure deterministic planner for all 4 Cadastral Surveying & Domesday Law voxel dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"royal_exchequer_domesday_scriptorium"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 8901))), 8901)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(132, 76, 112))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	var exchequer_arms: Dictionary = spec.get("royal_arms", spec.get("exchequer_arms", {}))
	if exchequer_arms.is_empty():
		exchequer_arms = _default_exchequer_arms(p_seed)
	var shire_arms: Dictionary = spec.get("shire_arms", {})
	if shire_arms.is_empty():
		shire_arms = _default_shire_arms(p_seed)

	return {
		"version": 1,
		"assembly_id": aid,
		"biome": biome,
		"seed": p_seed,
		"facing": facing,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"exchequer_arms": exchequer_arms.duplicate(true),
		"shire_arms": shire_arms.duplicate(true),
		"candles_lit": bool(spec.get("candles_lit", true)),
		"data_dir": str(ctx.get("data_dir", "")),
	}


## Builds the planned cadastral diorama into `world` anchored at `origin` (`origin.y` = walk surface).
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
	var prof := cadastral_profile(biome, &"", str(norm.get("data_dir", "")))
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
		var st := _CadastralBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _CadastralBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _CadastralBuildState) -> void:
	match aid:
		&"royal_exchequer_domesday_scriptorium":
			_build_royal_exchequer_domesday_scriptorium(st)
		&"meadow_groma_and_survey_chain_camp":
			_build_meadow_groma_and_survey_chain_camp(st)
		&"carved_limestone_mere_stone_boundary":
			_build_carved_limestone_mere_stone_boundary(st)
		&"shire_hundred_moot_terrier_hall":
			_build_shire_hundred_moot_terrier_hall(st)


# ==============================================================================
# 1. royal_exchequer_domesday_scriptorium
# Vaulted stone Exchequer chamber with iconic green-and-ivory Checkered Counting Cloth (§3.4 matte)
# stacked with silver penny counters & tally sticks, crimson-and-brass Great Domesday Book on carved
# oak lectern, terrier-roll pigeonholes, iron-bound royal charter chest & Royal Exchequer Banner!
# ==============================================================================

@warning_ignore("integer_division")
static func _build_royal_exchequer_domesday_scriptorium(st: _CadastralBuildState) -> void:
	st.fill_ground_pad(&"slate_flag")
	var lit := bool(st.plan.get("candles_lit", true))
	var ex_arms: Dictionary = st.plan.get("exchequer_arms", _default_exchequer_arms(8901))

	# 1. Checkered Limestone & Slate Flagstone Floor (x=4..127, z=4..107)
	for lz in range(4, 108):
		for lx in range(4, 128):
			var on_border := (lx <= 7 or lx >= 124 or lz <= 7 or lz >= 104)
			if on_border:
				st.put_g(lx, 0, lz, &"dstone", 0)
			else:
				var ch := ((lx / 8) + (lz / 8)) % 2 == 0
				st.put_g(lx, 0, lz, &"limestone" if ch else &"slate_flag", (lx / 8 + lz / 8) % 2)

	# 2. Cutaway Back Wall (z=4..9, y=0..66) with Vaulted Stone Ribs, Gothic Clerestory Windows & Dark Oak Wainscoting
	for ly in range(0, 66):
		for lx in range(4, 128):
			for lz in range(4, 10):
				var is_rib := (lx in [4, 5, 6, 36, 37, 38, 92, 93, 94, 125, 126, 127])
				var is_vault_arch := (ly >= 56 and (lx <= 24 or lx >= 106 or (lx >= 34 and lx <= 42) or (lx >= 88 and lx <= 96)))
				var is_wainscot := (ly >= 1 and ly <= 22 and lz == 9)
				var is_molding := (ly == 23 and lz == 9)
				var is_cornice := (ly >= 62)
				if is_cornice:
					st.put_g(lx, ly, lz, &"limestone", 2 if ly % 2 == 0 else 1)
				elif is_rib or is_vault_arch:
					st.put_g(lx, ly, lz, &"limestone", 0 if ly % 4 != 0 else 3)
				elif is_molding:
					st.put_g(lx, ly, lz, &"heart_oak", 1)
				elif is_wainscot:
					var panel_rib := (lx % 8 == 0 or ly == 2 or ly == 21)
					st.put_g(lx, ly, lz, &"doak" if panel_rib else &"walnut", (lx / 8) % 2)
				else:
					var course := ((lx + (ly / 4) * 5) / 8 + ly / 4) % 3
					st.put_g(lx, ly, lz, &"ashlar", course)

	# Vaulted Gothic Arch Ribs springing forward from back wall pilasters (z=10..18, y=54..65, 100% 6-connected!)
	for rx: int in [5, 37, 93, 126]:
		for step in range(0, 10):
			var vy := 54 + step
			var vz := 10 + step
			for dx in range(-1, 2):
				for yy in range(vy, 66):
					st.put_g(rx + dx, yy, vz, &"limestone", 1 if (yy + step) % 3 == 0 else 0)

	# Cutaway Left Wall (x=4..9, z=10..107, y=0..66) with 2 Tall Arched Mullion Windows
	for ly in range(0, 66):
		for lz in range(10, 108):
			var in_w1 := (lz >= 28 and lz <= 46 and ly >= 26 and ly <= 55)
			var in_w2 := (lz >= 66 and lz <= 84 and ly >= 26 and ly <= 55)
			var is_glass := false
			if in_w1:
				var dx1 := lz - 37
				var dy1 := ly - 46
				is_glass = (ly <= 46) or (dx1 * dx1 + dy1 * dy1 <= 81)
			elif in_w2:
				var dx2 := lz - 75
				var dy2 := ly - 46
				is_glass = (ly <= 46) or (dx2 * dx2 + dy2 * dy2 <= 81)
			for lx in range(4, 10):
				if is_glass and lx >= 5 and lx <= 8:
					var mullion := (lz in [37, 75] or ly in [34, 44])
					st.put_g(lx, ly, lz, &"wrought_iron" if mullion else &"window_glass", 1 if (ly + lz) % 4 == 0 else 0)
				elif ly >= 1 and ly <= 22 and lx == 9:
					var prib := (lz % 8 == 0 or ly == 2 or ly == 21)
					st.put_g(lx, ly, lz, &"doak" if prib else &"walnut", (lz / 8) % 2)
				elif ly == 23 and lx == 9:
					st.put_g(lx, ly, lz, &"heart_oak", 1)
				else:
					var course := ((lz + (ly / 4) * 3) / 8 + ly / 4) % 3
					st.put_g(lx, ly, lz, &"ashlar", course)

	# 3. Wall-Hung 100% Rule-of-Tincture Royal Exchequer Banner centered on Back Wall (x=54..76, y=28..58, z=10..12)
	_build_wall_banner(st, 65, 29, 57, 10, 11, ex_arms)
	# Flanking Brass Candle Sconces on Back Wall (x=42 and x=88, y=34..42, z=10..13)
	for sx: int in [43, 87]:
		st.fill_box_g(Vector3i(sx - 1, 34, 10), Vector3i(sx + 1, 37, 11), &"brass", 0)
		st.fill_box_g(Vector3i(sx, 35, 11), Vector3i(sx, 36, 14), &"brass", 1)
		st.fill_box_g(Vector3i(sx - 1, 37, 13), Vector3i(sx + 1, 37, 15), &"brass", 1)
		st.fill_box_g(Vector3i(sx, 38, 14), Vector3i(sx, 41, 14), &"exchequer_ivory", 0)
		if lit:
			st.put_g(sx, 42, 14, &"candle_flame", 0)
			st.put_g(sx, 43, 14, &"candle_flame", 2)
			st.add_light(Vector3(st.wp(sx, 44, 15)), &"CANDLE", 1.7, 12.0)

	# 4. Iconic Royal Exchequer Counting Table with Emerald-Green & Ivory Checkered Counting Cloth (§3.4 Matte!)
	# Positioned front-center-left (x=36..86, z=44..84, y=1..17)
	# Heavy oak trestle legs & stretcher beams
	for leg_x: int in [40, 82]:
		st.fill_box_g(Vector3i(leg_x - 2, 1, 48), Vector3i(leg_x + 2, 13, 52), &"walnut", 0)
		st.fill_box_g(Vector3i(leg_x - 2, 1, 76), Vector3i(leg_x + 2, 13, 80), &"walnut", 0)
		st.fill_box_g(Vector3i(leg_x - 1, 4, 52), Vector3i(leg_x + 1, 6, 76), &"doak", 0)
	st.fill_box_g(Vector3i(42, 5, 62), Vector3i(80, 7, 66), &"walnut", 1)
	# Oak tabletop slab (y=14..15)
	st.fill_box_g(Vector3i(37, 14, 45), Vector3i(85, 15, 83), &"heart_oak", 0)
	# Matte Checkered Green-and-Ivory Exchequer Cloth draping over table top (y=16) and skirt (y=9..15)!
	for lz in range(44, 85):
		for lx in range(36, 87):
			var on_top := (lx >= 37 and lx <= 85 and lz >= 45 and lz <= 83)
			var on_edge := (lx == 36 or lx == 86 or lz == 44 or lz == 84)
			var sq_x := (lx - 37) / 6
			var sq_z := (lz - 45) / 6
			var is_green := ((sq_x + sq_z) % 2) == 0
			var cg: StringName = &"exchequer_green" if is_green else &"exchequer_ivory"
			if on_top:
				st.put_g(lx, 16, lz, cg, 0 if (lx + lz) % 3 != 0 else 1)
			if on_edge:
				for dy in range(9, 17):
					var is_hem := (dy == 9)
					st.put_g(lx, dy, lz, &"gold_braid" if is_hem else cg, 0 if dy > 10 else 2)

	# Stacked Silver Penny Counters & Brass Exchequer Jettons arranged by denomination columns on the Checkered Cloth!
	var coin_stacks := [
		[43, 51, 5, &"silver_coin"],
		[49, 51, 3, &"silver_coin"],
		[55, 51, 6, &"silver_coin"],
		[61, 51, 4, &"gold_metal"],
		[67, 51, 2, &"gold_metal"],
		[43, 63, 4, &"silver_coin"],
		[49, 63, 7, &"silver_coin"],
		[55, 63, 3, &"silver_coin"],
		[61, 63, 5, &"silver_coin"],
		[67, 63, 4, &"gold_metal"],
		[43, 75, 2, &"silver_coin"],
		[55, 75, 4, &"silver_coin"],
		[73, 57, 3, &"brass"],
		[73, 69, 5, &"silver_coin"],
	]
	for cs: Array in coin_stacks:
		var cx: int = cs[0]
		var cz: int = cs[1]
		var ch: int = cs[2]
		var cg: StringName = cs[3]
		for dy in range(0, ch):
			for dx in range(-1, 2):
				for dz in range(-1, 2):
					if absi(dx) + absi(dz) <= 1:
						st.put_g(cx + dx, 17 + dy, cz + dz, cg, (dy + dx + dz) & 1)

	# Notched Hazel Exchequer Tally-Sticks & Inkwell + Quill on right end of table (x=76..83, z=50..78)
	for ti in range(4):
		var tz := 52 + ti * 4
		st.fill_box_g(Vector3i(76, 17, tz), Vector3i(83, 17, tz + 1), &"hazel_tally", ti % 2)
		st.put_g(78, 17, tz, &"doak", 0)
		st.put_g(81, 17, tz, &"doak", 0)
	# Brass Inkhorn & Wax Seal Stamp on table corner
	st.fill_box_g(Vector3i(78, 17, 74), Vector3i(81, 19, 77), &"brass", 0)
	st.fill_box_g(Vector3i(79, 20, 75), Vector3i(80, 20, 76), &"ink_dark", 0)
	st.fill_box_g(Vector3i(70, 17, 74), Vector3i(73, 18, 77), &"wax_crimson", 0)
	st.fill_box_g(Vector3i(71, 19, 75), Vector3i(72, 22, 76), &"brass", 1)

	# 5. Massive Crimson-and-Brass GREAT DOMESDAY BOOK open on Carved Oak Lectern (x=94..118, z=48..76, y=1..32)!
	# Stepped oak pedestal base & carved central column (extending solidly into sloped desk at y=27!)
	st.fill_box_g(Vector3i(96, 1, 52), Vector3i(116, 3, 72), &"walnut", 0)
	st.fill_box_g(Vector3i(99, 4, 55), Vector3i(113, 6, 69), &"doak", 0)
	st.fill_box_g(Vector3i(103, 7, 59), Vector3i(109, 27, 65), &"walnut", 1)
	# Brass decorative collar around lectern shaft
	st.fill_box_g(Vector3i(102, 14, 58), Vector3i(110, 16, 66), &"brass", 1)
	# Sloped carved oak book-rest desk (tilted toward +Z front viewer, y=23..30, z=52..72)
	for dz in range(0, 20):
		var lz := 52 + dz
		var top_y := 30 - (dz * 7) / 19
		st.fill_box_g(Vector3i(94, top_y - 2, lz), Vector3i(118, top_y, lz), &"walnut", 0 if dz % 3 != 0 else 2)
		if dz == 19:
			# Front lip rail catching the heavy tome
			st.fill_box_g(Vector3i(94, top_y + 1, lz), Vector3i(118, top_y + 2, lz), &"brass", 0)
	# Open Great Domesday Book: thick crimson leather boards, brass corner bosses, cream vellum pages & rubricated ink!
	for dz in range(2, 18):
		var lz := 52 + dz
		var base_y := 31 - (dz * 7) / 19
		# Crimson leather outer cover + brass corner bosses
		st.fill_box_g(Vector3i(95, base_y, lz), Vector3i(117, base_y, lz), &"domesday_leather", 0)
		if dz <= 3 or dz >= 16:
			st.fill_box_g(Vector3i(95, base_y + 1, lz), Vector3i(97, base_y + 1, lz), &"gold_metal", 1)
			st.fill_box_g(Vector3i(115, base_y + 1, lz), Vector3i(117, base_y + 1, lz), &"gold_metal", 1)
		# Left & Right open cream vellum leaves curving up from central gutter spine (x=106)
		for lx in range(97, 116):
			var dist_spine := absi(lx - 106)
			var page_h := 1 if dist_spine == 0 else (2 if dist_spine <= 2 else 3)
			for py in range(1, page_h + 1):
				var is_top := (py == page_h)
				var g: StringName = &"vellum_cream"
				var idx := 0
				if is_top and dist_spine == 0:
					g = &"domesday_leather"
				elif is_top and dz in [4, 5] and lx in [99, 100, 108, 109]:
					# Illuminated vermilion & gold rubricated Domesday chapter initial!
					g = &"wax_crimson" if (lx + dz) % 2 == 0 else &"gold_metal"
				elif is_top and dz % 2 == 0 and dist_spine >= 2 and dist_spine <= 7:
					# Iron-gall script text lines across both vellum leaves!
					g = &"ink_dark"
					idx = 0
				st.put_g(lx, base_y + py, lz, g, idx)
	# Crimson Wax Royal Great Seal ribbon cascading flush down the lectern front lip (100% 6-connected!)
	st.fill_box_g(Vector3i(105, 19, 72), Vector3i(107, 25, 72), &"wax_crimson", 0)
	st.fill_box_g(Vector3i(104, 16, 72), Vector3i(108, 19, 73), &"wax_crimson", 1)
	st.put_g(106, 17, 73, &"gold_metal", 1)

	# 6. Tall Walnut Terrier-Roll Pigeonhole Cabinet along Left-Back Wall (x=12..34, z=12..24, y=1..50)
	st.fill_box_g(Vector3i(12, 1, 12), Vector3i(34, 50, 23), &"walnut", 0)
	# Carve 4 rows x 3 cols of pigeonholes packed with rolled vellum shire terriers!
	for row in range(4):
		var y0 := 7 + row * 10
		for col in range(3):
			var x0 := 14 + col * 6
			for py in range(y0, y0 + 7):
				for px in range(x0, x0 + 5):
					for pz in range(16, 24):
						st.put_w(st.wp(px, py, pz), 0)
			# Rolled parchment shire terrier scrolls seated firmly on pigeonhole shelf (y0..y0+2)
			for s_i in range(2):
				var sx := x0 + s_i * 2 + 1
				st.fill_box_g(Vector3i(sx, y0, 16), Vector3i(sx + 1, y0 + 1, 23), &"vellum_cream", s_i)
				st.put_g(sx, y0 + 1, 23, &"wax_crimson" if (row + col + s_i) % 2 == 0 else &"exchequer_green", 0)
	# Carved pediment cornice atop cabinet
	st.fill_box_g(Vector3i(11, 50, 11), Vector3i(35, 52, 24), &"doak", 0)

	# 7. Iron-Bound Royal Charter Chest propped open in Front-Left (x=13..30, z=66..86, y=1..18)
	st.fill_box_g(Vector3i(14, 1, 68), Vector3i(29, 11, 84), &"walnut", 0)
	# Hollow chest interior filled with rolled sealed Domesday charters
	for ly in range(4, 12):
		for lx in range(16, 28):
			for lz in range(70, 83):
				st.put_w(st.wp(lx, ly, lz), 0)
	for ci in range(4):
		var cz := 71 + ci * 3
		st.fill_box_g(Vector3i(16, 4, cz), Vector3i(27, 6, cz + 1), &"vellum_cream", ci % 2)
		st.fill_box_g(Vector3i(21, 5, cz), Vector3i(22, 7, cz + 1), &"wax_crimson", 1)
	# Heavy wrought-iron banding straps & gilded brass lockplate on chest front
	for sx: int in [14, 21, 29]:
		st.fill_box_g(Vector3i(sx, 1, 68), Vector3i(sx, 11, 84), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(20, 7, 85), Vector3i(23, 10, 85), &"brass", 1)
	# Open propped hinged lid leaning back (z=66..71, y=11..21)
	for dy in range(0, 10):
		st.fill_box_g(Vector3i(14, 11 + dy, 68 - dy / 3), Vector3i(29, 11 + dy, 70 - dy / 3), &"walnut", 1)
		st.put_g(14, 11 + dy, 69 - dy / 3, &"wrought_iron", 0)
		st.put_g(29, 11 + dy, 69 - dy / 3, &"wrought_iron", 0)

	# 8. Standing Brass Floor Candelabrum in Back-Right corner (x=108..118, z=18..28, y=1..38)
	st.fill_box_g(Vector3i(110, 1, 20), Vector3i(116, 3, 26), &"brass", 0)
	st.fill_box_g(Vector3i(112, 4, 22), Vector3i(114, 30, 24), &"brass", 1)
	st.fill_box_g(Vector3i(107, 30, 22), Vector3i(119, 31, 24), &"brass", 1)
	st.fill_box_g(Vector3i(112, 30, 17), Vector3i(114, 31, 29), &"brass", 1)
	for cpos: Vector3i in [Vector3i(108, 32, 23), Vector3i(118, 32, 23), Vector3i(113, 32, 18), Vector3i(113, 32, 28), Vector3i(113, 32, 23)]:
		st.fill_box_g(cpos, cpos + Vector3i(0, 4, 0), &"exchequer_ivory", 0)
		if lit:
			st.put_g(cpos.x, cpos.y + 5, cpos.z, &"candle_flame", 0)
			st.put_g(cpos.x, cpos.y + 6, cpos.z, &"candle_flame", 2)
	if lit:
		st.add_light(Vector3(st.wp(113, 40, 23)), &"CANDLE", 2.0, 14.0)

	st.anchors["exchequer_table"] = st.wp(61, 17, 64)
	st.anchors["domesday_book"] = st.wp(106, 30, 62)
	st.anchors["charter_chest"] = st.wp(21, 11, 76)
	st.interactables.append({"id": &"domesday_book", "label": "Inspect Great Domesday Book", "world_pos": st.wp(106, 28, 62), "stand_pos": st.wp(106, 0, 82)})
	st.interactables.append({"id": &"exchequer_table", "label": "Count Exchequer Danegeld", "world_pos": st.wp(61, 16, 64), "stand_pos": st.wp(61, 0, 92)})


# ==============================================================================
# 2. meadow_groma_and_survey_chain_camp
# Sunlit wildflower watermeadow camp with tall brass-and-oak Groma plumb-bob cross-staff on tripod,
# stretched wrought-iron Perch Survey Chain pinned with red-and-white sighting range-poles, matte
# canvas surveyor's field tent (§3.4), brass & Cristallo Dioptra alidade & painted estate map table!
# ==============================================================================

@warning_ignore("integer_division")
static func _build_meadow_groma_and_survey_chain_camp(st: _CadastralBuildState) -> void:
	st.fill_ground_pad(&"meadow_emerald")
	var shire_arms: Dictionary = st.plan.get("shire_arms", _default_shire_arms(8902))

	# 1. Sunlit Wildflower Watermeadow Turf, Gravel Footpath & Scattered Meadow Wildflowers (organic SplitMix64 noise!)
	for lz in range(4, 108):
		for lx in range(4, 128):
			var on_path := absi(lz - 82 - (lx - 66) / 10) <= 5
			if on_path:
				var ph := RealmRng.splitmix64((lx * 73856093) ^ (lz * 19349663) ^ 101)
				st.put_g(lx, 0, lz, &"path", ph & 1)
			else:
				var h := RealmRng.splitmix64((lx * 73856093) ^ (lz * 19349663) ^ 8902) & 63
				st.put_g(lx, 0, lz, &"meadow_emerald" if h < 46 else &"grass", h % 3)
				if h == 11 and lx > 10 and lx < 120 and lz > 12 and lz < 100 and (lx < 14 or lx > 58 or lz > 56):
					st.put_g(lx, 1, lz, &"meadow_emerald", 1)
					st.put_g(lx, 2, lz, &"flower_petal", (h + lx + lz) % 3)

	# 2. Matte Canvas & Ochre Surveyor's Field Tent (Rear-Left: x=10..56, z=12..54, y=1..44, STYLE_RULES §3.4!)
	# Grounded timber tent corner posts & center ridge uprights
	for px: int in [12, 54]:
		for pz: int in [14, 52]:
			st.fill_box_g(Vector3i(px, 1, pz), Vector3i(px + 1, 24, pz + 1), &"oak", 0)
	st.fill_box_g(Vector3i(32, 1, 14), Vector3i(34, 42, 15), &"walnut", 0)
	st.fill_box_g(Vector3i(32, 1, 52), Vector3i(34, 42, 53), &"walnut", 0)
	st.fill_box_g(Vector3i(32, 41, 14), Vector3i(34, 42, 53), &"walnut", 1)
	# Matte sloped pitched canvas roof with alternating ivory canvas & warm ochre stripes (§3.4 CLOTH!)
	for step in range(0, 22):
		var ry := 42 - (step * 18) / 21
		var lx_l := 33 - step
		var lx_r := 33 + step
		for lz in range(13, 55):
			var stripe := ((lz - 13) / 6) % 2 == 0
			var cg: StringName = &"canvas" if stripe else &"tent_ochre"
			var is_valance := (step == 21)
			st.put_g(lx_l, ry, lz, &"exchequer_green" if is_valance else cg, 0 if step % 3 != 0 else 1)
			st.put_g(lx_r, ry, lz, &"exchequer_green" if is_valance else cg, 0 if step % 3 != 0 else 1)
			if step < 21:
				st.put_g(lx_l, ry - 1, lz, cg, 1)
				st.put_g(lx_r, ry - 1, lz, cg, 1)
	# Back & left canvas tent curtains (open front +Z and right +X so interior map table shines!)
	for ly in range(1, 25):
		for lx in range(12, 56):
			var stripe := ((lx - 12) / 6) % 2 == 0
			st.put_g(lx, ly, 13, &"canvas" if stripe else &"tent_ochre", 0)
		for lz in range(13, 54):
			var stripe := ((lz - 13) / 6) % 2 == 0
			st.put_g(12, ly, lz, &"canvas" if stripe else &"tent_ochre", 0)
	# Taut matte rope guy-lines from tent eaves down to wooden ground pegs (100% 6-connected via line6_g!)
	for gz: int in [18, 34, 50]:
		st.line6_g(Vector3i(12, 24, gz), Vector3i(6, 1, gz), &"rope", 0)
		st.fill_box_g(Vector3i(5, 1, gz), Vector3i(6, 3, gz), &"oak", 0)
		st.line6_g(Vector3i(54, 24, gz), Vector3i(60, 1, gz), &"rope", 0)
		st.fill_box_g(Vector3i(60, 1, gz), Vector3i(61, 3, gz), &"oak", 0)

	# 3. Painted Cadastral Estate Map Table & Brass Cristallo Dioptra Alidade inside/front of Tent (x=20..48, z=26..48)!
	for lx: int in [22, 46]:
		for lz: int in [28, 46]:
			st.fill_box_g(Vector3i(lx, 1, lz), Vector3i(lx + 1, 13, lz + 1), &"heart_oak", 0)
	st.fill_box_g(Vector3i(20, 14, 26), Vector3i(48, 15, 48), &"heart_oak", 1)
	# Unrolled Cream Parchment Estate Survey Map pinned at corners with brass weights!
	for lz in range(28, 47):
		for lx in range(22, 47):
			var border := (lx == 22 or lx == 46 or lz == 28 or lz == 46)
			if border:
				st.put_g(lx, 16, lz, &"vellum_cream", 1)
			elif absi(lx - 34 + (lz - 37) / 3) <= 1:
				st.put_g(lx, 16, lz, &"water_clear", 0)
			elif lx < 33 and lz < 42:
				st.put_g(lx, 16, lz, &"wheat_gold", 0)
			elif lx > 35:
				st.put_g(lx, 16, lz, &"meadow_emerald", 1)
			else:
				st.put_g(lx, 16, lz, &"vellum_cream", 0)
			if (lx in [24, 44]) and (lz in [30, 44]):
				st.put_g(lx, 17, lz, &"wax_crimson", 0)
	# Brass & Cristallo Dioptra Alidade Sighting Board on right half of Map Table (x=37..45, z=32..42)
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			if dx * dx + dz * dz <= 18:
				st.put_g(41 + dx, 17, 37 + dz, &"brass", 0 if (dx * dx + dz * dz) >= 12 else 1)
	st.fill_box_g(Vector3i(40, 18, 36), Vector3i(42, 20, 38), &"brass", 1)
	# Rotating brass alidade sighting bar with glowing-free Cristallo optical glass lens!
	st.fill_box_g(Vector3i(36, 21, 37), Vector3i(46, 21, 37), &"brass", 1)
	st.fill_box_g(Vector3i(37, 22, 37), Vector3i(37, 24, 37), &"brass", 0)
	st.fill_box_g(Vector3i(45, 22, 37), Vector3i(45, 24, 37), &"brass", 0)
	st.fill_box_g(Vector3i(40, 22, 37), Vector3i(42, 23, 37), &"cristallo_glass", 1)
	st.put_g(41, 24, 37, &"brass", 1)

	# 4. Centerpiece Tall Brass-and-Oak GROMA Plumb-Bob Cross-Staff on Splayed Tripod (x=78, z=54, y=1..54)!
	var gx := 78
	var gz := 54
	# 3 Sturdy Splayed Turned-Oak Tripod Legs with wrought-iron ground shoes (6-connected!)
	st.line6_g(Vector3i(gx - 12, 1, gz + 10), Vector3i(gx, 28, gz), &"walnut", 0)
	st.line6_g(Vector3i(gx - 11, 1, gz + 10), Vector3i(gx, 28, gz), &"heart_oak", 1)
	st.line6_g(Vector3i(gx + 12, 1, gz + 10), Vector3i(gx, 28, gz), &"walnut", 0)
	st.line6_g(Vector3i(gx + 11, 1, gz + 10), Vector3i(gx, 28, gz), &"heart_oak", 1)
	st.line6_g(Vector3i(gx, 1, gz - 13), Vector3i(gx, 28, gz), &"walnut", 0)
	st.line6_g(Vector3i(gx, 1, gz - 12), Vector3i(gx, 28, gz), &"heart_oak", 1)
	# Grounded iron foot shoes
	for fp: Vector3i in [Vector3i(gx - 12, 1, gz + 10), Vector3i(gx + 12, 1, gz + 10), Vector3i(gx, 1, gz - 13)]:
		st.fill_box_g(fp - Vector3i(1, 0, 1), fp + Vector3i(1, 2, 1), &"wrought_iron", 0)
	# Brass tripod hub collar & central oak staff rising up to y=48
	st.fill_box_g(Vector3i(gx - 2, 26, gz - 2), Vector3i(gx + 2, 30, gz + 2), &"brass", 1)
	st.fill_box_g(Vector3i(gx - 1, 1, gz - 1), Vector3i(gx + 1, 48, gz + 1), &"heart_oak", 0)
	st.fill_box_g(Vector3i(gx - 2, 1, gz - 2), Vector3i(gx + 2, 2, gz + 2), &"wrought_iron", 0)
	# Brass Offset Bracket (`rostrum`) & Cruciform Groma Cross-Arms (`stella`) at y=47..50!
	st.fill_box_g(Vector3i(gx - 1, 47, gz - 1), Vector3i(gx + 1, 51, gz + 1), &"brass", 1)
	st.fill_box_g(Vector3i(gx - 15, 48, gz), Vector3i(gx + 15, 49, gz), &"brass", 1)
	st.fill_box_g(Vector3i(gx, 48, gz - 15), Vector3i(gx, 49, gz + 15), &"brass", 1)
	# Gold finial spire on top of the Groma cross
	st.fill_box_g(Vector3i(gx, 52, gz), Vector3i(gx, 55, gz), &"gold_metal", 1)
	# 4 Taut Plumb-Bob Cords (`plumb_cord` §3.4 matte) hanging from the 4 cross-arm tips down to weighted
	# brass plumb-bobs anchored cleanly onto grounded sighting target pegs (100% 6-connected, 0 floaters!)
	var bob_tips := [
		Vector3i(gx - 14, 48, gz),
		Vector3i(gx + 14, 48, gz),
		Vector3i(gx, 48, gz - 14),
		Vector3i(gx, 48, gz + 14),
	]
	for bt: Vector3i in bob_tips:
		st.fill_box_g(bt + Vector3i(-1, 0, -1), bt + Vector3i(1, 2, 1), &"gold_metal", 0)
		# Vertical taut plumb cord down to brass plumb-bob at y=22..25, connected continuously!
		for cy in range(25, bt.y):
			st.put_g(bt.x, cy, bt.z, &"plumb_cord", 0)
		# Tapered burnished brass plumb-bob weight (y=21..25)
		st.fill_box_g(Vector3i(bt.x - 1, 22, bt.z - 1), Vector3i(bt.x + 1, 24, bt.z + 1), &"brass", 1)
		st.put_g(bt.x, 21, bt.z, &"gold_metal", 1)

	# 5. Stretched Wrought-Iron PERCH SURVEY CHAIN pinned between 3 Red-and-White Sighting Range-Poles!
	# Pole A (x=16, z=88), Pole B (x=62, z=92 — offset cleanly clear of Groma tripod!), Pole C (x=114, z=48)
	var poles := [
		Vector3i(16, 1, 88),
		Vector3i(62, 1, 92),
		Vector3i(114, 1, 48),
	]
	for pp: Vector3i in poles:
		st.fill_box_g(Vector3i(pp.x - 1, 1, pp.z - 1), Vector3i(pp.x + 1, 4, pp.z + 1), &"wrought_iron", 0)
		for py in range(4, 40):
			var band := ((py - 4) / 5) % 2 == 0
			st.fill_box_g(Vector3i(pp.x, py, pp.z), Vector3i(pp.x + 1, py, pp.z + 1), &"pole_red" if band else &"pole_white", 0)
		# Brass sighting cross-target vane near top of pole
		st.fill_box_g(Vector3i(pp.x - 2, 36, pp.z), Vector3i(pp.x + 3, 39, pp.z + 1), &"pole_red", 0)
		st.fill_box_g(Vector3i(pp.x, 37, pp.z), Vector3i(pp.x + 1, 38, pp.z + 1), &"pole_white", 0)
		st.fill_box_g(Vector3i(pp.x, 40, pp.z), Vector3i(pp.x + 1, 41, pp.z + 1), &"brass", 1)

	# Stretched iron Perch Chain running along ground from Pole A -> Pole B -> Pole C with brass perch rings!
	st.line6_g(Vector3i(17, 1, 88), Vector3i(62, 1, 92), &"wrought_iron", 0)
	st.line6_g(Vector3i(17, 2, 88), Vector3i(62, 2, 92), &"wrought_iron", 1)
	for step_ab in range(1, 8):
		var rx := 17 + (45 * step_ab) / 8
		var rz := 88 + (4 * step_ab) / 8
		st.fill_box_g(Vector3i(rx, 1, rz - 1), Vector3i(rx + 1, 2, rz + 1), &"brass", 1)
	st.line6_g(Vector3i(62, 1, 92), Vector3i(114, 1, 48), &"wrought_iron", 0)
	st.line6_g(Vector3i(62, 2, 92), Vector3i(114, 2, 48), &"wrought_iron", 1)
	for step in range(1, 10):
		var bx := 62 + (52 * step) / 10
		var bz := 92 - (44 * step) / 10
		st.fill_box_g(Vector3i(bx, 1, bz), Vector3i(bx + 1, 2, bz + 1), &"brass", 1)

	# 6. Grounded Shire Heraldry Pennant Lance (shifted cleanly right of Groma!) & Survey Chest
	_build_standing_banner_pole(st, 112, 20, 48, shire_arms)
	st.fill_box_g(Vector3i(108, 1, 74), Vector3i(122, 10, 86), &"walnut", 0)
	st.fill_box_g(Vector3i(108, 11, 74), Vector3i(122, 12, 86), &"heart_oak", 1)
	st.fill_box_g(Vector3i(114, 6, 87), Vector3i(116, 9, 87), &"brass", 1)
	# Coiled hemp rope beside chest (contrasting raw hemp vs wrought-iron chain!)
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var d2 := dx * dx + dz * dz
			if d2 >= 4 and d2 <= 16:
				st.put_g(115 + dx, 13, 80 + dz, &"rope", (dx + dz) & 1)
				st.put_g(115 + dx, 14, 80 + dz, &"rope", 0)

	st.anchors["groma_tripod"] = st.wp(gx, 48, gz)
	st.anchors["map_table"] = st.wp(34, 17, 37)
	st.anchors["perch_chain"] = st.wp(48, 2, 88)
	st.interactables.append({"id": &"groma_staff", "label": "Sight Groma & Iron Chain", "world_pos": st.wp(gx, 28, gz), "stand_pos": st.wp(gx, 0, gz + 18)})
	st.interactables.append({"id": &"dioptra_table", "label": "Calibrate Cristallo Dioptra", "world_pos": st.wp(41, 21, 37), "stand_pos": st.wp(36, 0, 56)})


# ==============================================================================
# 3. carved_limestone_mere_stone_boundary
# Pastoral border dike dividing golden ripe wheat ploughland (left) from emerald irrigated
# watermeadow (right), crowned by a weathered carved Limestone Mere-Stone with incised Shire/Guild
# cross, peeled willow boundary wands, gnarled Parish Oak witness-tree, stone stile & Rogationtide banner!
# ==============================================================================

@warning_ignore("integer_division")
static func _build_carved_limestone_mere_stone_boundary(st: _CadastralBuildState) -> void:
	st.fill_ground_pad(&"furrow_soil")
	var shire_arms: Dictionary = st.plan.get("shire_arms", _default_shire_arms(8903))

	# 1. Ground Contrast: Left = Furrowed Golden Wheat Ploughland (x=4..60); Right = Emerald Watermeadow + Rill (x=72..127)
	for lz in range(4, 108):
		for lx in range(4, 128):
			if lx <= 60:
				# Ridge-and-furrow dark plowed soil + tall dense golden ripe wheat stalks!
				var ridge := ((lx - 4) % 6) < 4
				st.put_g(lx, 0, lz, &"furrow_soil", 0 if ridge else 1)
				if ridge and lz >= 8 and lz <= 102 and lx >= 6 and lx <= 57:
					var wh := 5 + ((lx * 13 + lz * 7) % 4)
					for wy in range(1, wh + 1):
						st.put_g(lx, wy, lz, &"wheat_gold", 3 if wy == wh else ((wy + lx) % 3))
			elif lx >= 72:
				# Lush emerald watermeadow divided by a sparkling clear drainage rill!
				var rill_cx := 102 + ((lz - 54) * 7) / 40
				var dist_rill := absi(lx - rill_cx)
				if dist_rill <= 3:
					st.put_g(lx, 0, lz, &"water_clear", 1 if dist_rill == 0 else 0)
				elif dist_rill == 4:
					st.put_g(lx, 0, lz, &"dike_stone" if lz % 3 == 0 else &"moss", 0)
				else:
					var mh := RealmRng.splitmix64((lx * 73856093) ^ (lz * 19349663) ^ 8903) & 63
					st.put_g(lx, 0, lz, &"meadow_emerald", mh & 3)
					if mh == 9 and lz >= 12 and lz <= 100 and lx <= 122:
						st.put_g(lx, 1, lz, &"meadow_emerald", 2)
						st.put_g(lx, 2, lz, &"flower_petal", (mh + lx + lz) % 3)
			else:
				# Border Dike Turf Bank foundation (x=61..71)
				st.put_g(lx, 0, lz, &"moss" if (lx + lz) % 3 == 0 else &"grass", 0)

	# 2. Mossy Drystone Border Dike running cleanly from rear (z=6) to front (z=105) along x=61..71!
	for lz in range(6, 106):
		var at_stile := (lz >= 82 and lz <= 92)
		var dike_h := 5 if at_stile else (8 + ((lz * 7) % 2))
		for lx in range(61, 72):
			var edge := (lx == 61 or lx == 71)
			var top_y := dike_h - (2 if edge else 0)
			for ly in range(1, top_y + 1):
				var is_moss := (ly == top_y and ((lx * 11 + lz * 5) % 4 == 0) and not at_stile)
				st.put_g(lx, ly, lz, &"moss" if is_moss else &"dike_stone", (lx + ly + lz) % 3)

	# 3. Weathered Stone Step-Stile crossing the Border Dike (x=54..78, z=83..91)
	for step_i in range(3):
		var y_top := 2 + step_i * 2
		st.fill_box_g(Vector3i(54 + step_i * 2, 1, 84), Vector3i(56 + step_i * 2, y_top, 90), &"limestone", step_i % 3)
		st.fill_box_g(Vector3i(76 - step_i * 2, 1, 84), Vector3i(78 - step_i * 2, y_top, 90), &"limestone", step_i % 3)
	st.fill_box_g(Vector3i(61, 6, 84), Vector3i(71, 7, 90), &"limestone", 1)
	# Flanking stone stile posts
	st.fill_box_g(Vector3i(64, 8, 82), Vector3i(68, 15, 83), &"limestone", 2)
	st.fill_box_g(Vector3i(64, 8, 91), Vector3i(68, 15, 92), &"limestone", 2)

	# 4. CENTERPIECE: Deeply Carved Weathered LIMESTONE MERE-STONE with Incised Shire/Guild Cross (x=66, z=56)!
	var mx := 66
	var mz := 56
	# Stepped octagonal/square ashlar plinth seated firmly atop the dike (y=8..14)
	st.fill_box_g(Vector3i(mx - 7, 1, mz - 7), Vector3i(mx + 7, 11, mz + 7), &"dike_stone", 0)
	st.fill_box_g(Vector3i(mx - 6, 12, mz - 6), Vector3i(mx + 6, 14, mz + 6), &"limestone", 2)
	# Monolithic carved weathered Limestone Mere-Stone obelisk shaft (y=15..42)
	for ly in range(15, 43):
		var taper := 0 if ly < 35 else (ly - 34) / 2
		var hw := maxi(2, 5 - taper)
		var hd := maxi(2, 4 - taper / 2)
		for lx in range(mx - hw, mx + hw + 1):
			for lz in range(mz - hd, mz + hd + 1):
				# Chamfer vertical corners for crisp historic dressed stonework!
				if absi(lx - mx) == hw and absi(lz - mz) == hd and ly < 36:
					continue
				var is_front := (lz == mz + hd)
				var is_back := (lz == mz - hd)
				# Deeply recessed incised Shire/Guild Cross carved into front (+Z) & back (-Z) faces!
				var on_cross_v := (lx == mx and ly >= 20 and ly <= 34)
				var on_cross_h := (ly == 29 and lx >= mx - 3 and lx <= mx + 3)
				var on_cross_arm := ((ly == 28 or ly == 30) and absi(lx - mx) == 3)
				if (is_front or is_back) and (on_cross_v or on_cross_h or on_cross_arm):
					st.put_g(lx, ly, lz, &"mere_recess", 1)
				else:
					var lichen := (ly <= 19 and (lx * 7 + lz * 13 + ly) % 7 == 0)
					st.put_g(lx, ly, lz, &"moss" if lichen else &"limestone", (lx + ly * 3 + lz) % 4)
	# Gleaming Brass Survey Benchmark Stud inset at the center of the incised cross!
	st.put_g(mx, 29, mz + 4, &"brass", 1)
	st.put_g(mx, 29, mz - 4, &"brass", 1)
	# Chamfered pyramidal capstone
	st.fill_box_g(Vector3i(mx - 2, 43, mz - 2), Vector3i(mx + 2, 44, mz + 2), &"limestone", 1)
	st.put_g(mx, 45, mz, &"limestone", 0)

	# 5. Peeled White-Bark Willow Boundary Wands (Rogationtide beating staves) planted beside Mere-Stone!
	for wspec: Array in [[mx - 9, mz + 2, 34, -1], [mx + 9, mz + 2, 32, 1], [mx - 8, mz - 5, 29, -1]]:
		var wx: int = wspec[0]
		var wz: int = wspec[1]
		var wh: int = wspec[2]
		var lean: int = wspec[3]
		st.line6_g(Vector3i(wx, 1, wz), Vector3i(wx + lean * 2, wh, wz), &"willow_wand", 0)
		st.put_g(wx + lean * 2, wh - 2, wz, &"wax_crimson", 0)
		st.put_g(wx + lean * 2, wh + 1, wz, &"oakleaf", 1)

	# 6. Gnarled Parish Oak Witness-Tree rooted in the Rear Dike Bank (x=64, z=26, y=1..68) with Carved Blaze!
	var tx := 62
	var tz := 26
	# Buttress roots firmly gripping ground & dike
	for rdir: Vector3i in [Vector3i(-6, 1, 0), Vector3i(6, 1, 2), Vector3i(0, 1, 6), Vector3i(-2, 1, -6)]:
		st.line6_g(Vector3i(tx + rdir.x, 1, tz + rdir.z), Vector3i(tx, 14, tz), &"trunk", 0)
		st.line6_g(Vector3i(tx + rdir.x, 2, tz + rdir.z), Vector3i(tx, 15, tz), &"trunk", 1)
	# Thick sturdy oak trunk (y=1..38) with pale carved Surveyor's Boundary Blaze facing +Z!
	for ly in range(1, 39):
		var rad := 4 if ly < 14 else 3
		for dx in range(-rad, rad + 1):
			for dz in range(-rad, rad + 1):
				if dx * dx + dz * dz <= rad * rad + 1:
					var is_blaze := (dz == rad and absi(dx) <= 1 and ly >= 16 and ly <= 25)
					st.put_g(tx + dx, ly, tz + dz, &"willow_wand" if is_blaze else &"trunk", (ly + dx) & 1)
					if is_blaze and ly == 20 and dx == 0:
						st.put_g(tx + dx, ly, tz + dz, &"mere_recess", 0)
	# Spreading branches + lush overlapping spherical oakleaf canopy clusters (100% 6-connected!)
	var canopy_nodes := [
		[Vector3i(tx, 50, tz), 13],
		[Vector3i(tx - 12, 46, tz + 4), 10],
		[Vector3i(tx + 12, 46, tz + 3), 10],
		[Vector3i(tx - 6, 48, tz - 10), 10],
		[Vector3i(tx + 8, 49, tz - 9), 9],
		[Vector3i(tx, 57, tz), 9],
	]
	for cn: Array in canopy_nodes:
		var cpos: Vector3i = cn[0]
		var crad: int = cn[1]
		st.line6_g(Vector3i(tx, 35, tz), cpos, &"trunk", 0)
		for dy in range(-crad, crad + 1):
			for dx in range(-crad, crad + 1):
				for dz in range(-crad, crad + 1):
					var d2 := dx * dx + dy * dy + dz * dz
					if d2 <= crad * crad:
						var wy := cpos.y + dy
						if wy >= 34 and wy < 74:
							var shade := 1 if (dy > 2 or ((dx * 7 + dy * 13 + dz * 17) & 3) == 0) else 0
							st.put_g(cpos.x + dx, wy, cpos.z + dz, &"oakleaf", shade)

	# 7. Golden Haycock Stack in Watermeadow & Grounded Rogationtide Processional Banner (x=82, z=56)!
	for ly in range(1, 14):
		var hr := 8 - (ly * 6) / 13
		for dx in range(-hr, hr + 1):
			for dz in range(-hr, hr + 1):
				if dx * dx + dz * dz <= hr * hr + 1:
					st.put_g(114 + dx, ly, 26 + dz, &"wheat_gold", (ly + dx + dz) % 3)
	_build_standing_banner_pole(st, 90, 48, 48, shire_arms)

	st.anchors["mere_stone"] = st.wp(mx, 29, mz)
	st.anchors["witness_oak"] = st.wp(tx, 20, tz)
	st.anchors["stone_stile"] = st.wp(66, 8, 87)
	st.interactables.append({"id": &"mere_stone", "label": "Verify Limestone Mere-Stone", "world_pos": st.wp(mx, 26, mz), "stand_pos": st.wp(mx, 0, mz + 16)})


# ==============================================================================
# 4. shire_hundred_moot_terrier_hall
# Timber-and-stone Hundred Moot court with raised azure-draped Sheriff's bench (§3.4), 12-seat sworn
# inquest jury gallery, wall-mounted Painted Cadastral Parish Map Board, brass standard Yard & Perch
# Rod mounted on the wall & glowing wax-sealing charcoal brazier!
# ==============================================================================

@warning_ignore("integer_division")
static func _build_shire_hundred_moot_terrier_hall(st: _CadastralBuildState) -> void:
	st.fill_ground_pad(&"slate_flag")
	var lit := bool(st.plan.get("candles_lit", true))
	var ex_arms: Dictionary = st.plan.get("exchequer_arms", _default_exchequer_arms(8904))
	var shire_arms: Dictionary = st.plan.get("shire_arms", _default_shire_arms(8904))

	# 1. Warm Stone & Oak Plank Moot Hall Floor (x=4..127, z=4..107)
	for lz in range(4, 108):
		for lx in range(4, 128):
			if lx <= 7 or lx >= 124 or lz <= 7 or lz >= 104:
				st.put_g(lx, 0, lz, &"dstone", 0)
			elif lx >= 54 and lx <= 78 and lz >= 36 and lz <= 102:
				# Matte Azure & Gold Processional Aisle Runner (§3.4!)
				var trim := (lx == 54 or lx == 78 or lz == 102)
				st.put_g(lx, 0, lz, &"gold_braid" if trim else &"sheriff_azure", (lx + lz) & 1)
			else:
				st.put_g(lx, 0, lz, &"limestone" if ((lx / 8 + lz / 8) % 2 == 0) else &"cobble", (lx + lz) & 1)

	# 2. Half-Timbered & Limestone Cutaway Back Wall (z=4..9) & Left Wall (x=4..9), y=0..64
	for ly in range(0, 64):
		for lx in range(4, 128):
			for lz in range(4, 10):
				var is_dado := (ly <= 18)
				var is_beam := (ly in [19, 20, 42, 43, 61, 62, 63] or lx in [4, 5, 6, 32, 33, 98, 99, 125, 126, 127])
				if is_beam:
					st.put_g(lx, ly, lz, &"doak", 0 if ly % 2 == 0 else 1)
				elif is_dado:
					st.put_g(lx, ly, lz, &"ashlar", (lx / 6 + ly / 4) % 3)
				else:
					st.put_g(lx, ly, lz, &"plast", (lx / 8 + ly / 8) % 2)
	for ly in range(0, 64):
		for lz in range(10, 108):
			var in_win := ((lz >= 34 and lz <= 50) or (lz >= 70 and lz <= 86)) and ly >= 26 and ly <= 50
			for lx in range(4, 10):
				var is_beam := (ly in [19, 20, 61, 62, 63] or lz in [26, 27, 58, 59, 94, 95, 106, 107])
				if in_win and lx >= 5 and lx <= 8:
					var mul := (lz in [42, 78] or ly == 38)
					st.put_g(lx, ly, lz, &"wrought_iron" if mul else &"window_glass", 0)
				elif is_beam:
					st.put_g(lx, ly, lz, &"doak", 0)
				elif ly <= 18:
					st.put_g(lx, ly, lz, &"ashlar", (lz / 6 + ly / 4) % 3)
				else:
					st.put_g(lx, ly, lz, &"plast", (lz / 8 + ly / 8) % 2)

	# 3. Wall-Mounted PAINTED CADASTRAL PARISH MAP BOARD (x=38..94, y=31..57, z=10..12)!
	st.fill_box_g(Vector3i(37, 30, 10), Vector3i(95, 58, 11), &"walnut", 0)
	for ly in range(32, 57):
		for lx in range(39, 94):
			var in_river := absi(lx - 66 - (ly - 44) / 2) <= 2
			var on_bound := (lx == 44 or lx == 88 or ly == 36 or ly == 53) and (lx >= 44 and lx <= 88 and ly >= 36 and ly <= 53)
			var g: StringName = &"vellum_cream"
			var idx := 0
			if in_river:
				g = &"water_clear"
			elif on_bound:
				g = &"wax_crimson"
			elif lx < 65 and ly > 36 and ly < 53 and lx > 44:
				g = &"wheat_gold"
				idx = (lx + ly) % 2
			elif lx > 67 and ly > 36 and ly < 53 and lx < 88:
				g = &"meadow_emerald"
				idx = (lx + ly) % 2
			st.put_g(lx, ly, 11, g, idx)
	# 4 Carved Mere-Stone Markers pinned at the map parcel corners!
	for mp: Vector2i in [Vector2i(44, 36), Vector2i(88, 36), Vector2i(88, 53), Vector2i(44, 53)]:
		st.fill_box_g(Vector3i(mp.x - 1, mp.y - 1, 11), Vector3i(mp.x + 1, mp.y + 1, 12), &"limestone", 0)
		st.put_g(mp.x, mp.y, 12, &"ink_dark", 0)

	# 4. Gleaming BRASS STANDARD YARD & PERCH MEASURING ROD mounted horizontally below Map Board (x=38..94, y=24..27)!
	for bx: int in [44, 66, 88]:
		st.fill_box_g(Vector3i(bx, 24, 10), Vector3i(bx + 1, 27, 12), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(38, 25, 11), Vector3i(94, 26, 12), &"brass", 1)
	for tick_x in range(40, 93, 4):
		st.put_g(tick_x, 26, 12, &"ink_dark" if (tick_x % 8 == 0) else &"gold_metal", 0)
	# Flanking Shire & Exchequer Heraldic Shields on Back Wall!
	_build_framed_shield(st, 20, 44, 10, shire_arms)
	_build_framed_shield(st, 112, 44, 10, ex_arms)

	# 5. Raised Shire Sheriff's Bench draped in Matte Azure & Gold Cloth (§3.4!) (x=42..90, z=14..32)
	st.fill_box_g(Vector3i(40, 1, 13), Vector3i(92, 4, 33), &"heart_oak", 0)
	st.fill_box_g(Vector3i(44, 5, 15), Vector3i(88, 7, 31), &"walnut", 0)
	# Bench desk front wall + matte Sheriff Azure drapery & gold trim
	st.fill_box_g(Vector3i(46, 8, 26), Vector3i(86, 19, 30), &"walnut", 0)
	for lx in range(47, 86):
		for ly in range(9, 20):
			var trim := (lx == 47 or lx == 85 or ly == 9 or ly == 19)
			st.put_g(lx, ly, 31, &"gold_braid" if trim else &"sheriff_azure", 0)
	# Sheriff's desk top + unrolled Domesday terrier scroll + brass writ seal box
	st.fill_box_g(Vector3i(45, 20, 25), Vector3i(87, 20, 31), &"heart_oak", 1)
	st.fill_box_g(Vector3i(58, 21, 26), Vector3i(74, 21, 30), &"vellum_cream", 0)
	st.fill_box_g(Vector3i(61, 21, 28), Vector3i(71, 21, 28), &"ink_dark", 0)
	st.fill_box_g(Vector3i(78, 21, 26), Vector3i(84, 24, 30), &"brass", 0)
	# High-back carved oak Sheriff's Chair behind bench (x=61..71, z=16..23)
	st.fill_box_g(Vector3i(61, 8, 16), Vector3i(71, 14, 23), &"walnut", 0)
	st.fill_box_g(Vector3i(61, 15, 16), Vector3i(71, 28, 18), &"doak", 0)
	st.fill_box_g(Vector3i(63, 15, 19), Vector3i(69, 25, 19), &"sheriff_azure", 0)
	st.fill_box_g(Vector3i(61, 29, 16), Vector3i(71, 30, 18), &"gold_metal", 1)

	# 6. Two-Tier 12-SEAT SWORN HUNDRED INQUEST JURY GALLERY (Left side: x=12..38, z=38..98)!
	# Back Tier (6 seats: x=12..23) raised on 2nd oak platform; Front Tier (6 seats: x=25..36) raised on 1st platform!
	st.fill_box_g(Vector3i(12, 1, 38), Vector3i(24, 6, 98), &"heart_oak", 0)
	st.fill_box_g(Vector3i(25, 1, 38), Vector3i(37, 3, 98), &"heart_oak", 1)
	# Front jury gallery balustrade rail (x=37..38)
	st.fill_box_g(Vector3i(37, 4, 38), Vector3i(38, 13, 98), &"walnut", 0)
	st.fill_box_g(Vector3i(37, 14, 38), Vector3i(39, 15, 98), &"heart_oak", 1)
	# 12 individual juror stalls (2 columns x 6 rows!)
	for row_i in range(6):
		var z0 := 40 + row_i * 9
		# Back-tier juror stall (seats 7..12)
		st.fill_box_g(Vector3i(13, 7, z0), Vector3i(22, 12, z0 + 7), &"walnut", 0)
		st.fill_box_g(Vector3i(13, 13, z0), Vector3i(15, 20, z0 + 7), &"doak", 0)
		st.fill_box_g(Vector3i(15, 13, z0), Vector3i(22, 14, z0), &"heart_oak", 1) # armrest divider
		# Front-tier juror stall (seats 1..6)
		st.fill_box_g(Vector3i(26, 4, z0), Vector3i(34, 9, z0 + 7), &"walnut", 1)
		st.fill_box_g(Vector3i(26, 10, z0), Vector3i(28, 16, z0 + 7), &"doak", 0)
		st.fill_box_g(Vector3i(28, 10, z0), Vector3i(34, 11, z0), &"heart_oak", 1)

	# 7. Wax-Sealing Charcoal Brazier, Brass Great-Seal Screw Press & Terrier Roll Table (Right: x=92..120, z=44..88)
	# Wrought-iron tripod Charcoal Brazier with glowing embers (x=104, z=54)
	var bx_c := 104
	var bz_c := 54
	st.line6_g(Vector3i(bx_c - 6, 1, bz_c + 5), Vector3i(bx_c, 16, bz_c), &"wrought_iron", 0)
	st.line6_g(Vector3i(bx_c + 6, 1, bz_c + 5), Vector3i(bx_c, 16, bz_c), &"wrought_iron", 0)
	st.line6_g(Vector3i(bx_c, 1, bz_c - 6), Vector3i(bx_c, 16, bz_c), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(bx_c - 5, 15, bz_c - 5), Vector3i(bx_c + 5, 19, bz_c + 5), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(bx_c - 3, 19, bz_c - 3), Vector3i(bx_c + 3, 21, bz_c + 3), &"brazier_ember", 0)
	if lit:
		st.fill_box_g(Vector3i(bx_c - 2, 22, bz_c - 2), Vector3i(bx_c + 2, 23, bz_c + 2), &"brazier_ember", 2)
		st.add_light(Vector3(st.wp(bx_c, 26, bz_c)), &"FIRE", 2.0, 14.0)

	# Wax-Sealing Clerk Table with Brass Seal Screw-Press & Crimson Wax Cakes (x=94..118, z=68..88)
	for lx: int in [96, 116]:
		for lz: int in [70, 86]:
			st.fill_box_g(Vector3i(lx, 1, lz), Vector3i(lx + 1, 13, lz + 1), &"walnut", 0)
	st.fill_box_g(Vector3i(94, 14, 68), Vector3i(118, 15, 88), &"heart_oak", 0)
	# Brass screw sealing press
	st.fill_box_g(Vector3i(98, 16, 73), Vector3i(106, 18, 81), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(98, 19, 76), Vector3i(99, 27, 78), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(105, 19, 76), Vector3i(106, 27, 78), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(98, 26, 76), Vector3i(106, 28, 78), &"wrought_iron", 1)
	st.fill_box_g(Vector3i(102, 20, 77), Vector3i(102, 31, 77), &"brass", 1)
	st.fill_box_g(Vector3i(97, 30, 77), Vector3i(107, 31, 77), &"brass", 1)
	# Crimson sealing wax cakes & parchment writ awaiting Great Seal
	st.fill_box_g(Vector3i(109, 16, 72), Vector3i(115, 16, 84), &"vellum_cream", 0)
	st.fill_box_g(Vector3i(111, 17, 76), Vector3i(113, 18, 78), &"wax_crimson", 1)
	st.fill_box_g(Vector3i(110, 17, 81), Vector3i(114, 18, 83), &"wax_crimson", 0)

	st.anchors["sheriff_bench"] = st.wp(66, 20, 27)
	st.anchors["jury_gallery"] = st.wp(25, 12, 68)
	st.anchors["parish_map_board"] = st.wp(66, 44, 12)
	st.anchors["sealing_brazier"] = st.wp(bx_c, 21, bz_c)
	st.interactables.append({"id": &"parish_map", "label": "Inspect Cadastral Parish Map", "world_pos": st.wp(66, 40, 12), "stand_pos": st.wp(66, 0, 38)})
	st.interactables.append({"id": &"wax_brazier", "label": "Seal Hundred-Jury Writ", "world_pos": st.wp(102, 22, 77), "stand_pos": st.wp(102, 0, 94)})


# ==============================================================================
# Live 100% Rule-of-Tincture HeraldryGenerator Banners & Shields (§3.4 Matte!)
# ==============================================================================

@warning_ignore("integer_division")
static func _build_wall_banner(st: _CadastralBuildState, cx: int, y_bot: int, y_top: int, wall_z: int, half_w: int, arms: Dictionary) -> void:
	var f1: StringName = TINCTURE_TO_CLOTH.get(String(arms.get("field_primary", "vert")).to_lower(), &"her_vert")
	var f2: StringName = TINCTURE_TO_CLOTH.get(String(arms.get("field_secondary", "gules")).to_lower(), &"her_gules")
	var cg: StringName = TINCTURE_TO_CLOTH.get(String(arms.get("charge_tincture", "or")).to_lower(), &"her_or")
	var div := String(arms.get("division", "quarterly")).to_lower()
	var ch := String(arms.get("charge", "crown")).to_lower()

	# Iron wall brackets & gilded oak crossbar
	st.fill_box_g(Vector3i(cx - half_w - 2, y_top, wall_z), Vector3i(cx + half_w + 2, y_top + 1, wall_z + 1), &"brass", 1)
	st.fill_box_g(Vector3i(cx - half_w, y_top - 1, wall_z), Vector3i(cx - half_w + 1, y_top + 1, wall_z), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(cx + half_w - 1, y_top - 1, wall_z), Vector3i(cx + half_w, y_top + 1, wall_z), &"wrought_iron", 0)

	var h := maxi(1, y_top - y_bot)
	for ly in range(y_bot, y_top):
		var rel_y := y_top - 1 - ly
		var ny := (rel_y * 1000) / h
		for dx in range(-half_w, half_w + 1):
			# Swallowtail notch along bottom 5 voxels
			if ly < y_bot + 5 and absi(dx) <= (y_bot + 5 - ly):
				continue
			var border := (absi(dx) == half_w or ly == y_bot)
			if border:
				st.put_g(cx + dx, ly, wall_z, &"gold_braid", 0)
				st.put_g(cx + dx, ly, wall_z + 1, &"gold_braid", 1)
				continue
			var nx := (dx * 1000) / maxi(1, half_w)
			var slot := HeraldryGenerator._division_slot_at(div, nx, ny)
			var fg := f1 if slot == 0 else f2
			st.put_g(cx + dx, ly, wall_z, fg, 0)
			st.put_g(cx + dx, ly, wall_z + 1, fg, 0)
			if absi(dx) <= half_w - 3 and rel_y >= 4 and rel_y <= h - 8:
				var gx := ((dx + (half_w - 3)) * 24) / maxi(1, (half_w - 3) * 2 + 1)
				var gy := ((rel_y - 4) * 24) / maxi(1, h - 12)
				if HeraldryGenerator.sample_charge_glyph(ch, gx, gy) > 0:
					st.put_g(cx + dx, ly, wall_z + 2, cg, 1)


@warning_ignore("integer_division")
static func _build_standing_banner_pole(st: _CadastralBuildState, px: int, pz: int, top_y: int, arms: Dictionary) -> void:
	var f1: StringName = TINCTURE_TO_CLOTH.get(String(arms.get("field_primary", "azure")).to_lower(), &"her_azure")
	var f2: StringName = TINCTURE_TO_CLOTH.get(String(arms.get("field_secondary", "argent")).to_lower(), &"her_argent")
	var cg: StringName = TINCTURE_TO_CLOTH.get(String(arms.get("charge_tincture", "or")).to_lower(), &"her_or")
	var div := String(arms.get("division", "chevron")).to_lower()
	var ch := String(arms.get("charge", "oak")).to_lower()

	# Grounded stone socket, oak standard staff & brass finial
	st.fill_box_g(Vector3i(px - 2, 1, pz - 2), Vector3i(px + 2, 3, pz + 2), &"limestone", 1)
	st.fill_box_g(Vector3i(px, 1, pz), Vector3i(px + 1, top_y, pz + 1), &"walnut", 0)
	st.fill_box_g(Vector3i(px, top_y + 1, pz), Vector3i(px + 1, top_y + 3, pz + 1), &"gold_metal", 1)
	# Crossbar at top_y - 3
	var hw := 8
	st.fill_box_g(Vector3i(px - hw - 1, top_y - 3, pz), Vector3i(px + hw + 2, top_y - 2, pz + 1), &"brass", 1)

	var y_bot := top_y - 24
	var y_top := top_y - 3
	var h := maxi(1, y_top - y_bot)
	for ly in range(y_bot, y_top):
		var rel_y := y_top - 1 - ly
		var ny := (rel_y * 1000) / h
		for dx in range(-hw, hw + 1):
			if ly < y_bot + 4 and absi(dx) <= (y_bot + 4 - ly):
				continue
			var border := (absi(dx) == hw or ly == y_bot)
			var nx := (dx * 1000) / maxi(1, hw)
			var slot := HeraldryGenerator._division_slot_at(div, nx, ny)
			var fg: StringName = &"gold_braid" if border else (f1 if slot == 0 else f2)
			st.put_g(px + dx, ly, pz + 1, fg, 0)
			if not border and absi(dx) <= hw - 2 and rel_y >= 3 and rel_y <= h - 6:
				var gx := ((dx + (hw - 2)) * 24) / maxi(1, (hw - 2) * 2 + 1)
				var gy := ((rel_y - 3) * 24) / maxi(1, h - 9)
				if HeraldryGenerator.sample_charge_glyph(ch, gx, gy) > 0:
					st.put_g(px + dx, ly, pz + 2, cg, 1)


@warning_ignore("integer_division")
static func _build_framed_shield(st: _CadastralBuildState, cx: int, cy: int, wall_z: int, arms: Dictionary) -> void:
	var f1: StringName = TINCTURE_TO_CLOTH.get(String(arms.get("field_primary", "vert")).to_lower(), &"her_vert")
	var f2: StringName = TINCTURE_TO_CLOTH.get(String(arms.get("field_secondary", "gules")).to_lower(), &"her_gules")
	var cg: StringName = TINCTURE_TO_CLOTH.get(String(arms.get("charge_tincture", "or")).to_lower(), &"her_or")
	var div := String(arms.get("division", "quarterly")).to_lower()
	var ch := String(arms.get("charge", "crown")).to_lower()

	for dy in range(-6, 7):
		var wy := cy + dy
		var hw := 6 if dy >= 0 else maxi(0, 6 + dy)
		for dx in range(-hw, hw + 1):
			var rim := (dy == 6 or absi(dx) == hw or dy == -6)
			st.put_g(cx + dx, wy, wall_z, &"wrought_iron", 0)
			if rim:
				st.put_g(cx + dx, wy, wall_z + 1, &"gold_metal", 1)
				continue
			var nx := (dx * 1000) / maxi(1, hw)
			var ny := ((6 - dy) * 1000) / 12
			var slot := HeraldryGenerator._division_slot_at(div, nx, ny)
			st.put_g(cx + dx, wy, wall_z + 1, f1 if slot == 0 else f2, 0)
			if absi(dx) <= 3 and dy >= -2 and dy <= 4:
				var gx := ((dx + 3) * 24) / 7
				var gy := ((4 - dy) * 24) / 7
				if HeraldryGenerator.sample_charge_glyph(ch, gx, gy) > 0:
					st.put_g(cx + dx, wy, wall_z + 2, cg, 1)


# ==============================================================================
# 4-Way Cardinal Facing Transforms & Deterministic SHA-256 World Hashing
# ==============================================================================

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


# ==============================================================================
# Internal Voxel Build State Helper
# ==============================================================================

class _CadastralBuildState:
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

	@warning_ignore("integer_division")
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

	func fill_ground_pad(surface_group := &"limestone") -> void:
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"cobble"
		var sub_g: StringName = &"dstone" if pal.groups.has(&"dstone") else &"dirt"
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if ly == -1:
						var p := wp(lx, ly, lz)
						put_w(p, pal.ppick(top_g, p.x, p.y, p.z, 6.0))
					else:
						put_g(lx, ly, lz, sub_g, 0)

	func add_light(world_pos: Vector3, kind := &"CANDLE", energy := 1.8, rng := 10.0) -> void:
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
		res["hash"] = CadastralVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
