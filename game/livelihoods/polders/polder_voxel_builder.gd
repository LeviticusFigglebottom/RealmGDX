class_name PolderVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Medieval Coastal Sea-Dykes, Octagonal Smock Drainage
## Windmills, Reclaimed Tulip & Wheat Polder Farms, and Dyke-Reeve *Spaderecht* Flood-Gauge
## Courts natively inside `game/livelihoods/polders/`.
##
## Exact 4 medieval Dutch/Flemish lowland-engineering voxel dioramas (1/16 m voxel scale, 4-way facing):
##   1. `octagonal_polder_drainage_windmill` — Towering thatched octagonal Smock Drainage Windmill on
##      a red-brick base plinth with 4 wide latticed oak-and-matte-sail sweeps (§3.4), wooden tail-pole
##      winch wheel, visible external turning Wooden Scoop-Wheel (*Scheprad*) lifting turquoise polder
##      ditch-water up into a stone elevated ring-canal (*boezem*), and 100% RoT Water-Board Banner!
##   2. `armored_clay_sea_dyke_and_tidal_sluice` — Dramatic hydraulic cross-section showing deep stormy
##      North-Sea waves crashing against a sloped stone-revetted, clay-core & wicker-fascine Armored
##      Sea-Dyke with an arched oak One-Way Tidal Flap-Sluice (*Uitwateringssluis*), protecting lush
##      low-lying emerald polder pasture & grazing sheep sitting cleanly BELOW sea level on the leeward side!
##   3. `reclaimed_tulip_and_wheat_polder_farm` — Sun-drenched geometric polder garden drained by
##      straight parallel turquoise ditches, blazing with vibrant striped beds of Crimson, Gold & Violet
##      Royal Tulips beside golden wheat strips, Flemish step-gabled brick lowland farmhouse, white-beam
##      wooden drawbridge, and loaded harvest cart!
##   4. `dyke_reeve_spade_court_and_flood_gauge` — Red-brick Water-Board inspection pavilion beside a
##      tall graduated marble-and-brass Storm-Tide Flood Gauge Pillar marked with crimson high-water
##      storm bands, brass flood-warning bell, ceremonial Iron-Shod *Spaderecht* Spade planted upright
##      in a green turf dyke-mound, and Dyke-Reeve's flood-map ledger table!
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with identical voxel counts & 4/4 unique SHA-256 hashes
##   - Compact 8-bit `VoxelPalette` strictly < 255 entries (~168 entries)
##   - Strictly matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`,
##     roughness >= 0.85, metallic == 0.0 per STYLE_RULES §3.4)
##   - 100% deterministic via `VoxelVolume` & `RealmRng` (ZERO raw RNG, ZERO singletons).

const ALL_DIORAMAS: Array[StringName] = [
	&"octagonal_polder_drainage_windmill",
	&"armored_clay_sea_dyke_and_tidal_sluice",
	&"reclaimed_tulip_and_wheat_polder_farm",
	&"dyke_reeve_spade_court_and_flood_gauge",
]

const ALL_ASSEMBLIES: Array[StringName] = ALL_DIORAMAS

const LOT_SIZES := {
	&"octagonal_polder_drainage_windmill":     Vector3i(128, 100, 112),
	&"armored_clay_sea_dyke_and_tidal_sluice": Vector3i(136, 76, 112),
	&"reclaimed_tulip_and_wheat_polder_farm":  Vector3i(132, 72, 112),
	&"dyke_reeve_spade_court_and_flood_gauge": Vector3i(124, 80, 112),
}

const DEFAULT_BIOME := {
	&"octagonal_polder_drainage_windmill":     &"temperate_meadow",
	&"armored_clay_sea_dyke_and_tidal_sluice": &"lakeland",
	&"reclaimed_tulip_and_wheat_polder_farm":  &"temperate_meadow",
	&"dyke_reeve_spade_court_and_flood_gauge": &"temperate_meadow",
}

const GROUND_PAD_DEPTH := 10
const CLOTH_ROUGHNESS := 0.92  # Strictly >= 0.85 per STYLE_RULES §3.4
const CLOTH_METALLIC := 0.0    # Strictly == 0.0 per STYLE_RULES §3.4

## Every cloth, sail, wool, rope, parchment & heraldic banner group audited for STYLE_RULES §3.4.
const CLOTH_GROUPS: Array[StringName] = [
	&"sail_canvas",
	&"sail_trim",
	&"wool_sheep",
	&"hemp_rope",
	&"parchment",
	&"her_or",
	&"her_argent",
	&"her_gules",
	&"her_azure",
	&"her_vert",
	&"her_sable",
	&"her_purpure",
	&"her_fringe",
]

## Curated Dutch/Flemish lowland coastal engineering palette (~168 entries < 255).
const _POLDER_PALETTE_GROUPS := [
	# Brick, limestone, basalt riprap, marble flood-gauge, clay core, wicker fascines & roofs
	[&"flemish_brick",  ["#a84a34", "#923c28", "#be583e", "#7e3222"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"mortar_brick",   ["#c8b89e", "#b6a48a", "#dad0bc"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"ashlar",         ["#c6bca6", "#b4aa94", "#d6ccb8", "#9e9480"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"coping_stone",   ["#ded6c4", "#cec6b2", "#eae2d2"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"wet_stone",      ["#565e5e", "#464e4e", "#666e6e"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"basalt",         ["#3c444c", "#4c5660", "#2d343b", "#5c6670"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"marble",         ["#f0ece2", "#e2ddd2", "#fbf9f4"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"clay_core",      ["#606c74", "#505c64", "#707c84"],            0.0, false, VoxelPalette.Surface.SOIL],
	[&"fascine_wicker", ["#8e6a3a", "#7a582e", "#a27c46"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"polder_soil",    ["#4c3824", "#3e2c1c", "#5c462e"],            0.0, false, VoxelPalette.Surface.SOIL],
	[&"cobble",         ["#8c7462", "#786252", "#9e8674"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"slate",          ["#384656", "#48586c", "#2a3644"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"pantile",        ["#c65830", "#ae4824", "#da6a3e"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"thatch",         ["#b8924a", "#a27e3a", "#caa65a", "#8e6c30"], 0.0, false, VoxelPalette.Surface.LEAF],
	[&"whitewash",      ["#ece4d2", "#ded4be", "#f8f2e4"],            0.0, false, VoxelPalette.Surface.STONE],

	# Lowland vegetation, emerald polder pasture, willow pollards, golden wheat & blazing Royal Tulips!
	[&"polder_grass",   ["#3c822c", "#4e9638", "#2e6e20", "#60aa44"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"dyke_turf",      ["#4c7e30", "#5c903c", "#3c6a24"],            0.0, false, VoxelPalette.Surface.GRASS],
	[&"willow_leaf",    ["#5c8e48", "#6ea256", "#4a7838"],            0.0, false, VoxelPalette.Surface.LEAF],
	[&"marsh_reed",     ["#708834", "#849c42", "#5a7026"],            0.0, false, VoxelPalette.Surface.LEAF],
	[&"polder_wheat",   ["#e6b834", "#f4ca4c", "#cea024", "#ffd868"], 0.0, false, VoxelPalette.Surface.LEAF],
	[&"tulip_crimson",  ["#d62230", "#f03644", "#a81420"],            0.0, false, VoxelPalette.Surface.LEAF],
	[&"tulip_gold",     ["#f8c61c", "#ffe044", "#d89e0e"],            0.0, false, VoxelPalette.Surface.LEAF],
	[&"tulip_violet",   ["#862cb8", "#a442d8", "#621c8a"],            0.0, false, VoxelPalette.Surface.LEAF],
	[&"tulip_stem",     ["#2c742e", "#3a883c", "#1e5c20"],            0.0, false, VoxelPalette.Surface.LEAF],

	# Stormy North Sea vs vivid turquoise drained polder ditches & ring-canal water + curling foam!
	[&"storm_sea",      ["#123c5c", "#1a4e74", "#0c2c46", "#24628c"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"sea_foam",       ["#f2fcff", "#daf2fa", "#ffffff", "#c0e4f2"], 0.0, false, VoxelPalette.Surface.MATTE],
	[&"polder_water",   ["#169aa8", "#22b2c0", "#34c6d4", "#0e7e8c"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"water_glint",    ["#88eef6", "#bcf8fc", "#5ad6e2"],            0.0, false, VoxelPalette.Surface.GLASS],

	# Structural oak, dark windmill stocks, tarred sluice oak, Dutch white trim & forged metalwork
	[&"oak",            ["#865830", "#724824", "#9a683a", "#5e3a1c"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"dark_oak",       ["#4c321c", "#3e2614", "#5c3e24", "#301e10"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"tarred_oak",     ["#2e241c", "#3c2e24", "#201812"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"white_timber",   ["#f4efe4", "#e4ddd0", "#ffffff"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"iron",           ["#323842", "#444c58", "#22262e", "#566070"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"steel",          ["#7a8696", "#92a0b2", "#606c7a"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",          ["#c4962e", "#e4b242", "#96701e"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"gold",           ["#eec42c", "#ffe25a", "#bc9218"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"gauge_red",      ["#c42222", "#e23636"],                       0.0, false, VoxelPalette.Surface.STONE],

	# Strictly Matte Non-Swaying Cloth, Windmill Sails, Sheep Fleece, Hemp Rope & Parchment (STYLE_RULES §3.4)
	[&"sail_canvas",    ["#f4ecda", "#e6dcc4", "#fcf6e8"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"sail_trim",      ["#1f4c8f", "#b63228", "#2d60ab"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"wool_sheep",     ["#f4efe2", "#e4dcc8", "#ffffff"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"hemp_rope",      ["#c4a66e", "#aa8e5a", "#927848"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"parchment",      ["#f4e8ca", "#e2d4b0", "#faf2dc"],            0.0, false, VoxelPalette.Surface.CLOTH],

	# All 7 canonical HeraldryGenerator matte non-swaying tincture cloth groups + gold fringe (STYLE_RULES §3.4)
	[&"her_or",         ["#e2b638", "#f8da72", "#a67e1a"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_argent",     ["#ece6d8", "#fcfaf2", "#b4ac9a"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_gules",      ["#a82422", "#cf3c36", "#6d1414"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_azure",      ["#1f4c8f", "#356bba", "#122e59"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_vert",       ["#23693c", "#358c54", "#144224"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_sable",      ["#222228", "#3a3a44", "#101014"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_purpure",    ["#662872", "#8a3e99", "#3f1647"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_fringe",     ["#cfa22c", "#ebd064", "#987216"],            0.0, false, VoxelPalette.Surface.CLOTH],

	# Luminous light-bearing cores ONLY (warm leaded windows & flood-watch lanterns)
	[&"window_glow",    ["#ffdc82", "#ffc658", "#ffefae"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"lantern_warm",   ["#ffe890", "#ffbe48", "#fff6cc"],            0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_diorama_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_DIORAMAS:
		return sn
	match s:
		"windmill", "smock_mill", "drainage_windmill", "molengang":
			return &"octagonal_polder_drainage_windmill"
		"sea_dyke", "dyke", "tidal_sluice", "armored_dyke":
			return &"armored_clay_sea_dyke_and_tidal_sluice"
		"tulips", "polder_farm", "tulip_farm", "wheat_polder":
			return &"reclaimed_tulip_and_wheat_polder_farm"
		"spade_court", "flood_gauge", "dyke_reeve", "spaderecht":
			return &"dyke_reeve_spade_court_and_flood_gauge"
	return &"octagonal_polder_drainage_windmill"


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
		return int(v)
	if v is float:
		return int(v) if is_finite(v) else fallback
	if v is String or v is StringName:
		var s := String(v).strip_edges()
		if s.is_valid_int():
			return s.to_int()
	return fallback


## Builds the shared compact deterministic 8-bit `VoxelPalette` (< 255 entries) with
## strictly matte non-swaying cloth/sails/wool/banners (STYLE_RULES §3.4) and all 7 Heraldry tinctures.
static func polder_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var pal := VoxelPalette.new(&"empty")
	pal._kit = StringName("polders_" + String(valid_b))
	for row: Array in _POLDER_PALETTE_GROUPS:
		pal.register_group(row[0] as StringName, row[1] as Array, float(row[2]), bool(row[3]), int(row[4]))
	return {
		"biome": valid_b,
		"culture": M4BiomeData.resolve_culture_id(culture, valid_b),
		"data_dir": data_dir,
		"palette": pal,
	}


## Audits shared palette (< 255 entries) and STYLE_RULES §3.4 matte non-swaying cloth compliance
## (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, `roughness >= 0.85`, `metallic == 0.0`).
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
			var eid := int(id_v)
			if eid <= 0 or eid >= entries.size():
				continue
			cloth_ids += 1
			var row: Array = entries[eid]
			if absf(float(row[1])) > 0.0001:
				sway_violations += 1
			if bool(row[2]):
				glow_violations += 1
			if int(row[3]) != VoxelPalette.Surface.CLOTH:
				surface_violations += 1
	var roughness_ok := CLOTH_ROUGHNESS >= 0.85
	var metallic_ok := absf(CLOTH_METALLIC) <= 0.0001
	return {
		"ok": sway_violations == 0 and glow_violations == 0 and surface_violations == 0 and pal_count < 255 and cloth_ids > 0 and roughness_ok and metallic_ok,
		"palette_size": pal_count,
		"cloth_group_count": checked_groups.size(),
		"cloth_id_count": cloth_ids,
		"cloth_roughness": CLOTH_ROUGHNESS,
		"cloth_metallic": CLOTH_METALLIC,
		"sway_violations": sway_violations,
		"glow_violations": glow_violations,
		"surface_violations": surface_violations,
	}


## Pure deterministic planner for all 4 medieval Dutch/Flemish lowland polder dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var did := canonical_diorama_id(spec.get("diorama_id", spec.get("assembly_id", spec.get("kind", spec.get("id", &"octagonal_polder_drainage_windmill")))))
	var def_biome: StringName = DEFAULT_BIOME.get(did, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 9101))), 9101)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))

	var arms: Dictionary = {}
	var raw_arms: Variant = spec.get("arms", ctx.get("arms", null))
	if raw_arms is Dictionary and not (raw_arms as Dictionary).is_empty():
		var val := HeraldryGenerator.validate_arms(raw_arms as Dictionary)
		if bool(val["rule_of_tincture_ok"]):
			arms = (raw_arms as Dictionary).duplicate(true)
	if arms.is_empty():
		var ent_id := (RealmRng.hash_string("polder_arms:%s:%d" % [String(did), p_seed]) & 0x7FFFFFFF) + 1
		var pref_div := "per_fess"
		var pref_f1 := "azure"
		var pref_f2 := "argent"
		var pref_ch := "wave"
		var pref_ct := "or"
		match did:
			&"octagonal_polder_drainage_windmill":
				pref_div = "per_fess"; pref_f1 = "azure"; pref_f2 = "argent"; pref_ch = "wave"; pref_ct = "or"
			&"armored_clay_sea_dyke_and_tidal_sluice":
				pref_div = "chevron"; pref_f1 = "azure"; pref_f2 = "or"; pref_ch = "tower"; pref_ct = "gules"
			&"reclaimed_tulip_and_wheat_polder_farm":
				pref_div = "per_pale"; pref_f1 = "gules"; pref_f2 = "vert"; pref_ch = "crown"; pref_ct = "or"
			&"dyke_reeve_spade_court_and_flood_gauge":
				pref_div = "cross"; pref_f1 = "azure"; pref_f2 = "or"; pref_ch = "lion"; pref_ct = "gules"
		arms = HeraldryGenerator.generate_arms(p_seed, ent_id, "imperial", {
			"entity_kind": "faction",
			"entity_name": "Lowland Water-Board %s" % String(did),
			"division": pref_div,
			"field_primary": pref_f1,
			"field_secondary": pref_f2,
			"charge": pref_ch,
			"charge_tincture": pref_ct,
		})

	var canon_lot: Vector3i = LOT_SIZES.get(did, Vector3i(128, 96, 112))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	return {
		"version": 1,
		"diorama_id": did,
		"biome": biome,
		"seed": p_seed,
		"facing": facing,
		"arms": arms,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"data_dir": str(ctx.get("data_dir", "")),
	}


## Builds the planned coastal polder diorama into `world` anchored at `origin` (lot NW corner).
static func build(plan: Dictionary, world: VoxelVolume, origin: Vector3i) -> Dictionary:
	if world == null:
		return {"ok": false, "error": "null_voxel_volume"}
	var vsz := world.get_size()
	if vsz.x <= 0 or vsz.y <= 0 or vsz.z <= 0:
		return {"ok": false, "error": "empty_voxel_volume"}

	var norm := plan
	if not plan.has("version") or not plan.has("diorama_id") or not plan.has("canon_lot_size"):
		norm = plan_for(plan, {})

	var did := canonical_diorama_id(norm["diorama_id"])
	var biome: StringName = StringName(norm.get("biome", DEFAULT_BIOME[did]))
	var prof := polder_profile(biome, &"", str(norm.get("data_dir", "")))
	var pal: VoxelPalette = prof["palette"]
	pal.apply_to(world)
	var pa := audit_cloth_palette(pal)

	var facing: Vector3i = _quantize_facing(norm.get("facing", Vector3i(0, 0, 1)))
	var canon_lot: Vector3i = norm.get("canon_lot_size", LOT_SIZES[did])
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
		var st := _PolderBuildState.new(world, pal, prof, norm, origin, canon_lot, pa)
		_dispatch_diorama(did, st)
		return st.finalize()

	var pad := 10
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 8, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _PolderBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pa)
	_dispatch_diorama(did, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_diorama(did: StringName, st: _PolderBuildState) -> void:
	match did:
		&"octagonal_polder_drainage_windmill":
			_build_octagonal_polder_drainage_windmill(st)
		&"armored_clay_sea_dyke_and_tidal_sluice":
			_build_armored_clay_sea_dyke_and_tidal_sluice(st)
		&"reclaimed_tulip_and_wheat_polder_farm":
			_build_reclaimed_tulip_and_wheat_polder_farm(st)
		&"dyke_reeve_spade_court_and_flood_gauge":
			_build_dyke_reeve_spade_court_and_flood_gauge(st)


# ===================================================================== 1. octagonal_polder_drainage_windmill
# Towering thatched octagonal Smock Drainage Windmill, 4 wide latticed matte-sail sweeps,
# wooden tail-pole winch, visible external turning Wooden Scoop-Wheel (*Scheprad*) lifting
# turquoise polder ditch-water up into a stone elevated ring-canal (*boezem*), & Water-Board Banner!

static func _build_octagonal_polder_drainage_windmill(st: _PolderBuildState) -> void:
	var arms: Dictionary = st.plan["arms"]
	st.fill_ground_pad(&"polder_grass", &"polder_soil")

	# 1) Low Polder Ditch (West-Front lx = 0..42, lz = 54..111) + Emerald Polder Turf Mound + Elevated Stone Ring-Canal (*Boezem* North/East lx = 78..127, lz = 0..56)!
	# Base low polder turf terrace (ly = 0..6) on South & West
	st.fill_box_g(Vector3i(0, 0, 0), Vector3i(127, 4, 111), &"polder_soil")
	st.fill_box_g(Vector3i(0, 5, 0), Vector3i(127, 6, 111), &"polder_grass")

	# Carve low turquoise polder drainage ditch feeding directly into the external scoop-wheel race (lx = 4..36, lz = 44..111, water at ly = 2..3!)
	for lz in range(44, 112):
		for lx in range(4, 37):
			st.clear_box(Vector3i(lx, 2, lz), Vector3i(lx, 8, lz))
			if lx <= 6 or lx >= 34:
				st.fill_box_g(Vector3i(lx, 0, lz), Vector3i(lx, 6, lz), &"wet_stone")
				st.put_g(lx, 7, lz, &"coping_stone", (lx + lz) % 3)
			else:
				st.fill_box_g(Vector3i(lx, 0, lz), Vector3i(lx, 1, lz), &"polder_soil")
				var is_glint := ((lx + lz * 2) % 9 == 0)
				st.fill_box_g(Vector3i(lx, 2, lz), Vector3i(lx, 3, lz), &"water_glint" if is_glint else &"polder_water")
	# Coastal ditch reeds lining West ditch bank (lx = 1..3)
	for rz in range(52, 108, 7):
		st.fill_box_g(Vector3i(2, 7, rz), Vector3i(2, 13 + (rz % 4), rz), &"marsh_reed")
		st.fill_box_g(Vector3i(3, 7, rz + 2), Vector3i(3, 11 + (rz % 3), rz + 2), &"marsh_reed")

	# Elevated Stone Ring-Canal (*Boezem*) along North-Back & East terrace (lx = 16..127, lz = 0..34, masonry walls ly = 0..17, elevated turquoise water ly = 13..15!)
	st.fill_box_g(Vector3i(14, 0, 0), Vector3i(127, 13, 35), &"ashlar")
	st.fill_box_g(Vector3i(14, 14, 0), Vector3i(127, 17, 4), &"ashlar")
	st.fill_box_g(Vector3i(14, 14, 31), Vector3i(127, 17, 35), &"ashlar")
	st.fill_box_g(Vector3i(14, 14, 4), Vector3i(18, 17, 31), &"ashlar")
	st.fill_box_g(Vector3i(14, 18, 0), Vector3i(127, 18, 4), &"coping_stone")
	st.fill_box_g(Vector3i(14, 18, 31), Vector3i(127, 18, 35), &"coping_stone")
	st.fill_box_g(Vector3i(14, 18, 4), Vector3i(18, 18, 31), &"coping_stone")
	# Elevated turquoise ring-canal water brimming at ly = 14..16 (12 voxels HIGHER than the low polder ditch!)
	for lz in range(5, 31):
		for lx in range(19, 128):
			var frothy := (lx <= 42 and ((lx + lz) % 3 == 0))
			var glint := (not frothy and ((lx * 3 + lz) % 11 == 0))
			st.fill_box_g(Vector3i(lx, 14, lz), Vector3i(lx, 16, lz), &"sea_foam" if frothy else (&"water_glint" if glint else &"polder_water"))

	# Stepped Stone Scoop-Wheel Delivery Flume connecting external Scoop-Wheel (lx = 22..32, lz = 34..58) straight into Elevated Ring-Canal!
	st.fill_box_g(Vector3i(18, 0, 34), Vector3i(35, 13, 46), &"flemish_brick")
	st.fill_box_g(Vector3i(18, 14, 34), Vector3i(21, 17, 48), &"flemish_brick")
	st.fill_box_g(Vector3i(32, 14, 34), Vector3i(35, 17, 48), &"flemish_brick")
	st.fill_box_g(Vector3i(22, 12, 31), Vector3i(31, 16, 46), &"polder_water")
	# Foaming scoop-wheel surge splashing right into the elevated boezem discharge flume!
	for lz in range(34, 47):
		for lx in range(22, 32):
			if (lx + lz) % 2 == 0:
				st.put_g(lx, 17, lz, &"sea_foam", (lx + lz) % 3)

	# 2) VISIBLE EXTERNAL TURNING WOODEN SCOOP-WHEEL (*Scheprad*) on West flank of Mill (x = 22..31, cy = 13, cz = 58, r = 13)!
	var sw_cy := 14
	var sw_cz := 58
	var sw_r := 12
	# Brick outer wheel-race cheek wall & bearing pier (x = 17..21, z = 54..62, y = 0..17)
	st.fill_box_g(Vector3i(17, 0, 54), Vector3i(21, 17, 62), &"flemish_brick")
	st.fill_box_g(Vector3i(17, 18, 54), Vector3i(21, 18, 62), &"coping_stone")
	# Heavy Oak Drive-Shaft piercing straight out of the octagonal brick mill base (x = 19..56, y = 13..15, z = 57..59)
	st.fill_box_g(Vector3i(19, sw_cy - 1, sw_cz - 1), Vector3i(56, sw_cy + 1, sw_cz + 1), &"dark_oak")
	st.fill_box_g(Vector3i(21, sw_cy - 2, sw_cz - 2), Vector3i(22, sw_cy + 2, sw_cz + 2), &"iron")
	st.fill_box_g(Vector3i(31, sw_cy - 2, sw_cz - 2), Vector3i(32, sw_cy + 2, sw_cz + 2), &"iron")
	# Dual oak shroud rims + 12 radial timber scoop-paddles dipping into low ditch & lifting frothy turquoise water!
	for dy in range(-sw_r, sw_r + 1):
		for dz in range(-sw_r, sw_r + 1):
			var d := sqrt(float(dy * dy + dz * dz))
			var wy := sw_cy + dy
			var wz := sw_cz + dz
			if wy < 2:
				continue
			if d >= float(sw_r) - 2.4 and d <= float(sw_r) + 0.3:
				st.put_g(23, wy, wz, &"dark_oak", 0)
				st.put_g(30, wy, wz, &"dark_oak", 0)
	for pk in range(12):
		var ang := float(pk) * (TAU / 12.0)
		var py0 := maxi(2, sw_cy + int(round(sin(ang) * 3.0)))
		var pz0 := sw_cz + int(round(cos(ang) * 3.0))
		var py1 := maxi(2, sw_cy + int(round(sin(ang) * float(sw_r))))
		var pz1 := sw_cz + int(round(cos(ang) * float(sw_r)))
		for lx in range(23, 31):
			st.line6_g(Vector3i(lx, py0, pz0), Vector3i(lx, py1, pz1), &"oak" if (lx == 23 or lx == 30) else &"tarred_oak", pk % 3)
		# Frothy turquoise water scooped UP the ascending front/back side into the elevated flume!
		if cos(ang) < -0.1 and sin(ang) > -0.35:
			for lx in range(24, 30):
				st.put_g(lx, py1, pz1 - 1, &"sea_foam" if (pk % 2 == 0) else &"polder_water", 0)
	# Continuous rising foaming water plume connecting scoop-wheel paddles into the elevated ring-canal flume!
	for lz in range(44, 52):
		var wy_top := clampi(17 - (lz - 44), 4, 17)
		st.fill_box_g(Vector3i(24, 3, lz), Vector3i(29, wy_top, lz), &"polder_water")
		st.fill_box_g(Vector3i(24, wy_top, lz), Vector3i(29, wy_top, lz), &"sea_foam")

	# 3) TOWERING THATCHED OCTAGONAL SMOCK DRAINAGE WINDMILL (centered at cx = 64, cz = 60)!
	var cx := 64
	var cz := 60
	# Courtyard clinker-cobble apron around mill base (lx = 38..94, lz = 36..96)
	st.fill_box_g(Vector3i(38, 6, 36), Vector3i(94, 7, 94), &"cobble")

	# A. Sturdy Octagonal Flemish Red-Brick Base Plinth (ly = 0..22, oct radius = 21) with ashlar quoins & green Dutch door!
	for ly in range(0, 23):
		var r := 21 if ly <= 19 else 20
		var cut := int(round(float(r) * 1.42))
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var ax := absi(dx)
				var az := absi(dz)
				if ax <= r and az <= r and (ax + az) <= cut:
					var on_shell := (ax >= r - 2 or az >= r - 2 or (ax + az) >= cut - 2) or ly <= 7
					if not on_shell:
						continue
					# South-East arched brick doorway (dx = -4..4, dz >= r - 2, ly = 8..18)
					if dz >= r - 2 and dx >= -4 and dx <= 4 and ly >= 8 and ly <= 18:
						if ly == 18 or dx == -4 or dx == 4:
							st.put_g(cx + dx, ly, cz + dz, &"white_timber", 0)
						else:
							st.put_g(cx + dx, ly, cz + dz, &"dark_oak", (dx + ly) % 3)
						continue
					var is_band := (ly == 8 or ly == 21 or ly == 22)
					var is_quoin := (ax + az >= cut - 1 and (ly % 3 != 0))
					var grp: StringName = &"ashlar" if (is_band or is_quoin) else &"flemish_brick"
					st.put_g(cx + dx, ly, cz + dz, grp, (dx + ly + dz) % 4)
	# Grounded stone entry steps in front of mill doorway
	st.fill_box_g(Vector3i(cx - 5, 6, cz + 21), Vector3i(cx + 5, 8, cz + 25), &"ashlar")
	st.fill_box_g(Vector3i(cx - 4, 6, cz + 26), Vector3i(cx + 4, 7, cz + 28), &"coping_stone")

	# B. Tapering Golden-Brown Thatched Octagonal Smock Tower (ly = 23..60, radius tapers 19 -> 13!)
	for ly in range(23, 61):
		var t := float(ly - 23) / 37.0
		var r := int(round(lerpf(19.0, 12.5, t)))
		var cut := int(round(float(r) * 1.42))
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var ax := absi(dx)
				var az := absi(dz)
				if ax <= r and az <= r and (ax + az) <= cut:
					var on_shell := (ax >= r - 2 or az >= r - 2 or (ax + az) >= cut - 2) or ly == 23 or ly == 60
					if not on_shell:
						continue
					# Warm leaded mullion windows on East & West octagonal facets (ly = 34..42, 49..55)
					var is_win := ((ax >= r - 2 and az <= 3) or (az >= r - 2 and ax <= 3 and dz > 0)) \
						and ((ly >= 34 and ly <= 42) or (ly >= 49 and ly <= 55 and ax >= r - 2))
					if is_win:
						var frame := (ly == 34 or ly == 42 or ly == 49 or ly == 55 or az == 3 or ax == 3)
						st.put_g(cx + dx, ly, cz + dz, &"white_timber" if frame else &"window_glow", 0)
						continue
					# Crisp dark oak octagonal corner ribs & white gallery collar at ly = 60
					var is_rib := (ax + az == cut or ax + az == cut - 1) and (ax >= r - 3 or az >= r - 3)
					if ly == 60:
						st.put_g(cx + dx, ly, cz + dz, &"white_timber", 0)
					elif is_rib:
						st.put_g(cx + dx, ly, cz + dz, &"dark_oak", 0)
					else:
						st.put_g(cx + dx, ly, cz + dz, &"thatch", (dx + ly * 2 + dz) % 4)

	# C. Rotating Boat-Shaped Dutch Thatched Cap (ly = 61..74) with white fascia & iron weathervane!
	for ly in range(61, 75):
		var s := ly - 61
		var rx := maxi(2, 13 - (s * 10) / 14)
		var rz := maxi(3, 15 - (s * 9) / 14)
		for dz in range(-rz, rz + 1):
			for dx in range(-rx, rx + 1):
				var ax := absi(dx)
				var az := absi(dz)
				if ax * rz + az * rx <= rx * rz + rx * 2:
					var is_trim := (ly == 61 and (ax >= rx - 1 or az >= rz - 1)) or (dz == rz and ly <= 66 and ax <= 5)
					st.put_g(cx + dx, ly, cz + dz, &"white_timber" if is_trim else &"thatch", (dx + ly + dz) % 4)
	# Cap ridge timber & gilded Dutch finial spire (ly = 74..82)
	st.fill_box_g(Vector3i(cx - 1, 74, cz - 5), Vector3i(cx + 1, 75, cz + 6), &"dark_oak")
	st.fill_box_g(Vector3i(cx, 75, cz), Vector3i(cx, 81, cz), &"iron")
	st.put_g(cx, 82, cz, &"gold", 1)
	st.fill_box_g(Vector3i(cx - 2, 79, cz), Vector3i(cx + 2, 79, cz), &"brass")

	# 4) FOUR WIDE LATTICED OAK-AND-MATTE-SAIL SWEEPS (STYLE_RULES §3.4!) on South-Facing Windshaft!
	var hub_x := cx
	var hub_y := 64
	var hub_z := cz + 17
	# Heavy iron-banded oak windshaft projecting cleanly out from rotating cap front (cz + 8 .. hub_z + 2)
	st.fill_box_g(Vector3i(hub_x - 3, hub_y - 3, cz + 8), Vector3i(hub_x + 3, hub_y + 3, hub_z + 1), &"dark_oak")
	st.fill_box_g(Vector3i(hub_x - 4, hub_y - 4, hub_z - 1), Vector3i(hub_x + 4, hub_y + 4, hub_z + 1), &"iron")
	st.fill_box_g(Vector3i(hub_x - 2, hub_y - 2, hub_z + 2), Vector3i(hub_x + 2, hub_y + 2, hub_z + 2), &"brass", 1)

	var sail_len := 34
	var base_deg := 32.0  # Iconic 32°/122°/212°/302° diagonal X-sweeps so all 4 sails stay high above ground & within lot!
	for arm_i in range(4):
		var ang := deg_to_rad(base_deg + float(arm_i) * 90.0)
		var ux := cos(ang)
		var uy := sin(ang)
		var px := -uy
		var py := ux
		var arm_z := hub_z if (arm_i % 2 == 0) else (hub_z - 1)
		var canvas_z := arm_z + 1

		var tip_x := hub_x + int(round(ux * float(sail_len)))
		var tip_y := hub_y + int(round(uy * float(sail_len)))
		st.line6_g(Vector3i(hub_x, hub_y, arm_z), Vector3i(tip_x, tip_y, arm_z), &"dark_oak", 0)
		st.line6_g(Vector3i(hub_x, hub_y, canvas_z), Vector3i(tip_x, tip_y, canvas_z), &"dark_oak", 1)

		var sail_w := 10
		# Half-voxel radial sweep (`r2 = 14 .. sail_len*2`) eliminates all diagonal pinholes on matte linen sails!
		for r2 in range(14, sail_len * 2 + 1):
			var rf := float(r2) * 0.5
			var r_step := r2 / 2
			var sx := hub_x + int(round(ux * rf))
			var sy := hub_y + int(round(uy * rf))
			st.put_g(sx, sy, arm_z, &"dark_oak", 0)
			st.put_g(sx, sy, canvas_z, &"dark_oak", 0)
			# Small painted white leading windboard on windward side
			if r2 % 4 == 0:
				var lx_w := sx + int(round(px * -2.0))
				var ly_w := sy + int(round(py * -2.0))
				st.line6_g(Vector3i(sx, sy, arm_z), Vector3i(lx_w, ly_w, arm_z), &"white_timber", 0)
			# Trailing oak lattice bars & solid matte linen sailcloth (§3.4!)
			var ex := sx + int(round(px * float(sail_w)))
			var ey := sy + int(round(py * float(sail_w)))
			var is_rib := (r_step == 7 or r_step == sail_len or r_step % 5 == 0)
			if is_rib:
				st.line6_g(Vector3i(sx, sy, arm_z), Vector3i(ex, ey, arm_z), &"oak", 0)
			var is_hem := (r_step <= 8 or r_step >= sail_len - 1)
			var is_front_bar := (r_step == 13 or r_step == 19 or r_step == 25 or r_step == 30)
			if is_front_bar:
				st.line6_g(Vector3i(sx, sy, canvas_z), Vector3i(ex, ey, canvas_z), &"oak", 0)
			else:
				st.line6_g(Vector3i(sx, sy, canvas_z), Vector3i(ex, ey, canvas_z), &"sail_trim" if is_hem else &"sail_canvas", (r_step + arm_i) % 3)
			if r_step >= 8 and r_step <= sail_len - 1:
				var mx := sx + int(round(px * 5.0))
				var my := sy + int(round(py * 5.0))
				st.put_g(mx, my, canvas_z, &"oak", 1)
			st.put_g(ex, ey, canvas_z, &"sail_trim", arm_i % 2)

	# 5) REAR WOODEN TAIL-POLE & SPOKED WINCH WHEEL (sweeping down to East courtyard!)
	var tp_top := Vector3i(cx + 10, 62, cz - 6)
	var tp_mid := Vector3i(91, 36, 48)
	var tp_bot := Vector3i(108, 10, 44)
	for dy in range(0, 3):
		st.line6_g(tp_top + Vector3i(0, dy, 0), tp_mid + Vector3i(0, dy, 0), &"dark_oak", 0)
		st.line6_g(tp_mid + Vector3i(0, dy, 0), tp_bot + Vector3i(0, dy, 0), &"dark_oak", 0)
	# Diagonal Dutch tail-pole struts anchored solidly from cap collar directly into main tail-pole midpoint!
	st.line6_g(Vector3i(cx + 9, 61, cz + 4), tp_mid, &"oak", 0)
	st.line6_g(Vector3i(cx + 9, 61, cz - 9), tp_mid, &"oak", 0)
	# Grounded spoked tail-pole winch wheel & anchor bollard at (108, 7..15, 44)
	st.fill_box_g(Vector3i(107, 6, 43), Vector3i(109, 13, 45), &"iron")
	for dy in range(-5, 6):
		for dz in range(-5, 6):
			var d := sqrt(float(dy * dy + dz * dz))
			if d >= 3.8 and d <= 5.2 and 11 + dy >= 7:
				st.put_g(108, 11 + dy, 44 + dz, &"oak", 0)
				st.put_g(109, 11 + dy, 44 + dz, &"iron", 0)
	for sk in range(6):
		var a := float(sk) * (TAU / 6.0)
		st.line6_g(Vector3i(108, 11, 44), Vector3i(108, maxi(7, 11 + int(round(sin(a) * 4.5))), 44 + int(round(cos(a) * 4.5))), &"dark_oak", 0)
	# Timber mooring anchor posts on East side
	for mp: Vector3i in [Vector3i(106, 6, 62), Vector3i(104, 6, 78), Vector3i(96, 6, 92)]:
		st.fill_box_g(mp, mp + Vector3i(2, 7, 2), &"tarred_oak")
		st.put_g(mp.x + 1, mp.y + 8, mp.z + 1, &"iron", 0)

	# 6) 100% RoT WATER-BOARD BANNER FLYING PROUDLY ON STAFF + WARM LANTERN POST!
	st.fill_box_g(Vector3i(92, 6, 82), Vector3i(93, 38, 83), &"oak", 0)
	st.put_g(92, 39, 82, &"gold", 1)
	_stamp_heraldry_flag_on_staff(st, 94, 37, 82, Vector3i(1, 0, 0), arms, 18, 12)
	_build_polder_lantern_post(st, 44, 7, 86)

	st.door_world_pos = st.wp(cx, 7, cz + 29)
	st.walk_start_world = st.wp(cx, 7, 102)
	st.walk_target_world = st.wp(cx, 7, cz + 29)
	st.anchors["windshaft_hub"] = st.wp(hub_x, hub_y, hub_z)
	st.anchors["scoop_wheel"] = st.wp(26, sw_cy, sw_cz)
	st.anchors["boezem_canal"] = st.wp(64, 16, 18)


# ===================================================================== 2. armored_clay_sea_dyke_and_tidal_sluice
# Dramatic hydraulic cross-section: HIGH stormy North-Sea waves crashing against a sloped
# basalt-revetted, clay-core & wicker-fascine Armored Sea-Dyke with an arched oak One-Way
# Tidal Flap-Sluice, protecting lush low-lying emerald polder pasture BELOW sea level!

static func _build_armored_clay_sea_dyke_and_tidal_sluice(st: _PolderBuildState) -> void:
	var arms: Dictionary = st.plan["arms"]
	st.fill_ground_pad(&"wet_stone", &"basalt")

	# Cross-section layout along X (lx = 0..135):
	#   North Sea Storm Surge (Seaward West): lx = 0..46, sea surface HIGH at ly = 30..35 with curling foam waves!
	#   Armored Clay-Fascine Sea-Dyke:        lx = 36..86, sloping up to crown at ly = 44 (10 vox above surge!)
	#     - Cutaway front face (lz = 0..6) reveals internal Clay Core + Wicker Fascine mats + Basalt Revetment!
	#     - Arched Oak One-Way Tidal Flap-Sluice (*Uitwateringssluis*) pierces dyke at lz = 44..68!
	#   Low-Lying Reclaimed Polder (East):    lx = 86..135, sitting CLEANLY BELOW SEA LEVEL at ly = 8..10!

	# 1) Seaward Stormy North Sea Basin (lx = 0..45, lz = 0..111, deep cobalt water rising to ly = 30..35!)
	for lz in range(0, 112):
		for lx in range(0, 46):
			var wave_h := 30 + int(round(sin(float(lx) * 0.28 + float(lz) * 0.14) * 2.2 + cos(float(lz) * 0.22) * 1.4))
			# Dramatic crashing surge crest where waves slam into the seaward dyke toe (lx = 34..45)!
			if lx >= 33:
				wave_h += clampi((lx - 32) / 2, 0, 5)
			st.fill_box_g(Vector3i(lx, 0, lz), Vector3i(lx, 2, lz), &"basalt")
			st.fill_box_g(Vector3i(lx, 3, lz), Vector3i(lx, wave_h - 1, lz), &"storm_sea")
			var is_crest := (lx >= 35) or ((lx + lz) % 7 == 0 and wave_h >= 32) or (lx >= 14 and lx <= 18 and (lz % 9 < 5))
			st.put_g(lx, wave_h, lz, &"sea_foam" if is_crest else &"storm_sea", (lx + lz) % 4)
			if lx >= 38 and (lz % 5 < 3):
				st.put_g(lx, wave_h + 1, lz, &"sea_foam", 2)

	# 2) Tarred Oak Seaward Breakwater Pilings & Woven Wicker-Fascine Toe Mattress (lx = 32..42)!
	for pz in range(4, 108, 6):
		var ph := 35 if (pz % 12 == 4) else 32
		st.fill_box_g(Vector3i(33, 0, pz), Vector3i(35, ph, pz + 2), &"tarred_oak")
		st.fill_box_g(Vector3i(33, ph - 3, pz), Vector3i(35, ph - 3, pz + 2), &"iron")
	st.fill_box_g(Vector3i(36, 0, 0), Vector3i(46, 18, 111), &"fascine_wicker")

	# 3) MONUMENTAL ARMORED CLAY-CORE & BASALT-REVETTED SEA-DYKE (lx = 38..88, crown at ly = 44!)
	for lx in range(38, 89):
		var dyke_h := 44
		if lx < 54:
			# Seaward armored slope rising smoothly from ly = 18 (lx=38) up to crown ly = 44 (lx=54)
			dyke_h = 18 + ((lx - 38) * 26) / 16
		elif lx > 68:
			# Leeward emerald grass slope dropping cleanly from crown ly = 44 (lx=68) down to sunken polder ly = 10 (lx=88)!
			dyke_h = 44 - ((lx - 68) * 34) / 20
		for lz in range(0, 112):
			# Reserve space for Arched Stone Sluice Culvert at lz = 44..68 (built cleanly below!)
			var in_sluice := (lz >= 44 and lz <= 68 and lx >= 44 and lx <= 88)
			if in_sluice:
				continue
			for ly in range(0, dyke_h + 1):
				var grp: StringName = &"clay_core"
				if lx <= 55 and ly >= dyke_h - 3:
					# Heavy interlocking basalt & ashlar wave-armor revetment on seaward face!
					grp = &"basalt" if ((lx + lz) % 3 != 0) else &"wet_stone"
				elif lx <= 55 and ly >= dyke_h - 6 and ly < dyke_h - 3:
					# Woven golden wicker-fascine under-mat visible cleanly on the front cutaway slice (lz = 0..4)!
					grp = &"fascine_wicker"
				elif lx >= 55 and lx <= 68 and ly >= dyke_h - 1:
					# Brick-and-cobble patrol crest road atop the sea-dyke!
					grp = &"cobble" if (lx >= 57 and lx <= 66) else &"dyke_turf"
				elif lx > 68 and ly >= dyke_h - 2:
					# Lush green leeward turf slope
					grp = &"dyke_turf"
				elif ly <= 10:
					grp = &"clay_core"
				st.put_g(lx, ly, lz, grp, (lx + ly + lz) % 3)

	# Oak dyke-crest rail posts & white flood-watch bollards along crown (lx = 56 & 67)
	for rz in range(4, 108, 12):
		if rz >= 40 and rz <= 72:
			continue
		st.fill_box_g(Vector3i(56, 44, rz), Vector3i(56, 48, rz + 1), &"white_timber")
		st.fill_box_g(Vector3i(67, 44, rz), Vector3i(67, 48, rz + 1), &"oak")

	# 4) ARCHED OAK ONE-WAY TIDAL FLAP-SLUICE (*Uitwateringssluis*, lz = 44..68, lx = 44..88)!
	#    Massive dressed limestone & brick sluice portal cutting right through the Armored Sea-Dyke!
	var sz0 := 44
	var sz1 := 68
	var szc := 56
	# Solid stone culvert base floor (ly = 0..5) & tall flanking stone headwalls (ly = 0..46)
	st.fill_box_g(Vector3i(44, 0, sz0), Vector3i(88, 5, sz1), &"wet_stone")
	st.fill_box_g(Vector3i(44, 6, sz0), Vector3i(88, 45, sz0 + 5), &"ashlar")
	st.fill_box_g(Vector3i(44, 6, sz1 - 5), Vector3i(88, 45, sz1), &"ashlar")
	# Stone arched barrel vault spanning over the sluice tunnel (ly = 22..45, open arch bore ly = 6..25, lz = 50..62)
	for lx in range(44, 89):
		var top_y := 45 if (lx >= 50 and lx <= 72) else (45 - absi(lx - 61) / 2)
		top_y = clampi(top_y, 26, 46)
		for lz in range(sz0 + 5, sz1 - 4):
			var dz := absi(lz - szc)
			var arch_y := 22 - (dz * dz) / 10
			for ly in range(maxi(14, arch_y), top_y + 1):
				var is_voussoir := (ly <= arch_y + 2 and (lx <= 47 or lx >= 84))
				st.put_g(lx, ly, lz, &"coping_stone" if is_voussoir else &"ashlar", (lx + ly + lz) % 4)
	# Heavy Iron-Strapped Oak One-Way Hinged Flap-Gate visible cleanly inside the East & West arched sluice portals!
	for ly in range(6, 23):
		var tilt_x := 47 + (23 - ly) / 6  # Seaward angled one-way storm flap-gate
		for lz in range(50, 63):
			var is_strap := (ly == 9 or ly == 14 or ly == 19 or lz == 50 or lz == 62)
			st.fill_box_g(Vector3i(tilt_x, ly, lz), Vector3i(tilt_x + 1, ly, lz), &"iron" if is_strap else &"tarred_oak")
	# Leeward Arched Oak Flap-Sluice Door & Brass Hinge Pintles prominently displayed at East portal (lx = 83..85, ly = 9..22, lz = 50..62)!
	for ly in range(9, 22):
		var tilt_e := 83 + (22 - ly) / 5
		for lz in range(50, 63):
			var dz := absi(lz - szc)
			if ly > 22 - (dz * dz) / 10:
				continue
			var is_band := (ly == 11 or ly == 16 or ly == 20 or lz == 51 or lz == 61)
			st.fill_box_g(Vector3i(tilt_e, ly, lz), Vector3i(tilt_e + 1, ly, lz), &"iron" if is_band else &"oak")
	# Brass hinge bar across top of leeward sluice arch + foaming turquoise discharge pouring underneath into polder ditch!
	st.fill_box_g(Vector3i(85, 22, 50), Vector3i(87, 23, 62), &"brass")
	st.fill_box_g(Vector3i(51, 6, 50), Vector3i(88, 7, 62), &"polder_water")
	st.fill_box_g(Vector3i(85, 8, 52), Vector3i(89, 8, 60), &"sea_foam")
	# Brick & Timber Sluice-Winch Gatehouse crowning the Sea-Dyke directly over the sluice (lx = 54..68, lz = 45..67, ly = 45..62)!
	st.fill_box_g(Vector3i(54, 45, 45), Vector3i(68, 46, 67), &"coping_stone")
	for ly in range(47, 57):
		for lz in range(46, 67):
			for lx in range(55, 68):
				if lx == 55 or lx == 67 or lz == 46 or lz == 66:
					var is_win := (ly >= 50 and ly <= 54 and ((lx == 67 and lz >= 53 and lz <= 59) or (lz == 66 and lx >= 59 and lx <= 63)))
					if is_win:
						st.put_g(lx, ly, lz, &"window_glow", 0)
					else:
						st.put_g(lx, ly, lz, &"flemish_brick", (lx + ly + lz) % 4)
	# Steep terracotta pantile roof over Sluice Gatehouse (ly = 57..64)
	for step_r in range(0, 8):
		var ry := 57 + step_r
		st.fill_box_g(Vector3i(54 + step_r, ry, 45), Vector3i(68 - step_r, ry, 67), &"pantile")
	# Iron lifting chains descending cleanly from winch house to sluice headwall
	st.fill_box_g(Vector3i(52, 24, 52), Vector3i(54, 48, 53), &"iron")
	st.fill_box_g(Vector3i(52, 24, 59), Vector3i(54, 48, 60), &"iron")
	# Water-Board Heraldry Banner flying high on the Sea-Dyke Sluice Gatehouse!
	st.fill_box_g(Vector3i(61, 64, 56), Vector3i(61, 74, 56), &"oak", 0)
	st.put_g(61, 75, 56, &"gold", 1)
	_stamp_heraldry_flag_on_staff(st, 62, 73, 56, Vector3i(1, 0, 0), arms, 16, 10)

	# 5) LUSH LOW-LYING EMERALD POLDER PASTURE SITTING CLEANLY BELOW SEA LEVEL (lx = 86..135, ly = 0..10 vs Sea ly = 34!)
	st.fill_box_g(Vector3i(86, 0, 0), Vector3i(135, 7, 111), &"polder_soil")
	st.fill_box_g(Vector3i(86, 8, 0), Vector3i(135, 9, 111), &"polder_grass")
	# Straight turquoise polder drainage ditch extending East from the Tidal Flap-Sluice outfall (lz = 50..62, ly = 6..7)
	for lx in range(86, 136):
		for lz in range(49, 64):
			st.clear_box(Vector3i(lx, 6, lz), Vector3i(lx, 12, lz))
			if lz == 49 or lz == 63:
				st.fill_box_g(Vector3i(lx, 5, lz), Vector3i(lx, 9, lz), &"wet_stone")
			else:
				var glint := ((lx + lz * 2) % 8 == 0)
				st.fill_box_g(Vector3i(lx, 6, lz), Vector3i(lx, 7, lz), &"water_glint" if glint else &"polder_water")

	# Grazing Matte-Wool Polder Sheep on sunken emerald pasture (proving dry safe farmland far below sea level!)
	for sp: Vector3i in [Vector3i(102, 10, 26), Vector3i(118, 10, 34), Vector3i(104, 10, 82), Vector3i(120, 10, 88)]:
		_build_polder_sheep(st, sp)
	# Golden Lowland Hayricks & Pollard Willow Trees along sunken polder ditch!
	_build_pollard_willow(st, 96, 10, 18)
	_build_pollard_willow(st, 124, 10, 74)
	for hp: Vector3i in [Vector3i(114, 10, 16), Vector3i(112, 10, 96)]:
		st.fill_box_g(hp, hp + Vector3i(7, 4, 6), &"polder_wheat")
		st.fill_box_g(hp + Vector3i(1, 5, 1), hp + Vector3i(6, 7, 5), &"thatch")
		st.fill_box_g(hp + Vector3i(2, 8, 2), hp + Vector3i(5, 9, 4), &"thatch")

	_build_polder_lantern_post(st, 66, 45, 74)

	st.door_world_pos = st.wp(62, 45, 72)
	st.walk_start_world = st.wp(62, 45, 104)
	st.walk_target_world = st.wp(62, 45, 72)
	st.anchors["storm_sea_crest"] = st.wp(38, 34, 56)
	st.anchors["tidal_flap_sluice"] = st.wp(48, 14, 56)
	st.anchors["sunken_polder_pasture"] = st.wp(112, 10, 30)


# ===================================================================== 3. reclaimed_tulip_and_wheat_polder_farm
# Sun-drenched geometric polder garden drained by straight parallel turquoise ditches,
# blazing striped beds of Crimson, Gold & Violet Royal Tulips beside golden wheat strips,
# step-gabled Flemish brick lowland farmhouse, wooden drawbridge & harvest cart!

static func _build_reclaimed_tulip_and_wheat_polder_farm(st: _PolderBuildState) -> void:
	var arms: Dictionary = st.plan["arms"]
	st.fill_ground_pad(&"polder_soil", &"clay_core")

	# 1) Geometric Reclaimed Polder Plots divided by 3 Straight Parallel Turquoise Drainage Ditches!
	#    Base reclaimed loam deck (ly = 0..7)
	st.fill_box_g(Vector3i(0, 0, 0), Vector3i(131, 6, 111), &"polder_soil")
	st.fill_box_g(Vector3i(0, 7, 0), Vector3i(131, 7, 111), &"polder_grass")

	# Straight Parallel Turquoise Polder Ditches:
	#   - Central Canal-Ditch running East-West at lz = 48..59 (spanned by wooden Dutch drawbridge!)
	#   - Eastern Field Ditch running North-South at lx = 90..97 (lz = 60..111)
	#   - Western Rim Ditch running North-South at lx = 2..9 (lz = 0..111)
	for lx in range(0, 132):
		for lz in range(48, 60):
			st.clear_box(Vector3i(lx, 3, lz), Vector3i(lx, 9, lz))
			if lz == 48 or lz == 59:
				st.fill_box_g(Vector3i(lx, 2, lz), Vector3i(lx, 7, lz), &"tarred_oak")
			else:
				var gl := ((lx * 2 + lz) % 9 == 0)
				st.fill_box_g(Vector3i(lx, 3, lz), Vector3i(lx, 5, lz), &"water_glint" if gl else &"polder_water")

	for lz in range(60, 112):
		for lx in range(90, 98):
			st.clear_box(Vector3i(lx, 3, lz), Vector3i(lx, 9, lz))
			if lx == 90 or lx == 97:
				st.fill_box_g(Vector3i(lx, 2, lz), Vector3i(lx, 7, lz), &"tarred_oak")
			else:
				st.fill_box_g(Vector3i(lx, 3, lz), Vector3i(lx, 5, lz), &"polder_water")

	for lz in range(0, 112):
		for lx in range(2, 10):
			st.clear_box(Vector3i(lx, 3, lz), Vector3i(lx, 9, lz))
			if lx == 2 or lx == 9:
				st.fill_box_g(Vector3i(lx, 2, lz), Vector3i(lx, 7, lz), &"tarred_oak")
			else:
				st.fill_box_g(Vector3i(lx, 3, lz), Vector3i(lx, 5, lz), &"polder_water")

	# 2) BLAZING VIBRANT STRIPED BEDS OF CRIMSON, GOLD & VIOLET ROYAL TULIPS!
	#    South-West Prime Bulb Fields (lx = 14..86, lz = 63..107): 6 bold raised geometric stripes!
	var tulip_stripes: Array[StringName] = [
		&"tulip_crimson",
		&"tulip_gold",
		&"tulip_violet",
		&"tulip_crimson",
		&"tulip_gold",
		&"tulip_violet",
	]
	for si in tulip_stripes.size():
		var bz0 := 63 + si * 7
		var bz1 := bz0 + 4
		var tcol: StringName = tulip_stripes[si]
		# Dark fertile raised polder loam ridge
		st.fill_box_g(Vector3i(14, 7, bz0), Vector3i(86, 8, bz1), &"polder_soil")
		# Dense vibrant Royal Tulip stems & bright cup blooms!
		for lx in range(15, 86, 2):
			for lz in range(bz0, bz1 + 1, 2):
				var h_var := (lx + lz + si) % 2
				st.fill_box_g(Vector3i(lx, 9, lz), Vector3i(lx, 10 + h_var, lz), &"tulip_stem")
				st.fill_box_g(Vector3i(lx, 11 + h_var, lz), Vector3i(lx, 12 + h_var, lz), tcol, (lx + si) % 3)
				# Lush overlapping petal crown so stripes pop unmistakably from 3/4 camera!
				if lx + 1 <= 85:
					st.put_g(lx + 1, 9, lz, &"tulip_stem", 1)
					st.put_g(lx + 1, 11 + h_var, lz, tcol, (lx + lz) % 3)

	# North-East Secondary Tulip & Bulb-Nursery Beds (lx = 76..126, lz = 10..44): 4 bold stripes!
	var ne_stripes: Array[StringName] = [&"tulip_gold", &"tulip_crimson", &"tulip_violet", &"tulip_gold"]
	for si in ne_stripes.size():
		var bz0 := 10 + si * 8
		var bz1 := bz0 + 5
		var tcol: StringName = ne_stripes[si]
		st.fill_box_g(Vector3i(76, 7, bz0), Vector3i(126, 8, bz1), &"polder_soil")
		for lx in range(77, 126, 2):
			for lz in range(bz0, bz1 + 1, 2):
				st.fill_box_g(Vector3i(lx, 9, lz), Vector3i(lx, 10, lz), &"tulip_stem")
				st.fill_box_g(Vector3i(lx, 11, lz), Vector3i(lx, 12, lz), tcol, (lx + lz) % 3)
				if lx + 1 <= 125:
					st.put_g(lx + 1, 11, lz, tcol, 1)

	# 3) TALL GOLDEN RECLAIMED POLDER WHEAT STRIPS (South-East Tract lx = 101..128, lz = 63..107)!
	st.fill_box_g(Vector3i(100, 7, 62), Vector3i(129, 8, 108), &"polder_soil")
	for lx in range(101, 129):
		for lz in range(63, 108):
			if lz % 7 == 6:
				continue  # Crisp irrigation furrow between golden wheat strips
			var wh := 13 + ((lx * 3 + lz * 5) % 4)
			st.fill_box_g(Vector3i(lx, 9, lz), Vector3i(lx, 11, lz), &"marsh_reed")
			st.fill_box_g(Vector3i(lx, 12, lz), Vector3i(lx, wh, lz), &"polder_wheat", (lx + lz) % 4)

	# 4) FLEMISH STEP-GABLED RED-BRICK LOWLAND FARMHOUSE (North-West lx = 14..52, lz = 8..42)!
	st.fill_box_g(Vector3i(12, 7, 6), Vector3i(72, 7, 46), &"cobble")
	var fx0 := 14
	var fx1 := 50
	var fz0 := 10
	var fz1 := 38
	# Brick walls with crisp lime-white quoins, red-and-white Dutch shutters & warm leaded windows!
	for ly in range(8, 30):
		for lz in range(fz0, fz1 + 1):
			for lx in range(fx0, fx1 + 1):
				var on_wall := (lx == fx0 or lx == fx1 or lz == fz0 or lz == fz1)
				if not on_wall:
					continue
				# Front arched doorway (lz == fz1, lx = 28..35, ly = 8..21)
				if lz == fz1 and lx >= 28 and lx <= 35 and ly <= 21:
					if ly == 21 or lx == 28 or lx == 35:
						st.put_g(lx, ly, lz, &"white_timber", 0)
					else:
						st.put_g(lx, ly, lz, &"dark_oak", (lx + ly) % 3)
					continue
				# Front windows with warm glow + bright white/green shutters!
				var in_fwin := (lz == fz1 and ly >= 13 and ly <= 21 and ((lx >= 18 and lx <= 24) or (lx >= 39 and lx <= 45)))
				var in_swin := (lx == fx1 and ly >= 13 and ly <= 21 and lz >= 20 and lz <= 28)
				if in_fwin or in_swin:
					var frame := (ly == 13 or ly == 21 or lx == 18 or lx == 24 or lx == 39 or lx == 45 or lz == 20 or lz == 28)
					st.put_g(lx, ly, lz, &"white_timber" if frame else &"window_glow", 0)
					continue
				var is_quoin := ((lx <= fx0 + 1 or lx >= fx1 - 1) and (lz <= fz0 + 1 or lz >= fz1 - 1) and (ly % 3 != 0))
				st.put_g(lx, ly, lz, &"ashlar" if is_quoin else &"flemish_brick", (lx + ly + lz) % 4)
	# Iconic Flemish Crow-Stepped Brick Gables (East & West ends) + Steep Terracotta Pantile Roof (ly = 30..48)!
	for step_r in range(0, 16):
		var ry := 30 + step_r
		var rz0 := fz0 - 1 + step_r
		var rz1 := fz1 + 1 - step_r
		if rz0 > rz1:
			break
		# Pantile sloped roof planes
		for lx in range(fx0 + 1, fx1):
			st.fill_box_g(Vector3i(lx, ry, rz0), Vector3i(lx, ry, rz0 + 1), &"pantile")
			st.fill_box_g(Vector3i(lx, ry, rz1 - 1), Vector3i(lx, ry, rz1), &"pantile")
		# Crow-stepped brick gable end walls (lx = fx0, fx1) with crisp stone coping caps!
		var step_z0 := fz0 + (step_r / 3) * 3
		var step_z1 := fz1 - (step_r / 3) * 3
		if step_z0 <= step_z1:
			st.fill_box_g(Vector3i(fx0, ry, step_z0), Vector3i(fx0, ry, step_z1), &"flemish_brick")
			st.fill_box_g(Vector3i(fx1, ry, step_z0), Vector3i(fx1, ry, step_z1), &"flemish_brick")
			if step_r % 3 == 2:
				st.put_g(fx0, ry + 1, step_z0, &"coping_stone", 0)
				st.put_g(fx0, ry + 1, step_z1, &"coping_stone", 0)
				st.put_g(fx1, ry + 1, step_z0, &"coping_stone", 0)
				st.put_g(fx1, ry + 1, step_z1, &"coping_stone", 0)
	# Brick hearth chimney rising cleanly from roof ridge (lx = 22..26, lz = 22..26, ly = 42..55)
	st.fill_box_g(Vector3i(22, 30, 22), Vector3i(26, 54, 26), &"flemish_brick")
	st.fill_box_g(Vector3i(21, 55, 21), Vector3i(27, 55, 27), &"coping_stone")
	# 100% RoT Polder Freehold Banner hung cleanly on the East Flemish Brick Gable!
	_stamp_heraldry_wall_banner(st, 28, 28, fz1, Vector3i(0, 0, 1), arms, 12, 10)

	# 5) ICONIC WHITE-BEAM DUTCH WOODEN POLDER DRAWBRIDGE spanning central turquoise ditch (lx = 54..68, lz = 47..60)!
	# Grounded brick bridge abutments on North & South ditch banks
	st.fill_box_g(Vector3i(54, 4, 46), Vector3i(68, 9, 49), &"flemish_brick")
	st.fill_box_g(Vector3i(54, 4, 58), Vector3i(68, 9, 61), &"flemish_brick")
	# Arched oak plank bridge deck spanning smoothly over water (ly = 9..11)
	for lz in range(47, 61):
		var arch := 1 if (lz >= 51 and lz <= 56) else 0
		st.fill_box_g(Vector3i(55, 9 + arch, lz), Vector3i(67, 10 + arch, lz), &"oak")
		st.put_g(55, 11 + arch, lz, &"white_timber", 0)
		st.put_g(67, 11 + arch, lz, &"white_timber", 0)
	# Tall White-Painted Dutch Portal Posts & Overhead Balance Beam (*Ophaalbrug*) + Iron Lifting Chains!
	st.fill_box_g(Vector3i(55, 10, 47), Vector3i(56, 27, 48), &"white_timber")
	st.fill_box_g(Vector3i(66, 10, 47), Vector3i(67, 27, 48), &"white_timber")
	st.fill_box_g(Vector3i(55, 26, 47), Vector3i(67, 27, 48), &"white_timber")
	# Twin angled overhead white balance beams pivoting over the portal posts!
	st.line6_g(Vector3i(55, 21, 39), Vector3i(55, 29, 57), &"white_timber", 0)
	st.line6_g(Vector3i(56, 21, 39), Vector3i(56, 29, 57), &"white_timber", 0)
	st.line6_g(Vector3i(66, 21, 39), Vector3i(66, 29, 57), &"white_timber", 0)
	st.line6_g(Vector3i(67, 21, 39), Vector3i(67, 29, 57), &"white_timber", 0)
	st.fill_box_g(Vector3i(55, 21, 39), Vector3i(67, 22, 40), &"white_timber")
	# Iron lifting chains dropping cleanly from balance tips down into bridge deck!
	st.fill_box_g(Vector3i(55, 11, 57), Vector3i(55, 29, 57), &"iron")
	st.fill_box_g(Vector3i(67, 11, 57), Vector3i(67, 29, 57), &"iron")

	# 6) WOODEN HARVEST CART PILED WITH ROYAL TULIP CRATES & GOLDEN WHEAT SHEAVES (farm lane lx = 54..70, lz = 18..34)!
	_build_tulip_harvest_cart(st, 56, 8, 22)
	_build_pollard_willow(st, 12, 8, 43)
	_build_pollard_willow(st, 124, 8, 44)
	_build_polder_lantern_post(st, 52, 8, 44)

	st.door_world_pos = st.wp(61, 10, 62)
	st.walk_start_world = st.wp(61, 8, 106)
	st.walk_target_world = st.wp(61, 8, 44)
	st.anchors["farmhouse"] = st.wp(32, 20, 24)
	st.anchors["drawbridge"] = st.wp(61, 12, 54)
	st.anchors["tulip_beds"] = st.wp(50, 12, 82)
	st.anchors["wheat_field"] = st.wp(114, 12, 84)


# ===================================================================== 4. dyke_reeve_spade_court_and_flood_gauge
# Brick Water-Board inspection pavilion beside a tall graduated marble-and-brass Storm-Tide
# Flood Gauge Pillar marked with high-water bands, brass flood-warning bell, ceremonial
# Iron-Shod *Spaderecht* Spade planted upright in a turf dyke-mound, & flood-map ledger table!

static func _build_dyke_reeve_spade_court_and_flood_gauge(st: _PolderBuildState) -> void:
	var arms: Dictionary = st.plan["arms"]
	st.fill_ground_pad(&"polder_grass", &"polder_soil")

	# 1) Brick-Cobble Water-Board Courtyard, Stone Tidal Gauge Basin (East) & Green Turf Dyke-Mound (Front-Center)!
	st.fill_box_g(Vector3i(0, 0, 0), Vector3i(123, 5, 111), &"polder_soil")
	st.fill_box_g(Vector3i(0, 6, 0), Vector3i(123, 6, 111), &"cobble")
	# Turquoise tidal inspection basin along East flank (lx = 86..118, lz = 26..96) feeding the Storm-Tide Gauge Pillar!
	st.fill_box_g(Vector3i(84, 0, 24), Vector3i(120, 7, 98), &"ashlar")
	for lz in range(28, 95):
		for lx in range(88, 117):
			st.clear_box(Vector3i(lx, 3, lz), Vector3i(lx, 9, lz))
			var gl := ((lx + lz) % 8 == 0)
			st.fill_box_g(Vector3i(lx, 3, lz), Vector3i(lx, 5, lz), &"water_glint" if gl else &"polder_water")
	st.fill_box_g(Vector3i(84, 8, 24), Vector3i(120, 8, 27), &"coping_stone")
	st.fill_box_g(Vector3i(84, 8, 95), Vector3i(120, 8, 98), &"coping_stone")
	st.fill_box_g(Vector3i(84, 8, 28), Vector3i(87, 8, 94), &"coping_stone")
	st.fill_box_g(Vector3i(117, 8, 28), Vector3i(120, 8, 94), &"coping_stone")

	# 2) RED-BRICK WATER-BOARD INSPECTION PAVILION (North-West lx = 10..74, lz = 10..50, ly = 7..52)!
	#    Raised ashlar platform steps
	st.fill_box_g(Vector3i(8, 6, 8), Vector3i(76, 9, 52), &"ashlar")
	st.fill_box_g(Vector3i(18, 6, 53), Vector3i(66, 8, 56), &"coping_stone")
	# Back & side Flemish brick walls (open arched inspection porch on South front so Ledger Table is crystal clear!)
	for ly in range(10, 34):
		for lx in range(10, 75):
			# Back north wall (lz = 10..13)
			var is_back_win := (ly >= 18 and ly <= 27 and ((lx >= 20 and lx <= 28) or (lx >= 56 and lx <= 64)))
			st.fill_box_g(Vector3i(lx, ly, 10), Vector3i(lx, ly, 13), &"window_glow" if is_back_win else &"flemish_brick")
		for lz in range(14, 49):
			var is_side_win := (ly >= 18 and ly <= 27 and lz >= 26 and lz <= 36)
			st.fill_box_g(Vector3i(10, ly, lz), Vector3i(13, ly, lz), &"window_glow" if is_side_win else &"flemish_brick")
			st.fill_box_g(Vector3i(71, ly, lz), Vector3i(74, ly, lz), &"window_glow" if is_side_win else &"flemish_brick")
	# Front Brick Colonnade Pillars + Stone Arches (lz = 47..50, 4 pillars leaving 3 grand open arches!)
	for px: int in [10, 30, 52, 71]:
		st.fill_box_g(Vector3i(px, 10, 47), Vector3i(px + 3, 33, 50), &"flemish_brick")
		st.fill_box_g(Vector3i(px, 31, 47), Vector3i(px + 3, 33, 50), &"coping_stone")
	st.fill_box_g(Vector3i(10, 32, 47), Vector3i(74, 34, 50), &"ashlar")
	# Steep Blue-Slate Pavilion Roof meeting cleanly at ridge (ly = 35..56, rz0..rz1 closing completely at lz = 30)!
	for step_r in range(0, 22):
		var ry := 35 + step_r
		var rz0 := 9 + step_r
		var rz1 := 51 - step_r
		if rz0 > rz1:
			break
		st.fill_box_g(Vector3i(9, ry, rz0), Vector3i(75, ry, mini(rz1, rz0 + 1)), &"slate")
		st.fill_box_g(Vector3i(9, ry, maxi(rz0, rz1 - 1)), Vector3i(75, ry, rz1), &"slate")
		if rz0 + 2 <= rz1 - 2:
			st.fill_box_g(Vector3i(10, ry, rz0 + 2), Vector3i(12, ry, rz1 - 2), &"flemish_brick")
			st.fill_box_g(Vector3i(72, ry, rz0 + 2), Vector3i(74, ry, rz1 - 2), &"flemish_brick")
	st.fill_box_g(Vector3i(9, 57, 29), Vector3i(75, 58, 31), &"brass")
	# 100% RoT Dyke-Reeve Water-Board Heraldry Banner hung grandly on the Back Wall & Front Gable!
	_stamp_heraldry_wall_banner(st, 35, 31, 13, Vector3i(0, 0, 1), arms, 16, 14)

	# 3) DYKE-REEVE'S FLOOD-MAP LEDGER TABLE UNDER PAVILION COLONNADE (lx = 28..56, lz = 26..42, ly = 10..19)!
	for tx: int in [29, 54]:
		for tz: int in [28, 40]:
			st.fill_box_g(Vector3i(tx, 10, tz), Vector3i(tx + 1, 16, tz + 1), &"dark_oak")
	st.fill_box_g(Vector3i(28, 17, 27), Vector3i(56, 18, 41), &"oak")
	# Unrolled Matte Parchment Flood-Map Chart (§3.4!) with turquoise coastal polder diagram & crimson surge line!
	st.fill_box_g(Vector3i(31, 19, 29), Vector3i(52, 19, 39), &"parchment")
	st.fill_box_g(Vector3i(33, 19, 31), Vector3i(38, 19, 37), &"polder_water")
	st.fill_box_g(Vector3i(39, 19, 31), Vector3i(40, 19, 37), &"gauge_red")
	st.fill_box_g(Vector3i(41, 19, 31), Vector3i(49, 19, 37), &"polder_grass")
	# Brass dividers, inkpot & wax-sealed Charter scroll on table corner!
	st.fill_box_g(Vector3i(53, 19, 30), Vector3i(54, 20, 32), &"brass")
	st.fill_box_g(Vector3i(53, 19, 36), Vector3i(55, 20, 38), &"her_gules")
	# Oak Water-Board Magistrate Benches behind & beside ledger table
	st.fill_box_g(Vector3i(32, 10, 21), Vector3i(52, 13, 24), &"oak")
	st.fill_box_g(Vector3i(18, 10, 30), Vector3i(22, 13, 39), &"oak")

	# 4) TALL GRADUATED MARBLE-AND-BRASS STORM-TIDE FLOOD GAUGE PILLAR + BRASS FLOOD-WARNING BELL (East Basin lx = 98..106, lz = 56..64)!
	var gx := 102
	var gz := 60
	# Submerged stepped stone foundation plinth rising cleanly out of the tidal gauge basin (ly = 0..11)
	st.fill_box_g(Vector3i(gx - 5, 0, gz - 5), Vector3i(gx + 5, 10, gz + 5), &"ashlar")
	st.fill_box_g(Vector3i(gx - 4, 11, gz - 4), Vector3i(gx + 4, 12, gz + 4), &"coping_stone")
	# Tall Graduated White Marble Storm-Tide Gauge Shaft (ly = 13..56) with Brass Ticks & Vivid High-Water Storm Bands!
	for ly in range(13, 57):
		var grp: StringName = &"marble"
		# Historical High-Water Gauge Bands:
		#   ly = 23..24 -> Brass Mean High Tide (0 cm)
		#   ly = 33..34 -> Brass Mud-Bank Crest (260 cm)
		#   ly = 45..47 -> VIVID CRIMSON + GOLD 380 cm Spring-Tide Storm Surge Danger Line!
		if ly == 45 or ly == 46 or ly == 47:
			grp = &"gauge_red"
		elif ly == 23 or ly == 33 or ly == 44 or ly == 48 or (ly % 5 == 0):
			grp = &"brass"
		st.fill_box_g(Vector3i(gx - 3, ly, gz - 3), Vector3i(gx + 3, ly, gz + 3), grp)
		# Engraved front scale graduation nibs on South face
		if ly % 3 == 0:
			st.put_g(gx - 1, ly, gz + 4, &"iron", 0)
			st.put_g(gx + 1, ly, gz + 4, &"iron", 0)
	# Oak & Brass Belfry Canopy atop the Flood-Gauge Pillar (ly = 57..74) holding a gleaming Brass Flood-Warning Bell!
	st.fill_box_g(Vector3i(gx - 5, 57, gz - 5), Vector3i(gx + 5, 58, gz + 5), &"coping_stone")
	for bx: int in [gx - 4, gx + 4]:
		for bz: int in [gz - 4, gz + 4]:
			st.fill_box_g(Vector3i(bx, 59, bz), Vector3i(bx, 68, bz), &"dark_oak")
	st.fill_box_g(Vector3i(gx - 4, 68, gz - 4), Vector3i(gx + 4, 69, gz + 4), &"dark_oak")
	# Gleaming Brass Flood-Warning Bell suspended solidly from belfry yoke (y = 68 down to y = 61)!
	st.fill_box_g(Vector3i(gx - 1, 66, gz - 1), Vector3i(gx + 1, 68, gz + 1), &"iron")
	st.fill_box_g(Vector3i(gx - 2, 63, gz - 2), Vector3i(gx + 2, 65, gz + 2), &"brass", 1)
	st.fill_box_g(Vector3i(gx - 3, 61, gz - 3), Vector3i(gx + 3, 62, gz + 3), &"gold", 0)
	# Pointed slate belfry spirelet + gold finial (ly = 70..76)
	for sr in range(0, 6):
		var rad := 5 - sr
		st.fill_box_g(Vector3i(gx - rad, 70 + sr, gz - rad), Vector3i(gx + rad, 70 + sr, gz + rad), &"slate")
	st.put_g(gx, 76, gz, &"gold", 1)
	st.put_g(gx, 77, gz, &"gold", 1)

	# 5) CEREMONIAL IRON-SHOD *SPADERECHT* SPADE PLANTED UPRIGHT IN A GREEN TURF DYKE-MOUND (Front-Center lx = 26..66, lz = 68..102)!
	var mx := 46
	var mz := 85
	# Sculpted rounded emerald turf dyke-mound with clay-core skirt & wicker fascine revetment collar!
	for lz in range(mz - 16, mz + 17):
		for lx in range(mx - 19, mx + 20):
			var dx := float(lx - mx) / 19.0
			var dz := float(lz - mz) / 16.0
			var d := sqrt(dx * dx + dz * dz)
			if d <= 1.0:
				var mh := 7 + int(round((1.0 - d * d) * 11.0))
				st.fill_box_g(Vector3i(lx, 7, lz), Vector3i(lx, mh - 2, lz), &"clay_core")
				st.fill_box_g(Vector3i(lx, mh - 1, lz), Vector3i(lx, mh, lz), &"dyke_turf" if d < 0.85 else &"fascine_wicker")
	# Monumental Ceremonial Iron-Shod *Spaderecht* Spade driven vertically into the mound crown (mx, mz, ly = 16..48)!
	# Forged Steel & Iron Shod Blade driven deep into turf (ly = 16..28, width 9 vox)
	st.fill_box_g(Vector3i(mx - 4, 16, mz - 1), Vector3i(mx + 4, 24, mz + 1), &"steel")
	st.fill_box_g(Vector3i(mx - 5, 25, mz - 1), Vector3i(mx + 5, 27, mz + 1), &"iron")
	st.fill_box_g(Vector3i(mx - 3, 21, mz - 1), Vector3i(mx + 3, 26, mz + 1), &"oak")  # Oak blade heart clad in iron shoe!
	# Heavy Turned Oak Spade Shaft & Brass Ferrule rising tall (ly = 27..45)
	st.fill_box_g(Vector3i(mx - 1, 27, mz - 1), Vector3i(mx + 1, 30, mz + 1), &"brass", 1)
	st.fill_box_g(Vector3i(mx - 1, 31, mz - 1), Vector3i(mx + 1, 44, mz + 1), &"oak")
	# Classic Broad Ceremonial Oak T-Grip Handle + Gold End-Caps (ly = 45..47, lx = mx-6..mx+6)
	st.fill_box_g(Vector3i(mx - 6, 45, mz - 1), Vector3i(mx + 6, 47, mz + 1), &"dark_oak")
	st.fill_box_g(Vector3i(mx - 7, 45, mz - 1), Vector3i(mx - 7, 47, mz + 1), &"gold", 0)
	st.fill_box_g(Vector3i(mx + 7, 45, mz - 1), Vector3i(mx + 7, 47, mz + 1), &"gold", 0)
	# Matte crimson heraldic forfeiture ribbon tied around spade shaft (§3.4!)
	st.fill_box_g(Vector3i(mx - 2, 37, mz - 2), Vector3i(mx + 2, 39, mz + 2), &"her_gules")
	st.fill_box_g(Vector3i(mx + 2, 33, mz), Vector3i(mx + 4, 38, mz), &"her_gules")
	st.put_g(mx + 4, 32, mz, &"her_fringe", 0)

	# Staff-mounted Water-Board Banner standing beside the Dyke-Mound + Warm Flood-Watch Lanterns!
	st.fill_box_g(Vector3i(16, 7, 74), Vector3i(17, 40, 75), &"oak", 0)
	st.put_g(16, 41, 74, &"gold", 1)
	_stamp_heraldry_flag_on_staff(st, 18, 39, 74, Vector3i(1, 0, 0), arms, 16, 11)
	_build_polder_lantern_post(st, 74, 7, 68)
	_build_polder_lantern_post(st, 18, 7, 56)

	st.door_world_pos = st.wp(42, 9, 56)
	st.walk_start_world = st.wp(42, 7, 106)
	st.walk_target_world = st.wp(42, 9, 44)
	st.anchors["spade_mound"] = st.wp(mx, 32, mz)
	st.anchors["flood_gauge"] = st.wp(gx, 46, gz)
	st.anchors["ledger_table"] = st.wp(42, 19, 34)


# ===================================================================== Shared Lowland Props (100% 6-Connected!)

static func _build_polder_sheep(st: _PolderBuildState, origin: Vector3i) -> void:
	var x := origin.x
	var y := origin.y
	var z := origin.z
	# 4 sturdy grounded legs
	st.fill_box_g(Vector3i(x, y, z), Vector3i(x, y + 2, z), &"tarred_oak")
	st.fill_box_g(Vector3i(x + 4, y, z), Vector3i(x + 4, y + 2, z), &"tarred_oak")
	st.fill_box_g(Vector3i(x, y, z + 2), Vector3i(x, y + 2, z + 2), &"tarred_oak")
	st.fill_box_g(Vector3i(x + 4, y, z + 2), Vector3i(x + 4, y + 2, z + 2), &"tarred_oak")
	# Matte wool body (§3.4) & dark head
	st.fill_box_g(Vector3i(x - 1, y + 3, z - 1), Vector3i(x + 5, y + 6, z + 3), &"wool_sheep")
	st.fill_box_g(Vector3i(x + 5, y + 4, z), Vector3i(x + 7, y + 6, z + 2), &"tarred_oak")


static func _build_pollard_willow(st: _PolderBuildState, x: int, y_base: int, z: int) -> void:
	# Gnarled lowland pollard willow trunk grounded solidly at y_base
	st.fill_box_g(Vector3i(x - 1, y_base, z - 1), Vector3i(x + 1, y_base + 11, z + 1), &"dark_oak")
	st.fill_box_g(Vector3i(x - 2, y_base + 10, z - 2), Vector3i(x + 2, y_base + 13, z + 2), &"oak")
	# Rounded silvery-green pollard foliage crown (all 6-connected to trunk top!)
	for dy in range(-2, 9):
		for dz in range(-7, 8):
			for dx in range(-7, 8):
				var d := sqrt(float(dx * dx + dz * dz) / 49.0 + float((dy - 2) * (dy - 2)) / 32.0)
				if d <= 1.0:
					st.put_g(x + dx, y_base + 13 + dy, z + dz, &"willow_leaf", (dx + dy + dz) % 3)


static func _build_tulip_harvest_cart(st: _PolderBuildState, x0: int, y_base: int, z0: int) -> void:
	# 2 grounded spoked wooden cart wheels (North & South sides)
	for wz: int in [z0, z0 + 10]:
		st.fill_box_g(Vector3i(x0 + 4, y_base, wz), Vector3i(x0 + 10, y_base + 1, wz), &"iron")
		for dy in range(0, 7):
			for dx in range(4, 11):
				var cx := x0 + 7
				var cy := y_base + 3
				var d := sqrt(float((dx - cx) * (dx - cx) + (y_base + dy - cy) * (y_base + dy - cy)))
				if d >= 2.2 and d <= 3.6:
					st.put_g(dx, y_base + dy, wz, &"dark_oak", 0)
		st.fill_box_g(Vector3i(x0 + 6, y_base + 2, wz), Vector3i(x0 + 8, y_base + 4, wz), &"oak")
	# Axle & oak cart bed + front shafts resting on ground prop
	st.fill_box_g(Vector3i(x0 + 7, y_base + 3, z0), Vector3i(x0 + 7, y_base + 3, z0 + 10), &"dark_oak")
	st.fill_box_g(Vector3i(x0 + 1, y_base + 4, z0 + 1), Vector3i(x0 + 14, y_base + 5, z0 + 9), &"oak")
	st.fill_box_g(Vector3i(x0 + 1, y_base + 6, z0 + 1), Vector3i(x0 + 14, y_base + 8, z0 + 1), &"oak")
	st.fill_box_g(Vector3i(x0 + 1, y_base + 6, z0 + 9), Vector3i(x0 + 14, y_base + 8, z0 + 9), &"oak")
	st.fill_box_g(Vector3i(x0 + 1, y_base + 6, z0 + 2), Vector3i(x0 + 1, y_base + 8, z0 + 8), &"oak")
	# Front draw-shafts & rest leg
	st.fill_box_g(Vector3i(x0 + 15, y_base + 4, z0 + 2), Vector3i(x0 + 20, y_base + 4, z0 + 2), &"oak")
	st.fill_box_g(Vector3i(x0 + 15, y_base + 4, z0 + 8), Vector3i(x0 + 20, y_base + 4, z0 + 8), &"oak")
	st.fill_box_g(Vector3i(x0 + 17, y_base, z0 + 2), Vector3i(x0 + 17, y_base + 3, z0 + 2), &"dark_oak")
	st.fill_box_g(Vector3i(x0 + 17, y_base, z0 + 8), Vector3i(x0 + 17, y_base + 3, z0 + 8), &"dark_oak")
	# Vibrant Crimson, Gold & Violet Tulip crates + Golden Wheat sheaves piled high in cart!
	st.fill_box_g(Vector3i(x0 + 2, y_base + 6, z0 + 2), Vector3i(x0 + 7, y_base + 10, z0 + 8), &"polder_wheat")
	st.fill_box_g(Vector3i(x0 + 8, y_base + 6, z0 + 2), Vector3i(x0 + 13, y_base + 8, z0 + 8), &"dark_oak")
	st.fill_box_g(Vector3i(x0 + 8, y_base + 9, z0 + 2), Vector3i(x0 + 13, y_base + 10, z0 + 4), &"tulip_crimson")
	st.fill_box_g(Vector3i(x0 + 8, y_base + 9, z0 + 5), Vector3i(x0 + 13, y_base + 10, z0 + 6), &"tulip_gold")
	st.fill_box_g(Vector3i(x0 + 8, y_base + 9, z0 + 7), Vector3i(x0 + 13, y_base + 10, z0 + 8), &"tulip_violet")


static func _build_polder_lantern_post(st: _PolderBuildState, x: int, y_base: int, z: int) -> void:
	st.fill_box_g(Vector3i(x, y_base, z), Vector3i(x, y_base + 12, z), &"iron")
	st.fill_box_g(Vector3i(x, y_base + 12, z), Vector3i(x + 3, y_base + 12, z), &"iron")
	st.fill_box_g(Vector3i(x + 2, y_base + 10, z - 1), Vector3i(x + 4, y_base + 11, z + 1), &"lantern_warm")
	st.put_g(x + 3, y_base + 12, z, &"brass", 1)
	st.add_light(Vector3(st.wp(x + 3, y_base + 11, z)), &"LAMP", 2.0, 12.0)


# ===================================================================== Live HeraldryGenerator Flags & Wall Banners (§3.4 Matte!)

static func _stamp_heraldry_flag_on_staff(
	st: _PolderBuildState,
	start_x: int,
	top_y: int,
	z: int,
	dir_x: Vector3i,
	arms: Dictionary,
	fw: int,
	fh: int
) -> void:
	var div := String(arms.get("division", "plain")).to_lower()
	var f1 := String(arms.get("field_primary", "azure")).to_lower()
	var f2 := String(arms.get("field_secondary", f1)).to_lower()
	var ch := String(arms.get("charge", "wave")).to_lower()
	var ct := String(arms.get("charge_tincture", "or")).to_lower()

	var g1: StringName = (HeraldryGenerator.TINCTURE_SPEC.get(f1, HeraldryGenerator.TINCTURE_SPEC["azure"]) as Dictionary)["palette_group"]
	var g2: StringName = (HeraldryGenerator.TINCTURE_SPEC.get(f2, HeraldryGenerator.TINCTURE_SPEC["or"]) as Dictionary)["palette_group"]
	var gc: StringName = (HeraldryGenerator.TINCTURE_SPEC.get(ct, HeraldryGenerator.TINCTURE_SPEC["or"]) as Dictionary)["palette_group"]
	var bmp: Array = HeraldryGenerator.CHARGE_BITMAPS.get(ch, HeraldryGenerator.CHARGE_BITMAPS["wave"])

	var step_x := 1 if dir_x.x >= 0 else -1
	for ci in fw:
		st.put_g(start_x + ci * step_x, top_y + 1, z, &"oak", 0)

	for ri in fh:
		var ly := top_y - ri
		var v_norm := float(ri) / float(maxi(1, fh - 1))
		for ci in fw:
			var u_norm := float(ci) / float(maxi(1, fw - 1))
			if u_norm > 0.80:
				var nf := (u_norm - 0.80) / 0.20
				if absf(v_norm - 0.5) * 2.0 < nf * 0.55:
					continue
			var grp: StringName = g1
			var shade := 0
			var is_border := (ri == 0 or ri == fh - 1 or ci == 0)
			if is_border:
				grp = &"her_fringe"
				shade = 1 if ri == 0 else 0
			else:
				var use_g2 := _division_hit(div, u_norm, v_norm)
				grp = g2 if use_g2 else g1
				shade = 2 if ((ci / 4) % 2 == 1) else 0
				if ci >= 3 and ci <= fw - 5 and ri >= 2 and ri <= fh - 3:
					var bx := clampi(int(round(float(ci - 3) * 23.0 / float(maxi(1, fw - 8)))), 0, 23)
					var by := clampi(int(round(float(ri - 2) * 23.0 / float(maxi(1, fh - 5)))), 0, 23)
					var ch_c := String(bmp[by]).substr(bx, 1)
					if ch_c != ".":
						grp = gc
						shade = 1 if ch_c == "+" else (2 if ch_c == "-" else 0)
			st.put_g(start_x + ci * step_x, ly, z, grp, shade)


static func _stamp_heraldry_wall_banner(
	st: _PolderBuildState,
	ax: int,
	top_y: int,
	az: int,
	normal_dir: Vector3i,
	arms: Dictionary,
	bw: int = 16,
	bh: int = 14
) -> void:
	var div := String(arms.get("division", "plain")).to_lower()
	var f1 := String(arms.get("field_primary", "azure")).to_lower()
	var f2 := String(arms.get("field_secondary", f1)).to_lower()
	var ch := String(arms.get("charge", "wave")).to_lower()
	var ct := String(arms.get("charge_tincture", "or")).to_lower()

	var g1: StringName = (HeraldryGenerator.TINCTURE_SPEC.get(f1, HeraldryGenerator.TINCTURE_SPEC["azure"]) as Dictionary)["palette_group"]
	var g2: StringName = (HeraldryGenerator.TINCTURE_SPEC.get(f2, HeraldryGenerator.TINCTURE_SPEC["or"]) as Dictionary)["palette_group"]
	var gc: StringName = (HeraldryGenerator.TINCTURE_SPEC.get(ct, HeraldryGenerator.TINCTURE_SPEC["or"]) as Dictionary)["palette_group"]
	var bmp: Array = HeraldryGenerator.CHARGE_BITMAPS.get(ch, HeraldryGenerator.CHARGE_BITMAPS["wave"])

	if normal_dir == Vector3i(0, 0, 1):
		st.fill_box_g(Vector3i(ax - 1, top_y, az), Vector3i(ax + bw, top_y + 1, az + 1), &"brass", 1)
		st.put_g(ax - 2, top_y, az + 1, &"gold", 1)
		st.put_g(ax + bw + 1, top_y, az + 1, &"gold", 1)

	for row_i in bh:
		var ly := top_y - 1 - row_i
		var v_norm := float(row_i) / float(maxi(1, bh - 1))
		for col_i in bw:
			var u_norm := float(col_i) / float(maxi(1, bw - 1))
			if v_norm > 0.78:
				var nf := (v_norm - 0.78) / 0.22
				if absf(u_norm - 0.5) * 2.0 < nf * 0.50:
					continue
			var is_border := (col_i == 0 or col_i == bw - 1 or row_i == 0 or row_i == bh - 1)
			var grp: StringName = g1
			var shade := 0
			if is_border:
				grp = &"her_fringe"
				shade = 1 if row_i == 0 else 0
			else:
				var use_g2 := _division_hit(div, u_norm, v_norm)
				grp = g2 if use_g2 else g1
				shade = 2 if (col_i % 5 == 0) else 0
				if col_i >= 2 and col_i <= bw - 3 and row_i >= 2 and row_i <= bh - 4:
					var bx := clampi(int(round(float(col_i - 2) * 23.0 / float(maxi(1, bw - 5)))), 0, 23)
					var by := clampi(int(round(float(row_i - 2) * 23.0 / float(maxi(1, bh - 6)))), 0, 23)
					var ch_c := String(bmp[by]).substr(bx, 1)
					if ch_c != ".":
						grp = gc
						shade = 1 if ch_c == "+" else (2 if ch_c == "-" else 0)
			st.put_g(ax + col_i, ly, az + 1, grp, shade)


static func _division_hit(div: String, u_norm: float, v_norm: float) -> bool:
	match div:
		"per_pale":
			return u_norm >= 0.5
		"per_fess":
			return v_norm >= 0.45
		"quarterly":
			return (u_norm >= 0.5) != (v_norm >= 0.45)
		"chevron":
			var cy := 0.34 + absf(u_norm - 0.5) * 0.65
			return absf(v_norm - cy) < 0.10
		"bend":
			return absf((u_norm - 0.5) - (v_norm - 0.44)) < 0.14
		"saltire":
			return absf((u_norm - 0.5) - (v_norm - 0.44)) < 0.11 or absf((u_norm - 0.5) + (v_norm - 0.44)) < 0.11
		"cross":
			return absf(u_norm - 0.5) < 0.12 or absf(v_norm - 0.44) < 0.11
	return false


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

	var new_anchors := {}
	for ak in res["anchors"]:
		var av: Variant = res["anchors"][ak]
		new_anchors[ak] = _rot_world_pt(av, s_origin, canon_lot, d_origin, facing) if (av is Vector3i) else av
	out["anchors"] = new_anchors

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
		"diorama_id": String(res["diorama_id"]),
		"biome": String(res["biome"]),
		"facing": [res["door_facing"].x, res["door_facing"].y, res["door_facing"].z],
		"door": [res["door_world_pos"].x, res["door_world_pos"].y, res["door_world_pos"].z],
		"arms_hash": String((res.get("arms", {}) as Dictionary).get("arms_hash", "")),
	}
	ctx.update(RealmRng.canonical_json(meta).to_utf8_buffer())
	return ctx.finish().hex_encode()


# ===================================================================== Internal Build State

class _PolderBuildState:
	var vol: VoxelVolume
	var pal: VoxelPalette
	var prof: Dictionary
	var plan: Dictionary
	var origin: Vector3i
	var lot: Vector3i
	var pal_audit: Dictionary

	var door_world_pos: Vector3i
	var door_facing := Vector3i(0, 0, 1)
	var walk_start_world: Vector3i
	var walk_target_world: Vector3i
	var anchors := {}
	var lights: Array = []

	func _init(v: VoxelVolume, p: VoxelPalette, pr: Dictionary, pl: Dictionary, o: Vector3i, ls: Vector3i, pa: Dictionary) -> void:
		vol = v
		pal = p
		prof = pr
		plan = pl
		origin = o
		lot = ls
		pal_audit = pa
		door_world_pos = o + Vector3i(ls.x / 2, 0, ls.z - 6)
		walk_start_world = o + Vector3i(10, 0, ls.z - 8)
		walk_target_world = o + Vector3i(ls.x - 10, 0, ls.z - 8)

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
		var g: StringName = group if pal.groups.has(group) else &"wet_stone"
		var p := wp(lx, ly, lz)
		var arr: Array = pal.groups[g]
		var id: int = arr[clampi(idx, 0, arr.size() - 1)] if idx >= 0 else pal.pick(g, p.x, p.y, p.z)
		put_w(p, id)

	func clear_box(a: Vector3i, b: Vector3i) -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					put_w(wp(x, y, z), 0)

	func fill_box_g(a: Vector3i, b: Vector3i, group: StringName, idx := -1) -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					put_g(x, y, z, group, idx)

	## Strictly 6-connected discrete line (one axis per step -> ZERO diagonal floaters!).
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

	func fill_ground_pad(surface_group := &"polder_grass", sub_group := &"polder_soil") -> void:
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"polder_grass"
		var sub_g: StringName = sub_group if pal.groups.has(sub_group) else &"polder_soil"
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if ly == -1:
						var p := wp(lx, ly, lz)
						put_w(p, pal.ppick(top_g, p.x, p.y, p.z, 5.0))
					else:
						put_g(lx, ly, lz, sub_g, 0)

	func add_light(world_pos: Vector3, kind := &"LAMP", energy := 2.0, rng := 12.0) -> void:
		lights.append({"pos": world_pos, "kind": kind, "energy": energy, "range": rng})

	func finalize() -> Dictionary:
		var res := {
			"ok": true,
			"diorama_id": plan["diorama_id"],
			"assembly_id": plan["diorama_id"],
			"biome": plan["biome"],
			"seed": int(plan["seed"]),
			"arms": (plan["arms"] as Dictionary).duplicate(true),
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
			"lights": lights,
		}
		res["hash"] = PolderVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
