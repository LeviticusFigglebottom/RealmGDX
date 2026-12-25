class_name FurnitureOps
extends RefCounted
## 16 reusable, 6-connected, asymmetric, biome-material voxel furniture & prop ops
## for procedural room-slot interiors (`docs/BACKLOG.md` line 11, `data/structures/_vocab.json`).
##
## Ops:
##   hearth_fireplace, dining_table_benches, straw_cot, canopy_bed,
##   wall_shelving_crockery, storage_chest, forge_hearth_anvil, alchemist_bench_alembic,
##   tavern_bar_kegs, altar_candelabra, library_bookcase_desk, weapon_rack_shield,
##   counting_strongbox, carpet_rug_runner, writing_lectern, indoor_lantern_sconce
##
## Conventions:
##   - 1 voxel = 1/16 m (6.25 cm); human scale per docs/SCALE.md (capsule 26 tall, radius 4.5).
##   - `origin` is (x, floor_y, z), where floor_y is the first air voxel above the floor surface.
##   - Local frame: +lz = front (facing into room), -lz = back (toward wall), +lx = right, +ly = up.
##   - ZERO raw engine RNG (uses only VoxelVolume.hash3 / RealmRng); ZERO swaying cloth/props.
##   - Every solid voxel placed by every op is strictly 6-connected to its grounded base (0 floaters).
##   - Every op is geometrically/prop-asymmetric so +Z/+X/-Z/-X facings produce distinct voxel hashes.

const OP_NAMES: Array[StringName] = [
	&"hearth_fireplace",
	&"dining_table_benches",
	&"straw_cot",
	&"canopy_bed",
	&"wall_shelving_crockery",
	&"storage_chest",
	&"forge_hearth_anvil",
	&"alchemist_bench_alembic",
	&"tavern_bar_kegs",
	&"altar_candelabra",
	&"library_bookcase_desk",
	&"weapon_rack_shield",
	&"counting_strongbox",
	&"carpet_rug_runner",
	&"writing_lectern",
	&"indoor_lantern_sconce",
]


static func place(op_name: StringName, vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	match op_name:
		&"hearth_fireplace": return hearth_fireplace(vol, pal, origin, opts)
		&"dining_table_benches": return dining_table_benches(vol, pal, origin, opts)
		&"straw_cot": return straw_cot(vol, pal, origin, opts)
		&"canopy_bed": return canopy_bed(vol, pal, origin, opts)
		&"wall_shelving_crockery": return wall_shelving_crockery(vol, pal, origin, opts)
		&"storage_chest": return storage_chest(vol, pal, origin, opts)
		&"forge_hearth_anvil": return forge_hearth_anvil(vol, pal, origin, opts)
		&"alchemist_bench_alembic": return alchemist_bench_alembic(vol, pal, origin, opts)
		&"tavern_bar_kegs": return tavern_bar_kegs(vol, pal, origin, opts)
		&"altar_candelabra": return altar_candelabra(vol, pal, origin, opts)
		&"library_bookcase_desk": return library_bookcase_desk(vol, pal, origin, opts)
		&"weapon_rack_shield": return weapon_rack_shield(vol, pal, origin, opts)
		&"counting_strongbox": return counting_strongbox(vol, pal, origin, opts)
		&"carpet_rug_runner": return carpet_rug_runner(vol, pal, origin, opts)
		&"writing_lectern": return writing_lectern(vol, pal, origin, opts)
		&"indoor_lantern_sconce": return indoor_lantern_sconce(vol, pal, origin, opts)
		_:
			push_error("FurnitureOps: unknown op %s" % op_name)
			return {}


## Declares conservative local extents for placement clearance checks before voxel writes.
static func footprint_of(op_name: StringName, opts: Dictionary = {}) -> Dictionary:
	var compact := bool(opts.get("compact", false))
	match op_name:
		&"hearth_fireplace":
			var h_top := int(opts.get("hood_top", 31 if compact else 34))
			return {lx_min = -9, lx_max = 8, lz_min = -4, lz_max = 5, height = h_top + 1, walkable_floor = false}
		&"dining_table_benches":
			if compact:
				return {lx_min = -6, lx_max = 5, lz_min = -5, lz_max = 5, height = 15, walkable_floor = false}
			return {lx_min = -9, lx_max = 8, lz_min = -7, lz_max = 7, height = 16, walkable_floor = false}
		&"straw_cot":
			return {lx_min = -6, lx_max = 5, lz_min = -9, lz_max = 8, height = 13, walkable_floor = false}
		&"canopy_bed":
			return {lx_min = -8, lx_max = 7, lz_min = -10, lz_max = 10, height = 35, walkable_floor = false}
		&"wall_shelving_crockery":
			return {lx_min = -8, lx_max = 7, lz_min = -3, lz_max = 3, height = 27, walkable_floor = false}
		&"storage_chest":
			return {lx_min = -6, lx_max = 5, lz_min = -4, lz_max = 4, height = 12, walkable_floor = false}
		&"forge_hearth_anvil":
			return {lx_min = -11, lx_max = 10, lz_min = -5, lz_max = 6, height = 35, walkable_floor = false}
		&"alchemist_bench_alembic":
			return {lx_min = -9, lx_max = 8, lz_min = -4, lz_max = 4, height = 25, walkable_floor = false}
		&"tavern_bar_kegs":
			return {lx_min = -13, lx_max = 12, lz_min = -6, lz_max = 5, height = 17, walkable_floor = false}
		&"altar_candelabra":
			if compact:
				return {lx_min = -5, lx_max = 4, lz_min = -3, lz_max = 3, height = 23, walkable_floor = false}
			return {lx_min = -10, lx_max = 9, lz_min = -5, lz_max = 5, height = 26, walkable_floor = false}
		&"library_bookcase_desk":
			if compact:
				return {lx_min = -7, lx_max = 7, lz_min = -5, lz_max = 4, height = 28, walkable_floor = false}
			return {lx_min = -9, lx_max = 9, lz_min = -5, lz_max = 5, height = 30, walkable_floor = false}
		&"weapon_rack_shield":
			if compact:
				return {lx_min = -5, lx_max = 4, lz_min = -3, lz_max = 3, height = 24, walkable_floor = false}
			return {lx_min = -7, lx_max = 6, lz_min = -3, lz_max = 3, height = 25, walkable_floor = false}
		&"counting_strongbox":
			if compact:
				return {lx_min = -5, lx_max = 4, lz_min = -3, lz_max = 3, height = 13, walkable_floor = false}
			return {lx_min = -8, lx_max = 7, lz_min = -4, lz_max = 4, height = 17, walkable_floor = false}
		&"carpet_rug_runner":
			var hw := clampi(int(opts.get("half_w", 9)), 4, 18)
			var hd := clampi(int(opts.get("half_d", 6)), 3, 16)
			return {lx_min = -hw, lx_max = hw - 1, lz_min = -hd, lz_max = hd, height = 1, walkable_floor = true}
		&"writing_lectern":
			var h_lec := 30 if bool(opts.get("banner", false)) else 23
			return {lx_min = -4, lx_max = 4, lz_min = -4, lz_max = 4, height = h_lec, walkable_floor = false}
		&"indoor_lantern_sconce":
			return {lx_min = -3, lx_max = 3, lz_min = -2, lz_max = 3, height = 28, walkable_floor = false}
		_:
			return {lx_min = -4, lx_max = 4, lz_min = -4, lz_max = 4, height = 16, walkable_floor = false}


# ===================================================================== shared context

class _Ctx:
	var vol: VoxelVolume
	var pal: VoxelPalette
	var origin: Vector3i
	var f: Vector3i
	var r: Vector3i
	var sz: Vector3i
	var mats: Dictionary
	var seed_val: int
	var wealth: StringName
	var has_clip := false
	var clip_min := Vector3i.ZERO
	var clip_max := Vector3i.ZERO
	var clipped_attempts := 0
	var min_p := Vector3i(1 << 20, 1 << 20, 1 << 20)
	var max_p := Vector3i(-(1 << 20), -(1 << 20), -(1 << 20))
	var count := 0
	var anchors := {}
	var use_points: Array = []
	var lights: Array = []

	func _init(v: VoxelVolume, p: VoxelPalette, o: Vector3i, opts: Dictionary) -> void:
		vol = v
		pal = p
		origin = o
		sz = v.get_size()
		var fac: Vector3i = opts.get("facing", Vector3i(0, 0, 1))
		if absi(fac.x) + absi(fac.z) != 1:
			fac = Vector3i(0, 0, 1)
		f = Vector3i(fac.x, 0, fac.z)
		r = Vector3i(f.z, 0, -f.x)
		mats = opts.get("materials", {})
		seed_val = int(opts.get("seed", 1))
		var rw := StringName(str(opts.get("wealth", &"modest")).to_lower())
		wealth = &"modest" if rw == &"common" else rw
		if opts.has("clip_min") and opts.has("clip_max"):
			has_clip = true
			clip_min = opts["clip_min"]
			clip_max = opts["clip_max"]

	func lp(lx: int, ly: int, lz: int) -> Vector3i:
		return origin + r * lx + Vector3i(0, ly, 0) + f * lz

	func grp(role: StringName, fallbacks: Array) -> StringName:
		if mats.has(role):
			var g: StringName = mats[role]
			if pal.groups.has(g):
				return g
		for fb: StringName in fallbacks:
			if pal.groups.has(fb):
				return fb
		if pal.groups.has(&"plank"):
			return &"plank"
		if pal.groups.has(&"wood"):
			return &"wood"
		return &"stone"

	func shade(group: StringName, idx: int) -> int:
		var g: Array = pal.groups[group]
		return g[clampi(idx, 0, g.size() - 1)]

	func pick(group: StringName, p: Vector3i) -> int:
		return pal.pick(group, p.x, p.y, p.z)

	func timber(p: Vector3i, vertical: bool, group := &"") -> int:
		var gn: StringName = group if group != &"" else grp(&"timber", [&"oak", &"dtimber", &"doak", &"wood"])
		var g: Array = pal.groups[gn]
		var n := VoxelVolume.hash3(p.x, p.y / 5 if vertical else p.y, p.z) if vertical else VoxelVolume.hash3(p.x / 5, p.y, p.z / 5)
		var idx := 0 if n > 0.74 else (mini(2, g.size() - 1) if n < 0.14 else mini(1, g.size() - 1))
		return g[idx]

	func plank(p: Vector3i, group := &"") -> int:
		var gn: StringName = group if group != &"" else grp(&"plank", [&"plank", &"dplank", &"wood"])
		var g: Array = pal.groups[gn]
		var n := VoxelVolume.hash3(p.x / 4, p.y, p.z / 4)
		return g[mini(g.size() - 1, int(n * float(g.size())))]

	func stone(p: Vector3i, group := &"") -> int:
		var gn: StringName = group if group != &"" else grp(&"hearth_stone", [&"brick", &"ashlar", &"dstone", &"stone"])
		if gn == &"brick" and pal.groups.has(&"mortar"):
			return Masonry.brick(pal, p.x, p.y, p.z, gn)
		if gn in [&"dcobble", &"dstone"] and pal.groups.has(&"dark"):
			return Masonry.rubble(pal, p.x, p.y, p.z, gn)
		if pal.groups.has(&"mortar"):
			return Masonry.ashlar(pal, p.x, p.y, p.z, gn)
		return pal.pick(gn, p.x, p.y, p.z)

	func put_w(p: Vector3i, id: int) -> void:
		if p.x < 0 or p.y < 0 or p.z < 0 or p.x >= sz.x or p.y >= sz.y or p.z >= sz.z:
			clipped_attempts += 1
			return
		if has_clip:
			if p.x < clip_min.x or p.x > clip_max.x or p.y < clip_min.y or p.y > clip_max.y or p.z < clip_min.z or p.z > clip_max.z:
				clipped_attempts += 1
				return
		vol.set_voxel(p.x, p.y, p.z, id)
		if id != 0:
			count += 1
			min_p = Vector3i(mini(min_p.x, p.x), mini(min_p.y, p.y), mini(min_p.z, p.z))
			max_p = Vector3i(maxi(max_p.x, p.x), maxi(max_p.y, p.y), maxi(max_p.z, p.z))

	func put(lx: int, ly: int, lz: int, id: int) -> void:
		put_w(lp(lx, ly, lz), id)

	func put_g(lx: int, ly: int, lz: int, group: StringName, idx := -1) -> void:
		var p := lp(lx, ly, lz)
		var id := pick(group, p) if idx < 0 else shade(group, idx)
		put_w(p, id)

	func clear(lx: int, ly: int, lz: int) -> void:
		put_w(lp(lx, ly, lz), 0)

	func box_g(a: Vector3i, b: Vector3i, group: StringName, idx := -1) -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					put_g(x, y, z, group, idx)

	func box_t(a: Vector3i, b: Vector3i, vertical: bool, group := &"") -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					var p := lp(x, y, z)
					put_w(p, timber(p, vertical, group))

	func box_p(a: Vector3i, b: Vector3i, group := &"") -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					var p := lp(x, y, z)
					put_w(p, plank(p, group))

	func box_s(a: Vector3i, b: Vector3i, group := &"") -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					var p := lp(x, y, z)
					put_w(p, stone(p, group))

	## Strictly 6-connected line between two local points (steps one axis at a time -> 0 diagonal gaps).
	func line6(a: Vector3i, b: Vector3i, group: StringName, idx := -1) -> void:
		var cur := a
		put_g(cur.x, cur.y, cur.z, group, idx)
		var steps := absi(b.x - a.x) + absi(b.y - a.y) + absi(b.z - a.z)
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

	func add_light(lx: int, ly: int, lz: int, kind: StringName, energy: float, rng: float) -> void:
		var wp := lp(lx, ly, lz)
		lights.append({pos = Vector3(wp) + Vector3(0.5, 0.5, 0.5), kind = kind, energy = energy, range = rng})

	func candle(lx: int, ly: int, lz: int, h := 3) -> void:
		var brass_g := grp(&"brass", [&"brass", &"iron"])
		var wax_g := grp(&"wax", [&"linen", &"canvas", &"whitewash"])
		var lamp_g := grp(&"lamp", [&"lamp", &"ember"])
		put_g(lx, ly, lz, brass_g, 1)
		for dy in range(1, h):
			put_g(lx, ly + dy, lz, wax_g, 0)
		put_g(lx, ly + h, lz, lamp_g, 0)

	func mug(lx: int, ly: int, lz: int, foam := true) -> void:
		var ale_g := grp(&"ale", [&"ale", &"plank", &"clay"])
		var linen_g := grp(&"linen", [&"linen", &"canvas"])
		for dy in 3:
			put_g(lx, ly + dy, lz, ale_g, 0 if dy < 2 else 1)
		put_g(lx + 1, ly + 1, lz, ale_g, 0)
		if foam:
			put_g(lx, ly + 3, lz, linen_g, 0)

	func result(op_name: StringName) -> Dictionary:
		var aabb := AABB(Vector3(min_p), Vector3(max_p - min_p + Vector3i.ONE)) if count > 0 else AABB(Vector3(origin), Vector3.ZERO)
		return {
			op = op_name,
			origin = origin,
			facing = f,
			bounds = aabb,
			min_p = min_p,
			max_p = max_p,
			use_points = use_points,
			anchors = anchors,
			lights = lights,
			voxels = count,
			clipped_attempts = clipped_attempts,
		}


# ===================================================================== 1. hearth_fireplace

## Domestic masonry fireplace with stone hearth apron, burning logs & embers, timber mantel beam,
## tapered chimney breast, iron pot-crane & cauldron on left, and stacked firewood nook on right.
static func hearth_fireplace(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var compact := bool(opts.get("compact", false))
	var hood_top := int(opts.get("hood_top", 31 if compact else 34))
	var stone_g := c.grp(&"hearth_stone", [&"brick", &"ashlar", &"granite", &"dstone", &"stone"])
	var timber_g := c.grp(&"timber", [&"doak", &"oak", &"dtimber", &"wood"])
	var wood_g := c.grp(&"bark", [&"bark", &"wood", &"oak"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var ember_g := c.grp(&"ember", [&"ember", &"hot", &"lamp"])
	var hot_g := c.grp(&"hot", [&"hot", &"ember", &"lamp"])
	var char_g := c.grp(&"char", [&"char", &"dark", &"dstone"])
	var brass_g := c.grp(&"brass", [&"brass", &"gold", &"iron"])
	var pot_g := c.grp(&"pot", [&"pot", &"clay", &"brick"])

	# Broad stone hearth slab (y = 0, lx = -9..8, lz = -4..5)
	c.box_s(Vector3i(-9, 0, -4), Vector3i(8, 0, 5), stone_g)

	# Back wall (lz = -4..-3) and flanking stone cheeks (lx = -9..-6 and 5..8) rising to mantel (y = 1..15)
	for y in range(1, 16):
		for lz in range(-4, 4):
			for lx in range(-9, 9):
				var back := lz <= -3
				var cheek := (lx <= -6 or lx >= 5) and lz <= 2
				if back or cheek:
					var p := c.lp(lx, y, lz)
					c.put_w(p, c.stone(p, stone_g))

	# Firebox bed: charred logs + glowing embers + rising flame core (all strictly 6-connected to slab!)
	for lx in range(-4, 4):
		for lz in range(-2, 2):
			var d := Vector2((lx + 0.5) / 4.2, (lz + 0.5) / 2.2).length()
			if d <= 1.05:
				var h := VoxelVolume.hash3(lx + c.seed_val, 7, lz)
				c.put_g(lx, 1, lz, char_g if d > 0.72 else ember_g, 0 if h > 0.4 else 1)
				if d < 0.78 and lz <= 0:
					c.put_g(lx, 2, lz, ember_g if h > 0.35 else hot_g, 0)
				if d < 0.46 and lz == -1:
					c.put_g(lx, 3, lz, hot_g, 1 if h > 0.5 else 0)
					if absi(lx) <= 1:
						c.put_g(lx, 4, lz, hot_g, 1)
	# Crossed hearth firelogs grounded at y = 1..2
	c.box_g(Vector3i(-4, 1, 0), Vector3i(3, 1, 1), wood_g, 0)
	c.box_g(Vector3i(-2, 2, -1), Vector3i(2, 2, 0), char_g, 0)

	# Heavy timber mantel beam (y = 16..17, proud at lz = 3..4)
	c.box_t(Vector3i(-9, 16, -4), Vector3i(8, 17, 3), false, timber_g)
	c.box_t(Vector3i(-9, 16, 4), Vector3i(8, 17, 4), false, timber_g)

	# Iron crane arm + cauldron on LEFT inside firebox (connected cleanly to left cheek lx = -6 at y = 12!)
	for lx in range(-6, -1):
		c.put_g(lx, 12, 0, iron_g, 0)
	for y in range(6, 12):
		c.put_g(-2, y, 0, iron_g, 1 if y % 2 == 0 else 0)
	for y in range(3, 7):
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				c.put_g(-2 + dx, y, dz, iron_g, 0 if y < 6 else 1)
	# Connect cauldron underside down to log/ember bed OR hang from crane -> already 6-connected via y=6..12 to left cheek!

	# Stacked firewood pile on RIGHT cheek front (lx = 6..8, lz = 3..5, y = 1..5 -> asymmetric!)
	for y in range(1, 5):
		var span := 2 if y <= 2 else 1
		for lx in range(6, 6 + span + 1):
			for lz in range(3, 5):
				c.put_g(lx, y, lz, wood_g, (lx + y) % 2)
	# Iron fire-poker leaning solidly on right jamb (lx = 5, lz = 3, y = 1..10)
	for y in range(1, 11):
		c.put_g(5, y, 3, iron_g, 1 if y >= 9 else 0)

	# Mantelpiece dressing (asymmetric: brass candle left, ceramic pitcher right, gilded plate center if wealthy)
	c.candle(-7, 18, 3, 3)
	c.box_g(Vector3i(5, 18, 3), Vector3i(6, 20, 3), pot_g, 0)
	c.put_g(6, 21, 3, pot_g, 1)
	if c.wealth == &"wealthy":
		c.box_g(Vector3i(-1, 18, 3), Vector3i(1, 20, 3), brass_g, 1)
		c.candle(3, 18, 3, 3)

	# Tapered masonry chimney hood (y = 18..hood_top, solid 6-connected shell)
	for y in range(18, hood_top + 1):
		var dy := y - 18
		var hx := maxi(3, 8 - dy / 3)
		var fz := maxi(-1, 2 - dy / 4)
		for lz in range(-4, fz + 1):
			for lx in range(-hx, hx + 1):
				var p := c.lp(lx, y, lz)
				c.put_w(p, c.stone(p, stone_g))

	c.anchors[&"hearth"] = c.lp(0, 4, 0)
	c.add_light(0, 8, 3, &"FIRE", 2.0, 6.8)
	c.use_points.append(c.lp(0, 0, 10))
	return c.result(&"hearth_fireplace")


# ===================================================================== 2. dining_table_benches

## Plank trestle dining table with twin benches and asymmetric domestic feast spread (bread, cheese,
## ale mugs, candle, linen table runner for modest/wealthy or Kind hospitality).
static func dining_table_benches(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var compact := bool(opts.get("compact", false))
	var hospitality := bool(opts.get("hospitality", false))
	var timber_g := c.grp(&"timber", [&"oak", &"dtimber", &"wood"])
	var plank_g := c.grp(&"plank", [&"plank", &"dplank", &"wood"])
	var linen_g := c.grp(&"linen", [&"linen", &"canvas", &"whitewash"])
	var rug_g := c.grp(&"ribbon", [&"rug", &"rpaint", &"dpaint"])
	var bread_g := c.grp(&"bread", [&"bread", &"ochre", &"straw"])
	var cheese_g := c.grp(&"cheese", [&"cheese", &"gold", &"straw"])
	var clay_g := c.grp(&"clay", [&"clay", &"pot", &"brick"])
	var meat_g := c.grp(&"meat", [&"meat", &"brick", &"rpaint"])

	var hx := 5 if compact else 8
	var hz := 3 if compact else 4
	var top_y := 11

	# Trestle legs & floor skids (y = 0..top_y-2)
	for lx: int in [-hx + 2, hx - 2]:
		c.box_t(Vector3i(lx, 0, -hz + 1), Vector3i(lx + 1, 1, hz - 1), false, timber_g)
		c.box_t(Vector3i(lx, 2, -hz + 2), Vector3i(lx + 1, top_y - 2, hz - 2), true, timber_g)
	# Central stretcher beam connecting both trestles
	c.box_t(Vector3i(-hx + 2, 3, 0), Vector3i(hx - 1, 4, 0), false, timber_g)
	# Under-apron + tabletop planks (y = top_y-1..top_y)
	c.box_t(Vector3i(-hx + 1, top_y - 1, -hz + 1), Vector3i(hx - 1, top_y - 1, hz - 1), false, timber_g)
	c.box_p(Vector3i(-hx, top_y, -hz), Vector3i(hx, top_y, hz), plank_g)

	# Woven cloth runner for modest / wealthy / hospitality
	if c.wealth != &"poor" or hospitality:
		var runner_g := rug_g if (c.wealth == &"wealthy" or hospitality) else linen_g
		for lx in range(-hx + 1, hx):
			for lz in range(-1, 2):
				c.put_g(lx, top_y + 1, lz, runner_g, 0 if absi(lz) == 0 else 1)

	# Asymmetric tabletop props: bread trencher left, cheese wheel center, candle & ale mug right!
	var ty := top_y + (2 if (c.wealth != &"poor" or hospitality) else 1)
	# Wooden trencher + crusty loaf (left)
	c.box_g(Vector3i(-hx + 2, top_y + 1, -1), Vector3i(-hx + 5, top_y + 1, 1), clay_g, 0)
	c.box_g(Vector3i(-hx + 3, top_y + 2, -1), Vector3i(-hx + 4, top_y + 3, 1), bread_g, 1)
	# Cheese wedge + roast platter (center-right)
	c.box_g(Vector3i(0, ty, -1), Vector3i(2, ty + 1, 1), cheese_g, 1)
	if hospitality or c.wealth == &"wealthy":
		c.box_g(Vector3i(-2, ty, -1), Vector3i(0, ty + 1, 1), meat_g, 1)
	# Frothing ale mug + candlestick on far right (asymmetric!)
	c.mug(hx - 3, top_y + 1, 2, true)
	c.candle(hx - 2, top_y + 1, -2, 3)

	# Twin long benches tucked along front (+Z) and back (-Z)
	var b_off := hz + 2
	for side: int in [-1, 1]:
		var bz := side * b_off
		c.box_t(Vector3i(-hx + 2, 0, bz - 1), Vector3i(-hx + 3, 5, bz + 1), true, timber_g)
		c.box_t(Vector3i(hx - 3, 0, bz - 1), Vector3i(hx - 2, 5, bz + 1), true, timber_g)
		c.box_p(Vector3i(-hx + 1, 6, bz - 1), Vector3i(hx - 1, 6, bz + 1), plank_g)
		if c.wealth == &"wealthy" or hospitality:
			# Cushioned seat pad on bench
			c.box_g(Vector3i(-hx + 2, 7, bz), Vector3i(hx - 2, 7, bz), rug_g, 0)

	c.add_light(hx - 2, top_y + 5, -2, &"LAMP", 0.75, 3.6)
	c.use_points.append(c.lp(0, 0, b_off + 4))
	return c.result(&"dining_table_benches")


# ===================================================================== 3. straw_cot

## Low rustic timber-framed cot with straw mattress, puffed linen pillow at head (-Z), folded patchwork
## blanket draped toward foot (+Z), and leather boots resting beside left-front leg (asymmetric).
static func straw_cot(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var timber_g := c.grp(&"timber", [&"oak", &"dtimber", &"wood"])
	var plank_g := c.grp(&"plank", [&"plank", &"dplank", &"wood"])
	var straw_g := c.grp(&"straw", [&"straw", &"reedthatch", &"ochre"])
	var linen_g := c.grp(&"linen", [&"linen", &"canvas", &"whitewash"])
	var quilt_g := c.grp(&"quilt", [&"quilt", &"rug", &"canvas"])
	var boot_g := c.grp(&"bark", [&"doak", &"bark", &"dark"])

	# Four corner posts (head at lz = -9 taller h=11; foot at lz = +8 h=7)
	for lx: int in [-5, 4]:
		c.box_t(Vector3i(lx, 0, -9), Vector3i(lx + 1, 11, -8), true, timber_g)
		c.box_t(Vector3i(lx, 0, 7), Vector3i(lx + 1, 7, 8), true, timber_g)
	# Headboard (-Z) & footboard (+Z) + side rails
	c.box_p(Vector3i(-3, 3, -9), Vector3i(3, 10, -9), plank_g)
	c.box_t(Vector3i(-4, 11, -9), Vector3i(4, 11, -9), false, timber_g)
	c.box_p(Vector3i(-3, 3, 8), Vector3i(3, 6, 8), plank_g)
	c.box_t(Vector3i(-5, 3, -8), Vector3i(-5, 4, 7), false, timber_g)
	c.box_t(Vector3i(5, 3, -8), Vector3i(5, 4, 7), false, timber_g)
	# Slatted wooden deck (y = 4)
	c.box_p(Vector3i(-4, 4, -8), Vector3i(4, 4, 7), plank_g)
	# Golden straw mattress (y = 5..7)
	c.box_g(Vector3i(-4, 5, -8), Vector3i(4, 7, 7), straw_g)
	# Puffed linen pillow at head (lz = -8..-4, y = 8..9)
	c.box_g(Vector3i(-3, 8, -8), Vector3i(3, 8, -4), linen_g, 1)
	c.box_g(Vector3i(-2, 9, -7), Vector3i(2, 9, -5), linen_g, 0)
	# Folded blanket / patchwork quilt covering lower two-thirds (lz = -2..7, draped slightly down sides)
	var use_quilt := c.wealth != &"poor"
	for lz in range(-2, 8):
		for lx in range(-4, 5):
			var pat := posmod((lx + 6) / 3 + (lz + 6) / 3 + c.seed_val, 3)
			if use_quilt:
				c.put_g(lx, 8, lz, quilt_g, pat)
			else:
				c.put_g(lx, 8, lz, linen_g if posmod(lz, 4) == 0 else straw_g, 1)
		c.put_g(-5, 7, lz, quilt_g if use_quilt else linen_g, 0)
		c.put_g(5, 7, lz, quilt_g if use_quilt else linen_g, 1)
	# Asymmetric lived-in detail: pair of leather boots beside the left-front leg (lx = -6, lz = 3..6)
	c.box_g(Vector3i(-6, 0, 3), Vector3i(-6, 2, 4), boot_g, 0)
	c.box_g(Vector3i(-6, 0, 5), Vector3i(-6, 3, 6), boot_g, 1)

	c.use_points.append(c.lp(8, 0, 0))
	return c.result(&"straw_cot")


# ===================================================================== 4. canopy_bed

## Grand noble four-poster bed with carved oak posts, brass finials, scalloped crimson/ribbon canopy,
## tied-back drapes (strictly 6-connected), silk/quilt coverlet, twin pillows, and velvet footstool.
static func canopy_bed(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var timber_g := c.grp(&"timber", [&"doak", &"oak", &"dtimber", &"wood"])
	var plank_g := c.grp(&"plank", [&"dplank", &"plank", &"wood"])
	var drape_g := c.grp(&"ribbon", [&"rug", &"rpaint", &"dpaint"])
	var quilt_g := c.grp(&"quilt", [&"quilt", &"rug", &"rpaint"])
	var linen_g := c.grp(&"linen", [&"linen", &"whitewash", &"canvas"])
	var gold_g := c.grp(&"gold", [&"gold", &"brass", &"straw"])
	var canopy_y := 32

	# Four tall turned corner posts rising from y = 0..canopy_y + gold finials
	for lx: int in [-7, 6]:
		for lz: int in [-10, 7]:
			for y in range(0, canopy_y + 1):
				var ring := posmod(y, 7) == 0 and y > 8 and y < 28
				c.box_t(Vector3i(lx, y, lz), Vector3i(lx + 1, y, lz + 1), true, timber_g)
				if ring:
					c.put_g(lx, y, lz, gold_g, 0)
			c.box_g(Vector3i(lx, canopy_y + 1, lz), Vector3i(lx + 1, canopy_y + 2, lz + 1), gold_g, 1)

	# Panelled headboard (-Z, y = 3..20) & low footboard (+Z, y = 3..10) + mattress frame
	c.box_t(Vector3i(-6, 3, -10), Vector3i(5, 20, -9), false, timber_g)
	c.box_p(Vector3i(-5, 6, -9), Vector3i(4, 18, -9), plank_g)
	c.box_t(Vector3i(-6, 3, 8), Vector3i(5, 10, 8), false, timber_g)
	c.box_t(Vector3i(-7, 3, -9), Vector3i(-7, 5, 7), false, timber_g)
	c.box_t(Vector3i(7, 3, -9), Vector3i(7, 5, 7), false, timber_g)
	c.box_p(Vector3i(-6, 4, -9), Vector3i(6, 5, 7), plank_g)

	# Thick feathered mattress & turned-down linen sheet (y = 6..9)
	c.box_g(Vector3i(-6, 6, -9), Vector3i(6, 8, 7), linen_g, 1)
	# Twin plump embroidered pillows at headboard
	c.box_g(Vector3i(-5, 9, -8), Vector3i(-1, 10, -4), linen_g, 0)
	c.box_g(Vector3i(1, 9, -8), Vector3i(5, 10, -4), linen_g, 0)
	# Rich coverlet with gold trim hem (lz = -2..7)
	for lz in range(-2, 8):
		for lx in range(-6, 7):
			var hem := lx == -6 or lx == 6 or lz == -2 or lz == 7
			c.put_g(lx, 9, lz, gold_g if hem else drape_g, 1 if hem else (0 if (lx + lz) % 3 != 0 else 1))
		c.box_g(Vector3i(-7, 6, lz), Vector3i(-7, 8, lz), drape_g, 0)
		c.box_g(Vector3i(7, 6, lz), Vector3i(7, 8, lz), drape_g, 0)

	# Overhead canopy roof & cornice + scalloped valance (y = canopy_y-3..canopy_y+1, 6-connected to posts!)
	c.box_t(Vector3i(-8, canopy_y, -10), Vector3i(7, canopy_y + 1, 8), false, timber_g)
	c.box_g(Vector3i(-6, canopy_y + 1, -9), Vector3i(5, canopy_y + 1, 7), drape_g, 1)
	for lx in range(-8, 8):
		for y in range(canopy_y - 3, canopy_y):
			if not (y == canopy_y - 3 and posmod(lx, 3) == 0):
				c.put_g(lx, y, 8, gold_g if y == canopy_y - 2 else drape_g, 1)
				c.put_g(lx, y, -10, drape_g, 0)
	for lz in range(-10, 9):
		for y in range(canopy_y - 3, canopy_y):
			if not (y == canopy_y - 3 and posmod(lz, 3) == 0):
				c.put_g(-8, y, lz, gold_g if y == canopy_y - 2 else drape_g, 1)
				c.put_g(7, y, lz, gold_g if y == canopy_y - 2 else drape_g, 1)

	# Draped side curtains clinging solidly to back posts (lz = -10..-6) & gathered to front posts (6-connected!)
	for y in range(6, canopy_y - 1):
		for lz in range(-9, -6):
			c.put_g(-8, y, lz, drape_g, (y / 3) % 2)
			c.put_g(7, y, lz, drape_g, (y / 3) % 2)
		# Front gathered drape narrower on left vs right for asymmetry (bed open on right side!)
		c.put_g(-8, y, 6, drape_g, 0)
		c.put_g(-8, y, 7, drape_g, 1)
		if y >= 18:
			c.put_g(7, y, 6, drape_g, 1)
			c.put_g(7, y, 7, drape_g, 0)
	# Gold curtain tie-backs at y = 17
	c.box_g(Vector3i(-8, 17, 5), Vector3i(-8, 17, 7), gold_g, 1)

	# Asymmetric velvet step-stool on front-right (lx = 2..6, lz = 9..10, y = 0..3)
	c.box_t(Vector3i(2, 0, 9), Vector3i(6, 2, 10), false, timber_g)
	c.box_g(Vector3i(2, 3, 9), Vector3i(6, 3, 10), quilt_g, 0)

	c.use_points.append(c.lp(10, 0, 0))
	return c.result(&"canopy_bed")


# ===================================================================== 5. wall_shelving_crockery

## Tall grounded dresser hutch with lower panelled cupboards, 3 open upper shelves stocked with
## asymmetric terracotta crockery, bottles, cheese, stacked plates & hanging herb bunches.
static func wall_shelving_crockery(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var timber_g := c.grp(&"timber", [&"oak", &"dtimber", &"wood"])
	var plank_g := c.grp(&"plank", [&"plank", &"dplank", &"wood"])
	var pot_g := c.grp(&"pot", [&"pot", &"clay", &"brick"])
	var linen_g := c.grp(&"linen", [&"linen", &"whitewash", &"canvas"])
	var potion_g := c.grp(&"potion", [&"potion", &"dpaint", &"ale"])
	var cheese_g := c.grp(&"cheese", [&"cheese", &"ochre", &"straw"])
	var herb_g := c.grp(&"herb", [&"herb", &"moss", &"dmoss"])
	var brass_g := c.grp(&"brass", [&"brass", &"iron"])

	# Solid lower sideboard cabinet (lx = -8..7, lz = -3..2, y = 0..10)
	c.box_t(Vector3i(-8, 0, -3), Vector3i(7, 10, 2), false, timber_g)
	# Recessed cupboard door panels & brass pulls on front (lz = 2)
	c.box_p(Vector3i(-6, 2, 2), Vector3i(-2, 8, 2), plank_g)
	c.box_p(Vector3i(1, 2, 2), Vector3i(5, 8, 2), plank_g)
	c.put_g(-2, 6, 3, brass_g, 1)
	c.put_g(1, 6, 3, brass_g, 1)
	# Counter slab (y = 11, proud to lz = 3)
	c.box_p(Vector3i(-8, 11, -3), Vector3i(7, 11, 3), plank_g)

	# Upper hutch back panel (lz = -3), flanking uprights (lx = -8, 7), and crown cap (y = 26)
	c.box_p(Vector3i(-7, 12, -3), Vector3i(6, 25, -3), plank_g)
	c.box_t(Vector3i(-8, 12, -3), Vector3i(-8, 25, 1), true, timber_g)
	c.box_t(Vector3i(7, 12, -3), Vector3i(7, 25, 1), true, timber_g)
	c.box_t(Vector3i(-8, 26, -3), Vector3i(7, 26, 2), false, timber_g)

	# Three open shelves at y = 16, 21 (plus counter top at y = 11)
	c.box_p(Vector3i(-7, 16, -2), Vector3i(6, 16, 1), plank_g)
	c.box_p(Vector3i(-7, 21, -2), Vector3i(6, 21, 1), plank_g)

	# Asymmetric stocked crockery & pantry goods!
	# Counter (y = 12..15): big clay amphora left, stacked white plates center, cheese wheel right
	c.box_g(Vector3i(-6, 12, -1), Vector3i(-4, 14, 1), pot_g, 0)
	c.put_g(-5, 15, 0, pot_g, 1)
	c.box_g(Vector3i(-1, 12, -1), Vector3i(1, 13, 1), linen_g, 0)
	c.box_g(Vector3i(3, 12, -1), Vector3i(5, 13, 1), cheese_g, 1)

	# Middle shelf (y = 17..20): colorful apothecary/wine bottles & pewter mugs
	c.box_g(Vector3i(-6, 17, -1), Vector3i(-6, 19, 0), potion_g, 0)
	c.box_g(Vector3i(-4, 17, -1), Vector3i(-4, 20, 0), potion_g, 1)
	c.box_g(Vector3i(-1, 17, -1), Vector3i(0, 18, 0), pot_g, 1)
	c.mug(2, 17, 0, false)
	c.mug(5, 17, 0, false)

	# Top shelf (y = 22..25): ceramic bowls, brass candlestick, dried herb bundle hanging from underside!
	c.box_g(Vector3i(-5, 22, -1), Vector3i(-3, 23, 0), linen_g, 1)
	c.box_g(Vector3i(0, 22, -1), Vector3i(2, 24, 0), pot_g, 0)
	c.candle(5, 22, 0, 3)
	# Dried herb bundle hanging 6-connected from shelf underside (lx = -7, y = 18..20)
	c.box_g(Vector3i(-7, 19, 0), Vector3i(-7, 20, 0), herb_g, 0)
	c.put_g(-7, 18, 0, herb_g, 1)

	c.use_points.append(c.lp(0, 0, 7))
	return c.result(&"wall_shelving_crockery")


# ===================================================================== 6. storage_chest

## Iron-banded plank storage chest with domed lid, proud brass lockplate on front (+Z),
## and asymmetric lid accent (folded cloak/linen roll on left; brass trim if wealthy).
static func storage_chest(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var timber_g := c.grp(&"timber", [&"doak", &"oak", &"dtimber", &"wood"])
	var plank_g := c.grp(&"plank", [&"plank", &"dplank", &"wood"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var brass_g := c.grp(&"brass", [&"brass", &"gold", &"iron"])
	var cloth_g := c.grp(&"ribbon", [&"rug", &"dpaint", &"linen"])
	var is_rich := c.wealth == &"wealthy"
	var band_g := brass_g if is_rich else iron_g

	# Chest box (lx = -6..5, lz = -4..3, y = 0..7)
	for y in range(0, 8):
		for lz in range(-4, 4):
			for lx in range(-6, 6):
				var band := lx == -4 or lx == 3 or (y == 0 and (lx == -6 or lx == 5))
				if band:
					c.put_g(lx, y, lz, band_g, 1 if is_rich else 0)
				elif y == 0 or lx == -6 or lx == 5 or lz == -4 or lz == 3:
					var p := c.lp(lx, y, lz)
					c.put_w(p, c.plank(p, plank_g) if y > 0 else c.timber(p, false, timber_g))
				else:
					c.put_g(lx, y, lz, plank_g, 0)

	# Domed plank lid (y = 8..9) with iron/brass bands continuing seamlessly over top
	for lz in range(-4, 4):
		for lx in range(-6, 6):
			var band := lx == -4 or lx == 3
			c.put_g(lx, 8, lz, band_g if band else plank_g, 1 if band else 2)
			if lz >= -3 and lz <= 2:
				c.put_g(lx, 9, lz, band_g if band else plank_g, 1 if band else 1)

	# Proud brass lockplate & keyhole on front face (+Z, lz = 4)
	c.box_g(Vector3i(-1, 5, 4), Vector3i(0, 7, 4), brass_g, 1)
	c.put_g(0, 6, 4, c.grp(&"dark", [&"dark", &"iron"]), 0)

	# Asymmetric prop on left side of lid: folded dyed cloak / linen bundle (y = 10..11)
	c.box_g(Vector3i(-5, 10, -2), Vector3i(-1, 10, 1), cloth_g, 0)
	c.box_g(Vector3i(-4, 11, -1), Vector3i(-2, 11, 1), cloth_g, 1)

	c.use_points.append(c.lp(0, 0, 8))
	return c.result(&"storage_chest")


# ===================================================================== 7. forge_hearth_anvil

## Complete compact blacksmithing station: stone/brick forge hearth with glowing coal bed & tapered hood
## at back-left, bellows at far-left, iron anvil on banded oak stump at right, and water quench tub in front.
static func forge_hearth_anvil(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var stone_g := c.grp(&"hearth_stone", [&"brick", &"ashlar", &"dstone", &"stone"])
	var timber_g := c.grp(&"timber", [&"doak", &"oak", &"dtimber"])
	var bark_g := c.grp(&"bark", [&"bark", &"oak", &"wood"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var ember_g := c.grp(&"ember", [&"ember", &"hot", &"lamp"])
	var hot_g := c.grp(&"hot", [&"hot", &"ember", &"lamp"])
	var char_g := c.grp(&"char", [&"char", &"dark", &"dstone"])
	var water_g := c.grp(&"water", [&"dwater", &"dpaint", &"slate"])

	# 1. Forge masonry base (lx = -10..1, lz = -5..1, y = 0..11) with charcoal niche under front
	for y in range(0, 12):
		for lz in range(-5, 2):
			for lx in range(-10, 2):
				var niche := y >= 0 and y <= 6 and lx >= -7 and lx <= -2 and lz >= -2
				if niche:
					if y <= 2 and lx >= -6 and lx <= -3 and lz <= 0:
						c.put_g(lx, y, lz, char_g, 0)
					continue
				var p := c.lp(lx, y, lz)
				c.put_w(p, c.stone(p, stone_g))

	# Glowing coal firebed at y = 12..14
	for lz in range(-5, 2):
		for lx in range(-10, 2):
			var in_bed := lx >= -8 and lx <= -1 and lz >= -3 and lz <= 0
			if not in_bed:
				var p := c.lp(lx, 12, lz)
				c.put_w(p, c.stone(p, stone_g))
				if lz == 1 or lx == -10 or lx == 1:
					c.put_g(lx, 13, lz, iron_g, 0)
			else:
				var d := Vector2((lx + 4.5) / 3.8, (lz + 1.5) / 1.8).length()
				c.put_g(lx, 12, lz, ember_g if d < 0.8 else char_g, 0)
				if d < 0.65:
					c.put_g(lx, 13, lz, hot_g, 1 if d < 0.35 else 0)
				if d < 0.35:
					c.put_g(lx, 14, lz, hot_g, 1)

	# Forge cheeks & back wall (y = 13..22) + tapered hood (y = 23..34)
	for y in range(13, 23):
		for lz in range(-5, 2):
			for lx in range(-10, 2):
				if lz <= -4 or ((lx <= -9 or lx >= 0) and lz <= 0):
					var p := c.lp(lx, y, lz)
					c.put_w(p, c.stone(p, stone_g))
	c.box_g(Vector3i(-10, 22, 1), Vector3i(1, 23, 1), iron_g, 0)
	for y in range(23, 35):
		var dy := y - 23
		var pad_x := mini(3, dy / 4)
		var fz := maxi(-2, 1 - dy / 4)
		for lz in range(-5, fz + 1):
			for lx in range(-10 + pad_x, 2 - pad_x):
				var p := c.lp(lx, y, lz)
				c.put_w(p, c.stone(p, stone_g))

	# 2. Leather/timber bellows mounted on left side of forge (lx = -11, lz = -3..0, y = 7..13, 6-connected to forge!)
	c.box_t(Vector3i(-11, 9, -3), Vector3i(-11, 12, 0), false, timber_g)
	c.box_g(Vector3i(-11, 10, -2), Vector3i(-11, 11, -1), c.grp(&"canvas", [&"canvas", &"linen"]), 0)

	# 3. Iron-hooped oak stump & horned blacksmith's anvil on RIGHT (lx = 4..10, lz = -1..4, y = 0..12)
	for y in range(0, 6):
		for lz in range(-1, 5):
			for lx in range(4, 10):
				if absi(lx - 6) + absi(lz - 2) <= 4:
					var hoop := y == 1 or y == 4
					c.put_g(lx, y, lz, iron_g if hoop else bark_g, 0)
	# Anvil foot, waist, working face & projecting bick horn (+X)
	c.box_g(Vector3i(4, 6, 0), Vector3i(9, 7, 3), iron_g, 0)
	c.box_g(Vector3i(5, 8, 1), Vector3i(8, 8, 2), iron_g, 0)
	c.box_g(Vector3i(4, 9, 0), Vector3i(9, 11, 3), iron_g, 1)
	c.box_g(Vector3i(10, 10, 1), Vector3i(10, 11, 2), iron_g, 1)
	# Glowing hot billet resting on anvil top
	c.box_g(Vector3i(6, 12, 1), Vector3i(8, 12, 2), hot_g, 1)

	# 4. Iron-hooped water quench barrel in front-center (lx = -4..0, lz = 2..6, y = 0..8)
	for y in range(0, 9):
		for lz in range(2, 7):
			for lx in range(-4, 1):
				var d := Vector2(lx + 2.0, lz - 4.0).length()
				if d <= 2.3:
					var rim := d > 1.3 or y == 0
					if rim:
						c.put_g(lx, y, lz, iron_g if (y == 2 or y == 6) else timber_g, 0)
					elif y <= 7:
						c.put_g(lx, y, lz, water_g, 0 if y < 7 else 1)

	c.anchors[&"hearth"] = c.lp(-4, 14, -1)
	c.add_light(-4, 17, 1, &"FIRE", 2.1, 6.8)
	c.use_points.append(c.lp(4, 0, 9))
	return c.result(&"forge_hearth_anvil")


# ===================================================================== 8. alchemist_bench_alembic

## Scholar/alchemist's worktable with reagent shelf, bubbling copper/brass alembic still over a glowing
## spirit burner, 6-connected condenser coil into a glowing elixir flask, and an open grimoire on right.
static func alchemist_bench_alembic(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var timber_g := c.grp(&"timber", [&"doak", &"oak", &"dtimber", &"wood"])
	var plank_g := c.grp(&"plank", [&"dplank", &"plank", &"wood"])
	var brass_g := c.grp(&"brass", [&"brass", &"gold", &"iron"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var potion_g := c.grp(&"potion", [&"potion", &"dpaint", &"rpaint"])
	var glow_g := c.grp(&"glow", [&"fungus", &"lamp", &"ember"])
	var ember_g := c.grp(&"ember", [&"ember", &"hot", &"lamp"])
	var book_g := c.grp(&"book", [&"book", &"rpaint", &"dpaint"])
	var linen_g := c.grp(&"linen", [&"linen", &"whitewash", &"canvas"])
	var herb_g := c.grp(&"herb", [&"herb", &"moss", &"dmoss"])

	# Sturdy timber bench (lx = -9..8, lz = -4..4, height 11) with lower storage shelf at y = 3
	for lx: int in [-9, 7]:
		for lz: int in [-4, 3]:
			c.box_t(Vector3i(lx, 0, lz), Vector3i(lx + 1, 10, lz + 1), true, timber_g)
	c.box_p(Vector3i(-8, 3, -3), Vector3i(7, 3, 3), plank_g)
	c.box_p(Vector3i(-9, 11, -4), Vector3i(8, 11, 4), plank_g)
	# Under-shelf reagent crate & stone mortar
	c.box_t(Vector3i(-7, 4, -2), Vector3i(-2, 7, 2), false, timber_g)
	c.box_g(Vector3i(2, 4, -1), Vector3i(4, 6, 1), c.grp(&"stone", [&"ashlar", &"stone"]), 0)

	# Back reagent rack (lz = -4..-3, y = 12..23)
	c.box_t(Vector3i(-9, 12, -4), Vector3i(-8, 23, -3), true, timber_g)
	c.box_t(Vector3i(7, 12, -4), Vector3i(8, 23, -3), true, timber_g)
	c.box_p(Vector3i(-8, 17, -4), Vector3i(7, 17, -2), plank_g)
	c.box_p(Vector3i(-8, 23, -4), Vector3i(7, 23, -2), plank_g)
	# Colorful vials & dried herbs on reagent shelf (y = 18..21)
	c.box_g(Vector3i(-6, 18, -3), Vector3i(-6, 20, -3), potion_g, 0)
	c.box_g(Vector3i(-4, 18, -3), Vector3i(-4, 21, -3), glow_g, 0)
	c.box_g(Vector3i(-1, 18, -3), Vector3i(0, 20, -3), herb_g, 0)
	c.box_g(Vector3i(2, 18, -3), Vector3i(2, 20, -3), potion_g, 1)
	c.box_g(Vector3i(5, 18, -3), Vector3i(5, 21, -3), brass_g, 1)

	# Copper/brass alembic still on LEFT tabletop (lx = -7..-3, lz = 0..2, y = 12..21)
	# Iron tripod + glowing burner at y = 12..13
	c.box_g(Vector3i(-7, 12, 0), Vector3i(-4, 13, 2), iron_g, 0)
	c.box_g(Vector3i(-6, 13, 1), Vector3i(-5, 13, 1), ember_g, 0)
	# Bulbous brass boiler flask (y = 14..18) + neck (y = 19..21)
	c.box_g(Vector3i(-7, 14, 0), Vector3i(-4, 17, 2), brass_g, 1)
	c.box_g(Vector3i(-6, 18, 0), Vector3i(-5, 21, 1), brass_g, 0)
	# Strictly 6-connected condenser pipe arching right into glowing receiving flask at lx = -1, lz = 1!
	c.line6(Vector3i(-5, 21, 1), Vector3i(-1, 18, 1), brass_g, 1)
	c.line6(Vector3i(-1, 18, 1), Vector3i(-1, 15, 1), brass_g, 1)
	c.box_g(Vector3i(-2, 12, 0), Vector3i(0, 14, 2), glow_g, 0)
	c.put_g(-1, 15, 1, glow_g, 0)

	# Open illuminated grimoire & candle on RIGHT tabletop (lx = 2..7, lz = 0..3)
	c.box_g(Vector3i(2, 12, 0), Vector3i(6, 12, 3), book_g, 0)
	c.box_g(Vector3i(2, 13, 0), Vector3i(3, 13, 3), linen_g, 0)
	c.box_g(Vector3i(5, 13, 0), Vector3i(6, 13, 3), linen_g, 1)
	c.candle(7, 12, 2, 3)

	c.add_light(-1, 16, 2, &"LAMP", 1.15, 4.8)
	c.use_points.append(c.lp(0, 0, 8))
	return c.result(&"alchemist_bench_alembic")


# ===================================================================== 9. tavern_bar_kegs

## L-cornered tavern taproom counter with dark timber panelling, brass footrail, frothing ale mugs,
## cheese board, warm bar candle, and twin massive iron-hooped ale kegs on cradles behind!
static func tavern_bar_kegs(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var timber_g := c.grp(&"timber", [&"doak", &"oak", &"dtimber", &"wood"])
	var plank_g := c.grp(&"plank", [&"plank", &"dplank", &"wood"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var brass_g := c.grp(&"brass", [&"brass", &"gold", &"iron"])
	var cheese_g := c.grp(&"cheese", [&"cheese", &"ochre", &"straw"])
	var clay_g := c.grp(&"clay", [&"clay", &"pot"])

	# Front tavern bar counter (lx = -13..12, lz = 1..4, y = 0..12) + left L-return (lx = -13..-10, lz = -4..1)
	for y in range(0, 12):
		for lx in range(-13, 13):
			for lz in range(1, 5):
				var front := lz == 4
				var frame := y == 0 or y == 11 or posmod(lx + 13, 6) == 0
				if front and not frame and y >= 2 and y <= 9:
					var p := c.lp(lx, y, lz)
					c.put_w(p, c.plank(p, plank_g))
				else:
					var p := c.lp(lx, y, lz)
					c.put_w(p, c.timber(p, y < 11, timber_g))
	# Left L-wing return connecting bar cleanly toward back
	c.box_t(Vector3i(-13, 0, -3), Vector3i(-10, 11, 1), false, timber_g)
	# Overhanging bar counter top (y = 12, lz = 0..5)
	c.box_p(Vector3i(-13, 12, 0), Vector3i(12, 12, 5), plank_g)
	c.box_p(Vector3i(-13, 12, -3), Vector3i(-10, 12, 0), plank_g)

	# Brass footrail along front customer side (y = 1..2, lz = 5, grounded posts every 6 vox!)
	for lx in range(-12, 12):
		c.put_g(lx, 2, 5, brass_g, 1)
		if posmod(lx + 12, 6) == 0:
			c.put_g(lx, 1, 5, brass_g, 0)
			c.put_g(lx, 0, 5, brass_g, 0)

	# Bar-top tavern spread: row of frothing ale mugs, cheese board, clay pitcher, glowing candle
	c.mug(-9, 13, 3, true)
	c.mug(-5, 13, 2, true)
	c.mug(2, 13, 3, true)
	c.box_g(Vector3i(-2, 13, 2), Vector3i(0, 14, 4), cheese_g, 1)
	c.box_g(Vector3i(6, 13, 2), Vector3i(7, 15, 3), clay_g, 0)
	c.candle(10, 13, 3, 3)

	# Twin massive horizontal ale kegs on elevated timber cradles behind the bar (lz = -6..-2, clearly visible above counter!)
	for kx_base: int in [-6, 5]:
		# Cradle legs grounded at y = 0..5 (solidly cradling the barrel underside at y = 5..6!)
		c.box_t(Vector3i(kx_base - 2, 0, -5), Vector3i(kx_base - 1, 5, -2), true, timber_g)
		c.box_t(Vector3i(kx_base + 2, 0, -5), Vector3i(kx_base + 3, 5, -2), true, timber_g)
		# Horizontal barrel staves (lx = kx_base-3..kx_base+4, y = 5..13, lz = -6..-2)
		for y in range(5, 14):
			for lz in range(-6, -1):
				var dy := (float(y) - 8.8) / 3.9
				var dz := (float(lz) + 4.0) / 2.4
				if dy * dy + dz * dz <= 1.08:
					for lx in range(kx_base - 3, kx_base + 5):
						var hoop := lx == kx_base - 2 or lx == kx_base + 3
						c.put_g(lx, y, lz, iron_g if hoop else plank_g, 0 if hoop else (y + lz) % 3)
		# Brass tap spigot facing forward (+Z)
		c.put_g(kx_base, 8, -1, brass_g, 1)
		c.put_g(kx_base, 7, -1, brass_g, 0)

	c.add_light(10, 17, 3, &"LAMP", 1.25, 5.2)
	c.use_points.append(c.lp(0, 0, 9))
	return c.result(&"tavern_bar_kegs")


# ===================================================================== 10. altar_candelabra

## Carved ashlar stone chapel altar on stepped dais with embroidered frontal cloth, open scripture,
## gilded chalice, and flanking standing multi-branch candelabras with glowing wax tapers.
static func altar_candelabra(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var compact := bool(opts.get("compact", false))
	var stone_g := c.grp(&"stone", [&"ashlar", &"granite", &"dstone", &"stone"])
	var cloth_g := c.grp(&"ribbon", [&"rug", &"rpaint", &"dpaint"])
	var linen_g := c.grp(&"linen", [&"linen", &"whitewash", &"canvas"])
	var gold_g := c.grp(&"gold", [&"gold", &"brass", &"straw"])
	var brass_g := c.grp(&"brass", [&"brass", &"gold", &"iron"])
	var lamp_g := c.grp(&"lamp", [&"lamp", &"coldlamp", &"ember"])

	var hx := 4 if compact else 7
	var hz := 2 if compact else 3

	# Stepped stone dais base (y = 0..1)
	c.box_s(Vector3i(-hx - 1, 0, -hz - 1), Vector3i(hx + 1, 0, hz + 1), stone_g)
	if not compact:
		c.box_s(Vector3i(-hx, 1, -hz), Vector3i(hx, 1, hz), stone_g)
	var base_y := 1 if compact else 2

	# Solid carved altar mensa body (y = base_y .. base_y + 9)
	c.box_s(Vector3i(-hx + 1, base_y, -hz + 1), Vector3i(hx - 1, base_y + 8, hz - 1), stone_g)
	# Overhanging stone altar top slab
	c.box_s(Vector3i(-hx, base_y + 9, -hz), Vector3i(hx, base_y + 9, hz), stone_g)

	# Richly woven liturgical frontal cloth draping down the +Z face with golden cross motif
	var fy := base_y + 9
	c.box_g(Vector3i(-hx + 1, fy + 1, -hz), Vector3i(hx - 1, fy + 1, hz), linen_g, 0)
	for lx in range(-hx + 2, hx - 1):
		for y in range(base_y + 2, fy + 1):
			var cross := (lx == 0 and y >= base_y + 4 and y <= fy - 1) or (y == base_y + 7 and absi(lx) <= 2)
			var hem := y == base_y + 2
			c.put_g(lx, y, hz, gold_g if (cross or hem) else cloth_g, 1 if cross else 0)

	# Tabletop sacred items: open illuminated book center, gilded chalice on left, brass censer on right
	c.box_g(Vector3i(-1, fy + 2, -1), Vector3i(1, fy + 2, 1), gold_g, 1)
	c.box_g(Vector3i(-1, fy + 3, -1), Vector3i(1, fy + 3, 1), linen_g, 0)
	# Chalice left
	c.put_g(-hx + 2, fy + 2, 0, gold_g, 0)
	c.put_g(-hx + 2, fy + 3, 0, gold_g, 1)
	c.box_g(Vector3i(-hx + 2, fy + 4, 0), Vector3i(-hx + 2, fy + 4, 0), gold_g, 1)
	# Tapers on altar
	c.candle(hx - 2, fy + 2, -1, 4)

	# Standing floor candelabras flanking the altar (strictly 6-connected branching arms!)
	var c_xs: Array = [-hx - 1, hx] if compact else [-hx - 2, hx + 1]
	for idx_c in c_xs.size():
		var cx: int = int(c_xs[idx_c])
		var h_top := (20 if compact else 23) + (1 if idx_c == 0 else 0)  # left 1 vox taller -> asymmetric!
		# Base foot (y = 0..1) + tall brass stem
		c.box_g(Vector3i(cx - 1, 0, -1), Vector3i(cx + 1, 0, 1), brass_g, 0)
		for y in range(1, h_top):
			c.put_g(cx, y, 0, brass_g, 1 if y % 4 == 0 else 0)
		# Center taper + flame
		c.put_g(cx, h_top, 0, linen_g, 0)
		c.put_g(cx, h_top + 1, 0, linen_g, 0)
		c.put_g(cx, h_top + 2, 0, lamp_g, 0)
		# Twin orthogonal side branches (6-connected!)
		if not compact:
			for dz: int in [-2, 2]:
				c.line6(Vector3i(cx, h_top - 4, 0), Vector3i(cx, h_top - 3, dz), brass_g, 1)
				c.put_g(cx, h_top - 2, dz, linen_g, 0)
				c.put_g(cx, h_top - 1, dz, linen_g, 0)
				c.put_g(cx, h_top, dz, lamp_g, 0)

	c.add_light(0, fy + 8, 2, &"LAMP", 1.65, 6.2)
	c.use_points.append(c.lp(0, 0, hz + 6))
	return c.result(&"altar_candelabra")


# ===================================================================== 11. library_bookcase_desk

## Tall dark-oak bookcase brimming with multi-colored bound tomes & scrolls, paired in front-right
## with a scholar's writing desk, open folio, candle, and tucked wooden stool on left.
static func library_bookcase_desk(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var compact := bool(opts.get("compact", false))
	var timber_g := c.grp(&"timber", [&"doak", &"oak", &"dtimber", &"wood"])
	var plank_g := c.grp(&"plank", [&"dplank", &"plank", &"wood"])
	var book_g := c.grp(&"book", [&"book", &"rpaint", &"dpaint"])
	var rpaint_g := c.grp(&"ribbon", [&"rpaint", &"rug", &"book"])
	var dpaint_g := c.grp(&"dpaint", [&"dpaint", &"book", &"rug"])
	var gold_g := c.grp(&"gold", [&"gold", &"brass", &"straw"])
	var linen_g := c.grp(&"linen", [&"linen", &"canvas", &"whitewash"])

	var hx := 6 if compact else 8
	var top_y := 26 if compact else 28

	# Bookcase outer frame (lz = -5..-1, y = 0..top_y)
	c.box_t(Vector3i(-hx, 0, -5), Vector3i(hx, 1, -1), false, timber_g)
	c.box_t(Vector3i(-hx, 0, -5), Vector3i(-hx, top_y, -1), true, timber_g)
	c.box_t(Vector3i(hx, 0, -5), Vector3i(hx, top_y, -1), true, timber_g)
	c.box_p(Vector3i(-hx + 1, 1, -5), Vector3i(hx - 1, top_y - 1, -5), plank_g)
	# Crown cornice (y = top_y..top_y+1)
	c.box_t(Vector3i(-hx - 1, top_y, -5), Vector3i(hx + 1, top_y + 1, 0), false, timber_g)

	# 4 packed bookshelves with varied book colors, heights & parchment scroll stacks!
	var shelf_ys := [2, 8, 14, 20]
	var book_groups := [book_g, rpaint_g, dpaint_g, gold_g]
	for si in shelf_ys.size():
		var sy: int = int(shelf_ys[si])
		c.box_p(Vector3i(-hx + 1, sy, -4), Vector3i(hx - 1, sy, -1), plank_g)
		var lx := -hx + 1
		while lx <= hx - 1:
			var h_val := VoxelVolume.hash3(lx + c.seed_val * 3, sy, si * 11)
			if h_val < 0.14:
				# Rolled parchment scroll stack
				c.box_g(Vector3i(lx, sy + 1, -4), Vector3i(lx, sy + 2, -2), linen_g, 0)
				lx += 1
				continue
			var bh := 3 + int(h_val * 2.4)
			var bg: StringName = book_groups[posmod(lx * 5 + si * 7 + c.seed_val, book_groups.size())]
			var sh := posmod(lx + si, 3)
			c.box_g(Vector3i(lx, sy + 1, -4), Vector3i(lx, mini(sy + bh, sy + 5), -2), bg, sh)
			lx += 1

	# Attached scholar's writing desk jutting forward on RIGHT half (lx = -1..hx, lz = 0..4, height 11)
	c.box_t(Vector3i(-1, 0, 0), Vector3i(-1, 10, 4), true, timber_g)
	c.box_t(Vector3i(hx, 0, 0), Vector3i(hx, 10, 4), true, timber_g)
	c.box_p(Vector3i(-1, 11, 0), Vector3i(hx, 11, 4), plank_g)
	# Open book, inkpot & glowing study candle on desk
	c.box_g(Vector3i(1, 12, 1), Vector3i(4, 12, 3), linen_g, 0)
	c.put_g(0, 12, 2, c.grp(&"dark", [&"dark", &"iron"]), 0)
	c.candle(hx - 1, 12, 1, 3)

	# Tucked wooden scholar's stool on LEFT front (lx = -hx+1..-hx+4, lz = 1..4, y = 0..6)
	var sx := -hx + 2
	c.box_t(Vector3i(sx, 0, 1), Vector3i(sx, 5, 1), true, timber_g)
	c.box_t(Vector3i(sx + 2, 0, 1), Vector3i(sx + 2, 5, 1), true, timber_g)
	c.box_t(Vector3i(sx, 0, 3), Vector3i(sx, 5, 3), true, timber_g)
	c.box_t(Vector3i(sx + 2, 0, 3), Vector3i(sx + 2, 5, 3), true, timber_g)
	c.box_p(Vector3i(sx, 6, 1), Vector3i(sx + 2, 6, 3), plank_g)

	c.add_light(hx - 1, 16, 1, &"LAMP", 1.05, 4.5)
	c.use_points.append(c.lp(2, 0, 8))
	return c.result(&"library_bookcase_desk")


# ===================================================================== 12. weapon_rack_shield

## Grounded martial arms rack holding upright broadswords, a bearded battleaxe, and a proud painted
## heraldic shield mounted asymmetrically on the right post (every piece 6-connected -> 0 floaters!).
static func weapon_rack_shield(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var compact := bool(opts.get("compact", false))
	var timber_g := c.grp(&"timber", [&"doak", &"oak", &"dtimber", &"wood"])
	var plank_g := c.grp(&"plank", [&"plank", &"dplank", &"wood"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var brass_g := c.grp(&"brass", [&"brass", &"gold", &"iron"])
	var shield_g := c.grp(&"ribbon", [&"rpaint", &"rug", &"dpaint"])
	var dark_g := c.grp(&"dark", [&"dark", &"doak"])

	var hx := 4 if compact else 6

	# Grounded A-frame rack feet (y = 0..1) + sturdy uprights at -hx and +hx (y = 0..22)
	c.box_t(Vector3i(-hx, 0, -3), Vector3i(-hx + 1, 1, 2), false, timber_g)
	c.box_t(Vector3i(hx - 1, 0, -3), Vector3i(hx, 1, 2), false, timber_g)
	c.box_t(Vector3i(-hx, 0, -2), Vector3i(-hx + 1, 21, -1), true, timber_g)
	c.box_t(Vector3i(hx - 1, 0, -2), Vector3i(hx, 22, -1), true, timber_g)

	# Lower weapon butt tray (y = 2..3) and notched upper crossbar (y = 14..15)
	c.box_p(Vector3i(-hx + 1, 2, -2), Vector3i(hx - 1, 3, 1), plank_g)
	c.box_t(Vector3i(-hx + 1, 14, -2), Vector3i(hx - 1, 15, 0), false, timber_g)

	# Upright iron broadsword on LEFT (lx = -hx+2, blade y = 4..18, crossguard y = 18, grip & pommel y = 19..22)
	var sw_x := -hx + 2
	for y in range(4, 18):
		c.put_g(sw_x, y, 0, iron_g, 1 if y % 3 == 0 else 0)
	c.box_g(Vector3i(sw_x - 1, 18, 0), Vector3i(sw_x + 1, 18, 0), brass_g, 1)
	c.box_g(Vector3i(sw_x, 19, 0), Vector3i(sw_x, 21, 0), dark_g, 0)
	c.put_g(sw_x, 22, 0, brass_g, 1)

	# Heavy bearded battleaxe in CENTER-LEFT (lx = -1 if not compact else 0)
	var ax_x := -1 if not compact else 0
	for y in range(4, 23):
		c.put_g(ax_x, y, 0, timber_g, 0)
	c.box_g(Vector3i(ax_x + 1, 17, 0), Vector3i(ax_x + 2, 22, 0), iron_g, 1)
	c.put_g(ax_x + 3, 18, 0, iron_g, 1)
	c.put_g(ax_x + 3, 21, 0, iron_g, 1)

	# Second dagger/shortsword if full width
	if not compact:
		for y in range(4, 16):
			c.put_g(-3, y, 0, iron_g, 1)
		c.box_g(Vector3i(-4, 16, 0), Vector3i(-2, 16, 0), brass_g, 0)
		c.box_g(Vector3i(-3, 17, 0), Vector3i(-3, 19, 0), dark_g, 0)

	# Proud painted heraldic shield mounted squarely on RIGHT upright (6-connected at lz = 0..-1!)
	var sh_cx := hx - 2
	var sh_cy := 15
	for dy in range(-5, 6):
		var max_dx := 3 if dy >= -2 else (2 if dy >= -4 else 1)
		for dx in range(-max_dx, max_dx + 1):
			var rim := absi(dx) == max_dx or dy == 5 or (dy == -5 and absi(dx) <= 1)
			var boss := absi(dx) <= 0 and absi(dy) <= 1
			var stripe := dx == 0 or dy == 1
			var g := iron_g if rim else (brass_g if boss else (brass_g if stripe else shield_g))
			c.put_g(sh_cx + dx, sh_cy + dy, 1, g, 1 if (boss or stripe) else 0)
			# Solid wooden backing connecting shield into the rack crossbar/upright at lz = 0!
			c.put_g(sh_cx + dx, sh_cy + dy, 0, plank_g, 0)

	c.use_points.append(c.lp(0, 0, 7))
	return c.result(&"weapon_rack_shield")


# ===================================================================== 13. counting_strongbox

## Heavy iron-clad merchant strongbox with brass lock & stacked gold coins on left, paired with
## a waist-high counting table holding brass balance scales & an open account ledger on right.
static func counting_strongbox(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var compact := bool(opts.get("compact", false))
	var timber_g := c.grp(&"timber", [&"doak", &"oak", &"dtimber", &"wood"])
	var plank_g := c.grp(&"plank", [&"plank", &"dplank", &"wood"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var brass_g := c.grp(&"brass", [&"brass", &"gold", &"iron"])
	var gold_g := c.grp(&"gold", [&"gold", &"brass", &"straw"])
	var linen_g := c.grp(&"linen", [&"linen", &"whitewash", &"canvas"])
	var book_g := c.grp(&"book", [&"book", &"rpaint", &"dpaint"])

	# 1. Heavy riveted iron strongbox (compact: centered; full: left half lx = -8..-1)
	var sx0 := -5 if compact else -8
	var sx1 := 4 if compact else -1
	var sz0 := -3 if compact else -4
	var sz1 := 2 if compact else 3
	for y in range(0, 9):
		for lz in range(sz0, sz1 + 1):
			for lx in range(sx0, sx1 + 1):
				var corner := (lx == sx0 or lx == sx1) and (lz == sz0 or lz == sz1)
				var strap := lx == sx0 + 2 or lx == sx1 - 2 or y == 0 or y == 8
				c.put_g(lx, y, lz, brass_g if corner else iron_g, 1 if (corner or strap) else 0)
	# Heavy brass padlock on front face (+Z)
	var mid_x := (sx0 + sx1) / 2
	c.box_g(Vector3i(mid_x - 1, 4, sz1 + 1), Vector3i(mid_x + 1, 6, sz1 + 1), brass_g, 1)
	c.put_g(mid_x, 5, sz1 + 1, c.grp(&"dark", [&"dark", &"iron"]), 0)
	# Gleaming stacked gold coin cylinders on top of strongbox (asymmetric left-bias!)
	c.box_g(Vector3i(sx0 + 1, 9, sz0 + 1), Vector3i(sx0 + 2, 11, sz0 + 2), gold_g, 1)
	c.box_g(Vector3i(sx0 + 4, 9, sz0 + 2), Vector3i(sx0 + 5, 10, sz0 + 3), gold_g, 0)
	c.put_g(sx1 - 1, 9, sz1 - 1, gold_g, 1)

	if not compact:
		# 2. Merchant tally desk on RIGHT (lx = 0..7, lz = -4..3, height 11)
		c.box_t(Vector3i(0, 0, -4), Vector3i(0, 10, 3), true, timber_g)
		c.box_t(Vector3i(7, 0, -4), Vector3i(7, 10, 3), true, timber_g)
		c.box_p(Vector3i(0, 11, -4), Vector3i(7, 11, 3), plank_g)
		# Open ledger (right front)
		c.box_g(Vector3i(4, 12, -1), Vector3i(6, 12, 2), book_g, 0)
		c.box_g(Vector3i(4, 13, -1), Vector3i(6, 13, 2), linen_g, 0)
		# Brass balance scales (center-left of desk, strictly 6-connected!)
		c.box_g(Vector3i(1, 12, -2), Vector3i(3, 12, -2), brass_g, 0)
		for y in range(13, 17):
			c.put_g(2, y, -2, brass_g, 1)
		c.box_g(Vector3i(0, 16, -2), Vector3i(4, 16, -2), brass_g, 1)
		c.put_g(0, 15, -2, brass_g, 0)
		c.put_g(4, 15, -2, brass_g, 0)
		c.put_g(0, 14, -2, gold_g, 1)
		c.put_g(4, 14, -2, gold_g, 1)

	c.use_points.append(c.lp(0, 0, 8))
	return c.result(&"counting_strongbox")


# ===================================================================== 14. carpet_rug_runner

## Flat 1-voxel-thick woven floor carpet / runner (walkable without blocking RigActor!) with ornate
## border, geometric diamond medallion, fringed tassels on +/-X ends, and an asymmetric woven corner motif.
static func carpet_rug_runner(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var hw := clampi(int(opts.get("half_w", 9)), 4, 18)
	var hd := clampi(int(opts.get("half_d", 6)), 3, 16)
	var rug_g := c.grp(&"ribbon", [&"rug", &"rpaint", &"dpaint"])
	var accent_g := c.grp(&"gold", [&"gold", &"linen", &"ochre"])
	var linen_g := c.grp(&"linen", [&"linen", &"canvas", &"whitewash"])
	var dark_g := c.grp(&"dpaint", [&"dpaint", &"rpaint", &"rug"])
	var is_rich := c.wealth == &"wealthy"

	for lz in range(-hd, hd + 1):
		for lx in range(-hw, hw):
			# Fringed tassels on outer X ends (every other Z row)
			if lx == -hw or lx == hw - 1:
				if posmod(lz + hd, 2) == 0:
					c.put_g(lx, 0, lz, linen_g, 0)
				continue
			var border := lx == -hw + 1 or lx == hw - 2 or lz == -hd or lz == hd
			var inner_line := lx == -hw + 2 or lx == hw - 3 or lz == -hd + 1 or lz == hd - 1
			var md := absi(lx) + absi(lz)
			if border:
				c.put_g(lx, 0, lz, dark_g, 0)
			elif inner_line:
				c.put_g(lx, 0, lz, accent_g if is_rich else linen_g, 1)
			elif md <= 4:
				c.put_g(lx, 0, lz, accent_g if md == 4 or md <= 1 else rug_g, 1 if md == 0 else 0)
			elif lx > 2 and lz > 1 and (lx + lz) % 2 == 0:
				# Asymmetric woven heraldic chevron in front-right quadrant -> guarantees 4/4 rotation distinctness!
				c.put_g(lx, 0, lz, accent_g, 0)
			else:
				var pat := posmod(lx + lz, 4) == 0
				c.put_g(lx, 0, lz, rug_g, 1 if pat else 0)

	c.use_points.append(c.lp(0, 0, 0))
	return c.result(&"carpet_rug_runner")


# ===================================================================== 15. writing_lectern

## Sloped reading & realm-map lectern with pedestal base, side scroll/candle bracket, unfurled marked
## map parchment, and optional tall heraldic banner standard (for Ambitious trait) or scales (Honest).
static func writing_lectern(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var with_banner := bool(opts.get("banner", false))
	var with_scales := bool(opts.get("scales", false))
	var timber_g := c.grp(&"timber", [&"doak", &"oak", &"dtimber", &"wood"])
	var plank_g := c.grp(&"plank", [&"plank", &"dplank", &"wood"])
	var linen_g := c.grp(&"linen", [&"linen", &"whitewash", &"canvas"])
	var ribbon_g := c.grp(&"ribbon", [&"rpaint", &"rug", &"dpaint"])
	var gold_g := c.grp(&"gold", [&"gold", &"brass", &"straw"])
	var brass_g := c.grp(&"brass", [&"brass", &"gold", &"iron"])

	# Stepped octagonal wooden pedestal base (y = 0..2)
	c.box_t(Vector3i(-3, 0, -3), Vector3i(3, 0, 3), false, timber_g)
	c.box_t(Vector3i(-2, 1, -2), Vector3i(2, 2, 2), false, timber_g)
	# Central turned column (y = 3..17, locking solidly into the sloped desk!)
	c.box_t(Vector3i(-1, 3, -1), Vector3i(1, 17, 1), true, timber_g)

	# Side shelf projecting right (+X) at y = 11 with rolled scroll & glowing candle (asymmetric!)
	c.box_p(Vector3i(2, 11, -1), Vector3i(4, 11, 1), plank_g)
	c.candle(3, 12, 0, 3)
	c.box_g(Vector3i(2, 12, -1), Vector3i(2, 12, 1), linen_g, 1)

	# Sloped lectern desk (higher at back -Z y = 19, lower at front +Z y = 16)
	for lz in range(-3, 4):
		var dy := 17 - (lz + 1) / 2
		c.box_p(Vector3i(-4, dy, lz), Vector3i(4, dy + 1, lz), plank_g)
		# Unfurled parchment map / ledger on sloped desk with crimson wax seal & ink marks
		if lz >= -2 and lz <= 2:
			for lx in range(-3, 4):
				var seal := lx == 2 and lz == 1
				var ink := (lx == -1 and lz == 0) or (lx == 0 and lz == -1) or (lx == 1 and lz == 0)
				c.put_g(lx, dy + 2, lz, ribbon_g if seal else (gold_g if ink else linen_g), 1 if seal else 0)
	# Front book-stop lip (lz = 3)
	c.box_t(Vector3i(-4, 16, 3), Vector3i(4, 17, 3), false, timber_g)

	# Optional Ambitious trait: tall heraldic banner standard rising from back-left corner (-3, 0..28, -3)!
	if with_banner:
		for y in range(0, 29):
			c.put_g(-3, y, -3, timber_g if y < 27 else gold_g, 1 if y >= 27 else 0)
		c.box_g(Vector3i(-3, 27, -3), Vector3i(3, 27, -3), gold_g, 1)
		for y in range(20, 27):
			for lx in range(-2, 3):
				var swallowtail := y == 20 and lx == 0
				if not swallowtail:
					var crest := absi(lx) <= 1 and y >= 23 and y <= 25
					c.put_g(lx, y, -3, gold_g if crest else ribbon_g, 1 if crest else 0)

	# Optional Honest trait: gleaming brass scales mounted cleanly on back-right pedestal arm!
	if with_scales:
		for y in range(18, 23):
			c.put_g(3, y, -2, brass_g, 1)
		c.box_g(Vector3i(1, 22, -2), Vector3i(4, 22, -2), brass_g, 1)
		c.put_g(1, 21, -2, gold_g, 1)
		c.put_g(4, 21, -2, gold_g, 1)

	c.add_light(3, 16, 0, &"LAMP", 0.9, 4.0)
	c.use_points.append(c.lp(0, 0, 7))
	return c.result(&"writing_lectern")


# ===================================================================== 16. indoor_lantern_sconce

## Wrought-iron lantern sconce: grounded floor-standing torchère standard by default (0 floaters
## standalone or beside cutaway walls!), or wall-mounted bracket (`wall_mounted = true`) when attached
## directly against a solid room wall. Asymmetric cantilevered +Z lantern cage & plinth oil-can!
static func indoor_lantern_sconce(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var wall_mounted := bool(opts.get("wall_mounted", false))
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var brass_g := c.grp(&"brass", [&"brass", &"gold", &"iron"])
	var stone_g := c.grp(&"stone", [&"ashlar", &"cobble", &"dstone", &"stone"])
	var lamp_g := c.grp(&"lamp", [&"lamp", &"coldlamp", &"ember"])
	var is_cold := lamp_g == &"coldlamp"

	if not wall_mounted:
		# Heavy grounded stone/iron plinth (y = 0..1) + tall wrought-iron shaft at lz = -2 (y = 2..26)
		c.box_s(Vector3i(-2, 0, -2), Vector3i(2, 0, 1), stone_g)
		c.box_g(Vector3i(-1, 1, -2), Vector3i(1, 1, 0), iron_g, 0)
		for y in range(2, 27):
			c.put_g(0, y, -2, iron_g, 1 if y % 5 == 0 else 0)
		# Asymmetric brass oil-can resting on right side of plinth (lx = 2, lz = 0, y = 1..3)
		c.box_g(Vector3i(2, 1, 0), Vector3i(2, 3, 0), brass_g, 1)
		c.put_g(1, 2, 0, brass_g, 0)
		# Ornamental scroll strut supporting cantilevered arm (strictly 6-connected!)
		c.line6(Vector3i(0, 21, -2), Vector3i(0, 25, 1), iron_g, 0)
		c.box_g(Vector3i(0, 26, -2), Vector3i(0, 26, 1), iron_g, 1)
		c.put_g(0, 25, 1, iron_g, 0)
		c.put_g(0, 24, 1, iron_g, 0)
	else:
		# Wall-mounted wrought-iron backplate flush against solid wall at lz = -1 (6-connected!)
		c.box_g(Vector3i(-1, 18, -1), Vector3i(1, 26, -1), iron_g, 0)
		c.box_g(Vector3i(0, 25, -1), Vector3i(0, 26, 1), iron_g, 1)
		c.line6(Vector3i(0, 21, -1), Vector3i(0, 25, 1), iron_g, 0)
		c.put_g(0, 24, 1, iron_g, 0)

	# Forged iron lantern cage hanging cleanly from (0, 24, 1) down to y = 18
	for y in range(18, 24):
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var lx := dx
				var lz := 1 + dz
				if y == 18 or y == 23:
					c.put_g(lx, y, lz, iron_g if y == 23 else brass_g, 0)
				elif absi(dx) == 1 and absi(dz) == 1:
					c.put_g(lx, y, lz, iron_g, 1)
				elif dx == 0 and dz == 0:
					c.put_g(lx, y, lz, lamp_g, 0)
				elif absi(dx) + absi(dz) == 1 and y >= 20 and y <= 21:
					c.put_g(lx, y, lz, lamp_g, 0)
	c.put_g(0, 17, 1, brass_g, 1)  # finial drop beneath lantern

	c.anchors[&"lamp"] = c.lp(0, 20, 1)
	c.add_light(0, 20, 2, &"COLD" if is_cold else &"LAMP", 1.5, 5.8)
	c.use_points.append(c.lp(0, 0, 5))
	return c.result(&"indoor_lantern_sconce")
