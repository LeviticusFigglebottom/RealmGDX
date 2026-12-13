class_name SiegeEngineBuilder
extends RefCounted
## Deterministic 3D voxel builder for Medieval Siege Artillery & Defensive Parapet Engines
## natively inside `game/combat/siege/`.
##
## Exact 4 authentic 6-connected medieval voxel siege engines (1/16 m voxel scale, 4-way cardinal facing):
##   1. `counterweight_trebuchet` — Heavy timber A-frame trestle, iron-shod stone counterweight hopper,
##                                  long tapered throwing arm, sling cradle, windlass & boulder stack.
##   2. `roofed_battering_ram`    — 6-wheeled timber penthouse ("cat") with rawhide/plank shielding,
##                                  iron-chain suspended ram beam & horned cast-iron ram head.
##   3. `siege_assault_tower`     — Wheeled 2-tier tapered timber belfry tower with interior climbing
##                                  ladders, arrow-slit mid gallery & chained drop-bridge drawplate.
##   4. `flaming_pitch_cauldron`  — Defensive stone parapet machicolation bay, glowing brick furnace,
##                                  riveted cast-iron cauldron with pouring spout & banded pitch barrels.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel strictly 6-connected to grounded pad at y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within [origin .. origin + lot_size - 1])
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor & light transforms and 4/4 distinct hashes
##   - Compact 8-bit `VoxelPalette` strictly < 255 entries (`<= 215`, leaving room for MatterSim custom shades)
##   - 100% deterministic via `VoxelVolume.hash3` & `RealmRng` (ZERO raw RNG, ZERO player singletons)

const ALL_ENGINES: Array[StringName] = [
	&"counterweight_trebuchet",
	&"roofed_battering_ram",
	&"siege_assault_tower",
	&"flaming_pitch_cauldron",
]

const LOT_SIZES := {
	&"counterweight_trebuchet": Vector3i(112, 104, 112),
	&"roofed_battering_ram":    Vector3i(104, 68, 104),
	&"siege_assault_tower":     Vector3i(104, 112, 104),
	&"flaming_pitch_cauldron":  Vector3i(96, 76, 96),
}

const DEFAULT_BIOME := {
	&"counterweight_trebuchet": &"temperate_meadow",
	&"roofed_battering_ram":    &"temperate_meadow",
	&"siege_assault_tower":     &"mixed_forest",
	&"flaming_pitch_cauldron":  &"pine_upland",
}

const GROUND_PAD_DEPTH := 10

## Lean palette shade caps keeping the merged siege palette strictly <= 215 / 255 even with MatterSim shades.
const _SHADE_CAPS := {
	&"wood": 3, &"plank": 3, &"oak": 3, &"doak": 3, &"goak": 2,
	&"cobble": 4, &"ashlar": 4, &"stone": 3, &"dstone": 2, &"found": 2,
	&"canvas": 2, &"rope": 2, &"iron": 2, &"paint": 2, &"rpaint": 3, &"dpaint": 2,
	&"grass": 3, &"path": 3, &"dirt": 3, &"pebble": 2, &"sand": 2, &"mud": 2, &"soil": 1,
	&"moss": 2, &"fern": 1, &"leaf": 2, &"oakleaf": 2, &"pine": 2, &"bush": 2, &"tuft": 1,
	&"bark": 2, &"pinebark": 2, &"trunk": 2, &"straw": 2, &"hay": 2, &"thatch": 2,
	&"whitewash": 2, &"ochre": 2, &"rosewash": 1, &"bluewash": 1, &"brick": 3, &"flint": 1,
	&"shingle": 2, &"slate": 2, &"sridge": 1, &"tile": 2, &"reedthatch": 1, &"pot": 2,
	&"plast": 2, &"rug": 2, &"linen": 2, &"ember": 2, &"mortar": 1,
	&"skin": 1, &"hair": 1, &"tunic": 1, &"belt": 1, &"trous": 1, &"boot": 1,
	&"flower": 1, &"reed": 1, &"autumn": 1, &"granite": 2, &"dark": 1,
}

## Siege-specific material groups (cast iron, rawhide shields, tar/pitch, heraldry, molten embers, rubble).
const _SIEGE_EXTRA_GROUPS := [
	[&"brass",   ["#7a581c", "#b0862e", "#dca946"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"gold",    ["#b88e20", "#e6bc3e", "#ffe074"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"leather", ["#5c3820", "#482a16", "#6f4428", "#341e10"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"banner",  ["#8e221e", "#b83226", "#204470", "#d8aa3c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"steel",   ["#4e545c", "#68707a", "#34383e"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"pitch",   ["#1a1716", "#26201c", "#342820"],            0.0, false, VoxelPalette.Surface.SEEP],
	[&"hot",     ["#c4380c", "#f67418", "#ffd464"],            0.0, true,  VoxelPalette.Surface.MATTE],
	[&"ash",     ["#5c5852", "#747068"],                       0.0, false, VoxelPalette.Surface.SOIL],
	[&"char",    ["#1c1612", "#2a221c"],                       0.0, false, VoxelPalette.Surface.WOOD],
	[&"rubble",  ["#787266", "#645f55", "#8a8478", "#504c44"], 0.0, false, VoxelPalette.Surface.STONE],
]


static func canonical_engine_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ENGINES:
		return sn
	return &"counterweight_trebuchet"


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


## Builds a compact deterministic 8-bit `VoxelPalette` (strictly < 215 / 255 entries) & biome profile.
static func siege_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("siege_" + String(valid_b))
	var dst_entries: Array = compact.get("_entries")
	for gname: StringName in src_pal.groups:
		var ids: Array = src_pal.groups[gname]
		var cap: int = int(_SHADE_CAPS.get(gname, mini(2, ids.size())))
		var take := mini(ids.size(), cap)
		var out_ids: Array[int] = []
		for i in take:
			if dst_entries.size() >= 210:
				break
			var sid := int(ids[i])
			dst_entries.append((src_entries[sid] as Array).duplicate())
			out_ids.append(dst_entries.size() - 1)
		if not out_ids.is_empty():
			compact.groups[gname] = out_ids

	for item: Array in _SIEGE_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	prof.palette = compact
	return prof


## Ensures siege accent groups exist on an already-bound volume palette without exceeding 254 entries.
static func ensure_siege_groups_on_volume(world: VoxelVolume, pal: VoxelPalette) -> void:
	if world == null or pal == null:
		return
	var entries: Array = pal.get("_entries")
	var start_idx := entries.size()
	for item: Array in _SIEGE_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not pal.groups.has(gn) and entries.size() + (item[1] as Array).size() <= 252:
			pal.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))
	for i in range(start_idx, entries.size()):
		var e: Array = entries[i]
		world.set_palette_entry(i, e[0], e[1], e[2])
		world.set_palette_surface(i, e[3])


## Pure deterministic planner for all 4 medieval voxel siege engines.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var eid := canonical_engine_id(spec.get("engine_id", spec.get("kind", spec.get("id", &"counterweight_trebuchet"))))
	var def_biome: StringName = DEFAULT_BIOME.get(eid, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 701))), 701)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var banner_style := clampi(_safe_int(spec.get("banner_style", ctx.get("banner_style", 0)), 0), 0, 3)
	var include_pad := bool(spec.get("include_pad", ctx.get("include_pad", true)))

	var canon_lot: Vector3i = LOT_SIZES.get(eid, Vector3i(104, 104, 104))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	return {
		"version": 1,
		"engine_id": eid,
		"biome": biome,
		"seed": p_seed,
		"facing": facing,
		"banner_style": banner_style,
		"include_pad": include_pad,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"data_dir": str(ctx.get("data_dir", "")),
	}


## Builds the planned siege engine into `world` anchored at `origin` (lot NW corner, origin.y = ground walk level).
static func build(plan: Dictionary, world: VoxelVolume, origin: Vector3i) -> Dictionary:
	if world == null:
		return {"ok": false, "error": "null_voxel_volume"}
	var vsz := world.get_size()
	if vsz.x <= 0 or vsz.y <= 0 or vsz.z <= 0:
		return {"ok": false, "error": "empty_voxel_volume"}

	var norm := plan
	if not plan.has("version") or not plan.has("engine_id") or not plan.has("canon_lot_size"):
		norm = plan_for(plan, {})

	var eid := canonical_engine_id(norm["engine_id"])
	var biome: StringName = StringName(norm.get("biome", DEFAULT_BIOME[eid]))
	var prof := siege_profile(biome, &"", str(norm.get("data_dir", "")))
	var bound := M4BiomeData.bind_palette_to_volume(world, prof)
	var pal: VoxelPalette = bound.palette
	ensure_siege_groups_on_volume(world, pal)
	prof.palette = pal
	prof.materials = bound.materials

	var facing: Vector3i = _quantize_facing(norm.get("facing", Vector3i(0, 0, 1)))
	var canon_lot: Vector3i = norm.get("canon_lot_size", LOT_SIZES[eid])
	var dest_lot: Vector3i = norm.get("lot_size", Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot)

	# Clear pre-existing above-ground voxels strictly inside destination lot when building a full lot
	if bool(norm.get("include_pad", true)):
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
		var st := _SiegeBuildState.new(world, pal, prof, norm, origin, canon_lot)
		_dispatch_engine(eid, st)
		return st.finalize()

	var pad := 10
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 8, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _SiegeBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot)
	_dispatch_engine(eid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res, bool(norm.get("include_pad", true)))


## Stamps only the above-ground siege engine silhouette (ly >= 0) directly onto an existing battlefield volume
## (preserving underlying terrain/courtyard cobbles & existing fortifications).
static func stamp_engine_onto_volume(
	engine_id: StringName,
	world: VoxelVolume,
	pal: VoxelPalette,
	origin: Vector3i,
	facing: Vector3i = Vector3i(0, 0, 1),
	seed_val: int = 701,
	banner_style: int = 0
) -> Dictionary:
	if world == null or pal == null:
		return {"ok": false, "error": "null_world_or_palette"}
	ensure_siege_groups_on_volume(world, pal)
	var eid := canonical_engine_id(engine_id)
	var qfac := _quantize_facing(facing)
	var canon_lot: Vector3i = LOT_SIZES[eid]
	var dest_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if qfac.x != 0 else canon_lot
	var plan := plan_for({
		"engine_id": eid,
		"seed": seed_val,
		"facing": qfac,
		"banner_style": banner_style,
		"include_pad": false,
	})
	var prof := siege_profile(DEFAULT_BIOME[eid])
	prof.palette = pal

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _SiegeBuildState.new(stage_vol, pal, prof, plan, s_origin, canon_lot)
	_dispatch_engine(eid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, qfac, raw_res, false)


static func _dispatch_engine(eid: StringName, st: _SiegeBuildState) -> void:
	match eid:
		&"counterweight_trebuchet":
			_build_counterweight_trebuchet(st)
		&"roofed_battering_ram":
			_build_roofed_battering_ram(st)
		&"siege_assault_tower":
			_build_siege_assault_tower(st)
		&"flaming_pitch_cauldron":
			_build_flaming_pitch_cauldron(st)


# ===================================================================== 1. counterweight_trebuchet

static func _build_counterweight_trebuchet(st: _SiegeBuildState) -> void:
	var seed_v: int = int(st.plan["seed"])
	var bstyle: int = int(st.plan.get("banner_style", 0))
	var use_pad: bool = bool(st.plan.get("include_pad", true))

	if use_pad:
		st.fill_ground_pad(&"grass")
		# Compacted siege battery earthwork pad & wheel/skid trench
		st.paint_path(12, 14, 99, 98, &"dirt")
		st.paint_path(24, 20, 88, 92, &"path")
		# Low protective wicker-and-earth gabion firing berm along south (+Z) front edge (lx=18..94, lz=95..101)
		for gx in range(20, 93, 12):
			_build_gabion_basket(st, gx, 0, 97, 4, 8, &"oak", &"dirt")
		_scatter_siege_pebbles(st, 6, 106, 6, 16, seed_v)

	# Heavy Timber Base Sill Frame (paired longitudinal skids lx=35..41 & 71..77, lz=20..88, y=0..4)
	st.fill_timber_box(Vector3i(35, 0, 20), Vector3i(41, 4, 88), false, &"oak")
	st.fill_timber_box(Vector3i(71, 0, 20), Vector3i(77, 4, 88), false, &"oak")
	# Heavy Cross-Sleepers & Central Sling Launch Trough Deck (y=0..4)
	for cz: int in [22, 38, 55, 72, 85]:
		st.fill_timber_box(Vector3i(33, 0, cz - 2), Vector3i(79, 4, cz + 2), false, &"doak")
		# Iron corner bolt plates & ground anchor stakes
		for sx: int in [33, 79]:
			st.fill_box_g(Vector3i(sx, 0, cz - 2), Vector3i(sx, 5, cz + 2), &"iron", 0)
	# Central Wooden Projectile Sling Trough Channel (lx=49..63, lz=20..86, y=0..5)
	st.fill_timber_box(Vector3i(49, 0, 20), Vector3i(63, 2, 86), false, &"plank")
	st.fill_timber_box(Vector3i(48, 0, 20), Vector3i(50, 5, 86), false, &"doak")
	st.fill_timber_box(Vector3i(62, 0, 20), Vector3i(64, 5, 86), false, &"doak")

	# Towering Heavy Timber A-Frame Trestle (both flanks lx=36..41 and lx=71..76, apex at lz=60, y=64!)
	for side_x0: int in [36, 71]:
		var sx1 := side_x0 + 4
		# Front raking leg (lz=84 -> 60, y=3 -> 64)
		st.thick_line6_g(Vector3i(side_x0 + 2, 3, 84), Vector3i(side_x0 + 2, 64, 60), Vector3i(2, 1, 2), &"oak")
		# Rear raking leg (lz=26 -> 60, y=3 -> 64)
		st.thick_line6_g(Vector3i(side_x0 + 2, 3, 26), Vector3i(side_x0 + 2, 64, 60), Vector3i(2, 1, 2), &"oak")
		# Vertical central king-post stiffening the A-frame (lz=58..62, y=3..65)
		st.fill_timber_box(Vector3i(side_x0, 3, 58), Vector3i(sx1, 65, 62), true, &"doak")
		# Horizontal collar tie-beams at y=24 and y=44
		st.fill_timber_box(Vector3i(side_x0, 22, 38), Vector3i(sx1, 26, 78), false, &"oak")
		st.fill_timber_box(Vector3i(side_x0, 42, 46), Vector3i(sx1, 45, 72), false, &"oak")
		# Outer lateral buttress struts leaning in from wide sill outriggers (6-connected!)
		var out_x := side_x0 - 11 if side_x0 < 56 else sx1 + 11
		st.fill_timber_box(Vector3i(mini(out_x, side_x0), 0, 57), Vector3i(maxi(out_x, sx1), 3, 63), false, &"doak")
		st.thick_line6_g(Vector3i(out_x, 3, 60), Vector3i(side_x0 + 2, 48, 60), Vector3i(1, 1, 2), &"oak")
		# Heavy iron axle trunnion pillow-block at trestle apex (y=61..67)
		st.fill_box_g(Vector3i(side_x0 - 1, 61, 57), Vector3i(sx1 + 1, 67, 63), &"iron", 0)
		st.fill_box_g(Vector3i(side_x0, 66, 58), Vector3i(sx1, 68, 62), &"steel", 1)

	# Forged Iron Main Axle Bar spanning between both A-frame peaks (lx=34..78, y=63..65, lz=59..61)
	st.fill_box_g(Vector3i(34, 63, 59), Vector3i(78, 65, 61), &"steel", 0)
	st.fill_box_g(Vector3i(33, 62, 58), Vector3i(34, 66, 62), &"brass", 1)
	st.fill_box_g(Vector3i(78, 62, 58), Vector3i(79, 66, 62), &"brass", 1)

	# Long Tapered Oak Throwing Arm pivoted across the main axle (cocked high & dramatic!)
	# Short front counterweight nose: (56, 64, 60) -> (56, 56, 74)
	# Long rear throwing spar rising high: (56, 64, 60) -> (56, 86, 18)
	st.thick_line6_g(Vector3i(56, 56, 74), Vector3i(56, 65, 60), Vector3i(3, 2, 2), &"doak")
	st.thick_line6_g(Vector3i(56, 65, 60), Vector3i(56, 86, 20), Vector3i(2, 2, 2), &"oak")
	# Tapered tip & forged iron release prong at top-rear of throwing arm (56, 86..91, 16..21)
	st.thick_line6_g(Vector3i(56, 86, 20), Vector3i(56, 90, 15), Vector3i(1, 1, 1), &"plank")
	st.fill_box_g(Vector3i(55, 90, 14), Vector3i(57, 92, 16), &"steel", 1)
	# Iron reinforcement collars spaced along throwing beam
	for col_pt: Vector3i in [Vector3i(56, 60, 68), Vector3i(56, 71, 48), Vector3i(56, 79, 32)]:
		st.fill_box_g(col_pt - Vector3i(3, 2, 1), col_pt + Vector3i(3, 2, 1), &"iron", 1)

	# Massive Iron-Shod Stone Counterweight Hopper suspended cleanly from short arm nose (lz=68..82, y=24..48)
	# Twin heavy vertical iron hanger straps connecting throwing arm nose (y=56) solidly down to hopper!
	st.fill_box_g(Vector3i(48, 46, 73), Vector3i(64, 57, 75), &"steel", 0)
	st.fill_box_g(Vector3i(47, 30, 72), Vector3i(49, 55, 76), &"iron", 1)
	st.fill_box_g(Vector3i(63, 30, 72), Vector3i(65, 55, 76), &"iron", 1)
	# Tapered trapezoidal timber-and-iron ballast hopper box (lx=45..67, lz=67..81, y=25..47)
	for hy in range(25, 48):
		var inset := clampi((hy - 25) / 7, 0, 2)
		var x0 := 45 + inset
		var x1 := 67 - inset
		var z0 := 67 + inset
		var z1 := 81 - inset
		for lz in range(z0, z1 + 1):
			for lx in range(x0, x1 + 1):
				var on_edge := (lx == x0 or lx == x1 or lz == z0 or lz == z1)
				var is_band := (hy == 26 or hy == 35 or hy == 44) and on_edge
				var is_corner := (lx <= x0 + 1 or lx >= x1 - 1) and (lz <= z0 + 1 or lz >= z1 - 1)
				if hy >= 45 and not on_edge:
					# Exposed jagged stone ballast heap brimming at top of hopper!
					var stone_h := 45 + int(VoxelVolume.hash3(lx, lz, seed_v + 3) * 3.0)
					if hy <= stone_h:
						st.put_g(lx, hy, lz, &"ashlar" if (lx + lz) % 2 == 0 else &"cobble", -1)
				elif is_band or is_corner:
					st.put_g(lx, hy, lz, &"iron", 0 if is_corner else 1)
				elif on_edge or hy == 25:
					st.put_g(lx, hy, lz, &"doak", -1)
				else:
					st.put_g(lx, hy, lz, &"stone", -1)

	# Heavy Braided Rope Sling descending cleanly from throwing arm tip down to launch cradle & boulder!
	st.line6_g(Vector3i(55, 89, 16), Vector3i(53, 8, 30), &"rope", 0)
	st.line6_g(Vector3i(57, 89, 16), Vector3i(59, 8, 30), &"rope", 1)
	# Leather sling pouch cradling a 7-vox carved limestone boulder seated in the trough (56, 3..9, 30)
	st.fill_box_g(Vector3i(52, 3, 27), Vector3i(60, 5, 34), &"leather", 0)
	_build_boulder(st, 56, 6, 31, 3, &"ashlar")

	# Asymmetric East-Flank Spoked Wooden Windlass Winch & Ratchet Frame (lx=78..94, lz=22..34, y=0..18)
	st.fill_timber_box(Vector3i(80, 0, 26), Vector3i(83, 14, 30), true, &"doak")
	st.fill_timber_box(Vector3i(91, 0, 26), Vector3i(94, 14, 30), true, &"doak")
	st.fill_timber_box(Vector3i(77, 8, 27), Vector3i(95, 10, 29), false, &"oak")
	_build_spoked_wheel_x(st, 95, 9, 28, 7, &"oak", &"iron")
	st.line6_g(Vector3i(86, 11, 28), Vector3i(58, 76, 36), &"rope", 0)

	# Asymmetric West-Flank Ammunition Stack: Limestone Boulders on Timber Pallet + Incendiary Pitch-Pot Brazier!
	st.fill_timber_box(Vector3i(12, 0, 52), Vector3i(30, 2, 74), false, &"plank")
	# Bottom layer 4 boulders + top pyramid boulder (tightly nested & 6-connected onto pallet!)
	_build_boulder(st, 18, 4, 59, 3, &"ashlar")
	_build_boulder(st, 24, 4, 59, 3, &"cobble")
	_build_boulder(st, 18, 4, 65, 3, &"stone")
	_build_boulder(st, 24, 4, 65, 3, &"ashlar")
	_build_boulder(st, 21, 8, 62, 3, &"ashlar")
	# Glowing Iron Pitch-Pot Brazier beside ammo stack (lx=18, lz=42)
	_build_iron_brazier(st, 18, 0, 42, 11)
	st.add_light(Vector3(st.wp(18, 13, 42)), &"FIRE", 2.2, 7.5)
	# Banded Pitch Jar Crate next to brazier
	_build_pitch_barrel(st, 26, 0, 40, 3, 7, true)

	# Tall Heraldic Siege Banner Standard at NE Rear Corner (lx=88, lz=78, y=0..46)
	_build_heraldic_standard(st, 88, 0, 78, 44, bstyle)

	st.door_world_pos = st.wp(56, 0, 104)
	st.door_facing = Vector3i(0, 0, 1)
	st.anchors[&"engine_center"] = st.wp(56, 20, 58)
	st.anchors[&"muzzle_release"] = st.wp(56, 90, 18)
	st.anchors[&"winch_pos"] = st.wp(88, 9, 28)
	st.anchors[&"ammo_stack"] = st.wp(21, 8, 62)
	st.anchors[&"brazier_light"] = st.wp(18, 12, 42)


# ===================================================================== 2. roofed_battering_ram

static func _build_roofed_battering_ram(st: _SiegeBuildState) -> void:
	var seed_v: int = int(st.plan["seed"])
	var bstyle: int = int(st.plan.get("banner_style", 0))
	var use_pad: bool = bool(st.plan.get("include_pad", true))

	if use_pad:
		st.fill_ground_pad(&"grass")
		# Rutted cobble-and-earth siege approach road leading +Z toward gatehouse
		st.paint_path(24, 6, 80, 98, &"dirt")
		st.paint_path(32, 6, 72, 98, &"cobble")
		# Wicker gabion cover along outer flanks
		for gz: int in [22, 44, 66]:
			_build_gabion_basket(st, 14, 0, gz, 4, 8, &"oak", &"dirt")
			_build_gabion_basket(st, 90, 0, gz, 4, 8, &"oak", &"dirt")
		_scatter_siege_pebbles(st, 6, 98, 6, 16, seed_v + 13)

	var cx := 52
	# 6 Heavy Iron-Rimmed Spoked Siege Wheels (3 pairs at lz=28, 52, 74; left x=32, right x=72; r=7 grounded at y=0..14!)
	for wz: int in [28, 52, 74]:
		_build_spoked_wheel_x(st, 31, 7, wz, 7, &"oak", &"iron")
		_build_spoked_wheel_x(st, 73, 7, wz, 7, &"oak", &"iron")
		# Heavy oak axle beam spanning between left & right wheel hubs (y=6..8)
		st.fill_timber_box(Vector3i(30, 6, wz - 1), Vector3i(74, 8, wz + 1), false, &"doak")
		st.fill_box_g(Vector3i(29, 6, wz - 1), Vector3i(30, 8, wz + 1), &"iron", 0)
		st.fill_box_g(Vector3i(74, 6, wz - 1), Vector3i(75, 8, wz + 1), &"iron", 0)

	# Heavy Lower Chassis Frame & Side Mantlet Planks (lx=34..70, lz=20..80, y=8..13)
	st.fill_timber_box(Vector3i(34, 9, 20), Vector3i(37, 13, 80), false, &"oak")
	st.fill_timber_box(Vector3i(67, 9, 20), Vector3i(70, 13, 80), false, &"oak")
	for cz: int in [22, 40, 62, 78]:
		st.fill_timber_box(Vector3i(35, 9, cz - 1), Vector3i(69, 11, cz + 1), false, &"doak")

	# Heavy Corner & Ribbed Frame Posts Supporting Penthouse Roof (y=12..26)
	for pz: int in [22, 37, 52, 67, 78]:
		st.fill_timber_box(Vector3i(34, 12, pz - 1), Vector3i(37, 25, pz + 1), true, &"doak")
		st.fill_timber_box(Vector3i(67, 12, pz - 1), Vector3i(70, 25, pz + 1), true, &"doak")
		# Diagonal knee braces
		st.line6_g(Vector3i(36, 16, pz), Vector3i(42, 24, pz), &"oak", 0)
		st.line6_g(Vector3i(68, 16, pz), Vector3i(62, 24, pz), &"oak", 0)
	# Heavy Side Plank Shield Skirts protecting ram crew (y=12..24)
	st.fill_timber_box(Vector3i(34, 12, 20), Vector3i(35, 24, 80), false, &"plank")
	st.fill_timber_box(Vector3i(69, 12, 20), Vector3i(70, 24, 80), false, &"plank")
	# Iron strap bands along side shields
	for sy: int in [15, 22]:
		st.fill_box_g(Vector3i(33, sy, 21), Vector3i(33, sy, 79), &"iron", 0)
		st.fill_box_g(Vector3i(71, sy, 21), Vector3i(71, sy, 79), &"iron", 0)

	# Stepped Steep A-Frame Timber Penthouse Roof clad in Plank & Wet Rawhide Fire-Shielding (y=24..46)
	for step in range(0, 21):
		var ry := 24 + step
		var hw := maxi(1, 20 - step)
		var lx0 := cx - hw
		var lx1 := cx + hw
		var z0 := 18
		var z1 := 83
		# Solid timber rafters inside + outer plank & dark rawhide cladding
		for lz in range(z0, z1 + 1):
			var is_rafter := (lz == 22 or lz == 37 or lz == 52 or lz == 67 or lz == 78)
			var is_hide := ((step + lz / 6) % 3 != 0) and (lz > 20 and lz < 81)
			var is_stud := (step % 5 == 0 and posmod(lz, 8) == 0)
			var outer_g: StringName = &"iron" if is_stud else (&"leather" if is_hide else &"plank")
			st.put_g(lx0, ry, lz, outer_g, -1)
			st.put_g(lx1, ry, lz, outer_g, -1)
			if hw >= 2:
				st.put_g(lx0 + 1, ry, lz, &"doak" if is_rafter else &"oak", -1)
				st.put_g(lx1 - 1, ry, lz, &"doak" if is_rafter else &"oak", -1)
			if is_rafter and hw <= 5:
				# Transverse collar beam inside roof ridge for hanging ram chains!
				st.fill_timber_box(Vector3i(lx0 + 1, ry, lz), Vector3i(lx1 - 1, ry, lz), false, &"doak")
	# Heavy Iron-Capped Ridge Beam along top peak (y=44..47, lz=17..85)
	st.fill_timber_box(Vector3i(cx - 1, 44, 17), Vector3i(cx + 1, 46, 85), false, &"doak")
	st.fill_box_g(Vector3i(cx, 47, 17), Vector3i(cx, 47, 85), &"iron", 1)

	# Massive Suspended Oak Battering Ram Beam (cx-3..cx+3, y=15..21, lz=16..91)
	# 3 Heavy Vertical Iron Chain Drops suspending beam cleanly from roof ridge collar beams (6-connected!)
	for chz: int in [37, 52, 67]:
		st.fill_box_g(Vector3i(cx - 2, 21, chz), Vector3i(cx - 2, 41, chz), &"steel", 0)
		st.fill_box_g(Vector3i(cx + 2, 21, chz), Vector3i(cx + 2, 41, chz), &"steel", 0)
		# Iron chain collar wrapping the ram log
		st.fill_box_g(Vector3i(cx - 3, 15, chz - 1), Vector3i(cx + 3, 21, chz + 1), &"iron", 0)
	# Heavy Rounded Oak Tree-Trunk Ram Log (lz=16..84)
	for lz in range(16, 85):
		for dy in range(-3, 4):
			for dx in range(-3, 4):
				if dx * dx + dy * dy <= 10:
					var is_band := (lz == 24 or lz == 80)
					st.put_g(cx + dx, 18 + dy, lz, &"iron" if is_band else &"trunk", -1)
	# Sculpted Cast-Iron Ram's Head Cap projecting out front gable (+Z, lz=84..94)
	for lz in range(84, 93):
		var rad := 11 if lz < 89 else (7 if lz < 92 else 4)
		for dy in range(-3, 4):
			for dx in range(-3, 4):
				if dx * dx + dy * dy <= rad:
					st.put_g(cx + dx, 18 + dy, lz, &"steel" if lz >= 89 else &"iron", 0 if lz < 90 else 1)
	# Twin Curled Brass-and-Iron Ram Horns flanking the ram's head!
	for side_s: int in [-1, 1]:
		st.line6_g(Vector3i(cx + side_s * 3, 20, 87), Vector3i(cx + side_s * 6, 22, 85), &"brass", 1)
		st.line6_g(Vector3i(cx + side_s * 6, 22, 85), Vector3i(cx + side_s * 6, 18, 83), &"brass", 0)
		st.line6_g(Vector3i(cx + side_s * 6, 18, 83), Vector3i(cx + side_s * 4, 17, 84), &"iron", 1)

	# Hanging Front Iron Lantern under front ridge peak (6-connected down from ridge beam at lz=84!)
	st.fill_box_g(Vector3i(cx, 37, 84), Vector3i(cx, 44, 84), &"iron", 0)
	st.fill_box_g(Vector3i(cx - 1, 34, 83), Vector3i(cx + 1, 37, 85), &"iron", 0)
	st.put_g(cx, 35, 84, &"lamp", 0)
	st.put_g(cx, 36, 84, &"lamp", 0)
	st.add_light(Vector3(st.wp(cx, 35, 86)), &"LAMP", 1.8, 7.0)

	# Asymmetric Rear-East Heraldic Siege Pennant & West Water-Dousing Cask (for fire suppression!)
	_build_heraldic_standard(st, 69, 13, 21, 46, bstyle)
	_build_pitch_barrel(st, 22, 0, 36, 3, 7, false)
	# Crew push handles projecting on east flank
	for pz: int in [34, 58]:
		st.fill_timber_box(Vector3i(70, 12, pz), Vector3i(77, 13, pz + 1), false, &"oak")

	st.door_world_pos = st.wp(cx, 0, 96)
	st.door_facing = Vector3i(0, 0, 1)
	st.anchors[&"engine_center"] = st.wp(cx, 20, 52)
	st.anchors[&"ram_head"] = st.wp(cx, 18, 92)
	st.anchors[&"roof_center"] = st.wp(cx, 38, 54)
	st.anchors[&"rear_entry"] = st.wp(cx, 0, 14)


# ===================================================================== 3. siege_assault_tower

static func _build_siege_assault_tower(st: _SiegeBuildState) -> void:
	var seed_v: int = int(st.plan["seed"])
	var bstyle: int = int(st.plan.get("banner_style", 2))
	var use_pad: bool = bool(st.plan.get("include_pad", true))

	if use_pad:
		st.fill_ground_pad(&"grass")
		st.paint_path(18, 6, 86, 98, &"dirt")
		# Corduroy timber plank roller track laid along siege approach (+Z)
		for tz in range(8, 96, 4):
			st.fill_timber_box(Vector3i(24, -1, tz), Vector3i(80, -1, tz + 2), false, &"oak")
		# Sharpened defensive siege stakes flanking outer track edges
		for sz: int in [18, 36, 54, 72]:
			st.line6_g(Vector3i(12, 0, sz), Vector3i(12, 9, sz + 4), &"oak", 0)
			st.line6_g(Vector3i(92, 0, sz), Vector3i(92, 9, sz + 4), &"oak", 0)
		_scatter_siege_pebbles(st, 6, 98, 6, 14, seed_v + 29)

	var cx := 52
	# 4 Heavy Iron-Banded Solid Timber Siege Rollers grounded at y=0..12 (left x=29, right x=75; z=30 & 70)
	for wz: int in [30, 70]:
		_build_spoked_wheel_x(st, 28, 6, wz, 6, &"doak", &"iron")
		_build_spoked_wheel_x(st, 76, 6, wz, 6, &"doak", &"iron")
		st.fill_timber_box(Vector3i(27, 5, wz - 1), Vector3i(77, 7, wz + 1), false, &"doak")

	# Heavy Square Wheeled Belfry Chassis Base (lx=28..76, lz=24..76, y=7..11)
	st.fill_timber_box(Vector3i(28, 7, 24), Vector3i(76, 10, 76), false, &"doak")
	st.fill_box_g(Vector3i(30, 10, 26), Vector3i(74, 10, 74), &"plank", -1)

	# 2-Tier Tapered Timber Belfry Tower (Ground deck y=10 -> Mid archery deck y=38 -> Upper assault deck y=66 -> Roof y=96!)
	var y_bot := 10
	var y_mid := 38
	var y_top := 66
	var y_roof := 88

	# Slightly tapered corner posts (bottom half-width=22 -> top half-width=18)
	for y in range(y_bot, y_roof + 1):
		var t_in := (y - y_bot) / 22  # 0..3 voxel inward taper
		var x0 := 30 + t_in
		var x1 := 74 - t_in
		var z0 := 26 + t_in
		var z1 := 74 - t_in
		# Four massive corner oak columns (3x3)
		for c_pair: Array in [[x0, z0], [x1 - 2, z0], [x0, z1 - 2], [x1 - 2, z1 - 2]]:
			st.fill_timber_box(Vector3i(c_pair[0], y, c_pair[1]), Vector3i(c_pair[0] + 2, y, c_pair[1] + 2), true, &"doak")
		# Horizontal belt stringers at floor levels & mid-tier ribs
		var is_belt := (y == y_bot + 1 or y == y_mid or y == y_mid - 1 or y == y_top or y == y_top - 1 or y == y_roof)
		# Front (+Z) Wet-Hide & Iron-Studded Shield Wall (leaves wide assault portal at y=y_top+1..y_roof-2 for drawbridge!)
		for lx in range(x0 + 2, x1 - 1):
			var in_bridge_portal := (y >= y_top + 1 and y <= y_roof - 2 and lx >= cx - 10 and lx <= cx + 10)
			var is_arrow_slit := ((y >= y_mid + 8 and y <= y_mid + 18) and (lx == cx - 8 or lx == cx + 8))
			if not in_bridge_portal and not is_arrow_slit:
				var hide_patch := ((y + lx / 5) % 4 != 0)
				var stud := (y % 7 == 0 and lx % 6 == 0)
				st.put_g(lx, y, z1, &"iron" if stud else (&"leather" if hide_patch else &"plank"), -1)
				st.put_g(lx, y, z1 - 1, &"oak" if is_belt else &"plank", -1)
		# Left & Right Side Plank Walls with external X-brace beams & archery loopholes
		for lz in range(z0 + 2, z1 - 1):
			var side_slit := (y >= y_mid + 10 and y <= y_mid + 18 and absi(lz - 50) <= 1)
			if not side_slit:
				var g_side: StringName = &"doak" if is_belt else &"plank"
				st.put_g(x0, y, lz, g_side, -1)
				st.put_g(x1, y, lz, g_side, -1)
		# Rear (-Z) Open-Frame Boarding Side (low railing + open entry arch on ground, partial screen above)
		if is_belt or (y >= y_mid + 1 and y <= y_mid + 7) or (y >= y_top + 1 and y <= y_top + 8):
			for lx in range(x0 + 2, x1 - 1):
				st.put_g(lx, y, z0, &"doak" if is_belt else &"oak", -1)

	# External Diagonal X-Bracing Beams on West & East Tower Flanks (6-connected!)
	for tier_y: int in [11, 39]:
		var t_in := (tier_y - y_bot) / 22
		var xl := 29 + t_in
		var xr := 75 - t_in
		st.line6_g(Vector3i(xl, tier_y, 28 + t_in), Vector3i(xl, tier_y + 25, 72 - t_in), &"doak", 0)
		st.line6_g(Vector3i(xl, tier_y, 72 - t_in), Vector3i(xl, tier_y + 25, 28 + t_in), &"doak", 0)
		st.line6_g(Vector3i(xr, tier_y, 28 + t_in), Vector3i(xr, tier_y + 25, 72 - t_in), &"doak", 0)
		st.line6_g(Vector3i(xr, tier_y, 72 - t_in), Vector3i(xr, tier_y + 25, 28 + t_in), &"doak", 0)

	# Mid Archery Gallery Deck (y=38) & Upper Assault Platform Deck (y=66) — with clean ladder hatch openings!
	st.fill_box_g(Vector3i(33, y_mid - 1, 29), Vector3i(71, y_mid, 71), &"plank", -1)
	# Ladder hatch at lx=40..48, lz=32..38
	st.clear_box(Vector3i(40, y_mid - 1, 32), Vector3i(48, y_mid, 38))
	st.fill_box_g(Vector3i(34, y_top - 1, 30), Vector3i(70, y_top, 70), &"plank", -1)
	st.clear_box(Vector3i(56, y_top - 1, 32), Vector3i(64, y_top, 38))

	# Continuous 6-Connected Interior Wooden Climbing Ladders (Ground -> Mid -> Top!)
	# Tier 1 Ladder (west rear, lx=42..47, lz=34, y=10..42)
	st.fill_timber_box(Vector3i(42, y_bot, 34), Vector3i(42, y_mid + 4, 34), true, &"oak")
	st.fill_timber_box(Vector3i(47, y_bot, 34), Vector3i(47, y_mid + 4, 34), true, &"oak")
	for ry in range(y_bot + 2, y_mid + 3, 4):
		st.fill_timber_box(Vector3i(42, ry, 34), Vector3i(47, ry, 34), false, &"plank")
	# Tier 2 Ladder (east rear, lx=58..63, lz=34, y=38..70)
	st.fill_timber_box(Vector3i(58, y_mid, 34), Vector3i(58, y_top + 4, 34), true, &"oak")
	st.fill_timber_box(Vector3i(63, y_mid, 34), Vector3i(63, y_top + 4, 34), true, &"oak")
	for ry in range(y_mid + 2, y_top + 3, 4):
		st.fill_timber_box(Vector3i(58, ry, 34), Vector3i(63, ry, 34), false, &"plank")

	# Crenellated Upper Timber Parapet & Pitched Shingle Rain-Hood Roof (y=88..102)
	for step in range(0, 12):
		var ry := y_roof + step
		var x0 := 31 + step
		var x1 := 73 - step
		if x0 > x1:
			break
		st.fill_box_g(Vector3i(x0, ry, 28), Vector3i(x1, ry, 72), &"shingle" if step % 2 == 0 else &"doak", -1)
	# Twin Forward Crane Outrigger Horns projecting over front face (y=88..91, lz=70..83)
	for hx: int in [cx - 10, cx + 10]:
		st.fill_timber_box(Vector3i(hx - 1, y_roof - 1, 68), Vector3i(hx + 1, y_roof + 1, 82), false, &"doak")
		st.fill_box_g(Vector3i(hx - 1, y_roof - 2, 81), Vector3i(hx + 1, y_roof, 83), &"iron", 0)

	# Hinged Drop-Bridge Drawplate poised at front assault portal (+Z, angled dramatically forward!)
	# Hinged at (cx-10..cx+10, y_top, z=71) extending up-and-out to (y=y_top+20, z=84)
	for step in range(0, 20):
		var by := y_top + step
		var bz := 71 + (step * 12) / 19
		st.fill_timber_box(Vector3i(cx - 10, by, bz), Vector3i(cx + 10, by, bz + 1), false, &"plank")
		# Ensure strict 6-connectivity step-to-step when bz advances
		if step > 0:
			var prev_bz := 71 + ((step - 1) * 12) / 19
			if bz != prev_bz:
				st.fill_timber_box(Vector3i(cx - 10, by, prev_bz), Vector3i(cx + 10, by, bz), false, &"oak")
		if step == 0 or step == 9 or step == 19:
			st.fill_box_g(Vector3i(cx - 10, by, bz + 1), Vector3i(cx + 10, by, bz + 1), &"iron", 0)
	# Iron boarding grappling spikes along top lip of drawplate
	for spx in range(cx - 8, cx + 9, 4):
		st.fill_box_g(Vector3i(spx, y_top + 20, 83), Vector3i(spx, y_top + 22, 85), &"steel", 1)
	# Heavy Taut Drop-Bridge Hoist Chains connecting crane horns cleanly to drawplate top corners!
	st.line6_g(Vector3i(cx - 10, y_roof - 1, 82), Vector3i(cx - 10, y_top + 18, 82), &"steel", 0)
	st.line6_g(Vector3i(cx + 10, y_roof - 1, 82), Vector3i(cx + 10, y_top + 18, 82), &"steel", 0)

	# Asymmetric East-Side Hoist Winch Box + Twin Heraldic Roof Pennants + Fighting Deck Braziers!
	st.fill_timber_box(Vector3i(74, y_bot, 44), Vector3i(82, y_bot + 10, 56), false, &"oak")
	_build_spoked_wheel_x(st, 83, y_bot + 5, 50, 5, &"oak", &"iron")
	_build_heraldic_standard(st, 34, y_roof + 2, 31, 16, bstyle)
	_build_heraldic_standard(st, 70, y_roof + 2, 69, 16, (bstyle + 1) % 4)
	# Warm glowing braziers on mid & top fighting decks (visible through loopholes & twilight!)
	_build_iron_brazier(st, cx - 12, y_top + 1, 62, 7)
	_build_iron_brazier(st, cx + 12, y_top + 1, 62, 7)
	st.add_light(Vector3(st.wp(cx - 12, y_top + 9, 64)), &"FIRE", 2.4, 8.5)
	st.add_light(Vector3(st.wp(cx + 12, y_top + 9, 64)), &"FIRE", 2.4, 8.5)

	st.door_world_pos = st.wp(cx, 0, 96)
	st.door_facing = Vector3i(0, 0, 1)
	st.anchors[&"engine_center"] = st.wp(cx, 48, 50)
	st.anchors[&"drawplate_hinge"] = st.wp(cx, y_top, 72)
	st.anchors[&"upper_deck"] = st.wp(cx, y_top + 1, 52)
	st.anchors[&"mid_gallery"] = st.wp(cx, y_mid + 1, 52)
	st.anchors[&"ladder_foot"] = st.wp(44, y_bot + 1, 34)


# ===================================================================== 4. flaming_pitch_cauldron

static func _build_flaming_pitch_cauldron(st: _SiegeBuildState) -> void:
	var seed_v: int = int(st.plan["seed"])
	var bstyle: int = int(st.plan.get("banner_style", 2))
	var use_pad: bool = bool(st.plan.get("include_pad", true))

	if use_pad:
		st.fill_ground_pad(&"grass")
		st.paint_path(8, 8, 88, 88, &"cobble")
		_scatter_siege_pebbles(st, 6, 90, 76, 90, seed_v + 41)

	var cx := 48
	var deck_y := 26

	# Defensive Coursed-Ashlar Castle Parapet Bastion Section (lx=10..86, lz=26..72, wall-walk deck y=deck_y!)
	for y in range(-4 if use_pad else 0, deck_y):
		for lz in range(26, 73):
			for lx in range(10, 87):
				st.put_w(st.wp(lx, y, lz), Masonry.ashlar(st.pal, st.origin.x + lx, st.origin.y + y, st.origin.z + lz, &"ashlar"))
	# Cobbled wall-walk deck top at y = deck_y - 1
	st.fill_box_g(Vector3i(12, deck_y - 1, 28), Vector3i(84, deck_y - 1, 70), &"cobble", -1)

	# Rear Stone Access Stair climbing along north cheek (lx=60..84, lz=14..26, y=0..deck_y-1)
	for step in range(0, 13):
		var sy := step * 2
		var sx0 := 58 + step * 2
		if sx0 > 84:
			break
		st.fill_box_g(Vector3i(sx0, 0, 15), Vector3i(84, mini(deck_y - 1, sy + 1), 26), &"ashlar", -1)

	# Projecting Machicolation Stone Corbels & Battlement Merlons across south (+Z) crest (lz=70..77)
	for cx_corb in range(14, 83, 8):
		# Stepped stone corbel brackets supporting parapet overhang
		st.fill_box_g(Vector3i(cx_corb - 1, deck_y - 7, 73), Vector3i(cx_corb + 1, deck_y - 1, 74), &"stone", -1)
		st.fill_box_g(Vector3i(cx_corb - 1, deck_y - 4, 75), Vector3i(cx_corb + 1, deck_y - 1, 76), &"ashlar", -1)
	# Parapet breastwork with central Machicolation Pouring Embrasure open at lx=cx-6..cx+6!
	for lx in range(10, 87):
		var in_embrasure := absi(lx - cx) <= 6
		var is_merlon := (not in_embrasure) and (posmod(lx - 10, 14) < 9)
		var ph := 4 if in_embrasure else (15 if is_merlon else 9)
		for y in range(deck_y, deck_y + ph):
			for lz in range(71, 77):
				if in_embrasure and lz >= 73 and y >= deck_y + 1:
					continue  # Open vertical murder-hole pouring slot!
				st.put_w(st.wp(lx, y, lz), Masonry.ashlar(st.pal, st.origin.x + lx, st.origin.y + y, st.origin.z + lz, &"ashlar"))
	# Low rear safety wall on west-north side
	st.fill_box_g(Vector3i(10, deck_y, 26), Vector3i(54, deck_y + 6, 28), &"ashlar", -1)

	# Brick Masonry Furnace Hearth built solidly atop wall-walk deck (lx=38..58, lz=42..60, y=deck_y..deck_y+11)
	for y in range(deck_y, deck_y + 12):
		for lz in range(42, 61):
			for lx in range(38, 59):
				var in_firebox := (y >= deck_y + 1 and y <= deck_y + 8 and absi(lx - cx) <= 5 and lz >= 42 and lz <= 54)
				var is_mouth := (y >= deck_y + 1 and y <= deck_y + 7 and absi(lx - cx) <= 4 and lz <= 46)
				if is_mouth or (in_firebox and y >= deck_y + 3):
					continue
				if in_firebox and y <= deck_y + 2:
					# Glowing white-orange banked coal bed inside firebox!
					st.put_g(lx, y, lz, &"hot" if (lx + lz + y) % 2 == 0 else &"ember", -1)
				else:
					st.put_w(st.wp(lx, y, lz), Masonry.brick(st.pal, st.origin.x + lx, st.origin.y + y, st.origin.z + lz, &"brick"))
	# Glowing coal apron lip & iron grate bars in front of firebox mouth
	st.fill_box_g(Vector3i(cx - 4, deck_y, 40), Vector3i(cx + 4, deck_y + 1, 43), &"char", 0)
	st.fill_box_g(Vector3i(cx - 2, deck_y + 1, 42), Vector3i(cx + 2, deck_y + 2, 46), &"hot", 1)
	st.add_light(Vector3(st.wp(cx, deck_y + 4, 41)), &"FIRE", 2.3, 8.0)

	# Asymmetric West-Cheek Brick Chimney Stack rising cleanly above furnace (lx=34..40, lz=47..55, y=deck_y..deck_y+30)
	for y in range(deck_y, deck_y + 30):
		for lz in range(47, 56):
			for lx in range(34, 41):
				var hollow := (y >= deck_y + 14 and lx >= 36 and lx <= 38 and lz >= 49 and lz <= 53)
				if not hollow:
					st.put_w(st.wp(lx, y, lz), Masonry.brick(st.pal, st.origin.x + lx, st.origin.y + y, st.origin.z + lz, &"brick"))
	st.fill_box_g(Vector3i(33, deck_y + 29, 46), Vector3i(41, deck_y + 30, 56), &"stone", 0)
	st.fill_box_g(Vector3i(35, deck_y + 28, 48), Vector3i(39, deck_y + 30, 54), &"char", 0)

	# Massive Riveted Cast-Iron Pitch Cauldron seated over furnace (center cx=48, cz=52, r=8, y=deck_y+10..deck_y+23!)
	var caul_y0 := deck_y + 10
	var caul_y1 := deck_y + 23
	for y in range(caul_y0, caul_y1 + 1):
		var dy := y - caul_y0
		var r := 6.5 if dy <= 1 else (8.4 if dy <= 9 else (7.8 if dy <= 11 else 8.8))
		var inner_r := r - 1.6
		for dz in range(-9, 10):
			for dx in range(-9, 10):
				var d := Vector2(float(dx), float(dz)).length()
				if d <= r:
					if dy == 0 or d >= inner_r:
						var is_rivet := (dy == 5 or dy == 12) and (posmod(dx + dz, 3) == 0)
						st.put_g(cx + dx, y, 52 + dz, &"steel" if is_rivet else &"iron", 1 if is_rivet else 0)
					elif dy <= 10:
						# Bubbling molten dark tar & seething incandescent boiling-pitch surface!
						if dy == 10:
							var boil := VoxelVolume.hash3(cx + dx, y, 52 + dz)
							if boil > 0.62:
								st.put_g(cx + dx, y, 52 + dz, &"hot", 2 if boil > 0.82 else 1)
							elif boil > 0.38:
								st.put_g(cx + dx, y, 52 + dz, &"ember", 0)
							else:
								st.put_g(cx + dx, y, 52 + dz, &"pitch", 0)
						else:
							st.put_g(cx + dx, y, 52 + dz, &"pitch", 1)
	# Rising glowing flame tongues & pitch glare above cauldron rim (6-connected to pitch surface!)
	st.fill_box_g(Vector3i(cx - 2, caul_y0 + 11, 51), Vector3i(cx + 2, caul_y0 + 12, 53), &"hot", 1)
	st.fill_box_g(Vector3i(cx - 1, caul_y0 + 13, 52), Vector3i(cx + 1, caul_y0 + 14, 52), &"hot", 2)
	st.add_light(Vector3(st.wp(cx, caul_y1 + 4, 54)), &"FIRE", 3.2, 10.5)

	# Heavy Iron Pouring Spout / Chute extending cleanly from cauldron forward over machicolation slot (lz=59..76!)
	for step in range(0, 18):
		var pz := 59 + step
		var py := caul_y0 + 9 - (step * 7) / 17
		# U-shaped iron trough floor & sidewalls (6-connected step-to-step!)
		st.fill_box_g(Vector3i(cx - 2, py, pz), Vector3i(cx + 2, py, pz), &"iron", 0)
		st.fill_box_g(Vector3i(cx - 2, py + 1, pz), Vector3i(cx - 2, py + 2, pz), &"steel", 0)
		st.fill_box_g(Vector3i(cx + 2, py + 1, pz), Vector3i(cx + 2, py + 2, pz), &"steel", 0)
		# Streaming incandescent boiling pitch flowing down the chute!
		st.fill_box_g(Vector3i(cx - 1, py + 1, pz), Vector3i(cx + 1, py + 1, pz), &"hot" if step % 2 == 0 else &"ember", 1)
		if step > 0:
			var prev_py := caul_y0 + 9 - ((step - 1) * 7) / 17
			if py != prev_py:
				st.fill_box_g(Vector3i(cx - 2, py, pz - 1), Vector3i(cx + 2, prev_py, pz - 1), &"iron", 0)
	# Twin iron support braces beneath pouring chute down to parapet sill
	st.line6_g(Vector3i(cx - 2, deck_y + 3, 72), Vector3i(cx - 2, caul_y0 + 4, 67), &"iron", 0)
	st.line6_g(Vector3i(cx + 2, deck_y + 3, 72), Vector3i(cx + 2, caul_y0 + 4, 67), &"iron", 0)

	# East-Side Iron Tilt-Lever Crank & Ratchet Frame (lx=57..66, lz=51..54)
	st.fill_box_g(Vector3i(58, deck_y, 51), Vector3i(60, caul_y0 + 10, 53), &"iron", 0)
	st.line6_g(Vector3i(56, caul_y0 + 9, 52), Vector3i(66, caul_y0 + 15, 52), &"steel", 1)
	st.fill_box_g(Vector3i(65, caul_y0 + 14, 51), Vector3i(67, caul_y0 + 16, 53), &"brass", 1)

	# Defensive Wall-Walk Supplies: Banded Oak Pitch Barrels (west), Split Firewood Stack (east), Signal Brazier & Banner!
	_build_pitch_barrel(st, 22, deck_y, 54, 4, 9, true)
	_build_pitch_barrel(st, 22, deck_y, 64, 4, 9, false)
	_build_pitch_barrel(st, 30, deck_y, 62, 3, 8, true)
	# Long iron dipping ladle resting cleanly in open west pitch cask!
	st.line6_g(Vector3i(22, deck_y + 8, 54), Vector3i(28, deck_y + 15, 50), &"iron", 1)
	# Split firewood stack & kindling on east deck (lx=68..80, lz=42..54)
	for wy in range(deck_y, deck_y + 6):
		var inset := (wy - deck_y) / 2
		st.fill_timber_box(Vector3i(68 + inset, wy, 44), Vector3i(80 - inset, wy, 53), false, &"bark" if wy % 2 == 0 else &"oak")
	# Flaming Signal Brazier on east parapet merlon (lx=70 is dead-center of merlon lx=66..74!) & Defender Banner on west merlon (lx=16)!
	_build_iron_brazier(st, 70, deck_y + 15, 73, 8)
	st.add_light(Vector3(st.wp(70, deck_y + 25, 73)), &"FIRE", 2.1, 8.0)
	_build_heraldic_standard(st, 16, deck_y + 15, 73, 26, bstyle)

	st.door_world_pos = st.wp(cx, 0, 86)
	st.door_facing = Vector3i(0, 0, 1)
	st.anchors[&"engine_center"] = st.wp(cx, deck_y + 14, 52)
	st.anchors[&"cauldron_rim"] = st.wp(cx, caul_y1, 52)
	st.anchors[&"pouring_spout"] = st.wp(cx, deck_y + 12, 76)
	st.anchors[&"firebox"] = st.wp(cx, deck_y + 3, 44)
	st.anchors[&"pitch_barrels"] = st.wp(22, deck_y + 4, 58)


# ===================================================================== Shared Medieval Siege Prop Primitives

static func _build_spoked_wheel_x(st: _SiegeBuildState, wx: int, cy: int, cz: int, rad: int, wood_g: StringName, iron_g: StringName) -> void:
	# 2-voxel wide iron-rimmed spoked wheel aligned along YZ plane at wx..wx+1, 100% 6-connected & grounded at cy - rad == 0!
	for dz in range(-rad, rad + 1):
		for dy in range(-rad, rad + 1):
			var d := Vector2(float(dz), float(dy)).length()
			if d <= float(rad) + 0.25 and d >= float(rad) - 1.65:
				var g := iron_g if d >= float(rad) - 0.65 else wood_g
				st.put_g(wx, cy + dy, cz + dz, g, 0)
				st.put_g(wx + 1, cy + dy, cz + dz, g, 1)
			elif d <= 2.25:
				st.put_g(wx, cy + dy, cz + dz, iron_g if d <= 1.2 else wood_g, 0)
				st.put_g(wx + 1, cy + dy, cz + dz, iron_g if d <= 1.2 else wood_g, 1)
			elif absi(dz) == 0 or absi(dy) == 0 or absi(absi(dz) - absi(dy)) <= 1:
				if d < float(rad) - 0.5:
					st.put_g(wx, cy + dy, cz + dz, wood_g, 1)
					st.put_g(wx + 1, cy + dy, cz + dz, wood_g, 0)


static func _build_boulder(st: _SiegeBuildState, cx: int, cy: int, cz: int, rad: int, stone_g: StringName) -> void:
	var r2 := rad * rad + 2
	for dy in range(-rad, rad + 1):
		for dz in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				if dx * dx + dy * dy + dz * dz <= r2:
					st.put_g(cx + dx, cy + dy, cz + dz, stone_g, -1)


static func _build_gabion_basket(st: _SiegeBuildState, cx: int, fy: int, cz: int, rad: int, hgt: int, wood_g: StringName, fill_g: StringName) -> void:
	for dy in range(0, hgt):
		for dz in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				var d := Vector2(float(dx), float(dz)).length()
				if d <= float(rad) + 0.15:
					if d >= float(rad) - 1.1:
						st.put_g(cx + dx, fy + dy, cz + dz, wood_g, posmod(dx + dz + dy, 2))
					elif dy < hgt - 1:
						st.put_g(cx + dx, fy + dy, cz + dz, fill_g, -1)


static func _build_pitch_barrel(st: _SiegeBuildState, cx: int, fy: int, cz: int, rad: int, hgt: int, open_pitch: bool) -> void:
	for dy in range(0, hgt):
		var is_hoop := (dy == 1 or dy == hgt - 2)
		var r := float(rad) - (0.35 if (dy == 0 or dy == hgt - 1) else 0.0)
		for dz in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				var d := Vector2(float(dx), float(dz)).length()
				if d <= r + 0.15:
					if open_pitch and dy == hgt - 1 and d < r - 0.8:
						st.put_g(cx + dx, fy + dy, cz + dz, &"pitch", posmod(dx + dz, 2))
					else:
						st.put_g(cx + dx, fy + dy, cz + dz, &"iron" if is_hoop else &"oak", posmod(dx + dz, 2))


static func _build_iron_brazier(st: _SiegeBuildState, cx: int, fy: int, cz: int, hgt: int) -> void:
	# Grounded tripod/pedestal iron fire basket glowing with embers!
	st.fill_box_g(Vector3i(cx - 2, fy, cz - 2), Vector3i(cx + 2, fy + 1, cz + 2), &"iron", 0)
	st.fill_box_g(Vector3i(cx - 1, fy + 1, cz - 1), Vector3i(cx + 1, fy + hgt - 3, cz + 1), &"iron", 0)
	var by := fy + hgt - 3
	st.fill_box_g(Vector3i(cx - 3, by, cz - 3), Vector3i(cx + 3, by + 1, cz + 3), &"iron", 0)
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			if absi(dx) == 3 or absi(dz) == 3:
				if posmod(dx + dz, 2) == 0:
					st.put_g(cx + dx, by + 2, cz + dz, &"steel", 0)
					st.put_g(cx + dx, by + 3, cz + dz, &"iron", 1)
			else:
				st.put_g(cx + dx, by + 2, cz + dz, &"ember" if (dx + dz) % 2 == 0 else &"hot", 0)
	st.fill_box_g(Vector3i(cx - 1, by + 3, cz - 1), Vector3i(cx + 1, by + 4, cz + 1), &"hot", 1)
	st.put_g(cx, by + 5, cz, &"hot", 2)


static func _build_heraldic_standard(st: _SiegeBuildState, px: int, fy: int, pz: int, hgt: int, bstyle: int) -> void:
	st.fill_timber_box(Vector3i(px, fy, pz), Vector3i(px + 1, fy + hgt, pz + 1), true, &"doak")
	st.fill_box_g(Vector3i(px, fy + hgt + 1, pz), Vector3i(px + 1, fy + hgt + 3, pz + 1), &"gold", 1)
	# Crossbar & wind-fluttering tapered war-pennant (6-connected cleanly to mast!)
	var top_y := fy + hgt - 2
	var b_idx := clampi(bstyle, 0, 3)
	for dx in range(1, 13):
		var drop := dx / 4
		var b_h := maxi(3, 10 - dx / 2)
		for dy in range(0, b_h):
			var py := top_y - drop - dy
			var is_trim := (dy == 0 or dy == b_h - 1 or (dx == 5 and dy == b_h / 2))
			st.put_g(px + 1 + dx, py, pz, &"gold" if is_trim else &"banner", 1 if is_trim else b_idx)


static func _scatter_siege_pebbles(st: _SiegeBuildState, x0: int, x1: int, z0: int, z1: int, seed_v: int) -> void:
	for k in 16:
		var lx := x0 + posmod(int(VoxelVolume.hash3(seed_v, k * 19 + 3, 17) * 997.0), maxi(1, x1 - x0))
		var lz := z0 + posmod(int(VoxelVolume.hash3(seed_v, k * 23 + 7, 31) * 991.0), maxi(1, z1 - z0))
		if st.vol.get_voxel(st.origin.x + lx, st.origin.y, st.origin.z + lz) == 0:
			st.put_g(lx, 0, lz, &"rubble" if k % 2 == 0 else &"pebble", -1)


# ===================================================================== 6-Connectivity & Verification Helpers

## Counts floating above-ground solid voxels (strictly NOT 6-connected to grounded pad y <= ground_y).
static func count_floating_voxels(vol: VoxelVolume, origin: Vector3i, lot: Vector3i, pad_depth: int, ground_y: int) -> Dictionary:
	var sz := vol.get_size()
	var data := vol.get_data()
	var x0 := clampi(origin.x, 0, sz.x)
	var x1 := clampi(origin.x + lot.x, 0, sz.x)
	var y0 := clampi(origin.y - pad_depth, 0, sz.y)
	var y1 := clampi(origin.y + lot.y, 0, sz.y)
	var z0 := clampi(origin.z, 0, sz.z)
	var z1 := clampi(origin.z + lot.z, 0, sz.z)
	var lx := x1 - x0
	var ly := y1 - y0
	var lz := z1 - z0
	if lx <= 0 or ly <= 0 or lz <= 0:
		return {"total": 0, "grounded": 0, "floating": 0}
	var n := lx * ly * lz
	var stride_z := lx
	var stride_y := lx * lz

	var is_s := PackedByteArray()
	is_s.resize(n)
	is_s.fill(0)
	var visited := PackedByteArray()
	visited.resize(n)
	visited.fill(0)
	var q := PackedInt32Array()
	q.resize(n)
	var q_tail := 0
	var total := 0

	for y in range(y0, y1):
		var vy := y * sz.z
		var ly_off := (y - y0) * stride_y
		var grounded := y <= ground_y
		for z in range(z0, z1):
			var row_v := sz.x * (z + vy)
			var lz_off := ly_off + (z - z0) * stride_z
			for x in range(x0, x1):
				if data[x + row_v] != 0:
					var idx := lz_off + (x - x0)
					is_s[idx] = 1
					total += 1
					if grounded:
						visited[idx] = 1
						q[q_tail] = idx
						q_tail += 1

	var head := 0
	while head < q_tail:
		var idx := q[head]
		head += 1
		var rem := idx % stride_y
		var cy := idx / stride_y
		var cz := rem / stride_z
		var cx := rem % stride_z
		if cx > 0 and visited[idx - 1] == 0 and is_s[idx - 1] == 1:
			visited[idx - 1] = 1; q[q_tail] = idx - 1; q_tail += 1
		if cx + 1 < lx and visited[idx + 1] == 0 and is_s[idx + 1] == 1:
			visited[idx + 1] = 1; q[q_tail] = idx + 1; q_tail += 1
		if cz > 0 and visited[idx - stride_z] == 0 and is_s[idx - stride_z] == 1:
			visited[idx - stride_z] = 1; q[q_tail] = idx - stride_z; q_tail += 1
		if cz + 1 < lz and visited[idx + stride_z] == 0 and is_s[idx + stride_z] == 1:
			visited[idx + stride_z] = 1; q[q_tail] = idx + stride_z; q_tail += 1
		if cy > 0 and visited[idx - stride_y] == 0 and is_s[idx - stride_y] == 1:
			visited[idx - stride_y] = 1; q[q_tail] = idx - stride_y; q_tail += 1
		if cy + 1 < ly and visited[idx + stride_y] == 0 and is_s[idx + stride_y] == 1:
			visited[idx + stride_y] = 1; q[q_tail] = idx + stride_y; q_tail += 1

	return {"total": total, "grounded": q_tail, "floating": total - q_tail}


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
		dst: VoxelVolume, d_origin: Vector3i, dest_lot: Vector3i, facing: Vector3i, res: Dictionary, include_pad: bool) -> Dictionary:
	var sdata := src.get_data()
	var ssz := src.get_size()
	var dsz := dst.get_size()
	var ssx := ssz.x
	var sszz := ssz.z

	var y_start := -GROUND_PAD_DEPTH if include_pad else 0
	var y_end := mini(canon_lot.y, dest_lot.y)
	for ly in range(y_start, y_end):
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
		"engine_id": String(res["engine_id"]),
		"biome": String(res["biome"]),
		"facing": [res["door_facing"].x, res["door_facing"].y, res["door_facing"].z],
		"door": [res["door_world_pos"].x, res["door_world_pos"].y, res["door_world_pos"].z],
	}
	ctx.update(RealmRng.canonical_json(meta).to_utf8_buffer())
	return ctx.finish().hex_encode()


# ===================================================================== Internal Build State

class _SiegeBuildState:
	var vol: VoxelVolume
	var pal: VoxelPalette
	var prof: Dictionary
	var plan: Dictionary
	var origin: Vector3i
	var lot: Vector3i
	var mats: Dictionary

	var door_world_pos: Vector3i
	var door_facing := Vector3i(0, 0, 1)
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
		door_world_pos = o + Vector3i(ls.x / 2, 0, ls.z - 8)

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

	func clear_box(a: Vector3i, b: Vector3i) -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					put_w(wp(x, y, z), 0)

	func fill_box_g(a: Vector3i, b: Vector3i, group: StringName, idx := -1) -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					put_g(x, y, z, group, idx)

	func fill_timber_box(a: Vector3i, b: Vector3i, vertical: bool, group := &"") -> void:
		var g: StringName = group if (group != &"" and pal.groups.has(group)) else mats.timber
		if not pal.groups.has(g):
			g = &"wood"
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

	func thick_line6_g(a: Vector3i, b: Vector3i, half_ext: Vector3i, group: StringName, idx := -1) -> void:
		var cur := a
		var steps := absi(b.x - a.x) + absi(b.y - a.y) + absi(b.z - a.z)
		fill_box_g(cur - half_ext, cur + half_ext, group, idx)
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
				fill_box_g(cur - half_ext, cur + half_ext, group, idx)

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

	func paint_path(x0: int, z0: int, x1: int, z1: int, group := &"path") -> void:
		var pg: StringName = group if pal.groups.has(group) else &"dirt"
		for lz in range(mini(z0, z1), maxi(z0, z1) + 1):
			for lx in range(mini(x0, x1), maxi(x0, x1) + 1):
				var p := wp(lx, -1, lz)
				put_w(p, pal.ppick(pg, p.x, p.y, p.z, 5.0))

	func add_light(world_pos: Vector3, kind := &"LAMP", energy := 1.5, rng := 6.5) -> void:
		lights.append({"pos": world_pos, "kind": kind, "energy": energy, "range": rng})

	func finalize() -> Dictionary:
		var res := {
			"ok": true,
			"engine_id": plan["engine_id"],
			"biome": plan["biome"],
			"seed": int(plan["seed"]),
			"volume": vol,
			"palette": pal,
			"palette_size": (pal.get("_entries") as Array).size(),
			"lot_origin": origin,
			"lot_size": lot,
			"ground_pad_depth": GROUND_PAD_DEPTH,
			"ground_y": origin.y - 1,
			"footprint": Rect2i(origin.x, origin.z, lot.x, lot.z),
			"bounds": AABB(Vector3(origin.x, origin.y - GROUND_PAD_DEPTH, origin.z), Vector3(lot.x, lot.y + GROUND_PAD_DEPTH, lot.z)),
			"door_world_pos": door_world_pos,
			"door_facing": door_facing,
			"anchors": anchors,
			"lights": lights,
		}
		res["hash"] = SiegeEngineBuilder._compute_world_hash(vol, origin, lot, res)
		return res
