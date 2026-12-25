class_name FrescoVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Medieval *Buon Fresco* Palace Painters,
## Silk-Road Ultramarine Lapis Pigment Grinders, Wet-Plaster *Giornate* & 24K Gold-Leaf
## Polyptychs natively inside `game/crafting/frescoes/` for REALM: Living World (`RealmGDX`).
##
## Exact 4 jewel-toned medieval atelier & chapel voxel dioramas (1/16 m scale, 4-way facing 0/1/2/3):
##   1. `cathedral_vault_fresco_scaffolding`          — Two-tier oak painting scaffold & ladders erected
##                                                      inside a tall arched stone chapel wall where a
##                                                      radiant cobalt-azure, vermilion & 24K gold-leaf
##                                                      Heavenly Fresco Mural transitions seamlessly
##                                                      across a day-work *giornata* seam from earthy
##                                                      red-ochre *sinopia* underdrawing on rough plaster
##                                                      into gleaming wet-plaster painted sections, with
##                                                      hanging pigment pots & mortar tub!
##   2. `lapis_and_vermilion_pigment_grinding_bench`  — Sunlit Italian/medieval bottega workshop with
##                                                      imperial porphyry grinding slabs & stone mullers
##                                                      crushing vivid heaps of Ultramarine Lapis Blue,
##                                                      Cinnabar Vermilion, Malachite Emerald & Gold Ochre,
##                                                      egg-tempera bowls, squirrel-hair brush rack,
##                                                      gilded red-bole gesso panel & St. Luke's Banner (§3.4)!
##   3. `slaked_lime_plaster_aging_pit`               — Walled mason's courtyard with sunken oak-planked
##                                                      3-Year Slaked Lime Putty Pit brimming with creamy
##                                                      white *intonaco* plaster, washed river-sand bins,
##                                                      wooden plastering hawks & trowels, and moisture
##                                                      carbonation test plaques!
##   4. `patrons_chapel_unveiling_and_gold_leaf_altar`— Warm candle-lit noble Gothic chapel glowing with
##                                                      completed azure-and-gold vaulted *buon fresco*
##                                                      narrative walls, a pinnacled 24K Gold-Leaf Gothic
##                                                      Polyptych Altarpiece, matte crimson kneeling
##                                                      cushions (§3.4), gleaming brass candelabra &
##                                                      100% RoT Patron Dynasty Arms!
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`0/+Z`, `1/+X`, `2/-Z`, `3/-X`) with 4/4 unique hashes & identical counts
##   - Compact shared 8-bit `VoxelPalette` strictly < 255 entries
##   - Matte non-swaying cloth/velvet/banners/cushions/linens (`sway == 0.0`, `glow == false`,
##     `Surface.CLOTH`, roughness >= 0.85, metallic == 0.0 per STYLE_RULES §3.4)
##   - 100% Rule-of-Tincture `HeraldryGenerator` banners (Guild of St. Luke & Patron Dynasty Arms)
##   - 100% deterministic via `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons).

const ALL_ASSEMBLIES: Array[StringName] = [
	&"cathedral_vault_fresco_scaffolding",
	&"lapis_and_vermilion_pigment_grinding_bench",
	&"slaked_lime_plaster_aging_pit",
	&"patrons_chapel_unveiling_and_gold_leaf_altar",
]

const LOT_SIZES := {
	&"cathedral_vault_fresco_scaffolding":           Vector3i(132, 92, 112),
	&"lapis_and_vermilion_pigment_grinding_bench":   Vector3i(128, 78, 112),
	&"slaked_lime_plaster_aging_pit":                Vector3i(128, 74, 112),
	&"patrons_chapel_unveiling_and_gold_leaf_altar": Vector3i(132, 88, 116),
}

const DEFAULT_BIOME := {
	&"cathedral_vault_fresco_scaffolding":           &"temperate_meadow",
	&"lapis_and_vermilion_pigment_grinding_bench":   &"temperate_meadow",
	&"slaked_lime_plaster_aging_pit":                &"temperate_meadow",
	&"patrons_chapel_unveiling_and_gold_leaf_altar": &"temperate_meadow",
}

const GROUND_PAD_DEPTH := 10
const CLOTH_MIN_ROUGHNESS := 0.85
const CLOTH_METALLIC := 0.0

const CLOTH_GROUPS: Array[StringName] = [
	&"canvas",
	&"linen",
	&"rope",
	&"rug",
	&"velvet_crimson",
	&"velvet_royal_blue",
	&"altar_linen",
	&"vellum",
	&"her_or",
	&"her_argent",
	&"her_gules",
	&"her_azure",
	&"her_vert",
	&"her_sable",
	&"her_purpure",
]

## Lean biome shade caps keeping the merged lapis-and-gold fresco palette strictly < 255 entries (~195).
const _SHADE_CAPS := {
	&"grass": 2, &"path": 2, &"dirt": 2, &"soil": 1, &"pebble": 1,
	&"stone": 3, &"dstone": 3, &"ashlar": 3, &"cobble": 3, &"mortar": 1, &"found": 2,
	&"wood": 2, &"plank": 3, &"oak": 3, &"doak": 3,
	&"iron": 2, &"dark": 1, &"plast": 2, &"whitewash": 2, &"brick": 2, &"slate": 2,
	&"tile": 2, &"canvas": 2, &"linen": 2, &"rope": 2, &"rug": 2,
	&"lamp": 1, &"ember": 2,
}

## Curated Azure-Lapis, Vermilion, Malachite, Sinopia, Slaked Lime & 24K Gold-Leaf Palette!
const _FRESCO_EXTRA_GROUPS := [
	# Matte Non-Swaying Velvets, Altar Linens, Vellum & 100% Rule-of-Tincture Heraldry Tinctures (STYLE_RULES §3.4!)
	[&"velvet_crimson",    ["#8c1424", "#ab2032", "#620c18"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"velvet_royal_blue", ["#163478", "#224a9e", "#0e2250"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"altar_linen",       ["#f4efe2", "#e4dcc8", "#cfc5ae"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"vellum",            ["#f0e2c0", "#dfcea4", "#c6b282"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_or",            ["#d8aa32", "#ecc24c", "#a47e1c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_argent",        ["#e8e2d4", "#f6f2e8", "#bab2a0"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_gules",         ["#9e2022", "#bc3032", "#701214"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_azure",         ["#1d4888", "#2c60ab", "#12305c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_vert",          ["#226438", "#30804c", "#144224"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_sable",         ["#22242a", "#343840", "#14161a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_purpure",       ["#60246e", "#7c348c", "#40144a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# Chapel Limestone, Dark Marble, Porphyry Slabs, Arriccio Plaster, Slaked Lime Putty & River Sand
	[&"chapel_limestone",  ["#ded5c2", "#ece4d2", "#c6bc9f", "#aea48c"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"chapel_marble",     ["#2c3240", "#3c4456", "#1e222e"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"porphyry_slab",     ["#5c1c2c", "#74283a", "#40121e"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"arriccio_plaster",  ["#cdbda0", "#dbccb0", "#b8a688"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"intonaco_wet",      ["#f0eadc", "#faf6ec", "#dcd4c2"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"lime_putty_cream",  ["#f8f4e8", "#ffffff", "#e4decb"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"terracotta",        ["#b44f30", "#ca603e", "#8c3820"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"ceramic_pot",       ["#a65a38", "#be6c46", "#804226"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"river_sand",        ["#d4be8a", "#e4cfa0", "#baa472"], 0.0, false, VoxelPalette.Surface.SOIL],
	# Authentic Mineral Pigments: Badakhshan Ultramarine Lapis, Cinnabar Vermilion, Malachite, Siena Sinopia, Gold Ochre & Red Bole!
	[&"lapis_azure",       ["#123cb8", "#2458e2", "#0b2478"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"lapis_deep",        ["#0c267c", "#183aa4", "#071852"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"cinnabar_vermilion",["#d4261c", "#f23c2c", "#981610"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"malachite_emerald", ["#188e4c", "#2ab466", "#0e6232"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"siena_ochre",       ["#a84222", "#c45630", "#7c2c14"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"gold_ochre",        ["#d69c28", "#edb642", "#a87416"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"red_bole_gesso",    ["#9c2c1c", "#b83c28", "#741e12"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"fresco_skin",       ["#ecc49e", "#f6d8ba", "#cfa07a"], 0.0, false, VoxelPalette.Surface.STONE],
	# Workshop Timbers & Scaffolding
	[&"scaffold_oak",      ["#a4763e", "#ba8c50", "#825c2c"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"walnut",            ["#482c1c", "#5e3c26", "#321e12"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"mahogany",          ["#6a261c", "#843426", "#4c1a12"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"poplar_panel",      ["#c8a268", "#dcb87e", "#a8844c"], 0.0, false, VoxelPalette.Surface.WOOD],
	# 24K Beaten Gold-Leaf, Burnished Gold, Brass Candelabra, Wrought Iron & Glass/Water
	[&"gold_leaf_24k",     ["#fad444", "#ffea78", "#d6a420"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"burnished_gold",    ["#e0aa24", "#f4c644", "#b07e12"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brass_candle",      ["#c8922c", "#e2ae48", "#986a1a"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"wrought_iron",      ["#262b34", "#38404c", "#181c22"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"steel_trowel",      ["#bcc4ce", "#dce2ea", "#8e96a0"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"window_glass",      ["#b8e4ff", "#dff4ff", "#88c4ea"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"lime_water",        ["#c8e0ea", "#e2f2f8", "#9ec0d0"], 0.0, false, VoxelPalette.Surface.GLASS],
	# Selective Emissive Accents: Beeswax Candle Flames, Radiant Gold-Leaf Star Gleam & Lapis Crystal Glint!
	[&"candle_wax",        ["#f6ecd4", "#fff8e6", "#dfd0b0"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"candle_flame_glow", ["#ffaa2c", "#ffdc6c", "#fff6c2"], 0.0, true,  VoxelPalette.Surface.GLASS],
	[&"gold_gleam",        ["#ffe462", "#fff6a8"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"lapis_gleam",       ["#3c7cff", "#82b4ff"],            0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ASSEMBLIES:
		return sn
	return &"cathedral_vault_fresco_scaffolding"


static func _quantize_facing(raw: Variant) -> Vector3i:
	if raw is int and not (raw is bool):
		match posmod(int(raw), 4):
			0: return Vector3i(0, 0, 1)
			1: return Vector3i(1, 0, 0)
			2: return Vector3i(0, 0, -1)
			3: return Vector3i(-1, 0, 0)
	elif raw is Vector3i:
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


## Builds a compact deterministic shared 8-bit `VoxelPalette` strictly < 255 entries.
static func fresco_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("fresco_" + String(valid_b))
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

	for item: Array in _FRESCO_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	# Guarantee essential fallback groups
	if not compact.groups.has(&"ashlar"):
		compact.register_group(&"ashlar", ["#968e82", "#827b70", "#706a60"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"dstone"):
		compact.register_group(&"dstone", ["#444240", "#54504c", "#363432"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"cobble"):
		compact.register_group(&"cobble", ["#68645e", "#78726a", "#56524c"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"oak"):
		compact.register_group(&"oak", ["#644a32", "#523c28", "#423020"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"doak"):
		compact.register_group(&"doak", ["#3c2a1c", "#2e2016", "#221810"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"plank"):
		compact.register_group(&"plank", ["#7c5836", "#6c4c2e", "#8a643e"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"whitewash"):
		compact.register_group(&"whitewash", ["#efe7d4", "#dfd5be"], 0.0, false, VoxelPalette.Surface.STONE)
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

	prof.palette = compact
	return prof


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


static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"cathedral_vault_fresco_scaffolding"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 8401))), 8401)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", 0)))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(128, 82, 112))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var lanterns_lit := bool(spec.get("lanterns_lit", ctx.get("lanterns_lit", true)))

	var arms_v: Variant = spec.get("arms", ctx.get("arms", {}))
	var arms: Dictionary = (arms_v as Dictionary).duplicate(true) if (arms_v is Dictionary and not (arms_v as Dictionary).is_empty()) else BuonFrescoSim.build_st_luke_guild_arms(p_seed, 7201, "imperial")
	if not bool(HeraldryGenerator.validate_arms(arms)["rule_of_tincture_ok"]):
		arms = BuonFrescoSim.build_st_luke_guild_arms(p_seed, 7201, "imperial")

	var patron_v: Variant = spec.get("patron_arms", ctx.get("patron_arms", {}))
	var patron_arms: Dictionary = (patron_v as Dictionary).duplicate(true) if (patron_v is Dictionary and not (patron_v as Dictionary).is_empty()) else BuonFrescoSim.build_patron_chapel_arms(p_seed, 7202, "imperial")
	if not bool(HeraldryGenerator.validate_arms(patron_arms)["rule_of_tincture_ok"]):
		patron_arms = BuonFrescoSim.build_patron_chapel_arms(p_seed, 7202, "imperial")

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
		"arms": arms,
		"patron_arms": patron_arms,
		"data_dir": str(ctx.get("data_dir", "")),
	}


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
	var prof := fresco_profile(biome, &"", str(norm.get("data_dir", "")))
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
		var st := _FrescoBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _FrescoBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _FrescoBuildState) -> void:
	match aid:
		&"cathedral_vault_fresco_scaffolding":
			_build_cathedral_vault_fresco_scaffolding(st)
		&"lapis_and_vermilion_pigment_grinding_bench":
			_build_lapis_and_vermilion_pigment_grinding_bench(st)
		&"slaked_lime_plaster_aging_pit":
			_build_slaked_lime_plaster_aging_pit(st)
		&"patrons_chapel_unveiling_and_gold_leaf_altar":
			_build_patrons_chapel_unveiling_and_gold_leaf_altar(st)


# ==============================================================================
# Shared 100% Rule-of-Tincture Heraldry Banners, Candelabra & Pigment Helpers
# ==============================================================================

static func _tincture_cloth_group(tinc: String) -> StringName:
	match tinc.strip_edges().to_lower():
		"or":      return &"her_or"
		"argent":  return &"her_argent"
		"gules":   return &"her_gules"
		"azure":   return &"her_azure"
		"vert":    return &"her_vert"
		"sable":   return &"her_sable"
		"purpure": return &"her_purpure"
		_:         return &"her_azure"


## Paints a 100% Rule-of-Tincture `HeraldryGenerator` wall banner using authentic CHARGE_BITMAPS
## and matte non-swaying `Surface.CLOTH` palette entries (anchored solidly into back wall `z_plane - 1`).
static func _paint_rot_banner(
	st: _FrescoBuildState,
	x0: int,
	y_bot: int,
	w: int,
	h: int,
	z_plane: int,
	arms: Dictionary
) -> void:
	var div := String(arms.get("division", "chevron")).to_lower()
	var f1 := String(arms.get("field_primary", "azure")).to_lower()
	var f2 := String(arms.get("field_secondary", "or")).to_lower()
	var ch := String(arms.get("charge", "star")).to_lower()
	var ct := String(arms.get("charge_tincture", "or")).to_lower()

	var g1 := _tincture_cloth_group(f1)
	var g2 := _tincture_cloth_group(f2)
	var gc := _tincture_cloth_group(ct)

	# Gilded crossbar & wrought-iron wall brackets anchored cleanly into back wall
	st.fill_box_g(Vector3i(x0 - 2, y_bot + h, z_plane - 1), Vector3i(x0 + w + 1, y_bot + h + 1, z_plane), &"gold_leaf_24k", 1)
	st.fill_box_g(Vector3i(x0 - 2, y_bot + h, z_plane - 2), Vector3i(x0 - 1, y_bot + h + 1, z_plane - 1), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(x0 + w, y_bot + h, z_plane - 2), Vector3i(x0 + w + 1, y_bot + h + 1, z_plane - 1), &"wrought_iron", 0)

	var bmp: Array = HeraldryGenerator.CHARGE_BITMAPS.get(ch, HeraldryGenerator.CHARGE_BITMAPS["star"])
	var cx := w / 2
	var cy := h / 2

	for ly in range(h):
		for lx in range(w):
			if ly < 4 and absi(lx - cx) <= (3 - ly):
				continue
			var grp := g1
			var shade := 0
			var is_border := (lx == 0 or lx == w - 1 or ly == h - 1 or (ly == 0 and absi(lx - cx) > 3))
			if is_border:
				grp = &"her_or"
				shade = 1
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
					grp = g1

				var bx := ((lx - 2) * 24) / maxi(1, w - 4)
				var by := ((h - 3 - ly) * 24) / maxi(1, h - 5)
				if bx >= 0 and bx < 24 and by >= 0 and by < 24:
					var row_s: String = String(bmp[by])
					if bx < row_s.length():
						var ch_px := row_s.substr(bx, 1)
						if ch_px != ".":
							grp = gc
							shade = 1 if ch_px == "+" else (2 if ch_px == "-" else 0)

			st.put_g(x0 + lx, y_bot + ly, z_plane, grp, shade)
			st.put_g(x0 + lx, y_bot + ly, z_plane - 1, grp, 2)


## Builds a tall ornate medieval brass standing candelabrum with glowing beeswax tapers!
static func _build_brass_candelabrum(st: _FrescoBuildState, cx: int, y_base: int, cz: int, height: int, lit: bool) -> void:
	# Flared tripod brass foot grounded solidly at y_base
	st.fill_box_g(Vector3i(cx - 4, y_base, cz - 4), Vector3i(cx + 4, y_base + 1, cz + 4), &"brass_candle", 0)
	st.fill_box_g(Vector3i(cx - 2, y_base + 2, cz - 2), Vector3i(cx + 2, y_base + 3, cz + 2), &"gold_leaf_24k", 1)
	# Fluted shaft with central knop
	st.fill_box_g(Vector3i(cx - 1, y_base + 4, cz - 1), Vector3i(cx + 1, y_base + height, cz + 1), &"brass_candle", 1)
	var knop_y := y_base + height / 2
	st.fill_box_g(Vector3i(cx - 2, knop_y, cz - 2), Vector3i(cx + 2, knop_y + 2, cz + 2), &"gold_leaf_24k", 1)
	# Three-branch horizontal candle cross-arm (`cx - 5 .. cx + 5`)
	var top_y := y_base + height
	st.fill_box_g(Vector3i(cx - 5, top_y - 1, cz - 1), Vector3i(cx + 5, top_y, cz + 1), &"brass_candle", 1)
	for tx: int in [cx - 5, cx, cx + 5]:
		var cup_y := top_y + (2 if tx == cx else 1)
		st.fill_box_g(Vector3i(tx - 1, top_y, cz - 1), Vector3i(tx + 1, cup_y, cz + 1), &"gold_leaf_24k", 1)
		st.fill_box_g(Vector3i(tx, cup_y + 1, cz), Vector3i(tx, cup_y + 6, cz), &"candle_wax", 1)
		if lit:
			st.fill_box_g(Vector3i(tx, cup_y + 7, cz), Vector3i(tx, cup_y + 9, cz), &"candle_flame_glow", 1)
			st.put_g(tx - 1, cup_y + 8, cz, &"candle_flame_glow", 0)
			st.put_g(tx + 1, cup_y + 8, cz, &"candle_flame_glow", 0)


## Builds a glowing brass wall candle sconce (`wall_dir`: 0 back wall, +1 left wall, -1 right wall).
static func _build_candle_sconce(st: _FrescoBuildState, x: int, y: int, z: int, wall_dir: int, lit: bool) -> void:
	if wall_dir == 0:
		st.fill_box_g(Vector3i(x - 1, y - 2, z - 1), Vector3i(x + 1, y + 2, z), &"brass_candle", 1)
		st.fill_box_g(Vector3i(x, y, z), Vector3i(x, y, z + 3), &"gold_leaf_24k", 0)
		st.fill_box_g(Vector3i(x - 1, y + 1, z + 2), Vector3i(x + 1, y + 1, z + 4), &"gold_leaf_24k", 1)
		st.fill_box_g(Vector3i(x, y + 2, z + 3), Vector3i(x, y + 5, z + 3), &"candle_wax", 1)
		if lit:
			st.fill_box_g(Vector3i(x, y + 6, z + 3), Vector3i(x, y + 8, z + 3), &"candle_flame_glow", 1)
	else:
		var wx := x - wall_dir
		st.fill_box_g(Vector3i(wx, y - 2, z - 1), Vector3i(x, y + 2, z + 1), &"brass_candle", 1)
		st.fill_box_g(Vector3i(mini(x, x + wall_dir * 3), y, z), Vector3i(maxi(x, x + wall_dir * 3), y, z), &"gold_leaf_24k", 0)
		var tx := x + wall_dir * 3
		st.fill_box_g(Vector3i(tx - 1, y + 1, z - 1), Vector3i(tx + 1, y + 1, z + 1), &"gold_leaf_24k", 1)
		st.fill_box_g(Vector3i(tx, y + 2, z), Vector3i(tx, y + 5, z), &"candle_wax", 1)
		if lit:
			st.fill_box_g(Vector3i(tx, y + 6, z), Vector3i(tx, y + 8, z), &"candle_flame_glow", 1)


## Builds a conical heap of crushed mineral pigment resting on a porphyry slab or bench!
static func _build_pigment_mound(st: _FrescoBuildState, cx: int, y_base: int, cz: int, rad: int, h: int, grp: StringName, glint_grp: StringName = &"") -> void:
	for dy in range(h):
		var r_here := maxi(1, rad - (dy * rad) / maxi(1, h))
		if dy == h - 1:
			r_here = 1
		for dx in range(-r_here, r_here + 1):
			for dz in range(-r_here, r_here + 1):
				if dx * dx + dz * dz <= r_here * r_here + 1:
					var use_g := grp
					if glint_grp != &"" and dy >= h - 2 and ((dx + dz + dy) % 3 == 0):
						use_g = glint_grp
					st.put_g(cx + dx, y_base + dy, cz + dz, use_g, 1 if (dx + dy) > 0 else 0)


# ==============================================================================
# 1. `cathedral_vault_fresco_scaffolding` (132 x 92 x 112)
# Two-tier oak timber painting scaffold erected inside a tall arched stone chapel
# wall where a radiant cobalt-azure, vermilion & 24K gold Heavenly Fresco Mural
# transitions across a *giornata* seam from red-ochre *sinopia* underdrawing on
# rough *arriccio* plaster into gleaming wet-plaster painted sections, with
# ladders, hanging pigment pots, lime plaster tub & St. Luke's Banner!
# ==============================================================================

static func _build_cathedral_vault_fresco_scaffolding(st: _FrescoBuildState) -> void:
	st.fill_ground_pad(&"cobble")
	var lit := bool(st.plan.get("lanterns_lit", true))
	var arms: Dictionary = st.plan.get("arms", {})

	# 1. Cathedral Nave Stone Floor Plinth with Pale Limestone & Slate Flagstones (y=0..2)
	st.fill_box_g(Vector3i(6, 0, 8), Vector3i(125, 2, 104), &"chapel_limestone")
	for lz in range(10, 102):
		for lx in range(8, 124):
			var chk := ((lx / 8 + lz / 8) % 2 == 0)
			st.put_g(lx, 2, lz, &"chapel_limestone" if chk else &"ashlar", (lx + lz) % 3)

	# 2. Soaring Gothic Stone Chapel Wall (z=8..14), Left Side Wall (x=6..13) & Arched Vault Ribs!
	st.fill_box_g(Vector3i(6, 3, 8), Vector3i(125, 76, 14), &"chapel_limestone")
	st.fill_box_g(Vector3i(6, 3, 8), Vector3i(13, 72, 92), &"chapel_limestone")
	st.fill_box_g(Vector3i(118, 3, 8), Vector3i(125, 72, 54), &"chapel_limestone")
	# Carved Stone Wainscot Plinth (`y=3..13`) + Fluted Gothic Framing Piers (`x=12..17`, `x=114..119`)
	st.fill_box_g(Vector3i(6, 3, 14), Vector3i(125, 13, 16), &"ashlar")
	st.fill_box_g(Vector3i(12, 3, 12), Vector3i(17, 74, 18), &"chapel_limestone", 1)
	st.fill_box_g(Vector3i(114, 3, 12), Vector3i(119, 74, 18), &"chapel_limestone", 1)

	# Pointed Gothic Arch Molding framing the Great Chapel Fresco Lunette (`cx=66, y=54..75`)!
	for lx in range(16, 117):
		var dx := absi(lx - 66)
		var arch_y := 74 - (dx * dx) / 140
		for ly in range(maxi(54, arch_y), 77):
			st.fill_box_g(Vector3i(lx, ly, 15), Vector3i(lx, ly, 17), &"chapel_limestone", 1 if ly == arch_y else 0)
	# Sweeping Overhead Vault Rib Canopy sheltering the upper fresco (`z=14..48, y=72..86`)
	for rz in range(14, 48):
		var arch_lift := (rz - 14) / 4
		var y_vault := mini(84, 72 + arch_lift)
		st.fill_box_g(Vector3i(12, y_vault, rz), Vector3i(17, y_vault + 2, rz), &"chapel_limestone", 1)
		st.fill_box_g(Vector3i(114, y_vault, rz), Vector3i(119, y_vault + 2, rz), &"chapel_limestone", 1)
		if rz == 14 or rz == 30 or rz == 46:
			st.fill_box_g(Vector3i(12, y_vault + 1, rz), Vector3i(119, y_vault + 3, rz + 1), &"chapel_limestone", 1)
	# Rear terracotta roof cap above the Gothic vault (`z=8..48, y=77..88`)
	st.fill_box_g(Vector3i(8, 76, 8), Vector3i(123, 78, 30), &"terracotta")
	st.fill_box_g(Vector3i(10, 79, 10), Vector3i(121, 82, 26), &"terracotta", 1)

	# 3. HERO BACKDROP: RADIANT HALF-PAINTED *BUON FRESCO* HEAVENLY MURAL (`x=18..113, y=14..71, z=15`)!
	#    Left (`x=18..76`): Gleaming Ultramarine Lapis Sky, 24K Gold-Leaf Halos/Stars, Vermilion & Malachite Robes!
	#    Seam (`x=74..78`): Jagged organic *giornata* fresh wet *intonaco* edge!
	#    Right (`x=77..113`): Rough earthy *arriccio* plaster with unmistakable Terra di Siena Red-Ochre *Sinopia* sketch!
	for ly in range(14, 72):
		for lx in range(18, 114):
			var dx_arch := absi(lx - 66)
			var arch_y := 73 - (dx_arch * dx_arch) / 140
			if ly >= arch_y:
				continue
			# Undulating organic *giornata* day-work seam around x=75
			var seam_x := 75 + ((ly * 7) % 5) - 2 + (3 if ly > 44 else (-2 if ly < 28 else 0))

			if lx > seam_x + 1:
				# RIGHT SIDE: Rough *arriccio* lime plaster + earthy Red-Ochre *Sinopia* underdrawing!
				var is_sinopia := false
				# Sketched Gothic arch rib, angel halo circle (`cx=95, cy=50, r=8`), wing strokes & drapery folds!
				var d_halo := (lx - 95) * (lx - 95) + (ly - 50) * (ly - 50)
				if d_halo >= 52 and d_halo <= 74:
					is_sinopia = true
				elif ly >= 20 and ly <= 42 and (absi(lx - 95) == 6 or absi(lx - 95) == 12 or (lx == 95 and ly >= 26)):
					is_sinopia = true
				elif ly >= 42 and ly <= 58 and absi((lx - 102) - (ly - 46) / 2) <= 1 and lx >= 98 and lx <= 110:
					is_sinopia = true
				elif ly == 19 or ly == 62 or ((lx == 82 or lx == 108) and ly >= 19 and ly <= 62):
					is_sinopia = true
				st.put_g(lx, ly, 15, &"siena_ochre" if is_sinopia else &"arriccio_plaster", (lx + ly) % 3)
			elif lx >= seam_x - 1 and lx <= seam_x + 1:
				# Freshly beveled damp cream-white *intonaco* plaster edge (`z=15..16` relief!)
				st.put_g(lx, ly, 15, &"intonaco_wet", 1)
				if lx == seam_x:
					st.put_g(lx, ly, 16, &"intonaco_wet", 0)
			else:
				# LEFT SIDE: COMPLETED WET-PLASTER *BUON FRESCO* IN ULTRAMARINE LAPIS, VERMILION, MALACHITE & 24K GOLD!
				var grp := &"lapis_azure"
				var sh := (lx / 3 + ly / 3) % 3
				# Ornate gilded & vermilion lower dado fresco frieze (`y=14..21`)
				if ly <= 16 or ly == 21:
					grp = &"gold_leaf_24k"
					sh = 1
				elif ly <= 20:
					grp = &"cinnabar_vermilion" if ((lx / 4) % 2 == 0) else &"malachite_emerald"
					sh = 0
				else:
					# Deep Ultramarine Lapis Celestial Vault Background with twinkling 24K Gold Stars!
					grp = &"lapis_deep" if ly > 56 else &"lapis_azure"
					sh = 1 if (ly > 48 and (lx + ly) % 2 == 0) else 0
					if ly >= 44 and ((lx % 11 == 3 and ly % 9 == 4) or (lx % 13 == 8 and ly % 11 == 7)):
						grp = &"gold_gleam" if lit else &"gold_leaf_24k"
						sh = 1

					# Central Radiant Golden Sunburst / Mandorla Halo (`cx=52, cy=52`)!
					var md2 := (lx - 52) * (lx - 52) + (ly - 52) * (ly - 52)
					if md2 <= 96 and md2 >= 42:
						grp = &"gold_leaf_24k" if ((lx + ly) % 2 == 0) else &"burnished_gold"
						sh = 1
					elif md2 < 42:
						grp = &"fresco_skin" if (ly >= 49 and ly <= 55 and absi(lx - 52) <= 3) else &"gold_leaf_24k"
						sh = 1
					# Enthroned Celestial Figure in Crimson Vermilion Mantle & Ultramarine Over-Robe (`x=42..62, y=22..47`)!
					if ly >= 22 and ly <= 47 and absi(lx - 52) <= (10 - (ly - 22) / 5):
						if absi(lx - 52) <= 4:
							grp = &"cinnabar_vermilion"
							sh = 1 if lx >= 52 else 0
						else:
							grp = &"lapis_deep" if (lx % 2 == 0) else &"lapis_azure"
							sh = 1
						if lx == 48 or lx == 56 or ly == 24:
							grp = &"gold_leaf_24k"
							sh = 1

					# Left Archangel / Saint with Malachite Emerald Vestments & Gold Halo (`cx=29, cy=48`)!
					var sd2 := (lx - 29) * (lx - 29) + (ly - 49) * (ly - 49)
					if sd2 <= 38 and sd2 >= 18:
						grp = &"gold_leaf_24k"
						sh = 1
					elif sd2 < 18:
						grp = &"fresco_skin"
						sh = 0
					if ly >= 22 and ly <= 44 and absi(lx - 29) <= 6:
						grp = &"malachite_emerald" if absi(lx - 29) <= 4 else &"gold_ochre"
						sh = 1 if lx > 29 else 0
					# Golden Wing sweeping left (`x=19..26, y=38..54`)
					if lx >= 19 and lx <= 25 and ly >= 38 and ly <= 54 and (ly - 38) >= (25 - lx) * 2 - 4:
						grp = &"gold_leaf_24k" if ((lx + ly) % 2 == 0) else &"gold_ochre"
						sh = 1

					# Gilded Border Strip along left arch edge (`x=18..19`)
					if lx <= 19:
						grp = &"gold_leaf_24k"
						sh = 1

				st.put_g(lx, ly, 15, grp, sh)

	# 4. HERO FOREGROUND: TWO-TIER HEAVY OAK PAINTING SCAFFOLDING (`x=22..108, z=26..44, y=3..56`)!
	#    6 Grounded Vertical Timber Standards (`x=24, 65, 106` at front `z=42` and back `z=26`)
	for sx: int in [24, 65, 106]:
		st.fill_timber_box(Vector3i(sx, 3, 26), Vector3i(sx + 2, 56, 28), true, &"scaffold_oak")
		st.fill_timber_box(Vector3i(sx, 3, 41), Vector3i(sx + 2, 56, 43), true, &"scaffold_oak")
		# Horizontal ledger putlogs tying front & back standards at y=12, y=24, y=44, y=54
		for ly: int in [12, 23, 43, 54]:
			st.fill_timber_box(Vector3i(sx, ly, 26), Vector3i(sx + 2, ly + 1, 43), false, &"oak")
		# Rope lashings at every scaffold joint (§3.4 matte rope!)
		for ly: int in [23, 43, 54]:
			st.fill_box_g(Vector3i(sx - 1, ly, 25), Vector3i(sx + 3, ly + 1, 29), &"rope", 0)
			st.fill_box_g(Vector3i(sx - 1, ly, 40), Vector3i(sx + 3, ly + 1, 44), &"rope", 0)

	#    Longitudinal Stringer Rails & Diagonal X-Bracing (100% 6-connected via `line6_g`!)
	for ly: int in [23, 43]:
		st.fill_timber_box(Vector3i(22, ly, 26), Vector3i(110, ly + 1, 28), false, &"oak")
		st.fill_timber_box(Vector3i(22, ly, 41), Vector3i(110, ly + 1, 43), false, &"oak")
		# Decking Planks at Tier 1 (`y=25`) and Tier 2 (`y=45`)!
		st.fill_timber_box(Vector3i(22, ly + 2, 25), Vector3i(110, ly + 3, 44), false, &"plank")
		# Front & Side Safety Guardrails (`y = ly + 11`)
		st.fill_timber_box(Vector3i(24, ly + 11, 41), Vector3i(108, ly + 12, 43), false, &"scaffold_oak")
		st.fill_timber_box(Vector3i(24, ly + 11, 26), Vector3i(26, ly + 12, 43), false, &"scaffold_oak")
		st.fill_timber_box(Vector3i(106, ly + 11, 26), Vector3i(108, ly + 12, 43), false, &"scaffold_oak")

	#    Diagonal Timber Sway-Braces across rear-facing bays (keeping front open so mural shines!)
	st.line6_g(Vector3i(25, 4, 42), Vector3i(65, 23, 42), &"oak", 1)
	st.line6_g(Vector3i(66, 25, 42), Vector3i(106, 43, 42), &"oak", 1)

	#    Wooden Painter's Ladder #1 (Floor -> Tier 1, `x=84..94, z=44..56`) & Ladder #2 (Tier 1 -> Tier 2, `x=32..41, z=34..42`)!
	for rail_dx: int in [0, 8]:
		st.line6_g(Vector3i(84 + rail_dx, 3, 56), Vector3i(84 + rail_dx, 26, 44), &"scaffold_oak", 1)
		st.line6_g(Vector3i(32 + rail_dx, 26, 42), Vector3i(32 + rail_dx, 46, 33), &"scaffold_oak", 1)
	for step_i in range(1, 7):
		var ty1 := 3 + step_i * 3
		var tz1 := 56 - step_i * 2
		st.fill_box_g(Vector3i(84, ty1, tz1), Vector3i(92, ty1, tz1 + 1), &"oak", 0)
		var ty2 := 26 + step_i * 3
		var tz2 := 42 - (step_i * 9) / 7
		st.fill_box_g(Vector3i(32, ty2, tz2), Vector3i(40, ty2, tz2 + 1), &"oak", 0)

	# 5. PAINTER'S WORKING PROPS ON SCAFFOLD DECKS & HANGING PIGMENT POTS!
	#    Tier 2 (`y=47`): Vivid Glazed Pigment Pots (Ultramarine Lapis, Cinnabar Vermilion, Malachite, Gold Ochre) + Brush Crocks!
	var deck2_pots := [
		[48, 30, &"lapis_azure", &"lapis_gleam"],
		[55, 30, &"cinnabar_vermilion", &"cinnabar_vermilion"],
		[62, 30, &"malachite_emerald", &"malachite_emerald"],
		[70, 30, &"gold_leaf_24k", &"gold_gleam"],
		[80, 30, &"siena_ochre", &"siena_ochre"],
	]
	for dp: Array in deck2_pots:
		var px := int(dp[0])
		var pz := int(dp[1])
		st.fill_box_g(Vector3i(px - 2, 47, pz - 2), Vector3i(px + 2, 50, pz + 2), &"ceramic_pot", 0)
		st.fill_box_g(Vector3i(px - 1, 50, pz - 1), Vector3i(px + 1, 51, pz + 1), dp[2] as StringName, 1)
		st.put_g(px, 51, pz, dp[3] as StringName, 0)
	#    Hanging Iron-Hooked Pigment Buckets suspended solidly from Tier 1 & Tier 2 front rails!
	var hang_pots := [
		[46, 54, 42, &"lapis_azure"],
		[76, 54, 42, &"cinnabar_vermilion"],
		[54, 34, 42, &"malachite_emerald"],
		[96, 34, 42, &"gold_ochre"],
	]
	for hp: Array in hang_pots:
		var hx := int(hp[0])
		var hy_rail := int(hp[1])
		var hz := int(hp[2])
		st.fill_box_g(Vector3i(hx, hy_rail - 4, hz + 1), Vector3i(hx, hy_rail + 1, hz + 1), &"wrought_iron", 0)  # Solid iron hook!
		st.put_g(hx, hy_rail + 1, hz, &"wrought_iron", 0)
		st.fill_box_g(Vector3i(hx - 2, hy_rail - 8, hz - 1), Vector3i(hx + 2, hy_rail - 4, hz + 3), &"ceramic_pot", 1)
		st.fill_box_g(Vector3i(hx - 1, hy_rail - 4, hz), Vector3i(hx + 1, hy_rail - 4, hz + 2), hp[3] as StringName, 1)

	#    Tier 1 (`y=27`): Fresh Wet *Intonaco* Lime Plaster Mortar Box + Wooden Hawk & Steel Trowel!
	st.fill_timber_box(Vector3i(50, 27, 30), Vector3i(66, 32, 39), false, &"walnut")
	st.fill_box_g(Vector3i(52, 31, 32), Vector3i(64, 33, 37), &"lime_putty_cream", 1)
	st.fill_box_g(Vector3i(70, 27, 33), Vector3i(76, 28, 38), &"poplar_panel", 1)  # Plasterer's hawk
	st.fill_box_g(Vector3i(71, 29, 34), Vector3i(75, 29, 37), &"lime_putty_cream", 0)
	st.fill_box_g(Vector3i(78, 27, 35), Vector3i(83, 27, 36), &"steel_trowel", 1)  # Steel trowel!

	#    Floor Foreground (`z=62..86`): Large Oak Lime-Slaking Barrel, Rolled *Sinopia* Cartoons & Pigment Chest!
	for dx in range(-7, 8):
		for dz in range(-7, 8):
			var d2 := dx * dx + dz * dz
			if d2 <= 52:
				var is_wall := d2 >= 32
				if is_wall:
					st.fill_box_g(Vector3i(32 + dx, 3, 72 + dz), Vector3i(32 + dx, 14, 72 + dz), &"oak", 0)
				else:
					st.fill_box_g(Vector3i(32 + dx, 3, 72 + dz), Vector3i(32 + dx, 12, 72 + dz), &"lime_putty_cream", 1)
	st.fill_box_g(Vector3i(25, 6, 65), Vector3i(39, 7, 79), &"wrought_iron", 0)  # Barrel hoop
	st.fill_box_g(Vector3i(25, 11, 65), Vector3i(39, 12, 79), &"wrought_iron", 0)
	#    Vellum Fresco Cartoon Scroll Table (`x=52..82, z=70..86, y=3..16`)
	for lx: int in [54, 78]:
		for lz: int in [72, 83]:
			st.fill_timber_box(Vector3i(lx, 3, lz), Vector3i(lx + 2, 13, lz + 2), true, &"walnut")
	st.fill_timber_box(Vector3i(52, 14, 70), Vector3i(82, 15, 86), false, &"scaffold_oak")
	st.fill_box_g(Vector3i(55, 16, 73), Vector3i(79, 16, 83), &"vellum", 0)  # Matte §3.4 architectural cartoon!
	st.fill_box_g(Vector3i(59, 16, 76), Vector3i(74, 16, 77), &"siena_ochre", 0)
	st.fill_box_g(Vector3i(64, 16, 79), Vector3i(70, 16, 81), &"lapis_azure", 1)

	# 6. Left Wall Candle Sconces, Foreground Brass Candelabrum & St. Luke's Guild Banner on Front-Right Pier!
	_build_candle_sconce(st, 14, 34, 58, 1, lit)
	_build_candle_sconce(st, 14, 54, 34, 1, lit)
	_build_brass_candelabrum(st, 108, 3, 72, 22, lit)
	# Extend right chapel pier cleanly & hang 100% RoT St. Luke's Banner unobstructed on left front nave pier (`x=6..15, z=58..76`)
	st.fill_box_g(Vector3i(118, 3, 54), Vector3i(125, 72, 86), &"chapel_limestone")
	_paint_rot_banner(st, 14, 24, 14, 20, 62, arms)  # Clean Guild Banner beside left chapel pier (mural 100% unobstructed!)
	st.fill_box_g(Vector3i(13, 3, 59), Vector3i(28, 46, 60), &"chapel_limestone", 1)  # Solid chapel bay return pier backing banner!

	st.door_world_pos = st.wp(66, 3, 104)
	st.walk_start_world = st.wp(24, 3, 98)
	st.walk_target_world = st.wp(108, 3, 98)
	st.anchors["fresco_mural"] = st.wp(56, 44, 15)
	st.anchors["giornata_seam"] = st.wp(75, 44, 16)
	st.anchors["scaffold_top"] = st.wp(66, 47, 35)
	st.interactables.append({"kind": "fresco_scaffold", "world_pos": st.wp(66, 47, 35), "stand_pos": st.wp(88, 3, 62)})
	st.interactables.append({"kind": "lime_barrel", "world_pos": st.wp(32, 12, 72), "stand_pos": st.wp(44, 3, 72)})
	if lit:
		st.add_light(Vector3(st.wp(60, 56, 34)), &"VAULT_KEY", 2.0, 22.0)
		st.add_light(Vector3(st.wp(108, 34, 72)), &"CANDLE_WARM", 1.6, 16.0)


# ==============================================================================
# 2. `lapis_and_vermilion_pigment_grinding_bench` (128 x 78 x 112)
# Sunlit Italian/medieval bottega workshop with porphyry grinding slabs & stone
# mullers crushing vivid heaps of Ultramarine Lapis Blue, Cinnabar Vermilion,
# Malachite Green, and Gold Ochre, egg-tempera bowls, squirrel-hair brush rack,
# gilded red-bole gesso panel on easel, and St. Luke's Guild Banner (§3.4 matte)!
# ==============================================================================

static func _build_lapis_and_vermilion_pigment_grinding_bench(st: _FrescoBuildState) -> void:
	st.fill_ground_pad(&"cobble")
	var lit := bool(st.plan.get("lanterns_lit", true))
	var arms: Dictionary = st.plan.get("arms", {})

	# 1. Sunlit Florentine Terracotta & Pale Limestone Bottega Floor (y=0..2)
	st.fill_box_g(Vector3i(6, 0, 8), Vector3i(121, 2, 104), &"chapel_limestone")
	for lz in range(10, 102):
		for lx in range(8, 120):
			var chk := ((lx / 6 + lz / 6) % 2 == 0)
			st.put_g(lx, 2, lz, &"chapel_limestone" if chk else &"terracotta", (lx + lz) % 3)

	# 2. Sunlit Studio Walls with Twin Tall Arched Windows & Terracotta Roof Canopy!
	st.fill_box_g(Vector3i(6, 3, 8), Vector3i(121, 48, 14), &"chapel_limestone")
	st.fill_box_g(Vector3i(6, 3, 8), Vector3i(12, 44, 92), &"chapel_limestone")
	st.fill_box_g(Vector3i(6, 3, 8), Vector3i(121, 11, 15), &"ashlar")
	for px: int in [6, 42, 82, 116]:
		st.fill_box_g(Vector3i(px, 3, 8), Vector3i(px + 4, 48, 16), &"chapel_limestone", 1)

	# Twin Bright Arched Bottega Windows (`x=16..38`, `x=88..110`)
	for wx0: int in [16, 88]:
		st.fill_box_g(Vector3i(wx0, 20, 8), Vector3i(wx0 + 22, 42, 14), &"air_clear")
		st.fill_box_g(Vector3i(wx0 - 1, 19, 8), Vector3i(wx0 + 23, 20, 15), &"chapel_limestone", 1)
		for wy in range(21, 43):
			for wx in range(wx0, wx0 + 23):
				var mull := (wx == wx0 or wx == wx0 + 11 or wx == wx0 + 22 or wy == 31 or wy == 42)
				st.put_g(wx, wy, 11, &"wrought_iron" if mull else &"window_glass", 1 if lit else 0)

	# Terracotta Eave Roof over Rear Atelier (`z=8..44, y=48..66`)
	for ry in range(0, 16):
		var z0 := 8 + ry
		var z1 := 43 - ry
		if z0 > z1:
			break
		var yr := 48 + ry
		st.fill_box_g(Vector3i(8, yr, z0), Vector3i(12, yr, z1), &"chapel_limestone", 0)
		st.fill_box_g(Vector3i(116, yr, z0), Vector3i(120, yr, z1), &"chapel_limestone", 0)
		for lx in range(6, 122):
			st.put_g(lx, yr, z0, &"terracotta", (lx + ry) % 3)
			st.put_g(lx, yr, z0 + 1, &"oak", 1)
			st.put_g(lx, yr, z1, &"terracotta", (lx + ry) % 3)
			st.put_g(lx, yr, z1 - 1, &"oak", 1)
	st.fill_box_g(Vector3i(6, 63, 23), Vector3i(121, 65, 27), &"terracotta", 0)

	# 3. BACK CENTER: 100% Rule-of-Tincture GUILD OF ST. LUKE BANNER (§3.4 Matte!) + Mineral Pigment Apothecary Shelves!
	_paint_rot_banner(st, 51, 21, 24, 24, 15, arms)
	for sx0: int in [16, 88]:
		st.fill_timber_box(Vector3i(sx0, 13, 15), Vector3i(sx0 + 24, 14, 21), false, &"walnut")
		st.fill_timber_box(Vector3i(sx0 + 2, 3, 15), Vector3i(sx0 + 4, 13, 20), true, &"walnut")
		st.fill_timber_box(Vector3i(sx0 + 20, 3, 15), Vector3i(sx0 + 22, 13, 20), true, &"walnut")
	# Row of Raw Mineral Rock Jars (Badakhshan Lapis Stones, Cinnabar Ore, Malachite Nodules, Siena Earth)!
	var shelf_jars := [
		[20, 18, &"lapis_azure", &"lapis_gleam"],
		[27, 18, &"cinnabar_vermilion", &"cinnabar_vermilion"],
		[34, 18, &"malachite_emerald", &"malachite_emerald"],
		[92, 18, &"gold_ochre", &"gold_gleam"],
		[99, 18, &"siena_ochre", &"siena_ochre"],
		[106, 18, &"lapis_deep", &"lapis_gleam"],
	]
	for sj: Array in shelf_jars:
		var jx := int(sj[0])
		var jz := int(sj[1])
		st.fill_box_g(Vector3i(jx - 2, 15, jz - 2), Vector3i(jx + 2, 18, jz + 2), &"ceramic_pot", 0)
		st.fill_box_g(Vector3i(jx - 1, 18, jz - 1), Vector3i(jx + 1, 20, jz + 1), sj[2] as StringName, 1)
		st.put_g(jx, 20, jz, sj[3] as StringName, 0)

	# 4. HERO CENTER-LEFT: HEAVY BOTTEGA PIGMENT GRINDING BENCH (`x=18..78, z=40..86`)!
	for lx: int in [20, 48, 72]:
		for lz: int in [42, 80]:
			st.fill_timber_box(Vector3i(lx, 3, lz), Vector3i(lx + 3, 16, lz + 3), true, &"walnut")
	st.fill_timber_box(Vector3i(20, 8, 42), Vector3i(75, 9, 83), false, &"oak")  # Lower pigment chest shelf
	st.fill_timber_box(Vector3i(18, 16, 40), Vector3i(78, 18, 86), false, &"scaffold_oak")

	#    (a) Imperial Red Porphyry Slab #1 (`x=22..48, z=44..72, y=19..21`) — Crushing BADAKHSHAN ULTRAMARINE LAPIS!
	st.fill_box_g(Vector3i(22, 19, 44), Vector3i(48, 21, 72), &"porphyry_slab", 0)
	st.fill_box_g(Vector3i(23, 21, 45), Vector3i(47, 21, 71), &"porphyry_slab", 1)
	_build_pigment_mound(st, 32, 22, 56, 7, 7, &"lapis_azure", &"lapis_gleam")  # Vivid Ultramarine Lapis Heap!
	#        Dome-Shaped Stone Porphyry Muller (`cx=41, cz=63, y=22..30`) grinding the lapis paste!
	for dy in range(9):
		var mr := 4 if dy <= 2 else (3 if dy <= 5 else 2)
		for dx in range(-mr, mr + 1):
			for dz in range(-mr, mr + 1):
				if dx * dx + dz * dz <= mr * mr + 1:
					st.put_g(41 + dx, 22 + dy, 63 + dz, &"lapis_azure" if dy == 0 else &"porphyry_slab", 1 if dy > 4 else 0)

	#    (b) Imperial Porphyry Slab #2 (`x=52..74, z=44..66, y=19..21`) — Crushing CINNABAR VERMILION & MALACHITE!
	st.fill_box_g(Vector3i(52, 19, 44), Vector3i(74, 21, 66), &"porphyry_slab", 0)
	_build_pigment_mound(st, 60, 22, 52, 5, 6, &"cinnabar_vermilion")           # Cinnabar Vermilion Mound!
	_build_pigment_mound(st, 68, 22, 60, 5, 5, &"malachite_emerald")            # Malachite Emerald Mound!
	#        Smaller Stone Muller resting beside Vermilion (`cx=56, cz=61, y=22..27`)
	st.fill_box_g(Vector3i(54, 22, 59), Vector3i(58, 24, 63), &"porphyry_slab", 1)
	st.fill_box_g(Vector3i(55, 25, 60), Vector3i(57, 27, 62), &"porphyry_slab", 0)

	#    (c) Foreground Gold Ochre Mound, Egg-Tempera Mixing Bowls & Squirrel-Hair Brush Rack (`x=22..74, z=74..84`)!
	_build_pigment_mound(st, 29, 19, 79, 4, 4, &"gold_ochre", &"gold_gleam")    # Gold Ochre Heap!
	_build_pigment_mound(st, 40, 19, 79, 4, 4, &"siena_ochre")                  # Siena Red Ochre Heap!
	#        Egg-Tempera Ceramic Bowls (golden yolk & binder cups!)
	for bx: int in [50, 58]:
		st.fill_box_g(Vector3i(bx - 2, 19, 76), Vector3i(bx + 2, 22, 81), &"ceramic_pot", 1)
		st.fill_box_g(Vector3i(bx - 1, 21, 77), Vector3i(bx + 1, 22, 80), &"gold_leaf_24k" if bx == 50 else &"intonaco_wet", 1)
	#        Vertical Squirrel-Hair Painter's Brush Rack (`x=64..75, z=74..82, y=19..30`)
	st.fill_timber_box(Vector3i(64, 19, 77), Vector3i(75, 20, 81), false, &"walnut")
	st.fill_timber_box(Vector3i(64, 21, 78), Vector3i(65, 29, 80), true, &"walnut")
	st.fill_timber_box(Vector3i(74, 21, 78), Vector3i(75, 29, 80), true, &"walnut")
	st.fill_timber_box(Vector3i(64, 28, 78), Vector3i(75, 29, 80), false, &"walnut")
	var brush_tips := [&"lapis_azure", &"cinnabar_vermilion", &"malachite_emerald", &"gold_leaf_24k"]
	for bi in range(4):
		var brx := 67 + bi * 2
		st.fill_box_g(Vector3i(brx, 21, 79), Vector3i(brx, 30, 79), &"poplar_panel", 1)
		st.put_g(brx, 31, 79, brush_tips[bi], 1)  # Pigment-dipped squirrel-hair bristle tip!

	# 5. HERO RIGHT: MASTER PAINTER'S EASEL WITH GILDED 24K GOLD-LEAF OVER RED-BOLE GESSO PANEL (`x=86..116, z=44..88`)!
	#    A-Frame Walnut Easel Legs grounded solidly at y=3
	st.line6_g(Vector3i(90, 3, 74), Vector3i(97, 46, 56), &"walnut", 0)
	st.line6_g(Vector3i(112, 3, 74), Vector3i(105, 46, 56), &"walnut", 0)
	st.line6_g(Vector3i(101, 3, 46), Vector3i(101, 46, 56), &"walnut", 1)  # Rear stabilizer leg
	st.fill_timber_box(Vector3i(88, 18, 66), Vector3i(114, 20, 70), false, &"walnut")  # Easel shelf ledge
	#    Gilded Poplar Panel (`x=89..113, y=21..45, z=63..66`) — Framed in Burnished 24K Gold-Leaf!
	for py in range(21, 46):
		var pz := 67 - (py - 21) / 5
		for px in range(89, 114):
			var is_frame := (px <= 91 or px >= 111 or py <= 23 or py >= 43)
			var grp := &"gold_leaf_24k"
			var sh := 1
			if is_frame:
				grp = &"burnished_gold" if ((px + py) % 3 == 0) else &"gold_leaf_24k"
			else:
				# Red Armenian Bole Gesso peeking on lower-right corner (showing active gilding in progress!)
				if px >= 103 and py <= 30:
					grp = &"red_bole_gesso"
					sh = (px + py) % 2
				else:
					# Radiant 24K Gold-Leaf background with central Ultramarine Lapis Arch & Vermilion Mantle!
					var d2 := (px - 101) * (px - 101) + (py - 36) * (py - 36)
					if d2 <= 20:
						grp = &"gold_gleam" if (lit and d2 >= 12) else &"fresco_skin"
					elif py <= 32 and absi(px - 101) <= 6:
						grp = &"lapis_azure" if absi(px - 101) >= 3 else &"cinnabar_vermilion"
					else:
						grp = &"gold_leaf_24k"
			st.put_g(px, py, pz, grp, sh)
			st.put_g(px, py, pz - 1, &"poplar_panel", 0)  # Solid poplar wood panel backing!

	#    Small Gold-Leaf Cushion & Agate Dog-Tooth Burnisher on small gilder's side stool (`x=88..112, z=78..90`)!
	st.fill_timber_box(Vector3i(92, 3, 79), Vector3i(94, 12, 81), true, &"walnut")
	st.fill_timber_box(Vector3i(108, 3, 79), Vector3i(110, 12, 81), true, &"walnut")
	st.fill_timber_box(Vector3i(92, 3, 88), Vector3i(94, 12, 90), true, &"walnut")
	st.fill_timber_box(Vector3i(108, 3, 88), Vector3i(110, 12, 90), true, &"walnut")
	st.fill_timber_box(Vector3i(90, 13, 78), Vector3i(112, 14, 91), false, &"walnut")
	st.fill_box_g(Vector3i(93, 15, 80), Vector3i(109, 16, 89), &"velvet_crimson", 0)  # Matte §3.4 gilder's cushion!
	st.fill_box_g(Vector3i(96, 17, 82), Vector3i(102, 17, 87), &"gold_leaf_24k", 1)   # Beaten 24K gold leaf square!
	st.fill_box_g(Vector3i(104, 17, 84), Vector3i(108, 17, 85), &"steel_trowel", 1)   # Agate dog-tooth burnisher!

	st.door_world_pos = st.wp(64, 3, 104)
	st.walk_start_world = st.wp(20, 3, 100)
	st.walk_target_world = st.wp(108, 3, 100)
	st.anchors["porphyry_lapis"] = st.wp(32, 24, 56)
	st.anchors["gesso_easel"] = st.wp(101, 32, 65)
	st.interactables.append({"kind": "pigment_slab", "world_pos": st.wp(32, 24, 56), "stand_pos": st.wp(32, 3, 94)})
	st.interactables.append({"kind": "gilding_easel", "world_pos": st.wp(101, 32, 65), "stand_pos": st.wp(101, 3, 96)})
	if lit:
		st.add_light(Vector3(st.wp(44, 34, 62)), &"BOTTEGA_SUN", 1.8, 18.0)
		st.add_light(Vector3(st.wp(101, 36, 74)), &"GOLD_EASEL_FILL", 1.6, 15.0)


# ==============================================================================
# 3. `slaked_lime_plaster_aging_pit` (128 x 74 x 112)
# Walled mason's courtyard with a sunken oak-planked 3-Year Slaked Lime Putty
# Pit brimming with creamy white *intonaco* plaster, washed river-sand bins,
# wooden plastering hawks & trowels, moisture test plaques & Guild Banner!
# ==============================================================================

static func _build_slaked_lime_plaster_aging_pit(st: _FrescoBuildState) -> void:
	st.fill_ground_pad(&"cobble")
	var lit := bool(st.plan.get("lanterns_lit", true))
	var arms: Dictionary = st.plan.get("arms", {})

	# 1. Walled Mason's Courtyard Cobble & Limestone Apron (y=0..4, with sunken pit cavity inside!)
	st.fill_box_g(Vector3i(6, 0, 8), Vector3i(121, 4, 104), &"chapel_limestone")
	for lz in range(10, 102):
		for lx in range(8, 120):
			st.put_g(lx, 4, lz, &"cobble" if ((lx + lz) % 3 != 0) else &"ashlar", (lx / 4 + lz / 4) % 3)

	# 2. Walled Stone Courtyard Perimeter (Back wall `z=8..14`, Left wall `x=6..12`, Right wall `x=115..121`) + Terracotta Coping!
	st.fill_box_g(Vector3i(6, 5, 8), Vector3i(121, 36, 14), &"chapel_limestone")
	st.fill_box_g(Vector3i(6, 5, 8), Vector3i(12, 28, 96), &"chapel_limestone")
	st.fill_box_g(Vector3i(115, 5, 8), Vector3i(121, 28, 96), &"chapel_limestone")
	st.fill_box_g(Vector3i(5, 36, 7), Vector3i(122, 38, 15), &"terracotta")
	st.fill_box_g(Vector3i(5, 28, 8), Vector3i(13, 30, 96), &"terracotta")
	st.fill_box_g(Vector3i(114, 28, 8), Vector3i(122, 30, 96), &"terracotta")
	# Open-sided Timber Shade Canopy sheltering the 3-Year Slaked Lime Pit (`x=18..78, z=14..46, y=36..52`)
	for px: int in [20, 74]:
		st.fill_timber_box(Vector3i(px, 5, 42), Vector3i(px + 3, 36, 45), true, &"oak")
	st.fill_timber_box(Vector3i(18, 36, 14), Vector3i(78, 38, 46), false, &"oak")
	for ry in range(0, 15):
		var z0 := 14 + ry
		var z1 := 45 - ry
		if z0 > z1:
			break
		var yr := 39 + ry
		st.fill_box_g(Vector3i(18, yr, z0), Vector3i(20, yr, z1), &"oak", 0)
		st.fill_box_g(Vector3i(76, yr, z0), Vector3i(78, yr, z1), &"oak", 0)
		for lx in range(17, 80):
			st.put_g(lx, yr, z0, &"terracotta", (lx + ry) % 3)
			if z0 + 1 <= z1:
				st.put_g(lx, yr, z0 + 1, &"oak", 1)
			st.put_g(lx, yr, z1, &"terracotta", (lx + ry) % 3)
			if z1 - 1 >= z0:
				st.put_g(lx, yr, z1 - 1, &"oak", 1)
	st.fill_box_g(Vector3i(17, 53, 28), Vector3i(79, 55, 31), &"terracotta", 0)

	# 100% Rule-of-Tincture Guild of St. Luke Banner on Courtyard Wall (`x=86..108, y=14..34, z=15`)!
	_paint_rot_banner(st, 86, 14, 20, 20, 15, arms)

	# 3. HERO CENTER-LEFT: SUNKEN OAK-PLANKED 3-YEAR SLAKED LIME PUTTY PIT (`x=20..76, z=26..78`)!
	#    Carve sunken basin (`y=1..4`) lined with heavy dark oak planking (`y=1..8` outer curb)
	st.fill_box_g(Vector3i(22, 1, 28), Vector3i(74, 4, 76), &"air_clear")
	st.fill_timber_box(Vector3i(20, 1, 26), Vector3i(76, 8, 29), false, &"doak")
	st.fill_timber_box(Vector3i(20, 1, 75), Vector3i(76, 8, 78), false, &"doak")
	st.fill_timber_box(Vector3i(20, 1, 26), Vector3i(23, 8, 78), false, &"doak")
	st.fill_timber_box(Vector3i(73, 1, 26), Vector3i(76, 8, 78), false, &"doak")
	#    Oak rim coping cap (`y=9`) + iron corner brackets
	st.fill_timber_box(Vector3i(19, 9, 25), Vector3i(77, 9, 29), false, &"scaffold_oak")
	st.fill_timber_box(Vector3i(19, 9, 75), Vector3i(77, 9, 79), false, &"scaffold_oak")
	st.fill_timber_box(Vector3i(19, 9, 25), Vector3i(23, 9, 79), false, &"scaffold_oak")
	st.fill_timber_box(Vector3i(73, 9, 25), Vector3i(77, 9, 79), false, &"scaffold_oak")
	#    Brimming Creamy-White 36-Month Slaked Lime *Intonaco* Putty (`x=24..72, z=30..74, y=1..7`)!
	for lz in range(30, 75):
		for lx in range(24, 73):
			var ripple := 1 if ((lx + lz * 2) % 9 < 3) else 0
			st.fill_box_g(Vector3i(lx, 1, lz), Vector3i(lx, 6 + ripple, lz), &"lime_putty_cream", (lx + lz) % 3)
			# Shallow glistening limewater seal edge along back quarter (`z=30..38`) preventing premature carbonation!
			if lz <= 38:
				st.put_g(lx, 7, lz, &"lime_water", 1)
	#    Oak Mixing Plank Bridge & Wooden Lime-Hoe resting across pit (`z=52..58, y=10`)!
	st.fill_timber_box(Vector3i(19, 10, 52), Vector3i(77, 11, 57), false, &"plank")
	st.line6_g(Vector3i(44, 7, 66), Vector3i(54, 24, 54), &"scaffold_oak", 1)  # Slaking hoe handle
	st.fill_box_g(Vector3i(41, 7, 65), Vector3i(47, 8, 67), &"wrought_iron", 0)

	# 4. HERO RIGHT: WASHED RIVER-SAND BINS (`x=84..112, z=30..64`) + SAND SIFTER!
	st.fill_timber_box(Vector3i(84, 5, 30), Vector3i(112, 16, 32), false, &"oak")
	st.fill_timber_box(Vector3i(84, 5, 62), Vector3i(112, 16, 64), false, &"oak")
	st.fill_timber_box(Vector3i(84, 5, 30), Vector3i(86, 16, 64), false, &"oak")
	st.fill_timber_box(Vector3i(110, 5, 30), Vector3i(112, 16, 64), false, &"oak")
	st.fill_timber_box(Vector3i(84, 5, 46), Vector3i(112, 14, 48), false, &"oak")  # Mid divider: fine vs coarse sand!
	#    Mounded golden washed river sand inside both bins
	for lz in range(33, 62):
		if lz >= 46 and lz <= 48:
			continue
		for lx in range(87, 110):
			var d_edge := mini(mini(lx - 87, 109 - lx), mini(absi(lz - 39), absi(lz - 55)))
			var sh_top := mini(18, 12 + d_edge / 2)
			st.fill_box_g(Vector3i(lx, 5, lz), Vector3i(lx, sh_top, lz), &"river_sand", (lx + lz) % 3)

	# 5. HERO FOREGROUND: MASON'S PLASTERER WORKTABLE WITH HAWKS, TROWELS & 3 MOISTURE CARBONATION TEST PLAQUES (`x=26..108, z=82..98`)!
	for lx: int in [30, 68, 102]:
		for lz: int in [84, 94]:
			st.fill_timber_box(Vector3i(lx, 5, lz), Vector3i(lx + 2, 14, lz + 2), true, &"walnut")
	st.fill_timber_box(Vector3i(28, 15, 82), Vector3i(106, 16, 98), false, &"scaffold_oak")
	#    Plastering Hawks & Trowels (`x=32..56, z=85..95`)
	st.fill_box_g(Vector3i(33, 17, 86), Vector3i(42, 18, 94), &"poplar_panel", 1)
	st.fill_box_g(Vector3i(35, 19, 88), Vector3i(40, 20, 92), &"lime_putty_cream", 1)
	st.fill_box_g(Vector3i(46, 17, 88), Vector3i(54, 17, 92), &"steel_trowel", 1)
	st.fill_box_g(Vector3i(54, 17, 89), Vector3i(58, 18, 91), &"walnut", 0)
	#    Three Tilted *Buon Fresco* Carbonation & Moisture Test Plaques (`x=64..102, y=17..26`)!
	#      Plaque 1 (Prime 75% Wet *Buon Fresco* Lapis): Gleaming Eternal Cobalt & Gold!
	#      Plaque 2 (Dry <15% *a Secco*): Chalky flaky pale blotches!
	#      Plaque 3 (<0°C Frost Spalled): Cracked icy-sand rubble!
	var plaque_specs := [
		[65, &"lapis_azure", &"gold_leaf_24k"],
		[79, &"arriccio_plaster", &"lapis_deep"],
		[93, &"lime_water", &"river_sand"],
	]
	for ps: Array in plaque_specs:
		var px0 := int(ps[0])
		st.fill_box_g(Vector3i(px0, 17, 85), Vector3i(px0 + 10, 25, 87), &"chapel_limestone", 0)
		st.fill_box_g(Vector3i(px0 + 1, 18, 88), Vector3i(px0 + 9, 24, 88), ps[1] as StringName, 1)
		st.fill_box_g(Vector3i(px0 + 3, 20, 88), Vector3i(px0 + 7, 22, 88), ps[2] as StringName, 1)

	st.door_world_pos = st.wp(64, 5, 104)
	st.walk_start_world = st.wp(20, 5, 102)
	st.walk_target_world = st.wp(108, 5, 102)
	st.anchors["lime_pit"] = st.wp(48, 8, 52)
	st.anchors["sand_bins"] = st.wp(98, 14, 48)
	st.anchors["test_plaques"] = st.wp(78, 22, 88)
	st.interactables.append({"kind": "slaked_lime_pit", "world_pos": st.wp(48, 8, 52), "stand_pos": st.wp(48, 5, 80)})
	if lit:
		st.add_light(Vector3(st.wp(56, 36, 56)), &"COURTYARD_SUN", 1.7, 18.0)


# ==============================================================================
# 4. `patrons_chapel_unveiling_and_gold_leaf_altar` (132 x 88 x 116)
# Warm candle-lit noble Gothic chapel glowing with completed azure-and-gold
# vaulted *buon fresco* narrative walls, a pinnacled 24K Gold-Leaf Gothic
# Polyptych Altarpiece, matte crimson kneeling cushions (§3.4), gleaming brass
# candelabra & 100% Rule-of-Tincture Patron Dynasty Arms!
# ==============================================================================

static func _build_patrons_chapel_unveiling_and_gold_leaf_altar(st: _FrescoBuildState) -> void:
	st.fill_ground_pad(&"dstone")
	var lit := bool(st.plan.get("lanterns_lit", true))
	var patron_arms: Dictionary = st.plan.get("patron_arms", st.plan.get("arms", {}))

	# 1. Dark Polished Marble & Burnished-Gold Inlaid Chapel Nave Floor (y=0..2)
	st.fill_box_g(Vector3i(6, 0, 8), Vector3i(125, 2, 108), &"chapel_marble")
	for lz in range(10, 106):
		for lx in range(8, 124):
			var chk := ((lx / 8 + lz / 8) % 2 == 0)
			var is_gold := (lx == 66 or lz == 64) and lx >= 16 and lx <= 116 and lz >= 16 and lz <= 102
			st.put_g(lx, 2, lz, &"burnished_gold" if is_gold else (&"chapel_marble" if chk else &"dstone"), 0)

	# 2. Vaulted Gothic Noble Chapel Walls (`z=8..14`, `x=6..13`, `x=118..125`) + COMPLETED AZURE-AND-GOLD *BUON FRESCO* WALLS!
	st.fill_box_g(Vector3i(6, 3, 8), Vector3i(125, 68, 14), &"chapel_limestone")
	st.fill_box_g(Vector3i(6, 3, 8), Vector3i(13, 62, 102), &"chapel_limestone")
	st.fill_box_g(Vector3i(118, 3, 8), Vector3i(125, 62, 102), &"chapel_limestone")
	#    Completed Radiant Ultramarine Lapis & 24K Gold-Star Vault Fresco covering Rear Apse Wall (`x=14..117, y=14..64, z=15`)!
	for ly in range(14, 65):
		for lx in range(14, 118):
			var grp := &"lapis_deep" if ly > 48 else &"lapis_azure"
			var sh := (lx / 4 + ly / 4) % 3
			if ly <= 16 or ly >= 62:
				grp = &"gold_leaf_24k"
				sh = 1
			elif ly <= 19:
				grp = &"cinnabar_vermilion" if ((lx / 4) % 2 == 0) else &"malachite_emerald"
			else:
				# Gleaming 24K Gold Star Constellation across the Heavenly Lapis Apse Vault!
				if (lx % 10 == 4 and ly % 8 == 5) or (lx % 14 == 9 and ly % 10 == 2):
					grp = &"gold_gleam" if lit else &"gold_leaf_24k"
					sh = 1
				# Painted Gothic Golden Arch Framing Rib bands on Rear Fresco!
				if absi(lx - 32) <= 1 or absi(lx - 100) <= 1:
					grp = &"gold_leaf_24k"
					sh = 1
			st.put_g(lx, ly, 15, grp, sh)

	#    Completed Narrative *Buon Fresco* Panels along Left (`x=14`) & Right (`x=117`) Nave Walls (`z=24..88, y=16..52`)!
	for side_x: int in [14, 117]:
		for lz in range(24, 89):
			for ly in range(16, 53):
				var is_trim := (ly <= 17 or ly >= 51 or lz == 24 or lz == 56 or lz == 88)
				var grp := &"gold_leaf_24k" if is_trim else &"lapis_azure"
				var sh := 1 if is_trim else 0
				if not is_trim:
					if ly >= 20 and ly <= 38 and (absi(lz - 40) <= 5 or absi(lz - 72) <= 5):
						grp = &"cinnabar_vermilion" if (lz < 56) else &"malachite_emerald"
						sh = 1
					elif ly >= 39 and ly <= 45 and (absi(lz - 40) <= 3 or absi(lz - 72) <= 3):
						grp = &"gold_leaf_24k"  # Painted saintly halo!
						sh = 1
					elif (lz % 9 == 2 and ly % 7 == 4):
						grp = &"gold_gleam" if lit else &"gold_leaf_24k"
						sh = 1
				st.put_g(side_x, ly, lz, grp, sh)

	#    Starry Ultramarine & Gold Vaulted Chapel Ceiling Canopy over Rear Sanctuary (`z=8..44, y=64..82`)!
	for ry in range(0, 16):
		var z0 := 8 + ry
		var z1 := 43 - ry
		if z0 > z1:
			break
		var yr := 64 + ry
		for lx in range(6, 126):
			st.put_g(lx, yr, z0, &"chapel_limestone", (lx + ry) % 3)
			st.put_g(lx, yr, z1, &"chapel_limestone", (lx + ry) % 3)
			if lx <= 13 or lx >= 118:
				st.fill_box_g(Vector3i(lx, yr, z0 + 1), Vector3i(lx, yr, z1 - 1), &"chapel_limestone", 0)
	st.fill_box_g(Vector3i(6, 79, 22), Vector3i(125, 81, 29), &"chapel_limestone", 1)
	#    Gilded Gothic Boss Cresting along front vault edge (`z=42..43, y=64..66`)
	for gx in range(16, 116, 6):
		st.fill_box_g(Vector3i(gx, 64, 42), Vector3i(gx + 2, 66, 43), &"gold_leaf_24k", 1)

	# 3. 100% RULE-OF-TINCTURE PATRON DYNASTY ARMS BANNERS flanking the High Altar (`x=18..34`, `x=98..114, z=16`)!
	_paint_rot_banner(st, 18, 28, 16, 22, 16, patron_arms)
	_paint_rot_banner(st, 98, 28, 16, 22, 16, patron_arms)

	# 4. HERO CENTER: THREE-STEP SANCTUARY DAIS & CARVED HIGH ALTAR (`x=28..104, z=22..58, y=3..20`)!
	st.fill_box_g(Vector3i(22, 3, 20), Vector3i(110, 5, 62), &"chapel_limestone", 1)
	st.fill_box_g(Vector3i(28, 6, 22), Vector3i(104, 8, 56), &"velvet_crimson", 0)     # Matte §3.4 Sanctuary Carpet!
	st.fill_box_g(Vector3i(28, 8, 56), Vector3i(104, 8, 56), &"her_or", 1)             # Matte gold border
	#    Carved Stone High Altar Mensa (`x=36..96, z=26..44, y=9..19`) draped in Crisp Matte Altar Linen (§3.4)!
	st.fill_box_g(Vector3i(38, 9, 26), Vector3i(94, 18, 43), &"chapel_limestone", 1)
	st.fill_box_g(Vector3i(36, 19, 25), Vector3i(96, 20, 45), &"altar_linen", 0)       # Matte §3.4 Altar Cloth!
	st.fill_box_g(Vector3i(36, 16, 44), Vector3i(96, 19, 45), &"altar_linen", 1)       # Draped linen frontlet
	st.fill_box_g(Vector3i(40, 11, 44), Vector3i(92, 15, 44), &"velvet_crimson", 0)    # Crimson antependium!
	st.fill_box_g(Vector3i(64, 11, 44), Vector3i(68, 15, 44), &"her_or", 1)            # Gold cross motif

	# 5. HERO SHOWPIECE: MONUMENTAL PINNACLED 24K GOLD-LEAF GOTHIC POLYPTYCH ALTARPIECE (`x=38..94, z=26..33, y=21..62`)!
	#    Painted Predella Narrative Base (`x=38..94, y=21..25, z=27..32`)
	st.fill_box_g(Vector3i(38, 21, 27), Vector3i(94, 25, 32), &"burnished_gold", 0)
	for px in range(41, 92, 10):
		st.fill_box_g(Vector3i(px, 22, 32), Vector3i(px + 7, 24, 32), &"lapis_azure" if ((px / 10) % 2 == 0) else &"cinnabar_vermilion", 1)

	#    Five-Bay Gothic Polyptych Panels:
	#      Bay 1 (`x=39..48`, h=20), Bay 2 (`x=49..58`, h=24), CENTER BAY (`x=59..73`, h=30),
	#      Bay 4 (`x=74..83`, h=24), Bay 5 (`x=84..93`, h=20)!
	var bays := [
		[39, 48, 26, 44, &"malachite_emerald", &"gold_ochre"],
		[49, 58, 26, 48, &"cinnabar_vermilion", &"lapis_azure"],
		[59, 73, 26, 54, &"lapis_azure", &"cinnabar_vermilion"],
		[74, 83, 26, 48, &"cinnabar_vermilion", &"malachite_emerald"],
		[84, 93, 26, 44, &"malachite_emerald", &"lapis_azure"],
	]
	for bspec: Array in bays:
		var bx0 := int(bspec[0])
		var bx1 := int(bspec[1])
		var by0 := int(bspec[2])
		var by1 := int(bspec[3])
		var robe_g: StringName = bspec[4]
		var trim_g: StringName = bspec[5]
		var bcx := (bx0 + bx1) / 2
		# Solid gilded wooden backing + outer 24K gold-leaf Gothic frame
		st.fill_box_g(Vector3i(bx0, by0, 27), Vector3i(bx1, by1, 30), &"gold_leaf_24k", 1)
		st.fill_box_g(Vector3i(bx0 + 1, by0 + 1, 30), Vector3i(bx1 - 1, by1 - 2, 31), &"gold_leaf_24k", 1)
		# Painted figure inside each recessed gilded arch panel (`z=31`)!
		for py in range(by0 + 1, by1 - 2):
			for px in range(bx0 + 2, bx1 - 1):
				var grp := &"gold_leaf_24k"
				var sh := 1
				if py <= by0 + (by1 - by0) / 2 + 2 and absi(px - bcx) <= ((bx1 - bx0) / 3):
					grp = robe_g if absi(px - bcx) >= 2 else trim_g
					sh = 1 if px >= bcx else 0
				elif py >= by1 - 9 and py <= by1 - 5 and absi(px - bcx) <= 2:
					grp = &"fresco_skin"
					sh = 0
				elif (px - bcx) * (px - bcx) + (py - (by1 - 7)) * (py - (by1 - 7)) <= 16:
					grp = &"gold_gleam" if lit else &"gold_leaf_24k"
					sh = 1
				st.put_g(px, py, 31, grp, sh)
		# Towering Pierced Gothic Tracery Gable & Crocketed Pinnacle Spire rising above every bay!
		var spire_h := 9 if (bx1 - bx0) >= 12 else 6
		for sy in range(spire_h):
			var half_w := maxi(0, ((bx1 - bx0) / 2) - (sy * ((bx1 - bx0) / 2)) / maxi(1, spire_h - 1))
			st.fill_box_g(Vector3i(bcx - half_w, by1 + 1 + sy, 28), Vector3i(bcx + half_w, by1 + 1 + sy, 31), &"gold_leaf_24k", 1)
		st.put_g(bcx, by1 + spire_h + 1, 29, &"gold_gleam" if lit else &"gold_leaf_24k", 1)
		st.put_g(bcx, by1 + spire_h + 1, 30, &"gold_leaf_24k", 1)
	#    Gilded divider buttress colonnettes between polyptych bays
	for dx_col: int in [39, 49, 59, 73, 83, 93]:
		st.fill_box_g(Vector3i(dx_col, 26, 30), Vector3i(dx_col, 48, 32), &"burnished_gold", 1)

	#    Altar Liturgical Candlesticks & Chalice resting on Altar Linen (`y=21`, `z=38..42`)!
	for cx_alt: int in [44, 88]:
		st.fill_box_g(Vector3i(cx_alt - 1, 21, 39), Vector3i(cx_alt + 1, 23, 41), &"brass_candle", 1)
		st.fill_box_g(Vector3i(cx_alt, 24, 40), Vector3i(cx_alt, 28, 40), &"candle_wax", 1)
		if lit:
			st.fill_box_g(Vector3i(cx_alt, 29, 40), Vector3i(cx_alt, 31, 40), &"candle_flame_glow", 1)
	st.fill_box_g(Vector3i(64, 21, 38), Vector3i(68, 22, 42), &"gold_leaf_24k", 1)  # Altar chalice base
	st.fill_box_g(Vector3i(65, 23, 39), Vector3i(67, 26, 41), &"gold_leaf_24k", 1)

	# 6. TWIN TALL ORNATE BRASS CANDELABRA & WALL CANDLE SCONCES illuminating the Chapel!
	_build_brass_candelabrum(st, 22, 6, 48, 24, lit)
	_build_brass_candelabrum(st, 110, 6, 48, 24, lit)
	_build_candle_sconce(st, 15, 36, 74, 1, lit)
	_build_candle_sconce(st, 116, 36, 74, -1, lit)

	# 7. HERO FOREGROUND: CARVED WALNUT PRIE-DIEU & MATTE CRIMSON VELVET KNEELING CUSHIONS (§3.4 Matte!)
	#    Center-Left & Center-Right Patron Kneeling Cushions (`x=34..54`, `x=78..98`, `z=74..94`)
	for kx0: int in [34, 78]:
		# Carved walnut prie-dieu kneeling desk (`z=74..82`)
		st.fill_timber_box(Vector3i(kx0, 3, 74), Vector3i(kx0 + 20, 6, 86), false, &"walnut")
		st.fill_timber_box(Vector3i(kx0 + 1, 7, 74), Vector3i(kx0 + 19, 17, 78), false, &"walnut")
		st.fill_timber_box(Vector3i(kx0, 18, 73), Vector3i(kx0 + 20, 19, 80), false, &"mahogany")
		# Open Illuminated Hours Manuscript on prie-dieu ledge (matte §3.4 vellum!)
		st.fill_box_g(Vector3i(kx0 + 5, 20, 74), Vector3i(kx0 + 15, 20, 79), &"vellum", 0)
		st.fill_box_g(Vector3i(kx0 + 7, 20, 75), Vector3i(kx0 + 9, 20, 77), &"lapis_azure", 1)
		st.fill_box_g(Vector3i(kx0 + 11, 20, 75), Vector3i(kx0 + 13, 20, 77), &"gold_leaf_24k", 1)
		# Plush MATTE CRIMSON VELVET KNEELING CUSHION with Gold Tassels (§3.4 Cloth!)
		st.fill_box_g(Vector3i(kx0 + 2, 7, 81), Vector3i(kx0 + 18, 9, 91), &"velvet_crimson", 1)
		st.fill_box_g(Vector3i(kx0 + 3, 10, 82), Vector3i(kx0 + 17, 10, 90), &"velvet_crimson", 0)
		st.put_g(kx0 + 2, 9, 81, &"her_or", 1)
		st.put_g(kx0 + 18, 9, 81, &"her_or", 1)
		st.put_g(kx0 + 2, 9, 91, &"her_or", 1)
		st.put_g(kx0 + 18, 9, 91, &"her_or", 1)

	st.door_world_pos = st.wp(66, 3, 106)
	st.walk_start_world = st.wp(56, 3, 104)
	st.walk_target_world = st.wp(76, 3, 104)
	st.anchors["gold_leaf_polyptych"] = st.wp(66, 38, 31)
	st.anchors["high_altar"] = st.wp(66, 20, 38)
	st.anchors["patron_cushions"] = st.wp(66, 10, 86)
	st.interactables.append({"kind": "gold_leaf_polyptych", "world_pos": st.wp(66, 38, 31), "stand_pos": st.wp(66, 6, 54)})
	st.interactables.append({"kind": "patron_prie_dieu", "world_pos": st.wp(44, 18, 78), "stand_pos": st.wp(44, 3, 94)})
	if lit:
		st.add_light(Vector3(st.wp(66, 44, 46)), &"POLYPTYCH_GLOW", 2.2, 20.0)
		st.add_light(Vector3(st.wp(22, 36, 48)), &"CANDELABRUM_L", 1.8, 16.0)
		st.add_light(Vector3(st.wp(110, 36, 48)), &"CANDELABRUM_R", 1.8, 16.0)


# ==============================================================================
# 4-Way Cardinal Rotation & Deterministic World Hashing Helpers
# ==============================================================================

static func _rot_local_pt(p: Vector3i, lot: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(0, 0, 1):
		return p
	if facing == Vector3i(1, 0, 0):
		return Vector3i(p.z, p.y, lot.x - 1 - p.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(lot.x - 1 - p.x, p.y, lot.z - 1 - p.z)
	return Vector3i(lot.z - 1 - p.z, p.y, p.x)


static func _rot_dir(d: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(0, 0, 1):
		return d
	if facing == Vector3i(1, 0, 0):
		return Vector3i(d.z, d.y, -d.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(-d.x, d.y, -d.z)
	return Vector3i(-d.z, d.y, d.x)


static func _rot_world_pt(wp: Vector3i, s_origin: Vector3i, canon_lot: Vector3i, d_origin: Vector3i, facing: Vector3i) -> Vector3i:
	return d_origin + _rot_local_pt(wp - s_origin, canon_lot, facing)


static func _blit_and_transform(
		src: VoxelVolume, s_origin: Vector3i, canon_lot: Vector3i,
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
# Internal Voxel Build State
# ==============================================================================

class _FrescoBuildState:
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
			"arms": (plan.get("arms", {}) as Dictionary).duplicate(true),
			"patron_arms": (plan.get("patron_arms", {}) as Dictionary).duplicate(true),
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
			"anchors": anchors,
			"interactables": interactables,
			"lights": lights,
		}
		res["hash"] = FrescoVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
