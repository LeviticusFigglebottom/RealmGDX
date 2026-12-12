class_name M4StructureBuilder
extends RefCounted
## M4 Structures Lite Builder — all 13 M4 structure types across the 6 M4 biomes
## (STRUCTURES.md §10–§11, SCALE.md, WALKABILITY.md, MULTIPLAYER_READY.md).
##
## SiteDescriptor-compatible contract:
##   plan_for(b: Dictionary, ctx: Dictionary = {}) -> Dictionary
##   build(plan: Dictionary, world: VoxelVolume, origin: Vector3i) -> Dictionary
##
## Returned build dictionary:
##   door_world_pos: Vector3i
##   door_facing:    Vector3i
##   floors:         Array[Dictionary]   # [{id, name, y, rect, rooms}]
##   stair_links:    Array[Dictionary]   # [{from_floor, to_floor, foot, top, width, riser, going, path}]
##   room_slots:     Dictionary          # {work, sleep, bar, shop, price_board, shrine} -> Array[Dictionary]
##   footprint:      Rect2i              # world XZ lot bounds (inclusive size)
##   bounds:         AABB                # world 3D lot bounds
##   hash:           String              # deterministic SHA-256 of lot voxels + canonical anchors/slots
##   type, biome, culture, variant, seed, anchors, ops_placed, lights, palette

const ALL_TYPES: Array[StringName] = [
	&"granary",
	&"watermill",
	&"smithy",
	&"market_cross",
	&"trading_post",
	&"tavern",
	&"chapel",
	&"grove_sanctuary",
	&"charcoal_camp",
	&"sawmill",
	&"fishery",
	&"mine_head",
	&"bridge",
]

const TYPE_ALIASES := {
	&"mill": &"watermill",
	&"general_store": &"trading_post",
	&"sacred_grove": &"grove_sanctuary",
}

const STAFFED_TYPES: Array[StringName] = [
	&"granary",
	&"watermill",
	&"smithy",
	&"market_cross",
	&"trading_post",
	&"tavern",
	&"chapel",
	&"grove_sanctuary",
	&"charcoal_camp",
	&"sawmill",
	&"fishery",
	&"mine_head",
]

## Per-type lot dimensions (x, height, z) in voxels (1/16 m). Every voxel written stays strictly inside.
const LOT_SIZES := {
	&"granary": Vector3i(112, 144, 108),
	&"watermill": Vector3i(144, 148, 108),
	&"smithy": Vector3i(116, 128, 108),
	&"market_cross": Vector3i(112, 92, 112),
	&"trading_post": Vector3i(116, 148, 108),
	&"tavern": Vector3i(132, 156, 116),
	&"chapel": Vector3i(120, 140, 104),
	&"grove_sanctuary": Vector3i(116, 124, 116),
	&"charcoal_camp": Vector3i(116, 116, 108),
	&"sawmill": Vector3i(148, 124, 112),
	&"fishery": Vector3i(128, 116, 116),
	&"mine_head": Vector3i(132, 124, 116),
	&"bridge": Vector3i(104, 80, 104),
}

const GROUND_PAD_DEPTH := 12
const STAIR_WIDTH := 16
const STAIR_RISER := 4
const STAIR_GOING := 5


static func canonical_type(raw_type: Variant) -> StringName:
	var sn := StringName(String(raw_type).strip_edges().to_lower())
	if TYPE_ALIASES.has(sn):
		return TYPE_ALIASES[sn]
	if sn in ALL_TYPES:
		return sn
	return &"granary"


## Generates a pure, deterministic structure plan from a SiteDescriptor building entry `b` and context `ctx`.
static func plan_for(b: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var raw_t: Variant = b.get("type", b.get("role", &"granary"))
	var stype := canonical_type(raw_t)
	var biome := StringName(String(ctx.get("biome", b.get("biome", &"temperate_meadow"))))
	if not biome in M4BiomeData.M4_BIOMES:
		biome = &"temperate_meadow"
	var culture_ovr := StringName(String(ctx.get("culture", b.get("culture", &""))))
	var data_dir := String(ctx.get("data_dir", ""))
	var prof := M4BiomeData.profile(biome, culture_ovr, data_dir)

	var b_seed: int = int(b.get("seed", int(ctx.get("seed", 101)) + int(b.get("id", 0)) * 7919))
	var variant := StringName(String(b.get("variant", ctx.get("variant", &""))))
	if variant == &"":
		variant = _default_variant(stype, biome)
	var wealth := StringName(String(b.get("wealth", ctx.get("wealth", &"common"))))
	var condition: int = clampi(int(b.get("condition", 100)), 0, 100)
	var lot_sz: Vector3i = LOT_SIZES.get(stype, Vector3i(116, 116, 108))

	return {
		version = 1,
		id = int(b.get("id", 0)),
		type = stype,
		role = StringName(String(b.get("role", _role_for(stype)))),
		biome = biome,
		culture = prof.culture,
		variant = variant,
		seed = b_seed,
		wealth = wealth,
		condition = condition,
		lot_size = lot_sz,
		prices = ctx.get("prices", b.get("prices", {})),
		data_dir = data_dir,
		staffed = stype in STAFFED_TYPES,
	}


static func _default_variant(stype: StringName, biome: StringName) -> StringName:
	match stype:
		&"watermill":
			return &"overshot" if biome == &"pine_upland" else &"undershot"
		&"granary":
			return &"tithe" if biome == &"temperate_meadow" else &"standard"
		&"sawmill":
			return &"water_sawmill" if biome == &"pine_upland" else &"sawpit"
		&"fishery":
			return &"boathouse" if biome == &"lakeland" else &"pier"
		&"mine_head":
			return &"mine_hall" if biome == &"underdeep" else &"shaft_yard"
		&"market_cross":
			return &"loot_market" if biome == &"underdeep" else &"village_green"
		&"grove_sanctuary":
			return &"druid_grove" if biome == &"deepwood" else &"shrine_grove"
		&"bridge":
			return &"lakeland" if biome == &"lakeland" else (&"cavern" if biome == &"underdeep" else &"road_arch")
		&"charcoal_camp":
			return &"deepwood" if biome == &"deepwood" else &"forest"
	return &"standard"


static func _role_for(stype: StringName) -> StringName:
	match stype:
		&"granary": return &"granary"
		&"watermill": return &"mill"
		&"smithy": return &"smithy"
		&"market_cross", &"trading_post": return &"market"
		&"tavern": return &"tavern"
		&"chapel", &"grove_sanctuary": return &"temple"
		&"fishery": return &"dock"
		&"bridge": return &"bridge"
		_: return &"workshop"


## Builds the planned structure into `world` anchored at `origin` (lot NW corner, origin.y = ground air level).
static func build(plan: Dictionary, world: VoxelVolume, origin: Vector3i) -> Dictionary:
	var stype := canonical_type(plan.get("type", &"granary"))
	var biome: StringName = plan.get("biome", &"temperate_meadow")
	var culture: StringName = plan.get("culture", &"")
	var data_dir: String = String(plan.get("data_dir", ""))
	var prof := M4BiomeData.profile(biome, culture, data_dir)
	var pal: VoxelPalette = prof.palette
	pal.apply_to(world)

	var lot_sz: Vector3i = plan.get("lot_size", LOT_SIZES.get(stype, Vector3i(116, 116, 108)))
	var st := _BuildState.new(world, pal, prof, plan, origin, lot_sz)

	match stype:
		&"granary": _build_granary(st)
		&"watermill": _build_watermill(st)
		&"smithy": _build_smithy(st)
		&"market_cross": _build_market_cross(st)
		&"trading_post": _build_trading_post(st)
		&"tavern": _build_tavern(st)
		&"chapel": _build_chapel(st)
		&"grove_sanctuary": _build_grove_sanctuary(st)
		&"charcoal_camp": _build_charcoal_camp(st)
		&"sawmill": _build_sawmill(st)
		&"fishery": _build_fishery(st)
		&"mine_head": _build_mine_head(st)
		&"bridge": _build_bridge(st)

	# Stamp subtle deterministic seed marker on the grounded stone/path pad edge so seed flips always affect both
	# micro-dressing and voxel hash deterministically (e.g. cobble/pebble scatter along the approach).
	_seed_approach_pebbles(st)

	return st.finalize()


# ===================================================================== build state

class _BuildState:
	var vol: VoxelVolume
	var pal: VoxelPalette
	var prof: Dictionary
	var plan: Dictionary
	var origin: Vector3i
	var lot: Vector3i
	var host: InteriorHost
	var kit: BedroomKit
	var mats: Dictionary

	var door_world_pos: Vector3i
	var door_facing := Vector3i(0, 0, 1)
	var floors: Array = []
	var stair_links: Array = []
	var room_slots := {
		work = [],
		sleep = [],
		bar = [],
		shop = [],
		price_board = [],
		shrine = [],
	}
	var anchors := {}
	var ops_placed: Array = []
	var lights: Array = []
	var cutaway_y := 32

	func _init(v: VoxelVolume, p: VoxelPalette, pr: Dictionary, pl: Dictionary, o: Vector3i, ls: Vector3i) -> void:
		vol = v
		pal = p
		prof = pr
		plan = pl
		origin = o
		lot = ls
		mats = pr.materials
		host = InteriorHost.new(v, InteriorHost.aliased_from(p))
		kit = BedroomKit.new(host)
		door_world_pos = o + Vector3i(ls.x / 2, 0, ls.z - 6)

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

	func fill_stone_box(a: Vector3i, b: Vector3i, group := &"") -> void:
		var g: StringName = group if group != &"" else mats.stone
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					var p := wp(x, y, z)
					put_w(p, Masonry.ashlar(pal, p.x, p.y, p.z, g) if pal.groups.has(&"mortar") else pal.pick(g, p.x, p.y, p.z))

	func fill_timber_box(a: Vector3i, b: Vector3i, vertical: bool, group := &"") -> void:
		var g: StringName = group if group != &"" else mats.timber
		var arr: Array = pal.groups[g]
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					var p := wp(x, y, z)
					var n := VoxelVolume.hash3(p.x, p.y / 5 if vertical else p.y, p.z) if vertical else VoxelVolume.hash3(p.x / 5, p.y, p.z / 5)
					var idx := 0 if n > 0.75 else (mini(2, arr.size() - 1) if n < 0.12 else mini(1, arr.size() - 1))
					put_w(p, arr[idx])

	func fill_ground_pad(surface_group := &"") -> void:
		var top_g: StringName = surface_group if surface_group != &"" else mats.ground
		var sub_g: StringName = mats.sub
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if ly == -1:
						var p := wp(lx, ly, lz)
						put_w(p, pal.ppick(top_g, p.x, p.y, p.z, 6.0))
					else:
						put_g(lx, ly, lz, sub_g, 0)

	func paint_path(x0: int, z0: int, x1: int, z1: int, group := &"") -> void:
		var pg: StringName = group if group != &"" else mats.path
		for lz in range(mini(z0, z1), maxi(z0, z1) + 1):
			for lx in range(mini(x0, x1), maxi(x0, x1) + 1):
				var p := wp(lx, -1, lz)
				put_w(p, pal.ppick(pg, p.x, p.y, p.z, 5.0))

	func add_slot(kind: StringName, id: StringName, world_pos: Vector3i, floor_id: StringName, room_name: StringName, facing := Vector3i(0, 0, 1), op_ref := &"") -> void:
		if not room_slots.has(kind):
			room_slots[kind] = []
		room_slots[kind].append({
			id = id,
			pos = world_pos,
			floor = floor_id,
			room = room_name,
			facing = facing,
			op = op_ref,
		})

	func add_light(world_pos: Vector3, kind := &"LAMP", energy := 1.4, rng := 6.0) -> void:
		lights.append({pos = world_pos, kind = kind, energy = energy, range = rng})

	func place_op(op_name: StringName, local_pos: Vector3i, opts: Dictionary = {}) -> Dictionary:
		var o := opts.duplicate(true)
		if not o.has("materials"):
			o["materials"] = mats
		if not o.has("seed"):
			o["seed"] = int(plan.seed) + ops_placed.size() * 97
		var res := M4Ops.place(op_name, vol, pal, wp(local_pos.x, local_pos.y, local_pos.z), o)
		ops_placed.append(res)
		if res.has("anchors"):
			var a: Dictionary = res.anchors
			if a.has(&"light"):
				var lt: Dictionary = a[&"light"]
				add_light(Vector3(lt.pos), lt.kind, 1.8, 6.5)
			elif a.has(&"lamp"):
				add_light(Vector3(a[&"lamp"]), &"COLD" if prof.is_underground else &"LAMP", 1.2, 5.0)
			elif a.has(&"hearth"):
				add_light(Vector3(a[&"hearth"]), &"FIRE", 1.5, 5.5)
		return res

	func make_cottage_plan(bays_x: int, bays_z: int, storeys: float, facade: Dictionary, opts: Dictionary = {}) -> BuildingPlan:
		var bp := BuildingPlan.new()
		bp.type = plan.type
		bp.seed = int(plan.seed)
		bp.culture = prof.culture
		bp.kit = pal._kit
		bp.v2 = true
		bp.bay = 16
		bp.bays_x = bays_x
		bp.bays_z = bays_z
		bp.plate = int(opts.get("plate", 44 if storeys > 1.0 else 48))
		bp.plinth_top = int(opts.get("plinth_top", 6))
		bp.eave = int(opts.get("eave", prof.proportions.eave))
		bp.verge = int(opts.get("verge", prof.proportions.verge))
		bp.pitch = float(opts.get("pitch", prof.proportions.pitch))
		bp.masonry = StringName(opts.get("masonry", prof.masonry))
		var rstyle: StringName = StringName(opts.get("roof_style", prof.roof_style))
		bp.roof = {style = rstyle}
		bp.thatch = 4 if rstyle in [&"thatch", &"turf"] else 2
		bp.facade = facade
		bp.storeys = storeys
		bp.flower_boxes = bool(opts.get("flower_boxes", not prof.is_underground and stype_has_flowers(plan.type)))
		bp.gable_window = opts.get("gable_window", {west = true, east = true, lo = 16, width = 10})
		bp.chimney = opts.get("chimney", {side = &""})
		bp.entrance = opts.get("entrance", {steps = true, steps_depth = 12, lamp = true, lamp_side = 1})
		bp.porch = opts.get("porch", {})
		bp.wing = {}
		bp.lean_to = {}
		bp.dormers = []
		if storeys > 1.0:
			var up_h: int = int(opts.get("upper_h", 36))
			var js: int = int(opts.get("jetty_s", 0))
			var jn: int = int(opts.get("jetty_n", 0))
			var ufac: Dictionary = opts.get("upper_facade", _default_upper_facade(bays_x, bays_z))
			bp.upper = {h = up_h, jetty_s = js, jetty_n = jn, facade = ufac}
		# Map biome materials into BuildingPlan.materials
		bp.materials = bp.materials.duplicate()
		for k: StringName in bp.materials:
			if mats.has(k) and pal.groups.has(mats[k]):
				bp.materials[k] = mats[k]
		if opts.has("materials_override"):
			for k: StringName in opts.materials_override:
				var g: StringName = opts.materials_override[k]
				if pal.groups.has(g):
					bp.materials[k] = g
		return bp

	static func stype_has_flowers(st: StringName) -> bool:
		return st in [&"tavern", &"trading_post", &"watermill", &"chapel"]

	static func _default_upper_facade(bx: int, bz: int) -> Dictionary:
		var s: Array = []
		var n: Array = []
		for i in bx:
			s.append("brace_l" if i == 0 else ("brace_r" if i == bx - 1 else "window"))
			n.append("brace_l" if i == 0 else ("brace_r" if i == bx - 1 else ("window" if i % 2 == 1 else "plain")))
		var w: Array = []
		var e: Array = []
		for i in bz:
			w.append("window" if i == bz / 2 else ("brace_l" if i == 0 else "brace_r"))
			e.append("window" if i == bz / 2 else ("brace_l" if i == 0 else "brace_r"))
		return {south = s, north = n, west = w, east = e}

	func build_cottage_shell(bp: BuildingPlan, local_origin: Vector3i, wall_mode_ovr := &"") -> CottageBuilder:
		var cb := CottageBuilder.new(vol, pal, bp, wp(local_origin.x, local_origin.y, local_origin.z))
		cb.auto_interior = false
		cb.wall_infill_mode = wall_mode_ovr if wall_mode_ovr != &"" else prof.wall_mode
		cb.build()
		# Copy standard lights from CottageBuilder anchors
		if cb.anchors.has(&"lamp") and cb.anchors[&"lamp"] is Vector3i:
			add_light(Vector3(cb.anchors[&"lamp"]), &"COLD" if prof.is_underground else &"LAMP", 1.1, 4.5)
		return cb

	func compute_hash() -> String:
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
		# Include canonical anchors/slots/stairs/door/metadata in the deterministic hash!
		var meta := {
			type = String(plan.type),
			biome = String(plan.biome),
			culture = String(prof.culture),
			variant = String(plan.variant),
			door = [door_world_pos.x, door_world_pos.y, door_world_pos.z],
			facing = [door_facing.x, door_facing.y, door_facing.z],
			floors = floors.map(func(f: Dictionary) -> Array: return [String(f.id), f.y, f.rect.position.x, f.rect.position.y, f.rect.size.x, f.rect.size.y]),
			stairs = stair_links.map(func(s: Dictionary) -> Array: return [String(s.from_floor), String(s.to_floor), s.foot.x, s.foot.y, s.foot.z, s.top.x, s.top.y, s.top.z, s.width]),
			slots = _canon_slots(),
		}
		ctx.update(JSON.stringify(meta).to_utf8_buffer())
		return ctx.finish().hex_encode()

	func _canon_slots() -> Dictionary:
		var out := {}
		var keys := room_slots.keys()
		keys.sort()
		for k in keys:
			var arr: Array = []
			for s: Dictionary in room_slots[k]:
				arr.append([String(s.id), s.pos.x, s.pos.y, s.pos.z, String(s.floor), String(s.room)])
			out[String(k)] = arr
		return out

	func finalize() -> Dictionary:
		# Merge host lamp/candle anchors into lights
		for lp: Variant in host.anchors.get(&"lamps", []):
			if lp is Vector3:
				add_light(lp, &"COLD" if prof.is_underground else &"LAMP", 1.1, 5.0)
		for cp: Variant in host.anchors.get(&"candles", []):
			if cp is Vector3:
				add_light(cp, &"LAMP", 0.55, 3.0)
		var fp := Rect2i(origin.x, origin.z, lot.x, lot.z)
		var bnd := AABB(Vector3(origin.x, origin.y - GROUND_PAD_DEPTH, origin.z), Vector3(lot.x, lot.y + GROUND_PAD_DEPTH, lot.z))
		return {
			type = plan.type,
			role = plan.role,
			biome = plan.biome,
			culture = prof.culture,
			variant = plan.variant,
			seed = int(plan.seed),
			door_world_pos = door_world_pos,
			door_facing = door_facing,
			floors = floors,
			stair_links = stair_links,
			room_slots = room_slots,
			footprint = fp,
			bounds = bnd,
			lot_origin = origin,
			lot_size = lot,
			hash = compute_hash(),
			anchors = anchors,
			ops_placed = ops_placed,
			lights = lights,
			palette = pal,
			cutaway_y = cutaway_y,
		}


# ===================================================================== shared architectural helpers

## Builds a guaranteed 16-wide boxed straight stair (SCALE.md S1–S7) running along +X (dir = +1) or -X (dir = -1).
## `foot_x`: x of the first tread's front edge (world coords); `z_lo`: north-most column of the 16-wide flight.
## `g_y`: ground stand level (first air voxel above ground floor); `u_y`: upper stand level.
static func _build_boxed_stair(st: _BuildState, cb: CottageBuilder, foot_x: int, z_lo: int, dir_x: int,
		from_floor := &"ground", to_floor := &"upper", going := STAIR_GOING) -> Dictionary:
	var g_y := cb.y0 + 7
	var u_y := cb._y_up
	var rise_total := u_y - g_y
	var n_risers := ceili(float(rise_total) / float(STAIR_RISER))
	var riser := float(rise_total) / float(n_risers)
	var m_treads := n_risers - 1
	var W := STAIR_WIDTH
	var z_hi := z_lo + W - 1
	var run := m_treads * going
	var end_x := foot_x + dir_x * (run - 1)
	var x_lo := mini(foot_x, end_x)
	var x_hi := maxi(foot_x, end_x)
	var timber_g: StringName = st.mats.timber
	var plank_g: StringName = st.mats.plank

	# 1. Cut stairwell opening cleanly through the upper floor deck (u_y - 1) and clear headroom >= 34 over every tread + foot.
	var cut_x0 := mini(x_lo, foot_x - dir_x * 4)
	var cut_x1 := maxi(x_hi, foot_x - dir_x * 4)
	# Clamp strictly inside cottage interior walls (x0+1..x1-1, rz0+1..rz1-1)
	cut_x0 = maxi(cut_x0, cb.x0 + 1)
	cut_x1 = mini(cut_x1, cb.x1 - 1)
	for y in range(u_y - 1, u_y + 34):
		for z in range(z_lo, z_hi + 1):
			for x in range(cut_x0, cut_x1 + 1):
				st.put_w(Vector3i(x, y, z), 0)

	# 2. Build solid grounded timber treads + enclosed under-stair stringer mass (zero floating voxels!).
	var path: Array = []
	for k in range(0, m_treads):
		var ty := g_y + roundi(float(k + 1) * riser)  # stand level on tread k (solid top at ty - 1)
		for g in range(0, going):
			var tx := foot_x + dir_x * (k * going + g)
			if g == going / 2:
				path.append(Vector3i(tx, ty, z_lo + W / 2))
			for z in range(z_lo, z_hi + 1):
				# Solid under-stair support from ground floor g_y up to ty - 1
				for y in range(g_y, ty):
					var is_top := y == ty - 1
					var is_side := z == z_lo or z == z_hi
					var grp := plank_g if is_top else timber_g
					var p := Vector3i(tx, y, z)
					st.put_w(p, st.pal.pick(grp, p.x, p.y, p.z) if is_top else st.pal.groups[grp][0 if is_side else 1])

	# 3. Stepped boxed stair parapet & handrail (SCALE.md S7) along any open lateral side (z_lo - 1 or z_hi + 1).
	# Rises waist-high (+9 vox) above each tread so the 16-vox treads remain clearly visible while preventing side slips!
	for side_z: int in [z_lo - 1, z_hi + 1]:
		if side_z <= cb.z0 or side_z >= cb.z1:
			continue  # flush against exterior wall already!
		for x in range(x_lo, x_hi + 1):
			var dist_f := absi(x - foot_x)
			if dist_f <= 1:
				continue  # keep entry corners open (SCALE.md S7)
			var k_step := clampi(dist_f / going, 0, m_treads - 1)
			var tread_y := g_y + roundi(float(k_step + 1) * riser)
			var top_y := mini(u_y - 1, tread_y + 9)
			var newel := dist_f == 2 or posmod(dist_f, going * 3) == 0
			for y in range(g_y, top_y + 1):
				var p := Vector3i(x, y, side_z)
				var dark := newel or y == top_y or y == tread_y - 1
				st.put_w(p, st.pal.groups[timber_g][0] if dark else st.pal.groups[plank_g][1])

	# 4. Upper-floor balustrade around the stairwell opening (rails at u_y+7 and u_y+13), leaving arrival end open!
	var arr_x := foot_x + dir_x * run  # first upper-floor column at arrival
	for side_z: int in [z_lo - 1, z_hi + 1]:
		if side_z <= cb.rz0 or side_z >= cb.rz1:
			continue
		for x in range(cut_x0, cut_x1 + 1):
			var post := x == cut_x0 or x == cut_x1 or posmod(x - cut_x0, 8) == 0
			if post:
				for y in range(u_y, u_y + 14):
					st.put_w(Vector3i(x, y, side_z), st.pal.groups[timber_g][0])
			else:
				st.put_w(Vector3i(x, u_y + 7, side_z), st.pal.groups[plank_g][1])
				st.put_w(Vector3i(x, u_y + 13, side_z), st.pal.groups[timber_g][0])
	# Guard rail across the back (foot-end) of the stairwell opening on the upper floor (if not against wall)
	var back_rail_x := cut_x0 - 1 if dir_x > 0 else cut_x1 + 1
	if back_rail_x > cb.x0 and back_rail_x < cb.x1:
		for z in range(z_lo - 1, z_hi + 2):
			if z <= cb.rz0 or z >= cb.rz1:
				continue
			var post := z == z_lo - 1 or z == z_hi + 1 or posmod(z - z_lo, 8) == 0
			if post:
				for y in range(u_y, u_y + 14):
					st.put_w(Vector3i(back_rail_x, y, z), st.pal.groups[timber_g][0])
			else:
				st.put_w(Vector3i(back_rail_x, u_y + 7, z), st.pal.groups[plank_g][1])
				st.put_w(Vector3i(back_rail_x, u_y + 13, z), st.pal.groups[timber_g][0])

	var foot_pos := Vector3i(foot_x - dir_x * 5, g_y, z_lo + W / 2)
	var top_pos := Vector3i(arr_x + dir_x * 4, u_y, z_lo + W / 2)
	var link := {
		from_floor = from_floor,
		to_floor = to_floor,
		foot = foot_pos,
		top = top_pos,
		width = W,
		riser = riser,
		going = going,
		steps = n_risers,
		dir = Vector3i(dir_x, 0, 0),
		well = Rect2i(cut_x0, z_lo, cut_x1 - cut_x0 + 1, W),
		path = path,
	}
	st.stair_links.append(link)
	return link


## Solid 6-connected wooden counter/workbench (w along X, d along Z, top at y = top_h - 1).
static func _counter(st: _BuildState, world_o: Vector3i, w: int, d: int, top_h := 13) -> void:
	var tg: StringName = st.mats.timber
	var pg: StringName = st.mats.plank
	for y in range(0, top_h):
		for dz in range(0, d):
			for dx in range(0, w):
				var top := y >= top_h - 2
				var wall := dx == 0 or dx == w - 1 or dz == 0 or dz == d - 1 or y == 0
				if top or wall:
					var grp := pg if (y == top_h - 1 and not (dx == 0 or dx == w - 1 or dz == 0 or dz == d - 1)) else tg
					var p := world_o + Vector3i(dx, y, dz)
					st.put_w(p, st.pal.pick(grp, p.x, p.y, p.z))


## Solid 6-connected grounded tall wooden wall shelf unit (4 shelves, stocked with DungeonKit items!).
## `facing`: direction the open front faces (cardinal). `a`: along width.
static func _stocked_shelf(st: _BuildState, world_o: Vector3i, a: Vector3i, d: Vector3i, w: int, h: int, seed: int, items: Array) -> void:
	var tg: StringName = st.mats.timber
	var pg: StringName = st.mats.plank
	var dep := 6
	for y in range(0, h):
		for j in range(0, dep):
			for i in range(0, w):
				var side := i == 0 or i == w - 1
				var back := j == dep - 1
				var shelf := y == 1 or y == 10 or y == 19 or y == h - 1
				if side or back or shelf:
					var p := world_o + a * i + d * j + Vector3i(0, y, 0)
					st.put_w(p, st.pal.groups[tg if side else pg][0 if (side or back) else 1])
	# Place strictly 6-connected items on each shelf tier!
	for tier_idx in 3:
		var sy: int = [2, 11, 20][tier_idx]
		if sy + 6 >= h:
			continue
		var cur := 2
		var k := 0
		while cur < w - 5:
			var kind: StringName = items[(seed + tier_idx * 3 + k) % items.size()]
			var iw := st.kit.item(kind, world_o + a * cur + d * 1 + Vector3i(0, sy, 0), a, d, seed + tier_idx * 17 + k)
			cur += maxi(iw + 1, 4)
			k += 1


## Strictly 6-connected open ledger book (replaces DungeonKit.item(&"ledger") whose diagonal quill breaks 6-conn).
static func _open_ledger(st: _BuildState, p: Vector3i, a: Vector3i, d: Vector3i) -> void:
	for j in 6:
		for i in 9:
			st.kit.vox(p, a, d, i, j, 0, &"book", 0)
			if i != 4:
				st.kit.vox(p, a, d, i, j, 1, &"linen", 0 if posmod(j, 2) == 0 or i == 0 or i == 8 else 1)
	# Vertical inkpot + grounded brass candlestick right beside it
	st.kit.vox(p, a, d, 10, 3, 0, &"dark", 0)
	st.kit.vox(p, a, d, 10, 3, 1, &"dark", 0)
	st.kit.vox(p, a, d, 10, 3, 2, &"linen", 0)
	st.kit.vox(p, a, d, 10, 3, 3, &"linen", 0)


## Strictly 6-connected balance scales with vertical chain links (zero floating pans!).
static func _scales6(st: _BuildState, p: Vector3i, a: Vector3i, d: Vector3i) -> void:
	for j in range(1, 4):
		for i in range(2, 5):
			st.kit.vox(p, a, d, i, j, 0, &"brass", 0)
	for k in range(1, 8):
		st.kit.vox(p, a, d, 3, 2, k, &"brass", 1)
	for i in range(0, 7):
		st.kit.vox(p, a, d, i, 2, 7, &"brass", 1)
	for e: int in [0, 6]:
		for k in range(3, 7):
			st.kit.vox(p, a, d, e, 2, k, &"iron", 0)  # solid vertical suspension chain!
		for j in range(1, 4):
			for i in range(e - 1, e + 2):
				st.kit.vox(p, a, d, i, j, 3, &"brass", 1)
		st.kit.vox(p, a, d, e, 2, 4, &"gold", 1)


## Solid 6-connected wooden hanging lantern on a straight iron rod attached to ceiling `top` (bottom >= floor + 32!).
static func _hanging_lantern(st: _BuildState, ceiling_p: Vector3i, drop := 6) -> void:
	var lamp_g: StringName = st.mats.lamp
	for k in range(0, drop + 1):
		st.put_w(ceiling_p - Vector3i(0, k, 0), st.pal.groups[&"iron"][0])
	var y0 := ceiling_p.y - drop - 5
	for y in range(y0, y0 + 5):
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var cap := y == y0 or y == y0 + 4
				var corner := absi(dx) == 1 and absi(dz) == 1
				if cap or corner:
					st.put_w(Vector3i(ceiling_p.x + dx, y, ceiling_p.z + dz), st.pal.groups[&"iron"][1 if cap else 0])
				elif dx == 0 and dz == 0:
					st.put_w(Vector3i(ceiling_p.x, y, ceiling_p.z), st.pal.groups[lamp_g][0])
	st.add_light(Vector3(ceiling_p.x + 0.5, y0 + 2.5, ceiling_p.z + 0.5), &"COLD" if st.prof.is_underground else &"LAMP", 1.15, 5.5)


## Spans a grounded 2x2 timber tie-beam wall-to-wall at `y_beam` (across north/south wall plates) and hangs a lantern from it!
static func _hanging_lantern_beam(st: _BuildState, cb: CottageBuilder, x: int, z: int, y_beam: int, drop := 4, use_upper := true) -> void:
	var za := cb.rz0 if use_upper else cb.z0
	var zb := cb.rz1 if use_upper else cb.z1
	var tg: StringName = st.mats.timber
	for zz in range(za, zb + 1):
		for dy in 2:
			st.put_w(Vector3i(x, y_beam + dy, zz), st.pal.groups[tg][0])
			st.put_w(Vector3i(x + 1, y_beam + dy, zz), st.pal.groups[tg][1])
	_hanging_lantern(st, Vector3i(x, y_beam - 1, z), drop)


## Grounded wooden tavern/shop street lantern post (height 34 vox, warm glowing cage).
static func _street_lantern_post(st: _BuildState, lx: int, ly: int, lz: int, arm_dir := Vector3i(1, 0, 0)) -> void:
	var tg: StringName = st.mats.timber
	var lamp_g: StringName = st.mats.lamp
	var stone_g: StringName = st.mats.stone
	for y in range(-2, 3):
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				st.put_g(lx + dx, ly + y, lz + dz, stone_g)
	for y in range(2, 34):
		st.put_g(lx, ly + y, lz, tg, 0)
		st.put_g(lx + 1, ly + y, lz, tg, 1)
	# Bracket arm (6-connected)
	for k in range(0, 6):
		st.put_g(lx + arm_dir.x * k, ly + 33, lz + arm_dir.z * k, &"iron", 0)
	st.put_g(lx + arm_dir.x * 2, ly + 32, lz + arm_dir.z * 2, &"iron", 0)
	var cx := lx + arm_dir.x * 5
	var cz := lz + arm_dir.z * 5
	for y in range(28, 33):
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var cap := y == 28 or y == 32
				var corner := absi(dx) == 1 and absi(dz) == 1
				if cap or corner:
					st.put_g(cx + dx, ly + y, cz + dz, &"iron", 1 if cap else 0)
				elif dx == 0 and dz == 0:
					st.put_g(cx, ly + y, cz, lamp_g, 0)
	st.add_light(Vector3(st.wp(cx, ly + 30, cz)), &"COLD" if st.prof.is_underground else &"LAMP", 1.25, 6.0)


## Woven rug on a floor (replaces floor surface voxels at y - 1, zero obstacle!).
static func _rug(st: _BuildState, x0: int, y_floor: int, z0: int, w: int, d: int, primary := 0, border := 2) -> void:
	var rg: Array = st.pal.groups[&"rug"]
	for dz in range(0, d):
		for dx in range(0, w):
			var edge := dx == 0 or dx == w - 1 or dz == 0 or dz == d - 1
			var pat := posmod(dx + dz, 4) == 0 and dx > 1 and dx < w - 2 and dz > 1 and dz < d - 2
			var idx := border if edge else (1 if pat else primary)
			st.put_w(Vector3i(x0 + dx, y_floor - 1, z0 + dz), rg[idx % rg.size()])


## Simple grounded stone fireplace inglenook against west or north interior wall (6-connected, zero floaters).
static func _interior_hearth(st: _BuildState, wx: int, g_y: int, wz: int, facing: Vector3i, top_h := 34) -> void:
	var sg: StringName = st.mats.hearth_stone
	var tg: StringName = st.mats.timber
	var r := Vector3i(facing.z, 0, -facing.x)
	var lp := func(lx: int, ly: int, lz: int) -> Vector3i:
		return Vector3i(wx, g_y, wz) + r * lx + Vector3i(0, ly, 0) + facing * lz
	for y in range(-1, top_h):
		for lz in range(0, 6):
			for lx in range(-7, 8):
				var back := lz <= 1
				var cheek := absi(lx) >= 5 and lz <= 5
				var hood := y >= 17 and lz <= maxi(1, 5 - (y - 17) / 3)
				if y == -1 or (y < 17 and (back or cheek)) or hood:
					var p: Vector3i = lp.call(lx, y, lz)
					var mantel := y >= 17 and y <= 18 and lz == 5
					st.put_w(p, st.pal.groups[tg][0] if mantel else Masonry.ashlar(st.pal, p.x, p.y, p.z, sg))
				elif y >= 0 and y < 17:
					st.put_w(lp.call(lx, y, lz), 0)
	# Logs & glowing embers on hearth floor (y = 0..1, strictly grounded!)
	for lx in range(-4, 5):
		for lz in range(2, 5):
			var p: Vector3i = lp.call(lx, 0, lz)
			var h := VoxelVolume.hash3(p.x, p.y, p.z)
			st.put_w(p, st.pal.groups[&"wood"][0] if lz == 3 else st.pal.groups[&"char"][0])
			if absi(lx) <= 3 and lz == 3 and h > 0.3:
				st.put_w(lp.call(lx, 1, lz), st.pal.groups[&"ember"][0 if h > 0.6 else 1])
	# Hanging iron kettle solidly on vertical iron rod from hood
	for y in range(6, 18):
		st.put_w(lp.call(0, y, 3), st.pal.groups[&"iron"][0])
	for y in range(4, 8):
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				st.put_w(lp.call(dx, y, 3 + dz), st.pal.groups[&"iron"][1 if y == 7 else 0])
	st.add_light(Vector3(lp.call(0, 6, 4)), &"FIRE", 1.75, 6.5)


## Stacked wood/lumber pile (strictly grounded on skids, 6-connected).
static func _log_pile(st: _BuildState, lx: int, ly: int, lz: int, length: int, rows := 3, sawn := false) -> void:
	var g: StringName = st.mats.plank if sawn else st.mats.bark
	var end_g: StringName = st.mats.plank
	# Grounded sleeper skids under pile
	for sx: int in [1, length - 2]:
		for dz in range(0, rows * 3 + 1):
			st.put_g(lx + sx, ly, lz + dz, st.mats.timber, 0)
	# Stacked tiers narrowing by 1 per tier (pyramid = 100% 6-connected!)
	for tier in range(0, rows):
		var y0 := ly + 1 + tier * 2
		var count := rows - tier
		var z_off := tier * 2
		for idx in range(0, count):
			var z_base := lz + z_off + idx * 3
			for dy in range(0, 2):
				for dz in range(0, 3 if sawn else 2):
					for dx in range(0, length):
						var is_end := dx == 0 or dx == length - 1
						st.put_g(lx + dx, y0 + dy, z_base + dz, end_g if is_end else g, 0 if is_end else (idx % 2))


## Strictly 6-connected biome tree (solid flared trunk + limbs >= 32 vox high + high swaying canopy).
## Leaves sway (non-solid for walkability & floating-voxel solid checks); every solid bark voxel is 6-connected!
static func _biome_tree(st: _BuildState, lx: int, ly: int, lz: int, seed: int, height := 56) -> void:
	var bark_g: StringName = st.mats.bark
	var leaf_g: StringName = st.mats.leaf
	var is_pine: bool = st.plan.biome == &"pine_upland"
	var is_under: bool = st.plan.biome == &"underdeep"
	if is_under:
		# Subterranean giant glowing mushroom cluster instead of surface tree!
		var sh := 20 + int(VoxelVolume.hash3(seed, 1, 7) * 14.0)
		for y in range(-2, sh):
			var rr := 2.4 if y < 4 else 1.5
			for dz in range(-3, 4):
				for dx in range(-3, 4):
					if Vector2(dx, dz).length() <= rr:
						st.put_g(lx + dx, ly + y, lz + dz, &"stone", 0)
		var cap_r := 7
		for dy in range(0, 5):
			var cr := float(cap_r) * (1.0 - float(dy) * 0.16)
			for dz in range(-cap_r, cap_r + 1):
				for dx in range(-cap_r, cap_r + 1):
					if Vector2(dx, dz).length() <= cr:
						st.put_g(lx + dx, ly + sh + dy, lz + dz, &"fungus" if dy <= 1 else &"dmoss", 0)
		st.add_light(Vector3(st.wp(lx, ly + sh, lz)), &"FUNGUS", 0.9, 4.5)
		return
	# Grounded solid trunk rising to `height` with root buttresses at base (strictly 6-connected)
	for y in range(-2, height):
		var rr := 3.6 if y < 3 else (2.5 if y < 12 else (2.0 if y < 34 else 1.4))
		for dz in range(-4, 5):
			for dx in range(-4, 5):
				if Vector2(dx, dz).length() <= rr:
					st.put_g(lx + dx, ly + y, lz + dz, bark_g)
	# Root flares at y = -1..2
	for dir: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		for k in range(2, 6):
			var ry := 2 - (k - 2) / 2
			for y in range(-1, ry + 1):
				st.put_g(lx + dir.x * k, ly + y, lz + dir.y * k, bark_g, 0)
	if is_pine:
		# Conical evergreen needle tiers starting at y >= 32 (SCALE.md T2!)
		for tier in range(0, 5):
			var by := ly + 32 + tier * 7
			var rad := 12 - tier * 2
			for dy in range(0, 8):
				var rr := maxf(1.2, float(rad) * (1.0 - float(dy) / 8.5))
				for dz in range(-rad, rad + 1):
					for dx in range(-rad, rad + 1):
						if Vector2(dx, dz).length() <= rr and st.vol.get_voxel(st.wp(lx + dx, by + dy, lz + dz).x, st.wp(lx + dx, by + dy, lz + dz).y, st.wp(lx + dx, by + dy, lz + dz).z) == 0:
							st.put_g(lx + dx, by + dy, lz + dz, leaf_g)
	else:
		# Broadleaf crown starting strictly above y = 32 (SCALE.md T2) with 4 sturdy branches
		var crown_y := ly + height - 6
		for b_idx in 4:
			var ang := b_idx * TAU / 4.0 + VoxelVolume.hash3(seed, b_idx, 3) * 0.5
			var bx := roundi(cos(ang) * 8.0)
			var bz := roundi(sin(ang) * 8.0)
			# Solid 6-connected branch from trunk at y = height - 16 up to crown center
			var cur := Vector3i(lx, ly + height - 16, lz)
			var tgt := Vector3i(lx + bx, crown_y, lz + bz)
			while cur != tgt:
				if cur.y != tgt.y: cur.y += signi(tgt.y - cur.y)
				elif cur.x != tgt.x: cur.x += signi(tgt.x - cur.x)
				elif cur.z != tgt.z: cur.z += signi(tgt.z - cur.z)
				st.put_g(cur.x, cur.y, cur.z, bark_g, 0)
			# Leafy crown blob around branch tip (strictly above ly + 32!)
			var cr := 11
			for dy in range(-6, 8):
				if crown_y + dy < ly + 32:
					continue
				for dz in range(-cr, cr + 1):
					for dx in range(-cr, cr + 1):
						var n := Vector3(dx / float(cr), dy / 7.5, dz / float(cr)).length()
						var jitter := (VoxelVolume.hash3(lx + bx + dx + seed, dy, lz + bz + dz) - 0.5) * 0.25
						if n <= 1.0 + jitter:
							var p := st.wp(lx + bx + dx, crown_y + dy, lz + bz + dz)
							if st.in_lot(p) and st.vol.get_voxel(p.x, p.y, p.z) == 0:
								st.put_g(lx + bx + dx, crown_y + dy, lz + bz + dz, leaf_g)
		# Central crown dome
		for dy in range(-4, 10):
			for dz in range(-12, 13):
				for dx in range(-12, 13):
					var n := Vector3(dx / 12.0, dy / 9.0, dz / 12.0).length()
					if n <= 1.0 + (VoxelVolume.hash3(lx + dx + seed, dy, lz + dz) - 0.5) * 0.22:
						var p := st.wp(lx + dx, crown_y + 4 + dy, lz + dz)
						if st.in_lot(p) and st.vol.get_voxel(p.x, p.y, p.z) == 0:
							st.put_g(lx + dx, crown_y + 4 + dy, lz + dz, leaf_g)


## Places a projecting painted wooden tavern/shop hanging sign bracket on the south facade (6-connected!).
static func _hanging_sign(st: _BuildState, wx: int, wy: int, wz: int, sign_group := &"rpaint") -> void:
	for dz in range(0, 12):
		st.put_w(Vector3i(wx, wy, wz + dz), st.pal.groups[&"iron"][0])
	st.put_w(Vector3i(wx, wy - 1, wz + 2), st.pal.groups[&"iron"][0])
	st.put_w(Vector3i(wx, wy - 1, wz + 3), st.pal.groups[&"iron"][0])
	# Solid vertical suspension bars from rod to framed sign board
	for dz: int in [4, 10]:
		st.put_w(Vector3i(wx, wy - 1, wz + dz), st.pal.groups[&"iron"][1])
	for y in range(wy - 9, wy - 1):
		for dz in range(3, 12):
			var rim := y == wy - 9 or y == wy - 2 or dz == 3 or dz == 11
			var emblem := absi(y - (wy - 5)) + absi(dz - 7) <= 2
			var g := &"oak" if rim else (&"gold" if emblem else sign_group)
			st.put_w(Vector3i(wx, y, wz + dz), st.pal.groups[g][0])


## Seed-dependent micro-pebble & grass-tuft dressing along south approach (ensures seed flips visibly vary voxels).
static func _seed_approach_pebbles(st: _BuildState) -> void:
	var s: int = int(st.plan.seed)
	var pg: StringName = st.mats.cobble
	for k in range(0, 6):
		var lx := 8 + posmod(int(VoxelVolume.hash3(s, k * 13 + 7, 3) * 997.0), st.lot.x - 16)
		var lz := st.lot.z - 4 + posmod(k, 3)
		var p := st.wp(lx, -1, lz)
		if st.in_lot(p) and st.vol.get_voxel(p.x, p.y, p.z) != 0 and st.vol.get_voxel(p.x, p.y + 1, p.z) == 0:
			st.put_w(p, st.pal.pick(pg, p.x + s, p.y, p.z))


# ===================================================================== 1. granary

static func _build_granary(st: _BuildState) -> void:
	st.fill_ground_pad()
	var is_tithe: bool = st.plan.variant == &"tithe"
	var bx := 5 if is_tithe else 4
	var bz := 3
	var facade := {
		south = ["vent_slit", "loading_door", "vent_slit", "window", "brace_r"].slice(0, bx),
		north = ["brace_l", "vent_slit", "vent_slit", "vent_slit", "brace_r"].slice(0, bx),
		west = ["brace_l", "vent_slit", "brace_r"],
		east = ["brace_l", "vent_slit", "brace_r"],
	}
	if bx == 4:
		facade.south = ["vent_slit", "loading_door", "window", "brace_r"]
		facade.north = ["brace_l", "vent_slit", "vent_slit", "brace_r"]
	var ox := (st.lot.x - (bx * 16 + 1)) / 2
	var oz := 18
	var bp := st.make_cottage_plan(bx, bz, 2.0, facade, {
		plate = 44,
		upper_h = 36,
		jetty_s = 3 if is_tithe else 0,
		entrance = {steps = true, steps_depth = 12, lamp = true, lamp_side = 1},
		porch = {style = &"hood"},
	})
	var cb := st.build_cottage_shell(bp, Vector3i(ox, 0, oz))
	var g_y := cb.y0 + 7
	var u_y := cb._y_up
	st.paint_path(ox + 12, oz + bz * 16 + 12, ox + 38, st.lot.z - 1)

	# Upper gable hoist beam jutting out over the front loading door (classic granary silhouette!)
	var hx := cb.x0 + 1 * 16 + 8
	var hy := cb.wall_top - 4
	for dz in range(0, 12):
		st.put_w(Vector3i(hx, hy, cb.rz1 + dz), st.pal.groups[st.mats.timber][0])
		st.put_w(Vector3i(hx + 1, hy, cb.rz1 + dz), st.pal.groups[st.mats.timber][1])
	for dy in range(1, 10):
		st.put_w(Vector3i(hx, hy - dy, cb.rz1 + 10), st.pal.groups[&"rope"][dy % 2])

	# 16-wide boxed stair along north wall climbing eastward (going 4 on 4-bay, 5 on 5-bay for generous arrival landing!)
	var stair := _build_boxed_stair(st, cb, cb.x0 + 15, cb.z0 + 2, 1, &"ground", &"upper", 5 if bx >= 5 else 4)

	# Ground floor grain bins in south-west corner (leaving >= 14 vox wide approach to the north-west stair foot!)
	var bin_x0 := cb.x0 + 2
	var bin_z0 := cb.z1 - 18
	var bin_z1 := cb.z1 - 3
	for y in range(0, 11):
		for z in range(bin_z0, bin_z1 + 1):
			for x in range(bin_x0, bin_x0 + 11):
				var wall := x == bin_x0 or x == bin_x0 + 10 or z == bin_z0 or z == bin_z1 or z == (bin_z0 + bin_z1) / 2
				if wall:
					st.put_w(Vector3i(x, g_y + y, z), st.pal.groups[st.mats.plank][0 if y == 10 else 1])
				elif y < 9:
					var h_g := 7 + int(VoxelVolume.hash3(x, 1, z) * 2.5)
					if y < h_g:
						st.put_w(Vector3i(x, g_y + y, z), st.pal.pick(&"straw", x, y, z))

	# Stacked grain sacks & barrels along east wall (south of stair arrival zone)
	st.kit.sack(Vector3i(cb.x1 - 7, g_y, cb.z0 + 24), 4)
	st.kit.sack(Vector3i(cb.x1 - 15, g_y, cb.z0 + 24), 3)
	st.kit.barrel(Vector3i(cb.x1 - 6, g_y, cb.z0 + 36), 4, 11)

	# Official's counting desk in the south-east corner (reachable work slot!)
	var desk_o := Vector3i(cb.x1 - 24, g_y, cb.z1 - 11)
	_counter(st, desk_o, 18, 9, 12)
	_open_ledger(st, desk_o + Vector3i(2, 12, 1), Vector3i(1, 0, 0), Vector3i(0, 0, 1))
	_scales6(st, desk_o + Vector3i(11, 12, 5), Vector3i(1, 0, 0), Vector3i(0, 0, 1))
	st.kit.candle(desk_o + Vector3i(16, 12, 2), 3)
	st.kit.stool(desk_o + Vector3i(6, 0, -5))

	# Exterior grain sacks & barrel by front steps (within lot!)
	st.kit.barrel(Vector3i(cb.x0 + 6, cb.y0, cb.z1 + 5), 4, 11)
	st.kit.sack(Vector3i(cb.x1 - 8, cb.y0, cb.z1 + 5), 4)

	# Upper grain loft furnishing (sacks, crates, barrels, grounded tie-beam lantern)
	st.kit.sack(Vector3i(cb.x0 + 7, u_y, cb.rz1 - 8), 4)
	st.kit.sack(Vector3i(cb.x0 + 16, u_y, cb.rz1 - 8), 4)
	st.kit.barrel(Vector3i(cb.x0 + 26, u_y, cb.rz1 - 7), 4, 11)
	st.kit.crate(Vector3i(cb.x1 - 14, u_y, cb.rz1 - 12), Vector3i(11, 10, 9))
	_hanging_lantern(st, Vector3i((cb.x0 + cb.x1) / 2, u_y - 2, (cb.z0 + cb.z1) / 2 + 6), 3)
	_hanging_lantern_beam(st, cb, (cb.x0 + cb.x1) / 2, (cb.rz0 + cb.rz1) / 2, cb.wall_top - 1, 3, true)

	var d0: Dictionary = cb.anchors.doors[0]
	st.door_world_pos = d0.at
	st.door_facing = d0.n
	st.cutaway_y = g_y + 30
	st.floors = [
		{id = &"ground", name = &"Granary Floor", y = g_y, rect = Rect2i(cb.x0 + 1, cb.z0 + 1, cb.x1 - cb.x0 - 1, cb.z1 - cb.z0 - 1), rooms = [&"grain_bin", &"counting_room"]},
		{id = &"upper", name = &"Grain Loft", y = u_y, rect = Rect2i(cb.x0 + 1, cb.rz0 + 1, cb.x1 - cb.x0 - 1, cb.rz1 - cb.rz0 - 1), rooms = [&"grain_bin"]},
	]
	st.add_slot(&"work", &"granary_official_desk", desk_o + Vector3i(8, 0, -6), &"ground", &"counting_room", Vector3i(0, 0, 1))
	st.add_slot(&"work", &"granary_grain_bins", Vector3i(bin_x0 + 17, g_y, (bin_z0 + bin_z1) / 2), &"ground", &"grain_bin", Vector3i(-1, 0, 0))
	st.anchors[&"stair"] = stair


# ===================================================================== 2. watermill

static func _build_watermill(st: _BuildState) -> void:
	st.fill_ground_pad()
	var bx := 5
	var bz := 3
	var ox := 14
	var oz := 18
	var facade := {
		south = ["brace_l", "door", "window", "window", "brace_r"],
		north = ["brace_l", "window", "plain", "window", "brace_r"],
		west = ["brace_l", "plain", "brace_r"],
		east = ["brace_l", "plain", "brace_r"],
	}
	var bp := st.make_cottage_plan(bx, bz, 2.0, facade, {
		plate = 44,
		upper_h = 36,
		chimney = {side = &"west", breast_half = 6, breast_depth = 7, stack_half = 4, stack_depth = 5, shoulder = 20, above_apex = 8},
		entrance = {steps = true, steps_depth = 12, lamp = true, lamp_side = 1},
		porch = {style = &"gabled"},
	})
	var cb := st.build_cottage_shell(bp, Vector3i(ox, 0, oz))
	var g_y := cb.y0 + 7
	var u_y := cb._y_up
	st.paint_path(ox + 16, oz + bz * 16 + 12, ox + 36, st.lot.z - 1)

	# Exterior waterwheel mounted cleanly against the east gable wall!
	var overshot: bool = st.plan.variant == &"overshot" or st.plan.biome == &"pine_upland"
	var wheel_lx := ox + bx * 16 + 2
	var wheel_lz := oz + (bz * 16) / 2
	st.place_op(&"waterwheel", Vector3i(wheel_lx, 0, wheel_lz), {
		facing = Vector3i(1, 0, 0),
		radius = 20,
		width = 8,
		overshot = overshot,
		standalone = false,
	})

	# 16-wide boxed stair along north-west wall climbing eastward
	_build_boxed_stair(st, cb, cb.x0 + 16, cb.z0 + 2, 1)

	# Ground floor millstones op aligned with the waterwheel axle on the east side!
	var ms_local := Vector3i(ox + bx * 16 - 14, 7, oz + (bz * 16) / 2 + 4)
	var ms_res := st.place_op(&"millstones", ms_local, {facing = Vector3i(0, 0, 1)})

	# Warm hearth against west gable (south of stair!)
	_interior_hearth(st, cb.x0 + 2, g_y, cb.z1 - 12, Vector3i(1, 0, 0), 32)

	# Grain sacks, barrels & miller's tally table neatly against south wall (wide clear floor around millstones!)
	st.kit.sack(Vector3i(cb.x1 - 8, g_y, cb.z1 - 7), 4)
	st.kit.barrel(Vector3i(cb.x1 - 18, g_y, cb.z1 - 6), 4, 11)
	var mb_o := Vector3i(cb.x0 + 36, g_y, cb.z1 - 10)
	_counter(st, mb_o, 14, 8, 12)
	_scales6(st, mb_o + Vector3i(2, 12, 2), Vector3i(1, 0, 0), Vector3i(0, 0, 1))
	st.kit.candle(mb_o + Vector3i(11, 12, 2), 3)

	# Upper floor: miller's bedchamber + flour storage loft
	st.kit.bed(Vector3i(cb.x0 + 4, u_y, cb.rz1 - 31), Vector3i(1, 0, 0), Vector3i(0, 0, 1), 16, 28, &"patch", int(st.plan.seed))
	st.kit.chest(Vector3i(cb.x0 + 24, u_y, cb.rz1 - 11), Vector3i(1, 0, 0), Vector3i(0, 0, 1), false)
	st.kit.washstand(Vector3i(cb.x0 + 42, u_y, cb.rz1 - 10), Vector3i(1, 0, 0), Vector3i(0, 0, 1))
	_rug(st, cb.x0 + 24, u_y, cb.rz0 + 22, 22, 14, 1, 2)
	st.kit.sack(Vector3i(cb.x1 - 9, u_y, cb.rz1 - 8), 4)
	st.kit.barrel(Vector3i(cb.x1 - 18, u_y, cb.rz1 - 8), 4, 11)
	_hanging_lantern(st, Vector3i(cb.x0 + 42, u_y - 2, cb.z0 + 32), 3)
	_hanging_lantern_beam(st, cb, (cb.x0 + cb.x1) / 2, (cb.rz0 + cb.rz1) / 2, cb.wall_top - 1, 3, true)

	var d0: Dictionary = cb.anchors.doors[0]
	st.door_world_pos = d0.at
	st.door_facing = d0.n
	st.cutaway_y = g_y + 30
	st.floors = [
		{id = &"ground", name = &"Mill Floor", y = g_y, rect = Rect2i(cb.x0 + 1, cb.z0 + 1, cb.x1 - cb.x0 - 1, cb.z1 - cb.z0 - 1), rooms = [&"mill_floor", &"storeroom"]},
		{id = &"upper", name = &"Miller Loft", y = u_y, rect = Rect2i(cb.x0 + 1, cb.rz0 + 1, cb.x1 - cb.x0 - 1, cb.rz1 - cb.rz0 - 1), rooms = [&"bedchamber"]},
	]
	st.add_slot(&"work", &"mill_stones", Vector3i(ms_res.origin.x - 16, g_y, ms_res.origin.z + 2), &"ground", &"mill_floor", Vector3i(1, 0, 0), &"millstones")
	st.add_slot(&"work", &"mill_tally_bench", mb_o + Vector3i(7, 0, -6), &"ground", &"storeroom", Vector3i(0, 0, 1))
	st.add_slot(&"sleep", &"miller_bed", Vector3i(cb.x0 + 24, u_y, cb.rz1 - 20), &"upper", &"bedchamber", Vector3i(-1, 0, 0))


# ===================================================================== 3. smithy

static func _build_smithy(st: _BuildState) -> void:
	st.fill_ground_pad()
	var bx := 5
	var bz := 3
	var ox := 16
	var oz := 22
	var facade := {
		south = ["brace_l", "door", "open_bay", "shopfront", "brace_r"],
		north = ["brace_l", "plain", "plain", "window", "brace_r"],
		west = ["brace_l", "window", "brace_r"],
		east = ["brace_l", "plain", "brace_r"],
	}
	var bp := st.make_cottage_plan(bx, bz, 1.0, facade, {
		plate = 48,
		chimney = {side = &"west", breast_half = 7, breast_depth = 7, stack_half = 4, stack_depth = 5, shoulder = 22, above_apex = 10},
		entrance = {steps = true, steps_depth = 12, lamp = true, lamp_side = -1},
		materials_override = {floor = &"dflag"},
	})
	var cb := st.build_cottage_shell(bp, Vector3i(ox, 0, oz))
	var g_y := cb.y0 + 7
	st.paint_path(ox + 16, oz + bz * 16 + 12, ox + 52, st.lot.z - 1)

	# Heavy forge_hearth op against the north wall (facing south into the open forge floor!)
	var fh_local := Vector3i(ox + 40, 7, oz + 8)
	var fh_res := st.place_op(&"forge_hearth", fh_local, {facing = Vector3i(0, 0, 1), hood_top = 41})

	# Chimney flue rising above roof directly over the forge_hearth hood!
	var flue_x := cb.x0 + 40
	var flue_z := cb.z0 + 5
	var flue_top: int = int(cb.anchors.get(&"apex", cb.wall_top + 20)) + 8
	for y in range(g_y + 38, flue_top + 1):
		var cap := 1 if y >= flue_top - 1 else 0
		for dz in range(-4 - cap, 4 + cap):
			for dx in range(-4 - cap, 5 + cap):
				var hole: bool = y >= flue_top - 2 and absi(dx) <= 1 and absi(dz) <= 1
				st.put_w(Vector3i(flue_x + dx, y, flue_z + dz), 0 if hole else Masonry.ashlar(st.pal, flue_x + dx, y, flue_z + dz, st.mats.hearth_stone))

	# Blacksmith's anvil op centered in front of the forge with wide clear working space!
	var anv_local := Vector3i(ox + 42, 7, oz + 27)
	var anv_res := st.place_op(&"anvil", anv_local, {facing = Vector3i(0, 0, 1), hot = true})

	# Water quench barrel beside the anvil (south-west of anvil, clear of door keep-clear!)
	var qb_p := Vector3i(cb.x0 + 57, g_y, cb.z0 + 25)
	st.kit.barrel(qb_p, 4, 11)
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			if Vector2(dx, dz).length() <= 2.4:
				st.put_w(qb_p + Vector3i(dx, 10, dz), st.pal.groups[st.mats.water][0])

	# East side: repair counter + weapon & armour display!
	var cnt_o := Vector3i(cb.x1 - 15, g_y, cb.z0 + 28)
	_counter(st, cnt_o, 12, 16, 12)
	st.kit.item(&"box", cnt_o + Vector3i(2, 12, 3), Vector3i(1, 0, 0), Vector3i(0, 0, 1), 11)
	st.kit.item(&"coins", cnt_o + Vector3i(8, 12, 4), Vector3i(1, 0, 0), Vector3i(0, 0, 1), 12)
	st.kit.candle(cnt_o + Vector3i(4, 12, 12), 3)
	# Mounted sword, axe, and shield on east wall + standing armour in north-east corner
	st.kit.armour(Vector3i(cb.x1 - 8, g_y, cb.z0 + 9))
	st.kit.shield(Vector3i(cb.x1 - 2, g_y + 22, cb.z0 + 24), int(st.plan.seed))

	# West coal bunker & iron ingot crates
	st.kit.crate(Vector3i(cb.x0 + 3, g_y, cb.z0 + 4), Vector3i(11, 9, 10))
	st.kit.barrel(Vector3i(cb.x0 + 7, g_y, cb.z0 + 20), 4, 11)

	# Exterior firewood/coal stack & smith's iron hanging sign
	_log_pile(st, ox + bx * 16 + 4, 0, oz + 20, 12, 2, false)
	_hanging_sign(st, cb.x0 + 14, cb.y0 + 36, cb.z1 + 1, &"iron")
	_hanging_lantern_beam(st, cb, cb.x0 + 48, cb.z0 + 26, cb.wall_top - 1, 4, false)

	var d0: Dictionary = cb.anchors.doors[0]
	st.door_world_pos = d0.at
	st.door_facing = d0.n
	st.cutaway_y = g_y + 32
	st.floors = [
		{id = &"ground", name = &"Forge Floor", y = g_y, rect = Rect2i(cb.x0 + 1, cb.z0 + 1, cb.x1 - cb.x0 - 1, cb.z1 - cb.z0 - 1), rooms = [&"forge_floor", &"shopfront"]},
	]
	st.add_slot(&"work", &"smithy_anvil", Vector3i(anv_res.origin.x, g_y, anv_res.origin.z + 8), &"ground", &"forge_floor", Vector3i(0, 0, -1), &"anvil")
	st.add_slot(&"work", &"smithy_forge", Vector3i(fh_res.origin.x - 10, g_y, fh_res.origin.z + 10), &"ground", &"forge_floor", Vector3i(0, 0, -1), &"forge_hearth")
	st.add_slot(&"shop", &"smithy_repair_counter", cnt_o + Vector3i(-6, 0, 8), &"ground", &"shopfront", Vector3i(1, 0, 0))


# ===================================================================== 4. market_cross

static func _build_market_cross(st: _BuildState) -> void:
	st.fill_ground_pad()
	var is_under: bool = st.plan.variant == &"loot_market" or st.prof.is_underground
	var cob_g: StringName = st.mats.cobble
	var curb_g: StringName = st.mats.stone

	# Paved octagonal-accented market square (lx = 6..105, lz = 6..105, flush at y = -1 -> walkable y = 0!)
	for lz in range(6, 106):
		for lx in range(6, 106):
			var border := lx == 6 or lx == 105 or lz == 6 or lz == 105
			var diag := posmod(lx + lz, 14) == 0 or posmod(lx - lz, 14) == 0
			st.put_g(lx, -1, lz, curb_g if (border or diag) else cob_g)
	# Low perimeter stone bollards at corners & edges (leaving wide >= 28 vox openings on all 4 cardinal sides!)
	for bx: int in [8, 28, 82, 102]:
		for bz: int in [8, 102]:
			st.fill_stone_box(Vector3i(bx, 0, bz), Vector3i(bx + 2, 5, bz + 2))
	for bz: int in [28, 82]:
		for bx: int in [8, 102]:
			st.fill_stone_box(Vector3i(bx, 0, bz), Vector3i(bx + 2, 5, bz + 2))
	# South entry cobbled road approach
	st.paint_path(42, 105, 70, st.lot.z - 1, cob_g)

	# Centerpiece market_cross op!
	var mc_res := st.place_op(&"market_cross", Vector3i(56, 0, 52), {
		facing = Vector3i(0, 0, 1),
		underdeep = is_under,
	})

	# Prominent price_board op near the south-west square entrance (P3 visible economy surface!)
	var pb_res := st.place_op(&"price_board", Vector3i(28, 0, 84), {
		facing = Vector3i(0, 0, 1),
		prices = st.plan.get("prices", {}),
	})

	# Two awning-covered merchant stalls flanking the square (west & east), strictly 6-connected!
	_market_stall(st, 16, 0, 34, Vector3i(1, 0, 0), &"rpaint", is_under)
	_market_stall(st, 88, 0, 34, Vector3i(-1, 0, 0), &"dpaint", is_under)

	# Street lantern posts at NE and SE corners
	_street_lantern_post(st, 96, 0, 92, Vector3i(-1, 0, 0))
	_street_lantern_post(st, 14, 0, 14, Vector3i(1, 0, 0))

	st.door_world_pos = st.wp(56, 0, 102)
	st.door_facing = Vector3i(0, 0, 1)
	st.cutaway_y = 46
	st.floors = [
		{id = &"ground", name = &"Market Square", y = st.origin.y, rect = Rect2i(st.origin.x + 8, st.origin.z + 8, 96, 96), rooms = [&"sales_floor"]},
	]
	st.add_slot(&"price_board", &"market_price_board", Vector3i(pb_res.origin.x, st.origin.y, pb_res.origin.z + 9), &"ground", &"sales_floor", Vector3i(0, 0, -1), &"price_board")
	st.add_slot(&"work", &"stall_west_merchant", st.wp(11, 0, 44), &"ground", &"sales_floor", Vector3i(1, 0, 0))
	st.add_slot(&"shop", &"stall_west_shopper", st.wp(28, 0, 44), &"ground", &"sales_floor", Vector3i(-1, 0, 0))
	st.add_slot(&"work", &"stall_east_merchant", st.wp(99, 0, 44), &"ground", &"sales_floor", Vector3i(-1, 0, 0))
	st.add_slot(&"shop", &"stall_east_shopper", st.wp(82, 0, 44), &"ground", &"sales_floor", Vector3i(1, 0, 0))
	st.anchors[&"market_cross"] = mc_res.origin


static func _market_stall(st: _BuildState, lx: int, ly: int, lz: int, facing: Vector3i, stripe_g: StringName, is_under: bool) -> void:
	# 10-deep x 22-long timber market stall with striped cloth awning (height 26..31) & stocked goods!
	var x0 := lx if facing.x > 0 else lx - 2
	var counter_x := lx + 1 if facing.x > 0 else lx - 8
	var tg: StringName = st.mats.timber
	# 4 grounded posts (height 28)
	for px: int in [counter_x, counter_x + 7]:
		for pz: int in [lz, lz + 21]:
			st.fill_timber_box(Vector3i(px, ly - 1, pz), Vector3i(px + 1, ly + 28, pz + 1), true, tg)
	# Overhead tie beams
	st.fill_timber_box(Vector3i(counter_x, ly + 27, lz), Vector3i(counter_x + 8, ly + 28, lz + 1), false, tg)
	st.fill_timber_box(Vector3i(counter_x, ly + 27, lz + 21), Vector3i(counter_x + 8, ly + 28, lz + 22), false, tg)
	st.fill_timber_box(Vector3i(counter_x, ly + 27, lz), Vector3i(counter_x + 1, ly + 28, lz + 22), false, tg)
	st.fill_timber_box(Vector3i(counter_x + 7, ly + 27, lz), Vector3i(counter_x + 8, ly + 28, lz + 22), false, tg)
	# Striped pitched cloth awning (strictly 6-connected!)
	for dx in range(-1, 10):
		var lift := 3 - absi(dx - 4) / 2
		for dz in range(-1, 24):
			var stripe := posmod(dz / 3, 2) == 0
			var ag: StringName = stripe_g if stripe else (&"dplank" if is_under else &"canvas")
			st.put_g(counter_x + dx, ly + 28 + lift, lz + dz, ag, 0)
			if lift > 0:
				st.put_g(counter_x + dx, ly + 27 + lift, lz + dz, ag, 1)
	# Counter & stocked produce / loot
	var co := st.wp(counter_x + 1, ly, lz + 2)
	_counter(st, co, 7, 18, 12)
	if is_under:
		st.kit.item(&"coins", co + Vector3i(2, 12, 3), Vector3i(0, 0, 1), Vector3i(1, 0, 0), 3)
		st.kit.item(&"skull_candle", co + Vector3i(1, 12, 10), Vector3i(0, 0, 1), Vector3i(1, 0, 0), 7)
		st.kit.chest(st.wp(counter_x + 1, ly, lz + 24), Vector3i(1, 0, 0), Vector3i(0, 0, 1), true)
	else:
		st.kit.plate(co + Vector3i(3, 12, 5), &"bread", 1)
		st.kit.plate(co + Vector3i(3, 12, 12), &"cheese", 2)
		st.kit.barrel(st.wp(counter_x + 4, ly, lz + 26), 4, 10)
		st.kit.crate(st.wp(counter_x, ly, lz - 10), Vector3i(8, 8, 8))
	var _unused := x0


# ===================================================================== 5. trading_post

static func _build_trading_post(st: _BuildState) -> void:
	st.fill_ground_pad()
	var bx := 5
	var bz := 3
	var ox := 16
	var oz := 18
	var facade := {
		south = ["shopfront", "door", "shopfront", "window", "brace_r"],
		north = ["brace_l", "window", "plain", "window", "brace_r"],
		west = ["brace_l", "window", "brace_r"],
		east = ["brace_l", "window", "brace_r"],
	}
	var bp := st.make_cottage_plan(bx, bz, 2.0, facade, {
		plate = 44,
		upper_h = 36,
		jetty_s = 3,
		chimney = {side = &"west", breast_half = 6, breast_depth = 7, stack_half = 4, stack_depth = 5, shoulder = 20, above_apex = 8},
		entrance = {steps = true, steps_depth = 12, lamp = true, lamp_side = 1},
		porch = {style = &"hood"},
	})
	var cb := st.build_cottage_shell(bp, Vector3i(ox, 0, oz))
	var g_y := cb.y0 + 7
	var u_y := cb._y_up
	st.paint_path(ox + 16, oz + bz * 16 + 12, ox + 38, st.lot.z - 1)

	# Hanging guild trade sign on front wall
	_hanging_sign(st, cb.x0 + 34, cb.y0 + 36, cb.z1 + 1, &"dpaint")

	# 16-wide boxed stair along north-west wall
	_build_boxed_stair(st, cb, cb.x0 + 16, cb.z0 + 2, 1)

	# Ground floor shop counter on east side (north-south) leaving a full 12-vox aisle behind AND 13-vox walk-around south!
	var cnt_o := Vector3i(cb.x1 - 28, g_y, cb.z0 + 20)
	_counter(st, cnt_o, 8, 16, 12)
	_scales6(st, cnt_o + Vector3i(1, 12, 1), Vector3i(1, 0, 0), Vector3i(0, 0, 1))
	_open_ledger(st, cnt_o + Vector3i(1, 12, 5), Vector3i(0, 0, 1), Vector3i(1, 0, 0))
	st.kit.candle(cnt_o + Vector3i(6, 12, 14), 3)

	# Tall stocked general-store shelves along east wall (open front facing -X into the shop, leaving 14-vox clear aisle!)
	_stocked_shelf(st, Vector3i(cb.x1 - 6, g_y, cb.z0 + 20), Vector3i(0, 0, 1), Vector3i(1, 0, 0), 20, 28, int(st.plan.seed),
			[&"bottles", &"jar", &"books", &"scrolls", &"box", &"clock", &"skull_candle"])

	# Cozy west corner: small hearth well south of stair foot + rug + north-east storage sack (clear of counter aisle!)
	_interior_hearth(st, cb.x0 + 2, g_y, cb.z1 - 12, Vector3i(1, 0, 0), 32)
	_rug(st, cb.x0 + 22, g_y, cb.z0 + 24, 24, 16, 0, 2)
	st.kit.sack(Vector3i(cb.x1 - 7, g_y, cb.z0 + 7), 4)
	# Exterior trade barrel & crate flanking porch
	st.kit.barrel(Vector3i(cb.x0 + 8, cb.y0, cb.z1 + 5), 4, 10)
	st.kit.crate(Vector3i(cb.x1 - 16, cb.y0, cb.z1 + 5), Vector3i(9, 8, 8))

	# Upper floor: merchant's private living quarters & strongbox
	st.kit.bed(Vector3i(cb.x0 + 4, u_y, cb.rz1 - 31), Vector3i(1, 0, 0), Vector3i(0, 0, 1), 16, 28, &"silk", int(st.plan.seed))
	st.kit.wardrobe(Vector3i(cb.x1 - 22, u_y, cb.rz1 - 11), Vector3i(1, 0, 0), Vector3i(0, 0, 1), false, int(st.plan.seed))
	st.kit.chest(Vector3i(cb.x0 + 26, u_y, cb.rz1 - 11), Vector3i(1, 0, 0), Vector3i(0, 0, 1), true)
	_rug(st, cb.x0 + 24, u_y, cb.rz0 + 22, 26, 16, 2, 0)
	_hanging_lantern(st, Vector3i(cb.x0 + 42, u_y - 2, cb.z0 + 30), 3)
	_hanging_lantern_beam(st, cb, (cb.x0 + cb.x1) / 2, (cb.rz0 + cb.rz1) / 2, cb.wall_top - 1, 3, true)

	var d0: Dictionary = cb.anchors.doors[0]
	st.door_world_pos = d0.at
	st.door_facing = d0.n
	st.cutaway_y = g_y + 30
	st.floors = [
		{id = &"ground", name = &"Shopfront", y = g_y, rect = Rect2i(cb.x0 + 1, cb.z0 + 1, cb.x1 - cb.x0 - 1, cb.z1 - cb.z0 - 1), rooms = [&"shopfront", &"storeroom"]},
		{id = &"upper", name = &"Merchant Chamber", y = u_y, rect = Rect2i(cb.x0 + 1, cb.rz0 + 1, cb.x1 - cb.x0 - 1, cb.rz1 - cb.rz0 - 1), rooms = [&"hearth_room"]},
	]
	st.add_slot(&"work", &"shop_counter_merchant", Vector3i(cb.x1 - 14, g_y, cb.z0 + 28), &"ground", &"shopfront", Vector3i(-1, 0, 0))
	st.add_slot(&"shop", &"shop_counter_customer", Vector3i(cb.x1 - 34, g_y, cb.z0 + 28), &"ground", &"shopfront", Vector3i(1, 0, 0))
	st.add_slot(&"sleep", &"merchant_bed", Vector3i(cb.x0 + 24, u_y, cb.rz1 - 20), &"upper", &"hearth_room", Vector3i(-1, 0, 0))


# ===================================================================== 6. tavern

static func _build_tavern(st: _BuildState) -> void:
	st.fill_ground_pad()
	var bx := 6
	var bz := 4
	var ox := 18
	var oz := 18
	var facade := {
		south = ["brace_l", "window", "door", "window", "window", "brace_r"],
		north = ["brace_l", "window", "plain", "window", "window", "brace_r"],
		west = ["brace_l", "plain", "window", "brace_r"],
		east = ["brace_l", "window", "window", "brace_r"],
	}
	var bp := st.make_cottage_plan(bx, bz, 2.0, facade, {
		plate = 44,
		upper_h = 38,
		jetty_s = 4,
		chimney = {side = &"west", breast_half = 7, breast_depth = 8, stack_half = 4, stack_depth = 5, shoulder = 22, above_apex = 10, pots = 2},
		entrance = {steps = true, steps_depth = 12, lamp = true, lamp_side = 1},
		porch = {style = &"gabled"},
	})
	var cb := st.build_cottage_shell(bp, Vector3i(ox, 0, oz))
	var g_y := cb.y0 + 7
	var u_y := cb._y_up
	st.paint_path(ox + 30, oz + bz * 16 + 12, ox + 52, st.lot.z - 1)

	# Iconic painted hanging tavern signboard projecting from the south facade!
	_hanging_sign(st, cb.x0 + 28, cb.y0 + 38, cb.z1 + 1, &"rpaint")

	# 16-wide boxed stair along north-center wall climbing eastward (x0+24 -> x0+69, z0+2..z0+17)
	_build_boxed_stair(st, cb, cb.x0 + 24, cb.z0 + 2, 1)

	# Ground floor taproom:
	# 1. Roaring hearth on west wall + warm wool rug + sleeping tavern cat!
	_interior_hearth(st, cb.x0 + 2, g_y, cb.z0 + 36, Vector3i(1, 0, 0), 33)
	_rug(st, cb.x0 + 12, g_y, cb.z0 + 26, 20, 20, 0, 2)
	st.kit.cat(Vector3i(cb.x0 + 18, g_y, cb.z0 + 26), &"ginger")

	# 2. Oak bar counter on east side (north-south) leaving a full 12-vox walkable bartender aisle between bar & kegs!
	var bar_o := Vector3i(cb.x1 - 30, g_y, cb.z0 + 22)
	_counter(st, bar_o, 8, 18, 13)
	st.kit.mug(bar_o + Vector3i(2, 13, 3), true)
	st.kit.mug(bar_o + Vector3i(2, 13, 8), true)
	st.kit.plate(bar_o + Vector3i(4, 13, 13), &"cheese", 3)
	st.kit.candle(bar_o + Vector3i(5, 13, 16), 3)
	# Taproom ale kegs racked against east wall behind the bar (strictly grounded!)
	for kz: int in [cb.z0 + 26, cb.z0 + 38]:
		st.kit.barrel(Vector3i(cb.x1 - 6, g_y, kz), 4, 12)

	# 3. Kitchen prep table in north-west corner (reachable work slot!)
	var kit_o := Vector3i(cb.x0 + 3, g_y, cb.z0 + 3)
	_counter(st, kit_o, 15, 9, 12)
	st.kit.plate(kit_o + Vector3i(5, 12, 4), &"stew", 5)
	st.kit.plate(kit_o + Vector3i(11, 12, 4), &"bread", 6)

	# 4. Taproom dining table & benches in center taproom (20+ vox clear of front door, bar, and hearth!)
	var tbl_o := Vector3i(cb.x0 + 30, g_y, cb.z0 + 28)
	st.kit.table(tbl_o, 18, 11, 13)
	st.kit.bench(tbl_o + Vector3i(2, 0, -5), 14)
	st.kit.bench(tbl_o + Vector3i(2, 0, 12), 14)
	st.kit.plate(tbl_o + Vector3i(4, 13, 5), &"meat", 7)
	st.kit.mug(tbl_o + Vector3i(11, 13, 4), true)
	st.kit.candle(tbl_o + Vector3i(15, 13, 6), 3)

	# 5. The Chronicle Book lectern table near the hearth/south-west (M4 GAME_PLAN §6!)
	var chr_o := Vector3i(cb.x0 + 6, g_y, cb.z1 - 12)
	_counter(st, chr_o, 14, 9, 12)
	_open_ledger(st, chr_o + Vector3i(2, 12, 1), Vector3i(1, 0, 0), Vector3i(0, 0, 1))
	st.kit.candle(chr_o + Vector3i(12, 12, 6), 4)

	# Upper floor: 2 partitioned RENTED GUEST ROOMS with 12-vox upper hallway & open 14-wide framed doorways!
	var part_z := cb.rz0 + 31  # leaves z = rz0+19..rz0+30 (12 vox clear hallway past stair balustrade!)
	var mid_x := (cb.x0 + cb.x1) / 2
	var door_w_x := cb.x0 + 24
	var door_e_x := mid_x + 20
	for y in range(u_y, cb.wall_top):
		# East-west corridor wall with two open 14-wide x 32-tall framed doorways
		for x in range(cb.x0 + 1, cb.x1):
			var in_d1 := x >= door_w_x and x < door_w_x + 14 and y < u_y + 32
			var in_d2 := x >= door_e_x and x < door_e_x + 14 and y < u_y + 32
			if in_d1 or in_d2:
				continue
			var frame := x == door_w_x - 1 or x == door_w_x + 14 or x == door_e_x - 1 or x == door_e_x + 14 \
				or ((x >= door_w_x - 1 and x <= door_w_x + 14 or x >= door_e_x - 1 and x <= door_e_x + 14) and y == u_y + 32) \
				or y == u_y or y == cb.wall_top - 1
			st.put_w(Vector3i(x, y, part_z), st.pal.groups[st.mats.timber][0] if frame else st.pal.ppick(st.mats.plaster, x, y, part_z, 8.0))
		# Central dividing wall between Guest Room 1 (West) and Guest Room 2 (East)
		for z in range(part_z + 1, cb.rz1):
			var post := z == part_z + 1 or z == cb.rz1 - 1 or y == u_y or y == cb.wall_top - 1
			st.put_w(Vector3i(mid_x, y, z), st.pal.groups[st.mats.timber][0] if post else st.pal.ppick(st.mats.plaster, mid_x, y, z, 8.0))

	# Guest Room 1 (West): cozy patchwork bed, chest, rug, candle
	st.kit.bed(Vector3i(cb.x0 + 4, u_y, cb.rz1 - 31), Vector3i(1, 0, 0), Vector3i(0, 0, 1), 16, 28, &"patch", int(st.plan.seed))
	st.kit.chest(Vector3i(mid_x - 16, u_y, cb.rz1 - 11), Vector3i(1, 0, 0), Vector3i(0, 0, 1), false)
	_rug(st, cb.x0 + 23, u_y, part_z + 5, 16, 16, 0, 2)
	st.kit.candle(Vector3i(mid_x - 10, u_y + 10, cb.rz1 - 7), 3)

	# Guest Room 2 (East): fine linen/silk bed, washstand, rug, candle
	st.kit.bed(Vector3i(cb.x1 - 20, u_y, cb.rz1 - 31), Vector3i(1, 0, 0), Vector3i(0, 0, 1), 16, 28, &"silk", int(st.plan.seed) + 7)
	st.kit.washstand(Vector3i(mid_x + 4, u_y, cb.rz1 - 10), Vector3i(1, 0, 0), Vector3i(0, 0, 1))
	_rug(st, mid_x + 16, u_y, part_z + 5, 16, 16, 1, 2)
	st.kit.candle(Vector3i(mid_x + 7, u_y + 13, cb.rz1 - 6), 3)

	# Hanging warm lanterns (ground & upper rooms on grounded tie-beams!)
	_hanging_lantern(st, Vector3i(cb.x0 + 48, u_y - 2, cb.z0 + 36), 3)
	_hanging_lantern_beam(st, cb, cb.x0 + 24, part_z + 18, cb.wall_top - 1, 3, true)
	_hanging_lantern_beam(st, cb, mid_x + 24, part_z + 18, cb.wall_top - 1, 3, true)

	var d0: Dictionary = cb.anchors.doors[0]
	st.door_world_pos = d0.at
	st.door_facing = d0.n
	st.cutaway_y = g_y + 30
	st.floors = [
		{id = &"ground", name = &"Taproom & Kitchen", y = g_y, rect = Rect2i(cb.x0 + 1, cb.z0 + 1, cb.x1 - cb.x0 - 1, cb.z1 - cb.z0 - 1), rooms = [&"taproom", &"kitchen"]},
		{id = &"upper", name = &"Rented Guest Rooms", y = u_y, rect = Rect2i(cb.x0 + 1, cb.rz0 + 1, cb.x1 - cb.x0 - 1, cb.rz1 - cb.rz0 - 1), rooms = [&"guest_room_1", &"guest_room_2"]},
	]
	st.add_slot(&"bar", &"tavern_bar_customer", Vector3i(bar_o.x - 6, g_y, bar_o.z + 10), &"ground", &"taproom", Vector3i(1, 0, 0))
	st.add_slot(&"work", &"tavern_bartender", Vector3i(bar_o.x + 14, g_y, bar_o.z + 10), &"ground", &"taproom", Vector3i(-1, 0, 0))
	st.add_slot(&"work", &"tavern_kitchen", Vector3i(kit_o.x + 8, g_y, kit_o.z + 14), &"ground", &"kitchen", Vector3i(0, 0, -1))
	st.add_slot(&"sleep", &"guest_room_1", Vector3i(cb.x0 + 29, u_y, part_z + 14), &"upper", &"guest_room_1", Vector3i(-1, 0, 0))
	st.add_slot(&"sleep", &"guest_room_2", Vector3i(mid_x + 25, u_y, part_z + 14), &"upper", &"guest_room_2", Vector3i(1, 0, 0))
	st.anchors[&"chronicle_book"] = chr_o + Vector3i(6, 13, 4)


# ===================================================================== 7. chapel

static func _build_chapel(st: _BuildState) -> void:
	st.fill_ground_pad()
	var bx := 5
	var bz := 3
	var ox := 18
	var oz := 22
	var facade := {
		south = ["arched", "door", "arched", "arched", "brace_r"],
		north = ["brace_l", "arched", "arched", "arched", "brace_r"],
		west = ["brace_l", "arched", "brace_r"],
		east = ["brace_l", "arched", "brace_r"],
	}
	var bp := st.make_cottage_plan(bx, bz, 1.0, facade, {
		plate = 48,
		pitch = 1.25,
		entrance = {steps = true, steps_depth = 12, lamp = true, lamp_side = 1},
		porch = {style = &"gabled"},
		materials_override = {floor = &"dflag"},
	})
	# Chapel uses dignified stone masonry infill (while still keeping biome roof, timber, plinth, & stained glass!)
	var cb := st.build_cottage_shell(bp, Vector3i(ox, 0, oz), &"stone")
	var g_y := cb.y0 + 7
	st.paint_path(ox + 16, oz + bz * 16 + 12, ox + 36, st.lot.z - 1, st.mats.cobble)

	# Bell-cote & roof cross turret perched cleanly on the west ridge apex (if roofed!)
	if not cb.no_roof:
		var rx := cb.x0 + 16
		var rz := (cb.rz0 + cb.rz1) / 2
		var apex: int = int(cb.anchors.get(&"apex", cb.wall_top + 24))
		for y in range(apex - 4, apex + 16):
			for dz in range(-4, 5):
				for dx in range(-4, 5):
					var post := absi(dx) >= 3 and absi(dz) >= 3
					var base := y <= apex + 2
					var roof_c := y >= apex + 12 and absi(dx) + absi(dz) <= (apex + 16 - y) * 2
					if base or post or roof_c:
						st.put_w(Vector3i(rx + dx, y, rz + dz), Masonry.ashlar(st.pal, rx + dx, y, rz + dz, st.mats.stone))
		# Brass bell hung inside bell-cote (connected to top!)
		for y in range(apex + 6, apex + 13):
			var br := 1 if y > apex + 8 else 2
			for dz in range(-br, br + 1):
				for dx in range(-br, br + 1):
					if absi(dx) + absi(dz) <= br + 1:
						st.put_w(Vector3i(rx + dx, y, rz + dz), st.pal.groups[&"brass"][1 if y < apex + 10 else 0])
		# Stone cross atop bell-cote
		for y in range(apex + 16, apex + 24):
			st.put_w(Vector3i(rx, y, rz), st.pal.groups[st.mats.stone][0])
		for dz in range(-3, 4):
			st.put_w(Vector3i(rx, apex + 20, rz + dz), st.pal.groups[st.mats.stone][0])

	# Central crimson woven aisle runner from west nave up to east sanctuary dais!
	var zc := (cb.z0 + cb.z1) / 2
	_rug(st, cb.x0 + 16, g_y, zc - 4, cb.x1 - cb.x0 - 34, 9, 0, 2)

	# Two rows of oak pews flanking the wide 16-vox central nave aisle (north & south)
	for px: int in [cb.x0 + 36, cb.x0 + 48]:
		# North pew (facing east)
		for z in range(cb.z0 + 4, zc - 8):
			for y in range(0, 14):
				var seat := y == 7
				var back := px == px and y < 14
				if y <= 7 and (z == cb.z0 + 4 or z == zc - 9):
					st.put_w(Vector3i(px, g_y + y, z), st.pal.groups[st.mats.timber][0])
					st.put_w(Vector3i(px + 1, g_y + y, z), st.pal.groups[st.mats.timber][0])
					st.put_w(Vector3i(px + 2, g_y + y, z), st.pal.groups[st.mats.timber][0])
					st.put_w(Vector3i(px + 3, g_y + y, z), st.pal.groups[st.mats.timber][0])
				if seat:
					for dx in 4:
						st.put_w(Vector3i(px + dx, g_y + 7, z), st.pal.groups[st.mats.plank][1])
				if back and y >= 7:
					st.put_w(Vector3i(px, g_y + y, z), st.pal.groups[st.mats.timber][1])
		# South pew (keeping well clear of front door keep-clear zone!)
		if px >= cb.x0 + 46:
			for z in range(zc + 9, cb.z1 - 4):
				for y in range(0, 14):
					if y <= 7 and (z == zc + 9 or z == cb.z1 - 5):
						for dx in 4:
							st.put_w(Vector3i(px + dx, g_y + y, z), st.pal.groups[st.mats.timber][0])
					if y == 7:
						for dx in 4:
							st.put_w(Vector3i(px + dx, g_y + 7, z), st.pal.groups[st.mats.plank][1])
					if y >= 7:
						st.put_w(Vector3i(px, g_y + y, z), st.pal.groups[st.mats.timber][1])

	# Raised east Sanctuary dais (single walkable 3-vox step, flush across east bay!)
	var dais_x := cb.x1 - 20
	for y in range(0, 3):
		for z in range(cb.z0 + 1, cb.z1):
			for x in range(dais_x, cb.x1):
				st.put_w(Vector3i(x, g_y + y, z), Masonry.ashlar(st.pal, x, g_y + y, z, st.mats.stone))
	var s_y := g_y + 3

	# Dressed stone Altar centered on the sanctuary dais with linen cloth, gold chalice & twin candles!
	var alt_x := cb.x1 - 10
	for y in range(0, 13):
		for dz in range(-8, 9):
			for dx in range(-4, 5):
				var top := y == 12
				var cloth := y >= 10 and (dx == -4 or absi(dz) == 8)
				var g: StringName = &"linen" if (top or cloth) else st.mats.stone
				st.put_w(Vector3i(alt_x + dx, s_y + y, zc + dz), st.pal.groups[g][0] if (top or cloth) else Masonry.ashlar(st.pal, alt_x + dx, s_y + y, zc + dz, g))
	st.kit.candle(Vector3i(alt_x - 1, s_y + 13, zc - 6), 5)
	st.kit.candle(Vector3i(alt_x - 1, s_y + 13, zc + 6), 5)
	# Gold chalice & holy book on altar center
	for dy in range(0, 4):
		st.put_w(Vector3i(alt_x, s_y + 13 + dy, zc), st.pal.groups[&"gold"][1 if dy >= 2 else 0])
	st.put_w(Vector3i(alt_x, s_y + 16, zc - 1), st.pal.groups[&"gold"][1])
	st.put_w(Vector3i(alt_x, s_y + 16, zc + 1), st.pal.groups[&"gold"][1])

	# Priest's study & vestry desk in north-west bay (work slot!)
	var vest_o := Vector3i(cb.x0 + 3, g_y, cb.z0 + 3)
	_counter(st, vest_o, 18, 9, 12)
	_open_ledger(st, vest_o + Vector3i(2, 12, 1), Vector3i(1, 0, 0), Vector3i(0, 0, 1))
	st.kit.item(&"books", vest_o + Vector3i(12, 12, 2), Vector3i(1, 0, 0), Vector3i(0, 0, 1), 19)
	st.kit.candle(vest_o + Vector3i(16, 12, 6), 4)
	_hanging_lantern_beam(st, cb, cb.x0 + 32, zc, cb.wall_top - 1, 4, false)
	_hanging_lantern_beam(st, cb, cb.x1 - 24, zc, cb.wall_top - 1, 4, false)

	var d0: Dictionary = cb.anchors.doors[0]
	st.door_world_pos = d0.at
	st.door_facing = d0.n
	st.cutaway_y = g_y + 32
	st.floors = [
		{id = &"ground", name = &"Nave & Sanctuary", y = g_y, rect = Rect2i(cb.x0 + 1, cb.z0 + 1, cb.x1 - cb.x0 - 1, cb.z1 - cb.z0 - 1), rooms = [&"nave", &"sanctuary", &"library"]},
	]
	st.add_slot(&"shrine", &"chapel_altar", Vector3i(dais_x + 4, s_y, zc), &"ground", &"sanctuary", Vector3i(1, 0, 0))
	st.add_slot(&"work", &"chapel_priest_desk", Vector3i(vest_o.x + 9, g_y, vest_o.z + 14), &"ground", &"library", Vector3i(0, 0, -1))


# ===================================================================== 8. grove_sanctuary

static func _build_grove_sanctuary(st: _BuildState) -> void:
	st.fill_ground_pad(st.mats.moss if st.plan.biome == &"deepwood" else st.mats.ground)
	var cx := st.lot.x / 2
	var cz := st.lot.z / 2

	# Soft mossy ring & stepping stones leading from south entrance to central sanctuary altar!
	for lz in range(12, st.lot.z - 10):
		for lx in range(12, st.lot.x - 12):
			var d := Vector2(lx - cx, lz - cz).length()
			if d <= 36.0:
				var ring := absf(d - 28.0) < 2.2
				var g: StringName = st.mats.stone if ring else st.mats.moss
				st.put_g(lx, -1, lz, g)
	# Stepping stone path from south entrance (lz = 112 -> 72)
	for lz in range(cz + 12, st.lot.z - 2):
		for lx in range(cx - 6, cx + 7):
			var flag := posmod(lz, 7) < 5 and absi(lx - cx) <= 4
			if flag:
				st.put_g(lx, -1, lz, st.mats.stone)

	# 4 ancient sacred trees framing the 4 corners of the grove (high canopy >= 32 vox, trunks clear of inner circle!)
	_biome_tree(st, 18, 0, 18, int(st.plan.seed) + 1, 58)
	_biome_tree(st, st.lot.x - 19, 0, 18, int(st.plan.seed) + 2, 62)
	_biome_tree(st, 18, 0, st.lot.z - 22, int(st.plan.seed) + 3, 56)
	_biome_tree(st, st.lot.x - 19, 0, st.lot.z - 22, int(st.plan.seed) + 4, 60)

	# 3 carved_post ops arranged in a sacred arc facing inward toward the central offering altar!
	var cp_n := st.place_op(&"carved_post", Vector3i(cx, 0, cz - 26), {facing = Vector3i(0, 0, 1), height = 40})
	st.place_op(&"carved_post", Vector3i(cx - 26, 0, cz - 4), {facing = Vector3i(1, 0, 0), height = 36})
	st.place_op(&"carved_post", Vector3i(cx + 26, 0, cz - 4), {facing = Vector3i(-1, 0, 0), height = 36})

	# South entry portal: twin low mossy stone cairns & wildflowers (wide 20-vox clear gap!)
	for sx: int in [cx - 12, cx + 10]:
		st.fill_stone_box(Vector3i(sx, -1, st.lot.z - 16), Vector3i(sx + 3, 7, st.lot.z - 13))
		st.put_g(sx + 1, 8, st.lot.z - 15, st.mats.glow, 0)
		st.add_light(Vector3(st.wp(sx + 1, 9, st.lot.z - 15)), &"FUNGUS" if st.plan.biome in [&"deepwood", &"underdeep"] else &"LAMP", 0.9, 5.0)

	# Central mossy stone offering altar slab (width 14 x depth 10 x height 9) with offerings & candles!
	for y in range(-1, 9):
		for dz in range(-5, 6):
			for dx in range(-7, 8):
				var top := y == 8
				var base := y <= 2 or (absi(dx) <= 5 and absi(dz) <= 3) or y >= 7
				if base:
					var m := top and VoxelVolume.hash3(dx + int(st.plan.seed), y, dz) > 0.65
					st.put_g(cx + dx, y, cz + dz, st.mats.moss if m else st.mats.stone)
	st.kit.candle(st.wp(cx - 5, 9, cz - 3), 4)
	st.kit.candle(st.wp(cx + 5, 9, cz - 3), 4)
	st.kit.item(&"scrolls", st.wp(cx - 2, 9, cz - 2), Vector3i(1, 0, 0), Vector3i(0, 0, 1), 3)
	st.kit.item(&"bottles", st.wp(cx + 2, 9, cz), Vector3i(1, 0, 0), Vector3i(0, 0, 1), 9)

	# Keeper's hearth & herb station in the south-west arc of the grove (work slot!)
	var hx := cx - 22
	var hz := cz + 22
	# Grounded stone fire-ring (radius 5) with burning logs & embers
	for dz in range(-5, 6):
		for dx in range(-5, 6):
			var d := Vector2(dx, dz).length()
			if d >= 3.3 and d <= 5.2:
				st.put_g(hx + dx, 0, hz + dz, st.mats.stone)
				st.put_g(hx + dx, 1, hz + dz, st.mats.stone)
			elif d < 3.0:
				st.put_g(hx + dx, 0, hz + dz, &"wood" if absi(dx) <= 1 else &"char", 0)
				if d < 1.8:
					st.put_g(hx + dx, 1, hz + dz, &"ember", 0)
	st.add_light(Vector3(st.wp(hx, 4, hz)), &"FIRE", 1.5, 6.0)
	# Keeper's wooden herb table & stool right beside the fire ring!
	var kt_o := st.wp(hx + 8, 0, hz - 3)
	_counter(st, kt_o, 12, 8, 11)
	st.kit.item(&"jar", kt_o + Vector3i(2, 11, 2), Vector3i(1, 0, 0), Vector3i(0, 0, 1), 4)
	st.kit.item(&"bottles", kt_o + Vector3i(7, 11, 2), Vector3i(1, 0, 0), Vector3i(0, 0, 1), 5)
	st.kit.stool(st.wp(hx - 8, 0, hz))

	# Natural wildflowers & ferns scattered safely on outer mossy rim (sway > 0 -> walk-through!)
	for k in 24:
		var ang := k * TAU / 24.0
		var rad := 31.0 + VoxelVolume.hash3(int(st.plan.seed), k, 11) * 8.0
		var fx := cx + roundi(cos(ang) * rad)
		var fz := cz + roundi(sin(ang) * rad)
		if fz > st.lot.z - 20 and absi(fx - cx) < 12:
			continue
		if st.in_lot(st.wp(fx, 0, fz)) and st.vol.get_voxel(st.wp(fx, 0, fz).x, st.wp(fx, 0, fz).y, st.wp(fx, 0, fz).z) == 0:
			st.put_g(fx, 0, fz, &"flower" if k % 3 == 0 else &"fern")

	st.door_world_pos = st.wp(cx, 0, st.lot.z - 8)
	st.door_facing = Vector3i(0, 0, 1)
	st.cutaway_y = 44
	st.floors = [
		{id = &"ground", name = &"Sacred Grove Clearing", y = st.origin.y, rect = Rect2i(st.origin.x + 14, st.origin.z + 14, st.lot.x - 28, st.lot.z - 28), rooms = [&"shrine_niche", &"camp_hearth"]},
	]
	st.add_slot(&"shrine", &"grove_altar", st.wp(cx, 0, cz + 11), &"ground", &"shrine_niche", Vector3i(0, 0, -1))
	st.add_slot(&"shrine", &"grove_carved_post", Vector3i(cp_n.origin.x, st.origin.y, cp_n.origin.z + 8), &"ground", &"shrine_niche", Vector3i(0, 0, -1), &"carved_post")
	st.add_slot(&"work", &"grove_keeper_hearth", st.wp(hx, 0, hz + 10), &"ground", &"camp_hearth", Vector3i(0, 0, -1))


# ===================================================================== 9. charcoal_camp

static func _build_charcoal_camp(st: _BuildState) -> void:
	st.fill_ground_pad()
	# Trodden work clearing dirt/ash pad in the east half
	st.paint_path(52, 22, 102, 86, &"dirt")
	st.paint_path(22, 66, 60, st.lot.z - 1, st.mats.path)

	# Small burner's timber hut on the west side (3x2 bays, 1 storey, walkable!)
	var ox := 10
	var oz := 22
	var facade := {
		south = ["window", "door", "brace_r"],
		north = ["brace_l", "window", "brace_r"],
		west = ["brace_l", "brace_r"],
		east = ["brace_l", "window"],
	}
	var bp := st.make_cottage_plan(3, 2, 1.0, facade, {
		plate = 44,
		chimney = {side = &"west", breast_half = 5, breast_depth = 6, stack_half = 3, stack_depth = 4, shoulder = 18, above_apex = 7},
		entrance = {steps = true, steps_depth = 12, lamp = true, lamp_side = 1},
	})
	var cb := st.build_cottage_shell(bp, Vector3i(ox, 0, oz))
	var g_y := cb.y0 + 7

	# Furnish burner's hut: cozy pallet bed, tool chest, stool, bread & candle
	st.kit.bed(Vector3i(cb.x0 + 3, g_y, cb.z0 + 3), Vector3i(0, 0, 1), Vector3i(1, 0, 0), 14, 26, &"plain", int(st.plan.seed))
	st.kit.chest(Vector3i(cb.x1 - 16, g_y, cb.z0 + 3), Vector3i(1, 0, 0), Vector3i(0, 0, 1), false)
	st.kit.candle(Vector3i(cb.x1 - 10, g_y + 10, cb.z0 + 7), 3)
	st.kit.barrel(Vector3i(cb.x1 - 7, g_y, cb.z1 - 7), 4, 10)
	_hanging_lantern_beam(st, cb, (cb.x0 + cb.x1) / 2, (cb.z0 + cb.z1) / 2, cb.wall_top - 1, 3, false)

	# Smoldering charcoal_clamp op in the east yard!
	var cc_res := st.place_op(&"charcoal_clamp", Vector3i(84, 0, 48), {facing = Vector3i(0, 0, 1), radius = 15, height = 19})

	# Cordwood billet pile, chopping block with embedded axe, & piled charcoal sacks!
	_log_pile(st, 68, 0, 74, 16, 3, false)
	# Chopping block (grounded stump + iron axe bitten cleanly into the top!)
	for y in range(-1, 8):
		for dz in range(-3, 4):
			for dx in range(-3, 4):
				if Vector2(dx, dz).length() <= 3.2:
					st.put_g(96 + dx, y, 78 + dz, st.mats.bark if Vector2(dx, dz).length() > 2.2 else st.mats.plank)
	for y in range(8, 13):
		st.put_g(96, y, 78, &"iron", 1 if y < 10 else 0)
		st.put_g(97, y, 78, &"iron", 0)
	for k in range(0, 7):
		var hy := 12 + k / 2
		st.put_g(96, hy, 78 + k, st.mats.timber, 0)
		if k > 0 and hy != 12 + (k - 1) / 2:
			st.put_g(96, hy - 1, 78 + k, st.mats.timber, 0)
	# Charcoal sacks
	st.kit.sack(st.wp(68, 0, 26), 4)
	st.kit.sack(st.wp(77, 0, 24), 4)
	_street_lantern_post(st, 60, 0, 76, Vector3i(1, 0, 0))
	# Forest corner tree framing the camp
	_biome_tree(st, 100, 0, 16, int(st.plan.seed) + 9, 54)

	var d0: Dictionary = cb.anchors.doors[0]
	st.door_world_pos = d0.at
	st.door_facing = d0.n
	st.cutaway_y = g_y + 28
	st.floors = [
		{id = &"ground", name = &"Burner Hut", y = g_y, rect = Rect2i(cb.x0 + 1, cb.z0 + 1, cb.x1 - cb.x0 - 1, cb.z1 - cb.z0 - 1), rooms = [&"tent_interior"]},
		{id = &"yard", name = &"Charcoal Clearing", y = st.origin.y, rect = Rect2i(st.origin.x + 56, st.origin.z + 20, 50, 72), rooms = [&"camp_hearth"]},
	]
	st.add_slot(&"work", &"charcoal_clamp_tend", Vector3i(cc_res.origin.x, st.origin.y, cc_res.origin.z + 20), &"yard", &"camp_hearth", Vector3i(0, 0, -1), &"charcoal_clamp")
	st.add_slot(&"work", &"charcoal_chopping", st.wp(92, 0, 86), &"yard", &"camp_hearth", Vector3i(0, 0, -1))
	st.add_slot(&"sleep", &"burner_hut_bed", Vector3i(cb.x0 + 34, g_y, cb.z0 + 16), &"ground", &"tent_interior", Vector3i(-1, 0, 0))


# ===================================================================== 10. sawmill

static func _build_sawmill(st: _BuildState) -> void:
	st.fill_ground_pad()
	var is_water_saw: bool = st.plan.variant == &"water_sawmill" or st.plan.biome == &"pine_upland"
	var bx := 5
	var bz := 3
	var ox := 14
	var oz := 18
	var facade := {
		south = ["open_bay", "open_bay", "open_bay", "window", "brace_r"],
		north = ["brace_l", "open_bay", "open_bay", "window", "brace_r"],
		west = ["brace_l", "open_bay", "brace_r"],
		east = ["brace_l", "plain", "brace_r"],
	}
	var bp := st.make_cottage_plan(bx, bz, 1.0, facade, {
		plate = 46,
		entrance = {steps = true, steps_depth = 12, lamp = true, lamp_side = 1},
	})
	var cb := st.build_cottage_shell(bp, Vector3i(ox, 0, oz))
	var g_y := cb.y0 + 7
	st.paint_path(ox + 10, oz + bz * 16 + 12, ox + 52, st.lot.z - 1)

	# Wide walkable timber entry steps across bay 1 & bay 2 (flush D3: two 6-deep treads!)
	var sx0 := cb.x0 + 18
	var sx1 := cb.x0 + 46
	for x in range(sx0, sx1 + 1):
		for z in range(cb.z1 + 1, cb.z1 + 13):
			var top_s := cb.y0 + 6 if z <= cb.z1 + 6 else cb.y0 + 3
			for y in range(cb.y0 - 4, top_s + 1):
				st.put_w(Vector3i(x, y, z), st.pal.pick(st.mats.timber, x, y, z))

	# Hero saw_frame op centered cleanly inside the covered open-bay mill shed!
	var sf_local := Vector3i(ox + 34, 7, oz + 24)
	var sf_res := st.place_op(&"saw_frame", sf_local, {facing = Vector3i(0, 0, 1)})

	# Pine upland water_sawmill signature: mount an overshot waterwheel on the east gable!
	if is_water_saw:
		st.place_op(&"waterwheel", Vector3i(ox + bx * 16 + 2, 0, oz + (bz * 16) / 2), {
			facing = Vector3i(1, 0, 0),
			radius = 20,
			width = 8,
			overshot = true,
			standalone = false,
		})

	# East tool bench & stacked sawn lumber inside the mill shed
	var wb_o := Vector3i(cb.x1 - 18, g_y, cb.z0 + 4)
	_counter(st, wb_o, 15, 9, 12)
	_open_ledger(st, wb_o + Vector3i(2, 12, 1), Vector3i(1, 0, 0), Vector3i(0, 0, 1))
	st.kit.candle(wb_o + Vector3i(12, 12, 6), 3)
	st.kit.barrel(Vector3i(cb.x1 - 7, g_y, cb.z1 - 7), 4, 11)
	_hanging_lantern_beam(st, cb, cb.x1 - 16, (cb.z0 + cb.z1) / 2, cb.wall_top - 1, 4, false)

	# Exterior lumber yard: raw logs on south-west, neat sawn planks on south-east!
	_log_pile(st, ox + 2, 0, oz + bz * 16 + 18, 20, 3, false)
	_log_pile(st, ox + 52, 0, oz + bz * 16 + 18, 20, 3, true)

	st.door_world_pos = Vector3i(cb.x0 + 24, g_y, cb.z1)
	st.door_facing = Vector3i(0, 0, 1)
	st.cutaway_y = g_y + 32
	st.floors = [
		{id = &"ground", name = &"Sawmill Floor", y = g_y, rect = Rect2i(cb.x0 + 1, cb.z0 + 1, cb.x1 - cb.x0 - 1, cb.z1 - cb.z0 - 1), rooms = [&"workshop_floor", &"storeroom"]},
		{id = &"yard", name = &"Timber Yard", y = st.origin.y, rect = Rect2i(st.origin.x + 12, st.origin.z + oz + bz * 16 + 14, 88, 28), rooms = [&"yard"]},
	]
	st.add_slot(&"work", &"sawmill_saw_frame", Vector3i(sf_res.origin.x, g_y, sf_res.origin.z + 12), &"ground", &"workshop_floor", Vector3i(0, 0, -1), &"saw_frame")
	st.add_slot(&"work", &"sawmill_lumber_bench", wb_o + Vector3i(7, 0, 14), &"ground", &"storeroom", Vector3i(0, 0, -1))


# ===================================================================== 11. fishery

static func _build_fishery(st: _BuildState) -> void:
	st.fill_ground_pad()
	var water_g: StringName = st.mats.water
	var bed_g: StringName = &"pebble" if st.pal.groups.has(&"pebble") else st.mats.sub
	var tg: StringName = st.mats.timber
	var pg: StringName = st.mats.plank

	# 1. Carve northern water basin (lz = 4..72, solid pebble bed at y = -7..-5, water at y = -4..-2)
	for lz in range(4, 73):
		for lx in range(4, st.lot.x - 4):
			for y in range(-7, 0):
				if y <= -5:
					st.put_g(lx, y, lz, bed_g)
				elif y <= -2:
					st.put_g(lx, y, lz, water_g)
				else:
					st.put_w(st.wp(lx, y, lz), 0)
	# Shoreline stone/mud bank reinforcement along lz = 73..76
	for lx in range(4, st.lot.x - 4):
		for lz in range(73, 77):
			for y in range(-7, 0):
				st.put_g(lx, y, lz, st.mats.stone if y >= -2 else st.mats.sub)
	# Shore path approach on south side
	st.paint_path(42, 86, 72, st.lot.z - 1)

	# 2. Timber pile pier deck (lx = 12..115, lz = 20..76, deck planks at y = +3 -> stand level y = +4!)
	var deck_y := 4
	for px in range(14, 115, 16):
		for pz in range(22, 77, 16):
			st.fill_timber_box(Vector3i(px, -6, pz), Vector3i(px + 2, deck_y - 1, pz + 2), true, tg)
	# Longitudinal deck bearers at y = 2 & staggered plank deck at y = 3
	for px in range(14, 115, 16):
		st.fill_timber_box(Vector3i(px, 2, 20), Vector3i(px + 1, 2, 76), false, tg)
	for lz in range(20, 77):
		for lx in range(12, 116):
			st.put_g(lx, 3, lz, pg, 0 if posmod(lx, 4) != 0 else 1)
	# Pier edge mooring bollards & safety rail along west/north-east edges
	for bx: int in [14, 62, 112]:
		st.fill_timber_box(Vector3i(bx, deck_y, 21), Vector3i(bx + 2, deck_y + 6, 23), true, tg)

	# 3. Wide walkable timber gangway ramp from south shore (y = 0) up to pier deck (y = 4)!
	# Two 6-deep treads: rise 2 at lz = 83..88 (top y = 1 -> stand y = 2), rise 2 at lz = 77..82 (top y = 3 -> stand y = 4)!
	for lx in range(46, 68):
		for lz in range(77, 89):
			var top_r := 3 if lz <= 82 else 1
			for y in range(-2, top_r + 1):
				st.put_g(lx, y, lz, pg if y == top_r else tg)

	# 4. Timber boathouse / fish-shed standing cleanly on the west half of the pier (y0 = -3 -> floor y = +4!)
	var ox := 14
	var oz := 24
	var bx := 3
	var bz := 3
	var facade := {
		south = ["window", "door", "brace_r"],
		north = ["brace_l", "window", "brace_r"],
		west = ["brace_l", "window", "brace_r"],
		east = ["brace_l", "window", "brace_r"],
	}
	var bp := st.make_cottage_plan(bx, bz, 1.0, facade, {
		plate = 44,
		plinth_top = 6,
		chimney = {side = &"west", breast_half = 5, breast_depth = 6, stack_half = 3, stack_depth = 4, shoulder = 18, above_apex = 7},
		entrance = {steps = false, steps_depth = 0, lamp = true, lamp_side = 1},
	})
	var cb := st.build_cottage_shell(bp, Vector3i(ox, -3, oz))
	var g_y := cb.y0 + 7  # == origin.y + 4 == deck_y! Flush with the timber pier!

	# Furnish inside the fish-shed: smoke-hearth, fish-cleaning bench, fish barrels, lantern
	_interior_hearth(st, cb.x0 + 2, g_y, cb.z0 + 20, Vector3i(1, 0, 0), 30)
	var fc_o := Vector3i(cb.x1 - 16, g_y, cb.z0 + 6)
	_counter(st, fc_o, 13, 18, 12)
	st.kit.plate(fc_o + Vector3i(6, 12, 6), &"meat", 2)
	st.kit.barrel(Vector3i(cb.x0 + 8, g_y, cb.z0 + 5), 4, 11)
	st.kit.crate(Vector3i(cb.x1 - 13, g_y, cb.z1 - 12), Vector3i(10, 8, 9))
	_hanging_lantern_beam(st, cb, (cb.x0 + cb.x1) / 2, (cb.z0 + cb.z1) / 2, cb.wall_top - 1, 4, false)

	# 5. Hero net_rack op on the east open pier deck + exterior fish counter & barrels!
	var nr_res := st.place_op(&"net_rack", Vector3i(92, deck_y, 44), {facing = Vector3i(0, 0, 1), half_w = 11, height = 24})
	st.kit.barrel(st.wp(74, deck_y, 30), 4, 11)
	st.kit.barrel(st.wp(83, deck_y, 28), 4, 11)
	var stall_o := st.wp(78, deck_y, 62)
	_counter(st, stall_o, 16, 8, 12)
	st.kit.candle(stall_o + Vector3i(13, 12, 4), 3)
	_street_lantern_post(st, 108, deck_y, 68, Vector3i(-1, 0, 0))

	# 6. Moored wooden skiff resting solidly in the water against the north pier edge (lx = 76..102, lz = 10..19)!
	# Grounded cleanly on water surface y = -2..+2 with a solid mooring line touching the north pier!
	for lx in range(76, 103):
		var u := absf(float(lx - 89)) / 13.5
		var hw := roundi(4.5 * sqrt(maxf(0.0, 1.0 - u * u)))
		for dz in range(-hw, hw + 1):
			var edge := absi(dz) == hw or absi(lx - 89) >= 12
			for y in range(-2, 3 if edge else 0):
				var strake := y == 2 and edge
				st.put_g(lx, y, 14 + dz, &"rpaint" if strake else tg, 0)
			# Wooden thwart benches inside skiff
			if (lx == 85 or lx == 93) and absi(dz) < hw:
				st.put_g(lx, 1, 14 + dz, pg, 1)
	# Mooring rope connecting skiff bow cleanly to pier edge at lz = 19..20 (6-connected!)
	for lz in range(18, 21):
		st.put_g(89, 2, lz, &"rope", 0)
	st.put_g(89, 3, 20, &"rope", 0)
	# Shoreline reeds (sway > 0) along east/west shore edges
	for rx in range(8, 38, 4):
		for ry in range(-1, 6):
			st.put_g(rx, ry, 71, &"reed")

	var d0: Dictionary = cb.anchors.doors[0]
	st.door_world_pos = d0.at
	st.door_facing = d0.n
	st.cutaway_y = g_y + 28
	st.floors = [
		{id = &"ground", name = &"Fishery Boathouse", y = g_y, rect = Rect2i(cb.x0 + 1, cb.z0 + 1, cb.x1 - cb.x0 - 1, cb.z1 - cb.z0 - 1), rooms = [&"dock_shed", &"smoke_room"]},
		{id = &"pier", name = &"Drying Pier", y = st.origin.y + deck_y, rect = Rect2i(st.origin.x + 64, st.origin.z + 22, 48, 52), rooms = [&"dock_shed"]},
	]
	st.add_slot(&"work", &"fishery_cleaning_bench", fc_o + Vector3i(-6, 0, 9), &"ground", &"dock_shed", Vector3i(1, 0, 0))
	st.add_slot(&"work", &"fishery_net_rack", Vector3i(nr_res.origin.x, st.origin.y + deck_y, nr_res.origin.z + 8), &"pier", &"dock_shed", Vector3i(0, 0, -1), &"net_rack")
	st.add_slot(&"shop", &"fishery_market_stall", stall_o + Vector3i(8, 0, -6), &"pier", &"dock_shed", Vector3i(0, 0, 1))


# ===================================================================== 12. mine_head

static func _build_mine_head(st: _BuildState) -> void:
	st.fill_ground_pad(&"ddirt" if st.prof.is_underground else st.mats.ground)
	# Gravel/stone mining yard on west half + path south
	st.paint_path(12, 18, 66, 94, st.mats.cobble)
	st.paint_path(54, 72, 102, st.lot.z - 1, st.mats.path)

	# 1. Hero headframe op over the cribbed timber shaft collar (west yard!)
	var hf_res := st.place_op(&"headframe", Vector3i(36, 0, 44), {facing = Vector3i(0, 0, 1), height = 56})

	# 2. Short iron-and-sleeper ore cart track leading south-east from the headframe to an ore dump bin!
	for lz in range(58, 84):
		if posmod(lz, 4) == 0:
			for lx in range(32, 41):
				st.put_g(lx, 0, lz, st.mats.timber, 0)
		st.put_g(33, 0, lz, &"iron", 0)
		st.put_g(39, 0, lz, &"iron", 0)
	# Grounded timber ore cart loaded with dark iron ore sitting on the rails (lz = 72..81)
	for y in range(1, 8):
		for lz in range(72, 82):
			for lx in range(32, 41):
				var wall := lx == 32 or lx == 40 or lz == 72 or lz == 81 or y == 1
				var wheel := y <= 2 and (lx == 33 or lx == 39) and (lz == 74 or lz == 79)
				if wheel:
					st.put_g(lx, y, lz, &"iron", 0)
				elif y >= 2 and wall:
					st.put_g(lx, y, lz, &"iron" if y == 7 else st.mats.plank, 0)
				elif y >= 2 and y <= 6 and not wall:
					st.put_g(lx, y, lz, &"dstone" if (lx + lz) % 2 == 0 else &"iron", 0)
	# Timber ore sorting bin & raw stone heap (lx = 12..26, lz = 70..84)
	for y in range(0, 8):
		for lz in range(70, 85):
			for lx in range(12, 26):
				var rim := lx == 12 or lx == 25 or lz == 70 or lz == 84
				if rim:
					st.put_g(lx, y, lz, st.mats.timber, 0)
				elif y < 6 - int(Vector2(lx - 19, lz - 77).length() * 0.4):
					st.put_g(lx, y, lz, &"dstone" if y % 2 == 0 else &"iron", 0)

	# 3. East side: Miner's Assay & Tool House (3x3 bays, Underdeep flat cavern deck or pitched surface roof!)
	var ox := 66
	var oz := 24
	var facade := {
		south = ["window", "door", "brace_r"],
		north = ["brace_l", "window", "brace_r"],
		west = ["brace_l", "window", "brace_r"],
		east = ["brace_l", "plain", "brace_r"],
	}
	var bp := st.make_cottage_plan(3, 3, 1.0, facade, {
		plate = 44,
		entrance = {steps = true, steps_depth = 12, lamp = true, lamp_side = 1},
	})
	var cb := st.build_cottage_shell(bp, Vector3i(ox, 0, oz))
	var g_y := cb.y0 + 7

	# Furnish inside the assay/tool house: assay bench with scales/ledger, miner's bunk, supply crates, lantern
	var ab_o := Vector3i(cb.x0 + 4, g_y, cb.z0 + 4)
	_counter(st, ab_o, 22, 9, 12)
	_scales6(st, ab_o + Vector3i(2, 12, 2), Vector3i(1, 0, 0), Vector3i(0, 0, 1))
	_open_ledger(st, ab_o + Vector3i(11, 12, 1), Vector3i(1, 0, 0), Vector3i(0, 0, 1))
	st.kit.bed(Vector3i(cb.x1 - 17, g_y, cb.z0 + 4), Vector3i(1, 0, 0), Vector3i(0, 0, 1), 14, 28, &"plain", int(st.plan.seed))
	st.kit.crate(Vector3i(cb.x0 + 4, g_y, cb.z1 - 12), Vector3i(10, 9, 9))
	st.kit.barrel(Vector3i(cb.x1 - 7, g_y, cb.z1 - 7), 4, 11)
	_hanging_lantern_beam(st, cb, (cb.x0 + cb.x1) / 2, (cb.z0 + cb.z1) / 2, cb.wall_top - 1, 4, false)

	# Lantern post illuminating the shaft collar & cart yard
	_street_lantern_post(st, 52, 0, 62, Vector3i(-1, 0, 0))

	var d0: Dictionary = cb.anchors.doors[0]
	st.door_world_pos = d0.at
	st.door_facing = d0.n
	st.cutaway_y = g_y + 28
	st.floors = [
		{id = &"ground", name = &"Assay House", y = g_y, rect = Rect2i(cb.x0 + 1, cb.z0 + 1, cb.x1 - cb.x0 - 1, cb.z1 - cb.z0 - 1), rooms = [&"workshop_floor", &"dormitory"]},
		{id = &"yard", name = &"Mine Hoist Yard", y = st.origin.y, rect = Rect2i(st.origin.x + 12, st.origin.z + 18, 52, 76), rooms = [&"workshop_floor"]},
	]
	st.add_slot(&"work", &"mine_headframe_windlass", Vector3i(hf_res.origin.x, st.origin.y, hf_res.origin.z + 16), &"yard", &"workshop_floor", Vector3i(0, 0, -1), &"headframe")
	st.add_slot(&"work", &"mine_assay_bench", ab_o + Vector3i(11, 0, 14), &"ground", &"workshop_floor", Vector3i(0, 0, -1))
	st.add_slot(&"sleep", &"miner_bunk", Vector3i(cb.x1 - 22, g_y, cb.z0 + 18), &"ground", &"dormitory", Vector3i(1, 0, 0))


# ===================================================================== 13. bridge

static func _build_bridge(st: _BuildState) -> void:
	st.fill_ground_pad()
	var cx := st.lot.x / 2
	var cz := st.lot.z / 2
	var timber_piles: bool = st.plan.variant == &"lakeland" or st.plan.biome == &"lakeland"

	# Hero stone_arch_bridge op spanning north-south over its recessed flowing stream channel!
	var br_res := st.place_op(&"stone_arch_bridge", Vector3i(cx, 0, cz), {
		facing = Vector3i(0, 0, 1),
		half_span = 34,
		half_w = 14,
		arch_radius = 14.0,
		crown_rise = 7,
		timber_piles = timber_piles,
	})

	# Extend the stream channel cleanly out to the east & west lot edges so the stream reads as continuous!
	var water_g: StringName = st.mats.water
	var bed_g: StringName = &"pebble" if st.pal.groups.has(&"pebble") else st.mats.sub
	for lx in range(0, st.lot.x):
		if lx >= cx - 28 and lx <= cx + 28:
			continue
		for lz in range(cz - 18, cz + 19):
			for y in range(-9, 0):
				if y <= -8:
					st.put_g(lx, y, lz, bed_g)
				elif y <= -5:
					st.put_g(lx, y, lz, water_g)
				else:
					st.put_w(st.wp(lx, y, lz), 0)

	# Cobbled approach roads leading smoothly onto both ends of the bridge (flush with y = 0!)
	st.paint_path(cx - 11, 2, cx + 11, cz - 34, st.mats.cobble)
	st.paint_path(cx - 11, cz + 34, cx + 11, st.lot.z - 2, st.mats.cobble)

	# Biome bankside dressing (well off the roadway!)
	if st.plan.biome == &"lakeland":
		for lx in range(6, 26, 4):
			for y in range(-4, 4):
				st.put_g(lx, y, cz + 16, &"reed")
				st.put_g(st.lot.x - 1 - lx, y, cz - 16, &"reed")
	elif st.plan.biome == &"underdeep":
		for sx: int in [14, st.lot.x - 16]:
			st.put_g(sx, 0, cz + 24, &"fungus", 0)
			st.put_g(sx, 1, cz + 24, &"fungus", 1)
			st.add_light(Vector3(st.wp(sx, 2, cz + 24)), &"FUNGUS", 0.9, 5.0)
	else:
		# Mossy boulders & wildflowers on the banks
		for p: Vector2i in [Vector2i(14, cz + 24), Vector2i(st.lot.x - 16, cz - 24)]:
			for y in range(-1, 5):
				var rr := 4.0 - float(y) * 0.65
				for dz in range(-4, 5):
					for dx in range(-4, 5):
						if Vector2(dx, dz).length() <= rr:
							st.put_g(p.x + dx, y, p.y + dz, st.mats.moss if y >= 3 else st.mats.stone)

	st.door_world_pos = st.wp(cx, 0, cz + 38)
	st.door_facing = Vector3i(0, 0, 1)
	st.cutaway_y = 26
	st.floors = [
		{id = &"ground", name = &"Bridge Roadway", y = st.origin.y, rect = Rect2i(st.origin.x + cx - 11, st.origin.z + 4, 23, st.lot.z - 8), rooms = [&"roadway"]},
	]
	st.anchors[&"bridge_south"] = br_res.anchors.get(&"bridge_south", st.wp(cx, 1, cz + 37))
	st.anchors[&"bridge_north"] = br_res.anchors.get(&"bridge_north", st.wp(cx, 1, cz - 37))
