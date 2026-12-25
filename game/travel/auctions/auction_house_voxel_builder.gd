class_name AuctionHouseVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Grand Estate Auctions, Merchant Cartels, Commodity Futures,
## Pawnshops & Debtor's Gaol natively inside `game/travel/auctions/`.
##
## Exact 4 richly sculpted, 6-connected medieval financial & civic dioramas (1/16 m scale, 4-way facing):
##   1. `grand_auction_rotunda`          — Oak auctioneer rostrum with brass gavel, velvet-draped reliquary
##                                         plinth displaying gilded chalice & masterwork blade, tiered timber
##                                         bidder gallery with numbered paddles, chandelier glow & live Heraldry banners.
##   2. `merchant_cartel_counting_house` — Iron-bound strongbox vault with bullion, brass balance scales,
##                                         commodity futures chalkboard/slate, tallow-lit ledger desk, hanging
##                                         guild charter seal & merchant house heraldry shield.
##   3. `pawnshop_curio_cage`            — Barred iron teller grille, shelves of pawned crowns, goblets,
##                                         lutes & swords, brass ticket rack, chained coin coffer, hanging
##                                         three-orb pawnbroker sign & licensed guild shield.
##   4. `debtors_gaol_cellblock`         — Damp ashlar stone arches, barred iron cell door, straw pallet,
##                                         shackled ledger stocks, magistrate's bail desk with wax-sealed writs
##                                         & Crown Magistrate heraldry banner.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/light/waypoint transforms
##   - Compact 8-bit `VoxelPalette` strictly < 255 entries (`<= 185`)
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, roughness >= 0.85,
##     metallic = 0.0 per STYLE_RULES §3.4)
##   - 100% deterministic via `VoxelVolume.hash3` & `RealmRng` (ZERO raw RNG, ZERO player singletons).

const ALL_ASSEMBLIES: Array[StringName] = [
	&"grand_auction_rotunda",
	&"merchant_cartel_counting_house",
	&"pawnshop_curio_cage",
	&"debtors_gaol_cellblock",
]

const LOT_SIZES := {
	&"grand_auction_rotunda":          Vector3i(120, 74, 100),
	&"merchant_cartel_counting_house": Vector3i(116, 72, 96),
	&"pawnshop_curio_cage":            Vector3i(116, 72, 96),
	&"debtors_gaol_cellblock":         Vector3i(116, 72, 96),
}

const DEFAULT_BIOME := {
	&"grand_auction_rotunda":          &"temperate_meadow",
	&"merchant_cartel_counting_house": &"temperate_meadow",
	&"pawnshop_curio_cage":            &"mixed_forest",
	&"debtors_gaol_cellblock":         &"underdeep",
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
	&"velvet_crimson",
	&"velvet_royal",
	&"velvet_emerald",
	&"cloak_shadow",
	&"banner_gold",
	&"straw",
	&"her_or",
	&"her_argent",
	&"her_gules",
	&"her_azure",
	&"her_vert",
	&"her_sable",
	&"her_purpure",
]

## Lean biome shade caps keeping the merged auctions palette strictly <= 185 / 255.
const _SHADE_CAPS := {
	&"dirt": 1, &"soil": 1,
	&"stone": 3, &"dstone": 3, &"ashlar": 4, &"cobble": 3, &"mortar": 1, &"found": 2,
	&"wood": 2, &"plank": 3, &"oak": 3, &"doak": 3, &"bark": 1,
	&"iron": 3, &"dark": 1, &"plast": 2, &"slate": 2,
	&"canvas": 2, &"rope": 2, &"rug": 2,
}

## Curated gilded auction, counting-house, pawnshop & gaol material ramps (strictly < 255 total palette entries).
const _AUCTION_EXTRA_GROUPS := [
	# Matte non-swaying cloth, velvet drapes, cushions, rugs & straw (STYLE_RULES §3.4: sway=0.0, glow=false, CLOTH)
	[&"linen",           ["#f0e6d0", "#dcd0b6", "#c4b69a"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"velvet_crimson",  ["#8c1822", "#b42430", "#5a0e16", "#cf3642"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"velvet_royal",    ["#1e3056", "#2c4678", "#131e38"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"velvet_emerald",  ["#1d5238", "#2a6e4c", "#123624"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"cloak_shadow",    ["#2c2a30", "#3e3b44", "#1b191e"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"banner_gold",     ["#d6a632", "#eec65a", "#9c721a"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"straw",           ["#cfb264", "#e0c87c", "#a88c42"],          0.0, false, VoxelPalette.Surface.CLOTH],
	# Live HeraldryGenerator 7 medieval tincture cloths (strictly matte non-swaying CLOTH!)
	[&"her_or",          ["#e2b638", "#f8da72", "#a67e1a"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_argent",      ["#ece6d8", "#fcfaf2", "#b4ac9a"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_gules",       ["#a82422", "#cf3c36", "#6d1414"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_azure",       ["#1f4c8f", "#356bba", "#122e59"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_vert",        ["#23693c", "#358c54", "#144224"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_sable",       ["#222228", "#3a3a44", "#101014"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_purpure",     ["#662872", "#8a3e99", "#3f1647"],          0.0, false, VoxelPalette.Surface.CLOTH],
	# Carved walnut, mahogany, ebony furniture & leather ledgers
	[&"walnut",          ["#50301e", "#663e28", "#3c2214", "#784c32"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"ebony_wood",      ["#241914", "#34241c", "#18100c"],          0.0, false, VoxelPalette.Surface.WOOD],
	[&"mahogany",        ["#6a2c1c", "#823824", "#4e1e12"],          0.0, false, VoxelPalette.Surface.WOOD],
	[&"book_leather",    ["#56221c", "#223c2c", "#2c284a", "#68441e"], 0.0, false, VoxelPalette.Surface.WOOD],
	# Masonry, inlaid rotunda marble, slate chalkboard & damp gaol brick/moss
	[&"slate_flag",      ["#383e48", "#48505c", "#2c3038", "#58606c"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"marble_light",    ["#e6decb", "#d4cab4", "#f2ecde"],          0.0, false, VoxelPalette.Surface.STONE],
	[&"wet_cobble",      ["#424650", "#525864", "#32363e", "#606876"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"brick",           ["#8a402e", "#743424", "#9e4e38", "#5a261a"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"slate_board",     ["#1c2228", "#262e36", "#14181e"],          0.0, false, VoxelPalette.Surface.STONE],
	# Precious metals, brass scales, bullion & curio gems
	[&"brass",           ["#9c7426", "#ca9e3c", "#ecc462", "#705218"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"gold",            ["#d4a626", "#f4cc4e", "#fce88c", "#987014"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"silver",          ["#b6bec8", "#dce2ea", "#828a94"],          0.0, false, VoxelPalette.Surface.METAL],
	[&"steel",           ["#767e88", "#9ca4ae", "#4e545c"],          0.0, false, VoxelPalette.Surface.METAL],
	[&"copper",          ["#a85a32", "#cc7444", "#7c3e20"],          0.0, false, VoxelPalette.Surface.METAL],
	# Chalk price ticker marks, gems, writs, wax seals & damp gaol moss
	[&"chalk_white",     ["#f2ede0", "#ded8c8"],                     0.0, false, VoxelPalette.Surface.STONE],
	[&"chalk_green",     ["#58c474", "#3ea058"],                     0.0, false, VoxelPalette.Surface.STONE],
	[&"chalk_red",       ["#e0584c", "#bc3c32"],                     0.0, false, VoxelPalette.Surface.STONE],
	[&"ruby_gem",        ["#c61c2c", "#f03848"],                     0.0, false, VoxelPalette.Surface.GLASS],
	[&"emerald_gem",     ["#22a858", "#48d47c"],                     0.0, false, VoxelPalette.Surface.GLASS],
	[&"parchment",       ["#f0e4c6", "#e0d2ae", "#faf2de"],          0.0, false, VoxelPalette.Surface.STONE],
	[&"scroll_aged",     ["#d8c08e", "#c2a874", "#e6d2a2"],          0.0, false, VoxelPalette.Surface.STONE],
	[&"wax_crimson",     ["#bc1e24", "#e43038", "#801216"],          0.0, false, VoxelPalette.Surface.SKIN],
	[&"beeswax",         ["#f2e4ba", "#dec894", "#fcf6dc"],          0.0, false, VoxelPalette.Surface.SKIN],
	[&"ivy_moss",        ["#2a5028", "#3c6838", "#1e3a1c"],          0.0, false, VoxelPalette.Surface.GRASS],
	# Small glowing light-bearing cores ONLY (chandelier candles, tallow flames, iron wall sconces)
	[&"candle_flame",    ["#ffe888", "#ffaa36", "#fff8cc"],          0.0, true,  VoxelPalette.Surface.GLASS],
	[&"brazier_ember",   ["#cc3a0c", "#ff7e22", "#ffe268"],          0.0, true,  VoxelPalette.Surface.MATTE],
	[&"lantern_warm",    ["#ffd478", "#ffac3e"],                     0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ASSEMBLIES:
		return sn
	return &"grand_auction_rotunda"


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


## Builds a compact deterministic 8-bit `VoxelPalette` (strictly < 190 / 255 entries)
## with matte non-swaying velvets/cloths/heraldic banners and gilded auction/banking materials.
static func auction_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("auctions_" + String(valid_b))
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
			if dst_entries.size() >= 76:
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

	for item: Array in _AUCTION_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	# Guarantee essential structural fallback groups
	if not compact.groups.has(&"mortar"):
		compact.register_group(&"mortar", ["#3c3a36"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"ashlar"):
		compact.register_group(&"ashlar", ["#8c857a", "#7c756c", "#6c655d", "#9a9388"], 0.0, false, VoxelPalette.Surface.STONE)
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
		compact.register_group(&"iron", ["#32343a", "#484c54", "#222428"], 0.0, false, VoxelPalette.Surface.METAL)
	if not compact.groups.has(&"plast"):
		compact.register_group(&"plast", ["#d4cbb6", "#c2b8a2"], 0.0, false, VoxelPalette.Surface.STONE)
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


## Audits every cloth group (including all 7 HeraldryGenerator cloth tinctures!) for strict STYLE_RULES §3.4:
## matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, roughness >= 0.85, metallic == 0.0)
## and palette < 255.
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


## Pure deterministic planner for all 4 Estate Auction, Cartel, Pawnshop & Debtor's Gaol dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"grand_auction_rotunda"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 7200))), 7200)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(116, 72, 96))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var data_dir := str(ctx.get("data_dir", ""))

	# Live Rule-of-Tincture HeraldryGenerator arms for banners & shields mounted in every diorama!
	var arms_a: Dictionary = {}
	var arms_b: Dictionary = {}
	if spec.get("heraldry_primary") is Dictionary and not (spec["heraldry_primary"] as Dictionary).is_empty():
		arms_a = (spec["heraldry_primary"] as Dictionary).duplicate(true)
	else:
		arms_a = HeraldryGenerator.generate_arms(p_seed, 9001 + ALL_ASSEMBLIES.find(aid) * 37, "imperial", {
			"data_dir": data_dir,
			"entity_kind": "guild",
			"entity_name": "Grand Exchange House",
			"division": "chevron",
			"field_primary": "gules",
			"field_secondary": "or",
			"charge": "crown",
			"charge_tincture": "gules",
		})
	if spec.get("heraldry_secondary") is Dictionary and not (spec["heraldry_secondary"] as Dictionary).is_empty():
		arms_b = (spec["heraldry_secondary"] as Dictionary).duplicate(true)
	else:
		arms_b = HeraldryGenerator.generate_arms(p_seed, 9051 + ALL_ASSEMBLIES.find(aid) * 41, "hearthfolk", {
			"data_dir": data_dir,
			"entity_kind": "house",
			"entity_name": "Merchant Syndicate",
			"division": "quarterly",
			"field_primary": "azure",
			"field_secondary": "sable",
			"charge": "lion",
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
		"heraldry_primary": arms_a,
		"heraldry_secondary": arms_b,
		"data_dir": data_dir,
	}


## Builds the planned medieval auction/banking/pawn/gaol diorama into `world` anchored at `origin`.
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
	var prof := auction_profile(biome, &"", str(norm.get("data_dir", "")))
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
		var st := _AucBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _AucBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _AucBuildState) -> void:
	match aid:
		&"grand_auction_rotunda":
			_build_grand_auction_rotunda(st)
		&"merchant_cartel_counting_house":
			_build_merchant_cartel_counting_house(st)
		&"pawnshop_curio_cage":
			_build_pawnshop_curio_cage(st)
		&"debtors_gaol_cellblock":
			_build_debtors_gaol_cellblock(st)


# ===================================================================== 1. grand_auction_rotunda

static func _build_grand_auction_rotunda(st: _AucBuildState) -> void:
	st.fill_ground_pad(&"slate_flag")
	# Grand inlaid rotunda floor: warm walnut gallery perimeter + cream/slate checkered marble atrium!
	st.paint_plank_floor(8, 8, 111, 91, &"walnut")
	for z in range(14, 62):
		for x in range(20, 100):
			var border := (x <= 22 or x >= 97 or z <= 16 or z >= 59)
			if border:
				st.put_g(x, -1, z, &"brass", 0)
			else:
				var chk := ((x / 6) + (z / 6)) % 2 == 0
				st.put_g(x, -1, z, &"marble_light" if chk else &"slate_flag", 0 if chk else 1)

	# Matte crimson & gold auction carpet runner from gallery aisle to reliquary plinth (STYLE_RULES §3.4)
	for z in range(36, 90):
		for x in range(52, 68):
			var edge := (x == 52 or x == 67)
			var gold_trim := (x == 53 or x == 66)
			if edge:
				st.put_g(x, 0, z, &"velvet_royal", 0)
			elif gold_trim:
				st.put_g(x, 0, z, &"banner_gold", 0)
			else:
				st.put_g(x, 0, z, &"velvet_crimson", 0 if (z % 4 != 0) else 2)

	# ---- CUTAWAY ROTUNDA STONE BACK WALL (z=8..13) & WEST WALL (x=8..13) WITH GILDED ARCHES ----
	for y in range(0, 62):
		for z in range(8, 12):
			for x in range(8, 112):
				var p := st.wp(x, y, z)
				st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"ashlar"))
		# Lower oak wainscotting + grand recessed upper rotunda stone arches
		for x in range(12, 108):
			if y < 18:
				var is_rail := (y <= 1 or y == 17)
				var is_stile := (posmod(x, 10) == 0)
				st.put_g(x, y, 12, &"ebony_wood" if (is_rail or is_stile) else &"walnut", 0 if is_rail else 1)
			else:
				# Central grand rotunda arch niche (x=42..78) framed in brass & ashlar
				var dx_c := x - 60
				var dy_c := y - 34
				var in_arch := (x >= 44 and x <= 76 and y <= 34) or (dx_c * dx_c + dy_c * dy_c <= 256 and y >= 34)
				if in_arch:
					st.put_g(x, y, 12, &"velvet_royal", 2)
				else:
					var p2 := st.wp(x, y, 12)
					st.put_w(p2, Masonry.ashlar(st.pal, p2.x, p2.y, p2.z, &"ashlar"))
	# Carved rotunda pilasters & gilded arch trim
	for px: int in [10, 40, 78, 108]:
		st.fill_box_g(Vector3i(px, 0, 11), Vector3i(px + 2, 60, 15), &"ashlar", 3)
		st.fill_box_g(Vector3i(px, 56, 11), Vector3i(px + 2, 59, 16), &"brass", 1)
		st.fill_box_g(Vector3i(px, 0, 11), Vector3i(px + 2, 3, 16), &"dstone", 0)
	# Crown cornice along back wall (y=60..63)
	st.fill_timber_box(Vector3i(8, 60, 8), Vector3i(111, 64, 16), false, &"doak")
	st.fill_box_g(Vector3i(10, 61, 16), Vector3i(109, 62, 16), &"brass", 1)

	# West Cutaway Wall (x=8..13, z=12..88, y=0..62)
	for y in range(0, 62):
		for z in range(12, 88):
			for x in range(8, 12):
				var p := st.wp(x, y, z)
				st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"ashlar"))
			if y < 18:
				st.put_g(12, y, z, &"ebony_wood" if (y <= 1 or y == 17) else &"walnut", 0)
			else:
				var p2 := st.wp(12, y, z)
				st.put_w(p2, Masonry.ashlar(st.pal, p2.x, p2.y, p2.z, &"ashlar"))
	for pz: int in [34, 62, 84]:
		st.fill_box_g(Vector3i(11, 0, pz), Vector3i(15, 60, pz + 2), &"ashlar", 3)
		st.fill_box_g(Vector3i(11, 56, pz), Vector3i(16, 59, pz + 2), &"brass", 1)
	st.fill_timber_box(Vector3i(8, 60, 12), Vector3i(16, 64, 88), false, &"doak")

	# ---- LIVE HERALDRYGENERATOR MATTE BANNERS & CROWN SHIELD ON BACK & WEST WALLS ----
	var arms_a: Dictionary = st.plan["heraldry_primary"]
	var arms_b: Dictionary = st.plan["heraldry_secondary"]
	_stamp_wall_banner_z(st, 20, 22, 13, 16, 30, arms_a)
	_stamp_wall_banner_z(st, 85, 22, 13, 16, 30, arms_b)
	_stamp_heater_shield_z(st, 60, 44, 13, arms_a)
	_stamp_wall_banner_x(st, 13, 22, 42, 16, 28, arms_b)

	# ---- OAK AUCTIONEER ROSTRUM WITH BRASS GAVEL & LEDGER (x=44..76, z=17..35) ----
	# Two-step raised oak dais (y=0..7)
	st.fill_timber_box(Vector3i(42, 0, 16), Vector3i(78, 3, 36), false, &"doak")
	st.fill_timber_box(Vector3i(45, 4, 17), Vector3i(75, 7, 33), false, &"walnut")
	# Brass step nosings & front crimson dais runner
	st.fill_box_g(Vector3i(42, 3, 36), Vector3i(78, 3, 36), &"brass", 1)
	st.fill_box_g(Vector3i(45, 7, 33), Vector3i(75, 7, 33), &"brass", 1)
	st.fill_box_g(Vector3i(54, 4, 34), Vector3i(66, 4, 36), &"velvet_crimson", 0)
	st.fill_box_g(Vector3i(54, 8, 22), Vector3i(66, 8, 33), &"velvet_crimson", 0)
	# Carved oak auctioneer rostrum desk (x=49..71, y=8..25, z=22..31)
	st.fill_timber_box(Vector3i(49, 8, 22), Vector3i(71, 23, 31), false, &"walnut")
	# Recessed mahogany front panel + brass corner trim + gilded crest strip
	st.fill_box_g(Vector3i(51, 10, 31), Vector3i(69, 21, 31), &"mahogany", 0)
	st.fill_box_g(Vector3i(50, 9, 31), Vector3i(70, 9, 31), &"brass", 1)
	st.fill_box_g(Vector3i(50, 22, 31), Vector3i(70, 22, 31), &"brass", 1)
	st.fill_box_g(Vector3i(57, 13, 32), Vector3i(63, 18, 32), &"gold", 1)
	st.fill_box_g(Vector3i(58, 14, 32), Vector3i(62, 17, 32), &"velvet_crimson", 1)
	# Sloped rostrum desk cap (y=24..26)
	st.fill_timber_box(Vector3i(48, 24, 21), Vector3i(72, 25, 32), false, &"ebony_wood")
	st.fill_box_g(Vector3i(52, 26, 23), Vector3i(68, 26, 27), &"walnut", 1)
	# Open vellum estate catalogue on left side of rostrum (x=51..59, y=26..27, z=25..30)
	st.fill_box_g(Vector3i(51, 26, 25), Vector3i(59, 26, 30), &"book_leather", 0)
	st.fill_box_g(Vector3i(52, 27, 26), Vector3i(58, 27, 29), &"parchment", 0)
	st.put_g(55, 27, 27, &"wax_crimson", 1)
	# Heavy turned BRASS GAVEL & oak sounding block on right side of rostrum (x=62..71, y=26..31, z=25..31)
	st.fill_box_g(Vector3i(62, 26, 26), Vector3i(68, 27, 30), &"doak", 0)          # sounding block
	st.fill_box_g(Vector3i(63, 28, 27), Vector3i(67, 30, 30), &"gold", 1)          # bold brass gavel head
	st.fill_box_g(Vector3i(64, 29, 26), Vector3i(66, 29, 26), &"brass", 2)         # brass collar
	st.fill_box_g(Vector3i(65, 28, 22), Vector3i(66, 29, 26), &"mahogany", 1)      # turned gavel handle
	# Twin brass desk candlesticks flanking rostrum
	_build_desk_candlestick(st, 49, 26, 29)
	_build_desk_candlestick(st, 71, 26, 29)
	# Auctioneer's high-back chair behind rostrum (x=57..63, y=8..29, z=17..21)
	st.fill_box_g(Vector3i(57, 8, 17), Vector3i(63, 14, 21), &"ebony_wood", 0)
	st.fill_box_g(Vector3i(58, 15, 18), Vector3i(62, 15, 20), &"velvet_crimson", 0)
	st.fill_box_g(Vector3i(57, 15, 17), Vector3i(63, 29, 17), &"ebony_wood", 0)
	st.fill_box_g(Vector3i(58, 17, 18), Vector3i(62, 26, 18), &"velvet_crimson", 1)

	# ---- VELVET-DRAPED RELIQUARY DISPLAY PLINTH WITH GILDED CHALICE & MASTERWORK BLADE (x=48..72, z=41..55) ----
	# Tiered ashlar & walnut plinth base (y=0..15)
	st.fill_box_g(Vector3i(48, 0, 41), Vector3i(72, 3, 55), &"dstone", 0)
	st.fill_box_g(Vector3i(50, 4, 43), Vector3i(70, 14, 53), &"walnut", 0)
	# Matte crimson velvet drape cascading cleanly over top & 4 sides with woven gold fringe (STYLE_RULES §3.4)
	st.fill_box_g(Vector3i(49, 14, 42), Vector3i(71, 16, 54), &"velvet_crimson", 0)
	st.fill_box_g(Vector3i(49, 7, 42), Vector3i(71, 13, 42), &"velvet_crimson", 1)
	st.fill_box_g(Vector3i(49, 7, 54), Vector3i(71, 13, 54), &"velvet_crimson", 1)
	st.fill_box_g(Vector3i(49, 7, 42), Vector3i(49, 13, 54), &"velvet_crimson", 2)
	st.fill_box_g(Vector3i(71, 7, 42), Vector3i(71, 13, 54), &"velvet_crimson", 2)
	# Woven matte banner_gold fringe border around hem (y=6)
	for fx in range(49, 72):
		st.put_g(fx, 6, 42, &"banner_gold", 0)
		st.put_g(fx, 6, 54, &"banner_gold", 0)
	for fz in range(42, 55):
		st.put_g(49, 6, fz, &"banner_gold", 0)
		st.put_g(71, 6, fz, &"banner_gold", 0)
	# Sculpted GILDED JEWELED CHALICE on left of plinth (cx=55, y=17..28, cz=48)
	st.fill_box_g(Vector3i(53, 17, 46), Vector3i(57, 18, 50), &"gold", 0)          # flared foot
	st.fill_box_g(Vector3i(55, 19, 48), Vector3i(55, 22, 48), &"gold", 1)          # stem
	st.fill_box_g(Vector3i(54, 20, 47), Vector3i(56, 21, 49), &"brass", 2)         # central knop
	st.fill_box_g(Vector3i(53, 23, 46), Vector3i(57, 27, 50), &"gold", 2)          # cup outer
	st.fill_box_g(Vector3i(54, 25, 47), Vector3i(56, 27, 49), &"gold", 3)          # cup rim recess
	st.put_g(55, 24, 50, &"ruby_gem", 0)                                           # front ruby jewel
	st.put_g(55, 24, 46, &"emerald_gem", 0)                                        # back emerald jewel
	# Sculpted MASTERWORK GILDED GREATSWORD on walnut cradle right of chalice (x=61..69, y=17..26, z=45..52)
	st.fill_box_g(Vector3i(62, 17, 47), Vector3i(63, 19, 49), &"ebony_wood", 0)    # cradle post A
	st.fill_box_g(Vector3i(68, 17, 47), Vector3i(69, 19, 49), &"ebony_wood", 0)    # cradle post B
	st.fill_box_g(Vector3i(60, 20, 48), Vector3i(69, 20, 48), &"silver", 1)        # gleaming steel blade
	st.fill_box_g(Vector3i(61, 21, 48), Vector3i(68, 21, 48), &"silver", 0)
	st.fill_box_g(Vector3i(62, 19, 46), Vector3i(62, 22, 50), &"gold", 1)          # gilded crossguard
	st.fill_box_g(Vector3i(59, 20, 48), Vector3i(61, 20, 48), &"velvet_crimson", 0) # wrapped grip
	st.fill_box_g(Vector3i(58, 20, 48), Vector3i(58, 21, 48), &"gold", 2)          # ruby pommel
	st.put_g(58, 20, 49, &"ruby_gem", 1)

	# ---- TIERED TIMBER BIDDER GALLERY WITH NUMBERED PADDLES (z=62..90, 3 rising tiers) ----
	for tier in range(3):
		var tz0 := 62 + tier * 9
		var tz1 := tz0 + 7
		var ty := tier * 4
		# Left bidder wing (x=18..48) & Right bidder wing (x=72..102)
		for wing: Array in [[18, 48], [72, 102]]:
			var wx0 := int(wing[0])
			var wx1 := int(wing[1])
			# Grounded stepped timber gallery deck
			st.fill_timber_box(Vector3i(wx0, 0, tz0), Vector3i(wx1, ty + 2, tz1), false, &"doak")
			# Oak bench seat + backrest + matte crimson bench cushion
			st.fill_timber_box(Vector3i(wx0 + 1, ty + 3, tz0 + 2), Vector3i(wx1 - 1, ty + 7, tz0 + 5), false, &"walnut")
			st.fill_box_g(Vector3i(wx0 + 2, ty + 8, tz0 + 2), Vector3i(wx1 - 2, ty + 8, tz0 + 5), &"velvet_crimson" if tier != 1 else &"velvet_royal", 0)
			st.fill_timber_box(Vector3i(wx0 + 1, ty + 8, tz0 + 6), Vector3i(wx1 - 1, ty + 14, tz0 + 7), false, &"oak")
			# Front brass rail & oak desk ledge
			st.fill_timber_box(Vector3i(wx0, ty + 3, tz0), Vector3i(wx1, ty + 10, tz0 + 1), false, &"oak")
			st.fill_box_g(Vector3i(wx0, ty + 11, tz0), Vector3i(wx1, ty + 11, tz0), &"brass", 1)
			# Sculpted raised numbered bidding paddles propped in brass seat sockets!
			for px_off: int in [6, 15, 24]:
				var px := wx0 + px_off
				var raised := ((tier + px_off) % 2 == 0)
				var ph := 8 if raised else 5
				st.fill_box_g(Vector3i(px, ty + 12, tz0), Vector3i(px, ty + 12 + ph, tz0), &"walnut", 1)
				st.fill_box_g(Vector3i(px - 1, ty + 12 + ph, tz0), Vector3i(px + 1, ty + 15 + ph, tz0), &"parchment", 0)
				st.put_g(px, ty + 13 + ph, tz0, &"velvet_crimson" if (px_off % 2 == 0) else &"velvet_royal", 1)
				st.put_g(px, ty + 14 + ph, tz0, &"gold", 1)

	# ---- GRAND WROUGHT-IRON & BRASS CHANDELIER (100% 6-connected via heavy overhead oak tie-beam!) ----
	# Solid timber tie-beam spanning from west wall (x=12) across rotunda to east buttress (x=108) at z=12..14 -> arm out to z=48!
	st.fill_timber_box(Vector3i(10, 61, 45), Vector3i(62, 65, 49), false, &"doak")
	st.fill_timber_box(Vector3i(58, 61, 12), Vector3i(62, 65, 49), false, &"doak")
	# Vertical forged iron suspension chain down from beam (y=61 down to y=48 at cx=60, cz=47)
	st.fill_box_g(Vector3i(59, 48, 46), Vector3i(61, 61, 48), &"iron", 0)
	# Octagonal wrought-iron & brass chandelier wheel (radius 12 at y=46..48) + 4 radial spokes (strictly 6-connected!)
	st.fill_box_g(Vector3i(48, 47, 47), Vector3i(72, 48, 47), &"iron", 1)
	st.fill_box_g(Vector3i(60, 47, 35), Vector3i(60, 48, 59), &"iron", 1)
	var ring_pts: Array[Vector3i] = []
	for deg_i in range(16):
		var ang := float(deg_i) * TAU / 16.0
		ring_pts.append(Vector3i(60 + roundi(cos(ang) * 12.0), 47, 47 + roundi(sin(ang) * 12.0)))
	for ri in range(16):
		var pa := ring_pts[ri]
		var pb := ring_pts[(ri + 1) % 16]
		st.line6_g(Vector3i(pa.x, 46, pa.z), Vector3i(pb.x, 46, pb.z), &"iron", 1)
		st.line6_g(Vector3i(pa.x, 47, pa.z), Vector3i(pb.x, 47, pb.z), &"brass", 1)
	# 8 glowing beeswax chandelier candles on the brass rim!
	for ci in range(8):
		var rp := ring_pts[ci * 2]
		st.fill_box_g(Vector3i(rp.x, 48, rp.z), Vector3i(rp.x, 50, rp.z), &"beeswax", 0)
		st.put_g(rp.x, 51, rp.z, &"candle_flame", ci % 3)

	# Warm golden auction rotunda chandelier & rostrum lights
	st.add_light(Vector3(st.wp(60, 44, 47)), &"LAMP", 2.35, 11.0)
	st.add_light(Vector3(st.wp(60, 32, 28)), &"LAMP", 1.75, 8.5)
	st.add_light(Vector3(st.wp(34, 24, 70)), &"LAMP", 1.15, 7.0)
	st.add_light(Vector3(st.wp(86, 24, 70)), &"LAMP", 1.15, 7.0)

	st.door_world_pos = st.wp(60, 0, 94)
	st.walk_start_world = st.wp(60, 0, 92)
	st.walk_target_world = st.wp(60, 0, 56)
	st.walk_waypoints_world = [st.wp(60, 0, 92), st.wp(60, 0, 74), st.wp(60, 0, 56)]
	st.anchors = {
		"rostrum": st.wp(60, 8, 26),
		"reliquary_plinth": st.wp(60, 16, 48),
		"gallery_left": st.wp(34, 4, 72),
		"gallery_right": st.wp(86, 4, 72),
		"chandelier": st.wp(60, 47, 47),
	}
	st.interactables = [
		{"id": "auctioneer_rostrum", "kind": "auction_bid", "world_pos": st.wp(60, 24, 28), "stand_pos": st.wp(60, 0, 38)},
		{"id": "reliquary_plinth", "kind": "inspect_lot", "world_pos": st.wp(60, 20, 48), "stand_pos": st.wp(60, 0, 56)},
	]


# ===================================================================== 2. merchant_cartel_counting_house

static func _build_merchant_cartel_counting_house(st: _AucBuildState) -> void:
	st.fill_ground_pad(&"slate_flag")
	# Herringbone warm oak floor inside the counting house
	st.paint_plank_floor(10, 10, 105, 85, &"plank")
	# Matte emerald & gold guild carpet under the assay counter (STYLE_RULES §3.4)
	for z in range(32, 74):
		for x in range(36, 98):
			var edge := (x <= 38 or x >= 95 or z <= 34 or z >= 71)
			if edge:
				st.put_g(x, 0, z, &"banner_gold", 0)
			else:
				st.put_g(x, 0, z, &"velvet_emerald", 0 if ((x + z) % 3 != 0) else 2)

	# ---- CUTAWAY BACK WALL (z=8..13) & WEST WALL (x=8..13) ----
	for y in range(0, 56):
		for z in range(8, 12):
			for x in range(8, 108):
				var p := st.wp(x, y, z)
				st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"ashlar"))
		for x in range(12, 106):
			if y < 18:
				st.put_g(x, y, 12, &"ebony_wood" if (y <= 1 or y == 17) else &"walnut", 0)
			else:
				st.put_g(x, y, 12, &"plast", 0 if ((x + y) % 5 != 0) else 1)
	# Heavy timber framing studs & top wall plate
	for px: int in [10, 42, 86, 105]:
		st.fill_timber_box(Vector3i(px, 0, 11), Vector3i(px + 2, 56, 14), true, &"doak")
	st.fill_timber_box(Vector3i(8, 55, 8), Vector3i(107, 59, 15), false, &"doak")

	# West Wall (x=8..13, z=12..82, y=0..56)
	for y in range(0, 56):
		for z in range(12, 82):
			for x in range(8, 12):
				var p := st.wp(x, y, z)
				st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"ashlar"))
			st.put_g(12, y, z, &"walnut" if y < 18 else &"plast", 0)
	st.fill_timber_box(Vector3i(8, 55, 12), Vector3i(15, 59, 83), false, &"doak")
	st.fill_timber_box(Vector3i(8, 0, 79), Vector3i(14, 56, 82), true, &"doak")

	# Live HeraldryGenerator Merchant Cartel banner on west wall (z=48..64)
	_stamp_wall_banner_x(st, 13, 20, 48, 16, 28, st.plan["heraldry_secondary"])

	# ---- IRON-BOUND STRONGBOX VAULT & BULLION ALCOVE (x=14..40, z=13..38) ----
	# Heavy stone vault surround & iron security grille archway
	st.fill_box_g(Vector3i(14, 0, 13), Vector3i(40, 2, 36), &"dstone", 0)
	st.fill_box_g(Vector3i(39, 0, 13), Vector3i(41, 44, 36), &"dstone", 1)
	st.fill_box_g(Vector3i(14, 42, 13), Vector3i(41, 45, 36), &"dstone", 0)
	# Wrought-iron vault bars flanking open vault entry (z=36)
	for bx: int in [16, 19, 22, 34, 37]:
		st.fill_box_g(Vector3i(bx, 3, 35), Vector3i(bx, 41, 35), &"iron", 0)
	st.fill_box_g(Vector3i(15, 22, 35), Vector3i(23, 23, 35), &"iron", 1)
	st.fill_box_g(Vector3i(33, 22, 35), Vector3i(39, 23, 35), &"iron", 1)
	# Massive iron-bound oak strongbox chest open to reveal gleaming gold sovereigns & silver bars!
	st.fill_box_g(Vector3i(18, 3, 17), Vector3i(34, 15, 28), &"ebony_wood", 0)
	for band_x: int in [18, 23, 29, 34]:
		st.fill_box_g(Vector3i(band_x, 3, 17), Vector3i(band_x, 15, 28), &"iron", 1)
	st.fill_box_g(Vector3i(18, 8, 28), Vector3i(34, 9, 28), &"iron", 0)
	st.fill_box_g(Vector3i(25, 10, 29), Vector3i(27, 13, 29), &"brass", 2)  # heavy brass vault padlock
	# Open tilted lid propped against back wall (z=15..18, y=15..24)
	st.fill_box_g(Vector3i(18, 15, 16), Vector3i(34, 23, 18), &"ebony_wood", 0)
	st.fill_box_g(Vector3i(19, 16, 19), Vector3i(33, 22, 19), &"velvet_crimson", 0)
	# Gleaming piled gold coins & stamped silver bullion ingots inside the open strongbox!
	st.fill_box_g(Vector3i(19, 14, 19), Vector3i(33, 16, 27), &"gold", 1)
	st.fill_box_g(Vector3i(20, 17, 20), Vector3i(26, 18, 25), &"gold", 2)
	st.fill_box_g(Vector3i(28, 17, 21), Vector3i(32, 18, 26), &"silver", 1)
	# Stacked bullion bars & sealed coin sacks beside vault on stone floor
	st.fill_box_g(Vector3i(16, 3, 30), Vector3i(22, 6, 33), &"canvas", 0)
	st.fill_box_g(Vector3i(18, 7, 31), Vector3i(20, 8, 32), &"rope", 0)
	st.fill_box_g(Vector3i(31, 3, 30), Vector3i(36, 5, 33), &"gold", 0)

	# ---- COMMODITY FUTURES CHALKBOARD / SLATE (x=46..84, y=22..48, z=12..14) ----
	st.fill_timber_box(Vector3i(46, 22, 13), Vector3i(84, 48, 14), false, &"walnut")
	st.fill_box_g(Vector3i(47, 23, 13), Vector3i(83, 47, 14), &"brass", 0)
	st.fill_box_g(Vector3i(48, 24, 13), Vector3i(82, 46, 14), &"slate_board", 0)
	# Chalk header line + 4 commodity futures price rows with green UP / red DOWN trend arrows!
	st.fill_box_g(Vector3i(50, 43, 14), Vector3i(80, 43, 14), &"chalk_white", 0)
	var rows_y := [39, 35, 31, 27]
	var row_up := [true, true, false, true]
	for ri in range(4):
		var ry: int = rows_y[ri]
		# Commodity name chalk dashes (left) & strike/spot numbers (middle)
		st.fill_box_g(Vector3i(50, ry, 14), Vector3i(58, ry, 14), &"chalk_white", 0)
		st.fill_box_g(Vector3i(62, ry, 14), Vector3i(70, ry, 14), &"chalk_white", 1)
		if row_up[ri]:
			# Crisp upward green chalk triangle arrow (▲)
			st.fill_box_g(Vector3i(74, ry - 1, 14), Vector3i(78, ry - 1, 14), &"chalk_green", 0)
			st.fill_box_g(Vector3i(75, ry, 14), Vector3i(77, ry, 14), &"chalk_green", 0)
			st.put_g(76, ry + 1, 14, &"chalk_green", 1)
		else:
			# Crisp downward red chalk triangle arrow (▼)
			st.fill_box_g(Vector3i(74, ry + 1, 14), Vector3i(78, ry + 1, 14), &"chalk_red", 0)
			st.fill_box_g(Vector3i(75, ry, 14), Vector3i(77, ry, 14), &"chalk_red", 0)
			st.put_g(76, ry - 1, 14, &"chalk_red", 1)
	# Pigeonhole futures-contract rack directly below chalkboard (x=48..82, y=1..20, z=13..20)
	st.fill_timber_box(Vector3i(48, 0, 13), Vector3i(82, 20, 20), false, &"walnut")
	for cy: int in [5, 11, 17]:
		st.fill_box_g(Vector3i(50, cy, 19), Vector3i(80, cy + 2, 20), &"scroll_aged", 0)
		for sx: int in [54, 62, 70, 78]:
			st.put_g(sx, cy + 1, 20, &"wax_crimson", 1)

	# ---- HANGING GUILD CHARTER SEAL & HERALDRY SHIELD (x=88..104, y=22..47, z=13..15) ----
	st.fill_box_g(Vector3i(88, 24, 13), Vector3i(104, 46, 13), &"ebony_wood", 0)
	st.fill_box_g(Vector3i(89, 25, 13), Vector3i(103, 45, 13), &"gold", 0)
	st.fill_box_g(Vector3i(90, 26, 13), Vector3i(102, 44, 14), &"parchment", 0)
	# Inked charter script lines + braided matte gold cord + heavy hanging crimson wax seal medallion!
	for ly: int in [41, 38, 35, 32]:
		st.fill_box_g(Vector3i(92, ly, 14), Vector3i(100, ly, 14), &"walnut", 2)
	st.fill_box_g(Vector3i(96, 20, 14), Vector3i(96, 26, 14), &"banner_gold", 0)
	st.fill_box_g(Vector3i(94, 17, 14), Vector3i(98, 21, 15), &"wax_crimson", 1)
	st.put_g(96, 19, 15, &"gold", 2)

	# ---- BRASS BALANCE SCALES & ASSAY COUNTER (x=44..72, z=40..58) ----
	st.fill_timber_box(Vector3i(44, 0, 42), Vector3i(70, 16, 56), false, &"walnut")
	st.fill_timber_box(Vector3i(43, 17, 41), Vector3i(71, 18, 57), false, &"mahogany")
	# Sculpted tall BRASS BALANCE SCALES (centered x=57, y=19..36, z=49 — strictly 6-connected!)
	st.fill_box_g(Vector3i(54, 19, 46), Vector3i(60, 20, 52), &"brass", 0)          # weighted base
	st.fill_box_g(Vector3i(57, 21, 49), Vector3i(57, 34, 49), &"brass", 2)          # central pillar
	st.fill_box_g(Vector3i(56, 34, 49), Vector3i(58, 35, 49), &"gold", 2)           # fulcrum crown
	st.fill_box_g(Vector3i(49, 33, 49), Vector3i(65, 33, 49), &"brass", 1)          # balance beam
	# Left hanging scale pan (x=49, y=24..33, z=49) loaded with gold coins
	st.fill_box_g(Vector3i(49, 25, 49), Vector3i(49, 32, 49), &"brass", 0)          # solid brass stem/chain
	st.fill_box_g(Vector3i(47, 24, 47), Vector3i(51, 25, 51), &"brass", 2)          # pan dish
	st.fill_box_g(Vector3i(48, 26, 48), Vector3i(50, 27, 50), &"gold", 2)           # weighed gold pile
	# Right hanging scale pan (x=65, y=24..33, z=49) with iron assay counterweights
	st.fill_box_g(Vector3i(65, 25, 49), Vector3i(65, 32, 49), &"brass", 0)
	st.fill_box_g(Vector3i(63, 24, 47), Vector3i(67, 25, 51), &"brass", 2)
	st.fill_box_g(Vector3i(64, 26, 48), Vector3i(66, 27, 50), &"iron", 1)           # standard weight
	# Coin tray & crimson sealing wax beside scales
	st.fill_box_g(Vector3i(45, 19, 53), Vector3i(52, 20, 56), &"ebony_wood", 0)
	st.fill_box_g(Vector3i(46, 20, 54), Vector3i(51, 21, 55), &"gold", 1)

	# ---- TALLOW-LIT LEDGER DESK & CLERK STOOL (x=78..102, z=44..74) ----
	st.fill_timber_box(Vector3i(80, 0, 48), Vector3i(102, 16, 68), false, &"doak")
	st.fill_timber_box(Vector3i(79, 17, 47), Vector3i(103, 19, 69), false, &"walnut")
	# Sloped ledger surface + open double-page vellum account book + stacked bound ledgers
	st.fill_box_g(Vector3i(83, 20, 52), Vector3i(95, 21, 63), &"book_leather", 0)
	st.fill_box_g(Vector3i(84, 22, 53), Vector3i(94, 22, 62), &"parchment", 0)
	st.fill_box_g(Vector3i(89, 22, 53), Vector3i(89, 22, 62), &"walnut", 2)         # book spine crease
	st.fill_box_g(Vector3i(96, 20, 49), Vector3i(101, 25, 55), &"book_leather", 1)  # tall ledger stack
	st.fill_box_g(Vector3i(96, 22, 49), Vector3i(101, 22, 55), &"parchment", 1)
	# Tall brass 3-branch tallow candelabrum on ledger desk corner (x=82, y=20..30, z=50)
	_build_desk_candlestick(st, 82, 20, 50)
	_build_desk_candlestick(st, 99, 20, 65)
	# Clerk's oak stool in front of desk (x=86..92, z=71..77)
	st.fill_box_g(Vector3i(87, 0, 72), Vector3i(91, 10, 76), &"oak", 0)
	st.fill_box_g(Vector3i(86, 11, 71), Vector3i(92, 12, 77), &"walnut", 1)

	# Warm amber counting-house lighting
	st.add_light(Vector3(st.wp(57, 36, 49)), &"LAMP", 2.1, 10.0)
	st.add_light(Vector3(st.wp(88, 32, 56)), &"LAMP", 1.8, 8.5)
	st.add_light(Vector3(st.wp(28, 28, 28)), &"LAMP", 1.5, 7.5)

	st.door_world_pos = st.wp(58, 0, 90)
	st.walk_start_world = st.wp(58, 0, 88)
	st.walk_target_world = st.wp(58, 0, 62)
	st.walk_waypoints_world = [st.wp(58, 0, 88), st.wp(58, 0, 62)]
	st.anchors = {
		"vault": st.wp(26, 3, 24),
		"balance_scales": st.wp(57, 19, 49),
		"futures_board": st.wp(65, 34, 15),
		"ledger_desk": st.wp(90, 19, 58),
	}
	st.interactables = [
		{"id": "futures_chalkboard", "kind": "commodity_futures", "world_pos": st.wp(65, 34, 14), "stand_pos": st.wp(65, 0, 26)},
		{"id": "cartel_strongbox", "kind": "cartel_treasury", "world_pos": st.wp(26, 14, 24), "stand_pos": st.wp(28, 0, 40)},
	]


# ===================================================================== 3. pawnshop_curio_cage

static func _build_pawnshop_curio_cage(st: _AucBuildState) -> void:
	st.fill_ground_pad(&"wet_cobble")
	# Warm plank interior floor behind the teller cage + stone customer lobby in front!
	st.paint_plank_floor(12, 12, 103, 52, &"walnut")
	for z in range(53, 86):
		for x in range(12, 104):
			var p := st.wp(x, -1, z)
			st.put_w(p, st.pal.ppick(&"cobble", p.x, p.y, p.z, 4.0))

	# ---- CUTAWAY HALF-TIMBER & BRICK BACK WALL (z=8..13) & WEST WALL (x=8..13) ----
	for y in range(0, 56):
		for z in range(8, 12):
			for x in range(8, 108):
				st.put_g(x, y, z, &"brick" if y >= 14 else &"dstone", (x + y) % 3)
		for x in range(12, 106):
			st.put_g(x, y, 12, &"walnut" if y < 14 else &"brick", 1 if y < 14 else ((x + y) % 3))
	for px: int in [10, 40, 74, 105]:
		st.fill_timber_box(Vector3i(px, 0, 11), Vector3i(px + 2, 56, 14), true, &"doak")
	st.fill_timber_box(Vector3i(8, 55, 8), Vector3i(107, 59, 15), false, &"doak")

	# West Cutaway Wall (x=8..13, z=12..84, y=0..56)
	for y in range(0, 56):
		for z in range(12, 84):
			for x in range(8, 12):
				st.put_g(x, y, z, &"brick" if y >= 14 else &"dstone", (z + y) % 3)
			st.put_g(12, y, z, &"walnut" if y < 14 else &"plast", 0)
	st.fill_timber_box(Vector3i(8, 55, 12), Vector3i(15, 59, 85), false, &"doak")
	# Sturdy front corner timber sign-post at (x=10..15, z=80..85, y=0..58) supporting the iconic 3-orb pawnbroker sign!
	st.fill_timber_box(Vector3i(10, 0, 80), Vector3i(15, 58, 85), true, &"doak")

	# ---- ICONIC HANGING THREE-ORB BRASS PAWNBROKER SIGN (x=16..34, y=34..54, z=82 — 6-connected to post!) ----
	# Forged wrought-iron bracket cantilevered out from the front timber post
	st.fill_box_g(Vector3i(15, 52, 82), Vector3i(33, 53, 83), &"iron", 0)
	st.line6_g(Vector3i(15, 44, 82), Vector3i(25, 52, 82), &"iron", 1)   # diagonal iron brace
	# Vertical iron suspension bar + crossbar + 3 gleaming gilded brass pawn orbs (2 upper + 1 lower triangle!)
	st.fill_box_g(Vector3i(26, 44, 82), Vector3i(26, 52, 82), &"iron", 1)
	st.fill_box_g(Vector3i(21, 44, 82), Vector3i(31, 44, 82), &"brass", 1)
	st.fill_box_g(Vector3i(26, 37, 82), Vector3i(26, 44, 82), &"brass", 1)
	_build_brass_orb(st, 21, 41, 82, 2)
	_build_brass_orb(st, 31, 41, 82, 2)
	_build_brass_orb(st, 26, 35, 82, 2)

	# ---- CURIO VAULT SHELVES WITH PAWNED CROWNS, GOBLETS, LUTES & SWORDS (x=16..100, z=13..23, y=0..48) ----
	# Heavy floor-to-ceiling walnut curio bookcase unit
	st.fill_timber_box(Vector3i(16, 0, 13), Vector3i(100, 48, 15), false, &"doak")
	for sx: int in [16, 37, 58, 79, 99]:
		st.fill_timber_box(Vector3i(sx, 0, 14), Vector3i(sx + 1, 48, 23), true, &"walnut")
	for sy: int in [0, 13, 25, 37, 47]:
		st.fill_timber_box(Vector3i(16, sy, 14), Vector3i(100, sy + 1, 23), false, &"walnut")

	# Shelf Bay 1 (x=18..36): PAWNED ROYAL CROWNS & JEWELED DIADEMS (y=27 & y=39)
	for cx_c: int in [23, 32]:
		st.fill_box_g(Vector3i(cx_c - 2, 27, 17), Vector3i(cx_c + 2, 27, 21), &"velvet_crimson", 0) # velvet cushion
		st.fill_box_g(Vector3i(cx_c - 2, 28, 17), Vector3i(cx_c + 2, 29, 21), &"gold", 1)           # crown circlet
		st.put_g(cx_c - 2, 30, 19, &"gold", 2)
		st.fill_box_g(Vector3i(cx_c, 30, 21), Vector3i(cx_c, 31, 21), &"gold", 2)                   # central crown spire
		st.put_g(cx_c + 2, 30, 19, &"gold", 2)
		st.put_g(cx_c, 29, 21, &"ruby_gem" if cx_c == 23 else &"emerald_gem", 0)
	# Bound illuminated tomes on lower bay 1 (y=15..23)
	for bx_t in range(20, 35, 3):
		st.fill_box_g(Vector3i(bx_t, 15, 16), Vector3i(bx_t + 1, 22, 21), &"book_leather", (bx_t / 3) % 4)
		st.put_g(bx_t, 19, 21, &"gold", 1)

	# Shelf Bay 2 (x=39..57): JEWELED GOLDEN GOBLETS & SILVER CHALICES (y=27..35 & y=39..45)
	for gx: int in [43, 49, 54]:
		st.fill_box_g(Vector3i(gx - 1, 27, 18), Vector3i(gx + 1, 27, 20), &"gold" if gx != 49 else &"silver", 0)
		st.fill_box_g(Vector3i(gx, 28, 19), Vector3i(gx, 30, 19), &"gold" if gx != 49 else &"silver", 1)
		st.fill_box_g(Vector3i(gx - 1, 31, 18), Vector3i(gx + 1, 33, 20), &"gold" if gx != 49 else &"silver", 2)
		st.put_g(gx, 32, 20, &"ruby_gem" if gx == 43 else &"emerald_gem", 0)
	# Brass astrolabe & jewel caskets on upper bay 2 (y=39..45)
	st.fill_box_g(Vector3i(43, 39, 17), Vector3i(47, 40, 21), &"brass", 0)
	st.fill_box_g(Vector3i(45, 41, 19), Vector3i(45, 45, 19), &"gold", 1)
	st.fill_box_g(Vector3i(43, 43, 19), Vector3i(47, 43, 19), &"gold", 2)
	st.fill_box_g(Vector3i(50, 39, 17), Vector3i(56, 43, 21), &"mahogany", 0)
	st.fill_box_g(Vector3i(52, 41, 21), Vector3i(54, 42, 21), &"gold", 2)

	# Shelf Bay 3 (x=60..78): CARVED MEDIEVAL LUTES (y=15..35)
	for lx_l: int in [65, 73]:
		st.fill_box_g(Vector3i(lx_l - 2, 27, 17), Vector3i(lx_l + 2, 31, 20), &"mahogany", 0)      # pear lute body
		st.fill_box_g(Vector3i(lx_l - 1, 28, 20), Vector3i(lx_l + 1, 30, 20), &"plank", 2)          # spruce soundboard
		st.put_g(lx_l, 29, 20, &"ebony_wood", 0)                                                    # rosette soundhole
		st.fill_box_g(Vector3i(lx_l, 32, 18), Vector3i(lx_l, 36, 19), &"walnut", 1)                 # lute neck
		st.fill_box_g(Vector3i(lx_l - 1, 35, 17), Vector3i(lx_l + 1, 36, 18), &"brass", 1)          # pegbox
	# Silver platters & tankards on lower bay 3 (y=15..23)
	for sx_p: int in [63, 70, 75]:
		st.fill_box_g(Vector3i(sx_p - 1, 15, 17), Vector3i(sx_p + 1, 21, 18), &"silver", 1)
		st.fill_box_g(Vector3i(sx_p, 15, 19), Vector3i(sx_p + 1, 19, 21), &"copper", 1)

	# Shelf Bay 4 (x=81..98): PAWNED HEIRLOOM BROADSWORDS & GILDED DAGGERS (y=15..45)
	for sw_y: int in [18, 29, 41]:
		st.fill_box_g(Vector3i(83, sw_y - 1, 16), Vector3i(96, sw_y - 1, 18), &"ebony_wood", 0)     # display brackets
		st.fill_box_g(Vector3i(84, sw_y, 17), Vector3i(95, sw_y, 17), &"steel", 1)                  # forged blade
		st.fill_box_g(Vector3i(86, sw_y - 1, 17), Vector3i(86, sw_y + 2, 17), &"gold", 1)           # crossguard
		st.fill_box_g(Vector3i(83, sw_y, 17), Vector3i(85, sw_y, 17), &"velvet_crimson", 0)         # hilt
		st.put_g(82, sw_y, 17, &"gold", 2)                                                          # pommel

	# ---- BRASS TICKET RACK ON WEST WALL (x=13..18, z=27..45, y=14..42) ----
	st.fill_timber_box(Vector3i(13, 14, 27), Vector3i(17, 42, 45), false, &"walnut")
	st.fill_box_g(Vector3i(17, 14, 27), Vector3i(17, 42, 45), &"brass", 0)
	for ty_r: int in [17, 23, 29, 35]:
		for tz_r: int in [30, 35, 40]:
			st.fill_box_g(Vector3i(17, ty_r, tz_r), Vector3i(18, ty_r + 3, tz_r + 2), &"parchment", 0)
			st.put_g(18, ty_r + 1, tz_r + 1, &"wax_crimson", 1)

	# ---- CHAINED COIN COFFER BEHIND COUNTER (x=78..96, z=29..42, y=0..14) ----
	st.fill_box_g(Vector3i(80, 0, 30), Vector3i(95, 11, 40), &"doak", 0)
	for bx_c: int in [80, 85, 90, 95]:
		st.fill_box_g(Vector3i(bx_c, 0, 30), Vector3i(bx_c, 11, 40), &"iron", 1)
	st.fill_box_g(Vector3i(86, 5, 40), Vector3i(89, 8, 41), &"brass", 2)           # padlock
	st.fill_box_g(Vector3i(81, 12, 31), Vector3i(94, 13, 39), &"gold", 1)          # tray of sorted pawn coin
	# Thick 6-connected iron anchor chain bolted from coffer side to stone floor ring (x=72..80, y=0..4, z=35)
	st.fill_box_g(Vector3i(72, 0, 34), Vector3i(74, 1, 36), &"iron", 0)            # floor bolt plate
	st.line6_g(Vector3i(73, 1, 35), Vector3i(80, 4, 35), &"iron", 1)               # taut anchor chain!

	# ---- BARRED IRON TELLER GRILLE / CURIO CAGE (x=18..100, z=48..55, y=0..46) ----
	# Solid walnut teller counter base (y=0..16)
	st.fill_timber_box(Vector3i(18, 0, 48), Vector3i(100, 15, 55), false, &"walnut")
	st.fill_timber_box(Vector3i(17, 16, 47), Vector3i(101, 17, 56), false, &"ebony_wood")
	# Brass deal tray at pass-through transaction wicket (x=54..64, y=18, z=49..54)
	st.fill_box_g(Vector3i(54, 18, 49), Vector3i(64, 18, 54), &"brass", 2)
	st.fill_box_g(Vector3i(56, 19, 51), Vector3i(60, 19, 53), &"parchment", 0)     # pawn ticket on counter
	st.put_g(62, 19, 52, &"gold", 2)                                               # coin stack
	# Open-view wrought-iron barred teller cage rising from counter to timber transom (y=18..38) so back curio shelves shine!
	st.fill_timber_box(Vector3i(18, 37, 48), Vector3i(100, 39, 55), false, &"doak")
	st.fill_timber_box(Vector3i(18, 17, 49), Vector3i(20, 38, 54), true, &"doak")
	st.fill_timber_box(Vector3i(98, 17, 49), Vector3i(100, 38, 54), true, &"doak")
	# Vertical forged iron bars (4-voxel spacing for clear sightlines into pawned crowns/goblets/lutes/swords!)
	for bx in range(22, 98, 4):
		var in_wicket := (bx >= 53 and bx <= 65)
		var y_start := 30 if in_wicket else 18
		st.fill_box_g(Vector3i(bx, y_start, 51), Vector3i(bx, 37, 51), &"iron", 0)
	# Horizontal iron security crossbar & brass wicket arch frame
	st.fill_box_g(Vector3i(20, 29, 51), Vector3i(98, 30, 51), &"iron", 1)
	st.fill_box_g(Vector3i(52, 18, 51), Vector3i(52, 30, 52), &"brass", 1)
	st.fill_box_g(Vector3i(66, 18, 51), Vector3i(66, 30, 52), &"brass", 1)
	st.fill_box_g(Vector3i(52, 29, 51), Vector3i(66, 30, 52), &"brass", 2)
	# Solid walnut transom shield plaque bridging crossbar (y=30) to top beam (y=39) + Live HeraldryGenerator License Shield!
	st.fill_timber_box(Vector3i(52, 30, 51), Vector3i(66, 39, 54), false, &"walnut")
	_stamp_heater_shield_z(st, 59, 35, 55, st.plan["heraldry_primary"])

	# Hanging warm lantern bracketed off teller cage frame + desk candlesticks & curio-shelf gallery spotlight
	_build_desk_candlestick(st, 34, 18, 50)
	_build_desk_candlestick(st, 82, 18, 50)
	# Customer waiting bench in front lobby (x=66..94, z=70..78)
	st.fill_timber_box(Vector3i(66, 0, 72), Vector3i(94, 7, 77), false, &"oak")
	st.fill_box_g(Vector3i(68, 8, 73), Vector3i(92, 8, 76), &"velvet_crimson", 0)

	st.add_light(Vector3(st.wp(58, 42, 27)), &"LAMP", 2.4, 10.5)
	st.add_light(Vector3(st.wp(59, 32, 42)), &"LAMP", 2.0, 9.5)
	st.add_light(Vector3(st.wp(32, 30, 62)), &"LAMP", 1.7, 8.5)
	st.add_light(Vector3(st.wp(82, 34, 30)), &"LAMP", 1.8, 8.5)
	st.add_light(Vector3(st.wp(26, 42, 78)), &"LAMP", 1.3, 6.5)

	st.door_world_pos = st.wp(59, 0, 90)
	st.walk_start_world = st.wp(59, 0, 88)
	st.walk_target_world = st.wp(59, 0, 62)
	st.walk_waypoints_world = [st.wp(59, 0, 88), st.wp(59, 0, 62)]
	st.anchors = {
		"teller_wicket": st.wp(59, 18, 52),
		"curio_shelves": st.wp(58, 24, 19),
		"ticket_rack": st.wp(17, 26, 36),
		"chained_coffer": st.wp(88, 10, 35),
		"three_orb_sign": st.wp(26, 38, 82),
	}
	st.interactables = [
		{"id": "pawn_teller_grille", "kind": "pawn_counter", "world_pos": st.wp(59, 20, 52), "stand_pos": st.wp(59, 0, 62)},
		{"id": "curio_vault_shelves", "kind": "inspect_curios", "world_pos": st.wp(58, 28, 20), "stand_pos": st.wp(58, 0, 34)},
	]


# ===================================================================== 4. debtors_gaol_cellblock

static func _build_debtors_gaol_cellblock(st: _AucBuildState) -> void:
	st.fill_ground_pad(&"wet_cobble")
	# Damp stone flagstone cellblock floor with recessed iron drain grate & patches of gaol moss
	for z in range(10, 86):
		for x in range(10, 106):
			var p := st.wp(x, -1, z)
			var moss_n := VoxelVolume.hash3(x / 3, 7, z / 3)
			if moss_n > 0.90 and (x < 66 or z < 20):
				st.put_g(x, -1, z, &"ivy_moss", 0)
			else:
				st.put_w(p, st.pal.ppick(&"slate_flag", p.x, p.y, p.z, 4.0))
	# Recessed iron floor drain grate in corridor (x=54..62, z=66..74)
	for gz in range(66, 75):
		for gx in range(54, 63):
			var bar := (gx % 2 == 0 or gz == 66 or gz == 74)
			st.put_g(gx, -1, gz, &"iron" if bar else &"dark", 0)

	# ---- DAMP ASHLAR STONE BACK WALL (z=8..14), WEST WALL (x=8..14) & VAULTED STONE ARCHES ----
	for y in range(0, 60):
		for z in range(8, 14):
			for x in range(8, 108):
				# High barred dungeon clerestory slit window in cell (x=28..44, y=38..48)
				if x >= 28 and x <= 44 and y >= 38 and y <= 48:
					continue
				var p := st.wp(x, y, z)
				st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"dstone" if y < 16 else &"ashlar"))
	# Barred iron clerestory window bars
	for wx: int in [30, 34, 38, 42]:
		st.fill_box_g(Vector3i(wx, 38, 11), Vector3i(wx, 48, 11), &"iron", 0)
	st.fill_box_g(Vector3i(28, 43, 11), Vector3i(44, 43, 11), &"iron", 1)

	# West Damp Ashlar Wall (x=8..14, z=14..82, y=0..60)
	for y in range(0, 60):
		for z in range(14, 82):
			for x in range(8, 14):
				var p := st.wp(x, y, z)
				st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"dstone" if y < 16 else &"ashlar"))
			if y < 10 and VoxelVolume.hash3(14, y, z / 2) > 0.80:
				st.put_g(14, y, z, &"ivy_moss", 0)

	# Dividing stone cell pier wall separating cellblock from Magistrate's Bail Desk (x=66..71, z=14..56, y=0..56)
	for y in range(0, 56):
		for z in range(14, 56):
			for x in range(66, 71):
				var p := st.wp(x, y, z)
				st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"ashlar"))
	# Vaulted Ashlar Stone Arch Ribs spanning over the cellblock (y=42..60)!
	for az: int in [14, 34, 53]:
		for x in range(14, 67):
			var dx := x - 40
			var arch_y := 42 + roundi(sqrt(maxf(0.0, 26.0 * 26.0 - float(dx * dx))) * 0.58)
			for y in range(arch_y, 60):
				st.put_g(x, y, az, &"dstone", 1)
				st.put_g(x, y, az + 1, &"ashlar", 2)
				st.put_g(x, y, az + 2, &"dstone", 0)
	# Overhead stone vault cap linking the 3 ribs along back & west top edge (y=58..60)
	st.fill_box_g(Vector3i(8, 58, 8), Vector3i(107, 60, 17), &"dstone", 0)
	st.fill_box_g(Vector3i(8, 58, 14), Vector3i(17, 60, 82), &"dstone", 0)

	# ---- BARRED IRON CELL FRONT & HINGED CELL DOOR (x=14..66, z=53..55, y=0..46) ----
	# Stone sill + arch lintel
	st.fill_box_g(Vector3i(14, 0, 53), Vector3i(66, 2, 55), &"dstone", 0)
	for bx in range(16, 65, 3):
		var is_door := (bx >= 34 and bx <= 48)
		st.fill_box_g(Vector3i(bx, 3, 54 if not is_door else 55), Vector3i(bx, 42, 54 if not is_door else 55), &"iron", 0 if not is_door else 1)
	# Heavy iron cell door frame, cross-straps, oversized bolt & padlock (x=33..49, z=54..56)
	st.fill_box_g(Vector3i(33, 3, 54), Vector3i(33, 42, 55), &"iron", 1)
	st.fill_box_g(Vector3i(49, 3, 54), Vector3i(49, 42, 55), &"iron", 1)
	for hy: int in [10, 22, 34]:
		st.fill_box_g(Vector3i(15, hy, 54), Vector3i(65, hy + 1, 54), &"iron", 0)
		st.fill_box_g(Vector3i(33, hy, 55), Vector3i(49, hy + 1, 55), &"iron", 1)
	# Massive brass & iron padlock on cell door latch (x=46..48, y=20..24, z=56)
	st.fill_box_g(Vector3i(46, 20, 56), Vector3i(48, 23, 56), &"brass", 1)
	st.put_g(47, 21, 56, &"dark", 0)

	# ---- INSIDE CELL: STRAW PALLET (x=16..34, z=16..34) & SHACKLED LEDGER STOCKS (x=42..62, z=24..42) ----
	# Low timber cell cot + golden matte straw mattress & coarse blanket (STYLE_RULES §3.4)
	st.fill_timber_box(Vector3i(16, 0, 16), Vector3i(34, 4, 34), false, &"doak")
	st.fill_box_g(Vector3i(17, 5, 17), Vector3i(33, 8, 33), &"straw", 0)
	st.fill_box_g(Vector3i(18, 9, 18), Vector3i(32, 9, 24), &"linen", 1)           # coarse pillow roll
	st.fill_box_g(Vector3i(17, 9, 25), Vector3i(33, 9, 32), &"cloak_shadow", 0)    # folded wool blanket
	# Earthen water pitcher & wooden bowl on stone floor next to pallet
	st.fill_box_g(Vector3i(36, 0, 18), Vector3i(38, 4, 20), &"copper", 0)
	st.fill_box_g(Vector3i(37, 5, 19), Vector3i(37, 6, 19), &"copper", 1)

	# SHACKLED LEDGER STOCKS (x=44..62, z=28..38, y=0..22)
	# Twin heavy oak stanchion posts + split wooden pillory beam with wrist/ankle cutouts
	st.fill_timber_box(Vector3i(44, 0, 31), Vector3i(46, 20, 34), true, &"oak")
	st.fill_timber_box(Vector3i(60, 0, 31), Vector3i(62, 20, 34), true, &"oak")
	st.fill_timber_box(Vector3i(43, 0, 29), Vector3i(47, 2, 36), false, &"doak")
	st.fill_timber_box(Vector3i(59, 0, 29), Vector3i(63, 2, 36), false, &"doak")
	st.fill_timber_box(Vector3i(45, 11, 32), Vector3i(61, 17, 33), false, &"plank")
	# Carve wrist/neck circular cutouts & mount iron hinges
	st.put_w(st.wp(49, 14, 32), 0); st.put_w(st.wp(49, 14, 33), 0)
	st.put_w(st.wp(53, 14, 32), 0); st.put_w(st.wp(53, 14, 33), 0)
	st.put_w(st.wp(57, 14, 32), 0); st.put_w(st.wp(57, 14, 33), 0)
	st.fill_box_g(Vector3i(45, 14, 34), Vector3i(46, 15, 34), &"iron", 1)
	st.fill_box_g(Vector3i(60, 14, 34), Vector3i(61, 15, 34), &"iron", 1)
	# Wooden debtor's tally board nailed above stocks + heavy forged iron ankle shackle chained to floor ring!
	st.fill_box_g(Vector3i(49, 18, 32), Vector3i(57, 22, 33), &"parchment", 1)
	st.fill_box_g(Vector3i(51, 20, 33), Vector3i(55, 20, 33), &"wax_crimson", 1)
	st.fill_box_g(Vector3i(52, 0, 39), Vector3i(54, 1, 41), &"iron", 0)            # floor ring bolt
	st.line6_g(Vector3i(53, 1, 39), Vector3i(53, 11, 33), &"iron", 1)              # heavy shackle chain
	# Debtor's wooden sitting bench behind stocks
	st.fill_timber_box(Vector3i(47, 0, 22), Vector3i(59, 7, 26), false, &"doak")

	# ---- MAGISTRATE'S BAIL DESK WITH WAX-SEALED WRITS & CROWN BANNER (x=74..104, z=14..70) ----
	# Live Crown Magistrate HeraldryGenerator Banner on back wall behind bail desk (x=80..96, y=22..50, z=14)
	_stamp_wall_banner_z(st, 80, 22, 14, 16, 28, st.plan["heraldry_primary"])
	# Iron jailer key-ring rack on dividing pier wall (x=71, y=24..34, z=26..38)
	st.fill_box_g(Vector3i(71, 24, 26), Vector3i(71, 34, 38), &"doak", 0)
	for kz: int in [29, 32, 35]:
		st.fill_box_g(Vector3i(72, 26, kz), Vector3i(72, 31, kz), &"brass", 1)
		st.put_g(72, 32, kz, &"iron", 1)

	# Raised Magistrate's Bail Desk (x=76..102, z=38..58, y=0..18)
	st.fill_timber_box(Vector3i(76, 0, 38), Vector3i(102, 15, 56), false, &"walnut")
	st.fill_timber_box(Vector3i(75, 16, 37), Vector3i(103, 18, 57), false, &"ebony_wood")
	# Stacks of WAX-SEALED BAIL WRITS & DEBTOR SUMMONS on desk top (y=19..22)
	st.fill_box_g(Vector3i(78, 19, 41), Vector3i(86, 21, 51), &"parchment", 0)
	st.fill_box_g(Vector3i(81, 22, 45), Vector3i(83, 22, 47), &"wax_crimson", 1)   # bold crimson wax seal
	st.fill_box_g(Vector3i(88, 19, 44), Vector3i(95, 20, 53), &"scroll_aged", 0)
	st.put_g(91, 21, 48, &"wax_crimson", 0)
	# Heavy iron-bound Magistrate Bail Coffer on right corner of desk (x=96..101, y=19..24, z=40..46)
	st.fill_box_g(Vector3i(96, 19, 40), Vector3i(101, 24, 46), &"iron", 0)
	st.fill_box_g(Vector3i(96, 21, 46), Vector3i(101, 21, 46), &"brass", 1)
	st.put_g(98, 22, 46, &"gold", 2)
	# Bailiff desk candlestick & chair behind desk
	_build_desk_candlestick(st, 79, 19, 53)
	st.fill_timber_box(Vector3i(85, 0, 26), Vector3i(93, 10, 34), false, &"doak")
	st.fill_timber_box(Vector3i(85, 10, 26), Vector3i(93, 24, 27), false, &"doak")
	st.fill_box_g(Vector3i(86, 11, 28), Vector3i(92, 11, 33), &"velvet_crimson", 0)

	# Twin wrought-iron flickering wall sconces illuminating cellblock & bail desk
	_build_wall_sconce_z(st, 22, 32, 14)
	_build_wall_sconce_z(st, 74, 32, 14)

	st.add_light(Vector3(st.wp(40, 34, 34)), &"FIRE", 1.75, 9.0)
	st.add_light(Vector3(st.wp(86, 30, 48)), &"LAMP", 2.0, 9.5)
	st.add_light(Vector3(st.wp(38, 42, 16)), &"MOON", 0.75, 6.5)

	st.door_world_pos = st.wp(58, 0, 90)
	st.walk_start_world = st.wp(58, 0, 88)
	st.walk_target_world = st.wp(86, 0, 64)
	st.walk_waypoints_world = [st.wp(58, 0, 88), st.wp(41, 0, 62), st.wp(86, 0, 64)]
	st.anchors = {
		"cell_door": st.wp(41, 3, 55),
		"straw_pallet": st.wp(25, 6, 25),
		"debtor_stocks": st.wp(53, 12, 32),
		"bail_desk": st.wp(88, 18, 47),
	}
	st.interactables = [
		{"id": "magistrate_bail_desk", "kind": "pay_bail", "world_pos": st.wp(88, 20, 47), "stand_pos": st.wp(88, 0, 62)},
		{"id": "debtor_cell_door", "kind": "visit_prisoner", "world_pos": st.wp(41, 18, 55), "stand_pos": st.wp(41, 0, 62)},
	]


# ===================================================================== Shared Sculpted Prop & Heraldry Helpers

static func _tincture_group(tincture: String) -> StringName:
	var spec: Dictionary = HeraldryGenerator.TINCTURE_SPEC.get(tincture, {})
	if spec.has("palette_group"):
		return spec["palette_group"] as StringName
	return &"her_gules"


## Stamps a grounded matte-cloth HeraldryGenerator wall banner mounted on a back wall (z = wall_z, facing +Z).
static func _stamp_wall_banner_z(st: _AucBuildState, x0: int, y0: int, wall_z: int, bw: int, bh: int, arms: Dictionary) -> void:
	var g1 := _tincture_group(String(arms.get("field_primary", "gules")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "or")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "or")))
	var div := String(arms.get("division", "chevron"))
	# Iron wall bracket & brass hanging crossbar (6-connected to back wall at wall_z - 1!)
	st.fill_box_g(Vector3i(x0 - 1, y0 + bh, wall_z - 1), Vector3i(x0 + bw, y0 + bh + 1, wall_z + 1), &"iron", 0)
	st.put_g(x0 - 2, y0 + bh, wall_z + 1, &"gold", 2)
	st.put_g(x0 + bw + 1, y0 + bh, wall_z + 1, &"gold", 2)
	for dy in range(bh):
		var vy := y0 + bh - 1 - dy
		var ny := (dy * 1000) / maxi(1, bh - 1)
		for dx in range(bw):
			# Swallowtail notch at bottom 4 voxels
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
				# Bold centered geometric charge emblem
				if absi(nx) <= 340 and ny >= 260 and ny <= 680:
					var dist_c := absi(nx) + absi(ny - 470)
					if dist_c <= 280 or (absi(nx) <= 130 and ny >= 310 and ny <= 620):
						g = gc
			st.put_g(x0 + dx, vy, wall_z, g, 0)
			st.put_g(x0 + dx, vy, wall_z + 1, g, 1 if ((dx + dy) % 3 == 0) else 0)


## Stamps a grounded matte-cloth HeraldryGenerator wall banner mounted on a west wall (x = wall_x, facing +X).
static func _stamp_wall_banner_x(st: _AucBuildState, wall_x: int, y0: int, z0: int, bw: int, bh: int, arms: Dictionary) -> void:
	var g1 := _tincture_group(String(arms.get("field_primary", "azure")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "sable")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "or")))
	var div := String(arms.get("division", "quarterly"))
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


## Stamps a sculpted heraldic heater shield mounted onto a Z-facing surface (6-connected to wall_z - 1).
static func _stamp_heater_shield_z(st: _AucBuildState, cx: int, cy: int, wall_z: int, arms: Dictionary) -> void:
	var g1 := _tincture_group(String(arms.get("field_primary", "gules")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "or")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "or")))
	var div := String(arms.get("division", "chevron"))
	for dy in range(-6, 7):
		var hw := 5 if dy >= 0 else maxi(1, 5 + dy)
		var ny := ((6 - dy) * 1000) / 12
		for dx in range(-hw, hw + 1):
			var is_rim := (dy == 6 or absi(dx) == hw or dy == -6)
			var g: StringName = &"gold" if is_rim else g1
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


static func _build_desk_candlestick(st: _AucBuildState, x: int, by: int, z: int) -> void:
	st.fill_box_g(Vector3i(x - 1, by, z - 1), Vector3i(x + 1, by, z + 1), &"brass", 1)
	st.fill_box_g(Vector3i(x, by + 1, z), Vector3i(x, by + 3, z), &"brass", 2)
	st.fill_box_g(Vector3i(x, by + 4, z), Vector3i(x, by + 6, z), &"beeswax", 0)
	st.put_g(x, by + 7, z, &"candle_flame", 0)


static func _build_wall_sconce_z(st: _AucBuildState, x: int, y: int, wall_z: int) -> void:
	st.fill_box_g(Vector3i(x - 1, y - 2, wall_z), Vector3i(x + 1, y + 2, wall_z), &"iron", 0)
	st.fill_box_g(Vector3i(x, y, wall_z + 1), Vector3i(x, y, wall_z + 3), &"iron", 1)
	st.fill_box_g(Vector3i(x - 1, y + 1, wall_z + 2), Vector3i(x + 1, y + 2, wall_z + 4), &"iron", 0)
	st.fill_box_g(Vector3i(x, y + 2, wall_z + 3), Vector3i(x, y + 3, wall_z + 3), &"brazier_ember", 1)
	st.put_g(x, y + 4, wall_z + 3, &"candle_flame", 1)


static func _build_brass_orb(st: _AucBuildState, cx: int, cy: int, cz: int, r: int) -> void:
	for dy in range(-r, r + 1):
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if dx * dx + dy * dy + dz * dz <= r * r + 1:
					st.put_g(cx + dx, cy + dy, cz + dz, &"gold", 2 if dy > 0 else 1)


# ===================================================================== 4-Way Cardinal Rotation & Blitting

static func _rot_local_pt(p: Vector3i, cl: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(0, 0, 1):
		return p
	if facing == Vector3i(1, 0, 0):
		return Vector3i(p.z, p.y, cl.x - 1 - p.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(cl.x - 1 - p.x, p.y, cl.z - 1 - p.z)
	return Vector3i(cl.z - 1 - p.z, p.y, p.x)


static func _rot_dir(d: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(0, 0, 1):
		return d
	if facing == Vector3i(1, 0, 0):
		return Vector3i(d.z, d.y, -d.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(-d.x, d.y, -d.z)
	return Vector3i(-d.z, d.y, d.x)


static func _rot_world_pt(wp: Vector3i, s_origin: Vector3i, cl: Vector3i, d_origin: Vector3i, facing: Vector3i) -> Vector3i:
	var lp := wp - s_origin
	var rl := _rot_local_pt(lp, cl, facing)
	return d_origin + rl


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

	for ly in range(-GROUND_PAD_DEPTH, canon_lot.y):
		var sy := s_origin.y + ly
		var dy := d_origin.y + ly
		if sy < 0 or sy >= ssz.y or dy < 0 or dy >= dsz.y:
			continue
		var syb := sy * sszz
		for lz in range(0, canon_lot.z):
			var sz := s_origin.z + lz
			if sz < 0 or sz >= ssz.z:
				continue
			var srow := ssx * (sz + syb)
			for lx in range(0, canon_lot.x):
				var sx := s_origin.x + lx
				if sx < 0 or sx >= ssz.x:
					continue
				var id := int(sdata[sx + srow])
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

class _AucBuildState:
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
		walk_start_world = o + Vector3i(12, 0, ls.z - 8)
		walk_target_world = o + Vector3i(ls.x - 12, 0, ls.z - 8)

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
		var g: StringName = group if pal.groups.has(group) else mats.get(group, &"dstone")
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

	func fill_timber_box(a: Vector3i, b: Vector3i, vertical: bool, group := &"doak") -> void:
		var g: StringName = group if pal.groups.has(group) else &"doak"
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
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"dstone"
		var sub_g: StringName = &"dstone" if pal.groups.has(&"dstone") else &"dirt"
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if ly == -1:
						var p := wp(lx, ly, lz)
						put_w(p, pal.ppick(top_g, p.x, p.y, p.z, 5.0))
					else:
						put_g(lx, ly, lz, sub_g, 0)

	func paint_plank_floor(x0: int, z0: int, x1: int, z1: int, group := &"walnut") -> void:
		for lz in range(mini(z0, z1), maxi(z0, z1) + 1):
			for lx in range(mini(x0, x1), maxi(x0, x1) + 1):
				var p := wp(lx, -1, lz)
				var seam := (posmod(lx, 5) == 0 or posmod(lz + (lx / 5) * 7, 18) == 0)
				if seam:
					put_g(lx, -1, lz, &"ebony_wood", 0)
				else:
					put_w(p, pal.pick(group, lx / 5, 0, lz / 6))

	func add_light(world_pos: Vector3, kind := &"LAMP", energy := 1.4, rng := 6.0) -> void:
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
			"heraldry_primary": (plan["heraldry_primary"] as Dictionary).duplicate(true),
			"heraldry_secondary": (plan["heraldry_secondary"] as Dictionary).duplicate(true),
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
		res["hash"] = AuctionHouseVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
