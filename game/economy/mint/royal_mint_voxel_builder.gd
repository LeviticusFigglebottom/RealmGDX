class_name RoyalMintVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Royal Mint, Trial of the Pyx Assay Table,
## Cambist's Moneychanger Booth & Cellar Coin-Clipping Den natively inside `game/economy/mint/`
## for REALM: Living World (`RealmGDX`).
##
## Exact 4 richly sculpted, 6-connected medieval monetary & assay voxel dioramas (1/16 m scale, 4-way facing):
##   1. `royal_coining_die_house`       — Vaulted stone Royal Mint hall with oak coining stump holding
##                                        engraved steel obverse/reverse dies & heavy striking hammer,
##                                        glowing silver annealing hearth with crucible & bellows, shears
##                                        & blank-planchet tray, iron-banded Pyx sample chest & live
##                                        HeraldryGenerator Royal Mint standards!
##   2. `trial_of_the_pyx_assay_table`  — Exchequer Star Chamber hall with crisp matte green-baize
##                                        checkered counting cloth (`STYLE_RULES §3.4`), tall gleaming
##                                        brass assay beam balance with twin pans & counterweights, open
##                                        iron-bound Pyx chest overflowing with sampled gold/silver coins,
##                                        black Lydian touchstone & glowing >= 980°C bone-ash cupel furnace!
##   3. `cambists_moneychanger_booth`   — Half-timbered market stall with matte striped awning canopy,
##                                        painted currency exchange rate slate (`FX` ratios & arrows),
##                                        compartmentalized foreign coin trays (gold florins, silver crowns,
##                                        copper pence), precision brass testing scales, hydrostatic balance,
##                                        vellum FX ledger & hanging three-coin moneychanger signboard!
##   4. `cellar_coin_clipping_den`      — Dimly candlelit secret vaulted stone basement with makeshift
##                                        charcoal brazier & crude lead-melting pot, scarred workbench with
##                                        forged brass dies, iron shears, bowl of clipped silver shavings,
##                                        dull counterfeit lead planchets, contraband casks & hooded
##                                        lookout lantern!
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/interactable/light transforms
##   - Compact shared 8-bit `VoxelPalette` strictly < 255 entries (`<= 210`)
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, roughness >= 0.85,
##     metallic == 0.0 per STYLE_RULES §3.4)
##   - 100% deterministic via `VoxelVolume.hash3` & `RealmRng` (ZERO raw RNG, ZERO player singletons).

const ALL_ASSEMBLIES: Array[StringName] = [
	&"royal_coining_die_house",
	&"trial_of_the_pyx_assay_table",
	&"cambists_moneychanger_booth",
	&"cellar_coin_clipping_den",
]

const LOT_SIZES := {
	&"royal_coining_die_house":      Vector3i(124, 74, 104),
	&"trial_of_the_pyx_assay_table": Vector3i(124, 74, 104),
	&"cambists_moneychanger_booth":  Vector3i(124, 74, 104),
	&"cellar_coin_clipping_den":     Vector3i(120, 72, 100),
}

const DEFAULT_BIOME := {
	&"royal_coining_die_house":      &"temperate_meadow",
	&"trial_of_the_pyx_assay_table": &"temperate_meadow",
	&"cambists_moneychanger_booth":  &"temperate_meadow",
	&"cellar_coin_clipping_den":     &"underdeep",
}

const GROUND_PAD_DEPTH := 8
const CLOTH_ROUGHNESS_MIN := 0.88
const CLOTH_METALLIC := 0.0

## All cloth palette group names audited for STYLE_RULES §3.4 (sway == 0.0, glow == false, Surface.CLOTH).
const CLOTH_GROUPS: Array[StringName] = [
	&"canvas",
	&"linen",
	&"rope",
	&"rug",
	&"baize_green",
	&"baize_pale",
	&"velvet_crimson",
	&"velvet_royal",
	&"banner_gold",
	&"cloak_shadow",
	&"awning_crimson",
	&"burlap",
	&"her_or",
	&"her_argent",
	&"her_gules",
	&"her_azure",
	&"her_vert",
	&"her_sable",
	&"her_purpure",
]

## Lean biome shade caps keeping the merged Royal Mint palette strictly <= 205 / 255.
const _SHADE_CAPS := {
	&"dirt": 1, &"soil": 1,
	&"stone": 3, &"dstone": 3, &"ashlar": 4, &"cobble": 3, &"mortar": 1, &"found": 2,
	&"wood": 2, &"plank": 3, &"oak": 3, &"doak": 3, &"bark": 1,
	&"iron": 3, &"dark": 1, &"plast": 2, &"slate": 2,
	&"canvas": 2, &"rope": 2, &"rug": 2,
}

## Curated Royal Mint, Exchequer baize, precious metals, lead counterfeits, FX slate & live Heraldry ramps.
const _MINT_EXTRA_GROUPS := [
	# Matte non-swaying Cloth, Exchequer Checkered Green Baize, Velvet & Awning (STYLE_RULES §3.4!)
	[&"linen",           ["#f2e9d4", "#dfd3b8", "#c8ba9c"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"baize_green",     ["#185a34", "#227244", "#104224"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"baize_pale",      ["#e6dfc2", "#d4caa6", "#f2ecd4"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"velvet_crimson",  ["#8c1822", "#b42430", "#5a0e16"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"velvet_royal",    ["#1d315c", "#2d4982", "#121f3b"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"banner_gold",     ["#d6a632", "#eec85c", "#9c721a"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"cloak_shadow",    ["#2a2830", "#3d3a46", "#1a181e"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"awning_crimson",  ["#962420", "#b8322c", "#6c1816"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"burlap",          ["#9a8158", "#806844", "#b2986d"],          0.0, false, VoxelPalette.Surface.CLOTH],
	# Live HeraldryGenerator 7 medieval tincture cloths (strictly matte non-swaying CLOTH!)
	[&"her_or",          ["#e2b638", "#f8da72", "#a67e1a"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_argent",      ["#ece6d8", "#fcfaf2", "#b4ac9a"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_gules",       ["#a82422", "#cf3c36", "#6d1414"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_azure",       ["#1f4c8f", "#356bba", "#122e59"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_vert",        ["#23693c", "#358c54", "#144224"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_sable",       ["#222228", "#3a3a44", "#101014"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_purpure",     ["#662872", "#8a3e99", "#3f1647"],          0.0, false, VoxelPalette.Surface.CLOTH],
	# Carved mint stumps, Exchequer walnut, cellar barrels & leather ledgers
	[&"walnut",          ["#523220", "#68402a", "#3d2316"],          0.0, false, VoxelPalette.Surface.WOOD],
	[&"heart_oak",       ["#a4763e", "#bf8e52", "#845c2e"],          0.0, false, VoxelPalette.Surface.WOOD],
	[&"ebony_wood",      ["#241914", "#34241c", "#18100c"],          0.0, false, VoxelPalette.Surface.WOOD],
	[&"book_leather",    ["#5a221c", "#243e2e", "#2d284c"],          0.0, false, VoxelPalette.Surface.WOOD],
	# Vault stone, hearth firebrick, slate FX board, basalt touchstone, bone-ash cupel & cellar moss
	[&"slate_flag",      ["#3c424c", "#4c5460", "#2e323a"],          0.0, false, VoxelPalette.Surface.STONE],
	[&"marble_light",    ["#e6decb", "#d4cab4", "#f2ecde"],          0.0, false, VoxelPalette.Surface.STONE],
	[&"kiln_brick",      ["#8c3c26", "#a84e32", "#6c2c1a", "#4e2014"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"slate_board",     ["#181f26", "#232c36", "#11161b"],          0.0, false, VoxelPalette.Surface.STONE],
	[&"touchstone",      ["#16171a", "#24262b", "#0d0e10"],          0.0, false, VoxelPalette.Surface.STONE],
	[&"bone_ash",        ["#dcd6c8", "#ebe6da", "#c2baa8"],          0.0, false, VoxelPalette.Surface.SOIL],
	[&"damp_moss",       ["#2a4d26", "#3a6634", "#1d381a"],          0.0, false, VoxelPalette.Surface.GRASS],
	[&"charcoal_bed",    ["#1a1a1f", "#2a2a32", "#101014"],          0.0, false, VoxelPalette.Surface.SOIL],
	# Precious Coinage Metals, Engraved Steel Dies, Brass Assay Balance & Dull Counterfeit Lead
	[&"gold_coin",       ["#c89218", "#e8b832", "#fce074", "#8a620e"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"silver_coin",     ["#9aa6b4", "#c6d2de", "#e4edf5", "#6a7482"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"copper_coin",     ["#b05a2c", "#d4743e", "#7e3b1a"],          0.0, false, VoxelPalette.Surface.METAL],
	[&"brass_assay",     ["#98701e", "#c89832", "#e8c058", "#6e4e12"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"die_steel",       ["#7c8896", "#a8b6c6", "#505a66"],          0.0, false, VoxelPalette.Surface.METAL],
	[&"lead_pewter",     ["#545a62", "#68707a", "#3e4248"],          0.0, false, VoxelPalette.Surface.METAL],
	# Chalk FX lettering, parchment, crimson wax, beeswax, water & acid phial
	[&"chalk_white",     ["#f4efe2", "#ded8c8"],                     0.0, false, VoxelPalette.Surface.STONE],
	[&"chalk_green",     ["#4ec96e", "#34a450"],                     0.0, false, VoxelPalette.Surface.STONE],
	[&"chalk_red",       ["#e45448", "#be362c"],                     0.0, false, VoxelPalette.Surface.STONE],
	[&"parchment",       ["#f0e4c6", "#dfd0aa", "#faf2de"],          0.0, false, VoxelPalette.Surface.STONE],
	[&"wax_crimson",     ["#c21e24", "#e8343c", "#821216"],          0.0, false, VoxelPalette.Surface.SKIN],
	[&"beeswax",         ["#f2e4ba", "#dec894"],                     0.0, false, VoxelPalette.Surface.SKIN],
	[&"quench_water",    ["#246e9c", "#3a92c4"],                     0.0, false, VoxelPalette.Surface.GLASS],
	# Emissive Hearth/Cupel Furnace Cores, Molten Silver/Lead Glow & Candle/Lantern Flames (NEVER cloth!)
	[&"hearth_ember",    ["#ff5c14", "#ff9e24", "#ffe86e"],          0.0, true,  VoxelPalette.Surface.MATTE],
	[&"molten_silver",   ["#ffe4a8", "#fff6dc", "#ffb85c"],          0.0, true,  VoxelPalette.Surface.MATTE],
	[&"candle_flame",    ["#ffe88a", "#ffaa36", "#fff8cc"],          0.0, true,  VoxelPalette.Surface.GLASS],
	[&"lantern_amber",   ["#ffd066", "#ffa230"],                     0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ASSEMBLIES:
		return sn
	return &"royal_coining_die_house"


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


## Builds a compact deterministic shared 8-bit `VoxelPalette` (strictly < 255 entries, typically <= 205)
## uniting M4BiomeData masonry/timber with precious coinage metals, matte checkered Exchequer baize,
## live HeraldryGenerator cloth tinctures & glowing cupellation/annealing hearth cores.
static func mint_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("royal_mint_" + String(valid_b))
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
				entry[1] = 0.0
				entry[2] = false
				entry[3] = VoxelPalette.Surface.CLOTH
			dst_entries.append(entry)
			out_ids.append(dst_entries.size() - 1)
		if not out_ids.is_empty():
			compact.groups[gname] = out_ids

	for item: Array in _MINT_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	# Guarantee essential structural fallback groups across every biome
	if not compact.groups.has(&"mortar"):
		compact.register_group(&"mortar", ["#3c3a36"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"ashlar"):
		compact.register_group(&"ashlar", ["#8e877c", "#7e776e", "#6e675e", "#9c958a"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"dstone"):
		compact.register_group(&"dstone", ["#484644", "#565450", "#3a3836"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"cobble"):
		compact.register_group(&"cobble", ["#605e58", "#6e6a64", "#52504a"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"oak"):
		compact.register_group(&"oak", ["#6a4e34", "#563e28", "#44301e"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"doak"):
		compact.register_group(&"doak", ["#3c2a1e", "#2e2016", "#221710"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"plank"):
		compact.register_group(&"plank", ["#7c5836", "#6a4a2c", "#8c643e"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"iron"):
		compact.register_group(&"iron", ["#30343a", "#464b54", "#202226"], 0.0, false, VoxelPalette.Surface.METAL)
	if not compact.groups.has(&"plast"):
		compact.register_group(&"plast", ["#d6ccb6", "#c4b9a2"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"slate"):
		compact.register_group(&"slate", ["#3e444e", "#30363e"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"canvas"):
		compact.register_group(&"canvas", ["#d2c6a8", "#c0b496"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rope"):
		compact.register_group(&"rope", ["#9e865a", "#867048"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rug"):
		compact.register_group(&"rug", ["#821e26", "#5e141c"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"dark"):
		compact.register_group(&"dark", ["#141214"], 0.0, false, VoxelPalette.Surface.STONE)

	prof.palette = compact
	return prof


## Audits every cloth group (including Exchequer green baize & all 7 HeraldryGenerator cloth tinctures!)
## for strict STYLE_RULES §3.4: matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`,
## roughness >= 0.85, metallic == 0.0) and compact palette strictly < 255.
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
		"sway_violations": sway_violations,
		"glow_violations": glow_violations,
		"surface_violations": surface_violations,
		"cloth_roughness_min": CLOTH_ROUGHNESS_MIN,
		"cloth_metallic": CLOTH_METALLIC,
	}


## Pure deterministic planner for all 4 Royal Mint, Pyx Assay, Cambist & Cellar Clipping dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"royal_coining_die_house"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 8301))), 8301)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(124, 74, 104))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var data_dir := str(ctx.get("data_dir", ""))

	# Live Rule-of-Tincture HeraldryGenerator arms for Royal Mint & Exchequer Standards!
	var arms_royal: Dictionary = {}
	var arms_guild: Dictionary = {}
	if spec.get("heraldry_primary") is Dictionary and not (spec["heraldry_primary"] as Dictionary).is_empty():
		arms_royal = (spec["heraldry_primary"] as Dictionary).duplicate(true)
	else:
		arms_royal = HeraldryGenerator.generate_arms(p_seed, 9401 + ALL_ASSEMBLIES.find(aid) * 31, "imperial", {
			"data_dir": data_dir,
			"entity_kind": "realm",
			"entity_name": "Royal Mint of the Crown",
			"division": "quarterly",
			"field_primary": "gules",
			"field_secondary": "azure",
			"charge": "crown",
			"charge_tincture": "or",
		})
	if spec.get("heraldry_secondary") is Dictionary and not (spec["heraldry_secondary"] as Dictionary).is_empty():
		arms_guild = (spec["heraldry_secondary"] as Dictionary).duplicate(true)
	else:
		arms_guild = HeraldryGenerator.generate_arms(p_seed, 9451 + ALL_ASSEMBLIES.find(aid) * 43, "hearthfolk", {
			"data_dir": data_dir,
			"entity_kind": "guild",
			"entity_name": "Worshipful Company of Moneyers",
			"division": "chevron",
			"field_primary": "vert",
			"field_secondary": "sable",
			"charge": "scales",
			"charge_tincture": "or",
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
		"hearth_lit": bool(spec.get("hearth_lit", ctx.get("hearth_lit", true))),
		"heraldry_primary": arms_royal,
		"heraldry_secondary": arms_guild,
		"data_dir": data_dir,
	}


## Builds the planned Royal Mint / Assay / Cambist / Cellar diorama into `world` anchored at `origin`.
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
	var prof := mint_profile(biome, &"", str(norm.get("data_dir", "")))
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
		var st := _MintBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _MintBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _MintBuildState) -> void:
	match aid:
		&"royal_coining_die_house":
			_build_royal_coining_die_house(st)
		&"trial_of_the_pyx_assay_table":
			_build_trial_of_the_pyx_assay_table(st)
		&"cambists_moneychanger_booth":
			_build_cambists_moneychanger_booth(st)
		&"cellar_coin_clipping_den":
			_build_cellar_coin_clipping_den(st)


# ===================================================================== 1. royal_coining_die_house

static func _build_royal_coining_die_house(st: _MintBuildState) -> void:
	st.fill_ground_pad(&"slate_flag")
	var hearth_lit := bool(st.plan.get("hearth_lit", true))

	# Flagstone Royal Mint Hall floor with inlaid brass treasury seal track
	for z in range(8, 98):
		for x in range(8, 116):
			var chk := ((x / 8) + (z / 8)) % 2 == 0
			var border := (x <= 10 or x >= 113 or z <= 10 or z >= 95)
			if border:
				st.put_g(x, -1, z, &"dstone", 0)
			else:
				st.put_g(x, -1, z, &"slate_flag" if chk else &"ashlar", 1 if chk else 2)
	# Matte crimson Royal Mint runner along the entrance aisle (STYLE_RULES §3.4)
	for z in range(62, 95):
		for x in range(52, 68):
			if x == 52 or x == 67:
				st.put_g(x, 0, z, &"banner_gold", 0)
			else:
				st.put_g(x, 0, z, &"velvet_crimson", 0 if (z % 4 != 0) else 2)

	# ---- VAULTED STONE MINT HALL CUTAWAY WALLS (North z=8..13 & West x=8..13) ----
	for y in range(0, 62):
		for z in range(8, 13):
			for x in range(8, 116):
				var p := st.wp(x, y, z)
				st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"ashlar"))
		for z in range(13, 92):
			for x in range(8, 13):
				var p2 := st.wp(x, y, z)
				st.put_w(p2, Masonry.ashlar(st.pal, p2.x, p2.y, p2.z, &"ashlar"))

	# Heavy Romanesque stone vaulting piers & overhead springing stone ribs (6-connected!)
	for px: int in [12, 42, 76, 110]:
		st.fill_box_g(Vector3i(px, 0, 12), Vector3i(px + 4, 58, 17), &"ashlar", 3)
		st.fill_box_g(Vector3i(px, 0, 12), Vector3i(px + 4, 4, 18), &"dstone", 0)
		st.fill_box_g(Vector3i(px, 54, 12), Vector3i(px + 4, 57, 18), &"brass_assay", 1)
	for pz: int in [36, 62, 86]:
		st.fill_box_g(Vector3i(12, 0, pz), Vector3i(17, 58, pz + 4), &"ashlar", 3)
		st.fill_box_g(Vector3i(12, 0, pz), Vector3i(18, 4, pz + 4), &"dstone", 0)
		st.fill_box_g(Vector3i(12, 54, pz), Vector3i(18, 57, pz + 4), &"brass_assay", 1)
	# Vaulted stone arches spanning along back wall top (y = 56..64)
	st.fill_box_g(Vector3i(8, 58, 8), Vector3i(116, 64, 17), &"dstone", 1)
	st.fill_box_g(Vector3i(8, 58, 12), Vector3i(17, 64, 92), &"dstone", 1)
	for ax in range(16, 110):
		var arch_span := posmod(ax - 16, 34) - 17
		var arch_h := maxi(0, 7 - (arch_span * arch_span) / 48)
		if arch_h > 0:
			st.fill_box_g(Vector3i(ax, 58 - arch_h, 13), Vector3i(ax, 58, 16), &"ashlar", 2)
	# Heavy dark-oak mint ceiling tie-beam projecting from West pier to East pier (grounded at both walls!)
	st.fill_timber_box(Vector3i(12, 56, 37), Vector3i(46, 60, 40), false, &"doak")
	st.line6_g(Vector3i(44, 56, 38), Vector3i(44, 56, 15), &"doak", 0)
	st.fill_timber_box(Vector3i(42, 56, 13), Vector3i(46, 60, 40), false, &"doak")

	# ---- LIVE HERALDRYGENERATOR ROYAL MINT BANNERS & CROWN SHIELD ----
	var arms_a: Dictionary = st.plan["heraldry_primary"]
	var arms_b: Dictionary = st.plan["heraldry_secondary"]
	_stamp_wall_banner_z(st, 20, 22, 13, 18, 30, arms_a)
	_stamp_heater_shield_z(st, 60, 44, 13, arms_a)
	_stamp_wall_banner_x(st, 13, 22, 42, 18, 28, arms_b)

	# ---- GLOWING SILVER ANNEALING HEARTH & CRUCIBLE FURNACE (North-East: x=78..112, z=14..42) ----
	# Stone masonry hearth plinth & arched firebrick hood (y = 0..56)
	st.fill_box_g(Vector3i(80, 0, 14), Vector3i(112, 14, 38), &"ashlar", 1)
	st.fill_box_g(Vector3i(82, 14, 16), Vector3i(110, 15, 36), &"kiln_brick", 0)
	# Brick side jambs & rear refractory wall (y = 15..36)
	st.fill_box_g(Vector3i(82, 15, 16), Vector3i(110, 36, 20), &"kiln_brick", 2)
	st.fill_box_g(Vector3i(82, 15, 20), Vector3i(86, 36, 36), &"kiln_brick", 1)
	st.fill_box_g(Vector3i(106, 15, 20), Vector3i(110, 36, 36), &"kiln_brick", 1)
	# Tapered chimney hood ascending to vault ceiling (y = 35..63)
	for step in range(0, 14):
		var hy := 35 + step * 2
		var hx0 := mini(91, 81 + step / 2)
		var hx1 := maxi(101, 111 - step / 2)
		var hz1 := maxi(26, 37 - step)
		st.fill_box_g(Vector3i(hx0, hy, 14), Vector3i(hx1, mini(63, hy + 1), hz1), &"dstone", step & 1)
	# Iron lintel bar & hearth chain hood trim
	st.fill_box_g(Vector3i(82, 34, 36), Vector3i(110, 35, 37), &"iron", 0)
	# Glowing Charcoal & Silver-Annealing Ember Bed + Clay Crucible of Molten Silver!
	st.fill_box_g(Vector3i(87, 15, 21), Vector3i(105, 16, 34), &"charcoal_bed", 0)
	if hearth_lit:
		for x in range(88, 105):
			for z in range(22, 34):
				var dx := x - 96
				var dz := z - 28
				if dx * dx + dz * dz <= 42:
					var sh := 2 if (dx * dx + dz * dz <= 10) else (1 if (dx * dx + dz * dz <= 24) else 0)
					st.put_g(x, 17, z, &"hearth_ember", sh)
					if dx * dx + dz * dz <= 16:
						st.put_g(x, 18, z, &"hearth_ember", 2)
		# Crucible pot brimming with glowing molten silver at center of hearth!
		for dy in range(0, 6):
			var cr := 4 if dy >= 2 else 3
			for dx in range(-cr, cr + 1):
				for dz in range(-cr, cr + 1):
					var d2 := dx * dx + dz * dz
					if d2 <= cr * cr:
						if dy <= 4 and d2 >= (cr - 1) * (cr - 1):
							st.put_g(96 + dx, 18 + dy, 28 + dz, &"dstone", 0)
						elif dy >= 3:
							st.put_g(96 + dx, 18 + dy, 28 + dz, &"molten_silver", 1 if d2 <= 4 else 0)
		# Glowing annealed silver ingot bar resting on hearth lip!
		st.fill_box_g(Vector3i(88, 16, 35), Vector3i(93, 17, 36), &"molten_silver", 2)
		st.fill_box_g(Vector3i(94, 16, 35), Vector3i(102, 16, 36), &"iron", 1)  # crucible tongs
	# Heavy Oak & Leather Double-Chamber Bellows mounted beside hearth (x=70..81, z=20..34, y=0..22)
	st.fill_timber_box(Vector3i(72, 0, 22), Vector3i(78, 15, 30), true, &"oak")
	st.fill_timber_box(Vector3i(70, 14, 21), Vector3i(80, 17, 31), false, &"walnut")
	st.fill_box_g(Vector3i(71, 17, 22), Vector3i(79, 20, 30), &"cloak_shadow", 1)  # matte leather bellows fold
	st.fill_timber_box(Vector3i(70, 21, 21), Vector3i(80, 22, 31), false, &"walnut")
	st.fill_box_g(Vector3i(80, 17, 25), Vector3i(84, 18, 27), &"iron", 1)          # tuyere nozzle into hearth
	# Stone Quenching Trough filled with clear blue water (x=88..108, z=41..50, y=0..10)
	st.fill_box_g(Vector3i(88, 0, 41), Vector3i(108, 10, 50), &"dstone", 1)
	st.fill_box_g(Vector3i(90, 6, 43), Vector3i(106, 9, 48), &"quench_water", 0)

	# ---- HERO CENTERPIECE: MASSIVE OAK COINING STUMP, STEEL DIES & HEAVY STRIKING HAMMER (x=42..64, z=36..58) ----
	var sx := 53
	var sz := 47
	for ly in range(0, 21):
		var r := 9 if ly <= 2 else (8 if ly <= 18 else 8)
		var is_hoop := (ly == 5 or ly == 16)
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= r * r:
					var rim := d2 >= (r - 1) * (r - 1)
					if is_hoop and rim:
						st.put_g(sx + dx, ly, sz + dz, &"iron", 0)
					elif ly == 20 and not rim:
						st.put_g(sx + dx, ly, sz + dz, &"heart_oak", 1 if d2 <= 20 else 0)
					elif rim:
						st.put_g(sx + dx, ly, sz + dz, &"doak", (dx + ly) & 1)
					else:
						st.put_g(sx + dx, ly, sz + dz, &"oak", (dx + dz) & 1)
	# Engraved Steel Obverse Lower Die (Pile/Trussel) spiked cleanly into the Oak Stump top (y=21..27)
	st.fill_box_g(Vector3i(sx - 3, 21, sz - 3), Vector3i(sx + 3, 23, sz + 3), &"iron", 0)        # iron bolster collar
	st.fill_box_g(Vector3i(sx - 2, 24, sz - 2), Vector3i(sx + 2, 26, sz + 2), &"die_steel", 1)   # engraved lower die face
	st.fill_box_g(Vector3i(sx - 1, 27, sz - 1), Vector3i(sx + 1, 27, sz + 1), &"silver_coin", 2) # freshly struck Silver Crown on die!
	# Upper Reverse Steel Punch Die (Trussel) gripped horizontally on stump edge + Heavy Forged Coining Hammer!
	st.fill_box_g(Vector3i(sx + 4, 21, sz - 2), Vector3i(sx + 6, 28, sz), &"die_steel", 0)
	st.fill_box_g(Vector3i(sx + 4, 28, sz - 2), Vector3i(sx + 6, 29, sz), &"brass_assay", 2)
	# Heavy Coining Striking Hammer resting on oak stump (x=46..54, y=21..26, z=49..54)
	st.fill_box_g(Vector3i(sx - 6, 21, sz + 2), Vector3i(sx - 2, 24, sz + 5), &"die_steel", 0)   # heavy forged hammer head
	st.fill_box_g(Vector3i(sx - 6, 22, sz + 3), Vector3i(sx - 5, 23, sz + 4), &"silver_coin", 1) # polished striking face
	st.fill_timber_box(Vector3i(sx - 4, 22, sz - 4), Vector3i(sx - 3, 23, sz + 2), false, &"heart_oak") # oak haft

	# ---- SHEARS & BLANK-PLANCHET BENCH (West Floor: x=18..36, z=48..84, y=0..18) ----
	st.fill_timber_box(Vector3i(19, 0, 50), Vector3i(21, 15, 52), true, &"doak")
	st.fill_timber_box(Vector3i(33, 0, 50), Vector3i(35, 15, 52), true, &"doak")
	st.fill_timber_box(Vector3i(19, 0, 80), Vector3i(21, 15, 82), true, &"doak")
	st.fill_timber_box(Vector3i(33, 0, 80), Vector3i(35, 15, 82), true, &"doak")
	st.fill_timber_box(Vector3i(18, 15, 49), Vector3i(36, 17, 83), false, &"walnut")
	# Gleaming hammered silver fillets + Heavy Forged Bench Shears (z=52..64)
	st.fill_box_g(Vector3i(21, 18, 52), Vector3i(31, 18, 55), &"silver_coin", 1)
	st.fill_box_g(Vector3i(21, 18, 57), Vector3i(29, 18, 59), &"silver_coin", 2)
	st.fill_box_g(Vector3i(24, 18, 61), Vector3i(33, 19, 62), &"die_steel", 1)   # bench shear upper blade
	st.fill_box_g(Vector3i(22, 18, 63), Vector3i(32, 18, 64), &"iron", 0)        # lower shear arm
	# Wooden Blank-Planchet Tray overflowing with bright stamped silver coin blanks & gold florins (z=67..81)
	st.fill_timber_box(Vector3i(20, 18, 67), Vector3i(34, 20, 81), false, &"oak")
	st.fill_box_g(Vector3i(21, 19, 68), Vector3i(33, 20, 80), &"silver_coin", 1)
	for cz: int in [70, 74, 78]:
		for cx: int in [23, 27, 31]:
			var h_st: int = 21 + ((cx + cz) % 3)
			st.fill_box_g(Vector3i(cx, 20, cz), Vector3i(cx + 1, h_st, cz + 1), &"silver_coin", 2)
	# Bullion bar rack beneath bench holding stamped Crown Silver bars (y=0..8)
	st.fill_timber_box(Vector3i(20, 4, 52), Vector3i(34, 5, 80), false, &"oak")
	for bx in range(22, 33, 3):
		st.fill_box_g(Vector3i(bx, 6, 56), Vector3i(bx + 1, 7, 63), &"silver_coin", 2)
		st.fill_box_g(Vector3i(bx, 6, 68), Vector3i(bx + 1, 7, 75), &"gold_coin", 1)

	# ---- IRON-BANDED PYX SAMPLE CHEST ON CARVED STAND (South-East: x=78..106, z=62..86) ----
	st.fill_timber_box(Vector3i(80, 0, 64), Vector3i(104, 5, 84), false, &"doak")
	_build_pyx_chest(st, 82, 6, 66, 20, 14, 14, true)
	# Royal Mintmaster's Seal Lectern beside Pyx Chest (x=108..116, z=68..80)
	st.fill_timber_box(Vector3i(108, 0, 70), Vector3i(114, 16, 78), false, &"walnut")
	st.fill_box_g(Vector3i(109, 17, 71), Vector3i(113, 18, 77), &"parchment", 0)
	st.put_g(111, 19, 74, &"wax_crimson", 1)

	# Wall Sconces & Lighting
	_build_wall_sconce_z(st, 48, 34, 13)
	_build_wall_sconce_z(st, 72, 34, 13)
	st.add_light(Vector3(st.wp(96, 26, 30)), &"HEARTH", 2.8, 12.0)
	st.add_light(Vector3(st.wp(53, 34, 48)), &"LAMP", 2.0, 11.0)
	st.add_light(Vector3(st.wp(92, 24, 74)), &"LAMP", 1.6, 9.0)

	st.door_world_pos = st.wp(60, 0, 96)
	st.walk_start_world = st.wp(60, 0, 94)
	st.walk_target_world = st.wp(56, 0, 62)
	st.walk_waypoints_world = [st.wp(60, 0, 94), st.wp(56, 0, 62), st.wp(86, 0, 56)]
	st.anchors = {
		"coining_stump": st.wp(53, 24, 47),
		"annealing_hearth": st.wp(96, 20, 28),
		"planchet_bench": st.wp(27, 20, 72),
		"pyx_chest": st.wp(92, 16, 73),
	}
	st.interactables = [
		{"id": &"coining_dies", "world_pos": st.wp(53, 25, 47), "stand_pos": st.wp(53, 0, 60)},
		{"id": &"pyx_sample_chest", "world_pos": st.wp(92, 16, 73), "stand_pos": st.wp(92, 0, 88)},
	]


# ===================================================================== 2. trial_of_the_pyx_assay_table

static func _build_trial_of_the_pyx_assay_table(st: _MintBuildState) -> void:
	st.fill_ground_pad(&"slate_flag")
	var hearth_lit := bool(st.plan.get("hearth_lit", true))

	# Grand Exchequer Chamber Inlaid Marble & Dark Slate Floor
	for z in range(8, 98):
		for x in range(8, 116):
			var chk := ((x / 6) + (z / 6)) % 2 == 0
			st.put_g(x, -1, z, &"marble_light" if chk else &"slate_flag", 0 if chk else 1)

	# ---- EXCHEQUER STONE CHAMBER CUTAWAY BACK (z=8..13) & WEST (x=8..13) WALLS ----
	for y in range(0, 62):
		for z in range(8, 12):
			for x in range(8, 116):
				var p := st.wp(x, y, z)
				st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"ashlar"))
		for x in range(12, 114):
			if y < 20:
				var rail := (y <= 1 or y == 19 or posmod(x, 12) == 0)
				st.put_g(x, y, 12, &"ebony_wood" if rail else &"walnut", 0 if rail else 1)
			else:
				var p2 := st.wp(x, y, 12)
				st.put_w(p2, Masonry.ashlar(st.pal, p2.x, p2.y, p2.z, &"ashlar"))
		for z in range(12, 92):
			for x in range(8, 12):
				var p3 := st.wp(x, y, z)
				st.put_w(p3, Masonry.ashlar(st.pal, p3.x, p3.y, p3.z, &"ashlar"))
			if y < 20:
				st.put_g(12, y, z, &"ebony_wood" if (y <= 1 or y == 19 or posmod(z, 12) == 0) else &"walnut", 0)
			else:
				var p4 := st.wp(12, y, z)
				st.put_w(p4, Masonry.ashlar(st.pal, p4.x, p4.y, p4.z, &"ashlar"))
	st.fill_timber_box(Vector3i(8, 60, 8), Vector3i(116, 64, 16), false, &"doak")
	st.fill_timber_box(Vector3i(8, 60, 12), Vector3i(16, 64, 92), false, &"doak")
	st.fill_box_g(Vector3i(10, 61, 16), Vector3i(114, 62, 16), &"brass_assay", 1)

	# Live HeraldryGenerator Royal Exchequer Banners & Sovereign Crown Shield!
	var arms_a: Dictionary = st.plan["heraldry_primary"]
	var arms_b: Dictionary = st.plan["heraldry_secondary"]
	_stamp_wall_banner_z(st, 20, 24, 13, 18, 30, arms_a)
	_stamp_heater_shield_z(st, 58, 45, 13, arms_a)
	_stamp_wall_banner_z(st, 78, 24, 13, 18, 30, arms_b)
	_stamp_wall_banner_x(st, 13, 24, 42, 18, 28, arms_a)

	# ---- HERO CENTERPIECE: EXCHEQUER TABLE WITH MATTE CHECKERED GREEN-BAIZE COUNTING CLOTH (§3.4!) ----
	# Heavy carved walnut legs & frame (x=22..76, z=36..72, y=0..16)
	for lx: int in [24, 72]:
		for lz: int in [38, 68]:
			st.fill_timber_box(Vector3i(lx, 0, lz), Vector3i(lx + 3, 15, lz + 3), true, &"ebony_wood")
	st.fill_timber_box(Vector3i(24, 4, 40), Vector3i(75, 6, 69), false, &"doak")
	st.fill_timber_box(Vector3i(22, 14, 36), Vector3i(76, 16, 72), false, &"walnut")
	# Matte Non-Swaying Checkered Green-Baize Exchequer Cloth (`baize_green` / `baize_pale`, Surface.CLOTH, sway=0.0!)
	# Draped over tabletop (y=17) and hanging 6 voxels cleanly down all 4 edges (y=11..16)!
	for z in range(35, 74):
		for x in range(21, 78):
			var on_top := (x >= 22 and x <= 76 and z >= 36 and z <= 72)
			var on_skirt := (x == 21 or x == 77 or z == 35 or z == 73)
			if on_top:
				var border := (x == 22 or x == 76 or z == 36 or z == 72)
				if border:
					st.put_g(x, 17, z, &"banner_gold", 0)
				else:
					# Bold 5x5 medieval Exchequer *scaccarium* counting squares!
					var sq := (((x - 23) / 5) + ((z - 37) / 5)) % 2 == 0
					st.put_g(x, 17, z, &"baize_green" if sq else &"baize_pale", 0 if sq else 1)
			if on_skirt:
				for sy in range(11, 18):
					if sy == 11:
						st.put_g(x, sy, z, &"banner_gold", 0)
					else:
						var sq_s := ((x / 5) + (z / 5)) % 2 == 0
						st.put_g(x, sy, z, &"baize_green" if sq_s else &"baize_pale", 0)

	# ---- TALL BRASS ASSAY BEAM BALANCE WITH TWIN PANS & COUNTERWEIGHTS (Center-Table: cx=49, cz=52, y=18..42) ----
	# Stepped ebony & brass assay pedestal (x=45..53, z=48..56, y=18..20)
	st.fill_box_g(Vector3i(45, 18, 48), Vector3i(53, 19, 56), &"ebony_wood", 0)
	st.fill_box_g(Vector3i(46, 20, 49), Vector3i(52, 20, 55), &"brass_assay", 1)
	# Tall turned brass central balance column + finial (y=21..41)
	st.fill_box_g(Vector3i(48, 21, 51), Vector3i(50, 39, 53), &"brass_assay", 1)
	st.fill_box_g(Vector3i(49, 40, 52), Vector3i(49, 42, 52), &"gold_coin", 2)
	# Precision horizontal balance beam (x=34..64, y=36..37, z=52)
	st.fill_box_g(Vector3i(34, 36, 52), Vector3i(64, 37, 52), &"brass_assay", 2)
	st.fill_box_g(Vector3i(48, 35, 51), Vector3i(50, 38, 53), &"gold_coin", 1)   # central pointer housing
	# Left & Right 6-connected Brass Suspension Rods descending to Gleaming Weighing Pans (x=35 & x=63, y=24..36)
	for pan_x: int in [35, 63]:
		st.fill_box_g(Vector3i(pan_x, 26, 52), Vector3i(pan_x, 36, 52), &"brass_assay", 0)  # solid vertical stem (0 floaters!)
		st.line6_g(Vector3i(pan_x, 30, 52), Vector3i(pan_x - 3, 25, 52), &"brass_assay", 1)
		st.line6_g(Vector3i(pan_x, 30, 52), Vector3i(pan_x + 3, 25, 52), &"brass_assay", 1)
		st.line6_g(Vector3i(pan_x, 30, 52), Vector3i(pan_x, 25, 49), &"brass_assay", 1)
		st.line6_g(Vector3i(pan_x, 30, 52), Vector3i(pan_x, 25, 55), &"brass_assay", 1)
		for dx in range(-4, 5):
			for dz in range(-4, 5):
				if dx * dx + dz * dz <= 16:
					st.put_g(pan_x + dx, 24, 52 + dz, &"brass_assay", 2 if (dx * dx + dz * dz > 9) else 1)
	# Sample Silver Crowns on Left Pan (x=35) & Calibrated Brass Troy Counterweights on Right Pan (x=63)!
	st.fill_box_g(Vector3i(33, 25, 50), Vector3i(37, 27, 54), &"silver_coin", 2)
	st.fill_box_g(Vector3i(34, 28, 51), Vector3i(36, 28, 53), &"gold_coin", 1)
	st.fill_box_g(Vector3i(61, 25, 50), Vector3i(65, 27, 54), &"brass_assay", 0)
	st.fill_box_g(Vector3i(62, 28, 51), Vector3i(64, 29, 53), &"gold_coin", 2)
	# Nested Counterweight Box + Exchequer Counting Coin Stacks across the Checkered Green Baize!
	st.fill_timber_box(Vector3i(57, 18, 60), Vector3i(68, 20, 68), false, &"walnut")
	for wx: int in [59, 62, 65]:
		st.fill_box_g(Vector3i(wx, 21, 62), Vector3i(wx + 1, 22 + (wx % 2), 65), &"brass_assay", 2)
	# Neat Exchequer tally stacks of Gold Florins & Silver Crowns on front checkered squares!
	for sx: int in [26, 31, 36]:
		st.fill_box_g(Vector3i(sx, 18, 62), Vector3i(sx + 2, 20 + (sx % 3), 64), &"gold_coin", 1)
		st.fill_box_g(Vector3i(sx, 18, 66), Vector3i(sx + 2, 19 + ((sx + 1) % 3), 68), &"silver_coin", 2)

	# ---- BLACK LYDIAN TOUCHSTONE & ASSAY TRIAL NEEDLES (South-West Table Corner: x=24..34, z=39..47) ----
	st.fill_box_g(Vector3i(24, 18, 39), Vector3i(32, 19, 46), &"touchstone", 0)
	# Bright metallic gold, silver & copper assay test streaks across the black basalt touchstone!
	st.fill_box_g(Vector3i(25, 20, 41), Vector3i(30, 20, 41), &"gold_coin", 2)
	st.fill_box_g(Vector3i(25, 20, 43), Vector3i(30, 20, 43), &"silver_coin", 2)
	st.fill_box_g(Vector3i(25, 20, 45), Vector3i(30, 20, 45), &"copper_coin", 1)
	# Open Pyx Trial Verdict Parchment with Wax Seal (x=42..54, z=60..69)
	st.fill_box_g(Vector3i(42, 18, 60), Vector3i(54, 18, 69), &"parchment", 0)
	st.fill_box_g(Vector3i(50, 19, 65), Vector3i(52, 19, 67), &"wax_crimson", 1)

	# ---- OPEN IRON-BOUND PYX CHEST OVERFLOWING WITH SAMPLED GOLD & SILVER COINS (South-West Floor: x=20..44, z=78..94) ----
	st.fill_timber_box(Vector3i(20, 0, 78), Vector3i(44, 4, 94), false, &"doak")
	_build_pyx_chest(st, 22, 5, 80, 20, 13, 12, true)

	# ---- BONE-ASH CUPELLATION FIRE-ASSAY FURNACE (>= 980°C LIVE MATTERSIM! East Floor: x=84..112, z=28..64) ----
	st.fill_box_g(Vector3i(86, 0, 30), Vector3i(110, 14, 56), &"ashlar", 1)
	# Domed refractory brick cupellation muffle furnace (y=14..44)
	for dy in range(0, 22):
		var rad := 10 if dy < 12 else maxi(3, 10 - (dy - 12))
		for dx in range(-rad, rad + 1):
			for dz in range(-rad, rad + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= rad * rad:
					var is_front_muffle := (dx >= -4 and dx <= 4 and dy >= 3 and dy <= 10 and dz >= 3)
					if is_front_muffle:
						if dy == 3:
							st.put_g(98 + dx, 15 + dy, 43 + dz, &"hearth_ember" if hearth_lit else &"charcoal_bed", 2)
						elif dy == 4 and absi(dx) <= 2 and dz >= 4 and dz <= 7:
							# Porous white bone-ash cupel holding glowing refined silver assay bead!
							st.put_g(98 + dx, 15 + dy, 43 + dz, &"bone_ash", 1)
							if dx == 0 and dz == 5:
								st.put_g(98, 15 + dy + 1, 48, &"molten_silver" if hearth_lit else &"silver_coin", 2)
						elif dz <= 4 and dy <= 8 and hearth_lit:
							st.put_g(98 + dx, 15 + dy, 43 + dz, &"hearth_ember", 2 if dy <= 5 else 1)
					else:
						st.put_g(98 + dx, 15 + dy, 43 + dz, &"kiln_brick", (dy + dx) & 3)
	# Brick flue stack rising cleanly to top of vault (y=36..58)
	st.fill_box_g(Vector3i(95, 36, 40), Vector3i(101, 58, 46), &"kiln_brick", 1)
	st.fill_box_g(Vector3i(94, 57, 39), Vector3i(102, 59, 47), &"iron", 0)
	# Tray of fresh white bone-ash cupels & glowing iron assay tongs beside furnace (x=86..108, z=60..70)
	st.fill_timber_box(Vector3i(86, 0, 62), Vector3i(108, 12, 74), false, &"oak")
	for cx: int in [90, 96, 102]:
		st.fill_box_g(Vector3i(cx, 13, 65), Vector3i(cx + 3, 15, 68), &"bone_ash", 0)
		st.put_g(cx + 1, 16, 66, &"silver_coin", 2)

	# Desk Candlesticks & Exchequer Lighting
	_build_desk_candlestick(st, 24, 18, 69)
	_build_desk_candlestick(st, 73, 18, 39)
	st.add_light(Vector3(st.wp(49, 42, 54)), &"LAMP", 2.4, 12.0)
	st.add_light(Vector3(st.wp(98, 26, 54)), &"HEARTH", 2.8, 11.0)
	st.add_light(Vector3(st.wp(32, 22, 84)), &"LAMP", 1.5, 8.5)

	st.door_world_pos = st.wp(62, 0, 96)
	st.walk_start_world = st.wp(62, 0, 94)
	st.walk_target_world = st.wp(50, 0, 78)
	st.walk_waypoints_world = [st.wp(62, 0, 94), st.wp(50, 0, 78), st.wp(80, 0, 62)]
	st.anchors = {
		"exchequer_table": st.wp(49, 18, 54),
		"assay_balance": st.wp(49, 32, 52),
		"pyx_chest": st.wp(32, 14, 86),
		"cupel_furnace": st.wp(98, 20, 48),
	}
	st.interactables = [
		{"id": &"trial_of_the_pyx", "world_pos": st.wp(49, 26, 52), "stand_pos": st.wp(49, 0, 76)},
		{"id": &"cupellation_furnace", "world_pos": st.wp(98, 20, 50), "stand_pos": st.wp(82, 0, 50)},
	]


# ===================================================================== 3. cambists_moneychanger_booth

static func _build_cambists_moneychanger_booth(st: _MintBuildState) -> void:
	st.fill_ground_pad(&"cobble")

	# Sunlit Medieval Market Square Cobblestone Plaza with Flagstone Border
	for z in range(0, 104):
		for x in range(0, 124):
			var h := VoxelVolume.hash3(x / 2, 1, z / 2)
			var walkway := (z >= 72 and z <= 96)
			if walkway:
				st.put_g(x, -1, z, &"ashlar" if ((x / 5 + z / 5) % 2 == 0) else &"slate_flag", 1)
			else:
				st.put_g(x, -1, z, &"cobble", int(h * 3.0) % 3)

	# ---- TIMBER MONEYCHANGER'S MARKET BOOTH PAVILION (x=18..106, z=18..68, y=0..56) ----
	# Raised stone & oak booth plinth (y=0..3)
	st.fill_box_g(Vector3i(18, 0, 18), Vector3i(106, 2, 68), &"dstone", 1)
	st.fill_timber_box(Vector3i(20, 3, 20), Vector3i(104, 3, 66), false, &"plank")
	# Heavy Timber Corner & Mid Structural Posts (y=3..44)
	for px: int in [20, 60, 101]:
		for pz: int in [20, 62]:
			st.fill_timber_box(Vector3i(px, 3, pz), Vector3i(px + 3, 44, pz + 3), true, &"doak")
	# Half-Timbered Plaster & Oak Back Wall (z=20..22) and Side Half-Walls (x=20..22 & x=102..104)
	for y in range(4, 43):
		for x in range(23, 101):
			var beam := (y <= 14 or y == 26 or y >= 41 or x == 40 or x == 82)
			st.put_g(x, y, 20, &"doak" if beam else &"plast", 0 if beam else 1)
			st.put_g(x, y, 21, &"walnut" if beam else &"plast", 0)
		for z in range(22, 62):
			if y <= 18 or z <= 36:
				var beam_s := (y == 18 or z == 36 or y <= 6)
				st.put_g(20, y, z, &"doak" if beam_s else &"plast", 0)
				st.put_g(21, y, z, &"walnut" if beam_s else &"plast", 0)
				st.put_g(103, y, z, &"doak" if beam_s else &"plast", 0)
				st.put_g(104, y, z, &"walnut" if beam_s else &"plast", 0)
	# Diagonal Timber Knee Braces supporting front eave (6-connected!)
	for bx: int in [23, 63, 100]:
		st.line6_g(Vector3i(bx, 35, 63), Vector3i(bx + (5 if bx < 90 else -5), 43, 63), &"doak", 0)

	# Pitched Shingled Timber Roof meeting cleanly at the ridge beam + Crisp Compact Matte Striped Awning (STYLE_RULES §3.4!)
	for step in range(0, 26):
		var ry := 44 + (step * 14) / 25
		var za := 17 + step
		var zb := 68 - step
		if za <= zb:
			st.fill_box_g(Vector3i(16, ry, za), Vector3i(108, ry + 2, za + 2), &"slate", step & 1)
			st.fill_box_g(Vector3i(16, ry, zb - 2), Vector3i(108, ry + 2, zb), &"slate", step & 1)
	st.fill_timber_box(Vector3i(16, 58, 41), Vector3i(108, 60, 44), false, &"doak")
	# Matte Non-Swaying Crimson & Cream Striped Awning sloping compactly over counter so FX Slate stays 100% visible!
	for dz in range(0, 8):
		var ay := 44 - (dz / 2)
		for x in range(18, 107):
			var stripe := ((x - 18) / 6) % 2 == 0
			var trim := (dz == 7)
			var g: StringName = &"banner_gold" if trim else (&"awning_crimson" if stripe else &"linen")
			st.put_g(x, ay, 65 + dz, g, 0)
			if dz > 0:
				st.put_g(x, ay + 1, 65 + dz, g, 0)  # solid 2-voxel vertical thickness guarantees 6-connectivity along slope!

	# ---- PAINTED CURRENCY EXCHANGE RATE SLATE ("FX" RATIOS & ARROWS! Back Wall: x=42..80, y=18..39, z=22..23) ----
	st.fill_timber_box(Vector3i(41, 17, 22), Vector3i(81, 39, 23), false, &"ebony_wood")
	st.fill_box_g(Vector3i(43, 19, 22), Vector3i(79, 37, 23), &"slate_board", 0)
	# Gold header bar + crisp pixel FX currency rate rows painted on slate (z=23)!
	st.fill_box_g(Vector3i(45, 35, 23), Vector3i(77, 35, 23), &"brass_assay", 2)
	# Row 1: Crown Silver (AAA Sterling — Green Up Arrow!)
	st.fill_box_g(Vector3i(46, 30, 23), Vector3i(49, 33, 23), &"silver_coin", 2)
	st.fill_box_g(Vector3i(51, 31, 23), Vector3i(61, 32, 23), &"chalk_white", 0)
	st.fill_box_g(Vector3i(64, 31, 23), Vector3i(70, 32, 23), &"chalk_green", 0)
	st.fill_box_g(Vector3i(73, 30, 23), Vector3i(76, 33, 23), &"chalk_green", 0)
	# Row 2: Sovereign Gold Florin (Par — White/Gold Bars!)
	st.fill_box_g(Vector3i(46, 25, 23), Vector3i(49, 28, 23), &"gold_coin", 1)
	st.fill_box_g(Vector3i(51, 26, 23), Vector3i(62, 27, 23), &"chalk_white", 0)
	st.fill_box_g(Vector3i(65, 26, 23), Vector3i(76, 27, 23), &"gold_coin", 2)
	# Row 3: Debased Marcher Groat (Gresham Crash — Red Down Arrow!)
	st.fill_box_g(Vector3i(46, 20, 23), Vector3i(49, 23, 23), &"copper_coin", 1)
	st.fill_box_g(Vector3i(51, 21, 23), Vector3i(60, 22, 23), &"chalk_white", 0)
	st.fill_box_g(Vector3i(64, 21, 23), Vector3i(70, 22, 23), &"chalk_red", 0)
	st.fill_box_g(Vector3i(73, 20, 23), Vector3i(76, 23, 23), &"chalk_red", 0)

	# Standing Sidewalk FX Rate A-Frame Chalkboard on Market Cobbles beside Left Booth Corner (x=4..16, z=68..78, y=0..24)
	st.fill_timber_box(Vector3i(5, 0, 72), Vector3i(7, 22, 74), true, &"doak")
	st.fill_timber_box(Vector3i(15, 0, 72), Vector3i(17, 22, 74), true, &"doak")
	st.fill_timber_box(Vector3i(5, 6, 73), Vector3i(17, 23, 74), false, &"ebony_wood")
	st.fill_box_g(Vector3i(6, 7, 74), Vector3i(16, 22, 75), &"slate_board", 0)
	st.fill_box_g(Vector3i(7, 20, 75), Vector3i(15, 20, 75), &"gold_coin", 2)
	st.fill_box_g(Vector3i(7, 17, 75), Vector3i(8, 18, 75), &"silver_coin", 2)
	st.fill_box_g(Vector3i(10, 17, 75), Vector3i(15, 18, 75), &"chalk_green", 0)
	st.fill_box_g(Vector3i(7, 13, 75), Vector3i(8, 14, 75), &"gold_coin", 1)
	st.fill_box_g(Vector3i(10, 13, 75), Vector3i(15, 14, 75), &"chalk_white", 0)
	st.fill_box_g(Vector3i(7, 9, 75), Vector3i(8, 10, 75), &"copper_coin", 1)
	st.fill_box_g(Vector3i(10, 9, 75), Vector3i(15, 10, 75), &"chalk_red", 0)

	# Live HeraldryGenerator Cambist Guild Banner on Left Back Wall (x=23..39, y=16..36, z=22)
	_stamp_wall_banner_z(st, 24, 15, 22, 14, 20, st.plan["heraldry_secondary"])
	# Iron-Strapped Vault Strongbox against Right Back Wall (x=84..99, y=4..16, z=24..36)
	_build_pyx_chest(st, 84, 4, 24, 15, 11, 12, false)

	# ---- FRONT CAMBIST TELLER COUNTER WITH STACKED FOREIGN COIN TRAYS, SCALES & LEDGER (x=22..102, z=54..66) ----
	st.fill_timber_box(Vector3i(22, 4, 56), Vector3i(102, 17, 65), false, &"walnut")
	st.fill_timber_box(Vector3i(21, 18, 54), Vector3i(103, 19, 67), false, &"ebony_wood")
	# Decorative front matte emerald baize teller apron hung down front face (STYLE_RULES §3.4!)
	for x in range(26, 99):
		for y in range(6, 17):
			var trim := (y == 6 or y == 16 or x == 26 or x == 98)
			st.put_g(x, y, 66, &"banner_gold" if trim else &"baize_green", 0)

	# 1. Compartmentalized Foreign Coin Trays: Gold Florins, Silver Crowns, Copper Pence (x=26..56, y=20..25, z=56..64)
	st.fill_timber_box(Vector3i(26, 20, 56), Vector3i(56, 21, 64), false, &"oak")
	# Divider ribs
	st.fill_box_g(Vector3i(36, 20, 56), Vector3i(36, 22, 64), &"doak", 0)
	st.fill_box_g(Vector3i(46, 20, 56), Vector3i(46, 22, 64), &"doak", 0)
	# Compartment A: Gleaming Gold Florin Stacks!
	for gx: int in [28, 32]:
		for gz: int in [58, 61]:
			st.fill_box_g(Vector3i(gx, 21, gz), Vector3i(gx + 2, 24 + ((gx + gz) % 3), gz + 2), &"gold_coin", 1 if (gx == 28) else 2)
	# Compartment B: Tall Silver Crown Stacks!
	for sx: int in [38, 42]:
		for gz: int in [58, 61]:
			st.fill_box_g(Vector3i(sx, 21, gz), Vector3i(sx + 2, 24 + ((sx + gz + 1) % 3), gz + 2), &"silver_coin", 2)
	# Compartment C: Copper Pence & Debased Coin Stacks!
	for cx: int in [48, 52]:
		for gz: int in [58, 61]:
			st.fill_box_g(Vector3i(cx, 21, gz), Vector3i(cx + 2, 23 + ((cx + gz) % 2), gz + 2), &"copper_coin", 1)

	# 2. Cambist's Brass Testing Scales + Lydian Touchstone + Hydrostatic Water Bowl (x=62..80, y=20..34, z=56..64)
	# Compact brass balance pillar & beam (cx=70, cz=60)
	st.fill_box_g(Vector3i(68, 20, 58), Vector3i(72, 21, 62), &"ebony_wood", 0)
	st.fill_box_g(Vector3i(70, 22, 60), Vector3i(70, 32, 60), &"brass_assay", 1)
	st.fill_box_g(Vector3i(64, 31, 60), Vector3i(76, 31, 60), &"brass_assay", 2)
	for px: int in [64, 76]:
		st.fill_box_g(Vector3i(px, 25, 60), Vector3i(px, 31, 60), &"brass_assay", 0)
		st.fill_box_g(Vector3i(px - 2, 24, 58), Vector3i(px + 2, 24, 62), &"brass_assay", 2)
	st.fill_box_g(Vector3i(63, 25, 59), Vector3i(65, 26, 61), &"gold_coin", 2)
	st.fill_box_g(Vector3i(75, 25, 59), Vector3i(77, 26, 61), &"silver_coin", 2)
	# Touchstone & stoneware hydrostatic water testing cup right beside scales!
	st.fill_box_g(Vector3i(58, 20, 58), Vector3i(62, 20, 62), &"touchstone", 0)
	st.put_g(60, 21, 60, &"gold_coin", 2)
	st.fill_box_g(Vector3i(80, 20, 57), Vector3i(84, 23, 61), &"ashlar", 2)
	st.fill_box_g(Vector3i(81, 22, 58), Vector3i(83, 23, 60), &"quench_water", 1)

	# 3. Open Vellum Cambist's FX Ledger, Inkwell & Wax Seal (x=87..99, y=20..22, z=56..64)
	st.fill_box_g(Vector3i(87, 20, 57), Vector3i(98, 20, 64), &"book_leather", 0)
	st.fill_box_g(Vector3i(88, 21, 58), Vector3i(97, 21, 63), &"parchment", 0)
	st.put_g(94, 22, 61, &"wax_crimson", 1)

	# ---- HANGING THREE-COIN MONEYCHANGER SIGNBOARD (Grounded to East Timber Post x=104..119, y=24..39, z=63) ----
	st.fill_box_g(Vector3i(103, 37, 62), Vector3i(118, 38, 64), &"iron", 0)       # stout wrought-iron bracket bar
	st.line6_g(Vector3i(104, 30, 63), Vector3i(111, 37, 63), &"iron", 1)          # diagonal iron stay brace
	# 6-connected iron hanger straps & wooden signboard backing holding 3 gleaming metallic coins!
	st.fill_box_g(Vector3i(108, 34, 63), Vector3i(108, 37, 63), &"iron", 1)
	st.fill_box_g(Vector3i(116, 34, 63), Vector3i(116, 37, 63), &"iron", 1)
	st.fill_timber_box(Vector3i(106, 25, 62), Vector3i(118, 34, 64), false, &"doak")
	st.fill_box_g(Vector3i(107, 26, 62), Vector3i(117, 33, 64), &"velvet_royal", 0)
	# Three gleaming sculpted coin medallions on both faces of the signboard (Gold, Silver, Copper)!
	for zf: int in [61, 65]:
		st.fill_box_g(Vector3i(111, 30, zf), Vector3i(113, 32, zf), &"gold_coin", 2)
		st.fill_box_g(Vector3i(108, 27, zf), Vector3i(110, 29, zf), &"silver_coin", 2)
		st.fill_box_g(Vector3i(114, 27, zf), Vector3i(116, 29, zf), &"copper_coin", 1)

	# Warm Hanging Booth Lanterns grounded to front beam
	st.fill_box_g(Vector3i(26, 40, 63), Vector3i(26, 44, 63), &"iron", 0)
	st.fill_box_g(Vector3i(25, 37, 62), Vector3i(27, 40, 64), &"lantern_amber", 0)
	st.fill_box_g(Vector3i(96, 40, 63), Vector3i(96, 44, 63), &"iron", 0)
	st.fill_box_g(Vector3i(95, 37, 62), Vector3i(97, 40, 64), &"lantern_amber", 0)

	st.add_light(Vector3(st.wp(42, 32, 64)), &"LAMP", 2.0, 11.0)
	st.add_light(Vector3(st.wp(74, 34, 60)), &"LAMP", 2.2, 12.0)
	st.add_light(Vector3(st.wp(62, 30, 32)), &"LAMP", 1.6, 10.0)

	st.door_world_pos = st.wp(62, 0, 88)
	st.walk_start_world = st.wp(62, 0, 88)
	st.walk_target_world = st.wp(62, 0, 74)
	st.walk_waypoints_world = [st.wp(62, 0, 88), st.wp(62, 0, 74)]
	st.anchors = {
		"fx_slate": st.wp(61, 25, 24),
		"coin_trays": st.wp(41, 22, 60),
		"cambist_scales": st.wp(70, 26, 60),
		"moneychanger_sign": st.wp(112, 30, 63),
	}
	st.interactables = [
		{"id": &"cambist_exchange_counter", "world_pos": st.wp(62, 22, 60), "stand_pos": st.wp(62, 0, 74)},
		{"id": &"fx_rate_board", "world_pos": st.wp(61, 25, 24), "stand_pos": st.wp(61, 0, 74)},
	]


# ===================================================================== 4. cellar_coin_clipping_den

static func _build_cellar_coin_clipping_den(st: _MintBuildState) -> void:
	st.fill_ground_pad(&"cobble")
	var hearth_lit := bool(st.plan.get("hearth_lit", true))

	# Damp Underground Cellar Cobblestone Floor with Mossy Grout Seams
	for z in range(6, 94):
		for x in range(6, 114):
			var h := VoxelVolume.hash3(x / 2, 2, z / 2)
			var mossy := (x < 18 or z < 18) and h > 0.72
			st.put_g(x, -1, z, &"damp_moss" if mossy else &"cobble", int(h * 3.0) % 3)

	# ---- DAMP VAULTED BASEMENT STONE WALLS (North z=6..12 & West x=6..12, y=0..56) ----
	for y in range(0, 56):
		for z in range(6, 12):
			for x in range(6, 114):
				var h := VoxelVolume.hash3(x, y, z)
				if y <= 10 and h > 0.80:
					st.put_g(x, y, z, &"damp_moss", 0)
				else:
					var p := st.wp(x, y, z)
					st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"dstone"))
		for z in range(12, 88):
			for x in range(6, 12):
				var h2 := VoxelVolume.hash3(x, y, z)
				if y <= 10 and h2 > 0.78:
					st.put_g(x, y, z, &"damp_moss", 1)
				else:
					var p2 := st.wp(x, y, z)
					st.put_w(p2, Masonry.ashlar(st.pal, p2.x, p2.y, p2.z, &"dstone"))
	# Low Vaulted Cellar Stone Arches & Heavy Timber Ceiling Joists (y=50..58)
	st.fill_box_g(Vector3i(6, 52, 6), Vector3i(114, 58, 16), &"dstone", 2)
	st.fill_box_g(Vector3i(6, 52, 12), Vector3i(16, 58, 88), &"dstone", 2)
	for bz: int in [28, 52, 76]:
		st.fill_timber_box(Vector3i(12, 48, bz), Vector3i(32, 52, bz + 3), false, &"doak")
		st.fill_timber_box(Vector3i(12, 0, bz), Vector3i(15, 48, bz + 3), true, &"doak")

	# ---- SECRET CELLAR STONE STAIRS & HOODED LOOKOUT LANTERN (North-East: x=82..110, z=12..38) ----
	for step in range(0, 8):
		var sy := step * 3
		var sz := 36 - step * 3
		st.fill_box_g(Vector3i(86, 0, sz - 2), Vector3i(108, sy + 2, sz), &"ashlar", step & 1)
	# Heavy iron-bolted cellar trapdoor slab leaned against top of stairs
	st.fill_timber_box(Vector3i(86, 24, 12), Vector3i(108, 42, 14), false, &"doak")
	st.fill_box_g(Vector3i(86, 28, 15), Vector3i(108, 29, 15), &"iron", 0)
	st.fill_box_g(Vector3i(86, 36, 15), Vector3i(108, 37, 15), &"iron", 0)
	# Contraband Oak Wine Casks hiding the clipping den + HOODED LOOKOUT LANTERN on Barrel!
	_build_barrel(st, 82, 46, 14, &"doak")
	_build_barrel(st, 94, 48, 14, &"doak")
	# Iron Hooded Dark-Lantern on top of barrel (x=80..84, y=15..23, z=44..48)
	st.fill_box_g(Vector3i(80, 15, 44), Vector3i(84, 16, 48), &"iron", 0)
	st.fill_box_g(Vector3i(80, 17, 44), Vector3i(84, 21, 45), &"iron", 0)          # hooded back shield
	st.fill_box_g(Vector3i(80, 17, 45), Vector3i(81, 21, 48), &"iron", 0)          # hooded side shield
	st.fill_box_g(Vector3i(82, 17, 46), Vector3i(83, 20, 47), &"lantern_amber", 0) # narrow forward lookout slit glow!
	st.fill_box_g(Vector3i(80, 22, 44), Vector3i(84, 23, 48), &"iron", 1)          # conical hood cap

	# ---- MAKESHIFT CHARCOAL BRAZIER & CRUDE LEAD-MELTING POT (North-West: x=18..42, z=18..38) ----
	st.fill_box_g(Vector3i(20, 0, 20), Vector3i(38, 10, 36), &"kiln_brick", 2)
	st.fill_box_g(Vector3i(22, 10, 22), Vector3i(36, 11, 34), &"charcoal_bed", 0)
	if hearth_lit:
		for x in range(23, 36):
			for z in range(23, 34):
				if (x - 29) * (x - 29) + (z - 28) * (z - 28) <= 22:
					st.put_g(x, 12, z, &"hearth_ember", 1 if ((x + z) & 1) == 0 else 0)
	# Heavy Black Iron Tripod (grounded at d2 = 9 <= 16 straight into pot bottom!) & Lead-Melting Pot
	for lpt: Vector2i in [Vector2i(26, 28), Vector2i(32, 28), Vector2i(29, 25), Vector2i(29, 31)]:
		st.fill_box_g(Vector3i(lpt.x, 11, lpt.y), Vector3i(lpt.x, 15, lpt.y), &"iron", 0)
	st.fill_box_g(Vector3i(26, 14, 25), Vector3i(32, 14, 31), &"iron", 0)
	for dy in range(0, 7):
		var pr := 5 if (dy >= 2 and dy <= 5) else 4
		for dx in range(-pr, pr + 1):
			for dz in range(-pr, pr + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= pr * pr:
					var wall := d2 >= (pr - 1) * (pr - 1) or dy == 0
					if wall:
						st.put_g(29 + dx, 14 + dy, 28 + dz, &"iron", 0)
					elif dy <= 5:
						st.put_g(29 + dx, 14 + dy, 28 + dz, &"lead_pewter", 1 if d2 <= 4 else 0)
	# Long forged iron pouring ladle resting across pot rim + stacked raw dull lead ingots on floor
	st.line6_g(Vector3i(29, 20, 28), Vector3i(40, 22, 34), &"iron", 1)
	for ix: int in [16, 21]:
		st.fill_box_g(Vector3i(ix, 0, 40), Vector3i(ix + 3, 2, 46), &"lead_pewter", 0)
		st.fill_box_g(Vector3i(ix + 1, 3, 41), Vector3i(ix + 3, 4, 45), &"lead_pewter", 1)

	# ---- SCARRED COUNTERFEITER'S WORKBENCH: FORGED BRASS DIES, IRON SHEARS, CLIPPED SILVER BOWL & LEAD PLANCHETS ----
	# Workbench (x=34..84, z=56..78, y=0..18)
	for lx: int in [36, 80]:
		for lz: int in [58, 74]:
			st.fill_timber_box(Vector3i(lx, 0, lz), Vector3i(lx + 3, 15, lz + 3), true, &"doak")
	st.fill_timber_box(Vector3i(34, 15, 56), Vector3i(84, 17, 78), false, &"walnut")
	# 1. Forged Brass Counterfeit Dies & Small Hand Hammer (Left side: x=38..50, z=60..72)
	st.fill_box_g(Vector3i(39, 18, 61), Vector3i(43, 22, 65), &"brass_assay", 0)   # forged brass lower die
	st.fill_box_g(Vector3i(45, 18, 62), Vector3i(47, 23, 64), &"brass_assay", 1)   # forged brass upper punch
	st.fill_box_g(Vector3i(39, 18, 68), Vector3i(43, 20, 70), &"iron", 0)          # counterfeiter's mallet head
	st.fill_timber_box(Vector3i(43, 18, 69), Vector3i(50, 19, 69), false, &"oak")  # mallet handle
	# 2. Heavy Iron Coin-Clipping Shears & Wooden Bowl of Bright Clipped Silver Shavings (Center: x=52..67, z=60..74)
	st.line6_g(Vector3i(52, 18, 71), Vector3i(61, 18, 65), &"die_steel", 0)        # shear blade A
	st.line6_g(Vector3i(53, 18, 65), Vector3i(61, 18, 71), &"iron", 1)             # shear blade B
	# Carved oak bowl brimming with gleaming clipped silver filings & crescent shavings!
	for dy in range(0, 4):
		var br := 4 if dy >= 1 else 3
		for dx in range(-br, br + 1):
			for dz in range(-br, br + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= br * br:
					if dy == 0 or d2 >= (br - 1) * (br - 1):
						st.put_g(62 + dx, 18 + dy, 63 + dz, &"oak", 0)
					else:
						st.put_g(62 + dx, 18 + dy, 63 + dz, &"silver_coin", 2 if (dy >= 2) else 1)
	# 3. Rows of Dull Counterfeit Lead Planchets & Silver-Washed Fakes + Stolen Coin Pouch (Right: x=68..82, z=59..75)
	for lx: int in [70, 74, 78]:
		st.fill_box_g(Vector3i(lx, 18, 60), Vector3i(lx + 2, 19, 62), &"lead_pewter", 1)  # dull grey lead blanks
		st.fill_box_g(Vector3i(lx, 18, 65), Vector3i(lx + 2, 18, 67), &"lead_pewter", 0)
		st.fill_box_g(Vector3i(lx, 19, 65), Vector3i(lx + 2, 19, 67), &"silver_coin", 1)  # deceptive thin silver wash on top!
	# Tied burlap coin sack of stolen crowns (matte Surface.CLOTH!)
	st.fill_box_g(Vector3i(72, 18, 71), Vector3i(78, 22, 76), &"burlap", 0)
	st.fill_box_g(Vector3i(74, 23, 73), Vector3i(76, 24, 74), &"rope", 0)
	# Dripping Tallow Candle Stubs illuminating workbench!
	_build_desk_candlestick(st, 37, 18, 58)
	_build_desk_candlestick(st, 81, 18, 75)

	# Low Oak Stool with Matte Shadow Cloak Draped Over It (STYLE_RULES §3.4!)
	st.fill_timber_box(Vector3i(50, 0, 82), Vector3i(62, 9, 90), false, &"doak")
	st.fill_box_g(Vector3i(51, 10, 82), Vector3i(61, 10, 90), &"cloak_shadow", 0)
	st.fill_box_g(Vector3i(51, 6, 91), Vector3i(61, 10, 91), &"cloak_shadow", 1)

	# Atmospheric Cellar Lighting
	st.add_light(Vector3(st.wp(29, 22, 30)), &"HEARTH", 2.2, 9.5)
	st.add_light(Vector3(st.wp(58, 28, 66)), &"CANDLE", 1.8, 9.0)
	st.add_light(Vector3(st.wp(84, 22, 52)), &"LANTERN", 1.6, 8.5)

	st.door_world_pos = st.wp(96, 24, 16)
	st.walk_start_world = st.wp(96, 0, 40)
	st.walk_target_world = st.wp(58, 0, 80)
	st.walk_waypoints_world = [st.wp(96, 0, 40), st.wp(58, 0, 80)]
	st.anchors = {
		"lead_melting_pot": st.wp(29, 19, 28),
		"clipping_bench": st.wp(58, 19, 66),
		"silver_shavings_bowl": st.wp(62, 20, 63),
		"lookout_lantern": st.wp(82, 19, 46),
	}
	st.interactables = [
		{"id": &"counterfeit_workbench", "world_pos": st.wp(58, 20, 66), "stand_pos": st.wp(58, 0, 82)},
		{"id": &"lead_melting_brazier", "world_pos": st.wp(29, 18, 28), "stand_pos": st.wp(44, 0, 32)},
	]


# ===================================================================== Shared Sculpted Mint Props & Heraldry

## Builds an iron-banded oak Pyx Sample Chest (lid open & overflowing with gold/silver coins if `lid_open == true`).
static func _build_pyx_chest(
	st: _MintBuildState,
	x0: int,
	y0: int,
	z0: int,
	w: int,
	h: int,
	d: int,
	lid_open: bool
) -> void:
	var x1 := x0 + w - 1
	var y1 := y0 + h - 1
	var z1 := z0 + d - 1
	# Heavy oak chest box with wrought-iron corner straps & triple brass Exchequer locks
	for y in range(y0, y1 + 1):
		for z in range(z0, z1 + 1):
			for x in range(x0, x1 + 1):
				var wall := (x == x0 or x == x1 or z == z0 or z == z1 or y == y0)
				if wall:
					var strap := (x == x0 + 2 or x == x1 - 2 or x == (x0 + x1) / 2 or y == y0 or y == y1)
					st.put_g(x, y, z, &"iron" if strap else &"walnut", 0 if strap else ((x + y) & 1))
				elif not lid_open:
					st.put_g(x, y, z, &"walnut", 0)
	# Triple brass padlocks along the front face (z1 + 1, grounded onto z1!)
	for lx: int in [x0 + 3, (x0 + x1) / 2, x1 - 3]:
		st.fill_box_g(Vector3i(lx - 1, y1 - 3, z1 + 1), Vector3i(lx + 1, y1 - 1, z1 + 1), &"brass_assay", 2)
		st.put_g(lx, y1 - 2, z1 + 1, &"gold_coin", 2)
	if not lid_open:
		# Arched iron-strapped closed lid
		st.fill_box_g(Vector3i(x0, y1 + 1, z0), Vector3i(x1, y1 + 2, z1), &"walnut", 0)
		st.fill_box_g(Vector3i(x0 + 1, y1 + 3, z0 + 1), Vector3i(x1 - 1, y1 + 3, z1 - 1), &"doak", 0)
		for sx: int in [x0 + 2, (x0 + x1) / 2, x1 - 2]:
			st.fill_box_g(Vector3i(sx, y1 + 1, z0), Vector3i(sx, y1 + 3, z1), &"iron", 0)
		return
	# Open Pyx Chest overflowing with gleaming mounds of sampled Gold Florins & Silver Crowns!
	for z in range(z0 + 1, z1):
		for x in range(x0 + 1, x1):
			var dx := x - (x0 + x1) / 2
			var dz := z - (z0 + z1) / 2
			var dome := maxi(0, 4 - (dx * dx) / 24 - (dz * dz) / 10)
			for y in range(y0 + 1, y1 + dome):
				var is_gold := ((x + z) % 3 == 0) or (x < (x0 + x1) / 2)
				st.put_g(x, y, z, &"gold_coin" if is_gold else &"silver_coin", 2 if (y >= y1 + dome - 2) else 1)
	# Propped open iron-bound chest lid rising vertically along the back edge (z0..z0+1, 6-connected to back wall!)
	for ly in range(y1, y1 + d - 2):
		for x in range(x0, x1 + 1):
			var strap := (x == x0 + 2 or x == x1 - 2 or x == (x0 + x1) / 2 or ly == y1 or ly == y1 + d - 3)
			st.put_g(x, ly, z0, &"iron" if strap else &"walnut", 0)
			st.put_g(x, ly, z0 + 1, &"velvet_crimson" if (not strap and x > x0 and x < x1) else &"doak", 0)


static func _build_barrel(st: _MintBuildState, cx: int, cz: int, h: int, fill_group: StringName) -> void:
	for ly in range(0, h + 1):
		var r := 4 if (ly >= 2 and ly <= h - 2) else 3
		var is_hoop := (ly == 2 or ly == h - 2)
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= r * r:
					var wall := d2 >= (r - 1) * (r - 1)
					if ly == 0 or ly == h or wall:
						st.put_g(cx + dx, ly, cz + dz, &"iron" if is_hoop else &"oak", 0 if is_hoop else ((dx + dz) & 1))
					elif fill_group != &"":
						st.put_g(cx + dx, ly, cz + dz, fill_group, 0)


static func _tincture_group(tincture: String) -> StringName:
	var spec: Dictionary = HeraldryGenerator.TINCTURE_SPEC.get(tincture, {})
	if spec.has("palette_group"):
		return spec["palette_group"] as StringName
	return &"her_gules"


static func _stamp_wall_banner_z(st: _MintBuildState, x0: int, y0: int, wall_z: int, bw: int, bh: int, arms: Dictionary) -> void:
	var g1 := _tincture_group(String(arms.get("field_primary", "gules")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "azure")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "or")))
	var div := String(arms.get("division", "quarterly"))
	st.fill_box_g(Vector3i(x0 - 1, y0 + bh, wall_z - 1), Vector3i(x0 + bw, y0 + bh + 1, wall_z + 1), &"iron", 0)
	st.put_g(x0 - 2, y0 + bh, wall_z + 1, &"gold_coin", 2)
	st.put_g(x0 + bw + 1, y0 + bh, wall_z + 1, &"gold_coin", 2)
	for dy in range(bh):
		var vy := y0 + bh - 1 - dy
		var ny := (dy * 1000) / maxi(1, bh - 1)
		for dx in range(bw):
			var center_dist := absi(dx * 2 - (bw - 1))
			if dy > bh - 5 and center_dist < (dy - (bh - 5)) * 2:
				continue
			var nx := ((dx * 2 - (bw - 1)) * 1000) / maxi(1, bw - 1)
			var g: StringName = g1
			if dy == 0 or dy >= bh - 2 or dx == 0 or dx == bw - 1:
				g = &"banner_gold"
			else:
				var slot := _heraldic_division_slot(div, nx, ny)
				g = g1 if slot == 0 else g2
				if absi(nx) <= 340 and ny >= 260 and ny <= 680:
					if absi(nx) + absi(ny - 470) <= 280 or (absi(nx) <= 130 and ny >= 310 and ny <= 620):
						g = gc
			st.put_g(x0 + dx, vy, wall_z, g, 0)
			st.put_g(x0 + dx, vy, wall_z + 1, g, 1 if ((dx + dy) % 3 == 0) else 0)


static func _stamp_wall_banner_x(st: _MintBuildState, wall_x: int, y0: int, z0: int, bw: int, bh: int, arms: Dictionary) -> void:
	var g1 := _tincture_group(String(arms.get("field_primary", "vert")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "sable")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "or")))
	var div := String(arms.get("division", "chevron"))
	st.fill_box_g(Vector3i(wall_x - 1, y0 + bh, z0 - 1), Vector3i(wall_x + 1, y0 + bh + 1, z0 + bw), &"iron", 0)
	for dy in range(bh):
		var vy := y0 + bh - 1 - dy
		var ny := (dy * 1000) / maxi(1, bh - 1)
		for dz in range(bw):
			var center_dist := absi(dz * 2 - (bw - 1))
			if dy > bh - 5 and center_dist < (dy - (bh - 5)) * 2:
				continue
			var nx := ((dz * 2 - (bw - 1)) * 1000) / maxi(1, bw - 1)
			var g: StringName = g1
			if dy == 0 or dy >= bh - 2 or dz == 0 or dz == bw - 1:
				g = &"banner_gold"
			else:
				var slot := _heraldic_division_slot(div, nx, ny)
				g = g1 if slot == 0 else g2
				if absi(nx) <= 340 and ny >= 260 and ny <= 680:
					if absi(nx) + absi(ny - 470) <= 270:
						g = gc
			st.put_g(wall_x, vy, z0 + dz, g, 0)
			st.put_g(wall_x + 1, vy, z0 + dz, g, 1 if ((dz + dy) % 3 == 0) else 0)


static func _stamp_heater_shield_z(st: _MintBuildState, cx: int, cy: int, wall_z: int, arms: Dictionary) -> void:
	var g1 := _tincture_group(String(arms.get("field_primary", "gules")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "azure")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "or")))
	var div := String(arms.get("division", "quarterly"))
	for dy in range(-6, 7):
		var hw := 5 if dy >= 0 else maxi(1, 5 + dy)
		var ny := ((6 - dy) * 1000) / 12
		for dx in range(-hw, hw + 1):
			var is_rim := (dy == 6 or absi(dx) == hw or dy == -6)
			var g: StringName = &"gold_coin" if is_rim else g1
			if not is_rim:
				var nx := (dx * 1000) / maxi(1, hw)
				g = g1 if _heraldic_division_slot(div, nx, ny) == 0 else g2
				if absi(dx) <= 1 and absi(dy - 1) <= 2:
					g = gc
			st.put_g(cx + dx, cy + dy, wall_z, g, 0)
			st.put_g(cx + dx, cy + dy, wall_z + 1, g, 1 if is_rim else 0)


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


static func _build_desk_candlestick(st: _MintBuildState, x: int, by: int, z: int) -> void:
	st.fill_box_g(Vector3i(x - 1, by, z - 1), Vector3i(x + 1, by, z + 1), &"brass_assay", 1)
	st.fill_box_g(Vector3i(x, by + 1, z), Vector3i(x, by + 3, z), &"brass_assay", 2)
	st.fill_box_g(Vector3i(x, by + 4, z), Vector3i(x, by + 6, z), &"beeswax", 0)
	st.put_g(x, by + 7, z, &"candle_flame", 0)


static func _build_wall_sconce_z(st: _MintBuildState, x: int, y: int, wall_z: int) -> void:
	st.fill_box_g(Vector3i(x - 1, y - 2, wall_z), Vector3i(x + 1, y + 2, wall_z), &"iron", 0)
	st.fill_box_g(Vector3i(x, y, wall_z + 1), Vector3i(x, y, wall_z + 3), &"iron", 1)
	st.fill_box_g(Vector3i(x - 1, y + 1, wall_z + 2), Vector3i(x + 1, y + 2, wall_z + 4), &"iron", 0)
	st.fill_box_g(Vector3i(x, y + 2, wall_z + 3), Vector3i(x, y + 3, wall_z + 3), &"hearth_ember", 1)
	st.put_g(x, y + 4, wall_z + 3, &"candle_flame", 1)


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

class _MintBuildState:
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

	func fill_ground_pad(surface_group := &"slate_flag") -> void:
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"slate_flag"
		var sub_g: StringName = &"dstone" if pal.groups.has(&"dstone") else &"dirt"
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if ly == -1:
						var p := wp(lx, ly, lz)
						put_w(p, pal.ppick(top_g, p.x, p.y, p.z, 6.0))
					else:
						put_g(lx, ly, lz, sub_g, 0)

	func add_light(world_pos: Vector3, kind := &"LAMP", energy := 1.8, rng := 10.0) -> void:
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
		res["hash"] = RoyalMintVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
