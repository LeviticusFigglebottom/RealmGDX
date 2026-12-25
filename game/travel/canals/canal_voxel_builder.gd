class_name CanalVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Medieval Pound-Lock Canals, Stone Miter Sluice-Gates,
## Towpath Cargo Barges, Navigable Aqueducts & Inland Staple-Port Cranes natively inside
## `game/travel/canals/`.
##
## Exact 4 waterway-engineering voxel dioramas (1/16 m voxel scale, 4-way cardinal facing):
##   1. `stone_pound_lock_and_miter_gates`       — Stepped dressed-limestone pound-lock chamber
##      bridging a high upper turquoise canal reach and low tailwater reach, twin V-angled oak
##      Miter Sluice-Gates with long white-painted balance beams, foamy water spilling from paddle
##      sluices, iron rack-and-pinion windlasses, and a loaded 40-ton ashlar flat-barge rising inside!
##   2. `cobble_towpath_and_horse_barge_quay`    — Arched stone humpback canal bridge with cobbled
##      towpath running right beneath the arch, a harnessed chestnut draft tow-horse pulling a taut
##      hemp tow-line attached to a timber cargo barge laden with banded wine casks & wool packs,
##      wooden mooring bollards, and lock-keeper's milestone!
##   3. `canal_aqueduct_trough_crossing`         — Dramatic triple-arched stone Navigable Canal
##      Aqueduct carrying a bright turquoise stone barge trough & timber towpath rail HIGH ABOVE
##      a rocky rushing whitewater valley river flowing perpendicularly underneath, with a loaded
##      cargo barge gliding across the lofty stone span!
##   4. `inland_staple_port_crane_and_tollhouse` — Walled stone inland river-port featuring a giant
##      wooden squirrel-cage Treadwheel Wharf Crane hoisting a netted wool-pack & ashlar block off
##      a moored barge, iron toll-chain capstan post, River Bailiff's customs house flying 100% RoT
##      Inland Staple-Port heraldry (§3.4 matte), and stacked customs tally bales!
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with identical counts & 4/4 unique SHA-256 hashes
##   - Compact 8-bit `VoxelPalette` strictly < 255 entries (~172 entries)
##   - Strictly matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`,
##     roughness >= 0.85, metallic == 0.0 per STYLE_RULES §3.4)
##   - 100% deterministic via `VoxelVolume` & `RealmRng` (ZERO raw RNG, ZERO singletons).

const ALL_DIORAMAS: Array[StringName] = [
	&"stone_pound_lock_and_miter_gates",
	&"cobble_towpath_and_horse_barge_quay",
	&"canal_aqueduct_trough_crossing",
	&"inland_staple_port_crane_and_tollhouse",
]

const ALL_ASSEMBLIES: Array[StringName] = ALL_DIORAMAS

const LOT_SIZES := {
	&"stone_pound_lock_and_miter_gates":       Vector3i(132, 80, 112),
	&"cobble_towpath_and_horse_barge_quay":    Vector3i(124, 76, 108),
	&"canal_aqueduct_trough_crossing":         Vector3i(136, 86, 112),
	&"inland_staple_port_crane_and_tollhouse": Vector3i(128, 84, 112),
}

const DEFAULT_BIOME := {
	&"stone_pound_lock_and_miter_gates":       &"temperate_meadow",
	&"cobble_towpath_and_horse_barge_quay":    &"temperate_meadow",
	&"canal_aqueduct_trough_crossing":         &"lakeland",
	&"inland_staple_port_crane_and_tollhouse": &"temperate_meadow",
}

const GROUND_PAD_DEPTH := 10
const CLOTH_ROUGHNESS := 0.92  # Strictly >= 0.85 per STYLE_RULES §3.4
const CLOTH_METALLIC := 0.0    # Strictly == 0.0 per STYLE_RULES §3.4

## Every cloth, banner, flag, wool-pack, rope, canvas & parchment group audited for STYLE_RULES §3.4.
const CLOTH_GROUPS: Array[StringName] = [
	&"canvas",
	&"wool_bale",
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

## Curated medieval waterway & engineering palette (~176 entries < 255).
const _CANAL_PALETTE_GROUPS := [
	# Dressed limestone, wet dark masonry, coping voussoirs, cobbles, slate roof, cliff rock, brick & banks
	[&"ashlar",         ["#c4baa4", "#b4aa94", "#d2c8b4", "#a09682"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"wet_stone",      ["#5c6260", "#4b5250", "#6c7270", "#3d4442"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"coping_stone",   ["#dbd3c2", "#ccc4b2", "#e6dfd0", "#b8b09e"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"cobble",         ["#888276", "#767066", "#9a9386", "#666058"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"slate",          ["#3d4958", "#4d5b6e", "#2f3946", "#5c6c82"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"cliff_rock",     ["#686660", "#56544e", "#7a7870", "#46443e"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"brick",          ["#a04e38", "#8c422e", "#b45c44"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"cargo_ashlar",   ["#ebe4d2", "#dcd4c0", "#f5efe0"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"gravel_path",    ["#a8926e", "#96815e", "#baa47e"],            0.0, false, VoxelPalette.Surface.SOIL],
	[&"dirt_bank",      ["#6c5034", "#5c422a", "#7c5e3e"],            0.0, false, VoxelPalette.Surface.SOIL],
	[&"grass",          ["#4e7a2e", "#5e8c36", "#3e6622", "#6e9c40"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"moss",           ["#345c26", "#427030", "#284a1c"],            0.0, false, VoxelPalette.Surface.GRASS],
	[&"reed",           ["#6a8634", "#7e9a40", "#546e26"],            0.0, false, VoxelPalette.Surface.LEAF],

	# Bright turquoise canal water, deep valley river, sparkling glints & foamy sluice whitewater!
	[&"canal_water",    ["#189cac", "#24b4c2", "#38c8d4", "#108292"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"deep_river",     ["#105c7a", "#187090", "#0b4862", "#2084a4"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"water_glint",    ["#84eaf2", "#b8f6fa", "#58d4e0"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"sluice_foam",    ["#f2fcff", "#daf0f8", "#ffffff", "#c4e6f2"], 0.0, false, VoxelPalette.Surface.MATTE],

	# Heavy oak timber, tarred lock-gate & barge oak, warm deck planks, crisp white balance beams, casks, ore & horse!
	[&"oak",            ["#7e542e", "#6c4624", "#926438", "#5a391c"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"tarred_oak",     ["#34261c", "#443226", "#261c14", "#503c2e"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"plank",          ["#ae804c", "#986e3e", "#c2945c", "#845e34"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"white_beam",     ["#f4efe4", "#e4ddd0", "#ffffff", "#d4ccbe"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"wine_cask",      ["#843824", "#9c4830", "#682818"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"horse_coat",     ["#8e4822", "#a65a2e", "#723618", "#ba6c3a"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"horse_dark",     ["#261a14", "#3a281e", "#18100c"],            0.0, false, VoxelPalette.Surface.SKIN],
	[&"leather",        ["#4a2c1a", "#5e3a22", "#361e12"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"iron_ore",       ["#443c44", "#5c4844", "#7e4636", "#302a30"], 0.0, false, VoxelPalette.Surface.STONE],

	# Forged iron, windlass rack-and-pinion steel, brass & gold finials
	[&"iron",           ["#303640", "#424a56", "#22262e", "#566070"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"steel_gear",     ["#646e7c", "#7c8896", "#4e5662"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",          ["#c0922c", "#e0ae40", "#926c1c"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"gold",           ["#eac02a", "#ffe056", "#b89018"],            0.0, false, VoxelPalette.Surface.METAL],

	# Strictly Matte Non-Swaying Cloth, Wool Packs, Hemp Rope & Parchment (STYLE_RULES §3.4)
	[&"canvas",         ["#efe6d0", "#ded4ba", "#f8f2e2"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"wool_bale",      ["#f2ead8", "#e2d8c2", "#faf4e6", "#d2c6ae"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"hemp_rope",      ["#c4a66e", "#aa8e5a", "#927848", "#d6ba84"], 0.0, false, VoxelPalette.Surface.CLOTH],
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

	# Luminous light-bearing cores ONLY (wharf lanterns & warm customs house leaded windows)
	[&"lantern_warm",   ["#ffe890", "#ffbe48", "#fff6cc"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"window_glow",    ["#ffda7c", "#ffc454", "#ffecaa"],            0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_diorama_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_DIORAMAS:
		return sn
	match s:
		"lock", "pound_lock", "miter_gates", "sluice_lock":
			return &"stone_pound_lock_and_miter_gates"
		"towpath", "horse_barge", "humpback_bridge", "towpath_bridge":
			return &"cobble_towpath_and_horse_barge_quay"
		"aqueduct", "canal_aqueduct", "trough_crossing":
			return &"canal_aqueduct_trough_crossing"
		"staple_port", "crane", "treadwheel_crane", "tollhouse":
			return &"inland_staple_port_crane_and_tollhouse"
	return &"stone_pound_lock_and_miter_gates"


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
## strictly matte non-swaying cloth/flags/wool-bales/rope (STYLE_RULES §3.4) and all 7 Heraldry tinctures.
static func canal_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var pal := VoxelPalette.new(&"empty")
	pal._kit = StringName("canals_" + String(valid_b))
	for row: Array in _CANAL_PALETTE_GROUPS:
		pal.register_group(row[0] as StringName, row[1] as Array, float(row[2]), bool(row[3]), int(row[4]))

	if valid_b == &"lakeland":
		pal._tint_group(&"grass", ["#447430", "#54863a", "#366024", "#669844"])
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


## Pure deterministic planner for all 4 medieval pound-lock canal & staple-port dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var did := canonical_diorama_id(spec.get("diorama_id", spec.get("assembly_id", spec.get("kind", spec.get("id", &"stone_pound_lock_and_miter_gates")))))
	var def_biome: StringName = DEFAULT_BIOME.get(did, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 8401))), 8401)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))

	var arms: Dictionary = {}
	var raw_arms: Variant = spec.get("arms", ctx.get("arms", null))
	if raw_arms is Dictionary and not (raw_arms as Dictionary).is_empty():
		var val := HeraldryGenerator.validate_arms(raw_arms as Dictionary)
		if bool(val["rule_of_tincture_ok"]):
			arms = (raw_arms as Dictionary).duplicate(true)
	if arms.is_empty():
		var ent_id := (RealmRng.hash_string("canal_arms:%s:%d" % [String(did), p_seed]) & 0x7FFFFFFF) + 1
		var pref_charge := "wave"
		var pref_field := "azure"
		var pref_div := "per_fess"
		match did:
			&"stone_pound_lock_and_miter_gates":
				pref_charge = "wave"
				pref_field = "azure"
				pref_div = "per_fess"
			&"cobble_towpath_and_horse_barge_quay":
				pref_charge = "tower"
				pref_field = "gules"
				pref_div = "chevron"
			&"canal_aqueduct_trough_crossing":
				pref_charge = "crown"
				pref_field = "azure"
				pref_div = "cross"
			&"inland_staple_port_crane_and_tollhouse":
				pref_charge = "crown"
				pref_field = "gules"
				pref_div = "per_pale"
		arms = HeraldryGenerator.generate_arms(p_seed, ent_id, "imperial", {
			"entity_kind": "faction",
			"entity_name": "Staple-Port Conservancy %s" % String(did),
			"division": pref_div,
			"charge": pref_charge,
			"field_primary": pref_field,
		})

	var canon_lot: Vector3i = LOT_SIZES.get(did, Vector3i(132, 80, 112))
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


## Builds the planned canal diorama into `world` anchored at `origin` (lot NW corner).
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
	var prof := canal_profile(biome, &"", str(norm.get("data_dir", "")))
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
		var st := _CanalBuildState.new(world, pal, prof, norm, origin, canon_lot, pa)
		_dispatch_diorama(did, st)
		return st.finalize()

	var pad := 10
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 8, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _CanalBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pa)
	_dispatch_diorama(did, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_diorama(did: StringName, st: _CanalBuildState) -> void:
	match did:
		&"stone_pound_lock_and_miter_gates":
			_build_stone_pound_lock_and_miter_gates(st)
		&"cobble_towpath_and_horse_barge_quay":
			_build_cobble_towpath_and_horse_barge_quay(st)
		&"canal_aqueduct_trough_crossing":
			_build_canal_aqueduct_trough_crossing(st)
		&"inland_staple_port_crane_and_tollhouse":
			_build_inland_staple_port_crane_and_tollhouse(st)


# ===================================================================== 1. stone_pound_lock_and_miter_gates

static func _build_stone_pound_lock_and_miter_gates(st: _CanalBuildState) -> void:
	var arms: Dictionary = st.plan["arms"]
	st.fill_ground_pad(&"wet_stone", &"cliff_rock")

	# Canal geometry along X:
	#   Upper Reach:    lx = 0..37,  water surface ly = 24, canal bed ly = 16
	#   Upper Gates:    lx = 38..45 (V-angled oak miter sluice-gates pointing upstream!)
	#   Lock Chamber:   lx = 42..92, rising water surface ly = 15, chamber bed ly = 3
	#   Lower Gates:    lx = 92..99 (towering 24-voxel V-angled oak miter gates!)
	#   Lower Tailwater:lx = 98..131, water surface ly = 6, tailwater bed ly = 0
	#   Channel Z-span: lz = 32..80 (width 48 voxels!)

	# 1) Massive Stepped Dressed-Limestone Masonry Lock Walls & Terraced Banks
	# Upper reach & main lock chamber side walls (North lz=0..31, South lz=81..111) up to ly=28
	st.fill_box_g(Vector3i(0, 0, 0), Vector3i(98, 25, 31), &"ashlar")
	st.fill_box_g(Vector3i(0, 0, 81), Vector3i(98, 25, 111), &"ashlar")
	# Wet dark-stone lower water-line courses inside lock chamber walls
	st.fill_box_g(Vector3i(38, 0, 29), Vector3i(98, 17, 31), &"wet_stone")
	st.fill_box_g(Vector3i(38, 0, 81), Vector3i(98, 17, 83), &"wet_stone")
	# Upper reach elevated stone sill floor beneath high canal (lx=0..41, ly=0..17)
	st.fill_box_g(Vector3i(0, 0, 32), Vector3i(41, 17, 80), &"wet_stone")
	st.fill_box_g(Vector3i(39, 14, 32), Vector3i(41, 18, 80), &"coping_stone")  # Lock miter sill drop lip!
	# Lock chamber floor (lx=42..97, ly=0..3)
	st.fill_box_g(Vector3i(42, 0, 32), Vector3i(97, 3, 80), &"wet_stone")

	# Stepped masonry wing-walls dropping dramatically from ly=25 down to ly=10 at lower tailwater (lx=99..131)
	for step_i in range(5):
		var sx0 := 99 + step_i * 2
		var sy_top := 22 - step_i * 3
		st.fill_box_g(Vector3i(sx0, 0, 26), Vector3i(sx0 + 1, sy_top, 31), &"ashlar")
		st.fill_box_g(Vector3i(sx0, sy_top + 1, 26), Vector3i(sx0 + 1, sy_top + 1, 31), &"coping_stone")
		st.fill_box_g(Vector3i(sx0, 0, 81), Vector3i(sx0 + 1, sy_top, 86), &"ashlar")
		st.fill_box_g(Vector3i(sx0, sy_top + 1, 81), Vector3i(sx0 + 1, sy_top + 1, 86), &"coping_stone")
	# Lower tailwater retaining walls & cobbled banks (lx=99..131, ly=0..9)
	st.fill_box_g(Vector3i(99, 0, 0), Vector3i(131, 9, 31), &"ashlar")
	st.fill_box_g(Vector3i(99, 0, 81), Vector3i(131, 9, 111), &"ashlar")
	st.fill_box_g(Vector3i(99, 0, 29), Vector3i(131, 6, 31), &"wet_stone")
	st.fill_box_g(Vector3i(99, 0, 81), Vector3i(131, 6, 83), &"wet_stone")

	# Crisp coping stones & cobbled lock-keeper walkways + grassy outer verges
	st.fill_box_g(Vector3i(0, 26, 26), Vector3i(98, 27, 31), &"coping_stone")
	st.fill_box_g(Vector3i(0, 26, 81), Vector3i(98, 27, 86), &"coping_stone")
	st.fill_box_g(Vector3i(0, 26, 12), Vector3i(98, 26, 25), &"cobble")
	st.fill_box_g(Vector3i(0, 26, 87), Vector3i(98, 26, 98), &"cobble")
	st.fill_box_g(Vector3i(0, 26, 0), Vector3i(98, 26, 11), &"grass")
	st.fill_box_g(Vector3i(0, 26, 99), Vector3i(98, 26, 111), &"grass")

	st.fill_box_g(Vector3i(108, 10, 26), Vector3i(131, 10, 31), &"coping_stone")
	st.fill_box_g(Vector3i(108, 10, 81), Vector3i(131, 10, 86), &"coping_stone")
	st.fill_box_g(Vector3i(99, 10, 12), Vector3i(131, 10, 25), &"cobble")
	st.fill_box_g(Vector3i(99, 10, 87), Vector3i(131, 10, 98), &"cobble")
	st.fill_box_g(Vector3i(99, 10, 0), Vector3i(131, 10, 11), &"grass")
	st.fill_box_g(Vector3i(99, 10, 99), Vector3i(131, 10, 111), &"grass")

	# Recessed stone lockside steps connecting upper lock walkway down to lower tailwater apron (North & South!)
	for si in range(8):
		var sx := 99 + si * 2
		var sy := 24 - si * 2
		st.fill_box_g(Vector3i(sx, 10, 16), Vector3i(sx + 1, sy, 23), &"coping_stone")
		st.fill_box_g(Vector3i(sx, 10, 89), Vector3i(sx + 1, sy, 95), &"coping_stone")

	# 2) Three-Tier Turquoise Water Reaches (Upper ly=24, Rising Chamber ly=15, Lower Tailwater ly=6)
	_paint_canal_water_box(st, 0, 18, 32, 41, 24, 80, false)    # High Upper Reach!
	_paint_canal_water_box(st, 42, 4, 32, 95, 15, 80, true)    # Rising Chamber with foam swirls!
	_paint_canal_water_box(st, 96, 0, 32, 131, 6, 80, false)   # Low Tailwater Reach!

	# 3) Twin V-Angled Oak Miter Sluice-Gates (pointing upstream toward -X into water pressure!)
	#    with long iconic WHITE-PAINTED balance beams & wrought-iron heel collars!
	_build_miter_gate_pair(st, 42, 18, 29, 32, 80, true)       # Upper Miter Gates (sluice paddles OPEN!)
	_build_miter_gate_pair(st, 94, 5, 29, 32, 80, false)       # Towering Lower Miter Gates (closed, holding head!)

	# 4) Foamy White Water Cascades spilling through open Upper Sluice Paddles into the Rising Chamber!
	for z_jet: int in [44, 68]:
		for step_y in range(0, 9):
			var jx := 43 + step_y
			var jy := 23 - step_y
			st.fill_box_g(Vector3i(jx, jy, z_jet - 3), Vector3i(jx + 2, jy + 1, z_jet + 3), &"sluice_foam")
			st.put_g(jx + 1, jy + 1, z_jet, &"water_glint", 0)
		# Boiling white plunge pool foam rings in chamber at ly = 15..16
		for dx in range(-6, 9):
			for dz in range(-7, 8):
				if dx * dx + dz * dz <= 46:
					var g := &"sluice_foam" if (dx * dx + dz * dz >= 14 or (dx + dz) % 2 == 0) else &"water_glint"
					st.put_g(50 + dx, 15, z_jet + dz, g, (dx + dz) % 3)
					if dx * dx + dz * dz <= 20:
						st.put_g(50 + dx, 16, z_jet + dz, &"sluice_foam", 0)

	# 5) Iron Rack-and-Pinion Paddle Windlasses (crank gear posts on North & South upper/lower piers!)
	for wx: int in [41, 93]:
		for wz: int in [29, 83]:
			_build_rack_pinion_windlass(st, wx, 28, wz)

	# 6) Loaded 40-Ton Ashlar-Limestone Cargo Flat-Barge floating inside the rising lock chamber!
	_build_canal_flat_barge(st, 55, 14, 42, 34, 28, &"ashlar_limestone", arms)

	# 7) Lock-Keeper's Stone Watch-Hut & Tall Canal Warden Heraldry Flag on North Bank (lx=10..34, lz=3..22)
	st.fill_box_g(Vector3i(10, 27, 4), Vector3i(32, 41, 20), &"ashlar")
	st.fill_box_g(Vector3i(12, 28, 6), Vector3i(30, 39, 18), &"tarred_oak", 0) # Solid interior core
	# Re-face exterior ashlar + dark timber corner quoins, shutters & warm recessed leaded window + arched oak door
	st.fill_box_g(Vector3i(10, 27, 20), Vector3i(32, 41, 20), &"ashlar")
	st.fill_box_g(Vector3i(10, 27, 20), Vector3i(11, 41, 20), &"tarred_oak")
	st.fill_box_g(Vector3i(31, 27, 20), Vector3i(32, 41, 20), &"tarred_oak")
	st.fill_box_g(Vector3i(13, 28, 20), Vector3i(18, 37, 20), &"tarred_oak")
	st.fill_box_g(Vector3i(21, 32, 20), Vector3i(21, 37, 21), &"oak")
	st.fill_box_g(Vector3i(29, 32, 20), Vector3i(29, 37, 21), &"oak")
	st.fill_box_g(Vector3i(22, 32, 20), Vector3i(28, 37, 20), &"window_glow")
	st.fill_box_g(Vector3i(25, 32, 20), Vector3i(25, 37, 20), &"iron")
	st.fill_box_g(Vector3i(22, 31, 20), Vector3i(28, 31, 21), &"coping_stone")
	# Pitched slate roof
	for ry in range(0, 10):
		st.fill_box_g(Vector3i(9, 42 + ry, 3 + ry), Vector3i(33, 42 + ry, 21 - ry), &"slate")
	st.fill_box_g(Vector3i(9, 52, 11), Vector3i(33, 52, 13), &"coping_stone")
	st.add_light(Vector3(st.wp(25, 35, 24)), &"LAMP", 0.9, 8.0)

	# Flagstaff & 100% RoT Canal Warden Flag (STYLE_RULES §3.4 Matte!)
	st.fill_box_g(Vector3i(64, 27, 16), Vector3i(66, 30, 18), &"coping_stone")
	st.fill_box_g(Vector3i(65, 31, 17), Vector3i(65, 68, 17), &"oak", 0)
	st.put_g(65, 69, 17, &"gold", 1)
	_stamp_heraldry_flag_on_staff(st, 66, 67, 17, Vector3i(1, 0, 0), arms, 24, 16)

	# Lockside wooden mooring bollards & wrought-iron lantern posts
	for bx: int in [16, 56, 82, 116]:
		var by := 28 if bx < 98 else 11
		_build_mooring_bollard(st, bx, by, 28)
		_build_mooring_bollard(st, bx, by, 84)
	_build_quay_lantern_post(st, 88, 28, 27)
	_build_quay_lantern_post(st, 112, 11, 27)

	# Riverbank willow tufts & reeds along outer grassy verges
	for rx: int in [8, 20, 48, 76, 110, 124]:
		var ry := 27 if rx < 98 else 11
		st.fill_box_g(Vector3i(rx, ry, 3), Vector3i(rx + 2, ry + 3, 5), &"reed")
		st.fill_box_g(Vector3i(rx, ry, 104), Vector3i(rx + 2, ry + 3, 106), &"reed")

	st.door_world_pos = st.wp(66, 27, 94)
	st.walk_start_world = st.wp(12, 27, 92)
	st.walk_target_world = st.wp(120, 11, 92)
	st.anchors["upper_miter_gate"] = st.wp(42, 22, 56)
	st.anchors["lower_miter_gate"] = st.wp(94, 22, 56)
	st.anchors["rising_barge"] = st.wp(72, 18, 56)


static func _build_miter_gate_pair(
	st: _CanalBuildState,
	hinge_x: int,
	y_bot: int,
	y_top: int,
	z_north: int,
	z_south: int,
	sluices_open: bool
) -> void:
	var z_mid := (z_north + z_south) / 2
	var half_span := z_mid - z_north
	# Each oak gate leaf angles upstream (-X) by ~8 voxels toward the center miter post!
	for dz in range(0, half_span + 1):
		var dx := (dz * 8) / maxi(1, half_span)
		var gx := hinge_x - dx
		# North leaf (z_north + dz) and South leaf (z_south - dz)
		for z_leaf: int in [z_north + dz, z_south - dz]:
			for ly in range(y_bot, y_top + 1):
				# Horizontal iron straps every 6 voxels + heavy timber framing
				var is_strap := (ly == y_bot + 2 or ly == y_top - 2 or (ly - y_bot) % 7 == 0)
				var is_paddle_cutout := sluices_open and (dz >= 8 and dz <= 15) and (ly >= y_bot + 1 and ly <= y_bot + 4)
				if is_paddle_cutout:
					st.put_g(gx, ly, z_leaf, &"sluice_foam", 0)
					st.put_g(gx + 1, ly, z_leaf, &"sluice_foam", 1)
				else:
					var grp := &"iron" if is_strap else (&"oak" if dz % 4 == 0 else &"tarred_oak")
					st.put_g(gx, ly, z_leaf, grp, (ly + dz) % 3)
					st.put_g(gx + 1, ly, z_leaf, grp, (ly + dz + 1) % 3)

	# Heavy oak heel-posts anchored firmly into North & South masonry hollow quoins + iron collar bands
	st.fill_box_g(Vector3i(hinge_x - 1, y_bot, z_north - 2), Vector3i(hinge_x + 2, y_top + 2, z_north + 1), &"tarred_oak")
	st.fill_box_g(Vector3i(hinge_x - 1, y_bot, z_south - 1), Vector3i(hinge_x + 2, y_top + 2, z_south + 2), &"tarred_oak")
	st.fill_box_g(Vector3i(hinge_x - 2, y_top - 1, z_north - 2), Vector3i(hinge_x + 3, y_top, z_north + 1), &"iron")
	st.fill_box_g(Vector3i(hinge_x - 2, y_top - 1, z_south - 1), Vector3i(hinge_x + 3, y_top, z_south + 2), &"iron")

	# Iconic LONG WHITE-PAINTED OAK BALANCE BEAMS extending outward across BOTH cobbled lock banks!
	# North balance beam: starts at miter leaf top (hinge_x - 3, y_top + 1, z_north + 10) -> extends out over North walkway (hinge_x + 8, y_top + 2, z_north - 16)
	st.tube_g(
		Vector3(hinge_x - 3, y_top + 1, z_north + 10),
		Vector3(hinge_x + 8, y_top + 2, z_north - 16),
		1.45, 1.85, &"white_beam"
	)
	# Vertical oak knee-post connecting white balance beam cleanly down to North gate heel-post
	st.fill_box_g(Vector3i(hinge_x - 1, y_top, z_north - 1), Vector3i(hinge_x + 2, y_top + 2, z_north + 1), &"white_beam")

	# South balance beam: starts at miter leaf top -> extends out over South cobbled walkway!
	st.tube_g(
		Vector3(hinge_x - 3, y_top + 1, z_south - 10),
		Vector3(hinge_x + 8, y_top + 2, z_south + 16),
		1.45, 1.85, &"white_beam"
	)
	st.fill_box_g(Vector3i(hinge_x - 1, y_top, z_south - 1), Vector3i(hinge_x + 2, y_top + 2, z_south + 1), &"white_beam")

	# Timber footway planks atop closed miter gates
	for dz in range(0, half_span + 1):
		var dx := (dz * 8) / maxi(1, half_span)
		var gx := hinge_x - dx
		st.fill_box_g(Vector3i(gx - 1, y_top + 1, z_north + dz), Vector3i(gx + 1, y_top + 1, z_north + dz), &"plank")
		st.fill_box_g(Vector3i(gx - 1, y_top + 1, z_south - dz), Vector3i(gx + 1, y_top + 1, z_south - dz), &"plank")


static func _build_rack_pinion_windlass(st: _CanalBuildState, x: int, y_base: int, z: int) -> void:
	# Forged-iron rack-and-pinion paddle gear standard + vertical notched iron lifting rack + crank wheel
	st.fill_box_g(Vector3i(x - 1, y_base, z - 1), Vector3i(x + 1, y_base + 5, z + 1), &"iron")
	st.fill_box_g(Vector3i(x, y_base + 6, z), Vector3i(x, y_base + 11, z), &"steel_gear")  # Toothed lifting rack!
	st.fill_box_g(Vector3i(x - 2, y_base + 4, z), Vector3i(x + 2, y_base + 6, z), &"steel_gear") # Pinion box
	st.put_g(x + 3, y_base + 5, z, &"brass", 1)
	st.line6_g(Vector3i(x + 2, y_base + 5, z), Vector3i(x + 4, y_base + 7, z), &"oak", 0)  # Windlass crank handle


# ===================================================================== 2. cobble_towpath_and_horse_barge_quay

static func _build_cobble_towpath_and_horse_barge_quay(st: _CanalBuildState) -> void:
	var arms: Dictionary = st.plan["arms"]
	st.fill_ground_pad(&"wet_stone", &"cliff_rock")

	# Canal geometry along X (lx = 0..123):
	#   North Grassy Bank:    lz = 0..23  (ly = 0..11)
	#   Turquoise Canal:      lz = 24..68 (water ly = 0..6, width 44 voxels)
	#   Cobbled Towpath Quay: lz = 69..107 (ly = 0..10; cobbled path runs right beneath the humpback bridge!)

	# 1) Canal Retaining Walls, North Grassy Bank & Broad Cobbled Towpath
	st.fill_box_g(Vector3i(0, 0, 0), Vector3i(123, 9, 23), &"dirt_bank")
	st.fill_box_g(Vector3i(0, 10, 0), Vector3i(123, 11, 21), &"grass")
	st.fill_box_g(Vector3i(0, 0, 22), Vector3i(123, 10, 23), &"ashlar")
	st.fill_box_g(Vector3i(0, 0, 22), Vector3i(123, 6, 23), &"wet_stone")
	st.fill_box_g(Vector3i(0, 11, 22), Vector3i(123, 11, 23), &"coping_stone")

	# South Cobbled Towpath Bank
	st.fill_box_g(Vector3i(0, 0, 69), Vector3i(123, 9, 107), &"ashlar")
	st.fill_box_g(Vector3i(0, 0, 69), Vector3i(123, 6, 70), &"wet_stone")
	st.fill_box_g(Vector3i(0, 10, 69), Vector3i(123, 10, 71), &"coping_stone")
	st.fill_box_g(Vector3i(0, 10, 72), Vector3i(123, 10, 96), &"cobble")
	st.fill_box_g(Vector3i(0, 10, 97), Vector3i(123, 11, 107), &"grass")

	# Turquoise Canal Water
	_paint_canal_water_box(st, 0, 0, 24, 123, 6, 68, false)

	# 2) Iconic Arched Stone Humpback Canal Bridge (lx = 16..48) spanning OVER BOTH Canal AND Cobbled Towpath!
	#    Arch spans lz = 24..88 (clear width 64 voxels, centered at z_arch = 56, radius = 32, springing at ly = 11!)
	var z_arch := 56
	var arch_rx := 31.0
	var arch_ry := 24.0
	for lx in range(16, 48):
		for lz in range(4, 104):
			var dz := float(lz - z_arch)
			# Humpback bridge road profile: crests gracefully at ly = 39 over center arch, slopes gently to ly = 12 at approaches!
			var road_h := int(round(12.0 + 27.0 * exp(-(dz * dz) / (30.0 * 30.0))))
			var under_arch := false
			var arch_y := 10
			if absf(dz) < arch_rx:
				var dy := arch_ry * sqrt(maxf(0.0, 1.0 - (dz * dz) / (arch_rx * arch_rx)))
				arch_y = 11 + int(round(dy))
				under_arch = true

			var y_start := arch_y if under_arch else 11
			if y_start <= road_h:
				for ly in range(y_start, road_h + 1):
					var is_voussoir := under_arch and (ly <= arch_y + 2) and (lx <= 18 or lx >= 45)
					var grp := &"coping_stone" if is_voussoir else (&"cobble" if ly == road_h else &"ashlar")
					st.put_g(lx, ly, lz, grp, (lx + ly + lz) % 4)
			# Parapet walls on West & East edges of the humpback bridge (lx=16..18 and lx=45..47)
			if lx <= 18 or lx >= 45:
				for py in range(road_h + 1, road_h + 7):
					var pgrp := &"coping_stone" if py == road_h + 6 else &"ashlar"
					st.put_g(lx, py, lz, pgrp, (lx + py + lz) % 3)

	# Bridge approach solid stone abutments grounded to pad outside the arch (lz = 4..23 and lz = 89..104)
	st.fill_box_g(Vector3i(16, 0, 4), Vector3i(47, 11, 23), &"ashlar")
	st.fill_box_g(Vector3i(16, 0, 89), Vector3i(47, 11, 104), &"ashlar")

	# 3) Timber Cargo Flat-Barge gliding through canal laden with Banded Wine Casks & Wool Packs!
	_build_canal_flat_barge(st, 48, 5, 34, 42, 26, &"wine_and_wool", arms)

	# 4) Sculpted Harnessed Chestnut Draft Tow-Horse striding along the cobbled towpath (lx = 94..112, lz = 78..88)!
	_build_tow_horse(st, 98, 11, 82)

	# 5) Taut 6-Connected Hemp Tow-Line from the Horse's Swingle-Tree straight to the Barge Towing Mast!
	#    Barge towing mast at (82, 18, 47); horse collar/swingle-tree at (96, 17, 81)
	st.fill_box_g(Vector3i(81, 11, 46), Vector3i(82, 20, 48), &"oak")  # Barge towing mast-post!
	st.put_g(82, 21, 47, &"brass", 1)
	st.line6_g(Vector3i(82, 19, 47), Vector3i(96, 17, 81), &"hemp_rope", 0)
	st.line6_g(Vector3i(82, 18, 47), Vector3i(96, 16, 81), &"hemp_rope", 1)

	# 6) Wooden Mooring Bollards, Carved Limestone Lock-Keeper's Milestone & Brass Towpath Lantern!
	for bx: int in [56, 76, 116]:
		_build_mooring_bollard(st, bx, 11, 71)
	# Lock-Keeper's Carved Limestone Milestone ("XII M") at lx=66, lz=90
	st.fill_box_g(Vector3i(64, 11, 88), Vector3i(68, 12, 92), &"coping_stone")
	st.fill_box_g(Vector3i(65, 13, 89), Vector3i(67, 20, 91), &"cargo_ashlar")
	st.put_g(66, 21, 90, &"cargo_ashlar", 0)
	st.put_g(66, 17, 91, &"iron", 0)
	st.put_g(66, 15, 91, &"iron", 0)
	_build_quay_lantern_post(st, 84, 11, 92)

	# 7) North Bank Willow Sapling, Reeds & Canal Warden Pennant Post
	st.fill_box_g(Vector3i(96, 12, 10), Vector3i(98, 25, 12), &"oak")
	for dy in range(0, 12):
		var r := 8 - absi(dy - 5)
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if dx * dx + dz * dz <= r * r + 2:
					st.put_g(97 + dx, 24 + dy, 11 + dz, &"grass" if (dx + dy + dz) % 2 == 0 else &"reed")
	for rx: int in [6, 56, 72, 86, 110]:
		st.fill_box_g(Vector3i(rx, 12, 18), Vector3i(rx + 2, 15, 20), &"reed")
	# Small Canal Warden heraldic mile-banner post on North quay
	st.fill_box_g(Vector3i(64, 12, 14), Vector3i(64, 38, 14), &"oak", 0)
	st.put_g(64, 39, 14, &"gold", 1)
	_stamp_heraldry_flag_on_staff(st, 65, 37, 14, Vector3i(1, 0, 0), arms, 18, 12)

	st.door_world_pos = st.wp(74, 11, 84)
	st.walk_start_world = st.wp(8, 11, 82)
	st.walk_target_world = st.wp(118, 11, 82)
	st.anchors["humpback_bridge"] = st.wp(32, 38, 56)
	st.anchors["tow_horse"] = st.wp(102, 18, 82)
	st.anchors["horse_barge"] = st.wp(68, 12, 47)


static func _build_tow_horse(st: _CanalBuildState, x0: int, y_ground: int, zc: int) -> void:
	# Grounded sculpted medieval draft tow-horse facing +X (length ~16, height ~15, width ~6)
	# Four sturdy grounded legs with dark hooves
	var leg_coords := [
		Vector2i(x0 + 1, zc - 2), Vector2i(x0 + 1, zc + 2),   # Hind legs
		Vector2i(x0 + 10, zc - 2), Vector2i(x0 + 10, zc + 2), # Forelegs (front right striding +1!)
	]
	for li in leg_coords.size():
		var lp: Vector2i = leg_coords[li]
		var lx := lp.x + (1 if li == 3 else 0)
		st.fill_box_g(Vector3i(lx, y_ground, lp.y), Vector3i(lx + 1, y_ground + 1, lp.y), &"horse_dark")
		st.fill_box_g(Vector3i(lx, y_ground + 2, lp.y), Vector3i(lx + 1, y_ground + 6, lp.y), &"horse_coat")

	# Muscular draft barrel body & croup
	st.fill_box_g(Vector3i(x0, y_ground + 6, zc - 2), Vector3i(x0 + 11, y_ground + 11, zc + 2), &"horse_coat")
	st.fill_box_g(Vector3i(x0 + 1, y_ground + 12, zc - 1), Vector3i(x0 + 10, y_ground + 12, zc + 1), &"horse_coat")
	# Flowing dark tail
	st.line6_g(Vector3i(x0, y_ground + 10, zc), Vector3i(x0 - 3, y_ground + 4, zc), &"horse_dark")
	# Arched neck & dark mane
	st.fill_box_g(Vector3i(x0 + 9, y_ground + 10, zc - 1), Vector3i(x0 + 13, y_ground + 15, zc + 1), &"horse_coat")
	st.fill_box_g(Vector3i(x0 + 9, y_ground + 13, zc), Vector3i(x0 + 11, y_ground + 16, zc), &"horse_dark")
	# Sculpted horse head, muzzle & upright ears
	st.fill_box_g(Vector3i(x0 + 12, y_ground + 13, zc - 1), Vector3i(x0 + 17, y_ground + 16, zc + 1), &"horse_coat")
	st.fill_box_g(Vector3i(x0 + 16, y_ground + 13, zc - 1), Vector3i(x0 + 18, y_ground + 14, zc + 1), &"horse_dark")
	st.put_g(x0 + 12, y_ground + 17, zc - 1, &"horse_coat", 0)
	st.put_g(x0 + 12, y_ground + 17, zc + 1, &"horse_coat", 0)

	# Heavy Leather Draft Collar, Brass Hames, Harness Traces & Swingle-Tree!
	st.fill_box_g(Vector3i(x0 + 9, y_ground + 7, zc - 3), Vector3i(x0 + 11, y_ground + 13, zc + 3), &"leather")
	st.fill_box_g(Vector3i(x0 + 10, y_ground + 8, zc - 3), Vector3i(x0 + 10, y_ground + 12, zc + 3), &"brass")
	st.line6_g(Vector3i(x0 + 9, y_ground + 9, zc - 3), Vector3i(x0 - 2, y_ground + 6, zc - 2), &"leather")
	st.line6_g(Vector3i(x0 + 9, y_ground + 9, zc + 3), Vector3i(x0 - 2, y_ground + 6, zc + 2), &"leather")
	st.fill_box_g(Vector3i(x0 - 2, y_ground + 5, zc - 3), Vector3i(x0 - 2, y_ground + 6, zc + 3), &"oak")  # Swingle-tree!


# ===================================================================== 3. canal_aqueduct_trough_crossing

static func _build_canal_aqueduct_trough_crossing(st: _CanalBuildState) -> void:
	var arms: Dictionary = st.plan["arms"]
	st.fill_ground_pad(&"cliff_rock", &"wet_stone")

	# Dramatic Valley Gorge & Perpendicular Valley River:
	#   Valley River flows along Z (lz = 0..111) across lx = 24..112, water at ly = 4
	#   Rocky terraced valley hillsides rise on West (lx = 0..24) & East (lx = 112..135) up to ly = 44!
	#   Triple-Arched Stone Navigable Aqueduct spans across X = 0..135 at lz = 34..78, trough water at ly = 45!

	# 1) Rocky Valley Gorge Sides & Rushing Perpendicular Valley River Below (ly = 0..4)
	_paint_river_rapids_box(st, 18, 0, 0, 118, 4, 111)

	# Terraced West & East Valley Embankments supporting the lofty Aqueduct Approaches (up to ly = 42)
	for lx in range(0, 136):
		var dist_edge := mini(lx, 135 - lx)
		if dist_edge < 22:
			var slope_h := 44 - (dist_edge * 34) / 22
			for lz in range(0, 112):
				var wave := ((lx * 3 + lz * 5) % 5) - 2
				var th := clampi(slope_h + wave, 6, 44)
				for ly in range(0, th + 1):
					var grp := &"grass" if ly >= th - 1 else (&"moss" if ly >= th - 4 and (lx + lz) % 3 == 0 else &"cliff_rock")
					st.put_g(lx, ly, lz, grp, (lx + ly + lz) % 4)

	# Mossy River Boulders & Swirling Whitewater Foam in the gorge below
	var boulders := [
		Vector3i(32, 3, 18), Vector3i(66, 3, 22), Vector3i(102, 3, 26),
		Vector3i(36, 3, 90), Vector3i(72, 3, 88), Vector3i(100, 3, 94),
		Vector3i(62, 3, 102), Vector3i(42, 3, 10),
	]
	for bp: Vector3i in boulders:
		for dx in range(-4, 5):
			for dz in range(-4, 5):
				for dy in range(-2, 4):
					if dx * dx + dz * dz + dy * dy * 2 <= 18:
						var g := &"moss" if dy >= 2 else &"cliff_rock"
						st.put_g(bp.x + dx, bp.y + dy, bp.z + dz, g, (dx + dz) % 3)
		# Whitewater splash ring around boulder
		for dx in range(-5, 6):
			for dz in range(-5, 6):
				var d2 := dx * dx + dz * dz
				if d2 >= 16 and d2 <= 24:
					st.put_g(bp.x + dx, 4, bp.z + dz, &"sluice_foam", (dx + dz) % 3)

	# 2) Monumental Triple-Arched Stone Navigable Canal Aqueduct (lx = 0..135, lz = 34..78)!
	#    Four massive piers at pier centers: 14, 48, 88, 122 (width 12 each)
	#    Three soaring semicircular masonry arches spanning between piers:
	#      Arch 1: center x = 31 (half-span 13)
	#      Arch 2: center x = 68 (half-span 15) — grand center river span!
	#      Arch 3: center x = 105 (half-span 13)
	var arch_defs := [
		{"cx": 31, "rx": 13.0, "ry": 19.0},
		{"cx": 68, "rx": 15.0, "ry": 21.0},
		{"cx": 105, "rx": 13.0, "ry": 19.0},
	]
	var spring_y := 16
	var deck_bot_y := 40

	# Solid stone arcade spandrels, piers & crisp semicircular arch vaults!
	for lx in range(0, 136):
		var in_arch := false
		var arch_ceil := 0
		for ad: Dictionary in arch_defs:
			var dx := float(lx - int(ad["cx"]))
			var rx := float(ad["rx"])
			if absf(dx) < rx:
				var ry := float(ad["ry"])
				arch_ceil = spring_y + int(round(ry * sqrt(maxf(0.0, 1.0 - (dx * dx) / (rx * rx)))))
				in_arch = true
				break

		for lz in range(36, 76):
			var y_lo := arch_ceil if in_arch else 0
			for ly in range(y_lo, deck_bot_y + 1):
				var is_voussoir := in_arch and ly <= arch_ceil + 2 and (lz <= 38 or lz >= 73)
				var is_cornice := (ly == deck_bot_y - 1 or ly == deck_bot_y)
				var is_wet := ly <= 7
				var grp := &"coping_stone" if (is_voussoir or is_cornice) else (&"wet_stone" if is_wet else &"ashlar")
				st.put_g(lx, ly, lz, grp, (lx / 2 + ly + lz) % 4)

	# Triangular pointed masonry Cutwater Noses jutting upstream & downstream from the 2 river piers (x=48, x=88)!
	for px: int in [48, 88]:
		for prow_z in range(1, 9):
			var half_w := maxi(1, 6 - (prow_z * 6) / 9)
			var top_y := 22 - prow_z
			st.fill_box_g(Vector3i(px - half_w, 0, 36 - prow_z), Vector3i(px + half_w, top_y, 36 - prow_z), &"wet_stone" if top_y < 8 else &"ashlar")
			st.fill_box_g(Vector3i(px - half_w, top_y + 1, 36 - prow_z), Vector3i(px + half_w, top_y + 1, 36 - prow_z), &"coping_stone")
			st.fill_box_g(Vector3i(px - half_w, 0, 75 + prow_z), Vector3i(px + half_w, top_y, 75 + prow_z), &"wet_stone" if top_y < 8 else &"ashlar")
			st.fill_box_g(Vector3i(px - half_w, top_y + 1, 75 + prow_z), Vector3i(px + half_w, top_y + 1, 75 + prow_z), &"coping_stone")
		# Whitewater wakes streaming downstream from cutwaters!
		for wz in range(76, 98):
			if wz % 2 == 0:
				st.put_g(px - 2, 4, wz, &"sluice_foam", 0)
				st.put_g(px + 2, 4, wz, &"sluice_foam", 1)

	# 3) Elevated Watertight Stone Canal Trough (ly = 41..49) + Bright Turquoise Canal Water (ly = 42..46)!
	#    North Trough Parapet Wall: lz = 36..40 (ly = 41..50)
	st.fill_box_g(Vector3i(0, 41, 36), Vector3i(135, 49, 40), &"ashlar")
	st.fill_box_g(Vector3i(0, 50, 35), Vector3i(135, 50, 41), &"coping_stone")
	#    South Trough Lip + Cantilevered Cobbled Towpath Walkway (lz = 65..77, ly = 41..47)
	st.fill_box_g(Vector3i(0, 41, 65), Vector3i(135, 47, 67), &"coping_stone")
	st.fill_box_g(Vector3i(0, 41, 68), Vector3i(135, 46, 76), &"ashlar")
	st.fill_box_g(Vector3i(0, 47, 68), Vector3i(135, 47, 76), &"cobble")
	#    Open-Baluster Heavy Timber Safety Railing along outer South towpath edge (lz = 76, ly = 48..54)!
	#    (Open rails let the camera look cleanly into the glowing turquoise trough & gliding barge!)
	for rx in range(2, 134, 8):
		st.fill_box_g(Vector3i(rx, 48, 75), Vector3i(rx + 1, 54, 76), &"oak")
	st.fill_box_g(Vector3i(0, 53, 75), Vector3i(135, 54, 76), &"oak")
	st.fill_box_g(Vector3i(0, 50, 75), Vector3i(135, 50, 76), &"plank")

	# Gleaming Bright Turquoise Canal Water INSIDE the Elevated Aqueduct Trough (lz = 41..64, ly = 41..46)!
	_paint_canal_water_box(st, 0, 41, 41, 135, 46, 64, false)

	# 4) Loaded Flat-Bottomed Cargo Barge gliding dramatically across the lofty center arch (lx = 46..92, ly = 45..56)!
	_build_canal_flat_barge(st, 46, 45, 44, 44, 18, &"iron_ore_and_stone", arms)

	# 5) Aqueduct Approach Pier Lanterns & Lofty Canal Warden Heraldic Banner on West Pier!
	_build_quay_lantern_post(st, 14, 51, 38)
	_build_quay_lantern_post(st, 122, 51, 38)
	st.fill_box_g(Vector3i(14, 51, 38), Vector3i(14, 76, 38), &"oak", 0)
	st.put_g(14, 77, 38, &"gold", 1)
	_stamp_heraldry_flag_on_staff(st, 15, 75, 38, Vector3i(1, 0, 0), arms, 20, 14)

	# Riverbank pine/oak saplings on lower gorge slopes (trunks deeply rooted into cliff rock for 0 floaters!)
	for tp: Vector3i in [Vector3i(8, 30, 16), Vector3i(126, 32, 20), Vector3i(10, 28, 96), Vector3i(124, 30, 96)]:
		st.fill_box_g(Vector3i(tp.x, 12, tp.z), tp + Vector3i(1, 10, 1), &"oak")
		for dy in range(6, 16):
			var r := maxi(1, 6 - (dy - 6) / 2)
			for dx in range(-r, r + 1):
				for dz in range(-r, r + 1):
					if dx * dx + dz * dz <= r * r + 1:
						st.put_g(tp.x + dx, tp.y + dy, tp.z + dz, &"grass" if (dx + dy + dz) % 2 == 0 else &"moss")

	st.door_world_pos = st.wp(68, 48, 72)
	st.walk_start_world = st.wp(6, 48, 72)
	st.walk_target_world = st.wp(130, 48, 72)
	st.anchors["center_arch"] = st.wp(68, 36, 56)
	st.anchors["aqueduct_barge"] = st.wp(68, 50, 53)


# ===================================================================== 4. inland_staple_port_crane_and_tollhouse

static func _build_inland_staple_port_crane_and_tollhouse(st: _CanalBuildState) -> void:
	var arms: Dictionary = st.plan["arms"]
	st.fill_ground_pad(&"wet_stone", &"cliff_rock")

	# Inland Staple-Port Layout:
	#   Walled Stone Quay Apron:   lz = 0..64  (ly = 0..14)
	#   Turquoise Canal Basin:     lz = 65..111 (water ly = 0..6)
	#   Left Quay (lx = 18..56):   Giant Wooden Squirrel-Cage Treadwheel Wharf Crane hoisting wool-pack off moored barge!
	#   Right Quay (lx = 68..120): Two-Story River Bailiff's Stone Customs & Tollhouse + 100% RoT Heraldry + Iron Chain Capstan!

	# 1) Massive Ashlar Quay Wall, Cobbled Wharf Deck & Turquoise Canal Basin
	st.fill_box_g(Vector3i(0, 0, 0), Vector3i(127, 13, 64), &"ashlar")
	st.fill_box_g(Vector3i(0, 0, 62), Vector3i(127, 7, 64), &"wet_stone")
	st.fill_box_g(Vector3i(0, 14, 61), Vector3i(127, 14, 64), &"coping_stone")
	st.fill_box_g(Vector3i(0, 14, 10), Vector3i(127, 14, 60), &"cobble")
	st.fill_box_g(Vector3i(0, 14, 0), Vector3i(127, 14, 9), &"grass")
	# Low crenellated harbor curtain wall along rear North edge (lz = 2..5)
	st.fill_box_g(Vector3i(0, 15, 2), Vector3i(66, 26, 5), &"ashlar")
	for cx in range(2, 64, 8):
		st.fill_box_g(Vector3i(cx, 27, 2), Vector3i(cx + 4, 29, 5), &"coping_stone")

	# Vertical oak timber quay fenders along the waterfront
	for fx in range(8, 122, 16):
		st.fill_box_g(Vector3i(fx, 4, 65), Vector3i(fx + 1, 14, 65), &"tarred_oak")

	# Turquoise Canal Basin Water
	_paint_canal_water_box(st, 0, 0, 65, 127, 6, 111, false)

	# 2) Moored Staple-Port Cargo Flat-Barge alongside the Wharf (lx = 16..70, lz = 70..98)
	_build_canal_flat_barge(st, 16, 5, 70, 54, 26, &"staple_wool_and_ashlar", arms)

	# 3) Iconic Giant Wooden Squirrel-Cage Treadwheel Wharf Crane (centered at lx = 36, lz = 44)!
	#    Octagonal masonry crane plinth (ly = 15..20)
	st.fill_box_g(Vector3i(28, 15, 36), Vector3i(44, 20, 52), &"coping_stone")
	st.fill_box_g(Vector3i(26, 15, 38), Vector3i(46, 18, 50), &"ashlar")
	#    Massive central oak king-post mast + 4 heavy angled timber braces
	st.fill_box_g(Vector3i(35, 21, 43), Vector3i(37, 56, 45), &"tarred_oak")
	st.tube_g(Vector3(36, 28, 44), Vector3(29, 20, 37), 1.3, 1.3, &"oak")
	st.tube_g(Vector3(36, 28, 44), Vector3(43, 20, 37), 1.3, 1.3, &"oak")
	st.tube_g(Vector3(36, 28, 44), Vector3(29, 20, 51), 1.3, 1.3, &"oak")
	st.tube_g(Vector3(36, 28, 44), Vector3(43, 20, 51), 1.3, 1.3, &"oak")

	#    Timber Treadwheel Crane Housing (lx = 24..48, lz = 34..54, ly = 24..44) with OPEN FRONT CUTAWAY
	#    showing the Giant Spoked Wooden Squirrel-Cage Treadwheel clearly inside!
	st.fill_box_g(Vector3i(24, 24, 34), Vector3i(48, 25, 54), &"plank")      # Floor deck
	st.fill_box_g(Vector3i(24, 25, 34), Vector3i(48, 44, 35), &"oak")        # Back wall
	st.fill_box_g(Vector3i(24, 25, 34), Vector3i(25, 44, 54), &"oak")        # West timber gable wall
	st.fill_box_g(Vector3i(47, 25, 34), Vector3i(48, 44, 54), &"oak")        # East timber gable wall
	#    Front corner framing posts only (leaving z=54 wide open as a dramatic architectural cutaway!)
	st.fill_box_g(Vector3i(24, 25, 53), Vector3i(26, 44, 54), &"tarred_oak")
	st.fill_box_g(Vector3i(46, 25, 53), Vector3i(48, 44, 54), &"tarred_oak")
	st.fill_box_g(Vector3i(24, 43, 53), Vector3i(48, 44, 54), &"tarred_oak")

	#    Giant Spoked Squirrel-Cage Treadwheel Drum inside housing (centered at x=36, y=34, z=41..50, radius=8)!
	var prev_wx := 36 + 8
	var prev_wy := 34
	for deg_i in range(0, 73):
		var ang := float(deg_i) * TAU / 72.0
		var wx := 36 + roundi(cos(ang) * 8.0)
		var wy := 34 + roundi(sin(ang) * 8.0)
		for wz in range(41, 51):
			var rim_g := &"plank" if (wz == 41 or wz == 50) else &"oak"
			st.line6_g(Vector3i(prev_wx, prev_wy, wz), Vector3i(wx, wy, wz), rim_g, (deg_i + wz) % 3)
		prev_wx = wx
		prev_wy = wy
	#    8 radial wooden spokes + central horizontal winding axle drum!
	st.fill_box_g(Vector3i(35, 33, 36), Vector3i(37, 35, 52), &"tarred_oak")
	for sp_i in range(8):
		var ang := float(sp_i) * TAU / 8.0
		var sx := 36 + roundi(cos(ang) * 8.0)
		var sy := 34 + roundi(sin(ang) * 8.0)
		st.line6_g(Vector3i(36, 34, 49), Vector3i(sx, sy, 49), &"plank", 0)
		st.line6_g(Vector3i(36, 34, 42), Vector3i(sx, sy, 42), &"plank", 1)

	#    Steep Conical/Pyramidal Slate-Shingled Crane Roof (ly = 45..56) + Grounded Spire Cap & Gold Finial!
	for ry in range(0, 12):
		var inset := ry
		st.fill_box_g(Vector3i(23 + inset, 45 + ry, 33 + inset), Vector3i(49 - inset, 45 + ry, 55 - inset), &"slate")
	st.fill_box_g(Vector3i(35, 57, 43), Vector3i(37, 57, 45), &"coping_stone")
	st.put_g(36, 58, 44, &"gold", 1)

	#    Sweeping Timber Crane Jib Boom swinging out LEFT-FORWARD over the Moored Barge (x = 36 -> 24, z = 44 -> 84, y = 42 -> 60)!
	#    (Dramatic unobstructed silhouette showing the hoisted netted wool-pack & ashlar block hanging mid-air above the barge!)
	st.tube_g(Vector3(36, 40, 48), Vector3(24, 60, 84), 1.45, 1.15, &"oak")
	st.tube_g(Vector3(36, 54, 46), Vector3(24, 60, 84), 0.95, 0.95, &"tarred_oak")  # Upper tie-rod spar
	#    Iron pulley block at jib tip (24, 59, 84)
	st.fill_box_g(Vector3i(23, 58, 83), Vector3i(25, 60, 85), &"iron")

	#    Taut Vertical Hemp Hoist Rope dropping straight from jib tip -> Iron Hook -> Hoisted Netted Wool-Pack & Ashlar Block!
	#    (100% 6-connected straight down from jib pulley to hoisted load -> ZERO floating voxels!)
	st.line6_g(Vector3i(24, 58, 84), Vector3i(24, 37, 84), &"hemp_rope", 0)
	st.fill_box_g(Vector3i(23, 36, 83), Vector3i(25, 38, 85), &"iron")  # Iron crane hook!
	#    Hemp rope sling straps wrapping down around the hoisted wool-pack & ashlar block!
	st.line6_g(Vector3i(24, 36, 84), Vector3i(20, 33, 81), &"hemp_rope", 1)
	st.line6_g(Vector3i(24, 36, 84), Vector3i(28, 33, 87), &"hemp_rope", 1)
	st.line6_g(Vector3i(24, 36, 84), Vector3i(20, 33, 87), &"hemp_rope", 1)
	st.line6_g(Vector3i(24, 36, 84), Vector3i(28, 33, 81), &"hemp_rope", 1)
	#    Suspended Netted Wool Pack (top) + Dressed Ashlar Block (sling cradle) hovering dramatically at ly = 26..33!
	st.fill_box_g(Vector3i(20, 29, 81), Vector3i(28, 33, 87), &"wool_bale")
	st.fill_box_g(Vector3i(20, 26, 81), Vector3i(28, 28, 87), &"cargo_ashlar")
	#    Criss-cross hemp cargo net bands around hoisted load
	for ny in range(26, 34, 3):
		st.fill_box_g(Vector3i(20, ny, 81), Vector3i(28, ny, 81), &"hemp_rope")
		st.fill_box_g(Vector3i(20, ny, 87), Vector3i(28, ny, 87), &"hemp_rope")
	st.fill_box_g(Vector3i(24, 26, 81), Vector3i(24, 33, 87), &"hemp_rope")

	# 4) River Bailiff's Two-Story Stone Customs & Tollhouse (lx = 70..118, lz = 12..50, ly = 15..56)!
	st.fill_box_g(Vector3i(70, 15, 12), Vector3i(118, 42, 48), &"ashlar")
	# Timber-framed jetty overhang & half-timber beams on upper story (ly = 29..42)
	st.fill_box_g(Vector3i(69, 29, 11), Vector3i(119, 30, 49), &"tarred_oak")
	for bx in range(70, 119, 8):
		st.fill_box_g(Vector3i(bx, 31, 48), Vector3i(bx + 1, 42, 49), &"tarred_oak")
	st.fill_box_g(Vector3i(70, 41, 48), Vector3i(118, 42, 49), &"tarred_oak")
	# Arched oak customs doorway (lx = 88..98, ly = 15..27, lz = 48)
	st.fill_box_g(Vector3i(87, 15, 48), Vector3i(99, 27, 49), &"coping_stone")
	st.fill_box_g(Vector3i(89, 15, 48), Vector3i(97, 25, 49), &"tarred_oak")
	st.fill_box_g(Vector3i(89, 20, 49), Vector3i(97, 20, 49), &"iron")  # Iron door hinge band
	# Glowing warm leaded mullion windows on both floors!
	for wx: int in [75, 105]:
		st.fill_box_g(Vector3i(wx, 19, 48), Vector3i(wx + 7, 25, 49), &"window_glow")
		st.fill_box_g(Vector3i(wx + 3, 19, 49), Vector3i(wx + 4, 25, 49), &"iron")
		st.fill_box_g(Vector3i(wx, 33, 48), Vector3i(wx + 7, 39, 49), &"window_glow")
		st.fill_box_g(Vector3i(wx + 3, 33, 49), Vector3i(wx + 4, 39, 49), &"iron")
	st.add_light(Vector3(st.wp(93, 24, 55)), &"LAMP", 1.15, 11.0)

	# Steep Pitched Slate Roof + Stone Chimney + Central Gable Dormer
	for ry in range(0, 16):
		st.fill_box_g(Vector3i(68, 43 + ry, 10 + ry), Vector3i(120, 43 + ry, 50 - ry), &"slate")
	st.fill_box_g(Vector3i(68, 59, 29), Vector3i(120, 60, 31), &"coping_stone")
	# Stone chimney stack
	st.fill_box_g(Vector3i(108, 48, 22), Vector3i(114, 65, 28), &"brick")
	st.fill_box_g(Vector3i(107, 66, 21), Vector3i(115, 67, 29), &"coping_stone")

	# 100% RoT Inland Staple-Port Heraldic Wall Banner (STYLE_RULES §3.4 Matte!) + Tall Rooftop Flag!
	_stamp_heraldry_wall_banner(st, 85, 41, 49, Vector3i(0, 0, 1), arms, 16, 14)
	st.fill_box_g(Vector3i(74, 48, 30), Vector3i(74, 78, 30), &"oak", 0)
	st.put_g(74, 79, 30, &"gold", 1)
	_stamp_heraldry_flag_on_staff(st, 75, 77, 30, Vector3i(1, 0, 0), arms, 24, 16)

	# 5) Forged-Iron River Toll-Chain Capstan Post on Quay Corner (lx = 104..116, lz = 54..62)!
	st.fill_box_g(Vector3i(107, 15, 56), Vector3i(113, 17, 62), &"coping_stone")
	st.fill_box_g(Vector3i(108, 18, 57), Vector3i(112, 26, 61), &"tarred_oak")
	st.fill_box_g(Vector3i(108, 20, 57), Vector3i(112, 21, 61), &"iron")
	st.fill_box_g(Vector3i(108, 24, 57), Vector3i(112, 25, 61), &"iron")
	# Capstan turning bars
	st.fill_box_g(Vector3i(104, 24, 59), Vector3i(116, 25, 59), &"oak")
	st.fill_box_g(Vector3i(110, 24, 53), Vector3i(110, 25, 65), &"oak")
	# Draped heavy forged-iron toll-chain links leading from capstan drum down to the quay edge mooring ring!
	st.line6_g(Vector3i(110, 21, 61), Vector3i(116, 15, 64), &"iron", 0)
	st.line6_g(Vector3i(116, 15, 64), Vector3i(122, 10, 65), &"iron", 1)
	st.line6_g(Vector3i(122, 10, 65), Vector3i(126, 6, 65), &"iron", 0)

	# 6) Stacked Customs Tally Wool Bales, Oak Wine Casks, Mooring Bollards & Quay Lanterns!
	_build_wool_bale_stack(st, 58, 15, 48)
	_build_wool_bale_stack(st, 70, 15, 52)
	_build_wool_bale_stack(st, 8, 15, 46)
	for cx: int in [14, 20]:
		st.fill_box_g(Vector3i(cx, 15, 54), Vector3i(cx + 3, 19, 57), &"wine_cask")
		st.fill_box_g(Vector3i(cx, 16, 54), Vector3i(cx + 3, 16, 57), &"iron")
		st.fill_box_g(Vector3i(cx, 18, 54), Vector3i(cx + 3, 18, 57), &"iron")
	for bx: int in [12, 54, 84, 98]:
		_build_mooring_bollard(st, bx, 15, 62)
	_build_quay_lantern_post(st, 64, 15, 60)
	_build_quay_lantern_post(st, 100, 15, 58)

	st.door_world_pos = st.wp(93, 15, 52)
	st.walk_start_world = st.wp(12, 15, 58)
	st.walk_target_world = st.wp(112, 15, 58)
	st.anchors["treadwheel_crane"] = st.wp(36, 36, 44)
	st.anchors["customs_tollhouse"] = st.wp(94, 34, 32)
	st.anchors["chain_capstan"] = st.wp(110, 22, 59)


# ===================================================================== Shared Waterway Craft Primitives

static func _paint_canal_water_box(
	st: _CanalBuildState,
	x0: int, y0: int, z0: int,
	x1: int, y1: int, z1: int,
	turbulent: bool
) -> void:
	for ly in range(y0, y1 + 1):
		var is_top := (ly == y1)
		for lz in range(z0, z1 + 1):
			for lx in range(x0, x1 + 1):
				if not is_top:
					st.put_g(lx, ly, lz, &"deep_river", (lx + ly + lz) % 4)
				else:
					var pat := (lx * 5 + lz * 7) % 23
					if turbulent and (pat == 0 or pat == 11 or pat == 17):
						st.put_g(lx, ly, lz, &"sluice_foam", (lx + lz) % 3)
					elif pat == 1 or pat == 12:
						st.put_g(lx, ly, lz, &"water_glint", (lx + lz) % 3)
					else:
						st.put_g(lx, ly, lz, &"canal_water", (lx / 3 + lz / 2) % 4)


static func _paint_river_rapids_box(
	st: _CanalBuildState,
	x0: int, y0: int, z0: int,
	x1: int, y1: int, z1: int
) -> void:
	for ly in range(y0, y1 + 1):
		var is_top := (ly == y1)
		for lz in range(z0, z1 + 1):
			for lx in range(x0, x1 + 1):
				if not is_top:
					st.put_g(lx, ly, lz, &"deep_river", (lx + lz) % 4)
				else:
					var rapid := (lx * 7 + lz * 3) % 19
					if rapid == 0 or rapid == 9:
						st.put_g(lx, ly, lz, &"sluice_foam", (lx + lz) % 3)
					elif rapid == 4 or rapid == 14:
						st.put_g(lx, ly, lz, &"water_glint", (lx + lz) % 3)
					else:
						st.put_g(lx, ly, lz, &"deep_river", (lx / 2 + lz / 3) % 4)


## Builds a sturdy medieval flat-bottomed timber cargo barge floating in water (`y_water`) with cargo load!
static func _build_canal_flat_barge(
	st: _CanalBuildState,
	x0: int,
	y_water: int,
	z0: int,
	length_x: int,
	width_z: int,
	cargo_mode: StringName,
	arms: Dictionary
) -> void:
	var x1 := x0 + length_x - 1
	var z1 := z0 + width_z - 1
	var zc := (z0 + z1) / 2

	# Tapered flat-bottomed tarred-oak hull sitting solidly into the water layer (grounded through water!)
	for lx in range(x0, x1 + 1):
		var bow_dist := mini(lx - x0, x1 - lx)
		var inset_z := maxi(0, 4 - bow_dist)
		var lz_a := z0 + inset_z
		var lz_b := z1 - inset_z
		if lz_a > lz_b:
			continue
		# Hull bottom & bilge (y_water .. y_water + 2)
		st.fill_box_g(Vector3i(lx, y_water, lz_a), Vector3i(lx, y_water + 2, lz_b), &"tarred_oak")
		# Deck floor (y_water + 3)
		st.fill_box_g(Vector3i(lx, y_water + 3, lz_a + 1), Vector3i(lx, y_water + 3, lz_b - 1), &"plank")
		# Gunwale side bulwarks (y_water + 3 .. y_water + 6) with oak rail
		st.fill_box_g(Vector3i(lx, y_water + 3, lz_a), Vector3i(lx, y_water + 5, lz_a + 1), &"tarred_oak")
		st.fill_box_g(Vector3i(lx, y_water + 3, lz_b - 1), Vector3i(lx, y_water + 5, lz_b), &"tarred_oak")
		st.put_g(lx, y_water + 6, lz_a, &"oak", lx % 4)
		st.put_g(lx, y_water + 6, lz_b, &"oak", lx % 4)
		if bow_dist < 4:
			st.fill_box_g(Vector3i(lx, y_water + 4, lz_a), Vector3i(lx, y_water + 6, lz_b), &"oak")

	# Stern rudder post & long wooden helmsman's tiller bar at x0
	st.fill_box_g(Vector3i(x0 - 2, y_water, zc), Vector3i(x0, y_water + 7, zc), &"tarred_oak")
	st.line6_g(Vector3i(x0, y_water + 7, zc), Vector3i(x0 + 6, y_water + 8, zc), &"oak")

	# Cargo load tailored to the diorama!
	var deck_y := y_water + 4
	if cargo_mode == &"ashlar_limestone":
		# Dressed cathedral ashlar limestone blocks stacked in 2 stepped courses + hemp lashings!
		for bx in range(x0 + 6, x1 - 7, 7):
			for bz in [z0 + 4, zc + 1]:
				st.fill_box_g(Vector3i(bx, deck_y, bz), Vector3i(bx + 5, deck_y + 4, bz + 7), &"cargo_ashlar")
				st.fill_box_g(Vector3i(bx + 2, deck_y + 5, bz), Vector3i(bx + 3, deck_y + 5, bz + 7), &"hemp_rope")
		st.fill_box_g(Vector3i(x0 + 10, deck_y + 5, z0 + 7), Vector3i(x1 - 10, deck_y + 8, z1 - 7), &"cargo_ashlar")
		# Small Canal Warden stern pennant
		st.fill_box_g(Vector3i(x0 + 3, deck_y, z0 + 4), Vector3i(x0 + 3, deck_y + 15, z0 + 4), &"oak", 0)
		_stamp_heraldry_flag_on_staff(st, x0 + 4, deck_y + 14, z0 + 4, Vector3i(1, 0, 0), arms, 10, 7)

	elif cargo_mode == &"wine_and_wool":
		# Iron-banded mahogany wine casks (front half) + stitched cream wool packs (rear half)!
		for bx in range(x0 + 6, x0 + 20, 6):
			for bz in [z0 + 4, zc + 1]:
				st.fill_box_g(Vector3i(bx, deck_y, bz), Vector3i(bx + 4, deck_y + 5, bz + 6), &"wine_cask")
				st.fill_box_g(Vector3i(bx, deck_y + 1, bz), Vector3i(bx + 4, deck_y + 1, bz + 6), &"iron")
				st.fill_box_g(Vector3i(bx, deck_y + 4, bz), Vector3i(bx + 4, deck_y + 4, bz + 6), &"iron")
		for bx in range(x0 + 21, x1 - 7, 7):
			st.fill_box_g(Vector3i(bx, deck_y, z0 + 5), Vector3i(bx + 5, deck_y + 6, z1 - 5), &"wool_bale")
			st.fill_box_g(Vector3i(bx + 2, deck_y, z0 + 5), Vector3i(bx + 3, deck_y + 6, z1 - 5), &"hemp_rope")
		# Bow brass lantern
		st.fill_box_g(Vector3i(x1 - 2, deck_y + 2, zc), Vector3i(x1 - 2, deck_y + 5, zc), &"iron")
		st.put_g(x1 - 2, deck_y + 6, zc, &"lantern_warm", 0)

	elif cargo_mode == &"iron_ore_and_stone":
		# Heaped hematite iron ore & dressed ashlar blocks gliding high atop the aqueduct!
		for bx in range(x0 + 6, x0 + 22, 6):
			st.fill_box_g(Vector3i(bx, deck_y, z0 + 3), Vector3i(bx + 4, deck_y + 4, z1 - 3), &"cargo_ashlar")
		for lx in range(x0 + 23, x1 - 5):
			for lz in range(z0 + 3, z1 - 2):
				var peak := 5 - (absi(lx - (x0 + 31)) + absi(lz - zc)) / 3
				if peak > 0:
					st.fill_box_g(Vector3i(lx, deck_y, lz), Vector3i(lx, deck_y + peak, lz), &"iron_ore")
		# Crisp heraldic pennant flying over the aqueduct barge!
		st.fill_box_g(Vector3i(x0 + 4, deck_y, zc), Vector3i(x0 + 4, deck_y + 18, zc), &"oak", 0)
		st.put_g(x0 + 4, deck_y + 19, zc, &"gold", 1)
		_stamp_heraldry_flag_on_staff(st, x0 + 5, deck_y + 17, zc, Vector3i(1, 0, 0), arms, 14, 9)

	else:
		# staple_wool_and_ashlar: Staple-port cargo barge with wool bales & ashlar blocks being unloaded by crane!
		for bx in range(x0 + 6, x0 + 24, 8):
			st.fill_box_g(Vector3i(bx, deck_y, z0 + 4), Vector3i(bx + 6, deck_y + 5, z1 - 4), &"wool_bale")
			st.fill_box_g(Vector3i(bx + 3, deck_y, z0 + 4), Vector3i(bx + 3, deck_y + 5, z1 - 4), &"hemp_rope")
		for bx in range(x0 + 34, x1 - 7, 7):
			st.fill_box_g(Vector3i(bx, deck_y, z0 + 5), Vector3i(bx + 5, deck_y + 4, z1 - 5), &"cargo_ashlar")


static func _build_mooring_bollard(st: _CanalBuildState, x: int, y_base: int, z: int) -> void:
	st.fill_box_g(Vector3i(x - 1, y_base, z - 1), Vector3i(x + 1, y_base + 4, z + 1), &"tarred_oak")
	st.fill_box_g(Vector3i(x - 1, y_base + 2, z - 1), Vector3i(x + 1, y_base + 2, z + 1), &"hemp_rope")
	st.put_g(x, y_base + 5, z, &"iron", 0)


static func _build_quay_lantern_post(st: _CanalBuildState, x: int, y_base: int, z: int) -> void:
	st.fill_box_g(Vector3i(x, y_base, z), Vector3i(x, y_base + 11, z), &"iron")
	st.fill_box_g(Vector3i(x, y_base + 11, z), Vector3i(x + 3, y_base + 11, z), &"iron")
	st.fill_box_g(Vector3i(x + 2, y_base + 9, z - 1), Vector3i(x + 4, y_base + 10, z + 1), &"lantern_warm")
	st.put_g(x + 3, y_base + 11, z, &"brass", 1)
	st.add_light(Vector3(st.wp(x + 3, y_base + 10, z)), &"LAMP", 2.0, 11.0)


static func _build_wool_bale_stack(st: _CanalBuildState, x0: int, y_base: int, z0: int) -> void:
	st.fill_box_g(Vector3i(x0, y_base, z0), Vector3i(x0 + 7, y_base + 4, z0 + 5), &"wool_bale")
	st.fill_box_g(Vector3i(x0 + 3, y_base, z0), Vector3i(x0 + 4, y_base + 4, z0 + 5), &"hemp_rope")
	st.fill_box_g(Vector3i(x0 + 1, y_base + 5, z0), Vector3i(x0 + 6, y_base + 8, z0 + 4), &"wool_bale")
	st.fill_box_g(Vector3i(x0 + 3, y_base + 5, z0), Vector3i(x0 + 4, y_base + 8, z0 + 4), &"hemp_rope")


# ===================================================================== Live HeraldryGenerator Flags & Wall Banners (§3.4 Matte!)

static func _stamp_heraldry_flag_on_staff(
	st: _CanalBuildState,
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
	st: _CanalBuildState,
	ax: int,
	top_y: int,
	az: int,
	normal_dir: Vector3i,
	arms: Dictionary,
	bw: int = 16,
	bh: int = 14
) -> void:
	var div := String(arms.get("division", "plain")).to_lower()
	var f1 := String(arms.get("field_primary", "gules")).to_lower()
	var f2 := String(arms.get("field_secondary", f1)).to_lower()
	var ch := String(arms.get("charge", "crown")).to_lower()
	var ct := String(arms.get("charge_tincture", "or")).to_lower()

	var g1: StringName = (HeraldryGenerator.TINCTURE_SPEC.get(f1, HeraldryGenerator.TINCTURE_SPEC["gules"]) as Dictionary)["palette_group"]
	var g2: StringName = (HeraldryGenerator.TINCTURE_SPEC.get(f2, HeraldryGenerator.TINCTURE_SPEC["or"]) as Dictionary)["palette_group"]
	var gc: StringName = (HeraldryGenerator.TINCTURE_SPEC.get(ct, HeraldryGenerator.TINCTURE_SPEC["or"]) as Dictionary)["palette_group"]
	var bmp: Array = HeraldryGenerator.CHARGE_BITMAPS.get(ch, HeraldryGenerator.CHARGE_BITMAPS["crown"])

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

class _CanalBuildState:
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

	func fill_box_g(a: Vector3i, b: Vector3i, group: StringName, idx := -1) -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					put_g(x, y, z, group, idx)

	## 6-connected discrete line (strictly steps one axis per voxel so ZERO diagonal floaters!).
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

	## Thick 6-connected timber beam / balance arm / crane jib connecting `a` to `b`.
	func tube_g(a: Vector3, b: Vector3, r0: float, r1: float, group: StringName) -> void:
		var steps := maxi(1, int(ceil(a.distance_to(b) * 2.2)))
		var prev_c := Vector3i(roundi(a.x), roundi(a.y), roundi(a.z))
		for i in range(0, steps + 1):
			var t := float(i) / float(steps)
			var p := a.lerp(b, t)
			var rad := lerpf(r0, r1, t)
			var ir := int(ceil(rad))
			var ci := Vector3i(roundi(p.x), roundi(p.y), roundi(p.z))
			if i > 0:
				line6_g(prev_c, ci, group, 0)
			prev_c = ci
			for dy in range(-ir, ir + 1):
				for dz in range(-ir, ir + 1):
					for dx in range(-ir, ir + 1):
						if float(dx * dx + dy * dy + dz * dz) <= rad * rad + 0.35:
							put_g(ci.x + dx, ci.y + dy, ci.z + dz, group, posmod(ci.x + dy + dz, 3))

	func fill_ground_pad(surface_group := &"wet_stone", sub_group := &"cliff_rock") -> void:
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"wet_stone"
		var sub_g: StringName = sub_group if pal.groups.has(sub_group) else &"cliff_rock"
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if ly == -1:
						var p := wp(lx, ly, lz)
						put_w(p, pal.ppick(top_g, p.x, p.y, p.z, 5.0))
					else:
						put_g(lx, ly, lz, sub_g, 0)

	func add_light(world_pos: Vector3, kind := &"LAMP", energy := 2.0, rng := 10.0) -> void:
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
		res["hash"] = CanalVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
