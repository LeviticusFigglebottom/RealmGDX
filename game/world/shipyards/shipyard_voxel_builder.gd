class_name ShipyardVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Royal Dockyards, Staged Warship Slipways,
## Ropewalks & Sail Lofts, Admiralty Prize Courts & Careening Beaches
## natively inside `game/world/shipyards/`.
##
## Exact 4 maritime-shipwright voxel dioramas (1/16 m voxel scale, 4-way cardinal facing):
##   1. `slipway_keel_and_ribs_dock`      — Sloped timber launching ways descending into sunlit
##                                          blue harbour water holding a half-planked Seasoned-Oak
##                                          Royal Carrack skeleton (curved keel, stepped ribs,
##                                          soaring stempost & sternpost), flanking timber
##                                          scaffolding, stacked oak knees, adze bench & live
##                                          HeraldryGenerator Admiralty dockyard ensign.
##   2. `ropewalk_and_sail_loft`          — Cutaway timber-truss dockside shed with stretched hemp
##                                          hawser rigging frames on notched trestles, wooden
##                                          pulley-blocks, folded red-and-cream striped matte linen
##                                          mainsails (STYLE_RULES §3.4), live HeraldryGenerator
##                                          display mainsail, sewing bench & rolled tarred canvas.
##   3. `admiralty_prize_court_office`    — Mahogany-and-ashlar harbour Admiralty chamber with
##                                          burnished brass ship's binnacle compass, framed
##                                          portolan sea-chart table holding a wax-sealed Crown
##                                          Letter of Marque scroll, open oak prize-chest of
##                                          captured silver ingots & live heraldic Admiralty flag.
##   4. `careening_beach_and_pitch_cauldron` — Shingled tidal beach with lapping surf, a canted hull
##                                          propped solidly on 6 heavy oak timber shores exposing
##                                          barnacle-fouled & newly pitched planks, smoking iron
##                                          pitch-boiling cauldron over glowing embers, oakum
##                                          caulking mallets, pine-tar barrels & signal pennant.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/interactable/light transforms
##   - Compact 8-bit `VoxelPalette` strictly < 255 entries (~182 entries)
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, roughness >= 0.85,
##     metallic == 0.0 per STYLE_RULES §3.4)
##   - 100% deterministic via `VoxelVolume.hash3` & `RealmRng` (ZERO raw RNG, ZERO singletons).

const ALL_DIORAMAS: Array[StringName] = [
	&"slipway_keel_and_ribs_dock",
	&"ropewalk_and_sail_loft",
	&"admiralty_prize_court_office",
	&"careening_beach_and_pitch_cauldron",
]

const ALL_ASSEMBLIES: Array[StringName] = ALL_DIORAMAS

const LOT_SIZES := {
	&"slipway_keel_and_ribs_dock":         Vector3i(128, 82, 112),
	&"ropewalk_and_sail_loft":             Vector3i(128, 76, 108),
	&"admiralty_prize_court_office":       Vector3i(120, 76, 104),
	&"careening_beach_and_pitch_cauldron": Vector3i(128, 78, 112),
}

const DEFAULT_BIOME := {
	&"slipway_keel_and_ribs_dock":         &"lakeland",
	&"ropewalk_and_sail_loft":             &"temperate_meadow",
	&"admiralty_prize_court_office":       &"temperate_meadow",
	&"careening_beach_and_pitch_cauldron": &"lakeland",
}

const GROUND_PAD_DEPTH := 10
const CLOTH_ROUGHNESS := 0.92  # Strictly >= 0.85 per STYLE_RULES §3.4
const CLOTH_METALLIC := 0.0    # Strictly == 0.0 per STYLE_RULES §3.4

## Every cloth, sail, ensign, banner, rope, oakum, canvas & parchment group audited for STYLE_RULES §3.4.
const CLOTH_GROUPS: Array[StringName] = [
	&"canvas",
	&"tarred_canvas",
	&"sail_red",
	&"sail_blue",
	&"rope",
	&"oakum",
	&"parchment",
	&"velvet_crimson",
	&"her_or",
	&"her_argent",
	&"her_gules",
	&"her_azure",
	&"her_vert",
	&"her_sable",
	&"her_purpure",
	&"her_fringe",
]

## Curated maritime-shipwright palette (~182 entries < 255).
const _SHIPYARD_PALETTE_GROUPS := [
	# Dressed harbour ashlar, granite quay, cobbles, slate roof, beach shingle & wet sand
	[&"ashlar",         ["#9b9488", "#888176", "#aba498", "#746e64"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"dstone",         ["#4e5054", "#5d6066", "#3d3f44", "#6b6e74"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"cobble",         ["#77746d", "#66635c", "#88847b", "#595650"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"slate",          ["#3d4756", "#4b5768", "#2f3845", "#5a677a"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"sridge",         ["#2c333e", "#38414f"],                       0.0, false, VoxelPalette.Surface.STONE],
	[&"beach_shingle",  ["#8c8273", "#786f62", "#9e9483", "#645c50"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"sand",           ["#d2c098", "#c2ae84", "#dfd0ac", "#b29e74"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"wet_sand",       ["#9b8764", "#887556", "#ac9874"],            0.0, false, VoxelPalette.Surface.MUD],
	[&"coastal_rock",   ["#4a5056", "#5c626a", "#383d42", "#6c737b"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"mortar",         ["#34312d", "#282522"],                       0.0, false, VoxelPalette.Surface.STONE],

	# Sunlit azure harbour water, deep harbour channel, specular water glints & white surf foam
	[&"harbour_water",  ["#19638e", "#2278a8", "#2d8ec0", "#135076"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"harbour_deep",   ["#0d3452", "#124368", "#09263d"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"water_glint",    ["#6cc0e0", "#9adbf0", "#4da4c8"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"sea_foam",       ["#eaf6fc", "#d4e9f4", "#f8fdff"],            0.0, false, VoxelPalette.Surface.MATTE],
	[&"glass_pane",     ["#7ea8c2", "#a2cadf", "#5e86a0"],            0.0, false, VoxelPalette.Surface.GLASS],

	# Seasoned golden shipwright oak, dark structural oak, hull planking, tarred pilings, mahogany & green timber
	[&"seasoned_oak",   ["#9d6d3b", "#8a5d30", "#b27f48", "#764e26"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"oak",            ["#7c542e", "#6a4625", "#8e6238", "#58391d"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"doak",           ["#462d1b", "#372214", "#563822", "#2a190e"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"plank",          ["#a67b48", "#91693b", "#b88c56", "#7e5a31"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"tarred_oak",     ["#2c241e", "#392f28", "#201a16", "#463a32"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"mahogany",       ["#682820", "#541e18", "#7e342a", "#421611"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"wood_shaving",   ["#d8b982", "#c8a46a", "#e6cb96"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"green_timber",   ["#7b7d48", "#696c3c", "#8e9056"],            0.0, false, VoxelPalette.Surface.WOOD],

	# Careening hull pitch, barnacle encrustation, tidal kelp & smoke wisp
	[&"fresh_pitch",    ["#1a1718", "#252022", "#121011"],            0.0, false, VoxelPalette.Surface.SEEP],
	[&"pitch_liquid",   ["#301e12", "#4a2c16", "#1f140c"],            0.0, false, VoxelPalette.Surface.SEEP],
	[&"barnacle_crust", ["#b8b2a2", "#9e9888", "#cfc8b6", "#7a7e6e"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"kelp_green",     ["#2a5832", "#3a7040", "#1c3f22", "#4a844e"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"smoke_wisp",     ["#9ea4aa", "#b6bcc2", "#82888e", "#cfd4d9"], 0.0, false, VoxelPalette.Surface.MATTE],

	# Forged anchor iron, burnished brass binnacle, prize silver ingots, gold coins & wax seals
	[&"iron",           ["#343942", "#474e59", "#24282e", "#5b6370"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"steel",          ["#8c96a4", "#b0bac8", "#68707c"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",          ["#b68928", "#dba83c", "#f2ca62", "#846118"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"gold",           ["#dfb026", "#fad448", "#fff090", "#a67c14"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"silver",         ["#d4dce4", "#eef4fa", "#a8b2bc"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"copper",         ["#be6c3c", "#9a542c", "#d88452"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"wax_crimson",    ["#bc1e24", "#e43038", "#821216"],            0.0, false, VoxelPalette.Surface.SKIN],

	# Strictly Matte Non-Swaying Sails, Linen Canvas, Tarred Canvas, Hemp Rope, Oakum & Parchment (STYLE_RULES §3.4)
	[&"canvas",         ["#ece3cc", "#dcd1b6", "#f6efe0", "#cabd9e"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"tarred_canvas",  ["#6e6250", "#5b5040", "#82745f"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"sail_red",       ["#a62622", "#c83832", "#7e1a16"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"sail_blue",      ["#1f4e86", "#2f68aa", "#15365e"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"rope",           ["#bfa470", "#a68c5c", "#8c7448", "#d2b884"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"oakum",          ["#c4ac7c", "#ae9668", "#d6c090"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"parchment",      ["#f0e4c4", "#ded0aa", "#f9f1da"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"velvet_crimson", ["#8e1822", "#b42430", "#620e16"],            0.0, false, VoxelPalette.Surface.CLOTH],

	# All 7 canonical HeraldryGenerator matte non-swaying tincture cloth groups + gold fringe (STYLE_RULES §3.4)
	[&"her_or",         ["#e2b638", "#f8da72", "#a67e1a"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_argent",     ["#ece6d8", "#fcfaf2", "#b4ac9a"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_gules",      ["#a82422", "#cf3c36", "#6d1414"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_azure",      ["#1f4c8f", "#356bba", "#122e59"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_vert",       ["#23693c", "#358c54", "#144224"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_sable",      ["#222228", "#3a3a44", "#101014"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_purpure",    ["#662872", "#8a3e99", "#3f1647"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_fringe",     ["#cfa22c", "#ebd064", "#987216"],            0.0, false, VoxelPalette.Surface.CLOTH],

	# Luminous light-bearing cores ONLY (harbour lanterns, pitch cauldron fire embers, binnacle glow)
	[&"lantern_warm",   ["#ffe48a", "#ffba42", "#fff5ca"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"pitch_ember",    ["#d63c0e", "#ff8020", "#ffe264"],            0.0, true,  VoxelPalette.Surface.MATTE],
	[&"flame_core",     ["#fff4a6", "#ffbe38", "#ff781c"],            0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_diorama_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_DIORAMAS:
		return sn
	match s:
		"slipway", "keel_dock", "slipway_dock", "carrack_slipway":
			return &"slipway_keel_and_ribs_dock"
		"ropewalk", "sail_loft", "sailmaker", "rigging_shed":
			return &"ropewalk_and_sail_loft"
		"admiralty", "prize_court", "admiralty_office", "marque_office":
			return &"admiralty_prize_court_office"
		"careening", "careening_beach", "pitch_cauldron", "drydock_beach":
			return &"careening_beach_and_pitch_cauldron"
	return &"slipway_keel_and_ribs_dock"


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
## strictly matte non-swaying sails/ensigns (STYLE_RULES §3.4) and all 7 HeraldryGenerator tinctures.
static func shipyard_profile(biome_id: StringName = &"lakeland", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"lakeland"
	var pal := VoxelPalette.new(&"empty")
	pal._kit = StringName("shipyards_" + String(valid_b))
	for row: Array in _SHIPYARD_PALETTE_GROUPS:
		pal.register_group(row[0] as StringName, row[1] as Array, float(row[2]), bool(row[3]), int(row[4]))

	if valid_b == &"pine_upland":
		pal._tint_group(&"ashlar", ["#84827d", "#72706b", "#96938d", "#605e5a"])
	elif valid_b == &"temperate_meadow":
		pal._tint_group(&"ashlar", ["#a09788", "#8d8476", "#b1a898", "#7a7265"])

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


## Pure deterministic planner for all 4 royal dockyard & warship dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var did := canonical_diorama_id(spec.get("diorama_id", spec.get("assembly_id", spec.get("kind", spec.get("id", &"slipway_keel_and_ribs_dock")))))
	var def_biome: StringName = DEFAULT_BIOME.get(did, &"lakeland")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 9101))), 9101)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var timber_grade := String(spec.get("timber_grade", ctx.get("timber_grade", "seasoned_oak"))).strip_edges().to_lower()
	if not (timber_grade in ["seasoned_oak", "green_timber"]):
		timber_grade = "seasoned_oak"

	# Generate or accept a live Rule-of-Tincture HeraldryGenerator Naval Ensign / Mainsail crest!
	var arms: Dictionary = {}
	var raw_arms: Variant = spec.get("arms", ctx.get("arms", null))
	if raw_arms is Dictionary and not (raw_arms as Dictionary).is_empty():
		var val := HeraldryGenerator.validate_arms(raw_arms as Dictionary)
		if bool(val["rule_of_tincture_ok"]):
			arms = (raw_arms as Dictionary).duplicate(true)
	if arms.is_empty():
		var ent_id := (RealmRng.hash_string("shipyard_arms:%s:%d" % [String(did), p_seed]) & 0x7FFFFFFF) + 1
		var pref_charge := "crown"
		var pref_field := "azure"
		match did:
			&"slipway_keel_and_ribs_dock":
				pref_charge = "crown"
				pref_field = "azure"
			&"ropewalk_and_sail_loft":
				pref_charge = "lion"
				pref_field = "gules"
			&"admiralty_prize_court_office":
				pref_charge = "eagle"
				pref_field = "azure"
			&"careening_beach_and_pitch_cauldron":
				pref_charge = "wave"
				pref_field = "gules"
		arms = HeraldryGenerator.generate_arms(p_seed, ent_id, "imperial", {
			"entity_kind": "faction",
			"entity_name": "Royal Admiralty %s" % String(did),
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
		"timber_grade": timber_grade,
		"arms": arms,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"data_dir": str(ctx.get("data_dir", "")),
	}


## Builds the planned shipyard diorama into `world` anchored at `origin` (lot NW corner, origin.y = waterline/ground plane).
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
	var prof := shipyard_profile(biome, &"", str(norm.get("data_dir", "")))
	var pal: VoxelPalette = prof["palette"]
	pal.apply_to(world)
	var pa := audit_cloth_palette(pal)

	var facing: Vector3i = _quantize_facing(norm.get("facing", Vector3i(0, 0, 1)))
	var canon_lot: Vector3i = norm.get("canon_lot_size", LOT_SIZES[did])
	var dest_lot: Vector3i = norm.get("lot_size", Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot)

	# Clear pre-existing above-ground volume strictly inside destination lot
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
		var st := _ShipBuildState.new(world, pal, prof, norm, origin, canon_lot, pa)
		_dispatch_diorama(did, st)
		return st.finalize()

	var pad := 10
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 8, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _ShipBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pa)
	_dispatch_diorama(did, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_diorama(did: StringName, st: _ShipBuildState) -> void:
	match did:
		&"slipway_keel_and_ribs_dock":
			_build_slipway_keel_and_ribs_dock(st)
		&"ropewalk_and_sail_loft":
			_build_ropewalk_and_sail_loft(st)
		&"admiralty_prize_court_office":
			_build_admiralty_prize_court_office(st)
		&"careening_beach_and_pitch_cauldron":
			_build_careening_beach_and_pitch_cauldron(st)


# ===================================================================== 1. slipway_keel_and_ribs_dock

static func _build_slipway_keel_and_ribs_dock(st: _ShipBuildState) -> void:
	var arms: Dictionary = st.plan["arms"]
	var is_green := String(st.plan.get("timber_grade", "seasoned_oak")) == "green_timber"
	var hull_wood: StringName = &"green_timber" if is_green else &"seasoned_oak"
	var hull_plank: StringName = &"green_timber" if is_green else &"plank"

	# 1) Grounded base pad: deep harbour water in front (z = 56..111), ashlar stone foundation behind (z = 0..55)
	st.fill_harbour_and_quay_pad(56)

	# 2) Sunlit azure harbour water with crisp specular ripples & shoreline surf foam (z = 56..111, y = 0..1)
	for lz in range(56, st.lot.z):
		for lx in range(0, st.lot.x):
			var wave_h := (lx * 3 + lz * 5) % 19
			if lz <= 58 or (lz <= 61 and ((lx + lz) % 5 == 0)):
				st.put_g(lx, 0, lz, &"sea_foam", (lx + lz) % 3)
			elif wave_h == 0 or (wave_h == 7 and lz > 68):
				st.put_g(lx, 0, lz, &"water_glint", (lx + lz) % 3)
			elif lz >= 90 and ((lx * 7 + lz * 3) % 4 == 0):
				st.put_g(lx, 0, lz, &"harbour_deep", (lx + lz) % 3)
			else:
				st.put_g(lx, 0, lz, &"harbour_water", (lx / 3 + lz / 2) % 4)
			# Subtle raised wave crest ridges on open water
			if lz >= 70 and lz <= 106 and ((lx + lz * 2) % 23 == 0) and (lx % 4 < 3):
				st.put_g(lx, 1, lz, &"water_glint", 0)

	# 3) Flanking dressed-stone harbour quays (West x=0..34, East x=93..127, Back apron z=0..11) rising to y=12
	var quay_y := 12
	for lz in range(0, 58):
		for lx in range(0, st.lot.x):
			var in_channel := (lx >= 35 and lx <= 92 and lz >= 10)
			if in_channel:
				continue
			for ly in range(0, quay_y + 1):
				if ly == quay_y:
					var edge := (lx == 34 or lx == 93 or lz == 57 or lz == 9)
					st.put_g(lx, ly, lz, &"ashlar" if edge else &"cobble")
				elif ly == 0 and lz >= 54:
					st.put_g(lx, ly, lz, &"dstone", 2)
				else:
					var course := (ly / 3) % 2
					var joint := ((lx + lz + course * 4) % 9 == 0) or (ly % 3 == 0)
					st.put_g(lx, ly, lz, &"dstone" if joint else &"ashlar")

	# Harbour timber fender pilings & iron mooring bollards along quay fronts
	for px: int in [6, 16, 26, 33, 94, 102, 112, 122]:
		st.fill_box_g(Vector3i(px, 0, 58), Vector3i(px + 2, quay_y + 3, 60), &"tarred_oak")
		st.fill_box_g(Vector3i(px, quay_y + 3, 58), Vector3i(px + 2, quay_y + 3, 60), &"iron", 0)
	for bx: int in [10, 24, 104, 118]:
		st.fill_box_g(Vector3i(bx, quay_y + 1, 53), Vector3i(bx + 2, quay_y + 4, 55), &"iron", 0)
		st.fill_box_g(Vector3i(bx - 1, quay_y + 3, 53), Vector3i(bx + 3, quay_y + 3, 55), &"iron", 1)
		# Coiled mooring hawser around bollard
		st.fill_box_g(Vector3i(bx - 1, quay_y + 1, 52), Vector3i(bx + 3, quay_y + 2, 56), &"rope", 0)
		st.fill_box_g(Vector3i(bx, quay_y + 1, 53), Vector3i(bx + 2, quay_y + 4, 55), &"iron", 0)

	# 4) Sloped Timber Launching Slipway descending cleanly from z=10 (y=12) to z=74 (y=0 into harbour water!)
	for lz in range(10, 75):
		var t := float(lz - 10) / 64.0
		var ramp_y := clampi(int(round(lerpf(11.0, 0.0, t))), 0, 11)
		# Solid stone & timber sub-ramp down to y=0 (strictly grounded!)
		for lx in range(35, 93):
			for ly in range(0, ramp_y + 1):
				var is_way := (lx >= 48 and lx <= 53) or (lx >= 74 and lx <= 79) or (lx >= 61 and lx <= 66)
				if ly == ramp_y:
					if is_way:
						st.put_g(lx, ly, lz, &"tarred_oak" if lz > 56 else &"doak")
					elif lz % 4 == 0:
						st.put_g(lx, ly, lz, &"oak")
					else:
						st.put_g(lx, ly, lz, &"dstone" if lz <= 56 else &"harbour_water")
				else:
					st.put_g(lx, ly, lz, &"dstone", 1)
		# Raised greased launching rails & cross-cribbing sleepers every 4 voxels
		if lz <= 68:
			for rail_x: int in [50, 76]:
				st.fill_box_g(Vector3i(rail_x, ramp_y + 1, lz), Vector3i(rail_x + 2, ramp_y + 1, lz), &"doak", 0)
			if lz % 5 == 0 and lz >= 14 and lz <= 64:
				st.fill_box_g(Vector3i(46, ramp_y + 1, lz), Vector3i(82, ramp_y + 1, lz + 1), &"oak", 0)

	# 5) HERO SCULPT: Half-Planked Seasoned-Oak Royal Carrack Skeleton on the Slipway!
	# Centered along x = 64, running from stern (z = 16) to soaring bow stempost (z = 70)
	var cx := 64
	var z_stern := 18
	var z_bow := 66

	# Helper lambda via loop: keel elevation matches slipway slope + 3 voxels cribbing
	for lz in range(z_stern, z_bow + 1):
		var u := float(lz - z_stern) / float(z_bow - z_stern)  # 0 = stern, 1 = bow
		var ramp_t := float(lz - 10) / 64.0
		var slip_y := clampi(int(round(lerpf(11.0, 0.0, ramp_t))), 0, 11)
		var keel_y := slip_y + 3

		# Heavy keel blocks connecting keel solidly down into slipway ramp (0 floaters!)
		if lz % 4 == 0 or lz == z_stern or lz == z_bow:
			st.fill_box_g(Vector3i(cx - 2, slip_y, lz), Vector3i(cx + 2, keel_y, lz + 1), &"doak", 1)

		# Massive continuous curved oak Keel spine (3 voxels wide x 3 tall)
		st.fill_box_g(Vector3i(cx - 1, keel_y, lz), Vector3i(cx + 1, keel_y + 2, lz), &"doak", 0)

		# Carrack beam profile: fuller aft-midship, tapering smoothly to fine bow
		var beam_shape := sin(pow(u, 0.82) * PI)
		var half_beam := clampi(int(round(2.5 + 15.5 * pow(beam_shape, 0.68))), 2, 18)
		var sheer := int(round(pow(absf(u - 0.52) * 2.0, 2.0) * 6.0))
		var gunwale_h := 20 + sheer

		# Lower half-planked bilge strakes (first 9 vertical rows solidly planked with dark-tarred wales & caulk seams!)
		var plank_top := 9 if (lz >= z_stern + 2 and lz <= z_bow - 2) else 5
		var prev_w := 1
		for dy in range(0, plank_top + 1):
			var yf := float(dy) / float(gunwale_h)
			var wy := clampi(int(round(1.0 + float(half_beam - 1) * pow(yf, 0.56))), 1, half_beam)
			var ly := keel_y + 1 + dy
			var strake_g: StringName = &"tarred_oak" if (dy <= 1 or dy == 5 or dy == plank_top) else hull_plank
			var shade := 0 if (dy % 2 == 0) else 2
			# Continuous 6-connected bilge & stepped strake walls
			var lo_w := mini(prev_w, wy)
			var hi_w := maxi(prev_w, wy)
			for dx in range(lo_w, hi_w + 1):
				st.put_g(cx - dx, ly, lz, strake_g, shade)
				st.put_g(cx + dx, ly, lz, strake_g, shade)
			# Solid inner bilge floor across bottom
			if dy == 2:
				for dx in range(-wy + 1, wy):
					st.put_g(cx + dx, ly, lz, &"doak", 1)
			prev_w = wy

		# Iconic OPEN RIB FRAMES curving dramatically upward above the half-planked hull! (Every 5 voxels!)
		if ((lz - z_stern) % 5 == 0) and lz >= z_stern + 3 and lz <= z_bow - 3:
			var r_prev_w := 1
			for dy in range(0, gunwale_h + 1):
				var yf := float(dy) / float(gunwale_h)
				var wy := clampi(int(round(1.0 + float(half_beam - 1) * pow(yf, 0.56))), 1, half_beam)
				# Slight tumblehome inward curve at top of Carrack ribs!
				if yf > 0.72:
					wy = maxi(2, wy - int(round((yf - 0.72) * 8.0)))
				var ly := keel_y + 1 + dy
				var lo_w := mini(r_prev_w, wy)
				var hi_w := maxi(r_prev_w, wy)
				for dx in range(lo_w, hi_w + 1):
					st.fill_box_g(Vector3i(cx - dx, ly, lz), Vector3i(cx - dx, ly, lz + 1), hull_wood, 2)
					st.fill_box_g(Vector3i(cx + dx, ly, lz), Vector3i(cx + dx, ly, lz + 1), hull_wood, 2)
				# Transverse deck-beam cross-ties & central stanchions at main deck height!
				if dy == 11 and half_beam >= 6:
					st.fill_box_g(Vector3i(cx - wy + 1, ly, lz), Vector3i(cx + wy - 1, ly, lz + 1), &"seasoned_oak", 2)
					st.fill_box_g(Vector3i(cx, keel_y + 3, lz), Vector3i(cx, ly, lz), &"doak", 1)
				# Upper forecastle / aftcastle rib rails
				if dy == gunwale_h:
					st.fill_box_g(Vector3i(cx - wy, ly, lz - 2), Vector3i(cx - wy, ly + 1, lz + 3), &"doak", 0)
					st.fill_box_g(Vector3i(cx + wy, ly, lz - 2), Vector3i(cx + wy, ly + 1, lz + 3), &"doak", 0)
				r_prev_w = wy

		# Continuous longitudinal gunwale sheer-clamp timber tying all rib tips together cleanly!
		if lz >= z_stern + 3 and lz <= z_bow - 3:
			var top_w := maxi(2, half_beam - 2)
			var gy := keel_y + 1 + gunwale_h
			st.fill_box_g(Vector3i(cx - top_w, gy, lz), Vector3i(cx - top_w + 1, gy + 1, lz), &"doak", 0)
			st.fill_box_g(Vector3i(cx + top_w - 1, gy, lz), Vector3i(cx + top_w, gy + 1, lz), &"doak", 0)

	# Soaring Curved Bow Stempost & Bowsprit Spar extending out toward harbour water (+Z)!
	var bow_base := Vector3(float(cx), float(4), float(z_bow))
	st.tube_g(bow_base, Vector3(float(cx), 14.0, float(z_bow + 5)), 1.6, 1.4, &"doak")
	st.tube_g(Vector3(float(cx), 14.0, float(z_bow + 5)), Vector3(float(cx), 27.0, float(z_bow + 9)), 1.4, 1.2, &"doak")
	st.tube_g(Vector3(float(cx), 23.0, float(z_bow + 8)), Vector3(float(cx), 32.0, float(z_bow + 22)), 1.1, 0.7, hull_wood)
	# Gilded bow figurehead crown finial
	st.fill_box_g(Vector3i(cx - 1, 27, z_bow + 9), Vector3i(cx + 1, 30, z_bow + 11), &"gold", 1)

	# Tall Carved Carrack Sternpost & High Aftcastle Stern-Frame (z = 16..23)
	var stern_base := Vector3(float(cx), 13.0, float(z_stern))
	st.tube_g(stern_base, Vector3(float(cx), 41.0, float(z_stern - 3)), 1.8, 1.4, &"doak")
	st.fill_box_g(Vector3i(cx - 10, 26, z_stern - 2), Vector3i(cx + 10, 40, z_stern), hull_wood, 0)
	# Stern gallery leaded windows & gilded transom trim!
	st.fill_box_g(Vector3i(cx - 8, 30, z_stern - 2), Vector3i(cx + 8, 36, z_stern - 2), &"doak", 0)
	for wx: int in [cx - 6, cx - 2, cx + 2, cx + 6]:
		st.fill_box_g(Vector3i(wx - 1, 31, z_stern - 2), Vector3i(wx + 1, 35, z_stern - 2), &"lantern_warm", 0)
	st.fill_box_g(Vector3i(cx - 10, 40, z_stern - 2), Vector3i(cx + 10, 41, z_stern), &"gold", 1)
	# Stub mainmast stepped cleanly into keel midship (`z = 42`)
	st.fill_box_g(Vector3i(cx - 1, 10, 41), Vector3i(cx + 1, 46, 43), &"oak", 0)
	st.fill_box_g(Vector3i(cx - 3, 42, 39), Vector3i(cx + 3, 43, 45), &"doak", 0)  # Crow's nest fighting top!
	# Timber prop shores bracing the hull to the flanking stone quay walls (extra realism + grounding!)
	for sz: int in [26, 38, 50]:
		var s_t := float(sz - 10) / 64.0
		var sy := clampi(int(round(lerpf(11.0, 0.0, s_t))), 0, 11) + 9
		st.tube_g(Vector3(35.0, float(quay_y), float(sz)), Vector3(float(cx - 14), float(sy + 4), float(sz)), 0.9, 0.8, &"oak")
		st.tube_g(Vector3(93.0, float(quay_y), float(sz)), Vector3(float(cx + 14), float(sy + 4), float(sz)), 0.9, 0.8, &"oak")

	# 6) Flanking Multi-Tier Timber Scaffolding & Jib Hoist Crane!
	# West Scaffold Tower (x = 24..34, z = 18..50)
	for post_x: int in [25, 33]:
		for post_z: int in [19, 34, 49]:
			st.fill_box_g(Vector3i(post_x, quay_y + 1, post_z), Vector3i(post_x + 1, quay_y + 26, post_z + 1), &"oak", 0)
	for tier_y: int in [quay_y + 10, quay_y + 20]:
		st.fill_box_g(Vector3i(24, tier_y, 18), Vector3i(35, tier_y + 1, 50), &"plank", 0)
		st.fill_box_g(Vector3i(24, tier_y + 4, 18), Vector3i(25, tier_y + 5, 50), &"oak", 1)
	# Diagonal X-bracing & access ladder on West Scaffold
	st.line6_g(Vector3i(25, quay_y + 1, 19), Vector3i(25, quay_y + 20, 34), &"doak", 0)
	st.line6_g(Vector3i(25, quay_y + 1, 34), Vector3i(25, quay_y + 20, 49), &"doak", 0)
	for ly in range(quay_y + 1, quay_y + 21, 3):
		st.fill_box_g(Vector3i(24, ly, 49), Vector3i(28, ly, 49), &"oak", 2)

	# East Scaffold & Timber-Knee Jib Crane (x = 94..105, z = 18..50)
	for post_x: int in [94, 102]:
		for post_z: int in [19, 34, 49]:
			st.fill_box_g(Vector3i(post_x, quay_y + 1, post_z), Vector3i(post_x + 1, quay_y + 24, post_z + 1), &"oak", 0)
	st.fill_box_g(Vector3i(93, quay_y + 10, 18), Vector3i(104, quay_y + 11, 50), &"plank", 0)
	st.fill_box_g(Vector3i(93, quay_y + 20, 18), Vector3i(104, quay_y + 21, 50), &"plank", 0)
	# Pivoting Jib Crane Mast & Boom swinging an oak rib knee over the starboard side!
	st.fill_box_g(Vector3i(97, quay_y + 1, 32), Vector3i(99, quay_y + 38, 34), &"doak", 0)
	st.tube_g(Vector3(98.0, float(quay_y + 36), 33.0), Vector3(81.0, float(quay_y + 42), 38.0), 1.0, 0.8, &"doak")
	st.tube_g(Vector3(98.0, float(quay_y + 25), 33.0), Vector3(86.0, float(quay_y + 38), 36.0), 0.7, 0.7, &"oak")
	# Vertical hoist rope + iron hook + slung oak timber knee (6-connected from boom tip down!)
	st.line6_g(Vector3i(81, quay_y + 41, 38), Vector3i(81, quay_y + 26, 38), &"rope", 0)
	st.fill_box_g(Vector3i(80, quay_y + 25, 37), Vector3i(82, quay_y + 26, 39), &"iron", 1)
	st.fill_box_g(Vector3i(77, quay_y + 23, 37), Vector3i(85, quay_y + 25, 39), hull_wood, 2)

	# 7) Stacked Seasoned Oak Knees (West Yard x=4..20, z=12..42) & Shipwright's Adze Workbench (East x=107..124, z=18..44)
	for stack_i in 3:
		var sy := quay_y + 1 + stack_i * 4
		for log_i in 4:
			var lx0 := 5 + log_i * 4
			st.fill_box_g(Vector3i(lx0, sy, 14), Vector3i(lx0 + 2, sy + 2, 34), hull_wood, (stack_i + log_i) % 4)
		# Cross-stickers separating seasoned timber courses for airflow!
		if stack_i < 2:
			st.fill_box_g(Vector3i(5, sy + 3, 17), Vector3i(19, sy + 3, 18), &"plank", 0)
			st.fill_box_g(Vector3i(5, sy + 3, 30), Vector3i(19, sy + 3, 31), &"plank", 0)
	# Curved oak shipwright knees leaning in rack
	for kz: int in [38, 42, 46]:
		st.tube_g(Vector3(6.0, float(quay_y + 1), float(kz)), Vector3(13.0, float(quay_y + 7), float(kz)), 1.0, 0.9, hull_wood)
		st.tube_g(Vector3(13.0, float(quay_y + 7), float(kz)), Vector3(18.0, float(quay_y + 8), float(kz)), 0.9, 0.8, hull_wood)

	# Shipwright's Adze Workbench (East Quay x=108..124, z=20..42)
	for leg_x: int in [109, 121]:
		for leg_z: int in [22, 38]:
			st.fill_box_g(Vector3i(leg_x, quay_y + 1, leg_z), Vector3i(leg_x + 1, quay_y + 6, leg_z + 1), &"doak", 0)
	st.fill_box_g(Vector3i(108, quay_y + 7, 21), Vector3i(123, quay_y + 8, 40), &"plank", 0)
	# Half-shaped plank on bench, steel shipwright's adze, wooden mallet & curls of golden wood shavings!
	st.fill_box_g(Vector3i(111, quay_y + 9, 23), Vector3i(116, quay_y + 10, 38), hull_wood, 2)
	st.fill_box_g(Vector3i(118, quay_y + 9, 27), Vector3i(119, quay_y + 9, 34), &"oak", 0)  # adze handle
	st.fill_box_g(Vector3i(117, quay_y + 9, 26), Vector3i(121, quay_y + 10, 27), &"steel", 1)  # curved adze blade
	st.fill_box_g(Vector3i(118, quay_y + 9, 36), Vector3i(121, quay_y + 10, 38), &"doak", 0)  # caulking mallet
	for sh_p: Vector3i in [Vector3i(107, quay_y + 1, 24), Vector3i(108, quay_y + 1, 31), Vector3i(112, quay_y + 1, 41), Vector3i(122, quay_y + 1, 29)]:
		st.fill_box_g(sh_p, sh_p + Vector3i(2, 0, 2), &"wood_shaving", 0)

	# 8) Tall Royal Admiralty Flagstaff with live HeraldryGenerator Naval Ensign (STYLE_RULES §3.4 Matte!)
	st.fill_box_g(Vector3i(11, quay_y + 1, 48), Vector3i(13, quay_y + 46, 50), &"oak", 0)
	st.fill_box_g(Vector3i(11, quay_y + 47, 48), Vector3i(13, quay_y + 48, 50), &"gold", 1)
	_stamp_heraldry_flag_on_staff(st, 14, quay_y + 45, 49, Vector3i(1, 0, 0), arms, 22, 16)

	# Harbour Dockyard Lantern Posts (West & East quay corners)
	for lx_p: int in [30, 96]:
		st.fill_box_g(Vector3i(lx_p, quay_y + 1, 54), Vector3i(lx_p + 1, quay_y + 18, 55), &"iron", 0)
		st.fill_box_g(Vector3i(lx_p - 1, quay_y + 18, 53), Vector3i(lx_p + 2, quay_y + 18, 56), &"iron", 1)
		st.fill_box_g(Vector3i(lx_p, quay_y + 19, 54), Vector3i(lx_p + 1, quay_y + 21, 55), &"lantern_warm", 0)
		st.fill_box_g(Vector3i(lx_p - 1, quay_y + 22, 53), Vector3i(lx_p + 2, quay_y + 22, 56), &"iron", 0)
		st.add_light(Vector3(st.wp(lx_p, quay_y + 20, 54)) + Vector3(0.5, 0.5, 0.5), &"LAMP", 2.0, 10.5)

	st.door_world_pos = st.wp(64, 1, 76)
	st.walk_start_world = st.wp(16, quay_y + 1, 50)
	st.walk_target_world = st.wp(112, quay_y + 1, 48)
	st.walk_waypoints_world = [st.wp(16, quay_y + 1, 50), st.wp(20, quay_y + 1, 6), st.wp(108, quay_y + 1, 6), st.wp(112, quay_y + 1, 48)]
	st.anchors = {
		"slipway_keel": st.wp(64, 10, 42),
		"jib_crane": st.wp(98, quay_y + 1, 33),
		"adze_bench": st.wp(115, quay_y + 8, 30),
		"ensign_staff": st.wp(12, quay_y + 45, 49),
	}
	st.interactables = [
		{"id": &"slipway_ways", "kind": &"shipbuilding_slipway", "world_pos": st.wp(64, 12, 42), "stand_pos": st.wp(32, quay_y + 1, 42)},
		{"id": &"adze_workbench", "kind": &"timber_seasoning_bench", "world_pos": st.wp(115, quay_y + 8, 30), "stand_pos": st.wp(106, quay_y + 1, 30)},
	]


# ===================================================================== 2. ropewalk_and_sail_loft

static func _build_ropewalk_and_sail_loft(st: _ShipBuildState) -> void:
	var arms: Dictionary = st.plan["arms"]
	st.fill_harbour_and_quay_pad(88)

	# Front sunlit harbour strip (z = 88..107)
	for lz in range(88, st.lot.z):
		for lx in range(0, st.lot.x):
			if lz <= 90:
				st.put_g(lx, 0, lz, &"sea_foam", (lx + lz) % 3)
			elif (lx * 5 + lz * 3) % 17 == 0:
				st.put_g(lx, 0, lz, &"water_glint", 0)
			else:
				st.put_g(lx, 0, lz, &"harbour_water", (lx / 3 + lz / 2) % 4)

	# Cobbled dockside apron & raised timber loft floor (z = 0..87, y = 0..6)
	var apron_y := 5
	for lz in range(0, 88):
		for lx in range(0, st.lot.x):
			for ly in range(0, apron_y + 1):
				if ly == apron_y:
					var inside_shed := (lx >= 6 and lx <= 121 and lz >= 6 and lz <= 74)
					if inside_shed:
						st.put_g(lx, ly, lz, &"plank", (lx / 4 + lz) % 4)
					else:
						st.put_g(lx, ly, lz, &"ashlar" if lz >= 85 else &"cobble")
				else:
					st.put_g(lx, ly, lz, &"ashlar" if lz >= 85 else &"dstone")

	# 1) Long Timber-Truss Ropewalk & Sail Loft Shed (Back wall z=6..8, West wall x=6..8, Open sunlit East/South facade!)
	var wall_h := 38
	# Stone plinth + timber-framed back wall (z = 6..8)
	for lx in range(6, 122):
		for ly in range(apron_y + 1, apron_y + wall_h + 1):
			var is_post := ((lx - 6) % 19 == 0) or lx == 121
			var is_beam := (ly == apron_y + 14 or ly == apron_y + 28 or ly == apron_y + wall_h)
			var is_plinth := (ly <= apron_y + 8)
			if is_post or is_beam:
				st.fill_box_g(Vector3i(lx, ly, 6), Vector3i(lx, ly, 8), &"doak", 0)
			elif is_plinth:
				st.fill_box_g(Vector3i(lx, ly, 6), Vector3i(lx, ly, 8), &"ashlar")
			else:
				st.fill_box_g(Vector3i(lx, ly, 6), Vector3i(lx, ly, 7), &"oak", 2 if (ly % 3 == 0) else 0)

	# West timber-framed wall (x = 6..8, z = 6..74) with tall arched dockside windows
	for lz in range(6, 75):
		for ly in range(apron_y + 1, apron_y + wall_h + 1):
			var is_post := ((lz - 6) % 17 == 0) or lz == 74
			var is_win := (ly >= apron_y + 12 and ly <= apron_y + 26) and ((lz >= 14 and lz <= 28) or (lz >= 46 and lz <= 60))
			if is_post or ly == apron_y + wall_h:
				st.fill_box_g(Vector3i(6, ly, lz), Vector3i(8, ly, lz), &"doak", 0)
			elif ly <= apron_y + 8:
				st.fill_box_g(Vector3i(6, ly, lz), Vector3i(8, ly, lz), &"ashlar")
			elif is_win:
				if (lz % 4 == 0) or (ly % 5 == 0):
					st.put_g(7, ly, lz, &"doak", 1)
				else:
					st.put_g(7, ly, lz, &"glass_pane", 0)
			else:
				st.fill_box_g(Vector3i(6, ly, lz), Vector3i(7, ly, lz), &"oak", 1)

	# Front eave columns along z = 72..74 (wide central bay open for unobstructed view of mainsails & hawsers!)
	for col_x: int in [6, 36, 120]:
		st.fill_box_g(Vector3i(col_x, apron_y + 1, 72), Vector3i(col_x + 2, apron_y + wall_h, 74), &"doak", 0)
	st.fill_box_g(Vector3i(6, apron_y + wall_h - 1, 72), Vector3i(122, apron_y + wall_h + 1, 74), &"doak", 0)

	# Hammer-Beam Timber Roof Trusses (spanning z = 6..74, omitting center rafters above heraldic sail!) & Cutaway Slate Roof!
	var roof_base := apron_y + wall_h + 1
	var peak_z := 40
	var peak_h := 22
	for tx: int in [6, 25, 44, 101, 120]:
		# Tie-beam + king post + angled rafters (strictly 6-connected!)
		st.fill_box_g(Vector3i(tx, roof_base - 1, 8), Vector3i(tx + 1, roof_base, 73), &"doak", 0)
		st.fill_box_g(Vector3i(tx, roof_base, peak_z), Vector3i(tx + 1, roof_base + peak_h, peak_z + 1), &"doak", 0)
		st.tube_g(Vector3(float(tx), float(roof_base), 7.0), Vector3(float(tx), float(roof_base + peak_h), float(peak_z)), 0.9, 0.9, &"doak")
		st.tube_g(Vector3(float(tx), float(roof_base), 73.0), Vector3(float(tx), float(roof_base + peak_h), float(peak_z)), 0.9, 0.9, &"doak")
		# Knee braces
		st.line6_g(Vector3i(tx, roof_base - 8, 9), Vector3i(tx, roof_base - 1, 18), &"oak", 0)
		st.line6_g(Vector3i(tx, roof_base - 8, 72), Vector3i(tx, roof_base - 1, 63), &"oak", 0)
	# Rear-only half-trusses at x=63 and x=82 supporting the back slate roof without crossing in front of the sail!
	for rtx: int in [63, 82]:
		st.tube_g(Vector3(float(rtx), float(roof_base), 7.0), Vector3(float(rtx), float(roof_base + peak_h), float(peak_z)), 0.9, 0.9, &"doak")
		st.line6_g(Vector3i(rtx, roof_base - 8, 9), Vector3i(rtx, roof_base - 1, 18), &"oak", 0)

	# Cutaway pitched slate roof covering the rear slope (`z = 4..41`) + ridge beam so sunlight floods the loft!
	for lz in range(4, peak_z + 2):
		var frac := float(lz - 4) / float(peak_z - 4)
		var ry := roof_base + int(round(frac * float(peak_h)))
		for lx in range(4, 124):
			st.fill_box_g(Vector3i(lx, ry, lz), Vector3i(lx, ry + 1, lz), &"slate", (lx / 3 + lz) % 4)
	st.fill_box_g(Vector3i(4, roof_base + peak_h + 1, peak_z - 1), Vector3i(123, roof_base + peak_h + 3, peak_z + 1), &"sridge", 0)

	# 2) STRETCHED HEMP HAWSER ROPEWALK RIGGING FRAMES (Rear bay x = 14..112, z = 14..32)!
	# Spinning Head-Jack Frame (West x = 14..22, z = 14..30) with spoked crank wheel
	st.fill_box_g(Vector3i(15, apron_y + 1, 15), Vector3i(19, apron_y + 16, 29), &"doak", 0)
	# Spoked rope-twisting wheel on West side of head-jack
	for deg_i in range(0, 360, 15):
		var rad := deg_to_rad(float(deg_i))
		var wy := apron_y + 11 + int(round(sin(rad) * 5.0))
		var wz := 22 + int(round(cos(rad) * 5.0))
		st.put_g(20, wy, wz, &"oak", 1)
		st.put_g(19, wy, wz, &"oak", 0)
	st.line6_g(Vector3i(20, apron_y + 6, 22), Vector3i(20, apron_y + 16, 22), &"iron", 0)
	st.line6_g(Vector3i(20, apron_y + 11, 17), Vector3i(20, apron_y + 11, 27), &"iron", 0)

	# Tail-Sledge Tension Frame (East x = 104..112, z = 15..29) loaded with stone tension weights!
	st.fill_box_g(Vector3i(104, apron_y + 1, 15), Vector3i(111, apron_y + 15, 29), &"doak", 0)
	st.fill_box_g(Vector3i(106, apron_y + 4, 18), Vector3i(110, apron_y + 9, 26), &"dstone", 1)

	# 7 Notched Timber Trestle Supports along the 88-voxel ropewalk span (strictly supporting the 3 stretched hawsers!)
	for tx: int in [26, 38, 50, 62, 74, 86, 98]:
		st.fill_box_g(Vector3i(tx, apron_y + 1, 16), Vector3i(tx + 1, apron_y + 13, 17), &"oak", 0)
		st.fill_box_g(Vector3i(tx, apron_y + 1, 27), Vector3i(tx + 1, apron_y + 13, 28), &"oak", 0)
		st.fill_box_g(Vector3i(tx, apron_y + 11, 16), Vector3i(tx + 1, apron_y + 12, 28), &"plank", 0)

	# 3 Taut Parallel Stretched Hemp Hawsers running continuously x = 19..104 (strictly matte non-swaying CLOTH!)
	for hz: int in [18, 22, 26]:
		var hy := apron_y + 13
		for lx in range(19, 105):
			var twist := (lx / 2 + hz) % 4
			st.put_g(lx, hy, hz, &"rope", twist)
			if hz == 22:
				st.put_g(lx, hy + 1, hz, &"rope", (twist + 1) % 4)  # thick main anchor cable!

	# Wooden Pulley-Blocks & Iron Sheaves Rack hung along West wall (x = 9..13, z = 34..64)
	st.fill_box_g(Vector3i(9, apron_y + 14, 34), Vector3i(11, apron_y + 15, 64), &"doak", 0)
	for bz: int in [38, 46, 54, 61]:
		st.fill_box_g(Vector3i(10, apron_y + 10, bz - 1), Vector3i(12, apron_y + 14, bz + 2), &"seasoned_oak", 0)
		st.put_g(11, apron_y + 12, bz, &"iron", 1)
		st.line6_g(Vector3i(11, apron_y + 1, bz), Vector3i(11, apron_y + 10, bz), &"rope", 0)
	# Heavy Coiled Hemp Rope Reels on floor beside ropewalk (x = 16..34, z = 44..64)
	for rx: int in [18, 30]:
		for rz: int in [46, 58]:
			for dy in range(0, 7):
				for dz in range(-4, 5):
					for dx in range(-4, 5):
						var d2 := dx * dx + dz * dz
						if d2 <= 18 and d2 >= 4:
							st.put_g(rx + dx, apron_y + 1 + dy, rz + dz, &"rope", (dx + dy + dz) % 4)

	# 3) SAILMAKER'S SEWING BENCH & FOLDED STRIPED MATTE LINEN MAINSAILS (Center/East x = 48..112, z = 40..66)!
	for leg_x: int in [50, 78, 108]:
		for leg_z: int in [42, 62]:
			st.fill_box_g(Vector3i(leg_x, apron_y + 1, leg_z), Vector3i(leg_x + 2, apron_y + 8, leg_z + 2), &"doak", 0)
	st.fill_box_g(Vector3i(48, apron_y + 9, 41), Vector3i(111, apron_y + 10, 65), &"plank", 0)

	# Huge Folded Red-and-Cream Striped Linen Mainsail draped across the sewing bench (strictly matte §3.4!)
	for lx in range(52, 104):
		var stripe_red := ((lx - 52) / 6) % 2 == 0
		var sg: StringName = &"sail_red" if stripe_red else &"canvas"
		for lz in range(43, 63):
			# Multi-layered folded cloth thickness with stepped pleated creases
			var fold_h := 3 if (lz >= 46 and lz <= 60) else 2
			if lx >= 62 and lx <= 94 and lz >= 49 and lz <= 57:
				fold_h = 4
			for dy in range(1, fold_h + 1):
				var shade := 1 if (dy == fold_h and (lx + lz) % 4 == 0) else (2 if (lx % 6 == 0) else 0)
				st.put_g(lx, apron_y + 10 + dy, lz, sg, shade)
		# Draped overhang hanging cleanly over front edge of sewing bench (6-connected down z=65!)
		if lx >= 56 and lx <= 98:
			for drop_y in range(apron_y + 4, apron_y + 12):
				st.put_g(lx, drop_y, 65, sg, 0)
	# Sailmaker's stitched bolt-rope hem & brass grommets along sail edge
	st.fill_box_g(Vector3i(52, apron_y + 12, 43), Vector3i(103, apron_y + 12, 43), &"rope", 0)
	for gx: int in [56, 68, 80, 92, 100]:
		st.put_g(gx, apron_y + 13, 44, &"brass", 1)

	# Live HeraldryGenerator Warship Display Mainsail hung from yardarm on the rear wall (`x = 58..88, z = 9`)!
	st.fill_box_g(Vector3i(54, apron_y + 34, 8), Vector3i(92, apron_y + 35, 10), &"oak", 0)  # Horizontal oak yardarm
	_stamp_heraldry_mainsail_on_wall(st, 59, apron_y + 34, 9, arms, 29, 24)

	# Rolled Tarred Canvas Bolts & Blue-Striped Sail Rolls stacked near dock front (x = 46..84, z = 75..83)
	for roll_i in 4:
		var rx0 := 48 + roll_i * 10
		var cg: StringName = &"tarred_canvas" if (roll_i % 2 == 0) else (&"sail_blue" if roll_i == 1 else &"canvas")
		for dy in range(0, 4):
			for dx in range(0, 6):
				if not ((dx == 0 or dx == 5) and (dy == 0 or dy == 3)):
					st.fill_box_g(Vector3i(rx0 + dx, apron_y + 1 + dy, 75), Vector3i(rx0 + dx, apron_y + 1 + dy, 83), cg, (dy + roll_i) % 3)
		# Iron strapping bands holding rolled canvas
		st.fill_box_g(Vector3i(rx0 + 1, apron_y + 1, 77), Vector3i(rx0 + 4, apron_y + 4, 77), &"rope", 1)
		st.fill_box_g(Vector3i(rx0 + 1, apron_y + 1, 81), Vector3i(rx0 + 4, apron_y + 4, 81), &"rope", 1)

	# Hanging Sail-Loft Oil Lanterns attached cleanly to rafters (6-connected iron chain down from truss!)
	for lx_l: int in [44, 101]:
		st.line6_g(Vector3i(lx_l, roof_base - 1, 48), Vector3i(lx_l, apron_y + 26, 48), &"iron", 0)
		st.fill_box_g(Vector3i(lx_l - 1, apron_y + 23, 47), Vector3i(lx_l + 1, apron_y + 25, 49), &"lantern_warm", 0)
		st.fill_box_g(Vector3i(lx_l - 1, apron_y + 26, 47), Vector3i(lx_l + 1, apron_y + 26, 49), &"iron", 1)
		st.fill_box_g(Vector3i(lx_l - 1, apron_y + 22, 47), Vector3i(lx_l + 1, apron_y + 22, 49), &"iron", 0)
		st.add_light(Vector3(st.wp(lx_l, apron_y + 24, 48)) + Vector3(0.5, 0.5, 0.5), &"LAMP", 2.1, 11.0)

	st.door_world_pos = st.wp(64, apron_y + 1, 84)
	st.walk_start_world = st.wp(24, apron_y + 1, 82)
	st.walk_target_world = st.wp(108, apron_y + 1, 82)
	st.walk_waypoints_world = [st.wp(24, apron_y + 1, 82), st.wp(40, apron_y + 1, 36), st.wp(108, apron_y + 1, 82)]
	st.anchors = {
		"ropewalk_frame": st.wp(60, apron_y + 13, 22),
		"sail_sewing_bench": st.wp(78, apron_y + 12, 53),
		"heraldic_mainsail": st.wp(73, apron_y + 22, 10),
	}
	st.interactables = [
		{"id": &"sail_loft_bench", "kind": &"sail_rigging_loft", "world_pos": st.wp(78, apron_y + 12, 53), "stand_pos": st.wp(78, apron_y + 1, 68)},
		{"id": &"hawser_ropewalk", "kind": &"ropewalk_frame", "world_pos": st.wp(60, apron_y + 13, 22), "stand_pos": st.wp(60, apron_y + 1, 34)},
	]


# ===================================================================== 3. admiralty_prize_court_office

static func _build_admiralty_prize_court_office(st: _ShipBuildState) -> void:
	var arms: Dictionary = st.plan["arms"]
	st.fill_ground_pad(&"ashlar", &"dstone")

	# Checkerboard mahogany-parquet & polished slate Admiralty Chamber floor (y = 0..2)
	var fl_y := 2
	for lz in range(4, 98):
		for lx in range(4, 116):
			var in_room := (lx >= 8 and lx <= 111 and lz >= 8 and lz <= 92)
			for ly in range(0, fl_y + 1):
				if ly == fl_y and in_room:
					var chk := ((lx / 6) + (lz / 6)) % 2 == 0
					st.put_g(lx, ly, lz, &"mahogany" if chk else &"slate", (lx + lz) % 3)
				else:
					st.put_g(lx, ly, lz, &"ashlar" if (ly == fl_y) else &"dstone")

	# Crimson velvet Admiralty runner carpet leading to chart table & judge's dais (strictly matte §3.4!)
	st.fill_box_g(Vector3i(48, fl_y + 1, 14), Vector3i(72, fl_y + 1, 88), &"velvet_crimson", 0)
	st.fill_box_g(Vector3i(48, fl_y + 1, 14), Vector3i(49, fl_y + 1, 88), &"her_fringe", 0)
	st.fill_box_g(Vector3i(71, fl_y + 1, 14), Vector3i(72, fl_y + 1, 88), &"her_fringe", 0)

	# Cutaway Stone & Mahogany Panelled Walls (Back z = 6..10, West x = 6..10) up to y = 52
	var wall_h := 50
	for lx in range(6, 114):
		for ly in range(fl_y + 1, fl_y + wall_h + 1):
			var wainscoting := (ly <= fl_y + 16)
			var pilaster := ((lx - 6) % 21 == 0) or lx == 113
			if pilaster or ly == fl_y + wall_h:
				st.fill_box_g(Vector3i(lx, ly, 6), Vector3i(lx, ly, 10), &"mahogany" if wainscoting else &"ashlar", 0)
			elif wainscoting:
				st.fill_box_g(Vector3i(lx, ly, 7), Vector3i(lx, ly, 10), &"mahogany", (lx / 5) % 4)
			else:
				st.fill_box_g(Vector3i(lx, ly, 6), Vector3i(lx, ly, 9), &"ashlar", (ly / 4 + lx / 6) % 4)
	# Gilded cornice moulding
	st.fill_box_g(Vector3i(6, fl_y + 17, 10), Vector3i(113, fl_y + 18, 10), &"brass", 1)

	# West Wall (x = 6..10, z = 6..92) with Twin Arched Harbour Windows showing blue sea glass!
	for lz in range(6, 93):
		for ly in range(fl_y + 1, fl_y + wall_h + 1):
			var win_a := (lz >= 24 and lz <= 42 and ly >= fl_y + 18 and ly <= fl_y + 38)
			var win_b := (lz >= 58 and lz <= 76 and ly >= fl_y + 18 and ly <= fl_y + 38)
			if win_a or win_b:
				var is_mullion := (lz % 6 == 0) or (ly == fl_y + 28)
				st.put_g(8, ly, lz, &"mahogany" if is_mullion else &"glass_pane", 1)
			elif ly <= fl_y + 16:
				st.fill_box_g(Vector3i(7, ly, lz), Vector3i(10, ly, lz), &"mahogany", (lz / 5) % 4)
			else:
				st.fill_box_g(Vector3i(6, ly, lz), Vector3i(9, ly, lz), &"ashlar")

	# 1) Grand Live HeraldryGenerator Admiralty Naval Flag hung on Back Wall (x = 49..71, top_y = 48, z = 10)
	_stamp_heraldry_wall_banner(st, 49, fl_y + 46, 10, Vector3i(0, 0, 1), arms)

	# 2) Framed Portolan Sea-Chart Table & Wax-Sealed Letter of Marque Scroll (Center x = 38..82, z = 40..68)!
	for lx_t: int in [40, 78]:
		for lz_t: int in [42, 64]:
			st.fill_box_g(Vector3i(lx_t, fl_y + 1, lz_t), Vector3i(lx_t + 2, fl_y + 12, lz_t + 2), &"mahogany", 0)
			st.fill_box_g(Vector3i(lx_t, fl_y + 1, lz_t), Vector3i(lx_t + 2, fl_y + 2, lz_t + 2), &"brass", 0)
	# Mahogany table apron & carved oak top
	st.fill_box_g(Vector3i(38, fl_y + 12, 40), Vector3i(82, fl_y + 14, 68), &"mahogany", 0)
	st.fill_box_g(Vector3i(39, fl_y + 14, 41), Vector3i(81, fl_y + 14, 67), &"brass", 0)  # inlaid brass border!
	st.fill_box_g(Vector3i(40, fl_y + 14, 42), Vector3i(80, fl_y + 14, 66), &"mahogany", 2)

	# Framed Portolan Sea-Chart Spread across the left two-thirds of the table (x = 42..67, z = 44..64)
	for lx in range(42, 68):
		for lz in range(44, 65):
			var is_coast := (lx <= 48 and lz <= 54) or (lx >= 62 and lz >= 55)
			var is_rhumb := (lx == 55 or lz == 54 or absi((lx - 55) - (lz - 54)) == 0)
			var g: StringName = &"parchment" if is_coast else (&"sail_red" if is_rhumb else &"harbour_water")
			st.put_g(lx, fl_y + 15, lz, g, 0)
	# Brass parallel dividers & compass weights pinning the chart corners
	for cp: Vector3i in [Vector3i(42, fl_y + 16, 44), Vector3i(67, fl_y + 16, 44), Vector3i(42, fl_y + 16, 64), Vector3i(67, fl_y + 16, 64)]:
		st.put_g(cp.x, cp.y, cp.z, &"brass", 2)

	# Crown Letter of Marque Scroll with Prominent Crimson Wax Seal (x = 70..79, z = 46..62)!
	st.fill_box_g(Vector3i(70, fl_y + 15, 47), Vector3i(79, fl_y + 15, 61), &"parchment", 0)
	st.fill_box_g(Vector3i(70, fl_y + 16, 46), Vector3i(79, fl_y + 16, 47), &"parchment", 2)  # rolled scroll top
	st.fill_box_g(Vector3i(70, fl_y + 16, 61), Vector3i(79, fl_y + 16, 62), &"parchment", 2)  # rolled scroll bottom
	# Crimson Royal Wax Seal & hanging ribbon
	st.fill_box_g(Vector3i(74, fl_y + 16, 55), Vector3i(77, fl_y + 17, 58), &"wax_crimson", 1)
	st.fill_box_g(Vector3i(75, fl_y + 16, 59), Vector3i(76, fl_y + 16, 60), &"sail_red", 0)
	# Brass inkwell & white feather quill
	st.fill_box_g(Vector3i(71, fl_y + 16, 50), Vector3i(72, fl_y + 17, 51), &"brass", 1)
	st.line6_g(Vector3i(72, fl_y + 17, 51), Vector3i(75, fl_y + 22, 48), &"her_argent", 1)

	# 3) Burnished Brass Ship's Binnacle Compass Stand (West-Front x = 18..30, z = 54..66)!
	st.fill_box_g(Vector3i(20, fl_y + 1, 56), Vector3i(28, fl_y + 3, 64), &"mahogany", 0)
	st.fill_box_g(Vector3i(22, fl_y + 4, 58), Vector3i(26, fl_y + 16, 62), &"mahogany", 2)
	st.fill_box_g(Vector3i(21, fl_y + 16, 57), Vector3i(27, fl_y + 17, 63), &"brass", 1)
	# Domed brass binnacle hood with glowing illuminated compass rose face
	st.fill_box_g(Vector3i(22, fl_y + 18, 58), Vector3i(26, fl_y + 23, 62), &"brass", 2)
	st.fill_box_g(Vector3i(23, fl_y + 19, 62), Vector3i(25, fl_y + 21, 62), &"lantern_warm", 0)
	# Twin iron Kelvin compensating spheres mounted on brass side arms!
	st.fill_box_g(Vector3i(19, fl_y + 18, 60), Vector3i(21, fl_y + 18, 60), &"brass", 0)
	st.fill_box_g(Vector3i(17, fl_y + 17, 59), Vector3i(19, fl_y + 19, 61), &"sail_red", 0)
	st.fill_box_g(Vector3i(27, fl_y + 18, 60), Vector3i(29, fl_y + 18, 60), &"brass", 0)
	st.fill_box_g(Vector3i(29, fl_y + 17, 59), Vector3i(31, fl_y + 19, 61), &"sail_blue", 0)
	st.add_light(Vector3(st.wp(24, fl_y + 21, 63)) + Vector3(0.5, 0.5, 0.5), &"LAMP", 1.5, 7.5)

	# 4) Open Iron-Strapped Oak Prize-Chest of Captured Silver Ingots & Gold Doubloons (East x = 88..106, z = 48..66)!
	st.fill_box_g(Vector3i(89, fl_y + 1, 50), Vector3i(105, fl_y + 10, 62), &"doak", 0)
	# Iron corner straps & brass lock plate
	for sx: int in [89, 97, 105]:
		st.fill_box_g(Vector3i(sx, fl_y + 1, 50), Vector3i(sx, fl_y + 10, 62), &"iron", 0)
	st.fill_box_g(Vector3i(96, fl_y + 7, 62), Vector3i(98, fl_y + 9, 62), &"brass", 2)
	# Open chest lid swung back against rear hinges (z = 48..50, y = 11..19)
	st.fill_box_g(Vector3i(89, fl_y + 11, 48), Vector3i(105, fl_y + 18, 50), &"doak", 1)
	for sx: int in [89, 97, 105]:
		st.fill_box_g(Vector3i(sx, fl_y + 11, 48), Vector3i(sx, fl_y + 18, 50), &"iron", 1)
	# Overflowing mound of captured silver ingots, gold doubloons & prize cup!
	st.fill_box_g(Vector3i(91, fl_y + 9, 52), Vector3i(103, fl_y + 12, 60), &"silver", 1)
	st.fill_box_g(Vector3i(93, fl_y + 12, 53), Vector3i(101, fl_y + 13, 59), &"gold", 1)
	st.fill_box_g(Vector3i(95, fl_y + 13, 54), Vector3i(99, fl_y + 14, 57), &"silver", 0)
	# Stacked silver bullion bars beside chest on floor
	st.fill_box_g(Vector3i(91, fl_y + 1, 64), Vector3i(95, fl_y + 3, 66), &"silver", 1)
	st.fill_box_g(Vector3i(97, fl_y + 1, 64), Vector3i(101, fl_y + 2, 66), &"gold", 1)

	# 5) Admiralty Prize Judge's Dais & Wall Sconce Lanterns (Back z = 12..24)
	st.fill_box_g(Vector3i(28, fl_y + 1, 12), Vector3i(92, fl_y + 4, 24), &"mahogany", 0)
	st.fill_box_g(Vector3i(38, fl_y + 5, 16), Vector3i(82, fl_y + 15, 22), &"mahogany", 2)
	st.fill_box_g(Vector3i(38, fl_y + 15, 16), Vector3i(82, fl_y + 16, 23), &"brass", 1)
	# Twin Brass Wall Sconces flanking the Admiralty Banner
	for sx_l: int in [34, 86]:
		st.fill_box_g(Vector3i(sx_l, fl_y + 30, 10), Vector3i(sx_l + 1, fl_y + 32, 13), &"brass", 1)
		st.fill_box_g(Vector3i(sx_l, fl_y + 33, 12), Vector3i(sx_l + 1, fl_y + 36, 13), &"lantern_warm", 0)
		st.add_light(Vector3(st.wp(sx_l, fl_y + 35, 14)) + Vector3(0.5, 0.5, 0.5), &"LAMP", 2.2, 11.5)

	st.door_world_pos = st.wp(60, fl_y + 1, 90)
	st.walk_start_world = st.wp(60, fl_y + 1, 88)
	st.walk_target_world = st.wp(60, fl_y + 1, 70)
	st.walk_waypoints_world = [st.wp(60, fl_y + 1, 88), st.wp(60, fl_y + 1, 70), st.wp(34, fl_y + 1, 60), st.wp(86, fl_y + 1, 60)]
	st.anchors = {
		"chart_table": st.wp(60, fl_y + 15, 54),
		"binnacle_compass": st.wp(24, fl_y + 20, 60),
		"prize_chest": st.wp(97, fl_y + 12, 56),
		"admiralty_flag": st.wp(60, fl_y + 32, 11),
	}
	st.interactables = [
		{"id": &"marque_chart_table", "kind": &"admiralty_marque_desk", "world_pos": st.wp(60, fl_y + 15, 54), "stand_pos": st.wp(60, fl_y + 1, 72)},
		{"id": &"prize_silver_chest", "kind": &"prize_court_vault", "world_pos": st.wp(97, fl_y + 12, 56), "stand_pos": st.wp(97, fl_y + 1, 68)},
	]


# ===================================================================== 4. careening_beach_and_pitch_cauldron

static func _build_careening_beach_and_pitch_cauldron(st: _ShipBuildState) -> void:
	var arms: Dictionary = st.plan["arms"]
	st.fill_harbour_and_quay_pad(70)

	# 1) Gently Sloping Shingled Tidal Beach (z = 0..70) descending smoothly into turquoise tidal surf (z = 70..111)
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			var shore_z := 70 + int(round(sin(float(lx) * 0.09) * 3.0))
			if lz < shore_z:
				var frac := float(lz) / float(maxi(1, shore_z))
				var hill_y := clampi(int(round(lerpf(9.0, 1.0, frac))), 1, 9)
				var patch := ((lx / 5) * 3 + (lz / 4) * 5) % 7
				for ly in range(0, hill_y + 1):
					if ly == hill_y:
						var p := st.wp(lx, ly, lz)
						if lz >= shore_z - 9:
							st.put_w(p, st.pal.ppick(&"wet_sand", p.x, p.y, p.z, 6.0))
						elif patch <= 2:
							st.put_w(p, st.pal.ppick(&"beach_shingle", p.x, p.y, p.z, 7.0))
						else:
							st.put_w(p, st.pal.ppick(&"sand", p.x, p.y, p.z, 8.0))
					else:
						st.put_g(lx, ly, lz, &"beach_shingle" if ly > 2 else &"dstone", 1)
			else:
				# Lapping turquoise-blue surf & wide curling white tide-line foam!
				if lz <= shore_z + 3:
					st.put_g(lx, 0, lz, &"sea_foam", (lx + lz) % 3)
					if lz <= shore_z + 1:
						st.put_g(lx, 1, lz, &"sea_foam", 0)
				elif lz >= shore_z + 10 and lz <= shore_z + 12 and ((lx / 3) % 2 == 0):
					st.put_g(lx, 0, lz, &"sea_foam", 1)
				elif (lx * 3 + lz * 5) % 14 == 0:
					st.put_g(lx, 0, lz, &"water_glint", 0)
				else:
					st.put_g(lx, 0, lz, &"harbour_water", (lx / 4 + lz / 2) % 4)

	# Coastal boulders & draped tidal kelp along the West foreshore (x = 2..16, z = 14..78)
	for bp: Array in [[8, 22, 5], [11, 56, 6], [6, 70, 5], [118, 66, 5]]:
		var bx := int(bp[0])
		var bz := int(bp[1])
		var br := int(bp[2])
		var base_y := clampi(int(round(lerpf(9.0, 1.0, float(bz) / 76.0))), 1, 9)
		for dy in range(0, br + 2):
			for dz in range(-br, br + 1):
				for dx in range(-br, br + 1):
					if dx * dx + dz * dz + dy * dy <= br * br:
						var g: StringName = &"kelp_green" if (dy <= 2 and bz >= 54 and (dx + dz) % 3 == 0) else &"coastal_rock"
						st.put_g(bx + dx, base_y + dy, bz + dz, g)

	# 2) HERO SCULPT: Canted Caravel/Cog Hull Careened at ~32° on the Shingled Beach! (x = 18..76, z = 24..68)
	# Hull length runs along X (`x = 20..74`), heeled over toward -Z so its barnacle-fouled & newly pitched bottom faces the camera (+Z)!
	var hull_x0 := 20
	var hull_x1 := 74
	var hull_cz := 46
	var base_beach_y := 5
	for lx in range(hull_x0, hull_x1 + 1):
		var u := float(lx - hull_x0) / float(hull_x1 - hull_x0)
		var beam := clampi(int(round(3.0 + 13.5 * pow(sin(u * PI), 0.70))), 3, 16)
		var keel_y := base_beach_y + 2
		# Rest lower port bilge directly onto beach cribbing timbers so 100% grounded!
		if lx % 4 == 0:
			st.fill_box_g(Vector3i(lx, 2, hull_cz - 5), Vector3i(lx + 1, keel_y + 2, hull_cz + 3), &"doak", 0)
		# Canted cross-section: rotate local (y_local, z_local) by ~34 degrees (cos=0.83, sin=0.56)
		for dy_l in range(0, 18):
			var yf := float(dy_l) / 17.0
			var half_w := clampi(int(round(1.5 + float(beam - 1) * pow(yf, 0.58))), 1, beam)
			# Solidify underside & hull sides cleanly in canted coordinates
			for side_z in range(-half_w, half_w + 1):
				var is_shell := (dy_l <= 3) or (absi(side_z) >= half_w - 1) or (dy_l == 14)
				if not is_shell:
					continue
				# Rotate (side_z, dy_l) so bottom tilts UP toward +Z (facing the viewer!)
				var rot_y := keel_y + int(round(float(dy_l) * 0.80 + float(side_z) * 0.56)) + 5
				var rot_z := hull_cz + int(round(float(side_z) * 0.80 - float(dy_l) * 0.56))
				if rot_y < 1:
					continue
				var grp: StringName = &"oak"
				var sh := (lx / 3 + dy_l) % 4
				if dy_l <= 9 and side_z >= -1:
					# Exposed underwater hull bottom facing viewer: LEFT half freshly pitched glossy black, RIGHT half encrusted with pale barnacles & green kelp!
					if lx < 47:
						grp = &"fresh_pitch"
						sh = (lx + dy_l) % 3
					else:
						var f_hash := (lx * 7 + dy_l * 11 + side_z * 3) % 7
						grp = &"kelp_green" if f_hash <= 2 else (&"barnacle_crust" if f_hash <= 5 else &"tarred_oak")
						sh = f_hash % 3
				elif dy_l == 14:
					grp = &"plank"
				elif dy_l >= 16:
					grp = &"doak"
				st.put_g(lx, rot_y, rot_z, grp, sh)
				st.put_g(lx, rot_y - 1, rot_z, grp, sh)  # double-thick canted strakes -> zero diagonal holes!

	# Canted Stempost (East prow x = 74..80) & Rudder Sternpost (West x = 14..20)
	st.tube_g(Vector3(73.0, float(base_beach_y + 6), float(hull_cz)), Vector3(79.0, float(base_beach_y + 22), float(hull_cz - 5)), 1.5, 1.1, &"doak")
	st.tube_g(Vector3(21.0, float(base_beach_y + 7), float(hull_cz)), Vector3(16.0, float(base_beach_y + 24), float(hull_cz - 6)), 1.6, 1.2, &"doak")

	# Canted Mast angled down toward the beach capstan bollard with heavy careening halyard ropes!
	st.tube_g(Vector3(47.0, float(base_beach_y + 12), float(hull_cz - 3)), Vector3(47.0, float(base_beach_y + 38), float(hull_cz - 24)), 1.4, 0.9, &"oak")
	# Beach Capstan Bollard (x = 45..49, z = 14..18) anchoring the careening haul-down tackle!
	st.fill_box_g(Vector3i(45, 7, 14), Vector3i(49, 14, 18), &"doak", 0)
	st.fill_box_g(Vector3i(44, 12, 16), Vector3i(50, 13, 16), &"iron", 0)
	st.line6_g(Vector3i(47, 13, 16), Vector3i(47, base_beach_y + 37, hull_cz - 23), &"rope", 0)

	# 6 Heavy Diagonal Oak Timber Shores propping up the canted hull solidly from the beach shingle!
	for sh_x: int in [26, 36, 46, 56, 66]:
		st.tube_g(Vector3(float(sh_x), 4.0, float(hull_cz + 16)), Vector3(float(sh_x), float(base_beach_y + 16), float(hull_cz + 6)), 1.1, 0.9, &"seasoned_oak")
		# Cribbing foot-block on beach
		st.fill_box_g(Vector3i(sh_x - 2, 2, hull_cz + 14), Vector3i(sh_x + 2, 5, hull_cz + 18), &"doak", 1)

	# 3) SMOKING IRON PITCH-BOILING CAULDRON OVER GLOWING EMBERS (East Foreshore x = 86..114, z = 34..60)!
	var caul_x := 98
	var caul_z := 46
	var caul_y := 6
	# Stone fire-ring hearth with front (+Z) stoking mouth so blazing orange fire & embers glow dramatically!
	for dz in range(-7, 8):
		for dx in range(-7, 8):
			var d2 := dx * dx + dz * dz
			var front_mouth := (dz >= 4 and absi(dx) <= 3)
			if d2 >= 26 and d2 <= 50 and not front_mouth:
				st.fill_box_g(Vector3i(caul_x + dx, caul_y - 2, caul_z + dz), Vector3i(caul_x + dx, caul_y + 2, caul_z + dz), &"coastal_rock")
			elif d2 < 32:
				# Glowing ember bed & high licking flame tongues beneath cauldron!
				var fire_g: StringName = &"flame_core" if d2 <= 14 else &"pitch_ember"
				var fh := 3 if d2 <= 12 else 2
				st.fill_box_g(Vector3i(caul_x + dx, caul_y - 1, caul_z + dz), Vector3i(caul_x + dx, caul_y + fh, caul_z + dz), fire_g, (dx + dz) % 3)
	# Heavy iron tripod legs & elevated Cast-Iron Pitch Cauldron (y = caul_y+4..caul_y+13) clearly showing fire below!
	for leg_off: Vector2i in [Vector2i(-5, -4), Vector2i(5, -4), Vector2i(-4, 5), Vector2i(4, 5)]:
		st.fill_box_g(Vector3i(caul_x + leg_off.x, caul_y, caul_z + leg_off.y), Vector3i(caul_x + leg_off.x + 1, caul_y + 8, caul_z + leg_off.y + 1), &"iron", 0)
	for dy in range(0, 10):
		var r := 5 if dy < 2 else (6 if dy < 8 else 7)
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= r * r:
					if dy <= 1 or d2 >= (r - 1) * (r - 1) or dy == 9:
						st.put_g(caul_x + dx, caul_y + 4 + dy, caul_z + dz, &"iron", 1 if dy == 9 else 0)
					elif dy <= 7:
						st.put_g(caul_x + dx, caul_y + 4 + dy, caul_z + dz, &"pitch_liquid", (dx + dz) % 3)
	# Long-handled iron pitch ladle resting across cauldron rim
	st.tube_g(Vector3(float(caul_x + 1), float(caul_y + 11), float(caul_z)), Vector3(float(caul_x + 11), float(caul_y + 19), float(caul_z + 5)), 0.7, 0.6, &"oak")
	st.add_light(Vector3(st.wp(caul_x, caul_y + 4, caul_z + 5)) + Vector3(0.5, 0.5, 0.5), &"FIRE", 3.4, 14.0)

	# Continuous 6-Connected Curving Pitch-Smoke Plume rising gracefully from the bubbling cauldron! (ZERO floaters!)
	var prev_sm := Vector3i(caul_x, caul_y + 11, caul_z)
	for sy in range(0, 24):
		var sx := caul_x + int(round(sin(float(sy) * 0.25) * 3.0)) - (sy / 5)
		var sz := caul_z + int(round(cos(float(sy) * 0.22) * 2.0)) - (sy / 7)
		var cur_sm := Vector3i(sx, caul_y + 12 + sy, sz)
		st.line6_g(prev_sm, cur_sm, &"smoke_wisp", sy % 4)
		var puff_r := 1 if sy < 6 else (2 if sy < 17 else 3)
		for dz in range(-puff_r, puff_r + 1):
			for dx in range(-puff_r, puff_r + 1):
				if dx * dx + dz * dz <= puff_r * puff_r:
					st.put_g(cur_sm.x + dx, cur_sm.y, cur_sm.z + dz, &"smoke_wisp", (dx + dz + sy) % 4)
		prev_sm = cur_sm

	# 4) Hooped Pine-Tar Barrels, Oakum Caulking Trestle & Beach Careening Pennant (East x = 82..120, z = 14..32 & 62..72)
	for bp_t: Vector2i in [Vector2i(86, 22), Vector2i(96, 20), Vector2i(106, 24), Vector2i(114, 48)]:
		var by := clampi(int(round(lerpf(9.0, 1.0, float(bp_t.y) / 76.0))), 2, 9)
		for dy in range(0, 9):
			var br := 3 if (dy == 0 or dy == 8) else 4
			for dz in range(-br, br + 1):
				for dx in range(-br, br + 1):
					if dx * dx + dz * dz <= br * br:
						var g: StringName = &"fresh_pitch" if (dy == 8 and dx * dx + dz * dz <= 5) else (&"iron" if (dy == 2 or dy == 6) else &"oak")
						st.put_g(bp_t.x + dx, by + dy, bp_t.y + dz, g)
	# Oakum Caulking Mallets & Fluffy Hemp Tow Trestle (x = 80..94, z = 62..70)
	st.fill_box_g(Vector3i(82, 2, 64), Vector3i(83, 6, 68), &"doak", 0)
	st.fill_box_g(Vector3i(92, 2, 64), Vector3i(93, 6, 68), &"doak", 0)
	st.fill_box_g(Vector3i(80, 7, 63), Vector3i(95, 8, 69), &"plank", 0)
	# Coiled oakum bundles + twin caulking mallets + scrapers
	st.fill_box_g(Vector3i(81, 9, 64), Vector3i(87, 11, 68), &"oakum", 0)
	st.fill_box_g(Vector3i(89, 9, 65), Vector3i(93, 9, 66), &"oak", 0)
	st.fill_box_g(Vector3i(92, 9, 64), Vector3i(94, 10, 67), &"doak", 0)
	st.fill_box_g(Vector3i(89, 9, 68), Vector3i(93, 9, 68), &"steel", 1)  # barnacle scraper!

	# Careening Beach Admiralty Pennant Staff (x = 114, z = 22) with live HeraldryGenerator crest (matte §3.4!)
	st.fill_box_g(Vector3i(114, 6, 22), Vector3i(115, 42, 23), &"oak", 0)
	st.fill_box_g(Vector3i(114, 43, 22), Vector3i(115, 44, 23), &"brass", 2)
	_stamp_heraldry_flag_on_staff(st, 113, 41, 22, Vector3i(-1, 0, 0), arms, 18, 12)

	st.door_world_pos = st.wp(82, 4, 72)
	st.walk_start_world = st.wp(16, 4, 72)
	st.walk_target_world = st.wp(112, 4, 72)
	st.walk_waypoints_world = [st.wp(16, 4, 72), st.wp(78, 5, 62), st.wp(112, 4, 72)]
	st.anchors = {
		"canted_hull": st.wp(48, 14, hull_cz),
		"pitch_cauldron": st.wp(caul_x, caul_y + 10, caul_z),
		"caulking_trestle": st.wp(87, 9, 66),
	}
	st.interactables = [
		{"id": &"careen_hull_props", "kind": &"hull_careening_station", "world_pos": st.wp(48, 14, hull_cz), "stand_pos": st.wp(48, 4, hull_cz + 18)},
		{"id": &"boiling_pitch_pot", "kind": &"pitch_cauldron_refit", "world_pos": st.wp(caul_x, caul_y + 10, caul_z), "stand_pos": st.wp(caul_x, 5, caul_z + 10)},
	]


# ===================================================================== Live HeraldryGenerator Sails, Ensigns & Banners (STYLE_RULES §3.4 Matte!)

static func _stamp_heraldry_flag_on_staff(
	st: _ShipBuildState,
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
	# Top gaff rod keeping the naval ensign crisply outstretched & 100% 6-connected to the flagstaff!
	for ci in fw:
		st.put_g(start_x + ci * step_x, top_y + 1, z, &"oak", 0)

	for ri in fh:
		var ly := top_y - ri
		var v_norm := float(ri) / float(maxi(1, fh - 1))
		for ci in fw:
			var u_norm := float(ci) / float(maxi(1, fw - 1))
			# Swallowtail fly notch at outer 20% of ensign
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


static func _stamp_heraldry_mainsail_on_wall(
	st: _ShipBuildState,
	ax: int,
	top_y: int,
	az: int,
	arms: Dictionary,
	sw: int,
	sh: int
) -> void:
	var div := String(arms.get("division", "plain")).to_lower()
	var f1 := String(arms.get("field_primary", "gules")).to_lower()
	var f2 := String(arms.get("field_secondary", f1)).to_lower()
	var ch := String(arms.get("charge", "lion")).to_lower()
	var ct := String(arms.get("charge_tincture", "or")).to_lower()

	var g1: StringName = (HeraldryGenerator.TINCTURE_SPEC.get(f1, HeraldryGenerator.TINCTURE_SPEC["gules"]) as Dictionary)["palette_group"]
	var g2: StringName = (HeraldryGenerator.TINCTURE_SPEC.get(f2, HeraldryGenerator.TINCTURE_SPEC["or"]) as Dictionary)["palette_group"]
	var gc: StringName = (HeraldryGenerator.TINCTURE_SPEC.get(ct, HeraldryGenerator.TINCTURE_SPEC["or"]) as Dictionary)["palette_group"]
	var bmp: Array = HeraldryGenerator.CHARGE_BITMAPS.get(ch, HeraldryGenerator.CHARGE_BITMAPS["lion"])

	for ri in sh:
		var ly := top_y - 1 - ri
		var v_norm := float(ri) / float(maxi(1, sh - 1))
		for ci in sw:
			var u_norm := float(ci) / float(maxi(1, sw - 1))
			var grp: StringName = g1
			var shade := 0
			if ri == 0 or ri == sh - 1 or ci == 0 or ci == sw - 1:
				grp = &"rope"
				shade = 0
			elif ri == 1 or ri == sh - 2 or ci == 1 or ci == sw - 2:
				grp = &"her_fringe"
				shade = 1
			else:
				var use_g2 := _division_hit(div, u_norm, v_norm)
				grp = g2 if use_g2 else g1
				shade = 2 if (ci % 6 == 0) else 0
				if ci >= 5 and ci <= sw - 6 and ri >= 4 and ri <= sh - 5:
					var bx := clampi(int(round(float(ci - 5) * 23.0 / float(maxi(1, sw - 11)))), 0, 23)
					var by := clampi(int(round(float(ri - 4) * 23.0 / float(maxi(1, sh - 9)))), 0, 23)
					var ch_c := String(bmp[by]).substr(bx, 1)
					if ch_c != ".":
						grp = gc
						shade = 1 if ch_c == "+" else (2 if ch_c == "-" else 0)
			st.put_g(ax + ci, ly, az, grp, shade)


static func _stamp_heraldry_wall_banner(
	st: _ShipBuildState,
	ax: int,
	top_y: int,
	az: int,
	normal_dir: Vector3i,
	arms: Dictionary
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

	var bw := 23
	var bh := 28
	if normal_dir == Vector3i(0, 0, 1):
		for bx_off: int in [3, bw - 4]:
			st.fill_box_g(Vector3i(ax + bx_off, top_y, az - 1), Vector3i(ax + bx_off, top_y + 1, az + 1), &"brass", 0)
		st.fill_box_g(Vector3i(ax - 1, top_y, az + 1), Vector3i(ax + bw, top_y + 1, az + 1), &"brass", 1)
		st.put_g(ax - 2, top_y, az + 1, &"gold", 1)
		st.put_g(ax + bw + 1, top_y, az + 1, &"gold", 1)
		for rx_off: int in [3, 8, 11, 14, 19]:
			st.put_g(ax + rx_off, top_y - 1, az + 1, &"gold", 1)

	for row_i in bh:
		var ly := top_y - 2 - row_i
		var v_norm := float(row_i) / float(bh - 1)
		for col_i in bw:
			var u_norm := float(col_i) / float(bw - 1)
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
				if col_i >= 3 and col_i <= bw - 4 and row_i >= 4 and row_i <= 19:
					var bx := clampi(int(round(float(col_i - 3) * 23.0 / float(bw - 7))), 0, 23)
					var by := clampi(int(round(float(row_i - 4) * 23.0 / 15.0)), 0, 23)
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

class _ShipBuildState:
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

	## Thick 6-connected timber beam / stempost / mast / shore connecting `a` to `b`.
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

	func fill_ground_pad(surface_group := &"ashlar", sub_group := &"dstone") -> void:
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

	func fill_harbour_and_quay_pad(water_z0: int) -> void:
		for lz in range(0, lot.z):
			var is_water := lz >= water_z0
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if is_water:
						put_g(lx, ly, lz, &"harbour_deep" if ly >= -3 else &"dstone", (lx + lz) % 3)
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
		res["hash"] = ShipyardVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
