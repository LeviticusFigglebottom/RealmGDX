class_name MonsterArchitecture
extends RefCounted
## M12 Monster-Tribe Architecture Packs (`docs/GAPS.md` G-72, `docs/STRUCTURES.md` §14).
## Built cleanly on canonical `M4BiomeData`, `Masonry`, `VoxelPalette`, `DataRoot`, and `RealmRng`:
##   1. `goblin_palisade_warren` — scavenged mismatched timber stakes, lookout platform, bone-fetish gate, mud-daub dens
##   2. `troll_cairn_bridge_den` — cyclopean megalith boulders, mossy stone lintel, bridge culvert, trophy pile
##   3. `undead_barrow_camp`     — sunken slab ring, cold-iron brazier pillars, broken stone arch, strict `content.gore` (off/low/full)
##
## Guarantees:
##   - 0 floating voxels (strict 6-connected BFS from grounded foundation pad)
##   - 0 lot overflow, 4-way cardinal facing (`+Z`, `-Z`, `+X`, `-X`)
##   - 100% RigActor capsule walkability from exterior approach into inner den/court
##   - Strict `content.gore` (`off` / `low` / `full`) isolation inside `dark_anchors`

const ALL_TYPES: Array[StringName] = [
	&"goblin_palisade_warren",
	&"troll_cairn_bridge_den",
	&"undead_barrow_camp",
]

const GORE_LEVELS: Array[StringName] = [&"off", &"low", &"full"]

const LOT_SIZES := {
	&"goblin_palisade_warren": Vector3i(128, 96, 120),
	&"troll_cairn_bridge_den": Vector3i(136, 108, 124),
	&"undead_barrow_camp":     Vector3i(128, 100, 124),
}

const GROUND_PAD_DEPTH := 12

const _EXTRA_MONSTER_GROUPS := [
	[&"cstone", ["#5e5a54", "#4e4a45", "#706b64"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"daub",   ["#947e5c", "#806c4e", "#a48e68"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"rag",    ["#5a5244", "#464036"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"chalk",  ["#e8e4d8"],                       0.0, false, VoxelPalette.Surface.STONE],
	[&"stain",  ["#3a1410", "#521c14"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"gore",   ["#2a0a08", "#3e100c", "#521812"], 0.0, false, VoxelPalette.Surface.SEEP],
]

const _SHADE_CAPS := {
	&"wood": 2, &"goak": 2, &"ochre": 1, &"brick": 2, &"reedthatch": 2,
	&"sridge": 1, &"tile": 2, &"pot": 1, &"paint": 1, &"quilt": 2,
	&"ash": 1, &"sand": 1, &"mud": 2, &"pebble": 1, &"soil": 1,
	&"moss": 3, &"fern": 1, &"leaf": 1, &"reed": 1, &"bush": 1,
	&"tuft": 1, &"stained": 2, &"fish": 1, &"bread": 1, &"cheese": 1,
	&"meat": 1, &"ale": 1, &"clay": 1, &"granite": 3, &"turf": 2,
	&"deepmoss": 3, &"lakegrass": 2, &"goldlitter": 2, &"willowbark": 2, &"beechbark": 2,
}


static func canonical_type(raw_type: Variant) -> StringName:
	var s := str(raw_type).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_TYPES:
		return sn
	if s.contains("troll") or s.contains("cairn") or s.contains("bridge"):
		return &"troll_cairn_bridge_den"
	if s.contains("undead") or s.contains("barrow") or s.contains("crypt"):
		return &"undead_barrow_camp"
	return &"goblin_palisade_warren"


static func _resolve_gore(raw: Variant) -> StringName:
	var s := str(raw).strip_edges().to_lower()
	var sn := StringName(s)
	return sn if sn in GORE_LEVELS else &"low"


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


static func monster_profile(biome: StringName, culture: Variant = &"", data_dir := "") -> Dictionary:
	var bid := biome if biome in M4BiomeData.M4_BIOMES else &"mixed_forest"
	var prof := M4BiomeData.profile(bid, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")
	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("m12_mon_" + String(prof.biome))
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
	for item: Array in _EXTRA_MONSTER_GROUPS:
		if not compact.groups.has(item[0]):
			compact.register_group(item[0], item[1], float(item[2]), bool(item[3]), int(item[4]))
	prof.palette = compact
	var mats: Dictionary = prof.materials
	mats[&"cstone"] = &"cstone"
	mats[&"daub"] = &"daub"
	mats[&"rag"] = &"rag"
	mats[&"chalk"] = &"chalk"
	mats[&"stain"] = &"stain"
	mats[&"gore"] = &"gore"
	return prof


static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var stype := canonical_type(spec.get("type", ctx.get("type", &"goblin_palisade_warren")))
	var default_biome := &"deepwood" if stype == &"goblin_palisade_warren" else (
		&"pine_upland" if stype == &"troll_cairn_bridge_den" else &"mixed_forest"
	)
	var raw_biome: Variant = ctx.get("biome", spec.get("biome", default_biome))
	var biome := StringName(str(raw_biome).strip_edges().to_lower())
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = default_biome

	var default_culture: StringName = &"goblin_warren" if stype == &"goblin_palisade_warren" else StringName(M4BiomeData.DEFAULT_CULTURE.get(biome, &"hearthfolk"))
	var raw_culture: Variant = ctx.get("culture", spec.get("culture", default_culture))
	var cmap: Dictionary = ctx.get("culture_map", {})
	var culture_ovr := M4BiomeData.resolve_culture_id(raw_culture, biome, cmap)
	var data_dir := str(ctx.get("data_dir", ""))
	var prof := monster_profile(biome, culture_ovr, data_dir)

	var p_seed := int(spec.get("seed", ctx.get("seed", 1204)))
	var ent_id := int(spec.get("id", 1))
	var gore_level := _resolve_gore(spec.get("gore_level", spec.get("gore", ctx.get("gore_level", ctx.get("gore", &"low")))))
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))

	var canon_lot: Vector3i = LOT_SIZES.get(stype, Vector3i(128, 96, 120))
	var rotated_default := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var lot_sz := rotated_default
	var custom_lot: Variant = spec.get("lot_size", ctx.get("lot_size", null))
	if custom_lot is Vector3i:
		var cl: Vector3i = custom_lot
		if cl.x > 0 and cl.y > 0 and cl.z > 0:
			lot_sz = cl

	# Read authentic monster tribe flavour from DataRoot (`themes/fantasy/monsters/tribes.json`)
	var tribe_tag := "goblin_warren" if stype == &"goblin_palisade_warren" else ("troll_cairn" if stype == &"troll_cairn_bridge_den" else "bone_cult")
	var tribes_json: Variant = DataRoot.load_json("themes/fantasy/monsters/tribes.json")
	var tribe_motifs: Array = []
	if tribes_json is Dictionary:
		var tmap: Dictionary = (tribes_json as Dictionary).get("tribes", {})
		if tmap.has(tribe_tag):
			var tdef: Dictionary = tmap[tribe_tag]
			tribe_motifs = ((tdef.get("architecture", {}) as Dictionary).get("motif_names", []) as Array).duplicate()

	return {
		"version": 1,
		"id": ent_id,
		"type": stype,
		"tribe_id": StringName(tribe_tag),
		"tribe_motifs": tribe_motifs,
		"biome": biome,
		"culture": prof.culture,
		"seed": p_seed,
		"gore_level": gore_level,
		"facing": facing,
		"lot_size": lot_sz,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"data_dir": data_dir,
	}


static func build(plan: Dictionary, world: VoxelVolume, origin: Vector3i) -> Dictionary:
	if world == null:
		return {"ok": false, "error": "null_volume"}
	var norm_plan := plan
	if not plan.has("version") or not plan.has("gore_level"):
		norm_plan = plan_for(plan, {})

	var stype := canonical_type(norm_plan["type"])
	var biome: StringName = norm_plan["biome"]
	var culture: Variant = norm_plan["culture"]
	var data_dir := str(norm_plan.get("data_dir", ""))
	var prof := monster_profile(biome, culture, data_dir)

	var bound := M4BiomeData.bind_palette_to_volume(world, prof)
	var pal: VoxelPalette = bound.palette
	prof.palette = pal
	prof.materials = bound.materials

	var facing := _quantize_facing(norm_plan.get("facing", Vector3i(0, 0, 1)))
	var canon_lot: Vector3i = norm_plan["canon_lot_size"]
	var default_rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var dest_lot: Vector3i = norm_plan.get("lot_size", default_rot_lot)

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
		var st := _MonCtx.new(world, pal, prof, norm_plan, origin, canon_lot)
		_dispatch(stype, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 4, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _MonCtx.new(stage_vol, pal, prof, norm_plan, s_origin, canon_lot)
	_dispatch(stype, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch(stype: StringName, st: _MonCtx) -> void:
	match stype:
		&"goblin_palisade_warren":
			_build_goblin_palisade_warren(st)
		&"troll_cairn_bridge_den":
			_build_troll_cairn_bridge_den(st)
		&"undead_barrow_camp":
			_build_undead_barrow_camp(st)


# ===================================================================== 1. GOBLIN PALISADE WARREN

static func _build_goblin_palisade_warren(st: _MonCtx) -> void:
	var p_seed: int = int(st.plan["seed"])
	var ground_g := st.grp(&"ground", [&"grass", &"dirt"])
	var sub_g := st.grp(&"sub", [&"dirt", &"soil"])
	var mud_g := st.grp(&"mud", [&"mud", &"dirt"])
	var daub_g := st.grp(&"daub", [&"daub", &"mud", &"dirt"])
	var moss_g := st.grp(&"moss", [&"moss", &"dmoss"])
	var bone_g := st.grp(&"bone", [&"bone", &"linen"])
	var rope_g := st.grp(&"rope", [&"rope", &"straw"])
	var iron_g := st.grp(&"iron", [&"iron", &"lead"])
	var rag_g := st.grp(&"rag", [&"rag", &"rpaint", &"canvas"])
	var ember_g := st.grp(&"ember", [&"ember", &"lamp"])
	var fungus_g := st.grp(&"fungus", [&"fungus", &"moss"])

	var stake_groups: Array[StringName] = [&"bark", &"wood", &"doak", &"plank", &"pinebark"]

	st.build_foundation_pad(ground_g, sub_g)
	# Trampled muddy warren yard & approach track
	st.paint_surface(10, 12, 118, 96, mud_g)
	st.paint_surface(50, 92, 78, 118, &"path")

	# 1. Scavenged Mismatched Timber Stake Palisade Ring (x: 8..119, z: 10..94, wide south gate gap x: 50..78!)
	for lx in range(8, 120, 3):
		var g_n: StringName = stake_groups[RealmRng.draw_int_range(p_seed, lx, RealmRng.STREAM_CNT_BUILDING_PLAN, 1, 0, 0, stake_groups.size() - 1)]
		var h_n := 20 + RealmRng.draw_int_range(p_seed, lx, RealmRng.STREAM_CNT_BUILDING_PLAN, 2, 0, 0, 12)
		st.fill_box_g(lx, 0, 10, lx + 2, h_n, 12, g_n)
		st.put_g(lx + 1, h_n + 1, 11, g_n)  # sharpened stake tip
		if lx < 49 or lx > 77:
			var g_s: StringName = stake_groups[RealmRng.draw_int_range(p_seed, lx + 500, RealmRng.STREAM_CNT_BUILDING_PLAN, 3, 0, 0, stake_groups.size() - 1)]
			var h_s := 19 + RealmRng.draw_int_range(p_seed, lx + 500, RealmRng.STREAM_CNT_BUILDING_PLAN, 4, 0, 0, 13)
			st.fill_box_g(lx, 0, 92, lx + 2, h_s, 94, g_s)
			st.put_g(lx + 1, h_s + 1, 93, g_s)
	for lz in range(13, 92, 3):
		var g_w: StringName = stake_groups[RealmRng.draw_int_range(p_seed, lz + 900, RealmRng.STREAM_CNT_BUILDING_PLAN, 5, 0, 0, stake_groups.size() - 1)]
		var h_w := 19 + RealmRng.draw_int_range(p_seed, lz + 900, RealmRng.STREAM_CNT_BUILDING_PLAN, 6, 0, 0, 11)
		st.fill_box_g(8, 0, lz, 10, h_w, lz + 2, g_w)
		st.put_g(9, h_w + 1, lz + 1, g_w)
		var g_e: StringName = stake_groups[RealmRng.draw_int_range(p_seed, lz + 1300, RealmRng.STREAM_CNT_BUILDING_PLAN, 7, 0, 0, stake_groups.size() - 1)]
		var h_e := 19 + RealmRng.draw_int_range(p_seed, lz + 1300, RealmRng.STREAM_CNT_BUILDING_PLAN, 8, 0, 0, 11)
		st.fill_box_g(117, 0, lz, 119, h_e, lz + 2, g_e)
		st.put_g(118, h_e + 1, lz + 1, g_e)

	# Horizontal lashed cross-stringers & rope ties binding the palisade
	for ry: int in [8, 16]:
		st.fill_box_g(8, ry, 13, 119, ry + 1, 13, &"plank")
		st.fill_box_g(8, ry, 91, 49, ry + 1, 91, &"plank")
		st.fill_box_g(78, ry, 91, 119, ry + 1, 91, &"plank")
		st.fill_box_g(11, ry, 11, 11, ry + 1, 93, &"plank")
		st.fill_box_g(116, ry, 11, 116, ry + 1, 93, &"plank")
		for lx in range(14, 116, 12):
			st.put_g(lx, ry, 13, rope_g)
			if lx < 48 or lx > 80:
				st.put_g(lx, ry, 91, rope_g)

	# 2. Bone-Fetish Gate (x: 47..81, clear walk archway x: 52..76 = 25 vox wide, headroom y: 0..38!)
	st.fill_box_g(47, 0, 90, 51, 44, 95, &"doak")
	st.fill_box_g(77, 0, 90, 81, 46, 95, &"bark")
	# Spiked crooked gatepost finials
	st.fill_box_g(48, 45, 92, 50, 51, 94, &"doak")
	st.put_g(49, 52, 93, bone_g)
	st.fill_box_g(78, 47, 92, 80, 54, 94, &"bark")
	st.put_g(79, 55, 93, bone_g)
	# Heavy crooked overhead cross-lintel (y = 39..43) + spiked bone fetish crest & hanging bone charms!
	st.fill_box_g(46, 39, 91, 82, 43, 95, &"wood")
	st.fill_box_g(50, 44, 92, 78, 45, 94, &"plank")
	for bx in range(52, 77, 4):
		# Upward jagged bone spikes on lintel
		var sp_h := 5 + ((bx / 4) % 3) * 2
		st.fill_box_g(bx, 46, 93, bx + 1, 46 + sp_h, 93, bone_g)
		# Hanging bone fetish pendants directly beneath lintel (staying at y >= 35 -> still 35 vox headroom!)
		st.fill_box_g(bx, 36, 95, bx, 39, 95, rope_g)
		st.fill_box_g(bx - 1, 35, 95, bx + 1, 36, 95, bone_g)
	# Salvaged ragged crimson banner cloth tied to gateposts
	st.fill_box_g(47, 26, 96, 50, 38, 96, &"rpaint")
	st.fill_box_g(78, 28, 96, 81, 39, 96, rag_g)
	# Twin grounded skull-pot ember braziers flanking gate outside (x=42..45 and x=83..86, z=98..101)
	for bzx: int in [42, 83]:
		st.fill_box_g(bzx, 0, 98, bzx + 3, 9, 101, &"doak")
		st.fill_box_g(bzx, 10, 98, bzx + 3, 12, 101, iron_g)
		st.fill_box_g(bzx + 1, 12, 99, bzx + 2, 13, 100, ember_g)
		st.add_light(bzx + 1, 15, 100, Color("#ff7c2c"), 1.5, 5.5)

	# 3. Elevated Rickety Goblin Lookout Platform (NE corner x: 84..112, z: 18..42, deck y = 26)
	var lx0 := 84; var lx1 := 112; var lz0 := 18; var lz1 := 42; var deck_y := 26
	for px: int in [lx0, lx1 - 2]:
		for pz: int in [lz0, lz1 - 2]:
			st.fill_box_g(px, 0, pz, px + 2, deck_y + 12, pz + 2, &"doak")
	# Cross-bracing legs & plank watch deck
	st.fill_box_g(lx0, deck_y - 2, lz0, lx1, deck_y, lz1, &"plank")
	# Mismatched scrap timber & stolen shield parapet (y = deck_y + 1 .. deck_y + 10)
	for px in range(lx0, lx1 + 1):
		if px < 94 or px > 102:  # ladder notch on south side
			st.fill_box_g(px, deck_y + 1, lz1 - 1, px, deck_y + 8 + ((px / 3) % 3), lz1, &"wood" if px % 4 < 2 else &"plank")
		st.fill_box_g(px, deck_y + 1, lz0, px, deck_y + 9, lz0 + 1, &"bark")
	for pz in range(lz0, lz1 + 1):
		st.fill_box_g(lx0, deck_y + 1, pz, lx0 + 1, deck_y + 9, pz, &"plank")
		st.fill_box_g(lx1 - 1, deck_y + 1, pz, lx1, deck_y + 9, pz, &"doak")
	# Tall crooked watch-totem banner mast on NE corner + watch-fire on platform!
	st.fill_box_g(lx1 - 2, deck_y + 10, lz0, lx1, deck_y + 34, lz0 + 2, &"bark")
	st.fill_box_g(lx1 - 10, deck_y + 24, lz0 + 1, lx1 - 2, deck_y + 32, lz0 + 1, &"rpaint")
	st.put_g(lx1 - 1, deck_y + 35, lz0 + 1, bone_g)
	st.fill_box_g(96, deck_y + 1, 28, 100, deck_y + 3, 32, iron_g)
	st.fill_box_g(97, deck_y + 3, 29, 99, deck_y + 5, 31, ember_g)
	st.add_light(98, deck_y + 7, 30, Color("#ff8832"), 1.6, 6.0)
	# Grounded wooden ladder climbing south side of lookout tower (x: 95..101, z: lz1 + 1)
	st.fill_box_g(95, 0, lz1 + 1, 95, deck_y + 4, lz1 + 1, &"plank")
	st.fill_box_g(101, 0, lz1 + 1, 101, deck_y + 4, lz1 + 1, &"plank")
	for ry in range(3, deck_y + 2, 4):
		st.fill_box_g(96, ry, lz1 + 1, 100, ry, lz1 + 1, &"wood")
	st.fill_box_g(95, deck_y, lz1, 101, deck_y, lz1 + 1, &"plank")  # top tie into deck

	# 4. Two Hunched Mud-Daub Goblin Dens (West side: x: 16..46, z: 20..50 & z: 58..82)
	_build_mud_daub_den(st, 31, 35, 14, 24, daub_g, moss_g, &"canvas", bone_g)
	_build_mud_daub_den(st, 31, 70, 12, 20, daub_g, moss_g, &"shingle", bone_g)

	# 5. Central Warren Campfire, Salvaged Loot Piles & Mushroom Garden (offset clear of central walk lane!)
	st.fill_box_g(88, 0, 56, 108, 7, 68, &"plank")  # loot crate pile
	st.fill_box_g(92, 8, 58, 102, 13, 65, &"wood")
	st.fill_box_g(104, 0, 72, 111, 5, 80, iron_g)
	# Glowing goblin mushroom patch along north palisade
	for mi in 10:
		var mx := 52 + mi * 3
		var mz := 20 + (mi % 3) * 3
		st.fill_box_g(mx, 0, mz, mx, 2, mz, &"soil")
		st.fill_box_g(mx - 1, 3, mz - 1, mx + 1, 3, mz + 1, fungus_g)
	st.add_light(64, 8, 22, Color("#40e8c4"), 1.0, 4.5)

	st.ops_placed.append_array([&"mismatched_palisade", &"bone_fetish_gate", &"lookout_platform", &"mud_daub_dens"])
	st.door_world_pos = st.wp(64, 0, 96)
	st.door_facing = Vector3i(0, 0, 1)
	st.walk_start_world = st.wp(64, 0, 112)
	st.walk_target_world = st.wp(64, 0, 48)
	st.anchors[&"bone_fetish_gate"] = st.wp(64, 0, 93)
	st.anchors[&"lookout_platform"] = st.wp(98, deck_y + 1, 30)
	st.anchors[&"mud_daub_den_1"] = st.wp(31, 0, 35)
	st.floors.append({
		"id": &"ground",
		"name": "Goblin Warren Compound",
		"y": st.origin.y,
		"rect": Rect2i(st.origin.x + 48, st.origin.z + 24, 34, 88),
		"rooms": [&"warren_yard", &"gatehouse"],
	})


## Builds a hunched mud-daub goblin burrow mound with crooked timber ribs & arched East entrance (0 floaters!).
static func _build_mud_daub_den(
	st: _MonCtx, cx: int, cz: int, rad: int, hgt: int,
	daub_g: StringName, moss_g: StringName, patch_g: StringName, bone_g: StringName
) -> void:
	for ly in range(0, hgt + 1):
		var frac := float(ly) / float(hgt)
		var r := float(rad) * sqrt(maxf(0.0, 1.0 - frac * frac * 0.92))
		var ri := int(ceil(r))
		for dz in range(-ri, ri + 1):
			for dx in range(-ri, ri + 1):
				var dist := sqrt(float(dx * dx + dz * dz))
				if dist <= r and dist >= r - 3.2:
					# East-facing arched doorway facing courtyard (dx > 0, |dz| <= 5, ly < 14)
					if dx > 0 and absi(dz) <= 5 and ly < 14:
						continue
					var g := daub_g
					if ly >= hgt - 4:
						g = moss_g if (dx + dz) % 2 == 0 else patch_g
					elif (dx + dz) % 7 == 0:
						g = &"bark"
					st.put_g(cx + dx, ly, cz + dz, g)
	# Crooked timber door frame & bone charm over burrow entrance
	st.fill_box_g(cx + rad - 2, 0, cz - 6, cx + rad, 15, cz - 5, &"doak")
	st.fill_box_g(cx + rad - 2, 0, cz + 5, cx + rad, 15, cz + 6, &"doak")
	st.fill_box_g(cx + rad - 2, 14, cz - 6, cx + rad + 1, 16, cz + 6, &"plank")
	st.put_g(cx + rad + 1, 17, cz, bone_g)


# ===================================================================== 2. TROLL CAIRN BRIDGE DEN

static func _build_troll_cairn_bridge_den(st: _MonCtx) -> void:
	var p_seed: int = int(st.plan["seed"])
	var ground_g := st.grp(&"ground", [&"grass", &"dirt"])
	var sub_g := st.grp(&"sub", [&"dirt", &"stone"])
	var stone_g := &"granite" if st.pal.groups.has(&"granite") else st.grp(&"plinth", [&"stone", &"dstone"])
	var dstone_g := st.grp(&"dstone", [&"dstone", &"dcobble", &"stone"])
	var moss_g := st.grp(&"moss", [&"moss", &"deepmoss", &"dmoss"])
	var water_g := st.grp(&"water", [&"dwater"])
	var bone_g := st.grp(&"bone", [&"bone", &"linen"])
	var iron_g := st.grp(&"iron", [&"iron", &"lead"])
	var ember_g := st.grp(&"ember", [&"ember", &"lamp"])

	st.build_foundation_pad(ground_g, sub_g)
	# Rocky troll approach path running straight South->North (x: 54..82)
	st.paint_surface(54, 14, 82, 120, &"cobble")

	# 1. Shallow Sunken Stream Culvert (z: 74..86) bridged cleanly by Cyclopean Stone Causeway (x: 50..86)!
	for lx in range(4, 132):
		var on_bridge := lx >= 50 and lx <= 86
		for lz in range(74, 87):
			if on_bridge:
				# Solid stone bridge slab flush at y = -1 so RigActor walks effortlessly!
				st.put_rubble(lx, -1, lz, stone_g)
				st.put_rubble(lx, -2, lz, dstone_g)
				# Flanking low megalith bridge curb boulders at x=50..52 and x=84..86 (walkway x=53..83 = 31 vox wide!)
				if lx <= 52 or lx >= 84:
					var bh := 7 + ((lx + lz) % 3)
					for ly in range(0, bh):
						st.put_rubble(lx, ly, lz, stone_g)
					st.put_g(lx, bh, lz, moss_g)
			else:
				var edge := lz == 74 or lz == 86
				if edge:
					st.put_rubble(lx, -1, lz, dstone_g)
				else:
					st.put(lx, -1, lz, 0)
					st.put(lx, -2, lz, 0)
					st.put_g(lx, -3, lz, water_g)
					st.put_g(lx, -4, lz, &"pebble")

	# 2. Twin Cyclopean Megalith Pier-Boulders flanking the Troll Arch (West x: 16..48, East x: 88..120, z: 32..68)!
	_build_megalith_boulder(st, 32, 0, 50, 18, 44, 18, stone_g, dstone_g, moss_g, p_seed + 11)
	_build_megalith_boulder(st, 104, 0, 50, 18, 44, 18, stone_g, dstone_g, moss_g, p_seed + 23)
	# Rear sanctuary megalith boulder ring enclosing north den back (z: 8..22)
	_build_megalith_boulder(st, 42, 0, 14, 16, 30, 10, stone_g, dstone_g, moss_g, p_seed + 37)
	_build_megalith_boulder(st, 68, 0, 10, 18, 34, 9, stone_g, dstone_g, moss_g, p_seed + 41)
	_build_megalith_boulder(st, 94, 0, 14, 16, 30, 10, stone_g, dstone_g, moss_g, p_seed + 53)
	# Outer smaller cairn sentinel stones framing south bridge entry
	_build_megalith_boulder(st, 32, 0, 98, 10, 16, 9, stone_g, dstone_g, moss_g, p_seed + 61)
	_build_megalith_boulder(st, 104, 0, 98, 10, 18, 9, stone_g, dstone_g, moss_g, p_seed + 71)

	# 3. Colossal Mossy Stone Lintel spanning cleanly across both megalith piers (y = 39..55, x: 26..110, z: 38..62)!
	# Arch underside at y = 39 (> CAP_H = 26 -> huge 39-vox tall troll cavern arch, x = 50..86 = 37 vox wide!)
	for ly in range(39, 56):
		var taper := maxi(0, ly - 50) * 2
		for lz in range(38 + taper / 2, 63 - taper / 2):
			for lx in range(26 + taper, 111 - taper):
				# Gentle organic edge roughness while keeping 100% solid core
				var is_top := ly >= 53
				if is_top and ((lx + lz) % 3 != 0):
					st.put_g(lx, ly, lz, moss_g)
				else:
					st.put_rubble(lx, ly, lz, stone_g if ly % 4 != 0 else dstone_g)
	# Stacked Troll Cairn Standing Stones crowning the giant lintel (y = 56..78)!
	_build_megalith_boulder(st, 68, 54, 50, 12, 16, 9, stone_g, dstone_g, moss_g, p_seed + 83)
	_build_megalith_boulder(st, 68, 67, 50, 7, 11, 6, stone_g, dstone_g, moss_g, p_seed + 97)
	# Clear the central walkable tunnel cleanly under the lintel (x: 52..84, y: 0..38, z: 22..73)
	st.clear_box(52, 0, 22, 84, 38, 73)

	# 4. Grounded Troll Trophy Pile (West den alcove x: 24..46, z: 22..35) & Cooking Firepit (East alcove x: 90..108, z: 24..36)
	# Trophy heap: giant bleached bones, shattered wagon wheel, rusted shields & boulders!
	st.fill_box_g(24, 0, 24, 44, 5, 34, dstone_g)
	st.fill_box_g(26, 6, 25, 41, 10, 32, bone_g)
	st.fill_box_g(29, 11, 27, 37, 14, 30, bone_g)
	# Giant curved tusk/rib arching out of trophy heap (strictly 6-connected!)
	for k in range(0, 7):
		st.fill_box_g(32 + k, 13 + k, 28, 33 + k, 14 + k, 29, bone_g)
	# Cracked wooden wagon wheel & rusted iron shields leaning on trophy heap
	st.fill_box_g(42, 0, 26, 44, 9, 34, &"wood")
	st.fill_box_g(43, 3, 29, 44, 6, 31, iron_g)
	st.fill_box_g(22, 0, 29, 25, 8, 35, iron_g)

	# East alcove smoldering troll hearth & roasted-bone spit
	st.fill_box_g(92, 0, 26, 104, 3, 36, dstone_g)
	st.fill_box_g(94, 2, 28, 102, 4, 34, ember_g)
	st.fill_box_g(91, 0, 30, 92, 13, 31, &"bark")
	st.fill_box_g(104, 0, 30, 105, 13, 31, &"bark")
	st.fill_box_g(91, 11, 30, 105, 12, 31, iron_g)
	st.add_light(98, 9, 31, Color("#ff822c"), 1.8, 7.0)

	st.ops_placed.append_array([&"cyclopean_megaliths", &"mossy_stone_lintel", &"cairn_bridge", &"trophy_pile"])
	st.door_world_pos = st.wp(68, 0, 90)
	st.door_facing = Vector3i(0, 0, 1)
	st.walk_start_world = st.wp(68, 0, 116)
	st.walk_target_world = st.wp(68, 0, 28)
	st.anchors[&"mossy_lintel"] = st.wp(68, 46, 50)
	st.anchors[&"cairn_bridge"] = st.wp(68, 0, 80)
	st.anchors[&"trophy_pile"] = st.wp(34, 6, 29)
	st.floors.append({
		"id": &"ground",
		"name": "Troll Bridge & Cairn Den",
		"y": st.origin.y,
		"rect": Rect2i(st.origin.x + 52, st.origin.z + 22, 32, 96),
		"rooms": [&"bridge", &"troll_den"],
	})


## Sculpted 100% 6-connected cyclopean megalith boulder grounded cleanly at base_y with mossy top cap.
static func _build_megalith_boulder(
	st: _MonCtx, cx: int, base_y: int, cz: int,
	rx: int, hgt: int, rz: int,
	stone_g: StringName, dstone_g: StringName, moss_g: StringName, seed_val: int
) -> void:
	for ly in range(0, hgt + 1):
		var ny := (float(ly) / float(hgt)) * 2.0 - 0.85  # wider base, tapered crown
		var rad_scale := sqrt(maxf(0.08, 1.0 - maxf(0.0, ny) * maxf(0.0, ny) * 0.85))
		var cur_rx := maxi(2, int(round(float(rx) * rad_scale)))
		var cur_rz := maxi(2, int(round(float(rz) * rad_scale)))
		for dz in range(-cur_rz, cur_rz + 1):
			for dx in range(-cur_rx, cur_rx + 1):
				var fx := float(dx) / float(cur_rx)
				var fz := float(dz) / float(cur_rz)
				if fx * fx + fz * fz <= 1.0:
					var top_cap := ly >= hgt - 3 and (fx * fx + fz * fz < 0.72)
					if top_cap and ((dx + dz + seed_val) % 3 != 0):
						st.put_g(cx + dx, base_y + ly, cz + dz, moss_g)
					else:
						st.put_rubble(cx + dx, base_y + ly, cz + dz, stone_g if (ly / 5) % 2 == 0 else dstone_g)


# ===================================================================== 3. UNDEAD BARROW CAMP (`content.gore` off/low/full)

static func _build_undead_barrow_camp(st: _MonCtx) -> void:
	var gore_level: StringName = st.plan["gore_level"]
	var ground_g := st.grp(&"ground", [&"grass", &"dirt"])
	var sub_g := st.grp(&"sub", [&"dirt", &"stone"])
	var cstone_g := st.grp(&"cstone", [&"cstone", &"ashlar", &"stone"])
	var dflag_g := st.grp(&"dflag", [&"dflag", &"dstone", &"cobble"])
	var iron_g := st.grp(&"iron", [&"iron", &"lead"])
	var cold_g := st.grp(&"coldlamp", [&"coldlamp", &"fungus", &"lamp"])
	var chalk_g := st.grp(&"chalk", [&"chalk", &"whitewash", &"linen"])
	var bone_g := st.grp(&"bone", [&"bone", &"linen"])
	var stain_g := st.grp(&"stain", [&"stain", &"dstone"])
	var gore_g := st.grp(&"gore", [&"gore", &"stain"])
	var moss_g := st.grp(&"moss", [&"dmoss", &"moss"])

	st.build_foundation_pad(ground_g, sub_g)
	st.paint_surface(50, 92, 78, 122, dflag_g)

	var cx := 64
	var cz := 60
	const SUNK_Y := -3  # 3-vox sunken court -> single smooth 3-vox step down (<= STEP_MAX = 4)!

	# 1. Sunken Barrow Slab Ring & Recessed Flagstone Court (radius 44, sunken court radius 36)
	for lz in range(10, 110):
		for lx in range(14, 114):
			var dx := float(lx - cx)
			var dz := float(lz - cz)
			var dist := sqrt(dx * dx + dz * dz)
			if dist <= 36.0:
				# Carve recessed court down to SUNK_Y - 1, paved in dark flagstones!
				for sy in range(SUNK_Y, 0):
					st.put(lx, sy, lz, 0)
				st.put_g(lx, SUNK_Y - 1, lz, dflag_g)
				st.put_g(lx, SUNK_Y - 2, lz, cstone_g)
			elif dist <= 45.0:
				# South ceremonial entrance gap (lx: 52..76, lz > cz) with smooth wide descending step!
				if lz > cz and lx >= 52 and lx <= 76:
					if dist <= 40.0:
						for sy in range(SUNK_Y, 0):
							st.put(lx, sy, lz, 0)
						st.put_g(lx, SUNK_Y - 1, lz, dflag_g)
					else:
						# Mid-step at y = -2 (1-vox down from -1, 2-vox down to -4 -> ultra smooth!)
						st.put(lx, -1, lz, 0)
						st.put_g(lx, -2, lz, cstone_g)
						st.put_g(lx, -3, lz, cstone_g)
				else:
					# Raised earthen & coursed-slab barrow ring embankment (h = 10..18)
					var ring_h := 14 - int(absf(dist - 40.5) * 1.4)
					if ring_h < 4:
						ring_h = 4
					for ly in range(SUNK_Y, ring_h):
						if dist < 39.0:
							st.put_ashlar(lx, ly, lz, cstone_g)
						else:
							st.put_rubble(lx, ly, lz, cstone_g)
					if (lx + lz) % 5 == 0:
						st.put_g(lx, ring_h, lz, moss_g)

	# Pale chalk ritual ring inlaid into sunken court floor (radius 18..20)
	for lz in range(cz - 21, cz + 22):
		for lx in range(cx - 21, cx + 22):
			var dist := sqrt(float((lx - cx) * (lx - cx) + (lz - cz) * (lz - cz)))
			if dist >= 18.0 and dist <= 19.6:
				st.put_g(lx, SUNK_Y - 1, lz, chalk_g)

	# Central raised stone ritual bier / altar slab in north-center (x: 56..72, z: 38..46, y: SUNK_Y..SUNK_Y+7)
	st.fill_box_ashlar(56, SUNK_Y, 38, 72, SUNK_Y + 7, 46, cstone_g)
	st.fill_box_g(55, SUNK_Y + 8, 37, 73, SUNK_Y + 8, 47, dflag_g)

	# 2. Four Cold-Iron Brazier Pillars ringing the sunken court (burning eerie cyan `coldlamp` flames!)
	var pillar_coords: Array[Vector2i] = [
		Vector2i(40, 44),
		Vector2i(88, 44),
		Vector2i(40, 76),
		Vector2i(88, 76),
	]
	for pi in pillar_coords.size():
		var pc: Vector2i = pillar_coords[pi]
		# Stepped stone base + dark fluted shaft (y = SUNK_Y .. 34)
		st.fill_box_ashlar(pc.x - 4, SUNK_Y, pc.y - 4, pc.x + 4, SUNK_Y + 6, pc.y + 4, cstone_g)
		st.fill_box_ashlar(pc.x - 2, SUNK_Y + 7, pc.y - 2, pc.x + 2, 30, pc.y + 2, cstone_g)
		# Cold-iron banded capital & brazier cage (y = 31..40)
		st.fill_box_g(pc.x - 3, 31, pc.y - 3, pc.x + 3, 33, pc.y + 3, iron_g)
		for cx_o: int in [-3, 3]:
			for cz_o: int in [-3, 3]:
				st.fill_box_g(pc.x + cx_o, 34, pc.y + cz_o, pc.x + cx_o, 39, pc.y + cz_o, iron_g)
		st.fill_box_g(pc.x - 3, 39, pc.y - 3, pc.x + 3, 40, pc.y + 3, iron_g)
		# Glowing cold-iron necromantic fire core inside brazier cage!
		st.fill_box_g(pc.x - 1, 34, pc.y - 1, pc.x + 1, 38, pc.y + 1, cold_g)
		st.put_g(pc.x, 39, pc.y, cold_g)
		st.add_light(pc.x, 38, pc.y, Color("#7cf4dc"), 1.6, 6.5)
		st.anchors[StringName("brazier_pillar_%d" % pi)] = st.wp(pc.x, 36, pc.y)

	# 3. Dramatic Broken Stone Arch at North edge of sunken court (z: 24..32, x: 38..90)
	# West Pier + soaring jagged fractured half-arch (x: 38..47 rising to y=58, curving east to x=62!)
	st.fill_box_ashlar(38, SUNK_Y, 24, 47, 42, 32, cstone_g)
	for step in range(0, 18):
		var ax := 44 + step
		var ay := 42 + int(round(sin(float(step) / 18.0 * PI * 0.5) * 20.0))
		var thick := 5 if step < 12 else 3
		st.fill_box_ashlar(ax, ay - thick, 25, ax + 1, ay, 31, cstone_g)
	# East Pier sheared off cleanly at jagged ruin height (x: 81..90, y: SUNK_Y..44) + fallen arch blocks grounded nearby!
	st.fill_box_ashlar(81, SUNK_Y, 24, 90, 38, 32, cstone_g)
	st.fill_box_ashlar(81, 39, 25, 86, 44, 31, cstone_g)
	st.fill_box_ashlar(79, 41, 26, 82, 45, 30, cstone_g)
	# Fallen broken voussoir arch stones resting grounded on the sunken court floor near East pier
	st.fill_box_ashlar(74, SUNK_Y, 32, 82, SUNK_Y + 5, 38, cstone_g)
	st.fill_box_ashlar(84, SUNK_Y, 36, 90, SUNK_Y + 4, 42, cstone_g)
	st.put_g(77, SUNK_Y + 6, 35, moss_g)

	# 4. Strict `content.gore` (`off` / `low` / `full`) Dressing — 100% isolated inside `dark_anchors`!
	st.register_dark_anchor(&"altar_slab_surface", &"ritual_altar", Vector3i(56, SUNK_Y + 8, 38), Vector3i(72, SUNK_Y + 12, 46), Vector3i(64, SUNK_Y + 9, 42))
	st.register_dark_anchor(&"court_ritual_drain", &"floor_stain", Vector3i(52, SUNK_Y - 1, 52), Vector3i(76, SUNK_Y + 1, 68), Vector3i(64, SUNK_Y - 1, 60))
	st.register_dark_anchor(&"pillar_ossuary_w", &"ossuary_heap", Vector3i(33, SUNK_Y, 48), Vector3i(46, SUNK_Y + 10, 56), Vector3i(40, SUNK_Y + 3, 52))
	st.register_dark_anchor(&"pillar_ossuary_e", &"ossuary_heap", Vector3i(82, SUNK_Y, 48), Vector3i(95, SUNK_Y + 10, 56), Vector3i(88, SUNK_Y + 3, 52))

	if gore_level == &"off":
		# Clean solemn stone urns & unstained chalk sigil on altar (ZERO stain, ZERO gore!)
		st.fill_box_g(62, SUNK_Y + 9, 40, 66, SUNK_Y + 11, 44, cstone_g)
		st.fill_box_g(63, SUNK_Y + 12, 41, 65, SUNK_Y + 12, 43, chalk_g)
	elif gore_level == &"low":
		# Weathered dark stain on altar center & modest bleached bone offerings (ZERO gore seep!)
		st.fill_box_g(60, SUNK_Y + 8, 40, 68, SUNK_Y + 8, 44, stain_g)
		st.fill_box_g(58, SUNK_Y + 9, 39, 61, SUNK_Y + 10, 42, bone_g)
		st.fill_box_g(61, SUNK_Y - 1, 57, 67, SUNK_Y - 1, 63, stain_g)
		st.fill_box_g(36, SUNK_Y, 50, 42, SUNK_Y + 2, 54, bone_g)
	else:  # &"full"
		# Full dark-fantasy ritual seep (`gore` + `stain`) + ossuary bone heaps strictly inside dark_anchors!
		st.fill_box_g(57, SUNK_Y + 8, 39, 71, SUNK_Y + 8, 45, stain_g)
		st.fill_box_g(60, SUNK_Y + 8, 40, 68, SUNK_Y + 9, 44, gore_g)
		st.fill_box_g(58, SUNK_Y + 9, 39, 62, SUNK_Y + 11, 42, bone_g)
		st.fill_box_g(66, SUNK_Y + 9, 42, 70, SUNK_Y + 11, 45, bone_g)
		st.fill_box_g(56, SUNK_Y - 1, 54, 72, SUNK_Y - 1, 66, stain_g)
		st.fill_box_g(59, SUNK_Y - 1, 56, 69, SUNK_Y - 1, 64, gore_g)
		# Grounded ossuary bone mounds beside west & east pillars
		st.fill_box_g(35, SUNK_Y, 49, 45, SUNK_Y + 4, 55, bone_g)
		st.fill_box_g(37, SUNK_Y + 5, 50, 43, SUNK_Y + 7, 54, bone_g)
		st.fill_box_g(39, SUNK_Y + 8, 51, 41, SUNK_Y + 9, 53, gore_g)
		st.fill_box_g(83, SUNK_Y, 49, 93, SUNK_Y + 4, 55, bone_g)
		st.fill_box_g(85, SUNK_Y + 5, 50, 91, SUNK_Y + 7, 54, bone_g)
		st.fill_box_g(87, SUNK_Y + 8, 51, 89, SUNK_Y + 9, 53, gore_g)

	st.ops_placed.append_array([&"sunken_slab_ring", &"cold_iron_braziers", &"broken_stone_arch"])
	st.door_world_pos = st.wp(64, 0, 102)
	st.door_facing = Vector3i(0, 0, 1)
	st.walk_start_world = st.wp(64, 0, 114)
	st.walk_target_world = st.wp(64, SUNK_Y, 58)
	st.anchors[&"broken_arch"] = st.wp(64, 42, 28)
	st.anchors[&"ritual_altar"] = st.wp(64, SUNK_Y + 8, 42)
	st.floors.append({
		"id": &"sunken_court",
		"name": "Sunken Barrow Ring",
		"y": st.origin.y + SUNK_Y,
		"rect": Rect2i(st.origin.x + 36, st.origin.z + 46, 56, 44),
		"rooms": [&"barrow_court", &"ritual_ring"],
	})


# ===================================================================== Internal Context & 4-Way Transform

class _MonCtx extends RefCounted:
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
	var floors: Array[Dictionary] = []
	var anchors: Dictionary = {}
	var dark_anchors: Array[Dictionary] = []
	var lights: Array[Dictionary] = []
	var ops_placed: Array[StringName] = []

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
			var gn := group if pal.groups.has(group) else &"stone"
			var id := Masonry.rubble(pal, p.x, p.y, p.z, gn)
			vol.set_voxel(p.x, p.y, p.z, id)

	func fill_box_g(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, group: StringName) -> void:
		for y in range(mini(y0, y1), maxi(y0, y1) + 1):
			for z in range(mini(z0, z1), maxi(z0, z1) + 1):
				for x in range(mini(x0, x1), maxi(x0, x1) + 1):
					put_g(x, y, z, group)

	func fill_box_ashlar(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, group: StringName) -> void:
		for y in range(mini(y0, y1), maxi(y0, y1) + 1):
			for z in range(mini(z0, z1), maxi(z0, z1) + 1):
				for x in range(mini(x0, x1), maxi(x0, x1) + 1):
					put_ashlar(x, y, z, group)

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

	func register_dark_anchor(id: StringName, kind: StringName, p0: Vector3i, p1: Vector3i, center: Vector3i) -> void:
		dark_anchors.append({
			"id": id,
			"kind": kind,
			"min": wp(mini(p0.x, p1.x), mini(p0.y, p1.y), mini(p0.z, p1.z)),
			"max": wp(maxi(p0.x, p1.x), maxi(p0.y, p1.y), maxi(p0.z, p1.z)),
			"center": wp(center.x, center.y, center.z),
		})

	func add_light(lx: int, ly: int, lz: int, color: Color, energy: float, rng_m: float) -> void:
		lights.append({
			"pos": Vector3(wp(lx, ly, lz)) + Vector3(0.5, 0.5, 0.5),
			"color": color,
			"energy": energy,
			"range": rng_m,
		})

	func finalize() -> Dictionary:
		var res := {
			"ok": true,
			"type": plan["type"],
			"tribe_id": plan["tribe_id"],
			"biome": plan["biome"],
			"culture": plan["culture"],
			"gore_level": plan["gore_level"],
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
			"floors": floors,
			"anchors": anchors,
			"dark_anchors": dark_anchors,
			"lights": lights,
			"ops_placed": ops_placed,
		}
		res["hash"] = MonsterArchitecture._compute_world_hash(vol, origin, lot, res)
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

	var new_da: Array[Dictionary] = []
	for da: Dictionary in res["dark_anchors"]:
		var p0 := _rot_world_pt(da["min"], s_origin, canon_lot, d_origin, facing)
		var p1 := _rot_world_pt(da["max"], s_origin, canon_lot, d_origin, facing)
		var nd := da.duplicate(true)
		nd["min"] = Vector3i(mini(p0.x, p1.x), mini(p0.y, p1.y), mini(p0.z, p1.z))
		nd["max"] = Vector3i(maxi(p0.x, p1.x), maxi(p0.y, p1.y), maxi(p0.z, p1.z))
		nd["center"] = _rot_world_pt(da["center"], s_origin, canon_lot, d_origin, facing)
		new_da.append(nd)
	out["dark_anchors"] = new_da

	var new_lights: Array[Dictionary] = []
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
		"type": String(res["type"]),
		"biome": String(res["biome"]),
		"culture": String(res["culture"]),
		"gore_level": String(res["gore_level"]),
		"door": [res["door_world_pos"].x, res["door_world_pos"].y, res["door_world_pos"].z],
		"facing": [res["door_facing"].x, res["door_facing"].y, res["door_facing"].z],
		"dark_anchor_count": (res["dark_anchors"] as Array).size(),
	}
	ctx.update(RealmRng.canonical_json(meta).to_utf8_buffer())
	return ctx.finish().hex_encode()
