class_name UniversityVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Medieval Universities, Scholastic Disputation Halls,
## Concentric Anatomical Theatres, Collegium Quadrangles & Town-and-Gown Lanes
## (`game/world/universities/`).
##
## Exact 4 richly sculpted medieval collegiate voxel dioramas (1/16 m Barony scale, 4-way facing):
##   1. `scholastic_disputation_hall`       — Vaulted oak-and-limestone lecture hall with tiered
##                                            wooden student benches & slanted writing desks,
##                                            elevated Magister's carved reading cathedra pulpit,
##                                            opposing thesis podium, chained folio desk & live
##                                            100% RoT `HeraldryGenerator` college crest banners!
##   2. `medieval_anatomical_theatre`       — Concentric stepped octagonal timber viewing galleries
##                                            circling a central sunlit oak demonstration table,
##                                            jewel-toned glass specimen shelves, gilded brass
##                                            astrolabe/surgical instrument stand & anatomical
##                                            vellum scroll charts!
##   3. `collegium_quad_and_belfry`         — Sunlit limestone collegiate cloister quadrangle with
##                                            carved octagonal stone fountain, manicured emerald
##                                            quad lawn, vaulted Gothic cloister arcade, timber
##                                            bell-turret clock-gable with cast bronze bell &
##                                            heraldic gate arch!
##   4. `student_tavern_and_proctors_watch` — Cobbled nocturnal university lane outside a jettied
##                                            half-timbered student tavern with overturned bench,
##                                            spilled tankards, glowing wrought-iron lantern,
##                                            Proctor's silver-headed watch-staff & night-curfew
##                                            proclamation notice board!
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/light/facing transforms & 4/4 hashes
##   - Compact 8-bit `VoxelPalette` strictly < 255 entries
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, `roughness >= 0.85`,
##     `metallic == 0.0`, STYLE_RULES §3.4)
##   - Live `HeraldryGenerator` integration for 100% Rule-of-Tincture college & faculty crests
##   - 100% deterministic (ZERO raw RNG, ZERO player singletons, ZERO var_to_bytes, ZERO to_dict/from_dict).

const ALL_DIORAMAS: Array[StringName] = [
	&"scholastic_disputation_hall",
	&"medieval_anatomical_theatre",
	&"collegium_quad_and_belfry",
	&"student_tavern_and_proctors_watch",
]

const LOT_SIZES := {
	&"scholastic_disputation_hall":       Vector3i(128, 94, 118),
	&"medieval_anatomical_theatre":       Vector3i(128, 92, 122),
	&"collegium_quad_and_belfry":         Vector3i(132, 98, 124),
	&"student_tavern_and_proctors_watch": Vector3i(124, 86, 114),
}

const GROUND_PAD_DEPTH := 10
const LIGHT_DIR := Vector3(-0.32, 0.76, 0.56)
const CLOTH_SHADER_ROUGHNESS := 0.92   # voxel.gdshader Surface.CLOTH baseline roughness (>= 0.85)
const CLOTH_SHADER_METALLIC := 0.0     # voxel.gdshader non-metallic matte cloth (STYLE_RULES §3.4)

## Every cloth, velvet, academic robe cloth, table linen, runner, rope & heraldic fabric group
## strictly audited against STYLE_RULES §3.4 (`sway == 0.0`, `glow == false`, `Surface.CLOTH`).
const CLOTH_GROUPS: Array[StringName] = [
	&"academic_crimson",
	&"academic_azure",
	&"academic_gold",
	&"linen_table",
	&"scholar_rug",
	&"rope",
	&"her_fringe",
	&"her_or",
	&"her_argent",
	&"her_gules",
	&"her_azure",
	&"her_vert",
	&"her_sable",
	&"her_purpure",
]

## Curated collegiate & scholastic medieval palette (~168 entries including 7 HeraldryGenerator tinctures, < 255).
const _UNIVERSITY_PALETTE_GROUPS := [
	# Collegiate limestone, Oxford ashlar, abbey slate, cobbles, emerald quad turf & garden boxwood (42)
	[&"quad_grass",      ["#4c8234", "#3d6e29", "#5c9440", "#325c22"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"hedge",           ["#2d5822", "#22461a", "#3a6c2c"],            0.0, false, VoxelPalette.Surface.LEAF],
	[&"flower_bed",      ["#cc3a3e", "#e6b832", "#4a6cd4", "#f2ece0"], 0.0, false, VoxelPalette.Surface.LEAF],
	[&"limestone",       ["#ddd2bc", "#ccc0a8", "#b9ac92", "#ebe2cf"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"ashlar",          ["#aea596", "#9a9182", "#867d70", "#c0b7a8"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"alabaster",       ["#f5f0e4", "#e7e0d0", "#d5ccb8", "#fcf9f2"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"dstone",          ["#5d5852", "#4c4842", "#6e6860"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"slate",           ["#46525e", "#38424d", "#586674", "#2c343e"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"cobble",          ["#6a6760", "#58554f", "#7c7870", "#494742"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"mortar",          ["#8e8578", "#7a7266"],                       0.0, false, VoxelPalette.Surface.STONE],
	[&"plaster",         ["#e2cca0", "#d2ba8c", "#eddcb6"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"roof_tile",       ["#a65238", "#8e442c", "#b86244", "#783824"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"drock",           ["#2c2926", "#22201d", "#36332f"],            0.0, false, VoxelPalette.Surface.STONE],

	# Carved oak cathedra, stepped theatre timber, parchment scrolls, ink, wax seals & bone specimens (32)
	[&"oak",             ["#785230", "#644326", "#50351d", "#8c623d"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"doak",            ["#462e1a", "#352212", "#26180c"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"plank",           ["#a27648", "#8d643c", "#765230", "#b68858"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"warm_timber",     ["#be8c54", "#a67844", "#8e6436", "#cfa068"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"leather_red",     ["#862624", "#6b1c1a", "#a03430"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"leather_blue",    ["#244678", "#1a345c", "#345c96"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"leather_green",   ["#285e3c", "#1d482d", "#36764e"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"parchment",       ["#f6edd4", "#e2d4b2", "#cbb992"],            0.0, false, VoxelPalette.Surface.MATTE],
	[&"ink_sepia",       ["#2e221a", "#4a382c"],                       0.0, false, VoxelPalette.Surface.MATTE],
	[&"wax_seal",        ["#b62426", "#8c181a"],                       0.0, false, VoxelPalette.Surface.SKIN],
	[&"wax_candle",      ["#f8f0dc", "#e4d8bc"],                       0.0, false, VoxelPalette.Surface.SKIN],
	[&"bone",            ["#ece4d0", "#d4cab2", "#bcb096"],            0.0, false, VoxelPalette.Surface.STONE],

	# Metals, Astrolabe Brass, Proctor's Silver Mace, Cast Bell Bronze, Water & Apothecary Glass (28)
	[&"silver",          ["#dce6f2", "#bccad8", "#94a4b6", "#f2f7fc"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"iron",            ["#484d56", "#363a42", "#262930", "#5e6470"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",           ["#e6b848", "#c8982e", "#9e741c", "#f6d06a"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"bronze",          ["#9e7a3e", "#7e602e", "#5e4620", "#b89252"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"gold",            ["#fde478", "#e8be3a", "#be921a", "#fff3aa"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"clock_blue",      ["#162c5a", "#203e7c", "#0e1e40"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"water",           ["#3894c4", "#2876a2", "#68bce2", "#a8dff4"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"glass_clear",     ["#c6e2ee", "#9ec4d6", "#e4f4fa"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"jar_emerald",     ["#229e58", "#187a42", "#44c278"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"jar_amber",       ["#d88e24", "#b27018", "#f0ae44"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"jar_ruby",        ["#b82434", "#8e1826", "#da4454"],            0.0, false, VoxelPalette.Surface.GLASS],

	# Matte Non-Swaying Academic Cloth, Pulpit Velvet, Table Linen & Fringe (STRICT STYLE_RULES §3.4!) (20)
	[&"academic_crimson", ["#9e2026", "#bc3036", "#741418"],           0.0, false, VoxelPalette.Surface.CLOTH],
	[&"academic_azure",   ["#1e4280", "#2f589e", "#132c58"],           0.0, false, VoxelPalette.Surface.CLOTH],
	[&"academic_gold",    ["#d8ae3a", "#ecc85c", "#a67e1c"],           0.0, false, VoxelPalette.Surface.CLOTH],
	[&"linen_table",      ["#f6f1e4", "#e5decb", "#cec6b2"],           0.0, false, VoxelPalette.Surface.CLOTH],
	[&"scholar_rug",      ["#842628", "#681c1e", "#b88a32"],           0.0, false, VoxelPalette.Surface.CLOTH],
	[&"rope",             ["#b09666", "#90784e"],                      0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_fringe",       ["#d4a62e", "#eed468", "#9c7618"],           0.0, false, VoxelPalette.Surface.CLOTH],

	# Small Emissive Cores ONLY: Warm Clerestory & Tavern Panes, Beeswax Candle Flames & Lanterns (8)
	[&"window_warm",     ["#ffe292", "#f2be5e"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"window_sky",      ["#d4ecfc", "#a8d4f4"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"candle_flame",    ["#ffef98", "#ffa428"],                       0.0, true,  VoxelPalette.Surface.MATTE],
	[&"lantern_glow",    ["#ffe47e", "#ffb838"],                       0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_diorama_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_DIORAMAS:
		return sn
	match s:
		"disputation_hall", "lecture_hall", "cathedra", "scholastic_hall":
			return &"scholastic_disputation_hall"
		"anatomical_theatre", "anatomy_theatre", "dissection_theatre", "medical_theatre":
			return &"medieval_anatomical_theatre"
		"collegium_quad", "quad", "cloister", "belfry", "quadrangle":
			return &"collegium_quad_and_belfry"
		"student_tavern", "tavern", "proctors_watch", "proctor_watch", "riot_lane":
			return &"student_tavern_and_proctors_watch"
	return &"scholastic_disputation_hall"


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


## Builds a compact deterministic 8-bit `VoxelPalette` strictly < 255 entries,
## registering all 7 canonical `HeraldryGenerator` matte non-swaying cloth tinctures.
static func make_university_palette() -> VoxelPalette:
	var pal := VoxelPalette.new(&"empty")
	pal._kit = &"medieval_universities"
	for row: Array in _UNIVERSITY_PALETTE_GROUPS:
		pal.register_group(row[0] as StringName, row[1] as Array, float(row[2]), bool(row[3]), int(row[4]))
	for t: String in HeraldryGenerator.ALL_TINCTURES:
		var spec: Dictionary = HeraldryGenerator.TINCTURE_SPEC[t]
		var gname: StringName = spec["palette_group"]
		pal.register_group(
			gname,
			[String(spec["hex"]), String(spec["light"]), String(spec["dark"])],
			0.0,
			false,
			VoxelPalette.Surface.CLOTH
		)
	return pal


## Audits palette count < 255 and STYLE_RULES §3.4 matte non-swaying cloth compliance.
static func audit_palette(pal: VoxelPalette) -> Dictionary:
	var entries: Array = pal.get("_entries")
	var pal_count := maxi(0, entries.size() - 1)
	var sway_bad := 0
	var glow_bad := 0
	var surf_bad := 0
	var cloth_ids := 0
	for gn: StringName in CLOTH_GROUPS:
		if not pal.groups.has(gn):
			continue
		for id_v in (pal.groups[gn] as Array):
			var eid := int(id_v)
			if eid <= 0 or eid >= entries.size():
				continue
			cloth_ids += 1
			var row: Array = entries[eid]
			if absf(float(row[1])) > 1e-6:
				sway_bad += 1
			if bool(row[2]):
				glow_bad += 1
			if int(row[3]) != VoxelPalette.Surface.CLOTH:
				surf_bad += 1
	return {
		"ok": pal_count < 255 and sway_bad == 0 and glow_bad == 0 and surf_bad == 0 \
			and CLOTH_SHADER_ROUGHNESS >= 0.85 and CLOTH_SHADER_METALLIC == 0.0,
		"palette_size": pal_count,
		"cloth_ids": cloth_ids,
		"sway_violations": sway_bad,
		"glow_violations": glow_bad,
		"surface_violations": surf_bad,
		"cloth_roughness": CLOTH_SHADER_ROUGHNESS,
		"cloth_metallic": CLOTH_SHADER_METALLIC,
	}


static func _resolve_college_arms(spec: Dictionary, p_seed: int, key_name: String = "arms", fallback_idx: int = 0) -> Dictionary:
	var raw_arms: Variant = spec.get(key_name, null)
	if raw_arms is Dictionary and not (raw_arms as Dictionary).is_empty():
		var val := HeraldryGenerator.validate_arms(raw_arms as Dictionary)
		if bool(val["rule_of_tincture_ok"]):
			return (raw_arms as Dictionary).duplicate(true)
	var defaults := [
		{"name": "Studium Generale of Valenmere", "culture": "imperial", "division": "chevron", "f1": "azure", "f2": "or", "charge": "star", "ct": "gules"},
		{"name": "Faculty of Galenic Medicine", "culture": "hearthfolk", "division": "cross", "f1": "gules", "f2": "argent", "charge": "oak", "ct": "vert"},
		{"name": "College of Canon & Civil Law", "culture": "imperial", "division": "quarterly", "f1": "purpure", "f2": "or", "charge": "crown", "ct": "gules"},
	]
	var df: Dictionary = defaults[posmod(fallback_idx, defaults.size())]
	var eid := _safe_int(spec.get("university_id", p_seed * 31 + 701 + fallback_idx * 47), p_seed * 31 + 701 + fallback_idx * 47)
	return HeraldryGenerator.generate_arms(p_seed, eid, String(spec.get("culture_id", df["culture"])), {
		"entity_kind": "university_college",
		"entity_name": String(spec.get("college_name", df["name"])),
		"banner_shape": String(spec.get("banner_shape", "swallowtail")),
		"division": String(spec.get("division", df["division"])),
		"field_primary": String(spec.get("field_primary", df["f1"])),
		"field_secondary": String(spec.get("field_secondary", df["f2"])),
		"charge": String(spec.get("charge", df["charge"])),
		"charge_tincture": String(spec.get("charge_tincture", df["ct"])),
	})


static func _tincture_group(tincture: String) -> StringName:
	var key := tincture.strip_edges().to_lower()
	if HeraldryGenerator.TINCTURE_SPEC.has(key):
		return (HeraldryGenerator.TINCTURE_SPEC[key] as Dictionary)["palette_group"] as StringName
	return &"her_azure"


## Pure deterministic planner for all 4 medieval collegiate voxel dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var did := canonical_diorama_id(spec.get("diorama_id", spec.get("assembly_id", spec.get("kind", spec.get("id", &"scholastic_disputation_hall")))))
	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 7301))), 7301)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(did, Vector3i(128, 94, 118))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var arms := _resolve_college_arms(spec, p_seed, "arms", 0)
	var arms_left := _resolve_college_arms(spec, p_seed + 19, "arms_left", 1)
	var arms_right := _resolve_college_arms(spec, p_seed + 37, "arms_right", 2)

	return {
		"version": 1,
		"diorama_id": did,
		"assembly_id": did,
		"seed": p_seed,
		"facing": facing,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"arms": arms,
		"arms_left": arms_left,
		"arms_right": arms_right,
		"college_name": String(arms.get("entity_name", "Studium Generale of Valenmere")),
	}


## Builds the planned collegiate diorama into `world` anchored at `origin` (origin.y = ground level).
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
	var pal := make_university_palette()
	pal.apply_to(world)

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

	if facing == Vector3i(0, 0, 1):
		var st := _UnivBuildState.new(world, pal, norm, origin, canon_lot)
		_dispatch_diorama(did, st)
		return st.finalize()

	var pad := 10
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 8, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _UnivBuildState.new(stage_vol, pal, norm, s_origin, canon_lot)
	_dispatch_diorama(did, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_diorama(did: StringName, st: _UnivBuildState) -> void:
	match did:
		&"scholastic_disputation_hall":
			_build_scholastic_disputation_hall(st)
		&"medieval_anatomical_theatre":
			_build_medieval_anatomical_theatre(st)
		&"collegium_quad_and_belfry":
			_build_collegium_quad_and_belfry(st)
		&"student_tavern_and_proctors_watch":
			_build_student_tavern_and_proctors_watch(st)


# ===================================================================== Shared Architectural & Heraldic Stamps

static func _heraldic_division_slot(div: String, nx: int, ny: int) -> int:
	match div:
		"per_pale":
			return 0 if nx < 0 else 1
		"per_fess":
			return 0 if ny < 500 else 1
		"quarterly":
			var left := nx < 0
			var top := ny < 500
			return 0 if (left == top) else 1
		"chevron":
			var vy := 450 + (absi(nx) * 350) / 1000
			return 1 if absi(ny - vy) <= 145 else 0
		"bend":
			return 1 if absi(ny - (500 + (nx * 450) / 1000)) <= 135 else 0
		"saltire":
			var d1 := absi(ny - (500 + (nx * 450) / 1000))
			var d2 := absi(ny - (500 - (nx * 450) / 1000))
			return 1 if (d1 <= 125 or d2 <= 125) else 0
		"cross":
			return 1 if (absi(nx) <= 215 or absi(ny - 470) <= 135) else 0
	return 0


static func _stamp_heraldic_wall_banner(
	st: _UnivBuildState,
	cx: int,
	top_y: int,
	z_wall: int,
	arms: Dictionary,
	half_w: int = 7,
	cloth_h: int = 26
) -> void:
	# Wrought-iron crossbar & projecting brackets anchored solidly into z_wall (0 floaters!)
	for lx in range(cx - half_w - 2, cx + half_w + 3):
		st.put_g(lx, top_y + 1, z_wall + 1, &"iron", 0)
		st.put_g(lx, top_y + 1, z_wall + 2, &"iron", 1)
		st.put_g(lx, top_y + 2, z_wall + 2, &"iron", 0)
	for bx: int in [cx - half_w, cx + half_w]:
		st.fill_box_g(Vector3i(bx, top_y, z_wall), Vector3i(bx, top_y + 2, z_wall + 2), &"iron", 2)
		st.put_g(bx, top_y - 1, z_wall + 1, &"iron", 2)
	for fx: int in [cx - half_w - 3, cx + half_w + 3]:
		st.fill_box_g(Vector3i(fx, top_y + 1, z_wall + 2), Vector3i(fx, top_y + 2, z_wall + 2), &"gold", 0)
	for rx: int in [cx - half_w + 1, cx - half_w / 2, cx, cx + half_w / 2, cx + half_w - 1]:
		st.put_g(rx, top_y, z_wall + 2, &"brass", 0)

	var div := String(arms.get("division", "chevron")).to_lower()
	var g1 := _tincture_group(String(arms.get("field_primary", "azure")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "or")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "gules")))
	var charge := String(arms.get("charge", "star")).to_lower()
	var bw := half_w * 2 + 1
	var field_h := cloth_h - 6
	var ch_w := mini(bw - 4, 13)
	var ch_h := mini(field_h - 3, 13)
	var ch_u0 := (bw - ch_w) / 2
	var ch_v0 := (field_h - ch_h) / 2

	for v in range(cloth_h):
		var ly := top_y - 1 - v
		for u in range(bw):
			var lx := cx - half_w + u
			var nd := absi(u - half_w)
			if v >= field_h and nd < (v - field_h + 1):
				continue
			var is_trim := (v == 0 or u == 0 or u == bw - 1 or v == cloth_h - 1 or (v >= field_h and nd == v - field_h + 1))
			var grp: StringName = &"her_fringe"
			var sh := 0
			var proud := false
			if not is_trim:
				var nx := ((u - half_w) * 1000) / maxi(1, half_w)
				var ny := (clampi(v, 0, maxi(1, field_h)) * 1000) / maxi(1, field_h)
				var dslot := _heraldic_division_slot(div, nx, ny)
				grp = g1 if dslot == 0 else g2
				sh = 1 if (u == 3 or u == bw - 4) else 0
				var cu := u - ch_u0
				var cv := v - ch_v0
				if cu >= 0 and cu < ch_w and cv >= 0 and cv < ch_h:
					var gx := (cu * HeraldryGenerator.CHARGE_RES) / maxi(1, ch_w)
					var gy := (cv * HeraldryGenerator.CHARGE_RES) / maxi(1, ch_h)
					var bmp: Array = HeraldryGenerator.CHARGE_BITMAPS.get(charge, [])
					if gy >= 0 and gy < bmp.size():
						var row_s := String(bmp[gy])
						if gx >= 0 and gx < row_s.length():
							var ch_c := row_s.substr(gx, 1)
							if ch_c != ".":
								grp = gc
								sh = 1 if ch_c == "+" else (2 if ch_c == "-" else 0)
								proud = true
			st.put_g(lx, ly, z_wall + 2, grp, sh)
			if proud:
				st.put_g(lx, ly, z_wall + 3, grp, sh)


static func _stamp_heraldic_shield_z(
	st: _UnivBuildState,
	cx: int,
	cy: int,
	z_mount: int,
	arms: Dictionary,
	half_w: int = 5
) -> void:
	var g1 := _tincture_group(String(arms.get("field_primary", "azure")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "or")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "gules")))
	var div := String(arms.get("division", "chevron")).to_lower()
	for dy in range(-half_w - 1, half_w + 2):
		var hw := half_w if dy >= 0 else maxi(0, half_w + dy + 1)
		for dx in range(-hw, hw + 1):
			var is_rim := (dy == half_w + 1 or absi(dx) == hw or dy == -half_w)
			var grp: StringName = &"gold" if is_rim else g1
			if not is_rim:
				var nx := (dx * 1000) / maxi(1, hw)
				var ny := ((half_w + 1 - dy) * 1000) / maxi(1, half_w * 2 + 2)
				if _heraldic_division_slot(div, nx, ny) == 1:
					grp = g2
				if absi(dx) <= 1 and absi(dy - 1) <= 1:
					grp = gc
			st.put_g(cx + dx, cy + dy, z_mount, grp, 0)
			if absi(dx) <= maxi(0, hw - 1) and dy >= -half_w + 1 and dy <= half_w:
				st.put_g(cx + dx, cy + dy, z_mount + 1, grp, 0)


static func _stamp_gothic_pointed_arch_z(
	st: _UnivBuildState,
	x0: int,
	x1: int,
	y_spring: int,
	arch_rise: int,
	z_front: int,
	z_back: int,
	wall_top_y: int,
	stone_g: StringName = &"limestone"
) -> void:
	var mid := float(x0 + x1) * 0.5
	var half_span := maxf(1.0, float(x1 - x0) * 0.5)
	for lx in range(x0, x1 + 1):
		var u := absf(float(lx) - mid) / half_span
		var profile := clampf(1.0 - pow(u, 1.55), 0.0, 1.0)
		var arch_y := y_spring + int(round(profile * float(arch_rise)))
		for ly in range(arch_y, wall_top_y + 1):
			var is_voussoir := (ly <= arch_y + 2)
			for lz in range(mini(z_front, z_back), maxi(z_front, z_back) + 1):
				if is_voussoir:
					st.put_g(lx, ly, lz, stone_g, posmod(lx + ly, 3))
				else:
					st.put_ashlar(lx, ly, lz, stone_g)


static func _stamp_gothic_pointed_arch_x(
	st: _UnivBuildState,
	z0: int,
	z1: int,
	y_spring: int,
	arch_rise: int,
	x_a: int,
	x_b: int,
	wall_top_y: int,
	stone_g: StringName = &"limestone"
) -> void:
	var mid := float(z0 + z1) * 0.5
	var half_span := maxf(1.0, float(z1 - z0) * 0.5)
	for lz in range(z0, z1 + 1):
		var u := absf(float(lz) - mid) / half_span
		var profile := clampf(1.0 - pow(u, 1.55), 0.0, 1.0)
		var arch_y := y_spring + int(round(profile * float(arch_rise)))
		for ly in range(arch_y, wall_top_y + 1):
			var is_voussoir := (ly <= arch_y + 2)
			for lx in range(mini(x_a, x_b), maxi(x_a, x_b) + 1):
				if is_voussoir:
					st.put_g(lx, ly, lz, stone_g, posmod(lz + ly, 3))
				else:
					st.put_ashlar(lx, ly, lz, stone_g)


static func _stamp_tall_candelabra(st: _UnivBuildState, cx: int, y_base: int, cz: int, taper_h: int = 8) -> void:
	st.fill_box_g(Vector3i(cx - 2, y_base, cz - 2), Vector3i(cx + 2, y_base + 1, cz + 2), &"brass", 1)
	st.fill_box_g(Vector3i(cx - 1, y_base + 2, cz - 1), Vector3i(cx + 1, y_base + 3, cz + 1), &"brass", 0)
	st.fill_box_g(Vector3i(cx, y_base + 4, cz), Vector3i(cx, y_base + 13, cz), &"brass", 0)
	st.fill_box_g(Vector3i(cx - 2, y_base + 13, cz), Vector3i(cx + 2, y_base + 13, cz), &"brass", 3)
	st.fill_box_g(Vector3i(cx, y_base + 13, cz - 2), Vector3i(cx, y_base + 13, cz + 2), &"brass", 3)
	for off: Vector2i in [Vector2i(0, 0), Vector2i(-2, 0), Vector2i(2, 0)]:
		var th := taper_h if off == Vector2i.ZERO else (taper_h - 2)
		st.fill_box_g(Vector3i(cx + off.x, y_base + 14, cz + off.y), Vector3i(cx + off.x, y_base + 14 + th, cz + off.y), &"wax_candle", 0)
		st.put_g(cx + off.x, y_base + 15 + th, cz + off.y, &"candle_flame", 0)
		st.put_g(cx + off.x, y_base + 16 + th, cz + off.y, &"candle_flame", 1)


static func _stamp_open_manuscript(st: _UnivBuildState, cx: int, y_base: int, cz: int) -> void:
	# Leather-bound open codex folio with cream vellum pages & rubricated sepia/crimson lines
	st.fill_box_g(Vector3i(cx - 4, y_base, cz - 2), Vector3i(cx + 4, y_base, cz + 2), &"leather_red", 0)
	st.fill_box_g(Vector3i(cx - 4, y_base + 1, cz - 2), Vector3i(cx - 1, y_base + 1, cz + 2), &"parchment", 0)
	st.fill_box_g(Vector3i(cx + 1, y_base + 1, cz - 2), Vector3i(cx + 4, y_base + 1, cz + 2), &"parchment", 0)
	st.fill_box_g(Vector3i(cx, y_base + 1, cz - 2), Vector3i(cx, y_base + 1, cz + 2), &"parchment", 2)
	# Illuminated initial & ink lines
	st.put_g(cx - 3, y_base + 1, cz - 1, &"wax_seal", 0)
	st.put_g(cx - 2, y_base + 1, cz, &"ink_sepia", 0)
	st.put_g(cx - 3, y_base + 1, cz + 1, &"ink_sepia", 0)
	st.put_g(cx + 2, y_base + 1, cz - 1, &"ink_sepia", 0)
	st.put_g(cx + 3, y_base + 1, cz, &"ink_sepia", 0)
	st.put_g(cx + 2, y_base + 1, cz + 1, &"gold", 0)


# ===================================================================== 1. Scholastic Disputation Hall

static func _build_scholastic_disputation_hall(st: _UnivBuildState) -> void:
	var arms: Dictionary = st.plan["arms"]
	var arms_l: Dictionary = st.plan["arms_left"]
	var arms_r: Dictionary = st.plan["arms_right"]
	var lot := st.lot
	var cx := lot.x / 2   # 64

	# Ground pad: grand checkered cream limestone & dark abbey slate floor + woven crimson academic runner
	st.fill_ground_pad(&"limestone", &"drock")
	for lz in range(4, lot.z - 4):
		for lx in range(4, lot.x - 4):
			if absi(lx - cx) <= 6 and lz >= 32 and lz <= 104:
				var is_edge := absi(lx - cx) == 6 or lz == 32 or lz == 104
				st.put_g(lx, -1, lz, &"academic_gold" if is_edge else &"scholar_rug", posmod(lx + lz, 2))
			elif posmod(lx, 8) == 0 or posmod(lz, 8) == 0:
				st.put_g(lx, -1, lz, &"mortar", 0)
			else:
				var chk := posmod((lx / 8) + (lz / 8), 2)
				st.put_g(lx, -1, lz, &"limestone" if chk == 0 else &"slate", posmod(lx + lz, 3))

	# 1. Vaulted Stone-and-Oak Hall Walls (Back North z=8..14, West x=8..14, East x=113..119, Open South Cutaway!)
	var wall_top := 80
	st.fill_masonry_box(Vector3i(8, 0, 8), Vector3i(119, wall_top, 14), &"limestone")
	st.fill_masonry_box(Vector3i(8, 0, 14), Vector3i(14, wall_top - 4, 104), &"limestone")
	st.fill_masonry_box(Vector3i(113, 0, 14), Vector3i(119, wall_top - 4, 104), &"limestone")

	# Carved dark-oak academic wainscotting along lower walls (y = 0..16)
	st.fill_box_g(Vector3i(14, 0, 15), Vector3i(113, 16, 15), &"oak", 1)
	st.fill_box_g(Vector3i(14, 16, 15), Vector3i(113, 17, 16), &"doak", 0)
	st.fill_box_g(Vector3i(15, 0, 15), Vector3i(15, 14, 100), &"oak", 1)
	st.fill_box_g(Vector3i(15, 14, 15), Vector3i(16, 15, 100), &"doak", 0)
	st.fill_box_g(Vector3i(112, 0, 15), Vector3i(112, 14, 100), &"oak", 1)
	st.fill_box_g(Vector3i(111, 14, 15), Vector3i(112, 15, 100), &"doak", 0)

	# Tall glowing leaded Gothic clerestory windows punched into West & East walls!
	for wz: int in [34, 62, 88]:
		st.fill_box_g(Vector3i(10, 32, wz - 5), Vector3i(14, 56, wz + 5), &"window_warm", 0)
		# Stone mullion & transom tracery
		st.fill_box_g(Vector3i(10, 32, wz), Vector3i(14, 56, wz), &"limestone", 1)
		st.fill_box_g(Vector3i(10, 44, wz - 5), Vector3i(14, 44, wz + 5), &"limestone", 1)
		st.fill_box_g(Vector3i(10, 31, wz - 6), Vector3i(15, 31, wz + 6), &"limestone", 3)
		st.fill_box_g(Vector3i(113, 32, wz - 5), Vector3i(117, 56, wz + 5), &"window_warm", 0)
		st.fill_box_g(Vector3i(113, 32, wz), Vector3i(117, 56, wz), &"limestone", 1)
		st.fill_box_g(Vector3i(113, 44, wz - 5), Vector3i(117, 44, wz + 5), &"limestone", 1)
		st.fill_box_g(Vector3i(112, 31, wz - 6), Vector3i(117, 31, wz + 6), &"limestone", 3)

	# Engaged Gothic stone vaulting piers & oak hammerbeam corbels along back & side walls
	for px: int in [16, 44, 84, 112]:
		st.fill_box_g(Vector3i(px - 2, 0, 14), Vector3i(px + 2, wall_top - 4, 18), &"limestone", 3)
		st.fill_box_g(Vector3i(px - 3, 0, 14), Vector3i(px + 3, 5, 19), &"dstone", 0)
		st.fill_box_g(Vector3i(px - 3, 52, 14), Vector3i(px + 3, 54, 19), &"limestone", 3)
	for pz: int in [20, 48, 76, 100]:
		st.fill_box_g(Vector3i(14, 0, pz - 2), Vector3i(18, wall_top - 4, pz + 2), &"limestone", 3)
		st.fill_box_g(Vector3i(109, 0, pz - 2), Vector3i(113, wall_top - 4, pz + 2), &"limestone", 3)
		st.fill_box_g(Vector3i(14, 52, pz - 3), Vector3i(19, 54, pz + 3), &"limestone", 3)
		st.fill_box_g(Vector3i(108, 52, pz - 3), Vector3i(113, 54, pz + 3), &"limestone", 3)

	# Overhead Vaulted Stone Transverse Rib Arches + Raised Oak Hammerbeam Tie-Beams (unobstructed banner & chandelier sightlines!)
	_stamp_gothic_pointed_arch_z(st, 14, 113, 55, 24, 15, 21, 84, &"limestone")
	_stamp_gothic_pointed_arch_z(st, 14, 113, 55, 24, 46, 50, 84, &"limestone")
	_stamp_gothic_pointed_arch_z(st, 14, 113, 55, 24, 74, 78, 84, &"limestone")
	# Raised oak hammerbeam collar-beam on central arch (y=72..74, clear above banner!) + decorative hammerbeam brackets on front arch
	st.fill_box_g(Vector3i(14, 72, 47), Vector3i(113, 74, 49), &"doak", 0)
	st.fill_box_g(Vector3i(14, 65, 75), Vector3i(28, 68, 77), &"doak", 0)
	st.fill_box_g(Vector3i(99, 65, 75), Vector3i(113, 68, 77), &"doak", 0)
	st.fill_masonry_box(Vector3i(cx - 2, 79, 14), Vector3i(cx + 2, 84, 78), &"limestone")
	st.fill_box_g(Vector3i(cx - 3, 78, 45), Vector3i(cx + 3, 83, 51), &"gold", 1)
	# Rear slate gable parapet
	st.fill_box_g(Vector3i(8, wall_top, 8), Vector3i(119, wall_top + 4, 15), &"slate", 0)

	# 2. Three Grand 100% Rule-of-Tincture College Crest Banners (STYLE_RULES §3.4 Matte!)
	_stamp_heraldic_wall_banner(st, 30, 58, 14, arms_l, 7, 28)
	_stamp_heraldic_wall_banner(st, cx, 62, 14, arms, 9, 30)
	_stamp_heraldic_wall_banner(st, 98, 58, 14, arms_r, 7, 28)

	# 3. Elevated Magister's Carved Reading Cathedra Pulpit (North-Center Dais, z = 18..36)
	# 3-step semicircular limestone & oak dais platform
	st.fill_box_g(Vector3i(cx - 20, 0, 17), Vector3i(cx + 20, 2, 37), &"limestone", 1)
	st.fill_box_g(Vector3i(cx - 17, 3, 18), Vector3i(cx + 17, 5, 34), &"oak", 1)
	st.fill_box_g(Vector3i(cx - 14, 6, 19), Vector3i(cx + 14, 8, 31), &"doak", 0)
	# Crimson academic dais carpet runner down front steps
	st.fill_box_g(Vector3i(cx - 5, 9, 25), Vector3i(cx + 5, 9, 31), &"academic_crimson", 0)
	st.fill_box_g(Vector3i(cx - 5, 6, 32), Vector3i(cx + 5, 6, 34), &"academic_crimson", 0)
	st.fill_box_g(Vector3i(cx - 5, 3, 35), Vector3i(cx + 5, 3, 37), &"academic_crimson", 0)

	# Carved oak cathedra throne & sounding-board canopy behind Magister (z=19..24, y=9..42)
	st.fill_box_g(Vector3i(cx - 8, 9, 19), Vector3i(cx + 8, 34, 21), &"doak", 0)
	st.fill_box_g(Vector3i(cx - 6, 11, 22), Vector3i(cx + 6, 32, 22), &"academic_crimson", 0)
	st.fill_box_g(Vector3i(cx - 7, 15, 22), Vector3i(cx + 7, 16, 26), &"oak", 0)  # seat
	st.fill_box_g(Vector3i(cx - 8, 9, 21), Vector3i(cx - 7, 20, 26), &"doak", 0)  # armrests
	st.fill_box_g(Vector3i(cx + 7, 9, 21), Vector3i(cx + 8, 20, 26), &"doak", 0)
	# Projecting carved oak canopy sounding-board (100% connected to throne posts!)
	st.fill_box_g(Vector3i(cx - 9, 34, 19), Vector3i(cx + 9, 37, 29), &"doak", 0)
	st.fill_box_g(Vector3i(cx - 7, 38, 20), Vector3i(cx + 7, 40, 27), &"oak", 0)
	st.fill_box_g(Vector3i(cx - 9, 35, 29), Vector3i(cx + 9, 35, 29), &"gold", 0)
	# Front carved Magister's reading pulpit desk (z = 27..31, y = 9..22)
	st.fill_box_g(Vector3i(cx - 10, 9, 27), Vector3i(cx + 10, 20, 30), &"oak", 0)
	st.fill_box_g(Vector3i(cx - 11, 20, 26), Vector3i(cx + 11, 21, 31), &"doak", 0)
	st.fill_box_g(Vector3i(cx - 10, 22, 27), Vector3i(cx + 10, 22, 29), &"plank", 0)
	# Draped matte crimson velvet pulpit frontal with gold academic fringe (STYLE_RULES §3.4!)
	st.fill_box_g(Vector3i(cx - 7, 11, 31), Vector3i(cx + 7, 20, 31), &"academic_crimson", 0)
	st.fill_box_g(Vector3i(cx - 7, 10, 31), Vector3i(cx + 7, 10, 31), &"academic_gold", 0)
	st.fill_box_g(Vector3i(cx - 1, 13, 32), Vector3i(cx + 1, 18, 32), &"academic_gold", 0)
	st.fill_box_g(Vector3i(cx - 3, 15, 32), Vector3i(cx + 3, 16, 32), &"academic_gold", 0)
	# Open illuminated manuscript folio + rolled charter scroll atop Magister's pulpit!
	_stamp_open_manuscript(st, cx, 23, 28)
	st.fill_box_g(Vector3i(cx + 6, 22, 28), Vector3i(cx + 9, 23, 29), &"parchment", 0)
	st.put_g(cx + 8, 23, 30, &"wax_seal", 0)
	# Flanking tall brass candelabra on Magister's dais
	_stamp_tall_candelabra(st, cx - 15, 6, 26, 7)
	_stamp_tall_candelabra(st, cx + 15, 6, 26, 7)
	st.add_light(Vector3(st.wp(cx - 15, 29, 26)), &"CANDLE", 2.0, 16.0)
	st.add_light(Vector3(st.wp(cx + 15, 29, 26)), &"CANDLE", 2.0, 16.0)

	# 4. Opposing Thesis Respondent's Podium (Center Fore-Arena, z = 56..64)
	var rz := 60
	# Stepped octagonal oak respondent plinth
	st.fill_box_g(Vector3i(cx - 7, 0, rz - 5), Vector3i(cx + 7, 2, rz + 5), &"oak", 1)
	# Carved lectern pedestal & slanted top
	st.fill_box_g(Vector3i(cx - 4, 3, rz - 3), Vector3i(cx + 4, 15, rz + 3), &"doak", 0)
	st.fill_box_g(Vector3i(cx - 6, 15, rz - 4), Vector3i(cx + 6, 17, rz + 4), &"oak", 0)
	st.fill_box_g(Vector3i(cx - 5, 18, rz - 2), Vector3i(cx + 5, 18, rz + 2), &"plank", 0)
	# Draped azure academic cloth over front of Thesis Podium (STYLE_RULES §3.4 Matte!)
	st.fill_box_g(Vector3i(cx - 4, 6, rz + 4), Vector3i(cx + 4, 15, rz + 4), &"academic_azure", 0)
	st.fill_box_g(Vector3i(cx - 4, 5, rz + 4), Vector3i(cx + 4, 5, rz + 4), &"academic_gold", 0)
	_stamp_open_manuscript(st, cx, 19, rz)
	# Brass sand-hourglass timer on podium corner (6-connected!)
	st.fill_box_g(Vector3i(cx + 5, 18, rz - 2), Vector3i(cx + 5, 21, rz - 2), &"brass", 0)
	st.put_g(cx + 5, 19, rz - 2, &"glass_clear", 0)
	st.put_g(cx + 5, 20, rz - 2, &"jar_amber", 0)

	# 5. Tiered Wooden Student Benches & Slanted Writing Desks (West & East Amphitheatre Banks!)
	# 3 stepped tiers rising outward from the central aisle on both sides (z = 42..96)
	for tier in range(3):
		var y_riser := tier * 4
		var x_west_in := 44 - tier * 10   # 44, 34, 24
		var x_east_in := 84 + tier * 10   # 84, 94, 104
		# Grounded solid timber step risers under each gallery tier (0 floaters!)
		st.fill_box_g(Vector3i(x_west_in - 8, 0, 42), Vector3i(x_west_in + 1, y_riser + 1, 96), &"doak", 1)
		st.fill_box_g(Vector3i(x_east_in - 1, 0, 42), Vector3i(x_east_in + 8, y_riser + 1, 96), &"doak", 1)
		# Plank decking on tier top
		st.fill_box_g(Vector3i(x_west_in - 8, y_riser + 2, 42), Vector3i(x_west_in + 1, y_riser + 2, 96), &"plank", 0)
		st.fill_box_g(Vector3i(x_east_in - 1, y_riser + 2, 42), Vector3i(x_east_in + 8, y_riser + 2, 96), &"plank", 0)
		# Slanted front oak writing desk facing center aisle
		st.fill_box_g(Vector3i(x_west_in, y_riser + 3, 44), Vector3i(x_west_in + 1, y_riser + 10, 94), &"oak", 0)
		st.fill_box_g(Vector3i(x_west_in - 2, y_riser + 11, 44), Vector3i(x_west_in + 1, y_riser + 11, 94), &"warm_timber", 0)
		st.fill_box_g(Vector3i(x_east_in - 1, y_riser + 3, 44), Vector3i(x_east_in, y_riser + 10, 94), &"oak", 0)
		st.fill_box_g(Vector3i(x_east_in - 1, y_riser + 11, 44), Vector3i(x_east_in + 2, y_riser + 11, 94), &"warm_timber", 0)
		# Student bench seats behind desks
		st.fill_box_g(Vector3i(x_west_in - 7, y_riser + 3, 46), Vector3i(x_west_in - 4, y_riser + 7, 92), &"oak", 1)
		st.fill_box_g(Vector3i(x_west_in - 7, y_riser + 7, 45), Vector3i(x_west_in - 4, y_riser + 7, 93), &"plank", 1)
		st.fill_box_g(Vector3i(x_east_in + 4, y_riser + 3, 46), Vector3i(x_east_in + 7, y_riser + 7, 92), &"oak", 1)
		st.fill_box_g(Vector3i(x_east_in + 4, y_riser + 7, 45), Vector3i(x_east_in + 7, y_riser + 7, 93), &"plank", 1)
		# Parchment lecture quires & inkpots spaced along student desks
		for sz: int in [50, 64, 78, 90]:
			st.fill_box_g(Vector3i(x_west_in - 1, y_riser + 12, sz - 2), Vector3i(x_west_in, y_riser + 12, sz + 2), &"parchment", 0)
			st.put_g(x_west_in, y_riser + 12, sz + 3, &"ink_sepia", 0)
			st.fill_box_g(Vector3i(x_east_in, y_riser + 12, sz - 2), Vector3i(x_east_in + 1, y_riser + 12, sz + 2), &"parchment", 0)
			st.put_g(x_east_in, y_riser + 12, sz + 3, &"ink_sepia", 0)

	# 6. Chained Folio Desk (Front-Right Scholarly Reference Alcove, x=88..108, z=20..36)
	var fx0 := 90
	var fz0 := 22
	st.fill_box_g(Vector3i(fx0, 0, fz0), Vector3i(fx0 + 16, 12, fz0 + 10), &"oak", 0)
	st.fill_box_g(Vector3i(fx0 - 1, 13, fz0 - 1), Vector3i(fx0 + 17, 14, fz0 + 11), &"warm_timber", 0)
	# Overhead iron chaining bar supported on twin carved oak posts!
	st.fill_box_g(Vector3i(fx0, 14, fz0), Vector3i(fx0 + 1, 24, fz0 + 1), &"doak", 0)
	st.fill_box_g(Vector3i(fx0 + 15, 14, fz0), Vector3i(fx0 + 16, 24, fz0 + 1), &"doak", 0)
	st.fill_box_g(Vector3i(fx0, 22, fz0 + 1), Vector3i(fx0 + 16, 22, fz0 + 1), &"iron", 0)
	# 3 large chained medieval folios (crimson, blue, green) physically tethered via 6-connected iron chains!
	var book_cols: Array[StringName] = [&"leather_red", &"leather_blue", &"leather_green"]
	for bi in range(3):
		var bx := fx0 + 3 + bi * 5
		st.fill_box_g(Vector3i(bx - 1, 15, fz0 + 3), Vector3i(bx + 2, 16, fz0 + 8), book_cols[bi], 0)
		st.fill_box_g(Vector3i(bx, 15, fz0 + 4), Vector3i(bx + 1, 16, fz0 + 7), &"parchment", 0)
		st.put_g(bx, 17, fz0 + 5, &"brass", 0)
		st.line6_g(Vector3i(bx, 16, fz0 + 3), Vector3i(bx, 22, fz0 + 1), &"iron", 1)

	# 7. Wrought-Iron Hanging Scholar's Chandelier suspended solidly from central arch keystone (z=48)!
	var ch_z := 48
	var ch_y := 50
	st.fill_box_g(Vector3i(cx, ch_y, ch_z), Vector3i(cx, 78, ch_z), &"iron", 0)
	st.fill_box_g(Vector3i(cx - 2, ch_y - 1, ch_z - 2), Vector3i(cx + 2, ch_y + 1, ch_z + 2), &"brass", 1)
	var rad := 10
	var prev_ch := Vector3i(-999, -999, -999)
	for a_i in range(33):
		var ang := (float(a_i % 32) / 32.0) * TAU
		var rx := cx + int(round(cos(ang) * float(rad)))
		var rz2 := ch_z + int(round(sin(ang) * float(rad)))
		var pt := Vector3i(rx, ch_y, rz2)
		st.fill_box_g(Vector3i(rx, ch_y, rz2), Vector3i(rx, ch_y + 1, rz2), &"iron", 0)
		if prev_ch.x != -999:
			st.line6_g(prev_ch, pt, &"iron", 0)
			st.line6_g(prev_ch + Vector3i(0, 1, 0), pt + Vector3i(0, 1, 0), &"iron", 0)
		prev_ch = pt
	# 4 solid spokes connecting hub to outer wheel ring (0 floaters!)
	st.line6_g(Vector3i(cx - rad, ch_y, ch_z), Vector3i(cx + rad, ch_y, ch_z), &"iron", 1)
	st.line6_g(Vector3i(cx, ch_y, ch_z - rad), Vector3i(cx, ch_y, ch_z + rad), &"iron", 1)
	st.line6_g(Vector3i(cx - 7, ch_y, ch_z - 7), Vector3i(cx + 7, ch_y, ch_z + 7), &"iron", 1)
	st.line6_g(Vector3i(cx - 7, ch_y, ch_z + 7), Vector3i(cx + 7, ch_y, ch_z - 7), &"iron", 1)
	# 8 glowing chandelier beeswax candles perched directly on the iron ring!
	for cp: Vector2i in [
		Vector2i(rad, 0), Vector2i(-rad, 0), Vector2i(0, rad), Vector2i(0, -rad),
		Vector2i(7, 7), Vector2i(-7, 7), Vector2i(7, -7), Vector2i(-7, -7),
	]:
		st.fill_box_g(Vector3i(cx + cp.x, ch_y + 1, ch_z + cp.y), Vector3i(cx + cp.x, ch_y + 2, ch_z + cp.y), &"brass", 0)
		st.fill_box_g(Vector3i(cx + cp.x, ch_y + 3, ch_z + cp.y), Vector3i(cx + cp.x, ch_y + 6, ch_z + cp.y), &"wax_candle", 0)
		st.put_g(cx + cp.x, ch_y + 7, ch_z + cp.y, &"candle_flame", 0)
	st.add_light(Vector3(st.wp(cx, ch_y - 2, ch_z)), &"CANDLE", 2.4, 20.0)

	st.door_world_pos = st.wp(cx, 0, lot.z - 8)
	st.walk_start_world = st.wp(cx, 0, lot.z - 4)
	st.walk_target_world = st.wp(cx, 0, rz + 10)
	st.anchors["magister_cathedra"] = st.wp(cx, 23, 28)
	st.anchors["thesis_podium"] = st.wp(cx, 19, rz)
	st.anchors["chained_folio_desk"] = st.wp(fx0 + 8, 16, fz0 + 5)
	st.anchors["college_banner"] = st.wp(cx, 54, 16)


# ===================================================================== 2. Medieval Anatomical Theatre

static func _build_medieval_anatomical_theatre(st: _UnivBuildState) -> void:
	var arms_med: Dictionary = st.plan["arms_left"]
	var arms_main: Dictionary = st.plan["arms"]
	var lot := st.lot
	var cx := lot.x / 2   # 64
	var cz := 62          # Octagonal theatre center!

	# Ground pad: octagonal inlaid limestone & dark slate anatomical pit floor
	st.fill_ground_pad(&"limestone", &"drock")
	for lz in range(4, lot.z - 4):
		for lx in range(4, lot.x - 4):
			var adx := absi(lx - cx)
			var adz := absi(lz - cz)
			var oct := maxi(adx, adz) + mini(adx, adz) / 2
			if oct >= 16 and oct <= 18:
				st.put_g(lx, -1, lz, &"brass", 1)
			elif oct < 16:
				var chk := posmod((lx / 4) + (lz / 4), 2)
				st.put_g(lx, -1, lz, &"alabaster" if chk == 0 else &"limestone", posmod(lx + lz, 3))
			else:
				var chk2 := posmod((lx / 6) + (lz / 6), 2)
				st.put_g(lx, -1, lz, &"limestone" if chk2 == 0 else &"slate", posmod(lx + lz, 3))

	# 1. Concentric Stepped Octagonal Timber Viewing Galleries (3 Rising Concentric Rings!)
	# Clean South Cutaway opening (lz > cz + 14 and absi(lx - cx) < (lz - cz) * 7 / 10) so the camera sees straight inside!
	var tier_specs := [
		{"r_in": 20, "r_out": 28, "floor_y": 5,  "rail_y": 13, "wood": &"oak"},
		{"r_in": 29, "r_out": 38, "floor_y": 14, "rail_y": 23, "wood": &"warm_timber"},
		{"r_in": 39, "r_out": 49, "floor_y": 24, "rail_y": 34, "wood": &"oak"},
	]
	for t_idx in range(tier_specs.size()):
		var ts: Dictionary = tier_specs[t_idx]
		var r_in := int(ts["r_in"])
		var r_out := int(ts["r_out"])
		var fy := int(ts["floor_y"])
		var ry := int(ts["rail_y"])
		var wg: StringName = ts["wood"]

		for lz in range(cz - r_out - 2, cz + r_out + 3):
			for lx in range(cx - r_out - 2, cx + r_out + 3):
				# Front cutaway wedge opening toward +Z camera!
				var dz := lz - cz
				var dx := lx - cx
				if dz > 12 and absi(dx) * 10 < dz * 9:
					continue
				var oct := maxi(absi(dx), absi(dz)) + mini(absi(dx), absi(dz)) / 2
				if oct < r_in or oct > r_out:
					continue
				# Grounded tiered timber substructure + plank gallery floor (0 floaters!)
				if oct == r_in or oct == r_out or posmod(dx + dz, 7) == 0:
					st.fill_box_g(Vector3i(lx, 0, lz), Vector3i(lx, fy, lz), &"doak", 0)
				else:
					st.fill_box_g(Vector3i(lx, 0, lz), Vector3i(lx, fy - 1, lz), &"doak", 1)
				st.put_g(lx, fy, lz, &"plank", posmod(lx + lz, 3))
				# Carved timber gallery balustrade along inner viewing edge of each concentric ring!
				if oct <= r_in + 1:
					# Solid lower wainscot + turned balusters + gleaming brass reading rail!
					st.fill_box_g(Vector3i(lx, fy + 1, lz), Vector3i(lx, fy + 4, lz), wg, 0)
					var is_post := posmod(lx + lz, 3) == 0
					if is_post:
						st.fill_box_g(Vector3i(lx, fy + 5, lz), Vector3i(lx, ry - 1, lz), &"warm_timber", 0)
					st.put_g(lx, ry, lz, &"doak", 0)
					st.put_g(lx, ry + 1, lz, &"brass", 0)

	# 2. Outer Octagonal Stone-and-Timber Rotunda Enclosure Walls (Rear & Sides, y = 0..64)
	var r_wall_in := 50
	var r_wall_out := 55
	var wall_h := 64
	for lz in range(6, lot.z - 6):
		for lx in range(6, lot.x - 6):
			var dz := lz - cz
			var dx := lx - cx
			if dz > 12 and absi(dx) * 10 < dz * 9:
				continue
			var oct := maxi(absi(dx), absi(dz)) + mini(absi(dx), absi(dz)) / 2
			if oct < r_wall_in or oct > r_wall_out:
				continue
			for ly in range(0, wall_h + 1):
				if ly <= 34:
					st.put_g(lx, ly, lz, &"oak", posmod(lx + ly, 3))
				elif ly == 35:
					st.put_g(lx, ly, lz, &"limestone", 3)
				elif ly >= 42 and ly <= 56 and (absi(dx) <= 6 or absi(dz) <= 6) and oct <= r_wall_in + 2:
					# Clerestory bright daylight lancets pouring sunlight onto the central table!
					st.put_g(lx, ly, lz, &"window_sky", 0)
				else:
					st.put_ashlar(lx, ly, lz, &"limestone")

	# 3. Sunlit Octagonal Skylight Oculus Canopy supported by 6 Radial Timber Ribs (Rear/Side Half, 0 floaters!)
	# Grounded heavy oak gallery columns at 6 octagonal vertices rising to the oculus ring at y = 64..76!
	var oculus_y := 74
	var oculus_r := 18
	var rib_angles := [PI * 0.85, PI * 1.05, PI * 1.30, PI * 1.50, PI * 1.70, PI * 1.95, PI * 2.15]
	for ang_v in rib_angles:
		var ang := float(ang_v)
		var wx := cx + int(round(cos(ang) * 46.0))
		var wz := cz + int(round(sin(ang) * 46.0))
		var ox := cx + int(round(cos(ang) * float(oculus_r)))
		var oz := cz + int(round(sin(ang) * float(oculus_r)))
		# Vertical timber pillar anchored into outer wall/gallery down to y = 0
		st.fill_box_g(Vector3i(wx - 1, 0, wz - 1), Vector3i(wx + 1, wall_h, wz + 1), &"doak", 0)
		# Ascending curved hammerbeam rib from outer pillar top up to central skylight oculus!
		st.line6_g(Vector3i(wx, wall_h, wz), Vector3i(ox, oculus_y, oz), &"doak", 0)
		st.line6_g(Vector3i(wx, wall_h - 1, wz), Vector3i(ox, oculus_y - 1, oz), &"oak", 0)
		st.line6_g(Vector3i(wx, wall_h + 1, wz), Vector3i(ox, oculus_y + 1, oz), &"slate", 0)
	# Octagonal oak-and-brass skylight oculus collar ring (closed 6-connected ring over the theatre!)
	var prev_oc := Vector3i(-999, -999, -999)
	for oi in range(49):
		var a := (float(oi % 48) / 48.0) * TAU
		var ocx := cx + int(round(cos(a) * float(oculus_r)))
		var ocz := cz + int(round(sin(a) * float(oculus_r)))
		var pt := Vector3i(ocx, oculus_y, ocz)
		st.fill_box_g(Vector3i(ocx, oculus_y - 1, ocz), Vector3i(ocx, oculus_y + 1, ocz), &"doak", 0)
		st.put_g(ocx, oculus_y - 2, ocz, &"brass", 0)
		if prev_oc.x != -999:
			st.line6_g(prev_oc, pt, &"doak", 0)
			st.line6_g(prev_oc + Vector3i(0, -1, 0), pt + Vector3i(0, -1, 0), &"doak", 0)
			st.line6_g(prev_oc + Vector3i(0, -2, 0), pt + Vector3i(0, -2, 0), &"brass", 0)
		prev_oc = pt
	st.add_light(Vector3(st.wp(cx, 48, cz)), &"DAYLIGHT", 1.55, 20.0)

	# 4. Central Sunlit Oak Demonstration Table (Dead Center of Pit at cx, cz!)
	# Stepped octagonal alabaster plinth with brass edge trim
	for dz in range(-12, 13):
		for dx in range(-12, 13):
			var oct := maxi(absi(dx), absi(dz)) + mini(absi(dx), absi(dz)) / 2
			if oct <= 14:
				st.fill_box_g(Vector3i(cx + dx, 0, cz + dz), Vector3i(cx + dx, 2, cz + dz), &"alabaster", 0)
				if oct == 14:
					st.put_g(cx + dx, 2, cz + dz, &"brass", 0)
	# Heavy carved dark-oak trestle legs & central cross-stretcher
	for lx_off: int in [-8, 8]:
		st.fill_box_g(Vector3i(cx + lx_off - 1, 3, cz - 4), Vector3i(cx + lx_off + 1, 13, cz + 4), &"doak", 0)
	st.fill_box_g(Vector3i(cx - 8, 5, cz - 1), Vector3i(cx + 8, 7, cz + 1), &"oak", 0)
	# Thick sunlit oak tabletop (x = cx-11..cx+11, z = cz-6..cz+6, y = 13..15)
	st.fill_box_g(Vector3i(cx - 11, 13, cz - 6), Vector3i(cx + 11, 14, cz + 6), &"warm_timber", 0)
	st.fill_box_g(Vector3i(cx - 11, 15, cz - 6), Vector3i(cx + 11, 15, cz + 6), &"plank", 3)
	# Bleached linen demonstration cloth (STYLE_RULES §3.4 Matte!) + articulated ivory bone study model
	st.fill_box_g(Vector3i(cx - 9, 16, cz - 4), Vector3i(cx + 9, 16, cz + 4), &"linen_table", 0)
	st.fill_box_g(Vector3i(cx - 9, 14, cz + 6), Vector3i(cx + 9, 15, cz + 6), &"linen_table", 1)
	# Articulated skeletal torso/ribcage & academic crimson study drape on table
	st.fill_box_g(Vector3i(cx - 6, 17, cz - 1), Vector3i(cx - 4, 18, cz + 1), &"bone", 0)  # cranium study
	st.fill_box_g(Vector3i(cx - 3, 17, cz - 2), Vector3i(cx + 2, 18, cz + 2), &"bone", 1)  # ribcage
	st.fill_box_g(Vector3i(cx + 2, 17, cz - 2), Vector3i(cx + 7, 17, cz + 2), &"academic_crimson", 0)  # crimson anatomical study sheet
	# Brass surgical tray, silver scalpels & open Galenic codex at table foot!
	st.fill_box_g(Vector3i(cx - 10, 16, cz + 2), Vector3i(cx - 7, 16, cz + 5), &"brass", 0)
	st.fill_box_g(Vector3i(cx - 9, 17, cz + 3), Vector3i(cx - 8, 17, cz + 4), &"silver", 0)

	# 5. Gilded Brass Astrolabe / Armillary Sphere & Surgical Instrument Stand (Pit-Left & Pit-Right!)
	# Brass Astrolabe Pedestal at (cx - 14, cz + 8)
	var ax := cx - 14
	var az := cz + 8
	st.fill_box_g(Vector3i(ax - 2, 0, az - 2), Vector3i(ax + 2, 2, az + 2), &"doak", 0)
	st.fill_box_g(Vector3i(ax - 1, 3, az - 1), Vector3i(ax + 1, 13, az + 1), &"oak", 0)
	st.fill_box_g(Vector3i(ax - 2, 14, az - 2), Vector3i(ax + 2, 15, az + 2), &"brass", 1)
	# Intersecting brass armillary rings + central globe (closed 6-connected!)
	var prev_r1 := Vector3i(-999, -999, -999)
	var prev_r2 := Vector3i(-999, -999, -999)
	for r_i in range(25):
		var ra := (float(r_i % 24) / 24.0) * TAU
		var dx_r := int(round(cos(ra) * 4.0))
		var dy_r := int(round(sin(ra) * 4.0))
		var p1 := Vector3i(ax + dx_r, 20 + dy_r, az)
		var p2 := Vector3i(ax, 20 + dy_r, az + dx_r)
		st.put_g(p1.x, p1.y, p1.z, &"gold", 0)
		st.put_g(p2.x, p2.y, p2.z, &"brass", 0)
		if prev_r1.x != -999:
			st.line6_g(prev_r1, p1, &"gold", 0)
			st.line6_g(prev_r2, p2, &"brass", 0)
		prev_r1 = p1
		prev_r2 = p2
	st.line6_g(Vector3i(ax, 15, az), Vector3i(ax, 24, az), &"brass", 1)
	st.fill_box_g(Vector3i(ax - 1, 19, az - 1), Vector3i(ax + 1, 21, az + 1), &"clock_blue", 0)

	# Surgical Instrument & Apothecary Stand at (cx + 14, cz + 8)
	var sx := cx + 14
	var sz2 := cz + 8
	st.fill_box_g(Vector3i(sx - 3, 0, sz2 - 2), Vector3i(sx + 3, 12, sz2 + 2), &"oak", 0)
	st.fill_box_g(Vector3i(sx - 4, 13, sz2 - 3), Vector3i(sx + 4, 14, sz2 + 3), &"warm_timber", 0)
	st.fill_box_g(Vector3i(sx - 3, 15, sz2 - 1), Vector3i(sx - 1, 18, sz2 + 1), &"jar_emerald", 0)
	st.fill_box_g(Vector3i(sx, 15, sz2 - 1), Vector3i(sx + 1, 17, sz2 + 1), &"jar_amber", 0)
	st.fill_box_g(Vector3i(sx + 2, 15, sz2 - 1), Vector3i(sx + 3, 18, sz2 + 1), &"jar_ruby", 0)
	st.put_g(sx - 2, 19, sz2, &"wax_seal", 0)
	st.put_g(sx + 2, 19, sz2, &"wax_seal", 0)

	# 6. Tall Glass Specimen Shelves & Anatomical Scroll Charts on Rear Gallery Alcoves (North Wall)
	# Specimen Apothecary Cabinets left & right of center on Tier 3 (y = 24..48), grounded into Tier 3 deck!
	for cab_x: int in [cx - 22, cx + 22]:
		var cz_cab := cz - 35   # oct(22, 35) = 35 + 11 = 46 -> cleanly inside Tier 3 (39..49), well proud of outer wall!
		st.fill_box_g(Vector3i(cab_x - 6, 24, cz_cab - 3), Vector3i(cab_x + 6, 48, cz_cab + 1), &"doak", 0)
		st.fill_box_g(Vector3i(cab_x - 5, 26, cz_cab - 1), Vector3i(cab_x + 5, 46, cz_cab + 1), &"oak", 1)
		for sy: int in [29, 35, 41]:
			st.fill_box_g(Vector3i(cab_x - 5, sy, cz_cab - 1), Vector3i(cab_x + 5, sy, cz_cab + 2), &"warm_timber", 0)
			# Jewel-toned glass specimen jars (emerald, amber, ruby) standing clearly on open oak shelves!
			st.fill_box_g(Vector3i(cab_x - 4, sy + 1, cz_cab), Vector3i(cab_x - 3, sy + 4, cz_cab + 2), &"jar_emerald", 0)
			st.fill_box_g(Vector3i(cab_x - 1, sy + 1, cz_cab), Vector3i(cab_x, sy + 4, cz_cab + 2), &"jar_amber", 0)
			st.fill_box_g(Vector3i(cab_x + 2, sy + 1, cz_cab), Vector3i(cab_x + 3, sy + 4, cz_cab + 2), &"jar_ruby", 0)

	# Anatomical Vellum Scroll Charts mounted proudly on the North inner rotunda wall (dx=12 -> inner face z=18)!
	for chx: int in [cx - 12, cx + 12]:
		var chart_z := 20
		# Solid horizontal timber mounting beams anchoring chart directly back into the outer rotunda wall (z=14..20)!
		st.fill_box_g(Vector3i(chx - 5, 58, 14), Vector3i(chx + 5, 59, chart_z + 1), &"doak", 0)
		st.fill_box_g(Vector3i(chx - 5, 38, 15), Vector3i(chx + 5, 39, chart_z + 1), &"doak", 0)
		st.fill_box_g(Vector3i(chx - 4, 40, chart_z), Vector3i(chx + 4, 57, chart_z), &"parchment", 0)
		# Stylized crimson vascular & bone anatomical diagram drawn onto the vellum scroll!
		st.fill_box_g(Vector3i(chx - 1, 53, chart_z + 1), Vector3i(chx + 1, 55, chart_z + 1), &"ink_sepia", 0)
		st.fill_box_g(Vector3i(chx, 44, chart_z + 1), Vector3i(chx, 52, chart_z + 1), &"wax_seal", 0)
		st.fill_box_g(Vector3i(chx - 3, 49, chart_z + 1), Vector3i(chx + 3, 50, chart_z + 1), &"wax_seal", 0)
		st.fill_box_g(Vector3i(chx - 2, 42, chart_z + 1), Vector3i(chx - 1, 46, chart_z + 1), &"ink_sepia", 0)
		st.fill_box_g(Vector3i(chx + 1, 42, chart_z + 1), Vector3i(chx + 2, 46, chart_z + 1), &"ink_sepia", 0)

	# Central Galenic Medical Faculty Crest Banner (dx=0 -> inner wall face at z=12!) & Side Shields
	_stamp_heraldic_wall_banner(st, cx, 61, 13, arms_med, 6, 22)
	# Connect side college shields directly to the top of the two specimen cabinets!
	_stamp_heraldic_shield_z(st, cx - 22, 54, cz - 36, arms_main, 4)
	st.fill_box_g(Vector3i(cx - 23, 48, cz - 37), Vector3i(cx - 21, 52, cz - 36), &"doak", 0)
	_stamp_heraldic_shield_z(st, cx + 22, 54, cz - 36, arms_main, 4)
	st.fill_box_g(Vector3i(cx + 21, 48, cz - 37), Vector3i(cx + 23, 52, cz - 36), &"doak", 0)

	# Warm brass floor candelabra lighting the demonstration pit
	_stamp_tall_candelabra(st, cx - 15, 0, cz - 10, 6)
	_stamp_tall_candelabra(st, cx + 15, 0, cz - 10, 6)
	st.add_light(Vector3(st.wp(cx - 15, 22, cz - 10)), &"CANDLE", 1.8, 16.0)
	st.add_light(Vector3(st.wp(cx + 15, 22, cz - 10)), &"CANDLE", 1.8, 16.0)

	st.door_world_pos = st.wp(cx, 0, lot.z - 8)
	st.walk_start_world = st.wp(cx, 0, lot.z - 4)
	st.walk_target_world = st.wp(cx, 0, cz + 16)
	st.anchors["demonstration_table"] = st.wp(cx, 17, cz)
	st.anchors["brass_astrolabe"] = st.wp(ax, 20, az)
	st.anchors["specimen_shelves"] = st.wp(cx - 22, 36, cz - 40)
	st.anchors["anatomical_charts"] = st.wp(cx, 48, 20)


# ===================================================================== 3. Collegium Quad & Belfry

static func _build_collegium_quad_and_belfry(st: _UnivBuildState) -> void:
	var arms: Dictionary = st.plan["arms"]
	var arms_l: Dictionary = st.plan["arms_left"]
	var arms_r: Dictionary = st.plan["arms_right"]
	var lot := st.lot
	var cx := lot.x / 2   # 66
	var fz := 74          # Quad fountain center!

	# Ground pad: sunlit limestone cloister paving framing a manicured emerald quad lawn!
	st.fill_ground_pad(&"limestone", &"drock")
	for lz in range(4, lot.z - 4):
		for lx in range(4, lot.x - 4):
			var in_lawn := lx >= 32 and lx <= 100 and lz >= 46 and lz <= 102
			var on_cross := absi(lx - cx) <= 4 or absi(lz - fz) <= 4
			if in_lawn and not on_cross:
				st.put_g(lx, -1, lz, &"quad_grass", posmod(lx * 3 + lz * 5, 4))
			else:
				if posmod(lx, 6) == 0 or posmod(lz, 6) == 0:
					st.put_g(lx, -1, lz, &"mortar", 0)
				else:
					st.put_g(lx, -1, lz, &"limestone", posmod(lx + lz, 4))

	# Low manicured boxwood quad hedges & corner scholarly herb/flower borders
	for lx in range(32, 101):
		if absi(lx - cx) > 6:
			st.fill_box_g(Vector3i(lx, 0, 46), Vector3i(lx, 2, 47), &"hedge", posmod(lx, 3))
			st.fill_box_g(Vector3i(lx, 0, 101), Vector3i(lx, 2, 102), &"hedge", posmod(lx, 3))
	for lz in range(46, 103):
		if absi(lz - fz) > 6:
			st.fill_box_g(Vector3i(32, 0, lz), Vector3i(33, 2, lz), &"hedge", posmod(lz, 3))
			st.fill_box_g(Vector3i(99, 0, lz), Vector3i(100, 2, lz), &"hedge", posmod(lz, 3))
	for corner: Vector2i in [Vector2i(35, 49), Vector2i(96, 49), Vector2i(35, 98), Vector2i(96, 98)]:
		st.fill_box_g(Vector3i(corner.x - 1, 0, corner.y - 1), Vector3i(corner.x + 1, 1, corner.y + 1), &"flower_bed", posmod(corner.x + corner.y, 4))

	# 1. Carved Octagonal Stone Fountain in Center of Emerald Quad (cx, fz = 66, 74)
	for dz in range(-10, 11):
		for dx in range(-10, 11):
			var oct := maxi(absi(dx), absi(dz)) + mini(absi(dx), absi(dz)) / 2
			if oct <= 12:
				st.put_g(cx + dx, 0, fz + dz, &"limestone", 1)
				if oct >= 10:
					st.fill_box_g(Vector3i(cx + dx, 1, fz + dz), Vector3i(cx + dx, 4, fz + dz), &"limestone", 0)
					if oct == 11:
						st.put_g(cx + dx, 5, fz + dz, &"alabaster", 0)
				else:
					st.fill_box_g(Vector3i(cx + dx, 1, fz + dz), Vector3i(cx + dx, 3, fz + dz), &"water", posmod(dx + dz, 3))
	# Central carved stone fountain pillar, tiered basins & gleaming 6-connected falling water jets!
	st.fill_box_g(Vector3i(cx - 2, 1, fz - 2), Vector3i(cx + 2, 17, fz + 2), &"limestone", 3)
	st.fill_box_g(Vector3i(cx - 6, 10, fz - 6), Vector3i(cx + 6, 11, fz + 6), &"alabaster", 0)
	st.fill_box_g(Vector3i(cx - 5, 12, fz - 5), Vector3i(cx + 5, 12, fz + 5), &"water", 2)
	st.fill_box_g(Vector3i(cx - 3, 17, fz - 3), Vector3i(cx + 3, 18, fz + 3), &"brass", 0)
	st.fill_box_g(Vector3i(cx - 2, 19, fz - 2), Vector3i(cx + 2, 20, fz + 2), &"alabaster", 0)
	st.fill_box_g(Vector3i(cx - 1, 21, fz - 1), Vector3i(cx + 1, 23, fz + 1), &"water", 3)
	# 4 falling water arcs connecting upper bowl -> lower pool solidly (0 floaters!)
	for d_dir: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		st.line6_g(Vector3i(cx + d_dir.x * 2, 20, fz + d_dir.y * 2), Vector3i(cx + d_dir.x * 4, 12, fz + d_dir.y * 4), &"water", 3)
		st.line6_g(Vector3i(cx + d_dir.x * 6, 11, fz + d_dir.y * 6), Vector3i(cx + d_dir.x * 7, 3, fz + d_dir.y * 7), &"water", 2)

	# 2. North Main Collegium Building Range (z = 10..34, x = 8..123, wall_h = 44)
	var range_h := 44
	# Rear & upper walls
	st.fill_masonry_box(Vector3i(8, 0, 10), Vector3i(123, range_h, 14), &"limestone")
	st.fill_masonry_box(Vector3i(8, 0, 14), Vector3i(13, range_h, 34), &"limestone")
	st.fill_masonry_box(Vector3i(118, 0, 14), Vector3i(123, range_h, 34), &"limestone")
	# Front facade (z = 30..34) with Ground-Floor Cloister Arcade + Central Heraldic Gate Arch!
	# Upper story solid masonry (y = 22..44) with glowing mullioned scholars' study windows!
	st.fill_masonry_box(Vector3i(8, 22, 30), Vector3i(123, range_h, 34), &"limestone")
	st.fill_box_g(Vector3i(8, 21, 30), Vector3i(123, 22, 35), &"limestone", 3)
	st.fill_box_g(Vector3i(8, range_h, 30), Vector3i(123, range_h + 1, 35), &"limestone", 3)
	# Cloister arcade piers on ground floor flanking the grand central gate arch (x = 54..78)
	for px: int in [10, 24, 38, 52, 80, 94, 108, 121]:
		st.fill_box_g(Vector3i(px - 2, 0, 30), Vector3i(px + 2, 22, 34), &"limestone", 1)
		st.fill_box_g(Vector3i(px - 3, 0, 29), Vector3i(px + 3, 3, 35), &"dstone", 0)
	for arch_pair: Array in [[12, 22], [26, 36], [40, 50], [82, 92], [96, 106], [110, 119]]:
		_stamp_gothic_pointed_arch_z(st, int(arch_pair[0]), int(arch_pair[1]), 13, 7, 30, 34, 22, &"limestone")
	# Grand Central Pointed Gothic Heraldic Gate Arch (x = 54..78, open archway into cloister!)
	_stamp_gothic_pointed_arch_z(st, 54, 78, 15, 11, 29, 35, 30, &"limestone")
	# Carved oak studded collegium gate leaves pinned open inside the archway!
	st.fill_box_g(Vector3i(55, 0, 26), Vector3i(58, 18, 30), &"doak", 0)
	st.fill_box_g(Vector3i(74, 0, 26), Vector3i(77, 18, 30), &"doak", 0)
	# Upper-story mullioned Gothic study windows (lit warm amber!)
	for wx: int in [19, 33, 47, 85, 99, 113]:
		st.fill_box_g(Vector3i(wx - 3, 27, 30), Vector3i(wx + 3, 38, 34), &"window_warm", 0)
		st.fill_box_g(Vector3i(wx, 27, 30), Vector3i(wx, 38, 34), &"limestone", 1)
		st.fill_box_g(Vector3i(wx - 3, 32, 30), Vector3i(wx + 3, 32, 34), &"limestone", 1)
		st.fill_box_g(Vector3i(wx - 4, 26, 30), Vector3i(wx + 4, 26, 35), &"limestone", 3)

	# Steep Pitched Slate Collegium Roof over North Range (y = 44..60, z = 10..34)
	for step in range(13):
		var ry := range_h + step
		st.fill_box_g(Vector3i(8, ry, 10 + step), Vector3i(123, ry, 34 - step), &"slate", posmod(step, 3))
	st.fill_box_g(Vector3i(8, range_h + 13, 21), Vector3i(123, range_h + 14, 23), &"iron", 0)  # lead ridge roll!

	# 3. West & East Flanking Cloister Wings (x=8..24 & x=107..123, z=34..106, lower height y=0..24)
	var wing_h := 24
	for side_i in range(2):
		var is_west := (side_i == 0)
		var x_outer0 := 8 if is_west else 119
		var x_outer1 := 12 if is_west else 123
		var x_arc0 := 21 if is_west else 107
		var x_arc1 := 24 if is_west else 110
		# Solid outer cloister wall
		st.fill_masonry_box(Vector3i(x_outer0, 0, 34), Vector3i(x_outer1, wing_h, 106), &"limestone")
		# Cloister arcade inner wall & slender piers facing the quad lawn!
		st.fill_masonry_box(Vector3i(x_arc0, 17, 34), Vector3i(x_arc1, wing_h, 106), &"limestone")
		for pz: int in [36, 50, 64, 78, 92, 104]:
			st.fill_box_g(Vector3i(x_arc0, 0, pz - 1), Vector3i(x_arc1, 18, pz + 1), &"limestone", 1)
		for zp: Array in [[38, 48], [52, 62], [66, 76], [80, 90], [94, 102]]:
			_stamp_gothic_pointed_arch_x(st, int(zp[0]), int(zp[1]), 11, 5, x_arc0, x_arc1, 18, &"limestone")
		# Sloping slate lean-to cloister roof
		for step in range(9):
			var lx_r := (12 + step) if is_west else (119 - step)
			var ly_r := wing_h + (8 - step) / 2
			st.fill_box_g(Vector3i(lx_r, wing_h, 34), Vector3i(lx_r, ly_r, 106), &"slate", posmod(step, 3))

	# 4. Central Clock-Gable, Heraldic Gate Crest & Ornate Timber Bell-Turret Belfry! (x = 52..80, z = 14..35)
	# Projecting limestone clock-gable pediment rising above the main gate arch (y = 30..64)
	for gy in range(30, 64):
		var inset := maxi(0, (gy - 44) * 14 / 20)
		st.fill_masonry_box(Vector3i(52 + inset, gy, 28), Vector3i(80 - inset, gy, 35), &"limestone")
		if gy >= 44:
			st.fill_box_g(Vector3i(51 + inset, gy, 28), Vector3i(52 + inset, gy + 1, 36), &"slate", 0)
			st.fill_box_g(Vector3i(80 - inset, gy, 28), Vector3i(81 - inset, gy + 1, 36), &"slate", 0)

	# Carved Royal/Collegiate Heraldic Shield above Gate Arch & Flanking Matte Banners!
	_stamp_heraldic_shield_z(st, cx, 32, 35, arms, 5)
	_stamp_heraldic_wall_banner(st, 45, 42, 34, arms_l, 5, 18)
	_stamp_heraldic_wall_banner(st, 87, 42, 34, arms_r, 5, 18)

	# Dark-Blue & Gold Astronomical Clock Face centered at (cx, 48, 35)!
	var clk_y := 48
	for dy in range(-6, 7):
		for dx in range(-6, 7):
			var d2 := dx * dx + dy * dy
			if d2 <= 38:
				var is_rim := d2 >= 27
				st.put_g(cx + dx, clk_y + dy, 35, &"gold" if is_rim else &"clock_blue", 0)
				if is_rim:
					st.put_g(cx + dx, clk_y + dy, 36, &"brass", 0)
	# Golden clock hands (pointing to 10:00 — lecture hour!) & cardinal hour ticks
	st.put_g(cx, clk_y, 36, &"gold", 3)
	st.line6_g(Vector3i(cx, clk_y, 36), Vector3i(cx, clk_y + 4, 36), &"gold", 0)
	st.line6_g(Vector3i(cx, clk_y, 36), Vector3i(cx - 3, clk_y + 2, 36), &"gold", 0)
	for tk: Vector2i in [Vector2i(0, 5), Vector2i(0, -5), Vector2i(5, 0), Vector2i(-5, 0)]:
		st.put_g(cx + tk.x, clk_y + tk.y, 36, &"gold", 3)

	# Timber Bell-Turret Belfry rising cleanly from the roof ridge (x = 58..74, z = 17..31, y = 55..94)!
	# Grounded solid square timber lantern base sitting directly into the North roof mass
	st.fill_box_g(Vector3i(cx - 8, 44, 17), Vector3i(cx + 8, 64, 31), &"oak", 1)
	st.fill_box_g(Vector3i(cx - 9, 63, 16), Vector3i(cx + 9, 65, 32), &"doak", 0)
	# Open 8-post timber belfry chamber (y = 66..78) revealing the cast bronze University Bell!
	for px_o: int in [-7, 7]:
		for pz_o: int in [-6, 6]:
			st.fill_box_g(Vector3i(cx + px_o - 1, 66, 24 + pz_o - 1), Vector3i(cx + px_o + 1, 78, 24 + pz_o + 1), &"doak", 0)
	# Oak belfry entablature cornice & bell-yoke beam across top (y = 77..79)
	st.fill_box_g(Vector3i(cx - 8, 77, 17), Vector3i(cx + 8, 79, 31), &"doak", 0)
	st.fill_box_g(Vector3i(cx - 7, 76, 23), Vector3i(cx + 7, 77, 25), &"oak", 0)
	# Cast Bronze University Bell suspended solidly from the oak headstock yoke (0 floaters!)
	st.fill_box_g(Vector3i(cx - 1, 74, 23), Vector3i(cx + 1, 76, 25), &"iron", 0)
	st.fill_box_g(Vector3i(cx - 2, 71, 22), Vector3i(cx + 2, 74, 26), &"bronze", 0)
	st.fill_box_g(Vector3i(cx - 3, 68, 21), Vector3i(cx + 3, 71, 27), &"bronze", 1)
	st.fill_box_g(Vector3i(cx - 4, 67, 20), Vector3i(cx + 4, 68, 28), &"bronze", 3)
	st.put_g(cx, 66, 24, &"brass", 0)  # clapper connected to bell crown!
	# Steep Lead-and-Slate Octagonal Belfry Spire + Golden Weathervane Finial (y = 80..95)
	for sy in range(14):
		var sr := maxi(0, 8 - (sy * 8) / 13)
		for dz in range(-sr, sr + 1):
			for dx in range(-sr, sr + 1):
				if absi(dx) + absi(dz) <= sr + (sr / 2) + 1:
					st.put_g(cx + dx, 80 + sy, 24 + dz, &"slate", posmod(sy + dx, 3))
	st.fill_box_g(Vector3i(cx, 93, 24), Vector3i(cx, 96, 24), &"gold", 0)
	st.fill_box_g(Vector3i(cx - 2, 95, 24), Vector3i(cx + 2, 95, 24), &"gold", 3)

	st.add_light(Vector3(st.wp(cx, 16, 36)), &"LANTERN", 1.7, 16.0)
	st.door_world_pos = st.wp(cx, 0, lot.z - 8)
	st.walk_start_world = st.wp(cx, 0, lot.z - 4)
	st.walk_target_world = st.wp(cx, 0, fz + 14)
	st.anchors["stone_fountain"] = st.wp(cx, 12, fz)
	st.anchors["heraldic_gate_arch"] = st.wp(cx, 20, 34)
	st.anchors["clock_belfry"] = st.wp(cx, 72, 24)
	st.anchors["cloister_quad"] = st.wp(cx, 0, fz)


# ===================================================================== 4. Student Tavern & Proctor's Watch

static func _build_student_tavern_and_proctors_watch(st: _UnivBuildState) -> void:
	var arms: Dictionary = st.plan["arms"]
	var lot := st.lot
	var cx := lot.x / 2   # 62

	# Ground pad: dark textured cobbled medieval university lane with stone drainage gutter & flagstone curb!
	st.fill_ground_pad(&"cobble", &"drock")
	for lz in range(4, lot.z - 4):
		for lx in range(4, lot.x - 4):
			if lz <= 46:
				# Raised limestone tavern sidewalk apron
				st.put_g(lx, -1, lz, &"limestone", posmod(lx + lz, 3))
			elif lz >= 76 and lz <= 80:
				# Central stone rain-gutter channel
				st.put_g(lx, -1, lz, &"dstone", posmod(lx, 3))
			else:
				st.put_g(lx, -1, lz, &"cobble", posmod(lx * 7 + lz * 11, 4))

	# 1. Half-Timbered Jettied Student Tavern Facade ("The Boar & Syllogism", x=10..74, z=10..38)
	# Ground floor limestone rubble base + dark-oak door & glowing amber tavern bay windows
	st.fill_masonry_box(Vector3i(10, 0, 10), Vector3i(74, 28, 36), &"ashlar")
	# Warm glowing mullioned tavern windows (left & right of arched oak tavern doorway)
	for wx: int in [22, 60]:
		st.fill_box_g(Vector3i(wx - 6, 8, 34), Vector3i(wx + 6, 20, 36), &"window_warm", 0)
		st.fill_box_g(Vector3i(wx, 8, 34), Vector3i(wx, 20, 36), &"doak", 0)
		st.fill_box_g(Vector3i(wx - 6, 14, 34), Vector3i(wx + 6, 14, 36), &"doak", 0)
		st.fill_box_g(Vector3i(wx - 7, 7, 35), Vector3i(wx + 7, 7, 37), &"oak", 0)
	# Arched timber-studded tavern doorway (x = 36..48, z = 34..37)
	st.fill_box_g(Vector3i(36, 0, 34), Vector3i(48, 22, 36), &"doak", 0)
	st.fill_box_g(Vector3i(38, 1, 35), Vector3i(46, 20, 36), &"oak", 1)
	st.fill_box_g(Vector3i(35, 0, 36), Vector3i(49, 23, 37), &"limestone", 1)
	st.fill_box_g(Vector3i(38, 1, 36), Vector3i(46, 20, 37), &"oak", 0)
	st.put_g(45, 11, 37, &"brass", 0)
	st.add_light(Vector3(st.wp(42, 16, 42)), &"LANTERN", 1.8, 16.0)

	# Jettied Upper Story (x=10..74, z=10..40, y=28..56) — ochre plaster with dark tarred oak half-timbering!
	st.fill_box_g(Vector3i(10, 28, 10), Vector3i(74, 56, 39), &"plaster", 0)
	# Heavy jettied oak joist brackets supporting overhang at z = 37..40 (100% 6-connected!)
	for jx in range(12, 74, 8):
		st.fill_box_g(Vector3i(jx, 26, 36), Vector3i(jx + 1, 28, 39), &"doak", 0)
		st.fill_box_g(Vector3i(jx, 28, 39), Vector3i(jx + 1, 56, 40), &"doak", 0)
	st.fill_box_g(Vector3i(10, 28, 39), Vector3i(74, 30, 40), &"doak", 0)
	st.fill_box_g(Vector3i(10, 42, 39), Vector3i(74, 43, 40), &"doak", 0)
	st.fill_box_g(Vector3i(10, 55, 39), Vector3i(74, 57, 40), &"doak", 0)
	# Upper leaded gable windows glowing warmly
	for ux: int in [26, 54]:
		st.fill_box_g(Vector3i(ux - 5, 34, 38), Vector3i(ux + 5, 48, 40), &"window_warm", 0)
		st.fill_box_g(Vector3i(ux, 34, 38), Vector3i(ux, 48, 40), &"doak", 0)
		st.fill_box_g(Vector3i(ux - 5, 41, 38), Vector3i(ux + 5, 41, 40), &"doak", 0)
	# Pitched clay peg-tile roof (y = 57..76)
	for step in range(16):
		var ry := 57 + step
		st.fill_box_g(Vector3i(8, ry, 10 + step), Vector3i(76, ry, 42 - step), &"roof_tile", posmod(step, 4))
	st.fill_box_g(Vector3i(8, 73, 25), Vector3i(76, 74, 27), &"dstone", 0)

	# Swinging Wrought-Iron Tavern Sign Bracket & Carved Wooden Tankard Signboard (z = 40..50, y = 30..36)
	st.fill_box_g(Vector3i(66, 36, 39), Vector3i(66, 37, 49), &"iron", 0)
	st.line6_g(Vector3i(66, 31, 39), Vector3i(66, 36, 45), &"iron", 1)
	st.fill_box_g(Vector3i(66, 35, 43), Vector3i(66, 35, 48), &"iron", 2)
	st.fill_box_g(Vector3i(65, 27, 42), Vector3i(67, 34, 49), &"oak", 0)
	st.fill_box_g(Vector3i(64, 29, 44), Vector3i(68, 32, 47), &"brass", 0)  # golden tankard emblem

	# 2. Overturned Tavern Bench, Trestle Table & Brawl Debris on the Cobbled Lane (x=18..54, z=52..76)
	# Heavy oak tavern table (partially jostled)
	var tx := 28
	var tz := 58
	st.fill_box_g(Vector3i(tx - 8, 0, tz - 3), Vector3i(tx - 6, 10, tz + 3), &"doak", 0)
	st.fill_box_g(Vector3i(tx + 6, 0, tz - 3), Vector3i(tx + 8, 10, tz + 3), &"doak", 0)
	st.fill_box_g(Vector3i(tx - 11, 10, tz - 5), Vector3i(tx + 11, 11, tz + 5), &"warm_timber", 0)
	# Pewter tankards & wax-dripping candle stub on table
	st.fill_box_g(Vector3i(tx - 6, 12, tz - 2), Vector3i(tx - 5, 14, tz - 1), &"silver", 1)
	st.fill_box_g(Vector3i(tx + 4, 12, tz + 1), Vector3i(tx + 5, 14, tz + 2), &"bronze", 0)
	# Overturned Wooden Bench lying diagonally across the cobbles in front of table!
	# Grounded backrest/seat edge resting directly on cobbles y = 0..4, legs sticking out diagonally (100% 6-connected!)
	for bi in range(18):
		var bx := 26 + bi
		var bz := 70 + (bi / 3)
		st.fill_box_g(Vector3i(bx, 0, bz), Vector3i(bx, 4, bz + 1), &"oak", 0)
		st.put_g(bx, 2, bz + 2, &"plank", 1)
		if bi == 3 or bi == 14:
			st.line6_g(Vector3i(bx, 2, bz + 1), Vector3i(bx, 7, bz + 5), &"doak", 0)
			st.line6_g(Vector3i(bx, 0, bz + 1), Vector3i(bx, 3, bz + 5), &"doak", 0)
	# Spilled wine jug, tumbled wooden stool & scattered parchment theses on the cobbles!
	st.fill_box_g(Vector3i(48, 0, 66), Vector3i(50, 2, 69), &"roof_tile", 1)
	st.fill_box_g(Vector3i(51, 0, 67), Vector3i(54, 0, 70), &"jar_ruby", 0)  # spilled claret pool!
	st.fill_box_g(Vector3i(18, 0, 72), Vector3i(22, 1, 75), &"parchment", 0)
	st.put_g(20, 1, 73, &"wax_seal", 0)

	# 3. Glowing Wrought-Iron Street Lantern Post (Center-Right Lane, x = 76, z = 54)
	var lx_p := 76
	var lz_p := 54
	st.fill_box_g(Vector3i(lx_p - 2, 0, lz_p - 2), Vector3i(lx_p + 2, 4, lz_p + 2), &"limestone", 1)
	st.fill_box_g(Vector3i(lx_p - 1, 5, lz_p - 1), Vector3i(lx_p + 1, 8, lz_p + 1), &"iron", 2)
	st.fill_box_g(Vector3i(lx_p, 8, lz_p), Vector3i(lx_p, 40, lz_p), &"iron", 0)
	# Curved wrought-iron lantern arm & glowing amber glass lantern housing!
	st.fill_box_g(Vector3i(lx_p - 6, 39, lz_p), Vector3i(lx_p, 40, lz_p), &"iron", 0)
	st.line6_g(Vector3i(lx_p, 35, lz_p), Vector3i(lx_p - 4, 39, lz_p), &"iron", 1)
	st.fill_box_g(Vector3i(lx_p - 8, 36, lz_p - 2), Vector3i(lx_p - 4, 38, lz_p + 2), &"iron", 0)
	st.fill_box_g(Vector3i(lx_p - 7, 31, lz_p - 1), Vector3i(lx_p - 5, 35, lz_p + 1), &"lantern_glow", 0)
	st.fill_box_g(Vector3i(lx_p - 8, 30, lz_p - 2), Vector3i(lx_p - 4, 30, lz_p + 2), &"iron", 1)
	st.add_light(Vector3(st.wp(lx_p - 6, 33, lz_p)), &"LANTERN", 2.8, 22.0)

	# 4. Proctor's Watch Booth & Gleaming Silver-Headed Watch-Staff (Right Side, x = 86..114, z = 18..48)
	# Stone-and-oak University Proctor's sentry portico with college crest shield!
	st.fill_masonry_box(Vector3i(88, 0, 18), Vector3i(114, 34, 22), &"limestone")
	st.fill_box_g(Vector3i(88, 0, 22), Vector3i(91, 34, 42), &"oak", 0)
	st.fill_box_g(Vector3i(111, 0, 22), Vector3i(114, 34, 42), &"oak", 0)
	st.fill_box_g(Vector3i(86, 34, 16), Vector3i(116, 37, 44), &"slate", 0)
	st.fill_box_g(Vector3i(89, 38, 19), Vector3i(113, 41, 41), &"slate", 1)
	st.fill_box_g(Vector3i(92, 42, 22), Vector3i(110, 44, 38), &"slate", 2)
	_stamp_heraldic_shield_z(st, 101, 24, 23, arms, 5)
	# Proctor's bench, brass curfew handbell & **Silver-Headed Proctor's Watch-Staff (Bedel's Mace)**!
	st.fill_box_g(Vector3i(94, 0, 26), Vector3i(108, 10, 32), &"doak", 0)
	st.fill_box_g(Vector3i(93, 11, 25), Vector3i(109, 12, 33), &"warm_timber", 0)
	# Brass curfew bell on counter
	st.fill_box_g(Vector3i(104, 13, 28), Vector3i(106, 15, 30), &"brass", 0)
	st.put_g(105, 16, 29, &"doak", 0)
	# Gleaming Silver-Headed Proctor's Watch-Staff resting upright in iron rack at front-left pillar (x=90, z=43)!
	st.fill_box_g(Vector3i(89, 0, 42), Vector3i(91, 2, 44), &"iron", 1)
	st.fill_box_g(Vector3i(90, 2, 43), Vector3i(90, 24, 43), &"doak", 0)   # ebony/dark-oak staff shaft
	st.fill_box_g(Vector3i(89, 25, 42), Vector3i(91, 29, 44), &"silver", 0) # sculpted silver mace head!
	st.fill_box_g(Vector3i(89, 30, 42), Vector3i(91, 31, 44), &"gold", 0)   # gilded royal crown finial!
	st.put_g(90, 32, 43, &"gold", 3)

	# 5. Night-Curfew Notice Board (Right Foreground, x = 84..112, z = 64..74)
	var nbx := 98
	var nbz := 68
	# Twin grounded carved oak posts + pitched protective timber shingle hood
	st.fill_box_g(Vector3i(nbx - 13, 0, nbz - 1), Vector3i(nbx - 11, 30, nbz + 1), &"doak", 0)
	st.fill_box_g(Vector3i(nbx + 11, 0, nbz - 1), Vector3i(nbx + 13, 30, nbz + 1), &"doak", 0)
	# Oak notice backing board (y = 10..28)
	st.fill_box_g(Vector3i(nbx - 11, 10, nbz), Vector3i(nbx + 11, 28, nbz + 1), &"oak", 1)
	# Protective slate gable hood atop board (y = 29..34)
	for step in range(4):
		st.fill_box_g(Vector3i(nbx - 14, 29 + step, nbz - 4 + step), Vector3i(nbx + 14, 29 + step, nbz + 5 - step), &"slate", posmod(step, 3))
	# Three pinned vellum curfew & Chancellor's Jurisdiction decrees with crimson wax seals!
	for p_off: int in [-7, 0, 7]:
		st.fill_box_g(Vector3i(nbx + p_off - 2, 13, nbz + 2), Vector3i(nbx + p_off + 2, 25, nbz + 2), &"parchment", 0)
		st.fill_box_g(Vector3i(nbx + p_off - 1, 22, nbz + 2), Vector3i(nbx + p_off + 1, 22, nbz + 2), &"ink_sepia", 0)
		st.fill_box_g(Vector3i(nbx + p_off - 1, 19, nbz + 2), Vector3i(nbx + p_off + 1, 19, nbz + 2), &"ink_sepia", 0)
		st.fill_box_g(Vector3i(nbx + p_off - 1, 16, nbz + 2), Vector3i(nbx + p_off, 16, nbz + 2), &"ink_sepia", 0)
		st.put_g(nbx + p_off, 14, nbz + 2, &"wax_seal", 0)
	# Hooded brass sconce lantern atop the curfew board illuminating the decrees!
	st.fill_box_g(Vector3i(nbx - 1, 28, nbz + 2), Vector3i(nbx + 1, 28, nbz + 3), &"brass", 0)
	st.put_g(nbx, 27, nbz + 3, &"lantern_glow", 0)
	st.add_light(Vector3(st.wp(nbx, 25, nbz + 6)), &"LANTERN", 1.7, 14.0)

	st.door_world_pos = st.wp(cx, 0, lot.z - 8)
	st.walk_start_world = st.wp(cx, 0, lot.z - 4)
	st.walk_target_world = st.wp(42, 0, 52)
	st.anchors["tavern_door"] = st.wp(42, 0, 40)
	st.anchors["overturned_bench"] = st.wp(35, 2, 72)
	st.anchors["street_lantern"] = st.wp(lx_p - 6, 33, lz_p)
	st.anchors["proctors_staff"] = st.wp(90, 26, 43)
	st.anchors["curfew_notice_board"] = st.wp(nbx, 19, nbz + 2)


# ===================================================================== 4-Way Cardinal Facing Transform & SHA-256 Hash

static func _rot_local_pt(p: Vector3i, canon_lot: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(0, 0, 1):
		return p
	if facing == Vector3i(1, 0, 0):
		return Vector3i(p.z, p.y, canon_lot.x - 1 - p.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(canon_lot.x - 1 - p.x, p.y, canon_lot.z - 1 - p.z)
	return Vector3i(canon_lot.z - 1 - p.z, p.y, p.x)


static func _rot_world_pt(wp_v: Vector3i, s_origin: Vector3i, canon_lot: Vector3i, d_origin: Vector3i, facing: Vector3i) -> Vector3i:
	return d_origin + _rot_local_pt(wp_v - s_origin, canon_lot, facing)


static func _rot_dir(d: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(0, 0, 1):
		return d
	if facing == Vector3i(1, 0, 0):
		return Vector3i(d.z, d.y, -d.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(-d.x, d.y, -d.z)
	return Vector3i(-d.z, d.y, d.x)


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
	var dsz := dst.get_size()
	var sdata := src.get_data()
	var ssx := ssz.x
	var sszz := ssz.z

	for ly in range(-GROUND_PAD_DEPTH, canon_lot.y):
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

	var new_anchors := {}
	for ak in res["anchors"]:
		var av: Variant = res["anchors"][ak]
		if av is Vector3i:
			new_anchors[ak] = _rot_world_pt(av, s_origin, canon_lot, d_origin, facing)
		else:
			new_anchors[ak] = av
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
		"facing": [res["door_facing"].x, res["door_facing"].y, res["door_facing"].z],
		"door": [res["door_world_pos"].x, res["door_world_pos"].y, res["door_world_pos"].z],
	}
	ctx.update(RealmRng.canonical_json(meta).to_utf8_buffer())
	return ctx.finish().hex_encode()


# ===================================================================== Internal Build State

class _UnivBuildState:
	var vol: VoxelVolume
	var pal: VoxelPalette
	var plan: Dictionary
	var origin: Vector3i
	var lot: Vector3i

	var door_world_pos: Vector3i
	var door_facing := Vector3i(0, 0, 1)
	var walk_start_world: Vector3i
	var walk_target_world: Vector3i
	var anchors := {}
	var lights: Array = []

	func _init(v: VoxelVolume, p: VoxelPalette, pl: Dictionary, o: Vector3i, ls: Vector3i) -> void:
		vol = v
		pal = p
		plan = pl
		origin = o
		lot = ls
		door_world_pos = o + Vector3i(ls.x / 2, 0, ls.z - 8)
		walk_start_world = o + Vector3i(ls.x / 2, 0, ls.z - 10)
		walk_target_world = o + Vector3i(ls.x / 2, 0, ls.z / 2)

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
		var g: StringName = group if pal.groups.has(group) else &"limestone"
		var p := wp(lx, ly, lz)
		var arr: Array = pal.groups[g]
		var id: int = int(arr[clampi(idx, 0, arr.size() - 1)]) if idx >= 0 else pal.pick(g, p.x, p.y, p.z)
		put_w(p, id)

	func put_ashlar(lx: int, ly: int, lz: int, group := &"limestone") -> void:
		var p := wp(lx, ly, lz)
		put_w(p, Masonry.ashlar(pal, p.x, p.y, p.z, group))

	func fill_box_g(a: Vector3i, b: Vector3i, group: StringName, idx := -1) -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					put_g(x, y, z, group, idx)

	func fill_masonry_box(a: Vector3i, b: Vector3i, group := &"limestone") -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					put_ashlar(x, y, z, group)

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

	func fill_ground_pad(surface_group := &"limestone", sub_group := &"drock") -> void:
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"limestone"
		var sub_g: StringName = sub_group if pal.groups.has(sub_group) else &"drock"
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if ly == -1:
						var p := wp(lx, ly, lz)
						put_w(p, pal.ppick(top_g, p.x, p.y, p.z, 6.0))
					else:
						put_g(lx, ly, lz, sub_g, 0)

	func add_light(world_pos: Vector3, kind := &"CANDLE", energy := 2.0, rng := 14.0) -> void:
		lights.append({"pos": world_pos, "kind": kind, "energy": energy, "range": rng})

	func finalize() -> Dictionary:
		var res := {
			"ok": true,
			"diorama_id": plan["diorama_id"],
			"assembly_id": plan["diorama_id"],
			"seed": int(plan["seed"]),
			"volume": vol,
			"palette": pal,
			"palette_size": maxi(0, (pal.get("_entries") as Array).size() - 1),
			"palette_audit": UniversityVoxelBuilder.audit_palette(pal),
			"arms": (plan.get("arms", {}) as Dictionary).duplicate(true),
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
		res["hash"] = UniversityVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
