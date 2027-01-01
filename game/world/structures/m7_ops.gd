class_name M7Ops
extends RefCounted
## The 18 reusable M7 Civic, Craft, Religious, Seat & Dark voxel builder operations
## (docs/STRUCTURES.md §11, docs/STYLE_RULES.md, docs/SCALE.md).
##
## Ops:
##   brick_oven, bread_rack, toll_bar, notice_board, magistrate_bench, dock_rail,
##   stocks, gaol_cell_bars, weapon_rack, practice_dummy, guild_sign, reliquary_altar,
##   dais_throne, council_table, central_hearth, scaffold_block, heraldic_banner, bell_cote
##
## Conventions:
##   - 1 voxel = 1/16 m (6.25 cm); human scale per docs/SCALE.md (capsule 26 tall, radius 4.5).
##   - `origin` is (x, floor_y, z), where floor_y is the first air voxel above the floor surface.
##   - `opts` accepts: facing (Vector3i cardinal, default +Z), materials (Dictionary), seed (int), plus op opts.
##   - Every solid voxel placed by every op is 6-connected to its grounded base (0 floating voxels).
##   - Banners and cloth drapes strictly use matte non-swaying, non-glowing groups (STYLE_RULES.md §3.4).
##   - Deterministic only: zero bare global RNG calls.

const OP_NAMES: Array[StringName] = [
	&"brick_oven",
	&"bread_rack",
	&"toll_bar",
	&"notice_board",
	&"magistrate_bench",
	&"dock_rail",
	&"stocks",
	&"gaol_cell_bars",
	&"weapon_rack",
	&"practice_dummy",
	&"guild_sign",
	&"reliquary_altar",
	&"dais_throne",
	&"council_table",
	&"central_hearth",
	&"scaffold_block",
	&"heraldic_banner",
	&"bell_cote",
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
		&"brick_oven": return brick_oven(vol, pal, origin, opts)
		&"bread_rack": return bread_rack(vol, pal, origin, opts)
		&"toll_bar": return toll_bar(vol, pal, origin, opts)
		&"notice_board": return notice_board(vol, pal, origin, opts)
		&"magistrate_bench": return magistrate_bench(vol, pal, origin, opts)
		&"dock_rail": return dock_rail(vol, pal, origin, opts)
		&"stocks": return stocks(vol, pal, origin, opts)
		&"gaol_cell_bars": return gaol_cell_bars(vol, pal, origin, opts)
		&"weapon_rack": return weapon_rack(vol, pal, origin, opts)
		&"practice_dummy": return practice_dummy(vol, pal, origin, opts)
		&"guild_sign": return guild_sign(vol, pal, origin, opts)
		&"reliquary_altar": return reliquary_altar(vol, pal, origin, opts)
		&"dais_throne": return dais_throne(vol, pal, origin, opts)
		&"council_table": return council_table(vol, pal, origin, opts)
		&"central_hearth": return central_hearth(vol, pal, origin, opts)
		&"scaffold_block": return scaffold_block(vol, pal, origin, opts)
		&"heraldic_banner": return heraldic_banner(vol, pal, origin, opts)
		&"bell_cote": return bell_cote(vol, pal, origin, opts)
		_:
			push_error("M7Ops: unknown op %s" % op_name)
			return {}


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
	var min_p := Vector3i(1 << 20, 1 << 20, 1 << 20)
	var max_p := Vector3i(-(1 << 20), -(1 << 20), -(1 << 20))
	var count := 0
	var anchors := {}
	var arms: Array = []          # RackArms rows: drawn with the building, no voxels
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
		seed_val = M7Ops._safe_int(opts.get("seed", 1), 1)

	func lp(lx: int, ly: int, lz: int) -> Vector3i:
		return origin + r * lx + Vector3i(0, ly, 0) + f * lz

	## The same for a point that is not a voxel: lx and lz from the middle of the voxel at 0, ly from its foot.
	func at(lx: float, ly: float, lz: float) -> Vector3:
		return Vector3(origin) + Vector3(0.5, ly, 0.5) + Vector3(r) * lx + Vector3(f) * lz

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
		var gn: StringName = group if (group != &"" and is_instance_valid(pal) and pal.groups.has(group)) else grp(&"stone", [&"ashlar", &"dstone", &"stone"])
		if not is_instance_valid(pal) or not pal.groups.has(gn):
			return 1
		if gn == &"brick" and pal.groups.has(&"mortar"):
			return Masonry.brick(pal, p.x, p.y, p.z, gn)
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

	func box_s(a: Vector3i, b: Vector3i, group := &"") -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					var p := lp(x, y, z)
					put_w(p, stone(p, group))

	## 6-connected line between two local points (steps one axis at a time -> 0 diagonal gaps!).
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
			arms = arms,
			voxels = count,
		}


# ===================================================================== 1. brick_oven

## Domed brick bread oven (`st.oven`) with arched firebox, glowing embers, stone hearth apron,
## tapered brick flue, golden bread loaves & leaning wooden baker's peel.
static func brick_oven(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var brick_g := c.grp(&"brick", [&"brick", &"hearth_stone", &"ashlar"])
	var stone_g := c.grp(&"stone", [&"ashlar", &"cobble", &"stone"])
	var wood_g := c.grp(&"wood", [&"oak", &"wood", &"dtimber"])
	var plank_g := c.grp(&"plank", [&"plank", &"dplank", &"wood"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var ember_g := c.grp(&"ember", [&"ember", &"hot", &"lamp"])
	var bread_g := c.grp(&"bread", [&"bread", &"ochre", &"straw"])
	var flue_top: int = maxi(26, _safe_int(opts.get("flue_top", 38), 38))

	# Grounded stone & brick pedestal (lx = -10..10, lz = -7..5, y = -2..11) with firewood bay underneath
	for y in range(-2, 12):
		for lz in range(-7, 6):
			for lx in range(-10, 11):
				var wood_bay := y >= 0 and y <= 7 and absi(lx) <= 5 and lz >= -2
				if wood_bay:
					if absi(lx) <= 4 and lz <= 3 and y <= 4:
						c.put_g(lx, y, lz, wood_g if (lx + y) % 2 == 0 else plank_g, 0)
					continue
				var p := c.lp(lx, y, lz)
				c.put_w(p, c.stone(p, stone_g if y <= 2 or y == 11 else brick_g))
	# Stone baking apron projecting forward at y = 10..11 (lz = 6..8)
	c.box_s(Vector3i(-7, 10, 6), Vector3i(7, 11, 8), stone_g)
	# Domed brick baking chamber (y = 12..25, lx = -9..9, lz = -7..5) with arched open front mouth
	for y in range(12, 26):
		var dy := float(y - 12) / 13.0
		var rx := maxf(3.5, 9.4 * sqrt(maxf(0.0, 1.0 - dy * dy * 0.85)))
		var rz := maxf(3.0, 6.4 * sqrt(maxf(0.0, 1.0 - dy * dy * 0.85)))
		for lz in range(-7, 6):
			for lx in range(-10, 11):
				var d := Vector2(float(lx) / rx, float(lz + 1) / rz).length()
				if d > 1.0:
					continue
				var mouth := absi(lx) <= 3 and lz >= 0 and y >= 12 and y <= 18 and (y <= 16 or absi(lx) <= 2)
				var chamber := d < 0.72 and y >= 12 and y <= 19
				if mouth or chamber:
					if y == 12 and lz <= 2 and absi(lx) <= 4:
						c.put_g(lx, y, lz, ember_g if (lx + lz) % 2 == 0 else &"char", 0)
					elif y == 13 and lz <= 0 and absi(lx) <= 2:
						c.put_g(lx, y, lz, ember_g, 0)
					continue
				var p := c.lp(lx, y, lz)
				c.put_w(p, c.stone(p, brick_g))
	# Iron arch frame around oven mouth & warm golden loaves cooling on apron!
	for y in range(12, 19):
		c.put_g(-4, y, 5, iron_g, 0)
		c.put_g(4, y, 5, iron_g, 0)
	for lx in range(-4, 5):
		c.put_g(lx, 19, 5, iron_g, 1)
	# Two golden crusty loaves resting on apron (lx = -6..-3, 3..6, lz = 6..7, y = 12..13)
	for bx: int in [-5, 4]:
		c.box_g(Vector3i(bx, 12, 6), Vector3i(bx + 2, 12, 7), bread_g, 1)
		c.put_g(bx + 1, 13, 6, bread_g, 0)
		c.put_g(bx + 1, 13, 7, bread_g, 0)
	# Tapered brick chimney flue rising solidly from dome crown (y = 24..flue_top)
	for y in range(24, flue_top + 1):
		var hw := 4 if y < 29 else 3
		for lz in range(-6, -6 + hw * 2):
			for lx in range(-hw, hw + 1):
				var shell := absi(lx) >= hw - 1 or lz <= -5 or lz >= -6 + hw * 2 - 2 or y == 24
				if shell:
					var p := c.lp(lx, y, lz)
					c.put_w(p, c.stone(p, brick_g))
	# Baker's wooden peel leaning against right cheek (strictly grounded y = 0..17!)
	c.box_g(Vector3i(9, 0, 5), Vector3i(11, 4, 6), plank_g, 2)
	c.line6(Vector3i(10, 4, 5), Vector3i(10, 18, 4), plank_g, 0, 0)
	c.anchors[&"hearth"] = c.lp(0, 15, 2)
	c.anchors[&"light"] = {pos = Vector3(c.lp(0, 16, 4)), kind = &"FIRE"}
	c.use_points.append(c.lp(0, 0, 12))
	return c.result(&"brick_oven")


# ===================================================================== 2. bread_rack

## Tiered oak bakery display stand & slatted bread rack stocked with loaves, rolls & flour sack.
static func bread_rack(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var timber_g := c.grp(&"timber", [&"oak", &"wood", &"dtimber"])
	var plank_g := c.grp(&"plank", [&"plank", &"dplank", &"wood"])
	var bread_g := c.grp(&"bread", [&"bread", &"ochre", &"straw"])
	var canvas_g := c.grp(&"canvas", [&"canvas", &"linen"])
	var flour_g := c.grp(&"linen", [&"whitewash", &"linen", &"canvas"])

	# Grounded timber end frames (lx = -9..-8 and 8..9, lz = -3..3, y = -1..22)
	for sx: int in [-9, 8]:
		c.box_t(Vector3i(sx, -1, -3), Vector3i(sx + 1, 22, -2), true, timber_g)
		c.box_t(Vector3i(sx, -1, 2), Vector3i(sx + 1, 18, 3), true, timber_g)
		c.box_t(Vector3i(sx, 0, -3), Vector3i(sx + 1, 1, 3), false, timber_g)
		c.box_t(Vector3i(sx, 10, -3), Vector3i(sx + 1, 11, 3), false, timber_g)
	# Back slatted board & three slanted display shelves (y = 5, 11, 17)
	c.box_t(Vector3i(-8, 1, -3), Vector3i(8, 22, -3), true, plank_g)
	for sy: int in [5, 11, 17]:
		var fz := 3 if sy <= 11 else 1
		c.box_t(Vector3i(-8, sy, -2), Vector3i(8, sy, fz), false, plank_g)
		# Golden bread loaves resting cleanly on each shelf
		for bx: int in [-6, -1, 4]:
			c.box_g(Vector3i(bx, sy + 1, -1), Vector3i(bx + 2, sy + 1, mini(fz, 1)), bread_g, 1)
			c.put_g(bx + 1, sy + 2, 0, bread_g, 0)
	# Plump white flour sack resting beside left foot on floor (lx = -7..-4, lz = 0..3, y = 0..4)
	c.box_g(Vector3i(-7, 0, 0), Vector3i(-4, 3, 3), canvas_g, 0)
	c.box_g(Vector3i(-6, 4, 1), Vector3i(-5, 4, 2), flour_g, 0)
	c.use_points.append(c.lp(0, 0, 7))
	return c.result(&"bread_rack")


# ===================================================================== 3. toll_bar

## Counterweighted timber-and-iron road toll barrier post with raised striped toll beam (H4 >= 34 over road!).
static func toll_bar(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var stone_g := c.grp(&"stone", [&"ashlar", &"cobble", &"stone"])
	var timber_g := c.grp(&"timber", [&"oak", &"dtimber", &"wood"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var stripe_a := c.grp(&"rpaint", [&"rpaint", &"rug", &"brick"])
	var stripe_b := c.grp(&"linen", [&"whitewash", &"linen", &"canvas"])
	var lamp_g := c.grp(&"lamp", [&"lamp", &"coldlamp", &"fungus"])
	var span: int = clampi(_safe_int(opts.get("span", 28), 28), 20, 36)

	# Heavy grounded stone pivot pier on left side (lx = -4..4, lz = -3..3, y = -2..10)
	c.box_s(Vector3i(-4, -2, -3), Vector3i(4, 10, 3), stone_g)
	# Twin slotted oak pivot uprights (lx = -1..1, lz = -2..-1 and 1..2, y = 10..37)
	c.box_t(Vector3i(-1, 10, -2), Vector3i(1, 37, -1), true, timber_g)
	c.box_t(Vector3i(-1, 10, 1), Vector3i(1, 37, 2), true, timber_g)
	c.box_g(Vector3i(-2, 34, -2), Vector3i(2, 35, 2), iron_g, 0)
	# Stone counterweight box hanging solidly behind pivot (lx = -8..-3, y = 11..18 -> supported by rear arm!)
	c.line6(Vector3i(-5, 18, 0), Vector3i(0, 34, 0), timber_g, 0, 1)
	c.box_s(Vector3i(-8, 11, -2), Vector3i(-3, 18, 2), stone_g)
	c.box_g(Vector3i(-8, 14, -2), Vector3i(-3, 15, 2), iron_g, 1)
	# Counterweighted striped toll arm raised in OPEN position cleanly >= H4 (y = 35..44 over road lx = 1..span!)
	for k in range(0, span):
		var bx := 1 + k
		var by := 35 + k / 3
		var grp_s := stripe_a if (k / 4) % 2 == 0 else stripe_b
		c.put_g(bx, by, 0, grp_s, 0)
		c.put_g(bx, by + 1, 0, grp_s, 0)
		if k > 0 and (by != 35 + (k - 1) / 3):
			c.put_g(bx - 1, by, 0, grp_s, 0)
	# Receiving catch-post on far side of road (lx = span..span+2, y = -2..38) with toll lantern!
	c.box_s(Vector3i(span - 1, -2, -2), Vector3i(span + 3, 6, 2), stone_g)
	c.box_t(Vector3i(span, 6, -1), Vector3i(span + 2, 38, 1), true, timber_g)
	c.box_g(Vector3i(span, 38, -1), Vector3i(span + 2, 39, 1), iron_g, 0)
	c.put_g(span + 1, 40, 0, lamp_g, 0)
	c.put_g(span + 1, 41, 0, iron_g, 1)
	c.anchors[&"lamp"] = c.lp(span + 1, 40, 0)
	c.use_points.append(c.lp(span / 2, 0, 6))
	return c.result(&"toll_bar")


# ===================================================================== 4. notice_board

## Hooded civic proclamation / guild charter / toll tariff board (H4 >= 32 under hood!).
static func notice_board(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var timber_g := c.grp(&"timber", [&"oak", &"dtimber", &"wood"])
	var plank_g := c.grp(&"plank", [&"plank", &"dplank", &"wood"])
	var roof_g := c.grp(&"roof", [&"shingle", &"slate", &"straw", &"tile"])
	var stone_g := c.grp(&"stone", [&"ashlar", &"cobble", &"stone"])
	var paper_g := c.grp(&"linen", [&"linen", &"whitewash", &"canvas"])
	var seal_g := c.grp(&"rpaint", [&"rpaint", &"rug", &"brick"])
	var dark_g := c.grp(&"dark", [&"dark", &"iron"])

	for sx: int in [-9, 8]:
		c.box_s(Vector3i(sx - 1, -2, -2), Vector3i(sx + 2, 2, 2), stone_g)
		c.box_t(Vector3i(sx, 2, -1), Vector3i(sx + 1, 38, 1), true, timber_g)
		c.line6(Vector3i(sx, 2, 3), Vector3i(sx, 7, 1), timber_g, -1, 0)
		c.line6(Vector3i(sx, 2, -3), Vector3i(sx, 7, -1), timber_g, -1, 0)
	c.box_t(Vector3i(-8, 12, -1), Vector3i(8, 13, 1), false, timber_g)
	c.box_t(Vector3i(-8, 28, -1), Vector3i(8, 29, 1), false, timber_g)
	c.box_t(Vector3i(-8, 14, -1), Vector3i(8, 27, 0), false, plank_g)
	# Three pinned proclamation parchments with crimson wax seals and dark ink lines
	for px: int in [-6, -1, 4]:
		var ph := 9 if px == -1 else 7
		for y in range(26 - ph, 27):
			for lx in range(px, px + 4):
				var ink := (y % 2 == 0) and (lx > px and lx < px + 3) and y < 25
				c.put_g(lx, y, 1, dark_g if ink else paper_g, 0)
		c.put_g(px + 1, 25, 1, seal_g, 0)
	# Pitched hood roof strictly above H4 = 32 (y = 35..39)
	for lz in range(-4, 5):
		var lift := 3 - absi(lz)
		for lx in range(-11, 12):
			c.put_g(lx, 36 + lift, lz, roof_g, 0)
			c.put_g(lx, 35 + lift, lz, roof_g, 1)
	c.anchors[&"notice_board"] = c.lp(0, 20, 1)
	c.use_points.append(c.lp(0, 0, 7))
	return c.result(&"notice_board")


# ===================================================================== 5. magistrate_bench

## Raised judicial dais & carved oak magistrate bench with brass balance scales, open law book & high crest.
static func magistrate_bench(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var stone_g := c.grp(&"stone", [&"ashlar", &"marble", &"stone"])
	var timber_g := c.grp(&"timber", [&"doak", &"oak", &"dtimber"])
	var plank_g := c.grp(&"plank", [&"plank", &"dplank", &"wood"])
	var rug_g := c.grp(&"rug", [&"rug", &"rpaint"])
	var brass_g := c.grp(&"brass", [&"brass", &"gold"])
	var book_g := c.grp(&"book", [&"book", &"rpaint"])
	var paper_g := c.grp(&"linen", [&"linen", &"whitewash"])

	# Stepped dais platform (lx = -14..14, lz = -7..7, y = -1..2; step rise <= 4!)
	c.box_s(Vector3i(-14, -1, -7), Vector3i(14, 2, 7), stone_g)
	c.box_g(Vector3i(-12, 2, -5), Vector3i(12, 2, 5), rug_g, 0)
	# Panelled U-shaped magistrate desk on front of dais (lx = -11..11, lz = 1..5, y = 3..14)
	for y in range(3, 15):
		for lz in range(1, 6):
			for lx in range(-11, 12):
				var front := lz == 5 or absi(lx) == 11
				var top := y >= 13
				if front or top:
					var panel := front and y >= 5 and y <= 11 and posmod(lx + 11, 5) != 0
					c.put_g(lx, y, lz, plank_g if (panel or y == 14) else timber_g, 0 if y == 14 else 1)
	# Magistrate's high-backed oak chair behind desk (lx = -3..3, lz = -5..-1, y = 3..25)
	c.box_t(Vector3i(-3, 3, -5), Vector3i(3, 9, -1), false, timber_g)
	c.box_g(Vector3i(-2, 10, -4), Vector3i(2, 10, -2), rug_g, 0)
	c.box_t(Vector3i(-3, 10, -5), Vector3i(3, 25, -4), true, timber_g)
	c.box_g(Vector3i(-2, 12, -4), Vector3i(2, 22, -4), rug_g, 1)
	c.put_g(-3, 26, -5, brass_g, 1)
	c.put_g(3, 26, -5, brass_g, 1)
	# Open law codex & brass scales of justice centered on bench top (y = 15..22, lz = 2..4)
	c.box_g(Vector3i(-7, 15, 2), Vector3i(-2, 15, 4), book_g, 0)
	c.box_g(Vector3i(-6, 16, 2), Vector3i(-3, 16, 4), paper_g, 0)
	# Scales of justice (6-connected brass pillar, beam, hanging pans)
	c.box_g(Vector3i(3, 15, 2), Vector3i(5, 15, 4), brass_g, 0)
	for y in range(16, 22):
		c.put_g(4, y, 3, brass_g, 1)
	for lx in range(1, 8):
		c.put_g(lx, 21, 3, brass_g, 1)
	for ex: int in [1, 7]:
		for y in range(18, 21):
			c.put_g(ex, y, 3, &"iron", 0)
		c.box_g(Vector3i(ex - 1, 17, 2), Vector3i(ex + 1, 17, 4), brass_g, 1)
	c.anchors[&"magistrate"] = c.lp(0, 3, -2)
	c.use_points.append(c.lp(0, 0, 11))
	return c.result(&"magistrate_bench")


# ===================================================================== 6. dock_rail

## Carved timber courtroom prisoner's dock rail & witness box enclosure (walkable entry at back).
static func dock_rail(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var timber_g := c.grp(&"timber", [&"oak", &"doak", &"dtimber"])
	var plank_g := c.grp(&"plank", [&"plank", &"wood"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])

	# Grounded low timber floor platform (lx = -7..7, lz = -5..5, y = -1..0)
	c.box_t(Vector3i(-7, -1, -5), Vector3i(7, 0, 5), false, plank_g)
	# Front & side panelled balustrades (lz = 5, lx = -7, lx = 7; back lz = -5 open for defendant entry!)
	for lx in range(-7, 8):
		var post := absi(lx) == 7 or lx == 0
		for y in range(1, 14 if post else 12):
			if post or y <= 6 or y == 11 or posmod(lx, 2) == 0:
				c.put_g(lx, y, 5, timber_g if (post or y == 11) else plank_g, 0)
	for sx: int in [-7, 7]:
		for lz in range(-5, 6):
			var post := lz == -5 or lz == 5
			for y in range(1, 14 if post else 12):
				if post or y <= 6 or y == 11 or posmod(lz, 2) == 0:
					c.put_g(sx, y, lz, timber_g if (post or y == 11) else plank_g, 0)
	# Iron wrist ring mounted cleanly onto front dock rail
	c.put_g(0, 11, 6, iron_g, 1)
	c.put_g(0, 10, 6, iron_g, 0)
	c.use_points.append(c.lp(0, 0, -9))
	return c.result(&"dock_rail")


# ===================================================================== 7. stocks

## Civic wooden stocks / pillory frame on cobbled footing with iron hinges & clasp.
static func stocks(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var timber_g := c.grp(&"timber", [&"oak", &"doak", &"wood"])
	var plank_g := c.grp(&"plank", [&"plank", &"wood"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])

	# Heavy timber skid feet & twin side uprights (lx = -8..8, lz = -4..4)
	for sx: int in [-8, 7]:
		c.box_t(Vector3i(sx, -1, -4), Vector3i(sx + 1, 1, 4), false, timber_g)
		c.box_t(Vector3i(sx, 2, -1), Vector3i(sx + 1, 18, 1), true, timber_g)
	# Lower & upper hinged stock planks with circular neck/wrist cutouts (y = 9..16)
	for y in range(9, 17):
		for lx in range(-6, 7):
			var hole := (absi(lx) <= 1 and y >= 11 and y <= 14) or ((absi(lx - 4) <= 1 or absi(lx + 4) <= 1) and y >= 12 and y <= 13)
			if not hole:
				c.put_g(lx, y, 0, plank_g, 0 if y >= 13 else 1)
				c.put_g(lx, y, -1, plank_g, 1)
	# Iron hinge & padlock clasp on right post
	c.box_g(Vector3i(-7, 12, 1), Vector3i(-6, 13, 1), iron_g, 0)
	c.box_g(Vector3i(6, 12, 1), Vector3i(7, 14, 1), iron_g, 1)
	# Low prisoner bench behind stocks (lz = -6..-4, y = 0..7)
	c.box_t(Vector3i(-6, 0, -6), Vector3i(-5, 6, -4), true, timber_g)
	c.box_t(Vector3i(5, 0, -6), Vector3i(6, 6, -4), true, timber_g)
	c.box_t(Vector3i(-7, 6, -6), Vector3i(7, 7, -4), false, plank_g)
	c.use_points.append(c.lp(0, 0, 7))
	return c.result(&"stocks")


# ===================================================================== 8. gaol_cell_bars

## Heavy stone-jambed wrought-iron prison cell grille with hinged openable iron door leaf (clear opening >= 12x32 if open!).
static func gaol_cell_bars(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var stone_g := c.grp(&"stone", [&"dstone", &"ashlar", &"stone"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var half_w: int = clampi(_safe_int(opts.get("half_w", 12), 12), 8, 18)
	var hgt: int = clampi(_safe_int(opts.get("height", 36), 36), 34, 42)
	var door_open: bool = bool(opts.get("door_open", true))

	# Stone flanking piers (lx = -half_w..-half_w+2 and half_w-2..half_w, y = -1..hgt)
	c.box_s(Vector3i(-half_w, -1, -1), Vector3i(-half_w + 2, hgt, 1), stone_g)
	c.box_s(Vector3i(half_w - 2, -1, -1), Vector3i(half_w, hgt, 1), stone_g)
	# Top stone lintel strictly above H1 = 32 (y = hgt-2..hgt)
	c.box_s(Vector3i(-half_w, hgt - 2, -1), Vector3i(half_w, hgt, 1), stone_g)
	# Vertical wrought-iron bars & horizontal tie straps across non-door span
	var door_x0 := -half_w + 3
	var door_x1 := door_x0 + 11  # 12-vox clear opening!
	for lx in range(-half_w + 3, half_w - 2):
		if door_open and lx >= door_x0 and lx <= door_x1:
			continue
		var is_bar := posmod(lx, 3) == 0
		for y in range(0, hgt - 2):
			if is_bar or y == 0 or y == 11 or y == 22 or y == hgt - 3:
				c.put_g(lx, y, 0, iron_g, 0 if is_bar else 1)
	if door_open:
		# Swung-open iron-barred cell door leaf projecting cleanly inward (-Z) along left jamb (zero blockage!)
		for dz in range(0, 12):
			var is_bar := posmod(dz, 3) == 0 or dz == 11
			for y in range(0, 32):
				if is_bar or y == 0 or y == 11 or y == 22 or y == 31:
					c.put_g(door_x0, y, -dz, iron_g, 1 if dz == 11 else 0)
	c.use_points.append(c.lp(door_x0 + 6, 0, 7))
	return c.result(&"gaol_cell_bars")


# ===================================================================== 9. weapon_rack

## Heavy garrison oak weapon rack; the swords, the long axe and the shield in it are RackArms rows.
static func weapon_rack(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var timber_g := c.grp(&"timber", [&"oak", &"dtimber", &"wood"])
	var plank_g := c.grp(&"plank", [&"plank", &"wood"])

	# Grounded A-frame end cheeks (lx = -10..-9 and 9..10, lz = -3..3, y = -1..22)
	for sx: int in [-10, 9]:
		c.box_t(Vector3i(sx, -1, -3), Vector3i(sx + 1, 1, 3), false, timber_g)
		c.box_t(Vector3i(sx, 2, -2), Vector3i(sx + 1, 22, -1), true, timber_g)
		c.line6(Vector3i(sx, 2, 2), Vector3i(sx, 14, -1), timber_g, 0, 0)
	# Bottom butt-trough & mid/top weapon notched rails
	c.box_t(Vector3i(-9, 1, -2), Vector3i(9, 2, 2), false, plank_g)
	c.box_t(Vector3i(-9, 12, -2), Vector3i(9, 13, 0), false, timber_g)
	c.box_t(Vector3i(-9, 20, -2), Vector3i(9, 21, -1), false, timber_g)
	# What stands in it (the same arms people carry): a shaft at each end or a buckler, butt on the foot board, swords between
	# them point down, all on the lower rail.
	var face := Vector3(c.f)
	var tier := "steel" if posmod(c.seed_val, 3) == 0 else "iron"
	var shafts: Array = []
	var swords: Array = []
	match posmod(c.seed_val, 97) % 3:
		0:
			shafts = [["great_dane_axe", -7.4, 0.85, -face], ["ash_spear", 6.9, 0.97, face]]
			swords = [["falchion", 1.6]]
		1:
			shafts = [["quarterstaff", 6.9, 0.97, face]]
			swords = [["arming_sword", -5.5], ["bastard_longsword", 0.9]]
		2:
			shafts = [["ash_spear", 6.9, 0.97, face]]
			swords = [["arming_sword", 1.6]]
			c.arms.append(RackArms.hang("buckler", c.at(-5.0, 10.0, -0.21), face, c.lp(-5, 13, 0), tier))
	for sh: Array in shafts:
		var x := float(sh[1])
		c.arms.append(RackArms.lean(String(sh[0]), c.at(x, 3.0, 2.2), c.at(x, 14.0, float(sh[2])), sh[3], c.lp(roundi(x), 13, 0), false, tier))
	for sw: Array in swords:
		var x := float(sw[1])
		c.arms.append(RackArms.lean(String(sw[0]), c.at(x, 3.0, 1.9), c.at(x, 14.0, 0.82), face, c.lp(roundi(x), 13, 0), true, tier))
	c.use_points.append(c.lp(0, 0, 7))
	return c.result(&"weapon_rack")


# ===================================================================== 10. practice_dummy

## Grounded barracks timber pell & straw-stuffed canvas combat training dummy with buckler arm.
static func practice_dummy(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var timber_g := c.grp(&"timber", [&"oak", &"bark", &"wood"])
	var straw_g := c.grp(&"straw", [&"straw", &"ochre", &"canvas"])
	var canvas_g := c.grp(&"canvas", [&"canvas", &"linen"])
	var rpaint_g := c.grp(&"rpaint", [&"rpaint", &"rug"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])

	# Crossed ground sill base & sturdy central post (y = -1..25)
	c.box_t(Vector3i(-5, -1, -1), Vector3i(5, 1, 1), false, timber_g)
	c.box_t(Vector3i(-1, -1, -5), Vector3i(1, 1, 5), false, timber_g)
	c.box_t(Vector3i(-1, 1, -1), Vector3i(1, 25, 1), true, timber_g)
	# Straw-stuffed sack torso (y = 10..20, lx = -3..3, lz = -2..2) with painted bullseye on front!
	c.box_g(Vector3i(-3, 10, -2), Vector3i(3, 20, 2), canvas_g, 0)
	c.box_g(Vector3i(-3, 14, -2), Vector3i(3, 14, 2), timber_g, 0)
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			if absi(dx) + absi(dy) <= 2:
				c.put_g(dx, 16 + dy, 2, rpaint_g if (dx == 0 and dy == 0) or absi(dx) + absi(dy) == 2 else &"linen", 0)
	# Horizontal timber arms (y = 18..19, lx = -7..7) with wooden practice buckler on right arm
	c.box_t(Vector3i(-7, 18, 0), Vector3i(7, 19, 0), false, timber_g)
	c.box_t(Vector3i(6, 15, 1), Vector3i(8, 21, 1), true, timber_g)
	c.put_g(7, 18, 2, iron_g, 1)
	# Round sack head with iron training pot-helm (y = 21..27)
	c.box_g(Vector3i(-2, 21, -2), Vector3i(2, 25, 2), straw_g, 1)
	c.box_g(Vector3i(-2, 25, -2), Vector3i(2, 27, 2), iron_g, 0)
	c.use_points.append(c.lp(0, 0, 8))
	return c.result(&"practice_dummy")


# ===================================================================== 11. guild_sign

## Grounded standing wrought-iron & painted-oak guildhall trade signpost (H4 >= 32 under hanging board!).
static func guild_sign(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var stone_g := c.grp(&"stone", [&"ashlar", &"cobble", &"stone"])
	var timber_g := c.grp(&"timber", [&"doak", &"oak", &"wood"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var board_g := c.grp(&"rpaint", [&"rpaint", &"dpaint", &"rug"])
	var gold_g := c.grp(&"gold", [&"gold", &"brass"])

	# Stone pedestal footing & tall timber sign post (y = -2..46)
	c.box_s(Vector3i(-2, -2, -2), Vector3i(2, 4, 2), stone_g)
	c.box_t(Vector3i(-1, 4, -1), Vector3i(1, 46, 1), true, timber_g)
	c.put_g(0, 47, 0, gold_g, 1)
	# Projecting wrought-iron scroll bracket arm (+X, y = 43..44, lx = 1..13)
	c.box_g(Vector3i(1, 43, 0), Vector3i(13, 44, 0), iron_g, 0)
	c.line6(Vector3i(2, 37, 0), Vector3i(7, 43, 0), iron_g, 1, 0)
	# Suspended double-sided guild emblem plaque (y = 33..41 -> strictly >= H4 32 clear underneath!)
	c.put_g(4, 42, 0, iron_g, 1)
	c.put_g(10, 42, 0, iron_g, 1)
	for y in range(33, 42):
		for lx in range(3, 12):
			var border := lx == 3 or lx == 11 or y == 33 or y == 41
			var emblem := (lx == 7 and y >= 35 and y <= 39) or (y == 37 and lx >= 5 and lx <= 9)
			c.put_g(lx, y, 0, gold_g if (border or emblem) else board_g, 1 if emblem else 0)
	c.use_points.append(c.lp(6, 0, 7))
	return c.result(&"guild_sign")


# ===================================================================== 12. reliquary_altar

## Stepped temple sanctuary altar with marble mensa, embroidered crimson-gold cloth, gilded reliquary & twin candelabra.
static func reliquary_altar(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var stone_g := c.grp(&"marble", [&"marble", &"ashlar", &"stone"])
	var trim_g := c.grp(&"stone", [&"ashlar", &"dstone", &"stone"])
	var cloth_g := c.grp(&"rug", [&"rug", &"rpaint"])
	var linen_g := c.grp(&"linen", [&"linen", &"whitewash"])
	var gold_g := c.grp(&"gold", [&"gold", &"brass"])
	var lamp_g := c.grp(&"lamp", [&"lamp", &"ember"])

	# Two wide walkable stepped sanctuary tiers (y = -1..3; step rise <= 2 each!)
	c.box_s(Vector3i(-13, -1, -7), Vector3i(13, 1, 7), trim_g)
	c.box_s(Vector3i(-10, 2, -5), Vector3i(10, 3, 5), stone_g)
	# Altar stone body (lx = -8..8, lz = -3..3, y = 4..13) with white linen & crimson/gold frontal
	c.box_s(Vector3i(-8, 4, -3), Vector3i(8, 12, 3), stone_g)
	c.box_g(Vector3i(-9, 13, -4), Vector3i(9, 13, 4), linen_g, 0)
	# Crimson & gold embroidered altar frontal drape on front face (lz = 3, matte non-swaying cloth!)
	for y in range(6, 13):
		for lx in range(-6, 7):
			var cross := (lx == 0 and y >= 7 and y <= 11) or (y == 10 and absi(lx) <= 2)
			var edge := absi(lx) == 6 or y == 6
			c.put_g(lx, y, 3, gold_g if (cross or edge) else cloth_g, 1 if cross else 0)
	# Gilded reliquary ark / shrine casket centered on altar top (y = 14..24)
	c.box_g(Vector3i(-3, 14, -2), Vector3i(3, 19, 1), gold_g, 0)
	c.box_g(Vector3i(-2, 20, -1), Vector3i(2, 20, 0), gold_g, 1)
	for y in range(21, 25):
		c.put_g(0, y, -1, gold_g, 1)
	c.put_g(-1, 23, -1, gold_g, 1)
	c.put_g(1, 23, -1, gold_g, 1)
	# Flanking twin brass candelabra with glowing wax tapers
	for cx: int in [-7, 7]:
		c.box_g(Vector3i(cx - 1, 14, -1), Vector3i(cx + 1, 14, 1), gold_g, 0)
		for y in range(15, 20):
			c.put_g(cx, y, 0, gold_g, 1)
		c.box_g(Vector3i(cx - 1, 19, 0), Vector3i(cx + 1, 19, 0), gold_g, 1)
		for dx: int in [-1, 1]:
			c.put_g(cx + dx, 20, 0, linen_g, 0)
			c.put_g(cx + dx, 21, 0, linen_g, 0)
			c.put_g(cx + dx, 22, 0, lamp_g, 0)
	c.anchors[&"shrine"] = c.lp(0, 14, 3)
	c.anchors[&"light"] = {pos = Vector3(c.lp(0, 23, 2)), kind = &"LAMP"}
	c.use_points.append(c.lp(0, 0, 11))
	return c.result(&"reliquary_altar")


# ===================================================================== 13. dais_throne

## Noble seat dais with crimson runner, carved high-backed oak throne/high-seat, brass armrests & heraldic crest.
static func dais_throne(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var stone_g := c.grp(&"stone", [&"ashlar", &"dstone", &"stone"])
	var timber_g := c.grp(&"timber", [&"doak", &"oak", &"dtimber"])
	var rug_g := c.grp(&"rug", [&"rug", &"rpaint"])
	var gold_g := c.grp(&"gold", [&"gold", &"brass"])

	# Wide stepped stone dais with woven crimson runner (y = -1..2; step rise <= 4)
	c.box_s(Vector3i(-11, -1, -7), Vector3i(11, 2, 7), stone_g)
	c.box_g(Vector3i(-4, 2, -6), Vector3i(4, 2, 7), rug_g, 0)
	c.box_g(Vector3i(-3, 2, -5), Vector3i(3, 2, 6), rug_g, 2)
	c.box_g(Vector3i(-2, 2, -4), Vector3i(2, 2, 5), rug_g, 0)
	# Heavy carved oak throne base, padded crimson seat & armrests (lx = -5..5, lz = -4..2)
	c.box_t(Vector3i(-5, 3, -4), Vector3i(5, 9, 2), false, timber_g)
	c.box_g(Vector3i(-4, 10, -3), Vector3i(4, 10, 1), rug_g, 0)
	for sx: int in [-5, 4]:
		c.box_t(Vector3i(sx, 10, -4), Vector3i(sx + 1, 14, 2), false, timber_g)
		c.put_g(sx, 15, 2, gold_g, 1)
	# Tall carved throne back rising to y = 31 with stepped gable crest & brass finials!
	c.box_t(Vector3i(-5, 10, -4), Vector3i(5, 27, -3), true, timber_g)
	c.box_g(Vector3i(-3, 12, -3), Vector3i(3, 24, -3), rug_g, 0)
	c.box_g(Vector3i(-1, 16, -3), Vector3i(1, 20, -3), gold_g, 1)
	c.box_t(Vector3i(-3, 28, -4), Vector3i(3, 29, -3), false, timber_g)
	c.box_g(Vector3i(-1, 30, -4), Vector3i(1, 31, -3), gold_g, 1)
	c.put_g(-5, 28, -4, gold_g, 1)
	c.put_g(5, 28, -4, gold_g, 1)
	c.anchors[&"seat"] = c.lp(0, 3, 2)
	c.use_points.append(c.lp(0, 0, 10))
	return c.result(&"dais_throne")


# ===================================================================== 14. council_table

## Grand oak council table with central brass voting urn, parchment charters, inkwells & head councillor chair.
static func council_table(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var timber_g := c.grp(&"timber", [&"doak", &"oak", &"dtimber"])
	var plank_g := c.grp(&"plank", [&"plank", &"wood"])
	var rug_g := c.grp(&"rug", [&"rug", &"rpaint"])
	var brass_g := c.grp(&"brass", [&"brass", &"gold"])
	var paper_g := c.grp(&"linen", [&"linen", &"whitewash"])
	var lamp_g := c.grp(&"lamp", [&"lamp", &"ember"])

	# Grounded heavy trestle legs & table top (lx = -11..11, lz = -7..7, y = -1..12)
	for sx: int in [-9, 7]:
		c.box_t(Vector3i(sx, -1, -5), Vector3i(sx + 2, 10, 5), true, timber_g)
	c.box_t(Vector3i(-9, 3, -1), Vector3i(9, 4, 1), false, timber_g)
	c.box_t(Vector3i(-11, 11, -7), Vector3i(11, 12, 7), false, plank_g)
	# Woven green/crimson table runner strip along X
	c.box_g(Vector3i(-9, 12, -2), Vector3i(9, 12, 2), rug_g, 1)
	# Central brass voting urn & candle on table (y = 13..18)
	c.box_g(Vector3i(-2, 13, -2), Vector3i(2, 17, 2), brass_g, 0)
	c.box_g(Vector3i(-1, 18, -1), Vector3i(1, 18, 1), brass_g, 1)
	c.put_g(0, 18, 0, &"dark", 0)
	# Unrolled charter parchment & wax taper on front-left/right corners (directionally asymmetric!)
	c.box_g(Vector3i(-8, 13, 2), Vector3i(-4, 13, 5), paper_g, 0)
	c.put_g(7, 13, 4, paper_g, 0)
	c.put_g(7, 14, 4, paper_g, 0)
	c.put_g(7, 15, 4, lamp_g, 0)
	# Head councillor chair on north side (-Z)
	c.box_t(Vector3i(-2, 0, -11), Vector3i(2, 7, -8), false, timber_g)
	c.box_t(Vector3i(-2, 8, -11), Vector3i(2, 16, -10), true, timber_g)
	c.box_g(Vector3i(-1, 8, -10), Vector3i(1, 8, -9), rug_g, 0)
	c.anchors[&"voting_urn"] = c.lp(0, 18, 0)
	c.use_points.append(c.lp(0, 0, 12))
	return c.result(&"council_table")


# ===================================================================== 15. central_hearth

## Long stone-kerbed clan-hall central firepit with burning logs, glowing embers & iron cauldron tripod.
static func central_hearth(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var stone_g := c.grp(&"stone", [&"cobble", &"ashlar", &"dstone", &"stone"])
	var wood_g := c.grp(&"bark", [&"bark", &"oak", &"wood"])
	var char_g := c.grp(&"char", [&"char", &"dark"])
	var ember_g := c.grp(&"ember", [&"ember", &"hot", &"lamp"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])

	# Grounded rectangular stone firepit curb (lx = -12..12, lz = -6..6, y = -1..3)
	for y in range(-1, 4):
		for lz in range(-6, 7):
			for lx in range(-12, 13):
				var rim := absi(lx) >= 10 or absi(lz) >= 4
				if y <= 0 or rim:
					var p := c.lp(lx, y, lz)
					c.put_w(p, c.stone(p, stone_g))
				elif y == 1:
					var h := VoxelVolume.hash3(lx + c.seed_val, 19, lz)
					c.put_g(lx, y, lz, ember_g if h > 0.42 else char_g, 0)
				elif y == 2 and absi(lx) <= 7 and absi(lz) <= 2:
					if posmod(lx + lz, 3) == 0:
						c.put_g(lx, y, lz, wood_g, 0)
					elif absi(lx) <= 4 and absi(lz) <= 1:
						c.put_g(lx, y, lz, ember_g, 0)
	# Iron tripod legs grounded cleanly on firepit curb corners -> suspending cast-iron stew cauldron!
	c.line6(Vector3i(-5, 3, -4), Vector3i(0, 15, 0), iron_g, 0, 0)
	c.line6(Vector3i(5, 3, -4), Vector3i(0, 15, 0), iron_g, 0, 0)
	c.line6(Vector3i(0, 3, 4), Vector3i(0, 15, 0), iron_g, 0, 0)
	# Vertical iron hook chain & hanging cauldron (strictly 6-connected to apex y = 15!)
	for y in range(10, 16):
		c.put_g(0, y, 0, iron_g, 1)
	for y in range(6, 11):
		for dz in range(-2, 3):
			for dx in range(-2, 3):
				if absi(dx) + absi(dz) <= 3:
					c.put_g(dx, y, dz, iron_g, 0 if y < 10 else 1)
	# Firewood log stack resting beside the east curb (asymmetric!)
	c.box_g(Vector3i(13, 0, -3), Vector3i(15, 2, 3), wood_g, 0)
	c.anchors[&"hearth"] = c.lp(0, 4, 0)
	c.anchors[&"light"] = {pos = Vector3(c.lp(0, 8, 0)), kind = &"FIRE"}
	c.use_points.append(c.lp(0, 0, 11))
	return c.result(&"central_hearth")


# ===================================================================== 16. scaffold_block

## Dark urban justice chopping block: iron-hooped oak stump, bearded executioner's axe bitten into top,
## iron coal brazier, and optional floor stain (when called by `execution_scaffold`, pass `paint_stain = false`
## so `_apply_gore_dressing` strictly owns `off`/`low`/`full` inside declared `dark_anchors`).
static func scaffold_block(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var bark_g := c.grp(&"bark", [&"bark", &"doak", &"oak"])
	var plank_g := c.grp(&"plank", [&"plank", &"wood"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var stain_g := c.grp(&"stain", [&"stain", &"char", &"dark"])
	var ember_g := c.grp(&"ember", [&"ember", &"hot", &"lamp"])
	var paint_stain: bool = bool(opts.get("paint_stain", true))

	if paint_stain:
		for lz in range(-6, 7):
			for lx in range(-6, 7):
				if Vector2(lx, lz).length() <= 5.8 and VoxelVolume.hash3(lx + c.seed_val, 7, lz) > 0.55:
					c.put_g(lx, -1, lz, stain_g, 0)
	# Heavy octagonal oak chopping block (y = -1..9) with iron banding
	for y in range(-1, 10):
		for lz in range(-4, 5):
			for lx in range(-4, 5):
				if absi(lx) + absi(lz) > 6:
					continue
				var edge := absi(lx) == 4 or absi(lz) == 4 or absi(lx) + absi(lz) == 6
				if edge and (y == 2 or y == 7):
					c.put_g(lx, y, lz, iron_g, 0)
				elif y == 9 and not edge:
					c.put_g(lx, y, lz, plank_g, 1)
				else:
					c.put_g(lx, y, lz, bark_g, 0 if edge else 1)
	# Bearded iron axe bitten cleanly into the block top (lx = 0..3, y = 10..13) + rising haft
	for y in range(10, 14):
		for lx in range(0, 4):
			c.put_g(lx, y, 0, iron_g, 1 if lx == 0 else 0)
	c.line6(Vector3i(2, 13, 0), Vector3i(8, 22, 0), plank_g, 0, 0)
	# Standing iron ember brazier on left side (lx = -10..-6, lz = -4..0, y = -1..14)
	c.box_g(Vector3i(-9, -1, -3), Vector3i(-7, 0, -1), iron_g, 0)
	c.box_g(Vector3i(-8, 1, -2), Vector3i(-8, 10, -2), iron_g, 0)
	c.box_g(Vector3i(-10, 10, -4), Vector3i(-6, 13, 0), iron_g, 0)
	c.box_g(Vector3i(-9, 12, -3), Vector3i(-7, 14, -1), ember_g, 0)
	c.anchors[&"block_top"] = c.lp(0, 9, 0)
	c.anchors[&"light"] = {pos = Vector3(c.lp(-8, 16, -2)), kind = &"FIRE"}
	c.use_points.append(c.lp(0, 0, 9))
	return c.result(&"scaffold_block")


# ===================================================================== 17. heraldic_banner

## Grounded civic/faction heraldic banner standard on stone base & timber pole.
## Strictly matte, non-swaying, non-glowing cloth per STYLE_RULES.md §3.4!
static func heraldic_banner(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var stone_g := c.grp(&"stone", [&"ashlar", &"cobble", &"stone"])
	var timber_g := c.grp(&"timber", [&"oak", &"dtimber", &"wood"])
	var cloth_a := c.grp(&"banner", [&"rug", &"rpaint", &"dpaint"])
	var cloth_b := c.grp(&"dpaint", [&"dpaint", &"rug", &"canvas"])
	var gold_g := c.grp(&"gold", [&"gold", &"brass"])
	var hgt: int = clampi(_safe_int(opts.get("height", 44), 44), 34, 54)
	var variant_col: int = posmod(_safe_int(opts.get("banner_color", c.seed_val), c.seed_val), 3)

	# Stone socket plinth & timber mast (y = -2..hgt)
	c.box_s(Vector3i(-2, -2, -2), Vector3i(2, 3, 2), stone_g)
	c.box_t(Vector3i(0, 3, 0), Vector3i(0, hgt, 0), true, timber_g)
	c.put_g(0, hgt + 1, 0, gold_g, 1)
	c.put_g(0, hgt + 2, 0, gold_g, 1)
	# Projecting crossbar & hanging matte cloth banner (lz = 1, y = hgt-19..hgt-2)
	var top_y := hgt - 2
	c.box_t(Vector3i(-4, top_y, 0), Vector3i(4, top_y, 1), false, timber_g)
	c.put_g(-5, top_y, 0, gold_g, 1)
	c.put_g(5, top_y, 0, gold_g, 1)
	var b_len := 17
	for dy in range(1, b_len + 1):
		var y := top_y - dy
		var swallowtail := dy >= b_len - 2
		for lx in range(-4, 5):
			if swallowtail and absi(lx) <= (dy - (b_len - 2)):
				continue
			var border := absi(lx) == 4 or dy == 1
			var charge := (lx == 0 and dy >= 4 and dy <= 11) or (dy == 7 and absi(lx) <= 2)
			var g_pick := gold_g if (border or charge) else (cloth_a if ((lx >= 0) == (dy < 8) or variant_col == 0) else cloth_b)
			var s_idx := 1 if charge else (variant_col % (pal.groups[g_pick] as Array).size())
			c.put_g(lx, y, 1, g_pick, s_idx)
	c.use_points.append(c.lp(0, 0, 7))
	return c.result(&"heraldic_banner")


# ===================================================================== 18. bell_cote

## Arched stone/timber civic & temple bell-cote housing a cast-bronze bell, yoke beam & finial cross.
static func bell_cote(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var stone_g := c.grp(&"stone", [&"ashlar", &"dstone", &"stone"])
	var timber_g := c.grp(&"timber", [&"oak", &"doak", &"wood"])
	var bell_g := c.grp(&"brass", [&"brass", &"gold"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var rope_g := c.grp(&"rope", [&"rope", &"canvas"])

	# Grounded stepped ashlar base & twin arched belfry piers (lx = -7..7, lz = -3..3, y = -2..21)
	c.box_s(Vector3i(-7, -2, -3), Vector3i(7, 2, 3), stone_g)
	c.box_s(Vector3i(-6, 3, -2), Vector3i(-4, 21, 2), stone_g)
	c.box_s(Vector3i(4, 3, -2), Vector3i(6, 21, 2), stone_g)
	# Gabled stone arch crown (y = 21..28)
	for dy in range(0, 8):
		var hw := maxi(1, 7 - dy)
		for lz in range(-2, 3):
			for lx in range(-hw, hw + 1):
				if dy <= 2 and absi(lx) <= 3 - dy:
					continue
				var p := c.lp(lx, 21 + dy, lz)
				c.put_w(p, c.stone(p, stone_g))
	# Stone finial cross atop gable (y = 29..34)
	for y in range(29, 35):
		c.put_g(0, y, 0, stone_g, 0)
	for lx in range(-2, 3):
		c.put_g(lx, 32, 0, stone_g, 0)
	# Heavy timber bell yoke beam & hanging bronze bell (strictly 6-connected to piers!)
	c.box_t(Vector3i(-4, 18, -1), Vector3i(4, 19, 1), false, timber_g)
	for y in range(11, 18):
		var rad := 3 if y <= 12 else (2 if y <= 15 else 1)
		for lz in range(-rad, rad + 1):
			for lx in range(-rad, rad + 1):
				if absi(lx) + absi(lz) <= rad + 1:
					c.put_g(lx, y, lz, bell_g, 1 if y <= 12 else 0)
	c.put_g(0, 10, 0, iron_g, 0)
	# Bell pull rope running from front-right yoke wheel down to base (directionally asymmetric!)
	c.put_g(3, 18, 2, timber_g, 0)
	for y in range(3, 19):
		c.put_g(3, y, 2, rope_g, 0)
	c.anchors[&"bell"] = c.lp(0, 14, 0)
	c.use_points.append(c.lp(0, 0, 7))
	return c.result(&"bell_cote")
