class_name M5Ops
extends RefCounted
## The 18 reusable M5 Dark, Burial & Defence voxel builder operations (STRUCTURES.md §11, STYLE_RULES.md §7).
##
## Ops:
##   gallows, gibbet, stocks, notice_board, crenel, beacon_cage, palisade_wall, rampart,
##   lychgate, grave_rows, sarcophagus, skull_grid, bone_fence, alchemy_bench, altar_stone,
##   junk_totem, boss_throne, fire_ring
##
## Conventions:
##   - 1 voxel = 1/16 m (6.25 cm); human scale per docs/SCALE.md (capsule 26 tall, radius 4.5).
##   - `origin` is (x, floor_y, z), where floor_y is the first air voxel above ground/floor.
##   - Every op accepts opts: {facing: Vector3i, materials: Dictionary, seed: int, ...}.
##   - Every op returns {op, origin, facing, bounds: AABB, min_p, max_p, use_points: Array, anchors: Dictionary, voxels: int}.
##   - Every solid voxel placed by every op is 6-connected to its grounded base (zero floating voxels).
##   - Banners/ribbons/cloth strictly use matte non-swaying, non-glowing groups (STYLE_RULES.md §3.4).
##   - Deterministic only: zero bare global RNG calls.

const OP_NAMES: Array[StringName] = [
	&"gallows",
	&"gibbet",
	&"stocks",
	&"notice_board",
	&"crenel",
	&"beacon_cage",
	&"palisade_wall",
	&"rampart",
	&"lychgate",
	&"grave_rows",
	&"sarcophagus",
	&"skull_grid",
	&"bone_fence",
	&"alchemy_bench",
	&"altar_stone",
	&"junk_totem",
	&"boss_throne",
	&"fire_ring",
]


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
		if s.is_valid_float():
			var fv := s.to_float()
			return int(fv) if is_finite(fv) else fallback
	return fallback


static func place(op_name: StringName, vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	if not is_instance_valid(vol) or not is_instance_valid(pal):
		return {}
	match op_name:
		&"gallows": return gallows(vol, pal, origin, opts)
		&"gibbet": return gibbet(vol, pal, origin, opts)
		&"stocks": return stocks(vol, pal, origin, opts)
		&"notice_board": return notice_board(vol, pal, origin, opts)
		&"crenel": return crenel(vol, pal, origin, opts)
		&"beacon_cage": return beacon_cage(vol, pal, origin, opts)
		&"palisade_wall": return palisade_wall(vol, pal, origin, opts)
		&"rampart": return rampart(vol, pal, origin, opts)
		&"lychgate": return lychgate(vol, pal, origin, opts)
		&"grave_rows": return grave_rows(vol, pal, origin, opts)
		&"sarcophagus": return sarcophagus(vol, pal, origin, opts)
		&"skull_grid": return skull_grid(vol, pal, origin, opts)
		&"bone_fence": return bone_fence(vol, pal, origin, opts)
		&"alchemy_bench": return alchemy_bench(vol, pal, origin, opts)
		&"altar_stone": return altar_stone(vol, pal, origin, opts)
		&"junk_totem": return junk_totem(vol, pal, origin, opts)
		&"boss_throne": return boss_throne(vol, pal, origin, opts)
		&"fire_ring": return fire_ring(vol, pal, origin, opts)
		_:
			push_error("M5Ops: unknown op %s" % op_name)
			return {}


# ===================================================================== context helper

class _Ctx:
	var vol: VoxelVolume
	var pal: VoxelPalette
	var origin: Vector3i
	var f: Vector3i
	var r: Vector3i
	var sz: Vector3i
	var mats: Dictionary
	var seed_val: int
	var min_p := Vector3i(1 << 20, 1 << 20, 1 << 20)
	var max_p := Vector3i(-(1 << 20), -(1 << 20), -(1 << 20))
	var count := 0
	var anchors := {}
	var use_points: Array = []

	func _init(v: VoxelVolume, p: VoxelPalette, o: Vector3i, opts: Dictionary) -> void:
		vol = v
		pal = p
		origin = o
		sz = v.get_size() if is_instance_valid(v) else Vector3i.ZERO
		var raw_fac: Variant = opts.get("facing", Vector3i(0, 0, 1))
		var fac := Vector3i(0, 0, 1)
		if raw_fac is Vector3i:
			fac = raw_fac
		elif raw_fac is Vector3:
			var vf: Vector3 = raw_fac
			if absf(vf.x) >= absf(vf.z) and absf(vf.x) > 0.01:
				fac = Vector3i(1 if vf.x > 0.0 else -1, 0, 0)
			elif absf(vf.z) > 0.01:
				fac = Vector3i(0, 0, 1 if vf.z > 0.0 else -1)
		if absi(fac.x) + absi(fac.z) != 1:
			fac = Vector3i(0, 0, 1)
		f = Vector3i(fac.x, 0, fac.z)
		r = Vector3i(f.z, 0, -f.x)
		var raw_mats: Variant = opts.get("materials", {})
		mats = raw_mats if raw_mats is Dictionary else {}
		seed_val = M5Ops._safe_int(opts.get("seed", 1), 1)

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
		return &"stone"

	func shade(group: StringName, idx: int) -> int:
		if not is_instance_valid(pal) or not pal.groups.has(group):
			return 1
		var g: Array = pal.groups[group]
		if g.is_empty():
			return 1
		return g[clampi(idx, 0, g.size() - 1)]

	func pick(group: StringName, p: Vector3i) -> int:
		if not is_instance_valid(pal) or not pal.groups.has(group):
			return 1
		return pal.pick(group, p.x, p.y, p.z)

	func timber(p: Vector3i, vertical: bool, group := &"") -> int:
		var gn: StringName = group if (group != &"" and is_instance_valid(pal) and pal.groups.has(group)) else grp(&"timber", [&"oak", &"dtimber", &"wood"])
		if not is_instance_valid(pal) or not pal.groups.has(gn):
			return 1
		var g: Array = pal.groups[gn]
		var n := VoxelVolume.hash3(p.x, p.y / 5 if vertical else p.y, p.z) if vertical else VoxelVolume.hash3(p.x / 5, p.y, p.z / 5)
		var idx := 0 if n > 0.75 else (mini(2, g.size() - 1) if n < 0.12 else mini(1, g.size() - 1))
		return g[idx]

	func stone(p: Vector3i, group := &"") -> int:
		var gn: StringName = group if (group != &"" and is_instance_valid(pal) and pal.groups.has(group)) else grp(&"stone", [&"ashlar", &"cstone", &"dstone", &"stone"])
		if not is_instance_valid(pal) or not pal.groups.has(gn):
			return 1
		if pal.groups.has(&"mortar"):
			return Masonry.ashlar(pal, p.x, p.y, p.z, gn)
		return pal.pick(gn, p.x, p.y, p.z)

	func put_w(p: Vector3i, id: int) -> void:
		if not is_instance_valid(vol) or p.x < 0 or p.y < 0 or p.z < 0 or p.x >= sz.x or p.y >= sz.y or p.z >= sz.z:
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

	func put_stone(lx: int, ly: int, lz: int, group := &"") -> void:
		var p := lp(lx, ly, lz)
		put_w(p, stone(p, group))

	func clear(lx: int, ly: int, lz: int) -> void:
		put_w(lp(lx, ly, lz), 0)

	func box_t(a: Vector3i, b: Vector3i, vertical: bool, group := &"") -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					var p := lp(x, y, z)
					put_w(p, timber(p, vertical, group))

	func box_g(a: Vector3i, b: Vector3i, group: StringName, idx := -1) -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					put_g(x, y, z, group, idx)

	func box_stone(a: Vector3i, b: Vector3i, group := &"") -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					put_stone(x, y, z, group)

	## 6-connected line between two local points (axis-stepped, zero diagonal gaps).
	func line6(a: Vector3i, b: Vector3i, group: StringName, idx := -1, thick := 0) -> void:
		var cur := a
		var steps := absi(b.x - a.x) + absi(b.y - a.y) + absi(b.z - a.z)
		var emit := func(q: Vector3i) -> void:
			for dy in range(-thick, thick + 1):
				for dz in range(-thick, thick + 1):
					for dx in range(-thick, thick + 1):
						if absi(dx) + absi(dy) + absi(dz) <= thick:
							put_g(q.x + dx, q.y + dy, q.z + dz, group, idx)
		emit.call(cur)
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
				emit.call(cur)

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
			voxels = count,
		}


# ===================================================================== 1. gallows

## STYLE_RULES §7.3 gallows template: timber deck (y+12), 16-vox front steps (rise 4, going 5),
## twin braced heavy posts, high crossbeam (38 vox headroom over deck), trapdoor & coiled rope.
static func gallows(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var tim_g := c.grp(&"timber", [&"doak", &"oak", &"dtimber"])
	var plk_g := c.grp(&"plank", [&"dplank", &"plank", &"wood"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var rope_g := c.grp(&"rope", [&"rope", &"canvas"])
	var lamp_g := c.grp(&"lamp", [&"lamp", &"coldlamp"])

	# Grounded support piles & stone footings under timber deck (lx=-20..20, lz=-16..16, deck top y=11 -> stand y=12)
	for px: int in [-19, -7, 7, 19]:
		for pz: int in [-15, 0, 15]:
			c.box_t(Vector3i(px - 1, -1, pz - 1), Vector3i(px + 1, 9, pz + 1), true, tim_g)
	# Under-deck bearers & cross-braces
	for pz: int in [-15, 0, 15]:
		c.box_t(Vector3i(-20, 9, pz - 1), Vector3i(20, 10, pz + 1), false, tim_g)
	for px: int in [-19, 19]:
		c.box_t(Vector3i(px - 1, 9, -15), Vector3i(px + 1, 10, 15), false, tim_g)
	# Solid timber deck planks at y=10..11 (flush stand height y=12)
	for lz in range(-16, 17):
		for lx in range(-20, 21):
			var seam := posmod(lz, 5) == 0
			var trap := lx >= -6 and lx <= 6 and lz >= -6 and lz <= 4
			if trap and (lx == -6 or lx == 6 or lz == -6 or lz == 4):
				c.put_g(lx, 11, lz, iron_g, 0)
			else:
				c.put_g(lx, 11, lz, tim_g if seam else plk_g, 1 if seam else -1)
			c.put_g(lx, 10, lz, tim_g, 1)

	# Wide 18-vox front steps along +Z (lz=17..26): 3 risers of 4 (0 -> 4 -> 8 -> 12), going 5 each!
	for step_i in 2:
		var top_y := 7 - step_i * 4      # step 0 top=7 (stand 8), step 1 top=3 (stand 4); lz>=27 is ground (stand 0)
		var z0 := 17 + step_i * 5
		var z1 := z0 + 4
		for lz in range(z0, z1 + 1):
			for lx in range(-9, 10):
				for y in range(-1, top_y + 1):
					c.put_g(lx, y, lz, plk_g if y == top_y else tim_g, -1 if y == top_y else 1)
	# Low guard rails along left/right/back of platform (leave front step mouth lx=-9..9 open!)
	for lx: int in [-20, 20]:
		for lz in range(-16, 17):
			if lz == -16 or lz == 0 or lz == 16:
				c.box_t(Vector3i(lx, 12, lz), Vector3i(lx, 23, lz), true, tim_g)
			else:
				c.put_g(lx, 17, lz, plk_g, 1)
				c.put_g(lx, 23, lz, tim_g, 0)
	for lx in range(-20, 21):
		if lx == -20 or lx == -10 or lx == 0 or lx == 10 or lx == 20:
			c.box_t(Vector3i(lx, 12, -16), Vector3i(lx, 23, -16), true, tim_g)
		else:
			c.put_g(lx, 17, -16, plk_g, 1)
			c.put_g(lx, 23, -16, tim_g, 0)

	# Twin monumental gallows posts rising to y=54 (crossbeam underside at y=50 -> 38 vox headroom over deck y=12!)
	for px: int in [-14, 14]:
		c.box_t(Vector3i(px - 1, -1, -3), Vector3i(px + 1, 54, 0), true, tim_g)
		# Iron footing straps at deck base
		c.box_g(Vector3i(px - 2, 12, -3), Vector3i(px + 2, 14, 1), iron_g, 0)
	# Heavy crossbeam y=50..53 projecting past posts for crisp silhouette
	c.box_t(Vector3i(-19, 50, -3), Vector3i(19, 53, 0), false, tim_g)
	c.box_g(Vector3i(-15, 50, -4), Vector3i(-13, 53, 1), iron_g, 0)
	c.box_g(Vector3i(13, 50, -4), Vector3i(15, 53, 1), iron_g, 0)
	# 45-degree timber knee braces (6-connected via line6, starting above y=42 so head clearance stays >= 32!)
	c.line6(Vector3i(-13, 42, -2), Vector3i(-6, 50, -2), tim_g, 0, 1)
	c.line6(Vector3i(13, 42, -2), Vector3i(6, 50, -2), tim_g, 0, 1)

	# Iron noose ring on crossbeam at (0, 49, -1) + short coiled rope stub above H1 (>= y+44, >= 32 above deck!)
	c.box_g(Vector3i(-1, 49, -2), Vector3i(1, 50, 0), iron_g, 1)
	for y in range(44, 49):
		c.put_g(0, y, -1, rope_g, y % 2)

	# Roadside lantern mounted high on right front post (lx=20, lz=16, arm outward -> never over steps!)
	c.box_t(Vector3i(20, 12, 16), Vector3i(21, 48, 17), true, tim_g)
	c.box_g(Vector3i(20, 47, 17), Vector3i(24, 47, 17), iron_g, 0)
	c.box_g(Vector3i(23, 44, 16), Vector3i(25, 46, 18), iron_g, 0)
	c.put_g(24, 45, 17, lamp_g, 0)

	c.anchors[&"lamp"] = c.lp(24, 45, 17)
	c.anchors[&"drop_zone"] = c.lp(0, 12, -1)
	c.anchors[&"beam_hook"] = c.lp(0, 49, -1)
	c.use_points.append(c.lp(0, 12, 8))
	c.use_points.append(c.lp(0, 0, 32))
	return c.result(&"gallows")


# ===================================================================== 2. gibbet

## Crossroads gibbet: stone-packed post, braced jib arm, iron chain & iron-bar cage (STYLE §7.2).
static func gibbet(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var tim_g := c.grp(&"timber", [&"doak", &"oak", &"dtimber"])
	var st_g := c.grp(&"stone", [&"cobble", &"ashlar", &"dstone"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var plk_g := c.grp(&"plank", [&"dplank", &"plank"])

	# Stone-wedged cairn base around main post & beneath cage drop footprint (keeps walkers outside cage zone)
	for lz in range(-7, 8):
		for lx in range(-12, 23):
			var d_post := Vector2(lx + 6, lz).length()
			var d_cage := Vector2(lx - 14, lz).length()
			if d_post <= 6.2 or d_cage <= 6.5:
				var h := 4 if d_post <= 4.0 else (2 if (d_post <= 5.5 or d_cage <= 4.5) else 1)
				for y in range(-1, h):
					c.put_g(lx, y, lz, st_g, -1)

	# Heavy vertical oak gibbet mast (lx=-8..-5, lz=-2..1, y=-1..58)
	c.box_t(Vector3i(-8, -1, -2), Vector3i(-5, 58, 1), true, tim_g)
	# Iron collar bands on mast
	for by: int in [14, 34, 52]:
		c.box_g(Vector3i(-8, by, -2), Vector3i(-5, by + 1, 1), iron_g, 0)
	# Cantilever jib arm projecting +X to lx=17 at y=54..57
	c.box_t(Vector3i(-10, 54, -2), Vector3i(17, 57, 1), false, tim_g)
	c.box_g(Vector3i(14, 53, -2), Vector3i(16, 57, 1), iron_g, 1)
	# Diagonal oak strut from mast to jib arm (6-connected)
	c.line6(Vector3i(-5, 38, -1), Vector3i(8, 54, -1), tim_g, 0, 1)

	# Iron chain hanging from (14, 53, 0) down to cage crown (14, 41, 0)
	for y in range(41, 54):
		c.put_g(14, y, 0, iron_g, y % 2)
		if y % 3 == 0:
			c.put_g(14, y, -1, iron_g, 0)

	# Iron-bar gibbet cage (y=20..40, center lx=14, lz=0, radius 4.5) — 100% 6-connected!
	var cx := 14
	var cz := 0
	var cy0 := 20
	var cy1 := 40
	for y in range(cy0, cy1 + 1):
		for dz in range(-5, 6):
			for dx in range(-5, 6):
				var r2 := dx * dx + dz * dz
				if y == cy0 or y == cy1:
					if r2 <= 20:
						c.put_g(cx + dx, y, cz + dz, iron_g, 1 if r2 < 14 else 0)
				else:
					var ring := r2 >= 16 and r2 <= 23
					var hoop := y == cy0 + 7 or y == cy0 + 14
					var bar := (dx == 0 and absi(dz) >= 4) or (dz == 0 and absi(dx) >= 4) or (absi(dx) == 3 and absi(dz) == 3)
					if ring and (hoop or bar):
						c.put_g(cx + dx, y, cz + dz, iron_g, 0)
	# Connect top crown ring strictly to chain at (cx, cy1, cz)
	c.box_g(Vector3i(cx - 1, cy1, cz - 1), Vector3i(cx + 1, cy1 + 1, cz + 1), iron_g, 1)

	# Warning placard nailed to front (+Z) of gibbet mast (asymmetric front-facing feature!)
	c.box_g(Vector3i(-11, 18, 2), Vector3i(-2, 26, 2), plk_g, 1)
	c.box_g(Vector3i(-10, 20, 3), Vector3i(-3, 24, 3), c.grp(&"canvas", [&"linen", &"canvas"]), 0)
	c.put_g(-9, 23, 3, c.grp(&"dark", [&"dark"]), 0)
	c.put_g(-6, 22, 3, c.grp(&"dark", [&"dark"]), 0)
	c.put_g(-4, 21, 3, c.grp(&"rpaint", [&"rug", &"rpaint"]), 0)

	c.anchors[&"cage_center"] = c.lp(cx, cy0 + 1, cz)
	c.anchors[&"under_cage"] = c.lp(cx, 2, cz)
	c.use_points.append(c.lp(-6, 0, 10))
	return c.result(&"gibbet")


# ===================================================================== 3. stocks

## Village wooden stocks (with bench) + standing pillory post on timber-curbed cobble pad.
static func stocks(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var tim_g := c.grp(&"timber", [&"oak", &"doak", &"wood"])
	var plk_g := c.grp(&"plank", [&"plank", &"dplank"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var st_g := c.grp(&"cobble", [&"cobble", &"ashlar", &"stone"])

	# Low flush cobble base (y=-1..0)
	c.box_g(Vector3i(-14, -1, -8), Vector3i(14, 0, 8), st_g, -1)

	# Left: Seated Stocks (lx=-12..0, lz=2..4) with twin posts, split hinged yoke & ankle holes
	c.box_t(Vector3i(-12, 0, 2), Vector3i(-11, 13, 3), true, tim_g)
	c.box_t(Vector3i(-1, 0, 2), Vector3i(0, 13, 3), true, tim_g)
	for lx in range(-10, -1):
		for y in range(4, 12):
			var hole := (y == 7 or y == 8) and (lx == -8 or lx == -7 or lx == -4 or lx == -3)
			if not hole:
				c.put_g(lx, y, 2, plk_g, 0 if y == 8 else 1)
				c.put_g(lx, y, 3, plk_g, 0 if y == 8 else 1)
	# Iron hinge left & padlock right on front (+Z) face
	c.box_g(Vector3i(-12, 7, 4), Vector3i(-11, 9, 4), iron_g, 0)
	c.box_g(Vector3i(-1, 7, 4), Vector3i(0, 9, 4), iron_g, 1)
	# Prisoner bench behind stocks (lz=-5..-2)
	c.box_t(Vector3i(-11, 0, -5), Vector3i(-10, 6, -3), true, tim_g)
	c.box_t(Vector3i(-2, 0, -5), Vector3i(-1, 6, -3), true, tim_g)
	c.box_g(Vector3i(-12, 7, -6), Vector3i(0, 7, -2), plk_g, -1)

	# Right: Standing Pillory (lx=6..12, lz=-1..1) with vertical post & high neck/wrist yoke (y=16..21)
	c.box_t(Vector3i(8, 0, -1), Vector3i(10, 22, 1), true, tim_g)
	for lx in range(4, 15):
		for y in range(16, 21):
			var hole := (y == 18) and (lx == 6 or lx == 9 or lx == 12)
			if not hole:
				c.put_g(lx, y, 0, plk_g, 1)
				c.put_g(lx, y, 1, plk_g, 0)
	c.put_g(4, 18, 2, iron_g, 1)
	c.put_g(14, 18, 2, iron_g, 0)

	c.use_points.append(c.lp(-6, 1, 10))
	return c.result(&"stocks")


# ===================================================================== 4. notice_board

## Hooded civic proclamation / wanted-poster board with parchment sheets & wax seals.
static func notice_board(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var tim_g := c.grp(&"timber", [&"oak", &"dtimber", &"wood"])
	var plk_g := c.grp(&"plank", [&"dplank", &"plank"])
	var roof_g := c.grp(&"roof", [&"shingle", &"slate", &"straw"])
	var pap_g := c.grp(&"linen", [&"linen", &"canvas"])
	var seal_g := c.grp(&"rpaint", [&"rug", &"rpaint"])
	var dark_g := c.grp(&"dark", [&"dark"])
	var iron_g := c.grp(&"iron", [&"iron"])

	# Grounded twin posts (lx=-11..-10, lx=10..11) + cross sill
	c.box_t(Vector3i(-11, -1, -1), Vector3i(-10, 32, 1), true, tim_g)
	c.box_t(Vector3i(10, -1, -1), Vector3i(11, 32, 1), true, tim_g)
	c.box_t(Vector3i(-11, 9, -1), Vector3i(11, 11, 1), false, tim_g)
	c.box_t(Vector3i(-11, 28, -1), Vector3i(11, 30, 1), false, tim_g)
	# Plank board panel (y=12..27)
	c.box_g(Vector3i(-9, 12, 0), Vector3i(9, 27, 0), plk_g, 1)
	# 3 pinned notices facing +Z (asymmetric layout)
	var notices := [Vector3i(-8, 18, 1), Vector3i(-1, 16, 1), Vector3i(5, 20, 1)]
	for ni in notices.size():
		var np: Vector3i = notices[ni]
		var nw := 4 if ni == 1 else 3
		var nh := 7 if ni == 1 else 5
		c.box_g(np, np + Vector3i(nw, nh, 0), pap_g, 0)
		c.put_g(np.x + nw / 2, np.y + nh - 1, 1, seal_g, 0)
		c.put_g(np.x + 1, np.y + 2, 1, dark_g, 0)
		c.put_g(np.x + nw - 1, np.y + 3, 1, dark_g, 0)
	# Pitched wooden hood roof (y=31..36, solid 6-connected gable courses, zero poking metal!)
	for step in 5:
		var y := 31 + step
		var d := 4 - step
		for lx in range(-13, 14):
			c.put_g(lx, y, -d, roof_g, step % 2)
			c.put_g(lx, y, d, roof_g, step % 2)
			if d > 0:
				c.put_g(lx, y, -d + 1, tim_g, 1)
				c.put_g(lx, y, d - 1, tim_g, 1)
	for lx in range(-13, 14):
		c.put_g(lx, 36, 0, tim_g, 0)
	# Iron brackets under eaves
	c.box_g(Vector3i(-10, 29, 1), Vector3i(-10, 30, 2), iron_g, 0)
	c.box_g(Vector3i(10, 29, 1), Vector3i(10, 30, 2), iron_g, 0)

	c.use_points.append(c.lp(0, 0, 8))
	return c.result(&"notice_board")


# ===================================================================== 5. crenel

## Fortified stone crenellation parapet module with merlons, arrow embrasure & corbel trim.
static func crenel(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"stone", [&"ashlar", &"cstone", &"dstone"])
	var half_w: int = maxi(2, _safe_int(opts.get("half_w", 16), 16))
	var wall_h: int = maxi(4, _safe_int(opts.get("height", 14), 14))
	var merlon_h: int = maxi(2, _safe_int(opts.get("merlon_h", 8), 8))

	# Base wall with front corbel lip (+Z)
	c.box_stone(Vector3i(-half_w, -1, -2), Vector3i(half_w, wall_h, 2), st_g)
	for lx in range(-half_w, half_w + 1):
		if posmod(lx + half_w, 6) <= 2:
			c.box_stone(Vector3i(lx, wall_h - 3, 3), Vector3i(lx, wall_h, 3), st_g)
	# Alternating merlons & embrasures
	for lx in range(-half_w, half_w + 1):
		var u := posmod(lx + half_w, 12)
		if u < 7:
			c.box_stone(Vector3i(lx, wall_h + 1, -2), Vector3i(lx, wall_h + merlon_h, 2), st_g)
			# Coping cap stone overhanging +Z by 1
			c.box_g(Vector3i(lx, wall_h + merlon_h + 1, -2), Vector3i(lx, wall_h + merlon_h + 1, 3), st_g, 3)
			# Center arrow slit carved into merlon
			if u == 3:
				for y in range(wall_h + 2, wall_h + merlon_h - 1):
					c.clear(lx, y, 2)
					c.clear(lx, y, 1)
		else:
			# Embrasure sill coping
			c.box_g(Vector3i(lx, wall_h + 1, -2), Vector3i(lx, wall_h + 1, 3), st_g, 3)

	c.use_points.append(c.lp(0, 0, -6))
	return c.result(&"crenel")


# ===================================================================== 6. beacon_cage

## Iron signal fire-beacon brazier cage on stone plinth with glowing embers & FIRE light anchor.
static func beacon_cage(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"stone", [&"ashlar", &"dstone", &"stone"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var char_g := c.grp(&"char", [&"char", &"dark"])
	var emb_g := c.grp(&"ember", [&"hot", &"ember", &"lamp"])

	# Grounded octagonal stone base (y=-1..6) with front step accent (+Z)
	for y in range(-1, 7):
		for lz in range(-5, 6):
			for lx in range(-5, 6):
				if absi(lx) + absi(lz) <= 7:
					c.put_stone(lx, y, lz, st_g)
	c.box_stone(Vector3i(-3, -1, 5), Vector3i(3, 2, 7), st_g)
	# Four wrought-iron legs rising from base corners to basket rim
	for sx: int in [-3, 3]:
		for sz: int in [-3, 3]:
			c.line6(Vector3i(sx, 7, sz), Vector3i(sx + signi(sx), 14, sz + signi(sz)), iron_g, 0, 0)
	# Flared iron cage basket (y=13..22, 6-connected flare collar at y=17!)
	for y in range(13, 23):
		var rad := 4 if y < 17 else 5
		for lz in range(-rad, rad + 1):
			for lx in range(-rad, rad + 1):
				var edge := absi(lx) == rad or absi(lz) == rad
				var collar := y == 17 and (absi(lx) >= 4 or absi(lz) >= 4)
				if y == 13 and absi(lx) <= rad and absi(lz) <= rad:
					c.put_g(lx, y, lz, iron_g, 0)
				elif collar or (edge and (y == 14 or y == 18 or y == 22 or (lx + lz) % 2 == 0)):
					c.put_g(lx, y, lz, iron_g, 1 if y == 22 else 0)
	# Glowing timber & coal core inside basket (y=14..21)
	for y in range(14, 21):
		var cr := 3 if y < 18 else 2
		for lz in range(-cr, cr + 1):
			for lx in range(-cr, cr + 1):
				if absi(lx) + absi(lz) <= cr + 1:
					var hot := y >= 18 or VoxelVolume.hash3(lx + c.seed_val, y, lz) > 0.52
					c.put_g(lx, y, lz, emb_g if hot else char_g, 0 if y >= 19 else 1)

	c.anchors[&"light"] = {pos = c.lp(0, 23, 0), kind = &"FIRE"}
	c.use_points.append(c.lp(0, 0, 10))
	return c.result(&"beacon_cage")


# ===================================================================== 7. palisade_wall

## Pointed-log defensive palisade wall segment with rear horizontal stringers & buttress struts.
static func palisade_wall(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var bark_g := c.grp(&"bark", [&"pinebark", &"bark", &"oak"])
	var tim_g := c.grp(&"timber", [&"oak", &"dtimber", &"wood"])
	var rope_g := c.grp(&"rope", [&"rope", &"iron"])
	var half_w: int = maxi(2, _safe_int(opts.get("half_w", 20), 20))
	var base_h: int = maxi(12, _safe_int(opts.get("height", 34), 34))
	var stake_mode: bool = bool(opts.get("stake_mode", false))

	# Vertical log stakes (4-vox pitch, tapered pointed tips facing sky)
	var x := -half_w
	var idx := 0
	while x <= half_w:
		var jitter := int(VoxelVolume.hash3(x + c.seed_val, 3, idx) * 6.0) - 2
		var h := base_h + jitter
		var lw := 2 if stake_mode else 3
		for dx in lw:
			var lx := x + dx
			if lx > half_w:
				break
			var tip_cut := 0 if (dx == lw / 2) else 3
			for lz in range(-1, 2):
				var z_cut := 0 if lz == 0 else 2
				for y in range(-1, h - tip_cut - z_cut):
					c.put_g(lx, y, lz, bark_g if (lz != 0 or dx == 0) else tim_g, -1)
		x += lw + (1 if stake_mode else 0)
		idx += 1

	# Rear horizontal ledger beams (-Z side -> clearly asymmetric!) + lashing ties
	for ly: int in [10, base_h - 10]:
		c.box_t(Vector3i(-half_w, ly, -3), Vector3i(half_w, ly + 2, -2), false, tim_g)
		for lx in range(-half_w + 4, half_w, 12):
			c.box_g(Vector3i(lx, ly, -3), Vector3i(lx + 1, ly + 2, 2), rope_g, 0)

	# Grounded rear diagonal timber buttresses every 16 vox
	for lx in range(-half_w + 6, half_w - 4, 16):
		c.line6(Vector3i(lx, -1, -10), Vector3i(lx, base_h - 10, -3), tim_g, 1, 1)
		c.box_t(Vector3i(lx - 1, -1, -11), Vector3i(lx + 1, 2, -9), true, tim_g)

	c.use_points.append(c.lp(0, 0, -14))
	return c.result(&"palisade_wall")


# ===================================================================== 8. rampart

## Earthwork fortified turf bank + outer dry ditch + timber fascine revetment + walkable crest.
static func rampart(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var top_g := c.grp(&"ground", [&"grass", &"moss", &"dirt"])
	var sub_g := c.grp(&"sub", [&"dirt", &"ddirt"])
	var tim_g := c.grp(&"timber", [&"oak", &"bark", &"dtimber"])
	var half_w: int = maxi(2, _safe_int(opts.get("half_w", 22), 22))
	var bank_h: int = maxi(8, _safe_int(opts.get("height", 16), 16))

	# Cross-section along Z:
	#   lz = -24..-9 : gentle stepped rear ramp climbing 0 -> bank_h (rise <= 4 per 5 vox -> walkable!)
	#   lz = -8..+4  : flat walkable parapet crest at y = bank_h - 1 (stand y = bank_h)
	#   lz = +5..+8  : outer turf/timber breastwork parapet (y = bank_h .. bank_h + 9)
	#   lz = +9..+12 : steep revetted outer talus down to ground
	#   lz = +13..+22: dry outer ditch recessed to y = -5
	for lx in range(-half_w, half_w + 1):
		# Rear stepped slope (3 protruding treads of rise 4, going 5: 0 -> 4 -> 8 -> 12 -> 16)
		for lz in range(-23, -8):
			var dist_back := -9 - lz  # 0..14
			var step_h := bank_h - 1 - (dist_back / 5 + 1) * 4
			if step_h >= 0:
				for y in range(-1, step_h + 1):
					c.put_g(lx, y, lz, top_g if y == step_h else sub_g, -1)
				# Timber step risers for crisp visual readability
				if posmod(dist_back, 5) == 0:
					c.put_g(lx, step_h, lz, tim_g, 1)
		# Flat walkable sentry crest (lz=-8..4, solid top at bank_h-1)
		for lz in range(-8, 5):
			for y in range(-1, bank_h):
				c.put_g(lx, y, lz, c.grp(&"path", [&"path", &"dirt"]) if y == bank_h - 1 else sub_g, -1)
		# Outer breastwork + timber log revetment face (lz=5..8)
		for lz in range(5, 9):
			var bh := bank_h + 8 if lz <= 7 else bank_h + 4
			for y in range(-1, bh):
				if lz == 8:
					c.put_g(lx, y, lz, tim_g if posmod(y, 3) != 0 else c.grp(&"bark", [&"bark", &"oak"]), -1)
				else:
					c.put_g(lx, y, lz, top_g if y == bh - 1 else sub_g, -1)
		# Sharpened forward-angled stakes along outer talus (lz=9..12, every 6 vox)
		if posmod(lx + half_w, 6) == 2:
			c.line6(Vector3i(lx, bank_h - 6, 8), Vector3i(lx, bank_h - 2, 13), tim_g, 0, 0)
		# Outer talus foot (lz=9..11)
		for lz in range(9, 12):
			var th := maxi(0, bank_h - 6 - (lz - 8) * 3)
			for y in range(-1, th):
				c.put_g(lx, y, lz, top_g if y == th - 1 else sub_g, -1)
		# Dry defensive ditch (lz=13..21, cleared y=-4..2)
		for lz in range(13, 22):
			for y in range(-4, 2):
				c.clear(lx, y, lz)
			c.put_g(lx, -5, lz, sub_g, 0)

	c.anchors[&"crest"] = c.lp(0, bank_h, -2)
	c.use_points.append(c.lp(0, bank_h, -2))
	return c.result(&"rampart")


# ===================================================================== 9. lychgate

## Covered churchyard timber-and-stone lychgate (clear portal 20 wide x 36 tall -> H1/D1 guaranteed!).
static func lychgate(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"stone", [&"ashlar", &"cobble", &"stone"])
	var tim_g := c.grp(&"timber", [&"oak", &"doak", &"dtimber"])
	var roof_g := c.grp(&"roof", [&"shingle", &"slate", &"straw"])
	var iron_g := c.grp(&"iron", [&"iron"])
	var lamp_g := c.grp(&"lamp", [&"lamp"])

	# Low stone flank walls (lx=-16..-11 & lx=11..16, lz=-7..7, y=-1..12) leaving 21-vox clear central aisle (-10..10)!
	c.box_stone(Vector3i(-16, -1, -7), Vector3i(-11, 12, 7), st_g)
	c.box_stone(Vector3i(11, -1, -7), Vector3i(16, 12, 7), st_g)
	# Heavy corner timber posts rising from flank walls to wall plate y=38
	for sx: int in [-12, 11]:
		for sz: int in [-6, 5]:
			c.box_t(Vector3i(sx, 12, sz), Vector3i(sx + 1, 38, sz + 1), true, tim_g)
	# High tie beams & eaves plates at y=36..38 (clear opening below = 36 vox -> >= 32!)
	c.box_t(Vector3i(-15, 36, -6), Vector3i(15, 38, -5), false, tim_g)
	c.box_t(Vector3i(-15, 36, 5), Vector3i(15, 38, 6), false, tim_g)
	c.box_t(Vector3i(-12, 36, -6), Vector3i(-11, 38, 6), false, tim_g)
	c.box_t(Vector3i(11, 36, -6), Vector3i(12, 38, 6), false, tim_g)
	# Corner knee braces high up (y=32..36, lx=±9..±11 -> central 16-vox passage untouched!)
	c.line6(Vector3i(-11, 32, 5), Vector3i(-8, 36, 5), tim_g, 0, 0)
	c.line6(Vector3i(11, 32, 5), Vector3i(8, 36, 5), tim_g, 0, 0)
	c.line6(Vector3i(-11, 32, -5), Vector3i(-8, 36, -5), tim_g, 0, 0)
	c.line6(Vector3i(11, 32, -5), Vector3i(8, 36, -5), tim_g, 0, 0)
	# Pitched gable roof (ridge along X, slopes along Z, y=38..52)
	for step in 12:
		var y := 38 + step
		var half_z := 11 - step
		if half_z < 0:
			break
		for lx in range(-18, 19):
			c.put_g(lx, y, -half_z, roof_g, step % 2)
			c.put_g(lx, y, half_z, roof_g, step % 2)
			if half_z > 0:
				c.put_g(lx, y - 1, -half_z, tim_g, 1)
				c.put_g(lx, y - 1, half_z, tim_g, 1)
	# Gable infill triangles on ±X ends & timber ridge crest + stone cross finial facing +Z
	for step in 11:
		var y := 39 + step
		var half_z := 10 - step
		for lz in range(-half_z, half_z + 1):
			c.put_g(-12, y, lz, tim_g, 1)
			c.put_g(12, y, lz, tim_g, 1)
	for lx in range(-18, 19):
		c.put_g(lx, 50, 0, tim_g, 0)
	# Small cross finial on front gable crest (+Z asymmetry)
	c.box_g(Vector3i(0, 50, 1), Vector3i(0, 56, 1), iron_g, 0)
	c.box_g(Vector3i(-2, 54, 1), Vector3i(2, 54, 1), iron_g, 0)
	# Warm lantern hung on front beam at y=33..35 (bottom y=33 >= 32 H4!)
	c.put_g(0, 35, 6, iron_g, 0)
	c.box_g(Vector3i(-1, 33, 6), Vector3i(1, 34, 7), iron_g, 0)
	c.put_g(0, 33, 7, lamp_g, 0)

	c.anchors[&"lamp"] = c.lp(0, 33, 7)
	c.use_points.append(c.lp(0, 0, 10))
	return c.result(&"lychgate")


# ===================================================================== 10. grave_rows

## Churchyard headstone row: varied weathered stone markers, mossy curbed mounds & candle bowl.
static func grave_rows(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"cstone", [&"cstone", &"ashlar", &"stone"])
	var moss_g := c.grp(&"moss", [&"moss", &"grass"])
	var dirt_g := c.grp(&"sub", [&"dirt", &"soil"])
	var count: int = clampi(_safe_int(opts.get("count", 3), 3), 1, 5)
	var spacing: int = maxi(6, _safe_int(opts.get("spacing", 14), 14))
	var start_x := -((count - 1) * spacing) / 2

	for i in count:
		var gx := start_x + i * spacing
		var kind := posmod(c.seed_val + i * 3, 3)
		# Curbed grave plot extending +Z in front of headstone (lz=0..12)
		for lz in range(-1, 13):
			for lx in range(gx - 4, gx + 5):
				var rim := lx == gx - 4 or lx == gx + 4 or lz == -1 or lz == 12
				if rim:
					c.put_g(lx, 0, lz, st_g, 1 if (lx + lz) % 3 == 0 else 0)
					c.put_g(lx, -1, lz, st_g, 0)
				else:
					var mound := (lz >= 2 and lz <= 10 and absi(lx - gx) <= 2)
					c.put_g(lx, 0, lz, moss_g if (kind != 2) else dirt_g, -1)
					if mound:
						c.put_g(lx, 1, lz, moss_g if kind == 0 else dirt_g, -1)
		# Headstone at lz=-1..-2 rising y=0..14
		if kind == 0:
			# Rounded arch tablet
			for y in range(0, 14):
				var hw := 3 if y < 11 else (2 if y < 13 else 1)
				for dx in range(-hw, hw + 1):
					c.put_g(gx + dx, y, -1, st_g, 2 if y == 13 else 0)
					c.put_g(gx + dx, y, -2, st_g, 1)
		elif kind == 1:
			# Carved stone cross
			c.box_g(Vector3i(gx - 3, 0, -2), Vector3i(gx + 3, 2, 0), st_g, 1)
			c.box_g(Vector3i(gx - 1, 3, -2), Vector3i(gx + 1, 16, -1), st_g, 0)
			c.box_g(Vector3i(gx - 4, 11, -2), Vector3i(gx + 4, 13, -1), st_g, 2)
		else:
			# Tall Gothic pointed stele
			for y in range(0, 16):
				var hw := 3 if y < 10 else (2 if y < 13 else (1 if y < 15 else 0))
				for dx in range(-hw, hw + 1):
					c.put_g(gx + dx, y, -1, st_g, 0 if dx == 0 else 1)
					c.put_g(gx + dx, y, -2, st_g, 1)

	c.anchors[&"shrine"] = c.lp(0, 0, 16)
	c.use_points.append(c.lp(0, 0, 16))
	return c.result(&"grave_rows")


# ===================================================================== 11. sarcophagus

## Carved stone crypt sarcophagus with moulded plinth, carved effigy lid (or slid-ajar bones + gold).
static func sarcophagus(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"cstone", [&"cstone", &"ashlar", &"dstone"])
	var bone_g := c.grp(&"bone", [&"bone", &"linen"])
	var gold_g := c.grp(&"gold", [&"gold", &"brass"])
	var rag_g := c.grp(&"rag", [&"rag", &"canvas"])
	var lid_ajar: bool = bool(opts.get("lid_ajar", true))

	# Stepped plinth (lx=-11..11, lz=-6..6, y=-1..1)
	c.box_g(Vector3i(-11, -1, -6), Vector3i(11, 1, 6), st_g, 1)
	# Hollow carved stone tomb chest (lx=-10..10, lz=-5..5, y=2..9)
	for y in range(2, 10):
		for lz in range(-5, 6):
			for lx in range(-10, 11):
				var shell := lx == -10 or lx == 10 or lz == -5 or lz == 5 or y == 2
				var band := y == 3 or y == 8
				if shell:
					c.put_g(lx, y, lz, st_g, 2 if band else 0)
	if lid_ajar:
		# Bones & tattered shroud + glinting ring resting on interior floor y=3
		c.box_g(Vector3i(-7, 3, -2), Vector3i(5, 3, 2), rag_g, 0)
		c.box_g(Vector3i(-5, 4, -1), Vector3i(4, 4, 0), bone_g, 0)
		c.box_g(Vector3i(-8, 4, -1), Vector3i(-6, 5, 1), bone_g, 1)  # skull at west end
		c.put_g(1, 4, 2, gold_g, 1)
		# Heavy stone lid shifted +X/+Z resting solidly across east/south chest walls (100% 6-connected!)
		c.box_g(Vector3i(-2, 10, -3), Vector3i(12, 11, 6), st_g, 2)
		c.box_g(Vector3i(0, 12, -1), Vector3i(9, 12, 3), st_g, 0)
	else:
		# Closed stone lid with carved knight/saint effigy (head at -X)
		c.box_g(Vector3i(-11, 10, -6), Vector3i(11, 11, 6), st_g, 2)
		c.box_g(Vector3i(-6, 12, -2), Vector3i(7, 12, 2), st_g, 0)
		c.box_g(Vector3i(-8, 12, -1), Vector3i(-6, 13, 1), st_g, 2)

	c.use_points.append(c.lp(0, 0, 10))
	return c.result(&"sarcophagus")


# ===================================================================== 12. skull_grid

## STYLE_RULES C6 architectural ossuary bone-masonry wall: 6x6 skull grid & long-bone courses in stone frame.
static func skull_grid(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"cstone", [&"cstone", &"dstone", &"ashlar"])
	var bone_g := c.grp(&"bone", [&"bone", &"linen"])
	var dark_g := c.grp(&"dark", [&"dark"])
	var half_w: int = maxi(4, _safe_int(opts.get("half_w", 15), 15))
	var height: int = maxi(10, _safe_int(opts.get("height", 30), 30))

	# Stone surround plinth, side piers, backing wall (lz=-2) & cornice lintel
	c.box_stone(Vector3i(-half_w - 2, -1, -2), Vector3i(half_w + 2, 2, 1), st_g)
	c.box_stone(Vector3i(-half_w - 2, 0, -2), Vector3i(-half_w, height + 2, 1), st_g)
	c.box_stone(Vector3i(half_w, 0, -2), Vector3i(half_w + 2, height + 2, 1), st_g)
	c.box_stone(Vector3i(-half_w - 2, height + 1, -2), Vector3i(half_w + 2, height + 3, 2), st_g)
	c.box_g(Vector3i(-half_w + 1, 3, -2), Vector3i(half_w - 1, height, -1), dark_g, 0)

	# 6x6 skull & long-bone architectural grid on front (+Z) face (lz=0)
	for y in range(3, height + 1):
		var vy := y - 3
		var v := posmod(vy, 6)
		var bone_course := posmod(vy / 6, 3) == 2
		for lx in range(-half_w + 1, half_w):
			var u := posmod(lx + half_w, 6)
			if bone_course:
				if v == 0 or v == 5:
					c.put_g(lx, y, 0, dark_g, 0)
				else:
					c.put_g(lx, y, 0, bone_g, 0 if u == 0 else 1)
			else:
				var socket := (v == 2 or v == 3) and (u == 1 or u == 4)
				var gap := v == 0 or u == 0 or (v == 5 and u != 2 and u != 3)
				if socket or gap:
					c.put_g(lx, y, 0, dark_g, 0)
				else:
					var sh := int(VoxelVolume.hash3((lx + half_w) / 6, vy / 6, 8) * 1.99)
					c.put_g(lx, y, 0, bone_g, sh)

	c.use_points.append(c.lp(0, 0, 8))
	return c.result(&"skull_grid")


# ===================================================================== 13. bone_fence

## Crooked woodland witch's twig-and-bone boundary fence with skull-topped corner stakes.
static func bone_fence(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var bark_g := c.grp(&"bark", [&"bark", &"doak", &"oak"])
	var bone_g := c.grp(&"bone", [&"bone", &"linen"])
	var dark_g := c.grp(&"dark", [&"dark"])
	var herb_g := c.grp(&"herb", [&"herb", &"moss"])
	var half_w: int = maxi(4, _safe_int(opts.get("half_w", 18), 18))
	var fence_h: int = maxi(8, _safe_int(opts.get("height", 16), 16))

	var prev_x := -half_w
	var idx := 0
	for lx in range(-half_w, half_w + 1, 9):
		var h := fence_h + (2 if idx % 2 == 0 else -1)
		c.box_g(Vector3i(lx, -1, 0), Vector3i(lx + 1, h, 0), bark_g, idx % 2)
		# Skull or bone fork crowning alternating posts (facing +Z)
		if idx % 2 == 0:
			c.box_g(Vector3i(lx - 1, h + 1, -1), Vector3i(lx + 1, h + 3, 1), bone_g, 1)
			c.put_g(lx - 1, h + 2, 1, dark_g, 0)
			c.put_g(lx + 1, h + 2, 1, dark_g, 0)
		else:
			c.line6(Vector3i(lx, h, 0), Vector3i(lx - 2, h + 3, 0), bone_g, 0, 0)
			c.line6(Vector3i(lx + 1, h, 0), Vector3i(lx + 3, h + 3, 0), bone_g, 0, 0)
		# Horizontal crooked rails + hung herb charm facing +Z
		if idx > 0:
			c.line6(Vector3i(prev_x, 6, 0), Vector3i(lx, 7, 0), bark_g, 1, 0)
			c.line6(Vector3i(prev_x, 12, 0), Vector3i(lx, 11, 0), bone_g, 0, 0)
			var mx := (prev_x + lx) / 2
			c.box_g(Vector3i(mx, 11, 0), Vector3i(mx, 12, 0), bone_g, 0)
			c.box_g(Vector3i(mx, 9, 1), Vector3i(mx, 12, 1), herb_g, 0)
		prev_x = lx
		idx += 1

	c.use_points.append(c.lp(0, 0, 8))
	return c.result(&"bone_fence")


# ===================================================================== 14. alchemy_bench

## Witch's laboratory alchemy workbench with brass alembic retort, glowing elixir, herbs & skull candle.
static func alchemy_bench(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var tim_g := c.grp(&"timber", [&"doak", &"oak", &"dtimber"])
	var plk_g := c.grp(&"plank", [&"dplank", &"plank"])
	var brass_g := c.grp(&"brass", [&"brass", &"gold"])
	var pot_g := c.grp(&"potion", [&"potion", &"rpaint"])
	var glow_g := c.grp(&"fungus", [&"fungus", &"lamp"])
	var bone_g := c.grp(&"bone", [&"bone", &"linen"])
	var emb_g := c.grp(&"ember", [&"ember", &"lamp"])
	var herb_g := c.grp(&"herb", [&"herb", &"moss"])

	# Heavy bench frame & top (lx=-10..10, lz=-4..4, y=0..11)
	for sx: int in [-10, 9]:
		for sz: int in [-4, 3]:
			c.box_t(Vector3i(sx, 0, sz), Vector3i(sx + 1, 10, sz + 1), true, tim_g)
	c.box_g(Vector3i(-10, 10, -4), Vector3i(10, 11, 4), plk_g, -1)
	c.box_g(Vector3i(-9, 3, -3), Vector3i(9, 3, 3), tim_g, 1)  # lower shelf
	# Back riser shelf (lz=-4..-2, y=12..23)
	c.box_t(Vector3i(-10, 12, -4), Vector3i(-9, 23, -3), true, tim_g)
	c.box_t(Vector3i(9, 12, -4), Vector3i(10, 23, -3), true, tim_g)
	c.box_g(Vector3i(-10, 18, -4), Vector3i(10, 18, -2), plk_g, 1)
	c.box_g(Vector3i(-10, 23, -4), Vector3i(10, 23, -2), tim_g, 0)

	# Left: Brass alembic retort over small spirit burner (lx=-6..-1, y=12..19)
	c.box_g(Vector3i(-6, 12, -1), Vector3i(-4, 13, 1), c.grp(&"iron", [&"iron"]), 0)
	c.put_g(-5, 13, 0, emb_g, 0)
	c.box_g(Vector3i(-6, 14, -1), Vector3i(-4, 16, 1), brass_g, 1)
	c.line6(Vector3i(-5, 17, 0), Vector3i(-1, 15, 1), brass_g, 0, 0)
	c.box_g(Vector3i(-1, 12, 0), Vector3i(0, 14, 1), glow_g, 0)  # glowing collected elixir flask!

	# Center-right: Potion vials, herb mortar & skull candle (STYLE C2 whimsy!)
	c.box_g(Vector3i(3, 12, 0), Vector3i(4, 14, 1), pot_g, 0)
	c.box_g(Vector3i(6, 12, -1), Vector3i(8, 14, 1), bone_g, 1)  # skull candle holder
	c.put_g(7, 15, 0, c.grp(&"linen", [&"linen", &"canvas"]), 0)
	c.put_g(7, 16, 0, emb_g, 0)
	# Upper shelf bottles & herbs
	c.box_g(Vector3i(-7, 19, -3), Vector3i(-6, 21, -2), pot_g, 1)
	c.box_g(Vector3i(-3, 19, -3), Vector3i(-2, 21, -2), herb_g, 0)
	c.box_g(Vector3i(2, 19, -3), Vector3i(3, 21, -2), pot_g, 0)
	c.box_g(Vector3i(6, 19, -3), Vector3i(7, 21, -2), herb_g, 1)

	c.anchors[&"light"] = {pos = c.lp(0, 18, 2), kind = &"FUNGUS"}
	c.use_points.append(c.lp(0, 0, 9))
	return c.result(&"alchemy_bench")


# ===================================================================== 15. altar_stone

## Carved dark stone ritual altar with stepped plinth, runic tablet, matte runner & candelabra.
static func altar_stone(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"cstone", [&"cstone", &"dstone", &"ashlar"])
	var rug_g := c.grp(&"rug", [&"rug", &"rpaint"])
	var brass_g := c.grp(&"brass", [&"brass", &"gold"])
	var chalk_g := c.grp(&"chalk", [&"chalk", &"linen"])
	var emb_g := c.grp(&"ember", [&"ember", &"lamp"])

	# Stepped dais plinth (y=0..2, stepable <= 4!)
	c.box_g(Vector3i(-12, -1, -7), Vector3i(12, 2, 7), st_g, 1)
	# Monolithic carved stone altar block (lx=-10..10, lz=-4..4, y=3..12)
	c.box_g(Vector3i(-10, 3, -4), Vector3i(10, 11, 4), st_g, 0)
	c.box_g(Vector3i(-11, 12, -5), Vector3i(11, 13, 5), st_g, 2)  # projecting altar slab
	# Recessed chalk ritual sigil inlaid on front face (+Z)
	for dx in range(-4, 5):
		if absi(dx) == 4 or dx == 0:
			c.put_g(dx, 7, 4, chalk_g, 0)
		if absi(dx) <= 2:
			c.put_g(dx, 5, 4, chalk_g, 0)
			c.put_g(dx, 9, 4, chalk_g, 0)
	# Matte non-swaying ceremonial crimson cloth draped over center front lip
	c.box_g(Vector3i(-3, 13, -5), Vector3i(3, 13, 5), rug_g, 0)
	c.box_g(Vector3i(-3, 7, 5), Vector3i(3, 12, 5), rug_g, 0)
	c.box_g(Vector3i(-3, 7, 5), Vector3i(3, 7, 5), brass_g, 1)  # gold hem
	# Twin grounded bronze candelabra flanking altar slab
	for sx: int in [-9, 9]:
		c.box_g(Vector3i(sx - 1, 14, -1), Vector3i(sx + 1, 15, 1), brass_g, 0)
		c.box_g(Vector3i(sx, 16, 0), Vector3i(sx, 21, 0), brass_g, 1)
		c.box_g(Vector3i(sx - 2, 19, 0), Vector3i(sx + 2, 19, 0), brass_g, 1)
		c.put_g(sx - 2, 20, 0, c.grp(&"linen", [&"linen", &"canvas"]), 0)
		c.put_g(sx, 22, 0, c.grp(&"linen", [&"linen", &"canvas"]), 0)
		c.put_g(sx + 2, 20, 0, c.grp(&"linen", [&"linen", &"canvas"]), 0)
		c.put_g(sx - 2, 21, 0, emb_g, 0)
		c.put_g(sx, 23, 0, emb_g, 0)
		c.put_g(sx + 2, 21, 0, emb_g, 0)

	c.anchors[&"light"] = {pos = c.lp(0, 22, 2), kind = &"FIRE"}
	c.anchors[&"basin"] = c.lp(0, 14, 0)
	c.use_points.append(c.lp(0, 0, 11))
	return c.result(&"altar_stone")


# ===================================================================== 16. junk_totem

## Monster-tribe trophy totem pole of lashed timber spears, stolen shields, horned skulls & matte pennants.
static func junk_totem(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var tim_g := c.grp(&"timber", [&"doak", &"dtimber", &"bark"])
	var bone_g := c.grp(&"bone", [&"bone", &"linen"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var rug_g := c.grp(&"ribbon", [&"rug", &"rpaint"])  # strictly non-swaying matte cloth!
	var st_g := c.grp(&"stone", [&"dcobble", &"cobble", &"stone"])
	var dark_g := c.grp(&"dark", [&"dark"])
	var height: int = maxi(20, _safe_int(opts.get("height", 44), 44))

	# Stone-piled cairn base (y=-1..5)
	for y in range(-1, 6):
		var rad := 5 - y / 2
		for lz in range(-rad, rad + 1):
			for lx in range(-rad, rad + 1):
				if absi(lx) + absi(lz) <= rad + 2:
					c.put_g(lx, y, lz, st_g, -1)
	# Central heavy mast
	c.box_t(Vector3i(-1, 0, -1), Vector3i(1, height, 1), true, tim_g)
	# Crossbar arms with iron spear points
	c.box_t(Vector3i(-11, 28, 0), Vector3i(11, 29, 0), false, tim_g)
	c.box_g(Vector3i(-13, 28, 0), Vector3i(-12, 29, 0), iron_g, 1)
	c.box_g(Vector3i(12, 28, 0), Vector3i(13, 29, 0), iron_g, 1)
	# Stolen round shield strapped to front (+Z) at y=16..24
	for dy in range(-4, 5):
		for dx in range(-4, 5):
			if dx * dx + dy * dy <= 18:
				var rim := dx * dx + dy * dy >= 13
				c.put_g(dx, 20 + dy, 2, iron_g if rim else rug_g, 0 if (dx > 0) else 1)
	# Horned trophy skull mounted at crown (y=34..40, facing +Z)
	c.box_g(Vector3i(-2, 34, -1), Vector3i(2, 39, 2), bone_g, 1)
	c.put_g(-1, 37, 2, dark_g, 0)
	c.put_g(1, 37, 2, dark_g, 0)
	c.line6(Vector3i(-2, 38, 0), Vector3i(-6, 43, 1), bone_g, 0, 0)
	c.line6(Vector3i(2, 38, 0), Vector3i(6, 43, 1), bone_g, 0, 0)
	# Twin tattered matte non-swaying war pennants hanging from crossbar ends
	for sx: int in [-8, 8]:
		for dy in range(0, 10):
			var w := 1 if dy < 7 else 0
			c.box_g(Vector3i(sx - w, 27 - dy, 0), Vector3i(sx + w, 27 - dy, 0), rug_g, dy % 2)

	c.use_points.append(c.lp(0, 0, 9))
	return c.result(&"junk_totem")


# ===================================================================== 17. boss_throne

## Massive rough-hewn scrap-timber & bone monster-boss throne on a 1-step dais.
static func boss_throne(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"stone", [&"dcobble", &"dstone", &"cobble"])
	var tim_g := c.grp(&"timber", [&"doak", &"dtimber", &"oak"])
	var plk_g := c.grp(&"plank", [&"dplank", &"plank"])
	var iron_g := c.grp(&"iron", [&"iron"])
	var bone_g := c.grp(&"bone", [&"bone", &"linen"])
	var fur_g := c.grp(&"fur", [&"fur", &"rag"])

	# Stepped rough stone dais (y=0..3 -> 4 vox single step-up!)
	c.box_g(Vector3i(-12, -1, -8), Vector3i(12, 3, 8), st_g, -1)
	# Heavy throne seat block (y=4..10) draped with fur pelt
	c.box_t(Vector3i(-8, 4, -5), Vector3i(8, 9, 4), false, tim_g)
	c.box_g(Vector3i(-6, 10, -4), Vector3i(6, 10, 5), fur_g, 0)
	# Iron-banded heavy armrests (lx=-9..-7 & 7..9, y=10..15)
	for sx: int in [-9, 7]:
		c.box_t(Vector3i(sx, 10, -5), Vector3i(sx + 2, 15, 4), true, tim_g)
		c.box_g(Vector3i(sx, 14, 3), Vector3i(sx + 2, 15, 5), iron_g, 1)
	# Towering jagged backrest (lz=-6..-4, y=10..27) + bone skull emblem + twin curved horns
	c.box_t(Vector3i(-8, 10, -6), Vector3i(8, 25, -4), true, tim_g)
	c.box_g(Vector3i(-5, 26, -6), Vector3i(5, 28, -4), plk_g, 0)
	c.box_g(Vector3i(-2, 20, -3), Vector3i(2, 24, -3), bone_g, 1)
	c.put_g(-1, 22, -3, c.grp(&"dark", [&"dark"]), 0)
	c.put_g(1, 22, -3, c.grp(&"dark", [&"dark"]), 0)
	c.line6(Vector3i(-8, 24, -5), Vector3i(-12, 30, -2), bone_g, 0, 1)
	c.line6(Vector3i(8, 24, -5), Vector3i(12, 30, -2), bone_g, 0, 1)

	c.use_points.append(c.lp(0, 0, 12))
	return c.result(&"boss_throne")


# ===================================================================== 18. fire_ring

## Stone-ringed camp hearth with glowing embers, iron tripod & hanging stew cauldron.
static func fire_ring(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"stone", [&"cobble", &"dcobble", &"stone"])
	var iron_g := c.grp(&"iron", [&"iron"])
	var char_g := c.grp(&"char", [&"char", &"dark"])
	var emb_g := c.grp(&"ember", [&"ember", &"hot", &"lamp"])
	var tim_g := c.grp(&"timber", [&"bark", &"oak", &"dtimber"])

	# Ring of cobbles (radius 5..6)
	for lz in range(-6, 7):
		for lx in range(-6, 7):
			var r2 := lx * lx + lz * lz
			if r2 >= 20 and r2 <= 38:
				var h := 2 if (lx + lz) % 3 == 0 else 1
				c.box_g(Vector3i(lx, -1, lz), Vector3i(lx, h, lz), st_g, -1)
			elif r2 < 20:
				c.put_g(lx, 0, lz, emb_g if r2 <= 9 else char_g, 0 if r2 <= 5 else 1)
	# Crossed firewood logs & small firewood stack on +Z side (asymmetric!)
	c.line6(Vector3i(-4, 1, -2), Vector3i(4, 2, 2), char_g, 1, 0)
	c.line6(Vector3i(-3, 1, 3), Vector3i(3, 2, -3), char_g, 0, 0)
	c.box_t(Vector3i(-4, 0, 7), Vector3i(4, 2, 9), false, tim_g)
	# Grounded 3-leg iron tripod rising to apex (0, 17, 0)
	c.line6(Vector3i(-6, 0, -4), Vector3i(0, 17, 0), iron_g, 0, 0)
	c.line6(Vector3i(6, 0, -4), Vector3i(0, 17, 0), iron_g, 0, 0)
	c.line6(Vector3i(0, 0, 6), Vector3i(0, 17, 0), iron_g, 0, 0)
	# Hanging iron chain & stew cauldron suspended cleanly from tripod apex (6-connected!)
	for y in range(11, 17):
		c.put_g(0, y, 0, iron_g, 1)
	for y in range(6, 12):
		var cr := 2 if y == 6 else 3
		for lz in range(-cr, cr + 1):
			for lx in range(-cr, cr + 1):
				if lx * lx + lz * lz <= cr * cr + 1:
					if y == 11 and lx * lx + lz * lz < cr * cr:
						c.put_g(lx, y, lz, c.grp(&"meat", [&"herb", &"meat", &"rpaint"]), 0)
					else:
						c.put_g(lx, y, lz, iron_g, 0)

	c.anchors[&"light"] = {pos = c.lp(0, 5, 0), kind = &"FIRE"}
	c.use_points.append(c.lp(0, 0, 13))
	return c.result(&"fire_ring")
