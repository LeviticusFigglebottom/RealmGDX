class_name FaunaVoxelBuilder
extends RefCounted
## Deterministic 3D voxel builder for REALM: Living World Wildlife & Fauna (`game/world/fauna/`).
##
## Builds 6 distinct, charming, crisp 6-connected voxel animal models & biome dioramas
## (1/16 m voxel scale, 4-way cardinal facing):
##   1. `red_stag`          — Noble antlered red stag with chestnut dappled coat, branching ivory
##                            royal rack & wildflower meadow plinth.
##   2. `timber_wolf`       — Prowling slate-grey wolf with dark dorsal saddle, tufted tail,
##                            keen amber eyes & mossy granite rock den.
##   3. `woolly_sheep`      — Fluffy cream-fleeced flock ewe (plus grazing lamb) with dark face,
##                            drooping ears, hooves & mossy drystone pasture wall.
##   4. `wild_boar`         — Bristled dark-brown forest tusked boar with dorsal ridge & upward
##                            ivory tusks rooting among arching ferns & mossy mushroom log.
##   5. `river_trout_shoal` — Shimmering leaping silver-speckled river trout arcing from a frothy
##                            6-connected splash plume over azure stream stones & shoal companions.
##   6. `marsh_heron`       — Slender long-legged grey-white wetland heron with S-curved neck,
##                            black crest plume & golden dagger beak perched among reeds & cattails.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with 4/4 distinct hashes & identical counts
##   - Compact 8-bit `VoxelPalette` strictly < 255 entries (<= 175)
##   - 100% deterministic via `VoxelVolume.hash3` & `RealmRng` (ZERO raw RNG, ZERO player singletons)

const ALL_SPECIES: Array[StringName] = [
	&"red_stag",
	&"timber_wolf",
	&"woolly_sheep",
	&"wild_boar",
	&"river_trout_shoal",
	&"marsh_heron",
]

const LOT_SIZES := {
	&"red_stag":          Vector3i(76, 56, 76),
	&"timber_wolf":       Vector3i(76, 56, 76),
	&"woolly_sheep":      Vector3i(76, 56, 76),
	&"wild_boar":         Vector3i(76, 56, 76),
	&"river_trout_shoal": Vector3i(76, 56, 76),
	&"marsh_heron":       Vector3i(76, 56, 76),
}

const DEFAULT_BIOME := {
	&"red_stag":          &"temperate_meadow",
	&"timber_wolf":       &"pine_upland",
	&"woolly_sheep":      &"temperate_meadow",
	&"wild_boar":         &"mixed_forest",
	&"river_trout_shoal": &"lakeland",
	&"marsh_heron":       &"lakeland",
}

const GROUND_PAD_DEPTH := 8

## Lean biome base shade caps keeping total fauna palette strictly <= 175 / 255 entries.
const _BASE_SHADE_CAPS := {
	&"grass": 3, &"dirt": 2, &"soil": 2, &"mud": 2, &"sand": 2, &"litter": 2, &"path": 2,
	&"stone": 3, &"dstone": 2, &"cobble": 2, &"pebble": 3, &"ashlar": 2, &"mortar": 1, &"found": 2,
	&"granite": 3, &"moss": 3, &"fern": 2, &"leaf": 2, &"oakleaf": 3, &"pine": 2, &"bush": 2,
	&"tuft": 2, &"reed": 2, &"flower": 3, &"bark": 2, &"pinebark": 2, &"oak": 2, &"doak": 2,
	&"wood": 2, &"plank": 2, &"dark": 1, &"capred": 2, &"capbrown": 2, &"stem": 1,
}

## Wildlife coat, feather, scale, antler, water & diorama accent palette groups.
const _FAUNA_EXTRA_GROUPS := [
	# Red Stag: dappled chestnut-russet coat, pale spots, cream belly, dark ruff, ivory antlers
	[&"stag_coat",    ["#8c4a26", "#a25a30", "#763c1c", "#b46c3c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"stag_dapple",  ["#e2cca2", "#d2b688"],                       0.0, false, VoxelPalette.Surface.CLOTH],
	[&"stag_belly",   ["#ebe1cc", "#d8cbb0"],                       0.0, false, VoxelPalette.Surface.CLOTH],
	[&"stag_mane",    ["#522c18", "#3f2010"],                       0.0, false, VoxelPalette.Surface.CLOTH],
	[&"antler",       ["#dfd3b8", "#c8b898", "#efe6d2"],            0.0, false, VoxelPalette.Surface.STONE],
	# Timber Wolf: slate-grey fur, charcoal dorsal saddle, silver chest, amber eyes
	[&"wolf_grey",    ["#6e7680", "#808994", "#5c646e", "#929ba6"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"wolf_dark",    ["#343940", "#424852", "#262a30"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"wolf_light",   ["#cfd5dc", "#e2e6ec", "#b8c0ca"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"wolf_eye",     ["#ffbe34", "#f09c1c"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	# Woolly Sheep: billowing warm cream fleece & charcoal face/ears/hooves
	[&"sheep_wool",   ["#f4efe2", "#e6decb", "#d8ceb8", "#fbf8f0"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"sheep_dark",   ["#282422", "#383330", "#1c1918"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"sheep_nose",   ["#786862", "#94807a"],                       0.0, false, VoxelPalette.Surface.SKIN],
	[&"sheep_eye",    ["#d8b464", "#f0dca0"],                       0.0, false, VoxelPalette.Surface.GLASS],
	# Wild Boar: coarse dark-brown bristles, spine mohawk, pink-grey rooting snout, ivory tusks
	[&"boar_fur",     ["#4a3222", "#5c3e2a", "#3a261a", "#6c4b34"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"boar_crest",   ["#241812", "#32221a"],                       0.0, false, VoxelPalette.Surface.CLOTH],
	[&"boar_snout",   ["#b88882", "#a0726c", "#cca09a"],            0.0, false, VoxelPalette.Surface.SKIN],
	[&"ivory",        ["#f2ead4", "#ded4b8"],                       0.0, false, VoxelPalette.Surface.STONE],
	# River Trout Shoal: iridescent teal back, gleaming silver flanks, rose-pink stripe, azure stream & splash foam
	[&"trout_back",   ["#2c5e56", "#387266", "#224a44"],            0.0, false, VoxelPalette.Surface.SKIN],
	[&"trout_silver", ["#bcccd6", "#d4e2ea", "#9eb2be", "#e8f2f8"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"trout_pink",   ["#df7e8e", "#ee9aa8", "#c86678"],            0.0, false, VoxelPalette.Surface.SKIN],
	[&"trout_belly",  ["#ecf2f5", "#d8e4ea"],                       0.0, false, VoxelPalette.Surface.SKIN],
	[&"stream_water", ["#2482a8", "#349cc2", "#1c6a8c", "#52b6d8"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"water_foam",   ["#e8f6fc", "#cbe8f4", "#ffffff"],            0.0, false, VoxelPalette.Surface.GLASS],
	# Marsh Heron: slate-blue wings, crisp white plumage, black crest, ochre legs/dagger beak, marsh water & cattails
	[&"heron_slate",  ["#6d7e92", "#7f92a6", "#5a6b7e", "#94a6b8"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"heron_white",  ["#f2f2ee", "#e0e2de", "#cdd2d0"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"heron_black",  ["#1d2228", "#2c333c"],                       0.0, false, VoxelPalette.Surface.CLOTH],
	[&"heron_beak",   ["#e8a828", "#f6c446", "#c88818"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"heron_leg",    ["#b8943e", "#9c7a30"],                       0.0, false, VoxelPalette.Surface.STONE],
	[&"marsh_water",  ["#286472", "#347886", "#1f505c"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"cattail",      ["#5c381c", "#482a14", "#704624"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"lilypad",      ["#38762e", "#488c3a", "#2c6024"],            0.0, false, VoxelPalette.Surface.LEAF],
	[&"mush_cap",     ["#c63428", "#e24838", "#f2ece0"],            0.0, false, VoxelPalette.Surface.SKIN],
	[&"hoof",         ["#201b18", "#302a26"],                       0.0, false, VoxelPalette.Surface.STONE],
]


static func canonical_species_id(raw_id: Variant) -> StringName:
	var _qt := ValleyLife.QB()
	var _qr: StringName = canonical_species_id_q104(raw_id)
	ValleyLife.QE("fauna_voxel_builder.canonical_species_id", _qt)
	return _qr


static func canonical_species_id_q104(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_SPECIES:
		return sn
	return &"red_stag"


static func _quantize_facing(raw: Variant) -> Vector3i:
	var _qt := ValleyLife.QB()
	var _qr: Vector3i = _quantize_facing_q104(raw)
	ValleyLife.QE("fauna_voxel_builder._quantize_facing", _qt)
	return _qr


static func _quantize_facing_q104(raw: Variant) -> Vector3i:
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
	var _qt := ValleyLife.QB()
	var _qr: int = _safe_int_q104(v, fallback)
	ValleyLife.QE("fauna_voxel_builder._safe_int", _qt)
	return _qr


static func _safe_int_q104(v: Variant, fallback: int) -> int:
	if v is int:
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


## Builds a compact deterministic 8-bit `VoxelPalette` (strictly < 185 / 255 entries) & biome profile.
static func fauna_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = fauna_profile_q104(biome_id, culture, data_dir)
	ValleyLife.QE("fauna_voxel_builder.fauna_profile", _qt)
	return _qr


static func fauna_profile_q104(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("fauna_" + String(valid_b))
	var dst_entries: Array = compact.get("_entries")

	# Keep only needed terrain/flora base groups so rich fauna pigments fit cleanly under 185 / 255!
	for gname: StringName in _BASE_SHADE_CAPS:
		if not src_pal.groups.has(gname):
			continue
		var ids: Array = src_pal.groups[gname]
		var cap: int = int(_BASE_SHADE_CAPS[gname])
		var take := mini(ids.size(), cap)
		var out_ids: Array[int] = []
		for i in take:
			if dst_entries.size() >= 150:
				break
			var sid := int(ids[i])
			dst_entries.append((src_entries[sid] as Array).duplicate())
			out_ids.append(dst_entries.size() - 1)
		if not out_ids.is_empty():
			compact.groups[gname] = out_ids

	for item: Array in _FAUNA_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	prof.palette = compact
	return prof


## Pure deterministic planner for all 6 voxel wildlife models.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = plan_for_q104(spec, ctx)
	ValleyLife.QE("fauna_voxel_builder.plan_for", _qt)
	return _qr


static func plan_for_q104(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var sid := canonical_species_id(spec.get("species_id", spec.get("kind", spec.get("id", &"red_stag"))))
	var def_biome: StringName = DEFAULT_BIOME.get(sid, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 701))), 701)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))

	var canon_lot: Vector3i = LOT_SIZES.get(sid, Vector3i(76, 56, 76))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	return {
		"version": 1,
		"species_id": sid,
		"biome": biome,
		"seed": p_seed,
		"facing": facing,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"data_dir": str(ctx.get("data_dir", "")),
	}


## Builds the planned wildlife model & diorama into `world` anchored at `origin` (origin.y = ground level).
static func build(plan: Dictionary, world: VoxelVolume, origin: Vector3i) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = build_q104(plan, world, origin)
	ValleyLife.QE("fauna_voxel_builder.build", _qt)
	return _qr


static func build_q104(plan: Dictionary, world: VoxelVolume, origin: Vector3i) -> Dictionary:
	if world == null:
		return {"ok": false, "error": "null_voxel_volume"}
	var vsz := world.get_size()
	if vsz.x <= 0 or vsz.y <= 0 or vsz.z <= 0:
		return {"ok": false, "error": "empty_voxel_volume"}

	var norm := plan
	if not plan.has("version") or not plan.has("species_id") or not plan.has("canon_lot_size"):
		norm = plan_for(plan, {})

	var sid := canonical_species_id(norm["species_id"])
	var biome: StringName = StringName(norm.get("biome", DEFAULT_BIOME[sid]))
	var prof := fauna_profile(biome, &"", str(norm.get("data_dir", "")))
	var bound := M4BiomeData.bind_palette_to_volume(world, prof)
	var pal: VoxelPalette = bound.palette
	prof.palette = pal
	prof.materials = bound.materials

	var facing: Vector3i = _quantize_facing(norm.get("facing", Vector3i(0, 0, 1)))
	var canon_lot: Vector3i = norm.get("canon_lot_size", LOT_SIZES[sid])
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
		var st := _FaunaBuildState.new(world, pal, prof, norm, origin, canon_lot)
		_dispatch_species(sid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 8, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _FaunaBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot)
	_dispatch_species(sid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_species(sid: StringName, st: _FaunaBuildState) -> void:
	var _qt := ValleyLife.QB()
	_dispatch_species_q104(sid, st)
	ValleyLife.QE("fauna_voxel_builder._dispatch_species", _qt)


static func _dispatch_species_q104(sid: StringName, st: _FaunaBuildState) -> void:
	match sid:
		&"red_stag":
			_build_red_stag(st)
		&"timber_wolf":
			_build_timber_wolf(st)
		&"woolly_sheep":
			_build_woolly_sheep(st)
		&"wild_boar":
			_build_wild_boar(st)
		&"river_trout_shoal":
			_build_river_trout_shoal(st)
		&"marsh_heron":
			_build_marsh_heron(st)


# ===================================================================== 1. red_stag

static func _build_red_stag(st: _FaunaBuildState) -> void:
	var _qt := ValleyLife.QB()
	_build_red_stag_q104(st)
	ValleyLife.QE("fauna_voxel_builder._build_red_stag", _qt)


static func _build_red_stag_q104(st: _FaunaBuildState) -> void:
	var seed_v: int = int(st.plan["seed"])
	st.fill_ground_pad(&"grass")

	# Sunlit raised grazing meadow plinth & mossy limestone outcrop (6-connected from y=-1!)
	for lz in range(18, 58):
		for lx in range(16, 62):
			var d := Vector2((float(lx) - 38.0) / 22.0, (float(lz) - 39.0) / 18.0).length()
			if d <= 1.0:
				var h := 2 if d <= 0.68 else 1
				for ly in range(0, h):
					var is_rim := d > 0.72 and ly == 0 and VoxelVolume.hash3(lx + seed_v, 3, lz) > 0.52
					st.put_g(lx, ly, lz, &"stone" if is_rim else (&"grass" if ly == h - 1 else &"dirt"))

	# Mossy meadow outcrop rock + young oak sapling in rear-left corner framing the stag!
	_build_mossy_rock(st, 15, 0, 22, 5, 4, &"stone", &"moss")
	_build_mossy_rock(st, 58, 0, 22, 4, 3, &"stone", &"moss")
	_build_meadow_sapling(st, 16, 0, 16, 22, seed_v)

	# Meadow grass tufts & colourful buttercups/poppies around plinth
	_scatter_meadow_flora(st, 8, 68, 8, 68, seed_v, Vector2(38.0, 39.0), 15.0)

	# --- HERO RED STAG standing proudly on meadow plinth (fy = 2, facing +X) ---
	var fy := 2
	var cz := 39

	# 1) Four slender grounded legs with dark cloven hooves (stride stance!)
	_build_stag_leg(st, 25, fy, cz - 3, 13, 0)  # rear left
	_build_stag_leg(st, 28, fy, cz + 3, 13, 1)  # rear right (stepped slightly forward)
	_build_stag_leg(st, 43, fy, cz - 3, 13, 1)  # front left
	_build_stag_leg(st, 45, fy, cz + 3, 13, 0)  # front right

	# 2) Sculpted Barrel Torso with dappled chestnut coat, cream belly & pale rump patch
	for ly in range(fy + 11, fy + 22):
		for lz in range(cz - 5, cz + 6):
			for lx in range(23, 49):
				var nx := (float(lx) - 36.0) / 13.0
				var ny := (float(ly) - float(fy + 16)) / 5.2
				var nz := (float(lz) - float(cz)) / 4.8
				var ell := nx * nx + ny * ny + nz * nz
				if ell > 1.0:
					continue
				var g: StringName = &"stag_coat"
				var idx := -1
				if ly <= fy + 13 and absf(nz) < 0.72:
					g = &"stag_belly"
					idx = 0
				elif lx <= 25 and ly >= fy + 15:
					g = &"stag_belly"
					idx = 1
				elif lx >= 43 and ly <= fy + 18:
					g = &"stag_mane"
					idx = 0 if VoxelVolume.value_noise(float(lx) * 0.35, float(ly) * 0.35, 11) > 0.5 else 1
				elif ly >= fy + 16 and ly <= fy + 19 and absi(lz - cz) >= 3 and lx >= 27 and lx <= 41:
					# Classic woodland stag dappled cream spots!
					if posmod(lx * 3 + ly * 5 + lz * 7, 11) == 0:
						g = &"stag_dapple"
						idx = 0
					else:
						idx = 0 if ly <= fy + 17 else 1
				else:
					idx = 2 if ly >= fy + 20 else (1 if VoxelVolume.value_noise(float(lx) * 0.25, float(ly) * 0.25, 3) > 0.52 else 0)
				st.put_g(lx, ly, lz, g, idx)

	# Short tufted bobtail at rump
	st.fill_box_g(Vector3i(21, fy + 16, cz - 1), Vector3i(23, fy + 18, cz + 1), &"stag_belly", 0)
	st.put_g(21, fy + 19, cz, &"stag_coat", 2)

	# 3) Graceful Arched Neck with Shaggy Dark Chest Mane Ruff
	for step in range(0, 11):
		var t := float(step) / 10.0
		var nx_c := roundi(lerpf(45.0, 50.0, t))
		var ny_c := fy + 19 + step
		var rad_x := 3 if step < 4 else 2
		var rad_z := 3 if step < 3 else 2
		for dz in range(-rad_z, rad_z + 1):
			for dx in range(-rad_x, rad_x + 1):
				if absi(dx) == rad_x and absi(dz) == rad_z:
					continue
				var is_ruff := step < 5 and dx >= rad_x - 1
				var is_throat := step >= 5 and dx == rad_x and absi(dz) <= 1
				var g: StringName = &"stag_mane" if is_ruff else (&"stag_belly" if is_throat else &"stag_coat")
				st.put_g(nx_c + dx, ny_c, cz + dz, g, 0 if is_ruff else posmod(nx_c + ny_c, 2))

	# 4) Noble Sculpted Stag Head, Tapered Muzzle, Alert Eyes & Leaf-Shaped Ears
	# Cranium
	st.fill_box_g(Vector3i(48, fy + 27, cz - 2), Vector3i(54, fy + 31, cz + 2), &"stag_coat", 1)
	st.fill_box_g(Vector3i(49, fy + 31, cz - 2), Vector3i(53, fy + 32, cz + 2), &"stag_coat", 2)
	# Tapered muzzle extending to x=59
	st.fill_box_g(Vector3i(54, fy + 26, cz - 1), Vector3i(58, fy + 29, cz + 1), &"stag_coat", 0)
	st.fill_box_g(Vector3i(55, fy + 26, cz - 1), Vector3i(58, fy + 26, cz + 1), &"stag_belly", 0)
	# Glossy dark nose tip
	st.fill_box_g(Vector3i(59, fy + 27, cz - 1), Vector3i(59, fy + 28, cz + 1), &"hoof", 0)
	# Bright expressive dark eyes with subtle pale brow rim
	st.put_g(53, fy + 29, cz - 2, &"dark", 0)
	st.put_g(53, fy + 29, cz + 2, &"dark", 0)
	st.put_g(53, fy + 30, cz - 2, &"stag_dapple", 0)
	st.put_g(53, fy + 30, cz + 2, &"stag_dapple", 0)
	# Alert leaf-shaped ears angled gently outward & back
	for sgn: int in [-1, 1]:
		st.line6_g(Vector3i(48, fy + 31, cz + sgn * 2), Vector3i(45, fy + 35, cz + sgn * 5), &"stag_coat", 1)
		st.line6_g(Vector3i(49, fy + 31, cz + sgn * 2), Vector3i(46, fy + 34, cz + sgn * 4), &"stag_dapple", 0)

	# 5) Royal Branching Ivory-Tan Antler Rack (strictly 6-connected via line6_g!)
	for sgn: int in [-1, 1]:
		var ped := Vector3i(50, fy + 32, cz + sgn * 2)
		var b1 := Vector3i(49, fy + 36, cz + sgn * 4)
		var b2 := Vector3i(46, fy + 40, cz + sgn * 8)
		var b3 := Vector3i(44, fy + 44, cz + sgn * 10)
		var crown_a := Vector3i(41, fy + 47, cz + sgn * 11)
		var crown_b := Vector3i(48, fy + 47, cz + sgn * 12)
		var crown_c := Vector3i(45, fy + 48, cz + sgn * 8)
		# Main beam (thickened at pedicle base for royal weight!)
		st.put_g(ped.x + 1, ped.y, ped.z, &"antler", 1)
		st.line6_g(ped, b1, &"antler", 1)
		st.line6_g(b1, b2, &"antler", 0)
		st.line6_g(b2, b3, &"antler", 0)
		# Forward sweeping brow tine & trez tine
		st.line6_g(Vector3i(49, fy + 34, cz + sgn * 3), Vector3i(55, fy + 36, cz + sgn * 5), &"antler", 2)
		st.line6_g(b1, Vector3i(54, fy + 40, cz + sgn * 6), &"antler", 2)
		# Royal triple-point crown fork!
		st.line6_g(b3, crown_a, &"antler", 2)
		st.line6_g(b3, crown_b, &"antler", 2)
		st.line6_g(b2, crown_c, &"antler", 2)

	st.anchors[&"animal_center"] = st.wp(38, fy + 18, cz)
	st.anchors[&"head"] = st.wp(53, fy + 29, cz)
	st.anchors[&"antler_crown"] = st.wp(46, fy + 46, cz)


static func _build_stag_leg(st: _FaunaBuildState, x: int, fy: int, z: int, h: int, shade: int) -> void:
	var _qt := ValleyLife.QB()
	_build_stag_leg_q104(st, x, fy, z, h, shade)
	ValleyLife.QE("fauna_voxel_builder._build_stag_leg", _qt)


static func _build_stag_leg_q104(st: _FaunaBuildState, x: int, fy: int, z: int, h: int, shade: int) -> void:
	# Grounded dark hoof
	st.fill_box_g(Vector3i(x, fy, z), Vector3i(x + 1, fy + 1, z), &"hoof", 0)
	# Slender lower shin
	st.fill_box_g(Vector3i(x, fy + 2, z), Vector3i(x + 1, fy + h - 4, z), &"stag_coat", shade)
	# Upper muscular leg connecting cleanly into torso
	st.fill_box_g(Vector3i(x - 1, fy + h - 3, z), Vector3i(x + 1, fy + h, z), &"stag_coat", 0)


# ===================================================================== 2. timber_wolf

static func _build_timber_wolf(st: _FaunaBuildState) -> void:
	var _qt := ValleyLife.QB()
	_build_timber_wolf_q104(st)
	ValleyLife.QE("fauna_voxel_builder._build_timber_wolf", _qt)


static func _build_timber_wolf_q104(st: _FaunaBuildState) -> void:
	var seed_v: int = int(st.plan["seed"])
	st.fill_ground_pad(&"grass")

	# Cool highland pine-needle & rocky granite forest clearing
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			var h := VoxelVolume.hash3(lx + seed_v, 7, lz)
			if lz < 34 and lx < 42 and h > 0.35:
				st.put_g(lx, -1, lz, &"granite" if h > 0.65 else &"stone")
			elif h > 0.58:
				st.put_g(lx, -1, lz, &"litter" if h > 0.78 else &"moss")

	# Mossy Granite Rock Den in back-left (x=6..34, z=8..32, y=0..21) clearly framing behind wolf!
	_build_wolf_rock_den(st, 20, 0, 19)

	# Flanking Upland Pine Saplings & Forest Ferns
	_build_upland_pine(st, 58, 0, 16, 26, seed_v + 5)
	_build_upland_pine(st, 12, 0, 56, 20, seed_v + 13)
	_build_arching_fern(st, 36, 0, 28, 6, 1, 1)
	_build_arching_fern(st, 16, 0, 38, 6, 1, 0)
	_build_mossy_rock(st, 58, 0, 54, 4, 3, &"granite", &"moss")

	# --- HERO TIMBER WOLF in low muscular stalking prowl (fy = 0, x=24..63, cz=46, facing +X) ---
	var fy := 0
	var cz := 46

	# 1) Four muscular legs in stalking crouch stride (grounded firmly at y=0!)
	_build_wolf_leg(st, 27, fy, cz - 3, 10, 0)  # rear left back
	_build_wolf_leg(st, 31, fy, cz + 3, 10, 1)  # rear right forward
	_build_wolf_leg(st, 46, fy, cz - 3, 10, 1)  # front left planted
	_build_wolf_leg(st, 50, fy, cz + 3, 9,  0)  # front right crouching low ahead

	# 2) Lean Muscular Torso with Dark Dorsal Saddle & Frosty Silver Chest Ruff (painterly fur!)
	for ly in range(fy + 8, fy + 19):
		for lz in range(cz - 4, cz + 5):
			for lx in range(26, 52):
				var is_front := lx >= 40
				var yc := float(fy + 13)
				var ry := 4.8 if is_front else 3.7
				var rz := 4.4 if is_front else 3.6
				var nx := (float(lx) - 39.0) / 13.5
				var ny := (float(ly) - yc) / ry
				var nz := (float(lz) - float(cz)) / rz
				if nx * nx * 0.85 + ny * ny + nz * nz > 1.0:
					continue
				var vn := VoxelVolume.value_noise(float(lx) * 0.22, float(ly) * 0.30 + float(lz) * 0.18, 23)
				var g: StringName = &"wolf_grey"
				var idx := 1 if vn > 0.62 else (2 if vn < 0.30 else 0)
				if ly >= fy + 16 and absi(lz - cz) <= 2:
					g = &"wolf_dark"
					idx = 0 if ly >= fy + 17 else 1
				elif ly <= fy + 10 or (lx >= 47 and ly <= fy + 13 and absi(lz - cz) <= 2):
					g = &"wolf_light"
					idx = 0 if vn > 0.45 else 2
				st.put_g(lx, ly, lz, g, idx)

	# Raised shoulder hackles along upper back (prowling silhouette!)
	for lx in range(38, 49):
		var h_off := 1 if posmod(lx, 2) == 0 else 0
		st.fill_box_g(Vector3i(lx, fy + 17, cz - 1), Vector3i(lx, fy + 18 + h_off, cz + 1), &"wolf_dark", 0)

	# 3) Bushy Sweeping Tufted Tail (6-connected sweeping cleanly out behind rump!)
	var tail_pts := [
		Vector3i(26, fy + 14, cz),
		Vector3i(22, fy + 13, cz - 1),
		Vector3i(17, fy + 12, cz - 2),
		Vector3i(13, fy + 13, cz - 2),
		Vector3i(10, fy + 14, cz - 1),
	]
	for ti in range(tail_pts.size() - 1):
		var a: Vector3i = tail_pts[ti]
		var b: Vector3i = tail_pts[ti + 1]
		var is_tip := ti == tail_pts.size() - 2
		st.line6_g(a, b, &"wolf_dark" if is_tip else &"wolf_grey", 0)
		st.line6_g(a + Vector3i(0, 1, 0), b + Vector3i(0, 1, 0), &"wolf_dark" if is_tip else &"wolf_dark", 1)
		st.line6_g(a + Vector3i(0, -1, 0), b + Vector3i(0, -1, 0), &"wolf_light", 0)
		if ti < 3:
			st.line6_g(a + Vector3i(0, 0, 1), b + Vector3i(0, 0, 1), &"wolf_grey", 1)
			st.line6_g(a + Vector3i(0, 0, -1), b + Vector3i(0, 0, -1), &"wolf_grey", 2)

	# 4) Thick Ruffed Neck, Broad Wolf Skull, Snarling Muzzle, Keen Amber Eyes & Pointed Ears
	# Ruffed neck leaning forward & slightly low in stalking stance
	st.fill_box_g(Vector3i(49, fy + 11, cz - 3), Vector3i(54, fy + 18, cz + 3), &"wolf_grey", 0)
	st.fill_box_g(Vector3i(50, fy + 11, cz - 2), Vector3i(54, fy + 14, cz + 2), &"wolf_light", 1)
	st.fill_box_g(Vector3i(49, fy + 17, cz - 2), Vector3i(53, fy + 19, cz + 2), &"wolf_dark", 0)

	# Broad cranium & cheek ruffs
	st.fill_box_g(Vector3i(53, fy + 13, cz - 3), Vector3i(58, fy + 19, cz + 3), &"wolf_grey", 1)
	st.fill_box_g(Vector3i(53, fy + 19, cz - 2), Vector3i(57, fy + 20, cz + 2), &"wolf_dark", 0)
	st.fill_box_g(Vector3i(54, fy + 13, cz - 3), Vector3i(57, fy + 15, cz + 3), &"wolf_light", 0)

	# Elongated sharp muzzle + dark nose + slight open fang glint
	st.fill_box_g(Vector3i(58, fy + 15, cz - 1), Vector3i(63, fy + 17, cz + 1), &"wolf_grey", 2)
	st.fill_box_g(Vector3i(58, fy + 14, cz - 1), Vector3i(62, fy + 14, cz + 1), &"wolf_light", 1)
	st.fill_box_g(Vector3i(58, fy + 13, cz - 1), Vector3i(62, fy + 13, cz + 1), &"wolf_dark", 2) # jaw line
	st.put_g(61, fy + 14, cz - 1, &"ivory", 0) # tiny white fangs!
	st.put_g(61, fy + 14, cz + 1, &"ivory", 0)
	st.fill_box_g(Vector3i(64, fy + 16, cz - 1), Vector3i(64, fy + 17, cz + 1), &"hoof", 0) # black wet nose

	# Keen glowing amber predator eyes!
	st.put_g(57, fy + 18, cz - 3, &"wolf_eye", 0)
	st.put_g(57, fy + 18, cz + 3, &"wolf_eye", 0)
	st.put_g(58, fy + 18, cz - 2, &"wolf_eye", 1)
	st.put_g(58, fy + 18, cz + 2, &"wolf_eye", 1)

	# Tall upright pointed wolf ears with frosty inner fur
	for sgn: int in [-1, 1]:
		st.fill_box_g(Vector3i(53, fy + 20, cz + sgn * 2), Vector3i(55, fy + 22, cz + sgn * 3), &"wolf_dark", 0)
		st.put_g(55, fy + 21, cz + sgn * 2, &"wolf_light", 1)
		st.put_g(54, fy + 23, cz + sgn * 3, &"wolf_dark", 0)
		st.put_g(54, fy + 24, cz + sgn * 3, &"wolf_dark", 2)

	st.anchors[&"animal_center"] = st.wp(40, fy + 13, cz)
	st.anchors[&"head"] = st.wp(58, fy + 17, cz)
	st.anchors[&"den_mouth"] = st.wp(22, 6, 30)


static func _build_wolf_leg(st: _FaunaBuildState, x: int, fy: int, z: int, h: int, shade: int) -> void:
	var _qt := ValleyLife.QB()
	_build_wolf_leg_q104(st, x, fy, z, h, shade)
	ValleyLife.QE("fauna_voxel_builder._build_wolf_leg", _qt)


static func _build_wolf_leg_q104(st: _FaunaBuildState, x: int, fy: int, z: int, h: int, shade: int) -> void:
	# Grounded silver-furred wolf paw extending 1 vox forward
	st.fill_box_g(Vector3i(x, fy, z), Vector3i(x + 2, fy + 1, z + 1), &"wolf_light", 0)
	st.put_g(x + 2, fy, z, &"hoof", 0)
	# Muscular slate leg
	st.fill_box_g(Vector3i(x, fy + 2, z), Vector3i(x + 1, fy + h, z + 1), &"wolf_grey", shade)


static func _build_wolf_rock_den(st: _FaunaBuildState, cx: int, fy: int, cz: int) -> void:
	var _qt := ValleyLife.QB()
	_build_wolf_rock_den_q104(st, cx, fy, cz)
	ValleyLife.QE("fauna_voxel_builder._build_wolf_rock_den", _qt)


static func _build_wolf_rock_den_q104(st: _FaunaBuildState, cx: int, fy: int, cz: int) -> void:
	# Layered granite boulder den with hollow dark entrance facing south-east (+Z/+X) & lush mossy crown!
	# Column-monotone dome profile guarantees 100% 6-connected rocky overhang with 0 orphan voxels.
	for dz in range(-12, 13):
		for dx in range(-13, 14):
			var nx := float(dx) / 13.0
			var nz := float(dz) / 12.0
			var r2 := nx * nx + nz * nz
			var edge_j := (VoxelVolume.hash3(cx + dx, 7, cz + dz) - 0.5) * 0.12
			if r2 > 1.0 + edge_j:
				continue
			var col_h := clampi(roundi(20.0 * sqrt(maxf(0.0, 1.0 - minf(0.98, r2)))), 2, 21)
			for ly in range(0, col_h):
				# Carve inviting dark shadowed den mouth facing +Z (dz >= 2, |dx| <= 5, ly < 10)
				if dz >= 2 and absi(dx) <= 5 and ly < 10 and (dx * dx + (ly - 2) * (ly - 2) < 34):
					if dz == 2:
						st.put_g(cx + dx, fy + ly, cz + dz, &"dark", 0)
					continue
				var is_top_moss := (ly >= col_h - 3 and col_h >= 12) or (ly >= col_h - 2 and dz < 0 and VoxelVolume.hash3(cx + dx, 19, cz + dz) > 0.58)
				if is_top_moss:
					st.put_g(cx + dx, fy + ly, cz + dz, &"moss", posmod(dx + dz, 3))
				else:
					var p := st.wp(cx + dx, fy + ly, cz + dz)
					st.put_w(p, Masonry.rubble(st.pal, p.x, p.y, p.z, &"granite"))
	# Grounded scattered bones beside den mouth
	st.fill_box_g(Vector3i(cx + 8, fy, cz + 11), Vector3i(cx + 12, fy, cz + 11), &"ivory", 1)
	st.put_g(cx + 8, fy, cz + 12, &"ivory", 0)
	st.put_g(cx + 12, fy, cz + 10, &"ivory", 0)


# ===================================================================== 3. woolly_sheep

static func _build_woolly_sheep(st: _FaunaBuildState) -> void:
	var _qt := ValleyLife.QB()
	_build_woolly_sheep_q104(st)
	ValleyLife.QE("fauna_voxel_builder._build_woolly_sheep", _qt)


static func _build_woolly_sheep_q104(st: _FaunaBuildState) -> void:
	var seed_v: int = int(st.plan["seed"])
	st.fill_ground_pad(&"grass")

	# Rustic mossy drystone pasture wall + weathered oak fence posts along north edge (z=14..20)
	for lx in range(8, 68):
		var wall_h := 9 + (1 if posmod(lx / 5, 2) == 0 else 0)
		for ly in range(0, wall_h):
			for lz in range(15, 20):
				if ly == wall_h - 1 and (lz == 15 or lz == 19) and VoxelVolume.hash3(lx, ly, lz) > 0.45:
					continue
				var is_moss := ly >= wall_h - 2 and VoxelVolume.hash3(lx + seed_v, 11, lz) > 0.62
				if is_moss:
					st.put_g(lx, ly, lz, &"moss", posmod(lx + lz, 3))
				else:
					var p := st.wp(lx, ly, lz)
					st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"stone"))
	# Split-oak shepherd fence posts & top rail flanking wall ends
	for px: int in [8, 66]:
		st.fill_box_g(Vector3i(px, 0, 16), Vector3i(px + 1, 14, 17), &"oak", 0)
	st.fill_box_g(Vector3i(10, 12, 16), Vector3i(65, 13, 16), &"plank", 0)

	# Cheerful meadow wildflowers & grass tufts around the flock
	_scatter_meadow_flora(st, 8, 68, 22, 68, seed_v + 41, Vector2(36.0, 44.0), 14.0)

	# --- HERO FLUFFY WOOLLY SHEEP (EWE) at x=20..52, cz=44, facing +X ---
	var fy := 0
	var cz := 44

	# 1) Four grounded charcoal-dark legs & cloven hooves
	for lx: int in [25, 40]:
		for lz: int in [cz - 4, cz + 3]:
			st.fill_box_g(Vector3i(lx, fy, lz), Vector3i(lx + 1, fy + 1, lz + 1), &"hoof", 0)
			st.fill_box_g(Vector3i(lx, fy + 2, lz), Vector3i(lx + 1, fy + 8, lz + 1), &"sheep_dark", 0)

	# 2) Ultra-Fluffy Billowing Cream Fleece Body (sculpted puffy wool lobes!)
	_fill_ellipsoid_wool(st, Vector3(33.5, 13.5, float(cz)), Vector3(12.5, 7.6, 8.2), seed_v)
	# Overlapping sculptural wool puffs along back, shoulders, flanks & rump for unmistakable fluffiness!
	var wool_puffs := [
		[Vector3(24.0, 14.5, float(cz)), 5.0],
		[Vector3(29.0, 16.5, float(cz - 4)), 4.6],
		[Vector3(29.0, 16.5, float(cz + 4)), 4.6],
		[Vector3(36.0, 17.0, float(cz - 4)), 4.8],
		[Vector3(36.0, 17.0, float(cz + 4)), 4.8],
		[Vector3(42.0, 15.5, float(cz)), 5.2],
		[Vector3(33.5, 19.0, float(cz)), 5.0],
	]
	for puff: Array in wool_puffs:
		var c: Vector3 = puff[0]
		var r: float = float(puff[1])
		_fill_ellipsoid_wool(st, c, Vector3(r, r * 0.85, r * 0.9), seed_v + int(c.x))

	# Cute fluffy woolly bobtail at rear
	_fill_ellipsoid_wool(st, Vector3(20.0, 12.5, float(cz)), Vector3(3.2, 3.0, 2.8), seed_v + 9)

	# 3) Contrasting Charcoal-Dark Face, Sweet Eyes, Woolly Topknot & Floppy Ears!
	# Neck bridge & dark head emerging from front fleece
	st.fill_box_g(Vector3i(44, fy + 12, cz - 3), Vector3i(52, fy + 19, cz + 3), &"sheep_dark", 0)
	st.fill_box_g(Vector3i(51, fy + 12, cz - 2), Vector3i(54, fy + 17, cz + 2), &"sheep_dark", 1)
	# Soft grey-pink muzzle nose & gentle smile line
	st.fill_box_g(Vector3i(54, fy + 13, cz - 1), Vector3i(55, fy + 15, cz + 1), &"sheep_nose", 0)
	st.put_g(55, fy + 14, cz - 1, &"sheep_dark", 2)
	st.put_g(55, fy + 14, cz + 1, &"sheep_dark", 2)
	# Charming creamy wool topknot crest on forehead!
	_fill_ellipsoid_wool(st, Vector3(47.5, 20.5, float(cz)), Vector3(3.4, 2.2, 3.2), seed_v + 77)
	# Bright warm eyes
	st.put_g(50, fy + 17, cz - 3, &"sheep_eye", 1)
	st.put_g(50, fy + 17, cz + 3, &"sheep_eye", 1)
	st.put_g(51, fy + 17, cz - 3, &"dark", 0)
	st.put_g(51, fy + 17, cz + 3, &"dark", 0)
	# Cute drooping floppy charcoal ears (6-connected!)
	for sgn: int in [-1, 1]:
		st.line6_g(Vector3i(47, fy + 17, cz + sgn * 3), Vector3i(46, fy + 16, cz + sgn * 6), &"sheep_dark", 0)
		st.line6_g(Vector3i(48, fy + 17, cz + sgn * 3), Vector3i(47, fy + 15, cz + sgn * 6), &"sheep_dark", 1)

	# --- COMPANION GRAZING LAMB (x=54..68, z=28..35, clearly separated from ewe's muzzle!) ---
	var lcz := 31
	for lx: int in [56, 63]:
		for lz: int in [lcz - 2, lcz + 1]:
			st.fill_box_g(Vector3i(lx, 0, lz), Vector3i(lx, 4, lz), &"sheep_dark", 0)
	_fill_ellipsoid_wool(st, Vector3(59.5, 7.5, float(lcz)), Vector3(5.6, 4.0, 4.0), seed_v + 123)
	# Cute grazing dark head lowered toward buttercup tuft
	st.line6_g(Vector3i(64, 7, lcz), Vector3i(67, 5, lcz), &"sheep_dark", 0)
	st.fill_box_g(Vector3i(65, 4, lcz - 1), Vector3i(68, 7, lcz + 1), &"sheep_dark", 0)
	st.fill_box_g(Vector3i(65, 7, lcz - 1), Vector3i(67, 8, lcz + 1), &"sheep_wool", 0)
	st.put_g(67, 6, lcz - 1, &"sheep_eye", 1)
	st.put_g(67, 6, lcz + 1, &"sheep_eye", 1)
	st.put_g(66, 6, lcz - 2, &"sheep_dark", 1)
	st.put_g(66, 6, lcz + 2, &"sheep_dark", 1)
	# Clover tuft right by lamb's nose
	st.put_g(70, 0, lcz, &"flower", 1)
	st.put_g(69, 0, lcz + 1, &"tuft", 0)

	st.anchors[&"animal_center"] = st.wp(34, 13, cz)
	st.anchors[&"head"] = st.wp(51, 16, cz)
	st.anchors[&"lamb"] = st.wp(55, 7, lcz)


static func _fill_ellipsoid_wool(st: _FaunaBuildState, center: Vector3, radii: Vector3, seed_v: int) -> void:
	var _qt := ValleyLife.QB()
	_fill_ellipsoid_wool_q104(st, center, radii, seed_v)
	ValleyLife.QE("fauna_voxel_builder._fill_ellipsoid_wool", _qt)


static func _fill_ellipsoid_wool_q104(st: _FaunaBuildState, center: Vector3, radii: Vector3, seed_v: int) -> void:
	var x0 := floori(center.x - radii.x)
	var x1 := ceili(center.x + radii.x)
	var y0 := floori(center.y - radii.y)
	var y1 := ceili(center.y + radii.y)
	var z0 := floori(center.z - radii.z)
	var z1 := ceili(center.z + radii.z)
	for y in range(y0, y1 + 1):
		var ny := (float(y) - center.y) / maxf(1.0, radii.y)
		for z in range(z0, z1 + 1):
			var nz := (float(z) - center.z) / maxf(1.0, radii.z)
			for x in range(x0, x1 + 1):
				var nx := (float(x) - center.x) / maxf(1.0, radii.x)
				var h := VoxelVolume.hash3(x + seed_v, y, z)
				if nx * nx + ny * ny + nz * nz <= 0.95 + h * 0.14:
					var shade := 3 if (ny > 0.45 and h > 0.35) else (2 if ny < -0.35 else (0 if h > 0.45 else 1))
					st.put_g(x, y, z, &"sheep_wool", shade)


# ===================================================================== 4. wild_boar

static func _build_wild_boar(st: _FaunaBuildState) -> void:
	var _qt := ValleyLife.QB()
	_build_wild_boar_q104(st)
	ValleyLife.QE("fauna_voxel_builder._build_wild_boar", _qt)


static func _build_wild_boar_q104(st: _FaunaBuildState) -> void:
	var seed_v: int = int(st.plan["seed"])
	st.fill_ground_pad(&"grass")

	# Woodland loam, russet leaf litter & churned mud rooting patch beneath the boar's snout!
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			var d_mud := Vector2(float(lx - 56), float(lz - 40)).length()
			var h := VoxelVolume.hash3(lx + seed_v, 13, lz)
			if d_mud <= 11.0:
				st.put_g(lx, -1, lz, &"mud" if h > 0.25 else &"soil")
			elif h > 0.48:
				st.put_g(lx, -1, lz, &"litter" if h > 0.68 else &"moss")
	# Small upturned root mound & unearthed truffle right in front of snout (x=59..62, z=39..41)
	st.fill_box_g(Vector3i(59, 0, 38), Vector3i(62, 1, 41), &"mud", 0)
	st.put_g(60, 2, 40, &"soil", 0)

	# Mossy Fallen Forest Oak Log + Spotted Woodland Mushrooms behind boar (x=10..46, z=15..22, y=0..7)
	for lx in range(10, 47):
		for ly in range(0, 7):
			for lz in range(15, 22):
				var d := Vector2(float(ly - 3), float(lz - 18)).length()
				if d <= 3.3:
					var is_moss := ly >= 5 and VoxelVolume.hash3(lx + seed_v, 3, lz) > 0.38
					var is_cut := lx == 10 or lx == 46
					st.put_g(lx, ly, lz, &"moss" if is_moss else (&"plank" if is_cut else &"bark"), posmod(lx + ly, 2))
	# Red-capped & brown woodland mushrooms sprouting on the log & forest floor
	_build_mushroom(st, 22, 6, 18, true)
	_build_mushroom(st, 35, 6, 17, true)
	_build_mushroom(st, 17, 0, 27, false)
	_build_mushroom(st, 52, 0, 24, true)

	# Lush Arching 6-Connected Forest Ferns framing the rooting boar!
	_build_arching_fern(st, 15, 0, 48, 8, 1, 1)
	_build_arching_fern(st, 22, 0, 56, 7, 1, -1)
	_build_arching_fern(st, 56, 0, 18, 8, -1, 1)
	_build_arching_fern(st, 60, 0, 56, 7, -1, -1)

	# --- HERO BRISTLED TUSKED WILD BOAR (fy = 0, x=21..59, cz=40, facing +X rooting stance!) ---
	var fy := 0
	var cz := 40

	# 1) Four sturdy short legs with muddy cloven hooves (anchored solidly into torso core!)
	for lx: int in [25, 43]:
		for lz: int in [cz - 4, cz + 3]:
			st.fill_box_g(Vector3i(lx, fy, lz), Vector3i(lx + 1, fy + 1, lz + 1), &"hoof", 0)
			st.fill_box_g(Vector3i(lx, fy + 2, lz), Vector3i(lx + 2, fy + 11, lz + 1), &"boar_fur", 2)

	# 2) Heavy Muscular Barrel Torso (deeper high shoulders tapering cleanly to rump!)
	for ly in range(fy + 6, fy + 21):
		for lz in range(cz - 6, cz + 7):
			for lx in range(22, 49):
				var shoulder_boost := clampf((float(lx) - 24.0) / 22.0, 0.0, 1.0) * 1.6
				var yc := float(fy + 12) + shoulder_boost * 0.65
				var ry := 5.6 + shoulder_boost * 0.85
				var rz := 5.4 + shoulder_boost * 0.55
				var nx := (float(lx) - 35.5) / 13.8
				var ny := (float(ly) - yc) / ry
				var nz := (float(lz) - float(cz)) / rz
				if nx * nx + ny * ny + nz * nz > 1.0:
					continue
				var vn := VoxelVolume.value_noise(float(lx) * 0.24, float(ly) * 0.28 + float(lz) * 0.16, 37)
				var is_mud_belly := ly <= fy + 8 and vn > 0.56
				var g: StringName = &"mud" if is_mud_belly else &"boar_fur"
				var idx := 2 if ly >= fy + 17 else (1 if vn > 0.62 else (0 if vn > 0.34 else 2))
				st.put_g(lx, ly, lz, g, idx)

	# 3) Signature Spiky Bristled Dorsal Mohawk Crest along spine!
	for lx in range(25, 49):
		var crest_h := 2 + (1 if posmod(lx, 3) == 0 else 0) + (1 if lx >= 38 and lx <= 46 else 0)
		var base_y := fy + 18 + (1 if lx >= 36 else 0)
		st.fill_box_g(Vector3i(lx, base_y - 4, cz - 1), Vector3i(lx, base_y + crest_h - 1, cz + 1), &"boar_crest", posmod(lx, 2))
		st.put_g(lx, base_y + crest_h, cz, &"boar_crest", 0)

	# Curled tufted tail at rear (6-connected!)
	st.line6_g(Vector3i(22, fy + 13, cz), Vector3i(19, fy + 14, cz + 1), &"boar_fur", 2)
	st.line6_g(Vector3i(19, fy + 14, cz + 1), Vector3i(18, fy + 11, cz), &"boar_crest", 0)
	st.put_g(18, fy + 10, cz, &"boar_crest", 1)

	# 4) Massive Sloped Wedge Head, Flat Pink-Grey Rooting Snout & Curving Ivory Tusks!
	# Broad sloping brow angling downward in dynamic rooting pose
	for step in range(0, 10):
		var t := float(step) / 9.0
		var lx := 47 + step
		var cy := roundi(lerpf(float(fy + 14), float(fy + 9), t))
		var rx := roundi(lerpf(4.8, 2.2, t))
		var ry := roundi(lerpf(4.5, 2.0, t))
		for dy in range(-ry, ry + 1):
			for dz in range(-rx, rx + 1):
				if absi(dy) == ry and absi(dz) == rx and step >= 2:
					continue
				st.put_g(lx, cy + dy, cz + dz, &"boar_fur", 0 if dy > 0 else 2)
	# Flat oval pink-grey rooting snout disc with two dark nostrils
	st.fill_box_g(Vector3i(57, fy + 7, cz - 2), Vector3i(58, fy + 11, cz + 2), &"boar_snout", 0)
	st.put_g(58, fy + 9, cz - 1, &"dark", 0)
	st.put_g(58, fy + 9, cz + 1, &"dark", 0)

	# Prominent Upward-Curving Ivory Tusks (strictly 6-connected via line6_g!)
	for sgn: int in [-1, 1]:
		var jaw := Vector3i(52, fy + 9, cz + sgn * 2)
		var mid := Vector3i(56, fy + 9, cz + sgn * 5)
		var tip := Vector3i(57, fy + 14, cz + sgn * 5)
		st.line6_g(jaw, mid, &"ivory", 1)
		st.line6_g(mid, tip, &"ivory", 0)
		st.put_g(mid.x, mid.y + 1, mid.z, &"ivory", 0)

	# Fierce little eyes & tufted pointed boar ears
	st.put_g(51, fy + 14, cz - 4, &"dark", 0)
	st.put_g(51, fy + 14, cz + 4, &"dark", 0)
	st.put_g(51, fy + 15, cz - 4, &"boar_crest", 0)
	st.put_g(51, fy + 15, cz + 4, &"boar_crest", 0)
	for sgn: int in [-1, 1]:
		st.fill_box_g(Vector3i(46, fy + 15, cz + sgn * 3), Vector3i(48, fy + 21, cz + sgn * 4), &"boar_fur", 2)
		st.put_g(47, fy + 22, cz + sgn * 4, &"boar_crest", 0)

	st.anchors[&"animal_center"] = st.wp(36, fy + 13, cz)
	st.anchors[&"snout"] = st.wp(58, fy + 9, cz)
	st.anchors[&"log"] = st.wp(28, 6, 18)


static func _build_mushroom(st: _FaunaBuildState, cx: int, fy: int, cz: int, is_red: bool) -> void:
	var _qt := ValleyLife.QB()
	_build_mushroom_q104(st, cx, fy, cz, is_red)
	ValleyLife.QE("fauna_voxel_builder._build_mushroom", _qt)


static func _build_mushroom_q104(st: _FaunaBuildState, cx: int, fy: int, cz: int, is_red: bool) -> void:
	st.fill_box_g(Vector3i(cx, fy, cz), Vector3i(cx, fy + 2, cz), &"stem", 0)
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			if absi(dx) + absi(dz) <= 2:
				var is_spot := is_red and ((dx == 0 and dz == 0) or (absi(dx) == 1 and absi(dz) == 1))
				var g: StringName = &"mush_cap" if is_red else &"capbrown"
				var idx := 2 if is_spot else (0 if absi(dx) + absi(dz) == 2 else 1)
				st.put_g(cx + dx, fy + 3, cz + dz, g, idx)
	st.put_g(cx, fy + 4, cz, &"mush_cap" if is_red else &"capbrown", 0)


static func _build_arching_fern(st: _FaunaBuildState, cx: int, fy: int, cz: int, span: int, dir_x: int, dir_z: int) -> void:
	var _qt := ValleyLife.QB()
	_build_arching_fern_q104(st, cx, fy, cz, span, dir_x, dir_z)
	ValleyLife.QE("fauna_voxel_builder._build_arching_fern", _qt)


static func _build_arching_fern_q104(st: _FaunaBuildState, cx: int, fy: int, cz: int, span: int, dir_x: int, dir_z: int) -> void:
	# 4 curving 6-connected fern fronds radiating from grounded woodland crown!
	st.put_g(cx, fy, cz, &"moss", 0)
	var dirs := [
		Vector2i(dir_x, 0),
		Vector2i(0, dir_z if dir_z != 0 else 1),
		Vector2i(dir_x, dir_z if dir_z != 0 else -1),
		Vector2i(-dir_x, 1),
	]
	for d: Vector2i in dirs:
		var mid := Vector3i(cx + d.x * (span / 2), fy + span - 2, cz + d.y * (span / 2))
		var tip := Vector3i(cx + d.x * span, fy + span - 4, cz + d.y * span)
		st.line6_g(Vector3i(cx, fy, cz), mid, &"fern", 0)
		st.line6_g(mid, tip, &"fern", 1)
		# Tiny side pinnae strictly 6-adjacent to mid-frond!
		st.put_g(mid.x + 1, mid.y, mid.z, &"fern", 1)
		st.put_g(mid.x - 1, mid.y, mid.z, &"fern", 1)
		st.put_g(mid.x, mid.y, mid.z + 1, &"fern", 1)
		st.put_g(mid.x, mid.y, mid.z - 1, &"fern", 1)


# ===================================================================== 5. river_trout_shoal

static func _build_river_trout_shoal(st: _FaunaBuildState) -> void:
	var _qt := ValleyLife.QB()
	_build_river_trout_shoal_q104(st)
	ValleyLife.QE("fauna_voxel_builder._build_river_trout_shoal", _qt)


static func _build_river_trout_shoal_q104(st: _FaunaBuildState) -> void:
	var seed_v: int = int(st.plan["seed"])
	st.fill_ground_pad(&"grass")

	# Clear azure mountain stream channel (z=18..58) over smooth river cobbles & mossy banks!
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			var wave := int(round(sin(float(lx) * 0.09) * 3.0))
			var z_min := 18 + wave
			var z_max := 58 + wave
			var h := VoxelVolume.hash3(lx + seed_v, 5, lz)
			if lz >= z_min and lz <= z_max:
				var edge_d := mini(lz - z_min, z_max - lz)
				if edge_d <= 2:
					# Smooth wet river cobble & pebble edge
					st.put_g(lx, -1, lz, &"pebble", posmod(lx + lz, 3))
					if h > 0.72:
						st.put_g(lx, 0, lz, &"pebble", posmod(lx, 3))
				else:
					# Submerged river stones & shimmering azure stream water!
					st.put_g(lx, -2, lz, &"pebble" if h > 0.45 else &"sand", posmod(lx + lz, 3))
					var w_idx := 3 if (posmod(lx + lz * 2, 11) == 0) else (1 if edge_d < 7 else (0 if h > 0.35 else 2))
					st.put_g(lx, -1, lz, &"stream_water", w_idx)
					# Gentle current foam ribbons near submerged rocks
					if posmod(lx * 3 + lz, 29) == 0 and edge_d > 5:
						st.put_g(lx, 0, lz, &"water_foam", 1)
			else:
				# Lush grassy riverbanks with smooth cobbles
				if h > 0.65:
					st.put_g(lx, -1, lz, &"moss", posmod(lx, 3))
				if lz < z_min - 3 or lz > z_max + 3:
					st.put_g(lx, 0, lz, &"grass", posmod(lx + lz, 3))

	# Smooth Wet River Boulders & Lakeside Reed Clusters framing the leaping trout!
	_build_mossy_rock(st, 15, 0, 15, 5, 4, &"pebble", &"moss")
	_build_mossy_rock(st, 60, 0, 18, 4, 4, &"stone", &"moss")
	_build_mossy_rock(st, 18, 0, 62, 5, 3, &"pebble", &"moss")
	# Emerging wet river stepping stones inside stream
	_build_mossy_rock(st, 14, 0, 34, 4, 3, &"pebble", &"pebble")
	_build_mossy_rock(st, 62, 0, 44, 4, 3, &"pebble", &"moss")
	# Lakeside reeds & wildflowers on north/south banks (rooted cleanly at fy=0!)
	for rpos: Vector3i in [
		Vector3i(10, 0, 10), Vector3i(12, 0, 13), Vector3i(22, 0, 11),
		Vector3i(54, 0, 12), Vector3i(64, 0, 13), Vector3i(62, 0, 64),
	]:
		_build_marsh_reed(st, rpos.x, rpos.y, rpos.z, 14 + posmod(rpos.x, 6), rpos.x % 2 == 0)

	# --- HERO LEAPING SILVER-SPECKLED RIVER TROUT (arcing gracefully over y=10..27, x=20..54, cz=38!) ---
	var cz := 38

	# 1) Dramatic 6-Connected Swirling Splash Ring & Single Curved Tail-Wave Plume (leaves front 2/3 leaping free!)
	for dz in range(-7, 8):
		for dx in range(-9, 10):
			var d := Vector2(float(dx) / 9.0, float(dz) / 7.0).length()
			if d >= 0.50 and d <= 1.0:
				st.put_g(25 + dx, 0, cz + dz, &"water_foam" if d > 0.70 else &"stream_water", posmod(dx + dz, 3))
				if d >= 0.76 and posmod(dx + dz, 2) == 0:
					st.put_g(25 + dx, 1, cz + dz, &"water_foam", 0)
	# Organic curved foamy splash wave surging directly up into the leaping trout's tail & rear curve (1 vox/step -> 0 floaters!)
	for wy in range(0, 16):
		var st_t := float(wy) / 15.0
		var wx := roundi(lerpf(22.0, 28.0, st_t))
		var wr := 2 if wy < 6 else 1
		for dz in range(-wr, wr + 1):
			for dx in range(-1, 2):
				var is_foam := (wy % 2 == 0) or absi(dz) == wr or wy >= 11
				st.put_g(wx + dx, wy, cz + dz, &"water_foam" if is_foam else &"stream_water", 0 if is_foam else 3)
	# Secondary curved splash spray arcs springing off the base ring (rooted at y=0 -> 0 floaters!)
	st.line6_g(Vector3i(21, 0, cz - 4), Vector3i(18, 6, cz - 5), &"water_foam", 0)
	st.line6_g(Vector3i(26, 0, cz + 4), Vector3i(29, 6, cz + 5), &"water_foam", 1)
	st.line6_g(Vector3i(28, 0, cz), Vector3i(32, 7, cz + 1), &"stream_water", 3)
	st.put_g(32, 8, cz + 1, &"water_foam", 2)

	# 2) Sculpted Arched Hero Leaping River Trout (tail at x=24, peak arch at x=39 y=22, snout diving at x=53 y=16!)
	var prev_spine := Vector3i(24, 11, cz)
	for i in range(0, 30):
		var t := float(i) / 29.0  # 0 = tail peduncle, 1 = snout
		var lx := roundi(lerpf(24.0, 53.0, t))
		var arch_y := roundi(11.0 + sin(t * PI) * 11.0 + t * 5.0)
		var cur_spine := Vector3i(lx, arch_y, cz)
		st.line6_g(prev_spine, cur_spine, &"trout_silver", 1)
		prev_spine = cur_spine
		# Fusiform trout body cross-section (sleek muscular mid-body!)
		var girth := sin(pow(t, 0.72) * PI)
		var ry := clampi(roundi(girth * 4.6), 1, 4)
		var rz := clampi(roundi(girth * 3.0), 1, 3)
		for dy in range(-ry, ry + 1):
			for dz in range(-rz, rz + 1):
				var nd := (float(dy) / maxf(1.0, float(ry))) * (float(dy) / maxf(1.0, float(ry))) \
					+ (float(dz) / maxf(1.0, float(rz))) * (float(dz) / maxf(1.0, float(rz)))
				if nd > 1.05:
					continue
				var g: StringName = &"trout_silver"
				var idx := 1 if dy > 0 else 0
				if dy >= ry - 1:
					g = &"trout_back"
					idx = 2 if posmod(lx * 3 + dz, 5) == 0 else 0
				elif dy == 0 and absi(dz) >= rz - 1 and t > 0.10 and t < 0.86:
					# Vivid iridescent rainbow-trout rose-pink lateral stripe!
					g = &"trout_pink"
					idx = 0
				elif dy <= -ry + 1:
					g = &"trout_belly"
					idx = 0
				elif dy > 0 and posmod(lx * 5 + dy * 7 + dz * 3, 7) == 0:
					# Crisp dark trout speckles along upper silver flank!
					g = &"trout_back"
					idx = 2
				st.put_g(lx, arch_y + dy, cz + dz, g, idx)

	# Forked Caudal Tail Fin sweeping back-down from tail peduncle (24, 11, cz)
	st.line6_g(Vector3i(24, 12, cz), Vector3i(19, 15, cz), &"trout_back", 1)
	st.line6_g(Vector3i(24, 11, cz), Vector3i(20, 12, cz), &"trout_silver", 2)
	st.line6_g(Vector3i(24, 10, cz), Vector3i(19, 7, cz), &"trout_back", 1)
	st.line6_g(Vector3i(24, 12, cz), Vector3i(20, 14, cz), &"trout_pink", 2)
	st.line6_g(Vector3i(24, 10, cz), Vector3i(20, 8, cz), &"trout_pink", 2)
	# Dorsal fin atop leap crest (x=35..41, y=24..29) + small adipose fin + pectoral fins!
	for dx in range(0, 7):
		var fh := 5 - (dx / 2)
		st.fill_box_g(Vector3i(35 + dx, 24, cz), Vector3i(35 + dx, 24 + fh, cz), &"trout_back", 0 if dx % 2 == 0 else 1)
	st.fill_box_g(Vector3i(29, 20, cz), Vector3i(31, 24, cz), &"trout_pink", 1) # adipose fin
	for sgn: int in [-1, 1]:
		st.line6_g(Vector3i(44, 21, cz + sgn * 1), Vector3i(41, 17, cz + sgn * 4), &"trout_pink", 0)
	# Crisp Trout Eye & Gill Plate
	st.put_g(49, 19, cz - 2, &"dark", 0)
	st.put_g(49, 19, cz + 2, &"dark", 0)
	st.put_g(50, 19, cz - 2, &"heron_beak", 1)
	st.put_g(50, 19, cz + 2, &"heron_beak", 1)

	# 3) Two Companion Swimming River Trout gliding in the clear azure shallows (grounded at y=0!)
	_build_swimming_trout(st, 22, 0, 51, 1)   # south shoal companion facing +X
	_build_swimming_trout(st, 52, 0, 26, -1)  # north shoal companion facing -X

	st.anchors[&"animal_center"] = st.wp(38, 20, cz)
	st.anchors[&"splash"] = st.wp(28, 4, cz)
	st.anchors[&"shoal_south"] = st.wp(28, 2, 51)


static func _build_swimming_trout(st: _FaunaBuildState, x0: int, fy: int, cz: int, dir: int) -> void:
	var _qt := ValleyLife.QB()
	_build_swimming_trout_q104(st, x0, fy, cz, dir)
	ValleyLife.QE("fauna_voxel_builder._build_swimming_trout", _qt)


static func _build_swimming_trout_q104(st: _FaunaBuildState, x0: int, fy: int, cz: int, dir: int) -> void:
	# Grounded gently breaking the clear azure water surface with white ripple wake!
	for i in range(0, 16):
		var t := float(i) / 15.0
		var lx := x0 + i * dir
		var g_w := 2 if (t > 0.2 and t < 0.78) else 1
		var g_h := 3 if (t > 0.25 and t < 0.72) else 2
		for dy in range(0, g_h):
			for dz in range(-g_w + 1, g_w):
				var grp: StringName = &"trout_back" if dy == g_h - 1 else (&"trout_pink" if dy == 1 and t > 0.15 and t < 0.8 else &"trout_silver")
				st.put_g(lx, fy + dy, cz + dz, grp, posmod(lx + dy, 2))
		# Trailing ripple foam along water surface
		if i == 0 or i == 15:
			st.put_g(lx - dir, fy, cz, &"water_foam", 0)
			st.put_g(lx - dir, fy, cz - 1, &"water_foam", 1)
			st.put_g(lx - dir, fy, cz + 1, &"water_foam", 1)
	# Forked tail & dorsal fin (strictly 6-connected!)
	st.put_g(x0 - dir, fy + 1, cz, &"trout_back", 0)
	st.put_g(x0 - dir * 2, fy + 1, cz, &"trout_back", 1)
	st.put_g(x0 - dir * 2, fy + 2, cz, &"trout_back", 1)
	st.put_g(x0 - dir * 2, fy, cz, &"trout_back", 1)
	st.fill_box_g(Vector3i(x0 + dir * 7, fy + 2, cz), Vector3i(x0 + dir * 9, fy + 4, cz), &"trout_back", 0)
	st.put_g(x0 + dir * 13, fy + 1, cz - 1, &"dark", 0)
	st.put_g(x0 + dir * 13, fy + 1, cz + 1, &"dark", 0)


# ===================================================================== 6. marsh_heron

static func _build_marsh_heron(st: _FaunaBuildState) -> void:
	var _qt := ValleyLife.QB()
	_build_marsh_heron_q104(st)
	ValleyLife.QE("fauna_voxel_builder._build_marsh_heron", _qt)


static func _build_marsh_heron_q104(st: _FaunaBuildState) -> void:
	var seed_v: int = int(st.plan["seed"])
	st.fill_ground_pad(&"grass")

	# Tranquil shallow wetland pool with mossy peat hummocks & muddy reed banks!
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			var d_pool := Vector2((float(lx) - 40.0) / 29.0, (float(lz) - 41.0) / 26.0).length()
			var h := VoxelVolume.hash3(lx + seed_v, 17, lz)
			if d_pool <= 0.92 + (h - 0.5) * 0.14:
				st.put_g(lx, -2, lz, &"mud", posmod(lx + lz, 2))
				st.put_g(lx, -1, lz, &"marsh_water", 1 if d_pool > 0.65 else (0 if h > 0.35 else 2))
			else:
				st.put_g(lx, -1, lz, &"mud" if d_pool < 1.06 else (&"moss" if h > 0.45 else &"grass"))
				if d_pool > 1.12:
					st.put_g(lx, 0, lz, &"moss" if h > 0.55 else &"grass", posmod(lx + lz, 3))

	# Floating emerald lily pads & pale waterlily blossoms resting directly on y=-1 marsh pool!
	_build_lily_pad(st, 54, 0, 50, 3, true)
	_build_lily_pad(st, 24, 0, 54, 3, false)
	_build_lily_pad(st, 58, 0, 36, 2, true)
	_build_mossy_rock(st, 15, 0, 20, 4, 3, &"stone", &"moss")

	# Tall graceful Wetland Reeds & Dark-Brown Velvety Cattails framing rear-left & rear-right (rooted cleanly at fy=0!)
	var reed_spots := [
		Vector3i(12, 0, 14), Vector3i(16, 0, 18), Vector3i(20, 0, 22), Vector3i(14, 0, 28),
		Vector3i(18, 0, 34), Vector3i(24, 0, 16), Vector3i(58, 0, 16), Vector3i(62, 0, 20),
		Vector3i(64, 0, 26), Vector3i(54, 0, 18), Vector3i(16, 0, 62), Vector3i(60, 0, 60),
	]
	for ri in reed_spots.size():
		var rp: Vector3i = reed_spots[ri]
		_build_marsh_reed(st, rp.x, rp.y, rp.z, 17 + posmod(ri * 5, 11), ri % 2 == 0)

	# --- HERO SLENDER LONG-LEGGED MARSH HERON poised among reeds (fy=0, x=23..60, cz=39, facing +X!) ---
	var fy := 0
	var cz := 39

	# 1) Two Long Slender Ochre-Yellow Stilt Legs (anchored solidly into body core up to y=20!)
	# Grounded splayed wetland toes resting cleanly on water surface at y=0
	st.fill_box_g(Vector3i(35, fy, cz - 3), Vector3i(39, fy, cz - 3), &"heron_leg", 0)
	st.put_g(38, fy, cz - 4, &"heron_leg", 1)
	st.put_g(38, fy, cz - 2, &"heron_leg", 1)
	st.fill_box_g(Vector3i(36, fy, cz - 3), Vector3i(37, fy + 20, cz - 3), &"heron_leg", 0) # straight stilt leg

	# Second leg poised gently forward with ankle bend (6-connected!)
	st.fill_box_g(Vector3i(38, fy, cz + 2), Vector3i(42, fy, cz + 2), &"heron_leg", 0)
	st.put_g(41, fy, cz + 1, &"heron_leg", 1)
	st.put_g(41, fy, cz + 3, &"heron_leg", 1)
	st.line6_g(Vector3i(39, fy, cz + 2), Vector3i(37, fy + 9, cz + 2), &"heron_leg", 0)
	st.line6_g(Vector3i(37, fy + 9, cz + 2), Vector3i(38, fy + 20, cz + 2), &"heron_leg", 1)
	# Subtle water ripple ring around standing stilt ankles
	for dx in range(-2, 3):
		st.put_g(36 + dx, fy, cz - 5, &"water_foam", 1)
		st.put_g(39 + dx, fy, cz + 4, &"water_foam", 1)
	# Bridge ripples cleanly to toes so ZERO ripple voxels ever float!
	st.put_g(37, fy, cz - 4, &"water_foam", 1)
	st.put_g(40, fy, cz + 3, &"water_foam", 1)

	# 2) Sleek Tear-Drop Slate-Grey & Snowy-White Plumage Body (x=24..45, y=17..27, cz=39)
	for ly in range(fy + 16, fy + 28):
		for lz in range(cz - 5, cz + 6):
			for lx in range(24, 46):
				# Gentle tilted ergonomic heron body posture (breast higher at +X, tail tapered at -X)
				var t := clampf((float(lx) - 24.0) / 21.0, 0.0, 1.0)
				var yc := lerpf(18.5, 23.0, t)
				var ry := lerpf(2.2, 4.6, sin(t * PI))
				var rz := lerpf(2.0, 4.4, sin(t * PI))
				var ny := (float(ly) - yc) / maxf(1.0, ry)
				var nz := (float(lz) - float(cz)) / maxf(1.0, rz)
				if ny * ny + nz * nz > 1.0:
					continue
				var g: StringName = &"heron_slate"
				var idx := posmod(lx + ly, 3)
				if lx >= 40 or (ly <= yc - 1.5 and absi(lz - cz) <= 2):
					# Snowy-white plumed breast & clean underbelly!
					g = &"heron_white"
					idx = 0 if lx >= 42 else 1
				elif lx <= 28:
					# Dark charcoal folded primary wingtips & tail feathers!
					g = &"heron_black"
					idx = posmod(lx, 2)
				elif absi(lz - cz) >= 3 and ly >= yc - 1.0:
					# Crisp lighter silver-grey wing covert highlight
					g = &"heron_slate"
					idx = 3 if ly >= yc + 1.0 else 1
				st.put_g(lx, ly, lz, g, idx)

	# Graceful draping white breast plumes hanging at front chest
	st.fill_box_g(Vector3i(44, fy + 18, cz - 1), Vector3i(45, fy + 22, cz + 1), &"heron_white", 0)
	st.put_g(45, fy + 17, cz, &"heron_white", 1)

	# 3) Iconic S-Curved Slender Ivory-White Neck (strictly 6-connected!)
	var neck_pts := [
		Vector3i(43, fy + 25, cz),
		Vector3i(45, fy + 29, cz),
		Vector3i(42, fy + 33, cz),
		Vector3i(42, fy + 37, cz),
		Vector3i(45, fy + 40, cz),
	]
	for ni in range(neck_pts.size() - 1):
		var a: Vector3i = neck_pts[ni]
		var b: Vector3i = neck_pts[ni + 1]
		st.line6_g(a, b, &"heron_white", 0)
		st.line6_g(a + Vector3i(1, 0, 0), b + Vector3i(1, 0, 0), &"heron_white", 1)
		st.line6_g(a + Vector3i(0, 0, -1), b + Vector3i(0, 0, -1), &"heron_white", 0)
		st.line6_g(a + Vector3i(0, 0, 1), b + Vector3i(0, 0, 1), &"heron_white", 0)
		# Delicate dark feather streak along front of heron neck
		if ni == 1 or ni == 2:
			st.put_g(b.x + 1, b.y, cz, &"heron_slate", 2)

	# 4) Sleek Heron Head, Black Crown, Trailing Occipital Plume & Sharp Golden Dagger Beak!
	st.fill_box_g(Vector3i(44, fy + 39, cz - 1), Vector3i(49, fy + 42, cz + 1), &"heron_white", 0)
	st.fill_box_g(Vector3i(44, fy + 42, cz - 1), Vector3i(48, fy + 43, cz + 1), &"heron_black", 0)
	# Signature slender black trailing occipital crest plume sweeping back (strictly 6-connected!)
	st.line6_g(Vector3i(44, fy + 42, cz), Vector3i(36, fy + 40, cz), &"heron_black", 0)
	# Keen golden-amber eye
	st.put_g(47, fy + 41, cz - 1, &"heron_beak", 1)
	st.put_g(47, fy + 41, cz + 1, &"heron_beak", 1)
	st.put_g(48, fy + 41, cz - 1, &"dark", 0)
	st.put_g(48, fy + 41, cz + 1, &"dark", 0)
	# Razor-sharp long golden-amber dagger beak poised over the wetland pool!
	st.fill_box_g(Vector3i(50, fy + 40, cz - 1), Vector3i(52, fy + 41, cz + 1), &"heron_beak", 0)
	st.fill_box_g(Vector3i(53, fy + 40, cz), Vector3i(57, fy + 41, cz), &"heron_beak", 1)
	st.fill_box_g(Vector3i(58, fy + 40, cz), Vector3i(61, fy + 40, cz), &"heron_beak", 2)

	st.anchors[&"animal_center"] = st.wp(38, fy + 22, cz)
	st.anchors[&"head"] = st.wp(47, fy + 41, cz)
	st.anchors[&"beak_tip"] = st.wp(61, fy + 40, cz)


static func _build_lily_pad(st: _FaunaBuildState, cx: int, fy: int, cz: int, rad: int, with_bloom: bool) -> void:
	var _qt := ValleyLife.QB()
	_build_lily_pad_q104(st, cx, fy, cz, rad, with_bloom)
	ValleyLife.QE("fauna_voxel_builder._build_lily_pad", _qt)


static func _build_lily_pad_q104(st: _FaunaBuildState, cx: int, fy: int, cz: int, rad: int, with_bloom: bool) -> void:
	for dz in range(-rad, rad + 1):
		for dx in range(-rad, rad + 1):
			if Vector2(dx, dz).length() <= float(rad) + 0.15:
				if dx > 0 and dz == 0:
					continue # classic lily-pad notch!
				st.put_g(cx + dx, fy, cz + dz, &"lilypad", posmod(dx + dz, 3))
	if with_bloom:
		st.put_g(cx, fy + 1, cz, &"flower", 0)
		st.put_g(cx - 1, fy + 1, cz, &"sheep_wool", 3)


static func _build_marsh_reed(st: _FaunaBuildState, cx: int, fy: int, cz: int, h: int, with_cattail: bool) -> void:
	var _qt := ValleyLife.QB()
	_build_marsh_reed_q104(st, cx, fy, cz, h, with_cattail)
	ValleyLife.QE("fauna_voxel_builder._build_marsh_reed", _qt)


static func _build_marsh_reed_q104(st: _FaunaBuildState, cx: int, fy: int, cz: int, h: int, with_cattail: bool) -> void:
	st.fill_box_g(Vector3i(cx, fy, cz), Vector3i(cx, fy + h, cz), &"reed", 0)
	# Graceful arching reed blades (6-connected!)
	st.line6_g(Vector3i(cx, fy + h / 3, cz), Vector3i(cx + 3, fy + h / 3 + 3, cz + 1), &"reed", 1)
	st.line6_g(Vector3i(cx, fy + h / 2, cz), Vector3i(cx - 2, fy + h / 2 + 4, cz - 2), &"reed", 1)
	if with_cattail:
		var cy0 := fy + h - 6
		var cy1 := fy + h - 2
		st.fill_box_g(Vector3i(cx - 1, cy0, cz), Vector3i(cx + 1, cy1, cz), &"cattail", 0)
		st.fill_box_g(Vector3i(cx, cy0, cz - 1), Vector3i(cx, cy1, cz + 1), &"cattail", 1)
		st.put_g(cx, fy + h - 1, cz, &"reed", 0)


# ===================================================================== Shared Biome Prop Helpers

static func _build_mossy_rock(st: _FaunaBuildState, cx: int, fy: int, cz: int, rad_xz: int, hgt: int, rock_g: StringName, moss_g: StringName) -> void:
	var _qt := ValleyLife.QB()
	_build_mossy_rock_q104(st, cx, fy, cz, rad_xz, hgt, rock_g, moss_g)
	ValleyLife.QE("fauna_voxel_builder._build_mossy_rock", _qt)


static func _build_mossy_rock_q104(st: _FaunaBuildState, cx: int, fy: int, cz: int, rad_xz: int, hgt: int, rock_g: StringName, moss_g: StringName) -> void:
	for dy in range(0, hgt + 1):
		var frac := float(dy) / float(maxi(1, hgt + 1))
		var r := float(rad_xz) * sqrt(maxf(0.0, 1.0 - frac * frac))
		for dz in range(-rad_xz, rad_xz + 1):
			for dx in range(-rad_xz, rad_xz + 1):
				if Vector2(dx, dz).length() <= r + 0.15:
					var g := moss_g if (dy >= hgt - 1 and VoxelVolume.hash3(cx + dx, dy, cz + dz) > 0.30) else rock_g
					st.put_g(cx + dx, fy + dy, cz + dz, g, posmod(dx + dy + dz, 3))


static func _build_meadow_sapling(st: _FaunaBuildState, cx: int, fy: int, cz: int, h: int, seed_v: int) -> void:
	var _qt := ValleyLife.QB()
	_build_meadow_sapling_q104(st, cx, fy, cz, h, seed_v)
	ValleyLife.QE("fauna_voxel_builder._build_meadow_sapling", _qt)


static func _build_meadow_sapling_q104(st: _FaunaBuildState, cx: int, fy: int, cz: int, h: int, seed_v: int) -> void:
	# Grounded gnarled sapling trunk + leafy woodland crown (6-connected!)
	st.fill_box_g(Vector3i(cx - 1, fy, cz - 1), Vector3i(cx + 1, fy + 2, cz + 1), &"bark", 0)
	st.fill_box_g(Vector3i(cx, fy + 2, cz), Vector3i(cx + 1, fy + h - 7, cz + 1), &"bark", 1)
	var cy := fy + h - 5
	for dy in range(-4, 6):
		for dz in range(-6, 7):
			for dx in range(-6, 7):
				var nd := (float(dx) / 6.2) * (float(dx) / 6.2) + (float(dy) / 5.0) * (float(dy) / 5.0) + (float(dz) / 6.2) * (float(dz) / 6.2)
				if nd <= 0.92 + VoxelVolume.hash3(cx + dx + seed_v, dy, cz + dz) * 0.18:
					st.put_g(cx + dx, cy + dy, cz + dz, &"oakleaf", posmod(dx + dy + dz, 3))


static func _build_upland_pine(st: _FaunaBuildState, cx: int, fy: int, cz: int, h: int, seed_v: int) -> void:
	var _qt := ValleyLife.QB()
	_build_upland_pine_q104(st, cx, fy, cz, h, seed_v)
	ValleyLife.QE("fauna_voxel_builder._build_upland_pine", _qt)


static func _build_upland_pine_q104(st: _FaunaBuildState, cx: int, fy: int, cz: int, h: int, seed_v: int) -> void:
	# Grounded pine trunk + tiered conical highland boughs (6-connected!)
	st.fill_box_g(Vector3i(cx, fy, cz), Vector3i(cx + 1, fy + h - 3, cz + 1), &"pinebark", 0)
	for y in range(fy + 6, fy + h + 1):
		var t := float(y - (fy + 6)) / float(maxi(1, h - 6))
		var tier_wave := 1.0 if posmod(y, 4) == 0 else (0.72 if posmod(y, 4) == 1 else 0.50)
		var rad := int(round((1.0 - t) * 7.0 * (0.65 + 0.35 * tier_wave)))
		for dz in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				if Vector2(dx, dz).length() <= float(rad) + 0.25:
					var hsh := VoxelVolume.hash3(cx + dx + seed_v, y, cz + dz)
					st.put_g(cx + dx, y, cz + dz, &"pine", 0 if hsh > 0.48 else 1)
	st.put_g(cx, fy + h + 1, cz, &"pine", 1)


static func _scatter_meadow_flora(st: _FaunaBuildState, x0: int, x1: int, z0: int, z1: int, seed_v: int, avoid_c: Vector2, avoid_r: float) -> void:
	var _qt := ValleyLife.QB()
	_scatter_meadow_flora_q104(st, x0, x1, z0, z1, seed_v, avoid_c, avoid_r)
	ValleyLife.QE("fauna_voxel_builder._scatter_meadow_flora", _qt)


static func _scatter_meadow_flora_q104(st: _FaunaBuildState, x0: int, x1: int, z0: int, z1: int, seed_v: int, avoid_c: Vector2, avoid_r: float) -> void:
	for i in 28:
		var lx := x0 + int(VoxelVolume.hash3(i, seed_v, 11) * float(maxi(1, x1 - x0)))
		var lz := z0 + int(VoxelVolume.hash3(i, seed_v, 29) * float(maxi(1, z1 - z0)))
		if Vector2(float(lx), float(lz)).distance_to(avoid_c) < avoid_r:
			continue
		if i % 3 == 0:
			st.put_g(lx, 0, lz, &"tuft", 0)
			st.put_g(lx, 1, lz, &"flower", posmod(i, 3))
		elif i % 3 == 1:
			st.put_g(lx, 0, lz, &"tuft", posmod(i, 2))
			st.put_g(lx + 1, 0, lz, &"tuft", 0)
		else:
			st.fill_box_g(Vector3i(lx, 0, lz), Vector3i(lx + 1, 1, lz + 1), &"bush", posmod(i, 2))


# ===================================================================== 4-Way Rotation & Deterministic Hash

static func _rot_local_pt(lp: Vector3i, canon_lot: Vector3i, facing: Vector3i) -> Vector3i:
	var _qt := ValleyLife.QB()
	var _qr: Vector3i = _rot_local_pt_q104(lp, canon_lot, facing)
	ValleyLife.QE("fauna_voxel_builder._rot_local_pt", _qt)
	return _qr


static func _rot_local_pt_q104(lp: Vector3i, canon_lot: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(1, 0, 0):
		return Vector3i(lp.z, lp.y, canon_lot.x - 1 - lp.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(canon_lot.x - 1 - lp.x, lp.y, canon_lot.z - 1 - lp.z)
	if facing == Vector3i(-1, 0, 0):
		return Vector3i(canon_lot.z - 1 - lp.z, lp.y, lp.x)
	return lp


static func _rot_dir(d: Vector3i, facing: Vector3i) -> Vector3i:
	var _qt := ValleyLife.QB()
	var _qr: Vector3i = _rot_dir_q104(d, facing)
	ValleyLife.QE("fauna_voxel_builder._rot_dir", _qt)
	return _qr


static func _rot_dir_q104(d: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(1, 0, 0):
		return Vector3i(d.z, d.y, -d.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(-d.x, d.y, -d.z)
	if facing == Vector3i(-1, 0, 0):
		return Vector3i(-d.z, d.y, d.x)
	return d


static func _rot_world_pt(wp_in: Vector3i, s_origin: Vector3i, canon_lot: Vector3i, d_origin: Vector3i, facing: Vector3i) -> Vector3i:
	var _qt := ValleyLife.QB()
	var _qr: Vector3i = _rot_world_pt_q104(wp_in, s_origin, canon_lot, d_origin, facing)
	ValleyLife.QE("fauna_voxel_builder._rot_world_pt", _qt)
	return _qr


static func _rot_world_pt_q104(wp_in: Vector3i, s_origin: Vector3i, canon_lot: Vector3i, d_origin: Vector3i, facing: Vector3i) -> Vector3i:
	return d_origin + _rot_local_pt(wp_in - s_origin, canon_lot, facing)


static func _blit_and_transform(src: VoxelVolume, s_origin: Vector3i, canon_lot: Vector3i,
		dst: VoxelVolume, d_origin: Vector3i, dest_lot: Vector3i, facing: Vector3i, res: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _blit_and_transform_q104(src, s_origin, canon_lot, dst, d_origin, dest_lot, facing, res)
	ValleyLife.QE("fauna_voxel_builder._blit_and_transform", _qt)
	return _qr


static func _blit_and_transform_q104(src: VoxelVolume, s_origin: Vector3i, canon_lot: Vector3i,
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
	out["facing"] = _rot_dir(res["facing"], facing)
	out["footprint"] = Rect2i(d_origin.x, d_origin.z, dest_lot.x, dest_lot.z)
	out["bounds"] = AABB(Vector3(d_origin.x, d_origin.y - GROUND_PAD_DEPTH, d_origin.z), Vector3(dest_lot.x, dest_lot.y + GROUND_PAD_DEPTH, dest_lot.z))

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
	var _qt := ValleyLife.QB()
	var _qr: String = _compute_world_hash_q104(vol, origin, lot, res)
	ValleyLife.QE("fauna_voxel_builder._compute_world_hash", _qt)
	return _qr


static func _compute_world_hash_q104(vol: VoxelVolume, origin: Vector3i, lot: Vector3i, res: Dictionary) -> String:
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
	var fac: Vector3i = res["facing"]
	var meta := {
		"species_id": String(res["species_id"]),
		"biome": String(res["biome"]),
		"facing": [fac.x, fac.y, fac.z],
	}
	ctx.update(RealmRng.canonical_json(meta).to_utf8_buffer())
	return ctx.finish().hex_encode()


# ===================================================================== Internal Build State

class _FaunaBuildState:
	var vol: VoxelVolume
	var pal: VoxelPalette
	var prof: Dictionary
	var plan: Dictionary
	var origin: Vector3i
	var lot: Vector3i
	var mats: Dictionary

	var facing := Vector3i(0, 0, 1)
	var anchors := {}
	var lights: Array = []

	func _init(v: VoxelVolume, p: VoxelPalette, pr: Dictionary, pl: Dictionary, o: Vector3i, ls: Vector3i) -> void:
		vol = v
		pal = p
		prof = pr
		plan = pl
		origin = o
		lot = ls
		mats = pr.materials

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
			g = &"stone"
		var p := wp(lx, ly, lz)
		var arr: Array = pal.groups[g]
		var id: int = arr[clampi(idx, 0, arr.size() - 1)] if idx >= 0 else pal.pick(g, p.x, p.y, p.z)
		put_w(p, id)

	func fill_box_g(a: Vector3i, b: Vector3i, group: StringName, idx := -1) -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					put_g(x, y, z, group, idx)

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

	func fill_ground_pad(surface_group := &"") -> void:
		var top_g: StringName = surface_group if surface_group != &"" else mats.ground
		if not pal.groups.has(top_g):
			top_g = &"grass"
		var sub_g: StringName = mats.sub
		if not pal.groups.has(sub_g):
			sub_g = &"dirt"
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if ly == -1:
						var p := wp(lx, ly, lz)
						put_w(p, pal.ppick(top_g, p.x, p.y, p.z, 6.0))
					else:
						put_g(lx, ly, lz, sub_g, 0)

	func finalize() -> Dictionary:
		var res := {
			"ok": true,
			"species_id": plan["species_id"],
			"biome": plan["biome"],
			"seed": int(plan["seed"]),
			"volume": vol,
			"palette": pal,
			"palette_size": (pal.get("_entries") as Array).size(),
			"lot_origin": origin,
			"lot_size": lot,
			"ground_pad_depth": GROUND_PAD_DEPTH,
			"ground_y": origin.y - 1,
			"facing": facing,
			"footprint": Rect2i(origin.x, origin.z, lot.x, lot.z),
			"bounds": AABB(Vector3(origin.x, origin.y - GROUND_PAD_DEPTH, origin.z), Vector3(lot.x, lot.y + GROUND_PAD_DEPTH, lot.z)),
			"anchors": anchors,
			"lights": lights,
		}
		res["hash"] = FaunaVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
