class_name MaritimeVoxelBuilder
extends RefCounted
## Deterministic 3D voxel builder for Maritime Shipping Lanes, Coastal Ports, Ferry Networks,
## Contraband Coves & Sea-Monster Encounters natively inside `game/world/maritime/`.
##
## Exact 4 coastal & nautical voxel dioramas (1/16 m voxel scale, 4-way cardinal facing):
##   1. `harbor_customs_quay`     — Dressed-stone pier, harbor-master crane hoist with slung cargo bale,
##                                  tariff toll post, stacked terracotta wine amphorae & moored merchant cog prow.
##   2. `smugglers_sea_cave`      — Arched coastal basalt sea-cliff grotto, hidden timber skiff dock & moored skiff,
##                                  shuttered amber signal lantern & stacked contraband casks.
##   3. `deep_sea_serpent_breach` — Coiled emerald-and-obsidian leviathan sea-serpent erupting from frothy
##                                  white-capped azure waves beside a splintered weathered wreck spar.
##   4. `river_rope_ferry_landing`— Timber ferry barge tethered via pulley to twin guide-rope stanchions,
##                                  cobbled slipway ramp & glowing ferryman's toll lantern.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to the grounded pad at y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/interactable/light transforms
##   - Compact 8-bit `VoxelPalette` strictly < 255 entries (`<= 220`)
##   - 100% deterministic via `RealmRng` & `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons)

const ALL_DIORAMAS: Array[StringName] = [
	&"harbor_customs_quay",
	&"smugglers_sea_cave",
	&"deep_sea_serpent_breach",
	&"river_rope_ferry_landing",
]

const LOT_SIZES := {
	&"harbor_customs_quay":      Vector3i(132, 84, 112),
	&"smugglers_sea_cave":       Vector3i(132, 82, 112),
	&"deep_sea_serpent_breach":  Vector3i(136, 86, 116),
	&"river_rope_ferry_landing": Vector3i(132, 76, 112),
}

const DEFAULT_BIOME := {
	&"harbor_customs_quay":      &"lakeland",
	&"smugglers_sea_cave":       &"pine_upland",
	&"deep_sea_serpent_breach":  &"lakeland",
	&"river_rope_ferry_landing": &"temperate_meadow",
}

const GROUND_PAD_DEPTH := 10

## Lean shade caps keeping the merged maritime palette strictly <= 220 / 255.
const _SHADE_CAPS := {
	&"wood": 3, &"plank": 3, &"oak": 3, &"doak": 3, &"goak": 2,
	&"cobble": 3, &"ashlar": 4, &"stone": 3, &"dstone": 2, &"found": 2, &"mortar": 1,
	&"canvas": 3, &"rope": 2, &"iron": 2, &"paint": 2, &"rpaint": 2, &"dpaint": 2,
	&"grass": 3, &"path": 2, &"dirt": 2, &"pebble": 2, &"sand": 2, &"mud": 2, &"soil": 1,
	&"moss": 2, &"fern": 1, &"leaf": 2, &"oakleaf": 2, &"pine": 2, &"bush": 2, &"tuft": 1,
	&"bark": 2, &"pinebark": 2, &"trunk": 2, &"straw": 2, &"hay": 2, &"thatch": 2,
	&"whitewash": 2, &"ochre": 2, &"rosewash": 1, &"bluewash": 1, &"brick": 2, &"flint": 1,
	&"shingle": 2, &"slate": 3, &"sridge": 1, &"tile": 2, &"reedthatch": 1, &"pot": 2,
	&"plast": 2, &"rug": 2, &"linen": 2, &"ember": 2, &"reed": 2,
	&"skin": 1, &"hair": 1, &"tunic": 1, &"belt": 1, &"trous": 1, &"boot": 1,
	&"flower": 2, &"autumn": 1, &"granite": 2,
}

## Nautical & coastal material groups (azure sea, foam, emerald/obsidian serpent, amphorae, basalt cliff, brass).
const _MARITIME_EXTRA_GROUPS := [
	[&"seawater",      ["#186086", "#227ba6", "#3096c0", "#11496b"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"deepsea",       ["#0b2a42", "#103a58", "#154a6d"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"foam",          ["#e6f4fb", "#cde4f0", "#f6fcff"],            0.0, false, VoxelPalette.Surface.MATTE],
	[&"emerald",       ["#116a4c", "#1b8e66", "#29b482", "#0a4632"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"obsidian",      ["#161b24", "#222936", "#323c4e"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"serpent_belly", ["#bad8a6", "#95ba86", "#d8ecc8"],            0.0, false, VoxelPalette.Surface.SKIN],
	[&"serpent_eye",   ["#ffc632", "#ff6d14"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"amphora",       ["#be623c", "#9e4d2c", "#d2794e"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"brass",         ["#7a581c", "#b0862e", "#dca946"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"gold",          ["#b88e20", "#e6bc3e", "#ffe074"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"sail_red",      ["#9c2620", "#bf382c", "#781914"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"sail_blue",     ["#1d4876", "#2b6096", "#143252"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"contraband",    ["#742040", "#9e2e56", "#cc7a22"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"cliff",         ["#384048", "#4a535d", "#2a3138", "#5d6670"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"wetmoss",       ["#1e4e32", "#2b6642", "#153a24"],            0.0, false, VoxelPalette.Surface.GRASS],
	[&"steel",         ["#585c64", "#727882", "#3e4248"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"hot",           ["#c84210", "#f48024", "#ffd970"],            0.0, true,  VoxelPalette.Surface.MATTE],
]


static func canonical_diorama_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_DIORAMAS:
		return sn
	return &"harbor_customs_quay"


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


## Builds a compact deterministic 8-bit `VoxelPalette` (strictly < 255 entries, target <= 220) & biome profile.
static func maritime_profile(biome_id: StringName = &"lakeland", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"lakeland"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("maritime_" + String(valid_b))
	var dst_entries: Array = compact.get("_entries")
	for gname: StringName in src_pal.groups:
		var ids: Array = src_pal.groups[gname]
		var cap: int = int(_SHADE_CAPS.get(gname, mini(2, ids.size())))
		var take := mini(ids.size(), cap)
		var out_ids: Array[int] = []
		for i in take:
			if dst_entries.size() >= 190:
				break
			var sid := int(ids[i])
			dst_entries.append((src_entries[sid] as Array).duplicate())
			out_ids.append(dst_entries.size() - 1)
		if not out_ids.is_empty():
			compact.groups[gname] = out_ids

	for item: Array in _MARITIME_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	prof.palette = compact
	return prof


## Pure deterministic planner for all 4 maritime dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var did := canonical_diorama_id(spec.get("diorama_id", spec.get("assembly_id", spec.get("kind", spec.get("id", &"harbor_customs_quay")))))
	var def_biome: StringName = DEFAULT_BIOME.get(did, &"lakeland")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 707))), 707)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var sail_variant := clampi(_safe_int(spec.get("sail_variant", ctx.get("sail_variant", 0)), 0), 0, 1)
	var night_lit := bool(spec.get("night_lit", ctx.get("night_lit", did == &"smugglers_sea_cave")))

	var canon_lot: Vector3i = LOT_SIZES.get(did, Vector3i(132, 84, 112))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	return {
		"version": 1,
		"diorama_id": did,
		"biome": biome,
		"seed": p_seed,
		"facing": facing,
		"sail_variant": sail_variant,
		"night_lit": night_lit,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"data_dir": str(ctx.get("data_dir", "")),
	}


## Builds the planned maritime diorama into `world` anchored at `origin` (lot NW corner, origin.y = waterline/ground plane).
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
	var prof := maritime_profile(biome, &"", str(norm.get("data_dir", "")))
	var bound := M4BiomeData.bind_palette_to_volume(world, prof)
	var pal: VoxelPalette = bound.palette
	prof.palette = pal
	prof.materials = bound.materials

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
		var st := _MaritimeBuildState.new(world, pal, prof, norm, origin, canon_lot)
		_dispatch_diorama(did, st)
		return st.finalize()

	var pad := 10
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 8, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _MaritimeBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot)
	_dispatch_diorama(did, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_diorama(did: StringName, st: _MaritimeBuildState) -> void:
	match did:
		&"harbor_customs_quay":
			_build_harbor_customs_quay(st)
		&"smugglers_sea_cave":
			_build_smugglers_sea_cave(st)
		&"deep_sea_serpent_breach":
			_build_deep_sea_serpent_breach(st)
		&"river_rope_ferry_landing":
			_build_river_rope_ferry_landing(st)


# ===================================================================== 1. harbor_customs_quay

static func _build_harbor_customs_quay(st: _MaritimeBuildState) -> void:
	var seed_v: int = int(st.plan["seed"])
	var sail_var: int = int(st.plan.get("sail_variant", 0))
	st.fill_water_base(&"seawater", &"deepsea", seed_v)

	# 1) Dressed-stone harbor quay pier (z = 0..55, y = 0..11) with Masonry ashlar seawall & cobbled deck!
	var quay_z1 := 55
	var deck_y := 11
	for lz in range(0, quay_z1 + 1):
		for lx in range(0, st.lot.x):
			var on_edge := (lz >= quay_z1 - 2)
			for ly in range(0, deck_y + 1):
				if ly == deck_y:
					var p := st.wp(lx, ly, lz)
					if on_edge:
						st.put_g(lx, ly, lz, &"ashlar", posmod(lx / 5, 3))
					elif posmod(lx + (lz / 4) * 2, 6) == 0 or posmod(lz, 4) == 0:
						st.put_g(lx, ly, lz, &"dstone", 0)
					else:
						st.put_w(p, st.pal.ppick(&"cobble", p.x, p.y, p.z, 4.0))
				elif lz == quay_z1 or lz == quay_z1 - 1:
					var p := st.wp(lx, ly, lz)
					if ly <= 2:
						st.put_g(lx, ly, lz, &"wetmoss" if posmod(lx + ly, 3) == 0 else &"dstone", 0)
					else:
						st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z))
				elif ly == 0 or lz == 0 or lx == 0 or lx == st.lot.x - 1:
					st.put_g(lx, ly, lz, &"found", posmod(lx + lz, 2))
				else:
					# Solid core fill beneath pier deck so 0 cavities/floaters
					st.put_g(lx, ly, lz, &"stone", 0)

	# Heavy oak vertical timber fender pilings along the seawall + iron mooring bollards on pier edge!
	for px in range(8, st.lot.x - 6, 14):
		st.fill_timber_box(Vector3i(px, 0, quay_z1 + 1), Vector3i(px + 2, deck_y + 2, quay_z1 + 2), true, &"doak")
		st.fill_box_g(Vector3i(px, 0, quay_z1 + 2), Vector3i(px + 2, 2, quay_z1 + 2), &"wetmoss", 0)
		st.fill_box_g(Vector3i(px, deck_y + 3, quay_z1 + 1), Vector3i(px + 2, deck_y + 3, quay_z1 + 2), &"iron", 0)
		# Gentle white harbor foam crest right around piling waterline (y=0 on y=-1 water)
		st.put_g(px - 1, 0, quay_z1 + 2, &"foam", 0)
		st.put_g(px + 3, 0, quay_z1 + 2, &"foam", 1)
	for bx: int in [26, 54, 90, 114]:
		st.fill_box_g(Vector3i(bx - 1, deck_y + 1, quay_z1 - 4), Vector3i(bx + 1, deck_y + 4, quay_z1 - 2), &"dstone", 0)
		st.fill_box_g(Vector3i(bx - 1, deck_y + 5, quay_z1 - 4), Vector3i(bx + 1, deck_y + 5, quay_z1 - 2), &"iron", 1)

	# 2) Tariff Toll Post (Customs House Booth on West Quay: x = 10..44, z = 10..42, y = deck_y+1..44)
	_build_tariff_toll_post(st, 10, deck_y + 1, 10)

	# 3) Harbor-Master Crane Hoist (Center Quay: x = 56..78, z = 24..54, jib overhanging south water to z = 67!)
	_build_harbor_crane_hoist(st, 64, deck_y + 1, 38)

	# 4) Stacked Terracotta Wine Amphorae, Banded Barrels & Spice Crates (East Quay: x = 86..124, z = 12..46)
	_build_cargo_crate(st, 88, deck_y + 1, 14, 10, 8, 9, &"plank", &"iron", &"brass")
	_build_cargo_crate(st, 90, deck_y + 9, 15, 7, 6, 7, &"oak", &"iron", &"gold")
	_build_cargo_crate(st, 101, deck_y + 1, 14, 9, 8, 9, &"plank", &"iron", &"brass")
	_build_banded_barrel(st, 116, deck_y + 1, 18, 4, 8, &"oak", &"iron")
	_build_banded_barrel(st, 116, deck_y + 1, 29, 4, 8, &"doak", &"iron")
	# Timber amphorae shipping rack + 6 sculpted terracotta wine amphorae!
	st.fill_timber_box(Vector3i(88, deck_y + 1, 30), Vector3i(110, deck_y + 3, 44), false, &"oak")
	for ax: int in [92, 99, 106]:
		_build_wine_amphora(st, ax, deck_y + 4, 34)
		_build_wine_amphora(st, ax, deck_y + 4, 41)
	# Rolled crimson & azure trade cloth bolts
	st.fill_box_g(Vector3i(114, deck_y + 1, 36), Vector3i(124, deck_y + 4, 42), &"sail_red", 0)
	st.fill_box_g(Vector3i(115, deck_y + 5, 37), Vector3i(123, deck_y + 7, 41), &"sail_blue", 1)

	# 5) Moored Merchant Cog Prow alongside the Stone Pier (x = 18..112, z = 64..100, y = 0..66)
	_build_moored_merchant_cog(st, 22, 0, 66, sail_var)

	# Taut mooring hawser ropes tying the moored cog to the quay stone bollards (6-connected via line6_g!)
	st.line6_g(Vector3i(26, deck_y + 4, quay_z1 - 3), Vector3i(32, 13, 72), &"rope", 0)
	st.line6_g(Vector3i(90, deck_y + 4, quay_z1 - 3), Vector3i(94, 15, 72), &"rope", 0)

	# Anchors, Walk Waypoints & Interactables
	st.anchors[&"customs_post"] = st.wp(27, deck_y + 8, 26)
	st.anchors[&"crane_hoist"] = st.wp(68, deck_y + 24, 42)
	st.anchors[&"amphora_stack"] = st.wp(99, deck_y + 6, 37)
	st.anchors[&"merchant_cog"] = st.wp(72, 14, 82)
	st.door_world_pos = st.wp(27, deck_y + 1, 44)
	st.door_facing = Vector3i(0, 0, 1)
	st.walk_start_world = st.wp(8, deck_y + 1, 48)
	st.walk_target_world = st.wp(122, deck_y + 1, 48)
	st.walk_waypoints_world = [
		st.wp(8, deck_y + 1, 48),
		st.wp(50, deck_y + 1, 48),
		st.wp(84, deck_y + 1, 48),
		st.wp(122, deck_y + 1, 48),
	]
	st.interactables.append({
		"id": &"customs_tariff_desk",
		"command_op": &"maritime_charter_cargo",
		"world_pos": st.wp(27, deck_y + 6, 36),
		"stand_pos": st.wp(27, deck_y + 1, 46),
	})


# ===================================================================== 2. smugglers_sea_cave

static func _build_smugglers_sea_cave(st: _MaritimeBuildState) -> void:
	var seed_v: int = int(st.plan["seed"])
	st.fill_water_base(&"deepsea", &"deepsea", seed_v + 19)

	# 1) Dramatic Arched Coastal Basalt Sea-Cliff Grotto (wrapping north/west/east + soaring cave arch roof!)
	var cx := 66
	var arch_z0 := 18
	var arch_z1 := 70
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			var dist_x := absi(lx - cx)
			var h_noise := int(VoxelVolume.hash3(lx / 4 + seed_v, 3, lz / 4) * 7.0)
			# Solid rear cliff wall behind the cove (lz = 0..17)
			if lz < arch_z0:
				var top_y := clampi(62 + h_noise - (dist_x / 9), 44, st.lot.y - 6)
				for ly in range(0, top_y + 1):
					_put_cliff_voxel(st, lx, ly, lz, top_y, seed_v)
				continue

			# Soaring Coastal Arch Tunnel (lz = 18..70)
			if lz <= arch_z1:
				var wall_half_w := 40 + int(sin(float(lz - arch_z0) * 0.08) * 5.0)
				var top_y := clampi(66 + h_noise - ((lz - arch_z0) / 5) - (dist_x / 10), 46, st.lot.y - 4)
				# Parabolic cave arch opening centered at cx, rising cleanly to y = 46!
				var u := float(dist_x) / float(maxi(1, wall_half_w))
				var arch_clear_y := int(round(46.0 * (1.0 - u * u * 0.92))) if u < 1.0 else -1
				var is_side_wall := dist_x >= wall_half_w
				for ly in range(0, top_y + 1):
					if is_side_wall or ly >= arch_clear_y:
						_put_cliff_voxel(st, lx, ly, lz, top_y, seed_v)
				# Dripping wet sea-moss stalactites along arch lip (connected cleanly to arch soffit!)
				if not is_side_wall and arch_clear_y >= 26 and arch_clear_y < top_y and (lz == arch_z1 or lz == arch_z1 - 1):
					if posmod(lx * 7 + lz, 11) == 0:
						var drop := 3 + posmod(lx, 5)
						for dy in range(1, drop + 1):
							st.put_g(lx, arch_clear_y - dy, lz, &"wetmoss", posmod(dy, 2))
				continue

			# Seaward Flanking Basalt Sea-Stacks framing the open cove mouth (lz = 71..104)
			var flank_l := Vector2(float(lx - 14), float(lz - 82)).length()
			var flank_r := Vector2(float(lx - 118), float(lz - 84)).length()
			if flank_l <= 14.0:
				var sy := clampi(int(round((14.0 - flank_l) * 3.1)) + h_noise / 2, 1, 44)
				for ly in range(0, sy + 1):
					_put_cliff_voxel(st, lx, ly, lz, sy, seed_v)
			elif flank_r <= 15.0:
				var sy := clampi(int(round((15.0 - flank_r) * 2.9)) + h_noise / 2, 1, 44)
				for ly in range(0, sy + 1):
					_put_cliff_voxel(st, lx, ly, lz, sy, seed_v)

	# 2) Interior Smuggler Rock Ledge (West-North Alcove: x = 22..56, z = 18..48, y = 0..10) + Carved Stone Steps
	for lz in range(18, 49):
		for lx in range(22, 57):
			var edge_w := 56 - int(float(maxi(0, lz - 34)) * 0.65)
			if lx <= edge_w:
				for ly in range(0, 11):
					st.put_g(lx, ly, lz, &"cliff" if ly < 9 else &"stone", posmod(lx + ly + lz, 3))
	# Low tidal foam rim along interior cliff & ledge
	for lx in range(26, 108, 3):
		if st.vol.get_voxel(st.origin.x + lx, st.origin.y + 0, st.origin.z + 74) == 0:
			st.put_g(lx, 0, 74, &"foam", posmod(lx, 2))

	# 3) Hidden Weathered Timber Skiff Dock on Pilings (East Cove Interior: x = 74..108, z = 20..58, y = 0..9)
	for px in range(76, 107, 9):
		for pz in range(22, 57, 10):
			st.fill_timber_box(Vector3i(px, 0, pz), Vector3i(px + 1, 9, pz + 1), true, &"doak")
			st.fill_box_g(Vector3i(px, 0, pz), Vector3i(px + 1, 2, pz + 1), &"wetmoss", 0)
	# Timber cross-bearers & weathered plank jetty deck (y = 8..9)
	st.fill_timber_box(Vector3i(75, 8, 20), Vector3i(107, 8, 57), false, &"oak")
	for lx in range(74, 108):
		for lz in range(20, 58):
			var shade := posmod(lz / 2 + lx / 8, 3)
			st.put_g(lx, 9, lz, &"plank" if posmod(lz, 3) != 0 else &"doak", shade)
	# Connecting timber gangway catwalk bridging West Contraband Ledge (x=54) to East Skiff Dock (x=74) at rear (z=20..30)!
	st.fill_timber_box(Vector3i(53, 9, 20), Vector3i(75, 10, 29), false, &"plank")
	st.fill_timber_box(Vector3i(62, 0, 20), Vector3i(64, 9, 21), true, &"doak")
	st.fill_timber_box(Vector3i(62, 0, 28), Vector3i(64, 9, 29), true, &"doak")

	# 4) Moored Low-Slung Dark-Oak Smuggler Skiff inside the Cove (x = 42..72, z = 54..78, y = 0..10)
	_build_smuggler_skiff(st, 42, 0, 56)
	# Taut mooring rope from skiff bow to hidden dock piling!
	st.line6_g(Vector3i(68, 7, 62), Vector3i(76, 11, 52), &"rope", 0)

	# 5) Shuttered Coastal Signal Lanterns (hooded iron blinders toward open sea, warm amber glow inward!)
	# Primary cove-mouth headland signal post (x = 96, z = 62, perched on stepped rock plinth!)
	st.fill_box_g(Vector3i(92, 0, 58), Vector3i(101, 11, 66), &"cliff", 1)
	_build_shuttered_signal_lantern(st, 96, 12, 62)
	# Secondary dockside lantern illuminating the contraband stack!
	_build_shuttered_signal_lantern(st, 78, 10, 46)

	# 6) Stacked Contraband Casks, Wax-Sealed Amphorae, Exotic Silk Bales & Brass Strongbox!
	# West Rock Ledge Contraband Hoard (y = 11..)
	_build_banded_barrel(st, 30, 11, 24, 4, 8, &"doak", &"iron")
	_build_banded_barrel(st, 39, 11, 24, 4, 8, &"doak", &"iron")
	_build_banded_barrel(st, 34, 19, 24, 3, 7, &"oak", &"iron")
	_build_cargo_crate(st, 28, 11, 34, 9, 7, 8, &"doak", &"iron", &"gold")
	st.fill_box_g(Vector3i(39, 11, 34), Vector3i(48, 15, 41), &"contraband", 0)
	st.fill_box_g(Vector3i(40, 16, 35), Vector3i(47, 19, 40), &"contraband", 1)
	# East Dock Contraband Casks & Amphorae (y = 10..)
	_build_banded_barrel(st, 86, 10, 26, 4, 8, &"doak", &"iron")
	_build_banded_barrel(st, 95, 10, 26, 4, 8, &"doak", &"iron")
	_build_banded_barrel(st, 90, 18, 26, 3, 7, &"oak", &"iron")
	_build_wine_amphora(st, 86, 10, 38)
	_build_wine_amphora(st, 93, 10, 38)
	_build_wine_amphora(st, 99, 10, 38)
	# Smuggler brass-bound contraband lockbox overflowing with gold spice/ingots
	_build_cargo_crate(st, 82, 10, 44, 8, 6, 7, &"doak", &"brass", &"gold")
	st.fill_box_g(Vector3i(84, 16, 46), Vector3i(88, 17, 49), &"gold", 2)

	st.anchors[&"sea_cave_arch"] = st.wp(cx, 44, 68)
	st.anchors[&"smuggler_skiff"] = st.wp(57, 6, 65)
	st.anchors[&"signal_lantern"] = st.wp(96, 25, 62)
	st.anchors[&"contraband_stash"] = st.wp(90, 14, 30)
	st.door_world_pos = st.wp(90, 10, 52)
	st.door_facing = Vector3i(0, 0, 1)
	st.walk_start_world = st.wp(78, 10, 54)
	st.walk_target_world = st.wp(56, 11, 24)
	st.walk_waypoints_world = [
		st.wp(78, 10, 54),
		st.wp(78, 10, 24),
		st.wp(56, 11, 24),
	]
	st.interactables.append({
		"id": &"contraband_cask_stack",
		"command_op": &"maritime_smuggle_cove",
		"world_pos": st.wp(90, 14, 28),
		"stand_pos": st.wp(78, 10, 34),
	})


# ===================================================================== 3. deep_sea_serpent_breach

static func _build_deep_sea_serpent_breach(st: _MaritimeBuildState) -> void:
	var seed_v: int = int(st.plan["seed"])
	st.fill_water_base(&"deepsea", &"deepsea", seed_v + 41)

	# 1) Sculpted Rolling Frothy White-Capped Azure Waves across entire ocean basin (y = 0..15, solidly grounded!)
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			var phase1 := float(lx) * 0.085 + float(lz) * 0.055
			var phase2 := float(lx) * 0.040 - float(lz) * 0.110
			var swell := sin(phase1) * 3.8 + cos(phase2) * 2.2
			# Extra wave surge around the serpent's 3 breach points!
			var d_tail := Vector2(float(lx - 26), float(lz - 72)).length()
			var d_mid := Vector2(float(lx - 64), float(lz - 58)).length()
			var d_neck := Vector2(float(lx - 92), float(lz - 52)).length()
			var breach_boost := 0.0
			if d_tail < 18.0:
				breach_boost = maxf(breach_boost, (18.0 - d_tail) * 0.42)
			if d_mid < 22.0:
				breach_boost = maxf(breach_boost, (22.0 - d_mid) * 0.46)
			if d_neck < 22.0:
				breach_boost = maxf(breach_boost, (22.0 - d_neck) * 0.50)

			var crest_y := clampi(int(round(4.5 + swell + breach_boost)), 1, 15)
			for ly in range(0, crest_y + 1):
				var is_foam := (ly == crest_y and (swell > 3.1 or breach_boost > 2.4)) \
					or (ly >= crest_y - 1 and breach_boost > 4.2)
				if is_foam:
					st.put_g(lx, ly, lz, &"foam", posmod(lx + lz + ly, 3))
				elif ly >= crest_y - 2:
					st.put_g(lx, ly, lz, &"seawater", 2 if ly == crest_y else 1)
				elif ly >= 2:
					st.put_g(lx, ly, lz, &"seawater", 0)
				else:
					st.put_g(lx, ly, lz, &"deepsea", posmod(lx + lz, 3))

	# 2) Weathered Wreck Spar & Shattered Hull Ribs in the West-North Wave Trough (x = 14..52, z = 18..48)
	_build_weathered_wreck_spar(st, 22, 0, 32)

	# 3) Coiled Emerald-and-Obsidian Leviathan Sea-Serpent (3 connected breaching coils + horned roaring head!)
	# Coil A: West Tail Arch & Forked Obsidian Tail Fluke (x = 14..42, z = 62..86, y = 0..34)
	var tail_pts: Array[Vector3] = [
		Vector3(38, 1, 76), Vector3(34, 12, 74), Vector3(28, 22, 72),
		Vector3(22, 28, 69), Vector3(17, 33, 66),
	]
	_sculpt_serpent_tube(st, tail_pts, 4.8, 2.2, true, true)
	# Sweeping Twin-Lobed Emerald & Obsidian Tail Fluke flaring cleanly from (17, 33, 66)!
	for dz in range(-9, 10):
		var lobe := absi(dz)
		if lobe <= 1:
			st.fill_box_g(Vector3i(15, 31, 66 + dz), Vector3i(18, 35, 66 + dz), &"emerald", 0)
		else:
			var fx := 17 - (lobe / 2)
			var fy := 33 + (lobe / 2)
			st.fill_box_g(Vector3i(fx - 1, fy - 1, 66 + dz), Vector3i(fx + 1, fy + 1, 66 + dz),
				&"obsidian" if (lobe >= 7 or lobe % 3 == 0) else &"emerald", posmod(lobe, 3))
			# Ensure 6-connection back to center spine along z!
			st.line6_g(Vector3i(17, 33, 66), Vector3i(fx, fy, 66 + dz), &"emerald", 1)

	# Coil B: Massive Central Breaching Dorsal Loop (x = 40..80, z = 48..70, y = 0..38)
	var mid_pts: Array[Vector3] = [
		Vector3(44, 1, 66), Vector3(48, 16, 63), Vector3(55, 29, 60),
		Vector3(63, 35, 58), Vector3(71, 29, 57), Vector3(76, 16, 56), Vector3(78, 1, 56),
	]
	_sculpt_serpent_tube(st, mid_pts, 6.2, 6.0, true, true)

	# Coil C: Towering Sinuous Neck erupting on the East & Rearing High toward the Wreck Spar! (y = 0..68)
	var neck_pts: Array[Vector3] = [
		Vector3(96, 1, 56), Vector3(99, 14, 54), Vector3(102, 28, 52),
		Vector3(101, 43, 50), Vector3(96, 55, 48), Vector3(88, 63, 47),
		Vector3(78, 64, 46),
	]
	_sculpt_serpent_tube(st, neck_pts, 6.2, 4.6, true, true)

	# Dramatic Armored Leviathan Dragon-Serpent Head at (76, 63, 46) facing West-SouthWest toward the Wreck Spar!
	_build_serpent_head(st, 74, 62, 46)

	# Tall churning white spray plumes rising around Coil B and Neck breach collar (6-connected from waves!)
	for spray_pt: Vector3i in [
		Vector3i(42, 13, 68), Vector3i(50, 15, 66), Vector3i(79, 14, 58),
		Vector3i(91, 16, 58), Vector3i(104, 15, 53), Vector3i(36, 12, 78),
	]:
		st.fill_box_g(Vector3i(spray_pt.x - 1, 4, spray_pt.z - 1), Vector3i(spray_pt.x + 1, spray_pt.y, spray_pt.z + 1), &"foam", 2)
		st.put_g(spray_pt.x, spray_pt.y + 1, spray_pt.z, &"foam", 0)
		st.put_g(spray_pt.x, spray_pt.y + 2, spray_pt.z, &"foam", 2)

	st.anchors[&"serpent_head"] = st.wp(68, 64, 46)
	st.anchors[&"serpent_coil"] = st.wp(63, 35, 58)
	st.anchors[&"serpent_tail"] = st.wp(17, 33, 66)
	st.anchors[&"wreck_spar"] = st.wp(36, 26, 28)
	st.door_world_pos = st.wp(68, 12, 92)
	st.door_facing = Vector3i(0, 0, 1)
	st.walk_start_world = st.wp(24, 10, 92)
	st.walk_target_world = st.wp(110, 10, 92)
	st.walk_waypoints_world = [st.wp(24, 10, 92), st.wp(110, 10, 92)]
	st.interactables.append({
		"id": &"wreck_salvage_spar",
		"command_op": &"maritime_salvage_wreck",
		"world_pos": st.wp(30, 14, 32),
		"stand_pos": st.wp(38, 10, 44),
	})


# ===================================================================== 4. river_rope_ferry_landing

static func _build_river_rope_ferry_landing(st: _MaritimeBuildState) -> void:
	var seed_v: int = int(st.plan["seed"])
	st.fill_water_base(&"seawater", &"deepsea", seed_v + 73)

	var bank_y := 8
	# 1) West Riverbank (x = 0..44) + Sloped Stone-and-Plank Slipway Ramp (x = 30..50, z = 36..74)
	for lz in range(0, st.lot.z):
		var bank_edge := 42 + int(sin(float(lz) * 0.09) * 3.0)
		for lx in range(0, bank_edge + 1):
			var on_road := (lz >= 38 and lz <= 72)
			var top_y := bank_y
			if on_road and lx >= 30:
				# Smooth sloped slipway descending cleanly from bank_y (8) down to waterline (0) at lx=48!
				top_y = clampi(bank_y - ((lx - 30) * bank_y) / 18, 0, bank_y)
			for ly in range(0, top_y + 1):
				if ly == top_y:
					if on_road and lx >= 30:
						var is_curb := (lz == 38 or lz == 39 or lz == 71 or lz == 72)
						if is_curb:
							st.put_g(lx, ly, lz, &"ashlar", posmod(lx / 4, 3))
						else:
							st.put_g(lx, ly, lz, &"plank" if posmod(lx, 3) != 0 else &"doak", posmod(lz / 4, 2))
					elif on_road:
						var p := st.wp(lx, ly, lz)
						st.put_w(p, st.pal.ppick(&"cobble", p.x, p.y, p.z, 4.0))
					else:
						var p := st.wp(lx, ly, lz)
						st.put_w(p, st.pal.ppick(&"grass", p.x, p.y, p.z, 5.0))
				elif lx >= bank_edge - 1:
					st.put_g(lx, ly, lz, &"stone" if ly > 2 else &"wetmoss", posmod(lx + ly, 2))
				else:
					st.put_g(lx, ly, lz, &"dirt", 0)
	# Extend slipway timber ramp cleanly right into the river edge (x = 42..51, z = 38..72)
	for lx in range(42, 52):
		var ry := clampi(bank_y - ((lx - 30) * bank_y) / 21, 0, bank_y)
		for lz in range(38, 73):
			for ly in range(0, ry + 1):
				var is_curb := (lz == 38 or lz == 39 or lz == 71 or lz == 72)
				st.put_g(lx, ly, lz, &"ashlar" if is_curb else (&"plank" if ly == ry else &"doak"), posmod(lx + lz, 2))

	# 2) East Far-Bank Embankment & Stone Anchor Abutment (x = 108..131)
	for lz in range(0, st.lot.z):
		var far_edge := 110 + int(cos(float(lz) * 0.08) * 2.5)
		for lx in range(far_edge, st.lot.x):
			var on_slip := (lz >= 38 and lz <= 72)
			var top_y := bank_y
			if on_slip and lx <= 118:
				top_y = clampi(((lx - far_edge) * bank_y) / 8, 1, bank_y)
			for ly in range(0, top_y + 1):
				if ly == top_y:
					st.put_g(lx, ly, lz, &"cobble" if on_slip else &"grass", posmod(lx + lz, 3))
				else:
					st.put_g(lx, ly, lz, &"stone" if lx <= far_edge + 1 else &"dirt", 0)

	# 3) Riverbank Reeds, Mossy Stones & Gentle River Wake Foam
	for ri in 10:
		var rz := 8 + ri * 9
		if rz >= 34 and rz <= 78:
			continue
		st.fill_box_g(Vector3i(45, 0, rz), Vector3i(45, 5 + (ri % 3), rz), &"reed", ri % 2)
		st.fill_box_g(Vector3i(46, 0, rz + 1), Vector3i(46, 4 + (ri % 2), rz + 1), &"reed", 0)
		st.fill_box_g(Vector3i(107, 0, rz), Vector3i(107, 5 + (ri % 2), rz), &"reed", ri % 2)

	# 4) Timber Rope-Ferry Barge in Mid-River (x = 56..98, z = 38..72, y = 0..27)
	_build_river_ferry_barge(st, 56, 0, 38)

	# 5) Twin Heavy Timber Guide-Rope Stanchion Towers (Near Bank x=36, Far Bank x=114, z=26..34)
	_build_ferry_stanchion_tower(st, 36, bank_y + 1, 26, true)
	_build_ferry_stanchion_tower(st, 114, bank_y + 1, 26, false)

	# Continuous 6-connected taut overhead hemp ferry guide-rope across the river + vertical barge tether!
	st.line6_g(Vector3i(40, bank_y + 24, 30), Vector3i(118, bank_y + 24, 30), &"rope", 0)
	st.line6_g(Vector3i(40, bank_y + 23, 30), Vector3i(118, bank_y + 23, 30), &"rope", 1)
	# Twin angled bridle tethers linking the barge's iron pulley mast (76, 23, 40) cleanly to the guide cable!
	st.line6_g(Vector3i(76, 23, 40), Vector3i(72, bank_y + 23, 30), &"rope", 0)
	st.line6_g(Vector3i(76, 23, 40), Vector3i(80, bank_y + 23, 30), &"rope", 0)
	# Iron pulley runner block riding on the cable
	st.fill_box_g(Vector3i(71, bank_y + 22, 29), Vector3i(81, bank_y + 25, 31), &"iron", 1)
	st.put_g(76, bank_y + 23, 31, &"brass", 2)

	# 6) Ferryman's Toll Post, Fare Board & Glowing Brass Toll Lantern on South Slipway Shoulder (x = 18..32, z = 78..94)
	_build_ferry_toll_lantern_post(st, 22, bank_y + 1, 80)
	_build_cargo_crate(st, 12, bank_y + 1, 78, 8, 6, 7, &"plank", &"iron", &"brass")
	_build_banded_barrel(st, 14, bank_y + 1, 90, 3, 7, &"oak", &"iron")

	st.anchors[&"ferry_barge"] = st.wp(77, 8, 55)
	st.anchors[&"near_stanchion"] = st.wp(40, bank_y + 24, 30)
	st.anchors[&"far_stanchion"] = st.wp(118, bank_y + 24, 30)
	st.anchors[&"toll_lantern"] = st.wp(28, bank_y + 22, 79)
	st.door_world_pos = st.wp(34, bank_y + 1, 55)
	st.door_facing = Vector3i(0, 0, 1)
	st.walk_start_world = st.wp(8, bank_y + 1, 55)
	st.walk_target_world = st.wp(34, bank_y + 1, 55)
	st.walk_waypoints_world = [
		st.wp(8, bank_y + 1, 55),
		st.wp(28, bank_y + 1, 55),
		st.wp(28, bank_y + 1, 74),
	]
	st.interactables.append({
		"id": &"ferry_toll_post",
		"command_op": &"maritime_book_ferry",
		"world_pos": st.wp(26, bank_y + 10, 82),
		"stand_pos": st.wp(26, bank_y + 1, 72),
	})


# ===================================================================== Shared Maritime Sub-Builders

static func _build_tariff_toll_post(st: _MaritimeBuildState, x0: int, fy: int, z0: int) -> void:
	var w := 32
	var d := 28
	var wall_h := 20
	# Stone plinth & dressed ashlar lower masonry (y = fy..fy+8) + half-timbered upper customs booth (y = fy+9..fy+19)
	for ly in range(0, wall_h):
		for lz in range(0, d):
			for lx in range(0, w):
				var on_x := (lx == 0 or lx == 1 or lx == w - 2 or lx == w - 1)
				var on_z := (lz == 0 or lz == 1 or lz == d - 2 or lz == d - 1)
				if not (on_x or on_z):
					if ly == 0:
						st.put_g(x0 + lx, fy, z0 + lz, &"cobble", posmod(lx + lz, 3))
					continue
				# Open south customs counter window (lx = 9..22, ly = 7..15)
				if lz >= d - 2 and lx >= 9 and lx <= 22 and ly >= 7 and ly <= 15:
					continue
				# Side doorway on east flank (lz = 10..17, ly = 1..14)
				if lx >= w - 2 and lz >= 10 and lz <= 17 and ly >= 1 and ly <= 14:
					continue
				if ly <= 7:
					var p := st.wp(x0 + lx, fy + ly, z0 + lz)
					st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z))
				else:
					var is_beam := (lx <= 2 or lx >= w - 3 or lz <= 2 or lz >= d - 3 \
						or ly == 8 or ly == wall_h - 1 or posmod(lx, 8) == 0 or posmod(lz, 8) == 0)
					st.put_g(x0 + lx, fy + ly, z0 + lz, &"doak" if is_beam else &"whitewash", posmod(lx + ly, 2))

	# Customs counter sill, brass balance scale & tariff ledger inside south counter window!
	st.fill_timber_box(Vector3i(x0 + 8, fy + 6, z0 + d - 3), Vector3i(x0 + 23, fy + 7, z0 + d), false, &"oak")
	st.fill_box_g(Vector3i(x0 + 13, fy + 8, z0 + d - 2), Vector3i(x0 + 14, fy + 13, z0 + d - 1), &"brass", 1)
	st.fill_box_g(Vector3i(x0 + 11, fy + 12, z0 + d - 2), Vector3i(x0 + 16, fy + 12, z0 + d - 2), &"brass", 2)
	st.fill_box_g(Vector3i(x0 + 11, fy + 10, z0 + d - 2), Vector3i(x0 + 11, fy + 11, z0 + d - 2), &"gold", 1)
	st.fill_box_g(Vector3i(x0 + 16, fy + 10, z0 + d - 2), Vector3i(x0 + 16, fy + 11, z0 + d - 2), &"gold", 1)
	st.fill_box_g(Vector3i(x0 + 18, fy + 8, z0 + d - 2), Vector3i(x0 + 21, fy + 9, z0 + d - 1), &"linen", 0)

	# Pitched Blue-Slate Roof with Timber Gable Ends (6-connected stepping ridge along X!)
	var roof_y0 := fy + wall_h
	var half_d := d / 2
	for step in range(0, half_d + 2):
		var ry := roof_y0 + step
		var rz0 := z0 - 2 + step
		var rz1 := z0 + d + 1 - step
		if rz0 > rz1:
			break
		for lx in range(x0 - 2, x0 + w + 2):
			var is_gable := (lx == x0 or lx == x0 + w - 1)
			var is_eave := (lx <= x0 - 1 or lx >= x0 + w)
			for lz in range(rz0, rz1 + 1):
				if lz == rz0 or lz == rz1 or lz == rz0 + 1 or lz == rz1 - 1:
					st.put_g(lx, ry, lz, &"doak" if is_eave else &"slate", posmod(lx / 2 + step, 3))
				elif is_gable and lz > rz0 + 1 and lz < rz1 - 1:
					st.put_g(lx, ry, lz, &"whitewash" if posmod(lz, 5) != 0 else &"doak", 0)
	# Ridge beam cap
	st.fill_box_g(Vector3i(x0 - 2, roof_y0 + half_d + 1, z0 + half_d - 1), Vector3i(x0 + w + 1, roof_y0 + half_d + 2, z0 + half_d), &"sridge", 0)

	# Hanging Harbor Customs Lantern on south-east corner bracket
	st.fill_box_g(Vector3i(x0 + w - 4, fy + 15, z0 + d), Vector3i(x0 + w - 4, fy + 16, z0 + d + 3), &"iron", 0)
	st.fill_box_g(Vector3i(x0 + w - 5, fy + 12, z0 + d + 2), Vector3i(x0 + w - 3, fy + 14, z0 + d + 4), &"lamp", 0)
	st.fill_box_g(Vector3i(x0 + w - 5, fy + 11, z0 + d + 2), Vector3i(x0 + w - 3, fy + 11, z0 + d + 4), &"brass", 1)
	st.add_light(Vector3(st.wp(x0 + w - 4, fy + 13, z0 + d + 3)), &"LAMP", 1.55, 7.5)

	# Tall Harbor-Master Flagpole & Admiralty Pennant on NW corner!
	var fx := x0 + 2
	var fz := z0 + d - 2
	st.fill_timber_box(Vector3i(fx, fy, fz), Vector3i(fx + 1, fy + 48, fz + 1), true, &"oak")
	st.put_g(fx, fy + 49, fz, &"gold", 2)
	for dx in range(1, 14):
		var half_h := maxi(2, 4 - dx / 4)
		for dy in range(-half_h, half_h + 1):
			var is_trim := (absi(dy) == half_h) or (dx == 5)
			st.put_g(fx + 1 + dx, fy + 44 + dy - (dx / 6), fz, &"gold" if is_trim else &"sail_red", 1 if is_trim else 0)


static func _build_harbor_crane_hoist(st: _MaritimeBuildState, cx: int, fy: int, cz: int) -> void:
	# Heavy dressed-stone crane pedestal + iron turntable ring
	st.fill_box_g(Vector3i(cx - 5, fy, cz - 5), Vector3i(cx + 5, fy + 4, cz + 5), &"found", 0)
	st.fill_box_g(Vector3i(cx - 4, fy + 5, cz - 4), Vector3i(cx + 4, fy + 6, cz + 4), &"iron", 0)
	# Vertical central king-post timber mast (4x4 thick, rising to fy + 42)
	st.fill_timber_box(Vector3i(cx - 1, fy + 5, cz - 1), Vector3i(cx + 2, fy + 42, cz + 2), true, &"doak")
	st.fill_box_g(Vector3i(cx - 2, fy + 43, cz - 2), Vector3i(cx + 3, fy + 44, cz + 3), &"iron", 1)
	# Four diagonal bracing struts from pedestal corners up to mast collar (6-connected!)
	for sx: int in [-4, 4]:
		for sz: int in [-4, 4]:
			st.line6_g(Vector3i(cx + sx, fy + 5, cz + sz), Vector3i(cx + signi(sx), fy + 22, cz + signi(sz)), &"oak", 0)
	# Wooden winch drum & spoked hoist crank wheel on west side (x = cx - 6 .. cx - 2)
	st.fill_timber_box(Vector3i(cx - 7, fy + 11, cz - 1), Vector3i(cx - 1, fy + 14, cz + 2), false, &"plank")
	st.fill_box_g(Vector3i(cx - 5, fy + 11, cz - 2), Vector3i(cx - 3, fy + 15, cz + 3), &"rope", 0)
	for dy in range(-5, 6):
		for dz in range(-5, 6):
			var d := Vector2(dy, dz).length()
			if (d >= 4.0 and d <= 5.3) or dy == 0 or dz == 0:
				st.put_g(cx - 7, fy + 13 + dy, cz + dz, &"oak" if d < 4.7 else &"iron", 0)

	# Heavy diagonal overhanging Crane Jib Boom sweeping south (+Z) out over the moored cog!
	var jib_base := Vector3i(cx, fy + 26, cz + 2)
	var jib_tip := Vector3i(cx, fy + 44, cz + 26)
	var jib_top := Vector3i(cx, fy + 41, cz + 2)
	for ox in range(-1, 2):
		st.line6_g(jib_base + Vector3i(ox, 0, 0), jib_tip + Vector3i(ox, 0, 0), &"oak", 0)
		st.line6_g(jib_base + Vector3i(ox, 1, 0), jib_tip + Vector3i(ox, 1, 0), &"doak", 0)
	# Upper iron tension tie-rod from masthead to jib tip!
	st.line6_g(jib_top, jib_tip, &"iron", 1)
	st.line6_g(jib_top + Vector3i(1, 0, 0), jib_tip + Vector3i(1, 0, 0), &"iron", 0)
	# Iron pulley block at jib tip + taut vertical hoist cable down to suspended cargo crate!
	st.fill_box_g(Vector3i(cx - 1, fy + 42, cz + 25), Vector3i(cx + 1, fy + 45, cz + 27), &"iron", 1)
	st.fill_box_g(Vector3i(cx, fy + 24, cz + 26), Vector3i(cx, fy + 42, cz + 26), &"rope", 0)
	# Rope harness sling wrapping the hoisted cargo crate (y = fy + 16 .. fy + 24, cleanly above cog deck!)
	st.line6_g(Vector3i(cx, fy + 24, cz + 26), Vector3i(cx - 4, fy + 21, cz + 22), &"rope", 0)
	st.line6_g(Vector3i(cx, fy + 24, cz + 26), Vector3i(cx + 4, fy + 21, cz + 22), &"rope", 0)
	st.line6_g(Vector3i(cx, fy + 24, cz + 26), Vector3i(cx - 4, fy + 21, cz + 30), &"rope", 0)
	st.line6_g(Vector3i(cx, fy + 24, cz + 26), Vector3i(cx + 4, fy + 21, cz + 30), &"rope", 0)
	_build_cargo_crate(st, cx - 4, fy + 14, cz + 22, 9, 7, 9, &"plank", &"iron", &"gold")


static func _build_moored_merchant_cog(st: _MaritimeBuildState, x0: int, fy: int, z0: int, sail_var: int) -> void:
	var hlen := 86
	var cz := z0 + 17
	var keel_x0 := x0 + 6
	var keel_x1 := x0 + hlen - 6

	# 1) Broad Clinker-Built Merchant Cog Hull (y = fy..fy+21, resting solidly on y=-1 harbor water!)
	for lx in range(keel_x0, keel_x1 + 1):
		var u := float(lx - keel_x0) / float(maxi(1, keel_x1 - keel_x0))
		var half_w := clampi(int(round(3.0 + 11.5 * pow(sin(u * PI), 0.52))), 3, 14)
		var is_stern := (lx <= keel_x0 + 16)
		var is_bow := (lx >= keel_x1 - 15)
		var wall_h := 19 if is_stern else (18 if is_bow else 13)
		# Solid lower bilge anchored at y = fy..fy+2 (zero floaters!)
		for dz in range(-half_w, half_w + 1):
			st.put_g(lx, fy, cz + dz, &"doak", 0)
			st.put_g(lx, fy + 1, cz + dz, &"doak", 1)
			if absi(dz) <= half_w - 1:
				st.put_g(lx, fy + 8, cz + dz, &"plank", posmod(lx + dz, 3))
				if wall_h > 13:
					st.put_g(lx, fy + wall_h - 4, cz + dz, &"plank", posmod(lx, 2))
		# Hull side strakes & battlemented forecastle/sterncastle rail
		for ly in range(fy + 1, fy + wall_h + 1):
			var is_crenel := (ly == fy + wall_h) and (wall_h > 13) and (posmod(lx, 3) == 1)
			if is_crenel:
				continue
			var g: StringName = &"doak" if (ly == fy + wall_h or ly % 4 == 0) else &"oak"
			st.put_g(lx, ly, cz - half_w, g, posmod(lx + ly, 2))
			st.put_g(lx, ly, cz - half_w + 1, &"oak", 1)
			st.put_g(lx, ly, cz + half_w, g, posmod(lx + ly, 2))
			st.put_g(lx, ly, cz + half_w - 1, &"oak", 1)
			# Solid bow/stern bulkheads & castle step bulkheads
			if lx == keel_x0 or lx == keel_x1 or lx == keel_x0 + 16 or lx == keel_x1 - 15:
				for dz in range(-(half_w - 1), half_w):
					st.put_g(lx, ly, cz + dz, g, 0)
		# Harbor waterline foam ring along hull
		if posmod(lx, 2) == 0:
			st.put_g(lx, fy, cz - half_w - 1, &"foam", posmod(lx, 2))
			st.put_g(lx, fy, cz + half_w + 1, &"foam", posmod(lx + 1, 2))

	# Sweeping Prow Stem & Diagonal Timber Bowsprit extending east (+X) past the forecastle!
	st.line6_g(Vector3i(keel_x1, fy + 12, cz), Vector3i(keel_x1 + 15, fy + 26, cz), &"doak", 0)
	st.line6_g(Vector3i(keel_x1, fy + 13, cz), Vector3i(keel_x1 + 15, fy + 27, cz), &"oak", 0)
	st.put_g(keel_x1 + 15, fy + 27, cz, &"gold", 2)
	# Painted guild shields along forecastle & sterncastle bulwarks (anchored directly to curved hull!)
	for sx: int in [keel_x0 + 6, keel_x0 + 12, keel_x1 - 12, keel_x1 - 6]:
		var u_s := float(sx - keel_x0) / float(maxi(1, keel_x1 - keel_x0))
		var hw_s := clampi(int(round(3.0 + 11.5 * pow(sin(u_s * PI), 0.52))), 3, 14)
		st.fill_box_g(Vector3i(sx - 1, fy + 14, cz + hw_s + 1), Vector3i(sx + 1, fy + 16, cz + hw_s + 1), &"sail_red" if sx % 2 == 0 else &"sail_blue", 0)
		st.put_g(sx, fy + 15, cz + hw_s + 1, &"gold", 2)
		st.put_g(sx, fy + 15, cz + hw_s, &"doak", 0)

	# Cargo barrels & crates visible inside open midship hold (y = fy + 9..)
	_build_banded_barrel(st, keel_x0 + 22, fy + 9, cz - 4, 3, 6, &"oak", &"iron")
	_build_banded_barrel(st, keel_x0 + 22, fy + 9, cz + 4, 3, 6, &"doak", &"iron")
	_build_cargo_crate(st, keel_x0 + 44, fy + 9, cz - 5, 8, 6, 9, &"plank", &"iron", &"brass")

	# Sturdy Stepped Mainmast, Crow's Nest, Cross-Yardarm & Billowing Striped Merchant Sail!
	var mx := (keel_x0 + keel_x1) / 2 + 2
	st.fill_timber_box(Vector3i(mx - 1, fy + 1, cz - 1), Vector3i(mx + 1, fy + 58, cz + 1), true, &"doak")
	st.fill_box_g(Vector3i(mx - 3, fy + 48, cz - 3), Vector3i(mx + 3, fy + 52, cz + 3), &"oak", 0)
	st.fill_box_g(Vector3i(mx - 2, fy + 50, cz - 2), Vector3i(mx + 2, fy + 52, cz + 2), &"doak", 1)
	# Cross-yardarm spanning along Z at y = fy + 43 + partially furled / billowing striped sail!
	var yard_y := fy + 43
	st.fill_timber_box(Vector3i(mx + 1, yard_y, cz - 14), Vector3i(mx + 2, yard_y + 1, cz + 14), false, &"oak")
	var stripe_g: StringName = &"sail_red" if sail_var == 0 else &"sail_blue"
	for ly in range(fy + 24, yard_y):
		var v_f := float(ly - (fy + 24)) / float(yard_y - (fy + 24))
		var belly := int(round(sin(v_f * PI) * 4.5))
		var prev_belly := int(round(sin(maxf(0.0, float(ly - 1 - (fy + 24)) / float(yard_y - (fy + 24))) * PI) * 4.5))
		var x_lo := mini(mx + 2 + belly, mx + 2 + prev_belly)
		var x_hi := maxi(mx + 2 + belly, mx + 2 + prev_belly)
		for dz in range(-13, 14):
			var scol: StringName = stripe_g if posmod(dz + 14, 6) < 3 else &"canvas"
			for sx in range(x_lo, x_hi + 1):
				st.put_g(sx, ly, cz + dz, scol, posmod(ly + dz, 2))
	# Standing hemp stay ropes from masthead to bowsprit & stern!
	st.line6_g(Vector3i(mx, fy + 55, cz), Vector3i(keel_x1 + 10, fy + 22, cz), &"rope", 0)
	st.line6_g(Vector3i(mx, fy + 54, cz), Vector3i(keel_x0 + 2, fy + 19, cz), &"rope", 0)
	# Masthead fluttering merchant pennant (strictly 6-connected via 2-vox band!)
	for dx in range(1, 10):
		var py := fy + 57 - (dx / 5)
		st.put_g(mx - 1 - dx, py, cz, stripe_g if dx % 2 == 0 else &"gold", 1)
		st.put_g(mx - 1 - dx, py + 1, cz, stripe_g, 0)
	# Glowing Stern & Forecastle Brass Ship Lanterns!
	st.fill_box_g(Vector3i(keel_x0 - 2, fy + 18, cz - 1), Vector3i(keel_x0, fy + 20, cz + 1), &"iron", 0)
	st.fill_box_g(Vector3i(keel_x0 - 3, fy + 15, cz - 1), Vector3i(keel_x0 - 1, fy + 17, cz + 1), &"lamp", 0)
	st.add_light(Vector3(st.wp(keel_x0 - 2, fy + 16, cz)), &"LAMP", 1.35, 6.5)


static func _build_smuggler_skiff(st: _MaritimeBuildState, x0: int, fy: int, z0: int) -> void:
	var slen := 30
	var cz := z0 + 9
	for lx in range(x0, x0 + slen):
		var u := float(lx - x0) / float(maxi(1, slen - 1))
		var hw := clampi(int(round(1.5 + 5.2 * pow(sin(u * PI), 0.65))), 1, 7)
		var sheer := int(round(pow(absf(u - 0.5) * 2.0, 2.0) * 3.0))
		var gh := 6 + sheer
		for dz in range(-hw, hw + 1):
			st.put_g(lx, fy, cz + dz, &"doak", 0)
			st.put_g(lx, fy + 1, cz + dz, &"doak", 1)
			if absi(dz) <= hw - 1:
				st.put_g(lx, fy + 2, cz + dz, &"plank", posmod(lx + dz, 2))
		for ly in range(fy + 1, fy + gh + 1):
			st.put_g(lx, ly, cz - hw, &"doak" if ly == fy + gh else &"oak", 0)
			st.put_g(lx, ly, cz + hw, &"doak" if ly == fy + gh else &"oak", 0)
			if lx == x0 or lx == x0 + slen - 1:
				for dz in range(-hw, hw + 1):
					st.put_g(lx, ly, cz + dz, &"doak", 0)
	# Sweeping prow post, thwart seats, stowed oars & tarpaulin-draped contraband bundles inside skiff!
	st.fill_timber_box(Vector3i(x0 + slen - 1, fy + 7, cz), Vector3i(x0 + slen + 1, fy + 12, cz), true, &"doak")
	st.fill_timber_box(Vector3i(x0 + 8, fy + 4, cz - 5), Vector3i(x0 + 10, fy + 4, cz + 5), false, &"plank")
	st.fill_timber_box(Vector3i(x0 + 19, fy + 4, cz - 5), Vector3i(x0 + 21, fy + 4, cz + 5), false, &"plank")
	# Stowed wooden oars resting along starboard gunwale
	st.fill_timber_box(Vector3i(x0 + 6, fy + 5, cz + 4), Vector3i(x0 + 24, fy + 5, cz + 5), false, &"plank")
	# Smuggled casks & cloth bale tucked amidships
	_build_banded_barrel(st, x0 + 14, fy + 3, cz - 2, 2, 5, &"doak", &"iron")
	st.fill_box_g(Vector3i(x0 + 12, fy + 3, cz + 1), Vector3i(x0 + 18, fy + 6, cz + 4), &"contraband", 0)
	# Waterline foam ripples around hull
	for lx in range(x0, x0 + slen, 3):
		st.put_g(lx, fy, cz + 8, &"foam", 0)


static func _build_shuttered_signal_lantern(st: _MaritimeBuildState, cx: int, fy: int, cz: int) -> void:
	# Sturdy oak-and-iron coastal signal stanchion with hooded shuttered brass lantern!
	st.fill_box_g(Vector3i(cx - 2, fy, cz - 2), Vector3i(cx + 2, fy + 2, cz + 2), &"stone", 0)
	st.fill_timber_box(Vector3i(cx, fy + 1, cz), Vector3i(cx + 1, fy + 14, cz + 1), true, &"doak")
	# Iron shutter hood (blocks north/east seaward glare while opening bright amber signal beam south-west!)
	st.fill_box_g(Vector3i(cx - 2, fy + 12, cz - 2), Vector3i(cx + 3, fy + 13, cz + 3), &"iron", 0)
	st.fill_box_g(Vector3i(cx - 2, fy + 18, cz - 2), Vector3i(cx + 3, fy + 19, cz + 3), &"iron", 0)
	st.fill_box_g(Vector3i(cx - 1, fy + 20, cz - 1), Vector3i(cx + 2, fy + 21, cz + 2), &"brass", 1)
	# Back/side iron shutters (solid dark steel on N/E faces)
	st.fill_box_g(Vector3i(cx - 2, fy + 14, cz - 2), Vector3i(cx + 3, fy + 17, cz - 2), &"steel", 2)
	st.fill_box_g(Vector3i(cx + 3, fy + 14, cz - 2), Vector3i(cx + 3, fy + 17, cz + 3), &"steel", 2)
	# Glowing warm amber beacon lens core shining into the cove!
	st.fill_box_g(Vector3i(cx - 1, fy + 14, cz - 1), Vector3i(cx + 2, fy + 17, cz + 2), &"hot", 2)
	st.fill_box_g(Vector3i(cx - 1, fy + 15, cz + 2), Vector3i(cx + 1, fy + 16, cz + 2), &"lamp", 0)
	st.add_light(Vector3(st.wp(cx, fy + 15, cz + 2)), &"FIRE", 2.3, 12.0)


static func _put_cliff_voxel(st: _MaritimeBuildState, lx: int, ly: int, lz: int, top_y: int, seed_v: int) -> void:
	if ly >= top_y - 1:
		var h := VoxelVolume.hash3(lx + seed_v, ly, lz)
		st.put_g(lx, ly, lz, &"wetmoss" if h > 0.38 else &"cliff", posmod(lx + lz, 3))
	elif ly <= 3:
		st.put_g(lx, ly, lz, &"wetmoss" if posmod(lx + ly + lz, 3) == 0 else &"obsidian", 1)
	else:
		# Stratified coastal basalt cliff banding
		var band := posmod((ly / 4) + int(VoxelVolume.hash3(lx / 6, ly / 4, lz / 6) * 2.0), 4)
		st.put_g(lx, ly, lz, &"cliff", band)


static func _sculpt_serpent_tube(
	st: _MaritimeBuildState,
	pts: Array[Vector3],
	r_start: float,
	r_end: float,
	with_spines: bool,
	with_belly: bool
) -> void:
	var total_segs := pts.size() - 1
	if total_segs <= 0:
		return
	var samples_per_seg := 14
	var prev_center := Vector3i(roundi(pts[0].x), roundi(pts[0].y), roundi(pts[0].z))
	for seg in total_segs:
		var p0 := pts[seg]
		var p1 := pts[seg + 1]
		for si in range(0, samples_per_seg + 1):
			var u := float(si) / float(samples_per_seg)
			var g_u := (float(seg) + u) / float(total_segs)
			var pos := p0.lerp(p1, u)
			var rad := lerpf(r_start, r_end, g_u)
			var cx := roundi(pos.x)
			var cy := roundi(pos.y)
			var cz := roundi(pos.z)
			var cur_c := Vector3i(cx, cy, cz)
			# Guarantee 6-connected spine bridge between adjacent tube slices
			st.line6_g(prev_center, cur_c, &"emerald", 0)
			prev_center = cur_c

			var ir := ceili(rad)
			for dy in range(-ir, ir + 1):
				for dz in range(-ir, ir + 1):
					for dx in range(-ir, ir + 1):
						var dist := Vector3(float(dx), float(dy), float(dz)).length()
						if dist > rad + 0.15:
							continue
						var wx := cx + dx
						var wy := cy + dy
						var wz := cz + dz
						if wy < 0:
							continue
						if with_belly and dy <= -int(floor(rad * 0.45)) and absi(dz) <= ir - 1:
							st.put_g(wx, wy, wz, &"serpent_belly", posmod(wx + wy, 3))
						elif dy >= int(floor(rad * 0.55)) and absi(dz) <= 1:
							st.put_g(wx, wy, wz, &"obsidian", posmod(wx + wy, 2))
						else:
							var scale_pat := posmod(wx + wy * 2 + wz, 4)
							st.put_g(wx, wy, wz, &"emerald", scale_pat)
			# Jagged obsidian dorsal fin spines along upper crest!
			if with_spines and posmod(seg * samples_per_seg + si, 4) == 0 and cy >= 10:
				var spine_h := clampi(roundi(rad * 0.85), 2, 5)
				for sh in range(1, spine_h + 1):
					st.put_g(cx, cy + ir + sh - 1, cz, &"obsidian", 0 if sh < spine_h else 2)
					if sh <= 2:
						st.put_g(cx + 1, cy + ir + sh - 1, cz, &"obsidian", 1)


static func _build_serpent_head(st: _MaritimeBuildState, cx: int, cy: int, cz: int) -> void:
	# Armored Cranium & Upper Snout extending west (-X) from (cx+6 .. cx-14)
	for lx in range(cx - 14, cx + 8):
		var u := clampf(float(cx + 7 - lx) / 21.0, 0.0, 1.0)
		var hw := clampi(int(round(6.2 - u * 3.0)), 3, 6)
		var hh := clampi(int(round(5.5 - u * 2.2)), 3, 6)
		for dz in range(-hw, hw + 1):
			for dy in range(0, hh + 1):
				if absi(dz) == hw and dy == hh:
					continue
				var g: StringName = &"obsidian" if (dy == hh and absi(dz) <= 1) else &"emerald"
				st.put_g(lx, cy + dy, cz + dz, g, posmod(lx + dy + dz, 3))
	# Hinged Open Lower Jaw angled downward revealing fiery maw & ivory fangs!
	for lx in range(cx - 12, cx + 5):
		var u := clampf(float(cx + 4 - lx) / 16.0, 0.0, 1.0)
		var hw := clampi(int(round(5.2 - u * 2.6)), 2, 5)
		var jaw_y := cy - 3 - int(round(u * 4.5))
		for dz in range(-hw, hw + 1):
			for dy in range(-2, 1):
				var g: StringName = &"serpent_belly" if dy == -2 else &"emerald"
				st.put_g(lx, jaw_y + dy, cz + dz, g, posmod(lx + dz, 2))
	# Back hinge connecting upper cranium solidly to lower jaw + glowing gullet core!
	st.fill_box_g(Vector3i(cx + 1, cy - 5, cz - 4), Vector3i(cx + 6, cy + 1, cz + 4), &"emerald", 3)
	st.fill_box_g(Vector3i(cx - 3, cy - 3, cz - 2), Vector3i(cx + 1, cy, cz + 2), &"hot", 1)
	# Ivory Fangs along upper & lower jaw edges (strictly 6-connected to jaw!)
	for fx: int in [cx - 11, cx - 8, cx - 5]:
		st.fill_box_g(Vector3i(fx, cy - 2, cz - 2), Vector3i(fx, cy - 1, cz - 2), &"foam", 2)
		st.fill_box_g(Vector3i(fx, cy - 2, cz + 2), Vector3i(fx, cy - 1, cz + 2), &"foam", 2)
		var u_j := clampf(float(cx + 4 - (fx + 1)) / 16.0, 0.0, 1.0)
		var jy := cy - 3 - int(round(u_j * 4.5))
		st.fill_box_g(Vector3i(fx + 1, jy + 1, cz - 2), Vector3i(fx + 1, jy + 2, cz - 2), &"foam", 2)
		st.fill_box_g(Vector3i(fx + 1, jy + 1, cz + 2), Vector3i(fx + 1, jy + 2, cz + 2), &"foam", 2)
	# Glowing Fiery-Amber Serpent Eyes + Obsidian Brow Ridges!
	for side: int in [-1, 1]:
		st.fill_box_g(Vector3i(cx - 5, cy + 2, cz + side * 5), Vector3i(cx - 3, cy + 3, cz + side * 5), &"serpent_eye", 0)
		st.put_g(cx - 4, cy + 2, cz + side * 6, &"serpent_eye", 1)
		st.fill_box_g(Vector3i(cx - 6, cy + 4, cz + side * 4), Vector3i(cx - 2, cy + 5, cz + side * 5), &"obsidian", 0)
		# Swept-back curved obsidian Leviathan Horns!
		st.line6_g(Vector3i(cx + 2, cy + 5, cz + side * 4), Vector3i(cx + 14, cy + 13, cz + side * 8), &"obsidian", 1)
		st.line6_g(Vector3i(cx + 2, cy + 4, cz + side * 4), Vector3i(cx + 13, cy + 12, cz + side * 8), &"obsidian", 0)
		# Swept obsidian cheek fins
		st.line6_g(Vector3i(cx + 3, cy + 1, cz + side * 5), Vector3i(cx + 11, cy + 3, cz + side * 9), &"emerald", 2)
	st.add_light(Vector3(st.wp(cx - 6, cy + 1, cz)), &"FIRE", 1.8, 9.0)


static func _build_weathered_wreck_spar(st: _MaritimeBuildState, cx: int, fy: int, cz: int) -> void:
	# Broken ship keel & curved timber hull ribs jutting diagonally from the churning sea trough!
	st.fill_timber_box(Vector3i(cx - 6, fy, cz - 4), Vector3i(cx + 14, fy + 7, cz + 5), false, &"doak")
	for rx in range(cx - 4, cx + 14, 4):
		st.line6_g(Vector3i(rx, fy + 5, cz - 4), Vector3i(rx - 1, fy + 13, cz - 8), &"doak", 0)
		st.line6_g(Vector3i(rx, fy + 5, cz + 5), Vector3i(rx - 1, fy + 12, cz + 9), &"oak", 1)
	# Tilted splintered mainmast spar rising dramatically out of the wreck (3x3 thick shaft!)
	var base := Vector3i(cx + 3, fy + 5, cz)
	var tip := Vector3i(cx + 18, fy + 40, cz - 6)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			if absi(dx) == 1 and absi(dz) == 1:
				continue
			st.line6_g(base + Vector3i(dx, 0, dz), tip + Vector3i(dx, 0, dz), &"doak" if dx == 0 else &"oak", 0)
	# Canted broken yardarm crossed near upper spar + tattered shredded canvas sail strips!
	var y_l := Vector3i(cx + 12, fy + 33, cz - 14)
	var y_r := Vector3i(cx + 17, fy + 26, cz + 4)
	st.line6_g(y_l, y_r, &"oak", 0)
	st.line6_g(y_l + Vector3i(0, 1, 0), y_r + Vector3i(0, 1, 0), &"doak", 0)
	# Tattered wind-whipped sail ribbons hanging strictly 6-connected down from the canted yardarm!
	for si in 10:
		var t := float(si) / 9.0
		var sy := Vector3i(roundi(lerpf(y_l.x, y_r.x, t)), roundi(lerpf(y_l.y, y_r.y, t)), roundi(lerpf(y_l.z, y_r.z, t)))
		var drop := 6 + posmod(si * 5 + 3, 9)
		var g: StringName = &"sail_blue" if posmod(si, 3) == 0 else &"canvas"
		for dy in range(1, drop + 1):
			var blow := dy / 3
			st.line6_g(Vector3i(sy.x - (dy - 1) / 3, sy.y - (dy - 1), sy.z), Vector3i(sy.x - blow, sy.y - dy, sy.z), g, posmod(si + dy, 2))
	# Snapped rope shroud connecting spar down into the hull ribs
	st.line6_g(Vector3i(cx + 13, fy + 30, cz - 4), Vector3i(cx - 2, fy + 11, cz - 7), &"rope", 0)
	# Salvageable brass-bound sea-chest & banded barrel wedged securely onto the wreck timbers!
	_build_cargo_crate(st, cx + 6, fy + 8, cz - 2, 7, 5, 6, &"oak", &"iron", &"gold")
	_build_banded_barrel(st, cx - 2, fy + 8, cz + 1, 3, 6, &"doak", &"iron")


static func _build_river_ferry_barge(st: _MaritimeBuildState, x0: int, fy: int, z0: int) -> void:
	var blen := 42
	var bwid := 34
	# Flat-bottomed broad oak river scow resting solidly on water (y = 0..2 hull bottom, y = 3 plank deck)
	st.fill_timber_box(Vector3i(x0, fy, z0), Vector3i(x0 + blen - 1, fy + 2, z0 + bwid - 1), false, &"doak")
	for lx in range(x0, x0 + blen):
		for lz in range(z0, z0 + bwid):
			st.put_g(lx, fy + 3, lz, &"plank", posmod(lx / 4 + lz, 3))
	# Sloped hinged bow & stern loading ramp aprons (west toward slipway, east toward far bank)
	for step in range(1, 6):
		var ry := maxi(0, fy + 4 - step / 2)
		st.fill_timber_box(Vector3i(x0 - step, fy, z0 + 4), Vector3i(x0 - step, ry, z0 + bwid - 5), false, &"plank")
		st.fill_timber_box(Vector3i(x0 + blen - 1 + step, fy, z0 + 4), Vector3i(x0 + blen - 1 + step, ry, z0 + bwid - 5), false, &"plank")
	# Raised timber side gunwales & vertical stanchion rail posts along north & south sides!
	for side_z: int in [z0, z0 + bwid - 2]:
		st.fill_timber_box(Vector3i(x0, fy + 4, side_z), Vector3i(x0 + blen - 1, fy + 8, side_z + 1), false, &"oak")
		for px in range(x0 + 2, x0 + blen - 1, 9):
			st.fill_timber_box(Vector3i(px, fy + 4, side_z), Vector3i(px + 1, fy + 13, side_z + 1), true, &"doak")
		st.fill_timber_box(Vector3i(x0 + 2, fy + 12, side_z), Vector3i(x0 + blen - 3, fy + 13, side_z + 1), false, &"oak")
	# Tall North Pulley Guide-Mast anchoring the ferry barge to the overhead guide rope!
	var pmx := x0 + blen / 2 - 1
	st.fill_timber_box(Vector3i(pmx - 1, fy + 3, z0 + 1), Vector3i(pmx + 1, fy + 24, z0 + 3), true, &"doak")
	st.line6_g(Vector3i(pmx - 7, fy + 8, z0 + 2), Vector3i(pmx - 1, fy + 20, z0 + 2), &"oak", 0)
	st.line6_g(Vector3i(pmx + 7, fy + 8, z0 + 2), Vector3i(pmx + 1, fy + 20, z0 + 2), &"oak", 0)
	st.fill_box_g(Vector3i(pmx - 1, fy + 23, z0 + 1), Vector3i(pmx + 1, fy + 25, z0 + 3), &"iron", 1)
	# Passenger bench, cargo crates, salt barrel & coiled ferry rope on barge deck!
	st.fill_timber_box(Vector3i(x0 + 8, fy + 4, z0 + bwid - 8), Vector3i(x0 + 30, fy + 7, z0 + bwid - 4), false, &"plank")
	_build_cargo_crate(st, x0 + 8, fy + 4, z0 + 6, 9, 7, 8, &"plank", &"iron", &"brass")
	_build_banded_barrel(st, x0 + 24, fy + 4, z0 + 10, 3, 7, &"oak", &"iron")
	st.fill_box_g(Vector3i(x0 + 31, fy + 4, z0 + 7), Vector3i(x0 + 35, fy + 6, z0 + 11), &"rope", 0)
	# Wake foam lines trailing behind barge
	for lx in range(x0 - 2, x0 + blen + 2, 3):
		st.put_g(lx, fy, z0 - 1, &"foam", posmod(lx, 2))
		st.put_g(lx, fy, z0 + bwid, &"foam", posmod(lx + 1, 2))


static func _build_ferry_stanchion_tower(st: _MaritimeBuildState, x0: int, fy: int, z0: int, with_capstan: bool) -> void:
	# Dressed-stone plinth + twin A-frame heavy oak stanchion posts + overhead crossbeam + iron pulley wheel!
	st.fill_box_g(Vector3i(x0 - 1, fy - 1, z0 - 1), Vector3i(x0 + 9, fy + 3, z0 + 9), &"found", 0)
	st.fill_timber_box(Vector3i(x0 + 3, fy + 3, z0), Vector3i(x0 + 5, fy + 26, z0 + 2), true, &"doak")
	st.fill_timber_box(Vector3i(x0 + 3, fy + 3, z0 + 6), Vector3i(x0 + 5, fy + 26, z0 + 8), true, &"doak")
	# Side A-frame braces
	st.line6_g(Vector3i(x0, fy + 4, z0 + 4), Vector3i(x0 + 4, fy + 22, z0 + 4), &"oak", 0)
	st.line6_g(Vector3i(x0 + 8, fy + 4, z0 + 4), Vector3i(x0 + 4, fy + 22, z0 + 4), &"oak", 0)
	# Overhead timber cross-head & iron rope sheave at y = fy + 23..26!
	st.fill_timber_box(Vector3i(x0 + 2, fy + 23, z0 - 1), Vector3i(x0 + 6, fy + 26, z0 + 9), false, &"oak")
	st.fill_box_g(Vector3i(x0 + 3, fy + 22, z0 + 3), Vector3i(x0 + 5, fy + 25, z0 + 5), &"iron", 1)
	if with_capstan:
		# Rope winch capstan wheel on west side
		st.fill_timber_box(Vector3i(x0, fy + 8, z0 + 3), Vector3i(x0 + 4, fy + 11, z0 + 5), false, &"plank")
		st.fill_box_g(Vector3i(x0 + 1, fy + 8, z0 + 2), Vector3i(x0 + 3, fy + 11, z0 + 6), &"rope", 0)


static func _build_ferry_toll_lantern_post(st: _MaritimeBuildState, x0: int, fy: int, z0: int) -> void:
	# Small timber-roofed ferryman's toll kiosk + painted fare sign + tall glowing brass toll lantern!
	st.fill_box_g(Vector3i(x0, fy - 1, z0), Vector3i(x0 + 10, fy + 1, z0 + 10), &"ashlar", 0)
	for px: int in [x0 + 1, x0 + 8]:
		for pz: int in [z0 + 1, z0 + 8]:
			st.fill_timber_box(Vector3i(px, fy + 1, pz), Vector3i(px + 1, fy + 16, pz + 1), true, &"doak")
	# Counter box & coin strongbox
	st.fill_timber_box(Vector3i(x0 + 1, fy + 2, z0 + 1), Vector3i(x0 + 9, fy + 7, z0 + 9), false, &"plank")
	st.fill_box_g(Vector3i(x0 + 4, fy + 8, z0 + 3), Vector3i(x0 + 7, fy + 10, z0 + 6), &"brass", 1)
	# Pitched wooden shingle roof over toll post
	for s in range(0, 5):
		st.fill_box_g(Vector3i(x0 - 1 + s, fy + 16 + s, z0 - 1), Vector3i(x0 + 11 - s, fy + 16 + s, z0 + 11), &"shingle", s % 2)
	# Tall Toll Lantern Gibbet Arm extending north over the slipway!
	var lx := x0 + 5
	var lz := z0 + 1
	st.fill_timber_box(Vector3i(lx, fy + 16, lz), Vector3i(lx + 1, fy + 27, lz + 1), true, &"doak")
	st.fill_box_g(Vector3i(lx, fy + 26, lz - 5), Vector3i(lx + 1, fy + 27, lz + 1), &"iron", 0)
	st.fill_box_g(Vector3i(lx - 1, fy + 22, lz - 5), Vector3i(lx + 2, fy + 25, lz - 2), &"lamp", 0)
	st.fill_box_g(Vector3i(lx - 1, fy + 21, lz - 5), Vector3i(lx + 2, fy + 21, lz - 2), &"brass", 2)
	st.add_light(Vector3(st.wp(lx, fy + 23, lz - 4)), &"LAMP", 1.8, 9.0)


static func _build_wine_amphora(st: _MaritimeBuildState, cx: int, fy: int, cz: int) -> void:
	# Sculpted Mediterranean-style terracotta wine amphora (pointed foot, bulbous belly, neck & twin handles!)
	st.fill_box_g(Vector3i(cx - 1, fy, cz - 1), Vector3i(cx + 1, fy + 1, cz + 1), &"amphora", 1)
	st.fill_box_g(Vector3i(cx - 2, fy + 2, cz - 2), Vector3i(cx + 2, fy + 5, cz + 2), &"amphora", 0)
	st.fill_box_g(Vector3i(cx - 1, fy + 6, cz - 1), Vector3i(cx + 1, fy + 7, cz + 1), &"amphora", 2)
	st.put_g(cx, fy + 8, cz, &"amphora", 0)
	st.put_g(cx, fy + 9, cz, &"doak", 0) # cork wax seal
	# Twin clay amphora handles (strictly 6-connected to belly & neck!)
	st.fill_box_g(Vector3i(cx - 2, fy + 5, cz), Vector3i(cx - 2, fy + 7, cz), &"amphora", 1)
	st.put_g(cx - 1, fy + 7, cz, &"amphora", 1)
	st.fill_box_g(Vector3i(cx + 2, fy + 5, cz), Vector3i(cx + 2, fy + 7, cz), &"amphora", 1)
	st.put_g(cx + 1, fy + 7, cz, &"amphora", 1)


static func _build_cargo_crate(st: _MaritimeBuildState, x0: int, fy: int, z0: int, sx: int, sy: int, sz: int, wood_g: StringName, iron_g: StringName, brass_g: StringName) -> void:
	for y in range(fy, fy + sy):
		for lz in range(z0, z0 + sz):
			for lx in range(x0, x0 + sx):
				var edge_x := (lx == x0 or lx == x0 + sx - 1)
				var edge_y := (y == fy or y == fy + sy - 1)
				var edge_z := (lz == z0 or lz == z0 + sz - 1)
				var edges := int(edge_x) + int(edge_y) + int(edge_z)
				if edges >= 2:
					st.put_g(lx, y, lz, iron_g, 0)
				else:
					st.put_g(lx, y, lz, wood_g, posmod(lx + y + lz, 2))
	st.put_g(x0 + sx / 2, fy + sy - 2, z0 + sz - 1, brass_g, 1)


static func _build_banded_barrel(st: _MaritimeBuildState, cx: int, fy: int, cz: int, rad: int, hgt: int, wood_g: StringName, iron_g: StringName) -> void:
	for dy in range(0, hgt):
		var is_hoop := (dy == 1 or dy == hgt - 2)
		var r := float(rad) - (0.35 if (dy == 0 or dy == hgt - 1) else 0.0)
		for dz in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				if Vector2(dx, dz).length() <= r + 0.15:
					st.put_g(cx + dx, fy + dy, cz + dz, iron_g if is_hoop else wood_g, posmod(dx + dz, 2))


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
		if av is Vector3i:
			new_anchors[ak] = _rot_world_pt(av, s_origin, canon_lot, d_origin, facing)
		else:
			new_anchors[ak] = av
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
	}
	ctx.update(RealmRng.canonical_json(meta).to_utf8_buffer())
	return ctx.finish().hex_encode()


# ===================================================================== Internal Build State

class _MaritimeBuildState:
	var vol: VoxelVolume
	var pal: VoxelPalette
	var prof: Dictionary
	var plan: Dictionary
	var origin: Vector3i
	var lot: Vector3i
	var mats: Dictionary

	var door_world_pos: Vector3i
	var door_facing := Vector3i(0, 0, 1)
	var walk_start_world: Vector3i
	var walk_target_world: Vector3i
	var walk_waypoints_world: Array[Vector3i] = []
	var anchors := {}
	var interactables: Array = []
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
		walk_start_world = o + Vector3i(12, 0, ls.z - 12)
		walk_target_world = o + Vector3i(ls.x - 12, 0, 12)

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

	func fill_water_base(surface_group: StringName, deep_group: StringName, seed_v: int) -> void:
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if ly == -1:
						var h := VoxelVolume.hash3(lx / 3 + seed_v, 7, lz / 3)
						var idx := 2 if h > 0.78 else (1 if h > 0.42 else 0)
						put_g(lx, ly, lz, surface_group, idx)
					elif ly >= -3:
						put_g(lx, ly, lz, deep_group, 1)
					else:
						put_g(lx, ly, lz, deep_group, 0)

	func add_light(world_pos: Vector3, kind := &"LAMP", energy := 1.4, rng := 6.0) -> void:
		lights.append({"pos": world_pos, "kind": kind, "energy": energy, "range": rng})

	func finalize() -> Dictionary:
		var res := {
			"ok": true,
			"diorama_id": plan["diorama_id"],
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
			"walk_start_world": walk_start_world,
			"walk_target_world": walk_target_world,
			"walk_waypoints_world": walk_waypoints_world,
			"anchors": anchors,
			"interactables": interactables,
			"lights": lights,
		}
		res["hash"] = MaritimeVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
