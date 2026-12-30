class_name M9Structures
extends RefCounted
## M9 Magic & Alchemy Structures Builder (`academy` and `alchemist`, native in `game/`).
## Built natively on canonical `M4BiomeData`, `Masonry`, `VoxelPalette`, `DataRoot`, and `RealmRng`.
## Matches the canonical `SiteDescriptor` contract of `M4StructureBuilder` & `M5StructureBuilder`:
##   - `plan_for(b: Dictionary, ctx: Dictionary = {}) -> Dictionary`
##   - `build(plan: Dictionary, world: VoxelVolume, origin: Vector3i) -> Dictionary`
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded foundation pad)
##   - 0 lot overflow (strictly inside `[origin, origin + lot_size)` horizontally & `[origin.y - GROUND_PAD_DEPTH, origin.y + lot_size.y)` vertically)
##   - 4-way cardinal facing (`+Z`, `-Z`, `+X`, `-X`) with exact anchor/floor/stair/slot/light transforms
##   - 100% capsule walkability (CAP_H=26, CAP_R=4.5, STEP_MAX=4; doorways >=18x34; stairs 16w, 4r/5g)

const ALL_TYPES: Array[StringName] = [
	&"academy",
	&"alchemist",
]

const TYPE_ALIASES := {
	&"mages_academy": &"academy",
	&"mage_tower": &"academy",
	&"alchemist_lab": &"alchemist",
	&"apothecary": &"alchemist",
}

## Canonical (+Z south-facing) per-type lot dimensions (x, height, z) in voxels (1/16 m).
const LOT_SIZES := {
	&"academy": Vector3i(144, 156, 128),
	&"alchemist": Vector3i(116, 132, 108),
}

const GROUND_PAD_DEPTH := 12
const STAIR_WIDTH := 16
const STAIR_RISER := 4
const STAIR_GOING := 5
const UPPER_FLOOR_Y := 40


static func canonical_type(raw_type: Variant) -> StringName:
	var s := str(raw_type).strip_edges().to_lower()
	var sn := StringName(s)
	if TYPE_ALIASES.has(sn):
		return TYPE_ALIASES[sn]
	if sn in ALL_TYPES:
		return sn
	return &"academy"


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


static func plan_for(b: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var raw_t: Variant = b.get("type", b.get("role", &"academy"))
	var stype := canonical_type(raw_t)
	var raw_biome: Variant = ctx.get("biome", b.get("biome", &"temperate_meadow"))
	var biome := StringName(str(raw_biome).strip_edges().to_lower())
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = &"temperate_meadow"

	var raw_culture: Variant = ctx.get("culture", b.get("culture", b.get("style_culture", null)))
	var cmap: Dictionary = ctx.get("culture_map", {})
	var culture_ovr := M4BiomeData.resolve_culture_id(raw_culture, biome, cmap)
	var data_dir := str(ctx.get("data_dir", ""))
	var prof := M4BiomeData.profile(biome, culture_ovr, data_dir)

	var b_seed: int
	if b.has("seed"):
		b_seed = int(b["seed"])
	elif b.has("plan_seed"):
		b_seed = int(b["plan_seed"])
	else:
		b_seed = int(ctx.get("seed", 909)) + int(b.get("id", 0)) * 7919

	var raw_wealth: Variant = b.get("wealth", ctx.get("wealth", &"common"))
	var wealth := StringName(str(raw_wealth).strip_edges().to_lower())
	if not (wealth in [&"poor", &"common", &"wealthy"]):
		wealth = &"common"

	var raw_law := str(b.get("magic_law", ctx.get("magic_law", "licensed"))).strip_edges().to_lower()
	var magic_law := "licensed"
	if raw_law in ["free", "permitted"]:
		magic_law = "free"
	elif raw_law in ["restricted", "feared", "restricted_dark"]:
		magic_law = "restricted"
	elif raw_law in ["outlawed", "banned"]:
		magic_law = "outlawed"

	var condition := clampi(int(b.get("condition", ctx.get("condition", 100))), 0, 100)
	var facing := _quantize_facing(b.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(stype, Vector3i(116, 132, 108))
	var rotated_default := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var lot_sz: Vector3i = rotated_default
	var custom_lot: Variant = b.get("lot_size", ctx.get("lot_size", null))
	if custom_lot is Vector3i:
		var cl: Vector3i = custom_lot
		if cl.x > 0 and cl.y > 0 and cl.z > 0:
			lot_sz = cl

	return {
		version = 2,
		id = int(b.get("id", 0)),
		type = stype,
		role = &"school" if stype == &"academy" else &"workshop",
		biome = biome,
		culture = prof.culture,
		variant = StringName(magic_law),
		magic_law = magic_law,
		seed = b_seed,
		facing = facing,
		wealth = wealth,
		condition = condition,
		lot_size = lot_sz,
		canon_lot_size = canon_lot,
		ground_pad_depth = GROUND_PAD_DEPTH,
		data_dir = data_dir,
		staffed = true,
	}


static func build(plan: Dictionary, world: VoxelVolume, origin: Vector3i) -> Dictionary:
	var stype := canonical_type(plan.get("type", &"academy"))
	var biome: StringName = plan.get("biome", &"temperate_meadow")
	var culture: Variant = plan.get("culture", &"")
	var data_dir: String = str(plan.get("data_dir", ""))
	var prof := M4BiomeData.profile(biome, culture, data_dir)

	var bound := M4BiomeData.bind_palette_to_volume(world, prof)
	var pal: VoxelPalette = bound.palette
	prof.palette = pal
	prof.materials = bound.materials

	var facing := _quantize_facing(plan.get("facing", Vector3i(0, 0, 1)))
	var canon_lot: Vector3i = LOT_SIZES.get(stype, Vector3i(116, 132, 108))
	var default_rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var dest_lot: Vector3i = plan.get("lot_size", default_rot_lot)

	# Clear destination lot above-ground air cleanly before building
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
		var st := _BuildCtx.new(world, pal, prof, plan, origin, canon_lot)
		_dispatch_build(stype, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 4, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _BuildCtx.new(stage_vol, pal, prof, plan, s_origin, canon_lot)
	_dispatch_build(stype, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_build(stype: StringName, st: _BuildCtx) -> void:
	match stype:
		&"academy":
			_build_academy(st)
		&"alchemist":
			_build_alchemist(st)


# ===================================================================== Build Context (Strict Lot Clipping + 6-Connected Primitives)

class _BuildCtx extends RefCounted:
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
	var floors: Array[Dictionary] = []
	var stair_links: Array[Dictionary] = []
	var room_slots: Dictionary = {}
	var anchors: Dictionary = {}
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
		for fb: StringName in fallbacks:
			if pal.groups.has(fb):
				return fb
		return &"stone"

	func shade(group: StringName, idx: int) -> int:
		if not pal.groups.has(group):
			group = &"stone"
		var g: Array = pal.groups[group]
		return int(g[clampi(idx, 0, g.size() - 1)])

	func pick_g(group: StringName, p: Vector3i) -> int:
		if not pal.groups.has(group):
			group = &"stone"
		return pal.pick(group, p.x, p.y, p.z)

	func put_w(p: Vector3i, id: int) -> void:
		if in_lot(p):
			vol.set_voxel(p.x, p.y, p.z, id)

	func put(lx: int, ly: int, lz: int, id: int) -> void:
		put_w(wp(lx, ly, lz), id)

	func put_g(lx: int, ly: int, lz: int, group: StringName, idx := -1) -> void:
		var p := wp(lx, ly, lz)
		if not in_lot(p):
			return
		var id := pick_g(group, p) if idx < 0 else shade(group, idx)
		vol.set_voxel(p.x, p.y, p.z, id)

	func put_ashlar(lx: int, ly: int, lz: int, group := &"") -> void:
		var p := wp(lx, ly, lz)
		if not in_lot(p):
			return
		var gn := group if group != &"" else grp(&"plinth", [&"ashlar", &"stone"])
		var id := Masonry.ashlar(pal, p.x, p.y, p.z, gn) if pal.groups.has(&"mortar") else pick_g(gn, p)
		vol.set_voxel(p.x, p.y, p.z, id)

	func fill_box_g(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, group: StringName, idx := -1) -> void:
		for y in range(mini(y0, y1), maxi(y0, y1) + 1):
			for z in range(mini(z0, z1), maxi(z0, z1) + 1):
				for x in range(mini(x0, x1), maxi(x0, x1) + 1):
					put_g(x, y, z, group, idx)

	func fill_box_ashlar(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, group := &"") -> void:
		for y in range(mini(y0, y1), maxi(y0, y1) + 1):
			for z in range(mini(z0, z1), maxi(z0, z1) + 1):
				for x in range(mini(x0, x1), maxi(x0, x1) + 1):
					put_ashlar(x, y, z, group)

	func clear_box(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int) -> void:
		for y in range(mini(y0, y1), maxi(y0, y1) + 1):
			for z in range(mini(z0, z1), maxi(z0, z1) + 1):
				for x in range(mini(x0, x1), maxi(x0, x1) + 1):
					put(x, y, z, 0)

	func build_foundation_pad(surface_group: StringName) -> void:
		var sub_g := grp(&"sub", [&"dirt", &"stone"])
		for y in range(-GROUND_PAD_DEPTH, 0):
			for z in range(0, lot.z):
				for x in range(0, lot.x):
					put_g(x, y, z, surface_group if y == -1 else sub_g)

	func add_slot(kind: StringName, id: StringName, lx: int, ly: int, lz: int, facing_dir: Vector3i, floor_id: StringName, room_id: StringName) -> void:
		if not room_slots.has(kind):
			room_slots[kind] = []
		(room_slots[kind] as Array).append({
			id = id,
			pos = wp(lx, ly, lz),
			facing = facing_dir,
			floor = floor_id,
			room = room_id,
		})

	func add_light(lx: int, ly: int, lz: int, color: Color, energy: float = 1.4, range_m: float = 4.5) -> void:
		var p := wp(lx, ly, lz)
		lights.append({pos = Vector3(p) + Vector3(0.5, 0.5, 0.5), color = color, energy = energy, range = range_m})

	## Builds a guaranteed walkable, 6-connected solid staircase rising from y=0 to y=UPPER_FLOOR_Y.
	## 9 solid steps (heights 4..36) step directly onto the y=40 upper floor slab (dy=+4 <= STEP_MAX).
	func build_stair_x(x_start: int, z0: int, width: int, dir_x: int, mat_group: StringName, rail_group: StringName) -> Dictionary:
		var steps := (UPPER_FLOOR_Y / STAIR_RISER) - 1  # 9 treads (y=4..36), stepping +4 onto y=40 slab!
		var well_x0 := mini(x_start, x_start + (steps * STAIR_GOING - 1) * dir_x)
		var well_x1 := maxi(x_start, x_start + (steps * STAIR_GOING - 1) * dir_x)
		# Open stairwell hole in the upper floor slab FIRST so treads & top step are NEVER erased!
		clear_box(well_x0, UPPER_FLOOR_Y - 2, z0, well_x1, UPPER_FLOOR_Y + 34, z0 + width - 1)

		var path_pts: Array[Vector3i] = []
		var z_mid := z0 + (width - 1) / 2
		for s in steps:
			var step_top_y := (s + 1) * STAIR_RISER - 1
			var sx0 := x_start + s * STAIR_GOING * dir_x
			var sx1 := sx0 + (STAIR_GOING - 1) * dir_x
			var lo_x := mini(sx0, sx1)
			var hi_x := maxi(sx0, sx1)
			# Solid grounded under-support from y=0 up to step_top_y (0 floaters!)
			fill_box_g(lo_x, 0, z0, hi_x, step_top_y, z0 + width - 1, mat_group)
			# Clear generous headroom >= 34 voxels above every tread
			clear_box(lo_x, step_top_y + 1, z0, hi_x, step_top_y + 34, z0 + width - 2)
			# Outer side curb handrail on z = z0 + width - 1 (grounded directly onto step)
			fill_box_g(lo_x, step_top_y + 1, z0 + width - 1, hi_x, step_top_y + 9, z0 + width - 1, rail_group, 0)
			path_pts.append(wp((lo_x + hi_x) / 2, step_top_y + 1, z_mid))

		var foot_x := x_start - 5 * dir_x
		var top_x := x_start + steps * STAIR_GOING * dir_x + 5 * dir_x
		return {
			from_floor = &"ground",
			to_floor = &"upper",
			foot = wp(foot_x, 0, z_mid),
			top = wp(top_x, UPPER_FLOOR_Y, z_mid),
			dir = Vector3i(dir_x, 0, 0),
			width = width,
			riser = STAIR_RISER,
			going = STAIR_GOING,
			well = Rect2i(origin.x + well_x0, origin.z + z0, well_x1 - well_x0 + 1, width),
			path = path_pts,
		}

	func finalize() -> Dictionary:
		var res := {
			type = plan.type,
			biome = plan.biome,
			culture = plan.culture,
			variant = plan.variant,
			magic_law = plan.magic_law,
			seed = plan.seed,
			lot_origin = origin,
			lot_size = lot,
			door_world_pos = door_world_pos,
			door_facing = door_facing,
			floors = floors,
			stair_links = stair_links,
			room_slots = room_slots,
			anchors = anchors,
			ops_placed = ops_placed,
			lights = lights,
			palette = pal,
			footprint = Rect2i(origin.x, origin.z, lot.x, lot.z),
			bounds = AABB(Vector3(origin.x, origin.y - GROUND_PAD_DEPTH, origin.z), Vector3(lot.x, lot.y + GROUND_PAD_DEPTH, lot.z)),
			hash = "",
		}
		res.hash = M9Structures._compute_world_hash(vol, origin, lot, res)
		return res


# ===================================================================== 1. ACADEMY (M9 Urban Civic / Arcane Guild Seat)

static func _build_academy(st: _BuildCtx) -> void:
	var ground_g := st.grp(&"ground", [&"grass", &"dirt"])
	var path_g := st.grp(&"path", [&"cobble", &"path", &"stone"])
	var stone_g := st.grp(&"plinth", [&"ashlar", &"stone"])
	var dstone_g := st.grp(&"dstone", [&"dstone", &"cobble", &"stone"])
	var timber_g := st.grp(&"timber", [&"oak", &"wood"])
	var plank_g := st.grp(&"floor", [&"plank", &"wood"])
	var plaster_g := st.grp(&"plaster", [&"whitewash", &"plast", &"stone"])
	var roof_g := st.grp(&"roof", [&"slate", &"tile", &"shingle", &"thatch"])
	var ridge_g := st.grp(&"ridge", [&"sridge", &"dstone", &"oak"])
	var lamp_g := st.grp(&"lamp", [&"lamp", &"glass"])
	var pane_g := st.grp(&"pane", [&"pane", &"lamp"])
	var iron_g := st.grp(&"iron", [&"iron", &"dark"])
	var accent_g := st.grp(&"door", [&"rpaint", &"paint", &"tunic"])
	var gold_g := st.grp(&"straw", [&"straw", &"ochre", &"lamp"])
	var law := String(st.plan.get("magic_law", "licensed"))

	# 1. Grounded foundation pad & flagstone courtyard paving
	st.build_foundation_pad(ground_g)
	st.fill_box_g(12, -1, 14, 131, -1, 125, path_g)
	st.fill_box_g(58, -1, 114, 85, -1, 127, path_g)

	# 2. Main North Scholar's Hall (x: 16..127, z: 14..60, 2 storeys -> y: 0..80)
	var hx0 := 16
	var hx1 := 127
	var hz0 := 14
	var hz1 := 60
	var wall_t := 4
	var hall_h := 80

	# Solid perimeter masonry walls (ashlar lower storey, ashlar + dressed plaster/timber upper storey)
	st.fill_box_ashlar(hx0, 0, hz0, hx1, UPPER_FLOOR_Y - 1, hz0 + wall_t - 1, stone_g)
	st.fill_box_ashlar(hx0, 0, hz1 - wall_t + 1, hx1, UPPER_FLOOR_Y - 1, hz1, stone_g)
	st.fill_box_ashlar(hx0, 0, hz0, hx0 + wall_t - 1, UPPER_FLOOR_Y - 1, hz1, stone_g)
	st.fill_box_ashlar(hx1 - wall_t + 1, 0, hz0, hx1, UPPER_FLOOR_Y - 1, hz1, stone_g)

	# Upper storey walls (y: 40..79)
	st.fill_box_g(hx0, UPPER_FLOOR_Y, hz0, hx1, hall_h - 1, hz0 + wall_t - 1, plaster_g)
	st.fill_box_g(hx0, UPPER_FLOOR_Y, hz1 - wall_t + 1, hx1, hall_h - 1, hz1, plaster_g)
	st.fill_box_g(hx0, UPPER_FLOOR_Y, hz0, hx0 + wall_t - 1, hall_h - 1, hz1, plaster_g)
	st.fill_box_g(hx1 - wall_t + 1, UPPER_FLOOR_Y, hz0, hx1, hall_h - 1, hz1, plaster_g)

	# Heavy corner stone quoins & horizontal stringcourse belt at y=38..40
	st.fill_box_g(hx0, UPPER_FLOOR_Y - 2, hz0, hx1, UPPER_FLOOR_Y, hz0 + wall_t - 1, dstone_g)
	st.fill_box_g(hx0, UPPER_FLOOR_Y - 2, hz1 - wall_t + 1, hx1, UPPER_FLOOR_Y, hz1, dstone_g)
	st.fill_box_g(hx0, UPPER_FLOOR_Y - 2, hz0, hx0 + wall_t - 1, UPPER_FLOOR_Y, hz1, dstone_g)
	st.fill_box_g(hx1 - wall_t + 1, UPPER_FLOOR_Y - 2, hz0, hx1, UPPER_FLOOR_Y, hz1, dstone_g)
	for cx: int in [hx0, hx1 - 4]:
		for cz: int in [hz0, hz1 - 4]:
			st.fill_box_ashlar(cx, 0, cz, cx + 4, hall_h - 1, cz + 4, dstone_g)

	# Timber bay pilasters along south courtyard facade
	for bx: int in [36, 56, 86, 106]:
		st.fill_box_g(bx, UPPER_FLOOR_Y, hz1 - 3, bx + 2, hall_h - 1, hz1, timber_g)
		st.fill_box_g(bx, UPPER_FLOOR_Y, hz0, bx + 2, hall_h - 1, hz0 + 3, timber_g)

	# Ground interior plank floor (y = -1) & upper floor timber slab (y = 38..39)
	st.fill_box_g(hx0 + wall_t, -1, hz0 + wall_t, hx1 - wall_t, -1, hz1 - wall_t, plank_g)
	st.fill_box_g(hx0 + wall_t, UPPER_FLOOR_Y - 2, hz0 + wall_t, hx1 - wall_t, UPPER_FLOOR_Y - 1, hz1 - wall_t, plank_g)

	# Wide central arched doorway from courtyard into Scholar's Hall (x: 62..81, y: 0..35, z: 57..60)
	st.clear_box(62, 0, hz1 - wall_t + 1, 81, 35, hz1)
	# Voussoir arch surround (solidly connected to masonry jambs)
	st.fill_box_g(60, 0, hz1 - wall_t, 61, 36, hz1, dstone_g)
	st.fill_box_g(82, 0, hz1 - wall_t, 83, 36, hz1, dstone_g)
	st.fill_box_g(60, 36, hz1 - wall_t, 83, 37, hz1, dstone_g)

	# Lancet windows along Scholar's Hall front & back (glowing warm amber glass recessed into solid mullions)
	for wx: int in [44, 96, 114]:
		for wy0: int in [12, 50]:
			st.fill_box_g(wx - 1, wy0 - 1, hz1 - 3, wx + 6, wy0 + 18, hz1, dstone_g)
			st.fill_box_g(wx, wy0, hz1 - 2, wx + 5, wy0 + 16, hz1 - 1, pane_g, 0)
			st.fill_box_g(wx + 2, wy0, hz1 - 2, wx + 3, wy0 + 16, hz1 - 1, iron_g, 0)  # mullion
			st.clear_box(wx, wy0, hz1, wx + 5, wy0 + 16, hz1)
	for wx: int in [44, 70, 96]:
		st.fill_box_g(wx - 1, 49, hz0, wx + 6, 68, hz0 + 3, dstone_g)
		st.fill_box_g(wx, 50, hz0 + 1, wx + 5, 66, hz0 + 2, pane_g, 0)

	# Pitched gabled roof over Scholar's Hall (steps 1:1 with 1-voxel overlap so 100% 6-connected!)
	var roof_span := (hz1 - hz0) / 2 + 3  # 26
	for step in range(0, roof_span + 1):
		var ry := hall_h + step
		var rz_n := hz0 - 2 + step
		var rz_s := hz1 + 2 - step
		if rz_n > rz_s:
			break
		if ry >= st.lot.y - 2:
			break
		# Fill solid gable end triangles at x = hx0..hx0+3 and hx1-3..hx1
		st.fill_box_g(hx0, ry, rz_n, hx0 + 3, ry, rz_s, plaster_g)
		st.fill_box_g(hx1 - 3, ry, rz_n, hx1, ry, rz_s, plaster_g)
		# Sloped roof planes (2 voxels thick vertically for guaranteed 6-connectivity!)
		var rmat := ridge_g if rz_s - rz_n <= 2 else roof_g
		st.fill_box_g(hx0 - 1, ry, rz_n, hx1 + 1, mini(st.lot.y - 1, ry + 1), mini(rz_s, rz_n + 1), rmat)
		st.fill_box_g(hx0 - 1, ry, maxi(rz_n, rz_s - 1), hx1 + 1, mini(st.lot.y - 1, ry + 1), rz_s, rmat)

	# 3. Round Arcane Stone Tower on NW Corner (cx=28, cz=30, outer_r=16, height=114 + conical spire to 144!)
	var tcx := 28
	var tcz := 30
	var tr_out := 15
	var tr_in := 11
	var tower_h := 114
	for y in range(0, tower_h):
		for dz in range(-tr_out, tr_out + 1):
			for dx in range(-tr_out, tr_out + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= tr_out * tr_out and d2 >= tr_in * tr_in:
					var is_band := (y % 28 == 0) or (y >= tower_h - 3)
					if is_band:
						st.put_g(tcx + dx, y, tcz + dz, dstone_g)
					else:
						st.put_ashlar(tcx + dx, y, tcz + dz, stone_g)
				elif y == 0 and d2 < tr_in * tr_in:
					st.put_g(tcx + dx, -1, tcz + dz, stone_g)
	# Tower floor deck at top & crenellations + glowing arcane beacon crystal
	for dz in range(-tr_out, tr_out + 1):
		for dx in range(-tr_out, tr_out + 1):
			if dx * dx + dz * dz <= tr_out * tr_out:
				st.put_g(tcx + dx, tower_h - 1, tcz + dz, dstone_g)
				st.put_g(tcx + dx, tower_h - 2, tcz + dz, dstone_g)
	# Conical spire roof (2 voxels thick for guaranteed 6-connectivity!)
	var spire_steps := 30
	for s in range(0, spire_steps):
		var sy := tower_h + s
		if sy >= st.lot.y - 4:
			break
		var r_cur := maxf(1.0, float(tr_out + 1) * (1.0 - float(s) / float(spire_steps)))
		var r_hi := int(ceil(r_cur))
		for dz in range(-r_hi, r_hi + 1):
			for dx in range(-r_hi, r_hi + 1):
				var dist := sqrt(float(dx * dx + dz * dz))
				if dist <= r_cur and dist >= maxf(0.0, r_cur - 2.6):
					st.put_g(tcx + dx, sy, tcz + dz, roof_g)
	# Glowing spire finial crystal (grounded directly on spire apex)
	var finial_y := mini(st.lot.y - 6, tower_h + spire_steps - 1)
	st.fill_box_g(tcx - 1, finial_y - 2, tcz - 1, tcx + 1, finial_y + 3, tcz + 1, lamp_g, 0)
	st.add_light(tcx, finial_y + 2, tcz, Color("#78d8ff"), 2.0, 9.0)
	# Tower lancet windows facing south & west
	for twy: int in [56, 86]:
		st.fill_box_g(tcx - 2, twy, tcz + tr_in, tcx + 2, twy + 14, tcz + tr_out - 1, pane_g, 0)
		st.fill_box_g(tcx - tr_out + 1, twy, tcz - 2, tcx - tr_in, twy + 14, tcz + 2, pane_g, 0)
	# Clear doorway opening inside hall to tower interior & keep interior clear
	st.clear_box(tcx + 4, 0, tcz + 4, tcx + tr_out + 2, 34, tcz + 12)

	# 4. Courtyard Enclosure Walls (x: 16..127, z: 60..114) + Grand Arched South Gatehouse
	var cw_h := 30
	st.fill_box_ashlar(hx0, 0, hz1, hx0 + wall_t - 1, cw_h, 114, stone_g)
	st.fill_box_ashlar(hx1 - wall_t + 1, 0, hz1, hx1, cw_h, 114, stone_g)
	st.fill_box_ashlar(hx0, 0, 110, hx1, cw_h, 114, stone_g)
	# Coping stones along courtyard walls
	st.fill_box_g(hx0, cw_h + 1, hz1, hx0 + wall_t - 1, cw_h + 2, 114, dstone_g)
	st.fill_box_g(hx1 - wall_t + 1, cw_h + 1, hz1, hx1, cw_h + 2, 114, dstone_g)
	st.fill_box_g(hx0, cw_h + 1, 110, hx1, cw_h + 2, 114, dstone_g)

	# Grand Gatehouse Portal (centered at x=72, z=110..114; opening 20 wide x 36 tall!)
	st.fill_box_ashlar(56, 0, 108, 87, 46, 115, stone_g)
	st.fill_box_g(55, 47, 107, 88, 49, 116, dstone_g)
	st.clear_box(62, 0, 107, 81, 35, 116)
	# Gatehouse arch spandrel trim (6-connected)
	st.fill_box_g(62, 36, 108, 81, 38, 115, dstone_g)
	# Banner pennant inset flat against gatehouse face (matte cloth, zero sway!)
	st.fill_box_g(68, 39, 115, 75, 45, 115, accent_g, 0)
	st.fill_box_g(70, 41, 115, 73, 43, 115, gold_g, 0)

	# Flanking Grounded Warding Lamp Pillars outside main gate (z=116..118, y=0..24)
	for lx: int in [54, 89]:
		st.fill_box_g(lx - 1, 0, 116, lx + 1, 18, 118, dstone_g)
		st.fill_box_g(lx - 1, 19, 116, lx + 1, 23, 118, iron_g, 0)
		var lmat := lamp_g if law != "outlawed" else dstone_g
		st.fill_box_g(lx, 19, 117, lx, 22, 117, lmat, 0)
		st.fill_box_g(lx - 1, 24, 116, lx + 1, 24, 118, iron_g, 0)
		if law != "outlawed":
			st.add_light(lx, 21, 117, Color("#ffdf88"), 1.6, 5.5)

	# Magic Law Plaque beside the Great Door (`data/structures/_vocab.json`)
	if law == "licensed":
		st.fill_box_g(83, 14, 115, 86, 20, 116, timber_g, 0)
		st.fill_box_g(84, 15, 116, 85, 19, 116, gold_g, 0)
	elif law == "outlawed":
		# Sealed proclamation notice & heavy iron crossbars beside gate
		st.fill_box_g(83, 14, 115, 86, 22, 116, iron_g, 0)
		st.fill_box_g(57, 14, 115, 60, 22, 116, iron_g, 0)

	# 5. Courtyard Central Arcane Statue / Focus Plinth (cx=72, cz=84; radius 6, leaving >=24 vox walkways!)
	var scx := 72
	var scz := 84
	st.fill_box_g(scx - 6, 0, scz - 6, scx + 6, 3, scz + 6, dstone_g)
	st.fill_box_ashlar(scx - 4, 4, scz - 4, scx + 4, 14, scz + 4, stone_g)
	st.fill_box_g(scx - 2, 15, scz - 2, scx + 2, 22, scz + 2, dstone_g)
	st.fill_box_g(scx - 1, 23, scz - 1, scx + 1, 28, scz + 1, lamp_g, 0)
	st.add_light(scx, 26, scz, Color("#8ce4ff"), 1.8, 6.0)

	# 6. Interior Furnishings (100% grounded, wide aisles preserved!)
	# Library bookshelves along north-east & south-east interior walls (well clear of central hall & stair!)
	for sx: int in [104, 114]:
		st.fill_box_g(sx, 0, 18, sx + 8, 22, 21, timber_g)
		for row_y: int in [5, 11, 17]:
			st.fill_box_g(sx + 1, row_y, 20, sx + 7, row_y + 3, 21, accent_g if row_y == 11 else gold_g)
	# Scholar's Alembic Research Table in east wing (x: 112..122, z: 36..48)
	st.fill_box_g(112, 0, 36, 122, 10, 48, timber_g)
	st.clear_box(114, 0, 38, 120, 8, 46)
	st.fill_box_g(115, 11, 39, 119, 16, 43, pane_g, 0)
	st.fill_box_g(117, 17, 41, 117, 20, 41, iron_g, 0)
	st.fill_box_g(115, 11, 44, 118, 14, 46, lamp_g, 0)
	st.add_light(117, 15, 42, Color("#88d8ff"), 1.3, 4.0)

	# 7. Interior Walkable Grand Staircase from Ground to Upper Council Gallery (z: 20..35, rising west->east x: 56..100)
	# Leaves wide 21-voxel clear grand hall between south doorway (z=57) and stair (z=35), plus 12-vox foot & 22-vox top landings!
	var stair := st.build_stair_x(56, 20, STAIR_WIDTH, 1, stone_g, timber_g)
	st.stair_links.append(stair)
	st.anchors[&"stair"] = stair

	# Upper Council Chamber reading lectern (x: 114..121, y: 40..54, z: 22..29)
	st.fill_box_g(114, UPPER_FLOOR_Y, 22, 121, UPPER_FLOOR_Y + 12, 29, timber_g)
	st.fill_box_g(115, UPPER_FLOOR_Y + 13, 23, 120, UPPER_FLOOR_Y + 14, 28, gold_g, 0)
	st.add_light(117, UPPER_FLOOR_Y + 18, 25, Color("#ffe090"), 1.4, 5.0)

	# 8. Metadata: Door, Floors, Walkable Room Slots & Anchors
	st.door_world_pos = st.wp(72, 0, 115)
	st.door_facing = Vector3i(0, 0, 1)
	st.anchors[&"courtyard_statue"] = st.wp(scx, 0, scz)
	st.anchors[&"tower_center"] = st.wp(tcx, 0, tcz)
	st.anchors[&"alembic"] = st.wp(117, 0, 42)
	st.ops_placed.append_array([&"courtyard", &"tower_round", &"great_door", &"alembic_desk", &"warding_lamps"])

	st.floors.append({
		id = &"ground",
		name = "Academy Courtyard & Hall",
		y = st.origin.y,
		rect = Rect2i(st.origin.x + hx0 + 4, st.origin.z + hz0 + 4, (hx1 - hx0) - 8, 106 - hz0),
		rooms = [&"courtyard", &"library", &"laboratory"],
	})
	st.floors.append({
		id = &"upper",
		name = "Council Gallery",
		y = st.origin.y + UPPER_FLOOR_Y,
		rect = Rect2i(st.origin.x + hx0 + 4, st.origin.z + hz0 + 4, (hx1 - hx0) - 8, (hz1 - hz0) - 8),
		rooms = [&"council_chamber", &"dormitory"],
	})

	st.add_slot(&"guard", &"gate_guard", 72, 0, 102, Vector3i(0, 0, 1), &"ground", &"courtyard")
	st.add_slot(&"research", &"courtyard_focus", 72, 0, 68, Vector3i(0, 0, 1), &"ground", &"courtyard")
	st.add_slot(&"research", &"library_scholar", 72, 0, 46, Vector3i(0, 0, -1), &"ground", &"library")
	st.add_slot(&"work", &"academy_alembic", 104, 0, 44, Vector3i(1, 0, 0), &"ground", &"laboratory")
	st.add_slot(&"research", &"council_lectern", 108, UPPER_FLOOR_Y, 44, Vector3i(1, 0, 0), &"upper", &"council_chamber")


# ===================================================================== 2. ALCHEMIST (M9 Craft Workshop & Alembic Lab)

static func _build_alchemist(st: _BuildCtx) -> void:
	var ground_g := st.grp(&"ground", [&"grass", &"dirt"])
	var path_g := st.grp(&"path", [&"cobble", &"path", &"stone"])
	var stone_g := st.grp(&"plinth", [&"ashlar", &"stone"])
	var dstone_g := st.grp(&"dstone", [&"dstone", &"cobble", &"stone"])
	var timber_g := st.grp(&"timber", [&"oak", &"wood"])
	var plank_g := st.grp(&"floor", [&"plank", &"wood"])
	var plaster_g := st.grp(&"plaster", [&"plast", &"whitewash", &"stone"])
	var roof_g := st.grp(&"roof", [&"tile", &"slate", &"shingle", &"thatch"])
	var ridge_g := st.grp(&"ridge", [&"sridge", &"dstone", &"oak"])
	var lamp_g := st.grp(&"lamp", [&"lamp", &"glass"])
	var pane_g := st.grp(&"pane", [&"pane", &"lamp"])
	var iron_g := st.grp(&"iron", [&"iron", &"dark"])
	var accent_g := st.grp(&"door", [&"rpaint", &"paint", &"tunic"])
	var gold_g := st.grp(&"straw", [&"straw", &"ochre", &"lamp"])
	var herb_g := st.grp(&"moss", [&"moss", &"leaf", &"grass"])
	var law := String(st.plan.get("magic_law", "licensed"))

	# 1. Grounded foundation pad & front approach walk
	st.build_foundation_pad(ground_g)
	st.fill_box_g(44, -1, 86, 70, -1, 107, path_g)
	st.fill_box_g(16, -1, 18, 96, -1, 86, plank_g)

	# 2. Workshop Shell (x: 16..95, z: 18..85, 2 storeys -> y: 0..76)
	var x0 := 16
	var x1 := 95
	var z0 := 18
	var z1 := 85
	var wt := 4
	var wall_h := 76

	# Stone plinth (y: 0..10) + plaster upper walls (y: 11..75)
	st.fill_box_ashlar(x0, 0, z0, x1, 10, z0 + wt - 1, stone_g)
	st.fill_box_ashlar(x0, 0, z1 - wt + 1, x1, 10, z1, stone_g)
	st.fill_box_ashlar(x0, 0, z0, x0 + wt - 1, 10, z1, stone_g)
	st.fill_box_ashlar(x1 - wt + 1, 0, z0, x1, 10, z1, stone_g)

	st.fill_box_g(x0, 11, z0, x1, wall_h - 1, z0 + wt - 1, plaster_g)
	st.fill_box_g(x0, 11, z1 - wt + 1, x1, wall_h - 1, z1, plaster_g)
	st.fill_box_g(x0, 11, z0, x0 + wt - 1, wall_h - 1, z1, plaster_g)
	st.fill_box_g(x1 - wt + 1, 11, z0, x1, wall_h - 1, z1, plaster_g)

	# Half-timber framing (corner posts, sill plates, mid-floor girdle beam, wall plate, bays)
	for tx: int in [x0, x0 + 26, x0 + 52, x1 - 2]:
		st.fill_box_g(tx, 0, z0, tx + 2, wall_h - 1, z0 + 3, timber_g)
		st.fill_box_g(tx, 0, z1 - 3, tx + 2, wall_h - 1, z1, timber_g)
	for tz: int in [z0, z0 + 22, z0 + 44, z1 - 2]:
		st.fill_box_g(x0, 0, tz, x0 + 3, wall_h - 1, tz + 2, timber_g)
		st.fill_box_g(x1 - 3, 0, tz, x1, wall_h - 1, tz + 2, timber_g)
	for gy: int in [11, UPPER_FLOOR_Y - 2, wall_h - 2]:
		st.fill_box_g(x0, gy, z0, x1, gy + 1, z0 + 3, timber_g)
		st.fill_box_g(x0, gy, z1 - 3, x1, gy + 1, z1, timber_g)
		st.fill_box_g(x0, gy, z0, x0 + 3, gy + 1, z1, timber_g)
		st.fill_box_g(x1 - 3, gy, z0, x1, gy + 1, z1, timber_g)

	# Upper storey timber floor slab (y = 38..39)
	st.fill_box_g(x0 + wt, UPPER_FLOOR_Y - 2, z0 + wt, x1 - wt, UPPER_FLOOR_Y - 1, z1 - wt, plank_g)

	# Wide Front Shop Doorway (x: 47..65 -> 19 wide x 35 tall, z: 82..85)
	st.clear_box(47, 0, z1 - wt + 1, 65, 34, z1)
	st.fill_box_g(45, 0, z1 - wt, 46, 35, z1, timber_g)
	st.fill_box_g(66, 0, z1 - wt, 67, 35, z1, timber_g)
	st.fill_box_g(45, 35, z1 - wt, 67, 36, z1, timber_g)

	# Shopfront Window + Outside Counter Sill on Right Front (x: 72..88, z: 82..88)
	st.fill_box_g(71, 13, z1 - 3, 88, 28, z1, timber_g)
	st.fill_box_g(73, 15, z1 - 2, 86, 26, z1 - 1, pane_g, 0)
	st.fill_box_g(79, 15, z1 - 2, 80, 26, z1 - 1, iron_g, 0)
	st.clear_box(73, 15, z1, 86, 26, z1)
	# Grounded shopfront counter bench resting directly on ground pad!
	st.fill_box_g(72, 0, z1 + 1, 87, 12, z1 + 5, timber_g)
	st.fill_box_g(74, 13, z1 + 2, 76, 16, z1 + 4, accent_g, 0)  # display flask
	st.fill_box_g(81, 13, z1 + 2, 83, 16, z1 + 4, herb_g, 0)    # herb jar

	# Upper storey glowing leaded windows
	for wx: int in [28, 52, 76]:
		st.fill_box_g(wx - 1, 49, z1 - 3, wx + 8, 64, z1, timber_g)
		st.fill_box_g(wx, 50, z1 - 2, wx + 7, 62, z1 - 1, pane_g, 0)
		st.clear_box(wx, 50, z1, wx + 7, 62, z1)

	# Flanking Warding Lamps + Magic Licence Plaque by front door
	for lx: int in [41, 70]:
		st.fill_box_g(lx, 0, z1 + 1, lx + 2, 16, z1 + 3, timber_g)
		st.fill_box_g(lx, 17, z1 + 1, lx + 2, 21, z1 + 3, iron_g, 0)
		st.fill_box_g(lx + 1, 18, z1 + 2, lx + 1, 20, z1 + 2, lamp_g if law != "outlawed" else dstone_g, 0)
		st.fill_box_g(lx, 22, z1 + 1, lx + 2, 22, z1 + 3, iron_g, 0)
		if law != "outlawed":
			st.add_light(lx + 1, 19, z1 + 2, Color("#ffdc7c"), 1.4, 4.5)

	if law == "licensed":
		st.fill_box_g(68, 24, z1, 71, 30, z1 + 1, timber_g, 0)
		st.fill_box_g(69, 25, z1 + 1, 70, 29, z1 + 1, gold_g, 0)
	elif law == "outlawed":
		st.fill_box_g(72, 16, z1, 87, 17, z1 + 1, iron_g, 0)
		st.fill_box_g(72, 23, z1, 87, 24, z1 + 1, iron_g, 0)

	# 3. Pitched Gabled Roof (ridge along X, eaves along N/S, 2-vox thick overlap -> 0 floaters!)
	var r_steps := (z1 - z0) / 2 + 4  # 37 -> peak ~113 (< 132!)
	for s in range(0, r_steps + 1):
		var ry := wall_h + s
		var rz_n := z0 - 2 + s
		var rz_s := z1 + 2 - s
		if rz_n > rz_s or ry >= st.lot.y - 3:
			break
		st.fill_box_g(x0, ry, rz_n, x0 + 3, ry, rz_s, plaster_g)
		st.fill_box_g(x1 - 3, ry, rz_n, x1, ry, rz_s, plaster_g)
		var rmat := ridge_g if rz_s - rz_n <= 2 else roof_g
		st.fill_box_g(x0 - 2, ry, rz_n, x1 + 2, mini(st.lot.y - 2, ry + 1), mini(rz_s, rz_n + 1), rmat)
		st.fill_box_g(x0 - 2, ry, maxi(rz_n, rz_s - 1), x1 + 2, mini(st.lot.y - 2, ry + 1), rz_s, rmat)

	# 4. Tall Stone Chimney & Alchemical Smoke Vent on West Flank (x: 8..16, z: 38..49, y: 0..124)
	st.fill_box_ashlar(8, 0, 38, 16, 118, 49, stone_g)
	st.fill_box_g(7, 119, 37, 17, 121, 50, dstone_g)
	st.fill_box_g(10, 122, 40, 14, 125, 47, iron_g, 0)  # iron fume hood vent
	st.clear_box(11, 122, 41, 13, 125, 46)
	# Roof copper exhaust vent stack on east side of ridge (grounded straight into roof & upper wall)
	st.fill_box_g(74, wall_h - 2, 48, 80, 116, 54, iron_g, 0)
	st.fill_box_g(73, 117, 47, 81, 118, 55, dstone_g)

	# 5. Side Reagent Lean-To Awning on East Flank (x: 96..109, z: 32..70)
	st.fill_box_g(96, -1, 32, 109, -1, 70, path_g)
	for pz: int in [33, 51, 68]:
		st.fill_box_g(107, 0, pz, 109, 28, pz + 2, timber_g)
	# Sloped lean-to roof descending east (x: 96..110, y: 38 -> 28, 2-vox thick -> 0 floaters!)
	for dx in range(0, 15):
		var ly := 38 - (dx * 10) / 14
		st.fill_box_g(96 + dx, ly, 31, 96 + dx, ly + 1, 71, roof_g)
	# Grounded reagent crates & drying herb rack under lean-to
	st.fill_box_g(98, 0, 36, 104, 10, 44, plank_g)
	st.fill_box_g(99, 11, 38, 103, 14, 42, herb_g)
	st.fill_box_g(98, 0, 56, 104, 10, 64, plank_g)
	st.fill_box_g(100, 11, 58, 102, 15, 62, accent_g, 0)

	# 6. Walkable Interior Laboratory Furnishings
	# Grounded Alembic Distillation Bench along West-North (x: 22..44, z: 24..34)
	var fit := int(st.plan.get("rooms", 0)) >= 1
	var bz := -2 if fit else 0                 # a metre between the bench and the stair, for who works at it
	st.fill_box_g(22, 0, 24 + bz, 44, 11, 34 + bz, timber_g)
	st.clear_box(24, 0, 26 + bz, 42, 9, 32 + bz)
	# Brazier & glowing firebox directly underneath retort
	st.fill_box_g(26, 12, 26 + bz, 32, 14, 32 + bz, dstone_g)
	st.fill_box_g(28, 13, 28 + bz, 30, 15, 30 + bz, lamp_g, 0)
	# Retort glass vessel + condenser neck (6-connected down to bench!)
	st.fill_box_g(27, 16, 27 + bz, 31, 21, 31 + bz, pane_g, 0)
	st.fill_box_g(29, 22, 29 + bz, 38, 23, 29 + bz, iron_g, 0)
	st.fill_box_g(38, 12, 29 + bz, 39, 23, 29 + bz, iron_g, 0)
	st.fill_box_g(37, 12, 27 + bz, 41, 16, 31 + bz, accent_g, 0)  # receiving flask
	st.add_light(29, 18, 29, Color("#7ef0c8"), 1.6, 5.0)

	# Back-Wall Apothecary Reagent Shelves (x: 54..86, z: 22..26, y: 0..24)
	st.fill_box_g(54, 0, 22, 86, 24, 26, timber_g)
	for sy: int in [6, 13, 19]:
		st.clear_box(56, sy, 24, 84, sy + 4, 26)
		for px: int in [58, 64, 70, 76, 82]:
			var pcol := accent_g if (px % 4 == 2) else (herb_g if (px % 3 == 0) else pane_g)
			st.fill_box_g(px, sy, 24, px + 2, sy + 3, 25, pcol, 0)

	# 7. Interior Walkable Staircase to 2nd-Floor Herb-Drying Loft (z: 46..61, rising west->east x: 34..78)
	# Leaves 14-vox clear landing at west foot (x=20..33) AND 13-vox landing at east top (x=79..91)!
	var stair := st.build_stair_x(36 if fit else 34, 49 if fit else 46, STAIR_WIDTH, 1, plank_g, timber_g)
	st.stair_links.append(stair)
	st.anchors[&"stair"] = stair

	# Upper study workbench (x: 24..40, y: 40..50, z: 24..34)
	st.fill_box_g(24, UPPER_FLOOR_Y, 24, 40, UPPER_FLOOR_Y + 10, 32, timber_g)
	st.fill_box_g(28, UPPER_FLOOR_Y + 11, 26, 34, UPPER_FLOOR_Y + 13, 30, gold_g, 0)
	st.add_light(31, UPPER_FLOOR_Y + 16, 28, Color("#ffe090"), 1.3, 4.5)

	# 8. Metadata: Door, Floors, Walkable Room Slots & Anchors
	st.door_world_pos = st.wp(56, 0, z1 + 1)
	st.door_facing = Vector3i(0, 0, 1)
	st.anchors[&"alembic"] = st.wp(32, 0, 29)
	st.anchors[&"chimney"] = st.wp(12, 0, 44)
	st.ops_placed.append_array([&"alembic_bench", &"apothecary_shelves", &"smoke_vent", &"lean_to", &"warding_lamps"])

	st.floors.append({
		id = &"ground",
		name = "Alchemist Laboratory & Shop",
		y = st.origin.y,
		rect = Rect2i(st.origin.x + x0 + 4, st.origin.z + z0 + 4, (x1 - x0) - 8, (z1 - z0) - 8),
		rooms = [&"laboratory", &"shopfront"],
	})
	st.floors.append({
		id = &"upper",
		name = "Drying Loft & Study",
		y = st.origin.y + UPPER_FLOOR_Y,
		rect = Rect2i(st.origin.x + x0 + 4, st.origin.z + z0 + 4, (x1 - x0) - 8, (z1 - z0) - 8),
		rooms = [&"bedchamber", &"study"],
	})

	st.add_slot(&"shop", &"alchemist_front", 56, 0, 72, Vector3i(0, 0, 1), &"ground", &"shopfront")
	st.add_slot(&"work", &"alembic_station", 36, 0, 40, Vector3i(0, 0, -1), &"ground", &"laboratory")
	st.add_slot(&"research", &"reagent_shelf", 70, 0, 34, Vector3i(0, 0, -1), &"ground", &"laboratory")
	st.add_slot(&"sleep", &"loft_study", 84, UPPER_FLOOR_Y, 54, Vector3i(-1, 0, 0), &"upper", &"bedchamber")


# ===================================================================== 4-Way Facing Rotation, Blitting & Deterministic Hash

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
	out.lot_origin = d_origin
	out.lot_size = dest_lot
	out.footprint = Rect2i(d_origin.x, d_origin.z, dest_lot.x, dest_lot.z)
	out.bounds = AABB(Vector3(d_origin.x, d_origin.y - GROUND_PAD_DEPTH, d_origin.z), Vector3(dest_lot.x, dest_lot.y + GROUND_PAD_DEPTH, dest_lot.z))
	out.door_world_pos = _rot_world_pt(res.door_world_pos, s_origin, canon_lot, d_origin, facing)
	out.door_facing = _rot_dir(res.door_facing, facing)

	var new_floors: Array[Dictionary] = []
	for fl: Dictionary in res.floors:
		var nf := fl.duplicate(true)
		nf.y = d_origin.y + (int(fl.y) - s_origin.y)
		nf.rect = _rot_rect(fl.rect, s_origin, canon_lot, d_origin, facing)
		new_floors.append(nf)
	out.floors = new_floors

	var new_stairs: Array[Dictionary] = []
	for sl: Dictionary in res.stair_links:
		var ns := sl.duplicate(true)
		ns.foot = _rot_world_pt(sl.foot, s_origin, canon_lot, d_origin, facing)
		ns.top = _rot_world_pt(sl.top, s_origin, canon_lot, d_origin, facing)
		ns.dir = _rot_dir(sl.dir, facing)
		ns.well = _rot_rect(sl.well, s_origin, canon_lot, d_origin, facing)
		var npath: Array[Vector3i] = []
		for pt: Vector3i in sl.path:
			npath.append(_rot_world_pt(pt, s_origin, canon_lot, d_origin, facing))
		ns.path = npath
		new_stairs.append(ns)
	out.stair_links = new_stairs

	var new_slots := {}
	for sk in res.room_slots:
		var arr: Array = []
		for s: Dictionary in res.room_slots[sk]:
			var ns := s.duplicate(true)
			ns.pos = _rot_world_pt(s.pos, s_origin, canon_lot, d_origin, facing)
			ns.facing = _rot_dir(s.facing, facing)
			arr.append(ns)
		new_slots[sk] = arr
	out.room_slots = new_slots

	var new_anchors := {}
	for ak in res.anchors:
		var av: Variant = res.anchors[ak]
		if av is Vector3i:
			new_anchors[ak] = _rot_world_pt(av, s_origin, canon_lot, d_origin, facing)
		elif str(ak) == "stair" and not new_stairs.is_empty():
			new_anchors[ak] = new_stairs[0]
		else:
			new_anchors[ak] = av
	out.anchors = new_anchors

	var new_lights: Array[Dictionary] = []
	for ld: Dictionary in res.lights:
		var nl := ld.duplicate(true)
		var lp_i := Vector3i(floori((ld.pos as Vector3).x), floori((ld.pos as Vector3).y), floori((ld.pos as Vector3).z))
		var rp_i := _rot_world_pt(lp_i, s_origin, canon_lot, d_origin, facing)
		nl.pos = Vector3(rp_i) + Vector3(0.5, 0.5, 0.5)
		new_lights.append(nl)
	out.lights = new_lights

	out.hash = _compute_world_hash(dst, d_origin, dest_lot, out)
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
	var slots_canon := {}
	var keys := (res.room_slots as Dictionary).keys()
	keys.sort()
	for k in keys:
		var arr: Array = []
		for s: Dictionary in res.room_slots[k]:
			arr.append([String(s.id), s.pos.x, s.pos.y, s.pos.z, String(s.floor), String(s.room)])
		slots_canon[String(k)] = arr
	var meta := {
		type = String(res.type),
		biome = String(res.biome),
		culture = String(res.culture),
		magic_law = String(res.get("magic_law", "")),
		door = [res.door_world_pos.x, res.door_world_pos.y, res.door_world_pos.z],
		facing = [res.door_facing.x, res.door_facing.y, res.door_facing.z],
		floors = (res.floors as Array).map(func(f: Dictionary) -> Array: return [String(f.id), f.y, f.rect.position.x, f.rect.position.y, f.rect.size.x, f.rect.size.y]),
		stairs = (res.stair_links as Array).map(func(s: Dictionary) -> Array: return [String(s.from_floor), String(s.to_floor), s.foot.x, s.foot.y, s.foot.z, s.top.x, s.top.y, s.top.z, s.width]),
		slots = slots_canon,
	}
	ctx.update(RealmRng.canonical_json(meta).to_utf8_buffer())
	return ctx.finish().hex_encode()
