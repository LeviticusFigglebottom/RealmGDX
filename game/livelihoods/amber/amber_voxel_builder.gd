class_name AmberVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Medieval Baltic Amber-Dredgers, Mediterranean Red-Coral
## Fisheries, Turned-Amber Paternoster Guilds & *Bernsteinregal* Strand-Warden Watchhouse
## Dioramas natively inside `game/livelihoods/amber/` for REALM: Living World (`RealmGDX`).
##
## Exact 4 luminous amber-gold & scarlet-coral medieval voxel dioramas (`1/16 m` scale, 4-way facing):
##   1. `storm_tide_amber_strand_camp`          — Dramatic windy northern Baltic sandy shore lined with
##                                                 foamy rolling surf waves, dark seaweed wrack speckled
##                                                 with GLOWING GOLDEN-HONEY AMBER NODULES, long-handled
##                                                 wooden amber dip-nets, timber storm-windbreak shelter
##                                                 with warm brazier, wicker hampers & Crown Strand-Warden
##                                                 Banner (STYLE_RULES §3.4 matte).
##   2. `amber_paternoster_turning_atelier`     — Warm half-timbered Hanseatic guild workshop with a
##                                                 foot-treadle wooden bead-turning lathe, glowing 145°C
##                                                 copper linseed-oil clarification pot over low brick
##                                                 brazier, dark-velvet display board draped with luminous
##                                                 Golden-Amber Paternoster Rosaries & magnified Insect-
##                                                 Inclusion Amber Medallion under brass OpticsLensSim loupe!
##   3. `mediterranean_coral_dredger_wharf`     — Sun-drenched terracotta & limestone harbour quay over
##                                                 crystal turquoise cove water with a wooden lateen
##                                                 coral-boat carrying a weighted wooden St. Andrew's
##                                                 cross-beam `ingegno` trawl draped in vibrant branching
##                                                 SCARLET RED-CORAL, coral-polishing bench & gilded
##                                                 scarlet coral brooch chest!
##   4. `strand_warden_brine_assay_watchhouse`  — Sturdy coastal stone watchhouse featuring a clear wooden
##                                                 Saturated Salt-Brine Buoyancy Tank (showing genuine
##                                                 golden amber FLOATING at top while dark fake glass SINKS
##                                                 to bottom!), warm-needle brazier, brass electrostatic
##                                                 chaff-dish, confiscation chest & Strand-Right Decree!
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad `y <= origin.y - 1`)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/interactable/light transforms
##   - Compact shared 8-bit `VoxelPalette` strictly < 255 entries (`<= 195`)
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, roughness >= 0.85,
##     metallic == 0.0 per STYLE_RULES §3.4 — including all 7 live HeraldryGenerator tincture cloths!)
##   - 100% deterministic via `RealmRng`, `HeraldryGenerator` & `VoxelVolume.hash3` (ZERO raw RNG,
##     ZERO player singletons, ZERO raw keys).

const ALL_ASSEMBLIES: Array[StringName] = [
	&"storm_tide_amber_strand_camp",
	&"amber_paternoster_turning_atelier",
	&"mediterranean_coral_dredger_wharf",
	&"strand_warden_brine_assay_watchhouse",
]

const LOT_SIZES := {
	&"storm_tide_amber_strand_camp":         Vector3i(132, 76, 112),
	&"amber_paternoster_turning_atelier":    Vector3i(132, 76, 112),
	&"mediterranean_coral_dredger_wharf":    Vector3i(132, 76, 112),
	&"strand_warden_brine_assay_watchhouse": Vector3i(132, 76, 112),
}

const DEFAULT_BIOME := {
	&"storm_tide_amber_strand_camp":         &"lakeland",
	&"amber_paternoster_turning_atelier":    &"temperate_meadow",
	&"mediterranean_coral_dredger_wharf":    &"temperate_meadow",
	&"strand_warden_brine_assay_watchhouse": &"lakeland",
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
	&"velvet_cloth",
	&"awning_cloth",
	&"vellum",
	&"her_or",
	&"her_argent",
	&"her_gules",
	&"her_azure",
	&"her_vert",
	&"her_sable",
	&"her_purpure",
]

## Lean biome shade caps keeping the merged amber-and-coral palette strictly <= 195 / 255.
const _SHADE_CAPS := {
	&"grass": 2, &"dirt": 2, &"soil": 1,
	&"stone": 2, &"dstone": 2, &"ashlar": 3, &"cobble": 2, &"mortar": 1,
	&"wood": 2, &"plank": 3, &"oak": 3, &"doak": 3, &"bark": 2,
	&"iron": 2, &"slate": 2, &"plast": 2,
	&"canvas": 2, &"linen": 2, &"rope": 2, &"rug": 2,
}

## Curated Baltic storm-sand, surf-foam, seaweed wrack, luminous honey-cognac amber, branching
## Mediterranean scarlet red-coral, terracotta roof tiles, limestone quay, turquoise cove water,
## clear salt-brine tank glass, dark fake glass & matte non-swaying cloths (§3.4).
const _AMBER_EXTRA_GROUPS := [
	# Matte non-swaying Cloth, Velvet Rosary Board, Harbour Awning, Vellum & Live HeraldryGenerator (§3.4)
	[&"velvet_cloth",  ["#241428", "#361e3c", "#180d1c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"awning_cloth",  ["#c8462c", "#e4d8be", "#98301c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"vellum",        ["#f2e5c6", "#ded0ac", "#c6b48c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_or",        ["#e2b638", "#f8da72", "#a67e1a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_argent",    ["#ece6d8", "#fcfaf2", "#b4ac9a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_gules",     ["#a82422", "#cf3c36", "#6d1414"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_azure",     ["#1f4c8f", "#356bba", "#122e59"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_vert",      ["#23693c", "#358c54", "#144224"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_sable",     ["#222228", "#3a3a44", "#101014"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_purpure",   ["#662872", "#8a3e99", "#3f1647"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# Baltic Coast Sand, Seaweed Wrack, Surf Waves, Mediterranean Limestone, Terracotta & Turquoise Cove
	[&"baltic_sand",   ["#cbb488", "#baa274", "#dcc89e"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"wet_sand",      ["#8c7652", "#786444", "#9e8862"], 0.0, false, VoxelPalette.Surface.MUD],
	[&"seaweed_wrack", ["#243018", "#344222", "#182210"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"baltic_surf",   ["#1d4f68", "#2d6c88", "#153a4e"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"sea_foam",      ["#e4f4f8", "#c2e2ec", "#f6fcfe"], 0.0, false, VoxelPalette.Surface.MATTE],
	[&"cove_water",    ["#1494a8", "#26bcc8", "#5ce0e6"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"limestone",     ["#dfd3b8", "#efe6cf", "#c4b698"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"terracotta",    ["#b8502e", "#d2643e", "#903a20"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"hanseatic_brick",["#983d28", "#b44e34", "#762c1c"],0.0, false, VoxelPalette.Surface.STONE],
	[&"coastal_stone", ["#747a82", "#8a9098", "#585e66"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"wicker_hamper", ["#b68a46", "#9a7234", "#cca25a"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"driftwood",     ["#7a6e5e", "#645a4c", "#928472"], 0.0, false, VoxelPalette.Surface.WOOD],
	# Luminous Honey-Cognac Baltic Amber, Scarlet Red-Coral, Metals, Brine Tank & Fake Lead Glass
	[&"amber_honey",   ["#e68e12", "#ffb42c", "#b86408"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"amber_insect",  ["#24160c", "#3a2414"],            0.0, false, VoxelPalette.Surface.MATTE],
	[&"coral_scarlet", ["#d82424", "#f4443c", "#a01418"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"gold_bright",   ["#ecc030", "#ffe068", "#bc901a"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"copper_pot",    ["#d87038", "#f08e52", "#b05224"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"iron_band",     ["#2c3038", "#424854", "#1c2026"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brine_clear",   ["#8ad6e4", "#b4ecf4", "#64b6c8"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"fake_glass",    ["#322e2a", "#463e34", "#201e1c"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"straw_chaff",   ["#e6cc74", "#d0b254"],            0.0, false, VoxelPalette.Surface.SOIL],
	[&"wax_red",       ["#b81c24", "#e0303a", "#821016"], 0.0, false, VoxelPalette.Surface.SKIN],
	# Emissives: Rich Luminous Honey-Cognac Baltic Amber, Warm Hearth Brazier & Coral Sheen (NEVER cloth!)
	[&"amber_glow",    ["#e6820c", "#ffad22", "#c86206"], 0.0, true,  VoxelPalette.Surface.GLASS],
	[&"hearth_fire",   ["#ff5a14", "#ff9624", "#ffdc58"], 0.0, true,  VoxelPalette.Surface.MATTE],
	[&"coral_glow",    ["#e82822", "#ff5244"],            0.0, true,  VoxelPalette.Surface.SKIN],
]


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ASSEMBLIES:
		return sn
	return &"storm_tide_amber_strand_camp"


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


## Builds a compact deterministic shared 8-bit `VoxelPalette` (strictly < 255 entries, <= 195)
## uniting Baltic storm-surf, glowing honey-gold amber, Mediterranean scarlet coral, copper oil baths,
## clear brine tank glass & all 7 live HeraldryGenerator matte tincture cloths (STYLE_RULES §3.4).
static func amber_profile(biome_id: StringName = &"lakeland", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"lakeland"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("amber_coral_" + String(valid_b))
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

	for item: Array in _AMBER_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	# Essential structural fallbacks
	if not compact.groups.has(&"ashlar"):
		compact.register_group(&"ashlar", ["#8c8a84", "#787670", "#64625c"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"dstone"):
		compact.register_group(&"dstone", ["#4c5056", "#5c6066"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"cobble"):
		compact.register_group(&"cobble", ["#72767c", "#84888e"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"oak"):
		compact.register_group(&"oak", ["#705032", "#5a3e26", "#46301e"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"doak"):
		compact.register_group(&"doak", ["#3c2a1c", "#2e2016", "#221810"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"plank"):
		compact.register_group(&"plank", ["#86603c", "#725030", "#986e44"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"slate"):
		compact.register_group(&"slate", ["#384250", "#2a323e"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"plast"):
		compact.register_group(&"plast", ["#ece0c8", "#dacca8"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"canvas"):
		compact.register_group(&"canvas", ["#e4d8bc", "#cfc2a4"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"linen"):
		compact.register_group(&"linen", ["#f0e6d0", "#d8ccae"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rope"):
		compact.register_group(&"rope", ["#b29866", "#967e50"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rug"):
		compact.register_group(&"rug", ["#882028", "#a42a34"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"dirt"):
		compact.register_group(&"dirt", ["#54422c", "#423220"], 0.0, false, VoxelPalette.Surface.SOIL)
	if not compact.groups.has(&"iron"):
		compact.register_group(&"iron", ["#32363e", "#464c56"], 0.0, false, VoxelPalette.Surface.METAL)

	prof.palette = compact
	return prof


## Audits every cloth group (including all 7 HeraldryGenerator cloth tinctures!) for strict STYLE_RULES §3.4.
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


## Pure deterministic planner for all 4 Baltic amber & Mediterranean scarlet-coral dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"storm_tide_amber_strand_camp"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"lakeland")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 8901))), 8901)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(132, 76, 112))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	var hearth_lit := bool(spec.get("hearth_lit", ctx.get("hearth_lit", true)))
	var data_dir := str(ctx.get("data_dir", ""))

	# Live 100% Rule-of-Tincture HeraldryGenerator Strand-Warden & Paternoster Guild Banners!
	var arms: Dictionary = {}
	if spec.has("heraldry_arms") and spec["heraldry_arms"] is Dictionary:
		arms = (spec["heraldry_arms"] as Dictionary).duplicate(true)
	else:
		var idx := ALL_ASSEMBLIES.find(aid)
		if idx == 0 or idx == 3:
			arms = AmberCoralSim.build_strand_warden_arms(p_seed, 9101 + idx * 53, "fjordfolk", "Crown Strand-Warden of the Bernsteinregal")
		else:
			arms = AmberCoralSim.build_paternoster_guild_arms(p_seed, 9201 + idx * 59, "imperial" if idx == 2 else "hearthfolk",
				"Mediterranean Red-Coral Guild" if idx == 2 else "Baltic Paternoster-Turners Guild")

	return {
		"version": 1,
		"assembly_id": aid,
		"biome": biome,
		"seed": p_seed,
		"facing": facing,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"hearth_lit": hearth_lit,
		"heraldry_arms": arms,
		"data_dir": data_dir,
	}


## Builds the planned diorama into `world` anchored at `origin` (`origin.y` = base walk level).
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
	var prof := amber_profile(biome, &"", str(norm.get("data_dir", "")))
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
		var st := _AmberBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _AmberBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _AmberBuildState) -> void:
	match aid:
		&"storm_tide_amber_strand_camp":
			_build_storm_tide_amber_strand_camp(st)
		&"amber_paternoster_turning_atelier":
			_build_amber_paternoster_turning_atelier(st)
		&"mediterranean_coral_dredger_wharf":
			_build_mediterranean_coral_dredger_wharf(st)
		&"strand_warden_brine_assay_watchhouse":
			_build_strand_warden_brine_assay_watchhouse(st)


# ==============================================================================
# Shared Grounded Props, Heraldic Banners, Amber Nodules & Branching Scarlet Coral
# ==============================================================================

static func _tincture_group(tincture: String) -> StringName:
	var spec: Dictionary = HeraldryGenerator.TINCTURE_SPEC.get(tincture, {})
	if spec.has("palette_group"):
		return spec["palette_group"] as StringName
	return &"her_azure"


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


## Builds a grounded coastal stone plinth & timber mast flying a live 100% RoT matte banner (§3.4).
static func _build_heraldic_banner_post(
	st: _AmberBuildState,
	px: int,
	base_y: int,
	pz: int,
	pole_h: int,
	bw: int,
	bh: int,
	arms: Dictionary
) -> void:
	var g1 := _tincture_group(String(arms.get("field_primary", "azure")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "or")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "or")))
	var div := String(arms.get("division", "per_fess"))

	st.fill_box_g(Vector3i(px - 2, base_y, pz - 2), Vector3i(px + 2, base_y + 2, pz + 2), &"coastal_stone", 2)
	st.fill_timber_box(Vector3i(px, base_y, pz), Vector3i(px + 1, base_y + pole_h, pz + 1), true, &"doak")
	st.fill_box_g(Vector3i(px, base_y + pole_h + 1, pz), Vector3i(px + 1, base_y + pole_h + 2, pz + 1), &"gold_bright", 1)

	var bar_y := base_y + pole_h - 2
	st.fill_timber_box(Vector3i(px - bw / 2, bar_y, pz), Vector3i(px + bw / 2, bar_y + 1, pz + 1), false, &"doak")

	var x0 := px - bw / 2 + 1
	var x1 := px + bw / 2 - 1
	for dy in range(1, bh + 1):
		var by := bar_y - dy
		if by < base_y + 3:
			break
		var ny := (dy * 1000) / maxi(1, bh)
		for bx in range(x0, x1 + 1):
			var dist_mid := absi(bx - px)
			if dy > bh - 3 and dist_mid <= (dy - (bh - 3)):
				continue
			var nx := ((bx - px) * 1000) / maxi(1, bw / 2)
			var slot := _heraldic_division_slot(div, nx, ny)
			var grp := g2 if slot == 1 else g1
			if absi(bx - px) <= 2 and dy >= bh / 3 and dy <= (bh * 2) / 3:
				if (absi(bx - px) + absi(dy - bh / 2)) <= 3:
					grp = gc
			st.put_g(bx, by, pz + 1, grp, 0)


## Builds a grounded glowing golden-honey Baltic amber nodule cluster (`0` floaters!).
static func _build_amber_nodule(st: _AmberBuildState, cx: int, base_y: int, cz: int, rad: int, glowing: bool = true) -> void:
	for dy in range(0, rad + 1):
		var r := maxi(0, rad - (dy / 2))
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if dx * dx + dz * dz <= r * r:
					var grp := &"amber_glow" if (glowing and (dy >= 1 or (dx == 0 and dz == 0))) else &"amber_honey"
					st.put_g(cx + dx, base_y + dy, cz + dz, grp, 1 if dy >= 1 else 0)


## Builds a woven wicker amber collection hamper brimming with luminous golden amber!
static func _build_wicker_amber_hamper(st: _AmberBuildState, cx: int, base_y: int, cz: int, rad: int = 4, h: int = 7) -> void:
	for dy in range(0, h):
		var r := rad if dy >= 2 else maxi(2, rad - 1)
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= r * r:
					var on_rim := d2 >= (r - 1) * (r - 1)
					if dy == 0 or on_rim:
						st.put_g(cx + dx, base_y + dy, cz + dz, &"wicker_hamper", (dx + dy + dz) & 1)
					elif dy >= h - 3:
						st.put_g(cx + dx, base_y + dy, cz + dz, &"amber_glow" if ((dx + dz) & 1) == 0 else &"amber_honey", 1)
	# Mound of glowing golden amber nodules crowning the wicker hamper!
	_build_amber_nodule(st, cx, base_y + h, cz, maxi(2, rad - 1), true)


## Builds a branching vibrant Scarlet Red-Coral tree (`Corallium rubrum`) grounded at `base` (`0` floaters!).
static func _build_scarlet_coral_branch(st: _AmberBuildState, base: Vector3i, h: int, spread: int, with_glow: bool = true) -> void:
	var tip_main := base + Vector3i(0, h, 0)
	st.line6_g(base, tip_main, &"coral_scarlet", 0)
	st.put_g(base.x + 1, base.y, base.z, &"coral_scarlet", 2)
	var branches := [
		[base + Vector3i(0, h / 3, 0), base + Vector3i(-spread, (h * 2) / 3 + 1, spread / 2)],
		[base + Vector3i(0, h / 2, 0), base + Vector3i(spread, h - 1, -spread / 2)],
		[base + Vector3i(0, (h * 2) / 3, 0), base + Vector3i(-spread / 2, h + 1, -spread)],
		[base + Vector3i(0, (h * 2) / 3, 0), base + Vector3i(spread / 2, h + 1, spread)],
	]
	for br: Array in branches:
		var p0: Vector3i = br[0]
		var p1: Vector3i = br[1]
		st.line6_g(p0, p1, &"coral_scarlet", 1)
		if with_glow:
			st.put_g(p1.x, p1.y, p1.z, &"coral_glow", 0)
	if with_glow:
		st.put_g(tip_main.x, tip_main.y, tip_main.z, &"coral_glow", 1)


# ==============================================================================
# Diorama 1: `storm_tide_amber_strand_camp`
# ==============================================================================

static func _build_storm_tide_amber_strand_camp(st: _AmberBuildState) -> void:
	st.fill_ground_pad(&"baltic_sand")

	# Sloping Baltic storm beach: dry upper dunes (z=0..54), dark wet surf-line sand (z=55..74),
	# and foaming rolling slate-teal Baltic surf waves (z=75..111)!
	for lz in range(0, 112):
		for lx in range(0, 132):
			var wave_off := roundi(sin(float(lx) * 0.085) * 4.0 + cos(float(lx) * 0.04) * 2.0)
			var shore_z := 74 + wave_off
			var h := VoxelVolume.hash3(lx / 2, 1, lz / 2)
			if lz >= shore_z:
				var depth := lz - shore_z
				if depth <= 2 or (depth >= 12 and depth <= 15) or (depth >= 25 and depth <= 28):
					st.put_g(lx, -1, lz, &"sea_foam", 0 if h > 0.4 else 1)
				else:
					st.put_g(lx, -1, lz, &"baltic_surf", 1 if h > 0.5 else 0)
			elif lz >= shore_z - 16:
				st.put_g(lx, -1, lz, &"wet_sand", int(h * 3.0) % 3)
			else:
				st.put_g(lx, -1, lz, &"baltic_sand", int(h * 3.0) % 3)

	# 1. FOAMY ROLLING BALTIC SURF WAVE CRESTS (y = 0..4, 6-connected to ocean pad!)
	for crest_base_z: int in [88, 102]:
		for lx in range(2, 130):
			var cz := crest_base_z + roundi(sin(float(lx) * 0.09 + float(crest_base_z) * 0.1) * 3.0)
			var ch := 3 if (lx % 7 < 5) else 2
			st.fill_box_g(Vector3i(lx, 0, cz - 2), Vector3i(lx, ch - 1, cz + 2), &"baltic_surf", 1)
			st.fill_box_g(Vector3i(lx, ch, cz - 1), Vector3i(lx, ch + 1, cz), &"sea_foam", (lx & 1))

	# 2. DARK SEAWEED WRACK LINE SPECKLED WITH GLOWING GOLDEN-HONEY AMBER NODULES (`z = 58..76`)!
	for lx in range(8, 124):
		var wrack_z := 66 + roundi(sin(float(lx) * 0.085) * 4.0)
		var h := VoxelVolume.hash3(lx, 2, wrack_z)
		if h > 0.18:
			st.fill_box_g(Vector3i(lx, 0, wrack_z - 3), Vector3i(lx, 0, wrack_z + 3), &"seaweed_wrack", int(h * 3.0) % 3)
			if h > 0.55:
				st.put_g(lx, 1, wrack_z, &"seaweed_wrack", 1)

	# 11 Luminous Golden-Honey Baltic Amber Nodules glistening right along the storm-tide seaweed wrack!
	var wrack_amber_xs := [14, 24, 34, 46, 56, 68, 78, 88, 98, 108, 118]
	for idx in wrack_amber_xs.size():
		var ax: int = wrack_amber_xs[idx]
		var az := 66 + roundi(sin(float(ax) * 0.085) * 4.0) + ((idx % 3) - 1) * 2
		var arad := 2 if (idx % 2 == 0) else 1
		_build_amber_nodule(st, ax, 0, az, arad, true)
		if idx % 3 == 0:
			st.add_light(Vector3(st.wp(ax, 3, az)), &"AMBER_GLOW", 1.35, 9.0)

	# 3. TIMBER STORM-WINDBREAK SHELTER & CRACKLING DRIFTWOOD BRAZIER (`x = 16..62, z = 14..48`)!
	# Grounded driftwood deck floor (y = 0)
	st.fill_timber_box(Vector3i(16, 0, 14), Vector3i(62, 0, 48), false, &"driftwood")
	# Rear North & West windbreak plank walls canted against northern Baltic gales!
	st.fill_timber_box(Vector3i(16, 0, 14), Vector3i(62, 24, 17), false, &"doak")
	st.fill_timber_box(Vector3i(16, 0, 14), Vector3i(19, 22, 46), false, &"driftwood")
	# Sturdy front oak support posts & diagonal storm wind-braces
	for px: int in [20, 40, 58]:
		st.fill_timber_box(Vector3i(px, 0, 44), Vector3i(px + 2, 18, 46), true, &"doak")
		st.line6_g(Vector3i(px + 1, 14, 44), Vector3i(px + 1, 20, 34), &"oak", 0)
	# Sweeping pitched plank storm-roof sloping down toward the northern gale
	for rz in range(12, 50):
		var ry := 25 - ((rz - 12) * 7) / 38
		st.fill_timber_box(Vector3i(14, ry, rz), Vector3i(64, ry + 1, rz), false, &"plank" if (rz & 1) == 0 else &"driftwood")
		if rz % 5 == 0:
			st.fill_box_g(Vector3i(14, ry + 2, rz), Vector3i(64, ry + 2, rz), &"doak", 0)

	# Sorting bench inside windbreak piled with prized translucent golden amber chunks!
	st.fill_timber_box(Vector3i(24, 1, 22), Vector3i(26, 8, 34), true, &"doak")
	st.fill_timber_box(Vector3i(46, 1, 22), Vector3i(48, 8, 34), true, &"doak")
	st.fill_timber_box(Vector3i(22, 8, 20), Vector3i(50, 9, 36), false, &"plank")
	st.fill_box_g(Vector3i(26, 10, 22), Vector3i(46, 10, 34), &"velvet_cloth", 0)
	_build_amber_nodule(st, 31, 11, 27, 3, true)
	_build_amber_nodule(st, 41, 11, 28, 2, true)
	st.add_light(Vector3(st.wp(36, 15, 28)), &"AMBER_GLOW", 1.8, 12.0)

	# Crackling Iron Storm-Brazier warming the amber-dredgers (`cx = 56, cz = 38`)!
	st.fill_box_g(Vector3i(51, 1, 34), Vector3i(60, 5, 43), &"coastal_stone", 2)
	st.fill_box_g(Vector3i(52, 5, 35), Vector3i(59, 7, 42), &"iron_band", 0)
	if bool(st.plan.get("hearth_lit", true)):
		st.fill_box_g(Vector3i(53, 8, 36), Vector3i(58, 9, 41), &"hearth_fire", 1)
		st.fill_box_g(Vector3i(54, 10, 37), Vector3i(57, 12, 40), &"hearth_fire", 2)
		st.add_light(Vector3(st.wp(56, 12, 39)), &"HEARTH_FIRE", 2.8, 16.0)

	# 4. LONG-HANDLED WOODEN AMBER DIP-NETS (`KÄSCHER`) & WICKER HAMPERS (`x = 68..106, z = 24..56`)!
	# Wooden net-drying A-frame rack holding 3 long-handled Baltic dip-nets (`Käscher`) with matte rope hoops (§3.4!)
	st.fill_timber_box(Vector3i(70, 0, 24), Vector3i(72, 16, 26), true, &"doak")
	st.fill_timber_box(Vector3i(94, 0, 24), Vector3i(96, 16, 26), true, &"doak")
	st.fill_timber_box(Vector3i(68, 15, 24), Vector3i(98, 16, 26), false, &"oak")
	for nx: int in [75, 83, 91]:
		st.line6_g(Vector3i(nx, 0, 35), Vector3i(nx, 23, 24), &"oak", 0)
		# Bent willow hoop & woven matte rope dip-net pocket cradling a golden amber nodule!
		st.fill_box_g(Vector3i(nx - 3, 21, 22), Vector3i(nx + 3, 27, 23), &"oak", 1)
		st.fill_box_g(Vector3i(nx - 2, 22, 22), Vector3i(nx + 2, 26, 23), &"rope", 0)
		st.put_g(nx, 24, 22, &"amber_glow", 1)

	# Four woven Wicker Collection Hampers overflowing with glowing golden amber!
	_build_wicker_amber_hamper(st, 72, 0, 44, 5, 8)
	_build_wicker_amber_hamper(st, 85, 0, 46, 4, 7)
	_build_wicker_amber_hamper(st, 97, 0, 42, 4, 7)
	_build_wicker_amber_hamper(st, 78, 0, 54, 3, 6)

	# 5. CROWN STRAND-WARDEN BANNER (100% RoT HeraldryGenerator, STYLE_RULES §3.4 Matte!)
	_build_heraldic_banner_post(st, 112, 0, 26, 38, 16, 20, st.plan.get("heraldry_arms", {}))

	st.door_world_pos = st.wp(66, 0, 74)
	st.walk_start_world = st.wp(66, 0, 58)
	st.walk_target_world = st.wp(42, 1, 44)
	st.walk_waypoints_world = [st.wp(66, 0, 58), st.wp(56, 0, 50), st.wp(42, 1, 44)]
	st.anchors["amber_wrack_line"] = st.wp(68, 1, 66)
	st.anchors["windbreak_shelter"] = st.wp(38, 9, 28)
	st.anchors["amber_hampers"] = st.wp(82, 8, 46)
	st.anchors["warden_banner"] = st.wp(112, 20, 26)
	st.interactables.append({"id": &"dredge_storm_strand", "world_pos": st.wp(68, 1, 66), "stand_pos": st.wp(68, 0, 58)})
	st.interactables.append({"id": &"amber_sorting_bench", "world_pos": st.wp(36, 10, 28), "stand_pos": st.wp(36, 1, 40)})


# ==============================================================================
# Diorama 2: `amber_paternoster_turning_atelier`
# ==============================================================================

static func _build_amber_paternoster_turning_atelier(st: _AmberBuildState) -> void:
	st.fill_ground_pad(&"cobble")

	# Cobbled Hanseatic guild lane around the warm half-timbered atelier (y = -1)
	for lz in range(0, 112):
		for lx in range(0, 132):
			var h := VoxelVolume.hash3(lx / 2, 2, lz / 2)
			if lx >= 14 and lx <= 114 and lz >= 14 and lz <= 80:
				st.put_g(lx, -1, lz, &"plank", int(h * 3.0) % 3)
			else:
				st.put_g(lx, -1, lz, &"cobble" if h > 0.3 else &"coastal_stone", int(h * 2.0) % 2)

	# 1. HALF-TIMBERED HANSEATIC PATERNOSTER GUILD WORKSHOP (`x = 14..114, z = 14..78`, South cutaway!)
	var wx0 := 14
	var wx1 := 114
	var wz0 := 14
	var wz1 := 78
	var wall_h := 34

	st.fill_timber_box(Vector3i(wx0, 0, wz0), Vector3i(wx1, 0, wz1), false, &"plank")
	# North, West & East lime-plaster walls framed with dark oak half-timber posts & beams!
	st.fill_box_g(Vector3i(wx0, 0, wz0), Vector3i(wx1, wall_h, wz0 + 3), &"plast", -1)
	st.fill_box_g(Vector3i(wx0, 0, wz0), Vector3i(wx0 + 3, wall_h, wz1), &"plast", -1)
	st.fill_box_g(Vector3i(wx1 - 3, 0, wz0), Vector3i(wx1, wall_h, wz1), &"plast", -1)
	# Cutaway South corner piers + red-brick foundation plinth
	st.fill_box_g(Vector3i(wx0, 0, wz0), Vector3i(wx1, 4, wz0 + 4), &"hanseatic_brick", -1)
	st.fill_box_g(Vector3i(wx0, 0, wz0), Vector3i(wx0 + 4, 4, wz1), &"hanseatic_brick", -1)
	st.fill_box_g(Vector3i(wx1 - 4, 0, wz0), Vector3i(wx1, 4, wz1), &"hanseatic_brick", -1)
	st.fill_box_g(Vector3i(wx0, 0, wz1 - 3), Vector3i(wx0 + 8, wall_h, wz1), &"plast", 0)
	st.fill_box_g(Vector3i(wx1 - 8, 0, wz1 - 3), Vector3i(wx1, wall_h, wz1), &"plast", 0)
	# Half-timbering dark oak studs & horizontal wall-plates (keeping South front cutaway completely open!)
	for tx: int in [wx0, wx0 + 24, wx0 + 50, wx0 + 76, wx1 - 3]:
		st.fill_timber_box(Vector3i(tx, 0, wz0), Vector3i(tx + 2, wall_h, wz0 + 4), true, &"doak")
	st.fill_timber_box(Vector3i(wx0, 16, wz0), Vector3i(wx1, 18, wz0 + 4), false, &"doak")
	st.fill_timber_box(Vector3i(wx0, wall_h - 2, wz0), Vector3i(wx1, wall_h, wz0 + 4), false, &"doak")
	st.fill_timber_box(Vector3i(wx0, wall_h - 2, wz0), Vector3i(wx0 + 4, wall_h, wz1), false, &"doak")
	st.fill_timber_box(Vector3i(wx1 - 4, wall_h - 2, wz0), Vector3i(wx1, wall_h, wz1), false, &"doak")
	# Warm glowing leaded windows along the rear North wall!
	for win_x: int in [30, 84]:
		st.fill_box_g(Vector3i(win_x, 19, wz0 + 1), Vector3i(win_x + 12, 28, wz0 + 3), &"amber_honey", 1)
		st.fill_timber_box(Vector3i(win_x + 6, 19, wz0 + 1), Vector3i(win_x + 6, 28, wz0 + 3), true, &"doak")
		st.fill_timber_box(Vector3i(win_x, 23, wz0 + 1), Vector3i(win_x + 12, 24, wz0 + 3), false, &"doak")

	# Steep Hanseatic Terracotta-Tile Cutaway Roof over rear half (leaving oil bath, lathe & velvet rosaries 100% open to view!)
	for dy in range(0, 18):
		var z_back := wz0 - 1 + dy
		st.fill_box_g(Vector3i(wx0 - 2, wall_h + dy, z_back), Vector3i(wx1 + 2, wall_h + dy, mini(wz0 + 24, z_back + 4)), &"terracotta", (dy & 1))
		# Classic stepped Hanseatic half-timber gable cheeks on West & East rear walls
		var g_z1 := maxi(wz0 + 4, wz0 + 28 - dy)
		st.fill_box_g(Vector3i(wx0, wall_h + dy, wz0 + dy), Vector3i(wx0 + 3, wall_h + dy, g_z1), &"plast", 0)
		st.fill_box_g(Vector3i(wx1 - 3, wall_h + dy, wz0 + dy), Vector3i(wx1, wall_h + dy, g_z1), &"plast", 0)

	# 2. STATION A (WEST `x = 22..48, z = 40..68`): FOOT-TREADLE WOODEN BEAD-TURNING LATHE (`Drechselbank`)!
	# Heavy oak lathe bed & twin A-frame trestle legs
	st.fill_timber_box(Vector3i(24, 1, 46), Vector3i(27, 13, 62), true, &"doak")
	st.fill_timber_box(Vector3i(44, 1, 46), Vector3i(47, 13, 62), true, &"doak")
	st.fill_timber_box(Vector3i(22, 12, 48), Vector3i(49, 14, 60), false, &"oak")
	# Twin oak headstock & tailstock puppets holding iron spindle + spinning GLOWING GOLDEN AMBER BEAD!
	st.fill_timber_box(Vector3i(26, 14, 52), Vector3i(29, 22, 56), true, &"doak")
	st.fill_timber_box(Vector3i(42, 14, 52), Vector3i(45, 22, 56), true, &"doak")
	st.fill_box_g(Vector3i(29, 18, 54), Vector3i(42, 18, 54), &"iron_band", 1)
	_build_amber_nodule(st, 35, 17, 54, 2, true)
	# Foot treadle lever & matte rope drive-cord rising to overhead spring-pole lath!
	st.fill_timber_box(Vector3i(28, 2, 56), Vector3i(42, 3, 66), false, &"plank")
	st.line6_g(Vector3i(33, 3, 55), Vector3i(33, 30, 55), &"rope", 0)
	st.line6_g(Vector3i(19, 31, 46), Vector3i(36, 30, 55), &"oak", 0)
	# Pile of golden turned amber shavings below the lathe
	st.fill_box_g(Vector3i(30, 1, 50), Vector3i(40, 2, 55), &"amber_honey", 1)

	# 3. STATION B (CENTER `x = 54..78, z = 24..54`): GLOWING `145°C` COPPER LINSEED-OIL CLARIFICATION POT!
	# Low circular red-brick clarification brazier (`cx = 66, cz = 38, y = 1..10`)
	for ly in range(1, 11):
		for dx in range(-8, 9):
			for dz in range(-8, 9):
				if dx * dx + dz * dz <= 64:
					if dz >= 4 and absi(dx) <= 3 and ly >= 2 and ly <= 6:
						if bool(st.plan.get("hearth_lit", true)) and ly <= 5 and dz <= 6:
							st.put_g(66 + dx, ly, 38 + dz, &"hearth_fire", 1 if ly < 4 else 2)
						continue
					st.put_g(66 + dx, ly, 38 + dz, &"hanseatic_brick", (dx + ly + dz) & 1)
	if bool(st.plan.get("hearth_lit", true)):
		st.add_light(Vector3(st.wp(66, 5, 46)), &"HEARTH_FIRE", 2.0, 11.0)
	# Hammered Copper Linseed-Oil Clarification Cauldron (`y = 11..19`) filled with glowing 145°C cognac oil!
	for ly in range(11, 20):
		var r := 7 if ly <= 17 else 8
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= r * r:
					var rim := d2 >= (r - 1) * (r - 1)
					if ly == 11 or rim:
						st.put_g(66 + dx, ly, 38 + dz, &"copper_pot", 1 if dx < 0 else 0)
					elif ly <= 18:
						var is_nugget := (absi(dx) <= 2 and absi(dz) <= 2 and ly >= 16)
						st.put_g(66 + dx, ly, 38 + dz, &"amber_glow" if (is_nugget or ly == 18) else &"amber_honey", 1 if is_nugget else 0)
	st.add_light(Vector3(st.wp(66, 22, 38)), &"AMBER_GLOW", 2.4, 14.0)
	# Brass stirring ladle resting across the rim of the copper oil pot!
	st.line6_g(Vector3i(66, 17, 38), Vector3i(77, 25, 45), &"gold_bright", 1)

	# 4. STATION C (EAST `x = 80..108, z = 40..72`): VELVET PATERNOSTER DISPLAY BOARD & CRISTALLO LOUPE BENCH!
	# Oak Guild Presentation Bench draped in deep Matte Dark-Velvet (§3.4!)
	st.fill_timber_box(Vector3i(82, 1, 44), Vector3i(85, 11, 68), true, &"doak")
	st.fill_timber_box(Vector3i(104, 1, 44), Vector3i(107, 11, 68), true, &"doak")
	st.fill_timber_box(Vector3i(80, 11, 42), Vector3i(109, 12, 70), false, &"oak")
	st.fill_box_g(Vector3i(81, 13, 43), Vector3i(108, 13, 69), &"velvet_cloth", 0)
	# Tilted Velvet Rosary Display Board rising behind the bench (`z = 44..48, y = 14..30`)
	st.fill_timber_box(Vector3i(83, 14, 43), Vector3i(106, 30, 44), false, &"doak")
	st.fill_box_g(Vector3i(84, 15, 45), Vector3i(105, 29, 45), &"velvet_cloth", 0)
	# THREE LUMINOUS GOLDEN-AMBER PATERNOSTER ROSARIES draped on the velvet board!
	for r_cx: int in [89, 95, 101]:
		for by in range(18, 28):
			st.put_g(r_cx - 1, by, 46, &"amber_glow" if (by & 1) == 0 else &"amber_honey", 1)
			st.put_g(r_cx + 1, by, 46, &"amber_glow" if (by & 1) == 0 else &"amber_honey", 1)
		st.fill_box_g(Vector3i(r_cx - 1, 28, 46), Vector3i(r_cx + 1, 28, 46), &"gold_bright", 1)
		# Gilded Paternoster Cross pendant at bottom of each rosary!
		st.fill_box_g(Vector3i(r_cx, 15, 46), Vector3i(r_cx, 18, 46), &"gold_bright", 1)
		st.fill_box_g(Vector3i(r_cx - 1, 17, 46), Vector3i(r_cx + 1, 17, 46), &"gold_bright", 1)

	# MAGNIFIED PREHISTORIC INSECT-INCLUSION AMBER MEDALLION UNDER GLEAMING BRASS `OpticsLensSim` LOUPE!
	# Sculpted translucent honey-gold medallion on velvet cushion (`cx = 94, cz = 59, y = 14..18`)
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			if dx * dx + dz * dz <= 16:
				st.put_g(94 + dx, 14, 59 + dz, &"gold_bright", 0)
				if dx * dx + dz * dz <= 12:
					st.put_g(94 + dx, 15, 59 + dz, &"amber_glow", 1)
					st.put_g(94 + dx, 16, 59 + dz, &"amber_honey", 1)
	# Tiny dark fossil prehistoric insect silhouette suspended cleanly inside the medallion!
	st.fill_box_g(Vector3i(93, 16, 59), Vector3i(95, 16, 59), &"amber_insect", 0)
	st.put_g(94, 16, 58, &"amber_insect", 1)
	st.put_g(94, 16, 60, &"amber_insect", 1)
	# Brass Cristallo Loupe Stand arching directly over the medallion!
	st.fill_box_g(Vector3i(102, 14, 58), Vector3i(104, 24, 60), &"gold_bright", 0)
	st.fill_box_g(Vector3i(94, 23, 58), Vector3i(104, 24, 60), &"gold_bright", 1)
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 9:
				st.put_g(94 + dx, 22, 59 + dz, &"gold_bright" if d2 >= 5 else &"brine_clear", 1)
	st.add_light(Vector3(st.wp(94, 20, 59)), &"AMBER_GLOW", 2.2, 12.0)

	# 5. PATERNOSTER GUILD BANNER outside East Wall (`x = 122, z = 42`, 100% RoT §3.4 Matte!)
	_build_heraldic_banner_post(st, 122, 0, 42, 36, 14, 18, st.plan.get("heraldry_arms", {}))

	st.door_world_pos = st.wp(64, 0, 82)
	st.walk_start_world = st.wp(64, 0, 96)
	st.walk_target_world = st.wp(66, 1, 56)
	st.walk_waypoints_world = [st.wp(64, 0, 96), st.wp(64, 0, 80), st.wp(66, 1, 56)]
	st.anchors["turning_lathe"] = st.wp(35, 18, 54)
	st.anchors["clarification_oil_bath"] = st.wp(66, 18, 38)
	st.anchors["rosary_velvet_board"] = st.wp(95, 22, 46)
	st.anchors["insect_medallion_loupe"] = st.wp(94, 18, 59)
	st.interactables.append({"id": &"clarify_oil_bath", "world_pos": st.wp(66, 18, 38), "stand_pos": st.wp(66, 1, 52)})
	st.interactables.append({"id": &"paternoster_lathe", "world_pos": st.wp(35, 18, 54), "stand_pos": st.wp(35, 1, 66)})


# ==============================================================================
# Diorama 3: `mediterranean_coral_dredger_wharf`
# ==============================================================================

static func _build_mediterranean_coral_dredger_wharf(st: _AmberBuildState) -> void:
	st.fill_ground_pad(&"limestone")

	# Sun-drenched Mediterranean limestone harbour quay (z = 0..64) over crystal turquoise cove water (z = 65..111)!
	for lz in range(0, 112):
		for lx in range(0, 132):
			var h := VoxelVolume.hash3(lx / 2, 3, lz / 2)
			if lz >= 65:
				# Turquoise Mediterranean cove water with pale shallow reef shimmer!
				var is_shallow := (lz <= 72) or (lx >= 94 and lz <= 92)
				st.put_g(lx, -1, lz, &"cove_water", 2 if is_shallow else (1 if h > 0.45 else 0))
			else:
				st.put_g(lx, -1, lz, &"limestone", int(h * 3.0) % 3)

	# Raised dressed-limestone harbour seawall & quay deck (`z = 0..64, y = 0..4`)
	st.fill_box_g(Vector3i(4, 0, 4), Vector3i(128, 4, 64), &"limestone", -1)
	# Heavy iron mooring bollards along the seawall edge
	for bx: int in [18, 52, 86, 116]:
		st.fill_box_g(Vector3i(bx, 5, 61), Vector3i(bx + 2, 8, 63), &"iron_band", 0)
	# Submerged limestone reef shelf in SE cove sparkling with wild underwater Scarlet Red-Coral!
	st.fill_box_g(Vector3i(96, 0, 74), Vector3i(122, 1, 98), &"limestone", 2)
	_build_scarlet_coral_branch(st, Vector3i(104, 1, 82), 9, 4, true)
	_build_scarlet_coral_branch(st, Vector3i(114, 1, 90), 8, 4, true)
	_build_scarlet_coral_branch(st, Vector3i(100, 1, 93), 7, 3, true)
	st.add_light(Vector3(st.wp(108, 7, 86)), &"CORAL_GLOW", 1.8, 12.0)

	# 1. WEST QUAY: TERRACOTTA MEDITERRANEAN CORAL BOAT-SHED & MATTE STRIPED AWNING (`x = 10..56, z = 12..54`)!
	st.fill_box_g(Vector3i(12, 5, 14), Vector3i(54, 28, 18), &"limestone", -1)
	st.fill_box_g(Vector3i(12, 5, 14), Vector3i(16, 28, 46), &"limestone", -1)
	st.fill_box_g(Vector3i(50, 5, 14), Vector3i(54, 28, 36), &"limestone", -1)
	# Arched Mediterranean timber lintels & pitched terracotta barrel-tile roof!
	for dy in range(0, 14):
		var z0 := 12 + dy
		var z1 := 48 - dy
		if z0 <= z1:
			st.fill_box_g(Vector3i(10, 29 + dy, z0), Vector3i(56, 29 + dy, z0 + 2), &"terracotta", (dy & 1))
			st.fill_box_g(Vector3i(10, 29 + dy, z1 - 2), Vector3i(56, 29 + dy, z1), &"terracotta", (dy & 1))
			st.fill_box_g(Vector3i(12, 29 + dy, z0), Vector3i(15, 29 + dy, z1), &"limestone", 0)
			st.fill_box_g(Vector3i(51, 29 + dy, z0), Vector3i(54, 29 + dy, z1), &"limestone", 0)
	# Matte Terracotta-and-Cream Striped Sun Awning extending over the drying crates (§3.4!)
	for px: int in [16, 50]:
		st.fill_timber_box(Vector3i(px, 5, 52), Vector3i(px + 1, 22, 53), true, &"oak")
	for az in range(44, 55):
		var ay := 24 - ((az - 44) * 3) / 11
		for ax in range(15, 53):
			st.put_g(ax, ay, az, &"awning_cloth", 0 if ((ax / 3) & 1) == 0 else 1)
			st.put_g(ax, ay + 1, az, &"awning_cloth", 0 if ((ax / 3) & 1) == 0 else 1)

	# Drying crates heaped with vibrant branching Scarlet Red-Coral & terracotta amphorae!
	for cr_x: int in [22, 36]:
		st.fill_timber_box(Vector3i(cr_x, 5, 36), Vector3i(cr_x + 10, 11, 46), false, &"plank")
		_build_scarlet_coral_branch(st, Vector3i(cr_x + 5, 11, 41), 8, 4, true)
	for amp_x: int in [18, 24]:
		st.fill_box_g(Vector3i(amp_x, 5, 24), Vector3i(amp_x + 3, 12, 27), &"terracotta", 0)
		st.fill_box_g(Vector3i(amp_x + 1, 13, 25), Vector3i(amp_x + 2, 15, 26), &"terracotta", 1)

	# 2. EAST QUAY: CORAL-POLISHING BENCH & GILDED SCARLET CORAL BROOCH CHEST (`x = 64..112, z = 20..56`)!
	st.fill_timber_box(Vector3i(66, 5, 28), Vector3i(69, 14, 48), true, &"doak")
	st.fill_timber_box(Vector3i(102, 5, 28), Vector3i(105, 14, 48), true, &"doak")
	st.fill_timber_box(Vector3i(64, 14, 26), Vector3i(107, 15, 50), false, &"oak")
	# Vertical stone coral-polishing wheel on West end of bench
	for dy in range(-5, 6):
		for dz in range(-5, 6):
			if dy * dy + dz * dz <= 25:
				st.put_g(74, 20 + dy, 38 + dz, &"coastal_stone", 1 if dy > 0 else 0)
	st.fill_box_g(Vector3i(72, 16, 37), Vector3i(76, 20, 39), &"iron_band", 0)
	# OPEN GILDED ROYAL CORAL BROOCH CHEST displaying 22K Gold-Mounted Scarlet Coral Brooches!
	st.fill_box_g(Vector3i(84, 16, 30), Vector3i(102, 21, 44), &"doak", 0)
	st.fill_box_g(Vector3i(84, 16, 30), Vector3i(102, 17, 44), &"gold_bright", 0)
	st.fill_box_g(Vector3i(84, 21, 30), Vector3i(102, 30, 31), &"doak", 0)  # Open hinged chest lid!
	st.fill_box_g(Vector3i(85, 22, 32), Vector3i(101, 29, 32), &"velvet_cloth", 0)
	st.fill_box_g(Vector3i(85, 21, 32), Vector3i(101, 21, 43), &"velvet_cloth", 0)
	# Three gleaming Gold-Mounted Scarlet Red-Coral Brooches nestled on the velvet chest tray!
	for br_x: int in [89, 94, 98]:
		st.fill_box_g(Vector3i(br_x - 1, 22, 36), Vector3i(br_x + 1, 22, 39), &"gold_bright", 1)
		st.put_g(br_x, 23, 37, &"coral_glow", 0)
		st.put_g(br_x, 23, 38, &"coral_scarlet", 1)
		st.put_g(br_x, 24, 37, &"coral_glow", 1)
	st.add_light(Vector3(st.wp(94, 26, 38)), &"CORAL_GLOW", 1.9, 11.0)

	# 3. COVE WATER: WOODEN LATEEN CORAL-DREDGER BOAT & ST. ANDREW'S CROSS `INGEGNO` TRAWL (`x = 16..88, z = 72..102`)!
	# Grounded boat hull resting seamlessly in the turquoise cove water (y = 0..9, 6-connected to cove pad!)
	for bx in range(18, 80):
		var t := absf(float(bx - 49) / 31.0)
		var half_w := maxi(2, roundi(10.0 * (1.0 - t * t * 0.85)))
		for ly in range(0, 9):
			var w_row := maxi(1, half_w - maxi(0, (4 - ly)))
			for dz in range(-w_row, w_row + 1):
				var on_hull := (ly <= 1) or (absi(dz) >= w_row - 1) or (bx <= 21) or (bx >= 77)
				if on_hull:
					var grp := &"terracotta" if (ly == 7 and absi(dz) == w_row) else (&"oak" if ly >= 4 else &"doak")
					st.put_g(bx, ly, 86 + dz, grp, (bx + ly) & 1)
	# Wooden thwarts & coral-sorting deck inside boat
	st.fill_timber_box(Vector3i(28, 4, 80), Vector3i(68, 4, 92), false, &"plank")
	# Tall Lateen Mast + Slanted Lateen Yard draped with furled matte cream canvas sail (§3.4!)
	st.fill_timber_box(Vector3i(46, 4, 85), Vector3i(48, 38, 87), true, &"doak")
	st.line6_g(Vector3i(24, 18, 86), Vector3i(68, 46, 86), &"oak", 0)
	for sy in range(0, 14):
		var sx := 28 + sy * 3
		var sy_v := 20 + (sy * 24) / 13
		st.fill_box_g(Vector3i(sx, sy_v - 3, 85), Vector3i(sx + 2, sy_v, 87), &"canvas", (sy & 1))
	# Mooring rope connecting bow to harbour bollard (6-connected!)
	st.line6_g(Vector3i(20, 8, 82), Vector3i(19, 7, 63), &"rope", 0)

	# HERO DETAIL: WEIGHTED WOODEN ST. ANDREW'S CROSS-BEAM `INGEGNO` TRAWL DRAPED IN SCARLET CORAL!
	# Timber stern davit hoisting the X-shaped wooden `ingegno` right above the turquoise stern (`cx = 76, cy = 17, cz = 86`)!
	st.fill_timber_box(Vector3i(73, 4, 84), Vector3i(75, 26, 86), true, &"doak")
	st.fill_timber_box(Vector3i(73, 25, 84), Vector3i(84, 26, 86), false, &"oak")
	st.line6_g(Vector3i(82, 25, 85), Vector3i(82, 16, 85), &"rope", 0)
	# Heavy iron sinker weight & St. Andrew's wooden X-cross beams!
	st.fill_box_g(Vector3i(80, 14, 83), Vector3i(84, 17, 87), &"iron_band", 0)
	st.line6_g(Vector3i(72, 15, 76), Vector3i(92, 15, 96), &"oak", 0)
	st.line6_g(Vector3i(72, 15, 96), Vector3i(92, 15, 76), &"oak", 0)
	# Tangling rope nets & LUSH BRANCHING SCARLET RED-CORAL entangled across all 4 ingegno arms!
	for arm_pt: Vector3i in [Vector3i(74, 15, 78), Vector3i(90, 15, 94), Vector3i(74, 15, 94), Vector3i(90, 15, 78)]:
		st.fill_box_g(arm_pt + Vector3i(-2, -3, -2), arm_pt + Vector3i(2, 0, 2), &"rope", 0)
		_build_scarlet_coral_branch(st, arm_pt + Vector3i(0, 1, 0), 7, 3, true)
	# Also pile bright scarlet coral freshly hauled onto the boat deck!
	_build_scarlet_coral_branch(st, Vector3i(60, 5, 86), 8, 4, true)
	st.add_light(Vector3(st.wp(82, 18, 86)), &"CORAL_GLOW", 2.2, 14.0)

	# 4. MEDITERRANEAN CORAL GUILD BANNER (`x = 118, z = 24`, 100% RoT §3.4 Matte!)
	_build_heraldic_banner_post(st, 118, 5, 24, 34, 14, 18, st.plan.get("heraldry_arms", {}))

	st.door_world_pos = st.wp(64, 5, 62)
	st.walk_start_world = st.wp(64, 5, 16)
	st.walk_target_world = st.wp(88, 5, 52)
	st.walk_waypoints_world = [st.wp(64, 5, 16), st.wp(64, 5, 54), st.wp(88, 5, 52)]
	st.anchors["coral_boat"] = st.wp(49, 8, 86)
	st.anchors["ingegno_trawl"] = st.wp(82, 16, 86)
	st.anchors["brooch_chest"] = st.wp(94, 22, 38)
	st.anchors["submerged_reef"] = st.wp(108, 4, 86)
	st.interactables.append({"id": &"harvest_coral_reef", "world_pos": st.wp(82, 16, 86), "stand_pos": st.wp(82, 5, 58)})
	st.interactables.append({"id": &"mount_coral_brooch", "world_pos": st.wp(94, 22, 38), "stand_pos": st.wp(94, 5, 54)})


# ==============================================================================
# Diorama 4: `strand_warden_brine_assay_watchhouse`
# ==============================================================================

static func _build_strand_warden_brine_assay_watchhouse(st: _AmberBuildState) -> void:
	st.fill_ground_pad(&"baltic_sand")

	# Coastal stone watchhouse courtyard apron framed by windswept Baltic sand (y = -1)
	for lz in range(0, 112):
		for lx in range(0, 132):
			var h := VoxelVolume.hash3(lx / 2, 4, lz / 2)
			if lx >= 12 and lx <= 120 and lz >= 12 and lz <= 92:
				st.put_g(lx, -1, lz, &"cobble" if h > 0.35 else &"coastal_stone", int(h * 2.0) % 2)
			else:
				st.put_g(lx, -1, lz, &"baltic_sand", int(h * 3.0) % 3)

	# 1. STURDY COASTAL ASHLAR-STONE STRAND-WARDEN WATCHHOUSE (`x = 16..114, z = 14..78`, open South cutaway!)
	var wx0 := 16
	var wx1 := 114
	var wz0 := 14
	var wz1 := 78
	var wall_h := 34

	st.fill_box_g(Vector3i(wx0, 0, wz0), Vector3i(wx1, 1, wz1), &"coastal_stone", -1)
	st.fill_box_g(Vector3i(wx0, 1, wz0), Vector3i(wx1, wall_h, wz0 + 4), &"ashlar", -1)
	st.fill_box_g(Vector3i(wx0, 1, wz0), Vector3i(wx0 + 4, wall_h, wz1), &"ashlar", -1)
	st.fill_box_g(Vector3i(wx1 - 4, 1, wz0), Vector3i(wx1, wall_h, wz1), &"ashlar", -1)
	st.fill_box_g(Vector3i(wx0, 1, wz1 - 3), Vector3i(wx0 + 9, wall_h, wz1), &"ashlar", -1)
	st.fill_box_g(Vector3i(wx1 - 9, 1, wz1 - 3), Vector3i(wx1, wall_h, wz1), &"ashlar", -1)
	# Heavy oak roof tie-beam & crenellated stone coastal watch-parapet along North & side walls!
	st.fill_timber_box(Vector3i(wx0 + 3, wall_h - 2, wz1 - 3), Vector3i(wx1 - 3, wall_h, wz1), false, &"doak")
	for cx in range(wx0, wx1 - 3, 10):
		st.fill_box_g(Vector3i(cx, wall_h + 1, wz0), Vector3i(cx + 5, wall_h + 5, wz0 + 4), &"coastal_stone", 0)
	# Dark slate pitched watch-roof behind the battlements
	for dy in range(0, 12):
		st.fill_box_g(Vector3i(wx0 + 2, wall_h + dy, wz0 + 4 + dy), Vector3i(wx1 - 2, wall_h + dy, wz0 + 14 + dy), &"slate", (dy & 1))

	# 2. HERO CENTERPIECE (`x = 42..86, z = 34..62`): SATURATED SALT-BRINE BUOYANCY ASSAY TANK!
	# Heavy oak frame & pedestal supporting the brine tank (`y = 2..28`)
	st.fill_timber_box(Vector3i(42, 2, 36), Vector3i(86, 7, 60), false, &"doak")
	# Vertical oak corner posts & top rim frame of the clear buoyancy tank!
	for tx: int in [42, 84]:
		for tz: int in [36, 58]:
			st.fill_timber_box(Vector3i(tx, 7, tz), Vector3i(tx + 2, 27, tz + 2), true, &"doak")
	st.fill_timber_box(Vector3i(42, 26, 36), Vector3i(86, 27, 38), false, &"oak")
	st.fill_timber_box(Vector3i(42, 26, 58), Vector3i(86, 27, 60), false, &"oak")
	st.fill_timber_box(Vector3i(42, 26, 36), Vector3i(44, 27, 60), false, &"oak")
	st.fill_timber_box(Vector3i(84, 26, 36), Vector3i(86, 27, 60), false, &"oak")
	# Iron reinforcing straps around the brine tank!
	st.fill_box_g(Vector3i(41, 14, 36), Vector3i(42, 15, 60), &"iron_band", 0)
	st.fill_box_g(Vector3i(86, 14, 36), Vector3i(87, 15, 60), &"iron_band", 0)

	# Shimmering Saturated Salt-Brine Body (`1160 kg/m³`) inside the tank (`x = 45..83, y = 8..24, z = 39..57`)!
	# Leave a recessed clear viewing window on front (+Z) so floating amber & sunken glass POP visually!
	st.fill_box_g(Vector3i(45, 8, 39), Vector3i(83, 24, 56), &"brine_clear", 1)
	# Crisp white salt-crust rim at the waterline!
	st.fill_box_g(Vector3i(45, 25, 39), Vector3i(83, 25, 40), &"sea_foam", 0)
	st.fill_box_g(Vector3i(45, 25, 55), Vector3i(83, 25, 56), &"sea_foam", 0)

	# FLOATING GENUINE BALTIC AMBER (`sp_grav = 1080 < 1160`): 3 bright GLOWING GOLDEN nodules bobbing at TOP (`y = 22..25`)!
	for fx: int in [53, 64, 75]:
		st.fill_box_g(Vector3i(fx - 2, 22, 53), Vector3i(fx + 2, 25, 57), &"amber_glow", 1)
		st.put_g(fx, 26, 55, &"amber_glow", 2)
	st.add_light(Vector3(st.wp(64, 25, 59)), &"AMBER_GLOW", 2.5, 13.0)

	# SUNKEN COUNTERFEIT LEAD GLASS (`sp_grav = 2650 > 1160`): 3 heavy DARK glass fakes sunk flat on BOTTOM (`y = 8..11`)!
	for sx: int in [52, 64, 76]:
		st.fill_box_g(Vector3i(sx - 2, 8, 53), Vector3i(sx + 2, 11, 57), &"fake_glass", 0)
		st.put_g(sx, 12, 55, &"fake_glass", 1)

	# 3. WEST STATION (`x = 22..38, z = 38..64`): WARM-NEEDLE BRAZIER & BRASS ELECTROSTATIC CHAFF-DISH!
	st.fill_timber_box(Vector3i(23, 2, 42), Vector3i(37, 12, 62), false, &"oak")
	# Warm-Needle Charcoal Brazier (`z = 44..51`)
	st.fill_box_g(Vector3i(25, 13, 44), Vector3i(34, 16, 51), &"iron_band", 0)
	if bool(st.plan.get("hearth_lit", true)):
		st.fill_box_g(Vector3i(27, 16, 46), Vector3i(32, 18, 49), &"hearth_fire", 1)
		st.add_light(Vector3(st.wp(30, 19, 48)), &"HEARTH_FIRE", 1.8, 10.0)
	st.line6_g(Vector3i(30, 17, 48), Vector3i(36, 22, 53), &"gold_bright", 1)  # Warm brass test needle!
	# Brass Electrostatic Straw-Chaff Dish (`z = 54..61`) with golden amber rubbing rod!
	st.fill_box_g(Vector3i(25, 13, 54), Vector3i(35, 14, 61), &"gold_bright", 0)
	st.fill_box_g(Vector3i(26, 15, 55), Vector3i(34, 15, 60), &"straw_chaff", 0)
	st.fill_box_g(Vector3i(29, 16, 57), Vector3i(31, 18, 59), &"amber_glow", 1)

	# 4. EAST STATION (`x = 90..108, z = 34..66`): CONFISCATION CHEST & STRAND-RIGHT DECREE PLAQUE!
	# Iron-Banded Crown Confiscation Chest brimming with seized Baltic amber sacks!
	st.fill_timber_box(Vector3i(91, 2, 46), Vector3i(107, 12, 62), false, &"doak")
	st.fill_box_g(Vector3i(91, 5, 46), Vector3i(107, 6, 62), &"iron_band", 0)
	st.fill_box_g(Vector3i(98, 9, 62), Vector3i(100, 11, 63), &"gold_bright", 1)
	_build_amber_nodule(st, 96, 13, 54, 2, true)
	_build_amber_nodule(st, 102, 13, 54, 2, true)
	# Carved Stone & Matte Vellum *Bernsteinregal* Strand-Right Decree Plaque mounted flush on North-East Wall!
	st.fill_box_g(Vector3i(90, 16, 18), Vector3i(106, 30, 20), &"doak", 0)
	st.fill_box_g(Vector3i(92, 18, 21), Vector3i(104, 28, 21), &"vellum", 0)
	st.fill_box_g(Vector3i(97, 19, 22), Vector3i(99, 21, 22), &"wax_red", 1)  # Royal Seal!

	# 5. CROWN STRAND-WARDEN BANNER flanking the Watchhouse (`x = 122, z = 34`, 100% RoT §3.4 Matte!)
	_build_heraldic_banner_post(st, 122, 0, 34, 38, 14, 18, st.plan.get("heraldry_arms", {}))

	st.door_world_pos = st.wp(64, 1, 80)
	st.walk_start_world = st.wp(64, 0, 96)
	st.walk_target_world = st.wp(64, 2, 66)
	st.walk_waypoints_world = [st.wp(64, 0, 96), st.wp(64, 1, 80), st.wp(64, 2, 66)]
	st.anchors["brine_buoyancy_tank"] = st.wp(64, 18, 52)
	st.anchors["floating_amber"] = st.wp(64, 24, 55)
	st.anchors["sunken_fake_glass"] = st.wp(64, 10, 55)
	st.anchors["confiscation_chest"] = st.wp(99, 10, 54)
	st.anchors["strand_decree"] = st.wp(98, 23, 23)
	st.interactables.append({"id": &"brine_buoyancy_assay", "world_pos": st.wp(64, 18, 55), "stand_pos": st.wp(64, 2, 68)})
	st.interactables.append({"id": &"warden_confiscation_chest", "world_pos": st.wp(99, 10, 54), "stand_pos": st.wp(99, 2, 68)})


# ==============================================================================
# 4-Way Cardinal Facing Transforms & Deterministic SHA-256 World Hashing
# ==============================================================================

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


# ==============================================================================
# Internal Build State
# ==============================================================================

class _AmberBuildState:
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

	func clear_box(a: Vector3i, b: Vector3i) -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					put_w(wp(x, y, z), 0)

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

	func fill_ground_pad(surface_group := &"baltic_sand") -> void:
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"baltic_sand"
		var sub_g: StringName = &"dirt" if pal.groups.has(&"dirt") else &"dstone"
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if ly == -1:
						var p := wp(lx, ly, lz)
						put_w(p, pal.ppick(top_g, p.x, p.y, p.z, 6.0))
					else:
						put_g(lx, ly, lz, sub_g, 0)

	func add_light(world_pos: Vector3, kind := &"AMBER_GLOW", energy := 1.6, rng := 8.0) -> void:
		lights.append({"pos": world_pos, "kind": kind, "energy": energy, "range": rng})

	func finalize() -> Dictionary:
		var res := {
			"ok": true,
			"assembly_id": plan["assembly_id"],
			"biome": plan["biome"],
			"seed": int(plan["seed"]),
			"heraldry_blazon": String((plan.get("heraldry_arms", {}) as Dictionary).get("blazon", "")),
			"heraldry_rot_valid": bool((plan.get("heraldry_arms", {}) as Dictionary).get("rule_of_tincture_ok", false)),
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
		res["hash"] = AmberVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
