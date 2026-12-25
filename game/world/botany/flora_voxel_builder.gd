class_name FloraVoxelBuilder
extends RefCounted
## Deterministic 3D voxel builder for REALM: Living World 37-Biome Botanical Flora (`game/world/botany/`).
##
## Builds 6 exquisite, sculpted, 6-connected voxel botanical specimen clusters & biome plinths
## (1/16 m voxel scale, 4-way cardinal facing):
##   1. `sunbloom_meadow_patch`      — Golden-petaled healing wildflowers with green fern stems &
##                                     perched nectar-sipping honeybees on sunlit meadow turf.
##   2. `crimson_bloodcap_ring`      — Fairy-ring scarlet-and-cream spotted medicinal/toxic mushrooms
##                                     circling a gnarled, mossy forest oak stump.
##   3. `frostleaf_alpine_rosette`   — Crystalline silver-blue mountain herb rosette blooming beside
##                                     snow-dusted alpine slate scree & rime crags.
##   4. `marsh_reed_nightshade`      — Deep purple bell-blossom bog herb with golden stamens & berries
##                                     rising from cattails & dark wetland peat hummock.
##   5. `desert_amber_aloe`          — Fleshy jade desert succulent with glowing amber sap spines &
##                                     blossom spire on wind-rippled golden dune sand.
##   6. `underdeep_luminous_mycelia` — Bioluminescent cyan-and-violet cave fungal cluster glowing cleanly
##                                     from mycelial webbing on fractured basalt cavern floor.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with 4/4 distinct hashes & identical counts
##   - Compact 8-bit `VoxelPalette` strictly < 255 entries (<= 180)
##   - 100% deterministic via `VoxelVolume.hash3` & `RealmRng` (ZERO raw RNG, ZERO player singletons)

const ALL_SPECIMENS: Array[StringName] = [
	&"sunbloom_meadow_patch",
	&"crimson_bloodcap_ring",
	&"frostleaf_alpine_rosette",
	&"marsh_reed_nightshade",
	&"desert_amber_aloe",
	&"underdeep_luminous_mycelia",
]

const LOT_SIZES := {
	&"sunbloom_meadow_patch":      Vector3i(76, 56, 76),
	&"crimson_bloodcap_ring":      Vector3i(76, 56, 76),
	&"frostleaf_alpine_rosette":   Vector3i(76, 56, 76),
	&"marsh_reed_nightshade":      Vector3i(76, 56, 76),
	&"desert_amber_aloe":          Vector3i(76, 56, 76),
	&"underdeep_luminous_mycelia": Vector3i(76, 56, 76),
}

const DEFAULT_BIOME := {
	&"sunbloom_meadow_patch":      &"temperate_meadow",
	&"crimson_bloodcap_ring":      &"mixed_forest",
	&"frostleaf_alpine_rosette":   &"pine_upland",
	&"marsh_reed_nightshade":      &"lakeland",
	&"desert_amber_aloe":          &"temperate_meadow",
	&"underdeep_luminous_mycelia": &"underdeep",
}

const GROUND_PAD_DEPTH := 8

## Lean biome base shade caps keeping total botany palette strictly <= 180 / 255 entries.
const _BASE_SHADE_CAPS := {
	&"grass": 3, &"dirt": 2, &"soil": 2, &"mud": 2, &"sand": 2, &"litter": 2, &"path": 2,
	&"stone": 3, &"dstone": 2, &"pebble": 2, &"granite": 2, &"moss": 3, &"fern": 3,
	&"leaf": 2, &"oakleaf": 2, &"bush": 2, &"tuft": 2, &"reed": 2, &"bark": 3,
	&"plank": 2, &"dark": 1,
}

## Rich botanical petal, fungal, crystalline, succulent, peat, sand & bioluminescent palette groups.
const _BOTANY_EXTRA_GROUPS := [
	# 1. Sunbloom Meadow Patch: warm golden petals, sunlit tips, amber pollen core, lush stems, honeybees
	[&"sun_petal",      ["#f5c428", "#ffdc52", "#e0a218", "#fff08c"], 0.0, false, VoxelPalette.Surface.LEAF],
	[&"sun_core",       ["#a64812", "#c86218", "#7e320c"],            0.0, false, VoxelPalette.Surface.SOIL],
	[&"sun_pollen",     ["#ffbe2e", "#ffe66e"],                       0.0, true,  VoxelPalette.Surface.MATTE],
	[&"bot_stem",       ["#327228", "#448c34", "#25581e", "#5aa642"], 0.0, false, VoxelPalette.Surface.LEAF],
	[&"bee_gold",       ["#f8c624", "#ffd94a"],                       0.0, false, VoxelPalette.Surface.SKIN],
	[&"bee_dark",       ["#1c1814", "#2e2822"],                       0.0, false, VoxelPalette.Surface.SKIN],
	[&"bee_wing",       ["#e8f4fc", "#cce6f8"],                       0.0, false, VoxelPalette.Surface.GLASS],
	[&"clover_bloom",   ["#f4ece2", "#f09cb6", "#e6c462"],            0.0, false, VoxelPalette.Surface.LEAF],
	# 2. Crimson Bloodcap Ring: glossy scarlet cap, deep crimson rim, cream spots, ivory stalk & gills, heartwood
	[&"bloodcap_red",   ["#c41e24", "#de2e30", "#96141a", "#ee4844"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"bloodcap_spot",  ["#f8f2e4", "#e8dec8", "#fffaf0"],            0.0, false, VoxelPalette.Surface.SKIN],
	[&"mush_stalk",     ["#e8dfc8", "#d6cab0", "#f4eedc"],            0.0, false, VoxelPalette.Surface.SKIN],
	[&"mush_gill",      ["#c4b092", "#b0987a"],                       0.0, false, VoxelPalette.Surface.SKIN],
	[&"stump_heart",    ["#9c7448", "#b48a5a", "#7e5a34"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"bracket_fungi",  ["#b88848", "#d4a664", "#8e6430"],            0.0, false, VoxelPalette.Surface.SKIN],
	# 3. Frostleaf Alpine Rosette: rich glacial silver-blue crystalline leaves, deep blue-slate scree & crisp snow
	[&"frost_leaf",     ["#4ca4da", "#6ec2f0", "#307cb4", "#9adcf8"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"frost_deep",     ["#1d527c", "#2a6c9c", "#143c5e"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"frost_crystal",  ["#68d4f8", "#a8ecff", "#dcf8ff"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"alpine_slate",   ["#2a323e", "#36404e", "#1e242e", "#465264"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"alpine_snow",    ["#d2e2f0", "#bfd4e6", "#e4eef8", "#a8c0d8"], 0.0, false, VoxelPalette.Surface.SOIL],
	# 4. Marsh Reed Nightshade: luminous velvet royal-purple bells, glowing gold stamen, glossy berries, dark peat & bog water
	[&"night_bell",     ["#6e2ca0", "#8c42c4", "#501c78", "#ae66e4"], 0.0, false, VoxelPalette.Surface.LEAF],
	[&"night_berry",    ["#2a1040", "#421a66", "#642a94"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"night_stamen",   ["#f0b024", "#ffd858"],                       0.0, true,  VoxelPalette.Surface.MATTE],
	[&"night_vine",     ["#34542c", "#443652", "#284222"],            0.0, false, VoxelPalette.Surface.LEAF],
	[&"bog_peat",       ["#2c241e", "#3a2e24", "#221b16", "#46382c"], 0.0, false, VoxelPalette.Surface.MUD],
	[&"bog_water",      ["#1f4e58", "#2a626c", "#173c44"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"cattail_head",   ["#5e381c", "#4a2a14", "#724624"],            0.0, false, VoxelPalette.Surface.CLOTH],
	# 5. Desert Amber Aloe: deep fleshy jade succulent blades, rich glowing honey-amber sap spines, rippled desert sand & redrock
	[&"aloe_jade",      ["#2a7a4a", "#3b945c", "#1d5d36", "#50ae72"], 0.0, false, VoxelPalette.Surface.LEAF],
	[&"aloe_edge",      ["#68b880", "#80ce96"],                       0.0, false, VoxelPalette.Surface.LEAF],
	[&"amber_sap",      ["#de6c0c", "#f6941c", "#ffc03c"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"dune_sand",      ["#d4ad64", "#e2be76", "#be944c", "#ecd08c"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"redrock",        ["#9e4e30", "#b6603e", "#823c24"],            0.0, false, VoxelPalette.Surface.STONE],
	# 6. Underdeep Luminous Mycelia: dark fractured basalt floor, pale cave stalk, crisp electric cyan & deep violet caps!
	[&"cave_basalt",    ["#20232c", "#2b2f3c", "#171920", "#373c4c"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"mycelia_stalk",  ["#8ea8bc", "#aec6d8", "#6d889e"],            0.0, false, VoxelPalette.Surface.SKIN],
	[&"mycelia_cyan",   ["#0da8be", "#22cde4", "#66ebf8"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"mycelia_violet", ["#6a22cc", "#8e3ef0", "#ba74ff"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"pale_lichen",    ["#4d686e", "#628288", "#3a5056"],            0.0, false, VoxelPalette.Surface.GRASS],
]


static func canonical_specimen_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_SPECIMENS:
		return sn
	return &"sunbloom_meadow_patch"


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
static func botany_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("botany_" + String(valid_b))
	var dst_entries: Array = compact.get("_entries")

	for gname: StringName in _BASE_SHADE_CAPS:
		if not src_pal.groups.has(gname):
			continue
		var ids: Array = src_pal.groups[gname]
		var cap: int = int(_BASE_SHADE_CAPS[gname])
		var take := mini(ids.size(), cap)
		var out_ids: Array[int] = []
		for i in take:
			if dst_entries.size() >= 110:
				break
			var sid := int(ids[i])
			dst_entries.append((src_entries[sid] as Array).duplicate())
			out_ids.append(dst_entries.size() - 1)
		if not out_ids.is_empty():
			compact.groups[gname] = out_ids

	for item: Array in _BOTANY_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	prof.palette = compact
	return prof


## Pure deterministic planner for all 6 voxel botanical specimen clusters.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var sid := canonical_specimen_id(spec.get("specimen_id", spec.get("species_id", spec.get("kind", spec.get("id", &"sunbloom_meadow_patch")))))
	var def_biome: StringName = DEFAULT_BIOME.get(sid, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 801))), 801)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))

	var canon_lot: Vector3i = LOT_SIZES.get(sid, Vector3i(76, 56, 76))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	return {
		"version": 1,
		"specimen_id": sid,
		"biome": biome,
		"seed": p_seed,
		"facing": facing,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"data_dir": str(ctx.get("data_dir", "")),
	}


## Builds the planned botanical specimen diorama into `world` anchored at `origin` (origin.y = ground level).
static func build(plan: Dictionary, world: VoxelVolume, origin: Vector3i) -> Dictionary:
	if world == null:
		return {"ok": false, "error": "null_voxel_volume"}
	var vsz := world.get_size()
	if vsz.x <= 0 or vsz.y <= 0 or vsz.z <= 0:
		return {"ok": false, "error": "empty_voxel_volume"}

	var norm := plan
	if not plan.has("version") or not plan.has("specimen_id") or not plan.has("canon_lot_size"):
		norm = plan_for(plan, {})

	var sid := canonical_specimen_id(norm["specimen_id"])
	var biome: StringName = StringName(norm.get("biome", DEFAULT_BIOME[sid]))
	var prof := botany_profile(biome, &"", str(norm.get("data_dir", "")))
	var bound := M4BiomeData.bind_palette_to_volume(world, prof)
	var pal: VoxelPalette = bound.palette
	prof.palette = pal
	prof.materials = bound.materials

	var facing: Vector3i = _quantize_facing(norm.get("facing", Vector3i(0, 0, 1)))
	var canon_lot: Vector3i = norm.get("canon_lot_size", LOT_SIZES[sid])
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
		var st := _BotanyBuildState.new(world, pal, prof, norm, origin, canon_lot)
		_dispatch_specimen(sid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 8, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _BotanyBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot)
	_dispatch_specimen(sid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_specimen(sid: StringName, st: _BotanyBuildState) -> void:
	match sid:
		&"sunbloom_meadow_patch":
			_build_sunbloom_meadow_patch(st)
		&"crimson_bloodcap_ring":
			_build_crimson_bloodcap_ring(st)
		&"frostleaf_alpine_rosette":
			_build_frostleaf_alpine_rosette(st)
		&"marsh_reed_nightshade":
			_build_marsh_reed_nightshade(st)
		&"desert_amber_aloe":
			_build_desert_amber_aloe(st)
		&"underdeep_luminous_mycelia":
			_build_underdeep_luminous_mycelia(st)


# ===================================================================== 1. sunbloom_meadow_patch

static func _build_sunbloom_meadow_patch(st: _BotanyBuildState) -> void:
	var seed_v: int = int(st.plan["seed"])
	st.fill_ground_pad(&"grass")

	# Sunlit gently mounded meadow turf knoll (asymmetric so 4-way facing hashes are distinct!)
	for lz in range(10, 66):
		for lx in range(10, 66):
			var d := Vector2((float(lx) - 36.0) / 25.0, (float(lz) - 38.0) / 23.0).length()
			if d <= 1.0:
				var h := 3 if d <= 0.48 else (2 if d <= 0.76 else 1)
				for ly in range(0, h):
					st.put_g(lx, ly, lz, &"grass" if ly == h - 1 else &"dirt")

	# Warm mossy limestone garden stones framing the left-rear & right-front meadow knoll
	_build_mossy_rock(st, 18, 0, 22, 6, 4, &"stone", &"moss")
	_build_mossy_rock(st, 57, 0, 50, 5, 3, &"stone", &"moss")

	# Lush arching green meadow fern fronds radiating from the central sunbloom root crown (6-connected!)
	var fern_dirs := [
		Vector2(1.0, 0.25), Vector2(-0.95, 0.35), Vector2(0.25, 1.0), Vector2(-0.30, -0.95),
		Vector2(0.75, -0.68), Vector2(-0.72, -0.70), Vector2(0.70, 0.75), Vector2(-0.78, 0.65),
	]
	for fi in fern_dirs.size():
		var fd: Vector2 = fern_dirs[fi]
		var flen := 13 + posmod(fi * 3, 5)
		_build_botanical_fern_frond(st, Vector3i(36, 3, 38), fd, flen, 7 + posmod(fi, 3))

	# 4 Hero Sculpted Golden Sunbloom Wildflowers (tall central king bloom + 3 companion blooms + 2 young buds!)
	# 1) Central King Sunbloom (tall, proud golden head tilted gently toward viewer +Z/+X, with perched honeybee!)
	_build_sunbloom_flower(st, Vector3i(36, 3, 36), Vector3i(38, 31, 38), 9, true, true)
	# 2) Left-forward bloom (slightly lower, angled toward -X/+Z, with perched honeybee!)
	_build_sunbloom_flower(st, Vector3i(28, 2, 41), Vector3i(22, 22, 45), 7, true, false)
	# 3) Right-forward bloom (bright open face toward +X/+Z)
	_build_sunbloom_flower(st, Vector3i(44, 2, 39), Vector3i(51, 24, 43), 7, false, false)
	# 4) Rear-right bloom framing silhouette
	_build_sunbloom_flower(st, Vector3i(41, 2, 29), Vector3i(46, 26, 24), 6, false, false)
	# 5) Two young golden-tipped closed buds near base
	_build_sunbloom_bud(st, Vector3i(31, 3, 47), Vector3i(29, 13, 51))
	_build_sunbloom_bud(st, Vector3i(48, 2, 33), Vector3i(55, 14, 31))

	# Scattered meadow grass tufts & tiny pink/white clover blossoms around outer meadow ring
	for i in 30:
		var lx := 8 + int(VoxelVolume.hash3(i, seed_v, 11) * 60.0)
		var lz := 8 + int(VoxelVolume.hash3(i, seed_v, 29) * 60.0)
		if Vector2(float(lx - 36), float(lz - 38)).length() < 18.0:
			continue
		var gy := 1 if Vector2((float(lx) - 36.0) / 25.0, (float(lz) - 38.0) / 23.0).length() <= 1.0 else 0
		st.put_g(lx, gy, lz, &"tuft", posmod(i, 2))
		st.put_g(lx, gy + 1, lz, &"bot_stem", posmod(i, 3))
		if i % 3 == 0:
			st.put_g(lx, gy + 2, lz, &"clover_bloom", posmod(i, 3))

	st.anchors[&"specimen_center"] = st.wp(38, 22, 38)
	st.anchors[&"king_bloom"] = st.wp(38, 31, 38)
	st.lights.append({"pos": Vector3(st.wp(38, 32, 38)) + Vector3(0.5, 0.5, 0.5), "color": Color("#ffd868"), "energy": 0.9})


static func _build_sunbloom_flower(st: _BotanyBuildState, base: Vector3i, head: Vector3i, petal_rad: int, with_bee: bool, tall_leaf: bool) -> void:
	# Curved sturdy 2x2 botanical stem (strictly 6-connected via line6_g!)
	var mid := Vector3i((base.x + head.x) / 2 + (1 if head.x >= base.x else -1), (base.y + head.y) / 2, (base.z + head.z) / 2)
	st.line6_thick_g(base, mid, 1, &"bot_stem", 0)
	st.line6_thick_g(mid, head, 1, &"bot_stem", 1)
	# Stem paired serrated side leaves
	var leaf_anchor := Vector3i(mid.x, mid.y - 2, mid.z)
	st.line6_g(leaf_anchor, leaf_anchor + Vector3i(5, 2, 2), &"bot_stem", 3)
	st.line6_g(leaf_anchor + Vector3i(0, 1, 0), leaf_anchor + Vector3i(4, 3, 2), &"bot_stem", 1)
	st.line6_g(leaf_anchor, leaf_anchor + Vector3i(-5, 3, -1), &"bot_stem", 3)
	st.line6_g(leaf_anchor + Vector3i(0, 1, 0), leaf_anchor + Vector3i(-4, 4, -1), &"bot_stem", 1)
	if tall_leaf:
		var hi_anchor := Vector3i((mid.x + head.x) / 2, (mid.y + head.y) / 2 - 1, (mid.z + head.z) / 2)
		st.line6_g(hi_anchor, hi_anchor + Vector3i(-4, 2, 4), &"bot_stem", 3)
		st.line6_g(hi_anchor, hi_anchor + Vector3i(4, 2, -3), &"bot_stem", 1)

	# Green calyx cup cradling the blossom head
	st.fill_ellipsoid_g(Vector3(float(head.x), float(head.y - 1), float(head.z)), Vector3(float(petal_rad) * 0.48, 2.2, float(petal_rad) * 0.48), &"bot_stem", 2)

	# 10 Sculpted Radiating Golden-Yellow Petals (slightly cupped upward, overlapping outer & inner whorl!)
	var petal_count := 10 if petal_rad >= 8 else 8
	for pi in petal_count:
		var ang := float(pi) * TAU / float(petal_count) + 0.18
		var dx_f := cos(ang)
		var dz_f := sin(ang)
		var prev_p := head
		for step in range(2, petal_rad + 1):
			var frac := float(step) / float(petal_rad)
			var px := head.x + roundi(dx_f * float(step))
			var pz := head.z + roundi(dz_f * float(step))
			# Gentle upward bowl curve with delicate downturned tip
			var py := head.y + (1 if (frac >= 0.35 and frac <= 0.85) else (0 if frac < 0.35 else 1))
			var shade := 3 if frac > 0.78 else (1 if frac > 0.45 else (0 if pi % 2 == 0 else 2))
			var cur_p := Vector3i(px, py, pz)
			st.line6_g(prev_p, cur_p, &"sun_petal", shade)
			st.put_g(px, py - 1, pz, &"sun_petal", 2 if frac < 0.5 else 0)
			if step >= 3 and step <= petal_rad - 1:
				var sx := roundi(-dz_f)
				var sz := roundi(dx_f)
				st.line6_g(cur_p, Vector3i(px + sx, py, pz + sz), &"sun_petal", 1 if frac > 0.6 else 0)
				st.line6_g(cur_p, Vector3i(px - sx, py, pz - sz), &"sun_petal", 0)
			prev_p = cur_p

	# Domed Rich Amber-Brown Center Disc crowned with Glowing Golden Pollen Grains!
	var core_r := maxi(2, petal_rad / 3)
	for dy in range(0, 3):
		var cr := float(core_r) - float(dy) * 0.65
		for dz in range(-core_r, core_r + 1):
			for dx in range(-core_r, core_r + 1):
				if Vector2(dx, dz).length() <= cr + 0.2:
					var is_pollen := dy == 2 or (dy == 1 and posmod(dx + dz, 2) == 0)
					st.put_g(head.x + dx, head.y + 1 + dy, head.z + dz, &"sun_pollen" if is_pollen else &"sun_core", posmod(dx + dz, 2))

	# Perched Honeybee sipping nectar directly on the petal rim (100% 6-connected to flower!)
	if with_bee:
		var bx := head.x + 2
		var by := head.y + 3
		var bz := head.z + 2
		# Connect tiny legs straight down onto golden petal/disc
		st.line6_g(Vector3i(bx, head.y + 1, bz), Vector3i(bx, by, bz), &"bee_dark", 0)
		# Striped plump honeybee body (4 voxels long along +X)
		st.put_g(bx - 2, by + 1, bz, &"bee_dark", 0)
		st.put_g(bx - 1, by + 1, bz, &"bee_gold", 0)
		st.put_g(bx,     by + 1, bz, &"bee_dark", 0)
		st.put_g(bx + 1, by + 1, bz, &"bee_gold", 1)
		st.put_g(bx + 2, by + 1, bz, &"bee_dark", 1)
		# Plump girth
		st.put_g(bx - 1, by + 2, bz, &"bee_gold", 1)
		st.put_g(bx,     by + 2, bz, &"bee_dark", 0)
		st.put_g(bx + 1, by + 2, bz, &"bee_gold", 0)
		# Crisp pale-blue translucent wings arched gently out (6-connected to thorax!)
		st.line6_g(Vector3i(bx, by + 2, bz), Vector3i(bx - 1, by + 4, bz - 2), &"bee_wing", 0)
		st.line6_g(Vector3i(bx, by + 2, bz), Vector3i(bx - 1, by + 4, bz + 2), &"bee_wing", 0)
		st.put_g(bx, by + 3, bz - 1, &"bee_wing", 1)
		st.put_g(bx, by + 3, bz + 1, &"bee_wing", 1)


static func _build_sunbloom_bud(st: _BotanyBuildState, base: Vector3i, tip: Vector3i) -> void:
	st.line6_g(base, tip, &"bot_stem", 0)
	st.fill_box_g(tip + Vector3i(-1, 0, -1), tip + Vector3i(1, 2, 1), &"bot_stem", 2)
	st.fill_box_g(tip + Vector3i(-1, 2, -1), tip + Vector3i(1, 3, 1), &"sun_petal", 0)
	st.put_g(tip.x, tip.y + 4, tip.z, &"sun_petal", 3)


static func _build_botanical_fern_frond(st: _BotanyBuildState, root: Vector3i, dir: Vector2, length: int, peak_h: int) -> void:
	var nd := dir.normalized()
	var perp := Vector2(-nd.y, nd.x)
	var prev := root
	for k in range(1, length + 1):
		var t := float(k) / float(length)
		var y_off := roundi(sin(t * PI) * float(peak_h) + (1.0 - t) * 1.5)
		var pt := Vector3i(root.x + roundi(nd.x * float(k)), maxi(0, root.y + y_off), root.z + roundi(nd.y * float(k)))
		st.line6_g(prev, pt, &"fern", 1 if t > 0.5 else 0)
		# Pinnae leaflets fanning left & right along mid-frond
		if k >= 3 and k <= length - 2 and k % 2 == 1:
			var span := 3 if (t > 0.25 and t < 0.72) else 2
			for sgn: int in [-1, 1]:
				var tip := Vector3i(pt.x + roundi(perp.x * float(span * sgn)), pt.y, pt.z + roundi(perp.y * float(span * sgn)))
				st.line6_g(pt, tip, &"fern", 2 if t > 0.55 else 1)
		prev = pt


# ===================================================================== 2. crimson_bloodcap_ring

static func _build_crimson_bloodcap_ring(st: _BotanyBuildState) -> void:
	var seed_v: int = int(st.plan["seed"])
	st.fill_ground_pad(&"grass")

	# Rich damp woodland loam, russet leaf litter & emerald moss fairy-ring floor!
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			var dist := Vector2(float(lx - 38), float(lz - 38)).length()
			var h := VoxelVolume.hash3(lx + seed_v, 7, lz)
			if dist >= 14.0 and dist <= 26.0:
				# Lush darkened emerald-moss fairy-ring circle!
				st.put_g(lx, -1, lz, &"moss" if h > 0.22 else &"soil")
			elif dist < 14.0:
				st.put_g(lx, -1, lz, &"soil" if h > 0.45 else &"moss")
			elif h > 0.50:
				st.put_g(lx, -1, lz, &"litter" if h > 0.70 else &"moss")

	# Central Gnarled Mossy Forest Oak Stump (asymmetric cut & sweeping roots!)
	var sx := 38
	var sz := 37
	# Flaring tree roots gripping the mossy floor (6-connected!)
	var root_angs := [0.2, 1.35, 2.55, 3.85, 5.15]
	for ri in root_angs.size():
		var ang := float(root_angs[ri])
		var r_end := Vector3i(sx + roundi(cos(ang) * 14.0), 0, sz + roundi(sin(ang) * 14.0))
		var r_mid := Vector3i(sx + roundi(cos(ang) * 8.5), 3, sz + roundi(sin(ang) * 8.5))
		var r_top := Vector3i(sx + roundi(cos(ang) * 5.0), 7, sz + roundi(sin(ang) * 5.0))
		st.line6_thick_g(r_top, r_mid, 2, &"bark", 0)
		st.line6_thick_g(r_mid, r_end, 1, &"bark", 1)
		st.put_g(r_mid.x, r_mid.y + 2, r_mid.z, &"moss", 1)

	# Sculpted hollow-grooved stump trunk (slanting cut top revealing warm heartwood growth rings!)
	for ly in range(0, 19):
		for dz in range(-9, 10):
			for dx in range(-9, 10):
				var ang := atan2(float(dz), float(dx))
				var fluted_r := 7.6 + (1.0 - float(ly) / 18.0) * 2.2 + sin(ang * 5.0) * 0.9
				var d := Vector2(dx, dz).length()
				if d > fluted_r:
					continue
				# Slanted weathered cut height (higher at -X/-Z, lower at +X/+Z)
				var top_y := 16 + roundi(float(-dx - dz) * 0.14)
				if ly > top_y:
					continue
				if ly == top_y:
					# Concentric heartwood growth rings on top + lush moss blanket on north/west rim!
					if dx < -2 and dz < 2 and d > 2.5:
						st.put_g(sx + dx, ly, sz + dz, &"moss", posmod(dx + dz, 3))
						if d > 4.0 and VoxelVolume.hash3(dx + 19, ly, dz) > 0.45:
							st.put_g(sx + dx, ly + 1, sz + dz, &"moss", 2)
					elif d <= fluted_r - 1.4:
						var ring_idx := 1 if (int(round(d)) % 2 == 0) else 0
						st.put_g(sx + dx, ly, sz + dz, &"stump_heart", ring_idx)
					else:
						st.put_g(sx + dx, ly, sz + dz, &"bark", 1)
				else:
					var is_moss := (dx < -3 and ly >= 5 and VoxelVolume.hash3(sx + dx, ly, sz + dz) > 0.55)
					st.put_g(sx + dx, ly, sz + dz, &"moss" if is_moss else &"bark", posmod(dx + ly + dz, 3))

	# Golden shelf bracket fungi clinging to the mossy stump side (x+7, y=8..10)
	for dy in range(0, 2):
		for dz in range(-3, 4):
			for dx in range(6, 12):
				if Vector2(float(dx - 6) * 0.85, float(dz)).length() <= 3.6 - float(dy) * 0.5:
					st.put_g(sx + dx, 8 + dy, sz + dz, &"bracket_fungi", 1 if dy == 1 else 0)

	# HERO FAIRY RING: 8 Sculpted Crimson-and-Cream Spotted Bloodcap Mushrooms encircling the stump!
	# Format: [cx, cz, stem_h, cap_rad, cap_h, stem_r]
	var ring_mushrooms := [
		[20, 46, 15, 8, 6, 2],  # Hero large front-left bloodcap!
		[56, 44, 14, 8, 6, 2],  # Hero large front-right bloodcap!
		[37, 58, 12, 7, 5, 2],  # Prominent front-center bloodcap!
		[17, 29, 11, 6, 5, 1],  # Mid-left bloodcap
		[57, 26, 13, 7, 5, 2],  # Mid-right bloodcap
		[28, 16, 10, 6, 4, 1],  # Rear-left bloodcap
		[46, 15, 12, 6, 5, 1],  # Rear-right bloodcap
		[46, 53, 7,  4, 3, 1],  # Cute young companion button cap!
		[27, 53, 6,  3, 3, 1],  # Tiny button sprout!
	]
	for mi in ring_mushrooms.size():
		var m: Array = ring_mushrooms[mi]
		_build_crimson_bloodcap(st, int(m[0]), 0, int(m[1]), int(m[2]), int(m[3]), int(m[4]), int(m[5]), seed_v + mi * 17)

	# Small mossy companion toadstool perched right atop the stump edge!
	_build_crimson_bloodcap(st, sx - 2, 16, sz - 2, 6, 4, 3, 1, seed_v + 99)

	# Arching woodland ferns tucked behind the fairy ring
	_build_botanical_fern_frond(st, Vector3i(14, 0, 18), Vector2(0.8, 0.4), 10, 6)
	_build_botanical_fern_frond(st, Vector3i(62, 0, 16), Vector2(-0.7, 0.5), 11, 6)
	_build_botanical_fern_frond(st, Vector3i(12, 0, 58), Vector2(0.6, -0.5), 9, 5)

	st.anchors[&"specimen_center"] = st.wp(38, 14, 38)
	st.anchors[&"stump_top"] = st.wp(sx, 16, sz)


static func _build_crimson_bloodcap(st: _BotanyBuildState, cx: int, fy: int, cz: int, stem_h: int, cap_r: int, cap_h: int, stem_r: int, seed_v: int) -> void:
	# Slightly bulbous ivory base + graceful gently curving stalk + delicate skirt annulus ring
	var lean_x := 1 if posmod(seed_v, 3) == 0 else (-1 if posmod(seed_v, 3) == 1 else 0)
	for ly in range(0, stem_h + 1):
		var t := float(ly) / float(maxi(1, stem_h))
		var ox := roundi(t * float(lean_x))
		var sr := float(stem_r) + (0.85 if ly <= 2 else (0.55 if ly == stem_h - 3 and stem_h >= 10 else 0.0))
		for dz in range(-3, 4):
			for dx in range(-3, 4):
				if Vector2(dx, dz).length() <= sr + 0.15:
					var sh := 2 if ly == stem_h - 3 else (1 if ly <= 2 else 0)
					st.put_g(cx + ox + dx, fy + ly, cz + dz, &"mush_stalk", sh)

	var cap_cx := cx + lean_x
	var cap_y0 := fy + stem_h - 1

	# Ribbed cream-tan underside gills
	for dz in range(-cap_r + 1, cap_r):
		for dx in range(-cap_r + 1, cap_r):
			if Vector2(dx, dz).length() <= float(cap_r) - 0.7:
				var g_idx := 0 if posmod(dx + dz, 2) == 0 else 1
				st.put_g(cap_cx + dx, cap_y0, cz + dz, &"mush_gill", g_idx)

	# Domed Glossy Scarlet-Crimson Cap with crisp cream-white raised fairy spots!
	for dy in range(0, cap_h + 1):
		var frac := float(dy) / float(maxi(1, cap_h))
		var r_layer := float(cap_r) * sqrt(maxf(0.0, 1.0 - frac * frac * 0.92))
		for dz in range(-cap_r, cap_r + 1):
			for dx in range(-cap_r, cap_r + 1):
				var d := Vector2(dx, dz).length()
				if d > r_layer + 0.22:
					continue
				# Hollow skirt underneath rim only while staying strictly 6-connected to top dome!
				if dy == 0 and d < float(cap_r) - 1.6:
					continue
				var shade := 3 if (dy >= cap_h - 1) else (1 if dy >= cap_h / 2 else (2 if dy == 0 else 0))
				st.put_g(cap_cx + dx, cap_y0 + dy, cz + dz, &"bloodcap_red", shade)

	# Distinct cream-white spots seated directly on the outer scarlet dome (guaranteed 6-connected!)
	var spot_dirs := [
		Vector2(0.0, 0.0), Vector2(0.68, 0.0), Vector2(-0.68, 0.0),
		Vector2(0.0, 0.68), Vector2(0.0, -0.68),
		Vector2(0.52, 0.52), Vector2(-0.52, 0.52), Vector2(0.52, -0.52), Vector2(-0.52, -0.52),
	]
	var n_spots := spot_dirs.size() if cap_r >= 6 else 5
	for si in n_spots:
		var sd: Vector2 = spot_dirs[si]
		var sx := cap_cx + roundi(sd.x * float(cap_r))
		var sz := cz + roundi(sd.y * float(cap_r))
		var d_norm := clampf(Vector2(sx - cap_cx, sz - cz).length() / maxf(1.0, float(cap_r)), 0.0, 0.92)
		var dome_dy := roundi(float(cap_h) * sqrt(maxf(0.0, 1.0 - d_norm * d_norm * 0.92)))
		st.put_g(sx, cap_y0 + dome_dy, sz, &"bloodcap_spot", 2 if si == 0 else 0)
		if cap_r >= 7 and si > 0 and si <= 4:
			st.put_g(sx, cap_y0 + maxi(1, dome_dy - 1), sz, &"bloodcap_spot", 1)


# ===================================================================== 3. frostleaf_alpine_rosette

static func _build_frostleaf_alpine_rosette(st: _BotanyBuildState) -> void:
	var seed_v: int = int(st.plan["seed"])
	st.fill_ground_pad(&"alpine_slate")

	# Rugged dark-blue alpine slate scree field with crisp snow-dusted pockets (high contrast for silver-blue rosette!)
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			var h := VoxelVolume.hash3(lx + seed_v, 11, lz)
			var n := VoxelVolume.value_noise(float(lx) * 0.14, float(lz) * 0.14, 71)
			var d_ctr := Vector2(float(lx - 39), float(lz - 42)).length()
			if d_ctr > 18.0 and (n > 0.66 or (lz < 22 and h > 0.60)):
				st.put_g(lx, -1, lz, &"alpine_snow", posmod(lx + lz, 3))
			else:
				st.put_g(lx, -1, lz, &"alpine_slate", posmod(lx + lz, 4))

	# Dramatic Angular Snow-Capped Alpine Slate Crag Outcrops framing rear-left & rear-right!
	_build_alpine_crag(st, 20, 0, 21, 13, 21, seed_v + 3)
	_build_alpine_crag(st, 56, 0, 23, 10, 15, seed_v + 19)
	_build_alpine_crag(st, 16, 0, 52, 6,  7,  seed_v + 37)
	# Scattered angular scree slabs & crisp snow drifts around the central basin
	for i in 18:
		var rx := 10 + int(VoxelVolume.hash3(i, seed_v, 5) * 56.0)
		var rz := 12 + int(VoxelVolume.hash3(i, seed_v, 17) * 54.0)
		if Vector2(float(rx - 39), float(rz - 42)).length() < 16.0:
			continue
		var rh := 1 + posmod(i, 3)
		st.fill_box_g(Vector3i(rx - 1, 0, rz - 1), Vector3i(rx + 1, rh - 1, rz + 1), &"alpine_slate", posmod(i, 4))
		if i % 2 == 0:
			st.put_g(rx, rh, rz, &"alpine_snow", 0)

	# Soft snow-fringed slate pedestal cradling the hero alpine rosettes
	for lz in range(28, 56):
		for lx in range(24, 55):
			var d := Vector2((float(lx) - 39.0) / 15.0, (float(lz) - 42.0) / 13.0).length()
			if d <= 1.0:
				var h := 3 if d <= 0.55 else (2 if d <= 0.80 else 1)
				for ly in range(0, h):
					var is_snow := ly == h - 1 and d > 0.62 and VoxelVolume.hash3(lx, 5, lz) > 0.35
					st.put_g(lx, ly, lz, &"alpine_snow" if is_snow else &"alpine_slate", posmod(lx + ly + lz, 4))

	# HERO CRYSTALLINE SILVER-BLUE FROSTLEAF ALPINE ROSETTES!
	# 1) Grand Central Hero Rosette (3 sculptural spiraling whorls + luminous frost-crystal heart!)
	_build_frostleaf_rosette(st, Vector3i(39, 3, 42), 16, 19, true)
	# 2) Satellite Alpine Rosette tucked beside the left crag
	_build_frostleaf_rosette(st, Vector3i(24, 1, 47), 9, 11, false)
	# 3) Satellite Alpine Rosette blooming on right scree terrace
	_build_frostleaf_rosette(st, Vector3i(53, 1, 46), 10, 12, false)
	# 4) High alpine crevice rosette nestled on the back-left slate ledge!
	_build_frostleaf_rosette(st, Vector3i(24, 9, 27), 7, 9, false)

	st.anchors[&"specimen_center"] = st.wp(39, 13, 42)
	st.anchors[&"crystal_heart"] = st.wp(39, 16, 42)
	st.lights.append({"pos": Vector3(st.wp(39, 16, 42)) + Vector3(0.5, 0.5, 0.5), "color": Color("#9ce8ff"), "energy": 1.1})


static func _build_alpine_crag(st: _BotanyBuildState, cx: int, fy: int, cz: int, rad: int, hgt: int, seed_v: int) -> void:
	for dz in range(-rad, rad + 1):
		for dx in range(-rad, rad + 1):
			var d := Vector2(dx, dz).length()
			var facet := (VoxelVolume.hash3((cx + dx) / 2 + seed_v, 3, (cz + dz) / 2) - 0.5) * 2.2
			if d > float(rad) + facet:
				continue
			var frac := clampf(1.0 - d / maxf(1.0, float(rad) + facet), 0.0, 1.0)
			# Stepped jagged slate pinnacle
			var col_h := clampi(roundi(float(hgt) * pow(frac, 0.72)), 1, hgt)
			for ly in range(0, col_h):
				var is_snow_cap := (ly == col_h - 1 and col_h >= 7 and dz <= 0 and VoxelVolume.hash3(cx + dx, 13, cz + dz) > 0.35)
				st.put_g(cx + dx, fy + ly, cz + dz, &"alpine_snow" if is_snow_cap else &"alpine_slate", posmod(dx + ly + dz, 4))


static func _build_frostleaf_rosette(st: _BotanyBuildState, center: Vector3i, radius: int, height: int, is_hero: bool) -> void:
	# Grounded crystalline basal hub
	var hub_r := maxi(2, radius / 5)
	st.fill_ellipsoid_g(Vector3(float(center.x), float(center.y + 1), float(center.z)), Vector3(float(hub_r + 1), 2.5, float(hub_r + 1)), &"frost_deep", 0)

	# 3 Concentric Spiraling Leaf Whorls (non-glowing glacial silver-blue petals + frost-white rim tips so facets stay razor crisp!)
	var whorls := [
		{"n": 8 if is_hero else 6, "len": radius, "y_rise": height / 3, "ang_off": 0.0,  "thick": 2, "g": &"frost_deep", "tip_g": &"frost_leaf"},
		{"n": 7 if is_hero else 5, "len": (radius * 72) / 100, "y_rise": (height * 66) / 100, "ang_off": 0.42, "thick": 2, "g": &"frost_leaf", "tip_g": &"alpine_snow"},
		{"n": 5 if is_hero else 4, "len": (radius * 44) / 100, "y_rise": height, "ang_off": 0.85, "thick": 1, "g": &"frost_leaf", "tip_g": &"alpine_snow"},
	]
	for wi in whorls.size():
		var w: Dictionary = whorls[wi]
		var n := int(w["n"])
		var llen := maxi(4, int(w["len"]))
		var y_rise := maxi(3, int(w["y_rise"]))
		var a_off := float(w["ang_off"])
		var g_main: StringName = w["g"]
		var g_tip: StringName = w["tip_g"]
		for li in n:
			var ang := a_off + float(li) * TAU / float(n)
			var dx_f := cos(ang)
			var dz_f := sin(ang)
			var perp_x := -dz_f
			var perp_z := dx_f
			var prev := center + Vector3i(0, 1, 0)
			for step in range(1, llen + 1):
				var t := float(step) / float(llen)
				# Graceful outward-then-upward crystalline blade sweep!
				var cy := center.y + 1 + roundi(pow(t, 0.82) * float(y_rise))
				var cx := center.x + roundi(dx_f * float(step))
				var cz := center.z + roundi(dz_f * float(step))
				var cur := Vector3i(cx, cy, cz)
				var is_tip := t >= 0.82
				st.line6_g(prev, cur, g_tip if is_tip else g_main, 2 if is_tip else posmod(wi + step, 3))
				# Sculpt pointed diamond blade breadth (widest at t=0.45, tapering sharply to crystalline point!)
				var half_w := roundi(sin(t * PI) * (3.2 if (is_hero and wi < 2) else 2.0))
				for bw in range(-half_w, half_w + 1):
					if bw == 0:
						continue
					var wx := cx + roundi(perp_x * float(bw))
					var wz := cz + roundi(perp_z * float(bw))
					var is_rim := absi(bw) == half_w
					var cg: StringName = &"frost_leaf" if is_rim else g_main
					st.line6_g(cur, Vector3i(wx, cy, wz), cg, 3 if (is_rim and t > 0.55) else (1 if is_rim else 0))
				prev = cur

	# Luminous Alpine Frost-Crystal Spire Heart in rosette center!
	var spire_h := maxi(5, (height * 72) / 100)
	st.fill_box_g(center + Vector3i(-1, 1, -1), center + Vector3i(1, 4, 1), &"frost_leaf", 3)
	st.line6_g(center + Vector3i(0, 2, 0), center + Vector3i(0, spire_h, 0), &"frost_crystal", 2)
	if is_hero:
		st.line6_g(center + Vector3i(0, 4, 0), center + Vector3i(2, spire_h - 3, 1), &"frost_crystal", 1)
		st.line6_g(center + Vector3i(0, 4, 0), center + Vector3i(-2, spire_h - 4, -1), &"frost_crystal", 0)
		st.line6_g(center + Vector3i(0, 4, 0), center + Vector3i(-1, spire_h - 3, 2), &"frost_crystal", 1)


# ===================================================================== 4. marsh_reed_nightshade

static func _build_marsh_reed_nightshade(st: _BotanyBuildState) -> void:
	var seed_v: int = int(st.plan["seed"])
	st.fill_ground_pad(&"bog_peat")

	# Dark reflective wetland bog water framing an asymmetric central raised peat hummock!
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			var d := Vector2((float(lx) - 38.0) / 21.0, (float(lz) - 39.0) / 19.0).length()
			var jitter := (VoxelVolume.value_noise(float(lx) * 0.16, float(lz) * 0.16, 43) - 0.5) * 0.28
			if d + jitter > 0.92:
				# Bog water pool surrounding hummock
				st.put_g(lx, -1, lz, &"bog_water", posmod(lx + lz, 3))
			else:
				var h := 4 if d <= 0.42 else (3 if d <= 0.66 else (2 if d <= 0.82 else 1))
				for ly in range(0, h):
					var is_moss := ly == h - 1 and VoxelVolume.hash3(lx + seed_v, 19, lz) > 0.42
					st.put_g(lx, ly, lz, &"moss" if is_moss else &"bog_peat", posmod(lx + ly + lz, 3))

	# Floating green marsh lily pads resting on the bog water rim
	_build_bog_lilypad(st, 15, 0, 56, 4)
	_build_bog_lilypad(st, 61, 0, 54, 4)
	_build_bog_lilypad(st, 58, 0, 16, 3)

	# Tall Slender Marsh Reeds & Velvet Brown Cattails framing the Nightshade from behind & flanks!
	var reed_specs := [
		[17, 22, 34, true], [21, 18, 29, false], [26, 15, 36, true],
		[50, 16, 35, true], [55, 20, 30, false], [59, 24, 33, true],
		[15, 34, 27, true], [61, 36, 28, true], [43, 14, 31, false],
	]
	for ri in reed_specs.size():
		var r: Array = reed_specs[ri]
		_build_bog_cattail_reed(st, int(r[0]), 0, int(r[1]), int(r[2]), bool(r[3]), ri)

	# HERO MARSH REED NIGHTSHADE: Winding Dark Violet-Olive Bog Shrub with 6 Drooping Royal-Purple Bell-Blossoms!
	var root := Vector3i(38, 4, 39)
	# Gnarled central woody-violet crown & sweeping basal bog-leaves
	st.fill_box_g(root + Vector3i(-2, 0, -2), root + Vector3i(2, 3, 2), &"night_vine", 0)
	for li in 6:
		var ang := float(li) * TAU / 6.0 + 0.3
		_build_botanical_fern_frond(st, root + Vector3i(0, 1, 0), Vector2(cos(ang), sin(ang)), 11, 5)

	# 4 Arching Winding Nightshade Stems reaching gracefully outward & upward, each bearing sculpted bell-blossoms + berries!
	# 1) Tallest hero arch curving forward-right
	_build_nightshade_stem(st, root + Vector3i(0, 2, 0), Vector3i(42, 26, 37), Vector3i(50, 31, 44), true)
	# 2) Sweeping left arch curving forward-left
	_build_nightshade_stem(st, root + Vector3i(-1, 2, 0), Vector3i(31, 23, 39), Vector3i(22, 27, 45), true)
	# 3) High central-back crown spire arch
	_build_nightshade_stem(st, root + Vector3i(0, 2, -1), Vector3i(37, 30, 33), Vector3i(35, 36, 39), true)
	# 4) Lower front-center drooping blossom stem
	_build_nightshade_stem(st, root + Vector3i(1, 2, 1), Vector3i(40, 15, 46), Vector3i(39, 19, 52), false)

	# Glossy dark-indigo nightshade berry clusters hanging from mid-stems (6-connected!)
	_build_nightshade_berry_cluster(st, Vector3i(42, 21, 38))
	_build_nightshade_berry_cluster(st, Vector3i(30, 19, 41))

	st.anchors[&"specimen_center"] = st.wp(38, 22, 39)
	st.anchors[&"crown_blossom"] = st.wp(35, 34, 39)
	st.lights.append({"pos": Vector3(st.wp(38, 24, 42)) + Vector3(0.5, 0.5, 0.5), "color": Color("#b46cff"), "energy": 0.9})


static func _build_nightshade_stem(st: _BotanyBuildState, base: Vector3i, mid: Vector3i, tip: Vector3i, with_side_bell: bool) -> void:
	st.line6_thick_g(base, mid, 1, &"night_vine", 0)
	st.line6_g(mid, tip, &"night_vine", 1)
	# Broad dark-green nightshade leaves along mid-stem
	st.line6_g(mid, mid + Vector3i(4, 1, 2), &"bot_stem", 2)
	st.line6_g(mid, mid + Vector3i(-4, 1, -2), &"bot_stem", 2)
	# Sculpted Drooping Deep Royal-Purple Bell-Blossom hanging beneath the arched stem tip!
	_build_purple_bell_blossom(st, tip, 5)
	if with_side_bell:
		var side_tip := Vector3i((mid.x + tip.x) / 2, mid.y + 1, (mid.z + tip.z) / 2 + 3)
		st.line6_g(mid, side_tip, &"night_vine", 1)
		_build_purple_bell_blossom(st, side_tip, 4)


static func _build_purple_bell_blossom(st: _BotanyBuildState, hang_pt: Vector3i, bell_h: int) -> void:
	# Green star calyx gripping the bell top
	st.fill_box_g(hang_pt + Vector3i(-1, -1, -1), hang_pt + Vector3i(1, 0, 1), &"bot_stem", 0)
	# Flared hollow-bottomed royal purple bell-cup descending from hang_pt.y - 1 down to hang_pt.y - bell_h
	for dy in range(1, bell_h + 1):
		var frac := float(dy) / float(bell_h)
		var r_out := 1.4 + frac * 3.1
		var r_in := maxf(0.0, r_out - 1.35) if dy >= 3 else 0.0
		for dz in range(-5, 6):
			for dx in range(-5, 6):
				var d := Vector2(dx, dz).length()
				if d <= r_out and d >= r_in:
					# Scalloped 5-lobe flared bell rim at bottom!
					if dy == bell_h:
						var ang := atan2(float(dz), float(dx))
						if sin(ang * 5.0) < -0.35 and d > r_out - 1.0:
							continue
					var shade := 3 if dy == bell_h else (1 if dy >= bell_h - 1 else (0 if dy == 2 else 2))
					st.put_g(hang_pt.x + dx, hang_pt.y - dy, hang_pt.z + dz, &"night_bell", shade)
	# Luminous glowing golden-amber stamen tongue extending down from bell heart (6-connected!)
	st.line6_g(hang_pt + Vector3i(0, -1, 0), hang_pt + Vector3i(0, -bell_h - 2, 0), &"night_stamen", 0)
	st.put_g(hang_pt.x, hang_pt.y - bell_h - 2, hang_pt.z, &"night_stamen", 1)


static func _build_nightshade_berry_cluster(st: _BotanyBuildState, anchor: Vector3i) -> void:
	var offsets := [Vector3i(0, -2, 0), Vector3i(2, -3, 1), Vector3i(-1, -3, 2)]
	for off: Vector3i in offsets:
		var bp := anchor + off
		st.line6_g(anchor, bp, &"night_vine", 1)
		st.fill_box_g(bp + Vector3i(-1, -1, -1), bp + Vector3i(1, 0, 1), &"night_berry", 1)
		st.put_g(bp.x, bp.y, bp.z, &"night_berry", 2)


static func _build_bog_cattail_reed(st: _BotanyBuildState, cx: int, fy: int, cz: int, h: int, with_cattail: bool, idx: int) -> void:
	st.fill_box_g(Vector3i(cx, fy, cz), Vector3i(cx, fy + h, cz), &"reed", 0)
	var sgn := 1 if idx % 2 == 0 else -1
	st.line6_g(Vector3i(cx, fy + h / 3, cz), Vector3i(cx + sgn * 4, fy + h / 3 + 4, cz + 1), &"reed", 1)
	st.line6_g(Vector3i(cx, fy + (h * 55) / 100, cz), Vector3i(cx - sgn * 3, fy + (h * 55) / 100 + 5, cz - 1), &"reed", 1)
	if with_cattail:
		var cy0 := fy + h - 8
		var cy1 := fy + h - 3
		st.fill_box_g(Vector3i(cx - 1, cy0, cz), Vector3i(cx + 1, cy1, cz), &"cattail_head", 0)
		st.fill_box_g(Vector3i(cx, cy0, cz - 1), Vector3i(cx, cy1, cz + 1), &"cattail_head", 1)


static func _build_bog_lilypad(st: _BotanyBuildState, cx: int, fy: int, cz: int, rad: int) -> void:
	for dz in range(-rad, rad + 1):
		for dx in range(-rad, rad + 1):
			if Vector2(dx, dz).length() <= float(rad) + 0.15:
				if dx > 0 and dz == 0:
					continue
				st.put_g(cx + dx, fy, cz + dz, &"bot_stem", posmod(dx + dz, 2))


# ===================================================================== 5. desert_amber_aloe

static func _build_desert_amber_aloe(st: _BotanyBuildState) -> void:
	var seed_v: int = int(st.plan["seed"])
	st.fill_ground_pad(&"dune_sand")

	# Wind-rippled golden desert dune sand surface with gentle sculpted sinusoidal dune wave ridges!
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			var ripple := sin(float(lx) * 0.34 + float(lz) * 0.16)
			var dune_h := 1 if ripple > 0.25 else 0
			# Slight sandy mound cradling the aloe root base (asymmetric offset!)
			var d_mound := Vector2((float(lx) - 37.0) / 18.0, (float(lz) - 40.0) / 16.0).length()
			if d_mound < 1.0:
				dune_h = maxi(dune_h, 2 if d_mound < 0.55 else 1)
			var top_shade := 3 if ripple > 0.55 else (1 if ripple > 0.0 else (0 if ripple > -0.5 else 2))
			st.put_g(lx, -1, lz, &"dune_sand", top_shade)
			for ly in range(0, dune_h):
				st.put_g(lx, ly, lz, &"dune_sand", top_shade if ly == dune_h - 1 else 2)

	# Warm sculpted red-ochre desert sandstone outcrops flanking rear-left & right-rear
	_build_desert_sandstone(st, 17, 0, 20, 8, 9, seed_v + 7)
	_build_desert_sandstone(st, 59, 0, 24, 6, 6, seed_v + 21)
	_build_desert_sandstone(st, 15, 0, 54, 4, 3, seed_v + 33)

	# HERO DESERT AMBER ALOE: Fleshy Jade Succulent Cluster with Glowing Amber Sap Spines & Flower Spire!
	# 1) Grand Central Hero Aloe Succulent (15 thick curving jade blades in 2 tiers + glowing amber spines + tall blossom stalk!)
	_build_aloe_succulent(st, Vector3i(37, 2, 40), 17, 23, true)
	# 2) Young Aloe Offshoot Pup nestled on the right-front dune slope
	_build_aloe_succulent(st, Vector3i(53, 1, 47), 9, 12, false)
	# 3) Young Aloe Offshoot Pup nestled on left-front dune slope
	_build_aloe_succulent(st, Vector3i(23, 1, 45), 8, 11, false)

	st.anchors[&"specimen_center"] = st.wp(37, 16, 40)
	st.anchors[&"aloe_spire"] = st.wp(37, 36, 40)
	st.lights.append({"pos": Vector3(st.wp(37, 34, 40)) + Vector3(0.5, 0.5, 0.5), "color": Color("#ffb638"), "energy": 1.3})


static func _build_desert_sandstone(st: _BotanyBuildState, cx: int, fy: int, cz: int, rad: int, hgt: int, seed_v: int) -> void:
	for dz in range(-rad, rad + 1):
		for dx in range(-rad, rad + 1):
			var d := Vector2(dx, dz).length()
			if d > float(rad) + (VoxelVolume.hash3(cx + dx + seed_v, 3, cz + dz) - 0.5) * 1.4:
				continue
			var frac := clampf(1.0 - d / maxf(1.0, float(rad)), 0.0, 1.0)
			# Horizontal wind-carved mesa strata ledges
			var col_h := clampi(roundi(float(hgt) * pow(frac, 0.55)), 1, hgt)
			for ly in range(0, col_h):
				var shade := 1 if (ly % 3 == 0) else (0 if ly % 3 == 1 else 2)
				st.put_g(cx + dx, fy + ly, cz + dz, &"redrock", shade)


static func _build_aloe_succulent(st: _BotanyBuildState, center: Vector3i, rad: int, blade_h: int, with_spire: bool) -> void:
	# Grounded fleshy basal core
	var core_r := maxi(2, rad / 5)
	st.fill_ellipsoid_g(Vector3(float(center.x), float(center.y + 2), float(center.z)), Vector3(float(core_r + 1), 3.0, float(core_r + 1)), &"aloe_jade", 2)

	# Two lush spiraling whorls of fleshy triangular jade aloe blades serrated with glowing amber sap spines!
	var tiers := [
		{"n": 8 if with_spire else 6, "reach": rad, "rise": (blade_h * 68) / 100, "ang_off": 0.15, "thick": 2},
		{"n": 6 if with_spire else 4, "reach": (rad * 58) / 100, "rise": blade_h, "ang_off": 0.58, "thick": 2},
	]
	for ti in tiers.size():
		var td: Dictionary = tiers[ti]
		var n := int(td["n"])
		var reach := maxi(5, int(td["reach"]))
		var rise := maxi(6, int(td["rise"]))
		var a_off := float(td["ang_off"])
		for bi in n:
			var ang := a_off + float(bi) * TAU / float(n)
			var dx_f := cos(ang)
			var dz_f := sin(ang)
			var perp_x := -dz_f
			var perp_z := dx_f
			var prev := center + Vector3i(0, 2, 0)
			for step in range(1, reach + 1):
				var t := float(step) / float(reach)
				# Iconic upward-curving succulent aloe blade profile (steep near base, arching gracefully at tip)
				var y_off := roundi(float(rise) * sin(t * PI * 0.62) + (1.0 - t) * 1.5)
				var pt := Vector3i(center.x + roundi(dx_f * float(step)), center.y + maxi(1, y_off), center.z + roundi(dz_f * float(step)))
				var g_shade := 3 if t > 0.72 else (1 if t > 0.35 else 0)
				st.line6_g(prev, pt, &"aloe_jade", g_shade)
				# Fleshy thickness underneath + tapering width
				var half_w := roundi((1.0 - t * 0.88) * (2.6 if with_spire else 1.7))
				if t < 0.75:
					st.put_g(pt.x, maxi(0, pt.y - 1), pt.z, &"aloe_jade", 2)
				for bw in range(-half_w, half_w + 1):
					if bw == 0:
						continue
					var wx := pt.x + roundi(perp_x * float(bw))
					var wz := pt.z + roundi(perp_z * float(bw))
					var is_edge := absi(bw) == half_w
					st.line6_g(pt, Vector3i(wx, pt.y, wz), &"aloe_edge" if is_edge else &"aloe_jade", 0 if is_edge else g_shade)
				# Signature Glowing Amber Sap Spines serrated along both edges of the jade blade (6-connected!)
				if step >= 3 and step <= reach - 2 and step % 3 == 0:
					for sgn: int in [-1, 1]:
						var sp_x := pt.x + roundi(perp_x * float((half_w + 1) * sgn))
						var sp_z := pt.z + roundi(perp_z * float((half_w + 1) * sgn))
						st.line6_g(pt, Vector3i(sp_x, pt.y, sp_z), &"amber_sap", 1 if ti == 1 else 0)
				prev = pt
			# Glowing amber sap droplet bead gleaming right at the pointed succulent blade tip!
			st.put_g(prev.x, prev.y + 1, prev.z, &"amber_sap", 2)

	# Tall Central Flowering Aloe Spire crowned with Sculpted Glowing Amber-Orange Torch Buds!
	if with_spire:
		var spire_top := center + Vector3i(1, blade_h + 9, -1)
		st.line6_thick_g(center + Vector3i(0, 2, 0), spire_top, 1, &"aloe_jade", 1)
		# Tapered sculpted glowing amber torch raceme along upper crown of spire
		for dy in range(-7, 2):
			var y := spire_top.y + dy
			var rr := 2 if (dy >= -5 and dy <= -2) else 1
			for dz in range(-rr, rr + 1):
				for dx in range(-rr, rr + 1):
					if absi(dx) + absi(dz) <= rr:
						var sh := 2 if dy >= -1 else (1 if dy >= -4 else 0)
						st.put_g(spire_top.x + dx, y, spire_top.z + dz, &"amber_sap", sh)
		st.put_g(spire_top.x, spire_top.y + 2, spire_top.z, &"amber_sap", 2)


# ===================================================================== 6. underdeep_luminous_mycelia

static func _build_underdeep_luminous_mycelia(st: _BotanyBuildState) -> void:
	var seed_v: int = int(st.plan["seed"])
	st.fill_ground_pad(&"cave_basalt")

	# Dark charcoal fractured basalt cavern floor with glowing cyan mycelial root veins spreading across it!
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			var d := Vector2(float(lx - 38), float(lz - 39)).length()
			var ang := atan2(float(lz - 39), float(lx - 38))
			var vein := absf(sin(ang * 7.0 + d * 0.24))
			if d <= 26.0 and vein < 0.14 and VoxelVolume.hash3(lx + seed_v, 5, lz) > 0.22:
				st.put_g(lx, -1, lz, &"mycelia_cyan", 0)
			elif d <= 22.0 and VoxelVolume.hash3(lx, 13, lz) > 0.72:
				st.put_g(lx, -1, lz, &"pale_lichen", posmod(lx + lz, 3))
			else:
				st.put_g(lx, -1, lz, &"cave_basalt", posmod(lx + lz, 4))

	# Sculpted Hexagonal Basalt Cavern Columns & Stalagmite Crags framing the dark rear alcove!
	var basalt_cols := [
		[15, 17, 5, 22], [23, 14, 4, 17], [11, 27, 4, 13],
		[57, 16, 5, 20], [63, 25, 4, 14], [48, 13, 4, 12],
		[14, 52, 4, 6],  [62, 54, 4, 7],
	]
	for ci in basalt_cols.size():
		var c: Array = basalt_cols[ci]
		_build_basalt_column(st, int(c[0]), 0, int(c[1]), int(c[2]), int(c[3]), seed_v + ci * 13)

	# Low stepped basalt shelf under the hero fungal cluster (with raised glowing mycelial veins!)
	for lz in range(26, 54):
		for lx in range(24, 54):
			var d := Vector2((float(lx) - 38.0) / 15.0, (float(lz) - 40.0) / 13.0).length()
			if d <= 1.0:
				var h := 3 if d <= 0.58 else (2 if d <= 0.82 else 1)
				for ly in range(0, h):
					var is_lichen := ly == h - 1 and d > 0.65 and VoxelVolume.hash3(lx, 17, lz) > 0.45
					st.put_g(lx, ly, lz, &"pale_lichen" if is_lichen else &"cave_basalt", posmod(lx + ly + lz, 4))

	# Raised glowing cyan mycelial tendrils creeping over the basalt shelf to link the cluster roots (6-connected!)
	for ti in 6:
		var ang := float(ti) * TAU / 6.0 + 0.4
		var p_end := Vector3i(38 + roundi(cos(ang) * 14.0), 1, 40 + roundi(sin(ang) * 12.0))
		st.line6_g(Vector3i(38, 3, 40), p_end, &"mycelia_cyan", 0)

	# HERO BIOLUMINESCENT CYAN-AND-VIOLET CAVE FUNGAL CLUSTER!
	# Format: [base_x, base_y, base_z, top_x, top_y, top_z, cap_rad, cap_h, primary_is_cyan]
	var fungi_cluster := [
		[38, 3, 38, 39, 32, 39, 11, 8, true],   # Grand Central Bioluminescent Cyan-Rimmed Crown!
		[33, 3, 42, 23, 24, 45, 8,  6, false],  # Radiant Violet Left Twin!
		[43, 3, 41, 52, 25, 44, 8,  6, false],  # Radiant Violet Right Twin!
		[36, 3, 33, 28, 28, 27, 7,  5, true],   # Tall Rear-Left Cyan Umbrella!
		[43, 3, 34, 50, 29, 28, 7,  6, true],   # Tall Rear-Right Cyan Bell!
		[38, 2, 46, 39, 15, 52, 6,  4, false],  # Low Front Violet Cap!
		[31, 2, 46, 28, 12, 51, 4,  3, true],   # Small Glowing Cyan Button!
		[47, 2, 45, 51, 13, 50, 4,  3, true],   # Small Glowing Cyan Button!
	]
	for fi in fungi_cluster.size():
		var f: Array = fungi_cluster[fi]
		_build_luminous_cavern_fungus(st,
			Vector3i(int(f[0]), int(f[1]), int(f[2])),
			Vector3i(int(f[3]), int(f[4]), int(f[5])),
			int(f[6]), int(f[7]), bool(f[8]))

	st.anchors[&"specimen_center"] = st.wp(38, 20, 40)
	st.anchors[&"crown_cap"] = st.wp(39, 35, 39)
	st.lights.append({"pos": Vector3(st.wp(39, 31, 40)) + Vector3(0.5, 0.5, 0.5), "color": Color("#38f0ff"), "energy": 2.0})
	st.lights.append({"pos": Vector3(st.wp(25, 23, 45)) + Vector3(0.5, 0.5, 0.5), "color": Color("#b460ff"), "energy": 1.4})


static func _build_basalt_column(st: _BotanyBuildState, cx: int, fy: int, cz: int, rad: int, hgt: int, seed_v: int) -> void:
	for dz in range(-rad, rad + 1):
		for dx in range(-rad, rad + 1):
			# Hexagonal prism cross-section
			var ax := absi(dx)
			var az := absi(dz)
			if ax + az > rad + (rad / 2) or ax > rad or az > rad:
				continue
			var top_step := hgt - (1 if (ax == rad or az == rad) else 0)
			for ly in range(0, top_step):
				var is_glow_vein := ly == top_step - 2 and ax == rad and VoxelVolume.hash3(cx + dx + seed_v, ly, cz + dz) > 0.72
				st.put_g(cx + dx, fy + ly, cz + dz, &"mycelia_cyan" if is_glow_vein else &"cave_basalt", posmod(dx + ly + dz, 4))
			if VoxelVolume.hash3(cx + dx + seed_v, 9, cz + dz) > 0.58:
				st.put_g(cx + dx, fy + top_step, cz + dz, &"pale_lichen", posmod(dx + dz, 3))


static func _build_luminous_cavern_fungus(st: _BotanyBuildState, base: Vector3i, top: Vector3i, cap_r: int, cap_h: int, primary_cyan: bool) -> void:
	# Gracefully curved translucent pale cave stalk (thickened at mycelial root base!)
	var mid := Vector3i((base.x + top.x) / 2, (base.y + top.y) / 2 + 2, (base.z + top.z) / 2)
	var thick := 2 if cap_r >= 9 else 1
	st.line6_thick_g(base, mid, thick, &"mycelia_stalk", 0)
	st.line6_thick_g(mid, top, 1, &"mycelia_stalk", 1)
	# Glowing mycelial collar ring at stalk base
	st.fill_box_g(base + Vector3i(-1, 0, -1), base + Vector3i(1, 1, 1), &"mycelia_cyan" if primary_cyan else &"mycelia_violet", 0)

	var rim_g: StringName = &"mycelia_cyan" if primary_cyan else &"mycelia_violet"
	var crown_g: StringName = &"mycelia_violet" if primary_cyan else &"mycelia_cyan"

	# Glowing underside gills radiating from stalk top
	for dz in range(-cap_r + 1, cap_r):
		for dx in range(-cap_r + 1, cap_r):
			if Vector2(dx, dz).length() <= float(cap_r) - 0.6:
				st.put_g(top.x + dx, top.y, top.z + dz, rim_g, 2 if posmod(dx + dz, 2) == 0 else 1)

	# Ruffled Bioluminescent Umbrella Dome: electric cyan rim transitioning into luminous violet crown (or vice-versa)!
	for dy in range(0, cap_h + 1):
		var frac := float(dy) / float(maxi(1, cap_h))
		var r_layer := float(cap_r) * sqrt(maxf(0.0, 1.0 - frac * frac * 0.88))
		for dz in range(-cap_r, cap_r + 1):
			for dx in range(-cap_r, cap_r + 1):
				var d := Vector2(dx, dz).length()
				var ang := atan2(float(dz), float(dx))
				var ruffle := sin(ang * 6.0) * 0.65 if dy <= 1 else 0.0
				if d > r_layer + ruffle + 0.2:
					continue
				if dy == 0 and d < float(cap_r) - 1.8:
					continue
				# Two-tone bioluminescent gradient: vivid glowing edge + contrasting radiant crown + glowing spore dots!
				var use_crown := (frac >= 0.45) or (d < float(cap_r) * 0.42)
				var g: StringName = crown_g if use_crown else rim_g
				var sh := 2 if (dy == 0 or dy == cap_h) else (1 if posmod(dx + dz, 2) == 0 else 0)
				st.put_g(top.x + dx, top.y + dy, top.z + dz, g, sh)

	# Glowing translucent spore bead right on the cap crown apex
	st.put_g(top.x, top.y + cap_h + 1, top.z, rim_g, 2)


# ===================================================================== Shared Prop Helpers

static func _build_mossy_rock(st: _BotanyBuildState, cx: int, fy: int, cz: int, rad_xz: int, hgt: int, rock_g: StringName, moss_g: StringName) -> void:
	for dy in range(0, hgt + 1):
		var frac := float(dy) / float(maxi(1, hgt + 1))
		var r := float(rad_xz) * sqrt(maxf(0.0, 1.0 - frac * frac))
		for dz in range(-rad_xz, rad_xz + 1):
			for dx in range(-rad_xz, rad_xz + 1):
				if Vector2(dx, dz).length() <= r + 0.15:
					var g := moss_g if (dy >= hgt - 1 and VoxelVolume.hash3(cx + dx, dy, cz + dz) > 0.30) else rock_g
					st.put_g(cx + dx, fy + dy, cz + dz, g, posmod(dx + dy + dz, 3))


# ===================================================================== 4-Way Rotation & Deterministic Hash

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
		"specimen_id": String(res["specimen_id"]),
		"biome": String(res["biome"]),
		"facing": [fac.x, fac.y, fac.z],
	}
	ctx.update(RealmRng.canonical_json(meta).to_utf8_buffer())
	return ctx.finish().hex_encode()


# ===================================================================== Internal Build State

class _BotanyBuildState:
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

	func fill_ellipsoid_g(center: Vector3, radii: Vector3, group: StringName, idx := -1) -> void:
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
					if nx * nx + ny * ny + nz * nz <= 1.0:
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

	func line6_thick_g(a: Vector3i, b: Vector3i, rad: int, group: StringName, idx := -1) -> void:
		line6_g(a, b, group, idx)
		if rad >= 1:
			line6_g(a + Vector3i(1, 0, 0), b + Vector3i(1, 0, 0), group, idx)
			line6_g(a + Vector3i(0, 0, 1), b + Vector3i(0, 0, 1), group, idx)
		if rad >= 2:
			line6_g(a + Vector3i(-1, 0, 0), b + Vector3i(-1, 0, 0), group, idx)
			line6_g(a + Vector3i(0, 0, -1), b + Vector3i(0, 0, -1), group, idx)
			line6_g(a + Vector3i(1, 0, 1), b + Vector3i(1, 0, 1), group, idx)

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
			"specimen_id": plan["specimen_id"],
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
		res["hash"] = FloraVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
