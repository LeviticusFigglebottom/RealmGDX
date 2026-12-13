class_name LandPlan
extends RefCounted
## M12 Rural & Peri-Urban Fields and Boundaries Generator (`docs/GAPS.md` G-62, `docs/STRUCTURES.md` §14).
## Generates deterministic biome- and culture-keyed agricultural parcels and parish boundaries:
##   - Plowed arable strips (ridge-and-furrow soil, wheat/crop rows, upland terraces or wetland bunds)
##   - Fruit/blossom orchards (6-connected trunks, branches, and canopy crowns with clear walking aisles)
##   - Fenced sheep/cattle pastures (post-and-rail fences, hay stack, water trough, grounded livestock)
##   - Living hedgerows and dry-stone parish boundary walls (`Masonry.ashlar` / `Masonry.rubble` / `Masonry.flint`)
##   - Walkable wooden stiles (riser <= 4, tread >= 5, width >= 16) and bridged drainage ditches
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded foundation pad)
##   - 0 lot overflow (strictly within `[origin, origin + lot_size)` horizontally & `[origin.y - GROUND_PAD_DEPTH, origin.y + lot_size.y)` vertically)
##   - 4-way cardinal facing (`+Z`, `-Z`, `+X`, `-X`) with exact anchor/floor/walk transforms
##   - 100% deterministic via `RealmRng` and `DataRoot` (ZERO raw RNG, ZERO player singletons)

const GROUND_PAD_DEPTH := 12
const DEFAULT_LOT_SIZE := Vector3i(144, 68, 128)
const SUPPORTED_BIOMES: Array[StringName] = [
	&"temperate_meadow",
	&"mixed_forest",
	&"pine_upland",
	&"lakeland",
	&"deepwood",
	&"underdeep",
]

const _EXTRA_LAND_GROUPS := [
	[&"wheat",    ["#a88a3a", "#c4a44a", "#d8bc5c"], 1.0, false, VoxelPalette.Surface.CLOTH],
	[&"crop",     ["#3e6e22", "#4c8028", "#5c9230"], 0.6, false, VoxelPalette.Surface.GRASS],
	[&"hay",      ["#b0903e", "#c4a44c", "#d4b65a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"drystone", ["#7a756c", "#686258", "#8c867a"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"wool",     ["#ece6d8", "#dcd4c4", "#cbc2b0"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"apple",    ["#c4382a", "#d85038", "#e0a836"], 0.0, false, VoxelPalette.Surface.SKIN],
]

const _SHADE_CAPS := {
	&"wood": 2, &"goak": 2, &"ochre": 1, &"brick": 3, &"reedthatch": 3,
	&"sridge": 1, &"tile": 2, &"pot": 1, &"paint": 1, &"quilt": 2,
	&"ash": 1, &"sand": 1, &"mud": 1, &"pebble": 1, &"soil": 2,
	&"moss": 3, &"fern": 1, &"leaf": 2, &"reed": 1, &"bush": 2,
	&"tuft": 1, &"stained": 2, &"fish": 1, &"bread": 1, &"cheese": 1,
	&"meat": 1, &"ale": 1, &"clay": 1, &"granite": 3, &"turf": 3,
	&"deepmoss": 3, &"lakegrass": 2, &"goldlitter": 2, &"willowbark": 2, &"beechbark": 2,
}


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


## Loads a biome + culture profile augmented with agricultural palette groups (< 255 total entries).
static func land_profile(biome: StringName, culture: Variant = &"", data_dir := "") -> Dictionary:
	var bid := biome if biome in SUPPORTED_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(bid, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")
	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("m12_land_" + String(prof.biome))
	var dst_entries: Array = compact.get("_entries")
	for gname: StringName in src_pal.groups:
		var ids: Array = src_pal.groups[gname]
		var cap: int = int(_SHADE_CAPS.get(gname, ids.size()))
		var take := mini(ids.size(), cap)
		var out_ids: Array[int] = []
		for i in take:
			if dst_entries.size() >= 255:
				break
			var sid := int(ids[i])
			dst_entries.append((src_entries[sid] as Array).duplicate())
			out_ids.append(dst_entries.size() - 1)
		if not out_ids.is_empty():
			compact.groups[gname] = out_ids
	for item: Array in _EXTRA_LAND_GROUPS:
		if not compact.groups.has(item[0]):
			compact.register_group(item[0], item[1], float(item[2]), bool(item[3]), int(item[4]))
	prof.palette = compact
	var mats: Dictionary = prof.materials
	mats[&"wheat"] = &"wheat"
	mats[&"crop"] = &"crop"
	mats[&"hay"] = &"hay"
	mats[&"drystone"] = &"drystone"
	mats[&"wool"] = &"wool"
	mats[&"apple"] = &"apple"
	return prof


## Derives a LandPlan spec directly from a live C++ Chronicle settlement economy.
static func plan_from_chronicle(chronicle: Object, settlement_id: int, ctx: Dictionary = {}) -> Dictionary:
	var grain_share := 0.55
	var settlement_name := "Meadowstead"
	if chronicle != null and chronicle.has_method(&"get_settlements"):
		for s_v: Variant in chronicle.call(&"get_settlements"):
			if s_v is Dictionary and int((s_v as Dictionary).get("id", -1)) == settlement_id:
				var sd: Dictionary = s_v
				settlement_name = String(sd.get("name", settlement_name))
				if sd.has("goods_stock"):
					var gs: Variant = sd["goods_stock"]
					if gs is Array and (gs as Array).size() > 0:
						var grain_val := maxf(1.0, float((gs as Array)[0]))
						var total := 0.0
						for v: Variant in (gs as Array):
							total += maxf(0.0, float(v))
						if total > 0.0:
							grain_share = clampf(grain_val / total * 2.2, 0.2, 0.9)
				break
	var spec := {
		"id": settlement_id,
		"settlement_name": settlement_name,
		"grain_share": grain_share,
	}
	return plan_for(spec, ctx)


## Pure deterministic planner for rural/peri-urban fields, orchards, pastures & parish boundaries.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var raw_biome: Variant = ctx.get("biome", spec.get("biome", &"temperate_meadow"))
	var biome := StringName(str(raw_biome).strip_edges().to_lower())
	if not (biome in SUPPORTED_BIOMES):
		biome = &"temperate_meadow"

	var raw_culture: Variant = ctx.get("culture", spec.get("culture", null))
	var cmap: Dictionary = ctx.get("culture_map", {})
	var culture_ovr := M4BiomeData.resolve_culture_id(raw_culture, biome, cmap)
	var data_dir := str(ctx.get("data_dir", ""))
	var prof := land_profile(biome, culture_ovr, data_dir)

	var p_seed: int
	if spec.has("seed"):
		p_seed = int(spec["seed"])
	elif spec.has("plan_seed"):
		p_seed = int(spec["plan_seed"])
	else:
		p_seed = int(ctx.get("seed", 1201)) + int(spec.get("id", 0)) * 7919

	var rural_spread := clampf(float(spec.get("rural_spread", ctx.get("rural_spread", 1.0))), 0.25, 2.0)
	var grain_share := clampf(float(spec.get("grain_share", ctx.get("grain_share", 0.6))), 0.15, 0.95)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))

	var canon_lot := DEFAULT_LOT_SIZE
	var rotated_default := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var lot_sz := rotated_default
	var custom_lot: Variant = spec.get("lot_size", ctx.get("lot_size", null))
	if custom_lot is Vector3i:
		var cl: Vector3i = custom_lot
		if cl.x > 0 and cl.y > 0 and cl.z > 0:
			lot_sz = cl

	# Biome/culture boundary & livestock selection via deterministic RealmRng + DataRoot profile
	var boundary_style := &"hedgerow_drystone"
	var ditch_style := &"stone_culvert"
	var arable_style := &"ridge_furrow"
	var livestock_kind := &"sheep"

	match biome:
		&"pine_upland":
			boundary_style = &"granite_dyke"
			ditch_style = &"rock_runnel"
			arable_style = &"stone_terrace"
			livestock_kind = &"sheep"
		&"lakeland":
			boundary_style = &"wattle_hedgerow"
			ditch_style = &"sluice_channel"
			arable_style = &"wetland_bund"
			livestock_kind = &"cattle"
		&"deepwood", &"mixed_forest":
			boundary_style = &"hedgerow_drystone"
			ditch_style = &"timber_drain"
			arable_style = &"ridge_furrow"
			livestock_kind = &"sheep"
		&"underdeep":
			boundary_style = &"rubble_dyke"
			ditch_style = &"stone_culvert"
			arable_style = &"fungal_terrace"
			livestock_kind = &"cattle"
		_:
			boundary_style = &"hedgerow_drystone"
			ditch_style = &"stone_culvert"
			arable_style = &"ridge_furrow"
			var pick_cow := RealmRng.draw_chance(p_seed, int(spec.get("id", 1)), RealmRng.STREAM_CNT_SETTLEMENT_PLAN, 11, 0, 0.35)
			livestock_kind = &"cattle" if pick_cow else &"sheep"

	if prof.culture == &"fjordfolk":
		boundary_style = &"granite_dyke"
	elif prof.culture == &"fenfolk":
		ditch_style = &"sluice_channel"

	var orchard_trees := clampi(int(round(4.0 * rural_spread)), 2, 6)
	var herd_count := clampi(int(round(3.0 * rural_spread)), 2, 5)
	var primary_crop := &"wheat" if grain_share >= 0.45 else &"crop"

	# Read culture json metadata via DataRoot to confirm cultural theme integration
	var cjson_v: Variant = DataRoot.load_json("cultures/%s.json" % String(prof.culture))
	var culture_family := String((cjson_v as Dictionary).get("style_family", "mixed")) if cjson_v is Dictionary else "mixed"

	return {
		"version": 1,
		"id": int(spec.get("id", 1)),
		"settlement_name": String(spec.get("settlement_name", "Meadowstead")),
		"type": &"land_plan",
		"biome": biome,
		"culture": prof.culture,
		"culture_family": culture_family,
		"seed": p_seed,
		"facing": facing,
		"rural_spread": rural_spread,
		"grain_share": grain_share,
		"boundary_style": boundary_style,
		"ditch_style": ditch_style,
		"arable_style": arable_style,
		"primary_crop": primary_crop,
		"livestock_kind": livestock_kind,
		"orchard_trees": orchard_trees,
		"herd_count": herd_count,
		"lot_size": lot_sz,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"data_dir": data_dir,
	}


## Builds the planned LandPlan into `world` anchored at `origin` (`origin.y` = ground air level).
static func build(plan: Dictionary, world: VoxelVolume, origin: Vector3i) -> Dictionary:
	if world == null:
		return {"ok": false, "error": "null_volume"}
	var norm_plan := plan
	if not plan.has("version") or not plan.has("boundary_style"):
		norm_plan = plan_for(plan, {})

	var biome: StringName = norm_plan.get("biome", &"temperate_meadow")
	var culture: Variant = norm_plan.get("culture", &"")
	var data_dir := str(norm_plan.get("data_dir", ""))
	var prof := land_profile(biome, culture, data_dir)

	var bound := M4BiomeData.bind_palette_to_volume(world, prof)
	var pal: VoxelPalette = bound.palette
	prof.palette = pal
	prof.materials = bound.materials

	var facing := _quantize_facing(norm_plan.get("facing", Vector3i(0, 0, 1)))
	var canon_lot: Vector3i = norm_plan.get("canon_lot_size", DEFAULT_LOT_SIZE)
	var default_rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var dest_lot: Vector3i = norm_plan.get("lot_size", default_rot_lot)

	# Clear destination lot air cleanly
	var vsz := world.get_size()
	var cx0 := clampi(origin.x, 0, vsz.x - 1)
	var cy0 := clampi(origin.y, 0, vsz.y - 1)
	var cz0 := clampi(origin.z, 0, vsz.z - 1)
	var cx1 := clampi(origin.x + dest_lot.x - 1, 0, vsz.x - 1)
	var cy1 := clampi(origin.y + dest_lot.y - 1, 0, vsz.y - 1)
	var cz1 := clampi(origin.z + dest_lot.z - 1, 0, vsz.z - 1)
	if cx0 <= cx1 and cy0 <= cy1 and cz0 <= cz1:
		world.fill_box(Vector3i(cx0, cy0, cz0), Vector3i(cx1, cy1, cz1), 0)

	var need_stage := (facing != Vector3i(0, 0, 1)) \
		or dest_lot.x < canon_lot.x or dest_lot.y < canon_lot.y or dest_lot.z < canon_lot.z

	if not need_stage:
		var st := _LandCtx.new(world, pal, prof, norm_plan, origin, canon_lot)
		_build_canonical(st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 4, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _LandCtx.new(stage_vol, pal, prof, norm_plan, s_origin, canon_lot)
	_build_canonical(st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


# ===================================================================== Canonical (+Z) Layout Builder

static func _build_canonical(st: _LandCtx) -> void:
	var p_seed: int = int(st.plan["seed"])
	var b_style: StringName = st.plan["boundary_style"]
	var d_style: StringName = st.plan["ditch_style"]
	var a_style: StringName = st.plan["arable_style"]
	var primary_crop: StringName = st.plan["primary_crop"]
	var herd_kind: StringName = st.plan["livestock_kind"]
	var biome: StringName = st.plan["biome"]

	var ground_g := st.grp(&"ground", [&"grass", &"dirt"])
	var sub_g := st.grp(&"sub", [&"dirt", &"soil"])
	var path_g := st.grp(&"path", [&"path", &"dirt"])
	var timber_g := st.grp(&"timber", [&"oak", &"wood"])
	var plank_g := st.grp(&"plank", [&"plank", &"wood"])
	var bark_g := st.grp(&"bark", [&"bark", &"trunk", &"wood"])
	var leaf_g := st.grp(&"leaf", [&"oakleaf", &"leaf", &"bush"])
	var bush_g := st.grp(&"bush", [&"bush", &"moss", &"leaf"])
	var flower_g := st.grp(&"accent", [&"flower", &"moss"])
	var water_g := st.grp(&"water", [&"dwater"])
	var wall_stone_g := &"granite" if (b_style == &"granite_dyke" and st.pal.groups.has(&"granite")) else st.grp(&"drystone", [&"drystone", &"ashlar", &"cobble", &"stone"])
	var soil_g := st.grp(&"soil", [&"soil", &"dirt"])
	var hay_g := st.grp(&"hay", [&"hay", &"straw"])
	var moss_g := st.grp(&"moss", [&"moss", &"dmoss"])

	# 1. Grounded Foundation Pad (y = -GROUND_PAD_DEPTH .. -1)
	st.build_foundation_pad(ground_g, sub_g)

	# 2. Central Farm Lane (z: 62..126, x: 58..80) + North Stile Approach (z: 10..62)
	st.paint_surface(58, 62, 80, 126, path_g)
	st.paint_surface(60, 14, 78, 61, path_g)

	# 3. Drainage Ditch across South-Mid (z: 96..103, x: 4..139) with Grounded Timber Plank Footbridge (x: 57..81)!
	for lx in range(4, 140):
		var on_bridge := lx >= 57 and lx <= 81
		for lz in range(96, 104):
			var edge := lz == 96 or lz == 103
			if edge:
				st.put_g(lx, -1, lz, &"cobble" if d_style == &"stone_culvert" else &"mud")
			else:
				st.put(lx, -1, lz, 0)
				st.put(lx, -2, lz, 0)
				st.put_g(lx, -3, lz, water_g)
				st.put_g(lx, -4, lz, &"mud" if d_style == &"sluice_channel" else &"cobble")
				if on_bridge:
					# Grounded abutment & flush walkable plank deck at y = -1!
					st.put_g(lx, -1, lz, plank_g)
		if on_bridge:
			# Side stringer beams grounded on both banks (lz=95..104)
			if lx == 57 or lx == 81:
				st.fill_box_g(lx, -2, 95, lx, 0, 104, timber_g)
				# Low corner handrails grounded on banks (leaves x=59..79 = 21 vox wide!)
				for post_z: int in [95, 104]:
					st.fill_box_g(lx, 0, post_z, lx, 11, post_z, timber_g)
				st.fill_box_g(lx, 10, 95, lx, 11, 104, plank_g)
	st.anchors[&"drainage_ditch"] = st.wp(34, -1, 100)
	st.anchors[&"ditch_bridge"] = st.wp(69, 0, 100)
	st.features_placed.append_array([&"drainage_ditch", &"plank_footbridge"])

	# 4. North Parish Boundary Wall (Dry-Stone Dyke + Hedgerow along z = 54..59) with Walkable Wooden Stile at x = 61..77!
	_build_parish_boundary_wall(st, 4, 59, 54, b_style, wall_stone_g, bark_g, bush_g, leaf_g, moss_g, flower_g, p_seed)
	_build_parish_boundary_wall(st, 79, 139, 54, b_style, wall_stone_g, bark_g, bush_g, leaf_g, moss_g, flower_g, p_seed + 17)
	# Perimeter west & east hedgerows / dry-stone walls enclosing the farm parcels
	_build_vertical_boundary(st, 4, 8, 92, b_style, wall_stone_g, bark_g, bush_g, leaf_g, moss_g, p_seed + 31)
	_build_vertical_boundary(st, 136, 8, 92, b_style, wall_stone_g, bark_g, bush_g, leaf_g, moss_g, p_seed + 43)
	# North back boundary along z = 4..7
	_build_parish_boundary_wall(st, 4, 139, 4, b_style, wall_stone_g, bark_g, bush_g, leaf_g, moss_g, flower_g, p_seed + 59)

	# Walkable Wooden Stile bridging the central parish wall gap (x: 61..77, z: 45..67)
	# Step heights strictly <= 4 vox (y=0 -> y=3 -> y=6 -> y=9 -> y=6 -> y=3 -> y=0), going = 6 vox!
	_build_wooden_stile(st, 61, 77, 56, timber_g, plank_g, wall_stone_g)
	st.anchors[&"wooden_stile"] = st.wp(69, 9, 56)
	st.features_placed.append_array([&"parish_boundary_wall", &"hedgerow", &"wooden_stile"])

	# 5. Plowed Arable Strips (North half: West Strip x: 10..56, z: 12..48; East Strip x: 82..132, z: 12..48)
	_build_arable_strip(st, 10, 12, 56, 48, primary_crop, a_style, soil_g, wall_stone_g, water_g, p_seed + 101)
	var second_crop := &"crop" if primary_crop == &"wheat" else &"wheat"
	if biome == &"underdeep":
		second_crop = &"fungus"
	_build_arable_strip(st, 82, 12, 132, 48, second_crop, a_style, soil_g, wall_stone_g, water_g, p_seed + 137)
	st.parcels.append({
		"kind": &"arable_west",
		"crop": primary_crop,
		"style": a_style,
		"rect": Rect2i(st.origin.x + 10, st.origin.z + 12, 46, 36),
	})
	st.parcels.append({
		"kind": &"arable_east",
		"crop": second_crop,
		"style": a_style,
		"rect": Rect2i(st.origin.x + 82, st.origin.z + 12, 50, 36),
	})
	st.anchors[&"arable_west"] = st.wp(33, 0, 30)
	st.anchors[&"arable_east"] = st.wp(107, 0, 30)
	st.features_placed.append(&"plowed_arable_strips")

	# 6. Orchard Parcel (South-West: x: 10..54, z: 62..92) — 4-6 grounded fruit trees with blossom/apples!
	var tree_coords: Array[Vector2i] = [
		Vector2i(21, 71),
		Vector2i(43, 71),
		Vector2i(21, 85),
		Vector2i(43, 85),
		Vector2i(32, 78),
		Vector2i(32, 66),
	]
	var n_trees: int = mini(int(st.plan["orchard_trees"]), tree_coords.size())
	var fruit_g := &"apple" if st.pal.groups.has(&"apple") else flower_g
	for ti in n_trees:
		var tc: Vector2i = tree_coords[ti]
		var jitter_x := RealmRng.draw_int_range(p_seed, ti, RealmRng.STREAM_CNT_FLORA, 200, 0, -1, 1)
		var jitter_z := RealmRng.draw_int_range(p_seed, ti, RealmRng.STREAM_CNT_FLORA, 201, 0, -1, 1)
		_build_orchard_tree(st, tc.x + jitter_x, tc.y + jitter_z, bark_g, leaf_g, fruit_g, p_seed + ti * 31)
	# Orchard apple crate & harvest basket beside lane
	st.fill_box_g(50, 0, 74, 54, 4, 78, plank_g)
	st.fill_box_g(51, 5, 75, 53, 5, 77, fruit_g)
	st.parcels.append({
		"kind": &"orchard",
		"tree_count": n_trees,
		"rect": Rect2i(st.origin.x + 10, st.origin.z + 62, 44, 30),
	})
	st.anchors[&"orchard"] = st.wp(32, 0, 78)
	st.features_placed.append(&"orchard")

	# 7. Fenced Sheep/Cattle Pasture (South-East: x: 84..132, z: 62..92)
	_build_post_and_rail_fence(st, 84, 62, 132, 92, timber_g, plank_g)
	# Watering trough (grounded along north fence)
	st.fill_box_g(90, 0, 65, 102, 4, 69, timber_g)
	st.fill_box_g(91, 3, 66, 101, 4, 68, water_g)
	# Stacked hay bale heap (NE corner of pasture)
	st.fill_box_g(118, 0, 65, 128, 7, 73, hay_g)
	st.fill_box_g(120, 8, 66, 126, 11, 72, hay_g)
	# Grounded voxel sheep / cattle grazing in pasture
	var animal_spots: Array[Vector2i] = [
		Vector2i(96, 80),
		Vector2i(112, 82),
		Vector2i(104, 73),
		Vector2i(122, 84),
		Vector2i(92, 86),
	]
	var n_herd: int = mini(int(st.plan["herd_count"]), animal_spots.size())
	for hi in n_herd:
		var ap: Vector2i = animal_spots[hi]
		_build_livestock(st, ap.x, ap.y, herd_kind, hi % 2 == 0)
	st.parcels.append({
		"kind": &"pasture",
		"livestock": herd_kind,
		"herd_count": n_herd,
		"rect": Rect2i(st.origin.x + 84, st.origin.z + 62, 48, 30),
	})
	st.anchors[&"pasture"] = st.wp(108, 0, 78)
	st.features_placed.append(&"fenced_pasture")

	# 8. South-West & South-East verge wildflowers & dry-stone gate pillars framing farm lane entrance
	for px: int in [54, 82]:
		st.fill_box_g(px, 0, 118, px + 3, 14, 121, wall_stone_g)
		st.fill_box_g(px - 1, 15, 117, px + 4, 16, 122, wall_stone_g)
		st.put_g(px + 1, 17, 119, moss_g)
	# Roadside flowers grounded on grass verge
	for fi in 14:
		var fx := RealmRng.draw_int_range(p_seed, fi, RealmRng.STREAM_CNT_FLORA, 300, 0, 8, 48)
		var fz := RealmRng.draw_int_range(p_seed, fi, RealmRng.STREAM_CNT_FLORA, 301, 0, 108, 122)
		st.put_g(fx, 0, fz, flower_g)
		st.put_g(fx + 84, 0, fz, flower_g)

	# 9. Walkable metadata & RigActor test route (south lane -> across plank bridge -> over wooden stile -> north arable lane!)
	st.door_world_pos = st.wp(69, 0, 120)
	st.door_facing = Vector3i(0, 0, 1)
	st.walk_start_world = st.wp(69, 0, 120)
	st.walk_target_world = st.wp(69, 0, 26)
	st.floors.append({
		"id": &"ground",
		"name": "Rural Farm Lane & Fields",
		"y": st.origin.y,
		"rect": Rect2i(st.origin.x + 58, st.origin.z + 14, 22, 110),
		"rooms": [&"lane", &"orchard", &"pasture", &"arable"],
	})


static func _build_parish_boundary_wall(
	st: _LandCtx, x0: int, x1: int, z0: int, style: StringName,
	stone_g: StringName, bark_g: StringName, bush_g: StringName, leaf_g: StringName,
	moss_g: StringName, flower_g: StringName, seed_val: int
) -> void:
	var use_hedgerow := style == &"hedgerow_drystone" or style == &"wattle_hedgerow"
	for lx in range(x0, x1 + 1):
		var h_var := RealmRng.draw_int_range(seed_val, lx, RealmRng.STREAM_CNT_FLORA, 10, 0, 0, 2)
		if style == &"wattle_hedgerow":
			# Woven willow wattle + leafy bank
			var wh := 9 + h_var
			for ly in range(0, wh):
				st.put_g(lx, ly, z0 + 2, bark_g if (lx % 6 == 0 or ly % 2 == 0) else &"plank")
			for ly in range(0, 8 + h_var):
				st.put_g(lx, ly, z0 + 1, bush_g)
				st.put_g(lx, ly, z0 + 3, leaf_g if ly >= 4 else bush_g)
		else:
			# Dry-stone parish wall (3 vox thick at base tapering to 2 vox coping!)
			var wall_h := 11 + (1 if (lx / 6) % 2 == 0 else 0)
			for ly in range(0, wall_h):
				for dz in range(1, 4):
					if ly >= wall_h - 2 and dz == 3:
						continue
					if style == &"granite_dyke":
						st.put_ashlar(lx, ly, z0 + dz, stone_g)
					else:
						st.put_rubble(lx, ly, z0 + dz, stone_g)
			# Mossy capstone & optional flanking hedgerow
			if (lx + seed_val) % 4 == 0:
				st.put_g(lx, wall_h, z0 + 1, moss_g)
			if use_hedgerow and lx % 18 < 11:
				var hh := 13 + h_var * 2
				# Grounded bark stem inside hedge
				if lx % 5 == 0:
					st.fill_box_g(lx, 0, z0, lx, hh - 3, z0, bark_g)
				for ly in range(0, hh):
					st.put_g(lx, ly, z0, bush_g if ly < 7 else leaf_g)
					if ly >= 5 and ly < hh - 1:
						st.put_g(lx, ly, z0 + 4, leaf_g if (lx + ly) % 3 != 0 else bush_g)
				# Grounded extension on z0 + 4 down to y=0 so zero overhang/floaters!
				for ly in range(0, 5):
					st.put_g(lx, ly, z0 + 4, bush_g)
				if (lx + seed_val) % 9 == 0:
					st.put_g(lx, hh, z0, flower_g)


static func _build_vertical_boundary(
	st: _LandCtx, x0: int, z0: int, z1: int, style: StringName,
	stone_g: StringName, bark_g: StringName, bush_g: StringName, leaf_g: StringName,
	moss_g: StringName, seed_val: int
) -> void:
	for lz in range(z0, z1 + 1):
		var wall_h := 10 + ((lz / 7) % 2)
		for ly in range(0, wall_h):
			for dx in range(0, 3):
				if ly >= wall_h - 1 and dx == 2:
					continue
				if style == &"granite_dyke":
					st.put_ashlar(x0 + dx, ly, lz, stone_g)
				else:
					st.put_rubble(x0 + dx, ly, lz, stone_g)
		if style == &"hedgerow_drystone" and lz % 12 < 8:
			var hh := 13 + RealmRng.draw_int_range(seed_val, lz, RealmRng.STREAM_CNT_FLORA, 20, 0, 0, 3)
			if lz % 5 == 0:
				st.fill_box_g(x0 + 3, 0, lz, x0 + 3, hh - 3, lz, bark_g)
			for ly in range(0, hh):
				st.put_g(x0 + 3, ly, lz, bush_g if ly < 6 else leaf_g)
		elif lz % 5 == 0:
			st.put_g(x0 + 1, wall_h, lz, moss_g)


## Builds a capsule-walkable wooden stile spanning the parish boundary wall (width=17, riser=3, going=5).
static func _build_wooden_stile(
	st: _LandCtx, x0: int, x1: int, z_mid: int,
	timber_g: StringName, plank_g: StringName, stone_g: StringName
) -> void:
	# Clear full air volume above stile so RigActor capsule walks cleanly over top
	st.clear_box(x0, 0, z_mid - 14, x1, 44, z_mid + 14)
	# Central wall sill beneath stile top plank (y = 0..8, z = z_mid - 2 .. z_mid + 2)
	for ly in range(0, 9):
		for lz in range(z_mid - 2, z_mid + 3):
			for lx in range(x0, x1 + 1):
				st.put_rubble(lx, ly, lz, stone_g)
	# Top plank deck (y = 9, z = z_mid - 3 .. z_mid + 3)
	st.fill_box_g(x0, 9, z_mid - 3, x1, 9, z_mid + 3, plank_g)
	# South & North symmetrical 2-step wooden stairs (riser = 3 vox, going = 5 vox -> super smooth!)
	# Step 2 (top-1): y = 0..6, z = z_mid +/- (4..8)
	st.fill_box_g(x0, 0, z_mid + 4, x1, 5, z_mid + 8, timber_g)
	st.fill_box_g(x0, 6, z_mid + 4, x1, 6, z_mid + 8, plank_g)
	st.fill_box_g(x0, 0, z_mid - 8, x1, 5, z_mid - 4, timber_g)
	st.fill_box_g(x0, 6, z_mid - 8, x1, 6, z_mid - 4, plank_g)
	# Step 1 (ground+3): y = 0..3, z = z_mid +/- (9..13)
	st.fill_box_g(x0, 0, z_mid + 9, x1, 2, z_mid + 13, timber_g)
	st.fill_box_g(x0, 3, z_mid + 9, x1, 3, z_mid + 13, plank_g)
	st.fill_box_g(x0, 0, z_mid - 13, x1, 2, z_mid - 9, timber_g)
	st.fill_box_g(x0, 3, z_mid - 13, x1, 3, z_mid - 9, plank_g)
	# Flanking sturdy handposts outside walking lane (x0 - 2..x0 - 1 and x1 + 1..x1 + 2)
	for side_x: int in [x0 - 2, x1 + 1]:
		st.fill_box_g(side_x, 0, z_mid - 2, side_x + 1, 21, z_mid + 1, timber_g)
		st.fill_box_g(side_x, 22, z_mid - 2, side_x + 1, 22, z_mid + 1, plank_g)


static func _build_arable_strip(
	st: _LandCtx, x0: int, z0: int, x1: int, z1: int,
	crop_g: StringName, style: StringName, soil_g: StringName,
	stone_g: StringName, water_g: StringName, seed_val: int
) -> void:
	# Low field border curb or terrace retaining ledge
	if style == &"stone_terrace" or style == &"fungal_terrace":
		for lx in range(x0, x1 + 1):
			st.fill_box_g(lx, 0, z0, lx, 2, z0 + 1, stone_g)
			st.fill_box_g(lx, 0, z1 - 1, lx, 2, z1, stone_g)
		for lz in range(z0, z1 + 1):
			st.fill_box_g(x0, 0, lz, x0 + 1, 2, lz, stone_g)
			st.fill_box_g(x1 - 1, 0, lz, x1, 2, lz, stone_g)
		# Elevated soil bed
		st.fill_box_g(x0 + 2, 0, z0 + 2, x1 - 2, 1, z1 - 2, soil_g)
	elif style == &"wetland_bund":
		# Raised earth bund framing shallow irrigated paddy rows
		for lx in range(x0, x1 + 1):
			st.fill_box_g(lx, 0, z0, lx, 1, z0 + 1, soil_g)
			st.fill_box_g(lx, 0, z1 - 1, lx, 1, z1, soil_g)
		for lz in range(z0, z1 + 1):
			st.fill_box_g(x0, 0, lz, x0 + 1, 1, lz, soil_g)
			st.fill_box_g(x1 - 1, 0, lz, x1, 1, lz, soil_g)

	# Plowed ridge-and-furrow rows running east-west
	var base_y := 2 if (style == &"stone_terrace" or style == &"fungal_terrace") else 0
	for lz in range(z0 + 2, z1 - 1):
		var row_phase := posmod(lz - z0, 4)
		for lx in range(x0 + 2, x1 - 1):
			if row_phase == 0 or row_phase == 1:
				# Plowed ridge soil + growing crop stalks!
				st.put_g(lx, base_y, lz, soil_g)
				var stalk_h := 3 + RealmRng.draw_int_range(seed_val, lx * 131 + lz, RealmRng.STREAM_PLR_FARM, 1, 0, 0, 3)
				if crop_g == &"crop":
					stalk_h = 2 + (stalk_h % 2)
				elif crop_g == &"fungus":
					stalk_h = 2 + (stalk_h % 3)
				for sy in range(1, stalk_h + 1):
					st.put_g(lx, base_y + sy, lz, crop_g)
			else:
				# Furrow trough (soil or shallow irrigation water for wetland_bund)
				if style == &"wetland_bund":
					st.put_g(lx, -1, lz, water_g)
				else:
					st.put_g(lx, -1, lz, soil_g)


## Builds a 100% 6-connected orchard fruit tree (grounded trunk + boughs + rounded crown + blossoms/apples).
static func _build_orchard_tree(
	st: _LandCtx, cx: int, cz: int,
	bark_g: StringName, leaf_g: StringName, fruit_g: StringName, seed_val: int
) -> void:
	var trunk_h := 16 + RealmRng.draw_int_range(seed_val, 1, RealmRng.STREAM_CNT_FLORA, 50, 0, 0, 4)
	# Root flare & thick 2x2 grounded trunk
	st.fill_box_g(cx - 1, -1, cz - 1, cx + 1, 2, cz + 1, bark_g)
	st.fill_box_g(cx, 0, cz, cx + 1, trunk_h + 2, cz + 1, bark_g)
	# 4 short horizontal branches ensuring full 6-connected support for lower crown
	st.fill_box_g(cx - 3, trunk_h, cz, cx + 4, trunk_h + 1, cz + 1, bark_g)
	st.fill_box_g(cx, trunk_h, cz - 3, cx + 1, trunk_h + 1, cz + 4, bark_g)
	# Layered rounded crown strictly connected in solid ellipsoidal shells (no isolated voxels!)
	var crown_cy := trunk_h + 6
	var rad_xz := 7
	var rad_y := 6
	for dy in range(-rad_y, rad_y + 1):
		for dz in range(-rad_xz, rad_xz + 1):
			for dx in range(-rad_xz, rad_xz + 1):
				var nx := float(dx) / float(rad_xz)
				var ny := float(dy) / float(rad_y)
				var nz := float(dz) / float(rad_xz)
				var d2 := nx * nx + ny * ny + nz * nz
				if d2 <= 1.0:
					var wx := cx + dx
					var wy := crown_cy + dy
					var wz := cz + dz
					var is_fruit := d2 > 0.68 and dy <= 2 and dy >= -2 \
						and RealmRng.draw_chance(seed_val, wx * 37 + wz * 17 + wy, RealmRng.STREAM_CNT_FLORA, 55, 0, 0.14)
					st.put_g(wx, wy, wz, fruit_g if is_fruit else leaf_g)


static func _build_post_and_rail_fence(
	st: _LandCtx, x0: int, z0: int, x1: int, z1: int,
	timber_g: StringName, plank_g: StringName
) -> void:
	# North, South, East fences continuous; West fence has an open 12-vox farm gate facing the lane (z: 74..85)!
	for lx in range(x0, x1 + 1):
		if (lx - x0) % 8 == 0 or lx == x1:
			st.fill_box_g(lx, 0, z0, lx + 1, 11, z0 + 1, timber_g)
			st.fill_box_g(lx, 0, z1 - 1, lx + 1, 11, z1, timber_g)
		st.fill_box_g(lx, 4, z0, lx, 5, z0, plank_g)
		st.fill_box_g(lx, 8, z0, lx, 9, z0, plank_g)
		st.fill_box_g(lx, 4, z1, lx, 5, z1, plank_g)
		st.fill_box_g(lx, 8, z1, lx, 9, z1, plank_g)
	for lz in range(z0, z1 + 1):
		if (lz - z0) % 8 == 0 or lz == z1:
			st.fill_box_g(x1 - 1, 0, lz, x1, 11, lz + 1, timber_g)
		st.fill_box_g(x1, 4, lz, x1, 5, lz, plank_g)
		st.fill_box_g(x1, 8, lz, x1, 9, lz, plank_g)
		# West fence with open gate at z: 74..85
		if lz < 74 or lz > 85:
			if (lz - z0) % 8 == 0 or lz == 73 or lz == 86 or lz == z1:
				st.fill_box_g(x0, 0, lz, x0 + 1, 12, lz + 1, timber_g)
			st.fill_box_g(x0, 4, lz, x0, 5, lz, plank_g)
			st.fill_box_g(x0, 8, lz, x0, 9, lz, plank_g)


## Builds a charming grounded voxel sheep or cow standing firmly on pasture grass (0 floaters!).
static func _build_livestock(st: _LandCtx, cx: int, cz: int, kind: StringName, face_east: bool) -> void:
	var body_g := &"wool" if kind == &"sheep" else &"fur"
	var head_g := &"dark" if kind == &"sheep" else &"bark"
	var dx := 1 if face_east else -1
	if kind == &"sheep":
		# 4 grounded legs (y = 0..2)
		for lx: int in [cx - 2, cx + 2]:
			for lz: int in [cz - 1, cz + 1]:
				st.fill_box_g(lx, 0, lz, lx, 2, lz, head_g)
		# Woolly torso (y = 3..7)
		st.fill_box_g(cx - 3, 3, cz - 2, cx + 3, 7, cz + 2, body_g)
		st.fill_box_g(cx - 2, 8, cz - 1, cx + 2, 8, cz + 1, body_g)
		# Head protruding cleanly from torso
		var hx := cx + dx * 4
		st.fill_box_g(hx - 1, 5, cz - 1, hx + 1, 7, cz + 1, head_g)
	else:
		# Cattle: slightly taller & broader grounded ox/cow
		for lx: int in [cx - 3, cx + 3]:
			for lz: int in [cz - 2, cz + 2]:
				st.fill_box_g(lx, 0, lz, lx, 3, lz, &"bark")
		st.fill_box_g(cx - 4, 4, cz - 2, cx + 4, 9, cz + 2, body_g)
		var hx := cx + dx * 5
		st.fill_box_g(hx - 1, 6, cz - 1, hx + 1, 9, cz + 1, head_g)
		# Small bone horns attached to top of head
		st.put_g(hx, 10, cz - 1, &"bone")
		st.put_g(hx, 10, cz + 1, &"bone")


# ===================================================================== Internal Build Context & Transforms

class _LandCtx extends RefCounted:
	var vol: VoxelVolume
	var pal: VoxelPalette
	var prof: Dictionary
	var mats: Dictionary
	var plan: Dictionary
	var origin: Vector3i
	var lot: Vector3i
	var vsz: Vector3i

	var door_world_pos: Vector3i = Vector3i.ZERO
	var door_facing: Vector3i = Vector3i(0, 0, 1)
	var walk_start_world: Vector3i = Vector3i.ZERO
	var walk_target_world: Vector3i = Vector3i.ZERO
	var parcels: Array[Dictionary] = []
	var floors: Array[Dictionary] = []
	var anchors: Dictionary = {}
	var features_placed: Array[StringName] = []
	var lights: Array[Dictionary] = []

	func _init(v: VoxelVolume, p: VoxelPalette, pr: Dictionary, pl: Dictionary, o: Vector3i, lsz: Vector3i) -> void:
		vol = v
		pal = p
		prof = pr
		mats = pr.materials
		plan = pl
		origin = o
		lot = lsz
		vsz = v.get_size()

	func wp(lx: int, ly: int, lz: int) -> Vector3i:
		return origin + Vector3i(lx, ly, lz)

	func in_lot(p: Vector3i) -> bool:
		return (
			p.x >= origin.x and p.x < origin.x + lot.x
			and p.y >= origin.y - GROUND_PAD_DEPTH and p.y < origin.y + lot.y
			and p.z >= origin.z and p.z < origin.z + lot.z
			and p.x >= 0 and p.y >= 0 and p.z >= 0
			and p.x < vsz.x and p.y < vsz.y and p.z < vsz.z
		)

	func grp(role: StringName, fallbacks: Array) -> StringName:
		if mats.has(role):
			var g: StringName = mats[role]
			if pal.groups.has(g):
				return g
		if pal.groups.has(role):
			return role
		for fb: StringName in fallbacks:
			if pal.groups.has(fb):
				return fb
		return &"stone"

	func pick_g(group: StringName, p: Vector3i) -> int:
		var gn := group if pal.groups.has(group) else &"stone"
		return pal.pick(gn, p.x, p.y, p.z)

	func put(lx: int, ly: int, lz: int, id: int) -> void:
		var p := wp(lx, ly, lz)
		if in_lot(p):
			vol.set_voxel(p.x, p.y, p.z, id)

	func put_g(lx: int, ly: int, lz: int, group: StringName) -> void:
		var p := wp(lx, ly, lz)
		if in_lot(p):
			vol.set_voxel(p.x, p.y, p.z, pick_g(group, p))

	func put_ashlar(lx: int, ly: int, lz: int, group: StringName) -> void:
		var p := wp(lx, ly, lz)
		if in_lot(p):
			var gn := group if pal.groups.has(group) else &"ashlar"
			var id := Masonry.ashlar(pal, p.x, p.y, p.z, gn) if pal.groups.has(&"mortar") else pick_g(gn, p)
			vol.set_voxel(p.x, p.y, p.z, id)

	func put_rubble(lx: int, ly: int, lz: int, group: StringName) -> void:
		var p := wp(lx, ly, lz)
		if in_lot(p):
			var gn := group if pal.groups.has(group) else &"cobble"
			var id := Masonry.rubble(pal, p.x, p.y, p.z, gn)
			vol.set_voxel(p.x, p.y, p.z, id)

	func fill_box_g(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, group: StringName) -> void:
		for y in range(mini(y0, y1), maxi(y0, y1) + 1):
			for z in range(mini(z0, z1), maxi(z0, z1) + 1):
				for x in range(mini(x0, x1), maxi(x0, x1) + 1):
					put_g(x, y, z, group)

	func clear_box(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int) -> void:
		for y in range(mini(y0, y1), maxi(y0, y1) + 1):
			for z in range(mini(z0, z1), maxi(z0, z1) + 1):
				for x in range(mini(x0, x1), maxi(x0, x1) + 1):
					put(x, y, z, 0)

	func build_foundation_pad(surface_g: StringName, sub_g: StringName) -> void:
		for y in range(-GROUND_PAD_DEPTH, 0):
			var g := surface_g if y == -1 else sub_g
			for z in range(0, lot.z):
				for x in range(0, lot.x):
					put_g(x, y, z, g)

	func paint_surface(x0: int, z0: int, x1: int, z1: int, group: StringName) -> void:
		for z in range(mini(z0, z1), maxi(z0, z1) + 1):
			for x in range(mini(x0, x1), maxi(x0, x1) + 1):
				put_g(x, -1, z, group)

	func finalize() -> Dictionary:
		var res := {
			"ok": true,
			"type": &"land_plan",
			"biome": plan["biome"],
			"culture": plan["culture"],
			"boundary_style": plan["boundary_style"],
			"arable_style": plan["arable_style"],
			"livestock_kind": plan["livestock_kind"],
			"volume": vol,
			"palette": pal,
			"lot_origin": origin,
			"lot_size": lot,
			"ground_y": origin.y - 1,
			"ground_pad_depth": GROUND_PAD_DEPTH,
			"footprint": Rect2i(origin.x, origin.z, lot.x, lot.z),
			"bounds": AABB(Vector3(origin.x, origin.y - GROUND_PAD_DEPTH, origin.z), Vector3(lot.x, lot.y + GROUND_PAD_DEPTH, lot.z)),
			"door_world_pos": door_world_pos,
			"door_facing": door_facing,
			"walk_start_world": walk_start_world,
			"walk_target_world": walk_target_world,
			"parcels": parcels,
			"floors": floors,
			"anchors": anchors,
			"features_placed": features_placed,
			"lights": lights,
		}
		res["hash"] = LandPlan._compute_world_hash(vol, origin, lot, res)
		return res


static func _rot_local_pt(lp: Vector3i, canon_lot: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(1, 0, 0):
		return Vector3i(lp.z, lp.y, canon_lot.x - 1 - lp.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(canon_lot.x - 1 - lp.x, lp.y, canon_lot.z - 1 - lp.z)
	if facing == Vector3i(-1, 0, 0):
		return Vector3i(canon_lot.z - 1 - lp.z, lp.y, lp.x)
	return lp


static func _rot_dir(d: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(1, 0, 0):
		return Vector3i(d.z, d.y, -d.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(-d.x, d.y, -d.z)
	if facing == Vector3i(-1, 0, 0):
		return Vector3i(-d.z, d.y, d.x)
	return d


static func _rot_world_pt(wp_in: Vector3i, s_origin: Vector3i, canon_lot: Vector3i, d_origin: Vector3i, facing: Vector3i) -> Vector3i:
	return d_origin + _rot_local_pt(wp_in - s_origin, canon_lot, facing)


static func _rot_rect(r: Rect2i, s_origin: Vector3i, canon_lot: Vector3i, d_origin: Vector3i, facing: Vector3i) -> Rect2i:
	var p0 := _rot_world_pt(Vector3i(r.position.x, s_origin.y, r.position.y), s_origin, canon_lot, d_origin, facing)
	var p1 := _rot_world_pt(Vector3i(r.position.x + r.size.x - 1, s_origin.y, r.position.y + r.size.y - 1), s_origin, canon_lot, d_origin, facing)
	var x0 := mini(p0.x, p1.x)
	var z0 := mini(p0.z, p1.z)
	return Rect2i(x0, z0, maxi(p0.x, p1.x) - x0 + 1, maxi(p0.z, p1.z) - z0 + 1)


static func _blit_and_transform(
	src: VoxelVolume, s_origin: Vector3i, canon_lot: Vector3i,
	dst: VoxelVolume, d_origin: Vector3i, dest_lot: Vector3i, facing: Vector3i, res: Dictionary
) -> Dictionary:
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
	out["ground_y"] = d_origin.y - 1
	out["footprint"] = Rect2i(d_origin.x, d_origin.z, dest_lot.x, dest_lot.z)
	out["bounds"] = AABB(Vector3(d_origin.x, d_origin.y - GROUND_PAD_DEPTH, d_origin.z), Vector3(dest_lot.x, dest_lot.y + GROUND_PAD_DEPTH, dest_lot.z))
	out["door_world_pos"] = _rot_world_pt(res["door_world_pos"], s_origin, canon_lot, d_origin, facing)
	out["door_facing"] = _rot_dir(res["door_facing"], facing)
	out["walk_start_world"] = _rot_world_pt(res["walk_start_world"], s_origin, canon_lot, d_origin, facing)
	out["walk_target_world"] = _rot_world_pt(res["walk_target_world"], s_origin, canon_lot, d_origin, facing)

	var new_parcels: Array[Dictionary] = []
	for p: Dictionary in res["parcels"]:
		var np := p.duplicate(true)
		np["rect"] = _rot_rect(p["rect"], s_origin, canon_lot, d_origin, facing)
		new_parcels.append(np)
	out["parcels"] = new_parcels

	var new_floors: Array[Dictionary] = []
	for fl: Dictionary in res["floors"]:
		var nf := fl.duplicate(true)
		nf["y"] = d_origin.y + (int(fl["y"]) - s_origin.y)
		nf["rect"] = _rot_rect(fl["rect"], s_origin, canon_lot, d_origin, facing)
		new_floors.append(nf)
	out["floors"] = new_floors

	var new_anchors := {}
	for ak in res["anchors"]:
		var av: Variant = res["anchors"][ak]
		if av is Vector3i:
			new_anchors[ak] = _rot_world_pt(av, s_origin, canon_lot, d_origin, facing)
		else:
			new_anchors[ak] = av
	out["anchors"] = new_anchors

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
		"type": String(res["type"]),
		"biome": String(res["biome"]),
		"culture": String(res["culture"]),
		"boundary_style": String(res["boundary_style"]),
		"arable_style": String(res["arable_style"]),
		"livestock_kind": String(res["livestock_kind"]),
		"door": [res["door_world_pos"].x, res["door_world_pos"].y, res["door_world_pos"].z],
		"facing": [res["door_facing"].x, res["door_facing"].y, res["door_facing"].z],
		"parcel_count": (res["parcels"] as Array).size(),
	}
	ctx.update(RealmRng.canonical_json(meta).to_utf8_buffer())
	return ctx.finish().hex_encode()
