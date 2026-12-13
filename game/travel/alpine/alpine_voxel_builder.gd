class_name AlpineVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Medieval Alpine Mountain Passes, St. Bernard Hospices,
## Avalanche Deflection Wedges, Rescue Mastiffs & Trans-Alpine Mule Trains natively inside
## `game/travel/alpine/`.
##
## Exact 4 snow-capped alpine medieval voxel dioramas (1/16 m voxel scale, 4-way cardinal facing):
##   1. `high_alpine_hospice_and_bell_tower`       — Steep-slate-roofed granite St. Bernard Mountain
##      Hospice half-nestled in sculpted blue-white snowdrifts, glowing warm amber hearth windows,
##      stone Bronze Fog-Bell Tower guiding blizzard travelers, timber snow-shed entrance gallery,
##      and 100% RoT Alpine Hospice Banner (§3.4 matte)!
##   2. `cliffside_mule_train_switchback_pass`     — Craggy vertical granite mountain cliff carved
##      with a cobbled 18% hairpin switchback trail guarded by iron chain handrails & snow-capped
##      cairn milestones, featuring two sure-footed Alpine Pack-Mules laden with crimson Italian
##      silk bales & gleaming Milanese steel armour crates above snowy abyss ledges!
##   3. `avalanche_cornice_and_snow_barrier_wall`  — Steep alpine slope cutaway showing a curling
##      overhanging blue-white Snow Cornice rushing down against three sturdy triangular stone
##      Avalanche Deflection Wedges & braced timber snow-fences shielding a warm covered stone
##      trade gallery safely below, plus brass avalanche warning-horn post!
##   4. `rescue_hound_kennel_and_warming_hearth`   — Cozy timber-and-granite St. Bernard hospice
##      rescue chamber warmed by a roaring amber stone fireplace hearth, featuring two stocky
##      tawny-and-white Alpine Rescue Mastiffs wearing oak-and-brass collar-casks, stacked ash
##      alpenstocks & woven snowshoes, warm matte wool blankets (§3.4), and hospice alms chest!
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
	&"high_alpine_hospice_and_bell_tower",
	&"cliffside_mule_train_switchback_pass",
	&"avalanche_cornice_and_snow_barrier_wall",
	&"rescue_hound_kennel_and_warming_hearth",
]

const ALL_ASSEMBLIES: Array[StringName] = ALL_DIORAMAS

const LOT_SIZES := {
	&"high_alpine_hospice_and_bell_tower":      Vector3i(132, 86, 112),
	&"cliffside_mule_train_switchback_pass":    Vector3i(132, 88, 112),
	&"avalanche_cornice_and_snow_barrier_wall": Vector3i(136, 88, 112),
	&"rescue_hound_kennel_and_warming_hearth":  Vector3i(124, 76, 108),
}

const DEFAULT_BIOME := {
	&"high_alpine_hospice_and_bell_tower":      &"pine_upland",
	&"cliffside_mule_train_switchback_pass":    &"pine_upland",
	&"avalanche_cornice_and_snow_barrier_wall": &"pine_upland",
	&"rescue_hound_kennel_and_warming_hearth":  &"pine_upland",
}

const GROUND_PAD_DEPTH := 10
const CLOTH_ROUGHNESS := 0.92  # Strictly >= 0.85 per STYLE_RULES §3.4
const CLOTH_METALLIC := 0.0    # Strictly == 0.0 per STYLE_RULES §3.4

## Every cloth, banner, silk bale, wool blanket & rope group audited for STYLE_RULES §3.4.
const CLOTH_GROUPS: Array[StringName] = [
	&"silk_crimson",
	&"silk_indigo",
	&"wool_blanket",
	&"hemp_rope",
	&"her_or",
	&"her_argent",
	&"her_gules",
	&"her_azure",
	&"her_vert",
	&"her_sable",
	&"her_purpure",
	&"her_fringe",
]

## Curated high-alpine snow, granite, timber, mastiff, mule & heraldry palette (~164 entries < 255).
const _ALPINE_PALETTE_GROUPS := [
	# Sculpted alpine snowdrifts, glacial shadow snow, translucent glacier ice, granite, cliff rock & slate
	[&"snow_bright",    ["#f6fbff", "#eaf4fc", "#ffffff", "#e0eef9"], 0.0, false, VoxelPalette.Surface.MATTE],
	[&"snow_shade",     ["#bfd8ec", "#accbe4", "#cfe4f4", "#9abce0"], 0.0, false, VoxelPalette.Surface.MATTE],
	[&"glacier_ice",    ["#74c0e4", "#92d4f2", "#58a4cc", "#b0e2f8"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"granite",        ["#767c86", "#666c76", "#888e98", "#565c66"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"dark_cliff",     ["#424852", "#343a44", "#525864", "#282e38"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"coping_stone",   ["#cccac0", "#bcbab0", "#dcdad0", "#aaa89e"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"cobble",         ["#807c76", "#706c66", "#928e86", "#605c56"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"slate",          ["#2c3848", "#3a485c", "#202a38", "#48586e"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"pine_needle",    ["#204632", "#2c5a40", "#163424", "#366c4e"], 0.0, false, VoxelPalette.Surface.LEAF],

	# Alpine timber, snow-shed oak, cozy hearth planks, oak collar-casks, mules & tawny-white Rescue Mastiffs!
	[&"timber_oak",     ["#78502c", "#644022", "#8c6036", "#52341a"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"dark_timber",    ["#3a281c", "#4a3424", "#2c1e14", "#58402c"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"warm_plank",     ["#b88850", "#a27442", "#ca9a60", "#8c6236"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"cask_wood",      ["#90562a", "#a66634", "#78441e"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"mule_coat",      ["#604c3c", "#725c4a", "#4e3c2e", "#826a56"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"mule_muzzle",    ["#ccc0ac", "#b8ac98", "#ded4c2"],            0.0, false, VoxelPalette.Surface.SKIN],
	[&"mastiff_tawny",  ["#ba6a2e", "#ce7c3a", "#a05622", "#dc8c48"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"mastiff_white",  ["#f4eee2", "#e6ded0", "#fcf8f0"],            0.0, false, VoxelPalette.Surface.SKIN],
	[&"animal_dark",    ["#241c18", "#342822", "#16100e"],            0.0, false, VoxelPalette.Surface.SKIN],
	[&"leather",        ["#482a18", "#5c3822", "#361e10"],            0.0, false, VoxelPalette.Surface.WOOD],

	# Forged iron handrails, gleaming Milanese steel armour crates, cast-bronze Fog-Bell, brass horn & gold!
	[&"iron",           ["#323842", "#444c58", "#22262e", "#56606e"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"milan_steel",    ["#b0bac6", "#c8d2de", "#909aa8", "#dee6f0"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"bronze_bell",    ["#a27834", "#bc9244", "#825e24", "#d0a854"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",          ["#cfa032", "#e8b844", "#a27a22"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"gold",           ["#ecc430", "#ffe25e", "#bc941a"],            0.0, false, VoxelPalette.Surface.METAL],

	# Strictly Matte Non-Swaying Cloth: Crimson/Indigo Italian Silk Bales, Alpine Wool Blankets & Hemp Rope (§3.4!)
	[&"silk_crimson",   ["#b81e28", "#d42c36", "#8e141c", "#e24048"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"silk_indigo",    ["#24488e", "#345ea8", "#18326a"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"wool_blanket",   ["#c8422c", "#e4bc64", "#a83220", "#ddd0b8"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"hemp_rope",      ["#c4a66e", "#aa8e5a", "#927848", "#d6ba84"], 0.0, false, VoxelPalette.Surface.CLOTH],

	# All 7 canonical HeraldryGenerator matte non-swaying tincture cloth groups + gold fringe (STYLE_RULES §3.4)
	[&"her_or",         ["#e2b638", "#f8da72", "#a67e1a"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_argent",     ["#ece6d8", "#fcfaf2", "#b4ac9a"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_gules",      ["#a82422", "#cf3c36", "#6d1414"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_azure",      ["#1f4c8f", "#356bba", "#122e59"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_vert",       ["#23693c", "#358c54", "#144224"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_sable",      ["#222228", "#3a3a44", "#101014"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_purpure",    ["#662872", "#8a3e99", "#3f1647"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_fringe",     ["#cfa22c", "#ebd064", "#987216"],            0.0, false, VoxelPalette.Surface.CLOTH],

	# Luminous light-bearing cores ONLY (warm hospice windows, roaring hearth fireplace & snow-shed lanterns!)
	[&"window_glow",    ["#ffda78", "#ffc046", "#ffecaa"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"hearth_fire",    ["#ff8822", "#ffb43e", "#ffe888", "#e65018"], 0.0, true,  VoxelPalette.Surface.GLASS],
	[&"lantern_warm",   ["#ffe890", "#ffbe48", "#fff6cc"],            0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_diorama_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_DIORAMAS:
		return sn
	match s:
		"hospice", "st_bernard", "bell_tower", "fog_bell":
			return &"high_alpine_hospice_and_bell_tower"
		"switchback", "mule_train", "cliff_pass", "pack_mules":
			return &"cliffside_mule_train_switchback_pass"
		"avalanche", "cornice", "deflection_wedges", "snow_barrier":
			return &"avalanche_cornice_and_snow_barrier_wall"
		"kennel", "mastiff", "rescue_hound", "warming_hearth":
			return &"rescue_hound_kennel_and_warming_hearth"
	return &"high_alpine_hospice_and_bell_tower"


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
## strictly matte non-swaying cloth/banners/silk-bales/wool-blankets (STYLE_RULES §3.4).
static func alpine_profile(biome_id: StringName = &"pine_upland", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"pine_upland"
	var pal := VoxelPalette.new(&"empty")
	pal._kit = StringName("alpine_" + String(valid_b))
	for row: Array in _ALPINE_PALETTE_GROUPS:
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


## Pure deterministic planner for all 4 snow-capped alpine hospice & pass dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var did := canonical_diorama_id(spec.get("diorama_id", spec.get("assembly_id", spec.get("kind", spec.get("id", &"high_alpine_hospice_and_bell_tower")))))
	var def_biome: StringName = DEFAULT_BIOME.get(did, &"pine_upland")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 8601))), 8601)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))

	var arms: Dictionary = {}
	var raw_arms: Variant = spec.get("arms", ctx.get("arms", null))
	if raw_arms is Dictionary and not (raw_arms as Dictionary).is_empty():
		var val := HeraldryGenerator.validate_arms(raw_arms as Dictionary)
		if bool(val["rule_of_tincture_ok"]):
			arms = (raw_arms as Dictionary).duplicate(true)
	if arms.is_empty():
		var ent_id := (RealmRng.hash_string("alpine_arms:%s:%d" % [String(did), p_seed]) & 0x7FFFFFFF) + 1
		var pref_charge := "star"
		var pref_field := "gules"
		var pref_sec := "argent"
		var pref_div := "cross"
		var pref_ct := "or"
		match did:
			&"high_alpine_hospice_and_bell_tower":
				pref_charge = "star"
				pref_field = "gules"
				pref_sec = "argent"
				pref_div = "cross"
				pref_ct = "or"
			&"cliffside_mule_train_switchback_pass":
				pref_charge = "crown"
				pref_field = "azure"
				pref_sec = "or"
				pref_div = "chevron"
				pref_ct = "argent"
			&"avalanche_cornice_and_snow_barrier_wall":
				pref_charge = "tower"
				pref_field = "azure"
				pref_sec = "argent"
				pref_div = "per_fess"
				pref_ct = "or"
			&"rescue_hound_kennel_and_warming_hearth":
				pref_charge = "stag"
				pref_field = "gules"
				pref_sec = "argent"
				pref_div = "cross"
				pref_ct = "or"
		arms = HeraldryGenerator.generate_arms(p_seed, ent_id, "imperial", {
			"entity_kind": "faction",
			"entity_name": "St. Bernard Alpine Priorate %s" % String(did),
			"division": pref_div,
			"charge": pref_charge,
			"field_primary": pref_field,
			"field_secondary": pref_sec,
			"charge_tincture": pref_ct,
		})

	var canon_lot: Vector3i = LOT_SIZES.get(did, Vector3i(132, 86, 112))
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


## Builds the planned snow-capped alpine diorama into `world` anchored at `origin` (lot NW corner).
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
	var prof := alpine_profile(biome, &"", str(norm.get("data_dir", "")))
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
		var st := _AlpineBuildState.new(world, pal, prof, norm, origin, canon_lot, pa)
		_dispatch_diorama(did, st)
		return st.finalize()

	var pad := 10
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 8, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _AlpineBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pa)
	_dispatch_diorama(did, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_diorama(did: StringName, st: _AlpineBuildState) -> void:
	match did:
		&"high_alpine_hospice_and_bell_tower":
			_build_high_alpine_hospice_and_bell_tower(st)
		&"cliffside_mule_train_switchback_pass":
			_build_cliffside_mule_train_switchback_pass(st)
		&"avalanche_cornice_and_snow_barrier_wall":
			_build_avalanche_cornice_and_snow_barrier_wall(st)
		&"rescue_hound_kennel_and_warming_hearth":
			_build_rescue_hound_kennel_and_warming_hearth(st)


# ===================================================================== 1. high_alpine_hospice_and_bell_tower

static func _build_high_alpine_hospice_and_bell_tower(st: _AlpineBuildState) -> void:
	var arms: Dictionary = st.plan["arms"]
	st.fill_ground_pad(&"snow_shade", &"dark_cliff")

	# 1) Sculpted High-Altitude Blue-White Snowdrifts & Exposed Alpine Granite Crags
	for lz in range(0, 112):
		for lx in range(0, 132):
			# Gentle alpine saddle rising behind the hospice (lz < 26) and banked snowdrifts around flanks
			var back_rise := maxi(0, (28 - lz) / 2)
			var flank_drift := 0
			if lx < 20:
				flank_drift = (20 - lx) / 3
			elif lx > 110:
				flank_drift = (lx - 110) / 3
			var wave := int(round(sin(float(lx) * 0.08 + float(lz) * 0.05) * 2.2 + cos(float(lz) * 0.09) * 1.4))
			var h := clampi(10 + back_rise + flank_drift + wave, 6, 26)
			# Carve cleared cobbled pilgrim snow-trench footpath leading straight into the snow-shed (lx=42..56, lz=70..111)
			var on_path := (lx >= 42 and lx <= 56 and lz >= 68)
			if on_path:
				h = 9
			# Flat level terrace beneath Hospice & Fog-Bell Tower (lx=14..116, lz=22..72)
			elif lx >= 14 and lx <= 116 and lz >= 22 and lz <= 72:
				h = 11
			for ly in range(0, h + 1):
				var grp: StringName
				if on_path and ly == h:
					grp = &"snow_bright" if ((lx == 42 or lx == 56) and (lz % 3 == 0)) else &"cobble"
				elif ly >= h - 1:
					grp = &"snow_bright" if (ly == h and ((lx + lz) % 5 != 0)) else &"snow_shade"
				elif ly >= h - 3:
					grp = &"snow_shade"
				else:
					grp = &"dark_cliff" if (ly < 4) else &"granite"
				st.put_g(lx, ly, lz, grp, (lx + ly + lz) % 4)

	# 2) Massive Granite St. Bernard Mountain Hospice Hall (lx = 16..80, lz = 24..66, ly = 12..44)
	st.fill_box_g(Vector3i(16, 12, 24), Vector3i(80, 44, 66), &"granite")
	# Heavy dressed granite plinth base & stone corner quoins!
	st.fill_box_g(Vector3i(15, 12, 23), Vector3i(81, 16, 67), &"dark_cliff")
	for qy in range(17, 44, 4):
		st.fill_box_g(Vector3i(15, qy, 23), Vector3i(17, qy + 1, 25), &"coping_stone")
		st.fill_box_g(Vector3i(79, qy, 23), Vector3i(81, qy + 1, 25), &"coping_stone")
		st.fill_box_g(Vector3i(15, qy, 65), Vector3i(17, qy + 1, 67), &"coping_stone")
		st.fill_box_g(Vector3i(79, qy, 65), Vector3i(81, qy + 1, 67), &"coping_stone")
	# Sculpted blue-white wind-piled snowdrifts banked halfway up the windward West & rear walls!
	for lz in range(22, 70):
		for dx in range(0, 10):
			var dh := maxi(0, 12 - dx + ((lz * 3) % 3) - 1)
			if dh > 0:
				st.fill_box_g(Vector3i(15 - dx, 10, lz), Vector3i(15 - dx, 10 + dh, lz), &"snow_bright" if dx < 4 else &"snow_shade")

	# Glowing Warm Amber Leaded Hearth Windows on 2 Stories (South front face lz=66 & West gable!)
	for wx: int in [22, 64]:
		# Ground-floor glowing hearth windows
		st.fill_box_g(Vector3i(wx - 1, 19, 66), Vector3i(wx + 9, 28, 67), &"coping_stone")
		st.fill_box_g(Vector3i(wx, 20, 66), Vector3i(wx + 8, 27, 67), &"window_glow")
		st.fill_box_g(Vector3i(wx + 4, 20, 67), Vector3i(wx + 4, 27, 67), &"iron")
		st.fill_box_g(Vector3i(wx, 23, 67), Vector3i(wx + 8, 24, 67), &"iron")
		st.fill_box_g(Vector3i(wx - 1, 19, 68), Vector3i(wx + 9, 19, 68), &"snow_bright")  # Snow-dusted sill!
		# Second-floor dormitory glowing windows
		st.fill_box_g(Vector3i(wx - 1, 32, 66), Vector3i(wx + 9, 41, 67), &"coping_stone")
		st.fill_box_g(Vector3i(wx, 33, 66), Vector3i(wx + 8, 40, 67), &"window_glow")
		st.fill_box_g(Vector3i(wx + 4, 33, 67), Vector3i(wx + 4, 40, 67), &"iron")
		st.fill_box_g(Vector3i(wx, 36, 67), Vector3i(wx + 8, 37, 67), &"iron")
		st.fill_box_g(Vector3i(wx - 1, 32, 68), Vector3i(wx + 9, 32, 68), &"snow_bright")
	# Center upper dormer hearth window right above the snow-shed gallery!
	st.fill_box_g(Vector3i(43, 33, 66), Vector3i(55, 42, 67), &"coping_stone")
	st.fill_box_g(Vector3i(45, 34, 66), Vector3i(53, 41, 67), &"window_glow")
	st.fill_box_g(Vector3i(49, 34, 67), Vector3i(49, 41, 67), &"iron")
	st.fill_box_g(Vector3i(45, 37, 67), Vector3i(53, 38, 67), &"iron")

	st.add_light(Vector3(st.wp(26, 25, 73)), &"LAMP", 1.8, 12.0)
	st.add_light(Vector3(st.wp(68, 25, 73)), &"LAMP", 1.8, 12.0)
	st.add_light(Vector3(st.wp(49, 38, 72)), &"LAMP", 1.4, 10.0)

	# 3) Steep-Pitched Alpine Slate Roof with Sculpted Snowdrifts & Exposed Dark Slate + Glacier Icicles!
	for ry in range(0, 22):
		var z_lo := 22 + ry
		var z_hi := 68 - ry
		if z_lo > z_hi:
			break
		st.fill_box_g(Vector3i(14, 45 + ry, z_lo), Vector3i(82, 45 + ry, z_hi), &"slate")
		# Wind-sculpted snowdrifts across roof leaving dramatic dark alpine slate tiles peeking through!
		if ry < 20:
			for lx in range(14, 83):
				var drift_mask := ((lx * 3 + ry * 5) % 11)
				if ry <= 3 or ry >= 14 or drift_mask < 6:
					st.put_g(lx, 46 + ry, z_hi, &"snow_bright" if (lx + ry) % 3 != 0 else &"snow_shade", (lx + ry) % 4)
					if ry <= 2 or drift_mask < 4:
						st.put_g(lx, 47 + ry, z_hi, &"snow_bright", lx % 4)
				if ry <= 3 or ry >= 14 or drift_mask < 7:
					st.put_g(lx, 46 + ry, z_lo, &"snow_shade", (lx + ry) % 4)
	st.fill_box_g(Vector3i(14, 67, 44), Vector3i(82, 68, 46), &"snow_bright")  # Crisp snow ridge crest!
	# Hanging crystalline glacier icicles strictly 6-connected downward from eaves at lz=68!
	for ix in range(16, 81, 6):
		var ic_len := 2 + ((ix * 3) % 4)
		st.fill_box_g(Vector3i(ix, 45 - ic_len, 68), Vector3i(ix, 45, 68), &"glacier_ice")

	# Massive Granite Hearth Chimney rising through roof (lx = 24..34, lz = 34..44, ly = 52..76)
	st.fill_box_g(Vector3i(24, 52, 34), Vector3i(34, 74, 44), &"granite")
	st.fill_box_g(Vector3i(23, 74, 33), Vector3i(35, 75, 45), &"coping_stone")
	st.fill_box_g(Vector3i(26, 74, 36), Vector3i(32, 76, 42), &"hearth_fire")  # Warm glowing chimney flue embers!
	st.fill_box_g(Vector3i(23, 76, 33), Vector3i(35, 76, 35), &"snow_bright")

	# 4) Braced Timber Snow-Shed Entrance Gallery (lx = 36..62, lz = 67..88, ly = 10..31)!
	#    Recessed arched oak hospice portal inside gallery
	st.fill_box_g(Vector3i(43, 12, 66), Vector3i(55, 25, 67), &"coping_stone")
	st.fill_box_g(Vector3i(45, 12, 66), Vector3i(53, 23, 67), &"dark_timber")
	st.fill_box_g(Vector3i(45, 17, 67), Vector3i(53, 17, 67), &"iron")
	st.fill_box_g(Vector3i(45, 21, 67), Vector3i(53, 21, 67), &"iron")
	# Heavy braced timber posts flanking the snow-shed gallery
	for gz in [70, 78, 86]:
		st.fill_box_g(Vector3i(37, 10, gz), Vector3i(39, 25, gz + 2), &"timber_oak")
		st.fill_box_g(Vector3i(59, 10, gz), Vector3i(61, 25, gz + 2), &"timber_oak")
		# Diagonal knee braces
		st.line6_g(Vector3i(39, 21, gz + 1), Vector3i(43, 25, gz + 1), &"dark_timber")
		st.line6_g(Vector3i(59, 21, gz + 1), Vector3i(55, 25, gz + 1), &"dark_timber")
	# Longitudinal wall plates & pitched snow-laden snow-shed gable roof!
	st.fill_box_g(Vector3i(37, 25, 66), Vector3i(39, 26, 88), &"dark_timber")
	st.fill_box_g(Vector3i(59, 25, 66), Vector3i(61, 26, 88), &"dark_timber")
	for sy in range(0, 7):
		st.fill_box_g(Vector3i(36 + sy * 2, 26 + sy, 66), Vector3i(62 - sy * 2, 26 + sy, 89), &"slate")
		st.fill_box_g(Vector3i(36 + sy * 2, 27 + sy, 66), Vector3i(62 - sy * 2, 27 + sy, 89), &"snow_bright")
	# Warm glowing snow-shed entrance lantern suspended straight under front ridge beam (ly=32)
	st.fill_box_g(Vector3i(49, 23, 86), Vector3i(49, 32, 86), &"iron")
	st.fill_box_g(Vector3i(48, 21, 85), Vector3i(50, 22, 87), &"lantern_warm")
	st.add_light(Vector3(st.wp(49, 21, 86)), &"LAMP", 2.2, 13.0)

	# 5) Towering Granite BRONZE FOG-BELL TOWER (lx = 82..112, lz = 26..56, ly = 12..82)!
	st.fill_box_g(Vector3i(82, 12, 26), Vector3i(112, 50, 56), &"granite")
	# Buttressed corner pilasters & stone stringcourse belt
	st.fill_box_g(Vector3i(81, 12, 25), Vector3i(113, 18, 57), &"dark_cliff")
	st.fill_box_g(Vector3i(81, 49, 25), Vector3i(113, 50, 57), &"coping_stone")
	# Glowing narrow lancet beacon window on tower front
	st.fill_box_g(Vector3i(95, 28, 56), Vector3i(99, 40, 57), &"coping_stone")
	st.fill_box_g(Vector3i(96, 29, 56), Vector3i(98, 39, 57), &"window_glow")
	st.add_light(Vector3(st.wp(97, 34, 61)), &"LAMP", 1.5, 10.0)

	# Open Four-Pier Belfry Chamber (ly = 51..66) framing the gleaming CAST-BRONZE FOG-BELL!
	for px: int in [83, 107]:
		for pz: int in [27, 51]:
			st.fill_box_g(Vector3i(px, 51, pz), Vector3i(px + 4, 66, pz + 4), &"granite")
			st.fill_box_g(Vector3i(px, 65, pz), Vector3i(px + 4, 66, pz + 4), &"coping_stone")
	# Low stone belfry balustrade & top stone cornice
	st.fill_box_g(Vector3i(83, 51, 27), Vector3i(111, 53, 55), &"coping_stone")
	st.fill_box_g(Vector3i(87, 52, 31), Vector3i(107, 53, 51), &"dark_timber")  # Belfry floor!
	st.fill_box_g(Vector3i(82, 66, 26), Vector3i(112, 67, 56), &"coping_stone")

	# Heavy Oak Bell Yoke Beam & Gleaming Cast-Bronze Fog-Bell (`bronze_bell`) suspended inside Belfry!
	st.fill_box_g(Vector3i(87, 63, 40), Vector3i(107, 65, 42), &"dark_timber")
	st.fill_box_g(Vector3i(95, 62, 39), Vector3i(99, 64, 43), &"iron")  # Bell crown iron straps
	# Sculpted flaring bronze bell profile (ly = 54..61, widening from r=2 at crown to r=5 at sound-bow!)
	for by in range(0, 8):
		var ly := 61 - by
		var rad := 2 + (by * 4) / 7
		for dx in range(-rad, rad + 1):
			for dz in range(-rad, rad + 1):
				if dx * dx + dz * dz <= rad * rad + 1:
					st.put_g(97 + dx, ly, 41 + dz, &"bronze_bell", (dx + by + dz) % 4)
	st.fill_box_g(Vector3i(96, 53, 40), Vector3i(98, 54, 42), &"brass")  # Heavy bronze bell clapper!
	# Taut hemp bell-pull rope grounded down into belfry floor
	st.line6_g(Vector3i(101, 63, 41), Vector3i(104, 52, 41), &"hemp_rope")

	# Steep Snow-Capped Pyramidal Belfry Slate Spire (ly = 68..81) + Golden Alpine Cross Finial!
	for sy in range(0, 13):
		var lo_x := 82 + sy
		var hi_x := 112 - sy
		var lo_z := 26 + sy
		var hi_z := 56 - sy
		if lo_x > hi_x or lo_z > hi_z:
			break
		st.fill_box_g(Vector3i(lo_x, 68 + sy, lo_z), Vector3i(hi_x, 68 + sy, hi_z), &"slate")
		if sy < 11:
			st.fill_box_g(Vector3i(lo_x, 69 + sy, lo_z), Vector3i(hi_x, 69 + sy, lo_z + 1), &"snow_bright")
			st.fill_box_g(Vector3i(lo_x, 69 + sy, hi_z - 1), Vector3i(hi_x, 69 + sy, hi_z), &"snow_bright")
	st.fill_box_g(Vector3i(97, 79, 41), Vector3i(97, 84, 41), &"gold")
	st.fill_box_g(Vector3i(95, 82, 41), Vector3i(99, 82, 41), &"gold")

	# 6) 100% RoT Alpine Hospice Banner (STYLE_RULES §3.4 Matte!) positioned cleanly on West Roof Flank (unobstructed windows!)
	st.fill_box_g(Vector3i(10, 12, 68), Vector3i(12, 15, 70), &"coping_stone")
	st.fill_box_g(Vector3i(11, 16, 69), Vector3i(11, 62, 69), &"timber_oak", 0)
	st.put_g(11, 63, 69, &"gold", 1)
	_stamp_heraldry_flag_on_staff(st, 12, 61, 69, Vector3i(1, 0, 0), arms, 22, 14)

	# Flanking wrought-iron pass lanterns & snow-capped pilgrim stone cairn
	_build_alpine_lantern_post(st, 38, 10, 96)
	_build_alpine_lantern_post(st, 60, 10, 96)
	_build_snow_cairn(st, 28, 11, 88)
	_build_snow_cairn(st, 96, 11, 78)

	# Snow-laden Alpine Spruce Pines framing the Hospice (deeply rooted into terrain!)
	_build_snow_pine(st, 10, 16, 90, 26)
	_build_snow_pine(st, 118, 14, 86, 28)
	_build_snow_pine(st, 120, 18, 22, 24)
	_build_snow_pine(st, 8, 20, 18, 22)

	# Small Rescue Mastiff standing sentinel beside the glowing snow-shed entrance on leveled snow apron!
	st.fill_box_g(Vector3i(64, 6, 78), Vector3i(82, 10, 86), &"snow_bright")
	_build_rescue_mastiff(st, 66, 11, 82, true)

	st.door_world_pos = st.wp(49, 12, 88)
	st.walk_start_world = st.wp(49, 10, 108)
	st.walk_target_world = st.wp(49, 12, 70)
	st.anchors["hospice_hearth"] = st.wp(49, 22, 46)
	st.anchors["bronze_fog_bell"] = st.wp(97, 58, 41)
	st.anchors["snow_shed_entry"] = st.wp(49, 16, 86)


# ===================================================================== 2. cliffside_mule_train_switchback_pass

static func _build_cliffside_mule_train_switchback_pass(st: _AlpineBuildState) -> void:
	var arms: Dictionary = st.plan["arms"]
	st.fill_ground_pad(&"dark_cliff", &"dark_cliff")

	# Dramatic 18% Alpine Cliff Hairpin Switchback Geometry:
	#   Back Vertical Granite Mountain Cliff: lz = 0..42 rising steeply to ly = 82!
	#   Upper Switchback Ledge (climbs Westward from Hairpin to Snow-Shed):
	#     lz = 36..58, lx = 8..122, height rises from ly = 32 (at lx=114) up to ly = 50 (at lx=14)!
	#   Hairpin Turn Bastion Platform (East right): lx = 98..126, lz = 44..82, ly = 31
	#   Lower Switchback Ledge (climbs Eastward from West-Front to Hairpin):
	#     lz = 64..86, lx = 4..122, height rises from ly = 12 (at lx=6) up to ly = 31 (at lx=112)!
	#   Snowy Glacier Abyss Drop-off in front: lz = 87..111 (ly = 0..8 frozen snow & blue glacier ice!)

	# 1) Frozen Snowy Abyss Floor & Towering Jagged Granite Mountain Cliff Backdrop
	for lz in range(0, 112):
		for lx in range(0, 132):
			if lz >= 86:
				# Deep snowy glacier abyss drop below the lower switchback!
				var abyss_h := 3 + ((lx * 3 + lz * 5) % 4)
				for ly in range(0, abyss_h + 1):
					var g := &"glacier_ice" if (ly == abyss_h and (lx + lz) % 4 == 0) else (&"snow_shade" if ly == abyss_h else &"dark_cliff")
					st.put_g(lx, ly, lz, g, (lx + lz) % 4)
			elif lz <= 38:
				# Towering craggy alpine granite cliff wall with dark basalt ribs & snow-crowned ridges (ly = 60..80)!
				var peak := int(round(66.0 + 10.0 * sin(float(lx) * 0.055) + 5.0 * cos(float(lx) * 0.13)))
				var slope_drop := maxi(0, (lz - 10) * 3 / 4)
				var ch := clampi(peak - slope_drop, 44, 80)
				var is_rock_rib := ((lx * 5 + lz * 3) % 13) < 5
				for ly in range(0, ch + 1):
					var grp: StringName
					if ly >= ch - 1 and (not is_rock_rib or ly >= ch):
						grp = &"snow_bright" if (lx + lz) % 3 != 0 else &"snow_shade"
					elif ly >= ch - 4 and not is_rock_rib:
						grp = &"snow_shade"
					else:
						grp = &"granite" if (ly + lx / 3) % 3 == 0 else &"dark_cliff"
					st.put_g(lx, ly, lz, grp, (lx + ly + lz) % 4)

	# 2) Massive Granite Retaining Wall & Upper Cobbled 18% Switchback Shelf (lz = 36..58, climbs East->West!)
	for lx in range(8, 124):
		var up_y := 31 + ((116 - lx) * 19) / 108
		up_y = clampi(up_y, 31, 50)
		for lz in range(36, 59):
			for ly in range(0, up_y + 1):
				var is_road := (ly == up_y and lz >= 39 and lz <= 55)
				var is_edge := (ly == up_y and lz >= 56)
				var grp := &"cobble" if is_road else (&"coping_stone" if is_edge else (&"granite" if (ly % 5 != 0) else &"dark_cliff"))
				if is_road and (lx + lz) % 7 == 0:
					grp = &"snow_bright"
				st.put_g(lx, ly, lz, grp, (lx + ly + lz) % 4)

	# 3) Cantilevered Hairpin Turn Bastion Platform (lx = 98..126, lz = 44..84, ly = 31)
	st.fill_box_g(Vector3i(98, 0, 44), Vector3i(126, 30, 84), &"granite")
	st.fill_box_g(Vector3i(98, 0, 82), Vector3i(126, 18, 85), &"dark_cliff")
	st.fill_box_g(Vector3i(100, 31, 46), Vector3i(124, 31, 82), &"cobble")
	st.fill_box_g(Vector3i(123, 31, 46), Vector3i(126, 32, 84), &"coping_stone")
	st.fill_box_g(Vector3i(98, 31, 82), Vector3i(126, 32, 84), &"coping_stone")

	# 4) Lower Cobbled 18% Switchback Shelf (lz = 64..85, climbs West->East from ly = 12 to ly = 31!)
	for lx in range(4, 118):
		var lo_y := 12 + ((lx - 4) * 19) / 108
		lo_y = clampi(lo_y, 12, 31)
		for lz in range(62, 86):
			for ly in range(0, lo_y + 1):
				var is_road := (ly == lo_y and lz >= 65 and lz <= 82)
				var is_edge := (ly == lo_y and lz >= 83)
				var grp := &"cobble" if is_road else (&"coping_stone" if is_edge else (&"granite" if (ly % 4 != 0) else &"dark_cliff"))
				if is_road and (lx * 3 + lz) % 9 == 0:
					grp = &"snow_bright"
				st.put_g(lx, ly, lz, grp, (lx + ly + lz) % 4)
		# Granite arched buttress reliefs carved under the lower cliff shelf
		if lx % 18 == 10:
			st.fill_box_g(Vector3i(lx - 2, 0, 85), Vector3i(lx + 2, lo_y - 1, 87), &"dark_cliff")

	# 5) Iron Chain Handrails along BOTH Outer Switchback Cliff Edges (6-connected, 0 floaters!)
	#    Lower cliff edge (lz = 84)
	var prev_lo_post := Vector3i(-1, -1, -1)
	for px in range(10, 124, 12):
		var py := clampi(12 + ((px - 4) * 19) / 108, 12, 31)
		st.fill_box_g(Vector3i(px, py + 1, 84), Vector3i(px, py + 7, 84), &"iron")
		st.put_g(px, py + 8, 84, &"brass", 1)
		var cur_top := Vector3i(px, py + 6, 84)
		if prev_lo_post.x >= 0:
			var mid_p := Vector3i((prev_lo_post.x + cur_top.x) / 2, (prev_lo_post.y + cur_top.y) / 2 - 1, 84)
			st.line6_g(prev_lo_post, mid_p, &"iron", 0)
			st.line6_g(mid_p, cur_top, &"iron", 1)
		prev_lo_post = cur_top

	#    Upper cliff edge (lz = 57)
	var prev_up_post := Vector3i(-1, -1, -1)
	for px in range(44, 118, 12):
		var py := clampi(31 + ((116 - px) * 19) / 108, 31, 50)
		st.fill_box_g(Vector3i(px, py + 1, 57), Vector3i(px, py + 7, 57), &"iron")
		st.put_g(px, py + 8, 57, &"brass", 1)
		var cur_top := Vector3i(px, py + 6, 57)
		if prev_up_post.x >= 0:
			var mid_p := Vector3i((prev_up_post.x + cur_top.x) / 2, (prev_up_post.y + cur_top.y) / 2 - 1, 57)
			st.line6_g(prev_up_post, mid_p, &"iron", 0)
			st.line6_g(mid_p, cur_top, &"iron", 1)
		prev_up_post = cur_top

	# 6) High-Cliff Stone Snow-Shed Archway Gallery shielding the Upper Summit Exit (lx = 8..42, lz = 36..58, ly = 47..68)!
	for lx in range(8, 43):
		var road_y := clampi(31 + ((116 - lx) * 19) / 108, 31, 50)
		# Rear cliff anchor wall & front stone piers every 10 voxels
		st.fill_box_g(Vector3i(lx, road_y + 1, 36), Vector3i(lx, road_y + 16, 38), &"granite")
		if lx == 8 or lx == 20 or lx == 32 or lx == 41:
			st.fill_box_g(Vector3i(lx, road_y + 1, 55), Vector3i(lx + 1, road_y + 14, 57), &"granite")
		# Sloped timber & slate snow-shed roof with thick snow cover
		for dz in range(0, 23):
			var roof_y := road_y + 17 - (dz / 5)
			st.put_g(lx, roof_y, 36 + dz, &"timber_oak", (lx + dz) % 4)
			st.put_g(lx, roof_y + 1, 36 + dz, &"slate", (lx + dz) % 4)
			st.put_g(lx, roof_y + 2, 36 + dz, &"snow_bright", (lx + dz) % 4)
	# Warm lantern glowing inside the cliff snow-shed archway!
	st.fill_box_g(Vector3i(38, 56, 48), Vector3i(38, 60, 48), &"iron")
	st.fill_box_g(Vector3i(37, 54, 47), Vector3i(39, 55, 49), &"lantern_warm")
	st.add_light(Vector3(st.wp(38, 54, 48)), &"LAMP", 2.0, 12.0)

	# 7) TWO SCULPTED SURE-FOOTED ALPINE PACK-MULES hauling Italian Silk & Milanese Steel Armour!
	#    Mule 1: Lower switchback climbing East (+X), laden with vivid CRIMSON & INDIGO ITALIAN SILK BALES!
	var m1_y := clampi(12 + ((48 - 4) * 19) / 108, 12, 31)
	_build_alpine_pack_mule(st, 42, m1_y + 1, 74, true, &"italian_silk")

	#    Mule 2: Upper switchback climbing West (-X), laden with gleaming MILANESE PLATE ARMOUR CRATES!
	var m2_y := clampi(31 + ((116 - 72) * 19) / 108, 31, 50)
	_build_alpine_pack_mule(st, 66, m2_y + 1, 47, false, &"milanese_armour")

	# 8) Snow-Capped Cairn Milestones, Pass Lanterns & 100% RoT Trans-Alpine Mule Guild Banner!
	_build_snow_cairn(st, 114, 32, 68)
	_build_snow_cairn(st, 22, 16, 70)
	_build_alpine_lantern_post(st, 108, 32, 78)
	_build_alpine_lantern_post(st, 56, 42, 55)

	st.fill_box_g(Vector3i(118, 32, 50), Vector3i(120, 35, 52), &"coping_stone")
	st.fill_box_g(Vector3i(119, 36, 51), Vector3i(119, 74, 51), &"timber_oak", 0)
	st.put_g(119, 75, 51, &"gold", 1)
	_stamp_heraldry_flag_on_staff(st, 118, 73, 51, Vector3i(-1, 0, 0), arms, 22, 14)

	# Hardy cliffside snow-laden alpine pines clinging to rock ledges
	_build_snow_pine(st, 14, 60, 18, 20)
	_build_snow_pine(st, 116, 56, 18, 22)
	_build_snow_pine(st, 14, 6, 98, 18)

	st.door_world_pos = st.wp(112, 32, 66)
	st.walk_start_world = st.wp(10, 14, 74)
	st.walk_target_world = st.wp(18, 50, 47)
	st.anchors["hairpin_turn"] = st.wp(112, 32, 66)
	st.anchors["silk_mule"] = st.wp(50, m1_y + 10, 74)
	st.anchors["armour_mule"] = st.wp(74, m2_y + 10, 47)


# ===================================================================== 3. avalanche_cornice_and_snow_barrier_wall

static func _build_avalanche_cornice_and_snow_barrier_wall(st: _AlpineBuildState) -> void:
	var arms: Dictionary = st.plan["arms"]
	st.fill_ground_pad(&"dark_cliff", &"dark_cliff")

	# Dramatic Steep Alpine Avalanche Engineering Cutaway:
	#   High Crest & Overhanging Curling Snow Cornice: lz = 0..24, peak rock ly = 64, curling cornice crest ly = 68..82!
	#   Steep Alpine Mountain Slope: lz = 18..72 descending from ly = 64 down to ly = 14!
	#   Upper Braced Timber Snow-Fences: lz = 34..40 (flanking the chute!)
	#   Three Massive Triangular Stone AVALANCHE DEFLECTION WEDGES: lz = 44..68 (at lx = 26, 68, 110)!
	#     Pointed V-prows split the rushing blue-white snow slab cleanly into side deflection chutes!
	#   Covered Stone-and-Timber Alpine Trade Gallery: lz = 72..98, ly = 12..30 (open arched front so
	#     warm lit clean cobbled road inside is completely visible & 100% shielded from snow!)
	#   Lower Snowy Valley Apron + Brass Avalanche Warning-Horn Post: lz = 99..111

	# 1) Steep Alpine Granite Mountain Slope with Dark Craggy Chutes & Wind-Packed Snow Blanket (lz = 0..73)
	for lz in range(0, 112):
		for lx in range(0, 136):
			var h := 12
			if lz < 74:
				h = 12 + ((74 - lz) * 52) / 74
				var crag := int(round(sin(float(lx) * 0.09) * 2.4 + cos(float(lz) * 0.11) * 1.4))
				h = clampi(h + crag, 12, 66)
			elif lz >= 98:
				h = 10 - (lz - 98) / 4
			# Expose dramatic dark granite cliff face directly below the overhanging snow cornice (lz = 15..25)
			var cornice_shadow_rock := (lz >= 15 and lz <= 25)
			for ly in range(0, h + 1):
				var grp: StringName
				if lz >= 74 and lz <= 97 and ly == h:
					grp = &"cobble"
				elif cornice_shadow_rock:
					grp = &"dark_cliff" if (lx + ly) % 3 != 0 else &"granite"
				elif lz < 74 and ly >= h - 2:
					grp = &"snow_bright" if (ly == h and (lx + lz) % 4 != 0) else &"snow_shade"
				elif lz >= 98 and ly >= h - 1:
					grp = &"snow_bright" if ly == h else &"snow_shade"
				else:
					grp = &"granite" if ((lx + ly) % 3 != 0) else &"dark_cliff"
				st.put_g(lx, ly, lz, grp, (lx + ly + lz) % 4)

	# 2) Dramatic Curling Overhanging Blue-White SNOW CORNICE with Glacial-Blue Ice Underside (lz = 0..25, ly = 64..82)!
	for lx in range(4, 132):
		var crest_mod := int(round(sin(float(lx) * 0.06) * 2.5))
		var base_top := 64 + crest_mod
		st.fill_box_g(Vector3i(lx, base_top - 4, 0), Vector3i(lx, base_top + 10, 14), &"snow_bright")
		for oz in range(1, 11):
			var curl_y := base_top + 9 - (oz * oz) / 18
			var thick := maxi(3, 7 - oz / 2)
			for dy in range(0, thick):
				var g := &"glacier_ice" if (dy >= thick - 2 and oz >= 3) else (&"snow_shade" if dy >= thick - 3 else &"snow_bright")
				st.put_g(lx, curl_y - dy, 14 + oz, g, (lx + oz + dy) % 4)

	# 3) Rushing Slab-Avalanche Powder Wave cascading down the Upper Center Slope & SPLITTING around the Dark Granite Wedges!
	for lz in range(25, 68):
		var slope_y := 12 + ((74 - lz) * 52) / 74
		for lx in range(34, 102):
			var dist_center := absi(lx - 68)
			var in_wave := false
			if lz < 44:
				in_wave = dist_center <= 22
			else:
				# Split dramatically into two roaring glacial-blue & white snow plumes surging down the chutes!
				in_wave = (dist_center >= 14 and dist_center <= 30)
			if in_wave:
				var billow := 4 + ((lx * 5 + lz * 3) % 4)
				for dy in range(0, billow):
					var g := &"snow_bright" if dy >= billow - 2 else (&"glacier_ice" if dy == 0 else &"snow_shade")
					st.put_g(lx, slope_y + dy, lz, g, (lx + lz + dy) % 4)

	# 4) Braced Timber Snow-Fences anchored across Upper Flanks (lx = 8..42 and lx = 94..128, lz = 34..38)!
	for x_seg: Array in [[8, 42], [94, 128]]:
		var xa := int(x_seg[0])
		var xb := int(x_seg[1])
		for fx in range(xa, xb + 1, 6):
			var fy := 12 + ((74 - 36) * 52) / 74
			st.fill_box_g(Vector3i(fx, fy - 2, 35), Vector3i(fx + 1, fy + 10, 36), &"dark_timber")
			st.line6_g(Vector3i(fx, fy + 8, 36), Vector3i(fx, fy - 2, 42), &"timber_oak")
		for rail_dy: int in [3, 6, 9]:
			var ry := 12 + ((74 - 36) * 52) / 74 + rail_dy
			st.fill_box_g(Vector3i(xa, ry, 34), Vector3i(xb, ry + 1, 35), &"timber_oak")
		var tr_y := 12 + ((74 - 34) * 52) / 74
		st.fill_box_g(Vector3i(xa, tr_y, 31), Vector3i(xb, tr_y + 5, 33), &"snow_shade")

	# 5) THREE BOLD DARK-GRANITE TRIANGULAR AVALANCHE DEFLECTION WEDGES (pointed V-prows uphill with Iron Straps!)
	var wedge_specs := [
		{"cx": 68, "half_w": 13, "z_tip": 40, "z_base": 68, "h_add": 20},
		{"cx": 22, "half_w": 10, "z_tip": 44, "z_base": 68, "h_add": 17},
		{"cx": 114,"half_w": 10, "z_tip": 44, "z_base": 68, "h_add": 17},
	]
	for ws: Dictionary in wedge_specs:
		var cx := int(ws["cx"])
		var hw := int(ws["half_w"])
		var zt := int(ws["z_tip"])
		var zb := int(ws["z_base"])
		var ha := int(ws["h_add"])
		for lz in range(zt, zb + 1):
			var frac := float(lz - zt) / float(maxi(1, zb - zt))
			var cur_hw := maxi(1, int(round(frac * float(hw))))
			var base_y := 12 + ((74 - lz) * 52) / 74
			var top_y := base_y + ha - int(round(frac * 4.0))
			for lx in range(cx - cur_hw, cx + cur_hw + 1):
				var is_prow_edge := (absi(lx - cx) >= cur_hw - 1 or lz <= zt + 2)
				for ly in range(base_y - 4, top_y + 1):
					var is_iron_band := (ly == top_y - 4 or ly == top_y - 10) and is_prow_edge
					var grp: StringName
					if is_iron_band:
						grp = &"iron"
					elif ly == top_y:
						grp = &"coping_stone"
					elif is_prow_edge:
						grp = &"dark_cliff"
					else:
						grp = &"dark_cliff" if ((lx + ly) % 3 == 0) else &"granite"
					st.put_g(lx, ly, lz, grp, (lx + ly + lz) % 4)
				# Thin frost dusting ONLY along the center spine so the bold dark-stone triangular prow pops sharply!
				if absi(lx - cx) <= cur_hw / 3:
					st.put_g(lx, top_y + 1, lz, &"snow_shade", lx % 4)

	# 6) Covered Stone-and-Timber Alpine TRADE GALLERY protecting the Cobbled Pass Road (lx = 0..135, lz = 72..97)!
	#    Solid granite mountain back wall (lz = 71..74, ly = 12..32)
	st.fill_box_g(Vector3i(0, 12, 71), Vector3i(135, 31, 74), &"granite")
	#    Open Arched Granite Front Arcade (lz = 94..97) so the clean snow-free cobbled trade road glows clearly inside!
	for px in range(4, 132, 16):
		st.fill_box_g(Vector3i(px, 12, 94), Vector3i(px + 4, 27, 97), &"granite")
		st.fill_box_g(Vector3i(px, 26, 94), Vector3i(px + 4, 27, 97), &"coping_stone")
	#    Continuous stone lintel & vaulted arch spandrels along front gallery face (ly = 26..29)
	st.fill_box_g(Vector3i(0, 26, 94), Vector3i(135, 28, 97), &"granite")
	st.fill_box_g(Vector3i(0, 29, 94), Vector3i(135, 29, 98), &"coping_stone")
	#    Heavy Sloped Timber-and-Slate Avalanche Shed Roof bridging mountain slope -> front piers (lz = 71..98)!
	for dz in range(0, 28):
		var ry := 33 - (dz * 4) / 27
		st.fill_box_g(Vector3i(0, ry - 1, 71 + dz), Vector3i(135, ry - 1, 71 + dz), &"timber_oak")
		st.fill_box_g(Vector3i(0, ry, 71 + dz), Vector3i(135, ry, 71 + dz), &"slate")
		# Snow gliding harmlessly over the gallery roof!
		st.fill_box_g(Vector3i(0, ry + 1, 71 + dz), Vector3i(135, ry + 2, 71 + dz), &"snow_bright" if dz % 3 != 0 else &"snow_shade")

	# Warm glowing iron sconces illuminating the CLEAN, DRY, SNOW-FREE cobbled trade road inside the gallery!
	for lx: int in [26, 68, 110]:
		st.fill_box_g(Vector3i(lx, 24, 84), Vector3i(lx, 32, 84), &"iron")
		st.fill_box_g(Vector3i(lx - 1, 22, 83), Vector3i(lx + 1, 23, 85), &"lantern_warm")
		st.add_light(Vector3(st.wp(lx, 22, 86)), &"LAMP", 2.1, 13.0)

	# 7) Tall BRASS AVALANCHE WARNING-HORN POST & 100% RoT Pass-Warden Banner on Front Bastion!
	#    Warning-Horn stone pedestal at lx = 90, lz = 102
	st.fill_box_g(Vector3i(87, 10, 100), Vector3i(93, 14, 106), &"coping_stone")
	st.fill_box_g(Vector3i(89, 15, 102), Vector3i(91, 26, 104), &"dark_timber")
	#    Long flaring curved Brass Alphorn / Avalanche Warning Horn mounted on timber yoke!
	st.tube_g(Vector3(90, 24, 103), Vector3(106, 28, 105), 1.0, 2.3, &"brass")
	st.fill_box_g(Vector3i(105, 26, 103), Vector3i(107, 30, 107), &"gold")  # Flared horn bell!

	# Pass-Warden Banner post on West gallery roof bastion
	st.fill_box_g(Vector3i(14, 31, 95), Vector3i(14, 62, 95), &"timber_oak", 0)
	st.put_g(14, 63, 95, &"gold", 1)
	_stamp_heraldry_flag_on_staff(st, 15, 61, 95, Vector3i(1, 0, 0), arms, 20, 14)

	# Small pack-mule trotting safely inside the illuminated snow-free trade gallery!
	_build_alpine_pack_mule(st, 48, 13, 84, true, &"italian_silk")

	st.door_world_pos = st.wp(68, 13, 84)
	st.walk_start_world = st.wp(8, 13, 84)
	st.walk_target_world = st.wp(126, 13, 84)
	st.anchors["snow_cornice"] = st.wp(68, 72, 18)
	st.anchors["center_wedge"] = st.wp(68, 36, 54)
	st.anchors["trade_gallery"] = st.wp(68, 18, 84)
	st.anchors["warning_horn"] = st.wp(96, 26, 104)


# ===================================================================== 4. rescue_hound_kennel_and_warming_hearth

static func _build_rescue_hound_kennel_and_warming_hearth(st: _AlpineBuildState) -> void:
	var arms: Dictionary = st.plan["arms"]
	st.fill_ground_pad(&"granite", &"dark_cliff")

	# Cozy Architectural Cutaway of the St. Bernard Hospice Rescue Chamber:
	#   Exterior Snow Threshold (front & East right): lz = 82..107 and lx = 98..123 (blue-white snow!)
	#   Warm Honey-Oak Interior Chamber Floor: lx = 10..96, lz = 14..81, ly = 10..11
	#   Thick Granite Back Wall (lz = 10..16, ly = 10..52) & West Fireplace Wall (lx = 6..14, ly = 10..56)
	#   Cutaway Exposed Timber Rafters & Snow-Topped Slate Eaves above rear half (lz = 8..46, ly = 52..68)
	#   Roaring Amber Granite Fireplace Hearth (lx = 15..32, lz = 26..56, ly = 12..54)
	#   Two Sculpted Tawny-and-White Alpine Rescue Mastiffs wearing Oak-and-Brass Collar-Casks!
	#   Ash Alpenstocks & Woven Snowshoes Rack + Folded Matte Wool Blankets (§3.4) + Hospice Alms Chest!

	# 1) Cold Snowdrifts outside & Heavy Granite Foundation supporting Warm Oak Plank Chamber Floor
	st.fill_box_g(Vector3i(0, 0, 0), Vector3i(123, 9, 107), &"granite")
	# Exterior crisp snow threshold on Front (lz = 82..107) & East flank (lx = 97..123)
	for lz in range(0, 108):
		for lx in range(0, 124):
			if lz >= 82 or lx >= 97 or lz < 10 or lx < 6:
				var drift := 1 + ((lx * 3 + lz * 5) % 3)
				st.fill_box_g(Vector3i(lx, 10, lz), Vector3i(lx, 10 + drift, lz), &"snow_bright" if (lx + lz) % 3 != 0 else &"snow_shade")
	# Warm honey-oak interior plank floor inside the Rescue Chamber (lx = 12..96, lz = 16..81, ly = 10..11)
	st.fill_box_g(Vector3i(12, 10, 16), Vector3i(96, 11, 81), &"warm_plank")
	# Granite stone hearth apron paving directly in front of the roaring fireplace (lx = 15..42, lz = 24..58)
	st.fill_box_g(Vector3i(15, 11, 24), Vector3i(42, 11, 58), &"coping_stone")
	# Raised wooden threshold beam separating cozy interior from alpine snow outside
	st.fill_box_g(Vector3i(12, 11, 81), Vector3i(96, 12, 82), &"dark_timber")
	st.fill_box_g(Vector3i(96, 11, 16), Vector3i(97, 12, 82), &"dark_timber")

	# 2) Heavy Granite & Timber-Framed Back Wall (lz = 10..16) & West Fireplace Wall (lx = 6..14)
	st.fill_box_g(Vector3i(6, 10, 10), Vector3i(98, 50, 16), &"granite")
	st.fill_box_g(Vector3i(6, 10, 10), Vector3i(14, 50, 82), &"granite")
	# Exposed heavy dark-timber wainscoting & structural wall beams
	st.fill_box_g(Vector3i(14, 12, 16), Vector3i(96, 20, 17), &"dark_timber")
	for bx in range(14, 97, 18):
		st.fill_box_g(Vector3i(bx, 12, 16), Vector3i(bx + 2, 50, 17), &"timber_oak")
	st.fill_box_g(Vector3i(14, 48, 16), Vector3i(97, 50, 18), &"timber_oak")
	st.fill_box_g(Vector3i(14, 48, 16), Vector3i(16, 50, 82), &"timber_oak")

	# Glowing frosted alpine window on rear wall (lx = 78..90, ly = 26..38, lz = 15..16)
	st.fill_box_g(Vector3i(77, 25, 15), Vector3i(91, 39, 17), &"coping_stone")
	st.fill_box_g(Vector3i(79, 27, 15), Vector3i(89, 37, 17), &"glacier_ice")
	st.fill_box_g(Vector3i(84, 27, 17), Vector3i(84, 37, 17), &"iron")
	st.fill_box_g(Vector3i(79, 32, 17), Vector3i(89, 32, 17), &"iron")

	# Cutaway Exposed Roof Rafters & Snow-Capped Slate Eaves over Back Edge (lz = 8..32, ly = 51..66)
	for ry in range(0, 14):
		var z_lo := 8 + ry
		var z_hi := 32 - ry / 2
		if z_lo <= z_hi:
			st.fill_box_g(Vector3i(5, 51 + ry, z_lo), Vector3i(100, 51 + ry, z_hi), &"slate")
			st.fill_box_g(Vector3i(5, 52 + ry, z_lo), Vector3i(100, 52 + ry, z_lo + 2), &"snow_bright")

	# 3) ROARING AMBER GRANITE FIREPLACE HEARTH (lx = 15..32, lz = 26..56, ly = 12..68)!
	#    Massive stone jambs & corbeled chimney hood
	st.fill_box_g(Vector3i(15, 12, 26), Vector3i(31, 32, 32), &"granite")
	st.fill_box_g(Vector3i(15, 12, 50), Vector3i(31, 32, 56), &"granite")
	#    Carved heavy stone hearth mantle shelf (ly = 33..35)
	st.fill_box_g(Vector3i(15, 33, 25), Vector3i(33, 35, 57), &"coping_stone")
	#    Tapered granite chimney hood rising through roof (ly = 36..68)
	for hy in range(0, 16):
		var inset := hy / 3
		st.fill_box_g(Vector3i(15, 36 + hy, 26 + inset), Vector3i(31 - inset, 36 + hy, 56 - inset), &"granite")
	st.fill_box_g(Vector3i(14, 52, 31), Vector3i(26, 68, 51), &"granite")
	st.fill_box_g(Vector3i(13, 68, 30), Vector3i(27, 69, 52), &"coping_stone")
	st.fill_box_g(Vector3i(13, 70, 30), Vector3i(27, 70, 33), &"snow_bright")

	#    Glowing Stacked Oak Logs & ROARING AMBER HEARTH FLAMES (`hearth_fire`) inside firebox (lz = 33..49)!
	st.fill_box_g(Vector3i(16, 12, 33), Vector3i(28, 13, 49), &"dark_cliff")
	st.fill_box_g(Vector3i(18, 14, 35), Vector3i(26, 16, 47), &"dark_timber")  # Charred hearth logs
	st.fill_box_g(Vector3i(19, 16, 36), Vector3i(27, 22, 46), &"hearth_fire")  # Roaring amber flame core!
	st.fill_box_g(Vector3i(21, 22, 38), Vector3i(25, 27, 44), &"hearth_fire")  # Leaping upper flame tongues!
	#    Wrought-iron crane bar & hanging cast-iron hospice soup cauldron
	st.fill_box_g(Vector3i(22, 28, 33), Vector3i(22, 29, 49), &"iron")
	st.fill_box_g(Vector3i(22, 24, 41), Vector3i(22, 28, 41), &"iron")
	st.fill_box_g(Vector3i(20, 20, 39), Vector3i(24, 24, 43), &"iron")
	#    Warm glowing fireplace OmniLight illuminating the whole rescue chamber (balanced warm amber!)
	st.add_light(Vector3(st.wp(34, 22, 41)), &"LAMP", 2.1, 16.0)
	st.add_light(Vector3(st.wp(68, 28, 52)), &"LAMP", 1.1, 12.0)

	# 4) TWO STOCKY SCULPTED TAWNY-AND-WHITE ALPINE RESCUE MASTIFFS wearing Oak Collar-Casks!
	_build_rescue_mastiff(st, 48, 12, 44, true)   # Mastiff 1 warming beside the roaring stone hearth!
	_build_rescue_mastiff(st, 68, 12, 66, false)  # Mastiff 2 alert near the snowy threshold!

	# 5) Rack of Stacked ASH ALPENSTOCKS & WOVEN SNOWSHOES against Rear Wall (lx = 36..62, lz = 18..24)!
	st.fill_box_g(Vector3i(36, 12, 18), Vector3i(62, 14, 22), &"timber_oak")
	st.fill_box_g(Vector3i(36, 30, 17), Vector3i(62, 31, 20), &"timber_oak")
	#    5 tall iron-tipped ash alpenstocks leaning neatly in the rack
	for ax in range(38, 52, 3):
		st.fill_box_g(Vector3i(ax, 15, 19), Vector3i(ax, 40, 19), &"warm_plank")
		st.put_g(ax, 14, 19, &"iron", 0)
		st.put_g(ax, 41, 19, &"leather", 0)
	#    Pair of Woven Oval Alpine Snowshoes mounted solidly on back wall (lx = 54..66, ly = 22..36)!
	for sx: int in [56, 64]:
		for dy in range(-5, 6):
			for dx in range(-2, 3):
				var rim := (absi(dx) == 2 or absi(dy) == 5)
				if absi(dx) * 2 + absi(dy) <= 8:
					st.put_g(sx + dx, 28 + dy, 18, &"timber_oak" if rim else &"hemp_rope", (dx + dy) % 3)
					st.put_g(sx + dx, 28 + dy, 17, &"timber_oak", 0)  # Grounded back to wall!

	# 6) Cozy Timber Warming Bench draped with Folded Matte ALPINE WOOL BLANKETS (§3.4 Matte!)
	st.fill_box_g(Vector3i(42, 12, 68), Vector3i(44, 17, 76), &"dark_timber")
	st.fill_box_g(Vector3i(60, 12, 68), Vector3i(62, 17, 76), &"dark_timber")
	st.fill_box_g(Vector3i(40, 17, 67), Vector3i(64, 18, 77), &"warm_plank")
	#    Thick folded crimson-and-gold matte wool rescue blankets stacked on the warming bench!
	st.fill_box_g(Vector3i(42, 19, 68), Vector3i(54, 22, 76), &"wool_blanket")
	st.fill_box_g(Vector3i(44, 23, 69), Vector3i(52, 25, 75), &"wool_blanket", 1)
	#    Warm pewter/brass hearth cider mugs & oak cordial barrel beside bench
	st.fill_box_g(Vector3i(58, 19, 71), Vector3i(60, 21, 73), &"brass")
	st.fill_box_g(Vector3i(24, 12, 66), Vector3i(31, 21, 73), &"cask_wood")
	st.fill_box_g(Vector3i(24, 14, 66), Vector3i(31, 14, 73), &"iron")
	st.fill_box_g(Vector3i(24, 19, 66), Vector3i(31, 19, 73), &"iron")

	# 7) Iron-Bound Oak HOSPICE PILGRIM ALMS CHEST (lx = 78..92, lz = 24..36, ly = 12..22)!
	st.fill_box_g(Vector3i(78, 12, 24), Vector3i(92, 20, 34), &"dark_timber")
	st.fill_box_g(Vector3i(78, 21, 25), Vector3i(92, 22, 33), &"timber_oak")  # Domed chest lid
	st.fill_box_g(Vector3i(78, 13, 24), Vector3i(92, 13, 34), &"iron")
	st.fill_box_g(Vector3i(78, 19, 24), Vector3i(92, 19, 34), &"iron")
	st.fill_box_g(Vector3i(84, 17, 34), Vector3i(86, 20, 35), &"gold")        # Brass-gold alms lockplate!
	st.fill_box_g(Vector3i(83, 22, 29), Vector3i(87, 23, 29), &"gold")        # Coin slot plate!

	# 8) Wall-Hung 100% RoT Alpine Hospice Banner (§3.4 Matte!) + Exterior Snow Pine!
	_stamp_heraldry_wall_banner(st, 36, 46, 17, Vector3i(0, 0, 1), arms, 16, 14)
	_build_snow_pine(st, 110, 12, 28, 24)
	_build_alpine_lantern_post(st, 92, 12, 86)

	st.door_world_pos = st.wp(68, 12, 82)
	st.walk_start_world = st.wp(68, 12, 98)
	st.walk_target_world = st.wp(44, 12, 42)
	st.anchors["warming_hearth"] = st.wp(24, 20, 41)
	st.anchors["rescue_mastiff"] = st.wp(56, 18, 46)
	st.anchors["alms_chest"] = st.wp(85, 18, 29)


# ===================================================================== Sculpted Alpine Voxel Primitives

## Builds a grounded stocky tawny-and-white St. Bernard Alpine Rescue Mastiff wearing an oak collar-cask!
static func _build_rescue_mastiff(st: _AlpineBuildState, x0: int, y_ground: int, zc: int, face_right: bool) -> void:
	var dir := 1 if face_right else -1
	var hx := x0 + (11 if face_right else 1)
	var bx0 := x0 + (2 if face_right else 4)
	var bx1 := bx0 + 8

	# Four sturdy grounded white-pawed mastiff legs
	for lx: int in [bx0 + 1, bx1 - 1]:
		for lz: int in [zc - 2, zc + 2]:
			st.fill_box_g(Vector3i(lx, y_ground, lz), Vector3i(lx + 1, y_ground + 2, lz), &"mastiff_white")
			st.fill_box_g(Vector3i(lx, y_ground + 3, lz), Vector3i(lx + 1, y_ground + 5, lz), &"mastiff_tawny")

	# Broad powerful St. Bernard body (tawny mantle over white chest & belly!)
	st.fill_box_g(Vector3i(bx0, y_ground + 5, zc - 2), Vector3i(bx1, y_ground + 9, zc + 2), &"mastiff_tawny")
	st.fill_box_g(Vector3i(bx0, y_ground + 5, zc - 2), Vector3i(bx1, y_ground + 6, zc + 2), &"mastiff_white")
	# Fluffy white chest ruff
	var ruff_x := bx1 if face_right else bx0
	st.fill_box_g(Vector3i(ruff_x - 1, y_ground + 6, zc - 2), Vector3i(ruff_x + 1, y_ground + 10, zc + 2), &"mastiff_white")
	# Bushy curved tail
	var tail_x := bx0 if face_right else bx1
	st.line6_g(Vector3i(tail_x, y_ground + 8, zc), Vector3i(tail_x - dir * 3, y_ground + 11, zc), &"mastiff_tawny")
	st.put_g(tail_x - dir * 3, y_ground + 11, zc, &"mastiff_white", 0)

	# Heavy Leather Collar & Iconic Small OAK-AND-BRASS COLLAR-CASK hanging under chin!
	st.fill_box_g(Vector3i(hx - 1, y_ground + 7, zc - 2), Vector3i(hx + 1, y_ground + 10, zc + 2), &"leather")
	var cask_x := hx + dir * 2
	st.fill_box_g(Vector3i(cask_x - 1, y_ground + 5, zc - 1), Vector3i(cask_x + 1, y_ground + 7, zc + 1), &"cask_wood")
	st.fill_box_g(Vector3i(cask_x - 1, y_ground + 6, zc - 1), Vector3i(cask_x + 1, y_ground + 6, zc + 1), &"brass")
	st.line6_g(Vector3i(hx, y_ground + 8, zc), Vector3i(cask_x, y_ground + 7, zc), &"leather")

	# Broad Mastiff Head with White Facial Blaze, Dark Mask, Floppy Ears & Muzzle!
	st.fill_box_g(Vector3i(hx - 1, y_ground + 9, zc - 2), Vector3i(hx + 3 * dir, y_ground + 13, zc + 2), &"mastiff_tawny")
	st.fill_box_g(Vector3i(hx + dir, y_ground + 10, zc), Vector3i(hx + 3 * dir, y_ground + 13, zc), &"mastiff_white")  # White blaze!
	st.fill_box_g(Vector3i(hx + 3 * dir, y_ground + 9, zc - 1), Vector3i(hx + 4 * dir, y_ground + 11, zc + 1), &"animal_dark")  # Dark snout!
	# Floppy dark ears
	st.fill_box_g(Vector3i(hx, y_ground + 9, zc - 3), Vector3i(hx + dir, y_ground + 12, zc - 3), &"animal_dark")
	st.fill_box_g(Vector3i(hx, y_ground + 9, zc + 3), Vector3i(hx + dir, y_ground + 12, zc + 3), &"animal_dark")


## Builds a grounded Sure-Footed Alpine Pack-Mule laden with Crimson Italian Silk OR Milanese Steel Armour!
static func _build_alpine_pack_mule(
	st: _AlpineBuildState,
	x0: int,
	y_ground: int,
	zc: int,
	face_right: bool,
	cargo_kind: StringName
) -> void:
	var dir := 1 if face_right else -1
	var bx0 := x0 + 2
	var bx1 := x0 + 13
	var head_x := bx1 if face_right else bx0
	var tail_x := bx0 if face_right else bx1

	# Four sure-footed grounded hooves & sturdy legs (rooted 2 voxels down for 18% switchback slopes!)
	for lx: int in [bx0 + 1, bx1 - 2]:
		for lz: int in [zc - 2, zc + 2]:
			st.fill_box_g(Vector3i(lx, maxi(0, y_ground - 2), lz), Vector3i(lx + 1, y_ground + 1, lz), &"animal_dark")
			st.fill_box_g(Vector3i(lx, y_ground + 2, lz), Vector3i(lx + 1, y_ground + 6, lz), &"mule_coat")

	# Compact sturdy mountain mule body + pale belly
	st.fill_box_g(Vector3i(bx0, y_ground + 6, zc - 2), Vector3i(bx1, y_ground + 11, zc + 2), &"mule_coat")
	st.fill_box_g(Vector3i(bx0 + 1, y_ground + 6, zc - 1), Vector3i(bx1 - 1, y_ground + 6, zc + 1), &"mule_muzzle")
	st.line6_g(Vector3i(tail_x, y_ground + 10, zc), Vector3i(tail_x - dir * 3, y_ground + 5, zc), &"animal_dark")

	# Neck, Mule Head, Pale Mealy Muzzle & Long Upright Mule Ears!
	st.fill_box_g(Vector3i(head_x - 1, y_ground + 10, zc - 1), Vector3i(head_x + 2 * dir, y_ground + 14, zc + 1), &"mule_coat")
	st.fill_box_g(Vector3i(head_x + dir, y_ground + 12, zc - 1), Vector3i(head_x + 4 * dir, y_ground + 15, zc + 1), &"mule_coat")
	st.fill_box_g(Vector3i(head_x + 4 * dir, y_ground + 12, zc - 1), Vector3i(head_x + 5 * dir, y_ground + 14, zc + 1), &"mule_muzzle")
	# Iconic long mule ears
	st.fill_box_g(Vector3i(head_x + dir, y_ground + 16, zc - 1), Vector3i(head_x + dir, y_ground + 18, zc - 1), &"mule_coat")
	st.fill_box_g(Vector3i(head_x + dir, y_ground + 16, zc + 1), Vector3i(head_x + dir, y_ground + 18, zc + 1), &"mule_coat")
	st.put_g(head_x + dir, y_ground + 18, zc - 1, &"animal_dark", 0)
	st.put_g(head_x + dir, y_ground + 18, zc + 1, &"animal_dark", 0)

	# Heavy Wooden Pack-Saddle & Saddle-Cloth Blanket (§3.4 Matte!)
	st.fill_box_g(Vector3i(bx0 + 2, y_ground + 9, zc - 3), Vector3i(bx1 - 2, y_ground + 12, zc + 3), &"wool_blanket")
	st.fill_box_g(Vector3i(bx0 + 3, y_ground + 12, zc - 3), Vector3i(bx1 - 3, y_ground + 13, zc + 3), &"leather")

	if cargo_kind == &"italian_silk":
		# Vivid CRIMSON & INDIGO ITALIAN SILK BALES strapped tightly onto BOTH panniers + top roll (§3.4 Matte!)
		st.fill_box_g(Vector3i(bx0 + 2, y_ground + 8, zc - 6), Vector3i(bx1 - 2, y_ground + 14, zc - 3), &"silk_crimson")
		st.fill_box_g(Vector3i(bx0 + 2, y_ground + 8, zc + 3), Vector3i(bx1 - 2, y_ground + 14, zc + 6), &"silk_crimson")
		st.fill_box_g(Vector3i(bx0 + 3, y_ground + 14, zc - 4), Vector3i(bx1 - 3, y_ground + 17, zc + 4), &"silk_indigo")
		# Hemp rope lashings wrapping the silk bales
		for rx: int in [bx0 + 4, bx1 - 4]:
			st.fill_box_g(Vector3i(rx, y_ground + 8, zc - 6), Vector3i(rx, y_ground + 17, zc + 6), &"hemp_rope")
	else:
		# Gleaming MILANESE FLUTED PLATE ARMOUR CRATES strapped on both flanks + polished steel helmet crest!
		st.fill_box_g(Vector3i(bx0 + 2, y_ground + 8, zc - 6), Vector3i(bx1 - 2, y_ground + 14, zc - 3), &"timber_oak")
		st.fill_box_g(Vector3i(bx0 + 2, y_ground + 8, zc + 3), Vector3i(bx1 - 2, y_ground + 14, zc + 6), &"timber_oak")
		st.fill_box_g(Vector3i(bx0 + 3, y_ground + 9, zc - 6), Vector3i(bx1 - 3, y_ground + 13, zc - 6), &"milan_steel")
		st.fill_box_g(Vector3i(bx0 + 3, y_ground + 9, zc + 6), Vector3i(bx1 - 3, y_ground + 13, zc + 6), &"milan_steel")
		st.fill_box_g(Vector3i(bx0 + 3, y_ground + 14, zc - 3), Vector3i(bx1 - 3, y_ground + 17, zc + 3), &"milan_steel")
		st.fill_box_g(Vector3i(bx0 + 5, y_ground + 17, zc - 1), Vector3i(bx1 - 5, y_ground + 18, zc + 1), &"brass")
		for rx: int in [bx0 + 4, bx1 - 4]:
			st.fill_box_g(Vector3i(rx, y_ground + 8, zc - 6), Vector3i(rx, y_ground + 17, zc + 6), &"iron")


static func _build_snow_cairn(st: _AlpineBuildState, x: int, y_base: int, z: int) -> void:
	st.fill_box_g(Vector3i(x - 2, maxi(0, y_base - 3), z - 2), Vector3i(x + 2, y_base + 2, z + 2), &"granite")
	st.fill_box_g(Vector3i(x - 1, y_base + 3, z - 1), Vector3i(x + 1, y_base + 5, z + 1), &"coping_stone")
	st.put_g(x, y_base + 6, z, &"granite", 0)
	st.put_g(x, y_base + 7, z, &"snow_bright", 0)


static func _build_alpine_lantern_post(st: _AlpineBuildState, x: int, y_base: int, z: int) -> void:
	st.fill_box_g(Vector3i(x, maxi(0, y_base - 3), z), Vector3i(x, y_base + 12, z), &"iron")
	st.fill_box_g(Vector3i(x, y_base + 12, z), Vector3i(x + 3, y_base + 12, z), &"iron")
	st.fill_box_g(Vector3i(x + 2, y_base + 10, z - 1), Vector3i(x + 4, y_base + 11, z + 1), &"lantern_warm")
	st.put_g(x + 3, y_base + 13, z, &"snow_bright", 0)
	st.add_light(Vector3(st.wp(x + 3, y_base + 10, z)), &"LAMP", 2.0, 12.0)


static func _build_snow_pine(st: _AlpineBuildState, cx: int, y_base: int, cz: int, height: int) -> void:
	# Trunk grounded deep into alpine rock/snow base (y_base - 6 .. y_base + height - 2) for 0 floaters!
	st.fill_box_g(Vector3i(cx, maxi(0, y_base - 6), cz), Vector3i(cx + 1, y_base + height - 2, cz + 1), &"dark_timber")
	for dy in range(4, height):
		var frac := float(height - dy) / float(maxi(1, height - 4))
		var r := maxi(1, int(round(frac * 6.5)))
		if dy % 4 == 0:
			r = maxi(1, r - 1)
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if dx * dx + dz * dz <= r * r + 1:
					var is_snow_top := (dy % 4 == 3 or dy >= height - 2)
					st.put_g(cx + dx, y_base + dy, cz + dz, &"snow_bright" if is_snow_top else &"pine_needle", (dx + dy + dz) % 4)


# ===================================================================== Live HeraldryGenerator Flags & Wall Banners (§3.4 Matte!)

static func _stamp_heraldry_flag_on_staff(
	st: _AlpineBuildState,
	start_x: int,
	top_y: int,
	z: int,
	dir_x: Vector3i,
	arms: Dictionary,
	fw: int,
	fh: int
) -> void:
	var div := String(arms.get("division", "cross")).to_lower()
	var f1 := String(arms.get("field_primary", "gules")).to_lower()
	var f2 := String(arms.get("field_secondary", "argent")).to_lower()
	var ch := String(arms.get("charge", "star")).to_lower()
	var ct := String(arms.get("charge_tincture", "or")).to_lower()

	var g1: StringName = (HeraldryGenerator.TINCTURE_SPEC.get(f1, HeraldryGenerator.TINCTURE_SPEC["gules"]) as Dictionary)["palette_group"]
	var g2: StringName = (HeraldryGenerator.TINCTURE_SPEC.get(f2, HeraldryGenerator.TINCTURE_SPEC["argent"]) as Dictionary)["palette_group"]
	var gc: StringName = (HeraldryGenerator.TINCTURE_SPEC.get(ct, HeraldryGenerator.TINCTURE_SPEC["or"]) as Dictionary)["palette_group"]
	var bmp: Array = HeraldryGenerator.CHARGE_BITMAPS.get(ch, HeraldryGenerator.CHARGE_BITMAPS["star"])

	var step_x := 1 if dir_x.x >= 0 else -1
	for ci in fw:
		st.put_g(start_x + ci * step_x, top_y + 1, z, &"timber_oak", 0)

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
	st: _AlpineBuildState,
	ax: int,
	top_y: int,
	az: int,
	normal_dir: Vector3i,
	arms: Dictionary,
	bw: int = 16,
	bh: int = 14
) -> void:
	var div := String(arms.get("division", "cross")).to_lower()
	var f1 := String(arms.get("field_primary", "gules")).to_lower()
	var f2 := String(arms.get("field_secondary", "argent")).to_lower()
	var ch := String(arms.get("charge", "star")).to_lower()
	var ct := String(arms.get("charge_tincture", "or")).to_lower()

	var g1: StringName = (HeraldryGenerator.TINCTURE_SPEC.get(f1, HeraldryGenerator.TINCTURE_SPEC["gules"]) as Dictionary)["palette_group"]
	var g2: StringName = (HeraldryGenerator.TINCTURE_SPEC.get(f2, HeraldryGenerator.TINCTURE_SPEC["argent"]) as Dictionary)["palette_group"]
	var gc: StringName = (HeraldryGenerator.TINCTURE_SPEC.get(ct, HeraldryGenerator.TINCTURE_SPEC["or"]) as Dictionary)["palette_group"]
	var bmp: Array = HeraldryGenerator.CHARGE_BITMAPS.get(ch, HeraldryGenerator.CHARGE_BITMAPS["star"])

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

class _AlpineBuildState:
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
		var g: StringName = group if pal.groups.has(group) else &"granite"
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

	## Thick 6-connected timber beam / warning horn tube connecting `a` to `b`.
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

	func fill_ground_pad(surface_group := &"snow_shade", sub_group := &"dark_cliff") -> void:
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"snow_shade"
		var sub_g: StringName = sub_group if pal.groups.has(sub_group) else &"dark_cliff"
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
		res["hash"] = AlpineVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
