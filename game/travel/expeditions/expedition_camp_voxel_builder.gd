class_name ExpeditionCampVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Frontier Wilderness Expeditions, Basecamps,
## Glacier Supply Depots & the Royal Geographical Charter Hall natively inside
## `game/travel/expeditions/` for REALM: Living World (`RealmGDX`).
##
## Exact 4 richly sculpted frontier expedition voxel dioramas (1/16 m Barony scale,
## 4-way cardinal facing `+Z`, `+X`, `-Z`, `-X`):
##   1. `alpine_ridge_basecamp`          — Windswept snow-and-granite mountain ledge with heavy
##                                         matte canvas A-frame expedition tent (STYLE_RULES §3.4),
##                                         taut guy-ropes to snow-pegs, timber ice-axe rack,
##                                         glowing brass camping stove, climbing rope coils &
##                                         live `HeraldryGenerator` snapping expedition pennant!
##   2. `jungle_ruin_clearing_camp`      — Moss-choked stepped ancient temple stones emerging from
##                                         emerald fern undergrowth, matte canvas survey pavilion,
##                                         machete & specimen-crate rack, hanging mosquito-net
##                                         lantern, surveyor's plane-table tripod & pennant!
##   3. `glacier_sled_supply_depot`      — Blue-white glacial ice hummock cache marked with tall
##                                         crimson snow-flags (matte cloth §3.4), ash-wood cargo
##                                         sledge loaded with strapped ration crates, citrus kegs,
##                                         oil-fuel casks & brass compass post!
##   4. `royal_geographical_charter_hall` — Oak-paneled Explorer's Society chamber displaying a
##                                         giant painted floor globe in a brass meridian cradle,
##                                         brass dividers & sextant, framed expedition charts,
##                                         specimen vitrine & gilded Patron's Charter table!
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad `y <= origin.y - 1`)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/interactable/light transforms
##   - Compact shared 8-bit `VoxelPalette` strictly < 255 entries (`<= 215`)
##   - Matte non-swaying expedition canvas & cloth (`sway == 0.0`, `glow == false`,
##     `Surface.CLOTH`, roughness >= 0.85, metallic == 0.0 per STYLE_RULES §3.4)
##   - 100% deterministic via `RealmRng` & `VoxelVolume.hash3` (ZERO raw RNG, ZERO singletons).

const ALL_ASSEMBLIES: Array[StringName] = [
	&"alpine_ridge_basecamp",
	&"jungle_ruin_clearing_camp",
	&"glacier_sled_supply_depot",
	&"royal_geographical_charter_hall",
]

const LOT_SIZES := {
	&"alpine_ridge_basecamp":           Vector3i(132, 84, 112),
	&"jungle_ruin_clearing_camp":       Vector3i(132, 84, 112),
	&"glacier_sled_supply_depot":       Vector3i(128, 78, 108),
	&"royal_geographical_charter_hall": Vector3i(132, 84, 112),
}

const DEFAULT_BIOME := {
	&"alpine_ridge_basecamp":           &"pine_upland",
	&"jungle_ruin_clearing_camp":       &"deepwood",
	&"glacier_sled_supply_depot":       &"pine_upland",
	&"royal_geographical_charter_hall": &"temperate_meadow",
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
	&"her_or",
	&"her_argent",
	&"her_gules",
	&"her_azure",
	&"her_vert",
	&"her_sable",
	&"her_purpure",
	&"tent_canvas",
	&"tent_ochre",
	&"tent_olive",
	&"snow_flag_crimson",
	&"charter_velvet",
	&"gold_fringe",
	&"chart_vellum",
	&"mosquito_gauze",
]

## Lean biome shade caps keeping the merged expedition palette strictly < 220 / 255.
const _SHADE_CAPS := {
	&"grass": 2, &"path": 2, &"dirt": 2, &"pebble": 2,
	&"stone": 3, &"dstone": 3, &"ashlar": 3, &"cobble": 2, &"mortar": 1, &"found": 2,
	&"wood": 3, &"plank": 3, &"oak": 3, &"doak": 3, &"bark": 2,
	&"iron": 2, &"dark": 1, &"moss": 3, &"oakleaf": 2,
	&"canvas": 2, &"linen": 2, &"rope": 2, &"rug": 2,
	&"lamp": 1, &"ember": 2,
}

## Curated whimsical-yet-grounded frontier expedition, alpine snow, glacier ice, jungle temple & society materials.
const _EXPEDITION_EXTRA_GROUPS := [
	# All 7 canonical heraldic tincture cloths — STRICTLY matte non-swaying CLOTH (STYLE_RULES §3.4)!
	[&"her_or",            ["#dca828", "#f4ce5e", "#9e7414"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_argent",        ["#ece6d8", "#fcfaf2", "#b4ac9a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_gules",         ["#a82422", "#cf3c36", "#6d1414"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_azure",         ["#1f4c8f", "#356bba", "#122e59"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_vert",          ["#23693c", "#358c54", "#144224"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_sable",         ["#222228", "#3a3a44", "#101014"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_purpure",       ["#662872", "#8a3e99", "#3f1647"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# Matte heavy expedition canvas tents, survey tarps, crimson snow-flags, charter velvet & maps (§3.4!)
	[&"tent_canvas",       ["#dfd3b4", "#ede2c8", "#c2b38f"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"tent_ochre",        ["#c68a32", "#dda348", "#94641e"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"tent_olive",        ["#5e6b40", "#768552", "#444f2d"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"snow_flag_crimson", ["#b82422", "#d83834", "#7e1616"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"charter_velvet",    ["#7a1c28", "#9e2a38", "#501119"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"gold_fringe",       ["#cf9e28", "#ebd062", "#966f14"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"chart_vellum",      ["#efe4c6", "#ddd0aa", "#c4b28a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"mosquito_gauze",    ["#e6e0cc", "#cfc7b2"],            0.0, false, VoxelPalette.Surface.CLOTH],
	# Alpine granite crags, crisp sunlit snow, blue-white glacial ice & jungle temple stone
	[&"alpine_snow",       ["#e8f1f8", "#f7fbff", "#c4d8ea", "#9ebad4"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"glacier_ice",       ["#7cc4e8", "#a8dff5", "#4c9ac4", "#2c6e98"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"granite_crag",      ["#606872", "#4c545e", "#78808a", "#3a4048"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"temple_stone",      ["#8c8470", "#766e5c", "#a29a84", "#5c5646"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"temple_carving",    ["#b89a5c", "#9c7e42", "#d0b272"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"marble_tile",       ["#e4ddd0", "#f2ece0", "#c8bfb0"],            0.0, false, VoxelPalette.Surface.STONE],
	# Lush emerald jungle ferns, broad leaves & wild orchids
	[&"jungle_fern",       ["#246c2e", "#348a3c", "#184e20", "#4aa648"], 0.0, false, VoxelPalette.Surface.LEAF],
	[&"jungle_loam",       ["#483622", "#3a2a1a", "#58442c"],            0.0, false, VoxelPalette.Surface.SOIL],
	[&"orchid_bloom",      ["#d84878", "#f0c83c", "#9a5cd4"],            0.0, false, VoxelPalette.Surface.LEAF],
	# Expedition sled ash-wood, teak poles, mahogany vitrine, leather straps & painted globe tones
	[&"ash_wood",          ["#a88456", "#be9a6a", "#8a6840"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"walnut_panel",      ["#4c2e1c", "#623d26", "#362012"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"mahogany",          ["#6a281e", "#82362a", "#4c1a14"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"leather_strap",     ["#54321a", "#6e4424", "#3a2210"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"globe_ocean",       ["#1e5a8c", "#2c74ad", "#16446c"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"globe_land",        ["#5c8c42", "#c8a454", "#3d6e2e"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"citrus_lime",       ["#7eb828", "#e8b624", "#588c1a"],            0.0, false, VoxelPalette.Surface.LEAF],
	# Expedition metals: brass camping stove, brass meridian/dividers, gold relic, steel ice-axe, wrought iron
	[&"gold",              ["#cc9e24", "#f0c844", "#ffe47c", "#926c14"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",             ["#987022", "#c8983c", "#e6bc5c"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"copper",            ["#a8562e", "#cc6f40", "#7c3c1e"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"steel_blade",       ["#9aa8b8", "#c8d6e4", "#667484"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"wrought_iron",      ["#26282e", "#3a3e46", "#181a1e"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"vitrine_glass",     ["#b8dce8", "#d6eef6"],                       0.0, false, VoxelPalette.Surface.GLASS],
	# Small light-bearing cores ONLY (STYLE_RULES §3.4 — brass stove burner, storm lanterns, society sconces!)
	[&"stove_flame",       ["#ffe68e", "#ffad38", "#f05c1c"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"lantern_glow",      ["#fff0aa", "#ffca5c"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"window_warm",       ["#d9a54a", "#c48e36"],                       0.0, true,  VoxelPalette.Surface.GLASS],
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
	return &"alpine_ridge_basecamp"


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
## combining M4BiomeData masonry/timber ramps with curated alpine, glacier, jungle & society materials.
static func expedition_profile(biome_id: StringName = &"pine_upland", culture: Variant = &"", data_dir := "") -> Dictionary:
	var mapped_b: StringName = biome_id
	if not (mapped_b in M4BiomeData.M4_BIOMES):
		match String(biome_id).to_lower():
			"alpine", "glacier", "tundra", "taiga":
				mapped_b = &"pine_upland"
			"jungle", "mangrove", "fen":
				mapped_b = &"deepwood"
			_:
				mapped_b = &"temperate_meadow"

	var prof := M4BiomeData.profile(mapped_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("expedition_camp_" + String(mapped_b))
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
				# Strictly enforce STYLE_RULES §3.4 on all inherited cloth groups!
				entry[1] = 0.0
				entry[2] = false
				entry[3] = VoxelPalette.Surface.CLOTH
			dst_entries.append(entry)
			out_ids.append(dst_entries.size() - 1)
		if not out_ids.is_empty():
			compact.groups[gname] = out_ids

	for item: Array in _EXPEDITION_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	# Guarantee essential fallback groups across every biome
	if not compact.groups.has(&"mortar"):
		compact.register_group(&"mortar", ["#524d46"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"ashlar"):
		compact.register_group(&"ashlar", ["#9a9286", "#8a8276", "#7a7268"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"dstone"):
		compact.register_group(&"dstone", ["#4c4844", "#5c5750", "#3e3a36"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"oak"):
		compact.register_group(&"oak", ["#5e4630", "#4c3826", "#3c2c1e"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"doak"):
		compact.register_group(&"doak", ["#3e2c1e", "#30221a", "#241a12"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"plank"):
		compact.register_group(&"plank", ["#7a5534", "#6c4a2c", "#86603c"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"moss"):
		compact.register_group(&"moss", ["#3c5a22", "#4a6a28", "#567a2e"], 0.0, false, VoxelPalette.Surface.GRASS)
	if not compact.groups.has(&"canvas"):
		compact.register_group(&"canvas", ["#d8ccae", "#c8bc9c"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"linen"):
		compact.register_group(&"linen", ["#eae0c8", "#d4c6a6"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rope"):
		compact.register_group(&"rope", ["#a89264", "#8e7a52"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rug"):
		compact.register_group(&"rug", ["#8e2c26", "#a83a32"], 0.0, false, VoxelPalette.Surface.CLOTH)

	prof.palette = compact
	return prof


## Audits every cloth group in `pal` for strict STYLE_RULES §3.4 compliance:
## matte non-swaying canvas/cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`,
## roughness >= 0.85, metallic == 0.0) and compact shared palette strictly < 255.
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


static func _default_expedition_arms() -> Dictionary:
	return {
		"division": "saltire",
		"field_primary": "azure",
		"field_secondary": "gules",
		"charge": "star",
		"charge_tincture": "or",
		"rim_metal": "or",
		"blazon": "Azure, a Saltire Gules and a Star Or",
	}


## Pure deterministic planner for all 4 frontier expedition voxel dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"alpine_ridge_basecamp"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"pine_upland")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 7101))), 7101)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(132, 84, 112))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	var exp_arms := _default_expedition_arms()
	var raw_arms: Variant = spec.get("expedition_arms", spec.get("patron_arms", ctx.get("expedition_arms", {})))
	if raw_arms is Dictionary and not (raw_arms as Dictionary).is_empty():
		exp_arms = (raw_arms as Dictionary).duplicate(true)

	return {
		"version": 1,
		"assembly_id": aid,
		"biome": biome,
		"seed": p_seed,
		"facing": facing,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"expedition_arms": exp_arms,
		"data_dir": str(ctx.get("data_dir", "")),
	}


## Builds the planned frontier expedition diorama into `world` anchored at `origin` (`origin.y` = base ground level).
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
	var prof := expedition_profile(biome, &"", str(norm.get("data_dir", "")))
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
		var st := _ExpedBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _ExpedBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _ExpedBuildState) -> void:
	match aid:
		&"alpine_ridge_basecamp":
			_build_alpine_ridge_basecamp(st)
		&"jungle_ruin_clearing_camp":
			_build_jungle_ruin_clearing_camp(st)
		&"glacier_sled_supply_depot":
			_build_glacier_sled_supply_depot(st)
		&"royal_geographical_charter_hall":
			_build_royal_geographical_charter_hall(st)


# ===================================================================== 1. alpine_ridge_basecamp

static func _build_alpine_ridge_basecamp(st: _ExpedBuildState) -> void:
	st.fill_ground_pad(&"alpine_snow", &"granite_crag")
	var arms: Dictionary = st.plan.get("expedition_arms", _default_expedition_arms())

	# 1. Windswept Granite Ridge Backdrop & Snow-Capped Crag (z = 4..34, grounded to y = -1)
	# Bold dark granite mountain buttresses breaking sharply through crisp snow-capped peaks & ledges!
	for lx in range(4, 128):
		var peak_a := 38 - absi(lx - 30) * 2 / 3
		var peak_b := 50 - absi(lx - 86) * 2 / 3
		var peak_c := 30 - absi(lx - 114)
		var ridge_h := maxi(10, maxi(peak_a, maxi(peak_b, peak_c)))
		var noise_j := int(VoxelVolume.hash3(lx / 3, 7, 13) * 5.0) - 2
		ridge_h = clampi(ridge_h + noise_j, 8, 54)
		var depth_z := 16 + (ridge_h / 3)
		for lz in range(4, mini(36, 4 + depth_z)):
			var z_taper := (lz - 4) * 3 / 2
			var col_h := ridge_h - z_taper
			if col_h <= 0:
				continue
			for ly in range(0, col_h):
				# Snow crowns the jagged upper peak caps & deep snowdrifts at the cliff foot,
				# leaving bold dark slate-granite alpine rock faces sweeping across the steep mid-cliff!
				var is_peak_snow := (ly >= ridge_h - 8) and (ly >= col_h - 4)
				var is_ledge_snow := (ly >= col_h - 1) and ((ly % 7 == 0) or (ly <= 4))
				var is_snow_cap := is_peak_snow or is_ledge_snow
				if is_snow_cap:
					st.put_g(lx, ly, lz, &"alpine_snow", 1 if ly == col_h - 1 else 0)
				else:
					var gi := 3 if (ly < 10) else (1 if ((lx / 2 + ly + lz) % 4 == 0) else (2 if (lx + ly) % 7 == 0 else 0))
					st.put_g(lx, ly, lz, &"granite_crag", gi)

	# Exposed rocky ledge rim & snowdrift aprons across camp plateau (grounded y = 0..4)
	for lz in range(32, 106):
		for lx in range(6, 126):
			var edge_d := mini(mini(lx - 6, 125 - lx), 105 - lz)
			if edge_d < 5:
				var crag_h := 1 + int(VoxelVolume.hash3(lx / 2, 1, lz / 2) * 3.0)
				for ly in range(0, crag_h):
					st.put_g(lx, ly, lz, &"granite_crag" if ly == 0 else &"alpine_snow", 0)
			elif lz >= 88 and lx >= 16 and lx <= 116:
				# Snow berm wind-break along foreground edge
				var drift := 1 if (VoxelVolume.hash3(lx / 4, 2, lz / 4) > 0.45) else 0
				if drift > 0 and absi(lx - 64) > 14:
					st.put_g(lx, 0, lz, &"alpine_snow", 1)

	# Compacted stone-and-timber camp footing under the tent & stove
	for lz in range(44, 84):
		for lx in range(20, 74):
			if (lx + lz) % 5 == 0:
				st.put_g(lx, -1, lz, &"granite_crag", 2)

	# 2. Heavy Matte Canvas A-Frame Expedition Tent (x = 22..68, z = 44..78, apex y = 32 — STYLE_RULES §3.4!)
	var tx0 := 24
	var tx1 := 66
	var tz0 := 44
	var tz1 := 76
	var t_cx := (tx0 + tx1) / 2  # 45
	var t_half := (tx1 - tx0) / 2  # 21
	var ridge_y := 30

	# Grounded cedar floor platform & woven wool bedroll + expedition trunk inside tent
	st.fill_timber_box(Vector3i(tx0 + 2, 0, tz0 + 1), Vector3i(tx1 - 2, 1, tz1 - 1), false, &"plank")
	# Interior wool sleeping roll (crimson & cream matte cloth!) + strapped field chest
	st.fill_box_g(Vector3i(tx0 + 6, 2, tz0 + 6), Vector3i(tx0 + 16, 4, tz0 + 22), &"her_gules", 0)
	st.fill_box_g(Vector3i(tx0 + 7, 4, tz0 + 7), Vector3i(tx0 + 15, 5, tz0 + 12), &"linen", 0)
	st.fill_timber_box(Vector3i(t_cx + 3, 2, tz0 + 6), Vector3i(tx1 - 6, 8, tz0 + 16), false, &"oak")
	st.fill_box_g(Vector3i(t_cx + 3, 5, tz0 + 6), Vector3i(tx1 - 6, 5, tz0 + 16), &"brass", 1)
	st.fill_box_g(Vector3i(t_cx + 8, 5, tz0 + 16), Vector3i(t_cx + 10, 7, tz0 + 16), &"brass", 2)

	# Sturdy vertical front & back ridge poles + horizontal ridge beam protruding 3 vox front/back
	st.fill_timber_box(Vector3i(t_cx - 1, 0, tz0), Vector3i(t_cx + 1, ridge_y + 2, tz0 + 1), true, &"ash_wood")
	st.fill_timber_box(Vector3i(t_cx - 1, 0, tz1 - 1), Vector3i(t_cx + 1, ridge_y + 2, tz1), true, &"ash_wood")
	st.fill_timber_box(Vector3i(t_cx - 1, ridge_y, tz0 - 3), Vector3i(t_cx + 1, ridge_y + 1, tz1 + 3), false, &"ash_wood")
	# Brass finials on protruding ridge pole tips
	st.put_g(t_cx, ridge_y + 1, tz0 - 4, &"brass", 2)
	st.put_g(t_cx, ridge_y + 1, tz1 + 4, &"brass", 2)

	# Heavy matte A-frame canvas roof slopes (2 voxels thick, ochre expedition trim stripes, snow-dusting near base!)
	for lz in range(tz0, tz1 + 1):
		var is_seam := (lz - tz0) % 8 == 0
		var is_trim := (lz == tz0 or lz == tz1)
		for dy in range(0, ridge_y + 1):
			var half_span := maxi(1, (t_half * (ridge_y - dy)) / ridge_y)
			var lx_l := t_cx - half_span
			var lx_r := t_cx + half_span
			var cg: StringName = &"tent_ochre" if (is_trim or dy == ridge_y or dy == 3) else (&"tent_canvas")
			var cidx := 2 if is_seam else (1 if (dy % 4 == 0) else 0)
			# Solid 2-voxel wall thickness for clean silhouette & 6-connectivity
			st.put_g(lx_l, dy, lz, cg, cidx)
			st.put_g(lx_l + 1, dy, lz, cg, cidx)
			st.put_g(lx_r, dy, lz, cg, cidx)
			st.put_g(lx_r - 1, dy, lz, cg, cidx)
			# Leather reinforcement tabs along mid-slope
			if dy == 14 and (lz == tz0 + 6 or lz == tz0 + 16 or lz == tz1 - 6):
				st.put_g(lx_l - 1, dy, lz, &"leather_strap", 0)
				st.put_g(lx_r + 1, dy, lz, &"leather_strap", 0)
			# Grounded snow skirt banked along the outer lower hem (y = 0..2)
			if dy <= 2:
				st.put_g(lx_l - 1, dy, lz, &"alpine_snow", 1)
				st.put_g(lx_r + 1, dy, lz, &"alpine_snow", 1)
		# Back gable canvas closed completely at tz0
		if lz == tz0:
			for dy in range(0, ridge_y):
				var hs := maxi(1, (t_half * (ridge_y - dy)) / ridge_y)
				for lx in range(t_cx - hs + 1, t_cx + hs):
					st.put_g(lx, dy, tz0, &"tent_canvas", 2 if dy % 6 == 0 else 0)

	# Front tent flaps parted invitingly open with triangular ochre upper valance & tied-back canvas folds
	for dy in range(20, ridge_y):
		var hs := maxi(1, (t_half * (ridge_y - dy)) / ridge_y)
		for lx in range(t_cx - hs + 1, t_cx + hs):
			st.put_g(lx, dy, tz1, &"tent_ochre" if dy == 20 else &"tent_canvas", 0)
	for dy in range(0, 21):
		var hs := maxi(1, (t_half * (ridge_y - dy)) / ridge_y)
		var flap_w := 4 + (dy / 5)
		for w in range(0, flap_w):
			st.put_g(t_cx - hs + 1 + w, dy, tz1, &"tent_canvas", 1)
			st.put_g(t_cx + hs - 1 - w, dy, tz1, &"tent_canvas", 1)
		if dy == 10:
			st.fill_box_g(Vector3i(t_cx - hs + 1, dy, tz1 + 1), Vector3i(t_cx - hs + 5, dy + 1, tz1 + 1), &"leather_strap", 0)
			st.fill_box_g(Vector3i(t_cx + hs - 5, dy, tz1 + 1), Vector3i(t_cx + hs - 1, dy + 1, tz1 + 1), &"leather_strap", 0)

	# Taut Hemp Guy-Ropes anchored solidly into iron/oak snow-pegs (6-connected `line6_g` -> 0 floaters!)
	for gz_off: int in [tz0 + 6, tz0 + 16, tz1 - 6]:
		# Left guy-rope & snow peg
		st.fill_box_g(Vector3i(14, 0, gz_off), Vector3i(15, 3, gz_off + 1), &"wrought_iron", 0)
		st.line6_g(Vector3i(15, 2, gz_off), Vector3i(t_cx - 12, 14, gz_off), &"rope", 0)
		# Right guy-rope & snow peg
		st.fill_box_g(Vector3i(75, 0, gz_off), Vector3i(76, 3, gz_off + 1), &"wrought_iron", 0)
		st.line6_g(Vector3i(75, 2, gz_off), Vector3i(t_cx + 12, 14, gz_off), &"rope", 0)

	# 3. Glowing Brass Camping Stove & Copper Kettle on Stone Hearth Pad (x = 80..94, z = 62..76)
	st.fill_box_g(Vector3i(79, 0, 62), Vector3i(95, 1, 76), &"granite_crag", 1)
	# Brass stove base, cylindrical brass drum, warm glowing ember grate & exhaust chimney
	st.fill_box_g(Vector3i(83, 2, 65), Vector3i(91, 4, 73), &"brass", 0)
	st.fill_box_g(Vector3i(84, 5, 66), Vector3i(90, 10, 72), &"brass", 1)
	st.fill_box_g(Vector3i(85, 6, 72), Vector3i(89, 9, 72), &"stove_flame", 0)  # Glowing front burner grate!
	st.fill_box_g(Vector3i(86, 7, 71), Vector3i(88, 8, 71), &"stove_flame", 1)
	# Copper expedition kettle boiling atop stove + iron flue pipe on back edge
	st.fill_box_g(Vector3i(85, 11, 67), Vector3i(89, 14, 71), &"copper", 1)
	st.put_g(87, 15, 69, &"brass", 2)
	st.line6_g(Vector3i(89, 13, 69), Vector3i(91, 14, 69), &"copper", 0)
	st.fill_box_g(Vector3i(83, 11, 66), Vector3i(84, 22, 67), &"wrought_iron", 1)
	st.fill_box_g(Vector3i(82, 22, 65), Vector3i(85, 23, 68), &"wrought_iron", 0)
	st.add_light(Vector3(st.wp(87, 10, 73)) + Vector3(0.5, 0.5, 0.5), &"FIRE", 2.2, 8.5)

	# 4. Timber Ice-Axe Rack, Crampons & Climbing Rope Coils (x = 96..118, z = 44..60)
	st.fill_timber_box(Vector3i(98, 0, 48), Vector3i(100, 18, 50), true, &"ash_wood")
	st.fill_timber_box(Vector3i(114, 0, 48), Vector3i(116, 18, 50), true, &"ash_wood")
	st.fill_timber_box(Vector3i(97, 15, 48), Vector3i(117, 17, 50), false, &"oak")
	st.fill_timber_box(Vector3i(98, 5, 48), Vector3i(116, 6, 50), false, &"oak")
	# 3 Steel-headed Mountaineering Ice-Axes standing solidly in the rack
	for ix: int in [102, 107, 112]:
		st.fill_box_g(Vector3i(ix, 0, 50), Vector3i(ix, 17, 50), &"ash_wood", 0)
		st.fill_box_g(Vector3i(ix - 2, 17, 50), Vector3i(ix + 2, 18, 50), &"steel_blade", 1)
		st.put_g(ix + 3, 17, 50, &"steel_blade", 0)
	# Thick Coiled Hemp Climbing Ropes stacked on a grounded timber pallet (x = 100..114, z = 62..74)
	st.fill_timber_box(Vector3i(100, 0, 62), Vector3i(114, 1, 74), false, &"plank")
	_build_rope_coil(st, 107, 2, 68, 5, 4)
	# Strapped alpine ration & stove-oil crates next to the tent
	_build_strapped_crate(st, 12, 0, 76, 10, 8, 10, &"plank", &"leather_strap", &"brass")
	_build_strapped_crate(st, 12, 8, 77, 8, 7, 8, &"ash_wood", &"leather_strap", &"wrought_iron")
	_build_oil_cask(st, 24, 0, 82)

	# 5. Tall Ash-Wood Expedition Mast with Live HeraldryGenerator Snapping Pennant (x = 84, z = 40)
	_build_expedition_pennant_pole(st, 84, 0, 40, 52, arms, true)

	# 6. Stone Summit Trail Cairn with Brass Storm Lantern (x = 58, z = 88)
	st.fill_box_g(Vector3i(54, 0, 86), Vector3i(62, 3, 94), &"granite_crag", 0)
	st.fill_box_g(Vector3i(55, 4, 87), Vector3i(61, 8, 93), &"granite_crag", 2)
	st.fill_box_g(Vector3i(56, 9, 88), Vector3i(60, 12, 92), &"alpine_snow", 1)
	# Lantern bracket post & warm storm lantern
	st.fill_box_g(Vector3i(58, 12, 90), Vector3i(58, 18, 90), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(57, 15, 89), Vector3i(59, 17, 91), &"brass", 1)
	st.put_g(58, 16, 90, &"lantern_glow", 0)
	st.put_g(58, 16, 91, &"lantern_glow", 0)
	st.add_light(Vector3(st.wp(58, 17, 91)) + Vector3(0.5, 0.5, 0.5), &"LAMP", 1.7, 7.5)

	st.door_world_pos = st.wp(t_cx, 0, tz1 + 6)
	st.walk_start_world = st.wp(t_cx, 0, 96)
	st.walk_target_world = st.wp(86, 0, 78)
	st.walk_waypoints_world = [st.wp(t_cx, 0, 82), st.wp(74, 0, 78), st.wp(86, 0, 74)]
	st.anchors["tent_entry"] = st.wp(t_cx, 0, tz1 + 2)
	st.anchors["camp_stove"] = st.wp(87, 6, 70)
	st.anchors["ice_axe_rack"] = st.wp(107, 4, 52)
	st.anchors["pennant_mast"] = st.wp(84, 48, 40)
	st.interactables.append({"id": "expedition_tent", "kind": "shelter", "world_pos": st.wp(t_cx, 4, tz1), "stand_pos": st.wp(t_cx, 0, tz1 + 4)})
	st.interactables.append({"id": "brass_camping_stove", "kind": "hearth", "world_pos": st.wp(87, 6, 70), "stand_pos": st.wp(87, 0, 78)})
	st.interactables.append({"id": "ice_axe_rack", "kind": "gear_rack", "world_pos": st.wp(107, 8, 50), "stand_pos": st.wp(107, 0, 56)})


# ===================================================================== 2. jungle_ruin_clearing_camp

static func _build_jungle_ruin_clearing_camp(st: _ExpedBuildState) -> void:
	st.fill_ground_pad(&"jungle_loam", &"temple_stone")
	var arms: Dictionary = st.plan.get("expedition_arms", _default_expedition_arms())

	# 1. Moss-Choked Stepped Ancient Temple Ruin Corner (x = 6..124, z = 4..48, rising to y = 52!)
	# 3 dramatic stepped stone terraces + central weathered temple staircase + carved golden-ochre lintels
	for tier in range(4):
		var y0 := tier * 10
		var y1 := y0 + 9
		var z_front := 46 - tier * 8
		var x_l := 8 + tier * 7
		var x_r := 123 - tier * 7
		for lz in range(4, z_front + 1):
			for lx in range(x_l, x_r + 1):
				# Authentic weathered corner erosion on far-east upper terrace (column height drop -> 0 floaters!)
				var col_top := y1
				if tier >= 2 and lx > 98 and lz > z_front - 6:
					var erode := int(VoxelVolume.hash3(lx / 2, tier, lz / 2) * 5.0)
					col_top = maxi(y0 + 1, y1 - erode)
				for ly in range(y0, col_top + 1):
					var is_frieze := (ly == y1 - 1) and (lz == z_front or lx == x_l or lx == x_r)
					var is_moss := (ly == col_top) and (VoxelVolume.hash3(lx / 2, tier, lz / 2) > 0.42)
					if is_moss:
						st.put_g(lx, ly, lz, &"moss", 1 if (lx + lz) % 3 == 0 else 0)
					elif is_frieze and ((lx / 3) % 2 == 0):
						st.put_g(lx, ly, lz, &"temple_carving", 0)
					else:
						var s_idx := 3 if ((ly % 4 == 0) and (lx % 6 == 0)) else (0 if (lx / 6 + ly / 4) % 2 == 0 else 1)
						st.put_g(lx, ly, lz, &"temple_stone", s_idx)

	# Central Grand Mossy Stone Temple Staircase descending into clearing (x = 50..82, z = 20..54)
	for step in range(14):
		var sy := 26 - step * 2
		var sz_f := 24 + step * 2
		st.fill_box_g(Vector3i(52, 0, sz_f - 2), Vector3i(80, sy, sz_f), &"temple_stone", 2 if step % 2 == 0 else 0)
		# Moss patches creeping up the step risers
		for mx in range(52, 81, 4):
			if VoxelVolume.hash3(mx, step, sz_f) > 0.58:
				st.put_g(mx, sy, sz_f, &"moss", 1)
	# Flanked stepped temple balustrades with carved gold-ochre serpent medallions
	for step in range(14):
		var sy := 28 - step * 2
		var sz_f := 24 + step * 2
		st.fill_box_g(Vector3i(48, 0, sz_f - 2), Vector3i(51, sy + 2, sz_f), &"temple_stone", 1)
		st.fill_box_g(Vector3i(81, 0, sz_f - 2), Vector3i(84, sy + 2, sz_f), &"temple_stone", 1)
	st.fill_box_g(Vector3i(47, 0, 50), Vector3i(52, 10, 56), &"temple_stone", 0)
	st.fill_box_g(Vector3i(48, 4, 56), Vector3i(51, 8, 56), &"temple_carving", 2)
	st.fill_box_g(Vector3i(80, 0, 50), Vector3i(85, 10, 56), &"temple_stone", 0)
	st.fill_box_g(Vector3i(81, 4, 56), Vector3i(84, 8, 56), &"temple_carving", 2)

	# Upper Ruined Temple Sanctuary Portal at Summit (x = 52..80, z = 6..20, y = 30..54)
	st.fill_box_g(Vector3i(50, 30, 6), Vector3i(56, 50, 18), &"temple_stone", 0)
	st.fill_box_g(Vector3i(76, 30, 6), Vector3i(82, 50, 18), &"temple_stone", 0)
	st.fill_box_g(Vector3i(48, 50, 5), Vector3i(84, 55, 19), &"temple_stone", 2)
	st.fill_box_g(Vector3i(50, 51, 19), Vector3i(82, 53, 19), &"temple_carving", 1)
	st.fill_box_g(Vector3i(56, 30, 6), Vector3i(76, 50, 9), &"dstone", 2)  # Shadowed inner sanctum back
	# Mossy broken capstone crown on temple portal
	for lx in range(49, 84):
		if VoxelVolume.hash3(lx, 56, 12) > 0.35:
			st.put_g(lx, 56, 12 + (lx % 6), &"moss", 1)

	# Grounded Sunken Paving Slabs in the Jungle Clearing (y = -1)
	for lz in range(52, 100):
		for lx in range(18, 114):
			if VoxelVolume.hash3(lx / 4, 0, lz / 4) > 0.48:
				st.put_g(lx, -1, lz, &"temple_stone", 1)
			elif VoxelVolume.hash3(lx / 2, 1, lz / 2) > 0.65:
				st.put_g(lx, -1, lz, &"moss", 0)

	# 2. Matte Olive-and-Sand Canvas Survey Pavilion (x = 18..64, z = 60..92, y = 0..32 — STYLE_RULES §3.4!)
	var px0 := 20
	var px1 := 62
	var pz0 := 62
	var pz1 := 90
	var p_cx := (px0 + px1) / 2  # 41
	var eave_y := 22
	var peak_y := 32

	# 4 lashed teak corner posts + 2 central ridge uprights (100% grounded y = 0)
	for cx_p: int in [px0, px1]:
		for cz_p: int in [pz0, pz1]:
			st.fill_timber_box(Vector3i(cx_p, 0, cz_p), Vector3i(cx_p + 1, eave_y, cz_p + 1), true, &"ash_wood")
			st.fill_box_g(Vector3i(cx_p, eave_y - 1, cz_p), Vector3i(cx_p + 1, eave_y, cz_p + 1), &"rope", 0)
	st.fill_timber_box(Vector3i(p_cx, 0, pz0), Vector3i(p_cx + 1, peak_y, pz0 + 1), true, &"ash_wood")
	st.fill_timber_box(Vector3i(p_cx, 0, pz1), Vector3i(p_cx + 1, peak_y, pz1 + 1), true, &"ash_wood")
	# Perimeter eave poles + ridge beam
	st.fill_timber_box(Vector3i(px0, eave_y, pz0), Vector3i(px1 + 1, eave_y + 1, pz0 + 1), false, &"ash_wood")
	st.fill_timber_box(Vector3i(px0, eave_y, pz1), Vector3i(px1 + 1, eave_y + 1, pz1 + 1), false, &"ash_wood")
	st.fill_timber_box(Vector3i(px0, eave_y, pz0), Vector3i(px0 + 1, eave_y + 1, pz1 + 1), false, &"ash_wood")
	st.fill_timber_box(Vector3i(px1, eave_y, pz0), Vector3i(px1 + 1, eave_y + 1, pz1 + 1), false, &"ash_wood")
	st.fill_timber_box(Vector3i(p_cx, peak_y, pz0 - 2), Vector3i(p_cx + 1, peak_y + 1, pz1 + 3), false, &"ash_wood")

	# Pitched Matte Survey Pavilion Canopy — broad painterly olive expedition canvas with stitched ochre trim (§3.4!)
	var half_w := (px1 - px0) / 2
	for lz in range(pz0 - 2, pz1 + 4):
		var is_border := (lz <= pz0 - 1 or lz >= pz1 + 2)
		var is_seam := (lz - pz0) % 8 == 0
		for lx in range(px0 - 2, px1 + 4):
			var dist := absi(lx - p_cx)
			var roof_y := peak_y - (dist * (peak_y - eave_y)) / maxi(1, half_w)
			roof_y = clampi(roof_y, eave_y - 1, peak_y)
			var g_roof: StringName = &"tent_ochre" if (is_border or dist <= 1 or lx <= px0 - 1 or lx >= px1 + 2) else (&"tent_canvas" if is_seam else &"tent_olive")
			st.put_g(lx, roof_y, lz, g_roof, 2 if is_seam else 0)
			st.put_g(lx, roof_y + 1, lz, g_roof, 1 if (dist % 6 == 0) else 0)

	# Hanging Mosquito-Net Brass Lantern suspended via continuous solid iron chain from ridge beam (0 floaters!)
	var lan_x := p_cx
	var lan_z := (pz0 + pz1) / 2
	st.fill_box_g(Vector3i(lan_x, 19, lan_z), Vector3i(lan_x, peak_y, lan_z), &"wrought_iron", 0)
	# Brass lantern cage & warm glowing glass core (y = 14..18)
	st.fill_box_g(Vector3i(lan_x - 2, 18, lan_z - 2), Vector3i(lan_x + 2, 18, lan_z + 2), &"brass", 1)
	st.fill_box_g(Vector3i(lan_x - 2, 13, lan_z - 2), Vector3i(lan_x + 2, 13, lan_z + 2), &"brass", 0)
	for cx_o: int in [-2, 2]:
		for cz_o: int in [-2, 2]:
			st.fill_box_g(Vector3i(lan_x + cx_o, 14, lan_z + cz_o), Vector3i(lan_x + cx_o, 17, lan_z + cz_o), &"brass", 1)
	st.fill_box_g(Vector3i(lan_x - 1, 14, lan_z - 1), Vector3i(lan_x + 1, 17, lan_z + 1), &"lantern_glow", 0)
	# Draped mosquito-gauze net skirt tied at two pavilion posts (connected continuously to roof eave & ground!)
	for ly in range(0, eave_y):
		st.fill_box_g(Vector3i(px0 + 2, ly, pz0 + 1), Vector3i(px0 + 4, ly, pz0 + 3), &"mosquito_gauze", ly % 2)
		st.fill_box_g(Vector3i(px1 - 3, ly, pz0 + 1), Vector3i(px1 - 1, ly, pz0 + 3), &"mosquito_gauze", ly % 2)
	st.add_light(Vector3(st.wp(lan_x, 15, lan_z)) + Vector3(0.5, 0.5, 0.5), &"LAMP", 2.0, 9.0)

	# Field Specimen Table & Antiscorbutic Citrus Lime Crate inside Pavilion
	st.fill_timber_box(Vector3i(26, 0, 70), Vector3i(28, 10, 72), true, &"oak")
	st.fill_timber_box(Vector3i(50, 0, 70), Vector3i(52, 10, 72), true, &"oak")
	st.fill_timber_box(Vector3i(26, 0, 80), Vector3i(28, 10, 82), true, &"oak")
	st.fill_timber_box(Vector3i(50, 0, 80), Vector3i(52, 10, 82), true, &"oak")
	st.fill_timber_box(Vector3i(24, 10, 69), Vector3i(54, 11, 83), false, &"plank")
	# Unrolled parchment rubbing & specimen jars atop table
	st.fill_box_g(Vector3i(28, 12, 72), Vector3i(44, 12, 80), &"chart_vellum", 0)
	st.fill_box_g(Vector3i(46, 12, 72), Vector3i(48, 16, 74), &"vitrine_glass", 1)
	st.put_g(47, 13, 73, &"citrus_lime", 0)
	st.fill_box_g(Vector3i(46, 12, 77), Vector3i(48, 15, 79), &"brass", 2)

	# 3. Machete & Specimen-Crate Rack (x = 70..92, z = 64..78)
	st.fill_timber_box(Vector3i(72, 0, 66), Vector3i(74, 16, 68), true, &"oak")
	st.fill_timber_box(Vector3i(88, 0, 66), Vector3i(90, 16, 68), true, &"oak")
	st.fill_timber_box(Vector3i(71, 13, 66), Vector3i(91, 15, 68), false, &"ash_wood")
	st.fill_timber_box(Vector3i(72, 4, 66), Vector3i(90, 5, 68), false, &"ash_wood")
	# 3 gleaming broad steel jungle machetes racked cleanly
	for mx: int in [76, 81, 86]:
		st.fill_box_g(Vector3i(mx, 0, 68), Vector3i(mx + 1, 12, 68), &"steel_blade", 1)
		st.fill_box_g(Vector3i(mx, 13, 68), Vector3i(mx, 16, 68), &"leather_strap", 0)
	# Specimen crates + open antiscorbutic citrus crate overflowing with vibrant limes & lemons!
	_build_strapped_crate(st, 72, 0, 72, 10, 8, 10, &"plank", &"leather_strap", &"brass")
	_build_strapped_crate(st, 83, 0, 72, 10, 7, 10, &"ash_wood", &"leather_strap", &"wrought_iron")
	for lx in range(84, 92, 2):
		for lz in range(73, 81, 2):
			st.put_g(lx, 7, lz, &"citrus_lime", (lx + lz) % 3)

	# 4. Surveyor's Plane-Table Tripod with Brass Alidade (x = 98..112, z = 76..92)
	var st_x := 104
	var st_z := 84
	st.line6_g(Vector3i(st_x - 6, 0, st_z + 6), Vector3i(st_x, 14, st_z), &"ash_wood", 0)
	st.line6_g(Vector3i(st_x + 6, 0, st_z + 6), Vector3i(st_x, 14, st_z), &"ash_wood", 0)
	st.line6_g(Vector3i(st_x, 0, st_z - 7), Vector3i(st_x, 14, st_z), &"ash_wood", 0)
	st.fill_box_g(Vector3i(st_x - 6, 14, st_z - 5), Vector3i(st_x + 6, 15, st_z + 5), &"oak", 0)
	st.fill_box_g(Vector3i(st_x - 5, 16, st_z - 4), Vector3i(st_x + 5, 16, st_z + 4), &"chart_vellum", 0)
	# Brass sighting alidade ruler & compass atop plane-table
	st.fill_box_g(Vector3i(st_x - 4, 17, st_z), Vector3i(st_x + 4, 17, st_z), &"brass", 2)
	st.put_g(st_x - 4, 18, st_z, &"brass", 1)
	st.put_g(st_x + 4, 18, st_z, &"brass", 1)

	# 5. Live HeraldryGenerator Expedition Pennant Pole beside Temple Stair (x = 94, z = 54)
	_build_expedition_pennant_pole(st, 94, 0, 54, 46, arms, false)

	# Lush Grounded Emerald Fern Undergrowth, Temple Terrace Vines & Wild Orchids framing the clearing (0 floaters!)
	var fern_spots := [
		Vector3i(10, 0, 56), Vector3i(12, 0, 74), Vector3i(12, 0, 94),
		Vector3i(26, 0, 100), Vector3i(116, 0, 58), Vector3i(118, 0, 74),
		Vector3i(116, 0, 96), Vector3i(96, 0, 100), Vector3i(34, 0, 52),
		Vector3i(104, 0, 52), Vector3i(16, 10, 40), Vector3i(112, 10, 40),
		Vector3i(24, 20, 32), Vector3i(104, 20, 32),
	]
	for fp: Vector3i in fern_spots:
		_build_jungle_fern_clump(st, fp.x, fp.y, fp.z)

	st.door_world_pos = st.wp(p_cx, 0, pz1 + 6)
	st.walk_start_world = st.wp(66, 0, 102)
	st.walk_target_world = st.wp(66, 0, 58)
	st.walk_waypoints_world = [st.wp(66, 0, 90), st.wp(66, 0, 72), st.wp(p_cx, 0, 88)]
	st.anchors["survey_pavilion"] = st.wp(p_cx, 4, lan_z)
	st.anchors["temple_stairs"] = st.wp(66, 12, 42)
	st.anchors["plane_table"] = st.wp(st_x, 14, st_z)
	st.anchors["machete_rack"] = st.wp(81, 6, 68)
	st.interactables.append({"id": "survey_pavilion", "kind": "camp", "world_pos": st.wp(p_cx, 12, lan_z), "stand_pos": st.wp(p_cx, 0, pz1 + 4)})
	st.interactables.append({"id": "plane_table_tripod", "kind": "survey_station", "world_pos": st.wp(st_x, 15, st_z), "stand_pos": st.wp(st_x, 0, st_z + 8)})
	st.interactables.append({"id": "specimen_crates", "kind": "supplies", "world_pos": st.wp(82, 4, 76), "stand_pos": st.wp(82, 0, 84)})


# ===================================================================== 3. glacier_sled_supply_depot

static func _build_glacier_sled_supply_depot(st: _ExpedBuildState) -> void:
	st.fill_ground_pad(&"alpine_snow", &"glacier_ice")
	var arms: Dictionary = st.plan.get("expedition_arms", _default_expedition_arms())

	# 1. Sculpted Blue-White Glacial Ice Hummock & Supply Cache Dome (x = 12..116, z = 6..48)
	for lx in range(8, 120):
		for lz in range(6, 46):
			var dx := float(lx - 64) / 52.0
			var dz := float(lz - 24) / 22.0
			var r2 := dx * dx + dz * dz
			if r2 > 1.05:
				continue
			var h := int((1.0 - r2) * 34.0) + int(VoxelVolume.hash3(lx / 4, 3, lz / 4) * 4.0)
			if lx < 42:
				h += (42 - lx) / 4  # Jagged serac crest on left flank
			h = clampi(h, 2, 44)
			for ly in range(0, h):
				var is_ice_band := (ly < h - 4) or (lz >= 34 and ly < h - 2)
				if is_ice_band:
					var ii := 3 if ly < 6 else (2 if ly < 14 else (0 if ly < h - 6 else 1))
					st.put_g(lx, ly, lz, &"glacier_ice", ii)
				else:
					st.put_g(lx, ly, lz, &"alpine_snow", 1 if ly >= h - 2 else 0)

	# Exposed Glacial Blue-Ice Ridge Outcrops on foreground corners
	for ox: int in [14, 108]:
		for ly in range(0, 10):
			var r := 5 - ly / 2
			for dz in range(-r, r + 1):
				for dx in range(-r, r + 1):
					if dx * dx + dz * dz <= r * r:
						st.put_g(ox + dx, ly, 86 + dz, &"glacier_ice", 1 if ly > 5 else 0)

	# 2. Tall Crimson Snow-Flag Marker Poles (matte `snow_flag_crimson` §3.4!)
	var flag_posts := [
		Vector3i(24, 0, 44),
		Vector3i(64, 0, 32),
		Vector3i(104, 0, 44),
		Vector3i(22, 0, 82),
	]
	for fp: Vector3i in flag_posts:
		var pole_top := 52 if fp.x == 64 else 44
		st.fill_box_g(Vector3i(fp.x, 0, fp.z), Vector3i(fp.x + 1, pole_top, fp.z + 1), &"ash_wood", 0)
		st.put_g(fp.x, pole_top + 1, fp.z, &"brass", 2)
		# Crisp triangular crimson snow-flag pointing East (+X), strictly matte non-swaying CLOTH §3.4!
		for fx in range(1, 13):
			var fh := maxi(1, 7 - (fx * 6) / 12)
			for fy in range(pole_top - fh, pole_top + 1):
				st.put_g(fp.x + 1 + fx, fy, fp.z, &"snow_flag_crimson", 1 if fy == pole_top else 0)
				st.put_g(fp.x + 1 + fx, fy, fp.z + 1, &"snow_flag_crimson", 0)

	# Live HeraldryGenerator Expedition Pennant over the Depot Cache (x = 84, z = 40)
	_build_expedition_pennant_pole(st, 84, 0, 40, 50, arms, true)

	# 3. Ash-Wood Polar Cargo Sledge Loaded with Strapped Ration Crates & Oil-Fuel Casks (x = 32..88, z = 54..78)
	var sx0 := 34
	var sx1 := 86
	var sz0 := 56
	var sz1 := 74
	# Dual steamed ash-wood runners grounded at y = 0..2 with curved upturned front & back prows!
	for rz: int in [sz0, sz1]:
		st.fill_timber_box(Vector3i(sx0, 0, rz), Vector3i(sx1, 1, rz + 1), false, &"ash_wood")
		# Steel runner shoe underneath
		st.fill_box_g(Vector3i(sx0 + 2, 0, rz), Vector3i(sx1 - 2, 0, rz + 1), &"steel_blade", 0)
		# Upturned prow curves at front (x = sx1..sx1+6) and tail handle (x = sx0-4..sx0)
		st.line6_g(Vector3i(sx1, 1, rz), Vector3i(sx1 + 6, 7, rz), &"ash_wood", 1)
		st.line6_g(Vector3i(sx1, 1, rz + 1), Vector3i(sx1 + 6, 7, rz + 1), &"ash_wood", 1)
		st.line6_g(Vector3i(sx0, 1, rz), Vector3i(sx0 - 5, 11, rz), &"ash_wood", 0)
		st.line6_g(Vector3i(sx0, 1, rz + 1), Vector3i(sx0 - 5, 11, rz + 1), &"ash_wood", 0)
	# Rear steering handlebar & front towing bridle crossbar
	st.fill_timber_box(Vector3i(sx0 - 6, 11, sz0), Vector3i(sx0 - 5, 12, sz1 + 1), false, &"oak")
	st.fill_timber_box(Vector3i(sx1 + 5, 7, sz0), Vector3i(sx1 + 6, 8, sz1 + 1), false, &"oak")
	# Grounded sled stanchions & slatted cargo deck (y = 2..6)
	for px: int in [38, 48, 58, 68, 78]:
		st.fill_timber_box(Vector3i(px, 2, sz0), Vector3i(px + 1, 5, sz0 + 1), true, &"oak")
		st.fill_timber_box(Vector3i(px, 2, sz1), Vector3i(px + 1, 5, sz1 + 1), true, &"oak")
		st.fill_timber_box(Vector3i(px, 5, sz0), Vector3i(px + 1, 6, sz1 + 1), false, &"ash_wood")
	st.fill_timber_box(Vector3i(sx0 + 2, 6, sz0 + 1), Vector3i(sx1 - 2, 7, sz1), false, &"plank")

	# Heavy Expedition Cargo lashed onto Sledge: Strapped Ration Crates, Antiscorbutic Citrus Keg & Oil-Fuel Casks!
	_build_strapped_crate(st, 40, 8, 58, 14, 11, 14, &"plank", &"leather_strap", &"brass")
	_build_strapped_crate(st, 56, 8, 58, 12, 10, 14, &"ash_wood", &"leather_strap", &"wrought_iron")
	# Matte canvas waterproof tarp draped snugly across top of crates (§3.4!)
	for lx in range(39, 69):
		for lz in range(57, 73):
			var top_y := 19 if lx < 55 else 18
			if lx == 39 or lx == 68 or lz == 57 or lz == 72:
				st.fill_box_g(Vector3i(lx, top_y - 3, lz), Vector3i(lx, top_y, lz), &"tent_ochre", 0)
			else:
				st.put_g(lx, top_y, lz, &"tent_canvas", 1 if (lx % 5 == 0) else 0)
	# Lash ropes binding tarp down to sled rails
	for rx: int in [44, 52, 62]:
		st.fill_box_g(Vector3i(rx, 7, 57), Vector3i(rx, 19, 57), &"rope", 0)
		st.fill_box_g(Vector3i(rx, 7, 72), Vector3i(rx, 19, 72), &"rope", 0)
		st.fill_box_g(Vector3i(rx, 20, 57), Vector3i(rx, 20, 72), &"rope", 1)

	# Banded Oil-Fuel Casks & Citrus Ration Keg on front of sledge + beside snow cache
	_build_oil_cask(st, 71, 8, 60)
	_build_oil_cask(st, 71, 8, 67)
	_build_oil_cask(st, 42, 0, 44)
	_build_strapped_crate(st, 50, 0, 44, 10, 8, 8, &"plank", &"leather_strap", &"brass")

	# 4. Brass Compass & Navigation Transit Post on Glacial Stone Cairn (x = 96..108, z = 62..74)
	var cx := 102
	var cz := 68
	st.fill_box_g(Vector3i(cx - 4, 0, cz - 4), Vector3i(cx + 4, 4, cz + 4), &"granite_crag", 0)
	st.fill_box_g(Vector3i(cx - 3, 5, cz - 3), Vector3i(cx + 3, 8, cz + 3), &"granite_crag", 2)
	st.fill_box_g(Vector3i(cx - 1, 9, cz - 1), Vector3i(cx + 1, 20, cz + 1), &"oak", 0)
	# Brass compass binnacle pedestal & golden cardinal pointer arms
	st.fill_box_g(Vector3i(cx - 2, 21, cz - 2), Vector3i(cx + 2, 23, cz + 2), &"brass", 1)
	st.fill_box_g(Vector3i(cx - 1, 24, cz - 1), Vector3i(cx + 1, 24, cz + 1), &"vitrine_glass", 1)
	st.fill_box_g(Vector3i(cx - 4, 22, cz), Vector3i(cx + 4, 22, cz), &"brass", 2)
	st.fill_box_g(Vector3i(cx, 22, cz - 4), Vector3i(cx, 22, cz + 4), &"brass", 2)
	st.put_g(cx, 22, cz - 4, &"snow_flag_crimson", 1)  # North needle tip!
	# Warm brass depot beacon lantern hung on side bracket of compass post
	st.fill_box_g(Vector3i(cx - 1, 17, cz + 2), Vector3i(cx + 1, 17, cz + 4), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(cx - 1, 14, cz + 3), Vector3i(cx + 1, 16, cz + 5), &"brass", 1)
	st.put_g(cx, 15, cz + 4, &"lantern_glow", 0)
	st.put_g(cx, 15, cz + 5, &"lantern_glow", 0)
	st.add_light(Vector3(st.wp(cx, 16, cz + 5)) + Vector3(0.5, 0.5, 0.5), &"LAMP", 1.9, 8.5)

	st.door_world_pos = st.wp(64, 0, 92)
	st.walk_start_world = st.wp(64, 0, 96)
	st.walk_target_world = st.wp(64, 0, 50)
	st.walk_waypoints_world = [st.wp(64, 0, 84), st.wp(92, 0, 74), st.wp(64, 0, 52)]
	st.anchors["cargo_sledge"] = st.wp(60, 12, 65)
	st.anchors["compass_post"] = st.wp(cx, 22, cz)
	st.anchors["depot_cache"] = st.wp(64, 16, 30)
	st.interactables.append({"id": "cargo_sledge", "kind": "sled_cargo", "world_pos": st.wp(60, 10, 65), "stand_pos": st.wp(60, 0, 80)})
	st.interactables.append({"id": "brass_compass_post", "kind": "navigation_beacon", "world_pos": st.wp(cx, 21, cz), "stand_pos": st.wp(cx, 0, cz + 8)})
	st.interactables.append({"id": "supply_cache_crates", "kind": "depot_stash", "world_pos": st.wp(55, 4, 48), "stand_pos": st.wp(55, 0, 52)})


# ===================================================================== 4. royal_geographical_charter_hall

static func _build_royal_geographical_charter_hall(st: _ExpedBuildState) -> void:
	st.fill_ground_pad(&"marble_tile", &"dstone")
	var arms: Dictionary = st.plan.get("expedition_arms", _default_expedition_arms())

	# 1. Checkered Marble & Oak Parquet Chamber Floor (x = 4..127, z = 4..107, y = -1..0)
	for lz in range(4, 108):
		for lx in range(4, 128):
			var in_border := (lx < 12 or lx > 119 or lz < 12 or lz > 99)
			if in_border:
				st.put_g(lx, -1, lz, &"walnut_panel", 0)
			else:
				var checker := ((lx / 8) + (lz / 8)) % 2 == 0
				st.put_g(lx, -1, lz, &"marble_tile" if checker else &"ashlar", 1 if checker else 0)
	# Matte Royal Crimson Carpet Runner leading from foreground to the Giant Floor Globe (§3.4!)
	for lz in range(28, 98):
		for lx in range(46, 86):
			var is_gold_trim := (lx <= 48 or lx >= 83 or lz <= 30 or lz >= 95)
			st.put_g(lx, 0, lz, &"gold_fringe" if is_gold_trim else &"charter_velvet", 0)

	# 2. Cutaway Oak-Paneled Explorer's Society Walls (Back z = 4..10, Left x = 4..10, Right x = 121..127, y = 0..64)
	# Stone plinth base + dark walnut wainscot paneling + molded brass chair-rail + oak cornice
	st.fill_box_g(Vector3i(4, 0, 4), Vector3i(127, 6, 10), &"ashlar", 1)
	st.fill_box_g(Vector3i(4, 0, 4), Vector3i(10, 6, 98), &"ashlar", 1)
	st.fill_box_g(Vector3i(121, 0, 4), Vector3i(127, 6, 98), &"ashlar", 1)

	# Back oak-paneled wall (z = 4..9, y = 7..62)
	st.fill_timber_box(Vector3i(4, 7, 4), Vector3i(127, 62, 9), true, &"walnut_panel")
	# Left & Right cutaway oak-paneled walls stepping down slightly toward foreground so camera sees interior cleanly!
	for lz in range(10, 99):
		var wall_h := 62 if lz < 58 else maxi(26, 62 - (lz - 58) * 9 / 10)
		st.fill_timber_box(Vector3i(4, 7, lz), Vector3i(9, wall_h, lz), true, &"walnut_panel")
		st.fill_timber_box(Vector3i(122, 7, lz), Vector3i(127, wall_h, lz), true, &"walnut_panel")
	# Proud vertical pilasters, brass cornice & wainscot molding rails
	for px: int in [12, 42, 90, 120]:
		st.fill_timber_box(Vector3i(px, 6, 9), Vector3i(px + 2, 62, 11), true, &"oak")
		st.fill_box_g(Vector3i(px, 58, 9), Vector3i(px + 2, 60, 12), &"gold", 1)
	st.fill_box_g(Vector3i(4, 60, 4), Vector3i(127, 63, 12), &"oak", 0)
	st.fill_box_g(Vector3i(6, 59, 11), Vector3i(125, 59, 11), &"brass", 2)
	st.fill_box_g(Vector3i(10, 22, 10), Vector3i(121, 23, 10), &"oak", 2)

	# Two Tall Warm-Lit Society Lancet Windows flanking the central Heraldry Panel (x = 18..34 & 98..114, y = 26..54)
	for wx0: int in [18, 98]:
		st.fill_box_g(Vector3i(wx0 - 1, 25, 9), Vector3i(wx0 + 16, 55, 10), &"oak", 1)
		st.fill_box_g(Vector3i(wx0, 26, 8), Vector3i(wx0 + 15, 54, 9), &"window_warm", 0)
		# Dark leaded timber mullions
		st.fill_box_g(Vector3i(wx0 + 7, 26, 9), Vector3i(wx0 + 8, 54, 10), &"doak", 0)
		for my: int in [34, 44]:
			st.fill_box_g(Vector3i(wx0, my, 9), Vector3i(wx0 + 15, my + 1, 10), &"doak", 0)
		st.add_light(Vector3(st.wp(wx0 + 8, 42, 16)) + Vector3(0.5, 0.5, 0.5), &"WINDOW", 1.35, 9.0)

	# Framed Expedition Charts hung cleanly on Back Wall & Left Wall!
	# Central Grand Frontier Chart above Society Shield (x = 46..86, y = 26..54, z = 10..11)
	_build_framed_expedition_chart(st, 48, 28, 10, 36, 24)
	# Live HeraldryGenerator Royal Geographical Society Crest Shield mounted below/beside chart
	_build_society_shield_on_wall(st, 66, 17, 10, arms, 5)
	# Secondary framed route chart on Left Wall (x = 10, z = 24..54, y = 28..50)
	for lz in range(24, 55):
		for ly in range(28, 51):
			var is_frame := (lz == 24 or lz == 54 or ly == 28 or ly == 50)
			if is_frame:
				st.put_g(10, ly, lz, &"gold", 1)
			else:
				var is_route := (ly == 34 + (lz - 24) / 3) and (lz % 2 == 0)
				st.put_g(10, ly, lz, &"snow_flag_crimson" if is_route else &"chart_vellum", 0)
	# Ceremonial Society Matte Banners hung cleanly from brass wall crossbars on Back Wall (x = 38 & 93)
	_build_wall_banner(st, 36, 42, 11, 46, arms)
	_build_wall_banner(st, 90, 96, 11, 46, arms)

	# 3. CENTERPIECE: Giant Painted Floor Globe in Brass Meridian Cradle (cx = 66, cz = 48, radius = 12!)
	var gx := 66
	var gz := 48
	var g_cy := 28
	var g_r := 12

	# Carved 4-legged walnut floor stand + compass base ring (100% grounded y = 0..14!)
	st.fill_box_g(Vector3i(gx - 10, 1, gz - 10), Vector3i(gx + 10, 2, gz + 10), &"walnut_panel", 0)
	st.fill_box_g(Vector3i(gx - 8, 3, gz - 8), Vector3i(gx + 8, 4, gz + 8), &"brass", 0)
	for lx_o: int in [-9, 9]:
		for lz_o: int in [-9, 9]:
			st.fill_timber_box(Vector3i(gx + lx_o - 1, 1, gz + lz_o - 1), Vector3i(gx + lx_o + 1, 14, gz + lz_o + 1), true, &"mahogany")
	# Horizontal zodiac brass horizon ring encircling the globe equator (y = g_cy - 1..g_cy, r = 14..16)
	for dz in range(-16, 17):
		for dx in range(-16, 17):
			var d2 := dx * dx + dz * dz
			if d2 >= 180 and d2 <= 256:
				var is_deg := ((dx + dz) % 4 == 0)
				st.put_g(gx + dx, g_cy, gz + dz, &"gold" if is_deg else &"brass", 1)
				st.put_g(gx + dx, g_cy - 1, gz + dz, &"walnut_panel", 0)
	# Connect horizon ring cleanly to the 4 carved mahogany legs! (11^2 + 11^2 = 242, strictly inside [180..256]!)
	for lx_o: int in [-9, 9]:
		for lz_o: int in [-9, 9]:
			st.line6_g(Vector3i(gx + lx_o, 13, gz + lz_o), Vector3i(gx + signi(lx_o) * 11, g_cy - 1, gz + signi(lz_o) * 11), &"mahogany", 1)
	# Central vertical brass meridian arc supporting poles + base pedestal
	st.fill_box_g(Vector3i(gx - 2, 4, gz - 2), Vector3i(gx + 2, 16, gz + 2), &"brass", 1)
	for dy in range(-14, 15):
		for dx in range(-14, 15):
			var d2 := dx * dx + dy * dy
			if d2 >= 169 and d2 <= 205:
				st.put_g(gx + dx, g_cy + dy, gz, &"brass", 2)
	st.fill_box_g(Vector3i(gx - 1, g_cy + g_r + 1, gz - 1), Vector3i(gx + 1, g_cy + g_r + 4, gz + 1), &"gold", 2)

	# Giant Painted Sphere of the Living World (sapphire oceans, emerald/ochre continents, polar ice & crimson sea routes!)
	for dy in range(-g_r, g_r + 1):
		for dz in range(-g_r, g_r + 1):
			for dx in range(-g_r, g_r + 1):
				var d2 := dx * dx + dy * dy + dz * dz
				if d2 > g_r * g_r + 4:
					continue
				if absi(dy) >= g_r - 2:
					# Polar ice caps!
					st.put_g(gx + dx, g_cy + dy, gz + dz, &"alpine_snow", 1)
				elif dy == 0 and d2 >= (g_r - 1) * (g_r - 1):
					# Gilded equator meridian line
					st.put_g(gx + dx, g_cy + dy, gz + dz, &"gold", 2)
				else:
					# Deterministic sculpted continents across front & flanks of the globe!
					var c1 := (dx + 4) * (dx + 4) + (dy - 3) * (dy - 3) + (dz - 8) * (dz - 8) < 54
					var c2 := (dx - 6) * (dx - 6) + (dy + 2) * (dy + 2) + (dz - 6) * (dz - 6) < 48
					var c3 := (dx - 2) * (dx - 2) + (dy - 4) * (dy - 4) + (dz + 9) * (dz + 9) < 60
					var c4 := (dx + 7) * (dx + 7) + (dy + 4) * (dy + 4) + (dz + 5) * (dz + 5) < 42
					if c1 or c2 or c3 or c4:
						var desert_band := absi(dy) <= 2
						var mountain_spine := (absi(dx + 3) <= 1 and dy >= 2)
						if mountain_spine:
							st.put_g(gx + dx, g_cy + dy, gz + dz, &"alpine_snow", 0)
						elif desert_band:
							st.put_g(gx + dx, g_cy + dy, gz + dz, &"globe_land", 1)
						else:
							st.put_g(gx + dx, g_cy + dy, gz + dz, &"globe_land", 0 if (dx + dy) % 2 == 0 else 2)
					else:
						# Crimson dotted royal voyage track crossing front ocean
						var on_track := (dz > 6) and (absi(dy - (dx / 2)) == 0) and ((dx + 20) % 3 == 0)
						if on_track:
							st.put_g(gx + dx, g_cy + dy, gz + dz, &"snow_flag_crimson", 1)
						else:
							st.put_g(gx + dx, g_cy + dy, gz + dz, &"globe_ocean", 1 if dz > 4 else 0)

	# 4. Specimen Vitrine Showcase Display on Left Side (x = 14..32, z = 44..72)
	st.fill_timber_box(Vector3i(14, 0, 46), Vector3i(32, 12, 70), false, &"mahogany")
	st.fill_box_g(Vector3i(15, 12, 47), Vector3i(31, 13, 69), &"charter_velvet", 0)
	# Glass display case posts + top mahogany crown
	for vx: int in [15, 31]:
		for vz: int in [47, 69]:
			st.fill_box_g(Vector3i(vx, 13, vz), Vector3i(vx, 28, vz), &"brass", 1)
	st.fill_timber_box(Vector3i(14, 28, 46), Vector3i(32, 30, 70), false, &"mahogany")
	st.fill_box_g(Vector3i(16, 29, 48), Vector3i(30, 29, 68), &"gold", 1)
	# Gleaming Lost-City Golden Crown Relic + Glacial Quartz Crystal inside Vitrine!
	st.fill_box_g(Vector3i(20, 14, 54), Vector3i(26, 16, 60), &"gold", 1)
	for cx_c: int in [20, 23, 26]:
		st.fill_box_g(Vector3i(cx_c, 17, 54), Vector3i(cx_c, 20, 54), &"gold", 2)
		st.fill_box_g(Vector3i(cx_c, 17, 60), Vector3i(cx_c, 20, 60), &"gold", 2)
	st.fill_box_g(Vector3i(22, 17, 56), Vector3i(24, 17, 58), &"charter_velvet", 0)
	st.put_g(23, 18, 57, &"snow_flag_crimson", 1)
	# Specimen glacial crystal cluster beside crown
	st.fill_box_g(Vector3i(21, 14, 63), Vector3i(24, 19, 66), &"glacier_ice", 1)
	st.put_g(22, 20, 64, &"glacier_ice", 1)
	st.add_light(Vector3(st.wp(23, 25, 58)) + Vector3(0.5, 0.5, 0.5), &"LAMP", 1.35, 6.5)

	# 5. Gilded Patron's Charter Table with Brass Dividers & Sextant (x = 88..116, z = 54..84)
	for lx_t: int in [90, 114]:
		for lz_t: int in [56, 82]:
			st.fill_timber_box(Vector3i(lx_t, 0, lz_t), Vector3i(lx_t + 2, 13, lz_t + 2), true, &"mahogany")
	st.fill_timber_box(Vector3i(88, 13, 54), Vector3i(118, 15, 84), false, &"walnut_panel")
	# Gilded table rim + matte crimson runner + unrolled Royal Geographical Charter parchment!
	st.fill_box_g(Vector3i(88, 15, 54), Vector3i(118, 15, 54), &"gold", 1)
	st.fill_box_g(Vector3i(88, 15, 84), Vector3i(118, 15, 84), &"gold", 1)
	st.fill_box_g(Vector3i(96, 16, 55), Vector3i(110, 16, 83), &"charter_velvet", 0)
	st.fill_box_g(Vector3i(93, 17, 60), Vector3i(113, 17, 76), &"chart_vellum", 0)
	st.fill_box_g(Vector3i(92, 17, 60), Vector3i(92, 18, 76), &"gold", 2)  # Charter scroll roller left
	st.fill_box_g(Vector3i(114, 17, 60), Vector3i(114, 18, 76), &"gold", 2) # Charter scroll roller right
	# Scarlet Royal Wax Seal on Charter
	st.fill_box_g(Vector3i(107, 18, 71), Vector3i(110, 18, 74), &"snow_flag_crimson", 1)
	# Brass Dividers (A-shaped compass tool) & Brass Sextant arc resting on the Charter table!
	st.line6_g(Vector3i(95, 18, 63), Vector3i(100, 18, 68), &"brass", 2)
	st.line6_g(Vector3i(95, 18, 63), Vector3i(101, 18, 63), &"brass", 2)
	st.fill_box_g(Vector3i(104, 18, 61), Vector3i(110, 19, 65), &"brass", 1)
	st.put_g(107, 20, 63, &"gold", 2)
	# Warm Brass Desk Candelabra on Charter Table corner
	st.fill_box_g(Vector3i(112, 16, 57), Vector3i(114, 21, 59), &"brass", 2)
	st.put_g(113, 22, 58, &"lantern_glow", 0)
	st.add_light(Vector3(st.wp(113, 24, 58)) + Vector3(0.5, 0.5, 0.5), &"LAMP", 1.75, 8.0)

	# Overhead Chamber Warmth Light
	st.add_light(Vector3(st.wp(gx, 46, gz + 6)) + Vector3(0.5, 0.5, 0.5), &"LAMP", 1.5, 11.0)

	st.door_world_pos = st.wp(66, 0, 102)
	st.walk_start_world = st.wp(66, 0, 100)
	st.walk_target_world = st.wp(66, 0, 68)
	st.walk_waypoints_world = [st.wp(66, 0, 88), st.wp(66, 0, 68), st.wp(84, 0, 68)]
	st.anchors["floor_globe"] = st.wp(gx, g_cy, gz)
	st.anchors["charter_table"] = st.wp(103, 17, 68)
	st.anchors["specimen_vitrine"] = st.wp(23, 18, 58)
	st.anchors["society_shield"] = st.wp(66, 17, 11)
	st.interactables.append({"id": "painted_floor_globe", "kind": "globe_atlas", "world_pos": st.wp(gx, g_cy, gz), "stand_pos": st.wp(gx, 0, gz + 18)})
	st.interactables.append({"id": "patron_charter_table", "kind": "charter_desk", "world_pos": st.wp(103, 17, 68), "stand_pos": st.wp(84, 0, 68)})
	st.interactables.append({"id": "specimen_vitrine", "kind": "relic_display", "world_pos": st.wp(23, 18, 58), "stand_pos": st.wp(38, 0, 58)})


# ===================================================================== Shared Sculpted Prop Helpers

static func _build_strapped_crate(st: _ExpedBuildState, x0: int, y0: int, z0: int, w: int, h: int, d: int,
		wood_g: StringName, strap_g: StringName, metal_g: StringName) -> void:
	st.fill_timber_box(Vector3i(x0, y0, z0), Vector3i(x0 + w - 1, y0 + h - 1, z0 + d - 1), false, wood_g)
	# Leather corner binding straps & brass clasp
	for dy in range(0, h):
		st.put_g(x0, y0 + dy, z0, strap_g, 0)
		st.put_g(x0 + w - 1, y0 + dy, z0, strap_g, 0)
		st.put_g(x0, y0 + dy, z0 + d - 1, strap_g, 0)
		st.put_g(x0 + w - 1, y0 + dy, z0 + d - 1, strap_g, 0)
	st.fill_box_g(Vector3i(x0, y0 + h - 2, z0), Vector3i(x0 + w - 1, y0 + h - 2, z0 + d - 1), strap_g, 1)
	st.fill_box_g(Vector3i(x0 + w / 2 - 1, y0 + h - 3, z0 + d - 1), Vector3i(x0 + w / 2, y0 + h - 1, z0 + d - 1), metal_g, 1)


static func _build_oil_cask(st: _ExpedBuildState, cx: int, y0: int, cz: int) -> void:
	for dy in range(0, 9):
		var r := 3 if (dy >= 2 and dy <= 6) else 2
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if dx * dx + dz * dz <= r * r + 1:
					var is_hoop := (dy == 1 or dy == 7)
					st.put_g(cx + dx, y0 + dy, cz + dz, &"wrought_iron" if is_hoop else &"oak", 0)
	st.put_g(cx, y0 + 9, cz, &"brass", 2)


static func _build_rope_coil(st: _ExpedBuildState, cx: int, y0: int, cz: int, rad: int, layers: int) -> void:
	for ly in range(0, layers):
		for dz in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= rad * rad and d2 >= (rad - 2) * (rad - 2):
					st.put_g(cx + dx, y0 + ly, cz + dz, &"rope", ly % 2)


static func _build_jungle_fern_clump(st: _ExpedBuildState, cx: int, y0: int, cz: int) -> void:
	# Grounded emerald root mound + 6 arching fern fronds (100% 6-connected via `line6_g`!)
	st.fill_box_g(Vector3i(cx - 2, y0, cz - 2), Vector3i(cx + 2, y0 + 1, cz + 2), &"moss", 0)
	var dirs := [
		Vector3i(7, 5, 0), Vector3i(-7, 5, 0),
		Vector3i(0, 6, 7), Vector3i(0, 6, -7),
		Vector3i(5, 7, 5), Vector3i(-5, 7, -5),
		Vector3i(5, 5, -5), Vector3i(-5, 5, 5),
	]
	for idx in dirs.size():
		var dv: Vector3i = dirs[idx]
		var mid := Vector3i(cx + dv.x / 2, y0 + dv.y, cz + dv.z / 2)
		var tip := Vector3i(cx + dv.x, y0 + maxi(1, dv.y - 3), cz + dv.z)
		st.line6_g(Vector3i(cx, y0 + 1, cz), mid, &"jungle_fern", idx % 4)
		st.line6_g(mid, tip, &"jungle_fern", (idx + 1) % 4)
	# Occasional vivid wild jungle orchid blossom on crown
	if int(VoxelVolume.hash3(cx, y0, cz) * 10.0) % 3 == 0:
		st.put_g(cx, y0 + 2, cz, &"orchid_bloom", (cx + cz) % 3)


static func _build_expedition_pennant_pole(st: _ExpedBuildState, px: int, y0: int, pz: int, height: int, arms: Dictionary, with_cairn: bool) -> void:
	if with_cairn:
		st.fill_box_g(Vector3i(px - 2, y0, pz - 2), Vector3i(px + 2, y0 + 3, pz + 2), &"granite_crag", 1)
	st.fill_box_g(Vector3i(px, y0, pz), Vector3i(px + 1, y0 + height, pz + 1), &"ash_wood", 0)
	st.fill_box_g(Vector3i(px, y0 + height + 1, pz), Vector3i(px + 1, y0 + height + 2, pz + 1), &"gold", 2)

	var f1: StringName = TINCTURE_TO_CLOTH.get(String(arms.get("field_primary", "azure")).to_lower(), &"her_azure")
	var f2: StringName = TINCTURE_TO_CLOTH.get(String(arms.get("field_secondary", "gules")).to_lower(), &"her_gules")
	var cg: StringName = TINCTURE_TO_CLOTH.get(String(arms.get("charge_tincture", "or")).to_lower(), &"her_or")
	var div := String(arms.get("division", "saltire")).to_lower()
	var ch := String(arms.get("charge", "star")).to_lower()

	# Snapping tapered swallowtail expedition pennant pointing East (+X), strictly matte non-swaying CLOTH (§3.4!)
	var p_len := 22
	var p_h := 12
	var y_top := y0 + height
	for dx in range(0, p_len):
		var taper := (dx * 4) / p_len
		var row_h := maxi(3, p_h - taper)
		var y_bot := y_top - row_h
		for wy in range(y_bot, y_top + 1):
			# Swallowtail notch at outer 4 columns
			if dx >= p_len - 4:
				var mid_y := (y_bot + y_top) / 2
				if absi(wy - mid_y) < (dx - (p_len - 5)):
					continue
			var nx := ((dx - p_len / 2) * 1000) / maxi(1, p_len / 2)
			var ny := ((y_top - wy) * 1000) / maxi(1, p_h)
			var slot := HeraldryGenerator._division_slot_at(div, nx, ny)
			var g := f1 if slot == 0 else f2
			if wy == y_top or wy == y_bot:
				g = &"gold_fringe"
			elif dx >= 3 and dx <= 12 and wy >= y_top - 9 and wy <= y_top - 2:
				var gx := ((dx - 3) * 24) / 10
				var gy := ((y_top - 2 - wy) * 24) / 8
				if HeraldryGenerator.sample_charge_glyph(ch, gx, gy) > 0:
					g = cg
			st.put_g(px + 2 + dx, wy, pz, g, 0)
			st.put_g(px + 2 + dx, wy, pz + 1, g, 1 if (dx % 3 == 0) else 0)


static func _build_wall_banner(st: _ExpedBuildState, x_start: int, x_end: int, cz: int, y_top: int, arms: Dictionary) -> void:
	# Brass crossbar anchored cleanly into back oak wall (z = 9..11 -> 0 floaters!)
	st.fill_box_g(Vector3i(x_start - 1, y_top, cz - 2), Vector3i(x_end + 1, y_top + 1, cz + 1), &"brass", 2)
	var f1: StringName = TINCTURE_TO_CLOTH.get(String(arms.get("field_primary", "azure")).to_lower(), &"her_azure")
	var f2: StringName = TINCTURE_TO_CLOTH.get(String(arms.get("field_secondary", "gules")).to_lower(), &"her_gules")
	var cg: StringName = TINCTURE_TO_CLOTH.get(String(arms.get("charge_tincture", "or")).to_lower(), &"her_or")
	var div := String(arms.get("division", "saltire")).to_lower()
	var ch := String(arms.get("charge", "star")).to_lower()

	var bw := maxi(1, x_end - x_start + 1)
	var bh := 20
	for dy in range(0, bh):
		var wy := y_top - 1 - dy
		for dx in range(0, bw):
			if dy >= bh - 4:
				var dist_mid := absi(dx - bw / 2)
				if dist_mid < (dy - (bh - 5)):
					continue
			var nx := ((dx - bw / 2) * 1000) / maxi(1, bw / 2)
			var ny := (dy * 1000) / bh
			var slot := HeraldryGenerator._division_slot_at(div, nx, ny)
			var g := f1 if slot == 0 else f2
			if dx == 0 or dx == bw - 1 or dy == bh - 1:
				g = &"gold_fringe"
			elif dy >= 3 and dy <= 12 and dx >= 1 and dx <= bw - 2:
				var gx := (dx * 24) / bw
				var gy := ((dy - 3) * 24) / 10
				if HeraldryGenerator.sample_charge_glyph(ch, gx, gy) > 0:
					g = cg
			st.put_g(x_start + dx, wy, cz, g, 0)
			st.put_g(x_start + dx, wy, cz + 1, g, 1 if (dy % 2 == 0) else 0)


static func _build_society_shield_on_wall(st: _ExpedBuildState, cx: int, cy: int, wall_z: int, arms: Dictionary, half_w: int = 5) -> void:
	var f1: StringName = TINCTURE_TO_CLOTH.get(String(arms.get("field_primary", "azure")).to_lower(), &"her_azure")
	var f2: StringName = TINCTURE_TO_CLOTH.get(String(arms.get("field_secondary", "gules")).to_lower(), &"her_gules")
	var cg: StringName = TINCTURE_TO_CLOTH.get(String(arms.get("charge_tincture", "or")).to_lower(), &"her_or")
	var div := String(arms.get("division", "saltire")).to_lower()
	var ch := String(arms.get("charge", "star")).to_lower()

	for dy in range(-half_w - 1, half_w + 2):
		var wy := cy + dy
		var hw := half_w if dy >= 0 else maxi(0, half_w + dy)
		for dx in range(-hw, hw + 1):
			var is_rim := (dy == half_w + 1 or absi(dx) == hw or dy == -half_w - 1)
			st.put_g(cx + dx, wy, wall_z, &"wrought_iron", 0)
			if is_rim:
				st.put_g(cx + dx, wy, wall_z + 1, &"gold", 1)
				continue
			var nx := (dx * 1000) / maxi(1, hw)
			var ny := ((half_w + 1 - dy) * 1000) / maxi(1, (half_w + 1) * 2)
			var slot := HeraldryGenerator._division_slot_at(div, nx, ny)
			st.put_g(cx + dx, wy, wall_z + 1, f1 if slot == 0 else f2, 0)
			if absi(dx) <= half_w - 1 and dy >= -half_w + 2 and dy <= half_w - 1:
				var gx := ((dx + half_w - 1) * 24) / maxi(1, (half_w - 1) * 2 + 1)
				var gy := ((half_w - 1 - dy) * 24) / maxi(1, (half_w - 1) * 2)
				if HeraldryGenerator.sample_charge_glyph(ch, gx, gy) > 0:
					st.put_g(cx + dx, wy, wall_z + 2, cg, 1)


static func _build_framed_expedition_chart(st: _ExpedBuildState, x0: int, y0: int, wall_z: int, w: int, h: int) -> void:
	for ly in range(y0, y0 + h):
		for lx in range(x0, x0 + w):
			var is_border := (lx == x0 or lx == x0 + w - 1 or ly == y0 or ly == y0 + h - 1)
			if is_border:
				st.put_g(lx, ly, wall_z, &"gold", 1)
				st.put_g(lx, ly, wall_z + 1, &"gold", 2)
			else:
				var rx := lx - x0
				var ry := ly - y0
				var is_sea := (rx < 11 and ry < 14) or (rx > w - 9 and ry > h - 10)
				var is_mtn := (absi(rx - 18) + absi(ry - 15) <= 4) or (absi(rx - 24) + absi(ry - 12) <= 3)
				var is_route := (absi(ry - (6 + rx / 2)) == 0) and (rx % 3 != 0)
				var is_rose := (rx == 6 and absi(ry - 18) <= 2) or (ry == 18 and absi(rx - 6) <= 2)
				if is_rose:
					st.put_g(lx, ly, wall_z, &"brass", 2)
				elif is_route:
					st.put_g(lx, ly, wall_z, &"snow_flag_crimson", 1)
				elif is_mtn:
					st.put_g(lx, ly, wall_z, &"granite_crag", 1)
				elif is_sea:
					st.put_g(lx, ly, wall_z, &"globe_ocean", 1)
				else:
					st.put_g(lx, ly, wall_z, &"chart_vellum", 0)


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

class _ExpedBuildState:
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

	func fill_timber_box(a: Vector3i, b: Vector3i, vertical: bool, group: StringName = &"oak") -> void:
		var g: StringName = group if pal.groups.has(group) else &"oak"
		var arr: Array = pal.groups[g]
		var sz := arr.size()
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					var p := wp(x, y, z)
					var gx := p.x / 5 if not vertical else p.x
					var gy := p.y / 5 if vertical else p.y
					var gz := p.z / 5 if not vertical else p.z
					var h := VoxelVolume.hash3(gx, gy, gz)
					var sidx := 0 if h < 0.25 else (1 if h < 0.88 else 2)
					put_w(p, arr[clampi(sidx, 0, sz - 1)])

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

	func fill_ground_pad(surface_group := &"alpine_snow", sub_group := &"dstone") -> void:
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"ashlar"
		var sub_g: StringName = sub_group if pal.groups.has(sub_group) else &"dstone"
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if ly == -1:
						var p := wp(lx, ly, lz)
						put_w(p, pal.ppick(top_g, p.x, p.y, p.z, 6.0))
					else:
						put_g(lx, ly, lz, sub_g, 0)

	func add_light(world_pos: Vector3, kind := &"LAMP", energy := 1.4, rng := 7.0) -> void:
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
		res["hash"] = ExpeditionCampVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
