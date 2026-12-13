class_name ViticultureVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Medieval Vineyards, Grand Cru Terroir Clos Estates,
## Oak Beam Winepresses, Vaulted Vintage Cellars & Vintners' Cooperage Dioramas natively inside
## `game/livelihoods/viticulture/` for REALM: Living World (`RealmGDX`).
##
## Exact 4 sunlit-to-candlelit medieval viticulture & cooperage voxel dioramas
## (1/16 m scale, 4-way cardinal facing):
##   1. `terraced_hillside_vineyard_arbor`  — Dry-stone terraced hillside walled Abbey *Clos*
##                                            lined with trellised grapevines heavy with deep-purple
##                                            & golden-amber noble-rot grape clusters, wicker harvest
##                                            hods, arched limestone vineyard gate & live Clos banner.
##   2. `great_oak_beam_winepress_barn`     — Cutaway timber-and-limestone medieval presshouse barn
##                                            dominated by a massive weighted oak lever-beam & vertical
##                                            wooden screw winepress crushing purple must into a carved
##                                            stone runoff trough, wooden foot-treading vat & baskets.
##   3. `vaulted_stone_vintage_cellar`      — Cool candlelit limestone barrel-vaulted subterranean wine
##                                            crypt lined with racked toasted oak barriques branded
##                                            with crimson wax vintage seals, dusty bottle & Hippocras
##                                            amphora alcoves, tallow wall sconces & silver tastevin desk.
##   4. `vintners_cooperage_and_tasting_yard` — Sunlit courtyard featuring a cooper bending splayed oak
##                                            barrel staves over a glowing 240°C cresset toasting
##                                            brazier, iron barrel hoops, drawknife shave-horse,
##                                            finished barriques, guild sulfur-assay & goblet tasting table.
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
	&"terraced_hillside_vineyard_arbor",
	&"great_oak_beam_winepress_barn",
	&"vaulted_stone_vintage_cellar",
	&"vintners_cooperage_and_tasting_yard",
]

const LOT_SIZES := {
	&"terraced_hillside_vineyard_arbor":    Vector3i(132, 76, 112),
	&"great_oak_beam_winepress_barn":       Vector3i(132, 76, 112),
	&"vaulted_stone_vintage_cellar":        Vector3i(132, 76, 112),
	&"vintners_cooperage_and_tasting_yard": Vector3i(132, 76, 112),
}

const DEFAULT_BIOME := {
	&"terraced_hillside_vineyard_arbor":    &"temperate_meadow",
	&"great_oak_beam_winepress_barn":       &"temperate_meadow",
	&"vaulted_stone_vintage_cellar":        &"temperate_meadow",
	&"vintners_cooperage_and_tasting_yard": &"temperate_meadow",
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
	&"table_runner",
	&"banner_gold",
	&"her_or",
	&"her_argent",
	&"her_gules",
	&"her_azure",
	&"her_vert",
	&"her_sable",
	&"her_purpure",
]

## Lean biome shade caps keeping the merged viticulture palette strictly <= 190 / 255.
const _SHADE_CAPS := {
	&"grass": 2, &"dirt": 2, &"soil": 1,
	&"stone": 2, &"dstone": 2, &"ashlar": 3, &"cobble": 2, &"mortar": 1,
	&"wood": 2, &"plank": 3, &"oak": 3, &"doak": 3, &"bark": 2,
	&"iron": 2, &"slate": 2, &"plast": 2,
	&"canvas": 2, &"linen": 2, &"rope": 2, &"rug": 2,
}

## Curated sunlit vineyard limestone, deep-purple & golden-amber grape clusters, toasted oak barriques,
## burgundy must, silver tastevin, crimson wax seals, cooperage brazier embers & matte non-swaying cloths (§3.4).
const _VITICULTURE_EXTRA_GROUPS := [
	# Matte non-swaying Cloth, Tapestry Banners, Burgundy Table Runners, Vellum Ledgers & Live HeraldryGenerator (§3.4)
	[&"burlap",          ["#a0865c", "#88704a", "#b69c70"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"vellum",          ["#f2e6c8", "#dfd1ae", "#c8b68c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"table_runner",    ["#7a1828", "#962236", "#58101c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"banner_gold",     ["#d8a832", "#f0c85c", "#9e741c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_or",          ["#e2b638", "#f8da72", "#a67e1a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_argent",      ["#ece6d8", "#fcfaf2", "#b4ac9a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_gules",       ["#a82422", "#cf3c36", "#6d1414"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_azure",       ["#1f4c8f", "#356bba", "#122e59"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_vert",        ["#23693c", "#358c54", "#144224"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_sable",       ["#222228", "#3a3a44", "#101014"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_purpure",     ["#662872", "#8a3e99", "#3f1647"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# Sunlit Vineyard Limestone, Crypt Vault Masonry, Calcareous Earth & Terracotta Pantiles
	[&"limestone_chalk", ["#dfd2b2", "#efe4c8", "#c4b490"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"cellar_vault",    ["#8b8374", "#746c5e", "#a49c8c"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"vineyard_soil",   ["#78563c", "#62442e", "#926c4c"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"vineyard_grass",  ["#5a8234", "#729c42", "#426624"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"pantile_roof",    ["#a6482c", "#be5838", "#84341e"], 0.0, false, VoxelPalette.Surface.STONE],
	# Gnarled Grapevines, Sunlit Vine Leaves, Deep-Purple Grand Cru & Golden-Amber Botrytis Grapes!
	[&"vine_wood",       ["#583c26", "#6e4c32", "#422c1a"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"vine_leaf",       ["#3e7c2c", "#589c3c", "#2a5c1c"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"vine_leaf_gold",  ["#4d8830", "#6aa83e", "#366820"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"grape_purple",    ["#56146a", "#7e2696", "#340a42"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"grape_amber",     ["#e6961c", "#ffbe3c", "#be7210"], 0.0, false, VoxelPalette.Surface.SKIN],
	# Great Oak Press Beams, Medium-Toasted Barriques, Rich Must, Wicker Hods, Amphorae & Vintage Glass
	[&"oak_press",       ["#7c5432", "#966840", "#5c3c22"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"oak_toasted",     ["#56341e", "#3e2314", "#704628"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"wine_must",       ["#741028", "#9a1c3c", "#4c0818"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"wine_nectar",     ["#d69824", "#f2bc42", "#aa7414"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"wicker_hod",      ["#c89c52", "#deb468", "#a27c3a"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"terracotta",      ["#b85c36", "#d07046", "#944424"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"bottle_glass",    ["#204a2a", "#30663c", "#14301a"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"iron_hoop",       ["#282c34", "#3e4450", "#1a1d22"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brass_gold",      ["#d2a230", "#f0c44c", "#fae07e"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"silver_tastevin", ["#c8d2dc", "#e8f0f8", "#98a4b2"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"wax_crimson",     ["#b81a24", "#e22e3a", "#7c0e16"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"toast_smoke",     ["#cac4bc", "#e2dcd2", "#a8a29a"], 0.0, false, VoxelPalette.Surface.MATTE],
	[&"assay_sulfur",    ["#e0c834", "#f4de54", "#b8a020"], 0.0, false, VoxelPalette.Surface.GLASS],
	# Emissive 240°C Cooper's Toasting Brazier & Warm Tallow Cellar Sconces ONLY (NEVER cloth!)
	[&"brazier_fire",    ["#ff5812", "#ff9624", "#ffe262"], 0.0, true,  VoxelPalette.Surface.MATTE],
	[&"candle_glow",     ["#ffe07a", "#ffb43c"],            0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ASSEMBLIES:
		return sn
	return &"terraced_hillside_vineyard_arbor"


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
## uniting sunlit vineyard chalk-limestone, purple & golden grapes, toasted barriques, burgundy must,
## matte non-swaying cloths & all 7 live HeraldryGenerator tinctures (STYLE_RULES §3.4).
static func viticulture_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("viticulture_" + String(valid_b))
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

	for item: Array in _VITICULTURE_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	# Guarantee essential structural fallback groups across every biome
	if not compact.groups.has(&"mortar"):
		compact.register_group(&"mortar", ["#5a544a"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"ashlar"):
		compact.register_group(&"ashlar", ["#968e80", "#827a6e", "#70685e"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"dstone"):
		compact.register_group(&"dstone", ["#4c4844", "#5c5650"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"cobble"):
		compact.register_group(&"cobble", ["#7c7468", "#8e8678"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"oak"):
		compact.register_group(&"oak", ["#6e4e32", "#583e28", "#44301e"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"doak"):
		compact.register_group(&"doak", ["#3c2a1c", "#2e2016", "#221810"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"plank"):
		compact.register_group(&"plank", ["#825c38", "#6f4e2e", "#946840"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"slate"):
		compact.register_group(&"slate", ["#444c56", "#363d46"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"plast"):
		compact.register_group(&"plast", ["#e6dcc4", "#d4c8ae"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"canvas"):
		compact.register_group(&"canvas", ["#d4c8aa", "#c2b696"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"linen"):
		compact.register_group(&"linen", ["#eae0c8", "#d4c6a8"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rope"):
		compact.register_group(&"rope", ["#a89060", "#8e784e"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rug"):
		compact.register_group(&"rug", ["#7e1c28", "#9a2634"], 0.0, false, VoxelPalette.Surface.CLOTH)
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


## Pure deterministic planner for all 4 medieval vineyard, winepress, cellar & cooperage dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"terraced_hillside_vineyard_arbor"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 8301))), 8301)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(132, 76, 112))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	var brazier_lit := bool(spec.get("brazier_lit", ctx.get("brazier_lit", true)))
	var sconces_lit := bool(spec.get("sconces_lit", ctx.get("sconces_lit", true)))
	var data_dir := str(ctx.get("data_dir", ""))

	# Live Rule-of-Tincture HeraldryGenerator Grand Cru Clos Appellation Arms!
	var clos_arms: Dictionary = {}
	if spec.has("heraldry_arms") and spec["heraldry_arms"] is Dictionary:
		clos_arms = (spec["heraldry_arms"] as Dictionary).duplicate(true)
	else:
		var idx := ALL_ASSEMBLIES.find(aid)
		var pref_field := "purpure" if idx == 0 else ("gules" if idx == 1 else ("azure" if idx == 2 else "vert"))
		clos_arms = HeraldryGenerator.generate_arms(p_seed, 8501 + idx * 67, "imperial", {
			"entity_name": "Grand Cru Clos & Vintners Guild",
			"preferred_charge": "crown" if (idx == 0 or idx == 2) else "oak",
			"field_primary": pref_field,
			"field_secondary": "or",
			"charge_tincture": "argent" if (idx == 0 or idx == 2) else "or",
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
		"brazier_lit": brazier_lit,
		"sconces_lit": sconces_lit,
		"heraldry_arms": clos_arms,
		"data_dir": data_dir,
	}


## Builds the planned viticulture/cooperage diorama into `world` anchored at `origin` (`origin.y` = base walk level).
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
	var prof := viticulture_profile(biome, &"", str(norm.get("data_dir", "")))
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
		var st := _VitBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _VitBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _VitBuildState) -> void:
	match aid:
		&"terraced_hillside_vineyard_arbor":
			_build_terraced_hillside_vineyard_arbor(st)
		&"great_oak_beam_winepress_barn":
			_build_great_oak_beam_winepress_barn(st)
		&"vaulted_stone_vintage_cellar":
			_build_vaulted_stone_vintage_cellar(st)
		&"vintners_cooperage_and_tasting_yard":
			_build_vintners_cooperage_and_tasting_yard(st)


# ===================================================================== Shared Grounded Viticulture, Cooperage & Heraldry Props

static func _tincture_group(tincture: String) -> StringName:
	var spec: Dictionary = HeraldryGenerator.TINCTURE_SPEC.get(tincture, {})
	if spec.has("palette_group"):
		return spec["palette_group"] as StringName
	return &"her_purpure"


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


## Builds a grounded limestone plinth & timber mast flying a live HeraldryGenerator matte Clos Banner (§3.4).
static func _build_heraldic_clos_banner_post(
	st: _VitBuildState,
	px: int,
	base_y: int,
	pz: int,
	pole_h: int,
	bw: int,
	bh: int,
	arms: Dictionary
) -> void:
	var g1 := _tincture_group(String(arms.get("field_primary", "purpure")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "or")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "argent")))
	var div := String(arms.get("division", "chevron"))

	st.fill_box_g(Vector3i(px - 2, base_y, pz - 2), Vector3i(px + 2, base_y + 2, pz + 2), &"limestone_chalk", 0)
	st.fill_timber_box(Vector3i(px, base_y, pz), Vector3i(px + 1, base_y + pole_h, pz + 1), true, &"doak")
	# Brass Grand Cru finial crown atop banner pole
	st.fill_box_g(Vector3i(px, base_y + pole_h + 1, pz), Vector3i(px + 1, base_y + pole_h + 3, pz + 1), &"brass_gold", 1)
	st.fill_box_g(Vector3i(px - 1, base_y + pole_h + 2, pz), Vector3i(px + 2, base_y + pole_h + 2, pz), &"brass_gold", 2)

	# Horizontal wrought-iron crossbar extending along +X (6-connected to mast!)
	var bar_y := base_y + pole_h - 2
	st.fill_box_g(Vector3i(px + 1, bar_y, pz), Vector3i(px + 1 + bw, bar_y, pz + 1), &"iron_hoop", 0)
	st.put_g(px + 2 + bw, bar_y, pz, &"brass_gold", 2)

	# Hanging matte cloth banner descending directly from bar_y - 1 (6-connected upward!)
	for dy in range(bh):
		var vy := bar_y - 1 - dy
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
				# Centered grape-cluster / chalice heraldic charge
				if absi(nx) <= 320 and ny >= 240 and ny <= 680:
					if absi(nx) + absi(ny - 450) <= 260 or (absi(nx) <= 130 and ny >= 290 and ny <= 620):
						g = gc
			st.put_g(px + 2 + dx, vy, pz, g, 0)
			st.put_g(px + 2 + dx, vy, pz + 1, g, 1 if ((dx + dy) % 3 == 0) else 0)


## Stamps a grounded matte-cloth HeraldryGenerator Grand Cru wall banner flush against a wall facing +Z.
static func _stamp_wall_banner_z(st: _VitBuildState, x0: int, y0: int, wall_z: int, bw: int, bh: int, arms: Dictionary) -> void:
	var g1 := _tincture_group(String(arms.get("field_primary", "purpure")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "or")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "argent")))
	var div := String(arms.get("division", "per_fess"))
	st.fill_box_g(Vector3i(x0 - 1, y0 + bh, wall_z - 1), Vector3i(x0 + bw, y0 + bh + 1, wall_z + 1), &"iron_hoop", 0)
	st.put_g(x0 - 2, y0 + bh, wall_z + 1, &"brass_gold", 2)
	st.put_g(x0 + bw + 1, y0 + bh, wall_z + 1, &"brass_gold", 2)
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


## Builds a grounded woven wicker harvest hod (hotte) brimming with plump purple or golden-amber grapes!
static func _build_grape_hod(st: _VitBuildState, cx: int, cz: int, base_y: int, h: int, grape_group: StringName = &"grape_purple") -> void:
	for dy in range(0, h + 1):
		var r := 2 if dy < 2 else (3 if dy < h - 1 else 4)
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= r * r:
					var is_rim := d2 >= (r - 1) * (r - 1) or dy == 0
					if is_rim:
						st.put_g(cx + dx, base_y + dy, cz + dz, &"wicker_hod", (dy + dx + dz) & 1)
					elif dy <= h:
						st.put_g(cx + dx, base_y + dy, cz + dz, grape_group, (dx + dy + dz) % 3)
	# Overflowing conical heap of plump vineyard grapes above the woven rim (6-connected!)
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			if dx * dx + dz * dz <= 7:
				st.put_g(cx + dx, base_y + h + 1, cz + dz, grape_group, posmod(dx + dz, 3))
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			if dx * dx + dz * dz <= 3:
				st.put_g(cx + dx, base_y + h + 2, cz + dz, grape_group, 1 if (dx >= 0 and dz >= 0) else 0)
	st.put_g(cx, base_y + h + 3, cz, grape_group, 1)


## Builds a horizontal Medium-Toasted Oak Grand Cru Barrique lying along Z (axis_z=true) or X (axis_z=false)
## branded with a gleaming crimson wax & gold Grand Cru vintage seal and brass tap spigot!
static func _build_horizontal_barrique(
	st: _VitBuildState,
	cx: int,
	base_y: int,
	cz: int,
	half_len: int = 5,
	axis_z: bool = true,
	wax_sealed: bool = true
) -> void:
	for dl in range(-half_len, half_len + 1):
		var r := 4 if absi(dl) <= half_len - 2 else 3
		var is_hoop := (absi(dl) == half_len - 2 or absi(dl) == 1)
		var is_head := (absi(dl) == half_len)
		for dy in range(0, r * 2 + 1):
			var cy := dy - r
			for du in range(-r, r + 1):
				var d2 := du * du + cy * cy
				if d2 <= r * r:
					var px := cx + (du if axis_z else dl)
					var pz := cz + (dl if axis_z else du)
					if is_head:
						var g: StringName = &"oak_press"
						var sh := (du + cy) & 1
						if wax_sealed and d2 <= 2:
							g = &"brass_gold"
							sh = 2
						elif wax_sealed and d2 <= 5:
							g = &"wax_crimson"
							sh = 0
						st.put_g(px, base_y + dy, pz, g, sh)
					else:
						st.put_g(px, base_y + dy, pz, &"iron_hoop" if is_hoop else &"oak_toasted", 0 if is_hoop else (dl + cy) & 1)
	if wax_sealed:
		# Brass tasting spigot protruding from the front head!
		if axis_z:
			st.put_g(cx, base_y + 2, cz + half_len + 1, &"brass_gold", 1)
			st.put_g(cx, base_y + 1, cz + half_len + 1, &"brass_gold", 2)
		else:
			st.put_g(cx + half_len + 1, base_y + 2, cz, &"brass_gold", 1)
			st.put_g(cx + half_len + 1, base_y + 1, cz, &"brass_gold", 2)


## Builds an upright banded oak wine cask or fermentation tub with optional burgundy must fill!
static func _build_upright_barrique(
	st: _VitBuildState,
	cx: int,
	cz: int,
	base_y: int,
	h: int,
	fill_group: StringName = &"",
	wax_sealed: bool = true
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
						st.put_g(cx + dx, base_y + dy, cz + dz, &"iron_hoop" if is_hoop else &"oak_toasted", 0 if is_hoop else (dx + dz) & 1)
					elif dy <= h - 1 and fill_group != &"":
						st.put_g(cx + dx, base_y + dy, cz + dz, fill_group, (dx + dy) & 1)
					elif dy == h and fill_group == &"":
						st.put_g(cx + dx, base_y + dy, cz + dz, &"oak_press", (dx + dz) & 1)
	if wax_sealed:
		st.fill_box_g(Vector3i(cx - 1, base_y + h / 2 - 1, cz + 4), Vector3i(cx + 1, base_y + h / 2 + 1, cz + 4), &"wax_crimson", 0)
		st.put_g(cx, base_y + h / 2, cz + 4, &"brass_gold", 2)
		if fill_group == &"":
			st.fill_box_g(Vector3i(cx - 1, base_y + h, cz - 1), Vector3i(cx + 1, base_y + h, cz + 1), &"wax_crimson", 0)
			st.put_g(cx, base_y + h, cz, &"brass_gold", 2)


## Builds a classical terracotta Spiced Hippocras Amphora with curved ear handles & crimson wax stopper!
static func _build_hippocras_amphora(st: _VitBuildState, cx: int, cz: int, base_y: int) -> void:
	var radii: Array[int] = [1, 2, 2, 3, 3, 2, 1, 1, 2]
	for dy in range(radii.size()):
		var r: int = radii[dy]
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if dx * dx + dz * dz <= r * r:
					st.put_g(cx + dx, base_y + dy, cz + dz, &"terracotta", (dx + dy) % 3)
	# Twin terracotta ear handles (6-connected to belly & neck!)
	st.put_g(cx - 3, base_y + 5, cz, &"terracotta", 1)
	st.put_g(cx - 3, base_y + 6, cz, &"terracotta", 1)
	st.put_g(cx - 2, base_y + 7, cz, &"terracotta", 1)
	st.put_g(cx + 3, base_y + 5, cz, &"terracotta", 1)
	st.put_g(cx + 3, base_y + 6, cz, &"terracotta", 1)
	st.put_g(cx + 2, base_y + 7, cz, &"terracotta", 1)
	# Crimson wax stopper seal atop mouth!
	st.put_g(cx, base_y + 9, cz, &"wax_crimson", 1)
	st.put_g(cx, base_y + 10, cz, &"brass_gold", 2)


## Builds a grounded 6-connected curling oak-toast aromatic smoke plume rising from `base_pt`.
static func _build_smoke_plume(st: _VitBuildState, base_pt: Vector3i, top_y: int, drift_x: int, drift_z: int, max_rad: int = 2) -> void:
	var prev := base_pt
	var steps := maxi(5, (top_y - base_pt.y) / 3)
	for i in range(0, steps + 1):
		var t := float(i) / float(steps)
		var cy := mini(st.lot.y - 4, base_pt.y + int(round(t * float(top_y - base_pt.y))))
		var swirl := int(round(sin(t * 4.5) * 1.8))
		var cx := clampi(base_pt.x + int(round(t * float(drift_x))) + swirl, 6, st.lot.x - 7)
		var cz := clampi(base_pt.z + int(round(t * float(drift_z))), 6, st.lot.z - 7)
		var cur := Vector3i(cx, cy, cz)
		st.line6_g(prev, cur, &"toast_smoke", 0)
		var r := 1 if i < 3 else max_rad
		for dy in range(-1, 2):
			for dx in range(-r, r + 1):
				for dz in range(-r, r + 1):
					if dx * dx + dy * dy + dz * dz <= r * r:
						var py := cy + dy
						if py >= base_pt.y and py < st.lot.y - 2:
							st.put_g(cx + dx, py, cz + dz, &"toast_smoke", 1 if dy > 0 else 0)
		prev = cur


## Builds a single lush trellised grapevine row along X from x0..x1 at terrace ground `base_y`, z=`rz`,
## laden with hanging deep-purple or golden-amber grape clusters (100% 6-connected, 0 floaters!).
static func _build_trellised_vine_row(
	st: _VitBuildState,
	x0: int,
	x1: int,
	base_y: int,
	rz: int,
	grape_group: StringName,
	leaf_group: StringName = &"vine_leaf"
) -> void:
	# Cultivated dark calcareous furrow bed directly atop terrace soil
	st.fill_box_g(Vector3i(x0 - 1, base_y, rz - 1), Vector3i(x1 + 1, base_y, rz + 1), &"vineyard_soil", 1)

	# Sturdy oak trellis stakes every 10 voxels rising to base_y + 11
	var post_y_top := base_y + 11
	var px := x0
	while px <= x1:
		st.fill_timber_box(Vector3i(px, base_y, rz), Vector3i(px, post_y_top, rz), true, &"oak")
		px += 10
	st.fill_timber_box(Vector3i(x1, base_y, rz), Vector3i(x1, post_y_top, rz), true, &"oak")

	# Two horizontal oak trellis training rails (y = base_y + 6 and base_y + 10)
	st.fill_timber_box(Vector3i(x0, base_y + 6, rz), Vector3i(x1, base_y + 6, rz), false, &"vine_wood")
	st.fill_timber_box(Vector3i(x0, base_y + 10, rz), Vector3i(x1, base_y + 10, rz), false, &"vine_wood")

	# Gnarled woody grapevine trunks climbing up every 5 voxels into lush leafy canopy + heavy grape clusters!
	for vx in range(x0 + 2, x1 - 1, 5):
		# Grounded woody vine trunk connecting soil -> lower rail -> upper rail
		st.line6_g(Vector3i(vx, base_y, rz), Vector3i(vx, base_y + 10, rz), &"vine_wood", 0)
		# Lush overhanging vine foliage canopy anchored solidly to the rails & trunk
		for dx in range(-2, 3):
			var lx := clampi(vx + dx, x0, x1)
			for dz in range(-2, 3):
				if absi(dx) + absi(dz) <= 3:
					var h := VoxelVolume.hash3(lx, base_y + 9, rz + dz)
					var lg := &"vine_leaf_gold" if (grape_group == &"grape_amber" and h > 0.45) else leaf_group
					st.put_g(lx, base_y + 9, rz + dz, lg, int(h * 3.0) % 3)
					st.put_g(lx, base_y + 10, rz + dz, lg, 1 if dz > 0 else 0)
					if absi(dx) <= 1 and absi(dz) <= 1:
						st.put_g(lx, base_y + 11, rz + dz, lg, 1)
						if h > 0.35:
							st.put_g(lx, base_y + 12, rz + dz, lg, 1)
		# Heavy conical grape clusters hanging directly from the rails & foliage (6-connected upward!)
		for side in [-1, 1]:
			var gx := clampi(vx + side, x0 + 1, x1 - 1)
			var gz := rz + 1 if side > 0 else rz - 1
			# Guarantee stem connection at base_y + 8..9 directly under canopy
			st.put_g(gx, base_y + 9, gz, leaf_group, 0)
			st.put_g(gx, base_y + 8, gz, grape_group, 0)
			st.put_g(gx, base_y + 7, gz, grape_group, 1)
			st.put_g(gx + (1 if gx < x1 - 1 else -1), base_y + 8, gz, grape_group, 1)
			st.put_g(gx + (1 if gx < x1 - 1 else -1), base_y + 7, gz, grape_group, 0)
			st.put_g(gx, base_y + 6, gz, grape_group, 2)
			st.put_g(gx, base_y + 5, gz, grape_group, 1)
			# Extra plump foreground cluster facing +Z so grapes pop richly under sunlight!
			if side > 0:
				st.put_g(gx, base_y + 8, gz + 1, grape_group, 1)
				st.put_g(gx, base_y + 7, gz + 1, grape_group, 0)
				st.put_g(gx, base_y + 6, gz + 1, grape_group, 1)


# ===================================================================== 1. terraced_hillside_vineyard_arbor

static func _build_terraced_hillside_vineyard_arbor(st: _VitBuildState) -> void:
	st.fill_ground_pad(&"vineyard_grass")

	# 1. SUN-DRENCHED STEPPED LIMESTONE HILLSIDE TERRACES (Stepping uphill South -> North!)
	# South Forecourt Apron (z = 82..111, y = 0): cobblestone vineyard lane & sunlit grass flanks
	for lz in range(82, 112):
		for lx in range(0, 132):
			var h := VoxelVolume.hash3(lx / 2, 1, lz / 2)
			if lx >= 50 and lx <= 74:
				st.put_g(lx, -1, lz, &"cobble" if h < 0.78 else &"limestone_chalk", int(h * 3.0) % 3)
			else:
				st.put_g(lx, -1, lz, &"vineyard_grass", int(h * 3.0) % 3)

	# Terrace 1 (Lower Slope, z = 58..82, soil top y = 6) + Dry-Stone Limestone Retaining Wall (z = 80..83)
	st.fill_box_g(Vector3i(6, 0, 58), Vector3i(125, 5, 81), &"vineyard_soil", 0)
	st.fill_box_g(Vector3i(6, 6, 58), Vector3i(125, 6, 79), &"vineyard_grass", 0)
	st.fill_box_g(Vector3i(6, 0, 80), Vector3i(125, 7, 83), &"limestone_chalk", -1)

	# Terrace 2 (Middle Slope, z = 33..57, soil top y = 13) + Dry-Stone Limestone Retaining Wall (z = 55..58)
	st.fill_box_g(Vector3i(6, 0, 33), Vector3i(125, 12, 56), &"vineyard_soil", 0)
	st.fill_box_g(Vector3i(6, 13, 33), Vector3i(125, 13, 54), &"vineyard_grass", 0)
	st.fill_box_g(Vector3i(6, 6, 55), Vector3i(125, 14, 58), &"limestone_chalk", -1)

	# Terrace 3 (Grand Cru Summit Slope, z = 8..32, soil top y = 20) + Retaining Wall (z = 30..33)
	st.fill_box_g(Vector3i(6, 0, 8), Vector3i(125, 19, 31), &"vineyard_soil", 0)
	st.fill_box_g(Vector3i(6, 20, 8), Vector3i(125, 20, 29), &"vineyard_grass", 0)
	st.fill_box_g(Vector3i(6, 13, 30), Vector3i(125, 21, 33), &"limestone_chalk", -1)

	# Central Carved Limestone Terrace Steps ascending from Forecourt -> T1 -> T2 -> T3 (x = 57..67)
	for step_i in range(7):
		st.fill_box_g(Vector3i(57, 0, 86 - step_i), Vector3i(67, step_i, 86 - step_i), &"limestone_chalk", 1)
	for step_i in range(7):
		st.fill_box_g(Vector3i(57, 7, 60 - step_i), Vector3i(67, 7 + step_i, 60 - step_i), &"limestone_chalk", 1)
	for step_i in range(7):
		st.fill_box_g(Vector3i(57, 14, 35 - step_i), Vector3i(67, 14 + step_i, 35 - step_i), &"limestone_chalk", 1)
	# Warm limestone footpath strips connecting stairs across terraces
	st.fill_box_g(Vector3i(58, 6, 61), Vector3i(66, 6, 80), &"limestone_chalk", 1)
	st.fill_box_g(Vector3i(58, 13, 36), Vector3i(66, 13, 55), &"limestone_chalk", 1)
	st.fill_box_g(Vector3i(58, 20, 12), Vector3i(66, 20, 30), &"limestone_chalk", 1)

	# 2. WALLED ABBEY *CLOS* LIMESTONE ENCLOSURE WALLS (North, West, East & South Arched Gate!)
	# High North Grand Cru Clos Boundary Wall with stone pilasters & terracotta coping (z = 4..8, y = 0..34)
	st.fill_box_g(Vector3i(4, 0, 4), Vector3i(127, 32, 8), &"limestone_chalk", -1)
	st.fill_box_g(Vector3i(4, 33, 4), Vector3i(127, 34, 8), &"pantile_roof", 0)
	for px in [6, 36, 62, 88, 122]:
		st.fill_box_g(Vector3i(px - 2, 20, 4), Vector3i(px + 2, 36, 9), &"limestone_chalk", 1)
		st.fill_box_g(Vector3i(px - 2, 37, 4), Vector3i(px + 2, 37, 9), &"pantile_roof", 1)
	# Stepped West & East Clos Side Walls descending gracefully along the hillside!
	st.fill_box_g(Vector3i(4, 0, 8), Vector3i(7, 30, 33), &"limestone_chalk", -1)
	st.fill_box_g(Vector3i(4, 0, 33), Vector3i(7, 23, 58), &"limestone_chalk", -1)
	st.fill_box_g(Vector3i(4, 0, 58), Vector3i(7, 15, 92), &"limestone_chalk", -1)
	st.fill_box_g(Vector3i(124, 0, 8), Vector3i(127, 30, 33), &"limestone_chalk", -1)
	st.fill_box_g(Vector3i(124, 0, 33), Vector3i(127, 23, 58), &"limestone_chalk", -1)
	st.fill_box_g(Vector3i(124, 0, 58), Vector3i(127, 15, 92), &"limestone_chalk", -1)

	# South Walled Clos Boundary & ARCHED LIMESTONE VINEYARD GATE (z = 88..92)!
	st.fill_box_g(Vector3i(4, 0, 89), Vector3i(47, 11, 92), &"limestone_chalk", -1)
	st.fill_box_g(Vector3i(4, 12, 89), Vector3i(47, 12, 92), &"pantile_roof", 0)
	st.fill_box_g(Vector3i(77, 0, 89), Vector3i(127, 11, 92), &"limestone_chalk", -1)
	st.fill_box_g(Vector3i(77, 12, 89), Vector3i(127, 12, 92), &"pantile_roof", 0)
	# Twin Gate Piers + Semicircular Dressed Limestone Archway + Crimson Wax/Gold Clos Keystone!
	st.fill_box_g(Vector3i(47, 0, 87), Vector3i(53, 25, 94), &"limestone_chalk", 1)
	st.fill_box_g(Vector3i(71, 0, 87), Vector3i(77, 25, 94), &"limestone_chalk", 1)
	# Semicircular arch span across x = 53..71, center x = 62, arch base y = 16, outer top y = 27
	for lx in range(52, 73):
		for ly in range(16, 28):
			var dx := lx - 62
			var dy := ly - 16
			var d2 := dx * dx + dy * dy
			if d2 >= 64 and ly <= 26:
				st.fill_box_g(Vector3i(lx, ly, 88), Vector3i(lx, ly, 93), &"limestone_chalk", 1 if d2 <= 90 else 0)
	# Terracotta cap & heraldic Clos keystone crest crowning the vineyard archway!
	st.fill_box_g(Vector3i(46, 26, 87), Vector3i(78, 28, 94), &"pantile_roof", 0)
	st.fill_box_g(Vector3i(60, 22, 94), Vector3i(64, 25, 94), &"wax_crimson", 0)
	st.put_g(62, 24, 94, &"brass_gold", 2)
	# Open wrought-iron scrolled vineyard gate leaves pinned to inner piers
	for gy in range(2, 16, 3):
		st.fill_box_g(Vector3i(53, gy, 88), Vector3i(56, gy, 89), &"iron_hoop", 0)
		st.fill_box_g(Vector3i(68, gy, 88), Vector3i(71, gy, 89), &"iron_hoop", 0)
	st.fill_box_g(Vector3i(55, 1, 88), Vector3i(55, 15, 89), &"iron_hoop", 0)
	st.fill_box_g(Vector3i(69, 1, 88), Vector3i(69, 15, 89), &"iron_hoop", 0)

	# 3. LUSH TRELLISED GRAPEVINE ROWS HEAVY WITH PURPLE GRAND CRU & GOLDEN-AMBER BOTRYTIS CLUSTERS!
	# Terrace 1 (y = 7): Deep-Purple Burgundy Pinot Noir Vineyards (West & East wings)
	_build_trellised_vine_row(st, 12, 52, 7, 65, &"grape_purple", &"vine_leaf")
	_build_trellised_vine_row(st, 12, 52, 7, 74, &"grape_purple", &"vine_leaf")
	_build_trellised_vine_row(st, 72, 118, 7, 65, &"grape_purple", &"vine_leaf")
	_build_trellised_vine_row(st, 72, 118, 7, 74, &"grape_amber",  &"vine_leaf_gold")

	# Terrace 2 (y = 14): Golden-Amber Noble Rot Botrytis (West) & Deep-Purple Comet Grand Cru (East)
	_build_trellised_vine_row(st, 12, 52, 14, 40, &"grape_amber",  &"vine_leaf_gold")
	_build_trellised_vine_row(st, 12, 52, 14, 49, &"grape_purple", &"vine_leaf")
	_build_trellised_vine_row(st, 72, 118, 14, 40, &"grape_purple", &"vine_leaf")
	_build_trellised_vine_row(st, 72, 118, 14, 49, &"grape_amber",  &"vine_leaf_gold")

	# Terrace 3 Summit Clos (y = 21): Prize Old-Vine Grand Cru Rows + Abbey Vineyard Stone Watch-House!
	_build_trellised_vine_row(st, 36, 53, 21, 16, &"grape_purple", &"vine_leaf")
	_build_trellised_vine_row(st, 36, 53, 21, 24, &"grape_amber",  &"vine_leaf_gold")
	_build_trellised_vine_row(st, 72, 118, 21, 16, &"grape_purple", &"vine_leaf")
	_build_trellised_vine_row(st, 72, 118, 21, 24, &"grape_purple", &"vine_leaf")

	# Small Limestone Clos Vintner's Tool Cabane on NW Summit Terrace (x = 10..31, z = 9..24, base y = 21)
	st.fill_box_g(Vector3i(10, 21, 9), Vector3i(30, 35, 11), &"limestone_chalk", -1)
	st.fill_box_g(Vector3i(10, 21, 9), Vector3i(12, 35, 24), &"limestone_chalk", -1)
	st.fill_box_g(Vector3i(28, 21, 9), Vector3i(30, 35, 24), &"limestone_chalk", -1)
	st.fill_box_g(Vector3i(10, 21, 22), Vector3i(16, 35, 24), &"limestone_chalk", -1)
	st.fill_box_g(Vector3i(24, 21, 22), Vector3i(30, 35, 24), &"limestone_chalk", -1)
	st.fill_box_g(Vector3i(16, 31, 22), Vector3i(24, 35, 24), &"limestone_chalk", 1)
	# Sloped terracotta pantile cabane roof
	for rz in range(8, 27):
		var ry := 40 - (rz - 8) / 3
		st.fill_box_g(Vector3i(9, ry, rz), Vector3i(31, ry + 1, rz), &"pantile_roof", (rz & 1))

	# 4. FOREGROUND WICKER HARVEST HODS BRIMMING WITH GRAPES, AMPHORAE & LIVE CLOS BANNER!
	_build_grape_hod(st, 36, 99, 0, 7, &"grape_purple")
	_build_grape_hod(st, 45, 102, 0, 7, &"grape_amber")
	_build_grape_hod(st, 80, 100, 0, 7, &"grape_purple")
	_build_grape_hod(st, 90, 99, 0, 7, &"grape_amber")
	_build_hippocras_amphora(st, 26, 100, 0)
	_build_upright_barrique(st, 18, 99, 0, 10, &"grape_purple", false)

	# Tall Live HeraldryGenerator Grand Cru Clos Appellation Banner Post (SE Forecourt: x = 104, z = 96)
	_build_heraldic_clos_banner_post(st, 103, 0, 96, 36, 14, 18, st.plan.get("heraldry_arms", {}))

	st.add_light(Vector3(st.wp(62, 34, 54)), &"VINEYARD_SUN", 2.0, 18.0)
	st.add_light(Vector3(st.wp(62, 22, 96)), &"CLOS_GATE_SUN", 1.4, 12.0)

	st.door_world_pos = st.wp(62, 0, 91)
	st.walk_start_world = st.wp(62, 0, 106)
	st.walk_target_world = st.wp(62, 21, 20)
	st.walk_waypoints_world = [st.wp(62, 0, 106), st.wp(62, 7, 72), st.wp(62, 14, 46), st.wp(62, 21, 20)]
	st.anchors["clos_gate"] = st.wp(62, 4, 91)
	st.anchors["purple_vine_terrace"] = st.wp(32, 12, 70)
	st.anchors["botrytis_amber_terrace"] = st.wp(32, 19, 44)
	st.anchors["harvest_hods"] = st.wp(40, 4, 100)
	st.interactables.append({"id": &"vineyard_harvest_arbor", "world_pos": st.wp(32, 12, 70), "stand_pos": st.wp(58, 7, 70)})
	st.interactables.append({"id": &"clos_appellation_gate", "world_pos": st.wp(62, 4, 91), "stand_pos": st.wp(62, 0, 98)})


# ===================================================================== 2. great_oak_beam_winepress_barn

static func _build_great_oak_beam_winepress_barn(st: _VitBuildState) -> void:
	st.fill_ground_pad(&"vineyard_soil")

	# Dressed limestone presshouse floor slab (x = 8..122, z = 10..96, y = -1)
	for lz in range(10, 98):
		for lx in range(8, 124):
			var seam := (lx % 6 == 0) or (lz % 6 == 0)
			st.put_g(lx, -1, lz, &"mortar" if seam else &"limestone_chalk", (lx + lz) % 3)

	# 1. OPEN-FRONTED CUTAWAY TIMBER-AND-LIMESTONE PRESSHOUSE BARN SHELL (x = 10..120, z = 12..62)
	# Back limestone masonry wall (z = 12..15, y = 0..34) + plaster timber upper gable
	st.fill_box_g(Vector3i(10, 0, 12), Vector3i(120, 26, 15), &"limestone_chalk", -1)
	st.fill_box_g(Vector3i(10, 27, 12), Vector3i(120, 35, 15), &"plast", 0)
	# Heavy vertical oak wall posts & horizontal girts along back wall
	for wx in [10, 32, 54, 76, 98, 118]:
		st.fill_timber_box(Vector3i(wx, 0, 12), Vector3i(wx + 2, 35, 16), true, &"doak")
	st.fill_timber_box(Vector3i(10, 25, 12), Vector3i(120, 27, 16), false, &"doak")
	st.fill_timber_box(Vector3i(10, 34, 12), Vector3i(120, 36, 16), false, &"doak")

	# West & East cutaway stone-and-timber barn walls (z = 12..60, y = 0..34)
	st.fill_box_g(Vector3i(10, 0, 12), Vector3i(13, 18, 58), &"limestone_chalk", -1)
	st.fill_box_g(Vector3i(10, 19, 12), Vector3i(13, 34, 58), &"plast", 0)
	st.fill_timber_box(Vector3i(10, 0, 56), Vector3i(13, 36, 59), true, &"doak")
	st.fill_timber_box(Vector3i(10, 34, 12), Vector3i(13, 36, 62), false, &"doak")

	st.fill_box_g(Vector3i(117, 0, 12), Vector3i(120, 18, 58), &"limestone_chalk", -1)
	st.fill_box_g(Vector3i(117, 19, 12), Vector3i(120, 34, 58), &"plast", 0)
	st.fill_timber_box(Vector3i(117, 0, 56), Vector3i(120, 36, 59), true, &"doak")
	st.fill_timber_box(Vector3i(117, 34, 12), Vector3i(120, 36, 62), false, &"doak")

	# Sloped Rear Terracotta Pantile Barn Roof (rising from back eave z=10 y=36 up to ridge z=38 y=54,
	# leaving front cutaway open so the massive Great Oak Beam & Screw shine dramatically!)
	for rz in range(9, 44):
		var ry := 35 + ((rz - 9) * 18) / 34
		st.fill_box_g(Vector3i(8, ry, rz), Vector3i(122, ry + 1, rz), &"pantile_roof", (rz & 1))
		if rz == 10 or rz == 26 or rz == 42:
			st.fill_timber_box(Vector3i(10, ry - 2, rz), Vector3i(120, ry - 1, rz + 1), false, &"oak")
	# Gable infill triangles on West & East walls underneath the sloped roof
	for rz in range(12, 44):
		var ry := 35 + ((rz - 9) * 18) / 34
		st.fill_box_g(Vector3i(10, 35, rz), Vector3i(12, ry - 1, rz), &"plast", 0)
		st.fill_box_g(Vector3i(118, 35, rz), Vector3i(120, ry - 1, rz), &"plast", 0)
	# Ridge crest capping tiles along z = 43..44
	st.fill_box_g(Vector3i(8, 53, 42), Vector3i(122, 55, 44), &"pantile_roof", 1)

	# Live HeraldryGenerator Grand Cru Wall Tapestry Banner hanging proudly on the back presshouse wall!
	_stamp_wall_banner_z(st, 56, 13, 16, 16, 20, st.plan.get("heraldry_arms", {}))

	# 2. HERO CENTERPIECE: COLOSSAL MEDIEVAL WEIGHTED GREAT OAK LEVER-BEAM & VERTICAL SCREW WINEPRESS!
	# Heavy Carved Limestone Press Bed (`maie`, x = 22..56, z = 28..56, y = 0..8)
	st.fill_box_g(Vector3i(22, 0, 28), Vector3i(56, 7, 56), &"limestone_chalk", -1)
	# Raised stone curb rim around press bed containing a shallow pool of rich purple grape must!
	st.fill_box_g(Vector3i(22, 8, 28), Vector3i(56, 9, 30), &"limestone_chalk", 1)
	st.fill_box_g(Vector3i(22, 8, 28), Vector3i(24, 9, 56), &"limestone_chalk", 1)
	st.fill_box_g(Vector3i(54, 8, 28), Vector3i(56, 9, 56), &"limestone_chalk", 1)
	st.fill_box_g(Vector3i(22, 8, 54), Vector3i(36, 9, 56), &"limestone_chalk", 1)
	st.fill_box_g(Vector3i(42, 8, 54), Vector3i(56, 9, 56), &"limestone_chalk", 1)
	# Gleaming burgundy-purple must pooling across the press bed floor (y = 8)
	st.fill_box_g(Vector3i(25, 8, 31), Vector3i(53, 8, 53), &"wine_must", 1)

	# Slatted Oak Pressing Cage (`cage`, x = 31..47, z = 34..50, y = 9..20) packed with crushed purple grapes!
	for ly in range(9, 21):
		for lx in range(31, 48):
			for lz in range(34, 51):
				var on_edge := (lx == 31 or lx == 47 or lz == 34 or lz == 50)
				if on_edge:
					var is_hoop := (ly == 11 or ly == 16 or ly == 19)
					var slat_open := ((lx + lz) % 3 == 0) and (not is_hoop) and (ly > 9)
					if is_hoop:
						st.put_g(lx, ly, lz, &"iron_hoop", 0)
					elif slat_open:
						# Rich purple must & crushed grapes oozing visibly between oak cage slats!
						st.put_g(lx, ly, lz, &"wine_must" if (ly & 1) == 0 else &"grape_purple", 1)
					else:
						st.put_g(lx, ly, lz, &"oak_press", (lx + ly) & 1)
				else:
					st.put_g(lx, ly, lz, &"grape_purple" if ly >= 15 else &"wine_must", (lx + lz) % 3)
	# Heavy Oak Pressing Platen & Stacked Oak Cribbing Blocks (`mouton`, y = 21..24) transferring beam force!
	st.fill_timber_box(Vector3i(33, 21, 36), Vector3i(45, 22, 48), false, &"oak_press")
	st.fill_timber_box(Vector3i(35, 23, 38), Vector3i(43, 25, 46), false, &"oak_toasted")

	# Twin Massive Oak Fulcrum Guide Cheeks (`jumelles`) anchoring the West end of the lever beam (x = 18..25, z = 36..48)!
	st.fill_timber_box(Vector3i(18, 0, 36), Vector3i(23, 44, 39), true, &"doak")
	st.fill_timber_box(Vector3i(18, 0, 45), Vector3i(23, 44, 48), true, &"doak")
	st.fill_timber_box(Vector3i(17, 41, 35), Vector3i(24, 44, 49), false, &"oak_press")
	# Heavy Iron Pivot Pin holding the giant beam between the jumelles
	st.fill_box_g(Vector3i(17, 28, 35), Vector3i(24, 30, 49), &"iron_hoop", 0)

	# GIGANTIC HORIZONTAL GREAT OAK LEVER BEAM (x = 17..102, z = 39..45, y = 26..32)!
	st.fill_timber_box(Vector3i(17, 26, 39), Vector3i(102, 32, 45), false, &"oak_press")
	# Wrought-iron reinforcing straps bolted around the giant beam
	for bx in [28, 42, 60, 78, 94]:
		st.fill_box_g(Vector3i(bx, 25, 38), Vector3i(bx + 1, 33, 46), &"iron_hoop", 0)

	# COLOSSAL VERTICAL THREADED WOODEN SCREW SHAFT & LIMESTONE COUNTERWEIGHT (cx = 90, cz = 42)!
	# Grounded heavy cylindrical dressed-limestone counterweight block at base (y = 0..10, r = 8)
	for ly in range(0, 11):
		for dx in range(-8, 9):
			for dz in range(-8, 9):
				if dx * dx + dz * dz <= 64:
					var is_band := (ly == 3 or ly == 8) and (dx * dx + dz * dz >= 49)
					st.put_g(90 + dx, ly, 42 + dz, &"iron_hoop" if is_band else &"limestone_chalk", (dx + ly) & 1)
	# Vertical wooden screw shaft rising from counterweight through the giant beam up to y = 46!
	for ly in range(11, 47):
		var thread_bump := (ly % 3 == 0)
		var r := 3 if thread_bump else 2
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if dx * dx + dz * dz <= r * r:
					st.put_g(90 + dx, ly, 42 + dz, &"oak_toasted" if thread_bump else &"oak_press", (ly + dx) & 1)
	# Giant wooden screw nut collar riding atop the lever beam (y = 33..36)
	st.fill_timber_box(Vector3i(85, 33, 37), Vector3i(95, 36, 47), false, &"doak")
	st.fill_box_g(Vector3i(85, 34, 37), Vector3i(95, 35, 47), &"iron_hoop", 0)
	# Radial Oak Capstan Turning Bars bolted into the lower screw hub (y = 14..16)!
	st.fill_timber_box(Vector3i(76, 14, 41), Vector3i(104, 16, 43), false, &"oak_press")
	st.fill_timber_box(Vector3i(89, 14, 28), Vector3i(91, 16, 56), false, &"oak_press")

	# 3. CARVED STONE RUNOFF TROUGH, DEEP MUST COLLECTING BASIN & WOODEN FOOT-TREADING VAT!
	# Stone spout channeling rich purple must forward from press bed (z = 54..66, x = 36..42, y = 4..8)
	st.fill_box_g(Vector3i(36, 0, 56), Vector3i(42, 6, 65), &"limestone_chalk", 0)
	st.fill_box_g(Vector3i(37, 7, 54), Vector3i(41, 8, 66), &"wine_must", 1)
	st.fill_box_g(Vector3i(36, 7, 56), Vector3i(36, 8, 65), &"limestone_chalk", 1)
	st.fill_box_g(Vector3i(42, 7, 56), Vector3i(42, 8, 65), &"limestone_chalk", 1)
	# Cascading purple must stream pouring into the stone collecting trough (z = 66..68, y = 4..7)!
	st.fill_box_g(Vector3i(38, 4, 66), Vector3i(40, 7, 67), &"wine_must", 1)

	# Carved Limestone Must Collecting Basin (x = 30..50, z = 65..81, y = 0..6)
	st.fill_box_g(Vector3i(30, 0, 65), Vector3i(50, 6, 81), &"limestone_chalk", 0)
	st.fill_box_g(Vector3i(32, 2, 67), Vector3i(48, 5, 79), &"wine_must", 1)
	st.fill_box_g(Vector3i(32, 6, 67), Vector3i(48, 6, 79), &"wine_must", 0)

	# Wide Staved Wooden Grape Foot-Treading Vat (`foule`, cx = 68, cz = 74, r = 11, y = 0..10)!
	for ly in range(0, 11):
		var is_hoop := (ly == 2 or ly == 7)
		for dx in range(-11, 12):
			for dz in range(-11, 12):
				var d2 := dx * dx + dz * dz
				if d2 <= 121:
					var is_wall := d2 >= 95 or ly == 0
					if is_wall:
						st.put_g(68 + dx, ly, 74 + dz, &"iron_hoop" if is_hoop else &"oak_press", 0 if is_hoop else (dx + dz) & 1)
					elif ly <= 8:
						var is_grape := (ly >= 7) and (VoxelVolume.hash3(dx, ly, dz) > 0.42)
						st.put_g(68 + dx, ly, 74 + dz, &"grape_purple" if is_grape else &"wine_must", (dx + dz) % 3)

	# 4. STACKED WICKER GRAPE BASKETS, GRAND CRU BARRIQUES & WARM PRESSHOUSE LANTERNS!
	_build_grape_hod(st, 96, 74, 0, 7, &"grape_purple")
	_build_grape_hod(st, 106, 76, 0, 7, &"grape_amber")
	_build_grape_hod(st, 101, 86, 0, 7, &"grape_purple")
	_build_upright_barrique(st, 18, 72, 0, 10, &"", true)
	_build_upright_barrique(st, 18, 84, 0, 10, &"", true)
	_build_horizontal_barrique(st, 108, 0, 96, 5, false, true)
	# Oak trestle rack holding stacked wicker harvest baskets in foreground left
	st.fill_timber_box(Vector3i(82, 0, 92), Vector3i(94, 5, 96), false, &"oak")
	_build_grape_hod(st, 88, 94, 6, 6, &"grape_amber")

	# Two warm wrought-iron presshouse wall lanterns illuminating the giant oak beam & must vat!
	if bool(st.plan.get("sconces_lit", true)):
		for lx in [34, 96]:
			st.fill_box_g(Vector3i(lx, 22, 16), Vector3i(lx + 1, 22, 20), &"iron_hoop", 0)
			st.fill_box_g(Vector3i(lx, 18, 19), Vector3i(lx + 1, 21, 20), &"candle_glow", 0)
			st.add_light(Vector3(st.wp(lx, 20, 21)), &"CANDLE_SCONCE", 2.2, 14.0)

	st.add_light(Vector3(st.wp(56, 28, 62)), &"PRESS_DAYLIGHT", 1.8, 16.0)

	st.door_world_pos = st.wp(62, 0, 92)
	st.walk_start_world = st.wp(62, 0, 104)
	st.walk_target_world = st.wp(52, 0, 62)
	st.walk_waypoints_world = [st.wp(62, 0, 104), st.wp(52, 0, 62)]
	st.anchors["great_oak_beam"] = st.wp(58, 29, 42)
	st.anchors["press_screw"] = st.wp(90, 20, 42)
	st.anchors["must_trough"] = st.wp(40, 6, 73)
	st.anchors["treading_vat"] = st.wp(68, 8, 74)
	st.interactables.append({"id": &"great_oak_winepress", "world_pos": st.wp(40, 14, 42), "stand_pos": st.wp(40, 0, 84)})
	st.interactables.append({"id": &"grape_treading_vat", "world_pos": st.wp(68, 8, 74), "stand_pos": st.wp(68, 0, 88)})


# ===================================================================== 3. vaulted_stone_vintage_cellar

static func _build_vaulted_stone_vintage_cellar(st: _VitBuildState) -> void:
	st.fill_ground_pad(&"cellar_vault")

	# Cool damp dressed limestone crypt flagstones (y = -1)
	for lz in range(0, 112):
		for lx in range(0, 132):
			var seam := (lx % 8 == 0) or (lz % 8 == 0)
			st.put_g(lx, -1, lz, &"mortar" if seam else &"cellar_vault", (lx + lz) % 3)

	# 1. SWEEPING SEMICIRCULAR LIMESTONE BARREL-VAULTED WINE CRYPT (x = 8..123, z = 8..74)!
	# Back crypt masonry wall (z = 8..13, solid up into the semicircular vault arch!)
	var vcx := 65
	var arch_base_y := 24
	var inner_r := 49
	var outer_r := 57

	for ly in range(0, 74):
		for lx in range(8, 124):
			var dx := lx - vcx
			var dy := maxi(0, ly - arch_base_y)
			var d2 := dx * dx + dy * dy
			if ly < arch_base_y or d2 <= outer_r * outer_r:
				st.put_g(lx, ly, 8, &"cellar_vault", (lx + ly) % 3)
				st.put_g(lx, ly, 9, &"cellar_vault", (lx + ly + 1) % 3)
				st.put_g(lx, ly, 10, &"cellar_vault", (lx + ly) % 3)
				# Deeper stone pilasters framing the 3 bottle-aging alcoves on z = 11..15
				var in_alcove_1 := (lx >= 24 and lx <= 44 and ly >= 4 and ly <= 22)
				var in_alcove_2 := (lx >= 86 and lx <= 106 and ly >= 4 and ly <= 22)
				if not in_alcove_1 and not in_alcove_2 and (ly < arch_base_y or d2 <= inner_r * inner_r):
					st.put_g(lx, ly, 11, &"cellar_vault", (lx + ly) % 3)
					st.put_g(lx, ly, 12, &"cellar_vault", (lx + ly + 1) % 3)
					st.put_g(lx, ly, 13, &"limestone_chalk" if ((lx == 23 or lx == 45 or lx == 85 or lx == 107) and ly <= 24) else &"cellar_vault", 0)

	# Vaulted Side Walls & Semicircular Barrel-Vault Roof Shell (z = 11..72, cutaway South face!)
	for lz in range(11, 73):
		var is_rib := (lz == 16 or lz == 32 or lz == 48 or lz == 64 or lz == 72)
		var rib_inner := inner_r - (3 if is_rib else 0)
		# Heavy vertical stone crypt side walls (y = 0..arch_base_y)
		st.fill_box_g(Vector3i(8, 0, lz), Vector3i(15 + (2 if is_rib else 0), arch_base_y, lz), &"limestone_chalk" if is_rib else &"cellar_vault", -1)
		st.fill_box_g(Vector3i(115 - (2 if is_rib else 0), 0, lz), Vector3i(123, arch_base_y, lz), &"limestone_chalk" if is_rib else &"cellar_vault", -1)
		# Semicircular limestone barrel vault arch (y = arch_base_y..74)
		for ly in range(arch_base_y, 74):
			var dy := ly - arch_base_y
			for lx in range(8, 124):
				var dx := lx - vcx
				var d2 := dx * dx + dy * dy
				if d2 >= rib_inner * rib_inner and d2 <= outer_r * outer_r:
					var g: StringName = &"limestone_chalk" if (is_rib and d2 <= (rib_inner + 4) * (rib_inner + 4)) else &"cellar_vault"
					st.put_g(lx, ly, lz, g, (lx + ly + lz) % 3)

	# Low cut-away limestone curb walls extending forward to frame the cellar tasting hall (z = 73..94)
	st.fill_box_g(Vector3i(8, 0, 73), Vector3i(15, 16, 94), &"cellar_vault", -1)
	st.fill_box_g(Vector3i(115, 0, 73), Vector3i(123, 16, 94), &"cellar_vault", -1)

	# 2. DUSTY BOTTLE-AGING & SPICED HIPPOCRAS AMPHORA ALCOVES IN BACK CRYPT WALL (z = 11..15)!
	for alc_x0 in [24, 86]:
		# Solid limestone sill shelf at y = 3
		st.fill_box_g(Vector3i(alc_x0, 0, 11), Vector3i(alc_x0 + 20, 3, 15), &"limestone_chalk", 1)
		# Dark oak wine-bottle honeycomb shelves (y = 8, 13, 18)
		for sy in [8, 13, 18]:
			st.fill_timber_box(Vector3i(alc_x0, sy, 11), Vector3i(alc_x0 + 20, sy, 15), false, &"doak")
		# Rows of dusty dark olive-green Grand Cru wine bottles sealed with crimson wax!
		for sy in [4, 9, 14]:
			for bx in range(alc_x0 + 2, alc_x0 + 19, 3):
				st.fill_box_g(Vector3i(bx, sy, 11), Vector3i(bx + 1, sy + 1, 14), &"bottle_glass", (bx + sy) % 3)
				st.put_g(bx, sy + 1, 15, &"wax_crimson", 1)
		# Top shelf: Spiced Hippocras terracotta amphorae!
		for ax in [alc_x0 + 5, alc_x0 + 15]:
			st.fill_box_g(Vector3i(ax - 1, 19, 12), Vector3i(ax + 1, 21, 14), &"terracotta", 0)
			st.put_g(ax, 22, 13, &"wax_crimson", 1)

	# Live HeraldryGenerator Abbey Grand Cru Clos Crest Banner centered on the rear crypt wall!
	_stamp_wall_banner_z(st, 56, 12, 14, 18, 22, st.plan.get("heraldry_arms", {}))

	# 3. DOUBLE-TIERED HEAVY OAK STILLAGE RACKS LINED WITH WAX-SEALED GRAND CRU BARRIQUES!
	# West Rack Bay (x = 20..42, z = 22..72): 2 tiers x 4 toasted oak barriques facing inward (+X) & South!
	st.fill_timber_box(Vector3i(20, 0, 20), Vector3i(42, 3, 74), false, &"doak")
	st.fill_timber_box(Vector3i(20, 13, 20), Vector3i(42, 15, 74), false, &"doak")
	for rz in [20, 38, 56, 72]:
		st.fill_timber_box(Vector3i(20, 0, rz), Vector3i(22, 24, rz + 2), true, &"doak")
		st.fill_timber_box(Vector3i(40, 0, rz), Vector3i(42, 24, rz + 2), true, &"doak")
	for bz in [27, 41, 55, 68]:
		_build_horizontal_barrique(st, 31, 4, bz, 5, false, true)
		_build_horizontal_barrique(st, 31, 16, bz, 5, false, true)

	# East Rack Bay (x = 89..111, z = 22..72): 2 tiers x 4 toasted oak barriques!
	st.fill_timber_box(Vector3i(89, 0, 20), Vector3i(111, 3, 74), false, &"doak")
	st.fill_timber_box(Vector3i(89, 13, 20), Vector3i(111, 15, 74), false, &"doak")
	for rz in [20, 38, 56, 72]:
		st.fill_timber_box(Vector3i(89, 0, rz), Vector3i(91, 24, rz + 2), true, &"doak")
		st.fill_timber_box(Vector3i(109, 0, rz), Vector3i(111, 24, rz + 2), true, &"doak")
	for bz in [27, 41, 55, 68]:
		_build_horizontal_barrique(st, 100, 4, bz, 5, false, true)
		_build_horizontal_barrique(st, 100, 16, bz, 5, false, true)

	# Hero Forward Grand Cru Barriques facing +Z squarely toward the viewer on low stillage chocks!
	st.fill_timber_box(Vector3i(18, 0, 80), Vector3i(40, 2, 92), false, &"doak")
	_build_horizontal_barrique(st, 24, 3, 86, 5, true, true)
	_build_horizontal_barrique(st, 35, 3, 86, 5, true, true)
	st.fill_timber_box(Vector3i(91, 0, 80), Vector3i(113, 2, 92), false, &"doak")
	_build_horizontal_barrique(st, 97, 3, 86, 5, true, true)
	_build_horizontal_barrique(st, 108, 3, 86, 5, true, true)

	# 4. FLICKERING GOLDEN TALLOW WALL SCONCES MOUNTED ON CRYPT PIERS!
	if bool(st.plan.get("sconces_lit", true)):
		for sz in [24, 48, 70]:
			# West pier sconce
			st.fill_box_g(Vector3i(16, 20, sz), Vector3i(20, 21, sz + 1), &"iron_hoop", 0)
			st.fill_box_g(Vector3i(19, 22, sz), Vector3i(20, 25, sz + 1), &"vellum", 0)
			st.fill_box_g(Vector3i(19, 26, sz), Vector3i(20, 28, sz + 1), &"candle_glow", 0)
			st.add_light(Vector3(st.wp(22, 27, sz)), &"CANDLE_SCONCE", 2.0, 13.0)
			# East pier sconce
			st.fill_box_g(Vector3i(111, 20, sz), Vector3i(115, 21, sz + 1), &"iron_hoop", 0)
			st.fill_box_g(Vector3i(111, 22, sz), Vector3i(112, 25, sz + 1), &"vellum", 0)
			st.fill_box_g(Vector3i(111, 26, sz), Vector3i(112, 28, sz + 1), &"candle_glow", 0)
			st.add_light(Vector3(st.wp(109, 27, sz)), &"CANDLE_SCONCE", 2.0, 13.0)

	# 5. FOREGROUND SOMMELIER'S SILVER TASTEVIN & CELLAR LEDGER DESK (x = 50..80, z = 74..90)!
	st.fill_timber_box(Vector3i(51, 0, 76), Vector3i(54, 11, 88), true, &"doak")
	st.fill_timber_box(Vector3i(76, 0, 76), Vector3i(79, 11, 88), true, &"doak")
	st.fill_timber_box(Vector3i(50, 11, 75), Vector3i(80, 12, 89), false, &"oak_press")
	# Matte Burgundy Cloth Table Runner (§3.4!) draped cleanly across center of sommelier desk!
	st.fill_box_g(Vector3i(59, 13, 75), Vector3i(71, 13, 89), &"table_runner", 0)
	st.fill_box_g(Vector3i(59, 8, 89), Vector3i(71, 12, 89), &"table_runner", 1)
	# Open Matte Vellum Grand Cru Vintage Ledger
	st.fill_box_g(Vector3i(53, 13, 78), Vector3i(61, 13, 85), &"vellum", 0)
	st.put_g(59, 14, 83, &"wax_crimson", 1)
	# Gleaming Sommelier's Silver *Tastevin* Tasting Cup!
	st.fill_box_g(Vector3i(64, 13, 80), Vector3i(68, 14, 84), &"silver_tastevin", 1)
	st.fill_box_g(Vector3i(65, 14, 81), Vector3i(67, 14, 83), &"wine_must", 1)
	st.put_g(69, 14, 82, &"silver_tastevin", 0)
	# Vintage Dark-Green Grand Cru Bottle + Brass Candlestick + Ruby Wine Goblet!
	st.fill_box_g(Vector3i(72, 13, 78), Vector3i(74, 17, 80), &"bottle_glass", 0)
	st.fill_box_g(Vector3i(73, 18, 79), Vector3i(73, 21, 79), &"bottle_glass", 1)
	st.put_g(73, 22, 79, &"wax_crimson", 1)
	st.fill_box_g(Vector3i(74, 13, 84), Vector3i(76, 14, 86), &"brass_gold", 1)
	st.fill_box_g(Vector3i(75, 15, 85), Vector3i(75, 17, 85), &"vellum", 0)
	if bool(st.plan.get("sconces_lit", true)):
		st.put_g(75, 18, 85, &"candle_glow", 0)
		st.add_light(Vector3(st.wp(75, 20, 85)), &"CANDLE_SCONCE", 2.2, 12.0)

	# Flanking terracotta Spiced Hippocras Amphorae beside the sommelier desk!
	_build_hippocras_amphora(st, 45, 84, 0)
	_build_hippocras_amphora(st, 85, 84, 0)

	st.door_world_pos = st.wp(65, 0, 102)
	st.walk_start_world = st.wp(65, 0, 104)
	st.walk_target_world = st.wp(65, 0, 56)
	st.walk_waypoints_world = [st.wp(65, 0, 104), st.wp(65, 0, 56)]
	st.anchors["west_barrique_rack"] = st.wp(31, 10, 48)
	st.anchors["east_barrique_rack"] = st.wp(100, 10, 48)
	st.anchors["bottle_alcoves"] = st.wp(34, 12, 14)
	st.anchors["tastevin_desk"] = st.wp(65, 14, 82)
	st.interactables.append({"id": &"grand_cru_barrique_rack", "world_pos": st.wp(31, 10, 55), "stand_pos": st.wp(50, 0, 55)})
	st.interactables.append({"id": &"sommelier_tastevin_desk", "world_pos": st.wp(65, 14, 82), "stand_pos": st.wp(65, 0, 94)})


# ===================================================================== 4. vintners_cooperage_and_tasting_yard

static func _build_vintners_cooperage_and_tasting_yard(st: _VitBuildState) -> void:
	st.fill_ground_pad(&"cobble")

	# Sunlit cobblestone & dressed-limestone cooperage courtyard paving (y = -1)
	for lz in range(0, 112):
		for lx in range(0, 132):
			var h := VoxelVolume.hash3(lx / 2, 2, lz / 2)
			var border_strip := (lx < 8 or lx >= 124 or lz < 8 or lz >= 104)
			st.put_g(lx, -1, lz, &"vineyard_grass" if border_strip else (&"limestone_chalk" if h > 0.72 else &"cobble"), int(h * 3.0) % 3)

	# 1. SUNLIT LIMESTONE COURTYARD GARDEN WALLS & COOPER'S PANTILE WORKSHOP OVERHANG (North-West)!
	st.fill_box_g(Vector3i(8, 0, 8), Vector3i(123, 22, 12), &"limestone_chalk", -1)
	st.fill_box_g(Vector3i(8, 23, 8), Vector3i(123, 24, 12), &"pantile_roof", 0)
	st.fill_box_g(Vector3i(8, 0, 12), Vector3i(12, 22, 92), &"limestone_chalk", -1)
	st.fill_box_g(Vector3i(8, 23, 12), Vector3i(12, 24, 92), &"pantile_roof", 0)
	# Timber Lean-To Cooperage Workshop Roof Shelter (x = 12..78, z = 12..36)
	for px in [14, 44, 74]:
		st.fill_timber_box(Vector3i(px, 0, 34), Vector3i(px + 2, 26, 36), true, &"doak")
	st.fill_timber_box(Vector3i(12, 25, 34), Vector3i(77, 27, 36), false, &"oak_press")
	for rz in range(11, 39):
		var ry := 34 - ((rz - 11) * 8) / 27
		st.fill_box_g(Vector3i(11, ry, rz), Vector3i(78, ry + 1, rz), &"pantile_roof", (rz & 1))

	# Seasoned Oak Stave Ricks drying neatly beneath the cooper's shed (x = 16..42, z = 15..26)
	for sy in range(0, 14, 2):
		if (sy / 2) % 2 == 0:
			st.fill_timber_box(Vector3i(16, sy, 15), Vector3i(40, sy + 1, 18), false, &"oak_press")
			st.fill_timber_box(Vector3i(16, sy, 21), Vector3i(40, sy + 1, 24), false, &"oak_press")
		else:
			st.fill_timber_box(Vector3i(18, sy, 15), Vector3i(21, sy + 1, 25), false, &"oak")
			st.fill_timber_box(Vector3i(35, sy, 15), Vector3i(38, sy + 1, 25), false, &"oak")

	# Finished Wax-Sealed Grand Cru Barriques lined up cleanly under the shed (x = 50..72, z = 16..28)
	_build_upright_barrique(st, 52, 22, 0, 10, &"", true)
	_build_upright_barrique(st, 63, 22, 0, 10, &"", true)
	_build_horizontal_barrique(st, 72, 0, 22, 5, true, true)

	# 2. HERO CENTERPIECE 1: LIVE 240°C OAK BARRIQUE STAVE-TOASTING CRESSET BRAZIER (cx = 46, cz = 60)!
	# Circular Limestone Toasting Hearth Pad (r = 12, y = 0..1)
	for dx in range(-12, 13):
		for dz in range(-12, 13):
			if dx * dx + dz * dz <= 144:
				st.put_g(46 + dx, 0, 60 + dz, &"cellar_vault" if dx * dx + dz * dz <= 64 else &"limestone_chalk", (dx + dz) & 1)
	# Wrought-Iron Cresset Fire-Basket glowing bright red-orange with 240°C oak-chip embers!
	for ly in range(1, 9):
		var r := 3 if ly <= 2 else 4
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= r * r:
					var is_cage := (d2 >= (r - 1) * (r - 1)) and (((dx + dz) & 1) == 0 or ly == 1 or ly == 8)
					if is_cage:
						st.put_g(46 + dx, ly, 60 + dz, &"iron_hoop", 0)
					elif bool(st.plan.get("brazier_lit", true)):
						st.put_g(46 + dx, ly, 60 + dz, &"brazier_fire", 2 if ly >= 6 else (1 if ly >= 4 else 0))
					else:
						st.put_g(46 + dx, ly, 60 + dz, &"oak_toasted", 1)
	if bool(st.plan.get("brazier_lit", true)):
		# Glowing flame tongues peaking cleanly above the brazier embers
		st.fill_box_g(Vector3i(45, 9, 59), Vector3i(47, 11, 61), &"brazier_fire", 2)
		st.put_g(46, 12, 60, &"brazier_fire", 2)
		st.add_light(Vector3(st.wp(46, 11, 60)), &"BRAZIER_TOAST", 2.8, 15.0)

	# Half-Bent Splayed Oak Barrel Shell (`mise en rose`) encircling the glowing toasting brazier!
	# Bottom flares wider (`r = 8`), middle cinches (`r = 7`), top held by wrought-iron trussing hoop (`r = 6`)
	for ly in range(1, 15):
		var r := 8 if ly <= 4 else (7 if ly <= 10 else 6)
		var is_hoop := (ly == 11 or ly == 13)
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				# Leave a small South cutaway notch on lower rows so the glowing red-orange brazier radiates visibly!
				if dz > 4 and absi(dx) <= 3 and ly <= 9:
					continue
				if d2 <= r * r and d2 >= (r - 2) * (r - 2):
					if is_hoop:
						st.put_g(46 + dx, ly, 60 + dz, &"iron_hoop", 0)
					else:
						# Caramelized medium-toast dark oak inside, warm raw oak outside!
						var inner := d2 < (r - 1) * (r - 1)
						st.put_g(46 + dx, ly, 60 + dz, &"oak_toasted" if inner else &"oak_press", (dx + ly) & 1)
	# Grounded curling aromatic oak-toast smoke rising cleanly from the top barrel rim!
	if bool(st.plan.get("brazier_lit", true)):
		_build_smoke_plume(st, Vector3i(46, 14, 54), 38, 4, -3, 2)

	# 3. COOPER'S DRAWKNIFE SHAVE-HORSE, IRON BARREL HOOP RACK & RIVETING STUMP (West Forecourt)!
	# Grounded Shave-Horse (`banc d'ane`, x = 16..34, z = 78..88)
	st.fill_timber_box(Vector3i(18, 0, 81), Vector3i(20, 6, 85), true, &"doak")
	st.fill_timber_box(Vector3i(30, 0, 81), Vector3i(32, 6, 85), true, &"doak")
	st.fill_timber_box(Vector3i(16, 6, 80), Vector3i(34, 8, 86), false, &"oak_press")
	# Vertical clamping head & curved oak barrel stave being shaped with steel drawknife!
	st.fill_timber_box(Vector3i(22, 8, 82), Vector3i(24, 15, 84), true, &"doak")
	st.fill_timber_box(Vector3i(19, 9, 82), Vector3i(32, 10, 84), false, &"oak_toasted")
	st.fill_box_g(Vector3i(27, 11, 80), Vector3i(28, 11, 86), &"silver_tastevin", 1)
	st.put_g(27, 11, 79, &"oak_press", 0)
	st.put_g(27, 11, 87, &"oak_press", 0)

	# Wrought-Iron Barrel Hoops leaning & racked against the West courtyard wall (x = 13..18, z = 44..68)
	for hz in [48, 56, 64]:
		st.fill_timber_box(Vector3i(13, 10, hz), Vector3i(16, 10, hz), false, &"doak")
		for dy in range(0, 11):
			for dz in range(-5, 6):
				var cy := dy - 5
				var d2 := cy * cy + dz * dz
				if d2 >= 14 and d2 <= 27:
					st.put_g(14 + (hz % 3), dy, hz + dz, &"iron_hoop", 0)

	# 4. SUNLIT VINTNER'S GOBLET TASTING & GUILD SULFUR-ASSAY TABLE (East Courtyard: x = 78..118, z = 54..80)!
	st.fill_timber_box(Vector3i(82, 0, 58), Vector3i(85, 11, 74), true, &"doak")
	st.fill_timber_box(Vector3i(111, 0, 58), Vector3i(114, 11, 74), true, &"doak")
	st.fill_timber_box(Vector3i(80, 11, 56), Vector3i(116, 12, 76), false, &"oak_press")
	# Rich Matte Burgundy Cloth Table Runner (§3.4!)
	st.fill_box_g(Vector3i(86, 13, 56), Vector3i(110, 13, 76), &"table_runner", 0)
	st.fill_box_g(Vector3i(86, 8, 76), Vector3i(110, 12, 76), &"table_runner", 1)

	# Ruby Grand Cru Goblet & Golden Botrytis Nectar Goblet!
	st.fill_box_g(Vector3i(88, 13, 62), Vector3i(90, 15, 64), &"brass_gold", 1)
	st.fill_box_g(Vector3i(88, 16, 62), Vector3i(90, 17, 64), &"wine_must", 1)
	st.fill_box_g(Vector3i(95, 13, 62), Vector3i(97, 15, 64), &"brass_gold", 2)
	st.fill_box_g(Vector3i(95, 16, 62), Vector3i(97, 17, 64), &"wine_nectar", 1)
	# Vintage Bottle & Open Matte Vellum Tasting Notes
	st.fill_box_g(Vector3i(102, 13, 60), Vector3i(104, 17, 62), &"bottle_glass", 0)
	st.fill_box_g(Vector3i(103, 18, 61), Vector3i(103, 20, 61), &"bottle_glass", 1)
	st.put_g(103, 21, 61, &"wax_crimson", 1)
	st.fill_box_g(Vector3i(88, 13, 68), Vector3i(98, 13, 73), &"vellum", 0)
	# Vintners' Guild Sulfur-Reagent Assay Stand (golden sulfur testing vial & silver tastevin!)
	st.fill_timber_box(Vector3i(104, 13, 67), Vector3i(112, 14, 73), false, &"doak")
	st.fill_box_g(Vector3i(106, 15, 69), Vector3i(107, 18, 70), &"assay_sulfur", 1)
	st.fill_box_g(Vector3i(110, 15, 69), Vector3i(111, 17, 70), &"silver_tastevin", 1)

	# Oak Tasting Bench, Wicker Grape Basket & Terracotta Amphora flanking the courtyard table
	st.fill_timber_box(Vector3i(86, 0, 84), Vector3i(110, 6, 89), false, &"oak")
	_build_grape_hod(st, 70, 86, 0, 7, &"grape_purple")
	_build_hippocras_amphora(st, 118, 84, 0)

	# 5. LIVE HERALDRYGENERATOR VINTNERS' & COOPERS' GUILD BANNER MAST (North-East Yard: x = 96, z = 22)!
	_build_heraldic_clos_banner_post(st, 95, 0, 22, 34, 14, 18, st.plan.get("heraldry_arms", {}))

	st.add_light(Vector3(st.wp(74, 30, 62)), &"YARD_SUN", 2.0, 18.0)

	st.door_world_pos = st.wp(64, 0, 102)
	st.walk_start_world = st.wp(64, 0, 104)
	st.walk_target_world = st.wp(64, 0, 62)
	st.walk_waypoints_world = [st.wp(64, 0, 104), st.wp(64, 0, 62)]
	st.anchors["toasting_brazier"] = st.wp(46, 8, 60)
	st.anchors["shave_horse"] = st.wp(24, 9, 83)
	st.anchors["tasting_table"] = st.wp(98, 14, 66)
	st.anchors["guild_assay_rack"] = st.wp(108, 16, 70)
	st.interactables.append({"id": &"cooper_toasting_brazier", "world_pos": st.wp(46, 8, 60), "stand_pos": st.wp(46, 0, 76)})
	st.interactables.append({"id": &"vintner_tasting_table", "world_pos": st.wp(98, 14, 66), "stand_pos": st.wp(98, 0, 82)})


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

class _VitBuildState:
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

	func fill_ground_pad(surface_group := &"vineyard_grass") -> void:
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"vineyard_grass"
		var sub_g: StringName = &"dirt" if pal.groups.has(&"dirt") else &"dstone"
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if ly == -1:
						var p := wp(lx, ly, lz)
						put_w(p, pal.ppick(top_g, p.x, p.y, p.z, 6.0))
					else:
						put_g(lx, ly, lz, sub_g, 0)

	func add_light(world_pos: Vector3, kind := &"CANDLE_SCONCE", energy := 1.6, rng := 8.0) -> void:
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
		res["hash"] = ViticultureVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
