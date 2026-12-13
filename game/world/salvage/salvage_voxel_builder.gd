class_name SalvageVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for High-Seas Shipwreck Salvage, Inverted Oak Diving Bells,
## Sunken Treasure Carracks, Admiralty Receiver-of-Wreck Storehouses & Lagoon Pearl-Diving Wharves
## natively inside `game/world/salvage/`.
##
## Exact 4 maritime-salvage voxel dioramas (1/16 m voxel scale, 4-way cardinal facing):
##   1. `salvage_derrick_barge_and_diving_bell` — Moored heavy oak salvage derrick barge on crystalline
##      azure water, soaring A-frame timber lifting derrick, iron-banded Inverted Oak Diving Bell
##      weighted with lead ingots suspended over the transom, flanking air-supply barrel & curved
##      leather air-hose, spoked hand-cranked capstan winch, glowing deck warming charcoal brazier,
##      recovered verdigris bronze culverin & live HeraldryGenerator Admiralty ensign.
##   2. `sunken_treasure_carrack_reef_hull`     — Dramatic cutaway underwater seabed diorama of a
##      tilted, split-open oak Treasure Carrack wedged on rocky reef ledges amidst emerald kelp fronds,
##      cracked timber hull ribs exposing a burst iron-bound bullion chest spilling gleaming gold bars,
##      encrusted verdigris bronze cannons, ribbed terracotta amphorae & iron fluke anchor.
##   3. `admiralty_receiver_of_wreck_warehouse` — Dressed-ashlar stone harbour customs storehouse
##      flying the 100% RoT Admiralty Heraldic Flag (§3.4 matte), open arched timber loading doors,
##      forged-iron assay balance scale weighing salvaged gold ingots, stacked bronze naval cannon
##      barrels, clerk's desk with wax-sealed Crown moiety ledgers & harbour mooring bollards.
##   4. `pearl_divers_lagoon_sorting_wharf`     — Sun-warmed stilted timber lagoon pier over shallow
##      turquoise coral water, weighted limestone diving-sinker & wicker basket rack, abundant mounds
##      of opened iridescent mother-of-pearl oyster shells, matte crimson velvet pearl grading table
##      with Orient pearls & brass sieve gauges, and striped cream-and-azure sun awning (§3.4 matte).
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with identical counts & 4/4 unique SHA-256 hashes
##   - Compact 8-bit `VoxelPalette` strictly < 255 entries (~190 entries)
##   - Strictly matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`,
##     roughness >= 0.85, metallic == 0.0 per STYLE_RULES §3.4)
##   - 100% deterministic via `VoxelVolume.hash3` & `RealmRng` (ZERO raw RNG, ZERO singletons).

const ALL_DIORAMAS: Array[StringName] = [
	&"salvage_derrick_barge_and_diving_bell",
	&"sunken_treasure_carrack_reef_hull",
	&"admiralty_receiver_of_wreck_warehouse",
	&"pearl_divers_lagoon_sorting_wharf",
]

const ALL_ASSEMBLIES: Array[StringName] = ALL_DIORAMAS

const LOT_SIZES := {
	&"salvage_derrick_barge_and_diving_bell": Vector3i(128, 82, 112),
	&"sunken_treasure_carrack_reef_hull":     Vector3i(128, 80, 112),
	&"admiralty_receiver_of_wreck_warehouse": Vector3i(120, 78, 108),
	&"pearl_divers_lagoon_sorting_wharf":     Vector3i(120, 74, 108),
}

const DEFAULT_BIOME := {
	&"salvage_derrick_barge_and_diving_bell": &"lakeland",
	&"sunken_treasure_carrack_reef_hull":     &"lakeland",
	&"admiralty_receiver_of_wreck_warehouse": &"temperate_meadow",
	&"pearl_divers_lagoon_sorting_wharf":     &"lakeland",
}

const GROUND_PAD_DEPTH := 10
const CLOTH_ROUGHNESS := 0.92  # Strictly >= 0.85 per STYLE_RULES §3.4
const CLOTH_METALLIC := 0.0    # Strictly == 0.0 per STYLE_RULES §3.4

## Every cloth, awning, banner, ensign, velvet, rope, hemp & parchment group audited for STYLE_RULES §3.4.
const CLOTH_GROUPS: Array[StringName] = [
	&"canvas",
	&"sail_blue",
	&"sail_red",
	&"velvet_crimson",
	&"navy_cloth",
	&"rope",
	&"parchment",
	&"oilskin_wool",
	&"her_or",
	&"her_argent",
	&"her_gules",
	&"her_azure",
	&"her_vert",
	&"her_sable",
	&"her_purpure",
	&"her_fringe",
]

## Curated maritime-salvage palette (~196 entries < 255).
const _SALVAGE_PALETTE_GROUPS := [
	# Harbour ashlar stone, slate roof, cobbles, seabed sand, reef limestone & coastal rock
	[&"ashlar",         ["#a49c8e", "#90887b", "#b6aea0", "#7c7569"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"dstone",         ["#50545a", "#60656d", "#3e4248", "#6f747d"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"cobble",         ["#7c7870", "#6b6760", "#8d8980", "#5d5a54"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"slate",          ["#384558", "#48586e", "#2b3544", "#586b84"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"reef_rock",      ["#485458", "#58666a", "#384347", "#69787c"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"seabed_sand",    ["#c8ba94", "#b6a680", "#d8cba6", "#a4946e"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"lagoon_sand",    ["#e6dbb6", "#d7caa0", "#f2e8c8", "#c6b88e"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"sinker_stone",   ["#aba496", "#968f82", "#bfb8aa"],            0.0, false, VoxelPalette.Surface.STONE],

	# Crystalline azure water, abyssal deep blue, turquoise lagoon shallows, specular glints & surf foam
	[&"harbour_water",  ["#146c9e", "#1e82b8", "#2a98cf", "#0f5682"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"abyss_water",    ["#0a3656", "#104a72", "#072840"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"lagoon_water",   ["#1ea8b4", "#2ec2cc", "#4cd6dc", "#158c98"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"water_glint",    ["#7cd4f0", "#ace8fa", "#58b8dc"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"sea_foam",       ["#eef8fc", "#d8ecf6", "#fafdff"],            0.0, false, VoxelPalette.Surface.MATTE],

	# Seasoned oak, tarred barge oak, waterlogged wreck timber, bleached pier oak, wicker & dark leather hose
	[&"oak",            ["#845830", "#704926", "#98683a", "#5d3c1e"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"doak",           ["#4a2f1b", "#392313", "#5c3b22", "#2c1a0e"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"plank",          ["#ad804c", "#976d3e", "#c0925c", "#825d33"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"tarred_oak",     ["#2c241e", "#3b3028", "#201a16"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"wreck_oak",      ["#4e4234", "#3d3428", "#605242", "#2f281f"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"bleached_oak",   ["#bfa986", "#ab9572", "#d0bc9a", "#968262"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"wicker",         ["#c49c56", "#ad8644", "#d6ae68"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"leather_hose",   ["#3a2016", "#4e2d1e", "#28150e"],            0.0, false, VoxelPalette.Surface.WOOD],

	# Marine kelp, coral reef fans, barnacle crust, terracotta amphorae, oyster shell & iridescent mother-of-pearl!
	[&"kelp_emerald",   ["#1e7644", "#2c9256", "#145832", "#3ead6a"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"coral_rose",     ["#d86268", "#ec7c7e", "#b84850"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"coral_ochre",    ["#d89a3c", "#ecb254", "#b47c28"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"barnacle_crust", ["#b6b2a2", "#9e9a8a", "#ccc8b8"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"terracotta",     ["#b85838", "#9c462b", "#ce6c4a", "#823922"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"oyster_outer",   ["#4e5058", "#62666e", "#3c3e44"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"nacre_pearl",    ["#f6f2fa", "#eadcf2", "#d8f2f4", "#fffaf0"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"orient_pearl",   ["#fffaf2", "#f8e8e6", "#eef8fa"],            0.0, false, VoxelPalette.Surface.GLASS],

	# Forged iron, lead diving-bell ballast, burnished brass, gleaming gold bullion, silver & verdigris bronze culverins!
	[&"iron",           ["#323842", "#454c58", "#23272e", "#596270"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"lead_weight",    ["#565e68", "#69727d", "#444a52"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",          ["#ba8d2a", "#dea93e", "#f4ce64", "#8a661a"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"gold",           ["#e6b622", "#ffd846", "#fff298", "#b28612"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"silver",         ["#d4dce4", "#eef4fa", "#a8b2bc"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"bronze_verdigris",["#4a8874", "#386f5e", "#62a28c", "#7a6434"],0.0, false, VoxelPalette.Surface.METAL],
	[&"wax_crimson",    ["#be1e24", "#e6323a", "#841216"],            0.0, false, VoxelPalette.Surface.SKIN],

	# Strictly Matte Non-Swaying Cloth, Awning, Velvet, Rope, Parchment & Oilskin Wool (STYLE_RULES §3.4)
	[&"canvas",         ["#efe6d0", "#ded3b8", "#f8f2e2", "#ccc0a0"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"sail_blue",      ["#1d528e", "#2d6cb4", "#143a66"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"sail_red",       ["#a62622", "#c83832", "#7e1a16"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"velvet_crimson", ["#8e1622", "#b42230", "#640e16"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"navy_cloth",     ["#183254", "#244672", "#10223a"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"rope",           ["#c4a872", "#ac905e", "#92784a", "#d6bc88"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"parchment",      ["#f2e6c8", "#e0d2ac", "#faf3de"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"oilskin_wool",   ["#6a5c3c", "#584c30", "#7c6c48"],            0.0, false, VoxelPalette.Surface.CLOTH],

	# All 7 canonical HeraldryGenerator matte non-swaying tincture cloth groups + gold fringe (STYLE_RULES §3.4)
	[&"her_or",         ["#e2b638", "#f8da72", "#a67e1a"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_argent",     ["#ece6d8", "#fcfaf2", "#b4ac9a"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_gules",      ["#a82422", "#cf3c36", "#6d1414"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_azure",      ["#1f4c8f", "#356bba", "#122e59"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_vert",       ["#23693c", "#358c54", "#144224"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_sable",      ["#222228", "#3a3a44", "#101014"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_purpure",    ["#662872", "#8a3e99", "#3f1647"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_fringe",     ["#cfa22c", "#ebd064", "#987216"],            0.0, false, VoxelPalette.Surface.CLOTH],

	# Luminous light-bearing cores ONLY (charcoal warming brazier, harbour lanterns, underwater gold sparkle glint!)
	[&"lantern_warm",   ["#ffe68e", "#ffbc44", "#fff6cc"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"brazier_ember",  ["#dc420e", "#ff8422", "#ffe466"],            0.0, true,  VoxelPalette.Surface.MATTE],
	[&"gold_glint",     ["#fff4a4", "#ffdc58"],                       0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_diorama_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_DIORAMAS:
		return sn
	match s:
		"barge", "diving_bell", "derrick_barge", "salvage_barge":
			return &"salvage_derrick_barge_and_diving_bell"
		"carrack", "sunken_carrack", "reef_wreck", "treasure_wreck":
			return &"sunken_treasure_carrack_reef_hull"
		"warehouse", "admiralty_warehouse", "receiver_warehouse", "customs_house":
			return &"admiralty_receiver_of_wreck_warehouse"
		"pearl_wharf", "lagoon_wharf", "pearl_divers", "oyster_pier":
			return &"pearl_divers_lagoon_sorting_wharf"
	return &"salvage_derrick_barge_and_diving_bell"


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
## strictly matte non-swaying cloth/awnings/ensigns (STYLE_RULES §3.4) and all 7 Heraldry tinctures.
static func salvage_profile(biome_id: StringName = &"lakeland", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"lakeland"
	var pal := VoxelPalette.new(&"empty")
	pal._kit = StringName("salvage_" + String(valid_b))
	for row: Array in _SALVAGE_PALETTE_GROUPS:
		pal.register_group(row[0] as StringName, row[1] as Array, float(row[2]), bool(row[3]), int(row[4]))

	if valid_b == &"temperate_meadow":
		pal._tint_group(&"ashlar", ["#aba292", "#968d7e", "#bcb4a4", "#82796c"])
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


## Pure deterministic planner for all 4 shipwreck salvage & Admiralty dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var did := canonical_diorama_id(spec.get("diorama_id", spec.get("assembly_id", spec.get("kind", spec.get("id", &"salvage_derrick_barge_and_diving_bell")))))
	var def_biome: StringName = DEFAULT_BIOME.get(did, &"lakeland")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 9601))), 9601)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))

	var arms: Dictionary = {}
	var raw_arms: Variant = spec.get("arms", ctx.get("arms", null))
	if raw_arms is Dictionary and not (raw_arms as Dictionary).is_empty():
		var val := HeraldryGenerator.validate_arms(raw_arms as Dictionary)
		if bool(val["rule_of_tincture_ok"]):
			arms = (raw_arms as Dictionary).duplicate(true)
	if arms.is_empty():
		var ent_id := (RealmRng.hash_string("salvage_arms:%s:%d" % [String(did), p_seed]) & 0x7FFFFFFF) + 1
		var pref_charge := "crown"
		var pref_field := "azure"
		match did:
			&"salvage_derrick_barge_and_diving_bell":
				pref_charge = "crown"
				pref_field = "azure"
			&"sunken_treasure_carrack_reef_hull":
				pref_charge = "lion"
				pref_field = "gules"
			&"admiralty_receiver_of_wreck_warehouse":
				pref_charge = "eagle"
				pref_field = "azure"
			&"pearl_divers_lagoon_sorting_wharf":
				pref_charge = "wave"
				pref_field = "azure"
		arms = HeraldryGenerator.generate_arms(p_seed, ent_id, "imperial", {
			"entity_kind": "faction",
			"entity_name": "Admiralty Salvage %s" % String(did),
			"charge": pref_charge,
			"field_primary": pref_field,
		})

	var canon_lot: Vector3i = LOT_SIZES.get(did, Vector3i(128, 82, 112))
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


## Builds the planned salvage diorama into `world` anchored at `origin` (lot NW corner, origin.y = waterline/seabed plane).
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
	var prof := salvage_profile(biome, &"", str(norm.get("data_dir", "")))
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
		var st := _SalvageBuildState.new(world, pal, prof, norm, origin, canon_lot, pa)
		_dispatch_diorama(did, st)
		return st.finalize()

	var pad := 10
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 8, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _SalvageBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pa)
	_dispatch_diorama(did, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_diorama(did: StringName, st: _SalvageBuildState) -> void:
	match did:
		&"salvage_derrick_barge_and_diving_bell":
			_build_salvage_derrick_barge_and_diving_bell(st)
		&"sunken_treasure_carrack_reef_hull":
			_build_sunken_treasure_carrack_reef_hull(st)
		&"admiralty_receiver_of_wreck_warehouse":
			_build_admiralty_receiver_of_wreck_warehouse(st)
		&"pearl_divers_lagoon_sorting_wharf":
			_build_pearl_divers_lagoon_sorting_wharf(st)


# ===================================================================== 1. salvage_derrick_barge_and_diving_bell

static func _build_salvage_derrick_barge_and_diving_bell(st: _SalvageBuildState) -> void:
	var arms: Dictionary = st.plan["arms"]
	st.fill_water_pad(&"abyss_water", &"reef_rock")

	# 1) Crystalline azure coastal sea surface (y = 0..1) with shimmering specular glints & white wave crests
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			var w_pat := (lx * 3 + lz * 5) % 19
			if w_pat == 0 or (w_pat == 9 and (lx + lz) % 3 == 0):
				st.put_g(lx, 0, lz, &"water_glint", (lx + lz) % 3)
			elif (lx * 7 + lz * 3) % 11 == 0:
				st.put_g(lx, 0, lz, &"abyss_water", (lx + lz) % 3)
			else:
				st.put_g(lx, 0, lz, &"harbour_water", (lx / 3 + lz / 2) % 4)
			if lz > 80 and ((lx + lz * 2) % 23 == 0) and (lx % 4 < 3):
				st.put_g(lx, 1, lz, &"water_glint", 0)

	# 2) Heavy Moored Oak Salvage Derrick Barge (x = 14..84, z = 22..76, deck y = 13, bulwarks y = 18)
	var deck_y := 13
	var z_mid := 49
	for lx in range(14, 85):
		var u := float(lx - 14) / 70.0  # 0 = curved prow, 1 = broad flat working transom!
		var half_w := 26
		if u < 0.28:
			var bow_t := u / 0.28
			half_w = clampi(int(round(6.0 + 20.0 * pow(bow_t, 0.62))), 6, 26)
		var z0 := z_mid - half_w
		var z1 := z_mid + half_w

		# White water-line foam lapping around the barge hull!
		for fz: int in [z0 - 2, z0 - 1, z1 + 1, z1 + 2]:
			if (lx + fz) % 2 == 0:
				st.put_g(lx, 1, fz, &"sea_foam", (lx + fz) % 3)

		# Solid grounded lower hull & flared oak strakes (y = 0..deck_y)
		for ly in range(0, deck_y + 1):
			var flare := clampi((ly - 2) / 3, 0, 2)
			var lz0 := z0 - flare + 2
			var lz1 := z1 + flare - 2
			if ly == deck_y:
				for lz in range(lz0, lz1 + 1):
					var is_edge := (lz <= lz0 + 1 or lz >= lz1 - 1 or lx <= 16 or lx >= 83)
					if is_edge:
						st.put_g(lx, ly, lz, &"doak", 0)
					else:
						var seam := (lz % 4 == 0)
						st.put_g(lx, ly, lz, &"doak" if seam else &"plank", (lx / 5 + lz) % 4)
			elif ly <= 4:
				# Solid underwater hull fill cleanly grounded into water pad
				for lz in range(lz0, lz1 + 1):
					st.put_g(lx, ly, lz, &"tarred_oak", (lx + ly + lz) % 3)
			else:
				var strake_g: StringName = &"tarred_oak" if (ly <= 6 or ly == 10) else &"oak"
				st.fill_box_g(Vector3i(lx, ly, lz0), Vector3i(lx, ly, lz0 + 1), strake_g, ly % 3)
				st.fill_box_g(Vector3i(lx, ly, lz1 - 1), Vector3i(lx, ly, lz1), strake_g, ly % 3)
				if lx <= 16 or lx >= 83:
					st.fill_box_g(Vector3i(lx, ly, lz0), Vector3i(lx, ly, lz1), strake_g, ly % 3)

		# Heavy timber bulwark rails (open along x = 83..84 transom for diving-bell derrick clearance!)
		if lx < 82:
			st.fill_box_g(Vector3i(lx, deck_y + 1, z0), Vector3i(lx, deck_y + 5, z0 + 1), &"oak", 1)
			st.fill_box_g(Vector3i(lx, deck_y + 1, z1 - 1), Vector3i(lx, deck_y + 5, z1), &"oak", 1)
			st.fill_box_g(Vector3i(lx, deck_y + 6, z0), Vector3i(lx, deck_y + 6, z0 + 1), &"doak", 0)
			st.fill_box_g(Vector3i(lx, deck_y + 6, z1 - 1), Vector3i(lx, deck_y + 6, z1), &"doak", 0)
		if lx <= 16:
			st.fill_box_g(Vector3i(lx, deck_y + 1, z0), Vector3i(lx, deck_y + 6, z1), &"doak", 0)

	# Heavy timber mooring dolphin pilings & hemp lines anchoring the barge bow & stern-port
	for dp: Vector3i in [Vector3i(8, 0, 36), Vector3i(8, 0, 62), Vector3i(32, 0, 14), Vector3i(72, 0, 14)]:
		st.fill_box_g(dp, dp + Vector3i(3, 24, 3), &"tarred_oak", 0)
		st.fill_box_g(dp + Vector3i(0, 22, 0), dp + Vector3i(3, 23, 3), &"iron", 0)
		st.fill_box_g(dp + Vector3i(-1, 18, -1), dp + Vector3i(4, 19, 4), &"rope", 0)
	st.line6_g(Vector3i(11, 19, 38), Vector3i(16, deck_y + 5, 42), &"rope", 0)
	st.line6_g(Vector3i(11, 19, 63), Vector3i(16, deck_y + 5, 56), &"rope", 0)

	# 3) HERO SCULPT: Soaring A-Frame Timber Lifting Derrick projecting over the transom (+X)!
	# Twin heavy dark-oak shear legs footed solidly on deck (x = 76, z = 28 & z = 70) meeting at apex (x = 104, y = 62, z = 49)
	var apex := Vector3(104.0, 62.0, float(z_mid))
	st.tube_g(Vector3(76.0, float(deck_y), 28.0), apex, 1.9, 1.5, &"doak")
	st.tube_g(Vector3(76.0, float(deck_y), 70.0), apex, 1.9, 1.5, &"doak")
	# Reinforced iron collar shoes at deck feet & iron crown headplate at apex
	st.fill_box_g(Vector3i(74, deck_y + 1, 26), Vector3i(78, deck_y + 4, 30), &"iron", 0)
	st.fill_box_g(Vector3i(74, deck_y + 1, 68), Vector3i(78, deck_y + 4, 72), &"iron", 0)
	st.fill_box_g(Vector3i(102, 60, z_mid - 2), Vector3i(106, 65, z_mid + 2), &"iron", 1)
	# Horizontal oak cross-ties bracing the A-frame legs at two elevations
	st.tube_g(Vector3(85.0, 29.0, 35.0), Vector3(85.0, 29.0, 63.0), 1.1, 1.1, &"oak")
	st.tube_g(Vector3(94.0, 45.0, 41.0), Vector3(94.0, 45.0, 57.0), 1.0, 1.0, &"oak")
	# Secondary side davit arm extending toward (114, 46, 68) for the lead-weighted Air-Supply Barrel!
	st.tube_g(Vector3(95.0, 46.0, 57.0), Vector3(114.0, 48.0, 68.0), 1.0, 0.8, &"doak")
	st.fill_box_g(Vector3i(113, 47, 67), Vector3i(115, 49, 69), &"iron", 1)

	# Forged-iron overhead pulley sheave & twin braided backstay ropes to mid-deck capstan!
	st.fill_box_g(Vector3i(103, 56, z_mid - 1), Vector3i(105, 60, z_mid + 1), &"iron", 0)
	st.fill_box_g(Vector3i(103, 57, z_mid), Vector3i(105, 59, z_mid), &"brass", 1)
	st.line6_g(Vector3i(102, 61, z_mid - 1), Vector3i(62, deck_y + 9, z_mid - 1), &"rope", 0)
	st.line6_g(Vector3i(102, 62, z_mid + 1), Vector3i(62, deck_y + 9, z_mid + 1), &"rope", 1)
	# Rear tension guy ropes to bow bitts
	st.line6_g(Vector3i(102, 62, z_mid), Vector3i(24, deck_y + 5, 32), &"rope", 2)
	st.line6_g(Vector3i(102, 62, z_mid), Vector3i(24, deck_y + 5, 66), &"rope", 2)

	# 4) HERO SCULPT: Inverted Pitch-Caulked Oak Diving Bell suspended over crystalline water!
	# Centered at (x = 104, z = 49), hanging from pulley (y = 56) -> lifting shackle (y = 38) -> bell (y = 12..37)
	var bell_x := 104
	var bell_z := z_mid
	# Heavy iron chain & braided hemp hoist cable down from derrick pulley (100% 6-connected!)
	for cy in range(38, 57):
		st.fill_box_g(Vector3i(bell_x, cy, bell_z), Vector3i(bell_x, cy, bell_z), &"iron" if (cy % 2 == 0) else &"rope", 1)
	# Iron lifting yoke, brass air-inlet valve & domed oak bell crown (y = 35..38)
	st.fill_box_g(Vector3i(bell_x - 2, 37, bell_z - 2), Vector3i(bell_x + 2, 38, bell_z + 2), &"iron", 0)
	st.fill_box_g(Vector3i(bell_x + 2, 35, bell_z + 2), Vector3i(bell_x + 4, 37, bell_z + 4), &"brass", 1)  # air valve!

	# Flared coopered oak-stave Inverted Diving Bell body (y = 12..36, hollow underside with internal oak diver bench!)
	for by in range(12, 37):
		var t_h := float(by - 12) / 24.0  # 0 = wide bottom skirt (r=11), 1 = rounded crown (r=5)
		var outer_r := lerpf(11.2, 5.2, pow(t_h, 0.85))
		var inner_r := maxf(0.0, outer_r - 2.1)
		var is_hoop := (by == 14 or by == 15 or by == 21 or by == 22 or by == 29 or by == 30)
		var is_cap := (by >= 34)
		var ir := int(ceil(outer_r))
		for dz in range(-ir, ir + 1):
			for dx in range(-ir, ir + 1):
				var dist := sqrt(float(dx * dx + dz * dz))
				if dist <= outer_r and (is_cap or dist >= inner_r):
					var grp: StringName = &"iron" if is_hoop else (&"doak" if ((dx + dz) % 3 == 0) else &"oak")
					var shade := 1 if (is_hoop and (dx + dz) % 2 == 0) else (0 if dist > outer_r - 1.1 else 2)
					st.put_g(bell_x + dx, by, bell_z + dz, grp, shade)
	# Internal diver oak seat bench inside bell (y = 17, visible beneath skirt) & riveted lead ballast ingots around rim!
	st.fill_box_g(Vector3i(bell_x - 7, 17, bell_z - 2), Vector3i(bell_x + 7, 18, bell_z + 2), &"plank", 0)
	for ang_i in 8:
		var ang := float(ang_i) * TAU / 8.0
		var wx := bell_x + roundi(cos(ang) * 10.6)
		var wz := bell_z + roundi(sin(ang) * 10.6)
		st.fill_box_g(Vector3i(wx - 1, 9, wz - 1), Vector3i(wx + 1, 13, wz + 1), &"lead_weight", ang_i % 3)
		# Brass eye-bolt fastening weight to bottom iron hoop
		st.put_g(wx, 14, wz, &"brass", 1)
	# Rippling splash ring & foam directly beneath the bell on water surface!
	for dz in range(-13, 14):
		for dx in range(-13, 14):
			var d2 := float(dx * dx + dz * dz)
			if d2 >= 95.0 and d2 <= 155.0:
				st.put_g(bell_x + dx, 1, bell_z + dz, &"sea_foam" if ((dx + dz) % 2 == 0) else &"water_glint", 0)

	# 5) Flanking Lead-Weighted Air-Supply Barrel (x = 114, y = 13..24, z = 68) + Curved Leather Air-Hose!
	var air_x := 114
	var air_z := 68
	st.line6_g(Vector3i(air_x, 25, air_z), Vector3i(air_x, 48, air_z), &"rope", 0)
	for ay in range(13, 25):
		var bulge := 1.0 if (ay >= 16 and ay <= 21) else 0.0
		var ar := 3.6 + bulge * 0.7
		var hoop := (ay == 15 or ay == 22)
		for dz in range(-5, 6):
			for dx in range(-5, 6):
				if float(dx * dx + dz * dz) <= ar * ar:
					st.put_g(air_x + dx, ay, air_z + dz, &"iron" if hoop else &"oak", (dx + ay) % 3)
	# Lead ballast weight slung beneath air-supply barrel
	st.fill_box_g(Vector3i(air_x - 2, 10, air_z - 2), Vector3i(air_x + 2, 12, air_z + 2), &"lead_weight", 0)
	# Graceful curved dark-leather air hose connecting air-barrel top to diving-bell brass valve!
	st.tube_g(Vector3(float(air_x), 25.0, float(air_z)), Vector3(111.0, 34.0, 61.0), 0.9, 0.9, &"leather_hose")
	st.tube_g(Vector3(111.0, 34.0, 61.0), Vector3(float(bell_x + 3), 36.0, float(bell_z + 3)), 0.9, 0.85, &"leather_hose")

	# 6) Spoked Hand-Cranked Capstan Winch (mid-deck x = 60..66, z = 46..52)
	var cap_x := 63
	var cap_z := z_mid
	for cy in range(deck_y + 1, deck_y + 13):
		var r := 3.5 if (cy <= deck_y + 2 or cy >= deck_y + 10) else 2.5
		var grp: StringName = &"rope" if (cy >= deck_y + 4 and cy <= deck_y + 9) else &"doak"
		for dz in range(-4, 5):
			for dx in range(-4, 5):
				if float(dx * dx + dz * dz) <= r * r:
					st.put_g(cap_x + dx, cy, cap_z + dz, grp, (dx + cy) % 3)
	# 4 radiating timber capstan bars!
	st.fill_box_g(Vector3i(cap_x - 10, deck_y + 11, cap_z), Vector3i(cap_x + 10, deck_y + 11, cap_z), &"oak", 2)
	st.fill_box_g(Vector3i(cap_x, deck_y + 11, cap_z - 10), Vector3i(cap_x, deck_y + 11, cap_z + 10), &"oak", 2)
	st.fill_box_g(Vector3i(cap_x - 1, deck_y + 13, cap_z - 1), Vector3i(cap_x + 1, deck_y + 13, cap_z + 1), &"brass", 1)

	# 7) Glowing Deck Warming Charcoal Brazier + Oilskin Diver Bench (front-left deck x = 36..48, z = 58..68)
	var bz_x := 44
	var bz_z := 63
	# Forged-iron tripod brazier legs & fire basket
	for lx_o: int in [-3, 3]:
		for lz_o: int in [-3, 3]:
			st.fill_box_g(Vector3i(bz_x + lx_o, deck_y + 1, bz_z + lz_o), Vector3i(bz_x + lx_o, deck_y + 5, bz_z + lz_o), &"iron", 0)
	st.fill_box_g(Vector3i(bz_x - 4, deck_y + 5, bz_z - 4), Vector3i(bz_x + 4, deck_y + 9, bz_z + 4), &"iron", 0)
	# Bright glowing charcoal embers & licking orange flame core inside basket!
	st.fill_box_g(Vector3i(bz_x - 3, deck_y + 6, bz_z - 3), Vector3i(bz_x + 3, deck_y + 10, bz_z + 3), &"brazier_ember", 1)
	st.fill_box_g(Vector3i(bz_x - 2, deck_y + 10, bz_z - 2), Vector3i(bz_x + 2, deck_y + 12, bz_z + 2), &"brazier_ember", 2)
	st.fill_box_g(Vector3i(bz_x - 1, deck_y + 12, bz_z - 1), Vector3i(bz_x + 1, deck_y + 13, bz_z + 1), &"lantern_warm", 0)
	st.add_light(Vector3(st.wp(bz_x, deck_y + 14, bz_z)) + Vector3(0.5, 0.5, 0.5), &"FIRE", 2.9, 12.0)
	# Folded oilskin-greased woollens on warming bench beside brazier
	st.fill_box_g(Vector3i(28, deck_y + 1, 61), Vector3i(37, deck_y + 4, 67), &"plank", 0)
	st.fill_box_g(Vector3i(29, deck_y + 5, 62), Vector3i(36, deck_y + 6, 66), &"oilskin_wool", 0)

	# 8) Recovered Verdigris Bronze Culverin & Open Bullion Crate on Starboard-Back Deck (x = 30..56, z = 28..38)
	_build_bronze_culverin(st, 34, deck_y + 2, 33, 20, true)
	# Open recovered oak chest gleaming with salvaged gold bars!
	st.fill_box_g(Vector3i(54, deck_y + 1, 29), Vector3i(64, deck_y + 5, 36), &"doak", 0)
	st.fill_box_g(Vector3i(55, deck_y + 5, 30), Vector3i(63, deck_y + 6, 35), &"gold", 1)
	st.put_g(57, deck_y + 7, 32, &"gold_glint", 0)
	st.put_g(61, deck_y + 7, 33, &"gold_glint", 1)

	# 9) Tall Admiralty Flagstaff at Barge Bow flying 100% RoT HeraldryGenerator Ensign (§3.4 Matte!)
	st.fill_box_g(Vector3i(22, deck_y + 1, 28), Vector3i(24, deck_y + 44, 30), &"oak", 0)
	st.fill_box_g(Vector3i(22, deck_y + 45, 28), Vector3i(24, deck_y + 46, 30), &"gold", 1)
	_stamp_heraldry_flag_on_staff(st, 25, deck_y + 43, 29, Vector3i(1, 0, 0), arms, 22, 15)

	st.door_world_pos = st.wp(84, deck_y + 1, z_mid)
	st.walk_start_world = st.wp(24, deck_y + 1, z_mid)
	st.walk_target_world = st.wp(74, deck_y + 1, z_mid)
	st.walk_waypoints_world = [st.wp(24, deck_y + 1, z_mid), st.wp(48, deck_y + 1, z_mid), st.wp(74, deck_y + 1, z_mid)]
	st.anchors = {
		"diving_bell": st.wp(bell_x, 22, bell_z),
		"air_barrel": st.wp(air_x, 18, air_z),
		"capstan": st.wp(cap_x, deck_y + 6, cap_z),
		"deck_brazier": st.wp(bz_x, deck_y + 9, bz_z),
	}
	st.interactables = [
		{"id": &"diving_bell_capstan", "kind": &"diving_bell_hoist", "world_pos": st.wp(cap_x, deck_y + 6, cap_z), "stand_pos": st.wp(56, deck_y + 1, cap_z)},
		{"id": &"warming_brazier", "kind": &"deck_charcoal_brazier", "world_pos": st.wp(bz_x, deck_y + 8, bz_z), "stand_pos": st.wp(44, deck_y + 1, 56)},
	]


# ===================================================================== 2. sunken_treasure_carrack_reef_hull

static func _build_sunken_treasure_carrack_reef_hull(st: _SalvageBuildState) -> void:
	var arms: Dictionary = st.plan["arms"]
	st.fill_ground_pad(&"seabed_sand", &"reef_rock")

	# 1) Dramatic Contoured Underwater Seabed & Terraced Reef Ledges
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			var ridge_back := maxf(0.0, (36.0 - float(lz)) * 0.58)
			var ridge_west := maxf(0.0, (24.0 - float(lx)) * 0.48)
			var spur_east := maxf(0.0, 14.0 - Vector2(float(lx - 108), float(lz - 36)).length() * 0.65)
			var undul := sin(float(lx) * 0.14) * 1.4 + cos(float(lz) * 0.16) * 1.2
			var h := clampi(int(round(2.5 + ridge_back + ridge_west * 0.65 + spur_east + undul)), 1, 24)
			for ly in range(0, h + 1):
				var is_rock := (h >= 7) or (ly < h - 1)
				if is_rock:
					st.put_g(lx, ly, lz, &"barnacle_crust" if (ly == h and (lx + lz) % 7 == 0) else &"reef_rock", (lx + ly + lz) % 4)
				else:
					st.put_g(lx, ly, lz, &"seabed_sand", (lx / 3 + lz / 2) % 4)

	# 2) HERO SCULPT: Tilted, Split-Open Oak Treasure Carrack Hull Wedged on the Reef!
	# Runs from elevated broken Sterncastle (x = 18..44, z = 24..58) down to breached Midship & Bow (x = 44..98, z = 34..74)
	# Tilted slightly toward the front-right camera so the burst bullion chest & bronze cannons glow inside!
	for lx in range(20, 96):
		var u := float(lx - 20) / 75.0  # 0 = high stern on reef, 1 = low shattered bow on sand!
		var keel_y := clampi(int(round(lerpf(14.0, 4.0, u))), 4, 15)
		var zc := int(round(lerpf(46.0, 56.0, u)))
		var half_b := clampi(int(round(10.0 + 11.0 * sin(pow(u, 0.78) * PI))), 6, 21)

		# Solid barnacle-crusted oak keel grounded solidly into seabed rock/sand (0 floaters!)
		st.fill_box_g(Vector3i(lx, 0, zc - 2), Vector3i(lx, keel_y + 1, zc + 2), &"wreck_oak", 1)
		st.fill_box_g(Vector3i(lx, keel_y, zc - 1), Vector3i(lx, keel_y + 2, zc + 1), &"doak", 0)

		# Lower hold floor planks & intact back/port wall (z = zc - half_b) rising high behind the cargo!
		for dz in range(-half_b, half_b + 1):
			var lz := zc + dz
			var tilt_y := int(round(float(-dz) * 0.22))  # Back/port side rises higher, front/starboard lists open!
			var floor_y := maxi(2, keel_y + 1 + tilt_y)
			# Solidly support entire hull footprint (including bilge walls) down to seabed (0 floaters!)
			st.fill_box_g(Vector3i(lx, 0, lz), Vector3i(lx, floor_y, lz), &"wreck_oak" if (dz % 3 == 0) else &"doak", (lx + dz) % 3)

		# High curved intact port (rear) hull planking wall with dramatic shattered upper silhouette!
		var rear_z := zc - half_b
		var rear_h := 24 - int(round(u * 6.0)) + int(round(sin(float(lx) * 0.22) * 3.0))
		if lx >= 52 and lx <= 74:
			rear_h -= 4  # jagged breach in midship!
		var prev_cz := rear_z
		for dy in range(0, rear_h):
			var curve_z := rear_z + int(round(pow(float(dy) / 24.0, 1.5) * 3.0))
			var ly := keel_y + 2 + dy
			var grp: StringName = &"barnacle_crust" if ((lx * 3 + dy * 5) % 13 == 0) else (&"doak" if (dy % 4 == 0) else &"wreck_oak")
			var lo_cz := mini(prev_cz, curve_z)
			var hi_cz := maxi(prev_cz, curve_z)
			st.fill_box_g(Vector3i(lx, ly, lo_cz), Vector3i(lx, ly, hi_cz + 1), grp, (lx + dy) % 4)
			prev_cz = curve_z

		# Low shattered starboard (front) bilge wall — split wide open at midship (x = 46..82) to showcase the treasure hold!
		var front_z := zc + half_b
		var front_h := 11 if (lx < 44 or lx > 82) else 4
		for dy in range(0, front_h):
			var ly := maxi(2, keel_y - 2 + dy)
			st.fill_box_g(Vector3i(lx, ly, front_z - 1), Vector3i(lx, ly, front_z), &"wreck_oak", (lx + dy) % 3)

		# Dramatic Exposed Curved Broken Hull Ribs arching upward every 6 voxels!
		if (lx - 24) % 6 == 0 and lx >= 26 and lx <= 90:
			var rib_h := 28 if lx < 58 else 22
			var r_prev_z := rear_z
			for dy in range(0, rib_h):
				var yf := float(dy) / float(rib_h)
				var cz_r := rear_z + int(round(yf * 5.0))
				st.fill_box_g(Vector3i(lx, keel_y + 2 + dy, mini(r_prev_z, cz_r)), Vector3i(lx + 1, keel_y + 2 + dy, maxi(r_prev_z, cz_r) + 2), &"oak", 2)
				r_prev_z = cz_r
			# Front curved jagged rib stumps framing the open treasure hold!
			var front_rib_h := 15 if (lx < 46 or lx > 80) else 9
			var f_prev_z := front_z
			for dy in range(0, front_rib_h):
				var yf := float(dy) / 16.0
				var cz_f := front_z - int(round(yf * 3.0))
				st.fill_box_g(Vector3i(lx, maxi(2, keel_y - 2 + dy), mini(f_prev_z, cz_f) - 1), Vector3i(lx + 1, maxi(2, keel_y - 2 + dy), maxi(f_prev_z, cz_f)), &"oak", 1)
				f_prev_z = cz_f

	# Carved Elevated Carrack Sterncastle Gallery (grounded down to seabed y = 0 -> 0 floaters!) + Admiralty Banner Plaque!
	st.fill_box_g(Vector3i(18, 0, 30), Vector3i(34, 42, 33), &"wreck_oak", 0)
	st.fill_box_g(Vector3i(18, 0, 30), Vector3i(21, 44, 60), &"wreck_oak", 1)
	st.fill_box_g(Vector3i(18, 43, 30), Vector3i(36, 44, 60), &"doak", 0)
	st.fill_box_g(Vector3i(20, 44, 31), Vector3i(35, 45, 33), &"gold", 3)  # tarnished gilt transom rail
	# Stern gallery broken windows
	for wz: int in [36, 44, 52]:
		st.fill_box_g(Vector3i(19, 28, wz), Vector3i(21, 36, wz + 4), &"abyss_water", 1)
		st.fill_box_g(Vector3i(18, 27, wz - 1), Vector3i(21, 28, wz + 5), &"brass", 3)
	# Sunken Heraldic Banner draped over the intact sterncastle bulkhead (100% RoT!)
	_stamp_heraldry_wall_banner(st, 23, 41, 33, Vector3i(0, 0, 1), arms, 15, 18)

	# Snapped Mainmast stump stepped in keel + fallen splintered spar resting on the eastern reef!
	st.tube_g(Vector3(50.0, 12.0, 44.0), Vector3(53.0, 44.0, 42.0), 2.1, 1.5, &"wreck_oak")
	st.fill_box_g(Vector3i(49, 36, 38), Vector3i(57, 38, 46), &"doak", 0)  # Tilted crow's nest!
	# Fallen broken upper mast section resting diagonally from midship down onto the reef!
	st.tube_g(Vector3(53.0, 26.0, 43.0), Vector3(92.0, 14.0, 32.0), 1.4, 1.0, &"wreck_oak")

	# 3) HERO FOCAL POINT: Burst Iron-Bound Bullion Chest Spilling Gleaming Gold Bars & Doubloons!
	var ch_x := 62
	var ch_z := 58
	var ch_y := 8
	# Grounded sand mound under spilled treasure chest
	st.fill_box_g(Vector3i(ch_x - 10, 0, ch_z - 8), Vector3i(ch_x + 12, ch_y - 1, ch_z + 18), &"seabed_sand", 0)
	# Splintered dark-oak iron-strapped chest base & propped-open lid
	st.fill_box_g(Vector3i(ch_x - 7, ch_y, ch_z - 5), Vector3i(ch_x + 7, ch_y + 7, ch_z + 5), &"doak", 0)
	st.fill_box_g(Vector3i(ch_x - 7, ch_y + 2, ch_z - 5), Vector3i(ch_x + 7, ch_y + 2, ch_z + 5), &"iron", 0)
	st.fill_box_g(Vector3i(ch_x - 7, ch_y + 6, ch_z - 5), Vector3i(ch_x + 7, ch_y + 6, ch_z + 5), &"iron", 1)
	# Open thrown-back chest lid behind the gold!
	st.fill_box_g(Vector3i(ch_x - 7, ch_y + 7, ch_z - 6), Vector3i(ch_x + 7, ch_y + 14, ch_z - 4), &"doak", 1)
	st.fill_box_g(Vector3i(ch_x - 5, ch_y + 8, ch_z - 6), Vector3i(ch_x - 4, ch_y + 14, ch_z - 4), &"iron", 0)
	st.fill_box_g(Vector3i(ch_x + 4, ch_y + 8, ch_z - 6), Vector3i(ch_x + 5, ch_y + 14, ch_z - 4), &"iron", 0)

	# Heaped gleaming Spanish-Style Gold Bullion Bars brimming out of the chest & cascading onto the reef sand!
	st.fill_box_g(Vector3i(ch_x - 6, ch_y + 4, ch_z - 4), Vector3i(ch_x + 6, ch_y + 10, ch_z + 4), &"gold", 1)
	# Distinct stacked gold bullion ingots spilling forward!
	for ingot_p: Vector3i in [
		Vector3i(ch_x - 4, ch_y + 11, ch_z - 1), Vector3i(ch_x + 1, ch_y + 11, ch_z),
		Vector3i(ch_x - 3, ch_y + 6, ch_z + 6), Vector3i(ch_x + 2, ch_y + 5, ch_z + 7),
		Vector3i(ch_x - 6, ch_y + 2, ch_z + 10), Vector3i(ch_x, ch_y + 2, ch_z + 12),
		Vector3i(ch_x + 5, ch_y + 2, ch_z + 11), Vector3i(ch_x - 2, ch_y + 1, ch_z + 16),
	]:
		st.fill_box_g(Vector3i(ingot_p.x, 1, ingot_p.z), ingot_p + Vector3i(3, 1, 2), &"gold", 1)
		st.put_g(ingot_p.x + 1, ingot_p.y + 1, ingot_p.z + 1, &"gold_glint", 0)
	# Scattered sparkling gold doubloons & chalice glints across the foreground sand
	for db: Vector3i in [
		Vector3i(54, 4, 72), Vector3i(58, 4, 76), Vector3i(64, 4, 78),
		Vector3i(69, 4, 74), Vector3i(73, 4, 70), Vector3i(61, 4, 82),
	]:
		st.fill_box_g(Vector3i(db.x, 0, db.z), db, &"seabed_sand", 0)
		st.put_g(db.x, db.y + 1, db.z, &"gold", 2)
		st.put_g(db.x + 1, db.y + 1, db.z, &"gold_glint", 1)
	# Underwater golden sunbeam focus OmniLight illuminating the bursting bullion chest!
	st.add_light(Vector3(st.wp(ch_x, ch_y + 15, ch_z + 6)) + Vector3(0.5, 0.5, 0.5), &"GOLD", 2.4, 11.5)

	# 4) Encrusted Verdigris Bronze Ship-Cannons (3 dramatic culverin barrels grounded on seabed/hold!)
	st.fill_box_g(Vector3i(38, 0, 72), Vector3i(56, 6, 76), &"seabed_sand", 0)
	_build_bronze_culverin(st, 38, 7, 74, 18, true)
	st.fill_box_g(Vector3i(76, 0, 76), Vector3i(80, 4, 93), &"seabed_sand", 1)
	_build_bronze_culverin(st, 78, 5, 76, 17, false)
	st.fill_box_g(Vector3i(42, 0, 50), Vector3i(58, 12, 54), &"wreck_oak", 1)
	_build_bronze_culverin(st, 42, 13, 52, 16, true)

	# 5) Cluster of Ribbed Terracotta Amphorae & Iron Fluke Ship's Anchor
	for amp: Array in [[88, 4, 68, 9], [95, 4, 74, 8], [101, 4, 64, 9], [84, 5, 86, 7]]:
		_build_terracotta_amphora(st, int(amp[0]), int(amp[1]), int(amp[2]), int(amp[3]))
	# Giant encrusted iron fluke anchor leaning against eastern reef rock (grounded cleanly down to y = 0!)
	st.fill_box_g(Vector3i(102, 0, 42), Vector3i(106, 9, 46), &"reef_rock", 0)
	st.tube_g(Vector3(104.0, 8.0, 44.0), Vector3(112.0, 26.0, 40.0), 1.3, 1.1, &"iron")
	st.tube_g(Vector3(98.0, 12.0, 48.0), Vector3(110.0, 8.0, 40.0), 1.1, 1.1, &"iron")
	st.tube_g(Vector3(107.0, 23.0, 38.0), Vector3(116.0, 24.0, 45.0), 0.9, 0.9, &"wreck_oak")  # wooden anchor stock

	# 6) Tall Undulating Emerald Kelp Fronds & Bright Coral Heads framing the reef!
	var kelp_sites := [
		[10, 76, 36], [16, 86, 30], [24, 94, 24], [8, 50, 38],
		[114, 74, 34], [118, 58, 38], [108, 88, 28], [96, 94, 22],
		[34, 16, 36], [76, 14, 40], [98, 18, 34],
	]
	for ks: Array in kelp_sites:
		_build_kelp_frond(st, int(ks[0]), int(ks[1]), int(ks[2]))
	for cr: Array in [
		[22, 78, &"coral_rose", 5], [30, 88, &"coral_ochre", 4],
		[104, 82, &"coral_rose", 5], [90, 92, &"coral_ochre", 4], [14, 64, &"coral_ochre", 5],
	]:
		_build_coral_cluster(st, int(cr[0]), int(cr[1]), cr[2] as StringName, int(cr[3]))

	st.door_world_pos = st.wp(ch_x, ch_y + 1, ch_z + 18)
	st.walk_start_world = st.wp(48, 5, 92)
	st.walk_target_world = st.wp(80, 5, 92)
	st.walk_waypoints_world = [st.wp(48, 5, 92), st.wp(64, 5, 86), st.wp(80, 5, 92)]
	st.anchors = {
		"bullion_chest": st.wp(ch_x, ch_y + 8, ch_z),
		"sterncastle": st.wp(26, 26, 44),
		"bronze_cannon": st.wp(46, 8, 74),
		"amphora_cluster": st.wp(94, 7, 70),
	}
	st.interactables = [
		{"id": &"sunken_bullion_chest", "kind": &"bullion_hold_cache", "world_pos": st.wp(ch_x, ch_y + 8, ch_z), "stand_pos": st.wp(ch_x, 5, ch_z + 18)},
		{"id": &"bronze_culverin_lift", "kind": &"sunken_cannon_sling", "world_pos": st.wp(46, 8, 74), "stand_pos": st.wp(46, 5, 84)},
	]


# ===================================================================== 3. admiralty_receiver_of_wreck_warehouse

static func _build_admiralty_receiver_of_wreck_warehouse(st: _SalvageBuildState) -> void:
	var arms: Dictionary = st.plan["arms"]
	st.fill_harbour_and_quay_pad(82)

	# 1) Sunlit Azure Harbour Water Strip in Front (z = 82..107)
	for lz in range(82, st.lot.z):
		for lx in range(0, st.lot.x):
			if lz <= 84:
				st.put_g(lx, 0, lz, &"sea_foam", (lx + lz) % 3)
			elif (lx * 5 + lz * 3) % 17 == 0:
				st.put_g(lx, 0, lz, &"water_glint", (lx + lz) % 3)
			else:
				st.put_g(lx, 0, lz, &"harbour_water", (lx / 3 + lz / 2) % 4)

	# 2) Dressed-Stone Harbour Quay & Cobbled Customs Courtyard (z = 0..81, y = 0..8)
	var quay_y := 8
	for lz in range(0, 82):
		for lx in range(0, st.lot.x):
			for ly in range(0, quay_y + 1):
				if ly == quay_y:
					var edge := (lz >= 79 or lx <= 2 or lx >= st.lot.x - 3)
					st.put_g(lx, ly, lz, &"ashlar" if edge else &"cobble")
				else:
					var joint := (ly % 3 == 0) or ((lx + lz + (ly / 3) * 4) % 9 == 0)
					st.put_g(lx, ly, lz, &"dstone" if joint else &"ashlar")

	# Tarred timber harbour fender pilings & wrought-iron mooring bollards along quay edge
	for px: int in [10, 32, 60, 88, 108]:
		st.fill_box_g(Vector3i(px, 0, 82), Vector3i(px + 2, quay_y + 3, 84), &"tarred_oak", 0)
		st.fill_box_g(Vector3i(px, quay_y + 3, 82), Vector3i(px + 2, quay_y + 3, 84), &"iron", 0)
	for bx: int in [16, 46, 100]:
		st.fill_box_g(Vector3i(bx - 1, quay_y + 1, 76), Vector3i(bx + 3, quay_y + 2, 80), &"rope", 0)
		st.fill_box_g(Vector3i(bx, quay_y + 1, 77), Vector3i(bx + 2, quay_y + 4, 79), &"iron", 0)
		st.fill_box_g(Vector3i(bx - 1, quay_y + 3, 77), Vector3i(bx + 3, quay_y + 3, 79), &"iron", 1)

	# 3) Stone Admiralty Receiver-of-Wreck Storehouse (x = 14..106, z = 8..48, wall_h = 32)
	var x0 := 14
	var x1 := 106
	var z0 := 8
	var z1 := 48
	var wall_h := 32
	# Solid interior cobble & timber storehouse floor
	st.fill_box_g(Vector3i(x0, quay_y, z0), Vector3i(x1, quay_y, z1), &"plank", 0)

	# Dressed ashlar masonry walls with corner quoins, arched windows & wide Arched Timber Loading Doors!
	for ly in range(quay_y + 1, quay_y + wall_h + 1):
		var rel_y := ly - quay_y
		var course_off := (rel_y / 3) % 2
		# Back & Side walls
		for lx in range(x0, x1 + 1):
			var quoin := (lx <= x0 + 3 or lx >= x1 - 3) and ((rel_y / 3) % 2 == 0)
			st.fill_box_g(Vector3i(lx, ly, z0), Vector3i(lx, ly, z0 + 2), &"dstone" if quoin else &"ashlar", (lx + ly) % 4)
		for lz in range(z0, z1 + 1):
			var quoin := (lz <= z0 + 3 or lz >= z1 - 3) and ((rel_y / 3) % 2 == 0)
			st.fill_box_g(Vector3i(x0, ly, lz), Vector3i(x0 + 2, ly, lz), &"dstone" if quoin else &"ashlar", (lz + ly) % 4)
			st.fill_box_g(Vector3i(x1 - 2, ly, lz), Vector3i(x1, ly, lz), &"dstone" if quoin else &"ashlar", (lz + ly) % 4)

		# Front harbour facade (z = z1 - 2..z1): wide central Arched Loading Doorway (x = 46..74, rel_y = 1..20) + upper loft door!
		for lx in range(x0, x1 + 1):
			var in_arch := false
			if lx >= 46 and lx <= 74 and rel_y <= 21:
				if rel_y <= 14:
					in_arch = true
				else:
					var adx := float(lx - 60) / 14.0
					var ady := float(rel_y - 14) / 7.0
					if adx * adx + ady * ady <= 1.0:
						in_arch = true
			var in_loft := (lx >= 53 and lx <= 67 and rel_y >= 24 and rel_y <= 31)
			var in_win := ((lx >= 24 and lx <= 36) or (lx >= 84 and lx <= 96)) and (rel_y >= 12 and rel_y <= 22)
			if in_arch:
				continue
			if in_loft:
				if lx == 53 or lx == 67 or rel_y == 24 or rel_y == 31:
					st.fill_box_g(Vector3i(lx, ly, z1 - 2), Vector3i(lx, ly, z1), &"doak", 0)
				else:
					st.put_g(lx, ly, z1 - 2, &"oak", 1)
				continue
			if in_win:
				if (lx % 4 == 0) or (rel_y % 5 == 0):
					st.put_g(lx, ly, z1 - 1, &"iron", 0)
				else:
					st.put_g(lx, ly, z1 - 1, &"lantern_warm", 0)
				continue
			var is_arch_ring := (lx >= 44 and lx <= 76 and rel_y <= 23 and rel_y >= 13)
			var quoin := (lx <= x0 + 3 or lx >= x1 - 3) and (course_off == 0)
			st.fill_box_g(Vector3i(lx, ly, z1 - 2), Vector3i(lx, ly, z1), &"dstone" if (quoin or is_arch_ring) else &"ashlar", (lx + ly) % 4)

	# Heavy Arched Oak Double Loading Doors swung open outward flanking the stone doorway!
	st.fill_box_g(Vector3i(43, quay_y + 1, z1 + 1), Vector3i(45, quay_y + 17, z1 + 10), &"oak", 0)
	st.fill_box_g(Vector3i(43, quay_y + 5, z1 + 1), Vector3i(45, quay_y + 6, z1 + 10), &"iron", 1)
	st.fill_box_g(Vector3i(43, quay_y + 13, z1 + 1), Vector3i(45, quay_y + 14, z1 + 10), &"iron", 1)
	st.fill_box_g(Vector3i(75, quay_y + 1, z1 + 1), Vector3i(77, quay_y + 17, z1 + 10), &"oak", 0)
	st.fill_box_g(Vector3i(75, quay_y + 5, z1 + 1), Vector3i(77, quay_y + 6, z1 + 10), &"iron", 1)
	st.fill_box_g(Vector3i(75, quay_y + 13, z1 + 1), Vector3i(77, quay_y + 14, z1 + 10), &"iron", 1)
	# Visible stacked bullion crates & amphorae inside the open doorway!
	st.fill_box_g(Vector3i(50, quay_y + 1, z1 - 14), Vector3i(70, quay_y + 7, z1 - 6), &"oak", 1)
	st.fill_box_g(Vector3i(53, quay_y + 8, z1 - 12), Vector3i(67, quay_y + 11, z1 - 8), &"gold", 1)

	# Peaked Slate Gable Roof + Projecting Loft Hoist Beam!
	var roof_y := quay_y + wall_h + 1
	var peak_z := (z0 + z1) / 2
	for dz_step in range(0, 23):
		var ly := roof_y + dz_step
		var fz := z1 + 2 - dz_step
		var bz := z0 - 2 + dz_step
		if bz > fz:
			break
		# Front & back slate roof slopes + gable stone end walls!
		st.fill_box_g(Vector3i(x0 - 2, ly, fz - 1), Vector3i(x1 + 2, ly, fz), &"slate", (dz_step % 4))
		st.fill_box_g(Vector3i(x0 - 2, ly, bz), Vector3i(x1 + 2, ly, bz + 1), &"slate", (dz_step % 4))
		st.fill_box_g(Vector3i(x0, ly, bz + 1), Vector3i(x0 + 2, ly, fz - 1), &"ashlar", dz_step % 3)
		st.fill_box_g(Vector3i(x1 - 2, ly, bz + 1), Vector3i(x1, ly, fz - 1), &"ashlar", dz_step % 3)
	st.fill_box_g(Vector3i(x0 - 2, roof_y + 22, peak_z - 1), Vector3i(x1 + 2, roof_y + 23, peak_z + 1), &"dstone", 0)
	# Projecting oak warehouse hoist crane beam over central loading door!
	st.fill_box_g(Vector3i(59, roof_y + 4, z1 - 4), Vector3i(61, roof_y + 6, z1 + 12), &"doak", 0)
	st.line6_g(Vector3i(60, roof_y + 4, z1 + 11), Vector3i(60, quay_y + 24, z1 + 11), &"rope", 0)
	st.fill_box_g(Vector3i(58, quay_y + 21, z1 + 9), Vector3i(62, quay_y + 24, z1 + 13), &"iron", 1)

	# 4) HERO PROP 1: Heavy Forged-Iron Assay Balance Scale Weighing Salvaged Gold Bullion! (Center Courtyard x=48..72, z=60..72)
	var sc_x := 60
	var sc_z := 66
	st.fill_box_g(Vector3i(sc_x - 5, quay_y + 1, sc_z - 4), Vector3i(sc_x + 5, quay_y + 4, sc_z + 4), &"dstone", 0)
	st.fill_box_g(Vector3i(sc_x - 1, quay_y + 5, sc_z - 1), Vector3i(sc_x + 1, quay_y + 22, sc_z + 1), &"iron", 0)
	# Brass balance fulcrum & wide horizontal iron cross-beam (x = 49..71, y = quay_y + 20)
	st.fill_box_g(Vector3i(sc_x - 11, quay_y + 20, sc_z), Vector3i(sc_x + 11, quay_y + 21, sc_z), &"iron", 1)
	st.fill_box_g(Vector3i(sc_x - 1, quay_y + 22, sc_z - 1), Vector3i(sc_x + 1, quay_y + 24, sc_z + 1), &"brass", 1)
	# Left hanging brass scale pan loaded with gleaming Salvaged Gold Ingots!
	st.line6_g(Vector3i(sc_x - 10, quay_y + 20, sc_z), Vector3i(sc_x - 10, quay_y + 11, sc_z), &"iron", 2)
	st.fill_box_g(Vector3i(sc_x - 14, quay_y + 10, sc_z - 3), Vector3i(sc_x - 6, quay_y + 11, sc_z + 3), &"brass", 1)
	st.fill_box_g(Vector3i(sc_x - 13, quay_y + 12, sc_z - 2), Vector3i(sc_x - 7, quay_y + 14, sc_z + 2), &"gold", 1)
	st.put_g(sc_x - 10, quay_y + 15, sc_z, &"gold_glint", 0)
	# Right hanging brass scale pan holding calibrated brass Royal Mint assay weights!
	st.line6_g(Vector3i(sc_x + 10, quay_y + 20, sc_z), Vector3i(sc_x + 10, quay_y + 11, sc_z), &"iron", 2)
	st.fill_box_g(Vector3i(sc_x + 6, quay_y + 10, sc_z - 3), Vector3i(sc_x + 14, quay_y + 11, sc_z + 3), &"brass", 1)
	st.fill_box_g(Vector3i(sc_x + 8, quay_y + 12, sc_z - 1), Vector3i(sc_x + 12, quay_y + 14, sc_z + 1), &"iron", 0)
	st.fill_box_g(Vector3i(sc_x + 9, quay_y + 15, sc_z), Vector3i(sc_x + 11, quay_y + 15, sc_z), &"brass", 2)

	# 5) HERO PROP 2: Stacked Verdigris Bronze Naval Cannon Barrels on Timber Skids! (East Quay x = 80..108, z = 58..75)
	st.fill_box_g(Vector3i(82, quay_y + 1, 60), Vector3i(106, quay_y + 2, 72), &"doak", 0)
	_build_bronze_culverin(st, 84, quay_y + 3, 63, 20, true)
	_build_bronze_culverin(st, 84, quay_y + 3, 69, 20, true)
	# Heavy oak cross-cradle beams supporting the upper tier cannon cleanly!
	st.fill_box_g(Vector3i(87, quay_y + 3, 64), Vector3i(89, quay_y + 6, 68), &"doak", 1)
	st.fill_box_g(Vector3i(99, quay_y + 3, 64), Vector3i(101, quay_y + 6, 68), &"doak", 1)
	_build_bronze_culverin(st, 85, quay_y + 7, 66, 18, true)

	# 6) HERO PROP 3: Clerk's Crown Moiety Ledger Desk with Wax-Sealed Parchments! (West Quay x = 22..42, z = 58..70)
	for lx_l: int in [24, 38]:
		for lz_l: int in [60, 68]:
			st.fill_box_g(Vector3i(lx_l, quay_y + 1, lz_l), Vector3i(lx_l + 1, quay_y + 6, lz_l + 1), &"doak", 0)
	st.fill_box_g(Vector3i(23, quay_y + 7, 59), Vector3i(40, quay_y + 8, 70), &"oak", 0)
	st.fill_box_g(Vector3i(25, quay_y + 9, 60), Vector3i(38, quay_y + 9, 69), &"navy_cloth", 0)  # §3.4 Matte cloth runner!
	# Open Crown Moiety Ledger parchment & crimson wax seals!
	st.fill_box_g(Vector3i(27, quay_y + 10, 62), Vector3i(35, quay_y + 10, 67), &"parchment", 0)
	st.put_g(34, quay_y + 11, 66, &"wax_crimson", 1)
	st.put_g(29, quay_y + 11, 64, &"wax_crimson", 0)
	# Stack of assayed gold coins on clerk's tally tray
	st.fill_box_g(Vector3i(36, quay_y + 10, 62), Vector3i(38, quay_y + 11, 64), &"gold", 1)

	# 7) Tall Admiralty Flagstaff Flying 100% RoT HeraldryGenerator Flag (§3.4 Matte!) + Wall Banner + Harbour Lanterns
	st.fill_box_g(Vector3i(12, quay_y + 1, 66), Vector3i(14, quay_y + 52, 68), &"oak", 0)
	st.fill_box_g(Vector3i(12, quay_y + 53, 66), Vector3i(14, quay_y + 54, 68), &"gold", 1)
	_stamp_heraldry_flag_on_staff(st, 15, quay_y + 51, 67, Vector3i(1, 0, 0), arms, 24, 17)
	# Flanking facade wall banner on East stone pier
	_stamp_heraldry_wall_banner(st, 82, quay_y + 28, z1, Vector3i(0, 0, 1), arms, 16, 20)

	# Warm Harbour Lantern Posts flanking the customs entrance
	for lx_p: int in [40, 79]:
		st.fill_box_g(Vector3i(lx_p, quay_y + 1, 74), Vector3i(lx_p + 1, quay_y + 15, 75), &"iron", 0)
		st.fill_box_g(Vector3i(lx_p, quay_y + 16, 74), Vector3i(lx_p + 1, quay_y + 18, 75), &"lantern_warm", 0)
		st.fill_box_g(Vector3i(lx_p - 1, quay_y + 19, 73), Vector3i(lx_p + 2, quay_y + 19, 76), &"iron", 0)
		st.add_light(Vector3(st.wp(lx_p, quay_y + 17, 74)) + Vector3(0.5, 0.5, 0.5), &"LAMP", 2.1, 10.5)

	st.door_world_pos = st.wp(60, quay_y + 1, z1 + 2)
	st.walk_start_world = st.wp(20, quay_y + 1, 74)
	st.walk_target_world = st.wp(98, quay_y + 1, 74)
	st.walk_waypoints_world = [st.wp(20, quay_y + 1, 74), st.wp(60, quay_y + 1, 74), st.wp(98, quay_y + 1, 74)]
	st.anchors = {
		"assay_balance": st.wp(sc_x, quay_y + 12, sc_z),
		"cannon_skid": st.wp(94, quay_y + 6, 66),
		"moiety_desk": st.wp(31, quay_y + 10, 64),
		"admiralty_flag": st.wp(13, quay_y + 50, 67),
	}
	st.interactables = [
		{"id": &"receiver_assay_scale", "kind": &"admiralty_moiety_scale", "world_pos": st.wp(sc_x, quay_y + 12, sc_z), "stand_pos": st.wp(sc_x, quay_y + 1, 74)},
		{"id": &"moiety_ledger_desk", "kind": &"receiver_of_wreck_desk", "world_pos": st.wp(31, quay_y + 10, 64), "stand_pos": st.wp(31, quay_y + 1, 73)},
	]


# ===================================================================== 4. pearl_divers_lagoon_sorting_wharf

static func _build_pearl_divers_lagoon_sorting_wharf(st: _SalvageBuildState) -> void:
	var arms: Dictionary = st.plan["arms"]
	st.fill_water_pad(&"lagoon_water", &"lagoon_sand")

	# 1) Shallow Sun-Warmed Turquoise Lagoon Water over Visible Pale Coral Sandbanks!
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			var shoal_d := Vector2(float(lx - 26), float(lz - 18)).length()
			if shoal_d < 22.0:
				# Gentle sun-warmed pale coral beach shoal behind pier (y = 0..3)
				var sh := clampi(int(round((22.0 - shoal_d) * 0.16)), 0, 3)
				for sy in range(0, sh + 1):
					st.put_g(lx, sy, lz, &"lagoon_sand", (lx + lz) % 4)
			else:
				var gl := (lx * 5 + lz * 7) % 21
				if shoal_d < 25.0:
					st.put_g(lx, 0, lz, &"sea_foam", (lx + lz) % 3)
				elif gl == 0 or gl == 11:
					st.put_g(lx, 0, lz, &"water_glint", (lx + lz) % 3)
				else:
					st.put_g(lx, 0, lz, &"lagoon_water", (lx / 3 + lz / 2) % 4)

	# Submerged coral & oyster shoals glistening in the foreground shallows!
	for oc: Array in [[24, 88, &"coral_rose", 3], [44, 94, &"coral_ochre", 3], [62, 90, &"oyster_outer", 3]]:
		_build_coral_cluster(st, int(oc[0]), int(oc[1]), oc[2] as StringName, int(oc[3]))

	# 2) Stilted Bleached-Oak Lagoon Sorting Pier (x = 14..104, z = 14..74, deck y = 10) + Water Steps!
	var pier_y := 10
	for px in range(16, 104, 14):
		for pz in range(16, 74, 14):
			st.fill_box_g(Vector3i(px, 0, pz), Vector3i(px + 2, pier_y - 1, pz + 2), &"tarred_oak", 0)
			st.fill_box_g(Vector3i(px, 0, pz), Vector3i(px + 2, 2, pz + 2), &"barnacle_crust", 1)
	# Longitudinal deck stringers & bleached sun-warmed pier planking!
	st.fill_box_g(Vector3i(14, pier_y - 1, 14), Vector3i(104, pier_y - 1, 74), &"oak", 1)
	for lz in range(14, 75):
		for lx in range(14, 105):
			var seam := (lx % 5 == 0)
			st.put_g(lx, pier_y, lz, &"oak" if seam else &"bleached_oak", (lx / 5 + lz / 3) % 4)

	# Timber diving steps descending cleanly from pier edge down into turquoise water (x = 80..96, z = 75..86)
	for step_i in 5:
		var sy := pier_y - 2 - step_i * 2
		var sz := 75 + step_i * 2
		st.fill_box_g(Vector3i(80, 0, sz), Vector3i(96, maxi(0, sy), sz + 2), &"bleached_oak" if step_i < 4 else &"tarred_oak", 0)

	# 3) Striped Cream-and-Azure Sun Awning (STYLE_RULES §3.4 Matte!) over the Pearl Sorting Deck!
	# Supported cleanly by 6 oak corner & mid posts (x = 18..76, z = 18..58, height y = 11..38)
	for ax: int in [18, 47, 75]:
		st.fill_box_g(Vector3i(ax, pier_y + 1, 18), Vector3i(ax + 1, pier_y + 28, 19), &"oak", 0)
		st.fill_box_g(Vector3i(ax, pier_y + 1, 56), Vector3i(ax + 1, pier_y + 23, 57), &"oak", 0)
	# Sloped canopy beams & alternating matte canvas + azure stripes (strictly 6-connected!)
	var prev_ay := pier_y + 28
	for lz in range(17, 60):
		var t_s := float(lz - 17) / 42.0
		var ay := pier_y + 28 - int(round(t_s * 5.0))
		for lx in range(17, 78):
			var stripe_blue := ((lx / 6) % 2 == 1)
			var grp: StringName = &"sail_blue" if stripe_blue else &"canvas"
			st.put_g(lx, ay, lz, grp, (lx + lz) % 3)
			if ay != prev_ay:
				st.put_g(lx, prev_ay, lz, grp, (lx + lz) % 3)
			if lz == 17 or lz == 59:
				# Scalloped matte valance fringe along eaves
				if (lx % 4) < 3:
					st.put_g(lx, ay - 1, lz, grp, 0)
			if lx == 18 or lx == 47 or lx == 75:
				st.put_g(lx, ay - 1, lz, &"oak", 1)
		prev_ay = ay

	# 4) HERO PROP 1: Matte Crimson Velvet Pearl Grading Table + Orient Pearl Strands & Brass Sieves! (x = 28..64, z = 32..50)
	for tx: int in [30, 60]:
		for tz: int in [34, 48]:
			st.fill_box_g(Vector3i(tx, pier_y + 1, tz), Vector3i(tx + 1, pier_y + 6, tz + 1), &"doak", 0)
	st.fill_box_g(Vector3i(29, pier_y + 7, 33), Vector3i(62, pier_y + 8, 50), &"oak", 0)
	# Matte crimson velvet grading cloth (§3.4 Matte!)
	st.fill_box_g(Vector3i(31, pier_y + 9, 34), Vector3i(60, pier_y + 9, 49), &"velvet_crimson", 0)
	st.fill_box_g(Vector3i(31, pier_y + 8, 50), Vector3i(60, pier_y + 8, 50), &"velvet_crimson", 2)
	# Luminous graded Royal Orient Pearl Strands & individual nacre pearls!
	for px in range(34, 47):
		var pz := 40 + int(round(sin(float(px - 34) * 0.5) * 3.0))
		st.put_g(px, pier_y + 10, pz, &"orient_pearl", px % 3)
	for px in range(36, 48, 2):
		st.put_g(px, pier_y + 10, 46, &"nacre_pearl", px % 4)
	# Nested Brass Pearl-Grading Sieve Gauges!
	for sieve_c: Array in [[52, 39, 3], [56, 45, 2]]:
		var sx := int(sieve_c[0])
		var sz := int(sieve_c[1])
		var sr := int(sieve_c[2])
		for dz in range(-sr, sr + 1):
			for dx in range(-sr, sr + 1):
				var d := sqrt(float(dx * dx + dz * dz))
				if d <= float(sr) + 0.3 and d >= float(sr) - 0.9:
					st.fill_box_g(Vector3i(sx + dx, pier_y + 10, sz + dz), Vector3i(sx + dx, pier_y + 11, sz + dz), &"brass", 1)
				elif d < float(sr) - 0.9:
					st.put_g(sx + dx, pier_y + 10, sz + dz, &"orient_pearl" if ((dx + dz) % 2 == 0) else &"brass", 2)

	# 5) HERO PROP 2: Abundant Mounds of Opened Iridescent Mother-of-Pearl Oyster Shells! (x = 18..40, z = 54..70 & x = 54..72, z = 58..70)
	for mound: Array in [[28, 63, 9, 6], [62, 65, 7, 5]]:
		var mx := int(mound[0])
		var mz := int(mound[1])
		var mr := int(mound[2])
		var mh := int(mound[3])
		for ly in range(pier_y + 1, pier_y + 1 + mh):
			var r_cur := float(mr) * (1.0 - float(ly - pier_y - 1) / float(mh + 1))
			var ir := int(ceil(r_cur))
			for dz in range(-ir, ir + 1):
				for dx in range(-ir, ir + 1):
					if float(dx * dx + dz * dz) <= r_cur * r_cur:
						var is_nacre := ((dx * 3 + dz * 5 + ly * 7) % 3 != 0)
						st.put_g(mx + dx, ly, mz + dz, &"nacre_pearl" if is_nacre else &"oyster_outer", (dx + ly + dz) % 4)
	# Woven wicker pearl-sorting baskets overflowing with shells beside mounds
	for bk: Vector3i in [Vector3i(42, pier_y + 1, 61), Vector3i(49, pier_y + 1, 65)]:
		st.fill_box_g(bk, bk + Vector3i(5, 4, 5), &"wicker", 0)
		st.fill_box_g(bk + Vector3i(1, 5, 1), bk + Vector3i(4, 5, 4), &"nacre_pearl", 1)

	# 6) HERO PROP 3: Weighted Limestone Diving-Sinker Stones & Wicker Basket Rack! (East Pier x = 80..100, z = 22..56)
	st.fill_box_g(Vector3i(82, pier_y + 1, 24), Vector3i(84, pier_y + 16, 26), &"doak", 0)
	st.fill_box_g(Vector3i(96, pier_y + 1, 24), Vector3i(98, pier_y + 16, 26), &"doak", 0)
	st.fill_box_g(Vector3i(82, pier_y + 15, 24), Vector3i(98, pier_y + 16, 26), &"oak", 0)
	st.fill_box_g(Vector3i(82, pier_y + 8, 24), Vector3i(98, pier_y + 9, 26), &"oak", 1)
	# Hanging wicker dive-baskets on rack
	for bx_o: int in [85, 92]:
		st.fill_box_g(Vector3i(bx_o, pier_y + 10, 23), Vector3i(bx_o + 4, pier_y + 14, 27), &"wicker", 1)
	# Heavy pierced limestone diving-sinker stones & coiled hemp dive-ropes on pier deck!
	for sk_z: int in [34, 42, 50]:
		st.fill_box_g(Vector3i(86, pier_y + 1, sk_z), Vector3i(92, pier_y + 5, sk_z + 4), &"sinker_stone", sk_z % 3)
		st.fill_box_g(Vector3i(88, pier_y + 6, sk_z + 1), Vector3i(90, pier_y + 7, sk_z + 3), &"rope", 0)
		st.fill_box_g(Vector3i(94, pier_y + 1, sk_z), Vector3i(98, pier_y + 2, sk_z + 4), &"rope", 1)

	# 7) Moored Outrigger Pearl-Diver Skiff in Turquoise Shallows + Heraldic Guild Pennant!
	for lx in range(74, 108):
		var u := float(lx - 74) / 33.0
		var bw := clampi(int(round(2.0 + 4.5 * sin(u * PI))), 1, 7)
		for dz in range(-bw, bw + 1):
			var rim := (absi(dz) == bw)
			st.fill_box_g(Vector3i(lx, 0, 92 + dz), Vector3i(lx, 4 if rim else 2, 92 + dz), &"oak" if rim else &"bleached_oak", 0)
	# Mooring line to pier steps
	st.line6_g(Vector3i(84, 4, 88), Vector3i(84, 5, 84), &"rope", 0)

	# Pier corner guild pennant (100% RoT HeraldryGenerator §3.4 Matte!) + warm sunset pier lantern
	st.fill_box_g(Vector3i(15, pier_y + 1, 68), Vector3i(17, pier_y + 34, 70), &"oak", 0)
	st.fill_box_g(Vector3i(15, pier_y + 35, 68), Vector3i(17, pier_y + 36, 70), &"gold", 1)
	_stamp_heraldry_flag_on_staff(st, 18, pier_y + 33, 69, Vector3i(1, 0, 0), arms, 18, 12)
	st.fill_box_g(Vector3i(76, pier_y + 1, 70), Vector3i(77, pier_y + 13, 71), &"iron", 0)
	st.fill_box_g(Vector3i(76, pier_y + 14, 70), Vector3i(77, pier_y + 16, 71), &"lantern_warm", 0)
	st.add_light(Vector3(st.wp(76, pier_y + 15, 70)) + Vector3(0.5, 0.5, 0.5), &"LAMP", 1.8, 10.0)

	st.door_world_pos = st.wp(88, pier_y + 1, 74)
	st.walk_start_world = st.wp(24, pier_y + 1, 52)
	st.walk_target_world = st.wp(88, pier_y + 1, 62)
	st.walk_waypoints_world = [st.wp(24, pier_y + 1, 52), st.wp(56, pier_y + 1, 54), st.wp(88, pier_y + 1, 62)]
	st.anchors = {
		"pearl_grading_table": st.wp(46, pier_y + 10, 42),
		"oyster_mound": st.wp(28, pier_y + 4, 63),
		"sinker_rack": st.wp(90, pier_y + 6, 38),
		"diving_steps": st.wp(88, 6, 80),
	}
	st.interactables = [
		{"id": &"pearl_grading_bench", "kind": &"pearl_grading_table", "world_pos": st.wp(46, pier_y + 10, 42), "stand_pos": st.wp(46, pier_y + 1, 54)},
		{"id": &"lagoon_dive_rack", "kind": &"pearl_basket_rack", "world_pos": st.wp(90, pier_y + 6, 38), "stand_pos": st.wp(78, pier_y + 1, 38)},
	]


# ===================================================================== Shared Maritime Sculpting Primitives

static func _build_bronze_culverin(st: _SalvageBuildState, x0: int, y0: int, z0: int, length: int, along_x: bool) -> void:
	for i in length:
		var t := float(i) / float(maxi(1, length - 1))
		var is_ring := (i == 0 or i == 5 or i == 11 or i == length - 2)
		var rad := 1 if (t > 0.55 and not is_ring) else 2
		for dy in range(0, rad + 2):
			for dp in range(-rad, rad + 1):
				if (dy == 0 or dy == rad + 1) and absi(dp) == rad:
					continue
				var grp: StringName = &"brass" if is_ring else &"bronze_verdigris"
				if along_x:
					st.put_g(x0 + i, y0 + dy, z0 + dp, grp, (i + dy + dp) % 4)
				else:
					st.put_g(x0 + dp, y0 + dy, z0 + i, grp, (i + dy + dp) % 4)
	# Grounded cradle chock beneath breech & muzzle so zero floaters
	if along_x:
		st.fill_box_g(Vector3i(x0 + 2, y0 - 1, z0 - 2), Vector3i(x0 + 4, y0, z0 + 2), &"doak", 0)
		st.fill_box_g(Vector3i(x0 + length - 4, y0 - 1, z0 - 2), Vector3i(x0 + length - 2, y0, z0 + 2), &"doak", 0)
	else:
		st.fill_box_g(Vector3i(x0 - 2, y0 - 1, z0 + 2), Vector3i(x0 + 2, y0, z0 + 4), &"doak", 0)
		st.fill_box_g(Vector3i(x0 - 2, y0 - 1, z0 + length - 4), Vector3i(x0 + 2, y0, z0 + length - 2), &"doak", 0)


static func _build_terracotta_amphora(st: _SalvageBuildState, cx: int, y0: int, cz: int, h: int) -> void:
	# Ground base firmly into sand
	st.fill_box_g(Vector3i(cx - 1, 0, cz - 1), Vector3i(cx + 1, y0, cz + 1), &"terracotta", 1)
	for dy in range(0, h):
		var t := float(dy) / float(maxi(1, h - 1))
		var r := 1.2 + sin(t * PI) * 2.1
		if t > 0.78:
			r = 1.4
		var ir := int(ceil(r))
		for dz in range(-ir, ir + 1):
			for dx in range(-ir, ir + 1):
				if float(dx * dx + dz * dz) <= r * r:
					st.put_g(cx + dx, y0 + dy, cz + dz, &"terracotta", (dx + dy) % 4)
	# Twin amphora handles
	st.line6_g(Vector3i(cx - 2, y0 + h - 4, cz), Vector3i(cx - 2, y0 + h - 2, cz), &"terracotta", 2)
	st.put_g(cx - 1, y0 + h - 2, cz, &"terracotta", 2)
	st.line6_g(Vector3i(cx + 2, y0 + h - 4, cz), Vector3i(cx + 2, y0 + h - 2, cz), &"terracotta", 2)
	st.put_g(cx + 1, y0 + h - 2, cz, &"terracotta", 2)


static func _build_kelp_frond(st: _SalvageBuildState, bx: int, bz: int, height: int) -> void:
	# Root holdfast solidly grounded down to y = 0
	st.fill_box_g(Vector3i(bx - 1, 0, bz - 1), Vector3i(bx + 1, 4, bz + 1), &"reef_rock", 0)
	var cur := Vector3i(bx, 3, bz)
	for dy in range(1, height + 1):
		var nx := bx + roundi(sin(float(dy) * 0.24 + float(bx) * 0.3) * 2.4)
		var nz := bz + roundi(cos(float(dy) * 0.20 + float(bz) * 0.2) * 1.8)
		var nxt := Vector3i(nx, 3 + dy, nz)
		st.line6_g(cur, nxt, &"kelp_emerald", dy % 4)
		# Leaf blades branching cleanly from 6-connected stalk!
		if dy % 4 == 0 and dy >= 6:
			var side := 1 if ((dy / 4) % 2 == 0) else -1
			st.fill_box_g(nxt, nxt + Vector3i(side * 2, 1, 0), &"kelp_emerald", (dy + 1) % 4)
			st.fill_box_g(nxt, nxt + Vector3i(0, 1, side * 2), &"kelp_emerald", (dy + 2) % 4)
		cur = nxt


static func _build_coral_cluster(st: _SalvageBuildState, cx: int, cz: int, grp: StringName, rad: int) -> void:
	st.fill_box_g(Vector3i(cx - 1, 0, cz - 1), Vector3i(cx + 1, 2, cz + 1), grp, 0)
	for b in 5:
		var ang := float(b) * TAU / 5.0
		var tx := cx + roundi(cos(ang) * float(rad))
		var tz := cz + roundi(sin(ang) * float(rad))
		var ty := 3 + (b % 3) + rad / 2
		st.line6_g(Vector3i(cx, 2, cz), Vector3i(tx, ty, tz), grp, b % 3)


# ===================================================================== Live HeraldryGenerator Flags & Wall Banners (STYLE_RULES §3.4 Matte!)

static func _stamp_heraldry_flag_on_staff(
	st: _SalvageBuildState,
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
	var ch := String(arms.get("charge", "crown")).to_lower()
	var ct := String(arms.get("charge_tincture", "or")).to_lower()

	var g1: StringName = (HeraldryGenerator.TINCTURE_SPEC.get(f1, HeraldryGenerator.TINCTURE_SPEC["azure"]) as Dictionary)["palette_group"]
	var g2: StringName = (HeraldryGenerator.TINCTURE_SPEC.get(f2, HeraldryGenerator.TINCTURE_SPEC["or"]) as Dictionary)["palette_group"]
	var gc: StringName = (HeraldryGenerator.TINCTURE_SPEC.get(ct, HeraldryGenerator.TINCTURE_SPEC["or"]) as Dictionary)["palette_group"]
	var bmp: Array = HeraldryGenerator.CHARGE_BITMAPS.get(ch, HeraldryGenerator.CHARGE_BITMAPS["crown"])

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
				if ci >= 3 and ci <= fw - 6 and ri >= 2 and ri <= fh - 3:
					var bx := clampi(int(round(float(ci - 3) * 23.0 / float(maxi(1, fw - 9)))), 0, 23)
					var by := clampi(int(round(float(ri - 2) * 23.0 / float(maxi(1, fh - 5)))), 0, 23)
					var ch_c := String(bmp[by]).substr(bx, 1)
					if ch_c != ".":
						grp = gc
						shade = 1 if ch_c == "+" else (2 if ch_c == "-" else 0)
			st.put_g(start_x + ci * step_x, ly, z, grp, shade)


static func _stamp_heraldry_wall_banner(
	st: _SalvageBuildState,
	ax: int,
	top_y: int,
	az: int,
	normal_dir: Vector3i,
	arms: Dictionary,
	bw: int = 18,
	bh: int = 22
) -> void:
	var div := String(arms.get("division", "plain")).to_lower()
	var f1 := String(arms.get("field_primary", "azure")).to_lower()
	var f2 := String(arms.get("field_secondary", f1)).to_lower()
	var ch := String(arms.get("charge", "eagle")).to_lower()
	var ct := String(arms.get("charge_tincture", "or")).to_lower()

	var g1: StringName = (HeraldryGenerator.TINCTURE_SPEC.get(f1, HeraldryGenerator.TINCTURE_SPEC["azure"]) as Dictionary)["palette_group"]
	var g2: StringName = (HeraldryGenerator.TINCTURE_SPEC.get(f2, HeraldryGenerator.TINCTURE_SPEC["or"]) as Dictionary)["palette_group"]
	var gc: StringName = (HeraldryGenerator.TINCTURE_SPEC.get(ct, HeraldryGenerator.TINCTURE_SPEC["or"]) as Dictionary)["palette_group"]
	var bmp: Array = HeraldryGenerator.CHARGE_BITMAPS.get(ch, HeraldryGenerator.CHARGE_BITMAPS["eagle"])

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
				if col_i >= 2 and col_i <= bw - 3 and row_i >= 3 and row_i <= bh - 5:
					var bx := clampi(int(round(float(col_i - 2) * 23.0 / float(maxi(1, bw - 5)))), 0, 23)
					var by := clampi(int(round(float(row_i - 3) * 23.0 / float(maxi(1, bh - 8)))), 0, 23)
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
		"diorama_id": String(res["diorama_id"]),
		"biome": String(res["biome"]),
		"facing": [res["door_facing"].x, res["door_facing"].y, res["door_facing"].z],
		"door": [res["door_world_pos"].x, res["door_world_pos"].y, res["door_world_pos"].z],
		"arms_hash": String((res.get("arms", {}) as Dictionary).get("arms_hash", "")),
	}
	ctx.update(RealmRng.canonical_json(meta).to_utf8_buffer())
	return ctx.finish().hex_encode()


# ===================================================================== Internal Build State

class _SalvageBuildState:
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
		var g: StringName = group if pal.groups.has(group) else &"dstone"
		var p := wp(lx, ly, lz)
		var arr: Array = pal.groups[g]
		var id: int = arr[clampi(idx, 0, arr.size() - 1)] if idx >= 0 else pal.pick(g, p.x, p.y, p.z)
		put_w(p, id)

	func fill_box_g(a: Vector3i, b: Vector3i, group: StringName, idx := -1) -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					put_g(x, y, z, group, idx)

	## 6-connected discrete line (strictly steps one axis per voxel so zero diagonal floaters!).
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

	## Thick 6-connected timber beam / spar / leather air-hose connecting `a` to `b`.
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

	func fill_ground_pad(surface_group := &"seabed_sand", sub_group := &"reef_rock") -> void:
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"dstone"
		var sub_g: StringName = sub_group if pal.groups.has(sub_group) else &"dstone"
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if ly == -1:
						var p := wp(lx, ly, lz)
						put_w(p, pal.ppick(top_g, p.x, p.y, p.z, 5.0))
					else:
						put_g(lx, ly, lz, sub_g, 0)

	func fill_water_pad(water_group := &"abyss_water", bed_group := &"reef_rock") -> void:
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					put_g(lx, ly, lz, water_group if ly >= -4 else bed_group, (lx + lz) % 3)

	func fill_harbour_and_quay_pad(water_z0: int) -> void:
		for lz in range(0, lot.z):
			var is_water := lz >= water_z0
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if is_water:
						put_g(lx, ly, lz, &"abyss_water" if ly >= -3 else &"dstone", (lx + lz) % 3)
					else:
						put_g(lx, ly, lz, &"ashlar" if ly == -1 else &"dstone", 0)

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
			"walk_waypoints_world": walk_waypoints_world,
			"anchors": anchors,
			"interactables": interactables,
			"lights": lights,
		}
		res["hash"] = SalvageVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
