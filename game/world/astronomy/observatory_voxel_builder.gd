class_name ObservatoryVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Procedural Astronomy Observatories, Armillary Plinths,
## Megalith Solstice Circles & Blood Moon Omen Altars (`game/world/astronomy/`).
##
## Exact 4 astronomical voxel dioramas (1/16 m voxel scale, 4-way cardinal facing):
##   1. `stone_observatory_rotunda` — Octagonal ashlar scholar's tower with open-slit patinated
##                                    copper dome, angled brass transit telescope, celestial star
##                                    globe, arched glowing lancets & warm scholar's lantern desk.
##   2. `brass_armillary_sphere`    — Monumental gilded concentric zodiac rings & inclined polar
##                                    axis on a carved marble astronomical plinth with inlaid
##                                    lapis frieze & 8-point brass horizon compass terrace.
##   3. `megalith_solstice_circle`  — Mossy standing granite solstice trilithons & rune-carved
##                                    menhirs aligned to a central bronze gnomon sundial and
##                                    glowing celestial sightline alignment channel.
##   4. `blood_moon_omen_altar`     — Dark slate & basalt cliffside watch-cairn bathed in crimson
##                                    lunar glow with wrought-iron astrolabe tripod, eclipse
##                                    scrying basin, phase stelae & blazing iron warning beacon.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/light/facing transforms & 4/4 hashes
##   - Compact 8-bit `VoxelPalette` strictly < 255 entries (`~148`)
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, STYLE_RULES §3.4)
##   - 100% deterministic via `RealmRng` & `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons).

const ALL_DIORAMAS: Array[StringName] = [
	&"stone_observatory_rotunda",
	&"brass_armillary_sphere",
	&"megalith_solstice_circle",
	&"blood_moon_omen_altar",
]

const LOT_SIZES := {
	&"stone_observatory_rotunda": Vector3i(124, 92, 120),
	&"brass_armillary_sphere":    Vector3i(112, 88, 112),
	&"megalith_solstice_circle":  Vector3i(128, 76, 128),
	&"blood_moon_omen_altar":     Vector3i(116, 86, 116),
}

const DEFAULT_BIOME := {
	&"stone_observatory_rotunda": &"temperate_meadow",
	&"brass_armillary_sphere":    &"karst",
	&"megalith_solstice_circle":  &"highland_moor",
	&"blood_moon_omen_altar":     &"coastal_cliffs",
}

const GROUND_PAD_DEPTH := 10
const LIGHT_DIR := Vector3(-0.34, 0.74, 0.58)

const CLOTH_GROUPS: Array[StringName] = [
	&"parchment",
	&"indigo_cloth",
	&"crimson_cloth",
	&"book",
]

## Curated astronomical palette (~148 entries, strictly < 255; lit -> shadowed ordering for form shading).
const _ASTRO_PALETTE_GROUPS := [
	# Masonry, marble, slate & basalt
	[&"ashlar",       ["#a69d8f", "#92897b", "#7d7569", "#b6ada0"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"dstone",       ["#66615b", "#54504b", "#433f3b", "#78726b"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"stone",        ["#868076", "#746e66", "#625d56", "#969086"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"cobble",       ["#7c776e", "#6b665f", "#5b5751", "#8c877d"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"mortar",       ["#3a3733", "#2b2926"],                       0.0, false, VoxelPalette.Surface.STONE],
	[&"marble",       ["#f0ece2", "#ded8cb", "#c8c0b2", "#b0a798"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"marble_vein",  ["#a8abb2", "#8e929b", "#757983"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"granite",      ["#7c7d82", "#686a70", "#55575d", "#8e9096"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"slate",        ["#484f5c", "#3a404c", "#2d323c", "#58606f"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"basalt",       ["#2a2c34", "#20222a", "#17181f", "#363944"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"obsidian",     ["#181a24", "#222534", "#2e3246", "#11121a"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"dflag",        ["#3a3e48", "#2f333c", "#474c58", "#252830"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"drock",        ["#26282e", "#1e2026", "#31343c"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"dcobble",      ["#4a4d54", "#3d4047", "#585b64", "#30333a"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"lapis",        ["#284ea0", "#1e3c80", "#142a5c", "#3c68c2"], 0.0, false, VoxelPalette.Surface.STONE],

	# Terrain, highland turf, moss & timber
	[&"grass",        ["#527430", "#466428", "#608438", "#3a5422"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"heather",      ["#6d5a76", "#584861", "#48603a", "#7f688a"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"moss",         ["#3d6c2c", "#4e8238", "#2e5420", "#5e9444"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"path",         ["#8c7a60", "#7c6b52", "#9a886d"],            0.0, false, VoxelPalette.Surface.SOIL],
	[&"dirt",         ["#5c432c", "#4c3723", "#6b4f34"],            0.0, false, VoxelPalette.Surface.SOIL],
	[&"oak",          ["#6e4d30", "#5a3e26", "#462f1c", "#7e5a39"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"doak",         ["#442f1e", "#342316", "#261910"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"plank",        ["#855e3b", "#724e30", "#956b44"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"deadwood",     ["#504842", "#3e3733", "#635a52"],            0.0, false, VoxelPalette.Surface.WOOD],

	# Astronomical Metals (Copper, Patina Verdigris, Brass, Gold, Iron, Silver)
	[&"copper",       ["#c47044", "#a45832", "#7e4022", "#dc8858"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"verdigris",    ["#4d9684", "#3b7c6d", "#2c6155", "#64b09c"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",        ["#e0b24c", "#bd8f32", "#916b20", "#f4ca6c"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"gold",         ["#ffeb84", "#f0c642", "#c89c22", "#967012"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"iron",         ["#585e68", "#444952", "#31353c", "#6c737f"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"moon_silver",  ["#e4edf8", "#c2d0e2", "#96a6bc", "#6e7e94"], 0.0, false, VoxelPalette.Surface.METAL],

	# Matte Non-Swaying Scholar Cloth, Star Charts & Tomes (STRICT STYLE_RULES §3.4)
	[&"parchment",    ["#eee4c8", "#dacca6", "#c2b28a"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"indigo_cloth", ["#263864", "#1c2a4d", "#344c84"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"crimson_cloth",["#8c222a", "#6c1820", "#ac323a"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"book",         ["#6e2620", "#224634", "#283462", "#785424"], 0.0, false, VoxelPalette.Surface.CLOTH],

	# Optical Glass, Scrying Water & Emissive Celestial Accents (glow = true ONLY on light cores)
	[&"lens",         ["#8ee6ff", "#ccf5ff", "#48bfe6"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"pane",         ["#ffd98a", "#ffbe58", "#ffecc0"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"lamp",         ["#ffeb98", "#ffc456"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"star_gold",    ["#fff2a6", "#ffd452", "#e8a828"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"star_rune",    ["#96e6ff", "#d8f8ff", "#5cc2ee"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"blood_pool",   ["#8a1222", "#b81c30", "#5c0814"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"blood_glow",   ["#ff3844", "#ff7266", "#cc1428"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"crimson_ember",["#ff4e2a", "#ff8e38", "#c81c18"],            0.0, true,  VoxelPalette.Surface.MATTE],
	[&"ember",        ["#ff9e34", "#ff6218", "#d02e0c"],            0.0, true,  VoxelPalette.Surface.MATTE],
	[&"hot",          ["#fff09a", "#ffae36", "#ff5e18"],            0.0, true,  VoxelPalette.Surface.MATTE],
]


static func canonical_diorama_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_DIORAMAS:
		return sn
	match s:
		"observatory", "rotunda", "observatory_rotunda", "stone_observatory":
			return &"stone_observatory_rotunda"
		"armillary", "armillary_sphere", "zodiac_sphere":
			return &"brass_armillary_sphere"
		"solstice", "solstice_circle", "megalith", "standing_stones":
			return &"megalith_solstice_circle"
		"blood_moon", "omen_altar", "blood_moon_altar", "watch_cairn":
			return &"blood_moon_omen_altar"
	return &"stone_observatory_rotunda"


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


## Builds a compact deterministic 8-bit `VoxelPalette` strictly < 255 entries (~148).
static func observatory_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var pal := VoxelPalette.new(&"empty")
	pal._kit = StringName("astronomy_" + String(valid_b))
	for row: Array in _ASTRO_PALETTE_GROUPS:
		pal.register_group(row[0] as StringName, row[1] as Array, float(row[2]), bool(row[3]), int(row[4]))

	if valid_b == &"highland_moor":
		pal._tint_group(&"grass", ["#4b6630", "#3e5626", "#587638", "#324720"])
	elif valid_b == &"coastal_cliffs":
		pal._tint_group(&"slate", ["#3f4858", "#323a48", "#262c38", "#505a6c"])
	elif valid_b == &"karst":
		pal._tint_group(&"ashlar", ["#b4aa9a", "#a09686", "#8c8274", "#c4bab0"])

	return {
		"biome": valid_b,
		"culture": M4BiomeData.resolve_culture_id(culture, valid_b),
		"data_dir": data_dir,
		"palette": pal,
	}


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
		"ok": pal_count < 255 and sway_bad == 0 and glow_bad == 0 and surf_bad == 0,
		"palette_size": pal_count,
		"cloth_ids": cloth_ids,
		"sway_violations": sway_bad,
		"glow_violations": glow_bad,
		"surface_violations": surf_bad,
	}


## Pure deterministic planner for all 4 astronomical voxel dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var did := canonical_diorama_id(spec.get("diorama_id", spec.get("assembly_id", spec.get("kind", spec.get("id", &"stone_observatory_rotunda")))))
	var def_biome: StringName = DEFAULT_BIOME.get(did, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 4201))), 4201)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(did, Vector3i(116, 86, 116))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	return {
		"version": 1,
		"diorama_id": did,
		"assembly_id": did,
		"biome": biome,
		"seed": p_seed,
		"facing": facing,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"data_dir": str(ctx.get("data_dir", "")),
	}


## Builds the planned astronomical diorama into `world` anchored at `origin` (NW corner, origin.y = ground level).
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
	var prof := observatory_profile(biome, &"", str(norm.get("data_dir", "")))
	var pal: VoxelPalette = prof["palette"]
	pal.apply_to(world)

	var facing: Vector3i = _quantize_facing(norm.get("facing", Vector3i(0, 0, 1)))
	var canon_lot: Vector3i = norm.get("canon_lot_size", LOT_SIZES[did])
	var dest_lot: Vector3i = norm.get("lot_size", Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot)

	# Clear above-ground volume strictly inside destination lot
	var cx0 := clampi(origin.x, 0, vsz.x - 1)
	var cy0 := clampi(origin.y, 0, vsz.y - 1)
	var cz0 := clampi(origin.z, 0, vsz.z - 1)
	var cx1 := clampi(origin.x + dest_lot.x - 1, 0, vsz.x - 1)
	var cy1 := clampi(origin.y + dest_lot.y - 1, 0, vsz.y - 1)
	var cz1 := clampi(origin.z + dest_lot.z - 1, 0, vsz.z - 1)
	if cx0 <= cx1 and cy0 <= cy1 and cz0 <= cz1:
		world.fill_box(Vector3i(cx0, cy0, cz0), Vector3i(cx1, cy1, cz1), 0)

	if facing == Vector3i(0, 0, 1):
		var st := _AstroBuildState.new(world, pal, prof, norm, origin, canon_lot)
		_dispatch_diorama(did, st)
		return st.finalize()

	var pad := 10
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 8, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _AstroBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot)
	_dispatch_diorama(did, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_diorama(did: StringName, st: _AstroBuildState) -> void:
	match did:
		&"stone_observatory_rotunda":
			_build_stone_observatory_rotunda(st)
		&"brass_armillary_sphere":
			_build_brass_armillary_sphere(st)
		&"megalith_solstice_circle":
			_build_megalith_solstice_circle(st)
		&"blood_moon_omen_altar":
			_build_blood_moon_omen_altar(st)


# ===================================================================== 1. stone_observatory_rotunda

static func _build_stone_observatory_rotunda(st: _AstroBuildState) -> void:
	var cx := 62
	var cz := 54
	var seed_v := int(st.plan["seed"])

	# Grounded twilight terrace pad: grass perimeter + circular cobbled courtyard + stone path (+Z)
	st.fill_ground_pad(&"grass", &"drock")
	for lz in range(2, st.lot.z - 2):
		for lx in range(2, st.lot.x - 2):
			var d := Vector2(float(lx - cx), float(lz - cz)).length()
			var on_front_path := absi(lx - cx) <= 13 and lz >= cz + 20 and lz <= st.lot.z - 5
			if d <= 44.0 or on_front_path:
				if posmod(lx, 6) == 0 or posmod(lz, 6) == 0:
					st.put_g(lx, -1, lz, &"mortar", 0)
				else:
					var gi := posmod((lx / 6) + (lz / 6) + (seed_v & 3), 4)
					st.put_g(lx, -1, lz, &"cobble", gi)
				# Subtle brass compass ring inlaid into courtyard cobbles
				if d >= 38.0 and d <= 40.2 and not on_front_path:
					st.put_g(lx, -1, lz, &"brass", 1)
			else:
				var n := VoxelVolume.hash3(lx + seed_v, 3, lz)
				if n < 0.22:
					st.put_g(lx, -1, lz, &"heather", posmod(lx + lz, 4))
				elif n < 0.42:
					st.put_g(lx, -1, lz, &"moss", posmod(lx + lz, 4))

	# Stepped octagonal scholar's plinth (y = 0..5)
	for step in 3:
		var r_oct := 34 - step * 3
		var y0 := step * 2
		var y1 := y0 + 1
		for lz in range(cz - r_oct, cz + r_oct + 1):
			for lx in range(cx - r_oct, cx + r_oct + 1):
				if _in_octagon(lx - cx, lz - cz, r_oct):
					for ly in range(y0, y1 + 1):
						if ly == y1 and not _in_octagon(lx - cx, lz - cz, r_oct - 2):
							st.put_g(lx, ly, lz, &"dstone", 0)
						else:
							st.put_ashlar(lx, ly, lz, &"ashlar")

	# Broad stone entrance steps on +Z front leading to arched scholar doorway
	for s_i in 3:
		var sy0 := s_i * 2
		var sz_end := cz + 38 - s_i * 3
		st.fill_masonry_box(Vector3i(cx - 10 + s_i, sy0, cz + 26), Vector3i(cx + 10 - s_i, sy0 + 1, sz_end), &"ashlar")

	# Octagonal ashlar tower drum (y = 6..43, outer radius 26, hollow interior r <= 20)
	var drum_r := 26
	var inner_r := 20
	for ly in range(6, 44):
		var is_belt := (ly == 19 or ly == 20 or ly == 35 or ly == 36 or ly == 42 or ly == 43)
		for lz in range(cz - drum_r - 2, cz + drum_r + 3):
			for lx in range(cx - drum_r - 2, cx + drum_r + 3):
				var dx := lx - cx
				var dz := lz - cz
				var in_outer := _in_octagon(dx, dz, drum_r + (1 if is_belt else 0))
				if not in_outer:
					continue
				var in_inner := _in_octagon(dx, dz, inner_r)
				if in_inner and ly < 42:
					continue
				if ly == 42 or ly == 43:
					# Solid upper observation floor slab (with stairwell & pier support)
					if in_inner:
						st.put_g(lx, ly, lz, &"dflag" if ly == 43 else &"dstone", posmod(lx + lz, 3))
					else:
						st.put_g(lx, ly, lz, &"dstone", 0)
				elif is_belt:
					st.put_g(lx, ly, lz, &"dstone", 0 if ly % 2 == 0 else 1)
				else:
					st.put_ashlar(lx, ly, lz, &"ashlar")

	# 8 dressed stone corner pilasters / buttresses around octagonal drum
	for k in 8:
		var ang := (float(k) + 0.5) * PI * 0.25
		var px := cx + roundi(cos(ang) * 26.5)
		var pz := cz + roundi(sin(ang) * 26.5)
		for ly in range(4, 46):
			var br := 2 if ly < 22 else 1
			for dz in range(-br, br + 1):
				for dx in range(-br, br + 1):
					st.put_g(px + dx, ly, pz + dz, &"dstone" if (ly % 4 == 0) else &"stone", posmod(ly + dx, 3))
		# Brass finial spire crowning each corner pier
		st.fill_box_g(Vector3i(px - 1, 46, pz - 1), Vector3i(px + 1, 47, pz + 1), &"dstone", 0)
		st.fill_box_g(Vector3i(px, 48, pz), Vector3i(px, 50, pz), &"brass", 0)
		st.put_g(px, 51, pz, &"gold", 0)

	# Arched oak studded front doorway (+Z face, z = cz + 21..27) + brass astrolabe tympanum
	for ly in range(6, 20):
		var half_w := 5 if ly < 15 else maxi(1, int(sqrt(maxf(0.0, 25.0 - float((ly - 14) * (ly - 14))))))
		for dx in range(-half_w - 2, half_w + 3):
			for dz in range(21, 28):
				if absi(dx) <= half_w:
					if dz == 24 or dz == 25:
						# Recessed dark oak door with iron studs & brass ring pull
						var is_stud := (ly == 9 or ly == 13) and (dx == -3 or dx == 0 or dx == 3)
						var is_pull := (ly == 11 and dx == 2)
						if is_pull:
							st.put_g(cx + dx, ly, cz + dz, &"gold", 0)
						elif is_stud:
							st.put_g(cx + dx, ly, cz + dz, &"iron", 1)
						else:
							st.put_g(cx + dx, ly, cz + dz, &"doak" if (dx % 2 == 0) else &"oak", 1)
					elif dz > 25:
						st.put_w(st.wp(cx + dx, ly, cz + dz), 0)
				else:
					# Carved stone voussoir surround
					if dz >= 24:
						st.put_g(cx + dx, ly, cz + dz, &"dstone" if ((ly + dx) % 2 == 0) else &"ashlar", 0)

	# Glowing lancet observatory windows on 7 non-door faces (upper + lower scholar tiers)
	var win_dirs: Array[Vector2] = [
		Vector2(1, 0), Vector2(-1, 0), Vector2(0, -1),
		Vector2(0.707, 0.707), Vector2(-0.707, 0.707),
		Vector2(0.707, -0.707), Vector2(-0.707, -0.707),
	]
	for w_i in win_dirs.size():
		var dir2: Vector2 = win_dirs[w_i]
		var perp := Vector2(-dir2.y, dir2.x)
		# Upper & lower tall arched glowing windows
		for tier_y: int in [23, 9]:
			if tier_y == 9 and w_i >= 3 and dir2.y > 0.0:
				continue
			var h_span := 10 if tier_y == 23 else 8
			for wy in range(tier_y, tier_y + h_span):
				var hw := 2 if wy < tier_y + h_span - 2 else 1
				for u in range(-hw, hw + 1):
					for rad_step in range(22, 27):
						var wx := cx + roundi(dir2.x * float(rad_step) + perp.x * float(u))
						var wz := cz + roundi(dir2.y * float(rad_step) + perp.y * float(u))
						if rad_step <= 24:
							var is_mullion := (u == 0 and (wy == tier_y + 3 or wy == tier_y + 6))
							st.put_g(wx, wy, wz, &"iron" if is_mullion else &"pane", 0 if (wy % 2 == 0) else 2)
						else:
							# Deep window reveal
							if absi(u) < hw or wy < tier_y + h_span - 1:
								st.put_w(st.wp(wx, wy, wz), 0)
				# Stone sill & lintel
				for u in range(-hw - 1, hw + 2):
					var sx := cx + roundi(dir2.x * 26.5 + perp.x * float(u))
					var sz := cz + roundi(dir2.y * 26.5 + perp.y * float(u))
					st.put_g(sx, tier_y - 1, sz, &"dstone", 0)
		# Front upper rose-oculus window above doorway (+Z)
	for dy in range(-5, 6):
		for dx in range(-5, 6):
			var dr2 := dx * dx + dy * dy
			if dr2 <= 25:
				for dz in range(22, 28):
					if dr2 <= 16 and dz <= 25:
						var is_spoke := (dx == 0 or dy == 0 or absi(dx) == absi(dy))
						st.put_g(cx + dx, 29 + dy, cz + dz, &"brass" if is_spoke else &"pane", 0 if dr2 < 6 else 1)
					elif dr2 <= 16 and dz > 25:
						st.put_w(st.wp(cx + dx, 29 + dy, cz + dz), 0)
					elif dr2 > 16 and dz >= 25:
						st.put_g(cx + dx, 29 + dy, cz + dz, &"brass" if dr2 <= 20 else &"dstone", 0)

	# Gallery parapet & toothed brass azimuth dome gear track (y = 44..48)
	for ly in range(44, 49):
		for lz in range(cz - 27, cz + 28):
			for lx in range(cx - 27, cx + 28):
				var r := Vector2(float(lx - cx), float(lz - cz)).length()
				if ly <= 45 and r >= 23.0 and r <= 27.0:
					st.put_g(lx, ly, lz, &"dstone", 0)
				elif ly >= 46 and ly <= 48 and r >= 23.2 and r <= 26.2:
					var tooth := (ly == 47) and (posmod(roundi(atan2(float(lz - cz), float(lx - cx)) * 20.0), 2) == 0)
					st.put_g(lx, ly, lz, &"gold" if tooth else &"brass", 1)

	# Hemispherical Open-Slit Patinated Copper & Verdigris Dome (center y=48, radius=25)
	# Slit opens boldly toward +Z & +Y so the giant Brass Transit Telescope projects out!
	var dome_cy := 48.0
	var dome_r := 25.0
	for ly in range(48, 76):
		var dy := float(ly) - dome_cy
		if dy > dome_r + 1.5:
			continue
		for lz in range(cz - 26, cz + 27):
			var dz := float(lz - cz)
			for lx in range(cx - 26, cx + 27):
				var dx := float(lx - cx)
				var dist := sqrt(dx * dx + dy * dy + dz * dz)
				if dist < dome_r - 2.6 or dist > dome_r + 0.6:
					continue
				# Open viewing slit facing +Z (+Y up to zenith + slight overhang beyond zenith)
				var in_slit := (absf(dx) <= 6.2 and dz >= -4.0 and dy >= 2.0)
				if in_slit:
					continue
				# Raised copper standing ribs along 12 meridians + shutter rail rims along slit edge
				var on_slit_rim := (absf(dx) > 6.2 and absf(dx) <= 8.6 and dz >= -5.5 and dy >= 1.5)
				var az := atan2(dz, dx)
				var on_rib := absf(fmod(az + PI, PI / 6.0) - (PI / 12.0)) < 0.08
				if on_slit_rim:
					st.put_g(lx, ly, lz, &"brass" if dist > dome_r - 1.0 else &"copper", 0)
				elif on_rib or ly == 49:
					st.put_g(lx, ly, lz, &"copper", 0 if dy > 10.0 else 1)
				else:
					# Rich patinated verdigris copper dome sheets with warm copper weathering
					var h_pat := VoxelVolume.hash3(lx / 2, ly / 2, lz / 2)
					if h_pat > 0.72:
						st.put_g(lx, ly, lz, &"copper", 1)
					else:
						var shade := 0 if (dy > 14.0 and dx < 4.0) else (1 if dy > 6.0 else 2)
						st.put_g(lx, ly, lz, &"verdigris", shade)

	# Heavy Equatorial Cast-Iron & Oak Pier inside Dome (grounded solidly onto y=43 observation deck)
	st.fill_box_g(Vector3i(cx - 5, 44, cz - 5), Vector3i(cx + 5, 50, cz + 5), &"dstone", 1)
	st.fill_box_g(Vector3i(cx - 4, 51, cz - 4), Vector3i(cx + 4, 56, cz + 4), &"iron", 1)
	# Twin brass equatorial fork arms rising to telescope trunnion at (cx, 62, cz)
	st.tube_g(Vector3(cx - 3.5, 55.0, cz), Vector3(cx - 5.0, 62.5, cz + 1.0), 1.6, 1.4, &"iron")
	st.tube_g(Vector3(cx + 3.5, 55.0, cz), Vector3(cx + 5.0, 62.5, cz + 1.0), 1.6, 1.4, &"iron")
	st.tube_g(Vector3(cx - 5.0, 62.5, cz + 1.0), Vector3(cx + 5.0, 62.5, cz + 1.0), 1.5, 1.5, &"brass")
	# Brass setting circle wheel on side of mount
	st.ring_g(Vector3(cx - 5.2, 62.5, cz + 1.0), Vector3(0.0, 1.0, 0.0), Vector3(0.0, 0.0, 1.0), 4.5, 0.9, &"gold")

	# Monumental Brass Transit Telescope projecting boldly up and out through the open dome slit (+Z, +Y)!
	var tele_tail := Vector3(float(cx), 55.0, float(cz) - 10.0)
	var tele_tip := Vector3(float(cx), 83.0, float(cz) + 27.0)
	# Main stepped optical barrel
	st.tube_g(tele_tail, tele_tip, 2.5, 3.6, &"brass")
	# Focusing eyepiece brass tube + iron counterweight rod at rear
	st.tube_g(tele_tail, Vector3(float(cx), 52.0, float(cz) - 14.0), 1.5, 1.1, &"gold")
	st.ell_g(Vector3(float(cx), 53.5, float(cz) - 11.5), Vector3(2.8, 2.2, 2.2), &"iron")
	# Raised burnished gold reinforcement bands along barrel + brass finder scope parallel above
	for band_t: float in [0.22, 0.50, 0.78, 0.96]:
		var bp := tele_tail.lerp(tele_tip, band_t)
		st.ell_g(bp, Vector3(4.1, 4.1, 4.1), &"gold")
	var find_a := tele_tail.lerp(tele_tip, 0.35) + Vector3(3.4, 3.4, 0.0)
	var find_b := tele_tail.lerp(tele_tip, 0.85) + Vector3(3.4, 3.4, 0.0)
	st.tube_g(find_a, find_b, 1.0, 1.2, &"copper")
	# Solid struts attaching finder scope to main tube (strictly 6-connected!)
	st.tube_g(tele_tail.lerp(tele_tip, 0.42), find_a.lerp(find_b, 0.15), 0.9, 0.9, &"brass")
	st.tube_g(tele_tail.lerp(tele_tip, 0.78), find_a.lerp(find_b, 0.85), 0.9, 0.9, &"brass")
	# Glowing azure-crystal objective lens set inside the front dew shield
	var lens_p := tele_tip + (tele_tip - tele_tail).normalized() * 0.4
	st.ell_g(lens_p, Vector3(2.8, 2.8, 2.8), &"lens")

	# Front Scholar's Observing Terrace (+Z, right & left of steps): Warm Lantern Desk + Star Globe!
	# Right-side oak scholar's chart desk (lx = cx + 15..29, lz = cz + 29..41)
	var dx0 := cx + 15
	var dz0 := cz + 30
	# Desk legs + cross-stretchers grounded on courtyard y=0
	for lx_leg: int in [dx0, dx0 + 13]:
		for lz_leg: int in [dz0, dz0 + 9]:
			st.fill_box_g(Vector3i(lx_leg, 0, lz_leg), Vector3i(lx_leg + 1, 7, lz_leg + 1), &"doak", 0)
	st.fill_box_g(Vector3i(dx0, 2, dz0), Vector3i(dx0 + 14, 2, dz0 + 1), &"doak", 1)
	st.fill_box_g(Vector3i(dx0, 7, dz0), Vector3i(dx0 + 14, 8, dz0 + 10), &"oak", 0)
	# Unrolled parchment star chart with lapis star dots & gold dividers
	st.fill_box_g(Vector3i(dx0 + 2, 9, dz0 + 2), Vector3i(dx0 + 10, 9, dz0 + 8), &"parchment", 0)
	st.put_g(dx0 + 4, 9, dz0 + 4, &"lapis", 0)
	st.put_g(dx0 + 6, 9, dz0 + 3, &"gold", 0)
	st.put_g(dx0 + 8, 9, dz0 + 6, &"lapis", 0)
	st.put_g(dx0 + 5, 9, dz0 + 7, &"gold", 0)
	# Warm glowing brass scholar's desk lantern
	st.fill_box_g(Vector3i(dx0 + 11, 9, dz0 + 2), Vector3i(dx0 + 13, 9, dz0 + 4), &"brass", 1)
	st.fill_box_g(Vector3i(dx0 + 12, 10, dz0 + 3), Vector3i(dx0 + 12, 12, dz0 + 3), &"lamp", 0)
	st.fill_box_g(Vector3i(dx0 + 11, 13, dz0 + 2), Vector3i(dx0 + 13, 13, dz0 + 4), &"brass", 0)
	st.put_g(dx0 + 12, 14, dz0 + 3, &"gold", 0)
	# Stacked leather-bound ephemeris books on desk corner
	st.fill_box_g(Vector3i(dx0 + 1, 9, dz0 + 6), Vector3i(dx0 + 4, 10, dz0 + 9), &"book", 0)
	st.fill_box_g(Vector3i(dx0 + 1, 11, dz0 + 7), Vector3i(dx0 + 3, 12, dz0 + 9), &"book", 2)

	# Left-side Celestial Star Globe on carved brass-and-oak tripod stand (lx = cx - 22, lz = cz + 35)
	var gx := cx - 22
	var gz := cz + 35
	st.fill_box_g(Vector3i(gx - 4, 0, gz - 4), Vector3i(gx + 4, 1, gz + 4), &"dstone", 0)
	st.tube_g(Vector3(gx - 3, 1, gz - 3), Vector3(gx, 9, gz), 1.0, 0.9, &"doak")
	st.tube_g(Vector3(gx + 3, 1, gz - 3), Vector3(gx, 9, gz), 1.0, 0.9, &"doak")
	st.tube_g(Vector3(gx, 1, gz + 4), Vector3(gx, 9, gz), 1.0, 0.9, &"doak")
	st.fill_box_g(Vector3i(gx - 1, 8, gz - 1), Vector3i(gx + 1, 12, gz + 1), &"brass", 1)
	st.ell_g(Vector3(gx, 16, gz), Vector3(4.8, 4.8, 4.8), &"lapis")
	st.ring_g(Vector3(gx, 16, gz), Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0), 5.6, 0.9, &"brass")
	st.ring_g(Vector3(gx, 16, gz), Vector3(0.0, 1.0, 0.0), Vector3(0.0, 0.0, 1.0), 5.6, 0.9, &"gold")
	# Golden star studs pinned onto globe surface (strictly embedded in globe radius 4.8)
	st.put_g(gx + 3, 18, gz + 2, &"star_gold", 0)
	st.put_g(gx - 2, 17, gz + 3, &"star_gold", 0)
	st.put_g(gx + 1, 19, gz + 3, &"star_gold", 0)

	# Two flanking iron courtyard lantern bollards guarding front approach
	for side_x: int in [cx - 14, cx + 14]:
		var bz := cz + 46
		st.fill_box_g(Vector3i(side_x - 2, 0, bz - 2), Vector3i(side_x + 2, 2, bz + 2), &"dstone", 0)
		st.fill_box_g(Vector3i(side_x - 1, 3, bz - 1), Vector3i(side_x + 1, 14, bz + 1), &"iron", 1)
		st.fill_box_g(Vector3i(side_x - 1, 15, bz - 1), Vector3i(side_x + 1, 18, bz + 1), &"lamp", 0)
		st.fill_box_g(Vector3i(side_x - 2, 19, bz - 2), Vector3i(side_x + 2, 20, bz + 2), &"iron", 0)
		st.put_g(side_x, 21, bz, &"gold", 0)

	st.door_world_pos = st.wp(cx, 6, cz + 27)
	st.walk_start_world = st.wp(cx, 0, st.lot.z - 8)
	st.walk_target_world = st.wp(cx, 6, cz + 30)
	st.anchors["telescope_tip"] = st.wp(roundi(tele_tip.x), roundi(tele_tip.y), roundi(tele_tip.z))
	st.anchors["scholar_desk"] = st.wp(dx0 + 7, 9, dz0 + 5)
	st.anchors["star_globe"] = st.wp(gx, 16, gz)
	st.add_light(Vector3(st.wp(dx0 + 12, 12, dz0 + 3)) + Vector3(0.5, 0.5, 0.5), &"WARM", 2.2, 10.0)
	st.add_light(Vector3(st.wp(cx, 29, cz + 30)) + Vector3(0.5, 0.5, 0.5), &"WARM", 2.0, 12.0)
	st.add_light(Vector3(st.wp(cx - 14, 17, cz + 46)) + Vector3(0.5, 0.5, 0.5), &"WARM", 1.8, 9.0)
	st.add_light(Vector3(st.wp(cx + 14, 17, cz + 46)) + Vector3(0.5, 0.5, 0.5), &"WARM", 1.8, 9.0)
	st.add_light(Vector3(st.wp(roundi(tele_tip.x), roundi(tele_tip.y), roundi(tele_tip.z))) + Vector3(0.5, 0.5, 0.5), &"STAR", 1.6, 8.0)


# ===================================================================== 2. brass_armillary_sphere

static func _build_brass_armillary_sphere(st: _AstroBuildState) -> void:
	var cx := 56
	var cz := 56
	var seed_v := int(st.plan["seed"])

	# Grounded marble & dark-slate celestial courtyard with inlaid brass horizon compass markings
	st.fill_ground_pad(&"dflag", &"drock")
	for lz in range(2, st.lot.z - 2):
		for lx in range(2, st.lot.x - 2):
			var dx := float(lx - cx)
			var dz := float(lz - cz)
			var r := sqrt(dx * dx + dz * dz)
			if r <= 48.0:
				var ang := atan2(dz, dx)
				var deg_tick := absf(fmod(ang + PI, PI / 8.0) - (PI / 16.0)) < 0.045
				var on_outer_ring := r >= 43.0 and r <= 46.5
				var on_mid_ring := r >= 31.5 and r <= 33.8
				var on_cardinal := (absf(dx) <= 1.6 or absf(dz) <= 1.6) and r <= 44.0
				var on_diag := absf(absf(dx) - absf(dz)) <= 1.6 and r <= 34.0
				if on_outer_ring:
					st.put_g(lx, -1, lz, &"gold" if deg_tick else &"brass", 1)
				elif on_mid_ring or on_cardinal or on_diag:
					st.put_g(lx, -1, lz, &"brass", 0)
				else:
					var checker := posmod((lx / 6) + (lz / 6), 2)
					var vein := VoxelVolume.hash3(lx + seed_v, 11, lz) < 0.14
					st.put_g(lx, -1, lz, &"marble_vein" if vein else (&"marble" if checker == 0 else &"slate"), posmod(lx + lz, 3))
			else:
				st.put_g(lx, -1, lz, &"cobble", posmod(lx + lz, 4))

	# Circular 3-tiered carved marble astronomical terrace (y = 0..7) with gilded compass points
	for tier in 3:
		var rad := 40.0 - float(tier) * 5.0
		var y0 := tier * 2
		var y1 := y0 + 1
		for lz in range(cz - 42, cz + 43):
			for lx in range(cx - 42, cx + 43):
				var dx := float(lx - cx)
				var dz := float(lz - cz)
				var r := sqrt(dx * dx + dz * dz)
				if r <= rad:
					for ly in range(y0, y1 + 1):
						var is_rim := r >= rad - 1.8
						var is_compass_ray := (ly == y1) and (absf(dx) <= 1.2 or absf(dz) <= 1.2 or absf(absf(dx) - absf(dz)) <= 1.2)
						if is_rim:
							st.put_g(lx, ly, lz, &"brass" if (ly == y1 and tier == 2) else &"marble", 1)
						elif is_compass_ray and tier == 2:
							st.put_g(lx, ly, lz, &"gold" if (absf(dx) <= 1.2 or absf(dz) <= 1.2) else &"brass", 0)
						else:
							var v := VoxelVolume.hash3(lx, ly * 3, lz)
							st.put_g(lx, ly, lz, &"marble_vein" if v < 0.16 else &"marble", 0 if ly == y1 else 1)

	# Carved octagonal marble astronomical plinth (y = 6..24) with inlaid lapis zodiac frieze!
	for ly in range(6, 25):
		var pr := 15 if ly <= 9 else (12 if ly <= 21 else 15)
		for lz in range(cz - pr, cz + pr + 1):
			for lx in range(cx - pr, cx + pr + 1):
				var dx := lx - cx
				var dz := lz - cz
				if not _in_octagon(dx, dz, pr):
					continue
				var on_edge := not _in_octagon(dx, dz, pr - 2)
				if ly >= 13 and ly <= 17 and on_edge:
					# Deep lapis-lazuli zodiac frieze band dotted with golden constellation glyphs
					var is_glyph := (ly == 15) and (posmod(dx + dz, 4) == 0)
					st.put_g(lx, ly, lz, &"gold" if is_glyph else &"lapis", 0 if is_glyph else posmod(lx + lz, 3))
				elif (ly == 12 or ly == 18 or ly == 24) and on_edge:
					st.put_g(lx, ly, lz, &"brass", 0)
				else:
					var flute := on_edge and (posmod(dx + dz, 3) == 0) and ly > 9 and ly < 22
					st.put_g(lx, ly, lz, &"marble_vein" if flute else &"marble", 0 if ly >= 22 else 1)

	# Four carved marble-and-brass scroll buttresses gripping the plinth
	for bdir: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		for h_i in range(6, 22):
			var reach := 18 - (h_i - 6) / 3
			var bx := cx + bdir.x * reach
			var bz := cz + bdir.y * reach
			st.fill_box_g(Vector3i(bx - 2, h_i, bz - 2), Vector3i(bx + 2, h_i, bz + 2), &"marble", 1)
		st.ell_g(Vector3(cx + bdir.x * 16, 22, cz + bdir.y * 16), Vector3(2.2, 2.2, 2.2), &"brass")

	# Heavy Cast-Brass Meridian Cradle rising from plinth top (y=24) to support the Giant Armillary Sphere!
	var sc := Vector3(float(cx), 52.0, float(cz))
	var r_outer := 24.5
	# Central carved brass pedestal column + 4 sweeping scrolled cradle arcs meeting the outer meridian & horizon rings
	st.fill_box_g(Vector3i(cx - 5, 24, cz - 5), Vector3i(cx + 5, 29, cz + 5), &"brass", 1)
	for bdir: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var p_base := Vector3(cx + bdir.x * 7.0, 25.0, cz + bdir.y * 7.0)
		var p_mid := Vector3(cx + bdir.x * 20.0, 34.0, cz + bdir.y * 20.0)
		var p_hor := Vector3(cx + bdir.x * (r_outer + 1.5), 52.0, cz + bdir.y * (r_outer + 1.5))
		st.tube_g(p_base, p_mid, 2.0, 1.6, &"brass")
		st.tube_g(p_mid, p_hor, 1.6, 1.5, &"brass")
		# Solid lower strut meeting bottom of outer meridian ring
		st.tube_g(Vector3(cx, 26.0, cz), Vector3(cx, 28.5, cz), 2.4, 2.0, &"gold")

	# --- Concentric Gilded Armillary Sphere (center = (56, 52, 56), outer radius = 24.5) ---
	# 1. Outer Horizon Compass Ring (horizontal plane at y=52, thick engraved brass with cardinal gold lugs)
	st.ring_g(sc, Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0), r_outer + 1.5, 1.65, &"brass", &"gold", 8)

	# 2. Outer Vertical Meridian Ring (X-Y plane, grounded directly into top of brass pedestal at y=27.5!)
	st.ring_g(sc, Vector3(1.0, 0.0, 0.0), Vector3(0.0, 1.0, 0.0), r_outer, 1.55, &"gold", &"brass", 12)

	# 3. Perpendicular Vertical Colure Ring (Z-Y plane, interlocked with Horizon & Meridian)
	st.ring_g(sc, Vector3(0.0, 0.0, 1.0), Vector3(0.0, 1.0, 0.0), r_outer - 2.2, 1.25, &"brass", &"gold", 12)

	# 4. Celestial Equator Ring (tilted 23.5 deg around X axis)
	var tilt := deg_to_rad(23.5)
	var eq_u := Vector3(1.0, 0.0, 0.0)
	var eq_v := Vector3(0.0, sin(tilt), cos(tilt)).normalized()
	var pole_axis := Vector3(0.0, cos(tilt), -sin(tilt)).normalized()
	st.ring_g(sc, eq_u, eq_v, r_outer - 4.2, 1.30, &"copper", &"gold", 12)

	# 5. Broad Gilded Ecliptic / Zodiac Band (tilted opposite 23.5 deg around Z axis, 3-band wide with 12 lapis medallions!)
	var ecl_tilt := deg_to_rad(-28.0)
	var ecl_u := Vector3(cos(ecl_tilt), sin(ecl_tilt), 0.0).normalized()
	var ecl_v := Vector3(0.0, 0.0, 1.0)
	var ecl_n := ecl_u.cross(ecl_v).normalized()
	for offset_band: float in [-1.8, 0.0, 1.8]:
		var band_g := &"lapis" if absf(offset_band) < 0.1 else &"gold"
		st.ring_g(sc + ecl_n * offset_band, ecl_u, ecl_v, r_outer - 3.6, 1.15, band_g, &"gold", 12)
	# 12 gilded zodiac sign studs along the ecliptic band
	for z_i in 12:
		var ang := float(z_i) * (TAU / 12.0)
		var zp := sc + (ecl_u * cos(ang) + ecl_v * sin(ang)) * (r_outer - 3.0)
		st.ell_g(zp, Vector3(1.8, 1.8, 1.8), &"star_gold" if (z_i % 3 == 0) else &"gold")

	# 6. Inner Tropic of Cancer & Tropic of Capricorn Rings + Mechanical Brass Rivet Bridges
	#    (physically locks every nested ring to the polar axis, meridian & horizon rings -> 0 floaters!)
	var r_tropic := 16.5
	var h_tropic := 8.5
	st.ring_g(sc + pole_axis * h_tropic, eq_u, eq_v, r_tropic, 1.05, &"brass")
	st.ring_g(sc - pole_axis * h_tropic, eq_u, eq_v, r_tropic, 1.05, &"brass")
	for s_dir: Vector3 in [eq_u, -eq_u, eq_v, -eq_v]:
		st.tube_g(sc + pole_axis * h_tropic, sc + pole_axis * h_tropic + s_dir * r_tropic, 0.95, 0.95, &"brass")
		st.tube_g(sc - pole_axis * h_tropic, sc - pole_axis * h_tropic + s_dir * r_tropic, 0.95, 0.95, &"brass")
	# Brass alignment bridge pins coupling Horizon, Meridian, Colure, Equator & Ecliptic rings
	for b_dir: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		st.tube_g(sc + b_dir * (r_outer - 5.0), sc + b_dir * (r_outer + 1.5), 1.05, 1.05, &"gold")
	for y_s: float in [-1.0, 1.0]:
		st.tube_g(sc + Vector3(0.0, y_s * (r_outer - 4.5), 0.0), sc + Vector3(0.0, y_s * r_outer, 0.0), 1.15, 1.15, &"gold")
	for e_dir: Vector3 in [ecl_u, -ecl_u, ecl_v, -ecl_v]:
		st.tube_g(sc + e_dir * (r_outer - 5.0) - ecl_n * 2.0, sc + e_dir * (r_outer - 2.0) + ecl_n * 2.0, 1.0, 1.0, &"gold")

	# 7. Inclined Polar Axis Piercing Spear + North Star Finial + Central Lapis/Gold Celestial Globe
	var pole_south := sc - pole_axis * (r_outer + 3.0)
	var pole_north := sc + pole_axis * (r_outer + 8.0)
	st.tube_g(pole_south, pole_north, 1.25, 1.15, &"gold")
	# Grounded lower polar bracket connecting south axis tip cleanly into pedestal
	st.tube_g(pole_south, Vector3(float(cx), 28.0, float(cz)), 1.3, 1.5, &"brass")
	# Golden North Star spearhead finial
	st.ell_g(pole_north, Vector3(2.4, 2.4, 2.4), &"star_gold")
	st.tube_g(pole_north - Vector3(3.2, 0, 0), pole_north + Vector3(3.2, 0, 0), 0.85, 0.85, &"gold")
	st.tube_g(pole_north - Vector3(0, 3.2, 0), pole_north + Vector3(0, 3.2, 0), 0.85, 0.85, &"gold")

	# Central Lapis & Gold Terrestrial/Celestial Globe + Orbiting Sun & Silver Moon Arms
	st.ell_g(sc, Vector3(6.2, 6.2, 6.2), &"lapis")
	st.ring_g(sc, eq_u, eq_v, 6.6, 0.85, &"gold")
	var sun_arm_tip := sc + (ecl_u * 0.72 + ecl_v * 0.69).normalized() * 14.5
	st.tube_g(sc, sun_arm_tip, 0.95, 0.95, &"gold")
	st.ell_g(sun_arm_tip, Vector3(2.6, 2.6, 2.6), &"star_gold")
	var moon_arm_tip := sc + (-ecl_u * 0.80 + ecl_v * 0.60).normalized() * 12.0
	st.tube_g(sc, moon_arm_tip, 0.90, 0.90, &"brass")
	st.ell_g(moon_arm_tip, Vector3(2.1, 2.1, 2.1), &"moon_silver")

	# Four carved marble corner lantern bollards flanking the terrace
	for sx: int in [-36, 36]:
		for sz: int in [-36, 36]:
			var bx := cx + sx
			var bz := cz + sz
			st.fill_box_g(Vector3i(bx - 3, 0, bz - 3), Vector3i(bx + 3, 2, bz + 3), &"marble", 1)
			st.fill_box_g(Vector3i(bx - 2, 3, bz - 2), Vector3i(bx + 2, 13, bz + 2), &"marble", 0)
			st.fill_box_g(Vector3i(bx - 2, 14, bz - 2), Vector3i(bx + 2, 15, bz + 2), &"brass", 1)
			st.fill_box_g(Vector3i(bx - 1, 16, bz - 1), Vector3i(bx + 1, 19, bz + 1), &"lamp", 0)
			st.fill_box_g(Vector3i(bx - 2, 20, bz - 2), Vector3i(bx + 2, 21, bz + 2), &"brass", 0)
			st.put_g(bx, 22, bz, &"gold", 0)

	st.door_world_pos = st.wp(cx, 0, st.lot.z - 10)
	st.walk_start_world = st.wp(cx, 0, st.lot.z - 8)
	st.walk_target_world = st.wp(cx, 6, cz + 22)
	st.anchors["armillary_center"] = st.wp(cx, 52, cz)
	st.anchors["north_finial"] = st.wp(roundi(pole_north.x), roundi(pole_north.y), roundi(pole_north.z))
	st.add_light(Vector3(st.wp(roundi(sun_arm_tip.x), roundi(sun_arm_tip.y), roundi(sun_arm_tip.z))) + Vector3(0.5, 0.5, 0.5), &"WARM", 2.0, 12.0)
	st.add_light(Vector3(st.wp(cx - 36, 18, cz + 36)) + Vector3(0.5, 0.5, 0.5), &"WARM", 1.8, 10.0)
	st.add_light(Vector3(st.wp(cx + 36, 18, cz + 36)) + Vector3(0.5, 0.5, 0.5), &"WARM", 1.8, 10.0)
	st.add_light(Vector3(st.wp(cx, 52, cz)) + Vector3(0.5, 0.5, 0.5), &"STAR", 1.4, 9.0)


# ===================================================================== 3. megalith_solstice_circle

static func _build_megalith_solstice_circle(st: _AstroBuildState) -> void:
	var cx := 64
	var cz := 64
	var seed_v := int(st.plan["seed"])

	# Highland moor grass, heather patches, inner sacred gravel ring & drystone perimeter
	st.fill_ground_pad(&"grass", &"drock")
	for lz in range(2, st.lot.z - 2):
		for lx in range(2, st.lot.x - 2):
			var dx := float(lx - cx)
			var dz := float(lz - cz)
			var r := sqrt(dx * dx + dz * dz)
			var n := VoxelVolume.hash3(lx + seed_v, 19, lz)
			if r <= 47.0 and r >= 43.0 and absf(dx) > 9.0:
				# Low mossy highland drystone ritual ring wall
				var wh := 2 + (1 if n > 0.55 else 0)
				for ly in range(0, wh):
					st.put_g(lx, ly, lz, &"moss" if (ly == wh - 1 and n > 0.45) else &"granite", posmod(lx + lz + ly, 4))
			elif r < 43.0:
				if r <= 34.0 and n < 0.68:
					st.put_g(lx, -1, lz, &"path" if n < 0.42 else &"cobble", posmod(lx + lz, 3))
				else:
					st.put_g(lx, -1, lz, &"moss" if n > 0.78 else &"grass", posmod(lx + lz, 4))
			else:
				if n < 0.30:
					st.put_g(lx, -1, lz, &"heather", posmod(lx + lz, 4))
				elif n < 0.44:
					st.put_g(lx, -1, lz, &"moss", posmod(lx + lz, 4))

	# Glowing Celestial Solstice Alignment Line running straight along X = cx from Rear Heel-Stone (-Z) to Front Arch (+Z)!
	for lz in range(cz - 52, cz + 53):
		for dx in range(-4, 5):
			var abx := absi(dx)
			if abx <= 1:
				var is_pulse := (posmod(lz, 5) != 0)
				st.put_g(cx + dx, 0, lz, &"star_rune" if is_pulse else &"star_gold", 0 if abx == 0 else 1)
			elif abx <= 3:
				st.put_g(cx + dx, 0, lz, &"slate" if abx == 2 else &"granite", posmod(lz, 3))
			elif posmod(lz, 4) == 0:
				st.put_g(cx + dx, 0, lz, &"moss", 1)

	# 3 Colossal Mossy Standing Solstice Trilithons (Grand Arch at -Z, East & West flanking Trilithons)
	# Grand North Solstice Trilithon Arch (centered at cx, cz - 36, massive lintel spanning 22 voxels!)
	_build_solstice_trilithon(st, cx, cz - 36, Vector2(1.0, 0.0), 10, 44, 7, seed_v + 1)
	# West-South & East-South Angled Trilithons framing the sundial vista
	_build_solstice_trilithon(st, cx - 34, cz - 6, Vector2(0.25, 0.96).normalized(), 8, 36, 6, seed_v + 2)
	_build_solstice_trilithon(st, cx + 34, cz - 6, Vector2(-0.25, 0.96).normalized(), 8, 36, 6, seed_v + 3)

	# 4 Tapered Mossy Solstice Menhirs completing the sacred circle
	var menhirs := [
		[cx - 28, cz + 26, 26, 4],
		[cx + 28, cz + 26, 26, 4],
		[cx - 24, cz - 28, 30, 5],
		[cx + 24, cz - 28, 30, 5],
	]
	for m_i in menhirs.size():
		var m: Array = menhirs[m_i]
		_build_standing_menhir(st, int(m[0]), int(m[1]), int(m[2]), int(m[3]), seed_v + 20 + m_i)

	# Rear Heel-Stone Sighting Obelisk at +Z edge (notched top aligning to the bronze gnomon!)
	_build_standing_menhir(st, cx, cz + 46, 20, 4, seed_v + 99)
	# Carve V-sighting notch in top of heel-stone
	for ly in range(16, 21):
		for dx in range(-1, 2):
			for dz in range(-4, 5):
				st.put_w(st.wp(cx + dx, ly, cz + 46 + dz), 0)
	st.put_g(cx, 15, cz + 46, &"star_gold", 0)

	# Central Carved Stone & Bronze Gnomon Sundial (y = 0..27)
	# 2-tier circular stone dial dais
	for tier in 2:
		var rad := 16.0 - float(tier) * 4.0
		var y0 := tier * 3
		var y1 := y0 + 2
		for lz in range(cz - 17, cz + 18):
			for lx in range(cx - 17, cx + 18):
				var r := Vector2(float(lx - cx), float(lz - cz)).length()
				if r <= rad:
					for ly in range(y0, y1 + 1):
						if tier == 1 and ly == y1:
							var on_ring := r >= rad - 1.6 and r <= rad
							var ang := atan2(float(lz - cz), float(lx - cx))
							var on_hour := absf(fmod(ang + PI, PI / 6.0) - (PI / 12.0)) < 0.06 and r >= 4.0
							if on_ring:
								st.put_g(lx, ly, lz, &"brass", 0)
							elif on_hour:
								st.put_g(lx, ly, lz, &"gold" if (r > 9.0) else &"copper", 0)
							elif r <= 3.0:
								st.put_g(lx, ly, lz, &"star_rune", 0)
							else:
								st.put_g(lx, ly, lz, &"slate", posmod(lx + lz, 3))
						else:
							st.put_g(lx, ly, lz, &"dstone" if (ly == y1) else &"granite", posmod(lx + lz + ly, 4))

	# Bold Triangular Bronze Gnomon Fin rising from central dial plate toward the Grand Solstice Arch (-Z)
	for h_i in range(6, 27):
		var t := float(h_i - 6) / 20.0
		var z_front := roundi(lerpf(float(cz + 8), float(cz - 7), t))
		var z_back := cz - 7
		for lz in range(mini(z_front, z_back), maxi(z_front, z_back) + 1):
			for dx in range(-1, 2):
				var is_hyp := (lz == z_front or lz == z_front - 1)
				var is_core_rune := (dx == 0 and h_i >= 10 and h_i <= 18 and lz == cz - 3)
				if is_core_rune:
					st.put_g(cx + dx, h_i, lz, &"star_gold", 0)
				elif is_hyp:
					st.put_g(cx + dx, h_i, lz, &"gold", 0)
				else:
					st.put_g(cx + dx, h_i, lz, &"copper" if (h_i % 3 == 0) else &"brass", 1)
	# Horizontal weathered bronze solstice collar ring framing the gnomon
	st.ring_g(Vector3(float(cx), 14.0, float(cz)), Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0), 10.5, 1.0, &"verdigris", &"brass", 8)
	# 4 bronze diagonal brace struts grounding the solstice collar ring into the dial rim (strictly 6-connected!)
	for bdir: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		st.tube_g(
			Vector3(cx + bdir.x * 11.0, 6.0, cz + bdir.y * 11.0),
			Vector3(cx + bdir.x * 10.5, 14.0, cz + bdir.y * 10.5),
			1.0, 1.0, &"brass"
		)

	st.door_world_pos = st.wp(cx, 0, st.lot.z - 8)
	st.walk_start_world = st.wp(cx, 0, st.lot.z - 6)
	st.walk_target_world = st.wp(cx, 6, cz + 14)
	st.anchors["sundial_gnomon"] = st.wp(cx, 26, cz - 7)
	st.anchors["solstice_arch"] = st.wp(cx, 44, cz - 36)
	st.add_light(Vector3(st.wp(cx, 16, cz)) + Vector3(0.5, 0.5, 0.5), &"STAR", 2.0, 12.0)
	st.add_light(Vector3(st.wp(cx, 24, cz - 34)) + Vector3(0.5, 0.5, 0.5), &"WARM", 1.8, 12.0)


static func _build_solstice_trilithon(st: _AstroBuildState, cx: int, cz: int, axis: Vector2, half_span: int, height: int, thick: int, seed_v: int) -> void:
	var perp := Vector2(-axis.y, axis.x)
	# Two massive rough-hewn upright monolith pillars (0.5-voxel sub-sampling eliminates rotated diagonal gaps!)
	for side: int in [-1, 1]:
		var px := float(cx) + axis.x * float(side * half_span)
		var pz := float(cz) + axis.y * float(side * half_span)
		for ly in range(0, height - 5):
			var taper := 1.0 - 0.14 * (float(ly) / float(height))
			var hr := int(round(float(thick) * taper * 0.58))
			for u2 in range(-hr * 2, hr * 2 + 1):
				var u := float(u2) * 0.5
				for v2 in range(-hr * 2, hr * 2 + 1):
					var v := float(v2) * 0.5
					var lx := roundi(px + axis.x * u + perp.x * v)
					var lz := roundi(pz + axis.y * u + perp.y * v)
					var n := VoxelVolume.hash3(lx + seed_v, ly, lz)
					var is_inner_rune := (absf(float(side) * u + float(hr)) < 0.6) and (ly >= 10 and ly <= height - 14) and (ly % 4 == 0) and (absf(v) < 0.6)
					if is_inner_rune:
						st.put_g(lx, ly, lz, &"star_rune", 0)
					elif ly >= height - 10 and n < 0.45:
						st.put_g(lx, ly, lz, &"moss", posmod(lx + lz, 4))
					else:
						st.put_g(lx, ly, lz, &"granite" if n < 0.72 else &"dstone", posmod(lx + ly + lz, 4))
	# Massive overhanging stone lintel slab crowning both pillars (y = height - 7 .. height)
	var u_lim := half_span + thick / 2 + 2
	var v_lim := thick / 2 + 1
	for ly in range(height - 7, height + 1):
		for u2 in range(-u_lim * 2, u_lim * 2 + 1):
			var u := float(u2) * 0.5
			for v2 in range(-v_lim * 2, v_lim * 2 + 1):
				var v := float(v2) * 0.5
				var lx := roundi(float(cx) + axis.x * u + perp.x * v)
				var lz := roundi(float(cz) + axis.y * u + perp.y * v)
				var n := VoxelVolume.hash3(lx + seed_v * 3, ly, lz)
				if ly == height and n < 0.72:
					st.put_g(lx, ly, lz, &"moss", posmod(lx + lz, 4))
				elif ly == height - 4 and absf(u) <= 2.2 and v >= float(v_lim) - 0.6:
					st.put_g(lx, ly, lz, &"star_gold", 0)
				else:
					st.put_g(lx, ly, lz, &"granite" if n < 0.65 else &"dstone", posmod(lx + ly, 4))


static func _build_standing_menhir(st: _AstroBuildState, cx: int, cz: int, height: int, radius: int, seed_v: int) -> void:
	for ly in range(0, height + 1):
		var frac := float(ly) / float(maxi(1, height))
		var r := maxf(1.2, float(radius) * (1.0 - 0.55 * frac * frac))
		var ir := ceili(r)
		for dz in range(-ir, ir + 1):
			for dx in range(-ir, ir + 1):
				if float(dx * dx + dz * dz) <= r * r:
					var n := VoxelVolume.hash3(cx + dx + seed_v, ly, cz + dz)
					if ly >= height - 2 and n < 0.62:
						st.put_g(cx + dx, ly, cz + dz, &"moss", posmod(dx + dz, 4))
					elif ly >= 7 and ly <= height - 7 and ly % 5 == 0 and dx == 0 and dz == ir - 1:
						st.put_g(cx + dx, ly, cz + dz, &"star_rune", 0)
					else:
						st.put_g(cx + dx, ly, cz + dz, &"granite" if n < 0.68 else &"dstone", posmod(dx + dz + ly, 4))


# ===================================================================== 4. blood_moon_omen_altar

static func _build_blood_moon_omen_altar(st: _AstroBuildState) -> void:
	var cx := 58
	var cz := 58
	var seed_v := int(st.plan["seed"])

	# Dark basalt & coastal slate cliffside base pad
	st.fill_ground_pad(&"basalt", &"drock")
	for lz in range(2, st.lot.z - 2):
		for lx in range(2, st.lot.x - 2):
			var n := VoxelVolume.hash3(lx + seed_v, 31, lz)
			st.put_g(lx, -1, lz, &"slate" if n < 0.45 else &"basalt", posmod(lx + lz, 4))

	# Jagged Dark Slate Cliffside Promontory (rising to flat watch-terrace at y=16)
	for ly in range(0, 17):
		var r_base := 46.0 - float(ly) * 0.62
		for lz in range(6, st.lot.z - 6):
			for lx in range(6, st.lot.x - 6):
				var dx := float(lx - cx)
				var dz := float(lz - cz)
				var ang := atan2(dz, dx)
				var jag := sin(ang * 5.0 + float(seed_v & 7)) * 3.8 + cos(ang * 9.0 + float(ly) * 0.25) * 2.1
				# Sheer cliff drop on -Z edge, terraced rock steps on +Z approach
				var cliff_cut := (dz < -24.0 + float(ly) * 0.12)
				if cliff_cut:
					continue
				if sqrt(dx * dx + dz * dz) <= r_base + jag:
					var is_top := (ly == 16)
					var n := VoxelVolume.hash3(lx, ly * 2 + seed_v, lz)
					if is_top:
						var r_c := sqrt(dx * dx + dz * dz)
						var is_blood_ring := (r_c >= 22.0 and r_c <= 23.6) or (r_c >= 12.2 and r_c <= 13.4)
						if is_blood_ring:
							st.put_g(lx, ly, lz, &"blood_glow", 0 if n < 0.6 else 2)
						else:
							st.put_g(lx, ly, lz, &"obsidian" if n < 0.35 else &"slate", posmod(lx + lz, 4))
					else:
						st.put_g(lx, ly, lz, &"slate" if (ly % 4 == 0 or n > 0.58) else &"basalt", posmod(lx + ly + lz, 4))

	# Hewn slate stairs climbing up +Z cliff approach (y = 0..16)
	for step in 8:
		var sy := step * 2
		var sz_f := cz + 44 - step * 2
		st.fill_box_g(Vector3i(cx - 8, 0, sz_f - 3), Vector3i(cx + 8, sy + 1, sz_f), &"slate", 1)
		st.fill_box_g(Vector3i(cx - 8, sy + 1, sz_f), Vector3i(cx + 8, sy + 1, sz_f), &"dflag", 0)

	# Stepped Obsidian & Slate Blood Moon Altar Dais (center cx, cz + 4, y = 17..22)
	var ax := cx
	var az := cz + 4
	for step in 3:
		var rad := 16.0 - float(step) * 3.0
		var y0 := 17 + step * 2
		var y1 := y0 + 1
		for lz in range(az - 17, az + 18):
			for lx in range(ax - 17, ax + 18):
				var r := Vector2(float(lx - ax), float(lz - az)).length()
				if r <= rad:
					for ly in range(y0, y1 + 1):
						var rim := (r >= rad - 1.4 and ly == y1)
						st.put_g(lx, ly, lz, &"blood_glow" if (rim and step == 2) else (&"obsidian" if rim else &"slate"), posmod(lx + lz, 3))

	# Carved Split-Crescent Black Slate Omen Altar & Crimson Scrying Basin (y = 23..35)
	st.fill_box_g(Vector3i(ax - 7, 23, az - 5), Vector3i(ax + 7, 29, az + 5), &"obsidian", 1)
	st.fill_box_g(Vector3i(ax - 8, 30, az - 6), Vector3i(ax + 8, 31, az + 6), &"slate", 0)
	# Crimson lunar reflection scrying basin recessed into altar top
	st.fill_box_g(Vector3i(ax - 5, 31, az - 3), Vector3i(ax + 5, 31, az + 3), &"blood_pool", 1)
	st.fill_box_g(Vector3i(ax - 2, 31, az - 1), Vector3i(ax + 2, 31, az + 1), &"blood_glow", 0)
	# Twin carved obsidian lunar horns framing the altar behind it
	for side: int in [-1, 1]:
		st.tube_g(Vector3(ax + side * 6, 30, az - 4), Vector3(ax + side * 10, 39, az - 5), 2.1, 1.4, &"obsidian")
		st.tube_g(Vector3(ax + side * 10, 39, az - 5), Vector3(ax + side * 6, 46, az - 5), 1.4, 0.9, &"obsidian")
		st.put_g(ax + side * 6, 46, az - 5, &"blood_glow", 0)

	# Towering Watch-Cairn Warning Beacon behind altar (cx - 18, cz - 14, y = 16..70)
	var bx := cx - 18
	var bz := cz - 14
	for ly in range(16, 56):
		var frac := float(ly - 16) / 40.0
		var r := lerpf(9.5, 5.2, frac)
		var ir := ceili(r)
		var is_hoop := (ly == 26 or ly == 36 or ly == 46 or ly == 54)
		for dz in range(-ir, ir + 1):
			for dx in range(-ir, ir + 1):
				var dist := sqrt(float(dx * dx + dz * dz))
				if dist <= r:
					if is_hoop and dist >= r - 1.4:
						st.put_g(bx + dx, ly, bz + dz, &"iron", 0)
					elif dist >= r - 1.2 and (ly % 6 == 0) and absi(dx) <= 1 and dz > 0:
						st.put_g(bx + dx, ly, bz + dz, &"blood_glow", 0)
					else:
						st.put_g(bx + dx, ly, bz + dz, &"slate" if (ly % 3 == 0) else &"basalt", posmod(dx + dz + ly, 4))

	# Flared Wrought-Iron Beacon Fire-Basket (y = 55..63) built with 6-connected tubes & iron rings!
	for ly in range(55, 58):
		for dz in range(-6, 7):
			for dx in range(-6, 7):
				if dx * dx + dz * dz <= 36:
					st.put_g(bx + dx, ly, bz + dz, &"iron", 1)
	for rib_i in 8:
		var ang := float(rib_i) * (TAU / 8.0)
		var p0 := Vector3(bx + cos(ang) * 5.2, 56.0, bz + sin(ang) * 5.2)
		var p1 := Vector3(bx + cos(ang) * 9.0, 63.0, bz + sin(ang) * 9.0)
		st.tube_g(p0, p1, 1.0, 1.0, &"iron")
	st.ring_g(Vector3(bx, 59.5, bz), Vector3(1, 0, 0), Vector3(0, 0, 1), 7.2, 0.95, &"iron")
	st.ring_g(Vector3(bx, 63.0, bz), Vector3(1, 0, 0), Vector3(0, 0, 1), 9.0, 1.05, &"iron", &"brass", 8)
	# Blazing warning bonfire core & leaping crimson-amber flame tongues (grounded solidly inside basket y=57)
	st.ell_g(Vector3(bx, 60.0, bz), Vector3(5.8, 4.2, 5.8), &"crimson_ember")
	st.ell_g(Vector3(bx, 64.0, bz), Vector3(4.5, 4.8, 4.5), &"ember")
	st.tube_g(Vector3(bx, 60.0, bz), Vector3(bx + 1.0, 75.0, bz - 0.5), 3.2, 1.0, &"blood_glow")
	st.tube_g(Vector3(bx - 2.0, 61.0, bz + 1.0), Vector3(bx - 3.0, 71.0, bz + 1.5), 2.2, 0.9, &"hot")
	st.tube_g(Vector3(bx + 2.0, 61.0, bz + 1.0), Vector3(bx + 3.0, 70.0, bz + 0.5), 2.0, 0.9, &"crimson_ember")

	# Wrought-Iron Astrolabe Tripod on Right Cliff Crown (cx + 19, cz - 8, y = 16..51)
	var tx := cx + 19
	var tz := cz - 8
	var t_hub := Vector3(float(tx), 36.0, float(tz))
	# Three sturdy splayed riveted iron legs grounded solidly onto cliff terrace y=16
	var leg_feet := [
		Vector3(tx - 8.0, 16.0, tz + 6.0),
		Vector3(tx + 8.0, 16.0, tz + 6.0),
		Vector3(tx, 16.0, tz - 9.0),
	]
	for foot: Vector3 in leg_feet:
		st.tube_g(foot, t_hub, 1.5, 1.2, &"iron")
		st.ell_g(foot + Vector3(0, 1, 0), Vector3(2.2, 1.4, 2.2), &"slate")
	# Horizontal triangular iron bracing ring halfway up tripod
	st.tube_g(leg_feet[0].lerp(t_hub, 0.45), leg_feet[1].lerp(t_hub, 0.45), 0.95, 0.95, &"iron")
	st.tube_g(leg_feet[1].lerp(t_hub, 0.45), leg_feet[2].lerp(t_hub, 0.45), 0.95, 0.95, &"iron")
	st.tube_g(leg_feet[2].lerp(t_hub, 0.45), leg_feet[0].lerp(t_hub, 0.45), 0.95, 0.95, &"iron")
	st.ell_g(t_hub, Vector3(2.4, 2.0, 2.4), &"brass")
	# Vertical yoke + tilted Iron & Brass Eclipse Astrolabe Wheel aimed skyward!
	var a_ctr := Vector3(float(tx), 45.0, float(tz))
	st.tube_g(t_hub, a_ctr, 1.2, 1.1, &"iron")
	var ast_u := Vector3(0.92, 0.0, 0.39).normalized()
	var ast_v := Vector3(-0.18, 0.88, 0.44).normalized()
	st.ring_g(a_ctr, ast_u, ast_v, 9.0, 1.25, &"iron", &"brass", 8)
	st.ring_g(a_ctr, ast_u, ast_v, 6.2, 0.95, &"brass")
	# Cross-reticle alidade sighting bar + glowing crimson eclipse lens at center
	st.tube_g(a_ctr - ast_u * 9.0, a_ctr + ast_u * 9.0, 0.9, 0.9, &"brass")
	st.tube_g(a_ctr - ast_v * 9.0, a_ctr + ast_v * 9.0, 0.9, 0.9, &"iron")
	st.ell_g(a_ctr, Vector3(2.4, 2.4, 2.4), &"blood_glow")

	# Two flanking Eclipse Phase Slate Stelae + Chained Iron Watch Lanterns
	for side: int in [-1, 1]:
		var sx := cx + side * 24
		var sz := cz + 14
		# Stepped slate omen stele with glowing eclipsed moon disc
		st.fill_box_g(Vector3i(sx - 3, 16, sz - 2), Vector3i(sx + 3, 33, sz + 2), &"slate", 1)
		st.fill_box_g(Vector3i(sx - 2, 34, sz - 2), Vector3i(sx + 2, 36, sz + 2), &"obsidian", 0)
		st.ell_g(Vector3(sx, 27, sz + 2), Vector3(2.2, 2.2, 1.0), &"blood_glow" if side < 0 else &"moon_silver")
		# Solid iron watch-lantern post beside stele
		var px := sx + side * 5
		var pz := sz + 4
		st.fill_box_g(Vector3i(px - 1, 16, pz - 1), Vector3i(px + 1, 30, pz + 1), &"iron", 1)
		st.fill_box_g(Vector3i(px - 1, 31, pz - 1), Vector3i(px + 1, 34, pz + 1), &"blood_glow", 0)
		st.fill_box_g(Vector3i(px - 2, 35, pz - 2), Vector3i(px + 2, 36, pz + 2), &"iron", 0)

	# Twisted cliffside deadwood roots gripping outer basalt ledges
	st.tube_g(Vector3(cx - 32, 6, cz + 22), Vector3(cx - 24, 17, cz + 16), 1.6, 1.0, &"deadwood")
	st.tube_g(Vector3(cx + 30, 8, cz + 20), Vector3(cx + 25, 17, cz + 14), 1.5, 0.95, &"deadwood")

	st.door_world_pos = st.wp(cx, 0, st.lot.z - 8)
	st.walk_start_world = st.wp(cx, 0, st.lot.z - 6)
	st.walk_target_world = st.wp(ax, 17, az + 14)
	st.anchors["omen_altar"] = st.wp(ax, 32, az)
	st.anchors["warning_beacon"] = st.wp(bx, 68, bz)
	st.anchors["astrolabe_tripod"] = st.wp(tx, 45, tz)
	st.add_light(Vector3(st.wp(bx, 68, bz)) + Vector3(0.5, 0.5, 0.5), &"BLOOD", 3.2, 18.0)
	st.add_light(Vector3(st.wp(ax, 34, az)) + Vector3(0.5, 0.5, 0.5), &"BLOOD", 2.4, 13.0)
	st.add_light(Vector3(st.wp(tx, 46, tz)) + Vector3(0.5, 0.5, 0.5), &"BLOOD", 1.8, 10.0)


# ===================================================================== Geometry & 4-Way Rotation Helpers

static func _in_octagon(dx: int, dz: int, r: int) -> bool:
	var ax := absi(dx)
	var az := absi(dz)
	if ax > r or az > r:
		return false
	return (ax + az) <= roundi(float(r) * 1.42)


static func _rot_local_pt(p: Vector3i, canon_lot: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(0, 0, 1):
		return p
	if facing == Vector3i(1, 0, 0):
		return Vector3i(p.z, p.y, canon_lot.x - 1 - p.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(canon_lot.x - 1 - p.x, p.y, canon_lot.z - 1 - p.z)
	# facing == (-1, 0, 0)
	return Vector3i(canon_lot.z - 1 - p.z, p.y, p.x)


static func _rot_world_pt(wp_src: Vector3i, s_origin: Vector3i, canon_lot: Vector3i, d_origin: Vector3i, facing: Vector3i) -> Vector3i:
	var lp := wp_src - s_origin
	var rp := _rot_local_pt(lp, canon_lot, facing)
	return d_origin + rp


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
		"biome": String(res["biome"]),
		"facing": [res["door_facing"].x, res["door_facing"].y, res["door_facing"].z],
		"door": [res["door_world_pos"].x, res["door_world_pos"].y, res["door_world_pos"].z],
	}
	ctx.update(RealmRng.canonical_json(meta).to_utf8_buffer())
	return ctx.finish().hex_encode()


# ===================================================================== Internal Build State

class _AstroBuildState:
	var vol: VoxelVolume
	var pal: VoxelPalette
	var prof: Dictionary
	var plan: Dictionary
	var origin: Vector3i
	var lot: Vector3i

	var door_world_pos: Vector3i
	var door_facing := Vector3i(0, 0, 1)
	var walk_start_world: Vector3i
	var walk_target_world: Vector3i
	var anchors := {}
	var lights: Array = []

	func _init(v: VoxelVolume, p: VoxelPalette, pr: Dictionary, pl: Dictionary, o: Vector3i, ls: Vector3i) -> void:
		vol = v
		pal = p
		prof = pr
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
		var g: StringName = group if pal.groups.has(group) else &"stone"
		var p := wp(lx, ly, lz)
		var arr: Array = pal.groups[g]
		var id: int = int(arr[clampi(idx, 0, arr.size() - 1)]) if idx >= 0 else pal.pick(g, p.x, p.y, p.z)
		put_w(p, id)

	func put_ashlar(lx: int, ly: int, lz: int, group := &"ashlar") -> void:
		var p := wp(lx, ly, lz)
		put_w(p, Masonry.ashlar(pal, p.x, p.y, p.z, group))

	func shade_for(n: Vector3, group: StringName) -> int:
		var g: StringName = group if pal.groups.has(group) else &"stone"
		var arr: Array = pal.groups[g]
		var d := n.normalized().dot(LIGHT_DIR.normalized()) if n.length_squared() > 1e-6 else 0.0
		var s := 0 if d > 0.48 else (1 if d > 0.05 else (2 if d > -0.35 else 3))
		return mini(s, arr.size() - 1)

	func fill_box_g(a: Vector3i, b: Vector3i, group: StringName, idx := -1) -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					put_g(x, y, z, group, idx)

	func fill_masonry_box(a: Vector3i, b: Vector3i, group := &"ashlar") -> void:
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

	func ell_g(c: Vector3, r: Vector3, group: StringName) -> void:
		var rx := maxf(0.65, r.x)
		var ry := maxf(0.65, r.y)
		var rz := maxf(0.65, r.z)
		var x0 := floori(c.x - rx)
		var x1 := ceili(c.x + rx)
		var y0 := floori(c.y - ry)
		var y1 := ceili(c.y + ry)
		var z0 := floori(c.z - rz)
		var z1 := ceili(c.z + rz)
		for y in range(y0, y1 + 1):
			var ny := (float(y) + 0.5 - c.y) / ry
			var ny2 := ny * ny
			if ny2 > 1.0:
				continue
			for z in range(z0, z1 + 1):
				var nz := (float(z) + 0.5 - c.z) / rz
				var nyz2 := ny2 + nz * nz
				if nyz2 > 1.0:
					continue
				for x in range(x0, x1 + 1):
					var nx := (float(x) + 0.5 - c.x) / rx
					if nx * nx + nyz2 <= 1.0:
						put_g(x, y, z, group, shade_for(Vector3(nx, ny, nz), group))

	func tube_g(a: Vector3, b: Vector3, ra: float, rb: float, group: StringName) -> void:
		var dist := a.distance_to(b)
		var steps := maxi(4, int(ceil(dist * 2.4)))
		var prev_v := Vector3i(roundi(a.x), roundi(a.y), roundi(a.z))
		for i in range(steps + 1):
			var t := float(i) / float(steps)
			var p := a.lerp(b, t)
			var r := maxf(0.82, lerpf(ra, rb, t))
			var x0 := floori(p.x - r)
			var x1 := ceili(p.x + r)
			var y0 := floori(p.y - r)
			var y1 := ceili(p.y + r)
			var z0 := floori(p.z - r)
			var z1 := ceili(p.z + r)
			var r2 := r * r
			for y in range(y0, y1 + 1):
				var dy := float(y) + 0.5 - p.y
				for z in range(z0, z1 + 1):
					var dz := float(z) + 0.5 - p.z
					var dyz := dy * dy + dz * dz
					if dyz > r2:
						continue
					for x in range(x0, x1 + 1):
						var dx := float(x) + 0.5 - p.x
						if dx * dx + dyz <= r2:
							put_g(x, y, z, group, shade_for(Vector3(dx, dy, dz), group))
			var cur_v := Vector3i(roundi(p.x), roundi(p.y), roundi(p.z))
			if cur_v != prev_v:
				line6_g(prev_v, cur_v, group, 1)
				prev_v = cur_v

	## Sweeps a guaranteed 6-connected circular ring in the plane spanned by (u, v).
	func ring_g(
		center: Vector3,
		axis_u: Vector3,
		axis_v: Vector3,
		radius: float,
		tube_r: float,
		group: StringName,
		tick_group: StringName = &"",
		tick_count: int = 0
	) -> void:
		var u := axis_u.normalized()
		var v := axis_v.normalized()
		var steps := maxi(64, int(ceil(TAU * radius * 2.6)))
		var tr := maxf(0.85, tube_r)
		var tr2 := tr * tr
		var prev_vi := Vector3i(roundi((center + u * radius).x), roundi((center + u * radius).y), roundi((center + u * radius).z))
		for i in range(steps + 1):
			var ang := (float(i) / float(steps)) * TAU
			var p := center + (u * cos(ang) + v * sin(ang)) * radius
			var g_use := group
			if tick_group != &"" and tick_count > 0:
				var tick_phase := fmod(ang * float(tick_count) / TAU, 1.0)
				if tick_phase < 0.14 or tick_phase > 0.86:
					g_use = tick_group
			var x0 := floori(p.x - tr)
			var x1 := ceili(p.x + tr)
			var y0 := floori(p.y - tr)
			var y1 := ceili(p.y + tr)
			var z0 := floori(p.z - tr)
			var z1 := ceili(p.z + tr)
			for y in range(y0, y1 + 1):
				var dy := float(y) + 0.5 - p.y
				for z in range(z0, z1 + 1):
					var dz := float(z) + 0.5 - p.z
					var dyz := dy * dy + dz * dz
					if dyz > tr2:
						continue
					for x in range(x0, x1 + 1):
						var dx := float(x) + 0.5 - p.x
						if dx * dx + dyz <= tr2:
							put_g(x, y, z, g_use, shade_for(Vector3(dx, dy, dz), g_use))
			var cur_vi := Vector3i(roundi(p.x), roundi(p.y), roundi(p.z))
			if cur_vi != prev_vi:
				line6_g(prev_vi, cur_vi, g_use, 1)
				prev_vi = cur_vi

	func fill_ground_pad(surface_group := &"grass", sub_group := &"drock") -> void:
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"stone"
		var sub_g: StringName = sub_group if pal.groups.has(sub_group) else &"drock"
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if ly == -1:
						var p := wp(lx, ly, lz)
						put_w(p, pal.ppick(top_g, p.x, p.y, p.z, 6.0))
					else:
						put_g(lx, ly, lz, sub_g, 0)

	func add_light(world_pos: Vector3, kind := &"WARM", energy := 1.8, rng := 10.0) -> void:
		lights.append({"pos": world_pos, "kind": kind, "energy": energy, "range": rng})

	func finalize() -> Dictionary:
		var res := {
			"ok": true,
			"diorama_id": plan["diorama_id"],
			"assembly_id": plan["diorama_id"],
			"biome": plan["biome"],
			"seed": int(plan["seed"]),
			"volume": vol,
			"palette": pal,
			"palette_size": maxi(0, (pal.get("_entries") as Array).size() - 1),
			"palette_audit": ObservatoryVoxelBuilder.audit_palette(pal),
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
		res["hash"] = ObservatoryVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
